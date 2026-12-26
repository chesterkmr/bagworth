-- Finds the quest items that a finished quest has left in the bags, and says which quest it was.
-- The only file that asks the game about quests, apart from the XP of a finished one in XP.lua. Creates nothing
-- visible: Signs.lua shows what ns.getLeftover says.
-- The player may destroy an item because of that. So wherever the game does not tell something for certain, nothing is
-- left over. Never call SetAbandonQuest(): while the game asks whether to abandon a quest, its Yes could then drop
-- another one.

local _, ns = ...

-- After a loading screen the game needs a while until it tells the truth about the quest log and about what is in the
-- bank. Nothing says when that is over.
local SECONDS_TO_SETTLE = 5

local eventFrame = CreateFrame("Frame")

-- What finished quests have left, and what may turn out to be left over once the game counts the quest as done.
-- [itemID] = { quest = the ID of the quest, title = its name, left = how many there were at the last count }
-- BaggregateCharacterDB.leftovers is the same table as soon as something was noted.
local leftovers = {}
local isNew = {} -- [itemID] = true for what was noted since the last loading screen
local isTidyQueued = false

-- [quest ID] = { title, items = { [itemID] = true } }: what a quest takes, from its window for handing in. Only there
-- does the game name the items of a quest by their number.
local kept = {}

local isSettled = false -- false during a loading screen and for a while after it
local loadingScreens = 0

-- The quest log
local isLogOld = true -- whether the two below have to be read anew
local isLogCertain = false -- whether the game has told everything that the quests in the log ask for
local goals = {} -- the texts of what they ask for, such as "0/8 Tough Wolf Meat"
local asked, refused = {}, {} -- [quest ID] = true: the game was asked for its data, and could not find any

local function count(itemID)
  return C_Item.GetItemCount(itemID, true) -- true: with the bank, so that putting something there is no change
end

local function isDone(questID)
  return C_QuestLog.IsQuestFlaggedCompleted(questID)
end

-- Asks the game for the data of a quest, once per login. QUEST_DATA_LOAD_RESULT brings the answer.
local function requestQuest(questID)
  if asked[questID] then return end
  asked[questID] = true -- first, because the answer may come inside the call
  C_QuestLog.RequestLoadQuestByID(questID)
end

-- What the quests in the log still ask for

-- The words around a goal that the player may leave out, "%s (Optional)" in English
local OPTIONAL_WORDS = OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION:gsub("%%s", "")

-- Whether a goal has no name of an item yet, only its count, such as "0/8 " in English, " : 0/8" in French and "8 x ".
local function isNameless(text)
  local first, last = text:find(OPTIONAL_WORDS, 1, true)
  if first then
    text = text:sub(1, first - 1) .. text:sub(last + 1)
  end
  return not text:find("[^%d%s/:x\194\160]") -- \194\160: the space that French has before the colon
end

-- Adds what a quest asks for to goals. Returns whether the game has told all of it.
-- A quest without goals is nothing special: every fourth one only sends the player to somebody.
local function readQuest(questID)
  if not HaveQuestData(questID) then
    requestQuest(questID)
    -- One that the game cannot describe counts as one that asks for nothing. Otherwise it would keep every check away
    -- for as long as it is in the log.
    return refused[questID]
  end

  local rows = C_QuestLog.GetQuestObjectives(questID)
  if not rows or #rows < C_QuestLog.GetNumQuestObjectives(questID) then return false end
  if #rows == 0 and C_QuestLog.IsFailed(questID) then return false end -- a failed quest is reported to lose its goals
  for _, row in ipairs(rows) do
    -- Some quests have a row with an empty text for good, so nothing waits for it.
    if row.text ~= "" then
      if not row.text or not row.type or row.type == "item" and isNameless(row.text) then return false end
      table.insert(goals, row.text)
    end
  end
  return true
end

local function readLog()
  isLogOld = false -- first, because an event inside may make it old again
  isLogCertain, goals = true, {}
  for index = 1, C_QuestLog.GetNumQuestLogEntries() do -- with those below a closed heading
    local info = C_QuestLog.GetInfo(index)
    if not info or not info.isHeader and not readQuest(info.questID) then
      isLogCertain = false -- goes on, so that the game is asked for all that is missing
    end
  end
end

-- Whether a quest in the log asks for an item of this name, or might do so.
local function mayBeWanted(name)
  if isLogOld then
    readLog()
  end
  if not isLogCertain then return true end
  for _, text in ipairs(goals) do
    -- Finds too much rather than too little: "Wolf Meat" is in "Tough Wolf Meat" too.
    if text:find(name, 1, true) then return true end
  end
  return false
end

-- item: what ns.readSlot returns.
-- Returns nil if the item is not left over, or if that is not certain, otherwise {
--   kind: "surplus" for what stayed after handing in, "starter" for what starts a finished quest
--   title: the name of the quest, nil if the game does not tell it
-- }
function ns.getLeftover(item)
  if not isSettled or ns.guardList[item.itemID] then return end

  local kind, title
  local questID = item.startsQuest
  if questID then -- decides alone: another quest may have left the item, but this one can still be begun
    if not item.isBound or not isDone(questID) or C_QuestLog.IsOnQuest(questID) then return end
    if not HaveQuestData(questID) then -- without it the game does not know either whether the quest can be repeated
      requestQuest(questID)
      return
    end
    if C_QuestLog.IsRepeatableQuest(questID) then return end
    kind, title = "starter", C_QuestLog.GetTitleForQuestID(questID)
  else
    local entry = leftovers[item.itemID]
    if not entry or not isDone(entry.quest) or count(item.itemID) > entry.left then return end
    kind, title = "surplus", entry.title
  end

  if mayBeWanted(item.name) then return end -- last, so that the log is read only for the few items that get here
  return { kind = kind, title = title }
end

-- What a quest leaves when it is handed in

-- Has to follow every change of leftovers. The bags are watched while they are closed too: otherwise an item could be
-- destroyed and handed out again, and the number would be the same.
local function listen()
  ns.listen(eventFrame, { BAG_UPDATE = next(leftovers) ~= nil })
end

-- Forgets what the character no longer has, and what has become more: something hands it out again.
local function tidyUp()
  isTidyQueued = false
  for itemID, entry in pairs(leftovers) do
    -- Right after loading the game may count too few. What was noted since then was counted since then.
    if isSettled or isNew[itemID] then
      local number = count(itemID)
      if number == 0 or number > entry.left then
        leftovers[itemID] = nil
      else
        entry.left = number
      end
    end
  end
  listen()
end

local function queueTidy()
  if isTidyQueued then return end
  isTidyQueued = true
  C_Timer.After(0, tidyUp)
end

local function forgetQuest(questID)
  for itemID, entry in pairs(leftovers) do
    if entry.quest == questID then
      leftovers[itemID] = nil
    end
  end
  listen()
end

-- Whether the player can do the quest once more and may then need what is left. Also true if the game does not know,
-- and if it counts the quest as done although it is being handed in only now.
local function mayBeRepeated(questID)
  if not HaveQuestData(questID) or C_QuestLog.IsRepeatableQuest(questID) or isDone(questID) then return true end
  local index = C_QuestLog.GetLogIndexForQuestID(questID)
  local info = index and C_QuestLog.GetInfo(index)
  return not info or info.frequency ~= Enum.QuestFrequency.Default -- daily and weekly quests
end

-- When the window for handing in shows what the quest takes. On its next page, QUEST_COMPLETE, nothing is read: a quest
-- that takes nothing has only that one, and the game might still tell the items of another quest there.
local function keepItems()
  local questID = GetQuestID()
  if mayBeRepeated(questID) then return end
  local items = {}
  for index = 1, GetNumQuestItems() do -- beyond that number the game raises an error
    local _, _, _, _, _, itemID = GetQuestItemInfo("required", index)
    if itemID then
      items[itemID] = true
    end
  end
  kept[questID] = { title = GetTitleText(), items = items }
end

-- Whether an item is good for nothing but quests: bound to one, and without a use of its own.
local function isPlainQuestItem(itemID)
  local _, _, _, _, _, _, _, _, _, _, _, classID, _, bindType = C_Item.GetItemInfo(itemID)
  return classID == Enum.ItemClass.Questitem and bindType == Enum.ItemBind.Quest
    and not C_Item.GetItemSpell(itemID)
end

-- For the two events when a quest leaves the log. They come in either order, up to a minute apart, and the second one
-- finds nothing any more. When the first one comes, the quest may not have taken its items yet, so the number is
-- corrected with the next change in the bags.
-- isHandedIn: false if the player may have abandoned the quest. That needs nothing of its own, because ns.getLeftover
-- asks whether the quest is done. But it must not take the place of what another quest has left.
local function noteItems(questID, isHandedIn)
  local quest = kept[questID]
  kept[questID] = nil
  if not quest then return end

  for itemID in pairs(quest.items) do
    local number = count(itemID)
    if number > 0 and not ns.guardList[itemID] and isPlainQuestItem(itemID)
      and (isHandedIn or not leftovers[itemID]) then
      leftovers[itemID] = { quest = questID, title = quest.title, left = number }
      isNew[itemID] = true
      BaggregateCharacterDB.leftovers = leftovers
    end
  end
  listen()
end

-- The saved table and the loading screens

-- A damaged table counts as empty, and a damaged entry is dropped.
local function openSaved()
  local saved = BaggregateCharacterDB.leftovers
  if type(saved) ~= "table" then return end
  for itemID, entry in pairs(saved) do
    if type(itemID) ~= "number" or type(entry) ~= "table" or type(entry.quest) ~= "number"
      or type(entry.title) ~= "string" or type(entry.left) ~= "number" then
      saved[itemID] = nil
    end
  end
  leftovers = saved
end

local function settle()
  isSettled = true
  for itemID, entry in pairs(leftovers) do
    if not isNew[itemID] and not isDone(entry.quest) then -- the quest was abandoned
      leftovers[itemID] = nil
    end
  end
  tidyUp()
end

local function startLoading()
  isSettled, isNew = false, {}
  loadingScreens = loadingScreens + 1
end

-- PLAYER_ENTERING_WORLD comes after ADDON_LOADED, so UI.lua has seen to the saved table by then.
for _, event in ipairs({
  "PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD", "QUEST_ACCEPTED", "QUEST_DATA_LOAD_RESULT", "QUEST_LOG_UPDATE",
  "QUEST_PROGRESS", "QUEST_REMOVED", "QUEST_TURNED_IN",
}) do
  eventFrame:RegisterEvent(event)
end
eventFrame:SetScript("OnEvent", function(_, event, questID, success)
  if event == "BAG_UPDATE" then
    queueTidy() -- Signs.lua listens to this event itself
    return
  elseif event == "QUEST_PROGRESS" then
    keepItems()
    return
  elseif event == "PLAYER_LEAVING_WORLD" then
    startLoading()
  elseif event == "PLAYER_ENTERING_WORLD" then
    startLoading() -- again, because nothing says that the event above always comes before
    openSaved()
    local loadingScreen = loadingScreens
    C_Timer.After(SECONDS_TO_SETTLE, function()
      if loadingScreen ~= loadingScreens then return end -- another one has begun meanwhile
      settle()
      ns.redrawSigns()
    end)
  elseif event == "QUEST_ACCEPTED" then
    forgetQuest(questID)
  elseif event == "QUEST_DATA_LOAD_RESULT" then
    refused[questID] = asked[questID] and not success
  elseif event == "QUEST_REMOVED" then
    noteItems(questID, isDone(questID))
  elseif event == "QUEST_TURNED_IN" then
    noteItems(questID, true)
  end
  isLogOld = true
  ns.redrawSigns()
end)

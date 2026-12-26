-- Finds the quest items that a finished quest has left in the bags, and says which quest it was.
-- The only file that asks the game about quests, apart from the XP of a finished one in XP.lua. Creates nothing
-- visible: Signs.lua and PriceRow.lua show what ns.getLeftover says.
-- The player may destroy an item because of that. So wherever the game does not tell something for certain, nothing is
-- left over. Never call SetAbandonQuest(): while the game asks whether to abandon a quest, its Yes could then drop
-- another one.

local _, ns = ...

-- After a loading screen the bags are empty for the game until it has loaded them, all in one go. How long that takes
-- depends on the computer and the server, up to seconds. Then it still needs a while until it tells the truth about the
-- quest log and about what is in the bank. Nothing says when that is over.
local SECONDS_TO_SETTLE = 5 -- from when the bags are there
local SECONDS_AT_MOST = 60 -- if they never are. So long a check may be missing, but not for as long as the game runs
-- Less than the player needs to destroy an item that has just appeared
local SECONDS_BETWEEN_LOOKS = 0.5

-- Until an item that a quest hands out is in the bags. One that comes later belongs to no quest for certain.
local SECONDS_TO_ARRIVE = 1
-- How long before the click on Accept nothing else may have happened that brings an item, such as loot or another
-- quest. Otherwise the new item could be from there, and only be late.
local SECONDS_OF_QUIET = 5

local eventFrame = CreateFrame("Frame")

-- What finished quests have left, and what may turn out to be left over once the game counts the quest as done.
-- [itemID] = { quest = the ID of the quest, title = its name, left = how many there were at the last count,
--   isHandedOut = true for what came for the quest, nil for what the quest asked for }
-- BaggregateCharacterDB.leftovers is the same table as soon as something was noted.
local leftovers = {}
local isNew = {} -- [itemID] = true for what was noted since the last loading screen
local isTidyQueued = false

-- What the last look at the bags has found of what was noted before the loading screen: [itemID] = { inBags = how many
-- were in the bags, all = the same with the bank }. nil until the bags are there, and once the game has settled.
local lastLook

-- [quest ID] = { title, items = { [itemID] = true }, usable = itemID }: from its window for handing in, what a quest
-- takes and which quest item it offers for use. Only there does the game name what it takes by the number of the item.
local kept = {}

-- [itemID] = the ID of the quest in the log that has handed it out, or SEVERAL
-- BaggregateCharacterDB.handedOut is the same table as soon as there was one.
local handedOut = {}
-- Two quests have handed the item out, and the game never says which of them has which piece. So it never has a check
-- again on this character, also when both are gone. No quest has this number.
local SEVERAL = 0
-- The last click on Accept, while its quest is not in the log yet and nothing speaks against it:
-- { quest, time, before = { [itemID] = how many there were } }
local click
local changes, lastChange = 0, 0 -- how often something has happened that can bring an item, and when for the last time
local changesAtLoading = 0 -- what `changes` was at the last loading screen

local isSettled = false -- false during a loading screen and for a while after it
local loadingScreens = 0

-- The quest log
local isLogOld = true -- whether the three below have to be read anew
local isLogCertain = false -- whether the game has told everything that the quests in the log ask for
local goals = {} -- the texts of what they ask for, such as "0/8 Tough Wolf Meat"
local offered = {} -- [itemID] = true for what they offer for use, such as a torch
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

-- Whether a goal has no name of an item yet, only its count, such as "0/8 ", ": 0/8", "8 x ", or "：（3）" in Chinese.
-- A name has a letter: a Latin one but the x, or one of U+0400 to U+1FFF or U+4000 to U+DFFF, which begin with these
-- bytes and hold the Russian, Chinese and Korean ones. The signs and spaces around a count begin with others. So a sign
-- that nobody has thought of never counts as a name.
local function isNameless(text)
  local first, last = text:find(OPTIONAL_WORDS, 1, true)
  if first then
    text = text:sub(1, first - 1) .. text:sub(last + 1)
  end
  return not text:find("[A-WYZa-wyz\208-\225\228-\237]")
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

-- Adds what a quest offers for use to offered. Returns whether the game has told which item that is, if there is one.
local function readUsable(logIndex)
  local link, icon = GetQuestLogSpecialItemInfo(logIndex)
  if not link then return not icon end
  local itemID = C_Item.GetItemInfoInstant(link)
  if not itemID then return false end
  offered[itemID] = true
  return true
end

local function readLog()
  isLogOld = false -- first, because an event inside may make it old again
  isLogCertain, goals, offered = true, {}, {}
  for index = 1, C_QuestLog.GetNumQuestLogEntries() do -- with those below a closed heading
    local info = C_QuestLog.GetInfo(index)
    if not info or not info.isHeader and not (readQuest(info.questID) and readUsable(index)) then
      isLogCertain = false -- goes on, so that the game is asked for all that is missing
    end
  end
end

-- Whether a quest in the log needs an item, or might do so: it asks for one of this name, offers it for use, or has
-- handed it out. Also true for what belongs to SEVERAL.
local function mayBeWanted(item)
  if isLogOld then
    readLog()
  end
  if not isLogCertain or offered[item.itemID] or handedOut[item.itemID] then return true end
  for _, text in ipairs(goals) do
    -- Finds too much rather than too little: "Wolf Meat" is in "Tough Wolf Meat" too.
    if text:find(item.name, 1, true) then return true end
  end
  return false
end

-- item: what ns.readSlot returns.
-- Returns nil if the item is not left over, or if that is not certain, otherwise {
--   kind: "surplus" for what stayed after handing in, "starter" for what starts a finished quest, "handedOut" for what
--     was handed out for a quest or used in it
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
    kind, title = entry.isHandedOut and "handedOut" or "surplus", entry.title
  end

  if mayBeWanted(item) then return end -- last, so that the log is read only for the few items that get here
  return { kind = kind, title = title }
end

-- Call this after everything that changes what is left over. The signs on the items and the price row both ask for it.
local function redraw()
  ns.redrawSigns()
  ns.redrawPriceRow()
end

-- What a quest leaves when it is handed in

-- Has to follow every change of leftovers. The bags are watched while they are closed too: otherwise an item could be
-- destroyed and handed out again, and the number would be the same.
local function listen()
  ns.listen(eventFrame, { BAG_UPDATE = next(leftovers) ~= nil })
end

-- For the time until the game settles. It may not know all of the bank yet, so what counts is the bags: if there are
-- more of an item in there than at the last look, some of it is new. And if there are too many even so, with the bank.
local function followInBags(itemID, entry)
  local inBags, all, last = C_Item.GetItemCount(itemID), count(itemID), lastLook[itemID]
  local hasMore
  if last then
    hasMore = inBags > last.inBags
  else
    -- The first look. If some of it is gone already, the rest may be gone too, and what is there may have just come.
    hasMore = inBags > entry.left or all < entry.left and changes ~= changesAtLoading
  end
  if hasMore or all > entry.left then
    leftovers[itemID] = nil
  else
    lastLook[itemID] = { inBags = inBags, all = all }
  end
end

-- Forgets what the character no longer has, and what has become more: something hands it out again.
local function tidyUp()
  isTidyQueued = false
  for itemID, entry in pairs(leftovers) do
    if isSettled or isNew[itemID] then -- what was noted since the loading screen was counted since then
      local number = count(itemID)
      if number == 0 or number > entry.left then
        leftovers[itemID] = nil
      else
        entry.left = number
      end
    elseif lastLook then
      followInBags(itemID, entry)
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
-- logIndex: its place in the quest log
local function mayBeRepeated(questID, logIndex)
  if not HaveQuestData(questID) or C_QuestLog.IsRepeatableQuest(questID) or isDone(questID) then return true end
  local info = C_QuestLog.GetInfo(logIndex)
  return not info or info.frequency ~= Enum.QuestFrequency.Default -- daily and weekly quests
end

-- When the window for handing in opens or turns its page.
-- isFirstPage: whether it shows what the quest takes, QUEST_PROGRESS. A quest that takes nothing only has the second
-- page, QUEST_COMPLETE. No required item is read there: the game might still tell those of another quest.
local function keepQuest(isFirstPage)
  local questID = GetQuestID()
  local logIndex = C_QuestLog.GetLogIndexForQuestID(questID)
  if not logIndex or mayBeRepeated(questID, logIndex) then return end

  if isFirstPage or not kept[questID] then
    kept[questID] = { title = GetTitleText(), items = {} }
  end
  local quest = kept[questID]
  if isFirstPage then
    for index = 1, GetNumQuestItems() do -- beyond that number the game raises an error
      local _, _, _, _, _, itemID = GetQuestItemInfo("required", index)
      if itemID then
        quest.items[itemID] = true
      end
    end
  end

  local link = GetQuestLogSpecialItemInfo(logIndex)
  if link then
    quest.usable = C_Item.GetItemInfoInstant(link)
  end
end

-- Whether an item is a quest item and bound to a quest, so that nobody can trade or send it. Also false while the game
-- does not know the item.
local function isQuestBound(itemID)
  local _, _, _, _, _, _, _, _, _, _, _, classID, _, bindType = C_Item.GetItemInfo(itemID)
  return classID == Enum.ItemClass.Questitem and bindType == Enum.ItemBind.Quest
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

  local function note(itemID, isHandedOut)
    local number, entry = count(itemID), leftovers[itemID]
    if number == 0 or ns.guardList[itemID] or not isQuestBound(itemID) then return end
    -- "Left over from" is the more exact word, so what came for a quest does not take its place.
    if entry and (not isHandedIn or isHandedOut and not entry.isHandedOut) then return end
    leftovers[itemID] = { quest = questID, title = quest.title, left = number, isHandedOut = isHandedOut }
    isNew[itemID] = true
    BaggregateCharacterDB.leftovers = leftovers
  end
  for itemID in pairs(quest.items) do
    if not C_Item.GetItemSpell(itemID) then -- one with a use can be good for more than this quest
      note(itemID)
    end
  end
  for itemID, giver in pairs(handedOut) do
    if giver == questID then
      note(itemID, true)
    end
  end
  if quest.usable then
    note(quest.usable, true)
  end
  listen()
end

-- What a quest hands out when the player accepts it
-- The game never says for which quest an item has come. So one belongs to a quest only if it was not there when the
-- player clicked on Accept, and if nothing else could have brought it, neither since then nor right before. Some ways
-- to get an item have no event here, such as a trade. That is why `note` only takes what is bound to a quest. A link of
-- anything else can only keep a check away, from an item that also starts a quest.

-- Returns how many the character has of each item in the bags, by its ID, and which of them are quest items.
local function readBags()
  local numbers, questItems = {}, {}
  for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local item = ns.readSlot(bag, slot)
      if item then
        numbers[item.itemID] = count(item.itemID)
        questItems[item.itemID] = item.classID == Enum.ItemClass.Questitem or nil
      end
    end
  end
  return numbers, questItems
end

-- For everything that can bring an item: quests that come into the log or leave it, loot, and loading screens. Returns
-- the last click on Accept if there was nothing of that kind since then.
local function countChange()
  local lastClick = click
  click, changes, lastChange = nil, changes + 1, GetTime()
  return lastClick
end

hooksecurefunc("AcceptQuest", function()
  click, changes = nil, changes + 1 -- what comes from now on may belong to this quest and not to the one before
  if not isSettled or GetTime() - lastChange < SECONDS_OF_QUIET then return end
  click = { quest = GetQuestID(), time = GetTime(), before = readBags() }
end)

local function linkItems(questID, before)
  local numbers, questItems = readBags()
  for itemID in pairs(questItems) do
    if numbers[itemID] > (before[itemID] or 0) then
      if handedOut[itemID] then
        handedOut[itemID] = SEVERAL
      -- One that was there already, also in the bank, can be from anywhere.
      elseif not before[itemID] and numbers[itemID] == C_Item.GetItemCount(itemID) then
        handedOut[itemID] = questID
        BaggregateCharacterDB.handedOut = handedOut
      end
    end
  end
end

local function watchArrivals(questID)
  local lastClick = countChange()
  -- The game may have refused the click, and the quest comes much later in another way.
  if not lastClick or lastClick.quest ~= questID or GetTime() - lastClick.time > SECONDS_OF_QUIET then return end
  local changesThen = changes
  C_Timer.After(SECONDS_TO_ARRIVE, function()
    if changes == changesThen then
      linkItems(questID, lastClick.before)
      redraw() -- what a quest in the log has handed out has no check
    end
  end)
end

local function unlinkQuest(questID)
  for itemID, giver in pairs(handedOut) do
    if giver == questID then
      handedOut[itemID] = nil
    end
  end
end

-- The saved tables and the loading screens

-- A damaged table counts as empty, and a damaged entry is dropped.
local function openSaved()
  local saved = BaggregateCharacterDB.leftovers
  if type(saved) == "table" then
    for itemID, entry in pairs(saved) do
      if type(itemID) ~= "number" or type(entry) ~= "table" or type(entry.quest) ~= "number"
        or type(entry.title) ~= "string" or type(entry.left) ~= "number" then
        saved[itemID] = nil
      end
    end
    leftovers = saved
  end

  saved = BaggregateCharacterDB.handedOut
  if type(saved) == "table" then
    for itemID, questID in pairs(saved) do
      if type(itemID) ~= "number" or type(questID) ~= "number" then
        saved[itemID] = nil
      end
    end
    handedOut = saved
  end
end

local function settle()
  tidyUp() -- one more look at the bags alone
  isSettled, lastLook = true, nil
  for itemID, entry in pairs(leftovers) do
    if not isNew[itemID] and not isDone(entry.quest) then -- the quest was abandoned
      leftovers[itemID] = nil
    end
  end
  for itemID, questID in pairs(handedOut) do
    if questID ~= SEVERAL and not C_QuestLog.IsOnQuest(questID) then -- it has left the log while the addon was off
      handedOut[itemID] = nil
    end
  end
  tidyUp()
  redraw()
end

-- Calls a function later, unless the game has settled by then or another loading screen has begun.
local function callUnsettled(seconds, callback)
  local loadingScreen = loadingScreens
  C_Timer.After(seconds, function()
    if not isSettled and loadingScreen == loadingScreens then callback() end
  end)
end

-- Whether the game has loaded the bags, and with them the quest log. It does not matter if nothing that was noted is
-- missing, and if no quest in the log has handed anything out: `settle` forgets that if the quest is not there.
local function areBagsThere()
  for itemID, entry in pairs(leftovers) do
    if count(itemID) < entry.left then return next((readBags())) ~= nil end
  end
  return not next(handedOut) or next((readBags())) ~= nil
end

-- Looks at the bags again and again until the game has settled, not only at BAG_UPDATE.
local function keepLooking()
  if not lastLook and areBagsThere() then
    lastLook = {}
    callUnsettled(SECONDS_TO_SETTLE, settle)
  end
  tidyUp()
  if next(leftovers) or not lastLook then
    callUnsettled(SECONDS_BETWEEN_LOOKS, keepLooking)
  end
end

local function startLoading()
  -- The game had not settled since the last one. What was gone by then must not seem to be there again after this one.
  for itemID, last in pairs(lastLook or {}) do
    if leftovers[itemID] and last.all < leftovers[itemID].left then
      leftovers[itemID] = nil
    end
  end
  isSettled, isNew, lastLook = false, {}, nil
  loadingScreens = loadingScreens + 1
  countChange()
  changesAtLoading = changes
end

-- PLAYER_ENTERING_WORLD comes after ADDON_LOADED, so UI.lua has seen to the saved table by then.
for _, event in ipairs({
  "LOOT_READY", "PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD", "QUEST_ACCEPTED", "QUEST_COMPLETE",
  "QUEST_DATA_LOAD_RESULT", "QUEST_LOG_UPDATE", "QUEST_PROGRESS", "QUEST_REMOVED", "QUEST_TURNED_IN",
}) do
  eventFrame:RegisterEvent(event)
end
eventFrame:SetScript("OnEvent", function(_, event, questID, success)
  if event == "BAG_UPDATE" then
    queueTidy() -- Signs.lua listens to this event itself
    return
  elseif event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" then
    keepQuest(event == "QUEST_PROGRESS")
    return
  elseif event == "LOOT_READY" then
    countChange()
    return
  elseif event == "PLAYER_LEAVING_WORLD" then
    startLoading()
  elseif event == "PLAYER_ENTERING_WORLD" then
    startLoading() -- again, because nothing says that the event above always comes before
    openSaved()
    callUnsettled(0, keepLooking)
    callUnsettled(SECONDS_AT_MOST, settle)
  elseif event == "QUEST_ACCEPTED" then
    forgetQuest(questID)
    watchArrivals(questID)
  elseif event == "QUEST_DATA_LOAD_RESULT" then
    refused[questID] = asked[questID] and not success
  elseif event == "QUEST_REMOVED" then
    noteItems(questID, isDone(questID))
    unlinkQuest(questID) -- after it was used
    countChange()
    -- For the first look after a loading screen it is no change. A quest that teleports the character leaves the log
    -- only then, and it takes items rather than bringing some.
    changesAtLoading = changesAtLoading + 1
  elseif event == "QUEST_TURNED_IN" then
    noteItems(questID, true) -- no change to count: QUEST_REMOVED is one, and this event may come a minute later
  end
  isLogOld = true
  redraw()
end)

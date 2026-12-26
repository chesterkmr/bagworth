-- Run from the repo root: luajit tests/leftovers_test.lua
-- Loads Leftovers.lua with GuardList.lua and Bags.lua and with stand-ins for the game's functions, lets the player
-- accept, hand in and abandon quests, get and move items, reload and log in, and looks at what counts as left over. A
-- wrong check can cost the player an item that a quest still needs, so most of these cases are about what must not have
-- one.
-- What the signs and the tooltip make of it is in tests/signs_test.lua.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict

-- After a login, a reload or a loading screen the game says for a while that the bags are empty and that no quest asks
-- for anything, and then it knows everything at once. Recorded are 0.2 to 2.6 seconds. The addon waits for five more.
local SECONDS_OF_NONSENSE = 3
local SETTLED = SECONDS_OF_NONSENSE + 5

-- Items. What the class and the bind type are if they are left out: a quest item that is bound to a quest.
local FANG, STONE, TORCH, CLOTH, BADGE, WOLF_MEAT, LETTER, SWORD, SCROLL, PACKAGE = 900001, 900002, 900003, 900004,
  900005, 900006, 900007, 900008, 900009, 900010
local WOLVES, TROLLS, CARAVAN, DELIVERY, KOBOLDS, CELLAR, MILL = 5001, 5002, 5003, 5004, 5005, 5006, 5007
local ITEMS = {
  [FANG] = { name = "Gray Wolf Fang" }, [STONE] = { name = "Loose Stone" }, [WOLF_MEAT] = { name = "Wolf Meat" },
  [TORCH] = { name = "Old Torch", spell = "Burn" }, [CLOTH] = { name = "Quest Cloth", class = 7 },
  [BADGE] = { name = "Old Badge", bind = 1 },
  [LETTER] = { name = "Old Letter", class = 15, bind = 1, startsQuest = CARAVAN },
  [SWORD] = { name = "Old Sword", class = 2, bind = 1, startsQuest = CARAVAN },
  [SCROLL] = { name = "Old Scroll", startsQuest = CARAVAN }, -- a quest item that starts another quest
  [PACKAGE] = { name = "Sealed Package" },
}
-- Of the guard list. Which rule could mark them otherwise says guard-list.md.
local GUARDED_SURPLUS = { 750, 921, 3901 }
local GUARDED_STARTERS = { 3706, 11463, 18706, 211813, 219962 } -- the last two start a quest of every day
local ADDED_BY_HAND = { 6766, 9240, 11000, 16309, 21100 }
for _, list in ipairs({ GUARDED_SURPLUS, ADDED_BY_HAND }) do
  for _, itemID in ipairs(list) do ITEMS[itemID] = { name = "Item " .. itemID } end
end
for _, itemID in ipairs(GUARDED_STARTERS) do
  ITEMS[itemID] = { name = "Item " .. itemID, bind = 1, startsQuest = CARAVAN }
end

local LEFT = "surplus Wolves Across the Border"
local STARTS = "starter The Lost Caravan"
local BELONGS, BELONGS_TO_MILL = "handedOut The Burning Cellar", "handedOut The Old Mill"
local ORDERS = { "recorded", "removed first", "never", "items last" } -- of the events of a turn-in, see own_frames.lua

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- What the game writes to the disk and reads again: other tables with the same values.
local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = copy(member) end
  return result
end

-- What stays while the player logs out and in. fields, each left out for the usual:
--   bags, bank: list of slots, { item ID, how many }, or false for an empty one
--   log: list of the quests in it, WOLVES if left out. done: list of those that the game counts as done
--   quests: [quest ID] = fields that differ from the usual ones below
--   optional: what the client writes around a goal that the player may leave out, English if left out
--   nonsense: how many seconds the game needs after each loading screen, if not SECONDS_OF_NONSENSE
local function newWorld(fields)
  local world = {
    bags = fields.bags or {}, bank = fields.bank or {}, log = copy(fields.log or { WOLVES }), done = {},
    optional = fields.optional, nonsense = fields.nonsense or SECONDS_OF_NONSENSE,
  }
  world.all = {
    [WOLVES] = {
      title = "Wolves Across the Border", goals = { { "10/10 Gray Wolf Fang", "item" } }, takes = { [FANG] = 10 },
    },
    [TROLLS] = {
      title = "Trolls in the Hills", goals = { { "0/2 Gray Wolf Fang", "item" } }, takes = { [FANG] = 2 },
    },
    [CARAVAN] = { title = "The Lost Caravan" },
    [DELIVERY] = { title = "A Letter to Stormwind" },
    [KOBOLDS] = { title = "Kobold Candles", goals = { { "0/8 Kobold Vermin slain", "monster" } } },
    [CELLAR] = { title = "The Burning Cellar", goals = { { "Cellar burned: 0/1", "event" } } },
    [MILL] = { title = "The Old Mill" },
  }
  for id, differences in pairs(fields.quests or {}) do
    world.all[id] = world.all[id] or { title = "Quest " .. id }
    for name, value in pairs(differences) do world.all[id][name] = value end
  end
  for _, id in ipairs(fields.done or {}) do world.done[id] = true end
  return world
end

-- Logs in with open bags.
-- saved: BaggregateCharacterDB as the game has saved it, nil for a character that is new.
-- arrival: "login", also if left out, or "reload".
local function newGame(world, saved, arrival)
  local game = { checks = {}, timers = 0 }
  local now = 1000
  local after, nextFrame = standIns.newAfter(function() return now end)
  local created, _, createFrame = standIns.newFrames(game)
  local questGlobals, quests = standIns.newQuests()
  local hook, runHooks = standIns.newHooks()
  game.quests = quests
  quests.all, quests.log, quests.done = world.all, world.log, world.done
  local character = copy(saved) or {}
  local countsFrom = 0 -- the time from which the game counts right
  local areBagsOpen = true
  local drawn = {} -- what the signs and the price row have drawn last
  local ns = {}

  local function countIn(slots, itemID)
    local count = 0
    for _, slot in ipairs(slots) do
      if slot and slot[1] == itemID then count = count + slot[2] end
    end
    return count
  end
  local function getID(itemInfo) return tonumber(tostring(itemInfo):match("%d+")) end
  local function getSlot(bag, slot)
    assert(bag == 0 and world.bags[slot] ~= nil, "there is no such slot")
    return world.bags[slot]
  end

  -- Of the signs and of the price row only when they are drawn: on the next frame, after each change in the bags and
  -- whenever Leftovers.lua asks for it. Writes down everything that ever had a check.
  local function describe(index)
    if not world.bags[index] then return "-" end
    local item = ns.readSlot(0, index) -- nil while the game does not know the bags
    local leftover = item and ns.getLeftover(item)
    return leftover and leftover.kind .. " " .. tostring(leftover.title) or "!"
  end
  local function look()
    local texts = {}
    for index = 1, #world.bags do texts[index] = describe(index) end
    return table.concat(texts, ", ")
  end
  local function newRedraw(name)
    local isQueued = false
    return function()
      if isQueued then return end
      isQueued = true
      after(0, function()
        isQueued = false
        if not areBagsOpen then return end
        drawn[name] = look()
        for text in drawn[name]:gmatch("[^,]+") do
          if text:find("%a") then game.checks[text] = true end
        end
      end)
    end
  end
  ns.redrawSigns, ns.redrawPriceRow = newRedraw("signs"), newRedraw("row")
  -- Both look at the bags themselves as soon as something changes there.
  local function redrawBoth()
    ns.redrawSigns()
    ns.redrawPriceRow()
  end
  -- As in UI.lua
  function ns.listen(frame, isNeeded)
    for event, needed in pairs(isNeeded) do
      if needed then frame:RegisterEvent(event) else frame:UnregisterEvent(event) end
    end
  end

  function game.fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
    if event == "BAG_UPDATE" and areBagsOpen then redrawBoth() end
  end
  -- In steps, because the addon looks at the bags again and again. Two frames in each, because what happens in the
  -- first can ask for a redraw.
  function game.pass(seconds)
    local stop = now + seconds
    repeat
      now = math.min(now + 0.5, stop)
      for _ = 1, 2 do nextFrame() end
    until now == stop
  end
  -- Whether the addon listens to the bags
  function game.isWatching()
    for _, frame in ipairs(created) do
      if frame.events.BAG_UPDATE then return true end
    end
    return false
  end

  function game.setBags(bags, bank)
    world.bags, world.bank = bags, bank or world.bank
    game.fire("BAG_UPDATE", 0)
    game.pass(0)
  end
  -- One more of an item, from wherever it comes
  function game.give(itemID)
    local place
    for index, slot in ipairs(world.bags) do
      if slot and slot[1] == itemID then place = index end
    end
    if place then
      world.bags[place][2] = world.bags[place][2] + 1
    else
      table.insert(world.bags, { itemID, 1 })
    end
    game.setBags(world.bags)
  end
  function game.openBags(isOpen)
    areBagsOpen = isOpen
    if isOpen then
      redrawBoth()
      game.pass(0)
    end
  end
  -- What the player sees, "!" for a quest item without a check. It has to be what is true now.
  function game.look()
    expectEqual("what the signs have drawn last", drawn.signs, look())
    expectEqual("what the price row has drawn last", drawn.row, look())
    return drawn.signs
  end
  function game.saved() return copy(character) end
  function game.savedItems()
    local items = {}
    for itemID, entry in pairs(character.leftovers or {}) do
      table.insert(items, itemID .. " " .. standIns.listFields(entry))
    end
    table.sort(items)
    return table.concat(items, "; ")
  end

  -- Which item belongs to which quest in the log, as it is saved
  function game.savedLinks()
    local links = {}
    for itemID, questID in pairs(character.handedOut or {}) do table.insert(links, itemID .. " " .. questID) end
    table.sort(links)
    return table.concat(links, "; ")
  end

  quests.fire, quests.pass, quests.runHooks = game.fire, game.pass, runHooks
  function quests.getLink(itemID) return "item " .. itemID end
  function quests.take(quest)
    for itemID, number in pairs(quest.takes or {}) do
      for index, slot in ipairs(world.bags) do
        if slot and slot[1] == itemID then
          local taken = number == "all" and slot[2] or math.min(number, slot[2])
          slot[2] = slot[2] - taken
          if number ~= "all" then number = number - taken end
          if slot[2] == 0 then world.bags[index] = false end
        end
      end
    end
    game.fire("BAG_UPDATE", 0)
  end
  function game.handIn(id, order)
    quests.openWindow(id)
    quests.handIn(id, order or "recorded")
  end

  -- Loading screens. The game tells nonsense from the beginning until a while after the end.
  local function enterWorld(isLogin, isReload)
    countsFrom, quests.isLoading = now + world.nonsense, true
    after(world.nonsense, function() quests.isLoading = now < countsFrom end)
    game.fire("PLAYER_ENTERING_WORLD", isLogin, isReload)
    game.fire("QUEST_LOG_UPDATE")
    game.fire("BAG_UPDATE", 0)
    game.pass(0)
  end
  function game.leaveWorld()
    countsFrom, quests.isLoading = math.huge, true
    game.fire("PLAYER_LEAVING_WORLD")
    game.fire("QUEST_LOG_UPDATE")
    game.fire("BAG_UPDATE", 0)
    game.pass(0)
  end
  function game.enterWorld() enterWorld(false, false) end

  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, table = table,
    CreateFrame = createFrame, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5, C_Timer = { After = function(...)
      game.timers = game.timers + 1
      after(...)
    end },
    hooksecurefunc = hook, GetTime = function() return now end,
    C_Container = strict("C_Container", {
      GetContainerNumSlots = function(bag) return bag == 0 and #world.bags or 0 end,
      GetContainerItemInfo = function(bag, index)
        local slot = getSlot(bag, index)
        if not slot or now < countsFrom then return end
        local item = ITEMS[slot[1]]
        return strict("slotInfo", {
          itemID = slot[1], hyperlink = "item " .. slot[1], itemName = item.name, quality = 1,
          isBound = not item.isUnbound, stackCount = slot[2], hasNoValue = true, iconFileID = 1,
        })
      end,
      GetContainerItemQuestInfo = function(bag, index)
        return { isQuestItem = true, questID = ITEMS[getSlot(bag, index)[1]].startsQuest, isActive = false }
      end,
    }),
    C_Item = strict("C_Item", {
      GetItemInfoInstant = function(link)
        local item = ITEMS[getID(link)]
        if item.hasNoClass then return end
        return getID(link), "type", "subtype", "", 1, item.class or 12, 0
      end,
      GetItemInfo = function(itemInfo)
        local item = ITEMS[getID(itemInfo)]
        if item.isUnloaded then return end
        return item.name, "link", 1, 1, 0, "type", "subtype", 20, "", 1, 0, item.class or 12, 0, item.bind or 4
      end,
      GetItemSpell = function(itemInfo)
        local spell = ITEMS[getID(itemInfo)].spell
        if spell then return spell, 1 end
      end,
      GetItemCount = function(itemInfo, isWithBank)
        if now < countsFrom then return 0 end
        local itemID = getID(itemInfo)
        local inBank = isWithBank and not world.isBankUnknown and countIn(world.bank, itemID) or 0
        return countIn(world.bags, itemID) + inBank
      end,
    }),
    Enum = strict("Enum", {
      ItemClass = { Armor = 4, Questitem = 12 }, ItemBind = { Quest = 4 }, QuestFrequency = { Default = 0 },
      BagIndex = { Backpack = 0 },
    }),
    BaggregateCharacterDB = character,
  }
  for name, value in pairs(questGlobals) do globals[name] = value end
  if world.optional then globals.OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION = world.optional end
  local environment = strict("_G", globals)
  for _, file in ipairs({ "Bags.lua", "GuardList.lua", "Leftovers.lua" }) do
    setfenv(assert(loadfile(file)), environment)("Baggregate", ns)
  end
  enterWorld(arrival ~= "reload", arrival == "reload")
  return game
end

-- Logs in, or logs in again with what the game has saved, and waits until everything is known.
local function settle(world, saved, arrival)
  local game = newGame(world, saved, arrival)
  game.pass(SETTLED)
  game.checks = {}
  return game
end
-- Logs in with one fang that WOLVES has left.
local function newLeftover(fields)
  fields.bags, fields.done, fields.log = fields.bags or { { FANG, 1 } }, fields.done or { WOLVES }, fields.log or {}
  local world = newWorld(fields)
  local count = 0
  for _, slot in ipairs(world.bags) do count = count + (slot and slot[1] == FANG and slot[2] or 0) end
  local saved = { leftovers = { [FANG] = { quest = WOLVES, title = "Wolves Across the Border", left = count } } }
  return settle(world, saved), world, saved
end

-- The copy of the guard list, with the numbers from the end of guard-list.md

do
  local ns = {}
  assert(loadfile("GuardList.lua"))("Baggregate", ns)
  local count, sum, first, last = 0, 0, math.huge, 0
  for itemID, isGuarded in pairs(ns.guardList) do
    assert(isGuarded == true and itemID % 1 == 0, "something else than the number of an item")
    count, sum, first, last = count + 1, sum + itemID, math.min(first, itemID), math.max(last, itemID)
  end
  expectEqual("the guard list", ("%d numbers, %d to %d, %d together"):format(count, first, last, sum),
    "864 numbers, 159 to 286104, 89315789 together")
end

-- What stays after handing in

for _, order in ipairs(ORDERS) do
  local at = ", " .. order
  for _, areBagsOpen in ipairs({ true, false }) do
    local world = newWorld({ bags = { { FANG, 11 }, { STONE, 1 } } })
    local game = settle(world)
    game.openBags(areBagsOpen)
    expectEqual("nothing is watched before" .. at, game.isWatching(), false)
    game.handIn(WOLVES, order)
    game.openBags(true)
    expectEqual("one too many" .. at, game.look(), LEFT .. ", !")
    expectEqual("what is saved" .. at, game.savedItems(),
      FANG .. " left 1, quest 5001, title Wolves Across the Border")
    expectEqual("the bags are watched" .. at, game.isWatching(), true)
  end

  for name, fangs in pairs({ ["exactly enough"] = 10, ["one too many"] = 11 }) do
    local world = newWorld({ bags = { { FANG, fangs }, { STONE, 1 } }, quests = { [WOLVES] = {
      takes = { [FANG] = "all" } } } })
    local game = settle(world)
    game.handIn(WOLVES, order)
    expectEqual(("the quest takes %s%s"):format(name, at), game.look(), "-, !")
    if order ~= "items last" then -- there the game counts the quest as done before it takes them
      expectEqual("a check meanwhile" .. at, next(game.checks), nil)
    end
    expectEqual("nothing is saved" .. at, game.savedItems(), "")
    expectEqual("nothing is watched any more" .. at, game.isWatching(), false)
    game.setBags({ { FANG, 1 }, { STONE, 1 } })
    expectEqual("fangs that come later" .. at, game.look(), "!, !")
  end

  -- Two kinds of items, and only one of them is left.
  local world = newWorld({ bags = { { FANG, 12 }, { STONE, 3 } }, log = { WOLVES, DELIVERY, KOBOLDS },
    quests = { [WOLVES] = { takes = { [FANG] = 10, [STONE] = 3 } } } })
  local game = settle(world)
  game.handIn(WOLVES, order)
  expectEqual("two kinds of items" .. at, game.look(), LEFT .. ", -")

  -- "The game is late"
  world = newWorld({ bags = { { FANG, 11 } } })
  game = settle(world)
  game.quests.isFlagLate = true
  game.handIn(WOLVES, order)
  game.pass(30)
  expectEqual("the game is late" .. at, game.look(), "!")
  expectEqual("no check until then" .. at, next(game.checks), nil)
  world.done[WOLVES] = true
  game.fire(order == "removed first" and "QUEST_TURNED_IN" or "QUEST_LOG_UPDATE", WOLVES, 170, 0)
  game.pass(0)
  expectEqual("the game counts the quest as done" .. at, game.look(), LEFT)
end

-- "Abandoned"
do
  local world = newWorld({ bags = { { FANG, 8 } } })
  local game = settle(world)
  game.quests.openWindow(WOLVES)
  game.quests.abandon(WOLVES)
  expectEqual("abandoned", game.look(), "!")
  local other = settle(world, game.saved())
  expectEqual("abandoned, after a login", other.look(), "!")
  expectEqual("abandoned, what is saved after a login", other.savedItems(), "")
  game.leaveWorld()
  game.enterWorld()
  game.pass(SETTLED)
  expectEqual("abandoned, what is saved after a loading screen", game.savedItems(), "")
  expectEqual("abandoned, nothing is watched", game.isWatching(), false)

  for _, wasNoted in ipairs({ true, false }) do -- accepted once more, before and after a loading screen
    world = newWorld({ bags = { { FANG, 8 } } })
    game = settle(world)
    game.quests.openWindow(WOLVES)
    game.quests.abandon(WOLVES)
    if not wasNoted then game = settle(world, game.saved(), "reload") end
    game.quests.accept(WOLVES)
    expectEqual("accepted once more", game.savedItems(), "")
    game.setBags({ { FANG, 11 } })
    game.handIn(WOLVES)
    expectEqual("handed in at last", game.look(), LEFT)
    expectEqual("no check before", next(game.checks, LEFT), nil)
  end
end

-- The second of the two events finds nothing any more, whatever has happened since the first one.
do
  local game = settle(newWorld({ bags = { { FANG, 11 } } }))
  game.handIn(WOLVES, "never")
  game.setBags({ { FANG, 2 } })
  game.fire("QUEST_TURNED_IN", WOLVES, 170, 0)
  game.pass(0)
  expectEqual("one more before the second event", game.look() .. game.savedItems(), "!")
end

do -- all of them are gone when the first event comes
  local game = settle(newWorld({ bags = { { FANG, 10 } } }))
  game.quests.openWindow(WOLVES)
  game.setBags({ false })
  game.fire("QUEST_REMOVED", WOLVES, false)
  expectEqual("nothing is noted if nothing is there", game.savedItems(), "")
end

-- Without the window the game does not name the items.
do
  local game = settle(newWorld({ bags = { { FANG, 11 } } }))
  game.quests.handIn(WOLVES, "recorded")
  expectEqual("handed in without its window", game.look(), "!")
end
-- A quest that takes nothing, right after a look at the window of another one
do
  local game = settle(newWorld({ bags = { { FANG, 5 } }, log = { WOLVES, DELIVERY } }))
  game.quests.openWindow(WOLVES)
  game.handIn(DELIVERY)
  game.quests.abandon(WOLVES)
  expectEqual("what another quest has shown", game.look(), "!")
end

-- "Repeatable quest", and where the game does not say whether it is one
for name, quest in pairs({
  ["by its own word"] = { isRepeatable = true }, ["every day"] = { frequency = 1 }, ["every week"] = { frequency = 2 },
  ["not in the log"] = { hasNoInfo = true },
}) do
  for _, order in ipairs(ORDERS) do
    local game = settle(newWorld({ bags = { { FANG, 11 } }, quests = { [WOLVES] = quest } }))
    game.handIn(WOLVES, order)
    expectEqual(("repeatable, %s, %s"):format(name, order), game.look() .. game.savedItems(), "!")
  end
end
do
  local game = settle(newWorld({ bags = { { FANG, 11 } } }))
  game.quests.unloaded[WOLVES] = true
  game.quests.openWindow(WOLVES)
  game.quests.unloaded[WOLVES] = nil
  game.quests.handIn(WOLVES, "recorded")
  expectEqual("no data while the window is open", game.look(), "!")

  -- The game counts it as done from the last time, and would do so after abandoning it too.
  game = settle(newWorld({ bags = { { FANG, 11 } }, done = { WOLVES } }))
  game.quests.openWindow(WOLVES)
  game.quests.abandon(WOLVES)
  expectEqual("abandoned at the second time", game.look(), "!")
end

-- Items that rule A does not mean
for name, itemID in pairs({ ["with a use"] = TORCH, ["another class"] = CLOTH, ["another bind type"] = BADGE }) do
  local game = settle(newWorld({ bags = { { itemID, 11 } }, quests = { [WOLVES] = { takes = { [itemID] = 10 } } } }))
  game.handIn(WOLVES)
  expectEqual("an item " .. name, game.look() .. game.savedItems(), "!")
end
do
  local game = settle(newWorld({ bags = { { FANG, 11 } }, quests = { [WOLVES] = { hasNoItemIDs = true } } }))
  game.handIn(WOLVES)
  expectEqual("an item without its number", game.look() .. game.savedItems(), "!")

  game = settle(newWorld({ bags = { { FANG, 11 } } }))
  ITEMS[FANG].isUnloaded = true
  game.handIn(WOLVES)
  ITEMS[FANG].isUnloaded = nil
  expectEqual("an item that the game does not know", game.look() .. game.savedItems(), "!")
end

-- "More arrive"
for _, areBagsOpen in ipairs({ true, false }) do
  local at = areBagsOpen and "" or ", bags closed"
  -- changes: the number of fangs after each of them. expected: what is seen at the end
  for _, case in ipairs({
    { "one more", { 2 }, "!" }, { "one more, and one destroyed", { 2, 1 }, "!" },
    { "used up and handed out again", { 0, 1 }, "!" },
    { "one of three used up", { 2 }, LEFT, 3 }, { "used up and handed out again, of three", { 2, 3 }, "!", 3 },
    { "all but one used up", { 2, 1 }, LEFT, 3 },
  }) do
    local game = newLeftover({ bags = { { FANG, case[4] or 1 } } })
    expectEqual("before " .. case[1], game.look(), LEFT)
    game.openBags(areBagsOpen)
    for _, number in ipairs(case[2]) do game.setBags({ number > 0 and { FANG, number } }) end
    game.openBags(true)
    expectEqual(case[1] .. at, game.look(), case[3])
  end
end
do -- the signs are drawn before the addon has looked at the number again
  local game, world = newLeftover({})
  game.fire("QUEST_LOG_UPDATE")
  world.bags = { { FANG, 2 } }
  game.fire("BAG_UPDATE", 0)
  game.pass(0)
  expectEqual("one more, drawn at once", game.look(), "!")
end
-- The same after a loading screen, until the game has settled. It tells what is in the bags only after a while, and
-- then without an event. There is always something else in them too, such as the Hearthstone.
-- noted, there, steps, expected at the end
--   noted, there: how many the game has saved as left over, and how many there are: fewer if the quest has taken its
--     items in the moment of the loading screen
--   steps: list of { seconds to wait, the number of fangs from then on or the event that comes }
for name, case in pairs({
  ["nothing happens"] = { 3, 3, {}, LEFT },
  ["one of three destroyed"] = { 3, 3, { { 3.5, 2 } }, LEFT }, ["all destroyed"] = { 3, 3, { { 3.5, 0 } }, "-" },
  ["destroyed and handed out anew"] = { 1, 1, { { 3.5, 0 }, { 0.5, 1 } }, "!" },
  ["some destroyed and as many handed out"] = { 3, 3, { { 3.5, 1 }, { 0.5, 3 } }, "!" },
  ["destroyed at the last moment"] = { 1, 1, { { 7.7, 0 }, { 0.1, 1 } }, "!" },
  ["one more, and one destroyed"] = { 1, 1, { { 3.5, 2 }, { 0.5, 1 } }, "!" },
  ["one more at once, and one destroyed"] = { 1, 2, { { 3.5, 1 } }, "!" },
  ["the quest takes the others"] = { 11, 1, {}, LEFT }, ["the quest takes all"] = { 11, 0, {}, "-" },
  ["and more come"] = { 11, 1, { { 3.5, 4 } }, "!" },
  ["and more come with a quest"] = { 11, 1, { { 3.5, "QUEST_ACCEPTED" }, { 0.5, 4 } }, "!" },
  ["and all, and more come"] = { 11, 0, { { 3.5, 3 } }, "!" },
  ["and all, and more come with a quest"] = { 11, 0, { { 3.5, "QUEST_ACCEPTED" }, { 0.5, 3 } }, "!" },
  ["loot before the game tells anything"] = { 11, 0, { { 1, "LOOT_READY" }, { 0.5, 3 } }, "!" },
}) do
  for _, arrival in ipairs({ "login", "reload", "loading screen" }) do
    local at = (", %s, %s"):format(name, arrival)
    local function getBags(number) return { number > 0 and { FANG, number }, { STONE, 1 } } end
    local world = newWorld({ bags = getBags(case[1]), done = { WOLVES }, log = {} })
    local saved = { leftovers = { [FANG] = { quest = WOLVES, title = "Wolves Across the Border", left = case[1] } } }
    local game
    if arrival == "loading screen" then
      game = settle(world, saved)
      expectEqual("before" .. at, game.look(), LEFT .. ", !")
      game.leaveWorld()
      world.bags = getBags(case[2])
      game.enterWorld()
    else
      world.bags = getBags(case[2])
      game = newGame(world, saved, arrival)
    end
    game.checks = {}
    local passed = 0
    for _, step in ipairs(case[3]) do
      game.pass(step[1])
      passed = passed + step[1]
      if type(step[2]) == "string" then game.fire(step[2], DELIVERY) else game.setBags(getBags(step[2])) end
    end
    game.pass(SETTLED - 0.1 - passed)
    expectEqual("a check before the game has settled" .. at, next(game.checks), nil)
    game.pass(0.1)
    expectEqual("after that" .. at, game.look(), case[4] .. ", !")
    expectEqual("whether it is noted" .. at, game.savedItems() ~= "", case[4] == LEFT)
    game.setBags(getBags(1))
    expectEqual("one left in the end" .. at, game.look(), (case[4] == LEFT and LEFT or "!") .. ", !")
  end
end
-- Another loading screen begins before the game has settled. noted, then how many fangs there are after the first one,
-- when that second one begins, and after it. A quest of the log has handed out what is new.
for name, case in pairs({
  ["destroyed, and a new one"] = { 1, 1, 0, 1, "!" }, ["two of three destroyed, and new ones"] = { 3, 3, 1, 3, "!" },
  ["the quest takes the others, and new ones"] = { 11, 1, 1, 4, "!" }, ["nothing happens"] = { 3, 3, 3, 3, LEFT },
}) do
  for _, arrival in ipairs({ "loading screen", "reload" }) do
    local at = (", %s, %s"):format(name, arrival)
    local function getBags(number) return { number > 0 and { FANG, number }, { STONE, 1 } } end
    local world = newWorld({ bags = getBags(case[1]), done = { WOLVES }, log = {} })
    local game = settle(world, { leftovers = { [FANG] = { quest = WOLVES, title = "Wolves Across the Border",
      left = case[1] } } })
    game.leaveWorld()
    world.bags = getBags(case[2])
    game.enterWorld()
    game.pass(4)
    game.setBags(getBags(case[3]))
    game.pass(0.5)
    if case[5] ~= LEFT then
      game.quests.clickAccept(MILL)
      game.quests.accept(MILL)
    end
    game.leaveWorld()
    world.bags = getBags(case[4])
    if arrival == "reload" then game = newGame(world, game.saved(), "reload") else game.enterWorld() end
    game.pass(SETTLED)
    expectEqual("a second loading screen" .. at, game.look(), case[5] .. ", !")
    expectEqual("noted after a second loading screen" .. at, game.savedItems() ~= "", case[5] == LEFT)
  end
end

do -- What does not count as gone when a second one begins: what is in the bank, and what a quest has just taken.
  local world = newWorld({ bags = { { FANG, 1 } }, bank = { { FANG, 2 } }, done = { WOLVES }, log = {} })
  local game = settle(world, { leftovers = { [FANG] = { quest = WOLVES, title = "Wolves Across the Border",
    left = 3 } } })
  for _ = 1, 2 do
    game.leaveWorld()
    game.enterWorld()
    game.pass(4)
  end
  game.pass(4)
  expectEqual("two of three in the bank, and two loading screens", game.look(), LEFT)

  world = newWorld({ bags = { { FANG, 11 }, { STONE, 1 } }, done = { MILL } })
  game = settle(world, { leftovers = { [STONE] = { quest = MILL, title = "The Old Mill", left = 1 } } })
  game.leaveWorld()
  game.enterWorld()
  game.pass(3.5)
  game.handIn(WOLVES)
  game.leaveWorld()
  game.enterWorld()
  game.pass(SETTLED)
  expectEqual("handed in between two loading screens", game.look(), LEFT .. ", surplus The Old Mill")

  -- What was seen after an earlier one does not count for what is noted later.
  game = newLeftover({ log = { TROLLS } })
  game.setBags({ { FANG, 5 } })
  game.handIn(TROLLS)
  game.leaveWorld()
  game.enterWorld()
  game.pass(SETTLED)
  expectEqual("noted for a later quest, and a loading screen", game.look(), "surplus Trolls in the Hills")
end

-- What happens during a loading screen, or right after it and before the game knows the bags, never costs more than the
-- note of the item that it is about. Three items are left over, one of them partly in the bank, and a quest that is
-- handed in leaves a fourth one.
for name, case in pairs({
  ["nothing"] = { {}, LEFT }, ["the quest leaves the log"] = { { "handed in" }, "surplus Kobold Candles" },
  ["and the next one comes into the log"] = { { "handed in", "QUEST_ACCEPTED" }, "!" },
  ["a quest comes into the log"] = { { "QUEST_ACCEPTED" } }, ["loot"] = { { "LOOT_READY" } },
  ["another quest is abandoned"] = { { "QUEST_REMOVED" } },
}) do
  for _, moment in ipairs({ "during it", "in its last frame" }) do
    for _, arrival in ipairs({ "loading screen", "login" }) do
      local at = (", %s, %s, %s"):format(name, moment, arrival)
      local OLDER = { { FANG, 1 }, { STONE, 2 }, { PACKAGE, 3 } }
      local leftovers = {}
      for _, slot in ipairs(OLDER) do
        leftovers[slot[1] ] = { quest = WOLVES, title = "Wolves Across the Border", left = slot[2] }
      end
      local world = newWorld({ bags = { OLDER[1], OLDER[2], { PACKAGE, 1 }, { WOLF_MEAT, 6 } },
        bank = { { PACKAGE, 2 } }, done = { WOLVES }, log = { KOBOLDS },
        quests = { [KOBOLDS] = { goals = {}, takes = { [WOLF_MEAT] = 5 } } } })
      local game = settle(world, { leftovers = leftovers })
      local function act()
        for _, event in ipairs(case[1]) do
          if event == "handed in" then
            world.bags[4][2], world.log[1], world.done[KOBOLDS] = 1, nil, true
            game.fire("BAG_UPDATE", 0)
            game.fire("QUEST_REMOVED", KOBOLDS, false)
          else
            game.fire(event, DELIVERY)
          end
        end
      end
      if case[1][1] == "handed in" then
        game.quests.openWindow(KOBOLDS)
        game.fire("QUEST_TURNED_IN", KOBOLDS, 170, 0)
      end
      game.leaveWorld()
      if moment == "during it" then act() end
      if arrival == "login" then game = newGame(world, game.saved()) else game.enterWorld() end
      if moment ~= "during it" then act() end
      game.pass(SETTLED)
      -- The note of the fourth item may be lost if something new has come before the game knew the bags.
      local fourth = case[1][1] ~= "handed in" and "!" or moment == "during it" and "surplus Kobold Candles" or case[2]
      expectEqual("what is left" .. at, game.look(), (LEFT .. ", "):rep(3) .. fourth)
    end
  end
end

-- On a slow computer the bags are there late.
for _, seconds in ipairs({ 0, 0.2, 2.6, 4.9, 5, 7, 20, 50 }) do
  for _, arrival in ipairs({ "login", "reload" }) do
    local at = (", the bags after %g seconds, %s"):format(seconds, arrival)
    local _, world, saved = newLeftover({ bags = { { FANG, 1 }, { STONE, 1 } } })
    world.nonsense = seconds
    local game = newGame(world, saved, arrival)
    game.pass(seconds + 4.9)
    expectEqual("before the game has settled" .. at, game.look() .. tostring(next(game.checks)), "!, !nil")
    game.pass(0.6) -- up to half a second until a look finds them
    expectEqual("the game has settled" .. at, game.look(), LEFT .. ", !")
  end
end
do -- Once the game has settled, nobody looks again and again any more.
  local game = newLeftover({})
  local before = game.timers
  game.pass(120)
  expectEqual("timers after the game has settled", game.timers - before, 0)
end
do -- They stay empty. Nobody waits for them longer than a minute.
  local _, world, saved = newLeftover({})
  world.bags = {}
  local game = newGame(world, saved)
  game.pass(59.9)
  expectEqual("empty bags, what is noted", game.savedItems() ~= "", true)
  game.pass(0.1)
  expectEqual("empty bags for a minute", game.savedItems() .. tostring(game.isWatching()), "false")
  game.quests.clickAccept(CELLAR)
  game.quests.accept(CELLAR)
  game.give(TORCH)
  game.pass(2)
  game.handIn(CELLAR)
  expectEqual("what comes after that minute", game.look(), BELONGS)
end

do -- What is in the bank does not hide that something has come and gone.
  local world = newWorld({ bags = { { FANG, 1 } }, bank = { { FANG, 2 } }, done = { WOLVES }, log = {} })
  local saved = { leftovers = { [FANG] = { quest = WOLVES, title = "Wolves Across the Border", left = 3 } } }
  local game = newGame(world, saved)
  game.pass(4)
  game.setBags({ false })
  game.setBags({ { FANG, 1 } })
  game.pass(4)
  expectEqual("two of three in the bank, and the third one is new", game.look() .. game.savedItems(), "!")

  -- And it is no new item if the game gets to know the bank only after the bags.
  world.isBankUnknown = true
  game = newGame(world, saved)
  game.pass(4)
  world.isBankUnknown = nil
  game.pass(4)
  expectEqual("two of three in the bank, known later", game.look(), LEFT)

  -- One more has come during the loading screen. That one destroyed as many right after it changes nothing.
  world = newWorld({ bags = { { FANG, 1 } }, bank = { { FANG, 1 } }, done = { WOLVES }, log = {} })
  game = settle(world, { leftovers = { [FANG] = { quest = WOLVES, title = "Wolves Across the Border", left = 2 } } })
  expectEqual("one of two in the bank", game.look(), LEFT)
  game.quests.clickAccept(MILL)
  game.quests.accept(MILL)
  game.leaveWorld()
  world.bags = { { FANG, 2 } }
  game.enterWorld()
  game.pass(4)
  game.setBags({ { FANG, 1 } })
  game.pass(4)
  expectEqual("one of two in the bank, and a third one in the loading screen", game.look() .. game.savedItems(), "!")
end
do -- The new one comes in the last frame of the five seconds.
  local game, world = newLeftover({})
  game.enterWorld()
  game.pass(SETTLED - 0.2)
  game.setBags({ false })
  game.pass(0.1)
  world.bags = { { FANG, 1 } }
  game.fire("BAG_UPDATE", 0)
  game.pass(0.1)
  expectEqual("destroyed and handed out anew in the last frame", game.look(), "!")
end
for _, arrival in ipairs({ "login", "reload" }) do
  local _, world, saved = newLeftover({})
  local game = newGame(world, saved, arrival)
  game.pass(1)
  game.setBags({ { FANG, 2 } })
  game.pass(7)
  expectEqual("one more right after a " .. arrival, game.look(), "!")
  game.setBags({ { FANG, 1 } })
  expectEqual("and one destroyed, after a " .. arrival, game.look(), "!")
  expectEqual("a check meanwhile, after a " .. arrival, next(game.checks), nil)
end

-- "Moved, split or put into the bank"
do
  local game, world, saved = newLeftover({ bags = { { FANG, 3 }, false, false } })
  local WAYS = {
    { "moved", { false, false, { FANG, 3 } } }, { "split", { { FANG, 1 }, false, { FANG, 2 } } },
    { "one into the bank", { { FANG, 1 }, false, { FANG, 1 } }, { { FANG, 1 } } },
    { "all into the bank", { false, false, false }, { { FANG, 3 } } },
    { "two out of the bank", { false, { FANG, 2 }, false }, { { FANG, 1 } } },
    { "all out of the bank", { { FANG, 3 }, false, false }, {} },
  }
  for _, way in ipairs(WAYS) do
    game.setBags(way[2], way[3])
    for index, slot in ipairs(way[2]) do
      expectEqual(("%s, slot %d"):format(way[1], index), select(index, (game.look() .. ", "):match(
        "(.-), (.-), (.-), ")), slot and LEFT or "-")
    end
  end
  -- A client that does not know what is in the bank
  world.isBankUnknown = true
  game = settle(world, saved)
  game.setBags({ false, false, false }, { { FANG, 3 } })
  game.setBags({ { FANG, 3 }, false, false }, {})
  expectEqual("out of a bank that the game does not know", game.look(), "!, -, -")
end

-- The quest is accepted again.
do
  local game = newLeftover({})
  game.quests.accept(WOLVES)
  expectEqual("the quest is accepted again", game.look() .. game.savedItems(), "!")
  game.quests.abandon(WOLVES)
  expectEqual("and abandoned", game.look(), "!")
end

-- "Reload in between": the events of the recorded order, and what the game does without telling if the player reloads
-- before one of them.
for _, arrival in ipairs({ "reload", "login" }) do
  for _, left in ipairs({ 1, 0 }) do
    local STEPS = {
      { "with the window open", function() end },
      { "after QUEST_TURNED_IN", function(game) game.fire("QUEST_TURNED_IN", WOLVES, 170, 0) end },
      { "after the items are gone", function(game) game.setBags({ left > 0 and { FANG, left } }) end },
      { "after QUEST_REMOVED", function(game, world)
        table.remove(world.log)
        game.fire("QUEST_REMOVED", WOLVES, false)
      end },
      { "after the game counts it as done", function(_, world) world.done[WOLVES] = true end },
    }
    for last = 1, #STEPS do
      local at = ("%s %s, %d left"):format(arrival, STEPS[last][1], left)
      local world = newWorld({ bags = { { FANG, 10 + left } } })
      local game = settle(world)
      game.quests.openWindow(WOLVES)
      for step = 1, last do STEPS[step][2](game, world) end
      local saved = game.saved()
      if last > 1 then -- the server goes on
        world.bags, world.log, world.done = { left > 0 and { FANG, left } }, {}, { [WOLVES] = true }
      end
      local other = newGame(world, saved, arrival)
      expectEqual(at .. ", at once", other.look(), left > 0 and "!" or last > 1 and "-" or "!")
      other.pass(SETTLED)
      if last == 1 then
        expectEqual(at, other.look(), "!")
        other.handIn(WOLVES)
      end
      expectEqual(at .. ", afterwards", other.look(), left > 0 and LEFT or "-")
    end
  end
end

-- "Another character"
do
  local game = settle(newWorld({ bags = { { FANG, 1 } } }))
  expectEqual("another character", game.look() .. game.savedItems(), "!")
end

-- Damaged tables, and one that v0.0.8-alpha has saved again, which leaves the field as it is
do
  local function newEntry(fields)
    local entry = { quest = WOLVES, title = "Wolves Across the Border", left = 1 }
    for name, value in pairs(fields or {}) do entry[name] = value ~= "none" and value or nil end
    return entry
  end
  for name, table in pairs({
    ["a text"] = "leftovers", ["a number"] = 5, ["false"] = false, ["no entry"] = { [FANG] = 5 },
    ["an empty entry"] = { [FANG] = {} }, ["no quest"] = { [FANG] = newEntry({ quest = "none" }) },
    ["no title"] = { [FANG] = newEntry({ title = "none" }) }, ["no number"] = { [FANG] = newEntry({ left = "none" }) },
    ["a number as a text"] = { [FANG] = newEntry({ left = "1" }) }, ["another title"] = { [FANG] = newEntry({
      title = {} }) }, ["another quest"] = { [FANG] = newEntry({ quest = "5001" }) },
    ["an item as a text"] = { [tostring(FANG)] = newEntry() },
  }) do
    local world = newWorld({ bags = { { FANG, 1 } }, done = { WOLVES }, log = {} })
    local game = settle(world, { leftovers = table })
    expectEqual("damaged, " .. name, game.look(), "!")
    expectEqual("damaged, watched, " .. name, game.isWatching(), false)
    world.done[WOLVES] = nil
    game.quests.accept(WOLVES)
    game.setBags({ { FANG, 11 } })
    game.handIn(WOLVES)
    expectEqual("handed in after a damaged table, " .. name, game.look(), LEFT)
    expectEqual("the login after a damaged table, " .. name, settle(world, game.saved()).look(), LEFT)
  end

  local world = newWorld({ bags = { { FANG, 1 }, { STONE, 1 } }, done = { WOLVES }, log = {} })
  local game = settle(world, { leftovers = { [FANG] = newEntry(), [STONE] = 5 } })
  expectEqual("one damaged entry", game.look(), LEFT .. ", !")

  for number, expected in pairs({ [1] = LEFT, [2] = LEFT, [3] = LEFT, [4] = "!" }) do
    world = newWorld({ bags = { { FANG, number } }, done = { WOLVES }, log = {} })
    local saved = { trackerWindow = { isOpen = false }, leftovers = { [FANG] = newEntry({ left = 3 }) } }
    game = settle(world, saved)
    expectEqual(("%d of 3 after playing with v0.0.8-alpha"):format(number), game.look(), expected)
    expectEqual("the other saved table", game.saved().trackerWindow.isOpen, false)
  end
end

-- What starts a finished quest

for name, itemID in pairs({ letter = LETTER, sword = SWORD, ["quest item"] = SCROLL }) do
  -- expected, then the fields of the world
  for case, fields in pairs({
    ["done"] = { STARTS, { done = { CARAVAN }, log = {} } },
    ["done, with a delivery in the log"] = { STARTS, { done = { CARAVAN }, log = { DELIVERY } } },
    ["not done"] = { "!", { log = {} } },
    ["in the log"] = { "!", { log = { CARAVAN } } },
    ["done and in the log again"] = { "!", { done = { CARAVAN }, log = { CARAVAN } } },
    ["repeatable"] = { "!", { done = { CARAVAN }, log = {}, quests = { [CARAVAN] = { isRepeatable = true } } } },
    ["asked for by another quest"] = { "!", { done = { CARAVAN }, log = { TROLLS }, quests = { [TROLLS] = {
      goals = { { "0/1 " .. ITEMS[itemID].name, "item" } } } } } },
  }) do
    fields[2].bags = { { itemID, 1 } }
    local game = settle(newWorld(fields[2]))
    expectEqual(("a %s that starts a quest, %s"):format(name, case), game.look(), fields[1])
  end

  ITEMS[itemID].isUnbound = true
  local game = settle(newWorld({ bags = { { itemID, 1 } }, done = { CARAVAN }, log = {} }))
  expectEqual(("a %s that is not bound"):format(name), game.look(), "!")
  ITEMS[itemID].isUnbound = nil
end

do -- "Left over, and starts another quest"
  local world = newWorld({ bags = { { SCROLL, 11 } }, quests = { [WOLVES] = { takes = { [SCROLL] = 10 } } } })
  local game = settle(world)
  game.handIn(WOLVES)
  expectEqual("left over, and starts another quest", game.look(), "!")
  expectEqual("it is noted all the same", game.savedItems(),
    SCROLL .. " left 1, quest 5001, title Wolves Across the Border")
  game.quests.accept(CARAVAN)
  expectEqual("the other quest is in the log", game.look(), "!")
  game.handIn(CARAVAN)
  expectEqual("the other quest is done too", game.look(), STARTS)
end

-- The data of the quest is missing at first. The game is asked once.
for _, answer in ipairs({ "later", "inside", "refused", "never", "without a title" }) do
  local world = newWorld({ bags = { { LETTER, 1 }, { SWORD, 1 } }, done = { CARAVAN }, log = {} })
  local game = newGame(world)
  game.quests.unloaded[CARAVAN] = true
  game.quests.answer = (answer == "inside" or answer == "refused") and answer or nil
  if answer == "without a title" then world.all[CARAVAN].title = nil end
  game.pass(SETTLED)
  if answer ~= "inside" then expectEqual("no data, " .. answer, game.look(), "!, !") end
  if answer == "later" or answer == "without a title" then
    game.quests.unloaded[CARAVAN] = nil
    game.fire("QUEST_DATA_LOAD_RESULT", CARAVAN, true)
    game.pass(0)
  end
  for _ = 1, 5 do
    game.fire("QUEST_LOG_UPDATE")
    game.pass(1)
  end
  local expected = (answer == "later" or answer == "inside") and STARTS
    or answer == "without a title" and "starter nil" or "!"
  expectEqual("the data of a starter, " .. answer, game.look(), expected .. ", " .. expected)
  expectEqual("asked for once, " .. answer, table.concat(game.quests.requested, " "), tostring(CARAVAN))
end

-- What came for a quest

-- The player clicks on Accept, and 0.2 seconds later the quest is in the log.
-- itemID, seconds: what the quest hands out, and how long after that it arrives, or before it if below 0
local function accept(game, questID, itemID, seconds)
  game.quests.clickAccept(questID)
  if seconds and seconds < 0 then
    game.pass(0.2 + seconds)
    game.give(itemID)
    game.pass(-seconds)
  else
    game.pass(0.2)
  end
  game.quests.accept(questID)
  if seconds and seconds >= 0 then
    game.pass(seconds)
    game.give(itemID)
  end
  game.pass(4)
end

-- "Something to use" and "Days between"
for _, seconds in ipairs({ -0.1, 0, 0.3, 0.9, 1.1, 3 }) do -- more than a second late is not certain any more
  for _, way in ipairs({ "at once", "loading screen", "reload", "login" }) do
    for index, order in ipairs(ORDERS) do
      local at = (", %g seconds later, %s, %s"):format(seconds, way, order)
      local itemID = index % 2 == 0 and TORCH or PACKAGE
      local isLinked = seconds < 1
      local world = newWorld({ log = { DELIVERY, KOBOLDS } })
      local game = settle(world)
      accept(game, CELLAR, itemID, seconds)
      expectEqual("in the log" .. at, game.look(), "!")
      expectEqual("the link" .. at, game.savedLinks(), isLinked and itemID .. " 5006" or "")
      if way == "loading screen" then
        game.leaveWorld()
        game.enterWorld()
        game.pass(SETTLED)
      elseif way ~= "at once" then
        expectEqual("a check before" .. at, next(game.checks), nil)
        game = settle(world, game.saved(), way)
      end
      expectEqual("a check before it is handed in" .. at, game.look() .. tostring(next(game.checks)), "!nil")
      game.handIn(CELLAR, order)
      expectEqual("what came for a quest" .. at, game.look(), isLinked and BELONGS or "!")
      expectEqual("the link afterwards" .. at, game.savedLinks(), "")
      expectEqual("what is saved" .. at, game.savedItems(), isLinked and itemID
        .. " isHandedOut true, left 1, quest 5006, title The Burning Cellar" or "")
      expectEqual("after one more login" .. at, settle(world, game.saved()).look(), isLinked and BELONGS or "!")
    end
  end
end

-- On a slow server the quest log is there only with the bags, after more than five seconds. Nothing else is noted.
for _, arrival in ipairs({ "login", "reload" }) do
  local world = newWorld({ log = {} })
  local game = settle(world)
  accept(game, CELLAR, TORCH, 0.3)
  world.nonsense = 6
  table.remove(world.log)
  game = newGame(world, game.saved(), arrival)
  game.pass(5.9)
  table.insert(world.log, CELLAR)
  game.fire("QUEST_LOG_UPDATE")
  game.pass(6)
  expectEqual("the link after a slow " .. arrival, game.savedLinks(), "900003 5006")
  game.handIn(CELLAR)
  expectEqual("what came for a quest, after a slow " .. arrival, game.look(), BELONGS)
end

-- The usable item of the quest. expected, then the fields of the quest and what is in the bags
for name, case in pairs({
  ["the torch of the quest"] = { BELONGS, { usable = TORCH } },
  ["one without a use of its own"] = { BELONGS, { usable = PACKAGE }, { { PACKAGE, 3 } } },
  ["and the quest takes something"] = { BELONGS .. ", surplus The Burning Cellar", { usable = TORCH,
    takes = { [FANG] = 2 } }, { { TORCH, 1 }, { FANG, 3 } } },
  ["and the quest takes some of them"] = { BELONGS, { usable = TORCH, takes = { [TORCH] = 2 } }, { { TORCH, 3 } } },
  ["and the quest takes all of them"] = { "-", { usable = TORCH, takes = { [TORCH] = 3 } }, { { TORCH, 3 } } },
  ["another class"] = { "!", { usable = CLOTH }, { { CLOTH, 1 } } },
  ["not bound to a quest"] = { "!", { usable = BADGE }, { { BADGE, 1 } } },
  ["one that the game does not name"] = { "!", { usable = TORCH, hasNoLink = true } },
  ["one that is not there"] = { "!", { usable = TORCH }, { { FANG, 1 } } },
  ["one of the guard list"] = { "!", { usable = 750 }, { { 750, 1 } } },
  ["one that starts another quest"] = { "!", { usable = SCROLL }, { { SCROLL, 1 } } },
  ["a quest that can be repeated"] = { "!", { usable = TORCH, isRepeatable = true } },
  ["a quest of every day"] = { "!", { usable = TORCH, frequency = 1 } },
}) do
  for _, order in ipairs(ORDERS) do
    local game = settle(newWorld({ bags = copy(case[3]) or { { TORCH, 1 } }, log = { DELIVERY, CELLAR },
      quests = { [CELLAR] = case[2] } }))
    game.handIn(CELLAR, order)
    expectEqual(("the usable item, %s, %s"):format(name, order), game.look(), case[1])
  end
end
do -- a window for handing in without a quest in the log
  local world = newWorld({ bags = { { TORCH, 1 } }, log = {}, quests = { [CELLAR] = { usable = TORCH } } })
  local game = settle(world)
  game.quests.openWindow(CELLAR)
  world.done[CELLAR] = true
  game.fire("QUEST_TURNED_IN", CELLAR, 170, 0)
  game.pass(0)
  expectEqual("a quest that is not in the log", game.look() .. game.savedItems(), "!")

  -- The second page still tells the items of the quest before.
  game = settle(newWorld({ bags = { { FANG, 5 }, { TORCH, 1 } }, log = { WOLVES, CELLAR }, quests = {
    [CELLAR] = { usable = TORCH } } }))
  game.quests.openWindow(WOLVES)
  game.handIn(CELLAR)
  game.quests.abandon(WOLVES)
  expectEqual("what another quest has shown before", game.look(), "!, " .. BELONGS)
end

-- When it is not certain for which quest an item has come. What happens is written down in short: a number is a time
-- to wait, "item" the arrival of a torch.
local STEPS = {
  ["click"] = function(game) game.quests.clickAccept(CELLAR) end,
  ["accepted"] = function(game) game.quests.accept(CELLAR) end,
  ["other click"] = function(game) game.quests.clickAccept(MILL) end,
  ["other accepted"] = function(game) game.quests.accept(MILL) end,
  ["other abandoned"] = function(game) game.quests.abandon(MILL) end,
  ["handed in"] = function(game) game.handIn(DELIVERY, "never") end,
  ["other handed in late"] = function(game) game.fire("QUEST_TURNED_IN", WOLVES, 170, 0) end, -- see own_frames.lua
  ["loot"] = function(game) game.fire("LOOT_READY", true) end,
  ["loading"] = function(game)
    game.leaveWorld()
    game.enterWorld()
    game.pass(SETTLED)
  end,
  ["item"] = function(game) game.give(TORCH) end,
}
for steps, expected in pairs({
  ["click, 0.2, accepted, item"] = "900003 5006",
  ["click, 0.1, click, 0.1, accepted, item"] = "900003 5006", -- a double click
  ["other click, 0.2, other accepted, 5, click, 0.2, accepted, item"] = "900003 5006",
  ["click, 0.2, accepted, item, 1, other click, 0.2, other accepted"] = "900003 5006",
  ["click, 0.2, accepted, item, 9, other click, 0.2, other accepted"] = "900003 5006",
  ["other accepted, 9, click, 0.2, accepted, other handed in late, item"] = "900003 5006",
  ["loot, 5, click, 0.2, accepted, item"] = "900003 5006",

  ["accepted, item"] = "", -- without the click
  ["click, 0.2, accepted"] = "",
  ["click, 0.1, other click, 0.1, accepted, 0.1, other accepted, item"] = "",
  ["click, 0.1, other click, 0.1, accepted, item, 0.1, other accepted"] = "",
  ["click, 0.1, other click, 0.1, other accepted, item, 0.1, accepted"] = "",
  ["other click, 0.1, click, 0.1, other accepted, item, 0.1, accepted"] = "",
  ["other click, 0.1, click, 0.1, accepted, item"] = "900003 5006", -- the game has refused the other one
  ["click, 0.1, accepted, 0.3, other click, 0.1, other accepted, item"] = "",
  ["click, 0.1, accepted, 0.3, other click, item, 2, other accepted"] = "",
  ["other click, 0.1, other accepted, 1.5, click, 0.1, accepted, item"] = "", -- the first one may be late
  ["other click, 0.1, other accepted, 4.8, click, 0.1, accepted, item"] = "",
  ["click, 0.1, other accepted, 0.1, accepted, item"] = "", -- one of the two came without a click
  ["click, 0.1, accepted, 0.1, other accepted, item"] = "",
  ["other accepted, 0.5, click, 0.1, accepted, item"] = "",
  ["handed in, 0.5, click, 0.1, accepted, item"] = "", -- may be the reward
  ["click, 0.1, handed in, 0.1, accepted, item"] = "",
  ["other accepted, 9, click, 0.1, other abandoned, 0.1, accepted, item"] = "",
  ["loot, 0.5, click, 0.1, accepted, item"] = "",
  ["click, 0.1, loot, 0.1, accepted, item"] = "",
  ["click, 0.1, accepted, 0.1, loot, 0.1, item"] = "",
  ["other click, 1, accepted, item"] = "", -- the click was for another quest
  ["click, 1, item, 60, accepted"] = "", -- refused, and accepted much later without a click
  ["click, loading, item, accepted"] = "",
  ["click, 0.1, accepted, loading, item"] = "",
}) do
  local world = newWorld({ log = { DELIVERY } })
  local game = settle(world)
  game.pass(10)
  for step in (steps .. ", "):gmatch("(.-), ") do
    if tonumber(step) then game.pass(tonumber(step)) else STEPS[step](game) end
  end
  game.pass(5)
  expectEqual("the link after " .. steps, game.savedLinks(), expected)
  local isThere = steps:find("item") ~= nil
  game.handIn(CELLAR)
  expectEqual("after " .. steps, game.look(), expected ~= "" and BELONGS or isThere and "!" or "")
  if steps:find("other accepted") and not steps:find("abandoned") then
    game.handIn(MILL)
    expectEqual("both done after " .. steps, game.look(), expected ~= "" and BELONGS or "!")
  end
end
do -- "Two quests at once": the game offers the item for use in one of them
  local game = settle(newWorld({ log = {}, quests = { [CELLAR] = { usable = TORCH } } }))
  game.quests.clickAccept(MILL)
  game.quests.clickAccept(CELLAR)
  game.quests.accept(MILL)
  game.quests.accept(CELLAR)
  game.give(TORCH)
  game.pass(2)
  game.handIn(MILL)
  expectEqual("two quests at once, the other one is done", game.look(), "!")
  game.handIn(CELLAR)
  expectEqual("two quests at once, and one offers it for use", game.look(), BELONGS)
end
do -- right after a login the game says that the bags are empty
  for _, arrival in ipairs({ "login", "reload" }) do
    local world = newWorld({ bags = { { TORCH, 1 } }, log = {} })
    local game = newGame(world, nil, arrival)
    game.pass(2)
    accept(game, CELLAR)
    game.pass(5)
    expectEqual("accepted right after a " .. arrival, game.savedLinks(), "")
    game.handIn(CELLAR)
    expectEqual("handed in, accepted right after a " .. arrival, game.look(), "!")
  end
end

-- "Had it already". expected at the end, then what the character has before
for name, case in pairs({
  ["in the bags"] = { "!", { { TORCH, 1 } } }, ["in the bags, and in a second place"] = { "!, !", { { TORCH, 1 },
    { TORCH, 1 } } }, ["in the bank"] = { "!", {}, { { TORCH, 1 } } },
  ["in both"] = { "!", { { TORCH, 1 } }, { { TORCH, 1 } } }, ["something else"] = { "!, " .. BELONGS, { { FANG, 1 } } },
  ["nothing"] = { BELONGS, {} },
}) do
  for _, seconds in ipairs({ -0.1, 0.3 }) do
    local game = settle(newWorld({ bags = copy(case[2]), bank = copy(case[3]), log = {} }))
    accept(game, CELLAR, TORCH, seconds)
    game.handIn(CELLAR)
    expectEqual("had it already, " .. name, game.look(), case[1])
  end
end
do
  for _, itemID in ipairs({ CLOTH, SWORD, LETTER }) do
    local game = settle(newWorld({ log = {} }))
    accept(game, CELLAR, itemID, 0.3)
    expectEqual("the link of another class", game.savedLinks(), "")
    game.handIn(CELLAR)
    expectEqual("handed out, of another class", game.look(), "!")
  end

  -- The addon does not hear of a trade, the mail and a purchase. What can be traded or sent is not bound to a quest.
  for name, bind in pairs({ ["no bind type"] = 0, ["on pickup"] = 1, ["on equip"] = 2, ["not known"] = "unloaded" }) do
    ITEMS[BADGE].bind, ITEMS[BADGE].isUnloaded = tonumber(bind), bind == "unloaded"
    local game = settle(newWorld({ log = {} }))
    accept(game, CELLAR, BADGE, 0.3)
    game.handIn(CELLAR)
    expectEqual("came with a quest, bound " .. name, game.look() .. game.savedItems(), "!")
  end
  ITEMS[BADGE].bind, ITEMS[BADGE].isUnloaded = 1, nil

  -- But as long as the quest is in the log it may need the item, also if that starts another one.
  ITEMS[SCROLL].bind = 1
  local other = settle(newWorld({ log = {}, done = { CARAVAN } }))
  accept(other, MILL, SCROLL, 0.3)
  expectEqual("a starter that is not bound to a quest, handed out by one in the log", other.look(), "!")
  other.handIn(MILL)
  expectEqual("the same after that quest", other.look(), STARTS)
  ITEMS[SCROLL].bind = nil

  -- The game does not know what the item is when the player clicks on Accept, and then it does.
  local game = settle(newWorld({ bags = { { TORCH, 1 } }, log = {} }))
  ITEMS[TORCH].hasNoClass = true
  game.quests.clickAccept(CELLAR)
  ITEMS[TORCH].hasNoClass = nil
  game.quests.accept(CELLAR)
  game.pass(5)
  game.handIn(CELLAR)
  expectEqual("had it already, not known at first", game.look(), "!")
end

do -- two quests, each with an item of its own
  for _, isAbandoned in ipairs({ true, false }) do
    local game = settle(newWorld({ log = {} }))
    accept(game, CELLAR, TORCH, 0.3)
    game.pass(5)
    accept(game, MILL, PACKAGE, 0.3)
    expectEqual("two links", game.savedLinks(), "900003 5006; 900010 5007")
    game.handIn(CELLAR)
    expectEqual("the first quest is done", game.look() .. ", " .. game.savedLinks(), BELONGS .. ", !, 900010 5007")
    if isAbandoned then game.quests.abandon(MILL) else game.handIn(MILL) end
    expectEqual("the second one is gone too", game.look(), BELONGS .. ", " .. (isAbandoned and "!" or BELONGS_TO_MILL))
  end
end

-- "Two quests hand it out": the addon does not know which of them has which piece, so it never has a check again,
-- whatever else the second one does with it.
for name, quest in pairs({
  ["only hands it out"] = {}, ["asks for it"] = { goals = { { "0/1 Sealed Package", "item" } }, takes = {
    [PACKAGE] = 1 } }, ["offers it for use"] = { usable = PACKAGE },
}) do
  for _, way in ipairs({ "still there", "used up", "in the bank" }) do
    for _, isFirstDoneFirst in ipairs({ true, false }) do
      local at = (", %s, %s, %s first"):format(name, way, isFirstDoneFirst and "the first" or "the second")
      local world = newWorld({ log = {}, quests = { [MILL] = quest } })
      local game = settle(world)
      accept(game, CELLAR, PACKAGE, 0.3)
      expectEqual("from the first quest" .. at, game.savedLinks(), "900010 5006")
      if way ~= "still there" then
        world.bags = {}
        game.setBags(world.bags, way == "in the bank" and { { PACKAGE, 1 } } or {})
      end
      game.pass(5)
      accept(game, MILL, PACKAGE, 0.3)
      expectEqual("from two quests" .. at, game.savedLinks(), "900010 0")
      game.handIn(isFirstDoneFirst and CELLAR or MILL)
      if not world.bags[1] then game.give(PACKAGE) end
      expectEqual("from two quests, one done" .. at, game.look():gsub("^%-, ", ""), "!")
      expectEqual("a check meanwhile" .. at, next(game.checks), nil)
      game = settle(world, game.saved())
      expectEqual("from two quests, after a login" .. at, game.look():gsub("^%-, ", ""), "!")
      game.handIn(isFirstDoneFirst and MILL or CELLAR)
      if not world.bags[1] then game.give(PACKAGE) end
      game = settle(world, game.saved())
      expectEqual("from two quests, both done" .. at, game.look():gsub("^%-, ", ""), "!")
      expectEqual("it is known for good" .. at, game.savedLinks(), "900010 0")
    end
  end
end
do -- Rule A and rule B do not mark it either.
  local game = settle(newWorld({ log = {}, done = { CARAVAN } }))
  accept(game, CELLAR, SCROLL, 0.3)
  game.pass(5)
  accept(game, MILL, SCROLL, 0.3)
  game.handIn(CELLAR)
  game.handIn(MILL)
  expectEqual("from two quests, and starts a finished one", game.look(), "!")

  game = settle(newWorld({ log = {}, quests = { [TROLLS] = { goals = {}, takes = { [PACKAGE] = 2 } } } }))
  accept(game, CELLAR, PACKAGE, 0.3)
  game.pass(5)
  accept(game, MILL, PACKAGE, 0.3)
  game.handIn(CELLAR)
  game.handIn(MILL)
  game.give(PACKAGE)
  game.quests.accept(TROLLS)
  game.handIn(TROLLS)
  expectEqual("from two quests, and left over from a third one", game.look(), "!")

  -- Without a link there is nothing to keep: the item was there before both.
  game = settle(newWorld({ bags = { { PACKAGE, 1 } }, log = {} }))
  accept(game, CELLAR, PACKAGE, 0.3)
  game.pass(5)
  accept(game, MILL, PACKAGE, 0.3)
  expectEqual("there before two quests", game.savedLinks(), "")
end

-- A quest in the log has handed out the item. Another one is done that offers it for use, asks for it or is started by
-- it.
do
  local game = settle(newWorld({ log = {}, quests = { [CELLAR] = { usable = TORCH } } }))
  accept(game, CELLAR)
  game.pass(5)
  accept(game, MILL, TORCH, 0.3)
  game.handIn(CELLAR)
  expectEqual("handed out by a quest in the log", game.look(), "!")
  local saved = game.saved()
  game.quests.abandon(MILL)
  expectEqual("that quest is abandoned", game.look(), BELONGS)
  expectEqual("nothing of it is saved", game.savedLinks(), "")
  expectEqual("what was saved before", saved.handedOut[TORCH], MILL)

  game = settle(newWorld({ log = {}, quests = { [CELLAR] = { usable = TORCH } } }))
  accept(game, CELLAR)
  game.pass(5)
  accept(game, MILL, TORCH, 0.3)
  game.handIn(CELLAR)
  game.handIn(MILL)
  expectEqual("that quest is done too", game.look(), BELONGS_TO_MILL)

  game = settle(newWorld({ quests = { [WOLVES] = { goals = {}, takes = { [PACKAGE] = 1 } } } }))
  accept(game, MILL, PACKAGE, 0.3)
  game.give(PACKAGE)
  game.handIn(WOLVES)
  expectEqual("asked for by one quest and handed out by another", game.look(), "!")
  game.quests.abandon(MILL)
  expectEqual("the other one is abandoned", game.look(), LEFT)

  game = settle(newWorld({ log = {}, done = { CARAVAN } }))
  accept(game, MILL, SCROLL, 0.3)
  expectEqual("a starter that a quest in the log has handed out", game.look(), "!")
  game.handIn(MILL)
  expectEqual("handed out and starts a finished quest", game.look(), STARTS)

  game = settle(newWorld({ log = {} }))
  accept(game, MILL, SCROLL, 0.3)
  game.handIn(MILL)
  expectEqual("handed out and starts a quest that is not done", game.look(), "!")
end

-- "Abandoned", and what is left of the link
for _, way in ipairs({ "at once", "loading screen", "login", "without the addon" }) do
  for _, looksAtWindow in ipairs({ true, false }) do
    local at = (", %s, %s"):format(way, looksAtWindow and "after a look at the window" or "without the window")
    local world = newWorld({ log = {} })
    local game = settle(world)
    accept(game, CELLAR, TORCH, 0.3)
    if looksAtWindow then game.quests.openWindow(CELLAR) end
    if way == "without the addon" then
      world.log, world.all[CELLAR].usable = {}, nil
      game = settle(world, game.saved())
    else
      game.quests.abandon(CELLAR)
    end
    expectEqual("abandoned" .. at, game.look() .. game.savedLinks(), "!")
    if way == "loading screen" then
      game.leaveWorld()
      game.enterWorld()
      game.pass(SETTLED)
    elseif way == "login" then
      game = settle(world, game.saved())
    end
    if way ~= "at once" then expectEqual("abandoned, what is saved" .. at, game.savedItems(), "") end
    game.pass(5)
    accept(game, CELLAR) -- once more, and nothing arrives this time
    expectEqual("accepted once more" .. at, game.look() .. game.savedLinks() .. game.savedItems(), "!")
    game.handIn(CELLAR)
    expectEqual("handed in at last" .. at, game.look(), "!")
  end
end

-- "A quest that is handed in without its window"
for _, order in ipairs(ORDERS) do
  local game = settle(newWorld({ log = {}, quests = { [CELLAR] = { usable = TORCH } } }))
  accept(game, CELLAR, TORCH, 0.3)
  game.quests.handIn(CELLAR, order)
  expectEqual("handed out, and handed in without the window, " .. order,
    game.look() .. game.savedItems() .. game.savedLinks(), "!")
end

-- Rule A has noted the same item: "left over from" is the more exact word.
for _, order in ipairs(ORDERS) do
  local game = settle(newWorld({ log = {}, quests = { [CELLAR] = { takes = { [PACKAGE] = 1 }, usable = PACKAGE } } }))
  accept(game, CELLAR, PACKAGE, 0.3)
  game.give(PACKAGE)
  game.handIn(CELLAR, order)
  expectEqual("asked for and handed out, " .. order, game.look(), "surplus The Burning Cellar")

  game = newLeftover({ log = { CELLAR }, quests = { [CELLAR] = { usable = FANG } } })
  expectEqual("offered for use by a quest in the log, " .. order, game.look(), "!")
  game.handIn(CELLAR, order)
  expectEqual("left over from an earlier quest, " .. order, game.look(), LEFT)
end
do -- the other way round
  local game = settle(newWorld({ log = {}, quests = { [TROLLS] = { goals = {}, takes = { [PACKAGE] = 2 } } } }))
  accept(game, CELLAR, PACKAGE, 0.3)
  game.handIn(CELLAR)
  expectEqual("handed out first", game.look(), BELONGS)
  game.quests.accept(TROLLS)
  game.quests.openWindow(TROLLS)
  game.quests.abandon(TROLLS)
  expectEqual("and the quest that asks for it is abandoned", game.look(), BELONGS)
  game.quests.accept(TROLLS)
  for _ = 1, 2 do game.give(PACKAGE) end
  game.handIn(TROLLS)
  expectEqual("and left over from another quest", game.look(), "surplus Trolls in the Hills")
end

-- What speaks against it holds for this rule too.
do
  local function newHandedOut(fields)
    fields = fields or {}
    fields.log = fields.log or {}
    local world = newWorld(fields)
    local game = settle(world)
    accept(game, CELLAR, fields.item or TORCH, 0.3)
    game.handIn(CELLAR)
    return game, world
  end

  for _, itemID in ipairs({ 750, 921, 3901 }) do
    local game, world = newHandedOut({ item = itemID })
    expectEqual("handed out and guarded, " .. itemID, game.look() .. game.savedItems(), "!")
    local entry = { quest = CELLAR, title = "The Burning Cellar", left = 1, isHandedOut = true }
    game = settle(world, { leftovers = { [itemID] = entry } })
    expectEqual("noted before it was guarded, " .. itemID, game.look(), "!")
  end

  for name, quest in pairs({
    ["asks for it"] = { goals = { { "0/2 Old Torch", "item" } } }, ["offers it for use"] = { usable = TORCH },
    ["offers something without a name"] = { usable = FANG, hasNoLink = true },
    ["does not tell its goals"] = { goals = { { "0/2 ", "item" } } },
  }) do
    local game = newHandedOut({ quests = { [MILL] = quest } })
    expectEqual("before the quest that " .. name, game.look(), BELONGS)
    game.quests.accept(MILL)
    expectEqual("a quest in the log " .. name, game.look(), "!")
    game.quests.abandon(MILL)
    expectEqual("after the quest that " .. name, game.look(), BELONGS)
  end
  local game = newHandedOut()
  game.quests.unloaded[KOBOLDS] = true
  game.quests.accept(KOBOLDS)
  expectEqual("handed out, and a quest without its data", game.look(), "!")

  local world
  game, world = newHandedOut()
  local saved = game.saved()
  game.quests.accept(CELLAR)
  expectEqual("the quest is accepted again", game.look() .. game.savedItems(), "!")
  game = settle(world, saved)
  expectEqual("the quest is in the log again", game.look(), BELONGS) -- the game still counts it as done
  world.done[CELLAR] = nil
  game.fire("QUEST_LOG_UPDATE")
  game.pass(0)
  expectEqual("the game does not count it as done any more", game.look(), "!")

  for _, areBagsOpen in ipairs({ true, false }) do
    for _, case in ipairs({ { { 2 } }, { { 2, 1 } }, { { 0, 1 } } }) do
      game = newHandedOut()
      game.openBags(areBagsOpen)
      for _, number in ipairs(case[1]) do game.setBags({ number > 0 and { TORCH, number } }) end
      game.openBags(true)
      expectEqual("one more of what was handed out", game.look(), "!")
    end
  end

  game, world = newHandedOut()
  game.checks = {}
  world.bags = { { TORCH, 2 } }
  game.fire("QUEST_LOG_UPDATE") -- so that the signs are drawn before the addon has looked at the number again
  game.fire("BAG_UPDATE", 0)
  game.pass(0)
  expectEqual("one more of what was handed out, drawn at once", next(game.checks), nil)

  world = newWorld({ log = {} })
  game = settle(world)
  accept(game, CELLAR, TORCH, 0.3)
  game.quests.isFlagLate = true
  game.handIn(CELLAR)
  game.pass(30)
  expectEqual("handed out, and the game is late", game.look() .. tostring(next(game.checks)), "!nil")
  world.done[CELLAR] = true
  game.fire("QUEST_LOG_UPDATE")
  game.pass(0)
  expectEqual("handed out, and the game counts it as done", game.look(), BELONGS)

  game, world = newHandedOut()
  game = newGame(world, game.saved())
  game.pass(SETTLED - 0.1)
  expectEqual("handed out, right after a login", game.look() .. tostring(next(game.checks)), "!nil")
  game.pass(0.1)
  expectEqual("handed out, five seconds after a login", game.look(), BELONGS)

  for _, quest in ipairs({ { isRepeatable = true }, { frequency = 1 }, { frequency = 2 } }) do
    game = newHandedOut({ quests = { [CELLAR] = quest } })
    expectEqual("handed out for a quest that can be repeated", game.look() .. game.savedLinks(), "!")
  end

  -- Damaged tables of what quests in the log have handed out
  for name, links in pairs({ ["a text"] = "handedOut", ["false"] = false, ["a table"] = { [TORCH] = {} },
    ["a text for the quest"] = { [TORCH] = "5006" }, ["a text for the item"] = { ["900003"] = CELLAR } }) do
    game = settle(newWorld({ bags = { { TORCH, 1 } }, log = { CELLAR } }), { handedOut = links })
    game.handIn(CELLAR)
    expectEqual("damaged, " .. name, game.look(), "!")
    game.pass(5)
    accept(game, MILL, PACKAGE, 0.3)
    game.handIn(MILL)
    expectEqual("after a damaged table, " .. name, game.look(), "!, " .. BELONGS_TO_MILL)
  end
end

-- The guard list comes first, for both rules.
for _, list in ipairs({ GUARDED_SURPLUS, ADDED_BY_HAND }) do
  for _, itemID in ipairs(list) do
    local fields = { bags = { { itemID, 11 } }, quests = { [WOLVES] = { takes = { [itemID] = 10 } } } }
    local world = newWorld(fields)
    local game = settle(world)
    game.handIn(WOLVES)
    expectEqual("guarded " .. itemID, game.look() .. game.savedItems(), "!")
    -- Noted by a version whose list did not have it yet
    game = settle(world, { leftovers = { [itemID] = { quest = WOLVES, title = "Wolves", left = 1 } } })
    expectEqual("guarded and noted before, " .. itemID, game.look(), "!")
  end
end
for _, list in ipairs({ GUARDED_STARTERS, ADDED_BY_HAND }) do
  for _, itemID in ipairs(list) do
    local item = ITEMS[itemID]
    item.startsQuest = CARAVAN
    local game = settle(newWorld({ bags = { { itemID, 1 } }, done = { CARAVAN }, log = {} }))
    expectEqual("guarded starter " .. itemID, game.look(), "!")
  end
end

-- "A quest in the log asks for it"
for _, looksAtWindow in ipairs({ false, true }) do
  for number, expected in pairs({ [3] = LEFT, [4] = "!" }) do
    local at = (", %d fangs%s"):format(number, looksAtWindow and ", with a look at the window" or "")
    local game = newLeftover({ bags = { { FANG, 3 } } })
    game.quests.accept(TROLLS)
    expectEqual("another quest asks for it" .. at, game.look(), "!")
    if number ~= 3 then game.setBags({ { FANG, number } }) end
    if looksAtWindow then game.quests.openWindow(TROLLS) end
    game.quests.abandon(TROLLS)
    expectEqual("that quest is abandoned" .. at, game.look(), expected)
  end
end
for _, order in ipairs(ORDERS) do
  local game = newLeftover({ bags = { { FANG, 3 } } })
  game.quests.accept(TROLLS)
  game.handIn(TROLLS, order)
  local expected = "surplus Trolls in the Hills"
  expectEqual("that quest is handed in too, " .. order, game.look(), expected)
end

-- While the game has not told everything

local NAME = ITEMS[FANG].name
for name, case in pairs({
  ["only a delivery"] = { LEFT, { DELIVERY } },
  ["a delivery and another goal"] = { LEFT, { DELIVERY, KOBOLDS } },
  ["a delivery and a quest for it"] = { "!", { DELIVERY, TROLLS } },
  ["a quest for it and a delivery"] = { "!", { TROLLS, DELIVERY } },
  ["English"] = { "!", { "0/8 " .. NAME, "item" } }, ["done already"] = { "!", { "8/8 " .. NAME, "item" } },
  ["German"] = { "!", { NAME .. ": 0/8", "item" } }, ["French"] = { "!", { NAME .. "\194\160: 0/8", "item" } },
  ["part of a longer name"] = { "!", { "0/8 Old " .. NAME .. "s", "item" } },
  ["in a goal of another type"] = { "!", { "Bring the " .. NAME .. " to the well", "log" } },
  ["another item"] = { LEFT, { "0/8 Loose Stone", "item" } },
  ["another item, may be left out"] = { LEFT, { "0/8 Loose Stone (Optional)", "item" } },
  ["another item in French"] = { LEFT, { "Loose Stone\194\160: 0/8", "item" } },
  ["another item in Russian"] = { LEFT, { "Клык: 0/8", "item" } },
  ["a goal without its type"] = { "!", { "0/8 Loose Stone" } },
  ["a goal without its text"] = { "!", { nil, "item" } },
  ["an empty goal"] = { LEFT, { "", "event" } }, ["an empty goal without its type"] = { LEFT, { "" } },
  ["no name in English"] = { "!", { "0/8 ", "item" } }, ["no name in German"] = { "!", { ": 0/8", "item" } },
  ["no name in French"] = { "!", { "\194\160: 0/8", "item" } }, ["no name, no count"] = { "!", { "8 x ", "item" } },
  ["no name, may be left out"] = { "!", { "0/8  (Optional)", "item" } },
  ["no name of a creature"] = { LEFT, { "0/8 ", "monster" } },
  ["no name of an unfinished item"] = { "!", { ": (3)", "item" } },
  ["no name, and a sign that nobody knows"] = { "!", { "0/8 \226\128\148 ", "item" } },
  ["another item with a short name in Chinese"] = { LEFT, { "0/8 盐", "item" } },
  ["another item in Korean"] = { LEFT, { "0/8 늑대 송곳니", "item" } },
}) do
  local isLog = type(case[2][1]) == "number"
  local game = newLeftover({ log = isLog and case[2] or { DELIVERY, KOBOLDS, CARAVAN },
    quests = not isLog and { [CARAVAN] = { goals = { case[2] } } } or nil })
  expectEqual("what the log asks for, " .. name, game.look(), case[1])
end
for name, quest in pairs({
  ["fewer goals than there are"] = { goals = { { "0/8 Loose Stone", "item" } }, count = 2 },
  ["no goals although there are some"] = { goals = {}, count = 1 },
  ["no goals of a failed quest"] = { isFailed = true }, ["nothing about the goals"] = { hasNoGoals = true },
  ["nothing about the quest"] = { hasNoInfo = true },
  ["not which item it offers for use"] = { usable = STONE, hasNoLink = true },
  ["nothing about the item that it offers for use"] = { usable = CLOTH },
}) do
  ITEMS[CLOTH].hasNoClass = true
  local game = newLeftover({ log = { CARAVAN, DELIVERY }, quests = { [CARAVAN] = quest } })
  expectEqual("the game tells " .. name, game.look(), "!")
  ITEMS[CLOTH].hasNoClass = nil
end
-- A goal whose item has no name yet, in every language of the client. What the client writes, from GlobalStrings of its
-- dump, build 1.60.1.71619: the words around a goal that may be left out, OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION, then
-- QUEST_ITEMS_NEEDED, QUEST_ITEMS_NEEDED_NOPROGRESS, QUEST_INTERMEDIATE_ITEMS_NEEDED and ERR_QUEST_ADD_ITEM_SII, where
-- N stands for the name.
for language, texts in pairs({
  enUS = { "%s (Optional)", "0/8 N", "8 x N", "N: (3)", "N: 0/8" }, -- itIT has the same
  deDE = { "(Optional) %s", "N: 0/8", "8 x N", "N: (3)", "N: 0/8" },
  frFR = { "%s (optionnel)", "N\194\160: 0/8", "8 x N", "N\194\160: (3)", "N\194\160: 0/8" },
  esES = { "(Opcional) %s", "N: 0/8", "8 x N", "N: (3)", "N: 0/8" },
  esMX = { "%s (Opcional)", "0/8 N", "8 x N", "N: (3)", "N: 0/8" }, -- ptBR has the same
  ruRU = { "%s (необязательно)", "N: 0/8", "8 x N", "N: (3)", "N: 0/8" },
  koKR = { "%s (선택)", "0/8 N", "8 x N", "N: (3)", "N: 0/8" },
  zhCN = { "%s（可选）", "0/8 N", "8 x N", "N：(3)", "N：0/8" },
  zhTW = { "%s（非必要）", "0/8 N", "N x 8", "N：（3）", "N：0/8" },
}) do
  for index = 2, #texts do
    for _, isOptional in ipairs({ true, false }) do
      for name, expected in pairs({ [""] = "!", ["Loose Stone"] = LEFT, ["Клык"] = LEFT, ["송곳니"] = LEFT,
        ["狼牙"] = LEFT, [NAME] = "!" }) do
        local text = texts[index]:gsub("N", name)
        if isOptional then text = texts[1]:gsub("%%s", text) end
        local game = newLeftover({ log = { CARAVAN }, optional = texts[1],
          quests = { [CARAVAN] = { goals = { { text, "item" } } } } })
        expectEqual(("the goal \"%s\" in %s"):format(text, language), game.look(), expected)
      end
    end
  end
end

-- What a quest in the log offers for use never has a check, whichever rule it falls under.
for name, case in pairs({ ["left over"] = { FANG, LEFT }, ["starts a finished quest"] = { LETTER, STARTS } }) do
  for usable, expected in pairs({ [case[1]] = "!", [STONE] = case[2] }) do
    local game = newLeftover({ bags = { { case[1], 1 } }, done = { WOLVES, CARAVAN }, log = { DELIVERY, CELLAR },
      quests = { [CELLAR] = { usable = usable } } })
    expectEqual("offered for use, " .. name, game.look(), expected)
    game.quests.abandon(CELLAR)
    expectEqual("not offered any more, " .. name, game.look(), case[2])
  end
end

do
  local game = newLeftover({ bags = { { WOLF_MEAT, 11 } }, done = {}, log = { WOLVES, KOBOLDS }, quests = {
    [WOLVES] = { takes = { [WOLF_MEAT] = 10 } }, [KOBOLDS] = { goals = { { "0/8 Tough Wolf Meat", "item" } } } } })
  game.handIn(WOLVES)
  expectEqual("Wolf Meat in Tough Wolf Meat", game.look(), "!")
  game.quests.abandon(KOBOLDS)
  expectEqual("without that quest", game.look(), LEFT)
end

-- "A quest without its data". The game is asked once, and the answer may be that it cannot find any.
for answer, expected in pairs({ ["success"] = LEFT, ["success inside"] = LEFT, ["no success"] = LEFT,
  ["no success inside"] = LEFT, ["never"] = "!", ["success, but still no data"] = "!",
  ["the log says so"] = LEFT, ["asks for it"] = "!" }) do
  local _, world, saved = newLeftover({ log = { CARAVAN, DELIVERY, KOBOLDS } })
  if answer == "asks for it" then world.all[CARAVAN].goals = { { "0/8 " .. NAME, "item" } } end
  local game = newGame(world, saved)
  local quests = game.quests
  quests.unloaded[CARAVAN], quests.unloaded[KOBOLDS] = true, true
  quests.answer = answer == "success inside" and "inside" or answer == "no success inside" and "refused" or nil
  game.pass(SETTLED)
  if quests.answer then
    game.pass(0)
    expectEqual("without another event, " .. answer, game.look(), expected)
  else
    expectEqual("no data yet, " .. answer, game.look(), "!")
  end
  for _, id in ipairs({ CARAVAN, KOBOLDS }) do
    if answer == "success" or answer == "asks for it" or answer == "the log says so" then
      quests.unloaded[id] = nil
    end
    if answer == "the log says so" then
      game.fire("QUEST_LOG_UPDATE")
    elseif not quests.answer and answer ~= "never" then
      game.fire("QUEST_DATA_LOAD_RESULT", id, answer ~= "no success")
    end
    game.pass(0)
    if id == CARAVAN and not quests.answer then expectEqual("one of two, " .. answer, game.look(), "!") end
  end
  for _ = 1, 10 do
    game.fire("QUEST_LOG_UPDATE")
    game.pass(10)
  end
  expectEqual("the data of a quest in the log, " .. answer, game.look(), expected)
  expectEqual("each is asked for once, " .. answer, table.concat(quests.requested, " "), CARAVAN .. " " .. KOBOLDS)
end
do -- the game could not find the data of a quest that nobody asked about, and then has it no more
  local game = newLeftover({ log = { CARAVAN } })
  game.fire("QUEST_DATA_LOAD_RESULT", CARAVAN, false)
  game.quests.unloaded[CARAVAN] = true
  game.fire("QUEST_LOG_UPDATE")
  game.pass(0)
  expectEqual("an answer to someone else", game.look(), "!")
end

-- "Right after logging in", and other loading screens
for _, arrival in ipairs({ "login", "reload" }) do
  for _, log in ipairs({ { DELIVERY }, { TROLLS }, {} }) do
    local _, world, saved = newLeftover({ log = log })
    local expected = log[1] == TROLLS and "!" or LEFT
    local game = newGame(world, saved, arrival)
    expectEqual("right after a " .. arrival, game.look(), "!")
    game.pass(SETTLED - 0.1)
    game.fire("BAG_UPDATE", 0)
    game.fire("QUEST_LOG_UPDATE")
    game.pass(0)
    expectEqual("4.9 seconds after a " .. arrival, game.look(), "!")
    game.pass(0.1)
    expectEqual("5 seconds after a " .. arrival, game.look(), expected)
    expectEqual("a wrong check after a " .. arrival, next(game.checks), expected == LEFT and LEFT or nil)

    game.checks = {}
    game.leaveWorld()
    expectEqual("during a loading screen", game.look(), "!")
    game.pass(20)
    game.enterWorld()
    game.pass(4)
    game.leaveWorld()
    game.pass(5) -- longer than what was left of the five seconds
    expectEqual("during a second loading screen", game.look(), "!")
    game.enterWorld()
    game.pass(SETTLED - 0.1)
    expectEqual("4.9 seconds after the second one", game.look(), "!")
    expectEqual("a check meanwhile", next(game.checks), nil)
    game.pass(0.1)
    expectEqual("5 seconds after the second one", game.look(), expected)
  end
end

do -- without the event before it
  local game = newLeftover({})
  game.enterWorld()
  game.pass(SETTLED - 0.1)
  expectEqual("entered without having left", game.look(), "!")
  game.pass(0.1)
  expectEqual("5 seconds after that", game.look(), LEFT)
end

-- Handed in within these five seconds
do
  local world = newWorld({ bags = { { FANG, 11 } } })
  local game = settle(world)
  game.leaveWorld()
  game.enterWorld()
  game.quests.openWindow(WOLVES) -- for two seconds
  game.pass(1)
  game.quests.isFlagLate = true
  game.quests.handIn(WOLVES, "never")
  expectEqual("handed in right after a loading screen", game.look(), "!")
  game.pass(2)
  expectEqual("the five seconds are over", game.look(), "!")
  world.done[WOLVES] = true
  game.fire("QUEST_LOG_UPDATE")
  game.pass(0)
  expectEqual("the game counts it as done after the five seconds", game.look(), LEFT)

  world = newWorld({ bags = { { FANG, 10 } } })
  game = settle(world)
  game.leaveWorld()
  game.enterWorld()
  game.quests.openWindow(WOLVES) -- for two seconds
  game.pass(1)
  world.log, game.quests.log = {}, {}
  game.fire("QUEST_TURNED_IN", WOLVES, 170, 0)
  game.pass(0)
  world.done[WOLVES] = true
  game.setBags({ false })
  game.setBags({ { FANG, 1 } }) -- handed out by another quest
  game.pass(5)
  expectEqual("all taken and a new one handed out within the five seconds", game.look(), "!")
end

-- How often the game is asked

do
  local bags, leftovers = {}, {}
  for index = 1, 10 do
    local itemID = 910000 + index
    ITEMS[itemID] = { name = "Thing " .. itemID }
    bags[index] = { itemID, 1 }
    leftovers[itemID] = { quest = WOLVES, title = "Wolves Across the Border", left = 1 }
  end
  bags[11], bags[12] = { FANG, 1 }, { STONE, 5 } -- not noted
  local world = newWorld({ bags = bags, done = { WOLVES }, log = { DELIVERY, KOBOLDS } })
  local game = settle(world, { leftovers = leftovers })
  expectEqual("ten items", game.look(), (LEFT .. ", "):rep(10) .. "!, !")

  -- Of each of the ten items once for the signs and once for the price row. The log is read only once for both.
  local ONLY_DONE = "IsQuestFlaggedCompleted 20"
  local WITH_LOG = "GetInfo 3, GetNumQuestLogEntries 1, GetNumQuestObjectives 2, GetQuestLogSpecialItemInfo 2, "
    .. "GetQuestObjectives 2, HaveQuestData 2, IsFailed 1, " .. ONLY_DONE
  game.quests.takeCounts()
  game.fire("BAG_UPDATE", 0)
  game.pass(0)
  expectEqual("a change in the bags", game.quests.takeCounts(), ONLY_DONE)
  for event, questID in pairs({ QUEST_LOG_UPDATE = false, QUEST_ACCEPTED = 1, QUEST_REMOVED = 1,
    QUEST_DATA_LOAD_RESULT = 1 }) do
    game.fire(event, questID or nil, true)
    game.fire(event, questID or nil, true)
    game.pass(0)
    expectEqual("the log is read again after " .. event, game.quests.takeCounts(),
      event == "QUEST_REMOVED" and WITH_LOG:gsub("20$", "22") or WITH_LOG) -- it asks whether the quest is done
  end
  game.leaveWorld()
  game.enterWorld()
  game.pass(4)
  expectEqual("nothing is asked for until the game knows", game.quests.takeCounts(), "")
  game.pass(4)
  expectEqual("after a loading screen", game.quests.takeCounts(), (WITH_LOG:gsub("20$", "30"))) -- and tidied up
  game.look()

  -- Without a noted item and without a starter nobody asks anything.
  game = settle(newWorld({ bags = { { FANG, 1 }, { STONE, 5 }, { CLOTH, 1 } } }))
  game.quests.takeCounts()
  game.fire("QUEST_LOG_UPDATE")
  game.fire("BAG_UPDATE", 0)
  game.pass(0)
  expectEqual("no noted item", game.look() .. game.quests.takeCounts(), "!, !, !")
end

print("leftovers_test: ok")

-- Run from the repo root: luajit tests/leftovers_test.lua
-- Loads Leftovers.lua with GuardList.lua and Bags.lua and with stand-ins for the game's functions, lets the player hand
-- in, abandon and accept quests, move items, reload and log in, and looks at what counts as left over. A wrong check
-- can cost the player an item that a quest still needs, so most of these cases are about what must not have one.
-- What the signs and the tooltip make of it is in tests/signs_test.lua.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict

-- After a login, a reload or a loading screen the game says for a while that the bags are empty and that no quest asks
-- for anything. How long is not known. The addon waits for five seconds.
local SECONDS_OF_NONSENSE = 3

-- Items. What the class and the bind type are if they are left out: a quest item that is bound to a quest.
local FANG, STONE, TORCH, CLOTH, BADGE, WOLF_MEAT, LETTER, SWORD, SCROLL = 900001, 900002, 900003, 900004, 900005,
  900006, 900007, 900008, 900009
local WOLVES, TROLLS, CARAVAN, DELIVERY, KOBOLDS = 5001, 5002, 5003, 5004, 5005
local ITEMS = {
  [FANG] = { name = "Gray Wolf Fang" }, [STONE] = { name = "Loose Stone" }, [WOLF_MEAT] = { name = "Wolf Meat" },
  [TORCH] = { name = "Old Torch", spell = "Burn" }, [CLOTH] = { name = "Quest Cloth", class = 7 },
  [BADGE] = { name = "Old Badge", bind = 1 },
  [LETTER] = { name = "Old Letter", class = 15, bind = 1, startsQuest = CARAVAN },
  [SWORD] = { name = "Old Sword", class = 2, bind = 1, startsQuest = CARAVAN },
  [SCROLL] = { name = "Old Scroll", startsQuest = CARAVAN }, -- a quest item that starts another quest
}
-- Of the guard list. Which rule could mark them otherwise says guard-list.md.
local GUARDED_SURPLUS = { 750, 921, 3901 }
local GUARDED_STARTERS = { 3706, 11463, 18706 }
local ADDED_BY_HAND = { 6766, 9240, 11000, 16309, 21100 }
for _, list in ipairs({ GUARDED_SURPLUS, ADDED_BY_HAND }) do
  for _, itemID in ipairs(list) do ITEMS[itemID] = { name = "Item " .. itemID } end
end
for _, itemID in ipairs(GUARDED_STARTERS) do
  ITEMS[itemID] = { name = "Item " .. itemID, bind = 1, startsQuest = CARAVAN }
end

local LEFT = "surplus Wolves Across the Border"
local STARTS = "starter The Lost Caravan"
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
local function newWorld(fields)
  local world = { bags = fields.bags or {}, bank = fields.bank or {}, log = copy(fields.log or { WOLVES }), done = {} }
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
  local game = { checks = {} }
  local now = 1000
  local after, nextFrame = standIns.newAfter(function() return now end)
  local created, _, createFrame = standIns.newFrames(game)
  local questGlobals, quests = standIns.newQuests()
  game.quests = quests
  quests.all, quests.log, quests.done = world.all, world.log, world.done
  local character = copy(saved) or {}
  local countsFrom = 0 -- the time from which the game counts right
  local areBagsOpen, isRedrawQueued, drawn = true, false, nil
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

  -- Of the signs only when they are drawn: on the next frame, after each change in the bags and whenever Leftovers.lua
  -- asks for it. Writes down everything that ever had a check.
  local function describe(index)
    if not world.bags[index] then return "-" end
    local leftover = ns.getLeftover(ns.readSlot(0, index))
    return leftover and leftover.kind .. " " .. tostring(leftover.title) or "!"
  end
  local function look()
    local texts = {}
    for index = 1, #world.bags do texts[index] = describe(index) end
    return table.concat(texts, ", ")
  end
  local function draw()
    isRedrawQueued = false
    if not areBagsOpen then return end
    drawn = look()
    for text in drawn:gmatch("[^,]+") do
      if text:find("%a") then game.checks[text] = true end
    end
  end
  function ns.redrawSigns()
    if isRedrawQueued then return end
    isRedrawQueued = true
    after(0, draw)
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
    if event == "BAG_UPDATE" and areBagsOpen then ns.redrawSigns() end
  end
  -- Two frames, because what happens in the first can ask for a redraw.
  function game.pass(seconds)
    now = now + seconds
    for _ = 1, 2 do nextFrame() end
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
  function game.openBags(isOpen)
    areBagsOpen = isOpen
    if isOpen then
      ns.redrawSigns()
      game.pass(0)
    end
  end
  -- What the player sees, "!" for a quest item without a check. It has to be what is true now.
  function game.look()
    expectEqual("what was drawn last", drawn, look())
    return drawn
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

  quests.fire, quests.pass = game.fire, game.pass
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
    countsFrom, quests.isLoading = now + SECONDS_OF_NONSENSE, true
    after(SECONDS_OF_NONSENSE, function() quests.isLoading = now < countsFrom end)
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
    CreateFrame = createFrame, C_Timer = { After = after }, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    C_Container = strict("C_Container", {
      GetContainerItemInfo = function(bag, index)
        local slot = getSlot(bag, index)
        if not slot then return end
        local item = ITEMS[slot[1]]
        return strict("slotInfo", {
          itemID = slot[1], hyperlink = "item " .. slot[1], itemName = item.name, quality = 1,
          isBound = not item.isUnbound, stackCount = slot[2],
        })
      end,
      GetContainerItemQuestInfo = function(bag, index)
        return { isQuestItem = true, questID = ITEMS[getSlot(bag, index)[1]].startsQuest, isActive = false }
      end,
    }),
    C_Item = strict("C_Item", {
      GetItemInfoInstant = function(link)
        return getID(link), "type", "subtype", "", 1, ITEMS[getID(link)].class or 12, 0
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
  game.pass(5)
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
    "640 numbers, 159 to 286104, 33438440 together")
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
  game.pass(5)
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
for _, arrival in ipairs({ "login", "reload" }) do
  local _, world, saved = newLeftover({})
  local game = newGame(world, saved, arrival)
  game.pass(1)
  game.setBags({ { FANG, 2 } })
  game.pass(4)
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
      other.pass(5)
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
  game.pass(5)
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
}) do
  local game = newLeftover({ log = { CARAVAN, DELIVERY }, quests = { [CARAVAN] = quest } })
  expectEqual("the game tells " .. name, game.look(), "!")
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
  game.pass(5)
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
    game.pass(4.9)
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
    game.pass(3) -- longer than what was left of the five seconds
    expectEqual("during a second loading screen", game.look(), "!")
    game.enterWorld()
    game.pass(4.9)
    expectEqual("4.9 seconds after the second one", game.look(), "!")
    expectEqual("a check meanwhile", next(game.checks), nil)
    game.pass(0.1)
    expectEqual("5 seconds after the second one", game.look(), expected)
  end
end

do -- without the event before it
  local game = newLeftover({})
  game.enterWorld()
  game.pass(4.9)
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

  local ONLY_DONE = "IsQuestFlaggedCompleted 10"
  local WITH_LOG = "GetInfo 3, GetNumQuestLogEntries 1, GetNumQuestObjectives 2, GetQuestObjectives 2, "
    .. "HaveQuestData 2, IsFailed 1, " .. ONLY_DONE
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
      event == "QUEST_REMOVED" and WITH_LOG:gsub("10$", "12") or WITH_LOG) -- it asks whether the quest is done
  end
  game.leaveWorld()
  game.enterWorld()
  game.pass(4)
  expectEqual("nothing is asked for until the game knows", game.quests.takeCounts(), "")
  game.pass(1)
  expectEqual("after a loading screen", game.quests.takeCounts(), (WITH_LOG:gsub("10$", "20"))) -- and tidied up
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

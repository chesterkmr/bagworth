-- Run from the repo root: luajit tests/bags_test.lua
-- Loads Bags.lua with stand-ins for the game's functions and plays the orders in which
-- prices and events can arrive. The stand-ins stop the test at any name they do not have.

local ITEM_EVENT = "GET_ITEM_INFO_RECEIVED"
local FRAMES_TO_PLAY = 10

local function strict(label, members, optionalName)
  return setmetatable(members, {
    __index = function(_, name)
      if name ~= optionalName then
        error(("Bags.lua reads %s.%s, which this test does not know"):format(label, tostring(name)), 2)
      end
    end,
    __newindex = function(_, name)
      error(("Bags.lua sets %s.%s"):format(label, tostring(name)), 2)
    end,
  })
end

-- bags: [bag] = list of { link, count }, or false for an empty slot.
-- items: [link] = { id, quality, price, loaded, slotQuality, hasNoValue, class }. For game.readSlot also name,
--   isBound, subclass, equipLoc, isQuestItem and startsQuest, and for game.getVendorPrice bind, a number of
--   Enum.ItemBind. Without a class, GetItemInfoInstant does not answer, and with isTypeLate only once the item is
--   loaded.
-- respond(item, answer, later): called in every price call, says when the item event fires.
--   answer(success) fires it inside the call, later(success) on the next frame.
local function newGame(bags, items, respond)
  local game = { lists = {}, bagsRead = {}, listsForTSM = {} }
  local ns, frames, timers, lateEvents = {}, {}, {}, {}
  local now = 1000 -- stands still during a frame, as the clock of the client does as far as we know
  -- The stand-in for TSM.lua. The mark on a list tells the test that it came here before it was handed on.
  function ns.addTSMPrices(list)
    table.insert(game.listsForTSM, list)
    list.hasTSM = true
  end
  local questions = {} -- the functions that were asked about an item or its slot

  function game.fire(event, ...)
    for _, deliver in ipairs(frames) do
      deliver(event, ...)
    end
  end

  function game.nextFrame()
    now = now + 0.01
    local dueEvents, dueTimers = lateEvents, timers
    lateEvents, timers = {}, {}
    for _, event in ipairs(dueEvents) do event() end
    for _, timer in ipairs(dueTimers) do timer() end
  end

  function game.play()
    for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  end

  -- owner: "row" if left out
  function game.start(callback, owner)
    ns.startBagWatch(owner or "row", callback or function(list) table.insert(game.lists, list) end)
  end

  function game.stop(owner) ns.stopBagWatch(owner or "row") end

  function game.scanNow() ns.scanBags() end

  function game.getVendorPrice(link) return ns.getVendorPrice(link) end

  -- Returns the names of the functions that were asked since the last call, from A to Z.
  function game.takeQuestions()
    local names = questions
    questions = {}
    table.sort(names)
    return table.concat(names, " ")
  end

  -- Returns what ns.readSlot returns, and which functions it asked.
  function game.readSlot(bag, slot)
    game.takeQuestions()
    local item = ns.readSlot(bag, slot)
    return item, game.takeQuestions()
  end

  local function createFrame(frameType)
    assert(frameType == "Frame", "unexpected frame type")
    local registered, handler = {}, nil
    local frame
    frame = strict("frame", {
      RegisterEvent = function(_, event)
        assert(event == "BAG_UPDATE" or event == ITEM_EVENT, "unexpected event " .. tostring(event))
        registered[event] = true
      end,
      UnregisterAllEvents = function() registered = {} end,
      SetScript = function(_, script, func)
        assert(script == "OnEvent", "unexpected script " .. tostring(script))
        handler = func
      end,
    })
    table.insert(frames, function(event, ...)
      if registered[event] then handler(frame, event, ...) end
    end)
    return frame
  end

  local function getContainerItemInfo(bag, slot)
    table.insert(questions, "GetContainerItemInfo")
    local stack = bags[bag][slot]
    if not stack then return end
    local item = items[stack.link]
    return strict("slotInfo", {
      stackCount = stack.count,
      quality = item.slotQuality,
      hyperlink = stack.link,
      hasNoValue = item.hasNoValue or false,
      itemID = item.id,
      itemName = item.name or stack.link,
      isBound = item.isBound or false,
    }, "quality")
  end

  local function getContainerItemQuestInfo(bag, slot)
    table.insert(questions, "GetContainerItemQuestInfo")
    local item = items[bags[bag][slot].link]
    return strict("questInfo", {
      isQuestItem = item.isQuestItem or false,
      questID = item.startsQuest,
      isActive = false,
    }, "questID")
  end

  local function getItemInfoInstant(link)
    table.insert(questions, "GetItemInfoInstant")
    local item = assert(items[link], "GetItemInfoInstant was not given the item's link")
    if item.class and (item.loaded or not item.isTypeLate) then
      return item.id, "type", "subtype", item.equipLoc or "", 1, item.class, item.subclass
    end
  end

  local function getItemInfo(link)
    table.insert(questions, "GetItemInfo")
    local item = assert(items[link], "GetItemInfo was not given the item's link")
    item.calls = (item.calls or 0) + 1
    local wasLoaded = item.loaded
    local function answer(success)
      item.loaded = item.loaded or success
      game.fire(ITEM_EVENT, item.id, success)
    end
    if respond then
      respond(item, answer, function(success)
        table.insert(lateEvents, function() answer(success) end)
      end)
    end
    if wasLoaded then
      -- All 18: Blizzard_APIDocumentationGenerated/ItemDocumentation.lua:638-655
      return "name", link, item.quality, 1, 1, "type", "subtype", 1000, "", 1, item.price, 0, 0, item.bind, 11, nil,
        false, "description"
    end
  end

  local environment = strict("_G", {
    pairs = pairs, ipairs = ipairs, next = next, table = table,
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    Enum = strict("Enum", {
      BagIndex = strict("Enum.BagIndex", { Backpack = 0 }),
      ItemClass = strict("Enum.ItemClass", { Armor = 4 }),
    }),
    CreateFrame = createFrame, GetTime = function() return now end,
    C_Container = strict("C_Container", {
      GetContainerNumSlots = function(bag)
        table.insert(game.bagsRead, bag)
        return bags[bag] and #bags[bag] or 0
      end,
      GetContainerItemInfo = getContainerItemInfo,
      GetContainerItemQuestInfo = getContainerItemQuestInfo,
    }),
    C_Item = strict("C_Item", { GetItemInfo = getItemInfo, GetItemInfoInstant = getItemInfoInstant }),
    C_Timer = strict("C_Timer", {
      After = function(seconds, callback)
        assert(seconds == 0, "a scan must wait for the next frame only")
        table.insert(timers, callback)
      end,
    }),
  })
  setfenv(assert(loadfile("Bags.lua")), environment)("Baggregate", ns)
  return game
end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function pricesOf(list)
  local prices = {}
  for index, item in ipairs(list) do
    prices[index] = tostring(item.price)
  end
  return table.concat(prices, " ")
end

-- Starts the watch, plays some frames and compares the prices in the first and last list and the number of scans.
local function expectScans(name, game, firstPrices, lastPrices, scans)
  game.start()
  expectEqual(name .. ", first scan", pricesOf(game.lists[1]), firstPrices)
  game.play()
  expectEqual(name .. ", number of scans", #game.lists, scans)
  expectEqual(name .. ", last scan", pricesOf(game.lists[#game.lists]), lastPrices)
end

local function cloth(loaded)
  return { id = 100, quality = 1, price = 13, loaded = loaded, slotQuality = 1, class = 7 }
end

local function sword(loaded)
  return { id = 200, quality = 2, price = 200, loaded = loaded, slotQuality = 2, class = 2 }
end

local function bagsWith(...)
  return { [0] = { ... } }
end

local CLOTH, SWORD = { link = "cloth", count = 20 }, { link = "sword", count = 1 }

-- What a scan hands over

do
  local game = newGame({
    [0] = { { link = "cloth", count = 20 }, false, { link = "hearthstone", count = 1 } },
    [2] = { { link = "sword", count = 1 }, { link = "letter", count = 3 } },
  }, {
    cloth = cloth(true),
    hearthstone = { id = 300, slotQuality = 1, hasNoValue = true },
    -- The bag names another quality than the price call.
    sword = { id = 200, quality = 2, price = 200, loaded = true, slotQuality = 0 },
    letter = { id = 400, quality = 0, price = 0, loaded = true },
  })
  game.start()
  local lines = {}
  for index, item in ipairs(game.lists[1]) do
    lines[index] = ("%d:%d quality %d, %d x %d"):format(
      item.bag, item.slot, item.quality, item.count, item.price)
  end
  expectEqual("every item with its slot, quality, count and price", table.concat(lines, "; "), table.concat({
    "0:1 quality 1, 20 x 13", "0:3 quality 1, 1 x 0",
    "2:1 quality 2, 1 x 200", "2:2 quality 0, 3 x 0",
  }, "; "))
end

do -- Everything that ns.readSlot returns, and three fields more
  local game = newGame({ [3] = { false, { link = "vest", count = 1 } } }, {
    vest = {
      id = 600, name = "Vest", quality = 2, slotQuality = 2, price = 40, loaded = true, isBound = true,
      class = 4, subclass = 1, equipLoc = "INVTYPE_CHEST", startsQuest = 1423,
    },
  })
  game.start()
  local item, expected = game.lists[1][1], game.readSlot(3, 2)
  expected.bag, expected.slot, expected.price = 3, 2, 40
  for field, value in pairs(expected) do expectEqual("a scanned item, " .. field, item[field], value) end
  for field in pairs(item) do assert(expected[field] ~= nil, "a scanned item has one field more: " .. field) end
end

do
  local game = newGame(bagsWith({ link = "hearthstone", count = 1 }), {
    hearthstone = { id = 300, hasNoValue = true },
  })
  game.start()
  expectEqual("an item without value and without a quality is listed", #game.lists[1], 1)
  expectEqual("an item without value and without a quality, price", game.lists[1][1].price, 0)
  expectEqual("an item without value and without a quality, quality", game.lists[1][1].quality, nil)
end

do
  local bags, everyBag = {}, {}
  for bag = -1, 11 do
    bags[bag] = { CLOTH }
  end
  local game = newGame(bags, { cloth = cloth(true) })
  game.start()
  for index, item in ipairs(game.lists[1]) do
    everyBag[index] = item.bag
  end
  expectEqual("only the backpack, four bags and the reagent bag, listed", table.concat(everyBag, " "), "0 1 2 3 4 5")
  expectEqual("only the backpack, four bags and the reagent bag, read", table.concat(game.bagsRead, " "), "0 1 2 3 4 5")
end

-- Items that are still loading: every order in which their event can fire

local function missingDuringCall(item, answer)
  if not item.loaded then answer(true) end
end

local function missingDuringSecondCall(item, answer)
  if item.calls == 2 then answer(true) end
end

local function missingLater(item, _, later)
  if not item.loaded then later(true) end
end

expectScans("item event during the price call",
  newGame(bagsWith(CLOTH), { cloth = cloth(false) }, missingDuringCall), "nil", "13", 2)

expectScans("item event after the price call",
  newGame(bagsWith(CLOTH), { cloth = cloth(false) }, missingLater), "nil", "13", 2)

expectScans("failed load during the price call",
  newGame(bagsWith(CLOTH), { cloth = cloth(false) }, function(_, answer) answer(false) end), "nil", "nil", 1)

expectScans("failed load after the price call",
  newGame(bagsWith(CLOTH), { cloth = cloth(false) }, function(_, _, later) later(false) end), "nil", "nil", 1)

expectScans("item event during the call although the price is there",
  newGame(bagsWith(CLOTH, SWORD), { cloth = cloth(true), sword = sword(true) },
    function(_, answer) answer(true) end), "13 200", "13 200", 1)

expectScans("item event after the call although the price is there",
  newGame(bagsWith(CLOTH, SWORD), { cloth = cloth(true), sword = sword(true) },
    function(_, _, later) later(true) end), "13 200", "13 200", 1)

expectScans("item event during every call, one price missing",
  newGame(bagsWith(CLOTH, SWORD), { cloth = cloth(false), sword = sword(true) },
    function(_, answer) answer(true) end), "nil 200", "13 200", 2)

expectScans("item event after every call, one price missing",
  newGame(bagsWith(CLOTH, SWORD), { cloth = cloth(false), sword = sword(true) },
    function(_, _, later) later(true) end), "nil 200", "13 200", 2)

expectScans("two stacks of one item, event during the first call",
  newGame(bagsWith(CLOTH, CLOTH), { cloth = cloth(false) }, missingDuringCall), "nil 13", "13 13", 2)

expectScans("two stacks of one item, event after the calls",
  newGame(bagsWith(CLOTH, CLOTH), { cloth = cloth(false) }, missingLater), "nil nil", "13 13", 2)

do -- One call is enough for a frame, so the second one comes with the next change in the bags.
  local items = { cloth = cloth(false) }
  local game = newGame(bagsWith(CLOTH, CLOTH), items, missingDuringSecondCall)
  expectScans("two stacks of one item, no event yet", game, "nil nil", "nil nil", 1)
  expectEqual("two stacks of one item, calls for a scan", items.cloth.calls, 1)
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("two stacks of one item, event during the second call", pricesOf(game.lists[#game.lists]), "13 13")
end

-- An item without value is worth 0 from the start. How it binds, and with it its mark, is only known once it is loaded.
for name, case in pairs({
  ["told inside the call"] = { missingDuringCall, 2 }, ["told later"] = { missingLater, 2 },
  ["told every time"] = { function(_, answer) answer(true) end, 2 }, ["never told"] = { nil, 1 },
  ["cannot be loaded"] = { function(_, _, later) later(false) end, 1 },
}) do
  expectScans("an item without value, " .. name, newGame(bagsWith({ link = "hearthstone", count = 1 }), {
    hearthstone = { id = 300, quality = 1, slotQuality = 1, price = 0, hasNoValue = true, class = 15 },
  }, case[1]), "0", "0", case[2])
end

-- The game tells the type only once it has loaded the item, and that is during the scan, before its price is asked for.
do
  local late = cloth(false)
  late.isTypeLate = true
  local game = newGame(bagsWith(CLOTH), { cloth = late }, missingDuringCall)
  expectScans("a type that comes during the scan", game, "13", "13", 1)
  expectEqual("the type that has come during the scan", game.lists[1][1].classID, 7)

  local unknown = cloth(true)
  unknown.class = nil
  expectScans("a type that the game never tells",
    newGame(bagsWith(CLOTH), { cloth = unknown }, function(_, answer) answer(true) end), "13", "13", 1)
end

do
  local items = { cloth = cloth(false) }
  local game = newGame(bagsWith(CLOTH), items)
  game.start()
  items.cloth.loaded = true
  game.fire(ITEM_EVENT, items.cloth.id, true)
  expectEqual("the item event itself does not scan", #game.lists, 1)
  game.nextFrame()
  expectEqual("the item event scans on the next frame", #game.lists, 2)
end

do
  local bags = bagsWith(SWORD)
  local game = newGame(bags, { cloth = cloth(false), sword = sword(true) })
  game.start()
  game.fire(ITEM_EVENT, 100, true)
  game.play()
  expectEqual("the event of an item that is not in the bags does not scan", #game.lists, 1)
  bags[0][2] = CLOTH
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("an event from before a scan does not count for it", #game.lists, 2)
end

-- The price lookup on its own, without watching the bags

do
  local items = {
    sword = sword(true),
    letter = { id = 400, quality = 0, price = 0, loaded = true, bind = 4 },
    cloth = cloth(false),
  }
  items.sword.bind, items.cloth.bind = 2, 0
  local game = newGame({}, items)
  local function expectPrice(name, link, expectedPrice, expectedQuality, expectedBind)
    local price, quality, bindType = game.getVendorPrice(link)
    expectEqual(name .. ", price", price, expectedPrice)
    expectEqual(name .. ", quality", quality, expectedQuality)
    expectEqual(name .. ", how it binds", bindType, expectedBind)
    game.takeQuestions()
    expectEqual(name .. ", how many values", select("#", game.getVendorPrice(link)), 3)
    expectEqual(name .. ", what is asked", game.takeQuestions(), "GetItemInfo")
  end
  expectPrice("an item with a price", "sword", 200, 2, 2)
  expectPrice("an item without a price", "letter", 0, 0, 4)
  expectPrice("an item that is still loading", "cloth", nil, nil, nil)
  items.cloth.loaded = true
  expectPrice("the same item once it is loaded", "cloth", 13, 1, 0)
  items.sword.bind = nil
  expectPrice("an item of which the game does not tell how it binds", "sword", 200, 2, nil)
end

-- One slot on its own, without watching the bags

local NO_PRICE = "GetContainerItemInfo GetContainerItemQuestInfo GetItemInfoInstant"
local WITH_QUALITY = "GetContainerItemInfo GetContainerItemQuestInfo GetItemInfo GetItemInfoInstant"

-- expected: every field that is there, nil for an empty slot. hasNoValue is false if left out.
local function expectSlot(name, game, bag, slot, expected, expectedQuestions)
  if expected then expected.hasNoValue = expected.hasNoValue or false end
  local item, questions = game.readSlot(bag, slot)
  expectEqual(name .. ", is there", item ~= nil, expected ~= nil)
  for field, value in pairs(expected or {}) do expectEqual(name .. ", " .. field, item[field], value) end
  for field, value in pairs(item or {}) do expectEqual(name .. ", " .. field, value, expected[field]) end
  expectEqual(name .. ", what the game was asked", questions, expectedQuestions)
end

do
  local game = newGame({
    [0] = { false, { link = "shield", count = 1 }, { link = "agate", count = 1 } },
    [3] = { { link = "meat", count = 8 } },
    [-1] = { false, { link = "skeleton key", count = 1 } },
  }, {
    shield = {
      id = 600, name = "Shield", slotQuality = 3, isBound = true, class = 4, subclass = 6,
      equipLoc = "INVTYPE_SHIELD", startsQuest = 1423,
    },
    agate = { id = 5514, name = "Mana Agate", slotQuality = 1, isBound = true, class = 4, subclass = 0 },
    meat = {
      id = 750, name = "Tough Wolf Meat", slotQuality = 1, class = 12, subclass = 0, isQuestItem = true,
    },
    ["skeleton key"] = { id = 700, name = "Skeleton Key", slotQuality = 2, class = 13, subclass = 0 },
  })
  expectSlot("an empty slot", game, 0, 1, nil, "GetContainerItemInfo")
  expectSlot("armor that can be worn and starts a quest", game, 0, 2, {
    itemID = 600, link = "shield", name = "Shield", quality = 3, count = 1, isBound = true, classID = 4,
    subclassID = 6, isWearable = true, isQuestItem = false, startsQuest = 1423,
  }, NO_PRICE)
  expectSlot("armor that cannot be worn", game, 0, 3, {
    itemID = 5514, link = "agate", name = "Mana Agate", quality = 1, count = 1, isBound = true, classID = 4,
    subclassID = 0, isWearable = false, isQuestItem = false,
  }, NO_PRICE)
  expectSlot("a quest item", game, 3, 1, {
    itemID = 750, link = "meat", name = "Tough Wolf Meat", quality = 1, count = 8, isBound = false, classID = 12,
    subclassID = 0, isQuestItem = true,
  }, NO_PRICE)
  expectSlot("a key in the keyring", game, -1, 2, {
    itemID = 700, link = "skeleton key", name = "Skeleton Key", quality = 2, count = 1, isBound = false, classID = 13,
    subclassID = 0, isQuestItem = false,
  }, NO_PRICE)
end

do
  local limb = {
    id = 268580, name = "Intact Limb", quality = 1, class = 12, subclass = 0, isQuestItem = true,
    hasNoValue = true, loaded = true,
  }
  local expected = {
    itemID = 268580, link = "limb", name = "Intact Limb", quality = 1, count = 25, isBound = false, classID = 12,
    subclassID = 0, isQuestItem = true, hasNoValue = true,
  }
  local bags = bagsWith({ link = "limb", count = 25 })
  expectSlot("a quality that only GetItemInfo knows", newGame(bags, { limb = limb }), 0, 1, expected, WITH_QUALITY)

  limb.loaded = false
  local game = newGame(bags, { limb = limb }, missingLater)
  expected.quality = nil
  expectSlot("a quality that nobody knows yet", game, 0, 1, expected, WITH_QUALITY)
  game.play()
  expected.quality = 1
  expectSlot("the same item once it is loaded", game, 0, 1, expected, WITH_QUALITY)
end

do -- GetItemInfoInstant does not answer. Only GetItemInfo makes the game load the item, so that one is asked as well.
  local unknown = { id = 100, name = "Cloth", slotQuality = 1, quality = 3 }
  local expected = {
    itemID = 100, link = "cloth", name = "Cloth", quality = 1, count = 20, isBound = false, isQuestItem = false,
  }
  local game = newGame(bagsWith(CLOTH), { cloth = unknown }, missingLater)
  expectSlot("a type that nobody knows yet", game, 0, 1, expected, WITH_QUALITY)
  game.play()
  assert(unknown.loaded, "the game does not load the item")
  expectSlot("a type that is not known, and another quality than that of the slot", game, 0, 1, expected, WITH_QUALITY)
  unknown.class, unknown.subclass, expected.classID, expected.subclassID = 7, 5, 7, 5
  expectSlot("the type is known by now", game, 0, 1, expected, NO_PRICE)
end

-- Returns whether an item can be worn, by its class and the place that the game names for it.
local function isWearable(class, equipLoc)
  local game = newGame(bagsWith(CLOTH), {
    cloth = { id = 100, name = "Cloth", slotQuality = 1, class = class, subclass = 0, equipLoc = equipLoc },
  })
  local item, questions = game.readSlot(0, 1)
  expectEqual("what the game was asked about class " .. class, questions, NO_PRICE)
  return item.isWearable
end

for equipLoc, expected in pairs({
  [""] = false, INVTYPE_NON_EQUIP = false, INVTYPE_NON_EQUIP_IGNORE = false,
  INVTYPE_CHEST = true, INVTYPE_FINGER = true, INVTYPE_TRINKET = true, INVTYPE_HOLDABLE = true, INVTYPE_BODY = true,
}) do
  expectEqual(("armor with the place %q, can be worn"):format(equipLoc), isWearable(4, equipLoc), expected)
end
for class = 0, 20 do
  expectEqual("class " .. class .. ", can be worn", isWearable(class, "INVTYPE_CHEST"), class == 4 or nil)
end

-- What a scan asks for one slot
for name, case in pairs({
  ["an empty slot"] = { nil, "GetContainerItemInfo" },
  ["an item that the game knows"] = { cloth(true), WITH_QUALITY },
  ["an item without a price yet"] = { cloth(false), WITH_QUALITY },
  ["an item without value"] = { {
    id = 300, quality = 1, slotQuality = 1, price = 0, hasNoValue = true, class = 15, loaded = true,
  }, WITH_QUALITY },
  ["an item of which the game knows nothing"] = { { id = 400 },
    WITH_QUALITY },
}) do
  local game = newGame(bagsWith(case[1] and CLOTH or false), { cloth = case[1] })
  game.start()
  expectEqual("what a scan asks for " .. name, game.takeQuestions(), case[2])
end

do
  local limb = {
    id = 268580, name = "Intact Limb", quality = 1, price = 0, class = 12, subclass = 0, hasNoValue = true,
  }
  local bags = bagsWith(CLOTH)
  local game = newGame(bags, { cloth = cloth(true), limb = limb }, missingDuringCall)
  game.start()
  bags[0][2] = { link = "limb", count = 1 }
  expectEqual("an item that arrives while its slot is read", game.readSlot(0, 2).quality, nil)
  expectEqual("the same item afterwards", game.readSlot(0, 2).quality, 1)
  game.play()
  expectEqual("reading a slot does not make the watched bags scan", #game.lists, 1)
end

-- How often the game is asked for an item that it has not loaded: once in a frame, whoever wants to know it, and anew
-- with each change in the bags. So the item gets its price whenever and however it comes.

local function unknownLimb() -- neither its type nor its quality is known before it is loaded
  return { id = 268580, quality = 1, price = 5, class = 12, isTypeLate = true, calls = 0 }
end

for name, respond in pairs({
  ["no answer"] = function() end,
  ["a failed load inside the call"] = function(item, answer) if not item.loaded then answer(false) end end,
  ["a failed load after the call"] = function(item, _, later) if not item.loaded then later(false) end end,
}) do
  for _, hasEvent in ipairs({ true, false }) do
    local at = ", " .. name .. (hasEvent and ", then its event" or ", then loaded without an event")
    local limb = unknownLimb()
    local game = newGame(bagsWith({ link = "limb", count = 1 }, CLOTH, { link = "limb", count = 2 }),
      { limb = limb, cloth = cloth(true) }, respond)
    game.start()
    for _ = 1, 100 do
      game.fire("BAG_UPDATE", 0)
      game.nextFrame()
      expectEqual("what the signs see of it" .. at, game.readSlot(0, 1).quality, nil) -- in the same frame
    end
    expectEqual("calls for the first scan and 100 changes" .. at, limb.calls, 101)
    expectEqual("the prices meanwhile" .. at, pricesOf(game.lists[#game.lists]), "nil 13 nil")

    limb.loaded = true
    if hasEvent then
      game.fire(ITEM_EVENT, limb.id, true)
      expectEqual("what the signs see in the frame of the event" .. at, game.readSlot(0, 1).quality, 1)
    else
      game.fire("BAG_UPDATE", 0)
    end
    game.nextFrame()
    expectEqual("the prices once it is there" .. at, pricesOf(game.lists[#game.lists]), "5 13 5")
    expectEqual("its type then" .. at, game.lists[#game.lists][3].classID, 12)
  end
end

do -- The item arrives inside the question of the signs, right after a scan has asked in vain.
  local limb, isArriving = unknownLimb(), false
  local game = newGame(bagsWith({ link = "limb", count = 1 }), { limb = limb },
    function(_, answer) if isArriving then answer(true) end end)
  game.start()
  game.nextFrame()
  isArriving = true
  game.readSlot(0, 1)
  expectEqual("arrived inside the question of the signs, asked once more", game.readSlot(0, 1).quality, 1)
  game.nextFrame()
  expectEqual("arrived inside the question of the signs, price", pricesOf(game.lists[#game.lists]), "5")
end

do -- What nobody heard of is not remembered.
  local limb = unknownLimb()
  local game = newGame(bagsWith({ link = "limb", count = 1 }), { limb = limb })
  game.readSlot(0, 1)
  game.readSlot(0, 1)
  expectEqual("calls while nobody watches", limb.calls, 2)
  game.start()
  expectEqual("calls with a watch that starts in the same frame", limb.calls, 3)
  game.getVendorPrice("limb")
  expectEqual("calls for a looted item in the same frame", limb.calls, 4)
  game.stop()
  limb.loaded = true
  game.fire(ITEM_EVENT, limb.id, true)
  game.start()
  expectEqual("arrived between two watches in one frame", pricesOf(game.lists[2]), "5")
end

-- Bag changes, stopping and starting

do
  local bags = bagsWith(CLOTH)
  local game = newGame(bags, { cloth = cloth(true), sword = sword(true) })
  game.start()
  bags[0][2] = SWORD
  game.fire("BAG_UPDATE", 0)
  game.fire("BAG_UPDATE", 1)
  game.fire("BAG_UPDATE", 0)
  expectEqual("a bag change does not scan at once", #game.lists, 1)
  game.play()
  expectEqual("several bag changes in one frame give one scan", #game.lists, 2)
  expectEqual("the scan after a bag change sees the new item", pricesOf(game.lists[2]), "13 200")
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("a later bag change scans again", #game.lists, 3)
end

do
  local items = { cloth = cloth(false) }
  local game = newGame(bagsWith(CLOTH), items)
  game.start()
  local readBefore = #game.bagsRead
  game.fire("BAG_UPDATE", 0)
  game.stop()
  game.play()
  expectEqual("a queued scan does not run after stopping", #game.bagsRead, readBefore)
  items.cloth.loaded = true
  game.fire("BAG_UPDATE", 0)
  game.fire(ITEM_EVENT, items.cloth.id, true)
  game.play()
  expectEqual("no scan after stopping", #game.bagsRead, readBefore)

  game.start()
  expectEqual("starting again scans at once", #game.lists, 2)
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("starting again follows bag changes", #game.lists, 3)
end

do
  local game = newGame(bagsWith(CLOTH), { cloth = cloth(true) })
  game.start()
  game.fire("BAG_UPDATE", 0)
  game.stop()
  game.start()
  game.play()
  expectEqual("a scan queued before stopping does not run after starting again", #game.lists, 2)
end

do
  local game = newGame(bagsWith(CLOTH), { cloth = cloth(true) })
  game.start()
  game.start()
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("starting twice gives one scan per change", #game.lists, 3)
end

do
  local game = newGame(bagsWith(CLOTH), { cloth = cloth(true) })
  local later = 0
  game.start()
  game.start(function() later = later + 1 end)
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("starting twice, scans handed to the first callback", #game.lists, 1)
  expectEqual("starting twice, scans handed to the second callback", later, 2)
end

-- Two owners watch the bags. Which of them hears of a scan first is not certain.
do
  local items = { cloth = cloth(false) }
  local game = newGame(bagsWith(CLOTH), items)
  local previews = {}
  local function countScans() return #game.bagsRead / 6 .. " " .. #game.lists .. " " .. #previews end
  game.start()
  game.start(function(list) table.insert(previews, list) end, "preview")
  expectEqual("a second one starts: scans, and lists for each", countScans(), "2 2 1")
  expectEqual("both get the same list", game.lists[2], previews[1])
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("one scan for both", countScans(), "3 3 2")

  game.fire("BAG_UPDATE", 0)
  game.stop()
  game.play()
  expectEqual("a queued scan still runs for the one that stays", countScans(), "4 3 3")
  items.cloth.loaded = true
  game.fire(ITEM_EVENT, items.cloth.id, true)
  game.play()
  expectEqual("the one that stays hears of a price", countScans() .. " " .. pricesOf(previews[4]), "5 3 4 13")
  game.stop()
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("stopping twice stops nobody else", countScans(), "6 3 5")

  game.fire("BAG_UPDATE", 0)
  game.stop("preview")
  game.play()
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("no scan once both have stopped", countScans(), "6 3 5")
end

for _, stopped in ipairs({ "row", "preview" }) do
  local isScanning = false
  local game
  game = newGame(bagsWith(CLOTH), { cloth = cloth(true) }, function()
    if isScanning then game.stop(stopped) end
  end)
  local told = { row = 0, preview = 0 }
  for owner in pairs(told) do
    game.start(function() told[owner] = told[owner] + 1 end, owner)
  end
  told.row, told.preview, isScanning = 0, 0, true
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual(stopped .. " stops inside a price call", told[stopped], 0)
  expectEqual(stopped .. " stops inside a price call, the other one", told.row + told.preview, 1)
end

do
  local game = newGame(bagsWith(CLOTH), { cloth = cloth(true) })
  local other, told, isStopping = { row = "preview", preview = "row" }, 0, false
  for owner in pairs(other) do
    game.start(function()
      told = told + 1
      if isStopping then game.stop(other[owner]) end
    end, owner)
  end
  told, isStopping = 0, true
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("one stops the other while the list is handed over", told, 1)
end

do
  local bags = bagsWith(CLOTH)
  local game = newGame(bags, { cloth = cloth(true), sword = sword(true) })
  game.start()
  bags[0][1] = SWORD
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("a list handed over earlier keeps its items", pricesOf(game.lists[1]), "13")
end

do
  local game = newGame(bagsWith(CLOTH), { cloth = cloth(false) }, missingDuringCall)
  local prices = {}
  local worked = pcall(game.start, function(list)
    table.insert(prices, pricesOf(list))
    assert(#prices > 1, "an error while drawing the first list")
  end)
  expectEqual("an error in the callback is not swallowed", worked, false)
  game.play()
  expectEqual("an error in the callback does not lose the scan that is due", table.concat(prices, ", "), "nil, 13")
end

do
  local game
  game = newGame(bagsWith(CLOTH), { cloth = cloth(false) }, function(_, answer)
    answer(true)
    game.stop()
  end)
  game.start()
  game.play()
  expectEqual("stopping inside a price call", #game.lists, 0)
end

-- The second price: TSM.lua gets each list once, before those who watch the bags

do
  local told = {}
  local function tell(list)
    assert(list.hasTSM, "a list is handed on before TSM.lua had it")
    table.insert(told, list)
  end
  local bags = bagsWith(CLOTH, SWORD)
  local game = newGame(bags, { cloth = cloth(true), sword = sword(true) })
  game.start(tell)
  expectEqual("one owner, lists for TSM.lua", #game.listsForTSM, 1)
  game.start(tell, "preview")
  expectEqual("a second owner, lists for TSM.lua", #game.listsForTSM, 2)
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("two owners and one bag change, lists for TSM.lua", #game.listsForTSM, 3)
  expectEqual("two owners and one bag change, lists handed on", #told, 5)
  expectEqual("the first owner has the list that TSM.lua had", told[4], game.listsForTSM[3])
  expectEqual("the second owner has the list that TSM.lua had", told[5], game.listsForTSM[3])

  bags[0] = {}
  game.fire("BAG_UPDATE", 0)
  game.play()
  expectEqual("empty bags, lists for TSM.lua", #game.listsForTSM, 4)
  expectEqual("empty bags, items in the list", #game.listsForTSM[4], 0)
  expectEqual("empty bags, the list handed on", told[7], game.listsForTSM[4])
end

do -- The last watch stops inside the scan
  local game
  game = newGame(bagsWith(CLOTH), { cloth = cloth(true) }, function() game.stop() end)
  game.start()
  game.play()
  expectEqual("a scan for nobody, lists for TSM.lua", #game.listsForTSM, 0)
end

-- A scan because of a setting

do
  local items = { cloth = cloth(true), sword = sword(true) }
  local bags = bagsWith(CLOTH)
  local game = newGame(bags, items)
  game.scanNow()
  expectEqual("a scan while nobody watches, bags read", #game.bagsRead, 0)
  expectEqual("a scan while nobody watches, lists for TSM.lua", #game.listsForTSM, 0)

  local previews = {}
  game.start()
  expectEqual("what the game was asked by the first scan", game.takeQuestions(), WITH_QUALITY)
  game.start(function(list) table.insert(previews, list) end, "preview")
  game.takeQuestions()
  bags[0][1] = SWORD
  game.scanNow()
  expectEqual("a scan because of a setting comes at once", #game.lists, 3)
  expectEqual("a scan because of a setting sees the bags of now", pricesOf(game.lists[3]), "200")
  expectEqual("a scan because of a setting, both get the same list", previews[2], game.lists[3])
  expectEqual("a scan because of a setting, lists for TSM.lua", #game.listsForTSM, 3)
  expectEqual("what the game was asked by it", game.takeQuestions(), WITH_QUALITY)
  game.play()
  expectEqual("no other scan comes after it", #game.lists, 3)

  game.fire("BAG_UPDATE", 0)
  game.scanNow()
  game.play()
  expectEqual("it replaces a scan that is due", #game.lists, 4)

  game.stop()
  game.stop("preview")
  game.takeQuestions()
  game.scanNow()
  expectEqual("a scan after both have stopped", game.takeQuestions(), "")
end

print("bags_test: ok")

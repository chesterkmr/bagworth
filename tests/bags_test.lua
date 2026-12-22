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
-- items: [link] = { id, quality, price, icon, loaded, slotQuality, hasNoValue }.
-- respond(item, answer, later): called in every price call, says when the item event fires.
--   answer(success) fires it inside the call, later(success) on the next frame.
local function newGame(bags, items, respond)
  local game = { lists = {}, bagsRead = {} }
  local ns, frames, timers, lateEvents = {}, {}, {}, {}

  function game.fire(event, ...)
    for _, deliver in ipairs(frames) do
      deliver(event, ...)
    end
  end

  function game.nextFrame()
    local dueEvents, dueTimers = lateEvents, timers
    lateEvents, timers = {}, {}
    for _, event in ipairs(dueEvents) do event() end
    for _, timer in ipairs(dueTimers) do timer() end
  end

  function game.play()
    for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  end

  function game.start(callback)
    ns.startBagWatch(callback or function(list) table.insert(game.lists, list) end)
  end

  function game.stop() ns.stopBagWatch() end

  function game.getVendorPrice(link) return ns.getVendorPrice(link) end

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
    local stack = bags[bag][slot]
    if not stack then return end
    local item = items[stack.link]
    return strict("slotInfo", {
      iconFileID = item.icon,
      stackCount = stack.count,
      quality = item.slotQuality,
      hyperlink = stack.link,
      hasNoValue = item.hasNoValue or false,
      itemID = item.id,
    }, "quality")
  end

  local function getItemInfo(link)
    local item = assert(items[link], "GetItemInfo was not given the item's link")
    assert(not item.hasNoValue, "GetItemInfo was asked about an item without value")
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
      return "name", link, item.quality, 1, 1, "type", "subtype", 1000, "", 1, item.price, 0, 0
    end
  end

  local environment = strict("_G", {
    pairs = pairs, ipairs = ipairs, table = table,
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    Enum = strict("Enum", { BagIndex = strict("Enum.BagIndex", { Backpack = 0 }) }),
    CreateFrame = createFrame,
    C_Container = strict("C_Container", {
      GetContainerNumSlots = function(bag)
        table.insert(game.bagsRead, bag)
        return bags[bag] and #bags[bag] or 0
      end,
      GetContainerItemInfo = getContainerItemInfo,
    }),
    C_Item = strict("C_Item", { GetItemInfo = getItemInfo }),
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
  return { id = 100, quality = 1, price = 13, icon = 501, loaded = loaded }
end

local function sword(loaded)
  return { id = 200, quality = 2, price = 200, icon = 502, loaded = loaded }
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
    hearthstone = { id = 300, icon = 503, slotQuality = 1, hasNoValue = true },
    -- The bag names another quality than the price call.
    sword = { id = 200, quality = 2, price = 200, icon = 502, loaded = true, slotQuality = 0 },
    letter = { id = 400, quality = 0, price = 0, icon = 504, loaded = true },
  })
  game.start()
  local lines = {}
  for index, item in ipairs(game.lists[1]) do
    lines[index] = ("%d:%d quality %d, %d x %d, icon %d"):format(
      item.bag, item.slot, item.quality, item.count, item.price, item.icon)
  end
  expectEqual("every item with its slot, quality, count, price and icon", table.concat(lines, "; "), table.concat({
    "0:1 quality 1, 20 x 13, icon 501", "0:3 quality 1, 1 x 0, icon 503",
    "2:1 quality 2, 1 x 200, icon 502", "2:2 quality 0, 3 x 0, icon 504",
  }, "; "))
end

do
  local game = newGame(bagsWith({ link = "hearthstone", count = 1 }), {
    hearthstone = { id = 300, icon = 503, hasNoValue = true },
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

expectScans("two stacks of one item, event during the second call",
  newGame(bagsWith(CLOTH, CLOTH), { cloth = cloth(false) }, missingDuringSecondCall), "nil nil", "13 13", 2)

expectScans("two stacks of one item, event after the calls",
  newGame(bagsWith(CLOTH, CLOTH), { cloth = cloth(false) }, missingLater), "nil nil", "13 13", 2)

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
    letter = { id = 400, quality = 0, price = 0, icon = 504, loaded = true },
    cloth = cloth(false),
  }
  local game = newGame({}, items)
  local function expectPrice(name, link, expectedPrice, expectedQuality)
    local price, quality = game.getVendorPrice(link)
    expectEqual(name .. ", price", price, expectedPrice)
    expectEqual(name .. ", quality", quality, expectedQuality)
  end
  expectPrice("an item with a price", "sword", 200, 2)
  expectPrice("an item without a price", "letter", 0, 0)
  expectPrice("an item that is still loading", "cloth", nil, nil)
  items.cloth.loaded = true
  expectPrice("the same item once it is loaded", "cloth", 13, 1)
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

print("bags_test: ok")

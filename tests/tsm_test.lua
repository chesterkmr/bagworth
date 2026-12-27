-- Run from the repo root: luajit tests/tsm_test.lua
-- Loads TSM.lua with stand-ins for the addon TradeSkillMaster and for what the game tells about it. Checks when there
-- is a second price, which items in the bags and which looted ones get one, and how often TradeSkillMaster is asked.
-- Every scan in here also checks that no error comes out and that the vendor sums, which Summary.lua works out, stay
-- the same.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict

local COMMON = 1
local BAD_LINKS = { "bad 1", "bad 2", "bad 3", "bad 4", "bad 5" }
local TEST_ITEMS = { "i:2589", "i:2770", "i:2318", "i:2447" }

-- A value that the game hides. Whatever touches it gets an error, as in tests/zones_test.lua.
local function stop() error("the addon looks into a hidden value", 2) end
local HIDDEN = require("ffi").metatype("struct { int unused; }", {
  __eq = stop, __lt = stop, __le = stop, __index = stop, __len = stop, __concat = stop, __call = stop,
})()

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function fail() error("an error of TradeSkillMaster") end

-- One slot of the bags as a scan hands it over, worth 7 copper to a vendor. fields: what is different.
local function item(link, fields)
  local one = { link = link, isBound = false, quality = COMMON, count = 1, price = 7, kind = "material" }
  for field, value in pairs(fields or {}) do one[field] = value end
  return one
end

-- Returns the vendor sums as one text.
local function readVendor(summary)
  local groups = {}
  for key, group in pairs(summary.groups) do
    table.insert(groups, ("%s=%s (%d)"):format(key, group.value, #group.items))
  end
  table.sort(groups)
  return ("%s | %d | %d | %s"):format(summary.total, summary.loading, summary.count, table.concat(groups, ", "))
end

-- A game right after the login. TradeSkillMaster is not installed until the test changes game.tsm.
-- saved: BaggregateDB, an empty one if left out
local function newGame(saved)
  local globals, tsm = standIns.newTSMGlobals()
  local ns = {}
  local game = { ns = ns, tsm = tsm, globals = globals, saved = saved or {}, scansBySwitch = {} }
  globals.ipairs, globals.table = ipairs, table
  -- It tells the kind of a hidden value too, as the client uses it: Blizzard_SharedXML/Dump.lua:308-312
  function globals.type(value) return rawequal(value, HIDDEN) and "string" or type(value) end
  globals.BaggregateDB = game.saved
  function globals.issecretvalue(value)
    standIns.refuseNil(value)
    return rawequal(value, HIDDEN)
  end
  globals.Enum = strict("Enum", {
    AddOnEnableState = strict("Enum.AddOnEnableState", { None = 0, Some = 1, All = 2 }),
    ItemQuality = strict("Enum.ItemQuality", { Poor = 0 }),
    -- The client dump, LuaEnum.lua:4641
    ItemBind = strict("Enum.ItemBind", {
      None = 0, OnAcquire = 1, OnEquip = 2, OnUse = 3, Quest = 4, Unused1 = 5, Unused2 = 6, ToWoWAccount = 7,
      ToBnetAccount = 8, ToBnetAccountUntilEquipped = 9,
    }),
  })
  -- Asking for TSM_API is right also while there is none.
  local known = strict("_G", globals)
  local environment = setmetatable({}, {
    __index = function(_, name)
      if name == "TSM_API" then return globals.TSM_API end
      return known[name]
    end,
    __newindex = known,
  })

  function ns.scanBags() table.insert(game.scansBySwitch, ns.isTSMOn() and "on" or "off") end
  local after, callBack = standIns.newAfter(function() return 0 end)
  globals.C_Timer = strict("C_Timer", { After = after })
  local drawn = 0
  function ns.drawOptions() drawn = drawn + 1 end
  -- Returns how often the pages of the options were drawn since the last time, on the next frame and before it.
  function game.nextFrame()
    local drawnBefore = drawn
    callBack()
    local result = ("%d then %d"):format(drawnBefore, drawn - drawnBefore)
    drawn = 0
    return result
  end
  for _, file in ipairs({ "Summary.lua", "TSM.lua" }) do
    setfenv(assert(loadfile(file)), environment)("Baggregate", ns)
  end
  expectEqual("asked while the files load", tsm.takeCounts(), "")

  -- What Bags.lua does with the items of a scan. Returns the mark on the list and the second price of each item, such
  -- as "true: 22 nil".
  function game.scan(items)
    local vendor, choice, copies = readVendor(ns.sumUp(items)), game.saved.tsmPrices, {}
    for index, one in ipairs(items) do
      copies[index] = {}
      for field, value in pairs(one) do copies[index][field] = value end
    end
    ns.addTSMPrices(items)

    local prices = {}
    for index, one in ipairs(items) do
      prices[index] = tostring(one.tsmPrice)
      for field, value in pairs(one) do
        assert(field == "tsmPrice" or copies[index][field] == value, "the scan has changed " .. field)
      end
      for field in pairs(copies[index]) do assert(one[field] ~= nil, "the scan has taken away " .. field) end
    end
    expectEqual("the vendor sums with the second price", readVendor(ns.sumUp(items)), vendor)
    expectEqual("the choice of the player after a scan", game.saved.tsmPrices, choice)
    assert(items.hasTSM == true or items.hasTSM == nil, "the mark on the list is neither true nor nil")
    return tostring(items.hasTSM) .. ":" .. (#prices > 0 and " " or "") .. table.concat(prices, " ")
  end
  return game
end

-- A game in which TradeSkillMaster runs with prices, and is worth 5 copper for "good" and "better".
local function newRunning(saved)
  local game = newGame(saved)
  game.tsm.run()
  game.tsm.prices["i:good"], game.tsm.prices["i:better"] = 5, 5
  return game
end

-- When there are prices

local ONE_QUESTION = "IsAddOnLoaded 1"
local ALL_QUESTIONS = "DoesAddOnExist 1, GetAddOnEnableState 1, IsAddOnLoaded 1, UnitGUID 1"
local WITHOUT_CHARACTER = "DoesAddOnExist 1, IsAddOnLoaded 1, UnitGUID 1"

-- [name] = { what is different, the state, what is asked }
local STATES = {
  ["not installed"] = { {}, "notInstalled", "DoesAddOnExist 1, IsAddOnLoaded 1" },
  ["switched off"] = { { isInstalled = true }, "switchedOff", ALL_QUESTIONS },
  ["switched on, but not loaded"] = { { isInstalled = true, isSwitchedOn = true }, "notLoaded", ALL_QUESTIONS },
  ["still loading"] = {
    { isInstalled = true, isSwitchedOn = true, isLoading = true }, "notLoaded", ALL_QUESTIONS,
  },
  ["not loaded, and the character is hidden"] = {
    { isInstalled = true, guid = HIDDEN }, "notLoaded", WITHOUT_CHARACTER,
  },
  ["not loaded, and the character is not known"] = {
    { isInstalled = true, hasNoCharacter = true }, "notLoaded", WITHOUT_CHARACTER,
  },
  ["running without prices"] = {
    { isInstalled = true, isSwitchedOn = true, isLoaded = true }, "noPrices", "GetCustomPriceValue 4, " .. ONE_QUESTION,
  },
}
local function enterState(game, case)
  for field, value in pairs(case[1]) do game.tsm[field] = value end
  if game.tsm.hasNoCharacter then game.tsm.guid = nil end
end

for name, case in pairs(STATES) do
  local game = newGame()
  enterState(game, case)
  for time = 1, 2 do -- a no is worked out anew each time
    expectEqual(("%s, state, question %d"):format(name, time), game.ns.getTSMState(), case[2])
    expectEqual(("%s, what is asked, question %d"):format(name, time), game.tsm.takeCounts(), case[3])
  end
  expectEqual(name .. ", a scan", game.scan({ item("good"), item("2589") }), "nil: nil nil")
  expectEqual(name .. ", what a scan asks", game.tsm.takeCounts(), case[3])
  expectEqual(name .. ", empty bags", game.scan({}), "nil:")
  expectEqual(name .. ", errors", game.tsm.errors, 0)

  -- It gets prices while the player is in the game.
  game.tsm.run()
  expectEqual(name .. ", then with prices", game.ns.getTSMState(), "works")
  expectEqual(name .. ", then a scan with prices", game.scan({ item("good"), item("2589") }), "true: nil 22")
end

-- Each test item on its own is enough. Once there was a yes, nobody is asked for the state any more.
for index, name in ipairs(TEST_ITEMS) do
  local game = newRunning()
  game.tsm.prices["i:2589"] = nil
  game.tsm.prices[name] = 1
  expectEqual(name .. " alone, state", game.ns.getTSMState(), "works")
  expectEqual(name .. " alone, what is asked", game.tsm.takeCounts(),
    ("GetCustomPriceValue %d, IsAddOnLoaded 1"):format(index))
  game.tsm.prices[name] = nil
  expectEqual(name .. " alone, later", game.ns.getTSMState(), "works")
  expectEqual(name .. " alone, what is asked later", game.tsm.takeCounts(), "")
end
expectEqual("empty bags while there are prices", newRunning().scan({}), "true:")

do -- The table with its functions is there only after the first question.
  local game = newRunning()
  local api = game.globals.TSM_API
  game.globals.TSM_API = nil
  expectEqual("without the table", game.scan({ item("good") }), "nil: nil")
  game.globals.TSM_API = api
  expectEqual("the table has come", game.scan({ item("good") }), "true: 5")
end

-- What counts

for name, case in pairs({
  ["a usual item"] = { {}, "true: 5" },
  ["a soulbound item"] = { { isBound = true }, "true: nil", isLeftOut = true },
  ["a gray item"] = { { quality = 0 }, "true: nil", isLeftOut = true },
  ["an unknown quality"] = { { hasNoQuality = true }, "true: nil", isLeftOut = true },
  ["a gray and soulbound item"] = { { quality = 0, isBound = true }, "true: nil", isLeftOut = true },
  ["a green item"] = { { quality = 2 }, "true: 5" },
  ["a legendary item"] = { { quality = 5 }, "true: 5" },
  ["an item that no vendor buys"] = { { price = 0 }, "true: 5" },
  ["an item without value"] = { { price = 0, hasNoValue = true }, "true: 5" },
  ["an item whose vendor price is still loading"] = { { hasNoPrice = true }, "true: 5" },
  ["a stack"] = { { count = 20 }, "true: 5" },
}) do
  local game = newRunning()
  local one = item("good", case[1])
  if one.hasNoQuality then one.quality = nil end
  if one.hasNoPrice then one.price = nil end
  game.ns.getTSMState()
  game.tsm.takeCounts()
  expectEqual(name, game.scan({ one }), case[2])
  expectEqual(name .. ", what is asked", game.tsm.takeCounts(),
    case.isLeftOut and "" or "GetCustomPriceValue 1, ToItemString 1")
end

do -- All of them in one scan, and none that counts
  local game = newRunning()
  local loading, unknown = item("better"), item("good")
  loading.price, unknown.quality = nil, nil
  expectEqual("everything at once", game.scan({
    item("good"), item("good", { isBound = true }), item("good", { quality = 0 }), unknown, loading,
    item("rare find"), item("good", { price = 0, count = 3 }),
  }), "true: 5 nil nil nil 5 nil 5")
  expectEqual("nothing that counts", game.scan({
    item("good", { isBound = true }), item("good", { quality = 0 }),
  }), "true: nil nil")
end

do -- Bound and quality come from each scan, although the price is remembered.
  local game = newRunning()
  local one = item("good")
  one.quality = nil
  expectEqual("the game does not know the quality yet", game.scan({ one }), "true: nil")
  expectEqual("the quality has come", game.scan({ item("good") }), "true: 5")
  expectEqual("the item was worn", game.scan({ item("good", { isBound = true }) }), "true: nil")
end

do -- The exact questions
  local game, questions = newRunning(), {}
  local function newRecorder(name, answer)
    return function(...)
      local values = { ... }
      for index = 1, select("#", ...) do values[index] = tostring(values[index]) end
      table.insert(questions, name .. " " .. table.concat(values, "; "))
      return answer
    end
  end
  game.ns.getTSMState()
  game.globals.TSM_API = {
    ToItemString = newRecorder("ToItemString", "i:873:0:0"),
    GetCustomPriceValue = newRecorder("GetCustomPriceValue", 71),
  }
  expectEqual("an item whose name differs from its link", game.scan({ item("|Hitem:873|h[Staff]|h") }), "true: 71")
  expectEqual("the exact questions", table.concat(questions, " / "),
    "ToItemString |Hitem:873|h[Staff]|h / GetCustomPriceValue first(DBMarket, DBRegionMarketAvg); i:873:0:0")
end

-- Odd answers

-- A link that cannot be read yet. nil is what TradeSkillMaster answers then, the others are for a later version.
for name, answer in pairs({
  ["nil"] = false, ["a number"] = 2589, ["true"] = true, ["a table"] = {},
}) do
  local game = newRunning()
  game.ns.getTSMState()
  game.tsm.takeCounts()
  game.tsm.names.good = answer
  for time = 1, 6 do
    expectEqual(("the name is %s, scan %d"):format(name, time), game.scan({ item("good") }), "true: nil")
    expectEqual(("the name is %s, what is asked, scan %d"):format(name, time), game.tsm.takeCounts(), "ToItemString 1")
  end
  game.tsm.names.good = nil
  expectEqual("the name has come after " .. name, game.scan({ item("good") }), "true: 5")
  expectEqual("errors after the name was " .. name, game.tsm.errors, 0)
end

for name, answer in pairs({
  ["zero"] = 0, ["a negative number"] = -5, ["a fraction"] = 22.5, ["infinity"] = math.huge,
  ["minus infinity"] = -math.huge, ["no number"] = 0 / 0, ["a text"] = "22", ["true"] = true, ["false"] = false,
  ["a table"] = {}, ["a function"] = function() return fail end,
}) do
  local game = newRunning()
  game.tsm.prices["i:odd"] = answer
  expectEqual("the price is " .. name, game.scan({ item("odd"), item("good"), item("odd") }), "true: nil 5 nil")
  game.tsm.takeCounts()
  expectEqual(("the price is %s, next scan"):format(name), game.scan({ item("odd"), item("good") }), "true: nil 5")
  expectEqual(("the price is %s, what the next scan asks"):format(name), game.tsm.takeCounts(), "")

  local withoutPrices = newRunning()
  for _, testItem in ipairs(TEST_ITEMS) do withoutPrices.tsm.prices[testItem] = answer end
  expectEqual("the price of each test item is " .. name, withoutPrices.ns.getTSMState(), "noPrices")
  expectEqual("errors after a price that is " .. name, game.tsm.errors + withoutPrices.tsm.errors, 0)
end

-- Errors

-- Makes TradeSkillMaster fail for an item, in the first or in the second question about it.
local function breakItem(game, link, isInName)
  if isInName then
    game.tsm.names[link] = fail
  else
    game.tsm.prices["i:" .. link] = fail
  end
end

-- Returns the items of the bad links from first to last, with a good one before and another one behind them.
local function badItems(first, last)
  local items = { item("good") }
  for index = first, last do table.insert(items, item(BAD_LINKS[index])) end
  table.insert(items, item("better"))
  return items
end

for name, isInName in pairs({ ["in the price"] = false, ["in the name"] = true }) do
  local function newBroken()
    local game = newRunning()
    for _, link in ipairs(BAD_LINKS) do breakItem(game, link, isInName) end
    return game
  end
  -- Nothing is asked any more, not even whether TradeSkillMaster is there.
  local function expectEnd(title, game)
    expectEqual(title .. ", errors", game.tsm.errors, 5)
    expectEqual(title .. ", the pages", game.nextFrame(), "0 then 1")
    game.tsm.takeCounts()
    expectEqual(title .. ", state", game.ns.getTSMState(), "failed")
    expectEqual(title .. ", next scan", game.scan({ item("good"), item("never seen") }), "nil: nil nil")
    expectEqual(title .. ", what is asked", game.tsm.takeCounts(), "")
    expectEqual(title .. ", the pages later", game.nextFrame(), "0 then 0")
  end

  local game = newBroken()
  expectEqual("an error " .. name, game.scan(badItems(1, 1)), "true: 5 nil 5")
  game.tsm.takeCounts()
  for _ = 1, 10 do expectEqual("later scans after an error " .. name, game.scan(badItems(1, 1)), "true: 5 nil 5") end
  expectEqual("what they ask after an error " .. name, game.tsm.takeCounts(), "")
  expectEqual("errors after an error " .. name, game.tsm.errors, 1)

  game = newBroken()
  expectEqual("four errors " .. name, game.scan(badItems(1, 4)), "true: 5 nil nil nil nil 5")
  expectEqual("four errors, state, " .. name, game.ns.getTSMState(), "works")
  expectEqual("four errors, the pages, " .. name, game.nextFrame(), "0 then 0")
  local fifth = badItems(5, 5)
  game.scan(fifth)
  expectEqual("the fifth error in a later scan, the mark, " .. name, fifth.hasTSM, nil)
  expectEnd("the fifth error in a later scan, " .. name, game)

  game = newBroken()
  local items = badItems(1, 5)
  game.scan(items)
  expectEqual("five errors in one scan, the mark, " .. name, items.hasTSM, nil)
  expectEqual("five errors in one scan, the item behind them, " .. name, items[7].tsmPrice, nil)
  expectEnd("five errors in one scan, " .. name, game)
end

do -- Three test items fail, the last one has a price, and one item in the bags fails too.
  local game = newRunning()
  for index = 1, 3 do game.tsm.prices[TEST_ITEMS[index]] = fail end
  game.tsm.prices[TEST_ITEMS[4]] = 12
  breakItem(game, "bad 1")
  expectEqual("four errors, three of them at test items", game.scan(badItems(1, 1)), "true: 5 nil 5")
  expectEqual("four errors, three of them at test items, errors", game.tsm.errors, 4)
end

do -- Everything fails, as with a new version of TradeSkillMaster.
  local game = newRunning()
  game.tsm.isBroken = true
  for scan, errors in ipairs({ 4, 5, 5, 5 }) do -- one for each test item, and then the fifth
    expectEqual("everything fails, scan " .. scan, game.scan({ item("good"), item("better") }), "nil: nil nil")
    expectEqual("everything fails, errors after scan " .. scan, game.tsm.errors, errors)
  end
  expectEqual("everything fails, state", game.ns.getTSMState(), "failed")
  game.tsm.isBroken = false
  expectEqual("it works again, but only after the next login", game.scan({ item("good") }), "nil: nil")

  game = newRunning()
  game.scan({ item("good") })
  game.tsm.isBroken = true
  expectEqual("everything fails after a scan that worked", game.scan({ item("good"), item("better") }), "true: 5 nil")

  -- The fifth error at a test item: this very answer has to say so, because the options page shows it.
  game = newRunning()
  game.tsm.isBroken = true
  for question, state in ipairs({ "noPrices", "failed", "failed" }) do
    expectEqual("everything fails, state at question " .. question, game.ns.getTSMState(), state)
    expectEqual("everything fails, the pages at question " .. question, game.nextFrame(),
      question == 2 and "0 then 1" or "0 then 0")
  end
end

-- A table without what we need is no error, however often it is asked.
do
  local function answerName(link) return "i:" .. link end
  local function answerPrice() return 9 end
  for name, case in pairs({
    ["nothing"] = { nil, "nil: nil" }, ["false"] = { false, "nil: nil" }, ["a text"] = { "TSM", "nil: nil" },
    ["a number"] = { 4, "nil: nil" }, ["a function"] = { fail, "nil: nil" }, ["an empty table"] = { {}, "nil: nil" },
    ["a table without the price"] = { { ToItemString = answerName }, "nil: nil" },
    ["a table without the name"] = { { GetCustomPriceValue = answerPrice }, "true: nil" },
    ["a table with a text for the price"] = {
      { ToItemString = answerName, GetCustomPriceValue = "first" }, "nil: nil",
    },
    ["a table with a text for the name"] = {
      { ToItemString = "i:1", GetCustomPriceValue = answerPrice }, "true: nil",
    },
  }) do
    local game = newRunning()
    local own = game.globals.TSM_API
    game.globals.TSM_API = case[1]
    for _ = 1, 10 do expectEqual("TSM_API is " .. name, game.scan({ item("good") }), case[2]) end
    game.globals.TSM_API = own
    expectEqual("TSM_API was " .. name, game.scan({ item("good") }), "true: 5")
  end
end

-- How often TradeSkillMaster is asked

do
  local game = newRunning()
  local function newBags()
    local items = {}
    for slot = 1, 128 do
      local number = slot % 40
      if number > 0 and number % 10 > 0 then game.tsm.prices["i:item " .. number] = number end
      items[slot] = item("item " .. number)
    end
    return items
  end
  game.scan(newBags())
  expectEqual("128 slots with 40 links, and one test item", game.tsm.takeCounts(),
    "GetCustomPriceValue 41, IsAddOnLoaded 1, ToItemString 40")
  local items = newBags()
  game.scan(items)
  expectEqual("the same bags again", game.tsm.takeCounts(), "")
  expectEqual("the same bags again, a price", items[41].tsmPrice, 1)
  expectEqual("the same bags again, an item without one", items[50].tsmPrice, nil)
  items[128] = item("good")
  game.scan(items)
  expectEqual("one new link", game.tsm.takeCounts(), "GetCustomPriceValue 1, ToItemString 1")
end

do -- "The app brings new prices": they count only after the next login or /reload, which loads all files anew.
  local game = newRunning()
  game.scan({ item("good") })
  game.tsm.prices["i:good"] = 6
  expectEqual("a new price while the player is in the game", game.scan({ item("good") }), "true: 5")
  local later = newRunning(game.saved)
  later.tsm.prices["i:good"] = 6
  expectEqual("the new price after /reload", later.scan({ item("good") }), "true: 6")
end

-- The switch

for name, case in pairs({
  ["missing"] = { nil, true }, ["false"] = { false, false }, ["true"] = { true, true }, ["a text"] = { "off", true },
  ["a number"] = { 0, true }, ["a table"] = { {}, true },
}) do
  local game = newRunning({ tsmPrices = case[1] })
  expectEqual("on while the choice is " .. name, game.ns.isTSMOn(), case[2])
  expectEqual("a scan while the choice is " .. name, game.scan({ item("good") }), case[2] and "true: 5" or "nil: nil")
  if not case[2] then expectEqual("what is asked while it is off", game.tsm.takeCounts(), "") end
end

STATES["running with prices"] = {
  { isInstalled = true, isSwitchedOn = true, isLoaded = true, prices = { ["i:2589"] = 22 } }, "works",
}
for name, case in pairs(STATES) do
  local game = newGame()
  enterState(game, case)

  game.ns.switchTSM(false)
  expectEqual(name .. ", off", game.saved.tsmPrices, false)
  expectEqual(name .. ", what switching off asks", game.tsm.takeCounts(), "")
  expectEqual(name .. ", a scan while off", game.scan({ item("2589") }), "nil: nil")
  expectEqual(name .. ", what a scan while off asks", game.tsm.takeCounts(), "")
  expectEqual(name .. ", the state while off, which the options page needs", game.ns.getTSMState(), case[2])
  expectEqual(name .. ", still off", game.saved.tsmPrices, false)

  game.ns.switchTSM(true)
  expectEqual(name .. ", nothing is saved for on", next(game.saved), nil)
  expectEqual(name .. ", a scan after on", game.scan({ item("2589") }), case[2] == "works" and "true: 22" or "nil: nil")
  expectEqual(name .. ", still nothing saved", next(game.saved), nil)
  expectEqual(name .. ", each click scans once, after the choice is saved", table.concat(game.scansBySwitch, " "),
    "off on")
end

do -- Also after the fifth error the choice stays, and the player can change it.
  local game = newRunning()
  game.tsm.isBroken = true
  for _ = 1, 3 do game.scan({ item("good") }) end
  expectEqual("nothing is saved after five errors", next(game.saved), nil)
  game.ns.switchTSM(false)
  game.ns.switchTSM(true)
  expectEqual("switched off and on after five errors", game.ns.getTSMState(), "failed")
  expectEqual("errors after that", game.tsm.errors, 5)
end

do -- Off and on again: what is known is not asked for once more.
  local game = newRunning()
  game.scan({ item("good") })
  game.ns.switchTSM(false)
  game.tsm.takeCounts()
  expectEqual("switched off after a scan", game.scan({ item("good") }), "nil: nil")
  game.ns.switchTSM(true)
  expectEqual("switched on again", game.scan({ item("good") }), "true: 5")
  expectEqual("what is asked after that", game.tsm.takeCounts(), "")
end

-- Looted items

local NONE, ON_EQUIP = 0, 2 -- Enum.ItemBind

-- "each value of Enum.ItemBind and an unknown one", and what the game does not tell
for name, case in pairs({
  ["never"] = { NONE, true }, ["when picked up"] = { 1 }, ["when equipped"] = { ON_EQUIP, true },
  ["when used"] = { 3, true }, ["a quest item"] = { 4 }, ["5"] = { 5 }, ["6"] = { 6 }, ["to the account"] = { 7 },
  ["to the other account"] = { 8 }, ["to that one until equipped"] = { 9 }, ["10, which nobody knows"] = { 10 },
  ["-1, which nobody knows"] = { -1 }, ["not told"] = { nil },
}) do
  for quality = -1, 9 do -- -1 for one that the game does not tell. 6 to 9 are not in use on this client.
    local at = ("%s, quality %d"):format(name, quality)
    local game = newRunning()
    local isCounted = case[2] and quality > 0
    expectEqual("binds: " .. at, game.ns.getSecondPrice("good", quality >= 0 and quality or nil, case[1]),
      isCounted and 5 or nil)
    expectEqual("what is asked, binds: " .. at, game.tsm.takeCounts(),
      isCounted and "GetCustomPriceValue 1, ToItemString 1" or "")
  end
end

do -- Bags and tracker share what is known, so each link is asked for once. The switch of the price row does not matter.
  local ONCE = "GetCustomPriceValue 1, ToItemString 1"
  local game = newRunning()
  game.ns.getTSMState()
  game.tsm.takeCounts()
  expectEqual("in the bags first", game.scan({ item("good"), item("rare find") }), "true: 5 nil")
  game.tsm.takeCounts()
  expectEqual("then looted", game.ns.getSecondPrice("good", COMMON, NONE), 5)
  expectEqual("then looted, without a price", game.ns.getSecondPrice("rare find", COMMON, NONE), nil)
  expectEqual("what is asked then", game.tsm.takeCounts(), "")

  expectEqual("looted first", game.ns.getSecondPrice("better", COMMON, ON_EQUIP), 5)
  expectEqual("what is asked when it is looted", game.tsm.takeCounts(), ONCE)
  expectEqual("looted again", game.ns.getSecondPrice("better", COMMON, ON_EQUIP), 5)
  expectEqual("then in the bags", game.scan({ item("better") }), "true: 5")
  expectEqual("what is asked for the second and the third", game.tsm.takeCounts(), "")

  game.ns.switchTSM(false)
  game.tsm.prices["i:new"] = 8
  expectEqual("looted while the price row has no second price", game.ns.getSecondPrice("new", COMMON, NONE), 8)
  expectEqual("what is asked while the price row has none", game.tsm.takeCounts(), ONCE)
  expectEqual("a known one while the price row has none", game.ns.getSecondPrice("good", COMMON, NONE), 5)
  expectEqual("the bags meanwhile", game.scan({ item("good"), item("new") }), "nil: nil nil")
  expectEqual("the choice after looting", game.saved.tsmPrices, false)
end

for name, isInName in pairs({ ["in the price"] = false, ["in the name"] = true }) do -- three in the bags, two looted
  local game = newRunning()
  for _, link in ipairs(BAD_LINKS) do breakItem(game, link, isInName) end
  expectEqual("three errors " .. name, game.scan(badItems(1, 3)), "true: 5 nil nil nil 5")
  for index = 1, 4 do -- the first three are not asked for again
    expectEqual("looted, error " .. name, game.ns.getSecondPrice(BAD_LINKS[index], COMMON, NONE), nil)
  end
  expectEqual("four errors " .. name, game.tsm.errors, 4)
  expectEqual("four errors, state, " .. name, game.ns.getTSMState(), "works")
  expectEqual("four errors, the bags, " .. name, game.scan(badItems(1, 4)), "true: 5 nil nil nil nil 5")
  expectEqual("four errors, bags and loot, the pages, " .. name, game.nextFrame(), "0 then 0")

  expectEqual("the fifth error comes with loot, " .. name, game.ns.getSecondPrice(BAD_LINKS[5], COMMON, NONE), nil)
  expectEqual("five errors " .. name, game.tsm.errors, 5)
  expectEqual("five errors, state, " .. name, game.ns.getTSMState(), "failed")
  expectEqual("five errors, the pages, " .. name, game.nextFrame(), "0 then 1")
  game.tsm.takeCounts()
  expectEqual("five errors, the bags, " .. name, game.scan({ item("good") }), "nil: nil")
  expectEqual("five errors, new loot, " .. name, game.ns.getSecondPrice("never seen", COMMON, NONE), nil)
  expectEqual("what is asked after five errors " .. name, game.tsm.takeCounts(), "")
end

for name, answer in pairs({ -- odd answers, as in the bags
  ["zero"] = 0, ["a negative number"] = -5, ["a fraction"] = 22.5, ["infinity"] = math.huge, ["no number"] = 0 / 0,
  ["a text"] = "22", ["true"] = true, ["a table"] = {},
}) do
  local game = newRunning()
  game.tsm.prices["i:odd"] = answer
  expectEqual("looted, the price is " .. name, game.ns.getSecondPrice("odd", COMMON, NONE), nil)
  expectEqual("looted, errors after " .. name, game.tsm.errors, 0)
end

do -- a link that cannot be read yet: nothing is remembered
  local game = newRunning()
  game.tsm.names.good = false
  expectEqual("looted, not read yet", game.ns.getSecondPrice("good", COMMON, NONE), nil)
  game.tsm.names.good = nil
  expectEqual("looted, read later", game.ns.getSecondPrice("good", COMMON, NONE), 5)
end

print("tsm_test: ok")

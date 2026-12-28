-- Run from the repo root: luajit tests/earnings_test.lua
-- Loads Earnings.lua the way the game does and checks the session time, gold per hour, the waiting list, the lines and
-- the second value of a session, the counting and splitting of XP, the time in each zone, which dungeon ends a session,
-- what both histories keep and compare, and the reading of loot and kill messages. For the second value it also loads
-- TSM.lua, with a stand-in for the addon TradeSkillMaster.

local standIns = dofile("tests/own_frames.lua")

local ns = {}
assert(loadfile("Earnings.lua"))("Baggregate", ns)

local MINUTE, HOUR = 60, 3600
local SILVER, GOLD = 100, 10000
local START = 1000000 -- any time
local LOOTED_AT = 1700000300 -- the same, in seconds since 1970

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- A value in words, with everything that is in a table
local function describe(value)
  if type(value) ~= "table" then return tostring(value) end
  local fields = {}
  for key, member in pairs(value) do table.insert(fields, tostring(key) .. " = " .. describe(member)) end
  table.sort(fields)
  return "{ " .. table.concat(fields, ", ") .. " }"
end

-- Time

do
  local session = ns.startSession(START)
  expectEqual("a new session, seconds", ns.getSeconds(session, START), 0)
  expectEqual("a new session, coins", session.coins, 0)
  expectEqual("a new session, items", session.items, 0)
  expectEqual("a new session, waiting list", next(session.waiting), nil)
  expectEqual("a new session, incomplete", session.isIncomplete, false)
  expectEqual("the clock runs", ns.getSeconds(session, START + 10), 10)
end

do
  local session = ns.startSession(START)
  ns.pauseSession(session, START + 10 * MINUTE)
  expectEqual("the clock stands still during a pause", ns.getSeconds(session, START + 15 * MINUTE), 10 * MINUTE)
  ns.resumeSession(session, START + 15 * MINUTE)
  expectEqual("a pause is not counted", ns.getSeconds(session, START + 16 * MINUTE), 11 * MINUTE)
end

do
  local logout = START + 42 * MINUTE
  local login = logout + 8 * HOUR
  local session = ns.startSession(START)
  ns.closeSession(session, logout)
  ns.reopenSession(session, login, false)
  expectEqual("login pauses", session.runningSince, nil)
  expectEqual("8 hours offline are not counted", ns.getSeconds(session, login + MINUTE), 42 * MINUTE)
  ns.resumeSession(session, login + MINUTE)
  expectEqual("the clock goes on after login and Resume", ns.getSeconds(session, login + 2 * MINUTE), 43 * MINUTE)
end

do
  local session = ns.startSession(START)
  ns.closeSession(session, START + 100)
  ns.reopenSession(session, START + 105, true)
  expectEqual("reload while running goes on, without the loading time", ns.getSeconds(session, START + 115), 110)
end

do
  local session = ns.startSession(START)
  ns.pauseSession(session, START + 100)
  ns.closeSession(session, START + 200)
  ns.reopenSession(session, START + 205, true)
  expectEqual("reload while paused stays paused", session.runningSince, nil)
  expectEqual("reload while paused, seconds", ns.getSeconds(session, START + 300), 100)
end

do
  local session = ns.startSession(START)
  ns.closeSession(session, START + 100)
  ns.closeSession(session, START + 100)
  ns.reopenSession(session, START + 105, false)
  expectEqual("closing twice counts the time once", ns.getSeconds(session, START + 200), 100)
end

-- After a restart of the computer the clock starts again at a small number.
for _, isReload in ipairs({ false, true }) do
  local name = isReload and "smaller clock after a reload" or "smaller clock after a login"
  local session = ns.startSession(START)
  ns.closeSession(session, START + 100)
  ns.reopenSession(session, 5, isReload)
  expectEqual(name .. ", nothing lost", ns.getSeconds(session, 5), 100)
  ns.resumeSession(session, 5)
  expectEqual(name .. ", the clock goes on", ns.getSeconds(session, 15), 110)
end

do
  local session = ns.startSession(START)
  ns.pauseSession(session, START + 0.75)
  ns.resumeSession(session, START + 10)
  ns.pauseSession(session, START + 10.75)
  ns.resumeSession(session, START + 20)
  ns.pauseSession(session, START + 20.75)
  expectEqual("fractions are not lost over several pauses", ns.getSeconds(session, START + 30), 2.25)
end

do
  local session = ns.startSession(START)
  ns.resumeSession(session, START + 10)
  expectEqual("Resume while running loses no time", ns.getSeconds(session, START + 20), 20)
end

-- Gold per hour

local function expectPerHour(name, seconds, coins, items, expected)
  local session = ns.startSession(START)
  session.coins, session.items = coins, items
  expectEqual(name, ns.getPerHour(session, START + seconds), expected)
end

expectPerHour("half an hour with 1 gold 50 silver", 30 * MINUTE, 50 * SILVER, 1 * GOLD, 3 * GOLD)
expectPerHour("rounded down to silver", 42 * MINUTE + 17,
  1 * GOLD + 22 * SILVER + 35, 2 * GOLD + 17 * SILVER + 80, 4 * GOLD + 82 * SILVER)
expectPerHour("below 1 gold with copper", 30 * MINUTE, 40 * SILVER + 5, 0, 80 * SILVER + 10)
expectPerHour("below 1 gold, rounded down to copper", 70, 1 * SILVER, 0, 51 * SILVER + 42)
expectPerHour("nothing at 59 seconds", 59, 1 * SILVER, 0, nil)
expectPerHour("nothing at 59.9 seconds", 59.9, 1 * SILVER, 0, nil)
expectPerHour("a number at 60 seconds", 60, 1 * SILVER, 0, 60 * SILVER)

-- Waiting list

-- Stands in for the price lookup. prices: [link] = copper, nothing while it is still loading. calls: gets how often
-- each link was asked for, may be left out
local function lookup(prices, calls)
  return function(link)
    if calls then calls[link] = (calls[link] or 0) + 1 end
    return prices[link]
  end
end

local function expectPass(name, session, getPrice, hasGrown, items)
  expectEqual(name .. ", whether items grew", ns.countWaiting(session, getPrice), hasGrown)
  expectEqual(name .. ", items", session.items, items)
end

do
  local session = ns.startSession(START)
  local calls = {}
  local getPrice = lookup({ cloth = 13 }, calls)
  ns.addItem(session, "cloth", 2, LOOTED_AT)
  ns.addItem(session, "cloth", 3, LOOTED_AT)
  expectEqual("nothing is counted before the pass", session.items, 0)
  expectPass("several of one item, price there at once", session, getPrice, true, 65)
  expectEqual("several of one item, price calls", calls.cloth, 1)
  expectEqual("a counted item waits no longer", next(session.waiting), nil)
  expectPass("a second pass counts nothing twice", session, getPrice, false, 65)
  ns.addItem(session, "cloth", 1, LOOTED_AT)
  expectPass("the same item looted again", session, getPrice, true, 78)
end

do
  local session, prices = ns.startSession(START), {}
  local getPrice = lookup(prices)
  ns.addItem(session, "sword", 1, LOOTED_AT)
  expectPass("price still missing", session, getPrice, false, 0)
  expectEqual("an item without a known price keeps waiting", session.waiting.sword, 1)
  prices.sword = 4 * SILVER
  expectPass("price arrives later", session, getPrice, true, 4 * SILVER)
  expectPass("price arrived later, next pass", session, getPrice, false, 4 * SILVER)
end

do
  local session = ns.startSession(START)
  ns.addItem(session, "letter", 1, LOOTED_AT)
  expectPass("price 0", session, lookup({ letter = 0 }), false, 0)
  expectEqual("an item with price 0 waits no longer", next(session.waiting), nil)
end

do
  local session, prices = ns.startSession(START), { cloth = 13, herb = 25 }
  local getPrice = lookup(prices)
  ns.addItem(session, "sword", 1, LOOTED_AT)
  ns.addItem(session, "cloth", 2, LOOTED_AT)
  ns.addItem(session, "herb", 3, LOOTED_AT)
  expectPass("two items arrive while another keeps waiting", session, getPrice, true, 101)
  expectEqual("the other item still waits", session.waiting.sword, 1)
  expectEqual("only the other item still waits", next(session.waiting, next(session.waiting)), nil)
  prices.sword = 200
  expectPass("the other item arrives", session, getPrice, true, 301)
end

-- The price arrives inside the call that asks for it. The call itself may still return nothing.
do
  local session, prices = ns.startSession(START), {}
  local function getPrice(link)
    local price = prices[link]
    prices[link] = 13
    return price
  end
  ns.addItem(session, "cloth", 2, LOOTED_AT)
  ns.addItem(session, "wool", 1, LOOTED_AT)
  expectPass("prices arrive inside their calls", session, getPrice, false, 0)
  expectPass("prices arrived inside their calls, next pass", session, getPrice, true, 39)
end

-- Whatever listens to the item event inside a price call starts a pass of its own and adds loot.
do
  local session, hasLooted = ns.startSession(START), false
  local getPrice = lookup({ cloth = 13, wool = 20, herb = 25, ore = 30 })
  local function getPriceAndLoot(link)
    if not hasLooted then
      hasLooted = true
      ns.countWaiting(session, getPrice)
      ns.addItem(session, "herb", 1, LOOTED_AT)
      ns.addItem(session, "ore", 1, LOOTED_AT)
    end
    return getPrice(link)
  end
  ns.addItem(session, "cloth", 1, LOOTED_AT)
  ns.addItem(session, "wool", 1, LOOTED_AT)
  expectPass("a pass and new loot inside a price call", session, getPriceAndLoot, true, 33)
  expectPass("the new loot is counted by the next pass", session, getPrice, true, 88)
end

-- History

local STARTED_AT, FINISHED_AT = 1700000000, 1700090000 -- any two times, in seconds since 1970

local function startInWestfall(coins)
  local session = ns.startSession(START, STARTED_AT, "Westfall")
  session.coins = coins
  return session
end

-- ask: one of the two functions that say why a session cannot be saved. It has to give the same reason as Reset, and
-- change nothing.
local function expectReason(ask, session, seconds, reason)
  local before = describe(session)
  expectEqual("the reason without Reset", ask(session, START + seconds), reason)
  expectEqual("the session after the question", describe(session), before)
end

local function toEntry(session, seconds, onlyCoins)
  local reason = ns.whyNotSaved(session, START + seconds)
  expectReason(ns.whyNotSaved, session, seconds, reason)
  local function check(...)
    expectEqual("the reason of Reset", select(2, ...), reason)
    expectEqual("whether there is an entry", ... ~= nil, reason == nil)
    return ...
  end
  return check(ns.toEntry(session, START + seconds, FINISHED_AT, "Anna", onlyCoins or false))
end

-- A login asks for the reason before reopenLines has seen to the lines. An older version has none, and a file that was
-- changed by hand has damaged ones. What counts without a line gives the same answer.
for _, lines in ipairs({ false, 5, "text", {} }) do -- false: none
  for _, case in ipairs({ -- { what else the session has, the reason, nil for none }
    { {}, "nothing" }, { { activeSeconds = 59 }, "tooShort" }, { { coins = 1 } }, { { isUnlisted = true } },
    { { waiting = { ["|Hitem:1|h"] = 1 } } },
  }) do
    local session = { activeSeconds = 60, coins = 0, items = 0, waiting = {}, lines = lines or nil }
    for key, value in pairs(case[1]) do session[key] = value end
    expectReason(ns.whyNotSaved, session, 0, case[2])
  end
end

do
  local session = startInWestfall(50 * SILVER)
  session.items = 1 * GOLD
  local entry = toEntry(session, 30 * MINUTE)
  expectEqual("saving a running session, start", entry.startedAt, STARTED_AT)
  expectEqual("saving a running session, zone", entry.zone, "Westfall")
  expectEqual("saving a running session, character", entry.character, "Anna")
  expectEqual("saving a running session, length", entry.seconds, 30 * MINUTE)
  expectEqual("saving a running session, amount", entry.copper, 1 * GOLD + 50 * SILVER)
  expectEqual("saving a running session, incomplete", entry.isIncomplete, false)
  expectEqual("saving a running session, gold per hour", ns.getRate(entry.copper, entry.seconds), 3 * GOLD)
end

do
  local session = startInWestfall(5 * SILVER)
  ns.pauseSession(session, START + 30 * MINUTE + 0.5)
  expectEqual("paused time is left out, fractions are kept",
    toEntry(session, 30 * MINUTE + 2 * HOUR).seconds, 30 * MINUTE + 0.5)
end

local function expectNoEntry(name, session, seconds, expectedReason)
  local entry, reason = toEntry(session, seconds)
  expectEqual(name, entry, nil)
  expectEqual(name .. ", reason", reason, expectedReason)
end

expectNoEntry("too short", startInWestfall(5 * SILVER), 59.9, "tooShort")
expectNoEntry("too short and nothing counted", startInWestfall(0), 10, "tooShort")
expectEqual("just long enough", toEntry(startInWestfall(5 * SILVER), 60).seconds, 60)
expectEqual("a saved session has no reason", select("#", toEntry(startInWestfall(5 * SILVER), 60)), 1)
expectNoEntry("no loot", startInWestfall(0), 20 * MINUTE, "nothing")

-- "Sessions that are not saved": whatever was looted saves a session, also if it makes 0 copper per hour.
local function expectEntry(name, session, seconds, copper, isIncomplete)
  local entry, reason = toEntry(session, seconds)
  expectEqual(name .. ", reason", reason, nil)
  expectEqual(name, ("%s copper, %s seconds, incomplete %s"):format(entry.copper, entry.seconds,
    tostring(entry.isIncomplete)), ("%s copper, %s seconds, incomplete %s"):format(copper, seconds,
    tostring(isIncomplete)))
  expectEqual(name .. ", gold per hour", ns.getRate(entry.copper, entry.seconds), 0)
  return entry
end

expectEntry("1 copper in two hours", startInWestfall(1), 2 * HOUR, 1, false)
expectEntry("less than 1 copper per hour", startInWestfall(4), 8 * HOUR, 4, false)
do
  local session = startInWestfall(0)
  session.items = 4
  expectEntry("less than 1 copper per hour, only items", session, 8 * HOUR, 4, false)
end

-- Three items that no vendor buys. price, isOff: what the second prices say, as countWaiting gets it
for name, case in pairs({
  ["with a second price"] = { 5 * GOLD, nil, 15 * GOLD }, ["with second prices, but none for it"] = {},
  ["without second prices"] = { nil, true },
}) do
  local price, isOff, more = unpack(case, 1, 3)
  name = "only loot that no vendor buys, " .. name
  local session = startInWestfall(0)
  for index = 1, 3 do ns.addItem(session, "letter", 1, LOOTED_AT + index) end
  ns.countWaiting(session, lookup({ letter = 0 }), function() return price, isOff end)
  expectEqual(name .. ", what waits", next(session.waiting), nil)
  expectNoEntry(name .. ", too short", session, 59, "tooShort")
  local entry = expectEntry(name, session, 20 * MINUTE, 0, false)
  expectEqual(name .. ", more by the second price", entry.secondMore, more)
  ns.moveLines(entry, session)
  expectEqual(name .. ", its lines", #entry.lines, 3)
end

do -- an item that waits, without a line if an older version has looted it
  local session = startInWestfall(0)
  session.waiting.sword = 1
  expectNoEntry("only an item that waits without a line, too short", session, 59, "tooShort")
  expectEntry("only an item that waits without a line", session, 5 * MINUTE, 0, true)
end
do
  local session = startInWestfall(0)
  session.isIncomplete = true
  expectNoEntry("only hidden loot", session, 5 * MINUTE, "nothing")
  expectNoEntry("only hidden loot, too short", session, 59, "tooShort")
end
expectNoEntry("1 copper, too short", startInWestfall(1), 59, "tooShort")

-- Until then only a session with at least 1 copper per hour was saved. That condition is written out here: whatever it
-- has let through still gets the same fields with the same values.
do
  local count = 0
  local function compare(coins, items, seconds, more, hasMissed)
    if seconds < 60 or math.floor((coins + items) * 3600 / seconds) == 0 then return end
    for number = 0, 15 do
      local isHidden, waits = number % 2 > 0, number % 4 > 1
      local onlyCoins, isOn = number % 8 > 3, number > 7
      local session = startInWestfall(coins)
      session.items, session.secondMore, session.secondMissed = items, more, hasMissed
      session.isIncomplete = isHidden
      if waits then session.waiting.sword = 2 end
      local expectedMore = more or isOn and 0 or nil
      local expected = {
        startedAt = STARTED_AT, zone = "Westfall", zones = "Westfall " .. seconds, character = "Anna",
        seconds = seconds, copper = coins + items, isIncomplete = isHidden or waits or onlyCoins,
        secondMore = expectedMore, secondMissed = expectedMore and hasMissed,
      }
      local name = ("as before, %s and %s in %s seconds, case %d"):format(coins, items, seconds, number)
      local entry, reason = ns.toEntry(session, START + seconds, FINISHED_AT, "Anna", onlyCoins, isOn)
      expectEqual(name .. ", reason", reason, nil)
      entry.zones = standIns.listZones(entry.zones)
      expectEqual(name, standIns.listFields(entry), standIns.listFields(expected))
      count = count + 1
    end
  end
  for _, coins in ipairs({ 0, 1, 2, 7, 59, 60, 99, 100, 3599, 9999, 10000, 10099, 1234567, 123456789012 }) do
    for _, items in ipairs({ 0, 1, 99, 10000, 88888888 }) do
      for _, seconds in ipairs({ 0, 59.9, 60, 60.5, 3599, 3600, 3601, 7200, 8 * HOUR, 100 * HOUR, 5000 * HOUR }) do
        compare(coins, items, seconds)
        compare(coins, items, seconds, nil, true)
        compare(coins, items, seconds, 500, true)
        compare(coins, items, seconds, -1)
      end
    end
  end
  assert(count > 20000, "too few were compared: " .. count)
end

do
  local session = startInWestfall(10 * SILVER)
  session.isIncomplete = true
  expectEqual("hidden loot", toEntry(session, 5 * MINUTE).isIncomplete, true)
end

do
  local session = startInWestfall(10 * SILVER)
  ns.addItem(session, "sword", 1, LOOTED_AT)
  local entry = toEntry(session, 5 * MINUTE)
  expectEqual("price still missing at the end, incomplete", entry.isIncomplete, true)
  expectEqual("price still missing at the end, amount", entry.copper, 10 * SILVER)
  session.coins = 0
  expectEntry("only loot without its price", session, 5 * MINUTE, 0, true)
end

expectEqual("only coins counted", toEntry(startInWestfall(10 * SILVER), 5 * MINUTE, true).isIncomplete, true)

do
  local session = ns.startSession(START) -- as v0.0.1-alpha did
  session.coins = 10 * SILVER
  local entry = toEntry(session, 5 * MINUTE)
  expectEqual("a session without a start, start", entry.startedAt, FINISHED_AT)
  expectEqual("a session without a zone, zone", entry.zone, nil)
end

local function expectHistory(name, history, expected)
  expectEqual(name .. ", number of entries", #history, #expected)
  for place, entry in ipairs(expected) do
    expectEqual(name .. ", place " .. place, history[place], entry)
  end
end

do
  local history = {}
  local monday, tuesday, wednesday = { startedAt = 1 }, { startedAt = 2 }, { startedAt = 3 }
  ns.addEntry(history, tuesday)
  ns.addEntry(history, wednesday)
  expectHistory("the newest first", history, { wednesday, tuesday })
  ns.addEntry(history, monday)
  expectHistory("started earlier, reset later", history, { wednesday, tuesday, monday })
  local alsoTuesday = { startedAt = 2 }
  ns.addEntry(history, alsoTuesday)
  expectHistory("two with the same start", history, { wednesday, alsoTuesday, tuesday, monday })
end

do
  local function createEntry() -- the same values every time, so that only the table itself tells them apart
    return toEntry(startInWestfall(10 * SILVER), 5 * MINUTE)
  end
  local first, second, third = createEntry(), createEntry(), createEntry()
  local history = { first, second, third }
  ns.removeEntry(history, second)
  expectHistory("the middle one removed, others with the same values stay", history, { first, third })
  ns.removeEntry(history, second)
  expectHistory("removing one that is no longer there", history, { first, third })
end

local function expectBest(name, history, entry, perHour)
  local best, bestRate = ns.getBest(history)
  expectEqual(name .. ", entry", best, entry)
  expectEqual(name .. ", gold per hour", bestRate, perHour)
end

do
  local steady = { seconds = HOUR, copper = 10 * GOLD }
  local lucky = { seconds = 2 * MINUTE + 10, copper = 50 * SILVER }
  local slow = { seconds = HOUR, copper = 5 * GOLD }
  expectBest("short and lucky", { steady, lucky, slow }, lucky, 13 * GOLD + 84 * SILVER)
  expectBest("best of one entry", { slow }, slow, 5 * GOLD)
  expectBest("best of an empty list", {}, nil, nil)
  -- Equal as shown, although the second one earned a little more.
  local newer, older = { seconds = HOUR, copper = 5 * GOLD + 1 }, { seconds = HOUR, copper = 5 * GOLD + 2 }
  expectBest("a tie", { newer, older }, newer, 5 * GOLD)
end

-- The lines, one for each income

local CLOTH_PART, SWORD_PART = "item:4306::::::::14:1491:::::::::", "item:2488::::::::14:1491:::::::::"
local CLOTH = "|cnIQ1:|H" .. CLOTH_PART .. "|h[Silk Cloth]|h|r"
local SWORD = "|cnIQ2:|H" .. SWORD_PART .. "|h[Gladius]|h|r"

local function expectLines(name, session, ...)
  expectEqual(name .. ", lines", table.concat(session.lines, "\n"), table.concat({ ... }, "\n"))
end

do -- "One body"
  local session = ns.startSession(START, STARTED_AT)
  expectLines("a new session", session)
  expectEqual("a line of coins", ns.addCoins(session, 214, false, 1700000600), "1700000600 214")
  expectEqual("a line of an item", ns.addItem(session, CLOTH, 2, 1700000600), "1700000600 ? - 2 " .. CLOTH_PART)
  local hasGrown, changed = ns.countWaiting(session, lookup({ [CLOTH] = 63 }))
  expectEqual("one body, whether items grew", hasGrown, true)
  expectEqual("one body, the line with its value", standIns.listFields(changed),
    ("1700000600 ? - 2 %s 1700000600 126 - 2 %s"):format(CLOTH_PART, CLOTH_PART))
  ns.addItem(session, SWORD, 1, 1700000600)
  hasGrown, changed = ns.countWaiting(session, lookup({}))
  expectEqual("one body, without the price of the sword", hasGrown, false)
  expectEqual("one body, no line has changed", changed, nil)
  expectLines("one body", session,
    "1700000600 214", "1700000600 126 - 2 " .. CLOTH_PART, "1700000600 ? - 1 " .. SWORD_PART)
  expectEqual("one body, coins", session.coins, 214)
  expectEqual("one body, items", session.items, 126)
  expectEqual("one body, a share", session.hasShare, nil)
end

do -- "The same item twice", and the clock of the game goes back in between
  local session, getPrice = ns.startSession(START, STARTED_AT), lookup({ [CLOTH] = 63 })
  ns.addItem(session, CLOTH, 2, 1700000601)
  ns.countWaiting(session, getPrice)
  ns.addCoins(session, 200, true, 1700000599)
  ns.addItem(session, CLOTH, 3, 1700000600)
  ns.countWaiting(session, getPrice)
  expectLines("the same item twice", session,
    "1700000601 126 - 2 " .. CLOTH_PART, "1700000599 200 s", "1700000600 189 - 3 " .. CLOTH_PART)
  expectEqual("the same item twice, items", session.items, 315)
  expectEqual("the same item twice, a share", session.hasShare, true)
end

do -- "Three lines wait for one item"
  local session = ns.startSession(START, STARTED_AT)
  ns.addItem(session, SWORD, 1, 1700000600)
  ns.addItem(session, CLOTH, 5, 1700000601)
  ns.addItem(session, SWORD, 2, 1700000602)
  ns.addItem(session, SWORD, 1, 1700000603)
  local hasGrown, changed = ns.countWaiting(session, lookup({ [SWORD] = 4 * SILVER }))
  expectEqual("three lines wait, whether items grew", hasGrown, true)
  expectEqual("three lines wait, items", session.items, 16 * SILVER)
  expectLines("three lines wait", session, "1700000600 400 - 1 " .. SWORD_PART, "1700000601 ? - 5 " .. CLOTH_PART,
    "1700000602 800 - 2 " .. SWORD_PART, "1700000603 400 - 1 " .. SWORD_PART)
  local count = 0
  for old, new in pairs(changed) do
    count = count + 1
    expectEqual("three lines wait, old and new", new, (old:gsub("%?", old:find("- 2", 1, true) and "800" or "400")))
  end
  expectEqual("three lines wait, how many have changed", count, 3)
end

do -- "A new level in between": the same item has another link then
  local session = ns.startSession(START, STARTED_AT)
  local later = SWORD:gsub(":14:", ":15:")
  ns.addItem(session, SWORD, 1, 1700000600)
  ns.addItem(session, later, 2, 1700000700)
  ns.countWaiting(session, lookup({ [later] = 400 }))
  expectLines("a new level, one price", session,
    "1700000600 ? - 1 " .. SWORD_PART, "1700000700 800 - 2 " .. SWORD_PART:gsub(":14:", ":15:"))
  ns.countWaiting(session, lookup({ [SWORD] = 400, [later] = 400 }))
  expectLines("a new level, both prices", session,
    "1700000600 400 - 1 " .. SWORD_PART, "1700000700 800 - 2 " .. SWORD_PART:gsub(":14:", ":15:"))
  expectEqual("a new level, items", session.items, 1200)
end

do -- a link without the part for the tooltip, no vendor price, and amounts above 2^31
  local session = ns.startSession(START, STARTED_AT)
  ns.addItem(session, "an old map", 1, 1700000600)
  ns.addItem(session, CLOTH, 3, 1700000601)
  ns.addItem(session, SWORD, 1, 1700000602)
  ns.countWaiting(session, lookup({ ["an old map"] = 25, [CLOTH] = 1500000000, [SWORD] = 0 }))
  ns.addCoins(session, 3000000000, false, 1700000603)
  expectLines("odd items and large amounts", session, "1700000600 25 - 1 an old map",
    "1700000601 4500000000 - 3 " .. CLOTH_PART, "1700000602 0 - 1 " .. SWORD_PART, "1700000603 3000000000")
  expectEqual("a link without that part is read whole", ns.readLine(session.lines[1]).item, "an old map")
  expectEqual("a large line of an item", ns.readLine(session.lines[2]).copper, 4500000000)
  expectEqual("a large line of coins", ns.readLine(session.lines[4]).copper, 3000000000)
  expectEqual("large amounts", session.coins + session.items, 7500000025)
end

do -- "Exactly 1,000", "One more", "A price that comes late"
  local session = ns.startSession(START, STARTED_AT)
  ns.addItem(session, SWORD, 2, 1700000001)
  for index = 2, 1000 do ns.addCoins(session, 1, false, 1700000000 + index) end
  expectEqual("exactly 1,000, lines", #session.lines, 1000)
  expectEqual("exactly 1,000, the oldest", session.lines[1], "1700000001 ? - 2 " .. SWORD_PART)
  expectEqual("exactly 1,000, cut", session.isCut, nil)
  ns.addCoins(session, 1, false, 1700001001)
  expectEqual("one more, lines", #session.lines, 1000)
  expectEqual("one more, the oldest", session.lines[1], "1700000002 1")
  expectEqual("one more, the newest", session.lines[1000], "1700001001 1")
  expectEqual("one more, cut", session.isCut, true)
  expectEqual("one more, coins", session.coins, 1000)

  local lines = table.concat(session.lines, "\n")
  local hasGrown, changed = ns.countWaiting(session, lookup({ [SWORD] = 400 }))
  expectEqual("a price that comes late, whether items grew", hasGrown, true)
  expectEqual("a price that comes late, no line has changed", changed, nil)
  expectLines("a price that comes late", session, lines)
  expectPass("a price that comes late, once", session, lookup({ [SWORD] = 400 }), false, 800)

  -- One of its two lines was cut. The other one gets its own count, and the amount is that of both.
  ns.addItem(session, SWORD, 2, 1700001002)
  for index = 1003, 2001 do ns.addCoins(session, 1, false, 1700000000 + index) end
  expectEqual("an item just before the end", session.lines[1], "1700001002 ? - 2 " .. SWORD_PART)
  ns.addItem(session, SWORD, 3, 1700002002)
  ns.countWaiting(session, lookup({ [SWORD] = 400 }))
  expectEqual("one of two lines was cut, the other one", session.lines[1000], "1700002002 1200 - 3 " .. SWORD_PART)
  expectEqual("one of two lines was cut, items", session.items, 2800)
end

-- What a line says

local function expectRead(line, expected)
  expectEqual("reading " .. line, standIns.listFields(ns.readLine(line)), expected)
end

expectRead("1700000600 214", "copper 214, isShare false, time 1700000600")
expectRead("1700000600 200 s", "copper 200, isShare true, time 1700000600")
expectRead("1700000600 126 - 2 item:4306::: of the Owl",
  "copper 126, count 2, isLost false, isWaiting false, item item:4306::: of the Owl, time 1700000600")
expectRead("1700000600 126 480 2 item:4306",
  "copper 126, count 2, isLost false, isWaiting false, item item:4306, second 480, time 1700000600")
expectRead("1700000600 ? - 2 item:4306",
  "count 2, isLost false, isWaiting true, item item:4306, time 1700000600")
expectRead("1700000600 x - 2 item:4306",
  "count 2, isLost true, isWaiting false, item item:4306, time 1700000600")

expectRead("9999999999 214", "copper 214, isShare false, time 9999999999") -- in the year 2286

expectEqual("reading nothing", ns.readLine(), nil)
for _, damaged in ipairs({
  5, true, {}, print, "", " ", "text", "a text of five words",
  "1700000600", "1700000600 ", " 214", "x 214", "1700000600 x", "1700000600 ?", "1700000600 -", -- coins
  "1700000600 214 ", " 1700000600 214", "1700000600  214", "1700000600 214 t", "1700000600 214 s s", "1700000600 s",
  "1700000600 -214", "1700000600 2.5", "1700000600 1e+15", "0x10 214", "1700000600 123456789012345",
  "1700000600 126 480 2", "1700000600 126 480 2 ", "1700000600 126 2 item:4306", "126 - 2 item:4306", -- items
  "x 126 480 2 item:4306", "1700000600 y 480 2 item:4306", "1700000600 - 480 2 item:4306",
  "1700000600 126 x 2 item:4306", "1700000600 126 ? 2 item:4306", "1700000600 126 480 x item:4306",
  "1700000600 126 480 - item:4306", "1700000600 126  2 item:4306",
  "10000000000 214", "999999999999 214", "99999999999999 214 s", -- a time for which there may be no date
  "10000000000 126 480 2 item:4306", "99999999999999 ? - 2 item:4306",
}) do
  expectEqual("reading what is no line: " .. tostring(damaged), ns.readLine(damaged), nil)
end

-- The lines after a login

-- What the game writes to the disk and reads again: other tables with the same values.
local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = copy(member) end
  return result
end

local function listAmounts(session)
  return ("%s seconds, %s coins, %s items, waiting %s"):format(
    session.activeSeconds, session.coins, session.items, standIns.listFields(session.waiting))
end

-- change(saved): what an older version or a damaged file has made of the saved session. May be left out.
local function login(name, session, change)
  local saved = copy(session)
  if change then change(saved) end
  local amounts = listAmounts(saved)
  ns.reopenSession(saved, 5, false)
  ns.reopenLines(saved)
  expectEqual(name .. ", amounts", listAmounts(saved), amounts)
  expectEqual(name .. ", listed", saved.listed, saved.coins + saved.items)
  return saved
end

local function expectMarks(name, session, isCut, isUnlisted, secondMissed)
  expectEqual(name .. ", cut", session.isCut, isCut)
  expectEqual(name .. ", not listed", session.isUnlisted, isUnlisted)
  expectEqual(name .. ", without a second price", session.secondMissed, secondMissed)
end

-- A session of v0.0.14-alpha has none of the new fields. Each case: coins, items, what waits, and both marks
for name, case in pairs({
  ["coins and items from before the update"] = { 40000, 500, {}, true, true },
  ["only coins from before the update"] = { 40000, 0, {}, true, nil },
  ["only items from before the update"] = { 0, 500, {}, true, true },
  ["only an item without its price from before the update"] = { 0, 0, { [SWORD] = 1 }, true, nil },
  ["coins and an item without its price from before the update"] = { 40000, 0, { [SWORD] = 1 }, true, nil },
  ["nothing looted before the update"] = { 0, 0, {}, nil, nil },
}) do
  local session = login(name, {
    activeSeconds = 1800, coins = case[1], items = case[2], waiting = case[3], isIncomplete = false,
    startedAt = STARTED_AT, zone = "Westfall",
  })
  expectLines(name, session)
  expectMarks(name, session, nil, case[4], case[5])
  ns.addCoins(session, 200, false, 1700000600)
  expectLines(name .. ", the next loot", session, "1700000600 200")
  expectEqual(name .. ", the next loot, coins", session.coins, case[1] + 200)
end

-- For countWaiting while the second prices are on: none for any item
local function getNoSecond() end

-- 2 silver, a counted cloth and a sword without its price, after half an hour
local LINES = { "1700000600 200", "1700000601 63 - 1 " .. CLOTH_PART, "1700000602 ? - 2 " .. SWORD_PART }
local function newListed()
  local session = ns.startSession(START, STARTED_AT, "Westfall")
  ns.addCoins(session, 200, false, 1700000600)
  ns.addItem(session, CLOTH, 1, 1700000601)
  ns.countWaiting(session, lookup({ [CLOTH] = 63 }), getNoSecond)
  ns.addItem(session, SWORD, 2, 1700000602)
  ns.closeSession(session, START + 1800)
  return session
end

do
  local session = login("an older version without loot", newListed())
  expectLines("an older version without loot", session, unpack(LINES))
  expectMarks("an older version without loot", session, nil, nil, nil)
  ns.countWaiting(session, lookup({ [SWORD] = 400 }), getNoSecond)
  expectLines("a price after a login", session, LINES[1], LINES[2], "1700000602 800 - 2 " .. SWORD_PART)
  expectEqual("a price after a login, items", session.items, 863)
  expectMarks("the next login", login("the next login", session), nil, nil, nil)
end

do -- "An older version in between"
  local session = login("an older version with coins", newListed(), function(saved)
    saved.coins = saved.coins + 1 * GOLD
  end)
  expectLines("an older version with coins", session, unpack(LINES))
  expectMarks("an older version with coins", session, nil, true, true) -- there is an item in the session
  expectMarks("an older version with coins, the next login", login("the next login", session), nil, true, true)

  session = ns.startSession(START, STARTED_AT)
  ns.addCoins(session, 200, true, 1700000600)
  session = login("only coins", session, function(saved) saved.coins = saved.coins + 1 * GOLD end)
  expectLines("only coins", session, "1700000600 200 s")
  expectMarks("only coins", session, nil, true, nil)

  session = login("an older version with an item", newListed(), function(saved) saved.items = saved.items + 25 end)
  expectLines("an older version with an item", session, unpack(LINES))
  expectMarks("an older version with an item", session, nil, true, true)
end

-- The older version has counted an item that has a line. price: 0 for one that no vendor buys
for _, price in ipairs({ 400, 0 }) do
  local name = "an older version has counted what was waiting, for " .. price
  local waiting = newListed()
  ns.addItem(waiting, "letter", 1, 1700000603)
  local session = login(name, waiting, function(saved)
    saved.items, saved.waiting[SWORD] = saved.items + 2 * price, nil
  end)
  expectLines(name, session, LINES[1], LINES[2], "1700000602 x - 2 " .. SWORD_PART, "1700000603 ? - 1 letter")
  expectMarks(name, session, nil, price > 0 or nil, price > 0 or nil)
  ns.addItem(session, SWORD, 1, 1700000700)
  ns.countWaiting(session, lookup({ [SWORD] = price }))
  expectLines(name .. ", looted again", session, LINES[1], LINES[2], "1700000602 x - 2 " .. SWORD_PART,
    "1700000603 ? - 1 letter", ("1700000700 %d - 1 %s"):format(price, SWORD_PART))
end

-- The older version has looted something whose price had not come by the logout. How many of the 5 pieces that wait
-- then have a line. The sums are as before, so only that tells.
for pieces, isUnlisted in pairs({ [0] = true, [2] = true, [4] = true, [5] = false }) do
  for _, isCut in ipairs({ false, true }) do
    local name = ("%d of 5 pieces have a line%s"):format(pieces, isCut and ", with a cut list" or "")
    local waiting, lines = ns.startSession(START, STARTED_AT), {}
    ns.addCoins(waiting, 200, false, 1700000600)
    lines[1] = "1700000600 200"
    for index = 1, pieces / 2 do -- in lines of two pieces each
      ns.addItem(waiting, SWORD, 2, 1700000600 + index)
      table.insert(lines, ("%d ? - 2 %s"):format(1700000600 + index, SWORD_PART))
    end
    if pieces % 2 > 0 then
      ns.addItem(waiting, SWORD, 1, 1700000610)
      table.insert(lines, "1700000610 ? - 1 " .. SWORD_PART)
    end
    waiting.isCut = isCut or nil
    local session = login(name, waiting, function(saved) saved.waiting[SWORD] = 5 end)
    expectLines(name, session, unpack(lines))
    expectMarks(name, session, isCut or nil, isUnlisted and not isCut or nil, nil)

    -- All five are counted once, and with them the lines that are there.
    expectPass(name .. ", the price", session, lookup({ [SWORD] = 400 }), true, 2000)
    for index, line in ipairs(lines) do
      lines[index] = line:gsub("%? %- (%d)", function(count) return count * 400 .. " - " .. count end)
    end
    expectLines(name .. ", the price", session, unpack(lines))
    expectEqual(name .. ", the next login", login(name, session).isUnlisted, isUnlisted and not isCut or nil)
  end
end

do -- Several items wait. One of them is an old one, and the same item has two links with one part for the tooltip.
  local other = CLOTH:gsub("Silk Cloth", "Seidenstoff") -- the player has changed the language of the game
  local session = ns.startSession(START, STARTED_AT)
  ns.addItem(session, CLOTH, 2, 1700000600)
  ns.addItem(session, other, 1, 1700000601)
  ns.addItem(session, SWORD, 1, 1700000602)
  expectMarks("two links with one part", login("two links with one part", session), nil, nil, nil)
  expectMarks("another item without a line", login("another item without a line", session, function(saved)
    saved.waiting.letter = 1
  end), nil, true, nil)
  expectMarks("one more of an item with two links", login("one more of an item with two links", session, function(saved)
    saved.waiting[other] = 2
  end), nil, true, nil)
end

-- Damaged fields. Each case: the field, its value, the lines that are left, and both marks. Without its line the sword
-- that waits counts as loot of an older version. Afterwards the session goes on and is saved as if nothing had
-- happened.
local manyLines, last1000 = {}, {}
for index = 1, 5000 do
  manyLines[index] = 1700000000 + index .. " 7"
  last1000[index - 4000] = manyLines[index]
end
for index, case in ipairs({
  { "lines", nil, {}, nil, true }, { "lines", 5, {}, nil, true }, { "lines", "1700000600 200", {}, nil, true },
  { "lines", true, {}, nil, true }, { "lines", {}, {}, nil, true },
  { "lines", { [1] = LINES[1], [3] = LINES[2], [7] = LINES[3] }, LINES },
  { "lines", { [2] = LINES[1], [0.5] = "1 2", [-3] = "1 1" }, { "1 1", "1 2", LINES[1] }, nil, true },
  { "lines", { 5, LINES[1], 1700000600, {}, "text", "", LINES[2], false, LINES[3] }, LINES },
  { "lines", { LINES[1], size = LINES[2] }, { LINES[1] }, nil, true },
  { "lines", { "1700000600 ? - 2 item:1", "1700000600 200 x" }, { "1700000600 x - 2 item:1" }, nil, true },
  { "lines", manyLines, last1000, true },
  { "lines", { "999999999999 200", LINES[1], LINES[2], "99999999999999 63 - 1 " .. CLOTH_PART, LINES[3] }, LINES },
  { "listed", nil, LINES, nil, true }, { "listed", "263", LINES, nil, true }, { "listed", {}, LINES, nil, true },
  { "listed", true, LINES, nil, true }, { "listed", -1, LINES, nil, true }, { "listed", 0 / 0, LINES, nil, true },
  { "isCut", 5, LINES }, { "isCut", "true", LINES }, { "isCut", {}, LINES }, { "isCut", false, LINES },
  { "isCut", true, LINES, true },
  { "isUnlisted", 5, LINES }, { "isUnlisted", "true", LINES }, { "isUnlisted", {}, LINES },
  { "isUnlisted", false, LINES }, { "isUnlisted", true, LINES, nil, true },
  { "secondMissed", 5, LINES }, { "secondMissed", "true", LINES }, { "secondMissed", {}, LINES },
  { "secondMissed", false, LINES }, { "secondMissed", true, LINES },
}) do
  local field, value, lines, isCut, isUnlisted = unpack(case, 1, 5)
  local name = ("damaged %s, case %d"):format(field, index)
  local session = login(name, newListed(), function(saved) saved[field] = copy(value) end)
  expectLines(name, session, unpack(lines))
  expectEqual(name .. ", cut", session.isCut, isCut)
  expectEqual(name .. ", not listed", session.isUnlisted, isUnlisted)
  expectEqual(name .. ", without a second price", session.secondMissed,
    (field == "listed" or field == "secondMissed" and value == true) or nil)

  ns.resumeSession(session, 10)
  ns.addCoins(session, 100, false, 1700000700)
  ns.countWaiting(session, lookup({ [SWORD] = 400 }))
  local entry = ns.toEntry(session, 10 + 1800, FINISHED_AT, "Anna", false)
  expectEqual(name .. ", saved", ("%s %s %s"):format(entry.copper, entry.seconds, tostring(entry.isIncomplete)),
    "1163 3600 false")
  ns.moveLines(entry, session)
  expectEqual(name .. ", the last line", entry.lines[#entry.lines], "1700000700 100")
end

-- "Damaged list and only loot that no vendor buys": without a line nothing tells of it. One that can be read is enough.
for index, case in ipairs({
  { nil }, { 5 }, { "text" }, { {} }, { { 5, "text", {}, "1700000600 y - 1 letter" } },
  { { 5, "1700000600 0 - 1 letter", {} }, true },
}) do
  local name = "a damaged list and only loot that no vendor buys, case " .. index
  local session = startInWestfall(0)
  ns.addItem(session, "letter", 1, 1700000600)
  ns.countWaiting(session, lookup({ letter = 0 }), getNoSecond)
  ns.closeSession(session, START + 20 * MINUTE)
  session = login(name, session, function(saved) saved.lines = copy(case[1]) end)
  if case[2] then
    expectEntry(name, session, 20 * MINUTE, 0, false)
  else
    expectNoEntry(name, session, 0, "nothing")
  end
end

-- "An older version left an item waiting": no vendor buys it, and this version counts it. It never gets a line, so only
-- the mark for loot without one tells of it, also after the next login.
for _, seconds in ipairs({ 59, 20 * MINUTE }) do
  local name = "left waiting by an older version, " .. seconds .. " seconds"
  local session = login(name, {
    activeSeconds = seconds, coins = 0, items = 0, waiting = { letter = 2 }, isIncomplete = false,
    startedAt = STARTED_AT, zone = "Westfall",
  })
  expectPass(name, session, lookup({ letter = 0 }), false, 0)
  expectEqual(name .. ", what waits", next(session.waiting), nil)
  for _, at in ipairs({ name, name .. ", the next login" }) do
    expectLines(at, session)
    if seconds < 60 then
      expectNoEntry(at, session, 0, "tooShort")
    else
      ns.moveLines(expectEntry(at, session, seconds, 0, false), session)
    end
    session = login(name, session)
  end
end

-- That mark never comes without loot, whatever is damaged. Each case: the fields that differ after the update
for index, fields in ipairs({
  {}, { listed = 0 }, { listed = 5 }, { listed = "text" }, { listed = 0 / 0 }, { lines = {} }, { lines = 5 },
  { lines = { 5, "text" } }, { isUnlisted = 5 }, { isUnlisted = "true" }, { isUnlisted = false }, { isUnlisted = {} },
  { secondMore = "text" }, { secondMore = -5 }, { secondMissed = true }, { isIncomplete = true },
}) do
  local name = "no loot before the update, case " .. index
  local session = { activeSeconds = 1800, coins = 0, items = 0, waiting = {}, isIncomplete = false }
  for field, value in pairs(fields) do session[field] = value end
  for _ = 1, 2 do
    session = login(name, session)
    ns.countWaiting(session, lookup({}), getNoSecond)
    expectNoEntry(name, session, 0, "nothing")
  end
end

-- Should reading the saved lines raise an error, a session with a damaged list goes on with an empty one.
do
  local readLine, saved = ns.readLine, newListed()
  saved.lines = { 5, LINES[3], {} }
  ns.readLine = function() error("broken by the test") end
  expectEqual("an error while reading the lines", pcall(ns.reopenLines, saved), false)
  ns.addCoins(saved, 100, false, 1700000700)
  expectPass("counting after an error while reading the lines", saved, lookup({ [SWORD] = 400 }), true, 863)
  expectEqual("coins after an error while reading the lines", saved.coins, 300)
  expectLines("after an error while reading the lines", saved, "1700000700 100")
  ns.readLine = readLine
end

-- The lines in the history

do
  local session = newListed()
  local entry = toEntry(session, 30 * MINUTE)
  local fields = standIns.listFields(entry)
  ns.moveLines(entry, session)
  expectEqual("lines of an entry", table.concat(entry.lines, "\n"), table.concat(LINES, "\n"))
  entry.lines = nil
  expectEqual("everything else of an entry with lines", standIns.listFields(entry), fields)

  session.isCut, session.isUnlisted = true, true
  ns.moveLines(entry, session)
  expectEqual("an entry of a cut session", entry.isCut, true)
  expectEqual("an entry of a session with loot from before", entry.isUnlisted, true)

  session = login("only loot from before the update", { activeSeconds = 1800, coins = 500, items = 0, waiting = {} })
  entry = toEntry(session, 0)
  ns.moveLines(entry, session)
  expectEqual("an entry without lines", entry.lines, nil)
  expectEqual("an entry without lines, not listed", entry.isUnlisted, true)
end

-- hasLines: false for a session from before the update
local function newEntry(startedAt, hasLines)
  local lines = hasLines and { startedAt .. " 200" } or nil
  return {
    startedAt = startedAt, copper = startedAt * 7, seconds = startedAt * 60, lines = lines,
    isCut = hasLines or nil, isUnlisted = hasLines or nil,
  }
end

-- Entries that were started at from, from - 1 and so on down to 1. isListed(startedAt): which have lines
local function newHistory(from, isListed)
  local history = {}
  for startedAt = from, 1, -1 do table.insert(history, newEntry(startedAt, isListed(startedAt))) end
  return history
end

-- Saves an entry as Reset does and checks that nothing but lines and marks has changed. Returns the starts of those
-- that have lines and of those that have lost them.
local function save(name, history, entry)
  local before = {}
  for place, saved in ipairs(history) do before[place] = saved end
  ns.addEntry(before, entry)
  ns.addEntry(history, entry)
  ns.limitLists(history, entry)
  expectHistory(name, history, before)

  local listed, dropped = {}, {}
  for _, saved in ipairs(history) do
    local at = name .. ", started at " .. saved.startedAt
    expectEqual(at .. ", copper", saved.copper, saved.startedAt * 7)
    expectEqual(at .. ", seconds", saved.seconds, saved.startedAt * 60)
    expectEqual(at .. ", cut", saved.isCut, saved.lines and true or nil)
    expectEqual(at .. ", not listed", saved.isUnlisted, saved.lines and true or nil)
    if saved.lines then table.insert(listed, saved.startedAt) end
    if saved.isDropped then table.insert(dropped, saved.startedAt) end
  end
  return table.concat(listed, " "), table.concat(dropped, " ")
end

local function expectSaved(name, history, entry, expectedListed, expectedDropped)
  local listed, dropped = save(name, history, entry)
  expectEqual(name .. ", with lines", listed, expectedListed)
  expectEqual(name .. ", without lines any more", dropped, expectedDropped)
end

local function hasAlways() return true end
local TO_2 = "20 19 18 17 16 15 14 13 12 11 10 9 8 7 6 5 4 3 2"

expectSaved("the 20th session", newHistory(19, hasAlways), newEntry(20, true), TO_2 .. " 1", "")
do
  local history = newHistory(20, hasAlways)
  expectSaved("the 21st session", history, newEntry(21, true), "21 " .. TO_2, "1")
  expectSaved("the 22nd session", history, newEntry(22, true), "22 21 " .. TO_2:gsub(" 2$", ""), "2 1")
  expectSaved("one without loot of its own", history, newEntry(23, false), "22 21 " .. TO_2:gsub(" 2$", ""), "2 1")
end
do -- "Started long ago"
  local history = newHistory(20, hasAlways)
  expectSaved("started long ago", history, newEntry(0, true), TO_2 .. " 0", "1")
end
do -- "One in between is deleted"
  local history = newHistory(25, function(startedAt) return startedAt > 5 end)
  ns.removeEntry(history, history[3])
  expectSaved("one in between is deleted", history, newEntry(26, true),
    "26 25 24 22 21 20 19 18 17 16 15 14 13 12 11 10 9 8 7 6", "")
end
do -- every third one is from before the update
  local history = newHistory(30, function(startedAt) return startedAt % 3 > 0 end)
  expectSaved("entries without lines in between", history, newEntry(31, true),
    "31 29 28 26 25 23 22 20 19 17 16 14 13 11 10 8 7 5 4 2", "1")
end
do -- a file changed by hand. ns.addEntry would stop at a number, so the newest is there already.
  local history = newHistory(21, hasAlways)
  local newest, last = history[1], history[21]
  table.insert(history, 3, 5)
  table.insert(history, 5, "text")
  table.insert(history, 7, false)
  ns.limitLists(history, newest)
  expectEqual("entries that are no table, how many are left", #history, 24)
  expectEqual("entries that are no table, one of them", history[5], "text")
  expectEqual("entries that are no table, the last list", last.lines, nil)
  expectEqual("entries that are no table, the list before", history[23].lines ~= nil, true)
end

-- The second value

-- TSM.lua right after a login, with a stand-in for the addon TradeSkillMaster, which runs and has prices.
-- answer(part): what it answers for the price of the item with this part of the link, nil for none
-- Returns the function that Tracker.lua gives to countWaiting while the switch is on, and the stand-in.
local function newTSM(answer)
  local globals, tsm = standIns.newTSMGlobals()
  globals.type, globals.ipairs = type, ipairs
  globals.C_Timer = { After = function() end } -- for the pages of the options, which are not here
  globals.Enum = standIns.strict("Enum", {
    AddOnEnableState = { None = 0 }, ItemQuality = { Poor = 0 }, ItemBind = { None = 0, OnEquip = 2, OnUse = 3 },
  })
  tsm.run()
  setmetatable(tsm.prices, { __index = function(_, name)
    local part = name:match("|H(.-)|h")
    return part and answer(part)
  end })
  local own = {}
  setfenv(assert(loadfile("TSM.lua")), standIns.strict("_G", globals))("Baggregate", own)
  return function(link, quality, bindType)
    if own.getTSMState() ~= "works" then return nil, true end
    return own.getSecondPrice(link, quality, bindType)
  end, tsm
end
local function getOff() return nil, true end -- the same while the switch is off

local function expectSecond(name, session, vendor, second, secondMissed)
  expectEqual(name .. ", by the vendor price", session.coins + session.items, vendor)
  expectEqual(name .. ", by the second price", ns.getSecondSum(session), second)
  expectEqual(name .. ", without a second price", session.secondMissed, secondMissed)
end

-- "What counts for the second value". Each case: the prices of the vendor and of TSM, the quality, how it binds, how
-- many, both sums, and both values in the line. Before that 10 silver in coins were looted.
for name, case in pairs({
  ["gray"] = { 7 * SILVER, 20 * SILVER, 0, 0, 1, 1700, 1700, "700 -" },
  ["binds when picked up"] = { 63 * SILVER, 90 * SILVER, 2, 1, 1, 7300, 7300, "6300 -" },
  ["binds when equipped"] = { 1 * GOLD, 24 * GOLD, 2, 2, 1, 11000, 241000, "10000 240000" },
  ["binds when used"] = { 1 * GOLD, 24 * GOLD, 2, 3, 1, 11000, 241000, "10000 240000" },
  ["a quest item"] = { 1 * SILVER, 24 * GOLD, 1, 4, 1, 1100, 1100, "100 -" },
  ["the game does not tell how it binds"] = { 1 * SILVER, 24 * GOLD, 1, nil, 1, 1100, 1100, "100 -" },
  ["the game does not tell the quality"] = { 1 * SILVER, 24 * GOLD, nil, 0, 1, 1100, 1100, "100 -" },
  ["no price at all"] = { 0, nil, 1, 0, 1, 1000, 1000, "0 -" },
  ["no vendor price, but a TSM price"] = { 0, 30 * SILVER, 1, 0, 2, 1000, 7000, "0 6000" },
  ["below the vendor price"] = { 8 * SILVER, 5 * SILVER, 1, 0, 3, 3400, 2500, "2400 1500" },
  ["as much as the vendor price"] = { 8 * SILVER, 8 * SILVER, 1, 0, 1, 1800, 1800, "800 800" },
}) do
  local vendor, market, quality, bindType, count = unpack(case, 1, 5)
  local session = ns.startSession(START, STARTED_AT)
  local getSecondPrice, tsm = newTSM(function() return market end)
  ns.addCoins(session, 10 * SILVER, false, 1700000600)
  expectSecond(name .. ", only coins", session, 1000, 1000, nil)
  ns.addItem(session, SWORD, count, 1700000601)
  expectSecond(name .. ", while it waits", session, 1000, 1000, nil)
  ns.countWaiting(session, function() return vendor, quality, bindType end, getSecondPrice)
  expectSecond(name, session, case[6], case[7], nil)
  expectLines(name, session, "1700000600 1000", ("1700000601 %s %d %s"):format(case[8], count, SWORD_PART))
  expectEqual(name .. ", errors", tsm.errors, 0)
end

do -- "Half an hour"
  local session = ns.startSession(START, STARTED_AT)
  ns.addCoins(session, 50 * SILVER, false, 1700000600)
  ns.addItem(session, CLOTH, 1, 1700000601)
  ns.countWaiting(session, function() return 1 * SILVER, 1, 0 end, newTSM(function() return 10 * SILVER end))
  expectSecond("half an hour", session, 51 * SILVER, 60 * SILVER, nil)
  expectEqual("half an hour, gold per hour", ns.getPerHour(session, START + 30 * MINUTE), 1 * GOLD + 2 * SILVER)
  expectEqual("half an hour, TSM per hour", ns.getRate(ns.getSecondSum(session), 30 * MINUTE), 1 * GOLD + 20 * SILVER)

  local entry = ns.toEntry(session, START + 30 * MINUTE, FINISHED_AT, "Anna", false, true)
  expectEqual("half an hour, saved", entry.copper .. " " .. entry.secondMore, "5100 900")
  expectEqual("half an hour, saved, by the second price", ns.getSecondSum(entry), 60 * SILVER)
end

do -- Three lines of one item, and "Switched on in the middle" and off again
  local session = ns.startSession(START, STARTED_AT)
  local function getPrice() return 1 * SILVER, 1, 0 end
  local getSecondPrice, tsm = newTSM(function() return 1 * GOLD end)
  ns.addItem(session, CLOTH, 100, 1700000600)
  ns.countWaiting(session, getPrice, getOff)
  expectSecond("off", session, 1 * GOLD, 1 * GOLD, true)
  ns.addItem(session, CLOTH, 1, 1700000601)
  ns.addItem(session, CLOTH, 2, 1700000602)
  ns.countWaiting(session, getPrice, getSecondPrice)
  expectSecond("switched on in the middle", session, 10300, 4 * GOLD, true)
  tsm.takeCounts()
  ns.addItem(session, CLOTH, 5, 1700000603)
  ns.countWaiting(session, getPrice) -- without the function they are off as well
  expectSecond("off again", session, 10800, 4 * GOLD + 5 * SILVER, true)
  expectEqual("off again, what is asked", tsm.takeCounts(), "")
  expectLines("on and off", session, "1700000600 10000 - 100 " .. CLOTH_PART, "1700000601 100 10000 1 " .. CLOTH_PART,
    "1700000602 200 20000 2 " .. CLOTH_PART, "1700000603 500 - 5 " .. CLOTH_PART)
end

do -- TSM is asked only once all vendor amounts are counted. So an error there costs none of them.
  for _, hasError in ipairs({ false, true }) do
    local session, questions = ns.startSession(START, STARTED_AT), 0
    ns.addItem(session, CLOTH, 2, 1700000600)
    ns.addItem(session, SWORD, 1, 1700000601)
    ns.addItem(session, "letter", 1, 1700000602)
    local function getSecondPrice()
      questions = questions + 1
      expectEqual("what is counted when TSM is asked", session.items .. " " .. session.listed, "526 526")
      expectEqual("what waits when TSM is asked", standIns.listFields(session.waiting), "letter 1")
      if hasError then error("broken by the test") end
    end
    local getPrice = lookup({ [CLOTH] = 63, [SWORD] = 400 })
    expectEqual("whether counting works", pcall(ns.countWaiting, session, getPrice, getSecondPrice), not hasError)
    expectEqual("how often TSM is asked", questions, hasError and 1 or 2)
    expectPass("counted once", session, getPrice, false, 526)
  end
end

-- "A price beyond all bounds": the sum by the second price may be 100,000,000 gold, but no copper more.
local MOST = 1000000000000
for name, case in pairs({ -- the coins before, the vendor price, that of TSM, how many, and both sums
  ["just below"] = { 0, 100, MOST - 1, 1, 100, MOST - 1 },
  ["exactly as much"] = { 0, 100, MOST, 1, 100, MOST },
  ["just above"] = { 0, 100, MOST + 1, 1, 100, 100 },
  ["just below with coins and two of it"] = { 1000, 100, (MOST - 1000) / 2, 2, 1200, MOST },
  ["just above with coins and two of it"] = { 1000, 100, (MOST - 1000) / 2 + 1, 2, 1200, 1200 },
  ["far above"] = { 1000, 100, 1e300, 20, 3000, 3000 },
  ["the largest number of all"] = { 1000, 100, 1.7976931348623157e308, 20, 3000, 3000 },
}) do
  local coins, vendor, market, count, vendorSum, secondSum = unpack(case)
  local session = ns.startSession(START, STARTED_AT)
  ns.addCoins(session, coins, false, 1700000600)
  ns.addItem(session, CLOTH, count, 1700000601)
  ns.countWaiting(session, function() return vendor, 1, 0 end, newTSM(function() return market end))
  expectSecond(name, session, vendorSum, secondSum, nil)
  local hasSecond = secondSum > vendorSum
  expectEqual(name .. ", more", session.secondMore, hasSecond and secondSum - vendorSum or nil)
  local line = ns.readLine(session.lines[2])
  expectEqual(name .. ", in the line", line.copper .. " " .. tostring(line.second),
    vendor * count .. " " .. (hasSecond and ("%.0f"):format(market * count) or "nil"))

  -- What is counted before stays, and a usual price counts afterwards.
  ns.addItem(session, SWORD, 1, 1700000602)
  local price = hasSecond and MOST or 500
  ns.countWaiting(session, function() return 0, 1, 0 end, newTSM(function() return price end))
  expectSecond(name .. ", the next one", session, vendorSum, hasSecond and secondSum or secondSum + 500, nil)
end

do -- "Usual loot at the limit": it lifts the sum above the limit, and nothing goes, also not with a reload in between
  local session = ns.startSession(START, STARTED_AT)
  ns.addItem(session, CLOTH, 10, 1700000600)
  ns.countWaiting(session, function() return 100, 1, 0 end, newTSM(function() return 9999999 * GOLD + 9999 end))
  expectSecond("ten of the odd price", session, 1000, MOST - 10, nil)

  local vendor, second = 1000, MOST - 10
  for index, copper in ipairs({ 9, 1, 1, 5 * SILVER, 1000 * GOLD }) do -- one below the limit, at it, and above it
    ns.addCoins(session, copper, false, 1700000600 + index)
    vendor, second = vendor + copper, second + copper
    expectSecond("usual loot at the limit, " .. index, session, vendor, second, nil)
    session = login("usual loot at the limit, reload " .. index, session)
    expectSecond("usual loot at the limit, after reload " .. index, session, vendor, second, nil)
  end

  -- Above the limit no price of TSM counts any more, however small, and the vendor price does.
  for index, market in ipairs({ 1, 50, 100, 1 * GOLD }) do
    ns.addItem(session, SWORD, 1, 1700000700 + index)
    ns.countWaiting(session, function() return 100, 1, 0 end, newTSM(function() return market end))
    vendor, second = vendor + 100, second + 100
    expectSecond("an item above the limit, " .. index, session, vendor, second, nil)
    expectEqual("the line of an item above the limit, " .. index, session.lines[#session.lines],
      1700000700 + index .. " 100 - 1 " .. SWORD_PART)
  end
  ns.resumeSession(session, 10)
  local entry = ns.toEntry(session, 10 + HOUR, FINISHED_AT, "Anna", false, true)
  expectEqual("an entry above the limit", ("%.0f"):format(ns.getSecondSum(entry)), ("%.0f"):format(second))
end

-- The other limit is twice as high. Only above it a saved sum is damaged, and up to it a rate per hour is exact.
for name, case in pairs({
  ["just below"] = { 2 * MOST - 1, true }, ["exactly as much"] = { 2 * MOST, true }, ["just above"] = { 2 * MOST + 1 },
}) do
  local sum, isRight = unpack(case)
  local at = "the limit of what is saved, " .. name
  local session = login(at, newListed(), function(saved) saved.secondMore = sum - 263 end)
  expectSecond(at, session, 263, isRight and sum or 263, not isRight or nil)
  expectEqual(at .. ", in an entry", ns.getSecondSum({ copper = 263, secondMore = sum - 263 }), isRight and sum or nil)
end
for copper = 2 * MOST - 1000, 2 * MOST do
  for _, seconds in ipairs({ 60, 61, 371, HOUR, 7 * HOUR + 1 }) do
    local exact = tonumber((0ULL + copper) * 3600ULL / (0ULL + seconds)) -- in whole numbers, rounded down
    if ns.getRate(copper, seconds) ~= exact - exact % SILVER then
      error(("%.0f in %d seconds: %.0f"):format(copper, seconds, ns.getRate(copper, seconds)))
    end
  end
end

-- An entry with and without the second value. Each case: secondMore and secondMissed of the session, whether the second
-- value is on, and both in the entry
for index, case in ipairs({
  { nil, nil, false, nil, nil }, { nil, true, false, nil, nil }, { nil, nil, true, 0, nil },
  { nil, true, true, 0, true }, { 400, nil, true, 400, nil }, { 400, true, true, 400, true },
  { 400, nil, false, 400, nil },
  { 400, true, false, 400, true }, { -30, nil, true, -30, nil }, { 0, nil, false, 0, nil },
}) do
  local more, missed, isOn, expectedMore, expectedMissed = unpack(case, 1, 5)
  local name = "an entry with the second value, case " .. index
  local session = startInWestfall(10 * SILVER)
  local before = standIns.listFields(toEntry(session, 30 * MINUTE)):gsub("table: [^,]+", "")
  session.items, session.secondMore, session.secondMissed = 0, more, missed
  local entry = ns.toEntry(session, START + 30 * MINUTE, FINISHED_AT, "Anna", false, isOn)
  expectEqual(name .. ", more", entry.secondMore, expectedMore)
  expectEqual(name .. ", missed", entry.secondMissed, expectedMissed)
  expectEqual(name .. ", sum", ns.getSecondSum(entry), expectedMore and 1000 + expectedMore)
  entry.secondMore, entry.secondMissed = nil, nil
  expectEqual(name .. ", everything else", (standIns.listFields(entry):gsub("table: [^,]+", "")), before)
  expectNoEntry(name .. ", too short", session, 59, "tooShort")
end
do -- What TSM says saves no session that would not be saved without it.
  local session = startInWestfall(0)
  session.secondMore = 5 * GOLD
  expectNoEntry("no loot by the vendor price", session, 20 * MINUTE, "nothing")
  local entry = { copper = 100, seconds = HOUR }
  local lucky = { copper = 50, seconds = HOUR, secondMore = 900 * GOLD }
  expectBest("not the best", { lucky, entry }, entry, 100)
end

-- "Damaged second value"
for index, damaged in ipairs({
  "text", "400", {}, true, false, 1.5, math.huge, -math.huge, 0 / 0, 1e300, 2 * MOST, -264, -MOST,
}) do
  local name = "a damaged second value, case " .. index
  local session = newListed()
  session.secondMore = 417
  session = login(name .. ", before", session)
  expectSecond(name .. ", before", session, 263, 680, nil)

  session = login(name, session, function(saved) saved.secondMore = copy(damaged) end)
  expectEqual(name .. ", more", session.secondMore, nil)
  expectSecond(name, session, 263, 263, true)
  expectLines(name, session, unpack(LINES))
  expectMarks(name, session, nil, nil, true)
  ns.countWaiting(session, function() return 400, 1, 0 end, newTSM(function() return 1 * GOLD end))
  expectSecond(name .. ", goes on", session, 1063, 263 + 2 * GOLD, true)

  local coins = ns.startSession(START, STARTED_AT)
  ns.addCoins(coins, 200, false, 1700000600)
  coins = login(name .. ", only coins", coins, function(saved) saved.secondMore = copy(damaged) end)
  expectSecond(name .. ", only coins", coins, 200, 200, nil)
  expectEqual(name .. ", in an entry", ns.getSecondSum({ copper = 263, secondMore = damaged }), nil)
end
expectEqual("an entry without a second value", ns.getSecondSum({ copper = 263 }), nil)
do -- the least that can be: everything is worth nothing
  local session = login("nothing left", newListed(), function(saved) saved.secondMore = -263 end)
  expectSecond("nothing left", session, 263, 0, nil)
end

do -- An older version in between leaves the second value alone. Its loot has its vendor price in it.
  local session = newListed()
  session.secondMore = 417
  session = login("an older version and the second value", session, function(saved)
    saved.coins, saved.items = saved.coins + 1000, saved.items + 25
  end)
  expectSecond("an older version and the second value", session, 1288, 1705, true)
end

-- A long random session. What is counted has to be what this test has sent, whatever is in the lines, and whatever
-- TradeSkillMaster answers.

local seed = 20261227
local function random(limit) -- from 1 to limit, and the same on every computer
  seed = seed * 16807 % 2147483647
  return seed % limit + 1
end

-- Everything that happens, worked out once and then played several times: 3,000 messages, and between them prices that
-- come late, pauses, logins, reloads and new levels, after which every item has another link.
local actions = {}
do
  local level, clock = 10, STARTED_AT
  local function act(kind, fields)
    fields = fields or {}
    fields.kind, fields.seconds = kind, random(80) / 4
    clock = clock + 5
    fields.time = clock
    table.insert(actions, fields)
  end
  for _ = 1, 3000 do
    if random(2) == 1 then
      act("coins", { copper = random(3) == 1 and random(50000) or random(500), isShare = random(4) == 1 })
    else
      local number = random(15)
      act("item", { item = number, part = ("item:%d::::::::%d:1491:::::::::"):format(number, level),
        count = random(3) == 1 and random(20) or 1, isKnown = random(4) > 1 })
    end
    if random(20) == 1 then act("prices") end
    if random(60) == 1 then act("pause") end
    if random(100) == 1 then act(random(2) == 1 and "login" or "reload") end
    if random(300) == 1 then level = level + 1 end
    if random(500) == 1 then clock = clock - 3600 end -- the clock of the game goes back
  end
  act("prices")
end

-- How many copper a vendor pays for the item with this number. Every fifth has no price.
local function getValue(number) return number % 5 == 0 and 0 or number * 37 end
-- Its quality and how it binds: 6 and 12 are gray, and 1, 5, 9 and 13 bind when they are picked up.
local function getKind(number) return number % 6, number % 4 end
local function getNumber(part) return tonumber(part:match("item:(%d+)")) end

-- What TradeSkillMaster does in a random session. answer(number): the price of the item with this number, nil for none.
-- getExpected(number): the price that has to count, the same if left out. isOff(reopened): whether the second value is
-- off since the login or reload with this number, never if left out. isBroken: whether every question fails
local function fail() error("an error of TradeSkillMaster") end
local function getMarket(number) if number ~= 7 then return number * number * 10 end end -- 1, 2 and 3 below the vendor
local ODD = {
  [2] = 0, [3] = -5, [4] = 22.5, [8] = math.huge, [10] = 0 / 0, [11] = "22", [14] = {}, [15] = 1e300,
}
local MARKETS = {
  ["a usual one"] = { answer = getMarket },
  -- One link at each level, so never five errors in one login. The stand-in below counts them.
  ["one that fails for one item"] = {
    answer = function(number) return number == 4 and fail or getMarket(number) end,
    getExpected = function(number) if number ~= 4 then return getMarket(number) end end,
  },
  ["one that always fails"] = { answer = getMarket, isBroken = true, isOff = function() return true end },
  ["one with odd answers"] = {
    answer = function(number) return ODD[number] or getMarket(number) end,
    getExpected = function(number) if not ODD[number] then return getMarket(number) end end,
  },
  ["one that comes and goes"] = { answer = getMarket, isOff = function(reopened) return reopened % 2 == 0 end },
}

-- damage(saved, count): changes the lines of the saved session at its login or reload with this number, may be left
-- out. Returns whether the second value is damaged too.
-- market: one of MARKETS, nil without TradeSkillMaster
local function play(name, damage, market)
  local now, seconds, reopened = START, 0, 0
  local coins, items, secondItems = 0, 0, 0 -- added up here from what is sent
  local owed, prices, sent = {}, {}, {}
  local hasSecond, hasMissed = false, false -- whether an item was counted with a second price, and one while it was off
  local session = ns.startSession(now, STARTED_AT, "Westfall")

  local isOn, getSecondPrice, tsm
  local function loadTSM()
    isOn = market ~= nil and not (market.isOff and market.isOff(reopened))
    if not market then return end
    getSecondPrice, tsm = newTSM(function(part) return market.answer(getNumber(part)) end)
    tsm.isBroken, tsm.isLoaded = market.isBroken, isOn or market.isBroken or false
  end
  loadTSM()

  -- What one of the item is worth by the second price, nil if its vendor price counts
  local function getSecond(number)
    local quality, bindType = getKind(number)
    if isOn and quality > 0 and bindType ~= 1 then return (market.getExpected or market.answer)(number) end
  end
  local function getPrice(link)
    if prices[link] then return prices[link], getKind(getNumber(link)) end
  end
  local function count()
    ns.countWaiting(session, getPrice, getSecondPrice)
    for link, waiting in pairs(owed) do
      if prices[link] then
        local number = getNumber(link)
        local second = getSecond(number)
        for _, item in ipairs(waiting) do
          local copper = getValue(number) * item.count
          items = items + copper
          secondItems = secondItems + (second and second * item.count or copper)
          sent[item.place] = ("%d %d %s %d %s"):format(item.time, copper, second and second * item.count or "-",
            item.count, item.part)
        end
        owed[link], hasSecond, hasMissed = nil, hasSecond or second ~= nil, hasMissed or not isOn
      end
    end
  end

  for index, action in ipairs(actions) do
    local at = ("%s, action %d, %s"):format(name, index, action.kind)
    now, seconds = now + action.seconds, seconds + action.seconds
    if action.kind == "coins" then
      ns.addCoins(session, action.copper, action.isShare, action.time)
      coins = coins + action.copper
      table.insert(sent, ("%d %d%s"):format(action.time, action.copper, action.isShare and " s" or ""))
    elseif action.kind == "item" then
      local link = "|cnIQ1:|H" .. action.part .. "|h[Item]|h|r"
      if action.isKnown then prices[link] = getValue(action.item) end
      owed[link] = owed[link] or {}
      table.insert(sent, "a line that waits")
      table.insert(owed[link], { place = #sent, count = action.count, time = action.time, part = action.part })
      ns.addItem(session, link, action.count, action.time)
      count()
    elseif action.kind == "prices" then
      for link in pairs(owed) do prices[link] = getValue(getNumber(link)) end
      count()
    elseif action.kind == "pause" then
      ns.pauseSession(session, now)
      now = now + 300
      ns.resumeSession(session, now)
    else
      ns.closeSession(session, now)
      session, reopened = copy(session), reopened + 1
      if damage and damage(session, reopened) then -- the second value goes on from the vendor price
        secondItems, hasSecond, hasMissed = items, false, true
      end
      if market and not market.isBroken then assert(tsm.errors < 5, at .. ": too many errors") end
      loadTSM()
      now = now % 1000 + 5
      ns.reopenSession(session, now, action.kind == "reload")
      ns.reopenLines(session)
      count()
      ns.resumeSession(session, now)
    end
    expectEqual(at .. ", coins", session.coins, coins)
    expectEqual(at .. ", items", session.items, items)
    expectEqual(at .. ", by the second price", ns.getSecondSum(session), coins + secondItems)
    expectEqual(at .. ", seconds", ns.getSeconds(session, now), seconds)
    assert(#session.lines <= 1000, at .. ": more than 1,000 lines")
  end

  expectEqual(name .. ", whether some had no second price", session.secondMissed or false, hasMissed)
  local entry = ns.toEntry(session, now, FINISHED_AT, "Anna", false, isOn)
  ns.moveLines(entry, session)
  expectEqual(name .. ", the entry by the second price", ns.getSecondSum(entry),
    (hasSecond or isOn) and coins + secondItems or nil)
  expectEqual(name .. ", whether the entry says that some had none", entry.secondMissed,
    (hasSecond or isOn) and hasMissed or nil)
  local perHour = math.floor((coins + items) * 3600 / seconds)
  expectEqual(name .. ", copper of the entry", entry.copper, coins + items)
  expectEqual(name .. ", seconds of the entry", entry.seconds, seconds)
  expectEqual(name .. ", gold per hour of the entry", ns.getRate(entry.copper, entry.seconds), perHour - perHour % 100)
  expectEqual(name .. ", whether the entry is incomplete", entry.isIncomplete, false)
  assert(reopened > 20 and perHour > GOLD, name .. ": the random session is too short")
  if damage then
    for _, line in ipairs(entry.lines) do
      assert(ns.readLine(line), name .. ": a line that cannot be read: " .. line)
    end
  else
    expectEqual(name .. ", how many were sent", #sent, 3000)
    expectEqual(name .. ", the lines", table.concat(entry.lines, "\n"), table.concat(sent, "\n", 2001))
    expectEqual(name .. ", cut", entry.isCut, true)
    expectEqual(name .. ", not listed", entry.isUnlisted, nil)
  end
end

play("a random session")
for name, market in pairs(MARKETS) do play("a random session with " .. name, nil, market) end

local DAMAGES = {
  function(saved) saved.lines = nil end,
  function(saved) saved.lines = 5 end,
  function(saved) saved.lines = "text" end,
  function(saved) saved.lines, saved.listed = nil, nil end, -- as v0.0.14-alpha leaves it
  function(saved) saved.lines[#saved.lines / 2 - #saved.lines / 2 % 1] = nil end,
  function(saved) for place = 1, #saved.lines, 3 do saved.lines[place] = place end end,
  function(saved) for place = 1, #saved.lines, 2 do saved.lines[place] = saved.lines[place]:gsub("%d", "x") end end,
  function(saved) for place = 1, #saved.lines do saved.lines[place] = "1 ? - 1 item:1" end end,
  function(saved) for _ = 1, 2000 do table.insert(saved.lines, "1700000600 999999") end end,
  function(saved) saved.listed, saved.isCut, saved.isUnlisted = "text", 5, {} end,
  function(saved) saved.secondMore, saved.secondMissed = "text", 5 return true end,
}
local function damageInTurn(saved, count) return DAMAGES[count % #DAMAGES + 1](saved) end
play("a random session with a damaged list", damageInTurn)
for name, market in pairs(MARKETS) do play("a damaged list and " .. name, damageInTurn, market) end
for index, damage in ipairs(DAMAGES) do play("a random session, always damage " .. index, damage) end

do -- how long 20,000 messages take, with a full list and with items that wait
  local session = ns.startSession(START, STARTED_AT)
  for _ = 1, 1000 do ns.addCoins(session, 1, false, 1700000600) end
  for _, link in ipairs({ "letter", "map", "key" }) do ns.addItem(session, link, 1, 1700000600) end
  local getPrice = lookup({ [CLOTH] = 63 })
  local began = os.clock()
  for _ = 1, 10000 do
    ns.addCoins(session, 1, false, 1700000600)
    ns.addItem(session, CLOTH, 2, 1700000600)
    ns.countWaiting(session, getPrice)
  end
  local seconds = os.clock() - began
  assert(seconds < 2, ("20,000 messages take %.2f seconds"):format(seconds))
  expectEqual("20,000 messages, coins", session.coins, 11000)
  expectEqual("20,000 messages, items", session.items, 1260000)
end

-- XP sessions

-- Starts an XP session. Every step takes the seconds since Start first, except settle without a time, and is followed
-- by the checks that hold at any moment.
local function startXP(name, ...)
  local session = ns.startXPSession(START, ...)
  local case, before = { session = session }, { 0, 0, 0, 0 }

  local function check()
    -- With an hour on the clock, the exact XP per hour is what Earnings.lua takes for Total.
    local _, total = ns.getXPPerHour({
      activeSeconds = HOUR, kills = session.kills, quests = session.quests, other = session.other,
    })
    local amounts = { session.kills, session.quests, session.other, total }
    expectEqual(name .. ", Kills + Quests + Other", amounts[1] + amounts[2] + amounts[3], total)
    for place, amount in ipairs(amounts) do
      assert(amount >= before[place], name .. ": an amount is lower than before")
    end
    before = amounts
  end

  function case.read(seconds, ...)
    ns.readXP(session, START + seconds, ...)
    check()
  end
  function case.name(seconds, row, amount)
    ns.nameXP(session, START + seconds, row, amount)
    check()
  end
  function case.settle(seconds)
    ns.settleXP(session, seconds and START + seconds)
    check()
  end
  function case.pause(seconds)
    ns.settleXP(session)
    ns.pauseSession(session, START + seconds)
    check()
  end
  function case.expect(step, kills, quests, other)
    expectEqual(("%s, %s, kills"):format(name, step), session.kills, kills)
    expectEqual(("%s, %s, quests"):format(name, step), session.quests, quests)
    expectEqual(("%s, %s, other"):format(name, step), session.other, other)
  end
  return case
end

-- Counting

do
  local case = startXP("compared with the game's own bar", 5, 201, 400)
  case.expect("at Start", 0, 0, 0)
  case.read(10, 5, 251, 400)
  case.read(20, 5, 251, 400)
  case.read(30, 5, 353, 400)
  case.settle(31)
  case.expect("two gains and two equal readings", 0, 0, 152)
end

do -- as recorded in the client, see "Context" in openspec/changes/track-xp/design.md
  local case = startXP("new level as recorded", 5, 353, 400)
  case.name(0, "kills", 50)
  case.read(0, 5, 353, 400)
  case.expect("all values still old", 0, 0, 0)
  case.read(0.33, 6, 3, 900)
  case.expect("all values new", 50, 0, 0)
  expectEqual("new level as recorded, counted in this level", case.session.inLevel, 3)
  expectEqual("new level as recorded, level", case.session.level, 6)
  case.read(0.33, 6, 3, 900)
  case.read(0.33, 6, 3, 900)
  case.expect("read again", 50, 0, 0)
end

for _, order in ipairs({
  { "level", "xp", "xpMax" }, { "level", "xpMax", "xp" }, { "xp", "level", "xpMax" },
  { "xp", "xpMax", "level" }, { "xpMax", "level", "xp" }, { "xpMax", "xp", "level" },
}) do
  local name = "new level, " .. table.concat(order, " before ")
  local case = startXP(name, 5, 353, 400)
  local old, new = { level = 5, xp = 353, xpMax = 400 }, { level = 6, xp = 3, xpMax = 900 }
  case.name(0, "kills", 50)
  for place, value in ipairs(order) do
    old[value] = new[value]
    case.read(place / 10, old.level, old.xp, old.xpMax)
    assert(case.session.kills == 0 or case.session.kills == 50, name .. ": only a part is counted")
    expectEqual(name .. ", XP without a name", case.session.unnamed, 0)
  end
  case.expect("all have arrived", 50, 0, 0)
  expectEqual(name .. ", counted in this level", case.session.inLevel, 3)
  case.read(10, 6, 13, 900)
  case.settle()
  case.expect("the next gain", 50, 0, 10)
end

do
  local case = startXP("several levels in one session", 5, 353, 400)
  case.read(10, 6, 3, 900) -- 50
  case.read(20, 6, 880, 900) -- 877
  case.read(30, 7, 30, 1400) -- 50
  case.read(40, 8, 10, 2000) -- 1380
  case.read(50, 8, 110, 2000) -- 100
  case.settle()
  case.expect("the end", 0, 0, 2457)
end

do
  local case = startXP("new XP that equals the old", 5, 353, 400)
  case.read(1, 6, 353, 900)
  case.settle()
  case.expect("cannot be told from XP that is on its way", 0, 0, 0)
  case.read(10, 6, 360, 900)
  case.settle()
  case.expect("counts with the next gain", 0, 0, 407)
end

do
  local case = startXP("XP 0", 5, 353, 400)
  case.read(1, 5, 0, 400)
  case.read(2, 5, 0, 0)
  case.read(3, 5, 360, 400)
  case.settle()
  case.expect("afterwards", 0, 0, 7)
  case.pause(4)
  case.read(5, 5, 0, 0)
  expectEqual("maximum 0 while paused", case.session.xpMax, 400)
end

do
  local case = startXP("XP during a pause", 5, 100, 1000)
  case.read(9, 5, 600, 1000)
  case.pause(10 * MINUTE)
  case.expect("at the pause", 0, 0, 500)
  case.read(11 * MINUTE, 6, 50, 2000)
  case.read(12 * MINUTE, 6, 90, 2000)
  ns.resumeSession(case.session, START + 20 * MINUTE)
  case.settle()
  case.expect("after Resume", 0, 0, 500)
  expectEqual("XP during a pause, seconds", ns.getSeconds(case.session, START + 20 * MINUTE), 10 * MINUTE)
  case.read(21 * MINUTE, 6, 100, 2000)
  case.settle()
  case.expect("the next gain", 0, 0, 510)
end

-- Kills, quests and other

do
  local case = startXP("a kill", 5, 201, 400)
  case.name(0, "kills", 50)
  case.read(0.42, 5, 251, 400)
  case.expect("at once", 50, 0, 0)
end

do
  local case = startXP("a kill with a rested bonus in two steps", 5, 201, 400)
  case.name(0, "kills", 98)
  case.read(0.25, 5, 250, 400)
  case.expect("the first step", 49, 0, 0)
  case.read(0.5, 5, 299, 400)
  case.settle()
  case.expect("the second step", 98, 0, 0)
end

do
  local case = startXP("the bar moves before the message", 5, 201, 400)
  case.read(0, 5, 251, 400)
  case.settle(0.25)
  case.expect("before the message", 0, 0, 0)
  case.name(0.5, "kills", 50)
  case.settle()
  case.expect("with the message", 50, 0, 0)
end

do
  local case = startXP("the message comes between the steps of a bonus", 5, 201, 400)
  case.read(0, 5, 250, 400)
  case.name(0.25, "kills", 98)
  case.expect("with the message", 49, 0, 0)
  case.read(0.5, 5, 299, 400)
  case.settle()
  case.expect("the second step", 98, 0, 0)
end

do
  local case = startXP("a kill and a quest at once", 5, 100, 400)
  case.name(0, "kills", 50)
  case.name(0.25, "quests", 170)
  case.read(0.5, 5, 320, 400)
  case.settle()
  case.expect("one step", 50, 170, 0)
end

do
  local case = startXP("a discovery", 5, 201, 400)
  case.read(0, 5, 261, 400)
  case.settle(0.75)
  case.expect("may still be named", 0, 0, 0)
  case.settle(1)
  case.expect("after a second", 0, 0, 60)
end

do
  local case = startXP("a quest reported too late", 5, 100, 400)
  case.read(0, 5, 270, 400)
  case.settle(1)
  case.name(MINUTE, "quests", 170)
  case.expect("reported", 0, 0, 170)
  case.read(MINUTE + 5, 5, 330, 400)
  case.settle()
  case.expect("a discovery five seconds later", 0, 0, 230)
end

do
  local case = startXP("a message without XP", 5, 201, 400)
  case.name(0, "kills", 50)
  case.read(10, 5, 261, 400)
  case.settle(11)
  case.expect("a discovery ten seconds later", 0, 0, 60)
end

do
  local case = startXP("XP just before its message is dropped", 5, 201, 400)
  case.name(0, "kills", 50)
  case.read(4.9, 5, 251, 400)
  case.expect("still in its row", 50, 0, 0)
end

do
  local case = startXP("a message without XP, then a quest", 5, 100, 400)
  case.name(0, "kills", 50)
  case.name(2, "quests", 170)
  case.read(2.25, 5, 270, 400)
  case.expect("the last named first", 0, 170, 0)
end

do
  local case = startXP("a message long after XP that is still waiting", 5, 201, 400)
  case.read(0, 5, 261, 400)
  case.name(MINUTE, "kills", 50)
  case.expect("takes nothing from it", 0, 0, 60)
end

do
  local case = startXP("unnamed gains every 0.4 seconds", 5, 100, 400)
  case.read(0, 5, 110, 400)
  case.read(0.4, 5, 120, 400)
  case.read(0.8, 5, 130, 400)
  case.expect("before a second is over", 0, 0, 0)
  case.read(1.2, 5, 140, 400)
  case.expect("the first ones after a second", 0, 0, 30)
  case.settle(2)
  case.expect("the next one waits for its own second", 0, 0, 30)
  case.settle(2.25)
  case.expect("the next one after its second", 0, 0, 40)
end

do
  local case = startXP("settling without a time", 5, 201, 400)
  case.read(0, 5, 261, 400)
  case.settle()
  case.expect("XP that waits", 0, 0, 60)
  case.name(0, "kills", 50)
  case.settle()
  case.read(0.25, 5, 311, 400)
  case.settle()
  case.expect("the message is forgotten", 0, 0, 110)
end

-- What was counted in the present level

do
  local case = startXP("counted in this level", 5, 200, 1000)
  expectEqual("counted in this level, at Start", case.session.inLevel, 0)
  case.read(10, 5, 500, 1000)
  expectEqual("counted in this level, part of this session", case.session.inLevel, 300)
  case.pause(20)
  case.read(30, 5, 600, 1000)
  expectEqual("counted in this level, earned while paused", case.session.inLevel, 300)
  expectEqual("counted in this level, the reading while paused", case.session.xp, 600)
  ns.resumeSession(case.session, START + 40)
  case.read(50, 6, 80, 2000)
  expectEqual("counted in this level, new level", case.session.inLevel, 80)
  case.pause(60)
  case.read(70, 7, 90, 3000)
  expectEqual("counted in this level, new level while paused", case.session.inLevel, 0)
end

-- The highest level

for _, reading in ipairs({ { 0, 0 }, { 200, 5000 } }) do
  local xp, xpMax = unpack(reading)
  local case = startXP("highest level reached, maximum " .. xpMax, 59, 700, 1000)
  case.name(MINUTE, "quests", 500)
  case.read(MINUTE, 60, xp, xpMax, true)
  case.expect("the quest", 0, 300, 0)
  expectEqual("highest level reached, the clock", case.session.runningSince, nil)
  expectEqual("highest level reached, level", case.session.level, 60)
  case.read(2 * MINUTE, 60, xp, xpMax, true)
  case.expect("read again", 0, 300, 0)
  expectEqual("highest level reached, seconds", ns.getSeconds(case.session, START + 2 * MINUTE), MINUTE)
end

do
  local case = startXP("highest level reached without a message", 59, 700, 1000)
  case.read(MINUTE, 60, 0, 0, true)
  case.expect("does not wait", 0, 0, 300)
end

do
  local case = startXP("running at the highest level", 60, 700, 1000)
  case.read(MINUTE, 60, 800, 1000, true)
  case.expect("counts nothing", 0, 0, 0)
  expectEqual("running at the highest level, the clock", case.session.runningSince, nil)
end

do
  local case = startXP("highest level reached while paused", 59, 700, 1000)
  case.pause(10)
  case.read(20, 60, 0, 0, true)
  case.expect("counts nothing", 0, 0, 0)
  expectEqual("highest level reached while paused, level", case.session.level, 59)
end

-- XP per hour and the time to the next level

local function expectXPPerHour(name, seconds, xp, rounded, exact)
  local session = ns.startXPSession(START, 5, 0, 1000)
  session.kills = xp
  local actualRounded, actualExact = ns.getXPPerHour(session, START + seconds)
  expectEqual(name .. ", rounded", actualRounded, rounded)
  expectEqual(name .. ", exact", actualExact, exact)
end

expectXPPerHour("half an hour", 30 * MINUTE, 4920, 9840, 9840)
expectXPPerHour("rounded down", 30 * MINUTE, 6981, 13900, 13962)
expectXPPerHour("small number", 30 * MINUTE, 493.5, 987, 987)
expectXPPerHour("no XP per hour at 59.9 seconds", 59.9, 100, nil, nil)
expectXPPerHour("XP per hour at 60 seconds", 60, 100, 6000, 6000)
expectXPPerHour("nothing earned", 5 * MINUTE, 0, 0, 0)
expectXPPerHour("a million per hour", 30 * MINUTE, 500000, 1000000, 1000000)

local function expectMinutes(name, seconds, earned, missing, minutes)
  local session = ns.startXPSession(START, 5, 1000, 1000 + missing)
  session.kills = earned
  local _, perHour = ns.getXPPerHour(session, START + seconds)
  expectEqual(name, ns.getMinutesToLevel(session, perHour), minutes)
end

expectMinutes("less than an hour to the next level", HOUR, 6000, 4000, 40)
expectMinutes("more than an hour to the next level", HOUR, 6000, 6500, 65)
expectMinutes("almost there", HOUR, 6000, 99, 0)
expectMinutes("very slow", HOUR, 4, 4000, 1000 * 60)
expectMinutes("the first minute", 59.9, 100, 4000, nil)
expectMinutes("no XP yet", HOUR, 0, 4000, nil)
expectMinutes("XP per hour shown as 0", 2 * HOUR, 1, 4000, nil)

-- The history of XP sessions


-- amounts: Kills, Quests and Other, 0 if left out.
local function startInDuskwood(level, amounts)
  local session = ns.startXPSession(START, level, 100, 1000, STARTED_AT, "Duskwood")
  session.kills, session.quests, session.other = amounts[1] or 0, amounts[2] or 0, amounts[3] or 0
  return session
end

-- The reason is asked for afterwards, because XP that waits for its name counts only once Reset has settled it.
local function toXPEntry(session, seconds)
  local function check(...)
    expectReason(ns.whyXPNotSaved, session, seconds, select(2, ...))
    return ...
  end
  return check(ns.toXPEntry(session, START + seconds, FINISHED_AT, "Anna"))
end

do -- "Saving a running session"
  local entry = toXPEntry(startInDuskwood(22, { 4000, 2000 }), 30 * MINUTE)
  expectEqual("saving a running XP session", (standIns.listFields(entry):gsub("table: .*", "{}")),
    "character Anna, kills 4000, level 22, other 0, quests 2000, seconds 1800, startLevel 22, startedAt 1700000000,"
      .. " zone Duskwood, zones {}")
  expectEqual("saving a running XP session, zones", standIns.listZones(entry.zones), "Duskwood 1800")
  local _, perHour = ns.getBestXP({ entry }, 22)
  expectEqual("saving a running XP session, XP per hour", perHour, 12000)
  expectEqual("a saved XP session has no reason", select("#", toXPEntry(startInDuskwood(22, { 300 }), 60)), 1)
end

do -- "Paused time is left out"
  local session = startInDuskwood(22, { 4000 })
  ns.pauseSession(session, START + 30 * MINUTE + 0.5)
  expectEqual("paused time is left out of the XP entry, fractions are kept",
    toXPEntry(session, 30 * MINUTE + 2 * HOUR).seconds, 30 * MINUTE + 0.5)
end

do -- "XP without a name yet", with and without other XP
  for _, kills in ipairs({ 4000, 0 }) do
    local session = startInDuskwood(22, { kills, 0, 5 })
    ns.readXP(session, START + 30 * MINUTE, 22, 160, 1000)
    expectEqual("XP without a name yet waits", session.other, 5)
    local entry = toXPEntry(session, 30 * MINUTE)
    expectEqual("XP without a name yet, kills " .. kills, entry.kills .. " " .. entry.other, kills .. " 65")
    local _, perHour = ns.getBestXP({ entry }, 22)
    expectEqual("XP without a name yet, XP per hour, kills " .. kills, perHour, kills == 0 and 130 or 8130)
  end
end

do -- the only XP of the session
  local session = startInDuskwood(22, {})
  ns.readXP(session, START + 20 * MINUTE, 22, 160, 1000)
  expectEqual("only XP without a name yet", toXPEntry(session, 20 * MINUTE).other, 60)
end

do -- as v0.0.7-alpha has saved it
  local session = startInDuskwood(22, { 4000 })
  session.startedAt, session.zone, session.startLevel = nil, nil, nil
  session.zones, session.inZone, session.zonedSeconds = nil, nil, nil
  expectEqual("an XP session from before the history", standIns.listFields(toXPEntry(session, 30 * MINUTE)),
    "character Anna, kills 4000, level 22, other 0, quests 0, seconds 1800, startedAt 1700090000")
end

-- "XP sessions that are not saved"
for name, case in pairs({
  ["too short"] = { 59, { 300 }, "tooShort" },
  ["almost a minute"] = { 59.9, { 300 }, "tooShort" },
  ["just long enough"] = { 60, { 300 } },
  ["no XP"] = { 20 * MINUTE, {}, "nothing" },
  ["less than 1 XP per hour"] = { 2.5 * HOUR, { 0, 2 }, "tooLittle" },
  ["1 XP per hour"] = { 2 * HOUR, { 0, 0, 2 } },
  ["too short and nothing counted"] = { 10, {}, "tooShort" },
}) do
  local entry, reason = toXPEntry(startInDuskwood(22, case[2]), case[1])
  expectEqual("XP session, " .. name .. ", saved", entry ~= nil, case[3] == nil)
  expectEqual("XP session, " .. name .. ", reason", reason, case[3])
end

-- Which ones are compared

for level, lowest in pairs({ [1] = 1, [2] = 1, [3] = 1, [4] = 2, [23] = 21, [60] = 58 }) do
  expectEqual("the lowest level compared at " .. level, ns.getLowestNear(level), lowest)
end

-- { present level, last level, seconds, near, long enough }
for name, case in pairs({
  ["near enough, the same level"] = { 23, 23, HOUR, true, true },
  ["near enough, 2 below"] = { 23, 21, HOUR, true, true },
  ["3 below"] = { 23, 20, HOUR, false, true },
  ["above the present level"] = { 23, 25, HOUR, false, true },
  ["1 above the present level"] = { 23, 24, HOUR, false, true },
  ["almost ten minutes"] = { 23, 23, 599.9, true, false },
  ["ten minutes"] = { 23, 23, 600, true, true },
  ["short and far away"] = { 23, 52, 5 * MINUTE, false, false },
  ["level 1"] = { 1, 1, HOUR, true, true },
  ["level 1 at level 3"] = { 3, 1, HOUR, true, true },
  ["level 1 at level 4"] = { 4, 1, HOUR, false, true },
}) do
  local isNear, isLong = ns.compareXP({ level = case[2], seconds = case[3] }, case[1])
  expectEqual(name .. ", near", isNear, case[4])
  expectEqual(name .. ", long enough", isLong, case[5])
end

do -- "Several levels in one session"
  local session = startInDuskwood(18, {})
  for level = 19, 22 do
    ns.readXP(session, START + level * MINUTE, level, 10 * level, 1000 * level)
  end
  local entry = toXPEntry(session, HOUR)
  expectEqual("several levels in one session", entry.startLevel .. " " .. entry.level, "18 22")
  expectEqual("several levels in one session, best at level 23", ns.getBestXP({ entry }, 23), entry)
end

do -- "Levels gained in a pause"
  local session = startInDuskwood(20, { 4000 })
  ns.pauseSession(session, START + HOUR)
  ns.readXP(session, START + 2 * HOUR, 21, 300, 2000)
  ns.readXP(session, START + 3 * HOUR, 23, 400, 4000)
  expectEqual("levels gained in a pause, the reading", session.xp .. " " .. session.xpMax, "400 4000")
  local entry = toXPEntry(session, 4 * HOUR)
  expectEqual("levels gained in a pause", entry.startLevel .. " " .. entry.level, "20 20")
  expectEqual("levels gained in a pause, best at level 23", ns.getBestXP({ entry }, 23), nil)
  expectEqual("levels gained in a pause, best at level 22", ns.getBestXP({ entry }, 22), entry)
end

-- The best one

local function expectBestXP(name, history, level, entry, perHour)
  local best, bestRate = ns.getBestXP(history, level)
  expectEqual(name .. ", entry", best, entry)
  expectEqual(name .. ", XP per hour", bestRate, perHour)
end

do
  local function createEntry(level, seconds, kills, quests, other)
    return { level = level, seconds = seconds, kills = kills, quests = quests or 0, other = other or 0 }
  end
  local steady, slow = createEntry(22, HOUR, 9000, 3000, 2000), createEntry(23, HOUR, 7000)
  local lucky = createEntry(23, 2 * MINUTE + 10, 0, 3900)
  local high = createEntry(52, HOUR, 33600)
  expectBestXP("short and lucky", { lucky, slow, high, steady }, 23, steady, 14000)
  expectBestXP("the same list at level 52", { lucky, slow, high, steady }, 52, high, 33600)
  expectBestXP("none is compared", { lucky, slow, high, steady }, 40, nil, nil)
  expectBestXP("the best XP session of an empty list", {}, 23, nil, nil)
  -- Equal as shown, although the second one made a little more.
  local newer, older = createEntry(23, HOUR, 14010), createEntry(22, HOUR, 14020)
  expectBestXP("equal XP sessions", { slow, newer, older }, 23, newer, 14000)
end

-- The time in each zone

local CAVERNS, BARRENS = { "Wailing Caverns", "party" }, { "The Barrens" } -- as Zones.lua returns them
local ORGRIMMAR, NOWHERE = { "Orgrimmar" }, {}

-- Both kinds of sessions. start(zone) presses Start at START, save(session, seconds) presses Reset.
local KINDS = {
  gold = {
    start = function(zone)
      local session = ns.startSession(START, STARTED_AT, unpack(zone))
      session.coins = 50 * GOLD
      return session
    end,
    save = toEntry,
  },
  XP = {
    start = function(zone)
      local session = ns.startXPSession(START, 22, 100, 1000, STARTED_AT, unpack(zone))
      session.kills = 50000
      return session
    end,
    save = toXPEntry,
  },
}

local function enter(session, seconds, zone) ns.enterZone(session, START + seconds, unpack(zone)) end

-- Starts a session and stays in one zone after the other. stays: { zone, seconds } in their order.
-- Also returns the seconds from Start to the end of the last one.
local function stay(kind, stays)
  local session, seconds = nil, 0
  for _, visit in ipairs(stays) do
    if session then enter(session, seconds, visit[1]) else session = kind.start(visit[1]) end
    seconds = seconds + visit[2]
  end
  return session, seconds
end

-- What the game writes to the disk and reads again: another table with the same values, and numbers of 14 digits.
local function saveAndLoad(value)
  if type(value) == "number" then return tonumber(("%.14g"):format(value)) end
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = saveAndLoad(member) end
  return result
end

local function expectZones(name, entry, zone, zones)
  expectEqual(name .. ", name", entry.zone, zone)
  expectEqual(name .. ", zones", standIns.listZones(entry.zones), zones)
end

for kindName, kind in pairs(KINDS) do
  -- Where the time goes, which zone names the session, and which ones are listed: { stays, name, zones }
  for name, case in pairs({
    ["on the way to a dungeon"] = { { { BARRENS, 8 * MINUTE }, { CAVERNS, 52 * MINUTE } },
      "Wailing Caverns", "Wailing Caverns party 3120, The Barrens 480" },
    ["in and out again"] = { { { CAVERNS, 20 * MINUTE }, { BARRENS, 5 * MINUTE }, { CAVERNS, 25 * MINUTE } },
      "Wailing Caverns", "Wailing Caverns party 2700, The Barrens 300" },
    ["death in a dungeon"] = { { { CAVERNS, 10 * MINUTE }, { BARRENS, 3 * MINUTE }, { CAVERNS, MINUTE } },
      "Wailing Caverns", "Wailing Caverns party 660, The Barrens 180" },
    ["a zone and a dungeon of the same name"] = {
      { { { "Blackrock Depths" }, 10 * MINUTE }, { { "Blackrock Depths", "party" }, 40 * MINUTE } },
      "Blackrock Depths", "Blackrock Depths party 2400, Blackrock Depths 600" },
    ["the same zone entered again"] = { { { BARRENS, 5 * MINUTE }, { BARRENS, 5 * MINUTE } },
      "The Barrens", "The Barrens 600" },
    ["start at the entrance"] = {
      { { BARRENS, 8 * MINUTE }, { CAVERNS, 52 * MINUTE }, { NOWHERE, 15 }, { ORGRIMMAR, 5 } },
      "Wailing Caverns", "Wailing Caverns party 3120, The Barrens 480" },
    ["mostly questing"] = { { { CAVERNS, 30 * MINUTE }, { BARRENS, 40 * MINUTE } },
      "The Barrens", "The Barrens 2400, Wailing Caverns party 1800" },
    ["equally long"] = { { { BARRENS, 20 * MINUTE }, { CAVERNS, 20 * MINUTE } },
      "The Barrens", "The Barrens 1200, Wailing Caverns party 1200" },
    ["equally long, the dungeon first"] = {
      { { CAVERNS, 10 * MINUTE }, { BARRENS, 20 * MINUTE }, { CAVERNS, 10 * MINUTE } },
      "Wailing Caverns", "Wailing Caverns party 1200, The Barrens 1200" },
    ["many short stops, none for a minute"] = {
      { { BARRENS, 20 }, { CAVERNS, 28 }, { ORGRIMMAR, 22 } }, "Wailing Caverns", "Wailing Caverns party 28" },
    ["no name at all"] = { { { NOWHERE, 5 * MINUTE }, { NOWHERE, 5 * MINUTE } }, nil, "none" },
    ["everything is hidden at first"] = { { { NOWHERE, 10 * MINUTE }, { { "Ashenvale" }, 30 * MINUTE } },
      "Ashenvale", "Ashenvale 1800" },
    ["most of the time without a name"] = { { { BARRENS, 2 * MINUTE }, { NOWHERE, HOUR } },
      "The Barrens", "The Barrens 120" },
    ["59.9 seconds"] = { { { CAVERNS, 10 * MINUTE }, { BARRENS, 59.9 } },
      "Wailing Caverns", "Wailing Caverns party 600" },
    ["60 seconds"] = { { { CAVERNS, 10 * MINUTE }, { BARRENS, 60 } },
      "Wailing Caverns", "Wailing Caverns party 600, The Barrens 60" },
    ["four zones above a minute"] = {
      { { ORGRIMMAR, 2 * MINUTE }, { BARRENS, 9 * MINUTE }, { CAVERNS, 5 * MINUTE }, { { "Ashenvale" }, 7 * MINUTE } },
      "The Barrens", "The Barrens 540, Ashenvale 420, Wailing Caverns party 300" },
    ["equal times in second place"] = {
      { { { "Ashenvale" }, 2 * MINUTE }, { ORGRIMMAR, 2 * MINUTE }, { CAVERNS, 9 * MINUTE }, { BARRENS, 2 * MINUTE } },
      "Wailing Caverns", "Wailing Caverns party 540, Ashenvale 120, Orgrimmar 120" },
    ["raid and battleground"] = {
      { { { "Hyjal Summit", "raid" }, 20 * MINUTE }, { { "Warsong Gulch", "pvp" }, 25 * MINUTE } },
      "Warsong Gulch", "Warsong Gulch pvp 1500, Hyjal Summit raid 1200" },
  }) do
    name = name .. ", " .. kindName
    local session, seconds = stay(kind, case[1])
    local entry = kind.save(session, seconds)
    expectZones(name, entry, case[2], case[3])
    -- Rounded, because the clock cannot hold 59.9 exactly.
    expectEqual(name .. ", length", ("%.10g"):format(entry.seconds), ("%.10g"):format(seconds))

    -- The entry stays as it is, whatever becomes of the session.
    enter(session, seconds + HOUR, CAVERNS)
    ns.pauseSession(session, START + seconds + 2 * HOUR)
    expectZones(name .. ", an hour later", entry, case[2], case[3])
  end

  do -- exactly the fields of today and zones
    local fields = kindName == "gold" and "character Anna, copper 500000, isIncomplete false, seconds 600,"
        .. " startedAt 1700000000"
      or "character Anna, kills 50000, level 22, other 0, quests 0, seconds 600, startLevel 22, startedAt 1700000000"
    local function listFields(...)
      return (standIns.listFields(kind.save(stay(kind, ...))):gsub("table: .*", "{}"))
    end
    expectEqual("fields of an entry, " .. kindName, listFields({ { BARRENS, 600 } }),
      fields .. ", zone The Barrens, zones {}")
    expectEqual("fields of an entry without a name, " .. kindName, listFields({ { NOWHERE, 600 } }), fields)

    local zones = kind.save(stay(kind, { { BARRENS, 90 }, { CAVERNS, 120 } })).zones
    expectEqual("fields of a dungeon, " .. kindName, standIns.listFields(zones[1]),
      "kind party, name Wailing Caverns, seconds 120")
    expectEqual("fields of an open zone, " .. kindName, standIns.listFields(zones[2]), "name The Barrens, seconds 90")
  end

  do -- "Paused on the way", and the same when the tracker is switched off
    local session = kind.start(CAVERNS)
    ns.pauseSession(session, START + 10 * MINUTE)
    ns.resumeSession(session, START + 16 * MINUTE)
    enter(session, 16 * MINUTE, ORGRIMMAR)
    local entry = kind.save(session, 18 * MINUTE)
    expectZones("paused on the way, " .. kindName, entry, "Wailing Caverns", "Wailing Caverns party 600, Orgrimmar 120")
    expectEqual("paused on the way, length, " .. kindName, entry.seconds, 12 * MINUTE)
  end

  do -- "Reload inside", also where the game does not report that the character leaves the world
    for _, isReported in ipairs({ true, false }) do
      local name = ("reload inside, %s, %s"):format(isReported and "reported" or "not reported", kindName)
      local session = kind.start(CAVERNS)
      if isReported then enter(session, 10 * MINUTE, NOWHERE) end
      ns.closeSession(session, START + 10 * MINUTE)
      session = saveAndLoad(session)
      ns.reopenSession(session, START + 11 * MINUTE, true)
      enter(session, 11 * MINUTE, CAVERNS)
      local entry = kind.save(session, 16 * MINUTE)
      expectZones(name, entry, "Wailing Caverns", "Wailing Caverns party 900")
      expectEqual(name .. ", length", entry.seconds, 15 * MINUTE)
    end
  end

  do -- "Logout inside". The clock of the next login starts at a small number.
    local session = kind.start(CAVERNS)
    ns.closeSession(session, START + 10 * MINUTE)
    session = saveAndLoad(session)
    ns.reopenSession(session, 5, false)
    ns.resumeSession(session, 100)
    ns.enterZone(session, 100, unpack(ORGRIMMAR))
    ns.pauseSession(session, 100 + 2 * MINUTE)
    expectZones("logout inside, " .. kindName, kind.save(session, 0), "Wailing Caverns",
      "Wailing Caverns party 600, Orgrimmar 120")
  end

  -- When the list goes: { what happened to the saved session, name, zones }. Start was in The Barrens.
  for name, case in pairs({
    ["an earlier version without counting"] = { function() end, "Wailing Caverns",
      "Wailing Caverns party 1200, The Barrens 600" },
    ["an earlier version has counted"] = { function(saved) saved.activeSeconds = saved.activeSeconds + 1200 end,
      "The Barrens", "none" },
    ["an earlier version has counted a moment"] = {
      function(saved) saved.activeSeconds = saved.activeSeconds + 0.125 end, "The Barrens", "none" },
    ["started with an earlier version"] = {
      function(saved) saved.zones, saved.inZone, saved.zonedSeconds = nil, nil, nil end, "The Barrens", "none" },
    ["without a list"] = { function(saved) saved.zones = nil end, "The Barrens", "none" },
    ["a damaged list"] = { function(saved) saved.zones = "text" end, "The Barrens", "none" },
  }) do
    for _, isReload in ipairs({ false, true }) do
      local at = ("%s, after a %s, %s"):format(name, isReload and "reload" or "login", kindName)
      local session = stay(kind, { { BARRENS, 10 * MINUTE }, { CAVERNS, 20 * MINUTE } })
      ns.closeSession(session, START + 30 * MINUTE)
      session = saveAndLoad(session)
      case[1](session)
      local seconds = session.activeSeconds
      ns.reopenSession(session, START + HOUR, isReload)
      expectZones(at, kind.save(saveAndLoad(session), HOUR), case[2], case[3])
      expectEqual(at .. ", length", ns.getSeconds(session, START + HOUR), seconds)

      -- Without a list it goes on as an old one, and nothing is left that a list could grow from.
      ns.resumeSession(session, START + HOUR)
      enter(session, HOUR, CAVERNS)
      if case[3] == "none" then
        expectEqual(at .. ", number of the zone", session.inZone, nil)
        expectEqual(at .. ", time of the zones", session.zonedSeconds, nil)
      end
      local entry = kind.save(session, 2 * HOUR)
      expectZones(at .. ", an hour later", entry, case[2],
        case[3] == "none" and "none" or "Wailing Caverns party 4800, The Barrens 600")
      expectEqual(at .. ", length an hour later", entry.seconds, seconds + HOUR)
    end
  end

  -- Many pauses, logouts, reloads and changes of zone with fractions. Each zone is counted a second time here.
  math.randomseed(1)
  for round = 1, 200 do
    local name = ("round %d, %s"):format(round, kindName)
    local places = { BARRENS, CAVERNS, ORGRIMMAR, NOWHERE, { "Wailing Caverns" } }
    local expected, total, now, present = {}, 0, START + math.random(), BARRENS
    local session = kind.start(BARRENS)
    ns.pauseSession(session, START)
    ns.resumeSession(session, now)
    for _ = 1, 60 do
      local passed, act = 1000 * math.random() ^ 4, math.random(5)
      now = now + passed
      if session.runningSince then
        expected[present], total = (expected[present] or 0) + passed, total + passed
      end
      if act == 1 then
        ns.pauseSession(session, now)
      elseif act == 2 then
        ns.closeSession(session, now)
        local hadDungeon = session.dungeon ~= nil
        session, now = saveAndLoad(session), math.random(2) == 1 and now + 5 or math.random()
        ns.reopenSession(session, now, math.random(2) == 1)
        assert(session.zones, name .. ": the list is lost")
        expectEqual(name .. ", whether the last dungeon is known", session.dungeon ~= nil, hadDungeon)
      else
        ns.resumeSession(session, now)
      end
      if session.runningSince then
        present = places[math.random(#places)]
        ns.enterZone(session, now, unpack(present))
      end
    end
    ns.pauseSession(session, now)

    local function expectClose(what, actual, wanted)
      assert(math.abs(actual - wanted) < 1e-6, ("%s, %s: expected %.9f, got %.9f"):format(name, what, wanted, actual))
    end
    expectClose("length", session.activeSeconds, total)
    local sum = expected[NOWHERE] or 0
    for _, zone in ipairs(session.zones) do
      for _, place in ipairs(places) do
        if place[1] == zone.name and place[2] == zone.kind then
          expectClose(zone.name, zone.seconds, expected[place] or 0)
        end
      end
      sum = sum + zone.seconds
    end
    expectClose("all zones and the time without one", sum, session.activeSeconds)
  end
end

do -- "Started at different places": each session has only what happened after its own Start.
  local gold = KINDS.gold.start(BARRENS)
  enter(gold, 8 * MINUTE, CAVERNS)
  local xp = ns.startXPSession(START + 10 * MINUTE, 22, 100, 1000, STARTED_AT, unpack(CAVERNS))
  xp.kills = 5000
  expectZones("started at different places, gold", toEntry(gold, 30 * MINUTE), "Wailing Caverns",
    "Wailing Caverns party 1320, The Barrens 480")
  expectZones("started at different places, XP", toXPEntry(xp, 30 * MINUTE), "Wailing Caverns",
    "Wailing Caverns party 1200")
end

do -- "Highest level in a dungeon": the reading stops the session, and nothing after it counts.
  local session = ns.startXPSession(START, 59, 100, 1000, STARTED_AT, unpack(BARRENS))
  enter(session, 5 * MINUTE, CAVERNS)
  ns.readXP(session, START + 25 * MINUTE, 60, 0, 0, true)
  enter(session, 45 * MINUTE, BARRENS)
  expectZones("highest level in a dungeon", toXPEntry(session, HOUR), "Wailing Caverns",
    "Wailing Caverns party 1200, The Barrens 300")
end

-- Another dungeon

local STRATHOLME, SCHOLOMANCE = { "Stratholme", "party" }, { "Scholomance", "party" }
local CORE, VALLEY = { "Molten Core", "raid" }, { "Alterac Valley", "pvp" }
local PLAGUELANDS = { "Eastern Plaguelands" }

for kindName, kind in pairs(KINDS) do
  -- Asks whether the session ends in this zone, and makes sure that the question changes nothing.
  local function isSplitAt(session, seconds, zone)
    local before = describe(session)
    local isSplit = ns.isSplitAt(session, START + seconds, unpack(zone))
    expectEqual("the session after the question, " .. kindName, describe(session), before)
    return isSplit
  end

  -- { where the session was, where it goes, whether that ends it with a minute or more }
  for name, case in pairs({
    ["into another dungeon"] = { { STRATHOLME }, SCHOLOMANCE, true },
    ["into a raid"] = { { STRATHOLME }, CORE, true },
    ["from a raid into a dungeon"] = { { CORE }, STRATHOLME, true },
    ["the first dungeon"] = { { PLAGUELANDS }, STRATHOLME, true },
    ["the first raid"] = { { PLAGUELANDS }, CORE, true },
    ["from an open zone into the dungeon of that name"] = { { { "Stratholme" } }, STRATHOLME, true },
    ["from a dungeon into the raid of that name"] = { { STRATHOLME }, { "Stratholme", "raid" }, true },
    ["the game told no name until now"] = { { NOWHERE }, STRATHOLME, true },
    ["past a battleground"] = { { STRATHOLME, VALLEY }, SCHOLOMANCE, true },
    ["from a battleground"] = { { VALLEY }, STRATHOLME, true },
    ["into the one before the last"] = { { STRATHOLME, SCHOLOMANCE }, STRATHOLME, true },

    ["the same dungeon"] = { { STRATHOLME }, STRATHOLME, false },
    ["a walk back into it"] = { { STRATHOLME, PLAGUELANDS }, STRATHOLME, false },
    ["back from a battleground"] = { { STRATHOLME, VALLEY }, STRATHOLME, false },
    ["out of the dungeon"] = { { STRATHOLME }, PLAGUELANDS, false },
    ["into the open zone of that name"] = { { STRATHOLME }, { "Stratholme" }, false },
    ["into a battleground"] = { { STRATHOLME }, VALLEY, false },
    ["from an open zone into a battleground"] = { { PLAGUELANDS }, VALLEY, false },
    ["into another open zone"] = { { PLAGUELANDS }, BARRENS, false },
    ["no name"] = { { STRATHOLME }, NOWHERE, false },
    ["a kind without a name"] = { { STRATHOLME }, { nil, "party" }, false },
  }) do
    for _, isPaused in ipairs({ false, true }) do
      local at = ("%s, %s, %s"):format(name, isPaused and "paused" or "running", kindName)
      local session = kind.start(case[1][1])
      for place = 2, #case[1] do enter(session, place, case[1][place]) end
      if isPaused then
        ns.pauseSession(session, START + 59.9)
        expectEqual(at .. ", under a minute", isSplitAt(session, HOUR, case[2]), false)
        ns.resumeSession(session, START + 59.9)
        ns.pauseSession(session, START + 60)
        expectEqual(at .. ", with a minute", isSplitAt(session, HOUR, case[2]), case[3])
      else
        expectEqual(at .. ", under a minute", isSplitAt(session, 59.9, case[2]), false)
        expectEqual(at .. ", with a minute", isSplitAt(session, 60, case[2]), case[3])
      end
    end
  end

  -- Goes from one zone to the next as the trackers do, each time with this rule. stays: as for stay. Each session is
  -- told by the zones that it has noted, in the order in which it entered them.
  for name, case in pairs({
    ["Two dungeons without Reset"] = { { { STRATHOLME, 2400 }, { PLAGUELANDS, 300 }, { SCHOLOMANCE, 600 } },
      "Stratholme party 2400, Eastern Plaguelands 300 | Scholomance party 600" },
    ["From the open world"] = { { { PLAGUELANDS, 1500 }, { STRATHOLME, 600 } },
      "Eastern Plaguelands 1500 | Stratholme party 600" },
    ["There and back"] = { { { STRATHOLME, 1200 }, { SCHOLOMANCE, 1200 }, { STRATHOLME, 1200 } },
      "Stratholme party 1200 | Scholomance party 1200 | Stratholme party 1200" },
    ["the same dungeon again"] = { { { STRATHOLME, 1200 }, { STRATHOLME, 1200 } }, "Stratholme party 2400" },
    ["Dying and walking back"] = { { { STRATHOLME, 600 }, { PLAGUELANDS, 240 }, { STRATHOLME, 600 } },
      "Stratholme party 1200, Eastern Plaguelands 240" },
    ["Battleground in between"] = { { { STRATHOLME, 600 }, { VALLEY, 900 }, { STRATHOLME, 600 } },
      "Stratholme party 1200, Alterac Valley pvp 900" },
    ["Battleground and then another dungeon"] = { { { STRATHOLME, 600 }, { VALLEY, 900 }, { SCHOLOMANCE, 600 } },
      "Stratholme party 600, Alterac Valley pvp 900 | Scholomance party 600" },
    ["Start at the entrance, and then the next dungeon"] = {
      { { PLAGUELANDS, 40 }, { STRATHOLME, 1200 }, { SCHOLOMANCE, 5 } },
      "Eastern Plaguelands 40, Stratholme party 1200 | Scholomance party 5" },
    -- Two dungeons in the first minute: the second is the last one, and only going back begins a new session.
    ["two dungeons in the first minute, then the first"] = {
      { { STRATHOLME, 20 }, { SCHOLOMANCE, 30 }, { PLAGUELANDS, 30 }, { STRATHOLME, 600 } },
      "Stratholme party 20, Scholomance party 30, Eastern Plaguelands 30 | Stratholme party 600" },
    ["two dungeons in the first minute, then the second"] = {
      { { STRATHOLME, 20 }, { SCHOLOMANCE, 30 }, { PLAGUELANDS, 30 }, { SCHOLOMANCE, 600 } },
      "Stratholme party 20, Scholomance party 630, Eastern Plaguelands 30" },
  }) do
    local session, seconds, sessions = nil, 0, {}
    for _, visit in ipairs(case[1]) do
      if not session then
        session = kind.start(visit[1])
      elseif isSplitAt(session, seconds, visit[1]) then
        ns.pauseSession(session, START + seconds)
        table.insert(sessions, standIns.listZones(session.zones))
        session = kind.start(visit[1])
        session.runningSince = START + seconds
        expectEqual(name .. ", asked again at the same door", isSplitAt(session, seconds, visit[1]), false)
      else
        enter(session, seconds, visit[1])
      end
      seconds = seconds + visit[2]
    end
    ns.pauseSession(session, START + seconds)
    table.insert(sessions, standIns.listZones(session.zones))
    expectEqual(name .. ", " .. kindName, table.concat(sessions, " | "), case[2])
  end

  -- "Sessions from before the update". The session was in the Plaguelands and in Stratholme when it was saved.
  -- Each case: change(saved), what an older version has made of it, or what is damaged, the last dungeon after the
  -- login, and whether Stratholme and Scholomance then end it
  local function dropField(saved) saved.dungeon = nil end
  local function dropZones(saved) saved.dungeon, saved.zones, saved.inZone, saved.zonedSeconds = nil, nil, nil, nil end
  local function countOn(saved) saved.activeSeconds = saved.activeSeconds + 600 end
  for name, case in pairs({
    ["this version"] = { function() end, "Stratholme", false, true },
    ["v0.0.8-alpha to v0.0.17-alpha"] = { dropField, nil, false, true },
    ["v0.0.7-alpha or older"] = { dropZones, nil, false, false },
    ["v0.0.17-alpha has counted in between"] = { function(saved)
      countOn(saved)
      saved.zonedSeconds = saved.activeSeconds
    end, nil, false, true },
    ["v0.0.17-alpha has counted in between, in another dungeon"] = { function(saved)
      countOn(saved)
      saved.zonedSeconds = saved.activeSeconds
      table.insert(saved.zones, { name = "Scholomance", kind = "party", seconds = 600 })
    end, nil, false, false },
    ["v0.0.7-alpha has counted in between"] = { countOn, nil, false, false },
    ["a damaged field"] = { function(saved) saved.dungeon = "Scholomance" end, nil, false, true },
    ["a damaged number in it"] = { function(saved) saved.dungeon.seconds = "text" end, nil, false, true },
    ["no number in it"] = { function(saved) saved.dungeon.seconds = nil end, nil, false, true },
    ["a damaged list"] = { function(saved) saved.zones = "text" end, "Stratholme", false, true },
  }) do
    for _, isReload in ipairs({ false, true }) do
      local at = ("%s, after a %s, %s"):format(name, isReload and "reload" or "login", kindName)
      local saved = stay(kind, { { PLAGUELANDS, 20 }, { STRATHOLME, 1200 } })
      ns.closeSession(saved, START + 1220.123)
      saved = saveAndLoad(saved)
      case[1](saved)
      local function reopen()
        local session = saveAndLoad(saved)
        ns.reopenSession(session, START + HOUR, isReload)
        return session
      end
      local session = reopen()
      expectEqual(at .. ", last dungeon", session.dungeon and session.dungeon.name, case[2])
      expectEqual(at .. ", outside", isSplitAt(session, HOUR, PLAGUELANDS), false)
      expectEqual(at .. ", in Stratholme", isSplitAt(session, HOUR, STRATHOLME), case[3])
      expectEqual(at .. ", in Scholomance", isSplitAt(session, HOUR, SCHOLOMANCE), case[4])

      -- The first dungeon that it enters becomes its last one, and any other ends it, also one that it has been in.
      for _, first in ipairs({ STRATHOLME, SCHOLOMANCE }) do
        if not isSplitAt(reopen(), HOUR, first) then
          session = reopen()
          ns.resumeSession(session, START + HOUR)
          enter(session, HOUR, first)
          enter(session, HOUR + 10, PLAGUELANDS)
          local second = first == STRATHOLME and SCHOLOMANCE or STRATHOLME
          expectEqual(at .. ", back in " .. first[1], isSplitAt(session, HOUR + 20, first), false)
          expectEqual(at .. ", then in " .. second[1], isSplitAt(session, HOUR + 20, second), true)

          -- And it is still known after the next login.
          ns.closeSession(session, START + HOUR + 30)
          session = saveAndLoad(session)
          ns.reopenSession(session, 5, false)
          expectEqual(at .. ", last dungeon after the next login", session.dungeon.name, first[1])
        end
      end
    end
  end
end

do -- An entry of a history gets nothing of it.
  local entry = toEntry(stay(KINDS.gold, { { STRATHOLME, 600 } }))
  expectEqual("the last dungeon in an entry", entry.dungeon, nil)
end

-- Loot messages

-- Of the other languages only what the tests need. A text that one of them does not name here is the English one.
local client = standIns.texts
local ENGLISH, RUSSIAN, KOREAN = client.English, client.Russian, client.Korean
local FRENCH = { -- "\194\160" is a space that does not break the line
  LOOT_ITEM_SELF = "Vous recevez le butin\194\160: %s",
  LOOT_ITEM_SELF_MULTIPLE = "Vous recevez le butin\194\160: %s x%d",
}
local SPANISH = {
  YOU_LOOT_MONEY = "Despojas %s",
  ERR_AUTOLOOT_MONEY_S = "Obtienes %s",
  SILVER_AMOUNT = "%d Plata",
  COPPER_AMOUNT = "%d Cobre",
}

local english = ns.createReader(ENGLISH)
local russian, korean, french, spanish
do
  local function createReader(texts)
    return ns.createReader(setmetatable(texts, { __index = ENGLISH }))
  end
  russian, korean = createReader(RUSSIAN), createReader(KOREAN)
  french, spanish = createReader(FRENCH), createReader(SPANISH)
end

local function getLink(name)
  return "|cnIQ0:|Hitem:7073::::::::1:1491:::::::::|h[" .. name .. "]|h|r"
end
local FANG = getLink("Broken Fang")

local function expectItem(reader, message, link, count)
  local actualLink, actualCount = reader.readItem(message)
  expectEqual(message .. ", link", actualLink, link)
  expectEqual(message .. ", count", actualCount, count)
end

-- isShare: whether counted coins are the player's share of group coins. For all other messages there is no answer.
local function expectCoins(reader, message, copper, isUnclear, isShare)
  local actualCopper, actualIsUnclear, actualIsShare = reader.readCoins(message)
  expectEqual(message .. ", copper", actualCopper, copper)
  expectEqual(message .. ", not understood", actualIsUnclear, isUnclear)
  expectEqual(message .. ", group share", actualIsShare, isShare or copper and false)
end
local function expectShare(reader, message, copper) expectCoins(reader, message, copper, nil, true) end

-- As recorded in the client, see decision 1 in openspec/changes/track-earnings/design.md.
expectItem(english, "You receive loot: " .. FANG, FANG, 1)
expectItem(english, "You receive loot: " .. FANG .. "x2", FANG, 2)
expectCoins(english, "You loot 3 Silver, 8 Copper", 308)
expectShare(english, "Your share of the loot is 42 Copper.", 42)

-- Not recorded: the amount of the scenario "Alone" in the spec, with all three kinds of coins.
expectCoins(english, "You loot 1 Gold, 22 Silver, 35 Copper", 1 * GOLD + 22 * SILVER + 35)

-- The count stands after the link, whatever the name looks like.
for _, name in ipairs({ "Elixir x2", "x5", "Rune [x3]: 100% (+7)", "Part 1 of 2." }) do
  local link = getLink(name)
  expectItem(english, "You receive loot: " .. link, link, 1)
  expectItem(english, "You receive loot: " .. link .. "x20", link, 20)
  expectItem(russian, "Ваша добыча: " .. link .. ".", link, 1)
end

expectItem(russian, "Ваша добыча: " .. FANG .. ".", FANG, 1)
expectItem(russian, "Ваша добыча: " .. FANG .. "x5.", FANG, 5)
expectItem(french, "Vous recevez le butin\194\160: " .. FANG, FANG, 1)
expectItem(french, "Vous recevez le butin\194\160: " .. FANG .. " x5", FANG, 5)
expectCoins(spanish, "Obtienes 3 Plata, 8 Cobre", 308)
expectCoins(spanish, "Despojas 3 Plata, 8 Cobre", 308)

-- Not looted, or not by the player.
for _, message in ipairs({
  "You receive item: " .. FANG, -- bought, or from a quest
  "You receive item: " .. FANG .. "x5",
  "You create: " .. FANG .. ".",
  "You create: " .. FANG .. "x2.",
  "|HlootHistory:12|h[Loot]|h: You won: " .. FANG,
  "Berta receives loot: " .. FANG .. ".",
  "Berta receives loot: " .. FANG .. "x2.",
  "Berta loots 5 Silver.",
  "You are refunded 5 Silver.",
  "Received 50 Silver.", -- from a quest
}) do
  expectItem(english, message, nil, nil)
  expectCoins(english, message, nil, nil)
end
-- This one ends like the player's own.
expectItem(korean, "Berta님이 아이템을 획득했습니다: " .. FANG, nil, nil)

for _, name in ipairs({
  "YOU_LOOT_MONEY_GUILD", "YOU_LOOT_MONEY_MOD", "LOOT_MONEY_SPLIT_GUILD", "LOOT_MONEY_SPLIT_MOD",
}) do
  expectCoins(english, ENGLISH[name]:format("5 Silver", "1 Silver"), nil, true)
  expectCoins(russian, RUSSIAN[name]:format("5 серебряных", "1 серебряная"), nil, true)
end

expectCoins(english, "You loot 1,234 Gold", nil, true)
expectCoins(english, "You loot 3 Silver, 8 Shells", nil, true)
expectCoins(english, "You loot some coins", nil, true)

-- Grammar codes, with the words in their place and as they are.
expectCoins(russian, "Ваша добыча: 1 золотая, 1 серебряная, 1 медная монета.", 10101)
expectCoins(russian, "Ваша добыча: 2 золотые, 2 серебряные, 2 медные монеты.", 20202)
expectShare(russian, "Ваша доля добычи: 5 золотых, 5 серебряных, 5 медных монет.", 50505)
expectCoins(russian, RUSSIAN.YOU_LOOT_MONEY:format(
  RUSSIAN.GOLD_AMOUNT:format(1) .. ", " .. RUSSIAN.SILVER_AMOUNT:format(3) .. ", " .. RUSSIAN.COPPER_AMOUNT:format(8)
), 10308)
for _, ending in ipairs({ "을", "를", "|1을;를;" }) do
  expectShare(korean, "자신의 몫으로 3 실버, 8 코퍼" .. ending .. " 분배받았습니다.", 308)
end

expectEqual("only coins in Korean", korean.onlyCoins, true)
expectEqual("only coins in English", english.onlyCoins, false)

-- Kill messages

-- Fills in one of the client's texts. The first code is the creature, the second the XP, with or without a number.
local function fillKill(text, creature)
  local place = 0
  return (text:gsub("%%(%d?)%$?([sd])", function(number, code)
    place = place + 1
    local values = { creature, 1234 }
    return values[tonumber(number) or place] or code == "d" and 20 or "+617"
  end))
end

-- Puts the first word in place of each grammar code.
local function putWords(text)
  return (text:gsub("|4(.-):.-;", "%1"):gsub("|1(.-);.-;", "%1"))
end

local function expectKill(reader, message, xp)
  expectEqual(message, reader(message), xp)
end

local killReaders = {}
for language, texts in pairs(client) do
  local reader = ns.createKillReader(texts)
  killReaders[language] = reader
  local count = 0
  for name, text in pairs(texts) do
    if name:find("^COMBATLOG_XPGAIN_") then
      count = count + 1
      for _, creature in ipairs({ "Kobold", "Unit 7-B, 2nd Guard" }) do
        expectKill(reader, fillKill(text, creature), 1234)
        expectKill(reader, fillKill(putWords(text), creature), 1234)
      end
    end
  end
  expectEqual("kill texts in " .. language, count, 15)
end

-- The same written out.
expectKill(killReaders.English, "Kobold dies, you gain 1234 experience. (+617 exp Rested bonus, +20 group bonus)", 1234)
expectKill(killReaders.German, "Kobold stirbt, Ihr bekommt 1234 Erfahrung. (+617 Erf. Ausgeruht Bonus)", 1234)
expectKill(killReaders.Russian, "Кобольд погибает, вы получаете 1234 очка опыта (Отдых: +617).", 1234)
expectKill(killReaders.Korean, "코볼트가 죽었습니다. 1234의 경험치를 획득했습니다. (휴식 경험치 보너스 +617)", 1234)

-- With separators, as a precaution: nobody has seen one in these messages.
for _, creature in ipairs({ "Kobold", "Unit 10,000", "Mark 1.5 of 2,500" }) do
  expectKill(killReaders.English, creature .. " dies, you gain 1,234 experience. (+1,617 exp Rested bonus)", 1234)
  expectKill(killReaders.English, creature .. " dies, you gain 1,234,567 experience.", 1234567)
  expectKill(killReaders.German, creature .. " stirbt, Ihr bekommt 1.234 Erfahrung.", 1234)
end

-- Not a kill, or not known to be one.
for _, message in ipairs({
  "You gain 170 experience.",
  "You gain 170 experience. (+20 group bonus)",
  "You gain 170 experience. (-20 raid penalty)",
  "You gain 170 experience. (+85 exp Rested bonus)",
  "Discovered Westfall: 60 experience gained",
  "You receive loot: " .. FANG,
}) do
  expectKill(killReaders.English, message, nil)
end

print("earnings_test: ok")

-- Run from the repo root: luajit tests/earnings_test.lua
-- Loads Earnings.lua the way the game does and checks the session time, gold per hour and the waiting list.

local ns = {}
assert(loadfile("Earnings.lua"))("Baggregate", ns)

local MINUTE, HOUR = 60, 3600
local SILVER, GOLD = 100, 10000
local START = 1000000 -- any time

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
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

-- Stands in for the price lookup. prices: [link] = copper, nothing while it is still loading.
local function lookup(prices)
  local calls = {}
  return function(link)
    calls[link] = (calls[link] or 0) + 1
    return prices[link]
  end, calls
end

local function expectPass(name, session, getPrice, hasGrown, items)
  expectEqual(name .. ", whether items grew", ns.countWaiting(session, getPrice), hasGrown)
  expectEqual(name .. ", items", session.items, items)
end

do
  local session = ns.startSession(START)
  local getPrice, calls = lookup({ cloth = 13 })
  ns.addItem(session, "cloth", 2)
  ns.addItem(session, "cloth", 3)
  expectEqual("nothing is counted before the pass", session.items, 0)
  expectPass("several of one item, price there at once", session, getPrice, true, 65)
  expectEqual("several of one item, price calls", calls.cloth, 1)
  expectEqual("a counted item waits no longer", next(session.waiting), nil)
  expectPass("a second pass counts nothing twice", session, getPrice, false, 65)
  ns.addItem(session, "cloth", 1)
  expectPass("the same item looted again", session, getPrice, true, 78)
end

do
  local session, prices = ns.startSession(START), {}
  local getPrice = lookup(prices)
  ns.addItem(session, "sword", 1)
  expectPass("price still missing", session, getPrice, false, 0)
  expectEqual("an item without a known price keeps waiting", session.waiting.sword, 1)
  prices.sword = 4 * SILVER
  expectPass("price arrives later", session, getPrice, true, 4 * SILVER)
  expectPass("price arrived later, next pass", session, getPrice, false, 4 * SILVER)
end

do
  local session = ns.startSession(START)
  ns.addItem(session, "letter", 1)
  expectPass("price 0", session, lookup({ letter = 0 }), false, 0)
  expectEqual("an item with price 0 waits no longer", next(session.waiting), nil)
end

do
  local session, prices = ns.startSession(START), { cloth = 13, herb = 25 }
  local getPrice = lookup(prices)
  ns.addItem(session, "sword", 1)
  ns.addItem(session, "cloth", 2)
  ns.addItem(session, "herb", 3)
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
  ns.addItem(session, "cloth", 2)
  ns.addItem(session, "wool", 1)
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
      ns.addItem(session, "herb", 1)
      ns.addItem(session, "ore", 1)
    end
    return getPrice(link)
  end
  ns.addItem(session, "cloth", 1)
  ns.addItem(session, "wool", 1)
  expectPass("a pass and new loot inside a price call", session, getPriceAndLoot, true, 33)
  expectPass("the new loot is counted by the next pass", session, getPrice, true, 88)
end

print("earnings_test: ok")

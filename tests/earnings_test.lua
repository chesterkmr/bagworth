-- Run from the repo root: luajit tests/earnings_test.lua
-- Loads Earnings.lua the way the game does and checks the session time, gold per hour, the waiting list, the history
-- and the reading of loot messages.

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

-- History

local STARTED_AT, FINISHED_AT = 1700000000, 1700090000 -- any two times, in seconds since 1970

local function startInWestfall(coins)
  local session = ns.startSession(START, STARTED_AT, "Westfall")
  session.coins = coins
  return session
end

local function toEntry(session, seconds, onlyCoins)
  return ns.toEntry(session, START + seconds, FINISHED_AT, "Anna", onlyCoins or false)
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

expectEqual("too short", toEntry(startInWestfall(5 * SILVER), 59.9), nil)
expectEqual("just long enough", toEntry(startInWestfall(5 * SILVER), 60).seconds, 60)
expectEqual("no loot", toEntry(startInWestfall(0), 20 * MINUTE), nil)
expectEqual("1 copper in two hours", toEntry(startInWestfall(1), 2 * HOUR), nil)

do
  local session = startInWestfall(10 * SILVER)
  session.isIncomplete = true
  expectEqual("hidden loot", toEntry(session, 5 * MINUTE).isIncomplete, true)
end

do
  local session = startInWestfall(10 * SILVER)
  ns.addItem(session, "sword", 1)
  local entry = toEntry(session, 5 * MINUTE)
  expectEqual("price still missing at the end, incomplete", entry.isIncomplete, true)
  expectEqual("price still missing at the end, amount", entry.copper, 10 * SILVER)
  session.coins = 0
  expectEqual("only loot without its price", toEntry(session, 5 * MINUTE), nil)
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

-- Loot messages

-- Of the other languages only what the tests need. A text that one of them does not name here is the English one.
local client = dofile("tests/own_frames.lua").texts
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

local function expectCoins(reader, message, copper, isUnclear)
  local actualCopper, actualIsUnclear = reader.readCoins(message)
  expectEqual(message .. ", copper", actualCopper, copper)
  expectEqual(message .. ", not understood", actualIsUnclear, isUnclear)
end

-- As recorded in the client, see decision 1 in openspec/changes/track-earnings/design.md.
expectItem(english, "You receive loot: " .. FANG, FANG, 1)
expectItem(english, "You receive loot: " .. FANG .. "x2", FANG, 2)
expectCoins(english, "You loot 3 Silver, 8 Copper", 308)
expectCoins(english, "Your share of the loot is 42 Copper.", 42)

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
  "Anna receives loot: " .. FANG .. ".",
  "Anna receives loot: " .. FANG .. "x2.",
  "Anna loots 5 Silver.",
  "You are refunded 5 Silver.",
  "Received 50 Silver.", -- from a quest
}) do
  expectItem(english, message, nil, nil)
  expectCoins(english, message, nil, nil)
end
-- This one ends like the player's own.
expectItem(korean, "Anna님이 아이템을 획득했습니다: " .. FANG, nil, nil)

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
expectCoins(russian, "Ваша доля добычи: 5 золотых, 5 серебряных, 5 медных монет.", 50505)
expectCoins(russian, RUSSIAN.YOU_LOOT_MONEY:format(
  RUSSIAN.GOLD_AMOUNT:format(1) .. ", " .. RUSSIAN.SILVER_AMOUNT:format(3) .. ", " .. RUSSIAN.COPPER_AMOUNT:format(8)
), 10308)
for _, ending in ipairs({ "을", "를", "|1을;를;" }) do
  expectCoins(korean, "자신의 몫으로 3 실버, 8 코퍼" .. ending .. " 분배받았습니다.", 308)
end

expectEqual("only coins in Korean", korean.onlyCoins, true)
expectEqual("only coins in English", english.onlyCoins, false)

print("earnings_test: ok")

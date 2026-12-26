-- Run from the repo root: luajit tests/summary_test.lua
-- Loads Summary.lua the way the game does and checks the sums and groups of the price row, by both prices, and the
-- shares in the bar of the gold tracker.

local ns = {}
assert(loadfile("Summary.lua"))("Baggregate", ns)

local POOR, COMMON, UNCOMMON, RARE, HEIRLOOM = 0, 1, 2, 3, 7
local LOADING = nil

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function expectNear(name, actual, expected)
  assert(math.abs(actual - expected) < 1e-9, ("%s: expected %.12f, got %.12f"):format(name, expected, actual))
end

-- Shares

local inProportion = ns.getShares({ 100, 300 })
expectNear("shares in proportion, first value", inProportion[1], 0.25)
expectNear("shares in proportion, second value", inProportion[2], 0.75)

-- 1 of 100,000 copper is raised to 0.03, then both are divided by 0.03 + 0.99999.
local withTiny = ns.getShares({ 1, 99999 })
expectNear("a tiny share raised to the minimum", withTiny[1], 0.03 / 1.02999)
expectNear("the large share beside a tiny one", withTiny[2], 0.99999 / 1.02999)

local shareSum = 0
for _, share in ipairs(ns.getShares({ 1, 7, 333, 5000, 100000 })) do shareSum = shareSum + share end
expectNear("all shares add up to 1", shareSum, 1)

local withZero = ns.getShares({ 0, 100, 300 })
expectEqual("a list with one 0, number of shares", #withZero, 3)
expectEqual("a list with one 0, the 0", withZero[1], 0)
expectNear("a list with one 0, second value", withZero[2], 0.25)
expectNear("a list with one 0, third value", withZero[3], 0.75)

local onlyZeros = ns.getShares({ 0, 0 })
expectEqual("a list of only 0, number of shares", #onlyZeros, 2)
expectEqual("a list of only 0, first value", onlyZeros[1], 0)
expectEqual("a list of only 0, second value", onlyZeros[2], 0)

-- The sums of the price row

local TYPES = { "weapon", "armor", "usable", "material", "recipe", "quest", "bag", "junk", "other", "key" }

local function item(quality, kind, count, price, mark)
  return { quality = quality, kind = kind, count = count, price = price, mark = mark }
end

-- Compares the first sums as one text: "total | loading | number of stacks | group=value (its stacks, by their place in
-- the list) ...", the groups from 0 to 9 and then from A to Z.
local function expectFirstSums(name, items, expected)
  local summary = ns.sumUp(items)
  local places = {}
  for index, one in ipairs(items) do places[one] = index end
  local groups = {}
  for key, group in pairs(summary.groups) do
    local inGroup = {}
    for index, one in ipairs(group.items) do inGroup[index] = places[one] end -- the same tables, no copies
    table.insert(groups, ("%s=%s (%s)"):format(key, group.value, table.concat(inGroup, " ")))
  end
  table.sort(groups)
  expectEqual(name, table.concat({
    summary.total, summary.loading, summary.count, table.concat(groups, ", "),
  }, " | "), expected)
end

-- The same for the second sums: "total | hasTSM | group=value ...".
local function expectTSMSums(name, items, expected)
  local summary = ns.sumUp(items)
  local groups = {}
  for key, group in pairs(summary.groups) do table.insert(groups, key .. "=" .. group.tsmValue) end
  table.sort(groups)
  expectEqual(name .. ", second price", table.concat({
    summary.tsmTotal, tostring(summary.hasTSM), table.concat(groups, ", "),
  }, " | "), expected)
end

-- Compares the first sums without a second price, and then again with one on every item.
local function expectSums(name, items, expected)
  expectFirstSums(name, items, expected)
  local summary = ns.sumUp(items)
  expectEqual(name .. ", second total without a second price", summary.tsmTotal, 0)
  expectEqual(name .. ", hasTSM without a second price", summary.hasTSM, nil)
  for key, group in pairs(summary.groups) do
    expectEqual(("%s, second sum of %s without a second price"):format(name, key), group.tsmValue, 0)
  end

  items.hasTSM = true
  local tsmTotal = 0
  for index, one in ipairs(items) do
    one.tsmPrice = 1000 * index + 1
    tsmTotal = tsmTotal + one.tsmPrice * one.count
  end
  expectFirstSums(name .. ", with second prices", items, expected)
  expectEqual(name .. ", second total", ns.sumUp(items).tsmTotal, tsmTotal)
end

for quality = 0, 8 do
  expectSums("quality " .. quality, { item(quality, nil, 1, 5) }, ("5 | 0 | 1 | %d=5 (1)"):format(quality))
end
for _, kind in ipairs(TYPES) do
  expectSums("type " .. kind, { item(nil, kind, 1, 5) }, ("5 | 0 | 1 | %s=5 (1)"):format(kind))
end
expectSums("left over", { item(nil, "leftover", 1, 5) }, "5 | 0 | 1 | leftover=5 (1), quest=5 (1)")
for _, mark in ipairs({ "boe", "bound" }) do
  expectSums("mark " .. mark, { item(nil, nil, 1, 5, mark) }, ("5 | 0 | 1 | %s=5 (1)"):format(mark))
end

expectSums("a green sword", { item(UNCOMMON, "weapon", 1, 40000, "boe") },
  "40000 | 0 | 1 | 2=40000 (1), boe=40000 (1), weapon=40000 (1)")
expectSums("a left over item: a potion with the check", { item(COMMON, "leftover", 3, 25) },
  "75 | 0 | 1 | 1=75 (1), leftover=75 (1), quest=75 (1)")
expectSums("mixed bags", {
  item(POOR, "junk", 5, 10), item(COMMON, "material", 20, 13), item(UNCOMMON, "armor", 1, 200, "bound"),
}, "510 | 0 | 3 | 0=50 (1), 1=260 (2), 2=200 (3), armor=200 (3), bound=200 (3), junk=50 (1), material=260 (2)")
expectSums("two stacks of one item and a third one beside them", {
  item(COMMON, "material", 20, 300), item(RARE, "material", 1, 7), item(COMMON, "material", 7, 300),
}, "8107 | 0 | 3 | 1=8100 (1 3), 3=7 (2), material=8107 (1 2 3)")
expectSums("quest items, one of them left over", { item(COMMON, "quest", 1, 2), item(COMMON, "leftover", 1, 3) },
  "5 | 0 | 2 | 1=5 (1 2), leftover=3 (2), quest=5 (1 2)")
expectSums("an item of a rarity without a sign", { item(HEIRLOOM, "weapon", 1, 30), item(COMMON, "weapon", 1, 5) },
  "35 | 0 | 2 | 1=5 (2), 7=30 (1), weapon=35 (1 2)")
expectSums("a sum of 1,234,567,890 copper", { item(RARE, "other", 1, 999400695), item(POOR, "other", 1, 235167195) },
  "1234567890 | 0 | 2 | 0=235167195 (2), 3=999400695 (1), other=1234567890 (1 2)")

expectSums("an item without a price is in its groups", {
  item(COMMON, "other", 1, 0), item(COMMON, "usable", 1, 500), item(COMMON, "quest", 4, 0),
}, "500 | 0 | 3 | 1=500 (1 2 3), other=0 (1), quest=0 (3), usable=500 (2)")
expectSums("an item that is still loading", {
  item(COMMON, "material", 20, LOADING), item(COMMON, "material", 7, 13), item(COMMON, "material", 7, LOADING),
}, "91 | 2 | 3 | 1=91 (1 2 3), material=91 (1 2 3)")
expectSums("an unknown type", { item(COMMON, nil, 2, 10) }, "20 | 0 | 1 | 1=20 (1)")
expectSums("an unknown quality", { item(nil, "usable", 2, 10) }, "20 | 0 | 1 | usable=20 (1)")
expectSums("nothing is known", { item(nil, nil, 1, LOADING) }, "0 | 1 | 1 | ")
expectSums("bags without an item", {}, "0 | 0 | 0 | ")

-- The second price beside the first

-- Checks the first and the second sums of one list, of which TradeSkillMaster has prices.
local function expectBoth(name, items, expected, expectedTSM)
  items.hasTSM = true
  expectFirstSums(name, items, expected)
  expectTSMSums(name, items, expectedTSM)
end
local function withTSM(one, tsmPrice)
  one.tsmPrice = tsmPrice
  return one
end

expectBoth("20 cloth", { withTSM(item(COMMON, "material", 20, 13), 22) },
  "260 | 0 | 1 | 1=260 (1), material=260 (1)", "440 | true | 1=440, material=440")
expectBoth("lower than the vendor: an item without a second price is worth most", {
  item(RARE, "weapon", 1, 100000, "bound"), withTSM(item(COMMON, "material", 10, 1000), 3000),
}, "110000 | 0 | 2 | 1=10000 (2), 3=100000 (1), bound=100000 (1), material=10000 (2), weapon=100000 (1)",
  "30000 | true | 1=30000, 3=0, bound=0, material=30000, weapon=0")
expectBoth("dust that no vendor buys", { withTSM(item(UNCOMMON, "material", 3, 0), 1000) },
  "0 | 0 | 1 | 2=0 (1), material=0 (1)", "3000 | true | 2=3000, material=3000")
expectBoth("an item without a second price beside another one of its groups", {
  withTSM(item(COMMON, "material", 2, 5), 7), item(COMMON, "material", 4, 5),
}, "30 | 0 | 2 | 1=30 (1 2), material=30 (1 2)", "14 | true | 1=14, material=14")
expectBoth("a left over item with both prices", { withTSM(item(COMMON, "leftover", 3, 25), 40) },
  "75 | 0 | 1 | 1=75 (1), leftover=75 (1), quest=75 (1)", "120 | true | 1=120, leftover=120, quest=120")
expectBoth("the game has not told the first price yet", { withTSM(item(COMMON, "material", 2, LOADING), 7) },
  "0 | 1 | 1 | 1=0 (1), material=0 (1)", "14 | true | 1=14, material=14")
expectBoth("a mark and a type of one item", { withTSM(item(UNCOMMON, "weapon", 1, 200, "boe"), 5000) },
  "200 | 0 | 1 | 2=200 (1), boe=200 (1), weapon=200 (1)", "5000 | true | 2=5000, boe=5000, weapon=5000")
expectBoth("empty bags", {}, "0 | 0 | 0 | ", "0 | true | ")
expectTSMSums("no second price at all", { item(COMMON, "material", 2, 5) }, "0 | nil | 1=0, material=0")

print("summary_test: ok")

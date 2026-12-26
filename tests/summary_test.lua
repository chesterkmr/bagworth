-- Run from the repo root: luajit tests/summary_test.lua
-- Loads Summary.lua the way the game does and checks rows, total, states, counted items, icons and shares of the bag
-- panel, and the sums and groups of the price row.

local ns = {}
assert(loadfile("Summary.lua"))("Baggregate", ns)

local POOR, COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, HEIRLOOM = 0, 1, 2, 3, 4, 5, 7
local LOADING = nil

local function stack(quality, count, price, icon)
  return { quality = quality, count = count, price = price, icon = icon }
end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function expectNear(name, actual, expected)
  assert(math.abs(actual - expected) < 1e-9, ("%s: expected %.12f, got %.12f"):format(name, expected, actual))
end

-- Compares everything but icons and shares, as one text: "quality=value ... | total | loading | message"
local function expectSummary(name, items, hiddenQualities, expected)
  local summary = ns.summarize(items, hiddenQualities)
  local rows = {}
  for index, row in ipairs(summary.rows) do
    rows[index] = row.quality .. "=" .. row.value
  end
  local actual = table.concat({
    table.concat(rows, " "), summary.total, summary.loading, tostring(summary.message),
  }, " | ")
  expectEqual(name, actual, expected)
end

-- Rows and total

expectSummary("several qualities", {
  stack(UNCOMMON, 1, 200), stack(POOR, 5, 10),
}, {}, "0=50 2=200 | 250 | 0 | nil")

expectSummary("all six qualities, listed out of order", {
  stack(EPIC, 1, 5), stack(COMMON, 1, 2), stack(LEGENDARY, 1, 6),
  stack(POOR, 1, 1), stack(RARE, 1, 4), stack(UNCOMMON, 1, 3),
}, {}, "0=1 1=2 2=3 3=4 4=5 5=6 | 21 | 0 | nil")

expectSummary("stacks", {
  stack(COMMON, 20, 13), stack(COMMON, 7, 13),
}, {}, "1=351 | 351 | 0 | nil")

expectSummary("a price of zero", {
  stack(COMMON, 1, 0), stack(COMMON, 1, 500), stack(RARE, 1, 0),
}, {}, "1=500 | 500 | 0 | nil")

expectSummary("a switched-off quality", {
  stack(POOR, 5, 10), stack(UNCOMMON, 1, 200),
}, { [POOR] = true }, "2=200 | 200 | 0 | nil")

expectSummary("a quality outside the six", {
  stack(HEIRLOOM, 1, 30), stack(COMMON, 1, 5),
}, {}, "1=5 7=30 | 35 | 0 | nil")

expectSummary("a total of 1,234,567,890 copper", {
  stack(POOR, 1, 18420), stack(COMMON, 1, 12041245), stack(UNCOMMON, 1, 223107530), stack(RARE, 1, 999400695),
}, {}, "0=18420 1=12041245 2=223107530 3=999400695 | 1234567890 | 0 | nil")

-- States

expectSummary("some items loading", {
  stack(nil, 1, LOADING), stack(COMMON, 2, 10), stack(nil, 1, LOADING), stack(nil, 1, LOADING),
}, {}, "1=20 | 20 | 3 | nil")

expectSummary("two stacks of one item that is still loading", {
  stack(COMMON, 20, LOADING, "cloth"), stack(COMMON, 7, LOADING, "cloth"), stack(POOR, 1, 5),
}, {}, "0=5 | 5 | 2 | nil")

expectSummary("only loading items", {
  stack(nil, 1, LOADING),
}, {}, " | 0 | 1 | nil")

expectSummary("empty bags", {}, {}, " | 0 | 0 | empty")

expectSummary("only items without a price", {
  stack(COMMON, 1, 0),
}, {}, " | 0 | 0 | noPrice")

expectSummary("only items without a price, their quality switched off", {
  stack(COMMON, 1, 0),
}, { [COMMON] = true }, " | 0 | 0 | noPrice")

expectSummary("an item without a price and a loading item, both without a quality", {
  stack(nil, 1, 0), stack(nil, 1, LOADING),
}, {}, " | 0 | 1 | nil")

expectSummary("every quality with a price switched off", {
  stack(POOR, 5, 10), stack(COMMON, 1, 500), stack(RARE, 1, 0),
}, { [POOR] = true, [COMMON] = true }, " | 0 | 0 | allHidden")

expectSummary("loading wins over everything switched off", {
  stack(COMMON, 1, 500), stack(nil, 1, LOADING),
}, { [COMMON] = true }, " | 0 | 1 | nil")

-- Counted items. "==" on tables is true only for the same table, not for a copy.

local cloth, moreCloth, sword = stack(COMMON, 20, 13), stack(COMMON, 7, 13), stack(UNCOMMON, 1, 200)
local counted = ns.summarize({
  stack(POOR, 5, 10), cloth, stack(COMMON, 1, 0), sword, stack(COMMON, 1, LOADING), moreCloth,
}, { [POOR] = true }).rows
expectEqual("no row for the switched-off quality", #counted, 2)
expectEqual("one item per stack, none without a price or loading", #counted[1].items, 2)
expectEqual("the first stack itself", counted[1].items[1], cloth)
expectEqual("the second stack itself", counted[1].items[2], moreCloth)
expectEqual("only its own item in the other row", #counted[2].items, 1)
expectEqual("the other row's item itself", counted[2].items[1], sword)

-- Icon

expectEqual("icon of the most valuable stack, not the most valuable single item", ns.summarize({
  stack(COMMON, 1, 150, "ore"), stack(COMMON, 60, 1, "string"), stack(COMMON, 20, 10, "cloth"),
}, {}).rows[1].icon, "cloth")

expectEqual("icon of the first stack on a tie", ns.summarize({
  stack(COMMON, 1, 50, "herb"), stack(COMMON, 2, 100, "ore"), stack(COMMON, 1, 200, "hide"),
}, {}).rows[1].icon, "ore")

local swordAndFang = ns.summarize({ stack(UNCOMMON, 1, 200, "sword"), stack(POOR, 5, 10, "fang") }, {}).rows
expectEqual("each row has its own icon, Poor", swordAndFang[1].icon, "fang")
expectEqual("each row has its own icon, Uncommon", swordAndFang[2].icon, "sword")

-- Shares

local inProportion = ns.summarize({ stack(POOR, 1, 100), stack(COMMON, 3, 100) }, {}).rows
expectNear("shares in proportion, first row", inProportion[1].share, 0.25)
expectNear("shares in proportion, second row", inProportion[2].share, 0.75)

local besideHidden = ns.summarize({
  stack(POOR, 1, 100), stack(COMMON, 1, 300), stack(EPIC, 1, 1000000),
}, { [EPIC] = true }).rows
expectNear("shares without the switched-off quality, first row", besideHidden[1].share, 0.25)
expectNear("shares without the switched-off quality, second row", besideHidden[2].share, 0.75)

-- 1 of 100,000 copper is raised to 0.03, then both are divided by 0.03 + 0.99999.
local withTiny = ns.summarize({ stack(POOR, 1, 1), stack(RARE, 1, 99999) }, {}).rows
expectNear("a tiny share raised to the minimum", withTiny[1].share, 0.03 / 1.02999)
expectNear("the large share beside a tiny one", withTiny[2].share, 0.99999 / 1.02999)

local shareSum = 0
for _, row in ipairs(ns.summarize({
  stack(POOR, 1, 1), stack(COMMON, 1, 7), stack(UNCOMMON, 1, 333), stack(RARE, 1, 5000), stack(EPIC, 1, 100000),
}, {}).rows) do
  shareSum = shareSum + row.share
end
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

-- Compares everything as one text: "total | loading | number of stacks | group=value (its stacks, by their place in the
-- list) ...", the groups from 0 to 9 and then from A to Z.
local function expectSums(name, items, expected)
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

print("summary_test: ok")

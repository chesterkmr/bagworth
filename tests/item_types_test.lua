-- Run from the repo root: luajit tests/item_types_test.lua
-- Loads ItemTypes.lua the way the game does and checks which type each kind of item has, and which one counts if more
-- than one fits. The items with a name have the class and subclass that the game gives them.

local ns = {}
assert(loadfile("ItemTypes.lua"))("Baggregate", ns)

local POOR, COMMON, UNCOMMON, RARE, EPIC, LEGENDARY = 0, 1, 2, 3, 4, 5

-- more: what is different from an item that has nothing to do with quests, and of which the game has not said whether
-- it can be worn.
local function newItem(class, subclass, quality, more)
  local item = { classID = class, subclassID = subclass, quality = quality, isQuestItem = false }
  for field, value in pairs(more or {}) do item[field] = value end
  return item
end

local function expectType(name, expected, ...)
  local actual = ns.getItemType(newItem(...))
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local WORN, NOT_WORN = { isWearable = true }, { isWearable = false }
local OF_QUEST, STARTS_QUEST = { isQuestItem = true }, { startsQuest = 1423 }

-- Every type

expectType("a key", "key", 13, 0, COMMON)

expectType("a quest item", "quest", 12, 0, COMMON, OF_QUEST)
expectType("Un'Goro Soil, which only its class makes a quest item", "quest", 12, 0, COMMON)
expectType("Craftsman's Writ, which starts a quest", "quest", 0, 8, COMMON, STARTS_QUEST)
expectType("a letter that starts a quest", "quest", 15, 0, COMMON, STARTS_QUEST)

expectType("a sword", "weapon", 2, 7, UNCOMMON)
expectType("Mining Pick", "weapon", 2, 14, COMMON)
expectType("Fishing Pole", "weapon", 2, 20, COMMON)
expectType("arrows", "weapon", 6, 2, COMMON)
expectType("bullets", "weapon", 6, 3, COMMON)

expectType("a ring", "armor", 4, 0, RARE, WORN)
expectType("a cloth robe", "armor", 4, 1, UNCOMMON, WORN)
expectType("a shield", "armor", 4, 6, EPIC, WORN)

expectType("a potion", "usable", 0, 1, COMMON)
expectType("food", "usable", 0, 5, COMMON)
expectType("an enchant scroll", "usable", 0, 6, COMMON)
expectType("a bandage", "usable", 0, 7, COMMON)
expectType("Healthstone", "usable", 0, 8, COMMON)
expectType("Silver Skeleton Key, which the game does not count as a key", "usable", 0, 8, COMMON)
expectType("Mana Agate, armor that cannot be worn", "usable", 4, 0, COMMON, NOT_WORN)
expectType("armor of which the game does not say whether it can be worn", "usable", 4, 0, COMMON)

expectType("Ankh", "material", 5, 0, COMMON)
expectType("cloth", "material", 7, 5, COMMON)
expectType("leather", "material", 7, 6, COMMON)
expectType("ore", "material", 7, 7, COMMON)
expectType("meat", "material", 7, 8, COMMON)
expectType("an herb", "material", 7, 9, COMMON)
expectType("Soul Shard", "material", 15, 1, COMMON)

expectType("a spell book", "recipe", 9, 0, UNCOMMON)
expectType("a pattern", "recipe", 9, 2, UNCOMMON)

expectType("a bag", "bag", 1, 0, COMMON)
expectType("a reagent bag", "bag", 1, 11, COMMON)
expectType("a quiver", "bag", 11, 2, COMMON)
expectType("an ammo pouch", "bag", 11, 3, COMMON)

expectType("a gray bone", "junk", 15, 0, POOR)

expectType("Hearthstone", "other", 15, 0, COMMON)
expectType("a lockbox", "other", 15, 0, UNCOMMON)
expectType("a pet", "other", 15, 2, COMMON)
expectType("a holiday item", "other", 15, 3, COMMON)
expectType("a mount", "other", 15, 5, EPIC)

-- More than one fits

expectType("a key that is a quest item", "key", 13, 0, COMMON, OF_QUEST)
expectType("a key that starts a quest", "key", 13, 0, COMMON, STARTS_QUEST)
expectType("a sword that is a quest item", "quest", 2, 7, UNCOMMON, OF_QUEST)
expectType("a sword that starts a quest", "quest", 2, 7, EPIC, STARTS_QUEST)
expectType("a recipe that starts a quest", "quest", 9, 2, UNCOMMON, STARTS_QUEST)
expectType("a ring that is a quest item", "quest", 4, 0, UNCOMMON, { isQuestItem = true, isWearable = true })
expectType("armor that cannot be worn and is a quest item", "quest", 4, 0, COMMON, OF_QUEST)
expectType("a reagent that is a quest item", "quest", 15, 1, COMMON, OF_QUEST)
expectType("a gray bone that is a quest item", "quest", 15, 0, POOR, OF_QUEST)
expectType("something of no known class that is a quest item", "quest", 99, 0, COMMON, OF_QUEST)

-- Only gray odds and ends are junk

expectType("a gray sword", "weapon", 2, 7, POOR)
expectType("gray arrows", "weapon", 6, 2, POOR)
expectType("a gray ring", "armor", 4, 0, POOR, WORN)
expectType("a gray potion", "usable", 0, 1, POOR)
expectType("gray cloth", "material", 7, 5, POOR)
expectType("a gray reagent", "material", 15, 1, POOR)
expectType("a gray recipe", "recipe", 9, 0, POOR)
expectType("a gray bag", "bag", 1, 0, POOR)
expectType("a gray key", "key", 13, 0, POOR)
expectType("a gray pet", "other", 15, 2, POOR)

-- The quality decides nothing else

for quality = COMMON, LEGENDARY do
  expectType("odds and ends of quality " .. quality, "other", 15, 0, quality)
  expectType("a sword of quality " .. quality, "weapon", 2, 7, quality)
end

-- What nobody knows

for _, class in ipairs({ 3, 8, 10, 14, 16, 17, 18, 19, 20, 99 }) do
  expectType("class " .. class, "other", class, 0, COMMON)
  expectType("class " .. class .. ", gray", "other", class, 0, POOR)
end

expectType("no class", nil, nil, nil, COMMON)
expectType("no class, a quest item", nil, nil, nil, COMMON, OF_QUEST)
expectType("no quality", nil, 2, 7, nil)
expectType("no quality, a key", nil, 13, 0, nil)
expectType("no quality, a quest item", nil, 12, 0, nil, OF_QUEST)
expectType("neither class nor quality", nil, nil, nil, nil)

print("item_types_test: ok")

-- Run from the repo root: luajit tests/gathering_test.lua
-- Loads Gathering.lua the way the game does and checks which objects are herbs and veins, which skill each of them
-- needs, which kind a spell stands for, the number in the game's name of an object, which nodes have a rare find, when
-- their rays may open, and the list of places: what is one place, its limit, and what damage costs.

local ns = {}
assert(loadfile("Gathering.lua"))("Baggregate", ns)

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- The herbs and veins by their number: all that were looked up, and nothing else

local NODES = dofile("tests/world.lua").NODES
local known = {}
for kind, numbers in pairs(NODES) do
  for _, number in ipairs(numbers) do
    expectEqual("twice in the list: " .. number, known[number], nil)
    known[number] = kind
    expectEqual("node " .. number, ns.getNodeKind(number), kind)
  end
end
expectEqual("herbs and veins", #NODES.herb .. " " .. #NODES.ore, "101 52")
for number = 1, 700000 do
  if not known[number] and ns.getNodeKind(number) then error("no herb and no vein: " .. number) end
end
expectEqual("the object of a quest", ns.getNodeKind(694732), nil)
expectEqual("no number", ns.getNodeKind(nil), nil)

-- The skill that each of them needs, written out from research.md of add-skill-to-beam: skill, name, numbers

local NEEDED = {
  { 1, "Chunk of Amber", 656332 },
  { 1, "Copper Vein", 1731, 2055, 3763, 103713, 103714 },
  { 1, "Large Chunk of Amber", 656333 },
  { 1, "Poor Copper Vein", 562111 },
  { 65, "Incendicite Mineral Vein", 1610, 1667 },
  { 65, "Tin Vein", 1732, 2054, 3764, 103711 },
  { 65, "Tin Vein", 103709 },
  { 75, "Lesser Bloodstone Deposit", 2653 },
  { 75, "Ooze Covered Silver Vein", 73940 },
  { 75, "Silver Vein", 1733, 105569 },
  { 125, "Cold Iron Deposit", 439558 },
  { 125, "Iron Deposit", 1735 },
  { 125, "Iron Deposit", 73939, 103710, 103712 },
  { 150, "Indurium Mineral Vein", 19903 },
  { 155, "Gold Vein", 1734, 150080, 181109 },
  { 155, "Ooze Covered Gold Vein", 73941 },
  { 175, "Fools Gold Vein", 439628 },
  { 175, "Mithril Deposit", 2040, 150079, 176645 },
  { 175, "Ooze Covered Mithril Deposit", 123310 },
  { 230, "Dark Iron Deposit", 165658 },
  { 230, "Ooze Covered Truesilver Deposit", 123309 },
  { 230, "Truesilver Deposit", 2047, 150081, 181108 },
  { 245, "Greater Moonstone Formation", 439815 },
  { 245, "Ooze Covered Thorium Vein", 123848 },
  { 245, "Small Thorium Vein", 324, 150082, 176643 },
  { 245, "Starsilver Vein", 439778 },
  { 275, "Hakkari Thorium Vein", 180215 },
  { 275, "Ooze Covered Rich Thorium Vein", 177388 },
  { 275, "Rich Thorium Vein", 175404 },
  { 275, "Rich Thorium Vein", 176644 },
  { 300, "Heavy Thorium Vein", 566779 },
  { 305, "Large Obsidian Chunk", 181069 },
  { 305, "Small Obsidian Chunk", 181068 },
  { 1, "Hyjal Silphium", 654624 },
  { 1, "Peacebloom", 1618, 3724 },
  { 1, "Silverleaf", 1617, 3725 },
  { 1, "Stunted Silverleaf", 656161 },
  { 1, "Wilted Peacebloom", 656160 },
  { 15, "Earthroot", 1619, 3726 },
  { 50, "Mageroyal", 1620, 3727 },
  { 70, "Briarthorn", 1621, 3729 },
  { 85, "Stranglekelp", 2045 },
  { 100, "Bruiseweed", 1622, 3730 },
  { 115, "Wild Steelbloom", 1623 },
  { 120, "Grave Moss", 1628 },
  { 125, "Kingsblood", 1624 },
  { 125, "Nightmare Moss", 439557 },
  { 150, "Liferoot", 2041 },
  { 160, "Fadeleaf", 2042 },
  { 170, "Goldthorn", 2046 },
  { 185, "Khadgar's Whisker", 2043 },
  { 195, "Wintersbite", 2044 },
  { 205, "Dreamroot", 439627 },
  { 205, "Firebloom", 2866 },
  { 210, "Purple Lotus", 142140 },
  { 210, "Purple Lotus", 180165 },
  { 220, "Arthas' Tears", 142141, 176642 },
  { 230, "Sungrass", 142142, 176636 },
  { 230, "Sungrass", 180164 },
  { 235, "Blindweed", 142143 },
  { 235, "Blindweed", 183046 },
  { 245, "Ghost Mushroom", 142144 },
  { 250, "Gromsblood", 142145, 176637 },
  { 250, "Moonroot", 439810 },
  { 250, "Star Lotus", 439762 },
  { 260, "Golden Sansam", 176583, 176638 },
  { 260, "Golden Sansam", 180167 },
  { 270, "Dreamfoil", 176584, 176639 },
  { 270, "Dreamfoil", 180168 },
  { 280, "Mountain Silversage", 176586, 176640 },
  { 280, "Mountain Silversage", 180166 },
  { 285, "Sorrowmoss", 176587, 176641 },
  { 290, "Icecap", 176588 },
  { 300, "Black Lotus", 176589 },
  { 300, "Demonsage", 566786 },
  { 300, "Marefoil", 566788 },
}
-- The second versions of herbs, for which nobody has a number
local NOT_KNOWN = {
  657380, 657457, 657382, 657456, 657383, 657458, 657384, 657459, 657385, 657460, 657386, 657461, 657387, 657388,
  657389, 657390, 657391, 657392, 657393, 657394, 657395, 657396, 657397, 657398, 657468, 657399, 657462, 657400,
  657401, 657402, 657463, 657403, 657464, 657404, 657465, 657405, 657466, 657406, 657408, 657467, 657409, 657410,
  657411, 657454, 657455,
}
local withSkill = 0
for _, row in ipairs(NEEDED) do
  for index = 3, #row do
    local name = row[2] .. " " .. row[index]
    assert(ns.getNodeKind(row[index]), name .. ": no herb and no vein")
    expectEqual(name .. ", needed skill", ns.getNeededSkill(row[index]), row[1])
    withSkill = withSkill + 1
  end
end
for _, number in ipairs(NOT_KNOWN) do
  expectEqual("a second version " .. number, ns.getNodeKind(number), "herb")
  expectEqual("the skill of a second version " .. number, ns.getNeededSkill(number), nil)
end
expectEqual("nodes with a skill and without one", withSkill .. " " .. #NOT_KNOWN, "108 45")
local all = 0
for number = 1, 700000 do if ns.getNeededSkill(number) then all = all + 1 end end
expectEqual("numbers with a skill", all, 108)
expectEqual("the skill for no number", ns.getNeededSkill(nil), nil)

-- The spells: 7 for herbs and 8 for ore, and none of a corpse, a chest or the fishing pole

local counts = { herb = 0, ore = 0 }
for _, kind in pairs(ns.GATHER_SPELLS) do counts[kind] = counts[kind] + 1 end
expectEqual("spells for herbs", counts.herb, 7)
expectEqual("spells for ore", counts.ore, 8)
for spell, kind in pairs({ [2366] = "herb", [11993] = "herb", [1312650] = "herb", [2575] = "ore", [2576] = "ore",
  [10248] = "ore", [1264639] = "ore" }) do
  expectEqual("spell " .. spell, ns.GATHER_SPELLS[spell], kind)
end
for _, spell in ipairs({ 1235236, 1235230, 8613, 3365, 7620, 2580 }) do
  expectEqual("spell " .. spell, ns.GATHER_SPELLS[spell], nil)
end

-- The number of an object

for guid, number in pairs({
  ["GameObject-0-58908-1-914901-1731-F66730EEB4"] = 1731, -- of a Copper Vein, seen on 2026-12-29
  ["GameObject-0-6783-1-5-1731-00004D2F6B"] = 1731, -- of another one, recorded by others
  ["GameObject-0-1-0-0-176589-0000000000"] = 176589,
}) do
  expectEqual(guid, ns.readObjectID(guid), number)
end
for _, guid in ipairs({
  "Creature-0-6783-1-5-1731-00004D2F6B", "Player-4372-01ABCDEF", "Vehicle-0-6783-1-5-1731-00004D2F6B",
  "Item-4372-0-4000000A1B2C3D4E", "GameObject-0-6783-1-5", "GameObject-0-6783-1-5-1731", "GameObject-0-6783-1-5--00",
  "GameObject-a-b-c-d-1731-00", "xGameObject-0-6783-1-5-1731-00004D2F6B", "GameObject", "nonsense", "",
}) do
  expectEqual("no object: " .. guid, ns.readObjectID(guid), nil)
end
for _, value in ipairs({ 1731, true, {} }) do expectEqual("no text", ns.readObjectID(value), nil) end
expectEqual("nil", ns.readObjectID(nil), nil)

-- Rare finds. The numbers are written out here from research.md of mark-gathering-nodes, the second Black Lotus and the
-- second Rich Thorium Vein from the collections that Gathering.lua names. Of all other herbs and veins none has one.

local RARE = {
  [176589] = "Black Lotus", [657409] = "Black Lotus", [175404] = "Rich Thorium Vein", [176644] = "Rich Thorium Vein",
  [177388] = "Ooze Covered Rich Thorium Vein", [566779] = "Heavy Thorium Vein",
}
for number, name in pairs(RARE) do
  expectEqual(name .. " " .. number, ns.hasRareFind(number), true)
  assert(known[number], "a rare find that is no herb and no vein: " .. number)
end
for number in pairs(known) do expectEqual("node " .. number, ns.hasRareFind(number), RARE[number] ~= nil) end
for name, number in pairs({
  ["Small Thorium Vein"] = 324, ["another Small Thorium Vein"] = 150082, ["a third one"] = 176643,
  ["Ooze Covered Thorium Vein"] = 123848, ["Dark Iron Deposit"] = 165658, Demonsage = 566786, Marefoil = 566788,
  ["Copper Vein"] = 1731, none = 0,
}) do
  expectEqual(name, ns.hasRareFind(number), false)
end
expectEqual("number not known", ns.hasRareFind(nil), false)

-- The rays. { opened when, now, after a fight, expected }

for name, case in pairs({
  ["the first ones"] = { nil, 5, nil, true },
  ["the first ones, right after the start of the computer"] = { nil, 0, false, true },
  ["after 59 seconds"] = { 100, 159, nil, false },
  ["after 60 seconds"] = { 100, 160, nil, true },
  ["after ten minutes"] = { 100, 700, nil, true },
  ["at once"] = { 100, 100, nil, false },
  ["the first ones, after a fight"] = { nil, 5, true, false },
  ["after ten minutes and a fight"] = { 100, 700, true, false },
}) do
  expectEqual("rays, " .. name, ns.mayRaysOpen(case[1], case[2], case[3]), case[4])
end

-- What is typical of a pool: 19 items, 15 of them hardly from anywhere else

local count = 0
for item in pairs(ns.POOL_ITEMS) do
  assert(type(item) == "number", "an item that is no number")
  count = count + 1
end
expectEqual("items from pools", count, 19)
for _, item in ipairs({ 21071, 21153, 7070, 7080, 7079, 20708, 21113, 21150, 21228, 20709, 21114, 21151, 3820, 19807,
  6358, 6359, 13422, 6522, 251524 }) do
  expectEqual("item " .. item, ns.POOL_ITEMS[item], true)
end
for _, item in ipairs({ 6361, 6303, 12238, 6291, 35591 }) do -- fish of open water, and the bobber
  expectEqual("item " .. item, ns.POOL_ITEMS[item], nil)
end

-- The places

-- A list as Nodes.lua keeps it: the texts that are saved, and the same to search
local function open(saved)
  saved = saved or {}
  return { saved = saved, places = ns.openPlaces(saved) }
end
local function add(list, kind, name, x, y, number, continent)
  ns.addPlace(list.saved, list.places,
    { kind = kind, number = number or 0, continent = continent or 1, x = x, y = y, name = name })
end
-- The texts. Stops the test if the list to search has anything else than they say.
local function readList(name, list)
  expectEqual(name .. ", length of both lists", #list.places, #list.saved)
  for index, place in ipairs(list.places) do
    local text = ("%s,%d,%d,%.1f,%.1f,%s"):format(place.kind, place.number, place.continent, place.x, place.y,
      place.name)
    expectEqual(name .. ", place " .. index, list.saved[index], text)
  end
  return table.concat(list.saved, "; ")
end

do -- The text of a place
  local list = open()
  add(list, "herb", "Peacebloom", -618.54, -4251.66, 1617)
  add(list, "ore", "Copper Vein", 0, 12, 1731, 0)
  add(list, "pool", "Oily Blackmouth School", -6846.1, -4874.3)
  expectEqual("three places", readList("three places", list), "herb,1617,1,-618.5,-4251.7,Peacebloom; "
    .. "ore,1731,0,0.0,12.0,Copper Vein; pool,0,1,-6846.1,-4874.3,Oily Blackmouth School")
  -- Every name comes back as it was, also after a login.
  for _, name in ipairs({
    "Friedensblume", "Königsblut", "Мироцвет", "宁神花", "평온초", "Old Vein, rich, and deep", ",", "5,5",
    "herb,1,1,1.0,1.0,x", "Fleur de paix|r", "100% %d %s", "a\nb", " ",
  }) do
    list = open()
    add(list, "herb", name, 1, 2, 1617)
    expectEqual("name " .. name, readList(name, list), "herb,1617,1,1.0,2.0," .. name)
    expectEqual("name after a login " .. name, open(list.saved).places[1].name, name)
  end
end

-- One spot is one place

do -- Several hits on one vein
  local list = open()
  for hit = 1, 4 do add(list, "ore", "Copper Vein", 100 + hit, 200, 1731) end
  expectEqual("four hits", readList("four hits", list), "ore,1731,1,104.0,200.0,Copper Vein") -- where it was last
end
do -- Two herbs close together, also without a number, and two pools, which never have one
  local list = open()
  add(list, "herb", "Peacebloom", 0, 0, 1617)
  add(list, "herb", "Silverleaf", 5, 0, 1618)
  add(list, "herb", "Mageroyal", 5, 0)
  add(list, "herb", "Briarthorn", 5, 0)
  add(list, "pool", "Oily Blackmouth School", 0, 0)
  add(list, "pool", "Firefin Snapper School", 0, 0)
  expectEqual("close together", #list.saved, 6)
end
for name, case in pairs({ -- the second place, and how many there are then
  ["9.9 yards"] = { 9.9, 0, 1, 1 }, ["10 yards"] = { 6, 8, 1, 1 }, ["10.1 yards"] = { 0, 10.1, 1, 2 },
  ["9 yards to both sides"] = { 9, 9, 1, 2 }, ["the same spot on another continent"] = { 0, 0, 0, 2 },
}) do
  local list = open()
  add(list, "herb", "Peacebloom", 0, 0, 1617)
  add(list, "herb", "Peacebloom", case[1], case[2], 1617, case[3])
  expectEqual(name, #list.saved, case[4])
  -- After a login it is the same, whatever the texts have left out.
  list = open({ "herb,1617,1,0.0,0.0,Peacebloom" })
  add(list, "herb", "Peacebloom", case[1], case[2], 1617, case[3])
  expectEqual(name .. ", after a login", #list.saved, case[4])
end
do -- One of the same name but another kind stays apart.
  local list = open()
  add(list, "herb", "Thing", 0, 0)
  add(list, "ore", "Thing", 0, 0)
  add(list, "pool", "Thing", 0, 0)
  expectEqual("three kinds", #list.saved, 3)
end
do -- Between two of the same kind: whatever is within 10 yards of the new one is the same place.
  local list = open()
  add(list, "herb", "Peacebloom", 0, 0, 1617)
  add(list, "ore", "Copper Vein", 8, 0, 1731)
  add(list, "herb", "Peacebloom", 15, 0, 1617)
  add(list, "herb", "Peacebloom", 8, 0, 1617)
  expectEqual("between two", readList("between two", list),
    "ore,1731,1,8.0,0.0,Copper Vein; herb,1617,1,8.0,0.0,Peacebloom")
end
do -- The number stays if the game hides it the next time, and comes if it was hidden before.
  local list = open()
  add(list, "herb", "Black Lotus", 0, 0)
  add(list, "herb", "Black Lotus", 1, 0, 176589)
  add(list, "herb", "Black Lotus", 2, 0)
  expectEqual("a hidden number", readList("a hidden number", list), "herb,176589,1,2.0,0.0,Black Lotus")
end
do -- After a change of the game's language a place gets its new name once something is gathered there again.
  local list = open({ "herb,1617,1,0.0,0.0,Peacebloom", "herb,1618,1,0.0,0.0,Silverleaf" })
  add(list, "herb", "Friedensblume", 3, 0, 1617)
  expectEqual("another language", readList("another language", list),
    "herb,1618,1,0.0,0.0,Silverleaf; herb,1617,1,3.0,0.0,Friedensblume")
  add(list, "herb", "Silberblatt", 0, 0) -- without a number nothing tells that it is the Silverleaf
  expectEqual("another language, no number", #list.saved, 3)
end

-- The list has an end

do
  local list = open()
  for index = 1, 5000 do add(list, "herb", "Peacebloom", index * 11, 0, 1617) end
  expectEqual("5,000 places", #list.saved, 5000)
  local first = list.saved[1]
  add(list, "herb", "Peacebloom", 11, 1, 1617) -- the oldest one again, so it is the newest now
  expectEqual("5,000 places, one again", #list.saved, 5000)
  expectEqual("5,000 places, the end", list.saved[5000], "herb,1617,1,11.0,1.0,Peacebloom")
  assert(list.saved[1] ~= first, "the one that was gathered again is still the oldest")
  add(list, "ore", "Copper Vein", 0, 500, 1731)
  expectEqual("one more, length", #list.saved, 5000)
  expectEqual("one more, the new one", list.saved[5000], "ore,1731,1,0.0,500.0,Copper Vein")
  expectEqual("one more, the oldest one went", list.saved[1], "herb,1617,1,33.0,0.0,Peacebloom")
  readList("one more", list)

  local texts = {}
  for index, text in ipairs(list.saved) do texts[index] = text end
  local before = os.clock()
  list = open(list.saved)
  local opened = os.clock()
  for index = 1, 100 do add(list, "ore", "Copper Vein", 0, 900 + index * 11, 1731) end
  print(("5,000 places: %.1f ms at the login, %.2f ms for each new one"):format((opened - before) * 1000,
    (os.clock() - opened) * 10))
  for index = 1, 4900 do expectEqual("text " .. index .. " after a login", list.saved[index], texts[index + 100]) end
end

-- The list survives damage

do
  local GOOD, OTHER = "herb,1617,1,0.0,0.0,Peacebloom", "ore,1731,0,-5.5,20.0,Copper Vein"
  for name, damaged in pairs({
    ["an empty text"] = "", ["half a text"] = "herb,1617,1,0.0", ["no name"] = "herb,1617,1,0.0,0.0,",
    ["another kind"] = "tree,1617,1,0.0,0.0,Oak", ["no kind"] = ",1617,1,0.0,0.0,Oak",
    ["no number"] = "herb,,1,0.0,0.0,Peacebloom", ["a word for a number"] = "herb,x,1,0.0,0.0,Peacebloom",
    ["no continent"] = "herb,1617,,0.0,0.0,Peacebloom", ["a spot that is none"] = "herb,1617,1,nan,inf,Peacebloom",
    ["a spot with another comma"] = "herb,1617,1,0,5,1,5,Peacebloom", ["a spot without decimals"] = "herb,1,1,5,5,x",
    ["a number"] = 5, ["true"] = true, ["false"] = false, ["a table"] = { GOOD }, ["words"] = "Peacebloom",
  }) do
    for position = 1, 3 do
      local saved = { GOOD, OTHER }
      table.insert(saved, position, damaged)
      local list = open(saved)
      expectEqual(name .. " at " .. position, readList(name, list), GOOD .. "; " .. OTHER)
      expectEqual(name .. ", the rest", next(saved, 2), nil)
      add(list, "herb", "Silverleaf", 50, 50, 1618)
      expectEqual(name .. ", and a new one", readList(name, list),
        GOOD .. "; " .. OTHER .. "; herb,1618,1,50.0,50.0,Silverleaf")
    end
  end

  -- Holes, odd positions, and a field that a later version may have put there
  local saved = { [2] = GOOD, [5] = 7, [900] = OTHER, [0] = "herb,1618,1,3.0,3.0,Silverleaf", note = "x", [true] = 1 }
  expectEqual("holes", readList("holes", open(saved)), "herb,1618,1,3.0,3.0,Silverleaf; " .. GOOD .. "; " .. OTHER)
  expectEqual("holes, the old positions", saved[0] or saved[5] or saved[900], nil)
  expectEqual("holes, other fields", saved.note, "x")
  saved = {}
  local expected = {}
  for index = 1, 30 do
    expected[index] = ("herb,1617,1,%d.0,0.0,Peacebloom"):format(index * 11)
    saved[(index * index * 37) % 1009 + index * 2000] = expected[index]
  end
  expectEqual("many holes, the order", readList("many holes", open(saved)), table.concat(expected, "; "))

  -- No list at all
  for _, value in ipairs({ 5, "herb,1617,1,0.0,0.0,Peacebloom", true, false }) do
    expectEqual("no list: " .. tostring(value), #ns.openPlaces(value), 0)
  end
  expectEqual("nothing", #ns.openPlaces(nil), 0)
end

print("gathering_test: ok")

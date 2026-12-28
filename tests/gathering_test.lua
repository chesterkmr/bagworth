-- Run from the repo root: luajit tests/gathering_test.lua
-- Loads Gathering.lua the way the game does and checks which kind a picture of the cursor and a spell stand for, the
-- number in the game's name of an object, which nodes have a rare find, and when their rays may open.

local ns = {}
assert(loadfile("Gathering.lua"))("Baggregate", ns)

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- The picture of the cursor. The names are those of the client dump, AtlasInfo.lua, and of its folder Interface/Cursor.

for word, kind in pairs({ GatherHerbs = "herb", Mine = "ore" }) do
  for _, prefix in ipairs({ "", "Unable" }) do
    local name = prefix .. word
    for _, form in ipairs({
      "%s", "Cursor_%s_32", "Cursor_%s_128", "Crosshair_%s_64", "Crosshair_%s_96", "Interface\\Cursor\\%s",
      "Interface/Cursor/%s.blp", "INTERFACE\\CURSOR\\%s.BLP", "interface/cursor/crosshair/%s",
    }) do
      local picture = form:format(name)
      expectEqual(picture, ns.getKindByCursor(picture), kind)
      expectEqual("small " .. picture, ns.getKindByCursor(picture:lower()), kind)
    end
  end
end
for _, picture in ipairs({
  "minecart", "Cursor_Minecart_64", "Interface\\Cursor\\Mail", "Cursor_Mail_64", "Crosshair_Interact_32", "undermine",
  "Interface\\Cursor\\Mine\\Other", "Treasure_Mine_64", "Cursor_Mine_64_Glow", "Mobile-Mining", "Cursor_UnableMail_64",
  "GatherHerb", "", "\\", "64", "_64",
}) do
  expectEqual("no node: " .. picture, ns.getKindByCursor(picture), nil)
end
for _, value in ipairs({ 4675, true, {} }) do expectEqual("no name", ns.getKindByCursor(value), nil) end
expectEqual("nothing", ns.getKindByCursor(nil), nil)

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
  ["GameObject-0-6783-1-5-1731-00004D2F6B"] = 1731, -- as recorded for a Copper Vein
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

-- Rare finds. The numbers are written out here from research.md of mark-gathering-nodes.

for name, number in pairs({
  ["Black Lotus"] = 176589, ["Rich Thorium Vein"] = 175404, ["Ooze Covered Rich Thorium Vein"] = 177388,
  ["Heavy Thorium Vein"] = 566779,
}) do
  expectEqual(name, ns.hasRareFind(number), true)
end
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

print("gathering_test: ok")

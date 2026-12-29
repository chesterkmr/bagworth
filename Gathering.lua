-- What the addon knows about herbs, ore and fishing pools: the numbers of all herbs and veins, the skill that each of
-- them needs, which spell belongs to which kind, the number in the game's name of an object, which nodes can give a
-- rare find, when the rays of the light beam may open, what is typical of a pool, and the list of the places where the
-- player has gathered.
-- "Node" means a herb or a vein that can be gathered. The kinds are "herb" and "ore", and "pool" for a place only.
-- Pure Lua: no WoW globals here, so that all of it can be tested outside the game.
--
-- The numbers are facts, looked up in public collections, and no text and no code of them is used here:
-- - Of herbs and veins: byWulf/wow-should-i-grab and ATTWoWAddon/AllTheThings, both under MIT, and Wuild/GatherLite,
--   whose own part is under MIT (the whole of it is given out under GPL, because of parts of others). None of the
--   three names another kind for a number of the other two.
-- - Of the skill that a herb or vein needs: the same AllTheThings and GatherLite, Aipickk/HerbalismAssistant,
--   justinabrahms/GatherReady, Pirson-s-Addons/GatherRadar and Spotnick2/NodeRadar, all under MIT, and
--   cjber/gathering-guide-forever under GPL-3.0. No two of them disagree. Which has which: research.md of
--   add-skill-to-beam, "The skill that each node needs".
-- - Of the items from pools: the research of jPee2k/wow-addon__one-key-fishing, under MIT
--   (docs/research/fishing-pools-research.md, sections 2 and 9.3)

local _, ns = ...

-- The spells that open a herb or a vein, from the client's own tables SpellEffect and SpellName, build 71619. Herbs and
-- ore out of a corpse have spells of their own.
ns.GATHER_SPELLS = {
  [2366] = "herb", [2368] = "herb", [2369] = "herb", [2371] = "herb", [3570] = "herb", [11993] = "herb",
  [1312650] = "herb", -- Cultivation
  [2575] = "ore", [2576] = "ore", [2577] = "ore", [2578] = "ore", [2579] = "ore", [3564] = "ore", [10248] = "ore",
  [1264639] = "ore",
}

-- Fishing, one spell for each rank: the same table SpellName
ns.FISHING_SPELLS = { [7620] = true, [7731] = true, [7732] = true, [18248] = true }

-- All herbs and veins of this client, build 1.60.1, by the number of the object, looked up on 2026-12-29. One herb or
-- vein can have several. 694732 is left out: it belongs to a quest and is opened with another spell.
local NODES = {
  herb = {
    1617, 1618, 1619, 1620, 1621, 1622, 1623, 1624, 1628, 2041, 2042, 2043, 2044, 2045, 2046, 2866, 3724, 3725, 3726,
    3727, 3729, 3730, 142140, 142141, 142142, 142143, 142144, 142145, 176583, 176584, 176586, 176587, 176588, 176589,
    176636, 176637, 176638, 176639, 176640, 176641, 176642, 180164, 180165, 180166, 180167, 180168, 183046, 439557,
    439627, 439762, 439810, 566786, 566788, 654624, 656160, 656161, 657380, 657382, 657383, 657384, 657385, 657386,
    657387, 657388, 657389, 657390, 657391, 657392, 657393, 657394, 657395, 657396, 657397, 657398, 657399, 657400,
    657401, 657402, 657403, 657404, 657405, 657406, 657408, 657409, 657410, 657411, 657454, 657455, 657456, 657457,
    657458, 657459, 657460, 657461, 657462, 657463, 657464, 657465, 657466, 657467, 657468,
  },
  ore = {
    324, 1610, 1667, 1731, 1732, 1733, 1734, 1735, 2040, 2047, 2054, 2055, 2653, 3763, 3764, 19903, 73939, 73940,
    73941, 103709, 103710, 103711, 103712, 103713, 103714, 105569, 123309, 123310, 123848, 150079, 150080, 150081,
    150082, 165658, 175404, 176643, 176644, 176645, 177388, 180215, 181068, 181069, 181108, 181109, 439558, 439628,
    439778, 439815, 562111, 566779, 656332, 656333,
  },
}
local kindsByNumber = {}
for kind, numbers in pairs(NODES) do
  for _, number in ipairs(numbers) do kindsByNumber[number] = kind end
end

-- number: from ns.readObjectID, nil if the game does not tell it
-- Returns "herb" or "ore", and nil for everything else.
function ns.getNodeKind(number)
  return kindsByNumber[number]
end

-- [skill in Herbalism or Mining] = the herbs and veins that need it, looked up on 2026-12-29. The 45 missing ones are
-- second versions of herbs, from 657380 on: very likely what the Tauren grow with Cultivation. Nobody has a number for
-- them, so never guess one from the herb that has the same name.
local NEEDED_SKILLS = {
  [1] = { 1617, 1618, 1731, 2055, 3724, 3725, 3763, 103713, 103714, 562111, 654624, 656160, 656161, 656332, 656333 },
  [15] = { 1619, 3726 },
  [50] = { 1620, 3727 },
  [65] = { 1610, 1667, 1732, 2054, 3764, 103709, 103711 },
  [70] = { 1621, 3729 },
  [75] = { 1733, 2653, 73940, 105569 },
  [85] = { 2045 },
  [100] = { 1622, 3730 },
  [115] = { 1623 },
  [120] = { 1628 },
  [125] = { 1624, 1735, 73939, 103710, 103712, 439557, 439558 },
  [150] = { 2041, 19903 },
  [155] = { 1734, 73941, 150080, 181109 },
  [160] = { 2042 },
  [170] = { 2046 },
  [175] = { 2040, 123310, 150079, 176645, 439628 },
  [185] = { 2043 },
  [195] = { 2044 },
  [205] = { 2866, 439627 },
  [210] = { 142140, 180165 },
  [220] = { 142141, 176642 },
  [230] = { 2047, 123309, 142142, 150081, 165658, 176636, 180164, 181108 },
  [235] = { 142143, 183046 },
  [245] = { 324, 123848, 142144, 150082, 176643, 439778, 439815 },
  [250] = { 142145, 176637, 439762, 439810 },
  [260] = { 176583, 176638, 180167 },
  [270] = { 176584, 176639, 180168 },
  [275] = { 175404, 176644, 177388, 180215 },
  [280] = { 176586, 176640, 180166 },
  [285] = { 176587, 176641 },
  [290] = { 176588 },
  [300] = { 176589, 566779, 566786, 566788 },
  [305] = { 181068, 181069 },
}
local neededSkills = {}
for skill, numbers in pairs(NEEDED_SKILLS) do
  for _, number in ipairs(numbers) do neededSkills[number] = skill end
end

-- number: as for ns.getNodeKind. Returns the skill that a herb or a vein needs, nil if it is not known.
function ns.getNeededSkill(number)
  return neededSkills[number]
end

-- guid: the game's own name of an object, such as "GameObject-0-6783-1-5-1731-00004D2F6B"
-- Returns the number of its kind of object, here 1731, and nil for everything that is no object.
function ns.readObjectID(guid)
  return type(guid) == "string" and tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end

-- The nodes whose find is a part of the most expensive recipes, if the node is there for it or about 1 of 10 gives it.
-- Small Thorium Veins give no Arcane Crystal on this client. The chances are in research.md of mark-gathering-nodes,
-- "Nodes with something expensive in them".
-- 657409 and 176644 are named like the numbers above them, and are from the collections in the head.
local RARE_FINDS = {
  [176589] = true, -- Black Lotus
  [657409] = true, -- the same
  [175404] = true, -- Rich Thorium Vein: Arcane Crystal
  [176644] = true, -- the same
  [177388] = true, -- Ooze Covered Rich Thorium Vein: the same
  [566779] = true, -- Heavy Thorium Vein: Fel Crystal
}

-- number: from ns.readObjectID, nil if the game does not tell it
function ns.hasRareFind(number)
  return RARE_FINDS[number] or false
end

local SECONDS_BETWEEN_OPENINGS = 60

-- Whether the rays of a beam that comes may open with a motion, or have to be there at once.
-- openedAt: when rays did that last, nil for never. isAfterFight: the beam only comes back because a fight is over
function ns.mayRaysOpen(openedAt, now, isAfterFight)
  return not isAfterFight and (not openedAt or now - openedAt >= SECONDS_BETWEEN_OPENINGS)
end

-- What is typical of a pool: nearly everything here comes only from pools. The names are those of the client's table
-- ItemSparse, build 71619.
ns.POOL_ITEMS = {
  [21071] = true, -- Raw Sagefish
  [21153] = true, -- Raw Greater Sagefish
  [7070] = true, -- Elemental Water
  [7080] = true, -- Essence of Water
  [7079] = true, -- Globe of Water
  [20708] = true, -- Tightly Sealed Trunk
  [21113] = true, -- Watertight Trunk
  [21150] = true, -- Iron Bound Trunk
  [21228] = true, -- Mithril Bound Trunk
  [20709] = true, -- Rumsey Rum Light
  [21114] = true, -- Rumsey Rum Dark
  [21151] = true, -- Rumsey Rum Black Label
  [3820] = true, -- Stranglekelp
  [19807] = true, -- Speckled Tastyfish
  [251524] = true, -- Whimsyfin, new in this client
  -- From open water too
  [6358] = true, -- Oily Blackmouth
  [6359] = true, -- Firefin Snapper
  [13422] = true, -- Stonescale Eel
  [6522] = true, -- Deviate Fish
}

-- The places. The saved list, BaggregateDB.places, holds a text for each, the one that was gathered last at the end:
-- "kind,number,continent,x,y,name", such as "herb,1617,1,-618.5,-4251.7,Peacebloom". The number is that of the object
-- and 0 where it is not known, as for every pool. x and y are yards, as the game counts them on each continent. The
-- name comes last, because it can have commas. Only this file writes and reads such a text.
-- To search the list there is a second one that is as long and in the same order, with the parts of each text as
-- { kind, number, continent, x, y, name }. Only ns.openPlaces and ns.addPlace change the two.

local PLACE_KINDS = { herb = true, ore = true, pool = true }
local MOST_PLACES = 5000
local SPOT_YARDS = 10 -- the character stands on another side of the same node each time

local function writePlace(place)
  return ("%s,%d,%d,%.1f,%.1f,%s"):format(place.kind, place.number, place.continent, place.x, place.y, place.name)
end

-- Returns nil for everything that is no such text.
local function readPlace(text)
  if type(text) ~= "string" then return end
  local kind, number, continent, x, y, name = text:match("^(%l+),(%d+),(%d+),(%-?%d+%.%d),(%-?%d+%.%d),(.+)$")
  if not PLACE_KINDS[kind] then return end
  return { kind = kind, number = tonumber(number), continent = tonumber(continent), x = tonumber(x), y = tonumber(y),
    name = name }
end

-- After a login. saved: BaggregateDB.places, whatever it holds
-- Takes out of it what cannot be read, and of too many the oldest ones. Leaves every other text as it is. Returns the
-- list to search.
function ns.openPlaces(saved)
  local places, texts, positions = {}, {}, {}
  if type(saved) ~= "table" then return places end
  for position in pairs(saved) do -- not ipairs, because a damaged list may have holes
    if type(position) == "number" then table.insert(positions, position) end
  end
  table.sort(positions)
  for _, position in ipairs(positions) do
    local place = readPlace(saved[position])
    if place then
      table.insert(places, place)
      table.insert(texts, saved[position])
    end
    saved[position] = nil
  end
  local kept = {}
  for index = math.max(#places - MOST_PLACES, 0) + 1, #places do
    table.insert(kept, places[index])
    table.insert(saved, texts[index])
  end
  return kept
end

-- Whether the two are so close together that they count as one. Each has continent, x and y.
function ns.isOneSpot(spot, other)
  return spot.continent == other.continent
    and (spot.x - other.x) ^ 2 + (spot.y - other.y) ^ 2 <= SPOT_YARDS ^ 2
end

-- Remembers a place, or brings the one that is there up to date.
-- saved: BaggregateDB.places, a table. places: what ns.openPlaces made of it. place: as described above
function ns.addPlace(saved, places, place)
  local added = readPlace(writePlace(place)) -- the same as after the next login, also in the last decimal
  if not added then return end
  for index = #places, 1, -1 do -- backwards, because the new spot can lie between two old ones
    local other = places[index]
    -- After a change of the game's language only the number tells that it is the same.
    local isSame = other.name == added.name or added.number ~= 0 and other.number == added.number
    if isSame and other.kind == added.kind and ns.isOneSpot(other, added) then
      if added.number == 0 then added.number = other.number end -- the game has hidden it this time
      table.remove(places, index)
      table.remove(saved, index)
    end
  end
  table.insert(places, added)
  table.insert(saved, writePlace(added))
  if #places > MOST_PLACES then
    table.remove(places, 1)
    table.remove(saved, 1)
  end
end

-- What the addon knows about herbs, ore and fishing pools: which picture of the cursor and which spell belongs to
-- which kind, the number in the game's name of an object, which nodes can give a rare find, when the rays of the light
-- beam may open, what is typical of a pool, and the list of the places where the player has gathered.
-- "Node" means a herb or a vein that can be gathered. The kinds are "herb" and "ore", and "pool" for a place only.
-- Pure Lua: no WoW globals here, so that all of it can be tested outside the game.
--
-- The numbers of nodes are facts, read from two public collections for this client that agree, both under MIT:
-- byWulf/wow-should-i-grab (tools/veins.txt, herbs.txt) and ATTWoWAddon/AllTheThings
-- (.contrib/.db/forever/professions/mining.lua). Those of the items from pools are from the research of another
-- addon, under MIT too: jPee2k/wow-addon__one-key-fishing (docs/research/fishing-pools-research.md, sections 2 and
-- 9.3). No text and no code of them is used here.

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

-- The pictures of the cursor over a herb and a vein, from the client's table LockType: "unable" is for those that are
-- too far away or too hard.
local KINDS_BY_CURSOR = { gatherherbs = "herb", unablegatherherbs = "herb", mine = "ore", unablemine = "ore" }

-- name: the path or the atlas of a picture of the cursor, such as "Interface\Cursor\Mine", "Cursor_Mine_64" or
-- "Crosshair_UnableGatherHerbs_32"
-- Returns the kind, nil for any other picture and for no name.
function ns.getKindByCursor(name)
  local word = type(name) == "string" and name:lower():match("[^\\/]+$")
  if not word then return end
  word = word:gsub("%.blp$", ""):gsub("_%d+$", ""):gsub("^cursor_", ""):gsub("^crosshair_", "")
  return KINDS_BY_CURSOR[word]
end

-- guid: the game's own name of an object, such as "GameObject-0-6783-1-5-1731-00004D2F6B"
-- Returns the number of its kind of object, here 1731, and nil for everything that is no object.
function ns.readObjectID(guid)
  return type(guid) == "string" and tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end

-- The nodes whose find is a part of the most expensive recipes, if the node is there for it or about 1 of 10 gives it.
-- Small Thorium Veins give no Arcane Crystal on this client. The chances are in research.md of mark-gathering-nodes,
-- "Nodes with something expensive in them".
local RARE_FINDS = {
  [176589] = true, -- Black Lotus
  [175404] = true, -- Rich Thorium Vein: Arcane Crystal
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

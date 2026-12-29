-- Asks the addon GatherMate2 which places of herbs, ore veins and schools of fish it knows in the zone of the
-- character, for the arrow to the beam and for the rings of the radar. The only file that asks it or asks the game
-- about it. It draws nothing and listens to nothing: whoever wants the places calls it.
--
-- Its places are only used while it runs. None of them is saved, and none counts as a place of the player. Its license
-- is not clear: its LICENSE.txt names the GPL, its TOC says "ARR", all rights reserved, and its data pack names none.
-- So nothing of it is in this addon but what it takes to ask: the names of three functions, its words for the three
-- kinds, and its numbers for four nodes. No code and no place.
--
-- Nothing in here raises an error, whatever GatherMate2 does. If a zone cannot be read as a whole, nothing of it
-- counts.

local _, ns = ...

local NAME = "GatherMate2" -- its folder, by which the game knows it, and its global table
local KINDS = { herb = "Herb Gathering", ore = "Mining", pool = "Fishing" } -- ours, and its word for each
-- The four nodes that can give a rare find, by its own numbers: Black Lotus, then Rich Thorium Vein, Ooze Covered Rich
-- Thorium Vein and Heavy Thorium Vein. By their names they would be found in one language only.
local RARE_FINDS = { herb = { [431] = true }, ore = { [215] = true, [212] = true, [4201] = true }, pool = {} }

local MAX_ERRORS = 5 -- as for TradeSkillMaster, until the next login or reload
local SECONDS_BETWEEN_READINGS = 60 -- nothing tells of a new place there

local NOTHING = {}
local errors = 0
-- The zone of the character and the one before, so that a way along their border does not read them again and again:
--   map: its number. readAt: when it was read last. places: from readZone, nil if that has not worked, and then
--   hasFailed is true
--   known: [kind][code] = place, all that were ever read there. What is still the same keeps its table, so that a
--     second reading leaves hardly anything behind.
local function newZone(map)
  return { map = map, known = { herb = {}, ore = {}, pool = {} } }
end
local zone, zoneBefore = newZone(), newZone()

local function isPlain(value, valueType)
  return type(value) == valueType and not issecretvalue(value)
end

-- Runs something that asks GatherMate2. Returns what it returned, nil after an error, and nil at once after too many.
local function try(act, ...)
  if errors >= MAX_ERRORS then return end
  local hasWorked, answer = pcall(act, ...)
  if hasWorked then return answer end
  errors = errors + 1
end

local function isRunning()
  local _, isLoaded = C_AddOns.IsAddOnLoaded(NAME) -- the first value is also true while it is still loading
  return isLoaded
end

-- Returns where a point of a map lies: the continent, the yards to the north and those to the west, as UnitPosition
-- has them. nil if the game does not know. right, down: from the upper left corner, 1 for the whole map
local function askCorner(map, right, down)
  local continent, spot = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(right, down))
  if isPlain(continent, "number") and type(spot) == "table" and isPlain(spot.x, "number") and isPlain(spot.y, "number")
  then
    return continent, spot.x, spot.y
  end
end

-- Returns the places of all three kinds in a zone, nil if something in the answers is not what we expect.
-- Each is { kind, continent, x, y, isRare, mateNumber }: isRare is missing for false, and mateNumber says which herb or
-- vein it is for GatherMate2. known: of this zone
local function readZone(map, known)
  local places = {}
  -- The corner at 1, 1 is said to be wrong on some maps, so the middle does for the scale.
  local continent, north, west = askCorner(map, 0, 0)
  local middleContinent, middleNorth, middleWest = askCorner(map, 0.5, 0.5)
  if not continent or middleContinent ~= continent then return places end
  local perDown, perRight = (middleNorth - north) * 2, (middleWest - west) * 2

  for kind, word in pairs(KINDS) do
    local step, state, first = GatherMate2:GetNodesForZone(map, word) -- without what the player has hidden there
    if not step then step, state = next, NOTHING end -- nothing known in this zone
    for code, number in step, state, first do -- code: what it has for the spot
      local place = known[kind][code]
      if not place or place.mateNumber ~= number then
        local right, down = GatherMate2:DecodeLoc(code)
        if not (isPlain(number, "number") and isPlain(right, "number") and isPlain(down, "number")) then return end
        place = nil
        if right >= 0 and right <= 1 and down >= 0 and down <= 1 then -- or else it is not on the map
          place = { kind = kind, continent = continent, x = north + down * perDown, y = west + right * perRight,
            isRare = RARE_FINDS[kind][number], mateNumber = number }
          known[kind][code] = place
        end
      end
      places[#places + 1] = place
    end
  end
  return places
end

local function askMap()
  local map = C_Map.GetBestMapForUnit("player")
  return isPlain(map, "number") and map or nil
end

-- Reads the zone of the character if it is another one or if the last time is a minute ago. That is rarely, so this can
-- be called as often as needed, but not in every frame.
local function follow()
  local map = try(askMap)
  if map ~= zone.map then
    zone, zoneBefore = zoneBefore, zone
    if map ~= zone.map then zone = newZone(map) end
  end
  if not map or zone.readAt and GetTime() - zone.readAt < SECONDS_BETWEEN_READINGS then return end
  zone.readAt = GetTime()
  local countBefore = errors
  local places = try(readZone, map, zone.known)
  if not places and errors == countBefore then errors = errors + 1 end -- an odd answer counts as an error too
  zone.places, zone.hasFailed = places, not places
end

-- Returns the places that it knows in this zone, an empty list without it. Only for reading, and it can be another list
-- each time. Not for every frame, see follow.
function ns.getMatePlaces()
  if not isRunning() or errors >= MAX_ERRORS then return NOTHING end
  follow()
  return zone.places or NOTHING
end

-- Returns nil if GatherMate2 does not run, "works", or "failed" while it cannot be read.
function ns.getMateState()
  if not isRunning() then return end
  local errorsBefore = errors
  ns.getMatePlaces()
  return (errors > errorsBefore or errors >= MAX_ERRORS or zone.hasFailed) and "failed" or "works"
end

local function askNumber(kind, name)
  return GatherMate2:GetIDForNode(KINDS[kind], name)
end

-- Returns its number for a herb or a vein, by the name that the game gives to it. Versions of a herb have the same one.
-- nil if it does not know the name, for a node without one, and without GatherMate2.
function ns.getMateNumber(kind, name)
  local number = name and isRunning() and try(askNumber, kind, name)
  return isPlain(number, "number") and number or nil
end

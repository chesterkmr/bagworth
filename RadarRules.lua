-- The rules of the radar, which is the game's own minimap, large around the character: which of the remembered places
-- have a ring on it and where a ring stands, when the radar may be open, which note the options show beside its
-- switch, and which line comes into the chat.
-- Pure Lua: no WoW globals here, so that all of it can be tested outside the game.

local _, ns = ...

-- Width and height of the map while it is the radar, in units of a screen that is 768 high
ns.RADAR_SIZE = 560

-- The rings

local NEAREST, FARTHEST = 15, 180 -- yards. Nearer the beam takes over, and further nobody has seen a dot of the game
local MOST_RINGS = 40

local candidates, rareOnes = {}, {} -- filled anew each time, so that no table is left over
local hereX, hereY -- where the character is, for getDistance

-- Squared, which is enough to compare
local function getDistance(place)
  return (place.x - hereX) ^ 2 + (place.y - hereY) ^ 2
end

local function isNearer(place, other)
  return getDistance(place) < getDistance(other)
end

local function isOneSpotWith(place, others)
  for _, other in ipairs(others) do
    if ns.isOneSpot(place, other) then return true end
  end
  return false
end

-- Takes everything behind the first ones out of a list.
local function shorten(list, count)
  for index = #list, count + 1, -1 do list[index] = nil end
end

-- Which places get a ring, the nearest first. places: the list to search, see Gathering.lua
-- x, y, continent: where the character is, as in a place, all nil if the game does not tell
-- kinds: [kind] = true for what is tracked
-- rings: a list that gets the places. It is the same one each time, and what it held before goes.
function ns.chooseRings(places, x, y, continent, kinds, rings)
  hereX, hereY = x, y
  local found, rare = 0, 0
  for _, place in ipairs(places) do
    if place.continent == continent and kinds[place.kind] then -- no continent, no place
      local distance = getDistance(place)
      if distance >= NEAREST ^ 2 and distance <= FARTHEST ^ 2 then
        found = found + 1
        candidates[found] = place
        if ns.hasRareFind(place.number) then
          rare = rare + 1
          rareOnes[rare] = place
        end
      end
    end
  end
  shorten(candidates, found)
  shorten(rareOnes, rare)
  table.sort(candidates, isNearer)

  -- One spot has one ring: for a rare find if there is one, or else for the nearest.
  shorten(rings, 0)
  for _, place in ipairs(candidates) do
    if #rings == MOST_RINGS then break end
    if not isOneSpotWith(place, rings) and (ns.hasRareFind(place.number) or not isOneSpotWith(place, rareOnes)) then
      table.insert(rings, place)
    end
  end
end

-- Where the ring of a place stands on the radar: how far right of its middle and how far above it, in units of a screen
-- that is 768 high. Returns nothing for a place beyond the edge of the map. It runs in each frame for each ring, so it
-- makes no table and no text.
-- x, y: where the character is. In the game x grows to the north and y to the west.
-- cosine, sine: of the direction in which it looks, against the clock from north. Up on the radar is where it looks.
-- For a map that does not turn they are those of 0.
-- radius: how many yards the map shows from its middle to its edge
function ns.getRingSpot(place, x, y, cosine, sine, radius)
  local north, west = place.x - x, place.y - y
  if north * north + west * west > radius * radius then return end
  local unitsPerYard = ns.RADAR_SIZE / 2 / radius
  return (sine * north - cosine * west) * unitsPerYard, (cosine * north + sine * west) * unitsPerYard
end

-- When the radar is open. facts, the same for all three functions, each true or false if nothing else is said:
--   isOn: the switch. hasSkill: whether the character has Herbalism, Mining or Fishing
--   isTracking: whether Find Herbs, Find Minerals or Find Fish is on
--   isFighting, and calmSeconds: a number, how long ago the last fight ended, nil for none since the login
--   isResting: in a town or an inn. isOutside: whether the game has told the zone, and it is an open one
--   isDead: also as a ghost. isLoading: during a loading screen and shortly after it
--   isEditing: Edit Mode is open. hasGamepad: the game's interface for gamepads is on
--   map: whose the minimap is, "home", "ours", "foreign" or "denied", from ns.readMap
--   isBroken: after an error of ours, until the next login or reload
--   wasOpen: only for ns.getRadarLine, whether the radar was open before the key or the command
--   places: only for ns.getRadarNote, how many are remembered, a number

local CALM_SECONDS = 2 -- so that the radar does not flicker between two enemies

local function isFightOver(facts)
  return not facts.isFighting and (not facts.calmSeconds or facts.calmSeconds >= CALM_SECONDS)
end

local function isInOpenLand(facts)
  return facts.isOutside and not facts.isResting
end

function ns.mayRadarOpen(facts)
  return facts.isOn and facts.hasSkill and facts.isTracking and isFightOver(facts) and isInOpenLand(facts)
    and not (facts.isDead or facts.isLoading or facts.isEditing or facts.hasGamepad or facts.isBroken)
    and facts.map ~= "foreign" and facts.map ~= "denied"
end

-- The note beside the switch, as a word for the first that applies: "noSkill", and then the switch is gray, "broken"
-- after an error of ours, "gamepad" with that interface, "denied" if another addon has not let go of the minimap,
-- "foreign" while one has it, "notTracking", "noPlaces", or "places" for how many are remembered.
function ns.getRadarNote(facts)
  if not facts.hasSkill then return "noSkill" end
  if facts.isBroken then return "broken" end
  if facts.hasGamepad then return "gamepad" end
  if facts.isOn and facts.map == "denied" then return "denied" end
  if facts.isOn and facts.map == "foreign" then return "foreign" end
  if facts.isOn and not facts.isTracking then return "notTracking" end
  return facts.places == 0 and "noPlaces" or "places"
end

-- What the chat says after the key or the command, as a word for the first that applies, and nil for nothing: the radar
-- has opened or closed, or it waits for something that has no line. "off": the player has turned it off while it was
-- closed, which nothing else would show. All other words say why it does not open at once.
function ns.getRadarLine(facts)
  if not facts.isOn then return not facts.wasOpen and "off" or nil end
  if facts.isBroken then return "broken" end -- first, because after an error the other facts can be old
  if not facts.hasSkill then return "noSkill" end
  if facts.hasGamepad then return "gamepad" end
  if not isFightOver(facts) then return "fight" end
  if not isInOpenLand(facts) then return "inside" end
  if facts.map == "denied" then return "denied" end
  if facts.map == "foreign" then return "foreign" end
  if not facts.isTracking then return "notTracking" end
end

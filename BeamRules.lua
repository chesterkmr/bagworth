-- The rules of the light beam: what its second line says about the skill, whether a node is too hard, which colors it
-- can have, and which arrow helps to find it.
-- Pure Lua: no WoW globals here, so that all of it can be tested outside the game.

local _, ns = ...

-- The skill

local ORANGE, YELLOW = { r = 1, g = 0.5, b = 0.25 }, { r = 1, g = 1, b = 0 }
local GREEN = { r = 0.25, g = 0.75, b = 0.25 }
-- How far above the needed skill a point gets less likely, and from where on there is none
local YELLOW_FROM, GREEN_FROM, NONE_FROM = 25, { herb = 65, ore = 50 }, 100

-- What the skill of the character means for a herb or a vein.
-- kind: "herb" or "ore". needed: the skill that it needs, nil if not known. skill: from ns.getSkill, nil if not known
-- Returns nil if one of the two is not known. Otherwise the line for the beam, whether the node is too hard, and the
-- color of the small arrow, which says that a point is possible, nil for no arrow.
-- What can be gathered goes by the skill with its bonus, and the color by the skill alone.
function ns.judgeSkill(kind, needed, skill)
  if not needed or not skill then return end
  if skill.total < needed then
    return ("Needs %s %d, you have %d"):format(skill.name, needed, skill.total), true
  end
  local above, color = skill.rank - needed, ORANGE
  if skill.isAtMaximum or above >= NONE_FROM then
    color = nil
  elseif above >= GREEN_FROM[kind] then
    color = GREEN
  elseif above >= YELLOW_FROM then
    color = YELLOW
  end
  return ("%s %d, needs %d"):format(skill.name, skill.total, needed), false, color
end

-- The color. Each part is from 0 to 1.

local LEAST_BRIGHTNESS = 0.45
local LEAST_COLOR = 0.2 -- below it a color looks like the gray of what is too hard

-- Mixes a color that is too dark with white, just enough for a light.
-- Returns red, green and blue, and whether the result is close to gray.
function ns.fitColor(red, green, blue)
  local brightness = 0.21 * red + 0.72 * green + 0.07 * blue
  if brightness < LEAST_BRIGHTNESS then
    local white = (LEAST_BRIGHTNESS - brightness) / (1 - brightness)
    red, green, blue = red + (1 - red) * white, green + (1 - green) * white, blue + (1 - blue) * white
  end
  return red, green, blue, math.max(red, green, blue) - math.min(red, green, blue) < LEAST_COLOR
end

-- The arrow

local ARROW_SECONDS = 10
local NEAREST_YARDS = 8 -- nearer, a place where the character stood once says too little about where the node is

-- Whether no arrow can come any more, wherever the character goes. facts: see below
function ns.isArrowOver(facts)
  return facts.isTooHard or facts.isGathering or facts.seconds >= ARROW_SECONDS
end

-- Which arrow is there beside the character: "place", which points toward a place, "behind", which says that the node
-- is behind the camera, or nil. It runs in every frame while there can be one, so it makes no table and no text.
-- facts: seconds since the beam came or the node got behind the camera last
--   isTooHard: the character cannot gather the node. isGathering: the player has begun to
--   yards: to the one place where the node can be, nil if none is known. isBehind: the node is behind the camera
function ns.chooseArrow(facts)
  if ns.isArrowOver(facts) then return end
  if facts.yards and facts.yards >= NEAREST_YARDS then return "place" end
  return facts.isBehind and "behind" or nil
end

local SEARCH_YARDS = 20 -- from the character. The game picks a node from about 15, and a place can lie behind it

local found = {} -- the places where the node can be, filled anew each time

local function isNear(place, x, y, continent)
  return place.continent == continent and (place.x - x) ^ 2 + (place.y - y) ^ 2 <= SEARCH_YARDS ^ 2
end

-- Whether the player has just gathered something of the same kind there, so that very likely nothing is there now.
local function isTaken(place, taken)
  for _, spot in ipairs(taken) do
    if spot.kind == place.kind and ns.isOneSpot(spot, place) then return true end
  end
  return false
end

-- Returns the one place where the node of the beam very likely is, nil if none is known or if there are several.
-- Places are one spot if each of them is within 10 yards of all others. Not for every frame: it goes over all places.
-- places: those of the player, see Gathering.lua. The one that was saved last counts
-- others: a second list, whose places count only without one of the player: { kind, mateNumber, continent, x, y }
-- taken: where the player has gathered lately, see ns.getTakenSpots. What is known within 10 yards does not count
-- node: { kind, number, name }, as from ns.readNode, and for the second list with mateNumber, nil if there is none
-- x, y, continent: where the character is
function ns.findSpot(places, others, taken, node, x, y, continent)
  for index = #found, 1, -1 do found[index] = nil end
  for _, place in ipairs(others) do
    if place.kind == node.kind and place.mateNumber == node.mateNumber and isNear(place, x, y, continent)
      and not isTaken(place, taken) then
      table.insert(found, place)
    end
  end
  for _, place in ipairs(places) do
    -- One kind can have several numbers, and after a change of the game's language only the number is the same.
    local isSame = place.name == node.name or place.number ~= 0 and place.number == node.number
    if isSame and place.kind == node.kind and isNear(place, x, y, continent) and not isTaken(place, taken) then
      table.insert(found, place)
    end
  end
  for index, place in ipairs(found) do
    for other = index + 1, #found do
      if not ns.isOneSpot(place, found[other]) then return end
    end
  end
  return found[#found]
end

-- The way from the character to a place. It runs in every frame, so it makes no table.
-- x, y, direction: of the character, as for ns.getRingSpot
-- Returns the yards, and the angle on the screen: 0 is right, and it counts against the clock. Up is where it looks.
function ns.getWay(place, x, y, direction)
  local north, west = place.x - x, place.y - y
  local cosine, sine = math.cos(direction), math.sin(direction)
  return math.sqrt(north * north + west * west),
    math.atan2(cosine * north + sine * west, sine * north - cosine * west)
end

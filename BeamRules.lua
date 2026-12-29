-- The rules of the light beam: what its second line says about the skill, whether a node is too hard, and which colors
-- it can have.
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

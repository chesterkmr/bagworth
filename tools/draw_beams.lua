-- Draws the pictures of the light beam and of the radar, because the client has no fitting art: images/Beam.tga,
-- images/BeamRay.tga, images/BeamArrow.tga and images/RadarRing.tga. Change this file and never the pictures, then run
-- from the repo root:
--   luajit tools/draw_beams.lua write
-- Without the word "write" it only returns its functions, one for each picture, for tests/images_test.lua and
-- tests/toc_test.lua. This file is not in the zip. The game shows a new picture only after a restart.
-- The shapes come from mockup.html, the strengths from build-sheet.md of the change mark-gathering-nodes, and the arrow
-- from both of add-skill-to-beam.

-- How strong a light is from top (0) to foot (1): place, strength, and between two places in proportion.
-- The column. How far it reaches is in Beams.lua, so change them together. Its lower part lies in front of the node, so
-- it is faint there, and it ends in nothing, or the foot would be a hard edge.
local COLUMN_STRENGTHS = {
  { 0, 0 }, { 0.28, 0.55 }, { 0.5, 1 }, { 0.62, 0.85 }, { 0.7, 0.5 }, { 0.83, 0.32 }, { 0.91, 0.13 }, { 1, 0 },
}
-- The rays. Their foot lies towards the sign or the ring on the radar, which covers it.
local RAY_STRENGTHS = { { 0, 0 }, { 0.4, 0.55 }, { 0.68, 1 }, { 0.8, 0.85 }, { 1, 0.14 } }

-- From 0 to 1 to a byte. The tiny addition lifts what lies between two bytes, such as a half, to the upper one on every
-- computer, although their last digits can differ.
local function toByte(value)
  return math.floor(value * 255 + 0.5 + 1e-6)
end

-- An uncompressed TGA of 32 bits with the upper left point first, which its last two numbers say: 32 bits for a point,
-- and 8 of them alpha (8) with the rows from top to bottom (32).
-- getPoint(column, row), both from 0, returns red, green, blue and alpha from 0 to 1.
local function drawPicture(width, height, getPoint)
  local parts = { string.char(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, width % 256, math.floor(width / 256),
    height % 256, math.floor(height / 256), 32, 8 + 32) }
  for row = 0, height - 1 do
    for column = 0, width - 1 do
      local red, green, blue, alpha = getPoint(column, row)
      table.insert(parts, string.char(toByte(blue), toByte(green), toByte(red), toByte(alpha)))
    end
  end
  return table.concat(parts)
end

-- The lights

local LIGHT_WIDTH, LIGHT_HEIGHT = 64, 256

local function getStrength(strengths, place)
  for i = 2, #strengths do
    local above, below = strengths[i - 1], strengths[i]
    if place <= below[1] then
      return above[2] + (below[2] - above[2]) * (place - above[1]) / (below[1] - above[1])
    end
  end
end

-- How strong it is from its middle (0) to its edge (1). It ends at exactly 0: whatever is left at the edge of a picture
-- shows as a line once it is stretched or turned.
local function bell(distance)
  local rest = 1 - distance * distance
  return rest * math.sqrt(rest)
end

-- White, so that the addon can give it any color
local function drawLight(strengths)
  return drawPicture(LIGHT_WIDTH, LIGHT_HEIGHT, function(column, row)
    local distance = math.abs(column / (LIGHT_WIDTH - 1) * 2 - 1)
    return 1, 1, 1, bell(distance) * getStrength(strengths, row / (LIGHT_HEIGHT - 1))
  end)
end

-- The shapes

local SHAPE_SIZE = 64 -- of the pictures, in points
local SAMPLES = 8 -- in each point across and down, for soft edges

-- getColor(x, y) returns gray and alpha at a place, in units from the middle, to the right and down.
local function drawShape(pointsPerUnit, getColor)
  return drawPicture(SHAPE_SIZE, SHAPE_SIZE, function(column, row)
    local gray, alpha = 0, 0 -- the gray times its alpha, until the end
    for i = 0, SAMPLES * SAMPLES - 1 do
      local x = (column + (i % SAMPLES + 0.5) / SAMPLES - SHAPE_SIZE / 2) / pointsPerUnit
      local y = (row + (math.floor(i / SAMPLES) + 0.5) / SAMPLES - SHAPE_SIZE / 2) / pointsPerUnit
      local g, a = getColor(x, y)
      gray, alpha = gray + g * a, alpha + a
    end
    if alpha == 0 then return 0, 0, 0, 0 end -- black like the edge beside it, or a light seam would show there
    gray = gray / alpha
    return gray, gray, gray, alpha / (SAMPLES * SAMPLES)
  end)
end

-- The ring on the radar around a place, 32 by 32 units: a dark hole in which a dot of the game shines. circles: what
-- lies in each other, from below to above, in units: its radius, how thick its line is, without one it is filled, then
-- gray and alpha
local CIRCLES = { { 13, nil, 0, 0.55 }, { 13, 5, 0, 0.7 }, { 13, 2, 0.8, 1 } }

local function isOnCircle(distance, circle)
  local radius, half = circle[1], (circle[2] or 0) / 2
  return distance < radius + half and not (circle[2] and distance < radius - half)
end

local function getRingColor(x, y)
  local distance = math.sqrt(x * x + y * y)
  local gray, alpha = 0, 0 -- the gray times its alpha, until the end
  for _, circle in ipairs(CIRCLES) do
    if isOnCircle(distance, circle) then
      local over, rest = circle[4], 1 - circle[4]
      gray, alpha = circle[3] * over + gray * rest, over + alpha * rest
    end
  end
  return alpha > 0 and gray / alpha or 0, alpha
end

-- The arrow to the beam, which points up: a white head in a black one. Each is a list of corners, to the right and up.
-- The picture is 36 by 36 units, because the farthest corners are 17 from the middle, and nothing of them may be cut
-- off when the game turns it.
local ARROW_UNITS = 36
local EDGE_OF_ARROW, EDGE_ALPHA = { { 0, 17 }, { 12, -12 }, { 0, -5.5 }, { -12, -12 } }, 0.8
local HEAD_OF_ARROW = { { 0, 13.5 }, { 8.8, -9.5 }, { 0, -4 }, { -8.8, -9.5 } }

-- By how many of its sides lie to the right of the place
local function isInside(corners, x, y)
  local isIn = false
  for i, corner in ipairs(corners) do
    local other = corners[i % #corners + 1]
    if (corner[2] > y) ~= (other[2] > y)
      and x < corner[1] + (other[1] - corner[1]) * (y - corner[2]) / (other[2] - corner[2]) then
      isIn = not isIn
    end
  end
  return isIn
end

local function getArrowColor(x, y)
  if isInside(HEAD_OF_ARROW, x, -y) then return 1, 1 end
  return 0, isInside(EDGE_OF_ARROW, x, -y) and EDGE_ALPHA or 0
end

local pictures = {
  Beam = function() return drawLight(COLUMN_STRENGTHS) end,
  BeamRay = function() return drawLight(RAY_STRENGTHS) end,
  BeamArrow = function() return drawShape(SHAPE_SIZE / ARROW_UNITS, getArrowColor) end,
  RadarRing = function() return drawShape(2, getRingColor) end,
}

if ... == "write" then
  for name, draw in pairs(pictures) do
    local file = assert(io.open("images/" .. name .. ".tga", "wb"))
    file:write(draw())
    file:close()
  end
end

return pictures

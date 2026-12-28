-- Draws the three pictures of the light beams, because the client has no fitting art: images/Beam.tga,
-- images/BeamHollow.tga and images/BeamRing.tga. Change this file and never the pictures, then run from the repo root:
--   luajit tools/draw_beams.lua write
-- Without the word "write" it only returns its functions, one for each picture, for tests/images_test.lua and
-- tests/toc_test.lua. This file is not in the zip. The game shows a new picture only after a restart.
-- The shapes come from mockup.html, the strengths from build-sheet.md of the change mark-gathering-nodes.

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

-- The columns

local COLUMN_WIDTH, COLUMN_HEIGHT = 64, 256

-- How strong a column is from top (0) to foot (1): place, strength, and between two places in proportion
local RISING = { { 0, 0 }, { 0.4, 0.55 }, { 0.68, 1 }, { 0.8, 0.85 }, { 1, 0.14 } }
local HANGING = { { 0, 1 }, { 0.5, 0.85 }, { 0.82, 0.35 }, { 1, 0 } }

local function getStrength(stops, place)
  for i = 2, #stops do
    local above, below = stops[i - 1], stops[i]
    if place <= below[1] then
      return above[2] + (below[2] - above[2]) * (place - above[1]) / (below[1] - above[1])
    end
  end
end

-- How strong a column is from its middle (0) to its edge (1). Both end at exactly 0: whatever is left at the edge of a
-- picture shows as a line once it is stretched or turned.
local function bell(distance)
  local rest = 1 - distance * distance
  return rest * math.sqrt(rest)
end

local RAIL, RAIL_WIDTH = 0.74, 0.17 -- where the bright line stands, and how soft it is

local function getRail(distance)
  return math.exp(-((distance - RAIL) / RAIL_WIDTH) ^ 2)
end

local function rails(distance)
  if distance < RAIL then return math.min(1, getRail(distance) + 0.1) end
  -- The mockup leaves a tenth at the edge. Here that is taken off, little by little from the line on.
  return (getRail(distance) - getRail(1)) / (1 - getRail(1))
end

-- White, so that the addon can give it any color
local function drawColumn(profile, stops)
  return drawPicture(COLUMN_WIDTH, COLUMN_HEIGHT, function(column, row)
    local distance = math.abs(column / (COLUMN_WIDTH - 1) * 2 - 1)
    return 1, 1, 1, profile(distance) * getStrength(stops, row / (COLUMN_HEIGHT - 1))
  end)
end

-- The ring

local RING_WIDTH, RING_HEIGHT = 128, 64
local POINTS_PER_UNIT = 1.6 -- so the whole picture is 80 by 40 units in the game, and the gold line in it 68 by 24
local SAMPLES = 8 -- in each point across and down, for soft edges

-- What lies in each other, from below to above, in units: half the width and half the height of an oval, how thick its
-- line is, without one it is filled, then red, green, blue and alpha. Gold is NORMAL_FONT_COLOR.
local OVALS = {
  { 36, 13, 6, 0, 0, 0, 0.5 },
  { 33, 11.5, nil, 1, 0.82, 0, 0.16 },
  { 34, 12, 3, 1, 0.82, 0, 1 },
  { 34, 12, 1.2, 1, 1, 1, 0.85 },
}

local function isInOval(x, y, halfWidth, halfHeight)
  return (x / halfWidth) ^ 2 + (y / halfHeight) ^ 2 < 1
end

local function isOnOval(x, y, oval)
  local halfWidth, halfHeight, half = oval[1], oval[2], (oval[3] or 0) / 2
  return isInOval(x, y, halfWidth + half, halfHeight + half)
    and not (oval[3] and isInOval(x, y, halfWidth - half, halfHeight - half))
end

local function getRingPoint(column, row)
  local red, green, blue, alpha = 0, 0, 0, 0 -- the colors times their alpha, until the end
  for i = 0, SAMPLES * SAMPLES - 1 do
    local x = (column + (i % SAMPLES + 0.5) / SAMPLES - RING_WIDTH / 2) / POINTS_PER_UNIT
    local y = (row + (math.floor(i / SAMPLES) + 0.5) / SAMPLES - RING_HEIGHT / 2) / POINTS_PER_UNIT
    local r, g, b, a = 0, 0, 0, 0
    for _, oval in ipairs(OVALS) do
      if isOnOval(x, y, oval) then
        local over, rest = oval[7], 1 - oval[7]
        r, g, b, a = oval[4] * over + r * rest, oval[5] * over + g * rest, oval[6] * over + b * rest, over + a * rest
      end
    end
    red, green, blue, alpha = red + r, green + g, blue + b, alpha + a
  end
  if alpha == 0 then return 0, 0, 0, 0 end -- black like the edge beside it, or a light seam would show there
  return red / alpha, green / alpha, blue / alpha, alpha / (SAMPLES * SAMPLES)
end

local pictures = {
  Beam = function() return drawColumn(bell, RISING) end,
  BeamHollow = function() return drawColumn(rails, HANGING) end,
  BeamRing = function() return drawPicture(RING_WIDTH, RING_HEIGHT, getRingPoint) end,
}

if ... == "write" then
  for name, draw in pairs(pictures) do
    local file = assert(io.open("images/" .. name .. ".tga", "wb"))
    file:write(draw())
    file:close()
  end
end

return pictures

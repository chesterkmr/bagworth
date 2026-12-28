-- Draws the three pictures of the light beam and of the radar, because the client has no fitting art: images/Beam.tga,
-- images/BeamRing.tga and images/RadarRing.tga. Change this file and never the pictures, then run from the repo root:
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

-- The column

local COLUMN_WIDTH, COLUMN_HEIGHT = 64, 256

-- How strong it is from top (0) to foot (1): place, strength, and between two places in proportion
local STRENGTHS = { { 0, 0 }, { 0.4, 0.55 }, { 0.68, 1 }, { 0.8, 0.85 }, { 1, 0.14 } }

local function getStrength(place)
  for i = 2, #STRENGTHS do
    local above, below = STRENGTHS[i - 1], STRENGTHS[i]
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
local function drawColumn()
  return drawPicture(COLUMN_WIDTH, COLUMN_HEIGHT, function(column, row)
    local distance = math.abs(column / (COLUMN_WIDTH - 1) * 2 - 1)
    return 1, 1, 1, bell(distance) * getStrength(row / (COLUMN_HEIGHT - 1))
  end)
end

-- The rings

local SAMPLES = 8 -- in each point across and down, for soft edges

-- Each with its size in points, and how many of them are one unit in the game. ovals: what lies in each other, from
-- below to above, in units: half the width and half the height of an oval, how thick its line is, without one it is
-- filled, then red, green, blue and alpha.
local GROUND_RING = { -- on the ground around a plant, 80 by 40 units, and the gold line in it 68 by 24
  width = 128, height = 64, pointsPerUnit = 1.6,
  ovals = { -- gold is NORMAL_FONT_COLOR
    { 36, 13, 6, 0, 0, 0, 0.5 },
    { 33, 11.5, nil, 1, 0.82, 0, 0.16 },
    { 34, 12, 3, 1, 0.82, 0, 1 },
    { 34, 12, 1.2, 1, 1, 1, 0.85 },
  },
}
local PLACE_RING = { -- on the radar around a place, 32 by 32 units: a dark hole in which a dot of the game shines
  width = 64, height = 64, pointsPerUnit = 2,
  ovals = {
    { 13, 13, nil, 0, 0, 0, 0.55 },
    { 13, 13, 5, 0, 0, 0, 0.7 },
    { 13, 13, 2, 0.8, 0.8, 0.8, 1 },
  },
}

local function isInOval(x, y, halfWidth, halfHeight)
  return (x / halfWidth) ^ 2 + (y / halfHeight) ^ 2 < 1
end

local function isOnOval(x, y, oval)
  local halfWidth, halfHeight, half = oval[1], oval[2], (oval[3] or 0) / 2
  return isInOval(x, y, halfWidth + half, halfHeight + half)
    and not (oval[3] and isInOval(x, y, halfWidth - half, halfHeight - half))
end

local function getRingPoint(ring, column, row)
  local red, green, blue, alpha = 0, 0, 0, 0 -- the colors times their alpha, until the end
  for i = 0, SAMPLES * SAMPLES - 1 do
    local x = (column + (i % SAMPLES + 0.5) / SAMPLES - ring.width / 2) / ring.pointsPerUnit
    local y = (row + (math.floor(i / SAMPLES) + 0.5) / SAMPLES - ring.height / 2) / ring.pointsPerUnit
    local r, g, b, a = 0, 0, 0, 0
    for _, oval in ipairs(ring.ovals) do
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

local function drawRing(ring)
  return drawPicture(ring.width, ring.height, function(column, row) return getRingPoint(ring, column, row) end)
end

local pictures = {
  Beam = drawColumn,
  BeamRing = function() return drawRing(GROUND_RING) end,
  RadarRing = function() return drawRing(PLACE_RING) end,
}

if ... == "write" then
  for name, draw in pairs(pictures) do
    local file = assert(io.open("images/" .. name .. ".tga", "wb"))
    file:write(draw())
    file:close()
  end
end

return pictures

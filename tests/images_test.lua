-- Run from the repo root: luajit tests/images_test.lua
-- Checks the pictures in images/: that the game can load them, that they are what tools/draw_beams.lua draws now, how
-- strong the column and the rays are from top to foot, the colors of the ring on the radar from its middle outward, the
-- shape of the arrow, and that nothing is cut off at an edge.
-- Sizes and strengths are written out here from build-sheet.md of the change mark-gathering-nodes, "Parts of the radar"
-- and "The full beam", and the arrow from that of add-skill-to-beam. Never take one from the script: a wrong number
-- there has to be found here.

local HEADER_LENGTH, POINT_LENGTH = 18, 4

local PICTURES = {
  Beam = {
    width = 64, height = 256, emptyRows = { "top", "bottom" },
    strengths = { [0] = 0, [28] = 0.55, [50] = 1, [62] = 0.85, [70] = 0.5, [83] = 0.32, [91] = 0.13, [100] = 0 },
  },
  BeamRay = {
    width = 64, height = 256, strengths = { [0] = 0, [40] = 0.55, [68] = 1, [80] = 0.85, [100] = 0.14 },
    emptyRows = { "top" },
  },
  -- colors: units from the middle, where two points are one unit, gray and alpha. The hole is black at 0.55 and ends
  -- below the line. The edge, black at 0.7, is 5 wide and lies over the hole, and the line of 2 over both.
  RadarRing = {
    width = 64, height = 64, strengths = {}, emptyRows = { "top", "bottom" },
    colors = {
      { 0.25, 0, 0.55 }, { 5.25, 0, 0.55 }, { 9.75, 0, 0.55 }, { 11.25, 0, 0.55 + 0.45 * 0.7 }, { 12.25, 0.8, 1 },
      { 13.75, 0.8, 1 }, { 14.75, 0, 0.7 }, { 15.75, 0, 0 },
    },
  },
}

-- The arrow: 36 units in 64 points. points: units to the right of the middle and above it, gray and alpha. The head
-- reaches from 13.5 above the middle to 9.5 below it and is notched below. Its edge reaches from 17 to -12.
PICTURES.BeamArrow = {
  width = 64, height = 64, strengths = {}, emptyRows = { "top", "bottom" }, unitsAcross = 36, farthest = 17,
  points = {
    { 0, 11, 1, 1 }, { 0, 0, 1, 1 }, { 0, -3, 1, 1 }, { 3, 1, 1, 1 }, { 6.5, -6.5, 1, 1 }, -- white
    { 0, 15, 0, 0.8 }, { 5.5, 1.5, 0, 0.8 }, { 10.5, -10.5, 0, 0.8 }, { 0, -4.75, 0, 0.8 }, -- black
    { 0, -8, 0, 0 }, { 0, -11, 0, 0 }, { 6, 8, 0, 0 }, { 13.5, 0, 0, 0 }, { 0, -15, 0, 0 }, -- nothing
  },
}

local drawings = dofile("tools/draw_beams.lua")

for name, picture in pairs(PICTURES) do
  local width, height = picture.width, picture.height
  local file = assert(io.open("images/" .. name .. ".tga", "rb"))
  local data = file:read("*a")
  file:close()

  -- No text, no list of colors, kind 2 (every point with its own color), five numbers that stay 0, the size with the
  -- lower byte first, 32 bits for each point, and 40: 8 of them are alpha, and the upper left point comes first
  local header = string.char(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, width % 256, math.floor(width / 256),
    height % 256, math.floor(height / 256), 32, 40)
  assert(data:sub(1, HEADER_LENGTH) == header, name .. ": wrong header")
  local length = HEADER_LENGTH + width * height * POINT_LENGTH
  assert(#data == length, ("%s: expected %d bytes, got %d"):format(name, length, #data))
  assert(data == drawings[name](), name .. ": not what the script draws. Run luajit tools/draw_beams.lua write")

  -- column and row from 0
  local function getAlpha(column, row)
    return data:byte(HEADER_LENGTH + (row * width + column) * POINT_LENGTH + 4)
  end

  local function getStrongest(row)
    local strongest = 0
    for column = 0, width - 1 do
      strongest = math.max(strongest, getAlpha(column, row))
    end
    return strongest
  end

  for percent, strength in pairs(picture.strengths) do
    local actual = getStrongest(math.floor(percent / 100 * (height - 1) + 0.5)) / 255
    assert(math.abs(actual - strength) < 0.01,
      ("%s: at %d%% expected %.2f, got %.3f"):format(name, percent, strength, actual))
  end

  if picture.colors then
    -- As four bytes: blue, green, red and alpha
    local function getPoint(column, row)
      local from = HEADER_LENGTH + (row * width + column) * POINT_LENGTH
      return data:sub(from + 1, from + POINT_LENGTH)
    end
    for _, color in ipairs(picture.colors) do
      local units, gray, alpha = unpack(color)
      local blue, green, red, actual = getPoint(width / 2 + math.floor(units * 2), height / 2):byte(1, 4)
      for part, pair in pairs({ blue = { blue, gray }, green = { green, gray }, red = { red, gray },
        alpha = { actual, alpha } }) do
        assert(math.abs(pair[1] / 255 - pair[2]) < 0.01, ("%s: %s at %g units from the middle: expected %.2f, got %.3f")
          :format(name, part, units, pair[2], pair[1] / 255))
      end
    end
    for row = 0, height - 1 do
      for column = 0, width - 1 do
        assert(getPoint(column, row) == getPoint(height - 1 - row, column),
          ("%s: another picture after a quarter turn, column %d, row %d"):format(name, column, row))
      end
    end
  end

  if picture.points then
    local function getColor(column, row)
      local from = HEADER_LENGTH + (row * width + column) * POINT_LENGTH
      local blue, green, red, alpha = data:byte(from + 1, from + 4)
      return blue, green, red, alpha
    end
    local perUnit, middle = width / picture.unitsAcross, width / 2
    for _, point in ipairs(picture.points) do
      for _, side in ipairs({ 1, -1 }) do -- the same on both sides
        local x, y, gray, alpha = point[1] * side, point[2], point[3], point[4]
        local blue, green, red, actual = getColor(math.floor(middle + x * perUnit), math.floor(middle - y * perUnit))
        for _, part in ipairs({ blue, green, red }) do
          assert(math.abs(part / 255 - gray) < 0.01, ("%s: gray at %g %g: %g"):format(name, x, y, part / 255))
        end
        assert(math.abs(actual / 255 - alpha) < 0.01, ("%s: alpha at %g %g: %g"):format(name, x, y, actual / 255))
      end
    end
    for row = 0, height - 1 do
      for column = 0, width - 1 do
        local _, _, _, alpha = getColor(column, row)
        local _, _, _, other = getColor(width - 1 - column, row)
        assert(alpha == other, ("%s: another alpha on the other side, column %d, row %d"):format(name, column, row))
        -- Turned, a point as far out as this one has to be in the picture still. One point more for the soft edge
        local distance = math.sqrt((column + 0.5 - middle) ^ 2 + (row + 0.5 - middle) ^ 2)
        assert(alpha == 0 or distance <= picture.farthest * perUnit + 1 and distance < middle,
          ("%s: cut off when it is turned, column %d, row %d"):format(name, column, row))
      end
    end
  end

  for row = 0, height - 1 do
    assert(getAlpha(0, row) == 0 and getAlpha(width - 1, row) == 0,
      ("%s: a visible point at the left or right edge, row %d"):format(name, row))
  end
  for _, edge in ipairs(picture.emptyRows) do
    assert(getStrongest(edge == "top" and 0 or height - 1) == 0, ("%s: a visible point at the %s"):format(name, edge))
  end
end

print("images_test: ok")

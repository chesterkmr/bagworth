-- Run from the repo root: luajit tests/images_test.lua
-- Checks the pictures in images/: that the game can load them, that they are what tools/draw_beams.lua draws now, how
-- strong the columns are from top to foot, and that nothing is cut off at an edge.
-- Sizes and strengths are written out here from build-sheet.md of the change mark-gathering-nodes, "Parts in the
-- world" and "Own images". Never take one from the script: a wrong number there has to be found here.

local HEADER_LENGTH, POINT_LENGTH = 18, 4

local PICTURES = {
  Beam = {
    width = 64, height = 256, strengths = { [0] = 0, [40] = 0.55, [68] = 1, [80] = 0.85, [100] = 0.14 },
    emptyRows = { "top" },
  },
  BeamHollow = {
    width = 64, height = 256, strengths = { [0] = 1, [50] = 0.85, [82] = 0.35, [100] = 0 }, emptyRows = { "bottom" },
  },
  BeamRing = { width = 128, height = 64, strengths = {}, emptyRows = { "top", "bottom" } },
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

  for row = 0, height - 1 do
    assert(getAlpha(0, row) == 0 and getAlpha(width - 1, row) == 0,
      ("%s: a visible point at the left or right edge, row %d"):format(name, row))
  end
  for _, edge in ipairs(picture.emptyRows) do
    assert(getStrongest(edge == "top" and 0 or height - 1) == 0, ("%s: a visible point at the %s"):format(name, edge))
  end
end

print("images_test: ok")

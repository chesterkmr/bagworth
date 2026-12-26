-- Run from the repo root: luajit tests/row_layout_test.lua
-- Loads RowLayout.lua the way the game does and checks the three rules of the price row: where its parts stand, where
-- it stands beside the bags, and where the tooltip about closed bags does. All expected numbers were worked out by
-- hand: those of the parts from build-sheet.md and decision 9 of the change add-highlight-row, those of the bags from
-- the client's own code, as noted below.

local ns = {}
assert(loadfile("RowLayout.lua"))("Baggregate", ns)

local SIGN = 24
local SIZES = { 80, 90, 100, 110, 125, 150 }
local TEXT_SIZES = { 0.8571, 1, 1.1429, 1.4286, 1.7143, 2 } -- Small to Gigantic, from UI.lua

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function expectNear(name, actual, expected, distance)
  assert(math.abs(actual - expected) <= (distance or 0.006),
    ("%s: expected %.3f, got %.3f"):format(name, expected, actual))
end

local function layOut(width, left, right, widest, textSize, size, prices)
  return ns.layOutPriceRow({
    width = width, left = left, right = right, widest = widest, textSize = textSize or 1, size = size or 1,
    prices = prices or 1,
  })
end

-- What stands where, at first in a few words: the form, how many lines of signs there are, and the most in one line
local function describe(plan)
  local counts, lines, most = {}, 0, 0
  for _, sign in ipairs(plan.signs) do
    if not counts[sign.y] then lines = lines + 1 end
    counts[sign.y] = (counts[sign.y] or 0) + 1
    most = math.max(most, counts[sign.y])
  end
  return ("%s, %d of %d"):format(plan.middle.y == 0 and "beside" or "above", lines, most)
end

-- The table of decision 9, and below it what it leaves out. The most signs in one line are those of both sides.
-- Each: width, left, right, widest, Text Size, size, then form, height, width of the middle, letters
for index, case in ipairs({
  { 430, 6, 6, 102, 1, 1, "beside, 1 of 12", 36, 106, 1 },
  { 430, 6, 6, 103, 1, 1, "beside, 2 of 6", 52, 250, 1 },
  { 430, 7, 6, 80, 1, 1, "beside, 2 of 7", 52, 226, 1 },
  { 430, 13, 6, 102, 1, 1, "beside, 2 of 10", 52, 154, 1 },
  { 430, 0, 0, 102, 1, 1, "beside, 0 of 0", 36, 394, 1 },
  { 430, 6, 6, 204, 2, 1, "beside, 2 of 6", 66, 250, 2 },
  { 430, 6, 6, 290, 2, 1, "beside, 3 of 4", 76, 298, 2 },
  { 430 / 1.5, 6, 6, 102, 1, 1.5, "beside, 2 of 6", 52, 106.67, 1 },
  { 178, 6, 6, 102, 1, 1, "above, 2 of 6", 88, 170, 1 },
  { 178, 6, 6, 204, 2, 1, "above, 2 of 6", 108, 170, 1.667 },
  { 178 / 1.5, 6, 6, 146, 1, 1.5, "above, 4 of 3", 129, 110.67, 0.758 },
  { 178, 13, 6, 102, 1, 1, "above, 4 of 6", 136, 170, 1 },
  { 178, 0, 3, 60, 1, 1, "beside, 1 of 3", 36, 70, 1 },
  { 178, 3, 3, 102, 1, 1, "above, 1 of 6", 64, 170, 1 },
  -- No sign and no room beside the gear: 118.67 - 36 = 82.67. 30 + 10 + 24
  { 178 / 1.5, 0, 0, 102, 1, 1.5, "above, 0 of 0", 64, 110.67, 1 },
  -- A text that is too wide even so. The letters stay as large as in a row of 100%: 1, .8571, and 1 / 1.5.
  { 178, 6, 6, 250, 1, 1, "above, 2 of 6", 88, 170, 1 },
  { 178, 6, 6, 250, 0.8571, 1, "above, 2 of 6", 84, 170, 0.857 }, -- 25.71 + 10 + 48
  { 178 / 1.5, 6, 6, 250, 1, 1.5, "above, 4 of 3", 126, 110.67, 0.667 }, -- 20 + 10 + 96
  -- 178, as a bag has it that the game has shrunk: the client is off by a little
  { 177.995, 6, 6, 102, 1, 1, "above, 2 of 6", 88, 170, 1 },
  { 429.995, 6, 6, 102, 1, 1, "beside, 1 of 12", 36, 106, 1 },
}) do
  local plan = layOut(unpack(case, 1, 6))
  local name = "row " .. index .. " of the table, "
  expectEqual(name .. "form", describe(plan), case[7])
  expectEqual(name .. "width", plan.width, case[1])
  expectEqual(name .. "height", plan.height, case[8])
  expectNear(name .. "middle", plan.middle.width, case[9])
  expectNear(name .. "letters", plan.letters, case[10])
end

-- A second price: (12 + 36) + 6 beside the signs, 48 + 10 + 48 above them
expectEqual("two prices beside the signs", layOut(430, 6, 6, 102, 1, 1, 2).height, 54)
expectEqual("two prices above the signs", layOut(178, 6, 6, 102, 1, 1, 2).height, 106)

-- Every place, from the upper left corner of the row

local function expectPlaces(name, plan, signHeight, signs, middle, gear)
  local places = {}
  for index, sign in ipairs(plan.signs) do
    places[index] = ("%g %g"):format(sign.x, sign.y)
    expectEqual(name .. ", width of a sign", sign.width, SIGN)
    expectEqual(name .. ", height of a sign", sign.height, signHeight)
  end
  expectEqual(name .. ", signs", table.concat(places, ", "), table.concat(signs, ", "))
  for part, expected in pairs({ middle = middle, gear = gear }) do
    local place = plan[part]
    expectEqual(name .. ", " .. part, ("%g %g, %g x %g"):format(place.x, place.y, place.width, place.height), expected)
  end
end

expectPlaces("as at first", layOut(430, 6, 6, 102), 36, {
  "4 0, 28 0, 52 0, 76 0, 100 0, 124 0", -- to 148
  "254 0, 278 0, 302 0, 326 0, 350 0, 374 0", -- to 398, which is 32 before the end
}, "148 0, 106 x 36", "402 6, 24 x 24")

expectPlaces("beside, two lines", layOut(430, 7, 6, 80), 26, {
  "4 0, 28 0, 52 0, 76 0", "4 26, 28 26, 52 26", -- to 100
  "326 0, 350 0, 374 0", "326 26, 350 26, 374 26",
}, "100 0, 226 x 52", "402 14, 24 x 24")

expectPlaces("above, the rarities on a line of their own", layOut(178, 13, 6, 102), 24, {
  "4 36, 28 36, 52 36, 76 36, 100 36, 124 36", "4 60, 28 60, 52 60, 76 60, 100 60, 124 60", "4 84",
  "4 108, 28 108, 52 108, 76 108, 100 108, 124 108", -- to 132, and 4 below them
}, "4 2, 170 x 34", "150 36, 24 x 24")

expectPlaces("above, all in one line", layOut(178, 3, 3, 102), 24, {
  "4 36, 28 36, 52 36", "76 36, 100 36, 124 36", -- to 148, right before the gear
}, "4 2, 170 x 34", "150 36, 24 x 24")

expectPlaces("above, fewer than fit into the line", layOut(178, 1, 3, 150), 24, {
  "4 36", "76 36, 100 36, 124 36",
}, "4 2, 170 x 34", "150 36, 24 x 24")

-- Many combinations. Nothing overlaps, nothing sticks out, and the texts fit into the middle.

do
  local NOISE = 1e-6 -- of rounding
  local parts = {}

  local function check(input, plan)
    local function fail(what)
      error(("%s: width %g, %d + %d signs, widest %g, Text Size %g, size %g, %d prices"):format(what, input.width,
        input.left, input.right, input.widest, input.textSize, input.size, input.prices))
    end
    local signs, middle = plan.signs, plan.middle
    if #signs ~= input.left + input.right then fail("another number of signs") end
    if input.widest / input.textSize * plan.letters > middle.width + NOISE then fail("the widest text is too wide") end
    if (12 + 18 * input.prices) * plan.letters > middle.height + NOISE then fail("the texts are too high") end

    local count = #signs
    for index = 1, count do parts[index] = signs[index] end
    parts[count + 1], parts[count + 2] = middle, plan.gear
    for index = 1, count + 2 do
      local part = parts[index]
      local right, bottom = part.x + part.width, part.y + part.height
      if part.x < 0 or part.y < 0 or right > plan.width + NOISE or bottom > plan.height + NOISE then
        fail("a part sticks out")
      end
      if index <= count and (part.width < SIGN or part.height < SIGN) then fail("a sign is too small") end
      for other = 1, index - 1 do
        local before = parts[other]
        if part.x < before.x + before.width - NOISE and right > before.x + NOISE
          and part.y < before.y + before.height - NOISE and bottom > before.y + NOISE then
          fail("two parts overlap")
        end
      end
    end
  end

  local input = {}
  for _, bagWidth in ipairs({ 178, 220, 300, 430 }) do
    for _, percent in ipairs(SIZES) do
      input.size, input.width = percent / 100, bagWidth / (percent / 100)
      for left = 0, 13 do
        for right = 0, 6 do
          input.left, input.right = left, right
          for _, textSize in ipairs(TEXT_SIZES) do
            input.textSize = textSize
            for widest = 50, 146, 4 do -- 146 is about the largest sum in the number font at 15
              input.widest = widest * textSize
              for prices = 1, 2 do
                input.prices = prices
                check(input, ns.layOutPriceRow(input))
              end
            end
          end
        end
      end
    end
  end
end

-- The place beside the bags. All edges are in units of the screen, which is 768 high at an interface scale of 100%, and
-- 768 / 1.15 = 667.83 at 115%. The numbers of the bags are from Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:
-- - The bags begin 85 above the lower edge and 10 before the right one (22, 1318). Columns are 11 apart (1401), the
--   bags in one are 8 apart (25).
-- - A line of slots is 42 high, the last one 37. Combined bags have 10 in a line and 103 more height (75 + 16 + 12), a
--   separate one has 4 and 57 more (9 + 48), and the backpack 43 more than that (30 + 13).
-- So these are high: combined bags with 56, 80, 96 and 128 slots 350, 434, 518 and 644, a backpack of 16 slots 263, and
-- a bag of 8, 12 and 16 slots 136, 178 and 220.

local SCREENS = { [100] = { width = 1365.33, height = 768 }, [115] = { width = 1187.25, height = 667.83 } }
local COMBINED, SEPARATE = 430, 178 -- wide

-- columns: from the right, each { name, width, top }, in fields that may be left out: scale, and right for a column
-- that does not stand where the game puts it. All bags of a column count as one, because no row fits between them.
-- more: size, bank = { left, right, top, bottom }, rightEnd
local function newBags(percent, columns, more)
  more = more or {}
  local screen = SCREENS[percent]
  local bags = {
    columns = {}, inTheWay = {}, screenHeight = screen.height, rightEnd = more.rightEnd or screen.width,
    size = more.size or 100, screenWidth = screen.width, -- the last one only for the tooltip
  }
  local right = screen.width - 10
  for index, column in ipairs(columns) do
    local scale = column.scale or 1
    right = column.right or right
    local left = right - column[2] * scale
    bags.columns[index] = { left = left, right = right, top = column[3], window = column[1], scale = scale }
    bags.inTheWay[index] = { left = left, right = right, top = column[3], bottom = 85 }
    right = left - 11 * scale
  end
  if more.bank then
    local bank = { left = more.bank[1], right = more.bank[2], top = more.bank[3], bottom = more.bank[4] }
    table.insert(bags.inTheWay, bank)
    bags.bankRight = bank.right
  end
  return bags
end

-- The tooltip about closed bags, which is 176 by 34 here. Returns its corner, and its left and lower edge where the
-- client holds it: on the screen, and 25 below its upper edge.
local function findHint(input)
  input.width, input.height = 176, 34
  local corner, x, y = ns.findHintSpot(input)
  local left = corner:find("RIGHT") and x - input.width or x
  local bottom = corner:find("TOP") and y - input.height or y
  return corner, math.max(0, math.min(left, input.screenWidth - input.width)),
    math.max(0, math.min(bottom, input.highest - input.height))
end
local function isApart(left, bottom, input, other)
  return left >= other.right or left + input.width <= other.left or bottom >= other.top
    or bottom + input.height <= other.bottom
end

-- The row has the signs that it has at first, unless a test says something else.
local function layOutAtFirst(width, size) return layOut(width, 6, 6, 102, 1, size) end

-- Finds the spot, and works out where the row stands then. expected: side, name of the column, scale of the row, and
-- its left and lower edge, its width and its height on the screen
local function expectSpot(name, bags, expected)
  local spot = ns.findPriceRowSpot(bags, layOutAtFirst)
  local side, window, scale, left, bottom, width, height = unpack(expected)
  expectEqual(name .. ", side", spot.side .. " " .. spot.window, side .. " " .. window)
  expectNear(name .. ", scale", spot.scale, scale)

  local column
  for _, candidate in ipairs(bags.columns) do
    if candidate.window == spot.window then column = candidate end
  end
  local place = { width = spot.plan.width * spot.scale, height = spot.plan.height * spot.scale, left = column.left }
  place.bottom = column.top + 8
  if spot.side == "over" then
    place.bottom = math.min(place.bottom, bags.screenHeight - place.height) -- the client pushes it down
  elseif spot.side ~= "above" then
    place.bottom = math.min(column.top, bags.screenHeight) - place.height -- the same, if the bags are that high
    place.left = spot.side == "left" and column.left - 11 - place.width or column.right + 11
  end
  for edge, number in pairs({ left = left, bottom = bottom, width = width, height = height }) do
    expectNear(name .. ", " .. edge, place[edge], number, 0.02)
  end

  assert(place.left >= 0 and place.bottom >= 0 and place.bottom + place.height <= bags.screenHeight + 0.001,
    name .. ": the row is not on the screen")
  for _, other in ipairs(bags.inTheWay) do
    assert(spot.side == "over" or place.left >= other.right or place.left + place.width <= other.left
      or place.bottom >= other.top or place.bottom + place.height <= other.bottom, name .. ": the row covers something")
  end

  -- Whichever sign it belongs to, the tooltip never hides the price.
  local row = {
    left = place.left, right = place.left + place.width, top = place.bottom + place.height, bottom = place.bottom,
  }
  for index, sign in ipairs(spot.plan.signs) do
    local input = {
      row = row, edge = index <= 6 and "left" or "right", side = spot.side, inTheWay = bags.inTheWay,
      bank = bags.bankRight and bags.inTheWay[#bags.inTheWay], screenWidth = bags.screenWidth,
      highest = bags.screenHeight - 25,
      sign = { left = row.left + sign.x * scale, right = row.left + (sign.x + SIGN) * scale },
    }
    local _, tipLeft, tipBottom = findHint(input)
    assert(isApart(tipLeft, tipBottom, input, row), name .. ": the tooltip covers the row")
  end
end

expectEqual("the sizes to choose from", table.concat(ns.ROW_SIZES, " "), table.concat(SIZES, " "))

-- Combined bags. The row above them is 36 high, and 28.8 at 80%.
for slots, top in pairs({ [56] = 435, [80] = 519, [96] = 603 }) do
  for percent, left in pairs({ [100] = 925.33, [115] = 747.25 }) do
    expectSpot(("%d slots at %d%%"):format(slots, percent), newBags(percent, { { "bags", COMBINED, top } }),
      { "above", "bags", 1, left, top + 8, 430, 36 })
  end
end
expectSpot("128 slots at 100%", newBags(100, { { "bags", COMBINED, 729 } }), -- 31 are free above them
  { "above", "bags", 0.8, 925.33, 737, 430, 28.8 })

-- 644 are too high for 667.83 - 85, so the game shrinks the bags in steps of 1% to 90%: 387 wide, up to 85 + 579.6.
-- The row beside them is 178 x 88 at 90%.
local LARGE = { "bags", COMBINED, 664.6, scale = 0.9 }
local LEFT_OF_LARGE = { "left", "bags", 0.9, 619.05, 585.4, 160.2, 79.2 }
expectSpot("128 slots at 115%", newBags(115, { LARGE }), LEFT_OF_LARGE)
-- 160.2 / 1.35 = 118.67 has three signs in a line: 30 + 10 + 96 = 136
expectSpot("128 slots at 115%, size 150%", newBags(115, { LARGE }, { size = 150 }),
  { "left", "bags", 1.35, 619.05, 481, 160.2, 183.6 })

-- Separate bags. Above one the row is 88 high.
expectSpot("the first column is full", newBags(100, { { "right", SEPARATE, 780 }, { "left", SEPARATE, 221 } }),
  { "above", "left", 1, 988.33, 229, 178, 88 }) -- a backpack and four bags of 8
expectSpot("the first column has too little room", newBags(100, { { "right", SEPARATE, 720 },
  { "left", SEPARATE, 449 } }), { "above", "left", 1, 988.33, 457, 178, 88 }) -- of 12
expectSpot("the first column has room", newBags(100, { { "right", SEPARATE, 576 }, { "left", SEPARATE, 761 } }),
  { "above", "right", 1, 1177.33, 584, 178, 88 }) -- of 16
expectSpot("both columns are full", newBags(100, { { "right", SEPARATE, 761 }, { "left", SEPARATE, 740 } }),
  { "left", "left", 1, 799.33, 652, 178, 88 })

-- A backpack and three bags of 8, and no other: 85 + 263 + 3 * (8 + 136) = 780, which is 12 above the screen. The row
-- beside them ends at the edge of the screen: 768 - 88 = 680. Over them at 80% it is 178 / .8 = 222.5 wide and 88 high
-- in its own units: 768 - 70.4 = 697.6.
local function highBag(right) return { "bag", SEPARATE, 780, right = right } end
expectSpot("a column higher than the screen", newBags(100, { highBag() }),
  { "left", "bag", 1, 988.33, 680, 178, 88 })
expectSpot("a column higher than the screen, with the bank beside the row", newBags(100, { highBag() }, {
  bank = { 16, 988, 650, 200 },
}), { "left", "bag", 1, 988.33, 680, 178, 88 })
expectSpot("a column higher than the screen, with the bank on the left", newBags(100, { highBag(800) }, {
  bank = { 16, 500, 650, 200 }, -- the row would begin at 800 - 178 - 189 = 433
}), { "right", "bag", 1, 811, 680, 178, 88 })
expectSpot("a column higher than the screen, at the left edge", newBags(100, { highBag(366) }), -- 1 too few
  { "right", "bag", 1, 377, 680, 178, 88 })
expectSpot("a column higher than the screen, without room at a side", newBags(100, { highBag() }, {
  bank = { 16, 989, 650, 200 },
}), { "over", "bag", 0.8, 1177.33, 697.6, 178, 70.4 })
-- At every interface scale, and with bags that the game has shrunk to any size, rounding must not put the edge of the
-- row above that of the screen.
for percent = 64, 115 do
  for scale = 75, 100 do
    local height = 768 / (percent / 100)
    local bags = newBags(100, { { "bag", SEPARATE, height + 12, scale = scale / 100 } })
    bags.screenHeight = height
    expectEqual(("higher than the screen at %d%%, bags of %d%%"):format(percent, scale),
      ns.findPriceRowSpot(bags, layOutAtFirst).side, "left")
  end
end

-- 83.83 are free above the first column, which is enough for 90%: 79.2.
expectSpot("a smaller size", newBags(115, { { "right", SEPARATE, 576 } }),
  { "above", "right", 0.9, 999.25, 584, 178, 79.2 })
expectSpot("the next column before a smaller size", newBags(115, { { "right", SEPARATE, 576 },
  { "middle", SEPARATE, 533 }, { "left", SEPARATE, 305 } }), { "above", "middle", 1, 810.25, 541, 178, 88 })

-- Other sizes. With two lines the row is 52 high: 78 at 150%, 65 at 125% and 57.2 at 110%, and 56.83 are free above
-- 96 slots at 115%.
expectSpot("size 150% with enough room", newBags(100, { { "bags", COMBINED, 435 } }, { size = 150 }),
  { "above", "bags", 1.5, 925.33, 443, 430, 78 })
for _, size in ipairs({ 100, 110, 125, 150 }) do
  expectSpot("too large for the room, " .. size, newBags(115, { { "bags", COMBINED, 603 } }, { size = size }),
    { "above", "bags", 1, 747.25, 611, 430, 36 })
end
expectSpot("never larger than chosen", newBags(100, { { "bags", COMBINED, 435 } }, { size = 80 }),
  { "above", "bags", 0.8, 925.33, 443, 430, 28.8 })

-- Without room above, with the bank. Over the bags the row has 75%, because 80% of 90% would be less. It is
-- 160.2 / .75 = 213.6 wide and 88 high in its own units.
local OVER_LARGE = { "over", "bags", 0.75, 790.25, 601.83, 160.2, 66 }
expectSpot("left, beside the bank", newBags(115, { LARGE }, { bank = { 16, 619, 650, 200 } }), LEFT_OF_LARGE)
expectSpot("the bank is in the way on the left", newBags(115, { LARGE }, { bank = { 16, 620, 650, 200 } }), OVER_LARGE)
expectSpot("the bank is lower than the row, and still in the way", newBags(115, { LARGE }, {
  bank = { 16, 620, 500, 200 },
}), OVER_LARGE)

-- Bags that something else has moved away from the right edge of the screen: from 420 to 807, and from 100 to 487
local function movedTo(right) return { "bags", COMBINED, 664.6, scale = 0.9, right = right } end
expectSpot("right, with the bank on the left", newBags(115, { movedTo(807) }, { bank = { 16, 400, 650, 200 } }),
  { "right", "bags", 0.9, 818, 585.4, 160.2, 79.2 })
expectSpot("right, with the left edge of the screen near", newBags(115, { movedTo(487) }),
  { "right", "bags", 0.9, 498, 585.4, 160.2, 79.2 })
expectSpot("right, up to the action bars", newBags(115, { movedTo(487) }, { rightEnd = 658.3 }), -- to 658.2
  { "right", "bags", 0.9, 498, 585.4, 160.2, 79.2 })
expectSpot("the action bars are in the way on the right", newBags(115, { movedTo(487) }, { rightEnd = 658.1 }),
  { "over", "bags", 0.75, 100, 601.83, 160.2, 66 })
expectSpot("the bank is in the way on the right", newBags(115, { movedTo(487) }, { bank = { 600, 1000, 650, 200 } }),
  { "over", "bags", 0.75, 100, 601.83, 160.2, 66 })

-- Bags that the game has shrunk as far as it does. Then the row is never smaller than they are: 80% of 75% is too
-- small.
local SHRUNK = { "bags", COMBINED, 347.5, scale = 0.75 } -- 322.5 wide
for _, size in ipairs({ 80, 90, 100 }) do
  local given
  expectSpot("shrunk to 75%, size " .. size, newBags(100, { SHRUNK }, { size = size }),
    { "above", "bags", 0.75, 1032.83, 355.5, 322.5, 27 })
  ns.findPriceRowSpot(newBags(100, { SHRUNK }, { size = size }), function(width, factor)
    given = ("%g %g"):format(width, factor)
    return layOutAtFirst(width, factor)
  end)
  expectEqual("shrunk to 75%, what the first rule gets for size " .. size, given, "430 1")
end
expectSpot("shrunk to 75%, size 150", newBags(100, { SHRUNK }, { size = 150 }),
  { "above", "bags", 1.125, 1032.83, 355.5, 322.5, 58.5 })
expectSpot("separate bags shrunk to 75%", newBags(100, { { "bag", SEPARATE, 500, scale = 0.75 } }),
  { "above", "bag", 0.75, 1221.83, 508, 133.5, 66 })

-- The keyring always begins a column of its own beside combined bags (1397). Here it has 12 slots: 178 high.
expectSpot("the keyring beside combined bags", newBags(100, { { "bags", COMBINED, 603 },
  { "keyring", SEPARATE, 263 } }), { "above", "bags", 1, 925.33, 611, 430, 36 })
expectSpot("the keyring beside 128 slots", newBags(100, { { "bags", COMBINED, 729 }, { "keyring", SEPARATE, 263 } }),
  { "above", "keyring", 1, 736.33, 271, 178, 88 })
expectSpot("the keyring beside 128 slots at 115%", newBags(115, { LARGE,
  { "keyring", SEPARATE, 245.2, scale = 0.9 } }), { "above", "keyring", 0.9, 620.15, 253.2, 160.2, 79.2 })

-- One separate bag at the left edge of the screen
expectSpot("a bag at the left edge", newBags(100, { { "bag", SEPARATE, 305, right = 178 } }),
  { "above", "bag", 1, 0, 313, 178, 88 })
expectSpot("a high bag at the left edge", newBags(100, { { "bag", SEPARATE, 760, right = 178 } }),
  { "right", "bag", 1, 189, 672, 178, 88 })

-- The places of the tooltip, one after the other. The row stands from 500 to 678 and from 400 to 488, and the sign in
-- it from 528 to 552, unless a test says something else. bags: what lies in the way. bank: the same for the bank.
-- expected: the corner, and the left and lower edge of the tooltip
local function expectHint(name, case, expected)
  local input = {
    row = case.row or { left = 500, right = 678, top = 488, bottom = 400 },
    sign = case.sign or { left = 528, right = 552 }, edge = case.edge or "left", side = case.side,
    inTheWay = {}, bank = case.bank, screenWidth = 1365.33, highest = 768 - 25,
  }
  for _, bag in ipairs(case.bags or {}) do table.insert(input.inTheWay, bag) end
  if case.bank then table.insert(input.inTheWay, case.bank) end
  local corner, left, bottom = findHint(input)
  expectEqual(name .. ", corner", corner, expected[1])
  expectNear(name .. ", left edge", left, expected[2])
  expectNear(name .. ", lower edge", bottom, expected[3])
end
local function edges(left, right, top, bottom) return { left = left, right = right, top = top, bottom = bottom } end

local BELOW = edges(500, 678, 392, 85) -- the bag that the row stands on
local ON_THE_RIGHT, ON_THE_LEFT = edges(689, 867, 600, 85), edges(311, 489, 600, 85) -- the columns beside it
expectHint("above, a type", { side = "above", bags = { BELOW } }, { "BOTTOMLEFT", 528, 490 })
expectHint("above, a rarity", { side = "above", edge = "right", bags = { BELOW } }, { "BOTTOMRIGHT", 376, 490 })
expectHint("above, a type, a high column on the right", { side = "above", bags = { BELOW, ON_THE_RIGHT } },
  { "BOTTOMRIGHT", 376, 490 })
expectHint("above, a rarity, a high column on the left", { side = "above", edge = "right",
  bags = { BELOW, ON_THE_LEFT } }, { "BOTTOMLEFT", 528, 490 })
expectHint("above, a column that ends where the tooltip begins", { side = "above",
  bags = { BELOW, edges(689, 867, 490, 85) } }, { "BOTTOMLEFT", 528, 490 })
-- Between both there are 200, but not in line with the sign. So it hides a slot, but not the price.
expectHint("above, high columns on both sides", { side = "above", bags = { BELOW, ON_THE_RIGHT, ON_THE_LEFT } },
  { "BOTTOMLEFT", 528, 490 })

-- The row ends 3 below the limit of the tooltip, so that would lie over it. The bag below it ends at 652 - 8.
local HIGH_ROW, HIGH_BAG = edges(500, 678, 740, 652), edges(500, 678, 644, 85)
expectHint("no room above", { side = "above", row = HIGH_ROW, bags = { HIGH_BAG } }, { "TOPRIGHT", 322, 706 })
expectHint("no room above, a high column on the left", { side = "above", row = HIGH_ROW,
  bags = { HIGH_BAG, edges(311, 489, 740, 85) } }, { "TOPLEFT", 680, 706 })
expectHint("no room above, high columns on both sides", { side = "above", row = HIGH_ROW,
  bags = { HIGH_BAG, edges(311, 489, 740, 85), edges(689, 867, 740, 85) } }, { "TOPRIGHT", 322, 706 })
expectHint("no room above and none on the left", { row = edges(0, 178, 740, 652), sign = edges(28, 52) },
  { "TOPLEFT", 180, 706 })
-- 34 + 2 fit exactly.
expectHint("just enough room above", { row = edges(500, 678, 707, 619) }, { "BOTTOMLEFT", 528, 709 })

-- Beside the bags: below the row, and running away from them
for _, edge in ipairs({ "left", "right" }) do
  expectHint("left of the bags, " .. edge, { side = "left", edge = edge, bags = { ON_THE_RIGHT } },
    { "TOPRIGHT", 376, 364 })
  expectHint("right of the bags, " .. edge, { side = "right", edge = edge, bags = { ON_THE_LEFT } },
    { "TOPLEFT", 528, 364 })
end
expectHint("left of the bags, near the edge of the screen", { side = "left", row = edges(0, 178, 488, 400),
  sign = edges(28, 52), bags = { edges(189, 619, 488, 85) } }, { "TOPRIGHT", 0, 364 })
expectHint("left of the bags, something below", { side = "left", bags = { ON_THE_RIGHT, edges(300, 678, 390, 85) } },
  { "BOTTOMRIGHT", 376, 490 }) -- in line with the left edges it would touch the bags
-- Over the bags it stays below the row, whatever is there.
expectHint("over the bags, a type", { side = "over", bags = { edges(500, 930, 480, 85) } }, { "TOPLEFT", 528, 364 })
expectHint("over the bags, a rarity", { side = "over", edge = "right", bags = { edges(500, 930, 480, 85) } },
  { "TOPRIGHT", 376, 364 })

-- The bank counts like a bag at first, but it is hidden rather than a slot or the price.
expectHint("the bank above", { side = "above", edge = "right", bags = { BELOW }, bank = edges(16, 499, 650, 200) },
  { "BOTTOMLEFT", 528, 490 })
expectHint("the bank on the left, a high column on the right", { side = "above", bags = { BELOW, ON_THE_RIGHT },
  bank = edges(16, 499, 650, 200) }, { "BOTTOMRIGHT", 376, 490 })

print("row_layout_test: ok")

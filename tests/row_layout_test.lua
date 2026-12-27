-- Run from the repo root: luajit tests/row_layout_test.lua
-- Loads RowLayout.lua the way the game does and checks both rules of the price row: where its parts stand, and where it
-- stands beside the bags. Also how much room a sum needs for its coins. All expected numbers were worked out by hand:
-- those of the parts from build-sheet.md and decisions 3 and 4 of the change space-price-row, those of the bags from
-- the client's own code, as noted below. tests/spacing_test.lua measures how much is free between the parts.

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

-- "Width of a sum as drawn" of the sheet: each coin makes it 1.4 wider and puts it 2 further right, at a height of 15.
do
  local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
  local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
  local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"
  for text, expected in pairs({
    [""] = { 0, 0, 0, 0 }, ["123,456g 78s 90c"] = { 0, 0, 0, 0 },
    ["8" .. GOLD] = { 2, 1.4, 4, 2.8 }, ["1,234" .. GOLD .. " 5" .. COPPER] = { 4, 2.8, 8, 5.6 },
    ["12" .. GOLD .. " 80" .. SILVER .. " 22" .. COPPER] = { 6, 4.2, 12, 8.4 },
  }) do
    for index, height in ipairs({ 15, 30 }) do
      local shift, growth = ns.getCoinRoom(text, height)
      local name = ("%s at %d, "):format(text, height)
      expectNear(name .. "further right", shift, expected[2 * index - 1], 1e-9)
      expectNear(name .. "wider", growth, expected[2 * index], 1e-9)
    end
  end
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

-- Each case: width, left, right, widest, Text Size, size, then form, height, width of the middle, letters, and how far
-- the frame of the gear is from the upper edge. The most signs in one line are those of both sides.
local function expectTable(title, prices, cases)
  for index, case in ipairs(cases) do
    local width, left, right, widest, textSize, size = unpack(case)
    local plan = layOut(width, left, right, widest, textSize, size, prices)
    local name = ("%s, row %d of the table, "):format(title, index)
    expectEqual(name .. "form", describe(plan), case[7])
    expectEqual(name .. "width", plan.width, width)
    expectEqual(name .. "height", plan.height, case[8])
    expectNear(name .. "middle", plan.middle.width, case[9])
    expectNear(name .. "letters", plan.letters, case[10])
    expectEqual(name .. "gear", plan.gear.y, case[11])
  end
end

-- The table of decision 3
expectTable("one price", 1, {
  { 430, 6, 6, 82, 1, 1, "beside, 1 of 12", 38, 82, 1, 10 },
  { 430, 6, 6, 83, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 6, 6, 226, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 6, 6, 227, 1, 1, "beside, 3 of 4", 82, 274, 1, 32 },
  { 430, 3, 3, 92, 1, 1, "beside, 1 of 6", 38, 226, 1, 10 },
  { 430, 13, 6, 130, 1, 1, "beside, 2 of 10", 58, 130, 1, 20 },
  { 430, 13, 6, 131, 1, 1, "beside, 3 of 7", 82, 202, 1, 32 },
  { 430, 0, 0, 92, 1, 1, "beside, 0 of 0", 38, 370, 1, 10 },
  { 430, 6, 6, 184, 2, 1, "beside, 2 of 6", 62, 226, 2, 22 },
  { 430, 6, 6, 282, 2, 1, "above, 1 of 12", 94, 416, 2, 68 },
  { 430 / 0.8, 6, 6, 115, 1, 0.8, "beside, 1 of 12", 38, 189.5, 1, 10 },
  { 430 / 1.5, 6, 6, 92, 1, 1.5, "beside, 3 of 4", 82, 130.67, 1, 32 },
  { 430 / 1.5, 6, 6, 142, 1, 1.5, "above, 2 of 6", 98, 272.67, 1, 44 },
  { 178, 6, 6, 92, 1, 1, "above, 2 of 6", 98, 164, 1, 44 },
  { 178, 6, 6, 229, 2, 1, "above, 2 of 6", 109, 164, 1.432, 55 },
  { 178 / 1.5, 6, 6, 142, 1, 1.5, "above, 4 of 3", 140, 104.67, 0.737, 38 },
  { 178, 13, 6, 92, 1, 1, "above, 4 of 6", 146, 164, 1, 44 },
  { 178, 3, 2, 92, 1, 1, "above, 1 of 5", 70, 164, 1, 44 },
  { 178, 3, 3, 92, 1, 1, "above, 2 of 3", 98, 164, 1, 44 },
  { 178 / 1.5, 0, 0, 92, 1, 1.5, "above, 0 of 0", 70, 104.67, 1, 44 },
})
expectTable("two prices", 2, {
  { 430, 6, 6, 164, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 3, 3, 164, 1, 1, "beside, 1 of 6", 56, 226, 1, 19 },
  { 430, 13, 6, 164, 1, 1, "beside, 3 of 7", 82, 202, 1, 32 },
  { 430 / 0.8, 6, 6, 164, 1, 0.8, "beside, 1 of 12", 56, 189.5, 1, 19 },
  { 430 / 1.25, 6, 6, 164, 1, 1.25, "beside, 3 of 4", 82, 188, 1, 32 },
  { 430 / 1.5, 6, 6, 164, 1, 1.5, "above, 2 of 6", 116, 272.67, 1, 62 },
  { 430, 6, 6, 328, 2, 1, "above, 1 of 12", 130, 416, 2, 104 },
  { 178, 6, 6, 164, 1, 1, "above, 2 of 6", 116, 164, 1, 62 },
  { 178 / 1.5, 6, 6, 164, 1, 1.5, "above, 4 of 3", 150, 104.67, 0.667, 48 },
})

-- What the table leaves out, by the rule of the sheet. The middle beside a line of a + b signs is 60 + 24 x (a + b)
-- narrower than the row. Above the signs the first line of them begins at 7 + 24 x letters, rounded up, and 10 more,
-- and below the last one 5 are free.
expectTable("one price, more", 1, {
  { 430, 6, 6, 102, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 6, 6, 103, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 7, 6, 80, 1, 1, "beside, 2 of 7", 58, 202, 1, 20 },
  { 430, 13, 6, 102, 1, 1, "beside, 2 of 10", 58, 130, 1, 20 },
  { 430, 0, 0, 102, 1, 1, "beside, 0 of 0", 38, 370, 1, 10 },
  { 430, 6, 6, 204, 2, 1, "beside, 2 of 6", 62, 226, 2, 22 },
  { 430, 6, 6, 274, 2, 1, "beside, 3 of 4", 82, 274, 2, 32 }, -- the widest that fits beside three lines
  { 430, 6, 6, 290, 2, 1, "above, 1 of 12", 94, 416, 2, 68 },
  { 430 / 1.5, 6, 6, 102, 1, 1.5, "beside, 3 of 4", 82, 130.67, 1, 32 },
  { 178, 6, 6, 102, 1, 1, "above, 2 of 6", 98, 164, 1, 44 },
  { 178, 6, 6, 204, 2, 1, "above, 2 of 6", 113, 164, 1.608, 59 }, -- 7 + 38.59, so 46 + 10 + 52 + 5
  { 178 / 1.5, 6, 6, 146, 1, 1.5, "above, 4 of 3", 140, 104.67, 0.717, 38 }, -- 7 + 17.21, so 25 + 10 + 100 + 5
  { 178, 13, 6, 102, 1, 1, "above, 4 of 6", 146, 164, 1, 44 },
  { 178, 0, 3, 46, 1, 1, "beside, 1 of 3", 38, 46, 1, 10 }, -- the widest that fits beside one line of three
  { 178, 0, 3, 60, 1, 1, "beside, 2 of 2", 58, 70, 1, 20 },
  { 178, 3, 3, 102, 1, 1, "above, 2 of 3", 98, 164, 1, 44 },
  -- No sign and no room beside the gear: 118.67 - 60 = 58.67. 31 + 10 + 24 + 5
  { 178 / 1.5, 0, 0, 102, 1, 1.5, "above, 0 of 0", 70, 104.67, 1, 44 },
  -- A text that is too wide even so. The letters stay as large as in a row of 100%: 1, .8571, and 1 / 1.5.
  { 178, 6, 6, 250, 1, 1, "above, 2 of 6", 98, 164, 1, 44 },
  { 178, 6, 6, 250, 0.8571, 1, "above, 2 of 6", 95, 164, 0.857, 41 }, -- 7 + 20.57, so 28 + 10 + 52 + 5
  { 178 / 1.5, 6, 6, 250, 1, 1.5, "above, 4 of 3", 138, 104.67, 0.667, 36 }, -- 23 + 10 + 100 + 5
  -- 178, as a bag has it that the game has shrunk: the client is off by a little
  { 177.995, 6, 6, 102, 1, 1, "above, 2 of 6", 98, 164, 1, 44 },
  { 429.995, 6, 6, 82, 1, 1, "beside, 1 of 12", 38, 82, 1, 10 },
  -- One line below the price takes 24 for each sign and 40, and 4 more with both groups.
  { 184, 0, 6, 164, 1, 1, "above, 1 of 6", 70, 170, 1, 44 },
  { 183, 0, 6, 164, 1, 1, "above, 1 of 6", 70, 169, 1, 44 }, -- a line of its own, from the left
  { 188, 3, 3, 164, 1, 1, "above, 1 of 6", 70, 174, 1, 44 },
  { 187, 3, 3, 164, 1, 1, "above, 2 of 3", 98, 173, 1, 44 },
})
expectTable("two prices, more", 2, {
  { 430, 6, 6, 82, 1, 1, "beside, 1 of 12", 56, 82, 1, 19 }, -- the widest that fits beside one line of them
  { 430, 6, 6, 102, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 6, 6, 142, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 },
  { 430, 6, 6, 226, 1, 1, "beside, 2 of 6", 58, 226, 1, 20 }, -- the widest that fits there
  { 430, 6, 6, 246, 1, 1, "beside, 3 of 4", 82, 274, 1, 32 },
  { 430, 6, 6, 247, 1, 1, "beside, 3 of 4", 82, 274, 1, 32 },
  { 430, 3, 3, 142, 1, 1, "beside, 1 of 6", 56, 226, 1, 19 },
  { 430, 0, 0, 142, 1, 1, "beside, 0 of 0", 56, 370, 1, 19 },
  { 430 / 0.8, 6, 6, 188, 1, 0.8, "beside, 1 of 12", 56, 189.5, 1, 19 },
  { 430 / 1.5, 6, 6, 142, 1, 1.5, "above, 2 of 6", 116, 272.67, 1, 62 },
  { 430 / 1.5, 6, 6, 188, 1, 1.5, "above, 2 of 6", 116, 272.67, 1, 62 },
  { 430, 6, 6, 274, 2, 1, "beside, 3 of 4", 98, 274, 2, 40 }, -- 42 x 2 + 14 are more than 82
  { 430, 6, 6, 284, 2, 1, "above, 1 of 12", 130, 416, 2, 104 },
  { 430, 6, 6, 376, 2, 1, "above, 1 of 12", 130, 416, 2, 104 },
  { 178, 6, 6, 142, 1, 1, "above, 2 of 6", 116, 164, 1, 62 },
  { 178 / 1.5, 6, 6, 142, 1, 1.5, "above, 4 of 3", 153, 104.67, 0.737, 51 }, -- 7 + 30.96, so 38 + 10 + 100 + 5
  { 178, 6, 6, 284, 2, 1, "above, 2 of 6", 123, 164, 1.155, 69 }, -- 7 + 48.51, so 56 + 10 + 52 + 5
})

-- A second price: 2 x 24 + 10 beside two lines of signs, where (6 + 36) + 14 are less, and 7 + 42 + 10 + 52 + 5 above
-- them
expectEqual("two prices beside the signs", layOut(430, 6, 6, 102, 1, 1, 2).height, 58)
expectEqual("two prices above the signs", layOut(178, 6, 6, 102, 1, 1, 2).height, 116)

-- Every place, from the upper left corner of the row

local function expectPlaces(name, plan, signs, middle, gear)
  local places = {}
  for index, sign in ipairs(plan.signs) do
    places[index] = ("%g %g"):format(sign.x, sign.y)
    expectEqual(name .. ", width of a sign", sign.width, SIGN)
    expectEqual(name .. ", height of a sign", sign.height, SIGN)
  end
  expectEqual(name .. ", signs", table.concat(places, ", "), table.concat(signs, ", "))
  for part, expected in pairs({ middle = middle, gear = gear }) do
    local place = plan[part]
    expectEqual(name .. ", " .. part, ("%g %g, %g x %g"):format(place.x, place.y, place.width, place.height), expected)
  end
end

expectPlaces("one line", layOut(430, 6, 6, 82), {
  "5 7, 29 7, 53 7, 77 7, 101 7, 125 7", -- to 149
  "251 7, 275 7, 299 7, 323 7, 347 7, 371 7", -- to 395, which is 35 before the end
}, "159 0, 82 x 38", "402 10, 24 x 24")

for prices, widest in ipairs({ 102, 164 }) do
  expectPlaces("as at first, prices: " .. prices, layOut(430, 6, 6, widest, 1, 1, prices), {
    "5 5, 29 5, 53 5", "5 29, 29 29, 53 29", "323 5, 347 5, 371 5", "323 29, 347 29, 371 29",
  }, "87 0, 226 x 58", "402 20, 24 x 24")
end

expectPlaces("beside, two lines", layOut(430, 7, 6, 80), {
  "5 5, 29 5, 53 5, 77 5", "5 29, 29 29, 53 29", -- to 101
  "323 5, 347 5, 371 5", "323 29, 347 29, 371 29",
}, "111 0, 202 x 58", "402 20, 24 x 24")

expectPlaces("above, the rarities on a line of their own", layOut(178, 13, 6, 102), {
  "5 41, 29 41, 53 41, 77 41, 101 41, 125 41", "5 65, 29 65, 53 65, 77 65, 101 65, 125 65", "5 89", -- to 113
  "5 117, 29 117, 53 117, 77 117, 101 117, 125 117", -- to 141, and 5 below them
}, "7 4, 164 x 30", "150 44, 24 x 24")

expectPlaces("above, two prices", layOut(178, 6, 6, 164, 1, 1, 2), {
  "5 59, 29 59, 53 59, 77 59, 101 59, 125 59", "5 87, 29 87, 53 87, 77 87, 101 87, 125 87",
}, "7 4, 164 x 48", "150 62, 24 x 24")

expectPlaces("above, three and three", layOut(178, 3, 3, 102), {
  "5 41, 29 41, 53 41", "5 69, 29 69, 53 69", -- 6 x 24 + 44 are 10 too many for one line
}, "7 4, 164 x 30", "150 44, 24 x 24")

expectPlaces("above, all in one line", layOut(178, 3, 2, 92), {
  "5 41, 29 41, 53 41", "95 41, 119 41", -- to 143, which is 35 before the end
}, "7 4, 164 x 30", "150 44, 24 x 24")

expectPlaces("above, fewer than fit into the line", layOut(178, 1, 3, 150), {
  "5 41", "71 41, 95 41, 119 41",
}, "7 4, 164 x 30", "150 44, 24 x 24")

-- Many combinations. Nothing overlaps, nothing sticks out, every sign has its 24 by 24, and the texts fit into the
-- middle.

do
  local NOISE = 1e-6 -- of rounding
  local TOO_WIDE = 0.01 -- so much the rule lets a text be too wide, because the client tells edges with small errors
  local parts = {}

  local function check(input, plan)
    local function fail(what)
      error(("%s: width %g, %d + %d signs, widest %g, Text Size %g, size %g, %d prices"):format(what, input.width,
        input.left, input.right, input.widest, input.textSize, input.size, input.prices))
    end
    local signs, middle = plan.signs, plan.middle
    if #signs ~= input.left + input.right then fail("another number of signs") end
    if input.widest / input.textSize * plan.letters > middle.width + TOO_WIDE + NOISE then
      fail("the widest text is too wide")
    end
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
      if index <= count and (part.width ~= SIGN or part.height ~= SIGN) then fail("a sign has another size") end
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
    size = more.size or 100,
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

-- The row has the signs that it has at first, unless a test says something else.
local function layOutAtFirst(width, size) return layOut(width, 6, 6, 102, 1, size) end
local function layOutTwoPrices(width, size) return layOut(width, 6, 6, 164, 1, size, 2) end

-- Finds the spot, and works out where the row stands then. expected: side, name of the column, scale of the row, and
-- its left and lower edge, its width and its height on the screen
-- getLayout: layOutAtFirst if left out
-- The plate reaches 2 beyond the row on all sides, times its scale. It has to be on the screen from top to bottom.
local function expectSpot(name, bags, expected, getLayout)
  local spot = ns.findPriceRowSpot(bags, getLayout or layOutAtFirst)
  local side, window, scale, left, bottom, width, height = unpack(expected)
  expectEqual(name .. ", side", spot.side .. " " .. spot.window, side .. " " .. window)
  expectNear(name .. ", scale", spot.scale, scale)

  local column
  for _, candidate in ipairs(bags.columns) do
    if candidate.window == spot.window then column = candidate end
  end
  local place = { width = spot.plan.width * spot.scale, height = spot.plan.height * spot.scale, left = column.left }
  local plate = 2 * spot.scale
  place.bottom = column.top + 12
  if spot.side == "over" then
    place.bottom = math.min(place.bottom, bags.screenHeight - plate - place.height) -- the client pushes it down
  elseif spot.side ~= "above" then
    place.bottom = math.min(column.top, bags.screenHeight - plate) - place.height -- the same, if the bags are that high
    place.left = spot.side == "left" and column.left - 11 - place.width or column.right + 11
  end
  for edge, number in pairs({ left = left, bottom = bottom, width = width, height = height }) do
    expectNear(name .. ", " .. edge, place[edge], number, 0.02)
  end

  assert(place.left >= 0 and place.bottom >= plate and place.bottom + place.height + plate <= bags.screenHeight + 0.001,
    name .. ": the row is not on the screen")
  for _, other in ipairs(bags.inTheWay) do
    assert(spot.side == "over" or place.left - plate >= other.right or place.left + place.width + plate <= other.left
      or place.bottom - plate >= other.top or place.bottom + place.height + plate <= other.bottom,
      name .. ": the row covers something")
  end
end

expectEqual("the sizes to choose from", table.concat(ns.ROW_SIZES, " "), table.concat(SIZES, " "))

-- Combined bags. The row above them is 58 high with one price as with two, and needs 72 with its plate and the 12 to
-- the bags.
for slots, top in pairs({ [56] = 435, [80] = 519, [96] = 603, [120] = 687 }) do
  expectSpot(slots .. " slots at 100%", newBags(100, { { "bags", COMBINED, top } }),
    { "above", "bags", 1, 925.33, top + 12, 430, 58 })
  expectSpot(slots .. " slots at 100%, two prices", newBags(100, { { "bags", COMBINED, top } }),
    { "above", "bags", 1, 925.33, top + 12, 430, 58 }, layOutTwoPrices)
end
for slots, top in pairs({ [56] = 435, [80] = 519 }) do
  expectSpot(slots .. " slots at 115%", newBags(115, { { "bags", COMBINED, top } }),
    { "above", "bags", 1, 747.25, top + 12, 430, 58 })
end
expectSpot("96 slots at 115%", newBags(115, { { "bags", COMBINED, 603 } }), -- 64.83 are free above them
  { "above", "bags", 0.9, 747.25, 615, 430, 34.2 })
-- 39 are free above them, and 44 are the least
expectSpot("128 slots at 100%", newBags(100, { { "bags", COMBINED, 729 } }),
  { "left", "bags", 1, 736.33, 631, 178, 98 })
expectSpot("128 slots at 100%, two prices", newBags(100, { { "bags", COMBINED, 729 } }),
  { "left", "bags", 1, 736.33, 613, 178, 116 }, layOutTwoPrices)

-- 644 are too high for 667.83 - 85, so the game shrinks the bags in steps of 1% to 90%: 387 wide, up to 85 + 579.6.
-- The row beside them is 178 x 98 at 90%.
local LARGE = { "bags", COMBINED, 664.6, scale = 0.9 }
local LEFT_OF_LARGE = { "left", "bags", 0.9, 619.05, 576.4, 160.2, 88.2 }
expectSpot("128 slots at 115%", newBags(115, { LARGE }), LEFT_OF_LARGE)
-- 160.2 / 1.35 = 118.67 has three signs in a line: 31 + 10 + 100 + 5 = 146
expectSpot("128 slots at 115%, size 150%", newBags(115, { LARGE }, { size = 150 }),
  { "left", "bags", 1.35, 619.05, 467.5, 160.2, 197.1 })

-- Separate bags. Above one the row is 98 high.
expectSpot("the first column is full", newBags(100, { { "right", SEPARATE, 780 }, { "left", SEPARATE, 221 } }),
  { "above", "left", 1, 988.33, 233, 178, 98 }) -- a backpack and four bags of 8
expectSpot("the first column has too little room", newBags(100, { { "right", SEPARATE, 720 },
  { "left", SEPARATE, 449 } }), { "above", "left", 1, 988.33, 461, 178, 98 }) -- of 12
expectSpot("the first column has room", newBags(100, { { "right", SEPARATE, 576 }, { "left", SEPARATE, 761 } }),
  { "above", "right", 1, 1177.33, 588, 178, 98 }) -- of 16
expectSpot("both columns are full", newBags(100, { { "right", SEPARATE, 761 }, { "left", SEPARATE, 740 } }),
  { "left", "left", 1, 799.33, 642, 178, 98 })

-- The table of decision 4: how much has to be free above the bags for each size, 12 and the plate on both sides
-- included. With 1 less the row takes the next smaller size, and with less than for 80% it stands beside the bags. 190
-- is a block of two prices that needs a second line of signs even at 80%.
for name, case in pairs({
  ["combined, one price"] = { COMBINED, layOutAtFirst, { [1] = 72, [0.9] = 48, [0.8] = 44 } },
  ["combined, two prices"] = { COMBINED, layOutTwoPrices, { [1] = 72, [0.9] = 66, [0.8] = 58.4 } },
  ["combined, two prices, the largest sums"] = {
    COMBINED, function(width, size) return layOut(width, 6, 6, 190, 1, size, 2) end,
    { [1] = 72, [0.9] = 66, [0.8] = 60 },
  },
  ["one separate bag, one price"] = { SEPARATE, layOutAtFirst, { [1] = 112, [0.9] = 102, [0.8] = 92 } },
  ["one separate bag, two prices"] = { SEPARATE, layOutTwoPrices, { [1] = 130, [0.9] = 118.2, [0.8] = 106.4 } },
}) do
  local width, getLayout, rooms = unpack(case)
  local function look(room)
    local spot = ns.findPriceRowSpot(newBags(100, { { "bags", width, 768 - room } }), getLayout)
    return ("%s at %g"):format(spot.side, spot.scale)
  end
  for size, smaller in pairs({ [1] = "above at 0.9", [0.9] = "above at 0.8", [0.8] = "left at 1" }) do
    expectEqual(("%s, room for %g"):format(name, size), look(rooms[size]), "above at " .. size)
    expectEqual(("%s, 1 less than for %g"):format(name, size), look(rooms[size] - 1), smaller)
  end
end

-- A backpack and three bags of 8, and no other: 85 + 263 + 3 * (8 + 136) = 780, which is 12 above the screen. The
-- plate beside them ends at the edge of the screen: 768 - 2 - 98 = 668. Over them at 80% the row is 178 / .8 = 222.5
-- wide and 98 high in its own units: 768 - 1.6 - 78.4 = 688.
local function highBag(right) return { "bag", SEPARATE, 780, right = right } end
expectSpot("a column higher than the screen", newBags(100, { highBag() }),
  { "left", "bag", 1, 988.33, 668, 178, 98 })
expectSpot("a column up to the edge of the screen", newBags(100, { { "bag", SEPARATE, 767 } }),
  { "left", "bag", 1, 988.33, 668, 178, 98 }) -- the row ends 1 lower than the bags
expectSpot("a column up to just below the edge of the screen", newBags(100, { { "bag", SEPARATE, 765 } }),
  { "left", "bag", 1, 988.33, 667, 178, 98 })
expectSpot("a column higher than the screen, with the bank beside the row", newBags(100, { highBag() }, {
  bank = { 16, 986, 650, 200 }, -- the plate begins at 986.33
}), { "left", "bag", 1, 988.33, 668, 178, 98 })
expectSpot("a column higher than the screen, with the bank on the left", newBags(100, { highBag(800) }, {
  bank = { 16, 500, 650, 200 }, -- the row would begin at 800 - 178 - 189 = 433
}), { "right", "bag", 1, 811, 668, 178, 98 })
expectSpot("a column higher than the screen, at the left edge", newBags(100, { highBag(366) }), -- 1 too few
  { "right", "bag", 1, 377, 668, 178, 98 })
expectSpot("the same with room for the row, but not for its plate", newBags(100, { highBag(368) }),
  { "right", "bag", 1, 379, 668, 178, 98 })
expectSpot("the same with room for its plate", newBags(100, { highBag(369) }), { "left", "bag", 1, 2, 668, 178, 98 })
expectSpot("a column higher than the screen, without room at a side", newBags(100, { highBag() }, {
  bank = { 16, 987, 650, 200 }, -- the row would not cover it, but its plate would
}), { "over", "bag", 0.8, 1177.33, 688, 178, 78.4 })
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

-- 91.83 are free above the first column, which is not even enough for 80%: 92. With 103.83 it is enough for 90%: 88.2,
-- and 13.8 more.
expectSpot("no size is small enough", newBags(115, { { "right", SEPARATE, 576 } }),
  { "left", "right", 1, 810.25, 478, 178, 98 })
expectSpot("a smaller size", newBags(115, { { "right", SEPARATE, 564 } }),
  { "above", "right", 0.9, 999.25, 576, 178, 88.2 })
expectSpot("the next column before a smaller size", newBags(115, { { "right", SEPARATE, 564 },
  { "middle", SEPARATE, 533 }, { "left", SEPARATE, 305 } }), { "above", "middle", 1, 810.25, 545, 178, 98 })

-- Other sizes. At 150% there are three lines of signs: 82 x 1.5. 64.83 are free above 96 slots at 115%, where 100%
-- needs 72 and 90% needs 48: there one line is enough again, 38 x .9 high.
expectSpot("size 150% with enough room", newBags(100, { { "bags", COMBINED, 435 } }, { size = 150 }),
  { "above", "bags", 1.5, 925.33, 447, 430, 123 })
for _, size in ipairs({ 100, 110, 125, 150 }) do
  expectSpot("too large for the room, " .. size, newBags(115, { { "bags", COMBINED, 603 } }, { size = size }),
    { "above", "bags", 0.9, 747.25, 615, 430, 34.2 })
end
-- "Too large for the room": 72 are free, which is just enough for 100%.
expectSpot("size 150% with room for 100%", newBags(100, { { "bags", COMBINED, 696 } }, { size = 150 }),
  { "above", "bags", 1, 925.33, 708, 430, 58 })
expectSpot("never larger than chosen", newBags(100, { { "bags", COMBINED, 435 } }, { size = 80 }),
  { "above", "bags", 0.8, 925.33, 447, 430, 30.4 })

-- Without room above, with the bank. The plate begins at 619.05 - 1.8 = 617.25. Over the bags the row has 75%, because
-- 80% of 90% would be less. It is 160.2 / .75 = 213.6 wide and 98 high in its own units: 667.83 - 1.5 - 73.5 = 592.83.
local OVER_LARGE = { "over", "bags", 0.75, 790.25, 592.83, 160.2, 73.5 }
expectSpot("left, beside the bank", newBags(115, { LARGE }, { bank = { 16, 617, 650, 200 } }), LEFT_OF_LARGE)
expectSpot("the bank is in the way on the left", newBags(115, { LARGE }, { bank = { 16, 618, 650, 200 } }), OVER_LARGE)
expectSpot("the bank is lower than the row, and still in the way", newBags(115, { LARGE }, {
  bank = { 16, 618, 500, 200 },
}), OVER_LARGE)

-- Bags that something else has moved away from the right edge of the screen: from 420 to 807, and from 100 to 487
local function movedTo(right) return { "bags", COMBINED, 664.6, scale = 0.9, right = right } end
expectSpot("right, with the bank on the left", newBags(115, { movedTo(807) }, { bank = { 16, 400, 650, 200 } }),
  { "right", "bags", 0.9, 818, 576.4, 160.2, 88.2 })
expectSpot("right, with the left edge of the screen near", newBags(115, { movedTo(487) }),
  { "right", "bags", 0.9, 498, 576.4, 160.2, 88.2 })
expectSpot("right, up to the action bars", newBags(115, { movedTo(487) }, { rightEnd = 660.1 }), -- 658.2 + 1.8
  { "right", "bags", 0.9, 498, 576.4, 160.2, 88.2 })
expectSpot("the action bars are in the way on the right", newBags(115, { movedTo(487) }, { rightEnd = 659.9 }),
  { "over", "bags", 0.75, 100, 592.83, 160.2, 73.5 })
expectSpot("right, up to the bank", newBags(115, { movedTo(487) }, { bank = { 660.1, 1000, 650, 200 } }),
  { "right", "bags", 0.9, 498, 576.4, 160.2, 88.2 })
expectSpot("the bank is in the way on the right", newBags(115, { movedTo(487) }, { bank = { 659.9, 1000, 650, 200 } }),
  { "over", "bags", 0.75, 100, 592.83, 160.2, 73.5 })
expectSpot("the bank is far in the way on the right", newBags(115, { movedTo(487) }, {
  bank = { 600, 1000, 650, 200 },
}), { "over", "bags", 0.75, 100, 592.83, 160.2, 73.5 })

-- Bags that the game has shrunk as far as it does. Then the row is never smaller than they are: 80% of 75% is too
-- small.
local SHRUNK = { "bags", COMBINED, 347.5, scale = 0.75 } -- 322.5 wide
for _, size in ipairs({ 80, 90, 100 }) do
  local given
  expectSpot("shrunk to 75%, size " .. size, newBags(100, { SHRUNK }, { size = size }),
    { "above", "bags", 0.75, 1032.83, 359.5, 322.5, 43.5 })
  ns.findPriceRowSpot(newBags(100, { SHRUNK }, { size = size }), function(width, factor)
    given = ("%g %g"):format(width, factor)
    return layOutAtFirst(width, factor)
  end)
  expectEqual("shrunk to 75%, what the first rule gets for size " .. size, given, "430 1")
end
expectSpot("shrunk to 75%, size 150", newBags(100, { SHRUNK }, { size = 150 }),
  { "above", "bags", 1.125, 1032.83, 359.5, 322.5, 92.25 })
expectSpot("separate bags shrunk to 75%", newBags(100, { { "bag", SEPARATE, 500, scale = 0.75 } }),
  { "above", "bag", 0.75, 1221.83, 512, 133.5, 73.5 })

-- The keyring always begins a column of its own beside combined bags (1397). Here it has 12 slots: 178 high.
expectSpot("the keyring beside combined bags", newBags(100, { { "bags", COMBINED, 603 },
  { "keyring", SEPARATE, 263 } }), { "above", "bags", 1, 925.33, 615, 430, 58 })
expectSpot("the keyring beside 128 slots", newBags(100, { { "bags", COMBINED, 729 }, { "keyring", SEPARATE, 263 } }),
  { "above", "keyring", 1, 736.33, 275, 178, 98 })
expectSpot("the keyring beside 128 slots at 115%", newBags(115, { LARGE,
  { "keyring", SEPARATE, 245.2, scale = 0.9 } }), { "above", "keyring", 0.9, 620.15, 257.2, 160.2, 88.2 })

-- One separate bag at the left edge of the screen. That the plate sticks out there does not count: the client pushes
-- the row in by 2.
expectSpot("a bag at the left edge", newBags(100, { { "bag", SEPARATE, 305, right = 178 } }),
  { "above", "bag", 1, 0, 317, 178, 98 })
expectSpot("a high bag at the left edge", newBags(100, { { "bag", SEPARATE, 760, right = 178 } }),
  { "right", "bag", 1, 189, 662, 178, 98 })

print("row_layout_test: ok")

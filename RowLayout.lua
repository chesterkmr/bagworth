-- The two rules of the price row: where everything in it stands, and where the row itself stands. Also the least
-- distances that both keep, and how the client draws a sum.
-- Pure Lua: no WoW globals here, so that all of it can be tested outside the game.

local _, ns = ...

-- The least distances, from edge to edge of what the player sees. Those in the row are in its own units, the last two
-- in units of the screen.
ns.ROW_GAPS = {
  textToSign = 12, -- from the price and its name to the circle of a sign
  toLine = 7, -- from everything to the thin line of the plate, which runs along the edge of the row
  betweenGroups = 8, -- from the types to the rarities, where both stand below the price
  nameToSum = 8, -- with two prices, from the wider one of their names to the widest sum, times the letters
  aboveBags = 12, besideBags = 11, -- from the row to a bag window
}
ns.ROW_PLATE_OVERHANG = 2 -- how far the plate reaches beyond the row on all sides
local GAPS = ns.ROW_GAPS

-- Inside the row, in its own units
local SIGN_SIZE = 24 -- of the frame of a sign, also of the gear
local SIGN_MARGIN = 2 -- around the circle of 20 in it, so 4 are free between two signs whose frames touch
local EDGE = GAPS.toLine - SIGN_MARGIN -- from the edge of the row to the frame of a sign
local TEXT_TO_FRAME = GAPS.textToSign - SIGN_MARGIN
local GEAR_EDGE = 4 -- right of its frame, in which its art ends 3.25 earlier
local GEAR_LOWER = 3 -- below the middle of its line, because its art stands that much above the middle of its frame
local GEAR_ROOM = 35 -- from the rarities to the right end, so 12 are free between their last circle and that art
local GEAR_ROOM_BELOW = 29 -- the same in full lines below the price, or six signs would not fit into a width of 178
local MAX_LINES = 3 -- of signs beside the price
local NAME_HEIGHT, PRICE_HEIGHT = 12, 18 -- at the normal Text Size, one price each
local TEXT_MARGIN = 3 -- above and below the letters in these, so at least 4 are free below the name, 5 between prices

-- The client tells the edges of its windows with small errors. They must not cost a sign or a whole line.
local TOLERANCE = 0.01

local function roundUp(value)
  return math.ceil(value - TOLERANCE)
end

-- For each coin in a sum with letters of COIN_TEXT. Measured in a screenshot with three coins, and taken to grow with
-- the letters.
local COIN_SHIFT, COIN_GROWTH, COIN_TEXT = 2, 1.4, 15

-- The client draws a sum with coins further right than it tells, and wider.
-- text: as the client writes it, with "|T" for each coin, and none in colorblind mode. height: of its letters
-- Returns how much further right the middle of the sum is, and how much wider it is.
function ns.getCoinRoom(text, height)
  local _, count = text:gsub("|T", "")
  local factor = count * height / COIN_TEXT
  return COIN_SHIFT * factor, COIN_GROWTH * factor
end

-- Works out where everything in the row stands. input:
--   width: of the row
--   left, right: how many signs there are of types and of rarities
--   widest: width of the widest text that can stand in the middle, as drawn and at the present Text Size
--   textSize: the factor of Text Size
--   size: how much larger the row is than the bags, as a factor
--   prices: how many prices stand below each other
-- Returns { width, height, letters, middle, signs, gear }. letters is the factor for the texts. middle, gear and each
-- of the signs, those on the left first, are { x, y, width, height }, from the upper left corner of the row.
function ns.layOutPriceRow(input)
  local width, left, right, textSize = input.width, input.left, input.right, input.textSize
  local textHeight = NAME_HEIGHT + PRICE_HEIGHT * input.prices
  local letterHeight = textHeight - 2 * TEXT_MARGIN -- from the top of the first letters to the bottom of the last ones
  local signs = {}

  local function addSigns(count, columns, x, y)
    for index = 0, count - 1 do
      table.insert(signs, {
        x = x + index % columns * SIGN_SIZE, y = y + math.floor(index / columns) * SIGN_SIZE,
        width = SIGN_SIZE, height = SIGN_SIZE,
      })
    end
  end

  -- gearLine: the upper edge of the line of 24 in which the gear stands
  local function newPlan(height, letters, middle, gearLine)
    return {
      width = width, height = height, letters = letters, middle = middle, signs = signs,
      gear = { x = width - GEAR_EDGE - SIGN_SIZE, y = gearLine + GEAR_LOWER, width = SIGN_SIZE, height = SIGN_SIZE },
    }
  end

  -- The price between the signs, with as few lines of them as leave it enough room
  for lines = 1, MAX_LINES do
    local leftWidth = SIGN_SIZE * math.ceil(left / lines)
    local rightWidth = SIGN_SIZE * math.ceil(right / lines)
    local middleWidth = width - EDGE - leftWidth - 2 * TEXT_TO_FRAME - rightWidth - GEAR_ROOM
    if middleWidth + TOLERANCE >= input.widest then
      local height = roundUp(math.max(SIGN_SIZE * lines + 2 * EDGE, letterHeight * textSize + 2 * GAPS.toLine))
      local top = (height - SIGN_SIZE * lines) / 2
      addSigns(left, leftWidth / SIGN_SIZE, EDGE, top)
      addSigns(right, rightWidth / SIGN_SIZE, width - GEAR_ROOM - rightWidth, top)
      return newPlan(height, textSize,
        { x = EDGE + leftWidth + TEXT_TO_FRAME, y = 0, width = middleWidth, height = height }, (height - SIGN_SIZE) / 2)
    end
  end

  -- The price above the signs. Its letters get as large as the width allows, up to Text Size, but not smaller than they
  -- are in a row as large as the bags.
  local middleWidth = width - 2 * GAPS.toLine
  local letters = math.max(math.min(1, textSize) * math.min(1, 1 / input.size),
    math.min(textSize, textSize * middleWidth / input.widest))
  local signsTop = roundUp(GAPS.toLine + letterHeight * letters) + TEXT_TO_FRAME
  local columns = math.floor((width - EDGE - GEAR_ROOM_BELOW + TOLERANCE) / SIGN_SIZE)
  local between = left > 0 and right > 0 and GAPS.betweenGroups - 2 * SIGN_MARGIN or 0 -- from frame to frame
  local bottom -- of the last line
  addSigns(left, columns, EDGE, signsTop)
  if EDGE + SIGN_SIZE * (left + right) + between + GEAR_ROOM <= width + TOLERANCE then
    addSigns(right, columns, width - GEAR_ROOM - SIGN_SIZE * right, signsTop)
    bottom = signsTop + SIGN_SIZE
  else
    local rightTop = signsTop + SIGN_SIZE * math.ceil(left / columns) + between
    addSigns(right, columns, EDGE, rightTop)
    bottom = rightTop + SIGN_SIZE * math.ceil(right / columns)
  end
  return newPlan(bottom + EDGE, letters, {
    x = GAPS.toLine, y = GAPS.toLine - TEXT_MARGIN * letters, width = middleWidth, height = textHeight * letters,
  }, signsTop)
end

-- Around the bags, in units of the screen
local NARROW_WIDTH = 178 -- of a separate bag before the game shrinks it
local MIN_SCALE = 0.75
-- What the player can choose from, in percent of the bags. Also for the setting and its list on the options page.
ns.ROW_SIZES = { 80, 90, 100, 110, 125, 150 }
local SMALLEST_SIZE = ns.ROW_SIZES[1]

-- Finds the place of the row beside the open bags. bags, with all edges in units of the screen:
--   columns: the columns of bag windows from the right to the left, each { left, right, top, window, scale }.
--     top, window and scale are those of its highest window.
--   inTheWay: { left, right, top, bottom } of each bag window, and of the bank while it is open
--   screenHeight
--   rightEnd: where the action bars at the right edge of the screen begin
--   bankRight: the right edge of the bank, nil while it is closed
--   size: the chosen one, in percent
-- getLayout(width, size): what ns.layOutPriceRow returns for that width and size.
-- Returns { side, window, scale, plan }:
--   side: "above", "left" or "right" of the window, or "over" it without room at any of them. Then it belongs above the
--     window, and the client has to push it down onto the screen. On the left and on the right the upper edges are in
--     line, but the plate is never above the screen: bags can be as high as that or higher, and there too the client
--     pushes the row down.
--   scale: that of the row
--   plan: what getLayout has returned
function ns.findPriceRowSpot(bags, getLayout)
  -- Also returns whether the row with its plate is on the screen there from top to bottom, and covers nothing.
  local function lookAt(side, column, left, width, size)
    local scale = math.max(MIN_SCALE, column.scale * size / 100)
    local plan = getLayout(width / scale, scale / column.scale)
    local height, overhang = plan.height * scale, ns.ROW_PLATE_OVERHANG * scale
    local top = math.min(column.top, bags.screenHeight - overhang)
    if side == "above" then
      top = column.top + GAPS.aboveBags + height
    end

    local plateLeft, plateRight = left - overhang, left + width + overhang
    local plateTop, plateBottom = top + overhang, top - height - overhang
    local isFree = plateBottom >= 0 and plateTop <= bags.screenHeight + TOLERANCE
    for _, other in ipairs(bags.inTheWay) do
      isFree = isFree and not (plateLeft < other.right and plateRight > other.left
        and plateBottom < other.top and plateTop > other.bottom)
    end
    return { side = side, window = column.window, scale = scale, plan = plan }, isFree
  end

  for index = #ns.ROW_SIZES, 1, -1 do
    local size = ns.ROW_SIZES[index]
    if size <= bags.size then
      for _, column in ipairs(bags.columns) do
        local spot, isFree = lookAt("above", column, column.left, column.right - column.left, size)
        if isFree then return spot end
      end
    end
  end

  local rightmost, leftmost = bags.columns[1], bags.columns[#bags.columns]
  local width = NARROW_WIDTH * leftmost.scale
  local left = leftmost.left - GAPS.besideBags - width
  local spot, isFree = lookAt("left", leftmost, left, width, bags.size)
  if isFree and left - ns.ROW_PLATE_OVERHANG * spot.scale >= math.max(0, bags.bankRight or 0) then return spot end

  width = NARROW_WIDTH * rightmost.scale
  left = rightmost.right + GAPS.besideBags
  spot, isFree = lookAt("right", rightmost, left, width, bags.size)
  if isFree and left + width + ns.ROW_PLATE_OVERHANG * spot.scale <= bags.rightEnd then return spot end

  spot = lookAt("over", leftmost, leftmost.left, NARROW_WIDTH * leftmost.scale, SMALLEST_SIZE)
  return spot
end

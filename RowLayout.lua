-- The three rules of the price row: where everything in it stands, where the row itself stands, and where the tooltip
-- about closed bags does.
-- Pure Lua: no WoW globals here, so that all of them can be tested outside the game.

local _, ns = ...

-- Inside the row, in its own units
local SIGN_SIZE = 24 -- also of the gear
local EDGE = 4 -- free at the left and at the right end, and below the signs that stand under the price
local GEAR_ROOM = 32 -- from the rarities to the right end, when they stand beside the price
local GEAR_ROOM_BELOW = 30 -- the same when they stand under it, or six signs would not fit below a width of 178
local MAX_LINES = 3 -- of signs beside the price
local MIN_HEIGHT = 36
local NAME_HEIGHT, PRICE_HEIGHT = 12, 18 -- at the normal Text Size, one price each
local PADDING_BESIDE = 6 -- above and below the texts together, with the signs beside them
local PADDING_ABOVE = 4 -- the same with the signs under them
local TOP = 2 -- above the middle, with the signs under it
local MIDDLE_PADDING = 4 -- left and right of the widest text together

-- The client tells the edges of its windows with small errors. They must not cost a sign or a whole line.
local TOLERANCE = 0.01

local function roundUp(value)
  return math.ceil(value - TOLERANCE)
end

-- Works out where everything in the row stands. input:
--   width: of the row
--   left, right: how many signs there are of types and of rarities
--   widest: width of the widest text that can stand in the middle, at the present Text Size
--   textSize: the factor of Text Size
--   size: how much larger the row is than the bags, as a factor
--   prices: how many prices stand below each other
-- Returns { width, height, letters, middle, signs, gear }. letters is the factor for the texts. middle, gear and each
-- of the signs, those on the left first, are { x, y, width, height }, from the upper left corner of the row.
function ns.layOutPriceRow(input)
  local width, left, right, textSize = input.width, input.left, input.right, input.textSize
  local textHeight = NAME_HEIGHT + PRICE_HEIGHT * input.prices
  local signs = {}

  local function addSigns(count, columns, x, y, height)
    for index = 0, count - 1 do
      table.insert(signs, {
        x = x + index % columns * SIGN_SIZE, y = y + math.floor(index / columns) * height,
        width = SIGN_SIZE, height = height,
      })
    end
  end

  local function newPlan(height, letters, middle, gearY)
    return {
      width = width, height = height, letters = letters, middle = middle, signs = signs,
      gear = { x = width - EDGE - SIGN_SIZE, y = gearY, width = SIGN_SIZE, height = SIGN_SIZE },
    }
  end

  -- The price between the signs, with as few lines of them as leave it enough room
  for lines = 1, MAX_LINES do
    local leftWidth = SIGN_SIZE * math.ceil(left / lines)
    local rightWidth = SIGN_SIZE * math.ceil(right / lines)
    local middleWidth = width - EDGE - leftWidth - rightWidth - GEAR_ROOM
    if middleWidth + TOLERANCE >= input.widest + MIDDLE_PADDING then
      local height = roundUp(math.max(MIN_HEIGHT, SIGN_SIZE * lines + EDGE, textHeight * textSize + PADDING_BESIDE))
      addSigns(left, leftWidth / SIGN_SIZE, EDGE, 0, height / lines)
      addSigns(right, rightWidth / SIGN_SIZE, width - GEAR_ROOM - rightWidth, 0, height / lines)
      return newPlan(height, textSize, { x = EDGE + leftWidth, y = 0, width = middleWidth, height = height },
        (height - SIGN_SIZE) / 2)
    end
  end

  -- The price above the signs. Its letters get as large as the width allows, up to Text Size, but not smaller than they
  -- are in a row as large as the bags.
  local middleWidth = width - 2 * EDGE
  local letters = math.max(math.min(1, textSize) * math.min(1, 1 / input.size),
    math.min(textSize, textSize * middleWidth / input.widest))
  local middleHeight = roundUp(textHeight * letters) + PADDING_ABOVE
  local signsTop = TOP + middleHeight
  local columns = math.floor((width - EDGE - GEAR_ROOM_BELOW + TOLERANCE) / SIGN_SIZE)
  local lines = 1
  addSigns(left, columns, EDGE, signsTop, SIGN_SIZE)
  if left + right <= columns then
    addSigns(right, columns, width - GEAR_ROOM_BELOW - SIGN_SIZE * right, signsTop, SIGN_SIZE)
  else
    local leftLines = math.ceil(left / columns)
    lines = leftLines + math.ceil(right / columns)
    addSigns(right, columns, EDGE, signsTop + SIGN_SIZE * leftLines, SIGN_SIZE)
  end
  return newPlan(signsTop + SIGN_SIZE * lines + EDGE, letters,
    { x = EDGE, y = TOP, width = middleWidth, height = middleHeight }, signsTop)
end

-- Around the bags, in units of the screen
local GAP_ABOVE_BAGS, GAP_BESIDE_BAGS = 8, 11
local NARROW_WIDTH = 178 -- of a separate bag before the game shrinks it
local MIN_SCALE = 0.75
-- What the player can choose from, in percent of the bags. Also for the setting and its list on the options page.
ns.ROW_SIZES = { 80, 90, 100, 110, 125, 150 }
local SMALLEST_SIZE = ns.ROW_SIZES[1]

-- Returns whether something with these edges lies over the other one, which has its own as fields.
local function touches(left, right, top, bottom, other)
  return left < other.right and right > other.left and bottom < other.top and top > other.bottom
end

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
--     line, but never above the screen: bags can be higher than that, and there too the client pushes the row down.
--   scale: that of the row
--   plan: what getLayout has returned
function ns.findPriceRowSpot(bags, getLayout)
  -- Also returns whether the row is on the screen there from top to bottom, and touches nothing.
  local function lookAt(side, column, left, width, size)
    local scale = math.max(MIN_SCALE, column.scale * size / 100)
    local plan = getLayout(width / scale, scale / column.scale)
    local height = plan.height * scale
    local top = math.min(column.top, bags.screenHeight)
    if side == "above" then
      top = column.top + GAP_ABOVE_BAGS + height
    end
    local bottom = top - height

    local isFree = bottom >= 0 and top <= bags.screenHeight
    for _, other in ipairs(bags.inTheWay) do
      isFree = isFree and not touches(left, left + width, top, bottom, other)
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
  local left = leftmost.left - GAP_BESIDE_BAGS - width
  local spot, isFree = lookAt("left", leftmost, left, width, bags.size)
  if isFree and left >= math.max(0, bags.bankRight or 0) then return spot end

  width = NARROW_WIDTH * rightmost.scale
  left = rightmost.right + GAP_BESIDE_BAGS
  spot, isFree = lookAt("right", rightmost, left, width, bags.size)
  if isFree and left + width <= bags.rightEnd then return spot end

  spot = lookAt("over", leftmost, leftmost.left, NARROW_WIDTH * leftmost.scale, SMALLEST_SIZE)
  return spot
end

local HINT_GAP = 2 -- between the tooltip and the row

-- Finds the place of the tooltip about closed bags. input, with all edges in units of the screen, each { left, right,
-- top, bottom }:
--   row, sign: the whole row, and the sign that is pointed at
--   edge: which edges of sign and tooltip are in line above the row, "left" or "right"
--   side: where the row stands, from ns.findPriceRowSpot, nil without a bag window
--   inTheWay: as for ns.findPriceRowSpot. bank: which of them is the bank, nil while it is closed
--   width, height: of the tooltip
--   screenWidth
--   highest: how far up the client lets the tooltip reach
-- Returns a corner of the tooltip, such as "BOTTOMLEFT", and where on the screen it belongs, from the left and from
-- below. There it hides neither the price nor a slot, if there is such a place. If not, it rather hides a slot.
function ns.findHintSpot(input)
  local row, sign, edge, side = input.row, input.sign, input.edge, input.side
  local otherEdge = edge == "left" and "right" or "left"
  local above, below = row.top + HINT_GAP, row.bottom - HINT_GAP
  if side == "over" then return "TOP" .. edge:upper(), sign[edge], below end -- the row covers the bags anyway

  local places = {} -- the first that is free counts
  local function add(corner, x, y) table.insert(places, { corner = corner, x = x, y = y }) end
  if side == "left" then -- of the bags, so the tooltip has to run away from them
    add("TOPRIGHT", sign.right, below)
  elseif side == "right" then
    add("TOPLEFT", sign.left, below)
  end
  add("BOTTOM" .. edge:upper(), sign[edge], above)
  add("BOTTOM" .. otherEdge:upper(), sign[otherEdge], above)
  add("TOPRIGHT", row.left - HINT_GAP, row.top)
  add("TOPLEFT", row.right + HINT_GAP, row.top)

  -- The client pushes a tooltip onto the screen, so what counts is where it is then.
  -- counts: returns whether something in the way has to stay free. The row always has to.
  local function isFree(place, counts)
    local left = place.corner:find("RIGHT") and place.x - input.width or place.x
    local bottom = place.corner:find("TOP") and place.y - input.height or place.y
    left = math.max(0, math.min(left, input.screenWidth - input.width))
    bottom = math.max(0, math.min(bottom, input.highest - input.height))
    local right, top = left + input.width, bottom + input.height
    for _, other in ipairs(input.inTheWay) do
      if counts(other) and touches(left, right, top, bottom, other) then return false end
    end
    return not touches(left, right, top, bottom, row)
  end
  local function find(counts)
    for _, place in ipairs(places) do
      if isFree(place, counts) then return place end
    end
  end
  local spot = find(function() return true end) or find(function(other) return other ~= input.bank end)
    or find(function() return false end) or places[1]
  return spot.corner, spot.x, spot.y
end

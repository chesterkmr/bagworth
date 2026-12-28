-- The price row: round signs for the types of items on the left, the price in the middle, the rarities on the right,
-- and a gear at the end. Its signs and their names, its two settings, how it looks, where it stands at the bags and
-- where without them, what happens while the player points at a sign or drags it, the menu of the gear, and when the
-- row opens and closes. With the addon TradeSkillMaster, TSM for short, a second price stands below the vendor's, and
-- pointing at that says what it is and where it comes from.
-- Shows what ns.sumUp in Summary.lua returns, with every part where ns.layOutPriceRow in RowLayout.lua says, at the
-- place that ns.findPriceRowSpot there finds, and with the least distances of ns.ROW_GAPS. Does not read bags or add up
-- prices.

local _, ns = ...

-- Sizes in units of the row. Those named TEXT are heights of letters at the normal Text Size.
local NAME_TEXT, WORD_TEXT, PRICE_TEXT = 10, 12, 15
local NAME_HEIGHT, PRICE_HEIGHT = 12, 18 -- of the lines they stand in, as RowLayout.lua counts them
local PRICE_LETTERS = 12 -- how much of its line the letters of a price take, in the middle of it. Counted there too.
local TOLERANCE = 0.01 -- a text may be wider than its room by a rounding error

-- The plate behind the row, from below: a dark edge for bright ground, a thin line, and the ground. overhang: how far
-- each reaches beyond the row on all sides. Not the game's art, because its clear margins change with its height.
local PLATE_OVERHANG = ns.ROW_PLATE_OVERHANG
local PLATE = {
  { overhang = PLATE_OVERHANG, r = 0, g = 0, b = 0, alpha = 0.6 },
  { overhang = 1, r = 0.57, g = 0.45, b = 0.29, alpha = 1 },
  { overhang = 0, r = 0.05, g = 0.03, b = 0.025, alpha = 1 },
}

local SIGN_SIZE = 24
local LIGHT_SIZE, LIGHT_HOLE_SIZE = 23.6, 20.8 -- the ring around the sign that is pointed at
local RIM_SIZE = 20
local TYPE_DISC_SIZE, LEFTOVER_DISC_SIZE, RARITY_DISC_SIZE = 18.5, 18.8, 18.8
local PICTURE_FACTOR = 1.32 -- how much larger the pictures are than on a slot
local LOCK_WIDTH, LOCK_HEIGHT = 11, 13.75
local MARK_TEXT = 10 -- of the word "BoE", which is a sign and so does not follow the Text Size

local RIM_COLOR = { r = 0.29, g = 0.26, b = 0.22 }
local BLACK, WHITE = { r = 0, g = 0, b = 0 }, { r = 1, g = 1, b = 1 }
local LEFTOVER_COLOR = { r = 0.8, g = 0.8, b = 0.8 }
local COMMON_BRIGHTNESS = 0.85 -- so that the sum stays the brightest

-- What the colors of a sign are multiplied by. A faint one has no items in the bags.
-- Never dim a sign with SetAlpha: the client blends each of its pictures on its own, so the ring would shine through
-- its black hole, and the hole is what tells the rarities apart without color.
local BRIGHTNESS = { rest = 1, pointed = 1, other = 0.38 } -- other: while another one is pointed at
local FAINT_BRIGHTNESS = { rest = 0.28, pointed = 0.6, other = 0.16 }

local BAGS_ARE_EMPTY, NONE_IN_BAGS = "Bags are empty", "None in your bags"
-- No larger sum is written. Beyond it a number has no exact copper left, and the game's text could raise an error for
-- the rest. Only a wrong price from TSM gets there.
local MAX_SUM = 2 ^ 53
local AUCTION_OF_BAGS = { -- what the price from TSM is, for ns.explainAuction
  "The market value of your items, before the auction house takes its cut.",
  "Leaves out soulbound and gray items, and items without an auction price.",
}
local GEAR_ART = "common-dropdown-a-button-settings-%sshadowless" -- %s: how it is used at the moment, "" at rest

-- The signs, in the order in which they stand in the row.
--   key: that of the group in what ns.sumUp returns
--   side: "left" for types, "right" for rarities
--   isInAtFirst: whether it is in the row until the player chooses
--   class: the class of items whose name takes the place of one that is too long, left out if there is none
--   name: only if ns.signNames has none, or one that is too long for the row
--   longName: only if there is room for a longer one on the page in the options
--   hole: only for rarities, how large the hole in the ring is. The better the rarity, the smaller. Left out for none
local SIGNS = {
  { key = "weapon", side = "left", isInAtFirst = true, class = Enum.ItemClass.Weapon },
  { key = "armor", side = "left", isInAtFirst = true, class = Enum.ItemClass.Armor },
  { key = "usable", side = "left", isInAtFirst = true, class = Enum.ItemClass.Consumable },
  { key = "material", side = "left", isInAtFirst = true, class = Enum.ItemClass.Tradegoods },
  { key = "recipe", side = "left", isInAtFirst = true, class = Enum.ItemClass.Recipe },
  { key = "quest", side = "left", isInAtFirst = true, class = Enum.ItemClass.Questitem },
  { key = "leftover", side = "left", isInAtFirst = false, name = "Leftover" },
  { key = "key", side = "left", isInAtFirst = false, class = Enum.ItemClass.Key },
  { key = "bag", side = "left", isInAtFirst = false, class = Enum.ItemClass.Container },
  { key = "junk", side = "left", isInAtFirst = false },
  { key = "other", side = "left", isInAtFirst = false },
  { key = "boe", side = "left", isInAtFirst = false, name = "BoE", longName = ITEM_BIND_ON_EQUIP },
  { key = "bound", side = "left", isInAtFirst = false, name = ITEM_SOULBOUND },
  { key = Enum.ItemQuality.Poor, side = "right", isInAtFirst = true, hole = 13.6 },
  { key = Enum.ItemQuality.Common, side = "right", isInAtFirst = true, hole = 11.6 },
  { key = Enum.ItemQuality.Uncommon, side = "right", isInAtFirst = true, hole = 9.4 },
  { key = Enum.ItemQuality.Rare, side = "right", isInAtFirst = true, hole = 7 },
  { key = Enum.ItemQuality.Epic, side = "right", isInAtFirst = true, hole = 4.2 },
  { key = Enum.ItemQuality.Legendary, side = "right", isInAtFirst = true },
}
ns.rowSigns = SIGNS -- for the page of the row in the options, which has a box for each
local signByKey = {}
for _, sign in ipairs(SIGNS) do
  signByKey[sign.key] = sign
end

local LONGEST_NAME = 102 -- how wide a name may be at the normal Text Size, or it is too long for the row
local ruler = CreateFrame("Frame"):CreateFontString(nil, "ARTWORK", "BaggregateFontNormal") -- the font of the names

-- Returns the name of a sign for the page in the options, where it may be long.
function ns.getLongSignName(key)
  local sign = signByKey[key]
  if sign.side == "right" then return _G["ITEM_QUALITY" .. key .. "_DESC"] end
  return sign.longName or ns.signNames[key] or sign.name
end

-- Returns the name of a sign for the middle of the row. The game is asked for a shorter one only when it is needed.
function ns.getSignName(key)
  local sign = signByKey[key]
  local name = sign.name or ns.getLongSignName(key)

  ruler:SetFontHeight(NAME_TEXT)
  local width = ns.measureWidest(ruler, { name })
  if sign.class and width > LONGEST_NAME then
    local shortName = C_Item.GetItemClassInfo(sign.class)
    if shortName and shortName ~= "" and ns.measureWidest(ruler, { shortName }) < width then return shortName end
  end
  return name
end

-- The settings, in BaggregateDB
--   rowSize: how large the row is, in percent of the bags. Missing means 100, and so does whatever is not in
--     ns.ROW_SIZES, for example from a later version.
--   rowSigns: [key] = whether that sign is in the row, only for the signs that differ from how they are at first.
--     Missing means that none does. Anything but true and false counts as missing.

local DEFAULT_SIZE = 100

local drawAnew -- brings an open row up to date at once, see below

function ns.getRowSize()
  for _, size in ipairs(ns.ROW_SIZES) do
    if size == BaggregateDB.rowSize then return size end
  end
  return DEFAULT_SIZE
end

function ns.setRowSize(size)
  BaggregateDB.rowSize = size ~= DEFAULT_SIZE and size or nil
  drawAnew()
end

function ns.isInRow(key)
  local saved = BaggregateDB.rowSigns
  if type(saved) == "table" and type(saved[key]) == "boolean" then return saved[key] end
  return signByKey[key].isInAtFirst
end

function ns.putInRow(key, isIn)
  local saved = BaggregateDB.rowSigns
  if type(saved) ~= "table" then
    saved = {}
  end
  if isIn == signByKey[key].isInAtFirst then
    saved[key] = nil
  else
    saved[key] = isIn
  end
  BaggregateDB.rowSigns = next(saved) ~= nil and saved or nil
  drawAnew()
end

-- Puts everything on the page of the row back to how it was at first, also whether it opens with the bags and has a
-- second price.
function ns.resetRowSettings()
  BaggregateDB.rowSize, BaggregateDB.rowSigns, BaggregateDB.opensWithBags = nil, nil, nil
  ns.switchTSM(true) -- scans, so that the prices are there when the row is drawn anew
  drawAnew()
end

-- One sign, for the row and for its page in the options

local function setColor(texture, color, brightness)
  texture:SetVertexColor(color.r * brightness, color.g * brightness, color.b * brightness)
end

-- Returns a frame with the parts of every sign. Whoever creates it gives it its place.
function ns.createRowSign(parent)
  local sign = CreateFrame("Frame", nil, parent)
  sign:SetSize(SIGN_SIZE, SIGN_SIZE)

  -- Only ns.fillPriceRow shows these two.
  sign.light = ns.createCircle(sign, "BACKGROUND", LIGHT_SIZE, sign)
  sign.light:Hide()
  sign.lightHole = ns.createCircle(sign, "BACKGROUND", LIGHT_HOLE_SIZE, sign, 1)
  setColor(sign.lightHole, BLACK, 1)
  sign.lightHole:Hide()

  sign.rim = ns.createCircle(sign, "BORDER", RIM_SIZE, sign)
  sign.disc = ns.createCircle(sign, "BORDER", TYPE_DISC_SIZE, sign, 1)
  sign.hole = ns.createCircle(sign, "BORDER", TYPE_DISC_SIZE, sign, 2)
  setColor(sign.hole, BLACK, 1)
  sign.picture = sign:CreateTexture(nil, "ARTWORK")
  sign.word = sign:CreateFontString(nil, "ARTWORK", "NumberFontNormal")
  sign.word:SetFontHeight(MARK_TEXT)
  sign.word:SetPoint("CENTER", sign, "CENTER", 0, 0)
  sign.word:SetText("BoE")
  return sign
end

-- Lets the sign show what the key stands for. Sets every part each time, because the sign may have shown another one
-- before, and the player can change the colors of the rarities.
-- brightness: what every color is multiplied by, 1 for a sign that is not dimmed
function ns.drawRowSign(sign, key, brightness)
  local rimColor, discSize, discColor, discBrightness = RIM_COLOR, TYPE_DISC_SIZE, BLACK, brightness
  local isRarity, hole = signByKey[key].side == "right", signByKey[key].hole
  if isRarity then
    rimColor, discSize = BLACK, RARITY_DISC_SIZE
    discColor = ColorManager.GetColorDataForItemQuality(key) or WHITE
    if key == Enum.ItemQuality.Common then
      discBrightness = brightness * COMMON_BRIGHTNESS
    end
  elseif key == "leftover" then
    discSize, discColor = LEFTOVER_DISC_SIZE, LEFTOVER_COLOR
  end
  setColor(sign.light, WHITE, brightness)
  setColor(sign.rim, rimColor, brightness)
  sign.disc:SetSize(discSize, discSize)
  setColor(sign.disc, discColor, discBrightness)
  sign.hole:SetShown(hole ~= nil)
  if hole then
    sign.hole:SetSize(hole, hole)
  end

  sign.word:SetTextColor(brightness, brightness, brightness)
  sign.word:SetShown(key == "boe")
  local hasPicture = not isRarity and key ~= "boe"
  sign.picture:SetShown(hasPicture)
  if key == "bound" then
    sign.picture:SetAtlas("communities-icon-lock", false, nil, true) -- true: as in ns.drawPicture
    setColor(sign.picture, WHITE, brightness)
    sign.picture:SetSize(LOCK_WIDTH, LOCK_HEIGHT)
    sign.picture:SetPoint("CENTER", sign, "CENTER", 0, 0)
  elseif hasPicture then
    ns.drawPicture(sign.picture, key, sign, PICTURE_FACTOR, brightness)
  end
end

-- The row

-- One price in the middle: its name, which is shown only with two prices, and a sum or a word in its place.
local function createPrice(middle)
  return {
    name = middle:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal"),
    sum = middle:CreateFontString(nil, "ARTWORK", "NumberFontNormalLarge"),
    word = middle:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight"),
  }
end

-- Two rectangles for each layer, one shorter by 1 at both ends and the other lower by 1, so that every corner lacks one
-- unit. Each picture has a level of its own, or it would be open which of them covers the other.
local function createPlate(row)
  local level = 0
  local function addRectangle(layer, x, y)
    local rectangle = row:CreateTexture(nil, "BACKGROUND", nil, level)
    level = level + 1
    rectangle:SetRoundLayoutToNearestPixel(true) -- meant to keep the line equally thick on all sides
    rectangle:SetColorTexture(layer.r, layer.g, layer.b, layer.alpha)
    rectangle:SetPoint("TOPLEFT", row, "TOPLEFT", -x, y)
    rectangle:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", x, -y)
  end
  for _, layer in ipairs(PLATE) do
    addRectangle(layer, layer.overhang - 1, layer.overhang)
    addRectangle(layer, layer.overhang, layer.overhang - 1)
  end
end

-- Returns a row in which nothing has a place yet, with its parts in the fields middle, name, prices, sentence, gear and
-- signs, by their keys.
-- name: that of the frame, for the real row: the player can point at its signs and click its gear. Without one it is a
-- preview, in which nothing takes the mouse. The functions below draw both and do not ask which it is.
function ns.createPriceRow(parent, name)
  local row = CreateFrame("Frame", name, parent)
  createPlate(row)

  -- The texts have no width of their own, so the client never cuts them off.
  row.middle = CreateFrame("Frame", nil, row)
  row.name = row.middle:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  row.prices = { createPrice(row.middle), createPrice(row.middle) } -- the vendor's, and below it that of TSM
  row.sentence = row.middle:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight") -- in place of all prices

  row.signs = {}
  for _, sign in ipairs(SIGNS) do
    row.signs[sign.key] = ns.createRowSign(row)
    if name then
      row.signs[sign.key]:EnableMouseMotion(true)
    end
  end

  if name then
    row.gear = CreateFrame("DropdownButton", nil, row)
    row.gear.picture = row.gear:CreateTexture(nil, "ARTWORK")
    row.gear.picture:SetAllPoints(row.gear)
  else
    row.gear = row:CreateTexture(nil, "ARTWORK")
  end
  local gearPicture = row.gear.picture or row.gear
  gearPicture:SetAtlas(GEAR_ART:format(""))
  return row
end

-- What stands in front of two prices, in the order of row.prices
local function getPriceNames()
  return { BATTLE_PET_SOURCE_3, ns.AUCTION }
end

local function getMoneyText(amount)
  return GetMoneyString(math.min(amount, MAX_SUM), true)
end

-- Returns how much wider a sum counts than the client tells, and how much further left it has to hang, so that the
-- player sees it where it belongs. Both are 0 without coins.
-- text: from getMoneyText. height: of its letters. prices: how many there are. One hangs by its middle, two by their
-- right ends.
local function countCoins(text, height, prices)
  local shift, growth = ns.getCoinRoom(text, height)
  if prices == 1 then return growth, shift end
  local overhang = shift + growth / 2
  return overhang, overhang
end

-- Returns the room that the middle needs at this moment. All widths are those at the present Text Size.
--   prices: how many prices there are, 1 or 2
--   widest: the width of the widest text that can stand in the middle, for ns.layOutPriceRow. Sums count with their
--     coins as the client draws them, and two prices with their names count as one text.
--   nameWidth, sumWidth: how wide the column of the names and that of the sums have to be for everything that can stand
--     in them, so that they stay as they are from sign to sign. Both 0 with one price.
-- Changes the letters of the row, which ns.fillPriceRow sets right again.
-- summary: what ns.sumUp returns
function ns.measurePriceRow(row, summary)
  local hasTSM = summary.hasTSM
  local texts = { SELL_PRICE, BAGS_ARE_EMPTY, NONE_IN_BAGS }
  local words, sums = { SEARCH_LOADING_TEXT, ITEM_UNSELLABLE }, { getMoneyText(summary.total) }
  if hasTSM then
    table.insert(words, ns.NO_PRICE)
    table.insert(sums, getMoneyText(summary.tsmTotal))
  end
  for _, sign in ipairs(SIGNS) do
    if ns.isInRow(sign.key) then
      table.insert(texts, ns.getSignName(sign.key))
      local group = summary.groups[sign.key]
      if hasTSM and group then
        table.insert(sums, getMoneyText(group.value))
        table.insert(sums, getMoneyText(group.tsmValue))
      end
    end
  end

  local sum = row.prices[1].sum
  row.name:SetFontHeight(ns.scale(NAME_TEXT)) -- also for the words, which count at their smallest
  sum:SetFontHeight(ns.scale(PRICE_TEXT))
  local widest = ns.measureWidest(row.name, texts)
  local sumWidth = ns.measureWidest(row.name, words)
  for _, text in ipairs(sums) do -- each on its own, because the one with the widest text can have fewer coins
    local extra = countCoins(text, ns.scale(PRICE_TEXT), hasTSM and 2 or 1)
    sumWidth = math.max(sumWidth, ns.measureWidest(sum, { text }) + extra)
  end
  if not hasTSM then
    return { prices = 1, widest = math.max(widest, sumWidth), nameWidth = 0, sumWidth = 0 }
  end
  local nameWidth = ns.measureWidest(row.name, getPriceNames())
  return {
    prices = 2, widest = math.max(widest, nameWidth + ns.scale(ns.ROW_GAPS.nameToSum) + sumWidth),
    nameWidth = nameWidth, sumWidth = sumWidth,
  }
end

-- Returns what ns.layOutPriceRow does for the signs that are in the row now, and with it the fields prices, nameWidth
-- and sumWidth of need.
-- need: what ns.measurePriceRow has returned. width, size: as for ns.layOutPriceRow
local function layOut(need, width, size)
  local counts = { left = 0, right = 0 }
  for _, sign in ipairs(SIGNS) do
    if ns.isInRow(sign.key) then
      counts[sign.side] = counts[sign.side] + 1
    end
  end
  local plan = ns.layOutPriceRow({
    width = width, left = counts.left, right = counts.right, widest = need.widest, textSize = ns.scale(1), size = size,
    prices = need.prices,
  })
  plan.prices, plan.nameWidth, plan.sumWidth = need.prices, need.nameWidth, need.sumWidth
  return plan
end

local FULL_WIDTH = 430 -- of combined bags, in units of the screen

-- For a row that stands at no bag: as wide as above combined bags, in the size that the player has chosen.
-- need: what ns.measurePriceRow has returned for the row. It says everything, so the row itself is not used.
-- Returns the plan for ns.arrangePriceRow and the scale that belongs to it.
function ns.planFreeRow(_, need)
  local scale = ns.getRowSize() / 100
  return layOut(need, FULL_WIDTH / scale, scale), scale
end

-- Gives the row its size and every part its place.
-- plan: what layOut returns for the signs that are in the row now
function ns.arrangePriceRow(row, plan)
  local function put(part, place)
    part:SetSize(place.width, place.height)
    part:SetPoint("TOPLEFT", row, "TOPLEFT", place.x, -place.y)
  end

  row.plan = plan -- for ns.fillPriceRow
  row:SetSize(plan.width, plan.height)
  put(row.middle, plan.middle)
  put(row.gear, plan.gear)
  local count = 0
  for _, sign in ipairs(SIGNS) do
    local isIn = ns.isInRow(sign.key)
    row.signs[sign.key]:SetShown(isIn)
    if isIn then
      count = count + 1
      put(row.signs[sign.key], plan.signs[count])
    end
  end

  -- For ns.fillPriceRow: how large the letters of the prices are, and how wide a sum or a word may be
  row.priceLetters, row.sumRoom = plan.letters, plan.middle.width
  local edge, right = "CENTER", 0 -- by which a sum hangs, and how far that is from the middle
  if plan.prices == 2 then
    -- Two columns, the names on the left and the sums on the right, together in the middle of the middle. If they are
    -- wider than that, both get smaller. The lines keep their height, so that the name above does not move.
    local textSize = ns.scale(1)
    local width = plan.nameWidth + ns.ROW_GAPS.nameToSum * textSize + plan.sumWidth
    row.priceLetters = math.min(plan.letters, textSize * plan.middle.width / width)
    local factor = row.priceLetters / textSize
    row.sumRoom = plan.sumWidth * factor
    edge, right = "RIGHT", width * factor / 2
    for index, name in ipairs(getPriceNames()) do
      row.prices[index].name:SetText(name)
      row.prices[index].name:SetFontHeight(NAME_TEXT * row.priceLetters)
    end
  end

  -- All texts together are in the middle of the middle too. line: counted from the upper edge of the first one
  local textHeight = NAME_HEIGHT + PRICE_HEIGHT * plan.prices
  local function putText(text, line, point, x)
    local y = (textHeight / 2 - line) * plan.letters
    text:ClearAllPoints() -- it may have hung by another point
    text:SetPoint(point, row.middle, "CENTER", x, y)
    return y
  end
  putText(row.name, NAME_HEIGHT / 2, "CENTER", 0)
  putText(row.sentence, NAME_HEIGHT + PRICE_HEIGHT * plan.prices / 2, "CENTER", 0)
  row.sumEdge, row.sumRight = edge, right -- ns.fillPriceRow hangs the sums, because that depends on their coins
  for index, price in ipairs(row.prices) do
    local line = NAME_HEIGHT + PRICE_HEIGHT * (index - 0.5)
    putText(price.name, line, "LEFT", -right)
    price.y = putText(price.word, line, edge, right)
  end
end

-- Gives all these texts letters of one height and returns it. If one of them is wider than the room, all get smaller
-- until it fits.
-- minHeight: the least that they shrink to. extras: how much wider each of them counts at the first height than the
-- client tells, left out for 0
local function fitLetters(texts, height, minHeight, room, extras)
  local width = 0
  for index, text in ipairs(texts) do
    text:SetFontHeight(height)
    width = math.max(width, text:GetUnboundedStringWidth() + (extras and extras[index] or 0))
  end
  if width > room + TOLERANCE then
    height = math.max(height * room / width, minHeight)
    for _, text in ipairs(texts) do
      text:SetFontHeight(height)
    end
  end
  return height
end

-- Writes the texts and sets the look of every sign. Sets everything each time. Call ns.arrangePriceRow before the first
-- time, whenever a sign was put in or taken out, and when the number of prices changes.
-- summary: what ns.sumUp returns. pointed: the key of the sign that is pointed at, nil for none
function ns.fillPriceRow(row, summary, pointed)
  local group = pointed and summary.groups[pointed]
  -- Anything that loads counts, also for one sign: the type of such an item may not be known yet.
  local isLoading = summary.loading > 0
  local isAllLoading = isLoading and summary.total == 0

  local name = SELL_PRICE
  if pointed then
    name = ns.getSignName(pointed)
  elseif isLoading and not isAllLoading then
    name = SEARCH_LOADING_TEXT
  end
  local count, letters, room = row.plan.prices, row.plan.letters, row.plan.middle.width
  row.name:SetText(name)
  fitLetters({ row.name }, NAME_TEXT * letters, 0, room)

  local sentence -- in place of all prices
  if pointed and not group then
    sentence = NONE_IN_BAGS
  elseif summary.count == 0 then
    sentence = BAGS_ARE_EMPTY
  end
  row.sentence:SetShown(sentence ~= nil)
  if sentence then
    row.sentence:SetText(sentence)
    fitLetters({ row.sentence }, WORD_TEXT * letters, NAME_TEXT * letters, room)
  end

  local amounts = group and { group.value, group.tsmValue } or { summary.total, summary.tsmTotal }
  local sums, extras = {}, {} -- the texts of those that are shown, and how much wider they count than the client tells
  letters, room = row.priceLetters, row.sumRoom -- from here on those of the prices
  for index, price in ipairs(row.prices) do
    local isShown = index <= count and not sentence
    local isSum = amounts[index] > 0
    price.name:SetShown(isShown and count > 1)
    price.sum:SetShown(isShown and isSum)
    price.word:SetShown(isShown and not isSum) -- a zero would look final
    price.sum:SetAlpha(isLoading and ns.sizes.LOADING_ALPHA or 1)
    price.word:SetAlpha(isLoading and ns.sizes.LOADING_ALPHA or 1)
    if isShown and isSum then
      price.money = getMoneyText(amounts[index])
      price.sum:SetText(price.money)
      table.insert(sums, price.sum)
      table.insert(extras, (countCoins(price.money, PRICE_TEXT * letters, count)))
    elseif isShown then
      price.word:SetText(isLoading and SEARCH_LOADING_TEXT or index == 1 and ITEM_UNSELLABLE or ns.NO_PRICE)
      fitLetters({ price.word }, WORD_TEXT * letters, NAME_TEXT * letters, room)
    end
  end
  local height = fitLetters(sums, PRICE_TEXT * letters, 0, room, extras) -- together, so that both keep the same size
  for _, price in ipairs(row.prices) do
    if price.sum:IsShown() then
      local _, offset = countCoins(price.money, height, count)
      price.sum:ClearAllPoints() -- it may have hung by another point
      price.sum:SetPoint(row.sumEdge, row.middle, "CENTER", row.sumRight - offset, price.y)
    end
  end

  for key, sign in pairs(row.signs) do
    local isPointed = key == pointed
    local brightness = (isAllLoading or not summary.groups[key]) and FAINT_BRIGHTNESS or BRIGHTNESS
    ns.drawRowSign(sign, key, isPointed and brightness.pointed or pointed and brightness.other or brightness.rest)
    sign.light:SetShown(isPointed)
    sign.lightHole:SetShown(isPointed)
  end
end

-- Adds up what lies in the bags, for the row and for its preview. Asks each time what the items are, because what is
-- left over from a quest can change without any change in the bags.
-- items: the list from ns.startBagWatch. Returns what ns.sumUp does.
function ns.sumUpBags(items)
  for _, item in ipairs(items) do
    item.kind = ns.getSign(item)
    item.mark = ns.getMark(item, item.kind)
  end
  return ns.sumUp(items)
end

-- The row in the game

local SAME_COLUMN = 1 -- bag windows whose left edges are closer than this stand in one column
local PLACE_WITHOUT_BAGS = 440 -- from the top of the screen to the lower edge
local HINT_GAP = 6 -- between the row and its tooltip, which so does not touch the plate
local HINT_ROOM = 100 -- above the row, enough for the tooltip in large letters and the 25 that the client keeps free
local AUCTION_SECONDS = 0.3 -- until its tooltip comes, because the mouse crosses that line between types and rarities
local AUCTION_OVERHANG = 4 -- how far that line reaches beyond names and sums on both sides, and its strip at most above
-- and below them
local MENU_ABOVE = 4 -- from the upper edge of the row to the menu
local ENTRY_TEXT, ENTRY_PADDING, MIN_ENTRY_HEIGHT = 12, 8, 20 -- of the menu. The second is added to the first.

-- A plain frame that hangs on a bag window. Never let a window or a slot of the game hang on it or lie in it: the game
-- could then block moving the row, or using items, in a fight.
local priceRow = ns.createPriceRow(UIParent, "BaggregatePriceRow")
priceRow:Hide()
priceRow:SetFrameStrata("MEDIUM")
priceRow:SetToplevel(true)
priceRow:EnableMouse(true) -- so that no click falls through, also none on a sign
priceRow:SetClampedToScreen(true)
priceRow:SetClampRectInsets(-PLATE_OVERHANG, PLATE_OVERHANG, PLATE_OVERHANG, -PLATE_OVERHANG) -- the plate too
priceRow:SetMovable(true)
priceRow:SetDontSavePosition(true)
table.insert(UISpecialFrames, "BaggregatePriceRow") -- Escape closes it
ns.priceRow = priceRow

-- The game's own bar for dragging, over the middle, and only without a bag window. It has handlers of its own, so ours
-- are hooked to them.
local grip = CreateFrame("Button", nil, priceRow, "PanelDragBarTemplate")
grip:SetAllPoints(priceRow.middle)
grip:RegisterForClicks("RightButtonUp")
grip.showCursorOnHover = true

-- Where a tooltip can hang on the row, for ns.hangTooltip
local ABOVE, BELOW = { "BOTTOM", "TOP", 0, HINT_GAP }, { "TOP", "BOTTOM", 0, -HINT_GAP }
local BESIDE = { "TOPRIGHT", "TOPLEFT", -HINT_GAP, 0 } -- on the left, with the upper edges in line

-- What answers to pointing at the price from TSM beside open bags: the whole line with its name and its sum. It takes
-- no clicks, so they fall on the row. Without a bag window the grip lies there and says the same.
local auctionArea = CreateFrame("Frame", nil, priceRow)
auctionArea:Hide()
priceRow.middle:SetFrameLevel(priceRow.middle:GetFrameLevel() + 1) -- its letters lie above the strip of the area
auctionArea:SetFrameLevel(priceRow.middle:GetFrameLevel())
local auctionStrip = ns.explainAuction(auctionArea, function()
  return ns.hangTooltip(auctionArea, priceRow, { ABOVE, BESIDE, BELOW })
end, AUCTION_OF_BAGS, AUCTION_SECONDS)
auctionStrip:ClearAllPoints() -- arrange gives it a height of its own
auctionStrip:SetPoint("CENTER", auctionArea, "CENTER", 0, 0)

local items -- the last list from the bags, for redraws without a scan
local summary -- what they add up to, nil until the first drawing
local pointed -- the key of the sign that is pointed at, nil for none
local need -- what ns.measurePriceRow returned when the row last made room for it, nil to let it do so anew
local isRoomMissing = false -- whether more is needed by now, which waits until no sign is pointed at
local side -- of the bags: that of ns.findPriceRowSpot, nil without a bag window
local isDragged = false -- whether the player drags the row
local isRedrawQueued = false

-- Not IsShown: with the interface hidden the row can count as shown before OnShow ever ran. And when the interface
-- comes back, it is visible before that.
local function isDrawn()
  return priceRow:IsVisible() and summary ~= nil
end

-- Returns what ns.findPriceRowSpot needs to know, nil when no bag window is shown.
local function measureBags()
  local columns, inTheWay = {}, {}
  for _, window in ipairs(ns.bagWindows) do
    local bag = ns.measureFrame(window)
    if bag then
      table.insert(inTheWay, bag)
      local place = #columns + 1
      for index, other in ipairs(columns) do
        if math.abs(bag.left - other.left) < SAME_COLUMN then
          place = index
        end
      end
      if not columns[place] or bag.top > columns[place].top then
        columns[place] = bag -- the highest window stands for its column
      end
    end
  end
  if #columns == 0 then return end
  table.sort(columns, function(one, other) return one.left > other.left end)

  local bank = ns.measureFrame(BankFrame)
  if bank then
    table.insert(inTheWay, bank)
  end
  return {
    columns = columns, inTheWay = inTheWay, bankRight = bank and bank.right, screenHeight = UIParent:GetHeight(),
    -- The game lays out its bags from there too.
    rightEnd = UIParent:GetWidth() - EditModeUtil:GetRightActionBarWidth(),
    size = ns.getRowSize(),
  }
end

-- Says why nothing lights up, because nothing else would. The tooltip hangs on the whole row, so it does not hide the
-- price. No bag window of the game is open then, so it cannot hide a slot either.
-- key: of the sign that is pointed at
local function explainNoHighlight(key)
  local edge = signByKey[key].side:upper() -- the end of the row at which the sign is
  GameTooltip:SetOwner(priceRow.signs[key], "ANCHOR_NONE")
  if priceRow:GetTop() * priceRow:GetScale() + HINT_ROOM <= UIParent:GetHeight() then
    GameTooltip:SetPoint("BOTTOM" .. edge, priceRow, "TOP" .. edge, 0, HINT_GAP)
  else
    GameTooltip:SetPoint("TOP" .. edge, priceRow, "BOTTOM" .. edge, 0, -HINT_GAP)
  end
  GameTooltip_SetTitle(GameTooltip, "Open the game's own bags to see where these items are.", NORMAL_FONT_COLOR)
  GameTooltip:Show()
end

-- The only place that changes what is pointed at. Sets everything every time, also for the same sign.
-- key: that of the sign, nil for none
local function pointAt(key)
  ns.clearHighlight() -- first, so that no error below can leave the bags dark
  if pointed then -- the tooltip is shared: while the player points at a bag item, it belongs to that item
    ns.hideTooltip(priceRow.signs[pointed])
  end
  pointed = key
  ns.fillPriceRow(priceRow, summary, key)
  -- Once in each drawing, because all of them end here. If it was hidden and shown again, its tooltip would blink.
  auctionArea:SetShown(priceRow.prices[2].name:IsShown() and not grip:IsShown())

  local group = key and summary.groups[key]
  -- A hidden row does not hide what lies over the slots, so nothing may appear while it is hidden. Without items
  -- everything would be dark.
  if group and priceRow:IsVisible() then
    if ns.highlight(group.items) == false then -- not nil, as with the look Off
      explainNoHighlight(key)
    end
  end
  if not key and isRoomMissing then
    -- On the next frame, because between two signs the mouse leaves the first before it enters the second.
    ns.redrawPriceRow()
  end
end

-- Asks for the focus and for the place, because each alone can be wrong. A sign below another window has its place
-- under the mouse but not the focus. It gets no OnEnter, so no OnLeave would ever end its highlight. And when the row
-- has just moved under a mouse that did not, the focus may still be on the old sign.
-- While the player drags the row, none counts: the mouse may have slipped onto one.
local function findSignUnderMouse()
  if isDragged then return end
  local isOnSigns = false
  for key, sign in pairs(priceRow.signs) do
    if sign:IsMouseMotionFocus() then
      -- First, because on the edge between two signs the mouse has its place in both.
      if sign:IsShown() and sign:IsMouseOver() then return key end
      isOnSigns = true
    end
  end
  if not isOnSigns then return end

  for key, sign in pairs(priceRow.signs) do
    if sign:IsShown() and sign:IsMouseOver() then return key end
  end
end

-- Returns where the player has put the row without a bag window: its left and lower edge, in units of UIParent. Nil for
-- the middle of the screen, also when what is saved cannot be used. v0.0.10-alpha has saved the place of its panel in
-- the same field, and that still counts.
function ns.getRowPlace()
  local saved = BaggregateDB.panelPlace
  if type(saved) == "table" and type(saved.left) == "number" and type(saved.bottom) == "number" then return saved end
end

-- Ends the drag, if there is one, and keeps the place that the row has reached. Call arrange afterwards.
local function stopDragging()
  if not isDragged then return end
  isDragged, ns.isDragging = false, false
  priceRow:StopMovingOrSizing()
  SetCursor(nil)
  local scale = priceRow:GetScale()
  if priceRow:GetLeft() then -- the client may have no place to tell for a frame
    BaggregateDB.panelPlace = { left = priceRow:GetLeft() * scale, bottom = priceRow:GetBottom() * scale }
  end
end

-- Works out anew where the row stands and where everything in it does. Signs can change their places, so look
-- afterwards what is under the mouse. A dragged row only gets its size, so nothing but the mouse moves it.
local function arrange()
  ns.clearHighlight() -- first, as in pointAt, which has to follow
  if not need then
    need, isRoomMissing = ns.measurePriceRow(priceRow, summary), false
  end

  local bags = measureBags()
  grip:SetShown(bags == nil)
  local spot
  if bags then
    stopDragging() -- before the row gets another scale, in which its place would count
    spot = ns.findPriceRowSpot(bags, function(width, size) return layOut(need, width, size) end)
  else
    local plan, scale = ns.planFreeRow(priceRow, need)
    spot = { scale = scale, plan = plan }
  end
  side = spot.side

  priceRow:SetScale(spot.scale)
  ns.arrangePriceRow(priceRow, spot.plan)
  if spot.plan.prices == 2 then -- as wide as the columns, so that a longer sum does not take the mouse from it
    local width, letters = 2 * (priceRow.sumRight + AUCTION_OVERHANG), spot.plan.letters
    auctionArea:SetSize(width, PRICE_HEIGHT * letters)
    auctionArea:SetPoint("CENTER", priceRow.middle, "CENTER", 0, priceRow.prices[2].y)
    -- With large letters the strip is lower than the line, or it would come too near to the signs below it and to the
    -- line of the plate.
    auctionStrip:SetSize(width, math.min(PRICE_HEIGHT * letters, PRICE_LETTERS * letters + 2 * AUCTION_OVERHANG))
  end
  if isDragged then return end
  priceRow:ClearAllPoints()
  -- Offsets count in units of the row. Where it would stick out at the top of the screen, the client pushes it down.
  if side == "left" then
    priceRow:SetPoint("TOPRIGHT", spot.window, "TOPLEFT", -ns.ROW_GAPS.besideBags / spot.scale, 0)
  elseif side == "right" then
    priceRow:SetPoint("TOPLEFT", spot.window, "TOPRIGHT", ns.ROW_GAPS.besideBags / spot.scale, 0)
  elseif side then
    priceRow:SetPoint("BOTTOMLEFT", spot.window, "TOPLEFT", 0, ns.ROW_GAPS.aboveBags / spot.scale)
  else
    local saved = ns.getRowPlace()
    if saved then
      priceRow:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", saved.left / spot.scale, saved.bottom / spot.scale)
    else
      priceRow:SetPoint("BOTTOM", UIParent, "TOP", 0, -PLACE_WITHOUT_BAGS / spot.scale)
    end
  end
end

-- Shows what is in the bags now. Nothing moves, unless a text got too wide. And not even then while the player points
-- at a sign: that waits until pointAt asks for another redraw. Only when the second price comes or goes does the row
-- change at once, as after a click on a setting.
local function draw()
  ns.clearHighlight() -- first, as in pointAt, which follows
  summary = ns.sumUpBags(items)
  if need then
    local now = ns.measurePriceRow(priceRow, summary)
    -- Asked for both, because a long name can hide that only the column of the sums got too narrow.
    isRoomMissing = now.widest > need.widest or now.sumWidth > need.sumWidth
    if now.prices ~= need.prices or isRoomMissing and not findSignUnderMouse() then
      need = nil
    end
  end
  if not need then
    arrange()
  end
  pointAt(findSignUnderMouse())
end

-- Forgets where the player has put the row without a bag window. An open row goes back at once.
function ns.resetRowPlace()
  BaggregateDB.panelPlace = nil
  if isDrawn() then
    arrange()
    pointAt(findSignUnderMouse())
  end
end

-- For whatever changes the room that the texts need: a setting of the row, the Text Size, and colorblind mode.
function drawAnew()
  need = nil
  if isDrawn() then
    draw()
  end
end

-- Joins everything that happens in one frame into one redraw on the next, and does nothing while the row is hidden.
function ns.redrawPriceRow()
  if isRedrawQueued or not priceRow:IsVisible() then return end
  isRedrawQueued = true
  C_Timer.After(0, function()
    isRedrawQueued = false
    if isDrawn() then
      draw()
    end
  end)
end

for key, sign in pairs(priceRow.signs) do
  sign:SetScript("OnEnter", function()
    if not isDragged then
      pointAt(key)
    end
  end)
  sign:SetScript("OnLeave", function() pointAt(nil) end)
end
priceRow:SetScript("OnShow", function()
  need = nil
  ns.startBagWatch(priceRow, function(list)
    items = list
    draw()
  end)
end)
priceRow:SetScript("OnHide", function()
  stopDragging()
  pointAt(nil)
  ns.stopBagWatch(priceRow)
end)

-- Dragging the row, which is possible only while the grip is shown

local isOnGrip = false -- whether the mouse is on it

-- Both return nothing: otherwise the template would move the row as well.
grip:SetOnDragStartCallback(function()
  isDragged, ns.isDragging = true, true
  ns.hideTooltip(grip)
  priceRow:StartMoving()
  pointAt(nil)
end)
grip:SetOnDragStopCallback(function()
  if not isDragged then return end -- it has ended already, because the row was hidden or a bag has opened
  stopDragging()
  arrange() -- because bags can be in sight by now of which nobody has told
  pointAt(findSignUnderMouse())
end)
grip:SetScript("OnClick", function()
  if isDragged or not ns.getRowPlace() then return end
  ns.hideTooltip(grip)
  ns.resetRowPlace()
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
end)

-- The template sets the cursor when the mouse comes and goes, but not when the grip hides under it.
grip:HookScript("OnEnter", function() isOnGrip = true end)
grip:HookScript("OnLeave", function()
  isOnGrip = false
  if isDragged then -- at the edge of the screen the mouse goes on without the row
    SetCursor("UI_MOVE_CURSOR")
  end
end)
grip:HookScript("OnHide", function()
  if isOnGrip then -- otherwise the cursor belongs to someone else
    isOnGrip = false
    SetCursor(nil)
  end
end)
ns.addTooltip(grip, function() return ns.hangTooltip(grip, priceRow, { ABOVE, BELOW }) end, function()
  GameTooltip_SetTitle(GameTooltip, "Drag to move")
  if ns.getRowPlace() then
    GameTooltip_AddInstructionLine(GameTooltip, "<Right-click to reset>")
  end
  if priceRow.prices[2].name:IsShown() then
    ns.addAuctionLines(AUCTION_OF_BAGS, true)
  end
end)

-- The gear and its menu

local gear = priceRow.gear
local isGearPointed, isGearPressed = false, false

local function drawGear()
  local use = ""
  if isGearPointed then
    use = isGearPressed and "pressedhover-" or "hover-"
  elseif isGearPressed then
    use = "pressed-"
  elseif gear:IsMenuOpen() then
    use = "open-"
  end
  gear.picture:SetAtlas(GEAR_ART:format(use))
end

local function setGear(isPointed, isPressed)
  isGearPointed, isGearPressed = isPointed, isPressed
  drawGear()
end

-- Hooked, because this type of button has handlers of its own, which open the menu when the mouse goes down.
gear:HookScript("OnEnter", function() setGear(true, isGearPressed) end)
gear:HookScript("OnLeave", function() setGear(false, isGearPressed) end)
gear:HookScript("OnMouseDown", function() setGear(isGearPointed, true) end)
gear:HookScript("OnMouseUp", function() setGear(isGearPointed, false) end)
gear:HookScript("OnShow", function() setGear(false, false) end) -- the row may have been hidden under the mouse
gear:RegisterCallback(DropdownButtonMixin.Event.OnMenuOpen, drawGear, gear)
gear:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, drawGear, gear)

-- Above the row and not only above the gear, so that the menu covers neither signs nor price. Without room there the
-- game turns it over by itself.
gear:SetMenuAnchor(AnchorUtil.CreateAnchor("BOTTOMRIGHT", priceRow, "TOPRIGHT", 0, MENU_ABOVE))

-- A click comes through here too. With both trackers switched off the menu would have only one entry, so the click does
-- at once what that entry does.
function gear:OpenMenu()
  if ns.getGoldStatus().isOff and ns.getXPStatus().isOff then
    ns.openRowOptions()
  else
    DropdownButtonMixin.OpenMenu(self)
  end
end

-- The menu does not follow the Text Size by itself. Returns nothing, so that the menu measures the entry.
local function fitEntry(entry)
  local text = entry.fontString
  text:SetFontObject("BaggregateFontHighlight")
  text:SetHeight(math.max(MIN_ENTRY_HEIGHT, ns.scale(ENTRY_TEXT) + ENTRY_PADDING))
  text:SetTextToFit(text:GetText())
end

-- The game fills the menu anew each time it opens.
local function fillMenu(_, menu)
  local function addTracker(name, getStatus, toggle)
    if getStatus().isOff then return end
    menu:CreateCheckbox(name, function() return getStatus().isOpen end, function()
      toggle(true) -- without a sound, because the entry makes one. Returns nothing, so that the menu stays open.
    end):AddInitializer(fitEntry)
  end
  addTracker("Gold tracker", ns.getGoldStatus, ns.toggleTracker)
  addTracker("XP tracker", ns.getXPStatus, ns.toggleXP)
  menu:CreateDivider()
  menu:CreateButton(OPTIONS, ns.openRowOptions):AddInitializer(fitEntry) -- from Options.lua. A click closes the menu.
end

-- Opening and closing

-- What the command and the coin do, and a click at the minimap while both trackers are switched off.
function ns.togglePriceRow()
  priceRow:SetShown(not priceRow:IsShown())
end

-- Runs after the game has laid out its bag windows, which it does whenever one opens, closes or moves.
-- Only the first bag opens the row and only the last one closes it. In between it stays as the player leaves it.
-- When the player swaps a bag or switches between combined and separate bags, the game closes the bags and opens them
-- again in one frame. Nothing tells that they will come back, so the row closes too. leftOpen says how it was.
-- When the whole interface is hidden, for example by a movie, no bag has closed. The row comes back with it.
-- BaggregateDB.opensWithBags: false if the first bag should not open it. Anything else counts as on.
local bagsWereOpen = false
local leftOpen -- whether the row was open when the last bag closed, nil from the next frame on
local isBehindBags = false -- until the next frame, because the game may raise the bags after the row has opened
local function followBags()
  if not UIParent:IsShown() then return end
  local bagsAreOpen = false
  for _, window in ipairs(ns.bagWindows) do
    if window:IsVisible() and window:GetID() ~= Enum.BagIndex.Keyring then
      bagsAreOpen = true
    end
  end
  if bagsAreOpen ~= bagsWereOpen then
    bagsWereOpen, isBehindBags = bagsAreOpen, bagsAreOpen
    if not bagsAreOpen then
      leftOpen = priceRow:IsShown()
      priceRow:Hide()
    elseif leftOpen or leftOpen == nil and BaggregateDB.opensWithBags ~= false then
      priceRow:Show()
    end
  end
  if isDrawn() then
    arrange()
    pointAt(findSignUnderMouse()) -- other items can glow now, although no sum has changed
  end
end

-- Follows the bags once more on the next frame, if the game has laid them out or the bank is open by then.
-- Where nothing beside the bags has room, row and bags overlap, and the game raises a bag window only after the row has
-- opened. So this look raises the row, but only when it has just come there: bags that are clicked later, or a window
-- that is put on them, stay in front.
-- hadRoom: whether the row did not lie over the bags before.
local isLookQueued, wereBagsLaidOut = false, false
local function queueLook(hadRoom)
  if isLookQueued then return end
  isLookQueued = true
  C_Timer.After(0, function()
    isLookQueued = false
    if wereBagsLaidOut or BankFrame:IsVisible() then
      wereBagsLaidOut = false
      followBags()
      if (isBehindBags or hadRoom) and side == "over" and priceRow:IsVisible() then
        priceRow:Raise()
      end
      isBehindBags = false
    end
    leftOpen = nil -- last, because the look itself may find the bags closed
  end)
end

-- Gives the gear its menu and lets the row follow the bags. Call this once, when the saved settings are there, because
-- the bags open the row and that needs them.
function ns.startPriceRow()
  gear:SetupMenu(fillMenu)
  hooksecurefunc("UpdateContainerFrameAnchors", function()
    local hadRoom = side ~= "over"
    need = nil -- when the bags move, the signs may also go back to fewer lines
    followBags()
    wereBagsLaidOut = true
    queueLook(hadRoom) -- another addon may move the bags after this
  end)
  -- The game may close the bags while the interface is hidden, and then lays out nothing when it comes back.
  EventRegistry:RegisterCallback("UI.TopLevelParentShown", function()
    wereBagsLaidOut = true
    queueLook()
  end, priceRow)
  -- Open bags are not laid out again when the bank opens, which may take the room beside them.
  -- The bank window opens at this event and has its final width only at the end of it, so look a frame later.
  -- The event also comes at a vendor or a mailbox.
  priceRow:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
  priceRow:SetScript("OnEvent", function() queueLook(side ~= "over") end)

  EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", ns.redrawPriceRow, priceRow)
  EventRegistry:RegisterCallback("Baggregate.TextSize", drawAnew, priceRow)
  CVarCallbackRegistry:RegisterCallback("colorblindMode", drawAnew, priceRow)
end

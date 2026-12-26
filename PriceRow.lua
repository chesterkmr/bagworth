-- The price row: round signs for the types of items on the left, the price in the middle, the rarities on the right,
-- and a gear at the end. Its signs and their names, its two settings, and how it looks.
-- Shows what ns.sumUp in Summary.lua returns, with every part where ns.layOutPriceRow in RowLayout.lua says. Does not
-- read bags or add up prices.

local _, ns = ...

-- Sizes in units of the row. Those named TEXT are heights of letters at the normal Text Size.
local PLATE_OVERHANG_X, PLATE_OVERHANG_Y = 10, 3 -- as in the game's menus
local NAME_TEXT, WORD_TEXT, PRICE_TEXT = 10, 12, 15
local NAME_HEIGHT, PRICE_HEIGHT = 12, 18 -- of the lines they stand in, as RowLayout.lua counts them
local TEXT_PADDING = 3 -- left and right of a text that had to get smaller
local TOLERANCE = 0.01 -- a text may be wider than the middle by a rounding error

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

-- The signs, in the order in which they stand in the row.
--   key: that of the group in what ns.sumUp returns
--   side: "left" for types, "right" for rarities
--   isInAtFirst: whether it is in the row until the player chooses
--   class: the class of items whose name takes the place of one that is too long, left out if there is none
--   name: only if ns.signNames has none, or one that is too long for the row
--   hole: only for rarities, how large the hole in the ring is. The better the rarity, the smaller. Left out for none
local SIGNS = {
  { key = "weapon", side = "left", isInAtFirst = true, class = Enum.ItemClass.Weapon },
  { key = "armor", side = "left", isInAtFirst = true, class = Enum.ItemClass.Armor },
  { key = "usable", side = "left", isInAtFirst = true, class = Enum.ItemClass.Consumable },
  { key = "material", side = "left", isInAtFirst = true, class = Enum.ItemClass.Tradegoods },
  { key = "recipe", side = "left", isInAtFirst = true, class = Enum.ItemClass.Recipe },
  { key = "quest", side = "left", isInAtFirst = true, class = Enum.ItemClass.Questitem },
  { key = "leftover", side = "left", isInAtFirst = false, name = "Left over" },
  { key = "key", side = "left", isInAtFirst = false, class = Enum.ItemClass.Key },
  { key = "bag", side = "left", isInAtFirst = false, class = Enum.ItemClass.Container },
  { key = "junk", side = "left", isInAtFirst = false },
  { key = "other", side = "left", isInAtFirst = false },
  { key = "boe", side = "left", isInAtFirst = false, name = "BoE" },
  { key = "bound", side = "left", isInAtFirst = false, name = ITEM_SOULBOUND },
  { key = Enum.ItemQuality.Poor, side = "right", isInAtFirst = true, hole = 13.6 },
  { key = Enum.ItemQuality.Common, side = "right", isInAtFirst = true, hole = 11.6 },
  { key = Enum.ItemQuality.Uncommon, side = "right", isInAtFirst = true, hole = 9.4 },
  { key = Enum.ItemQuality.Rare, side = "right", isInAtFirst = true, hole = 7 },
  { key = Enum.ItemQuality.Epic, side = "right", isInAtFirst = true, hole = 4.2 },
  { key = Enum.ItemQuality.Legendary, side = "right", isInAtFirst = true },
}
local signByKey = {}
for _, sign in ipairs(SIGNS) do
  signByKey[sign.key] = sign
end

local LONGEST_NAME = 102 -- how wide a name may be at the normal Text Size, or it is too long for the row
local ruler = CreateFrame("Frame"):CreateFontString(nil, "ARTWORK", "BaggregateFontNormal") -- the font of the names

-- Returns the name of a sign for the middle of the row. The game is asked for a shorter one only when it is needed.
function ns.getSignName(key)
  local sign = signByKey[key]
  local name = sign.name or ns.signNames[key]
  if sign.side == "right" then
    name = _G["ITEM_QUALITY" .. key .. "_DESC"]
  end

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

function ns.getRowSize()
  for _, size in ipairs(ns.ROW_SIZES) do
    if size == BaggregateDB.rowSize then return size end
  end
  return DEFAULT_SIZE
end

function ns.setRowSize(size)
  BaggregateDB.rowSize = size ~= DEFAULT_SIZE and size or nil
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
end

-- Puts everything on the page of the row back to how it was at first, also whether it opens with the bags.
function ns.resetRowSettings()
  BaggregateDB.rowSize, BaggregateDB.rowSigns, BaggregateDB.opensWithBags = nil, nil, nil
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

-- One price in the middle: a sum, or a word in its place.
local function createPrice(middle)
  return {
    sum = middle:CreateFontString(nil, "ARTWORK", "NumberFontNormalLarge"),
    word = middle:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight"),
  }
end

-- Returns a row in which nothing has a place yet, with its parts in the fields middle, name, prices, signs, by their
-- keys, and gear.
-- name: that of the frame, for the real row: the player can point at its signs and click its gear. Without one it is a
-- preview, in which nothing takes the mouse. The functions below draw both and do not ask which it is.
function ns.createPriceRow(parent, name)
  local row = CreateFrame("Frame", name, parent)
  local plate = row:CreateTexture(nil, "BACKGROUND")
  plate:SetAtlas("common-dropdown-bg")
  plate:SetPoint("TOPLEFT", row, "TOPLEFT", -PLATE_OVERHANG_X, PLATE_OVERHANG_Y)
  plate:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", PLATE_OVERHANG_X, -PLATE_OVERHANG_Y)

  -- The texts have no width of their own, so the client never cuts them off.
  row.middle = CreateFrame("Frame", nil, row)
  local light = row.middle:CreateTexture(nil, "BACKGROUND")
  light:SetAtlas("UI-Character-Info-ItemLevel-Bounce")
  light:SetAllPoints(row.middle)
  row.name = row.middle:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  row.prices = { createPrice(row.middle) } -- from the top down

  row.signs = {}
  for _, sign in ipairs(SIGNS) do
    row.signs[sign.key] = ns.createRowSign(row)
    if name then
      row.signs[sign.key]:EnableMouseMotion(true)
    end
  end

  local gearPicture
  if name then
    row.gear = CreateFrame("DropdownButton", nil, row)
    gearPicture = row.gear:CreateTexture(nil, "ARTWORK")
    gearPicture:SetAllPoints(row.gear)
  else
    row.gear = row:CreateTexture(nil, "ARTWORK")
    gearPicture = row.gear
  end
  gearPicture:SetAtlas("common-dropdown-a-button-settings-shadowless")
  return row
end

-- Returns the width of the widest text that can stand in the middle at this moment, for "widest" of
-- ns.layOutPriceRow: the sum of everything, "Sell Price", the names of the signs that are in the row, and all words.
-- Changes the letters of the row, which ns.fillPriceRow sets right again.
-- summary: what ns.sumUp returns
function ns.measurePriceRow(row, summary)
  -- The words count at their smallest, which is the size of a name.
  local texts = { SELL_PRICE, SEARCH_LOADING_TEXT, ITEM_UNSELLABLE, BAGS_ARE_EMPTY, NONE_IN_BAGS }
  for _, sign in ipairs(SIGNS) do
    if ns.isInRow(sign.key) then
      table.insert(texts, ns.getSignName(sign.key))
    end
  end
  row.name:SetFontHeight(ns.scale(NAME_TEXT))
  local widest = ns.measureWidest(row.name, texts)
  for _, price in ipairs(row.prices) do
    price.sum:SetFontHeight(ns.scale(PRICE_TEXT))
    widest = math.max(widest, ns.measureWidest(price.sum, { GetMoneyString(summary.total, true) }))
  end
  return widest
end

-- Gives the row its size and every part its place.
-- plan: what ns.layOutPriceRow returns for the signs that are in the row now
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

  -- Name and prices are one block in the middle of the middle. line: counted from the upper edge of the block
  local blockHeight = NAME_HEIGHT + PRICE_HEIGHT * #row.prices
  local function putText(text, line)
    text:SetPoint("CENTER", row.middle, "CENTER", 0, (blockHeight / 2 - line) * plan.letters)
  end
  putText(row.name, NAME_HEIGHT / 2)
  for index, price in ipairs(row.prices) do
    local line = NAME_HEIGHT + PRICE_HEIGHT * (index - 0.5)
    putText(price.sum, line)
    putText(price.word, line)
  end
end

-- Writes a text of the middle. If it is wider than the middle, its letters get smaller until it fits.
-- height: of the letters at the normal Text Size. minHeight: the least that they shrink to, 0 if left out
local function write(row, text, content, height, minHeight)
  local letters, room = row.plan.letters, row.plan.middle.width
  text:SetText(content)
  text:SetFontHeight(height * letters)
  local width = text:GetUnboundedStringWidth()
  if width > room + TOLERANCE then
    text:SetFontHeight(math.max(height * (room - 2 * TEXT_PADDING) / width, minHeight or 0) * letters)
  end
end

-- Returns the word that stands in place of a sum, nil if the sum does.
-- group: that of the sign pointed at, nil without items. amount: the sum in copper
local function findWord(summary, isPointing, group, amount)
  if isPointing and not group then return NONE_IN_BAGS end
  if summary.count == 0 then return BAGS_ARE_EMPTY end
  if amount > 0 then return end
  return summary.loading > 0 and SEARCH_LOADING_TEXT or ITEM_UNSELLABLE -- a zero would look final
end

-- Writes the texts and sets the look of every sign. Sets everything each time. Call ns.arrangePriceRow before the first
-- time and whenever a sign was put in or taken out.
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
  write(row, row.name, name, NAME_TEXT)

  local amounts = { group and group.value or summary.total } -- one for each of row.prices
  for index, price in ipairs(row.prices) do
    local word = findWord(summary, pointed ~= nil, group, amounts[index])
    if word then
      write(row, price.word, word, WORD_TEXT, NAME_TEXT)
    else
      write(row, price.sum, GetMoneyString(amounts[index], true), PRICE_TEXT)
    end
    local alpha = isLoading and word ~= NONE_IN_BAGS and ns.sizes.LOADING_ALPHA or 1
    price.word:SetAlpha(alpha)
    price.word:SetShown(word ~= nil)
    price.sum:SetAlpha(alpha)
    price.sum:SetShown(word == nil)
  end

  for key, sign in pairs(row.signs) do
    local isPointed = key == pointed
    local brightness = (isAllLoading or not summary.groups[key]) and FAINT_BRIGHTNESS or BRIGHTNESS
    ns.drawRowSign(sign, key, isPointed and brightness.pointed or pointed and brightness.other or brightness.rest)
    sign.light:SetShown(isPointed)
    sign.lightHole:SetShown(isPointed)
  end
end

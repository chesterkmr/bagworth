-- Run from the repo root: luajit tests/spacing_test.lua
-- Keeps what the owner asked for on 2026-12-27: nothing in the price row touches. Loads Summary.lua, RowLayout.lua and
-- PriceRow.lua, and has the price row drawn above a bag with room for it, for many sums, numbers of signs, sizes, Text
-- Sizes and languages. Then it takes the edges of everything that the player sees there, and compares each two parts
-- with the least distance between them, and with two prices also the light strip behind the second one. All numbers are
-- written out here from the build-sheet.md of the change space-price-row, "Least distances" and "Measured", and its
-- mockup, those of the strip from that of name-auction-prices. Never take one of them from the addon: a wrong number
-- there has to be found here. That the thin line of the plate runs along the edge of the row is checked in
-- tests/row_test.lua.

local standIns = dofile("tests/own_frames.lua")

-- The least distances, in units of the row. The last three grow and shrink with the letters.
local TEXT_TO_SIGN, TEXT_TO_GEAR, TO_LINE = 12, 12, 7
local SIGN_TO_SIGN, TYPES_TO_RARITIES = 4, 8
local SIGN_TO_GEAR_BESIDE, SIGN_TO_GEAR_BELOW = 12, 6 -- with the signs beside the price, and below it
local NAME_TO_PRICE, PRICE_TO_PRICE, NAME_TO_SUM = 4, 5, 8
local STRIP_TO_SIGN, STRIP_TO_LINE = 8, 3 -- of the light strip behind the second price, the first also to the gear
local TOLERANCE = 0.05 -- because the client tells rounded widths

-- What the player sees. RADIUS: of the circle in the middle of a sign.
local RADIUS = 10
local GEAR_LEFT, GEAR_TOP, GEAR_WIDTH, GEAR_HEIGHT = 3.25, 0.65, 17.5, 16.7 -- its art in its frame

-- A sum with letters of 15: how wide digits, blanks and coins are, a coin with the gap before and behind it. The client
-- tells 1.4 less for each coin, and draws the sum so that it ends 2.7 for each coin beyond the end that it tells. The
-- last coin ends .85 before that: 17.75 - 4.1 - 12.8.
local SUM_TEXT, SUM_HEIGHT = 15, 12
local DIGIT, BLANK, COIN, COIN_MARGIN = 7.5, 4.1, 17.75, 0.85
local UNITS = { g = 7.5, s = 6.8, c = 6.8 } -- the letters in place of coins
local NOT_TOLD, OVERHANG = 1.4, 2.7

-- Gold and white texts: how wide each letter is, in thousandths of the height, and 580 for all others. They are a tenth
-- wider than that, words in capitals 3 in a hundred. They reach from .29 of the height above the middle of their line
-- to .43 below it.
local LETTERS = {
  [" "] = 278, ['"'] = 355, ["'"] = 191, ["("] = 333, [")"] = 333, [","] = 278, ["-"] = 333, ["."] = 278, ["/"] = 278,
  A = 667, B = 667, C = 722, D = 722, E = 667, F = 611, G = 778, H = 722, I = 278, J = 500, K = 667, L = 556, M = 833,
  N = 722, O = 778, P = 667, Q = 778, R = 722, S = 667, T = 611, U = 722, V = 667, W = 944, X = 667, Y = 667, Z = 611,
  c = 500, f = 278, i = 222, j = 222, k = 500, l = 222, m = 833, r = 333, s = 500, t = 278, v = 500, w = 722, x = 500,
  y = 500, z = 500,
}
local OTHER_LETTER = 580
local TEXT_ABOVE, TEXT_BELOW = 0.29, 0.43

local wordWidths, sumWidths, coinCounts = {}, {}, {} -- by text, with letters of 1 and of SUM_TEXT
local function getWordWidth(text)
  if not wordWidths[text] then
    local width = 0
    for letter in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
      width = width + (LETTERS[letter] or OTHER_LETTER)
    end
    wordWidths[text] = width / 1000 * (text:find("^%u+$") and 1.03 or 1.1)
  end
  return wordWidths[text]
end
-- How wide a sum is drawn, and how many coins it has
local function getSumWidth(text)
  if not sumWidths[text] then
    local rest, count = text:gsub("|T.-|t", "*")
    local width = 0
    for sign in rest:gmatch(".") do
      width = width + (sign == "*" and COIN or UNITS[sign] or (sign == "," or sign == " ") and BLANK or DIGIT)
    end
    sumWidths[text], coinCounts[text] = width, count
  end
  return sumWidths[text], coinCounts[text]
end

-- The game, as far as these three files need it. What a case changes is in state.

local state = { textSize = 1, isColorblind = false }
local game = {}
local created, Own, createFrame = standIns.newFrames(game)
standIns.addPlaces(game, Own, {})

-- Simpler than in the other tests, because everything here is done many thousand times. An anchor is kept in the part
-- itself. A text that hangs by two points stops the test.
function Own:ClearAllPoints() self.point, self.covers = nil, nil end
function Own:SetPoint(point, relativeTo, relativePoint, x, y)
  assert(not self.isText or not self.point or self.point == point, "a text hangs by two points")
  self.point, self.relativeTo, self.relativePoint, self.x, self.y = point, relativeTo, relativePoint, x, y
end
function Own:SetShown(shown) self.shown = shown end
function Own:SetFontHeight(height) self.fontHeight = height end
function Own:CreateFontString(_, _, font)
  local text = Own.CreateTexture(self)
  text.isText, text.isSum = true, font == "NumberFontNormalLarge"
  return text
end
for _, name in ipairs({ "SetVertexColor", "SetTextColor", "SetAlpha", "SetAtlas" }) do
  Own[name] = function() end
end
-- As the client tells it. It rounds up what it tells of a sum, but does not hang it by the rounded width.
function Own:GetUnboundedStringWidthForText(text)
  if not self.isSum then return getWordWidth(text) * self.fontHeight end
  local width, count = getSumWidth(text)
  return math.ceil((width - NOT_TOLD * count) * self.fontHeight / SUM_TEXT - 1e-9)
end
function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end

-- As Blizzard_SharedXML/FormattingUtil.lua:72 writes it, with the strings of the client dump for its coins
local function getMoneyString(copper)
  local parts = {}
  for index, coin in ipairs({ { 10000, "g", "Gold" }, { 100, "s", "Silver" }, { 1, "c", "Copper" } }) do
    local count = math.floor(copper / coin[1])
    copper = copper % coin[1]
    if count > 0 or index == 3 and #parts == 0 then
      local digits = ("%d"):format(count):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
      table.insert(parts, digits .. (state.isColorblind and coin[2]
        or "|TInterface\\MoneyFrame\\UI-" .. coin[3] .. "Icon:0:0:2:0|t"))
    end
  end
  return table.concat(parts, " ")
end

local uiParent = createFrame("Frame")
uiParent.width, uiParent.height = 5000, 5000 -- so that there is room above every bag
local globals = {
  ipairs = ipairs, pairs = pairs, next = next, type = type, table = table, math = math,
  UIParent = uiParent, UISpecialFrames = {}, GetMoneyString = getMoneyString, BaggregateDB = {},
  Enum = {
    ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
    ItemClass = { Consumable = 0, Container = 1, Weapon = 2, Armor = 4, Tradegoods = 7, Recipe = 9, Questitem = 12,
      Key = 13 },
  },
  ColorManager = { GetColorDataForItemQuality = function() return { r = 1, g = 1, b = 1 } end },
  C_Item = { GetItemClassInfo = function() end },
  BankFrame = false, EditModeUtil = { GetRightActionBarWidth = function() return 0 end },
  ITEM_BIND_ON_EQUIP = "Binds when equipped", ITEM_SOULBOUND = "Soulbound",
  ITEM_UNSELLABLE = "No sell price", SEARCH_LOADING_TEXT = "Loading...",
  ITEM_QUALITY0_DESC = "Poor", ITEM_QUALITY1_DESC = "Common", ITEM_QUALITY2_DESC = "Uncommon",
  ITEM_QUALITY3_DESC = "Rare", ITEM_QUALITY4_DESC = "Epic", ITEM_QUALITY5_DESC = "Legendary",
}
for name, value in pairs(standIns.newMenus(game, createFrame, uiParent)) do globals[name] = value end
local environment = standIns.strict("_G", globals)
globals._G = environment

local bag -- the edges of the one that is open
local items -- what lies in it
local area, strip -- what answers to pointing at the second price, and the light behind it

-- What the three files take from others of the addon. Both words and the function for widths are as in UI.lua.
local ns = {
  AUCTION = "Auction", NO_PRICE = "No price",
  signNames = {
    weapon = "Weapons", armor = "Armor", usable = "Consumables", material = "Reagents", recipe = "Recipes",
    quest = "Quest Items", key = "Key", bag = "Bags", junk = "Other gray items", other = "Everything else",
  },
  scale = function(value) return value * state.textSize end,
  addTooltip = function() end, drawPicture = function() end, clearHighlight = function() end,
  sizes = { LOADING_ALPHA = 0.5 },
  bagWindows = { true }, measureFrame = function(window) return window and bag end,
  startBagWatch = function(_, callback) callback(items) end,
  getSign = function(item) return item.kind end, getMark = function() end,
}
function ns.explainAuction(newArea) -- as in UI.lua the strip is as large as the area until PriceRow.lua changes that
  area, strip = newArea, createFrame("Frame", nil, newArea)
  strip:SetAllPoints(newArea)
  return strip
end
function ns.measureWidest(fontString, texts)
  local width = 0
  for _, text in ipairs(texts) do
    width = math.max(width, math.ceil(fontString:GetUnboundedStringWidthForText(text)))
  end
  return width
end
function ns.createCircle(parent, _, size)
  local circle = createFrame("Frame", nil, parent)
  circle.width, circle.height = size, size
  return circle
end
standIns.loadFiles(game, { files = { "Summary.lua", "RowLayout.lua", "PriceRow.lua" } }, environment, ns)

local TYPES = {
  "weapon", "armor", "usable", "material", "recipe", "quest", "leftover", "key", "bag", "junk", "other", "boe", "bound",
}
local row = ns.priceRow

-- Each text and each frame of the row is known here, so none that is added later stays unmeasured. Its pictures, which
-- are those of the plate, are in tests/row_test.lua.
do
  local isKnown = {
    [row.middle] = true, [row.gear] = true, [row.name] = true, [row.sentence] = true, [area] = true,
  }
  for _, sign in pairs(row.signs) do isKnown[sign] = true end
  for _, price in ipairs(row.prices) do
    isKnown[price.name], isKnown[price.sum], isKnown[price.word] = true, true, true
  end
  for _, object in ipairs(created) do
    local isInRow = (object.parent == row or object.parent == row.middle)
      and object.template ~= "PanelDragBarTemplate" -- which nobody sees
    assert(not isInRow or isKnown[object] or not (object.isText or object.frameType),
      "a part of the row is not measured here")
  end
  for key, sign in pairs(row.signs) do assert(sign.rim.width == 2 * RADIUS, "another circle in the sign of " .. key) end
end

-- What the player sees, as { what, left, right, top, bottom } from the upper left corner of the row. The tables are
-- used again for each case. The signs have their middle in x and y instead.

local signs, texts, gear = {}, {}, { what = "the gear" }
local signCount, textCount = 0, 0

-- Where a frame begins that hangs by its upper left corner on that of the row
local function getCorner(frame)
  assert(frame.point == "TOPLEFT" and frame.relativeTo == row and frame.relativePoint == "TOPLEFT",
    "a frame hangs on something else")
  return frame.x, -frame.y
end
-- line: 0 for the name above both prices, nil for a sentence in place of all prices
local function addText(what, text, line, isPrice, middleX, middleY)
  if not text.shown then return end
  assert(text.relativeTo == row.middle and text.relativePoint == "CENTER", "a text hangs on something else")
  textCount = textCount + 1
  local part = texts[textCount] or {}
  texts[textCount] = part
  part.what, part.text, part.line, part.isPrice = what, text.text, line, isPrice
  local x, y, height = middleX + text.x, middleY - text.y, text.fontHeight
  local drawn, told, beyond, margin
  if text.isSum then
    local width, count = getSumWidth(text.text)
    local factor = height / SUM_TEXT
    drawn, told = width * factor, (width - NOT_TOLD * count) * factor
    beyond, margin = OVERHANG * count * factor, count > 0 and COIN_MARGIN * factor or 0
    part.top, part.bottom = y - SUM_HEIGHT / 2 * factor, y + SUM_HEIGHT / 2 * factor
  else
    drawn, beyond, margin = text:GetUnboundedStringWidth(), 0, 0
    told = drawn
    part.top, part.bottom = y - TEXT_ABOVE * height, y + TEXT_BELOW * height
  end
  local right = (text.point == "RIGHT" and x or text.point == "LEFT" and x + told or x + told / 2) + beyond
  part.left, part.right = right - drawn, right - margin
end

local case -- what is played at the moment, for the message
local function fail(one, other, distance, least)
  local function name(part)
    if type(part) == "string" then return part end
    return part.what .. (part.text and (' "%s"'):format((part.text:gsub("|T.-UI%-(%a-)Icon.-|t", " %1"))) or "")
  end
  error(("%s and %s: %.2f free, at least %.2f are needed. %s"):format(name(one), name(other), distance, least, case()),
    0)
end
local function expectFree(one, other, distance, least)
  if distance < least - TOLERANCE then fail(one, other, distance, least) end
end
local function getDistance(x, y) -- between two boxes that are so far apart on both ways, below 0 if they overlap
  if x > 0 and y > 0 then return math.sqrt(x * x + y * y) end
  return math.max(x, y)
end
local function getBoxDistance(one, other)
  return getDistance(math.max(one.left - other.right, other.left - one.right),
    math.max(one.top - other.bottom, other.top - one.bottom))
end
local function getCircleDistance(sign, box)
  local x = math.max(box.left - sign.x, sign.x - box.right, 0)
  local y = math.max(box.top - sign.y, sign.y - box.bottom, 0)
  return math.sqrt(x * x + y * y) - RADIUS
end

-- Compares each two parts of the row as it is now.
-- keys: of the signs that are in it, types first. typeCount: how many of them are types
local function measureRow(keys, typeCount)
  local width, height = row.width, row.height
  local function expectInLine(part, left, right, top, bottom)
    expectFree(part, "the line of the plate", math.min(left, width - right, top, height - bottom), TO_LINE)
  end

  local middleLeft, middleTop = getCorner(row.middle)
  local middleX, middleY = middleLeft + row.middle.width / 2, middleTop + row.middle.height / 2
  textCount = 0
  addText("the name", row.name, 0, false, middleX, middleY)
  addText("the sentence", row.sentence, nil, true, middleX, middleY)
  for line, price in ipairs(row.prices) do
    addText("the name of price " .. line, price.name, line, false, middleX, middleY)
    addText("price " .. line, price.sum, line, true, middleX, middleY)
    addText("price " .. line, price.word, line, true, middleX, middleY)
  end
  local gearLeft, gearTop = getCorner(row.gear)
  gear.left, gear.top = gearLeft + GEAR_LEFT, gearTop + GEAR_TOP
  gear.right, gear.bottom = gear.left + GEAR_WIDTH, gear.top + GEAR_HEIGHT
  expectInLine(gear, gear.left, gear.right, gear.top, gear.bottom)

  signCount = #keys
  local isBelow = false -- whether the signs stand below the price
  for index = 1, signCount do
    local sign, frame = signs[index] or {}, row.signs[keys[index]]
    signs[index] = sign
    assert(frame.shown, "a sign is missing")
    local left, top = getCorner(frame)
    sign.what, sign.isType = "the sign of " .. keys[index], index <= typeCount
    sign.x, sign.y = left + frame.width / 2, top + frame.height / 2
    -- Only the first one tells, because the third line of signs beside the price can begin below it too.
    if index == 1 then isBelow = sign.y - RADIUS > texts[textCount].bottom end
    expectInLine(sign, sign.x - RADIUS, sign.x + RADIUS, sign.y - RADIUS, sign.y + RADIUS)
    for before = 1, index - 1 do
      local other = signs[before]
      local x, y = sign.x - other.x, sign.y - other.y
      expectFree(other, sign, math.sqrt(x * x + y * y) - 2 * RADIUS,
        sign.isType == other.isType and SIGN_TO_SIGN or TYPES_TO_RARITIES)
    end
  end
  for index = 1, signCount do
    expectFree(signs[index], gear, getCircleDistance(signs[index], gear),
      isBelow and SIGN_TO_GEAR_BELOW or SIGN_TO_GEAR_BESIDE)
  end

  local letters = row.plan.letters -- of the lines, and those of two prices can be smaller
  for index = 1, textCount do
    local text = texts[index]
    expectInLine(text, text.left, text.right, text.top, text.bottom)
    expectFree(text, gear, getBoxDistance(text, gear), TEXT_TO_GEAR)
    for number = 1, signCount do
      expectFree(text, signs[number], getCircleDistance(signs[number], text), TEXT_TO_SIGN)
    end
    for before = 1, index - 1 do
      local other = texts[before]
      local least = PRICE_TO_PRICE * letters
      if other.line == 0 then
        least = NAME_TO_PRICE * letters
      elseif other.line == text.line then
        least = NAME_TO_SUM * row.prices[text.line].name.fontHeight / 10
      end
      expectFree(other, text, getBoxDistance(other, text), least)
    end
  end
end

-- The same for the light strip behind the second price, after measureRow. The letters of that price have to lie in it.
local light = { what = "the light strip" }
local function measureStrip()
  assert(area.shown and area.point == "CENTER" and area.relativeTo == row.middle and area.relativePoint == "CENTER",
    "what answers to pointing hangs on something else")
  assert(strip.covers or strip.point == "CENTER" and strip.relativeTo == area and strip.relativePoint == "CENTER"
    and strip.x == 0 and strip.y == 0, "the strip is not in the middle of what answers")
  local left, top = getCorner(row.middle)
  local x, y = left + row.middle.width / 2 + area.x, top + row.middle.height / 2 - area.y
  local size = strip.covers or strip
  light.left, light.right = x - size.width / 2, x + size.width / 2
  light.top, light.bottom = y - size.height / 2, y + size.height / 2
  expectFree(light, "the line of the plate",
    math.min(light.left, row.width - light.right, light.top, row.height - light.bottom), STRIP_TO_LINE)
  for index = 1, signCount do
    expectFree(light, signs[index], getCircleDistance(signs[index], light), STRIP_TO_SIGN)
  end
  expectFree(light, gear, getBoxDistance(light, gear), STRIP_TO_SIGN)
  for index = 1, textCount do
    local text = texts[index]
    if text.line == 2 then
      expectFree(text, "the edge of the light strip", math.min(text.left - light.left, light.right - text.right,
        text.top - light.top, light.bottom - text.bottom), 0)
    end
  end
end

-- The words of the row as the mockup has them. In German and Russian the quest items are pointed at if their sign is in
-- the row, because they have the longest name. In English each sum is played without a sign that is pointed at, and
-- then with the one that has the widest name, Quest Items left out.
local LANGUAGES = {
  { name = "English", sellPrice = "Sell Price", vendor = "Vendor", usable = "Consumables", quest = "Quest Items" },
  { name = "German", sellPrice = "Verkaufspreis", vendor = "Händler", usable = "Verbrauchbares",
    quest = "Questgegenstände", pointed = "quest" },
  { name = "Russian", sellPrice = "Цена продажи", vendor = "Торговец", usable = "Расходуемые",
    quest = "предметы для зад", pointed = "quest" },
}
local function gold(amount, silver, copper) return amount * 10000 + (silver or 0) * 100 + (copper or 0) end
local HUGE = gold(123456, 78, 90)
local SUMS = { -- a vendor's and that of TSM. The first two are those of the owner's screenshots.
  { gold(12, 80, 22), gold(197, 17, 89) }, { HUGE, HUGE }, { gold(999, 99, 99), gold(1234, 56, 78) }, { 5, HUGE },
  { HUGE, 0 }, { 0, 0 }, { gold(8), gold(20) }, { gold(8, 80), gold(20, 0, 5) },
}

local NO_SUMS = 6 -- the pair without any. The middle is narrowest then.

-- sums: of one item, nil for none. key: of the sign that it belongs to, left out for Quest Items. isLoading: whether
-- there is another item whose price the game has not told yet. Returns what they add up to, and the items.
local function newSummary(prices, sums, key, isLoading)
  local list = { hasTSM = prices == 2 or nil }
  if sums then
    local isRarity = type(key) == "number"
    list[1] = {
      quality = isRarity and key or 1, kind = not isRarity and key or "quest", count = 1,
      price = sums[1], tsmPrice = sums[2],
    }
  end
  if isLoading then table.insert(list, { quality = 1, kind = "quest", count = 1 }) end
  return ns.sumUp(list), list
end
local summaries, lists, noItems, someLoad, allLoad = { {}, {} }, { {}, {} }, {}, {}, {}
for prices = 1, 2 do
  for index, sums in ipairs(SUMS) do
    summaries[prices][index], lists[prices][index] = newSummary(prices, sums)
  end
  noItems[prices] = newSummary(prices)
  someLoad[prices], allLoad[prices] = newSummary(prices, SUMS[1], nil, true), newSummary(prices, nil, nil, true)
end

local caseCount = 0

-- Plays all sums in a row with these signs. now: the rest of the case, for the message
local function playSums(now, keys, prices)
  local pointed = now.language.pointed
  if pointed and not ns.isInRow(pointed) then pointed = nil end
  globals.BaggregateDB.rowSize = math.floor(now.size * 100 + 0.5)
  bag = { window = true, scale = 1, left = 0, right = now.bags, top = 1000, bottom = 500 }
  local function look(what, summary, key) -- key: of the sign that is pointed at
    now.what = what
    ns.fillPriceRow(row, summary, key)
    measureRow(keys, now.types)
    if row.prices[2].name.shown then measureStrip() end
    caseCount = caseCount + 1
  end
  for index, summary in ipairs(summaries[prices]) do
    items = lists[prices][index]
    row:GetScript("OnShow")(row) -- has it drawn anew, with as much room as these sums need
    assert(math.abs(row.width * now.size - now.bags) < TOLERANCE, "the row has another size or stands somewhere else")
    look("sums " .. index, summary, pointed)
    if index == 1 then
      look("too wide a sum", summaries[prices][2], pointed) -- as while the player points at a sign
    end
    if now.other then
      look("pointing at " .. now.other, newSummary(prices, SUMS[index], now.other), now.other)
    end
    if not state.isColorblind then -- these words look the same in colorblind mode
      if index == 1 then
        look("nothing in the bags", noItems[prices], pointed)
        look("some of it loads", someLoad[prices])
      elseif index == NO_SUMS then
        look("all of it loads", allLoad[prices])
        if keys[1] then look("none of this sign", summary, keys[1]) end -- Weapons or Poor, and no item is either
      end
    end
  end
end

for _, types in ipairs({ 0, 1, 3, 6, 7, 13 }) do
  for _, rarities in ipairs({ 0, 1, 3, 6 }) do
    local chosen, keys = {}, {}
    for index, key in ipairs(TYPES) do chosen[key] = index <= types end
    for quality = 0, 5 do chosen[quality] = quality < rarities end
    for index = 1, types do keys[index] = TYPES[index] end
    for quality = 0, rarities - 1 do keys[types + quality + 1] = quality end
    globals.BaggregateDB.rowSigns = chosen
    for _, language in ipairs(LANGUAGES) do
      globals.SELL_PRICE, globals.BATTLE_PET_SOURCE_3 = language.sellPrice, language.vendor
      ns.signNames.usable, ns.signNames.quest = language.usable, language.quest
      local other, widest = nil, 0
      for _, key in ipairs(language.pointed and {} or keys) do
        local width = getWordWidth(ns.getSignName(key))
        if key ~= "quest" and width > widest then other, widest = key, width end
      end
      for _, textSize in ipairs({ 6 / 7, 1, 8 / 7, 10 / 7, 12 / 7, 2 }) do
        state.textSize = textSize
        for _, isColorblind in ipairs({ false, true }) do
          state.isColorblind = isColorblind
          for _, bags in ipairs({ 430, 178 }) do
            for _, size in ipairs({ 0.8, 0.9, 1, 1.1, 1.25, 1.5 }) do
              for prices = 1, 2 do
                local now = {
                  bags = bags, size = size, types = types, rarities = rarities, language = language, other = other,
                }
                function case()
                  return ("%d wide, size %d%%, Text Size %.2f, %d + %d signs, %d price%s, %s, %s, %s"):format(bags,
                    size * 100, textSize, types, rarities, prices, prices == 1 and "" or "s",
                    isColorblind and "letters" or "coins", language.name, now.what)
                end
                playSums(now, keys, prices)
              end
            end
          end
        end
      end
    end
  end
end

print(("spacing_test: ok, %d cases"):format(caseCount))

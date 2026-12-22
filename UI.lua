-- Everything the player sees or types: the panel and the /baggregate command.
-- Shows totals from Summary.lua. Does not read bags or decide prices, shares or qualities.

local addonName, ns = ...

-- Sizes in UI units. Those named TEXT grow with the player's Text Size.
local TITLE_BAR_HEIGHT = 20
local PADDING_LEFT, PADDING_RIGHT, PADDING_BOTTOM = 18, 14, 14
local MIN_CONTENT_WIDTH = 220
local COMMAND_PLACE = 440 -- from the top of the screen down to the bottom edge of the panel

local GAP_ABOVE_NUMBER, GAP_ABOVE_BAR, GAP_ABOVE_BAR_ALONE = 12, 4, 16
local GAP_ABOVE_ROWS, GAP_ABOVE_BUTTONS = 12, 16

local TITLE_TEXT, NUMBER_TEXT, NOTE_TEXT, ROW_TEXT, BUTTON_TEXT = 12, 24, 10, 14, 12
local NUMBER_PADDING, ROW_PADDING, BUTTON_PADDING = 2, 8, 8 -- added to the height of the text
local MIN_ROW_HEIGHT, MIN_BUTTON_HEIGHT = 28, 22
local SENTENCE_WIDTH = 160
local HALF_SCALED = { useScaleWeight = true } -- for what grows half as fast as the Text Size

local LIGHT_OVERHANG = 3
local LOADING_ALPHA = 0.65

local BAR_BOX_HEIGHT, BAR_BOX_OVERHANG = 29, 4
local BAR_HEIGHT, BAR_INSET = 15, 6
local BAR_OPEN_END = 26 -- stays empty while something is loading
local BAR_EDGE_WIDTH = 2

local ROW_OVERHANG = 6
local ICON_SIZE, GAP_BEFORE_NAME, GAP_BEFORE_GOLD, GAP_BETWEEN_COINS = 24, 8, 16, 8
local WIDEST_TWO_DIGITS = 88

local BLACK = { r = 0, g = 0, b = 0 }
local WHITE = { r = 1, g = 1, b = 1 }

local QUALITIES = {
  Enum.ItemQuality.Poor, Enum.ItemQuality.Common, Enum.ItemQuality.Uncommon,
  Enum.ItemQuality.Rare, Enum.ItemQuality.Epic, Enum.ItemQuality.Legendary,
}
local COINS = { "gold", "silver", "copper" }
local SENTENCES = {
  empty = "Your bags are empty.",
  noPrice = "Nothing in your bags has a vendor price.",
  allHidden = "Every quality in your bags is switched off.",
}

-- The saved choice does not exist before ADDON_LOADED.
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, _, loadedAddonName)
  if loadedAddonName ~= addonName then return end
  if BaggregateDB == nil then
    BaggregateDB = {}
  end
  -- [quality] = true for each quality that is switched off. Empty means all are on.
  if BaggregateDB.hiddenQualities == nil then
    BaggregateDB.hiddenQualities = {}
  end
end)

-- The frame

local panel = CreateFrame("Frame", "BaggregatePanel", UIParent, "DefaultPanelFlatTemplate")
panel:Hide()
panel:SetFrameStrata("MEDIUM")
panel:SetToplevel(true)
panel:EnableMouse(true)
panel:SetClampedToScreen(true)
panel:SetPoint("BOTTOM", UIParent, "TOP", 0, -COMMAND_PLACE)
panel:SetTitle(SELL_PRICE)
table.insert(UISpecialFrames, "BaggregatePanel") -- Escape closes it

-- The template hangs the title from the top, which is too low for larger text.
local title = panel:GetTitleText()
title:ClearAllPoints()
title:SetPoint("LEFT", panel.TitleContainer, "LEFT", 0, 0)
title:SetPoint("RIGHT", panel.TitleContainer, "RIGHT", 0, 0)

local content = CreateFrame("Frame", nil, panel)
content:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING_LEFT, -TITLE_BAR_HEIGHT)
content:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -PADDING_RIGHT, PADDING_BOTTOM)

local light = content:CreateTexture(nil, "BACKGROUND")
light:SetAtlas("UI-Character-Info-ItemLevel-Bounce")

-- The texts have no width of their own, except the sentence, so the client never cuts them off.
local number = content:CreateFontString(nil, "ARTWORK", "NumberFontNormalLarge")
number:SetPoint("CENTER", light, "CENTER", 0, 0)
local sentence = content:CreateFontString(nil, "ARTWORK", "UserScaledFontGameHighlight")

local barBox = CreateFrame("Frame", nil, content)
local note = content:CreateFontString(nil, "ARTWORK", "UserScaledFontGameHighlightSmall")
note:SetPoint("TOP", barBox, "BOTTOM", 0, 0)
local barBackground = barBox:CreateTexture(nil, "BACKGROUND")
barBackground:SetAtlas("common-stat-bar-BG")
barBackground:SetAllPoints(barBox)
local barMask = barBox:CreateMaskTexture()
barMask:SetAtlas("common-stat-bar-Mask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
barMask:SetAllPoints(barBox)

-- One part per quality: its row and its piece of the bar. Created once, then reused.
local parts = {} -- from the lowest quality up
local partByQuality = {}

local function createPart(quality)
  local part = { quality = quality }

  -- Every bar starts at the left end and the lower quality covers the higher one.
  part.bar = CreateFrame("StatusBar", nil, barBox)
  part.bar:SetFrameLevel(barBox:GetFrameLevel() + Enum.ItemQualityMeta.NumValues - quality)
  part.bar:SetHeight(BAR_HEIGHT)
  part.bar:SetPoint("LEFT", barBox, "LEFT", BAR_INSET, 0)
  part.bar:SetMinMaxValues(0, 1)
  part.bar:SetStatusBarTexture("common-stat-bar-white")
  local filling = part.bar:GetStatusBarTexture()
  filling:AddMaskTexture(barMask)
  part.edge = part.bar:CreateTexture(nil, "OVERLAY")
  part.edge:SetColorTexture(BLACK.r, BLACK.g, BLACK.b)
  part.edge:SetWidth(BAR_EDGE_WIDTH)
  part.edge:SetPoint("TOPRIGHT", filling, "TOPRIGHT", 0, 0)
  part.edge:SetPoint("BOTTOMRIGHT", filling, "BOTTOMRIGHT", 0, 0)

  part.row = CreateFrame("Frame", nil, content)
  part.icon = part.row:CreateTexture(nil, "ARTWORK")
  part.icon:SetSize(ICON_SIZE, ICON_SIZE)
  part.icon:SetPoint("LEFT", part.row, "LEFT", ROW_OVERHANG, 0)
  part.border = part.row:CreateTexture(nil, "OVERLAY")
  part.border:SetTexture("Interface\\Common\\WhiteIconFrame")
  part.border:SetAllPoints(part.icon)
  part.name = part.row:CreateFontString(nil, "ARTWORK", "UserScaledFontGameNormal")
  part.name:SetPoint("LEFT", part.icon, "RIGHT", GAP_BEFORE_NAME, 0)
  part.name:SetText(_G["ITEM_QUALITY" .. quality .. "_DESC"])
  for _, coin in ipairs(COINS) do
    part[coin] = part.row:CreateFontString(nil, "ARTWORK", "UserScaledFontNumberNormalRight")
    part[coin]:SetPoint("RIGHT", part.row, "RIGHT", -ROW_OVERHANG, 0)
  end

  partByQuality[quality] = part
  table.insert(parts, part)
  table.sort(parts, function(left, right) return left.quality < right.quality end)
end

for _, quality in ipairs(QUALITIES) do
  createPart(quality)
end

-- Drawing

local items -- the last list from the bags, for redraws without a scan

-- Widths of the columns and of the content. They only grow until they are measured anew,
-- so that the open panel never gets narrower.
local widths

local function grow(key, width)
  widths[key] = math.max(widths[key], math.ceil(width))
end

local function measureAnew()
  widths = { name = 0, gold = 0, silver = 0, copper = 0, content = MIN_CONTENT_WIDTH }
  local part = parts[1]
  grow("silver", part.silver:GetUnboundedStringWidthForText(GetMoneyString(WIDEST_TWO_DIGITS * COPPER_PER_SILVER)))
  grow("copper", part.copper:GetUnboundedStringWidthForText(GetMoneyString(WIDEST_TWO_DIGITS)))
end

-- copper: the amount of one kind of coin. GetMoneyString would write "0" for none.
local function coinText(copper)
  if copper == 0 then return "" end
  return GetMoneyString(copper, true)
end

local function drawParts(rows, isLoading)
  local rowByQuality = {}
  for _, row in ipairs(rows) do
    rowByQuality[row.quality] = row
    if not partByQuality[row.quality] then
      createPart(row.quality)
    end
  end

  local barRight = isLoading and BAR_INSET + BAR_OPEN_END or BAR_INSET
  local shareSum = 0
  for _, part in ipairs(parts) do
    local row = rowByQuality[part.quality]
    local color = ColorManager.GetColorDataForItemQuality(part.quality) or WHITE

    if row then
      shareSum = shareSum + row.share
      part.icon:SetTexture(row.icon)
      part.gold:SetText(coinText(row.value - row.value % COPPER_PER_GOLD))
      part.silver:SetText(coinText(row.value % COPPER_PER_GOLD - row.value % COPPER_PER_SILVER))
      part.copper:SetText(coinText(row.value % COPPER_PER_SILVER))
      for _, coin in ipairs(COINS) do
        grow(coin, part[coin]:GetUnboundedStringWidth())
      end
    end
    grow("name", part.name:GetUnboundedStringWidth())
    part.row:SetShown(row ~= nil)
    part.border:SetVertexColor(color.r, color.g, color.b)

    part.bar:SetPoint("RIGHT", barBox, "RIGHT", -barRight, 0)
    part.bar:SetStatusBarColor(color.r, color.g, color.b)
    part.bar:SetValue(shareSum)
    part.edge:SetShown(row ~= nil and row ~= rows[#rows])
  end
end

local function placeRow(part, top, height)
  part.row:SetSize(widths.content + 2 * ROW_OVERHANG, height)
  part.row:SetPoint("TOP", content, "TOP", 0, -top)
  local right = ROW_OVERHANG + widths.copper + GAP_BETWEEN_COINS
  part.silver:SetPoint("RIGHT", part.row, "RIGHT", -right, 0)
  right = right + widths.silver + GAP_BETWEEN_COINS
  part.gold:SetPoint("RIGHT", part.row, "RIGHT", -right, 0)
end

-- Stacks everything from the title bar down and gives the panel its size.
local function layOut(rows, isLoading)
  local top = GAP_ABOVE_BAR_ALONE
  if #rows > 0 then
    local numberHeight = TextSizeManager:GetScaledValue(NUMBER_TEXT) + NUMBER_PADDING
    light:SetSize(widths.content, numberHeight + 2 * LIGHT_OVERHANG)
    light:SetPoint("TOP", content, "TOP", 0, LIGHT_OVERHANG - GAP_ABOVE_NUMBER)
    top = GAP_ABOVE_NUMBER + numberHeight + GAP_ABOVE_BAR
  end

  barBox:SetSize(widths.content + 2 * BAR_BOX_OVERHANG, BAR_BOX_HEIGHT)
  barBox:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + BAR_BOX_HEIGHT

  if isLoading then
    top = top + TextSizeManager:GetScaledValue(NOTE_TEXT)
  end

  if #rows > 0 then
    local rowHeight = math.max(MIN_ROW_HEIGHT, TextSizeManager:GetScaledValue(ROW_TEXT) + ROW_PADDING)
    top = top + GAP_ABOVE_ROWS
    for _, row in ipairs(rows) do
      placeRow(partByQuality[row.quality], top, rowHeight)
      top = top + rowHeight
    end
  elseif not isLoading then
    top = top + GAP_ABOVE_ROWS
    sentence:SetWidth(TextSizeManager:GetScaledValueWeighted(SENTENCE_WIDTH, HALF_SCALED))
    sentence:SetPoint("TOP", content, "TOP", 0, -top)
    top = top + sentence:GetStringHeight()
  end

  top = top + GAP_ABOVE_BUTTONS
    + math.max(MIN_BUTTON_HEIGHT, TextSizeManager:GetScaledValue(BUTTON_TEXT) + BUTTON_PADDING)
  panel:SetSize(PADDING_LEFT + widths.content + PADDING_RIGHT, TITLE_BAR_HEIGHT + top + PADDING_BOTTOM)
end

-- Sets everything every time, so that nothing is left over from the state before.
local function draw()
  local summary = ns.summarize(items, BaggregateDB.hiddenQualities)
  local rows = summary.rows
  local hasRows, isLoading = #rows > 0, summary.loading > 0

  -- These two fonts do not follow the Text Size by themselves.
  title:SetFontHeight(TextSizeManager:GetScaledValueWeighted(TITLE_TEXT, HALF_SCALED))
  number:SetFontHeight(TextSizeManager:GetScaledValue(NUMBER_TEXT))

  number:SetText(hasRows and GetMoneyString(summary.total, true) or "")
  number:SetAlpha(isLoading and LOADING_ALPHA or 1)
  light:SetShown(hasRows)
  note:SetText(isLoading and RETRIEVING_ITEM_INFO or "")
  sentence:SetText(SENTENCES[summary.message] or "")
  drawParts(rows, isLoading)

  grow("content", number:GetUnboundedStringWidth())
  grow("content", note:GetUnboundedStringWidth())
  grow("content", ICON_SIZE + GAP_BEFORE_NAME + widths.name + GAP_BEFORE_GOLD + widths.gold
    + GAP_BETWEEN_COINS + widths.silver + GAP_BETWEEN_COINS + widths.copper)
  layOut(rows, isLoading)
end

-- Opening, closing and changed settings

panel:SetScript("OnShow", function()
  measureAnew()
  ns.startBagWatch(function(list)
    items = list
    draw()
  end)
end)
panel:SetScript("OnHide", ns.stopBagWatch)

-- Not IsShown: with the interface hidden the panel can count as shown before OnShow ever ran.
local function redraw()
  if panel:IsVisible() then
    draw()
  end
end

local function measureAndRedraw()
  if panel:IsVisible() then
    measureAnew()
    draw()
  end
end

EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", redraw, ns)
EventRegistry:RegisterCallback("TextSizeManager.OnTextScaleUpdated", measureAndRedraw, ns)
CVarCallbackRegistry:RegisterCallback("colorblindMode", measureAndRedraw, ns)

SLASH_BAGGREGATE1 = "/baggregate"
SlashCmdList.BAGGREGATE = function()
  panel:SetShown(not panel:IsShown())
end

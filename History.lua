-- The history window: the best farming session on top, and below it every saved session of all characters.
-- Draws BaggregateDB.history, which Tracker.lua fills, and deletes from it. Earnings.lua says what an entry holds and
-- which one is the best, and the parts that look as in the other windows come from UI.lua.

local _, ns = ...
local sizes = ns.sizes

-- Sizes in UI units. Only what the other windows do not have; the rest is in ns.sizes.
local MIN_ROW_WIDTH = 256 -- of what stands in a row, without its overhang
local GAP_ABOVE_NUMBER, GAP_ABOVE_LIST = 8, 8
local ZONE_TEXT, LINE_PADDING = 12, 4 -- of the two lines below the number
local THIN_LINE_HEIGHT = 8
local GAP_BESIDE_TRACKER = 8

local VISIBLE_ROWS = 5
local ROW_MARGIN, GAP_ABOVE_FACTS, GAP_ABOVE_BAR = 5, 2, 6
local GAP_BETWEEN_FACTS, ROOM_AFTER_FACTS = 8, 24
local SIGN_SIZE, GAP_AFTER_SIGN = 12, 3
local BAR_HEIGHT, BAR_ART_OVERHANG, MIN_SHARE = 8, 2, 0.03
local DELETE_SIZE, DELETE_CLICK_OVERHANG, DELETE_ALPHA = 14, 5, 0.5
local SENTENCE_WIDTH = 200

local GAP_BEFORE_SCROLL_BAR, SCROLL_BAR_WIDTH = 4, 8
local ROOM_AFTER_ROW = sizes.ROW_OVERHANG + GAP_BEFORE_SCROLL_BAR + SCROLL_BAR_WIDTH
local INTO_MARGIN = 2 -- how far scroll bar and lines reach beyond the content that ns.fitWindow knows

local OTHER_COLOR = { r = 0.7, g = 0.7, b = 0.7 } -- of the bars that are not the best

local NO_VALUE = "--"
local NOTHING_SAVED = "No sessions yet. Reset in the tracker saves one."
local WHY_INCOMPLETE = "Incomplete: some loot was not counted."
local DELETE_ART = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local DELETE_QUESTION = "BAGGREGATE_DELETE_SESSION"

local window = ns.createWindow("BaggregateHistory", "Best Gold per Hour")
local content, light, number = window.content, window.light, window.number
window:SetPoint("CENTER", UIParent, "CENTER", 0, 0) -- until it opens. Without an anchor it has no edges to ask for.
table.insert(UISpecialFrames, "BaggregateHistory") -- Escape closes it
local closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")

-- Returns the line with day, length, character and, for an incomplete entry, sign and word.
local function createFacts(parent)
  local facts = CreateFrame("Frame", nil, parent)
  for _, name in ipairs({ "day", "length", "character", "word" }) do
    facts[name] = facts:CreateFontString(nil, "ARTWORK", "UserScaledFontGameHighlightSmall")
  end
  facts.day:SetPoint("LEFT", facts, "LEFT", 0, 0)
  facts.sign = facts:CreateTexture(nil, "ARTWORK")
  facts.sign:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
  facts.sign:SetSize(SIGN_SIZE, SIGN_SIZE)
  facts.word:SetText(INCOMPLETE)
  facts.word:SetPoint("LEFT", facts.sign, "RIGHT", GAP_AFTER_SIGN, 0)
  return facts
end

local bestZone = content:CreateFontString(nil, "ARTWORK", "UserScaledFontGameNormal")
local bestFacts = createFacts(content)

local function createThinLine()
  local line = content:CreateTexture(nil, "ARTWORK")
  line:SetAtlas("UI-Character-Info-ScrollLine-Long")
  return line
end
local upperLine, lowerLine = createThinLine(), createThinLine()

local list = CreateFrame("Frame", nil, content, "WowScrollBoxList")
local scrollBar = CreateFrame("EventFrame", nil, content, "MinimalScrollBar")
scrollBar:SetPoint("TOPLEFT", list, "TOPRIGHT", GAP_BEFORE_SCROLL_BAR, 0)
scrollBar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", GAP_BEFORE_SCROLL_BAR, 0)
scrollBar:SetHideIfUnscrollable(true)

local sentence = content:CreateFontString(nil, "ARTWORK", "UserScaledFontGameHighlight")
sentence:SetWidth(SENTENCE_WIDTH)
sentence:SetPoint("CENTER", list, "CENTER", 0, 0)
sentence:SetText(NOTHING_SAVED)

-- Never shows anything. The amounts are measured with it, because at that time there may be no row yet.
local ruler = content:CreateFontString(nil, "ARTWORK", "UserScaledFontNumberNormalRight")

-- What the entries say

local function zoneOf(entry)
  return entry.zone or UNKNOWN
end

local function dayOf(entry)
  local start = date("*t", entry.startedAt)
  return FormatShortDate(start.day, start.month, start.year % 100) -- the client writes the year as it gets it
end

-- Returns the texts of the two columns: the larger coin and the next smaller one.
local function splitRate(rate)
  local larger = rate >= COPPER_PER_GOLD and COPPER_PER_GOLD or COPPER_PER_SILVER
  return ns.coinText(rate - rate % larger), ns.coinText(rate % larger)
end

-- Measuring

local bestRate -- nil while nothing is saved

-- All set by measure: the widths of the columns and of what stands in a row, and the heights in it.
local widths, heights

local function widthOf(fontString, text)
  return ns.measureWidest(fontString, { text })
end

local function getFactsWidth(entry)
  local width = widths.day + widths.gap + widths.length + widths.gap + widthOf(bestFacts.character, entry.character)
  if entry.isIncomplete then
    width = width + widths.gap + SIGN_SIZE + GAP_AFTER_SIGN + widthOf(bestFacts.word, INCOMPLETE)
  end
  return width
end

-- Goes over all entries and not only the visible ones, so that nothing changes its width while the player scrolls.
local function measure(history)
  widths = { day = 0, length = 0, gap = TextSizeManager:GetScaledValue(GAP_BETWEEN_FACTS) }
  for _, entry in ipairs(history) do
    widths.day = math.max(widths.day, widthOf(bestFacts.day, dayOf(entry)))
    widths.length = math.max(widths.length, widthOf(bestFacts.length, ns.formatClock(entry.seconds)))
  end
  widths.smallerCoin = ns.measureWidest(ruler, {
    GetMoneyString(sizes.WIDEST_TWO_DIGITS * COPPER_PER_SILVER), GetMoneyString(sizes.WIDEST_TWO_DIGITS),
  })

  widths.row = math.max(MIN_ROW_WIDTH, bestRate and widthOf(number, GetMoneyString(bestRate, true)) or 0)
  for _, entry in ipairs(history) do
    local largerCoin = splitRate(ns.getRate(entry.copper, entry.seconds))
    local amount = widthOf(ruler, largerCoin) + sizes.GAP_BETWEEN_COINS + widths.smallerCoin
    widths.row = math.max(
      widths.row,
      widthOf(bestZone, zoneOf(entry)) + sizes.GAP_BEFORE_GOLD + amount,
      getFactsWidth(entry) + ROOM_AFTER_FACTS
    )
  end

  heights = { zone = TextSizeManager:GetScaledValue(sizes.ROW_TEXT), facts = ns.getNoteHeight() }
  -- Rounded up, because the list rounds its own height. With a fraction, five entries could get a scroll bar.
  heights.row = math.ceil(ROW_MARGIN + heights.zone + GAP_ABOVE_FACTS + heights.facts + GAP_ABOVE_BAR + BAR_HEIGHT
    + ROW_MARGIN)
end

-- Pointing at a row

local pointed -- the row that shows its strip and its X, nil for none

-- The tooltip is shared, so it is hidden only while it belongs to this part.
local function hideTooltip(owner)
  if GameTooltip:IsOwned(owner) then
    GameTooltip:Hide()
  end
end

local function showTooltip(owner, text, color)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip_SetTitle(GameTooltip, text, color)
  GameTooltip:Show()
end

-- The only place that shows and hides strip and X, so that never more than one row has them.
-- row: nil for none.
local function pointAt(row)
  if pointed then
    pointed.strip:Hide()
    hideTooltip(pointed)
    hideTooltip(pointed.delete)
    pointed.delete:Hide()
  end
  pointed = row
  if row then
    row.strip:Show()
    row.delete:SetAlpha(DELETE_ALPHA)
    row.delete:Show()
  end
end

-- For the OnLeave of a row and of its X. The row loses the mouse to its own X, so this goes by the place of the mouse.
-- It asks for the list too, because a row that is cut off reaches beyond it.
local function leave(row)
  if row == pointed and not (row:IsMouseOver() and list:IsMouseOver()) then
    pointAt(nil)
  end
end

-- entry: goes with the question, because its row may show another one before the player answers.
local function askToDelete(entry)
  local rate = ns.getRate(entry.copper, entry.seconds)
  StaticPopup_Show(DELETE_QUESTION, zoneOf(entry) .. ", " .. dayOf(entry), GetMoneyString(rate, true), entry)
end

-- The red X that the game has on saved equipment sets.
local function createDeleteButton(row)
  local button = CreateFrame("Button", nil, row)
  button:Hide()
  button:SetSize(DELETE_SIZE, DELETE_SIZE)
  button:SetHitRectInsets(-DELETE_CLICK_OVERHANG, -DELETE_CLICK_OVERHANG, -DELETE_CLICK_OVERHANG,
    -DELETE_CLICK_OVERHANG)
  button:SetNormalTexture(DELETE_ART)
  button:SetPushedTexture(DELETE_ART)
  local pushed = button:GetPushedTexture()
  pushed:ClearAllPoints()
  pushed:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
  pushed:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
  button:SetScript("OnEnter", function()
    button:SetAlpha(1)
    showTooltip(button, DELETE, NORMAL_FONT_COLOR)
  end)
  button:SetScript("OnLeave", function()
    button:SetAlpha(DELETE_ALPHA)
    hideTooltip(button)
    leave(row)
  end)
  button:SetScript("OnClick", function()
    askToDelete(row.entry)
  end)
  return button
end

-- Drawing

local function setFacts(facts, entry)
  facts.day:SetText(dayOf(entry))
  facts.length:SetText(ns.formatClock(entry.seconds))
  facts.length:SetPoint("LEFT", facts, "LEFT", widths.day + widths.gap, 0)
  facts.character:SetText(entry.character)
  facts.character:SetPoint("LEFT", facts.length, "LEFT", widths.length + widths.gap, 0)
  facts.sign:SetPoint("LEFT", facts.character, "RIGHT", widths.gap, 0)
  facts.sign:SetShown(entry.isIncomplete)
  facts.word:SetShown(entry.isIncomplete)
  facts:SetSize(getFactsWidth(entry), heights.facts)
end

-- A light strip behind the whole row, on an own frame, so that it shows and fades as one.
local function createStripFrame(row)
  local strip = CreateFrame("Frame", nil, row)
  strip:SetAllPoints(row)
  strip:SetFrameLevel(row:GetFrameLevel() - 1)
  ns.createStrip(strip)
  return strip
end

local function createRowParts(row)
  row.zone = row:CreateFontString(nil, "ARTWORK", "UserScaledFontGameNormal")
  row.largerCoin = row:CreateFontString(nil, "ARTWORK", "UserScaledFontNumberNormalRight")
  row.smallerCoin = row:CreateFontString(nil, "ARTWORK", "UserScaledFontNumberNormalRight")
  row.facts = createFacts(row)

  row.bar = CreateFrame("StatusBar", nil, row)
  row.bar:SetHeight(BAR_HEIGHT)
  row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", sizes.ROW_OVERHANG, ROW_MARGIN)
  row.bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -sizes.ROW_OVERHANG, ROW_MARGIN)
  row.bar:SetMinMaxValues(0, 1)
  row.bar:SetStatusBarTexture("UI-HUD-CoolDownManager-Bar")
  for layer, atlas in pairs({
    BACKGROUND = "ui-damagemeters-bar-shadowbg", OVERLAY = "ui-damagemeters-bar-shadowedge",
  }) do
    local art = row.bar:CreateTexture(nil, layer)
    art:SetAtlas(atlas)
    art:SetPoint("TOPLEFT", row.bar, "TOPLEFT", -BAR_ART_OVERHANG, BAR_ART_OVERHANG)
    art:SetPoint("BOTTOMRIGHT", row.bar, "BOTTOMRIGHT", BAR_ART_OVERHANG, -BAR_ART_OVERHANG)
  end

  row.flash = ns.createFade(createStripFrame(row), sizes.STRIP_ALPHA) -- for a new entry
  row.strip = createStripFrame(row)
  row.strip:SetAlpha(sizes.STRIP_ALPHA)
  row.strip:Hide()
  row.delete = createDeleteButton(row)

  row:EnableMouseMotion(true) -- no clicks, so that the window can be dragged by its rows
  row:SetScript("OnEnter", function()
    pointAt(row)
    if row.entry.isIncomplete then
      showTooltip(row, WHY_INCOMPLETE)
    end
  end)
  row:SetScript("OnLeave", function()
    hideTooltip(row)
    leave(row)
  end)
end

-- The list calls this each time it gives a row to an entry. The row may have shown another one before, so this sets
-- everything.
local function drawRow(row, entry)
  if not row.zone then
    createRowParts(row)
  end
  row.entry = entry
  if row == pointed then
    pointAt(nil)
  end
  local rate = ns.getRate(entry.copper, entry.seconds)

  local middle = ROW_MARGIN + heights.zone / 2
  row.zone:SetText(zoneOf(entry))
  row.zone:SetPoint("LEFT", row, "TOPLEFT", sizes.ROW_OVERHANG, -middle)
  local largerCoin, smallerCoin = splitRate(rate)
  row.smallerCoin:SetText(smallerCoin)
  row.smallerCoin:SetPoint("RIGHT", row, "TOPRIGHT", -sizes.ROW_OVERHANG, -middle)
  row.largerCoin:SetText(largerCoin)
  row.largerCoin:SetPoint("RIGHT", row, "TOPRIGHT",
    -sizes.ROW_OVERHANG - widths.smallerCoin - sizes.GAP_BETWEEN_COINS, -middle)

  setFacts(row.facts, entry)
  local factsTop = ROW_MARGIN + heights.zone + GAP_ABOVE_FACTS
  row.facts:SetPoint("TOPLEFT", row, "TOPLEFT", sizes.ROW_OVERHANG, -factsTop)
  row.delete:SetPoint("RIGHT", row, "TOPRIGHT", -sizes.ROW_OVERHANG, -factsTop - heights.facts / 2)

  local color = rate == bestRate and NORMAL_FONT_COLOR or OTHER_COLOR
  row.bar:SetStatusBarColor(color.r, color.g, color.b)
  row.bar:SetValue(math.max(rate / bestRate, MIN_SHARE)) -- never glides, or it would while the player scrolls
  row.flash:Stop()
end

local view = CreateScrollBoxListLinearView()
view:SetElementInitializer("Frame", drawRow)
ScrollUtil.InitScrollBoxListWithScrollBar(list, scrollBar, view)

-- Stacks everything from the title bar down and gives the window its size.
local function layOut()
  local width = widths.row + ROOM_AFTER_ROW
  local numberHeight = ns.getNumberHeight()
  local zoneHeight = TextSizeManager:GetScaledValue(ZONE_TEXT) + LINE_PADDING
  local factsHeight = heights.facts + LINE_PADDING

  local top = GAP_ABOVE_NUMBER
  light:SetSize(width, numberHeight + zoneHeight + factsHeight + 2 * sizes.LIGHT_OVERHANG)
  light:SetPoint("TOPLEFT", content, "TOPLEFT", 0, sizes.LIGHT_OVERHANG - top)
  number:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - numberHeight / 2)
  top = top + numberHeight
  bestZone:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - zoneHeight / 2)
  top = top + zoneHeight
  bestFacts:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - factsHeight / 2)
  top = top + factsHeight + GAP_ABOVE_LIST

  upperLine:SetSize(width, THIN_LINE_HEIGHT)
  upperLine:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
  top = top + THIN_LINE_HEIGHT
  view:SetElementExtent(heights.row)
  view:SetPanExtent(heights.row) -- the view would keep the step of the first Text Size it has seen
  list:SetSize(widths.row + 2 * sizes.ROW_OVERHANG, VISIBLE_ROWS * heights.row)
  list:SetPoint("TOPLEFT", content, "TOPLEFT", -sizes.ROW_OVERHANG, -top)
  top = top + VISIBLE_ROWS * heights.row
  lowerLine:SetSize(width, THIN_LINE_HEIGHT)
  lowerLine:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
  top = top + THIN_LINE_HEIGHT

  ns.fitWindow(window, { content = width - INTO_MARGIN }, top)
end

-- The place on the screen

-- Anchored to the screen, so that the window does not follow a tracker that is dragged.
-- left, top: of its upper left corner, which moves as far as needed to keep the window on the screen.
local function moveTo(left, top)
  left = math.max(0, math.min(left, UIParent:GetWidth() - window:GetWidth()))
  top = math.max(top, window:GetHeight())
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

local function holdCorner()
  moveTo(window:GetLeft(), window:GetTop())
end

-- On the side with more room. Without enough of it, moveTo pushes the window over a part of the tracker.
local function placeBeside(tracker)
  local left, right = tracker:GetLeft(), tracker:GetRight()
  if left + right <= UIParent:GetWidth() then -- its middle is in the left half of the screen
    left = right + GAP_BESIDE_TRACKER
  else
    left = left - GAP_BESIDE_TRACKER - window:GetWidth()
  end
  moveTo(left, tracker:GetTop())
end

-- Opening, closing, new and deleted entries, and changed settings

-- Measures and draws everything anew, with the list at its top.
-- keepsPlace: leaves the list where it is. Only while the row height is the same as at the last drawing.
local function update(keepsPlace)
  if not keepsPlace then
    -- Emptied before the row height changes: the list would still go by its old distance from the top, which can lie
    -- beyond the last of the new rows and then raises an error.
    list:RemoveDataProvider()
  end

  local history = BaggregateDB.history
  local best
  best, bestRate = ns.getBest(history)
  ns.fitTexts(window)
  measure(history)
  layOut()
  holdCorner()

  light:SetShown(best ~= nil)
  number:SetText(best and GetMoneyString(bestRate, true) or NO_VALUE)
  bestZone:SetText(best and zoneOf(best) or "")
  bestFacts:SetShown(best ~= nil)
  if best then
    setFacts(bestFacts, best)
  end
  sentence:SetShown(best == nil)
  list:SetDataProvider(CreateDataProvider(history), keepsPlace)
end

local function redraw()
  if window:IsVisible() then
    update()
  end
end

-- For an entry that has just been added. Does nothing while the window is closed.
function ns.showSaved(entry)
  if not window:IsVisible() then return end
  redraw()
  list:ScrollToElementData(entry)
  list:FindFrame(entry).flash:Restart()
end

-- The game's own box for questions. The entry comes back from StaticPopup_Show. Returns nothing: a returned value would
-- keep the box open.
StaticPopupDialogs[DELETE_QUESTION] = {
  text = "Delete this session?\n%s, %s per hour",
  button1 = DELETE,
  button2 = CANCEL,
  OnAccept = function(_, entry)
    ns.removeEntry(BaggregateDB.history, entry)
    update(ScrollBoxConstants.RetainScrollPosition)
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
}

window:SetScript("OnShow", function()
  ns.setHistoryButton(true)
  update()
end)
-- Also runs when the player hides the whole interface. As soon as that comes back, the game closes everything in
-- UISpecialFrames, so the window stays closed.
window:SetScript("OnHide", function()
  ns.setHistoryButton(false)
  pointAt(nil)
  StaticPopup_Hide(DELETE_QUESTION)
end)
ns.makeMovable(window, holdCorner)

local function close()
  window:Hide()
  PlaySound(SOUNDKIT.IG_MAINMENU_QUIT)
end

-- Instead of the template's own handler, which calls HideUIPanel. An addon may not do that in combat.
closeButton:SetScript("OnClick", close)

-- tracker: the window to open beside, until the player has dragged this one.
function ns.toggleHistory(tracker)
  if window:IsShown() then
    close()
    return
  end
  window:Show()
  if not window:IsUserPlaced() then
    placeBeside(tracker) -- only now, because it goes by the measured size
  end
  window:Raise()
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end

-- The owner is the window: an owner has one callback per event, and the other windows have their own.
EventRegistry:RegisterCallback("TextSizeManager.OnTextScaleUpdated", redraw, window)
CVarCallbackRegistry:RegisterCallback("colorblindMode", redraw, window)

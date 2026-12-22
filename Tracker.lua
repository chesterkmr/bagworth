-- The tracker window: the gold per hour of a farming session that the player starts, pauses and resets.
-- Keeps and draws the session of this character. Earnings.lua counts its time and gold, and the parts that look
-- as on the bag panel come from UI.lua.

local _, ns = ...
local sizes = ns.sizes

-- Sizes in UI units. Only what the bag panel does not have; the rest is in ns.sizes.
local FIRST_PLACE = 16 -- from the left edge of the screen
local GAP_ABOVE_NUMBER, GAP_ABOVE_ROWS, GAP_ABOVE_BUTTONS = 8, 4, 12
local GAP_ABOVE_ITEMS_NOTE = 3 -- from the lower edge of the name
local GAP_ABOVE_DIVIDER, DIVIDER_HEIGHT, GAP_ABOVE_TOTAL = 6, 1, 1
local MIN_TOTAL_HEIGHT = 24
local GAP_BETWEEN_BUTTONS = 8

-- The widest texts there is room for.
local WIDEST_CLOCK = "00:00:00"
local WIDEST_GOLD = 88888

local NUMBER_SECONDS = 10 -- how long the number stays as it is while nothing is looted

local ITEMS_COLOR = { r = 0.7, g = 0.7, b = 0.7 }

local COINS, PAUSE, RESUME = "Coins", "Pause", "Resume"
local NO_VALUE = "--"
local FIRST_MINUTE = "Shown after one minute."
local INCOMPLETE = "Some loot could not be counted."
local ONLY_COINS = "Not counted in this language"

local tracker = ns.createWindow("BaggregateTracker", "Gold per Hour")
local content, light, number = tracker.content, tracker.light, tracker.number
tracker:SetMovable(true)
tracker:RegisterForDrag("LeftButton")
tracker:SetPoint("LEFT", UIParent, "LEFT", FIRST_PLACE, 0)
local closeButton = CreateFrame("Button", nil, tracker, "UIPanelCloseButtonDefaultAnchors")

local clockBox = CreateFrame("Frame", nil, content)
local clock = clockBox:CreateFontString(nil, "ARTWORK", "UserScaledFontNumberNormalRight")

local barBox = ns.createBarBox(tracker)
local note = content:CreateFontString(nil, "ARTWORK", "UserScaledFontGameHighlightSmall")
note:SetPoint("TOP", barBox, "BOTTOM", 0, 0)

-- One of the two parts of Total: its row and its piece of the bar.
local function createPart(name, icon, color, level)
  local part = { row = ns.createRow(tracker, name), bar = ns.createBar(barBox, level), color = color }
  part.row.icon:SetTexture(icon)
  part.row.border:SetVertexColor(color.r, color.g, color.b)
  part.bar:SetPoint("RIGHT", barBox, "RIGHT", -sizes.BAR_INSET, 0)
  return part
end

local coins = createPart(COINS, "Interface\\Icons\\inv_misc_coin_01", NORMAL_FONT_COLOR, 2)
local items = createPart(ITEMS, "Interface\\Icons\\Inv_misc_bag_08", ITEMS_COLOR, 1)
items.bar.edge:Hide()

-- On the upper bar, so that it lies above both.
local pausedText = coins.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
pausedText:SetPoint("CENTER", barBox, "CENTER", 0, 0)
pausedText:SetText(QUEUED_STATUS_SUSPENDED)

local itemsNote = items.row:CreateFontString(nil, "ARTWORK", "UserScaledFontGameHighlightSmall")
itemsNote:SetPoint("TOPLEFT", items.row.name, "BOTTOMLEFT", 0, -GAP_ABOVE_ITEMS_NOTE)

local divider = content:CreateTexture(nil, "ARTWORK")
divider:SetAtlas("Options_HorizontalDivider")

local totalRow = ns.createRow(tracker, TOTAL)
totalRow.border:Hide()

local mainButton = ns.createButton(tracker, { START, PAUSE, RESUME })
mainButton:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 0, 0)
local resetButton = ns.createButton(tracker, { RESET })
resetButton:SetPoint("LEFT", mainButton, "RIGHT", GAP_BETWEEN_BUTTONS, 0)

local dimmedWhileLoading = {
  number, items.row.gold, items.row.silver, items.row.copper, totalRow.gold, totalRow.silver, totalRow.copper,
}

-- Measuring

-- Anchors the window at its top left corner, so that this corner stays in place when the size changes.
local function holdCorner()
  local left, top = tracker:GetLeft(), tracker:GetTop()
  tracker:ClearAllPoints()
  tracker:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

-- Measures every text the window can show, whether shown or not, so that no state and no amount changes its size.
local function layOut()
  ns.fitTexts(tracker)
  pausedText:SetFontHeight(ns.getTitleHeight())
  ns.fitButton(mainButton)
  ns.fitButton(resetButton)

  local widths = ns.measureColumns(coins.row)
  widths.name = ns.measureWidest(coins.row.name, { COINS, ITEMS, TOTAL })
  widths.gold = ns.measureWidest(coins.row.gold, { GetMoneyString(WIDEST_GOLD * COPPER_PER_GOLD, true) })
  widths.content = math.max(
    widths.content,
    ns.getRowWidth(widths),
    mainButton:GetWidth() + GAP_BETWEEN_BUTTONS + resetButton:GetWidth(),
    ns.measureWidest(note, { FIRST_MINUTE, INCOMPLETE }),
    sizes.ICON_SIZE + sizes.GAP_BEFORE_NAME
      + ns.measureWidest(itemsNote, { SELL_PRICE, RETRIEVING_ITEM_INFO, ONLY_COINS })
  )

  local numberHeight = ns.getNumberHeight()
  local clockHeight = TextSizeManager:GetScaledValue(sizes.ROW_TEXT) + sizes.NUMBER_PADDING
  local noteHeight = TextSizeManager:GetScaledValue(sizes.NOTE_TEXT)
  local rowHeight, totalHeight = ns.getRowHeight(sizes.MIN_ROW_HEIGHT), ns.getRowHeight(MIN_TOTAL_HEIGHT)

  local top = GAP_ABOVE_NUMBER
  light:SetSize(widths.content, numberHeight + clockHeight + 2 * sizes.LIGHT_OVERHANG)
  light:SetPoint("TOP", content, "TOP", 0, sizes.LIGHT_OVERHANG - top)
  number:SetPoint("CENTER", content, "TOP", 0, -top - numberHeight / 2)
  top = top + numberHeight
  clockBox:SetSize(ns.measureWidest(clock, { WIDEST_CLOCK }), clockHeight)
  clockBox:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + clockHeight

  barBox:SetSize(widths.content + 2 * sizes.BAR_BOX_OVERHANG, sizes.BAR_BOX_HEIGHT)
  barBox:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + sizes.BAR_BOX_HEIGHT + noteHeight + GAP_ABOVE_ROWS

  ns.placeRow(coins.row, widths, top, rowHeight)
  top = top + rowHeight
  ns.placeRow(items.row, widths, top, rowHeight)
  -- The line under Items begins within the row, because it hangs from the name in the middle of it.
  top = top + (rowHeight + items.row.name:GetStringHeight()) / 2 + GAP_ABOVE_ITEMS_NOTE + noteHeight

  top = top + GAP_ABOVE_DIVIDER
  divider:SetSize(widths.content, DIVIDER_HEIGHT)
  divider:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + DIVIDER_HEIGHT + GAP_ABOVE_TOTAL
  ns.placeRow(totalRow, widths, top, totalHeight)
  top = top + totalHeight + GAP_ABOVE_BUTTONS + ns.getButtonHeight()

  ns.fitWindow(tracker, widths, top)
  holdCorner()
end

-- Drawing

-- Nil without a session. A saved one is put here only after ns.reopenSession, because until then its time is
-- measured with the clock of the last login.
local session

local ticker -- only while a session runs and the window is visible
local shownTens, showsLoading -- what the last drawing went by: the tens of the counted seconds, the loading note

local function stopTicker()
  if ticker then
    ticker:Cancel()
    ticker = nil
  end
end

-- copper: nil for "--".
local function setAmount(row, copper)
  if copper then
    ns.setAmount(row, copper)
  else
    row.gold:SetText("")
    row.silver:SetText("")
    row.copper:SetText(NO_VALUE)
  end
end

-- Draws all that follows from the amounts at once, so that Total never lags behind. Goes by showsLoading.
local function drawAmounts(now)
  local perHour = session and ns.getPerHour(session, now)
  number:SetText(perHour and GetMoneyString(perHour, true) or NO_VALUE)
  setAmount(coins.row, session and session.coins)
  setAmount(items.row, session and session.items)
  setAmount(totalRow, session and session.coins + session.items)

  local shares = ns.getShares(session and { session.coins, session.items } or { 0, 0 })
  coins.bar:SetValue(shares[1])
  items.bar:SetValue(shares[1] + shares[2]) -- the bar of the coins covers its left part
  coins.bar.edge:SetShown(shares[1] > 0 and shares[2] > 0)

  for _, text in ipairs(dimmedWhileLoading) do
    text:SetAlpha(showsLoading and sizes.LOADING_ALPHA or 1)
  end
  itemsNote:SetText(showsLoading and RETRIEVING_ITEM_INFO or SELL_PRICE)

  local noteText = ""
  if session and session.isIncomplete then
    noteText = INCOMPLETE
  elseif session and not perHour then
    noteText = FIRST_MINUTE
  end
  note:SetText(noteText)
end

-- Runs every second. Compares tens instead of asking for a multiple of 10, which a late tick would skip.
local function drawTime()
  local now = GetTime()
  local seconds = math.floor(ns.getSeconds(session, now))
  -- Not SecondsToClock: it leaves out whole days, so the clock would start again after 24 hours.
  clock:SetText(HOURS_MINUTES_SECONDS:format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60))

  local tens, isLoading = math.floor(seconds / NUMBER_SECONDS), next(session.waiting) ~= nil
  if tens ~= shownTens or isLoading ~= showsLoading then
    shownTens, showsLoading = tens, isLoading
    drawAmounts(now)
  end
end

-- Sets everything, so that nothing is left over from the state before. Only while the window is visible.
local function draw()
  local isRunning = session ~= nil and session.runningSince ~= nil
  local isPaused = session ~= nil and not isRunning

  light:SetShown(isRunning)
  pausedText:SetShown(isPaused)
  local brightness = isPaused and sizes.BAR_DARKENED or 1
  for _, part in ipairs({ coins, items }) do
    part.bar:SetStatusBarColor(part.color.r * brightness, part.color.g * brightness, part.color.b * brightness)
  end
  mainButton:SetText(isRunning and PAUSE or isPaused and RESUME or START)
  resetButton:SetEnabled(session ~= nil)

  -- The time starts at the left end of its box, so that only the digits that change move.
  local point = session and "LEFT" or "CENTER"
  clock:ClearAllPoints()
  clock:SetPoint(point, clockBox, point, 0, 0)

  shownTens, showsLoading = nil, false
  if session then
    drawTime()
  else
    clock:SetText(NO_VALUE)
    drawAmounts()
  end

  stopTicker()
  if isRunning then
    ticker = C_Timer.NewTicker(1, drawTime)
  end
end

-- The buttons

mainButton:SetScript("OnClick", function()
  local now = GetTime()
  if not session then
    session = ns.startSession(now)
    BaggregateCharacterDB.session = session
  elseif session.runningSince then
    ns.pauseSession(session, now)
  else
    ns.resumeSession(session, now)
  end
  PlaySound(session.runningSince and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
    or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  draw()
end)

resetButton:SetScript("OnClick", function()
  session = nil
  BaggregateCharacterDB.session = nil
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  draw()
end)

-- Opening, closing, dragging and changed settings

function ns.toggleTracker()
  tracker:SetShown(not tracker:IsShown())
  ns.setTrackerButton(tracker:IsShown()) -- OnHide does not run if the player has hidden the whole interface
  PlaySound(tracker:IsShown() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_QUIT)
end

-- Instead of the template's own handler, which calls HideUIPanel. An addon may not do that in combat.
closeButton:SetScript("OnClick", ns.toggleTracker)

local function measureAndDraw()
  if tracker:IsVisible() then
    layOut()
    draw()
  end
end

tracker:SetScript("OnShow", function()
  ns.setTrackerButton(tracker:IsShown())
  measureAndDraw()
end)
tracker:SetScript("OnHide", function()
  ns.setTrackerButton(tracker:IsShown()) -- still true if only the whole interface was hidden
  stopTicker()
  tracker:StopMovingOrSizing() -- in case it is hidden in the middle of a drag
end)
tracker:SetScript("OnDragStart", function()
  tracker:StartMoving()
end)
tracker:SetScript("OnDragStop", function()
  tracker:StopMovingOrSizing()
  holdCorner()
end)

-- The owner is the window, not ns: an owner has one callback per event, and those of ns belong to the bag panel.
EventRegistry:RegisterCallback("TextSizeManager.OnTextScaleUpdated", measureAndDraw, tracker)
CVarCallbackRegistry:RegisterCallback("colorblindMode", measureAndDraw, tracker)

-- The saved session

-- A damaged session, or one from another version of the addon, counts as none instead of raising an error.
local function isUsable(saved)
  return type(saved) == "table" and type(saved.waiting) == "table" and type(saved.activeSeconds) == "number"
    and type(saved.coins) == "number" and type(saved.items) == "number"
end

-- PLAYER_ENTERING_WORLD comes after ADDON_LOADED, so the saved table is there by then.
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LOGOUT") -- also before a reload
eventFrame:SetScript("OnEvent", function(_, event, isLogin, isReload)
  if event == "PLAYER_LOGOUT" then
    if session then
      ns.closeSession(session, GetTime())
    end
    return
  end

  -- Any other loading screen: the session just goes on.
  if not isLogin and not isReload then return end

  if type(BaggregateCharacterDB) ~= "table" then
    BaggregateCharacterDB = {}
  end
  local saved = BaggregateCharacterDB.session
  if isUsable(saved) then
    ns.reopenSession(saved, GetTime(), isReload)
    session = saved
    tracker:Show()
  end
end)

-- The parts that the windows of the addon draw alike, their tooltips and where these hang, the word for the prices from
-- the addon TradeSkillMaster and what pointing at it says, what both trackers say at Reset, the Text Size of the
-- windows and the places where they open, the list of the game's bag windows, the saved tables with both histories, the
-- lines in the chat after a login and after sessions that were saved at a dungeon, the entry in the game's addon list
-- at the minimap, and the /baggregate command.

local addonName, ns = ...

-- Sizes in UI units. Those named TEXT grow with the player's Text Size.
local TITLE_BAR_HEIGHT = 20
local PADDING_LEFT, PADDING_RIGHT, PADDING_BOTTOM = 18, 14, 14
local MIN_CONTENT_WIDTH = 220

local TITLE_TEXT, NUMBER_TEXT, ROW_TEXT, BUTTON_TEXT = 12, 24, 14, 12
local NUMBER_PADDING, ROW_PADDING, BUTTON_PADDING = 2, 8, 8 -- added to the height of the text
local MIN_ROW_HEIGHT, MIN_BUTTON_HEIGHT = 28, 22
local BUTTON_TEXT_PADDING, BUTTON_CLICK_OVERHANG = 28, 1

local LIGHT_OVERHANG = 3
local LOADING_ALPHA = 0.65
local FADE_SECONDS = 0.3

local BAR_BOX_HEIGHT, BAR_BOX_OVERHANG = 29, 4
local BAR_HEIGHT, BAR_INSET = 15, 6
local BAR_EDGE_WIDTH = 2
local BAR_DARKENED = 0.32 -- of its color, while the session is paused

local ROW_OVERHANG = 6
local ICON_SIZE, GAP_BEFORE_NAME, GAP_BEFORE_GOLD, GAP_BETWEEN_COINS = 24, 8, 16, 8
local WIDEST_TWO_DIGITS = 88
local STRIP_END_WIDTH, STRIP_ALPHA = 6, 0.2

-- Of the windows with a list
local THIN_LINE_HEIGHT = 8
local GAP_BEFORE_SCROLL_BAR, SCROLL_BAR_WIDTH = 4, 8
local ROOM_AFTER_ROW = ROW_OVERHANG + GAP_BEFORE_SCROLL_BAR + SCROLL_BAR_WIDTH
local INTO_MARGIN = 2 -- how far scroll bar and lines reach beyond the content that ns.fitWindow knows

-- Of the windows that the player can drag, until that happens
local FIRST_PLACE = 16 -- from the left edge of the screen
local GAP_BETWEEN_WINDOWS = 8

-- Of the windows with a session
local GAP_ABOVE_NUMBER, GAP_ABOVE_ROWS, GAP_ABOVE_BUTTONS = 8, 4, 12
local GAP_IN_SECOND_LINE_TEXT = 6 -- between the word and its sum
local GAP_ABOVE_DIVIDER, DIVIDER_HEIGHT, GAP_ABOVE_TOTAL = 6, 1, 1
local MIN_PLAIN_ROW_HEIGHT = 24 -- of a row without an icon
local GAP_BETWEEN_BUTTONS = 8
local USUAL_CLOCK = "00:00:00" -- there is always room for this. A longer time gets more, see ns.drawClock.
local TITLE_LEFT, TITLE_RIGHT = 58, -52 -- room for two buttons, with the same middle as the template's 30 and -24
local MIN_SMALL_HEIGHT = 80 -- of the window. The corners of the frame need that much.
local GAP_BEFORE_PAUSED = 8
local PLAY_SIZE, PLAY_OVERHANG, GAP_AFTER_PLAY = 32, 6, 12 -- its art leaves the overhang empty on the left
local GAP_BESIDE_NUMBER = 8 -- to that button, and as much on the other side
local NUMBER_SECONDS = 10 -- how long the number stays as it is while no amount changes
local HINT_RIGHT, HINT_BELOW, HINT_ABOVE = 4, 4, 6 -- from a left corner of the window to a tooltip that hangs on it
local HINT_BESIDE = 4 -- the same from its left or its right edge
local KEPT_ABOVE_HINT = 25 -- by the client, between any tooltip and the upper edge of the screen

-- What the other files of the addon need of these, so that no number is written in two of them.
ns.sizes = {
  NUMBER_TEXT = NUMBER_TEXT, ROW_TEXT = ROW_TEXT,
  MIN_ROW_HEIGHT = MIN_ROW_HEIGHT, MIN_PLAIN_ROW_HEIGHT = MIN_PLAIN_ROW_HEIGHT,
  LIGHT_OVERHANG = LIGHT_OVERHANG, LOADING_ALPHA = LOADING_ALPHA,
  BAR_HEIGHT = BAR_HEIGHT, BAR_INSET = BAR_INSET, BAR_DARKENED = BAR_DARKENED,
  ROW_OVERHANG = ROW_OVERHANG, STRIP_ALPHA = STRIP_ALPHA,
  ICON_SIZE = ICON_SIZE, GAP_BEFORE_NAME = GAP_BEFORE_NAME,
  GAP_BEFORE_GOLD = GAP_BEFORE_GOLD, GAP_BETWEEN_COINS = GAP_BETWEEN_COINS, WIDEST_TWO_DIGITS = WIDEST_TWO_DIGITS,
  GAP_BETWEEN_BUTTONS = GAP_BETWEEN_BUTTONS,
  GAP_BEFORE_HISTORY = 16, -- only the trackers have that button, so this needs no local
  -- Of the windows with a list. The two lines below the number are that of the zone and that with the facts.
  GAP_ABOVE_NUMBER = GAP_ABOVE_NUMBER, GAP_ABOVE_LIST = 8,
  ZONE_TEXT = 12, LINE_PADDING = 4,
  MIN_LIST_WIDTH = 256, -- of what stands in a row, without its overhang
  ROOM_BESIDE_TITLE = 6, -- how much less room the frame leaves for the title than for what stands in a row
  ROOM_AFTER_ROW = ROOM_AFTER_ROW,
  LIST_TO_MIDDLE = ROOM_AFTER_ROW / 2, -- from the middle of the list to that of the window
  CONTENT_TO_MIDDLE = INTO_MARGIN / 2, -- the same from the middle of the content
}
ns.NO_VALUE = "--" -- what our windows show for an amount they do not have
ns.AUCTION = "Auction" -- the counterpart of "Vendor", in front of all that comes from the addon TradeSkillMaster
ns.NO_PRICE = "No price" -- ours, because ITEM_UNSELLABLE means "not for sale" in some languages
ns.SECOND_MISSED = "Auction prices were off for some loot."
-- Letter for letter as the terms of TradeSkillMaster ask for it. Every place that shows one of its prices has it.
ns.CREDIT = { "Pricing data from TradeSkillMaster", "tradeskillmaster.com" }
ns.AUCTION_OF_LOOT = { -- for ns.explainAuction
  "The market value of your loot, before the auction house takes its cut.",
  "Soulbound and gray items, and items without an auction price, count at their vendor price.",
}
ns.LOOT_TITLE = "Session Loot" -- of the list of loot
ns.FIRST_MINUTE = "Shown after one minute."
-- Before every other note of a tracker: that another dungeon has ended and saved the last session, for as many counted
-- seconds, and that a click on "Start" does the same with a paused one. If there was nothing to save, the reason from
-- AFTER_RESET stands in place of the first for as long.
ns.LAST_SAVED, ns.LAST_SAVED_SECONDS = "Your last session was saved.", 300
ns.START_SAVES = "Start saves this session first."
ns.NO_SESSION = "No session"
ns.GOLD_PER_HOUR, ns.XP_PER_HOUR = "Gold per Hour", "XP per Hour" -- the titles of the trackers
ns.LEFT_OUT = "Sessions under a minute or with nothing counted aren't saved."
ns.AFTER_RESET = { -- saved, or the reason from ns.toEntry and ns.toXPEntry. XP.lua has its own for tooLittle.
  saved = "Saved to the history.",
  tooShort = "Not saved: under one minute.",
  nothing = "Not saved: nothing was counted.",
}
ns.GRAY = { r = 0.7, g = 0.7, b = 0.7 } -- of borders and bars that say nothing about item quality

local BLACK = { r = 0, g = 0, b = 0 }

local AUCTION_IN_SHORT = "Auction is the market value before the auction house cut. Loot without an auction price "
  .. "counts at its vendor price."
local COINS = { "gold", "silver", "copper" }
local PAUSE, RESUME = "Pause", "Resume"
local GOES_ON, KEPT = "Your session keeps running.", "Your session is kept." -- while the player points at the X
local REOPEN = "Reopen this window with the gear on the price row."
local PLAY_ART, PAUSE_ART = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-", "Interface\\TimeManager\\PauseButton"
local PAUSE_PRESSED = 0.6 -- brightness, because the game has no picture of it pressed
local SECONDS_BEFORE_CHAT = 3 -- after a login or a saved session, as the game waits before a line of its own
local PAUSED = { -- in the chat
  gold = "Baggregate: Your gold session is paused. Type /baggregate tracker to open it.",
  xp = "Baggregate: Your XP session is paused. Type /baggregate xp to open it.",
  both = "Baggregate: Your gold and XP sessions are paused. Type /baggregate tracker or /baggregate xp to open them.",
}

-- The parts that every window of the addon draws alike. Never hand them a frame of the game.

-- Returns the hidden frame with its parts in the fields title, content, light and number.
-- Each window places its light and its number itself.
function ns.createWindow(name, title)
  local window = CreateFrame("Frame", name, UIParent, "DefaultPanelFlatTemplate")
  window:Hide()
  window:SetFrameStrata("MEDIUM")
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:SetClampedToScreen(true)
  window:SetTitle(title)
  window:SetPoint("CENTER", UIParent, "CENTER", 0, 0) -- until it opens. Without an anchor it has no edges to ask for.

  -- The template hangs the title from the top, which is too low for larger text.
  window.title = window:GetTitleText()
  window.title:ClearAllPoints()
  window.title:SetPoint("LEFT", window.TitleContainer, "LEFT", 0, 0)
  window.title:SetPoint("RIGHT", window.TitleContainer, "RIGHT", 0, 0)

  window.content = CreateFrame("Frame", nil, window)
  window.content:SetPoint("TOPLEFT", window, "TOPLEFT", PADDING_LEFT, -TITLE_BAR_HEIGHT)
  window.content:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PADDING_RIGHT, PADDING_BOTTOM)
  window.light = window.content:CreateTexture(nil, "BACKGROUND")
  window.light:SetAtlas("UI-Character-Info-ItemLevel-Bounce")
  window.number = window.content:CreateFontString(nil, "ARTWORK", "NumberFontNormalLarge")
  return window
end

-- Hides the tooltip only while it belongs to this part of a window, because the whole interface shares it.
function ns.hideTooltip(owner)
  if GameTooltip:IsOwned(owner) then
    GameTooltip:Hide()
  end
end

local hinted -- the last frame that got a tooltip from ns.addTooltip

-- Lets a tooltip appear while the player points at the frame. The game calls its field UpdateTooltip every 0.2 seconds
-- while the tooltip belongs to it, so the tooltip follows whatever changes meanwhile.
-- anchor: one of the game's, or a function that takes the tooltip for the frame and gives it a place, such as
-- ns.hangTooltip. It may return another function, which is called once the tooltip has its lines and its size.
-- write: writes the lines.
-- isNeeded: returns whether there is anything to say, left out if there always is. Asked before the tooltip is taken,
-- because someone else may have it.
-- delay: how many seconds the mouse has to stay on the frame before the tooltip comes, left out for at once.
-- None comes while the player drags one of our windows or the price row, see ns.isDragging.
-- Call this after the frame has set its own OnHide, which would otherwise replace the one here.
function ns.addTooltip(frame, anchor, write, isNeeded, delay)
  local function show()
    if ns.isDragging or isNeeded and not isNeeded() then
      ns.hideTooltip(frame)
      return
    end
    local settle
    if type(anchor) == "function" then
      settle = anchor(frame)
    else
      GameTooltip:SetOwner(frame, anchor)
    end
    write()
    GameTooltip:Show()
    hinted = frame -- before the next step, so that a drag ends the tooltip even if that one fails
    if settle then
      settle()
    end
  end
  local visit = 0 -- goes up whenever the mouse comes or goes, because C_Timer.After cannot be taken back
  local function enter()
    visit = visit + 1
    if not delay then
      show()
      return
    end
    local thisVisit = visit
    C_Timer.After(delay, function()
      if visit == thisVisit then
        show()
      end
    end)
  end
  local function leave()
    visit = visit + 1
    ns.hideTooltip(frame)
  end
  frame.UpdateTooltip = show
  frame:HookScript("OnEnter", enter)
  frame:HookScript("OnLeave", leave)
  frame:HookScript("OnHide", leave)
end

-- Writes a line with an amount at its right end into the tooltip. isWhite: whether the name is white too, as in the
-- first line.
function ns.addAmount(name, amount, isWhite)
  GameTooltip_AddColoredDoubleLine(GameTooltip, name, amount,
    isWhite and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR, HIGHLIGHT_FONT_COLOR)
end

-- Writes the notes below a gap into the tooltip, nothing without any.
function ns.addNotes(notes)
  if #notes > 0 then
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
  end
  for _, text in ipairs(notes) do
    GameTooltip_AddHighlightLine(GameTooltip, text)
  end
end

-- Without a line break, so that the player reads each of the two as it is.
local function addCredit()
  for _, text in ipairs(ns.CREDIT) do
    GameTooltip_AddHighlightLine(GameTooltip, text, false)
  end
end

-- Writes what a price from TradeSkillMaster is and where it comes from.
-- sentences: what holds in this place, such as ns.AUCTION_OF_LOOT. isBelow: whether the tooltip has other lines above
-- it, which the title would take away
function ns.addAuctionLines(sentences, isBelow)
  if isBelow then
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
    GameTooltip_AddHighlightLine(GameTooltip, ns.AUCTION)
  else
    GameTooltip_SetTitle(GameTooltip, ns.AUCTION)
  end
  for _, text in ipairs(sentences) do
    GameTooltip_AddNormalLine(GameTooltip, text)
  end
  GameTooltip_AddBlankLineToTooltip(GameTooltip)
  addCredit()
end

-- The same in short, for a tooltip that shows such a value itself. The gap in front belongs to who calls it.
function ns.addAuctionNote()
  GameTooltip_AddNormalLine(GameTooltip, AUCTION_IN_SHORT)
  addCredit()
end

-- Lets a frame of ours answer to pointing at such a price: with a light strip behind it at once, and with a tooltip.
-- area: takes no clicks, so that a drag that begins on it still moves its window. The strip lies one level below it, so
-- the letters that belong to it need at least the level of the area.
-- hang: the anchor for ns.addTooltip, which also says what delay is. sentences: as for ns.addAuctionLines
-- Returns the strip, which is as large as the area, for whoever needs it smaller.
function ns.explainAuction(area, hang, sentences, delay)
  area:EnableMouseMotion(true)
  local strip = ns.createStripFrame(area)
  strip:SetAlpha(STRIP_ALPHA)
  strip:Hide()
  local function hideStrip()
    strip:Hide()
  end
  area:SetScript("OnEnter", function() strip:Show() end)
  area:SetScript("OnLeave", hideStrip)
  area:SetScript("OnHide", hideStrip)
  ns.addTooltip(area, hang, function() ns.addAuctionLines(sentences) end, nil, delay)
  return strip
end

local movableWindows = {} -- those that ns.placeWindow keeps apart

-- Whether the player drags one of these windows or the price row, which sets this itself. The mouse can go on without
-- the window then, for example at the edge of the screen, and come to something with a tooltip.
ns.isDragging = false

-- Lets the player drag the window with the left button. onMoved(window) runs when the drag has ended, also when the
-- window was hidden in the middle of it. The field isBeingDragged is true until then.
-- Call this after the window has set its own OnHide, which would otherwise replace the one here.
function ns.makeMovable(window, onMoved)
  local function stop()
    -- Only in the middle of a drag: the call alone may already count as "the player has placed this window".
    if not window.isBeingDragged then return end
    window.isBeingDragged, ns.isDragging = false, false
    window:StopMovingOrSizing()
    onMoved(window)
  end

  table.insert(movableWindows, window)
  window:SetMovable(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function()
    window.isBeingDragged, ns.isDragging = true, true
    if hinted then -- not the window alone: the mouse may have slipped onto one of its buttons
      ns.hideTooltip(hinted)
    end
    window:StartMoving()
  end)
  window:SetScript("OnDragStop", stop)
  window:HookScript("OnHide", stop)
end

-- Anchored to the screen, so that the window does not follow another one that is dragged.
-- Nothing says whether the client still counts the window as placed by the player after this, so it is told again.
local function setCorner(window, left, top)
  local isUserPlaced = window:IsUserPlaced()
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  if isUserPlaced then
    window:SetUserPlaced(true)
  end
end

-- left, top: of its upper left corner, which moves as far as needed to keep the window on the screen.
function ns.moveTo(window, left, top)
  left = math.max(0, math.min(left, UIParent:GetWidth() - window:GetWidth()))
  setCorner(window, left, math.max(top, window:GetHeight()))
end

-- Anchors the window at its top left corner, so that this corner stays in place when the size changes.
-- Unlike ns.moveTo it does not push the window onto the screen.
function ns.holdCorner(window)
  setCorner(window, window:GetLeft(), window:GetTop())
end

-- The same, but with the whole window on the screen.
function ns.holdOnScreen(window)
  ns.moveTo(window, window:GetLeft(), window:GetTop())
end

-- Returns the box of the bar with its background. The window gives it its size and place.
function ns.createBarBox(window)
  local barBox = CreateFrame("Frame", nil, window.body or window.content)
  local background = barBox:CreateTexture(nil, "BACKGROUND")
  background:SetAtlas("common-stat-bar-BG")
  background:SetAllPoints(barBox)
  barBox.mask = barBox:CreateMaskTexture()
  barBox.mask:SetAtlas("common-stat-bar-Mask", false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  barBox.mask:SetAllPoints(barBox)
  return barBox
end

-- Every bar starts at the left end, and the one with the higher level covers the others.
-- The window sets the right end. The field edge is the dark line at the end of the filling.
-- atlas: of the filling, the plain white one if left out.
function ns.createBar(barBox, level, atlas)
  local bar = CreateFrame("StatusBar", nil, barBox)
  bar:SetFrameLevel(barBox:GetFrameLevel() + level)
  bar:SetHeight(BAR_HEIGHT)
  bar:SetPoint("LEFT", barBox, "LEFT", BAR_INSET, 0)
  bar:SetMinMaxValues(0, 1)
  bar:SetStatusBarTexture(atlas or "common-stat-bar-white")
  local filling = bar:GetStatusBarTexture()
  filling:AddMaskTexture(barBox.mask)
  bar.edge = bar:CreateTexture(nil, "OVERLAY")
  bar.edge:SetColorTexture(BLACK.r, BLACK.g, BLACK.b)
  bar.edge:SetWidth(BAR_EDGE_WIDTH)
  bar.edge:SetPoint("TOPRIGHT", filling, "TOPRIGHT", 0, 0)
  bar.edge:SetPoint("BOTTOMRIGHT", filling, "BOTTOMRIGHT", 0, 0)
  return bar
end

-- The light strip of the game's own lists behind the whole row: two ends and a middle that stretches. On an own frame,
-- so that it shows and fades as one.
function ns.createStripFrame(row)
  local strip = CreateFrame("Frame", nil, row)
  strip:SetAllPoints(row)
  strip:SetFrameLevel(row:GetFrameLevel() - 1)

  local left = strip:CreateTexture(nil, "BACKGROUND")
  left:SetAtlas("charactercreate-customize-dropdown-linemouseover-side")
  left:SetWidth(STRIP_END_WIDTH)
  left:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
  local right = strip:CreateTexture(nil, "BACKGROUND")
  right:SetAtlas("charactercreate-customize-dropdown-linemouseover-side")
  right:SetTexCoord(1, 0, 0, 1) -- mirrored
  right:SetWidth(STRIP_END_WIDTH)
  right:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
  local middle = strip:CreateTexture(nil, "BACKGROUND")
  middle:SetAtlas("charactercreate-customize-dropdown-linemouseover-middle")
  middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
  middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
  return strip
end

-- Keeps the region invisible and returns the motion that lets it light up with this alpha and fade away.
function ns.createFade(region, alpha)
  region:SetAlpha(0)
  local motion = region:CreateAnimationGroup()
  local fade = motion:CreateAnimation("Alpha")
  fade:SetFromAlpha(alpha)
  fade:SetToAlpha(0)
  fade:SetDuration(FADE_SECONDS)
  fade:SetSmoothing("OUT")
  return motion
end

-- columns: the names of its columns from the left, the three coins if left out.
-- Returns the row with its parts in the fields icon, border, name and one for each column.
function ns.createRow(window, name, columns)
  local row = CreateFrame("Frame", nil, window.body or window.content)
  row.content, row.columns = window.content, columns or COINS -- for placeRow
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ICON_SIZE, ICON_SIZE)
  row.icon:SetPoint("LEFT", row, "LEFT", ROW_OVERHANG, 0)
  row.border = row:CreateTexture(nil, "OVERLAY")
  row.border:SetTexture("Interface\\Common\\WhiteIconFrame")
  row.border:SetAllPoints(row.icon)
  row.name = row:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", GAP_BEFORE_NAME, 0)
  row.name:SetText(name)
  for _, column in ipairs(row.columns) do
    row[column] = row:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")
  end
  return row
end

-- The client draws a sum with coins wider and further right than it tells, so whatever shows one is measured and hung
-- with the next two functions. Without a coin, as in colorblind mode, they do the same as measuring and SetPoint.
-- height: of the letters of the sum

-- Returns how much room the widest of these sums needs as drawn, without writing any of them.
function ns.measureSums(fontString, height, texts)
  local width = 0
  for _, text in ipairs(texts) do -- each on its own, because the one with the widest text can have fewer coins
    local _, growth = ns.getCoinRoom(text, height)
    width = math.max(width, fontString:GetUnboundedStringWidthForText(text) + growth)
  end
  return math.ceil(width)
end

-- As SetPoint, but the player sees the sum there. point: "LEFT", "CENTER" or "RIGHT". Call this after every new text,
-- because the place depends on the number of coins.
function ns.hangSum(fontString, height, point, relativeTo, relativePoint, x, y)
  -- Whether the client answers nil for an empty text is not confirmed.
  local shift, growth = ns.getCoinRoom(fontString:GetText() or "", height)
  if point == "LEFT" then
    shift = shift - growth / 2
  elseif point == "RIGHT" then
    shift = shift + growth / 2
  end
  fontString:SetPoint(point, relativeTo, relativePoint, x - shift, y)
end

-- Hangs the text of a column at the right end of that column, as ns.placeRow has set it.
local function hangColumn(row, column)
  ns.hangSum(row[column], ns.scale(ROW_TEXT), "RIGHT", row, "RIGHT", -row.ends[column], 0)
end

-- copper: the amount of one kind of coin. GetMoneyString would write "0" for none.
function ns.coinText(copper)
  if copper == 0 then return "" end
  return GetMoneyString(copper, true)
end

-- Returns the text of the gold column, also for measuring it.
function ns.goldText(copper)
  return ns.coinText(copper - copper % COPPER_PER_GOLD)
end

-- Writes the amount into the coin columns, 0 as "0" with the copper coin. copper: nil for "--".
function ns.setAmount(row, copper)
  local gold, silver, rest = "", "", ns.NO_VALUE
  if copper then
    gold, silver = ns.goldText(copper), ns.coinText(copper % COPPER_PER_GOLD - copper % COPPER_PER_SILVER)
    rest = copper == 0 and GetMoneyString(0, true) or ns.coinText(copper % COPPER_PER_SILVER)
  end
  row.gold:SetText(gold)
  row.silver:SetText(silver)
  row.copper:SetText(rest)
  for _, column in ipairs(row.columns) do
    hangColumn(row, column)
  end
end

-- Not SecondsToClock: it leaves out whole days, so the clock would start again after 24 hours.
function ns.formatClock(seconds)
  seconds = math.floor(seconds)
  return HOURS_MINUTES_SECONDS:format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

-- Returns the widths a window starts with when it is measured anew: name, content and each column of its rows.
-- All but content, silver and copper are 0 until the window adds its own texts. row: any of its rows.
function ns.measureColumns(row)
  local widest = {
    silver = GetMoneyString(WIDEST_TWO_DIGITS * COPPER_PER_SILVER), copper = GetMoneyString(WIDEST_TWO_DIGITS),
  }
  local widths = { name = 0, content = MIN_CONTENT_WIDTH }
  for _, column in ipairs(row.columns) do
    widths[column] = ns.measureSums(row[column], ns.scale(ROW_TEXT), { widest[column] })
  end
  return widths
end

-- row: any row with these columns.
function ns.getRowWidth(row, widths)
  local width = ICON_SIZE + GAP_BEFORE_NAME + widths.name + GAP_BEFORE_GOLD
  for index, column in ipairs(row.columns) do
    width = width + (index > 1 and GAP_BETWEEN_COINS or 0) + widths[column]
  end
  return width
end

-- top: from the upper edge of the content down to the row. The last column stays at the right end.
function ns.placeRow(row, widths, top, height)
  row:SetSize(widths.content + 2 * ROW_OVERHANG, height)
  row:SetPoint("TOP", row.content, "TOP", 0, -top)
  row.ends = {} -- how far each column ends from the right end of the row
  local right = ROW_OVERHANG
  for index = #row.columns, 1, -1 do
    local column = row.columns[index]
    row.ends[column] = right
    hangColumn(row, column)
    right = right + widths[column] + GAP_BETWEEN_COINS
  end
end

-- height: of the content.
function ns.fitWindow(window, widths, height)
  local windowHeight = TITLE_BAR_HEIGHT + height + PADDING_BOTTOM
  window:SetSize(PADDING_LEFT + widths.content + PADDING_RIGHT, windowHeight)
  -- The small form of a tracker is so low that the lower corners of its frame would lie over the upper ones.
  NineSliceUtil.UpdateCornerCropping(window, windowHeight)
end

-- The Text Size: the one saved for our windows or, without one, the game's.
do -- so that the names in here are not in the way of the rest of the file
  -- The sizes of the game's own setting, by the word in BaggregateDB.textSize
  local SIZES = { small = 0.8571, medium = 1, large = 1.1429, extraLarge = 1.4286, huge = 1.7143, gigantic = 2 }

  -- The fonts of Fonts.xml. Read before anything changes them, so height is that at the normal Text Size.
  local fonts = {}
  for _, name in ipairs({
    "BaggregateFontNormal", "BaggregateFontHighlight", "BaggregateFontHighlightSmall", "BaggregateFontDisable",
    "BaggregateFontNumber",
  }) do
    fonts[name] = GetFontInfo(name)
  end

  -- Returns the saved word, nil for the game's Text Size. An unknown one, for example from a later version, counts as
  -- none.
  function ns.getTextSize()
    local word = BaggregateDB.textSize
    if SIZES[word] then return word end
  end

  -- Returns the value for the Text Size that counts. weight: 0.5 for what grows half as fast, 1 if left out.
  function ns.scale(value, weight)
    local size = SIZES[ns.getTextSize()] or TextSizeManager:GetScale()
    if weight then
      size = 1 + (size - 1) * weight
    end
    return value * size
  end

  -- Call this whenever the Text Size that counts may have changed. The windows listen to the event and measure
  -- themselves anew, so the fonts come first. Never trigger the game's own event: other addons listen to it.
  function ns.applyTextSize()
    for _, font in pairs(fonts) do
      font.fontObject:SetFontHeight(ns.scale(font.height))
    end
    EventRegistry:TriggerEvent("Baggregate.TextSize")
  end

  -- Of a line in the small font. Asked for, because that font is higher in some languages.
  function ns.getNoteHeight()
    return ns.scale(fonts.BaggregateFontHighlightSmall.height)
  end
end

-- Heights that follow the Text Size, that of the title half as fast.

function ns.getTitleHeight()
  return ns.scale(TITLE_TEXT, 0.5)
end

function ns.getNumberHeight()
  return ns.scale(NUMBER_TEXT) + NUMBER_PADDING
end

function ns.getRowHeight(minHeight)
  return math.max(minHeight, ns.scale(ROW_TEXT) + ROW_PADDING)
end

function ns.getButtonHeight()
  return math.max(MIN_BUTTON_HEIGHT, ns.scale(BUTTON_TEXT) + BUTTON_PADDING)
end

-- The fonts of title and number do not follow the Text Size by themselves.
function ns.fitTexts(window)
  window.title:SetFontHeight(ns.getTitleHeight())
  window.number:SetFontHeight(ns.scale(NUMBER_TEXT))
end

-- Writes the number of a tracker or of the list of loot into the middle of its line. Its letters get lower if it is
-- wider than the room as drawn, so that it never reaches what stands beside it.
-- right: how far right of the middle of the content it stands, 0 if left out
function ns.fitNumber(window, text, room, right)
  local number, height = window.number, ns.scale(NUMBER_TEXT)
  number:SetFontHeight(height)
  local width = ns.measureSums(number, height, { text })
  if width > room then
    height = height * room / width
    number:SetFontHeight(height)
  end
  number:SetText(text)
  ns.hangSum(number, height, "CENTER", window.content, "TOP", right or 0,
    -GAP_ABOVE_NUMBER - ns.getNumberHeight() / 2)
end

-- Returns the line for the second value below the number, with its parts in the fields name and sum. It goes into the
-- field secondLine of its window. There ns.layOutTop places it for a window with a session, as long as it is shown.
function ns.createSecondLine(window)
  local line = CreateFrame("Frame", nil, window.content)
  line:SetFrameLevel(line:GetFrameLevel() + 1) -- above the strip that shows while the player points at it
  line.name = line:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  line.name:SetPoint("LEFT", line, "LEFT", 0, 0)
  line.name:SetText(ns.AUCTION)
  line.sum = line:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")
  return line
end

-- Writes the sum into that line and makes it as wide as word and sum are drawn, so that both together stand in its
-- middle.
function ns.fillSecondLine(line, text)
  local height = ns.scale(ROW_TEXT)
  if line.textHeight ~= height then -- once for each Text Size, because this runs with every loot
    line.textHeight, line.nameWidth = height, ns.measureWidest(line.name, { ns.AUCTION })
  end
  line:SetWidth(line.nameWidth + ns.scale(GAP_IN_SECOND_LINE_TEXT) + ns.measureSums(line.sum, height, { text }))
  line.sum:SetText(text)
  ns.hangSum(line.sum, height, "RIGHT", line, "RIGHT", 0, 0)
end

-- Returns how much room the widest of the texts needs in the font of fontString, without writing any of them.
function ns.measureWidest(fontString, texts)
  local width = 0
  for _, text in ipairs(texts) do
    width = math.max(width, math.ceil(fontString:GetUnboundedStringWidthForText(text)))
  end
  return width
end

-- The game's red button. words: every text it can show. It starts with the first.
function ns.createButton(window, words)
  local button = CreateFrame("Button", nil, window.body or window.content, "UIPanelButtonTemplate")
  button:SetNormalFontObject("BaggregateFontNormal")
  button:SetHighlightFontObject("BaggregateFontHighlight")
  button:SetDisabledFontObject("BaggregateFontDisable")
  button:SetHitRectInsets(0, 0, -BUTTON_CLICK_OVERHANG, -BUTTON_CLICK_OVERHANG)
  button:SetText(words[1])
  button.words = words
  return button
end

-- Wide enough for each of its words, so that the button keeps its width when the word changes.
function ns.fitButton(button)
  local width = ns.measureWidest(button:GetFontString(), button.words) + BUTTON_TEXT_PADDING
  button:SetSize(width, ns.getButtonHeight())
end

local function drawSwitch(button)
  local file = button.isOpen and "Interface\\Buttons\\UI-Panel-Button-Down" or "Interface\\Buttons\\UI-Panel-Button-Up"
  button.Left:SetTexture(file)
  button.Middle:SetTexture(file)
  button.Right:SetTexture(file)
end

-- A button that opens and closes another window, and looks pressed in while that window is open.
function ns.createSwitch(window, word)
  local button = ns.createButton(window, { word })
  -- The template puts its normal art back in both, so ours has to follow.
  button:HookScript("OnMouseUp", drawSwitch)
  button:HookScript("OnShow", drawSwitch)
  return button
end

function ns.setSwitch(button, isOpen)
  button.isOpen = isOpen
  drawSwitch(button)
end

-- What every window with a list has as well

function ns.closeWithSound(window)
  window:Hide()
  PlaySound(SOUNDKIT.IG_MAINMENU_QUIT)
end

-- Returns a window from ns.createWindow with more parts, in the fields closeButton, upperLine, lowerLine, list, view
-- and scrollBar. Its X closes it with a sound, and Escape closes it too. Whoever creates one sets the title, tells the
-- view how to draw a row, and connects list, scroll bar and view.
function ns.createListWindow(name)
  local window = ns.createWindow(name, "")
  local content = window.content
  table.insert(UISpecialFrames, name) -- Escape closes it
  window.closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")
  -- Instead of the template's own handler, which calls HideUIPanel. An addon may not do that in combat.
  window.closeButton:SetScript("OnClick", function() ns.closeWithSound(window) end)

  window.upperLine = content:CreateTexture(nil, "ARTWORK")
  window.lowerLine = content:CreateTexture(nil, "ARTWORK")
  window.upperLine:SetAtlas("UI-Character-Info-ScrollLine-Long")
  window.lowerLine:SetAtlas("UI-Character-Info-ScrollLine-Long")

  local list = CreateFrame("Frame", nil, content, "WowScrollBoxList")
  local scrollBar = CreateFrame("EventFrame", nil, content, "MinimalScrollBar")
  scrollBar:SetPoint("TOPLEFT", list, "TOPRIGHT", GAP_BEFORE_SCROLL_BAR, 0)
  scrollBar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", GAP_BEFORE_SCROLL_BAR, 0)
  scrollBar:SetHideIfUnscrollable(true)
  window.list, window.scrollBar, window.view = list, scrollBar, CreateScrollBoxListLinearView()
  return window
end

-- Places the list between its two lines.
-- rowWidth: of what stands in a row. rowHeight: without fractions, because the list rounds its own height. rowCount:
-- how many rows are in sight. top: of the upper line, from the upper edge of the content
-- Returns where the lower line ends.
function ns.layOutList(window, rowWidth, rowHeight, rowCount, top)
  local content, list = window.content, window.list
  local width, listHeight = rowWidth + ROOM_AFTER_ROW, rowCount * rowHeight
  window.upperLine:SetSize(width, THIN_LINE_HEIGHT)
  window.upperLine:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
  top = top + THIN_LINE_HEIGHT
  window.view:SetElementExtent(rowHeight)
  window.view:SetPanExtent(rowHeight) -- the view would keep the step of the first Text Size it has seen
  list:SetSize(rowWidth + 2 * ROW_OVERHANG, listHeight)
  list:SetPoint("TOPLEFT", content, "TOPLEFT", -ROW_OVERHANG, -top)
  top = top + listHeight
  window.lowerLine:SetSize(width, THIN_LINE_HEIGHT)
  window.lowerLine:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
  return top + THIN_LINE_HEIGHT
end

-- As ns.fitWindow, for a window with a list. rowWidth: as for ns.layOutList
function ns.fitListWindow(window, rowWidth, height)
  ns.fitWindow(window, { content = rowWidth + ROOM_AFTER_ROW - INTO_MARGIN }, height)
end

-- What every window with a session has as well

-- Returns a window from ns.createWindow with more parts, in the fields closeButton, sizeButton, clockBox, clock, body,
-- barBox, note, divider, mainButton, resetButton, smallBody, playButton and pausedWord. The large form shows body, the
-- small one smallBody. The window sets what mainButton, resetButton and playButton do.
function ns.createSessionWindow(name, title)
  local window = ns.createWindow(name, title)
  local content = window.content
  window.closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")
  window.sizeButton = CreateFrame("Frame", nil, window, "MaximizeMinimizeButtonFrameTemplate")
  window.sizeButton:SetPoint("RIGHT", window.closeButton, "LEFT", 0, 0)
  window:SetTitleOffsets(TITLE_LEFT, TITLE_RIGHT)

  window.clockBox = CreateFrame("Frame", nil, content)
  window.clock = window.clockBox:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")

  -- Everything below the clock. The parts of it still hang on the content, which it covers.
  window.body = CreateFrame("Frame", nil, content)
  window.body:SetAllPoints(content)
  window.barBox = ns.createBarBox(window)
  window.note = window.body:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")
  window.note:SetPoint("TOP", window.barBox, "BOTTOM", 0, 0)

  window.divider = window.body:CreateTexture(nil, "ARTWORK")
  window.divider:SetAtlas("Options_HorizontalDivider")

  window.mainButton = ns.createButton(window, { START, PAUSE, RESUME })
  window.mainButton:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 0, 0)
  window.resetButton = ns.createButton(window, { RESET })
  window.resetButton:SetPoint("LEFT", window.mainButton, "RIGHT", GAP_BETWEEN_BUTTONS, 0)
  -- Hooked, because the template has handlers of its own. Without a session the button is disabled and gets no OnEnter.
  window.resetButton:HookScript("OnEnter", function(button)
    GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT") -- below the window, where it covers no amount
    GameTooltip_SetTitle(GameTooltip, "Ends the session and saves it to the history.")
    GameTooltip_AddNormalLine(GameTooltip, ns.LEFT_OUT)
    GameTooltip:Show()
  end)
  window.resetButton:HookScript("OnLeave", ns.hideTooltip)
  window.resetButton:HookScript("OnHide", ns.hideTooltip)

  window.smallBody = CreateFrame("Frame", nil, content)
  window.smallBody:SetAllPoints(content)
  window.playButton = CreateFrame("Button", nil, window.smallBody)
  window.playButton:SetSize(PLAY_SIZE, PLAY_SIZE)
  window.playButton:SetDisabledTexture(PLAY_ART .. "Disabled")
  window.playButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  window.pausedWord = window.smallBody:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  window.pausedWord:SetPoint("LEFT", window.clockBox, "RIGHT", GAP_BEFORE_PAUSED, 0)
  window.pausedWord:SetText(QUEUED_STATUS_SUSPENDED)
  return window
end

local function getClockHeight()
  return ns.scale(ROW_TEXT) + NUMBER_PADDING
end

-- Returns the height of the second line, which is that of the time, or 0 while the window shows none.
function ns.getSecondLineHeight(window)
  local line = window.secondLine
  return line and line:IsShown() and getClockHeight() or 0
end

-- Returns the text that gives the time its room: from 100 hours on it has a digit more, from 1,000 on another one.
local function getClockModel(session, now)
  local text = session and ns.formatClock(ns.getSeconds(session, now)):gsub("%d", "0") or USUAL_CLOCK
  return #text > #USUAL_CLOCK and text or USUAL_CLOCK
end

-- Shows the parts of the present form and places everything from the title bar down to the note line, for both forms,
-- between number and time also the second line if there is one.
-- Widens the content if the small form needs more, so that both are equally wide.
-- Sets the field numberRoom, how wide the number may be, and clockModel, a text as wide as the room for the time.
-- session: nil without one. now: as Earnings.lua takes it
-- Returns where the rows begin, from the upper edge of the content.
function ns.layOutTop(window, widths, session, now)
  local content = window.content
  local isLarge = not window.state.isSmall
  window.body:SetShown(isLarge)
  window.smallBody:SetShown(not isLarge)

  window.clockModel = getClockModel(session, now)
  local clockWidth = ns.measureWidest(window.clock, { window.clockModel })
  window.pausedWord:SetFontHeight(ns.getTitleHeight())
  -- The time stays in the middle, so each side of it needs room for the wider of button and word.
  local sideWidth = math.max(
    PLAY_SIZE - PLAY_OVERHANG + GAP_AFTER_PLAY,
    GAP_BEFORE_PAUSED + ns.measureWidest(window.pausedWord, { QUEUED_STATUS_SUSPENDED })
  )
  widths.content = math.max(widths.content, clockWidth + 2 * sideWidth)
  -- The button is only in the small form, but like this the number keeps its height when the form changes.
  window.numberRoom = widths.content - 2 * (PLAY_SIZE - PLAY_OVERHANG + GAP_BESIDE_NUMBER)

  local numberHeight, secondHeight, clockHeight = ns.getNumberHeight(), ns.getSecondLineHeight(window), getClockHeight()
  local height = numberHeight + secondHeight + clockHeight
  local top = GAP_ABOVE_NUMBER
  window.playButton:SetPoint("LEFT", content, "TOPLEFT", -PLAY_OVERHANG, -top - height / 2)
  window.light:SetSize(widths.content, height + 2 * LIGHT_OVERHANG)
  window.light:SetPoint("TOP", content, "TOP", 0, LIGHT_OVERHANG - top)
  ns.fitNumber(window, window.number:GetText() or "", window.numberRoom)
  top = top + numberHeight
  if secondHeight > 0 then
    window.secondLine:SetHeight(secondHeight)
    window.secondLine:SetPoint("TOP", content, "TOP", 0, -top)
    top = top + secondHeight
  end
  window.clockBox:SetSize(clockWidth, clockHeight)
  window.clockBox:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + clockHeight

  window.barBox:SetSize(widths.content + 2 * BAR_BOX_OVERHANG, BAR_BOX_HEIGHT)
  window.barBox:SetPoint("TOP", content, "TOP", 0, -top)
  return top + BAR_BOX_HEIGHT + ns.getNoteHeight() + GAP_ABOVE_ROWS
end

-- Places everything from the divider down to the buttons and gives the window the size of its present form. Its top
-- left corner stays. The field fullHeight keeps the height of the large form.
-- rows: those below the divider, all without an icon.
-- top: where the rows above end, from the upper edge of the content.
function ns.layOutBottom(window, rows, widths, top)
  local content = window.content
  top = top + GAP_ABOVE_DIVIDER
  window.divider:SetSize(widths.content, DIVIDER_HEIGHT)
  window.divider:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + DIVIDER_HEIGHT + GAP_ABOVE_TOTAL
  local rowHeight = ns.getRowHeight(MIN_PLAIN_ROW_HEIGHT)
  for _, row in ipairs(rows) do
    ns.placeRow(row, widths, top, rowHeight)
    top = top + rowHeight
  end
  top = top + GAP_ABOVE_BUTTONS + ns.getButtonHeight()

  window.fullHeight = TITLE_BAR_HEIGHT + top + PADDING_BOTTOM
  if window.state.isSmall then
    top = math.max(
      GAP_ABOVE_NUMBER + ns.getNumberHeight() + ns.getSecondLineHeight(window) + getClockHeight(),
      MIN_SMALL_HEIGHT - TITLE_BAR_HEIGHT - PADDING_BOTTOM
    )
  end
  ns.fitWindow(window, widths, top)
  ns.holdCorner(window)
end

-- Calls onTick every second from now on, in place of the one before. onTick: nil or false for none.
local function setTicker(window, onTick)
  if window.ticker then
    window.ticker:Cancel()
  end
  window.ticker = onTick and C_Timer.NewTicker(1, onTick)
end

-- Sets light, buttons, the word "Paused" of the small form and the side on which the clock is held, and calls onTick
-- every second while the session runs. Only while the window is visible. session: nil without one.
-- startsNew: whether the button of a paused session begins a new one, because the character is in another dungeon.
-- playHint: what the tooltip of the small form's button says in place of the word, nil for the word
-- Call this after every change of the session, because the options page follows from here too.
-- Returns whether the session is paused.
function ns.drawSession(window, session, onTick, startsNew, playHint)
  local isRunning = session ~= nil and session.runningSince ~= nil
  local isPaused = session ~= nil and not isRunning
  window.session, window.playHint = session, playHint -- for the tooltips of the X and of the small form's button

  window.light:SetShown(isRunning)
  window.mainButton:SetText(isRunning and PAUSE or isPaused and not startsNew and RESUME or START)
  window.playButton:SetNormalTexture(isRunning and PAUSE_ART or PLAY_ART .. "Up")
  window.playButton:SetPushedTexture(isRunning and PAUSE_ART or PLAY_ART .. "Down")
  local brightness = isRunning and PAUSE_PRESSED or 1
  window.playButton:GetPushedTexture():SetVertexColor(brightness, brightness, brightness)
  window.pausedWord:SetShown(isPaused)
  window.resetButton:SetEnabled(session ~= nil)
  if not session then
    ns.hideTooltip(window.resetButton) -- a disabled button may get no OnLeave
  end

  -- The time starts at the left end of its box, so that only the digits that change move.
  local point = session and "LEFT" or "CENTER"
  window.clock:ClearAllPoints()
  window.clock:SetPoint(point, window.clockBox, point, 0, 0)

  setTicker(window, isRunning and onTick)
  ns.drawOptions() -- from Options.lua. Says beside the switch of a tracker that its session is paused.
  return isPaused
end

-- Writes the counted time. Returns its tens, nil without a session: the number is worked out anew when they change.
-- Whoever compares them does not miss one, as a late tick would miss a multiple of 10.
-- layOut: measures the window and places everything in it. Called first if the time has a digit more than there is room
-- for. Not while the player drags the window: what the client does with new anchors then is not known, and the next
-- second asks again.
function ns.drawClock(window, session, now, layOut)
  if not session then
    window.clock:SetText(ns.NO_VALUE)
    return
  end
  if #getClockModel(session, now) > #window.clockModel and not window.isBeingDragged then
    layOut()
  end
  local seconds = ns.getSeconds(session, now)
  window.clock:SetText(ns.formatClock(seconds))
  return math.floor(seconds / NUMBER_SECONDS)
end

-- Whether the player has switched the tracker off for this character. Anything else than true counts as on.
function ns.isOff(window)
  return window.state.isOff == true
end

do -- so that the names in here are not in the way of the rest of the file
  -- Where a tooltip can hang on a tracker, each as { point, relativePoint, x, y } for SetPoint. Below or above it no
  -- button is covered, and beside it the upper edges are in line.
  local BELOW = { "TOPLEFT", "BOTTOMLEFT", HINT_RIGHT, -HINT_BELOW }
  local ABOVE = { "BOTTOMLEFT", "TOPLEFT", HINT_RIGHT, HINT_ABOVE }
  local RIGHT = { "TOPLEFT", "TOPRIGHT", HINT_BESIDE, 0 }
  local LEFT = { "TOPRIGHT", "TOPLEFT", -HINT_BESIDE, 0 }
  local PLACES, PLACES_IN_LOWER_HALF = { BELOW, ABOVE, RIGHT, LEFT }, { ABOVE, BELOW, RIGHT, LEFT }
  ns.BESIDE_WINDOW = { RIGHT, LEFT } -- for a window that should only have it at its side

  -- Whether all of the tooltip has room at this place. What sticks out at another side the client pushes onto the
  -- screen, and nothing is covered by that.
  -- width, height: of the tooltip. edges: of the frame that it hangs on, from ns.measureFrame
  local function hasRoom(width, height, edges, place)
    local point, relativePoint, x, y = place[1], place[2], place[3], place[4]
    if point:find("BOTTOM") then -- above
      return edges.top + y + height + KEPT_ABOVE_HINT <= UIParent:GetHeight()
    elseif relativePoint:find("BOTTOM") then -- below
      return edges.bottom + y - height >= 0
    elseif point:find("RIGHT") then -- on the left
      return edges.left + x - width >= 0
    end
    return edges.right + x + width <= UIParent:GetWidth()
  end

  -- Takes the tooltip for the frame and hangs it on another one, at the first of the places. Its size is known only
  -- once it is shown, so this returns the function that then moves it to the first place with room for all of it, as
  -- ns.addTooltip takes it. If there is none, it stays, and the client pushes it over the other frame. It also stays
  -- while the game hides its size from addons, which it may do once the tooltip has shown something hidden, such as an
  -- enemy in a fight. A sum or comparison with such a size raises an error, so issecretvalue has to come first.
  -- places: as above, those of a tracker if left out
  function ns.hangTooltip(frame, other, places)
    if not places then
      places = other:GetTop() + other:GetBottom() < UIParent:GetHeight() and PLACES_IN_LOWER_HALF or PLACES
    end
    local function hang(place)
      GameTooltip:ClearAllPoints()
      GameTooltip:SetPoint(place[1], other, place[2], place[3], place[4])
    end
    GameTooltip:SetOwner(frame, "ANCHOR_NONE")
    hang(places[1])
    return function()
      local width, height = GameTooltip:GetWidth(), GameTooltip:GetHeight()
      if issecretvalue(width) or issecretvalue(height) then return end
      local edges = ns.measureFrame(other)
      if not edges then return end -- the interface is being hidden, and the tooltip with it
      for index, place in ipairs(places) do
        if hasRoom(width, height, edges, place) then
          if index > 1 then
            hang(place)
          end
          return
        end
      end
    end
  end
end

-- Lets the X of the window close it and its arrow make it small and large, lets the player drag it, and adds the
-- tooltips of X, arrow, play button and small form.
-- measureAndDraw: runs when the window appears or changes its form, and for another Text Size, for that also while the
-- window is closed.
-- writeDetails: writes the tooltip of the small form. Must not change the session.
-- stop: runs when the tracker is switched off. Pauses a running session and makes no sound.
-- Returns the function that opens and closes the window, for the command, the minimap and the menu of the price row,
-- the one that switches the tracker off or on, and the one for when lines or rows have come or gone, which measures
-- and draws the open window anew in its place. The first takes isSilent: true for a caller that makes a sound of its
-- own.
-- window.state: what ns.openAsLeft brings back after a login or a reload.
function ns.connectWindow(window, measureAndDraw, writeDetails, stop)
  window.state = {} -- until the saved one is there
  local function toggle(isSilent)
    -- Only here, where the player acts. OnShow and OnHide also run when the whole interface is hidden.
    window.state.isOpen = not window:IsShown()
    window:SetShown(window.state.isOpen)
    if window:IsShown() then
      ns.placeWindow(window)
    end
    if not isSilent then
      PlaySound(window:IsShown() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_QUIT)
    end
  end
  -- The rest of window.state stays, so that the window comes back as it was.
  local function switch(isOn)
    if isOn == not ns.isOff(window) then return end -- it is so already
    window.state.isOff = not isOn or nil
    if not isOn then
      stop()
      window:Hide()
    elseif window.state.isOpen then
      window:Show()
      ns.placeWindow(window)
    end
  end
  -- For whatever changes the height. The upper left corner stays, but at the lower edge of the screen the window moves
  -- up as far as it must, and state.top keeps where it belongs.
  local function measureInPlace(isNewForm)
    if not window.fullHeight then
      measureAndDraw() -- the first time there is no size yet, and the client may have put the window at any corner
      return
    end
    -- Read before the size changes, because the client may push the window up as it grows. A window let go below the
    -- lower edge is seen with its upper edge at its own height, but GetTop may still tell the lower one.
    local left, top = window:GetLeft(), window.state.top or math.max(window:GetTop(), window:GetHeight())
    measureAndDraw() -- also holds the corner, which is enough for a Text Size while nothing is kept
    if isNewForm or window.state.top then
      -- Not ns.moveTo: a larger text would then move a window at the right edge to the left for good.
      setCorner(window, left, math.max(top, window:GetHeight()))
    end
    window.state.top = window:GetHeight() > top and top or nil
  end
  local function setForm(isSmall)
    window.state.isSmall = isSmall
    measureInPlace(true)
    window:Raise()
  end

  -- Instead of the template's own handler, which calls HideUIPanel. An addon may not do that in combat.
  -- With a function around it, because the button passes itself as the first value, which would count as isSilent.
  window.closeButton:SetScript("OnClick", function() toggle() end)
  -- Both run before the template changes its picture, so only state.isSmall tells the form. It also makes the sound.
  window.sizeButton:SetOnMinimizedCallback(function() setForm(true) end)
  window.sizeButton:SetOnMaximizedCallback(function() setForm(false) end)
  window:SetScript("OnShow", function() measureInPlace() end) -- the Text Size may have changed while it was closed
  window:SetScript("OnHide", function() setTicker(window, nil) end)
  ns.makeMovable(window, function()
    window.state.top = nil
    ns.holdCorner(window)
  end)

  local function hangOnWindow(frame) return ns.hangTooltip(frame, window) end
  ns.addTooltip(window, hangOnWindow, writeDetails, function() return window.state.isSmall end)
  ns.addTooltip(window.playButton, hangOnWindow, function()
    GameTooltip_SetTitle(GameTooltip, window.playHint or window.mainButton:GetText()) -- both buttons do the same
  end, function()
    return window.playButton:IsEnabled() -- at the highest level it gets disabled under the mouse
  end)
  ns.addTooltip(window.sizeButton.MinimizeButton, "ANCHOR_LEFT", function()
    GameTooltip_SetTitle(GameTooltip, HERO_TALENTS_COLLAPSE)
  end)
  ns.addTooltip(window.sizeButton.MaximizeButton, "ANCHOR_LEFT", function()
    GameTooltip_SetTitle(GameTooltip, HERO_TALENTS_EXPAND)
  end)
  ns.addTooltip(window.closeButton, "ANCHOR_RIGHT", function()
    if not window.session then
      GameTooltip_SetTitle(GameTooltip, REOPEN)
      return
    end
    GameTooltip_SetTitle(GameTooltip, window.session.runningSince and GOES_ON or KEPT)
    GameTooltip_AddNormalLine(GameTooltip, REOPEN)
  end)

  -- The owner is the window, not ns: an owner has one callback per event, and both trackers need this one.
  EventRegistry:RegisterCallback("Baggregate.TextSize", function() measureInPlace() end, window)
  return toggle, switch, function() measureInPlace(true) end
end

-- For a login or a reload, after the session was taken over: opens the window if the player had left it open, with or
-- without a session. While nothing is saved about the window yet, it opens if there is a session. If the tracker is
-- switched off, it opens nothing.
-- name: of the window's table in BaggregateCharacterDB, which is { isOpen = whether it is open, isSmall = whether it
-- has its small form, top = where its upper edge belongs, only while the window had to move up from there, isOff = true
-- only while the tracker is switched off, which leaves the others as they are }.
function ns.openAsLeft(window, name, hasSession)
  if type(BaggregateCharacterDB[name]) ~= "table" then
    BaggregateCharacterDB[name] = { isOpen = hasSession }
  end
  window.state = BaggregateCharacterDB[name]
  if type(window.state.top) ~= "number" then
    window.state.top = nil
  end
  if window.state.isSmall then
    window.sizeButton:Minimize(nil, true) -- only the picture: no callback, no sound
  end
  if window.state.isOpen and not ns.isOff(window) then
    window:Show()
    if window:IsUserPlaced() then
      -- What opened before could not see this window and may lie under it, so it looks for its place once more.
      for _, other in ipairs(movableWindows) do
        if other:IsShown() and not other:IsUserPlaced() then
          ns.placeWindow(other)
        end
      end
    end
    ns.placeWindow(window)
  end
end

-- isNeeded: [event] = whether the frame should listen to it
function ns.listen(eventFrame, isNeeded)
  for event, needed in pairs(isNeeded) do
    if needed then
      eventFrame:RegisterEvent(event)
    else
      eventFrame:UnregisterEvent(event)
    end
  end
end

-- The game's bag windows, in the order in which it lays them out. The keyring has one of them too.
-- Ask them IsVisible, not IsShown: replacement bag addons keep them below a hidden frame, where they still
-- count as shown.
ns.bagWindows = { ContainerFrameCombinedBags }
for index = 1, NUM_CONTAINER_FRAMES do
  table.insert(ns.bagWindows, _G["ContainerFrame" .. index])
end

-- The places on the screen

-- Returns the frame, in the field window, with its scale and its edges in units of UIParent. Nil while it is hidden or
-- has no place yet. Frames answer in units of their own scale: the game shrinks its bags, and the price row has a size
-- of its own.
function ns.measureFrame(frame)
  if not frame:IsVisible() or not frame:GetLeft() then return end
  local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
  return {
    window = frame, scale = scale,
    left = frame:GetLeft() * scale, right = frame:GetRight() * scale,
    top = frame:GetTop() * scale, bottom = frame:GetBottom() * scale,
  }
end

-- Returns the left and the upper edge for ns.placeWindow. Goes from one frame in the way to the next. If that leads off
-- the left of the screen, it may start again to the right. If it leads off the right, it starts again and then comes
-- back to the left. Each of these ways keeps its direction, so it comes to an end.
-- A small window is placed as if it were large, so that it never has to move when it grows.
local function findPlace(window, opener)
  local width, height = window:GetWidth(), window.fullHeight or window:GetHeight()
  local screenWidth, highestBottom = UIParent:GetWidth(), UIParent:GetHeight() - height
  local left, bottom

  -- Returns the first of these frames that the window would touch, as ns.measureFrame does. Nil for none.
  local function findTouched(frames)
    for _, frame in ipairs(frames) do
      local other = frame ~= window and ns.measureFrame(frame)
      if other and left < other.right and left + width > other.left
        and bottom < other.top and bottom + height > other.bottom then
        return other
      end
    end
  end
  local function findTouchedBag()
    return findTouched(ns.bagWindows) or findTouched({ ns.priceRow })
  end

  local function goBeyond(other, toLeft)
    if toLeft then
      left = other.left - GAP_BETWEEN_WINDOWS - width
    else
      left = other.right + GAP_BETWEEN_WINDOWS
    end
  end

  local start = opener and ns.measureFrame(opener)
  local goesLeft = start and start.left + start.right > screenWidth -- to the side of the opener with more room
  local function walk(passesBags)
    left, bottom = FIRST_PLACE, highestBottom / 2
    local ours, touched = start, start
    repeat
      if touched then
        goBeyond(touched, goesLeft)
      end
      if ours then -- upper edges in line, but on the screen, because the height decides what is touched next
        bottom = math.max(0, math.min(ours.top - height, highestBottom))
      end
      ours = findTouched(movableWindows)
      touched = ours or passesBags and findTouchedBag()
    until not touched
  end

  walk(true)
  if left < 0 then
    left = 0
    if findTouchedBag() then -- the other side of the opener is better than a place over price row or bags
      goesLeft = false
      walk(true)
    end
  end
  if left + width > screenWidth then -- no free place: over our other windows, but not over price row and bags
    walk(false)
    left = math.min(left, screenWidth - width)
    local bag = findTouchedBag()
    while bag do
      goBeyond(bag, true)
      bag = findTouchedBag()
    end
  end
  return left, bottom + height
end

-- Call this at every opening, after the window was measured. Until the player has dragged it, the window goes to the
-- left edge of the screen or beside what stands there. Other windows never move.
-- opener: the window to open beside instead, only for a history and the list of loot.
function ns.placeWindow(window, opener)
  if not window:IsUserPlaced() then
    ns.moveTo(window, findPlace(window, opener)) -- also keeps it from going beyond the left edge
    if window.state then -- only a tracker has one
      window.state.top = nil
    end
  end
  window:Raise()
end

-- Whether the price row, a tracker, a history or the list of loot has a place that the player has chosen.
function ns.hasMovedWindow()
  for _, window in ipairs(movableWindows) do
    if window:IsUserPlaced() then return true end
  end
  return ns.getRowPlace() ~= nil
end

-- Forgets every place that the player has chosen. What is open goes to its first place at once, as if it was opened in
-- the order price row, gold tracker, XP tracker, gold history, XP history, list of loot. What is closed goes there when
-- it opens.
function ns.resetPlaces()
  for _, window in ipairs(movableWindows) do
    window:SetUserPlaced(false)
    if window:IsShown() then
      window:ClearAllPoints() -- so that none is in the way of another at its old place
    end
  end
  ns.resetRowPlace()

  for _, window in ipairs(movableWindows) do
    if window.state and window:IsShown() then
      ns.placeWindow(window)
    end
  end
  for _, window in ipairs(movableWindows) do
    if not window.state and window:IsShown() then -- a history or the list, beside the window that it was opened from
      ns.placeWindow(window, window.opener:IsShown() and window.opener or nil)
    end
  end
end

-- What the addon says and does outside of its windows

-- Writes at most one line, about the paused sessions whose window is closed at this moment. At the highest level an XP
-- session has stopped by itself. A tracker that is switched off is left out.
local function tellPaused()
  local gold, xp = ns.getGoldStatus(), ns.getXPStatus()
  local isGoldHidden = gold.isPaused and not gold.isOpen and not gold.isOff
  local isXPHidden = xp.isPaused and not xp.isOpen and not xp.isHighest and not xp.isOff
  local line
  if isGoldHidden and isXPHidden then
    line = PAUSED.both
  elseif isGoldHidden then
    line = PAUSED.gold
  elseif isXPHidden then
    line = PAUSED.xp
  end
  if line then
    ChatFrameUtil.DisplaySystemMessageInPrimary(line)
  end
end

do -- so that the names in here are not in the way of the rest of the file
  local SAVED = {
    gold = "Baggregate: Your gold session was saved to the history. A new one started in %s.",
    xp = "Baggregate: Your XP session was saved to the history. A new one started in %s.",
    both = "Baggregate: Your gold and XP sessions were saved to the history. New ones started in %s.",
  }
  local waiting -- the line that has not been written yet, { dungeon, gold, xp }, nil for none

  local function tell()
    local key = waiting.gold and waiting.xp and "both" or waiting.gold and "gold" or "xp"
    local line = SAVED[key]:format(waiting.dungeon)
    waiting = nil
    ChatFrameUtil.DisplaySystemMessageInPrimary(line)
  end

  -- Says in the chat that a session was saved because a new one has begun in another dungeon. Both trackers get to the
  -- same door, so the line waits for the other one, and never comes twice. If the other one comes from the door of a
  -- third dungeon, there are two lines, each with its own dungeon.
  -- key: "gold" or "xp". name: of the dungeon that the player has entered. isAtOnce: true after a click
  function ns.tellSplit(key, name, isAtOnce)
    if waiting and waiting.dungeon ~= name then
      tell()
    end
    local isFirst = waiting == nil
    waiting = waiting or { dungeon = name }
    waiting[key] = true
    if isAtOnce then
      tell()
    elseif isFirst then
      local line = waiting
      C_Timer.After(SECONDS_BEFORE_CHAT, function()
        if waiting == line then tell() end -- it may have been written already, and another one may wait by now
      end)
    end
  end
end

-- The entry in the game's addon list at the minimap. A right-click always opens the options page, any other click opens
-- or closes the first of our windows that is not switched off. The game calls the three functions that the TOC names.
-- Its line of the list serves other menus too, so it gets no field and no script of ours, which rules out
-- ns.addTooltip.
do -- so that the names in here are not in the way of the rest of the file
  -- Writes what one tracker has to say into the tooltip, nothing while it is switched off.
  -- status: from ns.getGoldStatus or ns.getXPStatus.
  local function writeStatus(name, status)
    if status.isOff then return end
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
    if not status.hasSession then
      ns.addAmount(name, status.isHighest and GUILD_RECRUITMENT_MAXLEVEL or ns.NO_SESSION)
      return
    end
    ns.addAmount(name, status.number or ns.NO_VALUE)
    local word = "Running"
    if status.isHighest then -- the session has stopped by itself
      word = GUILD_RECRUITMENT_MAXLEVEL
    elseif status.isPaused then
      word = QUEUED_STATUS_SUSPENDED
    end
    ns.addAmount(word, ns.formatMinutes(math.floor(status.seconds / 60)), true)
    for _, text in ipairs(status.notes or {}) do
      GameTooltip_AddHighlightLine(GameTooltip, text)
    end
  end

  -- Returns what a click opens and closes: its name for the tooltip, and the function that does it.
  local function getTarget()
    if not ns.getGoldStatus().isOff then return "gold tracker", ns.toggleTracker end
    if not ns.getXPStatus().isOff then return "XP tracker", ns.toggleXP end
    return "price row", ns.togglePriceRow
  end

  local pointedLine -- the line of the list under the mouse

  local function leaveLine()
    if pointedLine then
      ns.hideTooltip(pointedLine)
      pointedLine = nil -- the game may use it for something else from now on
    end
  end

  function BaggregateMinimapEnter(_, line)
    pointedLine = line
    -- To the side with more room. On the other one the client may push the tooltip back over the list.
    local isOnLeft = ns.measureFrame(line).right < UIParent:GetWidth() / 2
    GameTooltip:SetOwner(line, isOnLeft and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
    GameTooltip_SetTitle(GameTooltip, addonName)
    writeStatus(ns.GOLD_PER_HOUR, ns.getGoldStatus())
    writeStatus(ns.XP_PER_HOUR, ns.getXPStatus())
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
    GameTooltip_AddInstructionLine(GameTooltip, ("<Click for the %s>"):format((getTarget())))
    GameTooltip_AddInstructionLine(GameTooltip, "<Right-click for the options>")
    GameTooltip:Show()
  end

  BaggregateMinimapLeave = leaveLine

  function BaggregateMinimapClick(_, mouseButton)
    leaveLine() -- the list closes with the click
    if mouseButton == "RightButton" then
      ns.openOptions()
    else
      local _, toggle = getTarget()
      toggle()
    end
  end
end

-- What is saved does not exist before ADDON_LOADED.
local function onAddonLoaded(loadedAddonName)
  if loadedAddonName ~= addonName then return end
  -- The session of this character. First, so that a damaged BaggregateDB cannot keep it from being there.
  if type(BaggregateCharacterDB) ~= "table" then
    BaggregateCharacterDB = {}
  end
  if BaggregateDB == nil then
    BaggregateDB = {}
  end
  -- The finished sessions of all characters. Earnings.lua says what an entry holds, Tracker.lua adds them.
  if BaggregateDB.history == nil then
    BaggregateDB.history = {}
  end
  -- The same for XP. XP.lua adds them.
  if BaggregateDB.xpHistory == nil then
    BaggregateDB.xpHistory = {}
  end
  -- Only now, because the game may report its Text Size before the saved choice is there.
  ns.applyTextSize()
  EventRegistry:RegisterCallback("TextSizeManager.OnTextScaleUpdated", ns.applyTextSize, ns)
  ns.startPriceRow()
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    onAddonLoaded(...)
  else
    local isLogin = ... -- false after a reload and at every other loading screen
    if isLogin then
      C_Timer.After(SECONDS_BEFORE_CHAT, tellPaused)
    end
  end
end)

SLASH_BAGGREGATE1 = "/baggregate"
-- text: what the player typed after the command. The game has already trimmed it.
SlashCmdList.BAGGREGATE = function(text)
  local word = text:lower()
  local name, status, toggle -- of the tracker that the word stands for, nil for any other word
  if word == "tracker" then
    name, status, toggle = "gold", ns.getGoldStatus(), ns.toggleTracker
  elseif word == "xp" then
    name, status, toggle = "XP", ns.getXPStatus(), ns.toggleXP
  end

  if word == "options" then
    ns.openOptions()
  elseif word == "radar" then
    ns.toggleRadar()
  elseif not name then
    ns.togglePriceRow()
  elseif status.isOff then
    ChatFrameUtil.DisplaySystemMessageInPrimary(
      ("Baggregate: The %s tracker is turned off. Turn it back on with /baggregate options."):format(name))
  else
    toggle()
  end
end

-- The bag panel, the parts that the windows of the addon draw alike, what both trackers say at Reset, the Text Size of
-- the windows and the places where they open, the saved tables with both histories, the line in the chat after a login,
-- the entry in the game's addon list at the minimap, and the /baggregate command.
-- Shows totals from Summary.lua. Does not read bags or decide prices, shares or qualities.

local addonName, ns = ...

-- Sizes in UI units. Those named TEXT grow with the player's Text Size.
local TITLE_BAR_HEIGHT = 20
local PADDING_LEFT, PADDING_RIGHT, PADDING_BOTTOM = 18, 14, 14
local MIN_CONTENT_WIDTH = 220
local COMMAND_PLACE = 440 -- from the top of the screen down to the bottom edge of the panel
local GAP_BESIDE_BAGS, GAP_ABOVE_BAGS = 11, 8 -- the second one also below them
local SAME_COLUMN = 1 -- bag windows whose left or right edges are closer than this stand in one column

local GAP_ABOVE_NUMBER, GAP_ABOVE_BAR, GAP_ABOVE_BAR_ALONE = 12, 4, 16
local GAP_ABOVE_ROWS, GAP_ABOVE_BUTTONS = 12, 16

local TITLE_TEXT, NUMBER_TEXT, ROW_TEXT, BUTTON_TEXT = 12, 24, 14, 12
local NUMBER_PADDING, ROW_PADDING, BUTTON_PADDING = 2, 8, 8 -- added to the height of the text
local MIN_ROW_HEIGHT, MIN_BUTTON_HEIGHT = 28, 22
local BUTTON_TEXT_PADDING, BUTTON_CLICK_OVERHANG = 28, 1
local SENTENCE_WIDTH = 160

local LIGHT_OVERHANG = 3
local LOADING_ALPHA = 0.65
local FLARE_ALPHA = 0.3
local FADE_SECONDS = 0.3

local BAR_BOX_HEIGHT, BAR_BOX_OVERHANG = 29, 4
local BAR_HEIGHT, BAR_INSET = 15, 6
local BAR_OPEN_END = 26 -- stays empty while something is loading
local BAR_EDGE_WIDTH = 2
local BAR_DARKENED = 0.32 -- of its color, while another row is pointed at

local GLOW_SIZE = 39 / 37 -- of the slot, as in the game's own bags
local DARK_ALPHA = 0.6

local ROW_OVERHANG = 6
local ICON_SIZE, GAP_BEFORE_NAME, GAP_BEFORE_GOLD, GAP_BETWEEN_COINS = 24, 8, 16, 8
local WIDEST_TWO_DIGITS = 88
local STRIP_END_WIDTH, STRIP_ALPHA = 6, 0.2

local FILTER_TEXT_PADDING = 48
local FILTER_ART_OVERHANG = 4
local FILTER_LOWER = 4 -- than the row of buttons
local GAP_BEFORE_MARKS, MARK_WIDTH, GAP_BETWEEN_MARKS = 10, 4, 4
local MARK_HEIGHT, MARK_HEIGHT_OFF, MARK_EDGE = 10, 2, 1
local GAP_AFTER_MARKS = 16
local MENU_ART_OVERHANG, MENU_RAISE = 10, 4
local MIN_ENTRY_HEIGHT = 20

-- Of the bag panel while the player drags it
local TITLE_GRIP_HEIGHT = 24
local SECONDS_BETWEEN_LOOKS = 0.05
local OUTLINE_LEFT, OUTLINE_TOP, OUTLINE_BOTTOM = 4, 3, 2 -- inside, above and below the panel, where its metal ends
local OUTLINE_ART = 8 -- how far the art of the line reaches beyond its filling
local GROUND_OVERHANG, GROUND_ALPHA = 3, 0.4
local LANDING_ALPHA = 0.6

-- Of the windows that the player can drag, until that happens
local FIRST_PLACE = 16 -- from the left edge of the screen
local GAP_BETWEEN_WINDOWS = 8

-- Of the windows with a session. Those named SESSION differ from the bag panel.
local SESSION_GAP_ABOVE_NUMBER, SESSION_GAP_ABOVE_ROWS, SESSION_GAP_ABOVE_BUTTONS = 8, 4, 12
local GAP_ABOVE_DIVIDER, DIVIDER_HEIGHT, GAP_ABOVE_TOTAL = 6, 1, 1
local MIN_PLAIN_ROW_HEIGHT = 24 -- of a row without an icon
local GAP_BETWEEN_BUTTONS = 8
local WIDEST_CLOCK = "00:00:00" -- the widest time there is room for
local TITLE_LEFT, TITLE_RIGHT = 58, -52 -- room for two buttons, with the same middle as the template's 30 and -24
local MIN_SMALL_HEIGHT = 80 -- of the window. The corners of the frame need that much.
local GAP_BEFORE_PAUSED = 8
local PLAY_SIZE, PLAY_OVERHANG, GAP_AFTER_PLAY = 32, 6, 12 -- its art leaves the overhang empty on the left
local NUMBER_SECONDS = 10 -- how long the number stays as it is while no amount changes
local HINT_RIGHT, HINT_BELOW, HINT_ABOVE = 4, 4, 6 -- from a left corner of the small form to its tooltip

-- What the other windows of the addon need of these, so that no number is written in two files.
ns.sizes = {
  ROW_TEXT = ROW_TEXT, MIN_ROW_HEIGHT = MIN_ROW_HEIGHT, MIN_PLAIN_ROW_HEIGHT = MIN_PLAIN_ROW_HEIGHT,
  LIGHT_OVERHANG = LIGHT_OVERHANG, LOADING_ALPHA = LOADING_ALPHA,
  BAR_HEIGHT = BAR_HEIGHT, BAR_INSET = BAR_INSET, BAR_DARKENED = BAR_DARKENED,
  ROW_OVERHANG = ROW_OVERHANG, STRIP_ALPHA = STRIP_ALPHA,
  ICON_SIZE = ICON_SIZE, GAP_BEFORE_NAME = GAP_BEFORE_NAME,
  GAP_BEFORE_GOLD = GAP_BEFORE_GOLD, GAP_BETWEEN_COINS = GAP_BETWEEN_COINS, WIDEST_TWO_DIGITS = WIDEST_TWO_DIGITS,
  GAP_BETWEEN_BUTTONS = GAP_BETWEEN_BUTTONS,
  GAP_BEFORE_HISTORY = 16, -- only the trackers have that button, so this needs no local
}
ns.NO_VALUE = "--" -- what the other windows show for an amount they do not have
ns.FIRST_MINUTE = "Shown after one minute."
ns.NO_SESSION = "No session"
ns.GOLD_PER_HOUR, ns.XP_PER_HOUR = "Gold per Hour", "XP per Hour" -- the titles of the trackers
ns.LEFT_OUT = "Not saved: sessions under one minute or with nothing counted."
ns.AFTER_RESET = { -- saved, or the reason from ns.toEntry and ns.toXPEntry. Each tracker has its own for tooLittle.
  saved = "Saved to the history.",
  tooShort = "Not saved: under one minute.",
  nothing = "Not saved: nothing was counted.",
}
ns.GRAY = { r = 0.7, g = 0.7, b = 0.7 } -- of borders and bars that say nothing about item quality
ns.OVERLAY_RAISE = 5 -- of an overlay above its slot, so that cooldown, padlock and sign are covered too

local BLACK = { r = 0, g = 0, b = 0 }
local WHITE = { r = 1, g = 1, b = 1 }
local FLARE_COLOR = { r = 1, g = 0.82, b = 0 }

local QUALITIES = {
  Enum.ItemQuality.Poor, Enum.ItemQuality.Common, Enum.ItemQuality.Uncommon,
  Enum.ItemQuality.Rare, Enum.ItemQuality.Epic, Enum.ItemQuality.Legendary,
}
local COINS = { "gold", "silver", "copper" }
local SIDES = { "left", "above", "right", "below" } -- of the bags, in the order in which the panel tries them
local NO_ROOM = { -- in the tooltip of the title, by the chosen side
  left = "Does not fit on the left at the moment.",
  above = "Does not fit above at the moment.",
  right = "Does not fit on the right at the moment.",
  below = "Does not fit below at the moment.",
}
local PAUSE, RESUME = "Pause", "Resume"
local GOES_ON, KEPT = "The session goes on.", "The session is kept." -- while the player points at the X
local REOPEN = "Open the window again with %s on the bag panel." -- %s: the word on that button
local PLAY_ART, PAUSE_ART = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-", "Interface\\TimeManager\\PauseButton"
local PAUSE_PRESSED = 0.6 -- brightness, because the game has no picture of it pressed
local SECONDS_BEFORE_CHAT = 3 -- after a login, as the game waits before a line of its own
local PAUSED = { -- in the chat. %s: the words on the buttons of the bag panel
  gold = "Baggregate: Your gold session is paused. Open it with %s on the bag panel.",
  xp = "Baggregate: Your XP session is paused. Open it with %s on the bag panel.",
  both = "Baggregate: Your gold and XP sessions are paused. Open them with %s and %s on the bag panel.",
}
local SENTENCES = {
  empty = "Your bags are empty.",
  noPrice = "Nothing in your bags has a vendor price.",
  allHidden = "Every quality in your bags is switched off.",
}

local function nameOf(quality)
  return _G["ITEM_QUALITY" .. quality .. "_DESC"]
end

-- Asked for on every redraw, because the player can change these colors.
local function colorOf(quality)
  return ColorManager.GetColorDataForItemQuality(quality) or WHITE
end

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
-- anchor: one of the game's, or a function that takes the tooltip for the frame and gives it a place.
-- write: writes the lines.
-- isNeeded: returns whether there is anything to say, left out if there always is. Asked before the tooltip is taken,
-- because someone else may have it.
-- Call this after the frame has set its own OnHide, which would otherwise replace the one here.
function ns.addTooltip(frame, anchor, write, isNeeded)
  local function show()
    if isNeeded and not isNeeded() then
      ns.hideTooltip(frame)
      return
    end
    if type(anchor) == "function" then
      anchor(frame)
    else
      GameTooltip:SetOwner(frame, anchor)
    end
    write()
    GameTooltip:Show()
    hinted = frame
  end
  frame.UpdateTooltip = show
  frame:HookScript("OnEnter", show)
  frame:HookScript("OnLeave", ns.hideTooltip)
  frame:HookScript("OnHide", ns.hideTooltip)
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

local movableWindows = {} -- those that ns.placeWindow keeps apart

-- Lets the player drag the window with the left button. onMoved(window) runs when the drag has ended, also when the
-- window was hidden in the middle of it. The field isBeingDragged is true until then.
-- Call this after the window has set its own OnHide, which would otherwise replace the one here.
function ns.makeMovable(window, onMoved)
  local function stop()
    -- Only in the middle of a drag: the call alone may already count as "the player has placed this window".
    if not window.isBeingDragged then return end
    window.isBeingDragged = false
    window:StopMovingOrSizing()
    onMoved(window)
  end

  table.insert(movableWindows, window)
  window:SetMovable(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function()
    window.isBeingDragged = true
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

-- The light strip of the game's own lists: two ends and a middle that stretches.
function ns.createStrip(parent)
  local left = parent:CreateTexture(nil, "BACKGROUND")
  left:SetAtlas("charactercreate-customize-dropdown-linemouseover-side")
  left:SetWidth(STRIP_END_WIDTH)
  left:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
  local right = parent:CreateTexture(nil, "BACKGROUND")
  right:SetAtlas("charactercreate-customize-dropdown-linemouseover-side")
  right:SetTexCoord(1, 0, 0, 1) -- mirrored
  right:SetWidth(STRIP_END_WIDTH)
  right:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
  local middle = parent:CreateTexture(nil, "BACKGROUND")
  middle:SetAtlas("charactercreate-customize-dropdown-linemouseover-middle")
  middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
  middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
  return { left, middle, right }
end

-- A light strip behind the whole row, on an own frame, so that it shows and fades as one.
function ns.createStripFrame(row)
  local strip = CreateFrame("Frame", nil, row)
  strip:SetAllPoints(row)
  strip:SetFrameLevel(row:GetFrameLevel() - 1)
  ns.createStrip(strip)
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
    row[column]:SetPoint("RIGHT", row, "RIGHT", -ROW_OVERHANG, 0)
  end
  return row
end

-- copper: the amount of one kind of coin. GetMoneyString would write "0" for none.
function ns.coinText(copper)
  if copper == 0 then return "" end
  return GetMoneyString(copper, true)
end

-- Writes the amount into the coin columns, 0 as "0" with the copper coin.
function ns.setAmount(row, copper)
  row.gold:SetText(ns.coinText(copper - copper % COPPER_PER_GOLD))
  row.silver:SetText(ns.coinText(copper % COPPER_PER_GOLD - copper % COPPER_PER_SILVER))
  row.copper:SetText(copper == 0 and GetMoneyString(0, true) or ns.coinText(copper % COPPER_PER_SILVER))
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
    widths[column] = ns.measureWidest(row[column], { widest[column] })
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
  local right = ROW_OVERHANG
  for index = #row.columns - 1, 1, -1 do
    right = right + widths[row.columns[index + 1]] + GAP_BETWEEN_COINS
    row[row.columns[index]]:SetPoint("RIGHT", row, "RIGHT", -right, 0)
  end
end

-- height: of the content.
function ns.fitWindow(window, widths, height)
  local windowHeight = TITLE_BAR_HEIGHT + height + PADDING_BOTTOM
  window:SetSize(PADDING_LEFT + widths.content + PADDING_RIGHT, windowHeight)
  -- Without rows the bag panel is so low that the lower corners of its frame would lie over the upper ones.
  NineSliceUtil.UpdateCornerCropping(window, windowHeight)
end

-- The Text Size: the one saved for our windows or, without one, the game's.
do -- because Lua allows a file 200 locals at a time, and this one is close to that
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

-- Shows the parts of the present form and places everything from the title bar down to the note line, for both forms.
-- Widens the content if the small form needs more, so that both are equally wide.
-- Returns where the rows begin, from the upper edge of the content.
function ns.layOutTop(window, widths)
  local content = window.content
  local isLarge = not window.state.isSmall
  window.body:SetShown(isLarge)
  window.smallBody:SetShown(not isLarge)

  local clockWidth = ns.measureWidest(window.clock, { WIDEST_CLOCK })
  window.pausedWord:SetFontHeight(ns.getTitleHeight())
  -- The time stays in the middle, so each side of it needs room for the wider of button and word.
  local sideWidth = math.max(
    PLAY_SIZE - PLAY_OVERHANG + GAP_AFTER_PLAY,
    GAP_BEFORE_PAUSED + ns.measureWidest(window.pausedWord, { QUEUED_STATUS_SUSPENDED })
  )
  widths.content = math.max(widths.content, clockWidth + 2 * sideWidth)

  local numberHeight, clockHeight = ns.getNumberHeight(), getClockHeight()
  local top = SESSION_GAP_ABOVE_NUMBER
  window.playButton:SetPoint("LEFT", content, "TOPLEFT", -PLAY_OVERHANG, -top - (numberHeight + clockHeight) / 2)
  window.light:SetSize(widths.content, numberHeight + clockHeight + 2 * LIGHT_OVERHANG)
  window.light:SetPoint("TOP", content, "TOP", 0, LIGHT_OVERHANG - top)
  window.number:SetPoint("CENTER", content, "TOP", 0, -top - numberHeight / 2)
  top = top + numberHeight
  window.clockBox:SetSize(clockWidth, clockHeight)
  window.clockBox:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + clockHeight

  window.barBox:SetSize(widths.content + 2 * BAR_BOX_OVERHANG, BAR_BOX_HEIGHT)
  window.barBox:SetPoint("TOP", content, "TOP", 0, -top)
  return top + BAR_BOX_HEIGHT + ns.getNoteHeight() + SESSION_GAP_ABOVE_ROWS
end

-- Places everything from the divider down to the buttons and gives the window the size of its present form. Its top
-- left corner stays. The field fullHeight keeps the height of the large form.
-- top: where the rows above end, from the upper edge of the content.
function ns.layOutBottom(window, totalRow, widths, top)
  local content = window.content
  top = top + GAP_ABOVE_DIVIDER
  window.divider:SetSize(widths.content, DIVIDER_HEIGHT)
  window.divider:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + DIVIDER_HEIGHT + GAP_ABOVE_TOTAL
  local totalHeight = ns.getRowHeight(MIN_PLAIN_ROW_HEIGHT)
  ns.placeRow(totalRow, widths, top, totalHeight)
  top = top + totalHeight + SESSION_GAP_ABOVE_BUTTONS + ns.getButtonHeight()

  window.fullHeight = TITLE_BAR_HEIGHT + top + PADDING_BOTTOM
  if window.state.isSmall then
    top = math.max(
      SESSION_GAP_ABOVE_NUMBER + ns.getNumberHeight() + getClockHeight(),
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
-- Call this after every change of the session, because the options page follows from here too.
-- Returns whether the session is paused.
function ns.drawSession(window, session, onTick)
  local isRunning = session ~= nil and session.runningSince ~= nil
  local isPaused = session ~= nil and not isRunning
  window.session = session -- for the tooltip of the X

  window.light:SetShown(isRunning)
  window.mainButton:SetText(isRunning and PAUSE or isPaused and RESUME or START)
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
function ns.drawClock(window, session, now)
  if not session then
    window.clock:SetText(ns.NO_VALUE)
    return
  end
  local seconds = ns.getSeconds(session, now)
  window.clock:SetText(ns.formatClock(seconds))
  return math.floor(seconds / NUMBER_SECONDS)
end

-- Whether the player has switched the tracker off for this character. Anything else than true counts as on.
function ns.isOff(window)
  return window.state.isOff == true
end

-- Lets the button on the bag panel and the X of the window open and close it, lets its arrow make it small and large,
-- lets the player drag it, and adds the tooltips of X, arrow, play button and small form.
-- measureAndDraw: runs when the window appears or changes its form, and for another Text Size, for that also while the
-- window is closed.
-- writeDetails: writes the tooltip of the small form. Must not change the session.
-- stop: runs when the tracker is switched off. Pauses a running session and makes no sound.
-- Returns what the button does, for the command, and the function that switches the tracker off or on.
-- window.state: what ns.openAsLeft brings back after a login or a reload.
function ns.connectWindow(window, button, measureAndDraw, writeDetails, stop)
  window.state = {} -- until the saved one is there
  window.panelButton = button -- for ns.openAsLeft
  local function drawButton()
    ns.setSwitch(button, window:IsShown()) -- still true if only the whole interface was hidden
  end
  local function toggle()
    -- Only here, where the player acts. OnShow and OnHide also run when the whole interface is hidden.
    window.state.isOpen = not window:IsShown()
    window:SetShown(window.state.isOpen)
    if window:IsShown() then
      ns.placeWindow(window)
    end
    drawButton() -- OnShow and OnHide do not run if the player has hidden the whole interface
    PlaySound(window:IsShown() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_QUIT)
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
    button:SetShown(isOn)
    ns.arrangeButtons()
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

  button:SetScript("OnClick", toggle)
  -- Instead of the template's own handler, which calls HideUIPanel. An addon may not do that in combat.
  window.closeButton:SetScript("OnClick", toggle)
  -- Both run before the template changes its picture, so only state.isSmall tells the form. It also makes the sound.
  window.sizeButton:SetOnMinimizedCallback(function() setForm(true) end)
  window.sizeButton:SetOnMaximizedCallback(function() setForm(false) end)
  window:SetScript("OnShow", function()
    drawButton()
    measureInPlace() -- the Text Size may have changed while the window was closed
  end)
  window:SetScript("OnHide", function()
    drawButton()
    setTicker(window, nil)
  end)
  ns.makeMovable(window, function()
    window.state.top = nil
    ns.holdCorner(window)
  end)

  -- Below the small form, or above it in the lower half of the screen, so that no button is covered.
  local function hangOnWindow(frame)
    GameTooltip:SetOwner(frame, "ANCHOR_NONE")
    if window:GetTop() + window:GetBottom() < UIParent:GetHeight() then
      GameTooltip:SetPoint("BOTTOMLEFT", window, "TOPLEFT", HINT_RIGHT, HINT_ABOVE)
    else
      GameTooltip:SetPoint("TOPLEFT", window, "BOTTOMLEFT", HINT_RIGHT, -HINT_BELOW)
    end
  end
  ns.addTooltip(window, hangOnWindow, writeDetails, function() return window.state.isSmall end)
  ns.addTooltip(window.playButton, hangOnWindow, function()
    GameTooltip_SetTitle(GameTooltip, window.mainButton:GetText()) -- both do the same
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
    local reopen = REOPEN:format(button.words[1])
    if not window.session then
      GameTooltip_SetTitle(GameTooltip, reopen)
      return
    end
    GameTooltip_SetTitle(GameTooltip, window.session.runningSince and GOES_ON or KEPT)
    GameTooltip_AddNormalLine(GameTooltip, reopen)
  end)

  -- The owner is the window, not ns: an owner has one callback per event, and those of ns belong to the bag panel.
  EventRegistry:RegisterCallback("Baggregate.TextSize", function() measureInPlace() end, window)
  return toggle, switch
end

-- For a login or a reload, after the session was taken over: opens the window if the player had left it open, with or
-- without a session. While nothing is saved about the window yet, it opens if there is a session. If the tracker is
-- switched off, it opens nothing and takes the button away.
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
  if ns.isOff(window) then
    window.panelButton:Hide()
    ns.arrangeButtons()
  elseif window.state.isOpen then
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

-- The bag panel

local panel = ns.createWindow("BaggregatePanel", SELL_PRICE)
local content, light, number = panel.content, panel.light, panel.number
table.insert(UISpecialFrames, "BaggregatePanel") -- Escape closes it
ns.panel = panel -- for BagButton.lua

-- A second light on top of the first, seen only while it fades after the total has changed.
local flare = content:CreateTexture(nil, "BORDER")
flare:SetAtlas("UI-Character-Info-ItemLevel-Bounce")
flare:SetAllPoints(light)
flare:SetBlendMode("ADD")
flare:SetVertexColor(FLARE_COLOR.r, FLARE_COLOR.g, FLARE_COLOR.b)
local flareMotion = ns.createFade(flare, FLARE_ALPHA)

-- The texts have no width of their own, except the sentence, so the client never cuts them off.
number:SetPoint("CENTER", light, "CENTER", 0, 0)
local sentence = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight")

local barBox = ns.createBarBox(panel)
local note = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")
note:SetPoint("TOP", barBox, "BOTTOM", 0, 0)

-- Never give Filter an is-default callback: it would show the template's red reset button.
-- The template has read its font settings by now, so its text is set again in measureAnew.
local filter = CreateFrame("DropdownButton", nil, content, "WowStyle1FilterDropdownTemplate")
filter:SetHitRectInsets(-FILTER_ART_OVERHANG, -FILTER_ART_OVERHANG, -FILTER_ART_OVERHANG, -FILTER_ART_OVERHANG)
filter.baseFontObject = "BaggregateFontNormal"
filter.disableFontObject = "BaggregateFontDisable"
filter.resizeToTextPadding = FILTER_TEXT_PADDING
filter.Text:SetFontObject(filter.baseFontObject)
filter.Text:SetHeight(0)
filter.Text:ClearAllPoints()
filter.Text:SetPoint("CENTER", filter, "CENTER", 0, 0)
-- Right of the bags the menu opens on the other side of the panel, away from them. place() picks one of the two.
local menuOnLeft = AnchorUtil.CreateAnchor("BOTTOMRIGHT", panel, "BOTTOMLEFT", -MENU_ART_OVERHANG, MENU_RAISE)
local menuOnRight = AnchorUtil.CreateAnchor("BOTTOMLEFT", panel, "BOTTOMRIGHT", MENU_ART_OVERHANG, MENU_RAISE)
-- The template does not redraw when its menu closes, so Filter would keep its "menu open" look.
filter:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, filter.OnButtonStateChanged, filter)

-- One mark per quality beside Filter, shown while any quality is switched off.
local markBox = CreateFrame("Frame", nil, content)
markBox:SetSize(#QUALITIES * (MARK_WIDTH + GAP_BETWEEN_MARKS) - GAP_BETWEEN_MARKS, MARK_HEIGHT)
markBox:SetPoint("LEFT", filter, "RIGHT", GAP_BEFORE_MARKS, 0)
local markByQuality = {}
for index, quality in ipairs(QUALITIES) do
  local mark = markBox:CreateTexture(nil, "ARTWORK")
  mark:SetWidth(MARK_WIDTH)
  mark:SetPoint("BOTTOMLEFT", markBox, "BOTTOMLEFT", (index - 1) * (MARK_WIDTH + GAP_BETWEEN_MARKS), 0)
  local edge = markBox:CreateTexture(nil, "BORDER")
  edge:SetColorTexture(BLACK.r, BLACK.g, BLACK.b)
  edge:SetPoint("TOPLEFT", mark, "TOPLEFT", -MARK_EDGE, MARK_EDGE)
  edge:SetPoint("BOTTOMRIGHT", mark, "BOTTOMRIGHT", MARK_EDGE, -MARK_EDGE)
  markByQuality[quality] = mark
end

-- Tracker.lua and XP.lua, which load after this file, connect these two with their windows.
ns.goldButton = ns.createSwitch(panel, BONUS_ROLL_REWARD_MONEY)
ns.xpButton = ns.createSwitch(panel, XP)
ns.xpButton:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
ns.goldButton:SetPoint("RIGHT", ns.xpButton, "LEFT", -GAP_BETWEEN_BUTTONS, 0)

-- Not ns.makeMovable: the other windows would line up with the panel, and it has to land beside the bags.
panel:SetMovable(true)
panel:RegisterForDrag("LeftButton")
panel:SetDontSavePosition(true)

-- The game's own bar for dragging, over the title. It has handlers of its own, so ours are hooked to them.
local titleGrip = CreateFrame("Button", nil, panel, "PanelDragBarTemplate")
titleGrip:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
titleGrip:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
titleGrip:SetHeight(TITLE_GRIP_HEIGHT)
titleGrip:SetFrameLevel(panel.TitleContainer:GetFrameLevel() + 1)
titleGrip:RegisterForClicks("RightButtonUp")
titleGrip.showCursorOnHover = true

-- The blue line and filling that Edit Mode draws around what can be moved. The filling, in the field Center, ends where
-- the metal of the panel does, and the line lies just outside it.
-- Not NineSliceCodeTemplate: on the panel it would take over the metal frame.
local function createOutline(parent)
  local outline = CreateFrame("Frame", nil, parent)
  outline:SetPoint("TOPLEFT", parent, "TOPLEFT", OUTLINE_LEFT - OUTLINE_ART, OUTLINE_TOP + OUTLINE_ART)
  outline:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", OUTLINE_ART, -OUTLINE_BOTTOM - OUTLINE_ART)
  NineSliceUtil.ApplyIdenticalCornersLayout(outline, "editmode-actionbar-highlight")
  -- This layout begins the filling where the corners end, Edit Mode in the middle of them.
  outline.Center:SetPoint("TOPLEFT", outline, "TOPLEFT", OUTLINE_ART, -OUTLINE_ART)
  outline.Center:SetPoint("BOTTOMRIGHT", outline, "BOTTOMRIGHT", -OUTLINE_ART, OUTLINE_ART)
  return outline
end

-- Stands where the carried panel will land. The dark ground makes the outline stand out from snow and water.
local landing = CreateFrame("Frame", nil, UIParent)
landing:Hide()
landing:SetFrameStrata("MEDIUM")
local filling = createOutline(landing).Center
local ground = landing:CreateTexture(nil, "BACKGROUND")
ground:SetColorTexture(BLACK.r, BLACK.g, BLACK.b, GROUND_ALPHA)
ground:SetPoint("TOPLEFT", filling, "TOPLEFT", -GROUND_OVERHANG, GROUND_OVERHANG)
ground:SetPoint("BOTTOMRIGHT", filling, "BOTTOMRIGHT", GROUND_OVERHANG, -GROUND_OVERHANG)

-- Lights up around the panel when it has landed.
local landingLight = createOutline(panel)
landingLight:SetFrameLevel(titleGrip:GetFrameLevel() + 1)
local landingMotion = ns.createFade(landingLight, LANDING_ALPHA)

local carryTicker -- looks at the bags while the player carries the panel, nil at any other time

-- One part per quality: its row and its piece of the bar. Created once, then reused.
local parts = {} -- from the lowest quality up
local partByQuality = {}

-- The game's bag windows, in the order in which it lays them out. The keyring has one of them too.
-- Ask them IsVisible, not IsShown: replacement bag addons keep them below a hidden frame, where they still
-- count as shown.
local bagWindows = { ContainerFrameCombinedBags }
for index = 1, NUM_CONTAINER_FRAMES do
  table.insert(bagWindows, _G["ContainerFrame" .. index])
end
ns.bagWindows = bagWindows -- for Signs.lua

-- How the slots of the bags look while the player points at a row.
do -- because Lua allows a file 200 locals at a time, and this one is close to that
  -- The looks in BaggregateDB.highlight: a strong glow, a white frame, only the others darkened, and none at all
  local LOOKS = { strong = true, frame = true, dark = true, off = true }

  -- Returns the saved word, nil for the glow. An unknown one, for example from a later version, counts as the glow.
  function ns.getHighlight()
    local word = BaggregateDB.highlight
    if LOOKS[word] then return word end
  end

  local function createGlow(overlay)
    local glow = overlay:CreateTexture(nil, "ARTWORK")
    glow:SetBlendMode("ADD")
    glow:SetPoint("CENTER", overlay, "CENTER", 0, 0)
    return glow
  end

  -- Returns a frame that can lie over a slot, with the parts of every look. Whoever creates it gives it its place.
  function ns.createOverlay(parent)
    local overlay = CreateFrame("Frame", nil, parent)
    overlay.glow, overlay.secondGlow = createGlow(overlay), createGlow(overlay)
    overlay.frame = overlay:CreateTexture(nil, "ARTWORK")
    overlay.frame:SetTexture("Interface\\Common\\WhiteIconFrame")
    overlay.frame:SetAllPoints(overlay)
    overlay.dark = overlay:CreateTexture(nil, "ARTWORK")
    overlay.dark:SetColorTexture(BLACK.r, BLACK.g, BLACK.b, DARK_ALPHA)
    overlay.dark:SetPoint("CENTER", overlay, "CENTER", 0, 0)
    return overlay
  end

  -- Gives the overlay the look that counts. Sets every part each time, because the overlay may have had another look,
  -- quality or size before. Call this when it has its place, because the glow and the dark layer go by its size.
  -- isCounted: whether the slot belongs to the row. quality: of the item in it, only needed then.
  function ns.drawOverlay(overlay, quality, isCounted)
    local look = ns.getHighlight()
    if isCounted then
      -- The game's glow on new items. Where it names none, the game takes the white one too.
      local atlas = ColorManager.GetAtlasDataForNewItemQuality(quality) or "bags-glow-white"
      overlay.glow:SetAtlas(atlas)
      overlay.secondGlow:SetAtlas(atlas)
    end
    -- The dark layer is as large as the glow, because the game's gold frame of a quest item and its light of a new item
    -- reach past the slot.
    local size = overlay:GetWidth() * GLOW_SIZE
    for _, texture in ipairs({ overlay.glow, overlay.secondGlow, overlay.dark }) do
      texture:SetSize(size, size)
    end
    overlay.glow:SetShown(isCounted and (look == nil or look == "strong"))
    overlay.secondGlow:SetShown(isCounted and look == "strong")
    overlay.frame:SetShown(isCounted and look == "frame")
    overlay.dark:SetShown(not isCounted)
    overlay:SetShown(look ~= "off")
  end
end

-- What lies over the slots of the open bags: one frame per slot, created on first use, then reused.
local overlays = {}

local function clearHighlight()
  for _, overlay in ipairs(overlays) do
    overlay:Hide()
  end
  -- The tooltip is shared: while the player points at a bag item, it belongs to that item.
  for _, part in ipairs(parts) do
    ns.hideTooltip(part.row)
  end
end

local function explainMissing(part, count, isAnyWindowOpen)
  local text = count .. " items are in closed bags."
  if not isAnyWindowOpen then
    text = "Highlighting works only in the game's own bag windows."
  elseif count == 1 then
    text = "1 item is in a closed bag."
  end
  GameTooltip:SetOwner(part.row, "ANCHOR_LEFT")
  GameTooltip_SetTitle(GameTooltip, nameOf(part.quality))
  GameTooltip_AddNormalLine(GameTooltip, text)
  GameTooltip:Show()
end

-- Lets the items counted in the row stand out and darkens every other slot. Never write to a bag window or an item
-- button, and never hook one: the game could then block using items in combat. Never store a button either,
-- because the game hands them out anew each time a bag opens.
local function highlight(part)
  if ns.getHighlight() == "off" then return end

  local isCounted = {}
  for _, item in ipairs(part.items) do
    isCounted[item.bag .. ":" .. item.slot] = true
  end

  local used, missing, isAnyWindowOpen = 0, #part.items, false
  for _, window in ipairs(bagWindows) do
    if window:IsVisible() then
      isAnyWindowOpen = true
      for _, button in window:EnumerateValidItems() do
        -- The slots of a bag collapsed in the controller interface count as visible but have no place.
        if button:IsVisible() and button:GetLeft() then
          used = used + 1
          -- Never create it inside the bag window: the game's controller navigation hooks CreateFrame and would look
          -- for the buttons of an open window anew, which it refuses to an addon in a fight.
          overlays[used] = overlays[used] or ns.createOverlay(UIParent)
          local overlay = overlays[used]
          local standsOut = isCounted[button:GetBagID() .. ":" .. button:GetID()] or false
          if standsOut then
            missing = missing - 1
          end
          -- A child of the bag window: the game raises that window with all its children when it opens, very likely
          -- without telling it in GetFrameLevel, so a child of UIParent stays below the bags. Not a child of the
          -- panel: a click raises the panel with all its children, over any window that lies on the bags.
          -- Set each time, because the overlay may have covered a slot of another window, and before the level,
          -- because a new parent changes it.
          overlay:SetParent(window)
          overlay:SetAllPoints(button)
          overlay:SetFrameLevel(button:GetFrameLevel() + ns.OVERLAY_RAISE)
          ns.drawOverlay(overlay, part.quality, standsOut)
        end
      end
    end
  end

  if missing > 0 then
    explainMissing(part, missing, isAnyWindowOpen)
  end
end

-- The only place that sets how the row pointed at, all others and the bag items look.
-- pointed: the part of the row, or nil for none.
local function pointAt(pointed)
  clearHighlight() -- first, so that no error below can leave the bags dark
  if carryTicker then
    pointed = nil
  end
  for _, part in ipairs(parts) do
    local isPointed = part == pointed
    for _, texture in ipairs(part.strip) do
      texture:SetAlpha(isPointed and STRIP_ALPHA or 0)
    end
    local nameColor = isPointed and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
    part.row.name:SetTextColor(nameColor.r, nameColor.g, nameColor.b)
    local color = colorOf(part.quality)
    local brightness = (isPointed or not pointed) and 1 or BAR_DARKENED
    part.bar:SetStatusBarColor(color.r * brightness, color.g * brightness, color.b * brightness)
  end
  -- A hidden panel does not hide the overlays, so none may appear while it is hidden.
  if pointed and pointed.items and panel:IsVisible() then
    highlight(pointed)
  end
end

local function createPart(quality)
  local part = { quality = quality }

  -- The lower quality covers the higher one.
  part.bar = ns.createBar(barBox, Enum.ItemQualityMeta.NumValues - quality)
  part.row = ns.createRow(panel, nameOf(quality))
  part.row:EnableMouseMotion(true)
  part.row:SetScript("OnEnter", function() pointAt(part) end)
  part.row:SetScript("OnLeave", function() pointAt(nil) end)
  part.strip = ns.createStrip(part.row)

  partByQuality[quality] = part
  table.insert(parts, part)
  table.sort(parts, function(left, right) return left.quality < right.quality end)
end

for _, quality in ipairs(QUALITIES) do
  createPart(quality)
end

-- Drawing

local items -- the last list from the bags, for redraws without a scan
local shownTotal -- what the number shows, nil until the first drawing after opening

-- Widths of the columns and of the content. They only grow until they are measured anew,
-- so that the open panel never gets narrower.
local widths

local function grow(key, width)
  widths[key] = math.max(widths[key], math.ceil(width))
end

local function measureAnew()
  widths = ns.measureColumns(parts[1].row)
  filter:SetText(FILTER) -- also sets its width from the text
  local width, gap = filter:GetWidth() + GAP_BEFORE_MARKS + markBox:GetWidth(), GAP_AFTER_MARKS
  for _, button in ipairs({ ns.goldButton, ns.xpButton }) do
    ns.fitButton(button)
    if button:IsShown() then -- not while its tracker is switched off
      width, gap = width + gap + button:GetWidth(), GAP_BETWEEN_BUTTONS
    end
  end
  grow("content", width)
end

local function drawParts(rows, isLoading, isOpening)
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
    local color = colorOf(part.quality)
    part.items = row and row.items -- nil without a row, so that nothing old can glow

    if row then
      shareSum = shareSum + row.share
      part.row.icon:SetTexture(row.icon)
      ns.setAmount(part.row, row.value)
      for _, coin in ipairs(COINS) do
        grow(coin, part.row[coin]:GetUnboundedStringWidth())
      end
    end
    grow("name", part.row.name:GetUnboundedStringWidth())
    part.row:SetShown(row ~= nil)
    part.row.border:SetVertexColor(color.r, color.g, color.b)

    part.bar:SetPoint("RIGHT", barBox, "RIGHT", -barRight, 0)
    part.bar:SetValue(shareSum, Enum.StatusBarInterpolation.ExponentialEaseOut)
    if isOpening then
      part.bar:SetToTargetValue() -- no gliding, and none left over from before the panel was closed
    end
    part.bar.edge:SetShown(row ~= nil and row ~= rows[#rows])
  end
end

local function drawMarks()
  local hidden = BaggregateDB.hiddenQualities
  markBox:SetShown(next(hidden) ~= nil)
  for quality, mark in pairs(markByQuality) do
    local color = hidden[quality] and DISABLED_FONT_COLOR or colorOf(quality)
    mark:SetColorTexture(color.r, color.g, color.b)
    mark:SetHeight(hidden[quality] and MARK_HEIGHT_OFF or MARK_HEIGHT)
  end
end

local contentHeight -- what the content of the panel needs, set by layOut

-- Stacks everything from the title bar down and gives the panel its size, which place() changes below the bags.
local function layOut(rows, isLoading)
  local top = GAP_ABOVE_BAR_ALONE
  if #rows > 0 then
    local numberHeight = ns.getNumberHeight()
    light:SetSize(widths.content, numberHeight + 2 * LIGHT_OVERHANG)
    light:SetPoint("TOP", content, "TOP", 0, LIGHT_OVERHANG - GAP_ABOVE_NUMBER)
    top = GAP_ABOVE_NUMBER + numberHeight + GAP_ABOVE_BAR
  end

  barBox:SetSize(widths.content + 2 * BAR_BOX_OVERHANG, BAR_BOX_HEIGHT)
  barBox:SetPoint("TOP", content, "TOP", 0, -top)
  top = top + BAR_BOX_HEIGHT

  if isLoading then
    top = top + ns.getNoteHeight()
  end

  if #rows > 0 then
    local rowHeight = ns.getRowHeight(MIN_ROW_HEIGHT)
    top = top + GAP_ABOVE_ROWS
    for _, row in ipairs(rows) do
      ns.placeRow(partByQuality[row.quality].row, widths, top, rowHeight)
      top = top + rowHeight
    end
  elseif not isLoading then
    top = top + GAP_ABOVE_ROWS
    sentence:SetWidth(ns.scale(SENTENCE_WIDTH, 0.5))
    sentence:SetPoint("TOP", content, "TOP", 0, -top)
    top = top + sentence:GetStringHeight()
  end

  -- Filter hangs on the bottom edge, so that it stays where it is when the rows change.
  local buttonHeight = ns.getButtonHeight()
  filter:SetHeight(buttonHeight - FILTER_LOWER)
  filter:SetPoint("LEFT", content, "BOTTOMLEFT", 0, buttonHeight / 2)
  contentHeight = top + GAP_ABOVE_BUTTONS + buttonHeight
  ns.fitWindow(panel, widths, contentHeight)
end

-- The place on the screen

-- getEdge: "GetLeft", "GetRight", "GetTop" or "GetBottom". Frames answer in units of their own scale, and the game
-- shrinks the bags but not the panel, so this converts to the panel's units. Nil while the frame has no place yet.
local function edgeOf(frame, getEdge)
  local edge = frame[getEdge](frame)
  return edge and edge * frame:GetEffectiveScale() / panel:GetEffectiveScale()
end

-- Returns the frame with its edges, nil while it is hidden or has no place yet.
local function measureFrame(frame)
  if not frame:IsVisible() or not frame:GetLeft() then return end
  return {
    frame = frame,
    left = edgeOf(frame, "GetLeft"), right = edgeOf(frame, "GetRight"),
    top = edgeOf(frame, "GetTop"), bottom = edgeOf(frame, "GetBottom"),
  }
end

-- Returns what the places beside the bags depend on, nil when no bag window is shown.
local function measureBags()
  local inTheWay = {}
  -- Of the leftmost column the lowest and the highest window, of the rightmost one the lowest.
  local lowest, highest, lowestRight
  for _, window in ipairs(bagWindows) do
    local bag = measureFrame(window)
    if bag then
      table.insert(inTheWay, bag)
      if not lowest or bag.left < lowest.left - SAME_COLUMN then
        lowest, highest = bag, bag
      elseif bag.left < lowest.left + SAME_COLUMN then
        lowest = bag.bottom < lowest.bottom and bag or lowest
        highest = bag.top > highest.top and bag or highest
      end
      if not lowestRight or bag.right > lowestRight.right + SAME_COLUMN
        or bag.right > lowestRight.right - SAME_COLUMN and bag.bottom < lowestRight.bottom then
        lowestRight = bag
      end
    end
  end
  if not lowest then return end

  local bank = measureFrame(BankFrame)
  if bank then
    table.insert(inTheWay, bank)
  end
  -- Where the action bars at the right edge of the screen begin. The game lays out its bags from there too.
  local rightEnd = UIParent:GetWidth() - EditModeUtil:GetRightActionBarWidth()
  return {
    inTheWay = inTheWay, bank = bank, lowest = lowest, highest = highest, lowestRight = lowestRight,
    rightEnd = rightEnd,
    outerEdge = lowestRight.right > rightEnd / 2 and "RIGHT" or "LEFT", -- in line above and below the bags
  }
end

-- Of the content with the panel at that side. Below the bags there is always room for six rows and the loading note,
-- so that the buttons stay where they are there too. height: what the content needs.
local function getHeightAt(side, height)
  if side ~= "below" then return height end
  return math.max(height, GAP_ABOVE_NUMBER + ns.getNumberHeight() + GAP_ABOVE_BAR + BAR_BOX_HEIGHT + ns.getNoteHeight()
    + GAP_ABOVE_ROWS + #QUALITIES * ns.getRowHeight(MIN_ROW_HEIGHT) + GAP_ABOVE_BUTTONS + ns.getButtonHeight())
end

local heightAtLook -- contentHeight when the panel last looked for a side

-- Returns where the panel would stand at that side of the bags: what its lower corner hangs on, its place on the
-- screen, and whether it has room there. The client holds the panel on the screen, so along that side it is held there
-- first and then looked at.
-- bags: from measureBags. edgeInLine: "LEFT" or "RIGHT", for above and below the bags. bags.outerEdge if left out.
local function spotAt(side, bags, edgeInLine)
  local width = panel:GetWidth()
  local height = TITLE_BAR_HEIGHT + getHeightAt(side, heightAtLook) + PADDING_BOTTOM

  edgeInLine = edgeInLine or bags.outerEdge
  local bag, corner, bagEdge, bagCorner = bags.lowest, edgeInLine, "BOTTOM", edgeInLine
  local x, y = 0, 0
  if side == "left" then
    corner, bagCorner, x = "RIGHT", "LEFT", -GAP_BESIDE_BAGS
  elseif side == "right" then
    bag, corner, bagCorner, x = bags.lowestRight, "LEFT", "RIGHT", GAP_BESIDE_BAGS
  elseif side == "above" then
    bag, bagEdge, y = bags.highest, "TOP", GAP_ABOVE_BAGS
  else
    y = -GAP_ABOVE_BAGS - height
  end
  local left = (bagCorner == "LEFT" and bag.left or bag.right) + x - (corner == "RIGHT" and width or 0)
  local bottom = (bagEdge == "TOP" and bag.top or bag.bottom) + y

  local hasRoom
  local screenHeight = UIParent:GetHeight()
  local heldLeft = math.max(0, math.min(left, UIParent:GetWidth() - width))
  local heldBottom = math.max(0, math.min(bottom, screenHeight - height))
  if side == "left" then -- right of the open bank at every height, as the game lays out its bags
    hasRoom = left >= math.max(0, bags.bank and bags.bank.right or 0)
  else
    if side == "right" then
      bottom = heldBottom
      hasRoom = left + width <= bags.rightEnd
    else
      left = heldLeft
      hasRoom = bottom >= 0 and bottom + height <= screenHeight
    end
    for _, other in ipairs(bags.inTheWay) do
      hasRoom = hasRoom and not (left < other.right and left + width > other.left
        and bottom < other.top and bottom + height > other.bottom)
    end
  end
  return {
    side = side, hasRoom = hasRoom, left = heldLeft, bottom = heldBottom, width = width, height = height,
    point = "BOTTOM" .. corner, frame = bag.frame, relativePoint = bagEdge .. bagCorner, x = x, y = y,
  }
end

-- Returns the side that the player has chosen, nil for left: nothing is saved for it. An unknown word, for example from
-- a later version, counts as left too.
local function chosenSide()
  local side = BaggregateDB.panelSide
  if side == "above" or side == "right" or side == "below" then return side end
end

-- Returns the spot at the player's side, or else at the first side with room. Without any the panel is above the bags,
-- held on the screen. Their left edges are in line then, so that the upper right corner of the bags stays free.
local function spotNow(bags)
  local spot = spotAt(chosenSide() or "left", bags)
  if spot.hasRoom then return spot end
  for _, side in ipairs(SIDES) do
    spot = spotAt(side, bags)
    if spot.hasRoom then return spot end
  end
  return spotAt("above", bags, "LEFT")
end

-- Returns the spot with room that is nearest to the carried panel, from middle to middle. If two are equally near, the
-- one that spotNow takes first. Without any it is above the bags as well.
local function nearestSpot(bags)
  local nearest = spotNow(bags)
  -- The client may have no place to tell for a frame. Then the panel goes where it would stand without the drag.
  if not panel:GetLeft() then return nearest end
  local function getDistance(spot) -- squared, which is enough to compare
    local x = spot.left + spot.width / 2 - (panel:GetLeft() + panel:GetRight()) / 2
    local y = spot.bottom + spot.height / 2 - (panel:GetBottom() + panel:GetTop()) / 2
    return x * x + y * y
  end
  for _, side in ipairs(SIDES) do
    local spot = spotAt(side, bags)
    if spot.hasRoom and getDistance(spot) < getDistance(nearest) then
      nearest = spot
    end
  end
  return nearest
end

-- Returns where the player has put the panel without a bag window: its left and lower edge. Nil for the middle of the
-- screen, also when what is saved cannot be used.
local function chosenPlace()
  local saved = BaggregateDB.panelPlace
  if type(saved) == "table" and type(saved.left) == "number" and type(saved.bottom) == "number" then return saved end
end

-- Returns the spot without a bag window, which has no side. The client holds the panel on the screen.
local function spotWithoutBags()
  local saved = chosenPlace()
  if saved then
    return { point = "BOTTOMLEFT", frame = UIParent, relativePoint = "BOTTOMLEFT", x = saved.left, y = saved.bottom }
  end
  return { point = "BOTTOM", frame = UIParent, relativePoint = "TOP", x = 0, y = -COMMAND_PLACE }
end

local standing = {} -- the spot of the last look or redraw, while the panel is carried the one it would stand at

-- Beside the bags, or at its place without them when no bag window is shown.
-- Always held at the bottom edge, so that the panel grows upward and the buttons stay where they are.
-- A carried panel only gets its height, so nothing but the mouse moves it.
-- isLook: false for a redraw. Then the height of the last look decides, so that a row never changes the side.
-- Returns what measureBags found.
local function place(isLook)
  if isLook then
    heightAtLook = contentHeight
  end
  local bags = measureBags()
  local spot = bags and spotNow(bags) or spotWithoutBags()
  ns.fitWindow(panel, widths, getHeightAt(spot.side, contentHeight))
  filter:SetMenuAnchor(spot.side == "right" and menuOnRight or menuOnLeft)
  if spot.side ~= standing.side or spot.hasRoom ~= standing.hasRoom then
    ns.hideTooltip(titleGrip) -- what it says is no longer true, and it would stay at the old place
  end
  standing = spot
  if not carryTicker then
    panel:ClearAllPoints()
    panel:SetPoint(spot.point, spot.frame, spot.relativePoint, spot.x, spot.y)
  end
  return bags
end

-- Returns the left and the upper edge for ns.placeWindow. Goes from one frame in the way to the next. If that leads off
-- the left of the screen, it may start again to the right. If it leads off the right, it starts again and then comes
-- back to the left. Each of these ways keeps its direction, so it comes to an end.
-- A small window is placed as if it were large, so that it never has to move when it grows.
local function findPlace(window, tracker)
  local width, height = window:GetWidth(), window.fullHeight or window:GetHeight()
  local screenWidth, highestBottom = UIParent:GetWidth(), UIParent:GetHeight() - height
  local left, bottom

  local function findTouched(frames)
    for _, frame in ipairs(frames) do
      if frame ~= window and frame:IsVisible() and edgeOf(frame, "GetLeft")
        and left < edgeOf(frame, "GetRight") and left + width > edgeOf(frame, "GetLeft")
        and bottom < edgeOf(frame, "GetTop") and bottom + height > edgeOf(frame, "GetBottom") then
        return frame
      end
    end
  end
  local function findTouchedBag()
    return findTouched(bagWindows) or findTouched({ panel })
  end

  local function goBeyond(frame, toLeft)
    if toLeft then
      left = edgeOf(frame, "GetLeft") - GAP_BETWEEN_WINDOWS - width
    else
      left = edgeOf(frame, "GetRight") + GAP_BETWEEN_WINDOWS
    end
  end

  -- To the side of the tracker with more room
  local goesLeft = tracker and tracker:GetLeft() + tracker:GetRight() > screenWidth
  local function walk(passesBags)
    left, bottom = FIRST_PLACE, highestBottom / 2
    local ours, touched = tracker, tracker
    repeat
      if touched then
        goBeyond(touched, goesLeft)
      end
      if ours then -- upper edges in line, but on the screen, because the height decides what is touched next
        bottom = math.max(0, math.min(edgeOf(ours, "GetTop") - height, highestBottom))
      end
      ours = findTouched(movableWindows)
      touched = ours or passesBags and findTouchedBag()
    until not touched
  end

  walk(true)
  if left < 0 then
    left = 0
    if findTouchedBag() then -- the other side of the tracker is better than a place over panel or bags
      goesLeft = false
      walk(true)
    end
  end
  if left + width > screenWidth then -- no free place: over our other windows, but not over panel and bags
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
-- tracker: the window to open beside instead, only for a history.
function ns.placeWindow(window, tracker)
  if not window:IsUserPlaced() then
    ns.moveTo(window, findPlace(window, tracker)) -- also keeps it from going beyond the left edge
    if window.state then -- a history has none
      window.state.top = nil
    end
  end
  window:Raise()
end

-- Whether the bag panel, a tracker or a history has a place that the player has chosen.
function ns.hasMovedWindow()
  for _, window in ipairs(movableWindows) do
    if window:IsUserPlaced() then return true end
  end
  return chosenSide() ~= nil or chosenPlace() ~= nil
end

-- Forgets every place that the player has chosen. What is open goes to its first place at once, as if it was opened in
-- the order bag panel, gold tracker, XP tracker, gold history, XP history. What is closed goes there when it opens.
function ns.resetPlaces()
  BaggregateDB.panelSide, BaggregateDB.panelPlace = nil, nil
  for _, window in ipairs(movableWindows) do
    window:SetUserPlaced(false)
    if window:IsShown() then
      window:ClearAllPoints() -- so that none is in the way of another at its old place
    end
  end
  if panel:IsVisible() then
    place(true)
  end

  for _, window in ipairs(movableWindows) do
    if window.state and window:IsShown() then
      ns.placeWindow(window)
    end
  end
  for _, window in ipairs(movableWindows) do
    if not window.state and window:IsShown() then -- a history, beside the tracker whose button has opened it
      ns.placeWindow(window, window.tracker:IsShown() and window.tracker or nil)
    end
  end
end

-- Asks for the focus and for the place, because each alone can be wrong. A row below another window has its place
-- under the mouse but not the focus. It gets no OnEnter, so no OnLeave would ever end its highlight. And when the
-- rows have just changed their places under a mouse that did not move, the focus may still be on the old row.
local function partUnderMouse()
  local isOnRows = false
  for _, part in ipairs(parts) do
    isOnRows = isOnRows or part.row:IsMouseMotionFocus()
  end
  if not isOnRows then return end

  for _, part in ipairs(parts) do
    if part.row:IsShown() and part.row:IsMouseOver() then
      return part
    end
  end
end

-- Sets everything every time, so that nothing is left over from the state before.
-- isLook: as for place, false if left out. The first drawing after opening always is one.
local function draw(isLook)
  local summary = ns.summarize(items, BaggregateDB.hiddenQualities)
  local rows = summary.rows
  local hasRows, isLoading = #rows > 0, summary.loading > 0
  local isOpening = shownTotal == nil

  ns.fitTexts(panel)
  number:SetText(hasRows and GetMoneyString(summary.total, true) or "")
  number:SetAlpha(isLoading and LOADING_ALPHA or 1)
  light:SetShown(hasRows)
  note:SetText(isLoading and RETRIEVING_ITEM_INFO or "")
  sentence:SetText(SENTENCES[summary.message] or "")
  drawParts(rows, isLoading, isOpening)
  drawMarks()

  grow("content", number:GetUnboundedStringWidth())
  grow("content", note:GetUnboundedStringWidth())
  grow("content", ns.getRowWidth(parts[1].row, widths))
  layOut(rows, isLoading)
  place(isLook or isOpening) -- whether there is room beside the bags depends on the new width
  pointAt(partUnderMouse())

  if isOpening or isLoading or not hasRows then
    flareMotion:Stop()
  elseif summary.total ~= shownTotal then
    flareMotion:Restart()
  end
  shownTotal = summary.total
end

-- Dragging the panel, and the title that hints at it

-- Returns the spot where the carried panel would land, nil without a bag window, and shows it to the player.
local function showLanding()
  local bags = place(true)
  local spot = bags and nearestSpot(bags)
  landing:SetShown(spot ~= nil)
  if spot then
    landing:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", spot.left, spot.bottom)
    landing:SetSize(spot.width, spot.height)
  end
  SetCursor("UI_MOVE_CURSOR") -- every time: the title takes it away when the mouse slips off it
  return spot
end

-- Returns nothing, like putDown: otherwise the title would move the panel as well.
local function pickUp()
  if carryTicker then return end
  carryTicker = C_Timer.NewTicker(SECONDS_BETWEEN_LOOKS, showLanding)
  pointAt(nil)
  ns.hideTooltip(titleGrip)
  panel:SetFrameStrata("HIGH") -- above the bags, the bank and the blue place
  panel:StartMoving()
  showLanding()
  landing:Raise()
end

-- Also runs when the panel was hidden in the middle of the drag. Then the player has chosen no side.
local function putDown()
  if not carryTicker then return end
  local spot = panel:IsVisible() and showLanding()
  carryTicker:Cancel()
  carryTicker = nil
  -- Escape may close the bags just before the panel, so ask the blue place too: it is still where the last tick put it.
  -- Bags that have opened since that tick are known only to standing.
  local wasBesideBags = standing.side or landing:IsShown()
  landing:Hide()
  panel:StopMovingOrSizing()
  panel:SetFrameStrata("MEDIUM")
  SetCursor(nil)
  -- Without a bag window the panel stays where it is, also when it was hidden. The client may have no place to tell for
  -- a frame.
  if not wasBesideBags and panel:GetLeft() then
    BaggregateDB.panelPlace = { left = panel:GetLeft(), bottom = panel:GetBottom() }
  end
  if not panel:IsVisible() then return end

  -- Only another side than the one where the panel would stand anyway is a choice. That is asked now and not when the
  -- drag began, because the bank may have opened or closed since.
  if spot and spot.side ~= standing.side then
    BaggregateDB.panelSide = spot.side ~= "left" and spot.side or nil
  end
  place(true)
  panel:Raise() -- over our other windows, if one stands there
  if spot then
    landingMotion:Restart()
  end
  pointAt(partUnderMouse())
end

-- Returns the field of BaggregateDB with the choice that applies now, nil without one.
local function getChoice()
  if standing.side then
    return chosenSide() and "panelSide"
  end
  return chosenPlace() and "panelPlace"
end

local function explainTitle()
  if carryTicker then return end
  GameTooltip:SetOwner(titleGrip, "ANCHOR_TOP")
  GameTooltip_SetTitle(GameTooltip, standing.side and "Drag to another side of your bags" or "Drag to move")
  local side = chosenSide() or "left"
  if standing.side and (standing.side ~= side or not standing.hasRoom) then
    GameTooltip_AddNormalLine(GameTooltip, NO_ROOM[side])
  end
  if getChoice() then
    GameTooltip_AddInstructionLine(GameTooltip, "<Right-click to reset>")
  end
  GameTooltip:Show()
end

local function resetChoice()
  local choice = getChoice()
  if carryTicker or not choice then return end
  BaggregateDB[choice] = nil
  ns.hideTooltip(titleGrip)
  place(true)
  landingMotion:Restart()
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
end

panel:SetScript("OnDragStart", pickUp)
panel:SetScript("OnDragStop", putDown)
titleGrip:SetOnDragStartCallback(pickUp)
titleGrip:SetOnDragStopCallback(putDown)
titleGrip:SetScript("OnClick", resetChoice)
titleGrip:HookScript("OnEnter", explainTitle)
titleGrip:HookScript("OnLeave", ns.hideTooltip)
titleGrip:HookScript("OnHide", ns.hideTooltip)

-- Opening, closing and changed settings

panel:SetScript("OnShow", function()
  -- If the panel was hidden while Filter was held down, it would still look pressed, with its text shifted.
  -- Not in OnHide: a mouse-up that comes after it would shift the text the other way.
  filter:Disable()
  filter:Enable()
  filter.Text:ClearPointsOffset()

  shownTotal = nil
  measureAnew()
  ns.startBagWatch(panel, function(list)
    items = list
    draw()
  end)
end)
panel:SetScript("OnHide", function()
  putDown()
  ns.stopBagWatch(panel)
  pointAt(nil)
end)

-- Not IsShown: with the interface hidden the panel can count as shown before OnShow ever ran.
local function redraw()
  if panel:IsVisible() then
    draw()
  end
end

local function measureAndRedraw()
  if panel:IsVisible() then
    measureAnew()
    draw(true)
  end
end

-- Call this after the button of a tracker was shown or hidden. The last one that is left goes to the right corner, and
-- an open panel gets the width it needs now.
function ns.arrangeButtons()
  ns.goldButton:ClearAllPoints()
  if ns.xpButton:IsShown() then
    ns.goldButton:SetPoint("RIGHT", ns.xpButton, "LEFT", -GAP_BETWEEN_BUTTONS, 0)
  else
    ns.goldButton:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
  end
  measureAndRedraw()
end

EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", redraw, ns)
EventRegistry:RegisterCallback("Baggregate.TextSize", measureAndRedraw, ns)
CVarCallbackRegistry:RegisterCallback("colorblindMode", measureAndRedraw, ns)

-- Runs after the game has laid out its bag windows, which it does whenever one opens, closes or moves.
-- Only the first bag opens the panel and only the last one closes it. In between it stays as the player leaves it.
-- When the player swaps a bag or switches between combined and separate bags, the game closes the bags and opens them
-- again in one frame. Nothing tells that they will come back, so the panel closes too. leftOpen says how it was.
-- When the whole interface is hidden, for example by a movie, no bag has closed. The panel comes back with it.
-- BaggregateDB.opensWithBags: false if the first bag should not open it. Anything else counts as on.
local bagsWereOpen = false
local leftOpen -- whether the panel was open when the last bag closed, nil from the next frame on
local function followBags()
  if not UIParent:IsShown() then return end
  local bagsAreOpen = false
  for _, window in ipairs(bagWindows) do
    if window:IsVisible() and window:GetID() ~= Enum.BagIndex.Keyring then
      bagsAreOpen = true
    end
  end
  if bagsAreOpen ~= bagsWereOpen then
    bagsWereOpen = bagsAreOpen
    panel.isBehindBags = bagsAreOpen -- until the next frame, because the game may raise the bags after this
    if not bagsAreOpen then
      leftOpen = panel:IsShown()
      panel:Hide()
    elseif leftOpen or leftOpen == nil and BaggregateDB.opensWithBags ~= false then
      panel:Show()
    end
  end
  -- When the interface comes back, the bags may be laid out before the panel's OnShow. If the panel was never drawn,
  -- there is nothing to place yet, and its first drawing is a look anyway.
  if panel:IsVisible() and contentHeight then
    place(true)
    pointAt(partUnderMouse()) -- other items can glow now, although no amount has changed
  end
end

-- Follows the bags once more on the next frame, if the game has laid them out or the bank is open by then.
-- Where no side has room, panel and bags overlap, and the game raises a bag window only after the panel has opened. So
-- this look raises the panel, but only when it has just come there: bags that are clicked later, or a window that is
-- put on them, stay in front.
-- hadRoom: whether the panel stood at a side with room before.
local isLookQueued, wereBagsLaidOut = false, false
local function queueLook(hadRoom)
  if isLookQueued then return end
  isLookQueued = true
  C_Timer.After(0, function()
    isLookQueued = false
    if wereBagsLaidOut or BankFrame:IsVisible() then
      wereBagsLaidOut = false
      followBags()
      if (panel.isBehindBags or hadRoom) and panel:IsVisible() and standing.hasRoom == false then
        panel:Raise()
      end
      panel.isBehindBags = false
    end
    leftOpen = nil -- last, because the look itself may find the bags closed
  end)
end

-- The saved choice and its menu

local function isSwitchedOn(quality)
  return not BaggregateDB.hiddenQualities[quality]
end

-- Returns nothing: a returned value would tell the menu what to do, and it should stay open.
local function switchQuality(quality)
  BaggregateDB.hiddenQualities[quality] = isSwitchedOn(quality) or nil
  redraw()
end

-- The menu does not follow the Text Size by itself. Returns nothing, so that the menu measures the entry.
local function fitEntry(entry)
  local text = entry.fontString
  text:SetFontObject("BaggregateFontHighlight")
  text:SetHeight(math.max(MIN_ENTRY_HEIGHT, ns.scale(BUTTON_TEXT) + BUTTON_PADDING))
  text:SetTextToFit(text:GetText())
end

local function fillMenu(_, menu)
  for _, quality in ipairs(QUALITIES) do
    menu:CreateCheckbox(nameOf(quality), isSwitchedOn, switchQuality, quality):AddInitializer(fitEntry)
  end
  menu:CreateDivider()
  menu:CreateButton(OPTIONS, ns.openOptions):AddInitializer(fitEntry) -- from Options.lua. A click closes the menu.
end

-- What the command does, and a click at the minimap while both trackers are switched off.
function ns.togglePanel()
  panel:SetShown(not panel:IsShown())
end

-- Writes at most one line, about the paused sessions whose window is closed at this moment. At the highest level an XP
-- session has stopped by itself. A tracker that is switched off is left out.
local function tellPaused()
  local gold, xp = ns.getGoldStatus(), ns.getXPStatus()
  local isGoldHidden = gold.isPaused and not gold.isOpen and not gold.isOff
  local isXPHidden = xp.isPaused and not xp.isOpen and not xp.isHighest and not xp.isOff
  local line
  if isGoldHidden and isXPHidden then
    line = PAUSED.both:format(BONUS_ROLL_REWARD_MONEY, XP)
  elseif isGoldHidden then
    line = PAUSED.gold:format(BONUS_ROLL_REWARD_MONEY)
  elseif isXPHidden then
    line = PAUSED.xp:format(XP)
  end
  if line then
    ChatFrameUtil.DisplaySystemMessageInPrimary(line)
  end
end

-- The entry in the game's addon list at the minimap. A right-click always opens the options page, any other click opens
-- or closes the first of our windows that is not switched off. The game calls the three functions that the TOC names.
-- Its line of the list serves other menus too, so it gets no field and no script of ours, which rules out
-- ns.addTooltip.
do -- because Lua allows a file 200 locals at a time, and this one is close to that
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
    return "bag panel", ns.togglePanel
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
    local isOnLeft = edgeOf(line, "GetRight") < UIParent:GetWidth() / 2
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

-- The saved choice does not exist before ADDON_LOADED, and Filter asks for it as soon as it has its menu.
-- The bags open the panel, which needs the saved choice too, so they are followed only from then on.
local function onAddonLoaded(loadedAddonName)
  if loadedAddonName ~= addonName then return end
  -- The session of this character. First, so that a damaged BaggregateDB cannot keep it from being there.
  if type(BaggregateCharacterDB) ~= "table" then
    BaggregateCharacterDB = {}
  end
  if BaggregateDB == nil then
    BaggregateDB = {}
  end
  -- [quality] = true for each quality that is switched off. Empty means all are on.
  if BaggregateDB.hiddenQualities == nil then
    BaggregateDB.hiddenQualities = {}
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
  filter:SetupMenu(fillMenu)
  hooksecurefunc("UpdateContainerFrameAnchors", function()
    local hadRoom = standing.hasRoom
    followBags()
    wereBagsLaidOut = true
    queueLook(hadRoom) -- another addon may move the bags after this
  end)
  -- The game may close the bags while the interface is hidden, and then lays out nothing when it comes back.
  EventRegistry:RegisterCallback("UI.TopLevelParentShown", function()
    wereBagsLaidOut = true
    queueLook()
  end, ns)
  -- Open bags are not laid out again when the bank opens, which may take the room beside them.
  -- The bank window opens at this event and has its final width only at the end of it, so look a frame later.
  -- The event also comes at a vendor or a mailbox.
  panel:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
  panel:SetScript("OnEvent", function() queueLook(standing.hasRoom) end)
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
  elseif not name then
    ns.togglePanel()
  elseif status.isOff then
    ChatFrameUtil.DisplaySystemMessageInPrimary(
      ("Baggregate: The %s tracker is switched off. Switch it on again with /baggregate options."):format(name))
  else
    toggle()
  end
end

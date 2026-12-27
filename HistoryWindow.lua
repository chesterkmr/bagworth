-- The window that both histories share: the best session on top, and below it every saved session of all characters,
-- with pointing at a row and deleting. Also the signs of the game beside a name, for a dungeon, a raid or a
-- battleground, and the time in each zone in the tooltip. What is different in a history stands in its own file,
-- History.lua or XPHistory.lua, which hands it to ns.createHistory. Earnings.lua says what an entry holds and which one
-- is the best, and the parts that look as in the other windows come from UI.lua.

local _, ns = ...
local sizes = ns.sizes

-- Sizes in UI units. Only what the other windows do not have; the rest is in ns.sizes.
local MIN_ROW_WIDTH = 256 -- of what stands in a row, without its overhang
local GAP_ABOVE_NUMBER, GAP_ABOVE_LIST = 8, 8
local ZONE_TEXT, LINE_PADDING = 12, 4 -- of the two lines below the number
local THIN_LINE_HEIGHT = 8

local VISIBLE_ROWS = 5
local ROW_MARGIN, GAP_ABOVE_FACTS, GAP_ABOVE_BAR = 5, 2, 6
local GAP_BETWEEN_FACTS, ROOM_AFTER_FACTS = 8, 24
local SIGN_SIZE, GAP_AFTER_SIGN = 12, 3
local SIGN_LOWER = 1.5 -- than the middle of its line, so that a "g" or the sign of a dungeon above it does not touch it
local ZONE_SIGN_SIZE, GAP_BESIDE_ZONE_SIGN = 18, 3 -- both grow with the Text Size
local TOOLTIP_SIGN_SIZE = 16
local BAR_HEIGHT, BAR_ART_OVERHANG, MIN_SHARE = 8, 2, 0.03
local LOWER_WITHOUT_BAR = (GAP_ABOVE_BAR + BAR_HEIGHT) / 2 -- puts the lines of a row without a bar in its middle
local DELETE_SIZE, DELETE_CLICK_OVERHANG, DELETE_ALPHA = 12, 6, 0.5
local DELETE_LOWER = 0.5 -- than the middle of the facts, away from the amount above it
local SENTENCE_WIDTH = 200
local LEFT_OUT_WIDTH, GAP_BELOW_LEFT_OUT = 200, 12 -- the width grows with the Text Size

local GAP_BEFORE_SCROLL_BAR, SCROLL_BAR_WIDTH = 4, 8
local ROOM_AFTER_ROW = sizes.ROW_OVERHANG + GAP_BEFORE_SCROLL_BAR + SCROLL_BAR_WIDTH
local INTO_MARGIN = 2 -- how far scroll bar and lines reach beyond the content that ns.fitWindow knows
local LIST_TO_MIDDLE = ROOM_AFTER_ROW / 2 -- from the middle of the list to that of the window
local ROOM_BESIDE_TITLE = 6 -- how much less room the frame leaves for the title than for what stands in a row

local OTHER_COLOR = { r = 0.7, g = 0.7, b = 0.7 } -- of the bars that are not the best
local DELETE_ART = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

local SECONDS_PER_MINUTE = 60

-- The sign and the word of the game for each kind of a zone, as Zones.lua tells it. An open zone has none. A kind that
-- is not here counts as open.
local KINDS = {
  party = { atlas = "questlog-questtypeicon-dungeon", word = MAP_LEGEND_DUNGEON },
  raid = { atlas = "questlog-questtypeicon-raid", word = MAP_LEGEND_RAID },
  pvp = { atlas = "questlog-questtypeicon-pvp", word = BATTLEGROUND },
}

local function zoneOf(entry)
  return entry.zone or UNKNOWN
end

local function dayOf(entry)
  local start = date("*t", entry.startedAt)
  return FormatShortDate(start.day, start.month, start.year % 100) -- the client writes the year as it gets it
end

local function lengthOf(entry)
  return ns.formatClock(entry.seconds)
end

local function widthOf(fontString, text)
  return ns.measureWidest(fontString, { text })
end

local function showTooltip(owner, write, ...)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  write(...)
  GameTooltip:Show()
end

-- The name of a zone with its signs, for a row and for the top

-- Returns the text of the name and the atlas of each sign, nil for none: the one in front of a dungeon, a raid or a
-- battleground, and the one behind an open zone, of the longest of them in the entry. Never both.
local function describeZone(entry)
  local name = zoneOf(entry)
  for place, zone in ipairs(entry.zones or {}) do -- the longest first
    local kind = KINDS[zone.kind]
    if kind and place == 1 then return name, kind.atlas end
    if kind then return name .. " +", nil, kind.atlas end
  end
  return name
end

-- Returns the text for the name, with its signs in the fields front and behind. They are textures of the parent itself,
-- so that the line with the facts, which is a frame, lies above them.
local function createZone(parent)
  local zone = parent:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  zone.front, zone.behind = parent:CreateTexture(nil, "ARTWORK"), parent:CreateTexture(nil, "ARTWORK")
  return zone
end

-- Returns how much room name and signs need, with its fractions. zone: any text from createZone.
local function getZoneWidth(zone, entry)
  local name, front, behind = describeZone(entry)
  local width = zone:GetUnboundedStringWidthForText(name)
  if front or behind then
    width = width + ns.scale(ZONE_SIGN_SIZE) + ns.scale(GAP_BESIDE_ZONE_SIGN)
  end
  return width
end

-- Sets both signs every time, because a row may have shown another entry before.
-- entry: nil for an empty name. parent: as for createZone. left, middle: where the whole begins, and its middle, from
-- the upper left corner of the parent.
local function drawZone(zone, entry, parent, left, middle)
  local name, front, behind = "", nil, nil
  if entry then
    name, front, behind = describeZone(entry)
  end
  local size, gap = ns.scale(ZONE_SIGN_SIZE), ns.scale(GAP_BESIDE_ZONE_SIGN)
  local function drawSign(sign, atlas)
    sign:SetShown(atlas ~= nil)
    if atlas then
      sign:SetAtlas(atlas) -- not with the size of the art, which does not grow
      sign:SetSize(size, size)
    end
  end
  drawSign(zone.front, front)
  drawSign(zone.behind, behind)
  zone:SetText(name)
  zone.front:SetPoint("LEFT", parent, "TOPLEFT", left, -middle)
  zone:SetPoint("LEFT", parent, "TOPLEFT", front and left + size + gap or left, -middle)
  zone.behind:SetPoint("LEFT", zone, "RIGHT", gap, 0)
end

-- The zones in the tooltip

-- Not for a single open zone: the row says it all.
local function tellsZones(entry)
  return entry.zones ~= nil and (#entry.zones > 1 or KINDS[entry.zones[1].kind] ~= nil)
end

-- Writes each zone of the entry with its time, and the time of the session that belongs to none of them.
local function addZones(entry)
  local function addTime(name, seconds)
    ns.addAmount(name, ns.formatMinutes(math.floor(seconds / SECONDS_PER_MINUTE))) -- from XP.lua, which loads later
  end
  local elsewhere = entry.seconds
  for _, zone in ipairs(entry.zones) do
    local kind, name = KINDS[zone.kind], zone.name
    if kind then
      name = CreateAtlasMarkup(kind.atlas, TOOLTIP_SIGN_SIZE, TOOLTIP_SIGN_SIZE) .. " " .. name .. " "
        .. PARENS_TEMPLATE:format(kind.word)
    end
    addTime(name, zone.seconds)
    elsewhere = elsewhere - zone.seconds
  end
  if elsewhere >= SECONDS_PER_MINUTE then
    addTime("Other places", elsewhere)
  end
end

-- Creates the window of one history. Everything in it belongs to this call, so two histories cannot get at each
-- other's parts. kind says what is different in this one. An entry is a saved session, a rate what it made per hour.
--   name: the global name of the window
--   question, questionText: the name and the text of the question before deleting. The first %s is zone and day, the
--     second the rate.
--   nothingSaved: the sentence while nothing is saved
--   columns: list of { name, textOf(entry) }, what the facts have between length and character
--   marksIncomplete: whether the facts of an entry with isIncomplete end with a sign and a word
--   getEntries(): the saved list, which is there only once the addon has loaded
--   setButton(isOpen): draws the button that opens the window
--   startDrawing(entries, ruler): comes first at every drawing. Returns the title, the best entry and its rate, without
--     the last two if none is compared. ruler: a text for measuring amounts, because there may be no row yet
--   sayNothingCompared(): returns the two lines for the top while entries are saved but none is compared. Left out if
--     that cannot happen.
--   isCompared(entry): whether its row has a bar
--   getRate(entry), formatRate(rate): the second for the number on top and the question
--   createAmount(row), getAmountWidth(rate, ruler), drawAmount(row, rate, middle): the rate in a row. middle: how far
--     its middle is below the top of the row
--   needsTooltip(entry): whether the tooltip of a row has something to say that is this history's own. The zones of the
--     entry stand in it anyway. With neither, there is no tooltip.
--   writeTooltip(entry, isBelowPlaces): writes that, and is called only if needsTooltip is true. isBelowPlaces: whether
--     the zones stand above it already. Then it begins with a blank line.
-- Returns { window, update, toggle, close, showSaved }.
function ns.createHistory(kind)
  local window = ns.createWindow(kind.name, "") -- every drawing sets the title
  local content, light, number = window.content, window.light, window.number
  table.insert(UISpecialFrames, kind.name) -- Escape closes it
  local closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")

  local columns = { { name = "day", textOf = dayOf }, { name = "length", textOf = lengthOf } }
  for _, column in ipairs(kind.columns) do
    table.insert(columns, column)
  end

  -- Returns the line with the columns, the character and, for an incomplete entry, sign and word.
  local function createFacts(parent)
    local facts = CreateFrame("Frame", nil, parent)
    local function addText(name)
      facts[name] = facts:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")
    end
    for _, column in ipairs(columns) do
      addText(column.name)
    end
    addText("character")
    if kind.marksIncomplete then
      facts.sign = facts:CreateTexture(nil, "ARTWORK")
      facts.sign:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
      facts.sign:SetSize(SIGN_SIZE, SIGN_SIZE)
      addText("word")
      facts.word:SetText(INCOMPLETE)
      facts.word:SetPoint("LEFT", facts.sign, "RIGHT", GAP_AFTER_SIGN, SIGN_LOWER)
    end
    return facts
  end

  local bestZone = createZone(content)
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

  local sentence = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight")
  sentence:SetWidth(SENTENCE_WIDTH)
  sentence:SetPoint("CENTER", list, "CENTER", LIST_TO_MIDDLE, 0)
  sentence:SetText(kind.nothingSaved)

  -- In the empty place of the last row. It grows upwards.
  local leftOut = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")
  leftOut:SetPoint("BOTTOM", list, "BOTTOM", LIST_TO_MIDDLE, GAP_BELOW_LEFT_OUT)
  leftOut:SetText(ns.LEFT_OUT)

  -- In the places of zone and facts on top, while entries are saved but none is compared.
  local upperNote = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight")
  local lowerNote = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")

  -- Never shows anything. The amounts are measured with it, because at that time there may be no row yet.
  local ruler = content:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")

  -- Measuring

  local bestRate -- nil while nothing is compared

  -- Both set by measure: the widths of the columns and of what stands in a row, and the heights in it.
  local widths, heights

  local function getFactsWidth(entry)
    local width = widthOf(bestFacts.character, entry.character)
    for _, column in ipairs(columns) do
      width = width + widths[column.name] + widths.gap
    end
    if entry.isIncomplete then
      width = width + widths.gap + SIGN_SIZE + GAP_AFTER_SIGN + widthOf(bestFacts.word, INCOMPLETE)
    end
    return width
  end

  -- Goes over all entries and not only the visible ones, so that nothing changes its width while the player scrolls.
  -- title: of the window. upperText, lowerText: of the two notes on top.
  local function measure(entries, title, upperText, lowerText)
    widths = { gap = ns.scale(GAP_BETWEEN_FACTS) }
    for _, column in ipairs(columns) do
      widths[column.name] = 0
      for _, entry in ipairs(entries) do
        widths[column.name] = math.max(widths[column.name], widthOf(bestFacts[column.name], column.textOf(entry)))
      end
    end

    widths.row = math.max(
      MIN_ROW_WIDTH,
      widthOf(window.title, title) + ROOM_BESIDE_TITLE,
      bestRate and ns.measureSums(number, ns.scale(sizes.NUMBER_TEXT), { kind.formatRate(bestRate) }) or 0,
      widthOf(upperNote, upperText),
      widthOf(lowerNote, lowerText)
    )
    for _, entry in ipairs(entries) do
      local zoneWidth = math.ceil(getZoneWidth(bestZone, entry))
      widths.row = math.max(
        widths.row,
        zoneWidth + sizes.GAP_BEFORE_GOLD + kind.getAmountWidth(kind.getRate(entry), ruler),
        getFactsWidth(entry) + ROOM_AFTER_FACTS
      )
    end

    heights = { zone = ns.scale(sizes.ROW_TEXT), facts = ns.getNoteHeight() }
    -- Rounded up, because the list rounds its own height. With a fraction, five entries could get a scroll bar.
    heights.row = math.ceil(ROW_MARGIN + heights.zone + GAP_ABOVE_FACTS + heights.facts + GAP_ABOVE_BAR + BAR_HEIGHT
      + ROW_MARGIN)
  end

  -- Pointing at a row

  local pointed -- the row that shows its strip and its X, nil for none

  -- The only place that shows and hides strip and X, so that never more than one row has them.
  -- row: nil for none.
  local function pointAt(row)
    if pointed then
      pointed.strip:Hide()
      ns.hideTooltip(pointed)
      ns.hideTooltip(pointed.delete)
      pointed.delete:Hide()
    end
    pointed = row
    if row then
      row.strip:Show()
      row.delete:SetAlpha(DELETE_ALPHA)
      row.delete:Show()
    end
  end

  -- For the OnLeave of a row and of its X. The row loses the mouse to its own X, so this goes by the place of the
  -- mouse. It asks for the list too, because a row that is cut off reaches beyond it.
  local function leave(row)
    if row == pointed and not (row:IsMouseOver() and list:IsMouseOver()) then
      pointAt(nil)
    end
  end

  local function writeTooltip(entry)
    local isBelowPlaces = tellsZones(entry)
    if isBelowPlaces then
      addZones(entry)
    end
    if kind.needsTooltip(entry) then
      kind.writeTooltip(entry, isBelowPlaces)
    end
  end

  -- entry: goes with the question, because its row may show another one before the player answers.
  local function askToDelete(entry)
    StaticPopup_Show(kind.question, zoneOf(entry) .. ", " .. dayOf(entry), kind.formatRate(kind.getRate(entry)), entry)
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
      showTooltip(button, GameTooltip_SetTitle, GameTooltip, DELETE, NORMAL_FONT_COLOR)
    end)
    button:SetScript("OnLeave", function()
      button:SetAlpha(DELETE_ALPHA)
      ns.hideTooltip(button)
      leave(row)
    end)
    button:SetScript("OnClick", function()
      askToDelete(row.entry)
    end)
    return button
  end

  -- Drawing

  local function setFacts(facts, entry)
    local left = 0
    for _, column in ipairs(columns) do
      facts[column.name]:SetText(column.textOf(entry))
      facts[column.name]:SetPoint("LEFT", facts, "LEFT", left, 0)
      left = left + widths[column.name] + widths.gap
    end
    facts.character:SetText(entry.character)
    facts.character:SetPoint("LEFT", facts, "LEFT", left, 0)
    if kind.marksIncomplete then
      facts.sign:SetPoint("LEFT", facts.character, "RIGHT", widths.gap, -SIGN_LOWER)
      facts.sign:SetShown(entry.isIncomplete)
      facts.word:SetShown(entry.isIncomplete)
    end
    facts:SetSize(getFactsWidth(entry), heights.facts)
  end

  local function createRowParts(row)
    row.zone = createZone(row)
    kind.createAmount(row)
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

    row.flash = ns.createFade(ns.createStripFrame(row), sizes.STRIP_ALPHA) -- for a new entry
    row.strip = ns.createStripFrame(row)
    row.strip:SetAlpha(sizes.STRIP_ALPHA)
    row.strip:Hide()
    row.delete = createDeleteButton(row)

    row:EnableMouseMotion(true) -- no clicks, so that the window can be dragged by its rows
    row:SetScript("OnEnter", function()
      pointAt(row)
      if tellsZones(row.entry) or kind.needsTooltip(row.entry) then
        showTooltip(row, writeTooltip, row.entry)
      end
    end)
    row:SetScript("OnLeave", function()
      ns.hideTooltip(row)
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
    local rate, isCompared = kind.getRate(entry), kind.isCompared(entry)

    local top = isCompared and ROW_MARGIN or ROW_MARGIN + LOWER_WITHOUT_BAR
    local middle = top + heights.zone / 2
    drawZone(row.zone, entry, row, sizes.ROW_OVERHANG, middle)
    kind.drawAmount(row, rate, middle)

    setFacts(row.facts, entry)
    local factsTop = top + heights.zone + GAP_ABOVE_FACTS
    row.facts:SetPoint("TOPLEFT", row, "TOPLEFT", sizes.ROW_OVERHANG, -factsTop)
    row.delete:SetPoint("RIGHT", row, "TOPRIGHT", -sizes.ROW_OVERHANG, -factsTop - heights.facts / 2 - DELETE_LOWER)

    row.bar:SetShown(isCompared)
    if isCompared then
      local color = rate == bestRate and NORMAL_FONT_COLOR or OTHER_COLOR
      row.bar:SetStatusBarColor(color.r, color.g, color.b)
      row.bar:SetValue(math.max(rate / bestRate, MIN_SHARE)) -- never glides, or it would while the player scrolls
    end
    row.flash:Stop()
  end

  local view = CreateScrollBoxListLinearView()
  view:SetElementInitializer("Frame", drawRow)
  ScrollUtil.InitScrollBoxListWithScrollBar(list, scrollBar, view)

  -- Stacks everything from the title bar down and gives the window its size. The number has its text by then.
  -- Returns where the middle of the zone on top belongs, from the left and from the top of the content. Where the zone
  -- begins depends on the best entry.
  local function layOut()
    local width = widths.row + ROOM_AFTER_ROW
    local numberHeight = ns.getNumberHeight()
    local zoneHeight = ns.scale(ZONE_TEXT) + LINE_PADDING
    local factsHeight = heights.facts + LINE_PADDING

    local top = GAP_ABOVE_NUMBER
    light:SetSize(width, numberHeight + zoneHeight + factsHeight + 2 * sizes.LIGHT_OVERHANG)
    light:SetPoint("TOPLEFT", content, "TOPLEFT", 0, sizes.LIGHT_OVERHANG - top)
    ns.hangSum(number, ns.scale(sizes.NUMBER_TEXT), "CENTER", content, "TOPLEFT", width / 2, -top - numberHeight / 2)
    top = top + numberHeight
    local zoneMiddle = top + zoneHeight / 2
    upperNote:SetPoint("CENTER", content, "TOPLEFT", width / 2, -zoneMiddle)
    top = top + zoneHeight
    bestFacts:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - factsHeight / 2)
    lowerNote:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - factsHeight / 2)
    top = top + factsHeight + GAP_ABOVE_LIST

    upperLine:SetSize(width, THIN_LINE_HEIGHT)
    upperLine:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
    top = top + THIN_LINE_HEIGHT
    view:SetElementExtent(heights.row)
    view:SetPanExtent(heights.row) -- the view would keep the step of the first Text Size it has seen
    list:SetSize(widths.row + 2 * sizes.ROW_OVERHANG, VISIBLE_ROWS * heights.row)
    list:SetPoint("TOPLEFT", content, "TOPLEFT", -sizes.ROW_OVERHANG, -top)
    leftOut:SetWidth(math.min(ns.scale(LEFT_OUT_WIDTH), widths.row))
    top = top + VISIBLE_ROWS * heights.row
    lowerLine:SetSize(width, THIN_LINE_HEIGHT)
    lowerLine:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
    top = top + THIN_LINE_HEIGHT

    ns.fitWindow(window, { content = width - INTO_MARGIN }, top)
    return width / 2, zoneMiddle
  end

  local function holdCorner()
    ns.moveTo(window, window:GetLeft(), window:GetTop())
  end

  -- Opening, closing, new and deleted entries, and changed settings

  -- Measures and draws everything anew, with the list at its top. Does nothing while the window is closed.
  -- keepsPlace: leaves the list where it is. Only while the row height is the same as at the last drawing.
  local function update(keepsPlace)
    if not window:IsVisible() then return end
    if not keepsPlace then
      -- Emptied before the row height changes: the list would still go by its old distance from the top, which can lie
      -- beyond the last of the new rows and then raises an error.
      list:RemoveDataProvider()
    end

    local entries = kind.getEntries()
    local title, best
    title, best, bestRate = kind.startDrawing(entries, ruler)
    local upperText, lowerText = "", ""
    if not best and #entries > 0 then
      upperText, lowerText = kind.sayNothingCompared()
    end
    ns.fitTexts(window)
    measure(entries, title, upperText, lowerText)
    number:SetText(best and kind.formatRate(bestRate) or ns.NO_VALUE)
    local zoneCenter, zoneMiddle = layOut()
    -- What the client does with new anchors while it moves the window is not known. The end of a drag sets them.
    if not window.isBeingDragged then
      holdCorner()
    end

    window:SetTitle(title)
    light:SetShown(best ~= nil)
    drawZone(bestZone, best, content, zoneCenter - (best and getZoneWidth(bestZone, best) or 0) / 2, zoneMiddle)
    bestFacts:SetShown(best ~= nil)
    if best then
      setFacts(bestFacts, best)
    end
    upperNote:SetText(upperText)
    lowerNote:SetText(lowerText)
    sentence:SetShown(#entries == 0)
    -- Only where it covers nothing: below the last entry or, without one, below the other sentence.
    local room = #entries > 0 and (VISIBLE_ROWS - #entries) * heights.row
      or (VISIBLE_ROWS * heights.row - sentence:GetStringHeight()) / 2
    leftOut:SetShown(leftOut:GetStringHeight() + GAP_BELOW_LEFT_OUT <= room)
    list:SetDataProvider(CreateDataProvider(entries), keepsPlace)
  end

  -- For an entry that has just been added. Does nothing while the window is closed.
  local function showSaved(entry)
    if not window:IsVisible() then return end
    update()
    list:ScrollToElementData(entry)
    list:FindFrame(entry).flash:Restart()
  end

  -- The game's own box for questions. The entry comes back from StaticPopup_Show. Returns nothing: a returned value
  -- would keep the box open.
  StaticPopupDialogs[kind.question] = {
    text = kind.questionText,
    button1 = DELETE,
    button2 = CANCEL,
    OnAccept = function(_, entry)
      ns.removeEntry(kind.getEntries(), entry)
      update(ScrollBoxConstants.RetainScrollPosition)
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
  }

  window:SetScript("OnShow", function()
    kind.setButton(true)
    update()
  end)
  -- Also runs when the player hides the whole interface. As soon as that comes back, the game closes everything in
  -- UISpecialFrames, so the window stays closed.
  window:SetScript("OnHide", function()
    kind.setButton(false)
    pointAt(nil)
    StaticPopup_Hide(kind.question)
  end)
  ns.makeMovable(window, holdCorner)

  local function closeWithSound()
    window:Hide()
    PlaySound(SOUNDKIT.IG_MAINMENU_QUIT)
  end

  -- Instead of the template's own handler, which calls HideUIPanel. An addon may not do that in combat.
  closeButton:SetScript("OnClick", closeWithSound)

  -- For when the tracker is switched off. Without a sound.
  local function close()
    window:Hide()
  end

  -- tracker: the window to open beside, until the player has dragged this one. The field is for ns.resetPlaces.
  local function toggle(tracker)
    if window:IsShown() then
      closeWithSound()
      return
    end
    window.tracker = tracker
    window:Show()
    ns.placeWindow(window, tracker)
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
  end

  -- The owner is the window: an owner has one callback per event, and the other windows have their own. The owner comes
  -- as the first argument, which update must not take for keepsPlace.
  EventRegistry:RegisterCallback("Baggregate.TextSize", function() update() end, window)

  return { window = window, update = update, toggle = toggle, close = close, showSaved = showSaved }
end

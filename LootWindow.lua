-- The window with the list of loot: every coin and item of the running session or of a saved one, the newest first,
-- each with its time, its count and what it is worth. While the second value is on, that stands beside it. If lines
-- are missing in the list, the window says so.
-- Only reads sessions and entries and never writes one. The sums on top are those of the session and never come from
-- the lines. Earnings.lua says what a line holds and reads it, Tracker.lua has the running session and calls this file
-- last, so that an error in here costs no amount. The parts that look as in the other windows come from UI.lua, and
-- those of a saved session from HistoryWindow.lua.

local _, ns = ...
local sizes = ns.sizes

-- Sizes in UI units. Only what the other windows do not have; the rest is in ns.sizes.
local VISIBLE_ROWS = 10
local ICON_SIZE, GAP_BEFORE_ICON, GAP_BEFORE_NAME = 20, 10, 6
local NAME_WIDTH = 150 -- at most, with the count. Grows half as fast as the text.
local GAP_BEFORE_COUNT = 4 -- grows with the Text Size
local GAP_BEFORE_VENDOR, GAP_BEFORE_SECOND = 12, 16
local GAP_BELOW_SECOND_LINE, HEADS_PADDING, GAP_ABOVE_NOTE = 4, 8, 2
local SENTENCE_WIDTH = 240 -- at most. Grows with the Text Size.

local COIN_ICON = "Interface\\Icons\\inv_misc_coin_01"
local COINS, COINS_SHARE = "Coins", "Coins, your share"
local NO_PRICE = "No price" -- by TSM and at a vendor
local NO_SECOND_PRICE = "No TSM price: counted at its vendor price."
local RUNNING, STARTED = "Running", "Started %s, %s" -- day and time

-- In the middle of a list without lines
local NOTHING_YET = "Nothing looted yet."
local NO_SESSION = "No session. Start in the gold tracker begins one."
local SAVED_WITHOUT = "No list for this session. It was saved before Baggregate kept one."
local DROPPED = "No list any more. Only the last 20 sessions keep theirs. The sum stays."
-- Below the list, the second also in its middle
local CUT = "Only the last 1,000 are listed. The sum counts all."
local UNLISTED = "Loot before the update is not listed. The sum counts it."

local MORNING, HALF_DAY = 1e9, 12 * 3600 -- any time, and as many seconds later it has the other one of AM and PM
local USUAL_SUM = 888888 -- in copper. There is always room for 88 of each coin.

local window = ns.createListWindow("BaggregateLoot")
local content, list, number, light = window.content, window.list, window.number, window.light
window:SetTitle(ns.LOOT_TITLE)
local secondLine = ns.createSecondLine(window)
window.secondLine = secondLine

local zone = ns.createZone(content) -- the place of a saved session, or whether the present one is running
local facts = ns.newFacts({}, true)
local savedFacts = facts.create(content)
local started = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall") -- in place of the facts

local vendorHead = content:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
local secondHead = content:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
secondHead:SetText(ns.TSM)
local sentence = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight")
sentence:SetPoint("CENTER", list, "CENTER", sizes.LIST_TO_MIDDLE, 0)
local note = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")

-- Never shows anything. The values are measured with it, because at that time there may be no row yet.
local ruler = content:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")

local shown -- the entry of the history whose loot the window shows, nil for the running session
-- What the last drawing went by: that entry or the session, nil without one, whether there is a second value, and
-- whether the list has no line.
local amounts, hasSecond, isEmpty

-- The clock of the player's computer, with 24 hours or with AM and PM as the player has set that of the game.
local function formatTime(seconds)
  local is24 = GetCVarBool("timeMgrUseMilitaryTime")
  local text = TimeUtil.BetterDate(is24 and TIMESTAMP_FORMAT_HHMMSS_24HR or TIMESTAMP_FORMAT_HHMMSS_AMPM, seconds)
  return (text:gsub("%s+$", "")) -- both formats end with a blank
end

-- What is in the list

-- Returns the number with as many digits, all of them 8. 0 stays 0, because then the coin is missing.
local function toEights(count)
  return count > 0 and tonumber(((count .. ""):gsub("%d", "8"))) or 0
end

-- Keeps of a value what its width depends on. All digits are equally wide in the font of a sum, so of all values with
-- as many digits of silver and copper only the one with the most gold counts.
-- widest: [silver and copper, all digits 8] = that gold
local function addValue(widest, copper)
  local gold = math.floor(copper / COPPER_PER_GOLD)
  if gold < 100 then return end -- there is room for it anyway, see USUAL_SUM
  local silver = math.floor(copper / COPPER_PER_SILVER) % 100
  local rest = toEights(silver) * COPPER_PER_SILVER + toEights(copper % COPPER_PER_SILVER)
  widest[rest] = math.max(widest[rest] or 0, gold)
end

-- Returns the elements of the list, the newest first: { line = text } and, only if the lines are of several days,
-- { day = text } above those of each day. Then for the two columns what addValue has kept.
-- Tables and not the texts alone, because the game keeps a row in its place only for those.
local function readLines()
  local elements, vendor, second, day, hasDays = {}, {}, {}, nil, false
  local lines = amounts and amounts.lines
  for place = type(lines) == "table" and #lines or 0, 1, -1 do -- those of an entry may be damaged
    local line = ns.readLine(lines[place])
    if line then
      local ownDay = ns.formatDay(line.time)
      if day and ownDay ~= day then
        if not hasDays then
          table.insert(elements, 1, { day = day })
          hasDays = true
        end
        table.insert(elements, { day = ownDay })
      end
      day = ownDay
      table.insert(elements, { line = lines[place] })
      addValue(vendor, line.copper or 0)
      addValue(second, line.second or line.copper or 0)
    end
  end
  return elements, vendor, second
end

-- Measuring

-- Of the columns, set by measure. They only get wider until the window opens again or a setting changes.
local widths = {}
local rowWidth -- of what stands in a row
local zoneMiddle -- how far the middle of its line is below the upper edge of the content

-- Not by the times of the lines, because there can be 1,000: with the widest digit in every place.
local function measureTime()
  local widest, width = "", 0
  for digit = 0, 9 do
    local ownWidth = note:GetUnboundedStringWidthForText(digit .. "")
    if ownWidth > width then
      widest, width = digit .. "", ownWidth
    end
  end
  local morning, evening = formatTime(MORNING):gsub("%d", widest), formatTime(MORNING + HALF_DAY):gsub("%d", widest)
  return ns.measureWidest(note, { morning, evening })
end

-- head: the text above the column. words: all that can stand in place of a value. widest: from readLines
local function measureColumn(head, words, widest)
  local sums = { GetMoneyString(USUAL_SUM) }
  for rest, gold in pairs(widest) do
    table.insert(sums, GetMoneyString(toEights(gold) * COPPER_PER_GOLD + rest, true))
  end
  return math.max(ns.measureSums(ruler, ns.scale(sizes.ROW_TEXT), sums), ns.measureWidest(note, words),
    ns.measureWidest(head, { head:GetText() }))
end

-- vendor, second: from readLines
local function measure(vendor, second)
  widths.time = measureTime()
  widths.name = math.ceil(ns.scale(NAME_WIDTH, 0.5))
  widths.vendor = math.max(widths.vendor or 0,
    measureColumn(vendorHead, { ITEM_UNSELLABLE, SEARCH_LOADING_TEXT }, vendor))
  local columns = widths.time + GAP_BEFORE_ICON + ICON_SIZE + GAP_BEFORE_NAME + widths.name + GAP_BEFORE_VENDOR
    + widths.vendor
  if hasSecond then
    widths.second = math.max(widths.second or 0, measureColumn(secondHead, { NO_PRICE, SEARCH_LOADING_TEXT }, second))
    columns = columns + GAP_BEFORE_SECOND + widths.second
  end

  -- The notes count also while they are not there, so that none of them changes the size.
  rowWidth = math.max(sizes.MIN_LIST_WIDTH, columns,
    ns.measureWidest(window.title, { ns.LOOT_TITLE }) + sizes.ROOM_BESIDE_TITLE,
    ns.measureWidest(note, { CUT, UNLISTED, ns.SECOND_MISSED }))
  if shown then
    facts.measure({ shown })
    rowWidth = math.max(rowWidth, math.ceil(ns.getZoneWidth(zone, shown)), math.ceil(facts.getWidth(shown)))
  end
end

-- How far the values in the first column end before those in the last one
local function getVendorEnd()
  return hasSecond and GAP_BEFORE_SECOND + widths.second or 0
end

-- Stacks everything from the title bar down and gives the window its size.
local function layOut()
  local width = rowWidth + sizes.ROOM_AFTER_ROW
  local noteHeight, secondHeight = ns.getNoteHeight(), ns.getSecondLineHeight(window)
  local zoneHeight, factsHeight = ns.scale(sizes.ZONE_TEXT) + sizes.LINE_PADDING, noteHeight + sizes.LINE_PADDING

  local top = sizes.GAP_ABOVE_NUMBER
  light:SetPoint("TOPLEFT", content, "TOPLEFT", 0, sizes.LIGHT_OVERHANG - top)
  top = top + ns.getNumberHeight()
  if hasSecond then
    secondLine:SetHeight(secondHeight)
    secondLine:SetPoint("TOP", content, "TOPLEFT", width / 2, -top)
    top = top + secondHeight + GAP_BELOW_SECOND_LINE
  end
  zoneMiddle = top + zoneHeight / 2
  top = top + zoneHeight
  savedFacts:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - factsHeight / 2)
  started:SetPoint("CENTER", content, "TOPLEFT", width / 2, -top - factsHeight / 2)
  top = top + factsHeight
  light:SetSize(width, top - sizes.GAP_ABOVE_NUMBER + 2 * sizes.LIGHT_OVERHANG)

  top = top + sizes.GAP_ABOVE_LIST
  local headsHeight = noteHeight + HEADS_PADDING
  vendorHead:SetPoint("RIGHT", content, "TOPLEFT", rowWidth - getVendorEnd(), -top - headsHeight / 2)
  secondHead:SetPoint("RIGHT", content, "TOPLEFT", rowWidth, -top - headsHeight / 2)
  -- Rounded up, because the list rounds its own height. With a fraction, ten lines could get a scroll bar.
  local rowHeight = math.ceil(ns.getRowHeight(sizes.MIN_PLAIN_ROW_HEIGHT))
  top = ns.layOutList(window, rowWidth, rowHeight, VISIBLE_ROWS, top + headsHeight) + GAP_ABOVE_NOTE
  sentence:SetWidth(math.min(rowWidth, ns.scale(SENTENCE_WIDTH)))
  note:SetPoint("TOP", content, "TOPLEFT", width / 2, -top)
  ns.fitListWindow(window, rowWidth, top + noteHeight)
end

-- Pointing at a line

local pointed -- the row that shows its strip, nil for none

-- The color of the quality is hard to read on the strip.
local function colorName(row)
  local color = row == pointed and HIGHLIGHT_FONT_COLOR or row.color
  row.name:SetTextColor(color.r, color.g, color.b)
end

-- The only place that shows and hides a strip, so that never more than one row has it.
-- row: nil for none
local function pointAt(row)
  local before = pointed
  pointed = row
  if before then
    before.strip:Hide()
    colorName(before)
    ns.hideTooltip(before)
  end
  if row then
    row.strip:Show()
    colorName(row)
  end
end

local function writeTooltip(line)
  GameTooltip:SetHyperlink(line.item)
  if hasSecond and not line.second and not line.isWaiting then
    ns.addNotes({ NO_SECOND_PRICE })
  end
end

-- Drawing

local eventFrame = CreateFrame("Frame") -- listens from a line that lacks the name of its item on, until all have theirs

-- Returns the name of the item, its quality and its picture, nil for what the game does not know yet, and the number
-- of the item. Asking makes the game load it.
local function readItem(item)
  local itemID, _, _, _, icon = C_Item.GetItemInfoInstant(item)
  local name, _, quality = C_Item.GetItemInfo(item)
  if not name then
    eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    name, _, quality = C_Item.GetItemInfo(item) -- once more, because it may have arrived inside the first call
  end
  return name, quality, icon, itemID
end

local function createRowParts(row)
  local parts = CreateFrame("Frame", nil, row) -- all but the day, so that a row with a day can hide them as one
  parts:SetAllPoints(row)
  row.parts = parts
  row.time = parts:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")
  row.time:SetPoint("LEFT", row, "LEFT", sizes.ROW_OVERHANG, 0)
  row.icon = parts:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ICON_SIZE, ICON_SIZE)
  row.border = parts:CreateTexture(nil, "OVERLAY")
  row.border:SetTexture("Interface\\Common\\WhiteIconFrame")
  row.border:SetAllPoints(row.icon)
  row.name = parts:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", GAP_BEFORE_NAME, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false) -- the client ends a name that is too long with "..."
  row.count = parts:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight")
  row.vendor = parts:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")
  row.second = parts:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")
  row.day = row:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
  row.day:SetPoint("LEFT", row, "LEFT", sizes.ROW_OVERHANG, 0)
  row.strip = ns.createStripFrame(row)
  row.strip:SetAlpha(sizes.STRIP_ALPHA)
  row.strip:Hide()

  row:EnableMouseMotion(true) -- no clicks, so that the window can be dragged by its rows
  row:SetScript("OnEnter", function()
    pointAt(row.line and row) -- not at a day
  end)
  row:SetScript("OnLeave", function()
    if row == pointed then
      pointAt(nil)
    end
  end)
  ns.addTooltip(row, "ANCHOR_RIGHT", function() writeTooltip(row.line) end, function()
    return row.line and row.line.item
  end)
end

-- Writes a value into its column, or a word in place of it.
-- copper: nil for the word. right: how far the column ends from the right end of the content
local function drawValue(row, value, copper, word, right)
  value:SetFontObject(copper and "BaggregateFontNumber" or "BaggregateFontHighlightSmall")
  value:SetText(copper and GetMoneyString(copper, true) or word)
  value:SetAlpha(not copper and word == SEARCH_LOADING_TEXT and sizes.LOADING_ALPHA or 1)
  ns.hangSum(value, ns.scale(sizes.ROW_TEXT), "RIGHT", row, "RIGHT", -sizes.ROW_OVERHANG - right, 0)
end

local function drawValues(row, line)
  local vendorWord, secondWord = ITEM_UNSELLABLE, NO_PRICE
  if not line.copper then -- in a saved session nothing loads any more
    vendorWord = line.isWaiting and not shown and SEARCH_LOADING_TEXT or ns.NO_VALUE
    secondWord = vendorWord
  end
  local vendor, second = line.copper, line.second or line.copper
  drawValue(row, row.vendor, vendor ~= 0 and vendor, vendorWord, getVendorEnd())
  row.second:SetShown(hasSecond)
  if hasSecond then
    drawValue(row, row.second, second ~= 0 and second, secondWord, 0)
  end
end

-- The list calls this each time it gives a row to an element. The row may have shown another one before, so this sets
-- everything.
local function drawRow(row, element)
  if not row.parts then
    createRowParts(row)
  end
  if row == pointed and row.element ~= element then
    pointAt(nil)
  end
  row.element, row.line, row.missingID = element, element.line and ns.readLine(element.line), nil
  row.day:SetText(element.day or "")
  row.parts:SetShown(element.line ~= nil)
  local line = row.line
  if not line then return end

  row.time:SetText(formatTime(line.time))
  row.icon:SetPoint("LEFT", row, "LEFT", sizes.ROW_OVERHANG + widths.time + GAP_BEFORE_ICON, 0)
  local name, icon, borderColor = line.isShare and COINS_SHARE or COINS, COIN_ICON, NORMAL_FONT_COLOR
  local isKnown = true
  row.color = NORMAL_FONT_COLOR
  if line.item then
    local quality, itemID
    name, quality, icon, itemID = readItem(line.item)
    isKnown = name ~= nil
    row.color = isKnown and ColorManager.GetColorDataForItemQuality(quality) or HIGHLIGHT_FONT_COLOR
    borderColor = isKnown and row.color or ns.GRAY
    if not isKnown then
      name, row.missingID = SEARCH_LOADING_TEXT, itemID
    end
  end
  row.icon:SetTexture(icon)
  row.border:SetVertexColor(borderColor.r, borderColor.g, borderColor.b)

  local count = line.item and line.count > 1 and "x" .. line.count or ""
  local nameRoom = widths.name
  if count ~= "" then
    nameRoom = nameRoom - ns.scale(GAP_BEFORE_COUNT) - ns.measureWidest(row.count, { count })
  end
  row.name:SetText(name)
  row.name:SetWidth(math.min(ns.measureWidest(row.name, { name }), nameRoom))
  row.name:SetAlpha(isKnown and 1 or sizes.LOADING_ALPHA)
  colorName(row)
  row.count:SetText(count)
  row.count:SetPoint("LEFT", row.name, "RIGHT", ns.scale(GAP_BEFORE_COUNT), 0)
  drawValues(row, line)
end

window.view:SetElementInitializer("Frame", drawRow)
ScrollUtil.InitScrollBoxListWithScrollBar(list, window.scrollBar, window.view)

-- Returns the sentence in the middle of the list and the note below it, empty for none. Never more than one note: the
-- first that applies, and none that the sentence has said already.
local function getTexts()
  if not amounts then return NO_SESSION, "" end
  local missed = hasSecond and amounts.secondMissed and ns.SECOND_MISSED or ""
  if not isEmpty then
    return "", amounts.isCut and CUT or amounts.isUnlisted and UNLISTED or missed
  end
  if amounts.isUnlisted then return UNLISTED, "" end
  return not shown and NOTHING_YET or shown.isDropped and DROPPED or SAVED_WITHOUT, missed
end

-- Draws everything but the list and its heads. Goes by what draw has set and measured.
local function drawAround()
  local session = not shown and amounts
  local sum = amounts and (amounts.copper or amounts.coins + amounts.items)
  local alpha = session and next(session.waiting) and sizes.LOADING_ALPHA or 1
  ns.fitNumber(window, sum and GetMoneyString(sum, true) or ns.NO_VALUE, rowWidth, sizes.CONTENT_TO_MIDDLE)
  number:SetAlpha(alpha)
  if hasSecond then
    local second = amounts and ns.getSecondSum(amounts)
    ns.fillSecondLine(secondLine, second and GetMoneyString(second, true) or ns.NO_VALUE)
    secondLine.sum:SetAlpha(alpha)
  end
  light:SetShown(amounts ~= nil)

  local place = shown or session and { zone = session.runningSince and RUNNING or QUEUED_STATUS_SUSPENDED }
  local middle = (rowWidth + sizes.ROOM_AFTER_ROW) / 2
  ns.drawZone(zone, place, content, middle - (place and ns.getZoneWidth(zone, place) or 0) / 2, zoneMiddle)
  savedFacts:SetShown(shown ~= nil)
  if shown then
    facts.draw(savedFacts, shown)
  end
  local startedAt = session and session.startedAt -- a session from v0.0.1-alpha has none
  started:SetText(startedAt and STARTED:format(ns.formatDay(startedAt), formatTime(startedAt)) or "")

  local sentenceText, noteText = getTexts()
  sentence:SetText(sentenceText)
  note:SetText(noteText)
end

-- Whether the loot that is shown has a second value to show. An entry of the history may have none.
local function findSecond()
  return ns.hasSecondValue() and (not shown or ns.getSecondSum(shown) ~= nil)
end

-- Measures and draws everything anew, with the list at its top. Does nothing while the window is closed.
local function draw()
  if not window:IsVisible() then return end
  pointAt(nil)
  -- Emptied before the row height changes, as in the histories: the old place can lie beyond the last of the new rows.
  list:RemoveDataProvider()
  amounts, hasSecond = shown or ns.getGoldSession(), findSecond()
  local elements, vendor, second = readLines()
  isEmpty = #elements == 0

  secondLine:SetShown(hasSecond)
  vendorHead:SetText(hasSecond and BATTLE_PET_SOURCE_3 or SELL_PRICE)
  vendorHead:SetShown(not isEmpty)
  secondHead:SetShown(hasSecond and not isEmpty)
  ns.fitTexts(window)
  vendorHead:SetFontHeight(ns.getNoteHeight())
  secondHead:SetFontHeight(ns.getNoteHeight())

  measure(vendor, second)
  layOut()
  -- What the client does with new anchors while it moves the window is not known. The end of a drag sets them.
  if not window.isBeingDragged then
    ns.holdOnScreen(window)
  end
  drawAround()
  eventFrame:UnregisterEvent("GET_ITEM_INFO_RECEIVED") -- the new rows ask anew
  list:SetDataProvider(CreateDataProvider(elements))
end

-- The names that come later. An item that did not arrive is not asked for again until its row is drawn anew.

local arrived -- [item number] = true for the items that have come in this frame, nil for none

-- Draws only the rows of these items.
local function drawArrived()
  local items, isMissing = arrived, false
  arrived = nil
  if not window:IsVisible() then return end
  list:ForEachFrame(function(row, element)
    if items[row.missingID] then
      drawRow(row, element)
    end
    isMissing = isMissing or row.missingID ~= nil
  end)
  if not isMissing then
    eventFrame:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
  end
end

-- Never draws at once, because an item may arrive while a row is asking for it.
eventFrame:SetScript("OnEvent", function(_, _, itemID, success)
  if not success then return end
  if not arrived then
    arrived = {}
    C_Timer.After(0, drawArrived)
  end
  arrived[itemID] = true
end)

-- Opening, closing, and what the tracker tells

window:SetScript("OnShow", function()
  widths = {}
  ns.setLootButton(shown == nil)
  draw()
end)
-- Also runs when the player hides the whole interface. As soon as that comes back, the game closes everything in
-- UISpecialFrames, so the window stays closed.
window:SetScript("OnHide", function()
  ns.setLootButton(false)
  pointAt(nil)
  eventFrame:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
end)
ns.makeMovable(window, ns.holdOnScreen)

-- Shows this loot, or closes the window if it does so already.
-- opener: the window to open beside, until the player has dragged this one. entry: nil for the running session
function ns.toggleLoot(opener, entry)
  if window:IsShown() and shown == entry then
    ns.closeWithSound(window)
    return
  end
  shown, window.opener = entry, opener -- the field is for ns.resetPlaces
  if window:IsShown() then
    ns.setLootButton(entry == nil)
    draw()
    window:Raise()
  else
    window:Show()
    ns.placeWindow(window, opener)
  end
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end

-- Whether the window shows the loot of this entry
function ns.isLootOpen(entry)
  return window:IsShown() and shown == entry
end

-- Closes the window without a sound. entry: only if it shows this one. Left out for any
function ns.closeLoot(entry)
  if not entry or shown == entry then
    window:Hide()
  end
end

-- After loot and prices in the running session. Draws all of it anew.
function ns.followLoot()
  if not shown then
    draw()
  end
end

-- After Start, Pause and Resume and whenever the second value may have come or gone. Leaves the list as it is if that
-- changes nothing in it.
function ns.drawLoot()
  if not window:IsVisible() then return end
  if amounts == (shown or ns.getGoldSession()) and hasSecond == findSecond() then
    drawAround()
  else
    draw()
  end
end

-- After Reset. The window goes on to show the same loot, now as that of the saved session.
-- entry: nil if nothing was saved
function ns.followReset(entry)
  if not window:IsVisible() then return end
  if not shown then
    shown = entry
    ns.setLootButton(entry == nil)
    draw()
  elseif shown.isDropped then -- perhaps only now, because the new one has a list too
    draw()
  end
end

-- Changed settings. Then the columns may get narrower too.
local function drawAnew()
  widths = {}
  draw()
end
-- The owner is the window: an owner has one callback per event, and the other windows have their own.
EventRegistry:RegisterCallback("Baggregate.TextSize", drawAnew, window)
CVarCallbackRegistry:RegisterCallback("colorblindMode", drawAnew, window)
CVarCallbackRegistry:RegisterCallback("timeMgrUseMilitaryTime", drawAnew, window)
EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", function()
  if window:IsVisible() then
    list:ForEachFrame(drawRow)
  end
end, window)

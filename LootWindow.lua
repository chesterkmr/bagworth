-- The window with the list of loot: every coin and item of the running session or of a saved one, the newest first,
-- each with its time, its count and what it is worth. While the second value is on, that stands beside it. If lines
-- are missing in the list, the window says so. While the player reads in the list, nothing in it moves: what is looted
-- then waits, and "3 new" above the list says so. A new session that begins in another dungeon waits in the same way.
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
local ARROW_WIDTH, ARROW_HEIGHT, GAP_AFTER_ARROW, MIN_CLICK_HEIGHT = 17, 11, 5, 24 -- of "3 new"
local SENTENCE_WIDTH = 240 -- at most. Grows with the Text Size.

local COIN_ICON = "Interface\\Icons\\inv_misc_coin_01"
local ARROW = "minimal-scrollbar-small-arrow-top" -- at rest
local COINS, COINS_SHARE = "Coins", "Coins, your share"
local NO_SECOND_PRICE = "Auction uses the vendor price for this item."
local RUNNING, STARTED = "Running", "Started %s, %s" -- day and time
local NEW = "%d new"

-- In the middle of a list without lines
local NOTHING_YET = "Nothing looted yet."
local NO_SESSION = "No session. Press Start in the gold tracker."
local SAVED_WITHOUT = "This session was saved before Baggregate kept loot lists."
local DROPPED = "This loot list was deleted. Only your last 20 sessions keep theirs."
-- Below the list, the second also in its middle
local CUT = "Only the last 1,000 are kept, but all loot counts."
local UNLISTED = "Loot from before the update isn't listed, but it counts."

local MORNING, HALF_DAY = 1e9, 12 * 3600 -- any time, and as many seconds later it has the other one of AM and PM
local USUAL_SUM = 888888 -- in copper. There is always room for 88 of each coin.

local ROW_TEMPLATE = "BaggregateLootRowTemplate" -- from LootWindow.xml, which says why it is not "Frame"

local window = ns.createListWindow("BaggregateLoot")
local content, list, number, light = window.content, window.list, window.number, window.light
window:SetTitle(ns.LOOT_TITLE)
local secondLine = ns.createSecondLine(window)
window.secondLine = secondLine

-- Both answer to pointing at the prices from TradeSkillMaster: one lies over that line, the other holds the head above
-- their column. Their places follow the columns and never a sum, so that new loot does not take the mouse from them.
local lineArea = CreateFrame("Frame", nil, content)
lineArea:SetFrameLevel(secondLine:GetFrameLevel()) -- its strip lies one below it, and like that above the light
local headArea = CreateFrame("Frame", nil, content)
-- Never below the window, as at a tracker: that would be far from the head.
local function hangBeside(area) return ns.hangTooltip(area, window, ns.BESIDE_WINDOW) end
ns.explainAuction(lineArea, hangBeside, ns.AUCTION_OF_LOOT)
ns.explainAuction(headArea, hangBeside, ns.AUCTION_OF_LOOT)

local zone = ns.createZone(content) -- the place of a saved session, or whether the present one is running
local facts = ns.newFacts({}, true)
local savedFacts = facts.create(content)
local started = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall") -- in place of the facts

local vendorHead = content:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
local secondHead = headArea:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal") -- there, to lie above its strip
secondHead:SetText(ns.AUCTION)
local sentence = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlight")
sentence:SetPoint("CENTER", list, "CENTER", sizes.LIST_TO_MIDDLE, 0)
local note = content:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")

-- "3 new", in the line of the heads
local newButton = CreateFrame("Button", nil, content)
newButton:Hide()
newButton.arrow = newButton:CreateTexture(nil, "ARTWORK")
newButton.arrow:SetSize(ARROW_WIDTH, ARROW_HEIGHT)
newButton.arrow:SetPoint("LEFT", newButton, "LEFT", sizes.ROW_OVERHANG, 0)
newButton.label = newButton:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
newButton.label:SetPoint("LEFT", newButton.arrow, "RIGHT", GAP_AFTER_ARROW, 0)
newButton.strip = ns.createStripFrame(newButton)
newButton.strip:SetAlpha(sizes.STRIP_ALPHA)

-- Never shows anything. The values are measured with it, because at that time there may be no row yet.
local ruler = content:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")

local shown -- the entry of the history whose loot the window shows, nil for the running session
-- What the last drawing went by: that entry or the session, nil without one, whether there is a second value, and
-- whether the list has no line.
local amounts, hasSecond, isEmpty

-- What is in the list: elements in the provider, the newest first. { line = text } and, only if the lines are of
-- several days, { day = text } above those of each day. Tables and not the texts alone, because the game keeps a row in
-- its place only for those.
local provider
local dayCount, newestDay -- how many of the elements are days, and the day of the newest line, nil without a line
local loading -- list of the elements whose price was still missing when they came in
local listedCount = 0 -- how many lines the tracker had written when the newest one came in, see ns.getGoldSession
local isOutdated = false -- whether the list has to be drawn anew as soon as it may move
local awaited -- the session of another dungeon that last had to wait for the player to stop reading, nil for none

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

-- Of all values in the list what their width depends on. All digits are equally wide in the font of a sum, so of those
-- with as many digits of silver and copper only the one with the most gold counts.
-- For each column: [silver and copper, all digits 8] = that gold, all digits 8 too
local widestValues = { vendor = {}, second = {} }

-- Returns silver and copper of a value, then its gold, with all digits 8. Nothing if there is room for it anyway, see
-- USUAL_SUM. copper: nil for none
local function getForm(copper)
  local gold = math.floor((copper or 0) / COPPER_PER_GOLD)
  if gold < 100 then return end
  local silver = math.floor(copper / COPPER_PER_SILVER) % 100
  return toEights(silver) * COPPER_PER_SILVER + toEights(copper % COPPER_PER_SILVER), toEights(gold)
end

local function addValue(column, copper)
  local rest, gold = getForm(copper)
  if rest then
    column[rest] = math.max(column[rest] or 0, gold)
  end
end

-- Reads all lines into a new provider, and sets all that belongs to it.
local function readLines()
  local elements = {}
  dayCount, newestDay, loading, widestValues = 0, nil, {}, { vendor = {}, second = {} }
  local lines, day = amounts and amounts.lines, nil
  for place = type(lines) == "table" and #lines or 0, 1, -1 do -- those of an entry may be damaged
    local line = ns.readLine(lines[place])
    if line then
      local ownDay = ns.formatDay(line.time)
      newestDay = newestDay or ownDay
      if day and ownDay ~= day then
        if dayCount == 0 then
          table.insert(elements, 1, { day = day })
          dayCount = 1
        end
        table.insert(elements, { day = ownDay })
        dayCount = dayCount + 1
      end
      day = ownDay
      local element = { line = lines[place] }
      table.insert(elements, element)
      if line.isWaiting then
        table.insert(loading, element)
      end
      addValue(widestValues.vendor, line.copper)
      addValue(widestValues.second, line.second or line.copper)
    end
  end
  provider = CreateDataProvider(elements)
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

-- head: the text above the column. words: all that can stand in place of a value. column: its part of widestValues
local function measureColumn(head, words, column)
  local sums = { GetMoneyString(USUAL_SUM) }
  for rest, gold in pairs(column) do
    table.insert(sums, GetMoneyString(gold * COPPER_PER_GOLD + rest, true))
  end
  return math.max(ns.measureSums(ruler, ns.scale(sizes.ROW_TEXT), sums), ns.measureWidest(note, words),
    ns.measureWidest(head, { head:GetText() }))
end

-- Whether a column has room for the value of a new line. Asks for a width only if the list has no value with as many
-- digits yet. column: its part of widestValues. width: that of the column
local function hasRoomFor(copper, column, width)
  local rest, gold = getForm(copper)
  if not rest or gold <= (column[rest] or 0) then return true end
  local sum = GetMoneyString(gold * COPPER_PER_GOLD + rest, true)
  if ns.measureSums(ruler, ns.scale(sizes.ROW_TEXT), { sum }) > width then return false end
  column[rest] = gold
  return true
end

-- text: a line of the session
local function hasRoom(text)
  local line = ns.readLine(text)
  return hasRoomFor(line.copper, widestValues.vendor, widths.vendor)
    and (not hasSecond or hasRoomFor(line.second or line.copper, widestValues.second, widths.second))
end

local function measure()
  widths.time = measureTime()
  widths.name = math.ceil(ns.scale(NAME_WIDTH, 0.5))
  widths.vendor = math.max(widths.vendor or 0,
    measureColumn(vendorHead, { ITEM_UNSELLABLE, SEARCH_LOADING_TEXT }, widestValues.vendor))
  local columns = widths.time + GAP_BEFORE_ICON + ICON_SIZE + GAP_BEFORE_NAME + widths.name + GAP_BEFORE_VENDOR
    + widths.vendor
  if hasSecond then
    widths.second = math.max(widths.second or 0,
      measureColumn(secondHead, { ns.NO_PRICE, SEARCH_LOADING_TEXT }, widestValues.second))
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
    lineArea:SetPoint("TOPLEFT", content, "TOPLEFT", -sizes.ROW_OVERHANG, -top)
    lineArea:SetSize(sizes.ROW_OVERHANG + width, secondHeight)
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
  if hasSecond then
    headArea:SetPoint("RIGHT", content, "TOPLEFT", rowWidth + sizes.ROW_OVERHANG, -top - headsHeight / 2)
    headArea:SetSize(widths.second + 2 * sizes.ROW_OVERHANG, headsHeight)
  end
  local clickOverhang = math.max(0, (MIN_CLICK_HEIGHT - headsHeight) / 2)
  newButton:SetHeight(headsHeight)
  newButton:SetHitRectInsets(0, 0, -clickOverhang, -clickOverhang)
  newButton:SetPoint("LEFT", content, "TOPLEFT", -sizes.ROW_OVERHANG, -top - headsHeight / 2)
  -- Rounded up, because the list rounds its own height. With a fraction, ten lines could get a scroll bar.
  local rowHeight = math.ceil(ns.getRowHeight(sizes.MIN_PLAIN_ROW_HEIGHT))
  top = ns.layOutList(window, rowWidth, rowHeight, VISIBLE_ROWS, top + headsHeight) + GAP_ABOVE_NOTE
  sentence:SetWidth(math.min(rowWidth, ns.scale(SENTENCE_WIDTH)))
  note:SetPoint("TOP", content, "TOPLEFT", width / 2, -top)
  ns.fitListWindow(window, rowWidth, top + noteHeight)
end

-- Pointing at a line

local pointed -- the row that shows its strip, nil for none
local queueUpdate -- lets in what waits once the mouse has left the list, see below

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
  row.flash = ns.createFade(ns.createStripFrame(row), sizes.STRIP_ALPHA) -- for a new line

  row:EnableMouseMotion(true) -- no clicks, so that the window can be dragged by its rows
  row:SetScript("OnEnter", function()
    pointAt(row.line and row) -- not at a day
  end)
  row:SetScript("OnLeave", function()
    if row == pointed then
      pointAt(nil)
    end
    queueUpdate()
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
  local vendorWord, secondWord = ITEM_UNSELLABLE, ns.NO_PRICE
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
  if row.element ~= element then
    if row == pointed then
      pointAt(nil)
    end
    row.flash:Stop()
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

window.view:SetElementInitializer(ROW_TEMPLATE, drawRow)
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

-- Returns how many lines the running session has got that are not in the list yet, 0 while a saved one is shown.
local function countNew()
  local _, lineCount = ns.getGoldSession()
  return shown and 0 or lineCount - listedCount
end

-- Draws what can change with each loot, apart from the lines: the sums, "3 new", the heads, the sentence and the note.
local function drawSums()
  local sum = amounts and (amounts.copper or amounts.coins + amounts.items)
  local alpha = not shown and amounts and next(amounts.waiting) and sizes.LOADING_ALPHA or 1
  ns.fitNumber(window, sum and GetMoneyString(sum, true) or ns.NO_VALUE, rowWidth, sizes.CONTENT_TO_MIDDLE)
  number:SetAlpha(alpha)
  if hasSecond then
    local second = amounts and ns.getSecondSum(amounts)
    ns.fillSecondLine(secondLine, second and GetMoneyString(second, true) or ns.NO_VALUE)
    secondLine.sum:SetAlpha(alpha)
  end

  local newCount = countNew()
  newButton:SetShown(newCount > 0)
  if newCount > 0 then
    local text = NEW:format(newCount)
    newButton.label:SetText(text)
    newButton:SetWidth(2 * sizes.ROW_OVERHANG + ARROW_WIDTH + GAP_AFTER_ARROW
      + ns.measureWidest(newButton.label, { text }))
  end
  isEmpty = provider:GetSize() == 0
  vendorHead:SetShown(not isEmpty)
  headArea:SetShown(hasSecond and not isEmpty)
  local sentenceText, noteText = getTexts()
  sentence:SetText(sentenceText)
  note:SetText(noteText)
end

-- Draws everything but the list. Goes by what draw has set and measured.
local function drawAround()
  drawSums()
  light:SetShown(amounts ~= nil)

  local session = not shown and amounts
  local place = shown or session and { zone = session.runningSince and RUNNING or QUEUED_STATUS_SUSPENDED }
  local middle = (rowWidth + sizes.ROOM_AFTER_ROW) / 2
  ns.drawZone(zone, place, content, middle - (place and ns.getZoneWidth(zone, place) or 0) / 2, zoneMiddle)
  savedFacts:SetShown(shown ~= nil)
  if shown then
    facts.draw(savedFacts, shown)
  end
  local startedAt = session and session.startedAt -- a session from v0.0.1-alpha has none
  started:SetText(startedAt and STARTED:format(ns.formatDay(startedAt), formatTime(startedAt)) or "")
end

-- Whether the loot that is shown has a second value to show. An entry of the history may have none.
local function findSecond()
  return ns.hasSecondValue() and (not shown or ns.getSecondSum(shown) ~= nil)
end

-- Whether the last drawing still fits: the same loot, with a second value or without one
local function isCurrent()
  return amounts == (shown or ns.getGoldSession()) and hasSecond == findSecond()
end

-- Measures and draws everything anew, with the list at its top. Does nothing while the window is closed.
local function draw()
  if not window:IsVisible() then return end
  pointAt(nil)
  -- Emptied before the row height changes, as in the histories: the old place can lie beyond the last of the new rows.
  list:RemoveDataProvider()
  local session, lineCount = ns.getGoldSession()
  amounts, hasSecond = shown or session, findSecond()
  isOutdated, listedCount = false, lineCount
  readLines()

  secondLine:SetShown(hasSecond)
  lineArea:SetShown(hasSecond)
  vendorHead:SetText(hasSecond and BATTLE_PET_SOURCE_3 or SELL_PRICE)
  ns.fitTexts(window)
  vendorHead:SetFontHeight(ns.getNoteHeight())
  secondHead:SetFontHeight(ns.getNoteHeight())
  newButton.label:SetFontHeight(ns.getNoteHeight())

  measure()
  layOut()
  -- What the client does with new anchors while it moves the window is not known. The end of a drag sets them.
  if not window.isBeingDragged then
    ns.holdOnScreen(window)
  end
  drawAround()
  eventFrame:UnregisterEvent("GET_ITEM_INFO_RECEIVED") -- the new rows ask anew
  list:SetDataProvider(provider)
end

-- New lines, and prices that come later

-- Puts a new line on top of the others. The first one of a day gets the day above it, and if all before were of one
-- day, they get theirs too.
-- elements: those in the provider. The list does not hear of what changes in this table, see letIn.
local function insertLine(elements, text)
  local line = ns.readLine(text)
  local day = ns.formatDay(line.time)
  local function addDay(ownDay)
    table.insert(elements, 1, { day = ownDay })
    dayCount = dayCount + 1
  end
  if newestDay and day ~= newestDay then
    if dayCount == 0 then
      addDay(newestDay)
    end
    addDay(day)
  end
  newestDay = day
  local element = { line = text }
  if line.isWaiting then
    table.insert(loading, element)
  end
  table.insert(elements, dayCount > 0 and 2 or 1, element)
end

-- Takes out the oldest line, and with the last one of a day that day. If then all are of one day, that goes too.
-- elements: as for insertLine
local function removeOldest(elements)
  table.remove(elements)
  if elements[#elements].day then
    table.remove(elements)
    dayCount = dayCount - 1
    if dayCount == 1 then
      table.remove(elements, 1)
      dayCount = 0
    end
  end
end

-- Lets everything in that waits, the new lines on top. They light up. Also draws what stands around them.
-- Only while the list is at its top.
local function letIn()
  local count, lines = countNew(), amounts and amounts.lines
  local isRoomMissing = isOutdated or count > VISIBLE_ROWS
  if not isRoomMissing then
    for place = #lines - count + 1, #lines do
      isRoomMissing = isRoomMissing or not hasRoom(lines[place])
    end
  end
  if isRoomMissing then
    draw()
  else
    listedCount = listedCount + count
    if count > 0 then
      -- Whenever the list hears of a change, the client goes over all elements, up to 1,000. So all of this is one
      -- change: only the element on top goes in through the provider, and last.
      local elements = provider:GetCollection()
      for place = #lines - count + 1, #lines do
        insertLine(elements, lines[place])
      end
      while #elements - dayCount > #lines do -- the session keeps only the last 1,000
        removeOldest(elements)
      end
      provider:InsertAtIndex(table.remove(elements, 1), 1)
    end
    drawSums()
  end

  list:ForEachFrame(function(row) -- from the top down, until this returns true
    if count > 0 and row.line then
      row.flash:Restart()
      count = count - 1
    end
    return count == 0
  end)
end

-- Whether the player is reading in the list. Then nothing in it may move, and what is new waits. A list without a line
-- has nothing that could move.
local function isReading()
  return not isEmpty and (not list:IsAtBegin() or list:IsMouseOver())
end

local function hasWaiting()
  return window:IsVisible() and (isOutdated or countNew() > 0)
end

local isUpdateQueued = false

-- Lets in what waits if the player has stopped reading. Only on the next frame: a row can lose the mouse while the list
-- takes it back, and the list reports a scroll before it has drawn its rows. It would not draw new lines in between.
function queueUpdate()
  if isUpdateQueued or not hasWaiting() then return end
  isUpdateQueued = true
  C_Timer.After(0, function()
    isUpdateQueued = false
    if hasWaiting() and not isReading() then
      letIn()
    end
  end)
end
list:EnableMouseMotion(true) -- for the empty part below the last line. No clicks, as in the rows.
list:SetScript("OnLeave", queueUpdate)
list:RegisterCallback(BaseScrollBoxEvents.OnScroll, queueUpdate, window)

-- Gives the lines whose price has come their values. One that needs a wider column waits until the list may move.
-- changed: [old line] = new line. Lines with the same text have the same new one.
local function showPrices(changed)
  for place = #loading, 1, -1 do
    local element = loading[place]
    local text = changed[element.line]
    if text and hasRoom(text) then
      element.line = text
      table.remove(loading, place)
      local row = list:FindFrame(element)
      if row then
        drawRow(row, element)
      end
    elseif text then
      isOutdated = true
    end
  end
end

do -- "3 new", so that the names in here are not in the way of the rest of the file
  local isPointed = false
  -- isHeld: true while the mouse is pressed on it, left out otherwise
  local function drawButton(isHeld)
    newButton.arrow:SetAtlas(ARROW .. (isHeld and "-down" or isPointed and "-over" or ""))
    newButton.strip:SetShown(isPointed)
    local color = isPointed and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
    newButton.label:SetTextColor(color.r, color.g, color.b)
  end
  local function point(isNowPointed)
    isPointed = isNowPointed
    drawButton()
  end
  drawButton()
  newButton:SetScript("OnEnter", function() point(true) end)
  newButton:SetScript("OnLeave", function() point(false) end)
  newButton:SetScript("OnHide", function() point(false) end)
  newButton:SetScript("OnMouseDown", function(_, mouseButton) drawButton(mouseButton == "LeftButton") end)
  newButton:SetScript("OnMouseUp", function() drawButton() end)
  newButton:SetScript("OnClick", function()
    list:ScrollToBegin(ScrollBoxConstants.NoScrollInterpolation)
    letIn()
    PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
  end)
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

-- The button in the tracker is pressed in and the row in the history is lit while the window shows their loot.
-- isButtonIn: whether it shows that of the running session
local function markOpener(isButtonIn)
  ns.setLootButton(isButtonIn)
  ns.markLoot()
end

window:SetScript("OnShow", function()
  widths = {}
  draw()
  markOpener(shown == nil) -- not before: the tooltip of the row asks for the edges of the window
end)
-- Also runs when the player hides the whole interface. As soon as that comes back, the game closes everything in
-- UISpecialFrames, so the window stays closed.
window:SetScript("OnHide", function()
  markOpener(false)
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
    markOpener(entry == nil)
    draw()
    window:Raise()
  else
    window:Show()
    ns.placeWindow(window, opener)
    ns.markLoot() -- once more, because the tooltip of the row goes by where the window stands, and that is new
  end
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end

-- Whether the window shows the loot of this entry
function ns.isLootOpen(entry)
  return window:IsShown() and shown == entry
end

-- Whether the window is open and reaches beyond the right edge of this other one, beside it or over it. Then it lies
-- where a tooltip on that side would hang.
function ns.isLootRightOf(other)
  return window:IsShown() and window:GetRight() > other:GetRight()
    and window:GetBottom() < other:GetTop() and window:GetTop() > other:GetBottom()
end

-- Closes the window without a sound. entry: only if it shows this one. Left out for any
function ns.closeLoot(entry)
  if not entry or shown == entry then
    window:Hide()
  end
end

-- After each loot in the running session and each price that comes later. Which lines are new, the window finds out by
-- itself, because it may have been drawn anew since they were written.
-- changed: [old line] = new line for those that got their value, nil if none did
function ns.followLoot(changed)
  if shown or not window:IsVisible() then return end
  isOutdated = isOutdated or not isCurrent()
  if changed then
    showPrices(changed)
  end
  if isReading() then
    drawSums()
  else
    letIn()
  end
end

-- After Start, Pause and Resume, after another dungeon, and whenever the second value may have come or gone. Leaves the
-- list as it is if that changes nothing in it.
-- mayWait: true if the player has clicked nothing. Then what changes in the list waits while the player reads.
function ns.drawLoot(mayWait)
  if not window:IsVisible() then return end
  if isCurrent() then
    if not shown then -- nothing around a saved session changes, also if it has just lost its lines
      drawAround()
    end
  elseif mayWait and isReading() then
    isOutdated = true
    local session, lineCount = ns.getGoldSession()
    if not shown and session ~= amounts and session ~= awaited then
      -- Another dungeon: the list stays with the old session, and "3 new" counts only the loot of the new one from now
      -- on. Once for each session, because this may come again for another reason while that loot waits.
      awaited, listedCount = session, lineCount
      drawSums()
    end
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
    markOpener(entry == nil)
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

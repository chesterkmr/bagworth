-- The tracker window: the gold per hour of a farming session that the player starts, pauses and resets.
-- Keeps and draws the session of this character and listens to the loot messages. Earnings.lua reads them and counts
-- time and gold and writes a line for each income, and the parts that look as in the other windows come from UI.lua.
-- Reset saves the session to the history, and so does another dungeon, where a new one begins, at once or, if the
-- session is paused, with a click. Also decides when looted items get a second price from TSM.lua, and shows the second
-- value that comes of it in a line below the number and a row below Total. The button in front of Total opens the list
-- of the loot, whose window is in LootWindow.lua.
-- In this order: the amounts, then the second value and the lines, then the drawing, then the window with the list. So
-- an error in a line costs what stands behind it, and never an amount.

local _, ns = ...
local sizes = ns.sizes

-- Sizes in UI units. Only what the other windows do not have; the rest is in UI.lua.
local GAP_ABOVE_ITEMS_NOTE = 3 -- from the lower edge of the name

local USUAL_GOLD = 88888 -- there is always room for this. A wider amount makes the window wider.

-- The button for the list of loot. Its art is made as that of the button in BagButton.lua: of each piece from left to
-- right the width, and where it begins and ends in the picture. On it lies a picture of our own, because the game has
-- none of a list: three lines, each with a dot in front.
local LIST_SIZE, LIST_CLICK_OVERHANG = 20, 2
local ART = "Interface\\Buttons\\UI-Panel-Button-"
local PIECES = {
  { width = 6, from = 0, to = 0.046875 }, { width = 8, from = 0.265625, to = 0.359375 },
  { width = 6, from = 0.578125, to = 0.625 },
}
local ART_RIGHT, ART_BOTTOM = 0.625, 0.6875 -- where the button ends in it
local LIST_LINES = { 5, 9, 13 } -- how far each is below the upper edge
local LIST_PARTS = { { left = 4, width = 2 }, { left = 8, width = 8 } } -- of each line: the dot and the line itself
local LIST_LINE_HEIGHT = 2
local LIST_MOVES = 1 -- how far the picture goes to the right and down while the button is pressed in

local COINS = "Coins"
local INCOMPLETE = "Some loot could not be counted."
local ONLY_COINS = "Not counted in this language"
local GROUP_SHARE = "Coins include your group share."

local reader = ns.createReader(_G) -- the client keeps its texts there under their names

local tracker = ns.createSessionWindow("BaggregateTracker", ns.GOLD_PER_HOUR)
local number, barBox, note = tracker.number, tracker.barBox, tracker.note
local mainButton, resetButton = tracker.mainButton, tracker.resetButton
local secondLine = ns.createSecondLine(tracker)
tracker.secondLine = secondLine
local function hangOnTracker(frame) return ns.hangTooltip(frame, tracker) end -- for the tooltips below

-- One of the two parts of Total: its row and its piece of the bar.
local function createPart(name, icon, color, level)
  local part = { row = ns.createRow(tracker, name), bar = ns.createBar(barBox, level), color = color }
  part.row.icon:SetTexture(icon)
  part.row.border:SetVertexColor(color.r, color.g, color.b)
  part.bar:SetPoint("RIGHT", barBox, "RIGHT", -sizes.BAR_INSET, 0)
  part.flash = ns.createFade(ns.createStripFrame(part.row), sizes.STRIP_ALPHA) -- for when the amount grows
  return part
end

local coins = createPart(COINS, "Interface\\Icons\\inv_misc_coin_01", NORMAL_FONT_COLOR, 2)
local items = createPart(ITEMS, "Interface\\Icons\\Inv_misc_bag_08", ns.GRAY, 1)
items.bar.edge:Hide()

-- On the upper bar, so that it lies above both.
local pausedText = coins.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
pausedText:SetPoint("CENTER", barBox, "CENTER", 0, 0)
pausedText:SetText(QUEUED_STATUS_SUSPENDED)

local itemsNote = items.row:CreateFontString(nil, "ARTWORK", "BaggregateFontHighlightSmall")
itemsNote:SetPoint("TOPLEFT", items.row.name, "BOTTOMLEFT", 0, -GAP_ABOVE_ITEMS_NOTE)

local totalRow = ns.createRow(tracker, TOTAL)
totalRow.border:Hide()
local secondRow = ns.createRow(tracker, ns.AUCTION)
secondRow.border:Hide()
ns.explainAuction(secondRow, hangOnTracker, ns.AUCTION_OF_LOOT)
-- The same for the line, over the whole width, so that it does not change with the sum. Only the large form has it: in
-- the small one the window itself has a tooltip, and would lose the mouse to it.
local lineArea = CreateFrame("Frame", nil, tracker.body)
lineArea:SetPoint("CENTER", secondLine, "CENTER", 0, 0)
ns.explainAuction(lineArea, hangOnTracker, ns.AUCTION_OF_LOOT)

local historyButton = ns.createSwitch(tracker, HISTORY)
historyButton:SetPoint("BOTTOMRIGHT", tracker.content, "BOTTOMRIGHT", 0, 0)

-- In the empty place of the icon in front of Total
local listButton = CreateFrame("Button", nil, totalRow)
listButton:SetSize(LIST_SIZE, LIST_SIZE)
listButton:SetPoint("CENTER", totalRow.icon, "CENTER", 0, 0)
listButton:SetHitRectInsets(-LIST_CLICK_OVERHANG, -LIST_CLICK_OVERHANG, -LIST_CLICK_OVERHANG, -LIST_CLICK_OVERHANG)
do -- so that the names in here are not in the way of the rest of the file
  local pieces, left = {}, 0
  for index, part in ipairs(PIECES) do
    local piece = listButton:CreateTexture(nil, "BACKGROUND")
    piece:SetTexCoord(part.from, part.to, 0, ART_BOTTOM)
    piece:SetSize(part.width, LIST_SIZE)
    piece:SetPoint("TOPLEFT", listButton, "TOPLEFT", left, 0)
    pieces[index] = piece
    left = left + part.width
  end
  local goldFrame = listButton:CreateTexture(nil, "OVERLAY")
  goldFrame:SetTexture("Interface\\Buttons\\CheckButtonHilight")
  goldFrame:SetBlendMode("ADD")
  goldFrame:SetAllPoints(listButton)
  -- The client shows this layer only while the player points at the button.
  local light = listButton:CreateTexture(nil, "HIGHLIGHT")
  light:SetTexture(ART .. "Highlight")
  light:SetTexCoord(0, ART_RIGHT, 0, ART_BOTTOM)
  light:SetBlendMode("ADD")
  light:SetAllPoints(listButton)

  local picture = CreateFrame("Frame", nil, listButton) -- of its own, so that it moves as one and lies above the light
  picture:SetSize(LIST_SIZE, LIST_SIZE)
  local marks = {}
  for _, top in ipairs(LIST_LINES) do
    for _, part in ipairs(LIST_PARTS) do
      local mark = picture:CreateTexture(nil, "ARTWORK")
      mark:SetSize(part.width, LIST_LINE_HEIGHT)
      mark:SetPoint("TOPLEFT", picture, "TOPLEFT", part.left, -top)
      table.insert(marks, mark)
    end
  end

  local isOpen, isPointed = false, false
  -- isHeld: true while the mouse is pressed on it, left out otherwise.
  local function draw(isHeld)
    local isPressedIn = isOpen or isHeld
    for _, piece in ipairs(pieces) do
      piece:SetTexture(ART .. (isPressedIn and "Down" or "Up"))
    end
    goldFrame:SetShown(isOpen) -- pressed in alone is hard to see at this size
    local moved = isPressedIn and LIST_MOVES or 0
    picture:SetPoint("TOPLEFT", listButton, "TOPLEFT", moved, -moved)
    local color = isPointed and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
    for _, mark in ipairs(marks) do
      mark:SetColorTexture(color.r, color.g, color.b)
    end
  end
  local function point(isNowPointed)
    isPointed = isNowPointed
    draw()
  end
  draw()

  -- isListOpen: whether the window shows the list of the running session, or that there is none
  function ns.setLootButton(isListOpen)
    isOpen = isListOpen
    draw()
    if GameTooltip:IsOwned(listButton) then
      listButton.UpdateTooltip() -- at once, because it says what the next click does
    end
  end

  listButton:SetScript("OnEnter", function() point(true) end)
  listButton:SetScript("OnLeave", function() point(false) end)
  listButton:SetScript("OnHide", function() point(false) end)
  listButton:SetScript("OnMouseDown", function(_, mouseButton) draw(mouseButton == "LeftButton") end)
  listButton:SetScript("OnMouseUp", function() draw() end)
  listButton:SetScript("OnClick", function() ns.toggleLoot(tracker) end) -- from LootWindow.lua, which loads later
  ns.addTooltip(listButton, hangOnTracker, function()
    GameTooltip_SetTitle(GameTooltip, ns.LOOT_TITLE)
    GameTooltip_AddNormalLine(GameTooltip, "The loot counted in this session, and when you got it.")
    GameTooltip_AddInstructionLine(GameTooltip, isOpen and "<Click to hide>" or "<Click to show>")
  end)
end

local dimmedWhileLoading = {
  number, items.row.gold, items.row.silver, items.row.copper, totalRow.gold, totalRow.silver, totalRow.copper,
  secondLine.sum, secondRow.gold, secondRow.silver, secondRow.copper,
}

-- Nil without a session. A saved one is put here only after ns.reopenSession, because until then its time is
-- measured with the clock of the last login.
local session
-- How many lines were written since the login, of all sessions together. Never goes back, so the list of loot can tell
-- which of them it does not show yet.
local lineCount = 0

-- Whether line and row of the second value are there. Only measureAndDraw changes it, because they need room.
local showsSecond = false
local measureInPlace -- from ns.connectWindow, for when they come or go

-- For the list of loot, which only reads it. Nil without a session. Then lineCount.
function ns.getGoldSession()
  return session, lineCount
end

-- Returns coins, items, Total and the second value of the session, nil for each that is "--".
local function getAmounts()
  if not session then return end
  local coinsAmount, itemsAmount = session.coins, session.items
  if reader.onlyCoins then return coinsAmount, nil, coinsAmount, coinsAmount end
  return coinsAmount, itemsAmount, coinsAmount + itemsAmount, ns.getSecondSum(session)
end

-- Returns the second value per hour, nil for "--".
local function getSecondPerHour(now)
  local sum = session and ns.getSecondSum(session)
  return sum and ns.getRate(sum, ns.getSeconds(session, now))
end

-- Measuring

local goldRoom -- how wide the gold column is

-- Returns how wide the gold column has to be for the usual amount and for what the rows show now. Total has at least as
-- many digits as Coins and Items.
local function measureGold()
  local _, _, total, second = getAmounts()
  return ns.measureSums(totalRow.gold, ns.scale(sizes.ROW_TEXT), {
    ns.goldText(USUAL_GOLD * COPPER_PER_GOLD), ns.goldText(total or 0), ns.goldText(showsSecond and second or 0),
  })
end

-- Measures every text the window can show, whether shown or not, so that no state changes its size. Only a session of
-- 100 hours or more and an amount above the usual one make it wider, and only the second value makes it higher.
local function layOut()
  local names = { COINS, ITEMS, TOTAL }
  local notes = {
    ns.START_SAVES, ns.LAST_SAVED, ns.FIRST_MINUTE, INCOMPLETE, GROUP_SHARE,
    ns.AFTER_RESET.saved, ns.AFTER_RESET.tooShort, ns.AFTER_RESET.nothing,
  }
  local plainRows = { totalRow }
  if showsSecond then
    table.insert(names, ns.AUCTION)
    table.insert(notes, ns.SECOND_MISSED)
    table.insert(plainRows, secondRow)
  end
  secondLine:SetShown(showsSecond)
  lineArea:SetShown(showsSecond)
  secondRow:SetShown(showsSecond)

  ns.fitTexts(tracker)
  pausedText:SetFontHeight(ns.getTitleHeight())
  ns.fitButton(mainButton)
  ns.fitButton(resetButton)
  ns.fitButton(historyButton)

  local widths = ns.measureColumns(coins.row)
  widths.name = ns.measureWidest(coins.row.name, names)
  goldRoom = measureGold()
  widths.gold = goldRoom
  widths.content = math.max(
    widths.content,
    ns.getRowWidth(coins.row, widths),
    mainButton:GetWidth() + sizes.GAP_BETWEEN_BUTTONS + resetButton:GetWidth()
      + sizes.GAP_BEFORE_HISTORY + historyButton:GetWidth(),
    ns.measureWidest(note, notes),
    sizes.ICON_SIZE + sizes.GAP_BEFORE_NAME
      + ns.measureWidest(itemsNote, { SELL_PRICE, RETRIEVING_ITEM_INFO, ONLY_COINS })
  )

  local top = ns.layOutTop(tracker, widths, session, GetTime())
  lineArea:SetSize(widths.content + 2 * sizes.ROW_OVERHANG, ns.getSecondLineHeight(tracker))
  local rowHeight = ns.getRowHeight(sizes.MIN_ROW_HEIGHT)
  ns.placeRow(coins.row, widths, top, rowHeight)
  top = top + rowHeight
  ns.placeRow(items.row, widths, top, rowHeight)
  -- The line under Items begins within the row, because it hangs from the name in the middle of it.
  top = top + (rowHeight + items.row.name:GetStringHeight()) / 2 + GAP_ABOVE_ITEMS_NOTE + ns.getNoteHeight()
  ns.layOutBottom(tracker, plainRows, widths, top)
end

-- Drawing

-- The note about what became of the last session, nil once the player presses Start. In no saved table, so it is gone
-- after a reload.
local afterReset
-- The note about what became of the last session, if this one has begun in another dungeon. In no saved table either.
local lastNote

local shownTens, showsLoading -- what the last drawing went by: the tens of the counted seconds, the loading note
local savesFirst = false -- and whether a click on "Start" saves the paused session first, see isElsewhere

-- Returns every note about the session that applies now. The large form has room for the first one only, and nothing
-- else writes a note about a session there.
local function getNotes(now)
  local notes = {}
  if savesFirst then
    table.insert(notes, ns.START_SAVES)
  elseif lastNote and ns.getSeconds(session, now) < ns.LAST_SAVED_SECONDS then
    table.insert(notes, lastNote)
  end
  if session.isIncomplete then
    table.insert(notes, INCOMPLETE)
  end
  if not ns.getPerHour(session, now) then
    table.insert(notes, ns.FIRST_MINUTE)
  end
  if showsSecond and session.secondMissed then
    table.insert(notes, ns.SECOND_MISSED)
  end
  if session.hasShare then
    table.insert(notes, GROUP_SHARE)
  end
  return notes
end

-- Returns what is missing in the items, nil for nothing.
local function getItemsNote(isLoading)
  return reader.onlyCoins and ONLY_COINS or isLoading and RETRIEVING_ITEM_INFO or nil
end

-- Draws all that follows from the amounts at once, so that Total never lags behind. Goes by showsLoading.
-- The bars glide to a new value. Whoever wants them to stand still ends that afterwards.
local function drawAmounts(now)
  if not tracker.isBeingDragged then -- as in ns.drawClock
    if ns.hasSecondValue() ~= showsSecond then
      measureInPlace() -- also draws everything, and so comes here once more
      ns.drawLoot(true)
      return
    end
    if measureGold() > goldRoom then
      layOut()
    end
  end
  local perHour = session and ns.getPerHour(session, now)
  ns.fitNumber(tracker, perHour and GetMoneyString(perHour, true) or ns.NO_VALUE, tracker.numberRoom)
  local coinsAmount, itemsAmount, total, second = getAmounts()
  ns.setAmount(coins.row, coinsAmount)
  ns.setAmount(items.row, itemsAmount)
  ns.setAmount(totalRow, total)

  local shares = ns.getShares({ coinsAmount or 0, itemsAmount or 0 })
  coins.bar:SetValue(shares[1], Enum.StatusBarInterpolation.ExponentialEaseOut)
  -- The bar of the coins covers its left part.
  items.bar:SetValue(shares[1] + shares[2], Enum.StatusBarInterpolation.ExponentialEaseOut)
  coins.bar.edge:SetShown(shares[1] > 0 and shares[2] > 0)

  for _, text in ipairs(dimmedWhileLoading) do
    text:SetAlpha(showsLoading and sizes.LOADING_ALPHA or 1)
  end
  itemsNote:SetText(getItemsNote(showsLoading) or SELL_PRICE)
  local noteText = afterReset
  if session then
    noteText = getNotes(now)[1]
  end
  note:SetText(noteText or "")

  if showsSecond then
    local secondPerHour = getSecondPerHour(now)
    ns.fillSecondLine(secondLine, secondPerHour and GetMoneyString(secondPerHour, true) or ns.NO_VALUE)
    ns.setAmount(secondRow, second)
  end
end

-- Runs every second.
local function drawTime()
  local now = GetTime()
  local tens, isLoading = ns.drawClock(tracker, session, now, layOut), next(session.waiting) ~= nil
  if tens ~= shownTens or isLoading ~= showsLoading then
    shownTens, showsLoading = tens, isLoading
    drawAmounts(now)
  end
end

-- Returns whether the session is paused and ends where the character is now. Then a click on its button begins a new
-- one there. For a paused session also returns the place, as ns.getZone does.
local function isElsewhere(now)
  if not session or session.runningSince then return false end
  local name, kind = ns.getZone()
  return ns.isSplitAt(session, now, name, kind), name, kind
end

-- Sets everything, so that nothing is left over from the state before, no motion either. Only while the window is
-- visible.
local function draw()
  local now = GetTime()
  local startsNew = isElsewhere(now)
  savesFirst = startsNew and not ns.whyNotSaved(session, now)
  local isPaused = ns.drawSession(tracker, session, drawTime, startsNew, savesFirst and ns.START_SAVES or nil)
  pausedText:SetShown(isPaused)

  shownTens, showsLoading = nil, false
  if session then
    drawTime()
  else
    ns.drawClock(tracker)
    drawAmounts()
  end

  local brightness = isPaused and sizes.BAR_DARKENED or 1
  for _, part in ipairs({ coins, items }) do
    part.bar:SetStatusBarColor(part.color.r * brightness, part.color.g * brightness, part.color.b * brightness)
    part.bar:SetToTargetValue()
    part.flash:Stop()
  end
end

-- The second value: what the same loot brings by the prices of the addon TradeSkillMaster, TSM for short

local hasWorked = false -- whether TSM had prices once since the login or the last click on the switch

-- BaggregateCharacterDB.trackerTSM: false while the player has switched the second value off. Anything else means on.
function ns.isTrackerTSMOn()
  return BaggregateCharacterDB.trackerTSM ~= false
end

-- Whether a looted item gets a second price at this moment
local function canAskTSM()
  if not ns.isTrackerTSMOn() or ns.getTSMState() ~= "works" then return false end
  hasWorked = true
  return true
end

-- Whether there is a second value to show. A yes stays, also when TSM fails later. A no is asked anew each time.
function ns.hasSecondValue()
  return hasWorked or canAskTSM()
end

-- The only place that writes the choice. Whether TSM is there does not matter for it. An open tracker and an open list
-- of loot follow at once, a closed one when it opens.
function ns.switchTrackerTSM(isOn)
  if isOn then
    BaggregateCharacterDB.trackerTSM = nil
  else
    BaggregateCharacterDB.trackerTSM = false
  end
  hasWorked = false
  if tracker:IsVisible() then
    measureInPlace()
  end
  ns.drawLoot()
end

-- For ns.countWaiting, which calls it once all vendor amounts are counted. So not even the question whether TSM is
-- there comes before them.
local function getSecondPrice(link, quality, bindType)
  if not canAskTSM() then return nil, true end
  return ns.getSecondPrice(link, quality, bindType)
end

-- Counting the loot. It goes on while the window is closed, and the next opening draws it.

local eventFrame = CreateFrame("Frame")

-- Listens to loot and to changes of the zone only while a session runs, and to item prices only while an item waits for
-- one. Has to follow every change of either.
local function listen()
  local isRunning = session ~= nil and session.runningSince ~= nil
  ns.listen(eventFrame, {
    CHAT_MSG_MONEY = isRunning,
    CHAT_MSG_LOOT = isRunning and not reader.onlyCoins,
    ZONE_CHANGED_NEW_AREA = isRunning,
    PLAYER_LEAVING_WORLD = isRunning,
    GET_ITEM_INFO_RECEIVED = session ~= nil and next(session.waiting) ~= nil,
  })
end

-- Draws what has changed with looted items. hasGrown, changed: from ns.countWaiting
local function drawItems(hasGrown, changed)
  -- The loading note can go here. Only drawTime lets it come, so that a short wait does not flicker.
  local isLoading = showsLoading and next(session.waiting) ~= nil
  -- An item that no vendor buys changes only its line, and with it the second value.
  if hasGrown or changed or isLoading ~= showsLoading then
    showsLoading = isLoading
    drawAmounts(GetTime())
  end
  if hasGrown then
    items.flash:Restart()
  end
end

-- Counts every waiting item that has a price by now.
local function countWaiting()
  listen() -- before the prices are asked for, because one may arrive inside the call
  local hasGrown, changed = ns.countWaiting(session, ns.getVendorPrice, getSecondPrice)
  listen()
  if tracker:IsVisible() then
    drawItems(hasGrown, changed)
  end
  ns.followLoot(changed)
end

-- Whether an item with this number waits for its price. Looks at the waiting list itself, so that those of a saved
-- session count too. A link without a number may be any item.
local function isWaitingFor(itemID)
  for link in pairs(session.waiting) do
    local waitingID = tonumber(link:match("|Hitem:(%d+)"))
    if not waitingID or waitingID == itemID then return true end
  end
  return false
end

local countQueued = false

-- Joins all prices that arrive in one frame into one count on the next. Never counts at once, because a price may
-- arrive while countWaiting is asking for it.
local function queueCount()
  if countQueued then return end
  countQueued = true
  C_Timer.After(0, function()
    countQueued = false
    if session then -- the player may have pressed Reset in the meantime
      countWaiting()
    end
  end)
end

local function countCoins(copper, isShare)
  ns.addCoins(session, copper, isShare, GetServerTime())
  lineCount = lineCount + 1
  if tracker:IsVisible() then
    drawAmounts(GetTime())
    coins.flash:Restart()
  end
  ns.followLoot()
end

local function markIncomplete()
  session.isIncomplete = true
  if tracker:IsVisible() then
    note:SetText(getNotes(GetTime())[1])
  end
end

-- Items are read only from CHAT_MSG_LOOT and coins only from CHAT_MSG_MONEY: in Russian both have the same text.
local function onLootMessage(event, text)
  -- Before anything else touches the text: a hidden one must not even be compared.
  if issecretvalue(text) then
    markIncomplete()
  elseif event == "CHAT_MSG_LOOT" then
    local link, count = reader.readItem(text)
    if link then
      ns.addItem(session, link, count, GetServerTime())
      lineCount = lineCount + 1
      countWaiting()
    end
  else
    local copper, isUnclear, isShare = reader.readCoins(text)
    if copper then
      countCoins(copper, isShare)
    elseif isUnclear then
      markIncomplete()
    end
  end
end

-- The end of a session

-- The only place that ends a session, for Reset and for another dungeon: saves it if there is something to save, and
-- puts the new one in its place. Until the entry is in the history, nothing has happened to the session, so an error
-- up to there does not lose it. After that nothing is left that can fail.
-- new: made before, nil for Reset
-- Returns the entry, or nil and the reason from ns.toEntry if nothing was saved. The third value is the session that
-- has ended.
local function finish(now, new)
  -- A price that arrived in this frame would otherwise be counted only on the next one.
  ns.countWaiting(session, ns.getVendorPrice, getSecondPrice)
  local entry, reason = ns.toEntry(session, now, GetServerTime(), UnitName("player"), reader.onlyCoins,
    ns.hasSecondValue())
  if entry then
    ns.addEntry(BaggregateDB.history, entry)
  end
  local finished = session
  session, BaggregateCharacterDB.session = new, new
  return entry, reason, finished
end

-- What an entry gets once it is saved. Comes after the drawing, so that an error in the lines or in another window
-- cannot disturb the tracker. entry: may be nil. finished: its session
local function completeEntry(entry, finished)
  if not entry then return end
  ns.moveLines(entry, finished)
  ns.limitLists(BaggregateDB.history, entry)
  ns.showSaved(entry)
end

-- Another dungeon: ends the session as Reset does and begins a new one there. name, kind: from ns.getZone
-- isClick: true if the player has clicked "Start" in a paused session, left out at the door
local function split(now, name, kind, isClick)
  local entry, reason, finished = finish(now, ns.startSession(now, GetServerTime(), name, kind))
  afterReset, lastNote = nil, entry and ns.LAST_SAVED or ns.AFTER_RESET[reason]
  if isClick then
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
  end
  listen()
  if entry then
    ns.tellSplit("gold", name, isClick)
  end
  if tracker:IsVisible() then
    draw()
  end
  completeEntry(entry, finished)
  ns.drawLoot(not isClick)
end

-- For every moment in which the character may be somewhere else. It may come several times for one door, and also while
-- the game still tells the old place. While a session runs, that only makes the new one begin later: the old place is
-- its last dungeon, or none at all. A paused session stays as it is, but what its button does goes by the place, for
-- some seconds maybe by an old one (decision 4 of split-sessions-at-dungeons).
local function followZone()
  if not session then return end
  if not session.runningSince then
    if tracker:IsVisible() then
      draw()
    end
    return
  end
  local now = GetTime()
  local name, kind = ns.getZone()
  if ns.isSplitAt(session, now, name, kind) then
    split(now, name, kind)
  else
    ns.enterZone(session, now, name, kind)
  end
end

-- The buttons

-- What Start, Pause and Resume do, and the button of the small form. In a paused session it goes by where the character
-- is now, and not by the word on the button.
local function startOrPause()
  local now = GetTime()
  if not session then
    session = ns.startSession(now, GetServerTime(), ns.getZone())
    BaggregateCharacterDB.session = session
    afterReset, lastNote = nil, nil
  elseif session.runningSince then
    ns.pauseSession(session, now)
  else
    local startsNew, name, kind = isElsewhere(now)
    if startsNew then
      split(now, name, kind, true)
      return
    end
    ns.resumeSession(session, now)
    ns.enterZone(session, now, name, kind) -- during a pause nothing was listened to
  end
  PlaySound(session.runningSince and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
    or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  listen()
  draw()
  ns.drawLoot()
end
mainButton:SetScript("OnClick", startOrPause)
tracker.playButton:SetScript("OnClick", startOrPause)

-- When the tracker is switched off. As Pause, but without a sound, and the window is not drawn, because it closes. An
-- item that waits for its price goes on waiting, as in every paused session.
local function stop()
  if session and session.runningSince then
    ns.pauseSession(session, GetTime())
  end
  listen()
  ns.closeHistory() -- from History.lua. Its only way in is the button in this window.
  ns.closeLoot()
end

resetButton:SetScript("OnClick", function()
  local entry, reason, finished = finish(GetTime())
  afterReset = ns.AFTER_RESET[entry and "saved" or reason]
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  listen()
  draw()
  completeEntry(entry, finished)
  ns.followReset(entry)
end)

historyButton:SetScript("OnClick", function()
  ns.toggleHistory(tracker) -- from History.lua, which loads after this file
end)

function ns.setHistoryButton(isOpen)
  ns.setSwitch(historyButton, isOpen)
end

-- The tooltip of the small form

local function addMoney(name, copper, isTitle)
  ns.addAmount(name, copper and GetMoneyString(copper, true) or ns.NO_VALUE, isTitle)
end

local function writeDetails()
  if not session then
    GameTooltip_SetTitle(GameTooltip, ns.NO_SESSION)
    if afterReset then
      GameTooltip_AddHighlightLine(GameTooltip, afterReset)
    end
    if reader.onlyCoins then -- so that the player knows it before Start, as in the large form
      GameTooltip_AddHighlightLine(GameTooltip, ONLY_COINS)
    end
    return
  end

  local coinsAmount, itemsAmount, total, second = getAmounts()
  addMoney(TOTAL, total, true)
  if showsSecond then
    addMoney(ns.AUCTION, second)
  end
  addMoney(COINS, coinsAmount)
  addMoney(ITEMS, itemsAmount)
  local notes = getNotes(GetTime())
  notes[#notes + 1] = getItemsNote(showsLoading) -- may be nil
  ns.addNotes(notes)
  if showsSecond then
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
    ns.addAuctionNote()
  end
end

-- Opening, closing and changed settings

local function measureAndDraw()
  if tracker:IsVisible() then
    showsSecond = ns.hasSecondValue()
    layOut()
    draw()
  end
end

ns.toggleTracker, ns.switchTracker, measureInPlace = ns.connectWindow(tracker, measureAndDraw, writeDetails, stop)
CVarCallbackRegistry:RegisterCallback("colorblindMode", measureAndDraw, tracker)

-- For the line in the chat after a login, the entry at the minimap, the menu of the price row and the options page.
-- Never goes by what was drawn last, because a closed window draws nothing.
-- Returns { isOff, isOpen, hasSession, isPaused }, with a session also number, seconds and notes. isOff: whether the
-- tracker is switched off. number: gold per hour as a text, nil for "--". notes: a list of what it leaves out.
function ns.getGoldStatus()
  local status = { isOff = ns.isOff(tracker), isOpen = tracker:IsShown(), hasSession = session ~= nil }
  if session then
    local now = GetTime()
    local perHour = ns.getPerHour(session, now)
    status.isPaused = session.runningSince == nil
    status.number = perHour and GetMoneyString(perHour, true)
    status.seconds = ns.getSeconds(session, now)
    status.notes = { getItemsNote(next(session.waiting) ~= nil) } -- empty for nil
    if session.isIncomplete then
      table.insert(status.notes, 1, INCOMPLETE)
    end
  end
  return status
end

-- The saved session

-- A damaged session counts as none instead of raising an error. One from v0.0.1-alpha is not damaged: it only has no
-- startedAt and no zone. One from v0.0.7-alpha or before has no zones, inZone and zonedSeconds, and one from
-- v0.0.14-alpha or before no lines, no second value and none of their marks, and one from v0.0.17-alpha or before no
-- dungeon: never ask for them here, or the update would lose the session. ns.reopenLines and ns.reopenSession see to
-- damaged ones.
local function isUsable(saved)
  if type(saved) ~= "table" or type(saved.waiting) ~= "table" then return false end
  for link, count in pairs(saved.waiting) do
    if type(link) ~= "string" or type(count) ~= "number" then return false end
  end
  return type(saved.activeSeconds) == "number" and type(saved.coins) == "number" and type(saved.items) == "number"
end

-- Returns whether there is a session that reopenLines has to go over.
local function openSaved(isLogin, isReload)
  -- Any other loading screen: the session just goes on.
  if not isLogin and not isReload then return false end

  local saved = BaggregateCharacterDB.session
  if isUsable(saved) then
    ns.reopenSession(saved, GetTime(), isReload)
    session = saved
    listen()
  end
  ns.openAsLeft(tracker, "trackerWindow", session ~= nil)
  if ns.isOff(tracker) then
    stop() -- v0.0.5-alpha does not know the switch and may have left the session running
  end
  return session ~= nil
end

-- The lines of the saved session, and only then the prices that have arrived meanwhile, because the lines have to be
-- as they were saved. Comes after the window and the events, so that an error in a line costs neither of them, nor what
-- is looted from now on. An item that is not counted here goes on waiting.
local function reopenLines()
  ns.reopenLines(session)
  -- Not countWaiting: the window is open already, and nothing may light up.
  ns.countWaiting(session, ns.getVendorPrice, getSecondPrice)
  listen()
  measureAndDraw()
end

-- PLAYER_ENTERING_WORLD comes after ADDON_LOADED, so UI.lua has seen to the saved table by then.
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LOGOUT") -- also before a reload
eventFrame:SetScript("OnEvent", function(_, event, ...)
  if event == "PLAYER_ENTERING_WORLD" then
    local isReopened = openSaved(...)
    ns.askZoneAgain(followZone) -- before the lines: should they fail, the zone still comes a second later
    if isReopened then
      reopenLines()
    end
    followZone() -- after the lines, because another dungeon saves the session with them
  elseif event == "ZONE_CHANGED_NEW_AREA" then
    ns.askZoneAgain(followZone)
    followZone()
  elseif event == "PLAYER_LEAVING_WORLD" then -- the time of a loading screen belongs to no zone
    ns.enterZone(session, GetTime())
  elseif event == "PLAYER_LOGOUT" then
    if session then
      ns.closeSession(session, GetTime())
    end
  elseif event == "GET_ITEM_INFO_RECEIVED" then
    local itemID, success = ...
    if success and isWaitingFor(itemID) then -- not for every item that another addon asks for
      queueCount()
    end
  else
    onLootMessage(event, ...)
  end
end)

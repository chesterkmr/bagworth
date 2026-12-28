-- The XP window: the XP per hour of a session that the player starts, pauses and resets, where that XP came from, and
-- how long the next level will take.
-- Keeps and draws the XP session of this character, takes the readings of the game's XP bar and listens to the messages
-- that name the source of XP. Earnings.lua reads them and does the counting, and the parts that look as in the other
-- windows come from UI.lua. Reset saves the session to the XP history, and so does another dungeon, where a new one
-- begins, at once or, if the session is paused, with a click. A button opens that history.

local _, ns = ...
local sizes = ns.sizes

-- Sizes in UI units. Only what the other windows do not have; the rest is in UI.lua.
local GAP_ABOVE_SOURCES = 8
local WORD_PADDING = 12 -- added to the width of the word in the bar
local STRIP_HEIGHT = 5
local STRIP_LOWER = (sizes.BAR_HEIGHT - STRIP_HEIGHT) / 2 -- than the middle, so that it lies on the bottom of the bar
local LINE_WIDTH, LINE_COUNT = 3, 9 -- one line at every tenth of the level
local MARK_WIDTH, MARK_HEIGHT = 10, 14
local MIN_MARKED, MAX_MARKED = 0.01, 0.99 -- parts of the level. The mark does not fit on the very ends of the bar.
local DARK = 0.5 -- brightness of the XP from before the session

local WIDEST_XP = 8888888 -- the widest amount there is room for
local MIN_HOURS_ALONE, MAX_HOURS = 100, 999 -- from the first on minutes are left out, above the second it says "more"

local TOO_LITTLE = "Not saved: under 1 XP per hour." -- the others are in ns.AFTER_RESET

local COLUMNS = { "value" }
local FILLING, RESTED_FILLING = "UI-HUD-ExperienceBar-Fill-Experience", "UI-HUD-ExperienceBar-Fill-Rested"

local readKill = ns.createKillReader(_G) -- the client keeps its texts there under their names

local window = ns.createSessionWindow("BaggregateXP", ns.XP_PER_HOUR)
local barBox = window.barBox

-- The bar shows the level. The parts from back to front: how far the rested XP reaches, all XP, the XP from before the
-- session.
local function createLevelBar(level)
  local bar = ns.createBar(barBox, level, RESTED_FILLING)
  bar:SetPoint("RIGHT", barBox, "RIGHT", -sizes.BAR_INSET, 0)
  bar.edge:Hide()
  return bar
end
local strip, bright, dark = createLevelBar(1), createLevelBar(2), createLevelBar(3)
local bars = { strip, bright, dark }
dark.edge:Show()
strip:SetHeight(STRIP_HEIGHT)
strip:SetPoint("LEFT", barBox, "LEFT", sizes.BAR_INSET, -STRIP_LOWER)
strip:SetPoint("RIGHT", barBox, "RIGHT", -sizes.BAR_INSET, -STRIP_LOWER)

local front = CreateFrame("Frame", nil, barBox) -- above all three
front:SetFrameLevel(barBox:GetFrameLevel() + #bars + 1)
front:SetAllPoints(barBox)
local lines = {}
for index = 1, LINE_COUNT do
  lines[index] = front:CreateTexture(nil, "BORDER")
  lines[index]:SetAtlas("ui-hud-experiencebar-divider")
  lines[index]:SetSize(LINE_WIDTH, sizes.BAR_HEIGHT)
end
local mark = front:CreateTexture(nil, "ARTWORK") -- hangs on the end of the strip, so that it glides with it
mark:SetAtlas("UI-HUD-ExperienceBar-Frame-Pip")
mark:SetSize(MARK_WIDTH, MARK_HEIGHT)
mark:SetPoint("CENTER", strip:GetStatusBarTexture(), "RIGHT", 0, STRIP_LOWER)
local word = front:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
word:SetPoint("CENTER", barBox, "CENTER", 0, 0)

-- Takes the place of the time in the small form.
local highestWord = window.smallBody:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
highestWord:SetPoint("CENTER", window.clockBox, "CENTER", 0, 0)
highestWord:SetText(GUILD_RECRUITMENT_MAXLEVEL)

-- A row without an icon. Its name takes the place of the icon.
local function createPlainRow(name)
  local row = ns.createRow(window, name, COLUMNS)
  row.border:Hide()
  row.name:SetPoint("LEFT", row.icon, "LEFT", 0, 0)
  return row
end
local levelRow, restedRow = createPlainRow(COVENANT_MISSIONS_XP_TO_LEVEL), createPlainRow(TUTORIAL_TITLE26)

-- One of the three parts of Total. key: the field of the session that holds its amount.
local function createSource(key, name)
  local source = { key = key, row = ns.createRow(window, name, COLUMNS) }
  source.row.border:SetVertexColor(ns.GRAY.r, ns.GRAY.g, ns.GRAY.b)
  source.flash = ns.createFade(ns.createStripFrame(source.row), sizes.STRIP_ALPHA) -- for when the amount grows
  return source
end
local kills = createSource("kills", QUICKBUTTON_NAME_KILLS) -- not KILLS, which means victories in German
kills.row.icon:SetTexture("Interface\\Icons\\INV_Misc_Bone_Skull_02")
local quests = createSource("quests", QUESTS_LABEL)
quests.row.icon:SetAtlas("QuestNormal")
local questBackground = quests.row:CreateTexture(nil, "BORDER") -- that sign is no full square
questBackground:SetColorTexture(0, 0, 0)
questBackground:SetAllPoints(quests.row.icon)
local other = createSource("other", OTHER)
other.row.icon:SetTexture("Interface\\Icons\\XP_Icon")
local sources = { kills, quests, other }

local totalRow = ns.createRow(window, TOTAL, COLUMNS)
totalRow.border:Hide()

local historyButton = ns.createSwitch(window, HISTORY)
historyButton:SetPoint("BOTTOMRIGHT", window.content, "BOTTOMRIGHT", 0, 0)

-- What the window says

-- amount: nil or false for "--".
local function formatXP(amount)
  return amount and BreakUpLargeNumbers(amount) or ns.NO_VALUE
end

local function formatHoursAndMinutes(hours, minutes)
  return HOURS_ABBR:format(hours) .. TIME_UNIT_DELIMITER .. MINUTES_ABBR:format(minutes)
end

-- Not SecondsToTime: it changes to days. minutes: full ones, nil or false for "--".
function ns.formatMinutes(minutes)
  if not minutes then return ns.NO_VALUE end
  if minutes == 0 then return LESS_THAN_ONE_MINUTE end
  local hours, rest = math.floor(minutes / 60), minutes % 60
  if hours == 0 then return MINUTES_ABBR:format(rest) end
  if hours > MAX_HOURS then return "> " .. HOURS_ABBR:format(MAX_HOURS) end
  if hours >= MIN_HOURS_ALONE or rest == 0 then return HOURS_ABBR:format(hours) end
  return formatHoursAndMinutes(hours, rest)
end

-- Nil without a session. A saved one is put here only after ns.reopenSession, because until then its time is measured
-- with the clock of the last login.
local session

-- Measuring

-- Measures every text the window can show, whether shown or not, so that no state and no amount changes its size. Only
-- a session of 100 hours or more makes it wider.
local function layOut()
  ns.fitTexts(window)
  word:SetFontHeight(ns.getTitleHeight())
  highestWord:SetFontHeight(ns.getTitleHeight())
  ns.fitButton(window.mainButton)
  ns.fitButton(window.resetButton)
  ns.fitButton(historyButton)

  local widths = ns.measureColumns(totalRow)
  widths.name = math.max(
    ns.measureWidest(totalRow.name, { QUICKBUTTON_NAME_KILLS, QUESTS_LABEL, OTHER, TOTAL }),
    ns.measureWidest(totalRow.name, { COVENANT_MISSIONS_XP_TO_LEVEL, TUTORIAL_TITLE26 })
      - sizes.ICON_SIZE - sizes.GAP_BEFORE_NAME -- these two begin that much further left
  )
  widths.value = ns.measureWidest(totalRow.value, {
    formatHoursAndMinutes(sizes.WIDEST_TWO_DIGITS, sizes.WIDEST_TWO_DIGITS), formatXP(WIDEST_XP),
  })
  widths.content = math.max(
    widths.content,
    ns.getRowWidth(totalRow, widths),
    window.mainButton:GetWidth() + sizes.GAP_BETWEEN_BUTTONS + window.resetButton:GetWidth()
      + sizes.GAP_BEFORE_HISTORY + historyButton:GetWidth(),
    ns.measureWidest(window.note, {
      ns.START_SAVES, ns.LAST_SAVED, ns.FIRST_MINUTE,
      ns.AFTER_RESET.saved, ns.AFTER_RESET.tooShort, ns.AFTER_RESET.nothing, TOO_LITTLE,
    }),
    ns.measureWidest(word, { QUEUED_STATUS_SUSPENDED, GUILD_RECRUITMENT_MAXLEVEL }) + WORD_PADDING
  )

  local top = ns.layOutTop(window, widths, session, GetTime())
  local tenth = (barBox:GetWidth() - 2 * sizes.BAR_INSET) / (#lines + 1)
  for index, line in ipairs(lines) do
    line:SetPoint("CENTER", barBox, "LEFT", sizes.BAR_INSET + index * tenth, 0)
  end
  local plainHeight, sourceHeight = ns.getRowHeight(sizes.MIN_PLAIN_ROW_HEIGHT), ns.getRowHeight(sizes.MIN_ROW_HEIGHT)
  ns.placeRow(levelRow, widths, top, plainHeight)
  ns.placeRow(restedRow, widths, top + plainHeight, plainHeight)
  top = top + 2 * plainHeight + GAP_ABOVE_SOURCES
  for _, source in ipairs(sources) do
    ns.placeRow(source.row, widths, top, sourceHeight)
    top = top + sourceHeight
  end
  ns.layOutBottom(window, { totalRow }, widths, top)
end

-- Drawing. Only while the window is visible.

-- The note about what became of the last session, nil once the player presses Start. In no saved table, so it is gone
-- after a reload.
local afterReset
-- The note about what became of the last session, if this one has begun in another dungeon. In no saved table either.
local lastNote

-- What the last drawing went by: the tens of the counted seconds, and the maximum of the level. The amount that a row
-- shows is in the field shown of its source.
local shownTens, shownMax
local savesFirst = false -- whether a click on "Start" saves the paused session first, see isElsewhere

local isHighest = GameRulesUtil.IsPlayerAtEffectiveMaxLevel

local function isPaused()
  return session ~= nil and session.runningSince == nil
end

-- Returns every note about the session that applies now. The large form has room for the first one only, and nothing
-- else writes a note about a session there.
local function getNotes(now)
  local notes = {}
  if isHighest() then return notes end
  if savesFirst then
    table.insert(notes, ns.START_SAVES)
  elseif lastNote and ns.getSeconds(session, now) < ns.LAST_SAVED_SECONDS then
    table.insert(notes, lastNote)
  end
  if not ns.getXPPerHour(session, now) then
    table.insert(notes, ns.FIRST_MINUTE)
  end
  return notes
end

-- Whether an amount is larger than what its row shows.
local function hasGrown()
  for _, source in ipairs(sources) do
    if session and session[source.key] > source.shown then return true end
  end
  return false
end

-- Draws all that follows from the amounts at once, so that Total never lags behind. A row that has grown lights up.
-- Whoever wants it to stand still ends that afterwards.
local function drawAmounts(now)
  local perHour, exact
  if session then
    perHour, exact = ns.getXPPerHour(session, now)
  end
  ns.fitNumber(window, formatXP(perHour), window.numberRoom)
  local noteText = afterReset
  if session then
    noteText = getNotes(now)[1]
  end
  window.note:SetText(noteText or "")
  -- At the highest level the session still holds the reading of the level before.
  levelRow.value:SetText(ns.formatMinutes(session and not isHighest() and ns.getMinutesToLevel(session, exact)))

  for _, source in ipairs(sources) do
    local amount = session and session[source.key]
    if amount and source.shown and amount > source.shown then
      source.flash:Restart()
    end
    source.shown = amount
    source.row.value:SetText(formatXP(amount))
  end
  totalRow.value:SetText(formatXP(session and session.kills + session.quests + session.other))
end

-- share: of the level.
local function setBar(bar, share, brightness)
  bar:SetStatusBarColor(brightness, brightness, brightness)
  bar:SetValue(share, Enum.StatusBarInterpolation.ExponentialEaseOut)
  bar:SetShown(share > 0)
end

-- Draws all that follows from the last reading and from the rested XP. The bar glides to new values. Whoever wants it
-- to stand still ends that afterwards.
local function drawBar()
  local xp, xpMax, inLevel = UnitXP("player"), UnitXPMax("player"), 0
  if session then
    xp, xpMax, inLevel = session.xp, session.xpMax, session.inLevel
  end
  local rested = GetXPExhaustion() or 0
  restedRow.value:SetText(formatXP(not isHighest() and rested))

  local hasLevel = not isHighest() and xpMax > 0 -- it is 0 while the client does not know it
  if not hasLevel then
    xp, xpMax, inLevel, rested = 0, 1, 0, 0 -- leaves out every part
  end
  if xpMax ~= shownMax then -- a new level begins at the left end
    shownMax = xpMax
    for _, bar in ipairs(bars) do
      bar:SetValue(0)
    end
  end

  -- As on the game's own bar, the color tells whether rested XP is left. The mask stays on the texture.
  local filling = rested > 0 and RESTED_FILLING or FILLING
  bright:SetStatusBarTexture(filling)
  dark:SetStatusBarTexture(filling)
  local brightness = isPaused() and sizes.BAR_DARKENED or 1
  local reach = rested > 0 and math.min((xp + rested) / xpMax, 1) or 0
  setBar(strip, reach, brightness)
  setBar(bright, xp / xpMax, brightness)
  setBar(dark, (xp - inLevel) / xpMax, brightness * DARK)
  mark:SetVertexColor(brightness, brightness, brightness)
  mark:SetShown(reach > MIN_MARKED and reach < MAX_MARKED)
  for _, line in ipairs(lines) do
    line:SetShown(hasLevel)
  end
end

-- Runs every second. XP whose source no message has named in time gets into Other here.
local function drawTime()
  local now = GetTime()
  ns.settleXP(session, now)
  local tens = ns.drawClock(window, session, now, layOut)
  if tens ~= shownTens or hasGrown() then
    shownTens = tens
    drawAmounts(now)
  end
end

-- Returns whether the session is paused and ends where the character is now. Then a click on its button begins a new
-- one there. Never at the highest level. For a paused session also returns the place, as ns.getZone does.
local function isElsewhere(now)
  if not isPaused() then return false end
  local name, kind = ns.getZone()
  return not isHighest() and ns.isSplitAt(session, now, name, kind), name, kind
end

-- Draws all that changes when the session starts, stops or ends, in another dungeon, and at the highest level.
local function drawState()
  local now = GetTime()
  local startsNew = isElsewhere(now)
  savesFirst = startsNew and not ns.whyXPNotSaved(session, now)
  ns.drawSession(window, session, drawTime, startsNew, savesFirst and ns.START_SAVES or nil)
  local canStart = not isHighest()
  window.mainButton:SetEnabled(canStart)
  window.playButton:SetEnabled(canStart)
  highestWord:SetShown(not canStart)
  window.pausedWord:SetShown(canStart and isPaused())
  window.clock:SetShown(canStart or not window.state.isSmall)
  word:SetText(isHighest() and GUILD_RECRUITMENT_MAXLEVEL or isPaused() and QUEUED_STATUS_SUSPENDED or "")
  shownTens = ns.drawClock(window, session, now, layOut)
end

-- Sets everything, so that nothing is left over from the state before, no motion either.
local function draw()
  drawState()
  drawBar()
  drawAmounts(GetTime())
  for _, bar in ipairs(bars) do
    bar:SetToTargetValue()
  end
  for _, source in ipairs(sources) do
    source.flash:Stop()
  end
end

-- Counting the XP. It goes on while the window is closed, and the next opening draws it.

local eventFrame = CreateFrame("Frame")

-- Has to follow every start and stop of the session and every opening and closing of the window.
local function listen()
  local isRunning, isVisible = session ~= nil and session.runningSince ~= nil, window:IsVisible()
  ns.listen(eventFrame, {
    PLAYER_XP_UPDATE = isRunning or isVisible,
    PLAYER_LEVEL_CHANGED = isRunning or isVisible,
    CHAT_MSG_COMBAT_XP_GAIN = isRunning,
    QUEST_TURNED_IN = isRunning,
    ZONE_CHANGED_NEW_AREA = isRunning,
    PLAYER_LEAVING_WORLD = isRunning,
    UPDATE_EXHAUSTION = isVisible,
  })
end

local function takeReading()
  ns.readXP(session, GetTime(), UnitLevel("player"), UnitXP("player"), UnitXPMax("player"), isHighest())
end

-- For each of the three events about the bar.
local function follow()
  if session then
    takeReading()
    listen() -- at the highest level the session has stopped by itself
  end
  if not window:IsVisible() then return end

  drawBar()
  if hasGrown() or isPaused() then -- a pause has no tick that would bring the new time to the next level
    drawAmounts(GetTime())
  end
  if isHighest() then
    drawState()
  end
end

-- row: "kills" or "quests". If the XP was already waiting for its name, it gets into that row here.
local function nameXP(row, amount)
  local now = GetTime()
  ns.nameXP(session, now, row, amount)
  if window:IsVisible() and hasGrown() then
    drawAmounts(now)
  end
end

-- XP of any other message than one about a kill, also of a hidden one, ends up in Other, unless a finished quest names
-- it. Total is right either way.
local function onXPMessage(text)
  -- Before anything else touches the text: a hidden one must not even be compared.
  if issecretvalue(text) then return end
  local xp = readKill(text)
  if xp then
    nameXP("kills", xp)
  end
end

-- The end of a session

-- The only place that ends a session, for Reset and for another dungeon: saves it if there is something to save, and
-- puts the new one in its place. Until the entry is in the history, nothing has happened to the session, so an error
-- up to there does not lose it. After that nothing is left that can fail.
-- new: made before, nil for Reset
-- Returns the entry, or nil and the reason from ns.toXPEntry if nothing was saved.
local function finish(now, new)
  local entry, reason = ns.toXPEntry(session, now, GetServerTime(), UnitName("player"))
  if entry then
    ns.addEntry(BaggregateDB.xpHistory, entry)
  end
  session, BaggregateCharacterDB.xpSession = new, new
  return entry, reason
end

-- Another dungeon: ends the session as Reset does and begins a new one there. name, kind: from ns.getZone
-- isClick: true if the player has clicked "Start" in a paused session, left out at the door
local function split(now, name, kind, isClick)
  local level, xp, xpMax
  if isClick then -- XP from the pause counts in neither of the two, and the old one keeps its last level
    level, xp, xpMax = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
  elseif isHighest() then -- the session stops here by itself, and none can begin
    follow()
    return
  else
    -- From the last reading. The bar is not read here, because it can be ahead of what the events have told, also by
    -- half of a new level. Both sessions meet at that reading, and what has come since counts in the new one.
    level, xp, xpMax = session.level, session.xp, session.xpMax
  end
  local entry, reason = finish(now, ns.startXPSession(now, level, xp, xpMax, GetServerTime(), name, kind))
  afterReset, lastNote = nil, entry and ns.LAST_SAVED or ns.AFTER_RESET[reason] or TOO_LITTLE
  if isClick then
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
  end
  listen()
  if entry then
    ns.tellSplit("xp", name, isClick)
  end
  if window:IsVisible() then
    draw()
  end
  if entry then
    ns.showSavedXP(entry) -- last, so that an error in the history window cannot disturb the tracker
  end
end

-- For every moment in which the character may be somewhere else. It may come several times for one door, and also while
-- the game still tells the old place. While a session runs, that only makes the new one begin later: the old place is
-- its last dungeon, or none at all. A paused session stays as it is, but what its button does goes by the place, for
-- some seconds maybe by an old one (decision 4 of split-sessions-at-dungeons).
local function followZone()
  if not session then return end
  if isPaused() then
    if window:IsVisible() then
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

-- XP that still waits for its name goes to Other, and nothing that comes later is named any more.
local function pause(now)
  ns.settleXP(session)
  ns.pauseSession(session, now)
end

-- When the tracker is switched off. As Pause, but without a sound, and the window is not drawn, because it closes.
local function stop()
  if session and session.runningSince then
    pause(GetTime())
  end
  listen()
  ns.closeXPHistory() -- from XPHistory.lua. Its only way in is the button in this window.
end

-- What Start, Pause and Resume do, and the button of the small form. In a paused session it goes by where the character
-- is now, and not by the word on the button.
local function startOrPause()
  local now = GetTime()
  local isRunning = session and session.runningSince
  -- The client does not know the level yet. Without a reading now, the next one would also count XP from before the
  -- start or from the pause.
  if not isRunning and UnitXPMax("player") == 0 then return end

  if not session then
    session = ns.startXPSession(now, UnitLevel("player"), UnitXP("player"), UnitXPMax("player"),
      GetServerTime(), ns.getZone())
    BaggregateCharacterDB.xpSession = session
    afterReset, lastNote = nil, nil
  elseif isRunning then
    pause(now)
  else
    local startsNew, name, kind = isElsewhere(now)
    if startsNew then
      split(now, name, kind, true)
      return
    end
    takeReading() -- first, so that XP from the pause does not count
    session.level = UnitLevel("player") -- a paused session does not take it from the reading
    ns.resumeSession(session, now)
    ns.enterZone(session, now, name, kind) -- during a pause nothing was listened to
  end
  PlaySound(session.runningSince and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
    or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  listen()
  draw()
end
window.mainButton:SetScript("OnClick", startOrPause)
window.playButton:SetScript("OnClick", startOrPause)

window.resetButton:SetScript("OnClick", function()
  local entry, reason = finish(GetTime())
  afterReset = ns.AFTER_RESET[entry and "saved" or reason] or TOO_LITTLE
  PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  listen()
  draw()
  if entry then
    ns.showSavedXP(entry) -- last, so that an error in the history window cannot disturb the tracker
  end
end)

historyButton:SetScript("OnClick", function()
  ns.toggleXPHistory(window) -- from XPHistory.lua, which loads after this file
end)

function ns.setXPHistoryButton(isOpen)
  ns.setSwitch(historyButton, isOpen)
end

-- The tooltip of the small form. The rows are out of sight there, but as up to date as in the large one.

local function addRow(row, isTitle)
  ns.addAmount(row.name:GetText(), row.value:GetText(), isTitle)
end

local function writeDetails()
  local canLevel = not isHighest()
  if not session then
    GameTooltip_SetTitle(GameTooltip, canLevel and ns.NO_SESSION or GUILD_RECRUITMENT_MAXLEVEL)
    if afterReset then
      GameTooltip_AddHighlightLine(GameTooltip, afterReset)
    end
    if canLevel then
      addRow(restedRow)
    end
    return
  end

  if canLevel then
    addRow(levelRow, true)
    addRow(restedRow)
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
  end
  addRow(totalRow, not canLevel)
  for _, source in ipairs(sources) do
    addRow(source.row)
  end
  ns.addNotes(getNotes(GetTime()))
end

-- Opening, closing and changed settings

local function measureAndDraw()
  if not window:IsVisible() then return end
  if session then
    takeReading() -- while a paused session was out of sight, nothing was listened to
  end
  listen()
  layOut()
  draw()
end

-- Escape does not close the window, and colorblind mode changes nothing in it.
ns.toggleXP, ns.switchXP = ns.connectWindow(window, measureAndDraw, writeDetails, stop)
window:HookScript("OnHide", listen)

-- As ns.getGoldStatus. Also returns isHighest, but no notes.
function ns.getXPStatus()
  local status = {
    isOff = ns.isOff(window), isOpen = window:IsShown(), hasSession = session ~= nil, isPaused = isPaused(),
    isHighest = isHighest(),
  }
  if session then
    local now = GetTime()
    -- Behind a closed window no tick does this. It gets the time, so XP that a message may still name goes on waiting.
    ns.settleXP(session, now)
    local perHour = ns.getXPPerHour(session, now)
    status.number = perHour and formatXP(perHour)
    status.seconds = ns.getSeconds(session, now)
  end
  return status
end

-- The saved session

-- A damaged session counts as none instead of raising an error. unnamedSince may be missing, and so may startedAt,
-- zone, startLevel, zones, inZone and zonedSeconds, which v0.0.7-alpha did not know, and dungeon, which v0.0.17-alpha
-- did not know: never ask for them here, or the update would lose the session.
local function isUsable(saved)
  if type(saved) ~= "table" then return false end
  for _, name in ipairs({ "activeSeconds", "kills", "quests", "other", "inLevel", "level", "xp", "xpMax" }) do
    if type(saved[name]) ~= "number" then return false end
  end
  return true
end

local function openSaved(isLogin, isReload)
  -- Any other loading screen: the session just goes on.
  if not isLogin and not isReload then return end

  local saved = BaggregateCharacterDB.xpSession
  if isUsable(saved) then
    ns.reopenSession(saved, GetTime(), isReload)
    saved.unnamed, saved.named = 0, {} -- logout has settled both
    session = saved
    takeReading()
    ns.settleXP(session) -- XP that came during a reload: no message will name it any more
    listen()
  end
  ns.openAsLeft(window, "xpWindow", session ~= nil)
  if ns.isOff(window) then
    stop() -- v0.0.5-alpha does not know the switch and may have left the session running
  end
end

-- PLAYER_ENTERING_WORLD comes after ADDON_LOADED, so UI.lua has seen to the saved table by then.
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LOGOUT") -- also before a reload
eventFrame:SetScript("OnEvent", function(_, event, ...)
  if event == "PLAYER_ENTERING_WORLD" then
    openSaved(...)
    ns.askZoneAgain(followZone)
    followZone()
  elseif event == "ZONE_CHANGED_NEW_AREA" then
    ns.askZoneAgain(followZone)
    followZone()
  elseif event == "PLAYER_LEAVING_WORLD" then -- the time of a loading screen belongs to no zone
    ns.enterZone(session, GetTime())
  elseif event == "PLAYER_LOGOUT" then
    if session then
      ns.settleXP(session) -- without a reading: at this moment the client may say 0 XP
      ns.closeSession(session, GetTime())
    end
  elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
    onXPMessage(...)
  elseif event == "QUEST_TURNED_IN" then
    local _, xp = ...
    nameXP("quests", xp)
  else
    follow()
  end
end)

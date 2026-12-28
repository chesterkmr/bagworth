-- Run from the repo root: luajit tests/xp_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions, gives the character XP,
-- plays logging in and out, the clock, the way through several zones, the mouse and the Text Size, and looks at what
-- the XP window shows, what it saves and where it stands. Also at what tells about both trackers: the line in the chat
-- about paused sessions and the entry at the minimap. And at Reset Position, which moves every window. What the TOC
-- lets the game save is copied from one login to the next. The stand-ins stop the test at any global name they do not
-- have.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local SCREEN_WIDTH, SCREEN_HEIGHT = 1365, 768 -- as in the build sheet
local SIZE = "252 333" -- of the window, from the build sheet
-- 451 is from the build sheet. The widest part is the row with "To next level" and "88 Hr 88 Min".
local SIZE_AT_200 = 32 + 13 * 12 + 16 + 12 * 14 .. " 451"
local FIRST_CORNER = "16 550.5" -- 16 from the left, in the middle: 768 / 2 + 333 / 2
local LETTER_WIDTH = 0.5 -- of the height of the font

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

local FIRST_MINUTE = "Shown after one minute."
local SAVED, TOO_SHORT = "Saved to the history.", "Not saved: under one minute."
local NOTHING_COUNTED, TOO_LITTLE = "Not saved: nothing was counted.", "Not saved: under 1 XP per hour."
-- XP per hour, time, time to the next level, rested XP, Kills, Quests, Other, Total
local NOTHING = "-- | -- | -- | 0 | -- | -- | -- | --"
local BOTH_CLOSED = "[ ] Gold tracker, [ ] XP tracker, line, Options" -- the menu of the gear
local NO_SESSION = " |  | Start | no Reset" -- as game.words() says it

-- As game.listens() says it. The first: a session runs and the window is closed. The second: the window is open and no
-- session runs. With both, UPDATE_EXHAUSTION joins the first.
local RUNNING_EVENTS = "CHAT_MSG_COMBAT_XP_GAIN PLAYER_LEVEL_CHANGED PLAYER_XP_UPDATE QUEST_TURNED_IN"
local VISIBLE_EVENTS = "PLAYER_LEVEL_CHANGED PLAYER_XP_UPDATE UPDATE_EXHAUSTION"

local KILL = "Young Wolf dies, you gain 50 experience."

-- Stands for a text that the game hides from addons.
local HIDDEN = setmetatable({}, { __index = function() error("the addon looks into a hidden message", 2) end })

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function expectSameTable(name, before, after)
  if type(before) ~= "table" then return expectEqual(name, after, before) end
  for key, value in pairs(before) do expectSameTable(name .. "." .. key, value, after[key]) end
  for key in pairs(after) do assert(before[key] ~= nil, name .. "." .. key .. " is new") end
end

-- What the game writes to the disk and reads again: other tables with the same values.
local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = copy(member) end
  return result
end

-- A paused session of an hour with 6,000 XP, of which 300 are from this level. fields: those that differ.
local function newSession(fields)
  local session = {
    activeSeconds = 3600, kills = 4000, quests = 1500, other = 500, inLevel = 300, level = 20, xp = 500, xpMax = 1000,
    unnamed = 0, named = {},
  }
  for name, value in pairs(fields or {}) do session[name] = value end
  return session
end

-- One text of ours that counts as 600 wide in every font, nil for none.
local wideText

-- As the client shows it: of the words in a grammar code only one is left.
local function resolve(text) return (text:gsub("|4(.-):.-;", "%1")) end

-- saved: { character, account }, the two saved tables, what game.places returned, if windows were dragged, scale, the
-- game's Text Size, 1 if left out, and zone and instance, where the character is, Duskwood if left out.
-- arrival: "login", also if left out, or "reload".
-- fields: what differs from a character of level 20 with 200 of 1,000 XP. texts: texts of the client that differ.
local function newGame(saved, arrival, fields, texts)
  local game = { sounds = {}, chat = {}, scale = saved and saved.scale or 1, texts = 0 }
  game.player, game.serverTime = "Anna", 5000 -- a test can change them at any time, and where the character is
  game.zone, game.instance = saved and saved.zone or "Duskwood", saved and saved.instance
  local now = 1000
  local function getTime() return now end
  local after, callBack = standIns.newAfter(getTime)
  local tickers, callbacks = {}, {}

  local xpGlobals, character = standIns.newXPGlobals()
  for name, value in pairs(fields or {}) do character[name] = value end

  -- Our own frames, with sizes, places and texts that can be measured

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(SCREEN_WIDTH, SCREEN_HEIGHT)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)

  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  function Own:GetStringHeight() return (getLineHeight(self)) end
  function Own:GetUnboundedStringWidthForText(text)
    return text == wideText and 600 or #resolve(text) * self:GetStringHeight() * LETTER_WIDTH
  end
  local setText = Own.SetText
  function Own:SetText(text)
    game.texts = game.texts + 1
    setText(self, text)
  end
  function Own:SetAtlas(atlas) self.atlas = atlas end
  function Own:SetEnabled(enabled) self.isDisabled = not enabled end

  -- A bar keeps its texture, and with it the mask, when it gets another atlas.
  function Own:GetStatusBarTexture()
    self.filling = self.filling or self:CreateTexture()
    return self.filling
  end
  function Own:SetStatusBarTexture(atlas) self:GetStatusBarTexture().atlas = atlas end
  function Own:AddMaskTexture(mask) self.mask = mask end
  function Own:SetStatusBarColor(...) self.barColor = { ... } end

  -- Motion: a glide remembers where it began.
  function Own:SetValue(value, interpolation)
    if not interpolation then
      self.glidesFrom = nil
    elseif value ~= self.value then
      self.glidesFrom = self.value
    end
    self.value = value
  end
  function Own:SetToTargetValue() self.glidesFrom = nil end
  function Own:Restart() self.isRunning = true end
  function Own:Stop() self.isRunning = false end

  local function registerCallback(_, event, func, owner)
    callbacks[event] = callbacks[event] or {}
    callbacks[event][owner] = func
  end
  local function unregisterCallback(_, event, owner) callbacks[event][owner] = nil end
  local triggerEvent = standIns.newTrigger(callbacks)

  local function newTicker(seconds, callback)
    expectEqual("seconds between two ticks", seconds, 1)
    local ticker = {}
    tickers[ticker] = callback
    function ticker.Cancel() tickers[ticker] = nil end
    return ticker
  end

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    GetTime = getTime,
    issecretvalue = function(value) return value == HIDDEN end,
    C_Timer = { NewTicker = newTicker, After = after },
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) table.insert(game.chat, text) end,
    }),
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d",
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.scale end }),
    GetFontInfo = getFontInfo,
    EventRegistry = {
      RegisterCallback = registerCallback, UnregisterCallback = unregisterCallback, TriggerEvent = triggerEvent,
    },
    CVarCallbackRegistry = { RegisterCallback = registerCallback, UnregisterCallback = unregisterCallback },
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      AddOnRestrictionType = { Combat = 0 },
      ItemClass = { Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    C_Item = strict("C_Item", { GetItemClassInfo = standIns.getItemClassInfo }),
    START = "Start", RESET = "Reset", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",

    GetServerTime = function() return game.serverTime end, GetRealZoneText = function() return game.zone end,
    UnitName = function(unit)
      expectEqual("whose name", unit, "player")
      return game.player
    end,

    -- Only for the gold tracker and the price row
    GetMoneyString = function(copper) return copper .. "c" end, COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    ITEMS = "Items", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = "Retrieving item information",
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", {
      IsVisible = function() return false end, GetLeft = doNothing, GetTop = doNothing,
    }),
    ContainerFrame1 = standIns.newBagWindow("backpack", { IsVisible = function() return false end }),
    NUM_CONTAINER_FRAMES = 0,
    NORMAL_FONT_COLOR = gold, ColorManager = {
      GetColorDataForItemQuality = function() return gold end,
      GetColorDataForBagItemQuality = function() return gold end, GetAtlasDataForNewItemQuality = doNothing,
    },
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    hooksecurefunc = doNothing,
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  for name, value in pairs(standIns.newHistoryGlobals(createFrame, game)) do globals[name] = value end
  for name, value in pairs(standIns.newOptionsGlobals(game, createFrame, uiParent)) do globals[name] = value end
  local rowGlobals, menu = standIns.newRowGlobals(game, createFrame, uiParent)
  for name, value in pairs(rowGlobals) do globals[name] = value end
  for name, value in pairs(standIns.newButtonGlobals(game)) do globals[name] = value end
  for name, value in pairs((standIns.newSignGlobals())) do globals[name] = value end
  for name, value in pairs(xpGlobals) do globals[name] = value end
  for name, value in pairs(tooltipGlobals) do globals[name] = value end
  for name, text in pairs(standIns.texts.English) do globals[name] = text end
  for name, text in pairs(texts or {}) do globals[name] = text end

  -- Loading. The saved tables are there only when the files have run, and nothing may ask for them before.

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = {
    startBagWatch = function(_, callback) callback({}) end, stopBagWatch = doNothing,
    getVendorPrice = function() return game.price end, -- of every item, nil while it is loading
  }
  standIns.loadFiles(game, toc, environment, ns, "Bags.lua")

  function game.fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end

  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  globals.BaggregateDB = copy(saved and saved.account)
  globals.BaggregateCharacterDB = copy(saved and saved.character)
  game.fire("ADDON_LOADED", "Baggregate")
  local window, tracker = game.BaggregateXP, game.BaggregateTracker
  for name, place in pairs(saved and saved.places or {}) do -- the client does this before the first loading screen ends
    game[name].isPlaced = true
    game[name].points = { TOPLEFT = {
      relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = place[1], y = place[2],
    } }
  end
  game.fire("PLAYER_ENTERING_WORLD", arrival ~= "reload", arrival == "reload")

  -- Logout or reload. Returns what the game has saved. The client already says 0 XP then.
  function game.leave()
    character.xp = 0
    game.fire("PLAYER_LEAVING_WORLD")
    game.fire("PLAYER_LOGOUT")
    return {
      account = toc.account.BaggregateDB and copy(globals.BaggregateDB),
      character = toc.character.BaggregateCharacterDB and copy(globals.BaggregateCharacterDB),
    }
  end
  -- Left and upper edge of each window that was dragged. The client keeps them from one login to the next.
  function game.places()
    local places = {}
    for _, frame in ipairs({ "BaggregateXP", "BaggregateTracker", "BaggregateHistory" }) do
      if game[frame]:IsUserPlaced() then places[frame] = { game[frame]:GetLeft(), game[frame]:GetTop() } end
    end
    return places
  end
  function game.session() return globals.BaggregateCharacterDB.xpSession end
  -- name: "xpWindow", also if left out, or "trackerWindow"
  function game.savedWindow(name) return standIns.listFields(globals.BaggregateCharacterDB[name or "xpWindow"]) end
  function game.history() return globals.BaggregateDB.history end
  function game.xpEntries() return globals.BaggregateDB.xpHistory end
  -- The zones of the saved XP session that was started last
  function game.savedZones() return standIns.listZones(game.xpEntries()[1].zones) end
  -- All sessions in words, the first one first: zone, seconds, amount. Behind "|" the one that has not ended, with the
  -- zone where it has begun. isGold: true for those of the gold tracker
  function game.sessions(isGold)
    local entries, session, status = game.xpEntries(), game.session(), ns.getXPStatus()
    if isGold then
      entries, session, status = game.history(), globals.BaggregateCharacterDB.session, ns.getGoldStatus()
    end
    local function getAmount(from)
      if isGold then return from.copper or from.coins + from.items end
      return from.kills + from.quests + from.other
    end
    local lines = {}
    for _, entry in ipairs(entries) do
      table.insert(lines, 1, ("%s %g %d"):format(tostring(entry.zone), entry.seconds, getAmount(entry)))
    end
    local text = table.concat(lines, ", ")
    if not session then return text end
    return ("%s | %s %g %d%s"):format(text, tostring(session.zone), status.seconds, getAmount(session),
      status.isPaused and " paused" or "")
  end
  game.tellSplit = ns.tellSplit
  -- The saved XP sessions in words: start, zone, character, seconds, Kills/Quests/Other, first and last level
  function game.xpHistory()
    local entries = {}
    for _, entry in ipairs(game.xpEntries()) do
      table.insert(entries, ("%d %s %s %g %d/%d/%d %s-%d"):format(
        entry.startedAt, tostring(entry.zone), entry.character, entry.seconds, entry.kills, entry.quests, entry.other,
        tostring(entry.startLevel), entry.level))
    end
    return table.concat(entries, ", ")
  end

  -- Time

  function game.pass(seconds)
    now = now + seconds
    callBack()
    if seconds < 1 then return end -- longer than any motion
    for _, object in ipairs(created) do object.isRunning, object.glidesFrom = false, nil end
  end
  standIns.addTravel(game, created)
  function game.tick()
    for _, callback in pairs(copy(tickers)) do callback() end
  end
  function game.wait(seconds)
    for _ = 1, seconds do
      game.pass(1)
      game.tick()
    end
  end
  function game.countTickers()
    local count = 0
    for _ in pairs(tickers) do count = count + 1 end
    return count
  end

  -- The character

  -- Changes what the game knows about the character, and tells the addon.
  function game.change(event, changed)
    for name, value in pairs(changed) do character[name] = value end
    game.fire(event, "player")
  end
  function game.gain(xp) game.change("PLAYER_XP_UPDATE", { xp = character.xp + xp }) end
  -- In the order that the design records: level, XP and maximum change together, and the XP event comes twice.
  function game.reachLevel(xp, xpMax)
    game.change("PLAYER_LEVEL_CHANGED", { level = character.level + 1, xp = xp, xpMax = xpMax })
    game.fire("PLAYER_XP_UPDATE", "player")
    game.fire("PLAYER_XP_UPDATE", "player")
  end
  -- What the client says about XP. The bar moves on its own.
  function game.say(text) game.fire("CHAT_MSG_COMBAT_XP_GAIN", text) end
  function game.turnIn(xp) game.fire("QUEST_TURNED_IN", 33, xp, 0) end
  function game.rest(rested)
    character.rested = rested
    game.fire("UPDATE_EXHAUSTION")
  end

  -- What the XP window listens to beyond logging in and out
  function game.listens()
    local events = {}
    for _, frame in ipairs(created) do
      local isOfLeftovers = frame.events.QUEST_PROGRESS -- Leftovers.lua hears of finished quests all the time
      for event in pairs(isOfLeftovers and {} or frame.events) do
        if (RUNNING_EVENTS .. VISIBLE_EVENTS):find(event, 1, true) then table.insert(events, event) end
      end
    end
    table.sort(events)
    return table.concat(events, " ")
  end

  -- The player

  local function find(what, accepts)
    for _, object in ipairs(created) do
      if accepts(object) then return object end
    end
    error("there is no " .. what)
  end
  local function buttonWith(word, parent)
    return find("button " .. word, function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == word
        and object.parent == (parent.body or parent.content)
    end)
  end

  -- frame: the window with the button, the XP window if left out.
  function game.press(word, frame)
    local button = buttonWith(word, frame or window)
    assert(button:IsVisible() and not button.isDisabled, word .. " cannot be pressed")
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton", false)
  end
  -- frame: as for press.
  function game.clickArrow(action, frame) standIns.clickArrow(frame or window, action) end
  function game.clickPlay() standIns.clickPlay(window) end
  function game.close()
    window.closeButton.scripts.OnClick(window.closeButton, "LeftButton", false)
  end
  -- The mouse on Reset. A disabled button does not notice that it comes. frame: as for press.
  function game.pointAtReset(frame)
    local button = (frame or window).resetButton
    if not button.isDisabled then button.scripts.OnEnter(button, true) end
  end
  function game.pointAway(frame)
    local button = (frame or window).resetButton
    button.scripts.OnLeave(button, true)
  end
  local moveMouse = standIns.newMouse()
  -- part: "window", "X", "play" or, as standIns.clickArrow has it, the word of the arrow. Nothing: away from all.
  -- frame: as for press.
  function game.pointAt(part, frame)
    frame = frame or window
    local parts = { window = frame, X = frame.closeButton, play = frame.playButton }
    moveMouse(part and (parts[part] or frame.sizeButton[part .. "Button"]))
  end
  game.takeTooltip, game.updateTooltip = tooltip.take, tooltip.update
  function game.tooltip() return resolve(tooltip.read()) end
  -- How large the client tells the tooltip, whatever is in it
  function game.sizeTooltip(width, height) tooltip.width, tooltip.height = width, height end
  -- Where the player sees it: its left, right, upper and lower edge on the screen
  function game.seeTooltip() return tooltip.see(edgesOf, uiParent) end
  function game.type(text) slashCommands.BAGGREGATE(text) end
  function game.toggleSilently() ns.toggleXP(true) end -- as the menu of the price row does

  -- The menu of the gear on the price row, such as "[x] Gold tracker, [ ] XP tracker, line, Options". With both
  -- trackers switched off there is none, and the click opens the page in the options. Without a sound
  function game.readMenu()
    assert(ns.priceRow.gear:IsVisible(), "the price row is closed")
    local sounds = game.sounds
    game.sounds = {}
    ns.priceRow.gear.pressByGame()
    local text = menu.isOpen() and menu.read() or game.options.isOpen() and "the options"
    if menu.isOpen() then menu.close() else game.options.close() end
    game.sounds = sounds
    return text
  end
  -- Clicks the gear, then this entry, and then somewhere else, which closes the menu.
  function game.clickInMenu(text)
    assert(ns.priceRow.gear:IsVisible(), "the price row is closed")
    ns.priceRow.gear.pressByGame()
    menu.click(text)
    menu.close()
  end

  -- The entry in the game's list at the minimap. Its functions get what the game gives them:
  -- Blizzard_Minimap/Mainline/AddonCompartment.lua:110-146. The line of the list stops the test when the addon sets a
  -- field of it or calls anything of it.
  -- game.lineRight: its right edge, in units of its own scale, which is game.lineScale.
  game.lineRight, game.lineScale = 1300, 1
  local entryLine = strict("line of the list", {
    IsVisible = function() return true end, UpdateTooltip = false,
    GetLeft = function() return game.lineRight - 150 end, GetRight = function() return game.lineRight end,
    GetTop = function() return 600 end, GetBottom = function() return 580 end,
    GetEffectiveScale = function() return game.lineScale end,
  })
  function game.pointAtEntry() environment[toc.entry.enter]("Baggregate", entryLine) end
  function game.leaveEntry() environment[toc.entry.leave]("Baggregate", entryLine) end
  -- Without closing the list, after which the game says that the mouse has left the line.
  function game.clickEntry(mouseButton) environment[toc.entry.click]("Baggregate", mouseButton) end
  function game.useLineAnew() -- in a menu of someone else, which gives it a tooltip
    globals.GameTooltip:SetOwner(entryLine, "ANCHOR_LEFT")
    globals.GameTooltip_SetTitle(globals.GameTooltip, "Another menu")
    globals.GameTooltip:Show()
  end
  function game.escape()
    for _, name in ipairs(specialFrames) do
      if game[name]:IsShown() then game[name]:Hide() end
    end
  end
  -- What the options page does with the switch of a tracker. It never makes a sound.
  -- word: "XP", also if left out, or "Gold"
  function game.switch(isOn, word)
    local sounds = #game.sounds
    ns[word == "Gold" and "switchTracker" or "switchXP"](isOn)
    expectEqual("sounds of the switch", #game.sounds, sounds)
  end
  -- What the options page does for Reset Position. No sound either, and nothing opens or closes.
  function game.resetPlaces()
    local function describe()
      local states = { #game.sounds }
      for _, frame in ipairs({ "BaggregatePriceRow", "BaggregateTracker", "BaggregateXP", "BaggregateHistory" }) do
        table.insert(states, frame .. " " .. tostring(game[frame]:IsShown()))
      end
      return table.concat(states, ", ")
    end
    local before = describe()
    ns.resetPlaces()
    expectEqual("sounds and open windows after the reset", describe(), before)
  end
  game.hasMovedWindow = ns.hasMovedWindow
  function game.showInterface(shown) uiParent:SetShown(shown) end

  -- When the mouse is released, the game picks the anchor. Here it is the lower right corner. frame: as for press.
  function game.drag(left, top, frame)
    frame = frame or window
    frame.scripts.OnDragStart(frame, frame.dragButton)
    assert(frame.isMoving and frame.dragButton == "LeftButton", "the window does not follow the mouse")
    frame.points = { BOTTOMRIGHT = {
      relativeTo = uiParent, relativePoint = "BOTTOMRIGHT",
      x = left + frame.width - SCREEN_WIDTH, y = top - frame.height,
    } }
    frame.scripts.OnDragStop(frame)
  end
  function game.setScale(scale)
    game.scale = scale
    triggerEvent(nil, "TextSizeManager.OnTextScaleUpdated", scale)
  end
  -- What the options page does with the Text Size of our windows. nil for the game's.
  function game.choose(textSize)
    globals.BaggregateDB.textSize = textSize
    ns.applyTextSize()
  end

  -- What the window shows

  local rows = {}
  for _, object in ipairs(created) do
    if object.value and object.parent == window.body then rows[object.name.text] = object end
  end
  local strip, bright, dark = unpack((function()
    local bars = {}
    for _, object in ipairs(created) do
      if object.edge and object.parent == window.barBox then table.insert(bars, object) end
    end
    return bars
  end)())
  local lines = {}
  for _, object in ipairs(created) do
    if object.atlas == "ui-hud-experiencebar-divider" then table.insert(lines, object) end
  end
  local mark = find("mark", function(object) return object.atlas == "UI-HUD-ExperienceBar-Frame-Pip" end)
  local word = find("word in the bar", function(object) return object.font == "GameFontHighlightOutline" end)
  game.rows = rows

  function game.isOpen() return window:IsVisible() end

  -- See NOTHING for the order.
  function game.values()
    assert(game.isOpen(), "the window is closed")
    assert(not window.smallBody:IsVisible(), "parts of the small form in the large one")
    local values = { window.number.text, window.clock.text }
    for _, name in ipairs({ "To next level", "Rested", "Kills", "Quests", "Other", "Total" }) do
      table.insert(values, resolve(rows[name].value.text))
    end
    return table.concat(values, " | ")
  end
  function game.timeToLevel() return resolve(rows["To next level"].value.text) end
  function game.amounts() return (game.values():match("[^|]+| [^|]+| [^|]+| [^|]+$")) end

  -- The note line, the word in the bar, the first button, and what else is on or off
  function game.words()
    local main = window.mainButton
    local words = { window.note.text, word.text, main.text .. (main.isDisabled and " disabled" or "") }
    if window.resetButton.isDisabled then table.insert(words, "no Reset") end
    if window.light:IsVisible() then table.insert(words, "light") end
    return table.concat(words, " | ")
  end

  function game.mainWord() return window.mainButton.text end

  -- The visible parts of the bar from back to front, each with its right end and its brightness
  function game.bar()
    local colors = {
      ["UI-HUD-ExperienceBar-Fill-Rested"] = "blue", ["UI-HUD-ExperienceBar-Fill-Experience"] = "purple",
    }
    local parts = {}
    for index, bar in ipairs({ strip, bright, dark }) do
      expectEqual("mask of a bar", bar.filling.mask, window.barBox.mask)
      expectEqual("edge of bar " .. index, bar.edge:IsShown(), bar == dark)
      if bar:IsVisible() then
        assert(bar.barColor[1] == bar.barColor[2] and bar.barColor[1] == bar.barColor[3], "a part of the bar is tinted")
        table.insert(parts, ("%s %s to %.2f at %g"):format(
          ({ "strip", "bright", "dark" })[index], colors[bar.filling.atlas], bar.value, bar.barColor[1]))
      end
    end
    if mark:IsVisible() then
      assert(strip:IsVisible(), "the mark without its strip")
      expectEqual("color of the mark", mark.tint, table.concat(strip.barColor, " "))
      table.insert(parts, "mark")
    end
    for _, line in ipairs(lines) do expectEqual("a line", line:IsVisible(), lines[1]:IsVisible()) end
    if not lines[1]:IsVisible() then table.insert(parts, "no lines") end
    return table.concat(parts, ", ")
  end

  -- The visible parts of the bar that glide, with where they come from, and the rows that light up
  function game.motion()
    local motions = {}
    for index, bar in ipairs({ strip, bright, dark }) do
      if bar.glidesFrom and bar:IsVisible() then
        table.insert(motions, ("%s from %.2f"):format(({ "strip", "bright", "dark" })[index], bar.glidesFrom))
      end
    end
    for _, object in ipairs(created) do
      if object.isRunning then
        local row = object.parent.parent
        table.insert(motions, row.name.text)
      end
    end
    return table.concat(motions, ", ")
  end

  -- See standIns.readSmall and standIns.measureSmall.
  function game.small() return standIns.readSmall(window, created) end
  function game.smallLayout() return standIns.measureSmall(window, edgesOf) end
  function game.showsClock() return window.clock:IsVisible() end
  function game.highestWord()
    return find("Max Level", function(object)
      return object.text == "Max Level" and object.parent == window.smallBody
    end)
  end

  -- Of the number, the time or "Paused": the left and the right end, from the left edge of the window, and how high its
  -- letters are
  function game.see(name)
    local left, right, height = standIns.seeSum(
      ({ number = window.number, clock = window.clock, paused = window.pausedWord })[name], edgesOf, getLineHeight)
    return left - window:GetLeft(), right - window:GetLeft(), height
  end

  function game.size() return window.width .. " " .. window.height end
  -- The left and the upper edge. frame: the XP window if left out.
  function game.corner(frame)
    frame = frame or window
    return ("%g %g"):format(frame:GetLeft(), frame:GetTop())
  end

  -- Of each part: left, top, width and height, from the upper left corner of the window
  function game.layout()
    local function measure(object)
      local left, right, top, bottom = edgesOf(object)
      return ("%g %g %g %g"):format(left - window:GetLeft(), window:GetTop() - top, right - left, top - bottom)
    end
    local parts = {}
    for _, object in ipairs({
      window.light, window.barBox, strip, bright, dark, lines[1], lines[9], rows["To next level"], rows.Rested,
      rows.Kills, rows.Quests, rows.Other, window.divider, rows.Total, window.mainButton, window.resetButton,
    }) do
      table.insert(parts, measure(object))
    end
    return table.concat(parts, ", ")
  end

  -- The parts of the build sheet that do not change
  function game.look()
    local anchor = mark.points.CENTER
    return {
      icons = table.concat({ rows.Kills.icon.file, rows.Quests.icon.atlas, rows.Other.icon.file }, " "),
      borders = table.concat({ rows.Kills.border.tint, rows.Quests.border.tint, rows.Other.border.tint }, ", "),
      fonts = table.concat({ word.font, rows.Rested.name.font, rows.Rested.value.font, window.number.font }, " "),
      lines = #lines .. " lines",
      mark = ("%d by %d, %s %+d"):format(mark.width, mark.height, anchor.relativePoint, anchor.y),
      markHangsOnStrip = anchor.relativeTo == strip.filling,
      nameLeft = rows.Rested.name:GetLeft() - window:GetLeft() .. " " .. rows.Kills.name:GetLeft() - window:GetLeft()
        .. " " .. rows.Total.name:GetLeft() - window:GetLeft(),
      valueRight = window:GetRight() - rows.Rested.value:GetRight() .. " "
        .. window:GetRight() - rows.Kills.value:GetRight() .. " " .. window:GetRight() - rows.Total.value:GetRight(),
      borderShown = table.concat({
        tostring(rows["To next level"].border:IsShown()), tostring(rows.Rested.border:IsShown()),
        tostring(rows.Kills.border:IsShown()), tostring(rows.Total.border:IsShown()),
      }, " "),
    }
  end

  game.tracker, game.escapeCloses = tracker, table.concat(specialFrames, " ")
  game.historyButton = buttonWith(globals.HISTORY, window)
  return game
end

local function expect(name, game, values, words, bar)
  expectEqual(name .. ", values", game.values(), values)
  if words then expectEqual(name .. ", words", game.words(), words) end
  if bar then expectEqual(name .. ", bar", game.bar(), bar) end
end

local function open(...)
  local game = newGame(...)
  if not game.isOpen() then game.type("xp") end
  return game
end
local function start(...)
  local game = open(...)
  game.press("Start")
  return game
end
-- Logs in with a session, so that the window opens by itself. fields: as for newSession. The character has the XP that
-- the session has seen last.
local function resume(fields, arrival, characterFields)
  local session = newSession(fields)
  local character = { level = session.level, xp = session.xp, xpMax = session.xpMax }
  for name, value in pairs(characterFields or {}) do character[name] = value end
  return newGame({ character = { xpSession = session } }, arrival or "login", character)
end

-- The states, one after the other

do
  local game = newGame(nil, "login", { rested = 600 })
  expectEqual("no session after login: open", game.isOpen(), false)
  game.type("xp")
  local rested = "strip blue to 0.80 at 1, bright blue to %s at 1, dark blue to %s at 0.5, mark"
  expect("no session", game, "-- | -- | -- | 600 | -- | -- | -- | --", NO_SESSION, rested:format("0.20", "0.20"))
  game.gain(50)
  expect("XP without a session", game, "-- | -- | -- | 600 | -- | -- | -- | --", NO_SESSION,
    "strip blue to 0.85 at 1, bright blue to 0.25 at 1, dark blue to 0.25 at 0.5, mark")
  expectEqual("the bar glides without a session too", game.motion(),
    "strip from 0.80, bright from 0.20, dark from 0.20")

  game.press("Start")
  expect("start", game, "-- | 00:00:00 | -- | 600 | 0 | 0 | 0 | 0", FIRST_MINUTE .. " |  | Pause | light")
  game.gain(100)
  game.wait(40)
  expect("first minute", game, "-- | 00:00:40 | -- | 600 | 0 | 0 | 100 | 100", FIRST_MINUTE .. " |  | Pause | light",
    "strip blue to 0.95 at 1, bright blue to 0.35 at 1, dark blue to 0.25 at 0.5, mark")
  game.press("Pause")
  expect("paused", game, "-- | 00:00:40 | -- | 600 | 0 | 0 | 100 | 100", FIRST_MINUTE .. " | Paused | Resume",
    "strip blue to 0.95 at 0.32, bright blue to 0.35 at 0.32, dark blue to 0.25 at 0.16, mark")
  game.pass(300)
  game.tick()
  expectEqual("time while paused", game.values(), "-- | 00:00:40 | -- | 600 | 0 | 0 | 100 | 100")
  game.press("Resume")
  game.wait(20)
  expect("the minute is full", game, "6,000 | 00:01:00 | 6 Min | 600 | 0 | 0 | 100 | 100", " |  | Pause | light")
  game.press("Reset")
  expect("reset while running", game, "-- | -- | -- | 600 | -- | -- | -- | --", SAVED .. NO_SESSION,
    "strip blue to 0.95 at 1, bright blue to 0.35 at 1, dark blue to 0.35 at 0.5, mark")
  expectEqual("sounds", table.concat(game.sounds, " "), "on on off on off")
  expectEqual("nothing is saved after reset", game.leave().character.xpSession, nil)
end

do
  local game = resume()
  expect("paused with XP", game, "6,000 | 01:00:00 | 5 Min | 0 | 4,000 | 1,500 | 500 | 6,000", " | Paused | Resume",
    "bright purple to 0.50 at 0.32, dark purple to 0.20 at 0.16")
  expectEqual("opening by itself has no sound", #game.sounds, 0)
  game.press("Reset")
  expect("reset while paused", game, NOTHING, SAVED .. NO_SESSION)
  game.press("Start")
  expect("a new session starts at zero", game, "-- | 00:00:00 | -- | 0 | 0 | 0 | 0 | 0",
    FIRST_MINUTE .. " |  | Pause | light", "bright purple to 0.50 at 1, dark purple to 0.50 at 0.5")
end

-- Until the client knows the level, Start and Resume do nothing. Pause always works.
do
  local game = open(nil, "login", { xp = 0, xpMax = 0 })
  game.press("Start")
  expect("no maximum yet", game, NOTHING, NO_SESSION, "no lines")
  expectEqual("no maximum yet, session", game.session(), nil)
  game.change("PLAYER_XP_UPDATE", { xp = 200, xpMax = 1000 })
  game.press("Start")
  game.gain(50)
  game.wait(1)
  expectEqual("started when the maximum was there", game.amounts(), " 0 | 0 | 50 | 50")

  game.change("PLAYER_XP_UPDATE", { xp = 0, xpMax = 0 })
  game.press("Pause")
  expectEqual("Pause without a maximum", game.words(), FIRST_MINUTE .. " | Paused | Resume")
end

do
  local game = resume(nil, "login", { xp = 0, xpMax = 0 })
  game.press("Resume")
  expectEqual("Resume without a maximum", game.words(), " | Paused | Resume")
  expectEqual("Resume without a maximum, sounds", #game.sounds, 0)
  game.change("PLAYER_XP_UPDATE", { xp = 800, xpMax = 1000 }) -- 300 of them from the pause
  game.press("Resume")
  game.gain(50)
  game.wait(1)
  expectEqual("resumed when the maximum was there", game.amounts(), " 4,000 | 1,500 | 550 | 6,050")
end

-- The words for the time to the next level, at 6,000 XP per hour

for missing, expected in pairs({
  [99] = "< 1 minute", [100] = "1 Min", [4000] = "40 Min", [5999] = "59 Min", [6000] = "1 Hr", [6500] = "1 Hr 5 Min",
  [12000] = "2 Hr", [599900] = "99 Hr 59 Min", [600000] = "100 Hr", [693000] = "115 Hr", [5999900] = "999 Hr",
  [6000000] = "> 999 Hr",
}) do
  expectEqual(missing .. " XP are missing", resume({ xpMax = 500 + missing }).timeToLevel(), expected)
end
-- 1,234 XP in 3,630 seconds are 1,223.8 per hour, shown as 1,220. With the shown number it would be 81 Hr 58 Min.
expectEqual("the time goes by the exact number", resume({
  activeSeconds = 3630, kills = 0, quests = 0, other = 1234, xpMax = 500 + 100000,
}).timeToLevel(), "81 Hr 42 Min")
expectEqual("time to the next level without XP", resume({ kills = 0, quests = 0, other = 0 }).values(),
  "0 | 01:00:00 | -- | 0 | 0 | 0 | 0 | 0")

-- Parts, sizes and places from the build sheet

do
  local game = start()
  expectEqual("size", game.size(), SIZE)
  -- Light, bar box, strip, all XP, XP from before, first and last line, both rows without an icon, three with one,
  -- divider, Total, buttons
  expectEqual("layout", game.layout(), "18 25 220 48, 14 70 228 29, 20 87 216 5, 20 77 216 15, 20 77 216 15,"
    .. " 40.1 77 3 15, 212.9 77 3 15, 12 113 232 24, 12 137 232 24, 12 169 232 28, 12 197 232 28, 12 225 232 28,"
    .. " 18 259 220 1, 12 261 232 24, 18 297 64 22, 90 297 58 22")
  local look = game.look()
  expectEqual("icons", look.icons,
    "Interface\\Icons\\INV_Misc_Bone_Skull_02 QuestNormal Interface\\Icons\\XP_Icon")
  expectEqual("borders", look.borders, "0.7 0.7 0.7, 0.7 0.7 0.7, 0.7 0.7 0.7")
  expectEqual("rows with a border", look.borderShown, "false false true false")
  expectEqual("fonts", look.fonts,
    "GameFontHighlightOutline BaggregateFontNormal BaggregateFontNumber NumberFontNormalLarge")
  expectEqual("lines", look.lines, "9 lines")
  expectEqual("mark", look.mark, "10 by 14, RIGHT +5")
  expectEqual("the mark hangs on the end of the strip", look.markHangsOnStrip, true)
  expectEqual("left ends of the names", look.nameLeft, "18 50 50")
  expectEqual("right ends of the values", look.valueRight, "14 14 14")

  game.setScale(2)
  expectEqual("size at 200%", game.size(), SIZE_AT_200)
  expectEqual("layout at 200%", game.layout(), "18 25 340 86, 14 108 348 29, 20 125 336 5, 20 115 336 15,"
    .. " 20 115 336 15, 52.1 115 3 15, 320.9 115 3 15, 12 161 352 36, 12 197 352 36, 12 241 352 36, 12 277 352 36,"
    .. " 12 313 352 36, 18 355 340 1, 12 357 352 36, 18 405 100 32, 126 405 88 32")
end

do
  local game = open()
  local size, places = game.size(), game.layout()
  local function expectSame(name)
    expectEqual("size " .. name, game.size(), size)
    expectEqual("places " .. name, game.layout(), places)
  end
  for _, button in ipairs({ "Start", "Pause", "Resume" }) do
    game.press(button)
    expectSame("after " .. button)
  end
  game.gain(100)
  game.wait(70)
  expectSame("after the first minute")
  game.session().other = 1234567
  game.wait(10)
  expectEqual("large amounts", game.amounts(), " 0 | 0 | 1,234,567 | 1,234,567")
  game.rest(1234567)
  expectSame("with large amounts")
  game.press("Reset")
  expectSame("after Reset")
  game.change("PLAYER_LEVEL_CHANGED", { level = 60 })
  expectSame("at the highest level")
end

-- In Chinese the small font is 15 high instead of 10.
do
  FONT_HEIGHTS.GameFontHighlightSmall = 15
  local game = open()
  expectEqual("height with a higher small font", game.BaggregateXP.height, 333 + 5)
  game.setScale(2)
  expectEqual("height with a higher small font at 200%", game.BaggregateXP.height, 451 + 10)
  FONT_HEIGHTS.GameFontHighlightSmall = 40
  expectEqual("width with a wide note", open().BaggregateXP.width, 32 + #NOTHING_COUNTED * 20) -- the longest one
  FONT_HEIGHTS.GameFontHighlightSmall = 10
end
for _, text in ipairs({ FIRST_MINUTE, SAVED, TOO_SHORT, NOTHING_COUNTED, TOO_LITTLE }) do
  wideText = text
  local game = open()
  expectEqual("width with a wide: " .. text, game.BaggregateXP.width, 32 + 600)
  game.clickArrow("Minimize")
  expectEqual("width of the small form with a wide: " .. text, game.BaggregateXP.width, 32 + 600)
end
wideText = nil

-- Each text of the client counts for the width, shown or not. 32: the edges of the window. A text has 100 letters.
for name, expected in pairs({
  START = 32 + (600 + 28) + 8 + (30 + 28) + 16 + (42 + 28), RESET = 32 + (36 + 28) + 8 + (600 + 28) + 16 + (42 + 28),
  HISTORY = 32 + (36 + 28) + 8 + (30 + 28) + 16 + (600 + 28),
  COVENANT_MISSIONS_XP_TO_LEVEL = 32 + 600 + 16 + 84, TUTORIAL_TITLE26 = 32 + 600 + 16 + 84,
  QUICKBUTTON_NAME_KILLS = 32 + 32 + 600 + 16 + 84, QUESTS_LABEL = 32 + 32 + 600 + 16 + 84,
  OTHER = 32 + 32 + 600 + 16 + 84, TOTAL = 32 + 32 + 600 + 16 + 84,
  QUEUED_STATUS_SUSPENDED = 32 + 56 + 2 * (8 + 600), -- in the small form, beside the time
  GUILD_RECRUITMENT_MAXLEVEL = 32 + 600 + 12,
}) do
  local game = newGame(nil, "login", nil, { [name] = ("x"):rep(100) })
  game.type("xp")
  expectEqual("width with a long " .. name, game.BaggregateXP.width, expected)
end
do
  local long = ("x"):rep(100)
  local game = open(nil, "login", nil, { COVENANT_MISSIONS_XP_TO_LEVEL = long, HOURS_ABBR = "%d", MINUTES_ABBR = "%d" })
  expectEqual("width with short times", game.BaggregateXP.width, 32 + 600 + 16 + #"8,888,888" * 7)
  game = open(nil, "login", nil, { QUEUED_STATUS_SUSPENDED = long })
  game.setScale(2)
  expectEqual("the word beside the time grows as the title does", game.BaggregateXP.width, 32 + 112 + 2 * (8 + 900))
  game = open(nil, "login", nil, { GUILD_RECRUITMENT_MAXLEVEL = long })
  game.setScale(2)
  expectEqual("the word in the bar grows as the title does", game.BaggregateXP.width, 32 + 900 + 12)
end

-- The three buttons. With long words they are the widest part: in every state, and in the small form too.
for words, width in pairs({
  [{ 5, 5, 7 }] = 252, [{ 20, 25, 30 }] = 32 + (120 + 28) + 8 + (150 + 28) + 16 + (180 + 28), -- letters of each
}) do
  local game = open(nil, "login", { level = 59 }, {
    START = ("s"):rep(words[1]), RESET = ("r"):rep(words[2]), HISTORY = ("h"):rep(words[3]),
  })
  local function readPlaces()
    local places = {}
    for _, button in ipairs({ game.BaggregateXP.mainButton, game.BaggregateXP.resetButton, game.historyButton }) do
      table.insert(places, ("%g to %g"):format(button:GetLeft() - 16, button:GetRight() - 16))
    end
    return table.concat(places, ", ")
  end
  local places = readPlaces()
  local gap = game.historyButton:GetLeft() - game.BaggregateXP.resetButton:GetRight()
  expectEqual("between Reset and History", gap, width == 252 and 20 or 16)
  expectEqual("the right end of History", places:match("%d+$"), tostring(width - 14))
  local function expectSame(name)
    expectEqual("width of the window, " .. name, game.BaggregateXP.width, width)
    expectEqual("places of the buttons, " .. name, readPlaces(), places)
    game.clickArrow("Minimize")
    expectEqual("width of the small form, " .. name, game.BaggregateXP.width, width)
    expectEqual("History in the small form, " .. name, game.historyButton:IsVisible(), false)
    game.clickArrow("Maximize")
  end
  expectSame("no session")
  for _, name in ipairs({ "start", "pause", "resume", "reset" }) do
    if name == "reset" then
      game.BaggregateXP.resetButton.scripts.OnClick()
    else
      game.BaggregateXP.mainButton.scripts.OnClick()
    end
    expectSame(name)
  end
  game.historyButton.scripts.OnClick()
  expectSame("history open")
  game.historyButton.scripts.OnClick()
  expectSame("history closed")
  game.reachLevel(0, 2000)
  expectSame("the highest level")
end

-- The bar

do
  local game = start()
  game.gain(300)
  expectEqual("part of this session", game.bar(), "bright purple to 0.50 at 1, dark purple to 0.20 at 0.5")
  expectEqual("the bar follows at once and glides", game.motion(), "bright from 0.20")
end

do
  local game = start(nil, "login", { xp = 900, rested = 90 })
  game.gain(50)
  game.wait(1)
  local before = "strip blue to 1.00 at 1, bright blue to 0.95 at 1, dark blue to 0.90 at 0.5"
  expectEqual("mark beyond 99%", game.bar(), before)
  game.pass(1)
  game.change("PLAYER_XP_UPDATE", { xp = 60 })
  expectEqual("new XP before its maximum, bar", game.bar(), before)
  expectEqual("new XP before its maximum, motion", game.motion(), "")
  game.reachLevel(60, 1250) -- not 1200: the strip would end at 0.125, which not every luajit rounds the same way
  expectEqual("new level", game.bar(), "strip blue to 0.12 at 1, bright blue to 0.05 at 1, mark")
  expectEqual("the bar starts anew", game.motion(), "strip from 0.00, bright from 0.00")
  game.wait(1)
  expectEqual("new level, amounts", game.amounts(), " 0 | 0 | 160 | 160")
end

do
  local game = resume(nil, "login", { rested = 100 })
  expect("before XP while paused", game, "6,000 | 01:00:00 | 5 Min | 100 | 4,000 | 1,500 | 500 | 6,000", nil,
    "strip blue to 0.60 at 0.32, bright blue to 0.50 at 0.32, dark blue to 0.20 at 0.16, mark")
  game.gain(100)
  expect("earned while paused", game, "6,000 | 01:00:00 | 4 Min | 100 | 4,000 | 1,500 | 500 | 6,000", nil,
    "strip blue to 0.70 at 0.32, bright blue to 0.60 at 0.32, dark blue to 0.30 at 0.16, mark")
  expectEqual("earned while paused, motion", game.motion(), "strip from 0.60, bright from 0.50, dark from 0.20")
end

do
  local game = start(nil, "login", { rested = 300 })
  game.gain(100)
  game.rest(200)
  expect("rested XP gets less", game, "-- | 00:00:00 | -- | 200 | 0 | 0 | 0 | 0", nil,
    "strip blue to 0.50 at 1, bright blue to 0.30 at 1, dark blue to 0.20 at 0.5, mark")
  game.rest(nil)
  expect("rested XP used up", game, "-- | 00:00:00 | -- | 0 | 0 | 0 | 0 | 0", nil,
    "bright purple to 0.30 at 1, dark purple to 0.20 at 0.5")
  game.rest(5000)
  expect("more rested XP than the level needs", game, "-- | 00:00:00 | -- | 5,000 | 0 | 0 | 0 | 0", nil,
    "strip blue to 1.00 at 1, bright blue to 0.30 at 1, dark blue to 0.20 at 0.5")
end

do
  local game = open(nil, "login", { xp = 0 })
  expectEqual("no XP in this level", game.bar(), "")
  game.rest(10)
  expect("resting", game, "-- | -- | -- | 10 | -- | -- | -- | --", nil, "strip blue to 0.01 at 1")
  game.rest(20)
  expect("resting goes on", game, "-- | -- | -- | 20 | -- | -- | -- | --", nil, "strip blue to 0.02 at 1, mark")
  game.rest(980)
  expectEqual("mark at 98%", game.bar(), "strip blue to 0.98 at 1, mark")
  game.rest(990)
  expectEqual("no mark at 99%", game.bar(), "strip blue to 0.99 at 1")
end

-- Earned while the window was closed

do
  local game = resume()
  game.close()
  expectEqual("listens to while closed and paused", game.listens(), "")
  game.gain(200)
  game.type("xp")
  expect("earned while closed and paused", game, "6,000 | 01:00:00 | 3 Min | 0 | 4,000 | 1,500 | 500 | 6,000", nil,
    "bright purple to 0.70 at 0.32, dark purple to 0.40 at 0.16")
  expectEqual("earned while closed and paused, motion", game.motion(), "")
  game.close()
  game.reachLevel(100, 2100)
  game.type("xp")
  expect("a new level while closed and paused", game, "6,000 | 01:00:00 | 20 Min | 0 | 4,000 | 1,500 | 500 | 6,000",
    nil, "bright purple to 0.05 at 0.32, dark purple to 0.05 at 0.16")
  game.press("Resume")
  game.gain(105)
  game.wait(1)
  expectEqual("after Resume only new XP counts", game.amounts(), " 4,000 | 1,500 | 605 | 6,105")
  expectEqual("after Resume only new XP is bright", game.bar(),
    "bright purple to 0.10 at 1, dark purple to 0.05 at 0.5")
end

do
  local game = open()
  game.close()
  game.gain(300)
  game.type("xp")
  expect("earned while closed without a session", game, NOTHING, NO_SESSION,
    "bright purple to 0.50 at 1, dark purple to 0.50 at 0.5")
  game.close()
  game.reachLevel(100, 2000)
  game.type("xp")
  expectEqual("a new level while closed without a session", game.bar(),
    "bright purple to 0.05 at 1, dark purple to 0.05 at 0.5")
end

-- XP without a name goes to Other

do
  local game = start()
  game.gain(60)
  expectEqual("XP waits for its name", game.amounts(), " 0 | 0 | 0 | 0")
  game.pass(0.4)
  game.tick()
  expectEqual("XP still waits", game.amounts(), " 0 | 0 | 0 | 0")
  game.pass(1)
  game.tick()
  expectEqual("XP in Other", game.amounts(), " 0 | 0 | 60 | 60")
  expectEqual("only the row that grew lights up", game.motion(), "Other")

  game.wait(8)
  expectEqual("XP switched off", game.values(), "-- | 00:00:09 | -- | 0 | 0 | 0 | 60 | 60")

  game.gain(10)
  game.pass(1.2)
  game.gain(10)
  expectEqual("the next XP brings what has waited", game.amounts(), " 0 | 0 | 70 | 70")
  expectEqual("the row that grew lights up", game.motion(), "bright from 0.27, Other")
  game.wait(1)

  game.close()
  local texts = game.texts
  game.gain(40)
  game.wait(2)
  game.gain(30)
  expectEqual("XP in Other while closed", game.session().other, 120)
  expectEqual("texts written while closed", game.texts, texts)
  game.wait(2)
  game.type("xp")
  expectEqual("XP in Other after opening", game.amounts(), " 0 | 0 | 150 | 150")
  expectEqual("nothing moves on opening", game.motion(), "")
end

do
  local game = start()
  game.gain(60)
  game.press("Pause")
  expectEqual("Pause while XP waits", game.amounts(), " 0 | 0 | 60 | 60")
  game.gain(40)
  game.change("nothing", { xp = 340 }) -- XP that no event has told of
  game.press("Resume")
  game.wait(10)
  expectEqual("nothing is added after Resume", game.amounts(), " 0 | 0 | 60 | 60")
  game.reachLevel(500, 3000)
  game.wait(1)
  expectEqual("the rest of the level and the new one", game.amounts(), " 0 | 0 | 1,220 | 1,220")
  game.press("Pause")
  game.reachLevel(700, 4000)
  game.press("Resume")
  game.wait(1)
  expectEqual("a new level while paused", game.amounts(), " 0 | 0 | 1,220 | 1,220")
end

-- Kills and quests. The first two as recorded in the client, see "Context" in openspec/changes/track-xp/design.md

do
  local game = start()
  local texts = game.texts
  game.say(KILL)
  expectEqual("texts written by a message whose XP is on its way", game.texts, texts)
  game.pass(0.42)
  game.gain(50)
  expectEqual("a kill", game.amounts(), " 50 | 0 | 0 | 50")
  expectEqual("a kill lights up its row", game.motion(), "bright from 0.20, Kills")

  game.pass(10)
  game.say(KILL)
  game.gain(50)
  game.fire("PLAYER_XP_UPDATE", "targettarget")
  expectEqual("a kill in the same frame", game.amounts(), " 100 | 0 | 0 | 100")

  game.pass(10)
  game.say("You gain 170 experience.")
  game.pass(0.05)
  game.fire("CHAT_MSG_SYSTEM", "Experience gained: 170.")
  game.turnIn(170)
  game.pass(0.14)
  game.gain(170)
  expectEqual("a quest", game.amounts(), " 100 | 170 | 0 | 270")
  expectEqual("a quest lights up its row", game.motion(), "bright from 0.30, Quests")

  game.pass(1)
  game.say("You gain 60 experience.")
  game.gain(60)
  expectEqual("a discovery waits for its name", game.amounts(), " 100 | 170 | 0 | 270")
  game.wait(1)
  expectEqual("a discovery right after a quest", game.amounts(), " 100 | 170 | 60 | 330")
  expectEqual("a discovery lights up its row", game.motion(), "Other")
end

do
  local game = start(nil, "login", { xp = 353, xpMax = 400 })
  game.say(KILL)
  game.fire("PLAYER_LEVEL_UP", 21)
  expectEqual("a kill for a new level, all values still old", game.amounts(), " 0 | 0 | 0 | 0")
  game.pass(0.33)
  game.reachLevel(3, 900)
  expectEqual("a kill for a new level", game.amounts(), " 50 | 0 | 0 | 50")
  expectEqual("a kill for a new level, motion", game.motion(), "bright from 0.00, Kills")
end

do
  local game = start()
  game.say("Young Wolf dies, you gain 98 experience. (+49 exp Rested bonus)")
  game.pass(0.25)
  game.gain(49)
  expectEqual("the first step of a rested bonus", game.amounts(), " 49 | 0 | 0 | 49")
  game.pass(0.25)
  game.gain(49)
  game.wait(2)
  expectEqual("the second step of a rested bonus", game.amounts(), " 98 | 0 | 0 | 98")

  game.say(KILL)
  game.turnIn(170)
  game.gain(220)
  expectEqual("a kill and a quest at once", game.amounts(), " 148 | 170 | 0 | 318")
  expectEqual("a kill and a quest light up both rows", game.motion(), "bright from 0.30, Kills, Quests")
end

do
  local game = start()
  for step, isQuest in ipairs({ false, true }) do
    game.gain(50)
    game.pass(0.25)
    game.tick()
    expectEqual("the bar moves before the message, step " .. step, game.amounts(),
      isQuest and " 50 | 0 | 0 | 50" or " 0 | 0 | 0 | 0")
    game.pass(0.25)
    if isQuest then game.turnIn(50) else game.say(KILL) end
    expectEqual("the message after the bar, step " .. step, game.amounts(),
      isQuest and " 50 | 50 | 0 | 100" or " 50 | 0 | 0 | 50")
    expectEqual("the message lights up its row, step " .. step, game.motion(),
      isQuest and "bright from 0.25, Quests" or "bright from 0.20, Kills")
    game.pass(1)
  end

  game.close()
  game.gain(50)
  local texts = game.texts
  game.say(KILL)
  expectEqual("the message after the bar while closed", game.session().kills, 100)
  expectEqual("texts written by a message while closed", game.texts, texts)
  game.type("xp")
  expectEqual("the message after the bar, opened again", game.amounts(), " 100 | 50 | 0 | 150")
  expectEqual("nothing lights up on opening after a kill", game.motion(), "")
end

do
  local game = start()
  game.gain(170)
  game.wait(60)
  game.turnIn(170)
  expectEqual("a quest reported too late", game.amounts(), " 0 | 0 | 170 | 170")
  expectEqual("a quest reported too late, motion", game.motion(), "")
end

for name, text in pairs({
  ["a hidden message"] = HIDDEN, ["an empty message"] = "", ["a message cut off"] = "Young Wolf dies, you gain 50",
  ["a message without its number"] = "Young Wolf dies, you gain experience.",
  ["a message in another language"] = "Kobold stirbt, Ihr bekommt 50 Erfahrung.",
}) do
  local game = start()
  game.say(text)
  game.gain(50)
  game.wait(2)
  expectEqual(name, game.amounts(), " 0 | 0 | 50 | 50")
end

for language, text in pairs({
  German = "Kobold stirbt, Ihr bekommt 1234 Erfahrung. (+617 Erf. Ausgeruht Bonus)",
  Russian = "Кобольд погибает, вы получаете 1234 очка опыта (Отдых: +617).",
  Korean = "코볼트가 죽었습니다. 1234의 경험치를 획득했습니다. (휴식 경험치 보너스 +617)",
}) do
  local game = start(nil, "login", { xpMax = 5000 }, standIns.texts[language])
  game.say(text)
  game.gain(1234)
  expectEqual("a kill in " .. language, game.amounts(), " 1,234 | 0 | 0 | 1,234")
end

do
  local game = open()
  local function earn()
    game.say(KILL)
    game.turnIn(50)
    game.gain(100)
  end
  earn()
  expect("a kill and a quest without a session", game, NOTHING, NO_SESSION)
  game.press("Start")
  game.press("Pause")
  earn()
  expectEqual("a kill and a quest while paused", game.amounts(), " 0 | 0 | 0 | 0")
  game.press("Resume")
  game.gain(10)
  game.wait(1)
  expectEqual("messages from the pause name nothing after Resume", game.amounts(), " 0 | 0 | 10 | 10")
end

-- The clock and the tens of XP per hour

do
  local game = resume({
    activeSeconds = 100, runningSince = 7, kills = 0, quests = 0, other = 1000, xpMax = 25000,
  }, "reload")
  local function expectTime(name, time, perHour, level)
    expectEqual(name, game.values(), ("%s | %s | %s | 0 | 0 | 0 | 1,000 | 1,000"):format(perHour, time, level))
  end
  expectTime("100 seconds", "00:01:40", "36,000", "40 Min")
  game.wait(9)
  local texts = game.texts
  game.fire("PLAYER_XP_UPDATE", "party1")
  game.rest(nil)
  expectTime("109 seconds", "00:01:49", "36,000", "40 Min")
  expectEqual("texts written when nothing has changed", game.texts, texts + 2) -- the rested XP
  game.wait(1)
  expectTime("110 seconds", "00:01:50", "32,700", "44 Min")
  game.wait(9)
  expectTime("119 seconds", "00:01:59", "32,700", "44 Min")
  game.pass(2.5)
  game.tick()
  expectTime("a late tick, 121.5 seconds", "00:02:01", "29,600", "49 Min")
  game.pass(3)
  game.press("Pause")
  expectTime("a button between two tens, 124.5 seconds", "00:02:04", "28,900", "50 Min")
end

do
  local game = resume({
    activeSeconds = 100, runningSince = 7, kills = 0, quests = 0, other = 1000, xpMax = 25000,
  }, "reload")
  game.wait(4)
  game.gain(100)
  expectEqual("while XP waits", game.values(), "36,000 | 00:01:44 | 40 Min | 0 | 0 | 0 | 1,000 | 1,000")
  game.wait(1)
  expectEqual("when an amount grows between two tens", game.values(),
    "37,700 | 00:01:45 | 38 Min | 0 | 0 | 0 | 1,100 | 1,100")
end

-- The ticker

do
  local game = open()
  expectEqual("tickers without a session", game.countTickers(), 0)
  game.press("Start")
  expectEqual("tickers while running", game.countTickers(), 1)
  game.press("Pause")
  expectEqual("tickers while paused", game.countTickers(), 0)
  game.type("xp")
  game.type("xp")
  expectEqual("tickers while paused, opened again", game.countTickers(), 0)
  game.press("Resume")
  game.setScale(2)
  expectEqual("tickers after another text size", game.countTickers(), 1)
  game.gain(10)
  expectEqual("tickers after XP", game.countTickers(), 1)
  game.type("xp")
  expectEqual("tickers while closed", game.countTickers(), 0)
  game.pass(75)
  game.type("xp")
  expectEqual("tickers after opening again", game.countTickers(), 1)
  expectEqual("time went on while closed", game.values(), "480 | 00:01:15 | 1 Hr 38 Min | 0 | 0 | 0 | 10 | 10")
  game.press("Reset")
  expectEqual("tickers after reset", game.countTickers(), 0)
end

-- What the window listens to

do
  local BOTH = RUNNING_EVENTS .. " UPDATE_EXHAUSTION"
  local game = newGame(nil, "login")
  expectEqual("listens to while closed", game.listens(), "")
  game.type("xp")
  expectEqual("listens to while open", game.listens(), VISIBLE_EVENTS)
  game.press("Start")
  game.close()
  expectEqual("listens to while closed and running", game.listens(), RUNNING_EVENTS)
  game.type("xp")
  expectEqual("listens to while open and running", game.listens(), BOTH)
  game.showInterface(false)
  expectEqual("listens to while the interface is hidden", game.listens(), RUNNING_EVENTS)
  game.gain(40)
  game.pass(2)
  game.showInterface(true)
  expectEqual("the interface comes back", game.amounts(), " 0 | 0 | 40 | 40")
  game.press("Pause")
  expectEqual("listens to while open and paused", game.listens(), VISIBLE_EVENTS)
  game.press("Resume")
  expectEqual("listens to after Resume", game.listens(), BOTH)
  local saved = game.leave()
  expectEqual("listens to after a reload", newGame(saved, "reload").listens(), BOTH)
  expectEqual("listens to after a login", newGame(saved, "login").listens(), VISIBLE_EVENTS)
  game.press("Reset")
  expectEqual("listens to after Reset", game.listens(), VISIBLE_EVENTS)
  game.close()
  expectEqual("listens to after Reset, closed", game.listens(), "")
end

-- Logout, reload and loading screens

do
  local game = resume({ kills = 0, quests = 0, other = 1174 })
  game.press("Resume")
  game.gain(60)
  game.pass(30)
  local saved = game.leave()
  expectEqual("XP that waited at logout", saved.character.xpSession.unnamed, 0)

  game = newGame(saved, "login", { xp = 560 })
  expect("login after a kill", game, "1,220 | 01:00:30 | 21 Min | 0 | 0 | 0 | 1,234 | 1,234", " | Paused | Resume",
    "bright purple to 0.56 at 0.32, dark purple to 0.20 at 0.16")
  game.wait(10)
  expectEqual("the time after login does not count", game.values(),
    "1,220 | 01:00:30 | 21 Min | 0 | 0 | 0 | 1,234 | 1,234")

  game = newGame(saved, "reload", { xp = 560 })
  expect("reload while running", game, "1,220 | 01:00:30 | 21 Min | 0 | 0 | 0 | 1,234 | 1,234", " |  | Pause | light")
  game.wait(10)
  expectEqual("the clock goes on after a reload", game.values():match("| (%S+)"), "01:00:40")

  game = newGame(saved, "reload", { xp = 600 })
  expectEqual("gained while the interface reloads", game.amounts(), " 0 | 0 | 1,274 | 1,274")
  expectEqual("gained while the interface reloads, motion", game.motion(), "")
  game.wait(5)
  expectEqual("gained while the interface reloads, later", game.amounts(), " 0 | 0 | 1,274 | 1,274")

  game.press("Pause")
  game = newGame(game.leave(), "reload", { xp = 700 })
  expect("reload while paused", game, "1,260 | 01:00:35 | 14 Min | 0 | 0 | 0 | 1,274 | 1,274", " | Paused | Resume",
    "bright purple to 0.70 at 0.32, dark purple to 0.30 at 0.16")
end

do
  local game = start()
  game.wait(30)
  game.gain(100)
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.fire("PLAYER_XP_UPDATE", "player")
  game.wait(40)
  expectEqual("a loading screen on the way", game.values(), "5,140 | 00:01:10 | 8 Min | 0 | 0 | 0 | 100 | 100")
  game.close()
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectEqual("a loading screen opens the window", game.isOpen(), false)

  local saved = game.leave()
  local second = newGame({ account = saved.account }, "login")
  expectEqual("another character: open", second.isOpen(), false)
  second.type("xp")
  expectEqual("another character", second.values(), NOTHING)
  game = newGame(saved, "login", { xp = 300 })
  expectEqual("the first character again: open", game.isOpen(), false)
  game.type("xp")
  expectEqual("the first character again", game.values(), "5,140 | 00:01:10 | 8 Min | 0 | 0 | 0 | 100 | 100")
end

do
  local damaged = { "text", 5, {} }
  for _, field in ipairs({ "activeSeconds", "kills", "quests", "other", "inLevel", "level", "xp", "xpMax" }) do
    local session = newSession({ runningSince = 7 })
    session[field] = nil
    table.insert(damaged, session)
    table.insert(damaged, newSession({ [field] = "text" }))
  end
  for index, session in ipairs(damaged) do
    for _, arrival in ipairs({ "login", "reload" }) do
      local game = newGame({ character = { xpSession = session } }, arrival)
      expectEqual("damaged session " .. index .. ": open", game.isOpen(), false)
      game.type("xp")
      expect("damaged session " .. index, game, NOTHING, NO_SESSION)
    end
  end

  local session = newSession({ unnamed = "text" })
  session.named = nil
  local game = newGame({ character = { xpSession = session } }, "login", { xp = 500 })
  game.press("Resume")
  game.gain(50)
  game.wait(2)
  expectEqual("waiting XP is not looked at when it is damaged", game.amounts(), " 4,000 | 1,500 | 550 | 6,050")
end

-- Beside the gold tracker

local GOLD_SESSION = {
  activeSeconds = 1800, coins = 15000, items = 0, waiting = {}, isIncomplete = false, startedAt = 4000,
  zone = "Westfall",
}

do
  local game = open()
  game.type("tracker")
  game.press("Start")
  game.press("Start", game.tracker)
  game.gain(100)
  game.fire("CHAT_MSG_MONEY", "You loot 5 Silver")
  game.wait(60)
  expectEqual("tickers of both", game.countTickers(), 2)
  game.press("Pause")
  game.press("Reset", game.tracker)
  expect("the gold tracker is reset", game, "6,000 | 00:01:00 | 7 Min | 0 | 0 | 0 | 100 | 100", " | Paused | Resume")
  expectEqual("the gold session is saved", #game.history(), 1)
  expectEqual("the gold session is gone", game.leave().character.session, nil)
end

do
  local entry = {
    startedAt = 100, zone = "Westfall", character = "Anna", seconds = 90, copper = 500, isIncomplete = false,
  }
  local old = {
    character = { session = GOLD_SESSION }, account = { hiddenQualities = { [0] = true }, history = { entry } },
  }
  local game = newGame(old, "login")
  expectEqual("after the update: gold tracker open", game.tracker:IsVisible(), true)
  expectEqual("after the update: XP window open", game.isOpen(), false)
  local new = game.leave()
  expectEqual("after the update: XP session", new.character.xpSession, nil)
  old.character.trackerWindow, old.character.xpWindow = { isOpen = true }, { isOpen = false }
  -- All that is new
  old.account.xpHistory, old.character.session = {}, copy(GOLD_SESSION)
  old.character.session.lines, old.character.session.listed, old.character.session.isUnlisted = {}, 15000, true
  expectSameTable("after the update", old, new)
end

-- Open or closed, as the player left it

do
  local game = start()
  game.gain(100)
  game.wait(40)
  game.close()
  game = newGame(game.leave(), "reload", { xp = 300 })
  expectEqual("closed while running, open after a reload", game.isOpen(), false)
  expectEqual("closed while running, raised after a reload", game.raised, nil)
  expectEqual("closed while running, listens to after a reload", game.listens(), RUNNING_EVENTS)
  game.say(KILL)
  game.gain(50)
  game.wait(50)
  game.type("xp")
  expect("the session went on behind the closed window", game, "6,000 | 00:01:30 | 6 Min | 0 | 50 | 0 | 100 | 150",
    " |  | Pause | light")
end

for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local game = newGame(open().leave(), arrival)
  expect("left open without a session" .. at, game, NOTHING, NO_SESSION)
  expectEqual("left open without a session, corner" .. at, game.corner(), FIRST_CORNER)
  expectEqual("left open without a session, sounds" .. at, #game.sounds, 0)
  expectEqual("left open without a session, listens to" .. at, game.listens(), VISIBLE_EVENTS)
  game.press("Start")
  game.press("Pause")
  game = newGame(game.leave(), arrival)
  expectEqual("left open with a session" .. at, game.values(), "-- | 00:00:00 | -- | 0 | 0 | 0 | 0 | 0")
  game.close()
  game = newGame(game.leave(), arrival)
  expectEqual("left closed with a session" .. at, game.isOpen(), false)
  game.type("xp")
  game.press("Reset")
  game.close()
  game = newGame(game.leave(), arrival)
  expectEqual("left closed without a session" .. at, game.isOpen(), false)
end

-- The first login after the update, also with a table that is none. The window opens if there is a usable session.
for _, window in ipairs({ "missing", "text", 5, true }) do
  for name, session in pairs({ usable = newSession(), missing = false, damaged = { kills = 5 } }) do
    for _, arrival in ipairs({ "login", "reload" }) do
      local at = (", window %s, session %s, %s"):format(tostring(window), name, arrival)
      local isOpen = name == "usable"
      local game = newGame({ character = {
        xpSession = session or nil, xpWindow = window ~= "missing" and window or nil,
      } }, arrival)
      expectEqual("open after the update" .. at, game.isOpen(), isOpen)
      expectEqual("saved after the update" .. at, game.savedWindow(), "isOpen " .. tostring(isOpen))
      game = newGame(game.leave(), arrival)
      expectEqual("open the next time" .. at, game.isOpen(), isOpen)
      game.type("xp")
      game = newGame(game.leave(), arrival)
      expectEqual("open after the player has changed it" .. at, game.isOpen(), not isOpen)
    end
  end
end
for _, case in ipairs({ { {}, false }, { { isOpen = "text" }, true }, { { isOpen = {} }, true } }) do
  local game = newGame({ character = { xpSession = newSession(), xpWindow = case[1] } })
  expectEqual("open with a damaged field", game.isOpen(), case[2])
  game.type("xp")
  expectEqual("saved over a damaged field", game.savedWindow(), "isOpen " .. tostring(not case[2]))
end

do
  local game = resume()
  game.close()
  local first = game.leave()
  local second = open({ account = first.account }).leave()
  for name, case in pairs({ first = { first, false }, second = { second, true } }) do
    game = newGame({ account = second.account, character = case[1].character })
    expectEqual("two characters, open for the " .. name, game.isOpen(), case[2])
  end
end

-- What the player did not do is not saved, and a loading screen opens and closes nothing.
for _, isOpen in ipairs({ true, false }) do
  local at = isOpen and ", window open" or ", window closed"
  local game = resume()
  if not isOpen then game.close() end
  game.raised = nil
  local function expectSame(name)
    expectEqual("open after " .. name .. at, game.BaggregateXP:IsShown(), isOpen)
    expectEqual("saved after " .. name .. at, game.savedWindow(), "isOpen " .. tostring(isOpen))
  end
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectSame("a loading screen")
  game.showInterface(false)
  expectSame("hiding the interface")
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectSame("a loading screen without the interface")
  game.showInterface(true)
  expectSame("showing the interface")
  expectEqual("raised by any of them" .. at, game.raised, nil)
  game.showInterface(false)
  expectEqual("logged out while the interface was hidden" .. at, newGame(game.leave()).isOpen(), isOpen)
end

-- Every way to close and to open it
for name, act in pairs({
  ["the menu of the gear"] = function(game) game.clickInMenu("XP tracker") end,
  ["the command"] = function(game) game.type("xp") end,
  ["the X"] = function(game)
    if game.isOpen() then game.close() else game.type("xp") end
  end,
  ["the command while the interface is hidden"] = function(game)
    game.showInterface(false)
    game.type("xp")
    game.showInterface(true)
  end,
}) do
  local game = resume()
  game.type("")
  for _, isOpen in ipairs({ false, true }) do
    act(game)
    expectEqual("open after " .. name, game.isOpen(), isOpen)
    expectEqual("saved after " .. name, game.savedWindow(), "isOpen " .. tostring(isOpen))
  end
  act(game)
  expectEqual("open after a login after " .. name, newGame(game.leave()).isOpen(), false)
end

for _, isOpen in ipairs({ true, false }) do
  for name, session in pairs({ ["a session"] = newSession({ level = 60 }), ["no session"] = false }) do
    local game = newGame({ character = { xpSession = session or nil, xpWindow = { isOpen = isOpen } } }, "login",
      { level = 60, xp = 0, xpMax = 0 })
    expectEqual("at level 60 with " .. name .. ", open as it was left", game.isOpen(), isOpen)
  end
end

-- The chat line about a paused session whose window stays closed

local GOLD_LINE = "Baggregate: Your gold session is paused. Type /baggregate tracker to open it."
local XP_LINE = "Baggregate: Your XP session is paused. Type /baggregate xp to open it."
local BOTH_LINE = "Baggregate: Your gold and XP sessions are paused. Type /baggregate tracker or /baggregate xp to "
  .. "open them."

-- A character with a paused session in both trackers. isGoldOpen, isXPOpen: how the windows were left
local function pausedCharacter(isGoldOpen, isXPOpen)
  return { character = {
    session = GOLD_SESSION, trackerWindow = { isOpen = isGoldOpen },
    xpSession = newSession(), xpWindow = { isOpen = isXPOpen },
  } }
end
local function expectChat(name, game, expected)
  expectEqual("chat, " .. name, table.concat(game.chat, "\n"), expected)
end

for name, case in pairs({
  ["both closed"] = { false, false, BOTH_LINE }, ["only the gold tracker closed"] = { false, true, GOLD_LINE },
  ["only the XP tracker closed"] = { true, false, XP_LINE }, ["both open"] = { true, true, "" },
}) do
  local saved, expected = pausedCharacter(case[1], case[2]), case[3]
  for _, at in ipairs({ "first login", "second login" }) do
    local game = newGame(saved, "login", { xp = 500 })
    game.pass(2.5)
    expectChat(name .. ", before three seconds, " .. at, game, "")
    game.fire("PLAYER_ENTERING_WORLD", false, false)
    game.pass(0.5)
    expectChat(name .. ", " .. at, game, expected)
    game.fire("PLAYER_ENTERING_WORLD", false, false)
    game.wait(60)
    expectChat(name .. ", a minute later, " .. at, game, expected)
    saved = game.leave()
  end

  local game = newGame(saved, "login", { xp = 500 })
  game.showInterface(false)
  game.pass(3)
  expectChat(name .. ", interface hidden", game, expected)

  game = newGame(saved, "reload", { xp = 500 })
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.wait(60)
  expectChat(name .. ", after a reload", game, "")
end

do
  local game = start()
  game.type("tracker")
  game.press("Start", game.tracker)
  game.close()
  game.type("tracker")
  local saved = game.leave()
  game = newGame(saved, "reload")
  game.wait(5)
  expectChat("closed while running, after a reload", game, "")
  game = newGame(saved, "login")
  game.wait(5)
  expectChat("closed while running, after a login", game, BOTH_LINE)
end

-- What the player does in the first three seconds
for name, case in pairs({
  ["gold opened"] = { XP_LINE, function(game) game.type("tracker") end },
  ["XP opened"] = { GOLD_LINE, function(game) game.type("xp") end },
  ["both opened"] = { "", function(game) game.type("tracker") game.type("xp") end },
  ["gold opened while the interface is hidden"] = { XP_LINE, function(game)
    game.showInterface(false)
    game.type("tracker")
  end },
  ["both opened and closed"] = { BOTH_LINE, function(game)
    for _, word in ipairs({ "tracker", "xp", "tracker", "xp" }) do game.type(word) end
  end },
  ["gold reset"] = { XP_LINE, function(game)
    game.type("tracker")
    game.press("Reset", game.tracker)
    game.type("tracker")
  end },
  ["XP reset"] = { GOLD_LINE, function(game)
    game.type("xp")
    game.press("Reset")
    game.type("xp")
  end },
  ["gold resumed"] = { XP_LINE, function(game)
    game.type("tracker")
    game.press("Resume", game.tracker)
    game.type("tracker")
  end },
  ["XP resumed"] = { GOLD_LINE, function(game)
    game.type("xp")
    game.press("Resume")
    game.type("xp")
  end },
  ["the highest level reached"] = { GOLD_LINE, function(game)
    game.change("PLAYER_LEVEL_CHANGED", { level = 60, xp = 0, xpMax = 0 })
  end },
}) do
  local game = newGame(pausedCharacter(false, false), "login", { xp = 500 })
  game.pass(1)
  case[2](game)
  game.wait(5)
  expectChat(name .. " before the line", game, case[1])
end

for isGoldOpen, expected in pairs({ [false] = GOLD_LINE, [true] = "" }) do
  local game = newGame(pausedCharacter(isGoldOpen, false), "login", { level = 60, xp = 0, xpMax = 0 })
  game.wait(5)
  expectChat("at the highest level", game, expected)
end

-- Trackers that are switched off
for name, case in pairs({
  ["gold off"] = { true, nil, XP_LINE }, ["XP off"] = { nil, true, GOLD_LINE }, ["both off"] = { true, true, "" },
  ["no true"] = { "true", 1, BOTH_LINE },
}) do
  for _, isOpen in ipairs({ false, true }) do -- how the windows were left. One that is off stays closed either way.
    local saved = pausedCharacter(isOpen, isOpen)
    saved.character.trackerWindow.isOff, saved.character.xpWindow.isOff = case[1], case[2]
    local expected = not isOpen and case[3] or ""
    for _, arrival in ipairs({ "login", "reload" }) do
      local game = newGame(saved, arrival, { xp = 500 })
      game.wait(5)
      expectChat(("%s, windows left %s, %s"):format(name, isOpen and "open" or "closed", arrival), game,
        arrival == "login" and expected or "")
    end
  end
end

for tracker, line in pairs({ Gold = XP_LINE, XP = GOLD_LINE }) do -- in the first three seconds
  local game = newGame(pausedCharacter(false, false), "login", { xp = 500 })
  game.pass(1)
  game.switch(false, tracker)
  game.wait(5)
  expectChat(tracker .. " switched off before the line", game, line)

  local saved = pausedCharacter(false, false)
  saved.character[tracker == "Gold" and "trackerWindow" or "xpWindow"].isOff = true
  game = newGame(saved, "login", { xp = 500 })
  game.pass(1)
  game.switch(true, tracker)
  game.wait(5)
  expectChat(tracker .. " switched on before the line", game, BOTH_LINE)
end

for name, character in pairs({
  ["no session"] = { trackerWindow = { isOpen = false }, xpWindow = { isOpen = false } },
  ["nothing saved"] = {},
  ["damaged sessions"] = { session = "text", xpSession = { kills = 5 } },
  ["the first login after the update"] = { session = GOLD_SESSION, xpSession = newSession() },
}) do
  local game = newGame({ character = character }, "login", { xp = 500 })
  game.wait(5)
  expectChat(name, game, "")
end

do
  local game = resume({ runningSince = 7 }, "reload")
  game.wait(10)
  game.press("Reset")
  expect("reset of an hour", game, NOTHING, SAVED .. NO_SESSION)
  expectEqual("the history after Reset", #game.history(), 0)
  expectEqual("saved after Reset", game.leave().character.xpSession, nil)
end

-- Switched off and on

local OFF_LINES = {
  Gold = "Baggregate: The gold tracker is turned off. Turn it back on with /baggregate options.",
  XP = "Baggregate: The XP tracker is turned off. Turn it back on with /baggregate options.",
}

local function expectOff(name, game)
  expectEqual(name .. ", window", game.BaggregateXP:IsShown(), false)
  expectEqual(name .. ", tickers", game.countTickers(), 0)
  expectEqual(name .. ", listens to", game.listens(), "")
end

for _, isClosed in ipairs({ false, true }) do
  for _, form in ipairs({ "large", "small" }) do
    local at = (", %s, window %s"):format(form, isClosed and "closed" or "open")
    local game = start()
    if form == "small" then game.clickArrow("Minimize") end
    game.say(KILL)
    game.gain(50)
    if isClosed then game.close() end
    game.pass(70.5)
    game.switch(false)
    expectOff("switched off" .. at, game)
    expectEqual("the session" .. at, (standIns.listFields(game.session()):gsub("table: [^,]+", "{}")),
      "activeSeconds 70.5, inLevel 50, inZone 1, kills 50, level 20, named {}, other 0, quests 0, startLevel 20,"
        .. " startedAt 5000, unnamed 0, unnamedSince 1000, xp 250, xpMax 1000, zone Duskwood, zonedSeconds 70.5,"
        .. " zones {}")

    game.say(KILL)
    game.gain(50)
    game.turnIn(30)
    game.gain(30)
    game.pass(300)
    game.tick()
    expectOff("XP while off" .. at, game)
    game.switch(true)
    expectEqual("open after switching on" .. at, game.isOpen(), not isClosed)
    expectEqual("tickers after switching on" .. at, game.countTickers(), 0)
    expectEqual("listens to after switching on" .. at, game.listens(), isClosed and "" or VISIBLE_EVENTS)
    if isClosed then game.type("xp") end
    if form == "small" then
      expectEqual("small after switching on" .. at, game.small(), "2,550 | 00:01:10 | Paused | play")
      game.clickArrow("Maximize")
    end
    expect("switched on again" .. at, game, "2,550 | 00:01:10 | 15 Min | 0 | 50 | 0 | 0 | 50", " | Paused | Resume")
    game.gain(20) -- still paused
    game.press("Resume")
    game.gain(10)
    game.wait(10)
    expectEqual("resumed" .. at, game.values(), "2,680 | 00:01:20 | 14 Min | 0 | 50 | 0 | 10 | 60")
  end
end

-- XP whose source is still to be named, or a name whose XP is still to come. When the tracker is switched off, the
-- first goes to Other and the second is forgotten.
for _, isClosed in ipairs({ false, true }) do
  for name, case in pairs({
    ["never named"] = { function(game) game.gain(50) end, nil, 50 },
    ["named while off"] = { function(game) game.gain(50) end, function(game) game.say(KILL) end, 50 },
    ["a quest names it while off"] = { function(game) game.gain(50) end, function(game) game.turnIn(50) end, 50 },
    ["the XP comes while off"] = { function(game) game.say(KILL) end, function(game) game.gain(50) end, 0 },
    ["nothing comes"] = { function(game) game.say(KILL) end, nil, 0 },
  }) do
    local at = name .. (isClosed and ", window closed" or ", window open")
    local game = start()
    if isClosed then game.close() end
    case[1](game)
    game.pass(0.3)
    game.switch(false)
    expectEqual("in Other at once, " .. at, game.session().other, case[3])
    expectEqual("waits no longer, " .. at, game.session().unnamed + #game.session().named, 0)
    if case[2] then case[2](game) end
    game.pass(0.3)
    game.switch(true)
    if isClosed then game.type("xp") end
    expectEqual("switched on, " .. at, game.amounts(), (" 0 | 0 | %d | %d"):format(case[3], case[3]))
    game.press("Resume")
    game.gain(50)
    game.wait(2)
    expectEqual("XP after Resume, " .. at, game.amounts(), (" 0 | 0 | %d | %d"):format(case[3] + 50, case[3] + 50))
  end
end

for _, isReported in ipairs({ true, false }) do -- a new level while it is off
  local at = isReported and "" or ", which no event tells"
  local game = resume({ runningSince = 7 }, "reload")
  game.switch(false)
  if isReported then
    game.gain(100)
    game.reachLevel(160, 2000)
  else
    game.change("nothing", { level = 21, xp = 160, xpMax = 2000 })
  end
  game.pass(500)
  game.switch(true)
  expect("a new level while off" .. at, game, "6,000 | 01:00:00 | 18 Min | 0 | 4,000 | 1,500 | 500 | 6,000",
    " | Paused | Resume", "bright purple to 0.08 at 0.32, dark purple to 0.08 at 0.16")
  game.press("Resume")
  game.gain(50)
  game.wait(1)
  expectEqual("counts on in the new level" .. at, game.amounts(), " 4,000 | 1,500 | 550 | 6,050")
end

-- The highest level: the session has stopped by itself, or does so while the tracker is off.
for _, isReachedWhileOff in ipairs({ false, true }) do
  local at = isReachedWhileOff and ", reached while off" or ", reached before"
  local game = resume({ level = 59, runningSince = 7 }, "reload")
  if isReachedWhileOff then game.switch(false) end
  game.reachLevel(0, 2000)
  local other = game.session().other
  expectEqual("the rest of the last level" .. at, other, isReachedWhileOff and 500 or 1000)
  if not isReachedWhileOff then game.switch(false) end
  expectOff("at the highest level" .. at, game)
  expectEqual("the session at the highest level" .. at, game.session().other, other)
  game.switch(true)
  expect("switched on at the highest level" .. at, game, isReachedWhileOff
    and "6,000 | 01:00:00 | -- | -- | 4,000 | 1,500 | 500 | 6,000"
    or "6,500 | 01:00:00 | -- | -- | 4,000 | 1,500 | 1,000 | 6,500", " | Max Level | Resume disabled", "no lines")
end

-- The window comes back as it was, and the gold tracker does not move.
for _, isSmall in ipairs({ false, true }) do
  for _, corner in ipairs({ "dragged", "never dragged" }) do
    local at = (isSmall and ", small, " or ", large, ") .. corner
    local game = newGame({ character = { session = GOLD_SESSION, xpSession = newSession() } }, "login", { xp = 500 })
    if corner == "dragged" then game.drag(500, 600) end
    if isSmall then game.clickArrow("Minimize") end
    local before, saved = game.size() .. ", " .. game.corner(), game.savedWindow()
    local goldCorner = game.corner(game.tracker)
    game.switch(false)
    game.type("")
    expectEqual("the menu while off" .. at, game.readMenu(), "[x] Gold tracker, line, Options")
    game.type("") -- because the row would be in the way of a window that was never dragged
    expectEqual("saved while off" .. at, game.savedWindow(), (saved:gsub("isOpen", "isOff true, isOpen", 1)))
    game.switch(true)
    expectEqual("size and place" .. at, game.size() .. ", " .. game.corner(), before)
    expectEqual("the gold tracker" .. at, game.corner(game.tracker), goldCorner)
    game.type("")
    expectEqual("the menu after switching on" .. at, game.readMenu(), "[x] Gold tracker, [x] XP tracker, line, Options")
    expectEqual("saved after switching on" .. at, game.savedWindow(), saved)
  end
end

do -- a closed window
  local game = resume()
  game.close()
  game.type("")
  game.switch(false)
  game.switch(true)
  expectEqual("closed, open after switching on", game.isOpen(), false)
  expectEqual("closed, listens to after switching on", game.listens(), "")
  expectEqual("closed, the menu after switching on", game.readMenu(), BOTH_CLOSED)
  expectEqual("closed, saved after switching on", game.savedWindow(), "isOpen false")
end

-- Logging in while one or both are off. Both were left open.
for _, arrival in ipairs({ "login", "reload" }) do
  for name, case in pairs({
    ["gold off"] = { isGoldOff = true, "[x] XP tracker, line, Options" },
    ["XP off"] = { isXPOff = true, "[x] Gold tracker, line, Options" },
    ["both off"] = { isGoldOff = true, isXPOff = true, "the options" },
    ["both on"] = { "[x] Gold tracker, [x] XP tracker, line, Options" },
  }) do
    local at = (", %s, after a %s"):format(name, arrival)
    local game = newGame(pausedCharacter(true, true), "login", { xp = 500 })
    if case.isGoldOff then game.switch(false, "Gold") end
    if case.isXPOff then game.switch(false) end
    game = newGame(game.leave(), arrival, { xp = 500 })
    local function expectOpen(what)
      expectEqual("gold tracker " .. what .. at, game.tracker:IsShown(), not case.isGoldOff)
      expectEqual("XP tracker " .. what .. at, game.isOpen(), not case.isXPOff)
    end
    expectOpen("after it")
    game.fire("PLAYER_ENTERING_WORLD", false, false)
    expectOpen("after a loading screen")
    game.type("")
    expectEqual("menu" .. at, game.readMenu(), case[1])
    expectEqual("sounds" .. at, #game.sounds, 0)
    game.type("")
    if case.isGoldOff then game.switch(true, "Gold") end
    if case.isXPOff then game.switch(true) end
    expectEqual("both open" .. at, game.tracker:IsVisible() and game.isOpen(), true)
    game.type("")
    expectEqual("menu after switching on" .. at, game.readMenu(), "[x] Gold tracker, [x] XP tracker, line, Options")
    expectEqual("the session" .. at, game.amounts(), " 4,000 | 1,500 | 500 | 6,000")
    expectEqual("the word on the button" .. at, game.words(), " | Paused | Resume")
  end
end

-- v0.0.5-alpha does not know the switch, counts, and saves the session as running. Then this version comes back.
for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local game = resume({ runningSince = 7 }, "reload")
  game.say(KILL)
  game.gain(50)
  game.wait(20)
  game.gain(20)
  local saved = game.leave()
  assert(saved.character.xpSession.runningSince, "the session is not saved as running")
  saved.character.xpWindow.isOff = true
  for round = 1, 2 do
    game = newGame(saved, arrival, { xp = 570 })
    expectOff("running while off, round " .. round .. at, game)
    game.gain(30)
    game.say(KILL)
    game.pass(400)
    saved = game.leave()
    expectEqual("running while off, saved clock, round " .. round .. at, saved.character.xpSession.runningSince, nil)
    expectEqual("running while off, saved time, round " .. round .. at, saved.character.xpSession.activeSeconds, 3620)
  end
  game.switch(true)
  expectEqual("running while off, switched on" .. at, game.amounts(), " 4,050 | 1,500 | 520 | 6,070")
  expectEqual("running while off, words" .. at, game.words(), " | Paused | Resume")
end

do -- the command
  local game = newGame(pausedCharacter(true, true), "login", { xp = 500 })
  game.switch(false)
  game.type("xp")
  expectChat("the command while XP is off", game, OFF_LINES.XP)
  game.switch(false, "Gold")
  game.type("XP")
  game.type("tracker")
  expectChat("the commands while both are off", game,
    table.concat({ OFF_LINES.XP, OFF_LINES.XP, OFF_LINES.Gold }, "\n"))
  expectOff("the commands while both are off", game)
  expectEqual("the gold tracker after its command", game.tracker:IsShown(), false)
  expectEqual("sounds of the commands while off", #game.sounds, 0)
  game.switch(true)
  game.type("xp")
  game.type("xp")
  expectEqual("the command after switching on", game.isOpen(), true)
  expectEqual("lines in the chat after switching on", #game.chat, 3)
end

-- Switched to what it is already
do
  local game = newGame(nil, "login")
  game.type("tracker")
  game.type("xp")
  game.press("Start")
  game.type("tracker")
  game.gain(50)
  game.raised = nil
  local corner, texts, events = game.corner(), game.texts, game.listens()
  assert(corner ~= FIRST_CORNER, "it stands where it would open now")
  game.switch(true)
  expectEqual("on already, corner", game.corner(), corner)
  expectEqual("on already, raised", game.raised, nil)
  expectEqual("on already, texts written", game.texts, texts)
  expectEqual("on already, listens to", game.listens(), events)
  expectEqual("on already, tickers", game.countTickers(), 1)
  expectEqual("on already, XP still waits", game.session().unnamed, 50)
  expectEqual("on already, saved", game.savedWindow(), "isOpen true")

  game.switch(false)
  game.pass(100)
  local before = game.savedWindow() .. ", " .. standIns.listFields(game.session())
  game.switch(false)
  expectOff("off already", game)
  expectEqual("off already, saved", game.savedWindow() .. ", " .. standIns.listFields(game.session()), before)
end

-- What is no true counts as on, and stays until the player switches.
for _, value in ipairs({ "true", 1, {}, false }) do
  local game = newGame({ character = {
    xpSession = newSession({ runningSince = 7 }), xpWindow = { isOpen = true, isOff = value },
  } }, "reload", { xp = 500 })
  local name = "isOff " .. tostring(value)
  expectEqual(name .. ", open", game.isOpen(), true)
  expectEqual(name .. ", words", game.words(), " |  | Pause | light")
  expectEqual(name .. ", saved", type(game.leave().character.xpWindow.isOff), type(value))
  game.type("xp")
  expectChat(name, game, "")
  game.switch(false)
  expectEqual(name .. ", saved after switching off", game.savedWindow(), "isOff true, isOpen false")
end

do -- without a session, and before the client knows the level
  local game = open(nil, "login", { xp = 0, xpMax = 0 })
  game.switch(false)
  expectOff("without a session", game)
  game.switch(true)
  expect("without a session, switched on", game, NOTHING, NO_SESSION, "no lines")
  game.change("PLAYER_XP_UPDATE", { xp = 200, xpMax = 1000 })
  game.press("Start")
  game.change("PLAYER_XP_UPDATE", { xp = 0, xpMax = 0 })
  game.switch(false)
  expectEqual("switched off without a maximum", game.session().runningSince, nil)
end

-- The entry at the minimap

-- gold, xp: the lines below the name of each tracker, with their first one the end of that line. nil for a tracker that
-- is switched off.
local function entryOf(gold, xp)
  return ("ANCHOR_LEFT Baggregate\n%s%s\n<Click for the %s> (green)\n<Right-click for the options> (green)"):format(
    gold and "\nGold per Hour: " .. gold .. "\n" or "", xp and "\nXP per Hour: " .. xp .. "\n" or "",
    gold and "gold tracker" or xp and "XP tracker" or "price row")
end
local function expectEntry(name, game, gold, xp)
  game.pointAtEntry()
  expectEqual("the entry, " .. name, game.tooltip(), entryOf(gold, xp))
  game.leaveEntry()
  expectEqual("the entry after leaving, " .. name, game.tooltip(), "")
end

local INCOMPLETE = "\nSome loot could not be counted. (white)"
local LOADING = "\nRetrieving item information (white)"
local NOT_COUNTED = "\nNot counted in this language (white)"
local NO_ENTRY = "No session (gold)" -- instead of the number

-- Every state, right after a login or a reload, with each way in which both windows can have been left. Nothing depends
-- on them. gold, xp: fields of the sessions, no session if left out.
for name, case in pairs({
  ["no session"] = { NO_ENTRY, NO_ENTRY },
  ["paused"] = { "30000c (gold)\nPaused: 30 Min (white)", "6,000 (gold)\nPaused: 1 Hr (white)", gold = {}, xp = {} },
  ["running"] = { "30000c (gold)\nRunning: 30 Min (white)", "6,000 (gold)\nRunning: 1 Hr (white)",
    gold = { runningSince = 7 }, xp = { runningSince = 7 }, arrival = "reload" },
  ["only gold, running"] = { "30000c (gold)\nRunning: 30 Min (white)", NO_ENTRY,
    gold = { runningSince = 7 }, arrival = "reload" },
  ["only XP, paused"] = { NO_ENTRY, "6,000 (gold)\nPaused: 1 Hr (white)", xp = {} },
  ["first minute"] = { "-- (gold)\nRunning: < 1 minute (white)", "-- (gold)\nRunning: < 1 minute (white)",
    gold = { runningSince = 7, activeSeconds = 59.9 }, xp = { runningSince = 7, activeSeconds = 59.9 },
    arrival = "reload" },
  ["a full minute"] = { "900000c (gold)\nPaused: 1 Min (white)", "360,000 (gold)\nPaused: 1 Min (white)",
    gold = { activeSeconds = 60 }, xp = { activeSeconds = 60 } },
  ["nothing counted"] = { "0c (gold)\nPaused: 30 Min (white)", "0 (gold)\nPaused: 1 Hr (white)",
    gold = { coins = 0 }, xp = { kills = 0, quests = 0, other = 0 } },
  ["highest level"] = { "30000c (gold)\nPaused: 30 Min (white)", "6,000 (gold)\nMax Level: 1 Hr (white)",
    gold = {}, xp = {}, level = 60 },
  ["highest level, running before the reload"] = { NO_ENTRY, "6,000 (gold)\nMax Level: 1 Hr (white)",
    xp = { runningSince = 7, level = 60 }, arrival = "reload", level = 60 },
  ["highest level, first minute"] = { NO_ENTRY, "-- (gold)\nMax Level: < 1 minute (white)",
    xp = { activeSeconds = 10 }, level = 60 },
  ["highest level without a session"] = { "30000c (gold)\nPaused: 30 Min (white)", "Max Level (gold)",
    gold = {}, level = 60 },
  ["loot that could not be counted"] = { "30000c (gold)\nPaused: 30 Min (white)" .. INCOMPLETE, NO_ENTRY,
    gold = { isIncomplete = true } },
  ["price still loading"] = { "30000c (gold)\nPaused: 30 Min (white)" .. LOADING, NO_ENTRY,
    gold = { waiting = { ["[Sword]"] = 1 } } },
  ["both"] = { "30000c (gold)\nPaused: 30 Min (white)" .. INCOMPLETE .. LOADING, NO_ENTRY,
    gold = { isIncomplete = true, waiting = { ["[Sword]"] = 1 } } },
  ["both in the first minute"] = { "-- (gold)\nPaused: < 1 minute (white)" .. INCOMPLETE .. LOADING, NO_ENTRY,
    gold = { activeSeconds = 5, isIncomplete = true, hasShare = true, waiting = { ["[Sword]"] = 1 } } },
  ["Korean"] = { "30000c (gold)\nPaused: 30 Min (white)" .. NOT_COUNTED, NO_ENTRY,
    gold = {}, texts = standIns.texts.Korean },
  ["Korean, both"] = { "30000c (gold)\nPaused: 30 Min (white)" .. INCOMPLETE .. NOT_COUNTED, NO_ENTRY,
    gold = { isIncomplete = true, waiting = { ["[Sword]"] = 1 } }, texts = standIns.texts.Korean },
  ["Korean, no session"] = { NO_ENTRY, NO_ENTRY, texts = standIns.texts.Korean },
}) do
  local gold = case.gold and copy(GOLD_SESSION)
  for field, value in pairs(case.gold or {}) do gold[field] = value end
  local character = { level = case.level or 20, xp = 500 }
  for left, state in pairs({ closed = { isOpen = false }, large = { isOpen = true },
    small = { isOpen = true, isSmall = true } }) do
    local saved = { character = {
      session = gold, trackerWindow = state, xpSession = case.xp and newSession(case.xp), xpWindow = state,
    } }
    local game = newGame(saved, case.arrival, character, case.texts)
    expectEntry(name .. ", " .. left, game, case[1], case[2])
    expectEntry(name .. ", again, " .. left, game, case[1], case[2])
    expectSameTable("saved after pointing, " .. name .. ", " .. left,
      newGame(saved, case.arrival, character, case.texts).leave(), game.leave())
  end
end

do -- the highest level is reached behind the closed window
  local game = resume({ runningSince = 7, level = 59 }, "reload")
  game.close()
  game.reachLevel(0, 2000)
  expectEntry("highest level behind a closed window", game, NO_ENTRY, "6,500 (gold)\nMax Level: 1 Hr (white)")
end

-- What was drawn last says nothing: the note about loading comes to the window a tick later than to the entry, and a
-- closed window keeps it.
do
  local game = start()
  game.type("tracker")
  game.press("Start", game.tracker)
  game.wait(60)
  local function expectGold(name, number, minutes, notes)
    expectEntry(name, game, ("%s (gold)\nRunning: %d Min (white)%s"):format(number, minutes, notes),
      ("0 (gold)\nRunning: %d Min (white)"):format(minutes))
  end
  expectGold("nothing looted", "0c", 1, "")
  game.fire("CHAT_MSG_LOOT", "You receive loot: [Sword]")
  expectGold("price loading, before the tick", "0c", 1, LOADING)
  game.tick()
  expectGold("price loading, after the tick", "0c", 1, LOADING)
  game.type("tracker")
  expectGold("price loading, closed", "0c", 1, LOADING)
  game.price = 50
  expectGold("the price is there but not yet reported", "0c", 1, LOADING)
  game.fire("GET_ITEM_INFO_RECEIVED", 7, true)
  game.pass(0)
  expectGold("the price has arrived, closed", "3000c", 1, "")
  game.price = nil
  game.fire("CHAT_MSG_LOOT", "You receive loot: [Shield]")
  expectGold("the next price loading, closed", "3000c", 1, LOADING)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  expectGold("hidden loot, closed", "3000c", 1, INCOMPLETE .. LOADING)
  game.pass(60)
  expectGold("a minute later, closed", "1500c", 2, INCOMPLETE .. LOADING)
end

-- XP behind a closed window waits for its name for a second. Then the entry counts it without any help.
do
  local game = resume({ runningSince = 7 }, "reload")
  game.close()
  game.gain(50)
  game.pass(0.5)
  expectEntry("XP without a name", game, NO_ENTRY, "5,990 (gold)\nRunning: 1 Hr (white)")
  game.pass(4.5)
  expectEntry("XP that nobody has named", game, NO_ENTRY, "6,040 (gold)\nRunning: 1 Hr (white)")
  expectEqual("saved Other after pointing", game.session().other, 550)

  game.type("xp")
  game.gain(50)
  game.pass(1.5)
  game.pointAtEntry()
  game.tick()
  expectEqual("the open window follows after pointing", game.amounts(), " 4,000 | 1,500 | 600 | 6,100")
end

-- Pointing in between changes nothing of what is counted, named, saved or kept in the history.
for _, isOpen in ipairs({ false, true }) do
  local function play(points)
    local game = start()
    game.type("tracker")
    game.press("Start", game.tracker)
    if not isOpen then
      game.type("tracker")
      game.type("xp")
    end
    local function pass(seconds)
      if points then game.pointAtEntry() end
      game.pass(seconds)
      if points then
        game.pointAtEntry()
        game.leaveEntry()
      end
    end
    game.gain(50)
    pass(0.9)
    game.say(KILL) -- after its XP
    pass(0.1)
    game.say(KILL) -- before its XP
    pass(4.9)
    game.gain(50)
    pass(0.1)
    game.gain(30)
    pass(1.5)
    game.turnIn(30) -- too late for the 30 before, but in time for these
    pass(2)
    game.gain(30)
    pass(0.5)
    game.say(KILL) -- its XP comes too late
    pass(5)
    game.gain(50)

    game.fire("CHAT_MSG_MONEY", "You loot 5 Silver")
    game.fire("CHAT_MSG_LOOT", "You receive loot: [Sword]")
    pass(60)
    game.price = 20
    pass(1) -- the price is there, but the game has not reported it
    local saved = game.leave()
    return saved, game
  end

  local expected, plain = play(false)
  local saved, game = play(true)
  local at = isOpen and ", open" or ", closed"
  expectSameTable("pointing in between" .. at, expected, saved)
  local session = saved.character.xpSession
  expectEqual("Kills, Quests, Other" .. at, session.kills .. " " .. session.quests .. " " .. session.other, "100 30 80")
  expectEqual("coins, items" .. at, saved.character.session.coins .. " " .. saved.character.session.items, "500 0")

  -- And the next opening and Reset find the same.
  for _, one in ipairs({ plain, game }) do
    if not isOpen then one.type("tracker") end
    one.press("Reset", one.tracker)
  end
  expectEqual("sessions in the history" .. at, #game.history(), 1)
  expectSameTable("the history" .. at, plain.history(), game.history())
end

-- A click does what the command does, for the first tracker that is on, and with both off for the price row. So with
-- every mouse button but the right one, or if the game names none. That one opens the options page and nothing else.
-- on: the trackers that are on.
for _, on in ipairs({ "Gold XP", "XP", "Gold", "" }) do
  local isGoldOn, isXPOn = on:find("Gold") ~= nil, on:find("XP") ~= nil
  local isAnyOn = isGoldOn or isXPOn
  local target = isGoldOn and "BaggregateTracker" or isXPOn and "BaggregateXP" or "BaggregatePriceRow"
  local entry = entryOf(isGoldOn and "30000c (gold)\nPaused: 30 Min (white)" or nil,
    isXPOn and "6,000 (gold)\nPaused: 1 Hr (white)" or nil)
  local function describe(game)
    local states = { table.concat(game.sounds, " ") }
    for _, frameName in ipairs({ "BaggregatePriceRow", "BaggregateTracker", "BaggregateXP", "BaggregateHistory" }) do
      local frame = game[frameName]
      table.insert(states, ("%s %s %s %s"):format( -- the row has no place until it opens
        frameName, tostring(frame:IsVisible()), frame:GetLeft() and game.corner(frame) or "nowhere", frame:GetHeight()))
    end
    table.insert(states, game.savedWindow("trackerWindow"))
    table.insert(states, game.savedWindow("xpWindow"))
    table.insert(states, game.BaggregatePriceRow:IsVisible() and game.readMenu() or "no menu")
    return table.concat(states, ", ")
  end

  for _, mouseButton in ipairs({ "LeftButton", "RightButton", "MiddleButton", "Other", false }) do
    local isRight = mouseButton == "RightButton"
    local name = ("click with %s, on: %s"):format(tostring(mouseButton), on)
    for _, isSmall in ipairs({ false, true }) do
      local saved = pausedCharacter(false, false)
      saved.character.trackerWindow.isSmall, saved.character.xpWindow.isSmall = isSmall, isSmall
      saved.character.trackerWindow.isOff = not isGoldOn or nil
      saved.character.xpWindow.isOff = not isXPOn or nil
      local game, other = newGame(saved, "login", { xp = 500 }), newGame(saved, "login", { xp = 500 })
      if isAnyOn or isRight then -- so that the menu of the gear can be read
        game.type("")
        other.type("")
      end
      for _, isOpen in ipairs({ true, false, true }) do
        game.pointAtEntry()
        expectEqual("tooltip before a " .. name, game.tooltip(), entry)
        game.clickEntry(mouseButton or nil)
        expectEqual("tooltip after a " .. name, game.tooltip(), "")
        game.leaveEntry()
        expectEqual(name .. ", the options", game.options.isOpen(), isRight)
        if isRight then
          expectEqual(name .. ", the page", game.options.page:IsVisible(), true)
          game.options.close()
        else
          other.type(isGoldOn and "tracker" or isXPOn and "xp" or "")
        end
        expectEqual(name .. ", as with the command", describe(game), describe(other))
        if not isRight then expectEqual(name .. ", open", game[target]:IsVisible(), isOpen) end
      end
      expectEqual(name .. ", sounds", table.concat(game.sounds, " "), isAnyOn and not isRight and "on quit on" or "")
      expectEqual(name .. ", chat", #game.chat, 0)
      expectSameTable(name .. ", saved", other.leave(), game.leave())
    end
  end
end

do -- the target changes with the switches, also between pointing and the click
  local game = newGame()
  game.pointAtEntry()
  game.switch(false, "Gold")
  game.clickEntry("LeftButton")
  expectEqual("gold switched off before the click", game.isOpen(), true)
  game.switch(false)
  expectEntry("both switched off", game, nil, nil)
  game.switch(true, "Gold")
  expectEntry("gold switched on again", game, NO_ENTRY, nil)
  game.switch(true)
  expectEntry("both switched on again", game, NO_ENTRY, NO_ENTRY)
end

do -- closing with a click while gold is switched off and the XP session goes on
  local game = start()
  game.switch(false, "Gold")
  game.clickEntry("LeftButton")
  expectEqual("open after a click", game.isOpen(), false)
  game.pass(65)
  expectEntry("closed with a click", game, nil, "0 (gold)\nRunning: 1 Min (white)")
end

-- The tooltip of someone else stays, also when the game uses the line for another menu.
for name, act in pairs({
  leaving = function(game) game.leaveEntry() end, ["a click"] = function(game) game.clickEntry("LeftButton") end,
}) do
  local game = newGame()
  game.pointAtEntry()
  game.takeTooltip()
  act(game)
  expectEqual("the tooltip of someone else after " .. name, game.tooltip(), "Hearthstone")
  game.pointAtEntry()
  act(game)
  game.useLineAnew()
  game.clickEntry() -- by a macro
  expectEqual("the tooltip of another menu after " .. name, game.tooltip(), "ANCHOR_LEFT Another menu")
end

-- Beside the list, on the side with more room. The middle of the screen is at 682.5.
for _, case in ipairs({
  { 1300, 1, "ANCHOR_LEFT" }, { 683, 1, "ANCHOR_LEFT" }, { 682, 1, "ANCHOR_RIGHT" }, { 150, 1, "ANCHOR_RIGHT" },
  { 900, 0.7, "ANCHOR_RIGHT" }, { 600, 1.2, "ANCHOR_LEFT" }, -- the game has scaled the list with the minimap
}) do
  local game = newGame()
  game.lineRight, game.lineScale = case[1], case[2]
  game.pointAtEntry()
  expectEqual(("side of the tooltip with the line at %g, scale %g"):format(case[1], case[2]),
    game.tooltip():match("^%S+"), case[3])
end

do -- it is drawn once
  local game = resume({ runningSince = 7 }, "reload")
  game.pointAtEntry()
  local text = game.tooltip()
  game.wait(120)
  game.updateTooltip()
  expectEqual("the entry two minutes later", game.tooltip(), text)
end

-- Reset saves the session

for _, isPaused in ipairs({ false, true }) do
  local at = isPaused and " while paused" or " while running"
  local game = start()
  game.say(KILL)
  game.gain(50)
  game.turnIn(30)
  game.gain(30)
  game.gain(20) -- waits for its name
  game.pass(0.5)
  if isPaused then
    game.pass(89.5)
    game.press("Pause")
    game.pass(2 * 3600)
  else
    game.wait(89)
    game.gain(10) -- also waits, and Reset comes first
    game.pass(0.5)
  end
  game.press("Reset")
  local expected = "5000 Duskwood Anna 90 50/30/" .. (isPaused and 20 or 30) .. " 20-20"
  expectEqual("XP history after Reset" .. at, game.xpHistory(), expected)
  expectEqual("gold history after Reset of XP" .. at, #game.history(), 0)
  expect("XP tracker after Reset" .. at, game, NOTHING, SAVED .. NO_SESSION)
  local saved = game.leave()
  expectEqual("saved XP session after Reset" .. at, saved.character.xpSession, nil)
  for _, arrival in ipairs({ "login", "reload" }) do
    expectEqual("XP history after Reset" .. at .. " and a " .. arrival, newGame(saved, arrival).xpHistory(), expected)
  end
end

-- Started in Westfall at level 20. Everything after that happens in Duskwood.
do
  local game = open()
  game.pass(3) -- until nothing asks for the place any more, because the character moves without an event here
  game.zone, game.serverTime = "Westfall", 4000
  game.press("Start")
  game.gain(100)
  game.zone, game.serverTime = "Duskwood", 5000
  game.wait(60)
  game.press("Pause")
  game.press("Resume")
  for _, arrival in ipairs({ "reload", "login" }) do
    game = newGame(game.leave(), arrival, { xp = 300 })
    expectEqual("XP history after a " .. arrival .. " without Reset", game.xpHistory(), "")
    expectEqual("XP tracker after a " .. arrival .. " without Reset", game.amounts(), " 0 | 0 | 100 | 100")
  end
  game.press("Resume")
  game.reachLevel(50, 2000)
  game.wait(1)
  game.press("Reset")
  expectEqual("time and first level of Start, and its zone, which is also the longest one", game.xpHistory(),
    "4000 Westfall Anna 61 0/0/850 20-21")
end

do
  local game = open()
  game.zone = ""
  game.press("Start")
  game.gain(100)
  game.pass(60)
  game.press("Reset")
  expectEqual("the game does not know the zone", game.xpHistory(), "5000 nil Anna 60 0/0/100 20-20")
end

-- Through several zones. Start is at 4000, everything after it at 5000.
for name, journey in pairs(standIns.newJourneys(HIDDEN)) do
  for _, form in ipairs(journey.needsButtons and { "large" } or { "large", "small", "closed" }) do
    local at = ("%s, window %s"):format(name, form)
    local xp = 0
    local function earn(game)
      game.gain(100)
      xp = xp + 100
    end
    local function relog(game, arrival, place, change)
      local fields = { xp = game.session().xp }
      local saved = game.leave()
      saved.zone, saved.instance = place[1], place[2] and { place[2], place[3] }
      if change then change(saved.character.xpSession) end
      return newGame(saved, arrival, fields)
    end

    local zone, instanceName, kind = unpack(journey.start or { "The Barrens" })
    local game = open({ zone = zone, instance = instanceName and { instanceName, kind } })
    game.serverTime = 4000
    game.press("Start")
    game.serverTime = 5000
    if form == "small" then game.clickArrow("Minimize") end
    if form == "closed" then game.close() end
    game = journey.play(game, earn, relog)
    if form == "small" then game.clickArrow("Maximize") end
    if form == "closed" then game.type("xp") end
    game.press("Reset")
    expectEqual(at .. ", XP history", game.xpHistory(),
      ("4000 %s Anna %d 0/0/%d 20-20"):format(journey.zone, journey.seconds, xp))
    expectEqual(at .. ", zones", game.savedZones(), journey.zones)
  end
end

do -- "Highest level in a dungeon"
  local game = start(nil, "login", { level = 59 })
  game.pass(40)
  game.travel(15, "The Barrens", "Wailing Caverns", "party")
  game.pass(200)
  game.travel(0, "Duskwood")
  game.pass(20)
  game.travel(0, "The Barrens", "Wailing Caverns", "party")
  game.pass(100)
  game.reachLevel(0, 2000)
  expectEqual("highest level in a dungeon, zone events", game.zoneEvents(), "")
  game.pass(1200)
  game.travel(15, "The Barrens")
  game.pass(1200)
  game.press("Reset")
  expectEqual("highest level in a dungeon", game.xpHistory(), "5000 Wailing Caverns Anna 375 0/0/800 59-60")
  expectEqual("highest level in a dungeon, zones", game.savedZones(), "Wailing Caverns party 300, Duskwood 60")
end

do -- "Started at different places": each tracker notes the zones of its own session.
  local game = open({ zone = "The Barrens", instance = { "Wailing Caverns", "party" } })
  game.type("tracker")
  game.press("Start", game.tracker)
  game.fire("CHAT_MSG_MONEY", "You loot 50 Silver")
  game.pass(480)
  game.travel(20, "The Barrens")
  game.pass(600)
  game.press("Start")
  game.gain(100)
  game.pass(1200)
  game.press("Reset")
  game.press("Reset", game.tracker)
  expectEqual("started at different places, zones of XP", game.savedZones(), "The Barrens 1200")
  expectEqual("started at different places, zones of gold", standIns.listZones(game.history()[1].zones),
    "The Barrens 1800, Wailing Caverns party 480")
end

-- Another dungeon begins a new session of both trackers. The rule is tested in tests/earnings_test.lua, and the gold
-- tracker alone in tests/tracker_test.lua.

local STRATHOLME, SCHOLOMANCE = standIns.places.STRATHOLME, standIns.places.SCHOLOMANCE
local LAST_SAVED = "Your last session was saved."
local SAVED_LINES = { -- in the chat
  gold = "Baggregate: Your gold session was saved to the history. A new one started in %s.",
  xp = "Baggregate: Your XP session was saved to the history. A new one started in %s.",
  both = "Baggregate: Your gold and XP sessions were saved to the history. New ones started in %s.",
}

-- Presses Start at a place. saved, ...: more for newGame
local function startAt(place, saved, ...)
  saved = saved or {}
  saved.zone, saved.instance = place[1], place[2] and { place[2], place[3] }
  return start(saved, ...)
end
local function lootSilver(game, silver) game.fire("CHAT_MSG_MONEY", ("You loot %d Silver"):format(silver)) end
-- The two events of a door
local function arriveAt(place, game)
  game.zone, game.instance = place[1], place[2] and { place[2], place[3] }
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.fire("ZONE_CHANGED_NEW_AREA")
end

do -- the report of a tester on 2026-12-28: "Two dungeons without Reset", with both trackers
  local game = startAt(STRATHOLME)
  game.type("tracker")
  game.press("Start", game.tracker)
  lootSilver(game, 50)
  game.gain(100)
  game.wait(2400)
  local sounds = #game.sounds
  game.travel(10, unpack(SCHOLOMANCE))
  expectEqual("two dungeons without Reset, XP", game.sessions(), "Stratholme 2410 100 | Scholomance 0 0")
  expectEqual("two dungeons without Reset, gold", game.sessions(true), "Stratholme 2410 5000 | Scholomance 0 0")
  expect("two dungeons without Reset", game, "-- | 00:00:00 | -- | 0 | 0 | 0 | 0 | 0",
    LAST_SAVED .. " |  | Pause | light", "bright purple to 0.30 at 1, dark purple to 0.30 at 0.5")
  expectEqual("two dungeons without Reset, motion", game.motion(), "")
  expectEqual("two dungeons without Reset, sounds", #game.sounds, sounds)
  lootSilver(game, 30)
  game.gain(40)
  game.wait(1200)
  game.press("Reset")
  game.press("Reset", game.tracker)
  expectEqual("two dungeons, XP after Reset", game.sessions(), "Stratholme 2410 100, Scholomance 1200 40")
  expectEqual("two dungeons, gold after Reset", game.sessions(true), "Stratholme 2410 5000, Scholomance 1200 3000")
end

-- Every door, in every form, and with the place told at once or late
for name, door in pairs(standIns.newDoors(HIDDEN)) do
  for _, form in ipairs({ "large", "small", "closed" }) do
    for _, late in ipairs({ false, "second event", 1, 3 }) do
      local at = ("XP, %s, window %s, place told late: %s"):format(name, form, tostring(late))
      local game = startAt(door.stays[1][1])
      if form == "small" then game.clickArrow("Minimize") end
      if form == "closed" then game.close() end
      local sounds = #game.sounds
      standIns.playDoors(game, door.stays, late, function(amount) game.gain(amount) end)
      game.pass(0) -- so that a line of the chat that is due now is there

      local expected, chat = "", {}
      for index, session in ipairs(door.sessions) do
        expected = expected .. (index == #door.sessions and " | " or index > 1 and ", " or "") .. session
        if index > 1 then table.insert(chat, SAVED_LINES.xp:format(session:match("^(.-) %d"))) end
      end
      local actual = game.sessions()
      if late == 1 or late == 3 then -- only the length of the sessions may be another one
        actual, expected = actual:gsub("%d+ (%d+)", "%1"), expected:gsub("%d+ (%d+)", "%1")
      end
      expectEqual(at, actual, expected)
      expectEqual(at .. ", chat", table.concat(game.chat, "\n"), table.concat(chat, "\n"))
      expectEqual(at .. ", sounds", #game.sounds, sounds)
      expectEqual(at .. ", whether it is open", game.isOpen(), form ~= "closed")
      expectEqual(at .. ", what it listens to", game.zoneEvents(), "PLAYER_LEAVING_WORLD ZONE_CHANGED_NEW_AREA")
    end
  end
end

-- Between the events of a door and the second and third look at the place, which the game tells late here
for name, case in pairs({
  ["Reset"] = { function(game) game.press("Reset") end, "Stratholme 600 100" },
  ["Pause"] = { function(game) game.press("Pause") end, " | Stratholme 600 100 paused" },
  ["switched off"] = { function(game) game.switch(false) end, " | Stratholme 600 100 paused" },
  ["a reload"] = { function(game)
    local saved = game.leave()
    saved.zone, saved.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
    return newGame(saved, "reload", { xp = 300 })
  end, "Stratholme 600 100 | Scholomance 3 0" },
  ["nothing"] = { function() end, "Stratholme 601 100 | Scholomance 2 0" },
}) do
  local game = startAt(STRATHOLME)
  game.gain(100)
  game.pass(600)
  arriveAt(STRATHOLME, game) -- as the game still says
  game = case[1](game) or game
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  for _ = 1, 3 do game.pass(1) end
  expectEqual("XP between event and timer, " .. name, game.sessions(), case[2])
end

-- XP around the loading screen. Before it the session has 100 XP at 300 of 1,000, after it 30 more come. Each case:
-- what the client says during the loading screen, the event about XP that comes only after the door, if there is one,
-- and both sessions with kills/quests/other and their levels. "nothing" is an event that nobody hears.
for name, case in pairs({
  ["60 XP, told at once"] = { { "PLAYER_XP_UPDATE", { xp = 360 } }, nil, "0/0/160 20-20", "0/0/30 20" },
  ["60 XP, not told until the door"] = { { "nothing", { xp = 360 } }, nil, "0/0/100 20-20", "0/0/90 20" },
  ["60 XP, told after the door"] = { nil, { xp = 360 }, "0/0/100 20-20", "0/0/90 20" },
  ["0 of 0 at the door"] = { { "nothing", { xp = 0, xpMax = 0 } }, { xp = 360, xpMax = 1000 },
    "0/0/100 20-20", "0/0/90 20" },
  ["0 of 0 at the door, and a new level"] = { { "nothing", { xp = 0, xpMax = 0 } },
    { level = 21, xp = 50, xpMax = 2000 }, "0/0/100 20-20", "0/0/780 20" },
  ["a new level, told at once"] = { { "PLAYER_XP_UPDATE", { level = 21, xp = 50, xpMax = 2000 } }, nil,
    "0/0/850 20-21", "0/0/30 21" },
  ["a new level, not told until the door"] = { { "nothing", { level = 21, xp = 50, xpMax = 2000 } }, nil,
    "0/0/100 20-20", "0/0/780 20" },
  ["half of a new level, the maximum first"] = { { "nothing", { xpMax = 2000 } }, { level = 21, xp = 50 },
    "0/0/100 20-20", "0/0/780 20" },
  ["half of a new level, the XP first"] = { { "nothing", { xp = 50 } }, { level = 21, xpMax = 2000 },
    "0/0/100 20-20", "0/0/780 20" },
}) do
  for _, isClosed in ipairs({ false, true }) do
    local game = startAt(STRATHOLME)
    if isClosed then game.close() end
    game.gain(100)
    game.pass(600)
    game.fire("PLAYER_LEAVING_WORLD")
    if case[1] then game.change(case[1][1], case[1][2]) end
    arriveAt(SCHOLOMANCE, game)
    if case[2] then game.change("PLAYER_XP_UPDATE", case[2]) end
    game.pass(5)
    game.gain(30)
    game.pass(5)
    if isClosed then game.type("xp") end
    game.press("Pause")
    local session = game.session()
    expectEqual("XP at a door, " .. name, game.xpHistory(), "5000 Stratholme Anna 600 " .. case[3])
    expectEqual("XP at a door, the new session, " .. name, ("%d/%d/%d %d"):format(session.kills, session.quests,
      session.other, session.startLevel), case[4])
  end
end

-- XP that the game has told nobody about, together with a new level. At the door nothing reads the bar: with other XP
-- beside it, half of a new level looks like a whole one, and a level that ends at just the XP of the door like half of
-- one. Each case: what is gained before, the bar at the door, the event after it, and the XP of both sessions
for name, case in pairs({
  ["the new maximum is there first"] = { 100, { xp = 400, xpMax = 1100 }, { level = 21, xp = 5 }, 100, 705 },
  ["the new level ends at the XP of the door"] = { 10, { xp = 250 }, { level = 21, xp = 250, xpMax = 1100 }, 10, 1040 },
}) do
  local game = startAt(STRATHOLME) -- at 200 of 1,000 XP
  game.gain(case[1])
  game.pass(600)
  game.fire("PLAYER_LEAVING_WORLD")
  game.change("nothing", case[2])
  arriveAt(SCHOLOMANCE, game)
  game.change("PLAYER_XP_UPDATE", case[3])
  game.wait(5)
  expectEqual("XP told by nobody at a door, " .. name, game.sessions(),
    ("Stratholme 600 %d | Scholomance 5 %d"):format(case[4], case[5]))
end

do -- "XP without a name yet", and a name whose XP comes only after the door
  local game = startAt(STRATHOLME)
  game.pass(600)
  game.gain(60)
  game.say("Young Wolf dies, you gain 90 experience.")
  arriveAt(SCHOLOMANCE, game)
  expectEqual("XP without a name yet", game.xpHistory(), "5000 Stratholme Anna 600 60/0/0 20-20")
  game.gain(30)
  game.pass(2)
  game.press("Pause")
  expectEqual("XP whose name came before the door", game.amounts(), " 0 | 0 | 30 | 30")

  game = startAt(STRATHOLME)
  game.pass(600)
  game.gain(60)
  arriveAt(SCHOLOMANCE, game)
  expectEqual("XP without a name", game.xpHistory(), "5000 Stratholme Anna 600 0/0/60 20-20")
  expectEqual("XP without a name, the new session", game.amounts(), " 0 | 0 | 0 | 0")
end

for _, isClosed in ipairs({ false, true }) do -- the highest level reached in the loading screen: nothing is saved
  local game = startAt(STRATHOLME, nil, "login", { level = 59 })
  game.type("tracker")
  game.press("Start", game.tracker)
  if isClosed then game.close() end
  lootSilver(game, 5)
  game.gain(100)
  game.pass(600)
  game.fire("PLAYER_LEAVING_WORLD")
  game.change("nothing", { level = 60, xp = 0, xpMax = 0 })
  arriveAt(SCHOLOMANCE, game)
  for _ = 1, 3 do game.pass(1) end
  if isClosed then game.type("xp") end
  expectEqual("the highest level at a door", game.sessions(), " | Stratholme 600 800 paused")
  expectEqual("the highest level at a door, words", game.words(), " | Max Level | Resume disabled")
  expectEqual("the highest level at a door, chat", table.concat(game.chat), SAVED_LINES.gold:format("Scholomance"))
end

-- A long random way with XP in fights and in loading screens, new levels, and a bar that is unknown or tells only half
-- at the door. Some doors come in a pause, with a click behind them. The XP of all sessions is what the bar has gained,
-- without that of the pauses.
do
  local seed = 1
  local function random(limit) -- from 1 to limit, and the same on every computer
    seed = seed * 16807 % 2147483647
    return seed % limit + 1
  end
  local places, lates, sessions = {}, { false, "second event", 1, 3 }, 0
  for _, name in ipairs({ "PLAGUELANDS", "STRATHOLME", "SCHOLOMANCE", "MONASTERY", "CORE", "VALLEY" }) do
    table.insert(places, standIns.places[name])
  end
  for round = 1, 20 do
    local game = startAt(STRATHOLME)
    local bar, gained = { level = 20, xp = 200, xpMax = 1000 }, 0
    -- event: "PLAYER_XP_UPDATE", or "nothing" if the client tells nobody
    local function gain(event)
      local amount = random(300)
      gained, bar.xp = gained + amount, bar.xp + amount
      if bar.xp >= bar.xpMax then
        bar.level, bar.xp, bar.xpMax = bar.level + 1, bar.xp - bar.xpMax, bar.xpMax + 100
      end
      game.change(event, bar)
    end
    for _ = 1, 60 do
      local act = random(5)
      if act == 5 then
        game.change("PLAYER_XP_UPDATE", bar)
        game.press("Pause")
        local before, paused = gained, game.sessions()
        gain("PLAYER_XP_UPDATE")
        game.goTo(places[random(#places)], lates[random(#lates)])
        gain("nothing")
        gained = before
        expectEqual("XP added up, the pause", game.sessions(), paused)
        game.press(game.mainWord()) -- "Start" or "Resume"
        assert(#game.xpEntries() - select(2, paused:gsub("[,|]", "")) <= 1, "two XP sessions at one click")
      elseif act == 1 then
        gain("PLAYER_XP_UPDATE")
        if random(2) == 1 then game.say(KILL) end
      elseif act == 2 then
        game.wait(random(50))
      elseif act == 3 then
        gain("nothing")
        game.pass(random(3) - 1)
      else
        local before, known = #game.xpEntries(), random(4)
        if known == 1 then game.change("nothing", { xp = 0, xpMax = 0 }) end
        if known == 2 then
          -- Never the second new level that nobody was told about: between two readings only one counts.
          if bar.xpMax ~= game.session().xpMax then game.change("PLAYER_XP_UPDATE", bar) end
          game.change("nothing", { xpMax = bar.xpMax + 100 })
        end
        game.goTo(places[random(#places)], lates[random(#lates)])
        if known == 2 then -- the level that the maximum has told, never with the XP of the last reading
          local xp = game.session().xp == 7 and 8 or 7
          gained, bar.level, bar.xp, bar.xpMax = gained + bar.xpMax - bar.xp + xp, bar.level + 1, xp, bar.xpMax + 100
        end
        game.change("PLAYER_XP_UPDATE", bar)
        assert(#game.xpEntries() - before <= 1, "two XP sessions at one door")
      end
    end
    game.change("PLAYER_XP_UPDATE", bar)
    game.press("Pause")
    local session, sum = game.session(), 0
    for _, entry in ipairs(game.xpEntries()) do sum = sum + entry.kills + entry.quests + entry.other end
    expectEqual("XP added up, round " .. round, sum + session.kills + session.quests + session.other, gained)
    sessions = sessions + #game.xpEntries()
  end
  assert(sessions > 60, "too little happens: " .. sessions)
end

-- "What the tracker says about it"

local function enterScholomance(xp)
  local game = startAt(STRATHOLME)
  game.gain(xp or 50)
  game.pass(600)
  arriveAt(SCHOLOMANCE, game)
  return game
end

do -- "The first five minutes", a pause, Reset and the next Start
  local game = enterScholomance()
  local size = game.size()
  game.wait(70)
  expectEqual("the last XP session was saved", game.words(), LAST_SAVED .. " |  | Pause | light")
  game.press("Pause")
  game.wait(900)
  expectEqual("the last XP session was saved, paused", game.words(), LAST_SAVED .. " | Paused | Resume")
  game.press("Resume")
  game.wait(229)
  expectEqual("the last XP session was saved, 299 seconds", game.words(), LAST_SAVED .. " |  | Pause | light")
  game.wait(1)
  expectEqual("the last XP session was saved, five minutes", game.words(), " |  | Pause | light")
  expectEqual("the size with the sentence and without", game.size(), size)

  game = enterScholomance()
  game.gain(50)
  game.wait(180)
  game.press("Reset")
  expectEqual("Reset of XP within the five minutes", game.words(), SAVED .. NO_SESSION)
  game.press("Start")
  expectEqual("the Start after it", game.words(), FIRST_MINUTE .. " |  | Pause | light")

  game = enterScholomance()
  local saved = game.leave()
  saved.zone, saved.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  game = newGame(saved, "reload", { xp = 250 })
  expectEqual("a reload within the five minutes", game.words(), FIRST_MINUTE .. " |  | Pause | light")
end

do -- the small form, and at the highest level nothing
  local game = enterScholomance()
  game.clickArrow("Minimize")
  game.pointAt("window")
  local function expectNotes(name, notes)
    game.updateTooltip()
    expectEqual(name, game.tooltip():match("Other: 0 %(gold%)(.*)$"), notes)
  end
  expectNotes("small XP tracker at the door", "\n\n" .. LAST_SAVED .. " (white)\n" .. FIRST_MINUTE .. " (white)")
  game.wait(70)
  expectNotes("small XP tracker after a minute", "\n\n" .. LAST_SAVED .. " (white)")
  game.wait(230)
  expectNotes("small XP tracker after five minutes", "")

  game = startAt(STRATHOLME, nil, "login", { level = 59 })
  game.gain(50)
  game.pass(600)
  arriveAt(SCHOLOMANCE, game)
  game.wait(10)
  game.reachLevel(0, 0)
  expectEqual("the highest level after a door", game.words(), " | Max Level | Resume disabled")
end

do -- "Under 1 XP per hour", and nothing at all
  for xp, case in pairs({ [0] = { 1, NOTHING_COUNTED }, [2] = { 2.5, TOO_LITTLE } }) do
    for _, scale in ipairs({ 1, 2 }) do
      local game = startAt(STRATHOLME)
      game.setScale(scale)
      game.gain(xp)
      game.pass(case[1] * 3600)
      local size, note = game.size(), case[2]
      game.goTo(SCHOLOMANCE)
      expectEqual(xp .. " XP, sessions", game.sessions(), " | Scholomance 3 0")
      expectEqual(xp .. " XP, words", game.words(), note .. " |  | Pause | light")
      expectEqual(xp .. " XP, chat", #game.chat, 0)
      expectEqual(xp .. " XP, size", game.size(), size)
      game.clickArrow("Minimize")
      game.pointAt("window")
      expectEqual(xp .. " XP, small", game.tooltip():match("Other: 0 %(gold%)(.*)$"),
        "\n\n" .. note .. " (white)\n" .. FIRST_MINUTE .. " (white)")
      game.pointAt()
      game.clickArrow("Maximize")
      game.wait(296)
      expectEqual(xp .. " XP, 299 seconds", game.words(), note .. " |  | Pause | light")
      game.wait(1)
      expectEqual(xp .. " XP, five minutes", game.words(), " |  | Pause | light")
      game.press("Reset")
      game.press("Start")
      expectEqual(xp .. " XP, Start after Reset", game.words(), FIRST_MINUTE .. " |  | Pause | light")
    end
  end
end

-- "Paused in another dungeon", in both forms. The click is that on the button of the form.

local START_SAVES = "Start saves this session first."

local function clickButton(game, form, word)
  expectEqual("the word on the button", game.mainWord(), word)
  if form == "small" then game.clickPlay() else game.press(word) end
end
-- A session from Stratholme that is paused. ...: as for startAt
local function pauseInStratholme(form, xp, seconds, ...)
  local game = startAt(STRATHOLME, ...)
  if form == "small" then game.clickArrow("Minimize") end
  if xp > 0 then game.gain(xp) end
  game.pass(seconds)
  clickButton(game, form, "Pause")
  return game
end
-- What the window says of a paused session. word: on the large button. note: "" for none
local function expectPaused(name, game, form, word, note)
  name = name .. ", window " .. form
  expectEqual(name .. ", words", game.words(), note .. " | Paused | " .. word)
  if form == "large" then return end
  game.pointAt("play")
  expectEqual(name .. ", play button", game.tooltip():match("4 %-4 (.*)$"), note == START_SAVES and note or word)
  game.pointAt("window")
  expectEqual(name .. ", tooltip", game.tooltip():match("Other: %d+ %(gold%)(.*)$"),
    note == "" and "" or "\n\n" .. note .. " (white)")
  game.pointAt()
end

for _, form in ipairs({ "large", "small" }) do
  for _, late in ipairs({ false, "second event", 1, 3 }) do -- "Paused on the way to another dungeon"
    for _, isClosed in ipairs({ false, true }) do
      local at = (", window %s, place told late: %s, closed: %s"):format(form, tostring(late), tostring(isClosed))
      local game = pauseInStratholme(form, 100, 1800)
      expectPaused("XP paused in Stratholme" .. at, game, form, "Resume", "")
      if isClosed then game.close() end
      local size, sounds = game.size(), #game.sounds
      game.goTo(SCHOLOMANCE, late)
      game.gain(70)
      game.wait(600)
      if isClosed then game.type("xp") end
      expectPaused("XP paused in Scholomance" .. at, game, form, "Start", START_SAVES)
      expectEqual("XP of a pause in another dungeon" .. at, game.sessions(), " | Stratholme 1800 100 paused")
      expectEqual("XP of a pause, size" .. at, game.size(), size)
      expectEqual("XP of a pause, sounds" .. at, #game.sounds, sounds + (isClosed and 1 or 0))
      expectEqual("XP of a pause, chat" .. at, #game.chat, 0)

      sounds = #game.sounds
      clickButton(game, form, "Start")
      expectEqual("XP, a click there" .. at, game.sessions(), "Stratholme 1800 100 | Scholomance 0 0")
      expectEqual("XP, a click there, sounds" .. at, table.concat(game.sounds, " ", sounds + 1), "on")
      expectChat("XP, a click there" .. at, game, SAVED_LINES.xp:format("Scholomance"))
      expectEqual("XP, a click there, words" .. at, game.words(), LAST_SAVED .. " |  | Pause | light")
      expectEqual("XP, a click there, size" .. at, game.size(), size)
      expectEqual("XP, a click there, motion" .. at, game.motion(), "")
      game.gain(40)
      game.wait(10)
      expectEqual("XP after the click" .. at, game.sessions(), "Stratholme 1800 100 | Scholomance 10 40")
      expectEqual("XP after the click, lines in the chat" .. at, #game.chat, 1)
    end
  end

  -- "XP during the pause"
  local game = pauseInStratholme(form, 100, 1800, nil, "login", { level = 57 })
  game.gain(50)
  game.goTo(SCHOLOMANCE)
  game.reachLevel(30, 2000)
  expectPaused("a new level in the pause", game, form, "Start", START_SAVES)
  clickButton(game, form, "Start")
  expectEqual("a new level in the pause, the old session", game.xpHistory(), "5000 Stratholme Anna 1800 0/0/100 57-57")
  expectEqual("a new level in the pause, the new one", ("%d %d %d of %d"):format(game.session().startLevel,
    game.session().level, game.session().xp, game.session().xpMax), "58 58 30 of 2000")
  game.gain(20)
  game.wait(5) -- until it has no name for good
  expectEqual("a new level in the pause, sessions", game.sessions(), "Stratholme 1800 100 | Scholomance 5 20")

  -- The click does nothing while the game does not know the XP.
  game = pauseInStratholme(form, 100, 1800)
  game.goTo(SCHOLOMANCE)
  game.change("nothing", { xp = 0, xpMax = 0 })
  local sounds = #game.sounds
  clickButton(game, form, "Start")
  expectPaused("XP that is not known at the click", game, form, "Start", START_SAVES)
  expectEqual("XP that is not known at the click, sessions", game.sessions(), " | Stratholme 1800 100 paused")
  expectEqual("XP that is not known at the click, sounds", #game.sounds, sounds)
  game.change("PLAYER_XP_UPDATE", { xp = 350, xpMax = 1000 })
  clickButton(game, form, "Start")
  game.gain(10)
  game.wait(5)
  expectEqual("XP that is known at the next click", game.sessions(), "Stratholme 1800 100 | Scholomance 5 10")

  -- The click goes by the place at that moment and not by the word, which the last loading screen has left.
  game = pauseInStratholme(form, 100, 1800)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  clickButton(game, form, "Resume")
  expectEqual("XP, Resume where a new session begins", game.sessions(), "Stratholme 1800 100 | Scholomance 0 0")
  game = pauseInStratholme(form, 100, 1800)
  game.goTo(SCHOLOMANCE)
  game.zone, game.instance = STRATHOLME[1], { STRATHOLME[2], STRATHOLME[3] }
  game.gain(70)
  clickButton(game, form, "Start")
  game.gain(5)
  game.wait(5)
  expectEqual("XP, Start where the session goes on", game.sessions(), " | Stratholme 1805 105")
  expectEqual("XP, Start where the session goes on, chat", #game.chat, 0)

  -- "Out again without a click"
  game = pauseInStratholme(form, 100, 1800)
  for _, place in ipairs({ standIns.places.PLAGUELANDS, STRATHOLME }) do
    game.goTo(SCHOLOMANCE)
    expectPaused("XP in Scholomance", game, form, "Start", START_SAVES)
    game.goTo(place)
    expectPaused("XP out again", game, form, "Resume", "")
  end
  clickButton(game, form, "Resume")
  expectEqual("XP out again, sessions", game.sessions(), " | Stratholme 1800 100")

  -- "Login in another dungeon", and a session of v0.0.17-alpha, whose places are known, but not its last dungeon
  game = pauseInStratholme(form, 100, 1800)
  clickButton(game, form, "Resume")
  local saved = game.leave()
  saved.zone, saved.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  for _, isOlder in ipairs({ false, true }) do
    if isOlder then saved.character.xpSession.dungeon = nil end
    game = newGame(saved, "login", { xp = 300 })
    expectPaused("XP after a login in another dungeon", game, form, "Start", START_SAVES)
    clickButton(game, form, "Start")
    expectEqual("XP after a login in another dungeon, sessions", game.sessions(),
      "Stratholme 1800 100 | Scholomance 0 0")
  end

  -- "Paused with less than a minute", and with nothing or too little to save
  game = pauseInStratholme(form, 100, 40)
  game.goTo(SCHOLOMANCE)
  expectPaused("XP under a minute", game, form, "Resume", FIRST_MINUTE)
  clickButton(game, form, "Resume")
  expectEqual("XP under a minute, sessions", game.sessions(), " | Stratholme 40 100")
  expectEqual("XP under a minute, the last dungeon", game.session().dungeon.name, "Scholomance")
  for xp, seconds in pairs({ [0] = 600, [2] = 2.5 * 3600 }) do
    game = pauseInStratholme(form, xp, seconds)
    game.goTo(SCHOLOMANCE)
    expectPaused(xp .. " XP", game, form, "Start", "")
    clickButton(game, form, "Start")
    expectEqual(xp .. " XP, sessions", game.sessions(), " | Scholomance 0 0")
    expectEqual(xp .. " XP, words", game.words(), (xp == 0 and NOTHING_COUNTED or TOO_LITTLE) .. " |  | Pause | light")
    game.wait(5)
    expectEqual(xp .. " XP, lines in the chat", #game.chat, 0)
  end

  -- "Tracker switched off", and "Paused in a third dungeon"
  game = pauseInStratholme(form, 100, 1800)
  game.switch(false)
  game.goTo(SCHOLOMANCE)
  game.switch(true)
  expectPaused("XP switched off in between", game, form, "Start", START_SAVES)
  clickButton(game, form, "Start")
  game.wait(120)
  clickButton(game, form, "Pause")
  game.goTo(standIns.places.CORE)
  expectPaused("XP in a third dungeon, nothing to save", game, form, "Start", LAST_SAVED)
  game.goTo(SCHOLOMANCE)
  clickButton(game, form, "Resume")
  game.gain(10)
  clickButton(game, form, "Pause")
  expectPaused("XP before a third dungeon", game, form, "Resume", LAST_SAVED)
  game.goTo(standIns.places.CORE)
  expectPaused("XP in a third dungeon", game, form, "Start", START_SAVES)

  -- "Highest level": the session has stopped by itself, or the level is reached in a pause while the player points at
  -- the button that said "Start".
  for _, isPaused in ipairs({ false, true }) do
    game = startAt(STRATHOLME, nil, "login", { level = 59 })
    if form == "small" then game.clickArrow("Minimize") end
    game.gain(100)
    game.pass(1800)
    if isPaused then
      clickButton(game, form, "Pause")
      game.goTo(SCHOLOMANCE)
      expectPaused("before the highest level", game, form, "Start", START_SAVES)
      if form == "small" then game.pointAt("play") end
    end
    game.reachLevel(0, 0)
    for _ = 1, 2 do
      expectEqual("the highest level in another dungeon", game.words(), " | Max Level | Resume disabled")
      if form == "small" then
        game.updateTooltip()
        expectEqual("the highest level, play button", game.tooltip(), "")
        game.pointAt("window")
        expectEqual("the highest level, tooltip", game.tooltip():match("Other: %d+ %(gold%)(.*)$"), "")
        game.pointAt("play")
      end
      game.goTo(SCHOLOMANCE)
    end
    expectEqual("the highest level in another dungeon, sessions", game.sessions(),
      isPaused and " | Stratholme 1800 100 paused" or " | Stratholme 1800 800 paused")
    expectEqual("the highest level in another dungeon, chat", #game.chat, 0)
  end
end

do -- The line in the chat after a click, with both trackers paused, and with gold running at the same door
  local function startBoth()
    local game = startAt(STRATHOLME)
    game.type("tracker")
    game.press("Start", game.tracker)
    lootSilver(game, 5)
    game.gain(100)
    game.pass(600)
    game.press("Pause")
    return game
  end
  local game = startBoth()
  game.press("Pause", game.tracker)
  game.goTo(SCHOLOMANCE)
  game.press("Start", game.tracker)
  expectChat("a click in the gold tracker", game, SAVED_LINES.gold:format("Scholomance"))
  game.press("Start")
  expectChat("and one in the XP tracker", game,
    (SAVED_LINES.gold .. "\n" .. SAVED_LINES.xp):format("Scholomance", "Scholomance"))
  game.wait(5)
  expectEqual("both clicks, lines in the chat", #game.chat, 2)

  game = startBoth()
  game.fire("PLAYER_LEAVING_WORLD")
  arriveAt(SCHOLOMANCE, game)
  game.pass(1)
  game.press("Start")
  expectChat("a click a second after the door", game, SAVED_LINES.both:format("Scholomance"))
  game.wait(5)
  expectEqual("a click a second after the door, lines in the chat", #game.chat, 1)
  expectEqual("a click a second after the door, gold", game.sessions(true), "Stratholme 600 500 | Scholomance 6 0")
end

do -- If saving fails at the click, the session stays paused, and the next click tries again.
  local game = pauseInStratholme("large", 100, 600, { account = { xpHistory = {
    { zone = "Duskwood", character = "Anna", seconds = 60, kills = 100, quests = 0, other = 0, level = 20 },
  } } })
  game.goTo(SCHOLOMANCE)
  expectEqual("a click with a damaged history works", pcall(game.press, "Start"), false)
  game.gain(50)
  expectPaused("XP after a failed click", game, "large", "Start", START_SAVES)
  game.xpEntries()[1].startedAt = 5
  game.press("Start")
  expectEqual("the second click saves the XP session", game.sessions(),
    "Duskwood 60 100, Stratholme 600 100 | Scholomance 0 0")
end

-- If saving fails at a door, the session goes on and counts, and the next look at the place tries again.
do
  local game = startAt(STRATHOLME, { account = { xpHistory = {
    { zone = "Duskwood", character = "Anna", seconds = 60, kills = 100, quests = 0, other = 0, level = 20 },
  } } })
  game.gain(100)
  game.pass(600)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  expectEqual("a door with a damaged history works", pcall(game.fire, "ZONE_CHANGED_NEW_AREA"), false)
  game.gain(50)
  game.xpEntries()[1].startedAt = 5
  game.pass(1)
  expectEqual("the next look saves the XP session", game.sessions(),
    "Duskwood 60 100, Stratholme 601 150 | Scholomance 0 0")
end

-- "The line in the chat", with both trackers. Each case: XP and silver that are earned, how much later XP is started,
-- and both kinds of sessions after the door, and the key of the line, nil for none
for name, case in pairs({
  ["Both trackers at one door"] = { 100, 5, 0, "Stratholme 1205 100 | Scholomance 3 0",
    "Stratholme 1205 500 | Scholomance 3 0", "both" },
  ["Gold but no XP"] = { 0, 5, 0, " | Scholomance 3 0", "Stratholme 1205 500 | Scholomance 3 0", "gold" },
  ["XP but no gold"] = { 100, 0, 0, "Stratholme 1205 100 | Scholomance 3 0", " | Scholomance 3 0", "xp" },
  ["Nothing was saved"] = { 0, 0, 0, " | Scholomance 3 0", " | Scholomance 3 0" },
  ["Started at different times"] = { 100, 5, 1170, " | Stratholme 38 100", "Stratholme 1205 500 | Scholomance 3 0",
    "gold" },
  ["Only one tracker runs"] = { 0, 5, nil, "", "Stratholme 1205 500 | Scholomance 3 0", "gold" },
}) do
  for _, isOpen in ipairs({ true, false }) do
    local game = open({ zone = STRATHOLME[1], instance = { STRATHOLME[2], STRATHOLME[3] } })
    game.type("tracker")
    game.press("Start", game.tracker)
    game.pass(case[3] or 0)
    if case[3] then game.press("Start") end
    if case[1] > 0 then game.gain(case[1]) end
    if case[2] > 0 then lootSilver(game, case[2]) end
    game.pass(1200 - (case[3] or 0))
    if not isOpen then
      game.type("tracker")
      game.type("xp")
    end
    game.fire("PLAYER_LEAVING_WORLD")
    game.pass(5)
    arriveAt(SCHOLOMANCE, game)
    game.pass(1)
    game.pass(1.9)
    expectChat(name .. ", before three seconds", game, "")
    game.pass(0.1)
    expectChat(name, game, case[6] and SAVED_LINES[case[6]]:format("Scholomance") or "")
    expectEqual(name .. ", XP", game.sessions(), case[4])
    expectEqual(name .. ", gold", game.sessions(true), case[5])
    game.wait(20)
    expectEqual(name .. ", lines in the chat", #game.chat, case[6] and 1 or 0)
  end
end

do -- "Reload right after the door"
  local game = enterScholomance()
  game.pass(2)
  local saved = game.leave()
  saved.zone, saved.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  game = newGame(saved, "reload", { xp = 250 })
  game.wait(10)
  expectChat("a reload right after the door", game, "")
  expectEqual("a reload right after the door, sessions", game.sessions(), "Stratholme 600 50 | Scholomance 12 0")
end

do -- What waits is written once, also when the trackers report two seconds apart, or one of them after a click.
  local game = newGame()
  game.pass(10)
  game.tellSplit("gold", "Scholomance")
  game.pass(2)
  game.tellSplit("xp", "Scholomance")
  expectChat("two seconds apart, before three seconds", game, "")
  game.pass(1)
  expectChat("two seconds apart", game, SAVED_LINES.both:format("Scholomance"))
  game.wait(10)
  expectEqual("two seconds apart, lines", #game.chat, 1)

  game.tellSplit("gold", "Stratholme")
  game.pass(1)
  game.tellSplit("xp", "Stratholme", true)
  expectEqual("at once, with what waits", game.chat[2], SAVED_LINES.both:format("Stratholme"))
  game.wait(10)
  game.tellSplit("xp", "100% Stratholme", true)
  expectEqual("at once", game.chat[3], SAVED_LINES.xp:format("100% Stratholme"))
  game.wait(10)
  expectEqual("at once, lines", #game.chat, 3)
end

-- Two doors within three seconds: one tracker has its new session at the first, the other one only at the second,
-- because it had less than a minute, or because it was paused and is started there with a click. Each line names its
-- own dungeon, none is lost, and none comes twice.
for _, isGoldFirst in ipairs({ true, false }) do
  for _, isClick in ipairs({ false, true }) do
    local at = (", gold first: %s, click: %s"):format(tostring(isGoldFirst), tostring(isClick))
    local game = open({ zone = STRATHOLME[1], instance = { STRATHOLME[2], STRATHOLME[3] } })
    game.type("tracker")
    local first, second = game.tracker, nil -- nil: the XP window
    local firstLine, secondLine = SAVED_LINES.gold, SAVED_LINES.xp
    if not isGoldFirst then
      first, second, firstLine, secondLine = second, first, secondLine, firstLine
    end
    game.press("Start", first)
    game.pass(600)
    game.press("Start", second)
    lootSilver(game, 5)
    game.gain(100)
    game.pass(isClick and 60 or 59)
    if isClick then game.press("Pause", second) end
    arriveAt(SCHOLOMANCE, game)
    game.pass(1)
    game.pass(1)
    expectChat("two doors, before the second" .. at, game, "")
    arriveAt(standIns.places.CORE, game)
    if isClick then game.press("Start", second) end
    local one = firstLine:format("Scholomance")
    local both = one .. "\n" .. secondLine:format("Molten Core")
    expectChat("two doors, at the second" .. at, game, isClick and both or one)
    game.pass(1) -- three seconds after the first door
    game.pass(1.9)
    expectChat("two doors, before three seconds" .. at, game, isClick and both or one)
    game.pass(0.1)
    expectChat("two doors" .. at, game, both)
    game.wait(10)
    expectEqual("two doors, lines" .. at, #game.chat, 2)
    expectEqual("two doors, entries" .. at, #game.history() .. " " .. #game.xpEntries(), "1 1")
  end
end

do -- One door, and XP two seconds after gold, because its history could not take the entry before: one line for both
  local game = startAt(STRATHOLME, { account = { xpHistory = {
    { zone = "Duskwood", character = "Anna", seconds = 60, kills = 100, quests = 0, other = 0, level = 20 },
  } } })
  game.type("tracker")
  game.press("Start", game.tracker)
  lootSilver(game, 5)
  game.gain(100)
  game.pass(600)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  expectEqual("the first event", pcall(game.fire, "PLAYER_ENTERING_WORLD", false, false), false)
  expectEqual("a second later", pcall(game.pass, 1), false)
  expectEqual("the second event", pcall(game.fire, "ZONE_CHANGED_NEW_AREA"), false)
  game.xpEntries()[1].startedAt = 5
  expectEqual("one door, only gold", game.sessions(true) .. ", " .. #game.xpEntries(),
    "Stratholme 600 500 | Scholomance 1 0, 1")
  game.pass(1)
  expectEqual("one door, XP two seconds later", game.sessions(),
    "Duskwood 60 100, Stratholme 602 100 | Scholomance 0 0")
  expectChat("one door, two seconds apart, before three seconds", game, "")
  game.pass(1)
  expectChat("one door, two seconds apart", game, SAVED_LINES.both:format("Scholomance"))
  game.wait(10)
  expectEqual("one door, two seconds apart, lines", #game.chat, 1)
end

-- "Running during the update" in a dungeon, with a session that v0.0.7-alpha has started, which notes no zone, and one
-- that knows the zone of Start but no others. The next session notes its zones.
for name, case in pairs({
  ["v0.0.7-alpha"] = { {}, "5000 nil Anna 7200 4000/1500/600 nil-20" },
  ["before the zones"] = { { startedAt = 4000, zone = "The Barrens", startLevel = 19 },
    "4000 The Barrens Anna 7200 4000/1500/600 19-20" },
}) do
  for _, arrival in ipairs({ "login", "reload" }) do
    local at = (", %s, after a %s"):format(name, arrival)
    local session = newSession(case[1])
    session.runningSince = arrival == "reload" and 7 or nil
    local game = newGame({
      character = { xpSession = session }, zone = "The Barrens", instance = { "Wailing Caverns", "party" },
    }, arrival, { xp = 500 })
    expectEqual("updated in a dungeon" .. at, game.values(),
      "6,000 | 01:00:00 | 5 Min | 0 | 4,000 | 1,500 | 500 | 6,000")
    if arrival == "login" then game.press("Resume") end
    game.gain(100)
    game.pass(1800)
    game.travel(10, "The Barrens")
    game.travel(10, "The Barrens", "Wailing Caverns", "party")
    game.pass(1780)
    game.press("Reset")
    expectEqual("updated in a dungeon, XP history" .. at, game.xpHistory(), case[2])
    expectEqual("updated in a dungeon, zones" .. at, game.savedZones(), "none")

    game.serverTime = 6000
    game.press("Start")
    game.gain(50)
    game.pass(100)
    game.press("Reset")
    expectEqual("the session after the update, XP history" .. at, game.xpHistory(),
      "6000 Wailing Caverns Anna 100 0/0/50 20-20, " .. case[2])
    expectEqual("the session after the update, zones" .. at, game.savedZones(), "Wailing Caverns party 100")
  end
end

do -- when it listens to changes of the zone
  local BOTH = "PLAYER_LEAVING_WORLD ZONE_CHANGED_NEW_AREA"
  local game = open()
  expectEqual("zone events without a session", game.zoneEvents(), "")
  game.press("Start")
  expectEqual("zone events while running", game.zoneEvents(), BOTH)
  game.close()
  expectEqual("zone events while running, window closed", game.zoneEvents(), BOTH)
  game.type("xp")
  game.press("Pause")
  expectEqual("zone events while paused", game.zoneEvents(), "")
  game.travel(5, "Orgrimmar")
  expectEqual("zones after a loading screen while paused", standIns.listZones(game.session().zones), "Duskwood 0")
  game.press("Resume")
  expectEqual("zone events after Resume", game.zoneEvents(), BOTH)

  -- They never lead to a reading of the XP bar: it has moved here, and no event about it has come yet.
  game.change("nothing", { xp = 300 })
  game.walk("Ashenvale")
  game.travel(5, "The Barrens")
  expectEqual("the last reading after zone events", game.session().xp, 200)
  game.gain(0)
  expectEqual("the last reading after an event about XP", game.session().xp, 300)

  local saved = game.leave()
  expectEqual("zone events after a reload", newGame(saved, "reload").zoneEvents(), BOTH)
  expectEqual("zone events after a login", newGame(saved, "login").zoneEvents(), "")
  game.switch(false)
  expectEqual("zone events while switched off", game.zoneEvents(), "")
  game.switch(true)
  game.press("Resume")
  game.press("Reset")
  expectEqual("zone events after Reset", game.zoneEvents(), "")
end

-- A session that v0.0.7-alpha has started, and what else it has saved
for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local game = newGame({
    character = { xpSession = newSession({ runningSince = 7 }) }, account = { hiddenQualities = {}, history = {} },
  }, arrival, { xp = 500 })
  expect("updated during a session" .. at, game, "6,000 | 01:00:00 | 5 Min | 0 | 4,000 | 1,500 | 500 | 6,000",
    arrival == "login" and " | Paused | Resume" or " |  | Pause | light")
  if arrival == "login" then game.press("Resume") end
  game.gain(60)
  game.wait(30)
  game.press("Reset")
  expect("updated during a session, reset" .. at, game, NOTHING, SAVED .. NO_SESSION)
  expectEqual("updated during a session, XP history" .. at, game.xpHistory(), "5000 nil Anna 3630 4000/1500/560 nil-20")
end

-- A pause in which the character gains levels
for name, case in pairs({
  ["never resumed"] = { function() end, 60, "20-20" },
  ["resumed, no XP after it"] = { function(game)
    game.press("Resume")
    game.pass(10)
  end, 70, "20-23" },
  ["resumed and paused again"] = { function(game)
    game.press("Resume")
    game.press("Pause")
    game.reachLevel(10, 5000)
  end, 60, "20-23" },
}) do
  local game = start()
  game.gain(100)
  game.pass(60)
  game.press("Pause")
  for level = 1, 3 do game.reachLevel(level, 1000 + level * 1000) end
  case[1](game)
  game.press("Reset")
  expectEqual("levels gained in a pause, " .. name, game.xpHistory(),
    ("5000 Duskwood Anna %d 0/0/100 %s"):format(case[2], case[3]))
end

do -- "At the highest level"
  local game = start(nil, "login", { level = 59 })
  game.wait(60)
  game.reachLevel(0, 2000)
  game.press("Reset")
  local words = SAVED .. " | Max Level | Start disabled | no Reset"
  expect("reset at the highest level", game, "-- | -- | -- | -- | -- | -- | -- | --", words, "no lines")
  expectEqual("reset at the highest level, XP history", game.xpHistory(), "5000 Duskwood Anna 60 0/0/800 59-60")
  game.close()
  game.type("xp")
  expectEqual("reset at the highest level, opened again", game.words(), words)
  game = newGame(game.leave(), "reload", { level = 60, xp = 0, xpMax = 0 })
  expectEqual("reset at the highest level, after a reload", game.words(), " | Max Level | Start disabled | no Reset")
end

do -- "Two characters". The one who started first resets last.
  local game = open()
  game.serverTime = 3000
  game.press("Start")
  game.gain(100)
  game.pass(60)
  local first = game.leave()
  game = open({ account = first.account }, "login", { level = 52 })
  game.player = "Berta"
  game.press("Start")
  game.gain(200)
  game.pass(120)
  game.press("Reset")
  local second = game.leave()
  expectEqual("two characters, the second one", game.xpHistory(), "5000 Duskwood Berta 120 0/0/200 52-52")
  game = newGame({ account = second.account, character = first.character }, "login", { xp = 300 })
  game.press("Reset")
  local expected = "5000 Duskwood Berta 120 0/0/200 52-52, 3000 Duskwood Anna 60 0/0/100 20-20"
  expectEqual("two characters, the first one", game.xpHistory(), expected)
  expectEqual("two characters, the second one again",
    newGame({ account = game.leave().account, character = second.character }).xpHistory(), expected)
end

do -- "Both sessions reset"
  local game = newGame({ character = { session = GOLD_SESSION, xpSession = newSession() } }, "login", { xp = 500 })
  game.press("Reset", game.tracker)
  expectEqual("gold is reset, XP history", game.xpHistory(), "")
  game.press("Reset")
  expectEqual("both are reset, XP history", game.xpHistory(), "5000 nil Anna 3600 4000/1500/500 nil-20")
  expectEqual("both are reset, gold history", #game.history(), 1)
  expectEqual("both are reset, gold", game.history()[1].copper, 15000)
end

-- "An earlier version in between": it leaves what it does not know in the file.
for _, arrival in ipairs({ "login", "reload" }) do
  local account = {
    hiddenQualities = {}, history = {}, xpHistory = {
      { startedAt = 4000, zone = "Westfall", character = "Anna", seconds = 90.5, kills = 5, quests = 6, other = 7,
        startLevel = 19, level = 20 },
      { startedAt = 3000, character = "Berta", seconds = 60, kills = 5, quests = 0, other = 0, level = 52 },
    },
  }
  local game = newGame({ account = account }, arrival)
  expectSameTable("saved XP sessions after a " .. arrival, account, game.leave().account)
end

-- If saving fails, here because of a file changed by hand, the session is not lost.
do
  local game = newGame({
    character = { xpSession = newSession() }, account = { xpHistory = "text" },
  }, "login", { xp = 500 })
  expectEqual("Reset with a damaged history works", pcall(game.press, "Reset"), false)
  expectEqual("words after a failed Reset", game.words(), " | Paused | Resume")
  game.close()
  game.type("xp") -- draws it anew
  expect("after a failed Reset, drawn anew", game, "6,000 | 01:00:00 | 5 Min | 0 | 4,000 | 1,500 | 500 | 6,000",
    " | Paused | Resume")
  expectEqual("saved session after a failed Reset", game.leave().character.xpSession.kills, 4000)
end

-- What Reset tells: seconds, the note, and the XP of the session. At 100% and 200%.

for name, case in pairs({
  ["saved"] = { 30 * 60, SAVED, 100 }, ["just long enough"] = { 60, SAVED, 300 },
  ["too short"] = { 59, TOO_SHORT, 300 }, ["too short and nothing counted"] = { 10, TOO_SHORT, 0 },
  ["no XP"] = { 20 * 60, NOTHING_COUNTED, 0 }, ["less than 1 XP per hour"] = { 2.5 * 3600, TOO_LITTLE, 2 },
}) do
  for scale, size in ipairs({ SIZE, SIZE_AT_200 }) do
    local at = (": %s, Text Size %d"):format(name, scale)
    local game = open()
    game.setScale(scale)
    local layout = game.layout()
    game.press("Start")
    game.gain(case[3])
    game.pass(case[1])
    game.press("Reset")
    expect("Reset tells" .. at, game, NOTHING, case[2] .. NO_SESSION)
    expectEqual("Reset tells, whether it is in the history" .. at, game.xpHistory() ~= "", case[2] == SAVED)
    expectEqual("Reset tells, size" .. at, game.size(), size)
    expectEqual("Reset tells, places" .. at, game.layout(), layout)
    game.press("Start")
    expectEqual("Start after Reset" .. at, game.words(), FIRST_MINUTE .. " |  | Pause | light")
    game.wait(60)
    expectEqual("a minute after Start" .. at, game.words(), " |  | Pause | light")
  end
end

do -- "Until the next Start". Deleting the entry is in tests/xp_history_test.lua.
  local game = resume()
  game.press("Reset")
  for _, step in ipairs({
    { "closing and opening", function() game.close() game.type("xp") end },
    { "a new Text Size", function() game.setScale(2) end },
    { "making it small and large", function() game.clickArrow("Minimize") game.clickArrow("Maximize") end },
    { "XP", function() game.gain(10) end },
    { "a new level", function() game.reachLevel(10, 2000) end },
    { "a loading screen", function() game.fire("PLAYER_ENTERING_WORLD", false, false) end },
    { "switching the tracker off and on", function() game.switch(false) game.switch(true) end },
  }) do
    step[2]()
    expectEqual("what Reset told, after " .. step[1], game.words(), SAVED .. NO_SESSION)
  end

  local saved = game.leave()
  for _, arrival in ipairs({ "reload", "login" }) do
    expect("what Reset told, after a " .. arrival, newGame(saved, arrival), NOTHING, NO_SESSION)
  end
  game.press("Start")
  expectEqual("what Reset told, after Start", game.words(), FIRST_MINUTE .. " |  | Pause | light")
end

-- Pointing at Reset

do
  local EXPLANATION = "ANCHOR_BOTTOMRIGHT Ends the session and saves it to the history.\n"
    .. "Sessions under a minute or with nothing counted aren't saved. (gold)"
  local game = open()
  game.pointAtReset()
  expectEqual("pointing at Reset without a session", game.tooltip(), "")
  game.press("Start")
  game.pointAtReset()
  expectEqual("pointing at Reset while running", game.tooltip(), EXPLANATION)
  game.pointAway()
  expectEqual("pointing away from Reset", game.tooltip(), "")
  game.press("Pause")
  game.pointAtReset()
  expectEqual("pointing at Reset while paused", game.tooltip(), EXPLANATION)
  game.press("Reset")
  expectEqual("the tooltip after the click", game.tooltip(), "")
  expect("the click under the mouse", game, NOTHING, TOO_SHORT .. NO_SESSION)

  game.press("Start")
  game.pointAtReset()
  game.type("xp")
  expectEqual("the tooltip after the window was closed", game.tooltip(), "")

  -- The tooltip has been taken by someone else. The stand-in stops the test if it is hidden.
  for name, act in pairs({
    Reset = function() game.press("Reset") end, leaving = game.pointAway, closing = game.close,
  }) do
    if not game.isOpen() then game.type("xp") end
    if not game.session() then game.press("Start") end
    game.pointAtReset()
    game.takeTooltip()
    act()
    expectEqual("the tooltip of someone else after " .. name, game.tooltip(), "Hearthstone")
  end

  -- Both trackers
  game = newGame({ character = { session = GOLD_SESSION, xpSession = newSession() } }, "login", { xp = 500 })
  game.pointAtReset(game.tracker)
  expectEqual("Reset of the gold tracker", game.tooltip(), EXPLANATION)
  game.pointAway(game.tracker)
  game.pointAtReset()
  expectEqual("Reset of the XP tracker", game.tooltip(), EXPLANATION)
  game.press("Reset", game.tracker)
  expectEqual("Reset of the other tracker leaves the tooltip", game.tooltip(), EXPLANATION)
end

-- The small form

local SMALL_SIZE, SMALL_SIZE_AT_200 = "252 84", SIZE_AT_200:match("%d+") .. " 122" -- 84, 122: from the build sheet

-- Every state, one after the other. None changes the size or moves anything.
for _, scale in ipairs({ 1, 2 }) do
  local at = ", Text Size " .. scale
  local game = open(nil, "login", { level = 59 })
  game.setScale(scale)
  local largeSize, corner, places, layout = game.size(), game.corner(), game.smallLayout(), game.layout()
  game.clickArrow("Minimize")
  local function expectSmall(name, expected)
    expectEqual("small, " .. name .. at, game.small(), expected)
    expectEqual("small, " .. name .. ", size" .. at, game.size(), scale == 1 and SMALL_SIZE or SMALL_SIZE_AT_200)
    expectEqual("small, " .. name .. ", corner" .. at, game.corner(), corner)
    expectEqual("small, " .. name .. ", places" .. at, game.smallLayout(), places)
  end

  expectSmall("no session", "-- | -- | play")
  game.clickPlay()
  expectSmall("start", "-- | 00:00:00 | pause | light")
  game.gain(100)
  game.wait(40)
  expectSmall("first minute", "-- | 00:00:40 | pause | light")
  game.clickPlay()
  expectSmall("paused", "-- | 00:00:40 | Paused | play")
  expectEqual("small, paused, tickers" .. at, game.countTickers(), 0)
  expectEqual("small, paused, listens to" .. at, game.listens(), VISIBLE_EVENTS)
  game.pass(300)
  game.gain(50)
  game.clickPlay()
  expectSmall("resumed", "-- | 00:00:40 | pause | light")
  expectEqual("small, resumed, tickers" .. at, game.countTickers(), 1)
  game.wait(20)
  expectSmall("the minute is full", "6,000 | 00:01:00 | pause | light")
  expectEqual("sounds of arrow and play button" .. at, table.concat(game.sounds, " "), "on on on off on")

  game.clickArrow("Maximize")
  expect("large again" .. at, game, "6,000 | 00:01:00 | 6 Min | 0 | 0 | 0 | 100 | 100", " |  | Pause | light",
    "bright purple to 0.35 at 1, dark purple to 0.25 at 0.5")
  expectEqual("large again, size" .. at, game.size(), largeSize)
  expectEqual("large again, corner" .. at, game.corner(), corner)
  expectEqual("large again, places" .. at, game.smallLayout() .. game.layout(), places .. layout)
  expectEqual("sounds after Maximize" .. at, table.concat(game.sounds, " "), "on on on off on on")

  game.clickArrow("Minimize")
  game.reachLevel(0, 2000)
  expectSmall("highest level reached", "45,000 | Max Level | play | disabled") -- with the rest of the level before
  expectEqual("small, highest level reached, tickers" .. at, game.countTickers(), 0)
  expectEqual("the time while small at the highest level" .. at, game.showsClock(), false)
  game.clickArrow("Maximize")
  expect("highest level reached, large again" .. at, game, "45,000 | 00:01:00 | -- | -- | 0 | 0 | 750 | 750",
    " | Max Level | Resume disabled", "no lines")
  expectEqual("the time while large at the highest level" .. at, game.showsClock(), true)
  game.press("Reset")
  game.clickArrow("Minimize")
  expectSmall("highest level without a session", "-- | Max Level | play | disabled")
  game = newGame(game.leave(), "login", { level = 60, xp = 0, xpMax = 0 })
  expectEqual("highest level, left open and small" .. at, game.small(), "-- | Max Level | play | disabled")

  -- The box of the title, arrow, X, the box of the clock, "Paused" and play button
  expectEqual("places in the small form" .. at, places, scale == 1
    and "58 1 142 0, 196 -3 28 28, 224 -3 28 28, 100 54 56 16, 164 56 36 12, 12 33 32 32"
    or "58 1 262 0, 316 -3 28 28, 344 -3 28 28, 132 78 112 30, 252 84 54 18, 12 52 32 32")
end

do -- the highest level is reached while a session is paused and small
  local game = resume({ level = 59 })
  game.clickArrow("Minimize")
  expectEqual("small, paused with XP", game.small(), "6,000 | 01:00:00 | Paused | play")
  game.reachLevel(0, 2000)
  expectEqual("small, highest level reached while paused", game.small(), "6,000 | Max Level | play | disabled")
end

do -- "Max Level" stands in the middle of the time
  local game = open(nil, "login", { level = 60 })
  local word, clockBox = game.highestWord(), game.BaggregateXP.clockBox
  expectEqual("font of Max Level", word.font, "GameFontHighlight")
  for _, scale in ipairs({ 1, 2 }) do
    game.setScale(scale)
    expectEqual("Max Level from left to right", word:GetLeft() + word:GetRight(),
      clockBox:GetLeft() + clockBox:GetRight())
    expectEqual("Max Level from top to bottom", word:GetTop() + word:GetBottom(),
      clockBox:GetTop() + clockBox:GetBottom())
    expectEqual("height of Max Level", word:GetStringHeight(), 6 + 6 * scale) -- grows half as fast
  end
end

-- Until the client knows the level, the button does nothing. Pause always works.
do
  local game = open(nil, "login", { xp = 0, xpMax = 0 })
  game.clickArrow("Minimize")
  game.clickPlay()
  expectEqual("small, no maximum yet", game.small(), "-- | -- | play")
  expectEqual("small, no maximum yet, session", game.session(), nil)
  expectEqual("small, no maximum yet, sounds", table.concat(game.sounds, " "), "on on")
  game.change("PLAYER_XP_UPDATE", { xp = 200, xpMax = 1000 })
  game.clickPlay()
  expectEqual("small, started when the maximum was there", game.small(), "-- | 00:00:00 | pause | light")
  game.change("PLAYER_XP_UPDATE", { xp = 0, xpMax = 0 })
  game.clickPlay()
  expectEqual("small, Pause without a maximum", game.small(), "-- | 00:00:00 | Paused | play")
end

-- The sizes at every Text Size, and with long words for "Paused"
do
  local game = open()
  game.clickArrow("Minimize")
  game.setScale(0.8)
  expectEqual("never lower than the corners of the frame need", game.BaggregateXP.height, 80)
end
for letters, width in pairs({ [11] = SIZE_AT_200:match("%d+"), [20] = 32 + 112 + 2 * (8 + 180) }) do
  local game = open(nil, "login", nil, { QUEUED_STATUS_SUSPENDED = ("x"):rep(letters) })
  game.setScale(2)
  expectEqual(letters .. " letters for Paused, large", game.size(), width .. " 451")
  game.clickArrow("Minimize")
  expectEqual(letters .. " letters for Paused, small", game.size(), width .. " 122")
end

-- "Large number in the small form", at 200%. A digit of the number is 24 wide, so "1,230,000,000" would take 312, and
-- the content is 340 wide. The button ends 26 behind its beginning, and 8 stay free on both sides: 340 - 2 x 34 = 272.
do
  local game = resume({ kills = 1230000000, quests = 0, other = 0 }, "login")
  game.setScale(2)
  local size = game.size()
  expectEqual("size with a large number", size, SIZE_AT_200)
  for _, word in ipairs({ "Minimize", "Maximize" }) do
    game.clickArrow(word)
    local left, right, height = game.see("number")
    assert(math.abs(left - (18 + 26 + 8)) < 1e-6, "left end of a large number, after " .. word .. ": " .. left)
    assert(math.abs((left + right) / 2 - (18 + 340 / 2)) < 1e-6, "middle of a large number, after " .. word)
    assert(math.abs(height - 48 * 272 / 312) < 1e-6, "height of a large number, after " .. word .. ": " .. height)
  end
  expectEqual("size with a large number, large again", game.size(), size)
  game.press("Reset")
  expectEqual("height of the number after Reset", select(3, game.see("number")), 48)
end

-- "100 hours", in the moment when they are full, at 200%. The numbers are in tests/tracker_test.lua, at the same place.
for _, isSmall in ipairs({ false, true }) do
  local at = isSmall and ", small" or ", large"
  local height = isSmall and " 122" or " 451"
  local texts = { QUEUED_STATUS_SUSPENDED = "Pausiert jetzt" }
  local game = newGame({ character = { xpSession = newSession({ activeSeconds = 359998, runningSince = 7 }) } },
    "reload", nil, texts)
  game.setScale(2)
  game.drag(300, 600)
  local corner = game.corner()
  if isSmall then game.clickArrow("Minimize") end
  game.wait(1)
  expectEqual("99:59:59, size" .. at, game.size(), 32 + 380 .. height)
  game.wait(1)
  expectEqual("100 hours, size" .. at, game.size(), 32 + 394 .. height)
  expectEqual("100 hours, corner" .. at, game.corner(), corner)
  if not isSmall then game.clickArrow("Minimize") end
  game.clickPlay()
  expectEqual("100 hours, paused" .. at, game.small(), "60 | 100:00:00 | Pausiert jetzt | play")
  local _, timeRight = game.see("clock")
  local pausedLeft, pausedRight = game.see("paused")
  assert(pausedLeft - timeRight >= 8, "the time reaches Paused" .. at)
  assert(pausedRight <= 18 + 394, "Paused stands out over the end" .. at)
end

-- Counting goes on as in the large form, but nothing lights up.
do
  local game = resume({ runningSince = 7 }, "reload")
  game.clickArrow("Minimize")
  game.say(KILL)
  game.gain(50)
  expectEqual("a kill while small", game.small(), "6,050 | 01:00:00 | pause | light")
  game.clickArrow("Maximize")
  expectEqual("a kill while small, large again", game.amounts(), " 4,050 | 1,500 | 500 | 6,050")
  expectEqual("a kill while small, bar", game.bar(), "bright purple to 0.55 at 1, dark purple to 0.20 at 0.5")
  expectEqual("a kill while small, motion", game.motion(), "")
  game.say(KILL)
  game.gain(50)
  game.clickArrow("Minimize")
  game.clickArrow("Maximize")
  expectEqual("motion that had begun before", game.motion(), "")
end

-- Another Text Size while small, open and closed. expected: large when it changes.
for _, isClosed in ipairs({ false, true }) do
  local at = isClosed and ", window closed" or ", window open"
  local game, expected = resume(), resume()
  game.clickArrow("Minimize")
  for _, each in ipairs({ game, expected }) do
    if isClosed then each.close() end
    each.setScale(2)
    if isClosed then each.type("xp") end
  end
  expectEqual("changed while small" .. at, game.small(), "6,000 | 01:00:00 | Paused | play")
  expectEqual("changed while small, size" .. at, game.size(), SMALL_SIZE_AT_200)
  expectEqual("changed while small, corner" .. at, game.corner(), expected.corner())
  game.clickArrow("Maximize")
  expectEqual("changed while small, large again" .. at, game.values(), expected.values())
  expectEqual("changed while small, size of the large form" .. at, game.size(), expected.size())
  expectEqual("changed while small, places of the large form" .. at, game.layout(), expected.layout())
end

-- A Text Size of our own takes the place of the game's. The sizes at 100% and 200% are those that the game's gives.

-- game, ours: both Text Sizes. The game's is there before the login, and so is ours, as it is saved.
local function openAt(game, ours)
  return newGame({ scale = game, account = { textSize = ours }, character = { xpWindow = { isOpen = true } } })
end
-- Size and place of the window and of what is in it, in the large form and in the small one
local function measureForms(game)
  local large = game.size() .. ", " .. game.corner() .. ", " .. game.layout() .. ", " .. game.smallLayout()
  game.clickArrow("Minimize")
  local small = game.size() .. ", " .. game.corner() .. ", " .. game.smallLayout()
  game.clickArrow("Maximize")
  return large .. "\n" .. small
end
local AT_100, AT_200 = measureForms(openAt(1)), measureForms(openAt(2))
assert(AT_100:find(SIZE, 1, true) and AT_100:find("\n" .. SMALL_SIZE, 1, true), "sizes at 100%")
assert(AT_200:find(SIZE_AT_200, 1, true) and AT_200:find("\n" .. SMALL_SIZE_AT_200, 1, true), "sizes at 200%")

for name, case in pairs({
  ["the game at 200%, ours medium"] = { 2, "medium", AT_100 },
  ["the game at 100%, ours gigantic"] = { 1, "gigantic", AT_200 },
  ["a word that nobody knows"] = { 2, "tiny", AT_200 },
  ["a number"] = { 2, 1, AT_200 },
}) do
  expectEqual(name, measureForms(openAt(case[1], case[2])), case[3])
end

-- The game's Text Size changes.
do
  local game = openAt(1, "medium")
  game.setScale(2)
  expectEqual("the game changes, ours is medium", measureForms(game), AT_100)
  expectEqual("the game has changed, medium after the next login",
    measureForms(openAt(2, game.leave().account.textSize)), AT_100)
  game.choose(nil)
  expectEqual("the game's Text Size again, size", game.size(), SIZE_AT_200)
  game.setScale(1)
  expectEqual("the game changes, without ours, size", game.size(), SIZE)
end

-- Ours changes, with the window in both forms, open and closed.
for _, isSmall in ipairs({ false, true }) do
  for _, isClosed in ipairs({ false, true }) do
    local at = (isSmall and ", small" or ", large") .. (isClosed and ", closed in between" or ", open")
    local game = openAt(1)
    game.drag(500, 600)
    if isSmall then game.clickArrow("Minimize") end
    for _, case in ipairs({
      { "gigantic", SIZE_AT_200, SMALL_SIZE_AT_200 }, { "medium", SIZE, SMALL_SIZE },
      { "gigantic", SIZE_AT_200, SMALL_SIZE_AT_200 }, { nil, SIZE, SMALL_SIZE },
    }) do
      if isClosed then game.close() end
      game.choose(case[1])
      if isClosed then game.type("xp") end
      local name = tostring(case[1]) .. at
      expectEqual("size, " .. name, game.size(), isSmall and case[3] or case[2])
      expectEqual("corner, " .. name, game.corner(), "500 600")
    end
  end
end

-- Small stays small, large stays large
for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local small = "6,000 | 01:00:00 | " .. (arrival == "login" and "Paused | play" or "pause | light")
  local game = resume({ runningSince = 7 }, "reload")
  game.clickArrow("Minimize")
  expectEqual("saved as small" .. at, game.savedWindow(), "isOpen true, isSmall true")
  game.close()
  game.type("xp")
  expectEqual("small, closed and opened" .. at, game.small(), "6,000 | 01:00:00 | pause | light")
  game = newGame(game.leave(), arrival, { xp = 500 })
  expectEqual("left open and small" .. at, game.small(), small)
  expectEqual("left open and small, size" .. at, game.size(), SMALL_SIZE)
  expectEqual("left open and small, sounds" .. at, #game.sounds, 0)
  game.close()
  game = newGame(game.leave(), arrival, { xp = 500 })
  expectEqual("left closed and small: open" .. at, game.isOpen(), false)
  expectEqual("left closed and small, sounds" .. at, #game.sounds, 0)
  expectEqual("left closed and small, raised" .. at, game.raised, nil)
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.type("xp")
  expectEqual("left closed and small, opened" .. at, game.small(), small)
  game.clickArrow("Maximize")
  expectEqual("saved as large" .. at, game.savedWindow(), "isOpen true, isSmall false")
  game = newGame(game.leave(), arrival, { xp = 500 })
  expectEqual("left large, size" .. at, game.size(), SIZE)
  game.clickArrow("Minimize") -- the only one that can be clicked
end

do -- one small, one large
  local game = newGame({ character = { session = GOLD_SESSION, xpSession = newSession() } }, "login", { xp = 500 })
  game.clickArrow("Minimize")
  expectEqual("form of the gold tracker", game.tracker.body:IsVisible(), true)
  expectEqual("height of the gold tracker", game.tracker.height, 254)
  expectEqual("saved for the gold tracker", game.savedWindow("trackerWindow"), "isOpen true")
end

-- The highest level

do
  local game = open(nil, "login", { level = 60, xp = 0, xpMax = 0, rested = 0 })
  expect("opened at level 60", game, "-- | -- | -- | -- | -- | -- | -- | --",
    " | Max Level | Start disabled | no Reset", "no lines")
end

do
  local game = open(nil, "login", { level = 59, rested = 100 })
  game.change("PLAYER_LEVEL_CHANGED", { level = 60, xp = 0, xpMax = 2000 })
  expect("reached without a session", game, "-- | -- | -- | -- | -- | -- | -- | --",
    " | Max Level | Start disabled | no Reset", "no lines")
end

do
  local game = start(nil, "login", { level = 59 })
  game.wait(30)
  game.reachLevel(0, 2000)
  expect("reached in the first minute", game, "-- | 00:00:30 | -- | -- | 0 | 0 | 800 | 800",
    " | Max Level | Resume disabled", "no lines")
end

for _, isClosed in ipairs({ false, true }) do
  local at = isClosed and ", window closed" or ", window open"
  local game = resume({ level = 59, xp = 700, runningSince = 7 }, "reload", { rested = 100 })
  game.wait(5)
  if isClosed then game.close() end
  game.turnIn(500)
  game.pass(0.5)
  game.reachLevel(200, 2000)
  if not isClosed then
    expectEqual("the row that grew lights up at the last level", game.motion(), "Quests")
  end
  expectEqual("listens to at level 60" .. at, game.listens(),
    isClosed and "" or VISIBLE_EVENTS)
  expectEqual("tickers at level 60" .. at, game.countTickers(), 0)
  game.wait(30)
  if isClosed then game.type("xp") end
  local values, words = "6,290 | 01:00:05 | -- | -- | 4,000 | 1,800 | 500 | 6,300", " | Max Level | Resume disabled"
  expect("reached during a session" .. at, game, values, words, "no lines")

  game = newGame(game.leave(), "login", { level = 60, xp = 0, xpMax = 2000 })
  expect("login at level 60" .. at, game, values, words, "no lines")
  game.press("Reset")
  expect("reset at level 60" .. at, game, "-- | -- | -- | -- | -- | -- | -- | --",
    SAVED .. " | Max Level | Start disabled | no Reset", "no lines")
end

-- Pointing at the X of both trackers, in both forms

for _, case in ipairs({
  { frame = "BaggregateTracker", command = "tracker" }, { frame = "BaggregateXP", command = "xp" },
}) do
  local reopen = "Reopen this window with the gear on the price row."
  for _, isSmall in ipairs({ false, true }) do
    local game = newGame()
    local frame = game[case.frame]
    game.type(case.command)
    if isSmall then game.clickArrow("Minimize", frame) end
    game.pointAt("X", frame)
    local function expectHint(name, sentence)
      game.updateTooltip()
      expectEqual(("X of %s, %s, %s"):format(case.frame, isSmall and "small" or "large", name), game.tooltip(),
        "ANCHOR_RIGHT " .. (sentence and sentence .. "\n" .. reopen .. " (gold)" or reopen))
    end
    local function clickMain() frame.mainButton.scripts.OnClick(frame.mainButton, "LeftButton", false) end

    expectHint("no session")
    clickMain()
    expectHint("running", "Your session keeps running.")
    clickMain()
    expectHint("paused", "Your session is kept.")
    clickMain()
    expectHint("resumed", "Your session keeps running.")
    frame.resetButton.scripts.OnClick(frame.resetButton, "LeftButton", false)
    expectHint("after Reset")
  end
end

-- Pointing at arrow, play button and the small window

local BELOW = "TOPLEFT at BOTTOMLEFT 4 -4 " -- where the tooltip hangs. The other places are further down.
local X_KEPT = "ANCHOR_RIGHT Your session is kept.\nReopen this window with the gear on the price row. (gold)"

do
  local game = open()
  for _, word in ipairs({ "Minimize", "Maximize", "Minimize" }) do
    game.pointAt(word)
    expectEqual("pointing at the arrow", game.tooltip(), "ANCHOR_LEFT " .. word)
    game.clickArrow(word)
    expectEqual("the hint of an arrow that is gone", game.tooltip(), "")
  end
  game.pointAt("play")
  expectEqual("pointing at the play button", game.tooltip(), BELOW .. "Start")
  for _, word in ipairs({ "Pause", "Resume", "Pause" }) do
    game.clickPlay()
    game.updateTooltip()
    expectEqual("clicked under the mouse", game.tooltip(), BELOW .. word)
  end
end

-- Time to the next level, rested XP, Total, Kills, Quests, Other. The last two parameters may be missing.
local function detailsOf(toLevel, rested, total, kills, quests, other, isFirstMinute)
  return ("%sTo next level: %s\nRested: %s (gold)\n\nTotal: %s (gold)\nKills: %s (gold)\nQuests: %s (gold)\n"
    .. "Other: %s (gold)%s"):format(BELOW, toLevel, rested, total, kills, quests, other,
    isFirstMinute and "\n\n" .. FIRST_MINUTE .. " (white)" or "")
end

do
  local game = open(nil, "login", { level = 59, rested = 600 })
  game.clickArrow("Minimize")
  game.pointAt("window")
  local function expectDetails(name, expected)
    game.updateTooltip()
    expectEqual("pointing at the small window, " .. name, game.tooltip(), expected)
  end
  expectDetails("no session", BELOW .. "No session\nRested: 600 (gold)")
  game.rest(1500)
  expectDetails("rested XP grows without a session", BELOW .. "No session\nRested: 1,500 (gold)")
  game.clickPlay()
  expectDetails("start", detailsOf("--", "1,500", "0", "0", "0", "0", true))
  game.clickArrow("Maximize")
  game.press("Reset")
  game.clickArrow("Minimize")
  game.pointAt("window")
  expectDetails("after Reset", BELOW .. "No session\n" .. TOO_SHORT .. " (white)\nRested: 1,500 (gold)")
  game.clickPlay()
  expectDetails("Start after Reset", detailsOf("--", "1,500", "0", "0", "0", "0", true))
  game.say(KILL)
  game.gain(50)
  expectDetails("a kill", detailsOf("--", "1,500", "50", "50", "0", "0", true))
  game.turnIn(50)
  game.gain(50)
  game.wait(60)
  expectDetails("the minute is full", detailsOf("7 Min", "1,500", "100", "50", "50", "0"))
  game.clickPlay()
  expectDetails("paused", detailsOf("7 Min", "1,500", "100", "50", "50", "0"))
  game.clickPlay()

  -- The highest level is reached under the mouse, which is on the window, the X or the play button.
  local saved = game.leave()
  for _, isFirstMinute in ipairs({ false, true }) do
    if isFirstMinute then saved.character.xpSession.activeSeconds = 10 end
    for part, expected in pairs({
      window = BELOW .. "Total: 800\nKills: 50 (gold)\nQuests: 50 (gold)\nOther: 700 (gold)", X = X_KEPT, play = "",
    }) do
      game = newGame(saved, "reload", { level = 59, xp = 300 })
      game.pointAt(part)
      game.reachLevel(0, 2000)
      expectDetails("highest level, " .. part, expected)
      if part == "X" then
        game.clickArrow("Maximize")
        game.pointAt("X")
        expectDetails("highest level, X of the large form", X_KEPT)
      elseif part == "window" then
        game.clickArrow("Maximize")
        game.press("Reset")
        game.clickArrow("Minimize")
        game.pointAt("window")
        expectDetails("highest level without a session",
          BELOW .. "Max Level\n" .. (isFirstMinute and TOO_SHORT or SAVED) .. " (white)")
        game.pointAt("play")
        expectDetails("the disabled play button", "")
        game.pointAt("X")
        expectDetails("X at the highest level", "ANCHOR_RIGHT Reopen this window with the gear on the price row.")
      end
    end
  end
end

-- "Where a tooltip of a tracker hangs": as in the gold tracker, here on a screen of 1,365 by 768. The small window is
-- 252 by 84. Each case: its left and its upper edge, width and height of the tooltip, and its place.
do
  local ABOVE, RIGHT, LEFT = "BOTTOMLEFT at TOPLEFT 4 6 ", "TOPLEFT at TOPRIGHT 4 0 ", "TOPRIGHT at TOPLEFT -4 0 "
  local game = resume({ level = 59 })
  game.clickArrow("Minimize")
  for _, case in ipairs({
    { 300, 768, 200, 160, BELOW }, -- "Normal text", at the upper edge of the screen
    { 300, 426, 200, 338, BELOW }, { 300, 426, 200, 339, RIGHT }, -- the upper half, with 426 - 84 - 4 below
    { 300, 425, 200, 312, ABOVE }, { 300, 425, 200, 313, BELOW }, -- the lower half, with 768 - 25 - 6 - 425 above
    { 300, 425, 200, 337, BELOW }, { 300, 425, 200, 338, RIGHT },
    { 900, 426, 209, 339, RIGHT }, { 900, 426, 210, 339, LEFT }, -- 1365 - 900 - 252 - 4 on the right
    { 900, 426, 896, 339, LEFT }, -- 900 - 4
    { 900, 426, 897, 339, BELOW, true }, { 900, 425, 897, 338, ABOVE, true }, -- no room anywhere
  }) do
    local left, top, width, height, place, hasNoRoom = unpack(case)
    game.pointAt()
    game.drag(left, top)
    game.sizeTooltip(width, height)
    for _, part in ipairs({ "window", "play" }) do
      local at = ("%s at %d %d, tooltip %d by %d"):format(part, left, top, width, height)
      game.pointAt(part)
      expectEqual("the place, " .. at, game.tooltip():match("^%u+ at %u+ %S+ %S+ "), place)
      game.updateTooltip()
      expectEqual("the place a moment later, " .. at, game.tooltip():match("^%u+ at %u+ %S+ %S+ "), place)
      local tipLeft, tipRight, tipTop, tipBottom = game.seeTooltip()
      assert(tipLeft >= 0 and tipRight <= 1365 and tipBottom >= 0 and tipTop <= 768 - 25, "off the screen, " .. at)
      if not hasNoRoom then
        assert(tipRight <= left or tipLeft >= left + 252 or tipTop <= top - 84 or tipBottom >= top,
          "the tooltip covers the window, " .. at)
      end
      expectEqual("the window stays, " .. at, game.corner(), left .. " " .. top)
    end
  end

  -- "Longer while pointing"
  game.drag(300, 426)
  game.sizeTooltip(200, 338)
  game.pointAt("window")
  expectEqual("before it gets longer", game.tooltip():match("^%u+ at %u+ %S+ %S+ "), BELOW)
  game.sizeTooltip(200, 339)
  game.updateTooltip()
  expectEqual("longer while pointing", game.tooltip():match("^%u+ at %u+ %S+ %S+ "), RIGHT)
  expectEqual("the window stays when it gets longer", game.corner(), "300 426")
end

do -- pointing settles nothing, although the XP has waited for its name for long enough
  local game = resume({ runningSince = 7 }, "reload")
  game.clickArrow("Minimize")
  game.gain(50)
  game.pass(5)
  for _, part in ipairs({ "window", "play", "X", "Maximize", "window" }) do
    game.pointAt(part)
    game.updateTooltip()
  end
  expectEqual("the amounts while pointing", game.tooltip(), detailsOf("5 Min", "0", "6,000", "4,000", "1,500", "500"))
  expectEqual("XP without a name while pointing", game.session().unnamed, 50)
  expectEqual("saved Other while pointing", game.session().other, 500)
  game.tick()
  game.updateTooltip()
  expectEqual("the amounts after the tick", game.tooltip(),
    detailsOf("4 Min", "0", "6,050", "4,000", "1,500", "550"))
end

-- What takes a hint away, at each part that has one
for ending, act in pairs({
  leaving = function(game) game.pointAt() end,
  ["closing with the X"] = function(game) game.close() end,
  dragging = function(game) game.drag(300, 500) end,
  ["hiding the interface"] = function(game) game.showInterface(false) end,
}) do
  for _, place in ipairs({
    "large X", "large Minimize", "small X", "small Maximize", "small play", "small window",
  }) do
    local form, part = place:match("(%a+) (%a+)")
    for _, isTaken in ipairs({ false, true }) do
      local name = ("%s at the %s%s"):format(ending, place, isTaken and ", taken by someone else" or "")
      local game = resume()
      if form == "small" then game.clickArrow("Minimize") end
      game.pointAt(part)
      assert(game.tooltip() ~= "", "no hint: " .. name)
      if isTaken then game.takeTooltip() end
      act(game)
      game.updateTooltip()
      expectEqual("hint after " .. name, game.tooltip(), isTaken and "Hearthstone" or "")
    end
  end
end

do
  local game = resume()
  game.pointAt("window")
  expectEqual("pointing at the large window", game.tooltip(), "")
  game.takeTooltip()
  game.pointAt("window")
  expectEqual("the tooltip of someone else at the large window", game.tooltip(), "Hearthstone")
end

-- Opening and closing

do
  local game = newGame(nil, "login")
  game.type("")
  expectEqual("menu at first", game.readMenu(), BOTH_CLOSED)
  game.clickInMenu("XP tracker")
  expectEqual("the entry opens the window", game.isOpen(), true)
  expectEqual("the gold tracker stays closed", game.tracker:IsVisible(), false)
  expectEqual("menu while open", game.readMenu(), "[ ] Gold tracker, [x] XP tracker, line, Options")
  expectEqual("raised", game.raised, game.BaggregateXP)
  game.type("xp")
  expectEqual("the command closes the window", game.isOpen(), false)
  expectEqual("menu after the command", game.readMenu(), BOTH_CLOSED)
  game.type("XP")
  expectEqual("the command in capitals", game.isOpen(), true)
  game.close()
  expectEqual("the X closes the window", game.isOpen(), false)
  expectEqual("menu after the X", game.readMenu(), BOTH_CLOSED)
  -- The entry has a sound of its own, so the window makes none for it.
  expectEqual("sounds of the window", table.concat(game.sounds, ", "),
    "menu opens, entry, menu closes, quit, on, quit")

  game.type("xp")
  game.type("")
  game.escape()
  expectEqual("open after the bags and Escape", game.isOpen(), true)
  expectEqual("windows that Escape closes", game.escapeCloses,
    "BaggregatePriceRow BaggregateHistory BaggregateXPHistory BaggregateLoot")
  game.showInterface(false)
  game.type("xp")
  game.showInterface(true)
  expectEqual("closed while the interface was hidden", game.isOpen(), false)
end

-- Everything but the menu makes a sound.
do
  local game = newGame(nil, "login")
  game.type("")
  for _, isOpen in ipairs({ true, false, true }) do
    game.toggleSilently()
    expectEqual("without a sound, open", game.isOpen(), isOpen)
    expectEqual("without a sound, sounds", #game.sounds, 0)
  end
  game.close()
  game.type("xp")
  game.close()
  game.switch(false, "Gold") -- so that the minimap opens this one
  game.clickEntry("LeftButton")
  game.clickEntry("LeftButton")
  expectEqual("X, command, X, minimap, minimap: sounds", table.concat(game.sounds, " "), "quit on quit on quit")
end

do
  local game = start()
  game.close()
  game.say(KILL)
  game.gain(50)
  game.pass(65)
  game.type("xp")
  expectEqual("closed while running", game.values(), "2,760 | 00:01:05 | 16 Min | 0 | 50 | 0 | 0 | 50")
end

-- The place

do
  local game = open()
  expectEqual("alone", game.corner(), FIRST_CORNER)

  game = newGame(nil, "login")
  game.type("tracker")
  local goldCorner = game.corner(game.tracker)
  game.type("xp")
  -- The gold tracker is 254 high, so its upper edge lies at 257 + 254.
  local besideGold = ("%g %g"):format(16 + game.tracker.width + 8, 257 + 254)
  expectEqual("beside the gold tracker", game.corner(), besideGold)
  expectEqual("the gold tracker does not move", game.corner(game.tracker), goldCorner)

  game = newGame({ character = { session = GOLD_SESSION, xpSession = newSession() } }, "login", { xp = 500 })
  expectEqual("both after login: gold tracker", game.corner(game.tracker), goldCorner)
  expectEqual("both after login: XP window", game.corner(), besideGold)

  game.drag(700, 400)
  game.close()
  game.type("xp")
  expectEqual("dragged", game.corner(), "700 400")
  game.tracker:Hide()
  game.setScale(2)
  expectEqual("size at 200%, dragged", game.size(), SIZE_AT_200)
  expectEqual("the corner stays at 200%", game.corner(), "700 400")
  game.close()
  game.setScale(1)
  expectEqual("tickers after a change while closed", game.countTickers(), 0)
  game.type("xp")
  expectEqual("size after a change while closed", game.size(), SIZE)
  expectEqual("the corner after a change while closed", game.corner(), "700 400")
end

do
  local game = open()
  game.setScale(2)
  expectEqual("the corner stays at 200%, never dragged", game.corner(), FIRST_CORNER)
end

-- The place of both trackers when their form changes

for _, case in ipairs({
  { frame = "BaggregateTracker", other = "BaggregateXP", command = "tracker", saved = "trackerWindow", full = 254 },
  { frame = "BaggregateXP", other = "BaggregateTracker", command = "xp", saved = "xpWindow", full = 333 },
}) do
  local SMALL, SMALL_AT_200, FULL = 84, 122, case.full
  local FULL_AT_200 = case.command == "xp" and 451 or 352
  -- tellsHeldEdges: see addPlaces in tests/own_frames.lua
  for _, tellsHeldEdges in ipairs({ false, true }) do
    local at = (", %s, held edges %s"):format(case.frame, tellsHeldEdges and "told" or "not told")

    local function logIn(saved, arrival)
      local game = newGame(saved, arrival)
      game.tellsHeldEdges = tellsHeldEdges
      return game
    end
    -- Opens the tracker alone, in this form.
    local function openAs(word)
      local game = logIn()
      game.type(case.command)
      if word == "small" then game.clickArrow("Minimize", game[case.frame]) end
      return game
    end
    local function comeBack(game, arrival)
      local places, saved = game.places(), game.leave()
      saved.places = places
      return logIn(saved, arrival)
    end
    local function click(game, word) game.clickArrow(word, game[case.frame]) end
    local function reopen(game)
      game.type(case.command)
      game.type(case.command)
    end
    local function expectPlace(name, game, corner, saved)
      expectEqual(name .. at, game.corner(game[case.frame]), corner)
      if saved then expectEqual(name .. ", saved" .. at, game.savedWindow(case.saved), "isOpen true, " .. saved) end
    end

    -- At the lower edge, below it, and in the lower right corner. seen: where the small window stands
    local rightmost = SCREEN_WIDTH - openAs("small")[case.frame].width
    for name, place in pairs({
      ["at the lower edge"] = { 500, SMALL }, ["below the lower edge"] = { 500, 50 },
      ["just above the lower edge"] = { 500, SMALL + 60 }, ["in the lower right corner"] = { rightmost, SMALL },
    }) do
      local seen = math.max(place[2], SMALL)
      local smallCorner, largeCorner = place[1] .. " " .. seen, place[1] .. " " .. FULL
      local pushed = "isSmall false, top " .. seen
      local function openThere()
        local game = openAs("small")
        game.drag(place[1], place[2], game[case.frame])
        return game
      end

      local game = openThere()
      for round = 1, 3 do
        game.raised = nil
        click(game, "Maximize")
        expectPlace("Maximize " .. name .. ", " .. round, game, largeCorner, pushed)
        expectEqual("raised by Maximize" .. at, game.raised, game[case.frame])
        game.raised = nil
        click(game, "Minimize")
        expectPlace("Minimize " .. name .. ", " .. round, game, smallCorner, "isSmall true")
        expectEqual("raised by Minimize" .. at, game.raised, game[case.frame])
      end

      for change, act in pairs({
        ["a reload"] = function() return comeBack(game, "reload") end,
        ["a login"] = function() return comeBack(game, "login") end,
        ["closing and opening"] = reopen,
        ["a loading screen"] = function() game.fire("PLAYER_ENTERING_WORLD", false, false) end,
        ["hiding the interface"] = function()
          game.showInterface(false)
          game.showInterface(true)
        end,
        ["a login while closed"] = function()
          game.type(case.command)
          game = comeBack(game, "login")
          game.type(case.command)
        end,
        ["200% and back"] = function()
          game.setScale(2)
          game.setScale(1)
        end,
        ["200% and back while closed"] = function()
          game.type(case.command)
          game.setScale(2)
          game.type(case.command)
          game.setScale(1)
        end,
      }) do
        game = openThere()
        click(game, "Maximize")
        game = act(game) or game
        expectEqual("still pushed up after " .. change .. ", " .. name .. at, game.savedWindow(case.saved),
          "isOpen true, " .. pushed)
        click(game, "Minimize")
        expectEqual("upper edge after " .. change .. ", " .. name .. at, game[case.frame]:GetTop(), seen)
        if not change:find("200%", 1, true) then
          expectPlace("corner after " .. change .. ", " .. name, game, smallCorner, "isSmall true")
        end
      end

      -- 200% is still on at Minimize. The small window is 122 high then, and may have moved in from the right.
      game = openThere()
      click(game, "Maximize")
      game.setScale(2)
      click(game, "Minimize")
      local higher = math.max(seen, SMALL_AT_200)
      expectEqual("upper edge at 200%, " .. name .. at, game[case.frame]:GetTop(), higher)
      assert(game[case.frame]:GetLeft() <= place[1], "moved to the right" .. at)
      expectEqual("saved at 200%, " .. name .. at, game.savedWindow(case.saved),
        "isOpen true, isSmall true" .. (higher > seen and ", top " .. seen or ""))
      click(game, "Maximize")
      expectEqual("upper edge of the large form at 200%, " .. name .. at, game[case.frame]:GetTop(), FULL_AT_200)
      game.setScale(1)
      click(game, "Minimize")
      expectEqual("upper edge at 100% again, " .. name .. at, game[case.frame]:GetTop(), seen)

      game = openThere()
      click(game, "Maximize")
      game.drag(600, 500, game[case.frame])
      expectPlace("dragged in between, " .. name, game, "600 500", "isSmall false")
      click(game, "Minimize")
      expectPlace("dragged in between, small, " .. name, game, "600 500", "isSmall true")
    end

    -- Another Text Size, with room for the large form at 100% only, and without any
    for name, steps in pairs({
      ["large at 200%, small at 100%"] = { "Maximize", 2, "Minimize", 1 },
      ["large, 200% and back"] = { "Maximize", 2, 1, "Minimize" },
      ["large, in several steps"] = { "Maximize", 1.5, 2, 1.5, 1, "Minimize" },
      ["small, 200% and back"] = { 2, 1 },
      ["small, in several steps"] = { 1.5, 2, 1.5, 1 },
      ["small, 200% while closed"] = { "close", 2, "open", 1 },
    }) do
      for _, top in ipairs({ SMALL, FULL + 40 }) do
        local game = openAs("small")
        game.drag(rightmost, top, game[case.frame])
        for _, step in ipairs(steps) do
          if step == "close" or step == "open" then
            game.type(case.command)
          elseif type(step) == "number" then
            game.setScale(step)
          else
            click(game, step)
          end
        end
        local what = name .. ", from " .. top .. at
        expectEqual("upper edge, " .. what, game[case.frame]:GetTop(), top)
        expectEqual("saved, " .. what, game.savedWindow(case.saved), "isOpen true, isSmall true")
        -- A client that tells the held edge has forgotten the old left one.
        if not tellsHeldEdges then
          expectEqual("left edge, " .. what, game[case.frame]:GetLeft(), rightmost)
        end
      end
    end

    -- The client brings a dragged window back at another corner, while it has no size yet.
    local game = logIn()
    local screen = game[case.frame].points.CENTER.relativeTo
    game[case.frame]:ClearAllPoints()
    game[case.frame]:SetPoint("BOTTOMLEFT", screen, "BOTTOMLEFT", 500, 200)
    game[case.frame]:SetUserPlaced(true)
    game.type(case.command)
    expectPlace("back at its lower left corner", game, "500 " .. 200 + FULL)
    click(game, "Minimize")
    expectPlace("back at its lower left corner, small", game, "500 " .. 200 + FULL, "isSmall true")

    -- From 200% down to 100%
    game = openAs("small")
    game.setScale(2)
    game.drag(500, SMALL_AT_200, game[case.frame])
    click(game, "Maximize")
    expectPlace("Maximize at 200%", game, "500 " .. FULL_AT_200, "isSmall false, top " .. SMALL_AT_200)
    game.setScale(1)
    click(game, "Minimize")
    expectPlace("Minimize after 200%", game, "500 " .. SMALL_AT_200, "isSmall true")

    -- The large window is let go below the lower edge, so it is seen with its upper edge at its own height.
    game = openAs("large")
    game.drag(500, 100, game[case.frame])
    click(game, "Minimize")
    expectPlace("large, let go below the edge", game, "500 " .. FULL, "isSmall true")
    click(game, "Maximize")
    expectPlace("large, let go below the edge, large again", game, "500 " .. FULL, "isSmall false")

    -- Dragged with v0.0.4-alpha, which has saved nothing about the window, and with a damaged place of the small one
    for name, state in pairs({ ["an earlier version"] = false, ["a damaged field"] = { isOpen = true, top = "84" } }) do
      game = logIn({
        character = { session = GOLD_SESSION, xpSession = newSession(), [case.saved] = state or nil },
        places = { [case.frame] = { 500, 400 } },
      }, "login")
      expectPlace("placed by " .. name, game, "500 400")
      expectEqual("large after " .. name .. at, game[case.frame].height, FULL)
      click(game, "Minimize")
      expectPlace("placed by " .. name .. ", small", game, "500 400", "isSmall true")
      click(game, "Maximize")
      expectPlace("placed by " .. name .. ", large again", game, "500 400", "isSmall false")
    end

    -- One right below the other: the one that grows covers the other.
    game = logIn()
    for _, frame in ipairs({ "BaggregateTracker", "BaggregateXP" }) do
      game.type(frame == "BaggregateXP" and "xp" or "tracker")
      game.clickArrow("Minimize", game[frame])
    end
    game.drag(100, 500, game[case.frame])
    game.drag(100, 500 - SMALL, game[case.other])
    click(game, "Maximize")
    expectPlace("the upper one grows", game, "100 500")
    expectEqual("the lower one stays" .. at, game.corner(game[case.other]), "100 " .. 500 - SMALL)
    expectEqual("height of the lower one" .. at, game[case.other].height, SMALL)
    expectEqual("the upper one is raised" .. at, game.raised, game[case.frame])

    -- Never dragged, in line with a large one at the lower edge. The next opening finds another place and forgets the
    -- old one.
    game = logIn()
    game.type(case.other == "BaggregateXP" and "xp" or "tracker")
    game.drag(16, game[case.other].height, game[case.other])
    game.type(case.command)
    click(game, "Minimize")
    expectEqual("in line with one at the lower edge" .. at, game[case.frame]:GetTop(), 333)
    game.setScale(2)
    click(game, "Maximize")
    expectEqual("pushed up beside it" .. at, game.savedWindow(case.saved), "isOpen true, isSmall false, top 333")
    reopen(game)
    expectEqual("another place" .. at, game.savedWindow(case.saved), "isOpen true, isSmall false")
    local corner = game.corner(game[case.frame])
    click(game, "Minimize")
    expectEqual("small at the other place" .. at, game.corner(game[case.frame]), corner)
  end

  -- Never dragged: a small tracker opens where the large one would, alone and beside the other in both its forms.
  for _, beside in ipairs({ "nothing", "small", "large" }) do
    local at = (", %s, beside: %s"):format(case.frame, beside)
    local game = newGame()
    local tracker, other = game[case.frame], game[case.other]
    if beside ~= "nothing" then
      game.type(case.other == "BaggregateXP" and "xp" or "tracker")
      if beside == "small" then game.clickArrow("Minimize", other) end
    end
    game.type(case.command)
    local corner, otherCorner = game.corner(tracker), game.corner(other)
    for _ = 1, 2 do
      game.clickArrow("Minimize", tracker)
      expectEqual("never dragged, made small" .. at, game.corner(tracker), corner)
      game.type(case.command)
      game.type(case.command)
      expectEqual("never dragged, opened small" .. at, game.corner(tracker) .. ", " .. tracker.height,
        corner .. ", 84")
      game.clickArrow("Maximize", tracker)
      expectEqual("never dragged, large again" .. at, game.corner(tracker) .. ", " .. tracker.height,
        corner .. ", " .. case.full)
      expectEqual("never dragged, the other one" .. at, game.corner(other), otherCorner)
      expectEqual("never dragged, counted as dragged" .. at, tracker:IsUserPlaced(), false)
    end
  end
end

do -- both after a login, never dragged, in all four mixes
  for _, isGoldSmall in ipairs({ false, true }) do
    for _, isXPSmall in ipairs({ false, true }) do
      local game = newGame({ character = {
        trackerWindow = { isOpen = true, isSmall = isGoldSmall }, xpWindow = { isOpen = true, isSmall = isXPSmall },
      } }, "login")
      expectEqual("both after a login, heights", game.tracker.height .. " " .. game.BaggregateXP.height,
        (isGoldSmall and 84 or 254) .. " " .. (isXPSmall and 84 or 333))
      expectEqual("both after a login, corners", game.corner(game.tracker) .. ", " .. game.corner(), "16 511, 276 511")
    end
  end
end

-- Reset Position. With the XP history: tests/xp_history_test.lua

-- Opens these windows one after the other, each in its own way. names: such as "gold history"
local function openInOrder(game, names)
  for name in names:gmatch("%a+") do
    if name == "history" then
      game.press("History", game.tracker)
    else
      game.type(({ row = "", gold = "tracker", xp = "xp" })[name])
    end
  end
end
-- The upper left corner of each window that is open
local function describeOpen(game)
  local places = {}
  for _, case in ipairs({
    { "row", "BaggregatePriceRow" }, { "gold", "BaggregateTracker" }, { "xp", "BaggregateXP" },
    { "history", "BaggregateHistory" },
  }) do
    if game[case[2]]:IsShown() then table.insert(places, case[1] .. " " .. game.corner(game[case[2]])) end
  end
  return table.concat(places, ", ")
end
local function expectForgotten(name, game)
  expectEqual(name .. ", moved", game.hasMovedWindow(), false)
  expectEqual(name .. ", counted as dragged", next(game.places()), nil)
end
-- keepsPlacedMark: see addPlaces in tests/own_frames.lua
local function newDragged(saved, keepsPlacedMark)
  local game = newGame(saved)
  game.keepsPlacedMark = keepsPlacedMark
  return game
end

-- Open windows. Each stands where another one belongs, and the row where the gold tracker belongs. The row is from
-- 467.5 to 897.5, so the XP tracker goes past it. Then the history, 304 wide, has no room and ends 8 before the row.
for names, expected in pairs({
  ["row gold xp history"] = "row 467.5 386, gold 16 511, xp 905.5 511, history 155.5 511",
  ["gold xp history"] = "gold 16 511, xp 276 511, history 536 511",
  ["gold history"] = "gold 16 511, history 276 511", ["gold xp"] = "gold 16 511, xp 276 511",
  ["row gold"] = "row 467.5 386, gold 16 511", ["gold"] = "gold 16 511", ["xp"] = "xp 16 550.5",
  -- The history alone, and beside an XP tracker. The gold tracker, from which it was opened, is closed.
  ["history"] = "history 16 570", ["xp history"] = "xp 16 550.5, history 276 550.5",
}) do
  local hasGold = names:find("gold", 1, true) ~= nil
  if hasGold or names == "xp" then
    local fresh = newGame()
    openInOrder(fresh, names)
    expectEqual("never dragged, " .. names, describeOpen(fresh), expected)
    expectForgotten("never dragged, " .. names, fresh)
  end
  for _, keepsPlacedMark in ipairs({ false, true }) do
    local at = (", %s, mark %s"):format(names, keepsPlacedMark and "kept" or "not kept")
    local game = newDragged({ account = { panelPlace = { left = 10, bottom = 200 } } }, keepsPlacedMark)
    openInOrder(game, hasGold and names or "gold " .. names)
    if names:find("history", 1, true) then game.drag(16, 450, game.BaggregateHistory) end
    if names:find("xp", 1, true) then game.drag(40, 500) end
    game.drag(276, 480, game.tracker)
    if not hasGold then game.type("tracker") end
    expectEqual("moved" .. at, game.hasMovedWindow(), true)
    game.resetPlaces()
    expectEqual("after the reset" .. at, describeOpen(game), expected)
    expectForgotten("after the reset" .. at, game)
    if hasGold and names ~= "gold" and names ~= "row gold" then
      expectEqual("the last one is raised" .. at, game.raised,
        names:find("history", 1, true) and game.BaggregateHistory or game.BaggregateXP)
    end

    -- Afterwards nothing comes back. The history and the row are closed after a login.
    for _, arrival in ipairs({ "reload", "login" }) do
      local places, saved = game.places(), game.leave()
      saved.places = places
      expectEqual("saved place of the row, " .. arrival .. at, saved.account.panelPlace, nil)
      game = newGame(saved, arrival)
      expectForgotten("after a " .. arrival .. at, game)
      openInOrder(game, (game.tracker:IsShown() and "" or "gold ") .. (game.isOpen() and "" or "xp ") .. "row")
      expectEqual("the row after a " .. arrival .. at, describeOpen(game):match("row [%d.]+ [%d.]+"),
        "row 467.5 386")
      if game.corner(game.tracker) ~= "16 511" then -- the XP tracker was there first
        expectEqual("both trackers after a " .. arrival .. at, describeOpen(game):match("gold.*"),
          "gold 276 550.5, xp 16 550.5")
      else
        expectEqual("both trackers after a " .. arrival .. at, describeOpen(game):match("gold.*"),
          "gold 16 511, xp 276 511")
      end
    end
  end
end

-- One tracker that was dragged. form: how it is when the places are reset.
for _, case in ipairs({
  { frame = "BaggregateTracker", command = "tracker", saved = "trackerWindow", word = "Gold", corner = "16 511",
    full = 254 },
  { frame = "BaggregateXP", command = "xp", saved = "xpWindow", word = "XP", corner = "16 550.5", full = 333 },
}) do
  for _, keepsPlacedMark in ipairs({ false, true }) do
    for form, height in pairs({ large = case.full, small = 84, ["pushed up"] = case.full }) do
      for _, state in ipairs({ "open", "closed", "off", "closed and off" }) do
        local at = (", %s, %s, %s, mark %s"):format(case.frame, form, state, keepsPlacedMark and "kept" or "not kept")
        local game = newDragged(nil, keepsPlacedMark)
        local frame = game[case.frame]
        game.type(case.command)
        if form ~= "large" then game.clickArrow("Minimize", frame) end
        game.drag(500, form == "pushed up" and 84 or 400, frame)
        local saved = "isOpen true"
        if form == "small" then saved = "isOpen true, isSmall true" end
        if form == "pushed up" then
          game.clickArrow("Maximize", frame)
          expectEqual("pushed up" .. at, game.savedWindow(case.saved), "isOpen true, isSmall false, top 84")
          saved = "isOpen true, isSmall false"
        end
        if state:find("closed", 1, true) then game.type(case.command) end
        if state:find("off", 1, true) then game.switch(false, case.word) end

        expectEqual("moved" .. at, game.hasMovedWindow(), true)
        game.resetPlaces()
        expectForgotten("reset" .. at, game)
        if state:find("off", 1, true) then game.switch(true, case.word) end
        if state:find("closed", 1, true) then
          expectEqual("closed after the reset" .. at, frame:IsShown(), false)
          game.type(case.command)
        end
        expectEqual("after the reset" .. at, game.corner(frame) .. " " .. frame.height, case.corner .. " " .. height)
        expectEqual("saved after the reset" .. at, game.savedWindow(case.saved), saved)
        expectForgotten("opened after the reset" .. at, game)
        if form == "small" then
          game.clickArrow("Maximize", frame)
          expectEqual("large after the reset" .. at, game.corner(frame), case.corner)
        end
      end
    end
  end
end

do -- the history, dragged and closed
  local game = newGame()
  openInOrder(game, "gold history")
  game.drag(700, 700, game.BaggregateHistory)
  game.press("History", game.tracker)
  game.resetPlaces()
  expectForgotten("the history was closed", game)
  game.press("History", game.tracker)
  expectEqual("the history opened after the reset", describeOpen(game), "gold 16 511, history 276 511")
end

do -- whether anything was moved, one window after the other
  for _, frame in ipairs({ "BaggregateTracker", "BaggregateXP", "BaggregateHistory" }) do
    local game = newGame()
    openInOrder(game, "gold xp history")
    expectEqual("moved before a drag", game.hasMovedWindow(), false)
    game.drag(700, 700, game[frame])
    expectEqual("moved after a drag of " .. frame, game.hasMovedWindow(), true)
    game.resetPlaces()
    expectEqual("moved after the reset of " .. frame, game.hasMovedWindow(), false)
    game.drag(700, 700, game[frame])
    expectEqual("moved after another drag of " .. frame, game.hasMovedWindow(), true)
  end
end

print("xp_test: ok")

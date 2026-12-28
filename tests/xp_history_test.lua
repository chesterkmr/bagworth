-- Run from the repo root: luajit tests/xp_history_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions and a few saved XP
-- sessions, presses the buttons, gains levels, moves the windows, scrolls, points at rows, answers the questions, and
-- looks at what the XP history shows and compares and where it stands. What it shares with the gold history is in
-- tests/history_test.lua, so there is only one case of each here. The stand-ins stop the test at any global name they
-- do not have.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local SCREEN_WIDTH, SCREEN_HEIGHT = 1365, 768 -- as in the build sheet
local SIZE = "304 372" -- of the window, from the build sheet
local EDGES = 48 -- of its width, what is not a row
local TITLE_EDGES = 30 + 24 -- of its width, what its template leaves beside the title, see TITLE_LEFT in UI.lua
local LETTER_WIDTH = 0.5 -- of the height of the font

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

local NOTHING_SAVED = "No sessions yet. Press Reset to end and save one."
local LEFT_OUT = "Sessions under a minute or with nothing counted aren't saved."
local EMPTY_TOP = "-- |  | no facts |  |  | no light" -- as game.top() says it

local function nothingToCompare(levels)
  return "-- |  | no facts | No best session yet. | It needs 10 minutes or more at " .. levels .. ". | no light"
end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- day: of December 2026. kills: also a list of the XP from kills, quests and other sources
local function newEntry(day, zone, seconds, character, kills, startLevel, level)
  local xp = type(kills) == "table" and kills or { kills, 0, 0 }
  return {
    startedAt = 1797854400 + (day - 21) * 24 * 3600, zone = zone, character = character, seconds = seconds,
    kills = xp[1], quests = xp[2], other = xp[3], startLevel = startLevel, level = level,
  }
end

-- How each of them looks in the list of a character of level 23
local function savedEntries()
  return {
    newEntry(23, "Felwood", 3600, "Thornwick", { 20000, 11000, 600 }, 52, 52),
    newEntry(22, "Duskwood", 3600, "Mossbeard", { 10000, 3000, 1000 }, 22, 23),
    newEntry(22, "Westfall", 7384.9, "Mossbeard", 14361, 21, 21),
    newEntry(21, nil, 3600, "Mossbeard", 3500, nil, 22), -- from before the update
    newEntry(20, "Redridge Mountains", 599.9, "Mossbeard", 1900, 23, 23),
    newEntry(19, "Loch Modan", 3600, "Mossbeard", 5000, 19, 20),
    newEntry(5, "Tanaris", 360000, "Grimhollow", 5000, 23, 23),
  }
end
local LINES = {
  "Felwood | 31,600 | 12/23/26 01:00:00 Level 52 Thornwick | no bar",
  "Duskwood | 14,000 | 12/22/26 01:00:00 Level 22-23 Mossbeard | gold 100%",
  "Westfall | 7,000 | 12/22/26 02:03:04 Level 21 Mossbeard | gray 50%",
  "Unknown | 3,500 | 12/21/26 01:00:00 Level 22 Mossbeard | gray 25%",
  "Redridge Mountains | 11,400 | 12/20/26 00:09:59 Level 23 Mossbeard | no bar",
  "Loch Modan | 5,000 | 12/19/26 01:00:00 Level 19-20 Mossbeard | no bar",
  "Tanaris | 50 | 12/05/26 100:00:00 Level 23 Grimhollow | gray 3%",
}
local BEST = "14,000 | Duskwood | 12/22/26 01:00:00 Level 22-23 Mossbeard |  |  | light"

-- Logs in with a character of level 23 and a paused XP session of half an hour with 6,000 XP per hour, so that the XP
-- tracker is open. entries: the saved XP sessions. options, each may be missing:
--   level: of the character. session: fields of the XP session that differ, false for none
--   hasGold: whether there are a gold session, so that its tracker is open too, and three entries in its history
--   state: what is saved about the window of the XP tracker. places: [window] = left and upper edge, for each that was
--     dragged before the last logout
--   texts: texts of the client that differ. scale: the game's Text Size, 1 if left out
local function newGame(entries, options)
  options = options or {}
  local game = { sounds = {}, scale = options.scale or 1, texts = 0 }
  local callbacks, now = {}, 1000

  -- Our own frames, with sizes, places and texts that can be measured

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(SCREEN_WIDTH, SCREEN_HEIGHT)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  standIns.addLetters(Own, getLineHeight, LETTER_WIDTH)

  local setText = Own.SetText
  function Own:SetText(text)
    game.texts = game.texts + 1
    setText(self, text)
  end
  function Own:SetAtlas(atlas, usesArtSize) self.atlas, self.usesArtSize = atlas, usesArtSize end
  function Own:SetValue(value, interpolation)
    if not self.edge then expectEqual("the bars of the history glide", interpolation, nil) end
    self.value = value
  end
  function Own:SetStatusBarColor(...) self.barColor = table.concat({ ... }, " ") end
  function Own:Restart() self.isRunning = true end
  function Own:Stop() self.isRunning = false end
  function Own:SetEnabled(enabled) self.isDisabled = not enabled end
  function Own:SetAlpha(alpha) self.alpha = alpha end

  -- index: of a row of the XP history from the top, or "gold" and that of a row of the gold history
  local lists = {}
  standIns.addRowMouse(game, created, Own, edgesOf, uiParent, function(index)
    if type(index) == "number" then return lists.xp.getRows()[index] end
    return lists.gold.getRows()[tonumber(index:match("^gold (%d+)$"))]
  end)

  local function registerCallback(_, event, func, owner)
    callbacks[event] = callbacks[event] or {}
    callbacks[event][owner] = func
  end
  local triggerEvent = standIns.newTrigger(callbacks)

  -- The game's bag window. Edges from the lower left corner of the screen.
  local bag = { isVisible = false }
  local function getBagEdge(edge) return function() return bag[edge] end end

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    GetTime = function() return now end, GetServerTime = function() return newEntry(25).startedAt end,
    UnitName = function() return "Anna" end, GetRealZoneText = function() return game.zone end,
    issecretvalue = function() return false end,
    C_Timer = { NewTicker = doNothing, After = doNothing }, -- the clock moves only with game.pass
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) game.lastLine = text end,
    }),
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d",
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.scale end }),
    GetFontInfo = getFontInfo,
    EventRegistry = { RegisterCallback = registerCallback, TriggerEvent = triggerEvent },
    CVarCallbackRegistry = { RegisterCallback = registerCallback },
    NORMAL_FONT_COLOR = gold,
    START = "Start", RESET = "Reset", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",

    -- Only for gold and the price row
    GetMoneyString = function(copper) return copper .. "c" end, COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    ITEMS = "Items", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = "Retrieving item information",
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", {
      IsVisible = function() return bag.isVisible end, GetEffectiveScale = function() return 1 end,
      GetLeft = getBagEdge("left"), GetRight = getBagEdge("right"),
      GetTop = getBagEdge("top"), GetBottom = getBagEdge("bottom"),
    }),
    BankFrame = strict("BankFrame", { IsVisible = function() return false end }),
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    ContainerFrame1 = standIns.newBagWindow("backpack", { IsVisible = function() return false end }),
    NUM_CONTAINER_FRAMES = 0,
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      AddOnRestrictionType = { Combat = 0 },
      ItemClass = { Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    C_Item = strict("C_Item", { GetItemClassInfo = standIns.getItemClassInfo }),
    ColorManager = { GetColorDataForItemQuality = function() return gold end },
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    hooksecurefunc = doNothing,
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  local historyGlobals, _, boxes = standIns.newHistoryGlobals(createFrame, game)
  local xpGlobals, character = standIns.newXPGlobals()
  character.level, character.xp, character.xpMax = options.level or 23, 500, 1000
  for _, values in ipairs({
    historyGlobals, xpGlobals, tooltipGlobals, standIns.newOptionsGlobals(game, createFrame, uiParent),
    standIns.newButtonGlobals(game), (standIns.newSignGlobals()), standIns.texts.English,
    (standIns.newRowGlobals(game, createFrame, uiParent)),
    { HOURS_ABBR = "%d Hr", MINUTES_ABBR = "%d Min" }, -- as wide as in the game, without the letters of a grammar code
    options.texts or {},
  }) do
    for name, value in pairs(values) do globals[name] = value end
  end

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = {
    getVendorPrice = doNothing, startBagWatch = function(_, callback) callback({}) end, stopBagWatch = doNothing,
  }
  standIns.loadFiles(game, toc, environment, ns, "Bags.lua")

  function game.fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end

  -- The login. The client puts a window that was dragged back before the first loading screen ends.
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  globals.BaggregateDB = { xpHistory = entries }
  globals.BaggregateCharacterDB = { xpWindow = options.state }
  if options.session ~= false then
    local session = {
      activeSeconds = 1800, kills = 2000, quests = 900, other = 100, inLevel = 100, level = character.level, xp = 500,
      xpMax = 1000, unnamed = 0, named = {}, startedAt = newEntry(24).startedAt, zone = "Wetlands",
      startLevel = character.level - 1,
    }
    for name, value in pairs(options.session or {}) do session[name] = value end
    globals.BaggregateCharacterDB.xpSession = session
  end
  if options.hasGold then
    globals.BaggregateCharacterDB.session = {
      activeSeconds = 1800, coins = 15000, items = 0, waiting = {}, isIncomplete = false,
      startedAt = newEntry(24).startedAt, zone = "Duskwood",
    }
    globals.BaggregateDB.history = {}
    for day = 23, 21, -1 do
      table.insert(globals.BaggregateDB.history, {
        startedAt = newEntry(day).startedAt, zone = "Gold " .. day, character = "Anna", seconds = 3600, copper = day,
        isIncomplete = false,
      })
    end
  end
  game.fire("ADDON_LOADED", "Baggregate")
  for name, place in pairs(options.places or {}) do
    game[name].isPlaced = true
    game[name].points = { TOPLEFT = {
      relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = place[1], y = place[2],
    } }
  end
  game.fire("PLAYER_ENTERING_WORLD", true, false)

  local window, goldWindow = game.BaggregateXPHistory, game.BaggregateHistory
  local xpTracker, goldTracker = game.BaggregateXP, game.BaggregateTracker

  local function findAll(accepts)
    local found = {}
    for _, object in ipairs(created) do
      if accepts(object) then table.insert(found, object) end
    end
    return found
  end
  for name, history in pairs({ xp = window, gold = goldWindow }) do
    lists[name] = findAll(function(object)
      return object.template == "WowScrollBoxList" and object.parent == history.content
    end)[1]
  end
  local list = lists.xp
  local function textsIn(font)
    return findAll(function(object) return object.parent == window.content and object.font == font end)
  end
  local bestZone = textsIn("BaggregateFontNormal")[1]
  local bestFacts = findAll(function(object) return object.day and object.parent == window.content end)[1]
  local sentence, upperNote = unpack(textsIn("BaggregateFontHighlight"))
  local leftOut, lowerNote = unpack(textsIn("BaggregateFontHighlightSmall"))

  -- The player

  -- frame: the window with the button, the XP tracker if left out.
  function game.press(word, frame)
    frame = frame or xpTracker
    local button = assert(findAll(function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == word and object.parent == frame.body
    end)[1], "there is no button " .. word)
    assert(button:IsVisible() and not button.isDisabled, word .. " cannot be pressed")
    button.scripts.OnMouseDown(button, "LeftButton")
    button.scripts.OnMouseUp(button, "LeftButton")
    button.scripts.OnClick(button, "LeftButton", false)
  end
  function game.pressGold() game.press("History", goldTracker) end
  function game.close()
    local button = findAll(function(object)
      return object.template == "UIPanelCloseButtonDefaultAnchors" and object.parent == window
    end)[1]
    button.scripts.OnClick(button, "LeftButton", false)
  end
  -- Closes every question or, without one, every window of the list: Blizzard_StaticPopup/StaticPopup.lua:846-861
  function game.escape()
    local wasAsked = false
    for _, box in pairs(boxes) do wasAsked = box.escape() or wasAsked end
    if wasAsked then return end
    for _, name in ipairs(specialFrames) do
      if game[name]:IsShown() then game[name]:Hide() end
    end
  end
  game.box, game.goldBox = boxes.BAGGREGATE_DELETE_XP_SESSION, boxes.BAGGREGATE_DELETE_SESSION
  function game.type(text) slashCommands.BAGGREGATE(text) end
  -- What the options page does with the switches of the trackers
  game.switchXP, game.switchGold = ns.switchXP, ns.switchTracker
  -- What it does for Reset Position
  game.resetPlaces, game.hasMovedWindow = ns.resetPlaces, ns.hasMovedWindow
  function game.showInterface(shown)
    uiParent:SetShown(shown)
    if shown then game.escape() end -- Blizzard_Game/Shared/Game.lua:91
  end

  -- left, top: from the upper left corner of the screen. When the mouse is released, the game picks the anchor. Here it
  -- is the lower right corner.
  function game.carryOn(dragged, left, top)
    dragged.points = { BOTTOMRIGHT = {
      relativeTo = uiParent, relativePoint = "BOTTOMRIGHT", x = left + dragged.width - SCREEN_WIDTH,
      y = SCREEN_HEIGHT - top - dragged.height,
    } }
  end
  function game.startDrag(dragged, left, top)
    dragged.scripts.OnDragStart(dragged, "LeftButton")
    game.carryOn(dragged, left, top)
  end
  function game.drop(dragged) dragged.scripts.OnDragStop(dragged) end
  function game.drag(dragged, left, top)
    game.startDrag(dragged, left, top)
    game.drop(dragged)
  end
  -- The edges count from the upper left corner of the screen.
  function game.openBag(left, right, top, bottom)
    bag = { isVisible = true, left = left, right = right, top = SCREEN_HEIGHT - top, bottom = SCREEN_HEIGHT - bottom }
  end
  function game.openRowAt(left, bottom) -- where the player has put it without a bag window
    globals.BaggregateDB.panelPlace = { left = left, bottom = bottom }
    game.type("")
  end
  function game.setScale(scale)
    game.scale = scale
    triggerEvent(nil, "TextSizeManager.OnTextScaleUpdated")
  end
  function game.changeColorblindMode() triggerEvent(nil, "colorblindMode") end
  game.scroll = list.scroll

  -- The character

  function game.pass(seconds) now = now + seconds end
  function game.gain(xp)
    character.xp = character.xp + xp
    game.fire("PLAYER_XP_UPDATE", "player")
  end
  -- In the order that the design of track-xp records. The third value of the first event is not looked at.
  function game.reachLevel(level)
    local before = character.level
    character.level, character.xp, character.xpMax = level, 0, 1000 + level * 100
    game.fire("PLAYER_LEVEL_CHANGED", before, level, true)
    game.fire("PLAYER_XP_UPDATE", "player")
  end

  -- What the window shows

  local function factsIn(facts)
    expectEqual("a sign or a word for incomplete", facts.sign or facts.word, nil)
    return table.concat({ facts.day.text, facts.length.text, facts.levels.text, facts.character.text }, " ")
  end

  function game.title() return window.title.text end
  -- Number, zone, facts, both lines about comparing, light
  function game.top()
    return table.concat({
      window.number.text, bestZone.text, bestFacts:IsVisible() and factsIn(bestFacts) or "no facts",
      upperNote.text, lowerNote.text, window.light:IsVisible() and "light" or "no light",
    }, " | ")
  end
  function game.sentence() return sentence:IsVisible() and sentence.text or "" end
  function game.leftOut() return leftOut:IsVisible() and leftOut.text or "" end

  -- Each visible row from the top down: zone, amount, facts, color and length of the bar
  function game.rows()
    local rows = {}
    for index, row in ipairs(list.getRows()) do
      assert(row:IsVisible(), "a row is hidden")
      expectEqual("a second amount in a row", row.largerCoin or row.smallerCoin, nil)
      -- The groove and the edge of the bar go with it.
      local art = findAll(function(object) return object.parent == row.bar and object.atlas end)
      expectEqual("art of the bar", #art, 2)
      for _, texture in ipairs(art) do
        expectEqual("art of the bar in sight", texture:IsVisible(), row.bar:IsVisible())
      end
      local bar = "no bar"
      if row.bar:IsVisible() then
        local color = ({ ["1 0.8 0"] = "gold", ["0.7 0.7 0.7"] = "gray" })[row.bar.barColor]
        bar = ("%s %.0f%%"):format(assert(color, "color of the bar"), row.bar.value * 100)
      end
      rows[index] = table.concat({ row.zone.text, row.amount.text, factsIn(row.facts), bar }, " | ")
    end
    return table.concat(rows, "\n")
  end
  -- The zones alone
  function game.zones(name)
    local zones = {}
    for index, row in ipairs(lists[name or "xp"].getRows()) do zones[index] = row.zone.text end
    return table.concat(zones, ", ")
  end
  standIns.addNames(game, window, list, bestZone, created) -- the names with their signs
  -- How far the list stands from its top, in rows. first: the number of the entry in the uppermost row.
  function game.distance(first)
    local row = list.getRows()[1]
    return first - 1 + (row:GetTop() - list:GetTop()) / row.height
  end

  -- The zones of the rows that light up
  function game.flashes()
    local zones = {}
    for _, row in ipairs(list.getRows()) do
      if row.flash.isRunning then table.insert(zones, row.zone.text) end
    end
    return table.concat(zones, ", ")
  end
  -- The rows with strip and X: their zones, and how bright the X is
  function game.lit()
    local lit = {}
    for _, row in ipairs(list.getRows()) do
      expectEqual("strip without X, or X without strip", row.strip:IsVisible(), row.delete:IsVisible())
      if row.strip:IsVisible() then table.insert(lit, row.zone.text .. " " .. row.delete.alpha) end
    end
    return table.concat(lit, ", ")
  end
  function game.tooltip() return tooltip.read() end

  -- How the History button of the XP tracker looks: "Up" or "Down"
  function game.button()
    local button = findAll(function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == "History" and object.parent == xpTracker.body
    end)[1]
    return button.Middle.file:match("^Interface\\Buttons\\UI%-Panel%-Button%-(%a+)$")
  end
  function game.note() return xpTracker.note.text end
  function game.isOpen() return window:IsVisible() end
  function game.isGoldOpen() return goldWindow:IsVisible() end
  function game.listens() return window.events.PLAYER_LEVEL_CHANGED or false end
  function game.size() return window.width .. " " .. window.height end

  -- The edges, counted from the upper left corner of the screen. frame: the XP history if left out.
  function game.place(frame)
    local left, right, top, bottom = edgesOf(frame or window)
    return ("%g to %g, %g to %g"):format(left, right, SCREEN_HEIGHT - top, SCREEN_HEIGHT - bottom)
  end

  -- In a visible row, from its upper edge down: the middle of zone and amount, the top of the facts, the top of the X.
  -- Then from its left edge: zone, right end of the amount, facts, X.
  function game.rowPlaces(index)
    local row = list.getRows()[index]
    local function middleOf(object) return row:GetTop() - (object:GetTop() + object:GetBottom()) / 2 end
    expectEqual("size of the X", row.delete.width .. " " .. row.delete.height, "12 12")
    expectEqual("what of it takes a click", table.concat(row.delete.insets, " "), "-6 -6 -6 -6") -- 24 by 24
    return ("%g %g %g %g"):format(middleOf(row.zone), middleOf(row.amount), row:GetTop() - row.facts:GetTop(),
      row:GetTop() - row.delete:GetTop()),
      ("%g %g %g %g"):format(row.zone:GetLeft() - row:GetLeft(), row.amount:GetRight() - row:GetLeft(),
        row.facts:GetLeft() - row:GetLeft(), row.delete:GetLeft() - row:GetLeft())
  end
  function game.getRow(index) return list.getRows()[index] end -- the frame itself

  -- No text is cut off, runs into another one or leaves its place.
  function game.expectFit(name)
    local function expectOrder(what, ...)
      local places = { ... }
      for index = 2, #places do
        assert(places[index - 1] <= places[index] + 1e-6, ("%s, %s: %s"):format(name, what, table.concat(places, " ")))
      end
    end
    local function expectFacts(what, facts, left, right)
      local gap = 8 * game.scale
      expectOrder(what, left, facts.day:GetLeft(), facts.day:GetRight(), facts.length:GetLeft() - gap)
      expectOrder(what, facts.length:GetRight(), facts.levels:GetLeft() - gap)
      expectOrder(what, facts.levels:GetRight(), facts.character:GetLeft() - gap)
      expectOrder(what, facts.character:GetRight(), right)
    end

    expectOrder("title", window.title:GetUnboundedStringWidthForText(window.title.text), window.width - TITLE_EDGES)
    local innerLeft, innerRight = window:GetLeft() + 18, window:GetRight() - 12
    for what, text in pairs({ number = window.number, ["first line"] = upperNote, ["second line"] = lowerNote }) do
      expectOrder(what, innerLeft, text:GetLeft(), text:GetRight(), innerRight)
    end
    local zoneOnTop = standIns.readZone(bestZone, created)
    expectOrder("best zone", innerLeft, zoneOnTop.left, zoneOnTop.right, innerRight)
    if bestFacts:IsVisible() then expectFacts("best facts", bestFacts, innerLeft, innerRight) end
    for what, text in pairs({ sentence = sentence, ["what is left out"] = leftOut }) do
      if text:IsVisible() then
        expectEqual(("%s, middle of %s"):format(name, what), text:GetLeft() + text:GetRight(), innerLeft + innerRight)
      end
    end
    local rows = list.getRows()
    if leftOut:IsVisible() then
      expectOrder("what is left out", innerLeft, leftOut:GetLeft(), leftOut:GetRight(), innerRight)
      expectOrder("what is left out", leftOut:GetTop(), (rows[#rows] or sentence):GetBottom())
    end
    for index, row in ipairs(rows) do
      local left, right = row:GetLeft() + 6, row:GetRight() - 6
      local zone = standIns.readZone(row.zone, created)
      expectOrder("zone and amount of row " .. index, left, zone.left)
      expectOrder("zone and amount of row " .. index, zone.right + 16, row.amount:GetLeft())
      expectOrder("zone and amount of row " .. index, row.amount:GetRight(), right)
      expectFacts("facts of row " .. index, row.facts, left, right - 24)
    end
  end
  -- Where the two lines about comparing stand: how far their middles are from those of zone and facts of a best one
  function game.notePlaces()
    local function middleOf(object) return (object:GetTop() + object:GetBottom()) / 2 end
    return ("%g %g, %g %g"):format(middleOf(upperNote) - middleOf(bestZone), middleOf(lowerNote) - middleOf(bestFacts),
      upperNote:GetLeft() + upperNote:GetRight() - window.number:GetLeft() - window.number:GetRight(),
      lowerNote:GetLeft() + lowerNote:GetRight() - window.number:GetLeft() - window.number:GetRight())
  end

  return game
end

local function open(...)
  local game = newGame(...)
  if not game.BaggregateXP:IsVisible() then game.type("xp") end
  game.press("History")
  return game
end

-- first: the entry of savedEntries in the uppermost row
local function expectRows(name, game, first)
  expectEqual(name, "\n" .. game.rows(), "\n" .. table.concat(LINES, "\n", first, first + 4))
end

local function repeated(count, ...)
  local entries = {}
  for index = 1, count do entries[index] = newEntry(...) end
  return entries
end

-- The title: at the present level, whether anything is saved or not

for level, levels in pairs({
  [1] = "Level 1", [2] = "Levels 1-2", [3] = "Levels 1-3", [23] = "Levels 21-23", [60] = "Levels 58-60",
}) do
  for name, entries in pairs({ ["nothing saved"] = {}, ["with entries"] = savedEntries() }) do
    expectEqual(("the title at level %d, %s"):format(level, name), open(entries, { level = level }).title(),
      "Best XP per Hour, " .. levels)
  end
end

-- The states

do
  local game = open(savedEntries())
  expectEqual("best session", game.top(), BEST)
  expectRows("rows", game, 1)
  expectEqual("sentence", game.sentence(), "")
  expectEqual("what is left out", game.leftOut(), "")
  expectEqual("size", game.size(), SIZE)
  game.expectFit("normal Text Size")

  game.setScale(2)
  -- The facts are the widest part: day, length, levels, character, room for the X.
  expectEqual("size at 200%", game.size(), EDGES + 80 + 16 + 90 + 16 + 110 + 16 + 100 + 24 .. " 538")
  expectEqual("best session at 200%", game.top(), BEST)
  expectRows("rows at 200%", game, 1)
  game.expectFit("200%")
  game.setScale(1)
  expectEqual("size back at 100%", game.size(), SIZE)
end

do -- nothing saved
  local game = open({})
  local title = "Best XP per Hour, Levels 21-23"
  for scale, size in ipairs({ SIZE, EDGES + #title * 9 + 6 .. " 538" }) do -- at 200% the title is the widest part
    game.setScale(scale)
    local at = ", Text Size " .. scale
    expectEqual("nothing saved, title" .. at, game.title(), title)
    expectEqual("nothing saved, best session" .. at, game.top(), EMPTY_TOP)
    expectEqual("nothing saved, rows" .. at, game.rows(), "")
    expectEqual("nothing saved, sentence" .. at, game.sentence(), NOTHING_SAVED)
    expectEqual("nothing saved, what is left out" .. at, game.leftOut(), LEFT_OUT)
    expectEqual("nothing saved, size" .. at, game.size(), size)
    game.expectFit("nothing saved" .. at)
  end
end

-- Nothing is compared. levels: how the second line names them.
for name, case in pairs({
  ["only sessions of another character"] = { 5, "levels 3-5", {
    newEntry(22, "Felwood", 3600, "Thornwick", 30000, 52, 52),
    newEntry(21, "Tanaris", 3600, "Thornwick", 25000, 49, 50),
  }, "Felwood | 30,000 | 12/22/26 01:00:00 Level 52 Thornwick | no bar\n"
    .. "Tanaris | 25,000 | 12/21/26 01:00:00 Level 49-50 Thornwick | no bar" },
  ["the first session is short"] = { 23, "levels 21-23", { newEntry(21, "Duskwood", 300, "Anna", 500, 23, 23) },
    "Duskwood | 6,000 | 12/21/26 00:05:00 Level 23 Anna | no bar" },
  ["a new character"] = { 1, "level 1", savedEntries(), LINES[1] },
}) do
  local game = open(case[3], { level = case[1] })
  for _, scale in ipairs({ 1, 2 }) do
    game.setScale(scale)
    local at = (": %s, Text Size %d"):format(name, scale)
    expectEqual("nothing to compare" .. at, game.top(), nothingToCompare(case[2]))
    expectEqual("nothing to compare, first rows" .. at, game.rows():sub(1, #case[4]), case[4])
    assert(not game.rows():find("%%"), "a row has a bar" .. at)
    expectEqual("nothing to compare, sentence" .. at, game.sentence(), "")
    expectEqual("nothing to compare, what is left out" .. at, game.leftOut(), #case[3] < 5 and LEFT_OUT or "")
    expectEqual("nothing to compare, height" .. at, game.BaggregateXPHistory.height, scale == 1 and 372 or 538)
    expectEqual("nothing to compare, places of the lines" .. at, game.notePlaces(), "0 0, 0 0")
    game.expectFit("nothing to compare" .. at)
  end
end

do -- the second line is the widest part, and only while it is shown
  local entries = { newEntry(21, "A", 300, "Anna", 500, 23, 23) }
  local game = open(entries)
  game.setScale(2)
  expectEqual("width with the two lines", game.size(),
    EDGES + #"It needs 10 minutes or more at levels 21-23." * 10 .. " 538")
  game.press("Reset") -- 6,000 XP per hour, and long enough
  expectEqual("the first one that is compared", game.top(),
    "6,000 | Wetlands | 12/24/26 00:30:00 Level 22-23 Anna |  |  | light")
  -- day, length, levels, character, room for the X
  expectEqual("width without the two lines", game.size(), EDGES + 80 + 16 + 80 + 16 + 110 + 16 + 40 + 24 .. " 538")
end

-- Every text counts for the width, also of an entry that is out of sight.
for name, case in pairs({
  zone = { 60 * 6 + 16 + 5 * 7, newEntry(1, ("x"):rep(60), 3600, "Anna", 7000, 22, 23) },
  character = { 40 + 8 + 40 + 8 + 55 + 8 + 60 * 5 + 24, newEntry(1, "Duskwood", 3600, ("x"):rep(60), 7000, 22, 23) },
  ["zone and an amount of 1,234,567"] = {
    50 * 6 + 16 + 9 * 7, newEntry(1, ("x"):rep(50), 100 * 3600, "Anna", 123456700, 22, 23),
  },
}) do
  local entries = repeated(6, 2, "Westfall", 3600, "Anna", 7000, 23, 23)
  table.insert(entries, case[2])
  local game = open(entries)
  expectEqual("width with a long " .. name, game.BaggregateXPHistory.width, EDGES + case[1])
  game.scroll(2)
  game.expectFit("a long " .. name)
  game.setScale(2)
  game.scroll(2)
  game.expectFit("a long " .. name .. ", 200%")
end
-- The number itself: rounded as in the tracker, 1,234,567 is 1,230,000. The tooltip has it in full.
do
  local game = open({ newEntry(1, "Duskwood", 3600, "Anna", 1234567, 22, 23) })
  expectEqual("a very large amount", game.top(),
    "1,230,000 | Duskwood | 12/01/26 01:00:00 Level 22-23 Anna |  |  | light")
  game.point(1)
  assert(game.tooltip():find("Total: 1,234,567", 1, true), "the tooltip rounds")
end

-- The places in a row, with a bar and without one: 7 lower, at every Text Size. The X is 12 high, and its middle is .5
-- below that of the facts.
-- [Text Size] = as game.rowPlaces says it, with a bar
for scale, vertical in pairs({
  [1] = { 12, 12, 21, 20.5 }, [1.1] = { 12.7, 12.7, 22.4, 22.4 }, [2] = { 19, 19, 35, 39.5 },
}) do
  local at = ", Text Size " .. scale
  local entries = {}
  for index = 1, 8 do -- every second one is compared
    entries[index] = newEntry(21, "Zone " .. index, 3600, "Anna", 7000, 22, index % 2 == 0 and 23 or 30)
  end
  local game = open(entries)
  game.setScale(scale)
  local places = { [true] = ("%g %g %g %g"):format(unpack(vertical)) }
  for index, place in ipairs(vertical) do vertical[index] = place + 7 end
  places[false] = ("%g %g %g %g"):format(unpack(vertical))

  -- Scrolled down and back. Each step gives the frame of the row that goes to one of the other kind.
  local shown, changes, before = {}, { [true] = 0, [false] = 0 }, 1
  for _, first in ipairs({ 1, 2, 3, 4, 3, 2, 1 }) do
    game.scroll(first - before)
    before = first
    game.expectFit("rows" .. at .. ", from entry " .. first)
    local bars = {}
    for line in game.rows():gmatch("[^\n]+") do table.insert(bars, line:match("%d+") .. line:match("|[^|]+$")) end
    for index = 1, 5 do
      local hasBar = (first + index) % 2 == 1
      local name = (" of row %d from entry %d%s"):format(index, first, at)
      expectEqual("bar" .. name, bars[index], first + index - 1 .. (hasBar and "| gold 100%" or "| no bar"))
      local vertically, horizontally = game.rowPlaces(index)
      expectEqual("places from the top" .. name, vertically, places[hasBar])
      local right = game.BaggregateXPHistory.width - EDGES + 6
      expectEqual("places from the left" .. name, horizontally, ("6 %g 6 %g"):format(right, right - 12))
      local row = game.getRow(index)
      if shown[row] == not hasBar then changes[hasBar] = changes[hasBar] + 1 end
      shown[row] = hasBar
    end
  end
  assert(changes[true] > 0 and changes[false] > 0, "no frame has shown a row of each kind" .. at)
end

-- Which sessions are compared

-- Each case: level, entries, and what stands behind each row
for name, case in pairs({
  ["near enough"] = { 23, "gray 50%, gold 100%, no bar", {
    newEntry(23, "A", 3600, "Anna", 5000, 23, 23), newEntry(22, "B", 3600, "Anna", 10000, 21, 21),
    newEntry(21, "C", 3600, "Anna", 20000, 20, 20),
  } },
  ["above the present level"] = { 23, "no bar, gold 100%", {
    newEntry(23, "A", 3600, "Thornwick", 50000, 25, 25), newEntry(22, "B", 3600, "Anna", 5000, 23, 23),
  } },
  ["ten minutes"] = { 23, "no bar, gold 100%", {
    newEntry(23, "A", 599, "Anna", 5000, 23, 23), newEntry(22, "B", 600, "Anna", 1000, 23, 23),
  } },
  ["short and lucky"] = { 23, "gold 100%, no bar", {
    newEntry(23, "A", 3600, "Anna", 5000, 23, 23), newEntry(22, "B", 130, "Anna", 1900, 23, 23),
  } },
  ["several levels in one session"] = { 23, "gold 100%, no bar", {
    newEntry(23, "A", 3600, "Anna", 5000, 18, 22), newEntry(22, "B", 3600, "Anna", 9000, 18, 20),
  } },
  ["the lowest levels"] = { 2, "gold 100%, gray 50%, no bar", {
    newEntry(23, "A", 3600, "Anna", 5000, 1, 2), newEntry(22, "B", 3600, "Anna", 2500, 1, 1),
    newEntry(21, "C", 3600, "Anna", 9000, 2, 3),
  } },
  ["equal sessions"] = { 23, "gray 50%, gold 100%, gold 100%", {
    newEntry(23, "A", 3600, "Anna", 5000, 23, 23), newEntry(22, "B", 3600, "Anna", 10000, 23, 23),
    newEntry(21, "C", 1800, "Anna", 5000, 23, 23),
  } },
}) do
  local game = open(case[3], { level = case[1] })
  local bars = {}
  for bar in game.rows():gmatch("| ([^|\n]+)%f[\n%z]") do table.insert(bars, bar) end
  expectEqual("bars, " .. name, table.concat(bars, ", "), case[2])
  local best = ({ ["near enough"] = "B", ["above the present level"] = "B", ["ten minutes"] = "B",
    ["equal sessions"] = "B" })[name] or "A"
  expectEqual("best session, " .. name, game.top():match("| (%a+) |"), best)
end

do -- "Levels gained in a pause", and "Zone changed during the session" and its day
  local game = open({}, { level = 20 })
  game.zone = "Duskwood"
  game.reachLevel(21)
  game.reachLevel(22)
  game.reachLevel(23)
  game.press("Reset")
  expectEqual("levels gained in a pause", game.rows(),
    "Wetlands | 6,000 | 12/24/26 00:30:00 Level 19-20 Anna | no bar")
  expectEqual("levels gained in a pause, best session", game.top(), nothingToCompare("levels 21-23"))
end

do -- "Another character is played"
  local game = open(savedEntries(), { level = 52 })
  expectEqual("another character, title", game.title(), "Best XP per Hour, Levels 50-52")
  expectEqual("another character, best session", game.top(),
    "31,600 | Felwood | 12/23/26 01:00:00 Level 52 Thornwick |  |  | light")
  expectEqual("another character, rows", (game.rows():gsub("| [^|\n]+%f[\n%z]", "|")),
    (table.concat(LINES, "\n", 1, 5):gsub("| [^|\n]+%f[\n%z]", "|")))
  expectEqual("another character, bars", select(2, game.rows():gsub("no bar", "")), 4)
  assert(game.rows():find("gold 100%", 1, true), "the best session of the other character has no full bar")
end

do -- the oldest of many
  local entries = repeated(199, 21, "Westfall", 3600, "Anna", 10000, 23, 23)
  table.insert(entries, newEntry(1, "Tanaris", 3600, "Anna", 5000, 23, 23))
  local game = open(entries)
  game.scroll(200)
  expectEqual("the oldest of 200", game.rows():match("[^\n]+$"),
    "Tanaris | 5,000 | 12/01/26 01:00:00 Level 23 Anna | gray 50%")
end

-- What the history leaves out

do
  local game = open(repeated(4, 21, "Westfall", 3600, "Thornwick", 7000, 52, 52))
  expectEqual("four sessions, none compared", game.top(), nothingToCompare("levels 21-23"))
  expectEqual("four sessions, what is left out", game.leftOut(), LEFT_OUT)
  game.expectFit("four sessions, none compared")
  game.press("Reset")
  expectEqual("the fifth session, what is left out", game.leftOut(), "")
  expectEqual("the fifth session, size", game.size(), SIZE)
end

-- Pointing at a row

local FELWOOD = "ANCHOR_RIGHT Total: 31,600\nKills: 20,000 (gold)\nQuests: 11,000 (gold)\nOther: 600 (gold)\n\n"
  .. "Ended at level 52 and you're level 23, so it isn't compared. (white)"
local DUSKWOOD = "ANCHOR_RIGHT Total: 14,000\nKills: 10,000 (gold)\nQuests: 3,000 (gold)\nOther: 1,000 (gold)"
local LOCH_MODAN = "ANCHOR_RIGHT Total: 5,000\nKills: 5,000 (gold)\nQuests: 0 (gold)\nOther: 0 (gold)\n\n"
  .. "Ended at level 20 and you're level 23, so it isn't compared. (white)"
local REDRIDGE = "ANCHOR_RIGHT Total: 1,900\nKills: 1,900 (gold)\nQuests: 0 (gold)\nOther: 0 (gold)\n\n"
  .. "Too short to compare: under 10 minutes. (white)"

for _, leavesAtOnce in ipairs({ true, false }) do
  local at = leavesAtOnce and ", what is hidden loses the mouse at once" or ", what is hidden loses the mouse later"
  local entries = savedEntries()
  table.insert(entries, 1, newEntry(24, "Silithus", 300, "Thornwick", { 4000, 1500, 500 }, 52, 52))
  local game = open(entries)
  game.leavesAtOnce = leavesAtOnce
  local function expectPointed(name, lit, text)
    expectEqual(name .. at, game.lit(), lit)
    expectEqual(name .. ", tooltip" .. at, game.tooltip(), text)
  end
  game.point(3)
  expectPointed("a compared one", "Duskwood 0.5", DUSKWOOD)
  game.pointAtX(3)
  expectPointed("from the row to its X", "Duskwood 1", "ANCHOR_RIGHT Delete (gold)")
  game.point(3)
  expectPointed("from the X to its row", "Duskwood 0.5", DUSKWOOD)
  game.point(2)
  expectPointed("another level", "Felwood 0.5", FELWOOD)
  game.point(1)
  expectPointed("both reasons", "Silithus 0.5", "ANCHOR_RIGHT Total: 6,000\nKills: 4,000 (gold)\n"
    .. "Quests: 1,500 (gold)\nOther: 500 (gold)\n\n"
    .. "Ended at level 52 and you're level 23, so it isn't compared. (white)\n"
    .. "Too short to compare: under 10 minutes. (white)")
  game.scroll(2)
  game.point(5)
  expectPointed("over two levels, the last one counts", "Loch Modan 0.5", LOCH_MODAN)
  game.scroll(-1)
  game.point(5)
  expectPointed("a short one", "Redridge Mountains 0.5", REDRIDGE)
  game.pointAway()
  expectPointed("away from all", "", "")

  -- A new level: what is pointed at goes, and comes back when the game finds the mouse on a row again.
  game.point(2)
  game.reachLevel(24)
  expectPointed("a new level under the mouse", "", "")
  game.nextFrame()
  expectPointed("a new level under the mouse, next frame", "Duskwood 0.5", DUSKWOOD)
  game.point(1)
  expectPointed("the reason after a new level", "Felwood 0.5", (FELWOOD:gsub("level 23", "level 24")))
end

-- Dungeon, raid, battleground or open zone. What both histories do alike is in tests/history_test.lua. The zones of an
-- entry: name, seconds, kind.

local spendIn = standIns.spendIn
local CAVERNS = "<questlog-questtypeicon-dungeon 16x16> Wailing Caverns (Dungeon)"

do -- the names in the rows and at the top, where the best session goes from one kind to the next with each level
  local entries = {
    spendIn(newEntry(23, nil, 3600, "Anna", 9000, 20, 20), { "Wailing Caverns", 3120, "party" },
      { "The Barrens", 480 }),
    spendIn(newEntry(22, nil, 3600, "Anna", 8000, 21, 21), { "The Barrens", 1900 }, { "Molten Core", 1700, "raid" }),
    spendIn(newEntry(21, nil, 3600, "Anna", 7000, 22, 22), { "Duskwood", 1900 }, { "Westfall", 1700 }),
    newEntry(20, "Deadmines", 3600, "Anna", 6000, 23, 23), -- from before the update
    spendIn(newEntry(19, nil, 3600, "Anna", 5000, 24, 24), { "Alterac Valley", 3600, "pvp" }),
  }
  local game = open(entries, { level = 22, session = false })
  local rows = "[dungeon] Wailing Caverns\nThe Barrens + [raid]\nDuskwood\nDeadmines\n[pvp] Alterac Valley"
  for level, name in ipairs({ "[dungeon] Wailing Caverns", "The Barrens + [raid]", "Duskwood", "Deadmines",
    "[pvp] Alterac Valley", "" }) do
    if level > 1 then game.reachLevel(21 + level) end
    local at = " at level " .. 21 + level
    expectEqual("the names in the rows" .. at, game.names(), rows)
    expectEqual("the name at the top" .. at, game.bestName(), name)
    game.expectFit("signs" .. at)
  end
  expectEqual("nothing is left to compare, no sign", game.top(), nothingToCompare("levels 25-27"))

  game.askToDelete(2)
  expectEqual("the question names the zone alone", game.box.text,
    "Delete this session?\nThe Barrens, 12/22/26, 8,000 XP per hour")
end

-- One open zone, and an entry from before the update: rows, sizes and places are the same, compared or not.
for _, level in ipairs({ 23, 40 }) do
  local function look(entry)
    local game = open({ entry }, { level = level })
    game.point(1)
    local vertically, horizontally = game.rowPlaces(1)
    return table.concat({ game.rows(), game.top(), game.size(), vertically, horizontally, game.names(), game.bestName(),
      game.namePlaces(1), game.bestNamePlaces(), game.tooltip() }, "\n")
  end
  expectEqual("one open zone, level " .. level,
    look(spendIn(newEntry(21, nil, 3600, "Anna", 7000, 23, 23), { "Wailing Caverns", 3600 })),
    look(newEntry(21, "Wailing Caverns", 3600, "Anna", 7000, 23, 23)))
end

-- "Not compared in a dungeon": the whole is 7 lower, at every Text Size, also in a frame that has shown a row with a
-- bar before. A letter is 6 wide.
for scale, middle in pairs({ 12, [1.1] = 12.7, [2] = 19 }) do
  local at = ", Text Size " .. scale
  local entries = {}
  for index = 1, 12 do -- every second one is compared, and three kinds of names take turns
    entries[index] = newEntry(21, "Zone", 3600, "Anna", 7000, 22, index % 2 == 0 and 23 or 30)
    if index % 3 == 1 then spendIn(entries[index], { "Cave", 3600, "party" }) end
    if index % 3 == 2 then spendIn(entries[index], { "Zone", 1900 }, { "Core", 1700, "raid" }) end
  end
  local names = { [0] = "Zone", "[dungeon] Cave", "Zone + [raid]" }
  local places = {
    [0] = ("0 %g"):format(24 * scale), ("0 %g, %g %g"):format(18 * scale, 21 * scale, 24 * scale),
    ("0 %g, %g %g"):format(36 * scale, 39 * scale, 18 * scale),
  }
  local game = open(entries)
  game.setScale(scale)
  local first = 1
  for _, step in ipairs({ 0, 1, 1, 1, 3, 1, -2, -1, -4 }) do
    game.scroll(step)
    first = first + step
    game.expectFit("signs" .. at .. ", from entry " .. first)
    local expected = {}
    for index = 1, 5 do
      local entry = first + index - 1
      expected[index] = names[entry % 3]
      expectEqual(("places of the name of entry %d%s"):format(entry, at), game.namePlaces(index),
        ("6 %g: %s"):format(entry % 2 == 0 and middle or middle + 7, places[entry % 3]))
    end
    expectEqual("names from entry " .. first .. at, game.names(), table.concat(expected, "\n"))
  end
  expectEqual("the name at the top" .. at, game.bestName(), names[2]) -- entry 2, the first one that is compared
  expectEqual("its places" .. at, (game.bestNamePlaces():gsub("^(%S+) %S+:", "%1")), "0.000 " .. places[2])
end

do -- "Largest text": the plus and its sign count for the width
  local name = "Contraforte de Eira dos Montes"
  local game = open({ spendIn(newEntry(21, nil, 3600, "Anna", 7000, 23, 23), { name, 1900 },
    { "Ravina Brado Guerreiro", 1700, "pvp" }) })
  for _, scale in ipairs({ 1, 2 }) do
    game.setScale(scale)
    local width = ((#name + #" +") * 6 + 21 + #"7,000" * 7) * scale + 16
    expectEqual("size with a plus, Text Size " .. scale, game.size(),
      EDGES + math.max(256, width) .. (scale == 1 and " 372" or " 538"))
    game.expectFit("a plus, Text Size " .. scale)
  end
end

-- Pointing at an entry with zones, for a character of level 23. Each case: its length, its last level, the lines about
-- zones with the blank one below them, the reasons with the blank one above them, its zones
local AMOUNTS = "Total: 6,000%s\nKills: 4,000 (gold)\nQuests: 1,500 (gold)\nOther: 500 (gold)"
local OTHER_LEVEL = "Ended at level 52 and you're level 23, so it isn't compared. (white)"
local SHORT = "Too short to compare: under 10 minutes. (white)"
for name, case in pairs({
  ["compared, one open zone"] = { 3600, 23, "", "", { "Westfall", 3600 } },
  ["both reasons, one open zone"] = { 300, 52, "", "\n\n" .. OTHER_LEVEL .. "\n" .. SHORT, { "Silithus", 300 } },
  ["compared, a dungeon run"] = { 3600, 23, CAVERNS .. ": 52 Min (gold)\nThe Barrens: 8 Min (gold)\n\n", "",
    { "Wailing Caverns", 3120, "party" }, { "The Barrens", 480 } },
  ["dungeon at another level"] = { 3600, 52,
    "<questlog-questtypeicon-dungeon 16x16> Stratholme (Dungeon): 50 Min (gold)\n"
      .. "Eastern Plaguelands: 8 Min (gold)\nOther places: 2 Min (gold)\n\n", "\n\n" .. OTHER_LEVEL,
    { "Stratholme", 3000, "party" }, { "Eastern Plaguelands", 480 } },
  ["both reasons, a battleground"] = { 300, 52,
    "<questlog-questtypeicon-pvp 16x16> Warsong Gulch (Battleground): 5 Min (gold)\n\n",
    "\n\n" .. OTHER_LEVEL .. "\n" .. SHORT, { "Warsong Gulch", 300, "pvp" } },
}) do
  local entry = spendIn(newEntry(21, nil, case[1], "Anna", { 4000, 1500, 500 }, case[2], case[2]), unpack(case, 5))
  local game = open({ entry, newEntry(20, "Duskwood", 3600, "Mossbeard", { 10000, 3000, 1000 }, 22, 23) })
  -- The first line is white in any case. What the stand-in marks is a white one further down.
  local expected = "ANCHOR_RIGHT " .. case[3] .. AMOUNTS:format(case[3] == "" and "" or " (white)") .. case[4]
  for _ = 1, 2 do -- "From the row to its X and back"
    game.point(1)
    expectEqual("tooltip, " .. name, game.tooltip(), expected)
    game.pointAtX(1)
    expectEqual("tooltip of the X, " .. name, game.tooltip(), "ANCHOR_RIGHT Delete (gold)")
  end
  game.point(2)
  expectEqual("tooltip of the row below, " .. name, game.tooltip(), DUSKWOOD)
end

do -- from Reset to the row, with zones as the tracker notes them
  local zones = spendIn({}, { "Wetlands", 480 }, { "Uldaman", 1320, "party" }).zones
  local game = open(savedEntries(), { session = { zones = zones, zonedSeconds = 1800 } })
  game.press("Reset")
  expectEqual("the names after Reset", game.names(),
    "[dungeon] Uldaman\nFelwood\nDuskwood\nWestfall\nUnknown")
  expectEqual("the row lights up after Reset", game.flashes(), "Uldaman")
  expectEqual("the best session after Reset", game.bestName(), "Duskwood")
  game.point(1)
  expectEqual("the tooltip after Reset", game.tooltip():match("^(.-)\n\n"),
    "ANCHOR_RIGHT <questlog-questtypeicon-dungeon 16x16> Uldaman (Dungeon): 22 Min (gold)\nWetlands: 8 Min (gold)")
end

-- Deleting

local function threeEntries()
  return {
    newEntry(23, "Felwood", 3600, "Anna", 5000, 23, 23), newEntry(22, "Westfall", 3600, "Anna", 10000, 22, 23),
    newEntry(21, "Tanaris", 3600, "Anna", 2500, 22, 22),
  }
end
local function zonesIn(entries)
  local zones = {}
  for index, entry in ipairs(entries) do zones[index] = entry.zone end
  return table.concat(zones, ", ")
end

do
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(2)
  expectEqual("the question", game.box.text, "Delete this session?\nWestfall, 12/22/26, 10,000 XP per hour")
  expectEqual("not deleted before the answer", zonesIn(entries), "Felwood, Westfall, Tanaris")
  game.box.press("Delete")
  expectEqual("delete one", zonesIn(entries), "Felwood, Tanaris")
  expectEqual("best session deleted, the next best one", game.top(),
    "5,000 | Felwood | 12/23/26 01:00:00 Level 23 Anna |  |  | light")
  expectEqual("best session deleted, rows", game.rows(),
    "Felwood | 5,000 | 12/23/26 01:00:00 Level 23 Anna | gold 100%\n"
      .. "Tanaris | 2,500 | 12/21/26 01:00:00 Level 22 Anna | gray 50%")
  for _ = 1, 2 do
    game.askToDelete(1)
    game.box.press("Delete")
  end
  expectEqual("last entry deleted", #entries, 0)
  expectEqual("last entry deleted, best session", game.top(), EMPTY_TOP)
  expectEqual("last entry deleted, sentence", game.sentence(), NOTHING_SAVED)
end

do -- the last compared one is deleted
  local entries = savedEntries()
  for index = 7, 3, -1 do table.remove(entries, index) end
  local game = open(entries)
  game.askToDelete(2)
  game.box.press("Delete")
  expectEqual("the last compared one is deleted", game.top(), nothingToCompare("levels 21-23"))
  expectEqual("the last compared one is deleted, rows", game.rows(), LINES[1])
  expectEqual("the last compared one is deleted, sentence", game.sentence(), "")
end

for _, answer in ipairs({ "Cancel", "Escape" }) do
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(2)
  if answer == "Escape" then game.escape() else game.box.press(answer) end
  expectEqual("the question after " .. answer, game.box.isOpen, false)
  expectEqual("the history after " .. answer, game.isOpen(), true)
  expectEqual("saved after " .. answer, zonesIn(entries), "Felwood, Westfall, Tanaris")
end

do -- "Reset while the game asks"
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(1)
  game.press("Reset")
  expectEqual("Reset while the game asks, rows", game.zones(), "Wetlands, Felwood, Westfall, Tanaris")
  game.box.press("Delete")
  expectEqual("Reset while the game asks, saved", zonesIn(entries), "Wetlands, Westfall, Tanaris")
end

do -- the place in the list
  local entries = {}
  for index = 1, 30 do entries[index] = newEntry(21, "Zone " .. index, 3600, "Anna", 7000, 23, 23) end
  local game = open(entries)
  game.scroll(10.5)
  game.askToDelete(3)
  game.box.press("Delete")
  expectEqual("the rows after a deletion", game.zones(), "Zone 11, Zone 12, Zone 14, Zone 15, Zone 16, Zone 17")
  expectEqual("the place in the list after a deletion", game.distance(11), 10.5)
end

-- Opening and closing

-- At the highest level too, and with and without a session
for _, level in ipairs({ 23, 60 }) do
  for _, session in ipairs({ { level = level }, false }) do
    local at = (", level %d, %s"):format(level, session and "with a session" or "no session")
    local game = newGame(savedEntries(), { level = level, session = session })
    if not session then game.type("xp") end
    local sounds = #game.sounds
    expectEqual("button at first" .. at, game.button(), "Up")
    expectEqual("listens at first" .. at, game.listens(), false)
    game.press("History")
    expectEqual("the button opens the window" .. at, game.isOpen(), true)
    expectEqual("button while open" .. at, game.button(), "Down")
    expectEqual("listens while open" .. at, game.listens(), true)
    expectEqual("the gold history stays closed" .. at, game.isGoldOpen(), false)
    game.press("History")
    expectEqual("the button closes the window" .. at, game.isOpen(), false)
    expectEqual("button after closing" .. at, game.button(), "Up")
    expectEqual("listens after closing" .. at, game.listens(), false)
    expectEqual("sounds of the button" .. at, table.concat(game.sounds, " ", sounds + 1), "on quit")
  end
end

do
  local game = open(savedEntries())
  game.close()
  expectEqual("open after the X", game.isOpen(), false)
  expectEqual("button after the X", game.button(), "Up")
  expectEqual("sounds of the X", table.concat(game.sounds, " "), "on quit")

  game.press("History")
  game.type("xp")
  expectEqual("open after the tracker was closed", game.isOpen(), true)
  game.type("xp")
  expectEqual("button after the tracker was closed and opened", game.button(), "Down")

  game.showInterface(false)
  expectEqual("listens while the interface is hidden", game.listens(), false)
  game.showInterface(true)
  expectEqual("open after the interface was hidden", game.isOpen(), false)
  expectEqual("button after the interface was hidden", game.button(), "Up")
end

-- Reset while it is open: the new entry stands on top and lights up, compared or not.
for name, case in pairs({
  compared = { {}, "Wetlands | 6,000 | 12/24/26 00:30:00 Level 22-23 Anna | gray 43%", BEST },
  ["the new best one"] = { { kills = 6000 }, "Wetlands | 14,000 | 12/24/26 00:30:00 Level 22-23 Anna | gold 100%",
    "14,000 | Wetlands | 12/24/26 00:30:00 Level 22-23 Anna |  |  | light" },
  ["too short to be compared"] = { { activeSeconds = 120 },
    "Wetlands | 90,000 | 12/24/26 00:02:00 Level 22-23 Anna | no bar", BEST },
  ["another level"] = { { startLevel = 19, level = 20 },
    "Wetlands | 6,000 | 12/24/26 00:30:00 Level 19-20 Anna | no bar", BEST },
}) do
  local game = open(savedEntries(), { session = case[1] })
  game.scroll(2)
  game.press("Reset")
  expectEqual("saved while open, " .. name, game.rows():match("^[^\n]+"), case[2])
  expectEqual("saved while open, best session, " .. name, game.top(), case[3])
  expectEqual("the new entry lights up, " .. name, game.flashes(), "Wetlands")
end

do -- "History open": the session is saved because the player enters another dungeon, and the tracker goes on.
  local game = open(savedEntries(), { session = { zones = { { name = "Wetlands", seconds = 1800 } },
    zonedSeconds = 1800 } })
  game.press("Resume")
  game.scroll(2)
  game.instance = { "Scholomance", "party" }
  game.fire("ZONE_CHANGED_NEW_AREA")
  expectEqual("another dungeon while open", game.rows():match("^[^\n]+"),
    "Wetlands | 6,000 | 12/24/26 00:30:00 Level 22-23 Anna | gray 43%")
  expectEqual("the entry of the last dungeon lights up", game.flashes(), "Wetlands")
  expectEqual("the last dungeon, best session", game.top(), BEST)
end

do -- "Until the next Start", whatever happens to the entry
  local entries = {}
  local game = open(entries)
  game.press("Reset")
  for _, step in ipairs({
    { "nothing", function() end },
    { "deleting the entry", function()
      game.askToDelete(1)
      game.box.press("Delete")
      expectEqual("deleted right after Reset", #entries, 0)
    end },
    { "closing and opening both windows", function()
      game.press("History")
      game.type("xp")
      game.type("xp")
      game.press("History")
    end },
    { "a new Text Size", function() game.setScale(2) end },
  }) do
    step[2]()
    expectEqual("what Reset told, after " .. step[1], game.note(), "Saved to the history.")
  end
  game.press("Start")
  expectEqual("what Reset told, after Start", game.note(), "Shown after one minute.")
end

do -- not worth saving, and saved while the history is closed
  local game = open(savedEntries(), { session = { activeSeconds = 41 } })
  game.press("Reset")
  expectRows("not worth saving", game, 1)
  expectEqual("not worth saving, nothing lights up", game.flashes(), "")
  game = newGame(savedEntries())
  game.press("Reset")
  expectEqual("open after Reset", game.isOpen(), false)
  game.press("History")
  expectEqual("shown at the next opening", game.zones():match("^%a+"), "Wetlands")
  expectEqual("it does not light up later", game.flashes(), "")
end

-- The XP tracker gets small while the history is open.
for name, close in pairs({
  X = function(game) game.close() end, Escape = function(game) game.escape() end,
}) do
  local game = open(savedEntries())
  local place, rows = game.place(), game.rows()
  standIns.clickArrow(game.BaggregateXP, "Minimize")
  expectEqual("open after the tracker got small", game.isOpen(), true)
  expectEqual("place after the tracker got small", game.place(), place)
  expectEqual("rows after the tracker got small", game.rows(), rows)
  expectEqual("History in the small tracker works", pcall(game.press, "History"), false)
  close(game)
  expectEqual("open after " .. name .. " beside the small tracker", game.isOpen(), false)
  standIns.clickArrow(game.BaggregateXP, "Maximize")
  expectEqual("button in the large tracker after " .. name, game.button(), "Up")
  game.press("History")
  expectEqual("opened again after " .. name, game.isOpen(), true)
end

-- Both histories

-- Both trackers and both histories are open.
local function openBoth(entries)
  local game = newGame(entries or threeEntries(), { hasGold = true })
  game.pressGold()
  game.press("History")
  return game
end

do
  local entries = threeEntries()
  local game = openBoth(entries)
  game.askToDelete("gold 2")
  game.askToDelete(1)
  expectEqual("both ask, gold", game.goldBox.text, "Delete this session?\nGold 22, 12/22/26, 22c per hour")
  expectEqual("both ask, XP", game.box.text, "Delete this session?\nFelwood, 12/23/26, 5,000 XP per hour")
  game.box.press("Delete")
  expectEqual("the XP history has its answer", zonesIn(entries), "Westfall, Tanaris")
  expectEqual("the gold history has none yet", game.zones("gold"), "Gold 23, Gold 22, Gold 21")
  expectEqual("the other question stays", game.goldBox.isOpen, true)

  game.askToDelete(1)
  game.escape()
  expectEqual("both questions after Escape", game.box.isOpen or game.goldBox.isOpen, false)
  expectEqual("both histories after Escape", game.isOpen() and game.isGoldOpen(), true)
  game.escape()
  expectEqual("both histories after another Escape", game.isOpen() or game.isGoldOpen(), false)
  expectEqual("both trackers after another Escape",
    game.BaggregateXP:IsVisible() and game.BaggregateTracker:IsVisible(), true)
  expectEqual("saved after both", zonesIn(entries), "Westfall, Tanaris")
end

-- Every way to close the XP history that leaves the gold one open. isOther: it is the other tracker, so it is the XP
-- history that stays.
for name, case in pairs({
  X = { function(game) game.close() end }, History = { function(game) game.press("History") end },
  ["switching XP off"] = { function(game) game.switchXP(false) end },
  ["switching XP off while its tracker is closed"] = { function(game)
    game.type("xp")
    game.switchXP(false)
  end },
  ["switching gold off"] = { function(game) game.switchGold(false) end, true },
  ["closing it from its tracker"] = { function(game) game.pressGold() end, true },
}) do
  local entries = threeEntries()
  local game = openBoth(entries)
  local isOther = case[2] or false
  local places = game.place() .. ", " .. game.place(game.BaggregateHistory)
  game.askToDelete("gold 2")
  game.askToDelete(2)
  case[1](game)
  expectEqual("the XP history after " .. name, game.isOpen(), isOther)
  expectEqual("its question after " .. name, game.box.isOpen, isOther)
  expectEqual("the gold history after " .. name, game.isGoldOpen(), not isOther)
  expectEqual("its question after " .. name, game.goldBox.isOpen, not isOther)
  expectEqual("saved after " .. name, zonesIn(entries), "Felwood, Westfall, Tanaris")
  expectEqual("places after " .. name, game.place() .. ", " .. game.place(game.BaggregateHistory), places)
end

do -- what is dragged, saved and opened in one does not change the other
  local entries = threeEntries()
  local game = openBoth(entries)
  local place, rows = game.place(game.BaggregateHistory), game.zones("gold")
  game.drag(game.BaggregateXPHistory, 700, 100)
  game.press("Reset")
  expectEqual("the gold history after Reset of XP", game.zones("gold"), rows)
  expectEqual("the gold history after the other was dragged", game.place(game.BaggregateHistory), place)
  local before = game.rows()
  game.press("Reset", game.BaggregateTracker)
  expectEqual("the XP history after Reset of gold", game.rows(), before)
  expectEqual("the gold history after its Reset", game.zones("gold"), "Duskwood, " .. rows)
end

-- The XP tracker is switched off, before the login or during the game.
do
  local entries = threeEntries()
  local game = newGame(entries, { state = { isOpen = true, isOff = true } })
  expectEqual("the tracker after a login with it off", game.BaggregateXP:IsShown(), false)
  expectEqual("the history after a login with the tracker off", game.isOpen(), false)
  game.type("xp")
  assert(game.lastLine:find("turned off", 1, true), "the chat does not answer the command")
  expectEqual("the history after the command", game.isOpen(), false)
  expectEqual("saved after a login with the tracker off", zonesIn(entries), "Felwood, Westfall, Tanaris")
  expectEqual("History while off works", pcall(game.press, "History"), false)
  local sounds = #game.sounds
  game.switchXP(true)
  expectEqual("the history, switched on after the login", game.isOpen(), false)
  game.press("History")
  expectEqual("the history opened after that", game.zones(), "Felwood, Westfall, Tanaris")
  game.switchXP(false)
  expectEqual("open after switching off", game.isOpen(), false)
  expectEqual("sounds of the switch", table.concat(game.sounds, " ", sounds + 1), "on")
  game.switchXP(true)
  expectEqual("open after switching back on", game.isOpen(), false)
  expectEqual("the button after switching back on", game.button(), "Up")
end

-- A new level while it is open

do -- "The best session falls out"
  local entries = {}
  for index = 1, 12 do entries[index] = newEntry(21, "Zone " .. index, 3600, "Anna", 5000, 22, 22) end
  entries[3] = newEntry(21, "Zone 3", 3600, "Anna", 20000, 20, 20)
  entries[4] = newEntry(21, "Zone 4", 3600, "Anna", 10000, 21, 21)
  local game = open(entries, { level = 22, session = false })
  game.scroll(1.5)
  local function expectList(name, third, fourth, fifth)
    expectEqual(name .. ", distance", game.distance(2), 1.5)
    expectEqual(name .. ", rows", game.rows():match("Zone 3.-Zone 5[^\n]+"),
      "Zone 3 | 20,000 | 12/21/26 01:00:00 Level 20 Anna | " .. third .. "\n"
        .. "Zone 4 | 10,000 | 12/21/26 01:00:00 Level 21 Anna | " .. fourth .. "\n"
        .. "Zone 5 | 5,000 | 12/21/26 01:00:00 Level 22 Anna | " .. fifth)
    expectEqual(name .. ", zones", game.zones(), "Zone 2, Zone 3, Zone 4, Zone 5, Zone 6, Zone 7")
  end
  expectEqual("before the level, title", game.title(), "Best XP per Hour, Levels 20-22")
  expectEqual("before the level, best session", game.top():match("| (Zone %d+) |"), "Zone 3")
  expectList("before the level", "gold 100%", "gray 50%", "gray 25%")
  local corner = game.place():match("^%d+")
  game.reachLevel(23)
  expectEqual("the best session falls out, title", game.title(), "Best XP per Hour, Levels 21-23")
  expectEqual("the best session falls out", game.top(),
    "10,000 | Zone 4 | 12/21/26 01:00:00 Level 21 Anna |  |  | light")
  expectList("the best session falls out", "no bar", "gold 100%", "gray 50%")
  expectEqual("the best session falls out, left edge", game.place():match("^%d+"), corner)
  game.expectFit("the best session falls out")

  game.reachLevel(24)
  expectList("another level", "no bar", "no bar", "gold 100%")
  game.reachLevel(25)
  expectEqual("nothing is left to compare", game.top(), nothingToCompare("levels 23-25"))
  expectList("nothing is left to compare", "no bar", "no bar", "no bar")
  expectEqual("nothing is left to compare, sentence", game.sentence(), "")
end

do -- "While the game asks"
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(3)
  local text = game.box.text
  game.reachLevel(26)
  expectEqual("the question after a new level", game.box.isOpen and game.box.text, text)
  game.box.press("Delete")
  expectEqual("deleted after a new level", zonesIn(entries), "Felwood, Westfall")
end

do -- a new entry lights up, and Reset right after the level
  local game = open(savedEntries(), { session = { level = 23 } })
  game.press("Resume")
  game.reachLevel(24)
  game.gain(100)
  game.pass(60)
  game.press("Reset")
  expectEqual("Reset after a new level", game.rows():match("^[^\n]+"),
    "Wetlands | 6,960 | 12/24/26 00:31:00 Level 22-24 Anna | gray 50%")
  expectEqual("Reset after a new level, lights up", game.flashes(), "Wetlands")
  game.reachLevel(25)
  expectEqual("a new level ends the light", game.flashes(), "")
  expectEqual("a new level under the new entry", game.title(), "Best XP per Hour, Levels 23-25")
end

do -- the highest level, and a level that comes while it is closed
  local game = open({ newEntry(21, "Silithus", 3600, "Anna", 30000, 57, 58) }, { level = 59, session = false })
  game.reachLevel(60)
  expectEqual("the highest level, title", game.title(), "Best XP per Hour, Levels 58-60")
  expectEqual("the highest level, best session", game.top(),
    "30,000 | Silithus | 12/21/26 01:00:00 Level 57-58 Anna |  |  | light")

  game = open(savedEntries())
  game.close()
  game.type("xp") -- which would draw, too
  local texts = game.texts
  game.reachLevel(24)
  expectEqual("texts written for a new level while closed", game.texts, texts)
  game.type("xp")
  game.press("History")
  expectEqual("the title at the next opening", game.title(), "Best XP per Hour, Levels 22-24")

  texts = game.texts
  game.changeColorblindMode()
  expectEqual("texts written for colorblind mode", game.texts, texts)
end

do -- while the player drags it
  local game = open(savedEntries())
  local history = game.BaggregateXPHistory
  local anchors = 0 -- set by the addon. The client moves the window without them.
  for _, method in ipairs({ "ClearAllPoints", "SetPoint" }) do
    local original = history[method]
    history[method] = function(...)
      anchors = anchors + 1
      return original(...)
    end
  end

  game.startDrag(history, 500, 60)
  game.reachLevel(24)
  expectEqual("a new level during a drag, anchors", anchors, 0)
  expectEqual("a new level during a drag, title", game.title(), "Best XP per Hour, Levels 22-24")
  expectEqual("a new level during a drag, rows", game.rows(),
    (table.concat(LINES, "\n", 1, 5):gsub("gray 50%%", "no bar"))) -- Westfall falls out
  game.carryOn(history, 700, 100)
  game.drop(history)
  assert(anchors > 0, "the end of the drag does not hold the corner")
  expectEqual("dropped after a new level", game.place(), "700 to 1004, 100 to 472")
  anchors = 0
  game.setScale(1)
  assert(anchors > 0, "nothing holds the corner after the drag")
  game.close()
  game.press("History")
  expectEqual("dropped after a new level and opened again", game.place(), "700 to 1004, 100 to 472")

  anchors = 0
  game.startDrag(history, 300, 50)
  game.reachLevel(25)
  expectEqual("closed in the middle of a drag, anchors before", anchors, 0)
  game.escape()
  expectEqual("closed in the middle of a drag, open", game.isOpen(), false)
  expectEqual("closed in the middle of a drag, moving", history.isMoving, false)
  game.press("History")
  expectEqual("closed in the middle of a drag and opened again", game.place(), "300 to 604, 50 to 422")
end

-- The place on the screen

local GOLD_TRACKER, XP_TRACKER = "16 to 268, 257 to 511", "276 to 528, 257 to 590"
local THIRD, FOURTH = "536 to 840, 257 to 629", "848 to 1152, 257 to 629"

do
  local game = open(savedEntries())
  local history, tracker = game.BaggregateXPHistory, game.BaggregateXP
  expectEqual("the XP tracker alone", game.place(tracker), "16 to 268, 217.5 to 550.5")
  expectEqual("beside it", game.place(), "276 to 580, 217.5 to 589.5")
  expectEqual("raised", game.raised, history)
  expectEqual("moved before a drag", game.hasMovedWindow(), false)
  game.close()
  game.drag(tracker, 1000, 100)
  game.press("History")
  expectEqual("left of a tracker on the right", game.place(), "688 to 992, 100 to 472")
  game.drag(tracker, 100, 300)
  expectEqual("the history does not follow the tracker", game.place(), "688 to 992, 100 to 472")
end

do -- all four, in both orders
  local game = newGame(savedEntries(), { hasGold = true })
  expectEqual("four windows, gold tracker", game.place(game.BaggregateTracker), GOLD_TRACKER)
  expectEqual("four windows, XP tracker", game.place(game.BaggregateXP), XP_TRACKER)
  game.pressGold()
  game.press("History")
  expectEqual("four windows, gold history first", game.place(game.BaggregateHistory), THIRD)
  expectEqual("four windows, XP history last", game.place(), FOURTH)
  game.pressGold()
  game.press("History")
  game.press("History")
  expectEqual("beyond both trackers", game.place(), THIRD)
  game.pressGold()
  expectEqual("the gold history beyond the XP history", game.place(game.BaggregateHistory), FOURTH)
  expectEqual("the XP history does not move", game.place(), THIRD)
end

do -- all four and the price row: no room, so the last one lies over the other history and ends 8 before the row
  local game = newGame(savedEntries(), { hasGold = true })
  game.openRowAt(885, SCREEN_HEIGHT - 440)
  expectEqual("no room, price row", game.place(game.BaggregatePriceRow), "885 to 1315, 382 to 440")
  game.pressGold()
  game.press("History")
  expectEqual("no room, gold history", game.place(game.BaggregateHistory), THIRD)
  expectEqual("no room, XP history", game.place(), "573 to 877, 257 to 629")
  expectEqual("no room, on top", game.raised, game.BaggregateXPHistory)
  game.pressGold()
  game.press("History")
  game.press("History")
  game.pressGold()
  expectEqual("no room the other way round, XP history", game.place(), THIRD)
  expectEqual("no room the other way round, gold history", game.place(game.BaggregateHistory), "573 to 877, 257 to 629")
  expectEqual("no room the other way round, on top", game.raised, game.BaggregateHistory)
end

do -- "Dragged", also after a reload
  local game = open(savedEntries())
  game.drag(game.BaggregateXPHistory, 700, 100)
  expectEqual("moved after a drag", game.hasMovedWindow(), true)
  game.close()
  game.press("History")
  expectEqual("dragged and opened again", game.place(), "700 to 1004, 100 to 472")
  game = open(savedEntries(), { places = { BaggregateXPHistory = { 700, SCREEN_HEIGHT - 100 } } })
  expectEqual("dragged and opened after a reload", game.place(), "700 to 1004, 100 to 472")
  game.setScale(2)
  expectEqual("the corner stays at 200%", game.place():match("^700 to %d+, 100 to 638$"), game.place())
  game.resetPlaces()
  expectEqual("moved after Reset Position", game.hasMovedWindow(), false)
end

-- Reset Position. Each case names what the player has typed before, which closes a tracker or opens the price row, and
-- where the open windows then stand: gold tracker, XP tracker, gold history, XP history.
for name, case in pairs({
  ["all open"] = { {}, { GOLD_TRACKER, XP_TRACKER, THIRD, FOURTH } },
  -- The row is from 467.5 to 897.5, so only the XP tracker fits beside it. The gold history ends 8 before the row, and
  -- the XP history opens to the left of its tracker, as far as the edge of the screen.
  ["the price row too"] = { { "" }, {
    GOLD_TRACKER, "905.5 to 1157.5, 257 to 590", "155.5 to 459.5, 257 to 629", "0 to 304, 257 to 629",
  } },
  ["gold closed"] = { { "tracker" }, {
    nil, "16 to 268, 217.5 to 550.5", "276 to 580, 217.5 to 589.5", "588 to 892, 217.5 to 589.5",
  } },
  ["XP closed"] = { { "xp" }, { GOLD_TRACKER, nil, "276 to 580, 257 to 629", "588 to 892, 257 to 629" } },
  ["both closed"] = { { "tracker", "xp" }, { nil, nil, "16 to 320, 198 to 570", "328 to 632, 198 to 570" } },
}) do
  local game = openBoth()
  local frames = { "BaggregateTracker", "BaggregateXP", "BaggregateHistory", "BaggregateXPHistory" }
  for index, frame in ipairs(frames) do game.drag(game[frame], 1000 - 150 * index, 20 + 40 * index) end
  for _, command in ipairs(case[1]) do game.type(command) end
  game.resetPlaces()
  for index, frame in ipairs(frames) do
    local at = (", %s, %s"):format(name, frame)
    expectEqual("Reset Position" .. at, game[frame]:IsShown() and game.place(game[frame]) or nil, case[2][index])
    expectEqual("Reset Position, counted as dragged" .. at, game[frame]:IsUserPlaced(), false)
  end
end

-- "Each history beside its tracker"
for _, isXP in ipairs({ true, false }) do
  local game = openBoth()
  local tracker = game[isXP and "BaggregateXP" or "BaggregateTracker"]
  local history = game[isXP and "BaggregateXPHistory" or "BaggregateHistory"]
  if isXP then game.pressGold() else game.press("History") end
  game.type(isXP and "tracker" or "xp")
  game.drag(tracker, 900, 20)
  game.drag(history, 300, 300)
  game.resetPlaces()
  local top = isXP and "217.5" or "257"
  expectEqual("one tracker and its history, tracker", game.place(tracker):match("^16 to 268, " .. top) ~= nil, true)
  expectEqual("one tracker and its history, history", game.place(history):match("^276 to 580, " .. top) ~= nil, true)
end

-- With a wide bag in the way the place depends on the tracker that a history opens beside: there is no room at its
-- side, and it still opens there.
do
  local function newWithBag()
    local game = newGame(savedEntries())
    game.type("xp")
    game.openBag(100, 800, 400, 658)
    game.type("xp")
    game.press("History")
    return game
  end
  local fresh, game = newWithBag(), newWithBag()
  game.drag(game.BaggregateXP, 16, 20)
  game.drag(game.BaggregateXPHistory, 300, 20)
  game.resetPlaces()
  for name, place in pairs({
    BaggregateXP = "808 to 1060, 217.5 to 550.5", BaggregateXPHistory = "1061 to 1365, 217.5 to 589.5",
  }) do
    expectEqual("never dragged beside a wide bag, " .. name, fresh.place(fresh[name]), place)
    expectEqual("reset beside a wide bag, " .. name, game.place(game[name]), place)
  end
end

do -- the XP history, dragged and closed
  local game = open(savedEntries())
  game.drag(game.BaggregateXPHistory, 700, 100)
  game.close()
  game.resetPlaces()
  expectEqual("closed after the reset", game.isOpen(), false)
  expectEqual("closed, moved after the reset", game.hasMovedWindow(), false)
  game.press("History")
  expectEqual("opened after the reset", game.place(), "276 to 580, 217.5 to 589.5")
end

print("xp_history_test: ok")

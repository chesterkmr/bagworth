-- Run from the repo root: luajit tests/history_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions and a few saved sessions,
-- presses the buttons, moves the windows, scrolls, points at rows, clicks and drags them, answers the question, changes
-- the settings, and looks at what the history window shows and where it stands. The stand-ins stop the test at any
-- global name they do not have. What the window with the loot shows after a click is in tests/loot_test.lua.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local SCREEN_WIDTH, SCREEN_HEIGHT = 1365, 768 -- as in the build sheet
local SIZE = "304 372" -- of the window, from the build sheet
local LETTER_WIDTH = 0.5 -- of the height of the font

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

local NOTHING_SAVED = "No sessions yet. Press Reset to end and save one."
local LEFT_OUT = "Sessions under a minute or with nothing counted aren't saved."
-- In the tooltip of a row, the last line of each, and the notes
local CLICK, HIDE = "<Click to show loot> (green)", "<Click to hide loot> (green)"
local ON_LEFT = "ANCHOR_LEFT " -- in front of them if the tooltip hangs there, see game.tooltip
local WHY_INCOMPLETE = "Incomplete: some loot was not counted. (white)"
local SECOND_MISSED = "Auction prices were off for some loot. (white)"
-- What it says of a second value, from texts.md of plain-texts, the credit from the build sheet of name-auction-prices,
-- with the gap below it
local CREDIT = "Auction is the market value before the auction house cut. Loot without an auction price counts at its "
  .. "vendor price. (gold)\n"
  .. "Pricing data from TradeSkillMaster (white)\ntradeskillmaster.com (white)\n\n"

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- What the addon gets as math. In LuaJIT math.max drops a value that is no number, such as 0 / 0, so a bar with such a
-- share would look right in this test. In plain Lua 5.1 it stays no number, and in the game very likely too. So here it
-- stops the test.
local strictMath = {}
for name, value in pairs(math) do strictMath[name] = value end
function strictMath.max(...)
  for index = 1, select("#", ...) do
    local value = select(index, ...)
    assert(value == value, "math.max gets a value that is no number")
  end
  return math.max(...)
end

-- day: of December 2026
local function newEntry(day, zone, seconds, character, copper, isIncomplete)
  return {
    startedAt = 1797854400 + (day - 21) * 24 * 3600, zone = zone, character = character, seconds = seconds,
    copper = copper, isIncomplete = isIncomplete or false,
  }
end

-- What newGame gets as entries unless a test needs others, and how each of them looks in the list.
local function savedEntries()
  return {
    newEntry(23, "Felwood", 3600, "Thornwick", 500000),
    newEntry(22, "Eastern Plaguelands", 1800, "Thornwick", 1000000),
    newEntry(22, "Westfall", 7384.9, "Mossbeard", 12750),
    newEntry(21, nil, 3600, "Thornwick", 1234567),
    newEntry(20, "Blackrock Depths", 3600, "Grimhollow", 1000000, true),
    newEntry(19, "Winterspring", 3600, "Thornwick", 45),
    newEntry(5, "Tanaris", 360000, "Grimhollow", 1000000),
  }
end
local LINES = {
  "Felwood | 50g |  | 12/23/26 01:00:00 Thornwick | gray 25%",
  "Eastern Plaguelands | 200g |  | 12/22/26 00:30:00 Thornwick | gold 100%",
  "Westfall | 62s | 15c | 12/22/26 02:03:04 Mossbeard | gray 3%",
  "Unknown | 123g | 45s | 12/21/26 01:00:00 Thornwick | gray 62%",
  "Blackrock Depths | 100g |  | 12/20/26 01:00:00 Grimhollow Incomplete | gray 50%",
  "Winterspring |  | 45c | 12/19/26 01:00:00 Thornwick | gray 3%",
  "Tanaris | 1g |  | 12/05/26 100:00:00 Grimhollow | gray 3%",
}
local BEST = "200g | Eastern Plaguelands | 12/22/26 00:30:00 Thornwick"

-- Logs in with a paused session of half an hour that made 3 gold per hour, so that the tracker is open.
-- entries: the saved history. session: fields of the session that differ. texts: texts of the client that differ.
-- startScale: the game's Text Size, 1 if left out. ourSize: that of our windows, as it is saved.
-- trackerWindow: what is saved about the window of the tracker, nothing if left out.
-- tsm: "on" if TradeSkillMaster has prices, "off" if the player has also switched it off for the gold tracker of this
-- character. It is not installed if left out. game.tsm is what standIns.newTSMGlobals describes.
local function newGame(entries, session, texts, startScale, ourSize, trackerWindow, tsm)
  local game = { sounds = {}, scale = startScale or 1, isColorblind = false }
  local callbacks = {}

  -- Our own frames, with sizes, places and texts that can be measured

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(SCREEN_WIDTH, SCREEN_HEIGHT)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)
  -- Whether a window that has no size yet tells any edges is not known, so asking for one stops this test.
  local getRight = Own.GetRight
  function Own:GetRight()
    assert(self.width or self.template ~= "DefaultPanelFlatTemplate", "the edge of a window without a size")
    return getRight(self)
  end

  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  standIns.addLetters(Own, getLineHeight, LETTER_WIDTH)
  local getTextWidth = Own.GetUnboundedStringWidthForText
  function Own:GetUnboundedStringWidthForText(text) return getTextWidth(self, standIns.dropCoins(text)) end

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

  local list
  standIns.addRowMouse(game, created, Own, edgesOf, uiParent, function(index) return list.getRows()[index] end)

  -- Money looks like "3g 40s 15c", in colorblind mode like "3 gold 40 silver 15 copper".
  local function getMoneyString(copper, separatesThousands)
    local units = game.isColorblind and { " gold", " silver", " copper" } or game.hasCoins and standIns.COINS
      or { "g", "s", "c" }
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if gold > 0 then
      local digits = tostring(gold)
      if separatesThousands then digits = digits:gsub("^(%d+)(%d%d%d)$", "%1,%2") end
      table.insert(parts, digits .. units[1])
    end
    if silver > 0 then table.insert(parts, silver .. units[2]) end
    if rest > 0 or #parts == 0 then table.insert(parts, rest .. units[3]) end
    return table.concat(parts, " ")
  end

  -- An owner has one callback per event, so a second one ends the first.
  local function registerCallback(_, event, func, owner)
    callbacks[event] = callbacks[event] or {}
    callbacks[event][owner] = func
  end
  local triggerEvent = standIns.newTrigger(callbacks)

  -- The game's bag window. Edges from the lower left corner of the screen.
  local bag = { isVisible = false, scale = 1 }
  local function getBagEdge(edge)
    return function() return bag[edge] and bag[edge] / bag.scale end
  end

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = strictMath,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    GetTime = function() return 1000 end, GetServerTime = function() return 0 end,
    UnitName = function() return "Anna" end, GetRealZoneText = function() return "Westfall" end,
    issecretvalue = function() return false end,
    C_Timer = { NewTicker = doNothing, After = doNothing }, -- no time passes in this test
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) game.lastLine = text end,
    }),
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    GetMoneyString = getMoneyString, HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d",
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.scale end }),
    GetFontInfo = getFontInfo,
    EventRegistry = { RegisterCallback = registerCallback, TriggerEvent = triggerEvent },
    CVarCallbackRegistry = { RegisterCallback = registerCallback },
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    NORMAL_FONT_COLOR = gold,

    -- Only for the tracker and the price row
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", SELL_PRICE = "Sell Price",
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", {
      IsVisible = function() return bag.isVisible end, GetEffectiveScale = function() return bag.scale end,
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
  for name, text in pairs(standIns.texts.English) do globals[name] = text end
  local historyGlobals, box = standIns.newHistoryGlobals(createFrame, game)
  for name, value in pairs(historyGlobals) do globals[name] = value end
  for name, value in pairs(standIns.newOptionsGlobals(game, createFrame, uiParent)) do globals[name] = value end
  for name, value in pairs((standIns.newRowGlobals(game, createFrame, uiParent))) do globals[name] = value end
  for name, value in pairs(standIns.newButtonGlobals(game)) do globals[name] = value end
  for name, value in pairs((standIns.newSignGlobals())) do globals[name] = value end
  for name, value in pairs(standIns.newXPGlobals()) do globals[name] = value end
  for name, value in pairs(tooltipGlobals) do globals[name] = value end
  local tsmGlobals, tradeSkillMaster = standIns.newTSMGlobals()
  for name, value in pairs(tsmGlobals) do globals[name] = value end
  if tsm then tradeSkillMaster.run() end
  game.tsm = tradeSkillMaster
  game.box = box
  for name, text in pairs(texts or {}) do globals[name] = text end

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = {
    getVendorPrice = doNothing, startBagWatch = function(_, callback) callback({}) end, stopBagWatch = doNothing,
  }
  standIns.loadFiles(game, toc, environment, ns, "Bags.lua")

  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  globals.BaggregateDB = { history = entries, textSize = ourSize }
  globals.BaggregateCharacterDB = { trackerWindow = trackerWindow, session = {
    activeSeconds = 1800, coins = 15000, items = 0, waiting = {}, isIncomplete = false,
    startedAt = newEntry(24).startedAt, zone = "Duskwood",
  } }
  if tsm == "off" then globals.BaggregateCharacterDB.trackerTSM = false end
  for key, value in pairs(session or {}) do globals.BaggregateCharacterDB.session[key] = value end
  for _, event in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD" }) do
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then
        frame.scripts.OnEvent(frame, event, event == "ADDON_LOADED" and "Baggregate" or true, false)
      end
    end
  end

  function game.enter(name) -- a dungeon
    game.instance = { name, "party" }
    for index = 1, #created do
      local frame = created[index]
      if frame.events.ZONE_CHANGED_NEW_AREA then frame.scripts.OnEvent(frame, "ZONE_CHANGED_NEW_AREA") end
    end
  end

  local window, tracker = game.BaggregateHistory, game.BaggregateTracker

  local function find(what, accepts)
    for _, object in ipairs(created) do
      if accepts(object) then return object end
    end
    error("there is no " .. what)
  end
  local function textIn(parent, font)
    return find(font, function(object) return object.parent == parent and object.font == font end)
  end
  list = find("list", function(object) return object.template == "WowScrollBoxList" end)
  local bestZone = textIn(window.content, "BaggregateFontNormal")
  local bestFacts = find("best facts", function(object) return object.day and object.parent == window.content end)
  local sentence = textIn(window.content, "BaggregateFontHighlight")
  local leftOut = textIn(window.content, "BaggregateFontHighlightSmall")
  local lines = {}
  for _, object in ipairs(created) do
    if object.atlas == "UI-Character-Info-ScrollLine-Long" then table.insert(lines, object) end
  end

  -- The player

  -- In which order the game calls the last two handlers is not confirmed, so the button has to be right in both.
  function game.press(word, isClickFirst)
    local button = find("button " .. word, function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == word
    end)
    assert(button:IsVisible() and not button.isDisabled, word .. " cannot be pressed")
    button.scripts.OnMouseDown(button, "LeftButton")
    if isClickFirst then button.scripts.OnClick(button, "LeftButton", false) end
    button.scripts.OnMouseUp(button, "LeftButton")
    if not isClickFirst then button.scripts.OnClick(button, "LeftButton", false) end
  end
  function game.close()
    local button = find("X", function(object)
      return object.template == "UIPanelCloseButtonDefaultAnchors" and object.parent == window
    end)
    button.scripts.OnClick(button, "LeftButton", false)
  end
  function game.escape()
    if box.escape() then return end
    for _, name in ipairs(specialFrames) do
      if game[name]:IsShown() then game[name]:Hide() end
    end
  end
  function game.toggleTracker() slashCommands.BAGGREGATE("tracker") end
  function game.toggleXP() slashCommands.BAGGREGATE("xp") end
  -- What the options page does with the switch of the gold tracker
  function game.switchTracker(isOn) ns.switchTracker(isOn) end
  function game.resetPlaces() ns.resetPlaces() end -- what it does for Reset Position
  -- When the interface comes back, the game closes the same windows as Escape: Blizzard_Game/Shared/Game.lua:91
  function game.showInterface(shown)
    uiParent:SetShown(shown)
    if shown then game.escape() end
  end

  -- left, top: from the upper left corner of the screen. When the mouse is released, the game picks the anchor. Here it
  -- is the lower right corner.
  function game.startDrag(dragged, left, top)
    local width, height = dragged:GetWidth(), dragged:GetHeight()
    dragged.scripts.OnDragStart(dragged, "LeftButton")
    dragged.points = { BOTTOMRIGHT = {
      relativeTo = uiParent, relativePoint = "BOTTOMRIGHT", x = left + width - uiParent.width,
      y = uiParent.height - top - height,
    } }
  end
  function game.drag(dragged, left, top)
    game.startDrag(dragged, left, top)
    dragged.scripts.OnDragStop(dragged)
  end

  -- The edges count from the upper left corner of the screen. Without them the bag has no place yet.
  function game.openBag(left, right, top, bottom, scale, isBelowHiddenFrame)
    bag = { isVisible = not isBelowHiddenFrame, scale = scale or 1, left = left, right = right }
    if left then bag.top, bag.bottom = uiParent.height - top, uiParent.height - bottom end
  end
  function game.toggleRow() slashCommands.BAGGREGATE("") end
  function game.openRowAt(left, bottom) -- where the player has put it without a bag window
    globals.BaggregateDB.panelPlace = { left = left, bottom = bottom }
    game.toggleRow()
  end
  function game.setRowSize(size) ns.setRowSize(size) end
  function game.openPlain(...) return standIns.openPlain(ns, ...) end
  function game.setScreen(width, height) uiParent:SetSize(width, height) end

  -- setting: "scale" or "isColorblind"
  function game.set(setting, value)
    game[setting] = value
    triggerEvent(nil, setting == "scale" and "TextSizeManager.OnTextScaleUpdated" or "colorblindMode")
  end
  -- What the options page does with the Text Size of our windows. nil for the game's.
  function game.choose(textSize)
    globals.BaggregateDB.textSize = textSize
    ns.applyTextSize()
  end
  game.scroll = list.scroll

  game.takeTooltip = tooltip.take

  -- What the window shows

  local function factsIn(facts)
    expectEqual("the sign stands without its word", facts.sign:IsVisible(), facts.word:IsVisible())
    return table.concat({
      facts.day.text, facts.length.text, facts.character.text, facts.word:IsVisible() and facts.word.text or nil,
    }, " ")
  end

  function game.title() return window.title.text end
  -- Number, zone, facts, and whether the light is missing
  function game.best()
    local best = { window.number.text, bestZone.text, bestFacts:IsVisible() and factsIn(bestFacts) or "no facts" }
    if not window.light:IsVisible() then table.insert(best, "no light") end
    return table.concat(best, " | ")
  end

  -- Each visible row from the top down: zone, both amounts, facts, color and length of the bar
  function game.rows()
    local rows = {}
    for index, row in ipairs(list.getRows()) do
      assert(row:IsVisible(), "a row is hidden")
      assert(row.takesMouse and row.takesClicks, "this row does not notice the mouse")
      assert(row.dragButton == "LeftButton", "the window cannot be dragged by this row")
      local color = ({ ["1 0.8 0"] = "gold", ["0.7 0.7 0.7"] = "gray" })[row.bar.barColor]
      rows[index] = ("%s | %s | %s | %s | %s %.0f%%"):format(row.zone.text, row.largerCoin.text, row.smallerCoin.text,
        factsIn(row.facts), assert(color, "color of the bar"), row.bar.value * 100)
    end
    return table.concat(rows, "\n")
  end

  -- The zones alone
  function game.zones()
    local zones = {}
    for index, row in ipairs(list.getRows()) do zones[index] = row.zone.text end
    return table.concat(zones, ", ")
  end

  -- How far the list stands from its top, in rows. Only for entries whose zones are numbered.
  function game.distance()
    local first = list.getRows()[1]
    return first.zone.text:match("%d+$") - 1 + (first:GetTop() - list:GetTop()) / first.height
  end

  standIns.addNames(game, window, list, bestZone, created) -- the names with their signs

  -- The rows with a strip: their zones, and how bright the X is or, without one, "open"
  function game.lit()
    local lit = {}
    for _, row in ipairs(list.getRows()) do
      if row.strip:IsVisible() then
        expectEqual("brightness of the strip", row.strip.alpha, 0.2)
        table.insert(lit, row.zone.text .. " " .. (row.delete:IsVisible() and row.delete.alpha or "open"))
      else
        assert(not row.delete:IsVisible(), "an X without a strip")
      end
    end
    return table.concat(lit, ", ")
  end

  -- The number on top of the window with the loot, "" while that is closed
  function game.loot()
    return game.BaggregateLoot:IsVisible() and game.BaggregateLoot.number.text or ""
  end
  function game.clickLootX() game.BaggregateLoot.closeButton.scripts.OnClick(game.BaggregateLoot.closeButton) end
  function game.clickLoot() ns.toggleLoot(tracker) end -- as the button in front of Total
  function game.openXPHistory(xpEntries)
    globals.BaggregateDB.xpHistory = xpEntries
    ns.toggleXPHistory(game.BaggregateXP)
  end
  function game.takeSounds()
    local sounds = table.concat(game.sounds, " ")
    for index = #game.sounds, 1, -1 do game.sounds[index] = nil end
    return sounds
  end
  game.updateTooltip = tooltip.update

  -- Most of the history hang on the right of their part, so only another place is named.
  function game.tooltip() return (tooltip.read():gsub("^ANCHOR_RIGHT ", "")) end

  function game.sentence() return sentence:IsVisible() and sentence.text or "" end
  function game.leftOut() return leftOut:IsVisible() and leftOut.text or "" end
  -- How far what is left out stands above the lower edge of the list, its height, and how far below what is above it:
  -- the last row or, without one, the sentence
  function game.leftOutPlace()
    local rows = list.getRows()
    local above = rows[#rows] or sentence
    return ("%g %g %g"):format(leftOut:GetBottom() - list:GetBottom(), leftOut:GetHeight(),
      above:GetBottom() - leftOut:GetTop())
  end
  -- The note line of the tracker
  function game.note() return tracker.note.text end

  -- The zones of the rows that light up
  function game.flashes()
    local zones = {}
    for _, object in ipairs(created) do
      if object.isRunning and object.parent.covers and object.parent.covers.facts then
        assert(object.parent.covers:IsVisible(), "a hidden row lights up")
        table.insert(zones, object.parent.covers.zone.text)
      end
    end
    return table.concat(zones, ", ")
  end

  -- How the History button looks: "Up" or "Down"
  function game.button()
    local button = find("History", function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == "History"
    end)
    assert(button:IsVisible() and button.parent == tracker.body, "the button is not in the tracker")
    return button.Middle.file:match("^Interface\\Buttons\\UI%-Panel%-Button%-(%a+)$")
  end

  function game.isOpen() return window:IsVisible() end
  function game.size() return window.width .. " " .. window.height end
  function game.countObjects() return #created end

  -- The edges, counted from the upper left corner of the screen. frame: the history if left out.
  function game.place(frame)
    local left, right, top, bottom = edgesOf(frame or window)
    return ("%g to %g, %g to %g"):format(left, right, uiParent.height - top, uiParent.height - bottom)
  end

  -- Of a part: distance from the left end of the content and from the top of the window, width, height
  local function measure(object, from, distance)
    local left, right, top, bottom = edgesOf(object)
    return ("%g %g %g %g"):format(left - from:GetLeft() - distance, from:GetTop() - top, right - left, top - bottom)
  end

  -- Light, number, zone, facts, upper line, list, scroll bar, lower line
  function game.layout()
    local parts = {}
    for _, object in ipairs({
      window.light, window.number, bestZone, bestFacts, lines[1], list, list.scrollBar, lines[2],
    }) do
      table.insert(parts, measure(object, window, 18))
    end
    return table.concat(parts, ", ")
  end

  -- Of the first row: strip, bar, day, right ends of both amounts, X
  function game.rowLayout()
    local row = list.getRows()[1]
    local left = row:GetLeft()
    return table.concat({
      measure(row.flash.parent, row, 0), measure(row.bar, row, 0), measure(row.facts, row, 0),
      ("%g %g"):format(row.largerCoin:GetRight() - left, row.smallerCoin:GetRight() - left),
      measure(row.delete, row, 0),
    }, ", ")
  end

  -- Where the player sees the sums: how far the middle of the number is from that of the window, and in the first row
  -- how far the smaller coins end before the bar does, and how much is free between the larger ones and them
  function game.sums()
    local row = list.getRows()[1]
    local left, right = standIns.seeSum(window.number, edgesOf, getLineHeight)
    local _, largerRight = standIns.seeSum(row.largerCoin, edgesOf, getLineHeight)
    local smallerLeft, smallerRight = standIns.seeSum(row.smallerCoin, edgesOf, getLineHeight)
    return ("%.3f %.3f %.3f"):format((left + right) / 2 - (window:GetLeft() + 18 + window:GetRight() - 12) / 2,
      row.bar:GetRight() - smallerRight, smallerLeft - largerRight)
  end

  -- How high the zone and both amounts in the first row are
  function game.textHeights()
    local row = list.getRows()[1]
    local zone, larger, smaller = getLineHeight(row.zone), getLineHeight(row.largerCoin), getLineHeight(row.smallerCoin)
    return ("%g %g %g"):format(zone, larger, smaller)
  end

  -- Of the X in the first row: both textures, and the place and size of the second while it is pressed
  function game.deleteArt()
    local button = list.getRows()[1].delete
    return table.concat({ button.art, button.pushed.file, measure(button.pushed, button, 0) }, ", ")
  end

  -- No text is cut off, runs into another one or leaves its place.
  -- size: the Text Size that counts, the game's if left out.
  function game.expectFit(name, size)
    local function expectOrder(what, ...)
      local places = { ... }
      for index = 2, #places do
        assert(places[index - 1] <= places[index] + 1e-6, ("%s, %s: %s"):format(name, what, table.concat(places, " ")))
      end
    end
    local function expectFacts(what, facts, left, right)
      local gap = 8 * (size or game.scale)
      expectOrder(what, left, facts.day:GetLeft(), facts.day:GetRight(), facts.length:GetLeft() - gap)
      expectOrder(what, facts.length:GetRight(), facts.character:GetLeft() - gap)
      local lastRight = facts.character:GetRight()
      if facts.word:IsShown() then
        expectOrder(what, lastRight, facts.sign:GetLeft() - gap)
        expectOrder(what, facts.sign:GetRight(), facts.word:GetLeft() - 3)
        expectEqual(name .. ", height of the word in " .. what, facts.word:GetTop(), facts.character:GetTop())
        lastRight = facts.word:GetRight()
      end
      expectOrder(what, lastRight, right)
    end

    local innerLeft, innerRight = window:GetLeft() + 18, window:GetRight() - 12
    expectOrder("number", innerLeft, window.number:GetLeft(), window.number:GetRight(), innerRight)
    local zoneOnTop = standIns.readZone(bestZone, created)
    expectOrder("best zone", innerLeft, zoneOnTop.left, zoneOnTop.right, innerRight)
    if bestFacts:IsVisible() then expectFacts("best facts", bestFacts, innerLeft, innerRight) end
    for what, text in pairs({ sentence = sentence, ["what is left out"] = leftOut }) do
      if text:IsVisible() then
        expectEqual(("%s, middle of %s"):format(name, what), text:GetLeft() + text:GetRight(), innerLeft + innerRight)
      end
    end
    if leftOut:IsVisible() then
      expectOrder("what is left out", innerLeft, leftOut:GetLeft(), leftOut:GetRight(), innerRight)
      assert(tonumber(game.leftOutPlace():match("%S+$")) >= 0, "what is left out covers what is above it")
    end
    for index, row in ipairs(list.getRows()) do
      local left, right = row:GetLeft() + 6, row:GetRight() - 6
      local zone = standIns.readZone(row.zone, created)
      expectOrder("amounts of row " .. index, left, zone.left)
      expectOrder("amounts of row " .. index, zone.right + 16, row.largerCoin:GetLeft())
      expectOrder("amounts of row " .. index, row.largerCoin:GetRight() + 8, row.smallerCoin:GetLeft())
      expectOrder("amounts of row " .. index, row.smallerCoin:GetRight(), right)
      expectFacts("facts of row " .. index, row.facts, left, right - 24)
    end
  end

  return game
end

local function open(...)
  local game = newGame(...)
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

-- What the window shows, and its sizes from the build sheet

do
  local game = open(savedEntries())
  expectEqual("title", game.title(), "Best Gold per Hour")
  expectEqual("best session", game.best(), BEST)
  expectRows("rows", game, 1)
  expectEqual("sentence", game.sentence(), "")
  expectEqual("size", game.size(), SIZE)
  -- Light, number, zone, facts, line, list, scroll bar, line. The scroll bar gets its width from its template.
  expectEqual("layout", game.layout(),
    "0 25 274 62, 113 29 48 24, 80 56 114 12, 64 72 146 10, 0 92 274 8, -6 100 268 250, 266 100 0 250, 0 350 274 8")
  -- Strip, bar, facts, right ends of the amounts, X
  expectEqual("layout of a row", game.rowLayout(), "0 0 268 50, 6 37 256 8, 6 21 146 10, 233 262, 250 20.5 12 12")
  local art = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
  expectEqual("art of the X", game.deleteArt(), art .. ", " .. art .. ", 1 1 12 12")
  game.expectFit("normal Text Size")

  game.set("scale", 2)
  expectEqual("height at 200%", game.BaggregateHistory.height, 538)
  -- The facts of Blackrock Depths are the widest part: day, length, character, sign and word, room for the X.
  local width = 80 + 16 + 90 + 16 + 100 + 16 + 12 + 3 + 100 + 24
  expectEqual("size of a row at 200%", game.rowLayout():match("^%S+ %S+ (%S+ %S+),"), 12 + width .. " 74")
  expectEqual("the X at 200%", game.rowLayout():match("[^,]+$"), " " .. width - 6 .. " 39.5 12 12")
  expectRows("rows at 200%", game, 1)
  game.expectFit("200%")
  game.set("scale", 1.1)
  expectEqual("a row has no fractions", game.rowLayout():match("^%S+ %S+ %S+ (%S+),"), "53")
  game.set("scale", 1)
  expectEqual("size back at 100%", game.size(), SIZE)

  game.press("History")
  game.set("scale", 2)
  game.set("isColorblind", true)
  game.press("History")
  expectEqual("height after a change while closed", game.BaggregateHistory.height, 538)
  expectEqual("best session after a change while closed", game.best(), (BEST:gsub("200g", "200 gold")))
  game.expectFit("200% and colorblind mode")
end

do
  local game = open({ newEntry(21, "Duskwood", 1800, "Anna", 61728394.5), newEntry(20, "Westfall", 1800, "Anna", 300) })
  expectEqual("a coin instead of its name", game.rows():match("[^\n]+$"),
    "Westfall | 6s |  | 12/20/26 00:30:00 Anna | gray 3%")
  game.set("isColorblind", true)
  expectEqual("colorblind mode switched on while open", game.rows():match("[^\n]+$"),
    "Westfall | 6 silver |  | 12/20/26 00:30:00 Anna | gray 3%")
  game.set("scale", 2)
  expectEqual("large amounts, best session", game.best(),
    "12,345 gold 67 silver | Duskwood | 12/21/26 00:30:00 Anna")
  expectEqual("large amounts, rows", game.rows(),
    "Duskwood | 12,345 gold | 67 silver | 12/21/26 00:30:00 Anna | gold 100%\n"
    .. "Westfall | 6 silver |  | 12/20/26 00:30:00 Anna | gray 3%")
  expectEqual("the number is the widest part", game.BaggregateHistory.width, 48 + 21 * 24)
  game.expectFit("large amounts")
end

-- With coins, which the client draws wider and further right than it tells: the number still stands in the middle, the
-- last coins end with the bar, and 8 are free between both columns, which both have two digits here.
do
  local game = newGame({
    newEntry(21, "Duskwood", 3600, "Anna", 888800), newEntry(20, "Westfall", 3600, "Anna", 8888),
  })
  game.hasCoins = true
  game.press("History")
  for _, scale in ipairs({ 1.1, 2, 1 }) do
    game.set("scale", scale)
    -- The client's widths are rounded up, so there can be a little more between the columns.
    local middle, last, between = game.sums():match("(%S+) (%S+) (%S+)")
    expectEqual("middle of the number at " .. scale, tonumber(middle), 0)
    expectEqual("end of the last coins at " .. scale, tonumber(last), 0)
    assert(tonumber(between) >= 8 and tonumber(between) < 9, "between the columns at " .. scale .. ": " .. between)
  end
  game.set("isColorblind", true)
  expectEqual("the sums in colorblind mode", game.sums(), "0.000 0.000 8.000")
end

-- Every entry counts for the width, also one that is out of sight. 48: the edges of the window and what follows a row.
for name, case in pairs({
  zone = { 60 * 6 + 16 + 14 + 8 + 21, newEntry(1, ("x"):rep(60), 3600, "Anna", 10000) },
  character = { 40 + 8 + 40 + 8 + 60 * 5 + 24, newEntry(1, "Duskwood", 3600, ("x"):rep(60), 10000) },
  incomplete = {
    40 + 8 + 40 + 8 + 60 * 5 + 8 + 12 + 3 + 50 + 24, newEntry(1, "Duskwood", 3600, ("x"):rep(60), 10000, true),
  },
}) do
  local entries = repeated(6, 2, "Westfall", 3600, "Anna", 10000)
  table.insert(entries, case[2])
  local game = open(entries)
  expectEqual("width with a long " .. name, game.BaggregateHistory.width, 48 + case[1])
  game.scroll(2)
  game.expectFit("long " .. name)
end

-- In Chinese the small font is 15 high instead of 10. It stands in the best session and in five rows.
do
  FONT_HEIGHTS.GameFontHighlightSmall = 15
  local game = open(savedEntries())
  expectEqual("height with a higher small font", game.BaggregateHistory.height, 372 + 6 * 5)
  FONT_HEIGHTS.GameFontHighlightSmall = 10
end

do
  local game = open({
    newEntry(21, "A", 3600, "Anna", 9999), newEntry(21, "B", 3600, "Anna", 10000),
    newEntry(21, "C", 3600, "Anna", 10099),
  })
  expectEqual("just below and above one gold", game.rows(),
    "A | 99s | 99c | 12/21/26 01:00:00 Anna | gray 100%\nB | 1g |  | 12/21/26 01:00:00 Anna | gold 100%\n"
    .. "C | 1g |  | 12/21/26 01:00:00 Anna | gold 100%")
end

-- The best session

do
  local entries = savedEntries()
  table.insert(entries, newEntry(4, "Azshara", 130, "Mossbeard", 412500)) -- 1142 gold 30 silver, and the oldest
  local game = open(entries)
  expectEqual("short and lucky", game.best(), "1,142g 30s | Azshara | 12/04/26 00:02:10 Mossbeard")
  expectEqual("bar of the second best", game.rows():match("Eastern[^\n]+"),
    "Eastern Plaguelands | 200g |  | 12/22/26 00:30:00 Thornwick | gray 18%")
end

do
  local game = open({
    newEntry(22, "Westfall", 3600, "Anna", 100000), newEntry(21, "Duskwood", 1800, "Anna", 100000, true),
  })
  expectEqual("incomplete, best session", game.best(), "20g | Duskwood | 12/21/26 00:30:00 Anna Incomplete")
  expectEqual("incomplete, and one half as good", game.rows(),
    "Westfall | 10g |  | 12/22/26 01:00:00 Anna | gray 50%\n"
    .. "Duskwood | 20g |  | 12/21/26 00:30:00 Anna Incomplete | gold 100%")
end

do
  local game = open({
    newEntry(23, "Felwood", 3600, "Anna", 5), newEntry(22, "Westfall", 3600, "Anna", 100000),
    newEntry(21, "Duskwood", 1800, "Anna", 50000),
  })
  expectEqual("equal sessions, best session", game.best(), "10g | Westfall | 12/22/26 01:00:00 Anna")
  expectEqual("equal sessions", game.rows(),
    "Felwood |  | 5c | 12/23/26 01:00:00 Anna | gray 3%\nWestfall | 10g |  | 12/22/26 01:00:00 Anna | gold 100%\n"
    .. "Duskwood | 10g |  | 12/21/26 00:30:00 Anna | gold 100%")
end

do
  local game = open({})
  expectEqual("nothing saved, title", game.title(), "Best Gold per Hour")
  expectEqual("nothing saved, best session", game.best(), "-- |  | no facts | no light")
  expectEqual("nothing saved, rows", game.rows(), "")
  expectEqual("nothing saved, sentence", game.sentence(), NOTHING_SAVED)
  expectEqual("nothing saved, size", game.size(), SIZE)
  game.press("Reset")
  expectEqual("the first session, best session", game.best(), "3g | Duskwood | 12/24/26 00:30:00 Anna")
  expectEqual("the first session", game.rows(), "Duskwood | 3g |  | 12/24/26 00:30:00 Anna | gold 100%")
  expectEqual("the first session, sentence", game.sentence(), "")
  expectEqual("the first session lights up", game.flashes(), "Duskwood")
end

-- What the history leaves out. The numbers of the place: 12 above the lower edge, height, distance to what is above.

do
  local game = open({})
  expectEqual("no session saved, sentence", game.sentence(), NOTHING_SAVED)
  expectEqual("no session saved, what is left out", game.leftOut(), LEFT_OUT)
  expectEqual("no session saved, place", game.leftOutPlace(), "12 20 81")
  game.expectFit("no session saved")
  game.set("scale", 2) -- no wider than a row of 256, so it has three lines
  expectEqual("no session saved, place at 200%", game.leftOutPlace(), "12 60 65")
  game.expectFit("no session saved, 200%")
end

for count = 1, 6 do
  local game = open(repeated(count, 21, "Westfall", 3600, "Anna", 10000))
  local expected = count < 5 and LEFT_OUT or ""
  expectEqual("what is left out with " .. count, game.leftOut(), expected)
  expectEqual("size with " .. count, game.size(), SIZE)
  game.set("scale", 2)
  expectEqual("what is left out with " .. count .. " at 200%", game.leftOut(), expected)
  expectEqual("size with " .. count .. " at 200%", game.size(), 48 + 256 .. " 538")
end

-- At 200% the rows of the first four are 256 wide, those of the others wide enough for two lines.
for placeAt200, entries in pairs({
  ["12 60 2"] = repeated(4, 21, "Westfall", 3600, "Anna", 10000),
  ["12 40 22"] = { unpack(savedEntries(), 1, 4) },
}) do
  local game = open(entries)
  expectEqual("four sessions, place", game.leftOutPlace(), "12 20 18")
  game.expectFit("four sessions")
  game.set("scale", 2)
  expectEqual("four sessions, place at 200%", game.leftOutPlace(), placeAt200)
  game.expectFit("four sessions, 200%")
end

-- With higher letters it may not fit, in Chinese for example. The numbers: height of the small font, saved sessions.
for name, case in pairs({
  ["three sessions in Chinese"] = { 15, 3, { [1] = LEFT_OUT, [2] = LEFT_OUT } },
  ["four sessions in Chinese"] = { 15, 4, { [1] = "", [2] = "" } },
  ["four sessions, letters a little higher"] = { 12, 4, { [1] = LEFT_OUT, [2] = "" } },
  ["no session, letters much higher"] = { 20, 0, { [1] = LEFT_OUT, [2] = "" } },
}) do
  FONT_HEIGHTS.GameFontHighlightSmall = case[1]
  local game = open(repeated(case[2], 21, "Westfall", 3600, "Anna", 10000))
  for _, scale in ipairs({ 1, 2, 1 }) do
    game.set("scale", scale)
    local at = ("%s, %g%%"):format(name, scale * 100)
    expectEqual("what is left out: " .. at, game.leftOut(), case[3][scale])
    game.expectFit(at)
  end
end
FONT_HEIGHTS.GameFontHighlightSmall = 10

do
  local entries = repeated(4, 21, "Westfall", 3600, "Anna", 10000)
  local game = open(entries)
  game.press("Reset")
  expectEqual("the fifth session, what is left out", game.leftOut(), "")
  expectEqual("the fifth session, zones", game.zones(), "Duskwood, Westfall, Westfall, Westfall, Westfall")
  expectEqual("the fifth session lights up", game.flashes(), "Duskwood")
  expectEqual("the fifth session, size", game.size(), SIZE)
  expectEqual("the fifth session, tracker", game.note(), "Saved to the history.")
  game.askToDelete(1)
  game.box.press("Delete")
  expectEqual("back to four, what is left out", game.leftOut(), LEFT_OUT)
  expectEqual("back to four, size", game.size(), SIZE)
  expectEqual("deleted right after Reset, tracker", game.note(), "Saved to the history.")
  game.press("History")
  game.press("History")
  expectEqual("deleted and opened again, tracker", game.note(), "Saved to the history.")
  game.press("Start")
  expectEqual("the next Start, tracker", game.note(), "Shown after one minute.")
  expectEqual("the next Start, what is left out", game.leftOut(), LEFT_OUT)
end

-- A long list

do
  local objects = {}
  for _, count in ipairs({ 10, 200 }) do
    local entries = repeated(count - 1, 21, "Westfall", 3600, "Anna", 10000)
    table.insert(entries, newEntry(1, "Tanaris", 3600, "Anna", 5000))
    local game = open(entries)
    for _ = 1, count do game.scroll(1) end
    expectEqual("the oldest of " .. count, game.rows():match("[^\n]+$"),
      "Tanaris | 50s |  | 12/01/26 01:00:00 Anna | gray 50%")
    table.insert(objects, game.countObjects())
  end
  expectEqual("frames, textures and texts for 200 entries", objects[2], objects[1])
end

do
  local game = open(savedEntries())
  local first = 1
  for _, step in ipairs({ 1, 1, -1, -1 }) do
    first = first + step
    game.scroll(step)
    expectRows("rows from entry " .. first, game, first)
    game.expectFit("rows from entry " .. first)
  end
  game.scroll(2)
  expectEqual("best session after scrolling", game.best(), BEST)
  game.press("History")
  game.press("History")
  expectRows("the list begins at the top when it opens", game, 1)
end

-- With smaller rows the old place of a long list lies beyond its last row. It begins at the top instead.
for _, isClosed in ipairs({ false, true }) do
  local at = isClosed and " while closed" or " while open"
  local entries = savedEntries()
  for _ = 1, 30 do table.insert(entries, newEntry(1, "Tanaris", 3600, "Anna", 5000)) end
  local game = open(entries)
  for _, scale in ipairs({ 1.5, 1 }) do
    game.scroll(#entries)
    if isClosed then game.press("History") end
    game.set("scale", scale)
    if isClosed then game.press("History") end
    expectRows("the list after a new Text Size" .. at, game, 1)
    game.expectFit("the list after a new Text Size" .. at)
  end
  game.scroll(2)
  game.set("isColorblind", true)
  expectEqual("the list after colorblind mode", game.rows():match("^%a+"), "Felwood")
end

-- A Text Size of our own takes the place of the game's. The sizes at 100% and 200% are those that the game's gives.

-- game, ours: both Text Sizes. The game's is there before the login, and so is ours, as it is saved.
local function openAt(game, ours)
  return open(savedEntries(), nil, nil, game, ours)
end
-- size: the one that counts.
local function measureAll(game, size)
  game.expectFit("a Text Size of our own", size)
  return table.concat({ game.size(), game.place(), game.layout(), game.rowLayout() }, ", ")
end
local AT_100, AT_200 = measureAll(openAt(1), 1), measureAll(openAt(2), 2)
local SIZE_AT_200 = 48 + 457 .. " 538" -- the width of a row at 200% is from above
assert(AT_100:find(SIZE, 1, true) == 1 and AT_200:find(SIZE_AT_200, 1, true) == 1, "sizes at 100% and 200%")

for name, case in pairs({
  ["the game at 200%, ours medium"] = { 2, "medium", AT_100, 1 },
  ["the game at 100%, ours gigantic"] = { 1, "gigantic", AT_200, 2 },
  ["a word that nobody knows"] = { 2, "tiny", AT_200, 2 },
  ["a number"] = { 2, 1, AT_200, 2 },
}) do
  expectEqual(name, measureAll(openAt(case[1], case[2]), case[4]), case[3])
end

-- The game's Text Size changes.
do
  local game = openAt(1, "medium")
  game.set("scale", 2)
  expectEqual("the game changes, ours is medium", measureAll(game, 1), AT_100)
  game.choose(nil)
  expectEqual("the game's Text Size again, size", game.size(), SIZE_AT_200)
  game.set("scale", 1)
  expectEqual("the game changes, without ours, size", game.size(), SIZE)
end

-- Ours changes, with the window open and closed.
for _, isClosed in ipairs({ false, true }) do
  local game = openAt(1)
  game.drag(game.BaggregateHistory, 500, 100)
  for _, case in ipairs({
    { "gigantic", SIZE_AT_200, 2 }, { "medium", SIZE, 1 }, { "gigantic", SIZE_AT_200, 2 }, { nil, SIZE, 1 },
  }) do
    if isClosed then game.close() end
    game.choose(case[1])
    if isClosed then game.press("History") end
    local name = tostring(case[1]) .. (isClosed and ", closed in between" or ", open")
    expectEqual("size, " .. name, game.size(), case[2])
    expectEqual("corner, " .. name, game.place():match("^%d+") .. " " .. game.place():match(", (%d+)"), "500 100")
    expectRows("rows, " .. name, game, 1)
    expectEqual("texts, " .. name, game.textHeights(), case[3] == 2 and "24 28 28" or "12 14 14")
    game.expectFit(name, case[3])
  end
end

-- Reset while the history is open or closed

do
  local game = open(savedEntries())
  game.scroll(2)
  game.press("Reset")
  expectEqual("saved while open", game.rows():match("^[^\n]+\n[^\n]+"),
    "Duskwood | 3g |  | 12/24/26 00:30:00 Anna | gray 3%\n" .. LINES[1])
  expectEqual("the new entry lights up", game.flashes(), "Duskwood")
  game.scroll(3)
  expectEqual("the row does not light up for another entry", game.flashes(), "")
end

do -- "History open": the session is saved because the player enters another dungeon, and the tracker goes on.
  local game = open(savedEntries(), { zones = { { name = "Duskwood", seconds = 1800 } }, zonedSeconds = 1800 })
  game.press("Resume")
  game.scroll(2)
  game.enter("Scholomance")
  expectEqual("another dungeon while open", game.rows():match("^[^\n]+\n[^\n]+"),
    "Duskwood | 3g |  | 12/24/26 00:30:00 Anna | gray 3%\n" .. LINES[1])
  expectEqual("the entry of the last dungeon lights up", game.flashes(), "Duskwood")
  expectEqual("the tracker beside it", game.note(), "Your last session was saved.")
end

do
  local session = { startedAt = newEntry(20).startedAt + 1, coins = 5000000, isIncomplete = true } -- 1000 gold per hour
  local game = open(savedEntries(), session)
  game.press("Reset")
  expectEqual("started before others, new best session", game.best(),
    "1,000g | Duskwood | 12/20/26 00:30:00 Anna Incomplete")
  expectEqual("started before others, in the middle", game.rows():match("^[^\n]+\n[^\n]+\n([^\n]+)"),
    "Duskwood | 1,000g |  | 12/20/26 00:30:00 Anna Incomplete | gold 100%")
  expectEqual("the old best session is measured against the new one", game.rows():match("Unknown[^\n]+"),
    "Unknown | 123g | 45s | 12/21/26 01:00:00 Thornwick | gray 12%")
  expectEqual("started before others, lights up", game.flashes(), "Duskwood")
end

do
  local game = open(savedEntries(), { activeSeconds = 41 })
  game.press("Reset")
  expectRows("not worth saving", game, 1)
  expectEqual("nothing lights up", game.flashes(), "")
  expectEqual("not worth saving, tracker", game.note(), "Not saved: under one minute.")
end

do
  local entries = savedEntries()
  local game = newGame(entries)
  local objects = game.countObjects()
  game.press("Reset")
  expectEqual("saved while closed", #entries, 8)
  expectEqual("open after Reset", game.isOpen(), false)
  expectEqual("nothing was drawn", game.countObjects(), objects)
  game.press("History")
  expectEqual("shown at the next opening", game.rows():match("^[^\n]+"),
    "Duskwood | 3g |  | 12/24/26 00:30:00 Anna | gray 3%")
  expectEqual("it does not light up later", game.flashes(), "")
end

-- The place on the screen. The places of the first and the third case are from tasks 1.1 and 1.2 of
-- minimize-trackers.

do
  local game = open(savedEntries())
  local history, tracker = game.BaggregateHistory, game.BaggregateTracker
  expectEqual("beside a tracker that was never dragged", game.place(), "276 to 580, 257 to 629")
  expectEqual("raised window", game.raised, history)
  game.drag(tracker, 100, 50)
  expectEqual("the history does not follow the tracker", game.place(), "276 to 580, 257 to 629")

  -- Closed without a drag, so it still opens beside the tracker.
  game.press("History")
  game.drag(tracker, 1000, 500)
  game.press("History")
  expectEqual("on the left, upper edges in line", game.place(), "688 to 992, 396 to 768")
  game.close()
  game.drag(tracker, 100, 50)
  game.press("History")
  expectEqual("beside the tracker again", game.place(), "360 to 664, 50 to 422")

  game.set("scale", 2)
  expectEqual("the corner stays at 200%", game.place():match("^360 to %d+, 50 to 588$"), game.place())
  game.set("scale", 1)

  game.drag(history, 700, 100)
  expectEqual("dragged", game.place(), "700 to 1004, 100 to 472")
  game.set("scale", 2)
  expectEqual("dragged, the corner stays at 200%", game.place():match("^700 to %d+, 100 to 638$"), game.place())
  game.set("scale", 1)
  game.press("History")
  game.drag(tracker, 16, 257)
  game.press("History")
  expectEqual("opens where it was left", game.place(), "700 to 1004, 100 to 472")

  game.drag(history, 1061, 396)
  expectEqual("in the corner of the screen", game.place(), "1061 to 1365, 396 to 768")
  game.set("scale", 2)
  expectEqual("stays on the screen at 200%", game.place():match("^%d+ to 1365, 230 to 768$"), game.place())
end

do
  -- 100 letters: 48 + 600 + 16 + 14 + 8 + 21 wide
  local entries = { newEntry(21, ("x"):rep(100), 3600, "Anna", 10000) }
  for name, case in pairs({ right = { 500, "658 to 1365, 100 to 472" }, left = { 620, "0 to 707, 100 to 472" } }) do
    local game = newGame(entries)
    game.drag(game.BaggregateTracker, case[1], 100)
    game.press("History")
    expectEqual("no room, at the edge on the " .. name, game.place(), case[2])
  end
  -- The middle of the tracker is exactly that of the screen.
  local game = newGame(savedEntries())
  game.drag(game.BaggregateTracker, (SCREEN_WIDTH - 252) / 2, 100)
  game.press("History")
  expectEqual("as much room on both sides", game.place(), "816.5 to 1120.5, 100 to 472")
end

do
  local game = open(savedEntries())
  local history = game.BaggregateHistory
  game.startDrag(history, 700, 100)
  expectEqual("moving during the drag", history.isMoving, true)
  game.escape()
  expectEqual("closed in the middle of a drag: open", game.isOpen(), false)
  expectEqual("closed in the middle of a drag: moving", history.isMoving, false)
  game.set("scale", 2)
  game.press("History")
  expectEqual("the corner stays where the drag has ended", game.place():match("^700 to %d+, 100 to 638$"), game.place())
end

-- A window that was dragged opens where it was left. One that was not never counts as placed by the player.
for _, name in ipairs({ "BaggregateTracker", "BaggregateHistory" }) do
  for _, scale in ipairs({ 1, 2 }) do
    local at = (", %s, Text Size %d"):format(name, scale)
    local game = open(savedEntries())
    local window = game[name]
    local function changeAndReopen()
      if scale ~= 1 then game.set("scale", scale) end
      for _ = 1, 2 do
        if name == "BaggregateTracker" then game.toggleTracker() else game.press("History") end
      end
    end
    changeAndReopen()
    expectEqual("never dragged" .. at, window:IsUserPlaced(), false)
    game.set("scale", 1)
    game.drag(window, 700, 100)
    changeAndReopen()
    expectEqual("dragged and opened again" .. at, window:GetLeft() .. " " .. SCREEN_HEIGHT - window:GetTop(), "700 100")
    expectEqual("dragged and opened again, still marked" .. at, window:IsUserPlaced(), true)
  end
end

-- The places that the build sheet names, with plain windows of its sizes: with the letters of this test the real ones
-- have other widths at 200%. The size of the bag is from the mockup.
-- Each case lists the windows in the order in which they open: width, height, place. The third opens beside the first,
-- as the history does. bag: its edges. row: where the price row stands, closed if left out. size: that of the row
local BAG, ABOVE_BAG = { 1177, 1355, 425, 683 }, "1177 to 1355, 315 to 413" -- 98 high, 12 above the bag
-- 30 are free above these bags. So the row stands left of them, at 150% with four lines of signs: 146 x 1.5 = 219 high
local LARGE_BAGS, LEFT_OF_BAGS = { 968, 1355, 30, 683 }, "779 to 957, 30 to 249"
local ROW_IN_THE_MIDDLE = "467.5 to 897.5, 382 to 440" -- 440 from the upper edge of the screen to its lower edge
for name, case in pairs({
  ["1365 by 768"] = {
    bag = BAG, row = ABOVE_BAG, { 252, 254, "16 to 268, 257 to 511" }, { 252, 333, "276 to 528, 257 to 590" },
    { 304, 372, "536 to 840, 257 to 629" },
  },
  ["XP tracker alone"] = { bag = BAG, row = ABOVE_BAG, { 252, 333, "16 to 268, 217.5 to 550.5" } },
  ["1920 by 1080"] = {
    screen = { 1920, 1080 }, bag = { 1732, 1910, 737, 995 }, row = "1732 to 1910, 627 to 725",
    { 252, 254, "16 to 268, 413 to 667" }, { 252, 333, "276 to 528, 413 to 746" },
    { 304, 372, "536 to 840, 413 to 785" },
  },
  -- The third has no room: beyond the second it would begin at 718 and lie over the row, and right of the bags the
  -- screen ends. So it ends 8 before the row.
  ["200%"] = {
    bag = LARGE_BAGS, row = LEFT_OF_BAGS, size = 150, { 371, 352, "16 to 387, 208 to 560" },
    { 315, 451, "395 to 710, 208 to 659" }, { 509, 538, "262 to 771, 208 to 746" },
  },
  ["German at 200%"] = {
    bag = LARGE_BAGS, row = LEFT_OF_BAGS, size = 150, { 479, 352, "16 to 495, 208 to 560" },
    { 439, 451, "332 to 771, 208 to 659" },
  },
  -- The second fits to the right of the row but not before it. Then the third has no room any more.
  ["row in the middle"] = {
    row = ROW_IN_THE_MIDDLE, { 252, 254, "16 to 268, 257 to 511" }, { 252, 333, "905.5 to 1157.5, 257 to 590" },
    { 304, 372, "155.5 to 459.5, 257 to 629" },
  },
  ["row in the middle at 200%"] = {
    row = ROW_IN_THE_MIDDLE, { 371, 352, "16 to 387, 208 to 560" }, { 315, 451, "905.5 to 1220.5, 208 to 659" },
  },
  ["a bag at the left edge"] = { bag = { 10, 188, 425, 683 }, { 252, 254, "196 to 448, 257 to 511" } },
  ["the row at the left edge"] = { -- its bag is below the window
    bag = { 10, 188, 560, 760 }, row = "10 to 188, 450 to 548", { 252, 254, "196 to 448, 257 to 511" },
  },
}) do
  local game = newGame({})
  game.toggleTracker() -- hidden, so it is in nobody's way
  if case.screen then game.setScreen(unpack(case.screen)) end
  if case.bag then game.openBag(unpack(case.bag)) end
  if case.size then game.setRowSize(case.size) end
  if case.row then
    game.toggleRow()
    expectEqual(name .. ", price row", game.place(game.BaggregatePriceRow), case.row)
  end
  local opened = {}
  for index, window in ipairs(case) do
    opened[index] = game.openPlain(window[1], window[2], index == 3 and opened[1] or nil)
    expectEqual(name .. ", raised", game.raised, opened[index])
    for earlier = 1, index do -- those that are open stay where they are
      expectEqual(("%s, window %d after opening %d"):format(name, earlier, index), game.place(opened[earlier]),
        case[earlier][3])
    end
  end
  if case.row then expectEqual(name .. ", price row at the end", game.place(game.BaggregatePriceRow), case.row) end
end

-- The real tracker and history, with a plain window of the size of the XP tracker

do
  local game = newGame(savedEntries())
  local tracker, plain = game.BaggregateTracker, game.openPlain(252, 333)
  game.press("History")
  expectEqual("beyond the XP tracker", game.place(), "536 to 840, 257 to 629")
  expectEqual("raised beyond the XP tracker", game.raised, game.BaggregateHistory)
  game.press("History")
  game.toggleRow()
  game.press("History")
  expectEqual("beyond the price row in the middle", game.place(), "905.5 to 1209.5, 257 to 629")
  expectEqual("the tracker does not move", game.place(tracker), "16 to 268, 257 to 511")
  expectEqual("the XP tracker does not move", game.place(plain), "276 to 528, 257 to 590")
  expectEqual("the price row does not move", game.place(game.BaggregatePriceRow), ROW_IN_THE_MIDDLE)
  game.press("History")
  game.toggleRow()
  game.drag(plain, 400, 200)
  game.press("History")
  expectEqual("beyond an XP tracker that was dragged", game.place(), "660 to 964, 200 to 572")
  game.press("History")
  plain:Hide()
  game.press("History")
  expectEqual("a hidden window is not in the way", game.place(), "276 to 580, 257 to 629")
end

-- A small XP tracker, with times that are as wide as in the game, between the large gold tracker and the history
do
  local game = newGame(savedEntries(), nil, { HOURS_ABBR = "%d Hr", MINUTES_ABBR = "%d Min" })
  game.toggleXP()
  standIns.clickArrow(game.BaggregateXP, "Minimize")
  expectEqual("a small XP tracker", game.place(game.BaggregateXP), "276 to 528, 257 to 341")
  game.press("History")
  expectEqual("the history beyond it", game.place(), "536 to 840, 257 to 629")
end

-- The gold tracker gets small while the history is open.
for name, close in pairs({
  X = function(game) game.close() end, Escape = function(game) game.escape() end,
}) do
  local game = open(savedEntries())
  local tracker = game.BaggregateTracker
  local rows = game.rows()
  standIns.clickArrow(tracker, "Minimize")
  expectEqual("open after the tracker got small", game.isOpen(), true)
  expectEqual("place after the tracker got small", game.place(), "276 to 580, 257 to 629")
  expectEqual("rows after the tracker got small", game.rows(), rows)
  expectEqual("History in the small tracker works", pcall(game.press, "History"), false)
  close(game)
  expectEqual("open after " .. name .. " beside the small tracker", game.isOpen(), false)
  expectEqual("the tracker after " .. name, game.place(tracker), "16 to 268, 257 to 341")
  standIns.clickArrow(tracker, "Maximize")
  expectEqual("button in the large tracker after " .. name, game.button(), "Up")
  game.press("History")
  standIns.clickArrow(tracker, "Minimize")
  standIns.clickArrow(tracker, "Maximize")
  expectEqual("button after small and large", game.button(), "Down")
  expectEqual("place after small and large", game.place(), "276 to 580, 257 to 629")
end

do -- only the trackers have a small form
  local history = open(savedEntries()).BaggregateHistory
  expectEqual("body of the history", history.body, nil)
  expectEqual("arrow of the history", history.sizeButton, nil)
end

-- The game shrinks its bags, so their edges come in other units, and the row has a scale of its own. Above these bags
-- is no room, so it stands left of them, 178 times their scale wide. At 150% it has four lines of signs, 146 high in
-- its own units, and reaches down to where the history opens.
for scale, case in pairs({
  [1] = { "561 to 739, 10 to 229", "249 to 553, 100 to 472" },
  [0.75] = { "605.5 to 739, 10 to 174.25", "293.5 to 597.5, 100 to 472" },
}) do
  local at = ", bags at a scale of " .. scale
  local game = newGame(savedEntries())
  game.setRowSize(150)
  game.drag(game.BaggregateTracker, 1000, 100)
  game.openBag(750, 928, 10, 658, scale)
  game.press("History")
  expectEqual("left of the tracker and a bag" .. at, game.place(), "438 to 742, 100 to 472")
  game.press("History")
  game.toggleRow()
  expectEqual("the price row left of a bag" .. at, game.place(game.BaggregatePriceRow), case[1])
  game.press("History")
  expectEqual("left of the tracker, a bag and the price row" .. at, game.place(), case[2])
end

do
  local game = newGame(savedEntries())
  game.drag(game.BaggregateTracker, 560, 257)
  local plain = game.openPlain(252, 333)
  expectEqual("the XP tracker at the left edge", game.place(plain), "16 to 268, 217.5 to 550.5")
  game.press("History")
  expectEqual("no room between the tracker and the left edge", game.place(), "0 to 304, 217.5 to 589.5")
end

-- tracker, plain: where the tracker and a window of the size of the XP tracker were dragged to, if they were.
for name, case in pairs({
  ["a bag on the way"] = { bag = { 300, 478, 400, 658 }, place = "486 to 790, 257 to 629" },
  ["a bag below the history"] = { bag = { 300, 478, 629, 768 }, place = "276 to 580, 257 to 629" },
  ["a bag above the history"] = { bag = { 300, 478, 0, 257 }, place = "276 to 580, 257 to 629" },
  ["a bag below a hidden frame"] = { bag = { 300, 478, 400, 658, 1, true }, place = "276 to 580, 257 to 629" },
  ["a bag without a place"] = { bag = {}, place = "276 to 580, 257 to 629" },
  ["the other side is free"] = {
    tracker = { 700, 257 }, bag = { 300, 478, 400, 658 }, place = "960 to 1264, 257 to 629",
  },
  ["a bag on the left and no room on the right"] = {
    tracker = { 900, 257 }, bag = { 300, 778, 400, 658 }, place = "1061 to 1365, 257 to 629",
  },
  ["a bag that is touched only because the screen ends"] = {
    tracker = { 16, 500 }, bag = { 300, 478, 400, 490 }, place = "486 to 790, 396 to 768",
  },
  ["a tracker that hangs below the screen, and a bag"] = {
    tracker = { 16, 600 }, bag = { 300, 478, 300, 450 }, place = "486 to 790, 396 to 768",
  },
  ["a tracker that hangs above the screen, and a bag"] = {
    tracker = { 16, -50 }, bag = { 300, 478, 330, 500 }, place = "486 to 790, 0 to 372",
  },
  ["an XP tracker and a bag at once"] = {
    plain = { 400, 200 }, bag = { 300, 700, 400, 658 }, place = "708 to 1012, 200 to 572",
  },
  ["no room behind a bag and an XP tracker"] = {
    plain = { 900, 178 }, bag = { 500, 678, 400, 658 }, place = "188 to 492, 257 to 629",
  },
  ["no room, and a bag near the right edge"] = {
    tracker = { 500, 257 }, plain = { 900, 178 }, bag = { 1070, 1150, 400, 658 }, place = "758 to 1062, 178 to 550",
  },
}) do
  local game = newGame(savedEntries())
  if case.tracker then game.drag(game.BaggregateTracker, unpack(case.tracker)) end
  if case.plain then game.drag(game.openPlain(252, 333), unpack(case.plain)) end
  game.openBag(unpack(case.bag))
  game.press("History")
  expectEqual(name, game.place(), case.place)
end

do -- "The other side is free", with the price row on the left of the tracker
  local game = newGame(savedEntries())
  game.drag(game.BaggregateTracker, 700, 257)
  game.openRowAt(250, SCREEN_HEIGHT - 440)
  expectEqual("the price row leaves no room on the left", game.place(game.BaggregatePriceRow), "250 to 680, 382 to 440")
  game.press("History")
  expectEqual("to the right of the tracker instead", game.place(), "960 to 1264, 257 to 629")
end

-- Reset Position with a bag in the way. Beside the gold tracker is no room for the history, and it still opens there.
-- With every window: tests/xp_test.lua
do
  local function newWithBag()
    local game = newGame(savedEntries())
    game.toggleTracker()
    game.openBag(100, 800, 400, 658)
    game.toggleTracker()
    game.press("History")
    return game
  end
  local fresh, game = newWithBag(), newWithBag()
  game.drag(game.BaggregateTracker, 16, 20)
  game.drag(game.BaggregateHistory, 300, 20)
  game.resetPlaces()
  for name, place in pairs({
    BaggregateTracker = "808 to 1060, 257 to 511", BaggregateHistory = "1061 to 1365, 257 to 629",
  }) do
    expectEqual("never dragged beside a wide bag, " .. name, fresh.place(fresh[name]), place)
    expectEqual("reset beside a wide bag, " .. name, game.place(game[name]), place)
    expectEqual("reset beside a wide bag, counted as dragged, " .. name, game[name]:IsUserPlaced(), false)
  end
end

-- The button, the X and Escape

for _, isClickFirst in ipairs({ false, true }) do
  local at = isClickFirst and ", click before mouse-up" or ", mouse-up before click"
  local game = newGame(savedEntries())
  expectEqual("button at first" .. at, game.button(), "Up")
  game.press("History", isClickFirst)
  expectEqual("the button opens the window" .. at, game.isOpen(), true)
  expectEqual("button after a click" .. at, game.button(), "Down")
  game.press("History", isClickFirst)
  expectEqual("the button closes the window" .. at, game.isOpen(), false)
  expectEqual("button after a second click" .. at, game.button(), "Up")
  expectEqual("sounds of the button" .. at, table.concat(game.sounds, " "), "on quit")
end

do
  local game = open(savedEntries())
  game.close()
  expectEqual("open after the X", game.isOpen(), false)
  expectEqual("button after the X", game.button(), "Up")
  expectEqual("sounds of the X", table.concat(game.sounds, " "), "on quit")

  game.press("History")
  game.escape()
  expectEqual("open after Escape", game.isOpen(), false)
  expectEqual("the tracker after Escape", game.BaggregateTracker:IsVisible(), true)
  expectEqual("button after Escape", game.button(), "Up")

  game.press("History")
  game.toggleTracker()
  expectEqual("open after the tracker was closed", game.isOpen(), true)
  game.toggleTracker()
  expectEqual("button after the tracker was closed and opened", game.button(), "Down")

  game.showInterface(false)
  game.showInterface(true)
  expectEqual("open after the interface was hidden", game.isOpen(), false)
  expectEqual("button after the interface was hidden", game.button(), "Up")
end

-- Pointing at a row and at its X

for _, leavesAtOnce in ipairs({ true, false }) do
  local at = leavesAtOnce and ", what is hidden loses the mouse at once" or ", what is hidden loses the mouse later"
  local function openWith(entries)
    local game = open(entries)
    game.leavesAtOnce = leavesAtOnce
    return game
  end
  -- tooltip: that of a row with nothing but the last line if left out, and none while no row is lit
  local function expectPointed(name, game, lit, tooltip)
    expectEqual(name .. at, game.lit(), lit)
    expectEqual(name .. ", tooltip" .. at, game.tooltip(), tooltip or lit ~= "" and CLICK or "")
  end
  local INCOMPLETE = WHY_INCOMPLETE .. "\n\n" .. CLICK

  local game = openWith(savedEntries())
  expectPointed("nothing pointed at", game, "")
  game.point(1)
  expectPointed("a row", game, "Felwood 0.5")
  game.pointAtX(1)
  expectPointed("from the row to its X", game, "Felwood 1", "Delete (gold)")
  game.point(1)
  expectPointed("from the X to its row", game, "Felwood 0.5")
  game.point(2)
  expectPointed("the next row", game, "Eastern Plaguelands 0.5")
  game.pointAtX(5)
  expectPointed("straight to the X of an incomplete one", game, "Blackrock Depths 1", "Delete (gold)")
  game.point(5)
  expectPointed("an incomplete one", game, "Blackrock Depths 0.5", INCOMPLETE)
  game.pointAtX(4)
  expectPointed("from an incomplete one to another X", game, "Unknown 1", "Delete (gold)")
  game.pointAway()
  expectPointed("from the X out of the window", game, "")
  game.point(5)
  game.pointAway()
  expectPointed("from an incomplete one out of the window", game, "")
  -- 24 by 24 to click
  for _, place in ipairs({ { -11, -11 }, { 11, 11 } }) do
    game.pointAtX(3, place[1], place[2])
    expectPointed("the edge of the X", game, "Westfall 1", "Delete (gold)")
  end
  for _, place in ipairs({ { -13, 0 }, { 0, -13 }, { 0, 13 } }) do
    game.pointAtX(3, place[1], place[2])
    expectPointed("beside the X", game, "Westfall 0.5")
  end

  -- The wheel turns under a mouse that rests.
  game.point(5)
  game.scroll(1)
  expectPointed("scrolled, before the next frame", game, "Blackrock Depths 0.5", INCOMPLETE)
  game.nextFrame()
  expectPointed("scrolled", game, "Winterspring 0.5")
  game.scroll(-1)
  game.nextFrame()
  expectPointed("scrolled back", game, "Blackrock Depths 0.5", INCOMPLETE)
  game.pointAtX(5)
  game.scroll(2)
  game.nextFrame()
  expectPointed("scrolled with the mouse on the X", game, "Tanaris 1", "Delete (gold)")

  -- Every row gets another entry.
  local entries = {}
  for index = 1, 20 do entries[index] = newEntry(21, "Zone " .. index, 3600, "Anna", 10000, index % 5 == 0) end
  for _, isX in ipairs({ false, true }) do
    game = openWith(entries)
    if isX then game.pointAtX(5) else game.point(5) end
    game.scroll(8)
    expectPointed("rows with other entries", game, "")
    game.nextFrame()
    expectPointed("rows with other entries, next frame", game, isX and "Zone 13 1" or "Zone 13 0.5",
      isX and "Delete (gold)" or CLICK)
  end

  -- The lower half of the sixth row lies below the list.
  game = openWith(entries)
  game.scroll(0.5)
  game.point(6, 0, -5)
  expectPointed("a row that is cut off", game, "Zone 6 0.5")
  game.point(6, 0, 5)
  expectPointed("below the list", game, "")

  -- Another window covers the row, so it stays lit until another one is pointed at.
  for _, point in ipairs({ "point", "pointAtX" }) do
    game = openWith(savedEntries())
    game[point](5)
    game.cover(true)
    expectPointed(point .. ", covered", game, "Blackrock Depths 0.5", "")
    game.point(2)
    game.cover(false)
    expectPointed(point .. ", not covered any more", game, "Eastern Plaguelands 0.5")
  end

  -- Closed or drawn anew while the mouse rests
  for _, point in ipairs({ "point", "pointAtX" }) do
    for name, change in pairs({
      Escape = function() game.escape() end,
      ["the interface was hidden"] = function() game.showInterface(false) end,
      ["Reset"] = function() game.press("Reset") end,
      ["a new Text Size"] = function() game.set("scale", 2) end,
    }) do
      game = openWith(savedEntries())
      game[point](5)
      change()
      expectPointed(point .. ", " .. name, game, "")
      if not game.isOpen() and game.BaggregateTracker:IsVisible() then
        game.press("History")
        expectPointed(point .. ", opened after " .. name, game, "")
      end
    end
  end

  -- The tooltip has been taken by someone else. The stand-in stops the test if it is hidden.
  game = openWith(savedEntries())
  game.point(5)
  game.takeTooltip()
  game.pointAway()
  game.point(1)
  game.takeTooltip()
  game.scroll(2)
  game.set("scale", 2)
  game.escape()
  expectEqual("the tooltip of someone else" .. at, game.tooltip(), "Hearthstone")
end

-- Dungeon, raid, battleground or open zone. The zones of an entry: name, seconds, kind.

local spendIn = standIns.spendIn
local TIMES = { HOURS_ABBR = "%d Hr", MINUTES_ABBR = "%d Min" } -- without the letters of a grammar code

-- What the row and the top say, with the signs in sight
for _, case in ipairs({
  { "[dungeon] Wailing Caverns", { "Wailing Caverns", 3600, "party" } },
  { "[raid] Molten Core", { "Molten Core", 3600, "raid" } },
  { "[pvp] Alterac Valley", { "Alterac Valley", 3600, "pvp" } },
  { "Westfall", { "Westfall", 3600 } },
  { "Westfall", { "Westfall", 2400 }, { "Duskwood", 1200 } },
  { "The Barrens + [dungeon]", { "The Barrens", 2400 }, { "Wailing Caverns", 1800, "party" } },
  { "The Barrens + [raid]", { "The Barrens", 1800 }, { "Molten Core", 1200, "raid" },
    { "Wailing Caverns", 600, "party" } },
  { "The Barrens + [dungeon]", { "The Barrens", 1800 }, { "Wailing Caverns", 1200, "party" },
    { "Molten Core", 600, "raid" } },
  { "The Barrens + [pvp]", { "The Barrens", 1800 }, { "Orgrimmar", 1200 }, { "Warsong Gulch", 600, "pvp" } },
  { "[dungeon] Wailing Caverns", { "Wailing Caverns", 3120, "party" }, { "The Barrens", 480 } },
  { "[dungeon] Scholomance", { "Scholomance", 1800, "party" }, { "Stratholme", 1800, "party" } },
  { "Blackrock Depths + [dungeon]", { "Blackrock Depths", 2400 }, { "Blackrock Depths", 1200, "party" } },
  { "Nagrand", { "Nagrand", 3600, "arena" } }, -- a kind that only a later version knows
}) do
  for _, isIncomplete in ipairs({ false, true }) do
    local entry = spendIn(newEntry(21, nil, 3600, "Anna", 10000, isIncomplete), unpack(case, 2))
    local game = open({ entry })
    local name = case[1] .. (isIncomplete and ", incomplete" or "")
    expectEqual("the name in a row", game.names(), case[1])
    expectEqual("the name at the top", game.bestName(), case[1])
    expectEqual("the mark for incomplete beside " .. name, game.rows():find("Anna Incomplete", 1, true) ~= nil,
      isIncomplete)
    expectEqual("size with " .. name, game.size(), SIZE)
    game.expectFit(name)
  end
end

-- "Open zone" and "Saved before the update": all as in an entry without zones, also one with the name of a dungeon
for _, name in ipairs({ "Westfall", "Wailing Caverns" }) do
  for _, scale in ipairs({ 1, 1.1, 2 }) do
    local old = open({ newEntry(21, name, 3600, "Anna", 10000) }, nil, nil, scale)
    expectEqual("the name in an old row", old.names(), name)
    expectEqual("the name of an old one at the top", old.bestName(), name)
    old.point(1)
    expectEqual("the tooltip of an old one", old.tooltip(), CLICK)
    for _, zones in ipairs({ { { name, 3600 } }, { { name, 1800 }, { "Duskwood", 1200 }, { "Tanaris", 600 } } }) do
      local game = open({ spendIn(newEntry(21, nil, 3600, "Anna", 10000), unpack(zones)) }, nil, nil, scale)
      local at = (" in %d open zones, %s, Text Size %g"):format(#zones, name, scale)
      expectEqual("the row" .. at, game.rows(), old.rows())
      expectEqual("the top" .. at, game.best(), old.best())
      expectEqual("sizes and places" .. at, measureAll(game, scale), measureAll(old, scale))
      expectEqual("the name in the row" .. at, game.names() .. " " .. game.namePlaces(1),
        name .. " " .. old.namePlaces(1))
      expectEqual("the name at the top" .. at, game.bestName() .. " " .. game.bestNamePlaces(),
        name .. " " .. old.bestNamePlaces())
    end
  end
end

-- Where the parts stand. In a row the whole begins where facts and bar do, 6 from its edge, and at the top it is
-- centred. A letter is 6 wide.
for scale, middle in pairs({ 12, [1.1] = 12.7, [2] = 19 }) do
  local at = ", Text Size " .. scale
  local dungeon = spendIn(newEntry(21, nil, 3600, "Anna", 20000), { "Wailing Caverns", 3600, "party" })
  local mixed = spendIn(newEntry(21, nil, 3600, "Anna", 10000), { "The Barrens", 1900 },
    { "Wailing Caverns", 1700, "party" })
  local game = open({ dungeon, mixed })
  game.set("scale", scale)
  local signFirst = ("0 %g, %g %g"):format(18 * scale, 21 * scale, #"Wailing Caverns" * 6 * scale)
  local plusLast = ("0 %g, %g %g"):format(#"The Barrens +" * 6 * scale, (#"The Barrens +" * 6 + 3) * scale, 18 * scale)
  expectEqual("sign and name" .. at, game.namePlaces(1), ("6 %g: %s"):format(middle, signFirst))
  expectEqual("name, plus and sign" .. at, game.namePlaces(2), ("6 %g: %s"):format(middle, plusLast))

  local plain = open({ newEntry(21, "Wailing Caverns", 3600, "Anna", 20000) }, nil, nil, scale)
  local top = plain.bestNamePlaces():match("^%S+ (%S+):")
  expectEqual("sign and name at the top" .. at, game.bestNamePlaces(), ("0.000 %s: %s"):format(top, signFirst))
  dungeon.copper = 5000
  game.press("History")
  game.press("History")
  expectEqual("name, plus and sign at the top" .. at, game.bestNamePlaces(), ("0.000 %s: %s"):format(top, plusLast))
  game.expectFit("signs" .. at, scale)
end

-- The longest names that the build sheet has: gold per hour, how the row writes that, the name in the row, the zones.
-- A letter with an accent is as wide as two others.
local longest = {}
for name, case in pairs({
  English = { 1234, "1,234g", "Excavation Site: Wetlands", { "Excavation Site: Wetlands", 3600, "party" } },
  ["Spanish (Mexico)"] = { 74, "74g", "Sitio de Excavación: Los Humedales",
    { "Sitio de Excavación: Los Humedales", 3600, "party" } },
  Portuguese = { 1234, "1,234g", "Contraforte de Eira dos Montes +",
    { "Contraforte de Eira dos Montes", 1900 }, { "Ravina Brado Guerreiro", 1700, "pvp" } },
}) do
  local entries = repeated(6, 2, "Westfall", 3600, "Anna", 10000)
  table.insert(longest, spendIn(newEntry(1, nil, 3600, "Anna", case[1] * 10000), unpack(case, 4)))
  table.insert(entries, longest[#longest])
  local game = open(entries)
  for _, scale in ipairs({ 1, 2 }) do
    game.set("scale", scale)
    -- Name, sign with its gap, both coins, 16 before the larger one and 8 before the smaller one
    local width = (#case[3] * 6 + 21 + (#case[2] + #"88c") * 7) * scale + 16 + 8
    local at = (" with the longest name in %s, Text Size %d"):format(name, scale)
    expectEqual("size" .. at, game.size(), 48 + math.max(256, width) .. (scale == 1 and " 372" or " 538"))
    game.scroll(2)
    expectEqual("height of a row" .. at, game.rowLayout():match("^%S+ %S+ %S+ (%S+),"), scale == 1 and "50" or "74")
    game.expectFit("the longest name in " .. name, scale)
  end
end
do -- "Longest names and largest text": all in one list
  local game = open(longest, nil, nil, 2)
  local widest = (#"Contraforte de Eira dos Montes +" * 6 + 21 + (#"1,234g" + #"88c") * 7) * 2 + 16 + 8
  expectEqual("size with all of the longest names", game.size(), 48 + widest .. " 538")
  expectEqual("how many names", select(2, game.names():gsub("%[%a+%]", "")), 3)
  game.expectFit("all of the longest names")
end

-- "Scrolling". A frame that leaves the list comes back five rows further, so it always gets a name of another kind.
do
  local entries, names = {}, {}
  for index = 1, 20 do
    local entry = newEntry(21, nil, 3600, "Anna", 10000)
    if index % 3 == 1 then
      entries[index], names[index] = spendIn(entry, { "Cave " .. index, 3600, "party" }), "[dungeon] Cave " .. index
    elseif index % 3 == 2 then
      entries[index] = spendIn(entry, { "Zone " .. index, 1900 }, { "Core", 1700, "raid" })
      names[index] = "Zone " .. index .. " + [raid]"
    else
      entry.zone = "Zone " .. index
      entries[index], names[index] = entry, entry.zone
    end
  end
  local game = open(entries)
  local first = 1
  for _, step in ipairs({ 1, 1, 1, 5, 7, -2, -1, -1, -5, -6 }) do
    game.scroll(step)
    first = first + step
    expectEqual("names from entry " .. first, game.names(), table.concat(names, "\n", first, first + 4))
    game.expectFit("names from entry " .. first)
  end
end

-- The question names the zone alone. With each deletion the top gets another kind of name.
do
  local entries = {
    spendIn(newEntry(23, nil, 3600, "Anna", 30000), { "Wailing Caverns", 3120, "party" }, { "The Barrens", 480 }),
    spendIn(newEntry(22, nil, 3600, "Anna", 20000), { "The Barrens", 1900 }, { "Molten Core", 1700, "raid" }),
    newEntry(21, "Duskwood", 3600, "Anna", 10000),
  }
  local game = open(entries)
  for index, case in ipairs({
    { "[dungeon] Wailing Caverns", "Wailing Caverns, 12/23/26, 3g" },
    { "The Barrens + [raid]", "The Barrens, 12/22/26, 2g" }, { "Duskwood", "Duskwood, 12/21/26, 1g" },
  }) do
    expectEqual("the best session, number " .. index, game.bestName(), case[1])
    game.askToDelete(1)
    expectEqual("the question", game.box.text, "Delete this session?\n" .. case[2] .. " per hour")
    game.box.press("Delete")
  end
  expectEqual("no best session any more", game.bestName(), "")
end

-- Pointing at a row

local function inside(kind, name, word)
  return ("<questlog-questtypeicon-%s 16x16> %s (%s)"):format(kind, name, word)
end
local CAVERNS = inside("dungeon", "Wailing Caverns", "Dungeon")

-- Each case: the counted seconds, what the tooltip says of the places, nil for nothing, its zones
for name, case in pairs({
  ["dungeon run"] = { 3600, CAVERNS .. ": 52 Min (gold)\nThe Barrens: 8 Min (gold)",
    { "Wailing Caverns", 3120, "party" }, { "The Barrens", 480 } },
  ["six zones"] = { 3000, "A: 21 Min (gold)\nB: 14 Min (gold)\nC: 9 Min (gold)\nOther places: 6 Min (gold)",
    { "A", 1260 }, { "B", 840 }, { "C", 540 } },
  ["one open zone"] = { 3600, nil, { "Westfall", 3600 } },
  ["one open zone, and ten minutes elsewhere"] = { 3600, nil, { "Westfall", 3000 } },
  ["one dungeon"] = { 3600, CAVERNS .. ": 1 Hr (gold)", { "Wailing Caverns", 3600, "party" } },
  ["one raid"] = { 5400, inside("raid", "Molten Core", "Raid") .. ": 1 Hr 30 Min (gold)",
    { "Molten Core", 5400, "raid" } },
  ["one battleground"] = { 900, inside("pvp", "Warsong Gulch", "Battleground") .. ": 15 Min (gold)",
    { "Warsong Gulch", 900, "pvp" } },
  ["a kind that nobody knows"] = { 3600, "Nagrand: 40 Min (gold)\n" .. CAVERNS .. ": 20 Min (gold)",
    { "Nagrand", 2400, "arena" }, { "Wailing Caverns", 1200, "party" } },
  ["a short way to the entrance"] = { 3520, inside("dungeon", "Deadmines", "Dungeon") .. ": 58 Min (gold)",
    { "Deadmines", 3480, "party" } },
  ["59 seconds elsewhere"] = { 659, CAVERNS .. ": 10 Min (gold)", { "Wailing Caverns", 600, "party" } },
  ["60 seconds elsewhere"] = { 660, CAVERNS .. ": 10 Min (gold)\nOther places: 1 Min (gold)",
    { "Wailing Caverns", 600, "party" } },
  ["less than a minute"] = { 70, CAVERNS .. ": < 1 minute (gold)", { "Wailing Caverns", 30, "party" } },
  ["full minutes only"] = { 3599.9, "A: 29 Min (gold)\nB: 29 Min (gold)", { "A", 1799.95 }, { "B", 1799.95 } },
  ["a zone and a dungeon of the same name"] = { 3000,
    inside("dungeon", "Blackrock Depths", "Dungeon") .. ": 40 Min (gold)\nBlackrock Depths: 10 Min (gold)",
    { "Blackrock Depths", 2400, "party" }, { "Blackrock Depths", 600 } },
}) do
  for _, isIncomplete in ipairs({ false, true }) do
    local game = open({ spendIn(newEntry(21, nil, case[1], "Anna", 10000, isIncomplete), unpack(case, 3)) }, nil, TIMES)
    game.point(1)
    expectEqual("tooltip, " .. name .. (isIncomplete and ", incomplete" or ""), game.tooltip(),
      (case[2] and case[2] .. "\n\n" or "") .. (isIncomplete and WHY_INCOMPLETE .. "\n\n" or "") .. CLICK)
  end
end

do -- the words and the brackets of the client
  local texts = { MAP_LEGEND_DUNGEON = "Donjon", PARENS_TEMPLATE = "[%s]", MINUTES_ABBR = "%d min" }
  local game = open({ spendIn(newEntry(21, nil, 600, "Anna", 10000), { "Mortemines", 600, "party" }) }, nil, texts)
  game.point(1)
  expectEqual("tooltip in another language", game.tooltip(),
    "<questlog-questtypeicon-dungeon 16x16> Mortemines [Donjon]: 10 min (gold)\n\n" .. CLICK)
end

do -- from the row to its X and back, and to a row without places
  local entries = { spendIn(newEntry(22, nil, 600, "Anna", 10000), { "Wailing Caverns", 600, "party" }),
    spendIn(newEntry(21, nil, 600, "Anna", 10000), { "Westfall", 600 }) }
  local game = open(entries, nil, TIMES)
  for _ = 1, 2 do
    game.point(1)
    expectEqual("tooltip of the dungeon", game.tooltip(), CAVERNS .. ": 10 Min (gold)\n\n" .. CLICK)
    game.pointAtX(1)
    expectEqual("tooltip of its X", game.tooltip(), "Delete (gold)")
  end
  game.point(1)
  game.point(2)
  expectEqual("tooltip of the open zone below", game.tooltip(), CLICK)
end

-- From Reset to the row, with zones as the tracker notes them. The session was started in Duskwood and is 30 minutes
-- long. Each case: what the row says, what the tooltip says of the places, "" for nothing, its zones
for _, case in ipairs({
  { "[dungeon] Wailing Caverns", CAVERNS .. ": 22 Min (gold)\nDuskwood: 8 Min (gold)",
    { "Duskwood", 480 }, { "Wailing Caverns", 1320, "party" } },
  -- "A dungeon that is not named", as the fourth longest and with less than a minute. 100 seconds have no name.
  { "Duskwood", "Duskwood: 10 Min (gold)\nWestfall: 8 Min (gold)\nElwynn Forest: 6 Min (gold)\n"
    .. "Other places: 5 Min (gold)",
    { "Wailing Caverns", 240, "party" }, { "Duskwood", 600 }, { "Westfall", 480 }, { "Elwynn Forest", 380 } },
  { "Duskwood", "", { "Duskwood", 1741 }, { "Wailing Caverns", 59, "party" } },
  { "Duskwood + [dungeon]", "Duskwood: 29 Min (gold)\n" .. CAVERNS .. ": 1 Min (gold)",
    { "Duskwood", 1740 }, { "Wailing Caverns", 60, "party" } },
}) do
  local zones = spendIn({}, unpack(case, 3)).zones
  local game = open({}, { zones = zones, zonedSeconds = 1800 }, TIMES)
  game.press("Reset")
  expectEqual("the row after Reset", game.names(), case[1])
  expectEqual("the top after Reset", game.bestName(), case[1])
  game.point(1)
  expectEqual("the tooltip after Reset, " .. case[1], game.tooltip(),
    case[2] .. (case[2] ~= "" and "\n\n" or "") .. CLICK)
end

-- "The second value in the history", with TradeSkillMaster on, switched off for this character, and not installed.
-- Each case: what the tooltip says between the places and the last line, with TSM and without it, and the entry of 30
-- minutes with 1 gold. "incomplete" with both places is the scenario "Everything at once". Between two parts there is
-- one gap.
for name, case in pairs({
  ["pointing at a session"] = { "Auction Value per Hour: 10g (gold)\n\n" .. CREDIT, "", { secondMore = 40000 } },
  ["the same value"] = { "Auction Value per Hour: 2g (gold)\n\n" .. CREDIT, "", { secondMore = 0 } },
  ["less than at a vendor"] = { "Auction Value per Hour: 20s (gold)\n\n" .. CREDIT, "", { secondMore = -9000 } },
  ["rounded as the number"] = { "Auction Value per Hour: 2g 46s (gold)\n\n" .. CREDIT, "", { secondMore = 2345 } },
  ["TSM was off for a part"] = { "Auction Value per Hour: 10g (gold)\n\n" .. SECOND_MISSED .. "\n\n" .. CREDIT, "",
    { secondMore = 40000, secondMissed = true } },
  ["incomplete"] = { "Auction Value per Hour: 10g (gold)\n\n" .. WHY_INCOMPLETE .. "\n\n" .. CREDIT,
    WHY_INCOMPLETE .. "\n\n", { secondMore = 40000, isIncomplete = true } },
  ["both notes"] = { "Auction Value per Hour: 10g (gold)\n\n" .. WHY_INCOMPLETE .. "\n" .. SECOND_MISSED .. "\n\n"
    .. CREDIT, WHY_INCOMPLETE .. "\n\n", { secondMore = 40000, secondMissed = true, isIncomplete = true } },
  ["from before the update"] = { "", "", {} },
  ["damaged"] = { "", "", { secondMore = "text", secondMissed = true } },
  ["damaged, below zero"] = { "", "", { secondMore = -10001 } },
}) do
  for place, zones in pairs({ [""] = { { "Westfall", 1800 } },
    [CAVERNS .. ": 25 Min (gold)\nThe Barrens: 5 Min (gold)\n\n"] = {
      { "Wailing Caverns", 1500, "party" }, { "The Barrens", 300 },
    } }) do
    for tsm, text in pairs({ on = case[1], off = case[2], ["not installed"] = case[2] }) do
      local entry = spendIn(newEntry(21, nil, 1800, "Anna", 10000), unpack(zones))
      for key, value in pairs(case[3]) do entry[key] = value end
      local game = open({ entry }, nil, TIMES, nil, nil, nil, tsm ~= "not installed" and tsm or nil)
      game.point(1)
      local at = (", %s, TSM %s, %d places"):format(name, tsm, #zones)
      expectEqual("the tooltip" .. at, game.tooltip(), place .. text .. CLICK)
      expectEqual("the row" .. at, game.rows():match("| (%w+) |"), "2g")
      expectEqual("the number on top" .. at, game.best():match("^%w+"), "2g")
    end
  end
end

do -- "Not the best", and TradeSkillMaster gets its prices late: the history asks again before each tooltip
  local entries = { newEntry(22, "Felwood", 3600, "Anna", 20000), newEntry(21, "Tanaris", 3600, "Anna", 10000) }
  entries[1].secondMore, entries[2].secondMore = 0, 990000
  local game = newGame(entries, nil, nil, nil, nil, nil, "on")
  game.press("History")
  expectEqual("the best by the vendor price", game.best(), "2g | Felwood | 12/22/26 01:00:00 Anna")
  expectEqual("the bars by the vendor price", game.rows(),
    "Felwood | 2g |  | 12/22/26 01:00:00 Anna | gold 100%\nTanaris | 1g |  | 12/21/26 01:00:00 Anna | gray 50%")
  game.point(2)
  expectEqual("more by TSM", game.tooltip(), "Auction Value per Hour: 100g (gold)\n\n" .. CREDIT .. CLICK)

  game = newGame(entries)
  game.press("History")
  game.tsm.run()
  local prices = game.tsm.prices
  game.tsm.prices = {}
  game.point(2)
  expectEqual("TSM has no prices yet", game.tooltip(), CLICK)
  game.tsm.prices = prices
  game.point(1)
  game.point(2)
  expectEqual("TSM has them now", game.tooltip(), "Auction Value per Hour: 100g (gold)\n\n" .. CREDIT .. CLICK)
end

-- Clicking a row: "Loot of a saved session". The number on top of the other window tells whose loot it shows.

do -- "From row to row", with the tooltip that says what the next click does, at once
  local game = open(savedEntries())
  game.takeSounds()
  game.point(1)
  expectEqual("nothing opens before the click", game.loot() .. game.tooltip(), CLICK)
  game.click()
  expectEqual("the loot of the first", game.loot(), "50g")
  expectEqual("the row under the mouse", game.lit(), "Felwood 0.5")
  expectEqual("its tooltip after the click", game.tooltip(), ON_LEFT .. HIDE)
  game.updateTooltip()
  expectEqual("its tooltip later", game.tooltip(), ON_LEFT .. HIDE)
  game.pointAtX(1)
  expectEqual("the X of the open one", game.lit() .. ", " .. game.tooltip(), "Felwood 1, Delete (gold)")
  game.point(3)
  expectEqual("the open one and the one pointed at", game.lit(), "Felwood open, Westfall 0.5")
  expectEqual("the tooltip of another one", game.tooltip(), ON_LEFT .. CLICK)
  game.click()
  expectEqual("the loot of another one", game.loot(), "1g 27s 50c")
  expectEqual("its row", game.lit(), "Westfall 0.5")
  expectEqual("its tooltip", game.tooltip(), ON_LEFT .. HIDE)
  game.pointAway()
  expectEqual("it stays lit", game.lit(), "Westfall open")
  game.point(3)
  game.click()
  expectEqual("the third click closes it", game.loot(), "")
  expectEqual("the row after it", game.lit() .. ", " .. game.tooltip(), "Westfall 0.5, " .. CLICK)
  game.pointAway()
  expectEqual("no row is lit", game.lit(), "")
  expectEqual("the sounds", game.takeSounds(), "on on quit")
end

-- The tooltip of a row hangs on its right, over the list if that stands there. Then it hangs on the left.
do
  -- Points at another row and at the one whose loot is open.
  local function expectSide(name, game, side)
    game.point(2)
    expectEqual("the tooltip of another row, the list " .. name, game.tooltip(), side .. CLICK)
    game.point(1)
    expectEqual("the tooltip of the open row, the list " .. name, game.tooltip(), side .. HIDE)
  end

  local game = open(savedEntries())
  local loot, history = game.BaggregateLoot, game.BaggregateHistory
  game.point(1)
  expectEqual("the tooltip without a list", game.tooltip(), CLICK)
  game.click()
  assert(loot:GetLeft() > history:GetRight(), "the list does not open on the right")
  expectEqual("the tooltip in the moment of the click", game.tooltip(), ON_LEFT .. HIDE)
  game.updateTooltip()
  expectEqual("the tooltip after the click", game.tooltip(), ON_LEFT .. HIDE)
  expectSide("where it has opened", game, ON_LEFT)
  game.pointAtX(1)
  expectEqual("the tooltip of the X", game.tooltip(), "Delete (gold)")
  game.point(1)
  game.click()
  expectEqual("the tooltip in the moment in which the list closes", game.tooltip(), CLICK)
  game.point(2)
  expectEqual("the tooltip after the list has closed", game.tooltip(), CLICK)

  -- Both are dragged. Each case: left and upper edge of the list and of the history, which is 304 by 372.
  game.point(1)
  game.click()
  for name, case in pairs({
    ["on the right"] = { 700, 100, 276, 100, ON_LEFT },
    ["far on the right and lower"] = { 1000, 370, 276, 100, ON_LEFT },
    ["over the right half of the history"] = { 400, 50, 276, 100, ON_LEFT },
    ["on the left"] = { 0, 50, 600, 100, "" },
    ["over the left half of the history"] = { 300, 50, 600, 100, "" },
    ["below the history"] = { 300, 376, 276, 0, "" },
    ["above the history"] = { 300, 0, 276, 396, "" },
  }) do
    game.drag(loot, case[1], case[2])
    game.drag(history, case[3], case[4])
    expectSide(name, game, case[5])
  end
  -- Opened again where the player has left it
  game.drag(loot, 0, 50)
  game.drag(history, 600, 100)
  game.point(1)
  game.click()
  game.click()
  expectEqual("the tooltip after a click that opens the list on the left", game.tooltip(), HIDE)

  -- More room on the left of the history. Before the list has its place, it stands in the middle of the screen, which
  -- is further right than this history.
  game = open(savedEntries())
  game.drag(game.BaggregateHistory, 540, 100)
  game.point(1)
  game.click()
  assert(game.BaggregateLoot:GetRight() < game.BaggregateHistory:GetLeft(), "the list does not open on the left")
  expectEqual("the tooltip in the moment of a click that opens the list on the left", game.tooltip(), HIDE)

  game = open(savedEntries())
  game.clickLoot() -- the running session, in the same window
  assert(game.BaggregateLoot:GetLeft() > game.BaggregateHistory:GetRight(), "the list is not beyond the history")
  game.point(1)
  expectEqual("the tooltip beside the running session", game.tooltip(), ON_LEFT .. CLICK)
end

-- The loot closes or changes in another way, with the mouse on its row and away from it.
for name, change in pairs({
  ["the X of the other window"] = function(game) game.clickLootX() end,
  ["the running session instead"] = function(game) game.clickLoot() end,
  ["the game closes the other window"] = function(game) game.BaggregateLoot:Hide() end,
}) do
  for _, isPointed in ipairs({ true, false }) do
    local at = ", " .. name .. (isPointed and ", pointed at" or "")
    local game = open(savedEntries())
    game.point(2)
    game.click()
    if not isPointed then game.pointAway() end
    change(game)
    expectEqual("the row" .. at, game.lit(), isPointed and "Eastern Plaguelands 0.5" or "")
    local side = game.loot() ~= "" and ON_LEFT or "" -- away from the list, which one of them leaves open
    expectEqual("its tooltip" .. at, game.tooltip(), isPointed and side .. CLICK or "")
  end
end

do -- the history closes and opens again beside the loot, and gets another Text Size
  local game = open(savedEntries())
  game.point(2)
  game.click()
  game.press("History")
  expectEqual("the loot without the history", game.loot(), "100g")
  game.press("History")
  expectEqual("the row after opening it again", game.lit(), "Eastern Plaguelands open")
  game.set("scale", 2)
  expectEqual("the row at 200%", game.lit(), "Eastern Plaguelands open")
  game.escape()
  expectEqual("both after Escape", game.loot() .. tostring(game.isOpen()), "false")
  game.press("History")
  expectEqual("the row after Escape", game.lit(), "")
end

-- "Reset that saves": the list goes on with the saved session, whose row is lit. Else the row that was open stays so.
for _, isSaved in ipairs({ false, true }) do
  local game = open(savedEntries())
  if isSaved then
    game.point(1)
    game.click()
    game.pointAway()
  else
    game.clickLoot()
    expectEqual("no row for the running session", game.lit(), "")
  end
  game.press("Reset")
  expectEqual("the row after Reset", game.lit(), isSaved and "Felwood open" or "Duskwood open")
  expectEqual("the loot after Reset", game.loot(), isSaved and "50g" or "1g 50s")
  expectEqual("the new one lights up", game.flashes(), "Duskwood")
end

-- The wheel turns under a mouse that rests, and the open row comes and goes. Never more than two rows are lit, and one
-- of them has the X.
for _, leavesAtOnce in ipairs({ false, true }) do
  for _, isX in ipairs({ false, true }) do
    local entries = {}
    for index = 1, 20 do entries[index] = newEntry(21, "Zone " .. index, 3600, "Anna", 10000) end
    local game = open(entries)
    game.leavesAtOnce = leavesAtOnce
    game.point(3)
    game.click()
    if isX then game.pointAtX(3) else game.point(3) end
    local first = 1
    for _, step in ipairs({ 1, 1, 1, 0.5, -0.5, 4, 7, -3, -8, -1, -1, 2, -3 }) do
      game.scroll(step)
      first = first + step
      local isInSight = first < 4 and first + 5 > 3
      local at = (", at %g%s%s"):format(first, isX and ", X" or "", leavesAtOnce and ", heard at once" or "")
      expectEqual("the open row in the next frame, " .. at, game.lit():find("Zone 3 ", 1, true) ~= nil, isInSight)
      game.nextFrame()
      local lit = game.lit()
      expectEqual("rows with an X" .. at, select(2, lit:gsub(" [%d.]+%f[,%z]", "")), 1)
      expectEqual("rows without an X" .. at, select(2, lit:gsub(" open", "")),
        isInSight and not lit:find("Zone 3 " .. (isX and "1" or "0.5"), 1, true) and 1 or 0)
      expectEqual("the open row" .. at, lit:find("Zone 3 ", 1, true) ~= nil, isInSight)
    end
  end
end

-- Only the left button, and never the X
do
  local game = open(savedEntries())
  game.takeSounds()
  game.point(1)
  for _, button in ipairs({ "RightButton", "MiddleButton", "Button4" }) do
    game.click(button)
    expectEqual("a click with the " .. button, game.loot() .. game.takeSounds(), "")
  end
  game.askToDelete(1)
  expectEqual("a click on the X", game.loot() .. tostring(game.box.isOpen), "true")
  game.box.press("Cancel")
  game.point(2)
  game.click()
  game.askToDelete(2)
  expectEqual("a click on the X of the open one", game.loot(), "100g")
end

-- "Drag on a row": the window moves, and no list opens or closes, whatever the client says at the end.
for _, clickAfterDrag in ipairs({ "none", "first", "last" }) do
  for _, isOpenBefore in ipairs({ false, true }) do
    for _, distance in ipairs({ 1, 120 }) do
      local at = (", %d away, click %s%s"):format(distance, clickAfterDrag, isOpenBefore and ", its loot is open" or "")
      local game = open(savedEntries())
      game.clickAfterDrag = clickAfterDrag
      local history = game.BaggregateHistory
      game.point(2)
      if isOpenBefore then game.click() end
      local expected, left, top = game.loot(), history:GetLeft(), history:GetTop()
      game.takeSounds()
      game.dragRow(2, distance, -distance, function()
        expectEqual("the tooltip during the drag" .. at, game.tooltip(), "")
      end)
      expectEqual("where the window is" .. at, history:GetLeft() - left .. " " .. history:GetTop() - top,
        distance .. " " .. distance)
      expectEqual("the window after the drag" .. at, tostring(history.isMoving) .. tostring(history.isBeingDragged),
        "falsefalse")
      expectEqual("dragged by the player" .. at, history:IsUserPlaced(), true)
      expectEqual("the loot after the drag" .. at, game.loot() .. game.takeSounds(), expected)
      expectEqual("the row after the drag" .. at, game.lit(), "Eastern Plaguelands 0.5")
      -- The next click counts again, and so does one after a drag by the window itself.
      game.click()
      expectEqual("a click after the drag" .. at, game.loot(), isOpenBefore and "" or "100g")
      game.drag(history, 400, 100)
      game.point(1)
      game.click()
      expectEqual("a click after a drag by the title" .. at, game.loot(), "50g")
    end
  end
end

-- What can happen while the player drags. After the first four the row is gone, and the drag has to be over.
for name, case in pairs({
  ["the wheel turns"] = { function(game) game.scroll(5) end, true },
  ["a Reset"] = { function(game) game.press("Reset") end, true },
  ["a new Text Size"] = { function(game) game.set("scale", 2) end, true },
  Escape = { function(game) game.escape() end, true },
  ["the wheel turns by one, and the row is still there"] = { function(game) game.scroll(1) end, false },
  ["the loot of another one closes"] = { function(game) game.clickLootX() end, false },
  ["the right button is pressed too"] = { function(_, row)
    row.scripts.OnMouseDown(row, "RightButton")
  end, false },
}) do
  for _, clickAfterDrag in ipairs({ "none", "first", "last" }) do
    for _, forgetsHiddenRows in ipairs({ false, true }) do
      local at = (", %s, click %s%s"):format(name, clickAfterDrag,
        forgetsHiddenRows and ", hidden rows hear nothing" or "")
      local entries = {}
      for index = 1, 12 do entries[index] = newEntry(21, "Zone " .. index, 3600, "Anna", 10000 * index) end
      local game = open(entries)
      game.clickAfterDrag, game.forgetsHiddenRows = clickAfterDrag, forgetsHiddenRows
      local history = game.BaggregateHistory
      game.point(4)
      game.click()
      local expected = (name == "Escape" or name == "the loot of another one closes") and "" or "4g"
      game.dragRow(3, 30, 20, function()
        case[1](game, history.list.getRows()[3])
        expectEqual("whether the drag is over" .. at, not history.isMoving, case[2])
        expectEqual("as the window knows it" .. at, not history.isBeingDragged, case[2])
      end)
      expectEqual("the end of the drag" .. at, tostring(history.isMoving) .. tostring(history.isBeingDragged),
        "falsefalse")
      expectEqual("the loot after the drag" .. at, game.loot(), expected)
      if game.isOpen() then
        game.point(2)
        local zone = history.list.getRows()[2].zone.text
        game.click()
        expectEqual("a click after that" .. at, game.loot(), zone == "Zone 4" and "" or zone:match("%d+$") .. "g")
      end
    end
  end
end

do -- The rows of the XP history are as they were: plain frames, by which the mouse drags the window itself.
  local game = open(savedEntries())
  game.toggleXP()
  game.openXPHistory({ { startedAt = newEntry(21).startedAt, zone = "Westfall", character = "Anna", seconds = 3600,
    kills = 100, quests = 0, other = 0, startLevel = 20, level = 20 } })
  local row = game.BaggregateXPHistory.list.getRows()[1]
  expectEqual("the type of a row", row.frameType, "Frame")
  expectEqual("the type of a gold row", game.BaggregateHistory.list.getRows()[1].frameType, "Button")
  assert(row.takesMouse and not row.takesClicks and not row.dragButton and not row.clicks, "an XP row takes clicks")
  for script in pairs(row.scripts) do
    assert(script == "OnEnter" or script == "OnLeave", "an XP row listens to " .. script)
  end
end

-- Deleting

-- The zones of the saved entries
local function zonesIn(entries)
  local zones = {}
  for index, entry in ipairs(entries) do zones[index] = entry.zone end
  return table.concat(zones, ", ")
end

local function threeEntries()
  return {
    newEntry(23, "Felwood", 3600, "Anna", 500000), newEntry(22, "Westfall", 3600, "Anna", 1000000, true),
    newEntry(21, "Tanaris", 3600, "Anna", 250045),
  }
end

do
  local entries = threeEntries()
  local game = open(entries)
  game.pointAtX(2)
  expectEqual("asked before the click", game.box.isOpen, false)
  game.askToDelete(2)
  expectEqual("the question", game.box.text, "Delete this session?\nWestfall, 12/22/26, 100g per hour")
  local question = game.box.question
  expectEqual("how the question behaves", table.concat({
    question.button1, question.button2, question.timeout, tostring(question.whileDead), tostring(question.multiple),
    tostring(question.exclusive),
  }, " "), "Delete Cancel 0 true nil nil")
  expectEqual("not deleted before the answer", zonesIn(entries), "Felwood, Westfall, Tanaris")

  game.cover(true) -- the question lies over the row
  game.box.press("Delete")
  expectEqual("the question after Delete", game.box.isOpen, false)
  expectEqual("delete one", zonesIn(entries), "Felwood, Tanaris")
  expectEqual("best session deleted, the next best one", game.best(), "50g | Felwood | 12/23/26 01:00:00 Anna")
  expectEqual("best session deleted, rows", game.rows(),
    "Felwood | 50g |  | 12/23/26 01:00:00 Anna | gold 100%\nTanaris | 25g |  | 12/21/26 01:00:00 Anna | gray 50%")
  expectEqual("the next entry is not lit yet", game.lit(), "")
  game.cover(false)
  expectEqual("the next entry under the mouse", game.lit(), "Tanaris 1")
  expectEqual("deleting makes no sound of ours", table.concat(game.sounds, " "), "on")

  game.box.question.OnAccept(game.box, game.box.data)
  expectEqual("the same answer again", zonesIn(entries), "Felwood, Tanaris")

  -- "Deleted for good"
  game = open(entries)
  expectEqual("after the next login", game.zones(), "Felwood, Tanaris")
end

for _, answer in ipairs({ "Cancel", "Escape" }) do
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(2)
  if answer == "Escape" then game.escape() else game.box.press(answer) end
  expectEqual("the question after " .. answer, game.box.isOpen, false)
  expectEqual("the history after " .. answer, game.isOpen(), true)
  expectEqual("saved after " .. answer, zonesIn(entries), "Felwood, Westfall, Tanaris")
  expectEqual("shown after " .. answer, game.zones(), "Felwood, Westfall, Tanaris")
end

-- "With a list of loot": the question names it where there is one. The entry goes with its lines, and nothing else.
-- "Deleting the session that is shown" and "Deleting another one"
for _, shown in ipairs({ 0, 1, 2 }) do -- the row whose loot is open, 0 for none
  local at = shown > 0 and ", the loot of row " .. shown .. " is open" or ""
  local entries = threeEntries()
  entries[1].lines = { entries[1].startedAt .. " 500000" }
  entries[2].lines, entries[2].isCut = { entries[2].startedAt .. " 1", entries[2].startedAt .. " 2" }, true
  entries[3].isDropped = true
  local first, third, firstLines = entries[1], entries[3], entries[1].lines
  local firstFields, thirdFields = standIns.listFields(first), standIns.listFields(third)
  local game = open(entries)
  if shown > 0 then
    game.point(shown)
    game.click()
  end
  game.takeSounds()
  game.askToDelete(3)
  expectEqual("the question without a list" .. at, game.box.text,
    "Delete this session?\nTanaris, 12/21/26, 25g per hour")
  game.askToDelete(2)
  expectEqual("the question with a list" .. at, game.box.text,
    "Delete this session and its loot list?\nWestfall, 12/22/26, 100g per hour")
  expectEqual("the loot while the game asks" .. at, game.loot(), ({ [0] = "", "50g", "100g" })[shown])
  game.box.press("Delete")
  expectEqual("the loot after it" .. at, game.loot(), shown == 1 and "50g" or "")
  expectEqual("no sound of ours" .. at, game.takeSounds(), "")
  assert(#entries == 2 and entries[1] == first and entries[2] == third, "another one was deleted" .. at)
  assert(first.lines == firstLines and #firstLines == 1, "lines of another one were changed" .. at)
  expectEqual("the first one" .. at, standIns.listFields(first), firstFields)
  expectEqual("the last one" .. at, standIns.listFields(third), thirdFields)
  game.pointAway()
  expectEqual("the rows after it" .. at, game.lit(), shown == 1 and "Felwood open" or "")
end

do
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(1)
  local text = game.box.text
  game.press("Reset")
  game.toggleTracker()
  expectEqual("Reset while the game asks, the question", game.box.isOpen and game.box.text, text)
  expectEqual("Reset while the game asks, rows", game.zones(), "Duskwood, Felwood, Westfall, Tanaris")
  game.box.press("Delete")
  expectEqual("Reset while the game asks, saved", zonesIn(entries), "Duskwood, Westfall, Tanaris")
  expectEqual("Reset while the game asks, shown", game.zones(), "Duskwood, Westfall, Tanaris")
end

do
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(1)
  game.askToDelete(3)
  expectEqual("another session while the game asks", game.box.text,
    "Delete this session?\nTanaris, 12/21/26, 25g per hour")
  game.box.press("Delete")
  expectEqual("only the other one is deleted", zonesIn(entries), "Felwood, Westfall")
  expectEqual("there is no second question", game.box.isOpen, false)
end

for way, close in pairs({
  X = function(game) game.close() end,
  History = function(game) game.press("History") end,
  -- The game closes the windows that Escape closes, but not the question.
  ["losing control"] = function(game) game.BaggregateHistory:Hide() end,
  ["hiding the interface"] = function(game) game.showInterface(false) end,
}) do
  local entries = threeEntries()
  local game = open(entries)
  game.askToDelete(2)
  close(game)
  expectEqual("the question after closing with " .. way, game.box.isOpen, false)
  expectEqual("saved after closing with " .. way, zonesIn(entries), "Felwood, Westfall, Tanaris")
end

-- The gold tracker is switched off. With it goes the only way to the history.
for _, isTrackerClosed in ipairs({ false, true }) do
  for _, isAsking in ipairs({ false, true }) do
    local at = (isTrackerClosed and ", tracker closed" or ", tracker open") .. (isAsking and ", asking" or "")
    local entries = threeEntries()
    local game = open(entries)
    if isAsking then game.askToDelete(2) end
    if isTrackerClosed then game.toggleTracker() end
    local sounds = #game.sounds
    game.switchTracker(false)
    expectEqual("open after switching off" .. at, game.isOpen(), false)
    expectEqual("the question after switching off" .. at, game.box.isOpen, false)
    expectEqual("saved after switching off" .. at, zonesIn(entries), "Felwood, Westfall, Tanaris")
    expectEqual("History while off works" .. at, pcall(game.press, "History"), false)
    expectEqual("sounds of the switch" .. at, #game.sounds, sounds)

    game.switchTracker(true)
    expectEqual("open after switching on" .. at, game.isOpen(), false)
    expectEqual("sounds of the switch back on" .. at, #game.sounds, sounds)
    if isTrackerClosed then game.toggleTracker() end
    expectEqual("the button after switching on" .. at, game.button(), "Up")
    game.press("History")
    expectEqual("opened again" .. at, game.zones(), "Felwood, Westfall, Tanaris")
    game.press("Reset")
    expectEqual("the session that was kept" .. at, game.zones(), "Duskwood, Felwood, Westfall, Tanaris")
  end
end

do -- a login with the tracker off
  local entries = threeEntries()
  local game = newGame(entries, nil, nil, nil, nil, { isOpen = true, isOff = true })
  expectEqual("the tracker after a login with it off", game.BaggregateTracker:IsShown(), false)
  expectEqual("the history after a login with the tracker off", game.isOpen(), false)
  game.toggleTracker()
  assert(game.lastLine:find("turned off", 1, true), "the chat does not answer the command")
  expectEqual("the tracker after its command", game.BaggregateTracker:IsShown(), false)
  expectEqual("the history after the command", game.isOpen(), false)
  expectEqual("saved after a login with the tracker off", zonesIn(entries), "Felwood, Westfall, Tanaris")
  game.switchTracker(true)
  expectEqual("the tracker, switched on after the login", game.BaggregateTracker:IsVisible(), true)
  expectEqual("the history, switched on after the login", game.isOpen(), false)
  game.press("History")
  expectEqual("the history opened after that", game.zones(), "Felwood, Westfall, Tanaris")
end

do
  local entries = { newEntry(21, nil, 1800, "Anna", 61728394.5) }
  local game = open(entries)
  game.set("isColorblind", true)
  game.askToDelete(1)
  expectEqual("the question without a zone", game.box.text,
    "Delete this session?\nUnknown, 12/21/26, 12,345 gold 67 silver per hour")
  game.box.press("Delete")
  expectEqual("last entry deleted, saved", #entries, 0)
  expectEqual("last entry deleted, best session", game.best(), "-- |  | no facts | no light")
  expectEqual("last entry deleted, rows", game.rows(), "")
  expectEqual("last entry deleted, sentence", game.sentence(), NOTHING_SAVED)
  expectEqual("last entry deleted, size", game.size(), SIZE)
end

-- Two entries with the same values
do
  local entries = repeated(2, 21, "Westfall", 3600, "Anna", 10000)
  local first = entries[1]
  local game = open(entries)
  game.askToDelete(2)
  game.box.press("Delete")
  expectEqual("the one that stays", #entries == 1 and entries[1], first)
end

-- The place in the list. The deleted entry is the widest one, so the window gets narrower too.
-- row: where the deleted entry stands. distance: from the top of the list, in rows.
for _, case in ipairs({
  { scrolled = 0, deleted = 2, row = 2, distance = 0, zones = "Zone 1, Zone 3, Zone 4, Zone 5, Zone 6" },
  { scrolled = 10, deleted = 13, row = 3, distance = 10, zones = "Zone 11, Zone 12, Zone 14, Zone 15, Zone 16" },
  { scrolled = 10.5, deleted = 13, row = 3, distance = 10.5,
    zones = "Zone 11, Zone 12, Zone 14, Zone 15, Zone 16, Zone 17" },
  { scrolled = 25, deleted = 30, row = 5, distance = 24, zones = "Zone 25, Zone 26, Zone 27, Zone 28, Zone 29" },
}) do
  local entries = {}
  for index = 1, 30 do
    entries[index] = newEntry(21, "Zone " .. index, 3600, index == case.deleted and ("x"):rep(60) or "Anna", 10000)
  end
  local game = open(entries)
  game.scroll(case.scrolled)
  local width = game.BaggregateHistory.width
  game.askToDelete(case.row)
  game.box.press("Delete")
  local at = ", scrolled by " .. case.scrolled
  expectEqual("the rows after a deletion" .. at, game.zones(), case.zones)
  expectEqual("the place in the list" .. at, game.distance(), case.distance)
  assert(game.BaggregateHistory.width < width, "the window did not get narrower" .. at)
  game.expectFit("after a deletion" .. at)
end

-- Sessions with 0 copper per hour: "Only sessions with 0 copper per hour" and "Less than 1 copper per hour in a row"

local TEXT_SIZES = { small = 0.8571, medium = 1, large = 1.1429, extraLarge = 1.4286, huge = 1.7143, gigantic = 2 }
-- Two items that no vendor buys, one without its price, and 1 copper in two hours. The one started last comes first.
local function worthlessEntries()
  local entries = {
    newEntry(23, "Westfall", 1200, "Anna", 0), newEntry(22, "Duskwood", 300, "Anna", 0, true),
    newEntry(21, "Tanaris", 7200, "Berta", 1),
  }
  for index, line in ipairs({ "0 30000 2 item:1", "? - 1 item:1", "1" }) do
    entries[index].lines = { entries[index].startedAt .. " " .. line }
    entries[index].secondMore = index == 1 and 30000 or 0
  end
  return entries
end
local ZERO_ROWS = {
  "Westfall |  | 0c | 12/23/26 00:20:00 Anna | gold 3%",
  "Duskwood |  | 0c | 12/22/26 00:05:00 Anna Incomplete | gold 3%",
  "Tanaris |  | 0c | 12/21/26 02:00:00 Berta | gold 3%",
}
-- color: of the bars, "gray" beside a better session. first, last: which of the three, all if left out
local function getZeroRows(color, first, last)
  return (table.concat(ZERO_ROWS, "\n", first, last):gsub("gold", color))
end

do -- nothing else is saved
  local game = open(worthlessEntries())
  for size, scale in pairs(TEXT_SIZES) do
    for _, isColorblind in ipairs({ false, true }) do
      local at = (", Text Size %s%s"):format(size, isColorblind and ", colorblind mode" or "")
      local rows = getZeroRows("gold")
      game.choose(size)
      game.set("isColorblind", isColorblind)
      expectEqual("only 0 copper, title" .. at, game.title(), "Best Gold per Hour")
      expectEqual("only 0 copper, best session" .. at, game.best(),
        (isColorblind and "0 copper" or "0c") .. " | Westfall | 12/23/26 00:20:00 Anna")
      expectEqual("only 0 copper, rows" .. at, game.rows(), isColorblind and rows:gsub("0c", "0 copper") or rows)
      expectEqual("only 0 copper, sentence" .. at, game.sentence(), "")
      game.expectFit("only 0 copper" .. at, scale)
    end
  end
end

for _, hasUsual in ipairs({ false, true }) do -- with coins: the 0 ends where the bar ends, and the number in the middle
  local entries = worthlessEntries()
  if hasUsual then table.insert(entries, newEntry(20, "Felwood", 3600, "Anna", 888800)) end
  local game = newGame(entries)
  game.hasCoins = true
  game.press("History")
  for size in pairs(TEXT_SIZES) do
    game.choose(size)
    local at = (", Text Size %s%s"):format(size, hasUsual and ", beside a usual session" or "")
    expectEqual("0 copper with coins" .. at, game.rows():match("^Westfall |  | (.-) | %d"), "0" .. standIns.COINS[3])
    expectEqual("0 copper with coins, the middle and the end" .. at,
      game.sums():gsub("%-0%.000", "0.000"):match("^%S+ %S+"), "0.000 0.000")
  end
end

do -- "Only sessions with 0 copper per hour", with a usual one beside them until that is deleted
  local entries = worthlessEntries()
  table.insert(entries, 2, newEntry(22, "Felwood", 3600, "Anna", 500))
  local game = open(entries)
  expectEqual("beside a usual one, best session", game.best(), "5s | Felwood | 12/22/26 01:00:00 Anna")
  expectEqual("beside a usual one, rows", game.rows(), getZeroRows("gray", 1, 1)
    .. "\nFelwood | 5s |  | 12/22/26 01:00:00 Anna | gold 100%\n" .. getZeroRows("gray", 2, 3))
  game.askToDelete(2)
  game.box.press("Delete")
  expectEqual("the usual one is deleted, best session", game.best(), "0c | Westfall | 12/23/26 00:20:00 Anna")
  expectEqual("the usual one is deleted, rows", game.rows(), getZeroRows("gold"))

  -- The question, and one after the other goes.
  for index, case in ipairs({
    { "Westfall, 12/23/26", "0c | Duskwood | 12/22/26 00:05:00 Anna Incomplete" },
    { "Duskwood, 12/22/26", "0c | Tanaris | 12/21/26 02:00:00 Berta" },
    { "Tanaris, 12/21/26", "-- |  | no facts | no light" },
  }) do
    game.askToDelete(1)
    expectEqual("the question about 0 copper", game.box.text,
      "Delete this session and its loot list?\n" .. case[1] .. ", 0c per hour")
    game.box.press("Delete")
    expectEqual("best session after deleting " .. index, game.best(), case[2])
    expectEqual("rows after deleting " .. index, game.rows(), index < 3 and getZeroRows("gold", index + 1) or "")
  end
  expectEqual("the last one is deleted, sentence", game.sentence(), NOTHING_SAVED)
end

-- The tooltip: only with auction prices it has "Auction Value per Hour".
for _, tsm in ipairs({ "on", "off", "not installed" }) do
  local game = open(worthlessEntries(), nil, nil, nil, nil, nil, tsm ~= "not installed" and tsm or nil)
  local function expectTooltip(row, value, notes)
    game.point(row)
    expectEqual(("the tooltip of 0 copper, row %d, auction prices %s"):format(row, tsm), game.tooltip(),
      (tsm == "on" and "Auction Value per Hour: " .. value .. " (gold)\n\n" .. notes .. CREDIT or notes) .. CLICK)
  end
  expectTooltip(1, "9g", "")
  expectTooltip(2, "0c", WHY_INCOMPLETE .. "\n\n")
  expectTooltip(3, "0c", "")
end

for _, isFirst in ipairs({ true, false }) do -- Reset with the history open
  local game = open(isFirst and {} or worthlessEntries(), {
    coins = 0, lines = { newEntry(24).startedAt .. " 0 - 1 item:1" }, listed = 0,
  })
  game.press("Reset")
  local at = isFirst and ", the first session" or ""
  expectEqual("0 copper at Reset, tracker" .. at, game.note(), "Saved to the history.")
  expectEqual("0 copper at Reset, best session" .. at, game.best(), "0c | Duskwood | 12/24/26 00:30:00 Anna")
  expectEqual("0 copper at Reset, rows" .. at, game.rows(), "Duskwood |  | 0c | 12/24/26 00:30:00 Anna | gold 3%"
    .. (isFirst and "" or "\n" .. getZeroRows("gold")))
  expectEqual("0 copper at Reset lights up" .. at, game.flashes(), "Duskwood")
end

print("history_test: ok")

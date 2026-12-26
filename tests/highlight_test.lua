-- Run from the repo root: luajit tests/highlight_test.lua
-- Loads Summary.lua, UI.lua and Highlight.lua with stand-ins for the game's frames, points at rows, drags the panel,
-- and looks at what lies over the bag slots. Also hands items to ns.highlight itself. Our own frames, from
-- own_frames.lua, accept every call. The game's bag windows, item buttons and tooltip stop the test at a written field
-- and at any call they do not have.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict

local COMBINED, REAGENT_WINDOW, KEYRING_WINDOW = 0, 6, 7 -- 1 to 5 are the windows of separate bags
local KEYRING, LAST_BAG = -1, 5
local SLOT_SIZE, RAISE = 37, 5
local SLOT_LEVEL = 10 -- Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:77
-- How far a window lies above all others once the game has raised it. That is not known, so what lies over what has to
-- be right with a small and with a large gap. Inside a window the highest level that counts here is that of its title:
-- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:600.
local GAPS, TITLE_LEVEL = { 1, 100000 }, 510
local GLOW_SIZE = SLOT_SIZE * (39 / 37) -- in this order, or it differs from Highlight.lua by a rounding error
local WHITE_GLOW, DARK_COLOR = "bags-glow-white", "0 0 0 0.6"
local WHITE_FRAME = "Interface\\Common\\WhiteIconFrame"
local ONLY_GAME_WINDOWS = "Highlighting works only in the game's own bag windows."

local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", [8] = "WoW Token" }
-- What the game names for the qualities used here: Blizzard_Colors/Mainline/ColorConstants.lua:52-61. None for 8.
local GLOWS = { [0] = WHITE_GLOW, WHITE_GLOW, "bags-glow-green", "bags-glow-blue" }

-- A bag is written as one letter per slot. Any other letter is an empty slot.
local ITEMS = {
  p = { quality = 0, count = 5, price = 10 },
  c = { quality = 1, count = 20, price = 13 },
  h = { quality = 1, count = 1, price = 0 }, -- a hearthstone: Common, but without a vendor price
  u = { quality = 2, count = 1, price = 200 },
  r = { quality = 3, count = 1, price = 900 },
  t = { quality = 8, count = 1, price = 50 },
}

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- The dark layer has the size of the glow and lies in the middle of its overlay. size: that of the glow.
local function expectDarkPlace(name, overlay, size)
  local dark = overlay.dark
  local place = dark.points and dark.points.CENTER or {}
  expectEqual(name .. ", width of the dark layer", dark.width, size)
  expectEqual(name .. ", height of the dark layer", dark.height, size)
  expectEqual(name .. ", what the dark layer lies on", place.relativeTo, overlay)
  expectEqual(name .. ", place of the dark layer", ("%s %s %s"):format(tostring(place.relativePoint),
    tostring(place.x), tostring(place.y)), "CENTER 0 0")
  expectEqual(name .. ", the dark layer has a second place", dark.covers, nil)
end

-- look: the saved look of the highlight, nil for none.
local function newGame(bags, look)
  local game = { bags = bags }
  local mouseOver -- the row under the mouse, also when a window covers it
  local focus -- the row the game last reported as pointed at
  local vanished -- a row that has disappeared and still has its place under the mouse
  local onItems -- set while UI.lua watches the bags
  local afterLayout -- what UI.lua runs after the game has laid out its bag windows
  local timers = {}

  -- Our own frames, textures and texts

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(1365, 768)
  standIns.addPlaces(game, Own, uiParent)
  local getFontInfo = standIns.addFonts(Own, {
    NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightSmall = 10,
    GameFontDisable = 12, NumberFontNormalRight = 14,
  })
  function Own:GetWidth() return self.width or SLOT_SIZE end
  function Own:GetHeight() return self.height or SLOT_SIZE end
  function Own:IsMouseOver() return self == mouseOver or self == vanished end
  function Own:IsMouseMotionFocus() return self == focus end
  function Own:SetAtlas(atlas) self.atlas = atlas end
  function Own:SetBlendMode(mode) self.blendMode = mode end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetToplevel(isToplevel) self.isToplevel = isToplevel end
  -- A new parent changes strata and level, so Blizzard_SharedXMLBase/FrameUtil.lua:591-600 puts both back after it.
  function Own:SetParent(parent) self.parent, self.strata, self.level = parent, nil, nil end
  function Own:SetStatusBarColor(red) self.brightness = red end

  local function rowOf(name)
    for _, object in ipairs(created) do
      if object.text == name and object.parent.scripts.OnEnter then return object.parent end
    end
    error("no row for " .. name)
  end

  -- What lies over what, among windows of one strata. The game raises a window when it opens or is clicked, with
  -- everything in it, and GetFrameLevel does not tell. A child of UIParent is never raised.

  local raisedAs, raiseCount = {}, 0 -- [window] = which raise was its last, counted over all windows

  local function raise(window)
    raiseCount = raiseCount + 1
    raisedAs[window] = raiseCount
  end

  -- window: the one that was raised, nil for none. level: what GetFrameLevel tells of the part in it.
  local function heightOf(window, level, gap)
    return level + (window and raisedAs[window] * (gap + TITLE_LEVEL) - TITLE_LEVEL or 0)
  end

  -- Returns the raised window that a frame of ours lies in, nil for none.
  local function raisedWindowOf(frame)
    while frame and not raisedAs[frame] do frame = frame.parent end
    return frame
  end

  -- window, level: those of the slot
  local function expectRightAbove(overlay, window, level)
    for _, gap in ipairs(GAPS) do
      local slotHeight = heightOf(window, level, gap)
      local height = heightOf(raisedWindowOf(overlay), overlay.level or 0, gap)
      assert(height > slotHeight, "an overlay lies below its slot, with a gap of " .. gap)
      for other in pairs(raisedAs) do
        local otherHeight = heightOf(other, 0, gap)
        assert(otherHeight < slotHeight or otherHeight > height,
          "an overlay lies over a window that covers the slot, with a gap of " .. gap)
      end
    end
  end

  -- The game's bag windows and item buttons. What the test knows about them is kept outside of them.

  local windows, buttons, freeButtons = {}, {}, {}

  for index = COMBINED, KEYRING_WINDOW do
    local state = { buttons = {} }
    function state.isVisible()
      return state.isOpen and not state.isBelowHiddenFrame and uiParent:IsVisible() or false
    end
    state.window = strict("bag window", {
      IsVisible = state.isVisible,
      GetID = function() return state.id end,
      GetLeft = function() return 1000 end,
      GetTop = function() return 500 end,
      GetRight = function() return 1178 end,
      GetBottom = function() return 242 end,
      GetEffectiveScale = function() return 1 end,
      EnumerateValidItems = function()
        assert(state.isVisible(), "a bag window that is not visible was asked for its buttons")
        return ipairs(state.buttons)
      end,
    })
    windows[index] = state
  end

  local function newButton()
    local state = {}
    local button = strict("item button", {
      IsVisible = function() return state.owner ~= nil and state.owner.isVisible() end,
      GetLeft = function() return state.hasPlace and 1000 or nil end,
      GetFrameLevel = function() return state.level end,
      GetBagID = function() return state.bag end,
      GetID = function() return state.slot end,
    })
    buttons[button] = state
    return button
  end

  local function layOut()
    afterLayout()
    -- The next frame
    local dueTimers = timers
    timers = {}
    for _, timer in ipairs(dueTimers) do timer() end
  end

  local function takeButtons(owner)
    for _, button in ipairs(owner.buttons) do
      buttons[button].owner = nil
      table.insert(freeButtons, button)
    end
    owner.buttons = {}
  end

  -- Also for a window that is open already, which the game then fills anew.
  -- bagIDs: the bags in this window. options: isBelowHiddenFrame, and collapsed = a bag whose slots have no place.
  function game.open(index, bagIDs, options)
    local owner = windows[index]
    options = options or {}
    takeButtons(owner)
    owner.isOpen, owner.id, owner.isBelowHiddenFrame = true, bagIDs[1], options.isBelowHiddenFrame
    raise(owner.window)
    for _, bag in ipairs(bagIDs) do
      for slot = 1, #game.bags[bag] do
        local button = table.remove(freeButtons) or newButton()
        local state = buttons[button]
        state.owner, state.bag, state.slot, state.level = owner, bag, slot, SLOT_LEVEL + index
        state.hasPlace = bag ~= options.collapsed
        table.insert(owner.buttons, button)
      end
    end
    layOut()
  end

  function game.close(index)
    local owner = windows[index]
    owner.isOpen = false
    takeButtons(owner)
    layOut()
  end

  -- Another window of the game opens over everything that is open.
  function game.openAnotherWindow() raise(strict("window", {})) end
  function game.clickPanel()
    assert(game.BaggregatePanel.isToplevel, "a click on the panel does not raise it")
    raise(game.BaggregatePanel)
  end

  -- The shared tooltip

  local tip = { lines = {} }
  local gameTooltip = strict("GameTooltip", {
    SetOwner = function(_, owner, anchor)
      expectEqual("anchor of the tooltip", anchor, "ANCHOR_LEFT")
      tip.owner, tip.lines, tip.isShown = owner, {}, false
    end,
    IsOwned = function(_, frame) return tip.owner == frame end,
    Show = function() tip.isShown = true end,
    Hide = function() tip.owner, tip.isShown = nil, false end,
  })
  local function addLine(_, text) table.insert(tip.lines, text) end

  function game.tooltip()
    return tip.isShown and table.concat(tip.lines, ": ") or nil
  end

  function game.pointAtBagItem(text)
    game.pointAt(nil)
    tip.owner, tip.lines, tip.isShown = windows[COMBINED].buttons[1], { text }, true
  end

  -- The mouse and the bags

  function game.reportEnter(name)
    local row = rowOf(name)
    row.scripts.OnEnter(row)
  end

  -- name: the quality of the row, or nil for a place outside the panel.
  function game.pointAt(name)
    if focus then focus.scripts.OnLeave(focus) end
    mouseOver, vanished = name and rowOf(name), nil
    focus = mouseOver
    if name then game.reportEnter(name) end
  end

  -- Points at a window that covers the row and shows a tooltip of its own.
  function game.pointAtWindowAbove(name, text)
    game.pointAt(nil)
    mouseOver = rowOf(name)
    tip.owner, tip.lines, tip.isShown = {}, { text }, true
  end

  -- The player takes the panel where the mouse is, and it stays there: a row under the mouse goes along.
  function game.pickUp() game.BaggregatePanel.scripts.OnDragStart(game.BaggregatePanel, "LeftButton") end
  function game.letGo() game.BaggregatePanel.scripts.OnDragStop(game.BaggregatePanel) end

  -- Changes the bags. rowUnderMouse: the row that takes the place of the one pointed at.
  function game.change(changedBags, rowUnderMouse)
    for bag, letters in pairs(changedBags) do game.bags[bag] = letters end
    if rowUnderMouse then mouseOver, vanished = rowOf(rowUnderMouse), mouseOver end
    onItems(game.list())
  end

  -- Like Bags.lua, this leaves out the keyring.
  function game.list()
    local list = {}
    for bag = 0, LAST_BAG do
      for slot = 1, #(game.bags[bag] or "") do
        local item = ITEMS[game.bags[bag]:sub(slot, slot)]
        if item then
          table.insert(list, { bag = bag, slot = slot, quality = item.quality, count = item.count, price = item.price })
        end
      end
    end
    return list
  end

  -- What lies over the slots

  -- "*" for the glow, "+" for two of them, "#" for the white frame and "." for the dark layer. The glow must have the
  -- color of the item below it.
  local function lookOf(overlay)
    local slot = buttons[overlay.covers]
    local item = ITEMS[game.bags[slot.bag]:sub(slot.slot, slot.slot)]
    local looks = {}
    for _, texture in ipairs(created) do
      if texture.parent == overlay and texture.shown then
        if texture.color then
          expectEqual("color of the dark layer", texture.color, DARK_COLOR)
          expectDarkPlace("in the bags", overlay, GLOW_SIZE)
          table.insert(looks, ".")
        elseif texture.file then
          expectEqual("picture of the frame", texture.file, WHITE_FRAME)
          expectEqual("the frame covers the slot", texture.covers, overlay)
          expectEqual("the frame is tinted", texture.isTinted, nil)
          table.insert(looks, "#")
        else
          expectEqual("atlas of the glow", texture.atlas, item and GLOWS[item.quality] or WHITE_GLOW)
          expectEqual("blend mode of the glow", texture.blendMode, "ADD")
          expectEqual("place of the glow", texture.points.CENTER.relativeTo, overlay)
          expectEqual("width of the glow", texture.width, GLOW_SIZE)
          expectEqual("height of the glow", texture.height, GLOW_SIZE)
          expectEqual("the glow is tinted", texture.isTinted, nil)
          table.insert(looks, "*")
        end
      end
    end
    local all = table.concat(looks):gsub("^%*%*$", "+")
    if all == "" and game.savedLook() == "dark" then return "_" end -- nothing covers the item
    assert(#all == 1, "an overlay shows nothing, or parts of two looks at once: " .. all)
    return all
  end

  -- Returns how many overlays exist and how many are shown, also while the interface is hidden.
  function game.countOverlays()
    local all, shown = 0, 0
    for _, object in ipairs(created) do
      if buttons[object.covers] then
        all = all + 1
        shown = shown + (object.shown and 1 or 0)
      end
    end
    return all .. " " .. shown
  end

  -- The open bags as "bag:slots", with one character per slot: "_" looks as always, for the others see lookOf.
  function game.look()
    local lookByButton = {}
    for _, object in ipairs(created) do
      local button = object.covers
      if buttons[button] and object:IsVisible() then
        assert(button.IsVisible(), "an overlay was left over a slot that is no longer open")
        assert(not lookByButton[button], "two overlays lie over one slot")
        local slot = buttons[button]
        expectRightAbove(object, slot.owner.window, slot.level)
        expectEqual("parent of the overlay", object.parent, slot.owner.window)
        expectEqual("strata of its own", object.strata, nil) -- it has that of the bag window
        expectEqual("level of the overlay", object.level, slot.level + RAISE)
        expectEqual("the overlay takes the mouse", object.takesMouse, nil)
        -- What the controller navigation could go to: Blizzard_GamepadSmartNavigation/Utility.lua:263-278
        expectEqual("kind of the overlay", object.frameType, "Frame")
        expectEqual("a script of the overlay", next(object.scripts), nil)
        lookByButton[button] = lookOf(object)
      end
    end
    local texts, lastBag = {}, nil
    for index = COMBINED, KEYRING_WINDOW do
      for _, button in ipairs(windows[index].buttons) do
        local bag = buttons[button].bag
        if bag ~= lastBag then
          table.insert(texts, (lastBag and " " or "") .. bag .. ":")
          lastBag = bag
        end
        table.insert(texts, lookByButton[button] or "_")
      end
    end
    return table.concat(texts)
  end

  -- Everything that reacts to being pointed at, by the texts in it.
  function game.pointable()
    local names = {}
    for _, object in ipairs(created) do
      if object.scripts.OnEnter or object.scripts.OnLeave then
        for _, text in ipairs(created) do
          if text.parent == object and text.text and text.text ~= "" then table.insert(names, text.text) end
        end
      end
    end
    return table.concat(names, " ")
  end

  -- The rows with a light strip, and the parts of the bar that are brighter than the others. Both by quality.
  function game.lit()
    local lit, bars, isAnyDark = {}, {}, false
    for quality = 0, 5 do
      for _, object in ipairs(created) do
        if object.parent == rowOf(QUALITY_NAMES[quality]) and object.atlas and object.atlas:find("mouseover%-middle$")
          and object.alpha > 0 then
          table.insert(lit, "row " .. QUALITY_NAMES[quality])
        end
      end
    end
    for _, object in ipairs(created) do
      if object.edge then table.insert(bars, object) end -- from Poor upward
    end
    for _, bar in ipairs(bars) do isAnyDark = isAnyDark or bar.brightness < 1 end
    for index, bar in ipairs(bars) do
      if isAnyDark and bar.brightness == 1 then table.insert(lit, "bar " .. QUALITY_NAMES[index - 1]) end
    end
    return table.concat(lit, ", ")
  end

  -- Loading

  local function doNothing() end
  local color = { r = 1, g = 1, b = 1 }
  local slashCommands = {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, table = table, math = math,
    -- The game's controller navigation hooks this and looks for the buttons of an open window anew when a frame is
    -- created in it: Blizzard_GamepadSmartNavigation/SmartNavigation.lua:260, 1799. It refuses that in a fight.
    CreateFrame = function(frameType, name, parent, template)
      for index = COMBINED, KEYRING_WINDOW do
        assert(parent ~= windows[index].window, "a frame was created inside a bag window")
      end
      assert(not buttons[parent], "a frame was created inside an item button")
      local frame = createFrame(frameType, name, parent, template)
      frame.frameType = frameType
      return frame
    end,
    UIParent = uiParent,
    UISpecialFrames = {},
    SlashCmdList = slashCommands,
    ContainerFrameCombinedBags = windows[COMBINED].window,
    NUM_CONTAINER_FRAMES = KEYRING_WINDOW,
    BankFrame = strict("BankFrame", { IsVisible = function() return false end }),
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    C_Timer = {
      After = function(_, callback) table.insert(timers, callback) end,
      NewTicker = function() return { Cancel = doNothing } end,
    },
    SetCursor = doNothing,
    GameTooltip = gameTooltip, GameTooltip_SetTitle = addLine, GameTooltip_AddNormalLine = addLine,
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 },
      BagIndex = { Keyring = KEYRING },
      StatusBarInterpolation = { ExponentialEaseOut = 1 },
    }),
    ColorManager = {
      GetColorDataForItemQuality = function() return color end,
      GetAtlasDataForNewItemQuality = function(quality) return GLOWS[quality] end,
    },
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return 1 end }),
    GetFontInfo = getFontInfo,
    EventRegistry = { RegisterCallback = doNothing, TriggerEvent = doNothing },
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    AnchorUtil = { CreateAnchor = doNothing },
    NineSliceUtil = {
      UpdateCornerCropping = doNothing, ApplyIdenticalCornersLayout = standIns.applyIdenticalCorners,
    },
    DropdownButtonMixin = { Event = {} },
    NORMAL_FONT_COLOR = color, HIGHLIGHT_FONT_COLOR = color, DISABLED_FONT_COLOR = color,
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = function() return "" end,
    FILTER = "Filter", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = "Retrieving item information",
    BONUS_ROLL_REWARD_MONEY = "Gold", XP = "XP",
    hooksecurefunc = function(name, func)
      expectEqual("the only hooked function", name, "UpdateContainerFrameAnchors")
      afterLayout = func
    end,
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for index = 1, KEYRING_WINDOW do globals["ContainerFrame" .. index] = windows[index].window end
  local writable = standIns.newWritable(standIns.readToc())
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  local environment = strict("_G", globals, writable)
  globals._G = environment
  globals.BaggregateDB = { highlight = look }

  local ns = {
    startBagWatch = function(_, callback)
      onItems = callback
      callback(game.list())
    end,
    stopBagWatch = function() onItems = nil end,
  }
  game.ns = ns
  assert(loadfile("Summary.lua"))("Baggregate", ns)
  setfenv(assert(loadfile("UI.lua")), environment)("Baggregate", ns)
  setfenv(assert(loadfile("Highlight.lua")), environment)("Baggregate", ns)
  for index = 1, #created do
    local frame = created[index]
    if frame.events.ADDON_LOADED then frame.scripts.OnEvent(frame, "ADDON_LOADED", "Baggregate") end
  end
  -- What the options page does with the look. nil for the glow.
  function game.choose(word) globals.BaggregateDB.highlight = word end
  function game.savedLook() return globals.BaggregateDB.highlight end
  function game.typeCommand() slashCommands.BAGGREGATE("") end
  function game.hideInterface() uiParent:Hide() end
  function game.showInterface()
    uiParent:Show()
    layOut()
  end
  return game
end

local function expect(name, game, look, tooltip)
  expectEqual(name .. ", slots", game.look(), look)
  expectEqual(name .. ", tooltip", game.tooltip(), tooltip)
end

-- Highlight the counted items

do
  local game = newGame({ [0] = "cucccccpp-ccccuc", [1] = "ccu-cc---" })
  game.open(COMBINED, { 0, 1 })
  expect("before pointing", game, "0:________________ 1:_________")
  expectEqual("no overlay before the first pointing", game.countOverlays(), "0 0")
  game.pointAt("Uncommon")
  expect("combined bags", game, "0:.*............*. 1:..*......")
  expectEqual("one overlay per slot", game.countOverlays(), "25 25")
  game.change({})
  game.pointAt("Common")
  expectEqual("overlays are reused", game.countOverlays(), "25 25")
end

do
  local game = newGame({ [KEYRING] = "kk", [0] = "cu-", [1] = "uc", [2] = "p-u", [5] = "uc" })
  game.open(1, { 0 })
  game.open(2, { 1 })
  game.open(3, { 2 })
  game.open(REAGENT_WINDOW, { 5 })
  game.open(KEYRING_WINDOW, { KEYRING })
  game.pointAt("Uncommon")
  expect("separate bags, reagent bag and keyring", game, "0:.*. 1:*. 2:..* 5:*. -1:..")
end

do
  local game = newGame({ [0] = "ch-" })
  game.open(COMBINED, { 0 })
  game.pointAt("Common")
  expect("same quality without a vendor price", game, "0:*..")
end

do
  local game = newGame({ [0] = "pcu" })
  game.open(COMBINED, { 0 })
  expectEqual("pointing at the total: only the rows react", game.pointable(), table.concat(QUALITY_NAMES, " ", 0, 5))
  game.change({})
  expect("a redraw while no row is pointed at", game, "0:___")
end

do
  local game = newGame({ [0] = "u-" })
  game.open(COMBINED, { 0 })
  game.pointAt("Uncommon")
  game.change({ [0] = "tu" })
  game.pointAt("WoW Token")
  expect("a quality for which the game names no glow, in a slot that glowed green", game, "0:*.")
end

-- The looks. Pointed at are Common and then Uncommon, in the bag "cu-c" beside a closed one with a Common item.

local LOOKS = {
  glow = { nil, "0:*..*", "0:.*.." }, strong = { "strong", "0:+..+", "0:.+.." },
  frame = { "frame", "0:#..#", "0:.#.." }, dark = { "dark", "0:_.._", "0:._.." }, off = { "off", "0:____", "0:____" },
}
local function newLooks(word)
  local game = newGame({ [0] = "cu-c", [1] = "c" }, word)
  game.open(1, { 0 })
  return game
end
-- case: one of LOOKS, or one that looks like it.
local function expectLook(name, game, case)
  local isOff = case[1] == "off"
  game.pointAt("Common")
  expect(name .. ", Common", game, case[2], not isOff and "Common: 1 item is in a closed bag." or nil)
  expectEqual(name .. ", Common is lit", game.lit(), "row Common, bar Common")
  game.pointAt("Uncommon")
  expect(name .. ", Uncommon", game, case[3])
  expectEqual(name .. ", Uncommon is lit", game.lit(), "row Uncommon, bar Uncommon")
  if isOff then expectEqual(name .. ", overlays in sight", game.countOverlays():match("%d+$"), "0") end
  game.pointAt(nil)
  expect(name .. ", nothing", game, "0:____")
  expectEqual(name .. ", nothing is lit", game.lit(), "")
end

for name, case in pairs(LOOKS) do
  expectLook("saved: " .. name, newLooks(case[1]), case)
end
for _, word in ipairs({ "glow", "sparkle", "", 5, true }) do
  local game = newLooks(word)
  expectLook("a look that nobody knows: " .. tostring(word), game, LOOKS.glow)
  expectEqual("still saved: " .. tostring(word), game.savedLook(), word)
end

-- From each look to each other, on the same overlays
for before, from in pairs(LOOKS) do
  for after, to in pairs(LOOKS) do
    local name = ("from %s to %s"):format(before, after)
    local game = newLooks(from[1])
    game.pointAt("Common")
    expectEqual(name .. ", before", game.look(), from[2])
    game.choose(to[1])
    expectLook(name, game, to)
    game.choose(from[1])
    expectLook(name .. " and back", game, from)
    local isAlwaysOff = before == "off" and after == "off"
    expectEqual(name .. ", number of overlays", game.countOverlays(), isAlwaysOff and "0 0" or "4 0")

    game.pointAt("Uncommon")
    game.choose(to[1])
    game.change({}) -- draws anew under the mouse
    expectEqual(name .. ", while pointing", game.look(), to[3])
  end
end

do -- Off, with nothing in sight
  local game = newGame({ [0] = "cc" }, "off")
  game.typeCommand()
  game.pointAt("Common")
  expect("Off without a bag window", game, "")
  expectEqual("Off without a bag window, lit", game.lit(), "row Common, bar Common")
  game.choose(nil)
  game.change({})
  expect("the glow again without a bag window", game, "", "Common: " .. ONLY_GAME_WINDOWS)
end

-- Items of several qualities at once, handed to ns.highlight itself. What each slot shows is checked in lookOf: the
-- glow has to be the one of the item below it.

-- Returns the items of the bags that have one of these letters.
local function pick(game, letters)
  local items = {}
  for _, item in ipairs(game.list()) do
    if letters:find(game.bags[item.bag]:sub(item.slot, item.slot), 1, true) then table.insert(items, item) end
  end
  return items
end

-- Returns what ns.highlight returns, as one text.
local function highlight(game, letters)
  game.ns.clearHighlight()
  local missing, isAnyWindowOpen = game.ns.highlight(pick(game, letters))
  return tostring(missing) .. " " .. tostring(isAnyWindowOpen)
end

do
  local game = newGame({ [0] = "cu-rhp", [1] = "ur", [2] = "c" })
  game.open(1, { 0 })
  game.open(2, { 1 })
  expectEqual("white, green and blue at once, returned", highlight(game, "cur"), "1 true")
  expect("white, green and blue at once", game, "0:**.*.. 1:**") -- and no tooltip, that is up to the caller
  expectEqual("all of them in open bags, returned", highlight(game, "urh"), "0 true")
  expect("without a vendor price, and another item in each slot before", game, "0:.*.**. 1:**")
  game.change({ [0] = "rcuu-c" })
  expectEqual("other items in the same slots, returned", highlight(game, "cur"), "1 true")
  expect("other items in the same slots", game, "0:****.* 1:**")
  game.choose("strong")
  highlight(game, "cur")
  expect("two glows of the same color", game, "0:++++.+ 1:++")
  game.close(2)
  expectEqual("a bag closed, returned", highlight(game, "cur"), "3 true")
  expect("a bag closed", game, "0:++++.+")
  game.ns.clearHighlight()
  expect("cleared", game, "0:______")
  expectEqual("cleared, overlays in sight", game.countOverlays(), "8 0")
  game.choose("off")
  expectEqual("Off, returned", highlight(game, "cur"), "nil nil")
  expect("Off", game, "0:______")
  game.choose(nil)
  game.close(1)
  expectEqual("without a bag window, returned", highlight(game, "cur"), "8 false")
end

do -- an overlay that lies elsewhere, as those of the preview will
  local game = newLooks()
  local overlay = game.ns.createOverlay(game.BaggregatePanel)
  game.pointAt("Common")
  for _, name in ipairs({ "glow", "off", "strong", "off", "dark", "frame" }) do
    game.choose(LOOKS[name][1])
    game.ns.drawOverlay(overlay, 1, true)
    expectEqual("elsewhere, shown with " .. name, overlay:IsShown(), name ~= "off")
  end
  game.pointAt(nil)
  expectEqual("elsewhere, after pointing at a row", overlay:IsShown(), true)
  expectEqual("parent of an overlay elsewhere", overlay.parent, game.BaggregatePanel)
  game.ns.drawOverlay(overlay, nil, false)
  expectEqual("elsewhere, a slot that does not count", overlay.dark:IsShown() and not overlay.frame:IsShown(), true)
end

-- The dark layer in every look, also when the overlay had another size before
for name, case in pairs(LOOKS) do
  local game = newLooks(case[1])
  local overlay = game.ns.createOverlay(game.BaggregatePanel)
  for _, size in ipairs({ 50, SLOT_SIZE }) do
    overlay:SetSize(size, size)
    game.ns.drawOverlay(overlay, nil, false)
    expectDarkPlace(("%s, slot of %d"):format(name, size), overlay, size * (39 / 37))
  end
end

-- Highlight ends

do
  local game = newGame({ [0] = "pcu-", [1] = "cc" })
  game.open(1, { 0 })
  game.pointAt("Uncommon")
  expect("before moving to another row", game, "0:..*.")
  game.pointAt("Common")
  expect("moving to another row", game, "0:.*..", "Common: 2 items are in closed bags.")
  game.pointAt(nil)
  expect("leaving the row", game, "0:____")
  expectEqual("no overlay is left after leaving the row", game.countOverlays(), "4 0")
end

do
  local game = newGame({ [0] = "cu", [1] = "cc", [2] = "c" })
  game.open(1, { 0 })
  game.open(2, { 1 })
  game.pointAt("Common")
  expect("before closing the bags", game, "0:*. 1:**", "Common: 1 item is in a closed bag.")
  game.close(1)
  expect("the first bag closes", game, "1:**", "Common: 2 items are in closed bags.")
  expectEqual("the overlays that are left over are hidden", game.countOverlays(), "4 2")
  game.close(2)
  expect("closing the bags with the keyboard", game, "")
  expectEqual("no overlay is left when the bags have closed", game.countOverlays(), "4 0")
  game.pointAt(nil)
  game.open(1, { 0 })
  expect("opening the bags again away from the row", game, "0:__")
end

-- The panel disappears while the bags stay open. Escape calls its Hide.
for name, disappear in pairs({
  ["the command"] = function(game) game.typeCommand() end,
  ["Escape"] = function(game) game.BaggregatePanel:Hide() end,
  ["hiding the interface"] = function(game) game.hideInterface() end,
}) do
  local game = newGame({ [0] = "cu-" })
  game.open(COMBINED, { 0 })
  game.pointAt("Common")
  expect("before " .. name, game, "0:*..")
  disappear(game)
  expectEqual("no overlay is left after " .. name, game.countOverlays(), "3 0")
  game.reportEnter("Common")
  expectEqual("the row is reported as pointed at after " .. name, game.countOverlays(), "3 0")
end

-- No overlay comes back with the window it hangs on

do
  local game = newGame({ [0] = "cu", [1] = "cc" })
  game.open(1, { 0 })
  game.open(2, { 1 })
  game.pointAt("Common")
  game.pointAt(nil)
  game.close(1)
  game.open(1, { 0 })
  expect("a bag closed and opened again away from the row", game, "0:__ 1:__")
  game.pointAt("Common")
  game.close(2)
  game.open(2, { 1 })
  expect("a bag closed and opened again while pointing", game, "0:*. 1:**")
  expectEqual("overlays for a bag closed and opened again", game.countOverlays(), "4 4")
end

for name, isPointed in pairs({ ["on the row"] = true, ["beside the rows"] = false }) do
  local game = newGame({ [0] = "cu-" })
  game.open(COMBINED, { 0 })
  game.pointAt("Common")
  game.hideInterface()
  if not isPointed then game.pointAt(nil) end
  game.showInterface()
  expect("the interface comes back with the mouse " .. name, game, isPointed and "0:*.." or "0:___")
end

do -- the player closes the panel, and the bags after it
  local game = newGame({ [0] = "cu" })
  game.open(COMBINED, { 0 })
  game.pointAt("Common")
  game.typeCommand()
  game.pointAt(nil)
  game.close(COMBINED)
  game.open(COMBINED, { 0 })
  expect("the bags open again after the panel was closed", game, "0:__")
end

-- What lies on the bags stays on top of the overlays

do
  local game = newGame({ [0] = "cu", [1] = "uc" })
  game.open(1, { 0 })
  game.openAnotherWindow()
  game.pointAt("Common")
  expect("a window lies on the bag", game, "0:*.", "Common: 1 item is in a closed bag.")
  game.clickPanel()
  expect("a click on the panel, a window lies on the bag", game, "0:*.", "Common: 1 item is in a closed bag.")
  game.pointAt("Uncommon")
  expect("another row after the click", game, "0:.*", "Uncommon: 1 item is in a closed bag.")
  game.open(2, { 1 })
  expect("a bag opens over the window", game, "0:.* 1:*.")
  game.close(1)
  expect("the bag below the window closes", game, "1:*.", "Uncommon: 1 item is in a closed bag.")
end

-- The panel is dragged by a row
do
  local game = newGame({ [0] = "cuc", [1] = "c" })
  game.open(1, { 0 })
  game.pointAt("Common")
  expect("before the drag", game, "0:*.*", "Common: 1 item is in a closed bag.")
  game.pickUp()
  expect("picked up by a row", game, "0:___")
  game.reportEnter("Uncommon")
  game.change({ [0] = "cuu" })
  expect("rows under the mouse during the drag", game, "0:___")
  game.open(2, { 1 })
  expect("a bag opens during the drag", game, "0:___ 1:_")
  game.letGo()
  expect("let go with the mouse on the row", game, "0:*.. 1:*")
  game.pickUp()
  game.pointAt(nil)
  game.letGo()
  expect("let go with the mouse beside the rows", game, "0:___ 1:_")
end

-- Items that cannot be shown

do
  local game = newGame({ [0] = "cc-c", [1] = "cuc" })
  game.open(1, { 0 })
  game.pointAt("Common")
  expect("two items in a closed bag", game, "0:**.*", "Common: 2 items are in closed bags.")
  game.pointAt("Uncommon")
  expect("one item in a closed bag", game, "0:....", "Uncommon: 1 item is in a closed bag.")
  game.open(2, { 1 })
  game.pointAt("Common")
  expect("everything is visible", game, "0:**.* 1:*.*")
end

do
  local game = newGame({ [KEYRING] = "k-", [0] = "ccu" })
  game.open(KEYRING_WINDOW, { KEYRING })
  expectEqual("the keyring alone does not open the panel", game.BaggregatePanel:IsShown(), false)
  game.typeCommand()
  game.pointAt("Common")
  expect("only the keyring is open", game, "-1:..", "Common: 2 items are in closed bags.")
end

do
  local game = newGame({ [0] = "cu", [1] = "cuc" })
  game.open(COMBINED, { 0, 1 }, { collapsed = 1 })
  game.pointAt("Common")
  expect("buttons without a place", game, "0:*. 1:___", "Common: 2 items are in closed bags.")
  game.open(COMBINED, { 0, 1 })
  expect("the bag is no longer collapsed", game, "0:*. 1:*.*")
  game.open(COMBINED, { 0, 1 }, { collapsed = 0 })
  expect("another bag is collapsed while pointing", game, "0:__ 1:*.*", "Common: 1 item is in a closed bag.")
  expectEqual("overlays while a bag is collapsed", game.countOverlays(), "5 3")
end

do
  local game = newGame({ [0] = "cu" })
  game.typeCommand()
  game.pointAt("Common")
  expect("no bag window is open", game, "", "Common: " .. ONLY_GAME_WINDOWS)
  game.open(COMBINED, { 0 }, { isBelowHiddenFrame = true })
  expect("replacement bag addon, its bags open while pointing", game, "0:__", "Common: " .. ONLY_GAME_WINDOWS)
  game.pointAt("Uncommon")
  expect("replacement bag addon", game, "0:__", "Uncommon: " .. ONLY_GAME_WINDOWS)
end

-- Highlight follows the bags

do
  local game = newGame({ [0] = "c-u-" })
  game.open(COMBINED, { 0 })
  game.pointAt("Common")
  expect("before the item is moved", game, "0:*...")
  game.change({ [0] = "--uc" })
  expect("item moved", game, "0:...*")
end

do
  local game = newGame({ [0] = "cu", [1] = "ccp" })
  game.open(1, { 0 })
  game.pointAt("Common")
  expect("before the bag is opened", game, "0:*.", "Common: 2 items are in closed bags.")
  game.open(2, { 1 })
  expect("bag opened", game, "0:*. 1:**.")
end

do
  local game = newGame({ [0] = "cucc" })
  game.open(1, { 0 })
  game.pointAt("Common")
  expect("before the bag is swapped for a smaller one", game, "0:*.**")
  game.change({ [0] = "uc" })
  game.open(1, { 0 })
  expect("slots go away while pointing", game, "0:.*")
  expectEqual("overlays after slots went away", game.countOverlays(), "4 2")
end

do
  local game = newGame({ [0] = "pc", [1] = "p" })
  game.open(1, { 0 })
  game.pointAt("Poor")
  expect("before the row disappears", game, "0:*.", "Poor: 1 item is in a closed bag.")
  game.change({ [0] = "-c", [1] = "-" })
  expect("row disappears, no other row under the mouse", game, "0:__")
  game.reportEnter("Poor")
  expect("the row is reported as pointed at after it has disappeared", game, "0:__")
end

do
  local game = newGame({ [0] = "pc" })
  game.open(COMBINED, { 0 })
  game.pointAt("Poor")
  game.change({ [0] = "-c" }, "Common")
  expect("row disappears, another row under the mouse", game, "0:.*")
end

-- A window covers the row

do
  local game = newGame({ [0] = "cu-", [1] = "cc", [2] = "c" })
  game.open(1, { 0 })
  game.pointAtWindowAbove("Common", "Copper Bracers")
  game.change({ [0] = "cuc" })
  expect("a window covers the row, the bags change", game, "0:___", "Copper Bracers")
  game.open(2, { 1 })
  expect("a window covers the row, a bag opens", game, "0:___ 1:__", "Copper Bracers")
end

-- Items stay usable

do
  local game = newGame({ [0] = "cu", [5] = "c" })
  game.open(COMBINED, { 0 })
  game.pointAt("Common")
  game.pointAtBagItem("Linen Cloth")
  game.change({ [0] = "cc" })
  expect("the tooltip of a bag item stays when the panel redraws", game, "0:__", "Linen Cloth")
  game.open(REAGENT_WINDOW, { 5 })
  expect("the tooltip of a bag item stays when a bag opens", game, "0:__ 5:_", "Linen Cloth")
end

print("highlight_test: ok")

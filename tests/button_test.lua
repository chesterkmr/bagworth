-- Run from the repo root: luajit tests/button_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions, opens and closes the
-- game's bag windows, clicks the button in their title bar and points at it, and looks at what it shows and says, what
-- it covers, and what becomes of the price row. The stand-ins stop the test at any global name they do not have, and
-- when the addon writes into a window of the game or calls something there.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

-- The game's bag windows in the order in which it lays them out, with their usual places at the right edge of a screen
-- of 1365 by 768. Edges from the lower left corner of the screen.
local COMBINED, BACKPACK, BAG_2, BAG_3, KEYRING = "combined bags", "backpack", "bag 2", "bag 3", "keyring"
local WINDOWS = {
  { name = COMBINED, bag = 0, left = 925, right = 1355, top = 645, bottom = 85 },
  { name = BACKPACK, bag = 0, left = 1177, right = 1355, top = 343, bottom = 85 },
  { name = BAG_2, bag = 1, left = 1177, right = 1355, top = 609, bottom = 351 },
  { name = BAG_3, bag = 2, left = 989, right = 1167, top = 343, bottom = 85 },
  { name = KEYRING, bag = -1, left = 989, right = 1167, top = 609, bottom = 351 },
}
local WITH_BUTTON = { COMBINED, BACKPACK }

-- How far a window lies above all others once the game has raised it. That is not known, so what lies over what has to
-- be right with a small and with a large gap. Inside a window the border has level 500, title and X have 510:
-- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:381, 600, 134. The button may be one above them.
local GAPS, TITLE_LEVEL, HIGHEST_LEVEL = { 1, 100000 }, 510, 511

local ART = "Interface\\Buttons\\UI-Panel-Button-"
local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
local LOOKS = { ["Up 0 0"] = "off", ["Down 0 -1"] = "held", ["Down 0 -1 frame"] = "on" } -- by art, coin and gold frame
local BOTH_OFF, BOTH_ON = "off off", "on on" -- of the two buttons, from game.looks

local SHOWS = "TOPRIGHT at BOTTOMLEFT 0 -4 Sell Price\nThe vendor price of the items in your bags. (gold)\n"
  .. "<Click to show> (green)"
local HIDES = "TOPRIGHT at BOTTOMLEFT 0 -4 Sell Price\n<Click to hide> (green)"

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- Logs in, with every bag closed. case, each left out for the usual:
-- opensWithBags: the saved option. areTrackersOff: whether the player has switched both off.
-- isInFight: whether the files load in a fight, as after a /reload in one.
-- hasBagAddon: whether another addon keeps the game's bag windows below a hidden frame.
-- Three things about the client that are not known, so both ways have to be right: clicksFirst: whether OnClick comes
-- before OnMouseUp. laysOutFirst: whether the combined window lays out the bags before the OnShow of what hangs on it.
-- isRowFirst: whether Escape closes the row before the bags.
local function newGame(case)
  case = case or {}
  local game = { sounds = {} }
  local after, nextFrame = standIns.newAfter(function() return 1000 end)
  local callbacks = {}
  local hook, runHooks = standIns.newHooks()
  local function afterLayout() runHooks("UpdateContainerFrameAnchors") end

  -- Our own frames

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(1365, 768)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)
  local getFontInfo = standIns.addFonts(Own, FONT_HEIGHTS)
  local createTexture = Own.CreateTexture
  function Own:CreateTexture(_, layer, _, subLevel)
    local texture = createTexture(self)
    texture.layer, texture.subLevel = layer, subLevel or 0
    return texture
  end
  function Own:SetAtlas(atlas) self.atlas = atlas end
  function Own:SetTexCoord(...) self.crop = table.concat({ ... }, " ") end
  function Own:SetBlendMode(mode) self.blendMode = mode end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetHitRectInsets(...) self.insets = table.concat({ ... }, " ") end

  -- The windows of the game. What the test knows about them is kept outside of them.

  local windows, isOpen = {}, {}
  local raisedAs, raiseCount = {}, 0 -- [window] = which raise was its last, counted over all windows
  for _, place in ipairs(WINDOWS) do
    local name = place.name
    windows[name] = standIns.newBagWindow(name, {
      IsVisible = function() return isOpen[name] and not case.hasBagAddon and uiParent:IsShown() or false end,
      GetID = function() return place.bag end,
      GetLeft = function() return place.left end, GetRight = function() return place.right end,
      GetTop = function() return place.top end, GetBottom = function() return place.bottom end,
      GetEffectiveScale = function() return 1 end,
      EnumerateValidItems = function() return ipairs({}) end, -- without slots, which only the signs would ask about
    })
  end
  local function raise(window)
    raiseCount = raiseCount + 1
    raisedAs[window] = raiseCount
  end

  local function doNothing() end
  local color = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(color)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    ContainerFrameCombinedBags = windows[COMBINED], ContainerFrame1 = windows[BACKPACK],
    ContainerFrame2 = windows[BAG_2], ContainerFrame3 = windows[BAG_3], ContainerFrame4 = windows[KEYRING],
    NUM_CONTAINER_FRAMES = 4,
    BankFrame = strict("BankFrame", { IsVisible = function() return false end }),
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    hooksecurefunc = hook, GetTime = function() return 1000 end,
    C_Timer = { After = after },
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func
      end,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      AddOnRestrictionType = { Combat = 0 },
      ItemClass = { Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    C_Item = strict("C_Item", { GetItemClassInfo = standIns.getItemClassInfo }),
    SELL_PRICE = "Sell Price",

    -- Only for the price row and our other windows
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return 1 end }), GetFontInfo = getFontInfo,
    ColorManager = { GetColorDataForItemQuality = function() return color end },
    NORMAL_FONT_COLOR = color,
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    GetMoneyString = function(copper) return copper .. "c" end, COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total",
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  for _, values in ipairs({
    standIns.newHistoryGlobals(createFrame, game), standIns.newOptionsGlobals(game, createFrame, uiParent),
    standIns.newButtonGlobals(game), standIns.newXPGlobals(), tooltipGlobals, standIns.texts.English,
    (standIns.newSignGlobals()), (standIns.newRowGlobals(game, createFrame, uiParent)),
  }) do
    for name, value in pairs(values) do globals[name] = value end
  end
  game.options.isInFight = case.isInFight or false

  -- Loading

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = {
    startBagWatch = function(_, callback) callback({}) end, stopBagWatch = doNothing, getVendorPrice = doNothing,
  }
  standIns.loadFiles(game, toc, environment, ns, "Bags.lua")
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  globals.BaggregateDB = { opensWithBags = case.opensWithBags }
  globals.BaggregateCharacterDB = case.areTrackersOff
    and { trackerWindow = { isOff = true }, xpWindow = { isOff = true } } or {}
  for _, event in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD" }) do
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then
        frame.scripts.OnEvent(frame, event, event == "ADDON_LOADED" and "Baggregate" or false, true)
      end
    end
  end
  local row = game.BaggregatePriceRow

  -- The buttons: [name of the window] = button. Whatever else the addon puts there stops the test.
  local buttons = {}
  for _, object in ipairs(created) do
    for name, window in pairs(windows) do
      if object.parent == window then
        assert(not buttons[name] and object.frameType == "Button", "more than a button in the " .. name)
        buttons[name] = object
      end
    end
  end
  for _, name in ipairs(WITH_BUTTON) do assert(buttons[name], "no button in the " .. name) end
  game.buttons = buttons

  -- The bags

  -- What hangs on a window appears and disappears with it. While the interface is hidden, nothing does.
  local function setOpen(name, opens, betweenBoth)
    local window = windows[name]
    local wasVisible = window:IsVisible()
    isOpen[name] = opens
    if betweenBoth then betweenBoth() end
    if window:IsVisible() == wasVisible then return end
    for index = 1, #created do
      local object = created[index]
      local handler = object.parent == window and object.shown and object.scripts[opens and "OnShow" or "OnHide"]
      if handler then handler(object) end
    end
  end
  local act = {
    hide = function(name) setOpen(name, false) end,
    show = function(name) setOpen(name, true, name == COMBINED and case.laysOutFirst and afterLayout) end,
    raise = function(name) raise(windows[name]) end,
    isCombined = function(name) return name == COMBINED end,
    layOut = function()
      if uiParent:IsShown() then afterLayout() end -- a window out of sight has no OnHide, where the game does this
    end,
    update = doNothing, -- only Bags.lua listens to BAG_UPDATE
  }
  -- Closes bags and opens bags in one go. The next frame has not begun afterwards.
  function game.reopen(closed, opened, isByEvents) standIns.reopenBags(act, closed, opened, isByEvents) end
  game.nextFrame = nextFrame
  function game.open(...)
    game.reopen({}, { ... })
    nextFrame()
  end
  function game.close(...)
    game.reopen({ ... }, {})
    nextFrame()
  end
  function game.openBags()
    local names = {}
    for _, place in ipairs(WINDOWS) do
      if isOpen[place.name] then table.insert(names, place.name) end
    end
    return table.concat(names, ", ")
  end
  function game.openAnotherWindow() raise(strict("window", {})) end -- of the game, over everything that is open

  -- The game's own key closes all bags first, but a movie, for example, hides the interface with the bags open. Which
  -- windows lay out then: Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:808, 811-838, 2860
  uiParent:SetScript("OnShow", function()
    globals.EventRegistry:TriggerEvent("UI.TopLevelParentShown")
    if isOpen[COMBINED] then afterLayout() end
  end)
  uiParent:SetScript("OnHide", function()
    for _, place in ipairs(WINDOWS) do
      if isOpen[place.name] then afterLayout() end
    end
  end)
  function game.showInterface(shown)
    uiParent:SetShown(shown)
    nextFrame()
  end

  -- The player

  local moveMouse = standIns.newMouse()
  function game.pointAt(name) moveMouse(name and buttons[name]) end -- nil for away from it
  -- mouseButton: "LeftButton" if left out
  function game.press(name, mouseButton)
    local button = buttons[name]
    assert(button:IsVisible(), "the button cannot be pressed")
    button.scripts.OnMouseDown(button, mouseButton or "LeftButton")
  end
  -- isBeside: whether the mouse is no longer on the button
  function game.letGo(name, mouseButton, isBeside)
    local button = buttons[name]
    mouseButton = mouseButton or "LeftButton"
    local taken = button.clicks or "LeftButtonUp" -- what a button takes unless it is told otherwise
    local function click()
      if not isBeside and (taken:find(mouseButton) or taken:find("Any")) then
        button.scripts.OnClick(button, mouseButton, false)
      end
    end
    if case.clicksFirst then click() end
    button.scripts.OnMouseUp(button, mouseButton, not isBeside)
    if not case.clicksFirst then click() end
  end
  function game.click(name, mouseButton)
    game.press(name, mouseButton)
    game.letGo(name, mouseButton)
  end
  function game.typeCommand() slashCommands.BAGGREGATE("") end
  function game.clickMinimap() environment[toc.entry.click]("Baggregate", "LeftButton") end
  function game.escape()
    local function closeRow()
      for _, name in ipairs(specialFrames) do game[name]:Hide() end
    end
    if case.isRowFirst then closeRow() end
    local open = {}
    for _, place in ipairs(WINDOWS) do
      if isOpen[place.name] then table.insert(open, place.name) end
    end
    game.reopen(open, {})
    if not case.isRowFirst then closeRow() end
    nextFrame()
  end

  -- What the player sees and hears

  function game.isRowOpen() return row:IsVisible() end
  function game.rowPlace() return ("%g %g"):format(row:GetLeft(), row:GetBottom()) end
  function game.takeSounds()
    local sounds = table.concat(game.sounds, " ")
    game.sounds = {}
    return sounds
  end
  game.tooltip, game.updateTooltip = tooltip.read, tooltip.update
  function game.saved()
    return standIns.listFields(globals.BaggregateDB) .. "; " .. standIns.listFields(globals.BaggregateCharacterDB)
  end

  -- "off", "held" or "on", also while the button is out of sight
  function game.lookOf(name)
    local art, coin, isFramed = {}, nil, false
    for _, object in ipairs(created) do
      if object.parent == buttons[name] and object.layer == "BACKGROUND" then
        table.insert(art, (object.file:gsub("^.*%-", "")))
      elseif object.parent == buttons[name] and object.layer == "ARTWORK" then
        coin = object.points.CENTER.x .. " " .. object.points.CENTER.y
      elseif object.parent == buttons[name] and object.layer == "OVERLAY" then
        isFramed = object.shown
      end
    end
    assert(#art == 3 and art[1] == art[2] and art[1] == art[3], "the pieces of the button do not match")
    local look = art[1] .. " " .. coin .. (isFramed and " frame" or "")
    return assert(LOOKS[look], "the button has no look of the build sheet: " .. look)
  end
  function game.looks() return game.lookOf(COMBINED) .. " " .. game.lookOf(BACKPACK) end

  -- The button lies over everything in its window, and under whatever covers that window.
  local function expectOnTop(name)
    local function heightOf(window, level, gap)
      return level + raisedAs[window] * (gap + HIGHEST_LEVEL) - HIGHEST_LEVEL
    end
    local window, button = windows[name], buttons[name]
    expectEqual("strata of its own", button.strata, nil) -- it has that of its window
    for _, gap in ipairs(GAPS) do
      local height = heightOf(button.parent, button.level or 0, gap)
      assert(height > heightOf(window, TITLE_LEVEL, gap), "the button lies below title and X of the " .. name)
      for other in pairs(raisedAs) do
        assert(raisedAs[other] <= raisedAs[window] or heightOf(other, 0, gap) > height,
          "the button lies over a window that covers the " .. name)
      end
    end
  end
  -- The row leaves the button free, and the X, which begins 3 above the window and is the last thing on the right.
  local function expectFree(name)
    if not row:IsVisible() then return end
    local left, _, top, bottom = edgesOf(buttons[name])
    local rowLeft, rowRight, rowTop, rowBottom = edgesOf(row)
    assert(rowRight <= left or rowLeft >= windows[name]:GetRight() or rowBottom >= top + 3 or rowTop <= bottom,
      "the price row covers the button or the X in the " .. name)
  end
  -- The windows with a button in sight, and how it looks
  function game.coins()
    local coins = {}
    for _, place in ipairs(WINDOWS) do
      local name = place.name
      if buttons[name] and buttons[name]:IsVisible() then
        expectOnTop(name)
        expectFree(name)
        table.insert(coins, name .. " " .. game.lookOf(name))
      end
    end
    return table.concat(coins, ", ")
  end

  -- Every part of the button from bottom to top: its layer, its place and size from the upper left corner, its picture
  -- with the part of it that is cut out, and what else the addon does to it
  function game.parts(name)
    local button = buttons[name]
    local buttonLeft, _, buttonTop = edgesOf(button)
    local parts = {}
    for _, object in ipairs(created) do
      if object.parent == button then
        local left, right, top, bottom = edgesOf(object)
        table.insert(parts, { order = LAYERS[object.layer] * 10000 + object.subLevel * 100 + left - buttonLeft,
          text = ("%s %g: %g %g %g %g %s"):format(object.layer, object.subLevel, left - buttonLeft, buttonTop - top,
            right - left, top - bottom, object.atlas or object.file) .. (object.crop and " " .. object.crop or "")
            .. (object.blendMode and " " .. object.blendMode or "") .. (object.alpha and " " .. object.alpha or "")
            .. (object.isTinted and " tinted" or "") .. (object.shown and "" or " hidden") })
      end
    end
    table.sort(parts, function(lower, upper) return lower.order < upper.order end)
    local texts = {}
    for index, part in ipairs(parts) do texts[index] = part.text end
    return table.concat(texts, "\n")
  end
  -- Left, top, width and height of the button from the upper left corner of its window, where it can be clicked beyond
  -- that, and how much room there is up to the X, which is 28 by 28 and begins 3 above the window:
  -- Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5
  function game.placeInWindow(name)
    local left, right, top, bottom = edgesOf(buttons[name])
    local window = windows[name]
    expectEqual("middle of button and X in the " .. name, (top + bottom) / 2, window:GetTop() + 3 - 28 / 2)
    return ("%g %g %g %g, %s, %g"):format(left - window:GetLeft(), window:GetTop() - top, right - left, top - bottom,
      buttons[name].insets, window:GetRight() - 28 - right)
  end
  return game
end

local function expect(name, game, coins, isRowOpen)
  expectEqual(name .. ", coins", game.coins(), coins)
  expectEqual(name .. ", row is open", game.isRowOpen(), isRowOpen)
end

-- What it is made of

-- By hand from the build sheet, "Parts" and "States". coinTop: 5 while the button is pressed in.
local function listParts(art, coinTop, isFramed)
  local coin = (": 4 %d 14 14 coin-gold"):format(coinTop)
  return table.concat({
    "BACKGROUND 0: 0 0 6 22 " .. ART .. art .. " 0 0.046875 0 0.6875",
    "BACKGROUND 0: 6 0 10 22 " .. ART .. art .. " 0.265625 0.359375 0 0.6875",
    "BACKGROUND 0: 16 0 6 22 " .. ART .. art .. " 0.578125 0.625 0 0.6875",
    "ARTWORK 0" .. coin,
    "OVERLAY 0: 0 0 22 22 Interface\\Buttons\\CheckButtonHilight ADD" .. (isFramed and "" or " hidden"),
    "HIGHLIGHT 0: 0 0 22 22 " .. ART .. "Highlight 0 0.625 0 0.6875 ADD",
    "HIGHLIGHT 1" .. coin,
    "HIGHLIGHT 2" .. coin .. " ADD 0.4",
  }, "\n")
end

for name, place in pairs({
  [COMBINED] = "378 0 22 22, -1 -1 -1 -1, 2", [BACKPACK] = "126 0 22 22, -1 -1 -1 -1, 2",
}) do
  local at = " in the " .. name
  local game = newGame({ opensWithBags = false })
  game.open(name)
  expectEqual("place" .. at, game.placeInWindow(name), place)
  expectEqual("off" .. at, game.parts(name), listParts("Up", 4, false))
  game.press(name)
  expectEqual("pressed" .. at, game.parts(name), listParts("Down", 5, false))
  game.letGo(name)
  expectEqual("on" .. at, game.parts(name), listParts("Down", 5, true))
  local button = game.buttons[name]
  expectEqual("level" .. at, button.level, TITLE_LEVEL + 1)
  expectEqual("template" .. at, button.template, nil)
  expectEqual("disabled" .. at, button.isDisabled, nil)
end

-- Where it is

for _, opensWithBags in ipairs({ true, false }) do
  local at = opensWithBags and ", opens with the bags" or ", does not open with the bags"
  local look = opensWithBags and "on" or "off"
  local function newCase() return newGame({ opensWithBags = opensWithBags }) end

  local game = newCase()
  expect("closed bags" .. at, game, "", false)
  game.open(COMBINED)
  expect("combined bags" .. at, game, "combined bags " .. look, opensWithBags)
  game.openAnotherWindow()
  expect("another window covers the bags" .. at, game, "combined bags " .. look, opensWithBags)
  game.close(COMBINED)
  expect("the bags are closed again" .. at, game, "", false)

  game = newCase()
  game.open(BACKPACK, BAG_2, BAG_3)
  expect("separate bags" .. at, game, "backpack " .. look, opensWithBags)

  -- Only the backpack closes
  game = newCase()
  game.open(BACKPACK, BAG_2)
  if not opensWithBags then game.click(BACKPACK) end
  game.close(BACKPACK)
  expect("only the backpack closes" .. at, game, "", true)
  game.open(BACKPACK)
  expect("the backpack opens again" .. at, game, "backpack on", true)
  game.close(BACKPACK)
  game.typeCommand()
  expect("command without the backpack" .. at, game, "", false)
  game.open(BACKPACK)
  expect("the backpack opens after the command" .. at, game, "backpack off", false)

  -- No window for it
  for name, case in pairs({
    ["only the keyring"] = { KEYRING, false }, ["only another bag"] = { BAG_2, opensWithBags },
    ["a bag addon, combined bags"] = { COMBINED, false, hasBagAddon = true },
    ["a bag addon, separate bags"] = { BACKPACK, false, hasBagAddon = true },
  }) do
    game = newGame({ opensWithBags = opensWithBags, hasBagAddon = case.hasBagAddon })
    game.open(case[1])
    expect(name .. at, game, "", case[2])
    game.typeCommand()
    expect(name .. ", command" .. at, game, "", not case[2])
    game.typeCommand()
    expect(name .. ", command again" .. at, game, "", case[2])
  end
end

-- Clicks

for _, name in ipairs(WITH_BUTTON) do
  for _, clicksFirst in ipairs({ true, false }) do
    local at = " in the " .. name .. (clicksFirst and ", OnClick first" or ", OnMouseUp first")

    -- Opening it
    local byCommand = newGame({ opensWithBags = false })
    byCommand.open(name)
    byCommand.typeCommand()
    local game = newGame({ opensWithBags = false, clicksFirst = clicksFirst })
    game.open(name)
    expect("before the click" .. at, game, name .. " off", false)
    game.press(name)
    expect("the mouse is down" .. at, game, name .. " held", false)
    game.letGo(name)
    expect("opened" .. at, game, name .. " on", true)
    expectEqual("sound of opening" .. at, game.takeSounds(), "on")
    expectEqual("place of the row" .. at, game.rowPlace(), byCommand.rowPlace())
    expectEqual("bags after the click" .. at, game.openBags(), name)

    -- Closing it
    game = newGame({ clicksFirst = clicksFirst })
    game.open(name)
    expectEqual("sound of the bags" .. at, game.takeSounds(), "")
    game.press(name)
    expect("the mouse is down on an open row" .. at, game, name .. " on", true)
    game.letGo(name)
    expect("closed" .. at, game, name .. " off", false)
    expectEqual("sound of closing" .. at, game.takeSounds(), "quit")
    expectEqual("bags after closing" .. at, game.openBags(), name)
    game.open(BAG_2)
    expect("another bag opens" .. at, game, name .. " off", false)
  end

  -- The bags are opened anew
  for _, opensWithBags in ipairs({ true, false }) do
    for clicks = 0, 3 do
      local at = (" in the %s, option %s, clicks: %d"):format(name, tostring(opensWithBags), clicks)
      local game = newGame({ opensWithBags = opensWithBags })
      local saved = game.saved()
      game.open(name, BAG_2)
      for _ = 1, clicks do game.click(name) end
      expectEqual("open after the clicks" .. at, game.isRowOpen(), opensWithBags == (clicks % 2 == 0))
      game.close(name)
      game.close(BAG_2)
      expect("all bags closed" .. at, game, "", false)
      game.open(name)
      expect("opened anew" .. at, game, name .. (opensWithBags and " on" or " off"), opensWithBags)
      expectEqual("saved" .. at, game.saved(), saved)
    end

    -- Right-click, and let go beside the button
    local at = (" in the %s, option %s"):format(name, tostring(opensWithBags))
    local game = newGame({ opensWithBags = opensWithBags })
    game.open(name)
    local coins = name .. (opensWithBags and " on" or " off")
    game.press(name, "RightButton")
    expect("the right button is down" .. at, game, coins, opensWithBags)
    game.letGo(name, "RightButton")
    expect("right-click" .. at, game, coins, opensWithBags)
    game.press(name)
    game.letGo(name, "LeftButton", true)
    expect("let go beside the button" .. at, game, coins, opensWithBags)
    expectEqual("sounds without a click" .. at, game.takeSounds(), "")
  end

  -- The window closes while the mouse is down.
  local game = newGame({ opensWithBags = false })
  game.open(name)
  game.press(name)
  game.close(name)
  game.open(name)
  expect("closed while the mouse was down on the " .. name, game, name .. " off", false)
end

-- Opened and closed in other ways

for _, name in ipairs(WITH_BUTTON) do
  for way, change in pairs({
    ["command"] = function(game) game.typeCommand() end, ["minimap"] = function(game) game.clickMinimap() end,
  }) do
    local at = (" by %s, %s"):format(way, name)
    local game = newGame({ areTrackersOff = true })
    game.open(name)
    expectEqual("both buttons, opened by the bags" .. at, game.looks(), BOTH_ON)
    change(game)
    expect("closed" .. at, game, name .. " off", false)
    expectEqual("both buttons, closed" .. at, game.looks(), BOTH_OFF)
    change(game)
    expect("opened" .. at, game, name .. " on", true)
    expectEqual("both buttons, opened" .. at, game.looks(), BOTH_ON)
    game.close(name)
    change(game)
    game.open(name)
    expect("open before the bags" .. at, game, name .. " on", true)
    expectEqual("sounds" .. at, game.takeSounds(), "")
  end

  for _, isRowFirst in ipairs({ true, false }) do
    for _, opensWithBags in ipairs({ true, false }) do
      local at = (", %s, option %s, row first: %s"):format(name, tostring(opensWithBags), tostring(isRowFirst))
      local game = newGame({ opensWithBags = opensWithBags, isRowFirst = isRowFirst })
      game.open(name)
      if not opensWithBags then game.click(name) end
      game.takeSounds()
      game.escape()
      expect("Escape" .. at, game, "", false)
      expectEqual("both buttons after Escape" .. at, game.looks(), BOTH_OFF)
      game.open(name)
      expect("opened after Escape" .. at, game, name .. (opensWithBags and " on" or " off"), opensWithBags)
      expectEqual("sounds of Escape" .. at, game.takeSounds(), "")
    end
  end
end

-- The interface is hidden with the bags open, for example by a movie, and comes back

for _, name in ipairs(WITH_BUTTON) do
  for _, opensWithBags in ipairs({ true, false }) do
    for _, isOpen in ipairs({ true, false }) do
      local at = (" in the %s, option %s, row open: %s"):format(name, tostring(opensWithBags), tostring(isOpen))
      local function hide()
        local game = newGame({ opensWithBags = opensWithBags })
        game.open(name)
        if opensWithBags ~= isOpen then game.click(name) end
        game.takeSounds()
        game.showInterface(false)
        expect("hidden" .. at, game, "", false)
        return game
      end
      local look, otherLook = isOpen and " on" or " off", isOpen and " off" or " on"

      local game = hide()
      expectEqual("while hidden, as it will come back" .. at, name .. " " .. game.lookOf(name), name .. look)
      game.showInterface(true)
      expect("back" .. at, game, name .. look, isOpen)

      game = hide()
      game.typeCommand()
      game.showInterface(true)
      expect("command while hidden" .. at, game, name .. otherLook, not isOpen)
      expectEqual("sound of the command" .. at, game.takeSounds(), "")

      game = hide()
      game.close(name)
      game.showInterface(true)
      expect("the bags close while hidden" .. at, game, "", false)
      game.open(name)
      expect("then they open" .. at, game, name .. (opensWithBags and " on" or " off"), opensWithBags)
    end
  end
end

-- The game closes the bags and opens them again

for title, case in pairs({
  ["a bag is put on"] = { { COMBINED }, { COMBINED } },
  ["a bag is replaced, combined"] = { { COMBINED }, { COMBINED }, isByEvents = true },
  ["a bag is replaced, separate"] = { { BAG_2 }, { BAG_2 }, isByEvents = true, open = { BACKPACK, BAG_2 } },
  ["only the backpack is open"] = { { BACKPACK }, { BACKPACK }, isByEvents = true },
  ["from combined to separate bags"] = { { COMBINED }, { BACKPACK, BAG_2, BAG_3 } },
  ["from separate to combined bags"] = { { BACKPACK, BAG_2, BAG_3 }, { COMBINED } },
}) do
  for _, opensWithBags in ipairs({ true, false }) do
    for _, isOpen in ipairs({ true, false }) do
      for _, laysOutFirst in ipairs({ true, false }) do
        local at = (", option %s, row open: %s, laid out first: %s"):format(tostring(opensWithBags), tostring(isOpen),
          tostring(laysOutFirst))
        local game = newGame({ opensWithBags = opensWithBags, laysOutFirst = laysOutFirst })
        local before = case.open or case[1]
        game.open(unpack(before))
        if opensWithBags ~= isOpen then game.click(before[1]) end
        game.takeSounds()
        game.reopen(case[1], case[2], case.isByEvents)
        local coins = (case.open or case[2])[1] .. (isOpen and " on" or " off")
        expect(title .. at, game, coins, isOpen)
        game.nextFrame()
        expect(title .. ", a frame later" .. at, game, coins, isOpen)
        expectEqual(title .. ", sounds" .. at, game.takeSounds(), "")
      end
    end
  end
end

-- In a fight, and the mark for the controller

for _, name in ipairs(WITH_BUTTON) do
  for _, startsInFight in ipairs({ true, false }) do
    local at = (" in the %s, loaded in a fight: %s"):format(name, tostring(startsInFight))
    local game = newGame({ isInFight = startsInFight })
    local marks = not startsInFight and 1 or nil
    expectEqual("marks after loading" .. at, game.buttons[name].marks, marks)
    game.options.isInFight = true
    game.open(name)
    expect("bags opened in a fight" .. at, game, name .. " on", true)
    game.click(name)
    expect("clicked in a fight" .. at, game, name .. " off", false)
    game.click(name)
    expect("clicked twice in a fight" .. at, game, name .. " on", true)
    game.close(name)
    game.options.isInFight = false
    game.open(name)
    game.click(name)
    expect("clicked after the fight" .. at, game, name .. " off", false)
    expectEqual("marks at the end" .. at, game.buttons[name].marks, marks)
  end
end

-- The tooltip

for _, name in ipairs(WITH_BUTTON) do
  for _, clicksFirst in ipairs({ true, false }) do
    local at = " in the " .. name .. (clicksFirst and ", OnClick first" or ", OnMouseUp first")
    local game = newGame({ opensWithBags = false, clicksFirst = clicksFirst })
    game.open(name)
    expectEqual("before pointing" .. at, game.tooltip(), "")
    game.pointAt(name)
    expectEqual("the row is closed" .. at, game.tooltip(), SHOWS)
    game.press(name)
    expectEqual("the mouse is down" .. at, game.tooltip(), SHOWS)
    game.letGo(name)
    expectEqual("clicking while pointing" .. at, game.tooltip(), HIDES)
    game.click(name)
    expectEqual("clicking again" .. at, game.tooltip(), SHOWS)
    game.pointAt(nil)
    expectEqual("away from the button" .. at, game.tooltip(), "")
    game.click(name)
    expectEqual("no tooltip without pointing" .. at, game.tooltip(), "")

    game.pointAt(name)
    expectEqual("the row is open" .. at, game.tooltip(), HIDES)
    game.typeCommand()
    game.updateTooltip()
    expectEqual("command while pointing" .. at, game.tooltip(), SHOWS)
    game.typeCommand()
    game.updateTooltip()
    expectEqual("command again" .. at, game.tooltip(), HIDES)
    game.close(name)
    expectEqual("the bags close under the mouse" .. at, game.tooltip(), "")
  end
end

print("button_test: ok")

-- Run from the repo root: luajit tests/options_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions, opens the page of the
-- addon in the game's options, clicks and points at what is on it, answers its questions, and looks at what it shows
-- and saves and at what becomes of the other windows. Also at the ways to the page. What the TOC lets the game save is
-- copied from one login to the next. The stand-ins stop the test at any global name they do not have.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local SCREEN_WIDTH, SCREEN_HEIGHT = 1365, 768 -- as in the build sheet
local LETTER_WIDTH = 0.5 -- of the height of the font

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local WINDOWS = { "BaggregatePanel", "BaggregateTracker", "BaggregateXP", "BaggregateHistory" }
-- The glows of new items: Blizzard_Colors/Mainline/ColorConstants.lua:52-61
local GLOWS = { [0] = "bags-glow-white", "bags-glow-white", "bags-glow-green", "bags-glow-blue" }
local SLOT_SIZE = 37
-- The signs of the preview, by their picture
local SIGNS = {
  ["bags-junkcoin"] = "coin", QuestNormal = "!", ["Warfronts-BaseMapIcons-Empty-Armory"] = "shield",
  Crosshair_Attack_32 = "sword", ["checkmark-minimal"] = "check",
}

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function expectSameTable(name, before, after)
  if type(before) ~= "table" then return expectEqual(name, after, before) end
  assert(type(after) == "table", name .. " is gone")
  for key, value in pairs(before) do expectSameTable(name .. "." .. tostring(key), value, after[key]) end
  for key in pairs(after) do assert(before[key] ~= nil, name .. "." .. tostring(key) .. " is new") end
end

-- What the game writes to the disk and reads again: other tables with the same values.
local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = copy(member) end
  return result
end

-- A paused gold session of half an hour with 1 gold 50 silver, and a paused XP session of an hour with 6,000 XP.
-- fields: those that differ.
local function newGoldSession(fields)
  local session = {
    activeSeconds = 1800, coins = 15000, items = 0, waiting = {}, isIncomplete = false, startedAt = 1797854400,
    zone = "Duskwood",
  }
  for name, value in pairs(fields or {}) do session[name] = value end
  return session
end
local function newXPSession(fields)
  local session = {
    activeSeconds = 3600, kills = 4000, quests = 1500, other = 500, inLevel = 300, level = 20, xp = 500, xpMax = 1000,
    unnamed = 0, named = {},
  }
  for name, value in pairs(fields or {}) do session[name] = value end
  return session
end

-- saved: { account, character }, the two saved tables. arrival: "login", also if left out, or "reload".
-- fields: what differs from a character of level 20 with 500 of 1,000 XP. texts: texts of the client that differ.
-- The bags hold one Uncommon item with a vendor price, in the first of two slots.
local function newGame(saved, arrival, fields, texts)
  local game = { sounds = {}, chat = {}, scale = 1, isColorblind = false, isBagOpen = false }
  local now = 1000
  local function getTime() return now end
  local after, callBack = standIns.newAfter(getTime)
  local tickers, callbacks = {}, {}
  local fillMenu -- what UI.lua fills the menu of Filter with
  local hook, runHooks = standIns.newHooks()
  local function afterLayout() runHooks("UpdateContainerFrameAnchors") end

  local xpGlobals, character = standIns.newXPGlobals()
  character.xp = 500
  for name, value in pairs(fields or {}) do character[name] = value end

  -- Our own frames, with sizes, places and texts that can be measured

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(SCREEN_WIDTH, SCREEN_HEIGHT)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  function Own:GetStringHeight() return (getLineHeight(self)) end
  function Own:GetUnboundedStringWidthForText(text)
    text = text:gsub("|4(.-):.-;", "%1") -- of the words in a grammar code the client shows only one
    return #text * self:GetStringHeight() * LETTER_WIDTH
  end
  function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end
  function Own:SetAtlas(atlas) self.atlas = atlas end
  function Own:SetBlendMode(mode) self.blendMode = mode end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetTextColor(...) self.textColor = table.concat({ ... }, " ") end
  function Own:SetEnabled(enabled) self.isDisabled = not enabled end
  function Own:SetValue(value) self.value = value end
  function Own:SetWordWrap(wraps) self.wraps = wraps end
  -- A new parent changes the level of a frame, and maybe of all in it: Blizzard_SharedXMLBase/FrameUtil.lua:591-600
  function Own:SetParent(parent)
    self.parent = parent
    local function isInside(object) return object ~= nil and (object == self or isInside(rawget(object, "parent"))) end
    for _, object in ipairs(created) do
      if object.level and isInside(object) then object.level = nil end
    end
  end
  function Own.SetupMenu(_, fill) fillMenu = fill end -- of Filter. The lists of the page have their own.

  local function registerCallback(_, event, func, owner)
    callbacks[event] = callbacks[event] or {}
    callbacks[event][owner] = func
  end
  local function unregisterCallback(_, event, owner)
    assert(callbacks[event][owner], "nothing is registered for " .. event)
    callbacks[event][owner] = nil
  end
  local triggerEvent = standIns.newTrigger(callbacks)

  local function newTicker(_, callback)
    local ticker = {}
    tickers[ticker] = callback
    function ticker.Cancel() tickers[ticker] = nil end
    return ticker
  end

  local function getMoneyString(copper)
    local units = game.isColorblind and { " gold", " silver", " copper" } or { "g", "s", "c" }
    local parts = {}
    for index, amount in ipairs({ math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100 }) do
      if amount > 0 or index == 3 and #parts == 0 then table.insert(parts, amount .. units[index]) end
    end
    return table.concat(parts, " ")
  end

  -- The colors of the qualities, which the player can change. In the bags Poor has no border and Common a gray one:
  -- Blizzard_Colors/Mainline/ColorManager.lua:52-60, 92-112 and ColorConstants.lua:21-30
  local colors = {}
  for quality = 0, 5 do colors[quality] = { r = quality / 10, g = 0.5, b = 0.5 } end
  local bagColors = { { r = 0.66, g = 0.66, b = 0.66 }, colors[2], colors[3], colors[4], colors[5] }
  local colorManager = strict("ColorManager", {
    GetColorDataForItemQuality = function(quality) return colors[quality] end,
    GetColorDataForBagItemQuality = function(quality) return bagColors[quality] end,
    GetAtlasDataForNewItemQuality = function(quality) return GLOWS[quality] end,
  })

  -- The game's bag window with its two slots, at the lower right of the screen
  local itemButtons = {}
  local function getEdges(left, top, size)
    return {
      GetLeft = function() return left end, GetRight = function() return left + size end,
      GetTop = function() return top end, GetBottom = function() return top - size end,
      GetEffectiveScale = function() return 1 end, IsVisible = function() return game.isBagOpen end,
    }
  end
  for slot = 1, 2 do
    local members = getEdges(1200 + slot * 42, 300, SLOT_SIZE)
    members.GetFrameLevel = function() return 20 end
    members.GetBagID = function() return 0 end
    members.GetID = function() return slot end
    members.ItemContextOverlay = strict("ItemContextOverlay", { IsShown = function() return false end })
    itemButtons[slot] = strict("item button", members)
  end
  local bagMembers = getEdges(1180, 350, 178)
  bagMembers.GetID = function() return 0 end
  bagMembers.EnumerateValidItems = function() return ipairs(itemButtons) end
  local bagItems = { { bag = 0, slot = 1, quality = 2, count = 1, price = 4200 } }

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    GetTime = getTime, GetServerTime = function() return 1797854400 end,
    GetRealZoneText = function() return "Westfall" end, UnitName = function() return "Anna" end,
    issecretvalue = function() return false end,
    C_Timer = { NewTicker = newTicker, After = after },
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) table.insert(game.chat, text) end,
    }),
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    GetMoneyString = getMoneyString, HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d",
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.scale end }),
    GetFontInfo = getFontInfo,
    EventRegistry = {
      RegisterCallback = registerCallback, UnregisterCallback = unregisterCallback, TriggerEvent = triggerEvent,
    },
    CVarCallbackRegistry = { RegisterCallback = registerCallback, UnregisterCallback = unregisterCallback },
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    NORMAL_FONT_COLOR = gold, DISABLED_FONT_COLOR = gold, ColorManager = colorManager,
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", SELL_PRICE = "Sell Price",
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", bagMembers),
    ContainerFrame1 = standIns.newBagWindow("backpack", { IsVisible = function() return false end }),
    BankFrame = strict("BankFrame", { IsVisible = function() return false end }),
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    NUM_CONTAINER_FRAMES = 0,
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 },
      AddOnRestrictionType = { Combat = 0 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      ItemClass = { Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    C_Item = strict("C_Item", {
      GetItemClassInfo = function(class) return assert(class == 13 and "Key", "the addon asks for another class") end,
    }),
    NineSliceUtil = {
      UpdateCornerCropping = doNothing, ApplyIdenticalCornersLayout = standIns.applyIdenticalCorners,
    },
    AnchorUtil = { CreateAnchor = doNothing }, DropdownButtonMixin = { Event = {} }, FILTER = "Filter",
    BONUS_ROLL_REWARD_MONEY = "Gold", XP = "XP",
    hooksecurefunc = hook,
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  local historyGlobals, _, boxes = standIns.newHistoryGlobals(createFrame, game)
  for _, values in ipairs({
    historyGlobals, xpGlobals, tooltipGlobals, standIns.newOptionsGlobals(game, createFrame, uiParent),
    standIns.newButtonGlobals(game), (standIns.newSignGlobals()), standIns.texts.English, texts or {},
  }) do
    for name, value in pairs(values) do globals[name] = value end
  end

  -- Loading. The saved tables are there only when the files have run, and nothing may ask for them before.

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = {
    startBagWatch = function(callback) callback(bagItems) end, stopBagWatch = doNothing,
    getVendorPrice = function() return 50 end,
    readSlot = function(_, slot)
      return slot == 1 and { itemID = 1, quality = 2, count = 1, isBound = true, classID = 2 } or nil
    end,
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
  game.fire("PLAYER_ENTERING_WORLD", arrival ~= "reload", arrival == "reload")

  -- Logout or reload. Returns what the game has saved.
  function game.leave()
    game.fire("PLAYER_LOGOUT")
    return {
      account = toc.account.BaggregateDB and copy(globals.BaggregateDB),
      character = toc.character.BaggregateCharacterDB and copy(globals.BaggregateCharacterDB),
    }
  end
  -- The tables themselves
  function game.account() return globals.BaggregateDB end
  function game.character() return globals.BaggregateCharacterDB end

  -- The game around the page

  function game.pass(seconds)
    now = now + seconds
    callBack()
    for _, callback in pairs(copy(tickers)) do callback() end
  end
  function game.lootSilver(silver) game.fire("CHAT_MSG_MONEY", "You loot " .. silver .. " Silver") end
  function game.kill(xp) -- its message, and then the XP
    game.fire("CHAT_MSG_COMBAT_XP_GAIN", ("Young Wolf dies, you gain %d experience."):format(xp))
    game.gainXP(xp)
  end
  function game.gainXP(xp)
    character.xp = character.xp + xp
    game.fire("PLAYER_XP_UPDATE", "player")
  end
  function game.reachLevel(level)
    character.level, character.xp = level, 0
    game.fire("PLAYER_LEVEL_CHANGED", "player")
    game.fire("PLAYER_XP_UPDATE", "player")
  end
  function game.setScale(scale)
    game.scale = scale
    triggerEvent(nil, "TextSizeManager.OnTextScaleUpdated", scale)
  end
  function game.changeColor(quality, color)
    colors[quality], bagColors[quality] = color, color
    triggerEvent(nil, "ColorManager.OnColorDataUpdated")
  end
  -- Whether the page listens to the changes of the two settings of the game that it shows
  function game.isPageListening()
    local colorCallbacks, colorblindCallbacks = callbacks["ColorManager.OnColorDataUpdated"], callbacks.colorblindMode
    expectEqual("the page listens to both or to none", colorCallbacks[game.options.page] ~= nil,
      colorblindCallbacks[game.options.page] ~= nil)
    return colorCallbacks[game.options.page] ~= nil
  end
  -- Whether any frame of the addon listens to this event
  function game.isHeard(event)
    for _, frame in ipairs(created) do
      if frame.events[event] then return true end
    end
    return false
  end
  function game.setColorblind(isColorblind)
    game.isColorblind = isColorblind
    triggerEvent(nil, "colorblindMode")
  end
  function game.openBag(isOpen)
    game.isBagOpen = isOpen
    afterLayout()
    game.pass(0)
  end

  -- The player

  local moveMouse, pointed = standIns.newMouse(), nil
  function game.pointAt(part) -- nil for away from all
    pointed = part
    moveMouse(part)
  end
  function Own:IsMouseOver() return self == pointed end
  function Own:IsMouseMotionFocus() return self == pointed end
  function game.type(text) slashCommands.BAGGREGATE(text) end
  -- What the sounds since the last call were
  function game.takeSounds()
    local sounds = table.concat(game.sounds, " ")
    for index = #game.sounds, 1, -1 do game.sounds[index] = nil end
    return sounds
  end
  local function clickButton(button, name)
    assert(button:IsVisible() and not button.isDisabled, name .. " cannot be pressed")
    button.scripts.OnClick(button, "LeftButton", false)
  end
  -- Presses a button of a tracker, of the history or of the bag panel.
  function game.press(word, window)
    for _, object in ipairs(created) do
      if object.template == "UIPanelButtonTemplate" and object.text == word
        and object.parent == (window.body or window.content) then
        return clickButton(object, word)
      end
    end
    error("there is no button " .. word)
  end
  function game.clickPlay(window) standIns.clickPlay(window) end
  function game.clickArrow(window, action) standIns.clickArrow(window, action) end
  function game.drag(window, left, top)
    window.scripts.OnDragStart(window, "LeftButton")
    window.points = { TOPLEFT = { relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = left, y = top } }
    window.scripts.OnDragStop(window)
  end
  function game.clickEntry(mouseButton) environment[toc.entry.click]("Baggregate", mouseButton) end -- at the minimap

  -- The menu of Filter. Each entry is a text, "---" for a line. choose: the entry that the player clicks.
  function game.useFilter(choose)
    local entries, chosen = {}, nil
    local function add(text) table.insert(entries, text) end
    local function withInitializer(text)
      return { AddInitializer = function(_, initialize)
        initialize({ fontString = uiParent:CreateFontString(nil, "ARTWORK", "GameFontHighlight") })
        add(text)
      end }
    end
    fillMenu(nil, {
      CreateCheckbox = function(_, text) return withInitializer(text) end,
      CreateDivider = function() add("---") end,
      CreateButton = function(_, text, callback, data)
        if text == choose then chosen = { callback = callback, data = data } end
        return withInitializer(text)
      end,
    })
    if choose then
      assert(chosen, "there is no entry " .. choose)
      expectEqual("answer to the menu, which should close",
        chosen.callback(chosen.data, { context = 1, buttonName = "LeftButton" }, {}), nil)
    end
    return table.concat(entries, ", ")
  end

  -- As the game does it: first its boxes, all at once, then every window in the list for Escape and the options.
  function game.escape()
    local hasAsked = false
    for _, box in pairs(boxes) do hasAsked = box.escape() or hasAsked end
    if hasAsked then return end
    for _, name in ipairs(specialFrames) do game[name]:Hide() end
    if game.options.isOpen() then game.options.close() end
  end

  -- What the windows show

  function game.openWindows()
    local names = {}
    for _, name in ipairs(WINDOWS) do
      if game[name]:IsVisible() then table.insert(names, (name:gsub("^Baggregate", ""))) end
    end
    return table.concat(names, " ")
  end
  -- Left and upper edge of each open window
  function game.places()
    local places = {}
    for _, name in ipairs(WINDOWS) do
      local window = game[name]
      if window:IsVisible() then
        table.insert(places, ("%s %g %g"):format(name:gsub("^Baggregate", ""), window:GetLeft(), window:GetTop()))
      end
    end
    return table.concat(places, ", ")
  end
  -- How high the title of the bag panel and a text in one of our fonts are
  function game.textHeights()
    local text = uiParent:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
    return ("%g %g"):format(getLineHeight(game.BaggregatePanel.title), (getLineHeight(text)))
  end
  game.tooltip = tooltip.read

  -- The page

  local page = game.options.page

  local function find(what, accepts)
    for _, object in ipairs(created) do
      if accepts(object) then return object end
    end
    error("there is no " .. what)
  end
  -- rawget: what lies over a bag slot hangs on a window of the game, where the walk ends
  local function isInPage(object)
    return object ~= nil and (object == page or isInPage(rawget(object, "parent")))
  end
  -- label: of the row, or for the previews "Item highlight" and "Text Size" with "Preview " before it
  local function rowOf(label)
    local above = label:match("^Preview (.+)")
    local function isLabel(object, text)
      return object.text == text and object.font ~= nil and object.parent ~= nil and object.parent.parent == page
    end
    local row = find("row " .. label, function(object) return isLabel(object, above or label) end).parent
    if not above then return row end
    return find(label, function(object)
      return isLabel(object, "Preview") and row:GetTop() - object.parent:GetTop() == 35
    end).parent
  end
  local function partOf(label, what, accepts)
    local row = rowOf(label)
    return find(what .. " of " .. label, function(object) return object.parent == row and accepts(object) end)
  end
  function game.box(label)
    return partOf(label, "box", function(object) return object.template == "SettingsCheckboxTemplate" end)
  end
  function game.list(label)
    return partOf(label, "list", function(object) return object.template == "SettingsDropdownWithButtonsTemplate" end)
  end
  function game.note(label)
    return partOf(label, "note", function(object) return object.font == "GameFontHighlightSmall" end).text
  end
  function game.half(label)
    return partOf(label, "half", function(object) return object.takesMouse and not object.template end)
  end
  function game.button(word)
    return find("button " .. word, function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == word and isInPage(object)
    end)
  end

  function game.click(label)
    local box = game.box(label)
    assert(box:IsVisible(), "there is no box in sight")
    box:Click()
  end
  function game.clickLabel(label)
    local half = game.half(label)
    assert(half:IsVisible(), "there is no label in sight")
    half.scripts.OnMouseUp(half, "LeftButton")
  end
  function game.pressPage(word) clickButton(game.button(word), word) end

  -- What the page shows, from top to bottom, also what it showed last when it is closed. A note stands in brackets.
  function game.read()
    local function readBox(label)
      local note = game.note(label)
      return (game.box(label).isChecked and "on" or "off") .. (note ~= "" and " (" .. note .. ")" or "")
    end
    return table.concat({
      readBox("Open with the bags"), readBox("Item signs"), game.list("Item highlight").read(),
      readBox("Gold tracker"), readBox("XP tracker"), game.list("Text Size").read(),
      game.button("Reset Position").isDisabled and "gray" or "can be reset",
    }, ", ")
  end

  -- Of a part of the page: left, top, width and height, from the upper left corner of the page
  function game.measure(object)
    local left, right, top, bottom = edgesOf(object)
    return ("%g %g %g %g"):format(left - page:GetLeft(), page:GetTop() - top, right - left, top - bottom)
  end
  -- Every part of the page that has a place, with its place, and how far down the lowest one reaches. Without the
  -- texts of the sample, which grow with our Text Size.
  function game.measureAll()
    local places, lowest = {}, 0
    for index, object in ipairs(created) do
      local isPlaced = object.points or object.covers
      if isInPage(object.parent) and isPlaced and not (object.font or ""):find("^BaggregateFont") then
        table.insert(places, index .. ": " .. game.measure(object))
        lowest = math.max(lowest, page:GetTop() - select(4, edgesOf(object)))
      end
    end
    return table.concat(places, "\n"), lowest
  end
  function game.textIn(text)
    return find("text " .. text, function(object) return object.text == text and isInPage(object) end)
  end
  function game.childrenOf(label, accepts)
    local children, row = {}, rowOf(label)
    local function isInRow(object) return object ~= nil and (object == row or isInRow(rawget(object, "parent"))) end
    for _, object in ipairs(created) do
      if isInRow(object.parent) and accepts(object) then table.insert(children, object) end
    end
    return children
  end

  -- How an overlay looks: "*" for the glow, "+" for two of them, "#" for the white frame, "." for the dark layer, "_"
  -- for nothing at all. quality: the glow has to have its color.
  local function lookOf(overlay, quality)
    if not overlay:IsVisible() then return "_" end
    local look = ""
    for _, glow in ipairs({ overlay.glow, overlay.secondGlow }) do
      if glow:IsVisible() then
        expectEqual("art of a glow", glow.atlas .. " " .. glow.blendMode, GLOWS[quality] .. " ADD")
        expectEqual("size of a glow", ("%.4g %.4g"):format(glow.width, glow.height), "39 39")
        look = look .. "*"
      end
    end
    look = look:gsub("%*%*", "+")
    if overlay.frame:IsVisible() then look = look .. "#" end
    if overlay.dark:IsVisible() then
      expectEqual("color of the dark layer", overlay.dark.color, "0 0 0 0.6")
      expectEqual("size of the dark layer", ("%.4g %.4g"):format(overlay.dark:GetWidth(), overlay.dark:GetHeight()),
        "39 39")
      local left, right, top, bottom = edgesOf(overlay)
      local darkLeft, darkRight, darkTop, darkBottom = edgesOf(overlay.dark)
      expectEqual("how far the dark layer reaches past the slot", ("%.4g %.4g %.4g %.4g"):format(left - darkLeft,
        darkRight - right, darkTop - top, bottom - darkBottom), "1 1 1 1")
      look = look .. "."
    end
    return look == "" and "_" or look
  end
  -- The slots of the preview from the left. The border of each with the red part of its color, or "no border".
  function game.slots()
    local slots = game.childrenOf("Preview Item highlight", function(object) return object.width == SLOT_SIZE end)
    local qualities, looks = { 0, 1, 1, 2, 0, 3 }, {}
    expectEqual("slots in the preview", #slots, 6)
    for index, slot in ipairs(slots) do
      local overlay = find("overlay", function(object) return object.parent == slot and object.glow end)
      expectEqual("the overlay covers its slot", overlay.covers, slot)
      local border = find("border", function(object)
        return object.parent == slot and object.file == "Interface\\Common\\WhiteIconFrame"
      end)
      local tint = border:IsVisible() and border.tint:match("^%S+") or "no border"
      looks[index] = tint .. " " .. lookOf(overlay, qualities[index])
    end
    return table.concat(looks, ", ")
  end
  -- The mark in a slot of the preview, " BoE" or " lock", "" for none. Says it also if the sign is out of sight.
  local function markOf(sign, slot)
    local mark = ""
    local _, right, _, bottom = edgesOf(slot)
    local function expectPlace(part, place)
      local _, partRight, _, partBottom = edgesOf(part)
      expectEqual("place of a mark in its slot", ("%g %g"):format(right - partRight, partBottom - bottom), place)
    end
    if sign.word:IsVisible() then
      mark = mark .. " " .. sign.word.text
      expectPlace(sign.word, "5 2")
      expectEqual("color of the word", sign.word.textColor, "1 1 1")
    end
    if sign.lock:IsVisible() then
      mark = mark .. " lock"
      expectPlace(sign.lock, "3.5 2.375")
      expectEqual("the lock is on its disc", sign.lockDisc:IsVisible(), true)
      expectEqual("a lock that is dark by itself", sign.lockShade:IsVisible(), false)
    end
    return mark
  end
  -- The signs in the preview from the left, each with the red part of the color of its ring, its mark if it has one,
  -- and "." for one that lies under the dark layer. "none" for a slot without a sign.
  function game.signs()
    local signs = {}
    for index, slot in ipairs(game.childrenOf("Preview Item highlight", function(object)
      return object.width == SLOT_SIZE
    end)) do
      local overlay = find("overlay", function(object) return object.parent == slot and object.glow end)
      local sign = find("sign", function(object) return object.parent == slot and object.ring end)
      local mark = markOf(sign, slot)
      signs[index] = "none" .. mark
      if sign:IsVisible() then
        local left, _, top = edgesOf(slot)
        local signLeft, signRight, signTop, signBottom = edgesOf(sign)
        expectEqual("place of a sign in its slot", ("%g %g %g %g"):format(signLeft - left, top - signTop,
          signRight - signLeft, signTop - signBottom), "21 0 16 16")
        expectEqual("levels of a sign and of what lies over it", sign.level .. " " .. overlay.level,
          slot:GetFrameLevel() + 4 .. " " .. slot:GetFrameLevel() + 5)
        expectEqual("a sign that is dark by itself", sign.shade:IsVisible(), false)
        signs[index] = ("%s %s%s%s"):format(assert(SIGNS[sign.picture.atlas], "another picture"),
          sign.ring.tint:match("^%S+"), mark, overlay.dark:IsVisible() and " ." or "")
      end
    end
    return table.concat(signs, ", ")
  end
  -- The name of the sample, its amount, the red part of the color of its border, and how high both texts are
  function game.sample()
    local row = game.childrenOf("Preview Text Size", function(object) return object.amount end)[1]
    return ("%s, %s, %s, %g %g"):format(row.name.text, row.amount.text, row.border.tint:match("^%S+"),
      (getLineHeight(row.name)), (getLineHeight(row.amount)))
  end

  -- The two slots of the bag. The first one has the Uncommon item.
  function game.bagSlots()
    local looks = { "_", "_" }
    for index, button in ipairs(itemButtons) do
      for _, object in ipairs(created) do
        if object.covers == button and object:IsVisible() then looks[index] = lookOf(object, 2) end
      end
    end
    return table.concat(looks, " ")
  end
  -- How many signs lie over the two slots of the bag
  function game.countBagSigns()
    local count = 0
    for _, object in ipairs(created) do
      local place = object.ring and object:IsVisible() and object.points.TOPRIGHT.relativeTo
      if place and (place == itemButtons[1] or place == itemButtons[2]) then count = count + 1 end
    end
    return count
  end
  -- The row Uncommon of the bag panel
  function game.panelRow()
    return find("row Uncommon", function(object)
      return object.copper and object.name.text == "Uncommon" and object.parent == game.BaggregatePanel.content
    end)
  end
  -- The words on the buttons of the bag panel that belong to a tracker, from the left
  function game.panelButtons()
    local words = {}
    for _, button in ipairs({ ns.goldButton, ns.xpButton }) do
      if button:IsVisible() then table.insert(words, button.text) end
    end
    return table.concat(words, " ")
  end

  game.created, game.boxes, game.edgesOf = created, boxes, edgesOf
  return game
end

-- Logs in and opens the page.
local function openPage(...)
  local game = newGame(...)
  game.options.show()
  return game
end

local PAUSED = "Your session is paused."
local KEPT, HISTORY_KEPT = "Your session is paused and kept, and so is the history.", "The history is kept."
local AT_FIRST = "on, on, Glow >, on, on, Same as the game >, gray" -- as game.read() says it
local IN_A_FIGHT = "Baggregate: You can't do that while in combat"

-- The first preview at first, as game.slots() and game.signs() say it. The colors are those of this test: 0.66 is the
-- gray of the bags. The rings of Poor and Common have 0.7 times their color.
local GLOWING = "no border *, 0.66 ., 0.66 *, 0.2 *, no border ., 0.3 *"
local SIGNED = "coin 0, ! 0.07 ., check 0.07, shield 0.2 BoE, coin 0 ., sword 0.3 lock"
local UNSIGNED = "none, none, none, none, none, none"

-- The places, all from the build sheet

do
  local game = openPage()
  local page = game.options.page
  expectEqual("name of the page", game.options.name, "Baggregate")
  expectEqual("size of the page", page:GetWidth() .. " " .. page:GetHeight(), "665 601")
  expectEqual("the page at first", game.read(), AT_FIRST)

  local function expectText(text, font, place)
    local object = game.textIn(text)
    expectEqual("font of " .. text, object.font, font)
    expectEqual("place of " .. text, game.measure(object), place)
  end
  expectText("Baggregate", "GameFontHighlightHuge", "7 22 100 20")
  expectEqual("Defaults", game.measure(game.button("Defaults")), "533 16 96 22")
  expectEqual("the line", game.measure((function()
    for _, object in ipairs(game.created) do
      if object.atlas == "Options_HorizontalDivider" and object.parent == page then return object end
    end
  end)()), "17.5 50 630 1")
  expectText("Bags and Bag Panel", "GameFontHighlightLarge", "17 78 144 16")
  expectText("Trackers of This Character", "GameFontHighlightLarge", "17 299 208 16")
  expectText("All Windows", "GameFontHighlightLarge", "17 423 88 16")

  for label, top in pairs({
    ["Open with the bags"] = 116, ["Item signs"] = 151, ["Item highlight"] = 186, ["Gold tracker"] = 337,
    ["XP tracker"] = 372, ["Text Size"] = 461, ["Window positions"] = 558,
  }) do
    expectText(label, "GameFontNormal", ("47 %g 195.5 12"):format(top + 7))
    expectEqual(label .. " wraps", game.textIn(label).wraps, false)
    local half = game.half(label)
    expectEqual("row " .. label, game.measure(half.parent), ("10 %g 635 26"):format(top))
    expectEqual("half of " .. label, game.measure(half), ("10 %g 237.5 26"):format(top))
    expectEqual("strip of " .. label, game.measure(half.parent.strip), ("0 %g 640 26"):format(top))
    expectEqual("color of the strip of " .. label, half.parent.strip.color, "1 1 1 0.1")
  end
  for label, top in pairs({
    ["Open with the bags"] = 116, ["Item signs"] = 151, ["Gold tracker"] = 337, ["XP tracker"] = 372,
  }) do
    expectEqual("box of " .. label, game.measure(game.box(label)), ("247.5 %g 30 29"):format(top - 1.5))
    expectEqual("strip of the box of " .. label, game.measure(game.box(label).HoverBackground),
      ("0 %g 640 26"):format(top))
  end
  for label, top in pairs({ ["Item highlight"] = 186, ["Text Size"] = 461 }) do
    local list = game.list(label)
    -- 3 above the middle of the row, as on the pages of the game: Blizzard_SettingControls.lua:826
    expectEqual("list of " .. label, game.measure(list.Dropdown), ("281 %g 220 25"):format(top - 2.5))
    expectEqual("arrow back of " .. label, game.measure(list.DecrementButton), ("250 %g 26 25"):format(top - 2.5))
    expectEqual("arrow forward of " .. label, game.measure(list.IncrementButton), ("505 %g 26 25"):format(top - 2.5))
  end
  expectEqual("Reset Position", game.measure(game.button("Reset Position")), "287.5 560 200 22")

  for label, top in pairs({ ["Preview Item highlight"] = 221, ["Preview Text Size"] = 496 }) do
    local texts = game.childrenOf(label, function(object) return object.text == "Preview" end)
    expectEqual("font of " .. label, texts[1].font, "GameFontNormalSmall")
    expectEqual("label of " .. label, game.measure(texts[1]), ("62 %g 180.5 10"):format(top + 21.5))
    local boxes = game.childrenOf(label, function(object) return object.template == "TooltipBackdropTemplate" end)
    expectEqual("boxes of " .. label, #boxes, 1)
    expectEqual("box of " .. label, game.measure(boxes[1]), ("250 %g 281 53"):format(top))
  end

  local _, lowest = game.measureAll()
  expectEqual("the lowest edge", lowest, 584)
end

do -- a note stands beside its box and ends with the row
  local game = openPage({ character = { session = newGoldSession(), xpSession = newXPSession() } })
  for label, top in pairs({ ["Gold tracker"] = 337, ["XP tracker"] = 372 }) do
    local notes = game.childrenOf(label, function(object) return object.text == PAUSED end)
    expectEqual("font of the note of " .. label, notes[1].font, "GameFontHighlightSmall")
    expectEqual("note of " .. label, game.measure(notes[1]), ("286 %g 359 10"):format(top + 8))
  end
  for _, note in ipairs({ PAUSED, KEPT, HISTORY_KEPT }) do
    assert(#note * 10 * LETTER_WIDTH <= 359, "this note does not fit: " .. note)
  end
end

-- What is saved and what the page shows for it

local LOOKS = { "Glow", "Strong glow", "White frame", "Only darken the rest", "Off" }
local LOOK_WORDS = { false, "strong", "frame", "dark", "off" } -- false: nothing is saved
local SIZES = { "Same as the game", "Small", "Medium", "Large", "Extra Large", "Huge", "Gigantic" }
local SIZE_WORDS = { false, "small", "medium", "large", "extraLarge", "huge", "gigantic" }

-- [field] = { { value, what the page shows }, ... }
local function newCases(texts, words)
  local cases = {}
  for index, text in ipairs(texts) do
    cases[index] = { words[index] or nil, (index > 1 and "< " or "") .. text .. (index < #texts and " >" or "") }
  end
  for _, damaged in ipairs({ "sparkle", 1, true, false, { "frame" } }) do
    table.insert(cases, { damaged, texts[1] .. " >" })
  end
  return cases
end
for field, cases in pairs({
  opensWithBags = { { nil, "on" }, { false, "off" }, { true, "on" }, { 0, "on" }, { "no", "on" }, { {}, "on" } },
  itemSigns = { { nil, "on" }, { false, "off" }, { true, "on" }, { 0, "on" }, { "no", "on" }, { {}, "on" } },
  highlight = newCases(LOOKS, LOOK_WORDS), textSize = newCases(SIZES, SIZE_WORDS),
}) do
  for _, case in ipairs(cases) do
    local value, shown = case[1], case[2]
    local name = ("%s %s"):format(field, tostring(value))
    local game = openPage({ account = { [field] = value } })
    local expected = {
      opensWithBags = field == "opensWithBags" and shown or "on",
      itemSigns = field == "itemSigns" and shown or "on",
      highlight = field == "highlight" and shown or "Glow >",
      textSize = field == "textSize" and shown or "Same as the game >",
    }
    expectEqual("the page with " .. name, game.read(), ("%s, %s, %s, on, on, %s, gray"):format(
      expected.opensWithBags, expected.itemSigns, expected.highlight, expected.textSize))
    if field == "itemSigns" then
      expectEqual("the signs with " .. name, game.signs(), shown == "on" and SIGNED or UNSIGNED)
    end
    game.options.close()
    expectSameTable("saved after looking at " .. name, value, game.leave().account[field])
  end
end
for _, value in ipairs({ true, false, "true", 1, {} }) do
  local game = openPage({ character = { trackerWindow = { isOpen = false, isOff = value },
    xpWindow = { isOpen = false, isOff = value } } })
  local shown = value == true and ("off (%s), off (%s)"):format(HISTORY_KEPT, HISTORY_KEPT) or "on, on"
  expectEqual("the page with isOff " .. tostring(value), game.read(),
    "on, on, Glow >, " .. shown .. ", Same as the game >, gray")
  local saved = game.leave().character
  expectSameTable("isOff of gold after looking", value, saved.trackerWindow.isOff)
  expectSameTable("isOff of XP after looking", value, saved.xpWindow.isOff)
end

-- Each choice, with the list and with its arrows. The default saves nothing.
for label, case in pairs({
  ["Item highlight"] = { "highlight", LOOKS, LOOK_WORDS }, ["Text Size"] = { "textSize", SIZES, SIZE_WORDS },
}) do
  local field, texts, words = case[1], case[2], case[3]
  local game = openPage()
  local list, before = game.list(label), copy(game.account())
  expectEqual("the entries of " .. label, list.readEntries(), table.concat(texts, ", "))
  game.takeSounds()

  local function expectChoice(name, index)
    expectEqual(name .. ", saved", game.account()[field], words[index] or nil)
    expectEqual(name .. ", shown", list.read(),
      (index > 1 and "< " or "") .. texts[index] .. (index < #texts and " >" or ""))
  end
  for from in ipairs(texts) do
    for to in ipairs(texts) do
      list.choose(texts[from])
      list.choose(texts[to])
      expectChoice(("%s from %s to %s"):format(label, texts[from], texts[to]), to)
    end
  end
  expectEqual("our sounds of " .. label, game.takeSounds(), "") -- the list has its own
  list.choose(texts[1])
  expectSameTable("the default of " .. label .. " saves nothing", before, game.account())

  for index = 2, #texts do
    list.step(1)
    expectChoice(label .. ", arrow forward", index)
  end
  for index = #texts - 1, 1, -1 do
    list.step(-1)
    expectChoice(label .. ", arrow back", index)
  end
  expectSameTable("back at the default of " .. label .. " with the arrow", before, game.account())
end

-- The boxes, by a click on them and by one on their label. The game plays the sound one level higher, so the page does.
for _, act in ipairs({ "click", "clickLabel" }) do
  local game = openPage()
  local account, character = copy(game.account()), copy(game.character())
  game.takeSounds()
  for label, readSaved in pairs({
    ["Open with the bags"] = function() return game.account().opensWithBags end,
    ["Item signs"] = function() return game.account().itemSigns end,
    ["Gold tracker"] = function() return game.character().trackerWindow.isOff end,
    ["XP tracker"] = function() return game.character().xpWindow.isOff end,
  }) do
    local name = act .. " on " .. label
    game[act](label)
    expectEqual(name .. ", box", game.box(label).isChecked, false)
    expectEqual(name .. ", saved", readSaved(), label == "Gold tracker" or label == "XP tracker")
    expectEqual(name .. ", sound", game.takeSounds(), "off")
    game[act](label)
    expectEqual(name .. " again, box", game.box(label).isChecked, true)
    expectEqual(name .. " again, saved", readSaved(), nil)
    expectEqual(name .. " again, sound", game.takeSounds(), "on")
  end
  expectSameTable("account after " .. act, account, game.account())
  expectSameTable("character after " .. act, character, game.character())
end
do -- only the labels of the boxes do something at a click
  local game = openPage()
  for _, label in ipairs({ "Item highlight", "Text Size", "Window positions" }) do
    expectEqual("a click on the label " .. label, game.half(label).scripts.OnMouseUp, nil)
  end
end

do -- "Another character"
  local game = openPage({ character = { session = newGoldSession() } })
  game.list("Item highlight").choose("White frame")
  game.list("Text Size").choose("Large")
  game.click("Open with the bags")
  game.click("Item signs")
  game.click("Gold tracker")
  local saved = game.leave()
  local other = openPage({ account = saved.account })
  expectEqual("the page of another character", other.read(), "off, off, < White frame >, on, on, < Large >, gray")
  other.openBag(true)
  expectEqual("the signs of another character", other.countBagSigns() .. " " .. other.signs(), "0 " .. UNSIGNED)
  other.click("XP tracker")
  local back = openPage({ account = other.leave().account, character = saved.character })
  expectEqual("the first character again", back.read(),
    "off, off, < White frame >, off (" .. KEPT .. "), on, < Large >, gray")
end

-- What each choice does, while the page stays open

do
  local game = openPage({ character = { session = newGoldSession(), xpSession = newXPSession() } })
  game.openBag(true)
  expectEqual("the bags open", game.openWindows(), "Panel Tracker XP")
  game.openBag(false)
  game.click("Open with the bags")
  game.openBag(true)
  expectEqual("the bags open, switched off", game.openWindows(), "Tracker XP")
  game.type("")
  expectEqual("opened by command", game.openWindows(), "Panel Tracker XP")

  expectEqual("texts at first", game.textHeights(), "12 12")
  game.list("Text Size").choose("Gigantic")
  expectEqual("texts at Gigantic", game.textHeights(), "18 24") -- the title grows half as fast
  game.setScale(2)
  expectEqual("texts at Gigantic, the game at 200%", game.textHeights(), "18 24")
  game.list("Text Size").choose("Medium")
  expectEqual("texts at Medium, the game at 200%", game.textHeights(), "12 12")
  game.list("Text Size").choose("Same as the game")
  expectEqual("texts as in the game, which is at 200%", game.textHeights(), "18 24")
  game.setScale(1)

  for index, look in ipairs({ "* .", "+ .", "# .", "_ .", "_ _" }) do
    game.list("Item highlight").choose(LOOKS[index])
    game.pointAt(game.panelRow())
    expectEqual("the bags with " .. LOOKS[index], game.bagSlots(), look)
    game.pointAt(nil)
    expectEqual("the bags without the mouse", game.bagSlots(), "_ _")
  end

  expectEqual("buttons on the bag panel", game.panelButtons(), "Gold XP")
  game.click("Gold tracker")
  expectEqual("buttons without gold", game.panelButtons(), "XP")
  expectEqual("windows without gold", game.openWindows(), "Panel XP")
  game.click("XP tracker")
  expectEqual("buttons without both", game.panelButtons(), "")
  expectEqual("windows without both", game.openWindows(), "Panel")
  game.click("Gold tracker")
  game.click("XP tracker")
  expectEqual("buttons with both again", game.panelButtons(), "Gold XP")
  expectEqual("windows with both again", game.openWindows(), "Panel Tracker XP")
end

-- "Switching beside open bags": at once, so nothing waits for the next frame.
for _, act in ipairs({ "click", "clickLabel" }) do
  local game = openPage()
  game.openBag(true)
  local slots = game.slots()
  for _ = 1, 2 do
    expectEqual("signs that are on, after " .. act, game.countBagSigns() .. " " .. game.signs(), "1 " .. SIGNED)
    game[act]("Item signs")
    expectEqual("signs that are off, after " .. act, game.countBagSigns() .. " " .. game.signs(), "0 " .. UNSIGNED)
    expectEqual("the slots without signs, after " .. act, game.slots(), slots)
    game[act]("Item signs")
    expectEqual("the slots with signs, after " .. act, game.slots(), slots)
  end
end

-- The notes beside the trackers

-- gold, xp: the saved sessions, nil for none. isOpen: whether both windows are open.
for _, isOpen in ipairs({ true, false }) do
  local at = isOpen and ", windows open" or ", windows closed"
  local function newPage(gold, xp, arrival, fields)
    return openPage({ character = {
      session = gold, trackerWindow = { isOpen = isOpen }, xpSession = xp, xpWindow = { isOpen = isOpen },
    } }, arrival, fields)
  end
  local function expectNotes(name, game, gold, xp)
    expectEqual("note of gold, " .. name .. at, game.note("Gold tracker"), gold)
    expectEqual("note of XP, " .. name .. at, game.note("XP tracker"), xp)
  end
  local function switchBoth(game)
    game.click("Gold tracker")
    game.click("XP tracker")
  end

  local game = newPage()
  expectNotes("no session", game, "", "")
  switchBoth(game)
  expectNotes("no session, off", game, HISTORY_KEPT, HISTORY_KEPT)
  switchBoth(game)
  expectNotes("no session, on again", game, "", "")

  game = newPage(newGoldSession({ runningSince = 7 }), newXPSession({ runningSince = 7 }), "reload")
  expectNotes("running", game, "", "")
  switchBoth(game)
  expectNotes("running, switched off", game, KEPT, KEPT)
  expectEqual("windows, switched off" .. at, game.openWindows(), "")
  switchBoth(game)
  expectNotes("running, switched off and on again", game, PAUSED, PAUSED)
  expectEqual("windows, switched on again" .. at, game.openWindows(), isOpen and "Tracker XP" or "")

  game = newPage(newGoldSession(), newXPSession())
  expectNotes("paused", game, PAUSED, PAUSED)
  switchBoth(game)
  expectNotes("paused, switched off", game, KEPT, KEPT)
  switchBoth(game)
  expectNotes("paused, on again", game, PAUSED, PAUSED)

  -- "Paused by the login"
  game = newPage(newGoldSession({ runningSince = 7 }), newXPSession({ runningSince = 7 }), "login")
  expectNotes("running at the last logout", game, PAUSED, PAUSED)

  -- "Stopped at the highest level"
  game = newPage(newGoldSession(), newXPSession({ level = 60 }), "login", { level = 60 })
  expectNotes("at the highest level", game, PAUSED, "")
  switchBoth(game)
  expectNotes("at the highest level, off", game, KEPT, KEPT)
  switchBoth(game)
  expectNotes("at the highest level, on again", game, PAUSED, "")
  game = newPage(nil, newXPSession({ level = 59, runningSince = 7 }), "reload", { level = 59 })
  expectNotes("one level below, running", game, "", "")
  game.reachLevel(60)
  expectEqual("the session has stopped by itself" .. at, game.character().xpSession.runningSince, nil)
  expectNotes("the highest level is reached", game, "", "")

  -- The same while the player has paused the session. Behind a closed window only the page hears of it.
  game = newPage(nil, newXPSession({ level = 58 }), "login", { level = 58 })
  expectNotes("two levels below, paused", game, "", PAUSED)
  game.reachLevel(59)
  expectNotes("one level below, paused", game, "", PAUSED)
  local before = copy(game.character())
  game.reachLevel(60)
  expectNotes("the highest level is reached, paused", game, "", "")
  expectEqual("sounds of the new levels" .. at, game.takeSounds(), "")
  expectSameTable("saved at the highest level" .. at, before, game.character())
end

-- What comes while both trackers are switched off on the page is not counted, neither at once nor later.
for _, isOpen in ipairs({ true, false }) do
  local at = isOpen and ", windows open" or ", windows closed"
  local game = openPage({ character = {
    session = newGoldSession({ runningSince = 7 }), trackerWindow = { isOpen = isOpen },
    xpSession = newXPSession({ runningSince = 7 }), xpWindow = { isOpen = isOpen },
  } }, "reload")
  local function expectCounted(name, coins, kills, others)
    local character = game.character()
    expectEqual("coins, " .. name .. at, character.session.coins, coins)
    expectEqual("XP of kills, " .. name .. at, character.xpSession.kills, kills)
    expectEqual("other XP, " .. name .. at, character.xpSession.other, others)
  end
  local function earn()
    game.lootSilver(5)
    game.kill(50)
  end
  local function switchBoth()
    game.click("Gold tracker")
    game.click("XP tracker")
  end

  earn()
  expectCounted("before", 15500, 4050, 500)
  switchBoth()
  local before = copy(game.character())
  earn()
  expectSameTable("saved while both are off" .. at, before, game.character())
  switchBoth()
  if not isOpen then
    game.type("tracker")
    game.type("xp")
  end
  game.press("Resume", game.BaggregateTracker)
  game.press("Resume", game.BaggregateXP)
  expectCounted("switched on and resumed", 15500, 4050, 500)
  earn()
  expectCounted("afterwards", 16000, 4100, 500)
end

-- "Resumed beside the open page", with every button of the large form and with the one of the small form
for label, frame in pairs({ ["Gold tracker"] = "BaggregateTracker", ["XP tracker"] = "BaggregateXP" }) do
  local game = openPage({ character = { trackerWindow = { isOpen = true }, xpWindow = { isOpen = true } } })
  local window = game[frame]
  for _, step in ipairs({
    { "Start", "" }, { "Pause", PAUSED }, { "Resume", "" }, { "Pause", PAUSED }, { "Reset", "" }, { "Start", "" },
    { "Reset", "" },
  }) do
    game.press(step[1], window)
    expectEqual(("note of %s after %s"):format(label, step[1]), game.note(label), step[2])
  end
  game.clickArrow(window, "Minimize")
  for _, note in ipairs({ "", PAUSED, "", PAUSED }) do
    game.clickPlay(window)
    expectEqual("note of " .. label .. " after a click in the small form", game.note(label), note)
  end

  -- Nothing is drawn on a closed page, nor while another one is shown.
  for way, leave in pairs({ closed = game.options.close, ["another page"] = game.options.showAnother }) do
    game.options.show()
    local before = game.read()
    leave()
    game.clickPlay(window)
    expectEqual(("the page after a click, %s, %s"):format(label, way), game.read(), before)
    game.options.show()
    expectEqual(("the page is shown again, %s, %s"):format(label, way), game.note(label), "")
    game.clickPlay(window)
    expectEqual(("the note is back, %s, %s"):format(label, way), game.note(label), PAUSED)
  end
end

-- The tooltips and the light strip

local MOVES = "Moves the bag panel and this character's trackers and histories back to where they stood at first."
local NOTHING_MOVED = "You have not moved any window."
local SIGNS_EXPLAINED = "Shows in your bags what each item is. The ring has the color of its quality."
local function white(text) return " |cffffffff" .. text .. "|r" end
local EXPLANATIONS = {
  ["Open with the bags"] = "The bag panel opens and closes together with your bags. When this is off, open it with "
    .. "the coin at the top of your backpack or with /baggregate.",
  ["Item signs"] = table.concat({
    SIGNS_EXPLAINED,
    "<Crosshair_Attack_32 14x14>" .. white("Weapons"),
    "<Warfronts-BaseMapIcons-Empty-Armory 14x14>" .. white("Armor"),
    "<Mobile-Alchemy 14x14>" .. white("Consumables"),
    "<Mobile-Herbalism 14x14>" .. white("Reagents"),
    "<Crosshair_WorkOrders_32 14x14>" .. white("Recipes"),
    "<QuestNormal 14x14>" .. white("Quest Items"),
    "<checkmark-minimal 14x14>" .. white("Quest items left over"),
    "<Interface\\Icons\\INV_Misc_Key_14 14x14, 3 60 3 60 of 64x64>" .. white("Key"),
    "<gamepad-radial-icon-bags 14x14>" .. white("Bags"),
    "<bags-junkcoin 14x14>" .. white("Other gray items"),
    "<Crosshair_buy_32 14x14>" .. white("Everything else"),
    "<communities-icon-lock 11x14>" .. white("Soulbound"),
    "|cffffffffBoE: Binds when equipped|r",
  }, "\n"),
  ["Item highlight"] = "How the items of one quality stand out in your bags while you point at its row on the bag "
    .. "panel.",
  ["Gold tracker"] = "Counts the gold you farm. When this is off, nothing is counted, and its button, its window, its "
    .. "history and its part of the minimap entry are gone. A running session is paused and kept.",
  ["XP tracker"] = "Counts the XP you gain. When this is off, nothing is counted, and its button, its window, its "
    .. "history and its part of the minimap entry are gone. A running session is paused and kept.",
  ["Text Size"] = "For the bag panel, the trackers and both histories. The game's own setting is Text Scale under "
    .. "Accessibility.",
  ["Window positions"] = NOTHING_MOVED,
}
for label, explanation in pairs(EXPLANATIONS) do
  for _, way in ipairs({ "leaving", "closing the options", "choosing another page" }) do
    local game = openPage()
    local half = game.half(label)
    local control = label == "Window positions" and game.button("Reset Position")
      or (label == "Item highlight" or label == "Text Size") and game.list(label).Dropdown or game.box(label)
    for name, part in pairs({ ["the label"] = half, ["the control"] = control }) do
      local at = ("%s, %s, %s"):format(label, name, way)
      local strip = rawget(part, "HoverBackground") or half.parent.strip
      game.options.show()
      expectEqual("strip before, " .. at, strip:IsVisible(), false)
      game.pointAt(part)
      local text, place, owner = game.options.readTooltip()
      expectEqual("tooltip, " .. at, text, label .. " (white)\n" .. explanation .. " (gold)")
      expectEqual("place of the tooltip, " .. at, place, "ANCHOR_RIGHT -10 0")
      expectEqual("owner of the tooltip, " .. at, owner, half)
      expectEqual("strip, " .. at, strip:IsVisible(), true)
      if way == "leaving" then
        game.pointAt(nil)
      elseif way == "closing the options" then
        game.options.close()
      else
        game.options.showAnother()
      end
      expectEqual("tooltip afterwards, " .. at, game.options.readTooltip(), "")
      expectEqual("strip afterwards, " .. at, strip.shown, false)
      expectEqual("the tooltip of the game, " .. at, game.tooltip(), "")
    end
  end
end
do
  local game = openPage()
  game.pointAt(game.button("Defaults"))
  local text, place, owner = game.options.readTooltip()
  expectEqual("tooltip of Defaults", text,
    "Defaults (white)\nSets everything on this page back to how it was at first. (gold)")
  expectEqual("place of the tooltip of Defaults", place, "ANCHOR_BOTTOM 0 0")
  expectEqual("owner of the tooltip of Defaults", owner, game.button("Defaults"))
  game.pointAt(nil)
  expectEqual("tooltip of Defaults afterwards", game.options.readTooltip(), "")
  game.pointAt(game.button("Defaults"))
  game.options.close()
  expectEqual("tooltip of Defaults after closing", game.options.readTooltip(), "")
end

-- The gray button. A window can be dragged while the page is open, and nothing tells the page.
for _, name in ipairs({ "the label", "the button" }) do
  local game = openPage({ character = { session = newGoldSession() } })
  local button = game.button("Reset Position")
  local part = name == "the label" and game.half("Window positions") or button
  expectEqual("the button at first", button.isDisabled, true)
  game.drag(game.BaggregateTracker, 700, 600)
  game.pointAt(part)
  expectEqual("the button wakes up, by " .. name, button.isDisabled, false)
  expectEqual("tooltip after a drag, by " .. name, game.options.readTooltip(),
    "Window positions (white)\n" .. MOVES .. " (gold)")
  game.pointAt(nil)
  game.pressPage("Reset Position")
  game.boxes.BAGGREGATE_RESET_POSITION.press("Reset")
  expectEqual("the button after the reset", button.isDisabled, true)
  game.pointAt(part)
  expectEqual("tooltip after the reset, by " .. name, game.options.readTooltip(),
    "Window positions (white)\n" .. NOTHING_MOVED .. " (gold)")
end
for name, account in pairs({ side = { panelSide = "above" }, place = { panelPlace = { left = 5, bottom = 5 } } }) do
  expectEqual("the button with a chosen " .. name, openPage({ account = account }).button("Reset Position").isDisabled,
    false)
end

do -- the words come from the client, ours stay English
  local game = openPage(nil, "login", nil, {
    SETTINGS_DEFAULTS = "Standard", RESET_POSITION = "Position", PREVIEW = "Vorschau", OFF = "Aus",
    HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE = "Schrift", ACCESSIBILITY_LABEL = "Zugang",
    ACCESSIBILITY_FONT_SIZE_LABEL = "Skala", ACCESSIBILITY_FONT_SIZE_SMALL_LABEL = "Klein",
    ACCESSIBILITY_FONT_SIZE_MEDIUM_LABEL = "Mittel", ACCESSIBILITY_FONT_SIZE_LARGE_LABEL = "Gross",
    ACCESSIBILITY_FONT_SIZE_EXTRA_LARGE_LABEL = "Sehr gross", ACCESSIBILITY_FONT_SIZE_HUGE_LABEL = "Riesig",
    ACCESSIBILITY_FONT_SIZE_GIGANTIC_LABEL = "Gigantisch", ITEM_QUALITY3_DESC = "Rar",
    AUCTION_CATEGORY_WEAPONS = "Waffen", ARMOR = "Rüstung", BAG_FILTER_CONSUMABLES = "Verbrauchbare Gegenstände",
    BAG_FILTER_REAGENTS = "Reagenzien", AUCTION_CATEGORY_RECIPES = "Rezepte",
    BAG_FILTER_QUEST_ITEMS = "Questgegenstände", HUD_EDIT_MODE_BAGS_LABEL = "Taschen",
    ITEM_SOULBOUND = "Seelengebunden", ITEM_BIND_ON_EQUIP = "Wird beim Anlegen gebunden",
    C_Item = { GetItemClassInfo = function() return "Schlüssel" end },
  })
  expectEqual("looks in another language", game.list("Item highlight").readEntries(),
    "Glow, Strong glow, White frame, Only darken the rest, Aus")
  expectEqual("sizes in another language", game.list("Schrift").readEntries(),
    "Same as the game, Klein, Mittel, Gross, Sehr gross, Riesig, Gigantisch")
  game.pointAt(game.half("Schrift"))
  expectEqual("the tooltip in another language", game.options.readTooltip(), "Schrift (white)\n"
    .. "For the bag panel, the trackers and both histories. The game's own setting is Skala under Zugang. (gold)")
  for _, text in ipairs({ "Standard", "Position", "Vorschau", "Rar" }) do game.textIn(text) end
  game.pointAt(game.half("Item signs"))
  expectEqual("the list of signs in another language", game.options.readTooltip(), table.concat({
    "Item signs (white)",
    SIGNS_EXPLAINED,
    "<Crosshair_Attack_32 14x14>" .. white("Waffen"),
    "<Warfronts-BaseMapIcons-Empty-Armory 14x14>" .. white("Rüstung"),
    "<Mobile-Alchemy 14x14>" .. white("Verbrauchbare Gegenstände"),
    "<Mobile-Herbalism 14x14>" .. white("Reagenzien"),
    "<Crosshair_WorkOrders_32 14x14>" .. white("Rezepte"),
    "<QuestNormal 14x14>" .. white("Questgegenstände"),
    "<checkmark-minimal 14x14>" .. white("Quest items left over"),
    "<Interface\\Icons\\INV_Misc_Key_14 14x14, 3 60 3 60 of 64x64>" .. white("Schlüssel"),
    "<gamepad-radial-icon-bags 14x14>" .. white("Taschen"),
    "<bags-junkcoin 14x14>" .. white("Other gray items"),
    "<Crosshair_buy_32 14x14>" .. white("Everything else"),
    "<communities-icon-lock 11x14>" .. white("Seelengebunden"),
    "|cffffffffBoE: Wird beim Anlegen gebunden|r (gold)",
  }, "\n"))
end

-- The previews

do
  local game = openPage()
  expectEqual("the slots at first", game.slots(), GLOWING)
  expectEqual("the signs at first", game.signs(), SIGNED)
  local icons, lefts = {}, {}
  for _, slot in ipairs(game.childrenOf("Preview Item highlight", function(object)
    return object.width == SLOT_SIZE
  end)) do
    table.insert(lefts, game.measure(slot))
    for _, object in ipairs(game.created) do
      if object.parent == slot and object.file and object.file:find("Icons") then
        expectEqual("an icon covers its slot", object.covers, slot)
        table.insert(icons, (object.file:gsub("^Interface\\Icons\\", "")))
      elseif object.parent == slot and object.atlas then
        expectEqual("background of a slot", object.atlas, "bags-item-slot64")
        expectEqual("a background covers its slot", object.covers, slot)
      end
    end
  end
  expectEqual("the icons", table.concat(icons, " "), "INV_Misc_Bone_Skull_02 INV_Misc_Note_02 INV_Scroll_04 "
    .. "INV_Helmet_08 INV_Misc_Coin_02 INV_Sword_27")
  expectEqual("the places of the slots", table.concat(lefts, ", "), "267 229 37 37, 309 229 37 37, 351 229 37 37, "
    .. "393 229 37 37, 435 229 37 37, 477 229 37 37")

  -- "Another look", from each to each
  local looks = {
    GLOWING, (GLOWING:gsub("%*", "+")), (GLOWING:gsub("%*", "#")), (GLOWING:gsub("%*", "_")),
    "no border _, 0.66 _, 0.66 _, 0.2 _, no border _, 0.3 _",
  }
  for from in ipairs(LOOKS) do
    for to in ipairs(LOOKS) do
      game.list("Item highlight").choose(LOOKS[from])
      game.list("Item highlight").choose(LOOKS[to])
      local at = ("from %s to %s"):format(LOOKS[from], LOOKS[to])
      expectEqual("the slots, " .. at, game.slots(), looks[to])
      -- With Off nothing in the preview is dark.
      expectEqual("the signs, " .. at, game.signs(), LOOKS[to] == "Off" and SIGNED:gsub(" %.", "") or SIGNED)
    end
  end
  game.list("Item highlight").choose("Glow")

  -- "Another size"
  local places = game.measureAll()
  local row = game.childrenOf("Preview Text Size", function(object) return object.amount end)[1]
  expectEqual("icon of the sample", row.icon.file, "Interface\\Icons\\INV_Misc_PocketWatch_01")
  expectEqual("place of the icon", game.measure(row.icon), "264 510.5 24 24")
  expectEqual("fonts of the sample", row.name.font .. " " .. row.amount.font,
    "BaggregateFontNormal BaggregateFontNumber")
  for index, size in ipairs({ 1, 0.8571, 1, 1.1429, 1.4286, 1.7143, 2 }) do
    game.list("Text Size").choose(SIZES[index])
    expectEqual("the sample at " .. SIZES[index], game.sample(),
      ("Rare, 4g 20s, 0.3, %g %g"):format(12 * size, 14 * size))
    expectEqual("the page at " .. SIZES[index], game.measureAll(), places)
    local _, nameRight, top, bottom = game.edgesOf(row.name)
    local amountLeft, amountRight = game.edgesOf(row.amount)
    expectEqual("right end of the amount at " .. SIZES[index], amountRight - game.options.page:GetLeft(), 517)
    assert(nameRight < amountLeft and top - bottom < 53, "the sample does not fit at " .. SIZES[index])
  end
  game.list("Text Size").choose("Same as the game")
  game.setScale(2)
  expectEqual("the sample with the game at 200%", game.sample(), "Rare, 4g 20s, 0.3, 24 28")
  expectEqual("the page with the game at 200%", game.measureAll(), places)
end

do -- slots that had another size when the page was first drawn: game.slots() looks at the size of what lies over them
  local game = newGame()
  local function resize(size)
    for _, object in ipairs(game.created) do
      if object.glow then object.covers:SetSize(size, size) end
    end
  end
  resize(50)
  game.options.show()
  resize(SLOT_SIZE)
  game.list("Item highlight").choose("Strong glow")
  expectEqual("the slots after another size", game.slots(), (GLOWING:gsub("%*", "+")))
end

-- A changed color and colorblind mode, while the page is open and while it is closed
for _, isOpen in ipairs({ true, false }) do
  local at = isOpen and ", page open" or ", page closed"
  local game = openPage()
  local function change(act)
    if not isOpen then game.options.close() end
    act()
    if not isOpen then game.options.show() end
  end
  change(function() game.changeColor(3, { r = 0.9, g = 0, b = 0 }) end)
  expectEqual("the slots with another color for Rare" .. at, game.slots(), (GLOWING:gsub("0%.3 %*", "0.9 *")))
  expectEqual("the sample with another color for Rare" .. at, game.sample(), "Rare, 4g 20s, 0.9, 12 14")
  change(function() game.changeColor(0, { r = 0.8, g = 0, b = 0 }) end)
  expectEqual("the slots with a color for Poor" .. at, game.slots(),
    "0.8 *, 0.66 ., 0.66 *, 0.2 *, 0.8 ., 0.9 *") -- the game gives them a border then too
  expectEqual("the signs with other colors for Poor and Rare" .. at, game.signs(),
    "coin 0.56, ! 0.07 ., check 0.07, shield 0.2 BoE, coin 0.56 ., sword 0.9 lock")
  change(function() game.setColorblind(true) end)
  expectEqual("the sample in colorblind mode" .. at, game.sample(), "Rare, 4 gold 20 silver, 0.9, 12 14")
  change(function() game.setColorblind(false) end)
  expectEqual("the sample without colorblind mode" .. at, game.sample(), "Rare, 4g 20s, 0.9, 12 14")
end

do -- a page that is not in sight costs nothing
  local game = newGame()
  expectEqual("listens before it was shown", game.isPageListening(), false)
  expectEqual("hears of a new level before", game.isHeard("PLAYER_LEVEL_CHANGED"), false)
  for _, leave in ipairs({ game.options.close, game.options.showAnother }) do
    game.options.show()
    expectEqual("listens while it is shown", game.isPageListening(), true)
    expectEqual("hears of a new level", game.isHeard("PLAYER_LEVEL_CHANGED"), true)
    leave()
    expectEqual("listens after it was shown", game.isPageListening(), false)
    expectEqual("hears of a new level afterwards", game.isHeard("PLAYER_LEVEL_CHANGED"), false)
  end
end

-- The bags and the preview do not touch each other, and the previews do not take the mouse.
for index, look in ipairs({ "* .", "+ .", "# .", "_ .", "_ _" }) do
  local game = openPage()
  game.openBag(true)
  game.list("Item highlight").choose(LOOKS[index])
  local slots = game.slots()
  game.pointAt(game.panelRow())
  expectEqual("the bags beside the page, " .. LOOKS[index], game.bagSlots(), look)
  expectEqual("the preview while pointing at a row, " .. LOOKS[index], game.slots(), slots)
  game.setColorblind(true) -- draws the page
  expectEqual("the bags after the page was drawn, " .. LOOKS[index], game.bagSlots(), look)
  game.pointAt(nil)
  expectEqual("the preview after pointing at a row, " .. LOOKS[index], game.slots(), slots)
  expectEqual("the bags after pointing at a row, " .. LOOKS[index], game.bagSlots(), "_ _")
end
do
  local game = openPage()
  for _, label in ipairs({ "Preview Item highlight", "Preview Text Size" }) do
    local parts = game.childrenOf(label, function() return true end)
    assert(#parts > 3, label .. " is empty")
    for _, object in ipairs(parts) do
      assert(not object.takesMouse and not object.scripts.OnEnter and not object.scripts.OnMouseUp
        and not object.scripts.OnClick, label .. " takes the mouse")
    end
  end
end

-- The questions

local RESET_TEXT = "Reset the window positions?\n\nThe places you chose for the bag panel, the trackers and both "
  .. "histories are lost."
local DEFAULTS_TEXT = "Reset the settings on this page?\n\nThe tracker switches are reset for this character only. "
  .. "Filter, window positions, sessions and both histories stay."
local QUESTIONS = {
  ["Reset Position"] = { "BAGGREGATE_RESET_POSITION", RESET_TEXT },
  Defaults = { "BAGGREGATE_DEFAULTS", DEFAULTS_TEXT },
}

-- A player who has changed everything: every setting, Filter, the places of all windows and both sessions.
-- isGoldOpen: whether the gold tracker was open when it was switched off.
local function openChanged(isGoldOpen)
  local game = openPage({
    account = {
      opensWithBags = false, itemSigns = false, highlight = "off", textSize = "gigantic", panelSide = "above",
      panelPlace = { left = 5, bottom = 6 }, hiddenQualities = { [0] = true },
      history = { {
        startedAt = 1797854400, zone = "Felwood", character = "Anna", seconds = 3600, copper = 500000,
        isIncomplete = false,
      } },
      xpHistory = { {
        startedAt = 1797854400, zone = "Westfall", character = "Berta", seconds = 3600, kills = 5000, quests = 1000,
        other = 0, startLevel = 14, level = 15,
      } },
    },
    character = {
      session = newGoldSession(), trackerWindow = { isOpen = isGoldOpen, isSmall = true, isOff = true },
      xpSession = newXPSession(), xpWindow = { isOpen = false, isOff = true },
    },
  })
  game.takeSounds()
  return game
end
-- Every open question
local function readQuestions(game)
  local texts = {}
  for name, question in pairs(QUESTIONS) do
    if game.boxes[question[1] ].isOpen then
      expectEqual("the text of " .. name, game.boxes[question[1] ].text, question[2])
      table.insert(texts, name)
    end
  end
  assert(#texts <= 1, "two questions of the page at once")
  return texts[1] or ""
end

for name, case in pairs(QUESTIONS) do
  local game = openChanged(true)
  local before, places, windows = game.read(), game.places(), game.openWindows()
  local account, character = copy(game.account()), copy(game.character())
  local box = game.boxes[case[1] ]
  for count, answer in ipairs({ "Cancel", "Escape", "closing", "another page", "Cancel" }) do -- asks every time
    game.options.show()
    game.pressPage(name)
    expectEqual("the question of " .. name, readQuestions(game), name)
    expectEqual("how often it asked, " .. name, box.count, count)
    expectEqual("nothing has happened yet, " .. name, game.read(), before)
    if answer == "Cancel" then
      box.press("Cancel")
      expectEqual("the options after Cancel, " .. name, game.options.isOpen(), true)
    elseif answer == "Escape" then
      game.escape()
      expectEqual("the options after the first Escape, " .. name, game.options.isOpen(), true)
    elseif answer == "closing" then
      game.options.close()
    else
      game.options.showAnother()
    end
    expectEqual(("the question of %s after %s"):format(name, answer), readQuestions(game), "")
    expectEqual(("the page of %s after %s"):format(name, answer), game.read(), before)
    expectEqual(("the places of %s after %s"):format(name, answer), game.places(), places)
    expectEqual(("the windows of %s after %s"):format(name, answer), game.openWindows(), windows)
    expectSameTable(("account, %s, %s"):format(name, answer), account, game.account())
    expectSameTable(("character, %s, %s"):format(name, answer), character, game.character())
  end

  local question = box.question
  expectEqual("buttons of " .. name, question.button1 .. " " .. question.button2, "Reset Cancel")
  expectEqual("a third button of " .. name, question.button3, nil)
  expectEqual("time limit of " .. name, question.timeout, 0)
  expectEqual("while dead, " .. name, question.whileDead, true)
  -- It takes the mouse and the keys of the whole screen, also in a fight.
  for _, flag in ipairs({ "fullScreenCover", "exclusive", "multiple" }) do
    expectEqual(flag .. " of " .. name, question[flag], nil)
  end

  -- "Both buttons"
  local other = name == "Defaults" and "Reset Position" or "Defaults"
  game.options.show()
  game.pressPage(name)
  game.pressPage(other)
  expectEqual("the question after both buttons", readQuestions(game), other)
  game.pressPage(name)
  expectEqual("the question after both buttons and the first again", readQuestions(game), name)
  expectSameTable("account after both buttons", account, game.account())
end

-- Defaults, confirmed on the page, and as the game does it for "All Settings": on this page, on another one, with the
-- options never opened at this page before, and in a fight. It has asked by then.
for name, act in pairs({
  Confirmed = function(game)
    game.pressPage("Defaults")
    expectEqual("answer of the box", game.boxes.BAGGREGATE_DEFAULTS.press("Reset"), nil)
    expectEqual("the question after Reset", readQuestions(game), "")
  end,
  ["All Settings"] = function(game) game.options.page:OnDefault() end,
  ["All Settings on another page"] = function(game)
    game.options.showAnother()
    game.options.page:OnDefault()
  end,
  ["All Settings with the options closed"] = function(game)
    game.options.close()
    game.options.page:OnDefault()
  end,
  ["All Settings in a fight"] = function(game)
    game.options.isInFight = true
    game.options.page:OnDefault()
  end,
}) do
  for _, isGoldOpen in ipairs({ true, false }) do
    local at = name .. (isGoldOpen and ", gold open before" or ", gold closed before")
    local game = openChanged(isGoldOpen)
    expectEqual("the page before, " .. at, game.read(),
      ("off, off, < Off, off (%s), off (%s), < Gigantic, can be reset"):format(KEPT, KEPT))
    expectEqual("the signs before, " .. at, game.signs(), UNSIGNED)
    local account, character = game.account(), game.character()
    local kept, contents = {}, {}
    for _, field in ipairs({ "hiddenQualities", "panelPlace", "history", "xpHistory" }) do
      kept[field] = account[field]
    end
    for _, field in ipairs({ "session", "xpSession", "trackerWindow", "xpWindow" }) do
      kept[field] = character[field]
    end
    for field, value in pairs(kept) do contents[field] = copy(value) end
    contents.trackerWindow.isOff, contents.xpWindow.isOff = nil, nil

    act(game)
    local wasAsked = name == "Confirmed" and 1 or 0
    expectEqual("questions, " .. at, game.boxes.BAGGREGATE_DEFAULTS.count, wasAsked)
    expectEqual("sounds, " .. at, game.takeSounds(), "")
    for _, field in ipairs({ "opensWithBags", "itemSigns", "highlight", "textSize" }) do
      expectEqual(field .. " after " .. at, account[field], nil)
    end
    expectEqual("panelSide after " .. at, account.panelSide, "above")
    for field, value in pairs(kept) do
      local now = account[field]
      if now == nil then now = character[field] end
      assert(now == value, field .. " is another table after " .. at)
      expectSameTable(field .. " after " .. at, contents[field], value)
    end
    expectEqual("windows after " .. at, game.openWindows(), isGoldOpen and "Tracker" or "")
    game.options.show()
    expectEqual("the page after " .. at, game.read(),
      ("on, on, Glow >, on (%s), on (%s), Same as the game >, can be reset"):format(PAUSED, PAUSED))
    expectEqual("the preview after " .. at, game.slots() .. " " .. game.signs(), GLOWING .. " " .. SIGNED)
    game.openBag(true)
    expectEqual("the signs in the bags after " .. at, game.countBagSigns(), 1)
    expectEqual("the bags after " .. at, game.openWindows(), isGoldOpen and "Panel Tracker" or "Panel")
    expectEqual("buttons after " .. at, game.panelButtons(), "Gold XP")
    expectEqual("the texts after " .. at, game.textHeights(), "12 12")
  end
end

-- Defaults beside open bags: the signs are there at once.
for _, isShown in ipairs({ true, false }) do
  local game = newGame({ account = { itemSigns = false } })
  if isShown then game.options.show() end
  game.openBag(true)
  expectEqual("signs in the bags before Defaults", game.countBagSigns(), 0)
  game.options.page:OnDefault()
  expectEqual("signs in the bags after Defaults", game.countBagSigns(), 1)
end

do -- "All Settings" when nothing was ever chosen, and the page was never shown
  local game = newGame({ character = { session = newGoldSession() } })
  local account, character, places = copy(game.account()), copy(game.character()), game.places()
  game.options.page:OnDefault()
  expectSameTable("account after nothing to reset", account, game.account())
  expectSameTable("character after nothing to reset", character, game.character())
  expectEqual("places after nothing to reset", game.places(), places)
end

do -- Reset Position, confirmed, with all windows dragged and open
  local game = openPage({ character = { session = newGoldSession(), xpSession = newXPSession() } })
  game.type("")
  game.press("History", game.BaggregateTracker)
  local first = game.places()
  for index, name in ipairs({ "BaggregateTracker", "BaggregateXP", "BaggregateHistory" }) do
    game.drag(game[name], 100 * index, 760 - 50 * index)
  end
  game.account().panelPlace = { left = 5, bottom = 6 }
  assert(game.places() ~= first, "the windows have not moved")
  game.click("Open with the bags")
  game.pressPage("Reset Position")
  game.boxes.BAGGREGATE_RESET_POSITION.press("Reset")
  expectEqual("the question after its Reset", readQuestions(game), "")
  expectEqual("the places after the reset", game.places(), first)
  expectEqual("the chosen place after the reset", game.account().panelPlace, nil)
  expectEqual("the page after the reset", game.read(),
    ("off, on, Glow >, on (%s), on (%s), Same as the game >, gray"):format(PAUSED, PAUSED))
end

-- The ways to the page

local WAYS = {
  ["By command"] = function(game) game.type("options") end,
  ["By command, in capitals"] = function(game) game.type("OPTIONS") end,
  ["From Filter"] = function(game) game.useFilter("Options") end,
  ["Right-click"] = function(game) game.clickEntry("RightButton") end,
}
for name, go in pairs(WAYS) do
  local game = newGame({ character = { session = newGoldSession(), xpSession = newXPSession() } })
  local windows = game.openWindows()
  go(game)
  expectEqual(name .. ", the page", game.options.page:IsVisible(), true)
  expectEqual(name .. ", the chat", #game.chat, 0)
  expectEqual(name .. ", the other windows", game.openWindows(), windows)
  expectEqual(name .. ", our sounds", game.takeSounds(), "")
  go(game)
  expectEqual(name .. ", twice", game.options.page:IsVisible(), true)

  -- "In a fight": also with the options closed again, at another page, and never opened
  for state, prepare in pairs({
    ["closed"] = function() game.options.close() end,
    ["at another page"] = function() game.options.showAnother() end,
    ["never opened"] = function() end,
  }) do
    game = newGame()
    if state ~= "never opened" then go(game) end
    prepare()
    local isOpen = game.options.isOpen()
    game.options.isInFight = true
    go(game)
    expectEqual(("%s in a fight, %s, the chat"):format(name, state), table.concat(game.chat, "\n"), IN_A_FIGHT)
    expectEqual(("%s in a fight, %s, the page"):format(name, state), game.options.page:IsVisible(), false)
    game.options.isInFight = false
    game.fire("PLAYER_REGEN_ENABLED")
    game.pass(60)
    expectEqual(("%s after a fight, %s, the page"):format(name, state), game.options.page:IsVisible(), false)
    expectEqual(("%s after a fight, %s, the options"):format(name, state), game.options.isOpen(), isOpen)
    expectEqual(("%s after a fight, %s, lines"):format(name, state), #game.chat, 1)
    go(game)
    expectEqual(("%s after a fight, %s, asked again"):format(name, state), game.options.page:IsVisible(), true)
  end
end
expectEqual("the menu of Filter", newGame().useFilter(),
  "Poor, Common, Uncommon, Rare, Epic, Legendary, ---, Options")

-- "A fight starts while the page is open", and "A fight starts" with a question
do
  local game = openPage({ character = { session = newGoldSession({ runningSince = 7 }) } }, "reload")
  game.options.isInFight = true
  game.fire("PLAYER_REGEN_DISABLED")
  game.pass(1)
  expectEqual("the page in a fight", game.options.page:IsVisible(), true)
  game.click("Open with the bags")
  game.click("Item signs")
  game.list("Item highlight").choose("Off")
  game.click("Gold tracker")
  game.click("XP tracker")
  game.list("Text Size").step(1)
  expectEqual("choices in a fight", game.read(),
    "off, off, < Off, off (" .. KEPT .. "), off (" .. HISTORY_KEPT .. "), < Small >, gray")
  game.pressPage("Defaults")
  game.boxes.BAGGREGATE_DEFAULTS.press("Reset")
  expectEqual("Defaults in a fight", game.read(),
    "on, on, Glow >, on (" .. PAUSED .. "), on, Same as the game >, gray")
  game.drag(game.BaggregateTracker, 700, 600)
  game.pointAt(game.half("Window positions"))
  game.pressPage("Reset Position")
  game.boxes.BAGGREGATE_RESET_POSITION.press("Reset")
  expectEqual("Reset Position in a fight", game.places(), "Tracker 16 511")

  game.options.isInFight = false
  for name, question in pairs(QUESTIONS) do
    for _, answer in ipairs({ "Cancel", "Reset" }) do
      game.drag(game.BaggregateTracker, 700, 600)
      game.pointAt(game.half("Window positions"))
      game.pressPage(name)
      game.options.isInFight = true
      game.fire("PLAYER_REGEN_DISABLED")
      expectEqual("the question when a fight starts", readQuestions(game), name)
      game.boxes[question[1] ].press(answer)
      expectEqual("the question after an answer in a fight", readQuestions(game), "")
      game.options.isInFight = false
    end
  end
  expectEqual("the chat after all that", #game.chat, 0)
end

-- "An earlier version in between": it plays with a session, and leaves in the file what it does not know.
for _, arrival in ipairs({ "login", "reload" }) do
  local game = openPage()
  game.click("Open with the bags")
  game.click("Item signs")
  game.list("Item highlight").choose("Off")
  game.list("Text Size").step(1)
  local CHOSEN = "off, off, < Off, on, on, < Small >, gray"
  expectEqual("choices before the earlier version", game.read(), CHOSEN)
  local saved = game.leave()
  saved.account.hiddenQualities[1] = true
  saved.account.history = { { startedAt = 5000, character = "Anna", seconds = 60, copper = 7, isIncomplete = false } }
  saved.character.session = newGoldSession()

  game = newGame(saved, arrival)
  game.openBag(true)
  expectEqual("signs in the bags after the earlier version", game.countBagSigns(), 0)
  game.options.show()
  expectEqual("choices after the earlier version", game.read(), (CHOSEN:gsub("on, on", "on (" .. PAUSED .. "), on")))
  expectEqual("the preview after the earlier version", game.signs(), UNSIGNED)
end

-- A player who touches nothing keeps everything. The tables are those of v0.0.5-alpha.

for name, change in pairs({
  ["both open"] = function() end,
  ["both closed"] = function(character)
    character.trackerWindow.isOpen, character.xpWindow.isOpen = false, false
  end,
  ["running"] = function(character)
    character.session.runningSince, character.xpSession.runningSince = 7, 8
  end,
  ["no sessions"] = function(character) character.session, character.xpSession = nil, nil end,
  ["older than v0.0.5-alpha"] = function(character, account)
    character.trackerWindow, character.xpWindow, account.panelSide, account.panelPlace = nil, nil, nil, nil
  end,
}) do
  for _, arrival in ipairs({ "login", "reload" }) do
    local account = {
      hiddenQualities = { [0] = true, [4] = true }, panelSide = "right", panelPlace = { left = 40, bottom = 30.5 },
      history = {
        { startedAt = 1797854400, zone = "Felwood", character = "Anna", seconds = 3600, copper = 500000,
          isIncomplete = false },
        { startedAt = 1797854000, character = "Berta", seconds = 60.5, copper = 7, isIncomplete = true },
      },
    }
    local character = {
      session = newGoldSession(), trackerWindow = { isOpen = true, isSmall = true },
      xpSession = newXPSession(), xpWindow = { isOpen = true, isSmall = false },
    }
    change(character, account)
    local saved = { account = account, character = character }
    local at = ("%s, %s"):format(name, arrival)

    local game = newGame(saved, arrival)
    game.openBag(true)
    expectEqual("signs in the bags after the update, " .. at, game.countBagSigns(), 1)
    game.openBag(false)
    game.options.show()
    for _, label in ipairs({
      "Open with the bags", "Item signs", "Item highlight", "XP tracker", "Window positions",
    }) do
      game.pointAt(game.half(label))
    end
    game.pointAt(nil)
    game.options.showAnother()
    game.options.show()
    game.pressPage("Defaults")
    game.boxes.BAGGREGATE_DEFAULTS.press("Cancel")
    game.options.close()
    game.useFilter()
    local left = game.leave()
    -- What the login itself changes, such as pausing a session, is the same without the page.
    expectSameTable("saved without the page, " .. at, newGame(saved, arrival).leave(), left)
    account.xpHistory = {} -- all that is new
    expectSameTable("the account, " .. at, account, left.account)
    if name ~= "running" and name ~= "older than v0.0.5-alpha" then
      expectSameTable("the character, " .. at, character, left.character)
    end
    for _, window in ipairs({ "trackerWindow", "xpWindow" }) do
      expectEqual("a new field in " .. window .. ", " .. at, left.character[window].isOff, nil)
    end
  end
end

print("options_test: ok")

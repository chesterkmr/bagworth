-- Run from the repo root: luajit tests/options_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions, opens the three pages of
-- the addon in the game's options, clicks and points at what is on them, answers their questions, and looks at what
-- they show and save and at what becomes of the other windows. Also at the ways to the pages, and in all windows and
-- on the first two pages at whether each place with a price from TradeSkillMaster says where that comes from. And at
-- the tooltips of these windows while the game hides their size and while something is dragged. What the TOC lets the
-- game save is copied from one login to the next. The stand-ins stop the test at any global name they do not have.

local standIns = dofile("tests/own_frames.lua")
local world = dofile("tests/world.lua")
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
local WINDOWS = { "BaggregatePriceRow", "BaggregateTracker", "BaggregateXP", "BaggregateHistory", "BaggregateLoot" }
-- The glows of new items: Blizzard_Colors/Mainline/ColorConstants.lua:52-61
local GLOWS = { [0] = "bags-glow-white", "bags-glow-white", "bags-glow-green", "bags-glow-blue" }
local SLOT_SIZE = 37
local TSM = "Auction prices" -- the label of its switch on the page of the price row
local TRACKER_TSM = "Gold tracker, " .. TSM -- the one on the first page, which has the same label
local NEAR_BEAM, RADAR = "Herbs and ore nearby", "Radar" -- the switches on the page Gathering
local COLOR, ARROW = "Beam color", "Arrow to the beam" -- the row of squares and the switch below the first of them
-- Where its prices come from: beside a switch that can be used, and at the end of both explanations
local CREDIT = "Pricing data from TradeSkillMaster (tradeskillmaster.com)"
local CREDIT_BELOW = "\n\nPricing data from TradeSkillMaster\ntradeskillmaster.com"
-- The signs of the first preview, by their picture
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

-- saved: { account, character, settings }, the two saved tables and the settings of the game that the beam borrows, as
-- in tests/world.lua, and hasMap, true with what gathering and the radar need of the game.
-- arrival: "login", also if left out, or "reload".
-- fields: what differs from a character of level 20 with 500 of 1,000 XP. texts: texts of the client that differ.
-- The bags hold one Uncommon item with a vendor price, in the first of two slots, until a test calls game.changeBags.
-- TradeSkillMaster is not installed until a test changes game.tsm, which newTSMGlobals describes.
local function newGame(saved, arrival, fields, texts)
  local game = { sounds = {}, chat = {}, scale = 1, isColorblind = false, isBagOpen = false }
  game.skills = { 182, 186 } -- Herbalism and Mining
  local now = 1000
  local function getTime() return now end
  local after, callBack = standIns.newAfter(getTime)
  local tickers, callbacks = {}, {}
  local hook, runHooks = standIns.newHooks()
  local tsmGlobals, tsm = standIns.newTSMGlobals()
  game.tsm = tsm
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
  standIns.addLetters(Own, getLineHeight, LETTER_WIDTH)
  local getTextWidth = Own.GetUnboundedStringWidthForText
  function Own:GetUnboundedStringWidthForText(text)
    -- Of the words in a grammar code only one is shown.
    return getTextWidth(self, standIns.dropCoins(text:gsub("|4(.-):.-;", "%1")))
  end
  function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end
  function Own:SetAtlas(atlas) self.atlas = atlas end
  function Own:SetBlendMode(mode) self.blendMode = mode end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetTextColor(...) self.textColor = table.concat({ ... }, " ") end
  function Own:SetValue(value) self.value = value end
  function Own:SetWordWrap(wraps) self.wraps = wraps end
  function Own:SetHitRectInsets(left, right, top, bottom) self.insets = { left, right, top, bottom } end
  -- A new parent changes the level of a frame, and maybe of all in it: Blizzard_SharedXMLBase/FrameUtil.lua:591-600
  function Own:SetParent(parent)
    self.parent = parent
    local function isInside(object) return object ~= nil and (object == self or isInside(rawget(object, "parent"))) end
    for _, object in ipairs(created) do
      if object.level and isInside(object) then object.level = nil end
    end
  end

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
    local units = game.isColorblind and { " gold", " silver", " copper" } or game.hasCoins and standIns.COINS
      or { "g", "s", "c" }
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
  local bagItems = {
    { bag = 0, slot = 1, itemID = 1, quality = 2, count = 1, isBound = true, classID = 2, price = 4200 },
  }

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = standIns.getType, tonumber = tonumber, table = table,
    math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    GetTime = getTime, GetServerTime = function() return 1797854400 end,
    GetRealZoneText = function() return "Westfall" end, UnitName = function() return "Anna" end,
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
    NORMAL_FONT_COLOR = gold, ColorManager = colorManager,
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", SELL_PRICE = "Sell Price",
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", bagMembers),
    ContainerFrame1 = standIns.newBagWindow("backpack", { IsVisible = function() return false end }),
    BankFrame = strict("BankFrame", { IsVisible = function() return false end }),
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    NUM_CONTAINER_FRAMES = 0,
    Enum = {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      AddOnRestrictionType = { Combat = 0 }, AddOnEnableState = { None = 0 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      ItemClass = { Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
      ItemBind = strict("Enum.ItemBind", { None = 0, OnEquip = 2, OnUse = 3 }),
    },
    C_Item = { GetItemClassInfo = standIns.getItemClassInfo },
    NineSliceUtil = { UpdateCornerCropping = doNothing }, SetCursor = doNothing,
    hooksecurefunc = hook,
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  local historyGlobals, _, boxes = standIns.newHistoryGlobals(createFrame, game)
  local rowGlobals, menu = standIns.newRowGlobals(game, createFrame, uiParent)
  for _, values in ipairs({
    historyGlobals, xpGlobals, tooltipGlobals, standIns.newOptionsGlobals(game, createFrame, uiParent),
    standIns.newButtonGlobals(game), (standIns.newSignGlobals()), standIns.texts.English, texts or {},
    rowGlobals, tsmGlobals,
  }) do
    for name, value in pairs(values) do globals[name] = value end
  end
  local hasMap = saved and saved.hasMap
  local settings = world.addSettings(game, globals, saved and saved.settings, function(name)
    if hasMap then game.onMapSetting(name) end
  end)
  world.addProfessions(game, globals)
  world.addMate(game, globals)
  if hasMap then
    world.addMap(game, globals, world.newDisk(), uiParent, after)
    game.useSettings(settings)
    game.uiParent = uiParent
    function Own:RegisterUnitEvent(event) self.events[event] = true end -- only the player's spells come here
    globals.IsResting = function() return false end
    globals.UnitIsDeadOrGhost = function() return false end
  end
  globals.C_Item, globals.Enum = strict("C_Item", globals.C_Item), strict("Enum", globals.Enum)

  -- Loading. The saved tables are there only when the files have run, and nothing may ask for them before.

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local watchers = {} -- of the bags
  local ns
  -- As in Bags.lua: a new list each time, which goes to everyone who watches.
  local function scan()
    if not next(watchers) then return end
    local items = copy(bagItems)
    ns.addTSMPrices(items)
    for _, callback in pairs(copy(watchers)) do callback(items) end
  end
  ns = {
    startBagWatch = function(owner, callback)
      watchers[owner] = callback
      scan()
    end,
    stopBagWatch = function(owner) watchers[owner] = nil end,
    scanBags = scan,
    getVendorPrice = function() return 50, 1, 0 end, -- Common, and it never binds
    readSlot = function(_, slot)
      return slot == 1 and { itemID = 1, quality = 2, count = 1, isBound = true, classID = 2 } or nil
    end,
  }
  local files = {}
  for _, file in ipairs(toc.files) do
    if not (saved and saved.lacks and saved.lacks[file]) then files[#files + 1] = file end
  end
  standIns.loadFiles(game, { files = files }, environment, ns, "Bags.lua")
  game.ns = ns

  function game.fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
    if hasMap then game.checkMistakes() end
  end
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  globals.BaggregateDB = copy(saved and saved.account)
  globals.BaggregateCharacterDB = copy(saved and saved.character)
  game.fire("ADDON_LOADED", "Baggregate")
  game.fire("PLAYER_ENTERING_WORLD", arrival ~= "reload", arrival == "reload")
  if hasMap then game.useLayout(world.newDisk().layout) end

  -- Logout or reload. Returns what the game has saved.
  function game.leave()
    game.fire("PLAYER_LOGOUT")
    return {
      account = toc.account.BaggregateDB and copy(globals.BaggregateDB),
      character = toc.character.BaggregateCharacterDB and copy(globals.BaggregateCharacterDB),
      settings = copy(settings),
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
  -- Whether this page listens to the changes of the two settings of the game that it shows, and to our Text Size. The
  -- page of the price row also watches the bags, for its preview.
  function game.isPageListening(page)
    local function hears(event) return callbacks[event] ~= nil and callbacks[event][page] ~= nil end
    local isListening, hasRow = hears("ColorManager.OnColorDataUpdated"), page == game.options.rowPage
    expectEqual("the page listens to all or to none", hears("colorblindMode"), isListening)
    expectEqual("the page listens to our Text Size", hears("Baggregate.TextSize"), isListening)
    expectEqual("the page watches the bags", watchers[page] ~= nil, hasRow and isListening)
    return isListening
  end
  -- Gives the bags other items, as startBagWatch in Bags.lua describes them.
  function game.changeBags(items)
    bagItems = items
    scan()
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
  game.pointer = standIns.newPointer(created, edgesOf, game.pointAt) -- by its place, where nothing overlaps
  function game.type(text) slashCommands.BAGGREGATE(text) end
  function game.pressKey() setfenv(assert(loadstring(standIns.readBindings()[1].code)), environment)() end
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
  -- Presses a button of a tracker or of the history.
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
  -- The button in front of Total, which opens the list of loot
  function game.clickList()
    for _, object in ipairs(created) do
      if object.frameType == "Button" and object.width == 20 and object:IsVisible() then
        return clickButton(object, "the list button")
      end
    end
    error("there is no list button")
  end
  function game.clickArrow(window, action) standIns.clickArrow(window, action) end
  function game.drag(window, left, top)
    window.scripts.OnDragStart(window, "LeftButton")
    window.points = { TOPLEFT = { relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = left, y = top } }
    window.scripts.OnDragStop(window)
  end
  function game.clickEntry(mouseButton) environment[toc.entry.click]("Baggregate", mouseButton) end -- at the minimap

  -- Opens the price row if it is closed, clicks its gear, and in the menu this entry, or for nil somewhere else.
  -- Returns what was in the menu, such as "[x] Gold tracker, [ ] XP tracker, line, Options". With both trackers
  -- switched off there is none. Leaves out the sounds of the menu, which are the game's.
  function game.useGear(choose)
    local wasOpen, sounds = ns.priceRow:IsShown(), game.sounds
    if not wasOpen then game.type("") end
    game.sounds = {}
    ns.priceRow.gear.pressByGame()
    local text = menu.read()
    if choose then menu.click(choose) else menu.close() end
    for _, sound in ipairs(game.sounds) do
      if not sound:find("^menu ") and sound ~= "entry" then table.insert(sounds, sound) end
    end
    game.sounds = sounds
    if not wasOpen then game.type("") end
    return text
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
  -- Gold per hour in the gold tracker, and behind a slash the second value if it is there
  function game.readTracker()
    local window = game.BaggregateTracker
    return window.number.text .. (window.secondLine:IsVisible() and " / " .. window.secondLine.sum.text or "")
  end
  -- The sums on top of the list of loot, then both values of its first line
  function game.readLoot()
    local window = game.BaggregateLoot
    assert(window:IsVisible(), "the list of loot is closed")
    local line = window.list.getRows()[1]
    local second = window.secondLine:IsVisible()
    expectEqual("the second column beside the second sum", line.second:IsVisible(), second)
    return window.number.text .. (second and " / " .. window.secondLine.sum.text or "") .. ", "
      .. line.vendor.text .. (second and " / " .. line.second.text or "")
  end
  -- How high the title of the gold tracker, the name in the price row and a text in one of our fonts are
  function game.textHeights()
    local text = uiParent:CreateFontString(nil, "ARTWORK", "BaggregateFontNormal")
    return ("%g %g %g"):format((getLineHeight(game.BaggregateTracker.title)), (getLineHeight(ns.priceRow.name)),
      (getLineHeight(text)))
  end
  game.tooltip, game.updateTooltip = tooltip.read, tooltip.update
  -- How large the client makes it from now on, and what of that it hides from addons, see newTooltip
  function game.sizeTooltip(width, height, hides)
    tooltip.width, tooltip.height, tooltip.hides = width, height, hides
  end

  -- The pages

  local mainPage, rowPage, gatheringPage = game.options.page, game.options.rowPage, game.options.gatheringPage

  local function find(what, accepts)
    for _, object in ipairs(created) do
      if accepts(object) then return object end
    end
    error("there is no " .. what)
  end
  -- rawget: what lies over a bag slot hangs on a window of the game, where the walk ends
  local function pageOf(object) -- nil outside of all
    while object ~= nil and object ~= mainPage and object ~= rowPage and object ~= gatheringPage do
      object = rawget(object, "parent")
    end
    return object
  end
  -- label: of the row, or for the previews "Item highlight" and "Text Size" with "Preview " before it
  local function rowOf(label)
    local above = label:match("^Preview (.+)")
    local function isLabel(object, text)
      local page = object.font ~= nil and object.parent ~= nil and object.parent.parent
      return object.text == text and (page == mainPage and label ~= TSM or page == rowPage and label ~= TRACKER_TSM
        or page == gatheringPage)
    end
    local row = find("row " .. label, function(object)
      return isLabel(object, above or label == TRACKER_TSM and TSM or label)
    end).parent
    if not above then return row end
    return find(label, function(object)
      return isLabel(object, "Preview") and row:GetTop() - object.parent:GetTop() == 35
    end).parent
  end
  local function partOf(label, what, accepts)
    local row = rowOf(label)
    return find(what .. " of " .. label, function(object) return object.parent == row and accepts(object) end)
  end
  function game.label(label) return rowOf(label).label end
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
  -- page: the first one if left out
  function game.button(word, page)
    return find("button " .. word, function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == word
        and pageOf(object) == (page or mainPage)
    end)
  end

  function game.click(label)
    local box = game.box(label)
    assert(box:IsVisible(), "there is no box in sight")
    if box:IsEnabled() then box:Click() end -- a disabled one hears nothing of a click
  end
  function game.clickLabel(label)
    local half = game.half(label)
    assert(half:IsVisible(), "there is no label in sight")
    half.scripts.OnMouseUp(half, "LeftButton")
  end
  function game.pressPage(word, page) clickButton(game.button(word, page), word) end

  -- What the pages show, also what they showed last when they are closed

  local function readBox(label) -- a note stands in brackets
    local note = game.note(label)
    return (game.box(label).isChecked and "on" or "off") .. (note ~= "" and " (" .. note .. ")" or "")
  end
  -- The same for a switch for TradeSkillMaster, with "gray" before it while the player cannot use it. Stops if only a
  -- part of it is gray, and if the note beside one that can be used does not say where the prices come from.
  -- label: TRACKER_TSM, or TSM if left out
  function game.readTSM(label)
    label = label or TSM
    local box = game.box(label)
    local isGray = box.isDisabled
    expectEqual("color of the label", game.label(label).textColor, isGray and "0.5 0.5 0.5" or "1 0.8 0")
    expectEqual("how much color the box has lost", box.desaturation, isGray and 1 or 0)
    if isGray then return "gray, " .. readBox(label) end
    expectEqual("the note beside the switch " .. label, game.note(label), CREDIT)
    return box.isChecked and "on" or "off"
  end
  -- The first page without its switch for TradeSkillMaster
  function game.read()
    return table.concat({
      readBox("Item signs"), game.list("Item highlight").read(), readBox("Gold tracker"), readBox("XP tracker"),
      game.list("Text Size").read(), game.button("Reset Position").isDisabled and "gray" or "can be reset",
    }, ", ")
  end
  -- The page of the price row, with the names of the signs that are in it
  function game.readRow()
    local names = {}
    for _, sign in ipairs(game.signBoxes()) do
      if sign.box.isChecked then table.insert(names, sign.name.text) end
    end
    return ("%s, %s, %s"):format(readBox("Open with the bags"), game.list("Size").read(), table.concat(names, "/"))
  end

  -- A switch on the page Gathering, with "gray" before it while the player cannot use it
  function game.readBox(label)
    local box = game.box(label)
    local isGray = box.isDisabled
    expectEqual("color of the label " .. label, game.label(label).textColor, isGray and "0.5 0.5 0.5" or "1 0.8 0")
    expectEqual("how much color this box has lost: " .. label, box.desaturation, isGray and 1 or 0)
    return (isGray and "gray, " or "") .. readBox(label)
  end
  function game.readBeam() return game.readBox(NEAR_BEAM) end

  -- The squares for the color of the beam, from left to right, each { button, edge, line, inside, bars }
  function game.squares()
    local row, squares = rowOf(COLOR), {}
    for _, button in ipairs(created) do
      if button.parent == row and button.frameType == "Button" then
        local square = { button = button, bars = {} }
        for _, part in ipairs(created) do
          if part.parent == button then
            local key = part.width == part.height and ({ [24] = "edge", [20] = "line", [18] = "inside" })[part.width]
            if key then square[key] = part else table.insert(square.bars, part) end
          end
        end
        table.insert(squares, square)
      end
    end
    return squares
  end
  -- What the player sees of them, such as "ffcc00 white, 4fd0ff, ...": the color, that of the edge if it is not black,
  -- and for the last one that of its plus. Stops if the row is only partly gray.
  function game.readSquares()
    local EDGES = {
      ["1 1 1"] = " white", ["0.54 0.54 0.54"] = " gray", ["0.79 0.73 0.56"] = " pointed", ["0 0 0"] = "",
    }
    local words, isGray = {}, game.label(COLOR).textColor == "0.5 0.5 0.5"
    for index, square in ipairs(game.squares()) do
      expectEqual("the thin line of a square", square.line.color, "0 0 0")
      expectEqual("can a square be clicked", square.button.isDisabled, isGray)
      local digits = square.inside.color:gsub("%S+", function(part)
        return ("%02x"):format(math.floor(part * 255 + 0.5))
      end):gsub(" ", "")
      words[index] = digits .. EDGES[square.edge.color]
      expectEqual("a plus in square " .. index, #square.bars, index == 6 and 2 or 0)
      if index == 6 then
        expectEqual("both bars of the plus", square.bars[1].color, square.bars[2].color)
        words[index] = words[index] .. " +" .. square.bars[1].color:match("%S+")
      end
    end
    local note = game.note(COLOR)
    return (isGray and "gray: " or "") .. table.concat(words, ", ") .. (note ~= "" and " (" .. note .. ")" or "")
  end
  -- name: of the color. As in the game, a press of the mouse outside of the palette ends that first.
  function game.clickSquare(name)
    game.options.palette.clickOutside()
    for index, color in ipairs(ns.BEAM_COLORS) do
      if color.name == name then
        local button = game.squares()[index].button
        assert(button:IsVisible(), "the square cannot be seen")
        if button:IsEnabled() then button.scripts.OnClick(button, "LeftButton") end
        return
      end
    end
    error("there is no color " .. name)
  end
  -- The colors of column, rays and both signs in the preview: the digits if all of them have the same one
  function game.previewColor()
    local box, seen, count, first = game.textIn("The light beam", gatheringPage).parent, {}, 0, nil
    for _, part in ipairs(created) do
      -- rawget: what lies over a bag slot hangs on a window of the game, where the walk ends
      local above, isInBox = part.tint and rawget(part, "parent"), false
      while above and not isInBox do
        isInBox = above == box
        above = rawget(above, "parent")
      end
      if isInBox then
        local file = (part.file or ""):match("[^\\]+$")
        local red, green, blue = part.tint:match("^(%S+) (%S+) (%S+)")
        local isLight = file == "Beam" and part.width == 24 or file == "BeamRay" and part.width == 3
        if isLight or file == "TempPortraitAlphaMask" and (part.width == 30 or part.width == 22) then
          local digits = ("%02x%02x%02x"):format(red * 255 + 0.5, green * 255 + 0.5, blue * 255 + 0.5)
          first, count = first or digits, count + 1
          seen[digits] = true
        end
      end
    end
    seen[first] = nil
    assert(next(seen) == nil, "the parts of the preview have different colors")
    expectEqual("parts of the preview with the color", count, 1 + 8 + 2) -- column, rays and two rings
    return first
  end

  -- The boxes for the signs of the price row, from top to bottom and from left to right, each { box, sign, name }
  function game.signBoxes()
    local signs = {}
    for _, object in ipairs(created) do
      if object.template == "SettingsCheckboxTemplate" and object.parent == rowPage then
        local function findIn(what, accepts)
          return find(what, function(part) return part.parent == object and accepts(part) end)
        end
        table.insert(signs, {
          box = object, name = findIn("name", function(part) return part.font == "GameFontNormal" end),
          sign = findIn("sign", function(part) return rawget(part, "rim") end),
        })
      end
    end
    return signs
  end
  function game.signBox(name)
    for _, sign in ipairs(game.signBoxes()) do
      if sign.name.text == name then return sign end
    end
    error("there is no box for " .. name)
  end
  -- Clicks a place on the page of the price row, from its upper left corner. Only what takes the mouse hears of it.
  function game.clickRowPage(x, y)
    local taker
    for _, object in ipairs(created) do
      local takesMouse = object.takesMouse or object.template == "SettingsCheckboxTemplate"
      if takesMouse and pageOf(object) == rowPage and object:IsVisible() then
        local left, right, top, bottom = edgesOf(object)
        local insets = object.insets or { 0, 0, 0, 0 }
        left, right = left - rowPage:GetLeft() + insets[1], right - rowPage:GetLeft() - insets[2]
        top, bottom = rowPage:GetTop() - top + insets[3], rowPage:GetTop() - bottom - insets[4]
        if x > left and x < right and y > top and y < bottom then
          assert(not taker, "two parts of the page want the same click")
          taker = object
        end
      end
    end
    if taker and taker.Click then taker:Click() end
  end

  -- Of a part of a page: left, top, width and height, from the upper left corner of the page
  function game.measure(object)
    local page = pageOf(object)
    local left, right, top, bottom = edgesOf(object)
    return ("%g %g %g %g"):format(left - page:GetLeft(), page:GetTop() - top, right - left, top - bottom)
  end
  -- Every part of the page that has a place, with its place, and how far down the lowest one reaches. Without the
  -- texts of the sample, which grow with our Text Size. A sign that is not in the price row has no place.
  function game.measureAll(page)
    local places, lowest = {}, 0
    page = page or mainPage
    for index, object in ipairs(created) do
      local isPlaced = (object.points or object.covers) and (page == mainPage or object:IsVisible())
      if pageOf(object.parent) == page and isPlaced and not (object.font or ""):find("^BaggregateFont") then
        table.insert(places, index .. ": " .. game.measure(object))
        lowest = math.max(lowest, page:GetTop() - select(4, edgesOf(object)))
      end
    end
    return table.concat(places, "\n"), lowest
  end
  function game.textIn(text, page)
    return find("text " .. text, function(object)
      return object.text == text and pageOf(object) == (page or mainPage)
    end)
  end

  -- The row in the preview of its page
  function game.previewRow()
    return find("preview of the price row", function(object)
      return rawget(object, "prices") and pageOf(object) == rowPage
    end)
  end
  -- Its plate, which reaches past it: left, top, width and height of its lowest layer, as game.measure says them. That
  -- layer has two pictures, one higher and one wider.
  function game.measurePlate()
    local row, left, right, top, bottom = game.previewRow(), math.huge, -math.huge, -math.huge, math.huge
    for _, object in ipairs(created) do
      if object.parent == row and object.color == "0 0 0 0.6" then
        local partLeft, partRight, partTop, partBottom = edgesOf(object)
        left, right = math.min(left, partLeft), math.max(right, partRight)
        top, bottom = math.max(top, partTop), math.min(bottom, partBottom)
      end
    end
    return ("%g %g %g %g"):format(left - rowPage:GetLeft(), rowPage:GetTop() - top, right - left, top - bottom)
  end
  -- What the middle of a price row says
  local function readMiddle(row)
    local parts, words = { row.name }, {}
    for _, price in ipairs(row.prices) do
      for _, field in ipairs({ "name", "sum", "word" }) do table.insert(parts, price[field]) end
    end
    table.insert(parts, row.sentence)
    for _, text in ipairs(parts) do
      if text:IsVisible() then table.insert(words, text.text) end
    end
    return table.concat(words, " ")
  end
  function game.readRealRow() return readMiddle(ns.priceRow) end -- the one above the bags
  -- Its place on the page, what its middle says, and the names of its signs, by the order of their boxes
  function game.readPreview()
    local row, names = game.previewRow(), {}
    for _, sign in ipairs(ns.rowSigns) do
      if row.signs[sign.key]:IsVisible() then table.insert(names, ns.getSignName(sign.key)) end
    end
    return ("%s: %s: %s"):format(game.measure(row), readMiddle(row), table.concat(names, "/"))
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
  -- The name of the sample, its amount, the red part of the color of its gray border, and how high both texts are
  function game.sample()
    local row = game.childrenOf("Preview Text Size", function(object) return object.amount end)[1]
    return ("%s, %s, %s, %g %g"):format(row.name.text, row.amount.text, row.border.tint:match("^%S+"),
      (getLineHeight(row.name)), (getLineHeight(row.amount)))
  end

  -- Where the player sees the right end of that amount, from the left edge of the page
  function game.sampleEnd()
    local row = game.childrenOf("Preview Text Size", function(object) return object.amount end)[1]
    local _, right = standIns.seeSum(row.amount, edgesOf, getLineHeight)
    return ("%.3f"):format(right - game.options.page:GetLeft())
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
  -- The sign Uncommon of the price row
  function game.rowSign() return ns.priceRow.signs[2] end

  game.created, game.boxes, game.edgesOf = created, boxes, edgesOf
  return game
end

-- Logs in and opens the first page.
local function openPage(...)
  local game = newGame(...)
  game.options.show()
  return game
end
-- The same with the page of the price row
local function openRowPage(...)
  local game = newGame(...)
  game.options.show(game.options.rowPage)
  return game
end

local PAUSED = "Your session is paused."
local KEPT, HISTORY_KEPT = "Your session is paused, and the history is kept.", "The history is kept."
local AT_FIRST = "on, Glow >, on, on, Same as the game >, gray" -- as game.read() says it
local RARITIES = "Poor/Common/Uncommon/Rare/Epic/Legendary"
local SIGNS_AT_FIRST = "Weapons/Armor/Consumables/Reagents/Recipes/Quest Items/" .. RARITIES
local ROW_AT_FIRST = "on, < 100% >, " .. SIGNS_AT_FIRST -- as game.readRow() says it
local IN_A_FIGHT = "Baggregate: You can't do that while in combat"

-- The first preview at first, as game.slots() and game.signs() say it. The colors are those of this test: 0.66 is the
-- gray of the bags. The rings of Poor and Common have 0.7 times their color.
local GLOWING = "no border *, 0.66 ., 0.66 *, 0.2 *, no border ., 0.3 *"
local SIGNED = "coin 0, ! 0.07 ., check 0.07, shield 0.2 BoE, coin 0 ., sword 0.3 lock"
local UNSIGNED = "none, none, none, none, none, none"

-- The places. Those of the first page are from the build sheet of extend-gold-tracker, how a row looks from that of
-- add-options-page, and the other page from those of add-highlight-row and space-price-row.

-- What both pages have alike. page: the page. name: what stands above it
local function expectHead(game, page, name)
  expectEqual("size of the page " .. name, page:GetWidth() .. " " .. page:GetHeight(), "665 601")
  local title = game.textIn(name, page)
  expectEqual("font of " .. name, title.font, "GameFontHighlightHuge")
  expectEqual("place of " .. name, game.measure(title), ("7 22 %g 20"):format(#name * 20 * LETTER_WIDTH))
  expectEqual("Defaults of " .. name, game.measure(game.button("Defaults", page)), "533 16 96 22")
  expectEqual("the line of " .. name, game.measure((function()
    for _, object in ipairs(game.created) do
      if object.atlas == "Options_HorizontalDivider" and object.parent == page then return object end
    end
  end)()), "17.5 50 630 1")
end
local function expectHeading(game, page, text, top)
  local heading = game.textIn(text, page)
  expectEqual("font of " .. text, heading.font, "GameFontHighlightLarge")
  expectEqual("place of " .. text, game.measure(heading), ("17 %g %g 16"):format(top, #text * 16 * LETTER_WIDTH))
end
-- rows, boxes, lists: [label] = upper edge of the row, for all rows, for those with a box and for those with a list
local function expectRows(game, page, rows, boxes, lists)
  for label, top in pairs(rows) do
    local text = game.label(label)
    -- The one that belongs to the row above it is smaller and stands 15 further to the right.
    local isChild = label == TRACKER_TSM or label == COLOR or label == ARROW
    expectEqual("page of " .. label, text.parent.parent, page)
    expectEqual("font of " .. label, text.font, isChild and "GameFontNormalSmall" or "GameFontNormal")
    expectEqual("place of " .. label, game.measure(text),
      isChild and ("62 %g 180.5 10"):format(top + 8) or ("47 %g 195.5 12"):format(top + 7))
    expectEqual(label .. " wraps", text.wraps, false)
    local half = game.half(label)
    expectEqual("row " .. label, game.measure(half.parent), ("10 %g 635 26"):format(top))
    expectEqual("half of " .. label, game.measure(half), ("10 %g 237.5 26"):format(top))
    expectEqual("strip of " .. label, game.measure(half.parent.strip), ("0 %g 640 26"):format(top))
    expectEqual("color of the strip of " .. label, half.parent.strip.color, "1 1 1 0.1")
  end
  for label, top in pairs(boxes) do
    expectEqual("box of " .. label, game.measure(game.box(label)), ("247.5 %g 30 29"):format(top - 1.5))
    expectEqual("strip of the box of " .. label, game.measure(game.box(label).HoverBackground),
      ("0 %g 640 26"):format(top))
  end
  for label, top in pairs(lists) do
    local list = game.list(label)
    -- 3 above the middle of the row, as on the pages of the game: Blizzard_SettingControls.lua:826
    expectEqual("list of " .. label, game.measure(list.Dropdown), ("281 %g 220 25"):format(top - 2.5))
    expectEqual("arrow back of " .. label, game.measure(list.DecrementButton), ("250 %g 26 25"):format(top - 2.5))
    expectEqual("arrow forward of " .. label, game.measure(list.IncrementButton), ("505 %g 26 25"):format(top - 2.5))
  end
end

do
  local game = openPage()
  local page = game.options.page
  expectEqual("name of the page", game.options.name, "Baggregate")
  expectEqual("the page at first", game.read(), AT_FIRST)
  expectHead(game, page, "Baggregate")
  -- Each heading stands 16 below the 194 and 415 where its part of the page begins.
  expectHeading(game, page, "Bags", 210)
  expectHeading(game, page, "This Character's Trackers", 431)
  local headings = 0
  for _, object in ipairs(game.created) do
    if object.font == "GameFontHighlightLarge" and object.parent == page then headings = headings + 1 end
  end
  expectEqual("headings of the first page, so none for all windows", headings, 2)
  expectRows(game, page, {
    ["Text Size"] = 62, ["Window positions"] = 159, ["Price row"] = 248, ["Item signs"] = 283,
    ["Item highlight"] = 318, ["Gold tracker"] = 469, [TRACKER_TSM] = 504, ["XP tracker"] = 539,
  }, { ["Item signs"] = 283, ["Gold tracker"] = 469, [TRACKER_TSM] = 504, ["XP tracker"] = 539 },
    { ["Text Size"] = 62, ["Item highlight"] = 318 })
  expectEqual("the button Options", game.measure(game.button("Options")), "287.5 250 200 22")
  expectEqual("Reset Position", game.measure(game.button("Reset Position")), "287.5 161 200 22")

  for label, top in pairs({ ["Preview Text Size"] = 97, ["Preview Item highlight"] = 353 }) do
    local texts = game.childrenOf(label, function(object) return object.text == "Preview" end)
    expectEqual("font of " .. label, texts[1].font, "GameFontNormalSmall")
    expectEqual("label of " .. label, game.measure(texts[1]), ("62 %g 180.5 10"):format(top + 21.5))
    local boxes = game.childrenOf(label, function(object) return object.template == "TooltipBackdropTemplate" end)
    expectEqual("boxes of " .. label, #boxes, 1)
    expectEqual("box of " .. label, game.measure(boxes[1]), ("250 %g 281 53"):format(top))
  end

  -- "In sight": the page is 601 high. The last row ends at 539 + 26 = 565, and its box is 29 high, so it reaches 1.5
  -- further down.
  expectEqual("the end of the last row", page:GetTop() - game.half("XP tracker").parent:GetBottom(), 565)
  local _, lowest = game.measureAll()
  expectEqual("the lowest edge", lowest, 566.5)
end

-- The names of the signs on the page of the price row, column by column. The sheet: from 368 on, 29 from line to line
local FIRST_SIGN_TOP = 368
local COLUMNS = {
  [47] = { "Weapons", "Armor", "Consumables", "Reagents", "Recipes", "Quest Items", "Leftover quest items" },
  [255] = { "Key", "Bags", "Other gray items", "Everything else", "Binds when equipped", "Soulbound" },
  [463] = { "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" },
}

do
  local game = openRowPage()
  local page = game.options.rowPage
  expectEqual("name of the page of the row", game.options.rowName, "Price Row")
  expectEqual("the page of the row at first", game.readRow(), ROW_AT_FIRST)
  expectHead(game, page, "Price Row")
  -- Each heading stands 16 below the 225 and 314 where its part of the page begins.
  expectHeading(game, page, "Prices in the Row", 241)
  expectHeading(game, page, "Signs in the Row", 330)
  expectRows(game, page, { ["Open with the bags"] = 155, Size = 190, [TSM] = 279 },
    { ["Open with the bags"] = 155, [TSM] = 279 }, { Size = 190 })

  local box = game.previewRow().parent
  expectEqual("frame of the preview", box.template, "TooltipBackdropTemplate")
  expectEqual("place of the preview", game.measure(box), "17 62 630 84")

  local count = 0
  for left, names in pairs(COLUMNS) do
    for index, name in ipairs(names) do
      local sign, top = game.signBox(name), FIRST_SIGN_TOP + 29 * (index - 1)
      local isLong = #name * 12 * LETTER_WIDTH > 143
      expectEqual("box of " .. name, game.measure(sign.box), ("%g %g 30 29"):format(left, top))
      expectEqual("sign of " .. name, game.measure(sign.sign), ("%g %g 21 21"):format(left + 34, top + 4))
      expectEqual("size of the sign of " .. name, sign.sign.width * sign.sign:GetScale(), 21)
      expectEqual("name " .. name, game.measure(sign.name), ("%g %g 143 %g"):format(left + 61,
        top + (isLong and 2.5 or 8.5), isLong and 24 or 12))
      count = count + 1
    end
  end
  expectEqual("boxes for signs", #game.signBoxes(), count)
  -- "In sight". The last line of the first column ends at 368 + 7 x 29 = 571. The page is 601 high: no scroll bar.
  local _, lowest = game.measureAll(page)
  expectEqual("the lowest edge of the page of the row", lowest, 571)
  local lastBottom = 0
  for _, part in ipairs({ { "the preview", box }, { "Open with the bags", game.half("Open with the bags").parent },
    { "Size", game.half("Size").parent }, { TSM, game.half(TSM).parent },
    { "Weapons", game.signBox("Weapons").box } }) do
    local name, frame = part[1], part[2]
    expectEqual(name .. " can be seen", frame:IsVisible(), true)
    local top = page:GetTop() - frame:GetTop()
    assert(top > lastBottom, name .. " stands above what comes before it")
    lastBottom = page:GetTop() - frame:GetBottom()
  end
end

-- The page Gathering, from the build sheet of mark-gathering-nodes. Its heading stands 16 below the 221 where its part
-- of the page begins, and its texts by their middle: from the mockup, a third of their height above their base line.
do
  local game = newGame()
  local page = game.options.gatheringPage
  game.options.show(page)
  expectHead(game, page, "Gathering")
  expectHeading(game, page, "Herbs, Ore and Fish", 237)
  expectRows(game, page, { [NEAR_BEAM] = 275, [COLOR] = 310, [ARROW] = 345, [RADAR] = 380 },
    { [NEAR_BEAM] = 275, [ARROW] = 345, [RADAR] = 380 }, {})
  expectEqual("the end of the last row of Gathering", page:GetTop() - game.half(RADAR).parent:GetBottom(), 406)
  local _, lowest = game.measureAll(page)
  expectEqual("the lowest edge of the page Gathering", lowest, 380 - 1.5 + 29) -- that of the box, which is not a row

  -- "Beam color", from the build sheet of add-skill-to-beam: squares of 20 with an edge of 2, 28 apart, from 252 313 on
  local squares = game.squares()
  expectEqual("how many squares", #squares, 6)
  for index, square in ipairs(squares) do
    local left = 252 + (index - 1) * 28
    expectEqual("what takes the click of square " .. index, game.measure(square.button),
      ("%g 310 28 26"):format(left - 4))
    expectEqual("edge of square " .. index, game.measure(square.edge), ("%g 311 24 24"):format(left - 2))
    expectEqual("thin line of square " .. index, game.measure(square.line), ("%g 313 20 20"):format(left))
    expectEqual("color of square " .. index, game.measure(square.inside), ("%g 314 18 18"):format(left + 1))
  end
  expectEqual("the plus", game.measure(squares[6].bars[1]) .. ", " .. game.measure(squares[6].bars[2]),
    "401 319 2 8, 398 322 8 2")
  local colorNote = game.childrenOf(COLOR, function(object) return object.font == "GameFontHighlightSmall" end)[1]
  expectEqual("the note about gray", game.measure(colorNote), "428 318 217 10")
  assert(#"Close to the gray of what is too hard." * 10 * LETTER_WIDTH <= 217, "the note about gray is too long")

  local box = game.textIn("The light beam", page).parent
  expectEqual("frame of the preview of the beam", box.template, "TooltipBackdropTemplate")
  expectEqual("place of the preview of the beam", game.measure(box), "17 62 630 150")
  local boxLeft, boxRight, boxTop, boxBottom = game.edgesOf(box)
  local texts, frames, signs = {}, {}, {}
  for _, object in ipairs(game.created) do
    if object.parent == box and object.font then
      local left, right, top, bottom = game.edgesOf(object)
      assert(left > boxLeft and right < boxRight and top < boxTop and bottom > boxBottom, object.text .. " is too long")
      table.insert(texts, ("%s: %s, %g %g"):format(object.text, object.font, left - boxLeft,
        boxTop - (top + bottom) / 2))
    elseif object.parent == box and object.frameType then
      local x, _, y = game.edgesOf(object)
      table.insert(frames, ("%g %g"):format(x + 0.5 - boxLeft, boxTop - y + 0.5))
      expectEqual("something in the preview takes the mouse", object.takesMouse, nil)
      -- A ring and a dot, each from below to above
      local discs = {}
      for _, part in ipairs(game.created) do
        if part.parent == object and part.font == nil and not part.frameType then
          local partLeft, partRight = game.edgesOf(part)
          local file = part.file and part.file:match("[^\\]+$")
          table.insert(discs, ("%s %.2f %s"):format(file, partRight - partLeft, part.tint or "own colors"))
        end
      end
      local look = table.concat(discs, ", ")
      if look:find("RadarRing") or look:find("^TempPortraitAlphaMask") and #discs == 4 then
        table.insert(signs, ("%g %g: %s"):format(x + 0.36 - boxLeft, boxTop - y + 0.36, look))
        frames[#frames] = nil
      end
    end
  end
  local RING_LOOK = "RadarRing 23.04 own colors"
  local DOT_LOOK = "TempPortraitAlphaMask 9.50 0.118 0.078 0 0.85, TempPortraitAlphaMask 8.64 0.922 0.749 0.11 1, "
    .. "TempPortraitAlphaMask 6.77 0.561 0.416 0.051 1, TempPortraitAlphaMask 5.47 1 0.878 0.29 1"
  expectEqual("the signs of the radar in the preview", table.concat(signs, "\n"), table.concat({
    "362 50: " .. RING_LOOK, "362 50: " .. DOT_LOOK, "362 75: " .. RING_LOOK, "362 100: " .. DOT_LOOK,
  }, "\n"))
  expectEqual("texts of the preview of the beam", table.concat(texts, "\n"), table.concat({
    "The light beam: GameFontNormal, 128 62",
    "On the herb or vein right by you,: GameFontHighlightSmall, 128 80",
    "up to about 15 yards away.: GameFontHighlightSmall, 128 94",
    "With rays: it can give a rare find, such as an Arcane Crystal.: GameFontHighlightSmall, 188 134",
    "On the radar: GameFontNormal, 384 28",
    "There now, at a known place: GameFontHighlightSmall, 384 50",
    "Nothing there now: GameFontHighlightSmall, 384 75",
    "There now, at a new place: GameFontHighlightSmall, 384 100",
  }, "\n"))
  expectEqual("the foot of the beam and the middle of the rays", table.concat(frames, ", "), "62 142, 172 134")
end

do -- a note stands beside its box and ends with the row
  local game = openPage({ character = { session = newGoldSession(), xpSession = newXPSession() } })
  for label, top in pairs({ ["Gold tracker"] = 469, ["XP tracker"] = 539 }) do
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
  itemSigns = { { nil, "on" }, { false, "off" }, { true, "on" }, { 0, "on" }, { "no", "on" }, { {}, "on" } },
  highlight = newCases(LOOKS, LOOK_WORDS), textSize = newCases(SIZES, SIZE_WORDS),
}) do
  for _, case in ipairs(cases) do
    local value, shown = case[1], case[2]
    local name = ("%s %s"):format(field, tostring(value))
    local game = openPage({ account = { [field] = value } })
    local expected = {
      itemSigns = field == "itemSigns" and shown or "on",
      highlight = field == "highlight" and shown or "Glow >",
      textSize = field == "textSize" and shown or "Same as the game >",
    }
    expectEqual("the page with " .. name, game.read(), ("%s, %s, on, on, %s, gray"):format(
      expected.itemSigns, expected.highlight, expected.textSize))
    if field == "itemSigns" then
      expectEqual("the signs with " .. name, game.signs(), shown == "on" and SIGNED or UNSIGNED)
    end
    game.options.close()
    expectSameTable("saved after looking at " .. name, value, game.leave().account[field])
  end
end
-- What the page of the price row shows for what is saved: the row "Open with the bags", the size and the signs
local ROW_SIZES = { 80, 90, 100, 110, 125, 150 }
local SIZE_READ = {
  [80] = "80% >", [90] = "< 90% >", [100] = "< 100% >", [110] = "< 110% >", [125] = "< 125% >", [150] = "< 150%",
}
do
  local function expectShown(field, value, opens, size, signs)
    local game = openRowPage({ account = { [field] = value } })
    local name = ("%s %s"):format(field, tostring(value))
    expectEqual("the page of the row with " .. name, game.readRow(), ("%s, %s, %s"):format(opens, size, signs))
    game.options.close()
    expectSameTable("saved after looking at " .. name, value, game.leave().account[field])
  end
  for _, value in ipairs({ false, true, 0, "no", {} }) do
    expectShown("opensWithBags", value, value == false and "off" or "on", "< 100% >", SIGNS_AT_FIRST)
  end
  for _, size in ipairs(ROW_SIZES) do expectShown("rowSize", size, "on", SIZE_READ[size], SIGNS_AT_FIRST) end
  for _, value in ipairs({ 200, "80", 0, true, false, {} }) do
    expectShown("rowSize", value, "on", "< 100% >", SIGNS_AT_FIRST)
  end
  for _, value in ipairs({ "weapon", 1, true, false, {}, { weapon = "no", key = 1, sparkle = true, [9] = false } }) do
    expectShown("rowSigns", value, "on", "< 100% >", SIGNS_AT_FIRST)
  end
  expectShown("rowSigns", { recipe = false, boe = true, leftover = true, [0] = false }, "on", "< 100% >",
    "Weapons/Armor/Consumables/Reagents/Quest Items/Leftover quest items/Binds when equipped/"
      .. "Common/Uncommon/Rare/Epic/Legendary")
end
for _, value in ipairs({ true, false, "true", 1, {} }) do
  local game = openPage({ character = { trackerWindow = { isOpen = false, isOff = value },
    xpWindow = { isOpen = false, isOff = value } } })
  local shown = value == true and ("off (%s), off (%s)"):format(HISTORY_KEPT, HISTORY_KEPT) or "on, on"
  expectEqual("the page with isOff " .. tostring(value), game.read(),
    "on, Glow >, " .. shown .. ", Same as the game >, gray")
  local saved = game.leave().character
  expectSameTable("isOff of gold after looking", value, saved.trackerWindow.isOff)
  expectSameTable("isOff of XP after looking", value, saved.xpWindow.isOff)
end

-- Each choice, with the list and with its arrows. The default saves nothing.
local PERCENTS = { "80%", "90%", "100%", "110%", "125%", "150%" }
for label, case in pairs({
  ["Item highlight"] = { "highlight", LOOKS, LOOK_WORDS, openPage, 1 },
  ["Text Size"] = { "textSize", SIZES, SIZE_WORDS, openPage, 1 },
  Size = { "rowSize", PERCENTS, { 80, 90, false, 110, 125, 150 }, openRowPage, 3 },
}) do
  local field, texts, words, open, default = unpack(case)
  local game = open()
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
  list.choose(texts[default])
  expectSameTable("the default of " .. label .. " saves nothing", before, game.account())

  list.choose(texts[1])
  for index = 2, #texts do
    list.step(1)
    expectChoice(label .. ", arrow forward", index)
  end
  for index = #texts - 1, 1, -1 do
    list.step(-1)
    expectChoice(label .. ", arrow back", index)
  end
  for _ = 2, default do list.step(1) end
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
    game.options.show(label == "Open with the bags" and game.options.rowPage or game.options.page)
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
  for _, label in ipairs({ "Price row", "Item highlight", "Text Size", "Window positions", "Size" }) do
    expectEqual("a click on the label " .. label, game.half(label).scripts.OnMouseUp, nil)
  end
end

do -- "Another character"
  local game = openPage({ character = { session = newGoldSession() } })
  game.list("Item highlight").choose("White frame")
  game.list("Text Size").choose("Large")
  game.click("Item signs")
  game.click("Gold tracker")
  game.options.show(game.options.rowPage)
  game.click("Open with the bags")
  game.list("Size").choose("80%")
  game.signBox("Key").box:Click()
  local saved = game.leave()
  local other = openPage({ account = saved.account })
  expectEqual("the page of another character", other.read(), "off, < White frame >, on, on, < Large >, gray")
  expectEqual("the page of the row of another character", openRowPage({ account = saved.account }).readRow(),
    "off, 80% >, Weapons/Armor/Consumables/Reagents/Recipes/Quest Items/Key/" .. RARITIES)
  other.openBag(true)
  expectEqual("the signs of another character", other.countBagSigns() .. " " .. other.signs(), "0 " .. UNSIGNED)
  other.click("XP tracker")
  local back = openPage({ account = other.leave().account, character = saved.character })
  expectEqual("the first character again", back.read(),
    "off, < White frame >, off (" .. KEPT .. "), on, < Large >, gray")
end

-- What each choice does, while the page stays open

do
  local game = openPage({ character = { session = newGoldSession(), xpSession = newXPSession() } })
  game.openBag(true)
  expectEqual("the bags open", game.openWindows(), "PriceRow Tracker XP")
  game.openBag(false)
  game.options.show(game.options.rowPage)
  game.click("Open with the bags")
  game.options.show()
  game.openBag(true)
  expectEqual("the bags open, switched off", game.openWindows(), "Tracker XP")
  game.type("")
  expectEqual("opened by command", game.openWindows(), "PriceRow Tracker XP")

  expectEqual("texts at first", game.textHeights(), "12 10 12")
  game.list("Text Size").choose("Gigantic")
  -- The title grows half as fast. In the row above one bag "None in your bags" needs 170 at a height of 20 and has 164,
  -- so there the name is 20 x 164 / 170 high.
  expectEqual("texts at Gigantic", game.textHeights(), "18 19.2941 24")
  game.setScale(2)
  expectEqual("texts at Gigantic, the game at 200%", game.textHeights(), "18 19.2941 24")
  game.list("Text Size").choose("Medium")
  expectEqual("texts at Medium, the game at 200%", game.textHeights(), "12 10 12")
  game.list("Text Size").choose("Same as the game")
  expectEqual("texts as in the game, which is at 200%", game.textHeights(), "18 19.2941 24")
  game.setScale(1)

  for index, look in ipairs({ "* .", "+ .", "# .", "_ .", "_ _" }) do
    game.list("Item highlight").choose(LOOKS[index])
    game.pointAt(game.rowSign())
    expectEqual("the bags with " .. LOOKS[index], game.bagSlots(), look)
    game.pointAt(nil)
    expectEqual("the bags without the mouse", game.bagSlots(), "_ _")
  end

  local BOTH = "[x] Gold tracker, [x] XP tracker, line, Options"
  expectEqual("the menu of the gear", game.useGear(), BOTH)
  game.click("Gold tracker")
  expectEqual("the menu without gold", game.useGear(), "[x] XP tracker, line, Options")
  expectEqual("windows without gold", game.openWindows(), "PriceRow XP")
  game.click("XP tracker")
  expectEqual("the menu without both", game.useGear(), "")
  expectEqual("the page that the gear opens without both", game.options.rowPage:IsVisible(), true)
  expectEqual("windows without both", game.openWindows(), "PriceRow")
  game.options.show()
  game.click("Gold tracker")
  game.click("XP tracker")
  expectEqual("the menu with both again", game.useGear(), BOTH)
  expectEqual("windows with both again", game.openWindows(), "PriceRow Tracker XP")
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

  -- Paused in another dungeon, where the button of each tracker says "Start"
  game = newPage(newGoldSession({ zones = {}, zonedSeconds = 1800 }), newXPSession({ zones = {}, zonedSeconds = 3600 }))
  game.instance = { "Scholomance", "party" }
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectNotes("paused in another dungeon", game, PAUSED, PAUSED)
  if not isOpen then
    game.type("tracker")
    game.type("xp")
  end
  game.press("Start", game.BaggregateTracker)
  expectNotes("Start in the gold tracker", game, "", PAUSED)
  game.press("Start", game.BaggregateXP)
  expectNotes("Start in both trackers", game, "", "")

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

local MOVES = "Moves the price row and this character's other windows back to their default positions."
local NOTHING_MOVED = "You haven't moved any windows."
local SIGNS_EXPLAINED = "Puts a small sign on each item in your bags. The picture shows its type and the ring its "
  .. "quality."
local function white(text) return " |cffffffff" .. text .. "|r" end
local EXPLANATIONS = {
  ["Open with the bags"] = "Opens the price row when you open your bags. If this is off, click the coin at the "
    .. "top of your backpack or type /baggregate.",
  Size = "Changes the size of the whole price row. It never gets wider than your bags, so its signs may need more "
    .. "lines, and without room above the bags it can be smaller than you chose. To change only the text, use Text "
    .. "Size.",
  [TSM] = 'Adds a second price, "Auction", to the price row: the market value of your items, before the auction '
    .. "house takes its cut.\n\n"
    .. '"Auction" leaves out soulbound and gray items, and items without an auction price. New prices count after '
    .. "you log in or type /reload."
    .. CREDIT_BELOW,
  ["Price row"] = "Opens the settings for the price row, such as its size, signs and auction prices.",
  ["Item signs"] = table.concat({
    SIGNS_EXPLAINED,
    "<Crosshair_Attack_32 14x14>" .. white("Weapons"),
    "<Warfronts-BaseMapIcons-Empty-Armory 14x14>" .. white("Armor"),
    "<Mobile-Alchemy 14x14>" .. white("Consumables"),
    "<Mobile-Herbalism 14x14>" .. white("Reagents"),
    "<Crosshair_WorkOrders_32 14x14>" .. white("Recipes"),
    "<QuestNormal 14x14>" .. white("Quest Items"),
    "<checkmark-minimal 14x14>" .. white("Leftover quest items"),
    "<Interface\\Icons\\INV_Misc_Key_14 14x14, 3 60 3 60 of 64x64>" .. white("Key"),
    "<gamepad-radial-icon-bags 14x14>" .. white("Bags"),
    "<bags-junkcoin 14x14>" .. white("Other gray items"),
    "<Crosshair_buy_32 14x14>" .. white("Everything else"),
    "<communities-icon-lock 11x14>" .. white("Soulbound"),
    "|cffffffffBoE: Binds when equipped|r",
  }, "\n"),
  ["Item highlight"] = "How items light up in your bags when you point at a sign in the price row.",
  ["Gold tracker"] = "Shows how much gold you make per hour from loot. Turning it off pauses a running session and "
    .. "hides the tracker, its history and its loot list. Nothing is deleted.",
  [TRACKER_TSM] = 'Adds a second value, "Auction", to the gold tracker, its history and the loot list: the market '
    .. "value of your loot, before the auction house takes its cut.\n\n"
    .. "Soulbound and gray items, and items without an auction price, count at their vendor price. The best session in "
    .. "the history is still picked by vendor price." .. CREDIT_BELOW,
  ["XP tracker"] = "Shows how much XP you make per hour. Turning it off pauses a running session and hides the tracker "
    .. "and its history. Nothing is deleted.",
  ["Text Size"] = "Sets the text size in the price row, the trackers, the histories and the loot list. "
    .. '"Same as the game" uses the game\'s Text Scale setting under Accessibility.',
  ["Window positions"] = NOTHING_MOVED,
  -- Letter for letter as NEAR_TIP in the mockup of mark-gathering-nodes
  [NEAR_BEAM] = "Puts a light beam on the herb or ore vein right by you, up to about 15 yards away. Only on one at a "
    .. "time: the one your Interact Key would use.\n\nWhile this is on, the game's Interact Key is on too and reaches "
    .. "further, for all your characters with Herbalism or Mining. Without a target, a healing spell can then land on "
    .. "a player near you instead of yourself.\n\nTurning this off brings your own settings back.",
  -- Letter for letter as COLOR_TIP in the mockup of add-skill-to-beam
  [COLOR] = "Changes the color of the beam, its sign, its rays and its arrow. Gray light with a lock still means that "
    .. "your skill is too low.\n\nThe last square opens a palette for a color of your own. One that is too dark is "
    .. "made lighter. Confirm it with Okay: a click outside cancels.",
  -- The same as ARROW_TIP
  [ARROW] = "Helps when a beam has come and you don't see it. If the herb or vein is behind you, an arrow beside your "
    .. "character can say so. If it's beside the screen, the sign of the beam can stay at the edge.\n\nWhere you have "
    .. "gathered before, or where the addon GatherMate2 knows a place, the arrow points toward it, until you are "
    .. "about 8 yards away. It doesn't point if two known places are close together. It goes after ten seconds or when "
    .. "you start gathering. Nothing points to what is too hard for you.",
  -- The same as RADAR_TIP
  [RADAR] = "Shows the game's minimap large around your character while you track herbs, minerals or fish. Each dot is "
    .. "something that is there now. Up is where your character looks.\n\nRings are places where you gathered before, "
    .. "up to 180 yards away. To remember a school of fish, point at it with your fishing pole in hand before you fish "
    .. "in it.\n\nIf you have the addon GatherMate2, the places it knows in your zone get smaller rings.\n\nWhile the "
    .. "radar is open, your minimap is not in its corner, nor are its coordinates and the group finder's eye. The dots "
    .. "have no tooltips. It closes in fights, towns and dungeons.\n\nFor a key, look for Baggregate under "
    .. "Keybindings, or type /baggregate radar.",
}
-- What the tooltip of a row says. Both switches for TradeSkillMaster have the same name.
local function explain(label)
  return (label == TRACKER_TSM and TSM or label) .. " (white)\n" .. EXPLANATIONS[label] .. " (gold)"
end
for label in pairs(EXPLANATIONS) do
  for _, way in ipairs({ "leaving", "closing the options", "choosing another page" }) do
    local game = openPage()
    local half = game.half(label)
    local isOnRowPage = label == "Open with the bags" or label == "Size" or label == TSM
    local control = label == "Window positions" and game.button("Reset Position")
      or label == "Price row" and game.button("Options")
      or (label == "Item highlight" or label == "Text Size" or label == "Size") and game.list(label).Dropdown
      or label ~= COLOR and game.box(label) or nil -- the squares have tooltips of their own
    for name, part in pairs({ ["the label"] = half, ["the control"] = control }) do
      local at = ("%s, %s, %s"):format(label, name, way)
      local strip = rawget(part, "HoverBackground") or half.parent.strip
      game.options.show(isOnRowPage and game.options.rowPage
        or (label == NEAR_BEAM or label == COLOR or label == ARROW or label == RADAR) and game.options.gatheringPage
        or nil)
      expectEqual("strip before, " .. at, strip:IsVisible(), false)
      game.pointAt(part)
      local text, place, owner = game.options.readTooltip()
      expectEqual("tooltip, " .. at, text, explain(label))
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
-- None of these tooltips is cut off or pushed over its own row. It stands on the upper edge of its row, and the
-- page begins 98 below the upper edge of the screen. Heights as in decision 6 of mark-boe-gear: 10 above and below, 14
-- for the title, 2 below it, and 12 for a line. The game breaks the lines, here at 230 wide, less than it takes.
for label, top in pairs({
  ["Text Size"] = 62, ["Window positions"] = 159, ["Price row"] = 248, ["Item highlight"] = 318,
  ["Gold tracker"] = 469, [TRACKER_TSM] = 504, ["XP tracker"] = 539,
  [TSM] = 279, [NEAR_BEAM] = 275, [COLOR] = 310, [ARROW] = 345, [RADAR] = 380, -- on the two others
}) do
  local lines = 0
  for part in ((label == "Window positions" and MOVES or EXPLANATIONS[label]) .. "\n"):gmatch("(.-)\n") do
    local width = 0
    lines = lines + 1
    for word in part:gmatch("%S+") do
      if width > 0 and width + (1 + #word) * 12 * LETTER_WIDTH > 230 then lines, width = lines + 1, 0 end
      width = width + (1 + #word) * 12 * LETTER_WIDTH
    end
  end
  assert(36 + lines * 12 <= 98 + top, "no room for the tooltip of " .. label)
end
for _, open in ipairs({ openPage, openRowPage }) do
  local game = open()
  local button = game.button("Defaults", open == openRowPage and game.options.rowPage or nil)
  game.pointAt(button)
  local text, place, owner = game.options.readTooltip()
  expectEqual("tooltip of Defaults", text,
    "Defaults (white)\nResets the settings on this page to their defaults. (gold)")
  expectEqual("place of the tooltip of Defaults", place, "ANCHOR_BOTTOM 0 0")
  expectEqual("owner of the tooltip of Defaults", owner, button)
  game.pointAt(nil)
  expectEqual("tooltip of Defaults afterwards", game.options.readTooltip(), "")
  game.pointAt(button)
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
-- "Nothing moved": the side of the bags that was chosen for the panel of v0.0.10-alpha does not count.
for name, case in pairs({
  side = { { panelSide = "above" }, true }, place = { { panelPlace = { left = 5, bottom = 5 } }, false },
}) do
  expectEqual("the button with a chosen " .. name .. ", disabled",
    openPage({ account = case[1] }).button("Reset Position").isDisabled, case[2])
end

do -- the words come from the client, ours stay English
  local game = openPage(nil, "login", nil, {
    SETTINGS_DEFAULTS = "Standard", RESET_POSITION = "Position", PREVIEW = "Vorschau", OFF = "Aus",
    HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE = "Schrift", ACCESSIBILITY_LABEL = "Zugang",
    ACCESSIBILITY_FONT_SIZE_LABEL = "Skala", ACCESSIBILITY_FONT_SIZE_SMALL_LABEL = "Klein",
    ACCESSIBILITY_FONT_SIZE_MEDIUM_LABEL = "Mittel", ACCESSIBILITY_FONT_SIZE_LARGE_LABEL = "Gross",
    ACCESSIBILITY_FONT_SIZE_EXTRA_LARGE_LABEL = "Sehr gross", ACCESSIBILITY_FONT_SIZE_HUGE_LABEL = "Riesig",
    ACCESSIBILITY_FONT_SIZE_GIGANTIC_LABEL = "Gigantisch", ITEMS = "Gegenstände",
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
    .. "Sets the text size in the price row, the trackers, the histories and the loot list. "
    .. '"Same as the game" uses the game\'s Skala setting under Zugang. (gold)')
  for _, text in ipairs({ "Standard", "Position", "Vorschau", "Gegenstände" }) do game.textIn(text) end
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
    "<checkmark-minimal 14x14>" .. white("Leftover quest items"),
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
  expectEqual("the places of the slots", table.concat(lefts, ", "), "267 361 37 37, 309 361 37 37, 351 361 37 37, "
    .. "393 361 37 37, 435 361 37 37, 477 361 37 37")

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
  expectEqual("icon of the sample", row.icon.file, "Interface\\Icons\\Inv_misc_bag_08")
  expectEqual("place of the icon", game.measure(row.icon), "264 111.5 24 24")
  expectEqual("fonts of the sample", row.name.font .. " " .. row.amount.font,
    "BaggregateFontNormal BaggregateFontNumber")
  for index, size in ipairs({ 1, 0.8571, 1, 1.1429, 1.4286, 1.7143, 2 }) do
    game.list("Text Size").choose(SIZES[index])
    expectEqual("the sample at " .. SIZES[index], game.sample(),
      ("Items, 4g 20s, 0.7, %g %g"):format(12 * size, 14 * size))
    expectEqual("the page at " .. SIZES[index], game.measureAll(), places)
    local _, nameRight, top, bottom = game.edgesOf(row.name)
    local amountLeft, amountRight = game.edgesOf(row.amount)
    expectEqual("right end of the amount at " .. SIZES[index], amountRight - game.options.page:GetLeft(), 517)
    assert(nameRight < amountLeft and top - bottom < 53, "the sample does not fit at " .. SIZES[index])
  end
  game.list("Text Size").choose("Same as the game")
  game.setScale(2)
  expectEqual("the sample with the game at 200%", game.sample(), "Items, 4g 20s, 0.7, 24 28")
  expectEqual("the page with the game at 200%", game.measureAll(), places)

  -- With coins, which the client draws further right: they end where the sum ends without them.
  game.hasCoins = true
  game.setColorblind(false) -- draws the page
  expectEqual("right end of the coins at 200%", game.sampleEnd(), "517.000")
  game.setScale(1)
  expectEqual("right end of the coins after another text size of the game", game.sampleEnd(), "517.000")
  game.list("Text Size").choose("Huge")
  expectEqual("right end of the coins at Huge", game.sampleEnd(), "517.000")
  game.setColorblind(true)
  expectEqual("right end of the letters", game.sampleEnd(), "517.000")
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
  expectEqual("the sample with another color for Rare" .. at, game.sample(), "Items, 4g 20s, 0.7, 12 14")
  change(function() game.changeColor(0, { r = 0.8, g = 0, b = 0 }) end)
  expectEqual("the slots with a color for Poor" .. at, game.slots(),
    "0.8 *, 0.66 ., 0.66 *, 0.2 *, 0.8 ., 0.9 *") -- the game gives them a border then too
  expectEqual("the signs with other colors for Poor and Rare" .. at, game.signs(),
    "coin 0.56, ! 0.07 ., check 0.07, shield 0.2 BoE, coin 0.56 ., sword 0.9 lock")
  change(function() game.setColorblind(true) end)
  expectEqual("the sample in colorblind mode" .. at, game.sample(), "Items, 4 gold 20 silver, 0.7, 12 14")
  change(function() game.setColorblind(false) end)
  expectEqual("the sample without colorblind mode" .. at, game.sample(), "Items, 4g 20s, 0.7, 12 14")
end

do -- a page that is not in sight costs nothing
  local game = newGame()
  local mainPage, rowPage, gatheringPage = game.options.page, game.options.rowPage, game.options.gatheringPage
  local function expectListening(name, page)
    expectEqual("the first page listens " .. name, game.isPageListening(mainPage), page == mainPage)
    expectEqual("the page of the row listens " .. name, game.isPageListening(rowPage), page == rowPage)
    expectEqual("the page Gathering listens " .. name, game.isPageListening(gatheringPage), page == gatheringPage)
    expectEqual("hears of a new level " .. name, game.isHeard("PLAYER_LEVEL_CHANGED"), page == mainPage)
    expectEqual("hears of a new profession " .. name, game.isHeard("SKILL_LINES_CHANGED"), page == gatheringPage)
  end
  expectListening("before it was shown", nil)
  for _, leave in ipairs({ game.options.close, game.options.showAnother }) do
    for _, page in ipairs({ mainPage, rowPage, gatheringPage, mainPage }) do -- also from one to the other
      game.options.show(page)
      expectListening("while a page is shown", page)
    end
    leave()
    expectListening("after it was shown", nil)
  end
end

-- The bags and the preview do not touch each other, and the previews do not take the mouse.
for index, look in ipairs({ "* .", "+ .", "# .", "_ .", "_ _" }) do
  local game = openPage()
  game.openBag(true)
  game.list("Item highlight").choose(LOOKS[index])
  local slots = game.slots()
  game.pointAt(game.rowSign())
  expectEqual("the bags beside the page, " .. LOOKS[index], game.bagSlots(), look)
  expectEqual("the preview while pointing at a sign, " .. LOOKS[index], game.slots(), slots)
  game.setColorblind(true) -- draws the page
  expectEqual("the bags after the page was drawn, " .. LOOKS[index], game.bagSlots(), look)
  game.pointAt(nil)
  expectEqual("the preview after pointing at a sign, " .. LOOKS[index], game.slots(), slots)
  expectEqual("the bags after pointing at a sign, " .. LOOKS[index], game.bagSlots(), "_ _")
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

-- The boxes for the signs of the price row

-- A click on box, sign and name, and on the first and the last pixel of what belongs to them. Then beside it.
do
  local game = openRowPage()
  game.takeSounds()
  local before = copy(game.account())
  local places = game.measureAll(game.options.rowPage)
  for left, names in pairs(COLUMNS) do
    for index, name in ipairs(names) do
      local top, sign = FIRST_SIGN_TOP + 29 * (index - 1), game.signBox(name)
      local isInAtFirst = sign.box.isChecked
      expectEqual("a box with a tooltip of its own, " .. name, sign.box.scripts.OnEnter, nil)
      for place, point in pairs({
        box = { 15, 14 }, sign = { 44, 14 }, name = { 70, 14 }, ["the first pixel"] = { 0.5, 0.5 },
        ["the last pixel"] = { 203.5, 28.5 },
      }) do
        local at = ("%s, a click on %s"):format(name, place)
        for _, isIn in ipairs({ not isInAtFirst, isInAtFirst }) do
          game.clickRowPage(left + point[1], top + point[2])
          expectEqual(at .. ", box", sign.box.isChecked, isIn)
          expectEqual(at .. ", sound", game.takeSounds(), isIn and "on" or "off")
          expectEqual(at .. ", names in the page", game.readRow() == ROW_AT_FIRST, isIn == isInAtFirst)
        end
        expectSameTable(at .. ", twice", before, game.account())
      end
      game.clickRowPage(left + 206, top + 14)
      expectEqual("a click beside " .. name, game.readRow() .. game.takeSounds(), ROW_AT_FIRST)
    end
  end
  local switch = game.readTSM()
  for place, y in pairs({ ["on their heading"] = 338, ["right above the boxes"] = 367.5, ["below them"] = 571.5 }) do
    game.clickRowPage(150, y)
    expectEqual("a click " .. place, game.readRow() .. game.readTSM() .. game.takeSounds(),
      ROW_AT_FIRST .. switch)
  end
  expectEqual("the places after all clicks", game.measureAll(game.options.rowPage), places)
end

do -- "Another language": a name that is too long for one line stands in two
  local game = openRowPage(nil, "login", nil, {
    AUCTION_CATEGORY_WEAPONS = "Waffen", BAG_FILTER_CONSUMABLES = "Verbrauchbare Gegenstände",
    ITEM_SOULBOUND = "Seelengebunden", ITEM_BIND_ON_EQUIP = "Wird beim Anlegen gebunden",
    ITEM_QUALITY0_DESC = "Schlecht",
    HUD_EDIT_MODE_SETTING_MINIMAP_SIZE = "Größe", HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE = "Schrift",
    PERCENTAGE_STRING = "%d %%", SETTINGS_DEFAULTS = "Standard",
    C_Item = { GetItemClassInfo = function(class) return class == 13 and "Schlüssel" or "Verbrauchbares" end },
  })
  expectEqual("sizes in another language", game.list("Größe").readEntries(), "80 %, 90 %, 100 %, 110 %, 125 %, 150 %")
  for name, place in pairs({
    Waffen = "108 376.5 143 12", ["Schlüssel"] = "316 376.5 143 12", Schlecht = "524 376.5 143 12",
    ["Verbrauchbare Gegenstände"] = "108 428.5 143 24", ["Leftover quest items"] = "108 550.5 143 12",
    ["Wird beim Anlegen gebunden"] = "316 486.5 143 24", Seelengebunden = "316 521.5 143 12",
  }) do
    expectEqual("place of " .. name, game.measure(game.signBox(name).name), place)
  end
  game.button("Standard", game.options.rowPage)
  game.pointAt(game.half("Größe"))
  assert(game.options.readTooltip():find("To change only the text, use Schrift. (gold)", 1, true),
    "the client's word for Text Size is missing")
end

-- "Preview of the price row". Its box begins at 17, 62 and is 630 by 84, so its middle is at 332, 104. The row is
-- 430 / size wide in its own units. "None in your bags" is the widest text, 17 letters of 5, so 85. One line of 12
-- signs leaves 430 / size - 348 for it, which is 82 at 100%, two lines leave 144 more, and three 48 more than that.
local ALL_SIGNS = {
  leftover = true, key = true, bag = true, junk = true, other = true, boe = true, bound = true,
}
local NO_SIGNS = {}
for _, key in ipairs({ "weapon", "armor", "usable", "material", "recipe", "quest", 0, 1, 2, 3, 4, 5 }) do
  NO_SIGNS[key] = false
end
do
  local TYPES = "Weapons/Armor/Consumables/Reagents/Recipes/Quest Items"
  local EVERY_SIGN = TYPES .. "/Leftover/Key/Bags/Other gray items/Everything else/BoE/Soulbound/" .. RARITIES
  local game = openRowPage()

  -- Bags closed. The sword is worth 42 silver.
  for size, place in pairs({
    [80] = "117 88.8 430 30.4", [90] = "117 86.9 430 34.2", [100] = "117 75 430 58", [110] = "117 72.1 430 63.8",
    -- 82 high at 150%, with 2 of its plate above and below it. That is too much for 80, so it gets 80 / 86.
    [125] = "117 67.75 430 72.5", [150] = "198.667 65.8605 266.667 76.2791",
  }) do
    game.list("Size").choose(size .. "%")
    expectEqual(("the preview at %d%%"):format(size), game.readPreview(),
      ("%s: Sell Price 42s: %s"):format(place, SIGNS_AT_FIRST))
  end

  -- "All signs": at 150% 13 and 6 stand under the price in 3 lines of up to 10, so 31 + 10 + 48 + 4 + 24 + 5 = 122
  -- high. With its plate that is 126, so it gets 80 / 126 as large, and its 286.67 are 182.01 wide then. The plate
  -- takes all the 80.
  game.account().rowSigns = copy(ALL_SIGNS)
  game.list("Size").choose("150%")
  expectEqual("the preview with all signs at 150%", game.readPreview(),
    "240.995 65.2698 182.011 77.4603: Sell Price 42s: " .. EVERY_SIGN)
  expectEqual("the plate with all signs at 150%", game.measurePlate(), "239.725 64 184.55 80")
  game.list("Size").choose("100%")
  expectEqual("the preview with all signs", game.readPreview(), "117 75 430 58: Sell Price 42s: " .. EVERY_SIGN)

  -- Our Text Size and the game's: with letters twice as high the row is 24 x 2 + 14 high.
  game.account().rowSigns = nil
  game.options.show()
  game.list("Text Size").choose("Gigantic")
  game.options.show(game.options.rowPage)
  expectEqual("the preview at Gigantic", game.readPreview(), "117 73 430 62: Sell Price 42s: " .. SIGNS_AT_FIRST)
  game.account().textSize = nil
  game.setScale(1)
  expectEqual("the preview after another text size of the game", game.readPreview(),
    "117 75 430 58: Sell Price 42s: " .. SIGNS_AT_FIRST)
  game.setScale(2)
  expectEqual("the preview with the game at 200%", game.readPreview(),
    "117 73 430 62: Sell Price 42s: " .. SIGNS_AT_FIRST)
  game.setScale(1)

  -- A sign that is taken out and put in again, and none at all. 11 signs leave the 85 enough room in one line: 106.
  game.signBox("Recipes").box:Click()
  expectEqual("the preview without Recipes", game.readPreview(),
    "117 85 430 38: Sell Price 42s: " .. SIGNS_AT_FIRST:gsub("Recipes/", ""))
  game.signBox("Recipes").box:Click()
  expectEqual("the preview with Recipes again", game.readPreview(), "117 75 430 58: Sell Price 42s: " .. SIGNS_AT_FIRST)
  for _, name in ipairs({ "Weapons", "Armor", "Consumables", "Reagents", "Recipes", "Quest Items", "Poor", "Common",
    "Uncommon", "Rare", "Epic", "Legendary" }) do
    game.signBox(name).box:Click()
  end
  expectEqual("the preview without any sign", game.readPreview(), "117 85 430 38: Sell Price 42s: ")
  game.pressPage("Defaults", game.options.rowPage)
  game.boxes.BAGGREGATE_ROW_DEFAULTS.press("Reset")

  -- "Something is sold", and colorblind mode
  local sword = { bag = 0, slot = 1, itemID = 1, quality = 2, count = 1, isBound = true, classID = 2, price = 4200 }
  local other = copy(sword)
  other.slot = 2
  game.changeBags({ sword, other })
  expectEqual("the preview with a second sword", game.readPreview(),
    "117 75 430 58: Sell Price 84s: " .. SIGNS_AT_FIRST)
  game.setColorblind(true)
  expectEqual("the preview in colorblind mode", game.readPreview(),
    "117 75 430 58: Sell Price 84 silver: " .. SIGNS_AT_FIRST)
  game.setColorblind(false)
  game.changeBags({})
  expectEqual("the preview with empty bags", game.readPreview(),
    "117 75 430 58: Sell Price Bags are empty: " .. SIGNS_AT_FIRST)
  game.options.close()
  game.changeBags({ sword })
  game.options.show(game.options.rowPage)
  expectEqual("the preview after a sale behind the closed page", game.readPreview(),
    "117 75 430 58: Sell Price 42s: " .. SIGNS_AT_FIRST)
end

-- The row is always in its box with its plate, in the middle, and never wider than 430: every size and text size, signs
-- and sums. The box is 84 high, and 2 of it stay free above and below.
local function expectInBox(game, at)
  local left, top, width, height = game.measure(game.previewRow()):match("(%S+) (%S+) (%S+) (%S+)")
  assert(tonumber(width) <= 430.001, "too wide for its box: " .. at)
  local plateLeft, plateTop, plateWidth, plateHeight = game.measurePlate():match("(%S+) (%S+) (%S+) (%S+)")
  assert(tonumber(plateHeight) <= 80.001, "too high for its box: " .. at)
  assert(tonumber(plateLeft) >= 17 and plateLeft + plateWidth <= 647 and tonumber(plateTop) >= 63.999
    and plateTop + plateHeight <= 144.001, "the plate reaches out of the box: " .. at)
  assert(math.abs(left + width / 2 - 332) < 0.01 and math.abs(top + height / 2 - 104) < 0.01,
    "not in the middle of its box: " .. at)
end
for _, signs in ipairs({ false, ALL_SIGNS, NO_SIGNS }) do
  for _, textSize in ipairs({ "small", "medium", "large", "extraLarge", "huge", "gigantic" }) do
    for _, price in ipairs({ 0, 4200, 1234567890 }) do
      local game = newGame({ account = { textSize = textSize, rowSigns = signs and copy(signs) or nil } })
      game.changeBags({
        { bag = 0, slot = 1, itemID = 1, quality = 2, count = 1, isBound = true, classID = 2, price = price },
      })
      game.options.show(game.options.rowPage)
      for _, size in ipairs(ROW_SIZES) do
        game.list("Size").choose(size .. "%")
        expectInBox(game, ("%s, %s, %d, %d%%"):format(tostring(signs), textSize, price, size))
      end
    end
  end
end

do -- it does not take the mouse, and its gear is a picture
  local game = openRowPage()
  local count = 0
  local function isInPreview(object)
    return object ~= nil and (object == game.previewRow().parent or isInPreview(rawget(object, "parent")))
  end
  for _, object in ipairs(game.created) do
    if isInPreview(object) then
      count = count + 1
      assert(not object.takesMouse and object.frameType ~= "DropdownButton" and object.frameType ~= "Button"
        and not object.scripts.OnEnter and not object.scripts.OnMouseUp and not object.scripts.OnClick,
        "the preview of the price row takes the mouse")
    end
  end
  assert(count > 100, "the preview of the price row is empty")
end

-- The switch for TradeSkillMaster, "Auction prices" on the page and TSM in here. The bags hold the sword, which is
-- bound, and 20 cloth. To a vendor they are worth 42 silver and 2 silver 60 copper. TSM has 22 copper for one cloth.

local SWORD_AND_CLOTH = {
  { bag = 0, slot = 1, itemID = 1, link = "sword", quality = 2, count = 1, isBound = true, classID = 2, price = 4200 },
  {
    bag = 0, slot = 2, itemID = 2, link = "cloth", quality = 1, count = 20, isBound = false, classID = 7, price = 13,
  },
}
local ONE_PRICE, TWO_PRICES = "Sell Price 44s 60c", "Sell Price Vendor 44s 60c Auction 4s 40c"
-- How the game has TSM while it cannot give prices, and the note for it
local TSM_GONE = {
  ["not installed"] = { {}, "Needs the addon TradeSkillMaster, which is not installed." },
  ["switched off"] = { { isInstalled = true }, "TradeSkillMaster is turned off in the game's addon list." },
  ["not loaded"] = {
    { isInstalled = true, isSwitchedOn = true },
    "TradeSkillMaster didn't load. The game's addon list says why.",
  },
  ["without prices"] = {
    { isInstalled = true, isSwitchedOn = true, isLoaded = true },
    "TradeSkillMaster has no prices. They come from its desktop app.",
  },
  failing = {
    { isInstalled = true, isSwitchedOn = true, isLoaded = true, isBroken = true },
    "TradeSkillMaster keeps failing. Type /reload to try again.",
  },
}
-- Logs in and opens the page of the price row. state: a name from TSM_GONE, or "works". When TSM is failing, its fifth
-- error has come by then.
local function openTSMPage(state, saved, arrival)
  local game = newGame(saved, arrival)
  if state == "works" then
    game.tsm.run()
    game.tsm.prices["i:cloth"] = 22
  else
    for field, value in pairs(TSM_GONE[state][1]) do game.tsm[field] = value end
  end
  game.changeBags(SWORD_AND_CLOTH)
  game.options.show(game.options.rowPage)
  if state == "failing" then game.changeBags(SWORD_AND_CLOTH) end
  return game
end
local function grayWith(choice, state) return ("gray, %s (%s)"):format(choice, TSM_GONE[state][2]) end
local function readPrices(game) return game.readPreview():match(": (.-): ") end -- of the preview
-- choice: "on" or "off"
local function choose(choice) return choice == "off" and { tsmPrices = false } or {} end

-- The page of the switch
local function pageWith(game, label) return label == TRACKER_TSM and game.options.page or game.options.rowPage end
-- What the field of a switch holds. choice: "on", which saves nothing, or "off"
local function savedAs(choice)
  if choice == "off" then return false end
end
-- The saved tables with this choice in this switch, and nothing else
local function saveChoice(label, choice)
  if label == TRACKER_TSM then return { character = { trackerTSM = savedAs(choice) } } end
  return { account = { tsmPrices = savedAs(choice) } }
end

-- "Not installed", "Switched off in the addon list", "Out of date", "No prices" and "Keeps failing", each with the tick
-- and without it, for both switches, and then "Both pages" with TSM back. place: of the reason and of the credit
assert(#CREDIT * 10 * LETTER_WIDTH <= 359, "the credit does not fit into one line")
for label, place in pairs({ [TSM] = "286 287 359 10", [TRACKER_TSM] = "286 512 359 10" }) do
  for state, case in pairs(TSM_GONE) do
    assert(#case[2] * 10 * LETTER_WIDTH <= 359, "this note does not fit: " .. case[2])
    for _, choice in ipairs({ "on", "off" }) do
      local name = ("%s, %s, switch %s"):format(label, state, choice)
      local game = openTSMPage(state, saveChoice(label, choice))
      expectEqual(name .. ", preview", readPrices(game), ONE_PRICE)
      game.options.show(pageWith(game, label))
      expectEqual(name, game.readTSM(label), grayWith(choice, state))
      local notes = game.childrenOf(label, function(object) return object.text == case[2] end)
      expectEqual("font of the note, " .. name, notes[1].font, "GameFontHighlightSmall")
      expectEqual("place of the note, " .. name, game.measure(notes[1]), place)

      local account, character = copy(game.account()), copy(game.character())
      game.takeSounds()
      for _, act in ipairs({ "click", "clickLabel", "click", "clickLabel" }) do
        game[act](label)
        expectEqual(("%s after %s"):format(name, act), game.readTSM(label), grayWith(choice, state))
      end
      expectEqual(name .. ", sounds of the clicks", game.takeSounds(), "")
      expectSameTable(name .. ", the account after the clicks", account, game.account())
      expectSameTable(name .. ", the character after the clicks", character, game.character())

      for part, frame in pairs({ box = game.box(label), label = game.half(label) }) do
        local strip = rawget(frame, "HoverBackground") or frame.parent.strip
        game.pointAt(frame)
        expectEqual(("%s, tooltip at the %s"):format(name, part), game.options.readTooltip(), explain(label))
        expectEqual(("%s, strip at the %s"):format(name, part), strip:IsVisible(), true)
        game.pointAt(nil)
        expectEqual(("%s, tooltip after the %s"):format(name, part), game.options.readTooltip(), "")
        expectEqual(("%s, strip after the %s"):format(name, part), strip:IsVisible(), false)
      end

      -- "Usable again", and "TSM is gone and comes back"
      local back = openTSMPage("works", game.leave())
      expectEqual(name .. ", then it is back, preview", readPrices(back),
        label == TSM and choice == "off" and ONE_PRICE or TWO_PRICES)
      back.options.show(pageWith(back, label))
      expectEqual(name .. ", then it is back", back.readTSM(label), choice)
      notes = back.childrenOf(label, function(object) return object.text == CREDIT end)
      expectEqual("font of the credit, " .. name, notes[1].font, "GameFontHighlightSmall")
      expectEqual("place of the credit, " .. name, back.measure(notes[1]), place)
      expectSameTable(name .. ", the account with TSM back", account, back.account())
      expectSameTable(name .. ", the character with TSM back", character, back.character())
    end
  end
end

-- The other switches never turn gray.
for _, state in ipairs({ "works", "not installed" }) do
  local game = openTSMPage(state)
  for _, label in ipairs({ "Open with the bags", "Item signs", "Gold tracker", "XP tracker" }) do
    local page = label == "Open with the bags" and game.options.rowPage or game.options.page
    game.options.show(page)
    local box = game.box(label)
    expectEqual(("%s with TSM that %s, disabled"):format(label, state), box.isDisabled, false)
    expectEqual(("%s with TSM that %s, color"):format(label, state), game.textIn(label, page).textColor, "1 0.8 0")
    expectEqual(("%s with TSM that %s, art"):format(label, state), box.desaturation, 0)
  end
end

-- From gray to usable and back while the page is open, and under the mouse: at first TSM has no prices, then it has,
-- and then it fails five times. "TSM fails for everything"
do
  local game = openTSMPage("without prices")
  game.pointAt(game.box(TSM))
  expectEqual("without prices", game.readTSM(), grayWith("on", "without prices"))
  game.tsm.run()
  game.tsm.prices["i:cloth"] = 22
  game.changeBags(SWORD_AND_CLOTH)
  expectEqual("prices that came late", game.readTSM() .. ", " .. readPrices(game), "on, " .. TWO_PRICES)

  local broken = {}
  for index = 1, 5 do
    broken[index] = {
      bag = 0, slot = index, itemID = 2 + index, link = "broken " .. index, quality = 1, count = 1, isBound = false,
      classID = 7, price = 100,
    }
    game.tsm.prices["i:broken " .. index] = function() error("a price that cannot be worked out") end
  end
  game.changeBags(broken)
  expectEqual("errors of TSM", game.tsm.errors, 5)
  expectEqual("after five errors", game.readTSM() .. ", " .. readPrices(game),
    grayWith("on", "failing") .. ", Sell Price 5s")
  expectEqual("the tooltip after five errors", game.options.readTooltip(),
    TSM .. " (white)\n" .. EXPLANATIONS[TSM] .. " (gold)")
  expectEqual("the choice after five errors", game.account().tsmPrices, nil)
  game.pointAt(nil)
  expectEqual("the tooltip afterwards", game.options.readTooltip(), "")
end

-- The fifth error comes while a page is open that nobody draws: its switch turns gray on the next frame, before that
-- nothing changes, and from then on a click does nothing. page: "page" for Baggregate, "rowPage" for Price Row, nil for
-- none of the two. bringErrors(index): brings one of the five errors. Returns once all have come.
local function expectGrayAtFifth(name, game, page, bringErrors)
  local label = page == "page" and TRACKER_TSM or TSM
  if page then game.options.show(game.options[page]) else game.options.close() end
  for index = 1, 5 do
    if page then expectEqual(("%s, before error %d"):format(name, index), game.readTSM(label), "on") end
    bringErrors(index)
    expectEqual(name .. ", errors", game.tsm.errors, index)
    if index < 5 then game.pass(0) end
  end
  if not page then return game.pass(0) end
  expectEqual(name .. ", in the same frame", game.readTSM(label), "on")
  game.pass(0)
  expectEqual(name .. ", on the next frame", game.readTSM(label), grayWith("on", "failing"))
  game.takeSounds()
  game.click(label)
  game.clickLabel(label)
  expectEqual(name .. ", after the clicks", game.readTSM(label), grayWith("on", "failing"))
  expectEqual(name .. ", sounds of the clicks", game.takeSounds(), "")
end
local function fail() error("a price that cannot be worked out") end

-- "Five errors through the tracker": the loot, then the price row, then both pages
for _, page in ipairs({ "page", "rowPage", "none" }) do
  for _, isTrackerOpen in ipairs({ true, false }) do
    local name = ("five errors through the tracker, %s, tracker %s"):format(page, isTrackerOpen and "open" or "closed")
    local game = openTSMPage("works", { character = {
      session = newGoldSession({ runningSince = 7, lines = {}, listed = 15000 }),
      trackerWindow = { isOpen = isTrackerOpen },
    } }, "reload")
    expectGrayAtFifth(name, game, page ~= "none" and page or nil, function(index)
      local link = ("|cnIQ1:|Hitem:%d::|h[Broken]|h|r"):format(index)
      game.tsm.prices["i:" .. link] = fail
      game.fire("CHAT_MSG_LOOT", "You receive loot: " .. link)
    end)
    expectEqual(name .. ", the vendor amounts", game.character().session.items, 250)
    expectEqual(name .. ", the lines", #game.character().session.lines, 5)
    expectEqual(name .. ", the second value stays", game.BaggregateTracker.secondLine:IsVisible(), isTrackerOpen)

    game.options.close()
    game.openBag(true)
    expectEqual(name .. ", the price row", game.readRealRow(), ONE_PRICE)
    for _, label in ipairs({ TRACKER_TSM, TSM }) do
      game.options.show(pageWith(game, label))
      expectEqual(("%s, then %s"):format(name, label), game.readTSM(label), grayWith("on", "failing"))
    end
    expectEqual(name .. ", the preview", readPrices(game), ONE_PRICE)
    expectEqual(name .. ", what is saved", tostring(game.account().tsmPrices) .. tostring(game.character().trackerTSM),
      "nilnil")
  end
end
do -- the same through the bags, which draw only the page of the price row by themselves
  local game = openTSMPage("works")
  game.openBag(true)
  expectGrayAtFifth("five errors through the bags", game, "page", function(index)
    local link = "broken " .. index
    game.tsm.prices["i:" .. link] = fail
    game.changeBags({ {
      bag = 0, slot = 1, itemID = index, link = link, quality = 1, count = 1, isBound = false, classID = 7, price = 100,
    } })
  end)
end

-- "TSM fails for everything", from the login on. With the switch on a scan has asked before the first drawing, so the
-- page knows it at once. With the switch off only the page asks, four times, and knows it at its second drawing.
for choice, first in pairs({ on = "failing", off = "without prices" }) do
  local game = newGame({ account = choose(choice) })
  for field, value in pairs(TSM_GONE.failing[1]) do game.tsm[field] = value end
  game.changeBags(SWORD_AND_CLOTH)
  game.options.show(game.options.rowPage)
  expectEqual("TSM fails for everything, first drawing, switch " .. choice, game.readTSM(), grayWith(choice, first))
  game.changeBags(SWORD_AND_CLOTH)
  expectEqual("TSM fails for everything, then, switch " .. choice, game.readTSM(), grayWith(choice, "failing"))
  expectEqual("TSM fails for everything, preview, switch " .. choice, readPrices(game), ONE_PRICE)
  expectEqual("TSM fails for everything, errors, switch " .. choice, game.tsm.errors, 5)
end

-- "Switching it off" and on again, beside the open row, each time at once
for _, act in ipairs({ "click", "clickLabel" }) do
  local game = openTSMPage("works")
  game.openBag(true)
  local before = copy(game.account())
  local function expectChoice(name, choice, prices)
    expectEqual(name .. " by " .. act, game.readTSM(), choice)
    expectEqual(name .. " by " .. act .. ", preview", readPrices(game), prices)
    expectEqual(name .. " by " .. act .. ", row", game.readRealRow(), prices)
  end
  expectChoice("at first", "on", TWO_PRICES)
  game.takeSounds()
  game[act](TSM)
  expectChoice("switched off", "off", ONE_PRICE)
  expectEqual("sound of switching off by " .. act, game.takeSounds(), "off")
  expectEqual("saved after switching off by " .. act, game.account().tsmPrices, false)

  local saved = game.leave()
  for _, arrival in ipairs({ "login", "reload" }) do
    for _, character in ipairs({ "the same", "another" }) do
      local other = openTSMPage("works",
        { account = saved.account, character = character == "the same" and saved.character or nil }, arrival)
      expectEqual(("still off after a %s, %s character"):format(arrival, character),
        other.readTSM() .. ", " .. readPrices(other), "off, " .. ONE_PRICE)
    end
  end

  game[act](TSM)
  expectChoice("switched on again", "on", TWO_PRICES)
  expectEqual("sound of switching on by " .. act, game.takeSounds(), "on")
  expectSameTable("the account after switching on by " .. act, before, game.account())
end

-- What is saved. Anything but false counts as on, and looking changes nothing.
for _, value in ipairs({ true, 0, "no", {}, false }) do
  local game = openTSMPage("works", { account = { tsmPrices = value } })
  expectEqual("the switch with " .. tostring(value), game.readTSM(), value == false and "off" or "on")
  game.options.close()
  expectSameTable("saved after looking at " .. tostring(value), value, game.leave().account.tsmPrices)
end

-- How often TSM is asked. While it has no prices, each drawing of the page asks for the four test items, also with the
-- switch off, and so does each scan with the switch on. After a yes nobody asks again.
for state, counts in pairs({
  ["without prices"] = {
    on = "GetCustomPriceValue 8, IsAddOnLoaded 2", off = "GetCustomPriceValue 4, IsAddOnLoaded 1",
  },
  ["not installed"] = { on = "DoesAddOnExist 2, IsAddOnLoaded 2", off = "DoesAddOnExist 1, IsAddOnLoaded 1" },
  works = { on = "", off = "" },
}) do
  for _, choice in ipairs({ "on", "off" }) do
    local name = ("TSM %s, switch %s"):format(state, choice)
    local game = openTSMPage(state, { account = choose(choice) })
    game.tsm.takeCounts()
    game.changeBags(SWORD_AND_CLOTH)
    expectEqual(name .. ", questions after a change in the bags", game.tsm.takeCounts(), counts[choice])
    game.options.close()
    game.changeBags(SWORD_AND_CLOTH)
    game.setColorblind(true)
    expectEqual(name .. ", questions without the page", game.tsm.takeCounts(), "")
  end
end

do -- in a fight, beside open bags
  local game = openTSMPage("works")
  game.openBag(true)
  game.options.isInFight = true
  game.fire("PLAYER_REGEN_DISABLED")
  game.pass(1)
  for index, act in ipairs({ "click", "clickLabel", "clickLabel", "click" }) do
    game[act](TSM)
    local isOn = index % 2 == 0
    expectEqual("the switch in a fight, click " .. index, game.readTSM(), isOn and "on" or "off")
    expectEqual("the preview in a fight, click " .. index, readPrices(game), isOn and TWO_PRICES or ONE_PRICE)
    expectEqual("the row in a fight, click " .. index, game.readRealRow(), isOn and TWO_PRICES or ONE_PRICE)
  end
  expectEqual("the chat after the fight", #game.chat, 0)
end

-- The switch for the gold tracker. A paused session of half an hour with 1 gold 60 silver, which TSM values at 90
-- silver more: 3 gold 20 silver an hour, and 5 gold.

local VENDOR_ONLY, WITH_TSM = "3g 20s", "3g 20s / 5g"
-- Logs in with TSM, opens bags and gold tracker, and then the first page.
-- inRow, inTracker: what is chosen, "on" or "off". arrival: as for newGame
local function openWithTracker(inRow, inTracker, arrival)
  local game = openTSMPage("works", {
    account = { tsmPrices = savedAs(inRow) },
    character = {
      session = newGoldSession({ items = 1000, lines = {}, listed = 16000, secondMore = 9000 }),
      trackerWindow = { isOpen = false }, trackerTSM = savedAs(inTracker),
    },
  }, arrival)
  game.openBag(true)
  game.type("tracker")
  game.options.show()
  game.takeSounds()
  return game
end

-- "Only in the tracker", "Only in the price row", both and none, and then a click on each switch in turn, by box and
-- by label. Tracker and row follow their own switch at once, and neither switch writes the field of the other.
for _, inRow in ipairs({ "on", "off" }) do
  for _, inTracker in ipairs({ "on", "off" }) do
    local game = openWithTracker(inRow, inTracker)
    local choices = { [TSM] = inRow, [TRACKER_TSM] = inTracker }
    local account, character = copy(game.account()), copy(game.character())
    local function expectAll(at)
      at = ("%s, at first %s in the row and %s in the tracker"):format(at, inRow, inTracker)
      account.tsmPrices, character.trackerTSM = savedAs(choices[TSM]), savedAs(choices[TRACKER_TSM])
      expectSameTable("the account " .. at, account, game.account())
      expectSameTable("the character " .. at, character, game.character())
      expectEqual("the row " .. at, game.readRealRow(), choices[TSM] == "on" and TWO_PRICES or ONE_PRICE)
      expectEqual("the tracker " .. at, game.readTracker(), choices[TRACKER_TSM] == "on" and WITH_TSM or VENDOR_ONLY)
      for _, label in ipairs({ TSM, TRACKER_TSM }) do
        game.options.show(pageWith(game, label))
        expectEqual(label .. " " .. at, game.readTSM(label), choices[label])
      end
    end
    expectAll("before the clicks")
    for index, step in ipairs({
      { TRACKER_TSM, "click" }, { TSM, "click" }, { TRACKER_TSM, "clickLabel" }, { TSM, "clickLabel" },
      { TRACKER_TSM, "clickLabel" }, { TRACKER_TSM, "click" },
    }) do
      local label, act = unpack(step)
      game.options.show(pageWith(game, label))
      choices[label] = choices[label] == "on" and "off" or "on"
      game[act](label)
      expectEqual("the sound of click " .. index, game.takeSounds(), choices[label])
      expectAll("after click " .. index)
    end
  end
end

-- "Switching beside an open tracker", with the list of loot open: it follows at once, by box and by label, also beside
-- a closed tracker. The price row stays as it is.
for _, isTrackerOpen in ipairs({ true, false }) do
  local at = isTrackerOpen and ", tracker open" or ", tracker closed"
  local game = openWithTracker("on", "on")
  game.character().session.lines[1] = "1797854400 16000"
  game.clickList()
  if not isTrackerOpen then game.type("tracker") end
  game.takeSounds()
  local windows = game.openWindows()
  for index, act in ipairs({ "click", "clickLabel", "clickLabel", "click" }) do
    game[act](TRACKER_TSM)
    local isOn = index % 2 == 0
    expectEqual("the list after click " .. index .. at, game.readLoot(),
      isOn and "1g 60s / 2g 50s, 1g 60s / 1g 60s" or "1g 60s, 1g 60s")
    if isTrackerOpen then
      expectEqual("the tracker beside the list, click " .. index, game.readTracker(), isOn and WITH_TSM or VENDOR_ONLY)
    end
    expectEqual("the row beside the list, click " .. index .. at, game.readRealRow(), TWO_PRICES)
    expectEqual("the sound beside the list, click " .. index .. at, game.takeSounds(), isOn and "on" or "off")
  end
  expectEqual("the windows after the clicks" .. at, game.openWindows(), windows)
end

do -- the same click while the tracker is closed: it follows when it opens
  local game = openWithTracker("on", "on")
  game.type("tracker")
  game.click(TRACKER_TSM)
  expectEqual("windows after a click beside a closed tracker", game.openWindows(), "PriceRow")
  game.type("tracker")
  expectEqual("the tracker that was closed", game.readTracker(), VENDOR_ONLY)
end

-- Kept after a login and a reload, but only for this character: "Another character"
for _, arrival in ipairs({ "login", "reload" }) do
  local game = openWithTracker("on", "on")
  game.click(TRACKER_TSM)
  game.click("Gold tracker")
  local saved = game.leave()
  local back = openTSMPage("works", saved, arrival)
  back.options.show()
  back.click("Gold tracker")
  expectEqual("the switch after a " .. arrival, back.readTSM(TRACKER_TSM), "off")
  expectEqual("the tracker after a " .. arrival, back.readTracker(), VENDOR_ONLY)
  local other = openTSMPage("works", { account = saved.account }, arrival)
  other.options.show()
  expectEqual("the switch of another character", other.box("Gold tracker").isChecked, true)
  expectEqual("the switch below it of another character", other.readTSM(TRACKER_TSM), "on")
end

-- What is saved. Anything but false counts as on, and looking changes nothing.
for _, value in ipairs({ true, 0, "no", {}, false }) do
  local game = openTSMPage("works", { character = { trackerTSM = value } })
  game.options.show()
  expectEqual("the switch of the tracker with " .. tostring(value), game.readTSM(TRACKER_TSM),
    value == false and "off" or "on")
  game.options.close()
  expectSameTable("saved in the tracker after looking at " .. tostring(value), value,
    game.leave().character.trackerTSM)
end

-- "Gold tracker off" and "Gold tracker off and TSM missing": gray at once and without a note, whatever TSM does
for _, state in ipairs({ "works", "not installed", "switched off", "not loaded", "without prices", "failing" }) do
  for _, choice in ipairs({ "on", "off" }) do
    local name = ("gold off, TSM %s, switch %s"):format(state, choice)
    local game = openTSMPage(state, saveChoice(TRACKER_TSM, choice))
    game.options.show()
    local shown = state == "works" and choice or grayWith(choice, state)
    expectEqual("before " .. name, game.readTSM(TRACKER_TSM), shown)
    game.click("Gold tracker")
    expectEqual(name, game.readTSM(TRACKER_TSM), "gray, " .. choice)

    local account, character = copy(game.account()), copy(game.character())
    game.takeSounds()
    game.tsm.takeCounts()
    for _, act in ipairs({ "click", "clickLabel" }) do game[act](TRACKER_TSM) end
    game.setColorblind(true) -- draws the page
    expectEqual(name .. ", after the clicks", game.readTSM(TRACKER_TSM), "gray, " .. choice)
    expectEqual(name .. ", sounds of the clicks", game.takeSounds(), "")
    expectEqual(name .. ", questions to TSM", game.tsm.takeCounts(), "")
    expectSameTable(name .. ", the account after the clicks", account, game.account())
    expectSameTable(name .. ", the character after the clicks", character, game.character())
    game.pointAt(game.box(TRACKER_TSM))
    expectEqual(name .. ", tooltip", game.options.readTooltip(), explain(TRACKER_TSM))
    game.pointAt(nil)
    game.options.show(game.options.rowPage)
    expectEqual(name .. ", the switch of the row", game.readTSM(), state == "works" and "on" or grayWith("on", state))

    game.options.show()
    game.click("Gold tracker")
    expectEqual("after " .. name, game.readTSM(TRACKER_TSM), shown)
  end
end

-- TSM gets its prices while the page is open: the tracker finds out and then draws the page too.
do
  local game = openTSMPage("without prices", { character = {
    session = newGoldSession({ runningSince = 7 }), trackerWindow = { isOpen = true },
  } }, "reload")
  game.options.show()
  expectEqual("the switch before the prices", game.readTSM(TRACKER_TSM), grayWith("on", "without prices"))
  game.tsm.run()
  game.pass(10)
  expectEqual("the switch after the prices", game.readTSM(TRACKER_TSM), "on")
end

-- "After the update": the second value is there without a click. The items from before count at their vendor price.
do
  local game = openTSMPage("works", { character = {
    session = newGoldSession({ items = 1000 }), trackerWindow = { isOpen = false },
  } })
  game.type("tracker")
  expectEqual("the tracker after the update", game.readTracker(), VENDOR_ONLY .. " / " .. VENDOR_ONLY)
end

do -- in a fight
  local game = openWithTracker("on", "on")
  game.options.isInFight = true
  game.fire("PLAYER_REGEN_DISABLED")
  for index, act in ipairs({ "click", "clickLabel", "clickLabel", "click" }) do
    game[act](TRACKER_TSM)
    expectEqual("the switch of the tracker in a fight, click " .. index, game.readTSM(TRACKER_TSM),
      index % 2 == 0 and "on" or "off")
    expectEqual("the tracker in a fight, click " .. index, game.readTracker(),
      index % 2 == 0 and WITH_TSM or VENDOR_ONLY)
  end
  expectEqual("the chat after the clicks in a fight", #game.chat, 0)
end

-- "Two prices in the preview". The widest word is 65 wide, so names and sums need 30 + 8 + 65 = 103. One line of 12
-- signs leaves 129.8 at 90%, from 100% on it takes two, and at 150% three. In one line the row is 56 high, with more it
-- is as high as with one price. So at 150% it gets 80 / 86 there too.
do
  local game = openTSMPage("works")
  for size, place in pairs({
    [80] = "117 81.6 430 44.8", [90] = "117 78.8 430 50.4", [100] = "117 75 430 58", [110] = "117 72.1 430 63.8",
    [125] = "117 67.75 430 72.5", [150] = "198.667 65.8605 266.667 76.2791",
  }) do
    game.list("Size").choose(size .. "%")
    expectEqual(("two prices in the preview at %d%%"):format(size), game.readPreview(),
      ("%s: %s: %s"):format(place, TWO_PRICES, SIGNS_AT_FIRST))
  end
  -- With letters twice as high 42 x 2 + 14 = 98, and 102 with the plate. So it gets 80 / 102: 76.86 high and 337.25
  -- wide.
  game.list("Size").choose("100%")
  game.options.show()
  game.list("Text Size").choose("Gigantic")
  game.options.show(game.options.rowPage)
  expectEqual("two prices in the preview at Gigantic", game.readPreview(),
    ("163.373 65.5686 337.255 76.8627: %s: %s"):format(TWO_PRICES, SIGNS_AT_FIRST))
  expectEqual("the plate at Gigantic", game.measurePlate():match("%S+ (%S+ %S+ %S+)$"), "64 340.392 80")
end
-- Always in its box, also with two prices: each size and text size, all signs, those at first and none, and no sums,
-- small ones and very large ones. tests/row_test.lua looks at the texts in it.
for _, signs in ipairs({ false, ALL_SIGNS, NO_SIGNS }) do
  for _, price in ipairs({ 0, 4200, 1234567890 }) do
    local game = openTSMPage("works", { account = { rowSigns = signs and copy(signs) or nil } })
    game.tsm.prices["i:gem"] = price > 0 and price or nil
    game.changeBags({ {
      bag = 0, slot = 1, itemID = 3, link = "gem", quality = 2, count = 1, isBound = false, classID = 7, price = price,
    } })
    for _, textSize in ipairs(SIZES) do
      game.options.show()
      game.list("Text Size").choose(textSize)
      game.options.show(game.options.rowPage)
      for _, size in ipairs(ROW_SIZES) do
        game.list("Size").choose(size .. "%")
        local at = ("two prices, %s, %s, %d, %d%%"):format(tostring(signs), textSize, price, size)
        expectEqual("the number of prices, " .. at, game.previewRow().plan.prices, 2)
        expectInBox(game, at)
      end
    end
  end
end

-- "The credit for the prices", in one test over everything: each place that shows a price from TradeSkillMaster says on
-- pointing what that is and where it comes from, and where there is no such price, nothing says a word about it. If one
-- of them loses its credit, the message names it.

local PRICE_OF_BAGS = "The market value of your items, before the auction house takes its cut. (gold)\n"
  .. "Leaves out soulbound and gray items, and items without an auction price. (gold)\n\n"
local PRICE_OF_LOOT = "The market value of your loot, before the auction house takes its cut. (gold)\n"
  .. "Soulbound and gray items, and items without an auction price, count at their vendor price. (gold)\n\n"
local PRICE_IN_SHORT = "\n\nAuction is the market value before the auction house cut. Loot without an auction price "
  .. "counts at its vendor price. (gold)\n"
local IN_TOOLTIP = "Pricing data from TradeSkillMaster (white)\ntradeskillmaster.com (white)"

local function isIn(object, window) -- rawget: a frame can lie in a window of the game, where the walk ends
  return object ~= nil and (object == window or isIn(rawget(object, "parent"), window))
end
-- The texts in sight in this window that say "Auction"
local function findAuctions(game, window)
  local texts = {}
  for _, object in ipairs(game.created) do
    if object.text == "Auction" and object:IsVisible() and isIn(object, window) then table.insert(texts, object) end
  end
  return texts
end
local function openWindow(window, open)
  if not window:IsVisible() then open() end
  return window
end
-- Every place of the table in that requirement but the two switches, in the order in which the player goes there.
--   value: which price it shows, "row" or "tracker", which have a switch each
--   says: what stands in its tooltip, with the credit
--   go: does what brings the place into sight. Returns what the player points at, or nil without a second price
local PLACES = {
  { name = "the price row above the bags", value = "row", says = "Auction\n" .. PRICE_OF_BAGS .. IN_TOOLTIP,
    go = function(game)
      game.openBag(true)
      return findAuctions(game, game.BaggregatePriceRow)[1]
    end },
  { name = "the price row without a bag", value = "row",
    says = "Drag to move\n\nAuction (white)\n" .. PRICE_OF_BAGS .. IN_TOOLTIP,
    go = function(game)
      game.openBag(false)
      return openWindow(game.BaggregatePriceRow, function() game.type("") end).middle
    end },
  { name = "the line of the gold tracker", value = "tracker", says = "Auction\n" .. PRICE_OF_LOOT .. IN_TOOLTIP,
    go = function(game)
      game.pointer.leave()
      game.type("") -- closes the price row, so that no window has to open over another one
      return findAuctions(game, game.BaggregateTracker.secondLine)[1]
    end },
  { name = "the row of the gold tracker", value = "tracker", says = "Auction\n" .. PRICE_OF_LOOT .. IN_TOOLTIP,
    go = function(game) return findAuctions(game, game.BaggregateTracker.body)[1] end },
  { name = "the line of the list of loot", value = "tracker", says = "Auction\n" .. PRICE_OF_LOOT .. IN_TOOLTIP,
    go = function(game)
      return findAuctions(game, openWindow(game.BaggregateLoot, game.clickList).secondLine)[1]
    end },
  { name = "the heading of the list of loot", value = "tracker", says = "Auction\n" .. PRICE_OF_LOOT .. IN_TOOLTIP,
    go = function(game)
      for _, text in ipairs(findAuctions(game, game.BaggregateLoot)) do
        if text.parent ~= game.BaggregateLoot.secondLine then return text end
      end
    end },
  { name = "a session of the gold history", value = "tracker",
    says = PRICE_IN_SHORT .. IN_TOOLTIP .. "\n\n<Click to show loot> (green)",
    go = function(game)
      return openWindow(game.BaggregateHistory, function() game.press("History", game.BaggregateTracker) end)
        .list.getRows()[1]
    end },
  { name = "the small gold tracker", value = "tracker", says = PRICE_IN_SHORT .. IN_TOOLTIP,
    go = function(game)
      game.clickArrow(game.BaggregateTracker, "Minimize")
      return game.BaggregateTracker.number
    end },
}
-- What the tooltip says when the mouse has stayed there for a while
local function readAt(game, object)
  game.pointer.move(object)
  game.pass(0.31)
  return game.tooltip()
end
-- Everything that all these windows say, in sight and on pointing at each part that takes the mouse
local function readEverything(game)
  local texts = {}
  for _, name in ipairs(WINDOWS) do
    for index = 1, #game.created do
      local object = game.created[index]
      if object:IsVisible() and isIn(object, game[name]) then
        if object.text then table.insert(texts, object.text) end
        if object.takesMouse then
          game.pointAt(object)
          game.pass(0.31)
          table.insert(texts, game.tooltip())
          game.pointAt(nil) -- because some parts are there only while the mouse is on another one
        end
      end
    end
  end
  return table.concat(texts, "\n")
end
local function expectSilence(name, text)
  local lower = text:lower()
  local first = lower:find("auction", 1, true) or lower:find("tradeskillmaster", 1, true)
  assert(not first, ("%s says a word about auction prices: %s"):format(name, text:sub(math.max(1, (first or 1) - 40))))
end

do
  -- One session with a second value in the history, and a new one
  local game = openTSMPage("works", { character = { session = newGoldSession({
    items = 1000, lines = { "1797854400 16000" }, listed = 16000, secondMore = 9000,
  }), trackerWindow = { isOpen = true } } })
  game.press("Reset", game.BaggregateTracker)
  game.press("Start", game.BaggregateTracker)
  game.lootSilver(50)
  game.pass(120)
  game.press("Pause", game.BaggregateTracker)
  game.type("tracker") -- closed, so that TSM is there before it opens
  local saved = game.leave()
  expectEqual("the saved session has a second value", saved.account.history[1].secondMore, 9000)

  -- inRow, inTracker: whether they show a second price
  for state, case in pairs({
    works = { inRow = true, inTracker = true }, ["both switched off"] = {},
    ["the row switched off"] = { inTracker = true }, ["the tracker switched off"] = { inRow = true },
    ["five errors"] = { inTracker = true, reason = "failing" }, -- beside open windows, of which only the row loses it
    ["not installed"] = { reason = "not installed" }, ["switched off"] = { reason = "switched off" },
    ["not loaded"] = { reason = "not loaded" }, ["without prices"] = { reason = "without prices" },
    failing = { reason = "failing" },
  }) do
    local isRunning = not case.reason or state == "five errors"
    saved.account.tsmPrices = savedAs((case.inRow or case.reason) and "on" or "off")
    saved.character.trackerTSM = savedAs((case.inTracker or case.reason) and "on" or "off")
    game = openTSMPage(isRunning and "works" or state, copy(saved))
    game.options.close()
    game.type("tracker")
    if state == "five errors" then
      local broken = {}
      for index = 1, 5 do
        broken[index] = {
          bag = 0, slot = index, itemID = index, link = "broken " .. index, quality = 1, count = 1, isBound = false,
          classID = 7, price = 100,
        }
        game.tsm.prices["i:broken " .. index] = fail
      end
      game.openBag(true)
      expectEqual("the row before five errors", #findAuctions(game, game.BaggregatePriceRow), 1)
      game.changeBags(broken)
      expectEqual("errors of TSM", game.tsm.errors, 5)
    end

    for _, place in ipairs(PLACES) do
      local name = ("%s, TSM: %s"):format(place.name, state)
      local isThere = place.value == "row" and case.inRow or place.value == "tracker" and case.inTracker
      local object = place.go(game)
      if isThere then
        local text = readAt(game, assert(object, "there is no second price at " .. name))
        assert(text:find(place.says, 1, true), ("the credit is missing or wrong at %s: %s"):format(name, text))
      elseif object then
        expectSilence(name, readAt(game, object))
      end
    end
    game.clickArrow(game.BaggregateTracker, "Maximize")
    game.openBag(true)
    -- Whatever else says "Auction" in one of the windows, for example in a later version, has the credit too.
    local count = 0
    for _, window in ipairs(WINDOWS) do
      for _, text in ipairs(findAuctions(game, game[window])) do
        count = count + 1
        assert(readAt(game, text):find(IN_TOOLTIP, 1, true),
          ('there is an "Auction" without the credit in %s, TSM: %s'):format(window, state))
      end
    end
    expectEqual('how often the windows say "Auction", TSM: ' .. state, count,
      (case.inRow and 1 or 0) + (case.inTracker and 4 or 0))
    game.pointer.leave()
    if not case.inTracker then
      for _, isBagOpen in ipairs(case.inRow and {} or { true, false }) do
        game.openBag(isBagOpen)
        if not isBagOpen then game.type("") end
        expectEqual("the windows, TSM: " .. state, game.openWindows(), "PriceRow Tracker History Loot")
        expectSilence("one of the windows, TSM: " .. state, readEverything(game))
      end
    end
    game.pointer.leave()

    -- Both switches, also a gray one: the credit in the tooltip, and beside it the credit or the reason
    for _, label in ipairs({ TSM, TRACKER_TSM }) do
      local name = ("the switch %s, TSM: %s"):format(label, state)
      game.options.show(pageWith(game, label))
      expectEqual("the note beside " .. name, game.note(label), case.reason and TSM_GONE[case.reason][2] or CREDIT)
      for part, frame in pairs({ box = game.box(label), label = game.half(label) }) do
        game.pointAt(frame)
        local text = game.options.readTooltip()
        assert(text:find(CREDIT_BELOW .. " (gold)", 1, true),
          ("the credit is missing or wrong at the %s of %s: %s"):format(part, name, text))
        game.pointAt(nil)
      end
    end
  end
end

-- The tooltips that look for a place with room: while the game hides their size, and while something is dragged

-- hangs: the first of the places at which the tooltip hangs, by decision 3 of name-auction-prices. window: the one that
-- a drag moves which begins there, nil for none. find: returns what the player points at.
local BELOW, ABOVE = "TOPLEFT at BOTTOMLEFT 4 -4 ", "BOTTOMLEFT at TOPLEFT 4 6 "
local BESIDE, ON_THE_ROW = "TOPLEFT at TOPRIGHT 4 0 ", "BOTTOM at TOP 0 6 "
local function findListButton(game)
  for _, object in ipairs(game.created) do
    if object.frameType == "Button" and object.width == 20 and object:IsVisible() then return object end
  end
  error("there is no list button")
end
local IN_LARGE = {
  { name = "the line of the gold tracker", window = "BaggregateTracker",
    find = function(game) return findAuctions(game, game.BaggregateTracker.secondLine)[1] end },
  { name = "the row of the gold tracker", window = "BaggregateTracker",
    find = function(game) return findAuctions(game, game.BaggregateTracker.body)[1] end },
  { name = "the list button", window = "BaggregateTracker", find = findListButton },
  { name = "the line of the list of loot", window = "BaggregateLoot", hangs = BESIDE,
    find = function(game) return findAuctions(game, game.BaggregateLoot.secondLine)[1] end },
  { name = "the heading of the list of loot", window = "BaggregateLoot", hangs = BESIDE,
    find = function(game)
      local texts = findAuctions(game, game.BaggregateLoot)
      return texts[1].parent == game.BaggregateLoot.secondLine and texts[2] or texts[1]
    end },
  { name = "the row without a bag", window = "BaggregatePriceRow", hangs = ON_THE_ROW,
    find = function(game) return game.BaggregatePriceRow.middle end },
}
local IN_SMALL = {
  { name = "the small gold tracker", window = "BaggregateTracker",
    find = function(game) return game.BaggregateTracker.number end },
  { name = "the play button of the gold tracker", window = "BaggregateTracker",
    find = function(game) return game.BaggregateTracker.playButton end },
  { name = "the small XP tracker", window = "BaggregateXP", find = function(game) return game.BaggregateXP.number end },
  { name = "the play button of the XP tracker", window = "BaggregateXP",
    find = function(game) return game.BaggregateXP.playButton end },
}
local ABOVE_THE_BAGS = { name = "the row above the bags", hangs = ON_THE_ROW,
  find = function(game) return findAuctions(game, game.BaggregatePriceRow)[1] end }

-- Opens both trackers with a session each, the list of loot and the price row, with nothing over the other. top: the
-- upper edge of the trackers
local function openHanging(top)
  local game = openTSMPage("works", { character = {
    session = newGoldSession(), xpSession = newXPSession(),
    trackerWindow = { isOpen = false }, xpWindow = { isOpen = false }, -- until TSM is there
  } })
  game.options.close()
  game.type("tracker")
  game.type("xp")
  game.clickList()
  game.drag(game.BaggregateTracker, 16, top)
  game.drag(game.BaggregateXP, 300, top)
  game.drag(game.BaggregateLoot, 562, 760)
  game.type("")
  return game
end
-- Begins a drag of this window. Returns what ends it.
local function pickUp(game, name)
  local window = game[name]
  assert(window:IsVisible(), name .. " is closed")
  local part = window
  if name == "BaggregatePriceRow" then
    for _, object in ipairs(game.created) do
      if object.template == "PanelDragBarTemplate" and object.parent == window then part = object end
    end
    assert(part ~= window and part:IsVisible(), "the row cannot be dragged")
  end
  part.scripts.OnDragStart(part, "LeftButton")
  expectEqual(name .. " follows the mouse", window.isMoving, true)
  return function()
    part.scripts.OnDragStop(part)
    expectEqual(name .. " follows the mouse no more", window.isMoving, false)
  end
end

-- "Hidden size": then each hangs at its first place, whatever room that has, and nothing raises an error.
-- It still goes when the mouse leaves and at a drag, and comes back with the next pointing. hides: what is hidden
for _, hides in ipairs({ "width", "height", "both" }) do
  for top, side in pairs({ [760] = BELOW, [400] = ABOVE }) do
    local game = openHanging(top)
    game.sizeTooltip(900, 700, hides) -- so large that no place of a tracker would have room for it
    local function expectAtFirst(place)
      local name = ("%s, hidden %s, trackers up to %d"):format(place.name, hides, top)
      local object, first = place.find(game), place.hangs or side
      local text = readAt(game, object)
      expectEqual("the place at " .. name, text:sub(1, #first), first)
      for _ = 1, 2 do
        game.updateTooltip()
        expectEqual("a moment later at " .. name, game.tooltip(), text)
      end
      game.pointer.leave()
      expectEqual("the mouse has left " .. name, game.tooltip(), "")
      if not place.window then return end
      expectEqual("again at " .. name, readAt(game, object), text)
      local letGo = pickUp(game, place.window)
      expectEqual("a drag of " .. name, game.tooltip(), "")
      letGo()
      game.pointer.leave()
      expectEqual("after a drag of " .. name, readAt(game, object):sub(1, #first), first)
      game.pointer.leave()
    end
    for _, place in ipairs(IN_LARGE) do expectAtFirst(place) end
    game.clickArrow(game.BaggregateTracker, "Minimize")
    game.clickArrow(game.BaggregateXP, "Minimize")
    for _, place in ipairs(IN_SMALL) do expectAtFirst(place) end
    game.openBag(true)
    expectAtFirst(ABOVE_THE_BAGS)
  end
end

do -- When the client fails at the place, a drag still ends the tooltip.
  local game = openHanging(760)
  game.sizeTooltip({}, {}) -- nothing that a sum takes
  local line = findAuctions(game, game.BaggregateTracker.secondLine)[1]
  assert(not pcall(game.pointer.move, line), "there was no error")
  assert(game.tooltip() ~= "", "there is no tooltip")
  pickUp(game, "BaggregateTracker")
  expectEqual("a drag after an error", game.tooltip(), "")
end

-- In the middle of a drag the mouse goes on without the window, as at the edge of the screen, and crosses what has a
-- tooltip. None comes before the next pointing after the drag. dragged: the window that the player drags
for _, isSmall in ipairs({ false, true }) do
  for _, dragged in ipairs({ "BaggregateTracker", "BaggregateXP", "BaggregateLoot", "BaggregatePriceRow" }) do
    local game = openHanging(760)
    if isSmall then
      game.clickArrow(game.BaggregateTracker, "Minimize")
      game.clickArrow(game.BaggregateXP, "Minimize")
    end
    for _, place in ipairs(isSmall and IN_SMALL or IN_LARGE) do
      local name = ("%s while %s is dragged"):format(place.name, dragged)
      local object = place.find(game)
      local letGo = pickUp(game, dragged)
      expectEqual(name, readAt(game, object), "")
      game.updateTooltip()
      expectEqual(name .. ", a moment later", game.tooltip(), "")
      letGo()
      game.pass(1)
      expectEqual(name .. ", let go", game.tooltip(), "")
      game.pointer.leave()
      assert(readAt(game, object) ~= "", "no tooltip after the drag: " .. name)
      game.pointer.leave()
    end
  end
end
do -- the same for the line of the row beside open bags, whose tooltip comes later
  local game = openHanging(760)
  game.openBag(true)
  local line = ABOVE_THE_BAGS.find(game)
  for _, name in ipairs({ "BaggregateTracker", "BaggregateXP", "BaggregateLoot" }) do
    local letGo = pickUp(game, name)
    expectEqual("the row above the bags while " .. name .. " is dragged", readAt(game, line), "")
    game.pointer.leave()
    letGo()
    game.pointer.move(line)
    game.pass(0.1)
    letGo = pickUp(game, name)
    game.pass(1)
    expectEqual("a drag of " .. name .. " in the 0.3 seconds", game.tooltip(), "")
    letGo()
    game.pointer.leave()
  end
  -- A window that is closed in the middle of its drag ends it.
  pickUp(game, "BaggregateTracker")
  game.type("tracker")
  assert(readAt(game, line) ~= "", "no tooltip after a window was closed in the middle of a drag")
end

-- The questions

local RESET_TEXT = "Reset the window positions?\n\nThe price row, both trackers, both histories and the loot list go "
  .. "back to their default positions."
local DEFAULTS_TEXT = "Reset the settings on this page?\n\nThe tracker settings are reset for this character only. "
  .. "Window positions, sessions, histories and loot lists are kept."
local ROW_DEFAULTS_TEXT = "Reset the settings on this page?\n\n"
  .. 'Size, signs, "Auction prices" and "Open with the bags" go back to their defaults.'
local GATHERING_DEFAULTS_TEXT = "Reset the settings on this page?\n\n"
  .. "Beam, arrow and radar are turned off, and the beam is gold again. Your own color is forgotten. Your places are "
  .. "kept."
-- word: of the button that asks. page: the field of game.options with the page it is on
local QUESTIONS = {
  ["Reset Position"] = { "BAGGREGATE_RESET_POSITION", RESET_TEXT, word = "Reset Position", page = "page" },
  Defaults = { "BAGGREGATE_DEFAULTS", DEFAULTS_TEXT, word = "Defaults", page = "page" },
  ["Defaults of the row"] = { "BAGGREGATE_ROW_DEFAULTS", ROW_DEFAULTS_TEXT, word = "Defaults", page = "rowPage" },
  ["Defaults of Gathering"] = {
    "BAGGREGATE_GATHERING_DEFAULTS", GATHERING_DEFAULTS_TEXT, word = "Defaults", page = "gatheringPage",
  },
}
-- Goes to the page with this button, if it is not there yet, and presses it.
local function askFor(game, name)
  local page = game.options[QUESTIONS[name].page]
  game.options.show(page)
  game.pressPage(QUESTIONS[name].word, page)
end

-- A player who has changed everything: every setting, the places of all windows and both sessions, and the two choices
-- that only v0.0.10-alpha and older ones know.
-- isGoldOpen: whether the gold tracker was open when it was switched off.
local function openChanged(isGoldOpen)
  local game = openPage({
    account = {
      opensWithBags = false, itemSigns = false, highlight = "off", textSize = "gigantic", panelSide = "above",
      rowSize = 80, rowSigns = { key = true, weapon = false }, tsmPrices = false,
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
      trackerTSM = false,
      xpSession = newXPSession(), xpWindow = { isOpen = false, isOff = true },
    },
  })
  game.takeSounds()
  return game
end
local ROW_CHANGED = "off, 80% >, Armor/Consumables/Reagents/Recipes/Quest Items/Key/" .. RARITIES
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
  local function read() return game.read() .. ", " .. game.readRow() end
  local page = game.options[case.page]
  game.options.show(game.options.rowPage) -- each of the two that read looks at is drawn once
  local places, windows = game.places(), game.openWindows()
  local account, character = copy(game.account()), copy(game.character())
  local box, before = game.boxes[case[1] ], nil
  for count, answer in ipairs({ "Cancel", "Escape", "closing", "another page", "our other page", "Cancel" }) do
    askFor(game, name) -- it asks every time
    before = before or read()
    expectEqual("the question of " .. name, readQuestions(game), name)
    expectEqual("how often it asked, " .. name, box.count, count)
    expectEqual("nothing has happened yet, " .. name, read(), before)
    if answer == "Cancel" then
      box.press("Cancel")
      expectEqual("the options after Cancel, " .. name, game.options.isOpen(), true)
    elseif answer == "Escape" then
      game.escape()
      expectEqual("the options after the first Escape, " .. name, game.options.isOpen(), true)
    elseif answer == "closing" then
      game.options.close()
    elseif answer == "another page" then
      game.options.showAnother()
    else
      game.options.show(page == game.options.page and game.options.rowPage or game.options.page)
    end
    expectEqual(("the question of %s after %s"):format(name, answer), readQuestions(game), "")
    expectEqual(("the pages of %s after %s"):format(name, answer), read(), before)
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

  -- "Both buttons", also those of two pages
  for other in pairs(QUESTIONS) do
    if other ~= name then
      askFor(game, name)
      askFor(game, other)
      expectEqual("the question after both buttons", readQuestions(game), other)
      askFor(game, name)
      expectEqual("the question after both buttons and the first again", readQuestions(game), name)
      expectSameTable("account after both buttons", account, game.account())
    end
  end
end

-- Defaults, confirmed on the first page, and as the game does it for "All Settings", which counts for both our pages:
-- on each of the two, on another one, with the options closed, and in a fight. It has asked by then.
for name, act in pairs({
  Confirmed = function(game)
    game.pressPage("Defaults")
    expectEqual("answer of the box", game.boxes.BAGGREGATE_DEFAULTS.press("Reset"), nil)
    expectEqual("the question after Reset", readQuestions(game), "")
  end,
  ["All Settings"] = function(game) game.options.resetAll() end,
  ["All Settings on the page of the row"] = function(game)
    game.options.show(game.options.rowPage)
    game.options.resetAll()
  end,
  ["All Settings on another page"] = function(game)
    game.options.showAnother()
    game.options.resetAll()
  end,
  ["All Settings with the options closed"] = function(game)
    game.options.close()
    game.options.resetAll()
  end,
  ["All Settings in a fight"] = function(game)
    game.options.isInFight = true
    game.options.resetAll()
  end,
}) do
  for _, isGoldOpen in ipairs({ true, false }) do
    local at = name .. (isGoldOpen and ", gold open before" or ", gold closed before")
    local game = openChanged(isGoldOpen)
    expectEqual("the page before, " .. at, game.read(),
      ("off, < Off, off (%s), off (%s), < Gigantic, can be reset"):format(KEPT, KEPT))
    expectEqual("the signs before, " .. at, game.signs(), UNSIGNED)
    local account, character = game.account(), game.character()
    local kept, contents = {}, {}
    for _, field in ipairs({ "hiddenQualities", "panelPlace", "history", "xpHistory" }) do
      kept[field] = account[field]
    end
    local isBoth = name ~= "Confirmed"
    if not isBoth then kept.rowSigns = account.rowSigns end
    for _, field in ipairs({ "session", "xpSession", "trackerWindow", "xpWindow" }) do
      kept[field] = character[field]
    end
    for field, value in pairs(kept) do contents[field] = copy(value) end
    contents.trackerWindow.isOff, contents.xpWindow.isOff = nil, nil

    act(game)
    local wasAsked = name == "Confirmed" and 1 or 0
    expectEqual("questions, " .. at, game.boxes.BAGGREGATE_DEFAULTS.count, wasAsked)
    expectEqual("sounds, " .. at, game.takeSounds(), "")
    for _, field in ipairs({ "itemSigns", "highlight", "textSize" }) do
      expectEqual(field .. " after " .. at, account[field], nil)
    end
    expectEqual("rowSize after " .. at, account.rowSize, not isBoth and 80 or nil)
    if isBoth then expectEqual("rowSigns after " .. at, account.rowSigns, nil) end
    local opensWithBags = nil
    if not isBoth then opensWithBags = false end
    expectEqual("opensWithBags after " .. at, account.opensWithBags, opensWithBags)
    expectEqual("tsmPrices after " .. at, account.tsmPrices, opensWithBags) -- goes back together with it
    expectEqual("trackerTSM after " .. at, character.trackerTSM, nil)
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
      ("on, Glow >, on (%s), on (%s), Same as the game >, can be reset"):format(PAUSED, PAUSED))
    expectEqual("the preview after " .. at, game.slots() .. " " .. game.signs(), GLOWING .. " " .. SIGNED)
    game.options.show(game.options.rowPage)
    expectEqual("the page of the row after " .. at, game.readRow(), isBoth and ROW_AT_FIRST or ROW_CHANGED)
    game.openBag(true)
    expectEqual("the signs in the bags after " .. at, game.countBagSigns(), 1)
    expectEqual("the bags after " .. at, game.openWindows(),
      (isBoth and "PriceRow" or "") .. (isBoth and isGoldOpen and " " or "") .. (isGoldOpen and "Tracker" or ""))
    expectEqual("the menu of the gear after " .. at, game.useGear(),
      (isGoldOpen and "[x]" or "[ ]") .. " Gold tracker, [ ] XP tracker, line, Options")
    expectEqual("the texts after " .. at, game.textHeights(), "12 10 12")
  end
end

-- "Defaults of the price row", confirmed: "Confirmed" and "Only this page". A row that is open follows at once.
for _, isGoldOpen in ipairs({ true, false }) do
  local game = openChanged(isGoldOpen)
  game.type("")
  local windows = game.openWindows()
  game.options.show(game.options.rowPage)
  expectEqual("the page of the row before its Defaults", game.readRow(), ROW_CHANGED)
  expectEqual("the scale of the row before its Defaults", game.BaggregatePriceRow:GetScale(), 0.8)
  local account, character, places = copy(game.account()), copy(game.character()), game.places()
  askFor(game, "Defaults of the row")
  expectEqual("answer of the box of the row", game.boxes.BAGGREGATE_ROW_DEFAULTS.press("Reset"), nil)
  expectEqual("the question of the row after Reset", readQuestions(game), "")
  expectEqual("the page of the row after its Defaults", game.readRow(), ROW_AT_FIRST)
  expectEqual("the scale of the row after its Defaults", game.BaggregatePriceRow:GetScale(), 1)
  expectEqual("the sounds of the Defaults of the row", game.takeSounds(), "")
  account.opensWithBags, account.rowSize, account.rowSigns, account.tsmPrices = nil, nil, nil, nil
  expectSameTable("the account after the Defaults of the row", account, game.account())
  expectSameTable("the character after the Defaults of the row", character, game.character())
  expectEqual("windows after the Defaults of the row", game.openWindows(), windows)
  assert(game.places() ~= places, "the row has not got its size back")
  game.type("")
  game.openBag(true)
  expectEqual("the bags after the Defaults of the row", game.BaggregatePriceRow:IsVisible(), true)
end

-- "Confirmed" with a second price, beside a row that is open without bags, and "Without TSM"
for _, state in ipairs({ "works", "not installed", "switched off", "not loaded", "without prices" }) do
  local game = openTSMPage(state, { account = {
    rowSize = 80, rowSigns = { key = true }, opensWithBags = false, tsmPrices = false, highlight = "frame",
  } })
  game.type("")
  local shown = state == "works" and "on" or grayWith("on", state)
  local prices = state == "works" and TWO_PRICES or ONE_PRICE
  expectEqual("the switch before Defaults, TSM " .. state, game.readTSM(), (shown:gsub("on", "off", 1)))
  expectEqual("the row before Defaults, TSM " .. state, game.readRealRow(), ONE_PRICE)
  askFor(game, "Defaults of the row")
  expectEqual("the row while Defaults asks, TSM " .. state, game.readRealRow(), ONE_PRICE)
  game.boxes.BAGGREGATE_ROW_DEFAULTS.press("Reset")
  expectEqual("the page after Defaults, TSM " .. state, game.readRow(), ROW_AT_FIRST)
  expectEqual("the switch after Defaults, TSM " .. state, game.readTSM(), shown)
  expectEqual("the preview after Defaults, TSM " .. state, readPrices(game), prices)
  expectEqual("the row after Defaults, TSM " .. state, game.readRealRow(), prices)
  expectEqual("the scale of the row after Defaults, TSM " .. state, game.BaggregatePriceRow:GetScale(), 1)
  local saved = game.leave()
  expectSameTable("the account after Defaults, TSM " .. state, { highlight = "frame", history = {}, xpHistory = {} },
    saved.account)
  local back = openTSMPage("works", saved)
  expectEqual("the switch once TSM is back, before " .. state, back.readTSM() .. ", " .. readPrices(back),
    "on, " .. TWO_PRICES)
end

-- "TSM in the gold tracker": Defaults of the first page and "All Settings" switch it on, with the tracker open and with
-- it switched off. Defaults of the other page leave it alone.
for name, act in pairs({
  Defaults = function(game)
    askFor(game, "Defaults")
    game.boxes.BAGGREGATE_DEFAULTS.press("Reset")
  end,
  ["All Settings"] = function(game) game.options.resetAll() end,
}) do
  for _, isOff in ipairs({ false, true }) do
    local at = ("after %s, gold tracker %s"):format(name, isOff and "off" or "on")
    local game = openWithTracker("off", "off")
    if isOff then game.click("Gold tracker") end
    game.takeSounds()
    askFor(game, "Defaults of the row")
    game.boxes.BAGGREGATE_ROW_DEFAULTS.press("Reset")
    expectEqual("the choice after Defaults of the row", game.character().trackerTSM, false)
    game.options.show()
    act(game)
    expectEqual("the choice " .. at, game.character().trackerTSM, nil)
    expectEqual("the switch " .. at, game.readTSM(TRACKER_TSM), "on")
    expectEqual("the tracker " .. at, game.readTracker(), WITH_TSM)
    expectEqual("the height of the tracker " .. at, game.BaggregateTracker:GetHeight(),
      openWithTracker("on", "on").BaggregateTracker:GetHeight())
    expectEqual("sounds " .. at, game.takeSounds(), "")
  end
end

-- "All Settings" with the page closed, beside an open row
do
  local game = openTSMPage("works", { account = { tsmPrices = false } })
  game.options.close()
  game.type("")
  expectEqual("the row before All Settings", game.readRealRow(), ONE_PRICE)
  game.options.resetAll()
  expectEqual("the row after All Settings", game.readRealRow(), TWO_PRICES)
  expectEqual("saved after All Settings", game.account().tsmPrices, nil)
  game.options.show(game.options.rowPage)
  expectEqual("the page after All Settings", game.readTSM() .. ", " .. readPrices(game), "on, " .. TWO_PRICES)
end

-- Defaults beside open bags: the signs are there at once.
for _, isShown in ipairs({ true, false }) do
  local game = newGame({ account = { itemSigns = false } })
  if isShown then game.options.show() end
  game.openBag(true)
  expectEqual("signs in the bags before Defaults", game.countBagSigns(), 0)
  game.options.resetAll()
  expectEqual("signs in the bags after Defaults", game.countBagSigns(), 1)
end

do -- "Open windows" with another text size: all six are larger at once and stay where they are
  local game = openPage({ character = {
    session = newGoldSession(), trackerWindow = { isOpen = false },
    xpSession = newXPSession(), xpWindow = { isOpen = false },
  } })
  for _, command in ipairs({ "", "tracker", "xp" }) do game.type(command) end
  game.press("History", game.BaggregateTracker)
  game.press("History", game.BaggregateXP)
  game.clickList()
  local windows = { "BaggregatePriceRow", "BaggregateTracker", "BaggregateXP", "BaggregateHistory",
    "BaggregateXPHistory", "BaggregateLoot" }
  local function measureAll()
    local sizes = {}
    for index, name in ipairs(windows) do
      local window = game[name]
      assert(window:IsVisible(), name .. " is closed")
      sizes[index] = { height = window:GetHeight(), left = window:GetLeft(), top = window:GetTop() }
    end
    return sizes
  end
  local before = measureAll()
  game.list("Text Size").choose("Gigantic")
  for index, size in ipairs(measureAll()) do
    local name = windows[index]
    assert(size.height > before[index].height, name .. " is not larger with the largest text")
    if index > 1 then -- the corner of the row is not promised
      expectEqual("upper edge with the largest text, " .. name, size.top, math.max(before[index].top, size.height))
    end
  end
  game.list("Text Size").choose("Same as the game")
  for index, size in ipairs(measureAll()) do
    expectEqual("height with the game's text again, " .. windows[index], size.height, before[index].height)
  end
end

do -- "All Settings" when nothing was ever chosen, and no page of ours was ever shown
  local game = newGame({ character = { session = newGoldSession() } })
  local account, character, places = copy(game.account()), copy(game.character()), game.places()
  game.options.resetAll()
  expectSameTable("account after nothing to reset", account, game.account())
  expectSameTable("character after nothing to reset", character, game.character())
  expectEqual("places after nothing to reset", game.places(), places)
end

do -- Reset Position, confirmed, with all windows dragged and open
  local game = openPage({ character = {
    session = newGoldSession(), trackerWindow = { isOpen = false },
    xpSession = newXPSession(), xpWindow = { isOpen = false },
  } })
  for _, command in ipairs({ "", "tracker", "xp" }) do game.type(command) end
  game.press("History", game.BaggregateTracker)
  game.clickList()
  local first = game.places()
  for index, name in ipairs({ "BaggregateTracker", "BaggregateXP", "BaggregateHistory", "BaggregateLoot" }) do
    game.drag(game[name], 100 * index, 760 - 50 * index)
  end
  game.account().panelPlace = { left = 5, bottom = 6 }
  assert(game.places() ~= first, "the windows have not moved")
  game.click("Item signs")
  game.pressPage("Reset Position")
  game.boxes.BAGGREGATE_RESET_POSITION.press("Reset")
  expectEqual("the question after its Reset", readQuestions(game), "")
  expectEqual("the places after the reset", game.places(), first)
  expectEqual("the chosen place after the reset", game.account().panelPlace, nil)
  expectEqual("the page after the reset", game.read(),
    ("off, Glow >, on (%s), on (%s), Same as the game >, gray"):format(PAUSED, PAUSED))
end

-- The ways to the pages. page: the field of game.options with the one that opens. areOff: with both trackers off

local WAYS = {
  ["By command"] = { page = "page", go = function(game) game.type("options") end },
  ["By command, in capitals"] = { page = "page", go = function(game) game.type("OPTIONS") end },
  ["Right-click"] = { page = "page", go = function(game) game.clickEntry("RightButton") end },
  ["From the gear"] = { page = "rowPage", go = function(game) game.useGear("Options") end },
  ["From the gear, both off"] = { page = "rowPage", areOff = true, go = function(game)
    expectEqual("a menu with both off", game.useGear(), "")
  end },
}
for name, way in pairs(WAYS) do
  local go = way.go
  local function newPlayer()
    return newGame({ character = {
      session = newGoldSession(), trackerWindow = { isOpen = true, isOff = way.areOff },
      xpSession = newXPSession(), xpWindow = { isOpen = true, isOff = way.areOff },
    } })
  end
  local game = newPlayer()
  local windows = game.openWindows()
  local function expectPage(at, isOpen)
    for _, field in ipairs({ "page", "rowPage", "gatheringPage" }) do
      expectEqual(("%s, %s, %s"):format(name, at, field), game.options[field]:IsVisible(),
        isOpen and field == way.page)
    end
  end
  go(game)
  expectPage("the pages", true)
  expectEqual(name .. ", the chat", #game.chat, 0)
  expectEqual(name .. ", the other windows", game.openWindows(), windows)
  expectEqual(name .. ", our sounds", game.takeSounds(), "")
  go(game)
  expectPage("twice", true)
  game.options.show(way.page == "page" and game.options.rowPage or game.options.page)
  go(game)
  expectPage("from our other page", true)

  -- "In a fight": also with the options closed again, at another page, and never opened
  for state, prepare in pairs({
    ["closed"] = function() game.options.close() end,
    ["at another page"] = function() game.options.showAnother() end,
    ["never opened"] = function() end,
  }) do
    game = newPlayer()
    if state ~= "never opened" then go(game) end
    prepare()
    local isOpen = game.options.isOpen()
    game.options.isInFight = true
    go(game)
    expectEqual(("%s in a fight, %s, the chat"):format(name, state), table.concat(game.chat, "\n"), IN_A_FIGHT)
    expectPage("in a fight, " .. state, false)
    game.options.isInFight = false
    game.fire("PLAYER_REGEN_ENABLED")
    game.pass(60)
    expectPage("after a fight, " .. state, false)
    expectEqual(("%s after a fight, %s, the options"):format(name, state), game.options.isOpen(), isOpen)
    expectEqual(("%s after a fight, %s, lines"):format(name, state), #game.chat, 1)
    go(game)
    expectPage("after a fight, asked again, " .. state, true)
  end
end

-- "To the price row", also when a fight has begun on the page: then only the line comes, and the page stays.
do
  local game = openPage()
  expectEqual("a row that is no longer on the first page", pcall(game.textIn, "Open with the bags"), false)
  game.options.isInFight = true
  game.fire("PLAYER_REGEN_DISABLED")
  game.pressPage("Options")
  expectEqual("the first page after its button in a fight", game.options.page:IsVisible(), true)
  expectEqual("the chat after its button in a fight", table.concat(game.chat, "\n"), IN_A_FIGHT)
  game.options.isInFight = false
  game.fire("PLAYER_REGEN_ENABLED")
  game.pass(60)
  expectEqual("the page of the row after the fight", game.options.rowPage:IsVisible(), false)
  game.pressPage("Options")
  expectEqual("the page of the row after the button", game.options.rowPage:IsVisible(), true)
  expectEqual("the first page after the button", game.options.page:IsVisible(), false)
  expectEqual("lines after the button", #game.chat, 1)
  expectEqual("sounds of the button", game.takeSounds(), "")
  expectEqual("what was looked for", game.box("Open with the bags"):IsVisible(), true)
end

-- "A fight starts while the page is open", and "A fight starts" with a question
do
  local game = openPage({ character = { session = newGoldSession({ runningSince = 7 }) } }, "reload")
  game.options.isInFight = true
  game.fire("PLAYER_REGEN_DISABLED")
  game.pass(1)
  expectEqual("the page in a fight", game.options.page:IsVisible(), true)
  game.click("Item signs")
  game.list("Item highlight").choose("Off")
  game.click("Gold tracker")
  game.click("XP tracker")
  game.list("Text Size").step(1)
  expectEqual("choices in a fight", game.read(),
    "off, < Off, off (" .. KEPT .. "), off (" .. HISTORY_KEPT .. "), < Small >, gray")
  game.pressPage("Defaults")
  game.boxes.BAGGREGATE_DEFAULTS.press("Reset")
  expectEqual("Defaults in a fight", game.read(),
    "on, Glow >, on (" .. PAUSED .. "), on, Same as the game >, gray")
  game.drag(game.BaggregateTracker, 700, 600)
  game.pointAt(game.half("Window positions"))
  game.pressPage("Reset Position")
  game.boxes.BAGGREGATE_RESET_POSITION.press("Reset")
  expectEqual("Reset Position in a fight", game.places(), "Tracker 16 511")

  game.options.isInFight = false
  for name, question in pairs(QUESTIONS) do
    for _, answer in ipairs({ "Cancel", "Reset" }) do
      game.drag(game.BaggregateTracker, 700, 600)
      game.options.show()
      game.pointAt(game.half("Window positions"))
      askFor(game, name)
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
do -- the same with everything on the page of the row, beside open bags
  local game = openRowPage()
  game.openBag(true)
  game.options.isInFight = true
  game.fire("PLAYER_REGEN_DISABLED")
  game.pass(1)
  game.click("Open with the bags")
  game.list("Size").step(1)
  game.signBox("Poor").box:Click()
  expectEqual("choices on the page of the row in a fight", game.readRow(),
    "off, < 110% >, " .. SIGNS_AT_FIRST:gsub("Poor/", ""))
  askFor(game, "Defaults of the row")
  game.boxes.BAGGREGATE_ROW_DEFAULTS.press("Reset")
  expectEqual("Defaults of the row in a fight", game.readRow(), ROW_AT_FIRST)
  expectEqual("the page of the row in a fight", game.options.rowPage:IsVisible(), true)
end

-- The page Gathering with its first switch. The four settings of the game as game.readSettings() says them, and those
-- that the beam needs. What becomes of them in every other case is in tests/near_beam_test.lua.

local OWN_SETTINGS, BEAM_SETTINGS = "1 0 10 0", "3 1 20.25 2"
local KEY_IS_ON = "on (The game's Interact Key is on too.)"
local KEY_OFF = "off (Off, because the Interact Key was turned off.)"

-- Logs in, waits until the addon looks at the settings, and opens the page. skills: numbers of the professions
local function openGatheringPage(saved, arrival, skills)
  local game = newGame(saved, arrival)
  game.skills = skills or game.skills
  game.fire("PLAYER_LOGIN")
  game.pass(6)
  game.options.show(game.options.gatheringPage)
  game.takeSounds()
  return game
end

do -- "After the update", and a click on the box and on the label
  local game = openGatheringPage()
  expectEqual("the beam after the update", game.readBeam(), "off")
  expectEqual("saved after the update", game.account().nearBeam, nil)
  game.leave()
  expectEqual("settings after the update", game.readSettings(), OWN_SETTINGS)
  expectEqual("writes after the update", #game.writes, 0)
  for _, act in ipairs({ "click", "clickLabel" }) do
    game = openGatheringPage()
    game[act](NEAR_BEAM)
    expectEqual(act .. ", on", game.readBeam(), KEY_IS_ON)
    expectEqual(act .. ", on, settings", game.readSettings(), BEAM_SETTINGS)
    expectEqual(act .. ", on, saved", game.account().nearBeam, true)
    expectEqual(act .. ", on, sound", game.takeSounds(), "on")
    game[act](NEAR_BEAM)
    expectEqual(act .. ", off", game.readBeam(), "off")
    expectEqual(act .. ", off, settings", game.readSettings(), OWN_SETTINGS)
    expectEqual(act .. ", off, saved", game.account().nearBeam, nil)
    expectEqual(act .. ", off, sound", game.takeSounds(), "off")
  end
end

do -- without a profession that fits: gray with its tick, and a click does nothing
  for _, isOn in ipairs({ false, true }) do
    local game = openGatheringPage({ account = { nearBeam = isOn or nil } }, nil, { 393 })
    local gray = "gray, " .. (isOn and "on" or "off") .. " (Needs Herbalism or Mining.)"
    expectEqual("without a profession", game.readBeam(), gray)
    game.click(NEAR_BEAM)
    game.clickLabel(NEAR_BEAM)
    expectEqual("without a profession, after two clicks", game.readBeam(), gray)
    expectEqual("without a profession, sounds", game.takeSounds(), "")
    expectEqual("without a profession, saved", game.account().nearBeam, isOn or nil)
    expectEqual("without a profession, settings", game.readSettings(), OWN_SETTINGS)
    game.pointAt(game.box(NEAR_BEAM))
    expectEqual("without a profession, tooltip", game.options.readTooltip(), explain(NEAR_BEAM))
    game.pointAt(nil)

    -- "Learning a profession", with the page open, and forgetting it
    game.skills = { 393, 186 }
    game.fire("SKILL_LINES_CHANGED")
    expectEqual("a profession is learned", game.readBeam(), isOn and KEY_IS_ON or "off")
    expectEqual("a profession is learned, settings", game.readSettings(), isOn and BEAM_SETTINGS or OWN_SETTINGS)
    game.skills = { 393 }
    game.fire("SKILL_LINES_CHANGED")
    expectEqual("a profession is forgotten", game.readBeam(), gray)
    expectEqual("a profession is forgotten, settings", game.readSettings(), OWN_SETTINGS)
  end
end

local NO_GAMEPAD = "Doesn't work with the interface for gamepads."

do -- "Interface for gamepads": the note says that nothing happens, and not that the Interact Key is on too.
  local game = openGatheringPage()
  game.click(NEAR_BEAM)
  game.hasGamepad = true
  game.options.showAnother() -- the choice of the interface stands on a page of the game
  game.options.show(game.options.gatheringPage)
  expectEqual("with a gamepad", game.readBeam(), "on (" .. NO_GAMEPAD .. ")")
  game.options.showAnother()
  game.hasGamepad = false
  game.options.show(game.options.gatheringPage)
  expectEqual("without it again", game.readBeam(), KEY_IS_ON)
end

-- "Turned off in the game's options", with the page open and at another one, until the next click or login
for _, isOpen in ipairs({ true, false }) do
  local game = openGatheringPage()
  game.click(NEAR_BEAM)
  if not isOpen then game.options.showAnother() end
  game.set("SoftTargetInteract", "1")
  if not isOpen then game.options.show(game.options.gatheringPage) end
  expectEqual("the Interact Key was turned off", game.readBeam(), KEY_OFF)
  expectEqual("the Interact Key was turned off, settings", game.readSettings(), OWN_SETTINGS)
  game.options.close()
  game.options.show(game.options.gatheringPage)
  expectEqual("the Interact Key was turned off, the page again", game.readBeam(), KEY_OFF)
  local saved = game.leave()
  expectEqual("the Interact Key was turned off, after a login", openGatheringPage(saved).readBeam(), "off")
  game.click(NEAR_BEAM)
  expectEqual("the Interact Key was turned off, a click", game.readBeam(), KEY_IS_ON)
  game.click(NEAR_BEAM)
  expectEqual("the Interact Key was turned off, another click", game.readBeam(), "off")
end

-- "Defaults", and "All Settings" on this page, on our two others, on one of the game and with the options closed, each
-- outside a fight and in one. In a fight the settings follow after it, and nothing is blocked.
for name, act in pairs({
  Defaults = function(game)
    game.pressPage("Defaults", game.options.gatheringPage)
    expectEqual("the question of the page Gathering", readQuestions(game), "Defaults of Gathering")
    game.boxes.BAGGREGATE_GATHERING_DEFAULTS.press("Cancel")
    expectEqual("the beam after Cancel", game.readBeam(), KEY_IS_ON)
    game.pressPage("Defaults", game.options.gatheringPage)
    game.boxes.BAGGREGATE_GATHERING_DEFAULTS.press("Reset")
  end,
  ["All Settings"] = function(game) game.options.resetAll() end,
  ["All Settings on the first page"] = function(game)
    game.options.show()
    game.options.resetAll()
  end,
  ["All Settings on the page of the row"] = function(game)
    game.options.show(game.options.rowPage)
    game.options.resetAll()
  end,
  ["All Settings on another page"] = function(game)
    game.options.showAnother()
    game.options.resetAll()
  end,
  ["All Settings with the options closed"] = function(game)
    game.options.close()
    game.options.resetAll()
  end,
}) do
  for _, isInFight in ipairs({ false, true }) do
    local at = name .. (isInFight and " in a fight" or "")
    local game = openGatheringPage({ account = { opensWithBags = false } })
    game.click(NEAR_BEAM)
    local function setFight(isFighting)
      if not isInFight then return end
      if isFighting then game.fire("PLAYER_REGEN_DISABLED") end
      game.options.isInFight = isFighting
      if not isFighting then game.fire("PLAYER_REGEN_ENABLED") end
    end
    setFight(true)
    act(game)
    expectEqual(at .. ", saved", game.account().nearBeam, nil)
    expectEqual(at .. ", settings", game.readSettings(), isInFight and BEAM_SETTINGS or OWN_SETTINGS)
    setFight(false)
    expectEqual(at .. ", settings after it", game.readSettings(), OWN_SETTINGS)
    expectEqual(at .. ", own settings", game.account().ownInteract, nil)
    expectEqual(at .. ", blocked", game.blocked, 0)
    game.options.show(game.options.gatheringPage)
    expectEqual(at .. ", the page", game.readBeam(), "off")
    expectEqual(at .. ", are the other pages kept", game.account().opensWithBags == false, name == "Defaults")
  end
end
for _, page in ipairs({ "page", "rowPage" }) do -- Defaults of the others leave the beam alone.
  local game = openGatheringPage()
  game.click(NEAR_BEAM)
  game.options.show(game.options[page])
  game.pressPage("Defaults", game.options[page])
  game.boxes[page == "page" and "BAGGREGATE_DEFAULTS" or "BAGGREGATE_ROW_DEFAULTS"].press("Reset")
  expectEqual("the beam after Defaults of another page", game.account().nearBeam, true)
  expectEqual("settings after Defaults of another page", game.readSettings(), BEAM_SETTINGS)
end

do -- "Click in a fight", with the page open
  local game = openGatheringPage()
  game.fire("PLAYER_REGEN_DISABLED")
  game.options.isInFight = true
  game.click(NEAR_BEAM)
  expectEqual("switched on in a fight", game.readBeam(), "on") -- the Interact Key is not on yet
  expectEqual("switched on in a fight, settings", game.readSettings(), OWN_SETTINGS)
  game.options.isInFight = false
  game.fire("PLAYER_REGEN_ENABLED")
  expectEqual("switched on in a fight, after it", game.readBeam(), KEY_IS_ON)
  expectEqual("switched on in a fight, settings after it", game.readSettings(), BEAM_SETTINGS)
  game.options.isInFight = true
  game.clickLabel(NEAR_BEAM)
  expectEqual("switched off in a fight", game.readBeam(), "off")
  expectEqual("switched off in a fight, settings", game.readSettings(), BEAM_SETTINGS)
  game.options.isInFight = false
  game.fire("PLAYER_REGEN_ENABLED")
  expectEqual("switched off in a fight, settings after it", game.readSettings(), OWN_SETTINGS)
  expectEqual("in a fight, blocked", game.blocked, 0)
end

-- Kept after a login and a reload, and for every character. An earlier version leaves the field as it is, so it changes
-- nothing. Anything but true counts as off.
for _, arrival in ipairs({ "login", "reload" }) do
  local game = openGatheringPage()
  game.click(NEAR_BEAM)
  local saved = game.leave()
  saved.character = nil -- another one
  game = openGatheringPage(saved, arrival)
  expectEqual("the beam after a " .. arrival, game.readBeam(), KEY_IS_ON)
  expectEqual("settings after a " .. arrival, game.readSettings(), BEAM_SETTINGS)
end
for _, value in ipairs({ false, "true", 1, {} }) do
  expectEqual("the beam with a strange value", openGatheringPage({ account = { nearBeam = value } }).readBeam(), "off")
end

-- "Beam color". What the beam in the world does with it is in tests/near_beam_test.lua.

local GRAY_NOTE = "Close to the gray of what is too hard."
local OTHERS = "4fd0ff, 5cff5c, c79bff, ff8ad8, "
local AT_FIRST_COLORS = "ffcc00 white, " .. OTHERS .. "181714 +0.91" -- gold is 1 0.8 0 in this test

-- A page with the first switch on. account: what is saved
local function openColors(account)
  account = account or {}
  account.nearBeam = true
  return openGatheringPage({ account = account })
end

do -- "Another color beside a beam" on the page, "Nothing chosen" and "Another character"
  local game = openColors()
  expectEqual("the squares at first", game.readSquares(), AT_FIRST_COLORS)
  expectEqual("the preview at first", game.previewColor(), "ffcc00")
  for index, case in ipairs({ { "Sky blue", "skyBlue", "4fd0ff" }, { "Green", "green", "5cff5c" },
    { "Violet", "violet", "c79bff" }, { "Pink", "pink", "ff8ad8" }, { "Gold", nil, "ffcc00" } }) do
    game.takeSounds()
    game.clickSquare(case[1])
    expectEqual("sound of " .. case[1], game.takeSounds(), "on")
    expectEqual("saved for " .. case[1], game.account().beamColor, case[2])
    expectEqual("the preview in " .. case[1], game.previewColor(), case[3])
    local plain = AT_FIRST_COLORS:gsub(" white", "")
    expectEqual("the squares with " .. case[1], game.readSquares(), (plain:gsub(case[3], case[3] .. " white")))
    expectEqual("nothing of an own color, " .. index, game.account().ownBeamColor, nil)
  end
  game.clickSquare("Violet")
  local saved = game.leave()
  saved.character = nil
  expectEqual("Another character", openGatheringPage(saved).previewColor(), "c79bff")
end

do -- Pointing at a square: its name, a light edge and the strip of the row
  local game = openColors()
  for index, name in ipairs({ "Gold", "Sky blue", "Green", "Violet", "Pink", "Your own color" }) do
    local square = game.squares()[index]
    game.pointAt(square.button)
    local text, place, owner = game.options.readTooltip()
    expectEqual("tooltip of a square", text, name .. " (white)")
    expectEqual("place of the tooltip of a square", place, "ANCHOR_TOP 0 0")
    expectEqual("owner of the tooltip of a square", owner, square.button)
    expectEqual("edge of the square pointed at", square.edge.color, index == 1 and "1 1 1" or "0.79 0.73 0.56")
    expectEqual("strip of the row", game.half(COLOR).parent.strip:IsVisible(), true)
    if index == 6 then game.options.close() else game.pointAt(nil) end
    expectEqual("tooltip of a square afterwards", game.options.readTooltip(), "")
    expectEqual("edge afterwards", square.edge.color, index == 1 and "1 1 1" or "0 0 0")
    expectEqual("strip afterwards", game.half(COLOR).parent.strip.shown, false)
  end
end

-- "The first switch is off", and gray without a profession: gray, and it keeps what was chosen.
for name, open in pairs({
  off = function(account) return openGatheringPage({ account = account }) end,
  gray = function(account)
    account.nearBeam = true
    return openGatheringPage({ account = account }, nil, { 393 })
  end,
}) do
  local game = open({ beamColor = "violet", ownBeamColor = "686ec2" })
  -- Of each color a tenth is left, on 0.21 for each part.
  expectEqual("the row while the switch is " .. name, game.readSquares(),
    "gray: 4f4a36, 3d4a4f, 3f4f3f, 49454f gray, 4f434b, 404149 +0.1")
  for _, color in ipairs({ "Pink", "Your own color" }) do game.clickSquare(color) end
  expectEqual("a click while it is " .. name, game.account().beamColor, "violet")
  expectEqual("the palette while it is " .. name, game.options.palette.isOpen, false)
  game.pointAt(game.squares()[5].button)
  expectEqual("the name of a color while it is " .. name, game.options.readTooltip(), "Pink (white)")
  expectEqual("no edge while it is " .. name, game.squares()[5].edge.color, "0 0 0")
  game.pointAt(nil)
  if name == "off" then
    game.click(NEAR_BEAM)
    expectEqual("both count again", game.readSquares(),
      "ffcc00, 4fd0ff, 5cff5c, c79bff white, ff8ad8, 686ec2 +0.1")
  end
end

-- "A color of the player's own"
do
  local game = openColors({ beamColor = "green" })
  local palette = game.options.palette
  local GREEN = "ffcc00, 4fd0ff, 5cff5c white, c79bff, ff8ad8, "
  local OWN = "ffcc00, " .. OTHERS
  local function expectColors(name, squares, preview)
    expectEqual(name, game.readSquares(), squares)
    expectEqual(name .. ", preview", game.previewColor(), preview)
  end
  expectColors("green", GREEN .. "181714 +0.91", "5cff5c")
  game.takeSounds()
  game.clickSquare("Your own color")
  expectEqual("sound of the last square", game.takeSounds(), "on")
  expectEqual("the palette is open", palette.isOpen, true)
  expectEqual("the palette begins with the present color",
    ("%.3f %.3f %.3f"):format(palette.first.r, palette.first.g, palette.first.b), "0.361 1.000 0.361")
  palette.point(1, 0.5, 0)
  expectColors("while it is pointed out", OWN .. "ff8000 white +0.1", "ff8000")
  palette.point(0, 1, 1)
  expectColors("the next one", OWN .. "00ffff white +0.1", "00ffff")
  palette.press("Cancel")
  expectColors("Cancel", GREEN .. "181714 +0.91", "5cff5c")
  expectEqual("Cancel, saved", game.account().ownBeamColor, nil)

  game.clickSquare("Your own color")
  palette.point(1, 0.5, 0)
  game.clickSquare("Pink")
  expectColors("A click beside the palette", "ffcc00, 4fd0ff, 5cff5c, c79bff, ff8ad8 white, 181714 +0.91", "ff8ad8")
  expectEqual("A click beside the palette, saved", game.account().ownBeamColor, nil)

  -- "Almost black": (0.0784, 0.1176, 0.6275) has a brightness of 0.145, so 0.357 of white comes to it.
  game.clickSquare("Your own color")
  palette.point(20 / 255, 30 / 255, 160 / 255)
  palette.press("Okay")
  expectColors("Almost black", OWN .. "686ec2 white +0.1", "686ec2")
  expectEqual("Almost black, saved", game.account().beamColor .. " " .. game.account().ownBeamColor, "own 686ec2")
  -- It stays in its square after another one was chosen, and the palette begins with it.
  game.clickSquare("Gold")
  expectColors("the own one is kept", "ffcc00 white, " .. OTHERS .. "686ec2 +0.1", "ffcc00")
  game.clickSquare("Your own color")
  expectEqual("the palette begins with the own color",
    ("%.3f %.3f %.3f"):format(palette.first.r, palette.first.g, palette.first.b), "0.408 0.431 0.761")
  expectColors("the own one counts at once", OWN .. "686ec2 white +0.1", "686ec2")

  -- "Close to gray", also while it is only pointed out
  palette.point(0.75, 0.8, 0.9)
  expectColors("Close to gray", OWN .. "bfcce6 white +0.1 (" .. GRAY_NOTE .. ")", "bfcce6")
  palette.press("Okay")
  expectColors("Close to gray, kept", OWN .. "bfcce6 white +0.1 (" .. GRAY_NOTE .. ")", "bfcce6")
  game.clickSquare("Pink")
  expectEqual("Close to gray, but not chosen", game.note(COLOR), "")
  game.clickSquare("Your own color")
  palette.press("Okay")
  game.click(NEAR_BEAM)
  expectEqual("Close to gray while the switch is off", game.note(COLOR), "")
  game.click(NEAR_BEAM)
  local saved = game.leave()
  expectEqual("after a login", openGatheringPage(saved).readSquares(), OWN .. "bfcce6 white +0.1 (" .. GRAY_NOTE .. ")")

  -- In a fight too: nothing in the palette is protected.
  game = openColors()
  game.fire("PLAYER_REGEN_DISABLED")
  game.options.isInFight = true
  game.clickSquare("Your own color")
  game.options.palette.point(1, 0, 0)
  game.options.palette.press("Okay")
  -- Red has a brightness of 0.21, so 0.304 of white comes to it.
  expectEqual("in a fight", game.account().ownBeamColor, "ff4d4d")
  expectEqual("in a fight, blocked", game.blocked, 0)
end

-- "The palette does not open", or tells something else than a color. No error, the color stays, and the others work.
for _, answer in ipairs({ "nothing", "hidden", "odd", "error" }) do
  for _, isLater in ipairs({ false, true }) do
    local at = "a palette that answers " .. answer .. (isLater and " later" or "")
    local game = openColors({ beamColor = "green", ownBeamColor = "686ec2" })
    local palette = game.options.palette
    if not isLater then palette.answer = answer end
    game.clickSquare("Your own color")
    if isLater then
      palette.answer = answer
      palette.point(1, 0, 0)
      expectEqual(at .. ", saved", game.account().ownBeamColor, "686ec2")
      palette.press("Cancel")
    elseif palette.isOpen then
      palette.press("Cancel")
    end
    expectEqual(at, game.readSquares(), "ffcc00, 4fd0ff, 5cff5c white, c79bff, ff8ad8, 686ec2 +0.1")
    game.clickSquare("Pink")
    expectEqual(at .. ", another color", game.previewColor(), "ff8ad8")
  end
end

-- "Arrow to the beam". What it does in the world is in tests/arrow_test.lua.

do
  local game = openGatheringPage()
  expectEqual("the arrow after the update", game.readBox(ARROW), "gray, off")
  expectEqual("the arrow after the update, saved", game.account().beamArrow, nil)
  game.click(ARROW)
  game.clickLabel(ARROW)
  expectEqual("the arrow without the beam cannot be clicked", game.readBox(ARROW), "gray, off")
  game.pointAt(game.box(ARROW))
  expectEqual("the tooltip while it is gray", game.options.readTooltip(), explain(ARROW))
  game.pointAt(nil)
  game.click(NEAR_BEAM)
  expectEqual("the arrow with the beam", game.readBox(ARROW), "off")
  game.takeSounds()
  for _, act in ipairs({ "click", "clickLabel" }) do
    game[act](ARROW)
    expectEqual(act .. " on the arrow", game.readBox(ARROW) .. ", " .. tostring(game.account().beamArrow), "on, true")
    game[act](ARROW)
    expectEqual(act .. " on the arrow again", game.readBox(ARROW) .. ", " .. tostring(game.account().beamArrow),
      "off, nil")
  end
  expectEqual("sounds of the arrow", game.takeSounds(), "on off on off")
  -- "The first switch is off": gray, and it keeps its tick, also after a login and with another character.
  game.click(ARROW)
  game.click(NEAR_BEAM)
  expectEqual("the beam is off", game.readBox(ARROW), "gray, on")
  local saved = game.leave()
  saved.character = nil
  game = openGatheringPage(saved)
  expectEqual("the beam is off, after a login", game.readBox(ARROW), "gray, on")
  game.click(NEAR_BEAM)
  expectEqual("the beam is on again", game.readBox(ARROW), "on")
  expectEqual("without a profession", openGatheringPage(game.leave(), nil, { 393 }).readBox(ARROW), "gray, on")
  -- "Update from the version before": both switches were on
  game = openGatheringPage({ account = { nearBeam = true, radar = false } })
  expectEqual("the update from the version before", game.readBox(ARROW) .. ", " .. game.readSquares(),
    "off, " .. AT_FIRST_COLORS)

  -- After an error in it the note says so, but not while the row is gray.
  game = openColors({ beamArrow = true })
  function game.ns.isArrowBroken() return true end
  game.ns.drawOptions()
  local AFTER_ERROR = "Stopped after an error. Type /reload to try again."
  expectEqual("after an error", game.readBox(ARROW), "on (" .. AFTER_ERROR .. ")")
  game.click(ARROW)
  expectEqual("after an error, off", game.readBox(ARROW), "off (" .. AFTER_ERROR .. ")")
  game.click(NEAR_BEAM)
  expectEqual("after an error, the beam is off", game.readBox(ARROW), "gray, off")
end

-- "Own color" and "Defaults of all pages": gold, and a white plus as at first
for name, act in pairs({
  Defaults = function(game)
    game.pressPage("Defaults", game.options.gatheringPage)
    game.boxes.BAGGREGATE_GATHERING_DEFAULTS.press("Reset")
  end,
  ["All Settings"] = function(game) game.options.resetAll() end,
}) do
  local game = openColors({ beamColor = "own", ownBeamColor = "686ec2", beamArrow = true })
  act(game)
  expectEqual(name .. ", arrow", game.account().beamArrow, nil)
  expectEqual(name .. ", color", game.account().beamColor, nil)
  expectEqual(name .. ", own color", game.account().ownBeamColor, nil)
  expectEqual(name .. ", preview", game.previewColor(), "ffcc00")
  game.click(NEAR_BEAM)
  expectEqual(name .. ", squares", game.readSquares(), AT_FIRST_COLORS)
end

-- The switch "Radar" on the page Gathering. With the map of the game in hand, see hasMap of newGame, only where the
-- switch is turned on: while it is off, the addon must not even ask for it.

local NO_PLACES = "No places yet. They come when you gather."
local NO_SKILL = "Needs Herbalism, Mining or Fishing."
local OTHER_ADDON = "Waiting. Another addon is using the minimap."
local NOT_TRACKING = "Waiting for Find Herbs, Find Minerals or Find Fish."
local HERBALISM, SKINNING, FIND_HERBS = 182, 393, 2383

-- As many places as wanted, far from each other and from the character, as Gathering.lua saves them
local function newPlaces(count)
  local places = {}
  for index = 1, count do places[index] = ("herb,1624,1,%d.0,0.0,Mageroyal"):format(index * 100) end
  return places
end
local function openRadarPage(count, account, skills)
  account = account or {}
  account.places = newPlaces(count or 0)
  local game = openGatheringPage({ account = account, hasMap = true }, nil, skills)
  game.home = game.describeMap()
  return game
end
local function expectMap(name, game, isOpen)
  game.checkMistakes()
  expectEqual(name .. ", whose the map is", game.ns.readMap(), isOpen and "ours" or "home")
  if not isOpen then assert(game.describeMap() == game.home, name .. ": the minimap is not as before") end
end

do -- "First day" and the number, with the switch off and without anything of the map
  for count, note in pairs({ [0] = NO_PLACES, [1] = "1 place remembered.", [2] = "2 places remembered.",
    [41] = "41 places remembered." }) do
    local game = openGatheringPage({ account = { places = newPlaces(count) } })
    expectEqual(count .. " places", game.readBox(RADAR), "off (" .. note .. ")")
  end
end

-- The same note with the addon GatherMate2, whose places are made up here: "Own places and GatherMate2" and "Only
-- GatherMate2". Each text letter for letter, and each has room in its row.
-- counts: how many herbs, veins and schools it knows in the zone
local function runMate(game, ...)
  local zone = {}
  for index, kind in ipairs({ "Herb Gathering", "Mining", "Fishing" }) do
    zone[kind] = {}
    for place = 1, (select(index, ...)) do zone[kind][place] = { place / 5000, index / 10, 9001 } end
  end
  game.zoneMap, game.maps[7001], game.mate.zones[7001] = 7001, { 1, 0, 0, 3000, 4500 }, zone
  game.mate.run()
end
do -- An update was loaded with /reload alone, so the game does not know its new files yet (reported): the page draws,
  -- and everything on it but the arrow works.
  local game = openGatheringPage({ account = { places = newPlaces(41), nearBeam = true, beamArrow = true },
    lacks = { ["Arrow.lua"] = true, ["BeamRules.lua"] = true, ["GatherMate.lua"] = true } })
  runMate(game, 3, 3, 3)
  game.ns.drawOptions()
  expectEqual("without the new files, radar", game.readBox(RADAR), "off (41 places remembered.)")
  expectEqual("without the new files, arrow", game.readBox(ARROW), "off")
  game.click(ARROW)
  expectEqual("without the new files, a click on the arrow", game.readBox(ARROW), "off")
  game.clickSquare("Violet")
  expectEqual("without the new files, color", game.previewColor(), "c79bff")
  game.click(NEAR_BEAM)
  expectEqual("without the new files, the beam is off", game.account().nearBeam, nil)
end

do
  local function openWithMate(count, ...)
    local game = openGatheringPage({ account = { places = newPlaces(count) } })
    runMate(game, ...)
    game.ns.drawOptions()
    return game
  end
  for _, case in ipairs({
    { 41, 60, 30, 6, note = "41 places remembered. GatherMate2 has 96 in this zone." },
    { 41, 0, 0, 0, note = "41 places remembered. GatherMate2 has none in this zone." },
    { 1, 1, 0, 0, note = "1 place remembered. GatherMate2 has 1 in this zone." },
    { 0, 0, 0, 0, note = "No places of your own yet. GatherMate2 has none in this zone." },
    { 0, 0, 0, 7, note = "No places of your own yet. GatherMate2 has 7 in this zone." },
    { 5000, 3000, 900, 99, note = "5000 places remembered. GatherMate2 has 3999 in this zone." },
  }) do
    local game = openWithMate(unpack(case, 1, 4))
    expectEqual(case[1] .. " places with GatherMate2", game.readBox(RADAR), "off (" .. case.note .. ")")
    assert(#case.note * 10 * LETTER_WIDTH <= 359, "no room for the note: " .. case.note)
    expectEqual(case[1] .. " places with GatherMate2, saved", #(game.account().places or {}), case[1])
  end
  for name, change in pairs({
    ["an error"] = function(mate) mate.fails.GetNodesForZone = true end,
    ["half an answer"] = function(mate) mate.fails.GetNodesForZone = 2 end,
    ["another version"] = function(mate) mate.lacks.GetNodesForZone = true end,
  }) do
    for count, own in pairs({ [0] = "No places of your own yet.", [41] = "41 places remembered." }) do
      local game = openGatheringPage({ account = { places = newPlaces(count) } })
      runMate(game, 3, 3, 3)
      change(game.mate)
      game.ns.drawOptions()
      expectEqual("GatherMate2 with " .. name, game.readBox(RADAR), "off (" .. own .. " GatherMate2 can't be read.)")
    end
  end
  -- Not loaded, or switched off in the game's list of addons: not a word about it
  local game = openWithMate(41, 3, 3, 3)
  game.mate.isLoaded = false
  game.ns.drawOptions()
  expectEqual("GatherMate2 is switched off", game.readBox(RADAR), "off (41 places remembered.)")

  -- "GatherMate2 and nothing tracked": the notes before it stay alone. Then with the radar open, where an open page
  -- follows: another zone, and an error
  game = openRadarPage(41, { radar = true })
  runMate(game, 60, 30, 6)
  game.pass(1.1)
  expectEqual("GatherMate2 and nothing tracked", game.readBox(RADAR), "on (" .. NOT_TRACKING .. ")")
  expectEqual("GatherMate2 and nothing tracked, questions", next(game.mate.counts), nil)
  game.track(FIND_HERBS, true)
  game.pass(1.1)
  expectMap("GatherMate2 with the radar open", game, true)
  expectEqual("GatherMate2 with the radar open", game.readBox(RADAR),
    "on (41 places remembered. GatherMate2 has 96 in this zone.)")
  game.zoneMap, game.maps[7002] = 7002, game.maps[7001]
  game.pass(1.1)
  expectEqual("another zone while the page is open", game.readBox(RADAR),
    "on (41 places remembered. GatherMate2 has none in this zone.)")
  game.mate.fails.GetNodesForZone = true
  game.pass(61)
  expectMap("An error while the radar is open", game, true)
  expectEqual("An error while the radar is open", game.readBox(RADAR),
    "on (41 places remembered. GatherMate2 can't be read.)")
  -- With the switch of the radar off and the page closed nobody asks it.
  game = openWithMate(41, 3, 3, 3)
  game.options.showAnother()
  game.mate.counts = {}
  game.pass(130)
  expectEqual("questions with the page closed", next(game.mate.counts), nil)
end

do -- a click on the box and on the label: at once, with the sound of a box, and saved
  for _, act in ipairs({ "click", "clickLabel" }) do
    local game = openRadarPage(41)
    game.track(FIND_HERBS, true)
    game[act](RADAR)
    expectEqual(act .. ", on", game.readBox(RADAR), "on (41 places remembered.)")
    expectEqual(act .. ", on, saved", game.account().radar, true)
    expectEqual(act .. ", on, sound", game.takeSounds(), "on")
    expectMap(act .. ", on", game, true)
    game[act](RADAR)
    expectEqual(act .. ", off", game.readBox(RADAR), "off (41 places remembered.)")
    expectEqual(act .. ", off, saved", game.account().radar, nil)
    expectEqual(act .. ", off, sound", game.takeSounds(), "off")
    expectMap(act .. ", off", game, false)
    expectEqual(act .. ", lines in the chat", #game.chat, 0)
    expectEqual(act .. ", the other switch", game.readBeam(), "off")
  end
end

do -- without a profession that fits: gray with its tick, and a click does nothing. With Fishing alone it can be used.
  for _, isOn in ipairs({ false, true }) do
    local game = openRadarPage(41, { radar = isOn or nil }, { SKINNING })
    local state = isOn and "on" or "off"
    game.fishing = false
    game.fire("SKILL_LINES_CHANGED")
    local gray = ("gray, %s (%s)"):format(state, NO_SKILL)
    expectEqual("no profession", game.readBox(RADAR), gray)
    game.click(RADAR)
    game.clickLabel(RADAR)
    expectEqual("no profession, after two clicks", game.readBox(RADAR), gray)
    expectEqual("no profession, sounds", game.takeSounds(), "")
    expectEqual("no profession, saved", game.account().radar, isOn or nil)

    -- "Learning a profession", with the page open: both switches can be used.
    local note = isOn and NOT_TRACKING or "41 places remembered."
    game.skills = { SKINNING, HERBALISM }
    game.fire("SKILL_LINES_CHANGED")
    expectEqual("Herbalism learned", game.readBox(RADAR), ("%s (%s)"):format(state, note))
    expectEqual("Herbalism learned, the beam", game.readBeam(), "off")
    -- "Only Fishing"
    game.skills, game.fishing = { SKINNING }, 356
    game.fire("SKILL_LINES_CHANGED")
    expectEqual("only Fishing", game.readBox(RADAR), ("%s (%s)"):format(state, note))
    expectEqual("only Fishing, the beam", game.readBeam(), "gray, off (Needs Herbalism or Mining.)")
  end
end

do -- "Places grow": the page is open, the radar is off, and the player gathers at a new spot, and then there again.
  local game = openRadarPage(41)
  for time, count in ipairs({ 42, 42, 43 }) do
    if time == 3 then game.position.x = game.position.x + 50 end
    game.cast(2366, "Mageroyal")
    game.pass(3)
    game.loot({ 785 }, "GameObject-0-6783-1-5-1624-00004D2F6B")
    expectEqual("the page after gathering, time " .. time, game.readBox(RADAR),
      ("off (%d places remembered.)"):format(count))
  end
end

do -- "Another addon and nothing tracked", then each of the two alone, all with the page open and without a click
  local game = openRadarPage(41, { radar = true })
  expectEqual("nothing tracked", game.readBox(RADAR), "on (" .. NOT_TRACKING .. ")")
  local found = game.copyMap()
  local function takeAway()
    game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, -5 } }, width = 300, height = 300, alpha = 1 })
  end
  takeAway()
  game.pass(1.1)
  expectEqual("another addon and nothing tracked", game.readBox(RADAR), "on (" .. OTHER_ADDON .. ")")
  game.track(FIND_HERBS, true)
  expectEqual("another addon", game.readBox(RADAR), "on (" .. OTHER_ADDON .. ")")
  game.placeMap(found)
  game.pass(1.1)
  expectEqual("the other addon is done", game.readBox(RADAR), "on (41 places remembered.)")
  expectMap("the other addon is done", game, true)
  game.track(FIND_HERBS, false)
  expectEqual("tracking off", game.readBox(RADAR), "on (" .. NOT_TRACKING .. ")")
  expectMap("tracking off", game, false)
  -- Turned off, it waits for nothing.
  takeAway()
  game.click(RADAR)
  expectEqual("off with another addon and nothing tracked", game.readBox(RADAR), "off (41 places remembered.)")
end

do -- Another addon does not let go of the minimap: the note says what helps, and only while the switch is on.
  local game = openRadarPage(41)
  game.track(FIND_HERBS, true)
  local function pullAway()
    game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, -5 } }, width = 300, height = 300 })
  end
  game.hooks.SetPoint = pullAway
  game.click(RADAR)
  expectEqual("not let go", game.readBox(RADAR), "on (Another addon keeps the minimap. Type /reload to try again.)")
  game.hooks.SetPoint = nil
  game.pass(3)
  expectEqual("not let go, later", game.readBox(RADAR),
    "on (Another addon keeps the minimap. Type /reload to try again.)")
  game.click(RADAR)
  expectEqual("not let go, switched off", game.readBox(RADAR), "off (41 places remembered.)")
end

do -- The interface for gamepads, with the switch off and on
  local game = openRadarPage(41)
  for _, state in ipairs({ "off", "on" }) do
    game.hasGamepad = true
    game.options.showAnother()
    game.options.show(game.options.gatheringPage)
    expectEqual("the radar with a gamepad", game.readBox(RADAR), state .. " (" .. NO_GAMEPAD .. ")")
    game.hasGamepad = false
    game.click(RADAR)
  end
end

do -- An error of ours while the page is open: the note says it at once, with the switch on and off.
  local game = openRadarPage(41)
  game.click(RADAR)
  local getTrackedKinds = game.ns.getTrackedKinds
  game.ns.getTrackedKinds = function() error("a planned error", 0) end
  game.track(FIND_HERBS, true)
  game.ns.getTrackedKinds = getTrackedKinds
  local STOPPED = " (Stopped after an error. Type /reload to try again.)"
  expectEqual("after an error", game.readBox(RADAR), "on" .. STOPPED)
  game.click(RADAR)
  expectEqual("after an error, switched off", game.readBox(RADAR), "off" .. STOPPED)
  game.click(RADAR)
  expectEqual("after an error, switched on again", game.readBox(RADAR), "on" .. STOPPED)
  expectEqual("after an error, told", game.plannedErrors, 1)
  expectMap("after an error", game, false)
end

do -- The key and the command turn the same switch, and the open page follows.
  local game = openRadarPage(41)
  game.track(FIND_HERBS, true)
  for _, press in ipairs({ function() game.pressKey() end, function() game.type("radar") end }) do
    press()
    expectEqual("the page after the key or the command", game.readBox(RADAR), "on (41 places remembered.)")
    press()
    expectEqual("the page after the second time", game.readBox(RADAR), "off (41 places remembered.)")
  end
  expectEqual("sounds of key and command", game.takeSounds(), "on off on off")
end

-- "Defaults" and "All Settings", outside a fight and in one: beam and radar are off, the minimap is home, and the
-- places are kept.
for name, act in pairs({
  Defaults = function(game)
    game.pressPage("Defaults", game.options.gatheringPage)
    expectEqual("the question with the radar", readQuestions(game), "Defaults of Gathering")
    game.boxes.BAGGREGATE_GATHERING_DEFAULTS.press("Cancel")
    expectEqual("the radar after Cancel", game.account().radar, true)
    game.pressPage("Defaults", game.options.gatheringPage)
    game.boxes.BAGGREGATE_GATHERING_DEFAULTS.press("Reset")
  end,
  ["All Settings"] = function(game) game.options.resetAll() end,
  ["All Settings with the options closed"] = function(game)
    game.options.close()
    game.options.resetAll()
  end,
}) do
  for _, isInFight in ipairs({ false, true }) do
    local at = name .. " with the radar" .. (isInFight and " in a fight" or "")
    local game = openRadarPage(41)
    game.track(FIND_HERBS, true)
    game.click(NEAR_BEAM)
    game.click(RADAR)
    expectMap(at .. ", before", game, true)
    if isInFight then
      game.fire("PLAYER_REGEN_DISABLED")
      game.options.isInFight = true
    end
    act(game)
    expectMap(at, game, false)
    if isInFight then
      game.options.isInFight = false
      game.fire("PLAYER_REGEN_ENABLED")
      game.pass(3)
      game.pass(3)
      expectMap(at .. ", after the fight", game, false)
    end
    game.options.show(game.options.gatheringPage)
    expectEqual(at .. ", the radar", game.readBox(RADAR), "off (41 places remembered.)")
    expectEqual(at .. ", the beam", game.readBeam(), "off")
    expectEqual(at .. ", saved", game.account().radar, nil)
    expectEqual(at .. ", places", #game.account().places, 41)
    expectEqual(at .. ", blocked", game.blocked, 0)
  end
end
for _, page in ipairs({ "page", "rowPage" }) do -- Defaults of the others leave the radar alone.
  local game = openRadarPage(3, { radar = true })
  game.options.show(game.options[page])
  game.pressPage("Defaults", game.options[page])
  game.boxes[page == "page" and "BAGGREGATE_DEFAULTS" or "BAGGREGATE_ROW_DEFAULTS"].press("Reset")
  expectEqual("the radar after Defaults of another page", game.account().radar, true)
end

-- Kept after a login and a reload with all places, also by an earlier version in between, which leaves alone what it
-- does not know. Anything but true counts as off.
for _, arrival in ipairs({ "login", "reload" }) do
  local game = openRadarPage(41)
  game.click(NEAR_BEAM)
  game.click(RADAR)
  local saved = game.leave()
  saved.character, saved.hasMap = nil, true -- another one
  game = openGatheringPage(saved, arrival)
  expectEqual("the radar after a " .. arrival, game.readBox(RADAR), "on (" .. NOT_TRACKING .. ")")
  expectEqual("the beam beside it after a " .. arrival, game.readBeam(), KEY_IS_ON)
  expectEqual("the places after a " .. arrival, #game.account().places, 41)
end
for _, value in ipairs({ false, "true", 1, {} }) do
  expectEqual("the radar with a strange value", openGatheringPage({ account = { radar = value } }).readBox(RADAR),
    "off (" .. NO_PLACES .. ")")
end

-- "An earlier version in between": it plays with a session, and leaves in the file what it does not know.
for _, arrival in ipairs({ "login", "reload" }) do
  local game = openRowPage()
  game.click("Open with the bags")
  game.list("Size").choose("150%")
  game.signBox("Bags").box:Click()
  local ROW_CHOSEN = "off, < 150%, Weapons/Armor/Consumables/Reagents/Recipes/Quest Items/Bags/" .. RARITIES
  expectEqual("choices for the row before the earlier version", game.readRow(), ROW_CHOSEN)
  game.tsm.run()
  game.options.show()
  game.click(TRACKER_TSM)
  game.click("Item signs")
  game.list("Item highlight").choose("Off")
  game.list("Text Size").step(1)
  local CHOSEN = "off, < Off, on, on, < Small >, gray"
  expectEqual("choices before the earlier version", game.read(), CHOSEN)
  local saved = game.leave()
  saved.account.hiddenQualities = { [1] = true }
  saved.account.history = { { startedAt = 5000, character = "Anna", seconds = 60, copper = 7, isIncomplete = false } }
  saved.character.session = newGoldSession()

  game = newGame(saved, arrival)
  game.openBag(true)
  expectEqual("signs in the bags after the earlier version", game.countBagSigns(), 0)
  game.options.show()
  expectEqual("choices after the earlier version", game.read(), (CHOSEN:gsub("on, on", "on (" .. PAUSED .. "), on")))
  expectEqual("the preview after the earlier version", game.signs(), UNSIGNED)
  expectEqual("TSM in the tracker after the earlier version", game.readTSM(TRACKER_TSM),
    grayWith("off", "not installed"))
  game.options.show(game.options.rowPage)
  expectEqual("choices for the row after the earlier version", game.readRow(), ROW_CHOSEN)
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
      "Price row", "Item signs", "Item highlight", TRACKER_TSM, "XP tracker", "Window positions",
    }) do
      game.pointAt(game.half(label))
    end
    game.pointAt(nil)
    game.pressPage("Options")
    for _, label in ipairs({ "Open with the bags", "Size", TSM }) do game.pointAt(game.half(label)) end
    game.pointAt(nil)
    askFor(game, "Defaults of the row")
    game.boxes.BAGGREGATE_ROW_DEFAULTS.press("Cancel")
    game.options.showAnother()
    askFor(game, "Defaults")
    game.boxes.BAGGREGATE_DEFAULTS.press("Cancel")
    game.options.close()
    game.useGear()
    local left = game.leave()
    -- What the login itself changes, such as pausing a session, is the same without the page.
    expectSameTable("saved without the page, " .. at, newGame(saved, arrival).leave(), left)
    -- All that is new
    account.xpHistory = {}
    if character.session then
      character.session.lines, character.session.listed, character.session.isUnlisted = {}, 15000, true
    end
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

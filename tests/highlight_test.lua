-- Run from the repo root: luajit tests/highlight_test.lua
-- Loads Summary.lua and UI.lua with stand-ins for the game's frames, points at rows and looks at what lies over
-- the bag slots. Our own frames accept every call. The game's bag windows, item buttons and tooltip stop the
-- test at a written field and at any call they do not have.

local COMBINED, REAGENT_WINDOW, KEYRING_WINDOW = 0, 6, 7 -- 1 to 5 are the windows of separate bags
local KEYRING, LAST_BAG = -1, 5
local SLOT_SIZE, GLOW_SIZE, RAISE = 37, 64, 5
local GLOW_FILE, DARK_COLOR = "Interface\\Store\\store-item-highlight", "0 0 0 0.6"
local ONLY_GAME_WINDOWS = "Highlighting works only in the game's own bag windows."

local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }

-- A bag is written as one letter per slot. Any other letter is an empty slot.
local ITEMS = {
  p = { quality = 0, count = 5, price = 10 },
  c = { quality = 1, count = 20, price = 13 },
  h = { quality = 1, count = 1, price = 0 }, -- a hearthstone: Common, but without a vendor price
  u = { quality = 2, count = 1, price = 200 },
}

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- Stays empty itself, so that writing over a member is noticed too. writable: [name] = true for names that may
-- be written, and read while they are nil.
local function strict(label, members, writable)
  writable = writable or {}
  return setmetatable({}, {
    __index = function(_, name)
      if members[name] == nil and not writable[name] then
        error(("UI.lua reads %s.%s, which this test does not know"):format(label, tostring(name)), 2)
      end
      return members[name]
    end,
    __newindex = function(_, name, value)
      if not writable[name] then
        error(("UI.lua sets %s.%s"):format(label, tostring(name)), 2)
      end
      members[name] = value
    end,
  })
end

local function newGame(bags)
  local game = { bags = bags }
  local mouseOver -- the row under the mouse, also when a window covers it
  local focus -- the row the game last reported as pointed at
  local vanished -- a row that has disappeared and still has its place under the mouse
  local onItems -- set while UI.lua watches the bags
  local afterLayout -- what UI.lua runs after the game has laid out its bag windows

  -- Our own frames, textures and texts

  local created, Own = {}, {}

  local function newOwn(parent)
    local object = setmetatable({ parent = parent, shown = true, scripts = {}, events = {} }, {
      __index = function(_, name)
        return Own[name] or name:find("^%u") and function() end or nil
      end,
    })
    table.insert(created, object)
    return object
  end

  for _, name in ipairs({ "CreateTexture", "CreateFontString", "CreateMaskTexture", "CreateAnimationGroup",
    "CreateAnimation", "GetStatusBarTexture", "GetTitleText" }) do
    Own[name] = newOwn
  end
  for _, name in ipairs({ "GetUnboundedStringWidth", "GetUnboundedStringWidthForText", "GetStringHeight",
    "GetFrameLevel", "GetEffectiveScale" }) do
    Own[name] = function() return 1 end
  end
  function Own.GetWidth() return SLOT_SIZE end
  function Own:SetSize(width, height) self.size = width .. " " .. height end
  function Own:SetScript(script, handler) self.scripts[script] = handler end
  function Own:RegisterEvent(event) self.events[event] = true end
  function Own:EnableMouse() self.takesMouse = true end
  function Own:EnableMouseMotion() self.takesMouse = true end
  function Own:IsMouseOver() return self == mouseOver or self == vanished end
  function Own:IsMouseMotionFocus() return self == focus end
  function Own:SetText(text) self.text = text end
  function Own:SetTexture(file) self.file = file end
  function Own:SetColorTexture(...) self.color = table.concat({ ... }, " ") end
  function Own:SetVertexColor() self.isTinted = true end
  function Own:SetAllPoints(region) self.covers = region end
  function Own:SetFrameLevel(level) self.level = level end
  function Own:IsShown() return self.shown end
  function Own:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
  function Own:SetShown(shown)
    assert(type(shown) == "boolean", "SetShown needs true or false")
    if self.shown == shown then return end
    self.shown = shown
    local handler = self.scripts[shown and "OnShow" or "OnHide"]
    if handler then handler(self) end
  end
  function Own:Show() self:SetShown(true) end
  function Own:Hide() self:SetShown(false) end

  local function createFrame(_, name, parent, template)
    local frame = newOwn(parent)
    if name then game[name] = frame end
    if template then
      frame.Text, frame.TitleContainer = newOwn(frame), newOwn(frame)
    end
    return frame
  end

  local function rowOf(name)
    for _, object in ipairs(created) do
      if object.text == name and object.parent.scripts.OnEnter then return object.parent end
    end
    error("no row for " .. name)
  end

  -- The game's bag windows and item buttons. What the test knows about them is kept outside of them.

  local windows, buttons, freeButtons, highestLevel = {}, {}, {}, 0

  for index = COMBINED, KEYRING_WINDOW do
    local state = { buttons = {} }
    function state.isVisible() return state.isOpen and not state.isBelowHiddenFrame or false end
    state.window = strict("bag window", {
      IsVisible = state.isVisible,
      GetID = function() return state.id end,
      GetLeft = function() return 1000 end,
      GetTop = function() return 500 end,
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

  -- bagIDs: the bags in this window. options: isBelowHiddenFrame, and collapsed = a bag whose slots have no place.
  function game.open(index, bagIDs, options)
    local owner = windows[index]
    options = options or {}
    owner.isOpen, owner.id, owner.isBelowHiddenFrame = true, bagIDs[1], options.isBelowHiddenFrame
    highestLevel = highestLevel + 100 -- the game raises a window when it opens
    for _, bag in ipairs(bagIDs) do
      for slot = 1, #game.bags[bag] do
        local button = table.remove(freeButtons) or newButton()
        local state = buttons[button]
        state.owner, state.bag, state.slot, state.level = owner, bag, slot, highestLevel
        state.hasPlace = bag ~= options.collapsed
        table.insert(owner.buttons, button)
      end
    end
    afterLayout()
  end

  function game.close(index)
    local owner = windows[index]
    owner.isOpen = false
    for _, button in ipairs(owner.buttons) do
      buttons[button].owner = nil
      table.insert(freeButtons, button)
    end
    owner.buttons = {}
    afterLayout()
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

  -- "*" for the glow and "." for the dark layer.
  local function lookOf(overlay)
    local look
    for _, texture in ipairs(created) do
      if texture.parent == overlay and texture.shown then
        assert(not look, "an overlay shows the glow and the dark layer at once")
        if texture.file then
          expectEqual("file of the glow", texture.file, GLOW_FILE)
          expectEqual("size of the glow", texture.size, GLOW_SIZE .. " " .. GLOW_SIZE)
          expectEqual("the glow is tinted", texture.isTinted, nil)
          look = "*"
        else
          expectEqual("color of the dark layer", texture.color, DARK_COLOR)
          expectEqual("the dark layer covers the slot", texture.covers, overlay)
          look = "."
        end
      end
    end
    return assert(look, "an overlay shows nothing")
  end

  -- Returns how many overlays exist and how many are shown, also those below a hidden panel.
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

  -- The open bags as "bag:slots", with one character per slot: "*" glows, "." is dark, "_" looks as always.
  function game.look()
    local lookByButton = {}
    for _, object in ipairs(created) do
      local button = object.covers
      if buttons[button] and object:IsVisible() then
        assert(button.IsVisible(), "an overlay was left over a slot that is no longer open")
        assert(not lookByButton[button], "two overlays lie over one slot")
        expectEqual("parent of the overlay", object.parent, game.BaggregatePanel)
        expectEqual("level of the overlay", object.level, buttons[button].level + RAISE)
        expectEqual("the overlay takes the mouse", object.takesMouse, nil)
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

  -- Loading

  local function doNothing() end
  local function sameValue(_, value) return value end
  local color = { r = 1, g = 1, b = 1 }
  local slashCommands = {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, table = table, math = math,
    CreateFrame = createFrame,
    UIParent = newOwn(),
    UISpecialFrames = {},
    SlashCmdList = slashCommands,
    ContainerFrameCombinedBags = windows[COMBINED].window,
    NUM_CONTAINER_FRAMES = KEYRING_WINDOW,
    BankFrame = strict("BankFrame", { IsVisible = function() return false end }),
    GameTooltip = gameTooltip, GameTooltip_SetTitle = addLine, GameTooltip_AddNormalLine = addLine,
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 },
      BagIndex = { Keyring = KEYRING },
      StatusBarInterpolation = { ExponentialEaseOut = 1 },
    }),
    ColorManager = { GetColorDataForItemQuality = function() return color end },
    TextSizeManager = { GetScaledValue = sameValue, GetScaledValueWeighted = sameValue },
    EventRegistry = { RegisterCallback = doNothing },
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    AnchorUtil = { CreateAnchor = doNothing },
    DropdownButtonMixin = { Event = {} },
    NORMAL_FONT_COLOR = color, HIGHLIGHT_FONT_COLOR = color, DISABLED_FONT_COLOR = color,
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = function() return "" end,
    FILTER = "Filter", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = "Retrieving item information",
    hooksecurefunc = function(name, func)
      expectEqual("the only hooked function", name, "UpdateContainerFrameAnchors")
      afterLayout = func
    end,
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for index = 1, KEYRING_WINDOW do globals["ContainerFrame" .. index] = windows[index].window end
  local environment = strict("_G", globals, { BaggregateDB = true, SLASH_BAGGREGATE1 = true })
  globals._G = environment

  local ns = {
    startBagWatch = function(callback)
      onItems = callback
      callback(game.list())
    end,
    stopBagWatch = function() onItems = nil end,
  }
  assert(loadfile("Summary.lua"))("Baggregate", ns)
  setfenv(assert(loadfile("UI.lua")), environment)("Baggregate", ns)
  for index = 1, #created do
    local frame = created[index]
    if frame.events.ADDON_LOADED then frame.scripts.OnEvent(frame, "ADDON_LOADED", "Baggregate") end
  end
  game.typeCommand = slashCommands.BAGGREGATE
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
  expectEqual("pointing at the total: only the rows react", game.pointable(), table.concat(QUALITY_NAMES, " ", 0))
  game.change({})
  expect("a redraw while no row is pointed at", game, "0:___")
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
  game.close(2)
  expect("closing the bags with the keyboard", game, "")
  expectEqual("no overlay is left below the hidden panel", game.countOverlays(), "4 0")
  game.pointAt(nil)
  game.open(1, { 0 })
  expect("opening the bags again away from the row", game, "0:__")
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

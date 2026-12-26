-- Run from the repo root: luajit tests/panel_test.lua
-- Loads every file of Baggregate.toc with stand-ins for the game's functions, opens bags with a few items in them,
-- drags the bag panel, and looks at what it shows and where it stands. The stand-ins stop the test at any global name
-- they do not have.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local LOADING = "Retrieving item information"
local LETTER_WIDTH = 10
local SLOTS = 16 -- of the backpack
local WIDTH = 252 -- of the panel with small amounts, from the build sheet
local ROOM = WIDTH + 11 -- what the panel needs left of the bags
local LEFT_OF, ABOVE = "BOTTOMRIGHT at BOTTOMLEFT -11 0 of ", "BOTTOMRIGHT at TOPRIGHT 0 8 of "
local RIGHT_OF, BELOW = "BOTTOMLEFT at BOTTOMRIGHT 11 0 of ", "BOTTOMRIGHT at BOTTOMRIGHT 0 -341 of "
local ABOVE_IN_LEFT_HALF, BELOW_IN_LEFT_HALF = "BOTTOMLEFT at TOPLEFT 0 8 of ", "BOTTOMLEFT at BOTTOMLEFT 0 -341 of "
local WITHOUT_ROOM = ABOVE_IN_LEFT_HALF -- at any side, in both halves of the screen
local HEIGHT, ROW, FULL_HEIGHT = 183, 28, 333 -- of the panel with one row, of each further row, and below the bags

-- Of the game's fonts at the normal Text Size. That of the number is the one that UI.lua gives it.
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 24, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

-- An item without a price is still loading.
local RAG = { id = 1, quality = 0, price = 10 }
local CLOTH = { id = 2, quality = 1, price = 13 }
local SWORD = { id = 3, quality = 2, price = 200 }
local GEM = { id = 4, quality = 3, price = 12345678 }
local HEARTHSTONE = { id = 5, quality = 1, hasNoValue = true }
local SIX_ROWS = {} -- one item of each quality
for quality = 0, 5 do SIX_ROWS[quality + 1] = { { id = 10 + quality, quality = quality, price = 1 }, 1 } end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- Logs in and opens a bag. stacks: a list of { item, count }, all in the backpack.
-- saved: what game.save returned at the last logout. staysClosed: true for a game without an open bag.
-- startSize: the game's Text Size, which it reports before the saved tables are there. 1 if left out.
-- otherTexts: texts of the client that differ.
local function newGame(stacks, saved, staysClosed, startSize, otherTexts)
  local game = { color = { r = 1, g = 1, b = 1 }, textSize = startSize or 1, sounds = {} }
  game.barWidth = 0 -- of the game's action bars at the right edge of the screen
  game.raises = 0 -- how often the addon itself has raised the panel
  local timers, tickers, callbacks, croppedHeights = {}, {}, {}, {}
  local fillMenu -- what UI.lua fills the menu of Filter with
  local hook, runHooks = standIns.newHooks()
  local function afterLayout() runHooks("UpdateContainerFrameAnchors") end

  local created, Own, createFrame = standIns.newFrames(game)
  game.created = created
  function Own:UnregisterAllEvents() self.events = {} end
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  function Own:GetUnboundedStringWidthForText(text)
    local height, normalHeight = getLineHeight(self)
    return #text * LETTER_WIDTH * (height / normalHeight)
  end
  function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetValue(value) self.value, self.isGliding = value, true end
  function Own:SetToTargetValue() self.isGliding = false end
  function Own:SetStatusBarColor(...) self.tint = table.concat({ ... }, " ") end
  Own.SetVertexColor = Own.SetStatusBarColor
  function Own.SetupMenu(_, fill) fillMenu = fill end
  function Own:SetMenuAnchor(anchor) self.menuAnchor = anchor end
  function Own:SetClampedToScreen(isClamped) self.isClamped = isClamped end
  function Own:GetFrameLevel() return self.level or 1 end
  function Own:Restart() self.starts = (self.starts or 0) + 1 end
  function Own:IsMouseMotionFocus() return self == game.focus and self:IsVisible() end
  function Own:IsMouseOver() return self == game.focus end
  local uiParent = createFrame()
  uiParent:SetSize(1365, 768)
  game.edgesOf = standIns.addPlaces(game, Own, uiParent)

  -- What lies in front of what. The game raises a toplevel window with everything in it when it is shown or clicked, by
  -- a number of its own that GetFrameLevel does not tell, so the order of the raises is kept outside of the frames.
  -- The combined window is toplevel, and the separate ones hang together in a frame that is:
  -- Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:227, 313.
  local raisedAs, raiseCount = {}, 0 -- [window] = which raise was its last, counted over all windows
  local raiseOwn, setShown = Own.Raise, Own.SetShown
  local function raise(window)
    raiseCount = raiseCount + 1
    raisedAs[window] = raiseCount
  end
  local function raiseBag(number) raise(number == 0 and "combined bags" or "separate bags") end
  function Own:SetToplevel(isToplevel) self.isToplevel = isToplevel end
  function Own:SetShown(shown)
    if shown and not self.shown and self.isToplevel then raise(self) end
    setShown(self, shown)
  end
  function Own:Raise()
    raiseOwn(self)
    raise(self)
    if self == game.BaggregatePanel then game.raises = game.raises + 1 end
  end

  -- The windows of the game: three bags, the keyring and the bank. edges: [name] = { left, top, right, bottom } since
  -- it was first opened, because a closed window keeps its place.
  local edges, isOpen, names = {}, {}, { [uiParent] = "the screen" }
  local slots = {} -- of the backpack. The other bags have none
  for slot = 1, SLOTS do
    slots[slot] = strict("item button", {
      IsVisible = function() return uiParent:IsShown() end, GetLeft = function() return 1000 end,
      GetFrameLevel = function() return 10 end, GetBagID = function() return 0 end, GetID = function() return slot end,
      ItemContextOverlay = strict("ItemContextOverlay", { IsShown = function() return false end }),
    })
  end
  local function newWindow(name)
    local function get(edge) return function() return edges[name] and edges[name][edge] end end
    local window = standIns.newBagWindow(name, {
      IsVisible = function() return isOpen[name] and uiParent:IsShown() or false end,
      GetID = function() return name == "keyring" and -1 or 0 end,
      GetLeft = get("left"), GetTop = get("top"), GetRight = get("right"), GetBottom = get("bottom"),
      GetEffectiveScale = function() return name:find("^bag") and game.bagScale or 1 end,
      EnumerateValidItems = function()
        return ipairs((name == "combined bags" or name == "bag 1") and slots or {})
      end,
    })
    names[window] = name
    return window
  end

  local function getItemInfo(link)
    if link.price then return "name", link, link.quality, 1, 1, "type", "subtype", 1000, "", 1, link.price end
  end
  local function getContainerItemInfo(_, slot)
    if not stacks[slot] then return end
    local item, count = unpack(stacks[slot])
    return {
      itemID = item.id, hyperlink = item, stackCount = count, quality = item.quality, hasNoValue = item.hasNoValue,
    }
  end

  local function doNothing() end
  local function newTicker(seconds, callback)
    local ticker = {}
    tickers[ticker] = { seconds = seconds, callback = callback }
    function ticker.Cancel() tickers[ticker] = nil end
    return ticker
  end
  local tooltipGlobals, tooltip = standIns.newTooltip(game.color)
  local function createAnchor(point, relativeTo, relativePoint, x, y)
    return { point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y }
  end
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = {}, SlashCmdList = {},
    ContainerFrameCombinedBags = newWindow("combined bags"), BankFrame = newWindow("bank"),
    ContainerFrame1 = newWindow("bag 1"), ContainerFrame2 = newWindow("bag 2"), ContainerFrame3 = newWindow("bag 3"),
    ContainerFrame4 = newWindow("keyring"), NUM_CONTAINER_FRAMES = 4, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    C_Container = {
      GetContainerNumSlots = function(bag) return bag == 0 and SLOTS or 0 end,
      GetContainerItemInfo = getContainerItemInfo,
      GetContainerItemQuestInfo = function() return { isQuestItem = false, isActive = false } end,
    },
    C_Item = {
      GetItemInfo = getItemInfo,
      GetItemInfoInstant = function(link) return link.id, "type", "subtype", "", 1, 15, 0 end,
      GetItemClassInfo = standIns.getItemClassInfo,
    },
    C_Timer = { After = function(_, callback) table.insert(timers, callback) end, NewTicker = newTicker },
    SetCursor = function(name) game.cursor = name end,
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 },
      AddOnRestrictionType = { Combat = 0 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      ItemClass = { Armor = 4, Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    NineSliceUtil = {
      UpdateCornerCropping = function(window, height) croppedHeights[window] = height end,
      ApplyIdenticalCornersLayout = standIns.applyIdenticalCorners,
    },
    ColorManager = { GetColorDataForItemQuality = function() return game.color end },
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.textSize end }),
    GetFontInfo = getFontInfo,
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func
      end,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return game.barWidth end }),
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    AnchorUtil = { CreateAnchor = createAnchor }, DropdownButtonMixin = { Event = {} },
    NORMAL_FONT_COLOR = game.color, DISABLED_FONT_COLOR = game.color,
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = function(copper) return ("%d"):format(copper) end,
    FILTER = "Filter", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = LOADING,
    BONUS_ROLL_REWARD_MONEY = "Gold", XP = "XP",
    hooksecurefunc = hook,

    -- Only for our other windows
    GetTime = function() return 1000 end,
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for name, text in pairs(standIns.texts.English) do globals[name] = text end -- only for the tracker window
  for name, value in pairs(standIns.newHistoryGlobals(createFrame, game)) do globals[name] = value end
  for name, value in pairs(standIns.newOptionsGlobals(game, createFrame, uiParent)) do globals[name] = value end
  for name, value in pairs(standIns.newButtonGlobals(game)) do globals[name] = value end
  for name, value in pairs((standIns.newSignGlobals())) do globals[name] = value end
  for name, value in pairs(standIns.newXPGlobals()) do globals[name] = value end
  for name, value in pairs(tooltipGlobals) do globals[name] = value end
  for name, text in pairs(otherTexts or {}) do globals[name] = text end
  local writable = standIns.newWritable(toc)
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  local environment = strict("_G", globals, writable)
  globals._G = environment

  local ns = {}
  game.ns = ns
  standIns.loadFiles(game, toc, environment, ns)

  local function nextFrame()
    local dueTimers = timers
    timers = {}
    for _, timer in ipairs(dueTimers) do timer() end
  end
  local function tell(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end
  local function fire(event, ...)
    tell(event, ...)
    nextFrame()
  end
  -- Only the one of the bag panel. The other windows have owners of their own.
  local function tellPanel(event) callbacks[event][ns](ns) end

  globals.EventRegistry:TriggerEvent("TextSizeManager.OnTextScaleUpdated", game.textSize)
  globals.BaggregateDB = saved
  fire("ADDON_LOADED", "Baggregate")
  function game.save() return toc.account.BaggregateDB and globals.BaggregateDB or nil end

  -- The player and the game

  -- The game lays out its bags, sometimes more than once in a frame. Returns how much waited for the next frame.
  function game.layOut(times)
    for _ = 1, times or 1 do afterLayout() end
    if game.otherAddon then game.otherAddon() end
    local count = #timers
    nextFrame()
    return count
  end
  -- These do not tell the addon anything. Without edges the window is closed.
  local function putWindow(name, left, top, right, bottom)
    isOpen[name] = left ~= nil
    if left then edges[name] = { left = left, top = top, right = right, bottom = bottom } end
  end
  function game.putBank(...) putWindow("bank", ...) end
  -- left, top: from the lower left corner of the screen, in units of the bag. width, height: 178 and 258 if left out.
  -- number: 0 for the combined bags, -1 for the keyring.
  function game.putBag(number, left, top, width, height)
    local name = ({ [0] = "combined bags", [-1] = "keyring" })[number] or "bag " .. number
    putWindow(name, left, top, left and left + (width or 178), left and top - (height or 258))
  end
  function game.openBag(number, left, top) -- also moves a bag that is open
    game.putBag(number, left, top)
    game.layOut()
  end
  function game.closeBag(number)
    game.putBag(number, nil)
    game.layOut()
  end
  -- The game closes bags and opens bags in one go, and the next frame has not begun afterwards.
  -- closed, opened: lists of { number, left, top }, as for putBag. isByEvents: as for standIns.reopenBags.
  function game.reopen(closed, opened, isByEvents)
    standIns.reopenBags({
      hide = function(bag) game.putBag(bag[1], nil) end,
      show = function(bag) game.putBag(unpack(bag)) end,
      raise = function(bag) raiseBag(bag[1]) end,
      isCombined = function(bag) return bag[1] == 0 end,
      layOut = function() afterLayout() end,
      update = function() tell("BAG_UPDATE", 0) end,
    }, closed, opened, isByEvents)
  end
  game.nextFrame = nextFrame
  function game.meet() fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW") end -- a banker, a vendor or a mailbox
  function game.openBank(...)
    game.putBank(...)
    game.meet()
  end
  function game.closeBank()
    game.putBank(nil)
    game.layOut()
  end

  -- number: as for putBag
  function game.clickBag(number) raiseBag(number) end
  function game.clickCoin(number)
    game.clickBag(number) -- the coin is a part of that window
    local window = globals[number == 0 and "ContainerFrameCombinedBags" or "ContainerFrame1"]
    for _, object in ipairs(created) do
      if object.parent == window and object.frameType == "Button" then
        object.scripts.OnClick(object, "LeftButton", false)
      end
    end
  end
  function game.openAnotherWindow() raise("window") end -- over everything that is open
  -- Panel, bags and that other window, as far as they are open, from the front to the back.
  function game.stack()
    local texts = { window = "window", [game.BaggregatePanel] = game.BaggregatePanel:IsVisible() and "panel" or nil }
    for name, isWindowOpen in pairs(isOpen) do
      if isWindowOpen and name ~= "bank" then
        texts[name == "combined bags" and name or "separate bags"] = "bags"
      end
    end
    local windows, stack = {}, {}
    for window in pairs(raisedAs) do
      if texts[window] then table.insert(windows, window) end
    end
    table.sort(windows, function(front, back) return raisedAs[front] > raisedAs[back] end)
    for index, window in ipairs(windows) do stack[index] = texts[window] end
    return table.concat(stack, " ")
  end

  function game.typeCommand(word) globals.SlashCmdList.BAGGREGATE(word or "") end
  function game.clickEntry(mouseButton) environment[toc.entry.click]("Baggregate", mouseButton) end -- at the minimap
  -- Each open bag window lays out the bags when it disappears with the interface. When the interface comes back, only
  -- the combined one does: Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:808, 811-838, 2860. Whether that comes
  -- before or after the scripts of our panel is not known, so a test can choose with game.laysOutLate.
  for isLate, frame in pairs({ [false] = uiParent, [true] = createFrame("Frame", nil, uiParent) }) do
    local function isTurn() return isLate == (game.laysOutLate or false) end
    frame:SetScript("OnShow", function()
      if frame == uiParent then -- Blizzard_UIParent/UIParent.lua:5-7
        globals.EventRegistry:TriggerEvent("UI.TopLevelParentShown")
      end
      if isTurn() and isOpen["combined bags"] then afterLayout() end
    end)
    frame:SetScript("OnHide", function()
      for name, isWindowOpen in pairs(isOpen) do
        if isTurn() and isWindowOpen and name ~= "bank" then afterLayout() end
      end
    end)
  end
  -- isSameFrame: true if the next frame should not begin yet.
  function game.showInterface(shown, isSameFrame)
    uiParent:SetShown(shown)
    if not isSameFrame then nextFrame() end
  end

  function game.fill(changedStacks) stacks = changedStacks end -- does not tell the addon anything
  function game.change(changedStacks)
    game.fill(changedStacks)
    fire("BAG_UPDATE", 0)
  end
  function game.load(item, price)
    item.price = price
    fire("GET_ITEM_INFO_RECEIVED", item.id, true)
  end
  function game.changeColor(color)
    game.color = color
    tellPanel("ColorManager.OnColorDataUpdated")
  end
  function game.setTextSize(textSize)
    game.textSize = textSize
    tellPanel("TextSizeManager.OnTextScaleUpdated")
  end
  -- What the options page does with the Text Size of our windows. nil for the game's.
  function game.choose(textSize)
    globals.BaggregateDB.textSize = textSize
    ns.applyTextSize()
  end

  -- Ticks or clears a quality in the menu of Filter.
  function game.click(name)
    local menu = {}
    function menu.CreateCheckbox(_, text, isOn, switch, quality)
      if text == name then
        local wasOn = isOn(quality)
        expectEqual("answer to the menu, which should stay open", switch(quality), nil)
        expectEqual(name .. " is ticked after the click", isOn(quality), not wasOn)
      end
      return { AddInitializer = doNothing }
    end
    menu.CreateDivider = doNothing
    function menu.CreateButton() return { AddInitializer = doNothing } end
    fillMenu(nil, menu)
  end

  -- What the panel shows

  local panel = game.BaggregatePanel
  local rows, bars = {}, {} -- both from Poor upward
  -- The bar for dragging, and the outlines of the blue place and of the light on the panel
  local title, blue, light
  for _, object in ipairs(created) do
    if object.template == "PanelDragBarTemplate" and object.parent == panel then title = object end
    if object.kit and object.parent == panel then light = object elseif object.kit then blue = object end
    if object.copper and object.parent == panel.content then table.insert(rows, object) end
    if object.edge and object.parent.parent == panel.content then table.insert(bars, object) end
    if object.template == "WowStyle1FilterDropdownTemplate" then game.filter = object end
  end

  function game.total()
    assert(panel.number:IsVisible(), "the total is hidden")
    return panel.number.text .. assert(({ [1] = "", [0.65] = " dimmed" })[panel.number.alpha], "alpha of the total")
  end

  -- Each visible row from the top down: its name, its amount in copper and its part of the bar.
  function game.rows()
    local shown = {}
    for index, row in ipairs(rows) do
      if row:IsVisible() then table.insert(shown, { row = row, barEnd = bars[index].value }) end
    end
    table.sort(shown, function(upper, lower) return upper.row.points.TOP.y > lower.row.points.TOP.y end)
    local texts, barStart = {}, 0
    for index, part in ipairs(shown) do
      local copper = 0
      for _, coin in ipairs({ "gold", "silver", "copper" }) do
        copper = copper + (tonumber(part.row[coin].text) or 0)
      end
      texts[index] = ("%s %d %.0f%%"):format(part.row.name.text, copper, (part.barEnd - barStart) * 100)
      barStart = part.barEnd
    end
    return table.concat(texts, ", ")
  end

  -- The loading note and the sentence. Buttons have a template.
  function game.words()
    local words = {}
    for _, object in ipairs(created) do
      if object.parent == panel.content and object ~= panel.number and not object.template and object:IsVisible()
        and object.text ~= "" then
        table.insert(words, object.text)
      end
    end
    return table.concat(words, " ")
  end

  -- The heights of the marks beside Filter from Poor upward, or "" while they are hidden.
  function game.marks()
    local heights = {}
    for _, object in ipairs(created) do
      -- rawget: the parent can be a window of the game, which has no such field
      local isMark = object.parent and rawget(object.parent, "width") == 44 and object.height
      if isMark and object:IsVisible() then table.insert(heights, object.height) end
    end
    return table.concat(heights, " ")
  end

  function game.place()
    local point, anchor = next(panel.points)
    assert(not next(panel.points, point), "the panel hangs on more than one point")
    return ("%s at %s %d %d of %s"):format(point, anchor.relativePoint, anchor.x, anchor.y, names[anchor.relativeTo])
  end
  function game.menuPlace()
    local anchor = game.filter.menuAnchor
    expectEqual("what the menu hangs on", anchor.relativeTo, panel)
    return ("%s at %s %d %d"):format(anchor.point, anchor.relativePoint, anchor.x, anchor.y)
  end
  -- Where Filter is on the screen, from its lower left corner.
  function game.filterPlace() return game.filter:GetLeft() .. " " .. game.filter:GetBottom() end
  -- What stands at the lower edge: Filter with its distance from the left end of the content, and each button in sight
  -- with that of both its ends from the right one.
  function game.buttons()
    local content = panel.content
    local places = { ("Filter %g"):format(game.filter:GetLeft() - content:GetLeft()) }
    for name, button in pairs({ gold = ns.goldButton, xp = ns.xpButton }) do
      if button:IsVisible() then
        expectEqual("lower edge of a button", button:GetBottom(), content:GetBottom())
        local right = content:GetRight()
        table.insert(places, ("%s %g to %g"):format(name, right - button:GetLeft(), right - button:GetRight()))
      end
    end
    table.sort(places)
    return table.concat(places, ", ")
  end

  local function textIn(font)
    for _, object in ipairs(created) do
      if object.parent == panel.content and object.font == font then return object end
    end
  end
  -- How high everything is that follows the Text Size: title, number, name and amount of a row, loading note, buttons,
  -- Filter and its text, an entry in the menu of Filter and its text
  function game.heights()
    local entry = uiParent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    local lastEntry = uiParent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    local function withInitializer(text)
      return function()
        return { AddInitializer = function(_, initialize) initialize({ fontString = text }) end }
      end
    end
    fillMenu(nil, {
      CreateCheckbox = withInitializer(entry), CreateDivider = doNothing, CreateButton = withInitializer(lastEntry),
    })
    expectEqual("height of the last entry", lastEntry.height, entry.height)
    expectEqual("text height of the last entry", getLineHeight(lastEntry), getLineHeight(entry))
    local function heightOf(text) return (getLineHeight(text)) end
    return ("title %g, number %g, row %g %g, note %g, buttons %g %g, Filter %g %g, menu %g %g"):format(
      heightOf(panel.title), heightOf(panel.number), heightOf(rows[1].name), heightOf(rows[1].copper),
      heightOf(textIn("BaggregateFontHighlightSmall")), game.ns.goldButton.height, game.ns.xpButton.height,
      game.filter.height, heightOf(game.filter.Text), entry.height, heightOf(entry))
  end
  -- The text of a button while nothing happens to it, while the player points at it and while it is gray, then the text
  -- of Filter while that is disabled. All our buttons get their fonts in the same place.
  function game.heightsByState()
    local button, heights = ns.goldButton, {}
    for _, font in ipairs({ button.Text.font, button.highlightFont, button.disabledFont }) do
      table.insert(heights, (getLineHeight({ font = font })))
    end
    game.filter:Disable()
    table.insert(heights, (getLineHeight(game.filter.Text)))
    game.filter:Enable()
    return table.concat(heights, " ")
  end
  function game.sentenceWidth() return textIn("BaggregateFontHighlight").width end

  function game.colorsOf(quality) return bars[quality + 1].tint .. ", " .. rows[quality + 1].border.tint end
  function game.width() return panel.width end
  function game.height() return panel.height end
  function game.croppedHeight() return croppedHeights[panel] end

  -- Dragging. The player takes the panel by its title or by any other part of it.
  local grip
  function game.pickUp(byTitle)
    grip = byTitle and title or panel
    assert(grip:IsVisible() and grip.dragButton == "LeftButton", "nothing here can be dragged")
    if byTitle then game.focus = title end
    grip.scripts.OnDragStart(grip, "LeftButton")
  end
  function game.tick()
    for _, ticker in pairs(tickers) do ticker.callback() end
  end
  -- left, bottom: where the lower left corner of the panel is now.
  function game.carry(left, bottom)
    assert(panel.isMoving, "the panel does not follow the mouse")
    panel.points = { BOTTOMLEFT = { relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = left, y = bottom } }
    game.tick()
  end
  -- Afterwards the mouse is off the title: beside the bags the panel jumps away from under it.
  function game.letGo()
    grip.scripts.OnDragStop(grip)
    if game.focus == title then game.leaveTitle() end
  end
  function game.drag(left, bottom, byTitle)
    game.pickUp(byTitle)
    game.carry(left, bottom)
    game.letGo()
  end

  -- Left, bottom, width and height of the place that the blue one stands around, "" while it is hidden.
  function game.landing()
    if not blue:IsVisible() then return "" end
    local left, right, top, bottom = game.edgesOf(blue.Center)
    return ("%g %g %g %g"):format(left - 4, bottom + 2, right - left + 4, top - bottom - 5)
  end
  -- What a drag may not leave behind.
  function game.leftovers()
    local leftovers = {}
    if next(tickers) then table.insert(leftovers, "ticker") end
    if blue.parent.shown then table.insert(leftovers, "blue place") end
    if panel.isMoving then table.insert(leftovers, "moving") end
    if panel.strata ~= "MEDIUM" then table.insert(leftovers, panel.strata) end
    if game.cursor then table.insert(leftovers, game.cursor) end
    return table.concat(leftovers, ", ")
  end
  -- How often the light on the panel has started.
  function game.lights()
    for _, object in ipairs(created) do
      if object.parent == light and object.starts then return object.starts end
    end
    return 0
  end
  -- How many lights have started, together with the parts of the bar that glide to their place.
  function game.motions()
    local count = 0
    for _, object in ipairs(created) do count = count + (object.starts or 0) + (object.isGliding and 1 or 0) end
    return count
  end
  function game.art() return blue, light, title, tickers end

  -- The mouse on the title
  function game.pointAtTitle()
    game.focus = title
    title.scripts.OnEnter(title, true)
  end
  function game.leaveTitle()
    game.focus = nil
    title.scripts.OnLeave(title, true)
  end
  function game.rightClick()
    expectEqual("clicks that the title takes", title.clicks, "RightButtonUp")
    title.scripts.OnClick(title, "RightButton", false)
  end
  game.tooltip, game.takeTooltip = tooltip.read, tooltip.take

  if not staysClosed then game.openBag(1, 1000, 300) end
  return game
end

local function expect(name, game, total, rows, words)
  expectEqual(name .. ", total", game.total(), total)
  expectEqual(name .. ", rows", game.rows(), rows)
  expectEqual(name .. ", words", game.words(), words)
  expectEqual(name .. ", height that the corners are cropped for", game.croppedHeight(), game.height())
end

-- Total and rows

do
  local game = newGame({ { SWORD, 1 }, { HEARTHSTONE, 1 }, { RAG, 5 } })
  expect("mixed qualities and an item without a price", game, "250", "Poor 50 20%, Uncommon 200 80%", "")
  game.change({ { CLOTH, 20 }, { HEARTHSTONE, 1 }, { CLOTH, 7 } })
  expect("two stacks of one item", game, "351", "Common 351 100%", "")
end

-- Filter

do
  local stacks = { { RAG, 5 }, { SWORD, 1 } }
  local game = newGame(stacks)
  game.click("Poor")
  expect("Poor off", game, "200", "Uncommon 200 100%", "")
  expectEqual("marks while Poor is off", game.marks(), "2 10 10 10 10 10")
  game = newGame(stacks, game.save())
  expect("Poor off after the next login", game, "200", "Uncommon 200 100%", "")
  game.click("Poor")
  expect("Poor on again", game, "250", "Poor 50 20%, Uncommon 200 80%", "")
  expectEqual("marks while every quality is on", game.marks(), "")
  for quality = 0, 5 do game.click(QUALITY_NAMES[quality]) end
  expect("every quality off", game, "", "", "Every quality in your bags is switched off.")
  game.click("Poor")
  expect("one quality on again", game, "50", "Poor 50 100%", "")
end

-- Loading

do
  local wool = { id = 6, quality = 1 }
  local game = newGame({ { wool, 20 }, { wool, 7 } })
  expect("no price is known", game, " dimmed", "", LOADING)
  game.change({ { wool, 20 }, { RAG, 5 }, { wool, 7 } })
  expect("one price is missing", game, "50 dimmed", "Poor 50 100%", LOADING)
  game.load(wool, 13)
  expect("the price has arrived", game, "401", "Poor 50 12%, Common 351 88%", "")
end

-- Nothing to show

do
  local game = newGame({})
  expect("empty bags", game, "", "", "Your bags are empty.")
  game.change({ { HEARTHSTONE, 1 } })
  expect("nothing with a price", game, "", "", "Nothing in your bags has a vendor price.")
  game.change({ { RAG, 5 } })
  expect("an item with a price", game, "50", "Poor 50 100%", "")
end

-- Width

do
  local game = newGame({ { RAG, 5 }, { GEM, 1 } })
  local wide = game.width()
  assert(wide > WIDTH, "a large amount needs more room")
  game.change({ { RAG, 5 } })
  expectEqual("width after the large amount has gone", game.width(), wide)
  game.closeBag(1)
  game.openBag(1, 1000, 300)
  expectEqual("width after opening again", game.width(), WIDTH)
end

-- Colors

do
  local game = newGame({ { RAG, 5 } })
  expectEqual("colors of bar and border", game.colorsOf(RAG.quality), "1 1 1, 1 1 1")
  game.changeColor({ r = 0.5, g = 0.25, b = 0 })
  expectEqual("changed colors of bar and border", game.colorsOf(RAG.quality), "0.5 0.25 0, 0.5 0.25 0")
end

-- Place

do
  local game = newGame({ { RAG, 5 } })
  game.openBag(2, 1000, 600)
  expectEqual("two bags in one column", game.place(), LEFT_OF .. "bag 1")
  game.openBag(3, 800, 300)
  expectEqual("a bag in a new column", game.place(), LEFT_OF .. "bag 3")
  game.closeBag(3)
  game.openBank(16, 650, 1000 - ROOM, 150)
  expectEqual("just enough room beside the bank", game.place(), LEFT_OF .. "bag 1")
  game.openBank(16, 650, 1000 - ROOM + 1, 150)
  expectEqual("no room beside the bank", game.place(), WITHOUT_ROOM .. "bag 2")
end

do
  local game = newGame({ { RAG, 5 } })
  game.openBag(2, 1000, 300)
  game.openBag(1, ROOM, 300)
  expectEqual("just enough room at the edge of the screen", game.place(), LEFT_OF .. "bag 1")
  game.openBag(1, ROOM - 1, 300)
  expectEqual("no room at the edge of the screen", game.place(), ABOVE .. "bag 1")
  game.bagScale = 0.75
  game.openBag(1, ROOM, 300)
  expectEqual("no room beside bags that the game has shrunk", game.place(), ABOVE .. "bag 1")
end

-- The side, without a choice

-- bags: { left, top } of each open bag. bank: its four edges. bars: width of the game's action bars at the right edge.
-- side: the saved choice.
local function placeOf(case, stacks)
  local game = newGame(stacks or { { RAG, 5 } }, { panelSide = case.side })
  game.barWidth, game.bagScale = case.bars or 0, case.scale
  for number, bag in ipairs(case.bags) do game.putBag(number, bag[1], bag[2]) end
  if case.bank then game.putBank(unpack(case.bank)) end
  game.layOut()
  return game.place(), game
end

for name, case in pairs({
  -- The game's own bags: 85 above the lower edge of the screen and 10 before the bars
  ["the bank is closed"] = { LEFT_OF .. "bag 1", bags = { { 1177, 343 } } },
  ["the bank is open"] = { ABOVE .. "bag 1", bags = { { 1177, 343 } }, bank = { 16, 650, 915, 150 } },
  ["no side has room"] = {
    WITHOUT_ROOM .. "bag 2", bags = { { 1177, 343 }, { 1177, 609 } }, bank = { 16, 650, 915, 150 },
  },
  ["bars of 288"] = { ABOVE .. "bag 1", bags = { { 889, 343 } }, bank = { 16, 650, 740, 150 }, bars = 288 },
  ["bars of 720"] = { WITHOUT_ROOM .. "bag 1", bags = { { 457, 343 } }, bank = { 16, 650, 440, 150 }, bars = 720 },
  ["bars of 288, right is saved"] = {
    ABOVE .. "bag 1", side = "right", bags = { { 889, 343 } }, bank = { 16, 650, 740, 150 }, bars = 288,
  },
  ["bars of 720, right is saved"] = {
    WITHOUT_ROOM .. "bag 1", side = "right", bags = { { 457, 343 } }, bank = { 16, 650, 440, 150 }, bars = 720,
  },

  -- Bags that another addon has moved
  ["room on the left"] = { LEFT_OF .. "bag 1", bags = { { 600, 500 } } },
  ["another bag on the left"] = { LEFT_OF .. "bag 2", bags = { { 600, 500 }, { 411, 500 } } },
  ["the lowest bag is not the first"] = { LEFT_OF .. "bag 2", bags = { { 600, 700 }, { 600, 434 } } },
  ["no room on the left"] = { ABOVE .. "bag 1", bags = { { 600, 500 } }, bank = { 16, 480, 338, 150 } },
  ["left and above are full"] = { RIGHT_OF .. "bag 1", bags = { { 100, 700 } } },
  ["left and above are full, two columns"] = {
    RIGHT_OF .. "bag 3", bags = { { 100, 700 }, { 289, 768 }, { 289, 502 } },
  },
  ["only below has room"] = { BELOW .. "bag 1", bags = { { 1180, 700 } }, bank = { 16, 650, 918, 150 } },
  ["only below has room, and the bank is on the right"] = {
    BELOW_IN_LEFT_HALF .. "bag 1", bags = { { 100, 700 } }, bank = { 480, 650, 1100, 150 },
  },
  ["no room above, because the bank is there"] = {
    RIGHT_OF .. "bag 1", bags = { { 600, 400 } }, bank = { 16, 700, 601, 407 },
  },
  -- The panel may not stick out on the left, so it would cover the second bag.
  ["no room above, because the next column is higher"] = {
    RIGHT_OF .. "bag 3", bags = { { 10, 300 }, { 199, 500 }, { 800, 300 } },
  },
  ["in the left half"] = { ABOVE_IN_LEFT_HALF .. "bag 1", bags = { { 100, 400 } } },
  ["in the left half, but not all bags"] = { ABOVE .. "bag 1", bags = { { 100, 400 }, { 900, 400 } } },
}) do
  expectEqual(name, placeOf(case), case[1])
end

-- Nor may it stick out at the top. With six rows it would cover the bank.
do
  local case = { bags = { { 100, 768 } }, bank = { 300, 480, 700, 100 } }
  expectEqual("one row right of a high bag", placeOf(case), RIGHT_OF .. "bag 1")
  expectEqual("six rows right of a high bag", placeOf(case, SIX_ROWS), ABOVE_IN_LEFT_HALF .. "bag 1")
end

-- Without room at any side the panel leaves the upper right corner of the combined bags free, where the coin begins 378
-- from their left edge. A panel of 375, here because of the loading note, is about the widest that does.
for width, case in pairs({
  [WIDTH] = { { { RAG, 5 } }, 1 }, [375] = { { { { id = 8, quality = 0 }, 1 } }, 1.27 },
}) do
  for _, side in ipairs({ "left", "above", "right", "below" }) do
    local at = (", panel of %d, chosen: %s"):format(width, side)
    local game = newGame(case[1], { panelSide = side }, true, case[2])
    game.tellsHeldEdges = true
    game.putBank(16, 650, 915, 150)
    game.putBag(0, 925, 645, 430, 560)
    game.layOut()
    expectEqual("width" .. at, game.width(), width)
    expectEqual("the coin stays free" .. at, game.place(), WITHOUT_ROOM .. "combined bags")
    assert(game.BaggregatePanel:GetRight() - 925 <= 378, "the panel covers the coin" .. at)
  end
end

-- At the right edge of the screen, 1365 from the left one, it only goes as far to the left as it must.
for bagLeft, panelLeft in pairs({ [1112] = 1112, [1113] = 1113, [1114] = 1113, [1177] = 1113 }) do
  local _, game = placeOf({ bags = { { bagLeft, 768 } }, bank = { 16, 768, bagLeft, 0 } })
  game.tellsHeldEdges = true
  expectEqual("no side has room, bag at " .. bagLeft, game.BaggregatePanel:GetLeft(), panelLeft)
end

-- The side, with a choice

for name, case in pairs({
  ["above"] = { ABOVE .. "bag 1", side = "above", bags = { { 600, 400 } } },
  ["right"] = { RIGHT_OF .. "bag 1", side = "right", bags = { { 600, 400 } } },
  ["below"] = { BELOW .. "bag 1", side = "below", bags = { { 600, 700 } } },
  ["below, in the left half"] = { BELOW_IN_LEFT_HALF .. "bag 1", side = "below", bags = { { 100, 700 } } },
  ["below, just enough room"] = { BELOW .. "bag 1", side = "below", bags = { { 600, 341 + 258 } } },
  ["below, no room"] = { LEFT_OF .. "bag 1", side = "below", bags = { { 600, 341 + 257 } } },
  ["above, just in the left half"] = { ABOVE_IN_LEFT_HALF .. "bag 1", side = "above", bags = { { 504, 400 } } },
  ["above, just in the right half"] = { ABOVE .. "bag 1", side = "above", bags = { { 505, 400 } } },
  ["right, just enough room"] = { RIGHT_OF .. "bag 1", side = "right", bags = { { 1365 - ROOM - 178, 400 } } },
  ["right, no room"] = { LEFT_OF .. "bag 1", side = "right", bags = { { 1365 - ROOM - 177, 400 } } },
  ["right, just enough room before the bars"] = {
    RIGHT_OF .. "bag 1", side = "right", bags = { { 1365 - 288 - ROOM - 178, 400 } }, bars = 288,
  },
  ["right, the bars are in the way"] = {
    LEFT_OF .. "bag 1", side = "right", bags = { { 1365 - 288 - ROOM - 177, 400 } }, bars = 288,
  },
  -- The edges of these bags count 0.75 on the screen.
  ["right, just enough room beside shrunk bags"] = {
    RIGHT_OF .. "bag 1", side = "right", bags = { { 1291, 500 } }, scale = 0.75,
  },
  ["right, no room beside shrunk bags"] = {
    LEFT_OF .. "bag 1", side = "right", bags = { { 1292, 500 } }, scale = 0.75,
  },
  ["below, just enough room under shrunk bags"] = {
    BELOW .. "bag 1", side = "below", bags = { { 1000, 455 + 258 } }, scale = 0.75,
  },
  ["below, no room under shrunk bags"] = {
    LEFT_OF .. "bag 1", side = "below", bags = { { 1000, 454 + 258 } }, scale = 0.75,
  },
  ["an unknown word"] = { LEFT_OF .. "bag 1", side = "middle", bags = { { 600, 700 } } },
  ["a number"] = { LEFT_OF .. "bag 1", side = 3, bags = { { 600, 700 } } },
}) do
  local place, game = placeOf(case)
  expectEqual("chosen: " .. name, place, case[1])
  expectEqual("still saved: " .. name, game.save().panelSide, case.side)
end

do
  local game = newGame({ { RAG, 5 } }, { panelSide = "above" })
  game.openBag(1, 600, 400)
  expectEqual("the chosen side has room", game.place(), ABOVE .. "bag 1")
  game.openBag(1, 600, 700)
  expectEqual("the chosen side is full", game.place(), LEFT_OF .. "bag 1")
  game.openBag(1, 600, 400)
  expectEqual("the chosen side has room again", game.place(), ABOVE .. "bag 1")
end

do
  local game = newGame({ { RAG, 5 } }, { panelSide = "above" })
  game.openBag(2, 811, 300)
  expectEqual("above separate bags", game.place(), ABOVE .. "bag 2")
  game.closeBag(1)
  game.closeBag(2)
  game.openBag(0, 1000, 500)
  expectEqual("above combined bags", game.place(), ABOVE .. "combined bags")
end

-- When the panel looks for a side

do
  local TOP = 768 - HEIGHT - 8 -- of a bag with just enough room above it for one row
  local oneRow, fiveRows = { { RAG, 5 } }, { { RAG, 5 }, { CLOTH, 1 }, { SWORD, 1 }, { GEM, 1 },
    { { id = 7, quality = 4, price = 1 }, 1 } }
  for name, look in pairs({
    ["the game lays out the bags"] = function(game) game.layOut() end,
    ["the bags are opened anew"] = function(game)
      game.closeBag(1)
      game.openBag(1, 1000, TOP)
    end,
    ["the bank opens"] = function(game) game.openBank(16, 650, 400, 150) end,
    ["the text size changes"] = function(game) game.setTextSize(1.1) end,
  }) do
    local game = newGame(oneRow, { panelSide = "above" })
    game.openBag(1, 1000, TOP)
    expectEqual("one row above", game.place(), ABOVE .. "bag 1")
    game.change(fiveRows)
    expectEqual("four new rows above", game.place(), ABOVE .. "bag 1")
    expectEqual("height with five rows", game.height(), HEIGHT + 4 * ROW)
    game.meet()
    expectEqual("the player talks to a vendor", game.place(), ABOVE .. "bag 1")
    look(game)
    expectEqual(name, game.place(), LEFT_OF .. "bag 1")
    game.change(oneRow)
    expectEqual("the new rows are gone, after " .. name, game.place(), LEFT_OF .. "bag 1")
  end
end

do
  local game = newGame({ { RAG, 5 } }, { panelSide = "above" })
  game.openBag(1, 1000, 768 - HEIGHT - 8)
  game.typeCommand()
  game.change(SIX_ROWS)
  game.typeCommand()
  expectEqual("height after opening by command", game.height(), HEIGHT + 5 * ROW)
  expectEqual("opened by command beside open bags, with new rows", game.place(), LEFT_OF .. "bag 1")
end

do
  local game = newGame({ { RAG, 5 } }, nil, true)
  game.openBag(-1, 1000, 300)
  game.showInterface(false)
  game.typeCommand()
  game.showInterface(true)
  expect("the first drawing comes with the interface", game, "50", "Poor 50 100%", "")
  expectEqual("beside the keyring", game.place(), LEFT_OF .. "keyring")
end

do
  local game = newGame({ { RAG, 5 } })
  game.openBank(16, 650, 700, 150)
  game.putBank(16, 650, 740, 150)
  expectEqual("the bank has moved, but nothing has changed since", game.place(), LEFT_OF .. "bag 1")
  game.change({ { RAG, 6 } })
  expectEqual("the bank has moved to the panel on the left", game.place(), ABOVE .. "bag 1")
  game.closeBank()
  expectEqual("the bank closes", game.place(), LEFT_OF .. "bag 1")

  game = newGame({ { RAG, 5 } }, { panelSide = "right" })
  game.openBag(1, 100, 400)
  game.openBank(700, 650, 1200, 150)
  expectEqual("the bank is far enough on the right", game.place(), RIGHT_OF .. "bag 1")
  game.putBank(500, 650, 1000, 150)
  game.change({ { RAG, 6 } })
  expectEqual("the bank has moved to the panel on the right", game.place(), ABOVE_IN_LEFT_HALF .. "bag 1")
end

do
  local game = newGame({ { RAG, 5 } })
  game.openBag(2, ROOM, 300)
  expectEqual("before the wide amount", game.place(), LEFT_OF .. "bag 2")
  game.change({ { GEM, 1 } })
  expectEqual("a wide amount", game.place(), ABOVE .. "bag 2")
  game.change({ { RAG, 5 } })
  expectEqual("the panel stays as wide", game.place(), ABOVE .. "bag 2")
end

do
  local game = newGame({ { RAG, 5 } })
  function game.otherAddon() game.putBag(1, 100, 700) end
  game.openBag(1, 1000, 300)
  expectEqual("another addon moves the bag after us", game.place(), RIGHT_OF .. "bag 1")
  -- One of the panel, and one of the signs on the items
  expectEqual("looks after three layouts in one frame", game.layOut(3), 2)
  expectEqual("looks after one more layout", game.layOut(), 2)
end

-- The buttons stay where they are

for side, bag in pairs({ left = { 600, 400 }, above = { 600, 400 }, right = { 600, 400 }, below = { 600, 700 } }) do
  local at = " with the panel " .. side
  local place, game = placeOf({ side = side, bags = { bag } }, { { RAG, 5 }, { SWORD, 1 } })
  local filterPlace, height = game.filterPlace(), game.height()
  game.click("Poor")
  expect("Poor off" .. at, game, "200", "Uncommon 200 100%", "")
  expectEqual("the place" .. at, game.place(), place)
  expectEqual("Filter" .. at, game.filterPlace(), filterPlace)
  expectEqual("the height" .. at, game.height(), side == "below" and height or height - ROW)
  expectEqual("the menu of Filter" .. at, game.menuPlace(),
    side == "right" and "BOTTOMLEFT at BOTTOMRIGHT 10 4" or "BOTTOMRIGHT at BOTTOMLEFT -10 4")
end

do
  local stacks = { { { id = 8, quality = 0 }, 1 }, unpack(SIX_ROWS) } -- the first is still loading
  for textSize, height in pairs({ FULL_HEIGHT, 425 }) do
    local at = " at a text size of " .. textSize
    local _, full = placeOf({ bags = { { 1000, 700 } } }, stacks)
    full.setTextSize(textSize)
    expectEqual("height of six rows that are loading" .. at, full.height(), height)
    local _, game = placeOf({ side = "below", bags = { { 1000, 750 } } })
    game.setTextSize(textSize)
    expectEqual("one row below, height" .. at, game.height(), height)
    game.change(stacks)
    expectEqual("six rows below that are loading, height" .. at, game.height(), height)
    game.change({})
    expectEqual("no row below, height" .. at, game.height(), height)
  end
end

-- A Text Size of our own takes the place of the game's.
do
  local loadingRows = { { { id = 8, quality = 0 }, 1 }, unpack(SIX_ROWS) } -- the first is still loading
  local function openAt(textSize, ours) return newGame(loadingRows, { textSize = ours }, false, textSize) end
  local function measure(game)
    local sizes = ("%g by %g, %s"):format(game.width(), game.height(), game.heights())
    game.change({}) -- the sentence is measured only while it is there
    sizes = sizes .. ", sentence " .. game.sentenceWidth()
    game.change(loadingRows)
    return sizes
  end

  -- By hand from the build sheet of show-bag-value: title and sentence grow half as fast, a button is at least 22 high
  -- and an entry 20. The widest part is the loading note.
  local AT_100 = 32 + #LOADING * 10 .. " by 333, title 12, number 24, row 12 14, note 10, buttons 22 22, Filter 18 12,"
    .. " menu 20 12, sentence 160"
  local AT_200 = 32 + #LOADING * 20 .. " by 425, title 18, number 48, row 24 28, note 20, buttons 32 32, Filter 28 24,"
    .. " menu 32 24, sentence 240"
  for name, case in pairs({
    ["the game at 100%"] = { 1, nil, AT_100 },
    ["the game at 200%"] = { 2, nil, AT_200 },
    ["the game at 200%, ours medium"] = { 2, "medium", AT_100 },
    ["the game at 100%, ours gigantic"] = { 1, "gigantic", AT_200 },
    ["a word that nobody knows"] = { 2, "tiny", AT_200 },
    ["a number"] = { 2, 1, AT_200 },
  }) do
    local game = openAt(case[1], case[2])
    expectEqual(name, measure(game), case[3])
    expectEqual(name .. ", still saved", game.save().textSize, case[2])
  end

  -- The words and sizes of the game's own setting, from the build sheet of add-options-page
  for word, size in pairs({
    small = 0.8571, medium = 1, large = 1.1429, extraLarge = 1.4286, huge = 1.7143, gigantic = 2,
  }) do
    expectEqual(word, measure(openAt(1.2, word)), measure(openAt(size)))
  end

  local game = openAt(1, "medium")
  game.setTextSize(2)
  expectEqual("the game changes, ours is medium", measure(game), AT_100)
  game.choose(nil)
  expectEqual("the game's Text Size again", measure(game), AT_200)
  game.setTextSize(1)
  expectEqual("the game changes, without ours", measure(game), AT_100)

  for _, isClosed in ipairs({ false, true }) do
    for _, case in ipairs({ { "gigantic", AT_200 }, { "medium", AT_100 }, { "gigantic", AT_200 }, { nil, AT_100 } }) do
      if isClosed then game.closeBag(1) end
      game.choose(case[1])
      if isClosed then game.openBag(1, 1000, 300) end
      local name = tostring(case[1]) .. (isClosed and ", closed in between" or ", open")
      expectEqual(name, measure(game), case[2])
      expectEqual(name .. ", place", game.place(), LEFT_OF .. "bag 1")
    end
  end

  for word, heights in pairs({ medium = "12 12 12 12", gigantic = "24 24 24 24" }) do
    expectEqual("button and Filter in every state, " .. word, openAt(1, word).heightsByState(), heights)
  end
end

do
  local _, game = placeOf({ side = "below", bags = { { 600, 700 } } })
  expectEqual("height below", game.height(), FULL_HEIGHT)
  game.openBag(1, 100, 400)
  expectEqual("no longer below", game.place(), ABOVE_IN_LEFT_HALF .. "bag 1")
  expectEqual("height at another side", game.height(), HEIGHT)
  game.openBag(1, 100, 700)
  expectEqual("height below again", game.height(), FULL_HEIGHT)
end

do
  local game = newGame({ { RAG, 5 } }, { panelSide = "right" })
  expectEqual("the menu of Filter before", game.menuPlace(), "BOTTOMRIGHT at BOTTOMLEFT -10 4")
  game.openBag(1, 600, 400)
  expectEqual("the menu of Filter with the panel right", game.menuPlace(), "BOTTOMLEFT at BOTTOMRIGHT 10 4")
  game.openBag(1, 1000, 400)
  expectEqual("the menu of Filter afterwards", game.menuPlace(), "BOTTOMRIGHT at BOTTOMLEFT -10 4")
end

-- Dragging

-- A bag of 178 by 258 with room left of it, above it and right of it, and one with room below instead of above.
local MIDDLE, HIGH = { 600, 400 }, { 600, 700 }
local AT_LEFT, AT_ABOVE, AT_RIGHT = { 337, 142 }, { 526, 408 }, { 789, 142 } -- where the panel stands beside MIDDLE
local BANK = { 16, 650, 915, 150 } -- takes the room left of the game's own bag, which stands here:
local OWN_BAG = { 1177, 343 }

-- side: the saved choice. bank: its edges.
local function dragGame(bag, side, bank, stacks)
  local _, game = placeOf({ side = side, bags = { bag }, bank = bank }, stacks)
  return game
end
-- The place without bags, nil if none is saved.
local function savedPlace(game)
  local saved = game.save().panelPlace
  return saved and saved.left .. " " .. saved.bottom
end
local function expectSide(name, game, place, side)
  expectEqual(name .. ", place", game.place(), place .. "bag 1")
  expectEqual(name .. ", saved", game.save().panelSide, side)
  expectEqual(name .. ", left over", game.leftovers(), "")
end

for _, byTitle in ipairs({ false, true }) do
  local at = byTitle and ", by the title" or ", by the panel"
  local game = dragGame(MIDDLE)
  expectEqual("the client keeps the place" .. at, game.BaggregatePanel.isNotSaved, true)
  game.pickUp(byTitle)
  expectEqual("the blue place at once" .. at, game.landing(), "337 142 252 183")
  expectEqual("the cursor at once" .. at, game.cursor, "UI_MOVE_CURSOR")
  expectEqual("strata" .. at, game.BaggregatePanel.strata, "HIGH")
  local blue, _, _, tickers = game.art()
  expectEqual("the blue place is raised" .. at, game.raised, blue.parent)
  expectEqual("strata of the blue place" .. at, blue.parent.strata, "MEDIUM")
  local _, ticker = next(tickers)
  expectEqual("seconds between two looks" .. at, ticker.seconds, 0.05)
  game.cursor = nil -- the mouse has slipped off the title
  game.carry(500, 420)
  expectEqual("the cursor while carried" .. at, game.cursor, "UI_MOVE_CURSOR")
  expectEqual("the blue place above" .. at, game.landing(), "526 408 252 183")
  expectEqual("the panel under the mouse" .. at, game.place(), "BOTTOMLEFT at BOTTOMLEFT 500 420 of the screen")
  expectEqual("nothing saved before the drop" .. at, game.save().panelSide, nil)
  game.letGo()
  expectSide("to another side" .. at, game, ABOVE, "above")
  expectEqual("raised after landing" .. at, game.raised, game.BaggregatePanel)

  game.closeBag(1)
  game.openBag(1, unpack(MIDDLE))
  expectSide("opened again" .. at, game, ABOVE, "above")
  local other = newGame({ { SWORD, 1 } }, game.save())
  other.openBag(1, unpack(MIDDLE))
  expectSide("another character" .. at, other, ABOVE, "above")

  game.drag(300, 100, byTitle)
  expectSide("back to the left" .. at, game, LEFT_OF, nil)
end

for name, case in pairs({
  ["let go far away"] = { RIGHT_OF, "right", { 1113, 585 } },
  ["let go in the other corner"] = { LEFT_OF, nil, { 0, 0 } },
  ["dropped where it was"] = { LEFT_OF, nil, AT_LEFT },
  ["dropped where it was, above is chosen"] = { ABOVE, "above", AT_ABOVE, side = "above" },
  ["dropped at the right"] = { RIGHT_OF, "right", AT_RIGHT, side = "above" },
  ["as near to the left as to the right"] = { LEFT_OF, nil, { 563, 0 } },
  ["as near to the left as to the right, which is chosen"] = { RIGHT_OF, "right", { 563, 0 }, side = "right" },
  ["an unknown word is replaced"] = { ABOVE, "above", AT_ABOVE, side = "middle" },
  ["an unknown word stays"] = { LEFT_OF, "middle", AT_LEFT, side = "middle" },
}) do
  local game = dragGame(MIDDLE, case.side)
  game.drag(unpack(case[3]))
  expectSide(name, game, case[1], case[2])
end

-- The bank

do
  local game = dragGame(OWN_BAG, nil, BANK)
  game.drag(1103, 351)
  expectSide("dropped where it has stepped aside to", game, ABOVE, nil)
  game.closeBank()
  expectSide("then the bank closes", game, LEFT_OF, nil)

  game.openBank(unpack(BANK))
  game.pickUp()
  expectEqual("above before the bank closes", game.landing(), "1103 351 252 183")
  game.closeBank()
  game.carry(1103, 351)
  game.letGo()
  expectSide("the bank closes before the drop", game, ABOVE, "above")
end

do
  local game = dragGame(OWN_BAG)
  game.pickUp()
  expectEqual("left before the bank opens", game.landing(), "914 85 252 183")
  game.putBank(unpack(BANK)) -- the ticks alone notice it
  game.tick()
  expectEqual("the bank opens during a drag", game.landing(), "1103 351 252 183")
  game.letGo()
  expectSide("dropped after the bank has opened", game, ABOVE, nil)

  -- The bank opens above the bag, and above is chosen. Then left is full too, because the bank reaches beyond it.
  game = dragGame(MIDDLE, "above")
  game.pickUp()
  game.carry(500, 420)
  expectEqual("before the bank takes the chosen side", game.landing(), "526 408 252 183")
  game.openBank(500, 700, 800, 410)
  game.tick()
  expectEqual("the bank takes the chosen side", game.landing(), "789 142 252 183")
  game.letGo()
  expectSide("dropped where the panel would stand anyway", game, RIGHT_OF, "above")
  game.pickUp()
  game.closeBank()
  game.carry(unpack(AT_ABOVE))
  game.letGo()
  expectSide("the bank leaves the chosen side during a drag", game, ABOVE, "above")

  -- The bank opens left of the bag. Right comes next, but the player drops the panel below.
  game = dragGame(HIGH)
  game.pickUp()
  game.openBank(16, 650, 500, 150)
  game.carry(526, 101)
  game.letGo()
  expectSide("another side than the one the panel would step aside to", game, BELOW, "below")
end

for _, side in ipairs({ "left", "above", "right", "below" }) do
  local saved = side ~= "left" and side or nil
  local game = newGame({ { RAG, 5 } }, { panelSide = saved })
  game.putBag(1, 1177, 768)
  game.putBank(16, 768, 1177, 0)
  game.layOut()
  game.pickUp()
  for left = 0, 1113, 371 do
    game.carry(left, 100)
    expectEqual("no side has room, blue place", game.landing(), "1113 585 252 183")
  end
  game.letGo()
  expectSide("no side has room, chosen: " .. side, game, WITHOUT_ROOM, saved)
end

-- Beside the game's own bags, wherever the panel is carried
for bars, case in pairs({ [0] = { 1177, 915 }, [288] = { 889, 740 }, [720] = { 457, 440 } }) do
  for _, isBankOpen in ipairs({ false, true }) do
    local bagLeft, bankRight = unpack(case)
    local at = (", bars of %d, bank %s"):format(bars, isBankOpen and "open" or "closed")
    local _, game = placeOf({
      bags = { { bagLeft, 343 } }, bars = bars, bank = isBankOpen and { 16, 650, bankRight, 150 } or nil,
    })
    local isSeen = {}
    game.pickUp()
    for left = 0, 1365 - WIDTH, 53 do
      for bottom = 0, 768 - HEIGHT, 45 do
        game.carry(left, bottom)
        isSeen[game.landing()] = true
      end
    end
    -- Straight right of the bag and below it
    for _, corner in ipairs({ { bagLeft + 178 + 11, 85 }, { bagLeft + 178 - WIDTH, 85 - 341 } }) do
      game.carry(unpack(corner))
      isSeen[game.landing()] = true
    end
    local hasNoRoom = bars == 720 and isBankOpen -- at any side
    local above = ("%d 351 252 183"):format(hasNoRoom and bagLeft or bagLeft + 178 - WIDTH)
    expectEqual("above" .. at, isSeen[above], true)
    expectEqual("left" .. at, isSeen[("%d 85 252 183"):format(bagLeft - ROOM)], not isBankOpen or nil)
    local count = 0
    for _ in pairs(isSeen) do count = count + 1 end
    expectEqual("number of blue places" .. at, count, isBankOpen and 1 or 2)
  end
end

-- What goes on during a drag

do
  local game = dragGame(MIDDLE)
  game.pickUp()
  game.carry(500, 300)
  local place = game.place()
  game.change({ { RAG, 5 }, { SWORD, 1 } })
  expect("loot during a drag", game, "250", "Poor 50 20%, Uncommon 200 80%", "")
  expectEqual("loot during a drag, place", game.place(), place)
  expectEqual("loot during a drag, height", game.height(), HEIGHT + ROW)
  game.layOut()
  game.setTextSize(1.1)
  game.setTextSize(1)
  game.meet()
  expectEqual("everything else that places the panel", game.place(), place)
  game.tick()
  expectEqual("the blue place has the new height", game.landing(), "526 408 252 211")
end

do
  local TOP = 768 - HEIGHT - 8 -- of a bag with just enough room above it for one row
  local game = dragGame({ 600, TOP })
  game.pickUp()
  game.carry(526, TOP + 8)
  expectEqual("room above for one row", game.landing(), "526 585 252 183")
  game.change({ { RAG, 5 }, { SWORD, 1 } })
  game.tick()
  expectEqual("no room above for two rows", game.landing(), ("337 %d 252 211"):format(TOP - 258))
end

do
  local game = dragGame(HIGH, "below", nil, { { RAG, 5 }, { SWORD, 1 } })
  game.pickUp()
  expectEqual("picked up below", game.landing(), "526 101 252 333")
  game.carry(337, 442)
  expectEqual("height in the hand", game.height(), FULL_HEIGHT)
  expectEqual("from below to the left", game.landing(), "337 442 252 211")
  game.click("Poor")
  game.tick()
  expectEqual("height in the hand after a row has gone", game.height(), FULL_HEIGHT)
  expectEqual("the blue place after a row has gone", game.landing(), "337 442 252 183")
  game.carry(526, 101)
  expectEqual("back below", game.landing(), "526 101 252 333")
  game.putBank(16, 400, 1300, 16)
  game.tick()
  expectEqual("the bank takes the room below, height", game.height(), HEIGHT)
  expectEqual("the bank takes the room below, blue place", game.landing(), "789 442 252 183")
  game.putBank(nil)
  game.carry(337, 442)
  expectEqual("the bank has gone, height", game.height(), FULL_HEIGHT)
  game.letGo()
  expectSide("landed on the left", game, LEFT_OF, nil)
  expectEqual("height after landing on the left", game.height(), HEIGHT)
end

-- The panel disappears in the middle of a drag, over another side than its own.
for name, disappear in pairs({
  ["the bags close"] = function(game) game.closeBag(1) end,
  ["Escape"] = function(game) game.BaggregatePanel:Hide() end,
  ["the command"] = function(game) game.typeCommand() end,
  ["the interface is hidden"] = function(game) game.showInterface(false) end,
}) do
  for _, side in ipairs({ "left", "above" }) do
    local saved = side ~= "left" and side or nil
    local at = name .. " during a drag, chosen: " .. side
    local game = dragGame(MIDDLE, saved)
    game.save().panelPlace = { left = 300, bottom = 200 }
    game.pickUp(true)
    game.carry(unpack(AT_RIGHT))
    expectEqual(at .. ", before", game.landing(), "789 142 252 183")
    disappear(game)
    expectEqual(at .. ", shown", game.BaggregatePanel:IsVisible(), false)
    expectEqual(at .. ", left over", game.leftovers(), "")
    game.letGo()
    expectEqual(at .. ", left over after a late end", game.leftovers(), "")
    expectEqual(at .. ", saved", game.save().panelSide, saved)
    expectEqual(at .. ", saved place", savedPlace(game), "300 200")
    expectEqual(at .. ", light", game.lights(), 0)
    game.showInterface(true)
    if not game.BaggregatePanel:IsShown() then game.typeCommand() end
    game.openBag(1, unpack(MIDDLE))
    game.letGo()
    expectSide(at .. ", opened again", game, side == "left" and LEFT_OF or ABOVE, saved)
  end
end

-- The client has no place to tell for the carried panel.
for _, side in ipairs({ "left", "above" }) do
  local saved = side ~= "left" and side or nil
  local game = dragGame(MIDDLE, saved)
  game.pickUp()
  game.carry(unpack(AT_RIGHT))
  for _, edge in ipairs({ "GetLeft", "GetRight", "GetTop", "GetBottom" }) do
    game.BaggregatePanel[edge] = function() end
  end
  game.tick()
  expectEqual("no place to tell, blue place, chosen: " .. side, game.landing(),
    saved and "526 408 252 183" or "337 142 252 183")
  game.letGo()
  expectSide("no place to tell, chosen: " .. side, game, saved and ABOVE or LEFT_OF, saved)
end

-- Without a bag window

local IN_THE_MIDDLE = "BOTTOM at TOP 0 -440 of the screen" -- as in v0.0.4-alpha
local function cornerAt(left, bottom)
  return ("BOTTOMLEFT at BOTTOMLEFT %d %d of the screen"):format(left, bottom)
end
local function savedAt(left, bottom, side)
  return { panelSide = side, panelPlace = { left = left, bottom = bottom } }
end

-- Opens the panel by command. That is also how it is with an addon that replaces the game's bags: none of the game's
-- windows is ever visible. saved: as for newGame.
local function commandGame(saved, stacks)
  local game = newGame(stacks or { { RAG, 5 } }, saved, true)
  game.typeCommand()
  return game
end
-- place: where the panel stands. side, savedCorner: what is saved for beside the bags and for without them.
local function expectPlace(name, game, place, side, savedCorner)
  expectEqual(name .. ", place", game.place(), place)
  expectEqual(name .. ", saved side", game.save().panelSide, side)
  expectEqual(name .. ", saved place", savedPlace(game), savedCorner)
  expectEqual(name .. ", left over", game.leftovers(), "")
end

for _, byTitle in ipairs({ false, true }) do
  local how = byTitle and ", by the title" or ", by the panel"
  local game = commandGame()
  expect("opened by command" .. how, game, "50", "Poor 50 100%", "")
  expectPlace("never dragged" .. how, game, IN_THE_MIDDLE, nil, nil)
  game.pickUp(byTitle)
  expectEqual("no blue place at once" .. how, game.landing(), "")
  expectEqual("the cursor without bags" .. how, game.cursor, "UI_MOVE_CURSOR")
  game.carry(0, 0)
  expectEqual("no blue place while carried" .. how, game.landing(), "")
  expectEqual("no saved place before the drop" .. how, savedPlace(game), nil)
  game.letGo()
  expectPlace("dragged into the corner" .. how, game, cornerAt(0, 0), nil, "0 0")
  expectEqual("light and sound without a blue place" .. how, game.lights() + #game.sounds, 0)

  game.change({ { RAG, 5 }, { SWORD, 1 } })
  expectPlace("a new row in the corner" .. how, game, cornerAt(0, 0), nil, "0 0")
  game.typeCommand()
  expectEqual("closed by command" .. how, game.BaggregatePanel:IsVisible(), false)
  game.typeCommand()
  expectPlace("opened again in the corner" .. how, game, cornerAt(0, 0), nil, "0 0")
  game.BaggregatePanel:Hide()
  expectEqual("closed by Escape" .. how, game.leftovers(), "")
  local other = commandGame(game.save(), { { SWORD, 1 } })
  expect("another character" .. how, other, "200", "Uncommon 200 100%", "")
  expectPlace("another character in the corner" .. how, other, cornerAt(0, 0), nil, "0 0")

  -- The bag addon is removed.
  other = newGame({ { RAG, 5 } }, game.save())
  expectPlace("beside the game's bags" .. how, other, LEFT_OF .. "bag 1", nil, "0 0")
  other.closeBag(1)
  other.typeCommand()
  expectPlace("opened with closed bags" .. how, other, cornerAt(0, 0), nil, "0 0")
end

-- However the drag ends, the panel opens again where it was carried to.
for name, disappear in pairs({
  ["Escape"] = function(game) game.BaggregatePanel:Hide() end,
  ["the command"] = function(game) game.typeCommand() end,
  ["the interface is hidden"] = function(game) game.showInterface(false) end,
}) do
  name = name .. " during a drag without bags"
  local game = commandGame(savedAt(300, 200, "above"))
  expectPlace(name .. ", before", game, cornerAt(300, 200), "above", "300 200")
  game.pickUp(true)
  game.carry(700, 20)
  disappear(game)
  expectEqual(name .. ", shown", game.BaggregatePanel:IsVisible(), false)
  expectEqual(name .. ", left over", game.leftovers(), "")
  expectEqual(name .. ", saved place", savedPlace(game), "700 20")
  game.letGo()
  expectEqual(name .. ", left over after a late end", game.leftovers(), "")
  game.showInterface(true)
  if not game.BaggregatePanel:IsShown() then game.typeCommand() end
  game.letGo()
  expectPlace(name .. ", opened again", game, cornerAt(700, 20), "above", "700 20")
  expectEqual(name .. ", light", game.lights(), 0)
end

-- The bags open during a drag without bags.
do
  local game = commandGame(savedAt(300, 200))
  game.pickUp()
  game.carry(500, 420)
  game.openBag(1, unpack(MIDDLE))
  game.tick()
  expectEqual("the bags open, blue place", game.landing(), "526 408 252 183")
  game.letGo()
  expectPlace("the bags open, dropped", game, ABOVE .. "bag 1", "above", "300 200")
  expectEqual("the bags open, light", game.lights(), 1)
  game.closeBag(1)
  game.typeCommand()
  expectPlace("the bags are closed again", game, cornerAt(300, 200), "above", "300 200")

  game = commandGame(savedAt(300, 200))
  game.pickUp()
  game.carry(500, 420)
  game.putBag(1, unpack(MIDDLE)) -- the drop alone notices it
  game.letGo()
  expectPlace("dropped at once after the bags have opened", game, ABOVE .. "bag 1", "above", "300 200")

  game = commandGame(savedAt(300, 200))
  game.pickUp()
  game.carry(500, 420)
  game.openBag(1, unpack(MIDDLE))
  game.closeBag(1)
  expectEqual("the bags open and close, shown", game.BaggregatePanel:IsVisible(), false)
  expectEqual("the bags open and close, left over", game.leftovers(), "")
  game.letGo()
  game.typeCommand()
  expectPlace("the bags open and close, opened again", game, cornerAt(300, 200), nil, "300 200")
end

-- The keyring does not close the panel with it, so the drag goes on without a bag window.
do
  local game = commandGame()
  game.openBag(-1, unpack(MIDDLE))
  game.pickUp()
  game.carry(unpack(AT_ABOVE))
  expectEqual("a drag beside the keyring", game.landing(), "526 408 252 183")
  game.closeBag(-1)
  game.tick()
  expectEqual("the keyring closes during a drag", game.landing(), "")
  game.letGo()
  expectPlace("the keyring has closed", game, cornerAt(526, 408), nil, "526 408")
  expectEqual("the keyring has closed, light", game.lights(), 0)

  -- Escape closes the keyring first and then the panel, with no tick in between.
  game.openBag(-1, unpack(MIDDLE))
  game.pickUp()
  game.carry(unpack(AT_RIGHT))
  game.closeBag(-1)
  game.BaggregatePanel:Hide()
  expectEqual("Escape during a drag beside the keyring, left over", game.leftovers(), "")
  game.typeCommand()
  expectPlace("Escape during a drag beside the keyring", game, cornerAt(526, 408), nil, "526 408")
end

-- Side and place do not touch each other.
do
  local game = newGame({ { RAG, 5 } }, savedAt(300, 200, "above"))
  game.openBag(1, unpack(MIDDLE))
  expectPlace("both are saved, beside the bags", game, ABOVE .. "bag 1", "above", "300 200")
  game.drag(unpack(AT_RIGHT))
  expectPlace("dragged beside the bags", game, RIGHT_OF .. "bag 1", "right", "300 200")
  game.rightClick()
  expectPlace("reset beside the bags", game, LEFT_OF .. "bag 1", nil, "300 200")
  game.rightClick()
  expectPlace("nothing to reset beside the bags", game, LEFT_OF .. "bag 1", nil, "300 200")
  expectEqual("nothing to reset beside the bags, light", game.lights(), 2) -- of the drop and of the reset

  game.typeCommand()
  expectEqual("hidden beside open bags", game.BaggregatePanel:IsVisible(), false)
  game.closeBag(1)
  game.openBag(1, unpack(MIDDLE))
  expectPlace("the bags are opened again", game, LEFT_OF .. "bag 1", nil, "300 200")
  game.closeBag(1)
  game.typeCommand()
  expectPlace("without the bags", game, cornerAt(300, 200), nil, "300 200")

  game = commandGame(savedAt(300, 200, "below"))
  expectEqual("height without bags, below is chosen", game.height(), HEIGHT)
  game.drag(40, 50)
  expectPlace("dragged without bags", game, cornerAt(40, 50), "below", "40 50")
  game.pointAtTitle()
  game.rightClick()
  expectEqual("tooltip after a reset without bags", game.tooltip(), "")
  game.leaveTitle()
  expectPlace("reset without bags", game, IN_THE_MIDDLE, "below", nil)
  expectEqual("light after a reset without bags", game.lights(), 1)
  expectEqual("sound of a reset without bags", table.concat(game.sounds, " "), "off")
  game.rightClick()
  expectPlace("nothing to reset without bags", game, IN_THE_MIDDLE, "below", nil)
  expectEqual("nothing to reset without bags, light and sound", game.lights() + #game.sounds, 2)
  game.openBag(1, unpack(HIGH))
  expectPlace("beside the bags after a reset without them", game, BELOW .. "bag 1", "below", nil)

  game = commandGame(savedAt(300, 200))
  game.pickUp(true)
  game.carry(500, 420)
  game.rightClick()
  expectEqual("a right click during a drag without bags", savedPlace(game), "300 200")
  game.letGo()
  expectPlace("dropped after a right click without bags", game, cornerAt(500, 420), nil, "500 420")
end

-- A place from a larger screen: the client holds the panel on this one, and the place stays saved.
do
  local game = commandGame(savedAt(2300, 1200))
  expectPlace("smaller screen", game, cornerAt(2300, 1200), nil, "2300 1200")
  expectEqual("the client holds the panel on the screen", game.BaggregatePanel.isClamped, true)
  game.setTextSize(2)
  expectPlace("smaller screen and larger text", game, cornerAt(2300, 1200), nil, "2300 1200")
end

for name, saved in pairs({
  ["a number"] = 3, ["a word"] = "300 200", ["nothing in it"] = {},
  ["no left"] = { bottom = 200 }, ["no bottom"] = { left = 300 },
  ["left is a text"] = { left = "300", bottom = 200 }, ["bottom is a text"] = { left = 300, bottom = "200" },
}) do
  name = "damaged place, " .. name
  local game = commandGame({ panelPlace = saved })
  expectEqual(name, game.place(), IN_THE_MIDDLE)
  game.pointAtTitle()
  expectEqual(name .. ", tooltip", game.tooltip(), "ANCHOR_TOP Drag to move")
  game.rightClick()
  expectEqual(name .. ", light and sound", game.lights() + #game.sounds, 0)
  expectEqual(name .. ", still saved", game.save().panelPlace, saved)
  game.drag(500, 420)
  expectPlace(name .. ", dragged", game, cornerAt(500, 420), nil, "500 420")
end

-- The client has no place to tell for the carried panel.
do
  local game = commandGame(savedAt(300, 200))
  game.pickUp()
  for _, edge in ipairs({ "GetLeft", "GetRight", "GetTop", "GetBottom" }) do
    game.BaggregatePanel[edge] = function() end
  end
  game.letGo()
  expectPlace("no place to tell without bags", game, cornerAt(300, 200), nil, "300 200")
end

do
  local game = dragGame(MIDDLE)
  local _, _, title = game.art()
  local handles = {}
  for _, object in ipairs(game.created) do
    local top = object
    while rawget(top, "parent") and top ~= game.BaggregatePanel do top = top.parent end -- up to a window of the game
    if object.dragButton and top == game.BaggregatePanel then table.insert(handles, object) end
  end
  expectEqual("number of parts that can be dragged", #handles, 2)
  expectEqual("the first part", handles[1], game.BaggregatePanel)
  expectEqual("the second part", handles[2], title)
  expectEqual("height of the title", title.height, 24)
  expectEqual("width of the title", title:GetRight() - title:GetLeft(), WIDTH)
end

-- The blue place and the light

for name, case in pairs({
  -- Edges of the blue place from the left and from below: left, right, bottom, top
  ["left"] = { "341 589 140 328", MIDDLE, AT_LEFT },
  ["above"] = { "530 778 406 594", MIDDLE, AT_ABOVE },
  ["right"] = { "793 1041 140 328", MIDDLE, AT_RIGHT },
  ["below"] = { "530 778 99 437", HIGH, { 526, 101 } },
  ["left, held at the top of the screen"] = { "341 589 583 771", { 600, 868 }, { 337, 585 } },
  ["above, held on the screen"] = { "1117 1365 583 771", { 1177, 768 }, { 0, 0 }, { 16, 768, 1177, 0 } },
}) do
  local game = dragGame(case[2], nil, case[4])
  local blue, light = game.art()
  expectEqual("no blue place without a drag, " .. name, game.landing(), "")
  game.pickUp()
  game.carry(unpack(case[3]))
  local left, right, top, bottom = game.edgesOf(blue.Center)
  expectEqual("the blue place " .. name, ("%g %g %g %g"):format(left, right, bottom, top), case[1])
  for _, object in ipairs(game.created) do
    if object.parent == blue.parent and object ~= blue then
      local groundLeft, groundRight, groundTop, groundBottom = game.edgesOf(object)
      expectEqual("color of the ground", object.color, "0 0 0 0.4")
      expectEqual("the ground around it", ("%g %g %g %g"):format(left - groundLeft, groundRight - right,
        groundTop - top, bottom - groundBottom), "3 3 3 3")
    end
  end
  expectEqual("no light before landing, " .. name, game.lights(), 0)
  game.letGo()
  expectEqual("no blue place after landing, " .. name, game.landing(), "")
  expectEqual("light after landing, " .. name, game.lights(), 1)
  expectEqual("sounds of a drag, " .. name, #game.sounds, 0)
  if not name:find("held") then -- there only the client holds the panel, which the test does not do
    left, right, top, bottom = game.edgesOf(light.Center)
    expectEqual("the light " .. name, ("%g %g %g %g"):format(left, right, bottom, top), case[1])
  end
end

do
  local game = dragGame(MIDDLE)
  local blue, light, title = game.art()
  game.pickUp()
  for name, outline in pairs({ ["blue place"] = blue, light = light }) do
    expectEqual("art of the " .. name, outline.kit, "editmode-actionbar-highlight")
    -- The corners, 16 wide, lie half outside the filling, so that the line stands around it.
    local left, right, top, bottom = game.edgesOf(outline)
    local fillLeft, fillRight, fillTop, fillBottom = game.edgesOf(outline.Center)
    expectEqual("the art around the filling of the " .. name, ("%g %g %g %g"):format(fillLeft - left,
      right - fillRight, top - fillTop, fillBottom - bottom), "8 8 8 8")
  end
  assert(light.level > title.level, "the light lies below the title")
  expectEqual("the light at first", light.alpha, 0)
  for _, object in ipairs(game.created) do
    assert(object.template ~= "NineSliceCodeTemplate", "this template takes over the metal frame of the panel")
  end
end

-- The title

local DRAG = "ANCHOR_TOP Drag to another side of your bags"
local RESET = "\n<Right-click to reset> (green)"
local function noRoom(where) return ("\nDoes not fit %s at the moment. (gold)"):format(where) end
for name, case in pairs({
  ["never dragged, room on the left"] = { DRAG, MIDDLE },
  ["stepped aside"] = { DRAG .. noRoom("on the left"), OWN_BAG, nil, BANK },
  ["above is chosen"] = { DRAG .. RESET, MIDDLE, "above" },
  ["right is chosen"] = { DRAG .. RESET, MIDDLE, "right" },
  ["below is chosen"] = { DRAG .. RESET, HIGH, "below" },
  ["above is chosen and full"] = { DRAG .. noRoom("above") .. RESET, HIGH, "above" },
  ["right is chosen and full"] = { DRAG .. noRoom("on the right") .. RESET, OWN_BAG, "right" },
  ["below is chosen and full"] = { DRAG .. noRoom("below") .. RESET, MIDDLE, "below" },
  ["above is chosen, and no side has room"] = {
    DRAG .. noRoom("above") .. RESET, { 1177, 768 }, "above", { 16, 768, 1177, 0 },
  },
  ["an unknown word"] = { DRAG, MIDDLE, "middle" },
}) do
  local game = dragGame(case[2], case[3], case[4])
  expectEqual(name .. ", cursor before", game.cursor, nil)
  game.pointAtTitle()
  expectEqual(name .. ", cursor", game.cursor, "UI_MOVE_CURSOR")
  expectEqual(name .. ", tooltip", game.tooltip(), case[1])
  game.leaveTitle()
  expectEqual(name .. ", cursor afterwards", game.cursor, nil)
  expectEqual(name .. ", tooltip afterwards", game.tooltip(), "")
end

for name, case in pairs({
  ["never dragged"] = { "ANCHOR_TOP Drag to move" },
  ["only a side is chosen"] = { "ANCHOR_TOP Drag to move", { panelSide = "above" } },
  ["a place is chosen"] = { "ANCHOR_TOP Drag to move" .. RESET, savedAt(300, 200) },
}) do
  name = name .. ", without bags"
  local game = commandGame(case[2])
  game.pointAtTitle()
  expectEqual(name .. ", cursor", game.cursor, "UI_MOVE_CURSOR")
  expectEqual(name .. ", tooltip", game.tooltip(), case[1])
  game.pickUp(true)
  game.pointAtTitle()
  expectEqual(name .. ", tooltip during a drag", game.tooltip(), "")
  game.carry(500, 420)
  game.letGo()
  game.pointAtTitle()
  expectEqual(name .. ", tooltip after a drag", game.tooltip(), "ANCHOR_TOP Drag to move" .. RESET)
  game.openBag(1, unpack(MIDDLE))
  expectEqual(name .. ", tooltip when the bags open", game.tooltip(), "")
  game.leaveTitle()
  expectEqual(name .. ", cursor afterwards", game.cursor, nil)
end

-- What takes the tooltip away. The stand-in stops the test if that of someone else is hidden.
for name, act in pairs({
  ["picked up"] = function(game) game.pickUp(true) end,
  ["picked up below the title"] = function(game) game.pickUp() end,
  ["reset"] = function(game) game.rightClick() end,
  ["the panel steps aside"] = function(game) game.openBank(500, 700, 800, 410) end,
  ["no side has room any more"] = function(game) game.openBank(0, 768, 1365, 0) end,
  ["the bags close"] = function(game) game.closeBag(1) end,
  ["the interface is hidden"] = function(game) game.showInterface(false) end,
}) do
  local game = dragGame(MIDDLE, "above")
  game.pointAtTitle()
  act(game)
  expectEqual("tooltip after: " .. name, game.tooltip(), "")
  if game.BaggregatePanel.isMoving then
    game.pointAtTitle()
    expectEqual("tooltip during a drag: " .. name, game.tooltip(), "")
  end
  game.leaveTitle()

  game = dragGame(MIDDLE, "above")
  game.pointAtTitle()
  game.takeTooltip()
  act(game)
  game.leaveTitle()
  expectEqual("the tooltip of someone else after: " .. name, game.tooltip(), "Hearthstone")
end

do
  local game = dragGame(MIDDLE, "above")
  game.pointAtTitle()
  game.rightClick()
  game.leaveTitle()
  expectSide("back to the left by a right click", game, LEFT_OF, nil)
  expectEqual("light after a reset", game.lights(), 1)
  expectEqual("sound of a reset", table.concat(game.sounds, " "), "off")
  game.rightClick()
  expectEqual("light after nothing to reset", game.lights(), 1)
  expectEqual("sound after nothing to reset", #game.sounds, 1)

  game = dragGame(OWN_BAG, "above", BANK)
  game.pointAtTitle()
  game.rightClick()
  expectEqual("tooltip after a reset while left is full", game.tooltip(), "")
  game.leaveTitle()
  expectSide("reset while left is full", game, ABOVE, nil)
  expectEqual("light after a reset while left is full", game.lights(), 1)
  expectEqual("sound of a reset while left is full", table.concat(game.sounds, " "), "off")
  game.closeBank()
  expectSide("the bank closes after a reset", game, LEFT_OF, nil)

  game = dragGame(MIDDLE, "middle")
  game.rightClick()
  expectSide("an unknown word is not reset", game, LEFT_OF, "middle")
  expectEqual("light and sound for an unknown word", game.lights() + #game.sounds, 0)

  game = dragGame(MIDDLE, "above")
  game.pickUp(true)
  game.carry(500, 300)
  game.rightClick()
  expectEqual("a right click during a drag, saved", game.save().panelSide, "above")
  expectEqual("a right click during a drag, light and sound", game.lights() + #game.sounds, 0)
  game.letGo()
  expectSide("dropped after a right click", game, ABOVE, "above")
end

-- Open with the bags

do
  local stacks = { { RAG, 5 } }
  local function isShown(game) return game.BaggregatePanel:IsVisible() end
  local game = newGame(stacks, { opensWithBags = false })
  expectEqual("switched off, a bag opens", isShown(game), false)
  game.openBag(2, 800, 300)
  expectEqual("switched off, a second bag opens", isShown(game), false)
  game.typeCommand()
  expect("switched off, by command", game, "50", "Poor 50 100%", "")
  expectPlace("switched off, by command", game, LEFT_OF .. "bag 2")
  game.closeBag(2)
  expectPlace("switched off, one of two bags closes", game, LEFT_OF .. "bag 1")
  expectEqual("switched off, one of two bags closes, shown", isShown(game), true)
  game.closeBag(1)
  expectEqual("switched off, the last bag closes", isShown(game), false)
  game.openBag(1, 1000, 300)
  expectEqual("switched off, a bag opens again", isShown(game), false)

  -- Open already, by command
  game = commandGame({ opensWithBags = false })
  expectPlace("switched off, without bags", game, IN_THE_MIDDLE)
  game.openBag(1, 1000, 300)
  expectEqual("switched off, open before the bags, shown", isShown(game), true)
  expectPlace("switched off, open before the bags", game, LEFT_OF .. "bag 1")
  game.closeBag(1)
  expectEqual("switched off, open before the bags, which close", isShown(game), false)

  -- What the options page does while the panel stands beside open bags
  game = newGame(stacks)
  game.save().opensWithBags = false
  game.layOut()
  expectEqual("switched off beside open bags, shown", isShown(game), true)
  expectPlace("switched off beside open bags", game, LEFT_OF .. "bag 1")
  game.closeBag(1)
  expectEqual("switched off beside open bags, which close", isShown(game), false)
  game.openBag(1, 1000, 300)
  expectEqual("switched off beside open bags, which open again", isShown(game), false)
  expectEqual("switched off, after the next login", isShown(newGame(stacks, game.save())), false)
  game.save().opensWithBags = nil
  game.layOut()
  expectEqual("switched on beside open bags", isShown(game), false)
  game.closeBag(1)
  game.openBag(1, 1000, 300)
  expectEqual("switched on beside open bags, which open again", isShown(game), true)

  for _, value in ipairs({ 0, "no", "", {}, true }) do
    game = newGame(stacks, { opensWithBags = value })
    expectEqual("a saved value that is no false: " .. tostring(value), isShown(game), true)
    expectEqual("still saved: " .. tostring(value), game.save().opensWithBags, value)
  end
end

-- The panel stays as the player left it until the bags close

-- closed: the bags that are open, as for game.reopen. opens: what "Open with the bags" says. isOpen: whether the player
-- leaves the panel open.
local function leftGame(closed, opens, isOpen, side)
  local game = newGame({ { RAG, 5 } }, { opensWithBags = opens, panelSide = side }, true)
  for _, bag in ipairs(closed) do game.openBag(unpack(bag)) end
  expectEqual("the option decides at first", game.BaggregatePanel:IsShown(), opens)
  if opens ~= isOpen then game.typeCommand() end
  return game
end
-- The bags hold one sword by now, and the panel has to know it. place: where an open panel stands.
local function expectLeft(name, game, isOpen, place)
  expectEqual(name .. ", shown", game.BaggregatePanel:IsVisible(), isOpen)
  if isOpen then
    expect(name, game, "200", "Uncommon 200 100%", "")
    expectEqual(name .. ", place", game.place(), place)
  end
  expectEqual(name .. ", motions and sounds", game.motions() + #game.sounds, 0)
end
-- The player closes all bags, which closes the panel before anything else happens, and opens them again later.
local function expectAnew(name, game, bags, opens)
  game.reopen(bags, {})
  expectEqual(name .. ", then the bags close", game.BaggregatePanel:IsShown(), false)
  game.nextFrame()
  expectEqual(name .. ", then the bags are closed", game.BaggregatePanel:IsShown(), false)
  for _, bag in ipairs(bags) do game.openBag(unpack(bag)) end
  expectEqual(name .. ", then the bags open again", game.BaggregatePanel:IsShown(), opens)
end
-- Calls check for the option on and off, each with the panel left open and closed.
local function forEachWay(check)
  for _, opens in ipairs({ true, false }) do
    for _, isOpen in ipairs({ true, false }) do
      check(opens, isOpen, (", option %s, panel %s"):format(opens and "on" or "off", isOpen and "open" or "closed"))
    end
  end
end

-- Above is chosen. There is room above the bags in the middle, but not above the high ones.
for name, case in pairs({
  ["a bag is put on, combined"] = {
    closed = { { 0, unpack(MIDDLE) } }, opened = { { 0, unpack(HIGH) } }, place = LEFT_OF .. "combined bags",
  },
  ["a bag is replaced, combined"] = {
    closed = { { 0, unpack(MIDDLE) } }, opened = { { 0, unpack(HIGH) } }, place = LEFT_OF .. "combined bags",
    isByEvents = true,
  },
  ["a bag is replaced, a single separate one"] = {
    closed = { { 1, unpack(MIDDLE) } }, opened = { { 1, unpack(HIGH) } }, place = LEFT_OF .. "bag 1",
    isByEvents = true,
  },
  ["from combined to separate bags"] = {
    closed = { { 0, unpack(MIDDLE) } }, opened = { { 1, 789, 300 }, { 2, 789, 566 }, { 3, unpack(MIDDLE) } },
    place = ABOVE .. "bag 3",
  },
  ["from separate to combined bags"] = {
    closed = { { 1, 789, 300 }, { 2, 789, 566 }, { 3, unpack(MIDDLE) } }, opened = { { 0, unpack(MIDDLE) } },
    place = ABOVE .. "combined bags",
  },
}) do
  forEachWay(function(opens, isOpen, at)
    local game = leftGame(case.closed, opens, isOpen, "above")
    game.fill({ { SWORD, 1 } })
    game.reopen(case.closed, case.opened, case.isByEvents)
    expectLeft(name .. at .. ", in the same frame", game, isOpen, case.place)
    game.nextFrame()
    expectLeft(name .. at .. ", in the next frame", game, isOpen, case.place)
    expectAnew(name .. at, game, case.opened, opens)
  end)
end

forEachWay(function(opens, isOpen, at)
  local bag, other = { 1, unpack(MIDDLE) }, { 2, 411, 400 }
  local game = leftGame({ bag }, opens, isOpen)
  game.reopen({ bag }, {}, true)
  expectEqual("the only open bag is taken off" .. at, game.BaggregatePanel:IsShown(), false)
  game.nextFrame()
  game.openBag(unpack(other))
  expectEqual("another bag opens after it" .. at, game.BaggregatePanel:IsShown(), opens)

  for _, swapped in ipairs({ bag, other }) do
    game = leftGame({ bag, other }, opens, isOpen)
    local hides = 0
    game.BaggregatePanel:HookScript("OnHide", function() hides = hides + 1 end)
    game.reopen({ swapped }, { swapped }, true)
    game.nextFrame()
    local name = ("bag %d is replaced beside another one"):format(swapped[1]) .. at
    expectEqual(name, game.BaggregatePanel:IsShown(), isOpen)
    expectEqual(name .. ", hidden in between", hides, 0)
    if isOpen then expectEqual(name .. ", place", game.place(), LEFT_OF .. "bag 2") end
    expectAnew(name, game, { bag, other }, opens)
  end
end)

for _, opens in ipairs({ true, false }) do
  for _, side in ipairs({ "left", "above" }) do
    local name = ("a bag is replaced during a drag, option %s, chosen: %s"):format(tostring(opens), side)
    local saved, place = side ~= "left" and side or nil, side == "left" and LEFT_OF or ABOVE
    local bag = { 1, unpack(MIDDLE) }
    local game = leftGame({ bag }, opens, true, saved)
    game.pickUp()
    game.carry(unpack(AT_RIGHT))
    game.reopen({ bag }, { bag }, true)
    expectSide(name, game, place, saved)
    game.letGo()
    game.nextFrame()
    expectSide(name .. ", let go", game, place, saved)
    expectEqual(name .. ", shown", game.BaggregatePanel:IsVisible(), true)
    expectEqual(name .. ", light", game.lights(), 0)
  end
end

-- The whole interface is hidden with the bags open and comes back, as at a movie: Blizzard_FrameXML/MovieFrame.lua:62.
-- The game's own key for it closes all bags first: Blizzard_FrameXML/Bindings_Camelot.xml:1310-1318.
for kind, bags in pairs({
  combined = { { 0, unpack(MIDDLE) } }, separate = { { 1, unpack(MIDDLE) }, { 2, 411, 400 } },
}) do
  local place = kind == "combined" and LEFT_OF .. "combined bags" or LEFT_OF .. "bag 2"
  for _, laysOutLate in ipairs({ false, true }) do
    forEachWay(function(opens, isOpen, at)
      at = (", %s bags, laid out %s"):format(kind, laysOutLate and "late" or "early") .. at
      local function newHidden()
        local game = leftGame(bags, opens, isOpen)
        game.laysOutLate = laysOutLate
        game.showInterface(false)
        expectEqual("the interface is hidden, the panel in sight" .. at, game.BaggregatePanel:IsVisible(), false)
        game.fill({ { SWORD, 1 } })
        return game
      end

      local game = newHidden()
      game.showInterface(true, true)
      expectLeft("the interface is back" .. at .. ", in the same frame", game, isOpen, place)
      game.nextFrame()
      expectLeft("the interface is back" .. at .. ", in the next frame", game, isOpen, place)
      expectAnew("the interface is back" .. at, game, bags, opens)

      game = newHidden()
      game.typeCommand()
      game.showInterface(true)
      expectLeft("the command while the interface is hidden" .. at, game, not isOpen, place)
      expectAnew("the command while the interface is hidden" .. at, game, bags, opens)

      game = newHidden()
      for _, bag in ipairs(bags) do game.putBag(bag[1], nil) end -- out of sight they close without a layout
      game.showInterface(true)
      expectEqual("the bags have closed meanwhile" .. at, game.BaggregatePanel:IsShown(), false)
      game.openBag(unpack(bags[1]))
      expectEqual("the bags have closed meanwhile, then one opens" .. at, game.BaggregatePanel:IsShown(), opens)

      for _, bagOpens in ipairs({ false, true }) do -- while the interface is hidden
        game = leftGame(bags, opens, isOpen)
        game.laysOutLate = laysOutLate
        game.reopen(bags, {})
        game.showInterface(false)
        if bagOpens then game.openBag(unpack(bags[1])) end
        game.showInterface(true)
        expectEqual("hidden by the key" .. at, game.BaggregatePanel:IsShown(), bagOpens and opens)
      end
    end)
  end
end

for _, side in ipairs({ "left", "above" }) do
  local saved, place = side ~= "left" and side or nil, side == "left" and LEFT_OF or ABOVE
  local name = "the interface is back after a drag, chosen: " .. side
  local game = leftGame({ { 1, unpack(MIDDLE) } }, false, true, saved)
  game.pickUp()
  game.carry(unpack(AT_RIGHT))
  game.showInterface(false)
  expectEqual("the interface is hidden during a drag, left over", game.leftovers(), "")
  game.showInterface(true)
  game.letGo()
  expectSide(name, game, place, saved)
  expectEqual(name .. ", shown", game.BaggregatePanel:IsVisible(), true)
  expectEqual(name .. ", light", game.lights(), 0)
end

-- Over the bags, where no side has room: in front of them at first, and then as the player puts the windows

-- atFirst: what lies in front when the bags have opened the panel and the next frame has not begun.
local CORNERS = {
  ["combined bags"] = { bags = { { 0, 925, 645, 430, 560 } }, atFirst = "bags panel" },
  ["two separate bags"] = { bags = { { 1, 1177, 343 }, { 2, 1177, 609 } }, atFirst = "bags panel" },
  ["one separate bag"] = { bags = { { 1, 1177, 609, 178, 400 } }, atFirst = "panel bags" },
}
local NARROW_BANK = { 16, 650, 600, 150 } -- leaves room for the panel on the left, BANK does not

-- raises: how often the addon has raised the panel until now.
local function expectStack(name, game, stack, raises)
  expectEqual(name .. ", from front to back", game.stack(), stack)
  expectEqual(name .. ", raised by the addon", game.raises, raises)
end
-- Looks for the place again in every way that opens nothing.
local function lookAgain(game)
  game.layOut(3)
  game.meet()
  game.change({ { RAG, 6 } })
  game.layOut()
end
-- The panel lies over the bags. Whatever is clicked or opened from now on stays in front of it.
local function expectInFront(name, game, bags, raises)
  expectEqual(name .. ", place", game.place():match("^" .. WITHOUT_ROOM), WITHOUT_ROOM)
  expectStack(name, game, "panel bags", raises)
  lookAgain(game)
  expectStack(name .. ", later", game, "panel bags", raises)
  game.clickBag(bags[1][1])
  lookAgain(game)
  expectStack(name .. ", the bags are clicked", game, "bags panel", raises)
  game.openAnotherWindow()
  lookAgain(game)
  expectStack(name .. ", a window lies on the bags", game, "window bags panel", raises)
end

for kind, corner in pairs(CORNERS) do
  local bags, number = corner.bags, corner.bags[1][1]
  local function newCorner(bank, opens)
    local game = newGame({ { RAG, 5 } }, { opensWithBags = opens }, true)
    game.putBank(unpack(bank))
    return game
  end
  local function open(game)
    game.reopen({}, bags)
    game.nextFrame()
  end

  local name = kind .. " open the panel"
  local game = newCorner(BANK)
  game.reopen({}, bags)
  expectStack(name .. ", in the same frame", game, corner.atFirst, 0)
  game.nextFrame()
  expectInFront(name, game, bags, 1)
  game.reopen(bags, {})
  game.nextFrame()
  open(game)
  expectStack(name .. " again", game, "panel bags window", 2)

  name = kind .. " open with the bank, which gets its full width after that"
  game = newCorner(NARROW_BANK)
  game.reopen({}, bags)
  game.putBank(unpack(BANK))
  game.meet()
  expectInFront(name, game, bags, 1)

  -- Whatever was in front before the swap
  for after, other in pairs(CORNERS) do
    for _, opens in ipairs({ true, false }) do
      for _, isByEvents in ipairs({ true, false }) do
        name = ("from %s to %s, option %s, by events: %s"):format(kind, after, tostring(opens), tostring(isByEvents))
        game = newCorner(BANK, opens)
        open(game)
        if not opens then game.clickCoin(number) end
        game.clickBag(number)
        local raises = opens and 1 or 0
        game.reopen(bags, other.bags, isByEvents)
        expectStack(name .. ", in the same frame", game, other.atFirst, raises)
        game.nextFrame()
        expectInFront(name, game, other.bags, raises + 1)
      end
    end
  end

  -- The player opens it, and the game raises it by itself.
  for way, act in pairs({
    coin = function() game.clickCoin(number) end, command = function() game.typeCommand() end,
  }) do
    name = kind .. ", opened by the " .. way
    game = newCorner(BANK, false)
    open(game)
    expectStack(name .. ", before", game, "bags", 0)
    act()
    expectInFront(name, game, bags, 0)
    game = newCorner(BANK)
    open(game)
    act()
    act()
    expectInFront(name .. " again", game, bags, 1)

    -- Already open when the bags open
    if way == "command" then
      for _, opens in ipairs({ true, false }) do
        game = newCorner(BANK, opens)
        act()
        open(game)
        expectInFront(name .. " before the bags, option " .. tostring(opens), game, bags, 1)
      end
    end
  end

  -- With room, and then the bank takes it. Its own BAG_UPDATE may come first, and the panel is drawn before the look.
  for _, isDrawnFirst in ipairs({ true, false }) do
    name = kind .. ", the bank takes the room" .. (isDrawnFirst and " after a new drawing" or "")
    game = newCorner(NARROW_BANK)
    open(game)
    game.reopen(bags, bags, true)
    game.nextFrame()
    game.clickCoin(number)
    game.clickCoin(number)
    game.clickBag(number)
    lookAgain(game)
    expectStack(name .. ", before", game, "bags panel", 0)
    game.putBank(unpack(BANK))
    if isDrawnFirst then game.reopen({}, {}, true) end
    game.meet()
    expectInFront(name, game, bags, 1)
    game.closeBank()
    expectStack(name .. ", closed", game, "window bags panel", 1)
    game.openBank(unpack(BANK))
    expectStack(name .. " again", game, "panel window bags", 2)
  end

  name = kind .. ", the interface comes back"
  game = newCorner(BANK)
  open(game)
  game.clickBag(number)
  game.showInterface(false)
  game.showInterface(true)
  expectEqual(name .. ", raised by the addon", game.raises, 1)
end

do
  local game = newGame({ { RAG, 5 } }, nil, true)
  game.putBank(unpack(BANK))
  game.reopen({}, { { 1, 1177, 343 } })
  game.nextFrame()
  expectEqual("another side has room, place", game.place(), ABOVE .. "bag 1")
  lookAgain(game)
  expectStack("another side has room", game, "panel bags", 0)

  game = newGame({ { RAG, 5 } }, nil, true)
  game.putBank(16, 650, 740, 150)
  game.reopen({}, { { 1, 1177, 343 } })
  game.nextFrame()
  game.reopen({}, { { 2, 988, 609, 178, 524 } })
  expectStack("another bag takes the room, in the same frame", game, "bags panel", 0)
  game.nextFrame()
  expectInFront("another bag takes the room", game, { { 2 } }, 1)

  -- Loot opens nothing, so whatever lies in front stays there.
  game = newGame({ { RAG, 5 } }, nil, true)
  game.reopen({}, { { 0, ROOM, 609, 1000, 524 } })
  game.nextFrame()
  expectEqual("before a wide amount takes the room", game.place(), LEFT_OF .. "combined bags")
  game.change({ { GEM, 1 } })
  expectEqual("a wide amount takes the room", game.place(), WITHOUT_ROOM .. "combined bags")
  game.layOut()
  expectStack("a wide amount takes the room", game, "bags panel", 0)
end

-- The buttons of trackers that are switched off

do
  -- Filter has no width here. Then come 10, the marks with 44, 16, Gold with 300 + 28, 8, and XP with 250 + 28.
  local WIDE = { BONUS_ROLL_REWARD_MONEY = ("G"):rep(30), XP = ("X"):rep(25) }
  local stacks = { { RAG, 5 }, { SWORD, 1 } }
  local BOTH = { off = {}, "Filter 0, gold 614 to 286, xp 278 to 0", 32 + 54 + 16 + 328 + 8 + 278 }
  for name, case in pairs({
    ["both on"] = BOTH,
    ["XP off"] = { off = { "switchXP" }, "Filter 0, gold 328 to 0", 32 + 54 + 16 + 328 },
    ["gold off"] = { off = { "switchTracker" }, "Filter 0, xp 278 to 0", 32 + 54 + 16 + 278 },
    ["both off"] = { off = { "switchTracker", "switchXP" }, "Filter 0", WIDTH },
    ["both off, XP first"] = { off = { "switchXP", "switchTracker" }, "Filter 0", WIDTH },
  }) do
    for _, isClosed in ipairs({ false, true }) do
      for _, hasMarks in ipairs({ false, true }) do
        local at = (", %s, panel %s%s"):format(name, isClosed and "closed" or "open", hasMarks and ", with marks" or "")
        local game = newGame(stacks, nil, false, nil, WIDE)
        if hasMarks then game.click("Poor") end
        local rows = game.rows()
        local function expectButtons(what, expected)
          if isClosed then game.typeCommand() end
          expectEqual("buttons" .. what .. at, game.buttons(), expected[1])
          expectEqual("width" .. what .. at, game.width(), expected[2])
          expectEqual("place" .. what .. at, game.place(), LEFT_OF .. "bag 1")
          expectEqual("rows" .. what .. at, game.rows(), rows)
          expectEqual("marks" .. what .. at, game.marks(), hasMarks and "2 10 10 10 10 10" or "")
          if isClosed then game.typeCommand() end
        end
        if isClosed then game.typeCommand() end
        expectButtons(" before", BOTH)
        for _, switch in ipairs(case.off) do game.ns[switch](false) end
        expectButtons("", case)
        for _, switch in ipairs(case.off) do game.ns[switch](true) end
        expectButtons(" afterwards", BOTH)
        expectEqual("sounds" .. at, #game.sounds, 0)
        expectEqual("shown at the end" .. at, game.BaggregatePanel:IsVisible(), not isClosed)
      end
    end
  end

  -- With the words and amounts of every day the buttons are not the widest part.
  local game = newGame(stacks)
  for _, switch in ipairs({ "switchXP", "switchTracker" }) do
    game.ns[switch](false)
    expectEqual("width after " .. switch, game.width(), WIDTH)
  end
  game.change({ { GEM, 1 } })
  assert(game.width() > WIDTH, "a large amount needs more room without the buttons too")
end

-- Reset Position

for name, case in pairs({
  ["a side"] = { "above", nil }, ["a place"] = { nil, { left = 300, bottom = 200 } },
  ["both"] = { "above", { left = 300, bottom = 200 } },
}) do
  for _, isClosed in ipairs({ false, true }) do
    local at = (", %s, panel %s"):format(name, isClosed and "closed" or "open")
    local function newMoved(isWithoutBags)
      local game = newGame({ { RAG, 5 } }, {
        panelSide = case[1], panelPlace = case[2] and { left = case[2].left, bottom = case[2].bottom },
      }, true)
      if not isWithoutBags then game.openBag(1, unpack(MIDDLE)) end
      if game.BaggregatePanel:IsVisible() == isClosed then game.typeCommand() end
      return game
    end
    local function expectReset(what, game, place)
      expectEqual("moved before the reset" .. what .. at, game.ns.hasMovedWindow(), true)
      game.ns.resetPlaces()
      expectEqual("moved after the reset" .. what .. at, game.ns.hasMovedWindow(), false)
      expectEqual("shown after the reset" .. what .. at, game.BaggregatePanel:IsVisible(), not isClosed)
      if isClosed then game.typeCommand() end
      expectPlace("after the reset" .. what .. at, game, place, nil, nil)
      expectEqual("light and sound of the reset" .. what .. at, game.lights() + #game.sounds, 0)
    end

    local game = newMoved()
    if not isClosed then
      expectEqual("beside the bags before the reset" .. at, game.place(), (case[1] and ABOVE or LEFT_OF) .. "bag 1")
    end
    expectReset(" beside the bags", game, LEFT_OF .. "bag 1")
    game.closeBag(1)
    game.typeCommand()
    expectPlace("after the reset, without the bags" .. at, game, IN_THE_MIDDLE, nil, nil)

    game = newMoved(true)
    if not isClosed then
      expectEqual("without bags before the reset" .. at, game.place(), case[2] and cornerAt(300, 200) or IN_THE_MIDDLE)
    end
    expectReset(" without bags", game, IN_THE_MIDDLE)
    game.openBag(1, unpack(MIDDLE))
    expectPlace("after the reset, beside the bags" .. at, game, LEFT_OF .. "bag 1", nil, nil)
  end
end

do -- whether the player has moved the panel
  local game = dragGame(MIDDLE)
  local function expectMoved(name, isMoved) expectEqual("moved, " .. name, game.ns.hasMovedWindow(), isMoved) end
  expectMoved("never dragged", false)
  game.drag(unpack(AT_LEFT))
  expectMoved("dropped where it was", false)
  game.drag(unpack(AT_ABOVE))
  expectMoved("dragged above the bags", true)
  game.ns.resetPlaces()
  expectSide("reset beside the bags", game, LEFT_OF, nil)
  expectMoved("reset beside the bags", false)
  game.closeBag(1)
  game.typeCommand()
  game.drag(500, 420)
  expectMoved("dragged without bags", true)
  game.ns.resetPlaces()
  expectPlace("reset without bags", game, IN_THE_MIDDLE, nil, nil)
  expectMoved("reset without bags", false)

  game = newGame({ { RAG, 5 } }, { panelSide = "middle", panelPlace = { left = "300" } })
  expectMoved("saved places that nobody understands", false)
end

-- Our other windows

-- Opens a window that was never dragged. bagLeft: where the bag stands, so that the window would lie over the panel if
-- it only went past the bag. The trackers come from the left edge of the screen, the history from the gold tracker.
local OTHERS = {
  BaggregateTracker = { bagLeft = 100, open = function(game) game.ns.toggleTracker() end },
  BaggregateXP = { bagLeft = 100, open = function(game) game.ns.toggleXP() end },
  BaggregateHistory = { bagLeft = 420, open = function(game)
    game.ns.toggleTracker()
    for _, object in ipairs(game.created) do
      local click = object.text == "History" and object.scripts.OnClick
      if click then click(object, "LeftButton", false) end
    end
  end },
}
for side, case in pairs({
  above = { ABOVE_IN_LEFT_HALF, 400 }, right = { RIGHT_OF, 400 }, below = { BELOW_IN_LEFT_HALF, 700 },
}) do
  for name, other in pairs(OTHERS) do
    local at = (", %s, panel %s"):format(name, side)
    local bagLeft, bagTop = other.bagLeft, case[2]
    local game = dragGame({ bagLeft, bagTop }, side)
    other.open(game)
    expectEqual("the panel stays" .. at, game.place(), case[1] .. "bag 1")
    local left, right, top, bottom = game.edgesOf(game[name])
    assert(game[name]:IsVisible() and right <= 1365, "not completely on the screen" .. at)
    local function expectFree(what, otherLeft, otherRight, otherTop, otherBottom)
      assert(left >= otherRight or right <= otherLeft or bottom >= otherTop or top <= otherBottom, what .. at)
    end
    expectFree("the bag is covered", bagLeft, bagLeft + 178, bagTop, bagTop - 258)
    expectFree("the panel is covered", game.edgesOf(game.BaggregatePanel))
  end
end

-- At a free place where the window would open: for the trackers at the left edge, for the history right of the tracker.
for name, other in pairs(OTHERS) do
  local panelLeft = name == "BaggregateHistory" and other.bagLeft or 0
  local game = commandGame()
  game.drag(panelLeft, 250)
  other.open(game)
  expectPlace("at a free place, " .. name, game, cornerAt(panelLeft, 250), nil, panelLeft .. " 250")
  local left, right, top, bottom = game.edgesOf(game[name])
  assert(game[name]:IsVisible() and right <= 1365 and top > 250 and bottom < 250 + HEIGHT, name .. " is elsewhere")
  assert(left >= panelLeft + WIDTH, name .. " does not go past the panel at a free place")
end

do
  local game = dragGame({ 300, 400 }) -- the panel is on the left, where the trackers would be
  game.drag(489, 142)
  expectEqual("before the tracker opens", game.place(), RIGHT_OF .. "bag 1")
  game.ns.toggleTracker()
  local tracker = game.BaggregateTracker
  local function getCorner() return tracker:GetLeft() .. " " .. tracker:GetTop() end
  local corner = getCorner()
  assert(tracker:GetRight() > 37 and tracker:GetTop() > 142 and tracker:GetBottom() < 325, "not where the panel lands")
  game.drag(37, 142)
  expectSide("landing on a tracker", game, LEFT_OF, nil)
  expectEqual("the tracker does not move", getCorner(), corner)
  expectEqual("the panel lies over the tracker", game.raised, game.BaggregatePanel)
end

-- A tracker opens while the player carries the panel over the place where it would stand.
for name, case in pairs({
  ["gold by command"] = { "BaggregateTracker", function(game) game.typeCommand("tracker") end },
  ["gold at the minimap"] = { "BaggregateTracker", function(game) game.clickEntry("LeftButton") end },
  ["XP by command"] = { "BaggregateXP", function(game) game.typeCommand("xp") end },
  ["XP at the minimap"] = { "BaggregateXP", function(game)
    game.ns.switchTracker(false)
    game.clickEntry("LeftButton")
  end },
}) do
  local game = dragGame({ 1000, 400 })
  local window, act = game[case[1]], case[2]
  game.pickUp()
  game.carry(20, 250)
  local landing = game.landing()
  act(game)
  local function expectBeside(at)
    expectEqual(name .. ", beside the carried panel" .. at, window:GetLeft(), 20 + WIDTH + 8)
    expectEqual(name .. ", open" .. at, window:IsVisible(), true)
  end
  expectBeside("")
  expectEqual(name .. ", saved", window.state.isOpen, true)
  expectEqual(name .. ", sound", table.concat(game.sounds, " "), "on")
  expectEqual(name .. ", the panel", game.place(), "BOTTOMLEFT at BOTTOMLEFT 20 250 of the screen")
  expectEqual(name .. ", the blue place", game.landing(), landing)
  game.carry(926, 420)
  expectBeside(" that has gone on")
  game.letGo()
  expectSide(name .. ", dropped", game, ABOVE, "above")
  expectBeside(" that was dropped")

  game.pickUp()
  act(game)
  expectEqual(name .. ", closed", window:IsVisible(), false)
  expectEqual(name .. ", sounds", table.concat(game.sounds, " "), "on quit")
  game.carry(737, 142)
  game.letGo()
  expectSide(name .. ", dropped after closing", game, LEFT_OF, nil)
end

print("panel_test: ok")

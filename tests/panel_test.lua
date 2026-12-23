-- Run from the repo root: luajit tests/panel_test.lua
-- Loads every file of Baggregate.toc with stand-ins for the game's functions, opens bags with a few items in them,
-- and looks at what the bag panel shows and where it stands. The stand-ins stop the test at any global name they
-- do not have.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local LOADING = "Retrieving item information"
local LETTER_WIDTH = 10
local WIDTH = 252 -- of the panel with small amounts, from the build sheet
local ROOM = WIDTH + 11 -- what the panel needs left of the bags
local LEFT_OF, ABOVE = "BOTTOMRIGHT at BOTTOMLEFT -11 0 of ", "BOTTOMRIGHT at TOPRIGHT 0 8 of "
local RIGHT_OF, BELOW = "BOTTOMLEFT at BOTTOMRIGHT 11 0 of ", "BOTTOMRIGHT at BOTTOMRIGHT 0 -341 of "
local ABOVE_IN_LEFT_HALF, BELOW_IN_LEFT_HALF = "BOTTOMLEFT at TOPLEFT 0 8 of ", "BOTTOMLEFT at BOTTOMLEFT 0 -341 of "
local HEIGHT, ROW, FULL_HEIGHT = 183, 28, 333 -- of the panel with one row, of each further row, and below the bags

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
local function newGame(stacks, saved, staysClosed)
  local game = { color = { r = 1, g = 1, b = 1 }, textSize = 1 }
  game.barWidth = 0 -- of the game's action bars at the right edge of the screen
  local timers, callbacks, croppedHeights = {}, {}, {}
  local fillMenu -- what UI.lua fills the menu of Filter with
  local afterLayout -- what UI.lua runs after the game has laid out its bag windows

  local created, Own, createFrame = standIns.newFrames(game)
  function Own:UnregisterAllEvents() self.events = {} end
  function Own.GetUnboundedStringWidthForText(_, text) return #text * LETTER_WIDTH * game.textSize end
  function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetValue(value) self.value = value end
  function Own:SetStatusBarColor(...) self.tint = table.concat({ ... }, " ") end
  Own.SetVertexColor = Own.SetStatusBarColor
  function Own.SetupMenu(_, fill) fillMenu = fill end
  function Own:SetMenuAnchor(anchor) self.menuAnchor = anchor end
  local uiParent = createFrame()
  uiParent:SetSize(1365, 768)
  standIns.addPlaces(game, Own, uiParent)

  -- The windows of the game: three bags, the keyring and the bank. edges: [name] = { left, top, right, bottom } since
  -- it was first opened, because a closed window keeps its place.
  local edges, isOpen, names = {}, {}, {}
  local function newWindow(name)
    local function get(edge) return function() return edges[name] and edges[name][edge] end end
    local window = strict(name, {
      IsVisible = function() return isOpen[name] and uiParent:IsShown() or false end,
      GetID = function() return name == "keyring" and -1 or 0 end,
      GetLeft = get("left"), GetTop = get("top"), GetRight = get("right"), GetBottom = get("bottom"),
      GetEffectiveScale = function() return name:find("^bag") and game.bagScale or 1 end,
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
      GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end,
      GetContainerItemInfo = getContainerItemInfo,
    },
    C_Item = { GetItemInfo = getItemInfo },
    C_Timer = { After = function(_, callback) table.insert(timers, callback) end },
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 },
    }),
    NineSliceUtil = { UpdateCornerCropping = function(window, height) croppedHeights[window] = height end },
    ColorManager = { GetColorDataForItemQuality = function() return game.color end },
    TextSizeManager = {
      GetScaledValue = function(_, value) return value * game.textSize end,
      GetScaledValueWeighted = function(_, value) return value * (1 + (game.textSize - 1) / 2) end,
      GetFontBaseHeight = function() return 10 end,
    },
    EventRegistry = { RegisterCallback = function(_, event, func, owner)
      callbacks[event] = callbacks[event] or {}
      callbacks[event][owner] = func
    end },
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return game.barWidth end }),
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    GameTooltip = { IsOwned = function() return false end },
    AnchorUtil = { CreateAnchor = createAnchor }, DropdownButtonMixin = { Event = {} },
    NORMAL_FONT_COLOR = game.color, DISABLED_FONT_COLOR = game.color,
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = function(copper) return ("%d"):format(copper) end,
    FILTER = "Filter", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = LOADING,
    BONUS_ROLL_REWARD_MONEY = "Gold", XP = "XP",
    hooksecurefunc = function(_, func) afterLayout = func end,

    -- Only for the tracker window
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for name, text in pairs(standIns.texts.English) do globals[name] = text end -- only for the tracker window
  for name, value in pairs(standIns.newHistoryGlobals(createFrame)) do globals[name] = value end
  for name, value in pairs(standIns.newXPGlobals()) do globals[name] = value end
  local environment = strict("_G", globals,
    { BaggregateDB = true, BaggregateCharacterDB = true, SLASH_BAGGREGATE1 = true })
  globals._G = environment

  local ns = {}
  for _, file in ipairs(toc.files) do setfenv(assert(loadfile(file)), environment)("Baggregate", ns) end

  local function nextFrame()
    local dueTimers = timers
    timers = {}
    for _, timer in ipairs(dueTimers) do timer() end
  end
  local function fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
    nextFrame()
  end
  -- Only the one of the bag panel. The other windows have owners of their own.
  local function tellPanel(event) callbacks[event][ns](ns) end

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
  -- left, top: from the lower left corner of the screen, in units of the bag.
  -- number: 0 for the combined bags, -1 for the keyring.
  function game.putBag(number, left, top)
    local name = ({ [0] = "combined bags", [-1] = "keyring" })[number] or "bag " .. number
    putWindow(name, left, top, left and left + 178, left and top - 258)
  end
  function game.openBag(number, left, top) -- also moves a bag that is open
    game.putBag(number, left, top)
    game.layOut()
  end
  function game.closeBag(number)
    game.putBag(number, nil)
    game.layOut()
  end
  function game.meet() fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW") end -- a banker, a vendor or a mailbox
  function game.openBank(...)
    game.putBank(...)
    game.meet()
  end
  function game.closeBank()
    game.putBank(nil)
    game.layOut()
  end

  function game.typeCommand() globals.SlashCmdList.BAGGREGATE("") end
  -- When the interface comes back, each bag window lays out the bags again. Here that is before the panel's OnShow. In
  -- which order the game does it is not known.
  uiParent:SetScript("OnShow", function() afterLayout() end)
  function game.showInterface(shown)
    uiParent:SetShown(shown)
    nextFrame()
  end

  function game.change(changedStacks)
    stacks = changedStacks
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
    fillMenu(nil, menu)
  end

  -- What the panel shows

  local panel = game.BaggregatePanel
  local rows, bars = {}, {} -- both from Poor upward
  for _, object in ipairs(created) do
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
      local isMark = object.parent and object.parent.width == 44 and object.height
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

  function game.colorsOf(quality) return bars[quality + 1].tint .. ", " .. rows[quality + 1].border.tint end
  function game.width() return panel.width end
  function game.height() return panel.height end
  function game.croppedHeight() return croppedHeights[panel] end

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
  expectEqual("no room beside the bank", game.place(), ABOVE .. "bag 2")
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
  ["no side has room"] = { ABOVE .. "bag 2", bags = { { 1177, 343 }, { 1177, 609 } }, bank = { 16, 650, 915, 150 } },
  ["bars of 288"] = { ABOVE .. "bag 1", bags = { { 889, 343 } }, bank = { 16, 650, 740, 150 }, bars = 288 },
  ["bars of 720"] = { ABOVE .. "bag 1", bags = { { 457, 343 } }, bank = { 16, 650, 440, 150 }, bars = 720 },
  ["bars of 288, right is saved"] = {
    ABOVE .. "bag 1", side = "right", bags = { { 889, 343 } }, bank = { 16, 650, 740, 150 }, bars = 288,
  },
  ["bars of 720, right is saved"] = {
    ABOVE .. "bag 1", side = "right", bags = { { 457, 343 } }, bank = { 16, 650, 440, 150 }, bars = 720,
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
  game.showInterface(true) -- the bags are laid out before the panel was ever drawn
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
  expectEqual("looks after three layouts in one frame", game.layOut(3), 1)
  expectEqual("looks after one more layout", game.layOut(), 1)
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

print("panel_test: ok")

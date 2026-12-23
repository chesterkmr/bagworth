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

-- An item without a price is still loading.
local RAG = { id = 1, quality = 0, price = 10 }
local CLOTH = { id = 2, quality = 1, price = 13 }
local SWORD = { id = 3, quality = 2, price = 200 }
local GEM = { id = 4, quality = 3, price = 12345678 }
local HEARTHSTONE = { id = 5, quality = 1, hasNoValue = true }

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- Logs in and opens a bag. stacks: a list of { item, count }, all in the backpack.
-- saved: what game.save returned at the last logout.
local function newGame(stacks, saved)
  local game = { color = { r = 1, g = 1, b = 1 } }
  local timers, callbacks, croppedHeights = {}, {}, {}
  local fillMenu -- what UI.lua fills the menu of Filter with
  local afterLayout -- what UI.lua runs after the game has laid out its bag windows

  local created, Own, createFrame = standIns.newFrames(game)
  function Own:UnregisterAllEvents() self.events = {} end
  function Own.GetUnboundedStringWidthForText(_, text) return #text * LETTER_WIDTH end
  function Own:GetUnboundedStringWidth() return #self.text * LETTER_WIDTH end
  function Own:GetWidth() return self.width or 0 end
  function Own:SetHeight(height) self.height = height end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetValue(value) self.value = value end
  function Own:SetStatusBarColor(...) self.tint = table.concat({ ... }, " ") end
  Own.SetVertexColor = Own.SetStatusBarColor
  function Own.SetupMenu(_, fill) fillMenu = fill end
  function Own:ClearAllPoints() self.points = nil end
  function Own:SetPoint(point, relativeTo, relativePoint, x, y)
    self.points = self.points or {}
    self.points[point] = { relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y }
  end

  -- The windows of the game: three bags and the bank. edges: [name] = { left, top, right } while it is open.
  local edges, names = {}, {}
  local function newWindow(name)
    local function get(edge) return function() return edges[name] and edges[name][edge] end end
    local window = strict(name, {
      IsVisible = function() return edges[name] ~= nil end,
      GetID = function() return 0 end,
      GetLeft = get("left"), GetTop = get("top"), GetRight = get("right"),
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
  local function sameValue(_, value) return value end
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, table = table, math = math,
    CreateFrame = createFrame, UIParent = createFrame(), UISpecialFrames = {}, SlashCmdList = {},
    ContainerFrameCombinedBags = newWindow("combined bags"), BankFrame = newWindow("bank"),
    ContainerFrame1 = newWindow("bag 1"), ContainerFrame2 = newWindow("bag 2"), ContainerFrame3 = newWindow("bag 3"),
    NUM_CONTAINER_FRAMES = 3, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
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
      GetScaledValue = sameValue, GetScaledValueWeighted = sameValue, GetFontBaseHeight = function() return 10 end,
    },
    EventRegistry = { RegisterCallback = function(_, event, func) callbacks[event] = func end },
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    GameTooltip = { IsOwned = function() return false end },
    AnchorUtil = { CreateAnchor = doNothing }, DropdownButtonMixin = { Event = {} },
    NORMAL_FONT_COLOR = game.color, DISABLED_FONT_COLOR = game.color,
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = function(copper) return ("%d"):format(copper) end,
    FILTER = "Filter", SELL_PRICE = "Sell Price", RETRIEVING_ITEM_INFO = LOADING,
    hooksecurefunc = function(_, func) afterLayout = func end,

    -- Only for the tracker window
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",
  }
  for quality, name in pairs(QUALITY_NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for name, text in pairs(standIns.texts.English) do globals[name] = text end -- only for the tracker window
  for name, value in pairs(standIns.newHistoryGlobals(createFrame)) do globals[name] = value end
  local environment = strict("_G", globals,
    { BaggregateDB = true, BaggregateCharacterDB = true, SLASH_BAGGREGATE1 = true })
  globals._G = environment

  local ns = {}
  for _, file in ipairs(toc.files) do setfenv(assert(loadfile(file)), environment)("Baggregate", ns) end

  local function fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
    -- The next frame
    local dueTimers = timers
    timers = {}
    for _, timer in ipairs(dueTimers) do timer() end
  end

  globals.BaggregateDB = saved
  fire("ADDON_LOADED", "Baggregate")
  function game.save() return toc.account.BaggregateDB and globals.BaggregateDB or nil end

  -- The player and the game

  function game.openBag(number, left, top)
    edges["bag " .. number] = { left = left, top = top }
    afterLayout()
  end
  function game.closeBag(number)
    edges["bag " .. number] = nil
    afterLayout()
  end
  function game.openBank(right)
    edges.bank = { right = right }
    fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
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
    callbacks["ColorManager.OnColorDataUpdated"]()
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

  function game.colorsOf(quality) return bars[quality + 1].tint .. ", " .. rows[quality + 1].border.tint end
  function game.width() return panel.width end
  function game.height() return panel.height end
  function game.croppedHeight() return croppedHeights[panel] end

  game.openBag(1, 1000, 300)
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
  game.openBank(1000 - ROOM)
  expectEqual("just enough room beside the bank", game.place(), LEFT_OF .. "bag 1")
  game.openBank(1000 - ROOM + 1)
  expectEqual("no room beside the bank", game.place(), ABOVE .. "bag 2")
end

do
  local game = newGame({ { RAG, 5 } })
  game.openBag(1, ROOM, 300)
  expectEqual("just enough room at the edge of the screen", game.place(), LEFT_OF .. "bag 1")
  game.openBag(1, ROOM - 1, 300)
  expectEqual("no room at the edge of the screen", game.place(), ABOVE .. "bag 1")
  game.bagScale = 0.75
  game.openBag(1, ROOM, 300)
  expectEqual("no room beside bags that the game has shrunk", game.place(), ABOVE .. "bag 1")
end

print("panel_test: ok")

-- Run from the repo root: luajit tests/row_test.lua
-- Loads every file of Baggregate.toc with stand-ins for the game's functions, puts price rows together, and looks at
-- their signs, their names, the settings of the row, and what stands where in which letters. Then it opens the game's
-- bags and looks at the real row: where it stands, what lies over the slots while the mouse is on a sign, what follows
-- a change in the bags, and when the row opens, closes and comes to the front. It also drags the row while no bag is
-- open, and clicks the gear and what is in its menu. At the end it opens the page of the row in the game's options
-- beside it. After that everything about two prices, with the addon TradeSkillMaster, which up to there is installed
-- only for the hint of a row without bags. At the very end the mouse points at the second price.
-- Signs, words, letters and pointing are those of build-sheet.md, research.md and design.md of the changes
-- add-highlight-row and add-tsm-prices, and for the second price of name-auction-prices. Places, heights and the plate
-- are those of the same files of the change space-price-row, or worked out from them by hand. The stand-ins stop the
-- test at any global name they do not have, and when the addon writes to a window or a slot of the game, hooks one or
-- creates something in it.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local LETTER_WIDTH = 0.5 -- of its height. So a name of 10 has 5 for each letter, and a sum of 15 has 7.5.
local COMBINED, SEPARATE = 430, 178 -- how wide the bags are

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}
-- The colors that the player has chosen for the rarities
local COLORS = {
  [0] = { 0.6, 0.5, 0.4 }, { 1, 0.9, 0.8 }, { 0.1, 1, 0 }, { 0, 0.4, 1 }, { 0.6, 0.2, 0.9 }, { 1, 0.5, 0 },
}

-- What the game names for the glow of each rarity: Blizzard_Colors/Mainline/ColorConstants.lua:52-61
local GLOWS = {
  [0] = "bags-glow-white", "bags-glow-white", "bags-glow-green", "bags-glow-blue", "bags-glow-purple",
  "bags-glow-orange",
}

-- What lies in the bags, one letter for each slot, "-" for an empty one. count: 1 if left out. bind: 0 if left out
local ITEM_BY_LETTER = {
  s = { name = "Green Sword", quality = 2, class = 2, equipLoc = "INVTYPE_WEAPON", bind = 2, price = 40000 },
  w = { name = "White Sword", quality = 1, class = 2, equipLoc = "INVTYPE_WEAPON", price = 10000 },
  b = { name = "Blue Sword", quality = 3, class = 2, equipLoc = "INVTYPE_WEAPON", bind = 1, isBound = true,
    price = 90000 },
  a = { name = "Epic Plate", quality = 4, class = 4, equipLoc = "INVTYPE_CHEST", bind = 1, isBound = true,
    price = 120000 },
  u = { name = "Healing Potion", quality = 1, class = 0, count = 5, price = 200 },
  c = { name = "Light Leather", quality = 1, class = 7, count = 20, price = 300 },
  d = { name = "Light Leather", quality = 1, class = 7, count = 7, price = 300 },
  l = { name = "Coarse Thread", quality = 1, class = 7, price = 5 },
  o = { name = "Odd Stone", quality = 1, class = 7, price = 76544 }, -- with a Silver Idol 20 gold
  r = { name = "Green Recipe", quality = 2, class = 9, price = 5000 },
  q = { name = "Bear Claw", quality = 1, class = 12, isQuestItem = true, price = 0 },
  f = { name = "Old Draught", quality = 1, class = 0, price = 100 }, -- a quest can have left it, see case.leftover
  k = { name = "Old Key", quality = 1, class = 13, price = 0, hasNoValue = true },
  n = { name = "Small Bag", quality = 1, class = 1, price = 2500 },
  p = { name = "Gray Bone", quality = 0, class = 15, count = 5, price = 10 },
  h = { name = "Hearthstone", quality = 1, class = 15, price = 0, hasNoValue = true },
  g = { name = "Golden Idol", quality = 5, class = 15, price = 12345678 }, -- alone 128 wide: "1,234() 56[] 78<>"
  i = { name = "Silver Idol", quality = 2, class = 15, price = 123456 }, -- 105 wide with coins, 85 with letters
  t = { name = "Strange Token", quality = 8, class = 15, price = 70000 }, -- a rarity that the game does not use today
}
local itemByLink = {} -- also by their number. Items of one name are the same one
for _, item in pairs(ITEM_BY_LETTER) do
  item.link = "link of " .. item.name
  itemByLink[item.link] = itemByLink[item.link] or item
end
do
  local nextID = 101
  for _, item in pairs(ITEM_BY_LETTER) do
    local first = itemByLink[item.link]
    if not first.id then
      first.id, nextID = nextID, nextID + 1
      itemByLink[first.id] = first
    end
    item.id = first.id
  end
end
local WOLVES = 33 -- the quest that can have left the draught

-- The game's bag windows, in the order in which it lays them out: the combined one, the backpack, four bags, the
-- reagent bag and the keyring. By window the bags in it
local ALL_BAGS, REAGENT_BAG, KEYRING = 0, 6, 7
local BAGS_IN = { [ALL_BAGS] = { 0, 1, 2, 3, 4 }, { 0 }, { 1 }, { 2 }, { 3 }, { 4 }, { 5 }, { -1 } }
-- How high each is with 56 slots for the combined one, 16 in every bag and 12 in the keyring. tests/row_layout_test.lua
-- says how that comes about.
local HEIGHTS = { [ALL_BAGS] = 350, 263, 220, 220, 220, 220, 220, 178 }
local HEIGHT_80, HEIGHT_96, HEIGHT_128 = 434, 518, 644 -- of the combined one with more slots
local HEIGHT_8 = 136 -- of a bag with 8 slots
local LINE_OF_SLOTS = 42

local TYPES = {
  "weapon", "armor", "usable", "material", "recipe", "quest", "leftover", "key", "bag", "junk", "other", "boe", "bound",
}
local AT_FIRST = "Weapons, Armor, Consumables, Reagents, Recipes, Quest Items, "
  .. "Poor, Common, Uncommon, Rare, Epic, Legendary"

-- What the player has saved for a row of eleven signs. Above combined bags at 100% twelve stand in two lines. Eleven
-- stand in one, with 430 - 60 - 24 x 11 = 106 for the middle, and so they get a second line for a sum that is wider.
local function withoutPoor() return { [0] = false } end

-- What is written for the first 12 signs from the left to the right, in the order in which they stand in two lines
local function inTwoLines(list, separator)
  local all, sorted = {}, {}
  for text in list:gmatch(separator == ", " and "[^,%s][^,]*" or "%S+") do table.insert(all, text) end
  for index, place in ipairs({ 1, 2, 3, 7, 8, 9, 4, 5, 6, 10, 11, 12 }) do sorted[index] = assert(all[place]) end
  assert(#all == 12, "not 12 signs")
  return table.concat(sorted, separator or " ")
end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function join(...)
  local numbers = { ... }
  for index, number in ipairs(numbers) do numbers[index] = ("%.4g"):format(number) end
  return table.concat(numbers, " ")
end
-- The same with two digits more, for the edges of texts, which need them since coins count
local function joinExactly(...)
  local numbers = { ... }
  for index, number in ipairs(numbers) do numbers[index] = ("%.6g"):format(number) end
  return table.concat(numbers, " ")
end

-- The coins that the client writes into a sum, and what this test says for them
local COINS = { Gold = "()", Silver = "[]", Copper = "<>" }
local function readCoins(text) return (text:gsub("|TInterface\\MoneyFrame\\UI%-(%a+)Icon:0:0:2:0|t", COINS)) end

-- The look of each sign. Sheet, "Parts". The pictures are those of mark-item-types, each number times 1.32.
local PLAIN = "circle 20, 0.29 0.26 0.22; circle 18.5, 0 0 0; "
local LOOKS = {
  weapon = PLAIN .. "Crosshair_Attack_32 13.86 x 13.86 at 0 0, 1 1 1, whole",
  armor = PLAIN .. "Warfronts-BaseMapIcons-Empty-Armory 28.38 x 27.06 at 0 0, 1 1 1, whole",
  usable = PLAIN .. "1450460 13.86 x 13.86 at 0 0, 1 1 1, 0.126 0.0009766 0.0009766 0.126", -- mirrored
  material = PLAIN .. "Mobile-Herbalism 13.2 x 13.2 at 0 0, 1 1 1, whole",
  recipe = PLAIN .. "Crosshair_WorkOrders_32 15.84 x 15.84 at -1.98 0, 1 1 1, whole",
  quest = PLAIN .. "QuestNormal 17.16 x 17.16 at 0 0, 1 1 1, whole",
  key = PLAIN .. "Interface\\Icons\\INV_Misc_Key_14 11.88 x 11.88 at 0 0, 1 1 1, 0.06 0.94 0.06 0.94",
  bag = PLAIN .. "gamepad-radial-icon-bags 17.82 x 18.48 at 0 0, 1 1 1, whole",
  junk = PLAIN .. "bags-junkcoin 19.8 x 17.82 at 0 0, 1 1 1, whole",
  other = PLAIN .. "Crosshair_buy_32 16.5 x 16.5 at -1.32 0, 1 1 1, whole",
  leftover = "circle 20, 0.29 0.26 0.22; circle 18.8, 0.8 0.8 0.8; "
    .. "checkmark-minimal 22.44 x 21.78 at -2.31 -3.96, 0 0 0, whole",
  boe = PLAIN .. "BoE in NumberFontNormal 10 at 0 0, 1 1 1",
  bound = PLAIN .. "communities-icon-lock 11 x 13.75 at 0 0, 1 1 1, whole",
  [0] = "circle 20, 0 0 0; circle 18.8, 0.6 0.5 0.4; circle 13.6, 0 0 0",
  [1] = "circle 20, 0 0 0; circle 18.8, 0.85 0.765 0.68; circle 11.6, 0 0 0", -- times .85
  [2] = "circle 20, 0 0 0; circle 18.8, 0.1 1 0; circle 9.4, 0 0 0",
  [3] = "circle 20, 0 0 0; circle 18.8, 0 0.4 1; circle 7, 0 0 0",
  [4] = "circle 20, 0 0 0; circle 18.8, 0.6 0.2 0.9; circle 4.2, 0 0 0",
  [5] = "circle 20, 0 0 0; circle 18.8, 1 0.5 0",
}

-- Returns the look with every color times the brightness. isPointed: with the light ring below everything else
local function getLook(key, brightness, isPointed)
  local look = (isPointed and "circle 23.6, 1 1 1; circle 20.8, 0 0 0; " or "") .. LOOKS[key]
  return ((look .. ";"):gsub(", ([%d.]+) ([%d.]+) ([%d.]+)([;,])", function(red, green, blue, ending)
    return ", " .. join(red * brightness, green * brightness, blue * brightness) .. ending
  end):sub(1, -2))
end

-- Logs in with closed bags. case, each left out for the usual:
-- saved: BaggregateDB. textSize: the game's. isColorblind: whether the game writes letters in place of coins.
-- texts: texts of the client that differ. classes: [number] = the name of that class of items, none if left out.
-- interface: the scale of the game's interface. The screen is 1365.33 by 768 at 1.
-- bags: [bag] = its letters
-- leftover: whether a quest has left the draught. The game has just loaded the character then.
-- character: BaggregateCharacterDB, which comes with leftover. isReload: whether that was a reload and no login.
-- Of what the client does it is not known in which order: mouseComesLast: in a frame the timers run before the mouse is
-- looked at. leavesAtOnce: what disappears under the mouse is told so. laysOutLate: see game.showInterface.
local function newGame(case)
  case = case or {}
  local game = {
    classQuestions = 0, colors = {}, sounds = {}, chat = {},
    textSize = case.textSize or 1, isColorblind = case.isColorblind,
    bags = case.bags or {}, unknown = {}, -- [number of an item] = true while the game does not know it
    windowHeights = {}, bagScale = 1, barWidth = 0, -- of the bag windows, and of the action bars at the right edge
    tellsHeldEdges = true, laysOutLate = case.laysOutLate,
  }
  local callbacks = {}
  local now = 1000
  local after, callBack = standIns.newAfter(function() return now end)
  local hook, runHooks = standIns.newHooks()
  local signGlobals, _, quests = standIns.newSignGlobals()
  local tsmGlobals, tsm = standIns.newTSMGlobals()
  game.tsm = tsm
  for index, height in pairs(HEIGHTS) do game.windowHeights[index] = height end
  for quality, color in pairs(COLORS) do
    game.colors[quality] = { r = color[1], g = color[2], b = color[3] }
  end

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  local interface = case.interface or 1
  uiParent:SetScale(interface)
  uiParent:SetSize(4096 / 3 / interface, 768 / interface)
  game.edgesOf = standIns.addPlaces(game, Own, uiParent)
  game.createFrame, game.uiParent = createFrame, uiParent
  -- What moves the row while the player drags it is the mouse alone.
  for _, name in ipairs({ "SetPoint", "ClearAllPoints" }) do
    local place = Own[name]
    Own[name] = function(self, ...)
      assert(not self.isMoving, "the addon moves a frame that follows the mouse")
      place(self, ...)
    end
  end
  -- When a drag ends, the client picks the anchor. Here it is the upper right corner.
  local stopMoving = Own.StopMovingOrSizing
  function Own:StopMovingOrSizing()
    assert(self.isMoving, "no drag to end")
    local _, right, top = game.edgesOf(self)
    local _, screenRight, screenTop = game.edgesOf(uiParent)
    local scale = self:GetEffectiveScale()
    stopMoving(self)
    self.points = { TOPRIGHT = {
      relativeTo = uiParent, relativePoint = "TOPRIGHT",
      x = (right - screenRight) / scale, y = (top - screenTop) / scale,
    } }
  end
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  standIns.addLetters(Own, getLineHeight, LETTER_WIDTH)
  local getWidth = Own.GetUnboundedStringWidthForText
  function Own:GetUnboundedStringWidthForText(text) return getWidth(self, readCoins(text)) end -- a coin is two letters
  function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end
  function Own:SetRoundLayoutToNearestPixel(isRounded) self.isRounded = isRounded end
  function Own:UnregisterAllEvents() self.events = {} end
  function Own:EnableMouse() self.takesMouse, self.takesClicks = true, true end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  local createTexture = Own.CreateTexture
  function Own:CreateTexture(_, layer, _, subLevel)
    local texture = createTexture(self)
    texture.layer, texture.subLevel = layer, subLevel or 0
    return texture
  end
  local createText = Own.CreateFontString
  function Own:CreateFontString(name, layer, font)
    local text = createText(self, name, layer, font)
    text.layer, text.subLevel = layer, 0
    return text
  end
  -- The client keeps the coordinates of a picture when it gets another one, unless SetAtlas is told to forget them:
  -- Blizzard_OrderHallUI/Blizzard_OrderHallTalents.lua:930-936
  function Own:SetAtlas(atlas, usesArtSize, _, forgetsCoordinates)
    self.atlas, self.file, self.usesArtSize = atlas, nil, usesArtSize
    if forgetsCoordinates then self.coordinates = nil end
  end
  function Own:SetTexture(file) self.file, self.atlas = file, nil end
  function Own:SetTexCoord(...) self.coordinates = join(...) end
  function Own:SetVertexColor(...) self.tint = join(...) end
  function Own:SetTextColor(...) self.tint = join(...) end

  -- Without a change nothing is told, and it takes no time.
  local setShown = Own.SetShown
  function Own:SetShown(shown)
    if shown ~= self.shown then setShown(self, shown) end
  end

  -- What lies in front of what, as in tests/highlight_test.lua: the game raises a toplevel window when it is shown or
  -- clicked, by a number that no function tells. The combined window is toplevel, and the separate ones hang together
  -- in a frame that is: Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:227, 313
  local raisedAs, raiseCount = {}, 0
  game.raises = 0 -- how often the addon itself has raised the row
  local function raise(window)
    raiseCount = raiseCount + 1
    raisedAs[window] = raiseCount
  end
  local function raiseBag(index) raise(index == ALL_BAGS and "combined bags" or "separate bags") end
  function Own:SetToplevel(isToplevel) self.isToplevel = isToplevel end
  local showOrHide = Own.SetShown
  function Own:SetShown(shown)
    if shown and not self.shown and self.isToplevel then raise(self) end
    showOrHide(self, shown)
  end
  function Own:Raise()
    raise(self)
    if self == game.BaggregatePriceRow then game.raises = game.raises + 1 end
  end

  -- The bag windows and the bank. What the test knows about them is kept outside of them, and they stop it at a written
  -- field and at any call that they do not have. A closed window keeps its place.

  local windows = {}
  local function newWindow(index)
    local owner = { index = index, isOpen = false, buttons = {} }
    local function getEdge(edge) return function() return owner[edge] end end
    function owner.isVisible()
      return owner.isOpen and uiParent:IsShown() and not (game.hasBagAddon and index) or false
    end
    owner.window = standIns.newBagWindow("window " .. tostring(index), {
      IsVisible = owner.isVisible,
      GetID = function() return BAGS_IN[index][1] end,
      GetLeft = getEdge("left"), GetRight = getEdge("right"), GetTop = getEdge("top"), GetBottom = getEdge("bottom"),
      GetEffectiveScale = function() return (owner.scale or 1) * interface end,
      EnumerateValidItems = function()
        assert(owner.isVisible(), "a bag window that is not visible was asked for its buttons")
        return ipairs(owner.buttons)
      end,
    })
    return owner
  end
  for index = ALL_BAGS, KEYRING do windows[index] = newWindow(index) end
  local bank = newWindow()

  local slots = {} -- [item button] = what the test knows about it
  local function newButton(owner, bag, number)
    local button = strict("item button", {
      IsVisible = owner.isVisible, GetFrameLevel = function() return 10 end,
      GetBagID = function() return bag end, GetID = function() return number end,
      GetLeft = function() return 1000 end, GetRight = function() return 1037 end, -- anywhere
      GetTop = function() return 500 end, GetBottom = function() return 463 end,
      GetEffectiveScale = function() return owner.window:GetEffectiveScale() end,
      ItemContextOverlay = strict("ItemContextOverlay", { IsShown = function() return false end }),
    })
    slots[button] = { owner = owner, bag = bag, slot = number }
    return button
  end
  local function fillWindow(owner)
    owner.buttons = {}
    for _, bag in ipairs(BAGS_IN[owner.index]) do
      for number = 1, #(game.bags[bag] or "") do table.insert(owner.buttons, newButton(owner, bag, number)) end
    end
  end

  -- Where the client puts its bag windows: Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:21, 25, 1318, 1380-1410.
  -- The scale it finds itself (1324-1378), here the test gives it. All numbers are in units of the bags.
  local function placeWindows()
    local scale = game.bagScale
    local lowest = 85 / scale
    local free = uiParent.height / scale - lowest
    local right, bottom = (uiParent.width - game.barWidth - 10) / scale, lowest
    local left, before
    for index = ALL_BAGS, KEYRING do
      local owner, height = windows[index], game.windowHeights[index]
      if owner.isOpen then
        if before == ALL_BAGS or before and free < height then -- a new column
          free, right, bottom = uiParent.height / scale - lowest, left - 11, lowest
        end
        left = right - (index == ALL_BAGS and COMBINED or SEPARATE)
        owner.scale, owner.left, owner.right, owner.bottom, owner.top = scale, left, right, bottom, bottom + height
        bottom, free, before = owner.top + 8, free - height, index
      end
    end
  end
  local function layOut()
    placeWindows()
    runHooks("UpdateContainerFrameAnchors")
  end
  local function tell(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end
  local act = {
    hide = function(index) windows[index].isOpen = false end,
    show = function(index)
      fillWindow(windows[index])
      windows[index].isOpen = true
    end,
    raise = raiseBag, isCombined = function(index) return index == ALL_BAGS end, layOut = layOut,
    update = function() tell("BAG_UPDATE", 0) end,
  }

  -- What the game tells of the items

  local function getItem(bag, number)
    assert(game.bags[bag] and number >= 1 and number <= #game.bags[bag], "there is no such slot")
    return ITEM_BY_LETTER[game.bags[bag]:sub(number, number)]
  end
  local function getContainerItemInfo(bag, number)
    local item = getItem(bag, number)
    if not item then return end
    return strict("slotInfo", {
      itemID = item.id, hyperlink = item.link, itemName = item.name, quality = item.quality,
      isBound = item.isBound or false, stackCount = item.count or 1, hasNoValue = item.hasNoValue or false,
    })
  end
  local function getItemInfo(link)
    local item = itemByLink[link]
    if game.unknown[item.id] then return end
    return item.name, link, item.quality, 1, 1, "type", "subtype", 20, "", 1, item.price, item.class, 0, item.bind or 0
  end
  local function getItemCount(itemID) -- the bank is empty here
    local count = 0
    for _, letters in pairs(game.bags) do
      for letter in letters:gmatch("%a") do
        if ITEM_BY_LETTER[letter].id == itemID then count = count + (ITEM_BY_LETTER[letter].count or 1) end
      end
    end
    return count
  end

  -- As Blizzard_SharedXML/FormattingUtil.lua:72 writes it, without the coins of which there are none. Each coin is a
  -- picture in the text, by the strings of the client dump, GlobalStrings/enUS.lua:10330, 19325, 5245. Here it is as
  -- wide as two letters.
  local function getMoneyString(copper, separatesThousands)
    assert(not game.hasError, "an error of the game")
    assert(separatesThousands or copper < 10000000, "a sum without its commas") -- the trackers measure small ones
    -- The game writes silver and copper with %d, and what is left of a larger number may be too large for that.
    assert(copper >= 0 and copper <= 2 ^ 53 and copper % 1 == 0, "a sum at which the game may raise an error")
    local parts = {}
    for index, coin in ipairs({ { 10000, "g", "Gold" }, { 100, "s", "Silver" }, { 1, "c", "Copper" } }) do
      local count = math.floor(copper / coin[1])
      copper = copper % coin[1]
      if count > 0 or index == 3 and #parts == 0 then
        local digits = ("%d"):format(count):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        table.insert(parts, digits .. (game.isColorblind and coin[2]
          or "|TInterface\\MoneyFrame\\UI-" .. coin[3] .. "Icon:0:0:2:0|t"))
      end
    end
    return table.concat(parts, " ")
  end
  local function getItemClassInfo(class)
    if game.isLoading then return standIns.getItemClassInfo(class) end -- for the name of the keys, in Signs.lua
    game.classQuestions = game.classQuestions + 1
    return (case.classes or {})[class]
  end

  local function doNothing() end
  game.colors[1].WrapTextInColorCode = function(_, text) return text end -- because it is NORMAL_FONT_COLOR too
  local tooltipGlobals, tooltip = standIns.newTooltip(game.colors[1])
  local specialFrames, slashCommands = {}, {}
  local menuGlobals, menu = standIns.newMenus(game, createFrame, uiParent)
  game.menu = menu
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    -- Buttons take the mouse by themselves.
    CreateFrame = function(frameType, ...)
      local frame = menuGlobals.CreateFrame(frameType, ...)
      if frameType:find("Button$") then frame:EnableMouse() end
      return frame
    end,
    DropdownButtonMixin = menuGlobals.DropdownButtonMixin, AnchorUtil = menuGlobals.AnchorUtil,
    UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    ContainerFrameCombinedBags = windows[ALL_BAGS].window, BankFrame = bank.window,
    NUM_CONTAINER_FRAMES = KEYRING, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    C_Container = strict("C_Container", {
      GetContainerNumSlots = function(bag) return #(game.bags[bag] or "") end,
      GetContainerItemInfo = getContainerItemInfo,
      GetContainerItemQuestInfo = function(bag, number)
        return { isQuestItem = getItem(bag, number).isQuestItem or false, isActive = false }
      end,
    }),
    C_Item = strict("C_Item", {
      GetItemClassInfo = getItemClassInfo, GetItemInfo = getItemInfo, GetItemCount = getItemCount,
      GetItemInfoInstant = function(link)
        local item = itemByLink[link]
        return item.id, "type", "subtype", item.equipLoc or "", 1, item.class, 0
      end,
      GetItemSpell = doNothing,
    }),
    C_Timer = strict("C_Timer", {
      After = after, NewTicker = function() return { Cancel = doNothing } end, -- only for the trackers
    }),
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    SetCursor = function(name) game.cursor = name end,
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) table.insert(game.chat, text) end,
    }),
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return game.barWidth end }),
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      AddOnRestrictionType = { Combat = 0 }, AddOnEnableState = { None = 0 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      -- The client dump, LuaEnum.lua:4653
      ItemClass = strict("Enum.ItemClass", {
        Consumable = 0, Container = 1, Weapon = 2, Armor = 4, Tradegoods = 7, Recipe = 9, Questitem = 12, Key = 13,
      }),
      ItemBind = { OnEquip = 2, Quest = 4 }, QuestFrequency = { Default = 0 }, TooltipDataType = { Item = 0 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, -- only for the trackers
    }),
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    ColorManager = {
      GetColorDataForItemQuality = function(quality) return game.colors[quality] end,
      GetAtlasDataForNewItemQuality = function(quality) return GLOWS[quality] end,
      GetColorDataForBagItemQuality = function(quality) return game.colors[quality] end, -- only for the options page
    },
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.textSize end }),
    GetFontInfo = getFontInfo,
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func
      end,
      UnregisterCallback = function(_, event, owner) callbacks[event][owner] = nil end,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    CVarCallbackRegistry = {
      RegisterCallback = function(_, name, func, owner)
        callbacks[name] = callbacks[name] or {}
        callbacks[name][owner] = func
      end,
      UnregisterCallback = function(_, name, owner) callbacks[name][owner] = nil end,
    },
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = getMoneyString,
    NORMAL_FONT_COLOR = game.colors[1],
    SELL_PRICE = "Sell Price", ITEM_UNSELLABLE = "No sell price", SEARCH_LOADING_TEXT = "Loading...",
    hooksecurefunc = hook, GetTime = function() return now end,

    -- Only for our other windows
    HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d", RETRIEVING_ITEM_INFO = "Retrieving item information",
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",
    GetServerTime = function() return 1797854400 end, UnitName = function() return "Anna" end,
    GetRealZoneText = function() return "Westfall" end,
  }
  for quality, name in pairs(NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for name, text in pairs(standIns.texts.English) do globals[name] = text end
  for name, value in pairs(standIns.newHistoryGlobals(createFrame, game)) do globals[name] = value end
  for name, value in pairs(standIns.newOptionsGlobals(game, createFrame, uiParent)) do globals[name] = value end
  for name, value in pairs(standIns.newButtonGlobals(game)) do globals[name] = value end
  for name, value in pairs(signGlobals) do globals[name] = value end
  for index = 1, KEYRING do globals["ContainerFrame" .. index] = windows[index].window end
  for name, value in pairs(standIns.newXPGlobals()) do globals[name] = value end
  for name, value in pairs(tsmGlobals) do globals[name] = value end
  for name, value in pairs(tooltipGlobals) do globals[name] = value end
  for name, text in pairs(case.texts or {}) do globals[name] = text end
  local writable = standIns.newWritable(toc)
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  local environment = strict("_G", globals, writable)
  globals._G = environment

  local ns = {}
  game.ns = ns
  standIns.loadFiles(game, toc, environment, ns)
  globals.BaggregateDB = case.saved
  if case.leftover then
    globals.BaggregateCharacterDB = case.character or {
      leftovers = { [ITEM_BY_LETTER.f.id] = { quest = WOLVES, title = "Wolves Across the Border", left = 1 } },
    }
    quests.all[WOLVES], quests.done[WOLVES] = { title = "Wolves Across the Border" }, true
  end
  tell("ADDON_LOADED", "Baggregate")
  game.db = globals.BaggregateDB
  if case.leftover then tell("PLAYER_ENTERING_WORLD", not case.isReload, case.isReload or false) end
  game.fire = tell
  function game.character() return globals.BaggregateCharacterDB end

  -- Puts a row together: measured, laid out, arranged and filled.
  -- items: as for ns.sumUp. options, each left out for the usual: name of the row, width of the bags, size of the row
  -- as a factor, left and right for the numbers of signs
  function game.open(items, options)
    options = options or {}
    local size = options.size or 1
    local row = ns.createPriceRow(uiParent, options.name)
    row:SetScale(size)
    row:SetPoint("TOPLEFT", uiParent, "TOPLEFT", 100, -100)
    game.row, game.summary = row, ns.sumUp(items)
    local need = ns.measurePriceRow(row, game.summary)
    game.widest = need.widest
    local plan = ns.layOutPriceRow({
      width = (options.width or COMBINED) / size, left = options.left or 6, right = options.right or 6,
      widest = need.widest, textSize = ns.scale(1), size = size, prices = need.prices,
    })
    plan.prices, plan.nameWidth, plan.sumWidth = need.prices, need.nameWidth, need.sumWidth
    ns.arrangePriceRow(row, plan)
    ns.fillPriceRow(row, game.summary)
    return row
  end
  -- Points at the sign with that key, at none for nil.
  function game.point(key) ns.fillPriceRow(game.row, game.summary, key) end
  -- Other items, without any new place
  function game.change(items, pointed)
    game.summary = ns.sumUp(items)
    ns.fillPriceRow(game.row, game.summary, pointed)
  end

  -- Everything visible in a frame of ours, from the lowest layer up, and in one layer in the order of its creation.
  -- Stops if two circles or pictures share a layer, because then it is open which of them covers the other.
  local function getParts(frame)
    local layers, parts, places = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }, {}, {}
    for index, object in ipairs(created) do
      if object.parent == frame and object.layer and object.shown then
        table.insert(parts, object)
        places[object] = layers[object.layer] * 1e6 + object.subLevel * 1e5 + index
      end
    end
    table.sort(parts, function(low, high) return places[low] < places[high] end)
    for index = 2, #parts do
      local low, high = parts[index - 1], parts[index]
      assert(low.text or high.text or low.layer ~= high.layer or low.subLevel ~= high.subLevel,
        "it is open which of two pictures covers the other")
    end
    return parts
  end

  -- The edges of a text as the player sees it: left, right, top and bottom on the screen. The client draws a sum
  -- further right than it tells. By the sheet that is 2 for each coin at a height of 15, and the sum gets 1.4 wider,
  -- half of it on each side.
  local function drawnEdgesOf(text)
    local left, right, top, bottom = game.edgesOf(text)
    local _, coins = text.text:gsub("|T", "")
    local factor = coins * getLineHeight(text) / 15 * text:GetEffectiveScale()
    return left + 1.3 * factor, right + 2.7 * factor, top, bottom
  end

  -- What stands in the middle: name and price, with the font of each if asked for, and its alpha if it has one
  function game.read(withFonts)
    local texts = {}
    for _, part in ipairs(getParts(game.row.middle)) do
      if part.text then
        local alpha = part.alpha and part.alpha ~= 1 and " at " .. part.alpha or ""
        table.insert(texts, readCoins(part.text) .. (withFonts and " in " .. part.font or "") .. alpha)
      end
    end
    return table.concat(texts, " | ")
  end
  -- Of name and price: how high the letters are, and how far the middle of the line is from the upper edge of the row.
  -- Stops if a text is not in the middle of the middle or reaches beyond it.
  function game.heights()
    local row, texts = game.row, {}
    local left, right, top, bottom = game.edgesOf(row.middle)
    local _, _, rowTop = game.edgesOf(row)
    local size = row:GetEffectiveScale()
    for _, part in ipairs(getParts(row.middle)) do
      if part.text then
        local partLeft, partRight, partTop, partBottom = drawnEdgesOf(part)
        assert(math.abs(partLeft + partRight - left - right) < 1e-6, "a text is not in the middle: " .. part.text)
        assert(partLeft > left - 0.01 and partRight < right + 0.01, "a text reaches beyond the middle: " .. part.text)
        assert(partTop <= top and partBottom >= bottom, "a text is higher than the middle: " .. part.text)
        table.insert(texts, join(getLineHeight(part), (rowTop - (partTop + partBottom) / 2) / size))
      end
    end
    return table.concat(texts, ", ")
  end
  -- Each text in the middle: what it says, how high its letters are, its left and right edge as the player sees them,
  -- the middle of its line, and its alpha if it has one. From the upper left corner of the row and in its units. Stops
  -- if a text has a color other than that of its font, hangs by more than one point or reaches beyond the middle, or if
  -- two of them overlap.
  function game.texts()
    local row, texts, places = game.row, {}, {}
    local rowLeft, _, rowTop = game.edgesOf(row)
    local left, right, top, bottom = game.edgesOf(row.middle)
    local size = row:GetEffectiveScale()
    for _, part in ipairs(getParts(row.middle)) do
      if part.text then
        local place = { drawnEdgesOf(part) }
        assert(not part.tint, "a text has a color of its own: " .. part.text)
        assert(not next(part.points, (next(part.points))), "a text hangs by two points: " .. part.text)
        assert(place[1] > left - 0.01 and place[2] < right + 0.01 and place[3] < top + 0.01
          and place[4] > bottom - 0.01, "a text reaches beyond the middle: " .. part.text)
        for _, other in ipairs(places) do
          assert(place[1] >= other[2] or place[2] <= other[1] or place[3] <= other[4] or place[4] >= other[3],
            "two texts overlap: " .. part.text)
        end
        table.insert(places, place)
        table.insert(texts, ("%s %s, %s to %s, line %s%s"):format(readCoins(part.text),
          joinExactly((getLineHeight(part))),
          joinExactly((place[1] - rowLeft) / size), joinExactly((place[2] - rowLeft) / size),
          joinExactly((rowTop - (place[3] + place[4]) / 2) / size),
          part.alpha and part.alpha ~= 1 and ", at " .. part.alpha or ""))
      end
    end
    return table.concat(texts, " | ")
  end
  -- Of two prices: first the left edge of their names and the right edge of what stands behind them as the player sees
  -- it, from the left edge of the row and in its units. Then how high the letters of the names and of both sums are,
  -- "-" for a word. Nothing without names. Stops if the two lines are not in line.
  function game.columns()
    local row, columns, letters = game.row, nil, {}
    local rowLeft, size = game.edgesOf(row), row:GetEffectiveScale()
    for index, price in ipairs(row.prices) do
      if not price.name:IsVisible() then return end
      local text = price.sum:IsVisible() and price.sum or price.word
      local left, _, right = game.edgesOf(price.name), drawnEdgesOf(text)
      local line = joinExactly((left - rowLeft) / size, (right - rowLeft) / size)
      expectEqual("the edges of the second line", line, columns or line)
      expectEqual("the letters of the second name", joinExactly((getLineHeight(price.name))),
        letters[1] or joinExactly((getLineHeight(price.name))))
      columns, letters[1] = line, joinExactly((getLineHeight(price.name)))
      letters[index + 1] = text == price.sum and joinExactly((getLineHeight(text))) or "-"
    end
    return columns, table.concat(letters, " ")
  end
  -- How much of the middle is free on each side of the price as the player sees it
  function game.free()
    local parts = getParts(game.row.middle)
    local left, right = drawnEdgesOf(parts[#parts])
    local free = (game.row.middle:GetWidth() - (right - left) / game.row:GetEffectiveScale()) / 2
    return math.abs(free) < 1e-6 and "0" or join(free)
  end

  -- The plate: each of its pictures from the lowest up, with its level, its color, and its place from the upper left
  -- corner of the row as left, top, width and height. Stops if one of them is not a flat one, or if anything lies
  -- behind the price.
  function game.plate()
    local pictures = {}
    for _, part in ipairs(getParts(game.row)) do
      if part.layer == "BACKGROUND" then
        assert(not (part.atlas or part.file or part.tint or part.alpha), "a picture of the plate is no flat one")
        assert(part.isRounded, "a picture of the plate is not rounded to pixels")
        table.insert(pictures, ("%d: %s: %s"):format(part.subLevel, part.color, game.place(part)))
      end
    end
    for _, part in ipairs(getParts(game.row.middle)) do assert(part.text, "a picture lies behind the price") end
    return table.concat(pictures, ", ")
  end
  -- The outermost edges of the plate on the screen, in units of the interface: left, right, top and bottom
  function game.plateEdges()
    local left, right, top, bottom = math.huge, -math.huge, -math.huge, math.huge
    for _, part in ipairs(getParts(game.row)) do
      if part.layer == "BACKGROUND" then
        local partLeft, partRight, partTop, partBottom = game.edgesOf(part)
        left, right = math.min(left, partLeft), math.max(right, partRight)
        top, bottom = math.max(top, partTop), math.min(bottom, partBottom)
      end
    end
    return left / interface, right / interface, top / interface, bottom / interface
  end

  -- Each visible part of a sign, from the lowest up. Stops at a part that is not in the sign.
  function game.describe(sign)
    local lines = {}
    for index, part in ipairs(getParts(sign)) do
      local place = part.points.CENTER
      assert(place.relativeTo == sign and place.relativePoint == "CENTER" and not next(part.points, "CENTER")
        and next(part.points) == "CENTER", "a part of a sign hangs on something else")
      assert(not (part.alpha or part.usesArtSize or part.takesMouse), "a part of a sign has a look of its own")
      if part.text then
        lines[index] = ("%s in %s %s at %s, %s"):format(part.text, part.font, join((getLineHeight(part))),
          join(place.x, place.y), part.tint)
      elseif part.file == "Interface\\CharacterFrame\\TempPortraitAlphaMask" then
        assert(part.width == part.height and join(place.x, place.y) == "0 0", "a circle that is not round")
        lines[index] = ("circle %s, %s"):format(join(part.width), part.tint or "1 1 1")
      else
        lines[index] = ("%s %s x %s at %s, %s, %s"):format(part.atlas or part.file, join(part.width),
          join(part.height), join(place.x, place.y), part.tint, part.coordinates or "whole")
      end
    end
    return table.concat(lines, "; ")
  end

  -- The signs in sight from left to right and from the top down, as { key, sign }
  function game.getSigns()
    local signs = {}
    for key, sign in pairs(game.row.signs) do
      if sign:IsVisible() then table.insert(signs, { key = key, sign = sign }) end
    end
    table.sort(signs, function(one, other)
      local distance = one.sign:GetTop() - other.sign:GetTop()
      if math.abs(distance) > 0.01 then return distance > 0 end
      return one.sign:GetLeft() < other.sign:GetLeft()
    end)
    return signs
  end
  function game.names()
    local names = {}
    for index, sign in ipairs(game.getSigns()) do names[index] = ns.getSignName(sign.key) end
    return table.concat(names, ", ")
  end
  -- How bright each is, with a mark on the one that has the light ring. Stops unless every part of a sign has the same
  -- brightness, and if a sign has an alpha: its ring would shine through the hole.
  function game.brightness()
    for key, sign in pairs(game.row.signs) do
      expectEqual("alpha of the sign of " .. key, sign.alpha or 1, 1)
    end
    local values = {}
    for index, entry in ipairs(game.getSigns()) do
      local look = game.describe(entry.sign)
      for _, brightness in ipairs({ 1, 0.6, 0.38, 0.28, 0.16 }) do
        if look == getLook(entry.key, brightness) then values[index] = join(brightness) end
        if look == getLook(entry.key, brightness, true) then values[index] = "o" .. join(brightness) end
      end
      assert(values[index], ("the sign of %s has another look: %s"):format(entry.key, look))
    end
    return table.concat(values, " ")
  end
  -- Left, top, width and height of a part, from the upper left corner of the row and in its units
  function game.place(part)
    local size = game.row:GetEffectiveScale()
    local rowLeft, _, rowTop = game.edgesOf(game.row)
    local left, right, top, bottom = game.edgesOf(part)
    return join((left - rowLeft) / size, (rowTop - top) / size, (right - left) / size, (top - bottom) / size)
  end
  -- What is part of the row: the row itself, its frames, pictures and texts
  function game.getOwn()
    local isOwn, own = { [game.row] = true }, { game.row }
    for _, object in ipairs(created) do
      if object.parent and isOwn[object.parent] then
        isOwn[object] = true
        table.insert(own, object)
      end
    end
    return own
  end

  -- The real row, which the login has started. From here on game.row is this one.
  function game.useRealRow()
    game.row = ns.priceRow
    return game
  end

  -- The mouse. It rests above the screen until a test moves it.

  local mouse = { x = 0, y = 768 + 1 } -- from the lower left corner of the screen
  local function isMouseIn(frame)
    local left, right, top, bottom = game.edgesOf(frame)
    return left ~= nil and mouse.x >= left and mouse.x <= right and mouse.y <= top and mouse.y >= bottom
  end
  function Own:IsMouseOver() return isMouseIn(self) end -- also below another window, and while it is hidden
  function Own:IsMouseMotionFocus() return self == mouse.focus end
  -- The frame of ours on top at that place, nil if there is none, or if another window lies over it. Whether a frame
  -- takes the mouse says its field with this name. What was created last lies on top.
  local function findOnTop(field)
    local found
    for index = 1, game.isCovered and 0 or #created do
      local frame = created[index]
      if frame[field] and frame:IsVisible() and isMouseIn(frame) then found = frame end
    end
    return found
  end
  local function run(frame, script)
    if frame and frame.scripts[script] then frame.scripts[script](frame) end
  end
  -- Gives the mouse to what lies under it by now. In one go the game tells the frame before that the mouse has left it,
  -- and the next one that it has come.
  local function lookAtMouse()
    local before, focus = mouse.focus, findOnTop("takesMouse")
    if focus == before then return end
    mouse.focus = focus
    run(before, "OnLeave")
    run(focus, "OnEnter")
  end
  local setShownAndRaise = Own.SetShown
  function Own:SetShown(shown)
    setShownAndRaise(self, shown)
    local focus = mouse.focus
    if focus and not focus:IsVisible() then
      mouse.focus = nil
      if case.leavesAtOnce then run(focus, "OnLeave") end
    end
  end
  function game.nextFrame()
    menu.update()
    if not case.mouseComesLast then lookAtMouse() end
    local count = callBack()
    if case.mouseComesLast then lookAtMouse() end
    return count
  end
  function game.pass(seconds)
    for _ = 1, seconds do
      now = now + 1
      for _ = 1, 2 do game.nextFrame() end -- what happens in the first can ask for a redraw
    end
  end

  function game.wait(seconds) -- also a part of a second, and then one frame
    now = now + seconds
    game.nextFrame()
  end

  -- x, y: on the screen. The next frame has not begun afterwards. A dragged row goes with the mouse.
  function game.moveMouse(x, y)
    local row = game.row
    if row.isMoving then
      local scale = row:GetEffectiveScale()
      row.points = { BOTTOMLEFT = {
        relativeTo = uiParent, relativePoint = "BOTTOMLEFT",
        x = (x - game.grabbed.x) / scale, y = (y - game.grabbed.y) / scale,
      } }
    end
    mouse.x, mouse.y = x, y
    lookAtMouse()
  end
  -- To the middle of a frame. right, up: how far from there, in units of the row
  function game.moveTo(frame, right, up)
    assert(frame:IsVisible(), "the mouse cannot point at something hidden")
    local left, rightEdge, top, bottom = game.edgesOf(frame)
    local scale = game.row:GetEffectiveScale()
    game.moveMouse((left + rightEdge) / 2 + (right or 0) * scale, (top + bottom) / 2 + (up or 0) * scale)
  end
  function game.pointAt(key, right, up) game.moveTo(game.row.signs[key], right, up) end
  function game.pointAway() game.moveMouse(0, 768 + 1) end
  function game.cover(isCovered) -- by another window
    game.isCovered = isCovered
    lookAtMouse()
  end
  -- Clicks where the mouse is. Returns what has got the click: "row", "sign", "grip" for the part that the row is
  -- dragged by, "gear", or "world" for what lies behind. press and release are its two halves, and game.pressed is what
  -- the mouse went down on. A button only hears of what it asked for, and one with a menu only of the left button:
  -- Blizzard_Menu/DropdownButton.lua:81
  function game.press(button)
    local frame = findOnTop("takesClicks")
    game.pressed = frame
    if menu.isOpen() and not (frame and frame.pressByGame) then menu.close() end -- Menu.lua:2007-2020
    local hears = frame and (not frame.pressByGame or button == "LeftButton")
    if hears and frame.pressByGame then frame.pressByGame() end
    if hears and frame.scripts.OnMouseDown then frame.scripts.OnMouseDown(frame, button) end
  end
  function game.release(button)
    local frame = game.pressed
    game.pressed = nil
    if not frame or frame.pressByGame and button ~= "LeftButton" then return end
    if frame.scripts.OnMouseUp then frame.scripts.OnMouseUp(frame, button) end
    local hears = not frame.clicks or frame.clicks:find(button .. "Up", 1, true)
    if hears and frame == findOnTop("takesClicks") and frame.scripts.OnClick then
      frame.scripts.OnClick(frame, button)
    end
  end
  function game.click(button)
    game.press(button)
    local frame = game.pressed
    game.release(button)
    for _, sign in pairs(game.row.signs) do
      if frame == sign then return "sign" end
    end
    if frame == nil then return "world" end
    return ({ [game.row] = "row", [game.row.gear] = "gear", [game.grip()] = "grip" })[frame] or "something else"
  end

  -- Dragging. What the player takes the row by is what lies under the mouse, if it can be dragged at all.
  function game.grip()
    local found
    for _, object in ipairs(created) do
      if object.dragButton and object.parent == game.row then
        assert(not found, "the row can be dragged by two of its parts")
        found = object
      end
    end
    return found
  end
  function game.pickUp() -- returns whether the row follows the mouse now
    local frame = findOnTop("takesClicks")
    if not frame or frame.dragButton ~= "LeftButton" or not frame.scripts.OnDragStart then return false end
    game.press("LeftButton")
    local left, _, _, bottom = game.edgesOf(game.row)
    game.grabbed = { x = mouse.x - left, y = mouse.y - bottom }
    frame.scripts.OnDragStart(frame, "LeftButton")
    return game.row.isMoving or false
  end
  -- left, bottom: where the mouse carries the lower left corner of the row to, in units of the interface. It may be
  -- beyond the screen, on which the client holds the row.
  function game.carry(left, bottom)
    game.moveMouse(left * interface + game.grabbed.x, bottom * interface + game.grabbed.y)
  end
  function game.letGo() -- the game may still tell a part that was hidden meanwhile
    local frame = game.pressed
    if frame then frame.scripts.OnDragStop(frame) end
    game.pressed = nil
    lookAtMouse()
  end
  function game.drag(left, bottom)
    game.moveTo(game.row.middle)
    expectEqual("the row can be dragged", game.pickUp(), true)
    game.carry(left, bottom)
    game.letGo()
  end
  -- What is saved, such as "300 200", nil without a place
  function game.savedPlace()
    local saved = game.db.panelPlace
    return saved and join(saved.left, saved.bottom)
  end
  game.readTooltip, game.updateTooltip = tooltip.read, tooltip.update
  function game.countTooltips() return tooltip.takenCount end -- how often the addon has taken it
  -- How large the client makes the tooltips from now on, by its own fonts and line breaks
  function game.sizeTooltip(width, height) tooltip.width, tooltip.height = width, height end
  -- Whether the tooltip lies "over" the row with its plate or "beside" it, with the interface at 100%. Stops if a part
  -- of it is not on the screen.
  function game.lookAtTooltip()
    local left, right, top, bottom = tooltip.see(game.edgesOf, uiParent)
    assert(left >= 0 and bottom >= 0 and right <= uiParent.width and top <= uiParent.height - 25,
      "a part of the tooltip is not on the screen")
    local rowLeft, rowRight, rowTop, rowBottom = game.plateEdges()
    return left < rowRight and right > rowLeft and bottom < rowTop and top > rowBottom and "over" or "beside"
  end

  -- Pointing at the second price. The part of the real row that answers to it beside open bags, by what it takes: the
  -- mouse, but no clicks. Only a sign does that too.
  local auctionArea
  function game.auctionArea()
    if auctionArea then return auctionArea end
    for _, object in ipairs(created) do
      if object.parent == ns.priceRow and object.takesMouse and not (object.takesClicks or object.rim) then
        assert(not auctionArea, "two parts of the row answer to pointing at the second price")
        auctionArea = object
      end
    end
    return assert(auctionArea, "nothing answers to pointing at the second price")
  end
  -- The light strip behind that line, nil while it is not in sight. Stops unless it lies below its letters and above
  -- the plate.
  local function findStrip()
    local strip
    for _, object in ipairs(created) do
      if object.parent == game.auctionArea() and object:IsVisible() then strip = object end
    end
    if not strip then return end
    expectEqual("brightness of the strip", strip.alpha, 0.2)
    assert(strip:GetFrameLevel() > ns.priceRow:GetFrameLevel(), "the plate can hide the strip")
    assert(strip:GetFrameLevel() < ns.priceRow.middle:GetFrameLevel(), "the strip can hide the letters")
    return strip
  end
  -- Its place as game.place says it, "" while it is not in sight
  function game.strip()
    local strip = findStrip()
    return strip and game.place(strip) or ""
  end
  -- How much is free around the strip in units of the row: to the ring of the nearest sign, "-" without any, and to the
  -- line of the plate beside it and below it
  function game.stripRoom()
    local function measure(part)
      local size = ns.priceRow:GetEffectiveScale()
      local rowLeft, _, rowTop = game.edgesOf(ns.priceRow)
      local partLeft, partRight, partTop, partBottom = game.edgesOf(part)
      return (partLeft - rowLeft) / size, (rowTop - partTop) / size, (partRight - partLeft) / size,
        (partTop - partBottom) / size
    end
    local left, top, width, height = measure(assert(findStrip(), "there is no strip"))
    local nearest = math.huge
    for _, entry in ipairs(game.getSigns()) do
      local signLeft, signTop, signSize = measure(entry.sign)
      local x, y = signLeft + signSize / 2, signTop + signSize / 2
      local across, down = math.max(left - x, x - left - width, 0), math.max(top - y, y - top - height, 0)
      nearest = math.min(nearest, math.sqrt(across * across + down * down) - 10) -- the ring is 20 wide
    end
    return (nearest == math.huge and "-" or join(nearest)) .. ", "
      .. join(math.min(left, ns.priceRow:GetWidth() - left - width), ns.priceRow:GetHeight() - top - height)
  end
  -- To the middle of the line with the second price. right, up: how far from there, in units of the row
  function game.pointAtAuction(right, up)
    local price = game.row.prices[2]
    assert(price.name:IsVisible(), "there is no second price")
    local left, rightEdge = game.edgesOf(game.row.middle)
    local _, _, top, bottom = game.edgesOf(price.name)
    local scale = game.row:GetEffectiveScale()
    game.moveMouse((left + rightEdge) / 2 + (right or 0) * scale, (top + bottom) / 2 + (up or 0) * scale)
  end

  -- The player and the bags

  -- Closes and opens windows in one go, by their numbers. The next frame has not begun afterwards. isByEvents: as for
  -- standIns.reopenBags
  function game.reopen(closed, opened, isByEvents) standIns.reopenBags(act, closed, opened, isByEvents) end
  function game.openBags(...)
    game.reopen({}, { ... })
    game.nextFrame()
    return game
  end
  function game.closeBags(...)
    game.reopen({ ... }, {})
    game.nextFrame()
  end
  function game.layOut() -- because a window gets another size, or the bank has opened with closed bags
    layOut()
    if game.otherAddon then game.otherAddon() end
    return game.nextFrame()
  end
  function game.move(index, left, bottom) -- what another addon does with a window. It tells nobody.
    local owner = windows[index]
    local width, height = owner.right - owner.left, owner.top - owner.bottom
    owner.left, owner.right, owner.bottom, owner.top = left, left + width, bottom, bottom + height
  end
  function game.putBank(left, right, top, bottom) -- does not tell the addon anything. Nothing closes it.
    bank.isOpen, bank.left, bank.right, bank.top, bank.bottom = left ~= nil, left, right, top, bottom
  end
  function game.meet() -- a banker, a vendor or a mailbox
    tell("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
    game.nextFrame()
  end
  function game.openBank(...)
    game.putBank(...)
    game.meet()
  end
  -- Changes what is in the bags, all with one event for each bag. The windows keep their slots.
  function game.setBags(changed, isSameFrame)
    for bag, letters in pairs(changed) do
      assert(#letters == #(game.bags[bag] or letters), "a bag gets another size")
      game.bags[bag] = letters
    end
    for bag in pairs(changed) do tell("BAG_UPDATE", bag) end
    if not isSameFrame then game.nextFrame() end
  end
  -- The game knows the items with these letters no more, or has tried to load them.
  function game.forget(letters)
    for letter in letters:gmatch("%a") do game.unknown[ITEM_BY_LETTER[letter].id] = true end
  end
  function game.load(letter, success)
    game.unknown[ITEM_BY_LETTER[letter].id] = not success or nil
    tell("GET_ITEM_INFO_RECEIVED", ITEM_BY_LETTER[letter].id, success)
    game.nextFrame()
  end

  local trigger = standIns.newTrigger(callbacks)
  function game.changeColor(quality, r, g, b)
    game.colors[quality] = { r = r, g = g, b = b }
    trigger(nil, "ColorManager.OnColorDataUpdated")
    game.nextFrame()
  end
  function game.setTextSize(textSize) -- in the game's options
    game.textSize = textSize
    trigger(nil, "TextSizeManager.OnTextScaleUpdated", textSize)
  end
  function game.choose(textSize) -- ours, on the options page. nil for the game's
    game.db.textSize = textSize
    ns.applyTextSize()
  end
  function game.setColorblind(isOn)
    game.isColorblind = isOn
    trigger(nil, "colorblindMode")
  end

  -- Each open bag window lays out the bags when it disappears with the interface. When the interface comes back, only
  -- the combined one does: ContainerFrame.lua:808, 811-838, 2860. Whether that comes before or after the scripts of our
  -- row is not known, so a test can choose with laysOutLate.
  for isLate, frame in pairs({ [false] = uiParent, [true] = createFrame("Frame", nil, uiParent) }) do
    local function isTurn() return isLate == (game.laysOutLate or false) end
    frame:SetScript("OnShow", function()
      if frame == uiParent then trigger(nil, "UI.TopLevelParentShown") end -- Blizzard_UIParent/UIParent.lua:5-7
      if isTurn() and windows[ALL_BAGS].isOpen then layOut() end
    end)
    frame:SetScript("OnHide", function()
      for index = ALL_BAGS, KEYRING do
        if isTurn() and windows[index].isOpen then layOut() end
      end
    end)
  end
  function game.showInterface(shown, isSameFrame)
    uiParent:SetShown(shown)
    if not isSameFrame then game.nextFrame() end
  end
  function game.closeUnseen(index) windows[index].isOpen = false end -- while the interface is hidden, without a layout

  function game.type(text) slashCommands.BAGGREGATE(text) end
  function game.typeCommand() game.type("") end
  function game.clickEntry(button) environment[toc.entry.click]("Baggregate", button) end -- at the minimap
  -- The game closes its bags first and then what is in UISpecialFrames:
  -- Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1174-1194
  function game.escape()
    local open = {}
    for index = ALL_BAGS, KEYRING do
      if windows[index].isOpen then table.insert(open, index) end
    end
    game.reopen(open, {})
    for _, name in ipairs(specialFrames) do game[name]:Hide() end
    game.nextFrame()
  end
  function game.countEscapes()
    local count = 0
    for _, name in ipairs(specialFrames) do count = count + (name == "BaggregatePriceRow" and 1 or 0) end
    return count
  end

  -- What the player sees

  -- What lies over the slots of the open windows, as "bag:slots": "." for a dark slot, the letter of the item for one
  -- that stands out, "_" for nothing. A glow has to have the color of its own item.
  function game.look()
    local looks = {}
    for _, overlay in ipairs(created) do
      local slot = overlay.glow and slots[overlay.covers]
      if slot and overlay:IsVisible() then
        assert(overlay.parent == slot.owner.window and not looks[overlay.covers], "an overlay is not where it belongs")
        local look = "."
        if not overlay.dark.shown then
          look = game.bags[slot.bag]:sub(slot.slot, slot.slot)
          expectEqual("glow of " .. look, overlay.glow.atlas, GLOWS[ITEM_BY_LETTER[look].quality] or "bags-glow-white")
        end
        looks[overlay.covers] = look
      end
    end
    local texts, lastBag = {}, nil
    for index = ALL_BAGS, KEYRING do
      for _, button in ipairs(windows[index].isOpen and windows[index].buttons or {}) do
        local bag = slots[button].bag
        if bag ~= lastBag then table.insert(texts, (lastBag and " " or "") .. bag .. ":") end
        lastBag = bag
        table.insert(texts, looks[button] or "_")
      end
    end
    return table.concat(texts)
  end
  -- The letters of all items that stand out
  function game.lit() return (game.look():gsub("[%d:%s%._-]", "")) end
  -- How many overlays are shown, also in windows that are closed: they would come back with them.
  function game.countOverlays()
    local count = 0
    for _, overlay in ipairs(created) do
      if overlay.glow and slots[overlay.covers] and overlay.shown then count = count + 1 end
    end
    return count
  end

  -- Of the row on the screen, in units of the interface: left, bottom, width, height
  function game.where()
    local left, right, top, bottom = game.edgesOf(game.row)
    return { left / interface, bottom / interface, (right - left) / interface, (top - bottom) / interface }
  end
  -- What the row hangs on, such as "BOTTOMLEFT of 0 at TOPLEFT 0 12"
  function game.anchor()
    local point, anchor = next(game.row.points)
    assert(not next(game.row.points, point), "the row hangs on more than one point")
    local name = anchor.relativeTo == uiParent and "the screen" or nil
    for index = ALL_BAGS, KEYRING do
      if windows[index].window == anchor.relativeTo then name = index end
    end
    return ("%s of %s at %s %s"):format(point, name, anchor.relativePoint, join(anchor.x, anchor.y))
  end
  -- Where every sign in sight stands, on the screen, and how high the row is
  function game.places()
    local places = { join(game.row:GetHeight()) }
    for _, entry in ipairs(game.getSigns()) do
      table.insert(places, entry.key .. " " .. join(game.edgesOf(entry.sign)))
    end
    return table.concat(places, ", ")
  end
  -- In how many lines the signs stand, and whether beside the price or below it
  function game.form()
    local lines, last = 0, nil
    for _, entry in ipairs(game.getSigns()) do
      local _, _, top = game.edgesOf(entry.sign)
      if not last or last - top > 0.01 then lines, last = lines + 1, top end
    end
    local _, _, rowTop = game.edgesOf(game.row)
    local _, _, middleTop = game.edgesOf(game.row.middle)
    return lines .. (rowTop - middleTop > 0.01 and " below" or " beside")
  end

  -- The page of the row in the options

  -- Runs one of the functions of this test that look at the row, but lets it look at the preview.
  function game.inPreview(look)
    for _, object in ipairs(created) do
      if object.prices and object ~= ns.priceRow then game.row = object end
    end
    assert(game.row ~= ns.priceRow and game.row:IsVisible(), "there is no preview in sight")
    local result = look()
    game.row = ns.priceRow
    return result
  end
  -- The box with this name beside it, and its sign
  function game.findBox(name)
    for _, text in ipairs(created) do
      local box = text.text == name and text.parent
      if box and box.template == "SettingsCheckboxTemplate" and box.parent == game.options.rowPage then
        for _, sign in ipairs(created) do
          if sign.rim and sign.parent == box then return box, sign end
        end
      end
    end
    error("there is no box for " .. name)
  end
  -- Clicks the box in the row of the page with this label.
  function game.clickSwitch(label)
    for _, box in ipairs(created) do
      local text = box.template == "SettingsCheckboxTemplate" and box.parent.label
      -- The other page has a switch with the same label.
      if text and text.text == label and box.parent.parent == game.options.rowPage then return box:Click() end
    end
    error("there is no switch " .. label)
  end
  function game.chooseSize(text)
    for _, list in ipairs(created) do
      if list.template == "SettingsDropdownWithButtonsTemplate" and list.parent.parent == game.options.rowPage then
        return list.choose(text)
      end
    end
  end
  function game.isHeard(event) -- by any frame of the addon
    for _, frame in ipairs(created) do
      if frame.events[event] then return true end
    end
    return false
  end

  -- The tooltip: its text, "" without one, then which of its edges is in line with the row, and how far it is above or
  -- below it
  function game.hint()
    if tooltip.read() == "" or tooltip.owner == "someone else" then return tooltip.read() end
    assert(game.row.signs[game.pointed()] == tooltip.owner, "the tooltip belongs to another sign")
    assert(tooltip.relativeTo == game.row, "the tooltip hangs on something else than the row")
    local point, relativePoint, x, y, text = tooltip.read():match("^(%u+) at (%u+) (%S+) (%S+) (.+)$")
    local isAbove, edge = point:find("^BOTTOM") ~= nil, point:find("RIGHT") and "right" or "left"
    expectEqual("the corner of the row", relativePoint, (isAbove and "TOP" or "BOTTOM") .. edge:upper())
    expectEqual("the edge that is in line", x, "0")
    -- With one line it is about 34 high, and the client keeps it 25 below the upper edge of the screen:
    -- Blizzard_SharedXML/SharedTooltipTemplates.lua:14
    local _, _, top = game.edgesOf(game.row)
    assert(not isAbove or top + (y + 34 + 25) * interface <= 768, "the client pushes the tooltip onto the row")
    return ("%s | %s %s %g"):format(text, edge, isAbove and "above" or "below", isAbove and y or -y)
  end
  game.takeTooltip = tooltip.take
  -- What the addon writes into the tooltip while the player points at a slot
  function game.explain(bag, slot) return tooltip.showItem("GetBagItem", bag, slot) end
  -- All texts in sight in one of our other windows, one in each line
  function game.readWindow(window)
    local function isIn(object) -- the parent of some is a window of the game, which has no such field
      return object == window or object ~= nil and isIn(rawget(object, "parent"))
    end
    local texts = {}
    for _, object in ipairs(created) do
      if object.text and object.text ~= "" and object:IsVisible() and isIn(object) then
        table.insert(texts, readCoins(object.text))
      end
    end
    return table.concat(texts, "\n")
  end
  -- The key of the sign with the light ring, nil for none
  function game.pointed()
    local found
    for key, sign in pairs(game.row.signs) do
      if sign.light:IsVisible() then
        assert(not found and sign.lightHole:IsVisible(), "two signs with a light ring, or half of one")
        found = key
      end
    end
    return found
  end

  -- Row, bags and another window, as far as they are open, from the front to the back
  function game.openAnotherWindow() raise("window") end
  function game.clickBag(index) raiseBag(index) end
  -- The coin in the title bar of the combined window or of the backpack
  function game.findCoin(index)
    for _, object in ipairs(created) do
      if object.parent == windows[index].window and object.frameType == "Button" then return object end
    end
  end
  function game.clickCoin(index)
    raiseBag(index)
    local coin = game.findCoin(index)
    coin.scripts.OnClick(coin, "LeftButton", false)
  end
  function game.stack()
    local texts = { window = "window", [ns.priceRow] = ns.priceRow:IsVisible() and "row" or nil }
    for index = ALL_BAGS, KEYRING do
      if windows[index].isOpen then texts[index == ALL_BAGS and "combined bags" or "separate bags"] = "bags" end
    end
    local open, stack = {}, {}
    for window in pairs(raisedAs) do
      if texts[window] then table.insert(open, window) end
    end
    table.sort(open, function(front, back) return raisedAs[front] > raisedAs[back] end)
    for index, window in ipairs(open) do stack[index] = texts[window] end
    return table.concat(stack, " ")
  end
  return game
end

-- The stand-ins: a frame of ours at a scale of its own

do
  local game = newGame()
  local function expectEdges(name, frame, screen, own)
    expectEqual(name .. ", on the screen", join(game.edgesOf(frame)), screen)
    expectEqual(name .. ", in units of its own",
      join(frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()), own)
  end
  local function newFrame(parent, scale, width, height, ...)
    local frame = game.createFrame("Frame", nil, parent)
    frame:SetScale(scale)
    frame:SetSize(width, height)
    frame:SetPoint(...)
    return frame
  end
  local frame = newFrame(game.uiParent, 0.8, 100, 50, "BOTTOMLEFT", game.uiParent, "BOTTOMLEFT", 10, 20)
  expectEdges("a frame at .8", frame, "8 88 56 16", "10 110 70 20")
  expectEqual("its size", join(frame:GetWidth(), frame:GetHeight()), "100 50")
  local inner = newFrame(frame, 1, 10, 10, "TOPRIGHT", frame, "TOPRIGHT", -5, -5)
  expectEdges("a part of it", inner, "76 84 52 44", "95 105 65 55")
  inner:SetScale(0.5)
  expectEdges("the part at half of that", inner, "82 86 54 50", "205 215 135 125")
  local beside = newFrame(game.uiParent, 1, 20, 20, "LEFT", frame, "RIGHT", 12, 0)
  expectEdges("a frame beside it that is not smaller", beside, "100 120 46 26", "100 120 46 26")
end

-- The signs, their names and the settings

do
  local game = newGame()
  local ns = game.ns
  game.open({})
  expectEqual("the signs at first", game.names(), inTwoLines(AT_FIRST, ", "))

  for _, key in ipairs(TYPES) do ns.putInRow(key, true) end
  game.open({}, { left = 13, width = 1000 })
  expectEqual("all signs", game.names(), "Weapons, Armor, Consumables, Reagents, Recipes, Quest Items, Left over, Key, "
    .. "Bags, Other gray items, Everything else, BoE, Soulbound, Poor, Common, Uncommon, Rare, Epic, Legendary")
  expectEqual("short names, so the game was not asked", game.classQuestions, 0)
end

-- A name of 21 letters is 105 wide, one of 20 is 100. The numbers of the classes are those of the client.
do
  local LONG, LIMIT = ("x"):rep(21), ("x"):rep(20)
  local function expectName(name, key, text, classes, expected)
    local texts = {
      weapon = "AUCTION_CATEGORY_WEAPONS", armor = "ARMOR", usable = "BAG_FILTER_CONSUMABLES",
      material = "BAG_FILTER_REAGENTS", recipe = "AUCTION_CATEGORY_RECIPES", quest = "BAG_FILTER_QUEST_ITEMS",
      bag = "HUD_EDIT_MODE_BAGS_LABEL", bound = "ITEM_SOULBOUND", [2] = "ITEM_QUALITY2_DESC",
    }
    for _, textSize in ipairs({ 1, 2 }) do -- how long a name may be does not depend on the letters of the player
      local game = newGame({ texts = { [texts[key]] = text }, classes = classes, textSize = textSize })
      expectEqual(name .. " at " .. textSize, game.ns.getSignName(key), expected)
    end
  end
  for key, class in pairs({ weapon = 2, armor = 4, usable = 0, material = 7, recipe = 9, quest = 12, bag = 1 }) do
    expectName("long name of " .. key, key, LONG, { [class] = "short" }, "short")
  end
  expectName("German", "usable", "Verbrauchbare Gegenstände", { [0] = "Verbrauchbares" }, "Verbrauchbares")
  expectName("just short enough", "usable", LIMIT, { [0] = "short" }, LIMIT)
  expectName("long, and the game has no other name", "usable", LONG, {}, LONG)
  expectName("long, and the game has an empty name", "usable", LONG, { [0] = "" }, LONG)
  expectName("long, and the other name is as long", "usable", LONG, { [0] = ("y"):rep(21) }, LONG)
  expectName("long, and the other name is longer", "usable", LONG, { [0] = ("y"):rep(22) }, LONG)
  expectName("long, a sign without a class", "bound", LONG, { [2] = "short" }, LONG)
  expectName("long, a rarity", 2, LONG, { [2] = "short" }, LONG)
end

local function listChoices(saved)
  if type(saved) ~= "table" then return tostring(saved) end
  return standIns.listFields(saved)
end

do
  local game = newGame()
  local ns, db = game.ns, game.db
  expectEqual("size at first", ns.getRowSize(), 100)
  expectEqual("nothing is saved for it", db.rowSize, nil)
  expectEqual("nothing is saved for the signs", db.rowSigns, nil)
  for _, size in ipairs({ 80, 90, 110, 125, 150 }) do
    ns.setRowSize(size)
    expectEqual("size", ns.getRowSize(), size)
    expectEqual("saved size", db.rowSize, size)
  end
  ns.setRowSize(100)
  expectEqual("100% again", ns.getRowSize(), 100)
  expectEqual("100% again, saved", db.rowSize, nil)

  ns.putInRow("weapon", true)
  ns.putInRow("boe", false)
  expectEqual("signs as they are already", db.rowSigns, nil)
  ns.putInRow("recipe", false)
  ns.putInRow("boe", true)
  ns.putInRow(0, false)
  expectEqual("three signs that differ", listChoices(db.rowSigns), "0 false, boe true, recipe false")
  expectEqual("one taken out", ns.isInRow("recipe"), false)
  expectEqual("one put in", ns.isInRow("boe"), true)
  expectEqual("a rarity taken out", ns.isInRow(0), false)
  game.open({}, { left = 6, right = 5 })
  expectEqual("no gap", game.names(),
    "Weapons, Armor, Consumables, Reagents, Quest Items, BoE, Common, Uncommon, Rare, Epic, Legendary")
  expectEqual("Quest Items stands where Recipes was", game.place(game.row.signs.quest), "101 7 24 24")

  -- Another character, or the same after a reload
  local again = newGame({ saved = db })
  expectEqual("after a login", again.ns.isInRow("recipe"), false)

  ns.putInRow("recipe", true)
  ns.putInRow("boe", false)
  expectEqual("one that still differs", listChoices(db.rowSigns), "0 false")
  ns.putInRow(0, true)
  expectEqual("none that differs", db.rowSigns, nil)
end

-- What the addon does not understand counts as the default and stays as it is.
for _, size in ipairs({ 95, 100.5, 0, "125", "large", true }) do
  local game = newGame({ saved = { rowSize = size } })
  expectEqual("unknown size " .. tostring(size), game.ns.getRowSize(), 100)
  expectEqual("unknown size " .. tostring(size) .. " is kept", game.db.rowSize, size)
end
for _, broken in ipairs({ "recipe", 5, true, { recipe = "no", boe = 1 } }) do
  local before = listChoices(broken)
  local game = newGame({ saved = { rowSigns = broken } })
  game.open({})
  expectEqual("signs with " .. before, game.names(), inTwoLines(AT_FIRST, ", "))
  expectEqual("signs with " .. before .. " are kept", listChoices(game.db.rowSigns), before)
  game.ns.putInRow("quest", false)
  expectEqual("a choice after " .. before, game.ns.isInRow("quest"), false)
end

-- "A later version": it knows a sign more, and the player has gone back.
do
  local game = newGame({ saved = { rowSigns = { recipe = false, key = true, pet = true } } })
  local ns = game.ns
  game.open({}, { left = 6 })
  expectEqual("choices for the old signs", game.names(), inTwoLines(
    "Weapons, Armor, Consumables, Reagents, Quest Items, Key, Poor, Common, Uncommon, Rare, Epic, Legendary", ", "))
  ns.putInRow("recipe", true)
  ns.putInRow("key", false)
  expectEqual("what a later version has saved", listChoices(game.db.rowSigns), "pet true")
end

do
  local game = newGame({ saved = {
    rowSize = 150, rowSigns = { recipe = false }, opensWithBags = false, highlight = "dark", textSize = "small",
    tsmPrices = false,
  } })
  game.ns.resetRowSettings()
  for _, name in ipairs({ "rowSize", "rowSigns", "opensWithBags", "tsmPrices" }) do
    expectEqual(name .. " after Defaults", game.db[name], nil)
  end
  expectEqual("a setting of the other page", game.db.highlight .. " " .. game.db.textSize, "dark small")
end

-- The signs, each drawn as each other one

for _, textSize in ipairs({ 1, 2 }) do -- the word "BoE" is a sign, so it does not follow the Text Size
  local game = newGame({ textSize = textSize })
  local ns = game.ns
  game.open({})
  local count = 0
  for key, look in pairs(LOOKS) do
    local sign = ns.createRowSign(game.uiParent)
    ns.drawRowSign(sign, key, 1)
    expectEqual("sign of " .. key, game.describe(sign), look)
    expectEqual("size of a sign that nobody has placed", join(sign:GetWidth(), sign:GetHeight()), "24 24")
    for other, otherLook in pairs(LOOKS) do
      ns.drawRowSign(sign, other, 0.38)
      expectEqual("dimmed sign of " .. other, game.describe(sign), getLook(other, 0.38))
      ns.drawRowSign(sign, other, 1)
      expectEqual(("sign of %s after that of %s"):format(other, key), game.describe(sign), otherLook)
      ns.drawRowSign(sign, key, 1)
      expectEqual(("sign of %s, back from %s"):format(key, other), game.describe(sign), look)
    end
    count = count + 1
  end
  expectEqual("signs", count, 19)
end

-- The row

local SWORD = { quality = 2, kind = "weapon", mark = "boe", count = 1, price = 40000 }
local PLATE = { quality = 3, kind = "armor", mark = "bound", count = 1, price = 120000 }
local POTIONS = { quality = 1, kind = "usable", count = 5, price = 250 }
local CLAW = { quality = 1, kind = "quest", count = 2, price = 0 }
local BONES = { quality = 0, kind = "junk", count = 3, price = 412 }
local LOADING_SWORD = { quality = 4, kind = "weapon", count = 1 }
local LOADING_THING = { count = 1 } -- of which the game tells nothing yet

-- The table of decision 11, with how bright the 12 signs are: 1 at rest, .28 without items, .38 and .16 while another
-- one is pointed at, 1 and .6 while pointed at
do
  local game = newGame()
  local function expect(name, items, pointed, middle, brightness)
    game.change(items, pointed)
    expectEqual(name .. ", middle", game.read(), middle)
    expectEqual(name .. ", signs", game.brightness(), inTwoLines(brightness))
  end
  local row = game.open({})
  local ALL_FAINT = (".28 "):rep(12):gsub("%.", "0."):sub(1, -2)

  -- Weapons, Armor, Consumables, Reagents, Recipes, Quest Items, then Poor to Legendary
  expect("empty bags", {}, nil, "Sell Price | Bags are empty", ALL_FAINT)
  expect("everything loads", { LOADING_SWORD, LOADING_THING }, nil, "Sell Price | Loading... at 0.65", ALL_FAINT)
  expect("nothing has a price so far", { CLAW, LOADING_SWORD }, nil, "Sell Price | Loading... at 0.65", ALL_FAINT)
  expect("nothing has a price", { CLAW }, nil, "Sell Price | No sell price",
    "0.28 0.28 0.28 0.28 0.28 1 0.28 1 0.28 0.28 0.28 0.28")
  expect("something loads", { SWORD, LOADING_THING }, nil, "Loading... | 4() at 0.65",
    "1 0.28 0.28 0.28 0.28 0.28 0.28 0.28 1 0.28 0.28 0.28")
  local ITEMS = { SWORD, PLATE, POTIONS, CLAW, BONES } -- 40000 + 120000 + 1250 + 1236
  expect("everything is known", ITEMS, nil, "Sell Price | 16() 24[] 86<>", "1 1 1 0.28 0.28 1 1 1 1 1 0.28 0.28")

  expect("a sign without items", ITEMS, "recipe", "Recipes | None in your bags",
    "0.38 0.38 0.38 0.16 o0.6 0.38 0.38 0.38 0.38 0.38 0.16 0.16")
  expect("a sign without items while something loads", { SWORD, LOADING_THING }, "recipe",
    "Recipes | None in your bags", "0.38 0.16 0.16 0.16 o0.6 0.16 0.16 0.16 0.38 0.16 0.16 0.16")
  expect("a sign with empty bags", {}, 5, "Legendary | None in your bags",
    "0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 o0.6")
  expect("a sign whose only item loads", { POTIONS, LOADING_SWORD }, "weapon", "Weapons | Loading... at 0.65",
    "o1 0.16 0.38 0.16 0.16 0.16 0.16 0.38 0.16 0.16 0.38 0.16")
  expect("a sign while everything loads", { LOADING_SWORD }, "weapon", "Weapons | Loading... at 0.65",
    "o0.6 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16 0.16")
  expect("a sign without a price", ITEMS, "quest", "Quest Items | No sell price",
    "0.38 0.38 0.38 0.16 0.16 o1 0.38 0.38 0.38 0.38 0.16 0.16")
  expect("a sign", ITEMS, "armor", "Armor | 12()", "0.38 o1 0.38 0.16 0.16 0.38 0.38 0.38 0.38 0.38 0.16 0.16")
  expect("a rarity", ITEMS, 0, "Poor | 12[] 36<>", "0.38 0.38 0.38 0.16 0.16 0.38 o1 0.38 0.38 0.38 0.16 0.16")
  expect("a sign while something else loads", { SWORD, POTIONS, LOADING_THING }, "usable",
    "Consumables | 12[] 50<> at 0.65", "0.38 0.16 o1 0.16 0.16 0.16 0.16 0.38 0.38 0.16 0.16 0.16")
  expect("no sign again", ITEMS, nil, "Sell Price | 16() 24[] 86<>", "1 1 1 0.28 0.28 1 1 1 1 1 0.28 0.28")

  -- The light ring lies below everything else, and the gear never changes.
  game.point("weapon")
  expectEqual("the sign that is pointed at", game.describe(row.signs.weapon),
    "circle 23.6, 1 1 1; circle 20.8, 0 0 0; " .. LOOKS.weapon)
  expectEqual("the one beside it", game.describe(row.signs.armor), "circle 20, 0.1102 0.0988 0.0836; "
    .. "circle 18.5, 0 0 0; Warfronts-BaseMapIcons-Empty-Armory 28.38 x 27.06 at 0 0, 0.38 0.38 0.38, whole")
  expectEqual("alpha of the gear", row.gear.alpha, nil)

  -- A dimmed ring keeps its black hole, or the faint rarities would all look like filled circles. Poor, in 0.6 0.5 0.4
  game.change({ SWORD })
  expectEqual("faint", game.describe(row.signs[0]),
    "circle 20, 0 0 0; circle 18.8, 0.168 0.14 0.112; circle 13.6, 0 0 0") -- times .28
  game.point("weapon")
  expectEqual("faint, while another one is pointed at", game.describe(row.signs[0]),
    "circle 20, 0 0 0; circle 18.8, 0.096 0.08 0.064; circle 13.6, 0 0 0") -- times .16
  game.point(0)
  expectEqual("faint, and pointed at", game.describe(row.signs[0]), "circle 23.6, 0.6 0.6 0.6; circle 20.8, 0 0 0; "
    .. "circle 20, 0 0 0; circle 18.8, 0.36 0.3 0.24; circle 13.6, 0 0 0") -- times .6
  game.change(ITEMS, "weapon")
  expectEqual("not faint, while another one is pointed at", game.describe(row.signs[0]),
    "circle 20, 0 0 0; circle 18.8, 0.228 0.19 0.152; circle 13.6, 0 0 0") -- times .38

  -- A color that the player changes, and one that the game does not have
  game.colors[2] = { r = 0.2, g = 0.4, b = 0.6 }
  game.colors[3] = nil
  game.point()
  expectEqual("another color", game.describe(row.signs[2]),
    "circle 20, 0 0 0; circle 18.8, 0.2 0.4 0.6; circle 9.4, 0 0 0")
  expectEqual("no color", game.describe(row.signs[3]), "circle 20, 0 0 0; circle 18.8, 1 1 1; circle 7, 0 0 0")
end

-- Where everything stands and what it is made of. 430 - 35 - 3 x 24 = 323 is where the rarities begin in two lines, and
-- 440 - 35 - 6 x 24 = 261 in one. For that the row has to be a little wider than combined bags.

-- The six pictures of the plate, by the sheet: of each layer the first is shorter by 1 at both ends, the second lower
-- by 1. The line reaches 1 beyond the row on all sides, whatever its size.
local function plateOf(width, height)
  local pictures = {}
  for index, picture in ipairs({
    { "0 0 0 0.6", -1, -2, 2, 4 }, { "0 0 0 0.6", -2, -1, 4, 2 },
    { "0.57 0.45 0.29 1", 0, -1, 0, 2 }, { "0.57 0.45 0.29 1", -1, 0, 2, 0 },
    { "0.05 0.03 0.025 1", 1, 0, -2, 0 }, { "0.05 0.03 0.025 1", 0, 1, 0, -2 },
  }) do
    local color, left, top, wider, higher = unpack(picture)
    pictures[index] = ("%d: %s: %d %d %d %d"):format(index - 1, color, left, top, width + wider, height + higher)
  end
  return table.concat(pictures, ", ")
end

do
  local game = newGame()
  local function listPlaces()
    local places = {}
    for index, entry in ipairs(game.getSigns()) do places[index] = game.place(entry.sign) end
    return table.concat(places, ", ")
  end
  local row = game.open({ SWORD }, { width = 440 })
  expectEqual("one line, the row", game.place(row), "0 0 440 38")
  expectEqual("one line, the middle", game.place(row.middle), "159 0 92 38")
  expectEqual("one line, the gear", game.place(row.gear), "412 10 24 24")
  expectEqual("one line, the signs", listPlaces(),
    "5 7 24 24, 29 7 24 24, 53 7 24 24, 77 7 24 24, 101 7 24 24, 125 7 24 24, "
    .. "261 7 24 24, 285 7 24 24, 309 7 24 24, 333 7 24 24, 357 7 24 24, 381 7 24 24")
  expectEqual("one line, the plate", game.plate(), plateOf(440, 38))

  row = game.open({ SWORD })
  expectEqual("the row", game.place(row), "0 0 430 58")
  expectEqual("the middle", game.place(row.middle), "87 0 226 58")
  expectEqual("the gear", game.place(row.gear), "402 20 24 24")
  expectEqual("the signs", listPlaces(),
    "5 5 24 24, 29 5 24 24, 53 5 24 24, 323 5 24 24, 347 5 24 24, 371 5 24 24, "
    .. "5 29 24 24, 29 29 24 24, 53 29 24 24, 323 29 24 24, 347 29 24 24, 371 29 24 24")
  expectEqual("the plate", game.plate(), plateOf(430, 58))
  expectEqual("fonts", game.read(true), "Sell Price in BaggregateFontNormal | 4() in NumberFontNormalLarge")
  game.point("recipe")
  expectEqual("font of a word", game.read(true),
    "Recipes in BaggregateFontNormal | None in your bags in BaggregateFontHighlight")

  local art = {}
  for _, part in ipairs(game.getOwn()) do
    if part.atlas and (part.parent == row or part.parent == row.middle) then
      assert(not (part.tint or part.usesArtSize or part.alpha), "a picture of the row has a look of its own")
      table.insert(art, part.atlas)
    end
  end
  expectEqual("the only art of the game in the row itself, of the gear", table.concat(art, ", "),
    "common-dropdown-a-button-settings-shadowless")

  -- One separate bag: the price above the signs. 7 + 24 for the texts, 10, then two lines of 24 with 4 between them
  row = game.open({ SWORD }, { width = SEPARATE })
  expectEqual("the narrow row", game.place(row), "0 0 178 98")
  expectEqual("the narrow row, middle", game.place(row.middle), "7 4 164 30")
  expectEqual("the narrow row, gear", game.place(row.gear), "150 44 24 24")
  expectEqual("the narrow row, first and last sign",
    game.place(row.signs.weapon) .. ", " .. game.place(row.signs[5]), "5 41 24 24, 125 69 24 24")
  expectEqual("the narrow row, plate", game.plate(), plateOf(178, 98))
end

-- Letters and lines. Each: width, size, Text Size, sum in copper, then with coins and with letters: the widest text,
-- the height of the row, and of name and sum how high the letters are and where the middle of the line is.
-- The widest of the names and words is "None in your bags", 85 at 10. 14 signs of a sum are 105 at 15, 19 are 142.5.
-- Widths are rounded up, and then a sum gets 1.4 wider for each coin, times the letters.
-- With the signs beside them, the texts are in the middle of the height: that of the name 9 above it and that of the
-- sum 6 below it. Above the signs the name stands 7 + 3 below the upper edge and the sum 7 + 18. All times the letters.
do
  local SUM, HUGE = 123456, 1234567890 -- "12() 34[] 56<>" or "12g 34s 56c", "123,456() 78[] 90<>" or "123,456g 78s 90c"
  for _, case in ipairs({
    { COMBINED, 1, 1, 100, { 85, 58, "10 20, 15 35" }, { 85, 58, "10 20, 15 35" } },
    { COMBINED, 1, 1, SUM, { 109.2, 58, "10 20, 15 35" }, { 85, 58, "10 20, 15 35" } },
    { COMBINED, 1, 1, HUGE, { 147.2, 58, "10 20, 15 35" }, { 120, 58, "10 20, 15 35" } },
    -- Small: 8.571, 12.857. With letters 73 is the widest, which fits beside one line of signs. 24 x .8571 + 14 = 34.57
    { COMBINED, 1, 0.8571, SUM, { 93.6, 58, "8.571 21.29, 12.86 34.14" }, { 73, 35, "8.571 9.786, 12.86 22.64" } },
    -- 200%: 24 x 2 + 14 = 62. Two lines have 226 for the middle, three 274, and above the signs there are 416.
    { COMBINED, 1, 2, SUM, { 218.4, 62, "20 13, 30 43" }, { 170, 62, "20 13, 30 43" } },
    { COMBINED, 1, 2, HUGE, { 293.4, 94, "20 13, 30 43" }, { 240, 82, "20 23, 30 53" } },

    { SEPARATE, 1, 1, SUM, { 109.2, 98, "10 10, 15 25" }, { 85, 98, "10 10, 15 25" } },
    { SEPARATE, 1, 1, HUGE, { 147.2, 98, "10 10, 15 25" }, { 120, 98, "10 10, 15 25" } },
    -- 7 + 20.57 for the texts at Small, so 28, then 10, two lines of 24, 4 between them and 5 below
    { SEPARATE, 1, 0.8571, HUGE, { 126.6, 95, "8.571 9.571, 12.86 22.43" }, { 103, 95, "8.571 9.571, 12.86 22.43" } },
    -- As large as the width allows: 2 x 164 / 218.4 = 1.502, 328 / 170 = 1.929, 328 / 293.4 = 1.118, 328 / 240 = 1.367.
    -- 7 + 24 times that are 43.04, 53.31, 33.83 and 39.8, rounded up, and 67.
    { SEPARATE, 1, 2, SUM, { 218.4, 111, "15.02 11.51, 22.53 34.03" }, { 170, 121, "19.29 12.79, 28.94 41.73" } },
    { SEPARATE, 1, 2, HUGE, { 293.4, 101, "11.18 10.35, 16.77 27.12" }, { 240, 107, "13.67 11.1, 20.5 31.6" } },
    -- A row at 150% above one bag is 118.67 wide, and its middle 104.67. 104.67 / 147.2 = .7111, 104.67 / 120 = .8722.
    -- 25 and 28, then 10 + 4 x 24 + 4 + 5
    { SEPARATE, 1.5, 1, HUGE, { 147.2, 140, "7.111 9.133, 10.67 19.8" }, { 120, 143, "8.722 9.617, 13.08 22.7" } },
  }) do
    local width, size, textSize, sum = unpack(case)
    for index, isColorblind in ipairs({ false, true }) do
      local expected = case[4 + index]
      local name = ("%d wide, size %g, Text Size %g, %d copper, %s"):format(width, size, textSize, sum,
        isColorblind and "letters" or "coins")
      local game = newGame({ textSize = textSize, isColorblind = isColorblind })
      local hoard = { quality = 2, kind = "weapon", count = 1, price = sum }
      local row = game.open({ hoard }, { width = width, size = size })
      expectEqual(name .. ", widest text", join(game.widest), join(expected[1]))
      expectEqual(name .. ", height", join(row:GetHeight()), join(expected[2]))
      expectEqual(name .. ", texts", game.heights(), expected[3])
      game.point("weapon")
      expectEqual(name .. ", texts while pointing", game.heights(), expected[3])
      game.point("recipe")
      game.heights() -- stops if the word does not fit
    end
  end
end

-- Where a sum hangs, by the sheet, "Width of a sum as drawn": one price by its middle, 2 left of the middle for each
-- coin at a height of 15, two by their right ends, 2.7 left of the edge of the block. So the player sees one in the
-- middle, and both end at one edge, also beside a word: game.heights, game.texts and game.columns stop otherwise.
do
  local function getHoard(price, tsmPrice)
    local items = { { quality = 2, kind = "weapon", count = 1, price = price, tsmPrice = tsmPrice } }
    items.hasTSM = tsmPrice ~= nil
    return items
  end
  -- How far a sum hangs from the middle of the middle, by the one point that it has
  local function hangsAt(row, index, point)
    local points = row.prices[index].sum.points
    assert(points[point] and not next(points, next(points)), "a sum does not hang by " .. point .. " alone")
    return join(points[point].x)
  end
  local SUMS = { 50000, 50600, 50607 } -- with one, two and three coins
  for _, textSize in ipairs({ 1, 0.8571, 2 }) do
    for _, isColorblind in ipairs({ false, true }) do
      local game = newGame({ textSize = textSize, isColorblind = isColorblind })
      local name = ("coins at %g%s, "):format(textSize, isColorblind and " with letters" or "")
      local row = game.open(getHoard(123456))
      for count, price in ipairs(SUMS) do
        game.change(getHoard(price))
        expectEqual(name .. "one price with " .. count, hangsAt(row, 1, "CENTER"),
          join(isColorblind and 0 or -2 * count * textSize))
        game.heights()
      end
      game.change(getHoard(0))
      expectEqual(name .. "a word", game.read(), "Sell Price | No sell price")
      game.heights()

      row = game.open(getHoard(123456, 123456))
      local columns = game.columns()
      local left, right = columns:match("(%S+) (%S+)")
      for count, price in ipairs(SUMS) do
        for other, tsmPrice in ipairs(SUMS) do
          game.change(getHoard(price, tsmPrice))
          for index, coins in ipairs({ count, other }) do
            expectEqual(("%stwo prices, %d in line %d"):format(name, coins, index), hangsAt(row, index, "RIGHT"),
              join((right - left) / 2 - (isColorblind and 0 or 2.7 * coins * textSize)))
          end
          expectEqual(name .. "both end at the same edge", (game.columns()), columns)
          game.texts()
        end
        game.change(getHoard(price, 0))
        expectEqual(name .. "a word below a sum", (game.columns()), columns)
        game.change(getHoard(0, price))
        expectEqual(name .. "a word above a sum", (game.columns()), columns)
      end
    end
  end

  -- With smaller letters everything about the coins gets smaller too. 1,234 gold 56 silver 78 copper in 110 for one
  -- price is 15 x 110 / 131.7 = 12.53 high, as above, so it hangs 6 x 12.53 / 15 left of the middle. In a column of
  -- 65 it is 15 x 65 / 135.6 = 7.19 high, and the block ends 54 right of the middle: 54 - 8.1 x 7.19 / 15. The sum
  -- above it has one coin: 54 - 2.7 x 7.19 / 15.
  local game = newGame()
  local row = game.open(getHoard(50000), { width = 458 })
  game.change(getHoard(12345678), "weapon")
  expectEqual("smaller letters, one price", game.heights(), "10 10, 12.53 25")
  expectEqual("smaller letters, where it hangs", hangsAt(row, 1, "CENTER"), "-5.011")
  row = game.open(getHoard(50000, 50000))
  expectEqual("columns before the letters get smaller", (game.columns()), "146 254")
  game.change(getHoard(50000, 12345678), "weapon")
  expectEqual("columns with smaller letters", table.concat({ game.columns() }, ", "), "146 254, 10 7.19027 7.19027")
  expectEqual("smaller letters, two prices", hangsAt(row, 1, "RIGHT") .. " " .. hangsAt(row, 2, "RIGHT"), "52.71 50.12")
end

-- "Very large sum": all of it is there, also while the player points at a sign that has all of it.
for _, width in ipairs({ COMBINED, SEPARATE }) do
  local game = newGame()
  game.open({ { quality = 2, kind = "weapon", count = 1, price = 1234567890 } }, { width = width })
  expectEqual("very large sum over " .. width, game.read(), "Sell Price | 123,456() 78[] 90<>")
  game.point(2)
  expectEqual("very large sum of a rarity over " .. width, game.read(), "Uncommon | 123,456() 78[] 90<>")
end

-- Above one bag at 200% the sum gets as wide as the middle. A rounding error must not make it smaller still.
do
  local game = newGame({ textSize = 2 })
  for width = 160, 200 do
    game.open({ { quality = 2, kind = "weapon", count = 1, price = 123456 } }, { width = width })
    assert(math.abs(tonumber(game.free())) < 0.01, "the sum could be larger over " .. width)
  end
end

-- What counts for the widest text, at 10: a word, a name, and only the names that are in the row
do
  local LONG = ("x"):rep(20)
  local game = newGame({ texts = { ITEM_SOULBOUND = LONG } })
  game.open({})
  expectEqual("a long name that is not in the row", game.widest, 85)
  game.ns.putInRow("bound", true)
  game.open({}, { left = 7 })
  expectEqual("a long name in the row", game.widest, 100)
  for _, name in ipairs({ "SELL_PRICE", "SEARCH_LOADING_TEXT", "ITEM_UNSELLABLE" }) do
    game = newGame({ texts = { [name] = LONG } })
    game.open({})
    expectEqual("a long text: " .. name, game.widest, 100)
  end
end

-- A sum that gets too wide while the player points at a sign: smaller letters, just so that it fits, and no new place.
-- The row has 458 - 348 = 110 for it in one line of signs.
do
  local game = newGame()
  local row = game.open({ SWORD }, { width = 458 })
  local before = game.place(row.signs[5])
  local function getHoard(price) return { { quality = 2, kind = "weapon", count = 1, price = price } } end
  game.change(getHoard(12345678), "weapon") -- "1,234() 56[] 78<>", 127.5 + 4.2 wide. 15 x 110 / 131.7
  expectEqual("too wide, sum", game.read(), "Weapons | 1,234() 56[] 78<>")
  expectEqual("too wide, letters", game.heights(), "10 10, 12.53 25")
  expectEqual("too wide, free on each side", game.free(), "0")
  expectEqual("too wide, height of the row", row:GetHeight(), 38)
  expectEqual("too wide, last sign", game.place(row.signs[5]), before)
  game.change(getHoard(123456), "weapon") -- 105 + 4.2 wide
  expectEqual("just narrow enough, letters", game.heights(), "10 10, 15 25")
  expectEqual("just narrow enough, free on each side", game.free(), "0.4")
end

-- A word starts at 12 and gets smaller, but never below 10. In one line of signs the middle is 348 narrower than the
-- row.
for _, case in ipairs({
  { "Kein Verkaufspreis", 454, "10 10, 11.78 25", "0" }, -- 108 at 12, and 12 x 106 / 108
  { "Nicht zu verkaufen", 454, "10 10, 11.78 25", "0" },
  { "No sell price", 454, "10 10, 12 25", "14" }, -- 78 of 106
  { ("x"):rep(20), 448, "10 10, 10 25", "0" }, -- 100 at 10, and the middle is 100
}) do
  local word, width, heights, free = unpack(case)
  local game = newGame({ texts = { ITEM_UNSELLABLE = word } })
  game.open({ CLAW }, { width = width })
  expectEqual(word .. ", middle", game.read(), "Sell Price | " .. word)
  expectEqual(word .. ", letters", game.heights(), heights)
  expectEqual(word .. ", free on each side", game.free(), free)
end

-- With a name it is the real row, without one the preview.
do
  local game = newGame()
  local row = game.open({ SWORD })
  for _, part in ipairs(game.getOwn()) do
    assert(not part.takesMouse and not next(part.scripts) and (part.frameType or "Frame") == "Frame",
      "a part of the preview takes the mouse")
  end
  expectEqual("gear of the preview", row.gear.frameType, nil)
  expectEqual("picture of the gear of the preview", row.gear.atlas, "common-dropdown-a-button-settings-shadowless")
  local preview = game.read() .. ", " .. game.brightness() .. ", " .. game.heights() .. ", " .. game.place(row.gear)

  row = game.open({ SWORD }, { name = "BaggregatePriceRow" })
  expectEqual("the frame with that name", game.BaggregatePriceRow, row)
  for _, sign in pairs(row.signs) do
    expectEqual("a sign can be pointed at", sign.takesMouse, true)
    expectEqual("a sign takes no click", sign.takesClicks, nil)
  end
  expectEqual("the gear", row.gear.frameType .. " " .. tostring(row.gear.template), "DropdownButton nil")
  local pictures = {}
  for _, part in ipairs(game.getOwn()) do
    if part.parent == row.gear then table.insert(pictures, part.atlas .. " " .. game.place(part)) end
  end
  expectEqual("pictures of the gear", table.concat(pictures, ", "),
    "common-dropdown-a-button-settings-shadowless 402 20 24 24")
  expectEqual("the real row looks like the preview",
    game.read() .. ", " .. game.brightness() .. ", " .. game.heights() .. ", " .. game.place(row.gear), preview)
end

-- The row in the game

local function newRow(case) return newGame(case).useRealRow() end

-- left, bottom, width, height: of the row on the screen, in units of the interface
local function expectWhere(name, game, ...)
  local where = game.where()
  for index, part in ipairs({ "left edge", "lower edge", "width", "height" }) do
    local expected = select(index, ...)
    assert(math.abs(where[index] - expected) <= 0.02,
      ("%s, %s: expected %.2f, got %.2f"):format(name, part, expected, where[index]))
  end
end
-- look: what lies over the slots. hint: the tooltip, "" for none, left out for that too
local function expectPointed(name, game, key, middle, look, hint)
  expectEqual(name .. ", the sign with the light ring", game.pointed(), key)
  expectEqual(name .. ", middle", game.read(), middle)
  expectEqual(name .. ", bags", game.look(), look)
  expectEqual(name .. ", tooltip", game.hint(), hint or "")
end

-- Everything of which it is not known what the client does first
local ORDERS = {}
for _, mouseComesLast in ipairs({ false, true }) do
  for _, leavesAtOnce in ipairs({ false, true }) do
    table.insert(ORDERS, { mouseComesLast = mouseComesLast, leavesAtOnce = leavesAtOnce })
  end
end
-- Returns a case with these fields and those of the order.
local function withOrder(order, fields)
  for name, value in pairs(order) do fields[name] = value end
  return fields
end

-- The frame

do
  local game = newGame({ bags = { [0] = "s" } })
  local row = game.ns.priceRow
  expectEqual("the row in the list of names", game.BaggregatePriceRow, row)
  expectEqual("parent", row.parent, game.uiParent)
  expectEqual("strata", row.strata, "MEDIUM")
  expectEqual("raised by a click", row.isToplevel, true)
  expectEqual("held on the screen", row.isClamped, true)
  expectEqual("held there with its plate", table.concat(row.clampInsets, " "), "-2 2 2 -2")
  expectEqual("takes clicks", row.takesClicks, true)
  expectEqual("the client saves its place", row.isNotSaved, true)
  expectEqual("closed by Escape", game.countEscapes(), 1)
  expectEqual("at first", row:IsShown(), false)
end

-- "Combined bags" and "Separate bags"

-- 85 above the lower edge, 350 high, and 8 between them. The bags begin at 1365.33 - 10 - 430.
do
  local game = newRow({ bags = { [0] = "sa-u" } })
  game.openBags(ALL_BAGS)
  expectWhere("combined bags", game, 925.33, 447, 430, 58)
  expectEqual("combined bags, signs", game.names(), inTwoLines(AT_FIRST, ", "))
  expectEqual("combined bags, form", game.form(), "2 beside")
  expectEqual("combined bags, middle", game.read(), "Sell Price | 16() 10[]")
  expectEqual("combined bags, sounds", #game.sounds, 0)

  -- 263 for the backpack, 8, and 220 for the bag on it. The other three are in a column 189 further left.
  game = newRow({ bags = { [0] = "s", [1] = "a", [2] = "u", [3] = "w", [4] = "p" } })
  game.openBags(1, 2, 3, 4, 5)
  expectWhere("separate bags", game, 1177.33, 588, 178, 98)
  expectEqual("separate bags, form", game.form(), "2 below")
  expectEqual("separate bags, middle", game.read(), "Sell Price | 17() 10[] 50<>")
end

-- "What the signs stand for": each sign with the items that light up. Also while no sign of an item is to be seen.

local EVERYTHING = "swbaucrqfknph"
for _, itemSigns in ipairs({ true, false }) do
  local at = itemSigns and "" or ", item signs off"
  local game = newRow({ bags = { [0] = EVERYTHING }, leftover = true, saved = { itemSigns = itemSigns } })
  for _, key in ipairs(TYPES) do game.ns.putInRow(key, true) end
  game.pass(6)
  game.openBags(ALL_BAGS)
  for key, letters in pairs({
    weapon = "swb", armor = "a", usable = "u", material = "c", recipe = "r", quest = "qf", leftover = "f", key = "k",
    bag = "n", junk = "p", other = "h", boe = "s", bound = "ba",
    [0] = "p", [1] = "wucqfknh", [2] = "sr", [3] = "b", [4] = "a",
  }) do
    game.pointAt(key)
    expectEqual(("items of %s%s"):format(key, at), game.lit(), letters)
    expectEqual(("name of %s%s"):format(key, at), game.read():match("^[^|]+") , game.ns.getSignName(key) .. " ")
  end
  game.pointAt("leftover")
  expectEqual("left over" .. at, game.read(), "Left over | 1[]")
  game.pointAt(5)
  expectPointed("no legendary item" .. at, game, 5, "Legendary | None in your bags", "0:" .. ("_"):rep(#EVERYTHING))
end

-- "A rarity without a sign"
do
  local game = newRow({ bags = { [0] = "tp" } })
  for _, key in ipairs(TYPES) do game.ns.putInRow(key, true) end
  game.openBags(ALL_BAGS)
  expectEqual("a rarity without a sign, sum", game.read(), "Sell Price | 7() 50<>")
  game.pointAt("other")
  expectPointed("a rarity without a sign, its type", game, "other", "Everything else | 7()", "0:t.")
end

-- "The check comes later": the row is open right after the login, and nothing happens but time.
for _, order in ipairs(ORDERS) do
  local game = newRow(withOrder(order, { bags = { [0] = "fu" }, leftover = true }))
  game.ns.putInRow("leftover", true)
  game.openBags(ALL_BAGS)
  game.pointAt("leftover")
  expectPointed("right after the login", game, "leftover", "Left over | None in your bags", "0:__")
  game.pointAt("usable")
  expectPointed("right after the login, by its type", game, "usable", "Consumables | 11[]", "0:fu")
  game.pass(6)
  expectPointed("the check is there", game, "usable", "Consumables | 10[]", "0:.u")
  game.pointAt("leftover")
  expectPointed("the check is there, left over", game, "leftover", "Left over | 1[]", "0:f.")
end

-- "Long name"
do
  local game = newRow({
    bags = { [0] = "u" }, texts = { BAG_FILTER_CONSUMABLES = "Verbrauchbare Gegenstände" },
    classes = { [0] = "Verbrauchbares" },
  })
  game.openBags(ALL_BAGS)
  game.pointAt("usable")
  expectEqual("long name", game.read(), "Verbrauchbares | 10[]")
end

-- "Pointing at a sign", and what lies over the slots of combined bags

do
  local game = newRow({ bags = { [0] = "wsb-a", [1] = "hu-" } })
  game.openBags(ALL_BAGS)
  local AT_REST, NORMAL = "Sell Price | 26() 10[]", "0:_____ 1:___"
  local BRIGHTNESS = inTwoLines("1 1 1 0.28 0.28 0.28 0.28 1 1 1 1 0.28")
  expectPointed("nothing is pointed at", game, nil, AT_REST, NORMAL)
  expectEqual("nothing is pointed at, signs", game.brightness(), BRIGHTNESS)

  game.pointAt("armor")
  expectPointed("Armor", game, "armor", "Armor | 12()", "0:....a 1:...")
  expectEqual("Armor, signs", game.brightness(),
    inTwoLines("0.38 o1 0.38 0.16 0.16 0.16 0.16 0.38 0.38 0.38 0.38 0.16"))
  game.pointAt("weapon") -- white, green and blue, each in its own color
  expectPointed("Weapons", game, "weapon", "Weapons | 14()", "0:wsb.. 1:...")
  game.pointAt(1)
  expectPointed("Common, with an item without a price", game, 1, "Common | 1() 10[]", "0:w.... 1:hu.")
  game.pointAt(2)
  expectPointed("one item, its type and its rarity", game, 2, "Uncommon | 4()", "0:.s... 1:...")

  game.pointAt("recipe")
  expectPointed("a faint sign", game, "recipe", "Recipes | None in your bags", NORMAL)
  expectEqual("a faint sign, signs", game.brightness(),
    inTwoLines("0.38 0.38 0.38 0.16 o0.6 0.16 0.16 0.38 0.38 0.38 0.38 0.16"))

  for name, part in pairs({ ["the sum"] = game.row.middle, ["the gear"] = game.row.gear }) do
    game.pointAt("weapon")
    game.moveTo(part)
    expectPointed("pointing at " .. name, game, nil, AT_REST, NORMAL)
    expectEqual("pointing at " .. name .. ", signs", game.brightness(), BRIGHTNESS)
  end
  game.pointAt("weapon")
  game.pointAway()
  expectPointed("leaving the sign", game, nil, AT_REST, NORMAL)
  expectEqual("leaving the sign, signs", game.brightness(), BRIGHTNESS)
  expectEqual("no overlay is left", game.countOverlays(), 0)

  -- Down into the bags, one step after the other
  game.pointAt("weapon")
  local _, _, _, rowBottom = game.edgesOf(game.row)
  local signLeft, signRight = game.edgesOf(game.row.signs.weapon)
  for y = rowBottom + 5, rowBottom - 12, -1 do game.moveMouse((signLeft + signRight) / 2, y) end
  expectPointed("into the bags", game, nil, AT_REST, NORMAL)
end

-- What is free above, below and beside a group belongs to no sign, and neither do the 4 between the types and the
-- rarities below the price. A click there still does not fall through. The places are 1 beyond the edge of a sign and 1
-- before the next one, from the left and the upper edge of the row, by the places that are checked above.
for index, places in pairs({
  [ALL_BAGS] = { -- in two lines: the types from 5 to 77, the rarities from 323 to 395, from 5 to 53
    { 17, 4 }, { 17, 1 }, { 17, 54 }, { 335, 57 }, { 4, 17 }, { 78, 17 }, { 86, 41 }, { 322, 17 }, { 396, 41 },
  },
  [1] = { -- the types from 41 to 65, and the rarities from 69 to 93
    { 17, 40 }, { 17, 66 }, { 137, 67 }, { 77, 68 }, { 17, 94 }, { 4, 53 }, { 150, 81 },
  },
}) do
  local game = newRow({ bags = { [0] = "wsb-aucrqpg" } })
  game.openBags(index)
  local left, _, top = game.edgesOf(game.row)
  for _, place in ipairs(places) do
    local name = ("beside the signs, window %d, at %d %d"):format(index, unpack(place))
    game.pointAt("weapon")
    game.moveMouse(left + place[1], top - place[2])
    expectEqual(name, game.pointed(), nil)
    expectEqual(name .. ", the bags", game.lit(), "")
    expectEqual(name .. ", a click", game.click("LeftButton"), "row")
  end
  -- Two signs of a group touch, down as across.
  local last
  for step = 1, 47 do
    local key = index == ALL_BAGS and (step < 24 and "weapon" or "material") or (step < 24 and "weapon" or "armor")
    local x, y = 17, 5 + step
    if index == 1 then x, y = 5 + step, 53 end
    game.moveMouse(left + x, top - y)
    assert(step == 24 or game.pointed() == key, "the signs of a group do not touch, step " .. step)
    assert(game.pointed(), "between two signs of a group none is pointed at")
    last = game.pointed()
  end
  assert(last ~= "weapon", "the mouse did not reach the next sign")
end

-- "Click on a sign" and "Click beside a sign": the row takes every click, and nothing happens.
do
  local game = newRow({ bags = { [0] = "wsb-a" } })
  game.openBags(ALL_BAGS)
  local function getState() return game.read() .. game.brightness() .. game.look() .. game.places() end
  local function expectNoEffect(name)
    local before = getState()
    for _, button in ipairs({ "LeftButton", "RightButton" }) do
      expectEqual(name .. ", what takes the click", game.click(button), "row")
      expectEqual(name .. ", after a click", getState(), before)
      game.nextFrame()
      expectEqual(name .. ", a frame after a click", getState(), before)
    end
  end
  for _, key in ipairs({ "weapon", "recipe", 5 }) do
    game.pointAt(key)
    expectNoEffect("the sign of " .. key)
  end
  game.moveTo(game.row.middle)
  expectNoEffect("the price")
  local left, right, top, bottom = game.edgesOf(game.row)
  for name, place in pairs({
    left = { left, top - 5 }, right = { right, bottom + 5 },
    upper = { left + 200, top }, lower = { left + 200, bottom },
  }) do
    game.moveMouse(unpack(place))
    expectNoEffect("the " .. name .. " edge")
  end
  expectEqual("sounds of all clicks", #game.sounds, 0)
  game.pointAway()
  expectEqual("a click beside the row", game.click("LeftButton"), "world")
end

-- "Across all signs": the mouse goes over every line of signs in steps of one pixel, at every size, above combined and
-- above separate bags. At no moment look the bags normal, and it is always the sign under the mouse that counts. On
-- the edge between two signs both have the mouse in them.
for _, size in ipairs({ 80, 90, 100, 110, 125, 150 }) do
  for _, index in ipairs({ ALL_BAGS, 1 }) do
    local name = ("across all signs, size %d, window %d"):format(size, index)
    local game = newRow({ bags = { [0] = "wsb-aucrqpg" }, saved = { rowSize = size } })
    game.openBags(index)
    local lines = {} -- of signs that touch each other: { left, right, middle of the height }
    for _, entry in ipairs(game.getSigns()) do
      local left, right, top, bottom = game.edgesOf(entry.sign)
      local last = lines[#lines]
      if last and math.abs(last.right - left) < 0.001 and math.abs(last.y - (top + bottom) / 2) < 0.001 then
        last.right = right
      else
        table.insert(lines, { left = left, right = right, y = (top + bottom) / 2 })
      end
    end
    assert(#lines > 1, name .. ": types and rarities are one line")
    for _, line in ipairs(lines) do
      for step = 0, math.floor(line.right - line.left) do
        local x = line.left + step
        game.moveMouse(x, line.y)
        local pointed = game.pointed()
        assert(pointed ~= nil and game.row.signs[pointed]:IsMouseOver(), name .. ": no sign is pointed at")
        assert(game.lit() ~= "", name .. ": the bags look normal in between")
        if step % 8 == 0 then
          game.setBags({}) -- nothing has changed, but a frame passes
          game.ns.redrawPriceRow()
          game.nextFrame()
          expectEqual(name .. ", the same sign after a redraw", game.pointed(), pointed)
        end
      end
    end
  end
end

-- "Rarities without color": the holes are tested above. Colors that change beside an open row
do
  local game = newRow({ bags = { [0] = "s" } })
  game.openBags(ALL_BAGS)
  game.changeColor(2, 0.2, 0.4, 0.6)
  expectEqual("changed color", game.describe(game.row.signs[2]),
    "circle 20, 0 0 0; circle 18.8, 0.2 0.4 0.6; circle 9.4, 0 0 0")
  game.pointAt(2)
  game.changeColor(2, 0.6, 0.4, 0.2)
  expectEqual("changed color while pointing", game.describe(game.row.signs[2]), "circle 23.6, 1 1 1; "
    .. "circle 20.8, 0 0 0; circle 20, 0 0 0; circle 18.8, 0.6 0.4 0.2; circle 9.4, 0 0 0")
  expectPointed("changed color while pointing", game, 2, "Uncommon | 4()", "0:s")
end

-- "Stays up to date", also while the player points at a sign

for _, order in ipairs(ORDERS) do
  local game = newRow(withOrder(order, { bags = { [0] = "cd-p", [1] = "r-" } }))
  game.openBags(ALL_BAGS)
  expectEqual("before the sale", game.read(), "Sell Price | 1() 31[] 50<>")
  game.setBags({ [0] = "cd--" })
  expectEqual("sold", game.read(), "Sell Price | 1() 31[]")
  expectEqual("sold, the sign of its rarity", game.brightness():match("^%S+ %S+ %S+ (%S+)"), "0.28") -- Poor

  game.pointAt("material")
  expectPointed("Reagents", game, "material", "Reagents | 81[]", "0:cd.. 1:..")
  game.setBags({ [0] = "cdl-" })
  expectPointed("loot while pointing", game, "material", "Reagents | 81[] 5<>", "0:cdl. 1:..")
  game.setBags({ [0] = "c-l-", [1] = "rd" })
  expectPointed("moved while pointing", game, "material", "Reagents | 81[] 5<>", "0:c.l. 1:.d")
  game.pointAway()
  expectEqual("moved, sum of everything", game.read(), "Sell Price | 1() 31[] 5<>")

  -- "The last item goes"
  game.pointAt("recipe")
  expectPointed("the only recipe", game, "recipe", "Recipes | 50[]", "0:.... 1:r.")
  game.setBags({ [1] = "-d" })
  expectPointed("the last item goes", game, "recipe", "Recipes | None in your bags", "0:____ 1:__")
  expectEqual("the last item goes, overlays", game.countOverlays(), 0)
  expectEqual("sounds of changes", #game.sounds, 0)
end

-- Requests of one frame are joined into one redraw, and a hidden row does nothing.
do
  local game = newRow({ bags = { [0] = "s" } })
  local sumUp, count = game.ns.sumUp, 0
  function game.ns.sumUp(...)
    count = count + 1
    return sumUp(...)
  end
  for _ = 1, 3 do game.ns.redrawPriceRow() end
  game.nextFrame()
  expectEqual("redraws of a hidden row", count, 0)
  game.openBags(ALL_BAGS)
  count = 0
  for _ = 1, 3 do game.ns.redrawPriceRow() end
  expectEqual("redraws in the same frame", count, 0)
  game.nextFrame()
  expectEqual("redraws on the next frame", count, 1)
  game.ns.redrawPriceRow()
  game.typeCommand()
  game.nextFrame()
  expectEqual("redraws after the row was hidden", count, 1)
  game.setBags({ [0] = "p" })
  expectEqual("redraws of a hidden row after a change in the bags", count, 1)
end

-- "Items still loading"

do
  local ALL_FAINT = (".28 "):rep(12):gsub("%.", "0."):sub(1, -2)
  local game = newRow({ bags = { [0] = "sabucdw" } })
  game.forget("ucw")
  game.openBags(ALL_BAGS)
  expectEqual("right after the login", game.read(), "Loading... | 25() at 0.65")
  game.pointAt("weapon") -- a green, a blue and a white one, whose price is missing
  expectPointed("pointing while loading", game, "weapon", "Weapons | 13() at 0.65", "0:s.b...w")
  game.pointAt("usable")
  expectPointed("a sign of which no price is known", game, "usable", "Consumables | Loading... at 0.65", "0:...u...")
  game.load("u", true)
  expectPointed("its price arrives", game, "usable", "Consumables | 10[] at 0.65", "0:...u...")
  game.pointAway()
  game.load("c", true) -- 27 times 3 silver
  expectEqual("two stacks of one item", game.read(), "Loading... | 25() 91[] at 0.65")
  game.load("w", false)
  expectEqual("a price never arrives", game.read(), "Loading... | 25() 91[] at 0.65")
  game.load("w", true)
  expectEqual("prices arrive", game.read(), "Sell Price | 26() 91[]")

  game = newRow({ bags = { [0] = "sh" } })
  game.forget("sh")
  game.openBags(ALL_BAGS)
  expectEqual("nothing is known yet", game.read(), "Sell Price | Loading... at 0.65")
  expectEqual("nothing is known yet, signs", game.brightness(), ALL_FAINT)
  game.pointAt("weapon")
  expectPointed("a sign that is faint only for that", game, "weapon", "Weapons | Loading... at 0.65", "0:s.")
  game.pointAway()
  game.load("s", true)
  expectEqual("the one price that was missing", game.read(), "Sell Price | 4()")
end

-- "Empty bags" and "What has no vendor price"
do
  local game = newRow({ bags = { [0] = "--" } })
  game.openBags(ALL_BAGS)
  expectEqual("empty bags", game.read(), "Sell Price | Bags are empty")
  game.setBags({ [0] = "h-" })
  expectEqual("a hearthstone arrives", game.read(), "Sell Price | No sell price")
  expectEqual("a hearthstone arrives, signs", game.brightness(),
    inTwoLines("0.28 0.28 0.28 0.28 0.28 0.28 0.28 1 0.28 0.28 0.28 0.28"))
  game.setBags({ [0] = "hq" })
  game.pointAt("quest")
  expectPointed("quest items", game, "quest", "Quest Items | No sell price", "0:.q")
end

-- "Which items are counted": the bags that are closed too, but not the keyring
do
  local game = newRow({ bags = { [-1] = "k", [0] = "s", [1] = "r" } })
  game.ns.putInRow("key", true)
  game.openBags(1, KEYRING)
  expectEqual("a closed bag, sum", game.read(), "Sell Price | 4() 50[]")
  game.pointAt(2)
  expectPointed("a closed bag", game, 2, "Uncommon | 4() 50[]", "0:s -1:.")
  game.pointAt("key")
  expectPointed("a key in the keyring", game, "key", "Key | None in your bags", "0:_ -1:_")
end

-- The looks. The row says the same with each of them.
for look, expected in pairs({ strong = "0:.s", frame = "0:.s", dark = "0:.s", off = "0:__", unknown = "0:.s" }) do
  local game = newRow({ bags = { [0] = "cs", [1] = "s" }, saved = { highlight = look } })
  game.openBags(1)
  game.pointAt(2)
  expectPointed("look " .. look, game, 2, "Uncommon | 8()", expected)
end

-- "Items that cannot be shown". Nothing tells of those in a bag that is not open.

do
  -- Of the first three windows two stand in the column on the right, and the third one in the next.
  local game = newRow({ bags = { [0] = "cwu-", [1] = "-", [2] = "s", [3] = "h", [4] = "n" } })
  game.openBags(1, 2, 3)
  game.pointAt(1)
  expectPointed("two items in closed bags", game, 1, "Common | 1() 95[]", "0:cwu. 1:. 2:.")
  game.pointAt("weapon")
  expectPointed("everything is visible", game, "weapon", "Weapons | 5()", "0:.w.. 1:. 2:s")
  game.closeBags(3)
  expectPointed("a bag closes while pointing", game, "weapon", "Weapons | 5()", "0:.w.. 1:.")

  -- "Bag opened": into the column beside the row, which stays where it is
  game = newRow({ bags = { [0] = "c", [1] = "s", [2] = "ch" } })
  game.openBags(1, 2)
  game.pointAt(1)
  expectPointed("before the bag opens", game, 1, "Common | 1() 20[]", "0:c 1:.")
  game.openBags(3)
  expectPointed("a bag opens", game, 1, "Common | 1() 20[]", "0:c 1:. 2:ch")

  -- "Replacement bag addon"
  local ONLY_GAME_WINDOWS = "Open the game's own bags to see these items light up. (gold) | left above 6"
  game = newRow({ bags = { [0] = "c" } })
  game.typeCommand()
  game.pointAt("material")
  expectPointed("without a bag window", game, "material", "Reagents | 60[]", "", ONLY_GAME_WINDOWS)
  game.hasBagAddon = true
  game.openBags(ALL_BAGS)
  expectPointed("with a bag addon", game, "material", "Reagents | 60[]", "0:_", ONLY_GAME_WINDOWS)
end

-- Without a bag window of the game a tooltip says why nothing lights up. It never hides the price, and stands below the
-- row where the client would push it down onto that.
for name, case in pairs({
  ["in the middle"] = { nil, "above" },
  ["with enough room above"] = { { 467.67, 610 }, "above" }, -- the row is 58 high and ends at 668, so 100 are free
  ["with too little room above"] = { { 467.67, 611 }, "below" },
  ["at the upper edge"] = { { 467.67, 710 }, "below" },
  ["in the lower left corner"] = { { 0, 0 }, "above" },
  ["in the upper right corner"] = { { 935.33, 710 }, "below" },
  ["with the signs in three lines"] = { nil, "above", size = 150 },
  ["with a larger interface"] = { { 400, 510 }, "below", interface = 1.15 }, -- of 667.83 there are 99.83 free
}) do
  local place = case[1] and { left = case[1][1], bottom = case[1][2] }
  local game = newRow({ bags = { [0] = "wb" }, interface = case.interface,
    saved = { panelPlace = place, rowSize = case.size } })
  game.typeCommand()
  for key, edge in pairs({ weapon = "left", [3] = "right" }) do
    game.pointAt(key)
    expectEqual(("tooltip %s, sign of %s"):format(name, key), game.hint(),
      ("Open the game's own bags to see these items light up. (gold) | %s %s 6"):format(edge, case[2]))
  end
  game.pointAt("armor")
  expectEqual("a sign without items, tooltip " .. name, game.hint(), "")
  game.openBags(1)
  game.pointAt("weapon")
  expectEqual("a bag is open, tooltip " .. name, game.hint(), "")
end

-- Beside LARGE the plate of the row begins at 617.25, so the second leaves no room there.
local NARROW_BANK, WIDE_BANK = { 16, 617, 650, 200 }, { 16, 618, 650, 200 }
local function newLarge(fields)
  fields = fields or {}
  fields.interface = 1.15
  local game = newRow(fields)
  game.windowHeights[ALL_BAGS], game.bagScale = HEIGHT_128, 0.9
  return game
end
-- A tooltip of someone else stays, whatever the row does.
for _, isPointing in ipairs({ true, false }) do
  local at = isPointing and ", which has come while pointing" or ""
  local game = newRow({ bags = { [0] = "c", [1] = "c", [2] = "s" } })
  game.typeCommand() -- without a bag, because only then the row has a tooltip of its own
  if isPointing then
    game.pointAt("material")
    assert(game.hint() ~= "", "the row has no tooltip")
  end
  game.takeTooltip()
  game.pointAway()
  expectEqual("the tooltip of a bag item" .. at, game.hint(), "Hearthstone")
  for name, act in pairs({
    ["a redraw"] = function() game.setBags({ [0] = "s" }) end, ["a bag opens"] = function() game.openBags(2) end,
    ["the row hides"] = function() game.typeCommand() end,
  }) do
    act()
    expectEqual(name .. at, game.hint(), "Hearthstone")
  end
end

-- A window lies over the row.
do
  local game = newRow({ bags = { [0] = "cs", [1] = "c", [2] = "c" } })
  game.openBags(1, 2)
  game.pointAt("material")
  game.takeTooltip()
  game.cover(true)
  expectPointed("a window covers the row", game, nil, "Sell Price | 5() 80[]", "0:__ 1:_", "Hearthstone")
  game.setBags({ [1] = "s" })
  expectPointed("a window covers the row, the bags change", game, nil, "Sell Price | 9() 20[]", "0:__ 1:_",
    "Hearthstone")
  game.openBags(3)
  expectPointed("a window covers the row, a bag opens", game, nil, "Sell Price | 9() 20[]", "0:__ 1:_ 2:_",
    "Hearthstone")
end

-- "The highlight ends", however it comes about, and it does not come back with the bags.
for _, order in ipairs(ORDERS) do
  for name, act in pairs({
    ["the command hides the row"] = function(game) game.typeCommand() end,
    ["Escape"] = function(game) game.escape() end,
    ["the bags close"] = function(game) game.closeBags(1, 2) end,
    ["the interface is hidden"] = function(game) game.showInterface(false) end,
    ["the mouse leaves"] = function(game) game.pointAway() end,
    ["a window opens over the row"] = function(game) game.cover(true) end,
    ["the sign is taken out"] = function(game)
      game.ns.putInRow("material", false)
      game.pointAway()
    end,
  }) do
    local game = newRow(withOrder(order, { bags = { [0] = "cs", [1] = "c" } }))
    game.openBags(1, 2)
    game.pointAt("material")
    expectEqual("before " .. name, game.look(), "0:c. 1:c")
    act(game)
    expectEqual(name .. ", overlays", game.countOverlays(), 0)
    -- The game may still say that the mouse comes to a sign of the hidden row.
    local sign = game.row.signs.material
    if not game.row:IsVisible() then sign.scripts.OnEnter(sign) end
    expectEqual(name .. ", overlays when a hidden sign is pointed at", game.countOverlays(), 0)
    game.pointAway()
    game.cover(false)
    game.showInterface(true)
    game.closeBags(1, 2)
    game.openBags(1, 2)
    expectEqual(name .. ", then the bags open again", game.look(), "0:__ 1:_")
    expectEqual(name .. ", then the bags open again, the sign", game.pointed(), nil)
  end

  -- The mouse still is where the sign was, and comes back with the interface.
  local game = newRow(withOrder(order, { bags = { [0] = "cs" } }))
  game.openBags(1)
  game.pointAt("material")
  game.showInterface(false)
  game.showInterface(true)
  game.nextFrame()
  expectPointed("the interface comes back with the mouse on the sign", game, "material", "Reagents | 60[]", "0:c.")
  game.reopen({ 1 }, { 1 }, true)
  expectEqual("a bag is swapped, in the same frame", game.look() == "0:__" or game.pointed() == "material", true)
  game.nextFrame()
  game.nextFrame()
  expectPointed("a bag is swapped under the mouse", game, "material", "Reagents | 60[]", "0:c.")
end

-- An error in the middle: whatever breaks, the bags are not left dark.
for name, act in pairs({
  ["leaving the sign"] = function(game) game.pointAway() end,
  ["the next sign"] = function(game) game.pointAt(2) end,
  ["a change in the bags"] = function(game) game.setBags({ [0] = "c-" }) end,
  ["a bag opens"] = function(game) game.openBags(2) end,
  ["the bags close"] = function(game) game.closeBags(1) end,
  ["the row hides"] = function(game) game.typeCommand() end,
  ["another Text Size"] = function(game) game.setTextSize(2) end,
}) do
  local game = newRow({ bags = { [0] = "cs", [1] = "c" } })
  game.openBags(1)
  game.pointAt("material")
  expectEqual("before an error", game.look(), "0:c.")
  game.hasError = true
  expectEqual("an error is raised: " .. name, pcall(act, game), false)
  expectEqual("overlays after an error: " .. name, game.countOverlays(), 0)
end

-- "The signs make room for the price". A sum of 17 letters with three coins is 128 + 4.2 wide.

-- "A thousand gold" and "Very large sum"
do
  local game = newRow({ bags = { [0] = "g" } })
  game.openBags(ALL_BAGS)
  expectWhere("a thousand gold", game, 925.33, 447, 430, 58)
  expectEqual("a thousand gold, form", game.form(), "2 beside")
  expectEqual("a thousand gold, middle", game.read(), "Sell Price | 1,234() 56[] 78<>")
  expectEqual("a thousand gold, letters", game.heights(), "10 20, 15 35")
end

-- "Largest text over one separate bag": 178 - 14 = 164 for the middle. The sum is 255 + 8.4 wide at 30, so its letters
-- are 30 x 164 / 263.4 = 18.68 high and fill the middle: 1.2453 times those of 15. 7 + 24 times that are 36.89, so the
-- row is 37 + 10 + 52 + 5 high. The middle of the name is 7 + 3 x 1.2453 below its upper edge, that of the sum
-- 7 + 18 x 1.2453.
do
  local game = newRow({ bags = { [0] = "g" }, textSize = 2 })
  game.openBags(1)
  expectWhere("largest text over one bag", game, 1177.33, 360, 178, 104)
  expectEqual("largest text over one bag, form", game.form(), "2 below")
  expectEqual("largest text over one bag, letters", game.heights(), "12.45 10.74, 18.68 29.41")
  expectEqual("largest text over one bag, free on each side", math.abs(tonumber(game.free())) < 0.01, true)
end

-- What gets too wide while the player points at a sign waits. With 11 signs one line has 106 for the middle.
local ONE_LINE, TWO_LINES = "1 beside", "2 beside"
local function newWaiting(order, fields)
  fields = fields or {}
  fields.saved = { rowSigns = withoutPoor() }
  fields.bags = fields.bags or { [0] = "sa--" }
  local game = newRow(withOrder(order, fields))
  game.openBags(ALL_BAGS)
  expectEqual("one line at first", game.form(), ONE_LINE)
  return game
end

-- "Richer while pointing"
for _, order in ipairs(ORDERS) do
  local game = newWaiting(order)
  game.pointAt("weapon")
  local places = game.places()
  game.setBags({ [0] = "sag-" })
  for _ = 1, 3 do
    expectEqual("richer while pointing, places", game.places(), places)
    expectPointed("richer while pointing", game, "weapon", "Weapons | 4()", "0:s...")
    game.nextFrame()
  end
  local SMALLER = "10 10, 12.07 25" -- the sum of 127.5 + 4.2 has to fit into 106: 15 x 106 / 131.7
  game.pointAt(5)
  expectEqual("richer while pointing, the sum of a sign", game.heights(), SMALLER)
  expectEqual("richer while pointing, places on another sign", game.places(), places)
  game.moveTo(game.row.middle)
  expectEqual("no sign any more, places in the same frame", game.places(), places)
  expectEqual("no sign any more, sum in the same frame", game.read(), "Sell Price | 1,250() 56[] 78<>")
  expectEqual("no sign any more, letters in the same frame", game.heights(), SMALLER)
  game.nextFrame()
  expectEqual("no sign any more, form", game.form(), TWO_LINES)
  expectWhere("no sign any more", game, 925.33, 447, 430, 58)
  expectEqual("no sign any more, letters", game.heights(), "10 20, 15 35")
end

-- "From one sign to the next", with frames in between or none, and loot on the way
for _, order in ipairs(ORDERS) do
  for _, frames in ipairs({ 0, 1, 2 }) do
    local game = newWaiting(order)
    game.pointAt("weapon")
    local places = game.places()
    game.setBags({ [0] = "sag-" })
    for _, key in ipairs({ "armor", "usable", "material", "recipe", "quest" }) do
      game.pointAt(key)
      for _ = 1, frames do game.nextFrame() end
      if key == "material" then game.setBags({ [0] = "sagl" }) end
      expectEqual("from one sign to the next, at " .. key, game.places(), places)
      expectEqual("from one sign to the next, the sign", game.pointed(), key)
    end
    game.pointAway()
    game.nextFrame()
    expectEqual("away from all signs", game.form(), TWO_LINES)
  end
end

-- The bank opens meanwhile, or the player talks to a vendor. The bags do not move, so no sign does either.
for _, order in ipairs(ORDERS) do
  local game = newWaiting(order)
  game.pointAt("weapon")
  local places = game.places()
  game.setBags({ [0] = "sag-" })
  game.meet()
  game.openBank(16, 700, 650, 200)
  expectEqual("the bank opens while the row waits, places", game.places(), places)
  expectPointed("the bank opens while the row waits", game, "weapon", "Weapons | 4()", "0:s...")
  game.pointAway()
  game.nextFrame()
  expectEqual("the bank has opened, and no sign any more", game.form(), TWO_LINES)
end

-- It was too wide only for a while.
do
  local game = newWaiting({})
  game.pointAt("weapon")
  game.setBags({ [0] = "sag-" })
  game.setBags({ [0] = "sa--" })
  game.pointAway()
  game.nextFrame()
  expectEqual("too wide only while pointing", game.form(), ONE_LINE)
end

-- Loot while the mouse is elsewhere in the row, and away from it
for name, point in pairs({
  ["on the price"] = function(game) game.moveTo(game.row.middle) end, ["away"] = function() end,
}) do
  local game = newWaiting({})
  point(game)
  game.setBags({ [0] = "sag-" })
  expectEqual("richer with the mouse " .. name, game.form(), TWO_LINES)
end

-- "A bag opens while pointing": the row hangs on the highest bag of the column, so it goes up by 228.
for _, order in ipairs(ORDERS) do
  local game = newRow(withOrder(order, { bags = { [0] = "s", [1] = "s", [2] = "s" } }))
  game.openBags(1)
  game.pointAt("weapon")
  expectPointed("before a bag opens", game, "weapon", "Weapons | 12()", "0:s")
  game.reopen({}, { 2 })
  expectWhere("a bag opens while pointing, in the same frame", game, 1177.33, 588, 178, 98)
  expectPointed("a bag opens while pointing, in the same frame", game, nil, "Sell Price | 12()", "0:_ 1:_")
  for _ = 1, 2 do
    game.nextFrame()
    expectWhere("a bag opens while pointing", game, 1177.33, 588, 178, 98)
    expectPointed("a bag opens while pointing", game, nil, "Sell Price | 12()", "0:_ 1:_")
  end

  -- A bag gets one line of slots more. The mouse, 2 below the upper edge of the first sign, is then 8 above the lower
  -- edge of the one below it: 57 - 2 - 42 = 13 from the lower edge of the row, and that line begins 5 above it.
  game = newRow(withOrder(order, { bags = { [0] = "sp" } }))
  game.openBags(1)
  game.pointAt("weapon", 0, 10)
  expectPointed("before the bag grows", game, "weapon", "Weapons | 4()", "0:s.")
  game.windowHeights[1] = game.windowHeights[1] + LINE_OF_SLOTS
  for _ = 1, 3 do
    game.layOut()
    expectWhere("the bag grows", game, 1177.33, 402, 178, 98)
    expectPointed("the bag grows, and another sign is under the mouse", game, 0, "Poor | 50<>", "0:.p")
  end
end

-- "Richer and another bag at once": the reagent bag opens beside combined bags, so the row stays above them.
for _, order in ipairs(ORDERS) do
  local game = newWaiting(order)
  game.pointAt("weapon")
  game.setBags({ [0] = "sag-" })
  expectEqual("richer, and no bag has opened yet", game.form(), ONE_LINE)
  game.reopen({}, { REAGENT_BAG })
  expectEqual("richer and another bag at once", game.form(), TWO_LINES)
  expectWhere("richer and another bag at once", game, 925.33, 447, 430, 58)
  game.nextFrame()
  expectEqual("richer and another bag at once, a frame later", game.form(), TWO_LINES)
  local sign = game.row.signs[game.pointed()]
  assert(sign == nil or sign:IsMouseOver(), "a sign is pointed at that is not under the mouse")
end

-- "Poorer again": two lines stay until the row opens anew, a bag opens or closes, or a setting changes. Defaults
-- would also bring the twelfth sign back, for which one line is never enough at 100%, or change the size. So there
-- nothing is chosen, and only the room can change the lines: at a Text Size of 200% the sum is 255 + 8.4 wide, and
-- beside two lines of signs the middle has 226, beside three 274.
for name, act in pairs({
  ["the row opens anew"] = function(game)
    game.typeCommand()
    game.typeCommand()
  end,
  ["the bags open anew"] = function(game)
    game.closeBags(ALL_BAGS)
    game.openBags(ALL_BAGS)
  end,
  ["another bag opens"] = function(game) game.openBags(REAGENT_BAG) end,
  ["the text size changes"] = function(game) game.setTextSize(0.8571) end,
  ["colorblind mode changes"] = function(game) game.setColorblind(true) end,
  ["the size changes"] = function(game) game.ns.setRowSize(90) end,
  ["a sign is taken out"] = function(game) game.ns.putInRow("recipe", false) end,
  ["the settings are reset"] = function(game) game.ns.resetRowSettings() end,
}) do
  local isReset = name == "the settings are reset"
  local before, after = isReset and "3 beside" or TWO_LINES, isReset and TWO_LINES or ONE_LINE
  local game = newRow({
    bags = { [0] = "sg" }, textSize = isReset and 2 or 1, saved = not isReset and { rowSigns = withoutPoor() } or nil,
  })
  game.openBags(ALL_BAGS)
  game.setBags({ [0] = "s-" })
  expectEqual("poorer again, sum", game.read(), "Sell Price | 4()")
  game.ns.redrawPriceRow()
  game.nextFrame()
  game.meet() -- a vendor
  expectEqual("poorer again", game.form(), before)
  game.openBank(16, 400, 650, 200)
  expectEqual("poorer again, and the bank opens", game.form(), before)
  act(game)
  expectEqual("poorer again, until " .. name, game.form(), after)
end

-- "Colorblind mode" and Text Size beside an open row, at once. 105 + 4.2 with coins, 83 with letters, and 106 for the
-- middle in one line
do
  local game = newRow({ bags = { [0] = "i" }, saved = { rowSigns = withoutPoor() } })
  game.openBags(ALL_BAGS)
  expectEqual("coins", game.read() .. ", " .. game.form(), "Sell Price | 12() 34[] 56<>, 2 beside")
  game.setColorblind(true)
  expectEqual("colorblind mode on", game.read() .. ", " .. game.form(), "Sell Price | 12g 34s 56c, 1 beside")
  game.setColorblind(false)
  expectEqual("colorblind mode off", game.read() .. ", " .. game.form(), "Sell Price | 12() 34[] 56<>, 2 beside")

  -- "Only the letters": "None in your bags" is 122 wide at 14.29. Two lines of signs are 58 high. The middle of the
  -- name is 9 x 1.4286 above that of the row, and that of the sum 6 x 1.4286 below it.
  game = newRow({ bags = { [0] = "s" }, saved = { rowSigns = withoutPoor() } })
  game.openBags(ALL_BAGS)
  game.pointAt("weapon") -- 19 above the lower edge of the row. A setting does not wait
  game.setTextSize(1.4286)
  expectPointed("a larger text while pointing, the second line is there now", game, "material",
    "Reagents | None in your bags", "0:_")
  game.pointAway()
  expectWhere("a larger text", game, 925.33, 447, 430, 58)
  expectEqual("a larger text, form", game.form(), TWO_LINES)
  expectEqual("a larger text, letters", game.heights(), "14.29 16.14, 21.43 37.57")
  expectEqual("a larger text, size of a sign", game.place(game.row.signs.weapon), "5 5 24 24")
  expectEqual("a larger text, the circle of a sign", game.describe(game.row.signs.armor):match("^circle (%S+),"), "20")
end

-- "Which signs are in the row", with a choice that changes beside the open row. The sum of 105 + 4.2 needs two lines of
-- signs, also with 11 of them.

do
  local game = newRow({ bags = { [0] = "srui" } })
  local ns = game.ns
  game.openBags(ALL_BAGS)
  local recipePlace = game.place(game.row.signs.recipe)
  ns.putInRow("recipe", false)
  expectEqual("Recipes taken out", game.names(), -- line by line
    "Weapons, Armor, Consumables, Poor, Common, Uncommon, Reagents, Quest Items, Rare, Epic, Legendary")
  expectEqual("Quest Items stands where Recipes was", game.place(game.row.signs.quest), recipePlace)
  expectEqual("the same sum", game.read(), "Sell Price | 16() 94[] 56<>")
  expectEqual("the row stays above the bags", game.anchor(), "BOTTOMLEFT of 0 at TOPLEFT 0 12")

  ns.putInRow("recipe", true)
  for _, key in ipairs(TYPES) do ns.putInRow(key, true) end
  expectEqual("all 19 signs", #game.getSigns(), 19)
  expectWhere("all 19 signs", game, 925.33, 447, 430, 58) -- 7 and 3 columns
  expectEqual("all 19 signs, form", game.form(), TWO_LINES)
  expectEqual("all 19 signs, middle", game.place(game.row.middle), "183 0 130 58")
  local own = game.getSigns()
  for index = 2, #own do
    local _, right, top = game.edgesOf(own[index - 1].sign)
    local left, _, nextTop = game.edgesOf(own[index].sign)
    assert(left >= right - 0.001 or nextTop < top, "two signs overlap")
  end

  for _, key in ipairs(TYPES) do ns.putInRow(key, false) end
  for quality = 0, 5 do ns.putInRow(quality, false) end
  expectEqual("no sign", #game.getSigns(), 0)
  expectWhere("no sign", game, 925.33, 447, 430, 38)
  expectEqual("no sign, middle", game.read(), "Sell Price | 16() 94[] 56<>")
  expectEqual("no sign, the gear", game.place(game.row.gear) .. " " .. tostring(game.row.gear:IsVisible()),
    "402 10 24 24 true")

  -- With a smaller sum the 11 signs that are left stand in one line, and the row gets lower.
  game = newRow({ bags = { [0] = "sru" } })
  game.openBags(ALL_BAGS)
  expectWhere("before Recipes is taken out, a small sum", game, 925.33, 447, 430, 58)
  game.ns.putInRow("recipe", false)
  expectWhere("Recipes taken out, a small sum", game, 925.33, 447, 430, 38)
  expectEqual("Recipes taken out, a small sum, signs", game.names(),
    "Weapons, Armor, Consumables, Reagents, Quest Items, Poor, Common, Uncommon, Rare, Epic, Legendary")
  expectEqual("Recipes taken out, a small sum, Quest Items", game.place(game.row.signs.quest), "101 7 24 24")
  expectEqual("the same small sum", game.read(), "Sell Price | 4() 60[]")

  -- "A later version": it knows a sign more.
  game = newRow({ bags = { [0] = "s" }, saved = { rowSigns = { recipe = false, key = true, pet = true } } })
  game.openBags(ALL_BAGS)
  expectEqual("choices for the old signs, in the game", game.names(), inTwoLines(
    "Weapons, Armor, Consumables, Reagents, Quest Items, Key, Poor, Common, Uncommon, Rare, Epic, Legendary", ", "))
end

-- A sign is taken out under the mouse. The one that takes its place counts as soon as the game says so. The sum needs
-- two lines of signs before and afterwards.
for _, order in ipairs(ORDERS) do
  local game = newRow(withOrder(order, { bags = { [0] = "srqi" } }))
  game.openBags(ALL_BAGS)
  game.pointAt("recipe")
  expectPointed("before a sign is taken out", game, "recipe", "Recipes | 50[]", "0:.r..")
  game.ns.putInRow("recipe", false)
  expectPointed("taken out under the mouse", game, nil, "Sell Price | 16() 84[] 56<>", "0:____")
  game.nextFrame()
  expectPointed("taken out under the mouse, a frame later", game, "quest", "Quest Items | No sell price", "0:..q.")
end

-- A setting that changes while the row is closed counts when it opens.
do
  local game = newRow({ bags = { [0] = "s" } })
  game.openBags(ALL_BAGS)
  game.closeBags(ALL_BAGS)
  game.ns.putInRow("weapon", false)
  game.ns.setRowSize(80)
  expectEqual("a setting opens nothing", game.row:IsShown(), false)
  game.openBags(ALL_BAGS)
  expectEqual("changed while closed", #game.getSigns(), 11)
  expectWhere("changed while closed", game, 925.33, 447, 430, 30.4)
end

-- Place and scale beside the bags. tests/row_layout_test.lua says how the edges of the bags come about: they begin 85
-- above the lower edge of the screen and 10 before the right one, columns are 11 apart and the bags in one 8.

local function expectSpot(name, game, anchor, ...)
  expectEqual(name .. ", what it hangs on", game.anchor(), anchor)
  expectWhere(name, game, ...)
end

for interface, left in pairs({ [0.64] = 2133.33 - 440, [1] = 925.33, [1.15] = 747.25 }) do
  local game = newRow({ bags = { [0] = "s" }, interface = interface })
  game.openBags(ALL_BAGS)
  expectSpot("interface at " .. interface, game, "BOTTOMLEFT of 0 at TOPLEFT 0 12", left, 447, 430, 58)
end

-- "Another bag on top": 263 + 85, then 220 + 8 more. With another 136 + 8 only 48 are free. Without a second column the
-- row stands left of the bags, and above it as soon as there is one: 85 + 136 = 221
do
  local game = newRow({ bags = { [0] = "s" } })
  game.windowHeights[3], game.windowHeights[4] = HEIGHT_8, HEIGHT_8
  game.openBags(1)
  expectSpot("the backpack", game, "BOTTOMLEFT of 1 at TOPLEFT 0 12", 1177.33, 360, 178, 98)
  game.openBags(2)
  expectSpot("another bag on top", game, "BOTTOMLEFT of 2 at TOPLEFT 0 12", 1177.33, 588, 178, 98)
  game.openBags(3)
  expectSpot("no room on top, and no other column", game, "TOPRIGHT of 3 at TOPLEFT -11 0", 988.33, 622, 178, 98)
  game.openBags(4)
  expectSpot("no room on top", game, "BOTTOMLEFT of 4 at TOPLEFT 0 12", 988.33, 233, 178, 98)
  game.closeBags(4)
  game.closeBags(3)
  expectSpot("both closed again", game, "BOTTOMLEFT of 2 at TOPLEFT 0 12", 1177.33, 588, 178, 98)

  -- "The first column is full": the backpack and three bags of 8 slots reach 780 of 768. Without the fourth one the row
  -- would be higher than the screen beside them, so the client holds its plate at the edge: 768 - 2 - 98 = 668. This is
  -- also "At the upper edge of the screen".
  game = newRow({ bags = { [0] = "s" } })
  for index = 2, 5 do game.windowHeights[index] = HEIGHT_8 end
  game.openBags(1, 2, 3, 4)
  expectSpot("a column higher than the screen", game, "TOPRIGHT of 4 at TOPLEFT -11 0", 988.33, 668, 178, 98)
  expectEqual("at the upper edge of the screen, the plate", join(game.plateEdges()), "986.3 1168 768 666")
  game.openBags(5)
  expectSpot("the first column is full", game, "BOTTOMLEFT of 5 at TOPLEFT 0 12", 988.33, 233, 178, 98)
end

-- "Too large for the room": 85 + 518 = 603 of 667.83. 12 + 58 + 2 do not fit there, 12 + 1.8 + 38 x .9 do. With 56
-- slots there is enough room for the 82 x 1.5 of three lines of signs.
do
  local game = newRow({ bags = { [0] = "s" }, interface = 1.15, saved = { rowSize = 150 } })
  game.windowHeights[ALL_BAGS] = HEIGHT_96
  game.openBags(ALL_BAGS)
  expectSpot("too large for the room", game, "BOTTOMLEFT of 0 at TOPLEFT 0 13.33", 747.25, 615, 430, 34.2)
  expectEqual("the choice stays", game.ns.getRowSize(), 150)
  game.windowHeights[ALL_BAGS] = HEIGHTS[ALL_BAGS]
  game.layOut()
  expectSpot("enough room again", game, "BOTTOMLEFT of 0 at TOPLEFT 0 8", 747.25, 447, 430, 123)
end

-- "The game shrinks the bags": to 430 x .75 = 322.5 and 518 x .75 = 388.5
do
  local game = newRow({ bags = { [0] = "s" } })
  game.windowHeights[ALL_BAGS] = HEIGHT_96
  game.openBags(ALL_BAGS)
  expectWhere("before the game shrinks the bags", game, 925.33, 615, 430, 58)
  game.bagScale = 0.75
  game.putBank(16, 700, 650, 200)
  game.layOut()
  expectSpot("the game shrinks the bags", game, "BOTTOMLEFT of 0 at TOPLEFT 0 16", 1032.83, 485.5, 322.5, 43.5)
  game.ns.setRowSize(80)
  expectWhere("never below 75% of the interface", game, 1032.83, 485.5, 322.5, 43.5)
end

-- "The minimap" has the strata LOW, and the row a higher one. 80 slots reach up to it.
do
  local game = newRow({ bags = { [0] = "s" } })
  game.windowHeights[ALL_BAGS] = HEIGHT_80
  game.openBags(ALL_BAGS)
  expectWhere("up to the minimap", game, 925.33, 531, 430, 58)
  expectEqual("in front of the minimap", game.row.strata, "MEDIUM")
end

-- The keyring counts as a window here: beside combined bags, and alone, 85 + 178 high
do
  local game = newRow({ bags = { [-1] = "k", [0] = "s" } })
  game.openBags(ALL_BAGS, KEYRING)
  expectSpot("the keyring beside combined bags", game, "BOTTOMLEFT of 0 at TOPLEFT 0 12", 925.33, 447, 430, 58)
  game.closeBags(ALL_BAGS)
  game.typeCommand()
  expectSpot("only the keyring", game, "BOTTOMLEFT of 7 at TOPLEFT 0 12", 1177.33, 275, 178, 98)
end

-- "No room above the bags": 128 slots at 115%, which the game shrinks to 90%: 387 by 579.6, up to 664.6. The row is
-- 160.2 wide and 98 x .9 = 88.2 high.
local LEFT_OF_LARGE = { "TOPRIGHT of 0 at TOPLEFT -12.22 0", 619.05, 576.4, 160.2, 88.2 }
-- Over the bags at 75%: 160.2 / .75 = 213.6 wide and 98 high in its own units, so 73.5 high, with its plate at the edge
-- of the screen: 667.83 - 1.5 - 73.5
local OVER_LARGE = { "BOTTOMLEFT of 0 at TOPLEFT 0 16", 790.25, 592.83, 160.2, 73.5 }
do
  local game = newLarge({ bags = { [0] = "s" } })
  game.openBags(ALL_BAGS)
  expectSpot("very large bags", game, unpack(LEFT_OF_LARGE))
  expectEqual("very large bags, form", game.form(), "2 below")
  game.openBank(unpack(NARROW_BANK))
  expectSpot("the bank opens, with room beside it", game, unpack(LEFT_OF_LARGE))
  game.openBank(unpack(WIDE_BANK)) -- nothing tells the bags to move, so only the bank does
  expectSpot("no room at any side", game, unpack(OVER_LARGE))
  local _, right = game.edgesOf(game.row)
  assert(right <= (game.edgesOf(game.findCoin(ALL_BAGS))), "the row covers the coin or the X, which is right of it")
  game.openBank(16, 618, 500, 200)
  expectSpot("a bank that is lower than the row", game, unpack(OVER_LARGE))
  game.putBank(nil)
  game.layOut()
  expectSpot("the bank closes", game, unpack(LEFT_OF_LARGE))

  -- "Room again": the backpack and another bag, which is 208 high here, up to 85 + 263 + 8 + 208 = 564. 667.83 - 564
  -- leave 103.83 above them, which is enough for 90%: 12 + 1.8 + 88.2.
  game.bagScale = 1
  game.windowHeights[2] = 208
  game.reopen({ ALL_BAGS }, { 1, 2 })
  game.nextFrame()
  expectSpot("room again", game, "BOTTOMLEFT of 2 at TOPLEFT 0 13.33", 999.25, 576, 178, 88.2)
end

-- Bags that another addon has moved to the left, after the row has looked. From 420 to 807, so there is no room left of
-- them beside a bank that ends at 400, and right of them only up to the action bars: 818 + 160.2 + 1.8 = 980
for barWidth, spot in pairs({
  [0] = { "TOPLEFT of 0 at TOPRIGHT 12.22 0", 818, 576.4, 160.2, 88.2 },
  [207] = { "TOPLEFT of 0 at TOPRIGHT 12.22 0", 818, 576.4, 160.2, 88.2 }, -- they begin at 980.25
  [208] = { "BOTTOMLEFT of 0 at TOPLEFT 0 16", 420, 592.83, 160.2, 73.5 },
}) do
  local game = newLarge({ bags = { [0] = "s" } })
  game.barWidth = barWidth
  game.putBank(16, 400, 650, 200)
  function game.otherAddon() game.move(ALL_BAGS, 420 / 0.9, 85 / 0.9) end
  game.openBags(ALL_BAGS)
  game.layOut()
  expectSpot("moved by another addon, action bars of " .. barWidth, game, unpack(spot))
end
do
  local game = newRow({ bags = { [0] = "s" } })
  game.openBags(1)
  local looks = game.layOut()
  function game.otherAddon() game.move(1, 100, 500) end -- up to 763, and 189 are too many on the left
  expectEqual("looks after one layout as after three", game.layOut(), looks)
  expectSpot("another addon moves the bag after us", game, "TOPLEFT of 1 at TOPRIGHT 11 0", 289, 665, 178, 98)
end

-- Places that only another addon gives the bags
do
  -- The backpack stands on top of the other bag. 45 are free above it: 768 - 723
  local game = newRow({ bags = { [0] = "s" } })
  function game.otherAddon()
    game.move(1, 1177.33, 460)
    game.move(2, 1177.33, 85)
  end
  game.openBags(1, 2)
  game.layOut()
  expectSpot("the backpack on top", game, "TOPRIGHT of 1 at TOPLEFT -11 0", 988.33, 625, 178, 98)

  -- The bank reaches 1 over the left edge of the bag, so the row has no room above it, and none on the left. 405 - 98
  game = newRow({ bags = { [0] = "s" } })
  function game.otherAddon() game.move(1, 600, 142) end
  game.openBags(1)
  game.layOut()
  expectSpot("a bag in the middle", game, "BOTTOMLEFT of 1 at TOPLEFT 0 12", 600, 417, 178, 98)
  game.openBank(16, 601, 700, 407)
  expectSpot("the bank is in the way above", game, "TOPLEFT of 1 at TOPRIGHT 11 0", 789, 307, 178, 98)
end

-- "Size of the row", changed beside open bags, at once. Above combined bags: 430 / size wide in its own units. The 85
-- of the words fit beside one line of signs down to 477.8 for 90%, beside two down to 344 for 125%, and at 150% beside
-- three: 286.67 - 60 - 96 = 130.67. These are 38, 58 and 82 high, times the size.
-- Above one bag the price is always above the signs, of which 7, 6, 6, 5, 4 and 3 fit into a line: 2, 2, 2, 4, 4 and 4
-- lines, which makes 31 + 10 + 48 or 96 + 4 + 5 = 98 or 146.
for size, case in pairs({
  [80] = { 30.4, "1 beside", 78.4, "2 below" }, [90] = { 34.2, "1 beside", 88.2, "2 below" },
  [100] = { 58, "2 beside", 98, "2 below" }, [110] = { 63.8, "2 beside", 160.6, "4 below" },
  [125] = { 72.5, "2 beside", 182.5, "4 below" }, [150] = { 123, "3 beside", 219, "4 below" },
}) do
  for index, bag in pairs({ [ALL_BAGS] = { 925.33, 447, 430 }, [1] = { 1177.33, 360, 178 } }) do
    local name = ("size %d above window %d"):format(size, index)
    local isSeparate = index == 1
    local anchor = ("BOTTOMLEFT of %d at TOPLEFT 0 %s"):format(index, join(12 / (size / 100)))
    local game = newRow({ bags = { [0] = "s" } })
    game.openBags(index)
    if size == 100 then game.ns.setRowSize(80) end
    game.ns.setRowSize(size)
    for _, at in ipairs({ ", at once", ", after a login" }) do
      expectSpot(name .. at, game, anchor, bag[1], bag[2], bag[3], case[isSeparate and 3 or 1])
      expectEqual(name .. at .. ", form", game.form(), case[isSeparate and 4 or 2])
      local left, right = game.edgesOf(game.row.signs.weapon)
      expectEqual(name .. at .. ", width of a sign on the screen", join(right - left), join(24 * size / 100))
      local gearLeft, gearRight = game.edgesOf(game.row.gear)
      expectEqual(name .. at .. ", width of the gear", join(gearRight - gearLeft), join(24 * size / 100))
      game.heights() -- stops if a text does not fit

      -- "Another character"
      game = newRow({ bags = { [0] = "s" }, saved = game.db })
      game.openBags(index)
    end
  end
end

-- Without a bag window, 430 wide at every size: in the middle of the width, its lower edge 440 below the upper one of
-- the screen
for size, height in pairs({ [100] = 58, [150] = 123 }) do
  local game = newRow({ bags = { [0] = "s" }, saved = { rowSize = size } })
  game.typeCommand()
  expectWhere("without a bag window, size " .. size, game, 467.67, 328, 430, height)
  game.openBags(ALL_BAGS)
  expectWhere("then the bags open, size " .. size, game, 925.33, 447, 430, height)
end

-- "The row without a bag window of the game": its place, the drag, the hint, the right-click, and the cursor

local IN_THE_MIDDLE = { 467.67, 328, 430, 58 } -- 1365.33 / 2 - 215, and 768 - 440
local TO_MOVE, RESET = "BOTTOM at TOP 0 6 Drag to move", "\n<Right-click to reset> (green)"
-- What the second price is and where it comes from, with the first line as a title or below other lines
local AUCTION_LINES = "\nThe market value of your items, before the auction house takes its cut. (gold)\n"
  .. "Leaves out soulbound and gray items, and items without an auction price. (gold)\n\n"
  .. "Pricing data from TradeSkillMaster (white)\ntradeskillmaster.com (white)"
local AUCTION_HINT, AUCTION_BELOW = "Auction" .. AUCTION_LINES, "\n\nAuction (white)" .. AUCTION_LINES
local MOVE_CURSOR = "UI_MOVE_CURSOR"
local WIDE_SUM = "g" -- needs a second line for 11 signs, see "The signs make room for the price"
local function savedAt(left, bottom, size)
  return { panelPlace = { left = left, bottom = bottom }, rowSize = size }
end
-- Opens the row by command. That is also how it is with an addon that replaces the game's bags.
-- hasTSM: whether there is a second price
local function commandGame(fields, hasTSM)
  fields.bags = fields.bags or { [0] = "s-" }
  local game = newRow(fields)
  if hasTSM then game.tsm.run() end
  game.typeCommand()
  return game
end
-- where: left, bottom, width and height. saved: as game.savedPlace writes it
local function expectPlace(name, game, where, saved)
  expectWhere(name, game, unpack(where))
  expectEqual(name .. ", saved", game.savedPlace(), saved)
  expectEqual(name .. ", follows the mouse", game.row.isMoving or false, false)
end

-- "Dragging it": to every corner, at every size. The row is as high as in the table at "Size of the row", and always
-- 430 wide. Beyond the screen the client holds it with its plate, which reaches 2 beyond it, times the size:
-- 1365.33 - 430 = 935.33 without that. The interface at 115% has 1187.25 by 667.83.
for _, order in ipairs(ORDERS) do
  for size, height in pairs({ [80] = 30.4, [100] = 58, [150] = 123 }) do
    local plate = 2 * size / 100
    local right, top = 4096 / 3 - 430 - plate, 768 - height - plate
    for corner, case in pairs({
      ["the lower left one"] = { -40, -30, plate, plate }, ["the upper right one"] = { 2000, 2000, right, top },
      ["the upper left one"] = { -40, 2000, plate, top }, ["the lower right one"] = { 2000, -30, right, plate },
      ["none"] = { 300, 200, 300, 200 },
    }) do
      local name = ("dragged to a corner, %s, size %d"):format(corner, size)
      local where, saved = { case[3], case[4], 430, height }, join(case[3], case[4])
      local game = commandGame(withOrder(order, { saved = { rowSize = size } }))
      expectPlace(name .. ", before", game, { 467.67, 328, 430, height }, nil)
      game.moveTo(game.row.middle)
      expectEqual(name .. ", picked up", game.pickUp(), true)
      game.carry(400, 300)
      expectWhere(name .. ", on the way", game, 400, 300, 430, height)
      expectEqual(name .. ", saved on the way", game.savedPlace(), nil)
      game.carry(case[1], case[2])
      game.letGo()
      expectPlace(name, game, where, saved)
      local plateLeft, plateRight, plateTop, plateBottom = game.plateEdges()
      assert(plateLeft > -0.001 and plateRight < 4096 / 3 + 0.001 and plateTop < 768.001 and plateBottom > -0.001,
        name .. ": the plate is not on the screen")
      game.nextFrame()
      expectPlace(name .. ", a frame later", game, where, saved)
      expectEqual(name .. ", sounds", #game.sounds, 0)
      game.typeCommand()
      game.typeCommand()
      expectPlace(name .. ", opened again", game, where, saved)
      game = commandGame({ saved = game.db })
      expectPlace(name .. ", after a login", game, where, saved)

      -- "Keeps" it beside the bags too
      game.openBags(ALL_BAGS)
      expectWhere(name .. ", above the bags", game, 925.33, 447, 430, height)
      game.closeBags(ALL_BAGS)
      game.typeCommand()
      expectPlace(name .. ", without the bags again", game, where, saved)
    end
  end
end
do
  local game = commandGame({ interface = 1.15, saved = { rowSize = 150 } })
  game.drag(600, 100)
  expectPlace("dragged at an interface scale of 115%", game, { 600, 100, 430, 123 }, "600 100")
end

-- It grows upward, also in the corner and while it is carried. Saved is its lower left corner, whatever its size.
do
  local game = commandGame({ saved = { rowSigns = withoutPoor() } })
  expectWhere("before a wide sum", game, 467.67, 328, 430, 38)
  game.drag(300, 200)
  game.setBags({ [0] = "sg" })
  expectPlace("a wide sum after a drag", game, { 300, 200, 430, 58 }, "300 200")
  -- 128 + 4.2 for the sum are too many beside three lines of signs: 286.67 - 60 - 96 = 130.67. The price stands above
  -- two lines, 98 x 1.5 high.
  game.ns.setRowSize(150)
  expectPlace("another size after a drag", game, { 300, 200, 430, 147 }, "300 200")

  game = commandGame({ saved = { rowSigns = withoutPoor() } })
  game.moveTo(game.row.middle)
  game.pickUp()
  game.carry(500, 400)
  game.setBags({ [0] = "sg" })
  expectWhere("a wide sum during a drag", game, 500, 400, 430, 58)
  expectEqual("a wide sum during a drag, middle", game.read(), "Sell Price | 1,238() 56[] 78<>")
  game.carry(200, 100)
  game.letGo()
  expectPlace("a wide sum during a drag, dropped", game, { 200, 100, 430, 58 }, "200 100")
end

-- "A place from the old panel", which was narrower, or one from a larger screen: the client holds the row with its
-- plate on this one, and the place stays saved. So does one in the very corner, where the row stood before it had this
-- plate.
for name, case in pairs({
  ["the panel at the right edge"] = { savedAt(1100, 20), { 933.33, 20, 430, 58 }, "1100 20" },
  ["beyond the screen"] = { savedAt(2300, 1200), { 933.33, 708, 430, 58 }, "2300 1200" },
  ["beyond the screen, size 80"] = { savedAt(2300, 1200, 80), { 933.73, 736, 430, 30.4 }, "2300 1200" },
  ["beyond the screen, size 150"] = { savedAt(2300, 1200, 150), { 932.33, 642, 430, 123 }, "2300 1200" },
  ["below the screen"] = { savedAt(-50, -60), { 2, 2, 430, 58 }, "-50 -60" },
  ["in the corner"] = { savedAt(0, 0), { 2, 2, 430, 58 }, "0 0" },
}) do
  expectPlace(name, commandGame({ saved = case[1] }), case[2], case[3])
end

-- What cannot be used counts as no place and stays saved until the player drags the row.
for name, saved in pairs({
  ["a number"] = 3, ["a word"] = "300 200", ["nothing in it"] = {}, ["no left"] = { bottom = 200 },
  ["no bottom"] = { left = 300 }, ["left is a text"] = { left = "300", bottom = 200 },
  ["bottom is a text"] = { left = 300, bottom = "200" },
}) do
  name = "damaged place, " .. name
  local game = commandGame({ saved = { panelPlace = saved } })
  expectWhere(name, game, unpack(IN_THE_MIDDLE))
  game.moveTo(game.row.middle)
  expectEqual(name .. ", hint", game.readTooltip(), TO_MOVE)
  expectEqual(name .. ", right-click", game.click("RightButton"), "grip")
  expectEqual(name .. ", sounds", #game.sounds, 0)
  expectEqual(name .. ", still saved", game.db.panelPlace, saved)
  game.drag(300, 200)
  expectPlace(name .. ", dragged", game, { 300, 200, 430, 58 }, "300 200")
end

-- The client has no place to tell for the carried row.
do
  local game = commandGame({ saved = savedAt(300, 200) })
  game.moveTo(game.row.middle)
  game.pickUp()
  local getLeft, getBottom = game.row.GetLeft, game.row.GetBottom
  game.row.GetLeft, game.row.GetBottom = function() end, function() end
  game.letGo()
  game.row.GetLeft, game.row.GetBottom = getLeft, getBottom
  expectPlace("no place to tell", game, { 300, 200, 430, 58 }, "300 200")
end

-- The grip covers the middle, whatever the form, and is the only part that the row can be dragged by.
for _, size in ipairs({ 80, 150 }) do
  local game = commandGame({ saved = { rowSize = size }, bags = { [0] = "wb" } })
  local grip = game.grip()
  expectEqual("place of the grip, size " .. size, game.place(grip), game.place(game.row.middle))
  expectEqual("clicks that it takes, size " .. size, grip.clicks, "RightButtonUp")
  for name, part in pairs({ ["a sign"] = game.row.signs.weapon, ["the gear"] = game.row.gear }) do
    game.moveTo(part)
    expectEqual(("dragged by %s, size %d"):format(name, size), game.pickUp(), false)
    game.release("LeftButton")
  end
end

-- "Beside the bags": no hint, no cursor for moving, and nothing to drag, on each side of them and beside the keyring
for name, open in pairs({
  ["above combined bags"] = function() return newRow({ bags = { [0] = "s" } }).openBags(ALL_BAGS) end,
  ["above a separate bag"] = function() return newRow({ bags = { [0] = "s" } }).openBags(1) end,
  ["left of the bags"] = function() return newLarge({ bags = { [0] = "s" } }).openBags(ALL_BAGS) end,
  ["above the keyring"] = function() return commandGame({}).openBags(KEYRING) end,
}) do
  local game = open()
  local where = game.where()
  game.moveTo(game.row.middle)
  game.nextFrame()
  expectEqual(name .. ", hint", game.readTooltip(), "")
  expectEqual(name .. ", cursor", game.cursor, nil)
  expectEqual(name .. ", dragged", game.pickUp(), false)
  game.release("LeftButton")
  expectEqual(name .. ", right-click", game.click("RightButton"), "row")
  expectPlace(name, game, where, nil)
  expectEqual(name .. ", sounds", #game.sounds, 0)
end

-- The hint, the cursor and "Right-click", also with a second price, about which the hint then says more
for index = 1, 2 * #ORDERS do
  local hasTSM = index > #ORDERS
  local game = commandGame(withOrder(ORDERS[(index - 1) % #ORDERS + 1], {}), hasTSM)
  local middle, about, at = game.row.middle, hasTSM and AUCTION_BELOW or "", hasTSM and ", two prices" or ""
  expectEqual("prices" .. at, game.row.plan.prices, hasTSM and 2 or 1)
  expectEqual("cursor before" .. at, game.cursor, nil)
  game.moveTo(middle)
  expectEqual("never dragged, hint" .. at, game.readTooltip(), TO_MOVE .. about)
  expectEqual("never dragged, cursor" .. at, game.cursor, MOVE_CURSOR)
  expectEqual("never dragged, a click" .. at, game.click("LeftButton"), "grip")
  expectEqual("never dragged, a right-click" .. at, game.click("RightButton"), "grip")
  expectPlace("nothing to reset" .. at, game, IN_THE_MIDDLE, nil)
  expectEqual("nothing to reset, sounds" .. at, #game.sounds, 0)
  expectEqual("nothing to reset, hint" .. at, game.readTooltip(), TO_MOVE .. about)
  game.pointAway()
  expectEqual("the mouse leaves, hint" .. at, game.readTooltip(), "")
  expectEqual("the mouse leaves, cursor" .. at, game.cursor, nil)

  game.moveTo(middle)
  game.pickUp()
  expectEqual("during a drag, hint" .. at, game.readTooltip(), "")
  expectEqual("during a drag, cursor" .. at, game.cursor, MOVE_CURSOR)
  game.carry(300, 200)
  game.updateTooltip()
  game.wait(1)
  expectEqual("carried, hint" .. at, game.readTooltip(), "")
  expectEqual("carried, cursor" .. at, game.cursor, MOVE_CURSOR)
  game.letGo()
  expectEqual("let go on the middle, cursor" .. at, game.cursor, MOVE_CURSOR) -- it still says that it can be dragged
  expectEqual("let go on the middle, hint" .. at, game.readTooltip(), "") -- it comes with the next pointing
  game.pointAway()
  expectEqual("let go, cursor afterwards" .. at, game.cursor, nil)

  game.moveTo(middle)
  expectEqual("dragged, hint" .. at, game.readTooltip(), TO_MOVE .. RESET .. about)
  game.click("RightButton")
  expectPlace("a right-click" .. at, game, IN_THE_MIDDLE, nil)
  expectEqual("a right-click, hint" .. at, game.readTooltip(), "")
  expectEqual("a right-click, sounds" .. at, table.concat(game.sounds, " "), "off")
  game.nextFrame() -- the row has gone from under the mouse
  expectEqual("a right-click, cursor" .. at, game.cursor, nil)
  game.moveTo(middle)
  expectEqual("after a right-click, hint" .. at, game.readTooltip(), TO_MOVE .. about)
  game.click("RightButton")
  expectEqual("a second right-click, sounds" .. at, table.concat(game.sounds, " "), "off")

  -- A right-click during a drag
  game.pickUp()
  game.carry(300, 200)
  game.letGo()
  game.pickUp()
  game.carry(500, 100)
  game.grip().scripts.OnClick(game.grip(), "RightButton", false)
  expectEqual("a right-click during a drag, saved" .. at, game.savedPlace(), "300 200")
  game.letGo()
  expectPlace("a right-click during a drag, let go" .. at, game, { 500, 100, 430, 58 }, "500 100")
  expectEqual("a right-click during a drag, sounds" .. at, table.concat(game.sounds, " "), "off")
end

-- Where the hint hangs: 6 above the row in its middle, or 6 below it, and never on it. The client keeps 25 free at the
-- top of the screen, which is 768 high. height: of the tooltip. bottom: of the row, which is 58 high, and 123 at 150%.
for name, case in pairs({
  ["with one price, just enough room"] = { 34, 768 - 25 - 34 - 6 - 58, "BOTTOM at TOP 0 6" },
  ["with one price, just too little"] = { 34, 768 - 25 - 34 - 6 - 58 + 1, "TOP at BOTTOM 0 -6" },
  ["with one price, at the top"] = { 34, 768 - 58, "TOP at BOTTOM 0 -6" },
  ["just enough room"] = { 200, 768 - 25 - 200 - 6 - 58, "BOTTOM at TOP 0 6", hasTSM = true },
  ["just too little"] = { 200, 768 - 25 - 200 - 6 - 58 + 1, "TOP at BOTTOM 0 -6", hasTSM = true },
  ["at the top"] = { 200, 768 - 58, "TOP at BOTTOM 0 -6", hasTSM = true },
  ["at the bottom"] = { 200, 0, "BOTTOM at TOP 0 6", hasTSM = true },
  ["just enough room, size 150%"] = { 200, 768 - 25 - 200 - 6 - 123, "BOTTOM at TOP 0 6", hasTSM = true, size = 150 },
  ["just too little, size 150%"] = { 200, 768 - 25 - 200 - 6 - 122, "TOP at BOTTOM 0 -6", hasTSM = true, size = 150 },
}) do
  local height, bottom, place = unpack(case)
  local game = commandGame({ saved = savedAt(450, bottom, case.size) }, case.hasTSM)
  game.sizeTooltip(300, height)
  game.moveTo(game.row.middle)
  expectEqual("the hint " .. name, game.readTooltip(),
    place .. " Drag to move" .. RESET .. (case.hasTSM and AUCTION_BELOW or ""))
  expectEqual("what the hint covers " .. name, game.lookAtTooltip(), "beside")
  game.updateTooltip() -- it is hung anew each time
  expectEqual("the hint a moment later " .. name, game.readTooltip():sub(1, #place), place)
end

-- "Drag to move" about the second price only while the row shows it: not with empty bags, but with every word in its
-- place. What changes meanwhile comes with the next update, and a longer hint finds its place anew.
do
  local game = commandGame({ bags = { [0] = "---" }, saved = savedAt(450, 768 - 25 - 60 - 6 - 58) }, true)
  game.moveTo(game.row.middle)
  expectEqual("the hint with empty bags", game.readTooltip(), TO_MOVE .. RESET)
  game.setBags({ [0] = "q--" })
  expectEqual("a first item", game.read(), "Sell Price | Vendor | No sell price | Auction | No price")
  game.updateTooltip()
  expectEqual("the hint with a first item", game.readTooltip(),
    "TOP at BOTTOM 0 -6 Drag to move" .. RESET .. AUCTION_BELOW)
  expectEqual("what the longer hint covers", game.lookAtTooltip(), "beside")
  game.forget("c")
  game.setBags({ [0] = "c--" })
  expectEqual("the price is loading", game.read():match("Auction.*"), "Auction | Loading... at 0.65")
  game.updateTooltip()
  expectEqual("the hint while loading", game.readTooltip(),
    "TOP at BOTTOM 0 -6 Drag to move" .. RESET .. AUCTION_BELOW)
  game.ns.switchTSM(false)
  game.updateTooltip()
  expectEqual("the hint without a second price", game.readTooltip(), TO_MOVE .. RESET)
  expectEqual("the strip under the hint", game.strip(), "")
end

-- At the edge of the screen the mouse goes on without the row, here from the middle onto the signs of the types. The
-- drag goes on, no sign is pointed at, and the cursor stays that for moving. The client holds the row at 2.
for _, order in ipairs(ORDERS) do
  local game = commandGame(withOrder(order, { bags = { [0] = "w-" }, saved = { rowSigns = withoutPoor() } }))
  game.moveTo(game.row.middle)
  game.pickUp()
  game.carry(-150, 300) -- from 212 of the row to 60, which is on the third sign, in one line as in two
  for _, at in ipairs({ "", ", a frame later" }) do
    expectWhere("the mouse goes on" .. at, game, 2, 300, 430, 38)
    expectPointed("the mouse goes on" .. at, game, nil, "Sell Price | 1()", "")
    expectEqual("the mouse goes on, cursor" .. at, game.cursor, MOVE_CURSOR)
    game.nextFrame()
  end
  game.carry(200, 300)
  expectEqual("the mouse is back on the middle, hint", game.readTooltip(), "")
  expectEqual("the mouse is back on the middle, cursor", game.cursor, MOVE_CURSOR)
  game.carry(-150, 300)
  game.setBags({ [0] = "w" .. WIDE_SUM })
  expectWhere("the mouse goes on, then a wide sum", game, 2, 300, 430, 58)
  expectEqual("the mouse goes on, then a wide sum, redraws in the next frame", game.nextFrame(), 0)
  game.letGo()
  expectPlace("the mouse goes on, let go", game, { 2, 300, 430, 58 }, "2 300")
  expectEqual("the mouse goes on, let go, cursor", game.cursor, nil)
  game.nextFrame()
  expectEqual("let go on a sign", game.pointed() ~= nil, true)
end

-- However the row hides, the drag ends, the place is kept, and the cursor is normal at once. The client may still tell
-- the grip of the end when the mouse is let go.
for _, order in ipairs(ORDERS) do
  for name, hide in pairs({
    ["Escape"] = function(game) game.escape() end,
    ["the command"] = function(game) game.typeCommand() end,
    ["the interface is hidden"] = function(game) game.showInterface(false, true) end,
  }) do
    for size, height in pairs({ [80] = 30.4, [150] = 123 }) do
      for _, isDraggedNow in ipairs({ true, false }) do
        local at = ("%s %s, size %d"):format(name, isDraggedNow and "during a drag" or "while pointing", size)
        local game = commandGame(withOrder(order, { saved = savedAt(300, 200, size) }))
        local where, saved = { 300, 200, 430, height }, "300 200"
        game.moveTo(game.row.middle)
        if isDraggedNow then
          game.pickUp()
          game.carry(700, 20)
          where, saved = { 700, 20, 430, height }, "700 20"
        end
        hide(game)
        expectEqual(at .. ", shown", game.row:IsVisible(), false)
        expectEqual(at .. ", cursor", game.cursor, nil)
        expectEqual(at .. ", hint", game.readTooltip(), "")
        expectEqual(at .. ", saved", game.savedPlace(), saved)
        expectEqual(at .. ", follows the mouse", game.row.isMoving or false, false)
        game.letGo()
        game.pointAway()
        expectEqual(at .. ", let go late, cursor", game.cursor, nil)
        game.showInterface(true)
        if not game.row:IsShown() then game.typeCommand() end
        expectPlace(at .. ", opened again", game, where, saved)
        expectEqual(at .. ", sounds", #game.sounds, 0)
        game.drag(100, 50)
        expectPlace(at .. ", dragged again", game, { 100, 50, 430, height }, "100 50")
      end
    end
  end
end

-- "The bags open during a drag", with a key: the row goes above them at once. What it had reached is kept, in units of
-- the interface, although the row has another scale beside the bags. opens: what "Open with the bags" says.
-- The game has shrunk the bags to 75%: 322.5 wide, from 1355.33 - 322.5 on. 80% of that would be less than 75% of the
-- interface, which is the least, so the row is 322.5 / .75 = 430 wide in its own units and 58 x .75 high. With 150% it
-- is 322.5 / 1.125 = 286.67 wide and 82 x 1.125 high.
-- By size: how high the row is above the bags and without them
for _, order in ipairs(ORDERS) do
  for _, opens in ipairs({ true, false }) do
    for size, heights in pairs({ [80] = { 43.5, 30.4 }, [150] = { 92.25, 123 } }) do
      for _, isDraggedNow in ipairs({ true, false }) do
        local at = ("the bags open %s, size %d, option %s"):format(
          isDraggedNow and "during a drag" or "while pointing", size, tostring(opens))
        local game = commandGame(withOrder(order, { saved = {
          rowSize = size, opensWithBags = opens, panelPlace = { left = 300, bottom = 200 },
        } }))
        game.bagScale, game.windowHeights[ALL_BAGS] = 0.75, 350 / 0.75
        local where, saved = { 300, 200, 430, heights[2] }, "300 200"
        game.moveTo(game.row.middle)
        if isDraggedNow then
          game.pickUp()
          game.carry(500, 420)
          where, saved = { 500, 420, 430, heights[2] }, "500 420"
        end
        game.reopen({}, { ALL_BAGS })
        for _, when in ipairs({ "", ", a frame later", ", let go late" }) do
          expectPlace(at .. when, game, { 1032.83, 447, 322.5, heights[1] }, saved)
          expectEqual(at .. when .. ", cursor", game.cursor, nil)
          expectEqual(at .. when .. ", hint", game.readTooltip(), "")
          if when == "" then game.nextFrame() else game.letGo() end
        end
        game.closeBags(ALL_BAGS)
        game.typeCommand()
        expectPlace(at .. ", without the bags again", game, where, saved)
        expectEqual(at .. ", sounds", #game.sounds, 0)
      end
    end
  end
end

-- The bags open and close within a drag, and the keyring alone, which counts as a window too
do
  local game = commandGame({})
  game.moveTo(game.row.middle)
  game.pickUp()
  game.carry(500, 420)
  game.reopen({}, { 1 })
  game.reopen({ 1 }, {})
  expectEqual("the bags open and close during a drag, shown", game.row:IsVisible(), false)
  expectEqual("the bags open and close during a drag, cursor", game.cursor, nil)
  game.letGo()
  game.nextFrame()
  game.typeCommand()
  expectPlace("the bags open and close during a drag", game, { 500, 420, 430, 58 }, "500 420")

  game.moveTo(game.row.middle)
  game.pickUp()
  game.carry(200, 100)
  game.openBags(KEYRING)
  expectPlace("the keyring opens during a drag", game, { 1177.33, 275, 178, 98 }, "200 100")
  game.letGo()
  game.closeBags(KEYRING)
  expectPlace("the keyring closes again", game, { 200, 100, 430, 58 }, "200 100")

  -- Another addon has hidden the bags and shows them again, which tells nobody. The end of the drag notices it.
  game = commandGame({})
  game.hasBagAddon = true
  game.openBags(ALL_BAGS)
  game.moveTo(game.row.middle)
  game.pickUp()
  game.carry(500, 420)
  game.hasBagAddon = false
  game.letGo()
  expectPlace("let go beside bags that nobody has told of", game, { 925.33, 447, 430, 58 }, "500 420")
  expectEqual("let go beside bags that nobody has told of, cursor", game.cursor, nil)
end

-- The cursor and the tooltip of someone else stay, whatever happens to the row.
for name, act in pairs({
  ["the row hides"] = function(game) game.typeCommand() end, ["the bags open"] = function(game) game.openBags(1) end,
  ["a redraw"] = function(game) game.setBags({ [0] = "ss" }) end,
}) do
  local game = commandGame({})
  game.cursor = "BUY_CURSOR"
  act(game)
  expectEqual("the cursor of someone else, " .. name, game.cursor, "BUY_CURSOR")

  for way, begin in pairs({ pointing = function() end, ["a drag"] = function() game.pickUp() end }) do
    game = commandGame({})
    game.moveTo(game.row.middle)
    begin()
    game.takeTooltip()
    act(game)
    game.letGo()
    game.pointAway()
    expectEqual(("the tooltip of someone else, %s, %s"):format(way, name), game.readTooltip(), "Hearthstone")
  end
end

-- "The row opens and closes with the bags"

local function isShown(game) return game.row:IsVisible() end

do
  local bags = { [0] = "s", [1] = "p", [2] = "-" }
  local game = newRow({ bags = bags })
  expectEqual("before a bag opens", isShown(game), false)
  game.openBags(KEYRING)
  expectEqual("only the keyring", isShown(game), false)
  game.openBags(1, 2, 3)
  expectEqual("three bags open", isShown(game), true)
  game.closeBags(1)
  game.closeBags(3)
  expectEqual("two of three close", isShown(game), true)
  game.closeBags(2)
  expectEqual("the third one closes, and the keyring stays", isShown(game), false)
  game.openBags(1, 2)
  game.escape()
  expectEqual("Escape", isShown(game) or game.look() ~= "", false)
  expectEqual("sounds of opening and closing", #game.sounds, 0)

  -- Switched off
  game = newRow({ bags = bags, saved = { opensWithBags = false } })
  game.openBags(1)
  expectEqual("switched off, a bag opens", isShown(game), false)
  game.openBags(2)
  expectEqual("switched off, a second bag opens", isShown(game), false)
  game.typeCommand()
  expectEqual("switched off, by command", game.read(), "Sell Price | 4() 50<>")
  expectWhere("switched off, by command", game, 1177.33, 588, 178, 98)
  game.closeBags(2)
  expectWhere("switched off, one of two bags closes", game, 1177.33, 360, 178, 98)
  expectEqual("switched off, one of two bags closes, shown", isShown(game), true)
  game.closeBags(1)
  expectEqual("switched off, the last bag closes", isShown(game), false)
  game.openBags(1)
  expectEqual("switched off, a bag opens again", isShown(game), false)

  -- Open already, by command
  game = newRow({ bags = bags, saved = { opensWithBags = false } })
  game.typeCommand()
  game.openBags(1)
  expectEqual("switched off, open before the bags, shown", isShown(game), true)
  expectWhere("switched off, open before the bags", game, 1177.33, 360, 178, 98)
  game.closeBags(1)
  expectEqual("switched off, open before the bags, which close", isShown(game), false)

  -- "Hiding it while the bags are open"
  game = newRow({ bags = bags })
  game.openBags(1)
  game.typeCommand()
  expectEqual("hidden by command", isShown(game), false)
  game.openBags(2)
  expectEqual("hidden by command, another bag opens", isShown(game), false)
  game.closeBags(1, 2)
  game.openBags(1)
  expectEqual("hidden by command, the bags open again", isShown(game), true)

  -- What the options page does beside open bags
  game.db.opensWithBags = false
  game.layOut()
  expectEqual("switched off beside open bags, shown", isShown(game), true)
  game.closeBags(1)
  game.openBags(1)
  expectEqual("switched off beside open bags, which open again", isShown(game), false)
  game.db.opensWithBags = nil
  game.layOut()
  expectEqual("switched on beside open bags", isShown(game), false)
  game.closeBags(1)
  game.openBags(1)
  expectEqual("switched on beside open bags, which open again", isShown(game), true)

  for _, value in ipairs({ 0, "no", "", {}, true }) do
    game = newRow({ bags = bags, saved = { opensWithBags = value } })
    game.openBags(1)
    expectEqual("a saved value that is no false: " .. tostring(value), isShown(game), true)
    expectEqual("still saved: " .. tostring(value), game.db.opensWithBags, value)
  end

  -- The first drawing comes with the interface.
  game = newRow({ bags = bags })
  game.openBags(KEYRING)
  game.showInterface(false)
  game.typeCommand()
  game.showInterface(true)
  expectEqual("shown while the interface was hidden", game.read(), "Sell Price | 4() 50<>")
  expectWhere("shown while the interface was hidden", game, 1177.33, 275, 178, 98)
end

-- The row stays as the player left it until the bags close

-- closed: the windows that are open. opens: what "Open with the bags" says. isOpen: whether the player leaves the row
-- open.
local function leftGame(closed, opens, isOpen, fields)
  fields = fields or {}
  fields.bags, fields.saved = { [0] = "cp", [1] = "--" }, { opensWithBags = opens }
  local game = newRow(fields)
  game.openBags(unpack(closed))
  expectEqual("the option decides at first", game.row:IsShown(), opens)
  if opens ~= isOpen then game.typeCommand() end
  return game
end
-- The bags hold one sword by now, and the row has to know it. where: the place of an open row
local function expectLeft(name, game, isOpen, where)
  expectEqual(name .. ", shown", isShown(game), isOpen)
  if isOpen then
    expectEqual(name .. ", middle", game.read(), "Sell Price | 4()")
    expectWhere(name, game, unpack(where))
  end
  expectEqual(name .. ", sounds", #game.sounds, 0)
end
-- The player closes all bags, which closes the row before anything else happens, and opens them again later.
local function expectAnew(name, game, windows, opens)
  game.reopen(windows, {})
  expectEqual(name .. ", then the bags close", game.row:IsShown(), false)
  game.nextFrame()
  expectEqual(name .. ", then the bags are closed", game.row:IsShown(), false)
  game.openBags(unpack(windows))
  expectEqual(name .. ", then the bags open again", game.row:IsShown(), opens)
end
-- Calls check for the option on and off, each with the row left open and closed.
local function forEachWay(check)
  for _, opens in ipairs({ true, false }) do
    for _, isOpen in ipairs({ true, false }) do
      check(opens, isOpen, (", option %s, row %s"):format(opens and "on" or "off", isOpen and "open" or "closed"))
    end
  end
end

for name, case in pairs({
  ["a bag is put on, combined"] = {
    closed = { ALL_BAGS }, opened = { ALL_BAGS }, height = HEIGHT_80, where = { 925.33, 531, 430, 58 },
  },
  ["a bag is replaced, combined"] = {
    closed = { ALL_BAGS }, opened = { ALL_BAGS }, height = HEIGHT_80, where = { 925.33, 531, 430, 58 },
    isByEvents = true,
  },
  ["a bag is replaced, a single separate one"] = {
    closed = { 2 }, opened = { 2 }, height = 220 + LINE_OF_SLOTS, where = { 1177.33, 359, 178, 98 }, isByEvents = true,
  },
  ["from combined to separate bags"] = {
    closed = { ALL_BAGS }, opened = { 1, 2, 3 }, where = { 1177.33, 588, 178, 98 },
  },
  ["from separate to combined bags"] = {
    closed = { 1, 2, 3 }, opened = { ALL_BAGS }, where = { 925.33, 447, 430, 58 },
  },
}) do
  forEachWay(function(opens, isOpen, at)
    local game = leftGame(case.closed, opens, isOpen)
    game.bags[0], game.bags[1] = "s-", "--" -- nothing is told
    if case.height then game.windowHeights[case.opened[1]] = case.height end
    game.reopen(case.closed, case.opened, case.isByEvents)
    expectLeft(name .. at .. ", in the same frame", game, isOpen, case.where)
    game.nextFrame()
    expectLeft(name .. at .. ", in the next frame", game, isOpen, case.where)
    expectAnew(name .. at, game, case.opened, opens)
  end)
end

forEachWay(function(opens, isOpen, at)
  local game = leftGame({ 2 }, opens, isOpen)
  game.reopen({ 2 }, {}, true)
  expectEqual("the only open bag is taken off" .. at, game.row:IsShown(), false)
  game.nextFrame()
  game.openBags(3)
  expectEqual("another bag opens after it" .. at, game.row:IsShown(), opens)

  for _, swapped in ipairs({ 2, 3 }) do
    game = leftGame({ 2, 3 }, opens, isOpen)
    local hides = 0
    game.row:HookScript("OnHide", function() hides = hides + 1 end)
    game.reopen({ swapped }, { swapped }, true)
    game.nextFrame()
    local name = ("window %d is replaced beside another one"):format(swapped) .. at
    expectEqual(name, game.row:IsShown(), isOpen)
    expectEqual(name .. ", hidden in between", hides, 0)
    if isOpen then expectWhere(name, game, 1177.33, 545, 178, 98) end -- 85 + 220 + 8 + 220 + 12
    expectAnew(name, game, { 2, 3 }, opens)
  end
end)

-- The whole interface is hidden with the bags open and comes back, as at a movie: Blizzard_FrameXML/MovieFrame.lua:62.
-- The game's own key for it closes all bags first: Blizzard_FrameXML/Bindings_Camelot.xml:1310-1318.
for kind, case in pairs({
  combined = { windows = { ALL_BAGS }, where = { 925.33, 447, 430, 58 } },
  separate = { windows = { 1, 2 }, where = { 1177.33, 588, 178, 98 } },
}) do
  local windows, where = case.windows, case.where
  for _, laysOutLate in ipairs({ false, true }) do
    forEachWay(function(opens, isOpen, at)
      at = (", %s bags, laid out %s"):format(kind, laysOutLate and "late" or "early") .. at
      local function newLeft() return leftGame(windows, opens, isOpen, { laysOutLate = laysOutLate }) end
      local function newHidden()
        local game = newLeft()
        game.showInterface(false)
        expectEqual("the interface is hidden, the row in sight" .. at, isShown(game), false)
        game.bags[0] = "s-"
        return game
      end

      local game = newHidden()
      game.showInterface(true, true)
      expectLeft("the interface is back" .. at .. ", in the same frame", game, isOpen, where)
      game.nextFrame()
      expectLeft("the interface is back" .. at .. ", in the next frame", game, isOpen, where)
      expectAnew("the interface is back" .. at, game, windows, opens)

      game = newHidden()
      game.typeCommand()
      game.showInterface(true)
      expectLeft("the command while the interface is hidden" .. at, game, not isOpen, where)
      expectAnew("the command while the interface is hidden" .. at, game, windows, opens)

      game = newHidden()
      for _, index in ipairs(windows) do game.closeUnseen(index) end
      game.showInterface(true)
      expectEqual("the bags have closed meanwhile" .. at, game.row:IsShown(), false)
      game.openBags(windows[1])
      expectEqual("the bags have closed meanwhile, then one opens" .. at, game.row:IsShown(), opens)

      for _, bagOpens in ipairs({ false, true }) do -- while the interface is hidden
        game = newLeft()
        game.reopen(windows, {})
        game.showInterface(false)
        if bagOpens then game.openBags(windows[1]) end
        game.showInterface(true)
        expectEqual("hidden by the key" .. at, game.row:IsShown(), bagOpens and opens)
      end
    end)
  end
end

-- Over the bags, where no place beside them has room: in front of them at first, and then as the player puts the
-- windows. All at 115%, with bags that the game has shrunk to 90%, which leaves 647.6 of their own units above the 85.

-- heights: of each window. atFirst: what lies in front when the bags have opened the row and the next frame has not
-- begun. The backpack and a bag of 377 are up to 85 + 648 x .9 = 668.2 of 667.83 high, a bag of 640 up to 661.
local CORNERS = {
  ["combined bags"] = { windows = { ALL_BAGS }, heights = { [ALL_BAGS] = HEIGHT_128 }, atFirst = "bags row" },
  ["two separate bags"] = { windows = { 1, 2 }, heights = { 263, 377 }, atFirst = "bags row" },
  ["one separate bag"] = { windows = { 1 }, heights = { 640 }, atFirst = "row bags" },
}
local BANK = { 16, 845, 650, 200 } -- separate bags leave row and plate 844.05 on the left, combined ones 617.25

local function putHeights(game, heights)
  for index, height in pairs(heights) do game.windowHeights[index] = height end
end
-- raises: how often the addon has raised the row until now
local function expectStack(name, game, stack, raises)
  expectEqual(name .. ", from front to back", game.stack(), stack)
  expectEqual(name .. ", raised by the addon", game.raises, raises)
end
-- Looks for the place again in every way that opens nothing.
local function lookAgain(game)
  for _ = 1, 3 do game.layOut() end
  game.meet()
  game.setBags({ [0] = "u" })
  game.setBags({ [0] = "s" })
  game.layOut()
end
-- The row lies over the bags. Whatever is clicked or opened from now on stays in front of it.
local function expectInFront(name, game, windows, raises)
  expectEqual(name .. ", over the bags", game.anchor():gsub("%d+", "*", 1), "BOTTOMLEFT of * at TOPLEFT 0 16")
  local where = game.where()
  assert(math.abs(where[2] + where[4] + 1.5 - 667.83) < 0.01, name .. ": the plate is not at the edge of the screen")
  expectStack(name, game, "row bags", raises)
  lookAgain(game)
  expectStack(name .. ", later", game, "row bags", raises)
  game.clickBag(windows[1])
  lookAgain(game)
  expectStack(name .. ", the bags are clicked", game, "bags row", raises)
  game.openAnotherWindow()
  lookAgain(game)
  expectStack(name .. ", a window lies on the bags", game, "window bags row", raises)
end

for kind, corner in pairs(CORNERS) do
  local windows = corner.windows
  local function newCorner(bank, opens)
    local game = newLarge({ bags = { [0] = "s" }, saved = { opensWithBags = opens } })
    putHeights(game, corner.heights)
    game.putBank(unpack(bank))
    return game
  end
  local function open(game) game.openBags(unpack(windows)) end

  local name = kind .. " open the row"
  local game = newCorner(BANK)
  game.reopen({}, windows)
  expectStack(name .. ", in the same frame", game, corner.atFirst, 0)
  game.nextFrame()
  expectInFront(name, game, windows, 1)
  game.closeBags(unpack(windows))
  open(game)
  expectStack(name .. " again", game, "row bags window", 2)

  name = kind .. " open with the bank, which gets its full width after that"
  game = newCorner(NARROW_BANK)
  game.reopen({}, windows)
  game.putBank(unpack(BANK))
  game.meet()
  expectInFront(name, game, windows, 1)

  -- Whatever was in front before the swap
  for after, other in pairs(CORNERS) do
    for _, opens in ipairs({ true, false }) do
      for _, isByEvents in ipairs({ true, false }) do
        name = ("from %s to %s, option %s, by events: %s"):format(kind, after, tostring(opens), tostring(isByEvents))
        game = newCorner(BANK, opens)
        open(game)
        if not opens then game.clickCoin(windows[1]) end
        game.clickBag(windows[1])
        local raises = opens and 1 or 0
        putHeights(game, other.heights)
        game.reopen(windows, other.windows, isByEvents)
        expectStack(name .. ", in the same frame", game, other.atFirst, raises)
        game.nextFrame()
        expectInFront(name, game, other.windows, raises + 1)
      end
    end
  end

  -- The player opens it, and the game raises it by itself.
  for way, act in pairs({
    coin = function() game.clickCoin(windows[1]) end, command = function() game.typeCommand() end,
  }) do
    name = kind .. ", opened by the " .. way
    game = newCorner(BANK, false)
    open(game)
    expectStack(name .. ", before", game, "bags", 0)
    act()
    expectInFront(name, game, windows, 0)
    game = newCorner(BANK)
    open(game)
    act()
    act()
    expectInFront(name .. " again", game, windows, 1)

    -- Already open when the bags open
    if way == "command" then
      for _, opens in ipairs({ true, false }) do
        game = newCorner(BANK, opens)
        act()
        open(game)
        expectInFront(name .. " before the bags, option " .. tostring(opens), game, windows, 1)
      end
    end
  end

  -- With room, and then the bank takes it. Its own BAG_UPDATE may come first, and the row is drawn before the look.
  for _, isDrawnFirst in ipairs({ true, false }) do
    name = kind .. ", the bank takes the room" .. (isDrawnFirst and " after a new drawing" or "")
    game = newCorner(NARROW_BANK)
    open(game)
    game.reopen(windows, windows, true)
    game.nextFrame()
    game.clickCoin(windows[1])
    game.clickCoin(windows[1])
    game.clickBag(windows[1])
    lookAgain(game)
    expectStack(name .. ", before", game, "bags row", 0)
    expectEqual(name .. ", before, beside the bags", game.anchor():match("^%u+"), "TOPRIGHT")
    game.putBank(unpack(BANK))
    if isDrawnFirst then game.setBags({ [0] = "s" }, true) end
    game.meet()
    expectInFront(name, game, windows, 1)
    game.putBank(nil)
    game.layOut()
    expectStack(name .. ", closed", game, "window bags row", 1)
    game.openBank(unpack(BANK))
    expectStack(name .. " again", game, "row window bags", 2)
  end

  name = kind .. ", the interface comes back"
  game = newCorner(BANK)
  open(game)
  game.clickBag(windows[1])
  game.showInterface(false)
  game.showInterface(true)
  expectEqual(name .. ", raised by the addon", game.raises, 1)
end

do
  -- With room, nothing is raised.
  local game = newRow({ bags = { [0] = "s" } })
  game.openBags(1)
  lookAgain(game)
  expectStack("with room above the bags", game, "row bags", 0)

  -- Another bag takes the room, in a column of its own: from 1017.05 - 9.9 - 160.2 = 846.95 on. 675.75 are left of it.
  game = newLarge({ bags = { [0] = "s" } })
  putHeights(game, { 263, 377, 640 })
  game.putBank(16, 700, 650, 200)
  game.openBags(1, 2)
  expectWhere("before another bag takes the room", game, 845.85, 577.83, 160.2, 88.2) -- to 1.8 below the edge
  game.reopen({}, { 3 })
  expectStack("another bag takes the room, in the same frame", game, "bags row", 0)
  game.nextFrame()
  expectInFront("another bag takes the room", game, { 3 }, 1)
  expectWhere("another bag takes the room", game, 846.95, 592.83, 160.2, 73.5)

  -- Loot opens nothing, so whatever lies in front stays there. At 80% and with only three rarities the words fit beside
  -- three lines of signs above one bag, 222.5 - 60 - 72 = 90.5, and the row is 82 x .8 = 65.6 high. With the wide sum
  -- the price stands above two lines of them, 98 x .8 = 78.4. 85 are free: 12 + 1.6 + 65.6 = 79.2, but not 92.
  game = newRow({ bags = { [0] = "s-" }, saved = {
    rowSize = 80, rowSigns = { [0] = false, [3] = false, [4] = false },
  } })
  game.windowHeights[1] = 768 - 85 - 85
  game.putBank(16, 989, 650, 200)
  game.openBags(1)
  expectWhere("before a wide sum takes the room", game, 1177.33, 695, 178, 65.6)
  game.clickBag(1)
  game.setBags({ [0] = "sg" })
  expectWhere("a wide sum takes the room", game, 1177.33, 688, 178, 78.4)
  game.layOut()
  expectStack("a wide sum takes the room", game, "bags row", 0)

  -- With the second line of its 11 signs the row has no room at 100%, where it needs 72. At 90% the sum fits between
  -- the signs in one line: 477.78 - 60 - 264 = 153.78. 60 are free.
  game = newRow({ bags = { [0] = "s-" }, saved = { rowSigns = withoutPoor() } })
  game.windowHeights[ALL_BAGS] = 768 - 85 - 60
  game.openBags(ALL_BAGS)
  expectWhere("before the sum needs a second line", game, 925.33, 720, 430, 38)
  game.setBags({ [0] = "sg" })
  expectWhere("no room for a second line", game, 925.33, 720, 430, 34.2)
  expectEqual("no room for a second line, form", game.form(), ONE_LINE)
end

-- "The gear"

local BOTH_CLOSED = "[ ] Gold tracker, [ ] XP tracker, line, Options"
local NOT_IN_FIGHT = "Baggregate: You can't do that while in combat"

local function gearGame(fields)
  fields = fields or {}
  fields.bags = fields.bags or { [0] = "wa-" }
  return newRow(fields).openBags(ALL_BAGS)
end
local function clickGear(game)
  game.moveTo(game.row.gear)
  expectEqual("what takes a click on the gear", game.click("LeftButton"), "gear")
end
-- The sounds since the last time. Those of the game: "menu opens", "menu closes" and "entry"
local function takeSounds(game)
  local sounds = table.concat(game.sounds, ", ")
  game.sounds = {}
  return sounds
end
-- menu: what is in it, "" for a closed one. sounds: since the last time
local function expectMenu(name, game, menu, sounds)
  expectEqual(name .. ", menu", game.menu.read(), menu)
  expectEqual(name .. ", sounds", takeSounds(game), sounds)
end
local function pressX(window) window.closeButton.scripts.OnClick(window.closeButton, "LeftButton", false) end

-- "Opening a tracker" and "Opened in another way"
for _, isInFight in ipairs({ false, true }) do
  local at = isInFight and ", in a fight" or ""
  local game = gearGame()
  local gold, xp = game.BaggregateTracker, game.BaggregateXP
  game.options.isInFight = isInFight
  expectMenu("before a click" .. at, game, "", "")
  clickGear(game)
  expectMenu("a click on the gear" .. at, game, BOTH_CLOSED, "menu opens")

  game.menu.click("Gold tracker")
  expectEqual("the gold tracker opens" .. at, gold:IsVisible(), true)
  expectEqual("the XP tracker stays closed" .. at, xp:IsVisible(), false)
  expectMenu("Gold tracker" .. at, game, "[x] Gold tracker, [ ] XP tracker, line, Options", "entry")
  game.menu.click("XP tracker")
  expectEqual("the XP tracker opens" .. at, xp:IsVisible(), true)
  expectMenu("XP tracker" .. at, game, "[x] Gold tracker, [x] XP tracker, line, Options", "entry")
  game.menu.click("Gold tracker")
  expectEqual("the gold tracker closes" .. at, gold:IsVisible(), false)
  expectMenu("Gold tracker again" .. at, game, "[ ] Gold tracker, [x] XP tracker, line, Options", "entry")

  clickGear(game)
  expectMenu("a second click on the gear" .. at, game, "", "menu closes")
  pressX(xp)
  expectMenu("the X" .. at, game, "", "quit")
  clickGear(game)
  expectMenu("a click after the X" .. at, game, BOTH_CLOSED, "menu opens")
  game.menu.close()
  takeSounds(game)
  game.type("xp")
  expectMenu("the command" .. at, game, "", "on")
  clickGear(game)
  expectMenu("a click after the command" .. at, game, "[ ] Gold tracker, [x] XP tracker, line, Options", "menu opens")

  -- "Options", which closes the menu by itself
  game.menu.click("Options")
  expectMenu("Options" .. at, game, "", "entry, menu closes")
  expectEqual("Options, the page" .. at, game.options.rowPage:IsVisible(), not isInFight)
  expectEqual("Options, chat" .. at, table.concat(game.chat, "\n"), isInFight and NOT_IN_FIGHT or "")
  expectEqual("the XP tracker after Options" .. at, xp:IsVisible(), true)
end

-- "One tracker switched off", and both. The menu knows it at the next click.
for _, isInFight in ipairs({ false, true }) do
  local game = gearGame()
  local ns = game.ns
  game.options.isInFight = isInFight
  ns.switchTracker(false)
  clickGear(game)
  expectMenu("gold switched off", game, "[ ] XP tracker, line, Options", "menu opens")
  game.menu.close()
  ns.switchTracker(true)
  ns.switchXP(false)
  takeSounds(game)
  clickGear(game)
  expectMenu("XP switched off", game, "[ ] Gold tracker, line, Options", "menu opens")
  game.menu.close()
  ns.switchTracker(false)
  takeSounds(game)
  for count = 1, 2 do
    clickGear(game)
    expectMenu("both switched off", game, "", "")
    expectEqual("both switched off, the page", game.options.rowPage:IsVisible(), not isInFight)
    expectEqual("both switched off, lines in the chat", table.concat(game.chat, "\n"),
      isInFight and NOT_IN_FIGHT .. (count == 2 and "\n" .. NOT_IN_FIGHT or "") or "")
  end
  ns.switchTracker(true)
  ns.switchXP(true)
  clickGear(game)
  expectMenu("both switched on again", game, BOTH_CLOSED, "menu opens")
end

-- "Gear and sign": the menu stays open until the player clicks elsewhere. It goes with the row, a frame later.
do
  local game = gearGame()
  clickGear(game)
  game.pointAt("weapon")
  game.nextFrame()
  expectPointed("pointing at a sign with an open menu", game, "weapon", "Weapons | 1()", "0:w..")
  expectMenu("pointing at a sign", game, BOTH_CLOSED, "menu opens")
  game.click("LeftButton")
  expectMenu("a click on a sign", game, "", "menu closes")
  expectPointed("after a click on a sign", game, "weapon", "Weapons | 1()", "0:w..")
  game.moveTo(game.row.gear)
  expectEqual("a right-click on the gear", game.click("RightButton"), "gear")
  expectMenu("a right-click on the gear", game, "", "")
  for name, hide in pairs({
    ["the command"] = function() game.typeCommand() end, ["the bags close"] = function() game.closeBags(ALL_BAGS) end,
  }) do
    game = gearGame()
    clickGear(game)
    hide()
    game.nextFrame()
    expectMenu(name .. " with an open menu", game, "", "menu opens, menu closes")
  end
end

-- "A click on the gear SHALL open a menu above it, or below it without room above". The menu is 8 + 15 + 3 x 20 + 13 =
-- 96 high and 12 x 6 + 36 = 108 wide. It hangs on the row: with the right edges in line and 4 above it, so that it
-- covers nothing of the row. At a text size of 200% an entry is 12 x 2 + 8 = 32 high.
local function expectMenuPlace(name, game, left, bottom, width, height)
  local rowLeft, rowBottom, rowWidth, rowHeight = unpack(game.where())
  local x, y, menuWidth, menuHeight = game.menu.place()
  for part, values in pairs({ left = { x, left }, bottom = { y, bottom }, width = { menuWidth, width },
    height = { menuHeight, height } }) do
    assert(math.abs(values[1] - values[2]) < 0.02, ("%s, %s of the menu: expected %.2f, got %.2f"):format(name, part,
      values[2], values[1]))
  end
  assert(y >= rowBottom + rowHeight or y + menuHeight <= rowBottom or x >= rowLeft + rowWidth,
    name .. ": the menu covers a part of the row")
end
do
  local game = gearGame()
  clickGear(game)
  expectMenuPlace("above the bags", game, 1355.33 - 108, 447 + 58 + 4, 108, 96)
  expectEqual("entries", game.menu.readFonts(), ("BaggregateFontHighlight 20, "):rep(2) .. "BaggregateFontHighlight 20")

  -- "above" a separate bag, where the gear is below the price: 85 + 263 + 12 + 98
  game = newRow({ bags = { [0] = "s" } }).openBags(1)
  clickGear(game)
  expectMenuPlace("above a separate bag", game, 1355.33 - 108, 458 + 4, 108, 96)

  -- 768 - 58 - 2 = 708 is as high as the row can be. 100 more are needed above it: at 610 there are, at 611 not.
  for bottom, menuBottom in pairs({ [708] = 708 - 4 - 96, [611] = 611 - 4 - 96, [610] = 610 + 58 + 4 }) do
    game = commandGame({ saved = savedAt(300, bottom) })
    clickGear(game)
    expectMenuPlace("lower edge at " .. bottom, game, 300 + 430 - 108, menuBottom, 108, 96)
  end

  game = gearGame({ textSize = 2 })
  clickGear(game)
  expectEqual("entries at 200%", game.menu.readFonts(),
    ("BaggregateFontHighlight 32, "):rep(2) .. "BaggregateFontHighlight 32")
end

-- The pictures: whether the gear is pointed at, whether it is pressed and whether its menu is open, in every order. The
-- mouse can leave a pressed gear, and the menu can open and close without it, by a controller or by Escape.
do
  local PICTURES = {
    ["no no no"] = "", ["no no yes"] = "open-", ["no yes no"] = "pressed-", ["no yes yes"] = "pressed-",
    ["yes no no"] = "hover-", ["yes no yes"] = "hover-", ["yes yes no"] = "pressedhover-",
    ["yes yes yes"] = "pressedhover-",
  }
  local game = gearGame()
  local gear = game.row.gear
  local isPointed, isPressed, isOpen = false, false, false
  local seen = {}
  local function yesOrNo(value) return value and "yes" or "no" end
  local function check(name)
    local state = ("%s %s %s"):format(yesOrNo(isPointed), yesOrNo(isPressed), yesOrNo(isOpen))
    expectEqual(name .. ", open", gear:IsMenuOpen(), isOpen)
    expectEqual(name .. ", pointed at, pressed and open: " .. state, gear.picture.atlas,
      "common-dropdown-a-button-settings-" .. PICTURES[state] .. "shadowless")
    seen[state] = true
  end
  local acts = {
    function() -- the mouse comes or goes
      if isPointed then game.pointAway() else game.moveTo(gear) end
      isPointed = not isPointed
    end,
    function() -- the button of the mouse goes down or up
      if isPressed then
        game.release("LeftButton")
      elseif isPointed then
        game.press("LeftButton")
        isOpen = not isOpen
      else
        return
      end
      isPressed = not isPressed
    end,
    function()
      gear:SetMenuOpen(not isOpen)
      isOpen = not isOpen
    end,
  }
  for number = 0, 3 ^ 6 - 1 do
    local name = "way " .. number
    for _ = 1, 6 do
      acts[number % 3 + 1]()
      number = math.floor(number / 3)
      check(name)
    end
  end
  for state in pairs(PICTURES) do assert(seen[state], "never seen: " .. state) end
end

-- The row hides under the mouse, which holds the gear down, and comes back away from it or under it.
for _, order in ipairs(ORDERS) do
  for _, isUnderMouse in ipairs({ true, false }) do
    local game = gearGame(withOrder(order, {}))
    game.moveTo(game.row.gear)
    game.press("LeftButton")
    game.typeCommand()
    if not isUnderMouse then game.pointAway() end
    game.nextFrame()
    game.typeCommand()
    game.nextFrame()
    expectEqual("the gear of a row that comes back", game.row.gear.picture.atlas,
      isUnderMouse and "common-dropdown-a-button-settings-hover-shadowless"
      or "common-dropdown-a-button-settings-shadowless")
  end
end

-- The page "Price Row" in the options, beside the open row. The bags are worth 4 + 12 gold and 50 silver.
local function pageGame(fields)
  local game = gearGame(fields)
  clickGear(game)
  game.menu.click("Options")
  return game
end

-- "Something is sold", and that row and preview are open at the same time with the same sum
do
  local game = pageGame({ bags = { [0] = "sarq--" }, saved = { rowSigns = withoutPoor() } })
  -- brightness: line by line. form: in how many lines the signs stand
  local function expectBoth(name, middle, brightness, form)
    expectEqual(name .. ", row", game.read(), middle)
    expectEqual(name .. ", preview", game.inPreview(game.read), middle)
    expectEqual(name .. ", signs of the row", game.brightness(), brightness)
    expectEqual(name .. ", signs of the preview", game.inPreview(game.brightness), brightness)
    expectEqual(name .. ", form of the row", game.form(), form)
    expectEqual(name .. ", form of the preview", game.inPreview(game.form), form)
    game.inPreview(game.heights) -- stops if a text does not fit
  end
  expectBoth("the page opens", "Sell Price | 16() 50[]", "1 1 0.28 0.28 1 1 1 1 0.28 1 0.28", ONE_LINE)
  game.setBags({ [0] = "sarq-g" }) -- 1,234 gold 56 silver 78 more, 16 letters of 7.5 and 4.2 for the coins
  expectBoth("loot", "Sell Price | 1,251() 6[] 78<>", "1 1 0.28 1 1 0.28 0.28 1 1 1 1", TWO_LINES)
  game.setBags({ [0] = "s-----" })
  expectEqual("sold, preview", game.inPreview(game.read), "Sell Price | 4()")
  expectEqual("sold, form of the row, which keeps its lines", game.form(), TWO_LINES)
  expectEqual("sold, form of the preview", game.inPreview(game.form), ONE_LINE)

  -- Items that are still loading
  game.forget("a")
  game.setBags({ [0] = "sa----" })
  expectEqual("loading, row", game.read(), "Loading... | 4() at 0.65")
  expectEqual("loading, preview", game.inPreview(game.read), "Loading... | 4() at 0.65")
  game.load("a", true)
  expectEqual("loaded, row", game.read(), "Sell Price | 16()")
  expectEqual("loaded, preview", game.inPreview(game.read), "Sell Price | 16()")

  -- Pointing at the row changes nothing in the preview.
  local preview = game.inPreview(game.brightness)
  game.pointAt("weapon")
  expectPointed("the row beside the page", game, "weapon", "Weapons | 4()", "0:s.....")
  expectEqual("the preview meanwhile", game.inPreview(game.read), "Sell Price | 16()")
  expectEqual("the signs of the preview meanwhile", game.inPreview(game.brightness), preview)
  game.pointAway()

  -- Each watches the bags for itself.
  game.typeCommand()
  game.setBags({ [0] = "s-----" })
  expectEqual("the preview without the row", game.inPreview(game.read), "Sell Price | 4()")
  game.typeCommand()
  game.options.close()
  game.setBags({ [0] = "sa----" })
  expectEqual("the row without the page", game.read(), "Sell Price | 16()")
  game.closeBags(ALL_BAGS)
  expectEqual("the bags are watched without row and page", game.isHeard("BAG_UPDATE"), false)
  game.options.show(game.options.rowPage)
  expectEqual("the preview with closed bags", game.inPreview(game.read), "Sell Price | 16()")
  expectEqual("the bags are watched for the page", game.isHeard("BAG_UPDATE"), true)
  game.options.showAnother()
  expectEqual("the bags are watched after the page", game.isHeard("BAG_UPDATE"), false)
end

-- "Beside open bags", each time at once. The 11 signs that are left stand in one line at first. 58 high at 125%, so
-- 72.5 on the screen
do
  local game = pageGame({ bags = { [0] = "sarq--" } })
  local function expectBoth(name, names, height)
    expectEqual(name .. ", signs of the row", game.names(), names)
    expectEqual(name .. ", signs of the preview", game.inPreview(game.names), names)
    expectWhere(name .. ", row", game, 925.33, 447, 430, height)
    local preview = game.inPreview(game.where)
    expectEqual(name .. ", size of the preview", join(preview[3], preview[4]), join(430, height))
  end
  expectBoth("at first", inTwoLines(AT_FIRST, ", "), 58)
  game.findBox("Recipes"):Click()
  expectBoth("without Recipes", (AT_FIRST:gsub("Recipes, ", "")), 38)
  game.chooseSize("125%")
  expectBoth("without Recipes at 125%", -- line by line
    "Weapons, Armor, Consumables, Poor, Common, Uncommon, Reagents, Quest Items, Rare, Epic, Legendary", 72.5)
  expectEqual("the sum without Recipes", game.read(), "Sell Price | 16() 50[]")
end

-- The signs beside the boxes look as in the row at rest, whether they are in it or not, and follow the player's colors.
do
  local game = pageGame()
  local LONG_NAMES = {
    weapon = "Weapons", armor = "Armor", usable = "Consumables", material = "Reagents", recipe = "Recipes",
    quest = "Quest Items", leftover = "Leftover quest items", key = "Key", bag = "Bags", junk = "Other gray items",
    other = "Everything else", boe = "Binds when equipped", bound = "Soulbound", [0] = "Poor", "Common", "Uncommon",
    "Rare", "Epic", "Legendary",
  }
  for key, look in pairs(LOOKS) do
    local _, sign = game.findBox(LONG_NAMES[key])
    expectEqual("the sign beside " .. LONG_NAMES[key], game.describe(sign), look)
  end
  game.changeColor(2, 0.9, 0, 0)
  local _, sign = game.findBox("Uncommon")
  expectEqual("the sign beside Uncommon in another color", game.describe(sign),
    "circle 20, 0 0 0; circle 18.8, 0.9 0 0; circle 9.4, 0 0 0")
  sign = game.inPreview(function() return game.row.signs[2] end)
  expectEqual("the same in the preview, without such an item", game.describe(sign),
    "circle 20, 0 0 0; circle 18.8, 0.252 0 0; circle 9.4, 0 0 0") -- times .28
end

-- "Reset Position": it knows only the place that the player has given the row without a bag window. An open row goes
-- back at once, a closed one when it opens. Beside the bags nothing changes.
for name, case in pairs({
  ["a place"] = { savedAt(300, 200), true }, ["a place and a side"] = { savedAt(300, 200), true, "above" },
  ["only a side"] = { {}, false, "above" }, ["nothing"] = { {}, false },
  ["a place that nobody understands"] = { { panelPlace = { left = "300" } }, false, "middle" },
}) do
  for _, isAtBags in ipairs({ true, false }) do
    for _, isClosed in ipairs({ true, false }) do
      local at = (", %s, %s bags, row %s"):format(
        name, isAtBags and "with" or "without", isClosed and "closed" or "open")
      local place = case[1].panelPlace
      local game = newRow({ bags = { [0] = "s" }, saved = {
        panelPlace = place and { left = place.left, bottom = place.bottom }, panelSide = case[3],
      } })
      if isAtBags then game.openBags(ALL_BAGS) else game.typeCommand() end
      if isClosed then game.typeCommand() end
      expectEqual("moved before the reset" .. at, game.ns.hasMovedWindow(), case[2])
      game.ns.resetPlaces()
      expectEqual("moved after the reset" .. at, game.ns.hasMovedWindow(), false)
      expectEqual("shown after the reset" .. at, isShown(game), not isClosed)
      expectEqual("saved after the reset" .. at, game.db.panelPlace, nil)
      expectEqual("the side after the reset" .. at, game.db.panelSide, case[3])
      if isClosed then game.typeCommand() end
      expectWhere("after the reset" .. at, game, unpack(isAtBags and { 925.33, 447, 430, 58 } or IN_THE_MIDDLE))
      expectEqual("sounds of the reset" .. at, #game.sounds, 0)
      if isAtBags then
        game.closeBags(ALL_BAGS)
        game.typeCommand()
        expectWhere("after the reset, then without the bags" .. at, game, unpack(IN_THE_MIDDLE))
      end
    end
  end
end
do
  local game = commandGame({})
  expectEqual("moved, never dragged", game.ns.hasMovedWindow(), false)
  game.drag(500, 420)
  expectEqual("moved, dragged", game.ns.hasMovedWindow(), true)
  game.ns.resetPlaces()
  expectPlace("reset after a drag", game, IN_THE_MIDDLE, nil)
  expectEqual("moved, reset", game.ns.hasMovedWindow(), false)
end

-- "The row and our other windows"

-- By window that was never dragged: what opens it, and before that the tracker that a history opens beside
local OUR_WINDOWS = {
  BaggregateTracker = { open = function(game) game.type("tracker") end },
  BaggregateXP = { open = function(game) game.type("xp") end },
  BaggregateHistory = { tracker = "tracker", open = function(game) game.ns.toggleHistory(game.BaggregateTracker) end },
  BaggregateXPHistory = { tracker = "xp", open = function(game) game.ns.toggleXPHistory(game.BaggregateXP) end },
}
local function rectOf(game, frame)
  local left, right, top, bottom = game.edgesOf(frame)
  return { left = left, right = right, top = top, bottom = bottom }
end
local function touches(one, other)
  return one.left < other.right and one.right > other.left and one.bottom < other.top and one.top > other.bottom
end

-- "A tracker opens": the row stands where the window would open, on each side of its bags, which another addon has
-- moved. at: the edges of that place. Returns how high each bag window is and where it stands. The second bag takes
-- the room above the first one and has 30 above itself, which is not enough. On the right the bags are too near to the
-- left edge of the screen for a row left of them.
local PLACES_AT = {
  above = function(at) return { 136 }, { { at.left + 20, at.bottom - 4 - 136 } } end,
  left = function(at)
    return { 300, 768 - 30 - 405 }, { { at.left + 210, 100 }, { at.left + 230, 405 } }
  end,
  right = function(at)
    local left = math.max(at.left - 150, 0)
    return { 300, 768 - 30 - 405 }, { { left + 5, 100 }, { left, 405 } }
  end,
}
for name, case in pairs(OUR_WINDOWS) do
  local free = newRow({})
  if case.tracker then free.type(case.tracker) end
  case.open(free)
  local at = rectOf(free, free[name])
  for side, placeBags in pairs(PLACES_AT) do
    for _, size in ipairs({ 80, 100, 150 }) do
      local label = ("%s, row %s, size %d"):format(name, side, size)
      local heights, places = placeBags(at)
      local game = newRow({ bags = { [0] = "s" }, saved = { rowSize = size } })
      for index, height in ipairs(heights) do game.windowHeights[index] = height end
      function game.otherAddon()
        for index, place in ipairs(places) do game.move(index, unpack(place)) end
      end
      if case.tracker then game.type(case.tracker) end
      game.openBags(unpack(#heights == 1 and { 1 } or { 1, 2 }))
      game.layOut()
      local row = rectOf(game, game.row)
      expectEqual(label .. ", what the row hangs on", game.anchor():match("^%u+"),
        ({ above = "BOTTOMLEFT", left = "TOPRIGHT", right = "TOPLEFT" })[side])
      assert(touches(row, at), label .. ": the row is not in the way")
      case.open(game)
      local opened = rectOf(game, game[name])
      assert(game[name]:IsVisible() and opened.left >= 0 and opened.right <= 1365.34, label .. ": not on the screen")
      assert(not touches(opened, row), label .. ": it covers the row")
      for index, place in ipairs(places) do
        assert(not touches(opened, { left = place[1], right = place[1] + SEPARATE, bottom = place[2],
          top = place[2] + heights[index] }), label .. ": it covers a bag")
      end
      if side ~= "left" then expectEqual(label .. ", beside the row", join(opened.left), join(row.right + 8)) end
      local after = rectOf(game, game.row)
      expectEqual(label .. ", the row stays", join(after.left, after.right, after.top, after.bottom),
        join(row.left, row.right, row.top, row.bottom))
    end
  end

  -- The row without a bag window, where the window would open
  for _, size in ipairs({ 80, 150 }) do
    local label = ("%s, row without bags, size %d"):format(name, size)
    local game = commandGame({ saved = savedAt(at.left + 10, at.bottom + 50, size) })
    if case.tracker then game.type(case.tracker) end
    local where = game.where()
    case.open(game)
    expectEqual(label .. ", beside the row", join(game[name]:GetLeft()), join(at.left + 10 + 430 + 8))
    expectPlace(label .. ", the row stays", game, where, join(at.left + 10, at.bottom + 50))
  end
end

-- "No room": very large bags with the row left of them at 150%, which reaches down to the windows, and the largest
-- text. Neither before the row nor beyond the bags is enough room for the second tracker.
do
  local game = newLarge({ bags = { [0] = "s" }, textSize = 2, saved = { rowSize = 150 } })
  game.openBags(ALL_BAGS)
  game.type("tracker")
  game.type("xp")
  local row, gold, xp = rectOf(game, game.row), rectOf(game, game.BaggregateTracker), rectOf(game, game.BaggregateXP)
  local scale = game.uiParent:GetScale()
  expectEqual("no room, the XP tracker ends before the row", join(xp.right), join(row.left - 8 * scale))
  assert(touches(xp, gold) and not touches(gold, row), "no room: the XP tracker does not lie over the gold tracker")
end

-- "An open window SHALL NOT move": the row comes where a tracker stands, and lies in front of it.
do
  local game = newRow({ bags = { [0] = "s" } })
  game.type("tracker")
  local gold = rectOf(game, game.BaggregateTracker)
  function game.otherAddon() game.move(1, gold.left, gold.bottom - 100) end
  game.windowHeights[1] = HEIGHT_8
  game.openBags(1)
  game.layOut()
  assert(touches(rectOf(game, game.row), gold), "the row does not stand where the tracker is")
  expectEqual("the tracker stays", join(game.edgesOf(game.BaggregateTracker)),
    join(gold.left, gold.right, gold.top, gold.bottom))
end

-- "Price row being dragged": a tracker opens meanwhile, by a command or at the minimap, beside where the row is then.
for name, case in pairs({
  ["gold by command"] = { "BaggregateTracker", function(game) game.type("tracker") end },
  ["gold at the minimap"] = { "BaggregateTracker", function(game) game.clickEntry("LeftButton") end },
  ["XP by command"] = { "BaggregateXP", function(game) game.type("xp") end },
  ["XP at the minimap"] = { "BaggregateXP", function(game)
    game.ns.switchTracker(false)
    game.clickEntry("LeftButton")
  end },
}) do
  for size, height in pairs({ [80] = 30.4, [150] = 123 }) do
    local at = (" %s, size %d"):format(name, size)
    local game = commandGame({ saved = { rowSize = size } })
    local window, act = game[case[1] ], case[2]
    game.moveTo(game.row.middle)
    game.pickUp()
    game.carry(20, 350)
    act(game)
    local function expectBeside(when)
      expectEqual("beside the carried row" .. when .. at, join(window:GetLeft()), join(20 + 430 + 8))
      expectEqual("open" .. when .. at, window:IsVisible(), true)
    end
    expectBeside("")
    expectEqual("saved" .. at, window.state.isOpen, true)
    expectEqual("sound" .. at, table.concat(game.sounds, " "), "on")
    expectWhere("the carried row" .. at, game, 20, 350, 430, height)
    expectEqual("the drag goes on" .. at, game.row.isMoving, true)
    game.carry(900, 600)
    expectBeside(", the row has gone on")
    game.letGo()
    expectPlace("dropped" .. at, game, { 900, 600, 430, height }, "900 600")
    expectBeside(", dropped")

    game.moveTo(game.row.middle)
    game.pickUp()
    act(game)
    expectEqual("closed" .. at, window:IsVisible(), false)
    expectEqual("sounds" .. at, table.concat(game.sounds, " "), "on quit")
    game.carry(300, 200)
    game.letGo()
    expectPlace("dropped after closing" .. at, game, { 300, 200, 430, height }, "300 200")
  end
end

-- A Text Size of our own takes the place of the game's, also in the menu of the gear. By hand from the sheet: name 10
-- and sum 15, an entry of the menu 12 in at least 20. The signs stand in two lines, and at 200% the texts are higher
-- than these: 24 x 2 + 14 = 62.
do
  local function openAt(textSize, ours) return gearGame({ textSize = textSize, saved = { textSize = ours } }) end
  local function measure(game)
    local text = ("%s high, %s, "):format(join(game.where()[4]), game.heights())
    clickGear(game)
    text = text .. game.menu.readFonts()
    game.menu.close()
    return text
  end
  local function listEntries(height) return ("BaggregateFontHighlight %d, "):format(height):rep(3):sub(1, -3) end
  local AT_100 = "58 high, 10 20, 15 35, " .. listEntries(20)
  local AT_200 = "62 high, 20 13, 30 43, " .. listEntries(32)
  for name, case in pairs({
    ["the game at 100%"] = { 1, nil, AT_100 }, ["the game at 200%"] = { 2, nil, AT_200 },
    ["the game at 200%, ours medium"] = { 2, "medium", AT_100 },
    ["the game at 100%, ours gigantic"] = { 1, "gigantic", AT_200 },
    ["a word that nobody knows"] = { 2, "tiny", AT_200 }, ["a number"] = { 2, 1, AT_200 },
  }) do
    local game = openAt(case[1], case[2])
    expectEqual(name, measure(game), case[3])
    expectEqual(name .. ", still saved", game.db.textSize, case[2])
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
      if isClosed then game.closeBags(ALL_BAGS) end
      game.choose(case[1])
      if isClosed then game.openBags(ALL_BAGS) end
      expectEqual(tostring(case[1]) .. (isClosed and ", closed in between" or ", open"), measure(game), case[2])
    end
  end
end

-- "Choices from before the update": all that v0.0.10-alpha saves, with both sessions paused. A login, the open row and
-- a logout leave it as it is, also what only that version reads. So it finds everything when the player goes back. New
-- are only the four fields that ns.reopenLines writes into the gold session, and that version does not look at them.

local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = copy(member) end
  return result
end
local function expectSame(name, before, after)
  if type(before) ~= "table" or type(after) ~= "table" then return expectEqual(name, after, before) end
  for key, value in pairs(before) do expectSame(name .. "." .. key, value, after[key]) end
  for key in pairs(after) do assert(before[key] ~= nil, name .. "." .. key .. " is new") end
end

for _, isReload in ipairs({ false, true }) do
  local at = isReload and ", after a reload" or ", after a login"
  local account = {
    hiddenQualities = { [0] = true }, panelSide = "above", panelPlace = { left = 300, bottom = 200 },
    opensWithBags = false, highlight = "frame", textSize = "large", itemSigns = false,
    history = {
      { startedAt = 1797854400, zone = "Deadmines", character = "Anna", seconds = 3600, copper = 500000,
        isIncomplete = false, zones = { { name = "Deadmines", kind = "party", seconds = 3000 },
          { name = "Westfall", seconds = 600 } } },
      { startedAt = 1797854000, character = "Berta", seconds = 60.5, copper = 7, isIncomplete = true },
    },
    xpHistory = {
      { startedAt = 1797850000, zone = "Westfall", character = "Anna", seconds = 1800, kills = 2000, quests = 500,
        other = 10, startLevel = 19, level = 20, zones = { { name = "Westfall", seconds = 1800 } } },
    },
  }
  local character = {
    session = {
      activeSeconds = 1800, coins = 4005, items = 230, waiting = {}, isIncomplete = false, startedAt = 1797857000,
      zone = "Westfall", zones = { { name = "Westfall", seconds = 1800 } }, inZone = 1, zonedSeconds = 1800,
    },
    xpSession = {
      activeSeconds = 900, kills = 100, quests = 20, other = 5, inLevel = 125, level = 20, xp = 200, xpMax = 1000,
      unnamed = 0, named = {}, startedAt = 1797857000, zone = "Westfall", startLevel = 20,
      zones = { { name = "Westfall", seconds = 900 } }, zonedSeconds = 900,
    },
    trackerWindow = { isOpen = true, isSmall = true }, xpWindow = { isOpen = false, isSmall = false, isOff = true },
    leftovers = { [ITEM_BY_LETTER.f.id] = { quest = WOLVES, title = "Wolves Across the Border", left = 1 } },
    handedOut = { [ITEM_BY_LETTER.k.id] = 0 },
  }
  local game = newRow({
    bags = { [0] = "spf" }, saved = copy(account), character = copy(character), leftover = true, isReload = isReload,
  })
  expectEqual("the gold tracker" .. at, game.BaggregateTracker:IsVisible(), true)
  expectEqual("the XP tracker, which is off" .. at, game.BaggregateXP:IsVisible(), false)
  game.pass(10)
  game.openBags(1)
  expectEqual("\"Open with the bags\" is off" .. at, isShown(game), false)
  game.typeCommand()
  expectEqual("Poor was switched off" .. at, game.read(), "Sell Price | 4() 1[] 50<>")
  expectEqual("the place of the row, not at the side" .. at, game.anchor(), "BOTTOMLEFT of 1 at TOPLEFT 0 12")
  expectEqual("Text Size" .. at, game.heights():match("^%S+"), join(10 * 1.1429))
  expectEqual("Item highlight" .. at, game.ns.getHighlight(), "frame")
  expectEqual("Item signs" .. at, game.ns.areSignsOn(), false)
  game.closeBags(1)
  game.typeCommand()
  expectEqual("the place without bags" .. at, join(game.where()[1], game.where()[2]), "300 200")
  game.typeCommand()
  game.fire("PLAYER_LOGOUT")
  expectSame("account" .. at, account, game.db)
  character.session.lines, character.session.listed, character.session.isUnlisted = {}, 4235, true
  character.session.secondMissed = true -- because there are items in it
  expectSame("character" .. at, character, game.character())
end

do -- a new player: nothing of the panel is written
  local game = newRow({ bags = { [0] = "s" } })
  game.openBags(1)
  expectSame("account of a new player", { history = {}, xpHistory = {} }, game.db)
end

-- Two prices, with the addon TradeSkillMaster. A name of 10 is 30 wide for "Vendor" and 35 for "Auction", with 8 behind
-- the wider one. The widest word at 10 is "No sell price", 65. So the block of names and sums is at least 108 wide. A
-- sum counts 2.7 more for each of its coins, and is drawn 1.4 wider for each. One line of 11 signs has room for 106, so
-- they stand in two here. One of 10 signs has room for 430 - 60 - 24 x 10 = 130.

do
  local MARKET = { l = 12345678, c = 350, u = 250, s = 55000 } -- by letter, copper for one
  local ALL_KEYS = { "weapon", "armor", "usable", "material", "recipe", "quest", 0, 1, 2, 3, 4, 5 } -- those at first
  local function withTenSigns() return { [0] = false, [5] = false } end -- what the player has saved for them

  -- What TradeSkillMaster says for these items from now on. It is asked only once for each.
  local function setMarket(game, market)
    for letter, price in pairs(market) do game.tsm.prices["i:link of " .. ITEM_BY_LETTER[letter].name] = price end
  end
  -- The real row, with TradeSkillMaster running, and the bags closed
  local function marketGame(fields, market)
    local game = newRow(fields)
    game.tsm.run()
    setMarket(game, market or MARKET)
    return game
  end
  local function newItems(...)
    local items = { ... }
    items.hasTSM = true
    return items
  end
  -- Everything that can be seen in the row
  local function describe(game)
    return table.concat({ game.texts(), game.places(), game.brightness(), game.place(game.row.middle),
      game.place(game.row.gear) }, "\n")
  end
  -- What the row says of the first price alone, with its name above it
  local function readVendor(game)
    return (game.read():gsub(" | Vendor | ", " | "):gsub(" | Auction | .*", ""))
  end

  local CLOTH = { quality = 1, kind = "material", count = 20, price = 13, tsmPrice = 22 }
  local TRASH = { quality = 0, kind = "junk", count = 3, price = 412 } -- "12[] 36<>", 67.5 wide
  local DUST = { quality = 1, kind = "material", count = 1, price = 0, tsmPrice = 3000 }
  local GREEN = { quality = 2, kind = "weapon", count = 1, price = 40000, tsmPrice = 55000 }
  local LOADING_CLOTH = { quality = 1, kind = "material", count = 20, tsmPrice = 22 }

  -- "At rest", and every number of the sheet: fonts, letters, and both edges of the block. The 226 of the middle begin
  -- at 87, so its middle is 200. In 58 the 48 of the texts begin at 5, and the lines are 12, 18 and 18 high. The sums
  -- are 60 + 5.4 for the column, so the block is 108.4 wide, and they are drawn 62.8 wide.
  local game = newGame()
  local row = game.open(newItems(CLOTH))
  expectEqual("two prices, the row", game.place(row), "0 0 430 58")
  expectEqual("two prices, the middle", game.place(row.middle), "87 0 226 58")
  expectEqual("two prices, the plate", game.plate(), plateOf(430, 58))
  expectEqual("two prices, widest text", joinExactly(game.widest), "108.4")
  expectEqual("two prices, texts", game.texts(), "Sell Price 10, 175 to 225, line 11 | "
    .. "Vendor 10, 145.8 to 175.8, line 26 | 2[] 60<> 15, 191.4 to 254.2, line 26 | "
    .. "Auction 10, 145.8 to 180.8, line 44 | 4[] 40<> 15, 191.4 to 254.2, line 44")
  expectEqual("two prices, fonts", game.read(true), "Sell Price in BaggregateFontNormal | "
    .. "Vendor in BaggregateFontNormal | 2[] 60<> in NumberFontNormalLarge | "
    .. "Auction in BaggregateFontNormal | 4[] 40<> in NumberFontNormalLarge")
  game.point("recipe") -- 102 at 12. The middle of both lines is 5 + 12 + 18
  expectEqual("two prices, one sentence", game.texts(),
    "Recipes 10, 182.5 to 217.5, line 11 | None in your bags 12, 149 to 251, line 35")
  expectEqual("two prices, font of the sentence", game.read(true),
    "Recipes in BaggregateFontNormal | None in your bags in BaggregateFontHighlight")

  -- Words. The sums need 68 + 5.4 now, so the block is 116.4 wide.
  row = game.open(newItems(CLOTH, TRASH, CLAW))
  expectEqual("words, the middle", game.place(row.middle), "87 0 226 58")
  game.point(0) -- "Pointing at Poor". 48 at 12. The word ends where the coins of the first line end.
  expectEqual("a word for one line", game.texts(), "Poor 10, 190 to 210, line 11 | "
    .. "Vendor 10, 141.8 to 171.8, line 26 | 12[] 36<> 15, 187.9 to 258.2, line 26 | "
    .. "Auction 10, 141.8 to 176.8, line 44 | No price 12, 210.2 to 258.2, line 44")
  expectEqual("a word for one line, fonts", game.read(true):match("Auction.*"),
    "Auction in BaggregateFontNormal | No price in BaggregateFontHighlight")
  game.point("quest") -- "Neither price". 78 at 12, so 12 x 73.4 / 78
  expectEqual("a word that is too wide", game.texts(), "Quest Items 10, 172.5 to 227.5, line 11 | "
    .. "Vendor 10, 141.8 to 171.8, line 26 | No sell price 11.2923, 184.8 to 258.2, line 26 | "
    .. "Auction 10, 141.8 to 176.8, line 44 | No price 12, 210.2 to 258.2, line 44")

  -- Letters and places. Each: width, size, Text Size, copper for the vendor and for TSM, the widest text, the height of
  -- the row, the texts, then what is different in the game. The one item is a weapon.
  local HUGE = 1234567890 -- 142.5 at 15, so the block is 35 + 8 + 143 + 8.1 = 194.1 wide, and the sum is drawn 146.7
  for index, case in ipairs({
    { COMBINED, 1, 1, HUGE, HUGE, 194.1, 58, "Sell Price 10, 175 to 225, line 11 | " -- 200 - 97.05
      .. "Vendor 10, 102.95 to 132.95, line 26 | 123,456() 78[] 90<> 15, 150.35 to 297.05, line 26 | "
      .. "Auction 10, 102.95 to 137.95, line 44 | 123,456() 78[] 90<> 15, 150.35 to 297.05, line 44" },
    { COMBINED, 1, 1, HUGE, 250, 163, 58, "Sell Price 10, 175 to 225, line 11 | " -- 16 letters are 120
      .. "Vendor 10, 118.5 to 148.5, line 26 | 123,456g 78s 90c 15, 161.5 to 281.5, line 26 | "
      .. "Auction 10, 118.5 to 153.5, line 44 | 2s 50c 15, 236.5 to 281.5, line 44", { isColorblind = true } },
    { COMBINED, 1, 1, 260, 440, 113.4, 58, "Sell Price 10, 175 to 225, line 11 | " -- 40 + 8 + 65.4
      .. "Marchand 10, 143.3 to 183.3, line 26 | 2[] 60<> 15, 193.9 to 256.7, line 26 | "
      .. "Auction 10, 143.3 to 178.3, line 44 | 4[] 40<> 15, 193.9 to 256.7, line 44",
      { texts = { BATTLE_PET_SOURCE_3 = "Marchand" } } },
    -- Small: 30 + 8 x .8571 + 52 + 5.4 x .8571, where only 30 and 52 are rounded up. The middle of the row is 29.
    { COMBINED, 1, 0.8571, 260, 440, 93.4851, 58, "Sell Price 8.571, 178.572 to 221.428, line 13.5722 | "
      .. "Vendor 8.571, 153.257 to 178.97, line 26.4287 | 2[] 60<> 12.8565, 192.917 to 246.743, line 26.4287 | "
      .. "Auction 8.571, 153.257 to 183.256, line 41.8565 | 4[] 40<> 12.8565, 192.917 to 246.743, line 41.8565" },
    -- 200%: 70 + 16 + 120 + 10.8. 42 x 2 + 14 for the row
    { COMBINED, 1, 2, 260, 440, 216.8, 98, "Sell Price 20, 150 to 250, line 13 | "
      .. "Vendor 20, 91.6 to 151.6, line 43 | 2[] 60<> 30, 182.8 to 308.4, line 43 | "
      .. "Auction 20, 91.6 to 161.6, line 79 | 4[] 40<> 30, 182.8 to 308.4, line 79" },
    -- Above one bag at 200%: letters of 2 x 164 / 216.8 = 1.513, so the block fills the 164 from 7 on. The row is
    -- 7 + 63.54, rounded up, and 10 + 52 + 5 high.
    { SEPARATE, 1, 2, 260, 440, 216.8, 138, "Sell Price 15.1292, 51.1771 to 126.823, line 11.5387 | "
      .. "Vendor 15.1292, 7 to 52.3875, line 34.2325 | 2[] 60<> 22.6937, 75.9889 to 171, line 34.2325 | "
      .. "Auction 15.1292, 7 to 59.952, line 61.4649 | 4[] 40<> 22.6937, 75.9889 to 171, line 61.4649" },
    -- "One separate bag and very large sums": 194.1 have to fit into 164, so names and sums are smaller by
    -- 164 / 194.1. The lines and the name above keep their height: 7 + 42 + 10 + 52 + 5 for the row.
    { SEPARATE, 1, 1, HUGE, HUGE, 194.1, 116, "Sell Price 10, 64 to 114, line 10 | "
      .. "Vendor 8.44925, 7 to 32.3478, line 25 | 123,456() 78[] 90<> 12.6739, 47.0495 to 171, line 25 | "
      .. "Auction 8.44925, 7 to 36.5724, line 43 | 123,456() 78[] 90<> 12.6739, 47.0495 to 171, line 43" },
    -- At 150% the row has 104.67 for them. Its letters are two thirds, those of the block 104.67 / 194.1 = .5392.
    { SEPARATE, 1.5, 1, HUGE, HUGE, 194.1, 150, "Sell Price 6.66667, 42.6667 to 76, line 9 | "
      .. "Vendor 5.39241, 7 to 23.1772, line 19 | 123,456() 78[] 90<> 8.08861, 32.56 to 111.667, line 19 | "
      .. "Auction 5.39241, 7 to 25.8734, line 31 | 123,456() 78[] 90<> 8.08861, 32.56 to 111.667, line 31" },
  }) do
    local width, size, textSize, vendor, market, widest, height, texts, fields = unpack(case)
    local name = "two prices, letters, row " .. index
    fields = fields or {}
    fields.textSize = textSize
    game = newGame(fields)
    row = game.open(newItems({ quality = 2, kind = "weapon", count = 1, price = vendor, tsmPrice = market }),
      { width = width, size = size })
    expectEqual(name .. ", widest text", joinExactly(game.widest), joinExactly(widest))
    expectEqual(name .. ", height", row:GetHeight(), height)
    if size == 1 then expectEqual(name .. ", plate", game.plate(), plateOf(width, height)) end
    expectEqual(name, game.texts(), texts)
    local columns, letters = game.columns()
    for _, key in ipairs(ALL_KEYS) do
      game.point(key)
      game.texts() -- stops if one does not fit
      if key == "weapon" or key == 2 then
        local columnsNow, lettersNow = game.columns()
        expectEqual(("%s, columns at %s"):format(name, key), columnsNow, columns)
        expectEqual(("%s, letters at %s"):format(name, key), lettersNow, letters)
      end
    end
  end

  -- The table of decision 9, at rest and while pointing, with the alpha of each part. The names are never pale. How
  -- bright the signs are depends on the first price alone.
  game = newGame()
  local function listSigns()
    local looks = {}
    for index, key in ipairs(ALL_KEYS) do looks[index] = game.describe(game.row.signs[key]) end
    return table.concat(looks, "\n")
  end
  for index, case in ipairs({
    { {}, nil, "Sell Price | Bags are empty" },
    { {}, 5, "Legendary | None in your bags" },
    { { GREEN }, "recipe", "Recipes | None in your bags" },
    { { GREEN, LOADING_CLOTH }, "recipe", "Recipes | None in your bags" },
    { { GREEN, CLOTH }, nil, "Sell Price | Vendor | 4() 2[] 60<> | Auction | 5() 54[] 40<>" },
    { { GREEN, CLOTH }, "material", "Reagents | Vendor | 2[] 60<> | Auction | 4[] 40<>" },
    { { PLATE }, nil, "Sell Price | Vendor | 12() | Auction | No price" }, -- "Soulbound"
    { { GREEN, PLATE }, "armor", "Armor | Vendor | 12() | Auction | No price" },
    { { DUST }, nil, "Sell Price | Vendor | No sell price | Auction | 30[]" }, -- "No vendor price, but a TSM price"
    { { GREEN, DUST }, "material", "Reagents | Vendor | No sell price | Auction | 30[]" },
    { { CLAW }, nil, "Sell Price | Vendor | No sell price | Auction | No price" }, -- "Neither price"
    { { GREEN, CLAW }, "quest", "Quest Items | Vendor | No sell price | Auction | No price" },
    { { LOADING_THING }, nil, "Sell Price | Vendor | Loading... at 0.65 | Auction | Loading... at 0.65" },
    { { LOADING_CLOTH }, nil, "Sell Price | Vendor | Loading... at 0.65 | Auction | 4[] 40<> at 0.65" },
    { { LOADING_CLOTH }, "material", "Reagents | Vendor | Loading... at 0.65 | Auction | 4[] 40<> at 0.65" },
    { { GREEN, LOADING_THING }, nil, "Loading... | Vendor | 4() at 0.65 | Auction | 5() 50[] at 0.65" },
    { { GREEN, LOADING_THING }, "weapon", "Weapons | Vendor | 4() at 0.65 | Auction | 5() 50[] at 0.65" },
    { { PLATE, LOADING_THING }, nil, "Loading... | Vendor | 12() at 0.65 | Auction | Loading... at 0.65" },
    { { PLATE, LOADING_THING }, "armor", "Armor | Vendor | 12() at 0.65 | Auction | Loading... at 0.65" },
    { { GREEN, LOADING_SWORD }, 4, "Epic | Vendor | Loading... at 0.65 | Auction | Loading... at 0.65" },
  }) do
    local items, pointed, middle = unpack(case, 1, 3)
    local name = "what stands where, row " .. index
    game.open(newItems(unpack(items)))
    game.point(pointed)
    expectEqual(name, game.read(), middle)
    game.texts()
    local vendor, signs = readVendor(game), listSigns()
    -- The same without hasTSM, although some items have a second price. So it can be after five errors.
    game.open(items)
    game.point(pointed)
    expectEqual(name .. ", one price", game.read(), vendor)
    expectEqual(name .. ", signs", listSigns(), signs)
  end

  -- "Without a TSM price" and "The second price while the game loads" beside open bags

  game = marketGame({ bags = { [0] = "pq", [1] = "u" } }, { p = 13, u = 250 }) -- 50, and 1000 in five potions
  game.openBags(ALL_BAGS)
  expectWhere("two prices above the bags", game, 925.33, 447, 430, 58)
  expectEqual("two prices above the bags", game.read(), "Sell Price | Vendor | 10[] 50<> | Auction | 12[] 50<>")
  local nameLine = game.texts():match("^[^|]+ (line %S+)")
  for key, case in pairs({
    [0] = { "Poor | Vendor | 50<> | Auction | No price", "0:p. 1:." },
    quest = { "Quest Items | Vendor | No sell price | Auction | No price", "0:.q 1:." },
    recipe = { "Recipes | None in your bags", "0:__ 1:_" },
    usable = { "Consumables | Vendor | 10[] | Auction | 12[] 50<>", "0:.. 1:u" },
  }) do
    game.pointAt(key)
    expectPointed("two prices, sign of " .. key, game, key, case[1], case[2])
    expectEqual("the line of the name at " .. key, game.texts():match("^[^|]+ (line %S+)"), nameLine)
  end

  game = marketGame({ bags = { [0] = "--" } })
  game.openBags(ALL_BAGS)
  expectEqual("two prices, empty bags", game.read(), "Sell Price | Bags are empty")
  expectWhere("two prices, empty bags", game, 925.33, 447, 430, 58)

  -- "Just picked up", and what a vendor does not buy
  game = marketGame({ bags = { [0] = "u--" } }, { u = 250, n = 7000, f = 500 })
  game.openBags(ALL_BAGS)
  game.setBags({ [0] = "uf-" })
  expectEqual("just picked up", game.read(), "Sell Price | Vendor | 11[] | Auction | 17[] 50<>")
  game.setBags({ [0] = "ufn" })
  expectEqual("just picked up again", game.read(), "Sell Price | Vendor | 36[] | Auction | 87[] 50<>")

  -- "TSM knows more than the game", "Nothing known yet", "Pointing while loading" and "All there"
  game = marketGame({ bags = { [0] = "cwu" } }, { c = 350, u = 250 })
  game.forget("cwu")
  game.openBags(ALL_BAGS)
  expectEqual("TSM knows more than the game", game.read(),
    "Sell Price | Vendor | Loading... at 0.65 | Auction | 82[] 50<> at 0.65")
  game.pointAt("weapon")
  expectEqual("nothing known yet for a sign", game.read(),
    "Weapons | Vendor | Loading... at 0.65 | Auction | Loading... at 0.65")
  game.load("c", true)
  game.load("u", true)
  game.pointAt("material")
  expectEqual("pointing while loading", game.read(), "Reagents | Vendor | 60[] at 0.65 | Auction | 70[] at 0.65")
  game.pointAway()
  expectEqual("one price is missing", game.read(), "Loading... | Vendor | 70[] at 0.65 | Auction | 82[] 50<> at 0.65")
  game.load("w", true)
  expectEqual("all there", game.read(), "Sell Price | Vendor | 1() 70[] | Auction | 82[] 50<>")

  -- "Switched on beside open bags" and back, at rest and while pointing, above the bags, left of them and without them.
  -- Nothing is left over: the row looks each time like one that has never been different. The bags are worth 16 gold 10
  -- silver, and 5 gold 62 silver 50 copper by TSM. With 12 signs above combined bags it is as high with one price.
  for name, case in pairs({
    ["above combined bags"] = { windows = { ALL_BAGS }, where = { 925.33, 447, 430 }, heights = { 58, 58 } },
    ["above a separate bag"] = { windows = { 1 }, where = { 1177.33, 360, 178 }, heights = { 98, 116 } },
    ["without a bag window"] = { windows = {}, where = { 467.67, 328, 430 }, heights = { 58, 58 } },
  }) do
    local left, bottom, width = unpack(case.where)
    local function open(saved, runs)
      local opened = newRow({ bags = { [0] = "sa-u" }, saved = saved })
      if runs then
        opened.tsm.run()
        setMarket(opened, MARKET)
      end
      if #case.windows == 0 then opened.typeCommand() else opened.openBags(unpack(case.windows)) end
      return opened
    end
    local without, with = describe(open({}, false)), describe(open({}, true))
    game = open({ tsmPrices = false }, true)
    expectEqual("switched off " .. name, describe(game), without)
    for time = 1, 2 do
      game.ns.switchTSM(true)
      local at = ("%s, time %d"):format(name, time)
      expectEqual("switched on " .. at, describe(game), with)
      expectWhere("switched on " .. at, game, left, bottom, width, case.heights[2])
      expectEqual("switched on, middle " .. at, game.read(),
        "Sell Price | Vendor | 16() 10[] | Auction | 5() 62[] 50<>")
      expectEqual("switched on, form " .. at, game.form(), name == "above a separate bag" and "2 below" or TWO_LINES)
      game.ns.switchTSM(false)
      expectEqual("switched off again " .. at, describe(game), without)
      expectWhere("switched off again " .. at, game, left, bottom, width, case.heights[1])
    end

    game.pointAt("weapon")
    game.ns.switchTSM(true)
    local pointed = game.pointed()
    assert(pointed and game.row.signs[pointed]:IsMouseOver(), "a sign is pointed at that is not under the mouse")
    game.pointAway()
    game.nextFrame()
    expectEqual("switched on while pointing " .. name, describe(game), with)
  end

  -- When the row moves

  -- "Across all signs". The bags are worth 20 gold to a vendor, but the idol alone 12 gold 34 silver 56 copper, which
  -- is 105 + 8.1 wide. By TSM it is 100 gold, and 65 gold 43 silver 21 copper. The mouse goes to each sign and back.
  for _, size in ipairs({ 80, 100, 150 }) do
    for _, index in ipairs({ ALL_BAGS, 1 }) do
      local name = ("two prices across all signs, size %d, window %d"):format(size, index)
      game = marketGame({ bags = { [0] = "iohq" }, saved = { rowSize = size } }, { i = 654321, o = 345679 })
      game.openBags(index)
      expectEqual(name, game.read(), "Sell Price | Vendor | 20() | Auction | 100()")
      local places, nameAt = game.places(), game.texts():match("^[^|]+ (line %S+)")
      local columns, letters = game.columns()
      expectEqual(name .. ", letters of both sums", letters:match("%S+ (%S+)$"), letters:match("%S+$"))
      for _, key in ipairs(ALL_KEYS) do
        for _, isBack in ipairs({ false, true }) do
          if isBack then game.pointAway() else game.pointAt(key) end
          local columnsNow, lettersNow = game.columns()
          if not isBack and (key == "material" or key == 2) then
            expectEqual(("%s, letters at %s"):format(name, key), lettersNow, letters)
          end
          if isBack or game.row.sentence.shown == false then
            expectEqual(("%s, columns at %s"):format(name, key), columnsNow, columns)
          end
          expectEqual(("%s, name at %s"):format(name, key), game.texts():match("^[^|]+ (line %S+)"), nameAt)
          expectEqual(("%s, signs at %s"):format(name, key), game.places(), places)
          game.nextFrame()
          expectEqual(("%s, signs a frame after %s"):format(name, key), game.places(), places)
        end
      end
      game.pointAt(2)
      expectEqual(name .. ", the richest sign", game.read(),
        "Uncommon | Vendor | 12() 34[] 56<> | Auction | 65() 43[] 21<>")
    end
  end

  -- "Richer while pointing", for a sum of the second line, with 10 signs. The leather is 60 silver to a vendor, and the
  -- thread 1,234 gold by TSM, which counts 127.5 + 8.1. The column has 65 until then, so both sums are
  -- 15 x 65 / 135.6 = 7.19 high. The middle of the row is 159 + 65 = 224, and the block 108 wide.
  for _, order in ipairs(ORDERS) do
    game = marketGame(withOrder(order, { bags = { [0] = "c-" }, saved = { rowSigns = withTenSigns() } }))
    game.openBags(ALL_BAGS)
    expectEqual("richer by TSM, form at first", game.form(), ONE_LINE)
    expectWhere("richer by TSM at first", game, 925.33, 447, 430, 56)
    game.pointAt("material")
    local places, columns = game.places(), "170 278"
    expectEqual("richer by TSM, columns at first", table.concat({ game.columns() }, ", "), columns .. ", 10 15 15")
    game.setBags({ [0] = "cl" })
    for _ = 1, 3 do
      expectPointed("richer by TSM while pointing", game, "material",
        "Reagents | Vendor | 60[] 5<> | Auction | 1,235() 26[] 78<>", "0:cl")
      expectEqual("richer by TSM, columns", table.concat({ game.columns() }, ", "), columns .. ", 10 7.19027 7.19027")
      expectEqual("richer by TSM, places", game.places(), places)
      game.nextFrame()
    end
    game.pointAt(3)
    expectEqual("richer by TSM, places on another sign", game.places(), places)
    game.moveTo(game.row.middle)
    expectEqual("richer by TSM, places in the same frame", game.places(), places)
    expectEqual("richer by TSM, columns in the same frame", table.concat({ game.columns() }, ", "),
      columns .. ", 10 7.19027 7.19027")
    game.nextFrame()
    expectEqual("richer by TSM, form afterwards", game.form(), TWO_LINES)
    expectWhere("richer by TSM afterwards", game, 925.33, 447, 430, 58)
    -- 35 + 8 + 128 + 8.1 around 212: in two lines the middle is 430 - 60 - 24 x 5 = 250 wide and begins at 87
    expectEqual("richer by TSM, columns afterwards", table.concat({ game.columns() }, ", "), "122.45 301.55, 10 15 15")

    -- They only get wider until the bags are opened anew.
    game.setBags({ [0] = "c-" })
    expectEqual("poorer by TSM, columns", table.concat({ game.columns() }, ", "), "122.45 301.55, 10 15 15")
    game.closeBags(ALL_BAGS)
    game.openBags(ALL_BAGS)
    expectEqual("poorer by TSM, opened anew", table.concat({ game.columns() }, ", "), columns .. ", 10 15 15")
  end

  -- A name of 160 hides that only the column of the sums gets too narrow: 35 + 8 + 105 + 8.1 = 156.1.
  for _, order in ipairs(ORDERS) do
    for _, isPointing in ipairs({ true, false }) do
      local name = "a long name, " .. (isPointing and "while pointing" or "at rest")
      game = marketGame(withOrder(order, {
        bags = { [0] = "c-" }, texts = { ITEM_QUALITY5_DESC = ("x"):rep(32) },
      }))
      game.openBags(ALL_BAGS)
      expectEqual(name .. ", columns at first", table.concat({ game.columns() }, ", "), "146 254, 10 15 15")
      if isPointing then game.pointAt("material") end
      local places = game.places()
      game.setBags({ [0] = "ci" })
      if isPointing then
        expectEqual(name .. ", the columns wait", (game.columns()), "146 254")
        game.pointAway()
        game.nextFrame()
      end
      expectEqual(name .. ", sums", game.read(), "Sell Price | Vendor | 12() 94[] 56<> | Auction | 70[]")
      expectEqual(name .. ", columns", table.concat({ game.columns() }, ", "), "121.95 278.05, 10 15 15")
      expectEqual(name .. ", the signs stay", game.places(), places)
    end
  end

  -- "Two prices", with the largest sums
  game = marketGame({ bags = { [0] = "g" } }, { g = HUGE })
  game.openBags(ALL_BAGS)
  expectWhere("the largest sums", game, 925.33, 447, 430, 58)
  expectEqual("the largest sums, form", game.form(), TWO_LINES)
  expectEqual("the largest sums, middle", game.read(),
    "Sell Price | Vendor | 1,234() 56[] 78<> | Auction | 123,456() 78[] 90<>")
  expectEqual("the largest sums, letters", select(2, game.columns()), "10 15 15")

  -- "128 slots": 768 - 729 = 39 are free above them. 12 + 1.6 + 38 x .8 = 44 are too many, also with one price.
  game = marketGame({ bags = { [0] = "s" } })
  game.windowHeights[ALL_BAGS] = HEIGHT_128
  game.openBags(ALL_BAGS)
  for time = 1, 2 do
    local name = "128 slots, time " .. time
    expectWhere(name .. ", two prices", game, 736.33, 613, 178, 116)
    expectEqual(name .. ", two prices, what it hangs on", game.anchor(), "TOPRIGHT of 0 at TOPLEFT -11 0")
    game.ns.switchTSM(false)
    expectWhere(name .. ", one price", game, 736.33, 631, 178, 98)
    expectEqual(name .. ", one price, what it hangs on", game.anchor(), "TOPRIGHT of 0 at TOPLEFT -11 0")
    game.ns.switchTSM(true)
  end

  -- "Few signs": two on the left and one on the right leave 430 - 60 - 72 = 298 from 63 on. The middle is 212.
  local few = {}
  for _, key in ipairs(ALL_KEYS) do few[key] = false end
  few.weapon, few.armor, few[4] = nil, nil, nil
  game = marketGame({ bags = { [0] = "c" }, saved = { rowSigns = few } })
  game.openBags(ALL_BAGS)
  expectWhere("few signs", game, 925.33, 447, 430, 56)
  expectEqual("few signs, form", game.form(), ONE_LINE)
  expectEqual("few signs, the middle", game.place(game.row.middle), "63 0 298 56")
  expectEqual("few signs, columns", (game.columns()), "158 266")

  -- The fifth error while the player points: one price at once, although some items have got a second one in the same
  -- scan. The row then looks as if TradeSkillMaster had never been there, which is not asked again. What is under the
  -- mouse then counts. With 10 silver for the potions the 10 signs stand in one line, so the mouse is 28 above the
  -- lower edge of the row and still on the sign. With 1 gold 12 silver 50 copper the block is 35 + 8 + 98 + 8.1 = 149.1
  -- wide and they stand in two, the mouse is 41 above it, and the row gets 38 high.
  local function fail() error("a price that cannot be worked out") end
  for _, order in ipairs(ORDERS) do
    for price, case in pairs({
      [200] = { "10[]", ONE_LINE, "usable", "Consumables | 10[]" },
      [2250] = { "1() 12[] 50<>", TWO_LINES, nil, "Sell Price | 5() 85[] 5<>" },
    }) do
      local name = "the fifth error, potions at " .. price
      game = marketGame(withOrder(order, { bags = { [0] = "u-----" }, saved = { rowSigns = withTenSigns() } }),
        { u = price })
      game.openBags(ALL_BAGS)
      game.pointAt("usable")
      expectEqual(name .. ", before", game.read(), "Consumables | Vendor | 10[] | Auction | " .. case[1])
      expectEqual(name .. ", form before", game.form(), case[2])
      setMarket(game, { s = fail, w = fail, r = fail, n = fail, l = fail })
      game.setBags({ [0] = "uswrnl" })
      expectEqual(name .. ", errors", game.tsm.errors, 5)
      expectWhere(name, game, 925.33, 447, 430, 38)
      expectPointed(name, game, case[3], case[4], case[3] and "0:u....." or "0:______")
      game.pointAway()
      local other = newRow({ bags = { [0] = "uswrnl" }, saved = { rowSigns = withTenSigns() } })
      other.openBags(ALL_BAGS)
      expectEqual(name .. ", then", describe(game), describe(other))
      game.tsm.takeCounts()
      game.setBags({ [0] = "uswrnc" })
      expectEqual(name .. ", questions later", game.tsm.takeCounts(), "")
    end
  end

  -- "Bags opened right after login": the row is open before TradeSkillMaster has loaded, or before it has its prices.
  for _, hasLoaded in ipairs({ false, true }) do
    local name = "bags opened before TSM has " .. (hasLoaded and "prices" or "loaded")
    game = newRow({ bags = { [0] = "sa-u" } })
    game.tsm.isInstalled, game.tsm.isSwitchedOn, game.tsm.isLoading = true, true, true
    game.tsm.isLoaded = hasLoaded
    game.openBags(ALL_BAGS)
    expectWhere(name, game, 925.33, 447, 430, 58)
    expectEqual(name, game.read(), "Sell Price | 16() 10[]")
    game.tsm.run()
    setMarket(game, MARKET)
    game.fire("BAG_UPDATE", 0)
    game.nextFrame()
    expectWhere(name .. ", then it has", game, 925.33, 447, 430, 58)
    expectEqual(name .. ", then it has", game.read(), "Sell Price | Vendor | 16() 10[] | Auction | 5() 62[] 50<>")
  end

  -- "Without prices from TSM": the row is as without it, also at every sign, and says no word about it. "TSM is gone
  -- and comes back": the choice of the player stays as it is.
  local function listRow(opened) -- the row at rest and at each sign, line by line
    local lines = { describe(opened) }
    for _, key in ipairs(ALL_KEYS) do
      opened.pointAt(key)
      table.insert(lines, describe(opened))
    end
    opened.pointAway()
    return table.concat(lines, "\n")
  end
  local BAGS = { [0] = "sawucph", [1] = "rq" }
  local plain = newRow({ bags = BAGS })
  plain.openBags(ALL_BAGS)
  plain = listRow(plain)
  for name, state in pairs({
    ["not installed"] = {}, ["switched off in the list"] = { isInstalled = true },
    ["not loaded"] = { isInstalled = true, isSwitchedOn = true },
    ["without its desktop app"] = { isInstalled = true, isSwitchedOn = true, isLoaded = true },
  }) do
    for _, choice in ipairs({ "on", "off" }) do
      local saved = choice == "off" and { tsmPrices = false } or {}
      game = newRow({ bags = BAGS, saved = saved })
      for field, value in pairs(state) do game.tsm[field] = value end
      game.openBags(ALL_BAGS)
      expectEqual(("%s, switch %s"):format(name, choice), listRow(game), plain)

      game = marketGame({ bags = BAGS, saved = game.db })
      game.openBags(ALL_BAGS)
      expectEqual(("%s, switch %s, then it is back"):format(name, choice), game.row.plan.prices,
        choice == "on" and 2 or 1)
      expectEqual(("%s, the switch stays %s"):format(name, choice), game.db.tsmPrices, saved.tsmPrices)
    end
  end

  -- "The rest of the addon": a session with loot, its history and the tooltip of an item, all beside the open row. With
  -- two prices in the row they say the same as with one, while TSM is switched off for the gold tracker.
  local function playSession(newOne, prices, isOffInTracker)
    local opened = newOne({ bags = { [0] = "fu--" }, leftover = true }, { f = 5000, u = 250, s = 55000 })
    if isOffInTracker then opened.ns.switchTrackerTSM(false) end
    opened.pass(6)
    opened.openBags(ALL_BAGS)
    local gold, seen = opened.BaggregateTracker, {}
    local function click(button) button.scripts.OnClick(button, "LeftButton") end
    local function look(window) table.insert(seen, opened.readWindow(window)) end
    opened.type("tracker")
    click(gold.mainButton)
    opened.fire("CHAT_MSG_LOOT", "You receive loot: link of Green Sword", "Anna")
    opened.fire("CHAT_MSG_LOOT", "You receive loot: link of Healing Potionx5", "Anna")
    opened.fire("CHAT_MSG_MONEY", "You loot 3 Silver", "Anna")
    opened.setBags({ [0] = "fus-" })
    opened.pass(120)
    expectEqual("the row beside the session", opened.read(), prices)
    click(gold.mainButton)
    look(gold)
    click(gold.resetButton)
    look(gold)
    opened.ns.toggleHistory(gold)
    look(opened.BaggregateHistory)
    table.insert(seen, opened.explain(0, 1))
    expectEqual("the saved sum", opened.db.history[1].copper, 40000 + 5 * 200 + 300)
    return table.concat(seen, "\n\n")
  end
  local session = playSession(newRow, "Sell Price | 4() 11[]")
  -- 4 gold 13 silver in two minutes
  for _, text in ipairs({ "Items\n4()\n10[]", "Best Gold per Hour\n123() 90[]\nWestfall", "Left over from" }) do
    assert(session:find(text, 1, true), "the session does not say " .. text)
  end
  local TWO_PRICES = "Sell Price | Vendor | 4() 11[] | Auction | 6() 12[] 50<>"
  expectEqual("a session beside two prices", playSession(marketGame, TWO_PRICES, true), session)
  -- With that switch on, the tracker says more, and nothing else changes. The sword has its TSM price, 5 gold and 50
  -- silver. The game does not tell how the potions bind, so they count at a vendor's 10 silver. With 3 silver in coins
  -- this is 5 gold 63 silver in two minutes. After Reset both are "--".
  local more = playSession(marketGame, TWO_PRICES)
  for _, text in ipairs({ "\nAuction\n168() 90[]", "\nAuction\n5()\n63[]", "\nAuction\n--", "\nAuction\n--" }) do
    local first, last = more:find(text, 1, true)
    assert(first, "the gold tracker does not say " .. text)
    more = more:sub(1, first - 1) .. more:sub(last + 1)
  end
  expectEqual("a session with TSM in the tracker too", more, session)

  -- The first price does not depend on TSM. The same bags with everything that it can answer, at rest and at every
  -- sign, while two items are loading and afterwards

  local function listVendor(opened, forgotten)
    if forgotten then opened.forget(forgotten) end
    opened.openBags(ALL_BAGS)
    local lines = {}
    for round = 1, 2 do
      table.insert(lines, readVendor(opened))
      for _, key in ipairs(ALL_KEYS) do
        opened.pointAt(key)
        opened.texts() -- stops if a text does not fit
        table.insert(lines, readVendor(opened))
      end
      opened.pointAway()
      if round == 1 then
        for letter in (forgotten or ""):gmatch("%a") do opened.load(letter, true) end
      end
    end
    return table.concat(lines, "\n")
  end
  local LETTERS = { "s", "w", "u", "c", "r", "q", "h", "p" }
  local function answerAll(answer)
    local market = {}
    for _, letter in ipairs(LETTERS) do market[letter] = answer end
    return function(opened) setMarket(opened, market) end
  end
  local kinds = {
    ["prices for all"] = answerAll(700), ["prices for none"] = function() end,
    ["errors from the start"] = function(opened) opened.tsm.isBroken = true end,
    ["errors for every item"] = answerAll(fail),
    ["one error"] = function(opened)
      answerAll(700)(opened)
      setMarket(opened, { c = fail })
    end,
    ["no table"] = answerAll({}), ["no names"] = function(opened)
      for _, letter in ipairs(LETTERS) do opened.tsm.names["link of " .. ITEM_BY_LETTER[letter].name] = 5 end
    end,
  }
  for _, answer in ipairs({ 0, -700, 0.5, 700.25, "700", true, 1 / 0, -1 / 0, 0 / 0, 2 ^ 53, 1e15, 1e300, 1.7e308 }) do
    kinds["the answer " .. tostring(answer)] = answerAll(answer)
  end
  for _, forgotten in ipairs({ "", "wc", "sawucphrq" }) do
    local expected = listVendor(newRow({ bags = BAGS }), forgotten)
    assert(expected:find("Sell Price | 18() 20[] 50<>", 1, true), "the bags have another vendor price")
    for name, prepare in pairs(kinds) do
      game = newRow({ bags = BAGS })
      game.tsm.run()
      prepare(game)
      expectEqual(("vendor texts with %s, loading: %s"):format(name, forgotten), listVendor(game, forgotten), expected)
    end
  end

  -- An answer that is too large for the game. Both lines can still be read above one bag at 150%: 35 + 8 + 195 + 8.1
  -- have to fit into 104.67, so names are 10 x 104.67 / 246.1 = 4.253 high in the row, and 6.4 on the screen.
  for _, answer in ipairs({ 1e300, 1.7e308 }) do -- times 20 the second one is infinite
    game = marketGame({ bags = { [0] = "c" }, saved = { rowSize = 150 } }, { c = answer })
    game.openBags(1)
    expectEqual("a price that is too large", game.read(),
      "Sell Price | Vendor | 60[] | Auction | 900,719,925,474() 9[] 92<>")
    expectEqual("a price that is too large, letters", select(2, game.columns()), "4.25301 6.37952 6.37952")
  end

  -- The page "Price Row" beside the open row

  -- Opens bags, row and page. scans: how many there were since then
  local function openBoth(fields, market)
    local opened = marketGame(fields, market)
    opened.openBags(ALL_BAGS)
    if not opened.row:IsVisible() then opened.typeCommand() end
    opened.options.show(opened.options.rowPage)
    local addTSMPrices = opened.ns.addTSMPrices
    opened.scans = 0
    function opened.ns.addTSMPrices(items)
      opened.scans = opened.scans + 1
      addTSMPrices(items)
    end
    return opened
  end
  -- Row and preview say the same. Stops if in one of them a text overlaps another one or reaches beyond the middle.
  local function expectBoth(name, opened, middle)
    expectEqual(name .. ", row", opened.read(), middle)
    expectEqual(name .. ", preview", opened.inPreview(opened.read), middle)
    opened.texts()
    opened.inPreview(opened.texts)
  end
  local function expectHeight(name, opened, height) -- of both at 100%
    expectWhere(name .. ", row", opened, 925.33, 447, 430, height)
    local preview = opened.inPreview(opened.where)
    expectEqual(name .. ", size of the preview", join(preview[3], preview[4]), join(430, height))
  end
  local ONE_SUM = "Sell Price | 16() 10[]"
  local TWO_SUMS = "Sell Price | Vendor | 16() 10[] | Auction | 5() 62[] 50<>"

  -- "Switching it off" and on again: both follow at once, with one scan.
  game = openBoth({ bags = { [0] = "sa-u" } })
  for time = 1, 2 do
    local at = ", time " .. time
    expectBoth("the page with two prices" .. at, game, TWO_SUMS)
    expectHeight("the page with two prices" .. at, game, 58)
    game.clickSwitch("Auction prices")
    expectBoth("switched off on the page" .. at, game, ONE_SUM)
    expectHeight("switched off on the page" .. at, game, 58)
    game.clickSwitch("Auction prices")
    expectEqual("scans for two clicks" .. at, game.scans, 2 * time)
  end
  game.pointAt("usable")
  expectEqual("the row while pointing beside the page", game.read(),
    "Consumables | Vendor | 10[] | Auction | 12[] 50<>")
  expectEqual("the preview while pointing at the row", game.inPreview(game.read), TWO_SUMS)
  game.pointAway()
  game.setBags({ [0] = "sau-" })
  expectEqual("scans after a change in the bags", game.scans, 5)

  -- "Two prices in the preview": the same two sums in both at every size and Text Size, and the preview with its plate
  -- always in its box
  for letters, case in pairs({
    ["sa-u"] = { MARKET, TWO_SUMS },
    g = { { g = 1234567890 }, "Sell Price | Vendor | 1,234() 56[] 78<> | Auction | 123,456() 78[] 90<>" },
  }) do
    game = openBoth({ bags = { [0] = letters } }, case[1])
    for _, textSize in ipairs({ "the game's", "small", "medium", "large", "extraLarge", "huge", "gigantic" }) do
      game.choose(textSize ~= "the game's" and textSize or nil)
      for _, size in ipairs({ 80, 90, 100, 110, 125, 150 }) do
        game.chooseSize(size .. "%")
        local name = ("row and preview, bags %s, text %s, size %d"):format(letters, textSize, size)
        expectBoth(name, game, case[2])
        game.inPreview(function()
          local left, right, top, bottom = game.plateEdges()
          local boxLeft, boxRight, boxTop, boxBottom = game.edgesOf(game.row.parent)
          assert(left >= boxLeft and right <= boxRight and top <= boxTop and bottom >= boxBottom,
            "the preview reaches beyond its box: " .. name)
        end)
      end
    end
  end

  -- "Defaults of the price row" beside the open row, with the page open and closed: one scan, and all is there at once
  for _, isPageOpen in ipairs({ true, false }) do
    local name = "Defaults with the page " .. (isPageOpen and "open" or "closed")
    game = openBoth({ bags = { [0] = "sa-u" }, saved = {
      rowSize = 80, rowSigns = { key = true }, opensWithBags = false, tsmPrices = false,
    } })
    expectBoth(name .. ", before", game, ONE_SUM)
    if not isPageOpen then game.options.close() end
    game.options.resetAll()
    expectEqual(name .. ", scans", game.scans, 1)
    if not isPageOpen then game.options.show(game.options.rowPage) end
    expectBoth(name, game, TWO_SUMS)
    expectHeight(name, game, 58)
    expectEqual(name .. ", signs", game.names(), "Weapons, Armor, Consumables, Poor, Common, Uncommon, "
      .. "Reagents, Recipes, Quest Items, Rare, Epic, Legendary")
    expectEqual(name .. ", saved", game.db.tsmPrices, nil)
  end

  -- TSM is asked in a scan only, and then once for each link. Not while the mouse goes across all signs, not at a
  -- redraw, and not when Leftovers.lua finds five seconds after the login that the draught is left over.
  game = marketGame({ bags = { [0] = "fuc" }, leftover = true }, { f = 500, u = 250, c = 350 })
  game.ns.putInRow("leftover", true)
  game.tsm.takeCounts()
  game.openBags(ALL_BAGS)
  expectEqual("questions of the first scan", game.tsm.takeCounts(),
    "GetCustomPriceValue 4, IsAddOnLoaded 1, ToItemString 3") -- one for the first of the four test items
  game.pointAt("leftover")
  expectEqual("before the draught is left over", game.read(), "Left over | None in your bags")
  game.pass(6)
  expectEqual("the draught is left over", game.read(), "Left over | Vendor | 1[] | Auction | 5[]")
  listRow(game)
  game.ns.redrawPriceRow()
  game.nextFrame()
  game.setTextSize(2)
  game.changeColor(2, 0.2, 0.4, 0.6)
  game.openBags(REAGENT_BAG)
  expectEqual("questions without a scan", game.tsm.takeCounts(), "")

  -- Pointing at the second price, from here to the end. Beside open bags its line has the light strip at once, and
  -- after 0.3 seconds a tooltip. The line is as wide as names and sums and 4 more on both sides, and 18 high times the
  -- letters. The strip is as large, but with letters above 4 / 3 only 12 high times the letters, and 8 more.

  local ON_TOP, ON_THE_LEFT, BELOW_IT = "BOTTOM at TOP 0 6 ", "TOPRIGHT at TOPLEFT -6 0 ", "TOP at BOTTOM 0 -6 "
  -- Worth "10[]" and "12[] 50<>", which is 68 + 5.4 wide. So the block of names and sums is 116.4 wide.
  local function potions() return { [0] = "u---" } end
  local ON_POTIONS = "137.8 35 124.4 18" -- around 200, and the line is 44 below the upper edge of the row

  -- What there is of it: the strip and the tooltip, "" for nothing
  local function readAuction(opened) return opened.strip() .. "|" .. opened.readTooltip() end
  -- The mouse has just come to the line.
  local function expectComes(name, opened, strip)
    local count = opened.countTooltips()
    expectEqual(name .. ", at once", readAuction(opened), strip .. "|")
    opened.wait(0.2)
    opened.wait(0.09)
    expectEqual(name .. ", after 0.29 seconds", readAuction(opened), strip .. "|")
    opened.wait(0.02)
    expectEqual(name .. ", after 0.31 seconds", readAuction(opened), strip .. "|" .. ON_TOP .. AUCTION_HINT)
    expectEqual(name .. ", how often it comes", opened.countTooltips(), count + 1)
  end
  -- There is nothing of it, and nothing comes later.
  local function expectNothing(name, opened, tooltipOfOthers)
    for _, at in ipairs({ "", ", later" }) do
      expectEqual(name .. at, readAuction(opened), "|" .. (tooltipOfOthers or ""))
      opened.updateTooltip()
      opened.wait(1)
    end
  end
  -- window: the bag window that opens, the combined one if left out
  local function openMarket(fields, market, window)
    return marketGame(fields, market or MARKET).openBags(window or ALL_BAGS)
  end

  -- "In the price row", and the whole line answers, up to its edges, also where the strip is lower. room: from the
  -- strip to the nearest ring, at least 8, and to the line of the plate beside it and below it, at least 3. The rings
  -- of the types end at 75 in two lines of signs and at 51 in three. Below the price they begin 12 below the digits, of
  -- which the strip takes 3 times the letters, but no more than 4.
  for name, case in pairs({
    ["combined bags"] = { ALL_BAGS, {}, nil, ON_POTIONS, "62.8, 137.8 5" },
    ["combined bags, large sums"] = { ALL_BAGS, { bags = { [0] = "g" } }, { g = HUGE }, "98.95 35 202.1 18",
      "23.95, 98.95 5" }, -- 194.1 for the block
    -- 24 letters for the longer name and 13 for the sum fill the middle: 120 + 8 + 98 = 226. So 12 - 4 are free.
    ["combined bags, no room left"] = { ALL_BAGS, {
      isColorblind = true, texts = { BATTLE_PET_SOURCE_3 = ("x"):rep(24) },
    }, { u = 2469121 }, "83 35 234 18", "8, 83 5" },
    ["a separate bag"] = { 1, {}, nil, "26.8 34 124.4 18", "9, 26.8 64" },
    -- The block fills the 164 of the middle. So 7 - 4 are free beside it.
    ["a separate bag, no room left"] = { 1, { bags = { [0] = "g" } }, { g = HUGE }, "3 34 172 18", "9, 3 64" },
    -- 286.67 wide and 82 high, the middle from 63 to 193.67, and the 48 of the texts from 17 on
    ["size 150%"] = { ALL_BAGS, { saved = { rowSize = 150 } }, nil, "66.13 47 124.4 18", "15.13, 66.13 17" },
    -- 70 + 16 + 135 + 10.8 = 231.8 for the block, beside three lines of signs, and 98 for the row. The middle of the
    -- line is at 79, and the strip 24 + 8 high.
    ["text 200%"] = { ALL_BAGS, { textSize = 2 }, nil, "80.1 63 239.8 32", "29.1, 80.1 3" },
    -- Letters of 2 x 164 / 231.8 = 1.415. 7 + 60 + 10 + 52 + 5 = 134 for the row, and the middle of the line 36 letters
    -- below the 7, at 57.94. The strip is 16.98 + 8 high, and the rings begin at 79.
    ["text 200%, a separate bag"] = { 1, { textSize = 2 }, nil, "3 45.45 172 24.98", "8.569, 3 63.57" },
    -- 30 + 8 x .8571 + 58 + 5.4 x .8571 = 99.485, and the line at 41.8565
    ["small text"] = { ALL_BAGS, { textSize = 0.8571 }, nil, "146.3 34.14 107.5 15.43", "71.26, 146.3 8.43" },
  }) do
    local window, fields, market, strip, room = unpack(case, 1, 5)
    fields.bags = fields.bags or potions()
    game = openMarket(fields, market or { u = 250 }, window)
    expectNothing("before pointing at the line, " .. name, game)
    game.pointAtAuction()
    expectComes("pointing at the line, " .. name, game, strip)
    expectEqual("room around the strip, " .. name, game.stripRoom(), room)
    expectEqual("what the tooltip covers, " .. name, game.lookAtTooltip(), "beside")
    game.texts() -- stops if the letters of both prices overlap
    local size = game.row:GetEffectiveScale()
    local left, right, top, bottom = game.edgesOf(game.auctionArea())
    local acrossHalf, downHalf = (right - left) / size / 2, (top - bottom) / size / 2
    for at, corner in pairs({
      left = { -1, 0 }, right = { 1, 0 }, above = { 0, 1 }, below = { 0, -1 }, ["in a corner"] = { 1, -1 },
    }) do
      game.pointAway()
      game.pointAtAuction(corner[1] * (acrossHalf - 0.1), corner[2] * (downHalf - 0.1))
      expectEqual(("just inside, %s, %s"):format(at, name), readAuction(game), strip .. "|")
      game.pointAtAuction(corner[1] * (acrossHalf + 0.1), corner[2] * (downHalf + 0.1))
      expectNothing(("just outside, %s, %s"):format(at, name), game)
    end
    for part, text in pairs({ name = game.row.prices[2].name, sum = game.row.prices[2].sum }) do -- "On the number"
      game.moveTo(text)
      expectEqual(("on the %s, %s"):format(part, name), game.strip(), strip)
    end
    game.moveTo(game.row.prices[1].sum) -- the vendor's
    expectNothing("on the first price, " .. name, game)
    expectEqual("sounds of pointing, " .. name, #game.sounds, 0)
  end

  -- "Still loading", and with a word in place of the sum. Where there is no line, nothing answers.
  game = marketGame({ bags = { [0] = "c" } }, {})
  game.forget("c")
  game.openBags(ALL_BAGS)
  expectEqual("still loading", game.read(),
    "Sell Price | Vendor | Loading... at 0.65 | Auction | Loading... at 0.65")
  game.pointAtAuction()
  expectComes("still loading", game, "142 35 116 18") -- the widest word is 65 wide, so 108 for the block
  local taken = game.countTooltips()
  game.load("c", true)
  expectEqual("no price", game.read(), "Sell Price | Vendor | 60[] | Auction | No price")
  expectEqual("no price, strip and tooltip stay", readAuction(game), "142 35 116 18|" .. ON_TOP .. AUCTION_HINT)
  expectEqual("no price, the tooltip was not taken anew", game.countTooltips(), taken)
  local function moveToLine(opened) -- where the line is above combined bags, also while it is not there
    local left, _, top = opened.edgesOf(opened.row)
    opened.moveMouse(left + 200, top - 44)
  end
  for name, opened in pairs({
    ["empty bags"] = openMarket({ bags = { [0] = "---" } }),
    ["without TSM"] = newRow({ bags = potions() }).openBags(ALL_BAGS),
    ["switched off"] = openMarket({ bags = potions(), saved = { tsmPrices = false } }),
  }) do
    moveToLine(opened)
    expectNothing(name, opened)
  end
  game = openMarket({ bags = potions() })
  game.pointAt("recipe")
  expectEqual("a sign without items", game.read(), "Recipes | None in your bags")
  expectNothing("a sign without items", game)
  moveToLine(game)
  game.nextFrame() -- the line comes back only when the mouse has left the sign
  expectComes("from a sign without items to the line", game, ON_POTIONS)
  game.pointAt("usable")
  expectPointed("from the line to a sign", game, "usable", "Consumables | Vendor | 10[] | Auction | 12[] 50<>",
    "0:u...")
  expectNothing("from the line to a sign", game)

  -- "Where the tooltip about Auction hangs", with the size that the client gives it. The row above combined bags is
  -- from 447 to 505 and begins at 925.33. The client keeps 25 free at the top of the 768.
  local function expectPlaceOfTooltip(name, opened, width, height, place, covers)
    opened.pointAway()
    opened.sizeTooltip(width, height)
    opened.pointAtAuction()
    opened.wait(0.31)
    for _, at in ipairs({ "", ", a moment later" }) do
      expectEqual(name .. at, opened.readTooltip(), place .. AUCTION_HINT)
      if covers then expectEqual(name .. at .. ", what it covers", opened.lookAtTooltip(), covers) end
      opened.updateTooltip()
    end
  end
  game = openMarket({ bags = potions() })
  expectPlaceOfTooltip("the usual size", game, 260, 128, ON_TOP, "beside")
  expectPlaceOfTooltip("just room above", game, 260, 768 - 25 - 6 - 505, ON_TOP, "beside")
  expectPlaceOfTooltip("just none above", game, 260, 233, ON_THE_LEFT, "beside")
  expectPlaceOfTooltip("just room on the left", game, 919, 233, ON_THE_LEFT, "beside")
  expectPlaceOfTooltip("just none on the left", game, 920, 233, BELOW_IT, "beside")
  expectPlaceOfTooltip("just room below", game, 920, 447 - 6, BELOW_IT, "beside")
  expectPlaceOfTooltip("room nowhere", game, 920, 442, ON_TOP, "over")
  game.pointAway()
  expectNothing("room nowhere, then the mouse leaves", game)
  -- It gets longer while it is there, for example with another text size of the game.
  game.sizeTooltip(260, 128)
  game.pointAtAuction()
  game.wait(0.31)
  game.sizeTooltip(432, 238)
  game.updateTooltip()
  expectEqual("a longer tooltip", game.readTooltip(), ON_THE_LEFT .. AUCTION_HINT)
  -- The row has a scale of its own: 82 x 1.5 = 123 high at 150%, up to 570.
  game = openMarket({ bags = potions(), saved = { rowSize = 150 } })
  expectPlaceOfTooltip("size 150%, just room above", game, 260, 768 - 25 - 6 - 570, ON_TOP, "beside")
  expectPlaceOfTooltip("size 150%, just none above", game, 260, 168, ON_THE_LEFT, "beside")
  game = openMarket({ bags = potions(), interface = 1.15 }) -- 667.83 high
  expectPlaceOfTooltip("interface 115%, just room above", game, 260, 131, ON_TOP)
  expectPlaceOfTooltip("interface 115%, just none above", game, 260, 132, ON_THE_LEFT)
  -- "Bags as high as the screen": with 96 slots the row is above them, up to 615 + 58, with 128 on their left.
  for name, height in pairs({ ["96 slots"] = HEIGHT_96, ["128 slots"] = HEIGHT_128 }) do
    game = marketGame({ bags = potions() }, { u = 250 })
    game.windowHeights[ALL_BAGS] = height
    game.openBags(ALL_BAGS)
    expectPlaceOfTooltip(name, game, 260, 128, ON_THE_LEFT, "beside")
  end
  -- Another addon has moved the bags to the upper left corner, so there is only room below the row.
  game = marketGame({ bags = potions() }, { u = 250 })
  function game.otherAddon() game.move(ALL_BAGS, 100, 300) end
  game.openBags(ALL_BAGS)
  game.layOut()
  expectWhere("bags in the upper left corner", game, 100, 662, 430, 58)
  expectPlaceOfTooltip("bags in the upper left corner", game, 260, 128, BELOW_IT, "beside")

  -- "The mouse on its way across the price row". It goes from the first type over the line to a rarity, and at each
  -- step the same items light up as in a row in which the line does not answer. pixels, seconds: of one step.
  -- Returns what there was at each step and a frame later, and at how many the line and the tooltip were there.
  local function cross(opened, pixels, seconds)
    local steps, onLine, tooltips = {}, 0, 0
    local function look()
      table.insert(steps, ("%s %s %s"):format(tostring(opened.pointed()), opened.look(), opened.read()))
      if opened.strip() ~= "" then onLine = onLine + 1 end
      if opened.readTooltip() ~= "" then
        tooltips = tooltips + 1
        assert(not opened.pointed() and opened.strip() ~= "", "the tooltip stays when the mouse has left the line")
      end
    end
    local function middleOf(part)
      local left, right, top, bottom = opened.edgesOf(part)
      return (left + right) / 2, (top + bottom) / 2
    end
    local signs = opened.row.signs
    local fromX, fromY = middleOf(signs.weapon)
    for _, target in ipairs({ opened.auctionArea(), signs[4] }) do
      local toX, toY = middleOf(target)
      local count = math.ceil(math.sqrt((toX - fromX) ^ 2 + (toY - fromY) ^ 2) / pixels)
      for step = 1, count do
        opened.moveMouse(fromX + (toX - fromX) * step / count, fromY + (toY - fromY) * step / count)
        look()
        opened.wait(seconds)
        look()
      end
      fromX, fromY = toX, toY
    end
    return table.concat(steps, "\n"), onLine, tooltips
  end
  for name, window in pairs({ ["combined bags"] = ALL_BAGS, ["a separate bag"] = 1 }) do
    for _, order in ipairs(ORDERS) do
      for pace, way in pairs({ slowly = { 3, 0.03 }, fast = { 29, 0.016 }, ["in one go"] = { 1000, 0.29 } }) do
        local at = ("%s, %s"):format(name, pace)
        local function open() return openMarket(withOrder(order, { bags = { [0] = "wsbaucrqpg" } }), nil, window) end
        local inert = open()
        inert.auctionArea().takesMouse = nil
        local expected, never = cross(inert, unpack(way))
        expectEqual("a line that does not answer, " .. at, never, 0)
        game = open()
        local steps, onLine, tooltips = cross(game, unpack(way))
        expectEqual("what lights up on the way over the line, " .. at, steps, expected)
        assert(onLine > 0, "the mouse has not crossed the line, " .. at)
        expectEqual("a tooltip on the way, " .. at, tooltips > 0, pace == "slowly")
        expectNothing("after the way over the line, " .. at, game)
        expectEqual("the sign after the way, " .. at, game.pointed(), 4)
      end
    end
  end
  -- "Several times" and "Off and on again"
  for _, order in ipairs(ORDERS) do
    game = openMarket(withOrder(order, { bags = potions() }))
    for time = 1, 5 do
      game.pointAtAuction()
      expectEqual("several times, on the line, time " .. time, readAuction(game), ON_POTIONS .. "|")
      game.wait(0.1)
      game.pointAt(time % 2 == 1 and 1 or "usable")
      expectEqual("several times, on a sign, time " .. time, readAuction(game), "|")
      game.wait(0.1)
    end
    expectNothing("several times", game)
    expectEqual("several times, the sign at the end", game.lit(), "u")
    expectEqual("several times, how often the tooltip was taken", game.countTooltips(), 0)

    game.pointAtAuction()
    game.wait(0.2)
    game.pointAt("usable")
    game.pointAtAuction()
    expectComes("off and on again", game, ON_POTIONS)
  end

  -- "Loot while pointing": the row makes room for a longer sum at once, because no sign is pointed at. The strip goes
  -- along, and neither strip nor tooltip goes away in between or is made anew. With ten signs the row gets another
  -- form.
  for _, order in ipairs(ORDERS) do
    for _, isThere in ipairs({ true, false }) do
      local at = isThere and ", with the tooltip" or ", before the tooltip"
      game = openMarket(withOrder(order, { bags = { [0] = "c---" }, saved = { rowSigns = withTenSigns() } }))
      game.pointAtAuction()
      game.wait(isThere and 0.31 or 0.1)
      local hint, hidden = isThere and ON_TOP .. AUCTION_HINT or "", 0
      game.auctionArea():HookScript("OnHide", function() hidden = hidden + 1 end)
      local function expectStays(name, letters, sums, strip)
        local tooltips = game.countTooltips()
        game.setBags({ [0] = letters })
        expectEqual(name .. at, game.read(), sums)
        expectEqual(name .. ", strip and tooltip" .. at, readAuction(game), strip .. "|" .. hint)
        expectEqual(name .. ", how often the tooltip was taken" .. at, game.countTooltips(), tooltips)
        expectEqual(name .. ", how often the line was hidden" .. at, hidden, 0)
        game.updateTooltip()
        expectEqual(name .. ", a moment later" .. at, game.readTooltip(), hint)
      end
      -- In one line of signs the middle begins at 159 and is 130 wide, and the row is 56 high.
      expectEqual("the strip before the loot" .. at, game.strip(), "166 34 116 18")
      -- "1() 40[]" is 60 + 5.4 wide, a little more than the widest word.
      expectStays("loot while pointing", "cc--", "Sell Price | Vendor | 1() 20[] | Auction | 1() 40[]",
        "165.8 34 116.4 18")
      expectStays("a longer sum while pointing", "cu--", "Sell Price | Vendor | 70[] | Auction | 82[] 50<>",
        "161.8 34 124.4 18")
      -- 35 + 8 + 128 + 8.1 = 179.1 for the block around 212
      expectStays("richer while pointing at the line", "cl--",
        "Sell Price | Vendor | 60[] 5<> | Auction | 1,235() 26[] 78<>", "118.5 35 187.1 18")
      game.wait(0.21) -- 0.31 seconds since the mouse has come: loot does not begin them anew
      expectEqual("loot while pointing, the tooltip in the end" .. at, readAuction(game),
        "118.5 35 187.1 18|" .. ON_TOP .. AUCTION_HINT)
    end
  end

  -- "Things change while the player points": when the line goes, strip and tooltip go at the same moment, and a tooltip
  -- that has not come yet does not come. "Someone else's tooltip" stays each time. seconds: since the mouse has come
  local function failFive(opened)
    setMarket(opened, { s = fail, w = fail, r = fail, n = fail, l = fail })
    opened.setBags({ [0] = "uswrnl" })
  end
  for _, order in ipairs(ORDERS) do
    for name, act in pairs({
      ["the mouse leaves"] = function(opened) opened.pointAway() end,
      ["the mouse goes to a sign"] = function(opened) opened.pointAt("usable") end,
      ["the command hides the row"] = function(opened) opened.typeCommand() end,
      ["Escape"] = function(opened) opened.escape() end,
      ["the last bag closes"] = function(opened) opened.closeBags(ALL_BAGS) end,
      ["the interface is hidden"] = function(opened) opened.showInterface(false, true) end,
      ["a window covers the row"] = function(opened) opened.cover(true) end,
      ["the switch"] = function(opened) opened.ns.switchTSM(false) end,
      ["the fifth error"] = failFive,
      ["the bags get empty"] = function(opened) opened.setBags({ [0] = "------" }) end,
    }) do
      for _, seconds in ipairs({ 0.1, 0.31 }) do
        for _, isTaken in ipairs({ false, true }) do
          local at = ("%s after %g seconds%s"):format(name, seconds, isTaken and ", tooltip taken" or "")
          game = openMarket(withOrder(order, { bags = { [0] = "u-----" } }), { u = 250 })
          game.pointAtAuction()
          game.wait(seconds)
          expectEqual("before " .. at, readAuction(game),
            ON_POTIONS .. "|" .. (seconds > 0.3 and ON_TOP .. AUCTION_HINT or ""))
          if isTaken and seconds > 0.3 then game.takeTooltip() end
          act(game)
          if isTaken and seconds < 0.3 then game.takeTooltip() end
          expectNothing(at, game, isTaken and "Hearthstone")
          if name == "the fifth error" then
            expectEqual(at .. ", errors", game.tsm.errors, 5)
            expectEqual(at .. ", prices", game.row.plan.prices, 1)
          end
        end
      end
    end
    -- After the mouse has left, the tooltip of a bag item stays whatever is looted meanwhile.
    game = openMarket(withOrder(order, { bags = potions() }))
    game.pointAtAuction()
    game.wait(0.31)
    game.pointAway()
    game.takeTooltip()
    for _, letters in ipairs({ "uc--", "ucl-", "----" }) do game.setBags({ [0] = letters }) end
    expectNothing("the tooltip of a bag item", game, "Hearthstone")

    -- "When the line comes back, pointing SHALL work again", also without a move of the mouse.
    game = openMarket(withOrder(order, { bags = potions() }))
    game.pointAtAuction()
    game.wait(0.31)
    for name, act in pairs({
      ["the switch"] = function()
        game.ns.switchTSM(false)
        game.nextFrame()
        game.ns.switchTSM(true)
      end,
      ["the last bag closes, the first one opens"] = function()
        game.closeBags(ALL_BAGS)
        game.reopen({}, { ALL_BAGS })
      end,
      ["the interface"] = function()
        game.showInterface(false)
        game.showInterface(true, true)
      end,
      ["the bags are full again"] = function()
        game.setBags({ [0] = "----" })
        game.setBags({ [0] = "u---" }, true)
        game.nextFrame()
      end,
    }) do
      act()
      game.nextFrame()
      expectComes("the line comes back, " .. name, game, ON_POTIONS)
    end
    -- A bag is swapped in one frame, so the row closes and opens at once.
    game.reopen({ ALL_BAGS }, { ALL_BAGS }, true)
    game.nextFrame()
    game.wait(0.31)
    expectEqual("a bag is swapped under the mouse", readAuction(game), ON_POTIONS .. "|" .. ON_TOP .. AUCTION_HINT)
  end

  -- "In the price row a click or a right-click on the line": nothing happens, nothing falls through, and nothing can be
  -- dragged, before and after the tooltip has come.
  for _, window in ipairs({ ALL_BAGS, 1 }) do
    game = openMarket({ bags = potions() }, nil, window)
    local where = game.where()
    game.pointAtAuction()
    local function getState() return describe(game) .. game.look() .. readAuction(game) end
    for _, at in ipairs({ ", before the tooltip", ", with the tooltip" }) do
      local before = getState()
      for _, button in ipairs({ "LeftButton", "RightButton" }) do
        expectEqual(button .. " on the line, what takes it" .. at, game.click(button), "row")
        expectEqual(button .. " on the line, afterwards" .. at, getState(), before)
        game.nextFrame()
        expectEqual(button .. " on the line, a frame later" .. at, getState(), before)
      end
      expectEqual("dragged by the line" .. at, game.pickUp(), false)
      game.release("LeftButton")
      game.wait(0.31)
    end
    expectPlace("after the clicks on the line", game, where, nil)
    expectEqual("sounds of the clicks on the line", #game.sounds, 0)
    expectEqual("cursor on the line", game.cursor, nil)
  end

  -- Bags open and close under the mouse: either the line answers or the part by which the row is dragged, never both.
  -- The row stands without bags where it does above them.
  for _, order in ipairs(ORDERS) do
    game = marketGame(withOrder(order, { bags = potions(), saved = savedAt(925.33, 447) }), { u = 250 })
    game.typeCommand()
    game.pointAtAuction()
    game.wait(1)
    expectEqual("the row without a bag", readAuction(game), "|" .. TO_MOVE .. RESET .. AUCTION_BELOW)
    expectEqual("the row without a bag, cursor", game.cursor, MOVE_CURSOR)
    game.reopen({}, { ALL_BAGS })
    expectEqual("the first bag opens under the mouse", game.readTooltip() .. tostring(game.cursor), "nil")
    game.nextFrame()
    expectWhere("the first bag opens under the mouse", game, 925.33, 447, 430, 58)
    expectComes("the first bag opens under the mouse", game, ON_POTIONS)
    game.reopen({ ALL_BAGS }, {})
    expectNothing("the last bag closes under the mouse", game)

    -- "See to it that no tooltip comes during a drag": the 0.3 seconds of the line are over in the middle of one.
    game.openBags(ALL_BAGS)
    game.pointAtAuction()
    game.wait(0.1)
    game.reopen({ ALL_BAGS }, {})
    game.typeCommand()
    game.nextFrame()
    expectEqual("picked up right after the line has gone", game.pickUp(), true)
    game.carry(600, 300)
    expectNothing("a drag right after the line has gone", game)
    game.carry(925.33, 447)
    game.reopen({}, { ALL_BAGS }) -- which ends the drag
    game.nextFrame()
    expectComes("the bags end the drag", game, ON_POTIONS)
    game.letGo()
    expectEqual("let go late", readAuction(game), ON_POTIONS .. "|" .. ON_TOP .. AUCTION_HINT)

    -- The keyring opens and closes no row, but counts as a window. With the six types alone the middle of the free row
    -- begins at 1092 and ends at 1328, from 300 to 356. Above the keyring the row is 88 high from 275 on, and the line
    -- at 320 and 1266.
    local types = {}
    for quality = 0, 5 do types[quality] = false end
    game = marketGame(withOrder(order, { bags = potions(), saved = {
      rowSigns = types, panelPlace = { left = 933, bottom = 300 },
    } }), { u = 250 })
    game.typeCommand()
    game.moveMouse(1266, 320)
    for time = 1, 2 do
      local at = ", time " .. time
      expectEqual("before the keyring opens" .. at, readAuction(game), "|" .. TO_MOVE .. RESET .. AUCTION_BELOW)
      expectEqual("before the keyring opens, a click" .. at, game.click("LeftButton"), "grip")
      game.openBags(KEYRING)
      expectWhere("above the keyring" .. at, game, 1177.33, 275, 178, 88)
      game.nextFrame()
      expectComes("the keyring opens under the mouse" .. at, game, "26.8 34 124.4 18")
      expectEqual("the keyring opens, a click" .. at, game.click("LeftButton"), "row")
      expectEqual("the keyring opens, cursor" .. at, game.cursor, nil)
      game.closeBags(KEYRING)
      game.nextFrame()
    end
  end

  -- The preview of the page beside it does not answer, with two prices too, and neither does it follow the row.
  game = openBoth({ bags = potions() }, { u = 250 })
  game.pointAtAuction()
  expectComes("beside the open page", game, ON_POTIONS)
  game.inPreview(function()
    expectEqual("two prices in the preview", game.row.plan.prices, 2)
    for _, part in ipairs(game.getOwn()) do
      assert(not part.takesMouse and not next(part.scripts) and part.alpha ~= 0.2,
        "a part of the preview takes the mouse")
    end
  end)
end

print("row_test: ok")

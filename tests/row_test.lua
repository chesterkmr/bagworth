-- Run from the repo root: luajit tests/row_test.lua
-- Loads every file of Baggregate.toc with stand-ins for the game's functions, puts price rows together, and looks at
-- their signs, their names, the settings of the row, and what stands where in which letters. All expected numbers are
-- those of build-sheet.md and design.md of the change add-highlight-row, or worked out from them by hand. The
-- stand-ins stop the test at any global name they do not have.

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

local TYPES = {
  "weapon", "armor", "usable", "material", "recipe", "quest", "leftover", "key", "bag", "junk", "other", "boe", "bound",
}
local AT_FIRST = "Weapons, Armor, Consumables, Reagents, Recipes, Quest Items, "
  .. "Poor, Common, Uncommon, Rare, Epic, Legendary"

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function join(...)
  local numbers = { ... }
  for index, number in ipairs(numbers) do numbers[index] = ("%.4g"):format(number) end
  return table.concat(numbers, " ")
end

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
local function newGame(case)
  case = case or {}
  local game = { classQuestions = 0, colors = {} }
  local callbacks = {}
  for quality, color in pairs(COLORS) do
    game.colors[quality] = { r = color[1], g = color[2], b = color[3] }
  end

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(1365, 768)
  game.edgesOf = standIns.addPlaces(game, Own, uiParent)
  game.createFrame, game.uiParent = createFrame, uiParent
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  standIns.addLetters(Own, getLineHeight, LETTER_WIDTH)
  function Own:GetUnboundedStringWidth() return self:GetUnboundedStringWidthForText(self.text) end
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

  -- The bag windows and the bank, all closed
  local function newWindow(name)
    return standIns.newBagWindow(name, { IsVisible = function() return false end, GetID = function() return 0 end })
  end
  -- As Blizzard_SharedXML/FormattingUtil.lua:72 writes it, without the coins of which there are none. Here a coin is as
  -- wide as two letters.
  local function getMoneyString(copper, separatesThousands)
    assert(separatesThousands == true, "a sum without its commas")
    local parts = {}
    for index, coin in ipairs({ { 10000, "g", "()" }, { 100, "s", "[]" }, { 1, "c", "<>" } }) do
      local count = math.floor(copper / coin[1])
      copper = copper % coin[1]
      if count > 0 or index == 3 and #parts == 0 then
        local digits = ("%d"):format(count):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        table.insert(parts, digits .. coin[case.isColorblind and 2 or 3])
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
  local tooltipGlobals = standIns.newTooltip(game.colors[1])
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = {}, SlashCmdList = {},
    ContainerFrameCombinedBags = newWindow("combined bags"), ContainerFrame1 = newWindow("bag 1"),
    NUM_CONTAINER_FRAMES = 1, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    C_Item = strict("C_Item", { GetItemClassInfo = getItemClassInfo }),
    C_Timer = strict("C_Timer", { After = doNothing }),
    SOUNDKIT = {},
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 },
      AddOnRestrictionType = { Combat = 0 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      -- The client dump, LuaEnum.lua:4653
      ItemClass = strict("Enum.ItemClass", {
        Consumable = 0, Container = 1, Weapon = 2, Armor = 4, Tradegoods = 7, Recipe = 9, Questitem = 12, Key = 13,
      }),
      TooltipDataType = { Item = 0 },
    }),
    NineSliceUtil = {
      UpdateCornerCropping = doNothing, ApplyIdenticalCornersLayout = standIns.applyIdenticalCorners,
    },
    ColorManager = { GetColorDataForItemQuality = function(quality) return game.colors[quality] end },
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return case.textSize or 1 end }),
    GetFontInfo = getFontInfo,
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func
      end,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    AnchorUtil = { CreateAnchor = doNothing }, DropdownButtonMixin = { Event = {} },
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    GetMoneyString = getMoneyString,
    NORMAL_FONT_COLOR = game.colors[1], DISABLED_FONT_COLOR = game.colors[1],
    SELL_PRICE = "Sell Price", ITEM_UNSELLABLE = "No sell price", SEARCH_LOADING_TEXT = "Loading...",
    BONUS_ROLL_REWARD_MONEY = "Gold", XP = "XP",
    hooksecurefunc = standIns.newHooks(),

    -- Only for our other windows
    GetTime = function() return 1000 end,
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", QUEUED_STATUS_SUSPENDED = "Paused",
  }
  for quality, name in pairs(NAMES) do globals["ITEM_QUALITY" .. quality .. "_DESC"] = name end
  for name, text in pairs(standIns.texts.English) do globals[name] = text end
  for name, value in pairs(standIns.newHistoryGlobals(createFrame, game)) do globals[name] = value end
  for name, value in pairs(standIns.newOptionsGlobals(game, createFrame, uiParent)) do globals[name] = value end
  for name, value in pairs(standIns.newButtonGlobals(game)) do globals[name] = value end
  for name, value in pairs((standIns.newSignGlobals())) do globals[name] = value end
  for name, value in pairs(standIns.newXPGlobals()) do globals[name] = value end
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
  for index = 1, #created do
    local frame = created[index]
    if frame.events.ADDON_LOADED then frame.scripts.OnEvent(frame, "ADDON_LOADED", "Baggregate") end
  end
  game.db = globals.BaggregateDB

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
    game.widest = ns.measurePriceRow(row, game.summary)
    ns.arrangePriceRow(row, ns.layOutPriceRow({
      width = (options.width or COMBINED) / size, left = options.left or 6, right = options.right or 6,
      widest = game.widest, textSize = ns.scale(1), size = size, prices = #row.prices,
    }))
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

  -- What stands in the middle: name and price, with the font of each if asked for, and its alpha if it has one
  function game.read(withFonts)
    local texts = {}
    for _, part in ipairs(getParts(game.row.middle)) do
      if part.text then
        local alpha = part.alpha and part.alpha ~= 1 and " at " .. part.alpha or ""
        table.insert(texts, part.text .. (withFonts and " in " .. part.font or "") .. alpha)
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
        local partLeft, partRight, partTop, partBottom = game.edgesOf(part)
        assert(math.abs(partLeft + partRight - left - right) < 1e-6, "a text is not in the middle: " .. part.text)
        assert(partLeft > left - 0.01 and partRight < right + 0.01, "a text reaches beyond the middle: " .. part.text)
        assert(partTop <= top and partBottom >= bottom, "a text is higher than the middle: " .. part.text)
        table.insert(texts, join(getLineHeight(part), (rowTop - (partTop + partBottom) / 2) / size))
      end
    end
    return table.concat(texts, ", ")
  end
  -- How much of the middle is free on each side of the price
  function game.free()
    local parts = getParts(game.row.middle)
    local price = parts[#parts]
    return join((game.row.middle:GetWidth() - price:GetUnboundedStringWidth()) / 2)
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
  expectEqual("the signs at first", game.names(), AT_FIRST)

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
  expectEqual("Quest Items stands where Recipes was", game.place(game.row.signs.quest), "100 0 24 36")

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
  expectEqual("signs with " .. before, game.names(), AT_FIRST)
  expectEqual("signs with " .. before .. " are kept", listChoices(game.db.rowSigns), before)
  game.ns.putInRow("quest", false)
  expectEqual("a choice after " .. before, game.ns.isInRow("quest"), false)
end

-- "A later version": it knows a sign more, and the player has gone back.
do
  local game = newGame({ saved = { rowSigns = { recipe = false, key = true, pet = true } } })
  local ns = game.ns
  game.open({}, { left = 6 })
  expectEqual("choices for the old signs", game.names(),
    "Weapons, Armor, Consumables, Reagents, Quest Items, Key, Poor, Common, Uncommon, Rare, Epic, Legendary")
  ns.putInRow("recipe", true)
  ns.putInRow("key", false)
  expectEqual("what a later version has saved", listChoices(game.db.rowSigns), "pet true")
end

do
  local game = newGame({ saved = {
    rowSize = 150, rowSigns = { recipe = false }, opensWithBags = false, highlight = "dark", textSize = "small",
  } })
  game.ns.resetRowSettings()
  for _, name in ipairs({ "rowSize", "rowSigns", "opensWithBags" }) do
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
    expectEqual(name .. ", signs", game.brightness(), brightness)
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

-- Where everything stands and what it is made of. 430 - 32 - 6 x 24 = 254 is where the rarities begin.
do
  local game = newGame()
  local row = game.open({ SWORD })
  expectEqual("the row", game.place(row), "0 0 430 36")
  expectEqual("the middle", game.place(row.middle), "148 0 106 36")
  expectEqual("the gear", game.place(row.gear), "402 6 24 24")
  local places = {}
  for index, entry in ipairs(game.getSigns()) do places[index] = game.place(entry.sign) end
  expectEqual("the signs", table.concat(places, ", "),
    "4 0 24 36, 28 0 24 36, 52 0 24 36, 76 0 24 36, 100 0 24 36, 124 0 24 36, "
    .. "254 0 24 36, 278 0 24 36, 302 0 24 36, 326 0 24 36, 350 0 24 36, 374 0 24 36")
  expectEqual("fonts", game.read(true), "Sell Price in BaggregateFontNormal | 4() in NumberFontNormalLarge")
  game.point("recipe")
  expectEqual("font of a word", game.read(true),
    "Recipes in BaggregateFontNormal | None in your bags in BaggregateFontHighlight")

  local art = {}
  for _, part in ipairs(game.getOwn()) do
    if part.atlas and (part.parent == row or part.parent == row.middle) then
      assert(not (part.tint or part.usesArtSize or part.alpha), "a picture of the row has a look of its own")
      art[part.atlas] = part
    end
  end
  expectEqual("the plate", game.place(art["common-dropdown-bg"]), "-10 -3 450 42")
  expectEqual("the light behind the price", game.place(art["UI-Character-Info-ItemLevel-Bounce"]), "148 0 106 36")

  -- One separate bag: the price above the signs. 30 + 4 for the texts, below them two lines of 24
  row = game.open({ SWORD }, { width = SEPARATE })
  expectEqual("the narrow row", game.place(row), "0 0 178 88")
  expectEqual("the narrow row, middle", game.place(row.middle), "4 2 170 34")
  expectEqual("the narrow row, gear", game.place(row.gear), "150 36 24 24")
  expectEqual("the narrow row, first and last sign",
    game.place(row.signs.weapon) .. ", " .. game.place(row.signs[5]), "4 36 24 24, 124 60 24 24")
end

-- Letters and lines. Each: width, size, Text Size, sum in copper, then with coins and with letters: the widest text,
-- the height of the row, and of name and sum how high the letters are and where the middle of the line is.
-- The widest of the names and words is "None in your bags", 85 at 10. 14 signs of a sum are 105 at 15, 19 are 142.5.
-- Widths are rounded up.
do
  local SUM, HUGE = 123456, 1234567890 -- "12() 34[] 56<>" or "12g 34s 56c", "123,456() 78[] 90<>" or "123,456g 78s 90c"
  for _, case in ipairs({
    { COMBINED, 1, 1, 100, { 85, 36, "10 9, 15 24" }, { 85, 36, "10 9, 15 24" } },
    { COMBINED, 1, 1, SUM, { 105, 52, "10 17, 15 32" }, { 85, 36, "10 9, 15 24" } },
    { COMBINED, 1, 1, HUGE, { 143, 52, "10 17, 15 32" }, { 120, 52, "10 17, 15 32" } },
    -- Small: 8.571, 12.857. The block is 25.71 high, and 36 stays the least for the row.
    { COMBINED, 1, 0.8571, SUM, { 90, 36, "8.571 10.29, 12.86 23.14" }, { 73, 36, "8.571 10.29, 12.86 23.14" } },
    -- 200%: 60 + 6. Two lines have 250 for the middle, three 298.
    { COMBINED, 1, 2, SUM, { 210, 66, "20 15, 30 45" }, { 170, 66, "20 15, 30 45" } },
    { COMBINED, 1, 2, HUGE, { 285, 76, "20 20, 30 50" }, { 240, 66, "20 15, 30 45" } },

    { SEPARATE, 1, 1, SUM, { 105, 88, "10 10, 15 25" }, { 85, 88, "10 10, 15 25" } },
    { SEPARATE, 1, 1, HUGE, { 143, 88, "10 10, 15 25" }, { 120, 88, "10 10, 15 25" } },
    -- 26 + 4 + 2 for the texts at Small, and the two lines
    { SEPARATE, 1, 0.8571, HUGE, { 123, 84, "8.571 9.286, 12.86 22.14" }, { 103, 84, "8.571 9.286, 12.86 22.14" } },
    -- As large as the width allows: 2 x 170 / 210 = 1.619, 2 x 170 / 170 = 2, 340 / 285 = 1.193, 340 / 240 = 1.417.
    -- The heights are 48.57, 60, 35.79 and 42.5, rounded up, and 58. The block is in the middle of what is rounded up.
    { SEPARATE, 1, 2, SUM, { 210, 107, "16.19 13.93, 24.29 38.21" }, { 170, 118, "20 16, 30 46" } },
    { SEPARATE, 1, 2, HUGE, { 285, 94, "11.93 11.26, 17.89 29.16" }, { 240, 101, "14.17 12.75, 21.25 34" } },
    -- A row at 150% above one bag is 118.67 wide, and its middle 110.67: 110.67 / 143 = .7739. 24 + 10 + 4 lines
    { SEPARATE, 1.5, 1, HUGE, { 143, 130, "7.739 9.035, 11.61 20.64" }, { 120, 134, "9.222 9.7, 13.83 23.53" } },
  }) do
    local width, size, textSize, sum = unpack(case)
    for index, isColorblind in ipairs({ false, true }) do
      local expected = case[4 + index]
      local name = ("%d wide, size %g, Text Size %g, %d copper, %s"):format(width, size, textSize, sum,
        isColorblind and "letters" or "coins")
      local game = newGame({ textSize = textSize, isColorblind = isColorblind })
      local hoard = { quality = 2, kind = "weapon", count = 1, price = sum }
      local row = game.open({ hoard }, { width = width, size = size })
      expectEqual(name .. ", widest text", game.widest, expected[1])
      expectEqual(name .. ", height", join(row:GetHeight()), join(expected[2]))
      expectEqual(name .. ", texts", game.heights(), expected[3])
      game.point("weapon")
      expectEqual(name .. ", texts while pointing", game.heights(), expected[3])
      game.point("recipe")
      game.heights() -- stops if the word does not fit
    end
  end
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

-- A sum that gets too wide while the player points at a sign: smaller letters, 3 free on each side, and no new place.
do
  local game = newGame()
  local row = game.open({ SWORD })
  local before = game.place(row.signs[5])
  local function getHoard(price) return { { quality = 2, kind = "weapon", count = 1, price = price } } end
  game.change(getHoard(12345678), "weapon") -- "1,234() 56[] 78<>", 127.5 wide. 15 x 100 / 127.5
  expectEqual("too wide, sum", game.read(), "Weapons | 1,234() 56[] 78<>")
  expectEqual("too wide, letters", game.heights(), "10 9, 11.76 24")
  expectEqual("too wide, free on each side", game.free(), "3")
  expectEqual("too wide, height of the row", row:GetHeight(), 36)
  expectEqual("too wide, last sign", game.place(row.signs[5]), before)
  game.change(getHoard(123456), "weapon") -- 105 wide, and the middle is 106
  expectEqual("just narrow enough, letters", game.heights(), "10 9, 15 24")
  expectEqual("just narrow enough, free on each side", game.free(), "0.5")
end

-- A word starts at 12 and gets smaller, but never below 10.
for _, case in ipairs({
  { "Kein Verkaufspreis", COMBINED, "10 9, 11.11 24", "3" }, -- 108 at 12, and 12 x 100 / 108
  { "Nicht zu verkaufen", COMBINED, "10 9, 11.11 24", "3" },
  { "No sell price", COMBINED, "10 9, 12 24", "14" }, -- 78 of 106
  { ("x"):rep(20), COMBINED - 2, "10 9, 10 24", "2" }, -- 100 at 10. The middle is 104, and with 3 free it would be 9.8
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
    "common-dropdown-a-button-settings-shadowless 402 6 24 24")
  expectEqual("the real row looks like the preview",
    game.read() .. ", " .. game.brightness() .. ", " .. game.heights() .. ", " .. game.place(row.gear), preview)
end

print("row_test: ok")

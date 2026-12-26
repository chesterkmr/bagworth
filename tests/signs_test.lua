-- Run from the repo root: luajit tests/signs_test.lua
-- Loads every file of Baggregate.toc with stand-ins for the game's functions, opens the game's bags, moves, loots and
-- searches items in them, and looks at the signs over the slots: which item has which, how every part of it looks, and
-- how often the game was asked. The bag windows and item buttons stop the test at a written field and at any call they
-- do not have, such as one that hooks them or gives them a script.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

-- The game's bag windows. 1 to 5 are those of the backpack and of the four bags.
local COMBINED, BACKPACK, BAG_1, BAG_2, BAG_3, BAG_4, REAGENT_BAG, KEYRING = 0, 1, 2, 3, 4, 5, 6, 7
local BAGS = { -- by window
  [COMBINED] = { 0, 1, 2, 3, 4 }, [BACKPACK] = { 0 }, [BAG_1] = { 1 }, [BAG_2] = { 2 }, [BAG_3] = { 3 },
  [BAG_4] = { 4 }, [REAGENT_BAG] = { 5 }, [KEYRING] = { -1 },
}
-- Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:77. The cooldown is a child of the slot, so it lies one above.
local SLOT_LEVEL = 10
local SIGN_RAISE, OVERLAY_RAISE = 4, 5
local EVENTS = "BAG_UPDATE GET_ITEM_INFO_RECEIVED INVENTORY_SEARCH_UPDATE"
local FRAMES_TO_PLAY = 10

-- A bag is written as one letter per slot, "-" for an empty one.
local ITEMS = {
  p = { name = "Healing Potion", quality = 1, class = 0, subclass = 1 },
  c = { name = "Wool Cloth", quality = 1, class = 7, subclass = 5 },
  s = { name = "White Sword", quality = 1, class = 2, subclass = 7, equipLoc = "INVTYPE_WEAPON" },
  g = { name = "Green Sword", quality = 2, class = 2, subclass = 7, equipLoc = "INVTYPE_WEAPON" },
  d = { name = "Gray Sword", quality = 0, class = 2, subclass = 7, equipLoc = "INVTYPE_WEAPON" },
  b = { name = "Gray Bone", quality = 0, class = 15, subclass = 0 },
  h = { name = "Hearthstone", quality = 1, class = 15, subclass = 0 },
  k = { name = "Key of a Quest", quality = 1, class = 13, subclass = 0, isQuestItem = true },
  l = { name = "Old Letter", quality = 1, class = 15, subclass = 0, startsQuest = 1423 },
  q = { name = "Tough Wolf Meat", quality = 1, class = 12, subclass = 0, isQuestItem = true },
  a = { name = "Blue Plate", quality = 3, class = 4, subclass = 4, equipLoc = "INVTYPE_CHEST" },
  m = { name = "Mana Agate", quality = 1, class = 4, subclass = 0 },
  r = { name = "Green Recipe", quality = 2, class = 9, subclass = 1 },
  n = { name = "Small Bag", quality = 1, class = 1, subclass = 0, equipLoc = "INVTYPE_BAG" },
}
local itemByLink = {}
do
  local nextID = 100
  for letter, item in pairs(ITEMS) do
    item.id, item.link, item.price, item.letter = nextID, "link of " .. item.name, 10, letter
    itemByLink[item.link] = item
    nextID = nextID + 1
  end
end

-- What the build sheet says of each part, as describe below writes it

local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local MIRRORED = "10.5 x 10.5 at 0 0, 1 1 1, 0.126 0.0009766 0.0009766 0.126"
local PICTURES = {
  weapon = "Crosshair_Attack_32 10.5 x 10.5 at 0 0, 1 1 1, whole",
  armor = "Warfronts-BaseMapIcons-Empty-Armory 21.5 x 20.5 at 0 0, 1 1 1, whole",
  usable = "1450460 " .. MIRRORED,
  material = "Mobile-Herbalism 10 x 10 at 0 0, 1 1 1, whole",
  recipe = "Crosshair_WorkOrders_32 12 x 12 at -1.5 0, 1 1 1, whole",
  quest = "QuestNormal 13 x 13 at 0 0, 1 1 1, whole",
  leftover = "checkmark-minimal 17 x 16.5 at -1.75 -3, 0 0 0, whole",
  bag = "gamepad-radial-icon-bags 13.5 x 14 at 0 0, 1 1 1, whole",
  junk = "bags-junkcoin 15 x 13.5 at 0 0, 1 1 1, whole",
  other = "Crosshair_buy_32 12.5 x 12.5 at -1 0, 1 1 1, whole",
  key = "Interface\\Icons\\INV_Misc_Key_14 9 x 9 at 0 0, 1 1 1, 0.06 0.94 0.06 0.94",
}
local NOT_MIRRORED = "Mobile-Alchemy 10.5 x 10.5 at 0 0, 1 1 1, whole"
-- In what a test reads, a sign is a large letter, or a small one if it is dark.
local LETTERS = {
  weapon = "W", armor = "A", usable = "U", material = "M", recipe = "R", quest = "Q", leftover = "L", bag = "B",
  junk = "J", other = "O", key = "K",
}

-- The colors that the player has chosen for the qualities, and what the ring makes of them. 8 is a quality without one.
local COLORS = {
  [0] = { 0.6, 0.5, 0.4 }, { 1, 0.9, 0.8 }, { 0.1, 1, 0 }, { 0, 0.4, 1 }, { 0.6, 0.2, 0.9 }, { 1, 0.5, 0 },
}
local RINGS = {
  [0] = "0.42 0.35 0.28", "0.7 0.63 0.56", "0.1 1 0", "0 0.4 1", "0.6 0.2 0.9", "1 0.5 0", [8] = "1 1 1",
}

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function join(...)
  local numbers = { ... }
  for index, number in ipairs(numbers) do numbers[index] = ("%.4g"):format(number) end
  return table.concat(numbers, " ")
end

-- ring: its color, that of RINGS if left out. picture: that of PICTURES if left out.
local function expectedLook(kind, quality, isShaded, ring, picture)
  local isNarrow, light = quality <= 1, kind == "leftover" and "0.8 0.8 0.8" or "0 0 0"
  return table.concat({
    ("BACKGROUND %s 16 x 16 at 0 0, %s, whole"):format(CIRCLE, ring or RINGS[quality]),
    ("BORDER %s %s at 0 0, %s, whole"):format(CIRCLE, isNarrow and "14 x 14" or "13 x 13", light),
    "ARTWORK " .. (picture or PICTURES[kind]),
    ("OVERLAY %s 16 x 16 at 0 0, 0 0 0 0.8, whole%s"):format(CIRCLE, isShaded and "" or ", hidden"),
  }, "\n")
end

-- Every part of a sign, from the lowest layer up. Also returns what it says of the picture alone.
local function describe(sign)
  local lines, picture = {}, nil
  for index, layer in ipairs({ "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }) do
    for _, texture in ipairs(sign.textures) do
      if texture.layer == layer then
        assert(not lines[index], "two pictures in the layer " .. layer)
        local place = texture.points.CENTER
        assert(place.relativeTo == sign and place.relativePoint == "CENTER" and not next(texture.points, "CENTER")
          and next(texture.points) == "CENTER", "a picture hangs on something else than the middle of its sign")
        assert(not (texture.covers or texture.blendMode or texture.alpha or texture.usesArtSize),
          "a picture with a size or a look of its own")
        local look = ("%s %s x %s at %s, %s, %s"):format(texture.atlas or texture.file, join(texture.width),
          join(texture.height), join(place.x, place.y), texture.tint, texture.coordinates or "whole")
        if layer == "ARTWORK" then picture = look end
        lines[index] = layer .. " " .. look .. (texture.shown and "" or ", hidden")
      end
    end
  end
  expectEqual("pictures of a sign", #sign.textures, #lines)
  return table.concat(lines, "\n"), picture
end

-- Logs in with every bag closed, and with the bag panel switched off, so that only the signs ask about the bags.
-- bags: [bag] = its letters. case, each left out for the usual:
-- answers: when the game tells of an item that it did not know: "inside" the call that asks for it, or "later". If left
-- out, never. hasBagAddon: whether another addon keeps the game's bag windows below a hidden frame.
-- isOff: whether the player has switched the signs off before.
-- isLate: whether the bag windows still count as out of sight when the game says that the interface is back. That is
-- not known, so both have to be right.
local function newGame(bags, case)
  case = case or {}
  local game = { bags = bags, unknown = {}, colors = {}, sounds = {}, atlasInfo = nil }
  for quality, color in pairs(COLORS) do
    game.colors[quality] = { r = color[1], g = color[2], b = color[3] }
  end
  local after, nextFrame = standIns.newAfter(function() return 1000 end)
  local hook, runHooks = standIns.newHooks()
  local signGlobals, tellContext = standIns.newSignGlobals()
  local callbacks = {}
  game.nextFrame, game.tellContext = nextFrame, tellContext

  -- Our own frames

  local created, Own, createFrame = standIns.newFrames(game)
  game.created = created
  local uiParent = createFrame()
  game.uiParent = uiParent
  uiParent:SetSize(1365, 768)
  standIns.addPlaces(game, Own, uiParent)
  local getFontInfo = standIns.addFonts(Own, FONT_HEIGHTS)
  local createTexture = Own.CreateTexture
  function Own:CreateTexture(_, layer)
    local texture = createTexture(self)
    texture.layer = layer
    self.textures = self.textures or {}
    table.insert(self.textures, texture)
    return texture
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
  function Own:SetBlendMode(mode) self.blendMode = mode end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  -- A new parent changes strata and level: Blizzard_SharedXMLBase/FrameUtil.lua:591-600
  function Own:SetParent(parent) self.parent, self.strata, self.level = parent, nil, nil end
  for _, name in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouseWheel" }) do
    Own[name] = Own.EnableMouse
  end
  function Own:IsMouseOver() return self == game.focus end
  function Own:IsMouseMotionFocus() return self == game.focus end

  -- What the game tells of an item

  local questions = {} -- [name of a function] = how often it was asked about an item or a slot
  local function count(name) questions[name] = (questions[name] or 0) + 1 end
  function game.takeQuestions()
    local lines = {}
    for name, times in pairs(questions) do table.insert(lines, name .. " " .. times) end
    table.sort(lines)
    questions = {}
    return table.concat(lines, ", ")
  end

  local function getItem(bag, slot)
    assert(game.bags[bag] and slot >= 1 and slot <= #game.bags[bag], "there is no such slot")
    return ITEMS[game.bags[bag]:sub(slot, slot)]
  end
  local function fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end
  game.fire = fire
  -- The game has tried to load an item. In game.unknown, by letter, is what it does not know yet: "quality" or "type".
  function game.answer(letter, success)
    if success then game.unknown[letter] = nil end
    fire("GET_ITEM_INFO_RECEIVED", ITEMS[letter].id, success)
  end

  local function getContainerItemInfo(bag, slot)
    count("GetContainerItemInfo")
    local item = getItem(bag, slot)
    if not item then return end
    return strict("slotInfo", {
      itemID = item.id, hyperlink = item.link, itemName = item.name, isBound = false, stackCount = 1, iconFileID = 1,
      hasNoValue = false, quality = game.unknown[item.letter] ~= "quality" and item.quality or nil,
    }, { quality = true })
  end
  local function getQuestInfo(bag, slot)
    count("GetContainerItemQuestInfo")
    local item = getItem(bag, slot)
    return strict("questInfo", {
      isQuestItem = item.isQuestItem or false, questID = item.startsQuest, isActive = false,
    }, { questID = true })
  end
  local function getItemInfoInstant(link)
    count("GetItemInfoInstant")
    local item = itemByLink[link]
    if game.unknown[item.letter] == "type" then return end
    return item.id, "type", "subtype", item.equipLoc or "", 1, item.class, item.subclass
  end
  local function getItemInfo(link)
    count("GetItemInfo")
    local item = itemByLink[link]
    if game.unknown[item.letter] then -- the call starts the load, and returns nothing even if that ends inside it
      if case.answers == "inside" then
        game.answer(item.letter, true)
      elseif case.answers == "later" then
        after(0, function() game.answer(item.letter, true) end)
      end
      return
    end
    return item.name, link, item.quality, 1, 1, "type", "subtype", 1000, "", 1, item.price
  end

  -- The game's bag windows and item buttons. What the test knows about them is kept outside of them.

  local windows, slots = {}, {} -- slots: [item button] = what the test knows about it
  local isStillLate = false -- see case.isLate

  -- The game's own dark picture on a slot, for an item that does not match the search or cannot go into the open bank
  local function paint(owner)
    for _, button in ipairs(owner.buttons) do
      local slot = slots[button]
      local item = getItem(slot.bag, slot.slot)
      local isFiltered = item and game.searched and not item.name:lower():find(game.searched, 1, true)
      slot.isDark = item ~= nil and (isFiltered or game.isBankOpen and item.isQuestItem) or false
    end
  end
  local function paintAll()
    for index = COMBINED, KEYRING do paint(windows[index]) end
  end

  local function newButton(owner)
    local slot = { owner = owner }
    local button = strict("item button", {
      IsVisible = function() return slot.isInUse and owner.isVisible() end,
      GetLeft = function() return slot.bag ~= game.collapsed and 1000 or nil end, -- nil: no place on the screen
      GetRight = function() return 1037 end, GetTop = function() return 500 end,
      GetBottom = function() return 463 end, GetEffectiveScale = function() return 1 end,
      GetFrameLevel = function() return SLOT_LEVEL + owner.index end,
      GetBagID = function() return slot.bag end, GetID = function() return slot.slot end,
      ItemContextOverlay = strict("ItemContextOverlay", { IsShown = function() return slot.isDark end }),
    })
    slots[button] = slot
    return button
  end

  for index = COMBINED, KEYRING do
    local owner = { index = index, buttons = {}, free = {}, isOpen = false }
    function owner.isVisible()
      return owner.isOpen and uiParent:IsShown() and not isStillLate and not case.hasBagAddon or false
    end
    owner.window = standIns.newBagWindow("bag window", {
      IsVisible = owner.isVisible,
      GetID = function() return BAGS[index][1] end,
      GetLeft = function() return 1000 end, GetTop = function() return 500 end,
      GetRight = function() return 1178 end, GetBottom = function() return 242 end,
      GetEffectiveScale = function() return 1 end,
      EnumerateValidItems = function()
        assert(owner.isVisible(), "a bag window that is not visible was asked for its buttons")
        return ipairs(owner.buttons)
      end,
    })
    windows[index] = owner
  end

  -- The game hands out the buttons of a window anew each time it opens, the last slot first:
  -- Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1045-1078
  local function fill(owner)
    for _, button in ipairs(owner.buttons) do
      slots[button].isInUse = false
      table.insert(owner.free, button)
    end
    owner.buttons = {}
    for place = #BAGS[owner.index], 1, -1 do
      local bag = BAGS[owner.index][place]
      for number = #(game.bags[bag] or ""), 1, -1 do
        local button = table.remove(owner.free) or newButton(owner)
        local slot = slots[button]
        slot.isInUse, slot.bag, slot.slot = true, bag, number
        table.insert(owner.buttons, button)
      end
    end
    paint(owner)
  end

  local function layOut() runHooks("UpdateContainerFrameAnchors") end
  local act = {
    hide = function(index) windows[index].isOpen = false end,
    show = function(index)
      fill(windows[index])
      windows[index].isOpen = true
    end,
    raise = function() end, isCombined = function(index) return index == COMBINED end, layOut = layOut,
    update = function() fire("BAG_UPDATE", 0) end,
  }
  -- Closes and opens windows in one go. The next frame has not begun afterwards.
  function game.reopen(closed, opened, isByEvents) standIns.reopenBags(act, closed, opened, isByEvents) end
  function game.open(...)
    game.reopen({}, { ... })
    nextFrame()
  end
  function game.close(...)
    game.reopen({ ... }, {})
    nextFrame()
  end

  -- Changes what is in the bags, as far as the game goes in the same frame: first its events, then its slots.
  function game.beginChange(changed)
    for bag, letters in pairs(changed) do game.bags[bag] = letters end
    for bag in pairs(changed) do fire("BAG_UPDATE", bag) end
    paintAll()
  end
  function game.change(changed)
    game.beginChange(changed)
    nextFrame()
  end
  function game.search(text) -- nil for an empty field
    game.searched = text
    fire("INVENTORY_SEARCH_UPDATE")
    paintAll()
    nextFrame()
  end
  function game.openBank(isOpen)
    game.isBankOpen = isOpen
    tellContext()
    paintAll()
    nextFrame()
  end
  function game.changeColor(quality, r, g, b)
    game.colors[quality] = { r = r, g = g, b = b }
    standIns.newTrigger(callbacks)(nil, "ColorManager.OnColorDataUpdated")
    nextFrame()
  end

  -- A movie, for example, hides the interface with the bags open. Each open window lays out the bags then. When the
  -- interface comes back, only the combined one does: ContainerFrame.lua:808, 811-838, 2860
  function game.showInterface(shown)
    if not shown then
      uiParent:Hide()
      for index = COMBINED, KEYRING do
        if windows[index].isOpen then layOut() end
      end
    else
      isStillLate = case.isLate or false
      uiParent:Show()
      standIns.newTrigger(callbacks)(nil, "UI.TopLevelParentShown")
      isStillLate = false
      if windows[COMBINED].isOpen then layOut() end
    end
    nextFrame()
  end

  -- Loading

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local slashCommands = {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = {}, SlashCmdList = slashCommands,
    ContainerFrameCombinedBags = windows[COMBINED].window, NUM_CONTAINER_FRAMES = KEYRING,
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    BankFrame = strict("BankFrame", { IsVisible = function() return game.isBankOpen or false end,
      GetLeft = function() return 16 end, GetTop = function() return 652 end, GetRight = function() return 400 end,
      GetBottom = function() return 200 end, GetEffectiveScale = function() return 1 end }),
    C_Container = strict("C_Container", {
      GetContainerNumSlots = function(bag) return #(game.bags[bag] or "") end,
      GetContainerItemInfo = getContainerItemInfo, GetContainerItemQuestInfo = getQuestInfo,
    }),
    C_Item = strict("C_Item", { GetItemInfo = getItemInfo, GetItemInfoInstant = getItemInfoInstant }),
    hooksecurefunc = hook, C_Timer = { After = after },
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func -- an owner has one callback per event, so a second one ends the first
      end,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    ColorManager = strict("ColorManager", {
      GetColorDataForItemQuality = function(quality) return game.colors[quality] end,
      GetAtlasDataForNewItemQuality = doNothing,
    }),
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      ItemQualityMeta = { NumValues = 9 }, ItemClass = { Armor = 4 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      AddOnRestrictionType = { Combat = 0 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 },
    }),

    -- Only for our windows
    PlaySound = doNothing, SOUNDKIT = {}, SetCursor = doNothing,
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return 1 end }), GetFontInfo = getFontInfo,
    NORMAL_FONT_COLOR = gold, DISABLED_FONT_COLOR = gold,
    NineSliceUtil = {
      UpdateCornerCropping = doNothing, ApplyIdenticalCornersLayout = standIns.applyIdenticalCorners,
    },
    AnchorUtil = { CreateAnchor = doNothing }, DropdownButtonMixin = { Event = {} }, FILTER = "Filter",
    GetMoneyString = function(copper) return copper .. "c" end, COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",
    BONUS_ROLL_REWARD_MONEY = "Gold", XP = "XP", START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total",
    SELL_PRICE = "Sell Price",
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  for index = BACKPACK, KEYRING do globals["ContainerFrame" .. index] = windows[index].window end
  for _, values in ipairs({
    standIns.newHistoryGlobals(createFrame, game), standIns.newOptionsGlobals(game, createFrame, uiParent),
    standIns.newButtonGlobals(game), standIns.newXPGlobals(), (standIns.newTooltip(gold)), signGlobals,
    standIns.texts.English,
  }) do
    for name, value in pairs(values) do globals[name] = value end
  end
  local getAtlasInfo = signGlobals.C_Texture.GetAtlasInfo
  game.atlasInfo = getAtlasInfo("Mobile-Alchemy") -- nil if the game has no data for it
  globals.C_Texture = strict("C_Texture", {
    GetAtlasInfo = function(atlas) return getAtlasInfo(atlas) and game.atlasInfo end,
  })

  local writable = standIns.newWritable(toc)
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  local environment = strict("_G", globals, writable)
  globals._G = environment
  game.ns = {}
  standIns.loadFiles(game, toc, environment, game.ns)
  globals.BaggregateDB = { opensWithBags = false }
  if case.isOff then globals.BaggregateDB.itemSigns = false end
  fire("ADDON_LOADED", "Baggregate")
  for _, object in ipairs(created) do
    assert(not slots[object.parent], "a frame inside a slot")
    for index = COMBINED, KEYRING do
      assert(object.parent ~= windows[index].window or object.frameType == "Button", "a frame inside a bag window")
    end
  end
  game.takeQuestions()

  -- What the player sees

  local function isSign(object)
    local place = object.points and object.points.TOPRIGHT
    return place and slots[place.relativeTo] ~= nil
  end
  -- How many signs there are, and how many of them are shown, also those in a window that is closed
  function game.countSigns()
    local all, shown = 0, 0
    for _, object in ipairs(created) do
      if isSign(object) then all, shown = all + 1, shown + (object.shown and 1 or 0) end
    end
    return all .. " " .. shown
  end

  -- Returns the letter of a sign. It has to have the look, the place and the level that its slot asks for.
  local function readSign(sign, button)
    local slot = slots[button]
    local item = getItem(slot.bag, slot.slot)
    assert(slot.isInUse and item, "a sign was left over a slot without an item")
    local look, picture = describe(sign)
    local kind
    for name, text in pairs(PICTURES) do
      if text == picture then kind = name end
    end
    assert(kind, "a sign has a picture that is not in the build sheet: " .. picture)
    local color = game.colors[item.quality]
    local brightness = item.quality <= 1 and 0.7 or 1
    expectEqual("the sign on " .. item.name, look, expectedLook(kind, item.quality, slot.isDark,
      join(color.r * brightness, color.g * brightness, color.b * brightness)))

    local place = sign.points.TOPRIGHT
    expectEqual("place of the sign", ("%s %g %g"):format(place.relativePoint, place.x, place.y), "TOPRIGHT 0 0")
    expectEqual("the sign has a second place", next(sign.points, next(sign.points)), nil)
    expectEqual("size of the sign", join(sign.width, sign.height), "16 16")
    expectEqual("parent of the sign", sign.parent, slot.owner.window)
    expectEqual("strata of its own", sign.strata, nil) -- it has that of the bag window
    expectEqual("level of the sign", sign.level, button:GetFrameLevel() + SIGN_RAISE)
    expectEqual("the sign takes the mouse", sign.takesMouse, nil)
    expectEqual("a script of the sign", next(sign.scripts), nil)
    -- What the controller navigation could go to: Blizzard_GamepadSmartNavigation/Utility.lua:263-278
    expectEqual("kind of the sign", sign.frameType, "Frame")
    return slot.isDark and LETTERS[kind]:lower() or LETTERS[kind]
  end

  -- The open bags as "bag:slots", with one letter per slot: that of its sign, or "_" for none
  function game.look()
    local letters = {}
    for _, object in ipairs(created) do
      if isSign(object) and object:IsVisible() then
        local button = object.points.TOPRIGHT.relativeTo
        assert(not letters[button], "two signs lie over one slot")
        letters[button] = readSign(object, button)
      end
    end
    local texts = {}
    for index = COMBINED, KEYRING do
      for _, bag in ipairs(BAGS[index]) do
        local bagSlots = {}
        for _, button in ipairs(windows[index].isOpen and windows[index].buttons or {}) do
          if slots[button].bag == bag then bagSlots[slots[button].slot] = letters[button] or "_" end
        end
        if #bagSlots > 0 then table.insert(texts, bag .. ":" .. table.concat(bagSlots)) end
      end
    end
    return table.concat(texts, " ")
  end

  -- What lies over the slots while the player points at a row: "*" for the glow, "." for the dark layer. Both have to
  -- lie above the sign.
  function game.readHighlight()
    local looks = {}
    for _, object in ipairs(created) do
      local slot = object.glow and slots[object.covers]
      if slot and object:IsVisible() then
        expectEqual("parent of the overlay", object.parent, slot.owner.window)
        expectEqual("level of the overlay", object.level, object.covers:GetFrameLevel() + OVERLAY_RAISE)
        looks[slot.slot] = object.dark.shown and "." or "*"
      end
    end
    return table.concat(looks)
  end
  -- quality: of the row, nil for away from it
  function game.pointAt(quality)
    if game.focus then game.focus.scripts.OnLeave(game.focus) end
    game.focus = nil
    if not quality then return end
    for _, object in ipairs(created) do
      if object.text == "Quality " .. quality and object.parent.scripts.OnEnter then game.focus = object.parent end
    end
    game.focus.scripts.OnEnter(game.focus)
  end
  function game.typeCommand() slashCommands.BAGGREGATE("") end

  -- The events of the bags that the addon listens to at this moment
  function game.heard()
    local events = {}
    for _, frame in ipairs(created) do
      for event in EVENTS:gmatch("%S+") do
        if frame.events[event] then table.insert(events, event) end
      end
    end
    table.sort(events)
    return table.concat(events, " ")
  end

  game.windows = windows
  return game
end

-- One sign

for kind in pairs(PICTURES) do
  local game = newGame({})
  for quality in pairs(RINGS) do
    for _, isShaded in ipairs({ false, true }) do
      local sign = game.ns.createSign(game.uiParent)
      game.ns.drawSign(sign, kind, quality, isShaded)
      expectEqual(("%s in quality %d"):format(kind, quality), describe(sign), expectedLook(kind, quality, isShaded))
      expectEqual("size of a sign", join(sign.width, sign.height), "16 16")
    end
  end
end

do
  local game = newGame({})
  local sign = game.ns.createSign(game.uiParent)
  game.colors[0], game.colors[1] = nil, nil
  for quality = 0, 1 do
    game.ns.drawSign(sign, "junk", quality, false)
    expectEqual("the narrow ring without a color", describe(sign), expectedLook("junk", quality, false, "0.7 0.7 0.7"))
  end
end

-- The vial is mirrored, if the game has the data for it.
for name, case in pairs({
  ["with the number of the file"] = { { file = 1450460 }, PICTURES.usable },
  ["with its name"] = { { filename = "mobileappicons" }, "mobileappicons " .. MIRRORED },
  ["without the file"] = { {}, NOT_MIRRORED },
  ["without any data"] = { nil, NOT_MIRRORED },
}) do
  local game = newGame({})
  local info = case[1]
  if info then
    info.leftTexCoord, info.rightTexCoord = 0.0009765625, 0.1259765625
    info.topTexCoord, info.bottomTexCoord = 0.0009765625, 0.1259765625
  end
  game.atlasInfo = info
  local sign = game.ns.createSign(game.uiParent)
  for _, before in ipairs({ "weapon", "key", "leftover", "usable" }) do
    game.ns.drawSign(sign, before, 1, false)
    game.ns.drawSign(sign, "usable", 1, false)
    expectEqual(("the vial %s, after %s"):format(name, before), describe(sign),
      expectedLook("usable", 1, false, nil, case[2]))
  end
end

-- A sign that is used again has nothing left of the look before.
do
  local game = newGame({})
  local sign = game.ns.createSign(game.uiParent)
  for before in pairs(PICTURES) do
    for kind in pairs(PICTURES) do
      for _, qualities in ipairs({ { 3, 1 }, { 1, 3 } }) do
        for _, isShaded in ipairs({ false, true }) do
          sign:Hide()
          game.ns.drawSign(sign, before, qualities[1], not isShaded)
          game.ns.drawSign(sign, kind, qualities[2], isShaded)
          expectEqual(("%s after %s"):format(kind, before), describe(sign), expectedLook(kind, qualities[2], isShaded))
          assert(sign.shown, "a sign that was hidden stays hidden")
        end
      end
    end
  end
end

-- What is on which item

do
  local game = newGame({ [0] = "pcgbh-dklqamrn" })
  game.open(BACKPACK)
  expectEqual("a mixed bag", game.look(), "0:UMWJO_WKQQAURB")
end

-- Signs follow the bags

do
  local game = newGame({ [0] = "s-p", [1] = "--c" })
  game.open(BACKPACK, BAG_1)
  expectEqual("two bags", game.look(), "0:W_U 1:__M")
  game.change({ [0] = "--p", [1] = "s-c" })
  expectEqual("moved into another bag", game.look(), "0:__U 1:W_M")
  game.change({ [0] = "--s", [1] = "p-c" })
  expectEqual("two change places", game.look(), "0:__W 1:U_M")
  game.change({ [1] = "--c" })
  expectEqual("a slot gets empty", game.look(), "0:__W 1:__M")
  game.change({ [0] = "---", [1] = "---" })
  expectEqual("all slots are empty", game.look(), "0:___ 1:___")
  game.change({ [0] = "g--" })
  expectEqual("a sign comes back", game.look(), "0:W__ 1:___")
  expectEqual("signs are used again", game.countSigns(), "3 1")
end

do
  local game = newGame({ [0] = "s--" })
  game.open(BACKPACK)
  game.change({ [0] = "s--" }) -- the slot of the loot still reads as empty
  expectEqual("loot that the game does not know yet", game.look(), "0:W__")
  game.change({ [0] = "s-q" })
  expectEqual("loot", game.look(), "0:W_Q")
end

do
  local game = newGame({ [0] = "ss", [1] = "p", [2] = "bc", [4] = "h", [5] = "c-" })
  game.open(BAG_2)
  expectEqual("one bag opened alone", game.look(), "2:JM")
  game.open(BACKPACK)
  expectEqual("a second one", game.look(), "0:WW 2:JM")
  game.open(BAG_4, REAGENT_BAG)
  expectEqual("two more at once", game.look(), "0:WW 2:JM 4:O 5:M_")
  game.close(BAG_2)
  expectEqual("the first one closed", game.look(), "0:WW 4:O 5:M_")
  game.open(BAG_2)
  expectEqual("and opened again", game.look(), "0:WW 2:JM 4:O 5:M_")
end

do
  local game = newGame({ [-1] = "k-k", [0] = "s", [1] = "p-" })
  game.open(KEYRING)
  expectEqual("the keyring alone", game.look(), "-1:K_K")
  expectEqual("events with the keyring alone", game.heard(), EVENTS)
  game.open(COMBINED)
  expectEqual("the keyring beside the combined bags", game.look(), "0:W 1:U_ -1:K_K")
  game.change({ [-1] = "-kk" })
  expectEqual("a key moved", game.look(), "0:W 1:U_ -1:_KK")
end

do
  local game = newGame({ [0] = "s", [1] = "p-", [2] = "c" })
  game.open(COMBINED)
  expectEqual("combined bags", game.look(), "0:W 1:U_ 2:M")
  game.takeQuestions()
  local ONE_REDRAW = "GetContainerItemInfo 4, GetContainerItemQuestInfo 3, GetItemInfoInstant 3"
  game.reopen({ COMBINED }, { BACKPACK, BAG_1, BAG_2 })
  expectEqual("no sign before the next frame", game.countSigns(), "3 0")
  game.nextFrame()
  expectEqual("combined to separate", game.look(), "0:W 1:U_ 2:M")
  expectEqual("combined to separate is one redraw", game.takeQuestions(), ONE_REDRAW)
  game.reopen({ BACKPACK, BAG_1, BAG_2 }, { COMBINED })
  expectEqual("no sign before the next frame either", game.countSigns(), "3 0")
  game.nextFrame()
  expectEqual("separate to combined", game.look(), "0:W 1:U_ 2:M")
  expectEqual("separate to combined is one redraw", game.takeQuestions(), ONE_REDRAW)

  game.bags[3] = "gq"
  game.reopen({ COMBINED }, { COMBINED })
  game.nextFrame()
  expectEqual("a bag put on, combined", game.look(), "0:W 1:U_ 2:M 3:WQ")
  game.bags[1] = "-ppb"
  game.reopen({ COMBINED }, { COMBINED }, true)
  game.nextFrame()
  expectEqual("a bag replaced, combined", game.look(), "0:W 1:_UUJ 2:M 3:WQ")
  game.close(COMBINED)
  game.open(BACKPACK, BAG_1)
  game.bags[1] = "h"
  game.reopen({ BAG_1 }, { BAG_1 }, true)
  game.nextFrame()
  expectEqual("a bag replaced, separate", game.look(), "0:W 1:O")
  game.bags[1] = nil
  game.reopen({ BAG_1 }, {}, true)
  game.nextFrame()
  expectEqual("a bag taken off", game.look(), "0:W")
end

-- What the game does not know yet. The last slot is read first, so after a call that ends with the answer it already
-- knows the item in the slot before.
for name, case in pairs({
  ["quality, told inside the call"] = { "quality", "inside", "0:WW_" },
  ["quality, told later"] = { "quality", "later", "0:W__" }, ["type"] = { "type", nil, "0:W__" },
}) do
  local game = newGame({ [0] = "sgg" }, { answers = case[2] })
  game.unknown.g = case[1]
  game.reopen({}, { BACKPACK })
  game.nextFrame()
  expectEqual("not known yet: " .. name, game.look(), case[3])
  if not case[2] then game.answer("g", true) end
  for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  expectEqual("known by now: " .. name, game.look(), "0:WWW")
  game.takeQuestions()
  game.nextFrame()
  expectEqual("no redraw without end: " .. name, game.takeQuestions(), "")
end

do
  local game = newGame({ [0] = "sg" })
  game.unknown.g = "quality"
  game.open(BACKPACK)
  game.takeQuestions()
  game.answer("s", true)
  game.nextFrame()
  expectEqual("news of an item that has its sign", game.takeQuestions(), "")
  game.answer("g", false)
  for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  expectEqual("the game cannot load an item", game.takeQuestions(), "")
  expectEqual("such an item has no sign", game.look(), "0:W_")
  game.answer("g", true)
  game.answer("g", true)
  game.nextFrame()
  expectEqual("two answers are one redraw", game.takeQuestions(),
    "GetContainerItemInfo 2, GetContainerItemQuestInfo 2, GetItemInfoInstant 2")
  expectEqual("the item is there after all", game.look(), "0:WW")
  game.answer("g", true)
  game.nextFrame()
  expectEqual("news of an item that got its sign", game.takeQuestions(), "")
  game.unknown.g = "quality" -- the game has forgotten it again
  game.change({ [0] = "sg" })
  expectEqual("a forgotten item has no sign", game.look(), "0:W_")
  game.takeQuestions()
  game.nextFrame()
  expectEqual("an old answer asks for no redraw", game.takeQuestions(), "")
end

for _, isLate in ipairs({ false, true }) do
  for name, windows in pairs({ separate = { BACKPACK, BAG_1 }, combined = { COMBINED } }) do
    local game = newGame({ [0] = "s-", [1] = "pc" }, { isLate = isLate })
    game.open(unpack(windows))
    game.showInterface(false)
    expectEqual("events while a movie runs, " .. name, game.heard(), "")
    game.bags[0] = "-q"
    game.showInterface(true)
    expectEqual("after a movie, " .. name, game.look(), "0:_Q 1:UM")
    expectEqual("events after a movie, " .. name, game.heard(), EVENTS)
    game.change({ [1] = "-c" })
    expectEqual("a change after a movie, " .. name, game.look(), "0:_Q 1:_M")
  end
end

do
  local game = newGame({ [0] = "sgdb" })
  game.open(BACKPACK)
  game.changeColor(0, 0.2, 0.3, 0.4)
  game.changeColor(2, 0.9, 0.1, 0.5)
  expectEqual("other colors", game.look(), "0:WWWJ") -- the look compares the rings with the colors of now
end

do
  local game = newGame({ [0] = "sp", [1] = "cc", [2] = "b" })
  game.collapsed = 1
  game.open(COMBINED)
  expectEqual("the slots of a collapsed bag have no place", game.look(), "0:WU 1:__ 2:J")
end

do
  local game = newGame({ [0] = "sp" }, { hasBagAddon = true })
  game.open(BACKPACK)
  expectEqual("the bags of another addon", game.countSigns() .. game.heard() .. game.takeQuestions(), "0 0")
end

-- What happens before the next frame

do
  local game = newGame({ [0] = "ss", [1] = "p" })
  game.open(BACKPACK, BAG_1)
  game.reopen({ BAG_1 }, {})
  expectEqual("the signs of a closed window are gone at once, the others stay", game.countSigns(), "3 2")
  expectEqual("the open window meanwhile", game.look(), "0:WW")
  game.nextFrame()
  expectEqual("the open window afterwards", game.look(), "0:WW")
  game.beginChange({ [0] = "s-" })
  expectEqual("no sign blinks before a redraw", game.countSigns(), "3 2")
  game.nextFrame()
  expectEqual("after the redraw", game.look(), "0:W_")
end

do
  local game = newGame({ [0] = "ss" })
  expectEqual("events before the first bag", game.heard(), "")
  game.reopen({}, { BACKPACK })
  expectEqual("events with an open bag", game.heard(), EVENTS)
  game.reopen({ BACKPACK }, {})
  expectEqual("events with all bags closed", game.heard(), "")
  game.nextFrame()
  expectEqual("the bags close before the next frame", game.countSigns() .. game.takeQuestions(), "0 0")

  game.open(BACKPACK, BAG_1)
  game.close(BAG_1)
  expectEqual("events while one bag is still open", game.heard(), EVENTS)
  game.beginChange({ [0] = "s-" })
  game.reopen({ BACKPACK }, {})
  game.takeQuestions()
  game.nextFrame()
  expectEqual("the bags close after a change", game.countSigns() .. game.takeQuestions(), "2 0")
  expectEqual("events afterwards", game.heard(), "")
  game.tellContext()
  game.nextFrame()
  expectEqual("nothing is read with the bags closed", game.takeQuestions(), "")
end

-- A sign gets dark with its slot

do
  local game = newGame({ [0] = "psqp-", [-1] = "k" })
  game.open(BACKPACK, KEYRING)
  game.search("potion")
  expectEqual("search", game.look(), "0:UwqU_ -1:k")
  game.change({ [0] = "-sqpp" })
  expectEqual("an item moved during a search", game.look(), "0:_wqUU -1:k")
  game.search(nil)
  expectEqual("the field is empty again", game.look(), "0:_WQUU -1:K")
  game.openBank(true)
  expectEqual("the bank is open", game.look(), "0:_WqUU -1:k")
  expectEqual("the bank has no signs", game.countSigns(), "5 5")
  game.search("sword")
  expectEqual("search with the bank open", game.look(), "0:_Wquu -1:k")
  game.search(nil)
  game.openBank(false)
  expectEqual("the bank is closed", game.look(), "0:_WQUU -1:K")
end

do
  local game = newGame({ [0] = "sgp-g" })
  game.open(BACKPACK)
  game.typeCommand()
  game.pointAt(2)
  expectEqual("the highlight of a row", game.readHighlight(), ".*..*")
  expectEqual("the signs below it", game.look(), "0:WWU_W")
  game.search("potion")
  expectEqual("the highlight during a search", game.readHighlight(), ".*..*")
  expectEqual("the signs during a search", game.look(), "0:wwU_w")
  game.pointAt(nil)
  expectEqual("the highlight is gone", game.readHighlight(), "")
  expectEqual("the signs are still there", game.look(), "0:wwU_w")
  assert(SIGN_RAISE > 1 and SIGN_RAISE < OVERLAY_RAISE, "the sign lies above the cooldown and below the highlight")
end

-- The switch. It counts at once, so nothing waits for the next frame.

do
  local game = newGame({ [0] = "sgp-g" })
  game.open(BACKPACK)
  game.typeCommand()
  game.pointAt(2)
  game.ns.switchSigns(false)
  expectEqual("switched off with open bags", game.countSigns(), "4 0")
  expectEqual("the highlight stays", game.readHighlight(), ".*..*")
  game.pointAt(nil)
  game.pointAt(1)
  expectEqual("the highlight without signs", game.readHighlight(), "*.*..")
  game.nextFrame()
  expectEqual("the frame after it was switched off", game.countSigns(), "4 0")
  game.ns.switchSigns(true)
  expectEqual("switched on again", game.look(), "0:WWU_W")
  expectEqual("the highlight with signs again", game.readHighlight(), "*.*..")
end

for _, isOff in ipairs({ true, false }) do
  local at = isOff and ", off since the login" or ", switched off"
  local game = newGame({ [0] = "sgp-", [1] = "k" }, { isOff = isOff })
  if not isOff then
    game.open(BACKPACK)
    game.beginChange({ [0] = "sgpq" }) -- asks for a redraw that comes too late
    game.ns.switchSigns(false)
    game.takeQuestions()
    expectEqual("events" .. at, game.heard(), "")
    game.nextFrame()
    game.close(BACKPACK)
  end
  local created = #game.created
  for index, act in ipairs({
    function() game.open(BACKPACK) end,
    function() game.open(BAG_1) end,
    function() game.change({ [0] = "-gsp" }) end,
    function() game.search("potion") end,
    function() game.openBank(true) end,
    function() game.changeColor(1, 0.2, 0.3, 0.4) end,
    function() game.answer("g", true) end,
    function() game.showInterface(false) end,
    function() game.showInterface(true) end,
    function() game.reopen({ BACKPACK, BAG_1 }, { COMBINED }) end,
  }) do
    act()
    game.nextFrame()
    expectEqual(("signs, events and questions, step %d%s"):format(index, at),
      game.countSigns():match("%d+$") .. game.heard() .. game.takeQuestions(), "0")
  end
  expectEqual("new frames" .. at, #game.created, created)
end

do
  local game = newGame({ [0] = "sg", [1] = "p" }, { isOff = true })
  game.unknown.g = "quality"
  game.options.isInFight = true
  game.open(BACKPACK)
  game.ns.switchSigns(true)
  expectEqual("switched on for the first time", game.look(), "0:W_")
  expectEqual("events, switched on", game.heard(), EVENTS)
  game.ns.switchSigns(false)
  game.answer("g", true)
  game.ns.switchSigns(true)
  expectEqual("an item that got known meanwhile", game.look(), "0:WW")
  game.change({ [0] = "pg" })
  expectEqual("a change after it was switched on", game.look(), "0:UW")

  game.close(BACKPACK)
  game.ns.switchSigns(false)
  game.takeQuestions()
  game.ns.switchSigns(true)
  game.nextFrame()
  expectEqual("switched on with the bags closed", game.heard() .. game.takeQuestions(), "")
  game.open(BAG_1)
  expectEqual("bags opened afterwards", game.look(), "1:U")
end

-- The bags work as without signs

do
  local game = newGame({ [0] = "pq", [1] = "s" })
  game.options.isInFight = true
  game.open(COMBINED)
  expectEqual("bags opened in a fight", game.look(), "0:UQ 1:W")
  game.reopen({ COMBINED }, { BACKPACK, BAG_1 })
  game.nextFrame()
  game.change({ [0] = "qp" })
  expectEqual("a change in a fight", game.look(), "0:QU 1:W")

  -- What the addon may never do to a window or to a slot of the game stops the test.
  local slot = game.windows[BACKPACK].buttons[1]
  for name, frame in pairs({ ["bag window"] = game.windows[BACKPACK].window, ["item button"] = slot }) do
    for what, act in pairs({
      ["a written field"] = function() frame.sign = true end,
      ["a hooked script"] = function() frame:HookScript("OnShow", print) end,
      ["a script"] = function() frame:SetScript("OnClick", print) end,
      ["a hooked method"] = function() standIns.newHooks()(frame, "Show", print) end,
      ["a new frame"] = function() game.ns.createSign(frame) end,
    }) do
      assert(not pcall(act), ("%s does not stop the test: %s"):format(name, what))
    end
  end
end

-- The work of a redraw

do
  local function fillBag(size, letters) return letters:rep(size):sub(1, size) end
  local SIZES = { [-1] = 16, [0] = 16, 24, 24, 24, 24 }
  local game = newGame({})
  for bag, size in pairs(SIZES) do game.bags[bag] = fillBag(size, "psqacgbhr") end
  local ONE_REDRAW = "GetContainerItemInfo 128, GetContainerItemQuestInfo 128, GetItemInfoInstant 128"
  local ALL = { BACKPACK, BAG_1, BAG_2, BAG_3, BAG_4, KEYRING }
  local before = #game.created
  game.open(unpack(ALL))
  expectEqual("six bags opened in one frame", game.takeQuestions(), ONE_REDRAW)
  expectEqual("signs of 128 slots", game.countSigns(), "128 128")
  expectEqual("a sign is a frame with four pictures", #game.created - before, 128 * 5)

  before = #game.created
  for _ = 1, 20 do game.fire("BAG_UPDATE", 0) end
  game.fire("INVENTORY_SEARCH_UPDATE")
  game.tellContext()
  game.nextFrame()
  expectEqual("twenty events in one frame", game.takeQuestions(), ONE_REDRAW)
  game.nextFrame()
  expectEqual("the frame after it", game.takeQuestions(), "")
  game.reopen(ALL, ALL)
  game.nextFrame()
  expectEqual("all bags closed and opened again", game.takeQuestions(), ONE_REDRAW)
  expectEqual("nothing new after the first redraw", #game.created - before, 0)

  game.change({ [1] = fillBag(24, "-") })
  expectEqual("an empty slot is one question", game.takeQuestions(),
    "GetContainerItemInfo 128, GetContainerItemQuestInfo 104, GetItemInfoInstant 104")
  game.unknown.p = "quality"
  game.change({ [1] = "p" .. fillBag(23, "-"), [2] = fillBag(24, "s"), [3] = fillBag(24, "s"), [4] = fillBag(24, "s"),
    [0] = fillBag(16, "s"), [-1] = fillBag(16, "s") })
  expectEqual("a missing quality is a fourth question", game.takeQuestions(),
    "GetContainerItemInfo 128, GetContainerItemQuestInfo 105, GetItemInfo 1, GetItemInfoInstant 105")
end

print("signs_test: ok")

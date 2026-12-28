-- Run from the repo root: luajit tests/signs_test.lua
-- Loads every file of Baggregate.toc with stand-ins for the game's functions, opens the game's bags, moves, loots and
-- searches items in them, and looks at the signs over the slots: which item has which, whether it is marked as "BoE" or
-- as bound, how every part of it looks, and how often the game was asked. Also at the line in the tooltip of what is
-- left over from a quest. When something is left over is in tests/leftovers_test.lua. The bag windows and item buttons
-- stop the test at a written field and at any call they do not have, such as one that hooks them or gives them a
-- script.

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

local WOLVES, CARAVAN, TROLLS, DELIVERY, CELLAR, CLOTHES = 33, 1423, 1424, 1425, 1426, 1427
local QUESTS = {
  [WOLVES] = { title = "Wolves Across the Border", goals = { { "0/2 Gray Wolf Fang", "item" } } },
  [CARAVAN] = { title = "The Lost Caravan" },
  [TROLLS] = { title = "Trolls", goals = { { "0/2 Gray Wolf Fang", "item" }, { "0/1 Old Letter", "item" } } },
  [DELIVERY] = { title = "A Letter to Stormwind" },
  [CELLAR] = { title = "The Burning Cellar" },
  [CLOTHES] = { title = "New Clothes", goals = { { "2/2 Wool Cloth", "item" } } },
}

-- A bag is written as one letter per slot, "-" for an empty one. A large letter is a piece of the same item that is
-- bound to the character. bind: how the item binds, 0 if left out. count: how many lie in a slot, 1 if left out.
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
  n = { name = "Small Bag", quality = 1, class = 1, subclass = 0, equipLoc = "INVTYPE_BAG", bind = 2 },
  f = { name = "Gray Wolf Fang", quality = 1, class = 12, subclass = 0, isQuestItem = true, bind = 4 },
  o = { name = "Old Torch", quality = 1, class = 12, subclass = 0, isQuestItem = true, bind = 4 },
  e = { name = "Quest Letter", quality = 1, class = 12, subclass = 0, isQuestItem = true, startsQuest = CARAVAN,
    isBound = true },
  t = { name = "Bound Letter", quality = 1, class = 15, subclass = 0, startsQuest = CARAVAN, isBound = true },
  y = { name = "Bound Key", quality = 2, class = 13, subclass = 0, startsQuest = CARAVAN, isBound = true },
  w = { name = "Bound Sword", quality = 3, class = 2, subclass = 7, equipLoc = "INVTYPE_WEAPON",
    startsQuest = CARAVAN, isBound = true },
  u = { name = "Fine Sword", quality = 2, class = 2, subclass = 7, equipLoc = "INVTYPE_WEAPON", bind = 2 },
  v = { name = "Fine Plate", quality = 4, class = 4, subclass = 4, equipLoc = "INVTYPE_CHEST", bind = 2 },
  j = { name = "Gray Vest", quality = 0, class = 4, subclass = 1, equipLoc = "INVTYPE_CHEST" },
  z = { name = "Blue Sword", quality = 3, class = 2, subclass = 7, equipLoc = "INVTYPE_WEAPON", bind = 1,
    isBound = true },
  i = { name = "Ice Threaded Arrow", quality = 2, class = 6, subclass = 2, equipLoc = "INVTYPE_AMMO", bind = 1,
    count = 200 },
  x = { name = "Throwing Knife", quality = 1, class = 2, subclass = 16, equipLoc = "INVTYPE_THROWN", bind = 2,
    count = 2 },
}
QUESTS[WOLVES].takes, QUESTS[CLOTHES].takes = {}, {} -- filled below: the numbers of the items are only known there
local itemByLink = {} -- also by their number
do
  local nextID = 100
  for letter, item in pairs(ITEMS) do
    item.id, item.link, item.price, item.letter = nextID, "link of " .. item.name, 10, letter
    itemByLink[item.link], itemByLink[item.id] = item, item
    nextID = nextID + 1
  end
  QUESTS[WOLVES].takes[ITEMS.f.id], QUESTS[CLOTHES].takes[ITEMS.c.id] = 2, 2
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
local MARKS = { none = "", boe = "+", bound = "#" } -- behind the letter of its sign, and dark if that is a small one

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

-- mark: "none", "boe" or "bound". Only the parts in sight.
local function expectedMark(mark, isShaded)
  if mark == "boe" then
    return "ARTWORK BoE in NumberFontNormal at -5 2, " .. (isShaded and "0.2 0.2 0.2" or "1 1 1")
  elseif mark == "bound" then
    return table.concat({
      "BORDER " .. CIRCLE .. " 14 x 14 at -8 8, 0 0 0, whole",
      "ARTWORK communities-icon-lock 9 x 11.25 at 0 0, 1 1 1, whole",
      isShaded and "OVERLAY " .. CIRCLE .. " 14 x 14 at 0 0, 0 0 0 0.8, whole" or nil,
    }, "\n")
  end
  return "none"
end

-- Every part of a sign, from the lowest layer up. Also returns what it says of the picture alone, and of the parts of
-- the mark that are in sight.
local function describe(sign)
  local slot, disc = sign.points.TOPRIGHT.relativeTo, nil
  for _, texture in ipairs(sign.textures) do
    if texture.points.CENTER.relativeTo == slot then disc = texture end
  end
  assert(not (sign.alpha or sign.ownLook), "a sign with a look of its own")

  local lines, picture, markLines = {}, nil, {}
  for index, layer in ipairs({ "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }) do
    local isTaken = {} -- by the sign and by the mark
    for _, texture in ipairs(sign.textures) do
      if texture.layer == layer then
        local place = texture.points.CENTER
        local isOfSign = place.relativeTo == sign
        assert(isOfSign or texture == disc or place.relativeTo == disc, "a picture hangs on something else")
        assert(place.relativePoint == (texture == disc and "BOTTOMRIGHT" or "CENTER")
          and next(texture.points) == "CENTER" and not next(texture.points, "CENTER"), "another point of a picture")
        assert(not (texture.covers or texture.blendMode or texture.alpha or texture.usesArtSize or texture.ownLook
          or texture.subLevel), "a picture with a size or a look of its own")
        assert(not isTaken[isOfSign], "two pictures in the layer " .. layer)
        isTaken[isOfSign] = true
        local look = ("%s %s x %s at %s, %s, %s"):format(texture.atlas or texture.file, join(texture.width),
          join(texture.height), join(place.x, place.y), texture.tint or "1 1 1", texture.coordinates or "whole")
        if isOfSign then
          if layer == "ARTWORK" then picture = look end
          lines[index] = layer .. " " .. look .. (texture.shown and "" or ", hidden")
        elseif texture.shown then
          table.insert(markLines, layer .. " " .. look)
        end
      end
    end
  end
  expectEqual("pictures of a sign and of its lock", #sign.textures, #lines + 3)

  local word, place = sign.texts[1], sign.texts[1].points.BOTTOMRIGHT
  expectEqual("texts of a sign", #sign.texts, 1)
  assert(place.relativeTo == slot and place.relativePoint == "BOTTOMRIGHT" and not next(word.points, "BOTTOMRIGHT")
    and next(word.points) == "BOTTOMRIGHT", "the word hangs on something else")
  assert(not (word.width or word.height or word.fontHeight or word.alpha or word.ownLook),
    "the word has a size or a look of its own")
  if word.shown then
    table.insert(markLines, ("%s %s in %s at %s, %s"):format(word.layer, word.text, word.font, join(place.x, place.y),
      word.textColor or "the color of its font"))
  end
  for _, part in ipairs({ word, unpack(sign.textures) }) do
    assert(not (part.takesMouse or next(part.scripts)), "a part of a sign takes the mouse or has a script")
  end
  return table.concat(lines, "\n"), picture, #markLines > 0 and table.concat(markLines, "\n") or "none"
end

-- Logs in with every bag closed, and with "Open with the bags" switched off, so that only the signs ask about the bags.
-- bags: [bag] = its letters. case, each left out for the usual:
-- answers: when the game tells of an item that it did not know: "inside" the call that asks for it, or "later". If left
-- out, never. hasBagAddon: whether another addon keeps the game's bag windows below a hidden frame.
-- isOff: whether the player has switched the signs off before.
-- isLate: whether the bag windows still count as out of sight when the game says that the interface is back. That is
-- not known, so both have to be right.
-- log, done: lists of quests. With one of them the character enters the world, and five seconds have passed since then.
-- leftovers: [letter] = { quest, how many are left }, what the game has saved
local function newGame(bags, case)
  case = case or {}
  local game = { bags = bags, unknown = {}, colors = {}, sounds = {}, atlasInfo = nil }
  local now = 1000
  for quality, color in pairs(COLORS) do
    game.colors[quality] = { r = color[1], g = color[2], b = color[3] }
  end
  local after, callBack = standIns.newAfter(function() return now end)
  local function nextFrame()
    now = now + 0.001 -- the clock of the client stands still only during a frame, as far as we know
    return callBack()
  end
  local hook, runHooks = standIns.newHooks()
  local signGlobals, tellContext, quests = standIns.newSignGlobals()
  local callbacks = {}
  game.nextFrame, game.tellContext, game.quests = nextFrame, tellContext, quests
  function game.pass(seconds)
    now = now + seconds
    for _ = 1, 2 do nextFrame() end -- what happens in the first frame can ask for a redraw
  end

  -- Our own frames

  local created, Own, createFrame = standIns.newFrames(game)
  game.created = created
  local uiParent = createFrame()
  game.uiParent = uiParent
  uiParent:SetSize(1365, 768)
  standIns.addPlaces(game, Own, uiParent)
  local getFontInfo = standIns.addFonts(Own, FONT_HEIGHTS)
  local createTexture = Own.CreateTexture
  function Own:CreateTexture(_, layer, _, subLevel)
    local texture = createTexture(self)
    texture.layer, texture.subLevel = layer, subLevel
    self.textures = self.textures or {}
    table.insert(self.textures, texture)
    return texture
  end
  local createText = Own.CreateFontString
  function Own:CreateFontString(name, layer, font)
    local text = createText(self, name, layer, font)
    text.layer = layer
    self.texts = self.texts or {}
    table.insert(self.texts, text)
    return text
  end
  function Own:SetTextColor(...) self.textColor = join(...) end
  -- What else could change the look of a part of a sign. describe allows none of it.
  for _, name in ipairs({ "SetFont", "SetTextHeight", "SetTextScale", "SetScale", "SetShadowColor", "SetShadowOffset",
    "SetAlphaGradient", "SetGradient", "SetDesaturated", "SetDesaturation", "SetRotation", "SetDrawLayer" }) do
    Own[name] = function(self) self.ownLook = name end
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

  -- Also returns whether this piece is bound.
  local function getItem(bag, slot)
    assert(game.bags[bag] and slot >= 1 and slot <= #game.bags[bag], "there is no such slot")
    local letter = game.bags[bag]:sub(slot, slot)
    local item = ITEMS[letter:lower()]
    return item, item ~= nil and (item.isBound or letter ~= letter:lower())
  end
  local function fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end
  game.fire = fire
  -- The game has tried to load an item. In game.unknown, by letter, is what it does not know yet: "quality", "type", or
  -- "bind" if it knows both and only GetItemInfo still returns nothing.
  function game.answer(letter, success)
    if success then game.unknown[letter] = nil end
    fire("GET_ITEM_INFO_RECEIVED", ITEMS[letter].id, success)
  end

  local function getContainerItemInfo(bag, slot)
    count("GetContainerItemInfo")
    local item, isBound = getItem(bag, slot)
    if not item then return end
    return strict("slotInfo", {
      itemID = item.id, hyperlink = item.link, itemName = item.name, isBound = isBound, stackCount = item.count or 1,
      iconFileID = 1,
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
    return item.name, link, item.quality, 1, 1, "type", "subtype", 1000, "", 1, item.price, item.class, item.subclass,
      item.bind or 0
  end
  local function getItemCount(itemID) -- the bank is empty here
    count("GetItemCount")
    local number = 0
    for _, letters in pairs(game.bags) do
      number = number + select(2, letters:lower():gsub(itemByLink[itemID].letter, ""))
    end
    return number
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

  -- The quests, and the tooltip of an item

  quests.all, quests.fire, quests.pass, quests.runHooks = QUESTS, fire, game.pass, runHooks
  function quests.getLink(itemID) return itemByLink[itemID].link end
  function quests.take(quest) -- from the backpack
    for itemID, number in pairs(quest.takes or {}) do
      game.bags[0] = game.bags[0]:gsub(itemByLink[itemID].letter, "-", number)
    end
    fire("BAG_UPDATE", 0)
    paintAll()
  end
  local function writeGold(_, text) return "|cffffcc00" .. text .. "|r" end
  local gold = { r = 1, g = 0.8, b = 0, WrapTextInColorCode = writeGold }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  game.tooltip = tooltip
  -- What the addon writes into the tooltip while the player points at a slot
  function game.explain(bag, slot) return tooltip.showItem("GetBagItem", bag, slot) end

  -- Loading

  local function doNothing() end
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
    C_Item = strict("C_Item", {
      GetItemInfo = getItemInfo, GetItemInfoInstant = getItemInfoInstant, GetItemCount = getItemCount,
      GetItemSpell = function() end, GetItemClassInfo = standIns.getItemClassInfo,
    }),
    hooksecurefunc = hook, C_Timer = { After = after }, GetTime = function() return now end,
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
      ItemClass = { Armor = 4, Questitem = 12, Key = 13 },
      ItemBind = strict("Enum.ItemBind", { OnEquip = 2, Quest = 4 }),
      QuestFrequency = { Default = 0 },
      BagIndex = { Backpack = 0, Keyring = -1 },
      AddOnRestrictionType = { Combat = 0 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),

    -- Only for our windows
    PlaySound = doNothing, SOUNDKIT = {}, SetCursor = doNothing,
    CVarCallbackRegistry = { RegisterCallback = doNothing },
    EditModeUtil = strict("EditModeUtil", { GetRightActionBarWidth = function() return 0 end }),
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return 1 end }), GetFontInfo = getFontInfo,
    NORMAL_FONT_COLOR = gold,
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    GetMoneyString = function(copper) return copper .. "c" end, COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total",
    SELL_PRICE = "Sell Price",
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  for index = BACKPACK, KEYRING do globals["ContainerFrame" .. index] = windows[index].window end
  for _, values in ipairs({
    standIns.newHistoryGlobals(createFrame, game), standIns.newOptionsGlobals(game, createFrame, uiParent),
    standIns.newButtonGlobals(game), standIns.newXPGlobals(), tooltipGlobals, signGlobals,
    (standIns.newRowGlobals(game, createFrame, uiParent)),
    (standIns.newTSMGlobals()), standIns.texts.English,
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
  if case.leftovers then
    globals.BaggregateCharacterDB = { leftovers = {} }
    for letter, entry in pairs(case.leftovers) do
      globals.BaggregateCharacterDB.leftovers[ITEMS[letter].id] = {
        quest = entry[1], title = QUESTS[entry[1]].title, left = entry[2],
      }
    end
  end
  fire("ADDON_LOADED", "Baggregate")
  if case.log or case.done then
    for index, id in ipairs(case.log or {}) do quests.log[index] = id end
    for _, id in ipairs(case.done or {}) do quests.done[id] = true end
    fire("PLAYER_ENTERING_WORLD", true, false)
    game.pass(0) -- the bags are there at once
    game.pass(5)
    quests.takeCounts()
  end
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

  -- A sign over a slot of its own, for a test without bags
  function game.newSign()
    local sign = game.ns.createSign(uiParent)
    game.ns.placeSign(sign, createFrame("Frame", nil, uiParent))
    return sign
  end

  -- Returns the letter of a sign and that of its mark. Both have to have the look, the place and the level that the
  -- slot asks for.
  local function readSign(sign, button)
    local slot = slots[button]
    local item = getItem(slot.bag, slot.slot)
    assert(slot.isInUse and item, "a sign was left over a slot without an item")
    local look, picture, mark = describe(sign)
    local kind, markLetter
    for name, text in pairs(PICTURES) do
      if text == picture then kind = name end
    end
    assert(kind, "a sign has a picture that is not in the build sheet: " .. picture)
    for name, letter in pairs(MARKS) do
      if mark == expectedMark(name, slot.isDark) then markLetter = letter end
    end
    assert(markLetter, "a mark is not in the build sheet, or not as bright as its sign: " .. mark)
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
    return (slot.isDark and LETTERS[kind]:lower() or LETTERS[kind]) .. markLetter
  end

  -- The open bags as "bag:slots", with one letter per slot: that of its sign, or "_" for none. Behind it "+" for the
  -- word "BoE" or "#" for the lock.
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

  -- What lies over the slots while the player points at a sign of the price row: "*" for the glow, "." for the dark
  -- layer. Both have to lie above the sign of the item.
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
  -- quality: whose sign in the price row, nil for away from it
  function game.pointAt(quality)
    if game.focus then game.focus.scripts.OnLeave(game.focus) end
    game.focus = quality and game.ns.priceRow.signs[quality]
    if game.focus then game.focus.scripts.OnEnter(game.focus) end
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
      local sign = game.newSign()
      game.ns.drawSign(sign, kind, quality, isShaded)
      expectEqual(("%s in quality %d"):format(kind, quality), describe(sign), expectedLook(kind, quality, isShaded))
      expectEqual("a sign that was not given a mark", select(3, describe(sign)), "none")
      expectEqual("size of a sign", join(sign.width, sign.height), "16 16")
    end
  end
end

do
  local game = newGame({})
  local sign = game.newSign()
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
  local sign = game.newSign()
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
  local sign = game.newSign()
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

-- The same for its mark: each of the three after each other one, bright and dark.
do
  local game = newGame({})
  local sign = game.newSign()
  for before in pairs(MARKS) do
    for mark in pairs(MARKS) do
      for _, brightness in ipairs({ { false, false }, { false, true }, { true, false }, { true, true } }) do
        local wasShaded, isShaded = brightness[1], brightness[2]
        sign:Hide()
        game.ns.drawSign(sign, "leftover", 1, wasShaded, before ~= "none" and before or nil)
        game.ns.drawSign(sign, "weapon", 3, isShaded, mark ~= "none" and mark or nil)
        local name = ("mark %s after %s, dark: %s after %s"):format(mark, before, tostring(isShaded),
          tostring(wasShaded))
        expectEqual(name, select(3, describe(sign)), expectedMark(mark, isShaded))
        expectEqual("the sign with " .. name, describe(sign), expectedLook("weapon", 3, isShaded))
        expectEqual("size of the sign with " .. name, join(sign.width, sign.height), "16 16")
      end
    end
  end
end

-- Circles and pictures on their own, as the price row uses them: on another middle, and larger

do
  local game = newGame({})
  local sign = game.newSign()
  local circle = game.ns.createCircle(sign, "ARTWORK", 13.6, sign.lockDisc, 3)
  expectEqual("a circle", ("%s %s %s %s"):format(circle.file, circle.layer, circle.subLevel,
    join(circle.width, circle.height)), CIRCLE .. " ARTWORK 3 13.6 13.6")
  expectEqual("the middle of a circle", circle.points.CENTER.relativeTo, sign.lockDisc)
  expectEqual("a circle without a place", game.ns.createCircle(sign, "ARTWORK", 20).points, nil)

  -- The numbers of the build sheet of mark-item-types times 1.32
  local picture = sign:CreateTexture(nil, "ARTWORK")
  for _, case in ipairs({
    { "armor", "Warfronts-BaseMapIcons-Empty-Armory 28.38 27.06 at 0 0, 1 1 1, whole" },
    { "key", "Interface\\Icons\\INV_Misc_Key_14 11.88 11.88 at 0 0, 1 1 1, 0.06 0.94 0.06 0.94" },
    { "leftover", "checkmark-minimal 22.44 21.78 at -2.31 -3.96, 0 0 0, whole" },
    { "usable", "1450460 13.86 13.86 at 0 0, 1 1 1, 0.126 0.0009766 0.0009766 0.126" },
    { "recipe", "Crosshair_WorkOrders_32 15.84 15.84 at -1.98 0, 1 1 1, whole" },
  }) do
    game.ns.drawPicture(picture, case[1], circle, 1.32)
    local place = picture.points.CENTER
    expectEqual("a larger picture, " .. case[1], ("%s %s at %s, %s, %s"):format(picture.atlas or picture.file,
      join(picture.width, picture.height), join(place.x, place.y), picture.tint, picture.coordinates or "whole"),
      case[2])
    expectEqual("the middle of a larger picture, " .. case[1], place.relativeTo, circle)
  end
end

-- What is on which item

do
  local game = newGame({ [0] = "pcgbh-dklqamrn" })
  game.open(BACKPACK)
  expectEqual("a mixed bag", game.look(), "0:UMWJO_WKQQAURB")
end

-- Which mark is on which item: letter, look, whether the game is asked how it binds, and fields that differ from ITEMS

local ONE_SLOT = "GetContainerItemInfo 1, GetContainerItemQuestInfo 1, "
local NOT_ASKED, ASKED = ONE_SLOT .. "GetItemInfoInstant 1", ONE_SLOT .. "GetItemInfo 1, GetItemInfoInstant 1"

local function expectMark(name, letter, look, isAsked, fields)
  local item, before = ITEMS[letter:lower()], {}
  for field in pairs(fields or {}) do before[field] = item[field] end
  for field, value in pairs(fields or {}) do item[field] = value end
  local game = newGame({ [0] = letter })
  game.open(BACKPACK)
  expectEqual(name, game.look(), "0:" .. look)
  expectEqual(name .. ", questions", game.takeQuestions(), isAsked and ASKED or NOT_ASKED)
  for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  expectEqual(name .. ", no redraw without end", game.takeQuestions(), "")
  for field in pairs(fields or {}) do item[field] = before[field] end
end

do
  local game = newGame({ [0] = "uzs" })
  game.open(BACKPACK)
  expectEqual("three swords", game.look(), "0:W+W#W")
end
expectMark("armor that binds when equipped", "v", "A+", true)
expectMark("a knife, but only one", "x", "W+", true, { count = 1 })
for quality = 0, 5 do
  expectMark("not worn, quality " .. quality, "u", "W+", true, { quality = quality })
  expectMark("worn, quality " .. quality, "U", "W#", false, { quality = quality })
end
expectMark("gray and bound", "J", "A#", false)
expectMark("boss loot", "V", "A#", false, { bind = 1 })
for bindType = 0, 9 do
  expectMark("bound, bind type " .. bindType, "U", "W#", false, { bind = bindType })
  if bindType ~= 2 then
    expectMark("a sword that does not bind when equipped, " .. bindType, "u", "W", true, { bind = bindType })
    expectMark("armor that does not bind when equipped, " .. bindType, "v", "A", true, { bind = bindType })
  end
end

expectMark("200 arrows", "i", "W", false)
expectMark("200 bound arrows", "I", "W", false)
expectMark("two knives that bind when equipped", "x", "W", false)
expectMark("two bound knives", "X", "W", false)

-- Other things that bind, bound and not
for letter, look in pairs({
  p = "U", c = "M", b = "J", h = "O", k = "K", l = "Q", q = "Q", m = "U", r = "R", n = "B", f = "Q", o = "Q",
}) do
  for bindType = 0, 4 do
    local name = ("%s, bind type %d"):format(ITEMS[letter].name, bindType)
    expectMark(name, letter, look, false, { bind = bindType })
    expectMark(name .. ", bound", letter:upper(), look, false, { bind = bindType })
  end
end
expectMark("a sword that starts a quest", "u", "Q", false, { startsQuest = CARAVAN })
expectMark("a bound sword that starts a quest", "U", "Q", false, { startsQuest = CARAVAN })
expectMark("a sword that the game calls a quest item", "u", "Q", false, { isQuestItem = true })
expectMark("a bound one", "U", "Q", false, { isQuestItem = true })

do -- "Sword of a quest"
  local game = newGame({ [0] = "wU" }, { log = { CARAVAN } })
  game.open(BACKPACK)
  expectEqual("a sword whose quest is not done", game.look(), "0:QW#")
  game.quests.openWindow(CARAVAN)
  game.quests.handIn(CARAVAN, "recorded")
  expectEqual("the same sword once it is done", game.look(), "0:LW#")
end

do -- "Cloth that a quest asks for", and what is left of it
  local game = newGame({ [0] = "ccc" }, { log = { CLOTHES } })
  game.open(BACKPACK)
  expectEqual("cloth that a quest in the log asks for", game.look(), "0:MMM")
  game.quests.openWindow(CLOTHES)
  game.quests.handIn(CLOTHES, "recorded")
  expectEqual("cloth that is left after that quest", game.look(), "0:__M")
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

-- Marks follow the pieces

do
  local game = newGame({ [0] = "u-p", [1] = "-z" })
  game.options.isInFight = true
  game.open(BACKPACK, BAG_1)
  expectEqual("not worn yet", game.look(), "0:W+_U 1:_W#")
  game.change({ [0] = "--p" })
  expectEqual("worn", game.look(), "0:__U 1:_W#")
  game.change({ [0] = "U-p" })
  expectEqual("taken off", game.look(), "0:W#_U 1:_W#")
  game.change({ [0] = "u-p" })
  expectEqual("another one of the same", game.look(), "0:W+_U 1:_W#")
  game.change({ [0] = "z-p", [1] = "-u" })
  expectEqual("two swords change places", game.look(), "0:W#_U 1:_W+")
  game.change({ [0] = "z-u", [1] = "-p" })
  expectEqual("a potion takes the place", game.look(), "0:W#_W+ 1:_U")
  game.change({ [0] = "s-U", [1] = "-x" })
  expectEqual("a sword that never binds, and a stack", game.look(), "0:W_W# 1:_W")
  game.change({ [0] = "---", [1] = "--" })
  expectEqual("nothing is left", game.look(), "0:___ 1:__")
end

do
  local game = newGame({ [0] = "uU-", [1] = "vp" })
  game.open(COMBINED)
  expectEqual("marks in the combined bags", game.look(), "0:W+W#_ 1:A+U")
  game.reopen({ COMBINED }, { BACKPACK, BAG_1 })
  game.nextFrame()
  expectEqual("marks, combined to separate", game.look(), "0:W+W#_ 1:A+U")
  game.reopen({ BACKPACK, BAG_1 }, { COMBINED })
  game.nextFrame()
  expectEqual("marks, separate to combined", game.look(), "0:W+W#_ 1:A+U")
  game.close(COMBINED)
  game.bags[0], game.bags[1] = "-pu", "Vs"
  game.reopen({}, { BACKPACK, BAG_1 })
  expectEqual("no mark of the items before", game.countSigns(), "4 0")
  game.nextFrame()
  expectEqual("other items after the bags were closed", game.look(), "0:_UW+ 1:A#W")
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
  -- The fourth question is how the sword binds.
  local ONE_REDRAW = "GetContainerItemInfo 4, GetContainerItemQuestInfo 3, GetItemInfo 1, GetItemInfoInstant 3"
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
  ["quality, told later"] = { "quality", "later", "0:W__" }, ["type, told inside the call"] = { "type", "inside",
    "0:WW_" }, ["type, told later"] = { "type", "later", "0:W__" }, ["type"] = { "type", nil, "0:W__" },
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
    "GetContainerItemInfo 2, GetContainerItemQuestInfo 2, GetItemInfo 2, GetItemInfoInstant 2")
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

-- The type and the quality are known, and how the piece binds is not. It has its sign, and never a guessed mark.
for name, case in pairs({
  ["told inside the call"] = { "inside", "0:WW+W" }, ["told later"] = { "later", "0:WWW" },
}) do
  local game = newGame({ [0] = "suu" }, { answers = case[1] })
  game.unknown.u = "bind"
  game.open(BACKPACK)
  expectEqual("how it binds is not known: " .. name, game.look(), case[2])
  for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  expectEqual("how it binds is known by now: " .. name, game.look(), "0:WW+W+")
  expectEqual("that took one more redraw: " .. name, game.takeQuestions():match("GetContainerItemInfo %d+"),
    "GetContainerItemInfo 6")
end

for _, bindType in ipairs({ 2, 0 }) do
  local game = newGame({ [0] = "uUi" })
  ITEMS.u.bind = bindType
  game.unknown.u, game.unknown.i = "bind", "bind"
  game.open(BACKPACK)
  expectEqual("bound, and how it binds is not known", game.look(), "0:WW#W")
  game.takeQuestions()
  for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  game.answer("u", false)
  game.answer("i", true) -- a stack, which was not asked about
  for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
  expectEqual("no answer, and one without success", game.takeQuestions(), "")
  expectEqual("the sign stays without a mark", game.look(), "0:WW#W")
  game.answer("u", true)
  game.answer("u", true)
  expectEqual("the answer itself does not draw", game.takeQuestions(), "")
  game.nextFrame()
  expectEqual("the answer is there after all", game.look(), bindType == 2 and "0:W+W#W" or "0:WW#W")
  expectEqual("two answers are one redraw here too", game.takeQuestions(),
    "GetContainerItemInfo 3, GetContainerItemQuestInfo 3, GetItemInfo 1, GetItemInfoInstant 3")
  game.answer("u", true)
  game.nextFrame()
  expectEqual("news of a piece that has its mark", game.takeQuestions(), "")
  ITEMS.u.bind = 2
end

do
  local game = newGame({ [0] = "uU" })
  game.unknown.u = "type"
  game.open(BACKPACK)
  expectEqual("no type, no sign and no mark", game.look(), "0:__")
  game.unknown.u = "bind"
  game.fire("GET_ITEM_INFO_RECEIVED", ITEMS.u.id, true)
  game.nextFrame()
  expectEqual("the type gets known first", game.look(), "0:WW#")
  game.answer("u", true)
  game.nextFrame()
  expectEqual("and then how it binds", game.look(), "0:W+W#")

  game.unknown.u = "bind"
  game.change({ [0] = "Uu" })
  expectEqual("forgotten again", game.look(), "0:W#W")
  game.close(BACKPACK)
  game.takeQuestions()
  game.answer("u", true)
  game.nextFrame()
  expectEqual("an answer after the bags were closed", game.countSigns() .. game.takeQuestions(), "2 0")
  game.open(BACKPACK)
  expectEqual("the next opening", game.look(), "0:W#W+")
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
  game.change({ [0] = "uUJd" })
  expectEqual("marks beside other colors", game.look(), "0:W+W#A#W")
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
  local game = newGame({ [0] = "uUpVx", [-1] = "k" })
  game.open(BACKPACK, KEYRING)
  game.search("potion")
  expectEqual("marks during a search", game.look(), "0:w+w#Ua#w -1:k")
  game.change({ [0] = "pvUux" })
  expectEqual("pieces moved during a search", game.look(), "0:Ua+w#w+w -1:k")
  game.search("plate")
  expectEqual("a search for one of them", game.look(), "0:uA+w#w+w -1:k")
  game.search(nil)
  expectEqual("marks after the search", game.look(), "0:UA+W#W+W -1:K")

  game.typeCommand()
  game.pointAt(2)
  expectEqual("the highlight over marks", game.readHighlight(), "..**.")
  expectEqual("the marks below it", game.look(), "0:UA+W#W+W -1:K")
  game.search("plate")
  expectEqual("the highlight over dark marks", game.readHighlight() .. " " .. game.look(), "..**. 0:uA+w#w+w -1:k")
end

do
  local game = newGame({ [0] = "sgp-g" })
  game.open(BACKPACK)
  game.typeCommand()
  game.pointAt(2)
  expectEqual("the highlight of a sign of the row", game.readHighlight(), ".*..*")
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

do
  local game = newGame({ [0] = "uUv" })
  game.unknown.v = "bind"
  game.open(BACKPACK)
  expectEqual("marks before the switch", game.look(), "0:W+W#A")
  game.ns.switchSigns(false)
  expectEqual("marks switched off", game.look(), "0:___")
  game.answer("v", true)
  game.nextFrame()
  expectEqual("marks stay off", game.look(), "0:___")
  game.takeQuestions()
  game.ns.switchSigns(true)
  expectEqual("marks at once, one of them told meanwhile", game.look(), "0:W+W#A+")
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

-- What is left over from a quest

local CHECK = "<checkmark-minimal 15x15 at 0 -2> "
local LEFT = CHECK .. "Left over from |cffffcc00Wolves Across the Border|r (white)"
local STARTS = CHECK .. "Starts |cffffcc00The Lost Caravan|r, which you've already done. (white)"
local UNNAMED = CHECK .. "Starts a quest you've already done. (white)"
local BELONGS = CHECK .. "Belongs to |cffffcc00The Burning Cellar|r, which you've already done. (white)\n"
  .. "A later quest may still ask for it. (white)"

do
  local game = newGame({ [0] = "ffqst-", [1] = "wl", [-1] = "yk" }, {
    done = { WOLVES, CARAVAN }, log = { DELIVERY }, leftovers = { f = { WOLVES, 2 } },
  })
  game.open(BACKPACK, BAG_1, KEYRING)
  expectEqual("the checks", game.look(), "0:LLQWL_ 1:LQ -1:LK") -- a check has the ring of the quality too
  for slot, expected in ipairs({ LEFT, LEFT, "", "", STARTS, "" }) do
    expectEqual("tooltip in the backpack, slot " .. slot, game.explain(0, slot), expected)
    expectEqual("the same once more, slot " .. slot, game.explain(0, slot), expected)
  end
  expectEqual("tooltip of a sword that starts a quest", game.explain(1, 1), STARTS)
  expectEqual("tooltip of a letter that is not bound", game.explain(1, 2), "")
  expectEqual("tooltip in the keyring", game.explain(-1, 1), STARTS)
  expectEqual("tooltip of another key", game.explain(-1, 2), "")

  -- The same item elsewhere, or in another tooltip. These bags of the bank do not exist in this test.
  for _, bag in ipairs({ -3, -2, 6, 15 }) do
    expectEqual("tooltip in the bank, bag " .. bag, game.explain(bag, 1), "")
  end
  expectEqual("tooltip of a link", game.tooltip.showItem("GetHyperlink", ITEMS.f.link), "")
  expectEqual("tooltip of what the character wears", game.tooltip.showItem("GetInventoryItem", "player", 1), "")
  game.tooltip.showItemElsewhere()

  -- A sign that gets dark, and the highlight
  game.search("letter")
  expectEqual("the checks during a search", game.look(), "0:llqwL_ 1:lQ -1:lk")
  game.search(nil)

  -- The game counts something else, or tells less
  game.quests.accept(TROLLS)
  expectEqual("a quest asks for the fangs", game.look(), "0:QQQWL_ 1:LQ -1:LK")
  expectEqual("the tooltip then", game.explain(0, 1), "")
  game.quests.abandon(TROLLS)
  expectEqual("that quest is abandoned", game.look(), "0:LLQWL_ 1:LQ -1:LK")
  game.change({ [0] = "ffqstf" })
  expectEqual("one fang more", game.look(), "0:QQQWLQ 1:LQ -1:LK")
  expectEqual("the tooltip of it", game.explain(0, 6), "")

  -- What an item with nothing to say costs
  local created = #game.created
  for slot = 3, 4 do
    game.takeQuestions()
    game.quests.takeCounts()
    game.explain(0, slot)
    expectEqual("one read of one slot", game.takeQuestions() .. game.quests.takeCounts(),
      "GetContainerItemInfo 1, GetContainerItemQuestInfo 1, GetItemInfoInstant 1")
  end
  game.explain(0, 5)
  expectEqual("new frames for the tooltip", #game.created, created)
  game.change({ [1] = "uU" })
  for slot = 1, 2 do
    game.takeQuestions()
    expectEqual("nothing to say of a mark", game.explain(1, slot), "")
    expectEqual("nor to ask", game.takeQuestions(), NOT_ASKED)
  end
  game.change({ [1] = "wl" })

  -- Off: no sign and no line
  game.ns.switchSigns(false)
  game.takeQuestions()
  expectEqual("tooltip while the signs are off", game.explain(0, 5) .. game.explain(-1, 1), "")
  expectEqual("questions while the signs are off", game.takeQuestions(), "")
  game.ns.switchSigns(true)
  expectEqual("tooltip after they were switched on", game.explain(0, 5), STARTS)

  -- The quality is not known, so there is no sign. Then the tooltip has no line either.
  game.unknown.t = "quality"
  game.change({ [0] = "ffqst-" })
  expectEqual("a check without its quality", game.look(), "0:QQQW__ 1:LQ -1:LK")
  expectEqual("tooltip without a check", game.explain(0, 5), "")
end

do
  local title = QUESTS[CARAVAN].title
  QUESTS[CARAVAN].title = nil
  local game = newGame({ [0] = "t" }, { done = { CARAVAN } })
  game.open(BACKPACK)
  expectEqual("the check without the name of the quest", game.look(), "0:L")
  expectEqual("tooltip without the name of the quest", game.explain(0, 1), UNNAMED)
  QUESTS[CARAVAN].title = "100% %s" -- not a pattern
  expectEqual("tooltip with an odd name", game.explain(0, 1),
    CHECK .. "Starts |cffffcc00100% %s|r, which you've already done. (white)")
  QUESTS[CARAVAN].title = title
end

-- What was handed out for a quest has two lines, and only the first one has the check. If it also starts a finished
-- quest, it has only the line about that one ("Handed out and starts a finished quest").
for letter, case in pairs({ o = { "L", BELONGS }, e = { "L", STARTS } }) do
  local game = newGame({ [0] = "-p" }, { done = { CARAVAN }, log = { DELIVERY } })
  game.open(BACKPACK)
  game.quests.clickAccept(CELLAR)
  game.pass(0.2)
  game.quests.accept(CELLAR)
  game.change({ [0] = letter .. "p" })
  game.pass(1)
  expectEqual("handed out by a quest in the log", game.look(), "0:QU")
  expectEqual("the tooltip then", game.explain(0, 1), "")
  game.quests.openWindow(CELLAR)
  game.quests.handIn(CELLAR, "recorded")
  expectEqual("handed out for a finished quest", game.look(), "0:" .. case[1] .. "U")
  expectEqual("tooltip of what was handed out", game.explain(0, 1), case[2])
  expectEqual("tooltip of the potion beside it", game.explain(0, 2), "")
end

-- Handed in with open bags, and with the bags closed and the signs off ("Switched off meanwhile")
for _, isOff in ipairs({ false, true }) do
  for _, order in ipairs({ "recorded", "removed first", "never" }) do
    local at = (", %s%s"):format(order, isOff and ", switched off" or "")
    local game = newGame({ [0] = "fff" }, { log = { WOLVES }, isOff = isOff })
    if not isOff then
      game.open(BACKPACK)
      expectEqual("before handing in" .. at, game.look(), "0:QQQ")
    end
    game.quests.openWindow(WOLVES)
    game.quests.handIn(WOLVES, order)
    if isOff then
      expectEqual("no sign" .. at, game.countSigns(), "0 0")
      game.ns.switchSigns(true)
      game.open(BACKPACK)
    end
    expectEqual("one too many" .. at, game.look(), "0:__L")
    expectEqual("tooltip of the one too many" .. at, game.explain(0, 3), LEFT)
  end
end

-- "Right after logging in": the bags are opened at once.
do
  local game = newGame({ [0] = "ft" }, { done = { WOLVES, CARAVAN }, leftovers = { f = { WOLVES, 1 } } })
  game.open(BACKPACK)
  game.fire("PLAYER_LEAVING_WORLD")
  game.pass(10)
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.pass(0)
  game.pass(4.9)
  expectEqual("after a loading screen with open bags", game.look(), "0:QQ")
  expectEqual("the tooltip then", game.explain(0, 1), "")
  game.pass(0.1)
  expectEqual("five seconds after it", game.look(), "0:LL")
end

-- The two questions about an item, for the price row, while "Item signs" is off and no bag is open
do
  local game = newGame({ [0] = "uUpzfft-x", [1] = "vdJkc" }, {
    isOff = true, done = { WOLVES, CARAVAN }, log = { DELIVERY }, leftovers = { f = { WOLVES, 2 } },
  })
  -- items: [bag] = { [slot] = item }. Returns what they say of each slot, as game.look writes it.
  local function ask(items)
    local texts = {}
    for bag = 0, 1 do
      local letters = {}
      for slot = 1, #game.bags[bag] do
        local item = items[bag][slot]
        local kind = item and game.ns.getSign(item)
        local mark = kind and game.ns.getMark(item, kind) or "none"
        letters[slot] = kind and LETTERS[kind] .. MARKS[mark] or "_"
      end
      table.insert(texts, bag .. ":" .. table.concat(letters))
    end
    return table.concat(texts, " ")
  end
  local function readSlots()
    local items = { [0] = {}, {} }
    for bag = 0, 1 do
      for slot = 1, #game.bags[bag] do items[bag][slot] = game.ns.readSlot(bag, slot) end
    end
    return items
  end
  local function scan()
    local items = { [0] = {}, {}, {}, {}, {}, {} }
    game.ns.startBagWatch("test", function(list)
      for _, item in ipairs(list) do items[item.bag][item.slot] = item end
    end)
    game.ns.stopBagWatch("test")
    return items
  end
  local EXPECTED = "0:W+W#UW#LLL_W 1:A+WA#KM"
  expectEqual("sign and mark of what a slot holds, switched off", ask(readSlots()), EXPECTED)
  expectEqual("sign and mark of what a scan hands over, switched off", ask(scan()), EXPECTED)
  local items = readSlots()
  for slot, reason in pairs({ [1] = "none", [3] = "none", [5] = "surplus", [7] = "starter" }) do
    local _, leftover = game.ns.getSign(items[0][slot])
    expectEqual("why the item in slot " .. slot .. " is left over", leftover and leftover.kind or "none", reason)
  end
  expectEqual("no sign meanwhile", game.countSigns(), "0 0")

  local function askMark(slot)
    local item = game.ns.readSlot(0, slot)
    local mark, isLoading = game.ns.getMark(item, game.ns.getSign(item))
    return tostring(mark) .. " " .. tostring(isLoading or false)
  end
  expectEqual("the mark of an unbound sword", askMark(1), "boe false")
  game.unknown.u = "bind"
  expectEqual("how it binds is not known", askMark(1), "nil true")
  expectEqual("the mark of a bound one", askMark(2), "bound false")
  game.unknown.u, game.unknown.p = nil, "type"
  expectEqual("a type that is not known", game.ns.getSign(game.ns.readSlot(0, 3)), nil)
  game.unknown.p = "quality"
  expectEqual("a quality that is not known", game.ns.getSign(game.ns.readSlot(0, 3)), nil)
  game.unknown.p = nil

  game.ns.switchSigns(true)
  game.open(BACKPACK, BAG_1)
  expectEqual("the slots say the same", game.look(), EXPECTED)
end

-- An item that the game has not loaded, while the signs, the scan of the bags and the marks of the price row all want
-- to know it: it is asked for once at each change in the bags. It gets its sign, its mark and its price whenever and
-- however it comes, and whoever asks first.
for _, unknown in ipairs({ "quality", "type", "bind" }) do
  for _, areSignsFirst in ipairs({ true, false }) do
    for _, how in ipairs({ "inside the call", "later", "with its event", "without an event" }) do
      local at = (", %s unknown, signs %s, told %s"):format(unknown, areSignsFirst and "first" or "last", how)
      local case = {}
      local game = newGame({ [0] = "u-" }, case)
      game.unknown.u = unknown
      local list
      game.ns.startBagWatch("test", function(items)
        list = items
        game.ns.sumUpBags(items) -- as the price row does
      end)
      game.open(BACKPACK)
      local LOOK = unknown == "bind" and "0:W_" or "0:__"
      game.takeQuestions()
      local function change()
        if areSignsFirst then game.ns.redrawSigns() end -- whoever is first in line for the next frame asks first
        game.change({ [0] = "u-" })
      end
      for number = 1, 100 do
        change()
        if number == 50 then game.answer("u", false) end
        expectEqual("calls for one change" .. at, game.takeQuestions():match("GetItemInfo (%d+)"), "1")
      end
      expectEqual("the look meanwhile" .. at, game.look(), LOOK)
      expectEqual("the price meanwhile" .. at, list[1].price, nil)

      if how == "with its event" then
        game.answer("u", true)
      elseif how == "without an event" then
        game.unknown.u = nil
        change()
      else
        case.answers = how == "later" and "later" or "inside"
        change()
      end
      for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
      expectEqual("the look once it is there" .. at, game.look(), "0:W+_")
      expectEqual("the price once it is there" .. at, list[1].price, 10)
      expectEqual("the mark for the price row once it is there" .. at, list[1].mark, "boe")
      game.takeQuestions()
      for _ = 1, FRAMES_TO_PLAY do game.nextFrame() end
      expectEqual("nothing goes on without end" .. at, game.takeQuestions(), "")
    end
  end
end

-- The names of the signs
do
  local names = newGame({}).ns.signNames
  for kind in pairs(PICTURES) do assert(names[kind], "a sign without a name: " .. kind) end
  for kind in pairs(names) do assert(PICTURES[kind], "a name without a sign: " .. kind) end
  expectEqual("names", table.concat({ names.weapon, names.leftover, names.key, names.junk }, ", "),
    "Weapons, Leftover quest items, Key, Other gray items")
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
  -- 48 of these items are swords and plate that are not bound.
  local SLOTS = "GetContainerItemInfo 128, GetContainerItemQuestInfo 128, "
  local ONE_REDRAW = SLOTS .. "GetItemInfo 48, GetItemInfoInstant 128"
  local ALL = { BACKPACK, BAG_1, BAG_2, BAG_3, BAG_4, KEYRING }
  local before = #game.created
  game.open(unpack(ALL))
  expectEqual("six bags opened in one frame", game.takeQuestions(), ONE_REDRAW)
  expectEqual("nobody asks about quests", game.quests.takeCounts(), "")
  expectEqual("signs of 128 slots", game.countSigns(), "128 128")
  expectEqual("a sign is a frame with four pictures of its own, a word, and three pictures for the lock",
    #game.created - before, 128 * 9)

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

  -- What the marks cost
  for letter, questions in pairs({ u = "GetItemInfo 128, ", U = "", X = "", x = "", p = "" }) do
    local changed = {}
    for bag, size in pairs(SIZES) do changed[bag] = fillBag(size, letter) end
    game.change(changed)
    expectEqual("128 slots with " .. letter, game.takeQuestions(), SLOTS .. questions .. "GetItemInfoInstant 128")
  end
  expectEqual("nothing new for other marks", #game.created - before, 0)
  local changed = {}
  for bag, size in pairs(SIZES) do changed[bag] = fillBag(size, "psqacgbhr") end
  game.change(changed)
  expectEqual("the mixed bags once more", game.takeQuestions(), ONE_REDRAW)

  game.change({ [1] = fillBag(24, "-") })
  expectEqual("an empty slot is one question", game.takeQuestions(),
    "GetContainerItemInfo 128, GetContainerItemQuestInfo 104, GetItemInfo 39, GetItemInfoInstant 104")
  game.unknown.p = "quality"
  game.change({ [1] = "p" .. fillBag(23, "-"), [2] = fillBag(24, "c"), [3] = fillBag(24, "c"), [4] = fillBag(24, "c"),
    [0] = fillBag(16, "c"), [-1] = fillBag(16, "c") })
  expectEqual("a missing quality is a fourth question", game.takeQuestions(),
    "GetContainerItemInfo 128, GetContainerItemQuestInfo 105, GetItemInfo 1, GetItemInfoInstant 105")
  game.unknown.p = "type"
  game.change({ [1] = game.bags[1] })
  expectEqual("and so is a missing type", game.takeQuestions(),
    "GetContainerItemInfo 128, GetContainerItemQuestInfo 105, GetItemInfo 1, GetItemInfoInstant 105")
end

-- The same with ten items that are left over, and with one that starts a finished quest
do
  local FILLED = ("psqacgbhr"):rep(3):sub(1, 24)
  local game = newGame({ [-1] = FILLED:sub(1, 16), [0] = ("f"):rep(10) .. "tpsqac", FILLED, FILLED, FILLED, FILLED }, {
    done = { WOLVES, CARAVAN }, log = { DELIVERY }, leftovers = { f = { WOLVES, 10 } },
  })
  local SLOTS = "GetContainerItemInfo 128, GetContainerItemQuestInfo 128, "
  local GEAR = "GetItemCount 10, GetItemInfo 44, " -- how 44 swords and plates bind
  local NOTED = "HaveQuestData 1, IsOnQuest 1, IsQuestFlaggedCompleted 11, IsRepeatableQuest 1"
  game.takeQuestions()
  game.open(BACKPACK, BAG_1, BAG_2, BAG_3, BAG_4, KEYRING)
  expectEqual("ten checks and one more", game.look():match("0:%a+"), "0:LLLLLLLLLLLUWQAM")
  expectEqual("questions with ten items", game.takeQuestions(), SLOTS .. GEAR .. "GetItemInfoInstant 128")
  expectEqual("the log is read once", game.quests.takeCounts(), "GetInfo 2, GetNumQuestLogEntries 1, "
    .. "GetNumQuestObjectives 1, GetQuestLogSpecialItemInfo 1, GetQuestObjectives 1, GetTitleForQuestID 1, "
    .. "HaveQuestData 2, IsFailed 1, IsOnQuest 1, IsQuestFlaggedCompleted 11, IsRepeatableQuest 1")

  for _ = 1, 20 do game.fire("QUEST_LOG_UPDATE") end
  for _ = 1, 20 do game.fire("BAG_UPDATE", 0) end
  game.pass(0)
  expectEqual("questions after forty events", game.takeQuestions(),
    SLOTS .. GEAR:gsub("10", "11") .. "GetItemInfoInstant 128") -- one of them to tidy up, all fangs being one item
  expectEqual("the log is read once after forty events",
    game.quests.takeCounts():match("GetNumQuestLogEntries %d+"), "GetNumQuestLogEntries 1")
  game.fire("BAG_UPDATE", 0)
  game.pass(0)
  expectEqual("the log is not read for a change in the bags", game.quests.takeCounts(),
    "GetTitleForQuestID 1, " .. NOTED)
end

print("signs_test: ok")

-- The round signs on the items in the game's open bags. The picture of a sign says which type the item has, and its
-- ring has the color of the quality. On weapons and armor the sign also has a mark in the lower right corner: "BoE" if
-- the piece binds when equipped, a lock if it is bound. Also the switch for the signs, the list that says what each
-- picture and mark means, and the reason in the tooltip of an item that is left over from a finished quest.
-- They lie over the slots of the game. Never write a field of a bag window or of a slot, hook one or give one a script,
-- and never create a frame inside one: the game could then block using items in combat. A sign gets neither the mouse
-- nor a script, so that every click goes through to the slot.

local _, ns = ...

-- Sizes in UI units
local SIZE = 16
local DISC_SIZE, QUIET_DISC_SIZE = 13, 14 -- what they leave free of the sign is its ring
local RAISE = 4 -- above the item button: over its cooldown, and below the overlay of the highlight

local QUIET_BRIGHTNESS = 0.7 -- of the ring of gray and white items, because most items are one of the two
local LIGHT_DISC = 0.8 -- how bright the disc of a left over item is. All others are black
local SHADE_ALPHA = 0.8 -- as dark as the game makes a slot
local LOCK, LOCK_DISC_SIZE, LOCK_WIDTH, LOCK_HEIGHT = "communities-icon-lock", 14, 9, 11.25
local WHITE = { r = 1, g = 1, b = 1 }

-- The game's mask for round portraits. Shown as a picture, it is a white circle that reaches the edges.
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- The pictures of the ten types from ItemTypes.lua and of "leftover". All but the last keep their own colors.
-- x, y: from the middle of the sign, left out for 0.
local PICTURES = {
  weapon = { atlas = "Crosshair_Attack_32", width = 10.5, height = 10.5 },
  armor = { atlas = "Warfronts-BaseMapIcons-Empty-Armory", width = 21.5, height = 20.5 },
  usable = { atlas = "Mobile-Alchemy", width = 10.5, height = 10.5, isMirrored = true }, -- or it looks like the sword
  material = { atlas = "Mobile-Herbalism", width = 10, height = 10 },
  recipe = { atlas = "Crosshair_WorkOrders_32", width = 12, height = 12, x = -1.5 },
  quest = { atlas = "QuestNormal", width = 13, height = 13 },
  leftover = { atlas = "checkmark-minimal", width = 17, height = 16.5, x = -1.75, y = -3 },
  bag = { atlas = "gamepad-radial-icon-bags", width = 13.5, height = 14 },
  junk = { atlas = "bags-junkcoin", width = 15, height = 13.5 },
  other = { atlas = "Crosshair_buy_32", width = 12.5, height = 12.5, x = -1 },
  key = { file = "Interface\\Icons\\INV_Misc_Key_14", width = 9, height = 9 },
}
local ICON_START, ICON_END = 0.06, 0.94 -- of a file, which has a border around the picture
local ICON_FILE_SIZE = 64 -- in pixels, which a picture inside a text needs to know
local LEGEND_SIZE, LEGEND_LOCK_WIDTH = 14, 11

-- What each kind of sign is called, by the kinds of ns.getSign.
ns.signNames = {
  weapon = AUCTION_CATEGORY_WEAPONS,
  armor = ARMOR,
  usable = BAG_FILTER_CONSUMABLES,
  material = BAG_FILTER_REAGENTS,
  recipe = AUCTION_CATEGORY_RECIPES,
  quest = BAG_FILTER_QUEST_ITEMS,
  leftover = "Leftover quest items",
  key = C_Item.GetItemClassInfo(Enum.ItemClass.Key),
  bag = HUD_EDIT_MODE_BAGS_LABEL,
  junk = "Other gray items",
  other = "Everything else",
}
local LEGEND_ORDER = {
  "weapon", "armor", "usable", "material", "recipe", "quest", "leftover", "key", "bag", "junk", "other",
}

-- middle: the part of the frame on whose middle the circle lies, nil if it gets its place later
-- subLevel: orders the circles of one layer, the highest on top. 0 if left out
function ns.createCircle(frame, layer, size, middle, subLevel)
  local circle = frame:CreateTexture(nil, layer, nil, subLevel)
  circle:SetTexture(CIRCLE)
  circle:SetSize(size, size)
  if middle then
    circle:SetPoint("CENTER", middle, "CENTER", 0, 0)
  end
  return circle
end

-- Returns a frame that can lie over a slot, with the parts of both marks. Whoever creates it gives it its place.
function ns.createSign(parent)
  local sign = CreateFrame("Frame", nil, parent)
  sign:SetSize(SIZE, SIZE)
  sign.ring = ns.createCircle(sign, "BACKGROUND", SIZE, sign)
  sign.disc = ns.createCircle(sign, "BORDER", DISC_SIZE, sign)
  sign.picture = sign:CreateTexture(nil, "ARTWORK")
  sign.shade = ns.createCircle(sign, "OVERLAY", SIZE, sign)
  sign.shade:SetVertexColor(0, 0, 0, SHADE_ALPHA)

  -- The font of the number of a stack, not one of Fonts.xml: with a large Text Size the word would not fit into a slot.
  sign.word = sign:CreateFontString(nil, "ARTWORK", "NumberFontNormal")
  sign.word:SetText("BoE")
  sign.lockDisc = ns.createCircle(sign, "BORDER", LOCK_DISC_SIZE)
  sign.lockDisc:SetVertexColor(0, 0, 0)
  sign.lock = sign:CreateTexture(nil, "ARTWORK")
  sign.lock:SetAtlas(LOCK)
  sign.lock:SetSize(LOCK_WIDTH, LOCK_HEIGHT)
  sign.lock:SetPoint("CENTER", sign.lockDisc, "CENTER", 0, 0)
  sign.lockShade = ns.createCircle(sign, "OVERLAY", LOCK_DISC_SIZE, sign.lockDisc)
  sign.lockShade:SetVertexColor(0, 0, 0, SHADE_ALPHA)
  return sign
end

-- Puts the sign into the upper right corner of a slot, and its marks into the lower right one. A new parent changes the
-- level, so call this after SetParent.
function ns.placeSign(sign, slot)
  sign:SetPoint("TOPRIGHT", slot, "TOPRIGHT", 0, 0)
  sign:SetFrameLevel(slot:GetFrameLevel() + RAISE)
  sign.word:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -5, 2) -- where the number of a stack stands
  sign.lockDisc:SetPoint("CENTER", slot, "BOTTOMRIGHT", -8, 8)
end

-- Lets the texture show the picture of that kind on the middle of a part. Sets everything each time, because the
-- texture may have shown another one before.
-- kind: one of PICTURES. factor: how much larger than on a slot, 1 for as large.
-- brightness: what its colors are multiplied by, 1 if left out. Black stays black.
function ns.drawPicture(texture, kind, middle, factor, brightness)
  local art = PICTURES[kind]
  local atlasInfo = art.isMirrored and C_Texture.GetAtlasInfo(art.atlas)
  local mirroredFile = atlasInfo and (atlasInfo.file or atlasInfo.filename)
  if art.file then
    texture:SetTexture(art.file)
    texture:SetTexCoord(ICON_START, ICON_END, ICON_START, ICON_END)
  elseif mirroredFile then
    texture:SetTexture(mirroredFile)
    texture:SetTexCoord(atlasInfo.rightTexCoord, atlasInfo.leftTexCoord, atlasInfo.topTexCoord,
      atlasInfo.bottomTexCoord)
  else
    texture:SetAtlas(art.atlas, false, nil, true) -- true: without the coordinates of the picture before
  end
  local tint = kind == "leftover" and 0 or brightness or 1
  texture:SetVertexColor(tint, tint, tint)
  texture:SetSize(art.width * factor, art.height * factor)
  texture:SetPoint("CENTER", middle, "CENTER", (art.x or 0) * factor, (art.y or 0) * factor)
end

-- Shows the sign with the look it needs. Sets every part each time, because the sign may have had another look before.
-- kind: one of PICTURES. isShaded: true while the game darkens the slot, false otherwise.
-- mark: "boe" for the word, "bound" for the lock, nil for none.
function ns.drawSign(sign, kind, quality, isShaded, mark)
  local color = ColorManager.GetColorDataForItemQuality(quality) or WHITE
  local isQuiet = quality <= Enum.ItemQuality.Common
  local brightness = isQuiet and QUIET_BRIGHTNESS or 1
  sign.ring:SetVertexColor(color.r * brightness, color.g * brightness, color.b * brightness)

  local discSize = isQuiet and QUIET_DISC_SIZE or DISC_SIZE
  local discColor = kind == "leftover" and LIGHT_DISC or 0
  sign.disc:SetSize(discSize, discSize)
  sign.disc:SetVertexColor(discColor, discColor, discColor)

  ns.drawPicture(sign.picture, kind, sign, 1)
  sign.shade:SetShown(isShaded)

  local wordBrightness = isShaded and 1 - SHADE_ALPHA or 1 -- what the black of the game makes of a white number
  sign.word:SetTextColor(wordBrightness, wordBrightness, wordBrightness)
  sign.word:SetShown(mark == "boe")
  local isLocked = mark == "bound"
  sign.lockDisc:SetShown(isLocked)
  sign.lock:SetShown(isLocked)
  sign.lockShade:SetShown(isLocked and isShaded)
  sign:Show()
end

-- Returns the list for the options page: one line per sign, with its picture and a word for it, then one per mark.
function ns.getSignLegend()
  local lines = {}
  for index, kind in ipairs(LEGEND_ORDER) do
    local art = PICTURES[kind]
    local picture
    if art.file then
      picture = CreateTextureMarkup(art.file, ICON_FILE_SIZE, ICON_FILE_SIZE, LEGEND_SIZE, LEGEND_SIZE, ICON_START,
        ICON_END, ICON_START, ICON_END)
    else
      picture = CreateAtlasMarkup(art.atlas, LEGEND_SIZE, LEGEND_SIZE)
    end
    lines[index] = picture .. " " .. HIGHLIGHT_FONT_COLOR:WrapTextInColorCode(ns.signNames[kind])
  end
  table.insert(lines, CreateAtlasMarkup(LOCK, LEGEND_LOCK_WIDTH, LEGEND_SIZE) .. " "
    .. HIGHLIGHT_FONT_COLOR:WrapTextInColorCode(ITEM_SOULBOUND))
  table.insert(lines, HIGHLIGHT_FONT_COLOR:WrapTextInColorCode("BoE: " .. ITEM_BIND_ON_EQUIP))
  return table.concat(lines, "\n")
end

-- The signs in the bags

local eventFrame = CreateFrame("Frame")
local signs = {} -- one per filled slot, created on first use, then reused from the first on
local isRedrawQueued = false

-- Item IDs, both emptied by each redraw: those of which the game did not know the type, the quality or how they bind,
-- and those that arrived since it began.
local missing, arrived = {}, {}

-- BaggregateDB.itemSigns: false while the player has switched the signs off. Anything else counts as on.
function ns.areSignsOn()
  return BaggregateDB.itemSigns ~= false
end

-- Hides the signs of closed windows, whose slots may hold other items when they open again, and all of them while they
-- are switched off. Listens to the bags only while there are signs to draw. Returns whether there are.
local function followWindows()
  local isAnyOpen = false
  for _, window in ipairs(ns.bagWindows) do
    if window:IsVisible() then
      isAnyOpen = true
    end
  end
  local isNeeded = isAnyOpen and ns.areSignsOn()
  for _, sign in ipairs(signs) do
    if not isNeeded or not sign:IsVisible() then
      sign:Hide()
    end
  end
  ns.listen(eventFrame, {
    BAG_UPDATE = isNeeded,
    INVENTORY_SEARCH_UPDATE = isNeeded,
    GET_ITEM_INFO_RECEIVED = isNeeded,
  })
  return isNeeded
end

-- What an item has as its sign, for the slots and for the price row, so that both always say the same. Neither function
-- asks whether the signs are switched on.
-- item: what ns.readSlot returns.

-- Returns the kind of the sign, nil while the game does not know the type or the quality, and what ns.getLeftover says.
function ns.getSign(item)
  local kind = ns.getItemType(item)
  local leftover = kind and ns.getLeftover(item)
  return leftover and "leftover" or kind, leftover
end

-- Returns the mark for ns.drawSign, nil for none, and whether that is because the game does not know yet how the item
-- binds. Then the call makes the game load the item, as ns.readSlot does. A bound piece needs no such question.
-- kind: what ns.getSign returns
function ns.getMark(item, kind)
  if kind ~= "weapon" and kind ~= "armor" or item.count > 1 then return end
  if item.isBound then return "bound" end
  local _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = C_Item.GetItemInfo(item.link)
  return bindType == Enum.ItemBind.OnEquip and "boe" or nil, bindType == nil
end

local function redraw()
  isRedrawQueued = false
  if not followWindows() then return end
  missing, arrived = {}, {}

  local used = 0
  for _, window in ipairs(ns.bagWindows) do
    if window:IsVisible() then
      for _, button in window:EnumerateValidItems() do
        -- The slots of a bag collapsed in the controller interface count as visible but have no place.
        local hasPlace = button:IsVisible() and button:GetLeft()
        local item, kind
        if hasPlace then
          item = ns.readSlot(button:GetBagID(), button:GetID())
          kind = item and ns.getSign(item)
        end
        if kind then
          used = used + 1
          -- Never create it inside the bag window, and give it the window as its parent each time, before the level.
          -- ns.highlight in Highlight.lua says why.
          signs[used] = signs[used] or ns.createSign(UIParent)
          local sign = signs[used]
          sign:SetParent(window)
          ns.placeSign(sign, button)
          local mark, isLoading = ns.getMark(item, kind)
          -- The game shows one dark picture for all its reasons, such as the search and the bank. Only read it.
          ns.drawSign(sign, kind, item.quality, button.ItemContextOverlay:IsShown(), mark)
          if isLoading then
            missing[item.itemID] = true
          end
        elseif item then
          missing[item.itemID] = true
        end
      end
    end
  end
  for index = used + 1, #signs do
    signs[index]:Hide()
  end

  -- An event inside a call comes before its item is in "missing", so the handler did not ask for a redraw.
  for itemID in pairs(missing) do
    if arrived[itemID] then
      ns.redrawSigns()
    end
  end
end

-- Joins everything that happens in one frame into one redraw on the next.
function ns.redrawSigns()
  if isRedrawQueued then return end
  isRedrawQueued = true
  C_Timer.After(0, redraw)
end

-- Changes the open bags at once and not on the next frame.
function ns.switchSigns(isOn)
  if isOn then
    BaggregateDB.itemSigns = nil
  else
    BaggregateDB.itemSigns = false
  end
  redraw()
end

eventFrame:SetScript("OnEvent", function(_, event, itemID, success)
  if event ~= "GET_ITEM_INFO_RECEIVED" then
    ns.redrawSigns()
  elseif success then
    arrived[itemID] = true
    if missing[itemID] then
      ns.redrawSigns()
    end
  end
end)

-- Runs after the game has laid out its bag windows, which it does whenever one opens, closes or moves. A window that
-- opens has its slots by then.
hooksecurefunc("UpdateContainerFrameAnchors", function()
  if followWindows() then
    ns.redrawSigns()
  end
end)
-- Separate bags are not laid out when the hidden interface comes back.
EventRegistry:RegisterCallback("UI.TopLevelParentShown", ns.redrawSigns, eventFrame)
EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", ns.redrawSigns, eventFrame)
-- The bank, enchanting or feeding a pet, for which the game darkens what does not fit
ItemButtonUtil.RegisterCallback(ItemButtonUtil.Event.ItemContextChanged, ns.redrawSigns, eventFrame)

-- The reason in the tooltip

-- By the kind of ns.getLeftover. %s is the name of the quest.
local REASONS = {
  surplus = "Left over from %s",
  starter = "Starts %s, which you've already done.",
  handedOut = "Belongs to %s, which you've already done.",
}
local UNNAMED_REASON = "Starts a quest you've already done." -- only a starter can have a quest without a name

-- This is the game's own way for addons to add lines, so nothing is hooked. It runs for every tooltip of an item, and
-- several times a second while the player points at one.
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
  if tooltip ~= GameTooltip or not ns.areSignsOn() then return end
  local info = tooltip:GetProcessingTooltipInfo()
  if info.getterName ~= "GetBagItem" then return end
  local bag, slot = info.getterArgs[1], info.getterArgs[2]
  if bag < Enum.BagIndex.Keyring or bag > NUM_TOTAL_EQUIPPED_BAG_SLOTS then return end -- the bank

  local item = ns.readSlot(bag, slot)
  if not item then return end
  local _, leftover = ns.getSign(item)
  if not leftover then return end
  local quest = leftover.title and NORMAL_FONT_COLOR:WrapTextInColorCode(leftover.title)
  local reason = quest and REASONS[leftover.kind]:format(quest) or UNNAMED_REASON
  GameTooltip_AddHighlightLine(tooltip, CreateAtlasMarkup(PICTURES.leftover.atlas, 15, 15, 0, -2) .. " " .. reason)
  if leftover.kind == "handedOut" then -- the least certain of the three
    GameTooltip_AddHighlightLine(tooltip, "A later quest may still ask for it.")
  end
end)

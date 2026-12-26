-- The highlight: lets items in the open bag windows of the game stand out and darkens every other slot, in the look
-- that the player has chosen. Also makes and draws what lies over a slot, for the preview on the options page too.
-- Does not decide which items these are.

local _, ns = ...

local GLOW_SIZE = 39 / 37 -- of the slot, as in the game's own bags
local DARK_ALPHA = 0.6
ns.OVERLAY_RAISE = 5 -- of an overlay above its slot, so that cooldown, padlock and sign are covered too

-- The looks in BaggregateDB.highlight: a strong glow, a white frame, only the others darkened, and none at all
local LOOKS = { strong = true, frame = true, dark = true, off = true }

-- Returns the saved word, nil for the glow. An unknown one, for example from a later version, counts as the glow.
function ns.getHighlight()
  local word = BaggregateDB.highlight
  if LOOKS[word] then return word end
end

local function createGlow(overlay)
  local glow = overlay:CreateTexture(nil, "ARTWORK")
  glow:SetBlendMode("ADD")
  glow:SetPoint("CENTER", overlay, "CENTER", 0, 0)
  return glow
end

-- Returns a frame that can lie over a slot, with the parts of every look. Whoever creates it gives it its place.
function ns.createOverlay(parent)
  local overlay = CreateFrame("Frame", nil, parent)
  overlay.glow, overlay.secondGlow = createGlow(overlay), createGlow(overlay)
  overlay.frame = overlay:CreateTexture(nil, "ARTWORK")
  overlay.frame:SetTexture("Interface\\Common\\WhiteIconFrame")
  overlay.frame:SetAllPoints(overlay)
  overlay.dark = overlay:CreateTexture(nil, "ARTWORK")
  overlay.dark:SetColorTexture(0, 0, 0, DARK_ALPHA)
  overlay.dark:SetPoint("CENTER", overlay, "CENTER", 0, 0)
  return overlay
end

-- Gives the overlay the look that counts. Sets every part each time, because the overlay may have had another look,
-- quality or size before. Call this when it has its place, because the glow and the dark layer go by its size.
-- isCounted: whether the slot belongs to what is pointed at. quality: of the item in it, only needed then.
function ns.drawOverlay(overlay, quality, isCounted)
  local look = ns.getHighlight()
  if isCounted then
    -- The game's glow on new items. Where it names none, the game takes the white one too.
    local atlas = ColorManager.GetAtlasDataForNewItemQuality(quality) or "bags-glow-white"
    overlay.glow:SetAtlas(atlas)
    overlay.secondGlow:SetAtlas(atlas)
  end
  -- The dark layer is as large as the glow, because the game's gold frame of a quest item and its light of a new item
  -- reach past the slot.
  local size = overlay:GetWidth() * GLOW_SIZE
  for _, texture in ipairs({ overlay.glow, overlay.secondGlow, overlay.dark }) do
    texture:SetSize(size, size)
  end
  overlay.glow:SetShown(isCounted and (look == nil or look == "strong"))
  overlay.secondGlow:SetShown(isCounted and look == "strong")
  overlay.frame:SetShown(isCounted and look == "frame")
  overlay.dark:SetShown(not isCounted)
  overlay:SetShown(look ~= "off")
end

-- What lies over the slots of the open bags: one frame per slot, created on first use, then reused.
local overlays = {}

function ns.clearHighlight()
  for _, overlay in ipairs(overlays) do
    overlay:Hide()
  end
end

-- Lets these items stand out, each in the color of its own quality, and darkens every other slot. Call
-- ns.clearHighlight first: this one does not hide what is left over from before.
-- Never write to a bag window or an item button, and never hook one: the game could then block using items in combat.
-- Never store a button either, because the game hands them out anew each time a bag opens.
-- items: each with bag, slot and quality
-- Returns how many of them it has not found, and whether any bag window is visible. With the look Off it does and
-- returns nothing.
function ns.highlight(items)
  if ns.getHighlight() == "off" then return end

  local itemBySlot = {}
  for _, item in ipairs(items) do
    itemBySlot[item.bag .. ":" .. item.slot] = item
  end

  local used, missing, isAnyWindowOpen = 0, #items, false
  for _, window in ipairs(ns.bagWindows) do
    if window:IsVisible() then
      isAnyWindowOpen = true
      for _, button in window:EnumerateValidItems() do
        -- The slots of a bag collapsed in the controller interface count as visible but have no place.
        if button:IsVisible() and button:GetLeft() then
          used = used + 1
          -- Never create it inside the bag window: the game's controller navigation hooks CreateFrame and would look
          -- for the buttons of an open window anew, which it refuses to an addon in a fight.
          overlays[used] = overlays[used] or ns.createOverlay(UIParent)
          local overlay = overlays[used]
          local item = itemBySlot[button:GetBagID() .. ":" .. button:GetID()]
          if item then
            missing = missing - 1
          end
          -- A child of the bag window: the game raises that window with all its children when it opens, very likely
          -- without telling it in GetFrameLevel, so a child of UIParent stays below the bags. Not a child of a window
          -- of ours: a click raises that one with all its children, over any window that lies on the bags.
          -- Set each time, because the overlay may have covered a slot of another window, and before the level,
          -- because a new parent changes it.
          overlay:SetParent(window)
          overlay:SetAllPoints(button)
          overlay:SetFrameLevel(button:GetFrameLevel() + ns.OVERLAY_RAISE)
          ns.drawOverlay(overlay, item and item.quality, item ~= nil)
        end
      end
    end
  end
  return missing, isAnyWindowOpen
end

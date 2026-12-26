-- The button with the coin in the title bar of the game's bag windows. It opens and closes the price row and shows
-- whether that is open.
-- It hangs in a window of the game. Never write a field of that window, hook it, or move a part of it: the game could
-- then block using items in combat.

local _, ns = ...

-- Sizes in UI units
local SIZE, FROM_RIGHT = 22, 30 -- 2 left of the X
local CLICK_OVERHANG = 1
local COIN_SIZE, COIN_DROP = 14, 1 -- how far the coin moves down while the button is pressed in
local COIN_LIGHT_ALPHA = 0.4
local HINT_BELOW = 4 -- from the button down to its tooltip

-- The art of the game's red buttons. Its ends are 12 wide, which is too much here, so only the drawn corners of them
-- are left. Of each piece from left to right: the width, and where it begins and ends in the picture.
local ART = "Interface\\Buttons\\UI-Panel-Button-"
local PIECES = {
  { width = 6, from = 0, to = 0.046875 }, { width = 10, from = 0.265625, to = 0.359375 },
  { width = 6, from = 0.578125, to = 0.625 },
}
local ART_RIGHT, ART_BOTTOM = 0.625, 0.6875 -- where the button ends in it

-- isHeld: true while the mouse is pressed on it, left out otherwise.
local function drawButton(button, isHeld)
  local isOpen = ns.priceRow:IsShown() -- still true if only the whole interface was hidden
  local isPressedIn = isOpen or isHeld
  for _, piece in ipairs(button.pieces) do
    piece:SetTexture(ART .. (isPressedIn and "Down" or "Up"))
  end
  button.coin:SetPoint("CENTER", button, "CENTER", 0, isPressedIn and -COIN_DROP or 0)
  button.goldFrame:SetShown(isOpen) -- pressed in alone is hard to see at this size
end

-- Call this only while the files load, when the window is closed. The game's controller navigation looks for the
-- buttons of an open window anew when a frame is created in it, which is refused in a fight.
local function createButton(window)
  local button = CreateFrame("Button", nil, window)
  button:SetSize(SIZE, SIZE)
  button:SetPoint("TOPRIGHT", window, "TOPRIGHT", -FROM_RIGHT, 0) -- not at the X, which can be hidden
  button:SetHitRectInsets(-CLICK_OVERHANG, -CLICK_OVERHANG, -CLICK_OVERHANG, -CLICK_OVERHANG)
  button:SetFrameLevel(window.CloseButton:GetFrameLevel() + 1)

  button.pieces = {}
  local left = 0
  for index, part in ipairs(PIECES) do
    local piece = button:CreateTexture(nil, "BACKGROUND")
    piece:SetTexCoord(part.from, part.to, 0, ART_BOTTOM)
    piece:SetSize(part.width, SIZE)
    piece:SetPoint("TOPLEFT", button, "TOPLEFT", left, 0)
    button.pieces[index] = piece
    left = left + part.width
  end
  button.coin = button:CreateTexture(nil, "ARTWORK")
  button.coin:SetAtlas("coin-gold")
  button.coin:SetSize(COIN_SIZE, COIN_SIZE)
  button.goldFrame = button:CreateTexture(nil, "OVERLAY")
  button.goldFrame:SetTexture("Interface\\Buttons\\CheckButtonHilight")
  button.goldFrame:SetBlendMode("ADD")
  button.goldFrame:SetAllPoints(button)

  -- The client shows this layer only while the player points at the button. The coin is in it twice, because the red
  -- light alone would make it look like copper.
  local light = button:CreateTexture(nil, "HIGHLIGHT")
  light:SetTexture(ART .. "Highlight")
  light:SetTexCoord(0, ART_RIGHT, 0, ART_BOTTOM)
  light:SetBlendMode("ADD")
  light:SetAllPoints(button)
  local coin = button:CreateTexture(nil, "HIGHLIGHT", nil, 1)
  coin:SetAtlas("coin-gold")
  coin:SetAllPoints(button.coin)
  local coinLight = button:CreateTexture(nil, "HIGHLIGHT", nil, 2)
  coinLight:SetAtlas("coin-gold")
  coinLight:SetBlendMode("ADD")
  coinLight:SetAlpha(COIN_LIGHT_ALPHA)
  coinLight:SetAllPoints(button.coin)

  button:SetScript("OnShow", function() drawButton(button) end)
  button:SetScript("OnMouseDown", function(_, mouseButton) drawButton(button, mouseButton == "LeftButton") end)
  button:SetScript("OnMouseUp", function() drawButton(button) end)
  button:SetScript("OnClick", function()
    ns.togglePriceRow()
    PlaySound(ns.priceRow:IsShown() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_QUIT)
    if GameTooltip:IsOwned(button) then
      button.UpdateTooltip() -- at once, because it says what the next click does
    end
  end)
  -- Below the title bar and left of the button, where it covers neither the X nor the price row.
  ns.addTooltip(button, function()
    GameTooltip:SetOwner(button, "ANCHOR_NONE")
    GameTooltip:SetPoint("TOPRIGHT", button, "BOTTOMLEFT", 0, -HINT_BELOW)
  end, function()
    GameTooltip_SetTitle(GameTooltip, SELL_PRICE)
    if ns.priceRow:IsShown() then
      GameTooltip_AddInstructionLine(GameTooltip, "<Click to hide>")
    else
      GameTooltip_AddNormalLine(GameTooltip, "The vendor price of the items in your bags.")
      GameTooltip_AddInstructionLine(GameTooltip, "<Click to show>")
    end
  end)

  -- The steps of a controller from slot to slot pass over the button. In a fight the game refuses this and writes that
  -- into the chat. After a /reload in a fight they stop at the button until the next login or /reload.
  if not C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat) then
    SmartNavigation_MarkFrameIgnored(button)
  end
  return button
end

-- The second one is always the backpack.
local buttons = { createButton(ContainerFrameCombinedBags), createButton(ContainerFrame1) }

local function drawAll()
  for _, button in ipairs(buttons) do
    drawButton(button)
  end
end
ns.priceRow:HookScript("OnShow", drawAll)
ns.priceRow:HookScript("OnHide", drawAll)

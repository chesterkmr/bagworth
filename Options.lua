-- The page Baggregate in the game's options: the settings with two previews, the questions of Reset Position and
-- Defaults, and the function that opens the page.
-- Shows what is saved and writes what the player chooses. What the settings do is in the files of the windows.

local addonName, ns = ...

-- Sizes in UI units. They are those of the game's own pages, so that this one looks like them.
local NAME_LEFT, NAME_TOP = 7, 22
local LINE_WIDTH, LINE_HEIGHT, LINE_TOP = 630, 1, 50
local DEFAULTS_WIDTH, DEFAULTS_RIGHT, DEFAULTS_TOP = 96, 36, 16
local BUTTON_HEIGHT = 22

local FIRST_TOP = 62 -- of the first heading
local HEADING_LEFT, HEADING_HEIGHT, GAP_ABOVE_HEADING = 17, 45, 16
local ROW_LEFT, ROW_WIDTH, ROW_HEIGHT, GAP_BETWEEN_ROWS = 10, 635, 26, 9
local STRIP_LEFT, STRIP_RIGHT, STRIP_ALPHA = -10, -5, 0.1

-- In a row, the first three from its left edge, the others from its middle
local LABEL_LEFT, INDENT, NOTE_LEFT = 37, 15, 276
local LABEL_RIGHT, HALF_RIGHT = -85, -80
local BOX_LEFT, LIST_LEFT, LIST_HIGHER, RESET_LEFT = -80, -48, 3, -40
local LIST_WIDTH, RESET_WIDTH = 220, 200
local TOOLTIP_X = -10 -- from the right end of the half with the label

local PREVIEW_LEFT, PREVIEW_WIDTH, PREVIEW_HEIGHT = 240, 281, 53
local SLOT_SIZE, GAP_BETWEEN_SLOTS = 37, 5
local OVERLAY_RAISE = 5 -- above the slot, as in the bags, so that the dark layer covers the sign too
local SAMPLE_PADDING = 14
local SAMPLE_AMOUNT = 42000

local ICONS = "Interface\\Icons\\"
local RARE = Enum.ItemQuality.Rare

-- The slots of the first preview, from the left. isCounted: whether the item belongs to the row pointed at.
-- sign: the kind for ns.drawSign.
local SLOTS = {
  { icon = "INV_Misc_Bone_Skull_02", quality = Enum.ItemQuality.Poor, isCounted = true, sign = "junk" },
  { icon = "INV_Misc_Note_02", quality = Enum.ItemQuality.Common, isCounted = false, sign = "quest" },
  { icon = "INV_Scroll_04", quality = Enum.ItemQuality.Common, isCounted = true, sign = "leftover" },
  { icon = "INV_Helmet_08", quality = Enum.ItemQuality.Uncommon, isCounted = true, sign = "armor" },
  { icon = "INV_Misc_Coin_02", quality = Enum.ItemQuality.Poor, isCounted = false, sign = "junk" },
  { icon = "INV_Misc_PocketWatch_01", quality = RARE, isCounted = true, sign = "other" },
}

-- What the two lists offer. word: what is saved, nil for the default, which saves nothing.
local LOOKS = {
  { text = "Glow" }, { word = "strong", text = "Strong glow" }, { word = "frame", text = "White frame" },
  { word = "dark", text = "Only darken the rest" }, { word = "off", text = OFF },
}
local TEXT_SIZES = {
  { text = "Same as the game" },
  { word = "small", text = ACCESSIBILITY_FONT_SIZE_SMALL_LABEL },
  { word = "medium", text = ACCESSIBILITY_FONT_SIZE_MEDIUM_LABEL },
  { word = "large", text = ACCESSIBILITY_FONT_SIZE_LARGE_LABEL },
  { word = "extraLarge", text = ACCESSIBILITY_FONT_SIZE_EXTRA_LARGE_LABEL },
  { word = "huge", text = ACCESSIBILITY_FONT_SIZE_HUGE_LABEL },
  { word = "gigantic", text = ACCESSIBILITY_FONT_SIZE_GIGANTIC_LABEL },
}

local RESET_QUESTION, DEFAULTS_QUESTION = "BAGGREGATE_RESET_POSITION", "BAGGREGATE_DEFAULTS"

-- The game gives the page its place and size when it shows it, and hides it for another one.
local page = CreateFrame("Frame")
page:Hide()

local drawers = {} -- each sets one part of the page to what is saved

-- Call this after everything that changes what the page shows. Does nothing while the page is not visible.
function ns.drawOptions()
  if not page:IsVisible() then return end
  for _, draw in ipairs(drawers) do
    draw()
  end
end

-- The parts of the page

local nextTop = FIRST_TOP

-- Takes room for a heading or a row below the one before. Returns where it begins, from the upper edge of the page.
local function takeRoom(height)
  local top = nextTop
  nextTop = top + height + GAP_BETWEEN_ROWS
  return top
end

local function addHeading(text)
  local heading = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  heading:SetPoint("TOPLEFT", page, "TOPLEFT", HEADING_LEFT, -takeRoom(HEADING_HEIGHT) - GAP_ABOVE_HEADING)
  heading:SetText(text)
end

-- Returns a row that has only its label.
local function addRow(name, height, font, labelLeft)
  local row = CreateFrame("Frame", nil, page)
  row:SetSize(ROW_WIDTH, height)
  row:SetPoint("TOPLEFT", page, "TOPLEFT", ROW_LEFT, -takeRoom(height))
  local label = row:CreateFontString(nil, "OVERLAY", font)
  label:SetPoint("LEFT", row, "LEFT", labelLeft, 0)
  label:SetPoint("RIGHT", row, "CENTER", LABEL_RIGHT, 0)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(false)
  label:SetText(name)
  return row
end

-- Lights the row up and shows its tooltip while the player points at this part of it. Not ns.addTooltip: the pages of
-- the options have a tooltip of their own.
local function addTooltip(row, part)
  local function leave()
    row.strip:Hide()
    SettingsTooltip:Hide()
  end
  part:HookScript("OnEnter", function()
    row.strip:Show()
    SettingsTooltip:SetOwner(row.half, "ANCHOR_RIGHT", TOOLTIP_X, 0)
    row.explain()
    SettingsTooltip:Show()
  end)
  part:HookScript("OnLeave", leave)
  part:HookScript("OnHide", leave)
end

-- Returns the row of a setting, with its left half, which takes the mouse, in the field half.
-- explanation: for the tooltip, a text or a function that returns it.
local function addSetting(name, explanation)
  local row = addRow(name, ROW_HEIGHT, "GameFontNormal", LABEL_LEFT)
  row.strip = row:CreateTexture(nil, "BACKGROUND")
  row.strip:SetColorTexture(1, 1, 1, STRIP_ALPHA)
  row.strip:SetPoint("TOPLEFT", row, "TOPLEFT", STRIP_LEFT, 0)
  row.strip:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", STRIP_RIGHT, 0)
  row.strip:Hide()

  row.half = CreateFrame("Frame", nil, row)
  row.half:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.half:SetPoint("BOTTOMRIGHT", row, "BOTTOM", HALF_RIGHT, 0)
  row.half:EnableMouse(true)
  function row.explain()
    Settings.InitTooltip(name, explanation)
  end
  addTooltip(row, row.half)
  return row
end

-- A setting with a box to tick.
-- read: returns whether it is on, and the note beside the box, nil for none.
-- write: gets whether it is on from now on.
local function addSwitch(name, explanation, read, write)
  local row = addSetting(name, explanation)
  local box = CreateFrame("CheckButton", nil, row, "SettingsCheckboxTemplate")
  box:SetPoint("LEFT", row, "CENTER", BOX_LEFT, 0)
  -- The template lights the row up and shows the tooltip by itself. It makes no sound.
  box:SetCustomTooltipAnchoring(row.half, "ANCHOR_RIGHT", TOOLTIP_X, 0)
  box:SetTooltipFunc(row.explain)
  box:HookScript("OnHide", box.OnLeave)
  box:SetScript("OnClick", function()
    local isOn = box:GetChecked()
    PlaySound(isOn and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
    write(isOn)
    ns.drawOptions()
  end)
  row.half:SetScript("OnMouseUp", function() box:Click() end)

  local note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("LEFT", row, "LEFT", NOTE_LEFT, 0)
  note:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  note:SetJustifyH("LEFT")

  table.insert(drawers, function()
    local isOn, text = read()
    box:SetChecked(isOn)
    note:SetText(text or "")
  end)
end

-- A setting with a list and an arrow on each side of it.
-- choices: LOOKS or TEXT_SIZES. read: returns the saved word. write: gets the word of the new choice.
local function addList(name, explanation, choices, read, write)
  local row = addSetting(name, explanation)
  local list = CreateFrame("Frame", nil, row, "SettingsDropdownWithButtonsTemplate")
  list:SetPoint("LEFT", row, "CENTER", LIST_LEFT, LIST_HIGHER)
  list.Dropdown:SetWidth(LIST_WIDTH)
  addTooltip(row, list.Dropdown)

  local function isChosen(choice)
    return choice.word == read()
  end
  -- Returns nothing, so that the list closes.
  local function choose(choice)
    write(choice.word)
    ns.drawOptions()
  end
  -- Only here, because the list asks at once what is chosen, and nothing is saved yet while the files load.
  page:HookScript("OnShow", function()
    list.Dropdown:SetupMenu(function(_, menu)
      for _, choice in ipairs(choices) do
        menu:CreateHighlightRadio(choice.text, isChosen, choose, choice)
      end
    end)
  end)
  -- Without this the arrows would stay as they were after a click on one of them: the template then changes only the
  -- text of the list.
  table.insert(drawers, function() list.Dropdown:SignalUpdate() end)
end

-- Returns the box for the preview of the setting above.
local function addPreview()
  local row = addRow(PREVIEW, PREVIEW_HEIGHT, "GameFontNormalSmall", LABEL_LEFT + INDENT)
  local box = CreateFrame("Frame", nil, row, "TooltipBackdropTemplate")
  box:SetSize(PREVIEW_WIDTH, PREVIEW_HEIGHT)
  box:SetPoint("TOPLEFT", row, "TOPLEFT", PREVIEW_LEFT, 0)
  return box
end

-- Six slots of a bag, as they look while the player points at a row of the bag panel.
local function addSlots(box)
  for index, sample in ipairs(SLOTS) do
    local slot = CreateFrame("Frame", nil, box)
    slot:SetSize(SLOT_SIZE, SLOT_SIZE)
    slot:SetPoint("CENTER", box, "CENTER", (index - (#SLOTS + 1) / 2) * (SLOT_SIZE + GAP_BETWEEN_SLOTS), 0)
    local background = slot:CreateTexture(nil, "BACKGROUND")
    background:SetAtlas("bags-item-slot64")
    background:SetAllPoints(slot)
    local icon = slot:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICONS .. sample.icon)
    icon:SetAllPoints(slot)
    local border = slot:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Common\\WhiteIconFrame")
    border:SetAllPoints(slot)
    local overlay = ns.createOverlay(slot)
    overlay:SetAllPoints(slot)
    local sign = ns.createSign(slot)

    table.insert(drawers, function()
      -- As the game colors its bags: gray for Common, and none for Poor.
      local color = ColorManager.GetColorDataForBagItemQuality(sample.quality)
      border:SetShown(color ~= nil)
      if color then
        border:SetVertexColor(color.r, color.g, color.b)
      end
      ns.drawOverlay(overlay, sample.quality, sample.isCounted)
      -- The levels each time, because the game gives the page a new parent whenever it shows it.
      ns.placeSign(sign, slot)
      overlay:SetFrameLevel(slot:GetFrameLevel() + OVERLAY_RAISE)
      ns.drawSign(sign, sample.sign, sample.quality, false)
      sign:SetShown(ns.areSignsOn()) -- ns.drawSign shows it in any case
    end)
  end
end

-- One row of the bag panel. Its fonts are those of our windows, so it follows the Text Size by itself.
local function addSample(box)
  local row = ns.createRow({ content = box }, ITEM_QUALITY3_DESC, { "amount" })
  local inset = SAMPLE_PADDING - ns.sizes.ROW_OVERHANG
  row:SetPoint("TOPLEFT", box, "TOPLEFT", inset, 0)
  row:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -inset, 0)
  row.icon:SetTexture(ICONS .. "INV_Misc_PocketWatch_01")
  table.insert(drawers, function()
    local color = ColorManager.GetColorDataForItemQuality(RARE)
    row.border:SetVertexColor(color.r, color.g, color.b)
    row.amount:SetText(GetMoneyString(SAMPLE_AMOUNT, true)) -- letters in colorblind mode
  end)
end

-- The questions. The game's own box, as for deleting a session. Without fullScreenCover: that takes the mouse and the
-- keys of the whole screen, so in a fight the player would stand still. OnAccept returns nothing, because a returned
-- value would keep the box open.

StaticPopupDialogs[RESET_QUESTION] = {
  text = "Reset the window positions?\n\n"
    .. "The places you chose for the bag panel, the trackers and both histories are lost.",
  button1 = RESET,
  button2 = CANCEL,
  OnAccept = function()
    ns.resetPlaces()
    ns.drawOptions()
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
}

-- The game calls this for "All Settings" on any of its pages, so this one may not be visible. It has asked by then.
function page.OnDefault()
  BaggregateDB.opensWithBags, BaggregateDB.highlight, BaggregateDB.textSize = nil, nil, nil
  ns.applyTextSize()
  ns.switchSigns(true)
  ns.switchTracker(true)
  ns.switchXP(true)
  ns.drawOptions()
end

StaticPopupDialogs[DEFAULTS_QUESTION] = {
  text = "Reset the settings on this page?\n\nThe tracker switches are reset for this character only. "
    .. "Filter, window positions, sessions and both histories stay.",
  button1 = RESET,
  button2 = CANCEL,
  OnAccept = function() page.OnDefault() end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
}

-- Never leaves more than one question of the page open.
local function ask(question, other)
  StaticPopup_Hide(other)
  StaticPopup_Show(question)
end

-- The page from top to bottom

local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
title:SetPoint("TOPLEFT", page, "TOPLEFT", NAME_LEFT, -NAME_TOP)
title:SetText(addonName)

-- Ours, because the game hides its own on such a page.
local defaultsButton = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
defaultsButton:SetSize(DEFAULTS_WIDTH, BUTTON_HEIGHT)
defaultsButton:SetPoint("TOPRIGHT", page, "TOPRIGHT", -DEFAULTS_RIGHT, -DEFAULTS_TOP)
defaultsButton:SetText(SETTINGS_DEFAULTS)
defaultsButton:SetScript("OnClick", function() ask(DEFAULTS_QUESTION, RESET_QUESTION) end)
defaultsButton:HookScript("OnEnter", function()
  SettingsTooltip:SetOwner(defaultsButton, "ANCHOR_BOTTOM")
  Settings.InitTooltip(SETTINGS_DEFAULTS, "Sets everything on this page back to how it was at first.")
  SettingsTooltip:Show()
end)
defaultsButton:HookScript("OnLeave", function() SettingsTooltip:Hide() end) -- when the page hides, its rows do this

local line = page:CreateTexture(nil, "ARTWORK")
line:SetAtlas("Options_HorizontalDivider")
line:SetSize(LINE_WIDTH, LINE_HEIGHT)
line:SetPoint("TOP", page, "TOP", 0, -LINE_TOP)

addHeading("Bags and Bag Panel")
addSwitch("Open with the bags",
  "The bag panel opens and closes together with your bags. When this is off, open it with the coin at the top of "
    .. "your backpack or with /baggregate.",
  function() return BaggregateDB.opensWithBags ~= false end,
  function(isOn)
    if isOn then
      BaggregateDB.opensWithBags = nil
    else
      BaggregateDB.opensWithBags = false
    end
  end)
addSwitch("Item signs",
  function()
    return "Shows in your bags what each item is. The ring has the color of its quality.\n" .. ns.getSignLegend()
  end,
  ns.areSignsOn, ns.switchSigns)
addList("Item highlight",
  "How the items of one quality stand out in your bags while you point at its row on the bag panel.",
  LOOKS, ns.getHighlight, function(word) BaggregateDB.highlight = word end)
addSlots(addPreview())

-- Returns what the player would not see otherwise about a tracker, nil for nothing.
-- status: from ns.getGoldStatus or ns.getXPStatus
local function getNote(status)
  if status.isOff then
    return status.hasSession and "Your session is paused and kept, and so is the history." or "The history is kept."
  end
  -- At the highest level an XP session has stopped by itself, and Resume does nothing.
  return status.isPaused and not status.isHighest and "Your session is paused." or nil
end

addHeading("Trackers of This Character")
addSwitch("Gold tracker",
  "Counts the gold you farm. When this is off, nothing is counted, and its button, its window, its history and its "
    .. "part of the minimap entry are gone. A running session is paused and kept.",
  function()
    local status = ns.getGoldStatus()
    return not status.isOff, getNote(status)
  end,
  ns.switchTracker)
addSwitch("XP tracker",
  "Counts the XP you gain. When this is off, nothing is counted, and its button, its window, its history and its "
    .. "part of the minimap entry are gone. A running session is paused and kept.",
  function()
    local status = ns.getXPStatus()
    return not status.isOff, getNote(status)
  end,
  ns.switchXP)

addHeading("All Windows")
addList(HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE,
  ("For the bag panel, the trackers and both histories. The game's own setting is %s under %s."):format(
    ACCESSIBILITY_FONT_SIZE_LABEL, ACCESSIBILITY_LABEL),
  TEXT_SIZES, ns.getTextSize,
  function(word)
    BaggregateDB.textSize = word
    ns.applyTextSize()
  end)
addSample(addPreview())

local places = addSetting("Window positions", function()
  return ns.hasMovedWindow()
    and "Moves the bag panel and this character's trackers and histories back to where they stood at first."
    or "You have not moved any window."
end)
local resetButton = CreateFrame("Button", nil, places, "UIPanelButtonTemplate")
resetButton:SetSize(RESET_WIDTH, BUTTON_HEIGHT)
resetButton:SetPoint("LEFT", places, "CENTER", RESET_LEFT, 0)
resetButton:SetText(RESET_POSITION)
resetButton:SetMotionScriptsWhileDisabled(true) -- so that its tooltip can say why it is gray
resetButton:SetScript("OnClick", function() ask(RESET_QUESTION, DEFAULTS_QUESTION) end)
addTooltip(places, resetButton)

local function drawResetButton()
  resetButton:SetEnabled(ns.hasMovedWindow())
end
table.insert(drawers, drawResetButton)
-- The player can drag a window while the page is open, and nothing tells the page.
places.half:HookScript("OnEnter", drawResetButton)
resetButton:HookScript("OnEnter", drawResetButton)

-- Opening, closing, and what changes in the game meanwhile

page:SetScript("OnEvent", ns.drawOptions)
page:HookScript("OnShow", function()
  EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", ns.drawOptions, page)
  CVarCallbackRegistry:RegisterCallback("colorblindMode", ns.drawOptions, page)
  -- For the note about a paused XP session: behind a closed window, XP.lua does not hear of the highest level.
  page:RegisterEvent("PLAYER_LEVEL_CHANGED")
  ns.drawOptions()
end)
page:HookScript("OnHide", function()
  EventRegistry:UnregisterCallback("ColorManager.OnColorDataUpdated", page)
  CVarCallbackRegistry:UnregisterCallback("colorblindMode", page)
  page:UnregisterEvent("PLAYER_LEVEL_CHANGED")
  StaticPopup_Hide(RESET_QUESTION)
  StaticPopup_Hide(DEFAULTS_QUESTION)
end)

-- Never the page with a list that the game offers: lists of addons break the search of the options on Forever.
local category = Settings.RegisterCanvasLayoutCategory(page, addonName)
Settings.RegisterAddOnCategory(category)

-- In a fight the game blocks this for addons, so the chat says it instead. Returns nothing, so that the menu of Filter
-- closes.
function ns.openOptions()
  if InCombatLockdown() then
    ChatFrameUtil.DisplaySystemMessageInPrimary("Baggregate: " .. ERR_NOT_IN_COMBAT)
  else
    Settings.OpenToCategory(category:GetID())
  end
end

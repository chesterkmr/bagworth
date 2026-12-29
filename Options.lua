-- Our three pages in the game's options, Baggregate and below it Price Row and Gathering: the settings with their
-- previews, the questions of Reset Position and of all Defaults, and the functions that open the first two pages.
-- Shows what is saved and writes what the player chooses. What the settings do is in the files of the windows.

local addonName, ns = ...

-- Sizes in UI units. They are those of the game's own pages, so that ours look like them.
local NAME_LEFT, NAME_TOP = 7, 22
local LINE_WIDTH, LINE_HEIGHT, LINE_TOP = 630, 1, 50
local DEFAULTS_WIDTH, DEFAULTS_RIGHT, DEFAULTS_TOP = 96, 36, 16
local BUTTON_HEIGHT = 22

local FIRST_TOP = 62 -- of what stands first below the line
local HEADING_LEFT, HEADING_HEIGHT, GAP_ABOVE_HEADING = 17, 45, 16
local ROW_LEFT, ROW_WIDTH, ROW_HEIGHT, GAP_BETWEEN_ROWS = 10, 635, 26, 9
local STRIP_LEFT, STRIP_RIGHT, STRIP_ALPHA = -10, -5, 0.1

-- In a row, the first three from its left edge, the others from its middle
local LABEL_LEFT, INDENT, NOTE_LEFT = 37, 15, 276
local LABEL_RIGHT, HALF_RIGHT = -85, -80
local BOX_LEFT, LIST_LEFT, LIST_HIGHER, BUTTON_LEFT = -80, -48, 3, -40
local LIST_WIDTH, BUTTON_WIDTH = 220, 200
local TOOLTIP_X = -10 -- from the right end of the half with the label

local PREVIEW_LEFT, PREVIEW_WIDTH, PREVIEW_HEIGHT = 240, 281, 53
local SLOT_SIZE, GAP_BETWEEN_SLOTS = 37, 5
local SAMPLE_PADDING = 14
local SAMPLE_AMOUNT = 42000

local WIDE_BOX_LEFT, WIDE_BOX_WIDTH = 17, 630 -- of a preview that stands first on its page

-- On the page of the price row
local ROW_BOX_HEIGHT = 84
local MAX_ROW_HEIGHT = 80 -- with its plate. A higher row gets smaller, so that it fits into its box
local SIGNS_LEFT, SIGN_COLUMN_WIDTH, SIGN_LINE_HEIGHT = 47, 208, 29
local SIGNS_IN_COLUMN = 7
local SIGN_LEFT, SIGN_SCALE = 34, 21 / 24 -- from its box. In the row a sign is 24 wide, and here 21
local SIGN_NAME_LEFT, SIGN_NAME_WIDTH = 61, 143 -- from the box too

-- In the preview of the page Gathering, from the upper left corner of its box. Those of texts are their left end and
-- their middle. The beam has the left half, and the radar the right one.
local BEAM_BOX_HEIGHT = 150
local FULL_BEAM_X, FULL_BEAM_Y = 62, 142 -- of its foot
local FULL_TEXT_X, BEAM_HEAD_Y, BEAM_LINE_Y, BEAM_LINE_HEIGHT = 128, 62, 80, 14
local RAYS_X, RAYS_TEXT_X, RAYS_Y = 172, 188, 134
local RADAR_SIGN_X, RADAR_TEXT_X, RADAR_HEAD_Y, RADAR_SIGN_SIZE = 362, 384, 28, 0.72 -- the last of that on the radar

-- The squares for the color of the beam: where the first one stands in its row, what answers to a click, and the
-- square in that, whose edge and whose thin black line lie in each other
local SQUARES_LEFT, SQUARE_AREA, SQUARE_WIDTH, LINE_IN_SQUARE, COLOR_IN_SQUARE = 238, 28, 24, 20, 18
local PLUS_LENGTH, PLUS_WIDTH = 8, 2 -- in the last one
local COLOR_NOTE_LEFT = 418

local ICONS = "Interface\\Icons\\"

-- The slots of the first preview, from the left. isCounted: whether the item belongs to what is pointed at.
-- sign, mark: the kind and the mark for ns.drawSign.
local SLOTS = {
  { icon = "INV_Misc_Bone_Skull_02", quality = Enum.ItemQuality.Poor, isCounted = true, sign = "junk" },
  { icon = "INV_Misc_Note_02", quality = Enum.ItemQuality.Common, isCounted = false, sign = "quest" },
  { icon = "INV_Scroll_04", quality = Enum.ItemQuality.Common, isCounted = true, sign = "leftover" },
  { icon = "INV_Helmet_08", quality = Enum.ItemQuality.Uncommon, isCounted = true, sign = "armor", mark = "boe" },
  { icon = "INV_Misc_Coin_02", quality = Enum.ItemQuality.Poor, isCounted = false, sign = "junk" },
  { icon = "INV_Sword_27", quality = Enum.ItemQuality.Rare, isCounted = true, sign = "weapon", mark = "bound" },
}

-- What the lists offer. value: what the setting is then, nil for a default that saves nothing.
local LOOKS = {
  { text = "Glow" }, { value = "strong", text = "Strong glow" }, { value = "frame", text = "White frame" },
  { value = "dark", text = "Only darken the rest" }, { value = "off", text = OFF },
}
local TEXT_SIZES = {
  { text = "Same as the game" },
  { value = "small", text = ACCESSIBILITY_FONT_SIZE_SMALL_LABEL },
  { value = "medium", text = ACCESSIBILITY_FONT_SIZE_MEDIUM_LABEL },
  { value = "large", text = ACCESSIBILITY_FONT_SIZE_LARGE_LABEL },
  { value = "extraLarge", text = ACCESSIBILITY_FONT_SIZE_EXTRA_LARGE_LABEL },
  { value = "huge", text = ACCESSIBILITY_FONT_SIZE_HUGE_LABEL },
  { value = "gigantic", text = ACCESSIBILITY_FONT_SIZE_GIGANTIC_LABEL },
}
local ROW_SIZES = {}
for index, size in ipairs(ns.ROW_SIZES) do
  ROW_SIZES[index] = { value = size, text = PERCENTAGE_STRING:format(size) }
end

local RESET_QUESTION = "BAGGREGATE_RESET_POSITION"

local pages = {} -- all, from createPage

-- Call this after everything that changes what the pages show. Does nothing while none of them is visible.
function ns.drawOptions()
  for _, page in ipairs(pages) do
    if page:IsVisible() then
      for _, draw in ipairs(page.drawers) do
        draw()
      end
    end
  end
end

-- The questions. The game's own box, as for deleting a session.

local questions = {} -- the names of all in StaticPopupDialogs

-- accept: what the button Reset does. Returns nothing, because a returned value would keep the box open.
local function addQuestion(name, text, accept)
  table.insert(questions, name)
  -- Without fullScreenCover: that takes the mouse and the keys of the whole screen, so in a fight the player would
  -- stand still.
  StaticPopupDialogs[name] = {
    text = text,
    button1 = RESET,
    button2 = CANCEL,
    OnAccept = accept,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
  }
end

-- question: the only one that may stay open, nil for none
local function hideQuestions(question)
  for _, name in ipairs(questions) do
    if name ~= question then
      StaticPopup_Hide(name)
    end
  end
end

-- Never leaves more than one question open.
local function ask(question)
  hideQuestions(question)
  StaticPopup_Show(question)
end

-- The parts of a page

-- Returns an empty page with its name, the button Defaults and the line below them. Its fields: drawers, functions
-- that each set one part of the page to what is saved, and nextTop, where the next part begins.
-- question: a name for the one that Defaults asks. text: what it says about what goes back and what stays
-- reset: puts back everything that the page sets, and nothing else
local function createPage(name, question, text, reset)
  -- The game gives the page its place and size when it shows it, and hides it for another one.
  local page = CreateFrame("Frame")
  page:Hide()
  page.drawers, page.nextTop = {}, FIRST_TOP
  table.insert(pages, page)

  -- The game calls this for "All Settings" on any of its pages, so this one may not be visible. It has asked by then.
  function page.OnDefault()
    reset()
    ns.drawOptions()
  end
  addQuestion(question, "Reset the settings on this page?\n\n" .. text, page.OnDefault)

  local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
  title:SetPoint("TOPLEFT", page, "TOPLEFT", NAME_LEFT, -NAME_TOP)
  title:SetText(name)

  -- Ours, because the game hides its own on such a page.
  local defaultsButton = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  defaultsButton:SetSize(DEFAULTS_WIDTH, BUTTON_HEIGHT)
  defaultsButton:SetPoint("TOPRIGHT", page, "TOPRIGHT", -DEFAULTS_RIGHT, -DEFAULTS_TOP)
  defaultsButton:SetText(SETTINGS_DEFAULTS)
  defaultsButton:SetScript("OnClick", function() ask(question) end)
  defaultsButton:HookScript("OnEnter", function()
    SettingsTooltip:SetOwner(defaultsButton, "ANCHOR_BOTTOM")
    Settings.InitTooltip(SETTINGS_DEFAULTS, "Resets the settings on this page to their defaults.")
    SettingsTooltip:Show()
  end)
  defaultsButton:HookScript("OnLeave", function() SettingsTooltip:Hide() end) -- when the page hides, its rows do this

  local line = page:CreateTexture(nil, "ARTWORK")
  line:SetAtlas("Options_HorizontalDivider")
  line:SetSize(LINE_WIDTH, LINE_HEIGHT)
  line:SetPoint("TOP", page, "TOP", 0, -LINE_TOP)

  page:HookScript("OnShow", function()
    EventRegistry:RegisterCallback("ColorManager.OnColorDataUpdated", ns.drawOptions, page)
    CVarCallbackRegistry:RegisterCallback("colorblindMode", ns.drawOptions, page)
    EventRegistry:RegisterCallback("Baggregate.TextSize", ns.drawOptions, page)
  end)
  page:HookScript("OnHide", function()
    EventRegistry:UnregisterCallback("ColorManager.OnColorDataUpdated", page)
    CVarCallbackRegistry:UnregisterCallback("colorblindMode", page)
    EventRegistry:UnregisterCallback("Baggregate.TextSize", page)
    hideQuestions()
  end)
  return page
end

-- Takes room for the next part of the page. Returns where it begins, from the upper edge of the page.
local function takeRoom(page, height)
  local top = page.nextTop
  page.nextTop = top + height + GAP_BETWEEN_ROWS
  return top
end

local function addHeading(page, text)
  local heading = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  heading:SetPoint("TOPLEFT", page, "TOPLEFT", HEADING_LEFT, -takeRoom(page, HEADING_HEIGHT) - GAP_ABOVE_HEADING)
  heading:SetText(text)
end

-- Returns a row that has only its label, in the field label.
-- isChild: true if it belongs to the row above. Then its label is smaller and stands further to the right, as on the
-- pages of the game.
local function addRow(page, name, height, isChild)
  local row = CreateFrame("Frame", nil, page)
  row:SetSize(ROW_WIDTH, height)
  row:SetPoint("TOPLEFT", page, "TOPLEFT", ROW_LEFT, -takeRoom(page, height))
  local label = row:CreateFontString(nil, "OVERLAY", isChild and "GameFontNormalSmall" or "GameFontNormal")
  label:SetPoint("LEFT", row, "LEFT", isChild and LABEL_LEFT + INDENT or LABEL_LEFT, 0)
  label:SetPoint("RIGHT", row, "CENTER", LABEL_RIGHT, 0)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(false)
  label:SetText(name)
  row.label = label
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
-- explanation: for the tooltip, a text or a function that returns it. isChild: as for addRow
local function addSetting(page, name, explanation, isChild)
  local row = addRow(page, name, ROW_HEIGHT, isChild)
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

-- Returns a box to tick. The template makes no sound.
-- write: gets whether it is ticked from now on.
local function createBox(parent, write)
  local box = CreateFrame("CheckButton", nil, parent, "SettingsCheckboxTemplate")
  box:SetScript("OnClick", function()
    local isOn = box:GetChecked()
    PlaySound(isOn and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
    write(isOn)
    ns.drawOptions()
  end)
  return box
end

-- A setting with a box.
-- read: returns whether it is on, the note beside the box, nil for none, and true if the player cannot switch it now.
-- Then the row is gray, but the tick still shows whether it is on. write: as for createBox. isChild: as for addRow
local function addSwitch(page, name, explanation, read, write, isChild)
  local row = addSetting(page, name, explanation, isChild)
  local box = createBox(row, write)
  box:SetPoint("LEFT", row, "CENTER", BOX_LEFT, 0)
  -- The template lights the row up and shows the tooltip by itself, also while the box is disabled.
  box:SetCustomTooltipAnchoring(row.half, "ANCHOR_RIGHT", TOOLTIP_X, 0)
  box:SetTooltipFunc(row.explain)
  box:HookScript("OnHide", box.OnLeave)
  row.half:SetScript("OnMouseUp", function()
    if box:IsEnabled() then
      box:Click()
    end
  end)

  local note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("LEFT", row, "LEFT", NOTE_LEFT, 0)
  note:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  note:SetJustifyH("LEFT")

  table.insert(page.drawers, function()
    local isOn, text, isBlocked = read()
    local color = isBlocked and GRAY_FONT_COLOR or NORMAL_FONT_COLOR
    row.label:SetTextColor(color.r, color.g, color.b)
    box:SetEnabled(not isBlocked)
    box:DesaturateHierarchy(isBlocked and 1 or 0) -- the template brings a gray tick, but no gray box
    box:SetChecked(isOn)
    note:SetText(text or "")
  end)
end

-- A setting with a list and an arrow on each side of it.
-- choices: LOOKS, TEXT_SIZES or ROW_SIZES. read: returns the value that counts. write: gets that of the new choice.
local function addList(page, name, explanation, choices, read, write)
  local row = addSetting(page, name, explanation)
  local list = CreateFrame("Frame", nil, row, "SettingsDropdownWithButtonsTemplate")
  list:SetPoint("LEFT", row, "CENTER", LIST_LEFT, LIST_HIGHER)
  list.Dropdown:SetWidth(LIST_WIDTH)
  addTooltip(row, list.Dropdown)

  local function isChosen(choice)
    return choice.value == read()
  end
  -- Returns nothing, so that the list closes.
  local function choose(choice)
    write(choice.value)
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
  table.insert(page.drawers, function() list.Dropdown:SignalUpdate() end)
end

-- A row with a red button. word: what stands on it. click: what it does. Returns the row and the button.
local function addButton(page, name, explanation, word, click)
  local row = addSetting(page, name, explanation)
  local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
  button:SetPoint("LEFT", row, "CENTER", BUTTON_LEFT, 0)
  button:SetText(word)
  button:SetScript("OnClick", click)
  addTooltip(row, button)
  return row, button
end

-- Returns the box for a preview that stands first on its page.
local function addWideBox(page, height)
  local box = CreateFrame("Frame", nil, page, "TooltipBackdropTemplate")
  box:SetSize(WIDE_BOX_WIDTH, height)
  box:SetPoint("TOPLEFT", page, "TOPLEFT", WIDE_BOX_LEFT, -takeRoom(page, height))
  return box
end

-- Returns the box for the preview of the setting above.
local function addPreview(page)
  local row = addRow(page, PREVIEW, PREVIEW_HEIGHT, true)
  local box = CreateFrame("Frame", nil, row, "TooltipBackdropTemplate")
  box:SetSize(PREVIEW_WIDTH, PREVIEW_HEIGHT)
  box:SetPoint("TOPLEFT", row, "TOPLEFT", PREVIEW_LEFT, 0)
  return box
end

-- Six slots of a bag, as they look while the player points at a sign of the price row.
local function addSlots(page)
  local box = addPreview(page)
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

    table.insert(page.drawers, function()
      -- As the game colors its bags: gray for Common, and none for Poor.
      local color = ColorManager.GetColorDataForBagItemQuality(sample.quality)
      border:SetShown(color ~= nil)
      if color then
        border:SetVertexColor(color.r, color.g, color.b)
      end
      ns.drawOverlay(overlay, sample.quality, sample.isCounted)
      -- The levels each time, because the game gives the page a new parent whenever it shows it.
      ns.placeSign(sign, slot)
      overlay:SetFrameLevel(slot:GetFrameLevel() + ns.OVERLAY_RAISE)
      ns.drawSign(sign, sample.sign, sample.quality, false, sample.mark)
      sign:SetShown(ns.areSignsOn()) -- ns.drawSign shows it in any case
    end)
  end
end

-- The row "Items" of the gold tracker, made as in Tracker.lua. It has our fonts, so its letters follow the Text Size by
-- themselves.
local function addSample(page)
  local box = addPreview(page)
  local row = ns.createRow({ content = box }, ITEMS, { "amount" })
  local inset = SAMPLE_PADDING - ns.sizes.ROW_OVERHANG
  row:SetPoint("TOPLEFT", box, "TOPLEFT", inset, 0)
  row:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -inset, 0)
  row.icon:SetTexture(ICONS .. "Inv_misc_bag_08")
  row.border:SetVertexColor(ns.GRAY.r, ns.GRAY.g, ns.GRAY.b)
  table.insert(page.drawers, function()
    row.amount:SetText(GetMoneyString(SAMPLE_AMOUNT, true)) -- letters in colorblind mode
    ns.hangSum(row.amount, ns.scale(ns.sizes.ROW_TEXT), "RIGHT", row, "RIGHT", -ns.sizes.ROW_OVERHANG, 0)
  end)
end

-- What the switches for the addon TradeSkillMaster, TSM for short, have in common. Each page has one, with a choice of
-- its own.

local TSM_SWITCH = "Auction prices"

-- Why there are no prices from it now, by what ns.getTSMState returns
local TSM_NOTES = {
  notInstalled = "Needs the addon TradeSkillMaster, which is not installed.",
  switchedOff = "TradeSkillMaster is turned off in the game's addon list.",
  notLoaded = "TradeSkillMaster didn't load. The game's addon list says why.",
  noPrices = "TradeSkillMaster has no prices. They come from its desktop app.",
  failed = "TradeSkillMaster keeps failing. Type /reload to try again.",
}
-- Where the prices come from: beside the switch while it can be used, and always at the end of its explanation
local CREDIT_NOTE = ("%s (%s)"):format(ns.CREDIT[1], ns.CREDIT[2])
local CREDIT_BELOW = "\n\n" .. table.concat(ns.CREDIT, "\n")

-- isOn: what the player has chosen. Returns all that addSwitch wants from its read.
local function readTSMSwitch(isOn)
  local reason = TSM_NOTES[ns.getTSMState()] -- nil while it has prices
  return isOn, reason or CREDIT_NOTE, reason ~= nil
end

-- The page Baggregate from top to bottom

local mainPage = createPage(addonName, "BAGGREGATE_DEFAULTS",
  "The tracker settings are reset for this character only. Window positions, sessions, histories and loot lists are "
    .. "kept.",
  function()
    BaggregateDB.highlight, BaggregateDB.textSize = nil, nil
    ns.applyTextSize()
    ns.switchSigns(true)
    ns.switchTrackerTSM(true) -- before the tracker, so that one that opens has its size at once
    ns.switchTracker(true)
    ns.switchXP(true)
  end)

addList(mainPage, HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE,
  ('Sets the text size in the price row, the trackers, the histories and the loot list. "Same as the game" uses the '
    .. "game's %s setting under %s."):format(ACCESSIBILITY_FONT_SIZE_LABEL, ACCESSIBILITY_LABEL),
  TEXT_SIZES, ns.getTextSize,
  function(word)
    BaggregateDB.textSize = word
    ns.applyTextSize()
  end)
addSample(mainPage)

addQuestion(RESET_QUESTION,
  "Reset the window positions?\n\nThe price row, both trackers, both histories and the loot list go back to their "
    .. "default positions.",
  function()
    ns.resetPlaces()
    ns.drawOptions()
  end)
local places, resetButton = addButton(mainPage, "Window positions",
  function()
    return ns.hasMovedWindow()
      and "Moves the price row and this character's other windows back to their default positions."
      or "You haven't moved any windows."
  end,
  RESET_POSITION, function() ask(RESET_QUESTION) end)
resetButton:SetMotionScriptsWhileDisabled(true) -- so that its tooltip can say why it is gray

local function drawResetButton()
  resetButton:SetEnabled(ns.hasMovedWindow())
end
table.insert(mainPage.drawers, drawResetButton)
-- The player can drag a window while the page is open, and nothing tells the page.
places.half:HookScript("OnEnter", drawResetButton)
resetButton:HookScript("OnEnter", drawResetButton)

addHeading(mainPage, "Bags")
addButton(mainPage, "Price row",
  "Opens the settings for the price row, such as its size, signs and auction prices.",
  OPTIONS, function() ns.openRowOptions() end)
addSwitch(mainPage, "Item signs",
  function()
    return "Puts a small sign on each item in your bags. The picture shows its type and the ring its quality.\n"
      .. ns.getSignLegend()
  end,
  ns.areSignsOn, ns.switchSigns)
addList(mainPage, "Item highlight",
  "How items light up in your bags when you point at a sign in the price row.",
  LOOKS, ns.getHighlight, function(word) BaggregateDB.highlight = word end)
addSlots(mainPage)

-- Returns what the player would not see otherwise about a tracker, nil for nothing.
-- status: from ns.getGoldStatus or ns.getXPStatus
local function getNote(status)
  if status.isOff then
    return status.hasSession and "Your session is paused, and the history is kept." or "The history is kept."
  end
  -- At the highest level an XP session has stopped by itself, and Resume does nothing.
  return status.isPaused and not status.isHighest and "Your session is paused." or nil
end

addHeading(mainPage, "This Character's Trackers")
addSwitch(mainPage, "Gold tracker",
  "Shows how much gold you make per hour from loot. Turning it off pauses a running session and hides the tracker, its "
    .. "history and its loot list. Nothing is deleted.",
  function()
    local status = ns.getGoldStatus()
    return not status.isOff, getNote(status)
  end,
  ns.switchTracker)
addSwitch(mainPage, TSM_SWITCH,
  'Adds a second value, "Auction", to the gold tracker, its history and the loot list: the market value of your loot, '
    .. "before the auction house takes its cut.\n\n"
    .. "Soulbound and gray items, and items without an auction price, count at their vendor price. The best session in "
    .. "the history is still picked by vendor price."
    .. CREDIT_BELOW,
  function()
    if ns.getGoldStatus().isOff then
      return ns.isTrackerTSMOn(), nil, true -- without a note, because the row above says why
    end
    return readTSMSwitch(ns.isTrackerTSMOn())
  end,
  ns.switchTrackerTSM, true)
addSwitch(mainPage, "XP tracker",
  "Shows how much XP you make per hour. Turning it off pauses a running session and hides the tracker and its history. "
    .. "Nothing is deleted.",
  function()
    local status = ns.getXPStatus()
    return not status.isOff, getNote(status)
  end,
  ns.switchXP)

mainPage:SetScript("OnEvent", ns.drawOptions)
mainPage:HookScript("OnShow", function()
  -- For the note about a paused XP session: behind a closed window, XP.lua does not hear of the highest level.
  mainPage:RegisterEvent("PLAYER_LEVEL_CHANGED")
  ns.drawOptions()
end)
mainPage:HookScript("OnHide", function() mainPage:UnregisterEvent("PLAYER_LEVEL_CHANGED") end)

-- The page Price Row from top to bottom

local ROW_PAGE = "Price Row"
local rowPage = createPage(ROW_PAGE, "BAGGREGATE_ROW_DEFAULTS",
  'Size, signs, "Auction prices" and "Open with the bags" go back to their defaults.', ns.resetRowSettings)

local bagItems = {} -- the last list from the bags, for the preview

-- The price row with what is in the bags now, drawn by the same functions as the one above the bags.
local function addRowPreview()
  local box = addWideBox(rowPage, ROW_BOX_HEIGHT)
  local row = ns.createPriceRow(box)
  row:SetPoint("CENTER", box, "CENTER", 0, 0)

  table.insert(rowPage.drawers, function()
    local summary = ns.sumUpBags(bagItems)
    local plan, scale = ns.planFreeRow(row, ns.measurePriceRow(row, summary))
    row:SetScale(math.min(scale, MAX_ROW_HEIGHT / (plan.height + 2 * ns.ROW_PLATE_OVERHANG)))
    ns.arrangePriceRow(row, plan)
    ns.fillPriceRow(row, summary)
  end)
end

-- One box for each sign of the row: the types in two columns, the rarities in the third.
local function addSignBoxes()
  local top = takeRoom(rowPage, SIGNS_IN_COLUMN * SIGN_LINE_HEIGHT)
  local counts = { left = 0, right = 0 }
  for _, entry in ipairs(ns.rowSigns) do
    local key, count = entry.key, counts[entry.side]
    counts[entry.side] = count + 1
    local column = entry.side == "right" and 2 or math.floor(count / SIGNS_IN_COLUMN)

    local box = createBox(rowPage, function(isOn) ns.putInRow(key, isOn) end)
    box:SetPoint("TOPLEFT", rowPage, "TOPLEFT", SIGNS_LEFT + column * SIGN_COLUMN_WIDTH,
      -top - count % SIGNS_IN_COLUMN * SIGN_LINE_HEIGHT)
    -- No tooltip, because sign and name say it all. The template would also light up the whole page.
    box:SetScript("OnEnter", nil)
    box:SetScript("OnLeave", nil)
    -- A click on the sign or on the name counts as one on the box.
    box:SetHitRectInsets(0, box:GetWidth() - SIGN_NAME_LEFT - SIGN_NAME_WIDTH, 0, 0)

    local sign = ns.createRowSign(box)
    sign:SetScale(SIGN_SCALE)
    sign:SetPoint("LEFT", box, "LEFT", SIGN_LEFT / SIGN_SCALE, 0) -- counts in units of the sign
    local name = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetPoint("LEFT", box, "LEFT", SIGN_NAME_LEFT, 0)
    name:SetWidth(SIGN_NAME_WIDTH) -- a longer name goes on in a second line
    name:SetJustifyH("LEFT")
    name:SetText(ns.getLongSignName(key))

    table.insert(rowPage.drawers, function()
      box:SetChecked(ns.isInRow(key))
      ns.drawRowSign(sign, key, 1)
    end)
  end
end

addRowPreview()
addSwitch(rowPage, "Open with the bags",
  "Opens the price row when you open your bags. If this is off, click the coin at the top of your backpack or type "
    .. "/baggregate.",
  function() return BaggregateDB.opensWithBags ~= false end,
  function(isOn)
    if isOn then
      BaggregateDB.opensWithBags = nil
    else
      BaggregateDB.opensWithBags = false
    end
  end)
addList(rowPage, HUD_EDIT_MODE_SETTING_MINIMAP_SIZE,
  ("Changes the size of the whole price row. It never gets wider than your bags, so its signs may need more lines, and "
    .. "without room above the bags it can be smaller than you chose. To change only the text, use %s.")
    :format(HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE),
  ROW_SIZES, ns.getRowSize, ns.setRowSize)

addHeading(rowPage, "Prices in the Row")
addSwitch(rowPage, TSM_SWITCH,
  'Adds a second price, "Auction", to the price row: the market value of your items, before the auction house takes '
    .. "its cut.\n\n"
    .. '"Auction" leaves out soulbound and gray items, and items without an auction price. New prices count after you '
    .. "log in or type /reload."
    .. CREDIT_BELOW,
  function() return readTSMSwitch(ns.isTSMOn()) end,
  ns.switchTSM)

addHeading(rowPage, "Signs in the Row")
addSignBoxes()

rowPage:HookScript("OnShow", function()
  ns.startBagWatch(rowPage, function(items) -- runs at once too, so this also draws the page that has just opened
    bagItems = items
    ns.drawOptions()
  end)
end)
rowPage:HookScript("OnHide", function()
  ns.stopBagWatch(rowPage)
end)

-- The page Gathering

-- Each color as red, green, blue
local SQUARE_EDGES = { chosen = { 1, 1, 1 }, chosenGray = { 0.54, 0.54, 0.54 }, pointed = { 0.79, 0.73, 0.56 } }
local NO_COLOR, BLACK = { 0.094, 0.09, 0.078 }, { 0, 0, 0 } -- the first: of the last square until a color is picked

local function isPart(value) -- of a color
  return type(value) == "number" and not issecretvalue(value) and value >= 0 and value <= 1
end

-- Opens the game's palette for a color of the player's own. The game takes a click outside of it as Cancel, before
-- whatever was clicked hears of it. So nothing here has to end it.
local function pickBeamColor()
  local bringBack = ns.noteBeamColor()
  local function cancel()
    bringBack()
    ns.drawOptions()
  end
  local function take() -- comes for every color that is pointed out, for the first one too, and with "Okay"
    local isDone, red, green, blue = pcall(ColorPickerFrame.GetColorRGB, ColorPickerFrame)
    if isDone and isPart(red) and isPart(green) and isPart(blue) then
      ns.setBeamColor("own", red, green, blue)
      ns.drawOptions()
    end
  end
  local red, green, blue = ns.readBeamColor("own")
  if not red then red, green, blue = ns.readBeamColor(ns.getBeamColor()) end
  local isOpen = pcall(function()
    ColorPickerFrame:SetupColorPickerAndShow({ r = red, g = green, b = blue, hasOpacity = false, swatchFunc = take,
      cancelFunc = cancel })
  end)
  if not isOpen then cancel() end
end

-- Returns one of the squares, with draw, which gets whether it is the chosen one and whether all are gray.
-- color: from ns.BEAM_COLORS
local function createSquare(row, color)
  local square = CreateFrame("Button", nil, row)
  square:SetSize(SQUARE_AREA, ROW_HEIGHT)
  square:SetMotionScriptsWhileDisabled(true) -- so that its name can be read while it is gray

  local function addPart(layer, width, height)
    local part = square:CreateTexture(nil, layer)
    part:SetSize(width, height)
    part:SetPoint("CENTER", square, "CENTER", 0, 0)
    return part
  end
  local edge = addPart("BACKGROUND", SQUARE_WIDTH, SQUARE_WIDTH)
  addPart("BORDER", LINE_IN_SQUARE, LINE_IN_SQUARE):SetColorTexture(0, 0, 0)
  local inside = addPart("ARTWORK", COLOR_IN_SQUARE, COLOR_IN_SQUARE)
  local plus = color.key == "own" and { addPart("OVERLAY", PLUS_WIDTH, PLUS_LENGTH),
    addPart("OVERLAY", PLUS_LENGTH, PLUS_WIDTH) } or {}

  local isPointed, isChosen, isGray = false, false, false
  local function drawEdge()
    local tint = isChosen and (isGray and SQUARE_EDGES.chosenGray or SQUARE_EDGES.chosen)
      or isPointed and not isGray and SQUARE_EDGES.pointed or BLACK
    edge:SetColorTexture(unpack(tint))
  end
  function square.draw(isChosenNow, isGrayNow)
    isChosen, isGray = isChosenNow, isGrayNow
    square:SetEnabled(not isGray)
    drawEdge()
    local tint = { ns.readBeamColor(color.key) }
    local hasColor = tint[1] ~= nil
    if not hasColor then tint = NO_COLOR end
    local red, green, blue = unpack(tint)
    if isGray then red, green, blue = 0.21 + red * 0.1, 0.21 + green * 0.1, 0.21 + blue * 0.1 end
    inside:SetColorTexture(red, green, blue)
    for _, bar in ipairs(plus) do
      local brightness = hasColor and 0.1 or isGray and 0.54 or 0.91
      bar:SetColorTexture(brightness, brightness, brightness)
    end
  end

  square:SetScript("OnClick", function()
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    if color.key == "own" then return pickBeamColor() end
    ns.setBeamColor(color.key)
    ns.drawOptions()
  end)
  square:HookScript("OnEnter", function()
    isPointed = true
    drawEdge()
    row.strip:Show()
    SettingsTooltip:SetOwner(square, "ANCHOR_TOP")
    Settings.InitTooltip(color.name)
    SettingsTooltip:Show()
  end)
  local function leave()
    isPointed = false
    drawEdge()
    row.strip:Hide()
    SettingsTooltip:Hide()
  end
  square:HookScript("OnLeave", leave)
  square:HookScript("OnHide", leave)
  return square
end

-- A setting with a square for each color of the beam.
-- read: returns whether the player cannot choose now. Then the row is gray, but the chosen square still has its edge.
local function addColors(page, name, explanation, read)
  local row = addSetting(page, name, explanation, true)
  local squares = {}
  for index, color in ipairs(ns.BEAM_COLORS) do
    squares[index] = createSquare(row, color)
    squares[index]:SetPoint("TOPLEFT", row, "TOPLEFT", SQUARES_LEFT + (index - 1) * SQUARE_AREA, 0)
  end
  local note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("LEFT", row, "LEFT", COLOR_NOTE_LEFT, 0)
  note:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  note:SetJustifyH("LEFT")

  table.insert(page.drawers, function()
    local isGray, chosen = read(), ns.getBeamColor()
    local tint = isGray and GRAY_FONT_COLOR or NORMAL_FONT_COLOR
    row.label:SetTextColor(tint.r, tint.g, tint.b)
    for index, color in ipairs(ns.BEAM_COLORS) do squares[index].draw(color.key == chosen, isGray) end
    local _, _, _, isNearGray = ns.readBeamColor(chosen)
    note:SetText(isNearGray and not isGray and "Close to the gray of what is too hard." or "")
  end)
end

-- Its rows from top to bottom

local GATHERING_PAGE = "Gathering"
local gatheringPage = createPage(GATHERING_PAGE, "BAGGREGATE_GATHERING_DEFAULTS",
  "Beam, arrow and radar are turned off, and the beam is gold again. Your own color is forgotten. Your places are "
    .. "kept.",
  function()
    ns.switchNearBeam(false)
    ns.switchArrow(false)
    ns.switchRadar(false)
    ns.setBeamColor()
  end)

-- What the signs of the radar mean, from top to bottom
local RADAR_SIGNS = {
  { y = 50, hasRing = true, hasDot = true, text = "There now, at a known place" },
  { y = 75, hasRing = true, hasDot = false, text = "Nothing there now" },
  { y = 100, hasRing = false, hasDot = true, text = "There now, at a new place" },
}

-- What beam and radar look like and what it means. Nothing in it moves, and only the color of the beam changes.
local function addGatheringPreview()
  local box = addWideBox(gatheringPage, BEAM_BOX_HEIGHT)
  local beam, paintBeam = ns.createFullSample(box)
  beam:SetPoint("CENTER", box, "TOPLEFT", FULL_BEAM_X, -FULL_BEAM_Y)
  local rays, paintRays = ns.createRaysSample(box)
  rays:SetPoint("CENTER", box, "TOPLEFT", RAYS_X, -RAYS_Y)
  table.insert(gatheringPage.drawers, paintBeam)
  table.insert(gatheringPage.drawers, paintRays)

  local function addText(font, x, y, text)
    local fontString = box:CreateFontString(nil, "OVERLAY", font)
    fontString:SetPoint("LEFT", box, "TOPLEFT", x, -y)
    fontString:SetText(text)
  end
  addText("GameFontNormal", FULL_TEXT_X, BEAM_HEAD_Y, "The light beam")
  addText("GameFontHighlightSmall", FULL_TEXT_X, BEAM_LINE_Y, "On the herb or vein right by you,")
  addText("GameFontHighlightSmall", FULL_TEXT_X, BEAM_LINE_Y + BEAM_LINE_HEIGHT, "up to about 15 yards away.")
  addText("GameFontHighlightSmall", RAYS_TEXT_X, RAYS_Y,
    "With rays: it can give a rare find, such as an Arcane Crystal.")

  addText("GameFontNormal", RADAR_TEXT_X, RADAR_HEAD_Y, "On the radar")
  for _, sign in ipairs(RADAR_SIGNS) do
    local function addPart(create)
      local part = create(box)
      part:SetScale(RADAR_SIGN_SIZE)
      part:SetPoint("CENTER", box, "TOPLEFT", RADAR_SIGN_X / RADAR_SIGN_SIZE, -sign.y / RADAR_SIGN_SIZE)
    end
    if sign.hasRing then addPart(ns.createPlaceRing) end
    if sign.hasDot then addPart(ns.createDotSample) end
    addText("GameFontHighlightSmall", RADAR_TEXT_X, sign.y, sign.text)
  end
end

local NO_GAMEPAD = "Doesn't work with the interface for gamepads."
local AFTER_ERROR = "Stopped after an error. Type /reload to try again."

-- By what ns.getNearBeamState returns
local NEAR_BEAM_NOTES = {
  noSkill = "Needs Herbalism or Mining.",
  gamepad = NO_GAMEPAD,
  on = "The game's Interact Key is on too.",
  keyOff = "Off, because the Interact Key was turned off.",
}

-- By what ns.getRadarState returns. For the other two, "places" and "noPlaces", see getPlacesNote
local RADAR_NOTES = {
  noSkill = "Needs Herbalism, Mining or Fishing.",
  broken = AFTER_ERROR,
  gamepad = NO_GAMEPAD,
  denied = "Another addon keeps the minimap. Type /reload to try again.",
  foreign = "Waiting. Another addon is using the minimap.",
  notTracking = "Waiting for Find Herbs, Find Minerals or Find Fish.",
}

-- What the note beside "Radar" says of the places. count: how many of the player are remembered
local function getPlacesNote(count)
  local mateState = ns.getMateState()
  local note = count == 1 and "1 place remembered." or count .. " places remembered."
  if count == 0 then
    note = mateState and "No places of your own yet." or "No places yet. They come when you gather."
  end
  if not mateState then return note end
  if mateState == "failed" then return note .. " GatherMate2 can't be read." end
  local mateCount = #ns.getMatePlaces()
  return ("%s GatherMate2 has %s in this zone."):format(note, mateCount > 0 and mateCount or "none")
end

-- Whether the rows that belong to the beam are gray: while its switch is off or cannot be used
local function isWithoutBeam()
  return not ns.isNearBeamOn() or ns.getNearBeamState() == "noSkill"
end

addGatheringPreview()
addHeading(gatheringPage, "Herbs, Ore and Fish")
addSwitch(gatheringPage, "Herbs and ore nearby",
  "Puts a light beam on the herb or ore vein right by you, up to about 15 yards away. Only on one at a time: the one "
    .. "your Interact Key would use.\n\n"
    .. "While this is on, the game's Interact Key is on too and reaches further, for all your characters with "
    .. "Herbalism or Mining. Without a target, a healing spell can then land on a player near you instead of "
    .. "yourself.\n\n"
    .. "Turning this off brings your own settings back.",
  function()
    local state = ns.getNearBeamState()
    return ns.isNearBeamOn(), NEAR_BEAM_NOTES[state], state == "noSkill"
  end,
  ns.switchNearBeam)
addColors(gatheringPage, "Beam color",
  "Changes the color of the beam, its sign, its rays and its arrow. Gray light with a lock still means that your skill "
    .. "is too low.\n\n"
    .. "The last square opens a palette for a color of your own. One that is too dark is made lighter. "
    .. "Confirm it with Okay: a click outside cancels.",
  isWithoutBeam)
addSwitch(gatheringPage, "Arrow to the beam",
  "Helps when a beam has come and you don't see it. If the herb or vein is behind you, an arrow beside your character "
    .. "can say so. If it's beside the screen, the sign of the beam can stay at the edge.\n\n"
    .. "Where you have gathered before, or where the addon GatherMate2 knows a place, the arrow points toward it, "
    .. "until you are about 8 yards away. It doesn't point if two known places are close together. It goes after ten "
    .. "seconds or when you start gathering. Nothing points to what is too hard for you.",
  function()
    local isBlocked = isWithoutBeam()
    return ns.isArrowOn(), not isBlocked and ns.isArrowBroken() and AFTER_ERROR or nil, isBlocked
  end,
  ns.switchArrow, true)
addSwitch(gatheringPage, "Radar",
  "Shows the game's minimap large around your character while you track herbs, minerals or fish. Each dot is something "
    .. "that is there now. Up is where your character looks.\n\n"
    .. "Rings are places where you gathered before, up to 180 yards away. To remember a school of fish, point at it "
    .. "with your fishing pole in hand before you fish in it.\n\n"
    .. "If you have the addon GatherMate2, the places it knows in your zone get smaller rings.\n\n"
    .. "While the radar is open, your minimap is not in its corner, nor are its coordinates and the group finder's "
    .. "eye. The dots have no tooltips. It closes in fights, towns and dungeons.\n\n"
    .. "For a key, look for Baggregate under Keybindings, or type /baggregate radar.",
  function()
    local state, count = ns.getRadarState()
    return ns.isRadarOn(), RADAR_NOTES[state] or getPlacesNote(count), state == "noSkill"
  end,
  ns.switchRadar)

gatheringPage:SetScript("OnEvent", ns.drawOptions)
gatheringPage:HookScript("OnShow", function()
  gatheringPage:RegisterEvent("SKILL_LINES_CHANGED") -- the character learns or forgets a profession
  ns.drawOptions()
end)
gatheringPage:HookScript("OnHide", function() gatheringPage:UnregisterEvent("SKILL_LINES_CHANGED") end)

-- The ways to the pages

-- Never the page with a list that the game offers: lists of addons break the search of the options on Forever.
local mainCategory = Settings.RegisterCanvasLayoutCategory(mainPage, addonName)
local rowCategory = Settings.RegisterCanvasLayoutSubcategory(mainCategory, rowPage, ROW_PAGE)
Settings.RegisterCanvasLayoutSubcategory(mainCategory, gatheringPage, GATHERING_PAGE)
Settings.RegisterAddOnCategory(mainCategory)

-- In a fight the game blocks this for addons, so the chat says it instead. Returns nothing, so that the menu of the
-- gear closes.
local function open(category)
  if InCombatLockdown() then
    ChatFrameUtil.DisplaySystemMessageInPrimary("Baggregate: " .. ERR_NOT_IN_COMBAT)
  else
    Settings.OpenToCategory(category:GetID())
  end
end

function ns.openOptions() open(mainCategory) end

function ns.openRowOptions() open(rowCategory) end

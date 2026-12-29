-- Stand-ins for the frames, textures and texts that the addon creates itself, for the tests that load UI.lua.
-- They accept every call and remember what the tests look at. Also the game's shared tooltip and its timers, its boxes
-- for questions, the functions of the game that the addon hooks, the menu of a button without a template, the parts of
-- the game that only the button in the title bar of the bags, only the signs on the items, only the windows with a
-- list, only the XP window or only the options page needs, the quests of the character, the mouse on the rows of a
-- history, the names in them with their signs, where the player sees a sum with coins and how the client cuts a name,
-- the way of the character from zone to zone, the client's texts about loot and kills, and the addon TradeSkillMaster.
-- Also looks at every text that the addon draws, see checkText, finds what lies under the mouse, see newPointer, and
-- measures time and memory.
-- Not a test of its own.

local jit = require("jit")
local standIns = {}

-- For what belongs to the game. Stays empty itself, so that writing over a member is noticed too.
-- writable: [name] = true for names that may be written, and read while they are nil.
function standIns.strict(label, members, writable)
  writable = writable or {}
  return setmetatable({}, {
    __index = function(_, name)
      if members[name] == nil and not writable[name] then
        error(("the addon reads %s.%s, which this test does not know"):format(label, tostring(name)), 2)
      end
      return members[name]
    end,
    __newindex = function(_, name, value)
      if not writable[name] then
        error(("the addon sets %s.%s"):format(label, tostring(name)), 2)
      end
      members[name] = value
    end,
  })
end

-- Measuring. Both give the same answer however busy the computer is.

local function growStack(calls)
  return calls > 0 and 1 + growStack(calls - 1) or 0
end

-- Returns how many KB act leaves behind. Compiled code would count as memory too. And a collection makes the stack of
-- Lua smaller, which then grows again by about 1 KB, but not in every run. So it is large enough before the count.
function standIns.measureMemory(act)
  local isCompiling = jit.status()
  jit.off()
  jit.flush()
  collectgarbage("collect")
  collectgarbage("stop")
  growStack(200)
  local before = collectgarbage("count")
  act()
  local made = collectgarbage("count") - before
  collectgarbage("restart")
  if isCompiling then jit.on() end
  return made
end

-- Returns how many milliseconds act takes: the best of ten rounds, because whatever else runs can only make it slower.
-- runs: how often in a round. The clock may count only whole milliseconds, so a round should take several.
function standIns.measureTime(act, runs)
  local best = math.huge
  for _ = 1, 10 do
    local from = os.clock()
    for _ = 1, runs do act() end
    best = math.min(best, os.clock() - from)
  end
  return best * 1000 / runs
end

-- The only lines of the addon that may name TradeSkillMaster: where its prices come from, and why there are none.
-- Written out from the build-sheet.md of name-auction-prices and texts.md of plain-texts and never read from the addon.
local NAMES_TRADESKILLMASTER = {}
for _, line in ipairs({
  "Pricing data from TradeSkillMaster",
  "Pricing data from TradeSkillMaster (tradeskillmaster.com)", -- beside a switch
  "Needs the addon TradeSkillMaster, which is not installed.",
  "TradeSkillMaster is turned off in the game's addon list.",
  "TradeSkillMaster didn't load. The game's addon list says why.",
  "TradeSkillMaster has no prices. They come from its desktop app.",
  "TradeSkillMaster keeps failing. Type /reload to try again.",
}) do
  NAMES_TRADESKILLMASTER[line] = true
end

-- Every text that the addon draws comes through here: those of frames, buttons and the menu of the gear by SetText, and
-- those of a list in the options, of both tooltips and of the boxes for questions from their stand-ins. Stops the test
-- at one that says "TSM", or that names TradeSkillMaster in a line that is not in the list above.
function standIns.checkText(text)
  if type(text) ~= "string" then return end -- a frame can also get a number, or nil for no text
  if text:find("TSM", 1, true) then error('the player reads "TSM": ' .. text, 2) end
  if not text:find("TradeSkillMaster", 1, true) then return end
  for line in text:gmatch("[^\n]+") do
    if line:find("TradeSkillMaster", 1, true) and not NAMES_TRADESKILLMASTER[line] then
      error("the player reads the name TradeSkillMaster: " .. line, 2)
    end
  end
end

-- What Baggregate.toc tells the game. Returns { files, account, character, entry }: the Lua files in their order,
-- [name] = true for each table saved for the whole account and for each character, and in the fields click, enter and
-- leave the names of the functions for the entry at the minimap.
function standIns.readToc()
  local toc = { files = {}, account = {}, character = {}, entry = {} }
  local entryFields = {
    AddonCompartmentFunc = "click", AddonCompartmentFuncOnEnter = "enter", AddonCompartmentFuncOnLeave = "leave",
  }
  local saved = { SavedVariables = toc.account, SavedVariablesPerCharacter = toc.character }
  for line in io.lines("Baggregate.toc") do
    local field, names = line:match("^## (%a+): (.*)")
    if saved[field] then
      for name in names:gmatch("[%w_]+") do saved[field][name] = true end
    end
    if entryFields[field] then toc.entry[entryFields[field]] = names end
    local file = line:match("^%s*([^#%s].-)%s*$")
    if file and file:find("%.lua$") then table.insert(toc.files, file) end
  end
  return toc
end

-- What Bindings.xml tells the game, a list of { name, category, code }: the keys that the player can choose, the global
-- text that is the heading above each, and what it runs.
function standIns.readBindings()
  local file = assert(io.open("Bindings.xml"))
  local text = file:read("*a"):gsub("<!%-%-.-%-%->", "")
  file:close()
  local bindings = {}
  for name, category, code in text:gmatch('<Binding name="([%w_]+)" category="([%w_]+)">%s*(.-)%s*</Binding>') do
    table.insert(bindings, { name = name, category = category, code = code })
  end
  return bindings
end

-- The global names that the addon may set while its files load, for strict. toc: from readToc.
function standIns.newWritable(toc)
  local writable = { SLASH_BAGGREGATE1 = true }
  for _, name in pairs(toc.entry) do writable[name] = true end
  for _, binding in ipairs(standIns.readBindings()) do
    writable[binding.category], writable["BINDING_NAME_" .. binding.name] = true, true
    for name in binding.code:gmatch("([%w_]+)%(") do writable[name] = true end
  end
  return writable
end

-- Loads the files of the addon in their order, as the game does.
-- game: what newFrames got. toc: from readToc. leftOut: the file that the test does without, nil for none.
function standIns.loadFiles(game, toc, environment, ns, leftOut)
  game.isLoading = true
  for _, file in ipairs(toc.files) do
    if file ~= leftOut then setfenv(assert(loadfile(file)), environment)("Baggregate", ns) end
  end
  game.isLoading = false
end

-- Returns the window of the game that a frame of ours lies in, nil for none.
local function findGameWindow(frame)
  while frame and rawget(frame, "scripts") do frame = frame.parent end
  return frame
end

-- named: gets every frame that has a name, under that name. named.cursor is the picture of the cursor, nil for the
-- normal one.
-- Returns a list of everything created, the methods, to which a test can add its own, and CreateFrame.
function standIns.newFrames(named)
  local created, Own = {}, {}

  local function newOwn(parent)
    local object = setmetatable({ parent = parent, shown = true, scripts = {}, events = {} }, {
      __index = function(_, name)
        return Own[name] or name:find("^%u") and function() end or nil
      end,
    })
    table.insert(created, object)
    return object
  end

  for _, name in ipairs({ "CreateTexture", "CreateFontString", "CreateMaskTexture", "CreateAnimationGroup",
    "CreateAnimation", "GetStatusBarTexture" }) do
    Own[name] = newOwn
  end
  for _, name in ipairs({ "GetUnboundedStringWidth", "GetUnboundedStringWidthForText", "GetStringHeight" }) do
    Own[name] = function() return 1 end
  end
  -- A frame begins one level above its parent.
  function Own:GetFrameLevel()
    return self.level or (self.parent and self.parent:GetFrameLevel() or 0) + 1
  end
  function Own:SetScale(scale) self.scale = scale end
  function Own:GetScale() return self.scale or 1 end
  function Own:GetEffectiveScale()
    return (self.scale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1)
  end
  function Own:SetSize(width, height) self.width, self.height = width, height end
  function Own:SetScript(script, handler) self.scripts[script] = handler end
  function Own:GetScript(script) return self.scripts[script] end
  function Own:HookScript(script, handler)
    local original = self.scripts[script]
    self.scripts[script] = function(...)
      if original then original(...) end
      handler(...)
    end
  end
  function Own:RegisterEvent(event) self.events[event] = true end
  function Own:UnregisterEvent(event) self.events[event] = nil end
  function Own:EnableMouse() self.takesMouse, self.takesClicks = true, true end
  function Own:EnableMouseMotion() self.takesMouse = true end
  function Own:SetText(text)
    standIns.checkText(text)
    self.text = text
  end
  function Own:GetText() return self.text end
  function Own:SetEnabled(enabled) self.isDisabled = not enabled end
  function Own:IsEnabled() return not self.isDisabled end
  -- Takes the color off the art of the frame and of all in it, from 0 for none of it to 1 for all
  function Own:DesaturateHierarchy(desaturation)
    assert(type(desaturation) == "number", "DesaturateHierarchy needs a number")
    self.desaturation = desaturation
  end
  function Own:SetMotionScriptsWhileDisabled(hears) self.hearsWhileDisabled = hears end
  function Own:GetFontString() return self.Text end
  function Own:SetTexture(file) self.file = file end
  function Own:SetColorTexture(...) self.color = table.concat({ ... }, " ") end
  function Own:SetVertexColor(...) self.isTinted, self.tint = true, table.concat({ ... }, " ") end
  function Own:SetAllPoints(region) self.covers = region end
  -- The pictures of a button
  function Own:SetNormalTexture(file) self.art = file end
  function Own:SetPushedTexture(file)
    self.pushed = self.pushed or self:CreateTexture()
    self.pushed:SetTexture(file)
  end
  function Own:GetPushedTexture() return self.pushed end
  function Own:SetDisabledTexture(file) self.disabledArt = file end
  function Own:SetHighlightTexture(file, blendMode) self.highlight = file .. " " .. blendMode end
  function Own:SetFrameLevel(level) self.level = level end
  function Own:SetFrameStrata(strata) self.strata = strata end
  function Own:RegisterForDrag(button) self.dragButton = button end
  function Own:RegisterForClicks(...) self.clicks = table.concat({ ... }, " ") end
  function Own:SetDontSavePosition(isNotSaved) self.isNotSaved = isNotSaved end
  function Own:SetParent(parent) self.parent = parent end
  function Own:IsShown() return self.shown end
  function Own:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
  -- As in the game, the handlers run for everything that appears or disappears: also for what lies in a window that
  -- opens, and not for a window that is closed while the whole interface is hidden.
  function Own:SetShown(shown)
    assert(type(shown) == "boolean", "SetShown needs true or false")
    if self.shown == shown then return end
    local script, wasVisible = shown and "OnShow" or "OnHide", {}
    for _, object in ipairs(created) do
      if object.scripts[script] then wasVisible[object] = object:IsVisible() end
    end
    self.shown = shown
    for index = 1, #created do
      local object = created[index]
      if wasVisible[object] == not shown and object:IsVisible() == shown then object.scripts[script](object) end
    end
  end
  function Own:Show() self:SetShown(true) end
  function Own:Hide() self:SetShown(false) end

  local function createFrame(frameType, name, parent, template)
    -- The game's controller navigation looks for the buttons of an open window anew when a frame is created in it, and
    -- is refused that in a fight: Blizzard_GamepadSmartNavigation/SmartNavigation.lua:260, 1032, 1799. While the files
    -- load, no window is open.
    local window = findGameWindow(parent)
    assert(not window or named.isLoading and not window:IsVisible(), "a frame is created inside a window of the game")
    local frame = newOwn(parent)
    frame.frameType, frame.template = frameType, template
    if (frameType or ""):find("Button$") then frame:EnableMouse() end -- as every button has it from the start
    if name then named[name] = frame end
    if template then
      frame.Text, frame.TitleContainer = newOwn(frame), newOwn(frame)
    end
    -- The art of the red button and when the template sets it: Blizzard_SharedXML/SecureUIPanelTemplates.lua:42-69
    if template == "UIPanelButtonTemplate" then
      frame.Left, frame.Middle, frame.Right = newOwn(frame), newOwn(frame), newOwn(frame)
      local function setArt(file)
        return function()
          for _, part in ipairs({ "Left", "Middle", "Right" }) do frame[part]:SetTexture(file) end
        end
      end
      frame.scripts.OnMouseDown = setArt("Interface\\Buttons\\UI-Panel-Button-Down")
      frame.scripts.OnMouseUp = setArt("Interface\\Buttons\\UI-Panel-Button-Up")
      frame.scripts.OnShow = frame.scripts.OnMouseUp
      frame.scripts.OnShow()
    end
    -- The game's bar for dragging: Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1538-1634. It moves the
    -- window itself unless the callback returns nothing.
    if template == "PanelDragBarTemplate" then
      frame:RegisterForDrag("LeftButton")
      frame.showCursorOnHover, frame.isMovingTarget = false, false
      function frame:SetOnDragStartCallback(callback) self.onDragStart = callback end
      function frame:SetOnDragStopCallback(callback) self.onDragStop = callback end
      function frame:UpdateCursor()
        local showsMove = self.isMovingTarget or self.showCursorOnHover and self:IsMouseMotionFocus()
        named.cursor = showsMove and "UI_MOVE_CURSOR" or nil
      end
      local function updateOnHover()
        if frame.showCursorOnHover then frame:UpdateCursor() end
      end
      frame.scripts.OnEnter, frame.scripts.OnLeave = updateOnHover, updateOnHover
      function frame.scripts.OnDragStart()
        if not frame.onDragStart or frame.onDragStart(frame) then
          frame.isMovingTarget = true
          parent:StartMoving()
        end
        frame:UpdateCursor()
      end
      function frame.scripts.OnDragStop()
        if not frame.onDragStop or frame.onDragStop(frame) then
          frame.isMovingTarget = false
          parent:StopMovingOrSizing()
        end
        frame:UpdateCursor()
      end
    end
    -- Size and place of the X: Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5
    if template == "UIPanelCloseButtonDefaultAnchors" then
      frame:SetSize(28, 28)
      frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 3)
    end
    -- The red arrow: Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:672-745 and .xml:1070-1105, as big as the
    -- X. Each of its two buttons is named after what a click on it does. The callback runs before the picture changes.
    if template == "MaximizeMinimizeButtonFrameTemplate" then
      frame:SetSize(28, 28)
      frame.MaximizeButton, frame.MinimizeButton = newOwn(frame), newOwn(frame)
      frame.MaximizeButton:SetAllPoints(frame)
      frame.MinimizeButton:SetAllPoints(frame)
      frame.MaximizeButton:Hide()
      function frame:SetOnMaximizedCallback(callback) self.maximizedCallback = callback end
      function frame:SetOnMinimizedCallback(callback) self.minimizedCallback = callback end
      function frame:Maximize(_, skipsCallback)
        if self.maximizedCallback and not skipsCallback then self.maximizedCallback(self) end
        self.MaximizeButton:Hide()
        self.MinimizeButton:Show()
      end
      function frame:Minimize(_, skipsCallback)
        if self.minimizedCallback and not skipsCallback then self.minimizedCallback(self) end
        self.MaximizeButton:Show()
        self.MinimizeButton:Hide()
      end
      for _, word in ipairs({ "Maximize", "Minimize" }) do
        frame[word .. "Button"].scripts.OnClick = function(button)
          assert(button:IsVisible(), word .. " cannot be clicked while it is hidden")
          frame[word](frame)
          table.insert(named.sounds, "on") -- IG_MAINMENU_OPTION_CHECKBOX_ON
        end
      end
    end
    -- The box of the game's options pages: Blizzard_Settings_Shared/Blizzard_SettingControls.xml:4-10, 80-97 and
    -- .lua:28-68, 573-606. It lights up its row and shows its tooltip by itself, also while it is disabled, but it
    -- makes no sound. What Click does to a disabled one in the client is not known, so the addon has to ask before it.
    if template == "SettingsCheckboxTemplate" then
      frame:SetSize(30, 29)
      frame.hearsWhileDisabled = true
      frame.HoverBackground = newOwn(frame)
      frame.HoverBackground.shown = false
      frame.HoverBackground:SetPoint("TOPLEFT", parent, "TOPLEFT", -10, 0)
      frame.HoverBackground:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -5, 0)
      frame.tooltipPlace = { frame, "ANCHOR_RIGHT", 0, 0 }
      function frame:SetTooltipFunc(write) self.writeTooltip = write end
      function frame:SetCustomTooltipAnchoring(...) self.tooltipPlace = { ... } end
      function frame:OnEnter()
        named.settingsTooltip:SetOwner(unpack(self.tooltipPlace))
        self.writeTooltip()
        named.settingsTooltip:Show()
        self.HoverBackground:Show()
      end
      function frame:OnLeave()
        named.settingsTooltip:Hide()
        self.HoverBackground:Hide()
      end
      frame.scripts.OnEnter, frame.scripts.OnLeave = frame.OnEnter, frame.OnLeave
      function frame:SetChecked(isChecked)
        assert(type(isChecked) == "boolean", "SetChecked needs true or false")
        self.isChecked = isChecked
      end
      function frame:GetChecked() return self.isChecked end
      function frame:Click()
        assert(not self.isDisabled, "a click on a box that is disabled")
        self.isChecked = not self.isChecked
        self.scripts.OnClick(self, "LeftButton", false)
      end
    end
    -- The list of the game's options pages with an arrow on each side: Blizzard_SharedXML/Mainline/
    -- SharedUIPanelTemplates.lua:1364-1449, Blizzard_Menu/DropdownButton.lua and MenuTemplates.lua:813-873. An arrow
    -- changes only the text of the list. Which arrow is gray is worked out with a new menu, after a choice in the open
    -- list, and whenever SignalUpdate is called.
    if template == "SettingsDropdownWithButtonsTemplate" then
      frame:SetSize(223, 38)
      local list, back, forward = newOwn(frame), newOwn(frame), newOwn(frame)
      frame.Dropdown, frame.DecrementButton, frame.IncrementButton = list, back, forward
      list:SetSize(122, 25)
      list:SetPoint("CENTER", frame, "CENTER", 0, 0)
      back:SetSize(26, 25)
      back:SetPoint("RIGHT", list, "LEFT", -5, 0)
      forward:SetSize(26, 25)
      forward:SetPoint("LEFT", list, "RIGHT", 4, 0)

      local entries, fill = {}, nil
      local function findChosen()
        local chosen
        for index, entry in ipairs(entries) do
          if entry.isChosen(entry.data) then
            assert(not chosen, "two entries of a list are chosen")
            chosen = index
          end
        end
        return assert(chosen, "no entry of a list is chosen")
      end
      local function pick(index)
        local entry = entries[index]
        assert(entry.choose(entry.data) == nil, "an answer to the list, which should close")
        list.text = entries[findChosen()].text
      end
      function list.SignalUpdate()
        if #entries == 0 then return end
        local chosen = findChosen()
        list.text = entries[chosen].text
        back.isDisabled, forward.isDisabled = chosen == 1, chosen == #entries
      end
      function list.GenerateMenu()
        if not fill then return end
        entries = {}
        fill(list, { CreateHighlightRadio = function(_, text, isChosen, choose, data)
          standIns.checkText(text)
          table.insert(entries, { text = text, isChosen = isChosen, choose = choose, data = data })
        end })
        list.SignalUpdate()
      end
      function list.SetupMenu(_, newFill)
        fill = newFill
        if list:IsShown() then list.GenerateMenu() end -- also while the page around it is hidden
      end
      list.scripts.OnShow = list.GenerateMenu
      for _, part in ipairs({ list, back, forward }) do
        part.scripts.OnEnter, part.scripts.OnLeave = function() end, function() end
      end

      -- For the tests. step: 1 or -1, a click on an arrow. choose: a click on an entry of the open list.
      function frame.step(step)
        local arrow = step < 0 and back or forward
        assert(arrow:IsVisible() and not arrow.isDisabled, "this arrow cannot be pressed")
        pick(findChosen() + step)
        table.insert(named.sounds, "on") -- IG_MAINMENU_OPTION_CHECKBOX_ON
      end
      function frame.choose(text)
        assert(list:IsVisible(), "the list is not in sight")
        list.GenerateMenu()
        for index, entry in ipairs(entries) do
          if entry.text == text then
            pick(index)
            return list.SignalUpdate()
          end
        end
        error("the list has no " .. text)
      end
      -- What the list shows, with a sign for each arrow that can be pressed
      function frame.read()
        return (back.isDisabled and "" or "< ") .. list.text .. (forward.isDisabled and "" or " >")
      end
      function frame.readEntries()
        local texts = {}
        for index, entry in ipairs(entries) do texts[index] = entry.text end
        return table.concat(texts, ", ")
      end
    end
    return frame
  end

  return created, Own, createFrame
end

-- Where a point of a frame lies, as parts of its width and height from its lower left corner.
local POINTS = {
  TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 },
  LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
  BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}

-- Gives our own frames anchors and edges, and lets the player drag them. game.raised is the last one that was raised.
-- Without an anchor a frame has no edges to tell.
-- Own: the methods from newFrames. uiParent: its size is that of the screen, and a test may change it. A test can also
-- give it a scale, that of the game's interface. Then its size counts in units of its own, as in the client.
-- Returns the function that all edges come from: left, right, top and bottom on the screen.
function standIns.addPlaces(game, Own, uiParent)
  function Own:SetWidth(width) self.width = width end
  function Own:SetHeight(height) self.height = height end
  -- Whether new anchors take the mark "placed by the player" away is not known. Here they do, unless a test sets
  -- game.keepsPlacedMark.
  function Own:ClearAllPoints()
    self.points, self.covers, self.isPlaced = nil, nil, game.keepsPlacedMark and self.isPlaced or false
  end
  function Own:SetPoint(point, relativeTo, relativePoint, x, y)
    self.points, self.isPlaced = self.points or {}, game.keepsPlacedMark and self.isPlaced or false
    self.points[point] = { relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y }
  end

  local function getScreenSize()
    local scale = uiParent:GetEffectiveScale()
    return uiParent.width * scale, uiParent.height * scale
  end
  -- Left, right, top and bottom on the screen, from its lower left corner.
  local function edgesOf(object)
    if object == uiParent then
      local width, height = getScreenSize()
      return 0, width, height, 0
    end
    if not rawget(object, "scripts") then -- a window of the game, which answers in units of its own scale
      local scale = object:GetEffectiveScale()
      return object:GetLeft() * scale, object:GetRight() * scale, object:GetTop() * scale, object:GetBottom() * scale
    end
    if object.covers then return edgesOf(object.covers) end
    if not object.points then return end
    -- Size and offsets count in units of the frame's own scale, as the game itself reckons with them:
    -- Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1384-1393
    local scale = object:GetEffectiveScale()
    local x, y = {}, {} -- [part of the width or height] = where it lies
    for point, anchor in pairs(object.points) do
      local left, right, top, bottom = edgesOf(anchor.relativeTo)
      local own, other = POINTS[point], POINTS[anchor.relativePoint]
      x[own[1]] = left + other[1] * (right - left) + anchor.x * scale
      y[own[2]] = bottom + other[2] * (top - bottom) + anchor.y * scale
    end
    local function resolve(places, size)
      if places[0] and places[1] then return places[0], places[1] end
      local start = places[0] or places[1] and places[1] - size or places[0.5] - size / 2
      return start, start + size
    end
    local isText = object.font ~= nil
    local width = object.width or isText and object:GetUnboundedStringWidthForText(object.text) or 0
    local height = object.height or isText and object:GetStringHeight() or 0
    local left, right = resolve(x, width * scale)
    local bottom, top = resolve(y, height * scale)
    -- The client holds our windows on the screen. Whether they then tell the edges that the player sees or those where
    -- they were put is not known, so a test can choose with game.tellsHeldEdges.
    if game.tellsHeldEdges and object.isClamped then
      width, height = right - left, top - bottom
      local screenWidth, screenHeight = getScreenSize()
      local insets = object.clampInsets or { 0, 0, 0, 0 }
      left = math.max(-insets[1] * scale, math.min(left, screenWidth - insets[2] * scale - width))
      top = math.max(height - insets[4] * scale, math.min(top, screenHeight - insets[3] * scale))
      return left, left + width, top, top - height
    end
    return left, right, top, bottom
  end
  -- Like every frame, ours answer in units of their own scale.
  for number, name in ipairs({ "GetLeft", "GetRight", "GetTop", "GetBottom" }) do
    Own[name] = function(self)
      local edge = select(number, edgesOf(self))
      return edge and edge / self:GetEffectiveScale()
    end
  end
  -- A frame has a size also while it has no anchor.
  function Own:GetWidth()
    return self.width or (self.points or self.covers) and self:GetRight() - self:GetLeft() or 0
  end
  function Own:GetHeight()
    return self.height or (self.points or self.covers) and self:GetTop() - self:GetBottom() or 0
  end
  function Own:Raise() game.raised = self end
  function Own:SetClampedToScreen(isClamped) self.isClamped = isClamped end
  -- What of the frame is held on the screen, counted from its edges: left, right, top and bottom, to the right and up.
  -- As in Blizzard_PTRFeedback/Blizzard_PTRFeedback.lua:694. Taken to count in units of the frame, like its offsets.
  function Own:SetClampRectInsets(...) self.clampInsets = { ... } end
  -- Blizzard_SharedXML/PortraitFrame.lua:25-28
  function Own:SetTitleOffsets(left, right)
    self.TitleContainer:SetPoint("TOPLEFT", self, "TOPLEFT", left, -1)
    self.TitleContainer:SetPoint("TOPRIGHT", self, "TOPRIGHT", right, -1)
  end

  function Own:SetMovable(movable) self.isMovable = movable end
  function Own:StartMoving(fromMouse)
    assert(self.isMovable and fromMouse == nil, "this window cannot be moved")
    self.isMoving, self.isPlaced = true, true
  end
  -- Whether this alone marks a window as placed by the player is not known. Here it does.
  function Own:StopMovingOrSizing() self.isMoving, self.isPlaced = false, true end
  function Own:SetUserPlaced(isPlaced) self.isPlaced = isPlaced end
  function Own:IsUserPlaced() return self.isPlaced or false end
  return edgesOf
end

-- Gives texts a font. A font of Fonts.xml is as high as the game's font that it inherits, until the addon sets another
-- height, which every text in it follows. Any font that neither Fonts.xml nor heights has stops the test.
-- Own: the methods from newFrames. heights: [name] = height of each font of the game at the normal Text Size. A test
-- may change it before a login. The fonts that only the options page or the signs on the items have are known without
-- it.
-- Also gives the title of a window its font and lets the addon set its text.
-- Returns GetFontInfo, which knows only the fonts of Fonts.xml, and the function that tells how high a line of a text
-- is at the moment and how high its font is at the normal Text Size.
function standIns.addFonts(Own, heights)
  local fonts = {}
  heights.GameFontHighlightHuge, heights.GameFontHighlightLarge, heights.GameFontNormalSmall = 20, 16, 10
  heights.NumberFontNormal = 14
  for line in io.lines("Fonts.xml") do
    local name, inherited = line:match('<Font name="(.-)" inherits="(.-)"')
    if name then
      local height = assert(heights[inherited], "the test does not know how high this font is: " .. inherited)
      local font = { normalHeight = height, height = height }
      function font.SetFontHeight(_, newHeight) font.height = newHeight end
      fonts[name] = font
    end
  end

  local function check(font)
    assert(fonts[font] or heights[font], "there is no font with this name: " .. tostring(font))
    return font
  end
  local createText = Own.CreateFontString
  function Own:CreateFontString(_, _, font)
    local text = createText(self)
    text.font = check(font)
    return text
  end
  -- DefaultPanelFlatTemplate: Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:549, PortraitFrame.lua:4, 12
  function Own:GetTitleText()
    self.titleText = self.titleText or self:CreateFontString(nil, nil, "GameFontNormal")
    return self.titleText
  end
  function Own:SetTitle(title) self:GetTitleText():SetText(title) end
  function Own:SetFontObject(font) self.font = check(font) end
  function Own:SetNormalFontObject(font) self.Text.font = check(font) end
  -- The text of a button has these two while the player points at it and while it is gray.
  function Own:SetHighlightFontObject(font) self.highlightFont = check(font) end
  function Own:SetDisabledFontObject(font) self.disabledFont = check(font) end
  function Own:SetFontHeight(height) self.fontHeight = height end

  local function getFontInfo(name)
    local font = assert(fonts[name], "Fonts.xml does not have this font: " .. name)
    return { height = font.height, fontObject = font }
  end
  local function getLineHeight(text)
    local font = fonts[text.font] or { height = heights[text.font], normalHeight = heights[text.font] }
    return text.fontHeight or font.height, font.normalHeight
  end
  return getFontInfo, getLineHeight
end

-- Gives every letter the same width, letterWidth of the height of its font. A text with a width of its own wraps
-- between its words, as in the client, unless the addon has forbidden that.
-- Own: the methods from newFrames. getLineHeight: from addFonts.
function standIns.addLetters(Own, getLineHeight, letterWidth)
  function Own:SetWordWrap(wraps) self.staysInLine = not wraps end
  function Own:GetStringHeight()
    if self.staysInLine then return (getLineHeight(self)) end
    local width, lines, right = getLineHeight(self) * letterWidth, 1, 0
    for word in (self.width and self.text or ""):gmatch("%S+") do
      if right > 0 and right + (1 + #word) * width > self.width then lines, right = lines + 1, 0 end
      right = right + (right > 0 and width or 0) + #word * width
    end
    return lines * getLineHeight(self)
  end
  function Own:GetUnboundedStringWidthForText(text) return #text * getLineHeight(self) * letterWidth end
end

-- The coins of a sum, for a test that wants them. They stand behind its letters and have no width of their own, so the
-- client only has to be told how it draws them.
standIns.COINS = { "g|TGold|t", "s|TSilver|t", "c|TCopper|t" }
function standIns.dropCoins(text) return (text:gsub("|T.-|t", "")) end

-- Where the player sees a sum: the left and the right edge on the screen, and how high its letters are. For each coin
-- the client draws it 1.4 wider and its middle 2 further right than it tells, with letters of 15: "Measured" in the
-- build-sheet.md of space-price-row.
-- edgesOf: from addPlaces. getLineHeight: from addFonts
function standIns.seeSum(text, edgesOf, getLineHeight)
  local left, right = edgesOf(text)
  local height = getLineHeight(text)
  local _, coins = text.text:gsub("|T", "")
  local factor = coins * height / 15
  return left + 2 * factor - 0.7 * factor, right + 2 * factor + 0.7 * factor, height
end

-- What the player reads of a text that stays in one line: the client cuts one that is wider than its frame and ends it
-- with "...". Without its last letters, not bytes, so that it also holds for other languages.
function standIns.readCut(text)
  local shown = text.text
  if not text.staysInLine or not text.width or text:GetUnboundedStringWidthForText(shown) <= text.width then
    return shown
  end
  repeat
    shown = shown:gsub("[%z\1-\127\194-\244][\128-\191]*$", "")
  until text:GetUnboundedStringWidthForText(shown .. "...") <= text.width
  return shown .. "..."
end

-- For EventRegistry.TriggerEvent. callbacks: [event][owner] = function, as the test has kept them.
function standIns.newTrigger(callbacks)
  return function(_, event, ...)
    for owner, func in pairs(callbacks[event] or {}) do func(owner, ...) end
  end
end

-- For hooksecurefunc. Only the functions named here may be hooked, and no method of a frame of the game.
-- Also returns what runs everything that was hooked on one of them, in the order in which it was hooked.
function standIns.newHooks()
  local hooked = { UpdateContainerFrameAnchors = {}, AcceptQuest = {} }
  return function(name, func)
    table.insert(assert(hooked[name], "the addon hooks something else: " .. tostring(name)), func)
  end, function(name)
    for _, func in ipairs(hooked[name]) do func() end
  end
end

-- The buttons of the type DropdownButton that have no template, with their menu, for the globals of a test. Files below
-- Blizzard_Menu/: DropdownButton.xml:3-17 and DropdownButton.lua:77-157, 225-262, 317-329, and what else is named here.
-- What such a button does by itself when the mouse goes down is no script of it, and comes before those of the addon:
-- its function pressByGame. In game.sounds the game's own sounds are "menu opens", "menu closes" and "entry".
-- game: what the test looks at. createFrame, uiParent: as for newFrames and addPlaces.
-- Also returns the menu, of which only one is open at a time, for the test: read, readFonts, click, place, update for
-- each new frame, close for a click elsewhere or Escape, and isOpen.
function standIns.newMenus(game, createFrame, uiParent)
  local menu, Mixin = {}, { Event = { OnUpdate = "OnUpdate", OnMenuOpen = "OnMenuOpen", OnMenuClose = "OnMenuClose" } }
  local owner, entries -- the button whose menu is open, and what is in it
  local holder = createFrame("Frame", nil, uiParent) -- of the texts

  local function tell(button, event)
    for callbackOwner, func in pairs(button.callbacks[event] or {}) do func(callbackOwner, button) end
  end

  -- MenuUtil.lua:209-223, MenuTemplates.lua:305-318, 369-381
  local function generate(button)
    local list, root = {}, {}
    local function add(entry)
      entry.initializers = {}
      function entry:AddInitializer(initialize) table.insert(self.initializers, initialize) end
      table.insert(list, entry)
      return entry
    end
    function root.CreateCheckbox(_, text, isSelected, setSelected, data)
      return add({ text = text, isSelected = isSelected, respond = setSelected, data = data })
    end
    function root.CreateButton(_, text, respond, data) return add({ text = text, respond = respond, data = data }) end
    function root.CreateDivider() return add({ isDivider = true, height = 13 }) end -- MenuVariants.lua:30-38
    assert(button.fill(button, root) == nil, "an answer to the game, which asks for none")
    return list
  end

  -- An initializer that answers would tell the menu how large the entry is: Menu.lua:1031-1050
  local function draw()
    for _, entry in ipairs(entries) do
      if not entry.isDivider then
        local text = holder:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        text:SetHeight(20) -- MenuVariants.lua:18-23
        text:SetText(entry.text)
        text.SetTextToFit = text.SetText
        for _, initialize in ipairs(entry.initializers) do
          assert(initialize({ fontString = text }, entry, menu) == nil, "the menu does not measure this entry")
        end
        entry.fontString, entry.height = text, text.height
        entry.isTicked = entry.isSelected ~= nil and entry.isSelected(entry.data)
      end
    end
  end

  function menu.isOpen() return owner ~= nil end
  function menu.close()
    if not owner then return end
    local button = owner
    owner, entries, button.menu = nil, nil, nil
    table.insert(game.sounds, "menu closes")
    tell(button, "OnMenuClose")
  end
  function menu.update() -- the menu goes with its button, one frame later: Menu.lua:2547-2554
    if owner and not owner:IsVisible() then menu.close() end
  end

  function Mixin:SetMenuAnchor(anchor) self.menuAnchor = anchor end
  function Mixin:SetupMenu(fill)
    self.fill = fill
    if self:IsShown() then generate(self) end
  end
  function Mixin:RegisterCallback(event, func, callbackOwner)
    assert(Mixin.Event[event], "such a button does not have this event: " .. tostring(event))
    self.callbacks[event] = self.callbacks[event] or {}
    self.callbacks[event][callbackOwner] = func
  end
  function Mixin:IsMenuOpen() return self.menu ~= nil end
  function Mixin:OpenMenu()
    if self:IsMenuOpen() or not self.fill then return end
    menu.close() -- that of another button: Menu.lua:2596-2598
    owner, entries, self.menu = self, generate(self), menu
    draw()
    table.insert(game.sounds, "menu opens")
    tell(self, "OnMenuOpen")
  end
  function Mixin:CloseMenu()
    if self:IsMenuOpen() then menu.close() end
  end
  function Mixin:SetMenuOpen(isOpen)
    if isOpen then self:OpenMenu() else self:CloseMenu() end
  end

  -- What the player sees, such as "[x] Gold tracker, [ ] XP tracker, line, Options". "" while no menu is open.
  function menu.read()
    local words = {}
    for index, entry in ipairs(entries or {}) do
      words[index] = entry.isDivider and "line"
        or (entry.isSelected and (entry.isTicked and "[x] " or "[ ] ") or "") .. entry.fontString.text
    end
    return table.concat(words, ", ")
  end
  -- The font of each entry, and how high the entry is
  function menu.readFonts()
    local words = {}
    for _, entry in ipairs(entries) do
      if not entry.isDivider then table.insert(words, entry.fontString.font .. " " .. entry.height) end
    end
    return table.concat(words, ", ")
  end
  -- A click on an entry. The sound of a ticked box goes by how it was before: MenuTemplates.lua:42-48, 129-137. Then a
  -- box is drawn anew, and any other entry closes the menu: Menu.lua:2339-2360
  function menu.click(text)
    for _, entry in ipairs(entries) do
      if entry.text == text then
        table.insert(game.sounds, "entry")
        assert(entry.respond(entry.data, { context = 1, buttonName = "LeftButton" }, menu) == nil,
          "an answer to the menu, which knows by itself what to do")
        if entry.isSelected then draw() else menu.close() end
        return
      end
    end
    error("the menu has no " .. text)
  end
  -- Left, bottom, width and height, in units of the interface, whose scale every menu has: Menu.lua:2278. Around the
  -- entries are 8 above, 15 below and 18 at each side: Mainline/MenuTemplates.lua:62-86
  -- If the menu is too high or too low, the game turns it over, then it holds it on the screen: Menu.lua:1559-1681
  function menu.place()
    local anchor, scale = owner.menuAnchor, uiParent:GetEffectiveScale()
    local left, right, top, bottom = game.edgesOf(anchor.relativeTo)
    local width, height = 0, 8 + 15
    for _, entry in ipairs(entries) do
      width = math.max(width, entry.isDivider and 0 or entry.fontString:GetUnboundedStringWidth() + 36)
      height = height + entry.height
    end
    local function findCorner(point, relativePoint, y)
      local own, other = POINTS[point], POINTS[relativePoint]
      return (left + other[1] * (right - left)) / scale + anchor.x - own[1] * width,
        (bottom + other[2] * (top - bottom)) / scale + y - own[2] * height
    end
    local x, y = findCorner(anchor.point, anchor.relativePoint, anchor.y)
    if y < 0 or y + height > uiParent.height then
      x, y = findCorner(anchor.relativePoint, anchor.point, -anchor.y)
    end
    return math.max(0, math.min(x, uiParent.width - width)), math.max(0, math.min(y, uiParent.height - height)),
      width, height
  end

  return {
    CreateFrame = function(frameType, name, parent, template)
      local frame = createFrame(frameType, name, parent, template)
      if frameType == "DropdownButton" and not template then
        for method, func in pairs(Mixin) do frame[method] = func end
        frame.callbacks = {}
        function frame.pressByGame() frame:SetMenuOpen(not frame:IsMenuOpen()) end
      end
      return frame
    end,
    DropdownButtonMixin = Mixin,
    AnchorUtil = {
      CreateAnchor = function(point, relativeTo, relativePoint, x, y)
        return { point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y }
      end,
    },
  }, menu
end

-- What else of the game only the price row needs, for the globals of a test, with CreateFrame for its gear. Also
-- returns the menu, as newMenus does.
function standIns.newRowGlobals(game, createFrame, uiParent)
  local globals, menu = standIns.newMenus(game, createFrame, uiParent)
  globals.ITEM_UNSELLABLE, globals.SEARCH_LOADING_TEXT = "No sell price", "Loading..."
  return globals, menu
end

-- The game closes bag windows and opens them again, all in one frame, in the order of the client. The numbers are lines
-- of Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua. What the player does:
-- 1. Switches between combined and separate bags. One call closes all windows and opens each bag that was open, 2474.
-- 2. Puts on a bag, with combined bags. One call closes the window and opens it, 2502.
-- 3. Takes off or replaces a bag. The first event closes the window that shows it, 594 and 2536, and the second one
--    opens it again if there is a bag, 2518. BAG_UPDATE comes between them:
--    github.com/DomenikIrrgang/wowlua, docs/reference/api/notes/BAG_UPDATE.md
-- The game lays out its bags after each window that closes, 808, or opens, 1314. The combined one also does it in its
-- OnShow, 2860. A window that opens is raised only after its OnShow, 1305.
-- closed, opened: lists of windows, as the functions of the test take them. With nothing in opened this is also how the
-- player closes the bags. isByEvents: true for the third row.
-- act: what the test does for the game: hide(window), show(window), raise(window), isCombined(window), layOut() and
-- update() for BAG_UPDATE. None of them may call back what waits for the next frame.
function standIns.reopenBags(act, closed, opened, isByEvents)
  for _, window in ipairs(closed) do
    act.hide(window)
    act.layOut()
  end
  if isByEvents then act.update() end
  for _, window in ipairs(opened) do
    act.show(window)
    if act.isCombined(window) then act.layOut() end
    act.raise(window)
    act.layOut()
  end
end

-- A bag window of the game with its X, which is all that the button in its title bar asks for. Nothing can be written
-- into either. The X is in every window of this kind and has level 510:
-- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:134, 670-674
-- members: what the test needs of the window itself.
function standIns.newBagWindow(label, members)
  members.CloseButton = standIns.strict("X of " .. label, { GetFrameLevel = function() return 510 end })
  return standIns.strict(label, members)
end

-- What else of the game only the button in the title bar of the bags needs, for the globals of a test. Whether there is
-- a fight says game.options.isInFight, from newOptionsGlobals.
function standIns.newButtonGlobals(game)
  return {
    -- Blizzard_GamepadSmartNavigation/Utility.lua:46. In a fight the game refuses it and writes that into the chat:
    -- SecureHelper.lua:26, 47-79 in the same folder.
    SmartNavigation_MarkFrameIgnored = function(button)
      assert(not game.options.isInFight, "an action of the addon is blocked in a fight")
      assert(button.frameType == "Button" and rawget(button, "scripts"), "the mark is only for a button of ours")
      button.marks = (button.marks or 0) + 1
    end,
    -- Blizzard_APIDocumentationGenerated/RestrictedActionsDocumentation.lua:55
    C_RestrictedActions = standIns.strict("C_RestrictedActions", {
      IsAddOnRestrictionActive = function(restriction)
        assert(restriction == 0, "the addon asks for something else than a fight")
        return game.options.isInFight
      end,
    }),
  }
end

-- C_Item.GetItemClassInfo. Signs.lua asks it for the word "Key" while it loads, with the number of Enum.ItemClass.Key.
function standIns.getItemClassInfo(class)
  return assert(class == 13 and "Key", "the addon asks for another class")
end

-- What else of the game only the signs on the items need, for the globals of a test. The words are those of the English
-- client. Also returns what the game calls when it darkens or lights up slots for another reason than the search, such
-- as the bank, and the quests of the character, as newQuests does.
function standIns.newSignGlobals()
  local callbacks = {}
  local questGlobals, quests = standIns.newQuests()
  local globals = {
    -- Blizzard_FrameXMLUtil/ItemUtil.lua:59-69. A plain function, unlike that of EventRegistry.
    ItemButtonUtil = standIns.strict("ItemButtonUtil", {
      Event = standIns.strict("ItemButtonUtil.Event", { ItemContextChanged = "ItemContextChanged" }),
      RegisterCallback = function(event, func, owner)
        assert(event == "ItemContextChanged" and type(func) == "function" and owner, "a callback the game refuses")
        callbacks[owner] = func
      end,
    }),
    -- The numbers of build 1.60.1, from Resources/AtlasInfo.lua:10667 of the client dump
    C_Texture = standIns.strict("C_Texture", {
      GetAtlasInfo = function(atlas)
        assert(atlas == "Mobile-Alchemy", "the addon asks for another atlas: " .. tostring(atlas))
        return {
          width = 128, height = 128, file = 1450460,
          leftTexCoord = 0.0009765625, rightTexCoord = 0.1259765625, topTexCoord = 0.0009765625,
          bottomTexCoord = 0.1259765625,
        }
      end,
    }),
    -- Blizzard_SharedXMLBase/TextureUtil.lua:263-277. The game gets parts of the file and writes pixels.
    CreateTextureMarkup = function(file, fileWidth, fileHeight, width, height, left, right, top, bottom)
      return ("<%s %dx%d, %d %d %d %d of %dx%d>"):format(file, width, height, left * fileWidth, right * fileWidth,
        top * fileHeight, bottom * fileHeight, fileWidth, fileHeight)
    end,
    AUCTION_CATEGORY_WEAPONS = "Weapons", ARMOR = "Armor", BAG_FILTER_CONSUMABLES = "Consumables",
    BAG_FILTER_REAGENTS = "Reagents", AUCTION_CATEGORY_RECIPES = "Recipes", BAG_FILTER_QUEST_ITEMS = "Quest Items",
    HUD_EDIT_MODE_BAGS_LABEL = "Bags", ITEM_SOULBOUND = "Soulbound", ITEM_BIND_ON_EQUIP = "Binds when equipped",
  }
  for name, value in pairs(questGlobals) do globals[name] = value end
  return globals, function()
    for owner, func in pairs(callbacks) do func(owner) end
  end, quests
end

-- The quests of the character and all that the game tells of them, for the globals of a test, which are strict: the
-- addon may not ask for anything else, above all not SetAbandonQuest. Also returns the quests:
--   all: [ID] = { title, goals = list of { text, type }, count = the number of goals if the list has fewer,
--     takes = { [item ID] = how many of it the quest takes, or "all" }, usable = ID of the item that it offers for use,
--     isRepeatable, frequency, isFailed }. And, each true for a game that says nothing where it should: hasNoGoals for
--     the list, hasNoInfo for the quest in the log, hasNoItemIDs for the numbers of the items, hasNoLink for the usable
--     item, of which the game then only has the picture
--   log: list of IDs. As in the client, they stand below a heading, which is closed here.
--   done: [ID] = true once the game counts the quest as done
--   unloaded: [ID] = true while the game does not have its data
--   isLoading: true during a loading screen. The client then says of each quest that it has the data and no goals.
--   isFlagLate: true if the game does not count a quest as done at once when it leaves the log
--   answer: what becomes of a question for the data of a quest: "inside" or "refused" for an answer inside the call,
--     nil for none
--   requested: list of the IDs whose data the addon has asked for
--   takeCounts(): returns how often each function was asked since the last time, as "name number, ..."
--   clickAccept, accept, abandon, openWindow, handIn: what the player does. accept without clickAccept is a quest that
--   comes into the log in another way. Before that the test has to set these functions:
--   fire(event, ...), pass(seconds), take(quest), which lets a quest take its items out of the bags, runHooks from
--   newHooks, and getLink(itemID)
function standIns.newQuests()
  local quests = { all = {}, log = {}, done = {}, unloaded = {}, requested = {} }
  local counts = {}
  local window, required -- the quest in the window, and the one that has shown last what it takes

  local function hasData(id) return quests.isLoading or not quests.unloaded[id] end
  local function countHasData(id)
    counts.HaveQuestData = (counts.HaveQuestData or 0) + 1
    return hasData(id)
  end
  -- Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerShared.lua:53. Link, picture, charges, and whether the game
  -- shows the item also when the goals are reached. What it says of a heading is not known.
  local function getUsableItem(index)
    counts.GetQuestLogSpecialItemInfo = (counts.GetQuestLogSpecialItemInfo or 0) + 1
    local quest = quests.all[assert(quests.log[index - 1], "there is no quest at this place in the log")]
    if quest.usable and not quests.isLoading then
      return not quest.hasNoLink and quests.getLink(quest.usable) or nil, 135432, 0, false
    end
  end
  local function findInLog(id)
    for index, other in ipairs(quests.log) do
      if other == id then return index end
    end
  end

  local functions = {}
  function functions.GetNumQuestLogEntries()
    if #quests.log == 0 then return 0, 0 end
    return #quests.log + 1, #quests.log
  end
  function functions.GetInfo(index)
    if index == 1 and #quests.log > 0 then
      return standIns.strict("heading", { isHeader = true, isCollapsed = true, questID = 0, title = "Westfall" })
    end
    local id = quests.log[index - 1]
    if not id then return end
    local quest = quests.all[id]
    if quest.hasNoInfo then return end
    return standIns.strict("QuestInfo", {
      isHeader = false, isCollapsed = true, questID = id, title = quest.title, frequency = quest.frequency or 0,
    })
  end
  function functions.GetLogIndexForQuestID(id)
    local index = findInLog(id)
    return index and index + 1
  end
  -- What the client says of a quest that it does not know is not recorded. Here it says nothing, or 0, or false.
  function functions.GetQuestObjectives(id)
    if not hasData(id) or quests.all[id].hasNoGoals then return end
    local rows = {}
    for index, goal in ipairs(quests.isLoading and {} or quests.all[id].goals or {}) do
      rows[index] = standIns.strict("QuestObjectiveInfo", {
        text = goal[1], type = goal[2], finished = false, numFulfilled = 0, numRequired = 1,
      }, { text = true, type = true })
    end
    return rows
  end
  function functions.GetNumQuestObjectives(id)
    if quests.isLoading or not hasData(id) then return 0 end
    local quest = quests.all[id]
    return quest.count or #(quest.goals or {})
  end
  function functions.IsFailed(id) return quests.all[id].isFailed or false end
  function functions.IsQuestFlaggedCompleted(id) return quests.done[id] or false end
  function functions.IsRepeatableQuest(id) return hasData(id) and quests.all[id].isRepeatable or false end
  function functions.IsOnQuest(id) return findInLog(id) ~= nil end
  function functions.GetTitleForQuestID(id) return hasData(id) and quests.all[id].title or nil end
  function functions.RequestLoadQuestByID(id)
    table.insert(quests.requested, id)
    if not quests.answer then return end
    if quests.answer == "inside" then quests.unloaded[id] = nil end
    quests.fire("QUEST_DATA_LOAD_RESULT", id, quests.answer == "inside")
  end

  for name, func in pairs(functions) do
    functions[name] = function(...)
      counts[name] = (counts[name] or 0) + 1
      assert(name == "GetNumQuestLogEntries" or type(...) == "number", name .. " needs a number")
      return func(...)
    end
  end
  function quests.takeCounts()
    local lines = {}
    for name, times in pairs(counts) do table.insert(lines, name .. " " .. times) end
    table.sort(lines)
    counts = {}
    return table.concat(lines, ", ")
  end

  -- What the player does

  local function leaveLog(id)
    table.remove(quests.log, assert(findInLog(id), "this quest is not in the log"))
    quests.fire("QUEST_REMOVED", id, false)
  end
  -- As recorded, GetQuestID knows the quest while its window is open: quest.lua:99-103 of the file named below. The
  -- game takes its time to answer, and may refuse.
  function quests.clickAccept(id)
    window = id
    quests.runHooks("AcceptQuest")
    window = nil
  end
  function quests.accept(id)
    assert(not findInLog(id), "this quest is already in the log")
    table.insert(quests.log, id)
    quests.fire("QUEST_ACCEPTED", id)
    quests.fire("QUEST_LOG_UPDATE")
    quests.pass(0)
  end
  function quests.abandon(id)
    leaveLog(id)
    quests.fire("QUEST_LOG_UPDATE")
    quests.pass(0)
  end
  -- The window for handing in, first the page that shows what the quest takes. A quest that takes nothing has only the
  -- second page. What the game then says of required items is not known. Here it still tells those of the last quest.
  function quests.openWindow(id)
    window = id
    if quests.all[id].takes then
      required = id
      quests.fire("QUEST_PROGRESS")
      quests.pass(1)
    end
    quests.fire("QUEST_COMPLETE")
    quests.pass(1)
  end
  -- What happens after the last click in that window.
  -- order: "recorded": github.com/DomenikIrrgang/wowlua, crates/wowlua-engine/tests/client/scenarios/quest.lua:
  -- 8767-8858. At the first event the quest has not taken anything and is not done yet.
  -- "removed first": QUEST_TURNED_IN comes a minute later. "never": it does not come. Both are reported.
  -- "items last": as "never", and the quest takes its items only when it has left the log.
  function quests.handIn(id, order)
    window = nil
    if order == "recorded" then
      quests.fire("QUEST_TURNED_IN", id, 170, 0)
      quests.pass(0.136)
    end
    if order ~= "items last" then quests.take(quests.all[id]) end
    quests.fire("BAG_UPDATE_DELAYED")
    quests.fire("QUEST_LOG_UPDATE")
    if not quests.isFlagLate then quests.done[id] = true end
    leaveLog(id)
    quests.pass(0.008)
    quests.fire("QUEST_LOG_UPDATE")
    quests.pass(0.161)
    if order == "items last" then quests.take(quests.all[id]) end
    quests.fire("BAG_UPDATE", 0) -- the reward
    quests.pass(0)
    if order == "removed first" then
      quests.pass(60)
      quests.fire("QUEST_TURNED_IN", id, 170, 0)
      quests.pass(0)
    end
  end

  local function getRequired()
    local items = {}
    assert(window, "no window of a quest is open")
    for itemID in pairs(required and quests.all[required].takes or {}) do
      table.insert(items, itemID)
    end
    table.sort(items)
    return items
  end
  return {
    C_QuestLog = standIns.strict("C_QuestLog", functions),
    HaveQuestData = countHasData,
    GetQuestLogSpecialItemInfo = getUsableItem,
    GetQuestID = function() return window or 0 end,
    GetTitleText = function() return quests.all[window].title end,
    GetNumQuestItems = function() return #getRequired() end,
    GetQuestItemInfo = function(kind, index)
      assert(kind == "required", "the addon asks for something else than what the quest takes")
      local itemID = assert(getRequired()[index], "the game raises an error for an item that is not there")
      return "name", 133972, 8, 1, true, not quests.all[required].hasNoItemIDs and itemID or nil
    end,
    OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION = "%s (Optional)",
  }, quests
end

-- The small form of a tracker

local PLAY, PAUSE = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-", "Interface\\TimeManager\\PauseButton"

-- word: "Minimize" or "Maximize", what the arrow has to offer at this moment.
function standIns.clickArrow(window, word)
  local button = window.sizeButton[word .. "Button"]
  button.scripts.OnClick(button, "LeftButton", false)
end

function standIns.clickPlay(window)
  local button = window.playButton
  assert(button:IsVisible() and not button.isDisabled, "the play button cannot be pressed")
  button.scripts.OnClick(button, "LeftButton", false)
end

-- Returns every text in sight below the title, so nothing of the large form may be among them, then the picture on the
-- button and whether there is light. created: what newFrames returned.
function standIns.readSmall(window, created)
  assert(window:IsVisible(), "the window is closed")
  assert(not window.barBox:IsVisible() and not window.divider:IsVisible(), "bar or divider in the small form")
  local function isInContent(object)
    return object ~= nil and (object == window.content or isInContent(object.parent))
  end
  local parts = {}
  for _, object in ipairs(created) do
    if object.text and object.text ~= "" and object:IsVisible() and isInContent(object) then
      table.insert(parts, object.text)
    end
  end

  local button = window.playButton
  assert(button:IsVisible(), "no play button in the small form")
  assert(button.disabledArt == PLAY .. "Disabled", "art of the play button while it is disabled")
  assert(button.highlight == "Interface\\Buttons\\UI-Common-MouseHilight ADD", "the play button under the mouse")
  local pressed = button.pushed.file .. " " .. button.pushed.tint
  if button.art == PAUSE then
    assert(pressed == PAUSE .. " 0.6 0.6 0.6", "the pause button while it is pressed")
    table.insert(parts, "pause")
  else
    assert(button.art == PLAY .. "Up" and pressed == PLAY .. "Down 1 1 1", "art of the play button")
    table.insert(parts, "play")
  end
  if button.isDisabled then table.insert(parts, "disabled") end
  if window.light:IsVisible() then table.insert(parts, "light") end
  return table.concat(parts, " | ")
end

-- Of the box of the title, arrow, X, box of the clock, "Paused" and play button: left, top, width and height, from the
-- upper left corner of the window. The first four stand in both forms.
-- edgesOf: what addPlaces returned.
function standIns.measureSmall(window, edgesOf)
  local places = {}
  for _, object in ipairs({
    window.TitleContainer, window.sizeButton, window.closeButton, window.clockBox, window.pausedWord, window.playButton,
  }) do
    local left, right, top, bottom = edgesOf(object)
    table.insert(places,
      ("%g %g %g %g"):format(left - window:GetLeft(), window:GetTop() - top, right - left, top - bottom))
  end
  return table.concat(places, ", ")
end

-- Opens a window that stands where the XP window will, with nothing in it.
-- tracker: as for ns.placeWindow.
function standIns.openPlain(ns, width, height, tracker)
  local window = ns.createWindow("BaggregatePlain", "Plain")
  ns.makeMovable(window, function() end)
  window:SetSize(width, height)
  window:Show()
  ns.placeWindow(window, tracker)
  return window
end

-- For issecretvalue. The client's documentation does not allow nil there: FrameScriptDocumentation.lua:287, 295
function standIns.refuseNil(value)
  if type(value) == "nil" then error("the game is asked whether nil is a hidden value", 3) end
end

-- A number that the game hides from addons. As in the client, an addon can only hand it on: every sum, comparison and
-- text with it raises an error.
local function refuse() error("attempt to perform arithmetic on a secret number value", 2) end
local HIDDEN_NUMBER = require("ffi").metatype("struct { int unused; }", {
  __add = refuse, __sub = refuse, __mul = refuse, __div = refuse, __mod = refuse, __pow = refuse, __unm = refuse,
  __eq = refuse, __lt = refuse, __le = refuse, __concat = refuse, __tostring = refuse, __index = refuse,
  __len = refuse, __call = refuse,
})()
function standIns.getType(value) -- for type, which tells of a hidden number that it is one
  return rawequal(value, HIDDEN_NUMBER) and "number" or type(value)
end
function standIns.isHidden(value) -- for issecretvalue
  standIns.refuseNil(value)
  return rawequal(value, HIDDEN_NUMBER)
end

-- The game's shared tooltip, for the globals of a test. Also returns the tooltip itself, for take, read, update, see
-- and showItem, with takenCount, how often a part of the addon has taken it. It stops the test when the addon writes a
-- field of it, or hides it while it belongs to someone else, or when the client may break one of the two lines that say
-- where the prices come from. Its width is 200 and its height that of its lines, 14 each and 20 more, unless the test
-- sets the fields width and height. The field hides says what the game keeps from addons of that, as it may do once the
-- tooltip has shown something hidden, such as an enemy in a fight: "width", "height" or "both". The test then needs
-- standIns.isHidden as its issecretvalue.
-- gold: what the test has as NORMAL_FONT_COLOR.
function standIns.newTooltip(gold)
  -- WrapTextInColorCode: Blizzard_SharedXMLBase/Color.lua:68
  local tooltip, white = { takenCount = 0 }, {
    r = 1, g = 1, b = 1, WrapTextInColorCode = function(_, text) return "|cffffffff" .. text .. "|r" end,
  }
  local methods = {}
  function methods.SetOwner(_, owner, anchor)
    tooltip.takenCount = tooltip.takenCount + 1
    tooltip.owner, tooltip.anchor, tooltip.place, tooltip.text, tooltip.isShown = owner, anchor, nil, nil, false
  end
  function methods.IsOwned(_, owner) return tooltip.owner == owner end
  function methods.ClearAllPoints()
    assert(tooltip.owner ~= "someone else", "the tooltip of someone else is moved")
    tooltip.place = nil
  end
  function methods.SetPoint(_, point, relativeTo, relativePoint, x, y)
    assert(tooltip.anchor == "ANCHOR_NONE" and not tooltip.place, "the tooltip already has a place")
    assert(relativeTo.template == "DefaultPanelFlatTemplate" or relativeTo == tooltip.owner
      or relativeTo == tooltip.owner.parent, "the tooltip hangs on something else")
    tooltip.relativeTo = relativeTo
    tooltip.place = ("%s at %s %g %g"):format(point, relativePoint, x, y)
  end
  -- The client works out its size only when it is shown.
  local function getSize()
    assert(tooltip.isShown, "the size of the tooltip is asked for before it is shown")
    local _, breaks = tooltip.text:gsub("\n", "")
    return tooltip.width or 200, tooltip.height or 14 * (breaks + 1) + 20
  end
  local function hides(what) return tooltip.hides == what or tooltip.hides == "both" end
  function methods.GetWidth()
    local width = getSize()
    return hides("width") and HIDDEN_NUMBER or width
  end
  function methods.GetHeight()
    local _, height = getSize()
    return hides("height") and HIDDEN_NUMBER or height
  end
  -- Where the player sees one that hangs on a point: its left, right, upper and lower edge on the screen. The client
  -- pushes it onto the screen and holds it 25 below the upper edge: Blizzard_SharedXML/SharedTooltipTemplates.lua:14
  -- edgesOf: from addPlaces. The interface has the scale 1 here.
  function tooltip.see(edgesOf, uiParent)
    local width, height = getSize()
    local point, relativePoint, x, y = assert(tooltip.place, "a tooltip without a place"):match(
      "^(%u+) at (%u+) (%S+) (%S+)$")
    local own, other = POINTS[point], POINTS[relativePoint]
    local left, right, top, bottom = edgesOf(tooltip.relativeTo)
    local ownLeft = left + other[1] * (right - left) + x - own[1] * width
    local ownBottom = bottom + other[2] * (top - bottom) + y - own[2] * height
    ownLeft = math.max(0, math.min(ownLeft, uiParent.width - width))
    ownBottom = math.max(0, math.min(ownBottom, uiParent.height - 25 - height))
    return ownLeft, ownLeft + width, ownBottom + height, ownBottom
  end
  function methods.Show() tooltip.isShown = true end
  function methods.Hide()
    assert(tooltip.owner ~= "someone else", "the tooltip of someone else is hidden")
    tooltip.owner, tooltip.text, tooltip.isShown = nil, nil, false
  end

  function tooltip.take() tooltip.owner, tooltip.text = "someone else", "Hearthstone" end
  -- One of the addon with its anchor, or the point it hangs on, and with a mark on every line that is not white and
  -- large as the first one. Without a tooltip an empty text.
  function tooltip.read()
    if not tooltip.text then return "" end
    if tooltip.owner == "someone else" then return tooltip.text end
    assert(tooltip.isShown and tooltip.owner:IsVisible(), "a tooltip without its owner")
    local place = tooltip.anchor
    if place == "ANCHOR_NONE" then place = assert(tooltip.place, "a tooltip without a place") end
    return place .. " " .. tooltip.text
  end
  -- What the game does every 0.2 seconds: Blizzard_GameTooltip/Mainline/GameTooltip.lua:444-462
  function tooltip.update()
    local owner = tooltip.isShown and tooltip.owner
    if owner and owner.UpdateTooltip then owner:UpdateTooltip() end
  end

  local function addLine(text, mark)
    assert(tooltip.owner ~= "someone else", "a line in the tooltip of someone else")
    standIns.checkText(text)
    tooltip.text = (tooltip.text and tooltip.text .. "\n" or "") .. text .. mark
  end

  -- The tooltip of an item, to which addons may add lines after those of the game, each time that it is built anew:
  -- Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:199, 244-303, 397, 499-502. The addon asks for that once.
  local addToItem, processingInfo
  function methods.GetProcessingTooltipInfo() return processingInfo end
  local gameTooltip = standIns.strict("GameTooltip", methods)
  -- getterName, ...: what the game shows, such as "GetBagItem" with bag and slot. Returns the lines of the addon.
  function tooltip.showItem(getterName, ...)
    tooltip.owner, tooltip.text, tooltip.isShown = "a slot of the game", nil, false
    processingInfo = standIns.strict("tooltip info", {
      getterName = getterName, getterArgs = { n = select("#", ...), ... },
    })
    addToItem(gameTooltip, {})
    local text = tooltip.text or ""
    tooltip.owner, tooltip.text, processingInfo = nil, nil, nil
    return text
  end
  -- Another tooltip of the game, such as the one for comparing. Anything that the addon does with it stops the test.
  function tooltip.showItemElsewhere() addToItem(standIns.strict("another tooltip", {}), {}) end
  -- The part of a link between "|H" and "|h". The game clears the tooltip, writes the item and then lets the addons add
  -- their lines: Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:590, 244-303
  function methods.SetHyperlink(_, item)
    assert(tooltip.owner and tooltip.owner ~= "someone else", "an item in the tooltip of someone else")
    assert(type(item) == "string" and item:find("^item:%d+"), "the game does not know this link: " .. tostring(item))
    tooltip.text = nil
    addLine("<" .. item .. ">", "")
    processingInfo = standIns.strict("tooltip info", { getterName = "GetHyperlink", getterArgs = { n = 1, item } })
    addToItem(gameTooltip, {})
    processingInfo = nil
  end

  return {
    GameTooltip = gameTooltip,
    TooltipDataProcessor = standIns.strict("TooltipDataProcessor", {
      AddTooltipPostCall = function(tooltipType, func)
        assert(tooltipType == 0 and not addToItem, "the addon adds to something else, or twice")
        addToItem = func
      end,
    }),
    GameTooltip_SetTitle = function(_, text, color)
      assert(color == nil or color == gold, "the first line is neither white nor gold")
      tooltip.text = nil
      addLine(text, color and " (gold)" or "")
    end,
    GameTooltip_AddNormalLine = function(_, text) addLine(text, " (gold)") end,
    -- The third value: false for a line that the client never breaks. Left out, it may.
    GameTooltip_AddHighlightLine = function(_, text, wraps)
      local isCredit = text == "Pricing data from TradeSkillMaster" or text == "tradeskillmaster.com"
      assert(wraps == nil and not isCredit or wraps == false and isCredit, "whether the client breaks it: " .. text)
      addLine(text, " (white)")
    end,
    GameTooltip_AddInstructionLine = function(_, text) addLine(text, " (green)") end,
    GameTooltip_AddBlankLineToTooltip = function() addLine("", "") end,
    -- The right column is always white.
    GameTooltip_AddColoredDoubleLine = function(_, left, right, leftColor, rightColor)
      assert(rightColor == white and (leftColor == white or leftColor == gold), "colors of the two columns")
      assert(right ~= "", "an empty column")
      addLine(left .. ": " .. right, leftColor == gold and " (gold)" or tooltip.text and " (white)" or "")
    end,
    HIGHLIGHT_FONT_COLOR = white,
    HERO_TALENTS_COLLAPSE = "Minimize", HERO_TALENTS_EXPAND = "Maximize",
  }, tooltip
end

-- The mouse of a test. Returns what moves it to a frame, or away from all without one. As in the game, the frame before
-- hears that it leaves, and a disabled button does not hear that it comes, unless it was told to. A frame without a
-- handler hears nothing, such as the window with the loot.
function standIns.newMouse()
  local pointed
  local function tell(script)
    if pointed.scripts[script] then pointed.scripts[script](pointed, true) end
  end
  return function(frame)
    if pointed and pointed:IsVisible() then tell("OnLeave") end
    pointed = frame
    if not frame then return end
    assert(frame:IsVisible(), "the mouse cannot be on a hidden frame")
    if not frame.isDisabled or frame.hearsWhileDisabled then tell("OnEnter") end
  end
end

-- The same mouse by its place on the screen, as the player moves it: what hears of it is the uppermost frame of ours
-- there that takes the mouse. moveMouse: from newMouse. created, edgesOf: from newFrames and addPlaces.
-- Returns the pointer:
--   move(object, right, down): the mouse goes to the middle of this frame or text, or so far from it
--   nextFrame(): what lies under it by now hears of it, as in the game. Nothing if that is still the same.
--   leave(): away from all
--   find(takesClicks): the frame under it, or with true the one that a click or a drag there goes to. Nil for none
function standIns.newPointer(created, edgesOf, moveMouse)
  local pointer, mouse = {}, {}
  function pointer.find(takesClicks)
    local found
    for _, object in ipairs(created) do
      if rawget(object, takesClicks and "takesClicks" or "takesMouse") and object:IsVisible() then
        local left, right, top, bottom = edgesOf(object)
        if left and mouse.x >= left and mouse.x <= right and mouse.y >= bottom and mouse.y <= top
          and (not found or object:GetFrameLevel() >= found:GetFrameLevel()) then
          found = object
        end
      end
    end
    return found
  end
  function pointer.nextFrame()
    local frame = mouse.x and pointer.find()
    if frame == mouse.focus then return end
    mouse.focus = frame
    moveMouse(frame)
  end
  function pointer.move(object, right, down)
    assert(object:IsVisible(), "the mouse goes to something that nobody can see")
    local leftEdge, rightEdge, topEdge, bottomEdge = edgesOf(object)
    mouse.x, mouse.y = (leftEdge + rightEdge) / 2 + (right or 0), (topEdge + bottomEdge) / 2 - (down or 0)
    pointer.nextFrame()
  end
  function pointer.leave()
    mouse.x, mouse.focus = nil, nil
    moveMouse()
  end
  return pointer
end

-- The mouse of a test on the rows of a list and on their X, by its place on the screen. It rests above the screen until
-- a test moves it. The list itself has it where no row is, if it hears that the mouse leaves. game gets nextFrame,
-- point, pointAtX, pointAway, cover, click, askToDelete and dragRow.
-- created, Own: from newFrames. edgesOf: from addPlaces, which comes first. uiParent: as for addPlaces.
-- getRow: returns the row that a test means with the first argument of these.
function standIns.addRowMouse(game, created, Own, edgesOf, uiParent, getRow)
  local function getRestingPlace() return 0, uiParent.height + 1 end -- from the lower left corner of the screen
  local mouse = {}
  mouse.x, mouse.y = getRestingPlace()

  local function isMouseIn(object, left, right, top, bottom) -- numbers: how much the area is smaller than the object
    local leftEdge, rightEdge, topEdge, bottomEdge = edgesOf(object)
    if not leftEdge then return false end -- without a place, as after an error of the addon
    return mouse.x >= leftEdge + left and mouse.x <= rightEdge - right
      and mouse.y <= topEdge - top and mouse.y >= bottomEdge + bottom
  end
  function Own:IsMouseOver() return isMouseIn(self, 0, 0, 0, 0) end
  function Own:SetHitRectInsets(...) self.insets = { ... } end

  -- The list that a row or its X lies in, nil for everything else
  local function listOf(object)
    while object and rawget(object, "scripts") do -- not a window of the game
      if rawget(object, "getRows") then return object end
      object = object.parent
    end
  end
  -- A row gets the mouse only within its list, which cuts it off.
  local function getsMouse(object)
    if not object.scripts.OnEnter and not object.scripts.OnLeave or not object:IsVisible() then return false end
    local list, insets = listOf(object), object.insets or { 0, 0, 0, 0 }
    return list ~= nil and list:IsMouseOver() and isMouseIn(object, unpack(insets))
  end
  -- Gives the mouse to what lies under it by now, as the game does in the next frame. An X lies above its row, and that
  -- above its list.
  function game.nextFrame()
    local before, focus = mouse.focus, nil
    for index = 1, mouse.isCovered and 0 or #created do
      if getsMouse(created[index]) then focus = created[index] end
    end
    if focus == before then return end
    mouse.focus = focus
    if before then before.scripts.OnLeave(before) end
    if focus and focus.scripts.OnEnter then
      focus.scripts.OnEnter(focus)
      game.nextFrame() -- the X that has just appeared may lie under the mouse
    end
  end
  -- Whether something loses the mouse as soon as it is hidden is not known, so a test can choose with leavesAtOnce.
  local setShown = Own.SetShown
  function Own:SetShown(shown)
    setShown(self, shown)
    local focus = mouse.focus
    if focus and not focus:IsVisible() then
      mouse.focus = nil
      if game.leavesAtOnce then focus.scripts.OnLeave(focus) end
    end
  end

  -- Moves the mouse to the middle of a visible row or of its X. right, down: how far from the middle.
  local function moveMouse(object, right, down)
    local leftEdge, rightEdge, topEdge, bottomEdge = edgesOf(object)
    mouse.x, mouse.y = (leftEdge + rightEdge) / 2 + (right or 0), (topEdge + bottomEdge) / 2 - (down or 0)
    game.nextFrame()
  end
  function game.point(row, right, down) moveMouse(getRow(row), right, down) end
  function game.pointAtX(row, right, down) moveMouse(getRow(row).delete, right, down) end
  function game.pointAway()
    mouse.x, mouse.y = getRestingPlace()
    game.nextFrame()
  end
  -- Another window appears between the mouse and the history, or goes away.
  function game.cover(isCovered)
    mouse.isCovered = isCovered
    game.nextFrame()
  end

  -- What the game tells a frame of a mouse button. Nothing without a handler, and no click that it has not asked for:
  -- without RegisterForClicks a button hears only of the left one.
  local function tell(frame, script, ...)
    if frame.scripts[script] then frame.scripts[script](frame, ...) end
  end
  local function tellClick(frame, mouseButton)
    if (frame.clicks or "LeftButtonUp"):find(mouseButton .. "Up", 1, true) then
      tell(frame, "OnClick", mouseButton, false)
    end
  end
  -- The player presses a mouse button where the mouse is and lets go. Only the uppermost frame there hears of it, so a
  -- row nothing of a click on its X. mouseButton: "LeftButton" if left out
  function game.click(mouseButton)
    local frame = assert(mouse.focus, "there is nothing below the mouse")
    assert(frame.scripts.OnClick, "this part of the list takes no clicks")
    mouseButton = mouseButton or "LeftButton"
    tell(frame, "OnMouseDown", mouseButton)
    tell(frame, "OnMouseUp", mouseButton)
    tellClick(frame, mouseButton)
  end
  function game.askToDelete(row)
    game.pointAtX(row)
    game.click()
  end

  -- The player presses the left button on a row, moves the mouse and lets go. The window goes with the mouse, so that
  -- stays on the same row. right, down: how far. meanwhile: what happens before the player lets go, nil for nothing.
  -- What the client says at the end is not known, so a test can choose:
  --   game.clickAfterDrag: "first" for a click before the end of the drag, "last" for one after it, nil for none
  --   game.forgetsHiddenRows: true if a row that was hidden meanwhile hears nothing more
  function game.dragRow(index, right, down, meanwhile)
    game.point(index)
    local row = mouse.focus
    local list = listOf(row)
    local window = list.parent.parent
    assert(row.dragButton == "LeftButton", "a drag that begins on this row does not reach the window")
    tell(row, "OnMouseDown", "LeftButton")
    tell(row, "OnDragStart", "LeftButton")
    assert(window.isMoving, "the window does not follow the mouse")
    local left, _, top = edgesOf(window)
    window.points = { TOPLEFT = {
      relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = left + right, y = top - down,
    } }
    mouse.x, mouse.y = mouse.x + right, mouse.y - down
    local wasHidden = false
    if meanwhile then
      local onHide = row.scripts.OnHide
      function row.scripts.OnHide(...)
        wasHidden = true
        onHide(...)
      end
      meanwhile()
      row.scripts.OnHide = onHide
      game.nextFrame()
    end
    if wasHidden and game.forgetsHiddenRows then return end
    if game.clickAfterDrag == "first" then tellClick(row, "LeftButton") end
    tell(row, "OnDragStop")
    tell(row, "OnMouseUp", "LeftButton")
    if game.clickAfterDrag == "last" then tellClick(row, "LeftButton") end
  end
end

-- Gives an entry of a history the zones it was spent in, and the name of the first. Returns the entry.
-- Each zone: { name, seconds, kind }, the longest first, no kind for an open zone.
function standIns.spendIn(entry, ...)
  entry.zones = {}
  for index, zone in ipairs({ ... }) do
    entry.zones[index] = { name = zone[1], seconds = zone[2], kind = zone[3] }
  end
  entry.zone = entry.zones[1].name
  return entry
end

-- The name of a zone in a row or at the top of a history, together with the signs in sight beside it.
-- zone: the text. created: from newFrames. Returns {
--   words: from left to right, such as "[dungeon] Deadmines" or "Westfall + [raid]"
--   places: how far each of these parts begins from the first one, and how wide it is
--   left, right, middle: of the whole, on the screen
-- }
function standIns.readZone(zone, created)
  local parts = { { left = zone:GetLeft(), right = zone:GetRight(), word = zone.text } }
  local middle = (zone:GetTop() + zone:GetBottom()) / 2
  for _, object in ipairs(created) do
    local word = object.parent == zone.parent and (object.atlas or ""):match("^questlog%-questtypeicon%-(%a+)$")
    if word and object:IsVisible() then
      assert(not object.usesArtSize and not object.isTinted, "the sign has the size of its art or a tint")
      assert(object.width == object.height, "the sign is not a square")
      assert(math.abs((object:GetTop() + object:GetBottom()) / 2 - middle) < 1e-6, "the sign is not in the middle")
      table.insert(parts, { left = object:GetLeft(), right = object:GetRight(), word = "[" .. word .. "]" })
    end
  end
  table.sort(parts, function(one, other) return one.left < other.left end)
  local words, places = {}, {}
  for index, part in ipairs(parts) do
    words[index] = part.word
    places[index] = ("%g %g"):format(part.left - parts[1].left, part.right - part.left)
  end
  return {
    words = table.concat(words, " "), places = table.concat(places, ", "),
    left = parts[1].left, right = parts[#parts].right, middle = middle,
  }
end

-- Lets a test look at the names in a history. game gets names, bestName, namePlaces and bestNamePlaces.
-- window: the history. list: what has getRows. bestZone: the name at the top. created: from newFrames.
function standIns.addNames(game, window, list, bestZone, created)
  -- Of each visible row from the top down, with the signs
  function game.names()
    local names = {}
    for index, row in ipairs(list.getRows()) do names[index] = standIns.readZone(row.zone, created).words end
    return table.concat(names, "\n")
  end
  function game.bestName() return standIns.readZone(bestZone, created).words end
  -- Of a visible row: where the whole begins, its middle from the top of the row, and the places of its parts
  function game.namePlaces(index)
    local row = list.getRows()[index]
    local zone = standIns.readZone(row.zone, created)
    return ("%g %g: %s"):format(zone.left - row:GetLeft(), row:GetTop() - zone.middle, zone.places)
  end
  -- At the top: how far the middle of the whole is from that of the number, its middle from the top of the window, and
  -- the places of its parts
  function game.bestNamePlaces()
    local zone = standIns.readZone(bestZone, created)
    local distance = (zone.left + zone.right - window.number:GetLeft() - window.number:GetRight()) / 2
    return ("%.3f %g: %s"):format(math.abs(distance), window:GetTop() - zone.middle, zone.places)
  end
end

-- Lets a test move the character. game gets walk, travel, goTo and zoneEvents. It has fire and pass, and its
-- GetRealZoneText goes by the field zone. created: from newFrames.
function standIns.addTravel(game, created)
  -- Into another open zone, without a loading screen
  function game.walk(zone)
    game.zone, game.instance = zone, nil
    game.fire("ZONE_CHANGED_NEW_AREA")
  end
  -- Through a loading screen of so many seconds, with the events in the order of the client. name and kind of a
  -- dungeon, a raid or a battleground, nothing for an open zone
  function game.travel(seconds, zone, name, kind)
    game.fire("PLAYER_LEAVING_WORLD")
    game.pass(seconds)
    game.zone, game.instance = zone, name and { name, kind }
    game.fire("PLAYER_ENTERING_WORLD", false, false)
    game.fire("ZONE_CHANGED_NEW_AREA")
  end
  -- The same with a place as { zone, name, kind }, a loading screen of 5 seconds, and the 3 seconds after it in which
  -- the trackers ask again. late: when the game tells the new place: nil at once, "second event", or 1 or 3 for just
  -- before as many seconds are over
  function game.goTo(place, late)
    local function arrive() game.zone, game.instance = place[1], place[2] and { place[2], place[3] } end
    game.fire("PLAYER_LEAVING_WORLD")
    game.pass(5)
    if not late then arrive() end
    game.fire("PLAYER_ENTERING_WORLD", false, false)
    if late == "second event" then arrive() end
    game.fire("ZONE_CHANGED_NEW_AREA")
    for second = 1, 3 do
      if late == second then arrive() end
      game.pass(1)
      if game.nextFrame then game.nextFrame() end -- where pass does not call back by itself
    end
  end
  -- What the trackers listen to, of the two events that come only with a change of zone
  function game.zoneEvents()
    local events = {}
    for _, frame in ipairs(created) do
      local isOfLeftovers = frame.events.QUEST_PROGRESS -- Leftovers.lua hears of loading screens all the time
      for _, event in ipairs({ "PLAYER_LEAVING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
        if frame.events[event] and not isOfLeftovers then table.insert(events, event) end
      end
    end
    return table.concat(events, " ")
  end
end

-- Sessions that lead through several zones. Both trackers have to note the same, so the tests of both play them.
-- hidden: a value that the game hides. Returns [name] = {
--   start: where the player presses Start, as for travel: { text of the zone, name, kind }. The Barrens if left out
--   play(game, earn, relog): what happens until Reset. Returns the game of the last login.
--     earn(game) earns something. relog(game, arrival, place, change) returns the game after a "login" or a "reload"
--     at a place, { text of the zone, name, kind }. change gets the saved session and may be left out.
--   needsButtons: true if play presses a button of the large window
--   seconds, zone, zones: what the entry has to say, zones as listZones does
-- }
function standIns.newJourneys(hidden)
  -- Inside, the text of the zone is not the name of the dungeon.
  local BARRENS, ORGRIMMAR = { "The Barrens" }, { "Orgrimmar" }
  local CAVERNS = { "The Barrens", "Wailing Caverns", "party" }
  return {
    -- With a minute or more, the first dungeon ends the session, so the longer time outside comes after it.
    ["on the way to a dungeon"] = {
      play = function(game, earn)
        earn(game)
        game.pass(40)
        game.travel(15, unpack(CAVERNS))
        earn(game)
        game.pass(3120)
        game.travel(20, unpack(BARRENS))
        game.pass(440)
        game.travel(20, unpack(ORGRIMMAR))
        game.pass(5)
        return game
      end,
      seconds = 3660, zone = "Wailing Caverns", zones = "Wailing Caverns party 3120, The Barrens 480",
    },
    ["a loading screen"] = {
      play = function(game, earn)
        earn(game)
        game.pass(100)
        game.travel(15, "Ashenvale")
        game.pass(200)
        return game
      end,
      seconds = 315, zone = "Ashenvale", zones = "Ashenvale 200, The Barrens 100",
    },
    ["into another zone without a loading screen"] = {
      play = function(game, earn)
        earn(game)
        game.pass(300)
        game.walk("Ashenvale")
        game.pass(1500)
        return game
      end,
      seconds = 1800, zone = "Ashenvale", zones = "Ashenvale 1500, The Barrens 300",
    },
    ["paused on the way"] = {
      start = CAVERNS, needsButtons = true,
      play = function(game, earn)
        earn(game)
        game.pass(600)
        game.press("Pause")
        game.travel(15, unpack(ORGRIMMAR))
        game.pass(345)
        game.press("Resume")
        game.pass(120)
        return game
      end,
      seconds = 720, zone = "Wailing Caverns", zones = "Wailing Caverns party 600, Orgrimmar 120",
    },
    ["reload inside"] = {
      play = function(game, earn, relog)
        earn(game)
        game.pass(40)
        game.travel(15, unpack(CAVERNS))
        game.pass(300)
        game = relog(game, "reload", CAVERNS)
        game.pass(400)
        game.travel(15, unpack(BARRENS))
        game.pass(20)
        return game
      end,
      seconds = 790, zone = "Wailing Caverns", zones = "Wailing Caverns party 700, The Barrens 60",
    },
    ["logout inside"] = {
      start = CAVERNS, needsButtons = true,
      play = function(game, earn, relog)
        earn(game)
        game.pass(600)
        game = relog(game, "login", ORGRIMMAR)
        game.pass(50)
        game.press("Resume")
        game.pass(900)
        return game
      end,
      seconds = 1500, zone = "Orgrimmar", zones = "Orgrimmar 900, Wailing Caverns party 600",
    },
    ["tracker switched off"] = {
      start = CAVERNS, needsButtons = true,
      play = function(game, earn)
        earn(game)
        game.pass(600)
        game.switch(false)
        game.travel(15, unpack(BARRENS))
        game.pass(300)
        game.switch(true)
        game.pass(10)
        game.press("Resume")
        game.pass(90)
        return game
      end,
      seconds = 690, zone = "Wailing Caverns", zones = "Wailing Caverns party 600, The Barrens 90",
    },
    ["an earlier version has counted"] = {
      needsButtons = true,
      play = function(game, earn, relog)
        earn(game)
        game.pass(50)
        game.travel(0, unpack(CAVERNS))
        game.pass(1450)
        game = relog(game, "login", CAVERNS, function(session)
          session.activeSeconds = session.activeSeconds + 1200
        end)
        game.press("Resume")
        game.pass(300)
        return game
      end,
      seconds = 3000, zone = "The Barrens", zones = "none",
    },
    ["an earlier version without counting"] = {
      needsButtons = true,
      play = function(game, earn, relog)
        earn(game)
        game.pass(50)
        game.travel(0, unpack(CAVERNS))
        game.pass(900)
        game = relog(game, "login", CAVERNS)
        game.press("Resume")
        game.pass(300)
        game.travel(0, unpack(BARRENS))
        game.pass(550)
        return game
      end,
      seconds = 1800, zone = "Wailing Caverns", zones = "Wailing Caverns party 1200, The Barrens 600",
    },
    ["hidden in a battleground"] = {
      play = function(game, earn)
        earn(game)
        game.pass(60)
        game.travel(15, "Warsong Gulch", "Warsong Gulch", hidden)
        earn(game)
        game.pass(600)
        return game
      end,
      seconds = 675, zone = "Warsong Gulch", zones = "Warsong Gulch 600, The Barrens 60",
    },
    ["everything is hidden"] = {
      start = { hidden, hidden, hidden },
      play = function(game, earn)
        earn(game)
        game.pass(600)
        game.travel(15, "Ashenvale")
        game.pass(1800)
        game.travel(15, hidden, hidden, hidden)
        earn(game)
        game.pass(300)
        return game
      end,
      seconds = 2730, zone = "Ashenvale", zones = "Ashenvale 1800",
    },
  }
end

standIns.places = { -- as for game.goTo. Inside, the text of the zone is that of the zone in front of the door.
  PLAGUELANDS = { "Eastern Plaguelands" }, TIRISFAL = { "Tirisfal Glades" },
  STRATHOLME = { "Eastern Plaguelands", "Stratholme", "party" },
  SCHOLOMANCE = { "Western Plaguelands", "Scholomance", "party" },
  MONASTERY = { "Tirisfal Glades", "Scarlet Monastery", "party" },
  DEPTHS = { "Blackrock Mountain", "Blackrock Depths", "party" },
  CORE = { "Blackrock Mountain", "Molten Core", "raid" },
  VALLEY = { "Alterac Valley", "Alterac Valley", "pvp" },
}

-- What happens at the doors of dungeons, for the tests of both trackers. The names are those of the scenarios in the
-- spec dungeon-sessions. hidden: a value that the game hides. Returns [name] = {
--   stays: the way of the character, each { place, seconds, amount }. The player presses Start at the first place. The
--     amount is earned at the beginning, 3 seconds after the loading screen. Those 3 belong to the seconds, and the 5
--     of the loading screen come after them.
--   sessions: what has to come of it, each "name seconds amount". The last one still runs, and its name is the place
--     where it has begun.
-- }
function standIns.newDoors(hidden)
  local places = standIns.places
  local PLAGUELANDS, TIRISFAL, STRATHOLME = places.PLAGUELANDS, places.TIRISFAL, places.STRATHOLME
  local SCHOLOMANCE, MONASTERY, VALLEY = places.SCHOLOMANCE, places.MONASTERY, places.VALLEY
  local doors = {
    ["Two dungeons without Reset"] = {
      { { STRATHOLME, 2400, 50 }, { PLAGUELANDS, 300, 0 }, { SCHOLOMANCE, 600, 30 } },
      "Stratholme 2710 50", "Scholomance 600 30" },
    ["From the open world"] = { { { PLAGUELANDS, 1500, 20 }, { STRATHOLME, 600, 10 } },
      "Eastern Plaguelands 1505 20", "Stratholme 600 10" },
    ["Straight from one dungeon into the other"] = { { { STRATHOLME, 1000, 10 }, { SCHOLOMANCE, 600, 5 } },
      "Stratholme 1005 10", "Scholomance 600 5" },
    ["Into a raid"] = { { { places.DEPTHS, 1000, 10 }, { places.CORE, 600, 5 } },
      "Blackrock Depths 1005 10", "Molten Core 600 5" },
    ["There and back"] = { { { STRATHOLME, 1200, 10 }, { SCHOLOMANCE, 1200, 20 }, { STRATHOLME, 1200, 30 } },
      "Stratholme 1205 10", "Scholomance 1205 20", "Stratholme 1200 30" },

    ["Dying and walking back"] = { { { STRATHOLME, 600, 10 }, { PLAGUELANDS, 240, 0 }, { STRATHOLME, 600, 10 } },
      "Stratholme 1450 20" },
    ["A new copy"] = { { { STRATHOLME, 600, 10 }, { PLAGUELANDS, 30, 0 }, { STRATHOLME, 600, 10 } },
      "Stratholme 1240 20" },
    ["Another wing"] = {
      { { MONASTERY, 600, 10 }, { TIRISFAL, 30, 0 }, { MONASTERY, 600, 10 }, { MONASTERY, 600, 10 } },
      "Scarlet Monastery 1845 30" },
    ["Battleground in between"] = { { { STRATHOLME, 600, 10 }, { VALLEY, 900, 5 }, { STRATHOLME, 600, 10 } },
      "Stratholme 2110 25" },
    ["Battleground and then another dungeon"] = {
      { { STRATHOLME, 600, 10 }, { VALLEY, 300, 5 }, { SCHOLOMANCE, 600, 10 } },
      "Stratholme 910 15", "Scholomance 600 10" },
    ["Questing after the dungeon"] = { { { STRATHOLME, 1800, 10 }, { PLAGUELANDS, 3600, 40 } }, "Stratholme 5405 50" },

    ["Start at the entrance"] = { { { PLAGUELANDS, 40, 3 }, { STRATHOLME, 1200, 0 } }, "Eastern Plaguelands 1245 3" },
    ["And then the next dungeon"] = { { { PLAGUELANDS, 40, 3 }, { STRATHOLME, 1200, 0 }, { SCHOLOMANCE, 600, 5 } },
      "Stratholme 1250 3", "Scholomance 600 5" },
    ["One full minute"] = { { { PLAGUELANDS, 55, 3 }, { STRATHOLME, 600, 5 } },
      "Eastern Plaguelands 60 3", "Stratholme 600 5" },
    ["Short and empty"] = { { { STRATHOLME, 30, 0 }, { SCHOLOMANCE, 100, 0 } }, "Stratholme 135 0" },
    ["Two dungeons in the first minute, then the first one"] = {
      { { STRATHOLME, 20, 4 }, { SCHOLOMANCE, 20, 0 }, { PLAGUELANDS, 300, 0 }, { STRATHOLME, 600, 5 } },
      "Eastern Plaguelands 355 4", "Stratholme 600 5" },

    ["Hidden name"] = { { { STRATHOLME, 600, 10 }, { { hidden, hidden, "party" }, 100, 10 }, { SCHOLOMANCE, 600, 5 } },
      "Stratholme 710 20", "Scholomance 600 5" },
    ["Hidden name, the zone is told"] = { { { STRATHOLME, 600, 10 }, { { "Dire Maul", hidden, "party" }, 100, 10 } },
      "Stratholme 705 20" },
    ["Hidden kind"] = { { { STRATHOLME, 600, 10 }, { { "Dire Maul", "Dire Maul", hidden }, 100, 10 } },
      "Stratholme 705 20" },
  }
  for name, door in pairs(doors) do doors[name] = { stays = door[1], sessions = { unpack(door, 2) } } end
  return doors
end

-- Plays one of them after Start. late: as for game.goTo. earn(amount) earns it.
function standIns.playDoors(game, stays, late, earn)
  for index, stay in ipairs(stays) do
    if index > 1 then game.goTo(stay[1], late) end
    if stay[3] > 0 then earn(stay[3]) end
    game.pass(stay[2] - (index > 1 and 3 or 0))
  end
end

-- The fields of a saved table in words, such as "isOpen true"
function standIns.listFields(saved)
  local fields = {}
  for name, value in pairs(saved) do table.insert(fields, name .. " " .. tostring(value)) end
  table.sort(fields)
  return table.concat(fields, ", ")
end

-- The zones of a session or of an entry in words, in their order: name, kind if there is one, seconds. "none" for nil.
function standIns.listZones(zones)
  if not zones then return "none" end
  local lines = {}
  for index, zone in ipairs(zones) do
    lines[index] = ("%s%s %.10g"):format(zone.name, zone.kind and " " .. zone.kind or "", zone.seconds)
  end
  return table.concat(lines, ", ")
end

-- C_Timer.After for a test. getTime: what the test has as GetTime.
-- Also returns what stands for the next frame of the game: it calls back all whose time has come, but not those that
-- are added meanwhile, and returns how many there were.
function standIns.newAfter(getTime)
  local waiting = {}
  local function after(seconds, callback)
    table.insert(waiting, { time = getTime() + seconds, callback = callback })
  end
  local function callBack()
    local due, later = {}, {}
    for _, timer in ipairs(waiting) do table.insert(timer.time <= getTime() and due or later, timer) end
    waiting = later
    for _, timer in ipairs(due) do timer.callback() end
    return #due
  end
  return after, callBack
end

-- The game's boxes for questions, for the globals of a test. Also returns [name] = box, one for each question of the
-- addon, for the player's answers.
-- As in the game, a second question of the same kind takes the place of the first, one of another kind gets a box of
-- its own, and a box still has the data of the last call after it was closed.
-- Blizzard_StaticPopup/StaticPopup.lua:309, 450, 695, 846
local function newQuestions()
  local boxes, known = {}, {}
  for _, name in ipairs({
    "BAGGREGATE_DELETE_SESSION", "BAGGREGATE_DELETE_XP_SESSION", "BAGGREGATE_RESET_POSITION", "BAGGREGATE_DEFAULTS",
    "BAGGREGATE_ROW_DEFAULTS", "BAGGREGATE_GATHERING_DEFAULTS",
  }) do
    boxes[name], known[name] = { isOpen = false, count = 0 }, true
  end
  local questions = standIns.strict("StaticPopupDialogs", {}, known)

  for _, box in pairs(boxes) do
    function box.cancel()
      if box.question.OnCancel then box.question.OnCancel(box, box.data) end
      box.isOpen = false
    end
    function box.press(word)
      assert(box.isOpen, "nothing was asked")
      if word == box.question.button2 then return box.cancel() end
      assert(word == box.question.button1, "there is no button " .. word)
      box.isOpen = box.question.OnAccept(box, box.data) or false -- a returned value keeps it open
    end
    -- Returns whether there was a question to close. If so, Escape does nothing else.
    function box.escape()
      if not box.isOpen or not box.question.hideOnEscape then return false end
      box.cancel()
      return true
    end
  end

  local function ask(which, firstText, secondText, data)
    local box = boxes[which]
    if box.isOpen then box.cancel() end
    box.question, box.data, box.isOpen, box.count = questions[which], data, true, box.count + 1
    box.text = box.question.text:format(firstText, secondText)
    standIns.checkText(box.text)
  end
  local function closeBox(which)
    assert(boxes[which], "the addon closes a question of the game").isOpen = false
  end
  return { StaticPopupDialogs = questions, StaticPopup_Show = ask, StaticPopup_Hide = closeBox }, boxes
end

-- Everything of the game that only the windows with a list need, for the globals of a test, with the boxes for
-- questions. Also the kind of place that the character is in, which Zones.lua asks for.
-- Also returns the box that asks before a gold session is deleted, and all of them, as newQuestions does.
-- createFrame: what newFrames returned. game: what the test looks at. In a dungeon, a raid or a battleground its field
-- instance is { name, kind }, as the client tells them, and outside it is nil. Its field has24Hours is true once the
-- player has set the clock of the game to 24 hours.
function standIns.newHistoryGlobals(createFrame, game)

  local rowTemplates = {} -- [name] = the type of the frame, for those of the addon
  for line in io.lines("LootWindow.xml") do
    local frameType, name = line:match('<(%a+) name="(.-)" virtual="true"/>')
    if name then rowTemplates[name] = frameType end
  end

  local function newView()
    local view = {}
    function view:SetElementExtent(extent) self.rowHeight = extent end
    function view:SetPanExtent(extent) self.step = extent end
    -- ScrollBoxListView.lua:478-507 and Blizzard_SharedXMLBase/FrameFactory.lua:12-41: the type or a template
    function view:SetElementInitializer(typeOrTemplate, initialize)
      self.template = rowTemplates[typeOrTemplate] and typeOrTemplate
      self.frameType, self.initialize = rowTemplates[typeOrTemplate] or typeOrTemplate, initialize
      assert(self.frameType == "Frame" or self.frameType == "Button", "a row should be a plain frame or a button")
    end
    return view
  end

  -- Turns a frame into the game's list: it hands rows only to the entries in view, takes them back from the others, and
  -- calls the initializer for each row that gets another entry. Like the real one it knows its place as a share of the
  -- way to the end, keeps the distance in units when it gets other entries, and draws at once when its size changes.
  -- Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:154-203, 389-397, 703, 855 and ScrollBoxStride.lua:77
  -- With another provider all rows are taken back first. If only some of its entries come or go, a row stays with its
  -- entry, wherever that stands now: ScrollBoxListView.lua:692-768 in the same folder.
  -- For the tests it has scroll, getRows and takeCost.
  local function initList(list, scrollBar, view)
    local visibleRows = list.parent.parent == game.BaggregateLoot and 10 or 5
    list.scrollBar = scrollBar
    local provider, share = { entries = {} }, 0
    local fullHeight = 0 -- of all rows, worked out only when the list gets other entries
    local rowByEntry, freeRows = {}, {}
    local inSight = {} -- the entries that have a row, from the top down
    local callbacks = {} -- [owner] = function for OnScroll
    local isUpdating = false

    -- What the client does by itself whenever a list gets other entries, however few: it wants to know the template of
    -- each entry, in sight or not. What it has learned of a template it remembers until the next time. Of a plain type
    -- it learns nothing, so it asks anew for each entry, and for each row that it hands out. One question is two
    -- SetAttribute and one C_XMLUtil.GetTemplateInfo. ScrollBox.lua:154-174, 724, ScrollBoxLinearView.lua:219-223,
    -- ScrollBoxListView.lua:573-600, Blizzard_SharedXMLBase/TemplateInfoCache.lua:18-35, 46-52, FrameFactory.lua:12-26
    local looked, asked = 0, 0
    local function lookAtAll(count)
      looked = looked + count
      asked = asked + (view.template and math.min(count, 1) or count)
    end
    -- Returns how many entries the client has looked at since the last time, how many questions it has asked, and how
    -- many entries the list has now.
    function list.takeCost()
      local lookedBefore, askedBefore = looked, asked
      looked, asked = 0, 0
      return lookedBefore, askedBefore, #provider.entries
    end

    -- The game hides such a row and takes its anchors: Blizzard_SharedXMLBase/Pools.lua:519-522, 661
    local function release(isKept)
      for index = #inSight, 1, -1 do -- from the end, so that the rows come back in the same order
        local entry = inSight[index]
        if not isKept[entry] then
          local row = rowByEntry[entry]
          rowByEntry[entry] = nil
          table.remove(inSight, index)
          row:Hide()
          row:ClearAllPoints()
          table.insert(freeRows, row)
        end
      end
    end

    local function getRange() return math.max(0, fullHeight - (list.height or 0)) end
    local function getDistance() return math.floor(getRange() * share + 0.5) end

    -- Returns the rows that are new, each with its entry.
    local function layOut()
      local entries, isVisible, new = provider.entries, {}, {}
      if #entries == 0 then
        release({})
        return new
      end
      assert(list.height == visibleRows * view.rowHeight, "the list is not five rows high, or ten for the loot")
      assert(view.step == view.rowHeight, "the mouse wheel goes by another row height")
      local distance = getDistance()
      local first = 1 + math.floor(distance / view.rowHeight)
      local last = math.min(#entries, math.ceil((distance + list.height) / view.rowHeight))
      assert(first <= last, "the list stands beyond its last row")

      for index = first, last do isVisible[entries[index]] = true end
      release(isVisible)
      inSight = {}
      for index = first, last do
        local entry = entries[index]
        inSight[index - first + 1] = entry
        local row = rowByEntry[entry]
        if not row then
          if not view.template then asked = asked + 1 end
          row = table.remove(freeRows) or createFrame(view.frameType, nil, list)
          row.template = view.template -- not for createFrame, which would give it the parts of a template of the game
          rowByEntry[entry] = row
          table.insert(new, { row, entry })
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, distance - (index - 1) * view.rowHeight)
        row:SetSize(list.width, view.rowHeight)
        row:Show()
      end
      return new
    end
    -- ScrollBox.lua:762-798. Whatever changes the list meanwhile, such as a handler of a row that is taken back, or one
    -- of OnScroll, would not be drawn by the client before the next change. Here it stops the test. OnScroll comes with
    -- every update, also if the list has not moved, and before the new rows are drawn: 264-277, 786-790.
    local function update()
      assert(not isUpdating, "the list is changed while it draws itself")
      isUpdating = true
      local isWithoutError, message = pcall(function()
        local new = layOut()
        for owner, func in pairs(callbacks) do func(owner, share) end
        for _, row in ipairs(new) do view.initialize(unpack(row)) end
      end)
      isUpdating = false -- as in the client, which goes on after an error in a row
      if not isWithoutError then error(message, 0) end
    end

    local function standAt(distance)
      local range = getRange()
      share = range > 0 and math.max(0, math.min(distance / range, 1)) or 0
      update()
    end
    -- ScrollBox.lua:154-194: the entries may be others, but the distance from the top stays, so the top stays the top.
    local function updateEntries()
      local distance = getRange() * share
      lookAtAll(#provider.entries)
      fullHeight = #provider.entries * (view.rowHeight or 0)
      standAt(distance)
    end
    local function setProvider(newProvider)
      release({})
      provider.onChange = nil
      provider = newProvider
      provider.onChange = updateEntries
      updateEntries()
    end

    local setSize = list.SetSize
    function list.SetSize(...)
      setSize(...)
      update()
    end
    function list.RemoveDataProvider() setProvider({ entries = {} }) end
    function list.SetDataProvider(_, newProvider, keepsPlace)
      setProvider(newProvider)
      if not keepsPlace then standAt(0) end
    end
    -- ScrollController.lua:160 and Blizzard_SharedXMLBase/MathUtil.lua:4, 91. True also if there is nothing to scroll.
    function list.IsAtBegin() return math.abs(share) < 0.000001 end
    -- ScrollBox.lua:296-318. Without the second value it may glide, which the template forbids: ScrollBox.xml:24
    function list.ScrollToBegin(_, isAtOnce)
      assert(isAtOnce == true, "the list may glide")
      if not list.IsAtBegin() then standAt(0) end
    end
    -- Blizzard_SharedXMLBase/CallbackRegistry.lua:112-142. An owner has one callback for each event.
    function list.RegisterCallback(_, event, func, owner)
      assert(event == "OnScroll" and type(func) == "function" and type(owner) == "table", "a callback of the list")
      callbacks[owner] = func
    end
    function list.ScrollToElementData(_, wanted)
      for index, entry in ipairs(provider.entries) do
        if entry == wanted then -- in the middle, if possible
          standAt((index - 1) * view.rowHeight - (list.height - view.rowHeight) / 2)
        end
      end
    end
    function list.FindFrame(_, entry) return rowByEntry[entry] end
    -- As in ScrollBoxListView.lua:155, it ends when the function answers.
    function list.ForEachFrame(_, func)
      for _, entry in ipairs(inSight) do
        if func(rowByEntry[entry], entry) then return end
      end
    end

    function list.scroll(rows) standAt(getDistance() + rows * view.rowHeight) end
    function list.getRows() -- from the top down
      local rows = {}
      for index, entry in ipairs(inSight) do rows[index] = rowByEntry[entry] end
      return rows
    end
  end

  -- What a list shows. It copies the list it gets, but not the entries. Whoever puts one in with InsertAtIndex changes
  -- the list on the screen at once: Blizzard_SharedXML/DataProvider.lua:14-107, ScrollBoxListView.lua:333-351. Of what
  -- else changes in the table behind it, which GetCollection returns, the list hears nothing until then.
  local function newProvider(entries)
    local provider = { entries = { unpack(entries) } }
    function provider:GetSize() return #self.entries end
    function provider:GetCollection() return self.entries end
    function provider:InsertAtIndex(entry, index)
      assert(type(entry) == "table", "the list would draw all of its rows anew") -- ScrollBoxListView.lua:711-719
      assert(index >= 1 and index <= #self.entries + 1, "an entry beyond the end of the list")
      table.insert(self.entries, index, entry)
      if self.onChange then self.onChange() end
    end
    return provider
  end

  local questionGlobals, boxes = newQuestions()
  local globals = {
    DELETE = "Delete", CANCEL = "Cancel",
    CreateScrollBoxListLinearView = newView,
    ScrollUtil = { InitScrollBoxListWithScrollBar = initList },
    ScrollBoxConstants = standIns.strict("ScrollBoxConstants", {
      RetainScrollPosition = true, DiscardScrollPosition = false, NoScrollInterpolation = true,
    }),
    BaseScrollBoxEvents = standIns.strict("BaseScrollBoxEvents", { OnScroll = "OnScroll" }),
    CreateDataProvider = newProvider,
    date = function(format, seconds)
      assert(format == "*t", "date is asked for something else")
      if seconds >= 32536850400 then return nil end -- on Windows there is no date after the year 3000
      return os.date("!*t", seconds) -- in UTC, so that a test sees the same day everywhere
    end,
    FormatShortDate = function(day, month, year) return ("%d/%02d/%02d"):format(month, day, year) end,
    -- Blizzard_SharedXML/TimeUtil.lua:46, which puts the words of the client in place of %p. The formats are those of
    -- the client dump, GlobalStrings/enUS.lua:22882, 22883, each with its blank at the end.
    TimeUtil = standIns.strict("TimeUtil", {
      BetterDate = function(format, seconds)
        local word = tonumber(os.date("!%H", seconds)) >= 12 and "PM" or "AM"
        return os.date("!" .. format:gsub("%%p", word), seconds)
      end,
    }),
    TIMESTAMP_FORMAT_HHMMSS_24HR = "%H:%M:%S ", TIMESTAMP_FORMAT_HHMMSS_AMPM = "%I:%M:%S %p ",
    GetCVarBool = function(name)
      assert(name == "timeMgrUseMilitaryTime", "the addon asks for another setting")
      return game.has24Hours or false
    end,
    HISTORY = "History", INCOMPLETE = "Incomplete", UNKNOWN = "Unknown",
    -- English, because German has "%1$d" in the second, which only the format of the client understands.
    UNIT_LEVEL_TEMPLATE = "Level %d", MEETINGSTONE_LEVEL = "Level %d-%d",
    MAP_LEGEND_DUNGEON = "Dungeon", MAP_LEGEND_RAID = "Raid", BATTLEGROUND = "Battleground", PARENS_TEMPLATE = "(%s)",
    CreateAtlasMarkup = function(atlas, width, height, x, y)
      return ("<%s %dx%d%s>"):format(atlas, width, height, x and (" at %d %d"):format(x, y) or "")
    end,
    GetInstanceInfo = function() -- outside it names the continent
      if game.instance then return unpack(game.instance) end
      return "Kalimdor", "none"
    end,
  }
  for name, value in pairs(questionGlobals) do globals[name] = value end
  return globals, boxes.BAGGREGATE_DELETE_SESSION, boxes
end

-- Everything of the game that only the XP window needs, for the globals of a test. Also returns the character, which a
-- test can change: level, xp, xpMax and rested, which is nil for none.
function standIns.newXPGlobals()
  local character = { level = 20, xp = 200, xpMax = 1000 }
  local function get(field)
    return function(unit)
      assert(unit == "player", "the addon asks for someone else")
      return character[field]
    end
  end
  return {
    unpack = unpack, -- for the reader of kill messages
    UnitLevel = get("level"), UnitXP = get("xp"), UnitXPMax = get("xpMax"),
    GetXPExhaustion = function() return character.rested end,
    GameRulesUtil = standIns.strict("GameRulesUtil", {
      IsPlayerAtEffectiveMaxLevel = function() return character.level >= 60 end,
    }),
    BreakUpLargeNumbers = function(number)
      assert(number == math.floor(number), "XP with fractions")
      local text = ("%d"):format(number):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
      return text
    end,
    COVENANT_MISSIONS_XP_TO_LEVEL = "To next level", TUTORIAL_TITLE26 = "Rested", QUICKBUTTON_NAME_KILLS = "Kills",
    QUESTS_LABEL = "Quests", OTHER = "Other", GUILD_RECRUITMENT_MAXLEVEL = "Max Level",
    HOURS_ABBR = "%d |4Hr:Hr;", MINUTES_ABBR = "%d |4Min:Min;", TIME_UNIT_DELIMITER = " ",
    LESS_THAN_ONE_MINUTE = "< 1 minute",
  }, character
end

-- The addon TradeSkillMaster, and what the game tells about it, for the globals of a test. It is not installed until
-- the test says so. Also returns the addon:
--   isInstalled, isSwitchedOn, isLoading, isLoaded: how the game has it
--   run(): it has loaded, and has a price for Linen Cloth. So it has prices.
--   prices: [name of an item] = what it answers for the price of one, nil for none. A function is called for it.
--   names: [link] = the name of the item, false for a link that it cannot read. A function is called for it. The name
--     of any other link is "i:" and the link.
--   isBroken: true if every question raises an error
--   guid: what UnitGUID returns
--   errors: how many errors it has raised
--   takeCounts(): how often each function was asked since the last time, as "name number, ..."
-- It answers as TradeSkillMaster v4.15.15 does, App/API.lua:279, 323, 535-544. Whatever a test would say inside its
-- functions the addon would swallow, so what must not happen there has to be seen in errors and takeCounts.
function standIns.newTSMGlobals()
  local tsm = { prices = {}, names = {}, errors = 0, guid = "Player-1-00000001" }
  local counts = {}
  local function count(name) counts[name] = (counts[name] or 0) + 1 end

  function tsm.run()
    tsm.isInstalled, tsm.isSwitchedOn, tsm.isLoaded = true, true, true
    tsm.prices["i:2589"] = 22
  end
  function tsm.takeCounts()
    local lines = {}
    for name, times in pairs(counts) do table.insert(lines, name .. " " .. times) end
    table.sort(lines)
    counts = {}
    return table.concat(lines, ", ")
  end

  local function resolve(answer)
    if type(answer) == "function" then return answer() end
    return answer
  end
  local answers = {
    ToItemString = function(link)
      assert(type(link) == "string", "a link has to be a text")
      if tsm.names[link] == nil then return "i:" .. link end
      return resolve(tsm.names[link]) or nil
    end,
    GetCustomPriceValue = function(source, itemString)
      assert(type(itemString) == "string" and itemString:find("^i:"), "must be a TSM item string")
      local price
      if source == "first(DBMarket, DBRegionMarketAvg)" then price = resolve(tsm.prices[itemString]) end
      if price == nil then return nil, "no value" end
      return price
    end,
  }
  local api = {}
  for name, answer in pairs(answers) do
    api[name] = function(...)
      count(name)
      local results = { pcall(answer, ...) }
      if tsm.isBroken or not results[1] then
        tsm.errors = tsm.errors + 1
        error(name .. " has failed")
      end
      return results[2], results[3]
    end
  end

  -- Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua:32, 98, 322
  local function newQuestion(name, answer)
    return function(addon, ...)
      assert(addon == "TradeSkillMaster", "the addon asks about another addon")
      count(name)
      return answer(...)
    end
  end
  return {
    pcall = pcall, -- for the questions to TradeSkillMaster
    C_AddOns = standIns.strict("C_AddOns", {
      DoesAddOnExist = newQuestion("DoesAddOnExist", function() return tsm.isInstalled or false end),
      IsAddOnLoaded = newQuestion("IsAddOnLoaded", function()
        return tsm.isLoaded or tsm.isLoading or false, tsm.isLoaded or false
      end),
      GetAddOnEnableState = newQuestion("GetAddOnEnableState", function(character)
        assert(tsm.isInstalled, "the addon asks whether an addon is switched on that is not there")
        assert(rawequal(character, tsm.guid) and type(character) == "string", "a character that the game refuses")
        return tsm.isSwitchedOn and 2 or 0
      end),
    }),
    UnitGUID = function(unit)
      assert(unit == "player", "the addon asks for someone else")
      count("UnitGUID")
      return tsm.guid
    end,
    issecretvalue = standIns.isHidden, -- a test that hides the character has its own
    BATTLE_PET_SOURCE_3 = "Vendor", -- in front of the first of two prices
    -- Before it has loaded, there is no such table, or its functions raise errors. The addon has to know that.
    TSM_API = setmetatable({}, {
      __index = function(_, name)
        assert(tsm.isLoaded, "the addon asks TradeSkillMaster before it has loaded")
        return api[name]
      end,
      __newindex = function() error("the addon writes into TSM_API", 2) end,
    }),
  }, tsm
end

-- Everything of the game that only the options pages need, for the globals of a test. The words are those of the
-- English client. game.options is the game's window of options: page, rowPage and gatheringPage, our three frames in
-- it, isInFight, which a test can change, show for one of the three, the first if left out, showAnother and close,
-- which the player can do in any fight, resetAll and readTooltip.
-- game: what the test looks at. createFrame, uiParent: as for newFrames and addPlaces.
function standIns.newOptionsGlobals(game, createFrame, uiParent)
  local options = { isInFight = false }
  game.options = options

  -- The tooltip of all options pages. It belongs to them alone, so nobody asks whose it is.
  local tooltip = {}
  local methods = {}
  function methods.SetOwner(_, owner, anchor, x, y)
    tooltip.owner, tooltip.place, tooltip.text = owner, ("%s %d %d"):format(anchor, x or 0, y or 0), nil
    tooltip.isShown = false
  end
  function methods.Show() tooltip.isShown = tooltip.text ~= nil end
  function methods.Hide() tooltip.owner, tooltip.text, tooltip.isShown = nil, nil, false end
  game.settingsTooltip = standIns.strict("SettingsTooltip", methods)
  -- Returns the text, or an empty one without a tooltip, then its anchor and what it hangs on.
  function options.readTooltip()
    if not tooltip.isShown then return "" end
    assert(tooltip.owner:IsVisible(), "a tooltip without its owner")
    return tooltip.text, tooltip.place, tooltip.owner
  end

  -- The window and the part of it that shows a page: Blizzard_Settings_Shared/Blizzard_SettingsPanel.xml:4-110
  local window, canvas
  local shownPage -- of the addon, nil while it is one of the game
  local function open()
    if not window then
      window = createFrame("Frame", nil, uiParent)
      window.shown = false
      window:SetSize(920, 724)
      window:SetPoint("CENTER", uiParent, "CENTER", 0, 0)
      canvas = createFrame("Frame", nil, window)
      canvas:SetSize(665, 601)
      canvas:SetPoint("TOPLEFT", window, "TOPLEFT", 233, -76)
    end
    window:Show()
  end
  -- What the game does with the frames of two pages: Blizzard_SettingsPanel.lua:840-852, 918-968
  local function change(page)
    open()
    if shownPage == page then return end
    if shownPage then
      shownPage:SetParent(nil)
      shownPage:ClearAllPoints()
      shownPage:Hide()
    end
    shownPage = page
    if page then
      page:SetParent(canvas)
      page:ClearAllPoints()
      page:SetAllPoints(canvas)
      page:Show()
    end
  end
  function options.show(page) change(page or options.page) end
  function options.showAnother() change(nil) end -- one of the game
  function options.close() window:Hide() end
  function options.isOpen() return window ~= nil and window:IsVisible() end

  -- The pages of the addon by the ID of their category: options.page, and below it in the list options.rowPage and
  -- options.gatheringPage
  local pages, isRegistered = {}, false
  local function addPage(frame)
    assert(not frame.shown and not frame.parent and not frame.width, "the game places and shows the page")
    table.insert(pages, frame)
    local id = #pages
    return { GetID = function() return id end }
  end
  local category
  -- "All Settings" on any page of the game, which has asked by then: Blizzard_SettingsPanel.lua:1-5, 567-600
  function options.resetAll()
    for _, frame in ipairs(pages) do frame:OnDefault() end
  end
  local function initTooltip(name, text)
    assert(tooltip.owner, "a tooltip that belongs to nothing")
    if type(text) == "function" then text = text() end
    standIns.checkText(name)
    tooltip.text = name .. " (white)"
    if text then -- Blizzard_Settings_Shared/Blizzard_Settings.lua:289-298
      standIns.checkText(text)
      tooltip.text = tooltip.text .. "\n" .. text .. " (gold)"
    end
  end

  -- The game's palette for a color. It acts as its own code does, Blizzard_ColorPickerFrame/Mainline/
  -- ColorPickerFrame.lua: it tells of the first color while it opens (:158-173, 25-40), a click outside of it is
  -- Cancel (:76-85), and Okay tells of the color once more (:4-20). Not seen in the game.
  -- options.palette: point(red, green, blue), press("Okay" or "Cancel"), clickOutside(), which the game does before
  --   anything else hears of a click, isOpen, and answer, one of "nothing", "hidden", "odd" and "error"
  local palette = { isOpen = false }
  options.palette = palette
  local info, red, green, blue
  local function failPalette(name)
    if palette.answer == "error" then error("the palette raises an error in " .. name, 0) end
  end
  function palette.point(...)
    red, green, blue = ...
    info.swatchFunc()
  end
  local function endPalette(isKept)
    palette.isOpen = false
    if isKept then info.swatchFunc() elseif info.cancelFunc then info.cancelFunc(palette.first) end
  end
  function palette.press(word)
    assert(palette.isOpen, "the palette is closed")
    endPalette(word == "Okay")
  end
  function palette.clickOutside() if palette.isOpen then endPalette(false) end end
  local colorPicker = standIns.strict("ColorPickerFrame", {
    SetupColorPickerAndShow = function(_, wanted)
      failPalette("SetupColorPickerAndShow")
      if palette.answer == "nothing" then return end
      assert(wanted.r and wanted.g and wanted.b and wanted.hasOpacity == false, "the palette gets no color")
      info, palette.first = wanted, { r = wanted.r, g = wanted.g, b = wanted.b }
      palette.point(wanted.r, wanted.g, wanted.b)
      palette.isOpen = true
    end,
    GetColorRGB = function()
      failPalette("GetColorRGB")
      if palette.answer == "nothing" then return end
      if palette.answer == "hidden" then return HIDDEN_NUMBER, HIDDEN_NUMBER, HIDDEN_NUMBER end
      if palette.answer == "odd" then return "1", 0.5, 2 end
      return red, green, blue
    end,
  })
  return {
    Settings = standIns.strict("Settings", {
      RegisterCanvasLayoutCategory = function(frame, name)
        category = addPage(frame)
        options.page, options.name = frame, name
        return category
      end,
      RegisterCanvasLayoutSubcategory = function(parentCategory, frame, name)
        assert(parentCategory == category, "the page belongs below ours")
        if name == "Price Row" then
          options.rowPage, options.rowName = frame, name
        elseif name == "Gathering" then
          options.gatheringPage = frame
        else
          error("a page that the tests do not know: " .. tostring(name))
        end
        return addPage(frame)
      end,
      RegisterAddOnCategory = function(registered)
        assert(registered == category, "another page is registered")
        isRegistered = true
      end,
      OpenToCategory = function(categoryID)
        assert(not options.isInFight, "an action of the addon is blocked in a fight")
        change(assert(isRegistered and pages[categoryID], "there is no such page"))
      end,
      InitTooltip = initTooltip,
    }),
    SettingsTooltip = game.settingsTooltip, ColorPickerFrame = colorPicker,
    InCombatLockdown = function()
      assert(not game.isLoading, "whether this already tells of a fight while the files load is not known")
      return options.isInFight
    end,
    ERR_NOT_IN_COMBAT = "You can't do that while in combat",
    GRAY_FONT_COLOR = { r = 0.5, g = 0.5, b = 0.5 },
    C_AddOns = standIns.newTSMGlobals().C_AddOns, -- without TradeSkillMaster. A test with it has all of newTSMGlobals
    OPTIONS = "Options", PREVIEW = "Preview", OFF = "Off",
    SETTINGS_DEFAULTS = "Defaults", RESET_POSITION = "Reset Position",
    HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE = "Text Size", HUD_EDIT_MODE_SETTING_MINIMAP_SIZE = "Size",
    PERCENTAGE_STRING = "%d%%",
    ACCESSIBILITY_LABEL = "Accessibility", ACCESSIBILITY_FONT_SIZE_LABEL = "Text Scale",
    ACCESSIBILITY_FONT_SIZE_SMALL_LABEL = "Small", ACCESSIBILITY_FONT_SIZE_MEDIUM_LABEL = "Medium",
    ACCESSIBILITY_FONT_SIZE_LARGE_LABEL = "Large", ACCESSIBILITY_FONT_SIZE_EXTRA_LARGE_LABEL = "Extra Large",
    ACCESSIBILITY_FONT_SIZE_HUGE_LABEL = "Huge", ACCESSIBILITY_FONT_SIZE_GIGANTIC_LABEL = "Gigantic",
  }
end

-- The client's texts about loot, from GlobalStrings/<language>.lua in github.com/Ketho/BlizzardInterfaceResources,
-- branch "forever", build 71139. Of Russian and Korean only what the tests need.
standIns.texts = {
  English = {
    LOOT_ITEM = "%s receives loot: %s.",
    LOOT_MONEY = "%s loots %s.",
    LOOT_ITEM_SELF = "You receive loot: %s",
    LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d",
    LOOT_ITEM_PUSHED_SELF = "You receive item: %s",
    YOU_LOOT_MONEY = "You loot %s",
    ERR_AUTOLOOT_MONEY_S = "You loot %s",
    LOOT_MONEY_SPLIT = "Your share of the loot is %s.",
    YOU_LOOT_MONEY_GUILD = "You loot %s (%s deposited to guild bank)",
    YOU_LOOT_MONEY_MOD = "You loot %s (+%s)",
    LOOT_MONEY_SPLIT_GUILD = "Your share of the loot is %s. (%s deposited to guild bank)",
    LOOT_MONEY_SPLIT_MOD = "Your share of the loot is %s (+%s)",
    GOLD_AMOUNT = "%d Gold",
    SILVER_AMOUNT = "%d Silver",
    COPPER_AMOUNT = "%d Copper",
  },
  Russian = {
    LOOT_ITEM = "%s получает добычу: %s.",
    LOOT_MONEY = "%s получает: %s.",
    LOOT_ITEM_SELF = "Ваша добыча: %s.",
    LOOT_ITEM_SELF_MULTIPLE = "Ваша добыча: %sx%d.",
    YOU_LOOT_MONEY = "Ваша добыча: %s.",
    LOOT_MONEY_SPLIT = "Ваша доля добычи: %s.",
    YOU_LOOT_MONEY_GUILD = "Ваша добыча: %s (доля гильдейского банка: %s)",
    YOU_LOOT_MONEY_MOD = "Ваша добыча: %s (+%s)",
    LOOT_MONEY_SPLIT_GUILD = "Ваша доля добычи: %s (доля гильдейского банка: %s).",
    LOOT_MONEY_SPLIT_MOD = "Ваша доля добычи: %s (+%s)",
    GOLD_AMOUNT = "%d |4золотая:золотые:золотых;",
    SILVER_AMOUNT = "%d |4серебряная:серебряные:серебряных;",
    COPPER_AMOUNT = "%d |4медная монета:медные монеты:медных монет;",
  },
  Korean = {
    LOOT_ITEM_SELF = "아이템을 획득했습니다: %s",
    LOOT_ITEM_PUSHED_SELF = "아이템을 획득했습니다: %s",
    YOU_LOOT_MONEY = "아이템을 획득했습니다: %s",
    LOOT_MONEY_SPLIT = "자신의 몫으로 %s|1을;를; 분배받았습니다.",
    SILVER_AMOUNT = "%d 실버",
    COPPER_AMOUNT = "%d 코퍼",
  },
}

-- The client's texts about a kill, from the same files. Their names are COMBATLOG_XPGAIN_ and one of these. In every
-- language they are the lines 4388 to 4402, in this order.
local KILL_TEXTS = {
  "EXHAUSTION1", "EXHAUSTION1_GROUP", "EXHAUSTION1_RAID", -- 4388 to 4390
  "EXHAUSTION2", "EXHAUSTION2_GROUP", "EXHAUSTION2_RAID", -- 4391 to 4393
  "EXHAUSTION4", "EXHAUSTION4_GROUP", "EXHAUSTION4_RAID", -- 4394 to 4396
  "EXHAUSTION5", "EXHAUSTION5_GROUP", "EXHAUSTION5_RAID", -- 4397 to 4399
  "FIRSTPERSON", "FIRSTPERSON_GROUP", "FIRSTPERSON_RAID", -- 4400 to 4402
}
for language, texts in pairs({
  English = {
    "%s dies, you gain %d experience. (%s exp %s bonus)",
    "%s dies, you gain %d experience. (%s exp %s bonus, +%d group bonus)",
    "%s dies, you gain %d experience. (%s exp %s bonus, -%d raid penalty)",
    "%s dies, you gain %d experience. (%s exp %s bonus)",
    "%s dies, you gain %d experience. (%s exp %s bonus, +%d group bonus)",
    "%s dies, you gain %d experience. (%s exp %s bonus, -%d raid penalty)",
    "%s dies, you gain %d experience. (%s exp %s penalty)",
    "%s dies, you gain %d experience. (%s exp %s penalty, +%d group bonus)",
    "%s dies, you gain %d experience. (%s exp %s penalty, -%d raid penalty)",
    "%s dies, you gain %d experience. (%s exp %s penalty)",
    "%s dies, you gain %d experience. (%s exp %s penalty, +%d group bonus)",
    "%s dies, you gain %d experience. (%s exp %s penalty, -%d raid penalty)",
    "%s dies, you gain %d experience.",
    "%s dies, you gain %d experience. (+%d group bonus)",
    "%s dies, you gain %d experience. (-%d raid penalty)",
  },
  German = {
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Bonus, +%5$d Gruppen-Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Bonus, -%5$d Schlachtzugsmalus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Bonus, +%5$d Gruppen-Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Bonus, -%5$d Schlachtzugsmalus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s-Erf. %4$s-Abzug)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Abzug, +%5$d Gruppen-Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Abzug, -%5$d Schlachtzugsmalus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s-Erf. %4$s-Abzug)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Abzug, +%5$d Gruppen-Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (%3$s Erf. %4$s Abzug, -%5$d Schlachtzugsmalus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung.",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (+%3$d Gruppen-Bonus)",
    "%1$s stirbt, Ihr bekommt %2$d Erfahrung. (-%3$d Schlachtzugsmalus)",
  },
  Russian = {
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (%4$s: %3$s).",
    "%1$s погибает, вы получаете опыт: %2$d (%4$s: %3$s, группа: +%5$d).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (%4$s: %3$s, рейдовый штраф: %5$d).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (%4$s: %3$s).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (%4$s: %3$s, группа: +%5$d).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (%4$s: %3$s, рейдовый штраф: %5$d).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (штраф %4$s: %3$s).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (штраф %4$s: %3$s, группа: +%5$d).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (штраф %4$s: %3$s, рейдовый штраф: %5$d).",
    "%1$s погибает, вы получаете %2$d |4очко:очка:очков; опыта (штраф %4$s: %3$s).",
    "%1$s погибает, вы получаете опыт: %2$d (штраф %4$s: %3$s, группа: +%5$d).",
    "%1$s погибает, вы получаете опыт: %2$d (штраф %4$s: %3$s, рейдовый штраф: %5$d).",
    "%s погибает, вы получаете %d |4очко:очка:очков; опыта.",
    "%s погибает, вы получаете опыт: %d. (Группа: +%d)",
    "%1$s погибает, вы получаете опыт: %2$d (рейдовый штраф: %3$d).",
  },
  Korean = {
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 보너스 %3$s)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 보너스 %3$s, 파티 경험치 보너스 +%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 보너스 %3$s, 공격대 경험치 패널티 -%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 보너스 %3$s)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 보너스 %3$s, 파티 경험치 보너스 +%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 보너스 %3$s, 공격대 경험치 패널티 -%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 패널티 %3$s)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 패널티 %3$s, 파티 경험치 보너스 +%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 패널티 %3$s, 공격대 경험치 패널티 -%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 패널티 %3$s)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 패널티 %3$s, 파티 경험치 보너스 +%5$d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (%4$s 경험치 패널티 %3$s, 공격대 경험치 패널티 -%5$d)",
    "%s|1이;가; 죽었습니다. %d의 경험치를 획득했습니다.",
    "%s|1이;가; 죽었습니다. %d의 경험치를 획득했습니다. (파티 경험치 보너스 +%d)",
    "%1$s|1이;가; 죽었습니다. %2$d의 경험치를 획득했습니다. (공격대 경험치 패널티 -%3$d)",
  },
}) do
  standIns.texts[language] = standIns.texts[language] or {}
  for place, text in ipairs(texts) do
    standIns.texts[language]["COMBATLOG_XPGAIN_" .. KILL_TEXTS[place]] = text
  end
end

return standIns

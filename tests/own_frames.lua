-- Stand-ins for the frames, textures and texts that the addon creates itself, for the tests that load UI.lua.
-- They accept every call and remember what the tests look at. Not a test of its own.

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

-- What Baggregate.toc tells the game. Returns { files, account, character }: the files in their order, and
-- [name] = true for each table saved for the whole account and for each character.
function standIns.readToc()
  local toc = { files = {}, account = {}, character = {} }
  local saved = { SavedVariables = toc.account, SavedVariablesPerCharacter = toc.character }
  for line in io.lines("Baggregate.toc") do
    local field, names = line:match("^## (%a+): (.*)")
    if saved[field] then
      for name in names:gmatch("[%w_]+") do saved[field][name] = true end
    end
    local file = line:match("^%s*([^#%s].-)%s*$")
    if file then table.insert(toc.files, file) end
  end
  return toc
end

-- named: gets every frame that has a name, under that name.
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
    "CreateAnimation", "GetStatusBarTexture", "GetTitleText" }) do
    Own[name] = newOwn
  end
  for _, name in ipairs({ "GetUnboundedStringWidth", "GetUnboundedStringWidthForText", "GetStringHeight",
    "GetFrameLevel", "GetEffectiveScale" }) do
    Own[name] = function() return 1 end
  end
  function Own:SetSize(width, height) self.width, self.height = width, height end
  function Own:SetScript(script, handler) self.scripts[script] = handler end
  function Own:HookScript(script, handler)
    local original = self.scripts[script]
    self.scripts[script] = function(...)
      if original then original(...) end
      handler(...)
    end
  end
  function Own:RegisterEvent(event) self.events[event] = true end
  function Own:EnableMouse() self.takesMouse = true end
  function Own:EnableMouseMotion() self.takesMouse = true end
  function Own:SetText(text) self.text = text end
  function Own:GetFontString() return self.Text end
  function Own:SetTexture(file) self.file = file end
  function Own:SetColorTexture(...) self.color = table.concat({ ... }, " ") end
  function Own:SetVertexColor() self.isTinted = true end
  function Own:SetAllPoints(region) self.covers = region end
  function Own:SetFrameLevel(level) self.level = level end
  function Own:IsShown() return self.shown end
  function Own:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
  -- As in the game, the handlers run for everything that appears or disappears: also for what lies in a window that
  -- opens, and not for a window that is closed while the whole interface is hidden.
  function Own:SetShown(shown)
    assert(type(shown) == "boolean", "SetShown needs true or false")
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

  local function createFrame(_, name, parent, template)
    local frame = newOwn(parent)
    frame.template = template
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
    return frame
  end

  return created, Own, createFrame
end

return standIns

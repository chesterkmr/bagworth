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
  function Own:RegisterEvent(event) self.events[event] = true end
  function Own:EnableMouse() self.takesMouse = true end
  function Own:EnableMouseMotion() self.takesMouse = true end
  function Own:SetText(text) self.text = text end
  function Own:SetTexture(file) self.file = file end
  function Own:SetColorTexture(...) self.color = table.concat({ ... }, " ") end
  function Own:SetVertexColor() self.isTinted = true end
  function Own:SetAllPoints(region) self.covers = region end
  function Own:SetFrameLevel(level) self.level = level end
  function Own:IsShown() return self.shown end
  function Own:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
  function Own:SetShown(shown)
    assert(type(shown) == "boolean", "SetShown needs true or false")
    if self.shown == shown then return end
    self.shown = shown
    local handler = self.scripts[shown and "OnShow" or "OnHide"]
    if handler then handler(self) end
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
    return frame
  end

  return created, Own, createFrame
end

return standIns

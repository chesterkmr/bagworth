-- Stand-ins for the world around the character, for the tests of the light beams: the object that the Interact Key
-- would use with its nameplate, the settings of the game that decide about it, the professions, fights, what is
-- gathered and looted, the map with its pin, what is tracked, and the marker that the game moves with the camera. They
-- act as it was recorded in the game or as it stands in the client's own code, see research.md of mark-gathering-nodes.
-- Stops the test when the addon measures a nameplate or anything on one, writes a field of a plate, hooks it, touches a
-- value that the game hides, writes another setting than the four that it borrows, or a protected one in a fight.
-- Loads the shared files of the addon with it, so that the beams are drawn with the real functions of UI.lua and
-- Signs.lua. Not a test of its own.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict

local world = {}

local GOLD = { r = 1, g = 0.82, b = 0 }
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}
local LETTER_WIDTH = 0.5 -- of the height of the font
world.LETTER_WIDTH = LETTER_WIDTH
world.SCREEN_WIDTH, world.SCREEN_HEIGHT = 1365, 768 -- in the units in which the client counts at UI scale 1

-- A text and a number that the game hides. For type they are a text and a number, as in the client. Whatever else
-- touches one gets an error.
local function stop() error("the addon looks into a hidden value", 2) end
local newHidden = require("ffi").metatype("struct { int unused; }", {
  __eq = stop, __lt = stop, __le = stop, __index = stop, __len = stop, __concat = stop, __call = stop,
  __tostring = stop,
})
local HIDDEN, HIDDEN_NUMBER = newHidden(), newHidden()
world.HIDDEN, world.HIDDEN_NUMBER = HIDDEN, HIDDEN_NUMBER
local function isHidden(value) return rawequal(value, HIDDEN) or rawequal(value, HIDDEN_NUMBER) end

-- The settings of the game, with their defaults from the client dump, CVars.lua:1452-1463
local DEFAULTS = {
  SoftTargetInteract = "1", SoftTargetIconGameObject = "0", SoftTargetInteractRange = "10.000000",
  SoftTargetInteractArc = "0", SoftTargetIconInteract = "1",
}
world.DEFAULTS = DEFAULTS
local IS_PROTECTED = { SoftTargetInteract = true, SoftTargetInteractRange = true }
-- What the game puts over them with the interface for gamepads: Blizzard_Gamepad/Core.lua:21-31
local GAMEPAD = {
  SoftTargetInteract = "1", SoftTargetIconGameObject = "1", SoftTargetInteractRange = "20",
  SoftTargetInteractArc = "1", SoftTargetIconInteract = "1",
}
-- Capital letters make no difference to the game, and a recorded event had "softTargetInteract".
local NAMES = {}
for name in pairs(DEFAULTS) do NAMES[name:lower()] = name end

local PLATE_YARDS = 15.4 -- as far as a plate was seen, whatever the settings say
local PLATE_ALPHA, PLATE_SCALE, PLATE_LEVEL = 0.3, 0.7, 3 -- a plate that comes is faint at first
world.ICON_LEVEL = PLATE_LEVEL + 1 -- of the game's icon: Blizzard_NamePlates.xml:93, 261, where only the frame of the
-- unit keeps to the level of its plate
local FILE_IDS = {
  GatherHerbs = 101, UnableGatherHerbs = 102, Mine = 103, UnableMine = 104, Mail = 105, Interact = 106,
}

local function copy(value)
  if type(value) ~= "table" then return value end
  local copied = {}
  for key, part in pairs(value) do copied[key] = copy(part) end
  return copied
end

-- What the game keeps from one login to the next.
-- settings: [name] = value where the player has another than the default
function world.newDisk(settings)
  local disk = { settings = copy(DEFAULTS), late = {} }
  for name, value in pairs(settings or {}) do
    assert(DEFAULTS[name], name)
    disk.settings[name] = value
  end
  return disk
end

-- The settings of the game, for the globals of a test. The event about a change comes while it is written, and can come
-- once more much later.
-- game: needs fire, and gets set, sendLate, readSettings, getSetting, blocked, writes, asked and refuses. It can have
-- hasGamepad and beforeWrite. globals: needs InCombatLockdown. onChange: runs after each change, nil for nothing
-- Returns the settings, and the names of those that have changed, for sendLate.
function world.addSettings(game, globals, saved, onChange)
  local settings, late = copy(saved or DEFAULTS), {}
  game.blocked, game.writes, game.asked, game.refuses = 0, {}, {}, {}

  local function find(name) return assert(NAMES[name:lower()], "the addon asks for another setting: " .. name) end
  function game.getSetting(name)
    if game.hasGamepad then return GAMEPAD[name] end
    return settings[name]
  end
  function game.set(name, value) -- by the player, another addon or the game itself
    settings[name] = value
    game.fire("CVAR_UPDATE", name:gsub("^S", "s"), value)
    table.insert(late, name)
    if onChange then onChange() end
  end
  function game.sendLate() -- the events of all changes once more
    local names = copy(late)
    for index = #late, 1, -1 do late[index] = nil end
    for _, name in ipairs(names) do game.fire("CVAR_UPDATE", name, settings[name]) end
  end
  function game.readSettings()
    return ("%g %g %g %g"):format(settings.SoftTargetInteract, settings.SoftTargetIconGameObject,
      settings.SoftTargetInteractRange, settings.SoftTargetInteractArc)
  end
  globals.C_CVar = strict("C_CVar", {
    GetCVar = function(name)
      table.insert(game.asked, name)
      return game.getSetting(find(name))
    end,
    GetCVarBool = function(name) return game.getSetting(find(name)) == "1" end,
    GetCVarDefault = function(name) return DEFAULTS[find(name)] end,
    SetCVar = function(name, value)
      name = find(name)
      assert(name ~= "SoftTargetIconInteract", "the addon changes a setting that it does not borrow")
      assert(type(value) == "string", "a setting is a text")
      table.insert(game.writes, name .. " " .. value)
      if game.beforeWrite then game.beforeWrite(name, value, settings[name]) end
      if IS_PROTECTED[name] and globals.InCombatLockdown() then
        game.blocked = game.blocked + 1
        return
      end
      if game.refuses[name] then return end
      if settings[name] ~= value then game.set(name, value) end
      return true
    end,
  })
  globals.InputUtil = strict("InputUtil", { IsGamepadUIEnabled = function() return game.hasGamepad or false end })
  return settings, late
end

-- The professions, for the globals of a test: two of the first kind and three others, any of which can be missing. The
-- seventh value is the number of the skill. game.skills: list of those numbers, which a test can change
function world.addProfessions(game, globals)
  function globals.GetProfessions() return game.skills[1] and 6, game.skills[2] and 7, nil, 9, nil end
  function globals.GetProfessionInfo(index)
    local skill = assert(({ [6] = game.skills[1], [7] = game.skills[2], [9] = 356 })[index], "no such profession")
    return "Profession " .. index, 1, 75, 150, 1, 1, skill, 0
  end
end

-- The parts of the game that groups 4 and 5 of the change need: what is gathered and looted, the map, the pin, what is
-- tracked and the marker
local function addJourney(game, globals, after)
  -- Where the character is, in yards on a continent. The game gives them as x, y, height and continent, and nothing in
  -- an instance. game.position: nil if the game does not tell
  game.position = { x = -6846.1, y = -4874.3, continent = 1 }
  function globals.UnitPosition(unit)
    assert(unit == "player")
    if game.position and not game.instance then return game.position.x, game.position.y, 0, game.position.continent end
  end

  -- Spells. Recorded: all events about one cast have its name, and a spell without a target has none in the event. A
  -- cast that the game refuses at once has only the event about that, with a name of its own. The game hides the casts
  -- of others, and those of the player for some spells (docs).
  local casts = 0
  local function newCast()
    casts = casts + 1
    return ("Cast-3-1-1-1-1-%010d"):format(casts)
  end
  local lastCast, lastSpell
  function game.cast(spell, target) -- target: a name, HIDDEN, or nil for none
    lastCast, lastSpell = newCast(), spell
    game.fire("UNIT_SPELLCAST_SENT", "player", target, lastCast, spell)
  end
  function game.interrupt() game.fire("UNIT_SPELLCAST_INTERRUPTED", "player", lastCast, lastSpell, "") end
  function game.fail() game.fire("UNIT_SPELLCAST_FAILED", "player", lastCast, lastSpell) end
  function game.refuse(spell) game.fire("UNIT_SPELLCAST_FAILED", "player", newCast(), spell) end
  function game.castByOther()
    game.fire("UNIT_SPELLCAST_SENT", HIDDEN, HIDDEN, HIDDEN, HIDDEN_NUMBER)
    for _, event in ipairs({ "INTERRUPTED", "FAILED", "CHANNEL_START", "CHANNEL_STOP" }) do
      game.fire("UNIT_SPELLCAST_" .. event, HIDDEN, HIDDEN, HIDDEN_NUMBER)
    end
  end
  -- Fishing: the line stays in the water for 30 seconds or until something bites, and the loot comes after that.
  function game.startLine(spell)
    game.cast(spell or 7620, nil)
    game.fire("UNIT_SPELLCAST_CHANNEL_START", "player", lastCast, lastSpell)
  end
  function game.endLine() game.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", lastCast, lastSpell, "") end

  -- Looting. Recorded: the source of the loot comes seconds after the spell, and LOOT_READY up to twice. The source of
  -- what was fished is always the bobber.
  local loot
  local function getSlot(slot)
    assert(loot and loot.items[slot], "the addon asks for a slot that has no loot")
    return loot.items[slot]
  end
  globals.GetNumLootItems = function() return loot and #loot.items or 0 end
  globals.GetLootSlotLink = function(slot)
    local item = getSlot(slot)
    if rawequal(item, HIDDEN) then return HIDDEN end
    if item ~= "coins" then return ("|cnIQ1:|Hitem:%d::::::::15:::::::::|h[Item]|h|r"):format(item) end
  end
  globals.GetLootSourceInfo = function(slot)
    getSlot(slot)
    if loot.source then return loot.source, 1 end
  end
  globals.IsFishingLoot = function() return loot ~= nil and loot.isFished or false end
  -- items: list of item numbers, HIDDEN and "coins". source: the game's name of the object, HIDDEN, or nil for none
  function game.loot(items, source, isFished, isTwice)
    loot = { items = items, source = source, isFished = isFished }
    game.fire("LOOT_READY", true)
    if isTwice then game.fire("LOOT_READY", true) end
    loot = nil
  end

  -- What the mouse points at in the world. A text is all that the game tells of a pool. kind: a number of
  -- Enum.TooltipDataType, 4 for an object if left out
  globals.C_TooltipInfo = strict("C_TooltipInfo", {
    GetWorldCursor = function() return game.pointed end,
  })
  function game.point(text, kind)
    game.pointed = text and { type = kind or 4, lines = { { leftText = text } } }
    game.fire("WORLD_CURSOR_TOOLTIP_UPDATE", text and 1 or 0)
  end
  -- What the character has in its main hand, slot 16: a number of ITEMS, nil for nothing. Fishing poles are weapons of
  -- their own kind (the client's table Item).
  local ITEMS = { [6256] = { 2, 20 }, [6365] = { 2, 20 }, [2361] = { 2, 5 } }
  globals.INVSLOT_MAINHAND = 16
  globals.GetInventoryItemID = function(unit, slot)
    assert(unit == "player" and slot == 16, "the addon asks for another slot")
    return game.mainHand
  end
  globals.C_Item.GetItemInfoInstant = function(item)
    local classes = assert(ITEMS[item], "an item that this test does not know")
    return item, "Weapon", "", "INVTYPE_2HWEAPON", 1, classes[1], classes[2]
  end

  -- The map: one for each continent, 20,000 yards wide and high. game.noPin: a map that takes no pin
  local pin, tracked -- tracked: "pin", the number of a quest, or a text for anything else
  game.quests = {}
  globals.CreateVector2D = function(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
  end
  globals.UiMapPoint = strict("UiMapPoint", {
    CreateFromVector2D = function(map, position, z) return { uiMapID = map, position = position, z = z } end,
  })
  -- The one about the pin comes while it is set. The one about tracking comes later or never, and may be joined.
  local isTold = true
  local function tellTracking()
    if not isTold or game.tellsNoTracking then return end
    isTold = false
    after(0, function()
      isTold = true
      game.fire("SUPER_TRACKING_CHANGED")
    end)
  end
  local function track(what)
    if tracked == what then return end
    tracked = what
    tellTracking()
  end
  local function setPin(point)
    pin = point
    game.fire("USER_WAYPOINT_UPDATED")
  end
  globals.C_Map = strict("C_Map", {
    GetBestMapForUnit = function(unit)
      assert(unit == "player")
      return game.position.continent
    end,
    GetMapPosFromWorldPos = function(continent, position, map)
      map = map or continent
      local x, y = 0.5 - position.y / 20000, 0.5 - position.x / 20000
      if map == continent and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return map, globals.CreateVector2D(x, y) end
    end,
    CanSetUserWaypointOnMap = function() return not game.noPin end,
    HasUserWaypoint = function() return pin ~= nil end,
    GetUserWaypoint = function() return copy(pin) end,
    SetUserWaypoint = function(point)
      assert(point.uiMapID and point.position, "no point")
      if game.noPin then return false end
      setPin(copy(point))
      return true
    end,
    ClearUserWaypoint = function() if pin then setPin(nil) end end, -- what is tracked stays, although nothing is there
  })
  globals.C_SuperTrack = strict("C_SuperTrack", {
    GetSuperTrackedQuestID = function() return type(tracked) == "number" and tracked or nil end,
    IsSuperTrackingAnything = function() return tracked ~= nil end,
    IsSuperTrackingQuest = function() return type(tracked) == "number" end,
    IsSuperTrackingUserWaypoint = function() return tracked == "pin" end,
    SetSuperTrackedQuestID = function(quest)
      assert(type(quest) == "number")
      track(quest ~= 0 and quest or nil)
    end,
    SetSuperTrackedUserWaypoint = function(isTracked)
      assert(type(isTracked) == "boolean")
      if isTracked then track("pin") elseif tracked == "pin" then track(nil) end
    end,
  })
  globals.C_QuestLog = strict("C_QuestLog", {
    GetLogIndexForQuestID = function(quest) return game.quests[quest] and 1 or nil end,
  })
  -- What the player does with the map and with the list of quests. what: as tracked above
  function game.setOwnPin(x, y)
    setPin({ uiMapID = game.position.continent, position = globals.CreateVector2D(x, y) })
    if tracked == "pin" then track(nil) end -- recorded: a new pin of the player is not tracked
  end
  function game.track(what) track(what) end
  function game.getPin() return pin end
  function game.getTracked() return tracked end

  -- The marker. Its frame comes about two seconds after something is tracked, and nothing says when it has a position.
  game.marker = { hasPosition = true, isClamped = false }
  globals.C_Navigation = strict("C_Navigation", {
    GetFrame = function() return game.marker.frame end,
    HasValidScreenPosition = function() return tracked ~= nil and game.marker.hasPosition end,
    WasClampedToScreen = function() return game.marker.isClamped end,
  })
  function game.showMarker(frame)
    game.marker.frame = frame
    game.fire(frame and "NAVIGATION_FRAME_CREATED" or "NAVIGATION_FRAME_DESTROYED")
  end
end

-- A login with what disk holds. Loads the files and tells the addon, as the game does.
-- character: { skills, uiScale, textScale, isInFight, hasGamepad, files }, each can be left out. skills: list of the
-- numbers of its professions. files: the files to load, those for the full beam if left out
function world.login(disk, character)
  character = character or {}
  local game = {
    sounds = {}, now = 1000, zone = "The Barrens",
    isInFight = character.isInFight or false, hasGamepad = character.hasGamepad or false,
    skills = character.skills or { 182, 186 },
  }
  local function getTime() return game.now end
  local after, callBack = standIns.newAfter(getTime)

  -- Frames

  local created, Own, createFrame = standIns.newFrames(game)
  local uiScale = character.uiScale or 1
  local uiParent = createFrame()
  uiParent:SetScale(uiScale)
  uiParent:SetSize(world.SCREEN_WIDTH / uiScale, world.SCREEN_HEIGHT / uiScale)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  standIns.addLetters(Own, getLineHeight, LETTER_WIDTH)
  game.uiParent, game.created, game.edgesOf = uiParent, created, edgesOf

  for _, name in ipairs({ "CreateTexture", "CreateFontString" }) do
    local create = Own[name]
    Own[name] = function(self, objectName, layer, template, subLevel)
      local region = create(self, objectName, layer, template)
      region.isRegion, region.layer, region.subLevel = true, layer or "ARTWORK", subLevel or 0
      return region
    end
  end
  function Own:SetTexture(file) self.file, self.atlas = file, nil end
  function Own:SetAtlas(atlas) self.file, self.atlas = nil, atlas end
  function Own:SetRotation(radians) self.rotation = radians end
  function Own:SetGradient(orientation, from, to)
    assert(self.color, "a gradient without a picture below it")
    self.gradient = ("%s %s %s"):format(orientation, from.a, to.a)
  end
  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:RegisterUnitEvent(event, unit) self.events[event] = unit end -- hears it only for this unit
  function Own:SetIgnoreParentAlpha(ignores) self.ignoresAlpha = ignores end
  function Own:SetIgnoreParentScale(ignores) self.ignoresScale = ignores end
  function Own:SetUsingParentLevel(uses) self.usesParentLevel = uses end
  local getFrameLevel, getEffectiveScale = Own.GetFrameLevel, Own.GetEffectiveScale
  function Own:GetFrameLevel()
    if self.usesParentLevel then return self.parent:GetFrameLevel() end
    return getFrameLevel(self)
  end
  function Own:GetEffectiveScale()
    if self.ignoresScale then return self:GetScale() end
    return getEffectiveScale(self)
  end

  -- Motions. A group runs until its last one has ended. game.pass ends it.
  local running = {}
  function Own:SetStartDelay(seconds) self.startDelay = seconds end
  function Own:SetEndDelay(seconds) self.endDelay = seconds end
  function Own:SetDuration(seconds) self.duration = seconds end
  function Own:SetSmoothing(smoothing) self.smoothing = smoothing end
  function Own:SetToFinalAlpha(keeps) self.keepsAlpha = keeps end
  function Own:SetScaleFrom(x, y) self.from = x .. " " .. y end
  function Own:SetScaleTo(x, y) self.to = x .. " " .. y end
  function Own:SetFromAlpha(alpha) self.from = alpha end
  function Own:SetToAlpha(alpha) self.to = alpha end
  function Own:SetOrigin(point, x, y) self.origin = ("%s %s %s"):format(point, x, y) end
  local createAnimation = Own.CreateAnimation
  function Own:CreateAnimation(kind)
    local motion = createAnimation(self)
    motion.kind = kind
    self.motions = self.motions or {}
    table.insert(self.motions, motion)
    return motion
  end
  function Own:Play()
    self.plays, self.playedAt, running[self] = (self.plays or 0) + 1, game.now, true
  end
  function Own:Restart() self:Play() end
  function Own:Stop() running[self] = nil end
  local function endMotions()
    for group in pairs(running) do
      local seconds = 0
      for _, motion in ipairs(group.motions) do
        seconds = math.max(seconds, (motion.startDelay or 0) + motion.duration + (motion.endDelay or 0))
      end
      if game.now >= group.playedAt + seconds then
        running[group] = nil
        for _, motion in ipairs(group.motions) do
          if group.keepsAlpha and motion.kind == "Alpha" then group.parent.alpha = motion.to end
        end
      end
    end
  end
  function game.isRunning(group) return running[group] or false end

  -- Nameplates. The game reuses them, and it gives one to an object only while its settings allow that.

  local plates, tokens = {}, {}
  local function isOnPlate(object)
    while object do
      if plates[object] then return true end
      for _, anchor in pairs(rawget(object, "points") or {}) do
        if isOnPlate(anchor.relativeTo) then return true end
      end
      object = object.parent
    end
    return false
  end
  game.isOnPlate = isOnPlate
  local isLooking = false -- while the test itself measures
  local function forbid(name)
    return function()
      if not isLooking then error("the addon asks a nameplate for " .. name, 2) end
    end
  end
  for _, name in ipairs({ "GetLeft", "GetRight", "GetTop", "GetBottom", "GetWidth", "GetHeight", "GetSize", "GetRect",
    "GetCenter", "GetScaledRect", "GetStringWidth", "GetStringHeight", "GetUnboundedStringWidth", "GetPoint",
    "GetUnboundedStringWidthForText", "GetWrappedWidth", "IsMouseOver" }) do
    local ask = Own[name]
    Own[name] = function(self, ...)
      if not isLooking and isOnPlate(self) then error("the addon measures something on a nameplate: " .. name, 2) end
      return ask(self, ...)
    end
  end
  for index = 1, 3 do
    local token = "nameplate" .. index
    -- Its lower edge is where the object stands on the ground. Edges in units of its own scale
    local plate = { x = 300 + 200 * index, foot = 250 + 40 * index }
    local members = {
      parent = false, -- in front of the world, not of the interface
      GetEffectiveScale = function()
        forbid("its scale")()
        return PLATE_SCALE
      end,
      GetFrameLevel = function() return PLATE_LEVEL end, IsVisible = function() return plate.token ~= nil end,
    }
    for name, get in pairs({
      GetLeft = function() return plate.x - 60 end, GetRight = function() return plate.x + 60 end,
      GetTop = function() return plate.foot + 45 end, GetBottom = function() return plate.foot end,
    }) do
      members[name] = function()
        forbid("an edge")()
        return get() / PLATE_SCALE
      end
    end
    for _, name in ipairs({ "GetWidth", "GetHeight", "GetSize", "GetRect", "GetCenter", "GetPoint" }) do
      members[name] = forbid("a size or a place")
    end
    plate.frame = strict(token, members)
    plates[plate.frame] = plate
    tokens[token] = plate
  end

  -- Lets the test look at edges, also of what hangs on a plate. Returns left, right, top and bottom on the screen.
  function game.see(object)
    isLooking = true
    local edges = { edgesOf(object) }
    isLooking = false
    return unpack(edges)
  end

  local function hasPlate(object)
    local isOn = tonumber(game.getSetting("SoftTargetInteract")) == (game.hasGamepad and 1 or 3)
    return object and isOn and tonumber(game.getSetting("SoftTargetIconGameObject")) == 1
      and object.yards <= math.min(PLATE_YARDS, tonumber(game.getSetting("SoftTargetInteractRange")))
      and (not object.isBehind or tonumber(game.getSetting("SoftTargetInteractArc")) == 2)
  end
  local shown -- the token of the plate of the picked object
  local nextPlate = 1
  local function updatePlate()
    local picked = hasPlate(game.picked) and game.picked or nil
    local old = shown
    if (old and tokens[old].object) == picked then return end
    local function takeOld()
      if not old then return end
      game.fire("NAME_PLATE_UNIT_REMOVED", old)
      tokens[old].object, tokens[old].token = nil, nil
    end
    if not game.addsFirst then takeOld() end
    shown = nil
    if picked then
      shown = "nameplate" .. nextPlate
      nextPlate = nextPlate % 3 + 1
      tokens[shown].object, tokens[shown].token = picked, shown
      game.fire("NAME_PLATE_UNIT_ADDED", shown)
    end
    if game.addsFirst then takeOld() end
  end
  -- What the Interact Key would use from now on, nil for nothing.
  -- object: { name, id, yards, cursor, isPerson, isBehind }. cursor: the name of its picture, as in FILE_IDS
  function game.pick(object)
    if object then object.yards = object.yards or 10 end
    game.picked = object
    updatePlate()
  end
  function game.getPlate() return shown and tokens[shown] end

  -- What of ours the player sees, as a list of the pictures and texts with their edges
  function game.listSeen()
    local seen = {}
    for _, object in ipairs(created) do
      if rawget(object, "isRegion") and object:IsVisible() and isOnPlate(object) then
        local left, right, top, bottom = game.see(object)
        local alpha, part = 1, object
        while part do
          if plates[part] then
            alpha = alpha * PLATE_ALPHA
            break
          end
          alpha = alpha * (part.alpha or 1)
          if part.ignoresAlpha then break end
          part = part.parent
        end
        table.insert(seen, { object = object, left = left, right = right, top = top, bottom = bottom, alpha = alpha,
          level = object.parent:GetFrameLevel() })
      end
    end
    return seen
  end

  -- The game

  local function objectOf(unit)
    local plate = assert(tokens[unit], "the addon asks about a unit that this test does not know")
    return assert(plate.object, "the addon asks about a unit that is gone")
  end
  -- Values as the client gives them: type tells what they are, but nothing may touch a hidden one.
  local function getType(value)
    if rawequal(value, HIDDEN) then return "string" end
    if rawequal(value, HIDDEN_NUMBER) then return "number" end
    return type(value)
  end
  local function hide(what, text)
    if game.hides and game.hides:find(what, 1, true) then return HIDDEN end
    return text
  end
  local callbacks = {}
  local function doNothing() end
  local bagWindow = standIns.newBagWindow("bag window", { IsVisible = function() return false end })
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = getType, tonumber = tonumber, select = select, unpack = unpack,
    table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, GetTime = getTime, GetFontInfo = getFontInfo,
    C_Timer = strict("C_Timer", { After = after }),
    UISpecialFrames = {}, SlashCmdList = {}, NORMAL_FONT_COLOR = GOLD,
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func
      end,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.textScale end }),
    CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end,
    issecretvalue = function(value)
      standIns.refuseNil(value)
      return isHidden(value)
    end,

    -- What UI.lua and Signs.lua want to know while they load
    ContainerFrameCombinedBags = bagWindow, NUM_CONTAINER_FRAMES = 0,
    Enum = strict("Enum", {
      ItemClass = { Weapon = 2, Key = 13 }, ItemWeaponSubclass = { Fishingpole = 20 },
      TooltipDataType = { Item = 0, Object = 4 },
    }),
    C_Item = { GetItemClassInfo = standIns.getItemClassInfo },
    TooltipDataProcessor = { AddTooltipPostCall = doNothing }, hooksecurefunc = doNothing,
    ItemButtonUtil = { Event = {}, RegisterCallback = doNothing },

    InCombatLockdown = function() return game.isInFight end,
    UnitIsDeadOrGhost = function(unit) assert(unit == "player") return game.isDead or false end,
    UnitOnTaxi = function(unit) assert(unit == "player") return game.isFlying or false end,
    GetInstanceInfo = function()
      if game.instance then return unpack(game.instance) end
      return "Kalimdor", "none"
    end,
    GetRealZoneText = function() return game.zone end,

    UnitIsGameObject = function(unit) return not objectOf(unit).isPerson end,
    UnitName = function(unit) return hide("name", objectOf(unit).name), nil end,
    UnitGUID = function(unit)
      local object = objectOf(unit)
      if not object.id then return nil end
      local kind = object.isPerson and "Creature" or "GameObject"
      return hide("number", ("%s-0-6783-1-5-%d-00004D2F6B"):format(kind, object.id))
    end,
    C_NamePlate = strict("C_NamePlate", {
      GetNamePlateForUnit = function(unit)
        assert(tokens[unit], "the addon asks for the plate of another unit")
        return not game.hidesPlate and tokens[unit].token and tokens[unit].frame or nil
      end,
    }),
    -- game.cursorAs: whether the picture can be read back as "number", "path" or "atlas". "nothing": the game sets none
    SetUnitCursorTexture = function(texture, unit, style, includesLow, prefersGamepad)
      assert(style == nil and includesLow == true and prefersGamepad == false, "another picture is asked for")
      assert(not isOnPlate(texture) and not texture:IsVisible(), "the player sees the picture of the cursor")
      local cursor = objectOf(unit).cursor
      if not cursor or game.cursorAs == "nothing" then return false end
      texture:SetTexture("cursor")
      texture.cursor = cursor
      return true
    end,
    GetFileIDFromPath = function(path)
      local id = FILE_IDS[path:match("^Interface\\Cursor\\(%a+)$")]
      return assert(id, "the game has no file " .. path)
    end,
  }
  -- What the texture shows of the last cursor, until another picture is set
  local function readCursor(as, get)
    return function(texture)
      if texture.file ~= "cursor" then return nil end
      return (game.cursorAs or "number") == as and get(texture.cursor) or nil
    end
  end
  Own.GetTextureFileID = readCursor("number", function(cursor) return FILE_IDS[cursor] end)
  Own.GetTextureFilePath = readCursor("path", function(cursor) return "Interface\\Cursor\\" .. cursor .. ".blp" end)
  Own.GetAtlas = readCursor("atlas", function(cursor) return "Crosshair_" .. cursor .. "_64" end)
  for _, name in ipairs({
    "AUCTION_CATEGORY_WEAPONS", "ARMOR", "BAG_FILTER_CONSUMABLES", "BAG_FILTER_REAGENTS", "AUCTION_CATEGORY_RECIPES",
    "BAG_FILTER_QUEST_ITEMS", "HUD_EDIT_MODE_BAGS_LABEL",
  }) do
    globals[name] = name
  end

  world.addProfessions(game, globals)
  local settings, late = world.addSettings(game, globals, disk.settings, updatePlate)
  addJourney(game, globals, after)
  globals.C_Item = strict("C_Item", globals.C_Item)

  -- Loading

  local writable = { BaggregateDB = true, BaggregateCharacterDB = true, SLASH_BAGGREGATE1 = true }
  for _, name in pairs(standIns.readToc().entry) do writable[name] = true end
  local environment = strict("_G", globals, writable)
  globals._G = environment
  game.textScale = character.textScale or 1
  local ns = { startPriceRow = doNothing, drawOptions = doNothing }
  game.ns, game.globals = ns, globals
  standIns.loadFiles(game, { files = character.files or {
    "Zones.lua", "Nodes.lua", "Gathering.lua", "UI.lua", "Signs.lua", "Beams.lua", "NearBeam.lua",
  } }, environment, ns)
  -- The client allows no hidden value as a key, and a plain table would only have nothing for it.
  for _, name in ipairs({ "GATHER_SPELLS", "FISHING_SPELLS", "POOL_ITEMS" }) do
    setmetatable(ns[name], {
      __index = function(_, key) assert(not isHidden(key), "the addon looks up a hidden value") end,
    })
  end

  function game.fire(event, ...)
    local unit = ...
    for index = 1, #created do
      local frame = created[index]
      local heard = frame.events[event]
      if heard == true or heard and rawequal(heard, unit) then frame.scripts.OnEvent(frame, event, ...) end
    end
  end
  -- Lets time pass, in steps of a tenth of a second
  function game.pass(seconds)
    for _ = 1, math.floor(seconds * 10 + 0.5) do
      game.now = game.now + 0.1
      callBack()
      endMotions()
    end
  end
  function game.setTextScale(scale)
    game.textScale = scale
    globals.EventRegistry:TriggerEvent("TextSizeManager.OnTextScaleUpdated")
  end

  -- The end of the event comes after the game allows everything again.
  function game.startFight()
    game.fire("PLAYER_REGEN_DISABLED")
    game.isInFight = true
  end
  function game.endFight()
    game.isInFight = false
    game.fire("PLAYER_REGEN_ENABLED")
  end

  -- The end: logout and reload save what there is. A crash saves nothing of the addon. Whether the game has kept the
  -- settings by then nobody has recorded, so a test can try both.
  function game.logout()
    game.fire("PLAYER_LOGOUT")
    disk.saved, disk.settings, disk.late = copy(globals.BaggregateDB), copy(settings), late
  end
  function game.crash(losesSettings)
    if not losesSettings then disk.settings = copy(settings) end
    disk.late = {}
  end

  globals.BaggregateDB = copy(disk.saved)
  game.fire("ADDON_LOADED", "Baggregate")
  for _, name in ipairs(disk.late) do game.fire("CVAR_UPDATE", name, settings[name]) end -- of the logout before
  disk.late = {}
  game.fire("PLAYER_LOGIN")
  game.fire("PLAYER_ENTERING_WORLD", false, true)
  function game.getSaved() return globals.BaggregateDB end
  return game
end

return world

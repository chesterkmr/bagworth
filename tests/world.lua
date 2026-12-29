-- Stand-ins for the world around the character, for the tests of the light beam and of the places where the player has
-- gathered: the object that the Interact Key would use with its nameplate, the settings of the game that decide about
-- it, the professions, what is tracked, fights, and what is gathered and looted, and for the radar the minimap with all
-- that hangs on it. See research.md of mark-gathering-nodes for where each comes from. Every part says how sure it is:
--   Seen on 2026-12-29: with this addon in the game.
--   Measured, recorded: by others in the game.
--   Not seen in the game: only read, in the client's source, its docs or a wiki, or assumed. Such a stand-in can be
--     wrong, and then the addon fails although every test passes. One of them said that the picture of the cursor can
--     be read back. Before a first release each of them needs a line for the chat, see lessons.md of the skill
--     wow-addon-development.
-- Stops the test when the addon measures a nameplate or anything on one, writes a field of a plate, hooks it, touches a
-- value that the game hides, writes another setting than those that it borrows, or a protected one in a fight. What it
-- may not do with the minimap is above addMinimap.
-- Loads the shared files of the addon with it, so that the beam is drawn with the real functions of UI.lua and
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
local HIDDEN, HIDDEN_NUMBER, HIDDEN_YES = newHidden(), newHidden(), newHidden() -- the last one is a yes or a no
world.HIDDEN, world.HIDDEN_NUMBER = HIDDEN, HIDDEN_NUMBER
local function isHidden(value)
  return rawequal(value, HIDDEN) or rawequal(value, HIDDEN_NUMBER) or rawequal(value, HIDDEN_YES)
end

-- The settings of the game, with their defaults from the client dump, CVars.lua:1452-1463, 1052, 1059 and 1336
local DEFAULTS = {
  SoftTargetInteract = "1", SoftTargetIconGameObject = "0", SoftTargetInteractRange = "10.000000",
  SoftTargetInteractArc = "0",
  rotateMinimap = "0", minimapZoom = "0", minimapInsideZoom = "0",
}
world.DEFAULTS = DEFAULTS
local IS_PROTECTED = { SoftTargetInteract = true, SoftTargetInteractRange = true }
local IS_READ_ONLY = { minimapZoom = true, minimapInsideZoom = true } -- for the addon
-- What the game puts over them with the interface for gamepads: Blizzard_Gamepad/Core.lua:21-31. Not seen in the game
local GAMEPAD = {
  SoftTargetInteract = "1", SoftTargetIconGameObject = "1", SoftTargetInteractRange = "20",
  SoftTargetInteractArc = "1",
}
-- Capital letters make no difference to the game, and a recorded event had "softTargetInteract".
local NAMES = {}
for name in pairs(DEFAULTS) do NAMES[name:lower()] = name end

local PLATE_YARDS = 15.4 -- as far as a plate was measured, whatever the settings say
local PLATE_ALPHA, PLATE_SCALE, PLATE_LEVEL = 0.3, 0.7, 3 -- a plate that comes is faint at first (measured)
world.PLATE_LEVEL = PLATE_LEVEL
-- The game's icon is on this layer (Blizzard_NamePlates.xml:261-271). By the XML it is one level above its plate, but
-- on 2026-12-29 a column of ours on the same layer covered it. So the tests go by the layers alone.
world.ICON_LAYER = "ARTWORK"

local function copy(value)
  if type(value) ~= "table" then return value end
  local copied = {}
  for key, part in pairs(value) do copied[key] = copy(part) end
  return copied
end

-- All herbs and veins of the client by the number of the object, as they were looked up on 2026-12-29: first those that
-- several collections have, then those of one. The sources are in the head of Gathering.lua. They are written out here
-- once more, so that the tests find a number that is missing or wrong there.
world.NODES = {
  herb = {
    1617, 1618, 1619, 1620, 1621, 1622, 1623, 1624, 1628, 2041, 2042, 2043, 2044, 2045, 2046, 2866, 3724, 3725, 3726,
    3727, 3729, 3730, 142140, 142141, 142142, 142143, 142144, 142145, 176583, 176584, 176586, 176587, 176588, 176589,
    176636, 176637, 176638, 176639, 176640, 176641, 176642, 180164, 180165, 566786, 566788, 656160, 656161, 657380,
    657382, 657383, 657384, 657385, 657386, 657387, 657388, 657389, 657390, 657391, 657392, 657393, 657394, 657395,
    657396, 657397, 657398, 657399, 657400, 657401, 657402, 657403, 657404, 657405, 657406, 657408, 657409, 657410,
    657411, 657454, 657455, 657456, 657457, 657458, 657459, 657460, 657461, 657462, 657463, 657464, 657465, 657466,
    657467, 657468, 180166, 180167, 180168, 183046, 439557, 439627, 439762, 439810, 654624,
  },
  ore = {
    324, 1731, 1732, 1733, 1734, 1735, 2040, 2047, 2054, 2055, 3763, 3764, 73940, 73941, 103711, 103713, 105569,
    123309, 123310, 123848, 150079, 150080, 150081, 150082, 165658, 175404, 176643, 176645, 177388, 181068, 181069,
    181108, 181109, 562111, 566779, 656332, 656333, 1610, 1667, 2653, 19903, 73939, 103709, 103710, 103712, 103714,
    176644, 180215, 439558, 439628, 439778, 439815,
  },
}

-- What the game keeps from one login to the next.
-- settings: [name] = value where the player has another than the default
function world.newDisk(settings)
  local disk = {
    settings = copy(DEFAULTS), late = {},
    hasQuestAreas = true, -- the filter of the minimap for them
    layout = { size = 100, dots = 100, isTurning = false }, -- the minimap in Edit Mode, in percent
    leavesTurning = false, -- true for a game that leaves rotateMinimap at a login as it was at the end
  }
  for name, value in pairs(settings or {}) do
    assert(DEFAULTS[name], name)
    disk.settings[name] = value
  end
  return disk
end

-- The next login is with this character of the same account. What the game keeps for each of them: our table for the
-- character, both zooms of the minimap, and which areas it shows (CVars.lua:1052, 1059 and 1056 of the dump). The other
-- settings count for all. In Edit Mode each has a layout of its own here, as the player can choose there. Two that
-- share one are the easier case. name: any text, "first" for the one that began
function world.changeCharacter(disk, name)
  disk.others, disk.character = disk.others or {}, disk.character or "first"
  disk.others[disk.character] = { saved = disk.savedCharacter, outside = disk.settings.minimapZoom,
    inside = disk.settings.minimapInsideZoom, hasQuestAreas = disk.hasQuestAreas, layout = disk.layout }
  local own = disk.others[name] or { outside = "0", inside = "0", hasQuestAreas = true,
    layout = { size = 100, dots = 100, isTurning = false } }
  disk.layout = own.layout
  disk.character, disk.savedCharacter, disk.hasQuestAreas = name, own.saved, own.hasQuestAreas
  disk.settings.minimapZoom, disk.settings.minimapInsideZoom = own.outside, own.inside
end

-- The settings of the game, for the globals of a test. The event about a change comes while it is written, and can come
-- once more much later (measured). That the game refuses a protected one in a fight is read in its docs, not seen in
-- the game.
-- game: needs fire, and gets set, sendLate, readSettings, getSetting, blocked, writes, asked and refuses. It can have
-- hasGamepad, beforeWrite and callMap. globals: needs InCombatLockdown. onChange: runs after each change, nil for
-- nothing
-- Returns the settings, and the names of those that have changed, for sendLate.
function world.addSettings(game, globals, saved, onChange)
  local settings, late = copy(saved or DEFAULTS), {}
  game.blocked, game.writes, game.asked, game.refuses = 0, {}, {}, {}

  local function find(name) return assert(NAMES[name:lower()], "the addon asks for another setting: " .. name) end
  function game.getSetting(name)
    if game.hasGamepad and GAMEPAD[name] then return GAMEPAD[name] end
    return settings[name]
  end
  function game.set(name, value) -- by the player, another addon or the game itself
    settings[name] = value
    game.fire("CVAR_UPDATE", name:gsub("^S", "s"), value)
    table.insert(late, name)
    if onChange then onChange(name) end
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
      if name == "rotateMinimap" then game.callMap("GetCVar") end
      return game.getSetting(find(name))
    end,
    GetCVarDefault = function(name) return DEFAULTS[find(name)] end,
    SetCVar = function(name, value)
      name = find(name)
      assert(not IS_READ_ONLY[name], "the addon changes a setting that it does not borrow")
      assert(type(value) == "string", "a setting is a text")
      if name == "rotateMinimap" then
        return game.callMap("SetCVar", function() if settings[name] ~= value then game.set(name, value) end end)
      end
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
-- seventh value is the number of the skill (seen on 2026-12-29).
-- game.skills: list of those numbers, which a test can change. game.fishing: the number of Fishing, 356 if left out,
-- and false for a character without it
function world.addProfessions(game, globals)
  function globals.GetProfessions()
    return game.skills[1] and 6, game.skills[2] and 7, nil, game.fishing ~= false and 9 or nil, nil
  end
  function globals.GetProfessionInfo(index)
    local skill = assert(({ [6] = game.skills[1], [7] = game.skills[2], [9] = game.fishing or 356 })[index],
      "no such profession")
    return "Profession " .. index, 1, 75, 150, 1, 1, skill, 0
  end
end

-- An error that a test has ordered. The error handler of the game takes it, and everything else counts as a mistake of
-- the addon, see addMinimap.
local PLANNED = "a planned error"
function world.raisePlanned(name) error(PLANNED .. " in " .. name, 0) end

-- The four ways in which something can answer that nobody has seen in the game. name: of the call
-- answer: nil for as the docs say, or "nothing", "hidden" or "error". value: what the docs say
function world.answer(name, answer, value)
  if answer == "nothing" then return nil end
  if answer == "error" then world.raisePlanned(name) end
  if answer == "hidden" then return type(value) == "boolean" and HIDDEN_YES or HIDDEN end
  return value
end

-- The skills, for the globals of a test, and the refusals of the game. Measured by others on an older build, see
-- research.md of add-skill-to-beam. Not seen in the game by us.
-- game.ranks: [182 or 186] = { rank, most, bonus, name }, nil for a skill that the character does not have. At first
--   there is none, so that a test sees the beam without its second line.
-- game.skillAnswer: how the game answers, see world.answer. game.changeSkill: gets the table of an answer, and can
--   change it
local function addSkills(game, globals)
  local WORDS = { [182] = "Herbalism", [186] = "Mining" }
  game.ranks, game.skillQuestions = {}, 0
  globals.C_SkillInfo = strict("C_SkillInfo", {
    GetSkillLineInfoByID = function(id)
      assert(WORDS[id], "the addon asks for another skill")
      game.skillQuestions = game.skillQuestions + 1
      local own = game.ranks[id]
      local info = own and { skillID = id, name = own[4] or WORDS[id], rank = own[1], maxRank = own[2] or 300,
        modifier = own[3] or 0, tempPoints = 0 }
      if info and game.changeSkill then game.changeSkill(info) end
      return world.answer("GetSkillLineInfoByID", game.skillAnswer, info)
    end,
  })
  function game.learn(id, rank, most, bonus, name) -- the event comes with each point
    game.ranks[id] = { rank, most, bonus, name }
    game.fire("SKILL_LINES_CHANGED")
  end
  globals.ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI = "Requires %s %d"
  function game.showError(message) game.fire("UI_ERROR_MESSAGE", 291, message) end
  -- Whether anything of the addon listens to this event
  function game.isHeard(event)
    for _, frame in ipairs(game.created) do if frame.events[event] then return true end end
    return false
  end
end

-- The addon GatherMate2 and the maps of the game, for the globals of a test. Not seen in the game, neither of the two.
-- Written from research.md and decision 15 of add-skill-to-beam and not from the addon, whose license is not clear, see
-- the head of GatherMate.lua. So all places, their numbers and the way in which a place is coded here are made up. Only
-- the four numbers for a rare find are its own.
-- game.mate: isInstalled, isLoading and isLoaded, how the game has it. At first it is not installed.
--   zones: [map] = { ["Herb Gathering"] = { { right, down, number }, ... }, Mining = ..., Fishing = ... }
--   hidden: [number] = true for what the player has hidden there. names: [name of a node] = number
--   fails: [name of a function] = true to raise an error, or for GetNodesForZone a number: after so many places
--   lacks: [name of a function] = true for a version without it. hasNoGlobal: true for one without its table
--   answers: [name of a function] = what it returns instead
--   counts: [name of a function] = how often it was asked
-- game.zoneMap: the number of the map on which the character is, nil for none, HIDDEN_NUMBER or "error"
-- game.maps: [number] = { continent, north, west, height, width }: where its upper left corner is and how large it is
function world.addMate(game, globals)
  local mate = { zones = {}, hidden = {}, names = {}, fails = {}, lacks = {}, answers = {}, counts = {} }
  game.mate = mate
  local function count(name)
    mate.counts[name] = (mate.counts[name] or 0) + 1
    if mate.fails[name] == true then world.raisePlanned(name) end
  end
  local function encode(place) return math.floor(place[1] * 5000 + 0.5) * 7001 + math.floor(place[2] * 5000 + 0.5) end
  local functions = {
    GetNodesForZone = function(self, map, kind, ignoresHidden)
      assert(self == globals.GatherMate2 and ignoresHidden == nil, "GatherMate2 is asked in another way")
      assert(({ ["Herb Gathering"] = true, Mining = true, Fishing = true })[kind], "a kind that it does not have")
      count("GetNodesForZone")
      if mate.answers.GetNodesForZone then return unpack(mate.answers.GetNodesForZone) end
      local list = (mate.zones[map] or {})[kind] or {}
      local index = 0
      return function()
        repeat index = index + 1 until not list[index] or not mate.hidden[list[index][3]]
        if type(mate.fails.GetNodesForZone) == "number" and index > mate.fails.GetNodesForZone then
          world.raisePlanned("the list")
        end
        if list[index] then return encode(list[index]), list[index][3] end
      end
    end,
    DecodeLoc = function(self, code)
      assert(self == globals.GatherMate2, "GatherMate2 is asked in another way")
      count("DecodeLoc")
      if mate.answers.DecodeLoc then return unpack(mate.answers.DecodeLoc, 1, 2) end
      return math.floor(code / 7001) / 5000, code % 7001 / 5000
    end,
    GetIDForNode = function(self, kind, name)
      assert(self == globals.GatherMate2 and type(kind) == "string", "GatherMate2 is asked in another way")
      count("GetIDForNode")
      if mate.answers.GetIDForNode then return unpack(mate.answers.GetIDForNode) end
      return mate.names[name]
    end,
  }
  globals.GatherMate2 = setmetatable({}, {
    __index = function(_, name)
      assert(mate.isLoaded, "GatherMate2 is asked before it has loaded")
      if mate.hasNoGlobal then error("attempt to index global 'GatherMate2' (a nil value)", 0) end
      if mate.lacks[name] then return nil end
      return assert(functions[name], "the addon asks GatherMate2 for " .. tostring(name))
    end,
    __newindex = function() error("the addon writes into GatherMate2", 2) end,
  })
  function mate.run() mate.isInstalled, mate.isLoaded = true, true end

  local others = rawget(globals, "C_AddOns")
  globals.C_AddOns = strict("C_AddOns", {
    IsAddOnLoaded = function(name)
      if name ~= "GatherMate2" then return others.IsAddOnLoaded(name) end
      return mate.isLoaded or mate.isLoading or false, mate.isLoaded or false
    end,
    DoesAddOnExist = function(name) return others.DoesAddOnExist(name) end,
    GetAddOnEnableState = function(...) return others.GetAddOnEnableState(...) end,
  })

  game.maps, game.cornerQuestions = {}, 0
  globals.CreateVector2D = function(x, y) return { x = x, y = y } end
  globals.C_Map = strict("C_Map", {
    GetBestMapForUnit = function(unit)
      assert(unit == "player", "the addon asks for someone else")
      if rawequal(game.zoneMap, "error") then world.raisePlanned("GetBestMapForUnit") end
      return game.zoneMap
    end,
    -- The yards grow to the north and to the west, and the map to the right and down. The lower right corner is said to
    -- be wrong on some maps, so it is here.
    GetWorldPosFromMapPos = function(map, spot)
      game.cornerQuestions = game.cornerQuestions + 1
      local place = game.maps[map]
      if place == "error" then world.raisePlanned("GetWorldPosFromMapPos") end
      if not place then return end -- a map without a place in the world
      local isWrong = spot.x == 1 and spot.y == 1
      return place[1], { x = place[2] - spot.y * place[4] * (isWrong and 2 or 1), y = place[3] - spot.x * place[5] }
    end,
  })
end

-- What the places and the rings of the radar need of the game: where the character is and where it looks, its spells,
-- the loot, what the mouse points at, what is in the main hand, and what is tracked
local function addGathering(game, globals)
  -- Where the character is, in yards on a continent. The game gives them as x, y, height and continent (recorded), and
  -- nothing in an instance (not seen in the game). game.position: nil if the game does not tell
  game.position = { x = -6846.1, y = -4874.3, continent = 1 }
  function globals.UnitPosition(unit)
    assert(unit == "player")
    if game.position and not game.instance then return game.position.x, game.position.y, 0, game.position.continent end
  end
  -- game.direction: where it looks, against the clock from north, nil if the game does not tell. Not seen in the game
  game.direction = 0
  function globals.GetPlayerFacing() return game.direction end

  -- What the game can mark on its minimap, a part of about 30 kinds. Each is a spell or a filter, a number of
  -- Enum.MinimapTrackingFilter (LuaEnum.lua:5630 of the dump, MinimapDocumentation.lua:298-318). Not seen in the game:
  -- the numbers of the spells, that the one that is on says so in active, and the event.
  local tracking = {
    { name = "Auctioneer", type = "other", subType = -1, filterID = 0x1 },
    { name = "Find Fish", type = "spell", spellID = 43308 },
    { name = "Find Herbs", type = "spell", spellID = 2383 }, { name = "Find Herbs", type = "spell", spellID = 8387 },
    { name = "Find Minerals", type = "spell", spellID = 2580 },
    { name = "Find Minerals", type = "spell", spellID = 8388 },
    { name = "Track Humanoids", type = "spell", spellID = 5225 },
    { name = "Mailbox", type = "other", subType = -1, filterID = 0x40 },
    { name = "Quests", type = "other", subType = -1, filterID = 0x10000, active = true }, -- on at first: the default
    -- of minimapTrackedInfov4 is 2162728, which has 0x10000 in it (CVars.lua:1056 of the dump)
  }
  game.tracking = tracking
  globals.C_Minimap = {
    GetNumTrackingTypes = function() return #tracking end,
    GetTrackingInfo = function(index)
      local info = copy(assert(tracking[index], "the addon asks for a kind of tracking that does not exist"))
      info.texture, info.subType, info.active = 1, info.subType or 0, info.active or false
      info.filterID = nil
      return info
    end,
  }
  function game.track(name, isActive) -- a spell by its number, or anything else by its name
    for _, info in ipairs(tracking) do
      if info.spellID == name or info.name == name then info.active = isActive end
    end
    game.fire("MINIMAP_UPDATE_TRACKING")
  end

  -- Spells. Recorded: all events about one cast have its name, and a spell without a target has none in the event. A
  -- cast that the game refuses because another one is in progress has two in the same moment, that it was sent and that
  -- it has quietly failed. Others that are refused have only the one about that. The game hides the casts of others,
  -- and those of the player for some spells (docs, not seen in the game).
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
  function game.refuse(spell, target)
    local cast = newCast()
    game.fire("UNIT_SPELLCAST_SENT", "player", target, cast, spell)
    game.fire("UNIT_SPELLCAST_FAILED_QUIET", "player", cast, spell)
  end
  function game.refuseUnsent(spell, isQuiet)
    game.fire(isQuiet and "UNIT_SPELLCAST_FAILED_QUIET" or "UNIT_SPELLCAST_FAILED", "player", newCast(), spell)
  end
  function game.castByOther()
    game.fire("UNIT_SPELLCAST_SENT", HIDDEN, HIDDEN, HIDDEN, HIDDEN_NUMBER)
    for _, event in ipairs({ "INTERRUPTED", "FAILED", "FAILED_QUIET", "CHANNEL_START", "CHANNEL_STOP" }) do
      game.fire("UNIT_SPELLCAST_" .. event, HIDDEN, HIDDEN, HIDDEN_NUMBER)
    end
  end
  -- Fishing: the line stays in the water for 30 seconds or until something bites, and the loot comes after that.
  function game.startLine(spell)
    game.cast(spell or 7620, nil)
    game.fire("UNIT_SPELLCAST_CHANNEL_START", "player", lastCast, lastSpell)
  end
  function game.endLine() game.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", lastCast, lastSpell, "") end

  -- Looting. Seen on 2026-12-29: the loot of a vein names the object that it is from. Recorded: that comes seconds
  -- after the spell, and LOOT_READY up to twice. The source of what was fished is always the bobber.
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

  -- What the mouse points at in the world. A text is all that the game tells of a pool (recorded). For anything else
  -- nobody has recorded it. kind: a number of
  -- Enum.TooltipDataType, 4 for an object if left out
  globals.C_TooltipInfo = strict("C_TooltipInfo", {
    GetWorldCursor = function() return game.pointed end,
  })
  function game.point(text, kind)
    game.pointed = text and { type = kind or 4, lines = { { leftText = text } } }
    game.fire("WORLD_CURSOR_TOOLTIP_UPDATE", text and 1 or 0)
  end
  -- What the character has in its main hand, slot 16: a number of ITEMS, nil for nothing. Fishing poles are weapons of
  -- their own kind (the client's table Item, not seen in the game).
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
end

-- The minimap with all that hangs on it. Read in the client's source, build 71619, below Interface/AddOns/:
--   MX, MM: Blizzard_Minimap/Mainline/Minimap.xml and .lua. MC: Blizzard_Minimap/Camelot/Minimap.lua
--   EM: Blizzard_EditMode/Shared/. Docs/: Blizzard_APIDocumentationGenerated/. Dump: the client dump
-- Measured, on an older build (research.md): that at alpha 0 the ground of the map goes and its dots stay, that an
-- addon may move the map, and what else is marked so below. Not seen in the game, all the rest. Above all: that the
-- ground is gone while the map is large, that the filter for the areas of quests follows us, and that the player's
-- rotateMinimap may be changed and given back. "Assumed" stands where not even the client's source says something.
-- What the addon does wrong goes into game.mistakes and stops the test at the next event, also if the addon catches
-- the error: it writes a field of a part, hooks it or gives it a script, hides it, gives it another parent or a scale,
-- changes anything of the cluster, the container or the button with the name of the zone, sets an alpha that is neither
-- 0 nor the player's, a zoom that does not exist, or what the character tracks, or makes a call that the game refuses.
-- game.failAt: the number of the call that raises an error, counted by game.calls from the login on, and
--   game.failsAfter whether it does so only after it has worked. game.fails: [name of a call] = true to fail each time.
--   game.raised: how many errors came of that, and game.plannedErrors how many the addon has told of
-- game.hooks: [name of a method] = what another addon does after each call of it on the map
-- game.hidesAnchor, game.usesHybridMap, game.isInterfaceHidden: true or nil. game.tellsZoomAtOnce: whether
--   MINIMAP_UPDATE_ZOOM comes inside SetZoom. By the docs it is a UniqueEvent, so later and only once
--   (MinimapDocumentation.lua:277-282).
local function addMinimap(game, globals, disk, uiParent, after)
  game.mistakes, game.fails, game.hooks = {}, {}, {}
  game.calls, game.raised, game.plannedErrors = 0, 0, 0
  local function complain(text)
    table.insert(game.mistakes, text)
    error(text, 3)
  end
  function game.checkMistakes()
    if game.mistakes[1] then error(table.concat(game.mistakes, "\n"), 2) end
  end
  -- The addon hands on what it has caught.
  function globals.geterrorhandler()
    return function(message)
      if tostring(message):find(PLANNED, 1, true) then
        game.plannedErrors = game.plannedErrors + 1
      else
        table.insert(game.mistakes, "an error of the addon: " .. tostring(message))
      end
    end
  end
  -- Counts a call of the addon, and lets it fail if the test wants that. act: what it does, nil for nothing
  function game.callMap(name, act)
    game.calls = game.calls + 1
    local fails = game.failAt == game.calls or game.fails[name]
    if fails then game.raised = game.raised + 1 end
    if fails and not game.failsAfter then error(PLANNED .. " in " .. name, 0) end
    local results = { (act or function() end)() }
    if fails then error(PLANNED .. " in " .. name, 0) end
    return unpack(results)
  end

  -- The parts. The state of each is kept apart, because the addon may not write a field.
  local states, methods = {}, {}
  -- flags: what it is like at first. key: how its parent names it, nil if it does not
  local function newPart(label, parent, flags, key)
    local part = setmetatable({}, {
      __index = function(self, name)
        local state = states[self]
        if state.keys[name] then return state.keys[name] end
        if methods[name] then return methods[name] end
        complain(("the addon reads %s.%s"):format(label, tostring(name)))
      end,
      __newindex = function(_, name) complain(("the addon writes %s.%s"):format(label, tostring(name))) end,
    })
    local state = { label = label, parent = parent, keys = {}, children = {}, points = {}, alpha = 1, scale = 1,
      isShown = true, width = 10, height = 10, mouse = {} }
    for name, value in pairs(flags or {}) do state[name] = value end
    state.ownAlpha = state.alpha
    states[part] = state
    if states[parent] then
      table.insert(states[parent].children, part)
      if key then states[parent].keys[key] = part end
    end
    return part
  end
  -- A frame is protected if it is so itself, and also if a protected one is its child or hangs on it, for as long as
  -- that is so (wiki, API ScriptRegion IsProtected). Measured: false for the map and its container, true for the
  -- cluster. What makes the cluster so nobody has found.
  local function isProtected(part)
    if states[part].isProtected then return true end
    for other, state in pairs(states) do
      local hangsOnIt = state.parent == part or state.points[1] and state.points[1][2] == part
      if hangsOnIt and isProtected(other) then return true end
    end
    return false
  end
  local function isRefused(part) return globals.InCombatLockdown() and isProtected(part) end

  local function addReader(name, read)
    methods[name] = function(self, ...)
      local arguments = { ... }
      return game.callMap(name, function() return read(states[self], unpack(arguments)) end)
    end
  end
  -- Marked with IsProtectedFunction in Docs/SimpleScriptRegionResizingAPIDocumentation.lua:135, 22, 163 and
  -- SimpleScriptRegionAPIDocumentation.lua:73, 95, 631, 642. FailureMode "ReturnNothing": UISharedDocumentation.lua:45.
  -- The game tells the player about it, ADDON_ACTION_BLOCKED (Blizzard_Game/Mainline/EventRouting.lua:2), so here it
  -- counts as a mistake too. Measured: the map can be moved in a fight as long as nothing protected is on it.
  local PROTECTED = {}
  for _, name in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "EnableMouse", "EnableMouseWheel",
    "SetMouseClickEnabled", "SetMouseMotionEnabled" }) do
    PROTECTED[name] = true
  end
  local map -- the minimap itself
  local function addWriter(name, write)
    methods[name] = function(self, ...)
      local state, arguments = states[self], { ... }
      if state.isReadOnly then complain(("the addon calls %s on %s"):format(name, state.label)) end
      if state.isForbidden then error("Attempted to access forbidden object from code tainted by an AddOn", 0) end
      return game.callMap(name, function()
        if PROTECTED[name] and isRefused(self) then
          table.insert(game.mistakes, ("the game refuses %s on %s, and tells the player"):format(name, state.label))
          return
        end
        write(state, unpack(arguments))
        if self == map and game.hooks[name] then game.hooks[name](unpack(arguments)) end
      end)
    end
  end

  -- What asks: Docs/SimpleScriptRegionResizingAPIDocumentation.lua:52, 65, SimpleScriptRegionAPIDocumentation.lua:276,
  -- 323, 454, 480, 527, 540, SimpleFrameAPIDocumentation.lua:276, 323, 381, 509, 915, 969,
  -- SimpleObjectAPIDocumentation.lua:34. Size and anchor are hidden together ("SecretWhenAnchoringSecret").
  -- A forbidden frame raises an error at whatever an addon calls (SimpleFrameScriptObjectAPIDocumentation.lua:242).
  -- Assumed: GetChildren returns hidden and forbidden frames too.
  addReader("GetNumPoints", function(state) return #state.points end)
  addReader("GetPoint", function(state, index)
    if state == states[map] and game.hidesAnchor then return HIDDEN, HIDDEN, HIDDEN, HIDDEN_NUMBER, HIDDEN_NUMBER end
    if state.points[index] then return unpack(state.points[index]) end
  end)
  addReader("GetWidth", function(state)
    return state == states[map] and game.hidesAnchor and HIDDEN_NUMBER or state.width
  end)
  addReader("GetSize", function(state) return state.width, state.height end)
  addReader("GetParent", function(state) return state.parent end)
  addReader("GetAlpha", function(state) return state.alpha end)
  addReader("IsShown", function(state) return state.isShown end)
  local function isVisible(part)
    if part == uiParent then return not game.isInterfaceHidden end
    return states[part].isShown and isVisible(states[part].parent)
  end
  addReader("IsVisible", function(state) return isVisible(state.part) end)
  local function getScale(part)
    if part == uiParent then return uiParent:GetEffectiveScale() end
    return states[part].scale * getScale(states[part].parent)
  end
  addReader("GetEffectiveScale", function(state) return getScale(state.part) end)
  addReader("IsProtected", function(state) return isProtected(state.part), state.isProtected or false end)
  for name, key in pairs({ IsMouseClickEnabled = "click", IsMouseMotionEnabled = "motion",
    IsMouseWheelEnabled = "wheel" }) do
    addReader(name, function(state)
      if state.isForbidden then error("Attempted to access forbidden object from code tainted by an AddOn", 0) end
      return state.mouse[key] or false
    end)
  end
  addReader("GetNumChildren", function(state) return #state.children end)
  addReader("GetChildren", function(state) return unpack(state.children) end)

  addWriter("SetPoint", function(state, point, other, otherPoint, x, y)
    if not other or type(x) ~= "number" or type(y) ~= "number" then complain("SetPoint without all of its values") end
    for _, known in ipairs(state.points) do
      -- Takes the place of the one before (wiki, the example of API ScriptRegionResizing SetPoint). If that were not
      -- so, the addon would find two of them and give the map back. game.keepsPoints: true to try that
      if known[1] == point and not game.keepsPoints then
        known[2], known[3], known[4], known[5] = other, otherPoint, x, y
        return
      end
    end
    table.insert(state.points, { point, other, otherPoint, x, y })
  end)
  addWriter("ClearAllPoints", function(state) state.points = {} end)
  addWriter("SetSize", function(state, width, height) state.width, state.height = width, height end)
  addWriter("SetAlpha", function(state, alpha)
    if alpha ~= 0 and alpha ~= state.ownAlpha then complain(("an alpha of %s for %s"):format(alpha, state.label)) end
    state.alpha = alpha
  end)
  addWriter("EnableMouse", function(state, isOn) state.mouse.click, state.mouse.motion = isOn, isOn end)
  addWriter("SetMouseClickEnabled", function(state, isOn) state.mouse.click = isOn end)
  addWriter("SetMouseMotionEnabled", function(state, isOn) state.mouse.motion = isOn end)
  addWriter("EnableMouseWheel", function(state, isOn) state.mouse.wheel = isOn end)
  for _, name in ipairs({ "Hide", "Show", "SetShown", "SetParent", "SetScale", "SetScript", "HookScript",
    "RegisterEvent", "SetMaskTexture", "SetFrameLevel", "SetFrameStrata" }) do
    methods[name] = function(self) complain(("the addon calls %s on %s"):format(name, states[self].label)) end
  end

  -- MX:3, 24, 47-52, 56-62, 65-70, 71, 86, 101-104, 128, 274, 287-291. The cluster only has the function of Edit
  -- Mode that reads (EM EditModeSystemTemplates.lua:483-502). Assumed: a Button takes the mouse without being told, and
  -- a frame with a script for the wheel (MX:280) takes that too.
  local MOUSE, NO_MOUSE = { click = true, motion = true }, {}
  local cluster = newPart("MinimapCluster", uiParent, { isReadOnly = true, isProtected = true, mouse = MOUSE })
  local zoneText = newPart("ZoneTextButton", cluster, { isReadOnly = true, mouse = copy(MOUSE) }, "ZoneTextButton")
  -- MC:31-60 gives it the size of the art, which is the same whether the map turns or not (Dump AtlasInfo.lua:15010,
  -- 15014 or 15029, 15033). Which of the two sheets the client takes is assumed.
  local container = newPart("MinimapContainer", cluster, { isReadOnly = true, width = 253, height = 253 },
    "MinimapContainer")
  states[container].points[1] = { "TOP", cluster, "TOP", 10, -30 }
  map = newPart("Minimap", container, { width = 198, height = 198,
    mouse = { click = true, motion = true, wheel = true } }, "Minimap")
  states[map].points[1] = { "CENTER", container, "CENTER", 0, 0 }
  local coordinates = newPart("PlayerCoords", container, { width = 90, mouse = NO_MOUSE }, "PlayerCoords")
  states[coordinates].points[1] = { "BOTTOM", map, "BOTTOM", 0, -18 }
  newPart("ZoomHitArea", map, { width = 40, height = 40, mouse = copy(MOUSE) }, "ZoomHitArea")
  newPart("ZoomIn", map, { isShown = false, mouse = copy(MOUSE) }, "ZoomIn")
  newPart("ZoomOut", map, { isShown = false, mouse = copy(MOUSE) }, "ZoomOut")
  local backdrop = newPart("MinimapBackdrop", map, { width = 253, height = 253, mouse = {} })
  newPart("ExpansionLandingPageMinimapButton", backdrop, { isShown = false, mouse = copy(MOUSE) })
  newPart("ExternalEventURLButton", backdrop, { isShown = false, mouse = copy(MOUSE) }, "ExternalEventURLButton")
  -- Blizzard_QueueStatusFrame/Mainline/QueueStatusFrame.xml:136, its place in
  -- Blizzard_EditMode/Camelot/EditModePresetLayoutConstants.lua:68-73
  local eye = newPart("QueueStatusButton", uiParent, { width = 45, height = 45, mouse = copy(MOUSE) })
  states[eye].points[1] = { "CENTER", map, "CENTER", -68, -68 }
  for part, state in pairs(states) do state.part = part end

  -- The zoom: one for each kind (measured), which the game keeps in two settings (Dump CVars.lua:1052, 1059). That
  -- these follow at once is assumed. The addon does not read them.
  local ZOOMS = { outside = "minimapZoom", inside = "minimapInsideZoom" }
  local kind = "outside"
  local dots, draws, isTold = 1, 0, true
  local settings
  local function getZoom() return tonumber(settings[ZOOMS[kind]]) end
  local function tellZoom()
    if game.tellsZoomAtOnce then return game.fire("MINIMAP_UPDATE_ZOOM") end
    if not isTold then return end
    isTold = false
    after(0, function()
      isTold = true
      game.fire("MINIMAP_UPDATE_ZOOM")
    end)
  end
  -- Docs/MinimapFrameAPIDocumentation.lua:24, 37, 301, 131. Measured: six levels, and no event if nothing changes
  addReader("GetZoom", function() return getZoom() end)
  addReader("GetZoomLevels", function() return 6 end)
  addWriter("SetZoom", function(_, zoom)
    if type(zoom) ~= "number" or zoom < 0 or zoom > 5 or zoom % 1 ~= 0 then complain("a zoom of " .. tostring(zoom)) end
    if zoom == getZoom() then return end
    settings[ZOOMS[kind]], draws = tostring(zoom), draws + 1
    tellZoom()
  end)
  addWriter("SetIconScale", function(_, scale) dots = scale end) -- nothing tells the present one
  -- The character goes in or out: IsIndoors turns first, and up to 0.1 seconds later comes the event, and with it the
  -- other zoom (measured).
  local wantedKind = "outside"
  function globals.IsIndoors() return game.callMap("IsIndoors", function() return wantedKind == "inside" end) end
  function game.goInside(isInside, hasGap)
    wantedKind = isInside and "inside" or "outside"
    local function change()
      if kind == wantedKind then return end
      kind = wantedKind
      game.fire("MINIMAP_UPDATE_ZOOM")
    end
    if hasGap then after(0.1, change) else change() end
  end
  -- Docs/MinimapDocumentation.lua:127. Yards from the middle to the edge. Measured for the first zoom of each kind, and
  -- it does not depend on the size of the map. The others are assumed: the addon always has the first one.
  globals.C_Minimap.GetViewRadius = function()
    return game.callMap("GetViewRadius", function()
      return (kind == "inside" and 150 or 233.3) * (1 - getZoom() / 7)
    end)
  end
  function game.zoom(level) -- the player, with the wheel or a key
    if level == getZoom() then return end
    settings[ZOOMS[kind]] = tostring(level)
    tellZoom()
  end

  -- Docs/MinimapDocumentation.lua:88, 234, 245. That the filter reads as set at once, and that its event comes for a
  -- filter too, is assumed. The event is a UniqueEvent (:271-276). At it the game's menu notes for itself what is on,
  -- and sets it once more (MM:881-918, 51-55). That this sends no event again follows from it: it would never end.
  local isTrackingTold = true
  globals.C_Minimap.GetTrackingFilter = function(index)
    return game.callMap("GetTrackingFilter", function()
      return { spellID = game.tracking[index].spellID, filterID = game.tracking[index].filterID }
    end)
  end
  globals.C_Minimap.SetTracking = function(index, isOn)
    return game.callMap("SetTracking", function()
      local info = game.tracking[index]
      if info.filterID ~= 0x10000 or type(isOn) ~= "boolean" then complain("the addon changes what is tracked") end
      if info.active == isOn then return end
      info.active = isOn
      if not isTrackingTold then return end
      isTrackingTold = false
      after(0, function()
        isTrackingTold = true
        game.fire("MINIMAP_UPDATE_TRACKING")
      end)
    end)
  end
  globals.C_Minimap.ShouldUseHybridMinimap = function() return game.usesHybridMap or false end -- asked in MM:236 too
  local questFilter = game.tracking[#game.tracking]
  questFilter.active = disk.hasQuestAreas

  -- rotateMinimap: CVAR_UPDATE is a SynchronousEvent (Docs/ConsoleDocumentation.lua:176), so inside SetCVar the game
  -- sets the size of the first two and the level of the last one (Blizzard_SharedXMLBase/CvarUtil.lua:132-143,
  -- MC:31-60, 95-99). It runs in the call of the addon, so what is protected is refused.
  local function updateConfig()
    for _, part in ipairs({ container, backdrop, zoneText }) do
      if isRefused(part) then
        table.insert(game.mistakes, "the game refuses its own change of " .. states[part].label .. " in our call")
      end
    end
  end
  function game.onMapSetting(name) if name == "rotateMinimap" then updateConfig() end end
  function game.useSettings(used) settings = used end

  -- Edit Mode writes size, dots and turning at each login, because all of it counts as changed then
  -- (EM EditModeSystemTemplates.lua:215-224, 385-407, 1799-1838), and later only what the player changes. The size is
  -- the scale of the container, and it never moves the map in it (MM:418-433). The eye follows the size
  -- (Blizzard_QueueStatusFrame/Camelot/QueueStatusFrameOverrides.lua:13-36).
  -- That it writes rotateMinimap at a login is read and not seen in the game. disk.leavesTurning is the other case.
  local layout
  methods.GetSettingValue = function(self, setting)
    if self ~= cluster then complain("GetSettingValue of something else than the cluster") end
    return game.callMap("GetSettingValue", function()
      if setting ~= 3 then complain("the addon asks for another setting of Edit Mode") end
      return layout and layout.dots or 0
    end)
  end
  function game.useLayout(changes)
    local leavesTurning = not layout and disk.leavesTurning
    layout = layout or {}
    for name, value in pairs(changes) do
      if layout[name] ~= value then
        layout[name], disk.layout[name] = value, value
        if name == "size" then
          states[container].scale = value / 100
          if states[eye].points[1][2] == map then
            states[eye].points[1][4], states[eye].points[1][5] = -68 * value / 100, -68 * value / 100
          end
        elseif name == "dots" then
          dots = value / 100
        elseif not leavesTurning then
          game.set("rotateMinimap", value and "1" or "0")
        end
      end
    end
  end
  -- EM EditModeManager.lua:98-106, 116-126, 149. Each listener runs on its own, also if one raises an error
  -- (Blizzard_SharedXMLBase/CallbackRegistry.lua:184-214).
  local isEditing -- nil until the first time, as in the game
  globals.EditModeManagerFrame = strict("EditModeManagerFrame", {
    IsEditModeActive = function() return game.callMap("IsEditModeActive", function() return isEditing end) end,
  })
  function game.openEditMode()
    isEditing = true
    globals.EventRegistry:TriggerEvent("EditMode.Enter")
  end
  function game.closeEditMode()
    isEditing = false
    globals.EventRegistry:TriggerEvent("EditMode.Exit")
  end

  globals.Minimap, globals.MinimapCluster, globals.MinimapBackdrop, globals.QueueStatusButton = map, cluster, backdrop,
    eye
  globals.hooksecurefunc = function(target)
    local isOfMap = states[target] or type(target) == "string" and target:find("[Mm]inimap")
    if isOfMap then complain("the addon hooks something of the minimap") end
  end

  -- For the test. It looks at the parts and changes them without a call that counts.
  game.map = { map = map, container = container, eye = eye, backdrop = backdrop, coordinates = coordinates,
    zoneText = zoneText }
  function game.stateOf(part) return states[part] end
  -- A part of another addon that hangs on the map, or on its backdrop. flags: as in newPart, mouse is a list of words
  function game.addPart(label, flags, parent)
    local mouse = {}
    for _, word in ipairs(flags.mouse or {}) do mouse[word] = true end
    flags.mouse = mouse
    local part = newPart(label, parent or map, flags)
    states[part].part = part
    return part
  end
  -- Another addon gives a part of its own another parent, such as a frame of the world map.
  function game.movePart(part, parent)
    local siblings = states[states[part].parent] and states[states[part].parent].children or {}
    for index = #siblings, 1, -1 do if siblings[index] == part then table.remove(siblings, index) end end
    states[part].parent = parent
    if states[parent] then table.insert(states[parent].children, part) end
  end
  -- Another addon, or the player, puts the map somewhere. values: point and size, alpha, and what takes the mouse
  function game.placeMap(values)
    local state = states[map]
    state.points = values.points or state.points
    state.width, state.height = values.width or state.width, values.height or state.height
    state.alpha = values.alpha or state.alpha
    state.mouse = values.mouse and copy(values.mouse) or state.mouse
  end
  function game.copyMap() -- what such an addon finds and puts back later
    local state = states[map]
    local points = {}
    for index, point in ipairs(state.points) do points[index] = { unpack(point) } end
    return { points = points, width = state.width, height = state.height, alpha = state.alpha,
      mouse = copy(state.mouse) }
  end
  function game.getDots() return dots end
  function game.getDraws() return draws end
  -- All of it as a text, one line for each part, for comparing
  function game.describeMap()
    local lines = {}
    for part, state in pairs(states) do
      local words = { state.label, "size", state.width, state.height, "alpha", state.alpha, "scale", state.scale,
        state.isShown and "shown" or "hidden" }
      for _, key in ipairs({ "click", "motion", "wheel" }) do if state.mouse[key] then table.insert(words, key) end end
      for _, point in ipairs(state.points) do
        table.insert(words, ("at %s %s %s %g %g"):format(point[1], point[2] == uiParent and "UIParent"
          or states[point[2]].label, point[3], point[4], point[5]))
      end
      table.insert(words, "in " .. (states[state.parent] and states[state.parent].label or "UIParent"))
      table.insert(lines, table.concat(words, " "))
      assert(states[part] == state)
    end
    table.sort(lines)
    table.insert(lines, ("zoom %s outside, %s inside, dots %g, turning %s, quest areas %s"):format(settings.minimapZoom,
      settings.minimapInsideZoom, dots, settings.rotateMinimap, tostring(questFilter.active)))
    return table.concat(lines, "\n")
  end
  function game.saveMap() disk.hasQuestAreas = questFilter.active end
  -- The game does not move the map at a loading screen (MM:228-251, searched in the whole source). After a login or a
  -- reload it is a new one in its place, because nothing of it is saved but what is in disk.
  function game.loadScreen()
    game.fire("PLAYER_LEAVING_WORLD")
    game.pass(2)
    game.fire("PLAYER_ENTERING_WORLD", false, false)
  end
end

-- Both together, for the globals of another test. What it has as InCombatLockdown counts. C_Item and Enum: tables that
-- can still be written
function world.addMap(game, globals, disk, uiParent, after)
  addGathering(game, globals)
  addMinimap(game, globals, disk, uiParent, after)
  globals.C_Minimap = strict("C_Minimap", globals.C_Minimap)
  globals.Enum.EditModeMinimapSetting = { HeaderUnderneath = 0, RotateMinimap = 1, Size = 2, IconScale = 3 }
  globals.Enum.MinimapTrackingFilter = { QuestPOIs = 0x10000 } -- LuaEnum.lua:2872, 5630 of the dump
end

-- A login with what disk holds. Loads the files and tells the addon, as the game does.
-- character: { skills, uiScale, textScale, isInFight, hasGamepad, files }, each can be left out. skills: list of the
-- numbers of its professions. files: the files to load, those for the full beam if left out
function world.login(disk, character)
  character = character or {}
  local game = {
    sounds = {}, chat = {}, now = 1000, zone = "The Barrens",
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
  -- The parts of the second line of the beam. Not seen in the game: the small arrow behind it. The lock in the sign was
  -- seen, on gear in the bags. game.partFails: "lock", "arrow" or "line", which raises an error then, or "beam arrow",
  -- the picture of the arrow to the beam
  local setAtlas, setTexture, setText = Own.SetAtlas, Own.SetTexture, Own.SetText
  function Own:SetText(text)
    if game.partFails == "line" and self.font == "BaggregateFontHighlight" then world.raisePlanned("SetText") end
    setText(self, text)
  end
  function Own:SetAtlas(atlas)
    if atlas == "communities-icon-lock" and game.partFails == "lock" then world.raisePlanned("SetAtlas") end
    setAtlas(self, atlas)
  end
  function Own:SetTexture(file)
    if file:find("PositionArrows") and game.partFails == "arrow" then world.raisePlanned("SetTexture") end
    if file:find("BeamArrow") and game.partFails == "beam arrow" then world.raisePlanned("SetTexture") end
    setTexture(self, file)
  end
  function Own:SetTexCoord(left, right, top, bottom) self.cut = ("%g %g %g %g"):format(left, right, top, bottom) end
  local getFrameLevel, getEffectiveScale = Own.GetFrameLevel, Own.GetEffectiveScale
  function Own:GetFrameLevel()
    if self.usesParentLevel then return self.parent:GetFrameLevel() end
    return getFrameLevel(self)
  end
  function Own:GetEffectiveScale()
    if self.ignoresScale then return self:GetScale() end
    return getEffectiveScale(self)
  end

  -- What holds a frame inside the screen. Not seen in the game for one that hangs on a nameplate. In a fight the game
  -- refuses both for a protected frame (docs), so the addon may not call them then at all.
  -- game.clampAnswer: "nothing" for a game that does not hold it, or "error". Whether it is held says
  --   game.tellsHeldEdges, see tests/own_frames.lua.
  for _, name in ipairs({ "SetClampedToScreen", "SetClampRectInsets" }) do
    local set = Own[name]
    Own[name] = function(self, ...)
      if game.isInFight and not game.isLoading then
        table.insert(game.mistakes, "the addon calls " .. name .. " in a fight")
      end
      if game.clampAnswer == "error" then world.raisePlanned(name) end
      if game.clampAnswer ~= "nothing" then set(self, ...) end
    end
  end

  -- Motions. A group runs until its last one has ended. game.pass ends it. Not seen in the game: Restart, from where a
  -- Scale grows, and that a frame keeps the alpha of SetToFinalAlpha.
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
  -- Not seen in the game: whether a motion goes on while its frame cannot be seen, because the player has hidden the
  -- interface. At first it waits. game.movesHidden: true if it goes on
  local function endMotions()
    for group in pairs(running) do
      local seconds = 0
      for _, motion in ipairs(group.motions) do
        seconds = math.max(seconds, (motion.startDelay or 0) + motion.duration + (motion.endDelay or 0))
      end
      if game.now >= group.playedAt + seconds and (game.movesHidden or group.parent:IsVisible()) then
        running[group] = nil
        for _, motion in ipairs(group.motions) do
          if group.keepsAlpha and motion.kind == "Alpha" then group.parent.alpha = motion.to end
        end
        if group.scripts.OnFinished then group.scripts.OnFinished(group) end
      end
    end
  end
  function game.isRunning(group) return running[group] or false end

  -- Nameplates. The game reuses them, and it gives one to an object only while its settings allow that (measured).
  -- Seen on 2026-12-29: a node has one, and a frame of ours can hang on it with a scale of its own and shows its
  -- pictures there. Reported by others: it raises an error to measure one.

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
    -- x: its middle. foot: its lower edge, which is above the node and not on the ground (seen on 2026-12-29). Edges in
    -- units of its own scale. How high a plate is nobody has measured, so each of them is different here.
    local plate = { x = 300 + 200 * index, foot = 250 + 40 * index, top = 290 + 50 * index }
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
      GetTop = function() return plate.top end, GetBottom = function() return plate.foot end,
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
  -- object: { name, id, yards, isPerson, isBehind }. The last one: behind the character, not behind the camera
  function game.pick(object)
    if object then object.yards = object.yards or 10 end
    game.picked = object
    updatePlate()
  end
  function game.getPlate() return shown and tokens[shown] end

  -- The camera. Not seen in the game: that it tells of herbs and veins at all.
  -- game.isBehindCamera: whether the picked object is behind it. game.cameraAnswer: how the game answers the question
  --   and names it in the event, see world.answer. "nothing": it sends no event. "error": it does not know the event
  game.cameraQuestions = 0
  local registerUnitEvent = Own.RegisterUnitEvent
  function Own:RegisterUnitEvent(event, unit)
    local isAboutCamera = event == "NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED"
    if isAboutCamera and game.cameraAnswer == "error" then world.raisePlanned("RegisterUnitEvent") end
    registerUnitEvent(self, event, unit)
  end
  function game.turnCamera(isBehind)
    game.isBehindCamera = isBehind
    if shown and game.cameraAnswer ~= "nothing" and game.cameraAnswer ~= "error" then
      game.fire("NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED", shown,
        world.answer("the event", game.cameraAnswer, isBehind))
    end
  end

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
  -- Values as the client gives them: type tells what they are, but nothing may touch a hidden one (docs). Whether the
  -- game ever hides one of ours is not seen: name and number of a vein were plain on 2026-12-29.
  local function getType(value)
    if rawequal(value, HIDDEN) then return "string" end
    if rawequal(value, HIDDEN_NUMBER) then return "number" end
    if rawequal(value, HIDDEN_YES) then return "boolean" end
    return type(value)
  end
  local function hide(what, text)
    if game.hides and game.hides:find(what, 1, true) then return HIDDEN end
    return text
  end
  local callbacks = {}
  -- How many of ours hear an event of EventRegistry
  function game.countCallbacks(event)
    local count = 0
    for _ in pairs(callbacks[event] or {}) do count = count + 1 end
    return count
  end
  local function doNothing() end
  local tooltipGlobals, tooltip = standIns.newTooltip(GOLD)
  game.tooltip = tooltip
  local bagWindow = standIns.newBagWindow("bag window", { IsVisible = function() return false end })
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = getType, tonumber = tonumber, select = select, unpack = unpack,
    table = table, math = math, pcall = pcall, error = error,
    CreateFrame = createFrame, UIParent = uiParent, GetTime = getTime, GetFontInfo = getFontInfo,
    C_Timer = strict("C_Timer", { After = after }),
    UISpecialFrames = {}, SlashCmdList = {}, NORMAL_FONT_COLOR = GOLD,
    EventRegistry = {
      RegisterCallback = function(_, event, func, owner)
        callbacks[event] = callbacks[event] or {}
        callbacks[event][owner] = func
      end,
      -- Raises no error for an owner that is not there: Blizzard_SharedXMLBase/CallbackRegistry.lua:228-254
      UnregisterCallback = function(_, event, owner)
        if callbacks[event] then callbacks[event][owner] = nil end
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
    Enum = {
      ItemClass = { Weapon = 2, Key = 13 }, ItemWeaponSubclass = { Fishingpole = 20 },
      TooltipDataType = { Item = 0, Object = 4 },
    },
    C_Item = { GetItemClassInfo = standIns.getItemClassInfo },
    TooltipDataProcessor = { AddTooltipPostCall = doNothing }, hooksecurefunc = doNothing,
    ItemButtonUtil = { Event = {}, RegisterCallback = doNothing },

    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", { IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off" }),
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) table.insert(game.chat, text) end,
    }),

    InCombatLockdown = function() return game.isInFight end,
    UnitIsDeadOrGhost = function(unit) assert(unit == "player") return game.isDead or false end,
    UnitOnTaxi = function(unit) assert(unit == "player") return game.isFlying or false end,
    IsResting = function() return game.isResting or false end, -- PlayerScriptDocumentation.lua:1471
    GetInstanceInfo = function()
      if game.instance then return unpack(game.instance) end
      return "Kalimdor", "none"
    end,
    GetRealZoneText = function() return game.zone end, -- seen on 2026-12-29

    -- An object of the game: whether it is one (measured), its name and its number, both as seen on 2026-12-29
    UnitIsGameObject = function(unit) return not objectOf(unit).isPerson end,
    UnitName = function(unit) return hide("name", objectOf(unit).name), nil end,
    UnitGUID = function(unit)
      local object = objectOf(unit)
      if not object.id then return nil end
      local kind = object.isPerson and "Creature" or "GameObject"
      return hide("number", ("%s-0-58908-1-914901-%d-F66730EEB4"):format(kind, object.id))
    end,
    C_NamePlateManager = strict("C_NamePlateManager", {
      IsNamePlateUnitBehindCamera = function(unit)
        game.cameraQuestions = game.cameraQuestions + 1
        assert(objectOf(unit) == game.picked, "the addon asks about another unit")
        return world.answer("IsNamePlateUnitBehindCamera", game.cameraAnswer, game.isBehindCamera or false)
      end,
    }),
    C_NamePlate = strict("C_NamePlate", {
      GetNamePlateForUnit = function(unit)
        assert(tokens[unit], "the addon asks for the plate of another unit")
        return not game.hidesPlate and tokens[unit].token and tokens[unit].frame or nil
      end,
    }),
  }
  for name, value in pairs(tooltipGlobals) do globals[name] = value end
  for _, name in ipairs({
    "AUCTION_CATEGORY_WEAPONS", "ARMOR", "BAG_FILTER_CONSUMABLES", "BAG_FILTER_REAGENTS", "AUCTION_CATEGORY_RECIPES",
    "BAG_FILTER_QUEST_ITEMS", "HUD_EDIT_MODE_BAGS_LABEL",
  }) do
    globals[name] = name
  end

  world.addProfessions(game, globals)
  addSkills(game, globals)
  world.addMate(game, globals)
  local settings, late = world.addSettings(game, globals, disk.settings, function(name)
    updatePlate()
    game.onMapSetting(name)
  end)
  world.addMap(game, globals, disk, uiParent, after)
  game.useSettings(settings)
  globals.C_Item, globals.Enum = strict("C_Item", globals.C_Item), strict("Enum", globals.Enum)

  -- Loading

  local writable = standIns.newWritable(standIns.readToc())
  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  local environment = strict("_G", globals, writable)
  globals._G = environment
  game.textScale = character.textScale or 1
  local ns = { startPriceRow = doNothing, drawOptions = doNothing }
  game.ns, game.globals = ns, globals
  standIns.loadFiles(game, { files = character.files or {
    "Zones.lua", "Nodes.lua", "GatherMate.lua", "Gathering.lua", "BeamRules.lua", "UI.lua", "Signs.lua", "Beams.lua",
    "Arrow.lua", "NearBeam.lua",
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
    game.checkMistakes()
  end
  -- One frame of the game, in which no time passes. OnUpdate runs only for what can be seen.
  function game.drawFrame()
    for index = 1, #created do
      local frame = created[index]
      if frame.scripts.OnUpdate and frame:IsVisible() then frame.scripts.OnUpdate(frame, 0) end
    end
    game.checkMistakes()
  end
  -- Lets time pass, in steps of a tenth of a second, each with one frame
  function game.pass(seconds)
    for _ = 1, math.floor(seconds * 10 + 0.5) do
      game.now = game.now + 0.1
      callBack()
      endMotions()
      game.checkMistakes()
      game.drawFrame()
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
    disk.savedCharacter = copy(globals.BaggregateCharacterDB)
    game.saveMap()
  end
  function game.crash(losesSettings)
    if not losesSettings then
      disk.settings = copy(settings)
      game.saveMap()
    end
    disk.late = {}
  end

  globals.BaggregateDB, globals.BaggregateCharacterDB = copy(disk.saved), copy(disk.savedCharacter)
  game.fire("ADDON_LOADED", "Baggregate")
  for _, name in ipairs(disk.late) do game.fire("CVAR_UPDATE", name, settings[name]) end -- of the logout before
  disk.late = {}
  game.fire("PLAYER_LOGIN")
  game.fire("PLAYER_ENTERING_WORLD", false, true)
  game.useLayout(copy(disk.layout)) -- EDIT_MODE_LAYOUTS_UPDATED. When it comes is assumed: before our 5 seconds end
  -- The key that the player has chosen, and the command
  function game.pressKey() setfenv(assert(loadstring(standIns.readBindings()[1].code)), environment)() end
  function game.type(text) globals.SlashCmdList.BAGGREGATE(text) end
  function game.getSaved() return globals.BaggregateDB end
  function game.getSavedOfCharacter() return globals.BaggregateCharacterDB end
  return game
end

return world

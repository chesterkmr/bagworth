-- The full beam on the herb or vein right by the player: when it is there, and the four settings of the game that it
-- needs. Only with them the game gives a nameplate to an object, and only to the one that its Interact Key would use.
--
-- The settings belong to the player and count for the whole account, so they are only borrowed. The player's own values
-- are in BaggregateDB.ownInteract from before the first one is written until the last one is back. So what a crash or a
-- logout in a fight has left goes back at the next login. Its field isBack is true once nothing of ours was left: what
-- stands in the settings after that was chosen by the player, also if it is the same as ours, unless our mark in the
-- range tells of a crash. Write these settings only in borrow and giveBack.
--
-- What is added to the beam, such as its second line, comes after it and through help: an error in there ends only
-- this one addition, and the beam stays as it is without it. Nothing new may stand between a node and its beam. The
-- arrow comes last and sees to its own errors, see Arrow.lua.

local _, ns = ...

-- What we set. 20.25 is also our mark: neither the game nor an addon that we know writes it.
local INTERACT, RANGE = "SoftTargetInteract", "SoftTargetInteractRange"
local OURS = {
  [INTERACT] = "3", -- the Interact Key is on
  SoftTargetIconGameObject = "1", -- objects count too
  [RANGE] = "20.25", -- never lower than the player's own
  SoftTargetInteractArc = "2", -- to all sides, and not only straight ahead
}
local IS_PROTECTED = { [INTERACT] = true, [RANGE] = true } -- the game refuses them in a fight

local SECONDS_BEFORE_START = 5 -- after a login the game may still write the settings itself

local eventFrame = CreateFrame("Frame")
local unit -- the one object with a nameplate, nil for none. Known in a fight too, for the time after it
local isFighting = false
local isReady = false -- whether the settings may be touched: from some seconds after the login until the logout
-- "borrowed" while the settings are ours, "returned" while they are the player's. nil while that is still open: before
-- the first look after a login, and after something could not be put back
local state
local isKeyTurnedOff = false -- whether the switch went off because the player turned the Interact Key off

local broken = {} -- [what is added to the beam] = true after an error in it, until the next login or reload
local refused = {} -- [number of an object] = the skill that it needs, if only a refusal of the game has told it
local refusalFrame = CreateFrame("Frame") -- of its own: a name of an event that is wrong must not reach eventFrame
local unknownNode -- the one with the beam, while nobody knows which skill it needs, nil otherwise

function ns.isNearBeamOn()
  return BaggregateDB.nearBeam == true
end

-- Whether the character gathers what can have a beam. Fishing does not count: the game never picks a pool.
local function gathersNodes()
  local skills = ns.getGatherSkills()
  return skills.herb or skills.ore or false
end

-- For the note beside the switch. Returns the first that applies: "noSkill" while the character gathers neither herbs
-- nor ore, "gamepad" with that interface, because nothing is borrowed then, "on" while the switch is on and the
-- Interact Key with it, "keyOff" after it went off with the Interact Key, until the next click or login, and nil for
-- nothing to say. After a click in a fight the Interact Key is not on before its end.
function ns.getNearBeamState()
  if not gathersNodes() then return "noSkill" end
  if InputUtil.IsGamepadUIEnabled() then return "gamepad" end
  if ns.isNearBeamOn() then return state == "borrowed" and "on" or nil end
  return isKeyTurnedOff and "keyOff" or nil
end

-- With the switch off nothing is heard but the login, and a logout or the end of a fight while something is borrowed.
local function listen()
  local isOn = ns.isNearBeamOn()
  local isNeeded = isOn or BaggregateDB.ownInteract ~= nil
  ns.listen(eventFrame, {
    PLAYER_LOGOUT = isNeeded, PLAYER_REGEN_ENABLED = isNeeded,
    PLAYER_REGEN_DISABLED = isOn, CVAR_UPDATE = isOn, SKILL_LINES_CHANGED = isOn,
    NAME_PLATE_UNIT_ADDED = isOn, NAME_PLATE_UNIT_REMOVED = isOn,
    PLAYER_DEAD = isOn, PLAYER_ALIVE = isOn, PLAYER_UNGHOST = isOn,
    PLAYER_CONTROL_LOST = isOn, PLAYER_CONTROL_GAINED = isOn,
  })
end

-- The settings

-- They are texts, and the game may write a number in another way than we do, such as "10.000000".
local function isSame(value, other)
  return tonumber(value) == tonumber(other)
end

-- Whether it has worked only C_CVar.GetCVar tells.
local function write(name, value)
  if not (IS_PROTECTED[name] and InCombatLockdown()) then C_CVar.SetCVar(name, value) end
end

-- After a login: opens the player's own values, if something can still be ours from before.
local function openOwn()
  local own, isMarked = BaggregateDB.ownInteract, isSame(C_CVar.GetCVar(RANGE), OURS[RANGE])
  if type(own) ~= "table" then
    -- Our mark without them: the game crashed in the session in which the switch was turned on, so nothing was saved.
    own = isMarked and {} or nil
  end
  BaggregateDB.ownInteract = own
  if not own then return end
  -- Everything had gone back, and there is no mark: whatever has changed since then is the player's choice, such as the
  -- Interact Key turned on while the addon was disabled. With an own range above ours there never is a mark. So a crash
  -- looks the same there, and what stands in the settings wins too.
  local isAllOwn = own.isBack and not isMarked
  for name, ours in pairs(OURS) do
    local value = C_CVar.GetCVar(name)
    if isAllOwn then
      own[name] = value
    elseif not tonumber(own[name]) then -- lost, and the game's default is the best that is left
      own[name] = isSame(value, ours) and C_CVar.GetCVarDefault(name) or value
    end
  end
end

local function borrow()
  local own = BaggregateDB.ownInteract or {}
  for name, ours in pairs(OURS) do
    local value = C_CVar.GetCVar(name)
    -- One that is not ours is the player's own, also if it was changed since the last time. One that is ours was left
    -- over by a crash or a fight if the own one is known, and otherwise the player has the same.
    if own[name] == nil or not isSame(value, ours) then own[name] = value end
  end
  own.isBack = nil
  BaggregateDB.ownInteract, state = own, "borrowed" -- before the first is written: the game tells of it at once
  for name, ours in pairs(OURS) do
    if name ~= RANGE or (tonumber(own[RANGE]) or 0) < tonumber(ours) then write(name, ours) end
  end
end

-- Puts back what is still ours, and leaves alone what somebody else has changed meanwhile.
-- Returns whether nothing of ours is left. The own values stay, so that whatever is left can go back later.
local function giveBack()
  local own, isDone = BaggregateDB.ownInteract, true
  state = nil -- before the first is written, or it would look as if the player turned the Interact Key off
  if own then
    for name, ours in pairs(OURS) do
      if not isSame(own[name], ours) and isSame(C_CVar.GetCVar(name), ours) then
        write(name, own[name])
        isDone = isDone and not isSame(C_CVar.GetCVar(name), ours)
      end
    end
    own.isBack = isDone or nil
  end
  if isDone then state = "returned" end
  return isDone
end

local function settle()
  if ns.isNearBeamOn() and gathersNodes() then
    if state ~= "borrowed" then
      borrow()
      ns.drawOptions() -- the note about the Interact Key
    end
  elseif (state == "returned" or giveBack()) and not ns.isNearBeamOn() then
    -- With the switch on, this is a character that gathers nothing. The values stay for the next one that borrows, or
    -- a crash there would lose them.
    BaggregateDB.ownInteract = nil
  end
end

-- Makes the settings what they have to be now. Call it whenever that may have changed, as often as needed.
-- With the interface for gamepads the game has values of its own there, which are neither ours nor the player's.
local function follow()
  if isReady and not InputUtil.IsGamepadUIEnabled() then
    if not state then openOwn() end
    if not InCombatLockdown() then settle() end -- or else the end of the fight calls again
  end
  listen()
end

-- changed: the name of a setting. It comes for ours too, and for these also late, so only the value now counts.
local function onSettingChanged(changed)
  if not isReady or not state or InputUtil.IsGamepadUIEnabled() then return end
  for name, ours in pairs(OURS) do
    if name:lower() == changed:lower() then
      local value = C_CVar.GetCVar(name)
      if state == "borrowed" and isSame(value, ours) then return end
      if state == "borrowed" and name == INTERACT then
        ns.switchNearBeam(false) -- the player has turned the Interact Key off, and that counts
        isKeyTurnedOff = true
        ns.drawOptions()
      elseif BaggregateDB.ownInteract then -- missing if the switch was turned on in a fight that still goes on
        -- So that the one before is not put back over it, neither here nor by the next character that borrows
        BaggregateDB.ownInteract[name] = value
      end
    end
  end
end

-- The beam

local function mayShow()
  if isFighting or InCombatLockdown() or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then return false end
  -- There the game can pick a node without us, and the note beside the switch says that the beam does not come.
  if InputUtil.IsGamepadUIEnabled() then return false end
  local zone, kind = ns.getZone()
  return zone ~= nil and kind == nil -- no dungeon, raid or battleground
end

-- Runs what is added to the beam. After an error in it that never runs again until the next login or reload.
-- what: a word for it. Returns false after an error just now.
local function help(what, act, ...)
  if broken[what] then return end
  local isDone, message = pcall(act, ...)
  if isDone then return true end
  broken[what] = true
  geterrorhandler()(message)
  return false
end

local function getNeededSkill(node)
  return ns.getNeededSkill(node.number) or refused[node.number]
end

local function addSkill(node)
  local needed = getNeededSkill(node)
  local skill = needed and ns.getSkill(node.kind)
  if not skill then return end
  local line, isTooHard, pointColor = ns.judgeSkill(node.kind, needed, skill)
  if not line then return end
  ns.drawSkill(line, isTooHard, pointColor)
  node.isTooHard = isTooHard
end

-- Listens to the refusals of the game only while the beam stands on a node whose skill nobody knows.
-- node: that of the beam, nil for no beam
local function watchRefusals(node)
  unknownNode = node and not getNeededSkill(node) and node or nil
  if unknownNode then
    refusalFrame:RegisterEvent("UI_ERROR_MESSAGE")
  else
    refusalFrame:UnregisterEvent("UI_ERROR_MESSAGE")
  end
end

local function hide()
  ns.hideFullBeam()
  help("refusal", watchRefusals)
  ns.endHelp()
end

-- Draws the beam on the object with a nameplate or takes it away.
-- isAfterFight: true if a fight has just ended, left out otherwise
local function look(isAfterFight)
  local node = unit and mayShow() and ns.readNode(unit)
  local plate = node and ns.getGatherSkills()[node.kind] and C_NamePlate.GetNamePlateForUnit(unit)
  if not plate then return hide() end
  local isNew = ns.drawFullBeam(plate, node, isAfterFight)
  if help("skill", addSkill, node) == false then
    ns.drawFullBeam(plate, node) -- takes away what is half done
  end
  help("refusal", watchRefusals, node)
  ns.helpToBeam(unit, node, isNew)
end

-- The game does not say which node it has refused. So it counts only for one that the mouse can be on, and never in
-- place of a number that the addon knows.
local function learn(message)
  local node = unknownNode
  local name, needed = ns.readRefusal(message)
  local skill = needed and ns.getSkill(node.kind)
  if skill and name == skill.name and needed > skill.total and not ns.isPointedAtOther(node.name) then
    refused[node.number] = needed
    look()
  end
end

refusalFrame:SetScript("OnEvent", function(_, event, _, message)
  if help("refusal", learn, message) == false then refusalFrame:UnregisterEvent(event) end
end)

-- The switch "Herbs and ore nearby", for all characters. Works in a fight too: the settings follow after it.
function ns.switchNearBeam(isOn)
  BaggregateDB.nearBeam = isOn or nil
  isKeyTurnedOff = false
  isFighting = false -- what happens in a fight is heard only while the switch is on. InCombatLockdown tells the rest
  if not isOn then
    unit = nil
    hide()
  end
  listen() -- first, because the plate can come while the settings are written
  follow()
end

local handlers = {}

-- Comes once at a login and once at a reload, together with the first PLAYER_ENTERING_WORLD
function handlers.PLAYER_LOGIN()
  listen()
  C_Timer.After(SECONDS_BEFORE_START, function()
    isReady = true
    follow()
  end)
end

function handlers.PLAYER_LOGOUT() -- also before a reload
  isReady = false -- nothing that is still heard while the interface closes may borrow them again
  if state == "returned" or InputUtil.IsGamepadUIEnabled() then return end
  if not state then openOwn() end
  if giveBack() and not ns.isNearBeamOn() then
    BaggregateDB.ownInteract = nil
  end
end

function handlers.NAME_PLATE_UNIT_ADDED(added)
  if UnitIsGameObject(added) then
    unit = added
    look()
  end
end

function handlers.NAME_PLATE_UNIT_REMOVED(removed)
  if removed == unit then
    unit = nil
    hide()
  end
end

function handlers.PLAYER_REGEN_DISABLED()
  isFighting = true
  hide()
end

function handlers.PLAYER_REGEN_ENABLED()
  isFighting = false
  look(true)
  follow()
end

function handlers.SKILL_LINES_CHANGED()
  follow()
  look()
end

-- At the start of a flight. Whether UnitOnTaxi tells of it by then is not known, so nobody asks. The event below brings
-- the beam back.
function handlers.PLAYER_CONTROL_LOST()
  hide()
end

handlers.CVAR_UPDATE = onSettingChanged
for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_CONTROL_GAINED" }) do
  handlers[event] = function() look() end -- the last one comes at the end of a flight too
end

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)

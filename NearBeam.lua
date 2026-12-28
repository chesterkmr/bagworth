-- The full beam on the herb or vein right by the player: when it is there, and the four settings of the game that it
-- needs. Only with them the game gives a nameplate to an object, and only to the one that its Interact Key would use.
--
-- The settings belong to the player and count for the whole account, so they are only borrowed. The player's own values
-- are in BaggregateDB.ownInteract from before the first one is written until the last one is back. So what a crash or a
-- logout in a fight has left goes back at the next login. Write these settings only in borrow and giveBack.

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

function ns.isNearBeamOn()
  return BaggregateDB.nearBeam == true
end

-- With the switch off nothing is heard but the login, and a logout or the end of a fight while something is borrowed.
local function listen()
  local isOn = ns.isNearBeamOn()
  local isNeeded = isOn or BaggregateDB.ownInteract ~= nil
  ns.listen(eventFrame, {
    PLAYER_LOGOUT = isNeeded, PLAYER_REGEN_ENABLED = isNeeded,
    PLAYER_REGEN_DISABLED = isOn, CVAR_UPDATE = isOn, SKILL_LINES_CHANGED = isOn,
    NAME_PLATE_UNIT_ADDED = isOn, NAME_PLATE_UNIT_REMOVED = isOn,
    PLAYER_DEAD = isOn, PLAYER_ALIVE = isOn, PLAYER_UNGHOST = isOn, PLAYER_CONTROL_GAINED = isOn,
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
  local own = BaggregateDB.ownInteract
  if type(own) ~= "table" then
    -- Our mark without them: the game crashed in the session in which the switch was turned on, so nothing was saved.
    own = isSame(C_CVar.GetCVar(RANGE), OURS[RANGE]) and {} or nil
  end
  BaggregateDB.ownInteract = own
  if not own then return end
  for name, ours in pairs(OURS) do
    if not tonumber(own[name]) then -- lost, and the game's default is the best that is left
      local value = C_CVar.GetCVar(name)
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
  if type(own) == "table" then
    for name, ours in pairs(OURS) do
      if tonumber(own[name]) and not isSame(own[name], ours) and isSame(C_CVar.GetCVar(name), ours) then
        write(name, own[name])
        isDone = isDone and not isSame(C_CVar.GetCVar(name), ours)
      end
    end
  end
  if isDone then state = "returned" end
  return isDone
end

local function settle()
  if ns.isNearBeamOn() and next(ns.getGatherSkills()) then
    if state ~= "borrowed" then borrow() end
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
  local zone, kind = ns.getZone()
  return zone ~= nil and kind == nil -- no dungeon, raid or battleground
end

-- Draws the beam on the object with a nameplate or takes it away.
-- isAfterFight: true if a fight has just ended, left out otherwise
local function look(isAfterFight)
  local node = unit and mayShow() and ns.readNode(unit)
  local plate = node and ns.getGatherSkills()[node.kind] and C_NamePlate.GetNamePlateForUnit(unit)
  if plate then
    ns.drawFullBeam(plate, node, not C_CVar.GetCVarBool("SoftTargetIconInteract"), isAfterFight)
  else
    ns.hideFullBeam()
  end
end

-- The switch "Herbs and ore nearby", for all characters. Works in a fight too: the settings follow after it.
function ns.switchNearBeam(isOn)
  BaggregateDB.nearBeam = isOn or nil
  isFighting = false -- what happens in a fight is heard only while the switch is on. InCombatLockdown tells the rest
  if not isOn then
    unit = nil
    ns.hideFullBeam()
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
  if state ~= "returned" and not InputUtil.IsGamepadUIEnabled() and giveBack() and not ns.isNearBeamOn() then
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
    ns.hideFullBeam()
  end
end

function handlers.PLAYER_REGEN_DISABLED()
  isFighting = true
  ns.hideFullBeam()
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

handlers.CVAR_UPDATE = onSettingChanged
for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_CONTROL_GAINED" }) do
  handlers[event] = function() look() end -- the last one comes at the end of a flight too
end

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)

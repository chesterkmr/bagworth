-- Takes the minimap of the game for the radar and gives it back: it lies large and invisible around the character, only
-- its dots are seen, and nothing of it takes the mouse. The only file that touches the minimap. It draws nothing.
--
-- There is one minimap, and the player cannot do without it. So whatever fails, it has to come home:
-- - Everything is noted before the first change, and what the game itself saves is saved by us too.
-- - Each step of giving back runs on its own, and what has not worked is tried again each second.
-- - The map is seen and takes the mouse again only in its own place with its own size. Until then it is invisible and
--   lets every click through, also in a fight in which the game refuses to move it.
-- - Once the radar has had the map, its place is looked at each second until the next login or reload. Another addon
--   may have taken it from us and put it back as it was then: in the middle of the screen, and invisible.
--
-- It only calls methods of the map, of what hangs on it and of the settings. Never write a field of anything that
-- belongs to the game, hook it, give it a script, or call something of MinimapCluster or of Edit Mode that changes
-- anything. No protected call is made on a protected frame in a fight: the game would tell the player about it.
-- What the game's own code does with the map is under "The minimap" in forever-api.md.

local _, ns = ...

local ROTATE = "rotateMinimap"
local SCREEN_HEIGHT = 768 -- of the units in which the size of the radar counts
local DOT_SCALE = 1.5 -- on the radar
local NO_DOTS = 0.01 -- hides the dots of the game, which are there also while the map is invisible
local SECONDS_BEFORE_START = 5 -- after a login the game may still write settings itself
local SECONDS_BETWEEN_LOOKS = 1

-- The three ways in which a frame takes the mouse, each with the names of the methods that ask for it and set it
local MOUSE = {
  { "IsMouseClickEnabled", "SetMouseClickEnabled" },
  { "IsMouseMotionEnabled", "SetMouseMotionEnabled" },
  { "IsMouseWheelEnabled", "EnableMouseWheel" },
}

-- What the map and all that hangs on it were like when the radar took it last, nil before the first time:
--   width, height: of the map. radarSize: its width and height as the radar, in units of its own scale
--   alphas: [frame] = how visible it was. mouse: for each entry of MOUSE a table, [frame] = true if it was on
--   rotation: as in BaggregateDB.ownRotation. outside, inside: as in BaggregateCharacterDB.ownMap
--   failures: [frame] = how often one that hangs on the map has raised an error
--   lookCount: how many looks there were. seenAt: [frame] = the last of them at which it hung on the map
--   isLeft: whether another addon has the map and got everything else back already
--   comesHome: whether we have moved the map home
--   hasReported: whether an error has been told already. hasGuessedDots: whether their size could not be read
local notes
local isHeld = false -- whether the radar has the map
local isTaking = false -- while it is being taken
local isOwed = false -- whether something of the map may still be as the radar had it
local isLooking = false
local isDenied = false -- whether another addon has not let go of the map when the radar took it
-- "outside" or "inside": the map has a zoom for each, and changes between them by itself. nil after an error in asking
local mapKind

-- What the game saves for itself and has not back yet, each nil for nothing. As in the game, the first counts for all
-- characters and the second for one.
-- BaggregateDB.ownRotation: the player's value of the setting, only if the map did not turn with the character
-- BaggregateCharacterDB.ownMap: the player's zoom, a number from 0 on, in the fields outside and inside
--
-- BaggregateCharacterDB.hadRadar is true once the radar was open with this character, and never goes. The game saves
-- for each character which areas it shows, so a crash can leave those of quests off, and a crash saves nothing of ours.
-- This is on the disk since the first logout after that.

local eventFrame = CreateFrame("Frame")

-- Helpers

local function isPlain(value, valueType)
  return type(value) == valueType and not issecretvalue(value)
end

local function isSame(size, other)
  return math.abs(size - other) < 0.5
end

local function isTurning()
  return tonumber(C_CVar.GetCVar(ROTATE)) == 1
end

local function getMapKind()
  return IsIndoors() and "inside" or "outside"
end

-- Something protected that another addon has hung on a frame makes that frame protected too.
local function isProtected(frame)
  local is = frame:IsProtected()
  return issecretvalue(is) or is
end

-- Whether the game would refuse to move the frame or to change its mouse now.
local function isLocked(frame)
  return InCombatLockdown() and isProtected(frame)
end

-- Errors go where the player has those of all addons, but only one for each time that the radar takes the map.
local function report(message)
  if notes then
    if notes.hasReported then return end
    notes.hasReported = true
  end
  geterrorhandler()(message)
end

-- Runs a step, and an error in it, such as one in what another addon has hung on the map, stops no other step.
-- Returns what the step does, and false after an error.
local function try(step, ...)
  local isDone, result = pcall(step, ...)
  if isDone then return result end
  report(result)
  return false
end

-- Whose place the map has, also while it is hidden: "home", "ours", or "foreign" for everything else, also if the game
-- hides it. Another addon can use the same place as the radar, so there the size counts too.
local function readPlace()
  local count = Minimap:GetNumPoints()
  if count == 0 and isOwed then return "ours" end -- nobody can want that
  local home, parent = MinimapCluster.MinimapContainer, Minimap:GetParent()
  if count ~= 1 or not isPlain(parent, "table") or parent ~= home then return "foreign" end
  local point, other, otherPoint, x, y = Minimap:GetPoint(1)
  local width = Minimap:GetWidth()
  if not (isPlain(point, "string") and isPlain(other, "table") and isPlain(otherPoint, "string")
    and isPlain(x, "number") and isPlain(y, "number") and isPlain(width, "number")) then
    return "foreign"
  end
  if point ~= "CENTER" or otherPoint ~= "CENTER" or x ~= 0 or y ~= 0 then return "foreign" end
  if other == home then return "home" end
  if other == UIParent and notes then
    if isSame(width, notes.radarSize) then return "ours" end
    -- Something has gone wrong halfway, and nobody shows the map there.
    local isLeft = isSame(width, notes.width) or Minimap:GetAlpha() == 0
    if isOwed and isLeft then return "ours" end
  end
  return "foreign"
end

-- "home", "ours", "foreign", or "denied" for one that another addon has not let go when the radar took it. The radar
-- does not try that again until the next login or reload, or the map would flash each second. A map that the player has
-- hidden counts as foreign, because the radar cannot use it.
function ns.readMap()
  if isDenied then return "denied" end
  return Minimap:IsShown() and readPlace() or "foreign"
end

-- Returns how many yards the map shows from its middle to its edge, and whether it turns with the character.
function ns.getMapView()
  return C_Minimap.GetViewRadius(), isTurning()
end

-- What the game saves

local function getSaved()
  return BaggregateCharacterDB.ownMap
end

local function setQuestAreas(isShown)
  for index = 1, C_Minimap.GetNumTrackingTypes() do
    if C_Minimap.GetTrackingFilter(index).filterID == Enum.MinimapTrackingFilter.QuestPOIs then
      local info = C_Minimap.GetTrackingInfo(index)
      if info and info.active ~= isShown then C_Minimap.SetTracking(index, isShown) end
      return
    end
  end
end

-- The steps of giving back. Each returns true if nothing is left to do.

-- The colored areas of quests are always there in the game: its own menu cannot take them away.
local function giveQuestAreas()
  setQuestAreas(true)
  return true
end

local function giveRotation()
  if BaggregateDB.ownRotation and isTurning() then
    -- The game sets the size and the level of these three inside our call.
    local cluster = MinimapCluster
    if isLocked(cluster.MinimapContainer) or isLocked(cluster.ZoneTextButton) or isLocked(MinimapBackdrop) then
      return false
    end
    C_CVar.SetCVar(ROTATE, BaggregateDB.ownRotation)
    return not isTurning()
  end
  return true
end

-- Only for the present kind. The zoom of the other one can only be set while the map shows it.
local function giveZoom()
  mapKind = mapKind or getMapKind()
  local saved = getSaved()
  local zoom = saved and saved[mapKind]
  if zoom and Minimap:GetZoom() ~= zoom then Minimap:SetZoom(zoom) end
  return true
end

local function moveHome()
  if isLocked(Minimap) then return false end
  Minimap:SetPoint("CENTER", MinimapCluster.MinimapContainer, "CENTER", 0, 0) -- takes the place of our only point
  return true
end

-- Not if another addon has brought the map home with a size of its own.
local function resize()
  local width = Minimap:GetWidth()
  if (notes.comesHome or isSame(width, notes.radarSize)) and not isSame(width, notes.width) then
    if isLocked(Minimap) then return false end
    Minimap:SetSize(notes.width, notes.height)
  end
  return true
end

-- The size of the dots is a setting of Edit Mode, in percent, and 0 before that has its data. If it cannot be read the
-- second time either, they get their usual size.
local function giveDots()
  local isRead, percent = pcall(MinimapCluster.GetSettingValue, MinimapCluster, Enum.EditModeMinimapSetting.IconScale)
  local isUsable = isRead and isPlain(percent, "number") and percent >= 50 and percent <= 200
  Minimap:SetIconScale(isUsable and percent / 100 or 1)
  local isDone = isRead or notes.hasGuessedDots
  notes.hasGuessedDots = not isRead
  return isDone
end

local function hideDots()
  Minimap:SetIconScale(NO_DOTS)
  return false
end

local function giveAlpha(frame)
  if frame:GetAlpha() == 0 then frame:SetAlpha(notes.alphas[frame]) end
  return true
end

local function giveMouse(frame)
  if isLocked(frame) then return false end
  for index, names in ipairs(MOUSE) do
    if notes.mouse[index][frame] and not frame[names[1]](frame) then frame[names[2]](frame, true) end
  end
  return true
end

-- What the radar needs while it has the map

-- Returns whether something hangs on the frame.
local function takeMouse(frame)
  -- Asked by hand first, because this runs for each of what can be more than a thousand frames, each second.
  if frame:IsMouseClickEnabled() or frame:IsMouseMotionEnabled() or frame:IsMouseWheelEnabled() then
    for index, names in ipairs(MOUSE) do
      if frame[names[1]](frame) then
        notes.mouse[index][frame] = true
        frame[names[2]](frame, false)
      end
    end
  end
  return frame:GetNumChildren() > 0
end

-- The mouse of everything that hangs on the frame, and on that in turn. Also of what is hidden: other addons keep their
-- signs for the map and show them later, and may give them the mouse back each time. If a frame raises an error, the
-- next look tries once more. One that forbids addons to touch it is then left alone.
local function takeMouseBelow(frame)
  for _, child in ipairs({ frame:GetChildren() }) do
    notes.seenAt[child] = notes.lookCount
    local failures = notes.failures[child] or 0
    if failures < 2 then
      local isDone, hasChildren = pcall(takeMouse, child)
      if not isDone then
        notes.failures[child] = failures + 1
      elseif hasChildren then
        takeMouseBelow(child)
      end
    end
  end
end

-- Another addon can take a sign off the map and use it elsewhere, such as on the world map. There it needs its mouse,
-- and from then on it is no matter of ours. What stands in notes.alphas has never been a child of the map.
local function giveMouseToLost()
  for _, frames in ipairs(notes.mouse) do
    for frame in pairs(frames) do
      if notes.seenAt[frame] ~= notes.lookCount and not notes.alphas[frame] and try(giveMouse, frame) then
        for _, others in ipairs(notes.mouse) do others[frame] = nil end
      end
    end
  end
end

local function hideWithMap(frame)
  notes.alphas[frame] = frame:GetAlpha()
  frame:SetAlpha(0)
  takeMouse(frame)
end

-- When to look

-- Forgets what the game has back, and only that: the setting for turning, and the zoom of the present kind.
local function forget(hasRotation, hasZoom)
  if hasRotation then BaggregateDB.ownRotation = nil end
  local saved = getSaved()
  if not saved then return end
  if hasZoom then saved[mapKind] = nil end
  -- The other zoom has to wait for the next change between inside and outside, unless it was that of the radar.
  if saved.outside == 0 then saved.outside = nil end
  if saved.inside == 0 then saved.inside = nil end
  if next(saved) == nil then BaggregateCharacterDB.ownMap = nil end
end

local function listen()
  local saved = getSaved()
  ns.listen(eventFrame, {
    PLAYER_REGEN_DISABLED = isOwed, PLAYER_LEAVING_WORLD = isOwed, PLAYER_LOGOUT = isOwed,
    PLAYER_REGEN_ENABLED = isOwed or BaggregateDB.ownRotation ~= nil, -- refused in a fight right after the login
    MINIMAP_UPDATE_ZOOM = isOwed or saved ~= nil,
  })
end

-- Gives everything back that is still as the radar had it. Call it at any time and as often as needed.
-- Returns whether nothing is left. If something is, the looks of each second go on with it.
function ns.giveMapBack()
  isHeld = false
  if not isOwed then return true end

  -- First its place and its size, while it is still invisible and lets every click through
  local place = try(readPlace)
  if place == "ours" then
    notes.comesHome = true
    try(moveHome)
    place = try(readPlace)
  end
  if place == "foreign" and notes.isLeft then return false end -- it may do with the map what it wants
  -- One that does not let go has put the map where it wants it, and there it has to be seen again.
  local isHome = (place == "home" or place == "foreign" and isDenied) and try(resize)

  local isBack = isHome
  local function run(step, ...)
    isBack = try(step, ...) and isBack
  end
  if isHome or place == "foreign" then
    run(giveDots)
    for frame in pairs(notes.alphas) do
      if frame ~= Minimap then run(giveAlpha, frame) end
    end
    for _, frames in ipairs(notes.mouse) do
      for frame in pairs(frames) do
        if frame ~= Minimap then run(giveMouse, frame) end
      end
    end
  else
    run(hideDots) -- and what hangs on the map stays as it is, or it would be in the middle of the screen
  end
  run(giveRotation)
  run(giveQuestAreas)
  if isHome then
    run(giveZoom)
    run(giveMouse, Minimap)
    run(giveAlpha, Minimap)
  end

  -- Another addon may have saved all this as we had it. So once the map is home, it all has to be right once more.
  notes.isLeft = place == "foreign" and not isDenied
  if isBack then
    isOwed = false
    forget(true, true)
  end
  listen()
  return isBack
end

-- While the radar has the map: whether that is still right. What hangs on the map loses the mouse again.
local function isStillOurs()
  if ns.readMap() ~= "ours" or not isSame(Minimap:GetWidth(), notes.radarSize) then return false end
  if isProtected(Minimap) then return false end -- before a fight begins in which it could not go home any more
  if C_Minimap.ShouldUseHybridMinimap() then return false end -- the game now lays another map over this one
  notes.lookCount = notes.lookCount + 1
  takeMouseBelow(Minimap)
  giveMouseToLost()
  return true
end

-- After everything was given back: whether another addon has now put the map where it had found it, in the middle. Then
-- it all has to go back once more.
local function isOursAgain()
  if readPlace() ~= "ours" then return false end
  mapKind = getMapKind()
  local saved = getSaved() or {}
  saved[mapKind] = notes[mapKind]
  BaggregateDB.ownRotation, BaggregateCharacterDB.ownMap = notes.rotation, saved
  isOwed = true
  return true
end

-- Every second from the first time on that the radar had the map
local function look()
  C_Timer.After(SECONDS_BETWEEN_LOOKS, look) -- first, so that no error below can end it
  if isHeld and try(isStillOurs) or not isHeld and not isOwed and not try(isOursAgain) then return end
  ns.giveMapBack()
end

-- Everything that can fail before the first change comes first.
local function take()
  local width, height = Minimap:GetSize()
  local scale = UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()
  local newNotes = {
    width = width, height = height, radarSize = ns.RADAR_SIZE * UIParent:GetHeight() / SCREEN_HEIGHT * scale,
    alphas = { [Minimap] = Minimap:GetAlpha() }, mouse = { {}, {}, {} }, failures = {},
    lookCount = 0, seenAt = {},
  }
  local coordinates = MinimapCluster.MinimapContainer.PlayerCoords
  local _, eyeHangsOn = QueueStatusButton:GetPoint(1)
  local kind, zoom = getMapKind(), Minimap:GetZoom()
  local rotation = not isTurning() and C_CVar.GetCVar(ROTATE) or nil

  notes, mapKind = newNotes, kind
  -- What is saved already still waits to go back, for example after a logout in a fight. It is the player's own, and
  -- what the game has now may be left over from the radar.
  local saved = getSaved() or {}
  saved[kind] = saved[kind] or zoom
  BaggregateDB.ownRotation = BaggregateDB.ownRotation or rotation
  notes.rotation, notes.outside, notes.inside = BaggregateDB.ownRotation, saved.outside, saved.inside
  BaggregateCharacterDB.ownMap, BaggregateCharacterDB.hadRadar = saved, true
  isHeld, isOwed = true, true
  listen()
  if not isLooking then
    isLooking = true
    C_Timer.After(SECONDS_BETWEEN_LOOKS, look)
    EventRegistry:RegisterCallback("EditMode.Enter", ns.giveMapBack, eventFrame)
  end

  Minimap:SetAlpha(0) -- exactly 0, or the map can stay blank after a change between inside and outside
  takeMouse(Minimap)
  hideWithMap(coordinates)
  -- The eye of the group finder hangs on the map only where the game puts it. The player can move it elsewhere.
  if isPlain(eyeHangsOn, "table") and eyeHangsOn == Minimap then hideWithMap(QueueStatusButton) end
  Minimap:SetPoint("CENTER", UIParent, "CENTER", 0, 0) -- takes the place of its only point
  Minimap:SetSize(notes.radarSize, notes.radarSize)
  Minimap:SetZoom(1) -- with one step away and back the map draws itself anew
  Minimap:SetZoom(0)
  Minimap:SetIconScale(DOT_SCALE)
  if not isTurning() then C_CVar.SetCVar(ROTATE, "1") end
  setQuestAreas(false)
end

-- Makes the minimap the radar. Returns whether the radar has it, also if it had it before. It does not get it in a
-- fight, while the map is anywhere but in its own place, and as long as something is still missing from the last time.
-- An error in it goes on to the caller, after the map was given back.
function ns.takeMap()
  if isHeld then return ns.readMap() == "ours" end
  if isOwed or InCombatLockdown() or not Minimap:IsVisible() or isProtected(Minimap)
    or C_Minimap.ShouldUseHybridMinimap() or ns.readMap() ~= "home" then
    return false
  end
  isTaking = true
  local isDone, result = pcall(take)
  isTaking = false
  if isDone then isDone, result = pcall(isStillOurs) end -- which also takes the mouse of all that hangs on the map
  if isDone and result then return true end

  if isDone then -- another addon has changed it at once
    isDenied = true
    -- Wherever it is now, without an anchor it counts as ours and goes home.
    if try(readPlace) == "foreign" then try(Minimap.ClearAllPoints, Minimap) end
  elseif notes then
    notes.hasReported = true -- the caller tells of it
  end
  ns.giveMapBack()
  if not isDone then error(result, 0) end
  return false
end

local handlers = { PLAYER_REGEN_DISABLED = ns.giveMapBack, PLAYER_LEAVING_WORLD = ns.giveMapBack }

-- Also before a reload. If another addon has the map now, not everything is back, but the setting can be. Kept for
-- later it would stop the map of the next character, which may turn in a look of its own from Edit Mode.
function handlers.PLAYER_LOGOUT()
  local isBack = ns.giveMapBack()
  if not isTurning() then BaggregateDB.ownRotation = nil end
  return isBack
end

-- The map has another zoom, or it has changed between inside and outside, and then it has the zoom of the other kind.
function handlers.MINIMAP_UPDATE_ZOOM()
  if isTaking then return end -- if it comes inside our own call
  mapKind = nil
  mapKind = getMapKind()
  local saved = getSaved()
  if isHeld then
    -- The character counts as inside up to 0.1 seconds before the map changes. If the event about our own zoom comes in
    -- between, the 0 that is there is not yet the zoom of the new kind.
    if (saved[mapKind] or 0) == 0 then
      saved[mapKind] = Minimap:GetZoom()
      notes[mapKind] = saved[mapKind]
    end
    if Minimap:GetZoom() ~= 0 then Minimap:SetZoom(0) end
  elseif saved and not isOwed then
    forget(false, giveZoom())
    listen()
  end
end

-- What was left over at the logout before, and what a crash has left. Everything but these settings the game has set
-- anew by itself.
local function giveLeftovers()
  if isOwed then return end -- the radar has the map already, and has taken over what was saved
  mapKind = nil
  forget(try(giveRotation), try(giveZoom))
  try(giveQuestAreas)
  listen()
end

function handlers.PLAYER_REGEN_ENABLED()
  if isOwed then return ns.giveMapBack() end
  giveLeftovers()
end

-- Comes once at a login and once at a reload. The saved tables are there by then.
function handlers.PLAYER_LOGIN()
  local saved = getSaved()
  if saved ~= nil then
    if type(saved) ~= "table" then saved = {} end
    local function isZoom(zoom)
      return type(zoom) == "number" and zoom >= 0 and zoom < Minimap:GetZoomLevels() and zoom % 1 == 0
    end
    BaggregateCharacterDB.ownMap = {
      outside = isZoom(saved.outside) and saved.outside or nil, inside = isZoom(saved.inside) and saved.inside or nil,
    }
  end
  if BaggregateDB.ownRotation == "0" then
    eventFrame:RegisterEvent("PLAYER_LOGOUT") -- the logout can come before the lines below run
  else
    BaggregateDB.ownRotation = nil -- damaged, or nothing
  end
  C_Timer.After(SECONDS_BEFORE_START, function()
    -- The switch too, because a crash in the first session with the radar has left no mark.
    if getSaved() or BaggregateDB.ownRotation or BaggregateCharacterDB.hadRadar or ns.isRadarOn() then
      giveLeftovers()
    end
  end)
end

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(_, event)
  if try(handlers[event]) == false then ns.giveMapBack() end -- after an error, and otherwise once more
end)

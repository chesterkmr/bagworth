-- The radar: the game's own minimap, large and without its ground around the character, with rings of ours below its
-- dots at the places where the player gathered before. This file knows when it is open and draws what is ours: two
-- dotted lines for 100 and 200 yards, the sign of what is tracked, and the rings, which move in every frame.
-- What has a ring, where it stands and when the radar may be open is in RadarRules.lua. The minimap itself belongs to
-- RadarMap.lua, which also brings it home if anything here fails.
--
-- Everything that the game starts here goes through run: an error gives the minimap back, closes the radar until the
-- next login or reload, and goes on to where the player has the errors of all addons.
--
-- The frame of the radar has the one OnUpdate of the addon, because nothing tells when the character has moved or
-- turned. It runs only while the radar is open, and it makes no table, no text and no function.

local addonName, ns = ...

local RING_FILE = "Interface\\AddOns\\" .. addonName .. "\\images\\RadarRing"

-- Sizes in units of a screen that is 768 high. Only the texts are as large as anywhere in the interface.
local SCREEN_HEIGHT = 768
local LINES = { { yards = 100, dots = 28 }, { yards = 200, dots = 56 } }
local LINE_DOT_EDGE, LINE_DOT = 4.4, 2.4
local LINE_TEXT = 0.74 -- of its distance from the middle, both to the right and down
local RING_SIZE = 32 -- of the whole picture
local SIGN_ABOVE_MIDDLE = 258
local FADE_SECONDS = 0.2

local SECONDS_BETWEEN_LOOKS = 1
local SECONDS_AFTER_FIGHT = 2.1 -- a moment more than what RadarRules.lua waits for
local SECONDS_AFTER_LOADING = 3 -- until then the game may still tell the old zone, see Zones.lua
local NEVER = math.huge

local eventFrame = CreateFrame("Frame")
local radar -- the frame with our parts, made when it is needed for the first time

local isBroken = false -- after an error, until the next login or reload
local isTicking = false -- whether the next look is on its way
local isFighting = false
local calmSince -- when the last fight ended, nil if none did while the switch was on
local loadedAt = NEVER -- when the loading screen will have been gone for long enough
local kinds, firstKind = {}, nil -- what the character tracks, from ns.getTrackedKinds
local facts = {} -- for RadarRules.lua, filled anew each time

local rings = {} -- the places that have one, from ns.chooseRings
local ringFrames = {} -- one for each of them, used again
local needsRings = false -- whether the places have to be chosen anew
local lastX, lastY, lastDirection -- for which the rings stand where they are
local radius, isTurning -- of the map, from ns.getMapView

-- The rings

-- Returns the ring of a place. Only its middle counts.
function ns.createPlaceRing(parent)
  local ring = CreateFrame("Frame", nil, parent)
  ring:SetSize(1, 1)
  ring:SetUsingParentLevel(true)
  local picture = ring:CreateTexture(nil, "ARTWORK")
  picture:SetTexture(RING_FILE)
  picture:SetSize(RING_SIZE, RING_SIZE)
  picture:SetPoint("CENTER", ring, "CENTER", 0, 0)
  return ring
end

local function hideRings(first)
  for index = first, #ringFrames do ringFrames[index]:Hide() end
end

local function chooseRings(x, y, continent)
  ns.chooseRings(ns.getPlaces(), x, y, continent, kinds, rings)
  for index, place in ipairs(rings) do
    local ring = ringFrames[index]
    if not ring then
      ring = ns.createPlaceRing(radar.shapes)
      ringFrames[index] = ring
    end
    local hasRays = ns.hasRareFind(place.number)
    if hasRays and not ring.rays then ring.rays = ns.createPlaceRays(ring) end
    if ring.rays then ring.rays:SetShown(hasRays) end
  end
  hideRings(#rings + 1)
end

-- Runs in every frame.
local function moveRings()
  local x, y, continent = ns.getPosition()
  local direction = ns.getDirection()
  if x and needsRings then
    needsRings = false
    chooseRings(x, y, continent)
  elseif x == lastX and y == lastY and direction == lastDirection then
    return
  end
  lastX, lastY, lastDirection = x, y, direction

  if not x or not direction then return hideRings(1) end -- they come back as soon as the game tells both again
  if not isTurning then direction = 0 end
  local cosine, sine = math.cos(direction), math.sin(direction)
  for index, place in ipairs(rings) do
    local right, up = ns.getRingSpot(place, x, y, cosine, sine, radius)
    if right then ringFrames[index]:SetPoint("CENTER", radar.shapes, "CENTER", right, up) end
    ringFrames[index]:SetShown(right ~= nil) -- not beyond the edge of the map
  end
end

-- Our parts

local run -- a function, see below

local function createLine(line)
  local dots = {}
  for index = 1, line.dots do
    local edge = ns.createCircle(radar.shapes, "BACKGROUND", LINE_DOT_EDGE, nil, 1)
    edge:SetVertexColor(0, 0, 0, 0.45)
    local dot = ns.createCircle(radar.shapes, "BACKGROUND", LINE_DOT, edge, 2)
    dot:SetVertexColor(1, 1, 1, 0.8)
    dots[index] = { edge = edge, dot = dot }
  end
  local text = radar:CreateFontString(nil, "BORDER", "BaggregateFontHighlightSmall")
  text:SetText(("%d"):format(line.yards))
  return { dots = dots, text = text }
end

local function createParts()
  radar = CreateFrame("Frame", nil, UIParent)
  radar:Hide()
  radar:SetSize(1, 1)
  radar:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  radar:SetFrameStrata("BACKGROUND") -- the map is on LOW, so its dots lie over everything here
  radar:SetFrameLevel(0)

  radar.fade = radar:CreateAnimationGroup()
  local fade = radar.fade:CreateAnimation("Alpha")
  fade:SetDuration(FADE_SECONDS)
  fade:SetSmoothing("OUT")
  fade:SetFromAlpha(0)
  fade:SetToAlpha(1)

  radar.shapes = CreateFrame("Frame", nil, radar) -- everything but the texts, in units of a screen that is 768 high
  radar.shapes:SetSize(1, 1)
  radar.shapes:SetPoint("CENTER", radar, "CENTER", 0, 0)
  radar.shapes:SetUsingParentLevel(true)

  radar.lines = {}
  for index, line in ipairs(LINES) do radar.lines[index] = createLine(line) end
  radar.sign, radar.drawKind = ns.createKindSign(radar.shapes)
  radar.sign:SetPoint("CENTER", radar.shapes, "CENTER", 0, SIGN_ABOVE_MIDDLE)

  radar:SetScript("OnUpdate", function() run(moveRings) end)
end

-- Gives both lines their places. In a cave the map shows less, and a line beyond its edge goes.
local function drawLines()
  local factor = UIParent:GetHeight() / SCREEN_HEIGHT
  radar.shapes:SetScale(factor)
  for index, line in ipairs(LINES) do
    local parts, distance = radar.lines[index], line.yards / radius * ns.RADAR_SIZE / 2
    local isShown = line.yards <= radius
    for number, dot in ipairs(parts.dots) do
      local angle = 2 * math.pi * number / line.dots
      dot.edge:SetPoint("CENTER", radar.shapes, "CENTER", math.cos(angle) * distance, math.sin(angle) * distance)
      dot.edge:SetShown(isShown)
      dot.dot:SetShown(isShown)
    end
    local offset = distance * LINE_TEXT * factor
    parts.text:SetPoint("CENTER", radar, "CENTER", offset, -offset)
    parts.text:SetShown(isShown)
  end
end

-- Shows our parts, or brings them up to date if they are there already.
local function show()
  if not radar then createParts() end
  local isNew, newRadius, isTurningNow = not radar:IsShown(), ns.getMapView()
  if isNew or newRadius ~= radius then
    radius = newRadius
    drawLines()
  end
  isTurning, needsRings = isTurningNow, true
  radar.drawKind(firstKind)
  if isNew then
    moveRings() -- otherwise the old ones would be there for one frame
    radar:Show()
    radar.fade:Restart()
  end
end

local function close()
  if radar then radar:Hide() end
  ns.giveMapBack()
end

-- When it is open

function ns.isRadarOn()
  return BaggregateDB.radar == true
end

local function gatherFacts()
  local zone, zoneKind = ns.getZone()
  facts.isOn, facts.isBroken = ns.isRadarOn(), isBroken
  facts.hasSkill, facts.isTracking = next(ns.getGatherSkills()) ~= nil, firstKind ~= nil
  facts.isFighting, facts.calmSeconds = isFighting, calmSince and GetTime() - calmSince
  facts.isLoading = GetTime() < loadedAt
  facts.isResting, facts.isOutside = IsResting(), zone ~= nil and zoneKind == nil
  facts.isDead = UnitIsDeadOrGhost("player")
  facts.isEditing, facts.hasGamepad = EditModeManagerFrame:IsEditModeActive(), InputUtil.IsGamepadUIEnabled()
  facts.map = ns.readMap()
end

-- Opens or closes the radar by how everything is now. Call it whenever something may have changed.
local function follow()
  gatherFacts()
  if ns.mayRadarOpen(facts) and ns.takeMap() then
    show()
  else
    close()
  end
end

function run(act, ...)
  if isBroken then return end
  local isDone, message = pcall(act, ...)
  if isDone then return end
  isBroken = true
  close()
  geterrorhandler()(message)
end

-- For everything that no event tells, such as what another addon does with the minimap, and for new rings
local function look()
  isTicking = ns.isRadarOn() and not isBroken
  if isTicking then
    C_Timer.After(SECONDS_BETWEEN_LOOKS, look)
    run(follow)
  end
end

local handlers = {}

function handlers.PLAYER_REGEN_DISABLED()
  isFighting = true -- the game forbids nothing yet, so it does not say so either
  follow()
end

function handlers.PLAYER_REGEN_ENABLED()
  isFighting, calmSince = false, GetTime()
  follow()
  C_Timer.After(SECONDS_AFTER_FIGHT, function() run(follow) end)
end

function handlers.PLAYER_LEAVING_WORLD()
  loadedAt = NEVER
  follow()
end
handlers.PLAYER_LOGOUT = handlers.PLAYER_LEAVING_WORLD -- nothing that still comes may open the radar again

function handlers.MINIMAP_UPDATE_TRACKING()
  kinds, firstKind = ns.getTrackedKinds()
  follow()
end

-- The character has gone into a cave or out of it. Also comes while the map is taken and given back, when our parts are
-- not there.
function handlers.MINIMAP_UPDATE_ZOOM()
  if radar and radar:IsShown() then show() end
end

-- After another size of the screen or of the interface it opens again with the next look, and then it fits.
handlers.UI_SCALE_CHANGED, handlers.DISPLAY_SIZE_CHANGED = close, close

for _, event in ipairs({
  "PLAYER_UPDATE_RESTING", "ZONE_CHANGED_NEW_AREA", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
}) do
  handlers[event] = follow
end

local function listen()
  local isNeeded = {}
  for event in pairs(handlers) do isNeeded[event] = ns.isRadarOn() end
  ns.listen(eventFrame, isNeeded)
end

local function followEditMode() run(follow) end

-- After the switch was turned on, and after each loading screen with the switch on
local function start()
  listen()
  EventRegistry:RegisterCallback("EditMode.Enter", followEditMode, eventFrame)
  EventRegistry:RegisterCallback("EditMode.Exit", followEditMode, eventFrame)
  isFighting = InCombatLockdown()
  kinds, firstKind = ns.getTrackedKinds()
  follow()
  if not isTicking then
    isTicking = true
    C_Timer.After(SECONDS_BETWEEN_LOOKS, look)
  end
end

-- The switch "Radar", for all characters. Nothing else writes it.
function ns.switchRadar(isOn)
  BaggregateDB.radar = isOn or nil
  if isOn then
    run(start)
  else
    listen()
    run(close)
  end
end

-- After a login, a reload and every other loading screen
local function onEnteringWorld()
  loadedAt = GetTime() + SECONDS_AFTER_LOADING
  if not ns.isRadarOn() then return end
  listen() -- another loading screen can come before the next line runs
  C_Timer.After(SECONDS_AFTER_LOADING, function() run(start) end)
end

eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_ENTERING_WORLD" then
    onEnteringWorld()
  else
    run(handlers[event])
  end
end)

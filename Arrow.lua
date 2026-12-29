-- The arrow to the beam, with a switch of its own, off at first. It helps the player to find a herb or vein whose beam
-- has come but is not in sight. An arrow beside the character points toward the place where this node was gathered
-- before, or where the addon GatherMate2 knows one, or says that it is behind the camera. And a second sign of the
-- beam stays at the edge of the screen while the node is beside it. Which arrow is there, and to which place, is
-- decided in BeamRules.lua. The sign is drawn by Beams.lua, because it hangs on the plate. The arrow hangs on nothing
-- of the game.
--
-- The beam never depends on anything in here: NearBeam.lua calls this file last, and everything goes through run. After
-- an error the part in which it was is gone until the next login or reload, and the page of the options says so.
--
-- With the switch off nothing of this is made, heard or asked.

local addonName, ns = ...

local ARROW_FILE = "Interface\\AddOns\\" .. addonName .. "\\images\\BeamArrow"

-- Sizes in units of a screen that is 768 high. The text alone keeps to UI units.
local SCREEN_HEIGHT = 768
local ARROW_SIZE = 36 -- of the whole picture. The head in it is 29 long and 24 wide with its edge
local CIRCLE, CIRCLE_BELOW_MIDDLE = 100, 40 -- on which the middle of the arrow stands, around the character
local TEXT_BELOW_ARROW = 22 -- from the middle of the arrow to the strip of the text
local FADE_SECONDS = 0.2

local UP, DOWN = math.pi / 2, -math.pi / 2 -- the picture points up. Angles count from the right, against the clock

local broken = {} -- [part of this file] = true after an error in it, until the next login or reload
local unit, node -- of the beam that is there, nil for none. Known with the switch off too
local facts = { seconds = 0, isTooHard = false, isGathering = false, isBehind = false } -- for ns.chooseArrow
local startedAt = 0 -- from when the seconds count
local spot -- the one place where the node can be, nil if none is known
local shown -- which arrow is there, "place", "behind" or nil

-- Each made when it is needed for the first time
local arrow
local clock -- shown while an arrow is there or can still come by itself. Its OnUpdate turns it and lets it go
local cameraFrame -- hears when the node gets behind the camera

function ns.isArrowOn()
  return BaggregateDB.beamArrow == true
end

-- For the note beside the switch
function ns.isArrowBroken()
  return next(broken) ~= nil
end

local stop -- a function, see below

-- Runs a part of this file and returns what it returns, two values at most. After an error it never runs again until
-- the next login or reload, and the game hears of the error once.
local function run(part, act, ...)
  if broken[part] then return end
  local isDone, result, second = pcall(act, ...)
  if isDone then return result, second end
  broken[part] = true
  if part == "arrow" then pcall(stop) elseif part == "edge" then pcall(ns.hideEdgeSign) end
  geterrorhandler()(result)
  pcall(ns.drawOptions) -- the note beside the switch
end

-- The arrow

-- Angle: where it stands around the character, and where it points
local function turn(angle)
  arrow.head:SetPoint("CENTER", arrow.shape, "CENTER", math.cos(angle) * CIRCLE,
    math.sin(angle) * CIRCLE - CIRCLE_BELOW_MIDDLE)
  arrow.head:SetRotation(angle - UP)
end

function ns.paintArrow()
  if arrow then
    local red, green, blue = ns.readBeamColor(ns.getBeamColor())
    arrow.head:SetVertexColor(red, green, blue) -- its edge is black and stays so
  end
end

local function createFade(from, to)
  local group = arrow:CreateAnimationGroup()
  local fade = group:CreateAnimation("Alpha")
  fade:SetDuration(FADE_SECONDS)
  fade:SetSmoothing("OUT")
  fade:SetFromAlpha(from)
  fade:SetToAlpha(to)
  return group
end

local function createArrow()
  local frame = CreateFrame("Frame", nil, UIParent)
  frame:Hide()
  frame:SetSize(1, 1) -- only its middle counts
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  frame:SetFrameStrata("BACKGROUND") -- below every window
  arrow = frame
  arrow.shape = CreateFrame("Frame", nil, arrow) -- in units of a screen that is 768 high
  arrow.shape:SetSize(1, 1)
  arrow.shape:SetPoint("CENTER", arrow, "CENTER", 0, 0)
  arrow.head = arrow.shape:CreateTexture(nil, "ARTWORK")
  arrow.head:SetTexture(ARROW_FILE)
  arrow.head:SetSize(ARROW_SIZE, ARROW_SIZE)
  arrow.text, arrow.drawText = ns.createTextStrip(arrow, "Behind you")
  EventRegistry:RegisterCallback("Baggregate.TextSize", function() arrow.drawText() end, arrow)

  arrow.comes, arrow.goes = createFade(0, 1), createFade(1, 0)
  arrow.goes:SetToFinalAlpha(true) -- or it would be there again for a moment, until the next line hides it
  arrow.goes:SetScript("OnFinished", function() arrow:Hide() end)
  -- Also when the player hides the whole interface. Then nothing tells that the fading ever comes to its end, so the
  -- arrow is gone at once. With the interface it comes back only if follow still wants it.
  arrow:SetScript("OnHide", function()
    arrow:Hide()
    shown = nil
  end)
  ns.paintArrow()
end

-- Lets the arrow come, change or go. One toward a place gets its angle after this.
local function show(which)
  shown = which
  if not which then
    if arrow and arrow:IsShown() then
      arrow.comes:Stop()
      arrow.goes:Restart()
    end
    return
  end
  if not arrow then createArrow() end
  local factor = UIParent:GetHeight() / SCREEN_HEIGHT
  arrow.shape:SetScale(factor)
  if which == "behind" then turn(DOWN) end
  arrow.text:SetShown(which == "behind")
  arrow.drawText()
  arrow.text:SetPoint("TOP", arrow.head, "CENTER", 0, -TEXT_BELOW_ARROW * factor)
  arrow.goes:Stop()
  arrow:SetAlpha(1)
  arrow:Show()
  arrow.comes:Restart()
end

-- Returns the yards and the angle to the spot, nil if the game does not tell where the character is or where it looks.
local function askWay()
  local x, y, continent = ns.getPosition()
  local direction = x and continent == spot.continent and ns.getDirection()
  if direction then return ns.getWay(spot, x, y, direction) end
end

-- Brings the arrow up to date. It runs in every frame while there is one, so it makes no table, no text and no
-- function, and it asks for place and direction only while a spot is known and the ten seconds go on.
local function follow()
  facts.seconds = GetTime() - startedAt
  local isOver, angle = ns.isArrowOver(facts), nil
  facts.yards = nil
  if spot and not isOver then facts.yards, angle = run("place", askWay) end
  local which = ns.chooseArrow(facts)
  local needsClock = not isOver and (which ~= nil or spot ~= nil)
  if not UIParent:IsVisible() then which = nil end -- the clock runs again as soon as the interface is back
  if which ~= shown then show(which) end
  if which == "place" then turn(angle) end

  if needsClock and not clock then
    clock = CreateFrame("Frame", nil, UIParent)
    clock:SetScript("OnUpdate", function() run("arrow", follow) end)
  end
  if clock then clock:SetShown(needsClock) end
end

local function findSpot()
  local x, y, continent = ns.getPosition()
  if not x then return end
  node.mateNumber = ns.getMateNumber(node.kind, node.name)
  return ns.findSpot(ns.getPlaces(), ns.getMatePlaces(), ns.getTakenSpots(), node, x, y, continent)
end

-- The ten seconds begin.
local function restart()
  startedAt = GetTime()
  spot = run("place", findSpot)
end

-- Camera and sign at the edge. Whether the game tells of the camera for herbs and veins nobody has seen, so nothing
-- told counts as not behind it.

local function isYes(value)
  return type(value) == "boolean" and not issecretvalue(value) and value
end

local function askCamera()
  return C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)
end

local function followEdge()
  if facts.isTooHard or facts.isBehind then
    ns.hideEdgeSign()
  else
    run("edge", ns.drawEdgeSign, node.kind)
  end
end

local function onCamera(_, _, _, isBehind)
  local wasBehind = facts.isBehind
  facts.isBehind = isYes(isBehind)
  if facts.isBehind and not wasBehind then restart() end
  follow()
  followEdge()
end

local function listenToCamera()
  if not cameraFrame then
    cameraFrame = CreateFrame("Frame") -- of its own: an event that the game does not know raises an error
    cameraFrame:SetScript("OnEvent", function(...) run("arrow", onCamera, ...) end)
  end
  cameraFrame:RegisterUnitEvent("NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED", unit)
end

-- isNew: whether the beam has just come to this node, or the switch was turned on beside it
local function update(isNew)
  facts.isTooHard = node.isTooHard or false
  if isNew then
    restart()
    facts.isBehind = isYes(run("camera", askCamera))
    run("camera", listenToCamera)
  end
  follow()
  followEdge()
end

function stop()
  if cameraFrame then cameraFrame:UnregisterEvent("NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED") end
  if clock then clock:Hide() end
  if shown then show(nil) end
  ns.hideEdgeSign()
end

-- For NearBeam.lua and Nodes.lua. None of these raises an error.

-- After each drawing of the beam. beamUnit: the unit of its plate. beamNode: from ns.readNode, with isTooHard if the
-- character cannot gather it. isNew: whether the beam has just come to this node
function ns.helpToBeam(beamUnit, beamNode, isNew)
  unit, node = beamUnit, beamNode
  if isNew then facts.isGathering = false end
  if ns.isArrowOn() then run("arrow", update, isNew) end
end

-- When the beam goes. The arrow fades, also in a fight, because it hangs on nothing of the game.
function ns.endHelp()
  unit, node = nil, nil
  pcall(stop)
end

-- When the player begins to gather. For this node the arrow does not come again.
function ns.tellGathering()
  facts.isGathering = true
  if unit and ns.isArrowOn() then run("arrow", follow) end
end

-- The switch "Arrow to the beam", for all characters. A beam that is there has its arrow at once.
function ns.switchArrow(isOn)
  BaggregateDB.beamArrow = isOn or nil
  if not isOn then
    pcall(stop)
  elseif unit then
    run("arrow", update, true)
  end
end

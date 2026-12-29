-- Run from the repo root: luajit tests/arrow_test.lua
-- Loads the files for the light beam with the world of tests/world.lua. Checks the arrow to the beam: when it comes and
-- goes, how it looks, the sign at the edge of the screen, and above all that the beam is the same with it and without
-- it, whatever the game answers.
-- Sizes are written out here from the build-sheet.md of add-skill-to-beam and never read from the addon.

local jit = require("jit")
local world = dofile("tests/world.lua")

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s:\nexpected %s\ngot %s"):format(name, tostring(expected), tostring(actual)))
end

local HERBALISM, MINING = 182, 186
local PEACEBLOOM = { name = "Peacebloom", id = 1618 } -- needs 1
local COPPER = { name = "Copper Vein", id = 1731 } -- needs 1
local TIN = { name = "Tin Vein", id = 1732 } -- needs 65
local LOTUS = { name = "Black Lotus", id = 176589 }
local MAILBOX = { name = "Mailbox", id = 142094 }

local ARROW = "Interface\\AddOns\\Baggregate\\images\\BeamArrow"
local CAMERA_EVENT = "NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED"
local MIDDLE_X, MIDDLE_Y = world.SCREEN_WIDTH / 2, world.SCREEN_HEIGHT / 2

-- A login that is over, with both switches on. saved: what differs in the saved table. character: as for world.login
local function start(saved, character)
  local disk = world.newDisk()
  disk.saved = { nearBeam = true, beamArrow = true }
  for name, value in pairs(saved or {}) do disk.saved[name] = value end
  local game = world.login(disk, character)
  game.pass(6)
  return game
end
local function pick(game, node, isBehind)
  game.pick(nil)
  game.isBehindCamera = isBehind or false
  game.pick(node)
end

local function find(game, accepts)
  for _, object in ipairs(game.created) do if accepts(object) then return object end end
end
local function findHead(game) return find(game, function(object) return object.file == ARROW end) end

-- The arrow: "none", "going" while it fades out, or "Behind you"
local function readArrow(game)
  local head = findHead(game)
  if not head or not head:IsVisible() then return "none" end
  local arrow = head.parent.parent
  if game.isRunning(arrow.goes) then return "going" end
  local text = find(game, function(object) return object.text == "Behind you" end)
  assert(text:IsVisible(), "an arrow without its words")
  expectEqual("the arrow points down", ("%.3f"):format(math.abs(head.rotation)), ("%.3f"):format(math.pi))
  return "Behind you"
end

-- The frame of the sign at the edge, which is as large as a sign. All other frames of the beam are points.
local function isEdgeFrame(object)
  return rawget(object, "width") == 33.3 and rawget(object, "frameType") ~= nil
end
-- The sign at the edge: nil, or its middle on the screen
local function readEdge(game)
  local frame = find(game, function(object) return isEdgeFrame(object) and object:IsVisible() end)
  if not frame then return end
  local left, right, top, bottom = game.see(frame)
  expectEqual("size of the sign at the edge", ("%.2f %.2f"):format(right - left, top - bottom), "33.30 33.30")
  return ("%.2f %.2f"):format((left + right) / 2, (top + bottom) / 2)
end

-- All that stands on the plate but for the sign at the edge, as a text with each part, its place, color and brightness
local function describeBeam(game)
  local lines = {}
  for _, part in ipairs(game.listSeen()) do
    local object = part.object
    local above, isEdge = object, false
    while above do
      isEdge = isEdge or isEdgeFrame(above)
      above = rawget(above, "parent")
    end
    if not isEdge then
      table.insert(lines, ("%s %.3f %.3f %.3f %.3f %s %s"):format(
        tostring(object.file or object.atlas or object.text or object.gradient or object.color), part.left, part.right,
        part.top, part.bottom, tostring(object.tint), part.alpha))
    end
  end
  return table.concat(lines, "\n")
end

local function expectNothingRuns(name, game)
  for _, object in ipairs(game.created) do
    assert(not object.scripts.OnUpdate or not object:IsVisible(), name .. ": something runs in every frame")
  end
end
local function expectOffPlates(name, game)
  for _, object in ipairs(game.created) do
    assert(not game.isOnPlate(object), name .. ": something of ours is still on a nameplate")
  end
end

-- "The arrow to the beam", without places

do
  local game = start()
  expectEqual("nothing near", readArrow(game), "none")
  pick(game, PEACEBLOOM, true)
  expectEqual("Behind the camera", readArrow(game), "Behind you")
  pick(game, PEACEBLOOM, false)
  game.pass(0.3)
  expectEqual("Nothing to say", readArrow(game), "none")
  expectNothingRuns("Nothing to say", game)
  pick(game, MAILBOX, true)
  game.pass(0.3)
  expectEqual("another object behind the camera", readArrow(game), "none")
  expectEqual("sounds", #game.sounds, 0)
  expectEqual("lines in the chat", #game.chat, 0)
end

-- "The arrow goes by itself"

do -- "Ten seconds" and "Turning away again"
  local game = start()
  pick(game, COPPER, true)
  game.pass(9.9)
  expectEqual("after 9.9 seconds", readArrow(game), "Behind you")
  game.pass(0.1)
  expectEqual("after ten seconds", readArrow(game), "going")
  expectNothingRuns("after ten seconds", game)
  game.pass(0.1)
  expectEqual("it still fades", readArrow(game), "going")
  game.pass(0.1)
  expectEqual("it is gone", readArrow(game), "none")
  expectEqual("the beam stays", describeBeam(game) ~= "", true)
  game.turnCamera(true) -- the same once more is no news
  expectEqual("still behind", readArrow(game), "none")
  game.turnCamera(false)
  expectEqual("in sight", readArrow(game), "none")
  game.pass(20)
  game.turnCamera(true)
  expectEqual("Turning away again", readArrow(game), "Behind you")
  game.pass(5)
  game.turnCamera(false)
  expectEqual("it is in sight again before the ten seconds are over", readArrow(game), "going")
  game.pass(1)
  game.turnCamera(true)
  game.pass(9.9)
  expectEqual("ten seconds anew", readArrow(game), "Behind you")
  game.pass(0.2) -- tenths do not add up exactly
  expectEqual("and over again", readArrow(game), "going")
  -- It comes while it still fades out.
  game.turnCamera(false)
  game.turnCamera(true)
  expectEqual("back while it fades", readArrow(game), "Behind you")
  game.pass(1)
  expectEqual("and it stays", readArrow(game), "Behind you")
end

do -- "Gathering", also with the camera turned away afterwards. The next node has its arrow again.
  local game = start()
  pick(game, COPPER, true)
  game.cast(2576, "Copper Vein")
  expectEqual("Gathering", readArrow(game), "going")
  game.pass(1)
  game.turnCamera(false)
  game.turnCamera(true)
  expectEqual("Gathering, and the camera turns", readArrow(game), "none")
  game.fire("SKILL_LINES_CHANGED")
  expectEqual("Gathering, and the beam is drawn anew", readArrow(game), "none")
  game.interrupt()
  game.turnCamera(false)
  game.turnCamera(true)
  expectEqual("the gathering was interrupted", readArrow(game), "none")
  pick(game, PEACEBLOOM, true)
  expectEqual("the next node", readArrow(game), "Behind you")
  game.cast(8613, "Young Wolf") -- skinning, and a spell of the character
  game.cast(1464, nil)
  expectEqual("another spell", readArrow(game), "Behind you")
end

do -- "Too hard": no arrow and no sign at the edge, and both as soon as the missing point has come
  local game = start()
  game.ranks = { [MINING] = { 64, 75 } }
  pick(game, TIN, true)
  expectEqual("Too hard", readArrow(game), "none")
  game.turnCamera(false)
  expectEqual("Too hard, edge", readEdge(game), nil)
  game.turnCamera(true)
  expectEqual("Too hard, the camera turns", readArrow(game), "none")
  game.learn(MINING, 65, 75)
  expectEqual("the missing point", readArrow(game), "Behind you")
  game.turnCamera(false)
  assert(readEdge(game), "no sign at the edge after the missing point")
  -- A refusal tells that a node is too hard, whose skill nobody knew.
  game.ranks = { [HERBALISM] = { 20, 75 } }
  pick(game, { name = "Peacebloom", id = 657382 }, true)
  expectEqual("nobody knows its skill", readArrow(game), "Behind you")
  game.showError("Requires Herbalism 50")
  expectEqual("refused", readArrow(game), "going")
  game.turnCamera(false)
  expectEqual("refused, edge", readEdge(game), nil)
end

-- With the beam, in a fight and with the switches: it goes, and nothing of it is left on a plate or runs on.
for name, way in pairs({
  ["the beam goes"] = { function(game) game.pick(nil) end, function(game) game.pick(COPPER) end },
  ["a fight"] = { function(game) game.startFight() end, function(game) game.endFight() end },
  ["a flight"] = { function(game) game.fire("PLAYER_CONTROL_LOST") end,
    function(game) game.fire("PLAYER_CONTROL_GAINED") end },
  ["the switch of the beam"] = { function(game) game.ns.switchNearBeam(false) end, function(game)
    game.ns.switchNearBeam(true)
    pick(game, COPPER, true)
  end },
  ["the switch of the arrow"] = { function(game) game.ns.switchArrow(false) end,
    function(game) game.ns.switchArrow(true) end },
}) do
  local game = start()
  pick(game, COPPER, true)
  game.pass(3)
  way[1](game)
  expectEqual(name, readArrow(game), "going")
  expectEqual(name .. ", edge", readEdge(game), nil)
  expectEqual(name .. ", is the camera heard", game.isHeard(CAMERA_EVENT), false)
  expectNothingRuns(name, game)
  if name ~= "the switch of the arrow" then expectOffPlates(name, game) end
  game.pass(1)
  expectEqual(name .. ", a second later", readArrow(game), "none")
  way[2](game)
  expectEqual(name .. ", and back", readArrow(game), "Behind you")
  game.pass(9.9)
  expectEqual(name .. ", and back for ten seconds", readArrow(game), "Behind you")
  way[1](game)
  way[2](game)
  expectEqual(name .. ", off and on at once", readArrow(game), "Behind you")
  expectEqual(name .. ", errors", #game.mistakes, 0)
end

-- With the switch off nothing of it is made, heard or asked, and the beam has all that it has otherwise.
do
  local game = start({ beamArrow = false })
  for _, node in ipairs({ COPPER, PEACEBLOOM, TIN }) do
    pick(game, node, true)
    game.pass(1)
    game.turnCamera(false)
    game.cast(2576, "Copper Vein")
  end
  expectEqual("switch off, questions about the camera", game.cameraQuestions, 0)
  expectEqual("switch off, is the camera heard", game.isHeard(CAMERA_EVENT), false)
  expectEqual("switch off, the picture", findHead(game), nil)
  expectEqual("switch off, the frame at the edge", find(game, isEdgeFrame), nil)
  expectEqual("switch off, OnUpdate", find(game, function(object) return object.scripts.OnUpdate end), nil)
  expectEqual("switch off, saved", game.getSaved().beamArrow, false) -- what is there is left alone
  for _, value in ipairs({ "true", 1, {} }) do
    game = start({ beamArrow = value })
    pick(game, COPPER, true)
    expectEqual("a strange value counts as off", readArrow(game), "none")
  end
  -- Turned on beside a beam, and off again
  game.ns.switchArrow(true)
  expectEqual("turned on beside a beam", readArrow(game), "Behind you")
  expectEqual("on, saved", game.getSaved().beamArrow, true)
  game.ns.switchArrow(false)
  expectEqual("off, saved", game.getSaved().beamArrow, nil)
  game.ns.switchArrow(true)
  game.cast(2576, "Copper Vein")
  game.ns.switchArrow(false)
  game.ns.switchArrow(true)
  expectEqual("off and on while the player gathers", readArrow(game), "going")
  game.pick(nil)
  game.ns.switchArrow(false)
  game.ns.switchArrow(true)
  expectNothingRuns("on without a beam", game)
end

-- The look, at each size of the interface and of the text. The arrow stands on a circle of 100 around the point 40
-- below the middle, here straight below that. Its words begin 22 below its middle and grow downward.
for _, uiScale in ipairs({ 1, 0.64, 1.15 }) do
  for _, textScale in ipairs({ 1, 2 }) do
    local game = start({ beamColor = "skyBlue" }, { uiScale = uiScale, textScale = textScale })
    pick(game, COPPER, true)
    local at = ("UI scale %g, text %g"):format(uiScale, textScale)
    local head = findHead(game)
    local function expectPlace(what, object, middleX, middleY, width, height)
      local left, right, top, bottom = game.edgesOf(object)
      expectEqual(at .. ", " .. what,
        ("%.3f %.3f %.3f %.3f"):format((left + right) / 2, (top + bottom) / 2, right - left, top - bottom),
        ("%.3f %.3f %.3f %.3f"):format(middleX, middleY, width, height))
    end
    local arrowY = MIDDLE_Y - 40 - 100
    expectPlace("the arrow", head, MIDDLE_X, arrowY, 36, 36)
    expectEqual(at .. ", color", head.tint, table.concat({ 0x4f / 255, 0xd0 / 255, 1 }, " "))
    local text = find(game, function(object) return object.text == "Behind you" end)
    expectEqual(at .. ", font", text.font, "BaggregateFontHighlight")
    local grown = textScale * uiScale
    local width, height = #"Behind you" * 12 * world.LETTER_WIDTH * grown, 18 * grown
    local stripY = arrowY - 22 - height / 2
    expectPlace("the words", text, MIDDLE_X, stripY, width, 12 * grown)
    local strip = text.parent
    expectPlace("the strip", strip, MIDDLE_X, stripY, width + 36 * uiScale, height)
    local dark = 0
    for _, object in ipairs(game.created) do
      if object.parent == strip and object ~= text then
        expectEqual(at .. ", strip", object.gradient or object.color, object.gradient and object.gradient
          or "0 0 0 0.68")
        dark = dark + 1
      end
    end
    expectEqual(at .. ", parts of the strip", dark, 3)
    local arrow = head.parent.parent
    expectEqual(at .. ", strata", arrow.strata, "BACKGROUND")
    expectEqual(at .. ", is it on a plate", game.isOnPlate(head), false)
    for _, object in ipairs(game.created) do
      local above = object
      while above and above ~= arrow do above = rawget(above, "parent") end
      if above then assert(not object.takesMouse, at .. ": the arrow takes the mouse") end
    end
    -- The Text Size and the color change while it is there.
    game.setTextScale(1.5)
    game.ns.setBeamColor("pink")
    expectPlace("the words at 150%", text, MIDDLE_X, arrowY - 22 - 9 * 1.5 * uiScale,
      #"Behind you" * 12 * world.LETTER_WIDTH * 1.5 * uiScale, 18 * uiScale)
    expectEqual(at .. ", another color", head.tint, table.concat({ 1, 0x8a / 255, 0xd8 / 255 }, " "))
  end
end

do -- It fades in and out in 0.2 seconds, and is not there for a moment after it has gone.
  local game = start()
  pick(game, COPPER, true)
  local arrow = findHead(game).parent.parent
  local function describe(group)
    local motion = group.motions[1]
    return ("%d: %s %g to %g in %g, %s"):format(#group.motions, motion.kind, motion.from, motion.to, motion.duration,
      motion.smoothing)
  end
  expectEqual("how it comes", describe(arrow.comes), "1: Alpha 0 to 1 in 0.2, OUT")
  expectEqual("how it goes", describe(arrow.goes), "1: Alpha 1 to 0 in 0.2, OUT")
  expectEqual("it comes", game.isRunning(arrow.comes), true)
  expectEqual("how often it has come", arrow.comes.plays, 1)
  game.pass(5)
  game.fire("SKILL_LINES_CHANGED") -- the beam is drawn anew
  expectEqual("it does not come once more", arrow.comes.plays, 1)
  game.pick(nil)
  expectEqual("only one motion runs", game.isRunning(arrow.comes), false)
  game.pass(0.2)
  expectEqual("hidden", arrow.shown, false)
  pick(game, COPPER, true)
  expectEqual("as bright as before", arrow.alpha, 1)
  expectEqual("pictures of the arrow", (function()
    local count = 0
    for _, object in ipairs(game.created) do if object.file == ARROW then count = count + 1 end end
    return count
  end)(), 1)
end

-- "The sign at the edge of the screen". If the game holds it there, and if it does not

for _, isHeld in ipairs({ true, false }) do
  for _, uiScale in ipairs({ 1, 0.64 }) do
    local at = ("%s, UI scale %g"):format(isHeld and "held" or "not held", uiScale)
    local game = start({ beamColor = "green" }, { uiScale = uiScale })
    game.tellsHeldEdges = isHeld
    pick(game, LOTUS)
    game.pass(1)
    local plate = game.getPlate()
    local x, y = plate.x, plate.top + 4
    -- "On the screen": exactly over the sign of the beam, part for part, so one sign and not two
    expectEqual(at .. ", On the screen", readEdge(game), ("%.2f %.2f"):format(x, y))
    local signs = {}
    for _, part in ipairs(game.listSeen()) do
      local object = part.object
      if object.layer == "OVERLAY" and not object.text then
        local look = ("%s %s %d %.3f %.3f %.3f %.3f %s"):format(tostring(object.file or object.atlas),
          tostring(object.tint), object.subLevel, part.left, part.right, part.top, part.bottom, part.alpha)
        signs[look] = (signs[look] or 0) + 1
      end
    end
    local kinds = 0
    for look, count in pairs(signs) do
      expectEqual(at .. ", twice: " .. look, count, 2)
      kinds = kinds + 1
    end
    expectEqual(at .. ", parts of a sign", kinds, 4)

    -- "Turning to the side", in each direction: 10 from the edge, and without a name there. Without the hold it stays
    -- on the sign of the beam, beside the screen.
    for side, place in pairs({
      right = { 1500, 300, ("%.2f %.2f"):format(1365 - 10 - 16.65, 304) },
      left = { -200, 300, "26.65 304.00" }, top = { 600, 900, ("600.00 %.2f"):format(768 - 26.65) },
      bottom = { 600, -80, "600.00 26.65" }, corner = { 1500, -80, ("%.2f 26.65"):format(1365 - 26.65) },
    }) do
      local oldX, oldTop = plate.x, plate.top
      plate.x, plate.top = place[1], place[2]
      expectEqual(at .. ", " .. side, readEdge(game),
        isHeld and place[3] or ("%.2f %.2f"):format(place[1], place[2] + 4))
      plate.x, plate.top = oldX, oldTop
      expectEqual(at .. ", back from the " .. side, readEdge(game), ("%.2f %.2f"):format(x, y))
    end
    -- "Further around", and as long as the beam otherwise
    game.turnCamera(true)
    expectEqual(at .. ", Further around", readEdge(game), nil)
    game.pass(30)
    game.turnCamera(false)
    assert(readEdge(game), at .. ": no sign at the edge once it is not behind any more")
    game.pass(30)
    assert(readEdge(game), at .. ": the sign at the edge goes after some seconds")
    game.cast(2366, "Black Lotus")
    assert(readEdge(game), at .. ": the sign at the edge goes while the player gathers")
    -- It has the color of the beam, also a new one, and the picture of the next node.
    local frame = find(game, isEdgeFrame)
    game.ns.setBeamColor("violet")
    expectEqual(at .. ", color", frame.sign.ring.tint, table.concat({ 0xc7 / 255, 0x9b / 255, 1 }, " "))
    expectEqual(at .. ", picture of a herb", frame.sign.picture.atlas, "Mobile-Herbalism")
    pick(game, COPPER)
    expectEqual(at .. ", picture of ore", frame.sign.picture.atlas, "Mobile-Mining")
    plate = game.getPlate()
    expectEqual(at .. ", on the next plate", readEdge(game), ("%.2f %.2f"):format(plate.x, plate.top + 4))
    game.ns.hideFullBeam() -- does it alone, also if Arrow.lua hears nothing of it
    expectEqual(at .. ", gone with the beam", readEdge(game), nil)
    expectOffPlates(at, game)
  end
end

-- "The beam does not depend on its additions". Each call that nobody has seen in the game says nothing, a hidden value,
-- or raises an error. In every one of these worlds the beam is part for part that of one with the switch off, and
-- comes, stays and goes with it. The game hears of an error once, and the arrow says beside its switch that it stopped.
-- arrows: what is left of the arrow. hasEdge: whether the sign at the edge is there
for name, case in pairs({
  ["as the docs say"] = { arrows = true, hasEdge = true },
  ["the camera, nothing"] = { cameraAnswer = "nothing", hasEdge = true },
  ["the camera, hidden"] = { cameraAnswer = "hidden", hasEdge = true },
  ["the camera, an error"] = { cameraAnswer = "error", hasEdge = true, errors = 1 },
  ["the edge, nothing"] = { clampAnswer = "nothing", arrows = true, hasEdge = true },
  ["the edge, an error"] = { clampAnswer = "error", arrows = true, errors = 1 },
  ["the picture, an error"] = { pictureFails = true, hasEdge = false, errors = 1 },
  ["all of it, errors"] = { cameraAnswer = "error", clampAnswer = "error", errors = 2 },
}) do
  local game, plain = start(), start({ beamArrow = false })
  game.cameraAnswer, game.clampAnswer = case.cameraAnswer, case.clampAnswer
  game.partFails = case.pictureFails and "beam arrow" or nil
  local function expectSame(at, act)
    act(game)
    act(plain)
    if describeBeam(game) ~= describeBeam(plain) then
      error(("%s, %s: another beam:\n%s\ninstead of\n%s"):format(name, at, describeBeam(game), describeBeam(plain)))
    end
  end
  for round = 1, 2 do
    for _, node in ipairs({ COPPER, LOTUS, MAILBOX, TIN }) do
      local at = node.name .. ", round " .. round
      expectSame(at .. ", comes", function(one) pick(one, node, true) end)
      local hasBeam = node ~= MAILBOX
      expectEqual(name .. ", " .. at .. ", arrow", readArrow(game), hasBeam and case.arrows and "Behind you" or
        readArrow(game) == "going" and "going" or "none")
      expectSame(at .. ", stands", function(one) one.pass(1) end)
      expectSame(at .. ", the camera turns", function(one) one.turnCamera(false) end)
      expectEqual(name .. ", " .. at .. ", edge", readEdge(game) ~= nil, hasBeam and case.hasEdge or false)
      expectSame(at .. ", drawn anew", function(one) one.fire("SKILL_LINES_CHANGED") end)
      expectSame(at .. ", the camera turns back", function(one) one.turnCamera(true) end)
      expectSame(at .. ", ten seconds", function(one) one.pass(10) end)
      expectSame(at .. ", another size", function(one) one.setTextScale(3 - round) end)
    end
    expectSame("gathering", function(one) one.cast(2576, "Tin Vein") end)
    expectSame("a fight", function(one) one.startFight() end)
    expectOffPlates(name .. ", in a fight", game)
    expectSame("after the fight", function(one) one.endFight() end)
    expectSame("another color", function(one) one.ns.setBeamColor("green") end)
    expectSame("gone", function(one) one.pick(nil) end)
    expectOffPlates(name, game)
  end
  expectEqual(name .. ", errors that the game has heard of", game.plannedErrors, case.errors or 0)
  expectEqual(name .. ", does the page say so", game.ns.isArrowBroken(), case.errors ~= nil)
  expectNothingRuns(name, game)
end

-- What the frames of an arrow leave behind, in kilobytes. between: runs before each frame, without making anything
local function measureFrames(game, frames, between)
  local clock = find(game, function(object) return object.scripts.OnUpdate and object:IsVisible() end)
  local update = clock.scripts.OnUpdate
  -- Stand-ins that make nothing themselves
  function clock.SetShown() end
  local head = findHead(game)
  function head.SetPoint(self, _, _, _, x, y) self.x, self.y = x, y end
  function head.SetRotation(self, angle) self.rotation = angle end
  local function run(count)
    for frame = 1, count do
      between(frame)
      update(clock, 0.01)
    end
  end
  run(10)
  jit.off() -- compiled code counts as memory too
  jit.flush()
  collectgarbage("collect")
  collectgarbage("stop")
  local before = collectgarbage("count")
  run(frames)
  local made = collectgarbage("count") - before
  collectgarbage("restart")
  jit.on()
  return made
end

do
  local game = start()
  pick(game, COPPER, true)
  expectEqual("what 600 frames of \"Behind you\" leave behind",
    measureFrames(game, 600, function() game.now = game.now + 0.01 end), 0)
end

do -- A place is saved also if the arrow raises an error at the start of gathering: that comes last.
  local game = start()
  function game.ns.tellGathering() world.raisePlanned("tellGathering") end
  expectEqual("the error is there", pcall(game.cast, 2576, "Copper Vein"), false)
  game.pass(3)
  game.loot({ 2770 }, "GameObject-0-6783-1-5-1731-00004D2F6B")
  expectEqual("the place is saved all the same", #game.getSaved().places, 1)
end

-- A long play in two worlds, one with the switch off. The beam is the same after each step, whatever the arrow does,
-- and nothing of it stays or runs on without a beam.
do
  local seed = 5
  local function pickNumber(count) -- the same numbers on every computer
    seed = (seed * 16807) % 2147483647
    return seed % count + 1
  end
  local nodes = { COPPER, LOTUS, TIN, PEACEBLOOM, MAILBOX }
  local arrows, edges, logins = 0, 0, 0
  local game, plain
  local function enter()
    logins = logins + 1
    local saved = { tellsHeldEdges = logins % 2 == 0, cameraAnswer = ({ "nothing", "hidden", "error" })[logins % 5],
      clampAnswer = ({ "error", "nothing" })[logins % 7] }
    game, plain = start(), start({ beamArrow = false })
    for field, value in pairs(saved) do game[field] = value end
    for _, one in ipairs({ game, plain }) do one.ranks = { [MINING] = { 64, 75 }, [HERBALISM] = { 300, 300 } } end
  end
  enter()
  local acts = {
    function(one, number) one.pick(nodes[number % #nodes + 1]) end,
    function(one, number) one.pick(nodes[number % 3 + 1]) end,
    function(one) one.pick(nil) end,
    function(one, number) one.turnCamera(number % 2 == 0) end,
    function(one, number) one.turnCamera(number % 3 == 0) end,
    function(one, number) one.pass(number % 40 / 10) end,
    function(one, number) one.learn(MINING, number % 2 + 64, 75) end,
    function(one, number) one.cast(number % 4 == 0 and 2576 or 1464, "Copper Vein") end,
    function(one, number)
      if one.isInFight then one.endFight() elseif number % 3 == 0 then one.startFight() end
    end,
    function(one, number) one.ns.setBeamColor(number % 2 == 0 and "pink" or "gold") end,
    function(one, number) one.setTextScale(number % 2 + 1) end,
    function(one, number) if one == game then one.ns.switchArrow(number % 4 ~= 0) end end,
    function(one, number) one.ns.switchNearBeam(number % 5 ~= 0) end,
  }
  for step = 1, 10000 do
    local act, number = acts[pickNumber(#acts)], pickNumber(1000000)
    act(game, number)
    act(plain, number)
    local beam = describeBeam(game)
    assert(beam == describeBeam(plain), "another beam in step " .. step)
    local arrow, edge = readArrow(game), readEdge(game)
    if beam == "" then
      assert(arrow ~= "Behind you" and not edge, "something is left without a beam in step " .. step)
      expectNothingRuns("step " .. step, game)
      expectOffPlates("step " .. step, game)
    end
    assert(game.ns.isArrowOn() or arrow ~= "Behind you" and not edge, "something is there without the switch: " .. step)
    if arrow == "Behind you" then arrows = arrows + 1 end
    if edge then edges = edges + 1 end
    assert(not (arrow == "Behind you" and edge), "behind the camera and at the edge in step " .. step)
    if step % 150 == 0 then enter() end
  end
  assert(arrows > 100 and edges > 100, ("the long play has hardly shown anything: %d %d"):format(arrows, edges))
end

print("arrow_test: ok")

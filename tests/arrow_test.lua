-- Run from the repo root: luajit tests/arrow_test.lua
-- Loads the files for the light beam with the world of tests/world.lua. Checks the arrow to the beam: when it comes and
-- goes, how it looks, the sign at the edge of the screen, and above all that the beam is the same with it and without
-- it, whatever the game answers.
-- Sizes are written out here from the build-sheet.md of add-skill-to-beam and never read from the addon.

local world = dofile("tests/world.lua")
local measureMemory = dofile("tests/own_frames.lua").measureMemory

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

-- The arrow: "none", "going" while it fades out, "Behind you", or where it points toward a place, in degrees: 0 is
-- right, 90 up
local function readArrow(game)
  local head = findHead(game)
  if not head or not head:IsVisible() then return "none" end
  local arrow = head.parent.parent
  if game.isRunning(arrow.goes) then return "going" end
  local text = find(game, function(object) return object.text == "Behind you" end)
  -- It stands on its circle on the side to which it points. The picture itself points up.
  local angle = head.rotation + math.pi / 2
  local left, right, top, bottom = game.edgesOf(head)
  expectEqual("where the arrow stands", ("%.2f %.2f"):format((left + right) / 2, (top + bottom) / 2),
    ("%.2f %.2f"):format(MIDDLE_X + math.cos(angle) * 100, MIDDLE_Y - 40 + math.sin(angle) * 100))
  local degrees = ("%.0f"):format(math.deg(angle) % 360)
  if text:IsVisible() then
    expectEqual("\"Behind you\" points down", degrees, "270")
    return "Behind you"
  end
  return degrees == "360" and "0" or degrees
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

-- The game allows no frame that hangs on a nameplate and on something else at once (reported by others).
local function expectNoBridge(name, game)
  for _, object in ipairs(game.created) do
    local onPlate, elsewhere = 0, 0
    for _, anchor in pairs(rawget(object, "points") or {}) do
      if game.isOnPlate(anchor.relativeTo) then onPlate = onPlate + 1 else elsewhere = elsewhere + 1 end
    end
    assert(onPlate == 0 or elsewhere == 0, name .. ": something hangs on a nameplate and on something else")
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

-- A place where the player has gathered before. north, west: yards from the character
local function addPlace(game, node, north, west)
  local saved = game.getSaved()
  saved.places = saved.places or {}
  game.ns.addPlace(saved.places, game.ns.getPlaces(), { kind = node.kind or "ore", number = node.id, name = node.name,
    continent = game.position.continent, x = game.position.x + north, y = game.position.y + (west or 0) })
end
local function move(game, north, west)
  game.position.x, game.position.y = game.position.x + north, game.position.y + (west or 0)
  game.drawFrame()
end

do -- "Known place", from its first frame on, and it turns with the character
  local game = start()
  addPlace(game, COPPER, 13)
  pick(game, COPPER)
  expectEqual("Known place in the north, looking north", readArrow(game), "90")
  game.direction = math.pi / 2 -- west
  game.drawFrame()
  expectEqual("Known place, looking west", readArrow(game), "0")
  game.direction = math.pi
  game.drawFrame()
  expectEqual("Known place, looking south", readArrow(game), "270")
  assert(readEdge(game), "no sign at the edge beside an arrow to a place")
  move(game, 13, 13)
  expectEqual("Known place in the east, looking south", readArrow(game), "180")
  game.pass(8)
  expectEqual("Known place after 8 seconds", readArrow(game), "180")
  game.pass(2.1)
  expectEqual("Known place after ten seconds", readArrow(game), "going")
  expectNothingRuns("Known place after ten seconds", game)
end

do -- "Two places", "Known place behind the camera" and "Close, but behind"
  local game = start()
  addPlace(game, COPPER, 7, 7)
  addPlace(game, COPPER, -7, 7)
  pick(game, COPPER)
  expectEqual("Two places", readArrow(game), "none")
  expectNothingRuns("Two places", game)
  pick(game, COPPER, true)
  expectEqual("Two places, and behind", readArrow(game), "Behind you")

  game = start()
  addPlace(game, COPPER, 12)
  pick(game, COPPER, true)
  expectEqual("Known place behind the camera", readArrow(game), "90")
  move(game, 4)
  expectEqual("8 yards away", readArrow(game), "90")
  move(game, 0.1)
  expectEqual("Close, but behind", readArrow(game), "Behind you")
  move(game, -0.2)
  expectEqual("a step back", readArrow(game), "90")
  move(game, 3)
  game.pass(9)
  expectEqual("Close, but behind, after 9 seconds", readArrow(game), "Behind you")
  game.pass(1.1)
  expectEqual("Close, but behind, after ten seconds", readArrow(game), "going")
  -- "Turning away again": the place is looked for anew, from where the character is now.
  game.pass(1)
  move(game, -40)
  game.turnCamera(false)
  game.turnCamera(true)
  expectEqual("far away from the place by now", readArrow(game), "Behind you")
  move(game, 30)
  game.turnCamera(false)
  game.turnCamera(true)
  expectEqual("near it again", readArrow(game), "90")

  -- Close to it and in sight: no arrow, but it comes when the character walks away in time.
  game = start()
  addPlace(game, COPPER, 5)
  pick(game, COPPER)
  expectEqual("5 yards away", readArrow(game), "none")
  move(game, -4)
  expectEqual("9 yards away", readArrow(game), "90")
  move(game, 4)
  expectEqual("5 yards again", readArrow(game), "going")
  game.pass(10)
  move(game, -4)
  expectEqual("9 yards, but ten seconds are over", readArrow(game), "none")
  expectNothingRuns("5 yards away after ten seconds", game)
end

do -- "Gathering" and "Too hard" beside a known place, another node, and a place that is saved while the arrow is there
  local game = start()
  addPlace(game, COPPER, 13)
  pick(game, COPPER)
  game.cast(2576, "Copper Vein")
  expectEqual("Gathering at a known place", readArrow(game), "going")
  expectNothingRuns("Gathering at a known place", game)
  pick(game, PEACEBLOOM)
  game.pass(1)
  expectEqual("a node that is not known here", readArrow(game), "none")
  game.ranks = { [MINING] = { 64, 75 } }
  addPlace(game, TIN, 0, 12)
  pick(game, TIN)
  expectEqual("Too hard at a known place", readArrow(game), "none")
  expectNothingRuns("Too hard at a known place", game)
  game.learn(MINING, 65, 75)
  expectEqual("Too hard at a known place, the missing point", readArrow(game), "180")

  addPlace(game, COPPER, 12, 1) -- takes the turn of the one that is there
  pick(game, COPPER)
  local before = readArrow(game)
  addPlace(game, COPPER, 13, -1)
  game.drawFrame()
  expectEqual("a place is saved while the arrow is there", readArrow(game), before)
  addPlace(game, COPPER, -14)
  game.pass(1)
  expectEqual("another one is saved", readArrow(game), before)
  pick(game, COPPER)
  game.pass(0.3)
  expectEqual("the next beam knows both", readArrow(game), "none")
end

-- What was gathered a moment ago is no help for five minutes: nothing can be there. That goes for the player's own
-- place and for those of GatherMate2 within 10 yards of it, but not for another kind.
local function gather(game, node, spell)
  pick(game, node)
  game.cast(spell or 2575, node.name)
  game.pass(3.2)
  game.pick(nil)
  game.loot({ 2770 }, ("GameObject-0-6783-1-5-%d-00004D2F6B"):format(node.id), false, true)
end

do
  local game = start()
  gather(game, COPPER)
  expectEqual("the vein was saved", #game.ns.getPlaces(), 1)
  pick(game, COPPER) -- the next one, 14 yards ahead
  for _ = 1, 20 do
    expectEqual("on the way to the next vein", readArrow(game), "none")
    move(game, 0.7)
    game.pass(0.1)
  end
  pick(game, COPPER, true)
  expectEqual("the next vein is behind the camera", readArrow(game), "Behind you")
  addPlace(game, COPPER, 13)
  pick(game, COPPER)
  expectEqual("the next vein is known, beside the one that was taken", readArrow(game), "90")

  game = start()
  addPlace(game, COPPER, 3, 5) -- saved long ago, and it takes the turn of the old place
  gather(game, COPPER)
  move(game, -13)
  game.pass(290)
  pick(game, COPPER)
  expectEqual("almost five minutes later", readArrow(game), "none")
  game.pass(11)
  pick(game, COPPER)
  expectEqual("after five minutes", readArrow(game), "90")

  game = start()
  addPlace(game, COPPER, 5)
  gather(game, PEACEBLOOM, 2366)
  move(game, -8)
  pick(game, COPPER)
  expectEqual("a herb was picked beside a known vein", readArrow(game), "90")

  -- It counts for this session alone.
  game = start()
  gather(game, COPPER)
  local places = game.getSaved().places
  game = start({ places = places })
  move(game, -13)
  pick(game, COPPER)
  expectEqual("after /reload", readArrow(game), "90")
end

-- "The game does not tell" the place or the direction, for some frames or from the beginning, hidden or an error
for name, case in pairs({
  ["no place"] = { function(game) game.position = nil end },
  ["no direction"] = { function(game) game.direction = nil end },
  ["a hidden place"] = { function(game)
    game.position = { x = world.HIDDEN_NUMBER, y = world.HIDDEN_NUMBER, continent = world.HIDDEN_NUMBER }
  end },
  ["a hidden direction"] = { function(game) game.direction = world.HIDDEN_NUMBER end },
  ["another continent"] = { function(game)
    game.position = { x = game.position.x, y = game.position.y, continent = 0 }
  end },
  ["an error about the place"] = { function(game)
    game.globals.UnitPosition = function() world.raisePlanned("UnitPosition") end
  end, isError = true },
  ["an error about the direction"] = { function(game)
    game.globals.GetPlayerFacing = function() world.raisePlanned("GetPlayerFacing") end
  end, isError = true },
}) do
  for _, isBehind in ipairs({ false, true }) do
    local at = name .. (isBehind and ", behind" or "")
    local game = start()
    addPlace(game, COPPER, 13)
    pick(game, COPPER, isBehind)
    expectEqual(at .. ", before it", readArrow(game), "90")
    local position, beam = game.position, describeBeam(game)
    case[1](game)
    game.pass(0.5)
    expectEqual(at .. ", for some frames", readArrow(game), isBehind and "Behind you" or "none")
    expectEqual(at .. ", the beam", describeBeam(game), beam)
    if not case.isError then
      game.position, game.direction = position, 0
      game.pass(0.1)
      expectEqual(at .. ", told again", readArrow(game), "90")
    end
    expectEqual(at .. ", errors", game.plannedErrors, case.isError and 1 or 0)
    expectEqual(at .. ", does the page say so", game.ns.isArrowBroken(), case.isError or false)
    -- From the beginning
    case[1](game)
    pick(game, COPPER, isBehind)
    game.pass(0.5)
    expectEqual(at .. ", from the beginning", readArrow(game), isBehind and "Behind you" or "none")
    expectEqual(at .. ", errors in the end", game.plannedErrors, case.isError and 1 or 0)
    assert(readEdge(game) or isBehind, at .. ": the sign at the edge has gone too")
  end
end

-- With the addon GatherMate2. All of its places are made up, see tests/world.lua. The map around the character is 3,000
-- yards high and 4,500 wide, and the character stands in its middle.

local HOME = 7001
local MATE_NUMBERS = { Peacebloom = 9001, ["Wilted Peacebloom"] = 9001, ["Copper Vein"] = 9101, ["Tin Vein"] = 9102 }
-- places: { node, yards to the north, yards to the west }
local function startWithMate(places, character)
  local game = start(nil, character)
  local x, y = game.position.x, game.position.y
  game.zoneMap, game.maps[HOME] = HOME, { game.position.continent, x + 1500, y + 2250, 3000, 4500 }
  game.mate.names = MATE_NUMBERS
  local herbs, veins = {}, {}
  for _, place in ipairs(places) do
    local node, north, west = unpack(place, 1, 3)
    local isHerb = node.name:find("Peacebloom") ~= nil
    table.insert(isHerb and herbs or veins, { 0.5 - (west or 0) / 4500, 0.5 - north / 3000, MATE_NUMBERS[node.name] })
  end
  game.mate.zones[HOME] = { ["Herb Gathering"] = herbs, Mining = veins }
  game.mate.run()
  return game
end
local WILTED = { name = "Wilted Peacebloom", id = 656160 }

for name, case in pairs({ -- its places, those of the player, the node, and where the arrow points
  ["First visit with GatherMate2"] = { { { COPPER, 12.6 } }, {}, COPPER, "90" },
  ["Own place beside it"] = { { { COPPER, 12.6 } }, { { COPPER, 0, -12 } }, COPPER, "none" }, -- 17 yards apart
  ["Own place 4 yards beside it"] = { { { COPPER, 12.6 } }, { { COPPER, 12.6, 4 } }, COPPER, "108" },
  ["two of its places at one spot"] = { { { COPPER, 12.6 }, { COPPER, 15 } }, {}, COPPER, "90" },
  ["two of its places at two spots"] = { { { COPPER, 12.6 }, { COPPER, -12.6 } }, {}, COPPER, "none" },
  ["another vein"] = { { { TIN, 12.6 } }, {}, COPPER, "none" },
  ["another vein beside it"] = { { { TIN, -12.6 }, { COPPER, 12.6 } }, {}, COPPER, "90" },
  ["Another version of a herb"] = { { { PEACEBLOOM, 0, 12.6 } }, {}, WILTED, "180" },
  ["too far away"] = { { { COPPER, 24 } }, {}, COPPER, "none" },
  ["only its own places"] = { {}, { { COPPER, 13 } }, COPPER, "90" },
}) do
  local game = startWithMate(case[1])
  for _, place in ipairs(case[2]) do addPlace(game, place[1], place[2], place[3]) end
  if case[3] == WILTED then game.ranks = { [HERBALISM] = { 300, 300 } } end
  pick(game, case[3])
  expectEqual(name, readArrow(game), case[4])
  expectEqual(name .. ", saved places", #(game.getSaved().places or {}), #case[2])
  if case[4] ~= "none" then
    game.direction = math.pi / 2
    game.drawFrame()
    expectEqual(name .. ", turned", readArrow(game), tostring((tonumber(case[4]) - 90) % 360))
    local questions = 0
    for _, count in pairs(game.mate.counts) do questions = questions + count end
    game.pass(5)
    for _, count in pairs(game.mate.counts) do questions = questions - count end
    expectEqual(name .. ", questions to GatherMate2 in 50 frames", questions, 0)
  end
end

do -- A place of GatherMate2 close to what was taken a moment ago does not count either.
  local game = startWithMate({ { COPPER, 9 }, { COPPER, -14 } })
  move(game, 0, 4)
  gather(game, COPPER)
  move(game, -13)
  pick(game, COPPER)
  expectEqual("GatherMate2 knows the vein that was taken, and the next one", readArrow(game), "none") -- 4 yards away
  move(game, 13)
  pick(game, COPPER)
  expectEqual("GatherMate2 knows the next vein", readArrow(game), "286")
end

do -- "GatherMate2 is switched off", "Another zone", and a node of which the game hides the name
  local game = startWithMate({ { COPPER, 12.6 } })
  game.mate.isLoaded = false
  pick(game, COPPER)
  expectEqual("GatherMate2 is switched off", readArrow(game), "none")
  game.mate.isLoaded = true
  game.zoneMap = 7002
  game.maps[7002] = game.maps[HOME]
  pick(game, COPPER)
  expectEqual("Another zone", readArrow(game), "none")
  game.zoneMap, game.hides = HOME, "name"
  pick(game, COPPER)
  expectEqual("the name of the node is hidden", readArrow(game), "none")
  game.hides = nil
  pick(game, COPPER)
  expectEqual("the name is told again", readArrow(game), "90")
  -- With the switch off it is not asked at all.
  game = startWithMate({ { COPPER, 12.6 } })
  game.ns.switchArrow(false)
  pick(game, COPPER, true)
  game.pass(2)
  expectEqual("switch off, questions to GatherMate2", next(game.mate.counts), nil)
end

-- "GatherMate2 can never break anything": the arrow goes on with the own places and with "Behind you", the beam is the
-- same, no error is shown, and nothing says that the arrow has stopped.
for name, change in pairs({
  ["no global table"] = function(mate) mate.hasNoGlobal = true end,
  ["another version without the places"] = function(mate) mate.lacks.GetNodesForZone = true end,
  ["another version without the numbers"] = function(mate) mate.lacks.GetIDForNode = true end,
  ["an error in the places"] = function(mate) mate.fails.GetNodesForZone = true end,
  ["Half an answer"] = function(mate) mate.fails.GetNodesForZone = 1 end,
  ["an error in a spot"] = function(mate) mate.fails.DecodeLoc = true end,
  ["an error in the number"] = function(mate) mate.fails.GetIDForNode = true end,
  ["a hidden number"] = function(mate) mate.answers.GetIDForNode = { world.HIDDEN_NUMBER } end,
}) do
  local game, plain = startWithMate({ { COPPER, 12.6 }, { COPPER, 14 } }), start()
  change(game.mate)
  for round = 1, 7 do -- also after five errors
    local at = name .. ", round " .. round
    for _, one in ipairs({ game, plain }) do pick(one, COPPER) end
    expectEqual(at .. ", first visit", readArrow(game), "none")
    for _, one in ipairs({ game, plain }) do pick(one, COPPER, true) end
    expectEqual(at .. ", behind", readArrow(game), "Behind you")
    expectEqual(at .. ", the beam", describeBeam(game), describeBeam(plain))
    addPlace(game, TIN, 13)
    for _, one in ipairs({ game, plain }) do pick(one, TIN) end -- so that the plates stay the same in both
    expectEqual(at .. ", own place", readArrow(game), "90")
    pick(game, nil)
    pick(plain, nil)
    game.pass(61)
    plain.pass(61)
  end
  expectEqual(name .. ", errors that the game has heard of", game.plannedErrors, 0)
  expectEqual(name .. ", does the page say that the arrow stopped", game.ns.isArrowBroken(), false)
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
  -- The point comes after the ten seconds: no arrow, not even for a moment.
  game.ranks = { [MINING] = { 64, 75 } }
  pick(game, TIN, true)
  game.pass(60)
  game.learn(MINING, 65, 75)
  expectEqual("the missing point after a minute", readArrow(game), "none")
  game.pass(0.1)
  expectEqual("the missing point after a minute, the next frame", readArrow(game), "none")
  expectNothingRuns("the missing point after a minute", game)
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

-- The player hides the whole interface, with the game's key. The arrow is gone, whether motions go on meanwhile or not,
-- and with the interface it comes back only if it still has something to say.
for _, movesHidden in ipairs({ false, true }) do
  for name, case in pairs({
    ["the beam goes meanwhile"] = { function(game) game.pick(nil) end, "none" },
    ["a fight meanwhile"] = { function(game) game.startFight() end, "none" },
    ["the player begins to gather meanwhile"] = { function(game) game.cast(2576, "Copper Vein") end, "none" },
    ["the ten seconds end meanwhile"] = { function(game) game.pass(10) end, "none" },
    ["nothing happens meanwhile"] = { function() end, "Behind you" },
    ["the next beam comes meanwhile"] = { function(game) pick(game, PEACEBLOOM, true) end, "Behind you" },
    ["it was fading already"] = { function() end, "none", before = function(game) game.pick(nil) game.pass(0.1) end },
    ["there was none before"] = { function(game) pick(game, COPPER, true) end, "Behind you",
      before = function(game) game.pick(nil) game.pass(1) end },
  }) do
    local at = name .. (movesHidden and ", motions go on" or ", motions wait")
    local game = start()
    game.movesHidden = movesHidden
    pick(game, COPPER, true)
    game.pass(1)
    if case.before then case.before(game) end
    game.uiParent:Hide()
    game.pass(1)
    case[1](game)
    game.pass(1)
    game.uiParent:Show()
    expectEqual(at .. ", the interface is back", readArrow(game), "none")
    for _ = 1, 5 do
      game.pass(0.1)
      expectEqual(at .. ", some frames later", readArrow(game), case[2])
    end
    if case[2] == "none" then expectNothingRuns(at, game) end
  end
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
  return measureMemory(function() run(frames) end)
end

do
  local game = start()
  pick(game, COPPER, true)
  expectEqual("what 600 frames of \"Behind you\" leave behind",
    measureFrames(game, 600, function() game.now = game.now + 0.01 end), 0)

  -- Running and turning around a known place. Place and direction are asked for once in each frame, and not at all
  -- without an arrow.
  game = start()
  local asked = { UnitPosition = 0, GetPlayerFacing = 0 }
  for name in pairs(asked) do
    local ask = game.globals[name]
    game.globals[name] = function(...)
      asked[name] = asked[name] + 1
      return ask(...)
    end
  end
  local function takeCounts()
    local counts = asked.UnitPosition .. " " .. asked.GetPlayerFacing
    asked.UnitPosition, asked.GetPlayerFacing = 0, 0
    return counts
  end
  pick(game, COPPER, true)
  takeCounts() -- once to look for a place
  game.pass(5)
  expectEqual("what \"Behind you\" asks for in 50 frames", takeCounts(), "0 0")
  addPlace(game, COPPER, 13)
  pick(game, COPPER)
  takeCounts()
  game.pass(5)
  expectEqual("what an arrow to a place asks for in 50 frames", takeCounts(), "50 50")
  game.pass(5.2)
  takeCounts()
  game.pass(5)
  game.fire("SKILL_LINES_CHANGED") -- the beam is drawn anew
  expectEqual("what it asks for after ten seconds", takeCounts(), "0 0")
  local x, y = game.position.x, game.position.y
  pick(game, COPPER)
  local seen, head = { 0, 0 }, findHead(game)
  local made = measureFrames(game, 600, function(frame)
    game.now, game.direction = game.now + 0.01, frame * 0.02
    game.position.x, game.position.y = x + math.sin(frame / 50) * 4, y + math.cos(frame / 70) * 4
    if frame % 300 == 0 then seen[frame / 300] = head.rotation end
  end)
  expectEqual("what 600 frames of running and turning leave behind", made, 0)
  assert(seen[1] ~= seen[2], "the arrow has not turned")

  game = start({ beamArrow = false })
  addPlace(game, COPPER, 13)
  local ask = game.globals.UnitPosition
  local count = 0
  game.globals.UnitPosition = function(...)
    count = count + 1
    return ask(...)
  end
  pick(game, COPPER, true)
  game.pass(2)
  expectEqual("switch off, questions about the place", count, 0)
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
  local arrows, ways, edges, logins = 0, 0, 0, 0
  local game, plain
  local function enter()
    logins = logins + 1
    local saved = { tellsHeldEdges = logins % 2 == 0, cameraAnswer = ({ "nothing", "hidden", "error" })[logins % 5],
      clampAnswer = ({ "error", "nothing" })[logins % 7] }
    game, plain = start(), start({ beamArrow = false })
    for field, value in pairs(saved) do game[field] = value end
    for _, one in ipairs({ game, plain }) do
      one.ranks = { [MINING] = { 64, 75 }, [HERBALISM] = { 300, 300 } }
      addPlace(one, COPPER, 13)
      addPlace(one, TIN, 0, -12)
    end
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
    function(one, number)
      if one.position then one.position.x = one.position.x + number % 7 - 3 end
      one.direction = number % 9 ~= 0 and number % 628 / 100 or nil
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
    if step % 5 == 0 then expectNoBridge("step " .. step, game) end
    local arrow, edge = readArrow(game), readEdge(game)
    local isThere = arrow ~= "none" and arrow ~= "going"
    if beam == "" then
      assert(not isThere and not edge, "something is left without a beam in step " .. step)
      expectNothingRuns("step " .. step, game)
      expectOffPlates("step " .. step, game)
    end
    assert(game.ns.isArrowOn() or not isThere and not edge, "something is there without the switch: " .. step)
    if arrow == "Behind you" then arrows = arrows + 1 elseif isThere then ways = ways + 1 end
    if edge then edges = edges + 1 end
    assert(not (arrow == "Behind you" and edge), "behind the camera and at the edge in step " .. step)
    if step % 150 == 0 then enter() end
  end
  assert(arrows > 100 and ways > 100 and edges > 100,
    ("the long play has hardly shown anything: %d %d %d"):format(arrows, ways, edges))
end

print("arrow_test: ok")

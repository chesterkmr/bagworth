-- Run from the repo root: luajit tests/radar_test.lua
-- Loads the files of the radar with the world and the minimap of tests/world.lua. Checks what of ours is around the
-- character and where the rings stand, when the radar opens and closes, and above all that the minimap is home again
-- after everything that can close it.
-- Sizes and strengths are written out here from the build-sheet.md of mark-gathering-nodes and never read from the
-- addon: a wrong number there has to be found here.

local world = dofile("tests/world.lua")
local measureMemory = dofile("tests/own_frames.lua").measureMemory

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s:\nexpected %s\ngot %s"):format(name, tostring(expected), tostring(actual)))
end

local FILES = {
  "Zones.lua", "Nodes.lua", "GatherMate.lua", "Gathering.lua", "RadarRules.lua", "UI.lua", "Signs.lua", "Beams.lua",
  "RadarMap.lua", "Radar.lua",
}
local HERBS, MINERALS, FISH = 2383, 2580, 43308 -- the spells
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local RAY, RING = "Interface\\AddOns\\Baggregate\\images\\BeamRay", "Interface\\AddOns\\Baggregate\\images\\RadarRing"
local OUTSIDE, INSIDE = 280 / 233.3, 280 / 150 -- units for each yard

-- own: what the player has. size and dots of the minimap in percent, isTurning, zooms outside and inside, and saved,
-- the settings of the addon
local function newDisk(own)
  own = own or {}
  local disk = world.newDisk({ minimapZoom = tostring(own.outside or 0), minimapInsideZoom = tostring(own.inside or 0),
    rotateMinimap = own.isTurning and "1" or "0" })
  disk.layout = { size = own.size or 100, dots = own.dots or 100, isTurning = own.isTurning or false }
  disk.saved = own.saved or {}
  return disk
end
-- With the radar still closed. own: also uiScale, textScale and skills
local function login(disk, own)
  own = own or {}
  local game = world.login(disk, { files = FILES, uiScale = own.uiScale, textScale = own.textScale,
    skills = own.skills })
  game.home = game.describeMap()
  return game
end
-- After the login, with the switch on and herbs tracked, so that the radar is open. own: also places, a list of
-- { kind, number, yards to the north, yards to the west, continent }, the last one left out for the present one
local function openRadar(own)
  own = own or {}
  local game = login(newDisk(own), own)
  game.pass(6)
  game.home = game.describeMap()
  local places = game.getSaved()
  places.places = places.places or {}
  for index, place in ipairs(own.places or {}) do
    game.ns.addPlace(places.places, game.ns.getPlaces(), { kind = place[1], number = place[2], name = "Place " .. index,
      x = game.position.x + place[3], y = game.position.y + place[4], continent = place[5] or 1 })
  end
  game.track(own.spell or HERBS, true)
  game.ns.switchRadar(true)
  return game
end

-- The addon GatherMate2 with places of its own. All of them and their numbers are made up, see tests/world.lua. The map
-- around the character is 3,000 yards high and 4,500 wide, and the character stands in its middle.
-- places: { kind, yards to the north, yards to the west, true for a rare find }
local function runMate(game, places)
  local x, y = game.position.x, game.position.y
  game.zoneMap, game.maps[7001] = 7001, { game.position.continent, x + 1500, y + 2250, 3000, 4500 }
  local lists = { herb = {}, ore = {}, pool = {} }
  for _, place in ipairs(places) do
    local kind, north, west, isRare = unpack(place, 1, 4)
    table.insert(lists[kind], { 0.5 - west / 4500, 0.5 - north / 3000, isRare and (kind == "herb" and 431 or 215)
      or 9001 })
  end
  game.mate.zones[7001] = { ["Herb Gathering"] = lists.herb, Mining = lists.ore, Fishing = lists.pool }
  game.mate.run()
end

-- Another addon shows the minimap large at the top of the screen. Returns what it has found and puts back later.
local function takeAway(game)
  local found = game.copyMap()
  game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, -5 } }, width = 300, height = 300, alpha = 1,
    mouse = { click = true, motion = true, wheel = true } })
  return found
end

-- Our frame and the button in the corner, nil before the first time. There is only ever one of each.
local known = {} -- [game] = { radar, button }
local function findParts(game)
  if not known[game] then
    local radars, buttons = {}, {}
    for _, object in ipairs(game.created) do
      if object.scripts.OnUpdate then table.insert(radars, object) end
      if object.text == "Close Radar" and object.frameType == "Button" then table.insert(buttons, object) end
    end
    expectEqual("frames of the radar and buttons", #radars, #buttons)
    assert(#radars < 2, "there is more than one radar")
    known[game] = radars[1] and { radar = radars[1], button = buttons[1] }
  end
  return known[game] or {}
end
local function findRadar(game) return findParts(game).radar end
local function findButton(game) return findParts(game).button end
local function isShown(game)
  local radar, button = findRadar(game), findButton(game)
  if not radar then return false end
  assert(radar:IsVisible() == button:IsVisible(), "the button in the corner and the radar do not belong together")
  return radar:IsVisible()
end

-- "open", "closed", or an error for anything between: our parts and the map belong together. Closed, the map is home
-- as game.home says, or with another addon if that is wanted.
-- isWaiting: whether the setting for turning may still wait
local function expectState(name, game, state, isForeign, isWaiting)
  game.checkMistakes()
  local place = game.ns.readMap()
  if state == "open" then
    expectEqual(name .. ", our parts", isShown(game), true)
    expectEqual(name .. ", the map", place, "ours")
    expectEqual(name .. ", how visible it is", game.stateOf(game.map.map).alpha, 0)
  else
    expectEqual(name .. ", our parts", isShown(game), false)
    if isForeign then return expectEqual(name .. ", the map", place, "foreign") end
    local map, home = game.describeMap(), game.home
    if isWaiting then map, home = map:gsub("turning %d", "?"), home:gsub("turning %d", "?") end
    expectEqual(name .. ", the map", map, home)
  end
end

local function round(number) return math.floor(number * 10 + 0.5) / 10 end

-- What of ours is around the character, in units of a screen that is 768 high, from the middle of the screen
local function listSeen(game)
  local radar, seen = findRadar(game), {}
  for _, object in ipairs(game.created) do
    local part = object
    while part and part ~= radar do part = rawget(part, "parent") end
    if part and rawget(object, "isRegion") and object:IsVisible() then
      local left, right, top, bottom = game.edgesOf(object)
      table.insert(seen, { object = object, x = (left + right) / 2 - world.SCREEN_WIDTH / 2,
        y = (top + bottom) / 2 - world.SCREEN_HEIGHT / 2, width = right - left, height = top - bottom })
    end
  end
  return seen
end
-- The rings as a text, from left to right: where each stands, with "*" for its eight rays
local function readRings(game)
  if not isShown(game) then return "closed" end
  local rings, rays = {}, {}
  for _, part in ipairs(listSeen(game)) do
    if part.object.file == RING then
      table.insert(rings, part)
    elseif part.object.file == RAY then
      rays[part.object.parent.parent] = (rays[part.object.parent.parent] or 0) + 1
    end
  end
  table.sort(rings, function(a, b)
    if round(a.x) ~= round(b.x) then return a.x < b.x end
    return a.y < b.y
  end)
  for index, ring in ipairs(rings) do
    local count = rays[ring.object.parent] or 0
    assert(count == 0 or count == 16, "a ring has only some of its rays")
    rings[index] = ("%g %g%s"):format(round(ring.x), round(ring.y), count > 0 and "*" or "")
  end
  return table.concat(rings, ", ")
end
local function at(right, up, yardUnits)
  return ("%g %g"):format(round(right * (yardUnits or OUTSIDE)), round(up * (yardUnits or OUTSIDE)))
end

-- The parts on every screen: all sizes stay the same part of its height, and only the texts follow the interface.

for _, screen in ipairs({ { 1, 1 }, { 0.64, 1 }, { 768 / 1440, 1 }, { 1, 2 }, { 0.64, 2 } }) do
  for _, isInside in ipairs({ false, true }) do
    local uiScale, textScale = screen[1], screen[2]
    local name = ("scale %.2f, text %g, %s"):format(uiScale, textScale, isInside and "in a cave" or "outside")
    local game = openRadar({ uiScale = uiScale, textScale = textScale, places = { { "herb", 176589, 50, 0 } } })
    if isInside then game.goInside(true) end
    game.pass(0.3)
    expectState(name, game, "open")
    local radar = findRadar(game)
    expectEqual(name .. ", strata", radar.strata, "BACKGROUND")

    local yard = isInside and INSIDE or OUTSIDE
    local dots, texts, circles, others = {}, {}, {}, {}
    for _, part in ipairs(listSeen(game)) do
      local object = part.object
      expectEqual(name .. ", level", object.parent:GetFrameLevel(), 0)
      if object.file == CIRCLE and object.layer == "BACKGROUND" then
        local distance = math.sqrt(part.x ^ 2 + part.y ^ 2)
        local line = ("%d yards, %.1f wide, %s, %d"):format(distance / yard + 0.5, part.width, object.tint,
          object.subLevel)
        dots[line] = (dots[line] or 0) + 1
        dots[line .. " at"] = dots[line .. " at"] or {}
        table.insert(dots[line .. " at"], math.deg(math.atan2(part.y, part.x)) % 360)
      elseif object.file == CIRCLE then
        table.insert(circles, ("%.1f at %.1f %.1f %s %d"):format(part.width, part.x, part.y, object.layer,
          object.subLevel))
      elseif object.text then
        expectEqual(name .. ", font", object.font, "BaggregateFontHighlightSmall")
        assert(math.abs(part.height - 10 * uiScale * textScale) < 0.01, name .. ": the text has another size")
        table.insert(texts, ("%s at %.1f %.1f"):format(object.text, part.x, part.y))
      else
        table.insert(others, object.atlas and ("%s %.1f at %.1f %.1f %s %d"):format(object.atlas, part.width, part.x,
          part.y, object.layer, object.subLevel) or object.file .. " " .. object.layer)
      end
    end
    -- Two dots for each, the dark one below. In a cave the map ends before 200 yards.
    for _, wanted in ipairs({ { 100, 28 }, { 200, isInside and 0 or 56 } }) do
      for _, look in ipairs({ "4.4 wide, 0 0 0 0.45, 1", "2.4 wide, 1 1 1 0.8, 2" }) do
        local line = ("%d yards, %s"):format(wanted[1], look)
        expectEqual(("%s, dots of %s"):format(name, line), dots[line] or 0, wanted[2])
        local angles = dots[line .. " at"] or {}
        table.sort(angles)
        for index = 2, #angles do
          assert(math.abs(angles[index] - angles[index - 1] - 360 / wanted[2]) < 0.1, name .. ": a dot is not in line")
        end
        dots[line], dots[line .. " at"] = nil, nil
      end
    end
    expectEqual(name .. ", other dots", next(dots), nil)
    local offset = 100 * yard * 0.74
    local expected = { ("100 at %.1f %.1f"):format(offset, -offset) }
    if not isInside then table.insert(expected, ("200 at %.1f %.1f"):format(2 * offset, -2 * offset)) end
    expectEqual(name .. ", texts", table.concat(texts, ", "), table.concat(expected, ", "))
    expectEqual(name .. ", sign", table.concat(circles, ", "),
      "24.4 at 0.0 258.0 OVERLAY 1, 22.0 at 0.0 258.0 OVERLAY 2, 18.8 at 0.0 258.0 OVERLAY 3")
    table.sort(others)
    local lights = {}
    for _ = 1, 16 do table.insert(lights, RAY .. " BORDER") end
    expectEqual(name .. ", the rest", table.concat(others, "\n"), table.concat(lights, "\n") .. "\n" .. RING
      .. " ARTWORK\nMobile-Herbalism 14.0 at 0.0 258.0 OVERLAY 4")
    for _, object in ipairs(game.created) do
      local part = object
      while part and part ~= radar do part = rawget(part, "parent") end
      assert(not part or not object.takesMouse, name .. ": something of ours takes the mouse")
    end
  end
end

-- A ring with its rays: 32 wide, and eight of them every 45 degrees, each as a black and a white picture. The color
-- that the player has chosen for the beam reaches neither them nor the sign.
for _, saved in ipairs({ {}, { beamColor = "pink" }, { beamColor = "own", ownBeamColor = "00ffff" } }) do
  local game = openRadar({ places = { { "herb", 176589, 0, -100 } }, saved = saved })
  local lines, sign = {}, {}
  local middle = 100 * OUTSIDE
  for _, part in ipairs(listSeen(game)) do
    local object = part.object
    if object.file == CIRCLE and object.layer == "OVERLAY" then table.insert(sign, object.tint) end
    if object.file == RING then
      expectEqual("size of the ring", ("%.1f %.1f"):format(part.width, part.height), "32.0 32.0")
      expectEqual("color of the ring", object.tint, nil) -- it has its own
      expectEqual("middle of the ring", ("%.1f %.1f"):format(part.x, part.y), ("%.1f 0.0"):format(middle))
    elseif object.file == RAY then
      -- Its picture stands upright, and is turned by the angle of the ray less a quarter.
      local angle = math.atan2(part.y, part.x - middle)
      expectEqual("turn of a ray", ("%.2f"):format(math.cos(object.rotation - angle + math.pi / 2)), "1.00")
      expectEqual("middle of a ray", ("%.1f"):format(math.sqrt((part.x - middle) ^ 2 + part.y ^ 2)), "24.0")
      table.insert(lines, ("%03d: %.1f wide, %.1f long, %s, %d"):format(math.deg(angle) % 360 + 0.5, part.width,
        part.height, object.tint, object.subLevel))
    end
  end
  table.sort(lines)
  local expected = {}
  for angle = 0, 315, 45 do
    table.insert(expected, ("%03d: 10.0 wide, 24.0 long, 1 1 1 0.95, 2"):format(angle))
    table.insert(expected, ("%03d: 16.0 wide, 24.0 long, 0 0 0 0.5, 1"):format(angle))
  end
  expectEqual("the rays", table.concat(lines, "\n"), table.concat(expected, "\n"))
  expectEqual("the colors of the sign", table.concat(sign, ", "), "0 0 0 0.75, 1 0.82 0, 0.043 0.039 0.031")
end

-- Rings for the places of GatherMate2: exactly where one of the player would stand, but at 0.75 of the size and 0.7 of
-- the strength, with their rays if they have a rare find
do
  local game = openRadar()
  runMate(game, { { "herb", 60, 0 }, { "herb", 0, -90, true }, { "ore", -60, 0 }, { "pool", 0, 72 } })
  game.pass(1.1) -- with the next look
  expectEqual("the places of GatherMate2, herbs", readRings(game), at(0, 60) .. ", " .. at(90, 0) .. "*")
  game.direction = math.pi / 2
  game.drawFrame()
  expectEqual("they turn with the character", readRings(game), at(0, -90) .. "*, " .. at(60, 0))
  game.direction = 0
  game.position.x = game.position.x + 30
  game.drawFrame()
  expectEqual("they move with the character", readRings(game), at(0, 30) .. ", " .. at(90, -30) .. "*")
  game.position.x = game.position.x - 30
  game.drawFrame()
  local function readLooks() -- each ring: its size, its strength, and how long and how far out its rays are
    local looks = {}
    for _, part in ipairs(listSeen(game)) do
      if part.object.file == RING then
        local ring, rays = part.object.parent, ""
        for _, other in ipairs(listSeen(game)) do
          if other.object.file == RAY and other.object.parent.parent == ring and other.object.tint == "1 1 1 0.95" then
            local distance = math.sqrt((other.x - part.x) ^ 2 + (other.y - part.y) ^ 2)
            rays = (" rays %.1f by %.1f at %.1f"):format(other.width, other.height, distance)
          end
        end
        table.insert(looks, ("%.0f %.0f: %.1f, %g%s"):format(part.x / OUTSIDE, part.y / OUTSIDE, part.width,
          ring.alpha or 1, rays))
      end
    end
    table.sort(looks)
    return table.concat(looks, "; ")
  end
  expectEqual("how they look", readLooks(), "0 60: 24.0, 0.7; 90 0: 24.0, 0.7 rays 7.5 by 18.0 at 18.0")
  expectEqual("saved places", next(game.getSaved().places or {}), nil)

  -- The same frames for places of the player, and the other way round
  local function addOwn(number, north, west)
    game.ns.addPlace(game.getSaved().places, game.ns.getPlaces(), { kind = "herb", number = number,
      name = "Own " .. north .. west, x = game.position.x + north, y = game.position.y + west, continent = 1 })
  end
  addOwn(1624, 62, 0) -- "Own place and one of GatherMate2"
  addOwn(1624, 0, -88) -- "Rare find of GatherMate2 beside an own place"
  addOwn(176589, -80, 0)
  game.pass(1.1)
  expectEqual("with places of the player", readLooks(),
    "0 -80: 32.0, 1 rays 10.0 by 24.0 at 24.0; 0 62: 32.0, 1; 90 0: 24.0, 0.7 rays 7.5 by 18.0 at 18.0")
  for index = #game.ns.getPlaces(), 1, -1 do table.remove(game.ns.getPlaces(), index) end
  game.pass(1.1)
  expectEqual("without them again", readLooks(), "0 60: 24.0, 0.7; 90 0: 24.0, 0.7 rays 7.5 by 18.0 at 18.0")

  -- What is tracked, another zone, and GatherMate2 that does not run any more
  game.track(HERBS, false)
  game.track(MINERALS, true)
  game.pass(0.1)
  expectEqual("minerals", readRings(game), at(0, -60))
  game.track(MINERALS, false)
  game.track(FISH, true)
  game.pass(0.1)
  expectEqual("fish", readRings(game), at(-72, 0))
  game.zoneMap = 7002
  game.pass(1.1)
  expectEqual("Another zone", readRings(game), "")
  game.zoneMap = 7001
  game.pass(1.1)
  expectEqual("back in the first one", readRings(game), at(-72, 0))
  game.mate.isLoaded = false
  game.pass(1.1)
  expectEqual("GatherMate2 is gone", readRings(game), "")
end

do -- It is asked in a look and never in a frame, once in a minute, and not at all while the radar is closed.
  local game = openRadar()
  runMate(game, { { "herb", 60, 0 } })
  game.pass(1.1)
  expectEqual("readings when it opens", game.mate.counts.GetNodesForZone, 3)
  game.mate.counts = {}
  for _ = 1, 100 do
    game.position.x = game.position.x + 0.1
    game.drawFrame()
  end
  expectEqual("questions in 100 frames", next(game.mate.counts), nil)
  game.pass(30)
  expectEqual("questions in half a minute", next(game.mate.counts), nil)
  game.zoneMap = 7002 -- the character walks into another zone: the frame does not read it, the look does
  game.maps[7002] = game.maps[7001]
  game.mate.zones[7002] = game.mate.zones[7001]
  for _ = 1, 10 do game.drawFrame() end
  expectEqual("questions of a frame in another zone", next(game.mate.counts), nil)
  game.pass(1.1)
  expectEqual("readings of another zone", game.mate.counts.GetNodesForZone, 3)
  game.ns.switchRadar(false)
  game.mate.counts = {}
  game.pass(130)
  expectEqual("questions while the radar is off", next(game.mate.counts), nil)
  game.isResting = true
  game.ns.switchRadar(true)
  game.pass(130)
  expectState("in a town", game, "closed")
  expectEqual("questions while the radar is closed", next(game.mate.counts), nil)
end

-- "An error while the radar is open": it stays open with the rings of the player, and no error is shown.
for name, change in pairs({
  ["an error in the places"] = function(mate) mate.fails.GetNodesForZone = true end,
  ["Half an answer"] = function(mate) mate.fails.GetNodesForZone = 1 end,
  ["an error in a spot"] = function(mate) mate.fails.DecodeLoc = true end,
  ["no global table"] = function(mate) mate.hasNoGlobal = true end,
  ["another version"] = function(mate) mate.lacks.GetNodesForZone = true end,
  ["odd spots"] = function(mate) mate.answers.DecodeLoc = { "0.5", {} } end,
}) do
  local game = openRadar({ places = { { "herb", 1624, 80, 0 } } })
  runMate(game, { { "herb", 60, 0 }, { "herb", 0, 72 } })
  game.pass(1.1)
  expectEqual(name .. ", before it", readRings(game), at(-72, 0) .. ", " .. at(0, 60) .. ", " .. at(0, 80))
  change(game.mate)
  game.mate.zones[7001]["Herb Gathering"][1] = { 0.3, 0.3, 9001 } -- so that a spot has to be asked for
  for minute = 1, 7 do -- also after five errors
    game.pass(60)
    expectState(name .. ", minute " .. minute, game, "open")
    expectEqual(name .. ", rings in minute " .. minute, readRings(game), at(0, 80))
    expectEqual(name .. ", state in minute " .. minute, game.ns.getMateState(), "failed")
  end
  expectEqual(name .. ", errors that the game has heard of", game.plannedErrors, 0)
end

do -- Our parts fade in, and go at once. Nothing makes a sound or says anything.
  local game = openRadar()
  local radar = findRadar(game)
  local group = radar.fade
  local motion = group.motions[1]
  expectEqual("how our parts come", ("%s %g to %g in %g, %s"):format(motion.kind, motion.from, motion.to,
    motion.duration, motion.smoothing), "Alpha 0 to 1 in 0.2, OUT")
  expectEqual("motions", #group.motions, 1)
  expectEqual("the fade runs", game.isRunning(group), true)
  game.pass(3)
  expectEqual("how often our parts have come", group.plays, 1)
  game.ns.switchRadar(false)
  expectState("switched off", game, "closed")
  game.ns.switchRadar(true)
  expectEqual("how often our parts have come after the second time", group.plays, 2)
  expectEqual("sounds and lines", #game.sounds, 0)
end

-- The sign says what is tracked, the first of two, and the rings follow.
do
  local places = { { "herb", 1624, 60, 0 }, { "ore", 1731, 0, 60 }, { "pool", 0, -60, 0 } }
  local game = openRadar({ places = places })
  local function readSign()
    for _, part in ipairs(listSeen(game)) do if part.object.atlas then return part.object.atlas end end
  end
  local HERB, ORE, POOL = at(0, 60), at(-60, 0), at(0, -60)
  game.pass(0.1)
  expectEqual("herbs", readSign() .. ": " .. readRings(game), "Mobile-Herbalism: " .. HERB)
  game.track(MINERALS, true)
  game.pass(0.1)
  expectEqual("both", readSign() .. ": " .. readRings(game), "Mobile-Herbalism: " .. ORE .. ", " .. HERB)
  game.track(HERBS, false)
  game.pass(0.1)
  expectEqual("minerals", readSign() .. ": " .. readRings(game), "Mobile-Mining: " .. ORE)
  game.track(FISH, true)
  game.track(MINERALS, false)
  game.pass(0.1)
  expectEqual("fish", readSign() .. ": " .. readRings(game), "Mobile-Fishing: " .. POOL)
end

-- Where rings stand. Facing north, up is north, and right is east.

do
  local game = openRadar({ places = {
    { "herb", 1624, 80, 0 }, { "herb", 1624, 0, 100 }, { "herb", 1624, -120, 0 }, { "herb", 1624, 0, -150 },
  } })
  game.pass(0.1)
  local function expectRings(name, ...) expectEqual(name, readRings(game), table.concat({ ... }, ", ")) end
  expectRings("facing north", at(-100, 0), at(0, -120), at(0, 80), at(150, 0))
  -- The character turns to the left, against the clock: everything turns to the right.
  game.direction = math.pi / 2
  game.pass(0.1)
  expectRings("facing west", at(-120, 0), at(0, -150), at(0, 100), at(80, 0))
  game.direction = math.pi
  game.pass(0.1)
  expectRings("half a turn", at(-150, 0), at(0, -80), at(0, 120), at(100, 0))
  -- Forward to the south, by 20 yards
  game.position.x = game.position.x - 20
  game.pass(0.1)
  expectRings("running", at(-150, -20), at(0, -100), at(0, 100), at(100, -20))
  -- A cave: the map shows 150 yards, and what lies beyond its edge goes.
  game.goInside(true)
  game.pass(0.1)
  expectState("in a cave", game, "open")
  expectRings("in a cave", at(0, -100, INSIDE), at(0, 100, INSIDE), at(100, -20, INSIDE))
  game.goInside(false)
  game.pass(0.1)
  expectRings("outside again", at(-150, -20), at(0, -100), at(0, 100), at(100, -20))
  -- Somebody has set the map to north up meanwhile, for example in Edit Mode. The rings stay with the dots.
  game.set("rotateMinimap", "0")
  game.pass(1.1)
  expectRings("the map does not turn", at(-100, 20), at(0, -100), at(0, 100), at(150, 20))
end

-- Which places have one: from 15 to 180 yards, one for each 10 yards, on this continent. New ones come by themselves.
do
  local game = openRadar({ places = {
    { "herb", 1624, 14, 0 }, { "herb", 1624, 181, 0 }, { "herb", 1624, 0, 60, 0 }, { "herb", 1624, 100, 0 },
    { "herb", 176589, 106, 0 }, { "ore", 175404, 0, -60 },
  } })
  game.pass(0.1)
  expectEqual("which places", readRings(game), at(0, 106) .. "*")
  game.position.x = game.position.x - 1.5 -- nearer rings come within the next second
  game.pass(1.1)
  expectEqual("one step back", readRings(game), at(0, 15.5) .. ", " .. at(0, 107.5) .. "*")
  game.position.continent = 0
  game.pass(1.1)
  expectEqual("on another continent", readRings(game), at(-60, 1.5))
  game.position.continent = 2
  game.pass(1.1)
  expectEqual("on a third one", readRings(game), "")
  game.position.continent = 1
  game.pass(1.1)
  game.ns.addPlace(game.getSaved().places, game.ns.getPlaces(), { kind = "herb", number = 1624, name = "New",
    x = game.position.x, y = game.position.y - 50, continent = 1 })
  game.pass(1.1)
  expectEqual("a new place", readRings(game), at(0, 15.5) .. ", " .. at(0, 107.5) .. "*, " .. at(50, 0))
  expectState("rings", game, "open")
end

do -- Of a rare find nothing is left on a ring that is used again.
  local game = openRadar({ places = { { "herb", 176589, 100, 0 }, { "herb", 1624, 150, 0, 0 } } })
  game.pass(0.1)
  expectEqual("a rare find", readRings(game), at(0, 100) .. "*")
  game.position.continent = 0
  game.pass(1.1)
  expectEqual("the same ring without", readRings(game), at(0, 150))
end

-- Place or direction are missing for some frames: no ring, no error, and then all again.
for _, field in ipairs({ "position", "direction" }) do
  for _, seconds in ipairs({ 0.1, 2.5 }) do
    local game = openRadar({ places = { { "herb", 1624, 80, 0 }, { "herb", 1624, 0, 100 } } })
    game.pass(0.1)
    local before = readRings(game)
    for time = 1, 2 do
      local name = ("%s missing for %g seconds, time %d"):format(field, seconds, time)
      local usual = game[field]
      game[field] = nil
      game.pass(seconds)
      expectEqual(name, readRings(game), "")
      expectState(name, game, "open")
      game[field] = usual
      game.drawFrame()
      expectEqual(name .. ", and back", readRings(game), before)
    end
  end
end
do -- also if they are missing when it opens
  local game = openRadar()
  game.ns.switchRadar(false)
  game.ns.addPlace(game.getSaved().places, game.ns.getPlaces(), { kind = "herb", number = 1624, name = "Here",
    x = game.position.x + 80, y = game.position.y, continent = 1 })
  local position = game.position
  game.position = nil
  game.ns.switchRadar(true)
  game.pass(2)
  expectEqual("no place at first", readRings(game), "")
  game.position = position
  game.drawFrame()
  expectEqual("the place comes later", readRings(game), at(0, 80))
end

-- What a frame costs, with 40 rings
do
  local places = {}
  for index = 1, 45 do
    local angle = index * 0.7
    table.insert(places, { "herb", index % 5 == 0 and 176589 or 1624, math.cos(angle) * (30 + 3 * index),
      math.sin(angle) * (30 + 3 * index) })
  end
  for _ = 1, 10 do table.remove(places) end
  local game = openRadar({ places = places })
  local matePlaces = {}
  for index = 1, 30 do table.insert(matePlaces, { "herb", -40 - index * 4.2, index * 12.6 - 180, index % 5 == 0 }) end
  runMate(game, matePlaces) -- so that both kinds of rings are there
  game.pass(1.1)
  local _, count = readRings(game):gsub("[^,]+", "")
  expectEqual("rings", count, 40)

  -- Stand-ins that make nothing themselves
  local asked, moved = { UnitPosition = 0, GetPlayerFacing = 0 }, 0
  for name in pairs(asked) do
    local ask = game.globals[name]
    game.globals[name] = function(...)
      asked[name] = asked[name] + 1
      return ask(...)
    end
  end
  for _, object in ipairs(game.created) do
    if object.parent == findRadar(game).shapes and object.frameType then
      object.SetPoint = function(self, _, _, _, x, y) self.x, self.y, moved = x, y, moved + 1 end
      object.SetShown = function(self, isIt) self.shown = isIt end
    end
  end
  local update = findRadar(game).scripts.OnUpdate
  local function run(frames)
    for frame = 1, frames do
      game.position.x, game.position.y = game.position.x + 0.1, game.position.y - 0.05
      game.direction = frame * 0.01
      update()
    end
  end
  run(10)
  expectEqual("what 1,000 frames leave behind", measureMemory(function() run(1000) end), 0)
  assert(moved > 30000, "the rings have not moved")

  asked.UnitPosition, asked.GetPlayerFacing, moved = 0, 0, 0
  for _ = 1, 100 do update() end
  local counts = ("%d %d %d"):format(asked.UnitPosition, asked.GetPlayerFacing, moved)
  expectEqual("100 frames in which nothing moves", counts, "100 100 0")
  game.ns.switchRadar(false)
  asked.UnitPosition, asked.GetPlayerFacing = 0, 0
  game.pass(5)
  expectEqual("a closed radar in 50 frames", asked.UnitPosition + asked.GetPlayerFacing, 0)
end

-- When it opens and closes. Every way that closes it, with what ends that, and how long until it is open again.

local DUNGEON, RAID, BATTLEGROUND = { "Deadmines", "party" }, { "Molten Core", "raid" }, { "Warsong Gulch", "pvp" }
local function rest(game, isResting)
  game.isResting = isResting
  game.fire("PLAYER_UPDATE_RESTING")
end
local function changeZone(game, instance)
  game.instance = instance
  game.fire("ZONE_CHANGED_NEW_AREA")
end
-- { name, what closes it, what ends that, the seconds until it is closed at the latest, those until it is open again
-- at the latest, and those in which it has to stay closed. 0 for at once }
local WAYS = {
  { "a fight", function(game) game.startFight() end, function(game) game.endFight() end, 0, 2.2, 1.9 },
  { "a town", function(game) rest(game, true) end, function(game) rest(game, false) end, 0, 0, 0 },
  { "a town that no event tells of", function(game) game.isResting = true end,
    function(game) game.isResting = false end, 1.1, 1.1, 0 },
  { "a dungeon", function(game) changeZone(game, DUNGEON) end, function(game) changeZone(game) end, 0, 0, 0 },
  { "a raid", function(game) changeZone(game, RAID) end, function(game) changeZone(game) end, 0, 0, 0 },
  { "a battleground", function(game) changeZone(game, BATTLEGROUND) end, function(game) changeZone(game) end, 0, 0, 0 },
  { "a zone that the game does not tell", function(game) game.zone = "" end,
    function(game) game.zone = "The Barrens" end, 1.1, 1.1, 0 },
  { "tracking off", function(game) game.track(HERBS, false) end, function(game) game.track(HERBS, true) end, 0, 0, 0 },
  { "death", function(game) game.isDead = true game.fire("PLAYER_DEAD") end,
    function(game) game.isDead = false game.fire("PLAYER_ALIVE") end, 0, 0, 0 },
  { "death as a ghost", function(game) game.isDead = true game.fire("PLAYER_ALIVE") end,
    function(game) game.isDead = false game.fire("PLAYER_UNGHOST") end, 0, 0, 0 },
  { "a loading screen", function(game) game.fire("PLAYER_LEAVING_WORLD") end,
    function(game) game.fire("PLAYER_ENTERING_WORLD", false, false) end, 0, 4, 2.9 },
  { "Edit Mode", function(game) game.openEditMode() end, function(game) game.closeEditMode() end, 0, 0, 0 },
  { "the interface for gamepads", function(game) game.hasGamepad = true end,
    function(game) game.hasGamepad = false end, 1.1, 1.1, 0 },
  { "a lost profession", function(game) game.skills, game.fishing = {}, false end,
    function(game) game.skills = { 182 } end, 1.1, 1.1, 0 },
  { "the hidden minimap", function(game) game.stateOf(game.map.map).isShown = false end,
    function(game) game.stateOf(game.map.map).isShown = true end, 1.1, 1.1, 0, isForeign = true },
  { "the switch", function(game) game.ns.switchRadar(false) end,
    function(game) game.ns.switchRadar(true) end, 0, 0, 0 },
}
local OWN = { { outside = 2, inside = 3 }, { outside = 0, isTurning = true, size = 150, dots = 50 } }
for _, way in ipairs(WAYS) do
  for index, own in ipairs(OWN) do
    local name, close, reopen, untilClosed, untilOpen, staysClosed = unpack(way)
    name = ("%s, %d"):format(name, index)
    local game = openRadar(own)
    game.pass(1.5)
    expectState(name .. ", before", game, "open")
    for time = 1, 2 do
      close(game)
      game.pass(untilClosed)
      expectState(("%s, closed, time %d"):format(name, time), game, "closed", way.isForeign)
      if not way.isForeign then
        expectEqual(name .. ", nothing owed", game.getSavedOfCharacter().ownMap, nil)
        expectEqual(name .. ", no setting owed", game.getSaved().ownRotation, nil)
      end
      for _ = 1, 4 do -- it stays so
        game.pass(1.1)
        expectState(("%s, still closed, time %d"):format(name, time), game, "closed", way.isForeign)
      end
      reopen(game)
      if staysClosed > 0 then
        game.pass(staysClosed)
        expectState(("%s, too early, time %d"):format(name, time), game, "closed")
      end
      game.pass(untilOpen - staysClosed)
      expectState(("%s, open again, time %d"):format(name, time), game, "open")
    end
    expectEqual(name .. ", sounds", #game.sounds, 0)
  end
end

do -- Two enemies in a row: a second fight one second after the first
  local game = openRadar()
  game.startFight()
  game.pass(5)
  game.endFight()
  game.pass(1)
  game.startFight()
  for _ = 1, 30 do
    game.pass(0.1)
    expectState("the second fight", game, "closed")
  end
  game.endFight()
  for _ = 1, 19 do
    game.pass(0.1)
    expectState("after the second fight", game, "closed")
  end
  game.pass(0.3)
  expectState("two seconds after the second fight", game, "open")
end

do -- A fight in a town: closed until the character has left the town.
  local game = openRadar()
  rest(game, true)
  game.startFight()
  game.pass(3)
  game.endFight()
  game.pass(10)
  expectState("after a fight in a town", game, "closed")
  rest(game, false)
  expectState("out of the town", game, "open")
end

do -- On a gryphon over open land
  local game = openRadar({ places = { { "herb", 1624, 80, 0 } } })
  game.isFlying = true
  for _ = 1, 20 do
    game.position.x = game.position.x + 3
    game.pass(0.1)
  end
  expectState("on a flight", game, "open")
  expectEqual("a ring on a flight", readRings(game), at(0, 20))
end

do -- Turned off in the middle of a fight, and turned on in one
  local game = openRadar({ outside = 1 })
  game.startFight()
  game.pass(1)
  game.ns.switchRadar(false)
  expectState("off in a fight", game, "closed")
  game.endFight()
  game.pass(5)
  expectState("after that fight", game, "closed")
  game.startFight()
  game.ns.switchRadar(true)
  game.pass(3)
  expectState("on in a fight", game, "closed")
  game.endFight()
  game.pass(1.9)
  expectState("on, just after the fight", game, "closed")
  game.pass(0.3)
  expectState("on, after the fight", game, "open")
end

do -- An update was loaded with /reload alone, so the game does not know its new files yet (reported): the radar opens
  -- with the player's own rings, and the map comes home.
  local files = {}
  for _, file in ipairs(FILES) do if file ~= "GatherMate.lua" then files[#files + 1] = file end end
  local disk = newDisk()
  disk.saved.places = { "herb,1617,1,-6806.1,-4874.3,Peacebloom" }
  local game = world.login(disk, { files = files })
  game.pass(6)
  local home = game.describeMap()
  game.track(HERBS, true)
  game.ns.switchRadar(true)
  game.pass(2)
  local rings = 0
  for _, object in ipairs(game.created) do
    if object.file == RING and object:IsVisible() then rings = rings + 1 end
  end
  expectEqual("without the new files, rings", rings, 1)
  assert(game.describeMap() ~= home, "without the new files the radar has not opened")
  game.ns.switchRadar(false)
  expectEqual("without the new files, the map is home", game.describeMap(), home)
end

do -- The switch: on for all characters, and nothing is saved while it is off. Off, nothing is heard any more.
  local game = login(newDisk())
  expectEqual("the switch at first", game.ns.isRadarOn(), false)
  game.pass(6)
  local function countHeard()
    local count = 0
    for _, object in ipairs(game.created) do
      for _ in pairs(object.events) do count = count + 1 end
    end
    return count
  end
  local heard = countHeard()
  game.track(HERBS, true)
  game.pass(3)
  expectState("never switched on", game, "closed")
  expectEqual("our parts before the first time", findRadar(game), nil)
  game.ns.switchRadar(true)
  expectState("switched on", game, "open")
  expectEqual("what is saved", game.getSaved().radar, true)
  expectEqual("the switch", game.ns.isRadarOn(), true)
  game.ns.switchRadar(false)
  expectState("switched off", game, "closed")
  expectEqual("what is saved while it is off", game.getSaved().radar, nil)
  expectEqual("events that are heard while it is off", countHeard(), heard)
  for _, event in ipairs({ "EditMode.Enter", "EditMode.Exit" }) do
    game.ns.switchRadar(true)
    local count = game.countCallbacks(event)
    game.ns.switchRadar(true) -- twice changes nothing
    expectEqual(event .. ", switched on twice", game.countCallbacks(event), count)
    game.ns.switchRadar(false)
    expectEqual(event .. " while it is off", game.countCallbacks(event), count - 1)
    game.ns.switchRadar(false)
  end
  game.pass(3)
  local calls = game.calls
  game.pass(1.1) -- the last look of the radar itself. RadarMap.lua goes on with its own.
  game.ns.giveMapBack = function() error("the radar still works while it is off") end
  game.pass(30)
  assert(game.calls > calls, "the looks of the map have stopped")
  for _, value in ipairs({ false, 1, "yes", {} }) do
    game.getSaved().radar = value
    expectEqual("a strange value for the switch", game.ns.isRadarOn(), false)
  end
end

do -- Switched on and off quickly, there is still one look a second.
  local game = openRadar()
  for _ = 1, 5 do
    game.ns.switchRadar(false)
    game.ns.switchRadar(true)
    game.pass(0.1)
  end
  local count, readMap = 0, game.ns.readMap
  game.ns.getMapView = (function(get) return function()
    count = count + 1
    return get()
  end end)(game.ns.getMapView)
  game.pass(10)
  expectEqual("looks in ten seconds", count, 10)
  expectEqual("whose the map is", readMap(), "ours")
end

-- Another size of the interface: closed, and open again within a second with everything in its new place.
for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
  local game = openRadar({ places = { { "herb", 1624, 80, 0 } } })
  game.pass(0.5)
  game.uiParent:SetScale(0.64)
  game.uiParent:SetSize(world.SCREEN_WIDTH / 0.64, world.SCREEN_HEIGHT / 0.64)
  game.fire(event)
  expectState(event, game, "closed")
  game.pass(1.1)
  expectState(event .. ", a second later", game, "open")
  expectEqual(event .. ", the ring", readRings(game), at(0, 80))
  expectEqual(event .. ", the map", ("%.1f"):format(game.stateOf(game.map.map).width * 0.64), "560.0")
  for _, part in ipairs(listSeen(game)) do
    if part.object.text == "100" then
      expectEqual(event .. ", the text", ("%.1f %.1f"):format(part.x, part.y),
        ("%.1f %.1f"):format(74 * OUTSIDE, -74 * OUTSIDE))
    end
  end
end

-- The next login, with the switch on. It opens by itself 3 seconds after the loading screen, or at the next look.
for _, way in ipairs({ "logout", "crash", "crash that keeps no settings", "a login in a fight", "a login in a town",
  "a login in a cave" }) do
  for index, own in ipairs(OWN) do
    local name = ("%s, %d"):format(way, index)
    local disk = newDisk(own)
    local home = login(disk, own).home
    disk.saved = { radar = true }
    local game = login(disk, own)
    game.home = home
    expectState(name .. ", at the login", game, "closed")
    game.pass(2.9)
    game.track(HERBS, true)
    expectState(name .. ", before 3 seconds", game, "closed")
    game.pass(1.2)
    expectState(name .. ", after 4 seconds", game, "open")
    game.pass(5)
    expectState(name .. ", later", game, "open")
    if way:find("crash") then game.crash(way ~= "crash") else game.logout() end

    game = world.login(disk, { files = FILES, isInFight = way == "a login in a fight" })
    game.home = home
    if way == "a login in a town" then game.isResting = true end
    if way == "a login in a cave" then game.goInside(true) end
    if way == "crash" then
      -- The player's zoom is lost, as decision 14 says, and the map is zoomed out.
      game.home = home:gsub("zoom %d outside", "zoom 0 outside")
    end
    game.pass(5.1)
    expectState(name .. ", nothing tracked at the next login", game, "closed")
    game.track(HERBS, true)
    game.pass(1)
    local isClosed = way == "a login in a fight" or way == "a login in a town"
    expectState(name .. ", the next login", game, isClosed and "closed" or "open")
  end
end

-- The minimap comes back

-- A logout in a fight in which the game refuses the setting for turning, so that it still waits at the next login. The
-- game leaves it there as it was, or Edit Mode sets it anew, at once or when the radar is open already. The radar opens
-- before our five seconds are over, or after them. Closed, everything is the player's own again, and after one more
-- login too, whether that comes after another fight or not.
for _, kind in ipairs({ "leaves it", "sets it at once", "sets it later" }) do
  for _, isEarly in ipairs({ true, false }) do
    for _, isAgain in ipairs({ true, false }) do
      local name = ("a logout in a fight, the game %s, %s, %s"):format(kind, isEarly and "early" or "late",
        isAgain and "twice" or "once")
      local own = { outside = 2, inside = 3, saved = { radar = true } }
      local disk = newDisk(own)
      local home = login(disk, own).home
      -- isBack: Edit Mode has set it already while the radar was open, so nothing waits
      local function logoutInFight(game, isBack)
        game.stateOf(game.map.zoneText).isProtected = true
        game.isInFight = true -- before the event
        game.startFight()
        expectEqual(name .. ", the setting in the fight", game.getSetting("rotateMinimap"),
          isBack and "0" or "1")
        game.logout()
        expectEqual(name .. ", what waits", disk.saved.ownRotation,
          not isBack and "0" or nil)
      end
      local function loginAgain()
        disk.leavesTurning = kind ~= "sets it at once"
        local game = login(disk, own)
        game.home = home
        if isEarly then game.track(HERBS, true) end
        game.pass(4.1)
        expectState(name .. ", after 4 seconds", game, isEarly and "open" or "closed", nil, true)
        if kind == "sets it later" then game.set("rotateMinimap", "0") end
        game.pass(2)
        if not isEarly then
          expectState(name .. ", before it opens", game, "closed")
          game.track(HERBS, true)
        end
        expectState(name .. ", open", game, "open")
        return game
      end

      local game = login(disk, own)
      game.track(HERBS, true)
      game.pass(7)
      expectState(name .. ", at first", game, "open")
      logoutInFight(game)
      game = loginAgain()
      if isAgain then
        logoutInFight(game, kind == "sets it later" and isEarly)
        game = loginAgain()
      end
      local found = game.copyMap() -- by another addon, which puts it back like this later
      game.ns.switchRadar(false)
      expectState(name .. ", switched off", game, "closed")
      expectEqual(name .. ", nothing waits any more", game.getSavedOfCharacter().ownMap, nil)
      expectEqual(name .. ", nor the setting", game.getSaved().ownRotation, nil)
      game.placeMap(found)
      game.set("rotateMinimap", "1")
      game.pass(1.1)
      expectState(name .. ", put back by another addon", game, "closed")
      game.ns.switchRadar(true)
      game.pass(1)
      game.logout()
      disk.leavesTurning = true
      game = login(disk, own)
      game.pass(2)
      expectEqual(name .. ", the login after that", game.describeMap(), home)
      game.pass(4)
      expectEqual(name .. ", and later", game.describeMap(), home)
    end
  end
end

-- A login in a fight in which the game refuses the setting again: it goes back after that fight, by itself. The zoom
-- does not wait for it, and what the player zooms in that fight stays. A way through a door does not end the wait.
for _, zoomAtLogout in ipairs({ "0", "2" }) do
  local own = { outside = 2, inside = 3, saved = {} }
  local disk = newDisk(own)
  local home = login(disk, own).home:gsub("zoom 2", "zoom 4")
  disk.saved.ownRotation, disk.savedCharacter = "0", { ownMap = { outside = 2, inside = 3 } }
  disk.leavesTurning = true
  disk.settings.rotateMinimap, disk.settings.minimapZoom, disk.settings.minimapInsideZoom = "1", zoomAtLogout, "0"
  local game = world.login(disk, { files = FILES, isInFight = true })
  game.stateOf(game.map.zoneText).isProtected = true
  game.pass(8)
  expectEqual("a login in a fight, the setting", game.getSetting("rotateMinimap"), "1")
  expectEqual("a login in a fight, the zoom", game.globals.Minimap:GetZoom(), 2)
  expectEqual("a login in a fight, what waits", game.getSaved().ownRotation, "0")
  game.zoom(4)
  game.pass(3)
  game.goInside(true)
  game.pass(1)
  expectEqual("a login in a fight, the zoom inside", game.globals.Minimap:GetZoom(), 3)
  game.goInside(false)
  game.pass(1)
  game.endFight()
  game.checkMistakes()
  expectEqual("after that fight", game.describeMap(), home)
  expectEqual("after that fight, what waits", game.getSavedOfCharacter().ownMap, nil)
  expectEqual("after that fight, the setting that waits", game.getSaved().ownRotation, nil)
end

-- A crash with the radar open leaves the areas of quests off, which the game keeps for each character. They come back
-- with the switch off too: turned off in the first seconds after the login, or by another character in between.
for _, way in ipairs({ "right after the login", "by another character", "by another character, who had it open" }) do
  local name = "a crash, and the radar turned off " .. way
  local own = { outside = 2, saved = { radar = true } }
  local disk = newDisk(own)
  local home = login(disk, own).home:gsub("zoom 2", "zoom 0") -- number 6 of the assumptions
  if way:find("open$") then
    world.changeCharacter(disk, "second")
    local game = login(disk, own)
    game.track(HERBS, true)
    game.pass(7)
    expectState(name .. ", second", game, "open")
    game.logout()
    world.changeCharacter(disk, "first")
  end
  local game = login(disk, own)
  game.track(HERBS, true)
  game.pass(7)
  expectState(name .. ", at first", game, "open")
  game.logout()
  game = login(disk, own)
  game.track(HERBS, true)
  game.pass(7)
  expectState(name .. ", before the crash", game, "open")
  game.crash()
  expectEqual(name .. ", the areas after the crash", disk.hasQuestAreas, false)
  if way:find("^by another") then
    world.changeCharacter(disk, "second")
    game = login(disk, own)
    game.pass(1)
    game.ns.switchRadar(false)
    game.pass(7)
    expectEqual(name .. ", the areas of the second", game.describeMap():match("quest areas (%a+)"), "true")
    game.logout()
    world.changeCharacter(disk, "first")
    game = login(disk, own)
  else
    game = login(disk, own)
    game.pass(1)
    game.ns.switchRadar(false)
  end
  game.pass(7)
  expectEqual(name, game.describeMap(), home)
  expectEqual(name .. ", the mark", game.getSavedOfCharacter().hadRadar, true)
end

do -- The mark stays for good: the radar is turned off, a session goes by without it, and in the next one it is turned
  -- on and the game crashes. Then nothing on the disk but the mark tells of it.
  local own = { outside = 2, saved = { radar = true } }
  local disk = newDisk(own)
  local home = login(disk, own).home:gsub("zoom 2", "zoom 0")
  local game = login(disk, own)
  game.track(HERBS, true)
  game.pass(7)
  expectState("the mark, at first", game, "open")
  game.ns.switchRadar(false)
  game.logout()
  game = login(disk, own)
  game.pass(20)
  game.logout()
  game = login(disk, own)
  game.track(HERBS, true)
  game.pass(7)
  game.ns.switchRadar(true)
  expectState("the mark, before the crash", game, "open")
  game.crash()
  expectEqual("the mark, the areas after the crash", disk.hasQuestAreas, false)
  expectEqual("the mark, the switch on the disk", disk.saved.radar, nil)
  game = login(disk, own)
  game.pass(7)
  expectEqual("the mark, a session in between", game.describeMap(), home)
end

-- At the logout another addon has the map, so not everything is back. The setting for turning is, and must not wait:
-- the next character has a map that turns, in a layout of its own.
for _, way in ipairs({ "at the logout", "a moment before the logout", "right after the login of another one" }) do
  local name = "another addon has the map " .. way
  local own = { outside = 2, saved = { radar = true } }
  local disk = newDisk(own)
  local game = login(disk, own)
  game.track(HERBS, true)
  game.pass(7)
  expectState(name, game, "open")
  if way:find("^right") then
    -- It really waits after a logout in a fight. Edit Mode sets it for the second one, who logs out at once.
    game.stateOf(game.map.zoneText).isProtected = true
    game.isInFight = true
    game.startFight()
    game.logout()
    expectEqual(name .. ", what waits", disk.saved.ownRotation, "0")
    world.changeCharacter(disk, "second")
    game = login(disk, own)
    game.pass(1)
  else
    takeAway(game)
    if way:find("^a moment") then game.pass(3) end
  end
  game.logout()
  expectEqual(name .. ", the setting", disk.settings.rotateMinimap, "0")
  expectEqual(name .. ", nothing waits", disk.saved.ownRotation, nil)
  world.changeCharacter(disk, "third")
  disk.layout.isTurning = true
  game = login(disk, own)
  game.pass(7)
  expectEqual(name .. ", the next one", game.getSetting("rotateMinimap"), "1")
end

-- The setting for turning counts for the whole account. If it still waits after a logout in a fight, the next character
-- gets it back, with the radar or without a profession.
for _, skills in ipairs({ { 182 }, {} }) do
  local name = "another character after a logout in a fight, professions " .. #skills
  local own = { outside = 2, saved = { radar = true } }
  local disk = newDisk(own)
  local home = login(disk, own).home
  local game = login(disk, own)
  game.track(HERBS, true)
  game.pass(7)
  game.stateOf(game.map.zoneText).isProtected = true
  game.isInFight = true
  game.startFight()
  game.logout()
  expectEqual(name .. ", what waits", disk.saved.ownRotation, "0")
  disk.leavesTurning = true
  world.changeCharacter(disk, "second")
  if not skills[1] then disk.saved.radar = nil end -- turned off as well
  game = world.login(disk, { files = FILES, skills = skills })
  game.fishing = skills[1] and 356 or false
  game.home = home:gsub("zoom 2", "zoom 0")
  game.pass(7)
  expectState(name, game, "closed")
  game.track(HERBS, true)
  expectState(name .. ", tracking", game, skills[1] and "open" or "closed")
  game.logout()
  world.changeCharacter(disk, "first")
  game = login(disk, own)
  game.pass(2) -- before the first one could put anything right itself
  expectEqual(name .. ", the first one again", game.describeMap(), home)
end

do -- The zoom, outside and in a cave
  for _, isTurning in ipairs({ false, true }) do
    local game = openRadar({ outside = 2, inside = 3, isTurning = isTurning })
    game.ns.switchRadar(false)
    expectState("zoomed in two steps", game, "closed")
    expectEqual("the zoom outside", game.globals.Minimap:GetZoom(), 2)
    game.ns.switchRadar(true)
    game.pass(1)
    game.goInside(true)
    game.pass(1)
    expectState("into a cave", game, "open")
    game.ns.switchRadar(false)
    expectEqual("the zoom in the cave", game.globals.Minimap:GetZoom(), 3)
    game.goInside(false)
    game.pass(0.1)
    expectState("out of the cave", game, "closed")
    expectEqual("the zoom outside again", game.globals.Minimap:GetZoom(), 2)
  end
end

do -- Edit Mode with other sizes for the map: they count, and the radar opens again afterwards.
  local game = openRadar()
  game.openEditMode()
  expectState("Edit Mode", game, "closed")
  game.useLayout({ size = 150, dots = 50, isTurning = true })
  game.home = game.describeMap()
  game.pass(3)
  expectState("a while in Edit Mode", game, "closed")
  game.closeEditMode()
  expectState("after Edit Mode", game, "open")
  game.ns.switchRadar(false)
  expectState("after Edit Mode, off", game, "closed")
end

-- An error of ours, wherever it happens: the map is home, the error reaches the game's handler once, and the radar
-- stays closed until the next reload, whatever comes.
do
  local PLANNED = "a planned error"
  local function fail() error(PLANNED, 0) end
  local function fire(...)
    local values = { ... }
    return function(game) game.fire(unpack(values)) end
  end
  local function pass(seconds)
    return function(game) game.pass(seconds) end
  end
  local PLACES = { { "herb", 176589, 80, 0 } }
  -- { where, the function that fails, in the globals or in ns, and what lets it run }
  local ERRORS = {
    { "the look", "IsResting", pass(1.1) }, { "the look, taking the map", "takeMap", pass(1.1) },
    { "the look, the view of the map", "getMapView", pass(1.1) },
    { "a frame", "GetPlayerFacing", function(game) game.drawFrame() end },
    { "a frame, a ring", "getRingSpot", function(game)
      game.direction = 1
      game.drawFrame()
    end },
    { "new rings", "chooseRings", pass(1.1) },
    { "a fight", "getZone", fire("PLAYER_REGEN_DISABLED") },
    { "a fight that ends", "getZone", fire("PLAYER_REGEN_ENABLED") },
    { "a loading screen", "getZone", fire("PLAYER_LEAVING_WORLD") }, { "a logout", "getZone", fire("PLAYER_LOGOUT") },
    { "after a loading screen", "getTrackedKinds", function(game)
      game.fire("PLAYER_ENTERING_WORLD", false, false)
      game.pass(3.1)
    end },
    { "tracking", "getTrackedKinds", fire("MINIMAP_UPDATE_TRACKING") },
    { "into a cave", "getMapView", function(game) game.goInside(true) end },
    { "Edit Mode", "readMap", function(game) game.openEditMode() end },
    { "after Edit Mode", "readMap", function(game) game.closeEditMode() end },
    { "the switch", "getTrackedKinds", function(game) game.ns.switchRadar(true) end },
    { "an open page", "drawOptions", function(game) game.track(HERBS, false) end },
  }
  for _, event in ipairs({ "PLAYER_UPDATE_RESTING", "ZONE_CHANGED_NEW_AREA", "PLAYER_DEAD", "PLAYER_ALIVE",
    "PLAYER_UNGHOST" }) do
    table.insert(ERRORS, { event, "getGatherSkills", fire(event) })
  end
  -- These two only close it. What they call catches its own errors, so here the call itself fails, once.
  for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
    table.insert(ERRORS, { event, "giveMapBack", fire(event), isOnce = true })
  end
  for _, case in ipairs(ERRORS) do
    local name, func, act = "an error in " .. case[1], case[2], case[3]
    local own = { outside = 2, inside = 3, places = PLACES }
    local disk = newDisk(own)
    disk.saved = { radar = true }
    local game = openRadar(own)
    game.pass(1.5)
    expectState(name .. ", before", game, "open")
    local isInside = case[1] == "into a cave"
    local where = rawget(game.ns, func) and game.ns or game.globals
    local works = where[func]
    where[func] = case.isOnce and function()
      where[func] = works
      fail()
    end or fail
    act(game)
    where[func] = works
    -- In the cave the zoom outside still waits, and there it goes back with the next change.
    if isInside then game.goInside(false) end
    game.pass(0.1)
    expectState(name, game, "closed")
    expectEqual(name .. ", told", game.plannedErrors, 1)
    for _, isMended in ipairs({ false, true }) do
      where[func] = (isMended or case.isOnce) and works or fail
      game.track(HERBS, true)
      game.startFight()
      game.endFight()
      game.loadScreen()
      game.pass(5)
      game.ns.switchRadar(false)
      game.ns.switchRadar(true)
      game.pass(5)
    end
    expectState(name .. ", later", game, "closed")
    expectEqual(name .. ", told later", game.plannedErrors, 1)
    game.logout()
    game = login(disk, own)
    game.track(HERBS, true)
    game.pass(5)
    expectState(name .. ", after a reload", game, "open")
  end
end

-- Other addons that use the minimap

do -- It was first: nothing changes, and the radar opens after it has put the map back.
  local game = openRadar()
  game.ns.switchRadar(false)
  local found = takeAway(game)
  local theirs = game.describeMap()
  game.ns.switchRadar(true)
  for _ = 1, 5 do
    expectState("another addon was first", game, "closed", true)
    expectEqual("the map of another addon", game.describeMap(), theirs)
    game.pass(1)
  end
  game.placeMap(found)
  game.pass(1.1)
  expectState("another addon is done", game, "open")
end

do -- It comes later: the radar closes and leaves it alone. Then it puts the map back as it was, and that is in the
  -- middle of the screen and invisible, so the map has to come home, and the radar opens anew.
  local game = openRadar({ outside = 2 })
  game.pass(2)
  local found = takeAway(game)
  local theirs = game.describeMap():match("Minimap size[^\n]+")
  game.pass(2.1)
  expectState("another addon comes", game, "closed", true)
  for _ = 1, 5 do
    expectEqual("the map of the other one", game.describeMap():match("Minimap size[^\n]+"), theirs)
    game.pass(1)
  end
  game.ns.switchRadar(false)
  game.placeMap(found)
  game.pass(1.1)
  expectState("the other one puts it back, switch off", game, "closed")
  game.ns.switchRadar(true)
  expectState("on again", game, "open")
  found = takeAway(game)
  game.pass(2.1)
  game.placeMap(found)
  game.pass(3.1)
  expectState("the other one puts it back, switch on", game, "open")
  game.ns.switchRadar(false)
  expectState("and off", game, "closed")
end

do -- One that never lets go of the map: the radar does not try again and again, and nothing flashes.
  local game = openRadar()
  game.ns.switchRadar(false)
  game.hooks.SetPoint = function()
    game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, -5 } }, width = 300, height = 300 })
  end
  game.ns.switchRadar(true)
  game.pass(0.1)
  local radar = findRadar(game)
  local plays = radar.fade.plays
  for _ = 1, 20 do
    game.pass(0.5)
    expectEqual("an addon that does not let go", isShown(game), false)
  end
  expectEqual("how often the radar has tried", radar.fade.plays, plays)
end

-- The ways to turn it on and off: the key, the command, and the button in the corner

do -- The button lies where the minimap was, on the interface and not on any part of the minimap.
  local game = openRadar({ outside = 2 })
  game.pass(1)
  local button = findButton(game)
  local point = button.points.CENTER
  expectEqual("the button", ("%s %g by %g, %s of the other"):format(button.template, button.width, button.height,
    point.relativePoint), "UIPanelButtonTemplate 110 by 22, CENTER of the other")
  expectEqual("where the button hangs", point.relativeTo, game.map.container)
  expectEqual("how far from there", point.x .. " " .. point.y, "0 0")
  expectEqual("whose child the button is", button.parent, game.uiParent)
  button.scripts.OnEnter(button)
  expectEqual("its tooltip", game.tooltip.read(), "ANCHOR_LEFT Close Radar\nBrings your minimap back. Your key, "
    .. "/baggregate radar or the page Gathering opens the radar again. (gold)")
  button.scripts.OnClick(button, "LeftButton", false)
  expectState("Close Radar", game, "closed")
  expectEqual("the switch after Close Radar", game.ns.isRadarOn(), false)
  expectEqual("the tooltip after Close Radar", game.tooltip.read(), "")
  expectEqual("sounds and lines of Close Radar", table.concat(game.sounds, " ") .. "/" .. #game.chat, "off/0")
  game.ns.switchRadar(true)
  expectState("on after Close Radar", game, "open")
  known[game] = nil
  expectEqual("the same button", findButton(game), button)
end

-- What the game's list of keys shows. No key is set at first.
do
  local game = openRadar()
  local file = assert(io.open("Bindings.xml"))
  local text = file:read("*a"):gsub("<!%-%-.-%-%->", "")
  file:close()
  local _, count = text:gsub("<Binding ", "")
  expectEqual("keys", count, 1)
  assert(not text:find("default") and not text:find("runOnUp"), "Bindings.xml sets a key, or runs the function twice")
  expectEqual("heading of the key", game.globals[text:match('category="([%w_]+)"')], "Baggregate")
  expectEqual("line of the key", game.globals["BINDING_NAME_" .. text:match('name="([%w_]+)"')],
    "Open or close the radar")
end

-- Each line of the chat, for the key and the command: what is so before, and what the chat says then. The first that
-- applies counts, so each case also has all of the later ones.
do
  local function loseSkills(game) game.skills, game.fishing = {}, false end
  local function fight(game) game.startFight() end
  local function goToTown(game) rest(game, true) end
  local function goToDungeon(game) changeZone(game, DUNGEON) end
  local function goToBattleground(game) changeZone(game, BATTLEGROUND) end
  local function track(game) game.track(HERBS, true) end
  local PREFIX = "Baggregate: The radar "
  local CASES = {
    { "without a profession", PREFIX .. "needs Herbalism, Mining or Fishing.", loseSkills, fight, goToTown, takeAway },
    { "in a fight", PREFIX .. "opens after the fight.", fight, goToTown, takeAway },
    { "in a town", PREFIX .. "opens outside of towns, dungeons and battlegrounds.", goToTown, takeAway },
    { "in a dungeon", PREFIX .. "opens outside of towns, dungeons and battlegrounds.", goToDungeon },
    { "in a battleground", PREFIX .. "opens outside of towns, dungeons and battlegrounds.", goToBattleground },
    { "with another addon", PREFIX .. "waits. Another addon is using the minimap.", takeAway },
    { "without tracking", PREFIX .. "opens once Find Herbs, Find Minerals or Find Fish is on." },
    { "with tracking", nil, track, opens = true },
    { "as a ghost", nil, track, function(game) game.isDead = true end },
    { "in Edit Mode", nil, track, function(game) game.openEditMode() end },
    { "with a gamepad", PREFIX .. "doesn't work with the interface for gamepads.", fight, goToTown, takeAway,
      function(game) game.hasGamepad = true end },
  }
  for _, case in ipairs(CASES) do
    for name, press in pairs({
      key = function(game) game.pressKey() end, command = function(game) game.type("radar") end,
      ["command in capitals"] = function(game) game.type("RADAR") end,
    }) do
      name = name .. " " .. case[1]
      local game = login(newDisk())
      game.pass(6)
      for index = 3, #case do case[index](game) end
      press(game)
      expectEqual(name .. ", chat", table.concat(game.chat, "\n"), case[2] or "")
      expectEqual(name .. ", sound", table.concat(game.sounds, " "), "on")
      expectEqual(name .. ", the switch", game.ns.isRadarOn(), true)
      expectEqual(name .. ", is it open", isShown(game), case.opens or false)
      press(game)
      expectEqual(name .. ", off, chat", game.chat[case[2] and 2 or 1],
        not case.opens and "Baggregate: The radar is off." or nil)
      expectEqual(name .. ", off, sounds", table.concat(game.sounds, " "), "on off")
      expectEqual(name .. ", off, the switch", game.ns.isRadarOn(), false)
      expectEqual(name .. ", off, is it open", isShown(game), false)
      game.checkMistakes()
    end
  end
end

do -- In the two seconds after a fight it cannot open either.
  local game = openRadar()
  game.startFight()
  game.endFight()
  game.pressKey()
  game.pressKey()
  expectEqual("right after a fight", table.concat(game.chat, "\n"),
    "Baggregate: The radar is off.\nBaggregate: The radar opens after the fight.")
  game.pass(2.2)
  expectState("after a fight, by itself", game, "open")
  expectEqual("lines after it has opened", #game.chat, 2)
end

do -- An addon that does not let go of the map shows only when the radar takes it.
  local game = login(newDisk())
  game.pass(6)
  game.track(HERBS, true)
  game.hooks.SetPoint = function()
    game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, -5 } }, width = 300, height = 300 })
  end
  game.pressKey()
  expectEqual("an addon that does not let go", game.chat[1],
    "Baggregate: Another addon keeps the minimap. Type /reload to try again.")
end

-- After an error of ours the chat says so, also in a town, or it would promise that the radar opens outside. The switch
-- still works.
for _, isResting in ipairs({ false, true }) do
  local game = openRadar()
  rest(game, isResting)
  game.ns.getTrackedKinds = function() error("a planned error", 0) end
  game.track(HERBS, true)
  expectState("after an error", game, "closed")
  game.pressKey()
  game.pressKey()
  game.pass(3)
  expectState("the key after an error", game, "closed")
  expectEqual("lines after an error", table.concat(game.chat, "\n"),
    "Baggregate: The radar is off.\nBaggregate: The radar had an error. Type /reload to try again.")
  expectEqual("errors after an error", game.plannedErrors, 1)
end

do -- The other words of the command do what they did.
  local game = openRadar()
  local rowCount = 0
  game.ns.togglePriceRow = function() rowCount = rowCount + 1 end
  game.ns.getGoldStatus, game.ns.getXPStatus = function() return {} end, function() return {} end
  for _, text in ipairs({ "", "radars", "radar on" }) do game.type(text) end
  expectEqual("the price row", rowCount, 3)
  expectState("other words", game, "open")
end

-- A long play of everything in any order, also two things at once. The test keeps by itself what the player has and
-- whether the radar should be open. After each step the map belongs to our parts or is home, exactly as the player has
-- it, and never anything between. Only another addon that comes may see our parts for one more second.
do
  local seed = 11
  local function pick(count) -- the same numbers on every computer
    seed = (seed * 16807) % 2147483647
    return seed % count + 1
  end
  local homes = {} -- [what the player has] = what the map is like at home
  local function describeHome(own, addPins)
    local key = ("%d %d %d %d %s"):format(own.outside, own.inside, own.size, own.dots, tostring(own.isTurning))
    if not homes[key] then
      local game = login(newDisk(own), own)
      addPins(game)
      homes[key] = game.describeMap()
    end
    return homes[key]
  end
  -- turning: looks at a fight in which the setting is refused. owed: logouts at which it waits, left: those after which
  -- the game leaves it as it is
  local counts = { open = 0, closed = 0, foreign = 0, logins = 0, fights = 0, settled = 0, off = 0, turning = 0,
    owed = 0, left = 0, changes = 0, foundThen = 0 }
  local mateCounts = { works = 0, failed = 0, none = 0 } -- how GatherMate2 was while the radar was open
  local ZONES = { DUNGEON, RAID, BATTLEGROUND }

  for play = 1, 60 do
    local own = { outside = pick(6) - 1, inside = pick(6) - 1, size = 100, dots = 100, isTurning = pick(2) == 1,
      saved = {} }
    local disk = newDisk(own)
    local game = login(disk, own)
    -- Whether the game refuses the setting for turning in a fight that it tells of too late
    local refusesTurning = pick(2) == 1
    -- What the world around is like. found: what another addon has taken away, isLoading: during a loading screen
    local isInside, isResting, isDead, isEditing, hasGamepad, isTracking, zone, found, isLoading, isOn
    local sounds = 0 -- of the key, the command and the button. Nothing else may make one
    -- The pins of another addon, one with a button inside. All of them have the mouse while the map is home. They are
    -- shown and hidden all the time.
    local pins
    local isAway = false -- whether the third one and its button are on the world map
    local function addPins(all)
      pins = {}
      for index = 1, 3 do pins[index] = all.addPart("pin " .. index, { mouse = { "click", "motion" } }) end
      pins[4] = all.addPart("pin 4", { mouse = { "click" } }, pins[3])
    end
    addPins(game)
    local function takeOver() -- after a login
      addPins(game)
      isAway = false
      game.tellsZoomAtOnce, game.isResting, game.isDead, game.hasGamepad = pick(2) == 1, isResting, isDead, hasGamepad
      game.instance = zone
      game.stateOf(game.map.zoneText).isProtected = refusesTurning
      if isInside then game.goInside(true) end
      if isTracking then game.track(HERBS, true) end
      isEditing, isLoading = false, false
      if pick(2) == 1 then runMate(game, { { "herb", 60, 0 }, { "herb", 0, -90, true }, { "ore", -60, 0 } }) end
    end
    local function shouldBeOpen()
      return isOn and isTracking and not (isResting or isDead or isEditing or hasGamepad or zone or found or isLoading
        or game.isInFight) or false
    end

    -- The zoom of the other kind may wait for the next change. What is saved of zoom, turning and quest areas goes back
    -- 5 seconds after a login, which is always at 1000.
    local function checkHome(name)
      local ours = pins
      local wanted = describeHome(own, addPins)
      pins = ours
      local actual = game.describeMap():gsub("(pin %d [^\n]*) hidden", "%1 shown")
        :gsub("(pin 3 [^\n]*) in UIParent", "%1 in Minimap")
      local other = isInside and "%d outside" or "%d inside"
      if game.now < 1005.1 then other = "zoom.*" end
      actual, wanted = actual:gsub(other, "?"), wanted:gsub(other, "?")
      if game.isInFight and refusesTurning then -- known: then the small map turns until the end of the fight
        if actual ~= wanted then counts.turning = counts.turning + 1 end
        actual, wanted = actual:gsub("turning %d", "?"), wanted:gsub("turning %d", "?")
      end
      expectEqual(name, actual, wanted)
    end
    local function check(name)
      game.checkMistakes()
      expectEqual(name .. ", errors", game.plannedErrors, 0)
      if found then
        counts.foreign = counts.foreign + 1
      elseif isShown(game) then
        expectState(name, game, "open")
        counts.open = counts.open + 1
        local mateState = game.ns.getMateState() or "none"
        mateCounts[mateState] = mateCounts[mateState] + 1
      else
        checkHome(name)
        counts.closed = counts.closed + 1
      end
    end

    -- Logs out and in again. isInFight: whether the character is in a fight then
    local owns = {}
    local function relog(isInFight)
      expectEqual("sounds of the long play", #game.sounds, sounds)
      sounds = 0
      game.logout()
      if found then counts.foundThen = counts.foundThen + 1 end
      found = nil
      disk.leavesTurning = pick(2) == 1
      local isOwed = disk.settings.rotateMinimap == "1" and not own.isTurning
      if isOwed then counts.owed = counts.owed + 1 end
      if isOwed and disk.leavesTurning then counts.left = counts.left + 1 end
      if pick(3) == 1 then -- the other character. Each has its own zooms and its own layout in Edit Mode.
        owns[disk.character or "first"] = { own.outside, own.inside, own.size, own.dots }
        world.changeCharacter(disk, disk.character == "second" and "first" or "second")
        own.outside, own.inside, own.size, own.dots = unpack(owns[disk.character] or { 0, 0, 100, 100 })
        counts.changes = counts.changes + 1
      end
      if not disk.leavesTurning then
        -- Accepted: if the setting really waits, it also stops the map of a character whose layout turns it.
        own.isTurning = disk.layout.isTurning and not disk.saved.ownRotation
      end
      game = world.login(disk, { files = FILES, isInFight = isInFight })
      takeOver()
      game.pass(1)
      counts.logins = counts.logins + 1
    end

    local acts = {
      function()
        if isLoading then return end -- the player cannot click or press anything then
        isOn = not isOn
        local way = pick(4)
        if way == 1 then return game.ns.switchRadar(isOn) end
        sounds = sounds + 1
        if way == 2 then return game.pressKey() end
        local button = isShown(game) and findButton(game)
        if way == 3 and button then return button.scripts.OnClick(button, "LeftButton", false) end
        game.type("radar")
      end,
      function()
        if game.isInFight then return game.endFight() end
        -- The fight that takes the longest to put right: the setting is refused, and then comes a logout.
        local isWorst = refusesTurning and not found and isShown(game) and pick(2) == 1
        game.isInFight = isWorst or pick(2) == 1 -- the event comes before the game refuses anything, or after it
        game.startFight()
        counts.fights = counts.fights + 1
        if isWorst then relog(pick(2) == 1) end
      end,
      function()
        -- Until the map has told of the last step. If the radar opens or closes within the tenth of a second in which
        -- the character goes through the door, a zoom can end up on the wrong side of it, which is accepted.
        local isSteady = isShown(game) == shouldBeOpen()
        game.pass(0.1)
        isSteady = isSteady and isShown(game) == shouldBeOpen()
        isInside = not isInside
        game.goInside(isInside, isSteady and pick(2) == 1)
        -- While the setting for turning waits for the end of a fight, the look of each second brings the other zoom.
        game.pass(game.isInFight and refusesTurning and 1.2 or 0.2)
      end,
      function()
        isResting = not isResting
        game.isResting = isResting
        if pick(3) > 1 then game.fire("PLAYER_UPDATE_RESTING") end
      end,
      function()
        isDead = not isDead
        game.isDead = isDead
        local event = isDead and "PLAYER_DEAD" or pick(2) == 1 and "PLAYER_ALIVE" or "PLAYER_UNGHOST"
        if pick(3) > 1 then game.fire(event) end
      end,
      function()
        zone = not zone and ZONES[pick(#ZONES)] or nil
        game.instance = zone
        if pick(3) > 1 then game.fire("ZONE_CHANGED_NEW_AREA") end
      end,
      function()
        isLoading = not isLoading
        if isLoading then return game.fire("PLAYER_LEAVING_WORLD") end
        game.fire("PLAYER_ENTERING_WORLD", false, false)
      end,
      function()
        isTracking = not isTracking
        game.track(HERBS, isTracking)
      end,
      function()
        hasGamepad = not hasGamepad
        game.hasGamepad = hasGamepad
      end,
      function() game.fire(pick(2) == 1 and "UI_SCALE_CHANGED" or "DISPLAY_SIZE_CHANGED") end,
      function() -- Edit Mode, in which the player changes the look. It is only there outside a fight.
        if isEditing then
          isEditing = false
          return game.closeEditMode()
        end
        -- Nor do we play it in the first seconds after a login, when an old setting may still wait to go back.
        if game.isInFight or game.now < 1005.1 then return end
        isEditing = true
        game.openEditMode()
        if game.ns.readMap() ~= "home" then return end
        own.size, own.dots = 50 * pick(4), 50 * pick(4)
        game.useLayout({ size = own.size, dots = own.dots, isTurning = pick(2) == 1 })
        own.isTurning = game.getSetting("rotateMinimap") == "1" -- it writes only what has changed in the layout
      end,
      function() -- the player zooms, if the map is there
        if game.ns.readMap() ~= "home" or game.getSavedOfCharacter().ownMap then return end
        local zoom = pick(6) - 1
        game.zoom(zoom)
        own[isInside and "inside" or "outside"] = zoom
      end,
      function() -- another addon takes the map, and later puts it where it has found it
        if found then
          game.placeMap(found)
          found = nil
          game.pass(1.1)
        elseif not game.isInFight then
          found = takeAway(game)
        end
      end,
      function()
        if pick(3) == 1 then relog(game.isInFight) end
      end,
      function() game.pass(pick(30) / 10) end,
      function() game.pass(pick(5) / 10) end,
      function()
        local state = game.stateOf(pins[pick(4)])
        state.isShown = not state.isShown
        state.mouse.click, state.mouse.motion = true, state.label ~= "pin 4"
      end,
      function() -- a pin goes to the world map or comes back, with what hangs on it
        isAway = not isAway
        game.movePart(pins[3], isAway and game.uiParent or game.map.map)
      end,
      function() -- GatherMate2 fails, lacks something, answers something odd, or works again, or the zone is another
        local mate = game.mate
        mate.fails, mate.lacks, mate.answers = {}, {}, {}
        local way = pick(6)
        if way == 1 then mate.fails.GetNodesForZone = pick(2) == 1 or 1 end
        if way == 2 then mate.lacks.DecodeLoc = true end
        if way == 3 then mate.answers.GetNodesForZone = { {} } end
        if way == 4 then game.zoneMap = game.zoneMap == 7001 and 7002 or 7001 end
      end,
    }
    game.stateOf(game.map.zoneText).isProtected = refusesTurning
    for step = 1, 150 do
      local name = ("long play %d, step %d"):format(play, step)
      -- Most of what is on goes off again soon, or the radar would hardly ever be open.
      local obstacles = {}
      for index, isThere in pairs({ [2] = game.isInFight, [4] = isResting, [5] = isDead, [6] = zone ~= nil,
        [7] = isLoading, [8] = not isTracking, [9] = hasGamepad, [11] = isEditing, [13] = found ~= nil,
        [1] = not isOn }) do
        if isThere then table.insert(obstacles, index) end
      end
      table.sort(obstacles)
      if obstacles[1] and pick(3) > 1 then
        acts[obstacles[pick(#obstacles)]]()
      else
        acts[pick(#acts)]()
      end
      if pick(3) == 1 then
        check(name .. ", first half")
        acts[pick(#acts)]()
      end
      check(name)
      if pick(3) == 1 then
        game.pass(4.2) -- longer than every wait
        check(name .. ", later")
        expectEqual(name .. ", whether it is open", isShown(game), shouldBeOpen())
        for index, pin in ipairs(pins) do
          expectEqual(name .. ", the mouse of pin " .. index, game.stateOf(pin).mouse.click,
            not isShown(game) or isAway and index > 2)
        end
        counts.settled = counts.settled + 1
      end
      if not isOn and not found and not game.isInFight then
        game.pass(1.1)
        checkHome(name .. ", switched off")
        if game.now >= 1005.1 then
          expectEqual(name .. ", the setting that is owed", game.getSaved().ownRotation, nil)
        end
        counts.off = counts.off + 1
      end
    end
    expectEqual("sounds of the long play", #game.sounds, sounds)
  end
  assert(counts.open > 2000 and counts.closed > 2000 and counts.foreign > 200 and counts.logins > 50
    and counts.fights > 300 and counts.settled > 1500 and counts.off > 500 and counts.turning > 3 and counts.owed > 10
    and counts.left > 3 and counts.changes > 20 and counts.foundThen > 2,
    ("the long play has hardly played: open %d, closed %d, foreign %d, logins %d, fights %d, settled %d, off %d, "
      .. "turning %d, owed %d, left %d, changes %d, found then %d")
      :format(counts.open, counts.closed, counts.foreign, counts.logins,
      counts.fights, counts.settled, counts.off, counts.turning, counts.owed, counts.left,
      counts.changes, counts.foundThen))
  assert(mateCounts.works > 300 and mateCounts.failed > 50 and mateCounts.none > 300,
    ("the long play has hardly played GatherMate2: %d %d %d"):format(mateCounts.works, mateCounts.failed,
    mateCounts.none))
end

print("radar_test: ok")

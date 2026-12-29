-- Run from the repo root: luajit tests/radar_rules_test.lua
-- Loads RadarRules.lua with Gathering.lua the way the game does and checks which places get a ring on the radar, that
-- a ring stands where the game draws the dot, when the radar is open, and which note and which line of the chat
-- applies. Sizes and distances are written out here from the build-sheet.md of mark-gathering-nodes.

require("jit").off() -- the game has none, and times and memory are taken here

local ns = {}
for _, file in ipairs({ "Gathering.lua", "RadarRules.lua" }) do assert(loadfile(file))("Baggregate", ns) end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- Which places get a ring

local HERB, BOTH = { herb = true }, { herb = true, ore = true }
local LOTUS = 176589 -- a rare find

-- north, west: yards from the character, which stands at 1000, -2000 on continent 1
local X, Y = 1000, -2000
local function newPlace(name, north, west, number, kind, continent)
  return { name = name, x = X + north, y = Y + west, number = number or 1617, kind = kind or "herb",
    continent = continent or 1 }
end
-- A place of GatherMate2, whose numbers are its own. Here they are made up.
local function newMatePlace(name, north, west, isRare, kind, continent)
  return { name = name, x = X + north, y = Y + west, mateNumber = isRare and 9999 or 9001, isRare = isRare or nil,
    kind = kind or "herb", continent = continent or 1 }
end
local rings = {} -- one table for all of it, as the radar has it
local function choose(places, kinds, matePlaces)
  ns.chooseRings(places, matePlaces or {}, X, Y, 1, kinds or HERB, rings)
  local names = {}
  for index, place in ipairs(rings) do names[index] = place.name end
  return table.concat(names, " ")
end

for name, case in pairs({ -- the places, the rings, and what is tracked if it is not herbs
  ["no place"] = { {}, "" },
  ["14.9 yards"] = { { newPlace("a", 14.9, 0) }, "" },
  ["15 yards"] = { { newPlace("a", 15, 0) }, "a" },
  ["180 yards"] = { { newPlace("a", 0, -180) }, "a" },
  ["180.1 yards"] = { { newPlace("a", 0, -180.1) }, "" },
  ["180 yards across"] = { { newPlace("a", 108, 144), newPlace("b", 109, -144) }, "a" },
  ["another kind"] = { { newPlace("a", 50, 0, 1731, "ore"), newPlace("b", 0, 50), newPlace("c", 0, -50, 0, "pool") },
    "b" },
  ["only pools"] = { { newPlace("a", 50, 0), newPlace("b", 0, 50, 0, "pool") }, "b", { pool = true } },
  ["two kinds tracked"] = { { newPlace("a", 50, 0, 1731, "ore"), newPlace("b", 0, 40), newPlace("c", 0, -60) },
    "b a c", BOTH },
  ["two kinds tracked, at one spot"] = { { newPlace("a", 50, 0, 1731, "ore"), newPlace("b", 45, 0) }, "b", BOTH },
  ["nothing tracked"] = { { newPlace("a", 50, 0) }, "", {} },
  ["another continent"] = { { newPlace("a", 50, 0, nil, nil, 0) }, "" },
  ["two within 10 yards"] = { { newPlace("a", 60, 0), newPlace("b", 50, 0) }, "b" },
  ["two 10.1 yards apart"] = { { newPlace("a", 60.1, 0), newPlace("b", 50, 0) }, "b a" },
  ["two within 10 yards, a rare find further away"] = { { newPlace("a", 60, 0, LOTUS), newPlace("b", 50, 0) }, "a" },
  ["two within 10 yards, a rare find nearer"] = { { newPlace("a", 60, 0), newPlace("b", 50, 0, LOTUS) }, "b" },
  ["two rare finds within 10 yards"] = { { newPlace("a", 60, 0, LOTUS), newPlace("b", 50, 0, 175404) }, "b" },
  ["a rare find of another kind, which is not tracked"] = { { newPlace("a", 50, 0),
    newPlace("b", 55, 0, 175404, "ore") }, "a" },
  ["a rare find that is too near"] = { { newPlace("a", 14, 0, LOTUS), newPlace("b", 20, 0) }, "b" },
  ["three in a row, 8 yards apart"] = { { newPlace("a", 66, 0), newPlace("b", 58, 0), newPlace("c", 50, 0) }, "c a" },
  ["three in a row, the middle one rare"] = { { newPlace("a", 66, 0), newPlace("b", 58, 0, LOTUS),
    newPlace("c", 50, 0) }, "b" },
  ["three in a row, the last one rare"] = { { newPlace("a", 66, 0, LOTUS), newPlace("b", 58, 0),
    newPlace("c", 50, 0) }, "c a" },
}) do
  expectEqual(name, choose(case[1], case[3]), case[2])
end

-- With places of GatherMate2, whose names are capital letters here: first those of the player, then its own, the
-- nearest first. At one spot a rare find counts, then one of the player, then the nearer one.
for name, case in pairs({ -- the places of the player, those of GatherMate2, the rings, and what is tracked
  ["A place of GatherMate2"] = { {}, { newMatePlace("A", 60, 0) }, "A" },
  ["first all of the player"] = { { newPlace("a", 90, 0), newPlace("b", 0, 70) },
    { newMatePlace("A", -30, 0), newMatePlace("B", 0, -20) }, "b a B A" },
  ["Own place and one of GatherMate2"] = { { newPlace("a", 60, 0) }, { newMatePlace("A", 55, 0) }, "a" },
  ["10 yards apart"] = { { newPlace("a", 60, 0) }, { newMatePlace("A", 50, 0) }, "a" },
  ["10.1 yards apart"] = { { newPlace("a", 60.1, 0) }, { newMatePlace("A", 50, 0) }, "a A" },
  ["two of its places at one spot"] = { {}, { newMatePlace("A", 60, 0), newMatePlace("B", 55, 0) }, "B" },
  ["a rare one of it beside an ordinary one of it"] = { {}, { newMatePlace("A", 50, 0),
    newMatePlace("B", 55, 0, true) }, "B" },
  ["two rare ones of it at one spot"] = { {}, { newMatePlace("A", 60, 0, true), newMatePlace("B", 55, 0, true) }, "B" },
  ["Rare find of GatherMate2 beside an own place"] = { { newPlace("a", 60, 0) }, { newMatePlace("A", 65, 0, true) },
    "A" },
  ["it takes the turn of that place"] = { { newPlace("a", 60, 0), newPlace("b", 0, 80), newPlace("c", 0, -40) },
    { newMatePlace("A", 65, 0, true) }, "c A b" },
  ["two rare ones of it beside an own place"] = { { newPlace("a", 60, 0) }, { newMatePlace("A", 68, 0, true),
    newMatePlace("B", 53, 0, true) }, "B A" },
  ["a rare one of the player beside a rare one of it"] = { { newPlace("a", 60, 0, LOTUS) },
    { newMatePlace("A", 55, 0, true) }, "a" },
  ["a rare one of the player beside an ordinary one of it"] = { { newPlace("a", 60, 0, LOTUS) },
    { newMatePlace("A", 55, 0) }, "a" },
  -- a at 50, A at 58 and b at 66: A is beside both. b goes before A, and so a keeps its ring.
  ["a rare one of it between two of the player, one of them rare"] = { { newPlace("a", 50, 0),
    newPlace("b", 66, 0, LOTUS) }, { newMatePlace("A", 58, 0, true) }, "a b" },
  ["a rare one of it between two ordinary ones"] = { { newPlace("a", 50, 0), newPlace("b", 66, 0) },
    { newMatePlace("A", 58, 0, true) }, "A" },
  -- A takes the turn of a. b is beside B, but that is beside A, which is there already.
  ["a chain of two rare ones of it"] = { { newPlace("a", 50, 0), newPlace("b", 71, 0) },
    { newMatePlace("A", 55, 0, true), newMatePlace("B", 64, 0, true) }, "A b" },
  -- a loses to b, which has a rare find, and A is beside a: none of its places stands beside one of the player.
  ["one of it beside a place of the player without a ring"] = { { newPlace("a", 58, 0), newPlace("b", 66, 0, LOTUS) },
    { newMatePlace("A", 50, 0) }, "b" },
  ["another kind of it"] = { {}, { newMatePlace("A", 60, 0, nil, "ore"), newMatePlace("B", 0, 60, nil, "pool") }, "" },
  ["two kinds"] = { {}, { newMatePlace("A", 60, 0, nil, "ore"), newMatePlace("B", 0, 50) }, "B A", BOTH },
  ["a rare one of a kind that is not tracked"] = { { newPlace("a", 60, 0) }, { newMatePlace("A", 60, 0, true, "ore") },
    "a" },
  ["another continent"] = { {}, { newMatePlace("A", 60, 0, nil, nil, 0) }, "" },
  ["too near and too far"] = { {}, { newMatePlace("A", 14.9, 0), newMatePlace("B", 0, 180.1) }, "" },
}) do
  expectEqual("with GatherMate2: " .. name, choose(case[1], case[4], case[2]), case[3])
end

-- "Many own places": 39, 40, 41 and 45 of the player on a circle, one of GatherMate2 nearer, and one with a rare find
-- beside the nearest or the furthest of the player
for _, count in ipairs({ 39, 40, 41, 45 }) do
  local places = {}
  for index = 1, count do
    local angle = index * 2 * math.pi / count
    places[index] = newPlace(tostring(index), math.cos(angle) * (99 + index / 10), math.sin(angle) * (99 + index / 10))
  end
  local function beside(index) -- 5 yards further out
    local place = places[index]
    local north, west = place.x - X, place.y - Y
    local yards = math.sqrt(north ^ 2 + west ^ 2)
    return north * (1 + 5 / yards), west * (1 + 5 / yards)
  end
  local near = newMatePlace("N", 30, 0)
  local text = " " .. choose(places, nil, { near }) .. " "
  expectEqual(count .. " own places, rings", #rings, 40)
  expectEqual(count .. " own places, one of GatherMate2", text:find(" N ", 1, true) ~= nil, count == 39)
  local north, west = beside(1)
  text = " " .. choose(places, nil, { near, newMatePlace("R", north, west, true) }) .. " "
  expectEqual(count .. " own places, rings with a rare one", #rings, 40)
  expectEqual(count .. " own places, the rare one", text:find(" R 2 ", 1, true), 1)
  expectEqual(count .. " own places, the one beside it", text:find(" 1 ", 1, true), nil)
  north, west = beside(count)
  text = " " .. choose(places, nil, { newMatePlace("R", north, west, true) }) .. " "
  expectEqual(count .. " own places, a rare one beside the last", text:find(" R ", 1, true) ~= nil, count <= 40)
end

do -- 41 places: the furthest one goes, wherever it stands in the list, and also if it has a rare find
  for _, furthest in ipairs({ 1, 20, 41 }) do
    local places = {}
    for index = 1, 41 do
      local angle = index * 2 * math.pi / 41
      local yards = index == furthest and 100 or 99
      places[index] = newPlace(tostring(index), math.cos(angle) * yards, math.sin(angle) * yards,
        index == furthest and LOTUS or nil)
    end
    local text = " " .. choose(places) .. " "
    expectEqual("rings of 41 places", #rings, 40)
    expectEqual("the furthest of 41", text:find(" " .. furthest .. " ", 1, true), nil)
  end
end

do -- What was in the list before goes, and it is still the same table.
  local same = rings
  expectEqual("many", #rings, 40)
  expectEqual("then one", choose({ newPlace("a", 50, 0) }), "a")
  expectEqual("then one, the rest", next(rings, 1), nil)
  -- The game does not tell where the character is.
  ns.chooseRings({ newPlace("a", 50, 0) }, { newMatePlace("A", 0, 50) }, nil, nil, nil, HERB, rings)
  expectEqual("no place of the character", next(rings), nil)
  expectEqual("the same table", rings, same)
end

do -- Many random places: every rule, looked at from outside
  local seed = 5
  local function pick(count) -- the same numbers on every computer
    seed = (seed * 16807) % 2147483647
    return seed % count + 1
  end
  local function getYards(place, other)
    return math.sqrt((place.x - (other and other.x or X)) ^ 2 + (place.y - (other and other.y or Y)) ^ 2)
  end
  -- Which of two at one spot goes first: 3 for a rare find of the player, 2 for one of GatherMate2, 1 for an ordinary
  -- place of the player, 0 for one of GatherMate2
  local function getRank(place)
    if place.mateNumber then return place.isRare and 2 or 0 end
    return place.number == LOTUS and 3 or 1
  end
  local sums = { rings = 0, full = 0, rare = 0, mate = 0 }
  for run = 1, 600 do
    local places, matePlaces = {}, {}
    for index = 1, pick(run % 3 == 0 and 400 or 40) do
      places[index] = newPlace("p", pick(401) - 201, pick(401) - 201, pick(8) == 1 and LOTUS or 1617,
        pick(4) == 1 and "ore" or "herb", pick(6) == 1 and 0 or 1)
    end
    for index = 1, run % 2 * pick(run % 5 == 0 and 400 or 40) do -- in each second run
      matePlaces[index] = newMatePlace("P", pick(401) - 201, pick(401) - 201, pick(8) == 1, pick(4) == 1 and "ore" or
        "herb", pick(6) == 1 and 0 or 1)
    end
    choose(places, nil, matePlaces)
    for _, place in ipairs(matePlaces) do table.insert(places, place) end
    local hasRing, furthest = {}, 0
    for index, ring in ipairs(rings) do
      hasRing[ring] = true
      furthest = math.max(furthest, getYards(ring))
      for other = index + 1, #rings do assert(getYards(ring, rings[other]) > 10, "two rings at one spot") end
    end
    assert(#rings <= 40, "too many rings")
    for _, place in ipairs(places) do
      local yards, isRare = getYards(place), getRank(place) >= 2
      local mayHave = place.kind == "herb" and place.continent == 1 and yards >= 15 and yards <= 180
      if hasRing[place] then
        assert(mayHave, "a ring that may not be there")
        if isRare then sums.rare = sums.rare + 1 end
        if place.mateNumber then sums.mate = sums.mate + 1 end
        for _, other in ipairs(places) do -- nothing of a higher rank is at the same spot, unless that has lost too
          if hasRing[other] and other ~= place then assert(getYards(place, other) > 10) end
        end
      -- A ring of GatherMate2 can stand up to 10 yards further out than the place of the player whose turn it took.
      elseif mayHave
        and not (#rings == 40 and (place.mateNumber or yards >= furthest - (matePlaces[1] and 10 or 0))) then
        -- Something at the same spot has to go first: one of a higher rank, or else a ring of the same that is nearer.
        local hasReason = false
        for _, other in ipairs(places) do
          local isAtSpot = other.kind == "herb" and other.continent == 1 and getYards(other) >= 15
            and getYards(other) <= 180 and other ~= place and getYards(place, other) <= 10
          if isAtSpot then
            hasReason = hasReason or getRank(other) > getRank(place) or hasRing[other]
              and (getYards(other) <= yards or getRank(other) ~= getRank(place))
          end
        end
        assert(hasReason, "a place without a ring and without a reason")
      end
    end
    sums.rings, sums.full = sums.rings + #rings, sums.full + (#rings == 40 and 1 or 0)
  end
  assert(sums.rings > 6000 and sums.full > 60 and sums.rare > 600 and sums.mate > 1000,
    "the random places have hardly checked anything")
end

do -- Time and memory with 5,000 places, as many as can be in an area where the player gathers a lot, alone and with
  -- 3,000 of GatherMate2. Once more with few of the player around, so that its places have to be looked through.
  local places, matePlaces, few = {}, {}, { newPlace("a", 60, 0) }
  for index = 0, 4999 do
    places[index + 1] = newPlace("p", (index % 71 - 35) * 25, (math.floor(index / 71) - 35) * 25)
  end
  for index = 0, 2999 do
    matePlaces[index + 1] = newMatePlace("P", (index % 55 - 27) * 24 + 7, (math.floor(index / 55) - 27) * 24 + 7,
      index % 50 == 0)
  end
  for name, case in pairs({
    ["5,000 places"] = { places, {}, 2 }, ["5,000 places and 3,000 of GatherMate2"] = { places, matePlaces, 3 },
    ["1 place and 3,000 of GatherMate2"] = { few, matePlaces, 3 },
  }) do
    choose(case[1], nil, case[2])
    expectEqual("rings of " .. name, #rings, 40)
    local before = os.clock()
    for _ = 1, 100 do ns.chooseRings(case[1], case[2], X, Y, 1, HERB, rings) end
    local milliseconds = (os.clock() - before) * 10
    print(("%s: %.2f ms for the rings"):format(name, milliseconds))
    assert(milliseconds < case[3], "too slow")
  end

  collectgarbage()
  collectgarbage("stop")
  local memory = collectgarbage("count")
  local cosine, sine, sum = math.cos(1), math.sin(1), 0
  for frame = 1, 1000 do
    for _, place in ipairs(rings) do
      local right, up = ns.getRingSpot(place, X + frame / 100, Y, cosine, sine, 233.3)
      sum = sum + (right or 0) + (up or 0)
    end
  end
  for _ = 1, 10 do ns.chooseRings(places, matePlaces, X, Y, 1, HERB, rings) end
  expectEqual("memory that 1,000 frames leave behind", collectgarbage("count") - memory, 0)
  collectgarbage("restart")
end

-- Where a ring stands

local OUTSIDE, CAVE = 233.3, 150 -- yards from the middle of the map to its edge
local HALF = 280 -- units

local function expectNear(name, actual, expected)
  assert(actual and math.abs(actual - expected) < 1e-9, ("%s: expected %.3f, got %s"):format(name, expected,
    tostring(actual)))
end
local function getSpot(north, west, direction, radius)
  return ns.getRingSpot(newPlace("a", north, west), X, Y, math.cos(direction), math.sin(direction), radius)
end

-- Around the clock by words: looking in one direction, on which side is what lies in the other
local DIRECTIONS = { north = 0, west = math.pi / 2, south = math.pi, east = 3 * math.pi / 2 }
local YARDS = { north = { 100, 0 }, west = { 0, 100 }, south = { -100, 0 }, east = { 0, -100 } }
for looking, sides in pairs({
  north = { north = "up", east = "right", south = "down", west = "left" },
  east = { east = "up", south = "right", west = "down", north = "left" },
  south = { south = "up", west = "right", north = "down", east = "left" },
  west = { west = "up", north = "right", east = "down", south = "left" },
}) do
  for where, side in pairs(sides) do
    local right, up = getSpot(YARDS[where][1], YARDS[where][2], DIRECTIONS[looking], OUTSIDE)
    local units = 100 * HALF / OUTSIDE
    local expected = ({ up = { 0, units }, right = { units, 0 }, down = { 0, -units }, left = { -units, 0 } })[side]
    expectNear(("looking %s, a place in the %s, right"):format(looking, where), right, expected[1])
    expectNear(("looking %s, a place in the %s, up"):format(looking, where), up, expected[2])
  end
end
do -- 45 degrees: the north-west while looking north, and while looking there
  local right, up = getSpot(60, 60, 0, OUTSIDE)
  expectNear("north-west, right", right, -60 * HALF / OUTSIDE)
  expectNear("north-west, up", up, 60 * HALF / OUTSIDE)
  right, up = getSpot(60, 60, math.pi / 4, OUTSIDE)
  expectNear("looking north-west, right", right, 0)
  expectNear("looking north-west, up", up, math.sqrt(2) * 60 * HALF / OUTSIDE)
end
-- The dot of the game, worked out by the angle: it lies as many degrees to the left of up as its place lies against the
-- clock from where the character looks.
for direction = 0, 6.2, 0.31 do
  for angle = 0, 6.2, 0.47 do
    for _, yards in ipairs({ 15, 80, 149 }) do
      for _, radius in ipairs({ OUTSIDE, CAVE }) do
        local right, up = getSpot(yards * math.cos(angle), yards * math.sin(angle), direction, radius)
        local toLeft, units = angle - direction, yards / radius * HALF
        expectNear("the ring is where the dot is, right", right, -units * math.sin(toLeft))
        expectNear("the ring is where the dot is, up", up, units * math.cos(toLeft))
      end
    end
  end
end
do -- A map that does not turn has north above, wherever the character looks: that is direction 0.
  local right, up = getSpot(30, -70, 0, OUTSIDE)
  expectNear("not turning, right", right, 70 * HALF / OUTSIDE)
  expectNear("not turning, up", up, 30 * HALF / OUTSIDE)
end
-- In a cave the map shows less, and beyond its edge there is no ring.
for _, case in ipairs({ { 149.9, CAVE, true }, { 150, CAVE, true }, { 150.1, CAVE, false }, { 180, CAVE, false },
  { 180, OUTSIDE, true } }) do
  for direction = 0, 6, 1.5 do
    local right, up = getSpot(0, case[1], direction, case[2])
    expectEqual(case[1] .. " yards of " .. case[2], right ~= nil and up ~= nil, case[3])
  end
end
expectNear("at the edge", select(2, getSpot(150, 0, 0, CAVE)), HALF)
expectEqual("size of the map", ns.RADAR_SIZE, 560)

-- When it is open, with its note and its line

-- Facts of a radar that is open, with changes
local function newFacts(changes)
  local facts = {
    isOn = true, hasSkill = true, isTracking = true, isFighting = false, calmSeconds = nil, isResting = false,
    isOutside = true, isDead = false, isLoading = false, isEditing = false, hasGamepad = false, map = "home",
    isBroken = false, wasOpen = false, places = 41,
  }
  for name, value in pairs(changes) do facts[name] = value end
  return facts
end

for name, case in pairs({ -- each row of "When it is open" in the build sheet
  ["tracked, outside, no fight"] = { {}, true },
  ["while it is open already"] = { { map = "ours" }, true },
  ["switch off"] = { { isOn = false }, false },
  ["nothing tracked"] = { { isTracking = false }, false },
  ["no profession"] = { { hasSkill = false }, false },
  ["a fight"] = { { isFighting = true }, false },
  ["a fight, long after the one before"] = { { isFighting = true, calmSeconds = 600 }, false },
  ["right after a fight"] = { { calmSeconds = 0 }, false },
  ["1.9 seconds after a fight"] = { { calmSeconds = 1.9 }, false },
  ["2 seconds after a fight"] = { { calmSeconds = 2 }, true },
  ["resting"] = { { isResting = true }, false },
  ["a dungeon, a raid, a battleground, or a zone that the game does not tell"] = { { isOutside = false }, false },
  ["dead or a ghost"] = { { isDead = true }, false },
  ["a loading screen"] = { { isLoading = true }, false },
  ["Edit Mode"] = { { isEditing = true }, false },
  ["the interface for gamepads"] = { { hasGamepad = true }, false },
  ["another addon has the minimap"] = { { map = "foreign" }, false },
  ["another addon does not let go of the minimap"] = { { map = "denied" }, false },
  ["after an error"] = { { isBroken = true }, false },
}) do
  expectEqual("open: " .. name, ns.mayRadarOpen(newFacts(case[1])), case[2])
end

-- Checks an order of reasons: each one alone, and of each two that apply at once the first.
-- reasons: list of { word, facts }
local function expectOrder(name, get, reasons, base)
  for first, reason in ipairs(reasons) do
    for second = first, #reasons do
      local changes = {}
      for key, value in pairs(base) do changes[key] = value end
      for key, value in pairs(reasons[second][2]) do changes[key] = value end
      for key, value in pairs(reason[2]) do changes[key] = value end
      expectEqual(("%s, reasons %d and %d"):format(name, first, second), get(newFacts(changes)), reason[1])
    end
  end
end

local NO_SKILL, FOREIGN, NOT_TRACKING = { hasSkill = false }, { map = "foreign" }, { isTracking = false }
local BROKEN, GAMEPAD, DENIED = { isBroken = true }, { hasGamepad = true }, { map = "denied" }
expectOrder("note while on", ns.getRadarNote, {
  { "noSkill", NO_SKILL }, { "broken", BROKEN }, { "gamepad", GAMEPAD }, { "foreign", FOREIGN },
  { "notTracking", NOT_TRACKING }, { "noPlaces", { places = 0 } },
}, {})
expectOrder("note while off", ns.getRadarNote, {
  { "noSkill", NO_SKILL }, { "broken", BROKEN }, { "gamepad", GAMEPAD }, { "noPlaces", { places = 0 } },
}, { isOn = false, map = "foreign", isTracking = false })
expectOrder("note while on, not let go", ns.getRadarNote, {
  { "noSkill", NO_SKILL }, { "broken", BROKEN }, { "gamepad", GAMEPAD }, { "denied", DENIED },
  { "notTracking", NOT_TRACKING }, { "noPlaces", { places = 0 } },
}, {})
expectOrder("line, not let go", ns.getRadarLine, {
  { "broken", BROKEN }, { "noSkill", NO_SKILL }, { "gamepad", GAMEPAD }, { "fight", { isFighting = true } },
  { "inside", { isResting = true } }, { "denied", DENIED }, { "notTracking", NOT_TRACKING },
}, {})
expectEqual("note while off, not let go", ns.getRadarNote(newFacts({ isOn = false, map = "denied" })), "places")
expectEqual("note while on, with places", ns.getRadarNote(newFacts({})), "places")
expectEqual("note while off, with one place", ns.getRadarNote(newFacts({ isOn = false, places = 1 })), "places")
-- Whatever else keeps it closed has no note, so the number of places stands there.
local SILENT = { { isDead = true }, { isLoading = true }, { isEditing = true } }
for _, facts in ipairs({ { isFighting = true }, { calmSeconds = 1 }, { isResting = true }, { isOutside = false },
  unpack(SILENT) }) do
  expectEqual("note for " .. next(facts), ns.getRadarNote(newFacts(facts)), "places")
end

expectOrder("line after turning it on", ns.getRadarLine, {
  { "broken", BROKEN }, { "noSkill", NO_SKILL }, { "gamepad", GAMEPAD }, { "fight", { isFighting = true } },
  { "inside", { isResting = true } },
  { "foreign", FOREIGN }, { "notTracking", NOT_TRACKING },
}, {})
expectOrder("line after turning it on, 1.9 seconds after a fight and in a dungeon", ns.getRadarLine, {
  { "noSkill", NO_SKILL }, { "fight", { calmSeconds = 1.9 } }, { "inside", { isOutside = false } },
  { "foreign", FOREIGN }, { "notTracking", NOT_TRACKING },
}, {})
expectEqual("line, it opens at once", ns.getRadarLine(newFacts({ calmSeconds = 2 })), nil)
for _, facts in ipairs(SILENT) do
  expectEqual("line for " .. next(facts), ns.getRadarLine(newFacts(facts)), nil)
end
expectEqual("line after turning it off", ns.getRadarLine(newFacts({ isOn = false, wasOpen = true })), nil)
expectEqual("line after turning it off while closed", ns.getRadarLine(newFacts({ isOn = false })), "off")
expectEqual("line after turning it off in a fight", ns.getRadarLine(newFacts({ isOn = false, isFighting = true,
  hasSkill = false, isBroken = true, hasGamepad = true })), "off")

-- Whenever the line says nothing after turning it on, the radar opens, or it waits for something that has no text.
for bits = 0, 2 ^ 12 - 1 do
  local function has(bit) return math.floor(bits / 2 ^ bit) % 2 == 1 end
  local facts = newFacts({
    hasSkill = has(0), isTracking = has(1), isFighting = has(2), calmSeconds = has(3) and 1 or nil, isResting = has(4),
    isOutside = has(5), isDead = has(6), isLoading = has(7), isEditing = has(8), hasGamepad = has(9),
    isBroken = has(10), map = has(11) and "foreign" or "home",
  })
  local isSilent = facts.isDead or facts.isLoading or facts.isEditing
  expectEqual("open or a line, " .. bits, ns.mayRadarOpen(facts), ns.getRadarLine(facts) == nil and not isSilent)
end

print("radar_rules_test: ok")

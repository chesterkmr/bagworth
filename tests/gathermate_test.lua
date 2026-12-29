-- Run from the repo root: luajit tests/gathermate_test.lua
-- Checks GatherMate.lua: which places the addon GatherMate2 has for us, where they lie in the world, how seldom it is
-- asked, and above all that nothing which it does or lacks gets out of that file. With the world of tests/world.lua,
-- where every place of it is made up.

local jit = require("jit")
jit.off() -- the game has none, and times and memory are taken here
local world = dofile("tests/world.lua")
local HIDDEN, HIDDEN_NUMBER = world.HIDDEN, world.HIDDEN_NUMBER

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s:\nexpected %s\ngot %s"):format(name, tostring(expected), tostring(actual)))
end

local HOME, OTHER = 7001, 7002 -- two maps. The first is 3,000 yards high and 4,500 wide
local LEAF, OTHER_LEAF, STONE, FISH = 9001, 9002, 9101, 9201 -- made-up numbers of nodes

-- A login with GatherMate2 running. Its zones: three herbs, two veins and a school on the first map, one on the second
local function start()
  local game = world.login(world.newDisk())
  game.maps[HOME] = { 1, 2000, 1000, 3000, 4500 }
  game.maps[OTHER] = { 0, 500, 500, 1000, 1000 }
  game.zoneMap = HOME
  game.mate.zones = {
    [HOME] = {
      ["Herb Gathering"] = { { 0.1, 0.2, LEAF }, { 0.5, 0.5, OTHER_LEAF }, { 0.9, 0.1, LEAF } },
      Mining = { { 0.3, 0.3, STONE }, { 0.4, 0.8, 215 } }, Fishing = { { 0.6, 0.6, FISH } },
    },
    [OTHER] = { Mining = { { 0.25, 0.75, STONE } } },
  }
  game.mate.names = { Mageroyal = LEAF, ["Copper Vein"] = STONE }
  game.mate.run()
  return game
end

-- The places as a text, in an order of their own: kind, number, yards to the north and west, continent, and "*" for a
-- rare find
local function read(game)
  local lines = {}
  for _, place in ipairs(game.ns.getMatePlaces()) do
    table.insert(lines, ("%s %d %.1f %.1f %d%s"):format(place.kind, place.mateNumber, place.x, place.y, place.continent,
      place.isRare and "*" or ""))
  end
  table.sort(lines)
  return table.concat(lines, "\n")
end
-- Worked out by hand: 2000 less 3,000 times how far down, and 1000 less 4,500 times how far right
local ALL = table.concat({
  "herb 9001 1400.0 550.0 1", "herb 9001 1700.0 -3050.0 1", "herb 9002 500.0 -1250.0 1", "ore 215 -400.0 -800.0 1*",
  "ore 9101 1100.0 -350.0 1", "pool 9201 200.0 -1700.0 1",
}, "\n")

do -- It works.
  local game = start()
  expectEqual("the state", game.ns.getMateState(), "works")
  expectEqual("all places of the zone", read(game), ALL)
  expectEqual("the number of a herb", game.ns.getMateNumber("herb", "Mageroyal"), LEAF)
  expectEqual("the number of a vein", game.ns.getMateNumber("ore", "Copper Vein"), STONE)
  expectEqual("a name that it does not know", game.ns.getMateNumber("ore", "Star Lotus"), nil)
  expectEqual("a node without a name", game.ns.getMateNumber("ore", nil), nil)
  expectEqual("nothing is saved", next(game.getSaved().places or {}), nil)
  for field in pairs(game.getSaved()) do
    assert(not field:lower():find("mate"), "something of GatherMate2 is saved: " .. field)
  end
end

do -- Each corner of the map, and what lies beyond it. The lower right corner is wrong in the game on some maps.
  local game = start()
  game.mate.zones[HOME] = { Mining = { { 0, 0, 1 }, { 1, 0, 2 }, { 0, 1, 3 }, { 1, 1, 4 } } }
  expectEqual("the four corners", read(game),
    "ore 1 2000.0 1000.0 1\nore 2 2000.0 -3500.0 1\nore 3 -1000.0 1000.0 1\nore 4 -1000.0 -3500.0 1")
  for name, answer in pairs({
    ["left of the map"] = { -0.1, 0.5 }, ["right of it"] = { 1.1, 0.5 }, ["above it"] = { 0.5, -0.1 },
    ["below it"] = { 0.5, 1.1 }, ["no number at all"] = { 0 / 0, 0.5 }, infinite = { 0.5, math.huge },
  }) do
    game = start()
    game.mate.answers.DecodeLoc = answer
    expectEqual("places " .. name, read(game), "")
    expectEqual("places " .. name .. ", the state", game.ns.getMateState(), "works")
  end
end

do -- The four numbers with a rare find, each only for its own kind
  local game = start()
  local herbs, veins = {}, {}
  for index, number in ipairs({ 431, 215, 212, 4201, LEAF }) do
    herbs[index], veins[index] = { index / 10, 0.5, number }, { index / 10, 0.5, number }
  end
  game.mate.zones[HOME] = { ["Herb Gathering"] = herbs, Mining = veins, Fishing = { { 0.5, 0.5, 215 } } }
  local rare = {}
  for _, place in ipairs(game.ns.getMatePlaces()) do
    if place.isRare then table.insert(rare, place.kind .. " " .. place.mateNumber) end
  end
  table.sort(rare)
  expectEqual("rare finds", table.concat(rare, ", "), "herb 431, ore 212, ore 215, ore 4201")
end

do -- What the player has hidden in GatherMate2 is left out.
  local game = start()
  game.mate.hidden = { [LEAF] = true, [STONE] = true }
  expectEqual("hidden kinds", read(game),
    "herb 9002 500.0 -1250.0 1\nore 215 -400.0 -800.0 1*\npool 9201 200.0 -1700.0 1")
end

-- Not installed, switched off, and still loading: nothing of it is asked, and there is no state.
for name, change in pairs({
  ["not installed"] = function(mate) mate.isInstalled, mate.isLoaded = false, false end,
  ["switched off"] = function(mate) mate.isLoaded = false end,
  ["still loading"] = function(mate) mate.isLoaded, mate.isLoading = false, true end,
}) do
  local game = start()
  change(game.mate)
  expectEqual(name .. ", state", game.ns.getMateState(), nil)
  expectEqual(name .. ", places", read(game), "")
  expectEqual(name .. ", number", game.ns.getMateNumber("herb", "Mageroyal"), nil)
  expectEqual(name .. ", questions", next(game.mate.counts), nil)
  expectEqual(name .. ", questions about the map", game.cornerQuestions, 0)
  -- It has loaded after us.
  game.mate.run()
  expectEqual(name .. ", and then it runs", read(game), ALL)
end

-- How seldom it is asked: once for a zone, and again after a minute. What has not changed stays the same table.
do
  local game = start()
  local function countReadings()
    local count = (game.mate.counts.GetNodesForZone or 0) / 3 -- one question for each kind
    game.mate.counts = {}
    return count
  end
  for _ = 1, 100 do
    game.ns.getMatePlaces()
    game.ns.getMateState()
  end
  expectEqual("readings at one time", countReadings(), 1)
  local first = game.ns.getMatePlaces()
  game.pass(59)
  expectEqual("the list within a minute", game.ns.getMatePlaces(), first)
  expectEqual("readings within a minute", countReadings(), 0)
  table.insert(game.mate.zones[HOME].Fishing, { 0.7, 0.7, FISH })
  game.pass(1.1)
  local second = game.ns.getMatePlaces()
  expectEqual("readings after a minute", game.mate.counts.GetNodesForZone, 3)
  expectEqual("places whose spot was worked out anew", game.mate.counts.DecodeLoc, 1)
  countReadings()
  expectEqual("the new place", #second, 7)
  local kept = 0
  for _, place in ipairs(first) do
    for _, other in ipairs(second) do if place == other then kept = kept + 1 end end
  end
  expectEqual("places that are the same table", kept, 6)
  -- It has them in another order, and another node at one of the spots.
  local veins = game.mate.zones[HOME].Mining
  veins[1], veins[2] = veins[2], { veins[1][1], veins[1][2], 9102 }
  game.pass(60.1)
  game.ns.getMatePlaces()
  expectEqual("another order and another node", game.mate.counts.DecodeLoc, 1)
  assert(read(game):find("ore 9102 1100.0 -350.0 1", 1, true), "the other node is not there")
  veins[1], veins[2] = { 0.3, 0.3, STONE }, veins[1]
  -- One goes, and the player hides a kind.
  table.remove(game.mate.zones[HOME].Mining, 1)
  game.mate.hidden[OTHER_LEAF] = true
  game.pass(60.1)
  expectEqual("after some went", read(game), table.concat({ "herb 9001 1400.0 550.0 1", "herb 9001 1700.0 -3050.0 1",
    "ore 215 -400.0 -800.0 1*", "pool 9201 -100.0 -2150.0 1", "pool 9201 200.0 -1700.0 1" }, "\n"))
  countReadings()

  -- "Another zone": at once. Back and forth along the border reads each of the two once.
  game.zoneMap = OTHER
  expectEqual("another zone", read(game), "ore 9101 -250.0 250.0 0")
  expectEqual("readings in another zone", countReadings(), 1)
  for _ = 1, 10 do
    game.zoneMap = game.zoneMap == OTHER and HOME or OTHER
    game.pass(1)
    expectEqual("places along the border", #game.ns.getMatePlaces(), game.zoneMap == OTHER and 1 or 5)
  end
  expectEqual("readings along the border", countReadings(), 0)
  -- A zone of which it knows nothing, one without a place in the world, none at all, and back
  game.zoneMap = 7003
  game.maps[7003] = { 1, 0, 0, 100, 100 }
  expectEqual("a zone without places", read(game), "")
  expectEqual("a zone without places, state", game.ns.getMateState(), "works")
  game.zoneMap = HOME
  game.pass(60.1)
  game.mate.answers.GetNodesForZone = {}
  expectEqual("a version that answers nothing for a zone without places", read(game), "")
  expectEqual("a version that answers nothing, state", game.ns.getMateState(), "works")
  game.mate.answers.GetNodesForZone = nil
  game.pass(60.1)
  for name, map in pairs({ ["a map without a place in the world"] = 7004, ["no map"] = false }) do
    game.zoneMap = map or nil
    expectEqual(name, read(game), "")
    expectEqual(name .. ", state", game.ns.getMateState(), "works")
  end
  game.zoneMap = HIDDEN_NUMBER
  expectEqual("a hidden map", read(game), "")
  game.zoneMap = HOME
  expectEqual("back home", #game.ns.getMatePlaces(), 5)
end

do -- The two corners do not fit together, or one of them is no place.
  for name, answer in pairs({
    ["a hidden continent"] = { HIDDEN_NUMBER, { x = 1, y = 1 } }, ["no continent"] = { nil, { x = 1, y = 1 } },
    ["no spot"] = { 1, nil }, ["a hidden spot"] = { 1, HIDDEN }, ["a spot without a part"] = { 1, { x = 1 } },
    ["a hidden part of it"] = { 1, { x = HIDDEN_NUMBER, y = 1 } },
  }) do
    for _, isMiddle in ipairs({ false, true }) do
      local game = start()
      local ask = game.globals.C_Map.GetWorldPosFromMapPos
      game.globals.C_Map = { GetBestMapForUnit = function() return HOME end, GetWorldPosFromMapPos = function(map, spot)
        if (spot.x == 0.5) == isMiddle then return unpack(answer, 1, 2) end
        return ask(map, spot)
      end }
      expectEqual("corners with " .. name, read(game), "")
      expectEqual("corners with " .. name .. ", state", game.ns.getMateState(), "works")
    end
  end
end

-- "GatherMate2 can never break anything". Whatever fails: no places and no half list, the state says so, the next
-- reading tries again, and after five errors nobody asks any more.
for name, case in pairs({
  ["no global table"] = function(mate) mate.hasNoGlobal = true end,
  ["no function for the places"] = function(mate) mate.lacks.GetNodesForZone = true end,
  ["no function for a spot"] = function(mate) mate.lacks.DecodeLoc = true end,
  ["an error in the first function"] = function(mate) mate.fails.GetNodesForZone = true end,
  ["an error in the second"] = function(mate) mate.fails.DecodeLoc = true end,
  ["an error at the first place"] = function(mate) mate.fails.GetNodesForZone = 0 end,
  ["Half an answer"] = function(mate) mate.fails.GetNodesForZone = 2 end,
  ["a table in place of a function"] = function(mate) mate.answers.GetNodesForZone = { {} } end,
  ["a number in place of a function"] = function(mate) mate.answers.GetNodesForZone = { 5 } end,
  ["a hidden value in place of a function"] = function(mate) mate.answers.GetNodesForZone = { HIDDEN } end,
  ["no spot"] = function(mate) mate.answers.DecodeLoc = {} end,
  ["half a spot"] = function(mate) mate.answers.DecodeLoc = { 0.5 } end,
  ["a spot as a text"] = function(mate) mate.answers.DecodeLoc = { "0.5", "0.5" } end,
  ["a hidden spot"] = function(mate) mate.answers.DecodeLoc = { HIDDEN_NUMBER, HIDDEN_NUMBER } end,
  ["a kind as a text"] = function(mate) mate.zones[HOME].Mining[1][3] = "stone" end,
  ["an error about the corner"] = function(_, game) game.maps[HOME] = "error" end,
}) do
  local game = start()
  case(game.mate, game)
  expectEqual(name .. ", places", read(game), "")
  expectEqual(name .. ", state", game.ns.getMateState(), "failed")
  -- It is not asked again before the next reading, and works then if the reason is gone.
  local again = start()
  again.mate.fails.GetNodesForZone = 1
  again.ns.getMatePlaces()
  again.mate.fails, again.mate.counts = {}, {}
  again.pass(50)
  expectEqual(name .. ", asked again too early", again.ns.getMateState() .. tostring(next(again.mate.counts)),
    "failednil")
  again.pass(10.1)
  expectEqual(name .. ", works again", read(again), ALL)
  expectEqual(name .. ", works again, state", again.ns.getMateState(), "works")
  -- Five times, and then never again, also once the reason is gone
  for _ = 1, 4 do
    game.pass(60.1)
    expectEqual(name .. ", failed again", game.ns.getMateState(), "failed")
  end
  game.mate.counts, game.cornerQuestions = {}, 0
  game.mate.hasNoGlobal, game.mate.fails, game.mate.lacks, game.mate.answers = false, {}, {}, {}
  for _ = 1, 3 do
    game.pass(60.1)
    expectEqual(name .. ", after five errors", game.ns.getMateState() .. read(game), "failed")
    expectEqual(name .. ", after five errors, number", game.ns.getMateNumber("herb", "Mageroyal"), nil)
  end
  expectEqual(name .. ", questions after five errors", next(game.mate.counts), nil)
  expectEqual(name .. ", questions about the map after five errors", game.cornerQuestions, 0)
  expectEqual(name .. ", errors that the game has heard of", game.plannedErrors, 0)
end

do -- A zone that has worked and then fails has no places any more, and a change of zone tries again at once.
  local game = start()
  expectEqual("before it fails", read(game), ALL)
  game.mate.fails.GetNodesForZone = 3
  game.pass(60.1)
  expectEqual("then it fails", read(game), "")
  expectEqual("then it fails, state", game.ns.getMateState(), "failed")
  game.zoneMap = OTHER
  expectEqual("the other zone", read(game), "ore 9101 -250.0 250.0 0")
  expectEqual("the other zone, state", game.ns.getMateState(), "works")
end

do -- The number of a node: errors and odd answers. They count for the five as well.
  for name, change in pairs({
    ["an error"] = function(mate) mate.fails.GetIDForNode = true end,
    ["no such function"] = function(mate) mate.lacks.GetIDForNode = true end,
  }) do
    local game = start()
    change(game.mate)
    for _ = 1, 5 do expectEqual("number, " .. name, game.ns.getMateNumber("herb", "Mageroyal"), nil) end
    expectEqual("the places after five errors about a number", read(game), "")
    expectEqual("the state after five errors about a number", game.ns.getMateState(), "failed")
  end
  for name, answer in pairs({
    ["a text"] = "9001", ["a yes"] = true, ["a hidden number"] = HIDDEN_NUMBER, ["a table"] = {},
  }) do
    local game = start()
    game.mate.answers.GetIDForNode = { answer }
    expectEqual("number, " .. name, game.ns.getMateNumber("herb", "Mageroyal"), nil)
  end
end

do -- An error of the game about the map of the character
  local game = start()
  game.zoneMap = "error"
  expectEqual("the map raises an error", game.ns.getMateState(), "failed")
  expectEqual("the map raises an error, places", read(game), "")
  game.zoneMap = HOME
  expectEqual("the map is told again", read(game), ALL)
end

-- What a large zone costs: 3,000 places, 1,000 of each kind. On average, because the clock counts only whole
-- milliseconds here. The game's Lua is somewhat slower, and its tables are larger.
do
  local game = start()
  for _, kind in ipairs({ "Herb Gathering", "Mining", "Fishing" }) do
    local list = {}
    for index = 1, 1000 do list[index] = { index * 7 % 1000 / 1000, index * 13 % 997 / 997, LEAF + index % 40 } end
    game.mate.zones[HOME][kind], game.mate.zones[OTHER][kind] = list, list
  end
  local function measure(prepare)
    local RUNS, time, made = 60, 0, 0
    for _ = 1, RUNS do
      prepare()
      collectgarbage("collect")
      collectgarbage("stop")
      local before, from = collectgarbage("count"), os.clock()
      local count = #game.ns.getMatePlaces()
      time, made = time + (os.clock() - from) * 1000, collectgarbage("count") - before
      collectgarbage("restart")
      expectEqual("places of a large zone", count, 3000)
    end
    return time / RUNS, made
  end
  local maps = { HOME, OTHER, 7005 }
  game.maps[7005], game.mate.zones[7005] = game.maps[HOME], game.mate.zones[HOME]
  local turn = 0
  local newTime, newMemory = measure(function() -- three zones in turn, so that none of them is known any more
    turn = turn % 3 + 1
    game.zoneMap = maps[turn]
  end)
  local againTime, againMemory = measure(function() game.pass(60.1) end)
  local heldTime, heldMemory = measure(function() end)
  assert(newTime < 10, ("a new zone takes %.1f ms"):format(newTime))
  assert(againTime < 10 and againMemory < newMemory / 5, ("the same zone after a minute: %.1f ms, %.0f KB"):format(
    againTime, againMemory))
  expectEqual("what asking within the minute leaves behind", heldMemory, 0)
  assert(heldTime < 0.1, ("asking within the minute takes %.2f ms"):format(heldTime))
  print(("3,000 places: %.1f ms and %.0f KB for a new zone, %.1f ms and %.0f KB a minute later"):format(newTime,
    newMemory, againTime, againMemory))
end

print("gathermate_test: ok")

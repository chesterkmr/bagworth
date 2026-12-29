-- Run from the repo root: luajit tests/places_test.lua
-- Loads the files for the full beam with the world of tests/world.lua, gathers herbs and ore and fishes, and checks
-- which places Nodes.lua saves in BaggregateDB.places. Both switches are off in all of it. What counts as one place,
-- the limit and most of the damage are in tests/gathering_test.lua. Also what Nodes.lua tells the radar: place and
-- direction of the character, the list of places, what is tracked, and the professions.

local world = dofile("tests/world.lua")
local measureMemory = dofile("tests/own_frames.lua").measureMemory
local HIDDEN, HIDDEN_NUMBER = world.HIDDEN, world.HIDDEN_NUMBER

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local HERB, ORE = 2366, 2575 -- spells
local PEACEBLOOM, SILVERLEAF = 1617, 1618 -- objects
local COPPER, CHEST = 1731, 2843
local LEAF, FISH, KELP = 2447, 6358, 3820 -- items: a Peacebloom, an Oily Blackmouth and a Stranglekelp
local POLE, HAMMER = 6256, 2361
local SCHOOL = "Oily Blackmouth School"
local BOBBER = "GameObject-0-6783-1-5-35591-00004BA25E"

local function nameObject(number) return ("GameObject-0-6783-1-5-%d-00004D2F6B"):format(number) end
local WOLF = "Creature-0-6783-1-5-299-00004D2F6B"

local function login(disk, character)
  local game = world.login(disk or world.newDisk(), character)
  game.pass(1)
  return game
end
-- The saved texts, "none" if there is no list. The character stands at -6846.1, -4874.3 at first.
local function readPlaces(game)
  local saved = game.getSaved().places
  return saved and table.concat(saved, "; ") or "none"
end
local function move(game, yards) game.position.x = game.position.x + yards end
-- Gathers as the game was recorded: the spell, seconds later the loot, and LOOT_READY twice
local function gather(game, spell, name, number)
  game.cast(spell, name)
  game.pass(3.2)
  game.loot({ LEAF }, nameObject(number), false, true)
end

-- Places come from own gathering

do -- Switches off
  local game = login()
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  expectEqual("a herb", readPlaces(game), "herb,1617,1,-6846.1,-4874.3,Peacebloom")
  move(game, 50)
  gather(game, ORE, "Copper Vein", COPPER)
  expectEqual("a herb and a vein", readPlaces(game),
    "herb,1617,1,-6846.1,-4874.3,Peacebloom; ore,1731,1,-6796.1,-4874.3,Copper Vein")
  expectEqual("no switch is on", game.getSaved().nearBeam, nil)
  expectEqual("no setting of the game is written", #game.writes, 0)
  expectEqual("nothing is drawn", #game.listSeen(), 0)
end

do -- Another character, on another day, also one that gathers nothing itself
  local disk = world.newDisk()
  local game = login(disk)
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  game.logout()
  for _, skills in ipairs({ { 182 }, {} }) do
    game = login(disk, { skills = skills })
    expectEqual("another character", readPlaces(game), "herb,1617,1,-6846.1,-4874.3,Peacebloom")
    game.logout()
  end
  game = login(disk)
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  expectEqual("the same herb on another day", readPlaces(game), "herb,1617,1,-6846.1,-4874.3,Peacebloom")
end

-- Every spell of the client for it, and names of every language. A comma is no trouble.
for spell, kind in pairs({ [2366] = "herb", [2368] = "herb", [3570] = "herb", [11993] = "herb", [1312650] = "herb",
  [2575] = "ore", [2576] = "ore", [3564] = "ore", [10248] = "ore", [1264639] = "ore" }) do
  for _, name in ipairs({ "Königsblut", "宁神花", "Мироцвет", "Vein, old" }) do
    local game = login()
    gather(game, spell, name, 7)
    expectEqual("spell " .. spell, readPlaces(game), kind .. ",7,1,-6846.1,-4874.3," .. name)
  end
end

-- Whatever is not gathered. Each gets a game in which nothing is saved yet, and must leave it like that.
local NOTHING = {
  ["interrupted, then a chest without a spell"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.interrupt()
    game.loot({ LEAF }, nameObject(CHEST))
  end,
  ["failed, then a chest without a spell"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.fail()
    game.loot({ LEAF }, nameObject(CHEST), false, true)
  end,
  ["another spell, then its loot"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.cast(3365, "Battered Chest")
    game.loot({ LEAF }, nameObject(CHEST))
  end,
  ["a spell without a target, then loot"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.cast(1784, nil)
    game.loot({ LEAF }, nameObject(CHEST))
  end,
  ["skinning"] = function(game)
    game.cast(8613, "Young Wolf")
    game.loot({ 2934 }, WOLF, false, true)
  end,
  ["a corpse beside a herb"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.interrupt()
    game.loot({ 2934 }, WOLF, false, true)
  end,
  ["herbs out of a corpse"] = function(game)
    game.cast(1235236, "Withered Protector")
    game.loot({ LEAF }, WOLF, false, true)
  end,
  ["ore out of a corpse"] = function(game)
    game.cast(1235230, "War Golem")
    game.loot({ 2770 }, WOLF, false, true)
  end,
  ["a corpse with the spell for herbs"] = function(game)
    game.cast(HERB, "Withered Protector")
    game.loot({ LEAF }, WOLF, false, true)
  end,
  ["only begun"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.pass(20)
  end,
  ["loot after more than 10 seconds"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.pass(10.2)
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["loot without a spell"] = function(game) game.loot({ LEAF }, nameObject(PEACEBLOOM)) end,
  ["a hidden name"] = function(game) gather(game, HERB, HIDDEN, PEACEBLOOM) end,
  ["no name"] = function(game) gather(game, HERB, nil, PEACEBLOOM) end,
  ["an empty name"] = function(game) gather(game, HERB, "", PEACEBLOOM) end,
  ["a hidden spell"] = function(game) gather(game, HIDDEN_NUMBER, "Peacebloom", PEACEBLOOM) end,
  ["a hidden spell while gathering"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.cast(HIDDEN_NUMBER, HIDDEN)
    game.loot({ LEAF }, nameObject(CHEST))
  end,
  ["no position"] = function(game)
    game.position = nil
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
  end,
  ["a zone without a name"] = function(game)
    game.zone = ""
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
  end,
  ["a hidden zone"] = function(game)
    game.zone = HIDDEN
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
  end,
}
for name, instance in pairs({ ["a dungeon"] = { "Dire Maul", "party" }, ["a raid"] = { "Zul'Gurub", "raid" },
  ["a battleground"] = { "Alterac Valley", "pvp" } }) do
  -- UnitPosition has nothing there. Should that change, the kind of the place still says no.
  for _, hasPosition in ipairs({ false, true }) do
    NOTHING[name .. (hasPosition and " with a position" or "")] = function(game)
      game.instance = instance
      if hasPosition then game.globals.UnitPosition = function() return 1, 2, 0, 429 end end
      gather(game, HERB, "Gromsblood", 142145)
    end
  end
end
for name, act in pairs(NOTHING) do
  for _, isFighting in ipairs({ false, true }) do
    local game = login()
    if isFighting then game.startFight() end
    act(game)
    expectEqual(name, readPlaces(game), "none")
    expectEqual(name .. ", blocked", game.blocked, 0)
    -- And the next herb in the open world counts again.
    game.instance, game.zone, game.position = nil, "The Barrens", { x = 5, y = 6, continent = 0 }
    game.globals.UnitPosition = function() return 5, 6, 0, 0 end
    gather(game, HERB, "Silverleaf", SILVERLEAF)
    expectEqual(name .. ", the next herb", readPlaces(game), "herb,1618,0,5.0,6.0,Silverleaf")
  end
end

-- What does not keep a herb from being remembered
local PLACE = "herb,1617,1,-6846.1,-4874.3,Peacebloom"
for name, act in pairs({
  ["a fight"] = function(game)
    game.startFight()
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
  end,
  ["loot just in time"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.pass(9.9)
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["a second click while gathering"] = function(game) -- which the game refuses, and the first one goes on
    game.cast(HERB, "Peacebloom")
    game.refuse(HERB, "Peacebloom")
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["another herb clicked while gathering"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.pass(1)
    game.refuse(HERB, "Silverleaf")
    game.pass(2)
    game.loot({ LEAF }, nameObject(PEACEBLOOM), false, true)
  end,
  ["other keys pressed while gathering"] = function(game)
    game.cast(HERB, "Peacebloom")
    for _ = 1, 20 do
      game.refuse(78, "Young Wolf")
      game.refuse(HIDDEN_NUMBER, HIDDEN)
      game.refuseUnsent(78)
      game.refuseUnsent(HERB, true)
      game.pass(0.2)
    end
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["a key pressed after the first event without a source"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.loot({}, nil)
    game.refuse(78)
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["two refused in the wrong order"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.fire("UNIT_SPELLCAST_SENT", "player", nil, "Cast-a", 78)
    game.fire("UNIT_SPELLCAST_SENT", "player", "Silverleaf", "Cast-b", HERB)
    game.fire("UNIT_SPELLCAST_FAILED_QUIET", "player", "Cast-a", 78)
    game.fire("UNIT_SPELLCAST_FAILED", "player", "Cast-b", HERB)
    game.fire("UNIT_SPELLCAST_FAILED_QUIET", "player", "Cast-b", HERB)
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["spells of others while gathering"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.castByOther()
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["the second event of a corpse looted right before"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.loot({ 2934 }, WOLF)
    game.loot({ LEAF }, nameObject(PEACEBLOOM), false, true)
  end,
  ["the first event has no source"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.loot({ LEAF }, nil)
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
    game.loot({ LEAF }, nameObject(CHEST)) -- nothing waits for this one
  end,
  ["the first event has no items"] = function(game)
    game.cast(HERB, "Peacebloom")
    game.loot({}, nil)
    game.loot({ LEAF }, nameObject(PEACEBLOOM))
  end,
  ["a chest right after it"] = function(game)
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
    move(game, 50)
    game.loot({ LEAF }, nameObject(CHEST), false, true)
  end,
}) do
  local game = login()
  act(game)
  expectEqual(name, readPlaces(game), PLACE)
end

-- The number of the object is hidden or missing: the place is there without it.
for name, source in pairs({ ["a hidden source"] = HIDDEN, ["no source"] = false }) do
  local game = login()
  game.startFight()
  game.cast(HERB, "Peacebloom")
  game.loot({ LEAF }, source or nil, false, true)
  expectEqual(name, readPlaces(game), "herb,0,1,-6846.1,-4874.3,Peacebloom")
  game.endFight()
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  expectEqual(name .. ", and then with one", readPlaces(game), PLACE)
  game.cast(HERB, "Peacebloom")
  game.loot({ LEAF }, source or nil)
  expectEqual(name .. ", and once more", readPlaces(game), PLACE)
end

do -- One spot is one place: a vein is mined four times until it is gone, and two herbs stand close together.
  local game = login()
  for _ = 1, 4 do gather(game, ORE, "Copper Vein", COPPER) end
  expectEqual("four hits", readPlaces(game), "ore,1731,1,-6846.1,-4874.3,Copper Vein")
  move(game, 100)
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  move(game, 5)
  gather(game, HERB, "Silverleaf", SILVERLEAF)
  expectEqual("two herbs close together", #game.getSaved().places, 3)
end

-- Fishing pools are remembered where the player stood

-- A cast with the line in the water until something bites. items: of the catch
local function fish(game, items, spell)
  game.startLine(spell)
  game.pass(12)
  game.endLine()
  game.loot(items or { FISH }, BOBBER, true)
end
local function startFishing()
  local game = login()
  game.mainHand = POLE
  return game
end
local POOL = "pool,0,1,-6846.1,-4874.3," .. SCHOOL

for name, case in pairs({ -- what the player does, and what is saved then
  ["a pool"] = { function(game)
    game.point(SCHOOL)
    fish(game)
  end, POOL },
  ["a pool, LOOT_READY twice, and several catches"] = { function(game)
    game.point(SCHOOL)
    for _ = 1, 3 do fish(game) end
    game.startLine()
    game.endLine()
    game.loot({ KELP }, BOBBER, true, true)
  end, POOL },
  ["the mouse goes on to the water"] = { function(game)
    game.point(SCHOOL)
    game.point(nil)
    fish(game)
  end, POOL },
  ["something typical beside something else"] = { function(game)
    game.point(SCHOOL)
    fish(game, { "coins", HIDDEN, 6361, KELP })
  end, POOL },
  ["another pole and another rank"] = { function(game)
    game.mainHand = 6365
    game.point(SCHOOL)
    fish(game, { FISH }, 18248)
  end, POOL },
  ["the first casts miss it"] = { function(game)
    game.point(SCHOOL)
    fish(game, { 6361 })
    fish(game, { 6303 })
    fish(game)
  end, POOL },
  ["the bobber under the mouse, after the pool"] = { function(game)
    game.point(SCHOOL)
    game.startLine()
    game.point("Fishing Bobber")
    game.pass(29.9)
    game.point("Fishing Bobber")
    game.endLine()
    game.pass(1.8)
    game.point("Fishing Bobber")
    game.loot({ FISH }, BOBBER, true)
  end, POOL },
  ["somebody under the mouse, after the pool"] = { function(game)
    game.point(SCHOOL)
    game.point("Innkeeper Grosk", 2)
    game.point(HIDDEN, 2)
    game.point(HIDDEN, HIDDEN_NUMBER)
    game.point(HIDDEN)
    game.point("")
    fish(game)
  end, POOL },
  ["a fight"] = { function(game)
    game.startFight()
    game.point(SCHOOL)
    game.castByOther()
    fish(game)
  end, POOL },
  ["another long spell of the player, a hidden one"] = { function(game)
    game.startLine(HIDDEN_NUMBER)
    game.point(SCHOOL)
    game.endLine()
    fish(game)
  end, POOL },
  ["10 yards further on"] = { function(game)
    game.point(SCHOOL)
    move(game, 9.9)
    fish(game)
  end, "pool,0,1,-6836.2,-4874.3," .. SCHOOL }, -- where the player stood
  ["pointed at 120 seconds ago"] = { function(game)
    game.point(SCHOOL)
    game.pass(107.8)
    fish(game)
  end, POOL },
  ["pointed at 121 seconds ago"] = { function(game)
    game.point(SCHOOL)
    game.pass(109)
    fish(game)
    fish(game)
  end, "none" },
  ["pointed at 11 yards from here"] = { function(game)
    game.point(SCHOOL)
    move(game, 11)
    fish(game)
  end, "none" },
  ["pointed at on another continent"] = { function(game)
    game.point(SCHOOL)
    game.position.continent = 0
    fish(game)
  end, "none" },
  ["open water"] = { function(game)
    fish(game)
    fish(game, { KELP })
  end, "none" },
  ["only the bobber"] = { function(game)
    for _ = 1, 3 do
      game.startLine()
      game.point("Fishing Bobber")
      game.pass(12)
      game.endLine()
      game.loot({ FISH }, BOBBER, true)
      game.point(nil)
    end
  end, "none" },
  ["the bobber while it still floats"] = { function(game)
    game.startLine()
    game.pass(5)
    game.endLine()
    game.pass(1.9)
    game.point("Fishing Bobber")
    fish(game)
  end, "none" },
  ["a pool pointed at after the line is in"] = { function(game)
    game.startLine()
    game.pass(5)
    game.endLine()
    game.pass(2.1)
    game.point(SCHOOL)
    fish(game)
  end, POOL },
  ["the end of the line never came, such as at a loading screen"] = { function(game)
    game.startLine()
    game.pass(32.1)
    game.point(SCHOOL)
    fish(game)
  end, POOL },
  ["nothing typical"] = { function(game)
    game.point(SCHOOL)
    fish(game, { 6361, 6303, "coins", HIDDEN })
    fish(game, {})
  end, "none" },
  ["no catch but a chest with kelp"] = { function(game)
    game.point(SCHOOL)
    game.loot({ KELP }, nameObject(CHEST))
  end, "none" },
  ["without a pole"] = { function(game)
    game.mainHand = nil
    game.point(SCHOOL)
    game.mainHand = POLE
    fish(game)
  end, "none" },
  ["with a hammer"] = { function(game)
    game.mainHand = HAMMER
    game.point(SCHOOL)
    fish(game)
  end, "none" },
  ["a pool in a raid"] = { function(game)
    game.instance = { "Zul'Gurub", "raid" }
    game.point("Muddy Churning Waters")
    fish(game)
  end, "none" },
  ["pointed at in a raid, caught outside"] = { function(game)
    game.instance = { "Zul'Gurub", "raid" }
    game.point("Muddy Churning Waters")
    game.instance = nil
    fish(game)
  end, "none" },
  ["a herb while fishing"] = { function(game)
    game.point(SCHOOL)
    fish(game)
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
  end, POOL .. "; " .. PLACE },
  ["fishing after a herb that was not picked"] = { function(game)
    game.cast(HERB, "Peacebloom")
    game.interrupt()
    fish(game)
  end, "none" },
}) do
  local game = startFishing()
  case[1](game)
  expectEqual(name, readPlaces(game), case[2])
end

-- What the radar asks for

do -- Place and direction, as the game tells them, and nothing where it does not. A hidden value counts as none.
  local game = login()
  local ns = game.ns
  local function readPosition()
    local x, y, continent = ns.getPosition()
    return x and ("%g %g %d"):format(x, y, continent) or "none"
  end
  expectEqual("place", readPosition(), "-6846.1 -4874.3 1")
  game.position = { x = 0, y = 0, continent = 0 }
  expectEqual("place in the middle", readPosition(), "0 0 0")
  for _, part in ipairs({ "x", "y", "continent" }) do
    game.position = { x = 1, y = 2, continent = 1 }
    game.position[part] = HIDDEN_NUMBER
    expectEqual("place, hidden: " .. part, readPosition(), "none")
    expectEqual("values, hidden: " .. part, select("#", ns.getPosition()), 0)
    gather(game, HERB, "Peacebloom", PEACEBLOOM)
    expectEqual("a herb at a hidden place", readPlaces(game), "none")
  end
  game.position = nil
  expectEqual("no place", readPosition(), "none")
  game.position = { x = 1, y = 2, continent = 1 }
  game.instance = { "Dire Maul", "party" }
  expectEqual("place in a dungeon", readPosition(), "none")

  for _, direction in ipairs({ 0, 1.66, 6.2 }) do
    game.direction = direction
    expectEqual("direction", ns.getDirection(), direction)
  end
  game.direction = nil
  expectEqual("no direction", ns.getDirection(), nil)
  game.direction = HIDDEN_NUMBER
  expectEqual("a hidden direction", ns.getDirection(), nil)
end

do -- The list of places, with its length, also after a login
  local disk = world.newDisk()
  local game = login(disk)
  expectEqual("no places", #game.ns.getPlaces(), 0)
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  move(game, 50)
  gather(game, ORE, "Copper Vein", COPPER)
  expectEqual("two places", #game.ns.getPlaces(), 2)
  game.logout()
  game = login(disk)
  local last = game.ns.getPlaces()[2]
  expectEqual("two places after a login", #game.ns.getPlaces(), 2)
  expectEqual("the last one", ("%s %d %d %g %g %s"):format(last.kind, last.number, last.continent, last.x, last.y,
    last.name), "ore 1731 1 -6796.1 -4874.3 Copper Vein")
end

do -- Where something was taken lately, for five minutes and with nothing of it saved
  local game = login()
  local function readTaken()
    local texts = {}
    for index, spot in ipairs(game.ns.getTakenSpots()) do
      texts[index] = ("%s %d %.1f %.1f"):format(spot.kind, spot.continent, spot.x, spot.y)
    end
    return table.concat(texts, "; ")
  end
  expectEqual("nothing taken", readTaken(), "")
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  expectEqual("a herb was taken", readTaken(), "herb 1 -6846.1 -4874.3")
  move(game, 50)
  game.pass(200)
  gather(game, ORE, "Copper Vein", COPPER)
  expectEqual("a herb and a vein were taken", readTaken(), "herb 1 -6846.1 -4874.3; ore 1 -6796.1 -4874.3")
  game.pass(96)
  expectEqual("almost five minutes after the herb", readTaken(), "herb 1 -6846.1 -4874.3; ore 1 -6796.1 -4874.3")
  game.pass(1)
  expectEqual("five minutes after the herb", readTaken(), "ore 1 -6796.1 -4874.3")
  expectEqual("nothing more is saved than the places", readPlaces(game),
    "herb,1617,1,-6846.1,-4874.3,Peacebloom; ore,1731,1,-6796.1,-4874.3,Copper Vein")
end

do -- What is tracked: both ranks of each spell, two at once, and nothing of what else the game can mark
  local game = login()
  local function readTracking()
    local kinds, first = game.ns.getTrackedKinds()
    local words = {}
    for kind, isTracked in pairs(kinds) do
      assert(isTracked == true)
      table.insert(words, kind)
    end
    table.sort(words)
    return table.concat(words, " ") .. "; " .. tostring(first)
  end
  expectEqual("nothing tracked", readTracking(), "; nil")
  for spell, kind in pairs({ [2383] = "herb", [8387] = "herb", [2580] = "ore", [8388] = "ore", [43308] = "pool" }) do
    game.track(spell, true)
    expectEqual("tracked: " .. spell, readTracking(), kind .. "; " .. kind)
    game.track(spell, false)
    expectEqual("not any more: " .. spell, readTracking(), "; nil")
  end
  game.track("Mailbox", true)
  game.track(5225, true)
  expectEqual("only other things tracked", readTracking(), "; nil")
  game.track(8388, true)
  game.track(8387, true)
  expectEqual("two tracked at once", readTracking(), "herb ore; herb") -- the first in the game's own list
end

-- The professions, each by both of its numbers. Fishing is one of them for the radar.
for _, case in ipairs({
  { {}, false, "" }, { {}, 356, "pool" }, { {}, 2943, "pool" }, { { 182 }, false, "herb" },
  { { 2944 }, 356, "herb pool" }, { { 186, 182 }, false, "herb ore" }, { { 2946, 393 }, 2943, "ore pool" },
  { { 393 }, false, "" },
}) do
  local game = login(nil, { skills = case[1] })
  game.fishing = case[2]
  local words = {}
  for kind in pairs(game.ns.getGatherSkills()) do table.insert(words, kind) end
  table.sort(words)
  expectEqual("professions " .. table.concat(case[1], ", ") .. ", " .. tostring(case[2]), table.concat(words, " "),
    case[3])
end

-- It costs next to nothing: while nothing is gathered the game is asked for the thing in the hand and no more.
do
  local game = login()
  local asked = {}
  for _, name in ipairs({ "UnitPosition", "GetInstanceInfo", "GetRealZoneText", "GetLootSourceInfo", "GetLootSlotLink",
    "GetNumLootItems", "IsFishingLoot", "GetInventoryItemID", "UnitGUID", "GetProfessions", "GetPlayerFacing" }) do
    local ask = game.globals[name]
    game.globals[name] = function(...)
      asked[name] = (asked[name] or 0) + 1
      return ask(...)
    end
  end
  game.mainHand = HAMMER
  local frames = #game.created
  for _ = 1, 100 do
    game.cast(78, "Young Wolf")
    game.refuse(78)
    game.refuseUnsent(78)
    game.castByOther()
    game.loot({ 2934 }, WOLF, false, true)
    game.point("Young Wolf", 2)
    game.point(nil)
  end
  expectEqual("asked for the hand", asked.GetInventoryItemID, 200)
  asked.GetInventoryItemID = nil
  expectEqual("asked for anything else", next(asked), nil)
  expectEqual("new frames", #game.created, frames)
  expectEqual("saved", readPlaces(game), "none")
end

do -- The spells of a fight leave nothing behind, also after a herb whose loot never came.
  local game = login()
  local function cast(count)
    for _ = 1, count do
      game.now = game.now + 1
      game.fire("UNIT_SPELLCAST_SENT", "player", "Young Wolf", "Cast-a", 78)
    end
  end
  cast(1)
  expectEqual("memory for 1,000 spells", measureMemory(function() cast(1000) end), 0)
  local kept = measureMemory(function()
    game.cast(HERB, "Peacebloom")
    cast(20000)
    collectgarbage("collect")
  end)
  assert(kept < 20, "what 20,000 spells after a herb leave behind: " .. kept .. " KB")
end

-- What is saved is damaged: neither an error at the login, nor anything else of the saved table lost.
for name, places in pairs({
  ["a number"] = 5, ["a text"] = PLACE, ["true"] = true, ["false"] = false, ["an empty list"] = {},
  ["nonsense"] = { 1, false, {}, "x", "herb,1617,1" }, ["holes"] = { [3] = "x", [7] = 7 },
}) do
  local disk = world.newDisk()
  disk.saved = { places = places, history = { { coins = 5 } }, textSize = "large", radar = true }
  local game = login(disk)
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  expectEqual(name, readPlaces(game), PLACE)
  local saved = game.getSaved()
  expectEqual(name .. ", the rest", saved.history[1].coins .. saved.textSize .. tostring(saved.radar), "5largetrue")
end
do
  local disk = world.newDisk()
  disk.saved = { places = { PLACE, "herb,1617,1,x,y,Peacebloom", "ore,1731,0,1.0,2.0,Copper Vein", 5 } }
  local game = login(disk)
  expectEqual("one of them is damaged", readPlaces(game), PLACE .. "; ore,1731,0,1.0,2.0,Copper Vein")
  game.logout()
  expectEqual("the others after one more login", readPlaces(login(disk)), PLACE .. "; ore,1731,0,1.0,2.0,Copper Vein")
end

-- A full list over a login: the one that was not gathered for the longest time goes.
do
  local disk = world.newDisk()
  disk.saved = { places = {} }
  for index = 1, 5000 do
    disk.saved.places[index] = ("herb,1618,0,%d.0,0.0,Silverleaf"):format(index * 11)
  end
  local game = login(disk)
  gather(game, HERB, "Peacebloom", PEACEBLOOM)
  local places = game.getSaved().places
  expectEqual("a full list", #places, 5000)
  expectEqual("a full list, the new one", places[5000], PLACE)
  expectEqual("a full list, the oldest one went", places[1], "herb,1618,0,22.0,0.0,Silverleaf")
end
do -- A list that is too long, from whatever: only the last 5,000 stay, and the next login finds them.
  local disk = world.newDisk()
  disk.saved = { places = {} }
  for index = 1, 5300 do
    disk.saved.places[index] = index % 53 == 0 and "damaged"
      or ("herb,1618,0,%d.0,0.0,Silverleaf"):format(index * 11)
  end
  local game = login(disk)
  local places = game.getSaved().places
  expectEqual("too many places", #places, 5000)
  expectEqual("too many places, the list to search", #game.ns.getPlaces(), 5000)
  expectEqual("too many places, the last one", places[5000], "herb,1618,0,58289.0,0.0,Silverleaf")
  expectEqual("too many places, the first one", places[1], "herb,1618,0,2244.0,0.0,Silverleaf")
  expectEqual("too many places, the first one to search", game.ns.getPlaces()[1].x, 2244)
  game.logout()
  expectEqual("too many places, after one more login", #login(disk).getSaved().places, 5000)
end

-- A long play of everything at once, with fights, hidden values, logins and damage. After each herb the list says what
-- it has to say, no two of its places are one spot, and every text can be read.
do
  local seed = 11
  local function pick(count) -- the same numbers on every computer
    seed = (seed * 16807) % 2147483647
    return seed % count + 1
  end
  local NODES = {
    { HERB, "Peacebloom", PEACEBLOOM, "herb" }, { 2368, "Silverleaf", SILVERLEAF, "herb" },
    { ORE, "Copper Vein", COPPER, "ore" }, { 2576, "Vein, old", 1732, "ore" },
  }
  local disk = world.newDisk()
  local game = login(disk)
  local gathered, pools, logins = 0, 0, 0
  local function check()
    local places = game.getSaved().places or {}
    for index, text in ipairs(places) do
      local kind, continent, x, y, name = text:match("^(%a+),%d+,(%d+),(%-?%d+%.%d),(%-?%d+%.%d),(.+)$")
      assert(kind, "a text that nobody can read: " .. text)
      assert(name ~= "Fishing Bobber", "a bobber counts as a pool")
      for other = index + 1, #places do
        local otherKind, otherContinent, otherX, otherY, otherName =
          places[other]:match("^(%a+),%d+,(%d+),(%-?%d+%.%d),(%-?%d+%.%d),(.+)$")
        assert(kind ~= otherKind or name ~= otherName or continent ~= otherContinent
          or (x - otherX) ^ 2 + (y - otherY) ^ 2 > 100, "two places at one spot: " .. text .. " and " .. places[other])
      end
    end
    return places[#places]
  end
  local acts = {
    function() move(game, pick(41) - 21) end,
    function() game.position.y = game.position.y + pick(41) - 21 end,
    function() game.position.continent = pick(2) - 1 end,
    function() if game.isInFight then game.endFight() else game.startFight() end end,
    function() game.instance = pick(4) == 1 and { "Dire Maul", "party" } or nil end,
    function() game.castByOther() end,
    function() game.refuse(pick(2) == 1 and HERB or HIDDEN_NUMBER) end,
    function() game.refuseUnsent(pick(2) == 1 and HERB or HIDDEN_NUMBER, pick(2) == 1) end,
    function() game.mainHand = ({ POLE, HAMMER, POLE })[pick(3)] end,
    function() game.point(({ SCHOOL, HIDDEN, "Firefin Snapper School" })[pick(3)], pick(3) == 1 and 2 or 4) end,
    function() game.pass(pick(30)) end,
    function()
      local node = NODES[pick(#NODES)]
      game.cast(node[1], pick(8) == 1 and HIDDEN or node[2])
      if pick(3) == 1 then game.interrupt() end
      game.loot({ LEAF }, ({ WOLF, HIDDEN })[pick(6)], false, pick(2) == 1)
    end,
    function()
      local node = NODES[pick(#NODES)]
      game.cast(node[1], node[2])
      for _ = 1, pick(4) - 1 do -- keys and clicks that come too early
        local other = NODES[pick(#NODES)]
        game.pass(pick(10) / 10)
        game.refuse(({ other[1], 78, HIDDEN_NUMBER })[pick(3)], ({ other[2], HIDDEN })[pick(3)])
        if pick(3) == 1 then game.refuseUnsent(node[1], pick(2) == 1) end
      end
      game.loot({ LEAF }, nameObject(node[3]), false, true)
      if game.instance then return end
      gathered = gathered + 1
      local text = check()
      local spot = (",%d,%.1f,%.1f,"):format(game.position.continent, game.position.x, game.position.y)
      expectEqual("long play, the last one", text, node[4] .. "," .. node[3] .. spot .. node[2])
    end,
    function()
      if pick(2) == 1 then game.point(SCHOOL) end
      game.startLine()
      game.point("Fishing Bobber")
      game.pass(pick(30))
      game.endLine()
      local before = readPlaces(game)
      game.loot({ ({ FISH, 6361, HIDDEN })[pick(3)] }, BOBBER, true)
      if readPlaces(game) ~= before then pools = pools + 1 end
    end,
    function()
      if pick(20) > 1 then return end
      local before = readPlaces(game)
      local position = game.position
      game.logout()
      if disk.saved.places then table.insert(disk.saved.places, pick(#disk.saved.places + 1), "x") end
      game = login(disk)
      game.position = position
      expectEqual("long play, after a login", readPlaces(game), before)
      logins = logins + 1
    end,
  }
  for _ = 1, 6000 do
    acts[pick(#acts)]()
  end
  check()
  assert(gathered > 200 and pools > 10 and logins > 10,
    ("the long play has hardly played anything: %d, %d, %d"):format(gathered, pools, logins))
end

print("places_test: ok")

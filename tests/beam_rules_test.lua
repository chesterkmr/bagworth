-- Run from the repo root: luajit tests/beam_rules_test.lua
-- Loads BeamRules.lua the way the game does and checks what the beam says about the skill, how a color that is too dark
-- is made lighter, which arrow helps to find the node, and to which place it points. Limits, words and colors are
-- written out here from the build-sheet.md of add-skill-to-beam.

local ns = {}
for _, file in ipairs({ "Gathering.lua", "RadarRules.lua", "BeamRules.lua" }) do
  assert(loadfile(file))("Baggregate", ns)
end

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local COLORS = { ["1 0.5 0.25"] = "orange", ["1 1 0"] = "yellow", ["0.25 0.75 0.25"] = "green" }

-- Returns the line, with "too hard" or the color of the small arrow behind it, nil for nothing
local function judge(kind, needed, rank, most, bonus)
  local line, isTooHard, color = ns.judgeSkill(kind, needed, {
    name = kind == "herb" and "Herbalism" or "Mining", rank = rank, total = rank + (bonus or 0),
    isAtMaximum = rank >= (most or 300),
  })
  expectEqual("too hard is a yes or a no", type(isTooHard), "boolean")
  assert(not (isTooHard and color), "an arrow at what is too hard")
  if isTooHard then return line .. ", too hard" end
  return line .. (color and ", " .. COLORS[("%g %g %g"):format(color.r, color.g, color.b)] or "")
end

-- Each limit one below it, at it and one above it. The needed skill is 50, and all below it is too hard.
for kind, case in pairs({
  herb = { name = "Herbalism", { 49, "too hard" }, { 50, "orange" }, { 51, "orange" }, { 74, "orange" },
    { 75, "yellow" }, { 76, "yellow" }, { 99, "yellow" }, { 100, "yellow" }, { 114, "yellow" }, { 115, "green" },
    { 116, "green" }, { 149, "green" }, { 150 }, { 151 }, { 299 } },
  ore = { name = "Mining", { 49, "too hard" }, { 50, "orange" }, { 51, "orange" }, { 74, "orange" }, { 75, "yellow" },
    { 76, "yellow" }, { 99, "yellow" }, { 100, "green" }, { 101, "green" }, { 149, "green" }, { 150 }, { 151 },
    { 299 } },
}) do
  for _, step in ipairs(case) do
    local rank, word = step[1], step[2]
    -- With a bonus of 5, 0 and -5. What can be gathered goes by the sum, and the color by the skill alone.
    for _, bonus in ipairs({ 0, 5, -5 }) do
      local total, expected = rank + bonus, word
      if total < 50 then
        expected = "too hard"
      elseif word == "too hard" then
        expected = "orange" -- only the bonus makes it possible
      end
      local line = total < 50 and ("Needs %s 50, you have %d"):format(case.name, total)
        or ("%s %d, needs 50"):format(case.name, total)
      expectEqual(("%s, skill %d, bonus %d"):format(kind, rank, bonus), judge(kind, 50, rank, nil, bonus),
        line .. (expected and ", " .. expected or ""))
    end
  end
end

-- At the present maximum there is no point, whatever the color would be, and one below it there is.
for _, most in ipairs({ 75, 150, 225, 300 }) do
  for _, kind in ipairs({ "herb", "ore" }) do
    local word = kind == "herb" and "Herbalism" or "Mining"
    for _, needed in ipairs({ most, most - 30, most - 70 }) do
      expectEqual(("%s %d of %d, needs %d"):format(kind, most, most, needed), judge(kind, needed, most, most),
        ("%s %d, needs %d"):format(word, most, needed))
    end
    expectEqual(("%s one below %d"):format(kind, most), judge(kind, most - 10, most - 1, most),
      ("%s %d, needs %d, orange"):format(word, most - 1, most - 10))
    expectEqual(("%s at %d and too low"):format(kind, most), judge(kind, most + 1, most, most),
      ("Needs %s %d, you have %d, too hard"):format(word, most + 1, most))
  end
end

-- One of the two is not known
local SKILL = { name = "Mining", rank = 43, total = 43, isAtMaximum = false }
expectEqual("needed skill not known", ns.judgeSkill("ore", nil, SKILL), nil)
expectEqual("own skill not known", ns.judgeSkill("ore", 1, nil), nil)
expectEqual("neither known", ns.judgeSkill("ore", nil, nil), nil)
expectEqual("the name of the skill in another language", ns.judgeSkill("herb", 70,
  { name = "Kräuterkunde", rank = 65, total = 66, isAtMaximum = false }), "Needs Kräuterkunde 70, you have 66")

-- The colors. brightness = 0.21 red + 0.72 green + 0.07 blue, and none has less than 0.45.

local function getBrightness(red, green, blue) return 0.21 * red + 0.72 * green + 0.07 * blue end

for name, color in pairs({
  Gold = { 1, 0.82, 0 }, ["Sky blue"] = { 0x4f / 255, 0xd0 / 255, 1 }, Green = { 0x5c / 255, 1, 0x5c / 255 },
  Violet = { 0xc7 / 255, 0x9b / 255, 1 }, Pink = { 1, 0x8a / 255, 0xd8 / 255 },
}) do
  local red, green, blue, isNearGray = ns.fitColor(unpack(color))
  assert(red == color[1] and green == color[2] and blue == color[3], name .. " is changed")
  expectEqual(name .. " is close to gray", isNearGray, false)
end
for name, case in pairs({
  black = { 0, 0, 0, isNearGray = true }, ["dark blue"] = { 0.08, 0.12, 0.63, isNearGray = false },
  ["dark red"] = { 0.5, 0, 0, isNearGray = false }, ["dark gray"] = { 0.3, 0.3, 0.3, isNearGray = true },
  ["pure blue"] = { 0, 0, 1, isNearGray = false },
}) do
  local red, green, blue, isNearGray = ns.fitColor(unpack(case))
  assert(math.abs(getBrightness(red, green, blue) - 0.45) < 1e-9, name .. " has another brightness than 0.45")
  assert(red >= case[1] and green >= case[2] and blue >= case[3] and math.max(red, green, blue) <= 1,
    name .. " got darker, or more than white")
  expectEqual(name .. " is close to gray", isNearGray, case.isNearGray)
  -- The kind of color stays: its largest part is still the largest.
  if case[1] > case[3] then assert(red > blue) elseif case[3] > case[1] then assert(blue > red) end
end
expectEqual("black turns into", ("%.2f %.2f %.2f"):format(ns.fitColor(0, 0, 0)), "0.45 0.45 0.45")
expectEqual("white stays", table.concat({ ns.fitColor(1, 1, 1) }, " ", 1, 3), "1 1 1")
for _, case in ipairs({ -- the largest part less the smallest: 0.2 is a color, and less than that is close to gray
  { 0.7, 0.7, 0.7, true }, { 0.75, 0.8, 0.9, true }, { 1, 0.81, 0.81, true }, { 1, 0.79, 0.79, false },
  { 0.5, 0.75, 0.75, false },
}) do
  local _, _, _, isNearGray = ns.fitColor(case[1], case[2], case[3])
  expectEqual(("%g %g %g is close to gray"):format(unpack(case)), isNearGray, case[4])
end
-- At the limit nothing changes, and just below it hardly anything
local GRAY = { ns.fitColor(0.45, 0.45, 0.45) }
expectEqual("0.45 stays", GRAY[1] .. " " .. GRAY[2] .. " " .. GRAY[3], "0.45 0.45 0.45")

-- The arrow: every case of every fact with every other. It lasts for ten seconds, and a place counts from 8 yards on.

for _, seconds in ipairs({ 0, 5, 9.9, 10, 10.1 }) do
  for _, yards in ipairs({ -1, 0, 7.9, 8, 20 }) do -- -1 for none
    for _, isBehind in ipairs({ false, true }) do
      for _, isTooHard in ipairs({ false, true }) do
        for _, isGathering in ipairs({ false, true }) do
          local facts = { seconds = seconds, yards = yards >= 0 and yards or nil, isBehind = isBehind,
            isTooHard = isTooHard, isGathering = isGathering }
          local expected
          if seconds < 10 and not isTooHard and not isGathering then
            expected = yards >= 8 and "place" or isBehind and "behind" or nil
          end
          expectEqual(("%g seconds, %g yards, behind %s, too hard %s, gathering %s"):format(seconds, yards,
            tostring(isBehind), tostring(isTooHard), tostring(isGathering)), ns.chooseArrow(facts), expected)
        end
      end
    end
  end
end

-- The one spot. Each place is { name, number, yards to the north, yards to the west, kind, continent }, the last two
-- "ore" and 1 if left out. The character stands at 1000, 2000 on continent 1, and the beam is on a Copper Vein 1731.
-- expected: the number of the place in the list, nil for none

local function newPlace(values)
  return { name = values[1], number = values[2], x = 1000 + values[3], y = 2000 + values[4], kind = values[5] or "ore",
    continent = values[6] or 1 }
end
local C = "Copper Vein"
local function near(...) return { C, 1731, ... } end
for name, case in pairs({
  ["no place"] = { {}, nil },
  ["one place"] = { { near(13, 0) }, 1 },
  ["one that is far away"] = { { near(60, 0) }, nil },
  ["20 yards away"] = { { near(-20, 0) }, 1 }, ["20.1 yards away"] = { { near(-20.1, 0) }, nil },
  ["20 yards away, sideways"] = { { near(12, 16) }, 1 },
  ["10 yards from each other"] = { { near(5, 0), near(15, 0) }, 2 }, -- the one that was saved last
  ["10.1 yards from each other"] = { { near(5, 0), near(15.1, 0) }, nil },
  ["Two places, 14 yards apart"] = { { near(7, 7), near(-7, 7) }, nil },
  ["three places at one spot"] = { { near(10, 0), near(12, 0), near(11, 3) }, 3 },
  ["three places, two at one spot"] = { { near(10, 0), near(12, 0), near(-8, 0) }, nil },
  ["a row of three that are 8 yards apart"] = { { near(-8, 0), near(0, 0), near(8, 0) }, nil },
  ["the same row, its middle first"] = { { near(0, 0), near(-8, 0), near(8, 0) }, nil },
  ["the same row, its middle last"] = { { near(-8, 0), near(8, 0), near(0, 0) }, nil },
  ["the same name with another number"] = { { { C, 2055, 13, 0 } }, 1 },
  ["the same number with another name"] = { { { "Kupfervorkommen", 1731, 13, 0 } }, 1 },
  ["the same name, whose number was hidden"] = { { { C, 0, 13, 0 } }, 1 },
  ["another name and another number"] = { { { "Tin Vein", 1732, 13, 0 } }, nil },
  ["another name, whose number was hidden"] = { { { "Tin Vein", 0, 13, 0 } }, nil },
  ["another vein beside it"] = { { near(13, 0), { "Tin Vein", 1732, -5, 0 } }, 1 },
  ["another kind with the same name and number"] = { { near(13, 0, "herb") }, nil },
  ["another continent"] = { { near(13, 0, "ore", 0) }, nil },
  ["another continent beside it"] = { { near(-13, 0, "ore", 0), near(13, 0) }, 2 },
}) do
  local places = {}
  for index, values in ipairs(case[1]) do places[index] = newPlace(values) end
  local node = { kind = "ore", number = 1731, name = C }
  local spot = ns.findSpot(places, {}, {}, node, 1000, 2000, 1)
  expectEqual("the spot, " .. name, spot, case[2] and places[case[2]] or nil)
  expectEqual("the spot once more, " .. name, ns.findSpot(places, {}, {}, node, 1000, 2000, 1), spot)
end
do -- Hidden from us: the name of the node, or where the character is. And a second list, which counts after the first
  local place, nameless = newPlace(near(13, 0)), { kind = "ore", number = 1731 }
  expectEqual("the name of the node is hidden", ns.findSpot({ place }, {}, {}, nameless, 1000, 2000, 1), place)
  local mine, other = newPlace(near(13, 0)), { kind = "ore", mateNumber = 201, continent = 1, x = 1012, y = 2001 }
  local node = { kind = "ore", number = 1731, name = C, mateNumber = 201 }
  expectEqual("only a place of the second list", ns.findSpot({}, { other }, {}, node, 1000, 2000, 1), other)
  expectEqual("the own one counts", ns.findSpot({ mine }, { other }, {}, node, 1000, 2000, 1), mine)
  other.x = 990
  expectEqual("one of each at two spots", ns.findSpot({ mine }, { other }, {}, node, 1000, 2000, 1), nil)
  node.mateNumber = 202
  expectEqual("another node of the second list", ns.findSpot({ mine }, { other }, {}, node, 1000, 2000, 1), mine)

  -- What the player has taken lately: nothing within 10 yards of it counts, in neither list.
  node.mateNumber = 201
  local function find(taken) return ns.findSpot({ mine }, { other }, { taken }, node, 1000, 2000, 1) end
  local function newTaken(north, kind, continent)
    return { kind = kind or "ore", continent = continent or 1, x = 1000 + north, y = 2000 }
  end
  expectEqual("the own place was taken", find(newTaken(23)), other)
  expectEqual("one 10.1 yards beside it was taken", find(newTaken(23.1)), nil)
  expectEqual("the one of the second list was taken", find(newTaken(-10)), mine)
  expectEqual("a herb was taken there", find(newTaken(23, "herb")), nil)
  expectEqual("one on another continent was taken", find(newTaken(23, "ore", 0)), nil)
  expectEqual("both were taken", ns.findSpot({ mine }, { other }, { newTaken(-10), newTaken(13) }, node, 1000, 2000, 1),
    nil)
end

-- The way there, for each direction in which the character looks. Up is where it looks, and north is 0.
do
  local PLACES = { north = { 13, 0 }, east = { 0, -13 }, south = { -13, 0 }, west = { 0, 13 } }
  local LOOKS = { north = 0, west = math.pi / 2, south = math.pi, east = 3 * math.pi / 2 } -- against the clock
  local ANGLES = { -- of the arrow, in degrees: 0 right, 90 up
    north = { north = 90, east = 0, south = 270, west = 180 }, east = { north = 180, east = 90, south = 0, west = 270 },
    south = { north = 270, east = 180, south = 90, west = 0 }, west = { north = 0, east = 270, south = 180, west = 90 },
  }
  for look, direction in pairs(LOOKS) do
    for side, offset in pairs(PLACES) do
      local place = { x = 1000 + offset[1], y = 2000 + offset[2] }
      local yards, angle = ns.getWay(place, 1000, 2000, direction)
      local name = ("a place in the %s, looking %s"):format(side, look)
      expectEqual(name .. ", yards", ("%.6f"):format(yards), "13.000000")
      local wanted = math.rad(ANGLES[look][side])
      assert(math.abs(math.cos(angle) - math.cos(wanted)) + math.abs(math.sin(angle) - math.sin(wanted)) < 1e-9,
        ("%s: %.1f degrees"):format(name, math.deg(angle)))
    end
  end
  -- The same way as on the radar, for places and directions all around
  for step = 0, 71 do
    local place = { x = 1000 + 17 * math.cos(step), y = 2000 + 17 * math.sin(step) }
    local direction = step * 0.37
    local yards, angle = ns.getWay(place, 1000, 2000, direction)
    local right, up = ns.getRingSpot(place, 1000, 2000, math.cos(direction), math.sin(direction), 233.3)
    local units = 280 / 233.3 * yards
    assert(math.abs(math.cos(angle) * units - right) < 1e-9 and math.abs(math.sin(angle) * units - up) < 1e-9,
      "the arrow and the radar show another way, step " .. step)
  end
end

print("beam_rules_test: ok")

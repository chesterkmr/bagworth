-- Run from the repo root: luajit tests/beam_rules_test.lua
-- Loads BeamRules.lua the way the game does and checks what the beam says about the skill, how a color that is too dark
-- is made lighter, and which arrow helps to find the node. Limits, words and colors are written out here from the
-- build-sheet.md of add-skill-to-beam.

local ns = {}
assert(loadfile("BeamRules.lua"))("Baggregate", ns)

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

print("beam_rules_test: ok")

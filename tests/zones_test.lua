-- Run from the repo root: luajit tests/zones_test.lua
-- Loads Zones.lua with stand-ins for the game's functions and checks what it says about where the character is, also
-- when the game hides a part of it. The stand-ins stop the test at any name they do not have.

local standIns = dofile("tests/own_frames.lua")

-- A value that the game hides. Whatever touches it gets an error, also a comparison with a text, which a table would
-- let pass. Only as a key of a table it raises none here, so getZone also counts whether each one was asked about.
local function stop() error("the addon looks into a hidden value", 2) end
local HIDDEN = require("ffi").metatype("struct { int unused; }", {
  __eq = stop, __lt = stop, __le = stop, __index = stop, __len = stop, __concat = stop, __call = stop,
})()
assert(not pcall(function() return HIDDEN == "" end), "a comparison with a hidden value passes")

-- instance: { name, kind } as GetInstanceInfo returns them. Returns what ns.getZone returns.
local function getZone(instance, zoneText)
  local ns, unasked = {}, 0
  local function tell(value)
    if rawequal(value, HIDDEN) then unasked = unasked + 1 end
    return value
  end
  local environment = standIns.strict("_G", {
    GetInstanceInfo = function() return tell(instance[1]), tell(instance[2]), 1, "Normal", 5 end,
    GetRealZoneText = function() return tell(zoneText) end,
    issecretvalue = function(value)
      local isHidden = rawequal(value, HIDDEN)
      if isHidden then unasked = unasked - 1 end
      return isHidden
    end,
  })
  setfenv(assert(loadfile("Zones.lua")), environment)("Baggregate", ns)
  local zone, kind = ns.getZone()
  assert(unasked == 0, "the addon uses a hidden value without asking")
  return zone, kind
end

-- { what GetInstanceInfo says, the text of the zone, expected name, expected kind }
for name, case in pairs({
  ["a dungeon"] = { { "Stormwind Stockade", "party" }, "The Stockade", "Stormwind Stockade", "party" },
  ["a raid"] = { { "The Barrow Deeps", "raid" }, "Moonglade", "The Barrow Deeps", "raid" },
  ["a battleground"] = { { "Warsong Gulch", "pvp" }, "Warsong Gulch", "Warsong Gulch", "pvp" },
  ["an open zone"] = { { "Kalimdor", "none" }, "The Barrens", "The Barrens" },
  ["a kind that nobody knows"] = { { "The Proving Grounds", "scenario" }, "Tanaris", "Tanaris" },
  ["no answer about the instance"] = { {}, "The Barrens", "The Barrens" },

  ["an empty name inside"] = { { "", "party" }, "The Deadmines", "The Deadmines" },
  ["an empty kind"] = { { "Deadmines", "" }, "The Deadmines", "The Deadmines" },
  ["an empty text outside"] = { { "Kalimdor", "none" }, "" },
  ["an empty text inside"] = { { "Deadmines", "party" }, "", "Deadmines", "party" },
  ["an empty name and an empty text inside"] = { { "", "party" }, "" },
  ["no text"] = { { "Kalimdor", "none" } },

  ["a hidden name"] = { { HIDDEN, "pvp" }, "Warsong Gulch", "Warsong Gulch" },
  ["a hidden kind"] = { { "Warsong Gulch", HIDDEN }, "Silverwing Hold", "Silverwing Hold" },
  ["a hidden text outside"] = { { "Kalimdor", "none" }, HIDDEN },
  ["a hidden text inside"] = { { "Deadmines", "party" }, HIDDEN, "Deadmines", "party" },
  ["a hidden name and a hidden kind"] = { { HIDDEN, HIDDEN }, "Warsong Gulch", "Warsong Gulch" },
  ["a hidden kind and an empty text"] = { { "Warsong Gulch", HIDDEN }, "" },
  ["everything is hidden"] = { { HIDDEN, HIDDEN }, HIDDEN },
}) do
  local zone, kind = getZone(case[1], case[2])
  assert(rawequal(zone, case[3]), ("%s, name: expected %s, got %s"):format(name, tostring(case[3]), tostring(zone)))
  assert(rawequal(kind, case[4]), ("%s, kind: expected %s, got %s"):format(name, tostring(case[4]), tostring(kind)))
end

print("zones_test: ok")

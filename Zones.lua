-- Tells where the character is: the name, and whether it is an open zone, a dungeon, a raid or a battleground.
-- The only file that asks the game for this. It draws nothing, keeps nothing and listens to nothing: Tracker.lua and
-- XP.lua know when to ask, and Earnings.lua counts the time in each zone.

local _, ns = ...

-- Dungeon, raid and battleground, as the game calls them. Any other kind counts as an open zone.
local KINDS = { party = true, raid = true, pvp = true }

-- Returns the text, or nil if it is empty or hidden.
-- Inside a dungeon the game told name and kind, and did not hide the name (read on 2026-12-26). Whether that was in a
-- fight is not known, and nobody has recorded a battleground, so a text may still be hidden there.
-- Then nothing else may touch it, not even a comparison, or an error would stop the counting.
local function read(text)
  if issecretvalue(text) or text == "" then return end
  return text
end

-- Returns the name and the kind of where the character is now, no kind for an open zone, and nothing if the game does
-- not tell. Inside, the name is that of the instance, because the text of the zone can differ from it.
function ns.getZone()
  local name, kind = GetInstanceInfo()
  name, kind = read(name), read(kind)
  if name and kind and KINDS[kind] then return name, kind end
  return read(GetRealZoneText())
end

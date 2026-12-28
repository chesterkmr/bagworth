-- Tells where the character is: the name, and whether it is an open zone, a dungeon, a raid or a battleground.
-- The only file that asks the game for this. It draws nothing, keeps nothing and listens to nothing: Tracker.lua and
-- XP.lua know when to ask, and can have themselves called once more a moment later. Earnings.lua counts the time in
-- each zone and says which one ends a session.

local _, ns = ...

-- Dungeon, raid and battleground, as the game calls them. Any other kind counts as an open zone.
local KINDS = { party = true, raid = true, pvp = true }

-- After a loading screen the text of the zone was old for up to three seconds (recorded, see "Old text of the zone" in
-- research.md of count-dungeon-runs). Whether the name of a dungeon can be old too is not known.
local SECONDS_UNTIL_NEXT = { 1, 3 }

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

-- For whoever has just heard of another zone: calls back twice, when the game should tell the new one at the latest.
-- callback: has to ask for itself where the character is by then, and may be called for a zone that it knows already
function ns.askZoneAgain(callback)
  for _, seconds in ipairs(SECONDS_UNTIL_NEXT) do
    C_Timer.After(seconds, callback)
  end
end

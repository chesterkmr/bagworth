-- What the light beams know about herbs and ore: which picture of the cursor and which spell belongs to which kind,
-- the number in the game's name of an object, which nodes can give a rare find, and when their rays may open.
-- "Node" means a herb or a vein that can be gathered. The kinds are "herb" and "ore".
-- Pure Lua: no WoW globals here, so that all of it can be tested outside the game.
--
-- The numbers of nodes are facts, read from two public collections for this client that agree, both under MIT:
-- byWulf/wow-should-i-grab (tools/veins.txt, herbs.txt) and ATTWoWAddon/AllTheThings
-- (.contrib/.db/forever/professions/mining.lua). No text and no code of them is used here.

local _, ns = ...

-- The spells that open a herb or a vein, from the client's own tables SpellEffect and SpellName, build 71619. Herbs and
-- ore out of a corpse have spells of their own.
ns.GATHER_SPELLS = {
  [2366] = "herb", [2368] = "herb", [2369] = "herb", [2371] = "herb", [3570] = "herb", [11993] = "herb",
  [1312650] = "herb", -- Cultivation
  [2575] = "ore", [2576] = "ore", [2577] = "ore", [2578] = "ore", [2579] = "ore", [3564] = "ore", [10248] = "ore",
  [1264639] = "ore",
}

-- The pictures of the cursor over a herb and a vein, from the client's table LockType: "unable" is for those that are
-- too far away or too hard.
local KINDS_BY_CURSOR = { gatherherbs = "herb", unablegatherherbs = "herb", mine = "ore", unablemine = "ore" }

-- name: the path or the atlas of a picture of the cursor, such as "Interface\Cursor\Mine", "Cursor_Mine_64" or
-- "Crosshair_UnableGatherHerbs_32"
-- Returns the kind, nil for any other picture and for no name.
function ns.getKindByCursor(name)
  local word = type(name) == "string" and name:lower():match("[^\\/]+$")
  if not word then return end
  word = word:gsub("%.blp$", ""):gsub("_%d+$", ""):gsub("^cursor_", ""):gsub("^crosshair_", "")
  return KINDS_BY_CURSOR[word]
end

-- guid: the game's own name of an object, such as "GameObject-0-6783-1-5-1731-00004D2F6B"
-- Returns the number of its kind of object, here 1731, and nil for everything that is no object.
function ns.readObjectID(guid)
  return type(guid) == "string" and tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end

-- The nodes whose find is a part of the most expensive recipes, if the node is there for it or about 1 of 10 gives it.
-- Small Thorium Veins give no Arcane Crystal on this client. The chances are in research.md of mark-gathering-nodes,
-- "Nodes with something expensive in them".
local RARE_FINDS = {
  [176589] = true, -- Black Lotus
  [175404] = true, -- Rich Thorium Vein: Arcane Crystal
  [177388] = true, -- Ooze Covered Rich Thorium Vein: the same
  [566779] = true, -- Heavy Thorium Vein: Fel Crystal
}

-- number: from ns.readObjectID, nil if the game does not tell it
function ns.hasRareFind(number)
  return RARE_FINDS[number] or false
end

local SECONDS_BETWEEN_OPENINGS = 60

-- Whether the rays of a beam that comes may open with a motion, or have to be there at once.
-- openedAt: when rays did that last, nil for never. isAfterFight: the beam only comes back because a fight is over
function ns.mayRaysOpen(openedAt, now, isAfterFight)
  return not isAfterFight and (not openedAt or now - openedAt >= SECONDS_BETWEEN_OPENINGS)
end

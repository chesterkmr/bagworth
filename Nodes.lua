-- Asks the game about herbs and ore veins: what an object is, and what the character can gather. The only file that
-- does. It draws nothing and listens to nothing: NearBeam.lua knows when to ask.

local _, ns = ...

-- The game's files for the cursor over a herb and a vein, by which it can name the picture. The names are those of its
-- table LockType.
local CURSOR_FILES = {
  ["Interface\\Cursor\\GatherHerbs"] = "herb", ["Interface\\Cursor\\UnableGatherHerbs"] = "herb",
  ["Interface\\Cursor\\Mine"] = "ore", ["Interface\\Cursor\\UnableMine"] = "ore",
}

-- The professions by their numbers in the client's table SkillLine, build 71619: Herbalism and Mining, each with the
-- line that this client has below it. Others read the first number of each. Nobody has recorded that it is never the
-- second, so both count.
local KINDS_BY_SKILL = { [182] = "herb", [2944] = "herb", [186] = "ore", [2946] = "ore" }

-- Takes the picture of the cursor, so that it can be read back. Never seen.
local holder = CreateFrame("Frame")
holder:Hide()
local picture = holder:CreateTexture()

-- The game shows a cursor of its own over a herb and over a vein, in every language and also for a kind that is new.
local function readKind(unit)
  if not SetUnitCursorTexture(picture, unit, nil, true, false) then return end
  -- It has told the picture as a number, as a path and as an atlas (reported by others).
  local fileID = picture:GetTextureFileID()
  for path, kind in pairs(CURSOR_FILES) do
    if fileID and fileID == GetFileIDFromPath(path) then return kind end
  end
  return ns.getKindByCursor(picture:GetTextureFilePath()) or ns.getKindByCursor(picture:GetAtlas())
end

-- Returns the text, nil for an empty one and for one that the game hides. A hidden one may not even be compared.
local function read(text)
  if type(text) == "string" and not issecretvalue(text) and text ~= "" then return text end
end

-- unit: of an object of the game, such as "nameplate3"
-- Returns nil if it is no herb and no vein, or the game does not tell. Otherwise { kind, name, hasRareFind }. name is
-- nil if the game hides it. Then it may hide the number of the object too, and the node looks ordinary.
function ns.readNode(unit)
  local kind = readKind(unit)
  if not kind then return end
  local number = ns.readObjectID(read(UnitGUID(unit)))
  return { kind = kind, name = read(UnitName(unit)), hasRareFind = ns.hasRareFind(number) }
end

-- Returns [kind] = true for what the character can gather.
function ns.getGatherSkills()
  local skills = {}
  for _, profession in pairs({ GetProfessions() }) do -- pairs, because any of them can be missing
    local _, _, _, _, _, _, skillLine = GetProfessionInfo(profession)
    local kind = KINDS_BY_SKILL[skillLine]
    if kind then skills[kind] = true end
  end
  return skills
end

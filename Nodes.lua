-- Asks the game about herbs, ore veins and fishing pools: what an object is, what the character can gather and what it
-- tracks, where it is and where it looks, and where the player has gathered. The only file that does. It draws nothing:
-- NearBeam.lua knows when to ask about an object.
-- The places are saved all the time, also while both switches of the page Gathering are off, in dungeons and
-- battlegrounds never. How the list looks and what counts as one place is in Gathering.lua.

local _, ns = ...

-- A new version may be loaded with /reload alone. By what is reported the game then takes the new text of the files
-- that it knows, but finds the new ones only after a restart. Until then these stand in for what Arrow.lua,
-- GatherMate.lua and BeamRules.lua have for other files: no arrow, no line about the skill and no places of
-- GatherMate2. Otherwise a missing function could keep the borrowed settings of the beam from going back. The three
-- files load after this one and write over them.
local function returnFalse() return false end
for _, name in ipairs({ "isArrowOn", "isArrowBroken", "switchArrow", "helpToBeam", "endHelp", "tellGathering",
  "paintArrow", "judgeSkill", "getMateState" }) do
  ns[name] = returnFalse
end
function ns.getMatePlaces() return {} end
function ns.fitColor(red, green, blue) return red, green, blue, false end

-- The professions by their numbers in the client's table SkillLine, build 71619: Herbalism, Mining and Fishing, each
-- with the line that this client has below it. Others read the first number of each. Nobody has recorded that it is
-- never the second, so both count.
local KINDS_BY_SKILL = {
  [182] = "herb", [2944] = "herb", [186] = "ore", [2946] = "ore", [356] = "pool", [2943] = "pool",
}

-- Of the skills of the character, for the light beam. They have the first number of each kind (recorded by others).
local SKILL_LINES = { herb = 182, ore = 186 }

-- What the game marks on its minimap, by the spell: Find Herbs and Find Minerals with two ranks each, and Find Fish
local KINDS_BY_TRACKING = { [2383] = "herb", [8387] = "herb", [2580] = "ore", [8388] = "ore", [43308] = "pool" }

-- Whether the value is of this type and the game does not hide it. A hidden one may not even be compared.
local function isPlain(value, valueType)
  return type(value) == valueType and not issecretvalue(value)
end

-- Returns the text, nil for an empty one and for one that the game hides.
local function read(text)
  if isPlain(text, "string") and text ~= "" then return text end
end

local function isWhole(value)
  return isPlain(value, "number") and value % 1 == 0
end

-- [number of an object] = its kind, for those that were gathered before. So a node that a later version of the game
-- adds, and that Gathering.lua does not know, has a beam from the second time on.
local kindsByNumber = {}

-- unit: of an object of the game, such as "nameplate3"
-- Returns nil if it is no herb and no vein, or the game hides its number. Otherwise { kind, number, name,
-- hasRareFind }, with the number of the object. name is nil if the game hides that.
function ns.readNode(unit)
  local number = ns.readObjectID(read(UnitGUID(unit)))
  local kind = ns.getNodeKind(number) or kindsByNumber[number]
  if not kind then return end
  return { kind = kind, number = number, name = read(UnitName(unit)), hasRareFind = ns.hasRareFind(number) }
end

-- Returns [kind] = true for what the character can gather. Fishing is "pool", which never has a beam.
function ns.getGatherSkills()
  local skills = {}
  for _, profession in pairs({ GetProfessions() }) do -- pairs, because any of them can be missing
    local _, _, _, _, _, _, skillLine = GetProfessionInfo(profession)
    local kind = KINDS_BY_SKILL[skillLine]
    if kind then skills[kind] = true end
  end
  return skills
end

-- kind: "herb" or "ore"
-- Returns { name, rank, total, isAtMaximum }: the word of the client for the skill, the skill without and with its
-- bonus, and whether it cannot rise before the next rank is learned. nil without this skill, and if one of its values
-- is missing, hidden or odd.
function ns.getSkill(kind)
  local info = C_SkillInfo.GetSkillLineInfoByID(SKILL_LINES[kind])
  if not isPlain(info, "table") then return end
  local name, rank, bonus, most = read(info.name), info.rank, info.modifier, info.maxRank
  if not (name and isWhole(rank) and rank >= 1 and isWhole(bonus) and isWhole(most)) then return end
  return { name = name, rank = rank, total = rank + bonus, isAtMaximum = rank >= most }
end

-- message: a line that the game shows as an error, such as "Requires Herbalism 50"
-- Returns the name of the skill and the number if it says that one of the character's skills is too low, or else nil.
-- Some languages turn the two around, as in "%2$d %1$s".
function ns.readRefusal(message)
  message = read(message)
  local words, isTurned = read(ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI), nil
  if not message or not words then return end
  -- The first step escapes all signs, which turns "%s" into "%%s" and "%1$s" into "%%1%$s".
  local pattern = words:gsub("%p", "%%%0"):gsub("%%%%%d*%%?%$?([sd])", function(code)
    if isTurned == nil then isTurned = code == "d" end
    return code == "d" and "(%d+)" or "(.+)"
  end)
  local first, second = message:match("^" .. pattern .. "$")
  if isTurned then first, second = second, first end
  return first, tonumber(second)
end

-- name: of a node, nil if it is not known
-- Returns whether the mouse is on something in the world with another name, or on something that cannot be told apart.
function ns.isPointedAtOther(name)
  local data = C_TooltipInfo.GetWorldCursor()
  local line = data and data.lines and data.lines[1]
  if not line then return false end
  return name == nil or read(line.leftText) ~= name
end

-- Returns [kind] = true for what the character tracks, and the first of them, nil for none. The game makes a table for
-- each of about 30 things that can be tracked, so ask only when that has changed.
function ns.getTrackedKinds()
  local kinds, first = {}, nil
  for index = 1, C_Minimap.GetNumTrackingTypes() do
    local info = C_Minimap.GetTrackingInfo(index)
    local kind = info and info.active and KINDS_BY_TRACKING[info.spellID]
    if kind then
      kinds[kind] = true
      first = first or kind
    end
  end
  return kinds, first
end

-- Both run in each frame while the radar is open, so they return plain numbers and make no table.

-- Returns where the character is, as x, y and continent of a place, and nothing where the game does not tell, such as
-- in a dungeon.
function ns.getPosition()
  local x, y, _, continent = UnitPosition("player")
  if isPlain(x, "number") and isPlain(y, "number") and isPlain(continent, "number") then return x, y, continent end
end

-- Returns where the character looks, in radians against the clock from north, nil if the game does not tell.
function ns.getDirection()
  local direction = GetPlayerFacing()
  if isPlain(direction, "number") then return direction end
end

-- The places

local SECONDS_UNTIL_LOOT = 10 -- at most, from the start of gathering
local SECONDS_OF_LINE = 30 -- as long as the game leaves the line in the water
local SECONDS_OF_BOBBER = 2 -- how long the bobber may still be there after that
local SECONDS_UNTIL_CATCH = 120 -- at most, after the player has pointed at a pool
local SECONDS_TAKEN = 300 -- how long nothing is expected where the player has gathered

local places = {} -- the list to search, from ns.openPlaces
local taken = {} -- where the player has gathered lately: { kind, continent, x, y, time }, the newest at the end
-- The casts of the player since the first herb or vein of the last 10 seconds, the newest at the end:
-- { cast, time, kind, name }, without a name for every other spell. Only the newest counts, see getGathering.
local casts = {}
local pointed -- the last thing under the mouse that can be a pool: { name, time, continent, x, y }, nil for nothing
local bobberUntil = 0 -- until then the thing under the mouse can be the bobber

-- Returns { continent, x, y }, nil where no place is remembered or the game does not tell.
local function getSpot()
  local zone, kind = ns.getZone()
  if not zone or kind then return end -- a dungeon, a raid or a battleground
  local x, y, continent = ns.getPosition()
  return x and { continent = continent, x = x, y = y }
end

-- Returns the list to search of all places that are remembered, see Gathering.lua. Its length is how many there are.
-- Only for reading. It is another one after the login, so never keep it.
function ns.getPlaces()
  return places
end

-- Returns where the player has gathered in the last five minutes, each with kind, continent, x and y, for the arrow to
-- the beam. It is not saved. Only for reading.
function ns.getTakenSpots()
  while taken[1] and GetTime() - taken[1].time > SECONDS_TAKEN do table.remove(taken, 1) end
  return taken
end

-- number: of the object, nil if it is not known
local function remember(kind, name, number, spot)
  if type(BaggregateDB.places) ~= "table" then BaggregateDB.places = {} end
  ns.addPlace(BaggregateDB.places, places,
    { kind = kind, number = number or 0, continent = spot.continent, x = spot.x, y = spot.y, name = name })
  if number then kindsByNumber[number] = kind end
  table.insert(ns.getTakenSpots(),
    { kind = kind, continent = spot.continent, x = spot.x, y = spot.y, time = GetTime() })
  ns.drawOptions() -- the page Gathering shows how many there are
end

local function hasFishingPole()
  local item = GetInventoryItemID("player", INVSLOT_MAINHAND)
  if not item then return false end
  local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(item)
  return class == Enum.ItemClass.Weapon and subclass == Enum.ItemWeaponSubclass.Fishingpole
end

local function hasPoolItem()
  for slot = 1, GetNumLootItems() do
    local link = read(GetLootSlotLink(slot)) -- nil for coins
    if link and ns.POOL_ITEMS[tonumber(link:match("item:(%d+)"))] then return true end
  end
  return false
end

local handlers = {}

function handlers.PLAYER_LOGIN() -- comes after ADDON_LOADED, so UI.lua has seen to the saved table by then
  places = ns.openPlaces(BaggregateDB.places)
  for _, place in ipairs(places) do
    if place.number ~= 0 and place.kind ~= "pool" then kindsByNumber[place.number] = place.kind end
  end
end

local function isTooOld(cast)
  return GetTime() - cast.time > SECONDS_UNTIL_LOOT
end

-- The spell says what is gathered, and its target the name.
function handlers.UNIT_SPELLCAST_SENT(_, target, cast, spell)
  local kind = isPlain(spell, "number") and ns.GATHER_SPELLS[spell]
  local name = kind and read(target)
  while casts[1] and isTooOld(casts[1]) do table.remove(casts, 1) end
  if name or casts[1] then
    table.insert(casts, { cast = read(cast), time = GetTime(), kind = kind, name = name })
  end
  if kind then ns.tellGathering() end -- last, so that nothing in there can cost a place
end

-- The game also sends a cast that it refuses at once, because the character is still gathering: a second click on the
-- same herb, or a key pressed too early. Without it the one before is the newest again, and goes on.
local function onSpellFailed(_, cast)
  cast = read(cast)
  for index = #casts, 1, -1 do
    if casts[index].cast == cast then
      table.remove(casts, index)
      return
    end
  end
end
handlers.UNIT_SPELLCAST_INTERRUPTED = onSpellFailed
handlers.UNIT_SPELLCAST_FAILED = onSpellFailed
handlers.UNIT_SPELLCAST_FAILED_QUIET = onSpellFailed

-- Returns what the player has gathered or still gathers, nil for nothing. A spell that was not refused ends the wait
-- for the loot of the one before, because some objects are looted without a spell.
local function getGathering()
  local newest = casts[#casts]
  return newest and newest.name and not isTooOld(newest) and newest or nil
end

local function takeGathered(gathering)
  local source
  if GetNumLootItems() > 0 then source = GetLootSourceInfo(1) end
  local plainSource = read(source)
  local number = ns.readObjectID(plainSource)
  if plainSource and not number then return end -- the loot of a creature, and that of the herb is still to come
  local spot = getSpot()
  if spot then remember(gathering.kind, gathering.name, number, spot) end
  -- The event can come twice. Nobody has recorded what the first one knows: if it has no source, the second may still
  -- bring the number.
  if type(source) ~= "nil" then casts = {} end
end

-- The game does not say whether a catch is from a pool. So the player has to have pointed at one before, from about
-- the same spot, and the catch has to be typical.
local function takeCatch()
  if GetTime() - pointed.time > SECONDS_UNTIL_CATCH then
    pointed = nil
  elseif IsFishingLoot() and hasPoolItem() then
    local spot = getSpot()
    if spot and ns.isOneSpot(spot, pointed) then remember("pool", pointed.name, nil, spot) end
  end
end

function handlers.LOOT_READY()
  local gathering = getGathering()
  if gathering then takeGathered(gathering) end
  if pointed then takeCatch() end
end

local function onLine(seconds)
  return function(_, _, spell)
    if isPlain(spell, "number") and ns.FISHING_SPELLS[spell] then bobberUntil = GetTime() + seconds end
  end
end
handlers.UNIT_SPELLCAST_CHANNEL_START = onLine(SECONDS_OF_LINE + SECONDS_OF_BOBBER)
handlers.UNIT_SPELLCAST_CHANNEL_STOP = onLine(SECONDS_OF_BOBBER)

-- Nothing but the name under the mouse tells of a pool.
function handlers.WORLD_CURSOR_TOOLTIP_UPDATE()
  if GetTime() < bobberUntil or not hasFishingPole() then return end
  local data = C_TooltipInfo.GetWorldCursor()
  if not data or not isPlain(data.type, "number") or data.type ~= Enum.TooltipDataType.Object then return end
  local name = data.lines[1] and read(data.lines[1].leftText)
  local spot = name and getSpot()
  if spot then
    pointed = { name = name, time = GetTime(), continent = spot.continent, x = spot.x, y = spot.y }
  end
end

local eventFrame = CreateFrame("Frame")
for event in pairs(handlers) do
  if event:find("^UNIT_") then
    eventFrame:RegisterUnitEvent(event, "player") -- those of others come often, and the game hides what they say
  else
    eventFrame:RegisterEvent(event)
  end
end
eventFrame:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)

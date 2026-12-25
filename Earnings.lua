-- Counts what a farming session brought in: its time, its gold per hour and the items waiting for a price.
-- Also decides what the history keeps of it, does the same for the XP of an XP session, counts how much of the time was
-- spent in which zone, says which sessions of the XP history are compared and which session of each history is the
-- best, and reads the messages in which the game reports loot and kills.
-- Pure Lua: no WoW globals here. Time, zones, prices and the client's texts are passed in, so all of it can be tested
-- outside the game.
--
-- A session is { activeSeconds, runningSince, coins, items, waiting, isIncomplete, hasShare, startedAt, zone, zones,
-- inZone, zonedSeconds }.
-- The game saves it, so it holds only plain values. Amounts are in copper.
-- "now" is in seconds, may have fractions, and comes from a clock that only runs forward during one login.
-- It is unrelated to the clock of the last login, so a saved runningSince is never compared with it.
--   activeSeconds: counted up to runningSince, the moment the clock last started, which is nil while paused
--   waiting: [item link] = count, looted but not in items yet, because the price is still missing
--   isIncomplete: true once some loot could not be counted
--   hasShare: true once coins has a share of group coins, missing until then. A session from v0.0.3-alpha or before may
--     have shares without it.
--   startedAt, zone: when and where the player pressed Start, in seconds since 1970 and in the language of the game.
--     A session from v0.0.1-alpha has neither.
--   zones: list of { name, kind, seconds }, the one entered first comes first: where the counted time was spent. A
--     zone is an open zone, a dungeon, a raid or a battleground. kind is "party", "raid" or "pvp", as the game calls
--     the last three, and missing for an open zone. Name and kind tell two zones apart. Time for which the game told no
--     name is in none of them.
--   inZone: the number of the present one in zones, missing for none
--   zonedSeconds: activeSeconds at the last time that zones was brought up to date
--     A session that was started with v0.0.7-alpha or before, or in which such a version has counted, has none of these
--     three and never gets them: half a list would name the wrong zone.
--
-- The gold history is a list of { startedAt, zone, character, seconds, copper, isIncomplete, zones }, the last started
-- first.
--   zones: one to three of { name, kind, seconds }, as above, but the longest comes first
--   zone: the name of the first of them. Both are missing if the game never told a name.
--     The entry of a session without zones has none either, and its zone is the one where the player pressed Start.
--
-- An XP session is { activeSeconds, runningSince, kills, quests, other, inLevel, level, xp, xpMax, unnamed,
-- unnamedSince, named, startedAt, zone, startLevel, zones, inZone, zonedSeconds }. It has the same clock, so
-- getSeconds, pauseSession, resumeSession, closeSession, reopenSession and enterZone take both kinds.
--   kills, quests, other: the XP of the session by source. Together they are its Total.
--   inLevel: how much of xp was counted by this session, also what still waits in unnamed
--   level: the one at which the session last counted. It stands still during a pause.
--   xp, xpMax: the last reading of the game's XP bar, also during a pause. At the highest level they stay those of the
--     level before, and inLevel no longer fits them.
--   unnamed: XP that was gained but is in no row yet, because a message may still name its source.
--     unnamedSince is when the oldest of it came, and means nothing while unnamed is 0.
--   named: list of { row, amount, since }, the last named last: XP that messages have named and the bar has not
--     brought yet. row is "kills" or "quests".
--   startedAt, zone: as above. startLevel: the level at Start. A session from v0.0.7-alpha or before has none of them.
--   zones, inZone, zonedSeconds: as above
--
-- The XP history is a list of { startedAt, zone, character, seconds, kills, quests, other, startLevel, level, zones },
-- the last started first. zone and zones are as above. startLevel is missing if it is not known.

local _, ns = ...

local SECONDS_PER_HOUR, MINUTES_PER_HOUR = 3600, 60
local MIN_SECONDS = 60 -- with less, one lucky drop would give an absurd amount per hour
local SILVER, GOLD = 100, 10000 -- in copper
local MAX_UNNAMED_SECONDS = 1 -- how long XP waits for a message that names its source
local MAX_NAMED_SECONDS = 5 -- how long a message waits for its XP. The longest wait recorded is 0.42 seconds.
local NEAR_LEVELS = 2 -- how far below the present level XP per hour is still compared, because it grows with the level
local MIN_COMPARED_SECONDS = 600 -- with less, one large quest would often be the best session
local MAX_LISTED_ZONES, MIN_LISTED_SECONDS = 3, 60 -- which zones an entry keeps. The longest needs no minute.

-- zone, kind: where the player presses Start, as enterZone takes them.
function ns.startSession(now, startedAt, zone, kind)
  local session = {
    activeSeconds = 0, runningSince = now, coins = 0, items = 0, waiting = {}, isIncomplete = false,
    startedAt = startedAt, zone = zone, zones = {}, zonedSeconds = 0,
  }
  ns.enterZone(session, now, zone, kind)
  return session
end

-- Returns the counted seconds with their fractions. Whoever shows them rounds down.
function ns.getSeconds(session, now)
  if not session.runningSince then return session.activeSeconds end
  return session.activeSeconds + now - session.runningSince
end

-- Counts the time up to now, and gives it to the present zone too. Only this function may move the clock of a session,
-- or its zones would no longer add up to its length.
local function moveClock(session, now)
  if not session.runningSince then return end
  local seconds = ns.getSeconds(session, now)
  if session.zones then
    local zone = session.zones[session.inZone]
    if zone then
      zone.seconds = zone.seconds + (seconds - session.activeSeconds)
    end
    session.zonedSeconds = seconds
  end
  session.activeSeconds, session.runningSince = seconds, now
end

function ns.pauseSession(session, now)
  moveClock(session, now)
  session.runningSince = nil
end

function ns.resumeSession(session, now)
  session.runningSince = session.runningSince or now
end

-- For logout and reload. runningSince stays set if the session was running, so that reopenSession can tell.
function ns.closeSession(session, now)
  moveClock(session, now)
end

-- For the saved session after a login, which pauses it, or a reload, after which a running one goes on.
function ns.reopenSession(session, now, isReload)
  if session.runningSince then
    session.runningSince = isReload and now or nil
  end
  -- Every version saves activeSeconds, but only those that know zones bring zonedSeconds along. So the two differ if an
  -- older version has counted in between.
  if type(session.zones) ~= "table" or session.zonedSeconds ~= session.activeSeconds then
    session.zones, session.inZone, session.zonedSeconds = nil, nil, nil
  end
end

-- From now on the time belongs to this zone. name: nil for none, during a loading screen or if the game does not tell.
-- kind: nil for an open zone
function ns.enterZone(session, now, name, kind)
  if not session.zones then return end
  moveClock(session, now)
  session.inZone = nil
  if not name then return end
  for index, zone in ipairs(session.zones) do
    if zone.name == name and zone.kind == kind then
      session.inZone = index
      return
    end
  end
  table.insert(session.zones, { name = name, kind = kind, seconds = 0 })
  session.inZone = #session.zones
end

-- Returns the amount per hour with its fractions, or nil in the first minute.
local function getExactRate(amount, seconds)
  if seconds < MIN_SECONDS then return end
  return amount * SECONDS_PER_HOUR / seconds
end

-- Returns copper per hour, or nil in the first minute. From 1 gold up it is rounded down to full silver.
function ns.getRate(copper, seconds)
  local exact = getExactRate(copper, seconds)
  if not exact then return end
  local perHour = math.floor(exact)
  return perHour < GOLD and perHour or perHour - perHour % SILVER
end

function ns.getPerHour(session, now)
  return ns.getRate(session.coins + session.items, ns.getSeconds(session, now))
end

-- Puts looted items on the waiting list. Only countWaiting counts them.
function ns.addItem(session, link, count)
  session.waiting[link] = (session.waiting[link] or 0) + count
end

-- Counts every waiting item that has a price by now and takes it off the list.
-- getPrice(link) returns copper for one item, nil while it is still loading, 0 when there is none.
-- Returns whether items grew.
function ns.countWaiting(session, getPrice)
  -- The item event may fire inside getPrice, and whatever listens to it may change the waiting list.
  -- So the links are copied first, and each count is read only after its price.
  local links = {}
  for link in pairs(session.waiting) do
    table.insert(links, link)
  end

  local itemsBefore = session.items
  for _, link in ipairs(links) do
    local price = getPrice(link)
    local count = session.waiting[link]
    if price and count then
      session.waiting[link] = nil
      session.items = session.items + price * count
    end
  end
  return session.items > itemsBefore
end

-- For an entry. Counts the time up to now, then returns what the entry gets as zone and zones.
local function listZones(session, now)
  moveClock(session, now)
  if not session.zones then return session.zone end
  local sorted = {} -- the longest first. Of two with the same time, the one entered first.
  for _, zone in ipairs(session.zones) do
    local place = 1
    while sorted[place] and sorted[place].seconds >= zone.seconds do
      place = place + 1
    end
    table.insert(sorted, place, zone)
  end
  if not sorted[1] then return end

  local listed = {}
  for place, zone in ipairs(sorted) do
    if place == 1 or place <= MAX_LISTED_ZONES and zone.seconds >= MIN_LISTED_SECONDS then
      listed[place] = { name = zone.name, kind = zone.kind, seconds = zone.seconds }
    end
  end
  return sorted[1].name, listed
end

-- Returns the session as an entry of the history, or nil and the reason: "tooShort" with less than a minute, else
-- "nothing" without coins and items, else "tooLittle" with less than 1 copper per hour.
-- finishedAt, also in seconds since 1970, stands in for a missing startedAt.
-- onlyCoins: whether items are not counted in the language of the game.
function ns.toEntry(session, now, finishedAt, character, onlyCoins)
  local perHour, copper = ns.getPerHour(session, now), session.coins + session.items
  if not perHour then return nil, "tooShort" end
  if perHour == 0 then return nil, copper == 0 and "nothing" or "tooLittle" end
  local zone, zones = listZones(session, now)
  return {
    startedAt = session.startedAt or finishedAt,
    zone = zone, zones = zones,
    character = character,
    seconds = session.activeSeconds, -- up to now, because of listZones
    copper = copper,
    isIncomplete = session.isIncomplete or onlyCoins or next(session.waiting) ~= nil,
  }
end

-- Of two that were started at the same time, the one added last comes first.
function ns.addEntry(history, entry)
  local place = 1
  while history[place] and history[place].startedAt > entry.startedAt do
    place = place + 1
  end
  table.insert(history, place, entry)
end

-- Removes this very table, never another one with the same values.
function ns.removeEntry(history, entry)
  for place, saved in ipairs(history) do
    if saved == entry then
      table.remove(history, place)
      return
    end
  end
end

-- Returns the entry with the highest rate, among equals the first, and that rate. Nil without one.
-- getRate(entry) returns nil for an entry that is left out.
local function findBest(history, getRate)
  local best, bestRate
  for _, entry in ipairs(history) do
    local rate = getRate(entry)
    if rate and (not best or rate > bestRate) then
      best, bestRate = entry, rate
    end
  end
  return best, bestRate
end

-- Returns the entry with the most copper per hour, among equals the first, and that amount. Nil for an empty list.
function ns.getBest(history)
  return findBest(history, function(entry) return ns.getRate(entry.copper, entry.seconds) end)
end

-- zone, kind: as for startSession.
function ns.startXPSession(now, level, xp, xpMax, startedAt, zone, kind)
  local session = {
    activeSeconds = 0, runningSince = now, kills = 0, quests = 0, other = 0, inLevel = 0,
    level = level, xp = xp, xpMax = xpMax, unnamed = 0, named = {},
    startedAt = startedAt, zone = zone, startLevel = level, zones = {}, zonedSeconds = 0,
  }
  ns.enterZone(session, now, zone, kind)
  return session
end

-- Moves unnamed XP to the rows of the named amounts, the last named first: an older one that is still there is more
-- likely one whose XP never comes. One amount can be paid in several steps, and one step can pay several.
local function payNamed(session)
  local named = session.named
  while session.unnamed > 0 and #named > 0 do
    local last = named[#named]
    local paid = math.min(session.unnamed, last.amount)
    session[last.row] = session[last.row] + paid
    session.unnamed = session.unnamed - paid
    last.amount = last.amount - paid
    if last.amount == 0 then table.remove(named) end
  end
end

local function countXP(session, now, amount)
  session.inLevel = session.inLevel + amount
  if session.unnamed == 0 then session.unnamedSince = now end
  session.unnamed = session.unnamed + amount
  payNamed(session)
end

-- Gives XP that has waited long enough for its name to other, and drops named amounts whose XP did not come.
-- Without now it does so with all of them, for a pause or a logout.
function ns.settleXP(session, now)
  if session.unnamed > 0 and (not now or now - session.unnamedSince >= MAX_UNNAMED_SECONDS) then
    session.other = session.other + session.unnamed
    session.unnamed = 0
  end
  local named = session.named
  while named[1] and (not now or now - named[1].since >= MAX_NAMED_SECONDS) do
    table.remove(named, 1)
  end
end

-- For a message that names the source of XP. row: "kills" or "quests"
function ns.nameXP(session, now, row, amount)
  ns.settleXP(session, now)
  table.insert(session.named, { row = row, amount = amount, since = now })
  payNamed(session)
end

-- Takes a new reading of the game's XP bar. A running session counts what it has more than the last one.
-- The maximum shows a new level, not the number of the level, because the three can arrive one after the other. What
-- can only be half of a new level counts nothing, and the last reading stays: another maximum with the same XP, or
-- less XP with the same maximum. A paused session takes over the XP and the maximum, but not the level.
-- isHighest: whether the character is at the highest level. xp and xpMax are not looked at then.
function ns.readXP(session, now, level, xp, xpMax, isHighest)
  ns.settleXP(session, now)
  local isRunning = session.runningSince ~= nil

  if isHighest then
    if isRunning then
      -- More than the rest of the last level does not fit in.
      if level > session.level then countXP(session, now, session.xpMax - session.xp) end
      ns.settleXP(session)
      ns.pauseSession(session, now)
      session.level = level
    end
    return
  end

  if xpMax == 0 then return end
  local isNewLevel = xpMax ~= session.xpMax
  if isRunning and isNewLevel then
    if xp == session.xp then return end
    countXP(session, now, session.xpMax - session.xp + xp)
    session.inLevel = xp
  elseif isRunning then
    if xp < session.xp then return end
    countXP(session, now, xp - session.xp)
  elseif isNewLevel then
    session.inLevel = 0
  end
  session.xp, session.xpMax = xp, xpMax
  if isRunning then
    session.level = level
  end
end

-- Returns XP per hour rounded down to three digits followed by zeros, and the exact number. Nil in the first minute.
function ns.getXPRate(xp, seconds)
  local exact = getExactRate(xp, seconds)
  if not exact then return end
  local perHour, unit = math.floor(exact), 1
  while perHour >= 1000 * unit do unit = unit * 10 end
  return perHour - perHour % unit, exact
end

-- amounts: an XP session, or an entry of the XP history.
local function getTotalXP(amounts)
  return amounts.kills + amounts.quests + amounts.other
end

-- Returns the same two as getXPRate.
function ns.getXPPerHour(session, now)
  return ns.getXPRate(getTotalXP(session), ns.getSeconds(session, now))
end

-- Returns the full minutes to the next level, or nil while XP per hour is unknown or shown as 0.
-- perHour: the exact number from getXPPerHour
function ns.getMinutesToLevel(session, perHour)
  if not perHour or perHour < 1 then return end
  return math.floor((session.xpMax - session.xp) * MINUTES_PER_HOUR / perHour)
end

-- As toEntry, for the XP history: "nothing" without XP, "tooLittle" with less than 1 XP per hour.
-- XP that still waits for its name goes to other first, in the session too.
function ns.toXPEntry(session, now, finishedAt, character)
  ns.settleXP(session)
  local perHour = ns.getXPPerHour(session, now)
  if not perHour then return nil, "tooShort" end
  if perHour == 0 then return nil, getTotalXP(session) == 0 and "nothing" or "tooLittle" end
  local zone, zones = listZones(session, now)
  return {
    startedAt = session.startedAt or finishedAt,
    zone = zone, zones = zones,
    character = character,
    seconds = session.activeSeconds, -- up to now, because of listZones
    kills = session.kills, quests = session.quests, other = session.other,
    startLevel = session.startLevel, level = session.level,
  }
end

-- Returns the lowest level that is compared at this one.
function ns.getLowestNear(level)
  return math.max(level - NEAR_LEVELS, 1)
end

-- Returns whether the last level of an entry of the XP history is near the present one, and whether the entry is long
-- enough. It is compared if it is both.
function ns.compareXP(entry, level)
  return entry.level <= level and entry.level >= ns.getLowestNear(level), entry.seconds >= MIN_COMPARED_SECONDS
end

-- Returns the compared entry with the most XP per hour, among equals the first, and that number, rounded. Nil if none
-- is compared. level: the present one
function ns.getBestXP(history, level)
  return findBest(history, function(entry)
    local isNear, isLong = ns.compareXP(entry, level)
    if isNear and isLong then
      return ns.getXPRate(getTotalXP(entry), entry.seconds)
    end
  end)
end

-- Grammar codes in the client's texts, by the character after the "|", and how to split what follows it into
-- the words and the rest: "|4one:few:many;" and "|1a;b;". The game puts one of the words in place of the code.
local GRAMMAR_CODES = { ["1"] = "^(.-;.-;)(.*)$", ["4"] = "^(.-;)(.*)$" }

-- Returns every form a text can have in a message: each grammar code as it is, and each of its words instead.
local function getForms(text)
  local before, code, after = text:match("^(.-)|([14])(.*)$")
  if not before then return { text } end
  local words, rest = after:match(GRAMMAR_CODES[code])
  local forms = {}
  for _, ending in ipairs(getForms(rest)) do
    table.insert(forms, before .. "|" .. code .. words .. ending)
    for word in words:gmatch("([^:;]*)[:;]") do
      table.insert(forms, before .. word .. ending)
    end
  end
  return forms
end

-- Returns the Lua patterns for all forms of the named texts, in the order of the names. %s and %d become captures.
-- Some languages number them, as in %1$s. The number is dropped, so use only texts whose codes stand in the order in
-- which the caller wants the captures.
local function toPatterns(texts, ...)
  local patterns = {}
  for _, name in ipairs({ ... }) do
    for _, form in ipairs(getForms(texts[name])) do
      -- The second step escapes all punctuation, which turns "%s" into "%%s".
      local pattern = form:gsub("%%%d%$", "%%"):gsub("%p", "%%%0"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
      table.insert(patterns, pattern)
    end
  end
  return patterns
end

-- Returns the captures of the first pattern that covers the whole message.
local function matchWhole(message, patterns)
  for _, pattern in ipairs(patterns) do
    local first, second = message:match("^" .. pattern .. "$")
    if first then return first, second end
  end
end

-- texts holds the client's own texts under their names. A message that matches none of those used here is ignored.
-- Give item messages only to readItem and coin messages only to readCoins: in Russian and Korean both have the
-- same text.
function ns.createReader(texts)
  -- With a count first, or "x2" would end up in the link.
  local items = toPatterns(texts, "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF")
  local ownCoins = toPatterns(texts, "YOU_LOOT_MONEY", "ERR_AUTOLOOT_MONEY_S")
  local groupShare = toPatterns(texts, "LOOT_MONEY_SPLIT")
  -- Own coins with a second amount, for a guild bank or as a bonus. Tried first, because the two above match some of
  -- them.
  local twoAmounts = toPatterns(texts,
    "YOU_LOOT_MONEY_GUILD", "YOU_LOOT_MONEY_MOD", "LOOT_MONEY_SPLIT_GUILD", "LOOT_MONEY_SPLIT_MOD")
  local coins = {
    { worth = GOLD, patterns = toPatterns(texts, "GOLD_AMOUNT") },
    { worth = SILVER, patterns = toPatterns(texts, "SILVER_AMOUNT") },
    { worth = 1, patterns = toPatterns(texts, "COPPER_AMOUNT") },
  }

  local reader = {
    -- Where loot reads like a purchase, items cannot be counted.
    onlyCoins = texts.LOOT_ITEM_SELF == texts.LOOT_ITEM_PUSHED_SELF,
  }

  -- Returns the link and the count of an item the player looted, or nil.
  function reader.readItem(message)
    local link, count = matchWhole(message, items)
    if link then return link, tonumber(count or 1) end
  end

  -- Returns the copper the player looted, nil, and whether it is the player's share of group coins. Returns nil for a
  -- message that does not count.
  -- Returns nil and true for the player's own coins if the message has a second amount or is not fully understood.
  function reader.readCoins(message)
    if matchWhole(message, twoAmounts) then return nil, true end
    local share = matchWhole(message, groupShare)
    local amount = share or matchWhole(message, ownCoins)
    if not amount then return end

    local copper -- stays nil when no coins are found
    for _, coin in ipairs(coins) do
      for _, pattern in ipairs(coin.patterns) do
        amount = amount:gsub(pattern, function(count)
          copper = (copper or 0) + count * coin.worth
          return ""
        end)
      end
    end
    if not copper or amount:find("%d") then return nil, true end
    return copper, nil, share ~= nil
  end

  return reader
end

-- texts as for createReader. Returns a function that returns the XP of a message about a dead creature, or nil for any
-- other message. The game's lines without a name are left out: it uses them for quests and other gains alike.
function ns.createKillReader(texts)
  local names = {}
  for _, bonus in ipairs({ "FIRSTPERSON", "EXHAUSTION1", "EXHAUSTION2", "EXHAUSTION4", "EXHAUSTION5" }) do
    for _, group in ipairs({ "", "_GROUP", "_RAID" }) do
      table.insert(names, "COMBATLOG_XPGAIN_" .. bonus .. group)
    end
  end
  local kills = toPatterns(texts, unpack(names))

  return function(message)
    -- Whether the client separates thousands here is not known, so "1,234" and "1.234" are read as well.
    local _, xp = matchWhole(message:gsub("(%d)[.,](%d)", "%1%2"), kills)
    return tonumber(xp)
  end
end

-- Counts what a farming session brought in: its time, its gold per hour and the items waiting for a price.
-- Also decides what the history keeps of it, does the same for the XP of an XP session, counts how much of the time was
-- spent in which zone, says whether another dungeon ends a session, which sessions of the XP history are compared and
-- which session of each history is the best, and reads the messages in which the game reports loot and kills. For a
-- farming session it also keeps a list with one line for each income.
-- Pure Lua: no WoW globals here. Time, zones, prices and the client's texts are passed in, so all of it can be tested
-- outside the game.
--
-- A session is { activeSeconds, runningSince, coins, items, waiting, isIncomplete, hasShare, startedAt, zone, zones,
-- inZone, zonedSeconds, dungeon, lines, isCut, isUnlisted, listed, secondMore, secondMissed }.
-- The game saves it, so it holds only plain values. Amounts are in copper.
-- "now" is in seconds, may have fractions, and comes from a clock that only runs forward during one login.
-- It is unrelated to the clock of the last login, so a saved runningSince is never compared with it.
--   activeSeconds: counted up to runningSince, the moment the clock last started, which is nil while paused
--   waiting: [item link] = count, looted but not in items yet, because the price is still missing
--   isIncomplete: true once some loot could not be counted
--   hasShare: true once coins has a share of group coins, missing until then. A session from v0.0.3-alpha or before may
--     have shares without it.
--   startedAt, zone: when and where the session began, with Start or in another dungeon, in seconds since 1970 and in
--     the language of the game. A session from v0.0.1-alpha has neither.
--   zones: list of { name, kind, seconds }, the one entered first comes first: where the counted time was spent. A
--     zone is an open zone, a dungeon, a raid or a battleground. kind is "party", "raid" or "pvp", as the game calls
--     the last three, and missing for an open zone. Name and kind tell two zones apart. Time for which the game told no
--     name is in none of them.
--   inZone: the number of the present one in zones, missing for none
--   zonedSeconds: activeSeconds at the last time that zones was brought up to date
--     A session that was started with v0.0.7-alpha or before, or in which such a version has counted, has none of these
--     three and never gets them: half a list would name the wrong zone.
--   dungeon: { name, kind, seconds }, the dungeon or raid in which the session was last, missing for none. Another one
--     ends the session, see isSplitAt. seconds: activeSeconds at the last time that this version counted. After a login
--     another number tells that an older version has counted in between, and may have been in other dungeons.
--     A session from v0.0.17-alpha or before gets it in the next dungeon that it enters, also one without zones.
--   lines: one text for each income, the oldest first and at most 1,000. Their place is their order, never the time,
--     because the clock of the game may go back. No amount ever comes from them.
--       "<time> <copper>": coins, with " s" at the end for a share of group coins
--       "<time> <vendor> <second> <count> <item>": an item
--     time: of the message, in seconds since 1970. vendor: copper for the whole count, "?" while the price is missing,
--     "x" if it never comes. second: the same by the second price, "-" without one. item: what stands between "|H" and
--     "|h" in the link, or the whole link if it has no such part. It comes last, so it may hold anything.
--   isCut: true once a line went because there were more than 1,000
--   isUnlisted: true if coins, items or waiting have loot without a line, because a version without lines has seen it
--   listed: coins + items when this version last changed one of them. If the sum is another one after a login, such a
--     version has counted in between.
--   secondMore: how much more the counted items bring by their second prices than at a vendor, below 0 if less, missing
--     until one of them had such a price. Only getSecondSum makes a sum of it.
--   secondMissed: true once an item was counted without asking for its second price
--     isCut, isUnlisted and secondMissed are missing until then. A session from v0.0.14-alpha or before has none of
--     the six until reopenLines.
--
-- The gold history is a list of { startedAt, zone, character, seconds, copper, isIncomplete, zones, secondMore,
-- secondMissed, lines, isCut, isUnlisted, isDropped }, the last started first.
--   zones: one to three of { name, kind, seconds }, as above, but the longest comes first
--   zone: the name of the first of them. Both are missing if the game never told a name.
--     The entry of a session without zones has none either, and its zone is the one where the session began.
--   secondMore: as above, but 0 if no item had a second price while they were on, and missing if they never were
--   secondMissed: as above, only beside secondMore
--   lines, isCut, isUnlisted: as above, but lines is missing if there is none. Whoever shows the lines takes only what
--     readLine understands.
--     An entry from v0.0.14-alpha or before has none of these five.
--   isDropped: true if its lines went because only 20 entries keep theirs
--
-- An XP session is { activeSeconds, runningSince, kills, quests, other, inLevel, level, xp, xpMax, unnamed,
-- unnamedSince, named, startedAt, zone, startLevel, zones, inZone, zonedSeconds, dungeon }. It has the same clock, so
-- getSeconds, pauseSession, resumeSession, closeSession, reopenSession, enterZone and isSplitAt take both kinds.
--   kills, quests, other: the XP of the session by source. Together they are its Total.
--   inLevel: how much of xp was counted by this session, also what still waits in unnamed
--   level: the one at which the session last counted. It stands still during a pause.
--   xp, xpMax: the last reading of the game's XP bar, also during a pause. At the highest level they stay those of the
--     level before, and inLevel no longer fits them.
--   unnamed: XP that was gained but is in no row yet, because a message may still name its source.
--     unnamedSince is when the oldest of it came, and means nothing while unnamed is 0.
--   named: list of { row, amount, since }, the last named last: XP that messages have named and the bar has not
--     brought yet. row is "kills" or "quests".
--   startedAt, zone: as above. startLevel: the level then. A session from v0.0.7-alpha or before has none of them.
--   zones, inZone, zonedSeconds, dungeon: as above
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
local IS_DUNGEON = { party = true, raid = true } -- the kinds of a zone that can end a session. Not a battleground.
local MAX_LINES, MAX_LISTS = 1000, 20 -- of a session, and how many entries of the gold history keep their lines
local MAX_DIGITS = 14 -- a longer number is not written in full by ".."
local MAX_TIME_DIGITS = 10 -- of the time in a line, up to the year 2286. From the year 3000 on there may be no date.
local WAITING, LOST, NO_SECOND = "?", "x", "-" -- in a line, in place of a price
local MAX_PRICED_SUM = 1e12 -- 100,000,000 gold. A second price that would lift the sum above it counts as none.
-- Usual loot may lift the sum further, and only one above this counts as damaged. No higher, because a rate per hour is
-- exact only while 3,600 times the sum is below 2^53.
local MAX_SECOND_SUM = 2e12

-- zone, kind: where the session begins, as enterZone takes them.
function ns.startSession(now, startedAt, zone, kind)
  local session = {
    activeSeconds = 0, runningSince = now, coins = 0, items = 0, waiting = {}, isIncomplete = false,
    startedAt = startedAt, zone = zone, zones = {}, zonedSeconds = 0, lines = {}, listed = 0,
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
  if session.dungeon then
    session.dungeon.seconds = seconds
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
  local dungeon = session.dungeon
  if type(dungeon) ~= "table" or dungeon.seconds ~= session.activeSeconds then
    session.dungeon = nil
  end
end

-- Returns the place of a zone in the list, nil if it is not in there.
local function findZone(zones, name, kind)
  for index, zone in ipairs(zones) do
    if zone.name == name and zone.kind == kind then return index end
  end
end

-- From now on the time belongs to this zone. name: nil for none, during a loading screen or if the game does not tell.
-- kind: nil for an open zone
function ns.enterZone(session, now, name, kind)
  if name and IS_DUNGEON[kind] then -- before the next line, because a session without zones has a last dungeon too
    session.dungeon = { name = name, kind = kind, seconds = session.activeSeconds }
  end
  if not session.zones then return end
  moveClock(session, now)
  session.inZone = nil
  if not name then return end
  session.inZone = findZone(session.zones, name, kind)
  if not session.inZone then
    table.insert(session.zones, { name = name, kind = kind, seconds = 0 })
    session.inZone = #session.zones
  end
end

-- Returns whether the session ends in this zone, so that a new one can begin: in another dungeon or raid than its last
-- one, or in the first one. Changes nothing. name, kind: as for enterZone
function ns.isSplitAt(session, now, name, kind)
  if not name or not IS_DUNGEON[kind] then return false end
  if ns.getSeconds(session, now) < MIN_SECONDS then return false end -- it could not be saved
  local last = session.dungeon
  if last then return last.name ~= name or last.kind ~= kind end
  -- In no dungeon until now, or from an older version. Of such a session each dungeon among its zones counts as the
  -- last one. If it notes no zones, nobody can tell whether it began in this one, and one run must not become two.
  return session.zones ~= nil and not findZone(session.zones, name, kind)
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

-- Returns the sum of the loot by its second prices, with the vendor price where there is none, or nil if there is no
-- such sum. Nobody else may work it out.
-- amounts: a session, or an entry of the gold history. Without secondMore a session has the sum of its vendor prices,
-- and an entry has none.
function ns.getSecondSum(amounts)
  local copper, more = amounts.copper, amounts.secondMore
  if not copper then -- a session
    copper = amounts.coins + amounts.items
    if more == nil then
      more = 0
    end
  end
  if type(more) ~= "number" or more % 1 ~= 0 then return end -- infinity % 1 is no number, so infinity goes too
  local sum = copper + more
  if sum >= 0 and sum <= MAX_SECOND_SUM then return sum end
end

-- The lines. Whoever counts something counts it first and writes its line afterwards, so that an error in here can cost
-- lines and never an amount.

local function readNumber(text, maxDigits)
  if #text <= maxDigits and text:find("^%d+$") then return tonumber(text) end
end

local function readTime(text) return readNumber(text, MAX_TIME_DIGITS) end
local function readAmount(text) return readNumber(text, MAX_DIGITS) end

-- Returns { time, copper, second, count, item, isShare, isWaiting, isLost }, or nil for whatever is no line, also for
-- what is no text.
--   copper: by the vendor price, nil if isWaiting or isLost
--   second: nil without a second price
--   count, item, isWaiting, isLost: nil for coins. isShare: nil for an item
--   isLost: whether the price can no longer come, because an older version has counted the item
function ns.readLine(text)
  if type(text) ~= "string" then return end
  local time, copper, second, count, item = text:match("^(%S+) (%S+) (%S+) (%S+) (.+)$")
  if item then
    local line = {
      time = readTime(time), copper = readAmount(copper), second = readAmount(second), count = readAmount(count),
      item = item, isWaiting = copper == WAITING, isLost = copper == LOST,
    }
    local isPriceKnown = line.copper or line.isWaiting or line.isLost
    local isSecondKnown = line.second or second == NO_SECOND
    return line.time and isPriceKnown and isSecondKnown and line.count and line or nil
  end

  local share = text:match("^(.+) s$")
  time, copper = (share or text):match("^(%S+) (%S+)$")
  if not copper then return end
  local line = { time = readTime(time), copper = readAmount(copper), isShare = share ~= nil }
  return line.time and line.copper and line or nil
end

-- copper, second: for the whole count. In place of copper also WAITING or LOST, and in place of second NO_SECOND.
local function writeItem(time, copper, second, count, item)
  return time .. " " .. copper .. " " .. second .. " " .. count .. " " .. item
end

-- Returns the part of a link from which the game makes a tooltip, or the link itself if it has no such part.
local function getItemPart(link)
  return link:match("|H(.-)|h") or link
end

local function addLine(session, line)
  local lines = session.lines
  table.insert(lines, line)
  if #lines > MAX_LINES then
    table.remove(lines, 1)
    session.isCut = true
  end
  return line
end

-- Gives the lines of an item their value once it is counted. From the newest back, until they are as many as were
-- counted: an item whose price is there at once is always in the last line. If some were cut, it ends at the oldest.
-- price, second: copper for one. second is nil without a second price. changed: gets [old line] = new line
local function fillLines(session, link, count, price, second, changed)
  local lines, item = session.lines, getItemPart(link)
  for place = #lines, 1, -1 do
    local line = lines[place]
    local time, ownCount, ownItem = line:match("^(%d+) %? %S+ (%d+) (.+)$")
    if ownItem == item then
      lines[place] = writeItem(time, price * ownCount, second and second * ownCount or NO_SECOND, ownCount, item)
      changed[line] = lines[place]
      count = count - ownCount
      if count <= 0 then return end
    end
  end
end

-- For the saved session after a login or a reload, before anything is counted. Brings the lines up to date with what
-- an older version may have counted, and leaves out what is damaged, also in the second value. Changes no amount by the
-- vendor price.
function ns.reopenLines(session)
  -- The saved list is taken out first. Should reading it fail, the session goes on with an empty one.
  local saved = session.lines
  session.lines = {}
  session.isCut = session.isCut == true or nil
  session.isUnlisted = session.isUnlisted == true or nil
  session.secondMissed = session.secondMissed == true or nil

  local sum = session.coins + session.items
  local hasOlderCounted = session.listed ~= sum and sum > 0
  local isSecondDamaged = session.secondMore ~= nil and not ns.getSecondSum(session)
  if hasOlderCounted then
    session.isUnlisted = true
  end
  if isSecondDamaged then
    session.secondMore = nil
  end
  if (hasOlderCounted or isSecondDamaged) and session.items > 0 then
    session.secondMissed = true
  end
  session.listed = sum

  local places = {} -- not ipairs, because a damaged list may have holes
  for place in pairs(type(saved) == "table" and saved or {}) do
    if type(place) == "number" then
      table.insert(places, place)
    end
  end
  table.sort(places)
  local waiting = {} -- [item part] = how many wait. Those that have a line are taken off below.
  for link, count in pairs(session.waiting) do
    local item = getItemPart(link)
    waiting[item] = (waiting[item] or 0) + count
  end
  for _, place in ipairs(places) do
    local text = saved[place]
    local line = ns.readLine(text)
    if line then
      if line.isWaiting then
        if waiting[line.item] then
          waiting[line.item] = waiting[line.item] - line.count
        else -- an older version has counted it
          text = writeItem(line.time, LOST, NO_SECOND, line.count, line.item)
        end
      end
      addLine(session, text)
    end
  end

  -- What an older version has looted and could not count waits without a line. If some were cut, nobody can tell.
  for _, count in pairs(waiting) do
    if count > 0 and not session.isCut then
      session.isUnlisted = true
    end
  end
end

-- Counts looted coins. isShare: whether they are the player's share of group coins. time: of the message, in seconds
-- since 1970. Returns the line.
function ns.addCoins(session, copper, isShare, time)
  session.coins = session.coins + copper
  if isShare then
    session.hasShare = true
  end
  session.listed = session.coins + session.items
  return addLine(session, time .. " " .. copper .. (isShare and " s" or ""))
end

-- Puts looted items on the waiting list. Only countWaiting counts them. time: as for addCoins. Returns the line, which
-- waits too.
function ns.addItem(session, link, count, time)
  session.waiting[link] = (session.waiting[link] or 0) + count
  return addLine(session, writeItem(time, WAITING, NO_SECOND, count, getItemPart(link)))
end

-- Counts what an item brings more by its second price. Returns that price, nil if only the vendor price counts.
-- item: one of those that countWaiting has just counted
local function countSecond(session, item, getSecondPrice)
  local price, isOff = nil, true
  if getSecondPrice then
    price, isOff = getSecondPrice(item.link, item.quality, item.bindType)
  end
  if isOff then
    session.secondMissed = true
  end
  if not price then return end

  local before = session.secondMore
  session.secondMore = (before or 0) + (price - item.price) * item.count
  local sum = ns.getSecondSum(session)
  if sum and sum <= MAX_PRICED_SUM then return price end
  session.secondMore = before -- the price is beyond all bounds
end

-- Counts every waiting item that has a price by now and takes it off the list.
-- getPrice(link) returns copper for one item, nil while it is still loading, 0 when there is none, then the quality of
-- the item and how it binds.
-- getSecondPrice(link, quality, bindType) returns the second price of one item, nil for none, and whether the second
-- prices are off. nil in place of the function also means that they are off.
-- Returns whether items grew, and [old line] = new line for the lines that got their value, nil if none did.
function ns.countWaiting(session, getPrice, getSecondPrice)
  -- The item event may fire inside getPrice, and whatever listens to it may change the waiting list.
  -- So the links are copied first, and each count is read only after its price.
  local links = {}
  for link in pairs(session.waiting) do
    table.insert(links, link)
  end

  local itemsBefore, counted = session.items, {}
  for _, link in ipairs(links) do
    local price, quality, bindType = getPrice(link)
    local count = session.waiting[link]
    if price and count then
      session.waiting[link] = nil
      session.items = session.items + price * count
      table.insert(counted, { link = link, count = count, price = price, quality = quality, bindType = bindType })
    end
  end

  -- Only now, when all amounts are counted: nothing that another addon does may cost one.
  session.listed = session.coins + session.items
  local changed = {}
  for _, item in ipairs(counted) do
    local second = countSecond(session, item, getSecondPrice)
    fillLines(session, item.link, item.count, item.price, second, changed)
  end
  return session.items > itemsBefore, next(changed) and changed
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

-- Returns why the session cannot be saved, nil if it can: "tooShort" with less than a minute, else "nothing" if nothing
-- was looted. What the loot is worth does not matter. Only its line tells of an item that no vendor buys. If an older
-- version has looted it and left it waiting, it has none, and isUnlisted tells of it. Changes nothing.
-- A login draws the session before reopenLines has seen to its lines. Until then they may be missing or damaged, and
-- the answer may still change.
function ns.whyNotSaved(session, now)
  if not ns.getPerHour(session, now) then return "tooShort" end
  local hasLine = type(session.lines) == "table" and session.lines[1]
  local hasLoot = session.coins + session.items ~= 0 or hasLine or next(session.waiting) or session.isUnlisted
  if not hasLoot then return "nothing" end
end

-- Returns the session as an entry of the history, or nil and the reason from whyNotSaved.
-- finishedAt, also in seconds since 1970, stands in for a missing startedAt.
-- onlyCoins: whether items are not counted in the language of the game.
-- isSecondOn: whether the second value is on. Then an entry has one also if no item had a second price.
function ns.toEntry(session, now, finishedAt, character, onlyCoins, isSecondOn)
  local reason = ns.whyNotSaved(session, now)
  if reason then return nil, reason end
  local zone, zones = listZones(session, now)
  local secondMore = session.secondMore
  if secondMore == nil and isSecondOn then
    secondMore = 0
  end
  return {
    startedAt = session.startedAt or finishedAt,
    zone = zone, zones = zones,
    character = character,
    seconds = session.activeSeconds, -- up to now, because of listZones
    copper = session.coins + session.items,
    isIncomplete = session.isIncomplete or onlyCoins or next(session.waiting) ~= nil,
    secondMore = secondMore,
    secondMissed = secondMore ~= nil and session.secondMissed or nil,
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

-- Hands the lines of a session that was saved over to its entry.
function ns.moveLines(entry, session)
  if session.lines[1] then
    entry.lines = session.lines
  end
  entry.isCut, entry.isUnlisted = session.isCut, session.isUnlisted
end

-- Only 20 entries of the gold history keep their lines: the newest one, wherever it stands, and the first of the
-- others. Changes nothing else of an entry.
function ns.limitLists(history, newest)
  local count = newest.lines and 1 or 0
  for _, entry in ipairs(history) do
    if type(entry) == "table" and entry.lines and entry ~= newest then
      count = count + 1
      if count > MAX_LISTS then
        entry.lines, entry.isCut, entry.isUnlisted, entry.isDropped = nil, nil, nil, true
      end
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

-- As whyNotSaved, for the XP history: "nothing" without XP, "tooLittle" with less than 1 XP per hour. XP that still
-- waits for its name does not count here.
function ns.whyXPNotSaved(session, now)
  local perHour = ns.getXPPerHour(session, now)
  if not perHour then return "tooShort" end
  if perHour == 0 then return getTotalXP(session) == 0 and "nothing" or "tooLittle" end
end

-- As toEntry, for the XP history, with the reason from whyXPNotSaved. XP that still waits for its name goes to other
-- first, in the session too.
function ns.toXPEntry(session, now, finishedAt, character)
  ns.settleXP(session)
  local reason = ns.whyXPNotSaved(session, now)
  if reason then return nil, reason end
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

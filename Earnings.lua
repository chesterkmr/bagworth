-- Counts what a farming session brought in: its time, its gold per hour and the items waiting for a price.
-- Also decides what the history keeps of it, and reads the messages in which the game reports loot.
-- Pure Lua: no WoW globals here. Time, prices and the client's texts are passed in, so all of it can be tested
-- outside the game.
--
-- A session is { activeSeconds, runningSince, coins, items, waiting, isIncomplete, startedAt, zone }. The game saves
-- it, so it holds only plain values. Amounts are in copper.
-- "now" is in seconds, may have fractions, and comes from a clock that only runs forward during one login.
-- It is unrelated to the clock of the last login, so a saved runningSince is never compared with it.
--   activeSeconds: counted up to runningSince, the moment the clock last started, which is nil while paused
--   waiting: [item link] = count, looted but not in items yet, because the price is still missing
--   isIncomplete: true once some loot could not be counted
--   startedAt, zone: when and where the player pressed Start, in seconds since 1970 and in the language of the game.
--     A session from v0.0.1-alpha has neither.
--
-- The history is a list of { startedAt, zone, character, seconds, copper, isIncomplete }, the last started first.

local _, ns = ...

local SECONDS_PER_HOUR = 3600
local MIN_SECONDS = 60 -- with less, one lucky drop would give an absurd amount per hour
local SILVER, GOLD = 100, 10000 -- in copper

function ns.startSession(now, startedAt, zone)
  return {
    activeSeconds = 0, runningSince = now, coins = 0, items = 0, waiting = {}, isIncomplete = false,
    startedAt = startedAt, zone = zone,
  }
end

-- Returns the counted seconds with their fractions. Whoever shows them rounds down.
function ns.getSeconds(session, now)
  if not session.runningSince then return session.activeSeconds end
  return session.activeSeconds + now - session.runningSince
end

function ns.pauseSession(session, now)
  session.activeSeconds = ns.getSeconds(session, now)
  session.runningSince = nil
end

function ns.resumeSession(session, now)
  session.runningSince = session.runningSince or now
end

-- For logout and reload. runningSince stays set if the session was running, so that reopenSession can tell.
function ns.closeSession(session, now)
  if not session.runningSince then return end
  session.activeSeconds = ns.getSeconds(session, now)
  session.runningSince = now
end

-- For the saved session after a login, which pauses it, or a reload, after which a running one goes on.
function ns.reopenSession(session, now, isReload)
  if session.runningSince then
    session.runningSince = isReload and now or nil
  end
end

-- Returns copper per hour, or nil in the first minute. From 1 gold up it is rounded down to full silver.
function ns.getRate(copper, seconds)
  if seconds < MIN_SECONDS then return end
  local perHour = math.floor(copper * SECONDS_PER_HOUR / seconds)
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

-- Returns the session as an entry of the history, or nil with less than a minute or less than 1 copper per hour.
-- finishedAt, also in seconds since 1970, stands in for a missing startedAt.
-- onlyCoins: whether items are not counted in the language of the game.
function ns.toEntry(session, now, finishedAt, character, onlyCoins)
  local perHour = ns.getPerHour(session, now)
  if not perHour or perHour == 0 then return end
  return {
    startedAt = session.startedAt or finishedAt,
    zone = session.zone,
    character = character,
    seconds = ns.getSeconds(session, now),
    copper = session.coins + session.items,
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

-- Returns the entry with the most copper per hour, among equals the first, and that amount. Nil for an empty list.
function ns.getBest(history)
  local best, bestRate
  for _, entry in ipairs(history) do
    local rate = ns.getRate(entry.copper, entry.seconds)
    if not best or rate > bestRate then
      best, bestRate = entry, rate
    end
  end
  return best, bestRate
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
local function toPatterns(texts, ...)
  local patterns = {}
  for _, name in ipairs({ ... }) do
    for _, form in ipairs(getForms(texts[name])) do
      -- The first step escapes all punctuation, which turns "%s" into "%%s".
      local pattern = form:gsub("%p", "%%%0"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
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
  local ownCoins = toPatterns(texts, "YOU_LOOT_MONEY", "ERR_AUTOLOOT_MONEY_S", "LOOT_MONEY_SPLIT")
  -- Own coins with a second amount, for a guild bank or as a bonus. Tried first, because ownCoins match some of them.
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

  -- Returns the copper the player looted, or nil for a message that does not count.
  -- Returns nil and true for the player's own coins if the message has a second amount or is not fully understood.
  function reader.readCoins(message)
    if matchWhole(message, twoAmounts) then return nil, true end
    local amount = matchWhole(message, ownCoins)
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
    return copper
  end

  return reader
end

-- Counts what a farming session brought in: its time, its gold per hour and the items waiting for a price.
-- Pure Lua: no WoW globals here. Time and prices are passed in, so all of it can be tested outside the game.
--
-- A session is { activeSeconds, runningSince, coins, items, waiting, isIncomplete }. The game saves it, so it
-- holds only plain values. Amounts are in copper.
-- "now" is in seconds, may have fractions, and comes from a clock that only runs forward during one login.
-- It is unrelated to the clock of the last login, so a saved runningSince is never compared with it.
--   activeSeconds: counted up to runningSince, the moment the clock last started, which is nil while paused
--   waiting: [item link] = count, looted but not in items yet, because the price is still missing
--   isIncomplete: true once some loot could not be counted

local _, ns = ...

local SECONDS_PER_HOUR = 3600
local MIN_SECONDS = 60 -- with less, one lucky drop would give an absurd amount per hour
local SILVER, GOLD = 100, 10000 -- in copper

function ns.startSession(now)
  return { activeSeconds = 0, runningSince = now, coins = 0, items = 0, waiting = {}, isIncomplete = false }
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
function ns.getPerHour(session, now)
  local seconds = ns.getSeconds(session, now)
  if seconds < MIN_SECONDS then return end
  local perHour = math.floor((session.coins + session.items) * SECONDS_PER_HOUR / seconds)
  return perHour < GOLD and perHour or perHour - perHour % SILVER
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

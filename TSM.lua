-- Asks the addon TradeSkillMaster, TSM for short, what the items in the bags and looted ones are worth in the auction
-- house, and says whether it has prices at all. The only file that asks TSM or asks the game about it. It draws nothing
-- and listens to nothing: Bags.lua calls it in each scan, before it hands the items on, and Tracker.lua for each looted
-- item that it counts. Both share the prices that are known and the limit of errors. When that is reached, it tells the
-- pages of the options, because nobody else would.
-- Nothing in here may reach the vendor price: every question to TSM goes through ask, which lets no error out.

local _, ns = ...

local NAME = "TradeSkillMaster" -- its folder, by which the game knows it
-- The market value on the realm, and where that is missing the average of the region
local PRICE = "first(DBMarket, DBRegionMarketAvg)"
-- Linen Cloth, Copper Ore, Light Leather and Peacebloom, as TSM names them. It has prices if it has one of these.
local TEST_ITEMS = { "i:2589", "i:2770", "i:2318", "i:2447" }
-- After an error TSM counts its price strings as nested one deeper than they are. At 100 it gives no price any more,
-- also not in its own windows. So we stop long before that.
local MAX_ERRORS = 5

-- All three until the next login or /reload. Only then does TSM read new prices.
local errors = 0
local hasPrices = false -- true once TSM has told the price of a test item. A no is never kept, because TSM may be late.
local prices = {} -- [link] = copper for one item, false for none

-- Calls a function of TSM. Returns what it answers, nil if there is no such function, and whether it raised an error.
-- Looked up at each use, because our files load before those of TSM.
local function ask(name, ...)
  if errors >= MAX_ERRORS then return end
  local func = type(TSM_API) == "table" and TSM_API[name]
  if type(func) ~= "function" then return end

  local hasWorked, answer = pcall(func, ...)
  if hasWorked then return answer end
  errors = errors + 1
  if errors == MAX_ERRORS then -- from now on both switches are gray
    -- Not at once: a page may be asking right now, or looted items may be counted.
    C_Timer.After(0, function() ns.drawOptions() end) -- from Options.lua, which loads later
  end
  return nil, true
end

-- Returns copper for one item, nil if TSM has no price. itemString: the name that TSM gives to the item
local function askPrice(itemString)
  local price = ask("GetCustomPriceValue", PRICE, itemString)
  -- Only a whole number above 0. Infinity % 1 is no number, so infinity is none either.
  if type(price) == "number" and price > 0 and price % 1 == 0 then return price end
end

-- The same by the link of the item, but asks for each link only once. By link and not by number, because TSM may know
-- a price for each suffix.
local function getPrice(link)
  if prices[link] == nil then
    local itemString, hasFailed = ask("ToItemString", link)
    if type(itemString) == "string" then
      prices[link] = askPrice(itemString) or false
    elseif hasFailed then
      prices[link] = false
    end -- else TSM cannot read the link yet, and the next scan asks again
  end
  return prices[link] or nil
end

-- Returns "works", or why there are no prices: "notInstalled", "switchedOff" in the game's list of addons, "notLoaded"
-- for any other reason, such as a version that is out of date, "noPrices", or "failed" after too many errors.
function ns.getTSMState()
  if errors >= MAX_ERRORS then return "failed" end
  if hasPrices then return "works" end

  local _, isLoaded = C_AddOns.IsAddOnLoaded(NAME) -- the first value is also true while it is still loading
  if not isLoaded then
    if not C_AddOns.DoesAddOnExist(NAME) then return "notInstalled" end
    local guid = UnitGUID("player")
    -- The game may not know it or may hide it, and does not take a hidden one back. Only type may touch it before
    -- issecretvalue, which may refuse nil.
    if type(guid) ~= "string" or issecretvalue(guid) then return "notLoaded" end
    local isOff = C_AddOns.GetAddOnEnableState(NAME, guid) == Enum.AddOnEnableState.None
    return isOff and "switchedOff" or "notLoaded"
  end

  for _, itemString in ipairs(TEST_ITEMS) do
    if askPrice(itemString) then
      hasPrices = true
      return "works"
    end
  end
  return errors >= MAX_ERRORS and "failed" or "noPrices" -- the last error may just have come
end

-- Gives the items of a scan their second price, tsmPrice, and the list hasTSM. ns.startBagWatch says what both mean.
-- Soulbound items get none, because nobody can sell them in the auction house, and neither do gray ones.
function ns.addTSMPrices(items)
  if not ns.isTSMOn() or ns.getTSMState() ~= "works" then return end
  for _, item in ipairs(items) do
    if not item.isBound and item.quality and item.quality > Enum.ItemQuality.Poor then
      item.tsmPrice = getPrice(item.link)
    end
  end
  items.hasTSM = ns.getTSMState() == "works" or nil -- once more, because the last error may just have come
end

-- Returns copper for one looted item, nil if it has no second price. Whoever calls it asks first whether TSM has prices
-- and whether the player wants them: this goes by neither of the two switches.
-- quality, bindType: what ns.getVendorPrice returns. Gray items get none, and neither do those that are bound as soon
-- as they are picked up, quest items, and those of which the game does not tell how they bind.
function ns.getSecondPrice(link, quality, bindType)
  local bind = Enum.ItemBind
  local canBeSold = bindType == bind.None or bindType == bind.OnEquip or bindType == bind.OnUse
  if canBeSold and quality and quality > Enum.ItemQuality.Poor then
    return getPrice(link)
  end
end

-- BaggregateDB.tsmPrices: false while the player has switched the second price off. Anything else counts as on.
-- Only for the price row. Tracker.lua has a switch of its own.
function ns.isTSMOn()
  return BaggregateDB.tsmPrices ~= false
end

-- The only place that writes the choice. Whether TSM is there does not matter for it.
function ns.switchTSM(isOn)
  if isOn then
    BaggregateDB.tsmPrices = nil
  else
    BaggregateDB.tsmPrices = false
  end
  ns.scanBags()
end

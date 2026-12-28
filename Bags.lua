-- Reads the player's bags and listens for bag and item data events.
-- The only file that reads bags. It collects items; adding them up belongs to Summary.lua.

local _, ns = ...

local eventFrame = CreateFrame("Frame")
local watchers = {} -- [owner] = callback, empty while nobody watches the bags
local scanQueued = false

-- Item IDs, both emptied by each scan: those that the game had not loaded, and those that arrived since it began.
local missing, arrived = {}, {}

-- [item link] = GetTime() of the frame in which the game was asked for the item and told nothing. For
-- ns.getBagItemInfo.
local unanswered = {}

local queueScan

-- Returns the price of one item in copper, nil while it is still loading, 0 when there is none, its quality, and how
-- it binds, as Enum.ItemBind has it.
function ns.getVendorPrice(link)
  local _, _, quality, _, _, _, _, _, _, _, price, _, _, bindType = C_Item.GetItemInfo(link)
  return price, quality, bindType
end

-- The same for an item in the bags. The scan, the marks of the price row and the signs all want to know it in the same
-- frame. While the game has not loaded it, only the first of them asks, and the others are told the same: nothing.
-- The next change in the bags asks again, also after a failed load: another addon may have made the game load the item
-- in a way that GET_ITEM_INFO_RECEIVED does not tell of.
function ns.getBagItemInfo(link)
  local now = GetTime() -- inferred: the same during a whole frame. If it is not, only more is asked.
  if unanswered[link] == now then return end
  -- Only while the bags are watched, because only then does the event end it. And before the call, because the event
  -- may fire inside it.
  if next(watchers) then
    unanswered[link] = now
  end
  local price, quality, bindType = ns.getVendorPrice(link)
  if price then
    unanswered[link] = nil
  end
  return price, quality, bindType
end

-- Returns what is in one slot of any bag, the keyring included, and nil for an empty slot. Asks for no price.
-- What the game does not tell is nil. While that is the type or the quality, the game loads the item and then fires
-- GET_ITEM_INFO_RECEIVED.
--   count: how many lie in the slot
--   isBound: whether this piece is bound to the character
--   isWearable: whether any character can wear it, only for what the game counts as armor
--   startsQuest: the ID of the quest that the item starts
--   hasNoValue: whether the bags say that the item has no vendor price
function ns.readSlot(bag, slot)
  local slotInfo = C_Container.GetContainerItemInfo(bag, slot)
  if not slotInfo then return end

  local link, quality = slotInfo.hyperlink, slotInfo.quality
  local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
  if not (classID and quality) then
    local _, loadedQuality = ns.getBagItemInfo(link) -- also makes the game load the item
    quality = quality or loadedQuality
  end
  -- The place where an item is worn is the same for every character, so plate in a mage's bag is still armor.
  local isWearable
  if classID == Enum.ItemClass.Armor then
    isWearable = equipLoc ~= "" and not equipLoc:find("^INVTYPE_NON_EQUIP")
  end
  local questInfo = C_Container.GetContainerItemQuestInfo(bag, slot)

  return {
    itemID = slotInfo.itemID,
    link = link,
    name = slotInfo.itemName,
    quality = quality,
    count = slotInfo.stackCount,
    isBound = slotInfo.isBound,
    classID = classID,
    subclassID = subclassID,
    isWearable = isWearable,
    isQuestItem = questInfo.isQuestItem,
    startsQuest = questInfo.questID,
    hasNoValue = slotInfo.hasNoValue,
  }
end

local function scan()
  scanQueued = false
  missing, arrived = {}, {}

  local items = {}
  for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local item = ns.readSlot(bag, slot)
      if item then
        -- Asked for an item without value too, because the answer also tells whether the game has loaded the item.
        local price, quality = ns.getBagItemInfo(item.link)
        if not price then
          missing[item.itemID] = true
        elseif not item.classID then -- loaded just now, inside ns.readSlot, which came too early for the type
          item = ns.readSlot(bag, slot)
        end
        item.bag, item.slot = bag, slot
        item.quality = quality or item.quality
        item.price = item.hasNoValue and 0 or price
        table.insert(items, item)
      end
    end
  end

  -- The item event may fire inside GetItemInfo, and whatever else listens to it may have stopped the last watch.
  if not next(watchers) then return end

  -- An event inside GetItemInfo comes before its item is in "missing", so the handler did not queue a scan.
  for itemID in pairs(missing) do
    if arrived[itemID] then
      queueScan()
    end
  end

  ns.addTSMPrices(items)
  for _, callback in pairs(watchers) do
    callback(items)
  end
end

-- Joins everything that happens in one frame into one scan on the next.
function queueScan()
  if scanQueued then return end
  scanQueued = true
  C_Timer.After(0, function()
    -- False when the last watch was stopped or another scan ran in the meantime.
    if scanQueued then
      scan()
    end
  end)
end

-- Never scans itself, because it may be running inside a scan.
eventFrame:SetScript("OnEvent", function(_, event, itemID, success)
  if event == "BAG_UPDATE" then
    queueScan()
  elseif success then
    unanswered = {}
    arrived[itemID] = true
    if missing[itemID] then
      queueScan()
    end
  end
end)

-- Scans at once, then again after every change, and calls callback(items) after each scan. Several owners can watch at
-- the same time, each with one callback. One scan serves all of them, also the first one of a new owner.
-- owner: anything that is only theirs, such as their window
-- items: list of what ns.readSlot returns, in the order of the bags, each with three fields more: bag, slot, and price,
-- which is copper for one item, nil while it is still loading, 0 when there is none.
-- quality can be nil unless price is above 0.
-- The list also has hasTSM: true while the second price is on and TradeSkillMaster has prices, else nil. Only with it
-- does tsmPrice of an item count: copper for one item, nil if it has no such price or is left out.
function ns.startBagWatch(owner, callback)
  watchers[owner] = callback
  eventFrame:RegisterEvent("BAG_UPDATE")
  eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
  scan()
end

function ns.stopBagWatch(owner)
  watchers[owner] = nil
  if not next(watchers) then
    scanQueued = false
    unanswered = {}
    eventFrame:UnregisterAllEvents()
  end
end

-- Scans at once if anybody watches the bags. For a setting that changes what a scan hands on.
function ns.scanBags()
  if next(watchers) then
    scan()
  end
end

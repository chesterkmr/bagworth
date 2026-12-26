-- Reads the player's bags and listens for bag and item data events.
-- The only file that reads bags. It collects items; adding them up belongs to Summary.lua.

local _, ns = ...

local eventFrame = CreateFrame("Frame")
local onItems -- set while the bags are watched
local scanQueued = false

-- Item IDs, both emptied by each scan: those it got no price for, and those that arrived since it began.
local missing, arrived = {}, {}

local queueScan

-- Returns the price of one item in copper, nil while it is still loading, 0 when there is none, and its quality.
function ns.getVendorPrice(link)
  local _, _, quality, _, _, _, _, _, _, _, price = C_Item.GetItemInfo(link)
  return price, quality
end

-- Returns what is in one slot of any bag, the keyring included, and nil for an empty slot. Asks for no price.
-- What the game does not tell is nil. While that is the type or the quality, the game loads the item and then fires
-- GET_ITEM_INFO_RECEIVED.
--   count: how many lie in the slot
--   isBound: whether this piece is bound to the character
--   isWearable: whether any character can wear it, only for what the game counts as armor
--   startsQuest: the ID of the quest that the item starts
function ns.readSlot(bag, slot)
  local slotInfo = C_Container.GetContainerItemInfo(bag, slot)
  if not slotInfo then return end

  local link, quality = slotInfo.hyperlink, slotInfo.quality
  local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
  if not (classID and quality) then
    local _, _, loadedQuality = C_Item.GetItemInfo(link) -- also makes the game load the item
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
  }
end

local function scan()
  scanQueued = false
  missing, arrived = {}, {}

  local items = {}
  for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local slotInfo = C_Container.GetContainerItemInfo(bag, slot)
      if slotInfo then
        local price, quality = 0, slotInfo.quality
        if not slotInfo.hasNoValue then
          price, quality = ns.getVendorPrice(slotInfo.hyperlink)
          if not price then
            missing[slotInfo.itemID] = true
          end
        end
        table.insert(items, {
          bag = bag,
          slot = slot,
          quality = quality,
          count = slotInfo.stackCount,
          price = price,
          icon = slotInfo.iconFileID,
        })
      end
    end
  end

  -- The item event may fire inside GetItemInfo, and whatever else listens to it may have stopped the watch.
  if not onItems then return end

  -- An event inside GetItemInfo comes before its item is in "missing", so the handler did not queue a scan.
  for itemID in pairs(missing) do
    if arrived[itemID] then
      queueScan()
    end
  end

  onItems(items)
end

-- Joins everything that happens in one frame into one scan on the next.
function queueScan()
  if scanQueued then return end
  scanQueued = true
  C_Timer.After(0, function()
    -- False when the watch was stopped or another scan ran in the meantime.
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
    arrived[itemID] = true
    if missing[itemID] then
      queueScan()
    end
  end
end)

-- Scans at once, then again after every change, and calls callback(items) after each scan.
-- items: list of { bag, slot, quality, count, price, icon } in the order of the bags.
-- price is copper for one item, nil while it is still loading, 0 when there is none.
-- quality can be nil unless price is above 0.
function ns.startBagWatch(callback)
  onItems = callback
  eventFrame:RegisterEvent("BAG_UPDATE")
  eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
  scan()
end

function ns.stopBagWatch()
  onItems = nil
  scanQueued = false
  eventFrame:UnregisterAllEvents()
end

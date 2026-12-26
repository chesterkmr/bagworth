-- Tells which of ten types an item has.
-- Pure Lua: no WoW globals here, so the order of the types can be tested outside the game.

local _, ns = ...

-- The game's numbers, from Enum.ItemClass and Enum.ItemMiscellaneousSubclass (Resources/LuaEnum.lua:4653 and 5012 in
-- the client dump), and Poor from Enum.ItemQuality.
local ARMOR, KEY, MISCELLANEOUS = 4, 13, 15
local MISCELLANEOUS_JUNK, MISCELLANEOUS_REAGENT = 0, 1
local POOR = 0

-- The type by the class of the item. A class that is missing here is "other".
local TYPES = {
  [0] = "usable", -- Consumable
  [1] = "bag", -- Container
  [2] = "weapon", -- Weapon
  [ARMOR] = "armor",
  [5] = "material", -- Reagent
  [6] = "weapon", -- Projectile
  [7] = "material", -- Tradegoods
  [9] = "recipe", -- Recipe
  [11] = "bag", -- Quiver
  [12] = "quest", -- Questitem
  [KEY] = "key",
}

-- item: what ns.readSlot returns.
-- Returns "key", "quest", "weapon", "armor", "usable", "material", "recipe", "bag", "junk" or "other", and nil while
-- the class or the quality is not known.
function ns.getItemType(item)
  local class, subclass = item.classID, item.subclassID
  if not class or not item.quality then return end

  -- A key of a quest stays a key. Everything else that has to do with a quest is "quest", whatever it is besides.
  if class ~= KEY and (item.isQuestItem or item.startsQuest) then return "quest" end

  -- The game counts a few things as armor that are used up and cannot be worn, such as a Mana Agate.
  if class == ARMOR and not item.isWearable then return "usable" end

  if class == MISCELLANEOUS and subclass == MISCELLANEOUS_REAGENT then return "material" end
  if class == MISCELLANEOUS and subclass == MISCELLANEOUS_JUNK and item.quality == POOR then return "junk" end
  return TYPES[class] or "other"
end

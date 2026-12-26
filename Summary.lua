-- Turns a list of items into vendor value totals, one for all and one for each sign of the price row. Also shares out
-- the bar of the gold tracker.
-- Pure Lua: no WoW globals here, so the money maths can be tested outside the game.

local _, ns = ...

-- The least a value above 0 gets of the bar, so that a tiny share can still be seen.
local MIN_SHARE = 0.03

-- Returns the part of the bar for each value, in the same order. They add up to 1, or are all 0 if every value is 0.
function ns.getShares(values)
  local total = 0
  for _, value in ipairs(values) do
    total = total + value
  end

  local shares, shareSum = {}, 0
  for index, value in ipairs(values) do
    shares[index] = value > 0 and math.max(value / total, MIN_SHARE) or 0
    shareSum = shareSum + shares[index]
  end
  if shareSum > 0 then
    for index, share in ipairs(shares) do
      shares[index] = share / shareSum
    end
  end
  return shares
end

-- key: nil or false for a group that the item does not belong to
local function addToGroup(groups, key, item, value)
  if not key then return end
  local group = groups[key] or { value = 0, items = {} }
  groups[key] = group
  group.value = group.value + value
  table.insert(group.items, item)
end

-- Adds up what the signs of the price row stand for. items: list of { quality, kind, mark, count, price }.
--   quality: nil if it is not known
--   kind: what ns.getSign says, nil while the type is not known
--   mark: "boe", "bound", or nil for none
--   price: copper for one item, nil while it is still loading, 0 when there is none
-- Returns { total, loading, count, groups }:
--   loading: number of stacks without a price yet
--   count: number of all stacks
--   groups: [key] = { value, items }, missing for a group without items. The keys are the numbers of the qualities, the
--     kinds and the marks. An item is in every group that it belongs to, also without a price.
function ns.sumUp(items)
  local total, loading, groups = 0, 0, {}
  for _, item in ipairs(items) do
    local value = (item.price or 0) * item.count
    total = total + value
    if not item.price then
      loading = loading + 1
    end
    addToGroup(groups, item.quality, item, value)
    addToGroup(groups, item.kind, item, value)
    addToGroup(groups, item.kind == "leftover" and "quest", item, value)
    addToGroup(groups, item.mark, item, value)
  end
  return { total = total, loading = loading, count = #items, groups = groups }
end

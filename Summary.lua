-- Turns a list of items into vendor value totals per quality.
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

-- items: list of { quality, count, price, icon }. price is copper for one item, nil while it is
-- still loading, 0 when there is none. quality can be nil unless price is above 0.
-- hiddenQualities: [quality] = true for each quality that is switched off.
-- Returns { rows, total, loading, message }:
--   rows: { quality, value, share, icon, items } from Poor upward; all shares add up to 1
--     items: the items counted in value, the same tables that were passed in
--   loading: number of stacks without a price yet
--   message: "empty", "noPrice", "allHidden", or nil when there are rows or something is loading
function ns.summarize(items, hiddenQualities)
  local rows, rowByQuality, bestStackValue = {}, {}, {}
  local total, loading = 0, 0
  local hasHiddenValue = false

  for _, item in ipairs(items) do
    local quality, price = item.quality, item.price
    if not price then
      loading = loading + 1
    elseif price > 0 and hiddenQualities[quality] then
      hasHiddenValue = true
    elseif price > 0 then
      local row = rowByQuality[quality]
      if not row then
        row = { quality = quality, value = 0, items = {} }
        rowByQuality[quality] = row
        bestStackValue[quality] = 0
        table.insert(rows, row)
      end

      local stackValue = price * item.count
      row.value = row.value + stackValue
      table.insert(row.items, item)
      total = total + stackValue
      if stackValue > bestStackValue[quality] then
        bestStackValue[quality] = stackValue
        row.icon = item.icon
      end
    end
  end

  table.sort(rows, function(left, right) return left.quality < right.quality end)

  local values = {}
  for index, row in ipairs(rows) do
    values[index] = row.value
  end
  for index, share in ipairs(ns.getShares(values)) do
    rows[index].share = share
  end

  local message
  if #rows == 0 and loading == 0 then
    if #items == 0 then
      message = "empty"
    elseif hasHiddenValue then
      message = "allHidden"
    else
      message = "noPrice"
    end
  end

  return { rows = rows, total = total, loading = loading, message = message }
end

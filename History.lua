-- The history of the gold tracker: what is its own in the window of HistoryWindow.lua, which draws the entries and
-- deletes them. Here are its texts, gold per hour in two columns of coins, what the tooltip says of an incomplete
-- entry, and colorblind mode, which changes the coins. The list is BaggregateDB.history, which Tracker.lua fills.

local _, ns = ...
local sizes = ns.sizes

local smallerCoinWidth -- of the right column, set at every drawing

-- Returns the texts of the two columns: the larger coin and the next smaller one.
local function splitRate(rate)
  local larger = rate >= COPPER_PER_GOLD and COPPER_PER_GOLD or COPPER_PER_SILVER
  return ns.coinText(rate - rate % larger), ns.coinText(rate % larger)
end

local function getAmountHeight() return ns.scale(sizes.ROW_TEXT) end -- of its letters

-- HistoryWindow.lua says what each field is for.
local history = ns.createHistory({
  name = "BaggregateHistory",
  question = "BAGGREGATE_DELETE_SESSION",
  questionText = "Delete this session?\n%s, %s per hour",
  nothingSaved = "No sessions yet. Reset in the gold tracker saves one.",
  columns = {},
  marksIncomplete = true,
  setButton = ns.setHistoryButton,
  getEntries = function() return BaggregateDB.history end,
  startDrawing = function(entries, ruler)
    smallerCoinWidth = ns.measureSums(ruler, getAmountHeight(), {
      GetMoneyString(sizes.WIDEST_TWO_DIGITS * COPPER_PER_SILVER), GetMoneyString(sizes.WIDEST_TWO_DIGITS),
    })
    return "Best Gold per Hour", ns.getBest(entries)
  end,
  isCompared = function() return true end, -- so there is a best entry as soon as one is saved
  getRate = function(entry) return ns.getRate(entry.copper, entry.seconds) end,
  formatRate = function(rate) return GetMoneyString(rate, true) end,
  createAmount = function(row)
    row.largerCoin = row:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")
    row.smallerCoin = row:CreateFontString(nil, "ARTWORK", "BaggregateFontNumber")
  end,
  getAmountWidth = function(rate, ruler)
    local largerCoin = splitRate(rate)
    return ns.measureSums(ruler, getAmountHeight(), { largerCoin }) + sizes.GAP_BETWEEN_COINS + smallerCoinWidth
  end,
  drawAmount = function(row, rate, middle)
    local largerCoin, smallerCoin = splitRate(rate)
    row.smallerCoin:SetText(smallerCoin)
    ns.hangSum(row.smallerCoin, getAmountHeight(), "RIGHT", row, "TOPRIGHT", -sizes.ROW_OVERHANG, -middle)
    row.largerCoin:SetText(largerCoin)
    ns.hangSum(row.largerCoin, getAmountHeight(), "RIGHT", row, "TOPRIGHT",
      -sizes.ROW_OVERHANG - smallerCoinWidth - sizes.GAP_BETWEEN_COINS, -middle)
  end,
  needsTooltip = function(entry) return entry.isIncomplete end,
  writeTooltip = function(_, isBelowPlaces)
    local note = "Incomplete: some loot was not counted."
    if isBelowPlaces then
      ns.addNotes({ note })
    else
      GameTooltip_SetTitle(GameTooltip, note)
    end
  end,
})

ns.toggleHistory, ns.closeHistory, ns.showSaved = history.toggle, history.close, history.showSaved

-- The owner is the window. It comes as the first argument, which update must not take for keepsPlace.
CVarCallbackRegistry:RegisterCallback("colorblindMode", function() history.update() end, history.window)

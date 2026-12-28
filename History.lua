-- The history of the gold tracker: what is its own in the window of HistoryWindow.lua, which draws the entries and
-- deletes them. Here are its texts, gold per hour in two columns of coins, the second value and the notes in the
-- tooltip, the click that shows the loot of an entry in the window of LootWindow.lua, and colorblind mode, which
-- changes the coins. The list is BaggregateDB.history, which Tracker.lua fills.

local _, ns = ...
local sizes = ns.sizes

local smallerCoinWidth -- of the right column, set at every drawing

-- Returns the texts of the two columns: the larger coin and the next smaller one. 0 is "0" with the copper coin.
local function splitRate(rate)
  if rate == 0 then return "", GetMoneyString(0, true) end
  local larger = rate >= COPPER_PER_GOLD and COPPER_PER_GOLD or COPPER_PER_SILVER
  return ns.coinText(rate - rate % larger), ns.coinText(rate % larger)
end

local function getAmountHeight() return ns.scale(sizes.ROW_TEXT) end -- of its letters

local function formatRate(rate) return GetMoneyString(rate, true) end

-- What stands in the tooltip below the places: the second value, the notes, what such a value is and where it comes
-- from, and what a click does, with a gap between them.
local function writeTooltip(entry, isBelowPlaces)
  local isBelowPart = isBelowPlaces
  local function beginPart()
    if isBelowPart then
      GameTooltip_AddBlankLineToTooltip(GameTooltip)
    end
    isBelowPart = true
  end

  local notes = {}
  if entry.isIncomplete then
    table.insert(notes, "Incomplete: some loot was not counted.")
  end
  local second = ns.hasSecondValue() and ns.getSecondSum(entry)
  if second then
    beginPart()
    ns.addAmount("Auction Value per Hour", formatRate(ns.getRate(second, entry.seconds)))
    if entry.secondMissed then
      table.insert(notes, ns.SECOND_MISSED)
    end
  end
  if #notes > 0 then
    beginPart()
    for _, text in ipairs(notes) do
      GameTooltip_AddHighlightLine(GameTooltip, text)
    end
  end
  if second then
    beginPart()
    ns.addAuctionNote()
  end
  beginPart()
  GameTooltip_AddInstructionLine(GameTooltip, ns.isLootOpen(entry) and "<Click to hide loot>" or "<Click to show loot>")
end

-- HistoryWindow.lua says what each field is for.
local history = ns.createHistory({
  name = "BaggregateHistory",
  question = "BAGGREGATE_DELETE_SESSION",
  questionText = "%s, %s per hour",
  ask = function(entry)
    return entry.lines and "Delete this session and its loot list?" or "Delete this session?"
  end,
  nothingSaved = "No sessions yet. Press Reset to end and save one.",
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
  formatRate = formatRate,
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
  needsTooltip = function() return true end,
  writeTooltip = writeTooltip,
  -- What these four call is from LootWindow.lua, which loads later.
  hangsLeft = function(window) return ns.isLootRightOf(window) end,
  click = function(entry, window) ns.toggleLoot(window, entry) end,
  isOpen = function(entry) return ns.isLootOpen(entry) end,
  onDelete = function(entry) ns.closeLoot(entry) end,
})

ns.toggleHistory, ns.closeHistory, ns.showSaved = history.toggle, history.close, history.showSaved
ns.markLoot = history.markOpen

-- The owner is the window. It comes as the first argument, which update must not take for keepsPlace.
CVarCallbackRegistry:RegisterCallback("colorblindMode", function() history.update() end, history.window)

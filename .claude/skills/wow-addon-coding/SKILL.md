---
name: wow-addon-coding
description: Lua 5.1 and WoW API coding rules for the Baggregate addon on the WoW Forever client, covering globals, bag scanning, vendor sell price lookup, items that are still loading, events, frames, taint, combat lockdown, secret values, and tests that run outside the game. Use when writing, reviewing or fixing any .lua file, calling a WoW API, handling an event, hooking Blizzard code, or adding a test.
---

# Baggregate Lua and WoW API rules

Covers what is written inside a `.lua` file. What the player sees is in `wow-addon-design`. TOC, API lookup, in-game testing and release are in `wow-addon-development`.

Read [references/forever-api.md](references/forever-api.md) before calling a WoW API. If a name is not in it, look it up as `wow-addon-development` describes, then add it there with its source.

## Language

- Lua 5.1. There is no `goto`, `//`, bitwise operator, `require`, `io` or `os` in the game. `luajit` accepts `goto`, so `tests/toc_test.lua` does not catch it.
- `condition and a or b` gives `b` when `a` is false or nil. Use `if` when `a` can be either.

## Globals and files

- Share between files only through the addon table: `local _, ns = ...` at the top of the file. Name the first value `addonName` only where it is used, or `luacheck` complains.
- Make everything `local`. The only globals we create are the slash command, the frame name of each window and of the price row, the two SavedVariables tables, the five fonts of `Fonts.xml` (`BaggregateFontNormal`, `BaggregateFontHighlight`, `BaggregateFontHighlightSmall`, `BaggregateFontDisable`, `BaggregateFontNumber`), and the three functions that the TOC names for the entry at the minimap: `BaggregateMinimapClick`, `BaggregateMinimapEnter` and `BaggregateMinimapLeave`. All of them start with `Baggregate` or `SLASH_BAGGREGATE`.
- Lua allows 200 locals at a time at the top level of a file. With one too many it does not load, and the addon does not work. At its end `LootWindow.lua` holds 111, `PriceRow.lua` 97, `Options.lua` 95, `UI.lua` 92 and `Tracker.lua` 77. Measured on 2026-12-27, with groups 1 to 3 of `name-auction-prices` built and the strip in the price row made lower, by adding locals to a copy, with LuaJIT. What counts are the locals above a place that are still alive there: those of a `do ... end` block count while it is open and cost nothing below its `end`. `tests/toc_test.lua` fails if there is one too many.
- When `luacheck` reports an unknown WoW global, confirm it exists on Forever before adding it to `.luacheckrc`.
- Keep `Summary.lua`, `RowLayout.lua`, `Earnings.lua` and `ItemTypes.lua` free of WoW globals, so that they can be tested outside the game. The first takes a list of items and returns the sums of the price row, by the vendor price and by the second price. It adds up what it gets: which items have a second price is decided in `TSM.lua`. `RowLayout.lua` gets widths, scales and edges and returns places, and it counts the coins in the text of a sum. `Earnings.lua` gets the time, the present zone, the readings of the XP bar, the present level, the client's texts and the lookups of both prices passed in. `ItemTypes.lua` takes what `ns.readSlot` returns and says which of ten types the item has.
- Only `TSM.lua` calls the addon TradeSkillMaster, TSM for short, and asks the game about it. It draws nothing and listens to nothing: `Bags.lua` calls its `ns.addTSMPrices(items)` in each scan, `Tracker.lua` its `ns.getSecondPrice(link, quality, bindType)` for each looted item that it counts, and both pages of the options ask `ns.getTSMState()` at each drawing. The one thing it does by itself: with the fifth error of TSM it has these pages drawn on the next frame, with `ns.drawOptions()`. See "Other addons".
- **The words for the prices from TradeSkillMaster stand only in `UI.lua`:** `ns.AUCTION`, `ns.NO_PRICE`, `ns.SECOND_MISSED`, `ns.CREDIT` and `ns.AUCTION_OF_LOOT`. What only one file shows stays in that file, such as the two sentences of the price row (decision 1 of `name-auction-prices`). "TSM" is a word for the code, for what is saved and for these files. The player never reads it.
- Only `Bags.lua` reads what is in a slot, and it still is the only one that asks the game for item prices. Whoever else wants to know what a slot holds calls its `ns.readSlot(bag, slot)`, which asks for no price. Whoever wants all items with their prices watches the bags, see "Events". Two more files listen to `BAG_UPDATE`, each for a question of its own: `Signs.lua` while a bag window is visible and the signs are on, `Leftovers.lua` while something is noted. Item events also go to `Signs.lua`, at the same times as `BAG_UPDATE`, to `Tracker.lua`, but only while a looted item waits for its price, and to `LootWindow.lua`, but only while its window is open and an item in sight lacks its name.
- Only `Leftovers.lua` asks the game about quests and decides what a finished quest has left in the bags. The one exception: `XP.lua` hears of `QUEST_TURNED_IN` for its amounts. `Leftovers.lua` creates nothing visible: `Signs.lua` asks its `ns.getLeftover(item)`. See "Left over items".
- `GuardList.lua` only holds item numbers. Only `Leftovers.lua` asks it.
- Only `XP.lua` reads XP, level and rested XP. The one exception: `XPHistory.lua` reads the level too, at every drawing, because the present level decides which sessions are compared.
- Only `Zones.lua` asks where the player is. Both trackers call its `ns.getZone()` while their own session runs: at Start, at Resume, after a loading screen and when the zone changes.
- Only `moveClock` in `Earnings.lua` counts time into `activeSeconds`, because it gives the same seconds to the present zone. With a second place that does it, the zones would no longer add up to the length of the session. "Zone" in the code also means a dungeon, a raid or a battleground, because "place" means where a window stands.
- `LootWindow.lua` only reads: it never writes a session or an entry. `Tracker.lua` is the only owner of the running session, and `ns.getGoldSession()` hands it out for reading. See "The list of loot and the second value".
- Only `UI.lua`, `Highlight.lua`, `Signs.lua`, `PriceRow.lua`, `BagButton.lua`, `Tracker.lua`, `HistoryWindow.lua`, `History.lua`, `XP.lua`, `XPHistory.lua`, `LootWindow.lua` and `Options.lua` create anything visible. What several windows draw alike comes from `UI.lua`, also the frame of every window with a list, `ns.createListWindow(name)`. What only the two histories share comes from `HistoryWindow.lua`, and with it how a place, a day and the other facts of a session look, which the list of loot shows too. Circles and pictures of the signs come from `Signs.lua`, for the slots, for the price row and for its page. `UI.lua` looks at the game's bag windows, but never at what is in the bags. It hands out the list of these windows as `ns.bagWindows`.
- `BagButton.lua` only creates the two buttons in the title bars of the bag windows. Do not move them into another file: `tests/highlight_test.lua` stops at any frame that `UI.lua`, `Highlight.lua` or `PriceRow.lua` creates inside a bag window.
- `Options.lua` only shows and writes what is chosen. What a setting does stands in the file of what it changes. It has two pages: every function that makes a part gets the page it works on, and `ns.drawOptions()` draws the one that is visible. "All Settings" of the game calls `OnDefault` of both, also of the page that is not visible.

## Read the bags

```lua
missing, arrived = {}, {} -- locals of the file, because the event handler uses them too
for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
  for slot = 1, C_Container.GetContainerNumSlots(bag) do
    local item = ns.readSlot(bag, slot)
    if item then
      local price, quality = ns.getVendorPrice(item.link) -- returns 11 and 3 of C_Item.GetItemInfo, then 14 for looted items
      if not price then
        missing[item.itemID] = true -- see "Items that are still loading"
      elseif not item.classID then -- loaded just now, too late for the type
        item = ns.readSlot(bag, slot)
      end
      item.bag, item.slot, item.quality = bag, slot, quality or item.quality
      item.price = item.hasNoValue and 0 or price
      -- Hand over every item. item.price == nil: still loading. 0: no price.
      -- Otherwise the stack is worth item.price * item.count.
    end
  end
end
ns.addTSMPrices(items) -- once for each scan, right before the list goes to those who watch the bags
```

- The range is the backpack, four bags and the reagent bag. The bank starts after it and the keyring is -1, so neither is read.
- An empty slot returns nothing.
- `ns.getVendorPrice` has a third value, how the item binds, return 14 of the same call. A scan does not need it: an item in a slot tells whether it is bound. The gold tracker does, because a looted item is only a link.
- An item with `hasNoValue` is handed over with a price of 0. If it were skipped, bags that hold only such items would count as empty, and it would not light up. Its price is asked for all the same: the answer also tells whether the game has loaded the item, and only then its mark is known. It never counts as loading.
- Take `quality` from `C_Item.GetItemInfo`. The one in `slotInfo` can be nil, so it only serves until the item is loaded. For a sign it is the other way round, because a sign needs no price: `ns.readSlot` takes the one of the slot, and asks `GetItemInfo` only if that is nil or if `GetItemInfoInstant` does not tell the type: only `GetItemInfo` makes the game load the item.
- Take the count from `slotInfo.stackCount`. Return 8 of `C_Item.GetItemInfo` is the largest possible stack, not the count.
- Pass the hyperlink, not the item ID. The link describes this exact item, including a random suffix that may change its price (inferred, not confirmed).
- `sellPrice` is in copper, for one item.
- **The second price:** `ns.addTSMPrices` gives an item the field `tsmPrice`, copper for one, and leaves it out if the item has none or does not count: soulbound, gray, or of a quality that is not known yet. The list gets `hasTSM = true` while the second price is on and TSM has prices, also an empty one. **Only `hasTSM` says whether there is a second price, never a `tsmPrice`:** in the scan in which TSM fails for the fifth time, some items keep theirs, and `hasTSM` is missing already. `ns.sumUp` returns it too, beside `tsmTotal` and the `tsmValue` of each group.

## Items that are still loading

- `C_Item.GetItemInfo` returns nothing until the client has the item. That means unknown, never zero. Hand the item over as pending, without a price, so that the price row can say "Loading...".
- Let the event queue a scan only for an item whose price is missing, not for every item that was asked for. It might also fire for items the client already has, and then each scan would queue the next.
- Keep two sets of item IDs and empty both when a scan starts: `missing`, those whose call gave no price, and `arrived`, those the event reported with `success`. One item ID can fill several slots, so never count slots.
- The handler puts the ID into `arrived` and queues a scan if it is in `missing`. A scan queues another at its end if an ID is in both: `GET_ITEM_INFO_RECEIVED` is marked synchronous, so it might fire inside the call, before the ID is in `missing`.
- The same call starts the load. `GET_ITEM_INFO_RECEIVED` reports the end with `itemID, success`. Do not also call `C_Item.RequestLoadItemDataByID`: it answers with a different event.
- Never scan in the handler itself: it might be running inside a scan.
- Do not rescan when `success` is false. The rescan would ask for the same item again and could repeat forever. Leave the item pending.
- `Signs.lua` keeps two sets of its own in the same way, for items whose type or quality is missing. Their slot has no sign until then, never a guessed one. An unbound weapon or piece of armor of which the game does not know how it binds counts as loading too, although its sign is there: only its mark is missing.

## The list of loot and the second value

`Tracker.lua` hears the messages, `Earnings.lua` counts and writes the lines, `LootWindow.lua` shows them. The head of `Earnings.lua` says what the fields hold. The reasons are in decisions 1 to 15 of `extend-gold-tracker`.

- **The order is the protection.** For each message the amounts come first, then the second value and the lines, after **all** prices of the message, then the drawing of the tracker, and the window with the list last. So an error costs what stands behind it and never an amount. Put nothing new between a message and its amount, and no `pcall` around any of it. Two lines are written earlier than this says, and neither can cost an amount:
  - `ns.addItem` writes the line with "?" at the message, before `items` grows. `waiting` holds the item already, and the next count brings it.
  - Reset counts what waits first, and that fills the lines of items whose price has just come, before the entry is made. Should that fail, the session is still there with these items counted, and the next Reset saves it. Its lines are handed to the entry only once that is in the history.
- **A sum never comes from the lines.** They can be cut, dropped, damaged or missing, and the sum counts everything all the same.
- **A line is one text, and only `Earnings.lua` writes and reads one,** with `ns.addCoins`, `ns.addItem`, `ns.countWaiting` and `ns.readLine`. The last one returns nil for whatever it does not understand, and whoever goes over lines takes only what it does. The lines of a session are checked once after a login, those of an entry never.
- **The place in the list is the order, never the time,** because the clock of the game may go back.
- **Missing fields are normal.** Every new field of a session or an entry is missing in those of an older version. So `isUsable` in `Tracker.lua` asks for none of them, or an update would lose sessions. Whether an older version has counted in between is told by `listed`, the same trick as `zonedSeconds`.
- **The second value is saved as a difference,** `secondMore`: how much more than at a vendor. Only `ns.getSecondSum(amounts)` makes a sum of it, for a session and for an entry. So it can never lag behind the vendor amounts, whatever an older version or a pause of TSM leaves out. Never save a second sum. It has two limits (decision 3): a price of TSM that would lift the sum above 100,000,000 gold is refused, and only a sum above twice that counts as damaged, because usual loot may lift it further.
- **Two questions, and they are not the same:** `ns.hasSecondValue()` says whether the second value is shown, and a yes stays until the next login, `/reload` or click on the switch. Whether an item gets a second price is asked anew for each one. After TSM's fifth error the first is still yes and the second no.
- **The elements of the list are tables,** `{ line = text }` or `{ day = text }`, and not the texts themselves. The game keeps a row with its element only if all elements are tables. With texts each loot would draw all rows anew and end the tooltip.
- **Which lines are new, the window finds out by itself,** with the second value of `ns.getGoldSession()`: how many lines were written since the login. The number of lines in the session does not tell it, because it stands still at 1,000. So `ns.followLoot(changed)` gets no line.
- **While the player reads, nothing in the list may change its place** (`isReading`): not a row, not a column, not the tooltip. What would move something sets `isOutdated` and waits for `queueUpdate`. A list without a line has nothing to move, so there new lines come in at once.
- **One loot message costs the same with 1 line and with 1,000.** `tests/loot_test.lua` counts rows, widths and frames. Ask for a width by the form of a sum and never for each line: all digits are equally wide in this font.
- **Whenever the list hears of a change, the client goes over all of its elements,** also over the 990 out of sight. So all that comes in at once is one change (`letIn`): it is put into the table behind the provider, and only the element on top goes in with `InsertAtIndex`, last. And the rows are made from the template in `LootWindow.xml`, not from "Frame", because about a plain type the client asks anew for each element. `tests/loot_test.lua` counts this too: `takeCost` in `tests/own_frames.lua` counts as the client's own code does (decisions 13 and 14).
- **A row that takes a click and still drags the window** (`takeClicks` in `HistoryWindow.lua`) is a `Button` that hands `OnDragStart` and `OnDragStop` on to the scripts of its window. It notes whether something was dragged since the last press, because nobody knows whether the client sends a click after a drag that ends on the same row. And it ends the drag in its `OnHide`.
- **Ask for the edges of a window only once it has its size and its place.** `Show()` runs `OnShow`, and `ns.placeWindow` comes after it. So `ns.toggleLoot` calls `ns.markLoot()` once more at its end: the tooltip of a history row goes by where the list stands (`ns.isLootRightOf`).

## Left over items

An item with the check may be destroyed by the player, and a wrong check can cost them a quest. **So where the game does not say something for certain, there is no check.** What counts as left over is in decisions 11 to 16 of `mark-item-types`.

- **Every check needs the guard list.** `ns.getLeftover` asks it first, and `noteItems` too, because it knows quests that the player has not met yet. It has two groups: items that several quests name, and items that start a daily or weekly quest. Never take a number off by hand. If a player reports a check on an item that a quest still needs, add its number at once, and change the numbers that `tests/leftovers_test.lua` checks the list with. `guard-list.md` of that change says how the list was counted, and how to count anew, for example before a release that comes much later.
- **An empty list of objectives has three meanings:** the quest has none, its data is not loaded, or a loading screen is on. Only the first one means that the quest asks for nothing. A failed quest may be a fourth. `forever-api.md` tells them apart, under "What a quest in the log asks for".
- **Whether a goal already has the name of its item is told by its letters** (`isNameless`), not by a list of the signs around a count. Such a list has to know every sign of every language: the wide colon and brackets of the Chinese texts were missing in the first one, so `：0/8` counted as a name, and a check could have come. Now a sign that nobody has thought of leads to no check.
- **Whether a quest is done says only `C_QuestLog.IsQuestFlaggedCompleted`,** asked at every drawing. Do not wait for an event after a turn-in: `QUEST_TURNED_IN` and `QUEST_REMOVED` come in either order, and the first is reported to be missing at times.
- **Nothing is certain after a loading screen until the game has settled** (`isSettled`), five seconds after the bags are there. Right after `PLAYER_ENTERING_WORLD` they are empty, and then the client loads them all in one frame. So never take a missing item for gone before that (`areBagsThere`): on a slow computer, or if a quest teleports the character, all notes would be lost, and the links in `handedOut` too, because the quest log comes with the bags. From then on the bags are followed (`followInBags`): if a number in them rises, or if there are more than were left with the bank, the item is forgotten. What was gone when the next loading screen begins is forgotten too (`startLoading`).
- **An item belongs to a quest that hands it out only if nothing else can have brought it.** A new event that can bring an item has to call `countChange`. A trade, the mail and a purchase have none here, so whatever gets noted has to be bound to a quest: `note` in `noteItems` asks that for every rule.
- **An item that two quests have handed out never has a check again** (`SEVERAL`). Never delete that mark, not at a login and not when both quests are gone.
- Never call `SetAbandonQuest()`. While the game asks whether to abandon a quest, its Yes could then drop another one.
- After everything that changes what is left over, call `redraw` of `Leftovers.lua`. It asks both that show it: `ns.redrawSigns()` for the signs in the bags and `ns.redrawPriceRow()` for the price row.

## Events

- Use one event frame per file. A frame of ours may also handle an event of its own.
- `ns.startBagWatch(owner, callback)` in `Bags.lua` scans at once and hands the list to `callback`, then again after every change, and `ns.stopBagWatch(owner)` ends it. Several owners can watch, each with one callback, and one scan serves all of them: the price row watches while it is shown, and its preview while the page is. `Bags.lua` listens to `BAG_UPDATE` and `GET_ITEM_INFO_RECEIVED` only while somebody watches, so a hidden row costs nothing. Do not scan at login.
- `ns.scanBags()` scans at once if anybody watches, and does nothing otherwise. It is for a setting that changes what a scan hands on: `ns.switchTSM(isOn)` calls it, so that row and preview follow at once.
- Both trackers switch their events on and off with `ns.listen`, by what is needed now. Changes of the zone are needed while a session runs, kill and quest messages while an XP session runs, changes of the XP bar also while the window is visible, and changes of the rested XP only while it is visible. Call it again after everything that changes what is needed.
- One action can fire `BAG_UPDATE` several times. Join them into one scan on the next frame:

  ```lua
  local scanQueued = false

  local function queueScan()
    if scanQueued then return end
    scanQueued = true
    C_Timer.After(0, function()
      if scanQueued then scan() end
    end)
  end
  ```

  `scan` sets `scanQueued` back to false when it starts, and so does the end of the last watch, so nothing is scanned for nobody.
- Do not use `BAG_UPDATE_DELAYED`. It has failed to fire for bags other than the backpack before, and TradeSkillMaster avoids it on Forever.
- Scan every bag each time. Tracking single slots is not worth the bugs.
- `ns.redrawSigns()` joins everything that changes a sign into one redraw on the next frame, and does nothing while no bag window is visible or the signs are off. Only the switch draws at once.
- `ns.redrawPriceRow()` does the same for the price row and does nothing while that is hidden. It draws from the last list without a scan, and `ns.sumUpBags` asks anew which sign and which mark each item has, because what is left over can change without any change in the bags.
- No `OnUpdate`.
- **Text Size:** listen to our own `Baggregate.TextSize`, never to the game's `TextSizeManager.OnTextScaleUpdated`. Only `UI.lua` hears that one and passes it on. `ns.applyTextSize()` gives our fonts their height and then triggers our event, so call it after every change of `BaggregateDB.textSize`. Never trigger the game's event: other addons listen to it. For sizes use `ns.scale(value, weight)`, never `TextSizeManager`: the size chosen on the options page replaces the game's.
- `ColorManager.OnColorDataUpdated`, `TextSizeManager.OnTextScaleUpdated`, `UI.TopLevelParentShown` and `Baggregate.TextSize` are not game events. Use `EventRegistry:RegisterCallback(name, handler, owner)` with a table of ours as `owner`; the handler receives `owner` first. `EventRegistry:UnregisterCallback(name, owner)` removes it. Each window needs an owner of its own: an owner has one callback per event, and a second one silently ends the first.

## Window

- Create each window while its file loads, with a global name and hidden. The price row too.
- A window that can be dragged also needs a default position. `ns.placeWindow` gives it one: call it at every opening, after the window was measured. The client stores the position after `StartMoving`, but restores it only for named frames created before `PLAYER_LOGIN`. Source is the wiki; not confirmed on Forever.
- **The place of the price row** is found by `ns.findPriceRowSpot` in `RowLayout.lua`, from edges in units of `UIParent`, which `ns.measureFrame(frame)` returns for any frame. `arrange` in `PriceRow.lua` applies it: scale, then size and parts, then one anchor to a bag window.
- **The least distances of the price row stand only in `ns.ROW_GAPS`** at the top of `RowLayout.lua`. Work out every place from them, and write none of them anew in `PriceRow.lua`.
- **The plate counts for the place.** It reaches `ns.ROW_PLATE_OVERHANG` beyond the row on all sides, in units of the row. `ns.findPriceRowSpot` looks for room for the row with its plate, and `SetClampRectInsets` keeps the plate on the screen. If only one of the two counted it, the client would push the row down towards the bags where the room is just enough.
- **A sign has a tooltip only while no bag window of the game is open** (`explainNoHighlight`, decision 12 of `add-highlight-row`). It hangs on the whole row, not on the sign, so that it never hides the price. The client holds the shared tooltip 25 below the upper edge of the screen (`Blizzard_SharedXML/SharedTooltipTemplates.lua:14`) and would push it down onto the row, so without `HINT_ROOM` above it goes below. Nothing tells of items in a bag that is not open: the owner had that note removed.
- **Whatever answers to pointing at "Auction" is made with `ns.explainAuction(area, hang, sentences, delay)`** (decisions 2 to 5 of `name-auction-prices`). The area is a frame of ours that takes the mouse's motion but no clicks, so a drag that begins on it still moves its window. The function gives it the light strip and the tooltip with the credit. `delay` is for the price row alone.
  - **Show or hide an area once in a drawing,** with the value that holds at its end. Hidden and shown again it would get its `OnLeave`, and strip and tooltip would blink. In the price row `pointAt` does it, because every drawing ends there.
  - **The strip lies one level below its area,** and which of two frames of one level lies on top is not settled. So the letters need at least the level of the area: `priceRow.middle` has one more for that, and the head in the list lies in its area.
  - **The width of an area comes from its columns or its window,** never from the sum that is shown. Otherwise a sum that shrinks would take the mouse away.
  - The function returns the strip, which is as large as the area. Only `PriceRow.lua` makes it lower, with large letters, so that it keeps its distance to the signs and to the line of the plate. The area keeps the whole line.
- **A tooltip hangs on a window or on the row with `ns.hangTooltip(frame, other, places)`.** `places` is a list of `{ point, relativePoint, x, y }`, and the first with room counts. Left out, they are those of a tracker. The size of a tooltip is known only after `Show()`. So the function hangs it at the first place and returns another one, which moves it. `ns.addTooltip` calls that right after `Show()`, before anything is drawn, and again at each update. So hand it over as the anchor of `ns.addTooltip`, and never call it alone. If no place has room, the first one stays, and the client pushes the tooltip over the window.
- **Offsets, sizes and edges of a frame count in units of its own scale,** and the row has one: that of the bags times the chosen size. So divide a distance by the scale before `SetPoint`, and multiply `GetLeft()` and the like by it before you compare or save them. The same goes for the signs on the page of the row.
- **When the row moves a sign** is decision 13 of `add-highlight-row` and decision 10 of `add-tsm-prices`. `need` is the table that `ns.measurePriceRow` returned when the row last made room: `prices`, how many there are, `widest`, the width of the widest text, and `nameWidth` and `sumWidth`, the two columns of two prices. Setting it to nil lets the row go back to fewer lines: at the opening, when the game lays out its bags, and in `drawAnew` for settings, Text Size and colorblind mode. A sum that needs more room waits while the player points at a sign (`isRoomMissing`). Compare `widest` and `sumWidth`, because the long name of a sign can hide that only the column got too narrow. If the number of prices has changed, nothing waits. After `arrange` another sign can be under the mouse, so `pointAt(findSignUnderMouse())` has to follow.
- `pointAt` is the only place that changes what is pointed at. It clears the highlight first, so that no error below can leave the bags dark.
- **The row and its preview are drawn by the same three functions:** `ns.measurePriceRow`, `ns.arrangePriceRow` and `ns.fillPriceRow`. None of them asks which of the two it draws. Only `ns.createPriceRow(parent, name)` knows: with a name the signs get the mouse and the gear is a button.
- **The columns of two prices stay as they are from sign to sign,** because `ns.measurePriceRow` counts the sums of every sign in the row, and not only the one that is shown. `row.prices` always has two entries. `ns.arrangePriceRow` and `ns.fillPriceRow` go by `plan.prices` and hide what is not needed. Both set everything each time, because a row can change between one price and two.
- **Write a sum in the row only with `getMoneyText`** of `PriceRow.lua`. It writes no sum beyond 2^53 copper: from there on a number has no exact copper left, and `GetMoneyString` could raise an error. Only a wrong price from TSM gets there.
- **Every sum in a window is measured with `ns.measureSums` and hung with `ns.hangSum`,** in the same step in which it is written, because the number of coins changes with it. Never with `SetPoint` alone. Both go by `ns.getCoinRoom`, and without a coin they do nothing special. The number on top gets lower letters with `ns.fitNumber` instead of reaching what stands beside it.
- **Measure and hang a sum of the row only with `ns.getCoinRoom(text, height)`.** The client draws a sum with coins wider and further right than it tells, see `GetMoneyString` in `forever-api.md`. `ns.measurePriceRow` counts that for the room. `ns.fillPriceRow` hangs the sums, not `ns.arrangePriceRow`, because the number of coins and the height of the letters change from sign to sign.
- **Never dim a sign with `SetAlpha`.** The client blends each texture of a frame on its own, so the ring would shine through its black hole, and the hole is what tells the rarities apart without color. `ns.drawRowSign` and `ns.drawPicture` take a brightness instead and multiply every color by it. Black stays black.
- **The menu of the gear** is filled anew at every opening, so nothing has to be kept in step with the switches of the trackers. Its entries make a sound themselves, so they call `toggle(true)`, which makes none. A button that got such a function as its handler would pass itself as the first value, and that would count as true: put a function around it.
- The price row has drag code of its own instead of `ns.makeMovable`: the game's `PanelDragBarTemplate` over its middle, shown only while no bag window of the game is open. `ns.makeMovable` would put the row among the windows whose upper edges the others line up with. `stopDragging` ends the drag also when the row hides or a bag opens, and saves the place in `BaggregateDB.panelPlace`. `SetDontSavePosition(true)` is there because of that.
- Only `ns.priceRow:IsShown()` tells whether the row is open. Keep no variable for it, because the bags, the coin, `/baggregate`, the minimap and Escape all change it, and do not ask `IsVisible()`, which is false while the whole interface is hidden. To follow it, use `ns.priceRow:HookScript` with `OnShow` and `OnHide`, as `BagButton.lua` does. Whether there is something to draw is another question: for that `PriceRow.lua` asks `IsVisible()`.
- `followBags` in `PriceRow.lua` opens the row with the first bag and closes it with the last one. In between it stays as the player leaves it.
  - When the player swaps a bag or switches between combined and separate bags, the game closes the bags and opens them again in one frame, and at the closing nothing tells that they will come back (see "How the game closes and reopens its bag windows" in `forever-api.md`). So the row hides at once, and `leftOpen` keeps whether it was open. A bag that opens in the same frame goes by `leftOpen`. The look on the next frame sets it back to nil, and from then on `BaggregateDB.opensWithBags` decides again. Never save it (decision 8 of `add-bag-button`).
  - The game's own key for hiding the interface closes the bags first, so the row closes with them. When something else hides it, such as a movie, no bag has closed, although the bag windows disappear and the game lays them out. So `followBags` does nothing while `UIParent:IsShown()` is false, and the row comes back with the interface. `UI.TopLevelParentShown` queues a look, because the game may have closed the bags meanwhile (decision 9 of `add-bag-button`).
  - Where there is no room above the bags or beside them, the row lies over the bags. The game raises a bag window after its `OnShow`, and so after `followBags` has shown the row, which may then lie behind. So the look on the next frame raises the row, once, and only if it has just come there: the first bag has opened (`isBehindBags`), or the row stood at a place with room until now (`hadRoom`), for example until the bank opened. Never raise it at every look, or for a new amount: bags that the player clicks, and a window that lies on them, have to stay in front.
- A tracker is one frame with two forms. What only the large form shows belongs in `window.body`, what only the small one shows in `window.smallBody`, and title, number, time and, in the gold tracker, the line of the second value (`window.secondLine`) are in both. `ns.createBarBox`, `ns.createRow` and `ns.createButton` choose `window.body` by themselves.
- Write `isOpen`, `isSmall` and `isOff` of `window.state` at the click, never in `OnShow` or `OnHide`: these also run when the player hides the whole interface. `top` is also written at an opening and at another Text Size, because both can change the height (decisions 3 and 5 of `minimize-trackers`).
- `isOff` is true while the player has switched the tracker off for this character. `isOpen`, `isSmall` and `top` stay as they are then, so that the window comes back as it was. Only `ns.isOff(window)` decides whether a tracker is off, and `ns.getGoldStatus()` and `ns.getXPStatus()` hand its answer on in their field `isOff`. **Every new way to a tracker, and everything that speaks of its session, has to ask one of them first.**
- Switch a tracker with `ns.switchTracker(isOn)` or `ns.switchXP(isOn)`, which `ns.connectWindow` returns beside the function that opens and closes the window. Never set `isOff` or hide the window by hand: the switch also pauses the session through the `stop` of that window and closes the history of that tracker. It makes no sound.
- Each history opens with the button History of its own tracker and closes when that tracker is switched off, because its `stop` calls `ns.closeHistory()` or `ns.closeXPHistory()`. Neither history knows the other. That of the gold tracker calls `ns.closeLoot()` too.
- What both histories share belongs into `HistoryWindow.lua`, and what is different in one into the description that `History.lua` or `XPHistory.lua` hands to `ns.createHistory`. The shared file knows neither coins nor levels, and no `if` in it asks which history it draws. "Nothing is saved" and "nothing is compared" are two states: only the XP history can have the second without the first.
- After every change of a session `ns.drawSession` has to run, through the `draw` of its window. It ends with `ns.drawOptions()`, so that an open options page follows. While the window is closed it does not run. So the page Baggregate itself listens to `PLAYER_LEVEL_CHANGED` while it is visible: at the highest level its note about a paused XP session has to go.
- **`Highlight.lua` alone lays the glow and the dark layer over bag slots.** `ns.highlight(items)` lights up these items, each in the color of its own quality, and darkens every other slot. Call `ns.clearHighlight()` first: the other one does not hide what is left over from before. It returns whether any bag window is visible, and nothing with the look Off. It does not decide which items these are, and says nothing to the player: the tooltip without a bag window is in `PriceRow.lua`.
- Its overlays are made with `ns.createOverlay(parent)` and `ns.drawOverlay(overlay, quality, isCounted)`, `ns.OVERLAY_RAISE` above the slot. The preview on the options page uses them too, so it always looks like the bags.
- An overlay over a bag slot has to be a child of the bag window that holds the slot. Overlays are reused, so call `overlay:SetParent(window)` each time, then set the place, and `SetFrameLevel` last, because a new parent changes strata and level. Give it no strata of its own.
  - A child of `UIParent` stays below the bags. The game raises a bag window with all its children when it opens, very likely by a number that `GetFrameLevel` does not tell (inferred, not confirmed). The game itself calls `SetParent` to move its search box into a bag window that it has already raised, which speaks for doing the same. With combined bags a screenshot of 2026-12-26 shows the highlight in front of the slots. The rest is not confirmed, see check 4.4 of `add-bag-button`.
  - A child of a window of ours is raised with that one by a click, over any window that lies on the bags.
  - A child that is shown comes back with its window, so hide every overlay as soon as nothing is pointed at.
  - Never create a frame with an open bag window, or anything in it, as its parent. Create it on `UIParent`, then call `SetParent`. The game's controller navigation hooks `CreateFrame` and looks for the buttons of the window around the new frame anew (`Blizzard_GamepadSmartNavigation/SmartNavigation.lua:260, 1799, 1032`), and what addon code causes there is refused in a fight (`SecureHelper.lua:26` in the same folder). Nothing in Blizzard's Lua hooks `SetParent`. Read in the source of build 71619. That our overlays would run into it is concluded, not tried in the game.
  - The one exception is `BagButton.lua`. It creates its two buttons as children of the combined window and of the backpack while the files load. Both windows are there by then and closed, so the hook finds no open window and does nothing (decision 2 of `add-bag-button`). Never create one of them later.
  - Keep overlays plain: type `Frame`, no mouse, no scripts. The controller navigation also looks at the children of a bag window, but goes only to buttons, edit boxes, frames with `OnMouseUp` or `OnMouseDown`, and those marked for it (`Utility.lua:263-278` in the same folder; concluded, not tried in the game).
- The signs on the items follow the same rules as overlays: created on `UIParent`, then `SetParent` at every drawing, then the place, then the level, no mouse, no script. Only the level differs: that of the slot **plus 4**, above the cooldown and below the overlay of the highlight, which has plus 5. So the highlight darkens a sign together with its slot.
  - Make and draw them only with `ns.createSign(parent)`, `ns.placeSign(sign, slot)` and `ns.drawSign(sign, kind, quality, isShaded, mark)`. The last value is `"boe"` for the word, `"bound"` for the lock, and nil for no mark. The preview on the options page uses them too. `ns.drawSign` sets every part each time, those of the marks too, because signs are reused.
  - `ns.getSign(item)` and `ns.getMark(item, kind)` say which sign and which mark an item has, for the slots and for the price row alike, so that the two never differ. Neither asks whether the signs are switched on. The mark takes `isBound` from `ns.readSlot` at every drawing. Never store it: another addon was reported again and again to show "BoE" on bound pieces (`research.md` of `mark-boe-gear`, A1). Only an unbound weapon or piece of armor that is alone in its slot costs a question more, for its bind type, return 14 of `C_Item.GetItemInfo`. `Signs.lua` asks it, not `ns.readSlot`, because how an item binds is no matter of its slot.
  - Hide the signs of a closed window at once: when it opens again, its slots hold other items. Leave those of an open one until the redraw, or they blink.
  - Read `button.ItemContextOverlay:IsShown()` for whether the game darkens the slot. Reading a field of a slot is allowed, writing is not.
- Never anchor anything of the game to the price row. It hangs on a bag window, never the other way round. If a protected frame hangs on it, the row counts as protected too, and the game blocks moving it in combat (decision 16 of `move-bag-panel`, from the wiki).
- Close on Escape by adding the frame's name to `UISpecialFrames`. Not the two trackers: the game also closes that list when the player loses control of the character, in the middle of a fight.
- Create row frames once and reuse them. Frames are never freed.
- `IsMouseOver()` checks only the position, so a row below another window counts too (inferred, not confirmed). Ask `IsMouseMotionFocus()` as well. Not for the rows of the two histories: they lose the mouse to their own X, so there one function in `HistoryWindow.lua` lights a row and first puts out the one before (decision 8 of `keep-session-history`). `LootWindow.lua` has such a function too.
- Measure with `debugprofilestop()` before making anything faster. A community target is under 2 ms for a full refresh.

## Taint, combat and restricted calls

Taint: once addon code changes something Blizzard's secure code uses, the game blocks protected actions and blames the addon.

- To react to Blizzard code use `hooksecurefunc` or `frame:HookScript`. Never replace a Blizzard function or script.
- Never write a field on a Blizzard frame or change a Blizzard global. Keep our data in our own table. Adding to `SlashCmdList`, `UISpecialFrames` and `StaticPopupDialogs` is the exception. The last is the client's own way to ask a question.
- Never write to, hook or script a bag window or an item button of the game, not even with `HookScript`: the game could then block using items in combat. Lay own frames over them instead, see "Window". `SetParent` on a frame of ours writes nothing to the bag window.
- To add a line to the tooltip of an item, use `TooltipDataProcessor.AddTooltipPostCall`, as `Signs.lua` does. Never hook the tooltip. The game builds it anew several times a second, so create nothing there and leave early.
- Our window is a plain frame, so it may show and hide in combat. Keep it plain: no secure templates, not parented to a protected frame.
- Baggregate does not sell, move or use items. If a task seems to need that, stop and raise it.
- Check `InCombatLockdown()` before `Settings.OpenToCategory`. The call behind it is restricted. `ns.openOptions()` for the page Baggregate and `ns.openRowOptions()` for the page Price Row do both and write the line into the chat, so every way to a page calls one of them.
- `pcall` does not make a protected call legal.

## Secret values

Forever hides some combat data from addons as "secret" values. Blizzard's docs do not mark any bag, item, quest, XP or timer function used here as returning them, so add no guards. If one ever turns out to be secret, keep it out of comparisons, sums and table keys, and tell the user.

There are three exceptions. For chat text the docs promise nothing: `Tracker.lua` and `XP.lua` ask `issecretvalue(text)` before anything else touches a message about loot or XP. `Zones.lua` asks the same about the name, the kind and the text of the zone, because nobody has recorded what the game tells in a battleground, or whether the readings from a dungeon also hold in a fight. And `TSM.lua` asks it about `UnitGUID("player")`, which the docs do mark, before it hands that value to `C_AddOns.GetAddOnEnableState`.

**Where a value can also be nil, ask `type(value)` first,** as `TSM.lua` does: the docs do not allow nil for `issecretvalue`. The client itself asks `type` about hidden values. A comparison with nil or an `if value` on one is not known to be allowed, so use neither. The sources are in `forever-api.md`, under "Loot messages".

## Other addons

The rules for every addon that ours asks for something. So far there is one, TradeSkillMaster, and `TSM.lua` is its file. The names and their sources are in `forever-api.md`, under "Other addons". The reasons are in decisions 1 to 6 and 11 to 15 of `add-tsm-prices`.

- **One file knows the other addon.** It decides whether there is something to show and what counts. The rest of ours gets a number or nothing.
- **What it tells never reaches our own numbers.** The vendor sums, also those of the gold tracker and its history, are the same to the copper without it, with it, and whatever it answers. Its answers get fields of their own, and only what we expect counts: here a whole number above 0.
- **Use only what it offers to other addons,** here `TSM_API`. Only reading: no hook, no script, and no field written.
- **Look its functions up at each use,** inside the function that calls them, never once while our files load. Ours load first, because "Baggregate" comes before "TradeSkillMaster". Looked up like this, the order does not matter, so the TOC needs no `OptionalDeps`. A function that is missing counts as no price and not as an error.
- **Ask the game first whether it runs:** the second value of `C_AddOns.IsAddOnLoaded`. The first one is also true while the addon is still loading, and until it has loaded its functions raise errors.
- **Every call goes through `pcall`.** So no error of the other addon stops a scan or shows on the screen.
- **A limit for errors.** `pcall` hides an error from the player, but does not repair what it has left behind in the other addon. In TSM each one brings the point nearer at which it gives no price any more, also not in its own windows. So an item that has failed is not asked for again, and after the fifth error nothing is asked at all until the next login or `/reload`. **The items in the bags and the looted ones share these five errors,** because `ns.addTSMPrices` and `ns.getSecondPrice` go through the same `getPrice`. So looting can end the second price of the price row. The state is `failed` from then on, not `noPrices`, because the note beside the switch has to send the player to `/reload` and not to the desktop app. Both switches turn gray on the next frame, whoever has asked.
- **Only a yes is remembered.** A no is worked out anew each time, because the other addon may get its data later than we ask. The price of this: while TSM runs without prices, each change in the bags asks it for the four test items again. That is 4 questions, and 8 while the page Price Row is open. The gold tracker asks the same 4 at each drawing of its amounts, while it is open and its switch is on. The one no that stays is the one after five errors.
- **What it says of one item is remembered** until the next login or `/reload`, also that it has no price, because TSM reads new prices only then. If it cannot read a link yet, nothing is remembered, and the next scan asks again.
- **Ask in a scan of the bags, never at a redraw,** so that pointing at a sign asks nothing. Full bags can mean questions about 128 links at the first scan. A looted item is asked for once, when it is counted, and its price is kept. Pages and tracker ask at a drawing only for the state.
- **Never change what the player has chosen because the addon is missing.** `BaggregateDB.tsmPrices` for the price row and `BaggregateCharacterDB.trackerTSM` for the gold tracker are each written by their own switch and by the Defaults of its page, and by nothing else. `TSM.lua` asks neither for a looted item: `Tracker.lua` decides that. While the addon is missing both switches are gray, a note says why, and the tick stays.

## No compatibility code

Do not branch on client version. Do not write fallbacks such as `C_Item.GetItemInfo or GetItemInfo`: the old globals do not exist on Forever. Guard only what could not be confirmed, and say so in a comment.

## Tests

- Test `Summary.lua` in `tests/summary_test.lua`, `RowLayout.lua` in `tests/row_layout_test.lua`, `Bags.lua` in `tests/bags_test.lua`, `Earnings.lua` in `tests/earnings_test.lua` and `ItemTypes.lua` in `tests/item_types_test.lua` with plain `assert`. No framework.
- Load the file the way the game does: `assert(loadfile("Summary.lua"))("Baggregate", ns)` with an empty table as `ns`.
- `Bags.lua` gets its own environment with `setfenv`, in which the WoW functions are small stand-ins. They raise an error for any name they do not have. `tests/zones_test.lua` does the same with `Zones.lua`, and its hidden values raise an error as soon as anything but `issecretvalue` touches them.
- `tests/tsm_test.lua` loads `TSM.lua` with `Summary.lua` and a stand-in for TradeSkillMaster, `newTSMGlobals` of `tests/own_frames.lua`. In every test TradeSkillMaster is not installed until the test says otherwise. The stand-in raises errors where the addon does, and `TSM.lua` swallows whatever is raised in there, also the complaint of a test. So look at its `errors` and `takeCounts()`: how many errors there were, and how often each function was asked. `tests/row_test.lua` plays the same bags without TradeSkillMaster, with it, with errors and with odd answers, and the vendor texts have to be the same each time.
- `tests/leftovers_test.lua` loads `Leftovers.lua` with `Bags.lua` and `GuardList.lua` and plays whole quests: what is left over and, in most of its cases, what must not be.
- `tests/highlight_test.lua` does the same with `Highlight.lua` and what it takes to point at a sign, and also stops when one of these files writes to a bag window, an item button or the tooltip of the game.
- `tests/spacing_test.lua` draws the real price row above a bag in about 280,000 cases and measures each two parts as the player sees them, with two prices also the light strip behind the second one. Its least distances and its widths of digits, coins and letters are its own, written out from the build sheet of `space-price-row`, those of the strip from that of `name-auction-prices`. Never read one from `ns.ROW_GAPS`: a wrong number there would then pass. It stops at a part of the row that it does not know, so a new one has to be added there.
- `tests/window_spacing_test.lua` does the same with both trackers, both histories and the list of loot. Its numbers are written out from the build sheet of `extend-gold-tracker`, "Least distances", and never come from `ns.sizes` or `ns.getCoinRoom`. It names every pair that is too near once, with its worst case, and fails at the end.
- A stand-in for the game's money writes its coins with `|T`, as the client does. Without that a whole test runs without a single coin.
- `tests/row_test.lua` looks at the price row, `tests/tracker_test.lua`, `tests/history_test.lua`, `tests/xp_test.lua` and `tests/xp_history_test.lua` at what the four windows show, `tests/options_test.lua` at the two options pages, `tests/button_test.lua` at the button in the title bar of the bags, and `tests/signs_test.lua` at the signs on the items and the line in the tooltip. `tests/loot_test.lua` looks at the list of loot, from the tracker and from the history. The first and `tests/signs_test.lua` load every file of the TOC, the others all but `Bags.lua`. `tests/signs_test.lua` also stops when the addon writes to, hooks or scripts a bag window or a slot, and it counts how often a redraw asks the game. What both histories do alike is tested in `tests/history_test.lua`, with only one case of each in `tests/xp_history_test.lua`.
- `tests/earnings_test.lua` and `tests/loot_test.lua` each play a long random session. The first plays it with a damaged list, without TSM, with it, with errors and with odd answers, adds up by itself what it has sent, and expects the same vendor amounts each time. Whoever changes how loot is counted keeps both.
- The stand-ins know the scale of a frame: size, edges and offsets count in it. So compare the edges that the player sees, not the values that our code sets.
- Where a test closes and reopens the game's bags, play it with `reopenBags` of `tests/own_frames.lua`. It keeps the client's order, all in one frame, so nothing that waits for the next frame may run in between.
- `tests/own_frames.lua` is no test. It holds what several tests share: the stand-ins for our own frames and fonts, everything of the game that only the button at the bags, only the signs, only the two histories, only the XP window or only the options pages need, the menu of the gear, the quests of the character, and the client's texts about loot and kills. The names of our fonts come from `Fonts.xml` and that of the row in the list of loot from `LootWindow.xml`, so a misspelled one stops every test.
- **Every text that the addon draws goes through `standIns.checkText` of `tests/own_frames.lua`:** `SetText`, both tooltips, the menu and the questions. It stops the test at "TSM" in any text, and at "TradeSkillMaster" in any line that is not on its list of ten, which is written out from the build sheet of `name-auction-prices`. A new text that names the addon goes onto that list first. A test with a `SetText` of its own has to call it too.
- `tests/options_test.lua` points at every place that shows a price from TradeSkillMaster, with the addon on, off and failing, and expects the credit there. A new place of that kind goes into its table.
- Cover several qualities, stacks, a price of zero, pending items and empty bags, for the price row each with one price and with two, and for `Bags.lua` every order in which prices and events can arrive.
- A stand-in must not be kinder than the client. What the client does but no function tells, the stand-in keeps apart too, as `tests/highlight_test.lua` does with the raise of a window. Where the size of such a thing is not known, try a small and a large one. And check what the player sees, such as what lies over what, not only the values that our code sets.
- Play whole situations, not only single messages, with recorded lines where there are any, such as a group in which another member loots, and give other players other names than the player's.
- Play a turn-in in every order that is recorded or reported: `newQuests` of `tests/own_frames.lua` keeps them. Its quest log also has no goals during a loading screen and says that it has the data, as the client does.
- Expect no value on a rounding tie, such as 1/8 with `%.2f`: not every `luajit` rounds it the same way.
- Name a new test file `tests/<name>_test.lua`. The test line under "Checks" in CLAUDE.md runs every such file and stops at the first that fails, so adding one needs no edit in README.md, CLAUDE.md or CI.

## Done when

- [ ] `luacheck .` is clean and every test in `tests/` passes
- [ ] Every WoW API used is in `forever-api.md` with a source
- [ ] No new global beyond the ones listed above
- [ ] The in-game checks left for the user are named

---
Adapts ideas from (MIT): toresoysal/wow-forever-addon-creator, danieldichterheineman/wow-addon-skills, Wafhi3n/wow-addon-workspace, elithrar/dotfiles, V2-VanishsVault/VaultUI, bdbch/wow-skills.

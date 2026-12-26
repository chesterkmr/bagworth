## Context

The bag panel lives in `UI.lua`, together with the parts that all our windows share. That file has 2,056 lines and 196 of the 200 locals that Lua allows. `Summary.lua` adds up prices per quality, `Bags.lua` scans the bags for it, and `Signs.lua` knows the type, the check and the mark of every item, but only for the slots of open bags.

**How the row looks, what it says and where everything stands is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** The numbers of the sheet win. This file does not repeat them. It says how they are built, and where they leave something open. What is known about the client is in [research.md](research.md) ("R"), with the short forms CF, DB, M, SP and Docs. Nothing was run in the game.

**Words.** The *row* is the price row, in code `priceRow`, because `ns.createRow` already makes the rows inside our windows. A *sign* is one of its 19 circles, and an *item sign* the one on a slot. A *group* is what belongs to a sign. The *middle* shows name and price. *Letters* is the factor for the texts of the row. The *bags* are the visible bag windows of the game, the keyring included.

## Goals / Non-Goals

**Goals:**
- The rule of the layout and the rule of the place are arithmetic, in a file that is tested outside the game.
- The row on the options page is drawn by the same code as the real one.
- No line of the panel is left: neither code nor texts nor tests.
- Each task group leaves an addon that works. The row is finished before the panel goes.

**Non-Goals:**
- A second price. The middle is a list with one entry, and the rule gets its length. No name in front of a price, no setting, no hook for another addon.
- Moving the saved choices of the panel over to the row.
- Reading the bags once for item signs and row together (decision 16 says when to).

## Decisions

### Files

**1. Three new files, and the panel leaves `UI.lua` completely.**

| File | What it does | WoW API |
|---|---|---|
| `RowLayout.lua` | The three rules: where everything in the row stands, where the row stands, and where its tooltip about closed bags does | none |
| `Highlight.lua` | What lies over the slots: `ns.getHighlight`, `ns.createOverlay`, `ns.drawOverlay`, `ns.OVERLAY_RAISE`, all moved from `UI.lua`, and two new functions, decision 6 | yes |
| `PriceRow.lua` | The row: parts, signs, names, middle, gear, pointing, place, opening with the bags, its two settings | yes |

- Load order: `RowLayout.lua` after `GuardList.lua`, `Highlight.lua` after `UI.lua`, `PriceRow.lua` after `Signs.lua`, and `BagButton.lua` moves behind `PriceRow.lua`. The row takes circles and pictures from `Signs.lua` while the files load, and the coin hooks the row while they load.
- `UI.lua` keeps what several windows share: their parts, Text Size, `ns.bagWindows`, the places of the trackers and histories, the saved tables, the line in the chat, the minimap and the command.
- *Rejected:* the row in `UI.lua`. There is no room for its locals, and the file would go on having two purposes. *Rejected:* the highlight inside `PriceRow.lua`. The options page needs it too, and the row is large enough.

### What is counted

**2. `ns.readSlot` is the only place that reads a slot, and the scan hands over what it returns.**
- It gets one field more, `hasNoValue`. The scan calls it for every slot and adds `bag`, `slot` and `price` to the table. `quality` is that of `ns.getVendorPrice` if it tells one, as today. While the panel exists, the scan also adds `icon`.
- **`ns.getVendorPrice` is asked for every item,** also for one with `hasNoValue`, whose price stays 0. The same answer tells whether the game has loaded the item, and only then is its mark known. An item that the game has not loaded goes into `missing`, as today, but one with `hasNoValue` does not count as loading.
- `ns.startBagWatch(owner, callback)` and `ns.stopBagWatch(owner)`: more than one may watch, the row and its preview. One scan serves all of them.

**3. `ns.sumUp(items)` in `Summary.lua` replaces `ns.summarize`.** It gets the items with two more fields, `kind` and `mark`, and returns `{ total, loading, count, groups }`. `groups[key]` is `{ value, items }`, and a group without items is missing.

| The item has | It is in |
|---|---|
| a quality | the group with that number |
| `kind`, one of the ten types | the group of that name |
| `kind == "leftover"` | `"leftover"` and `"quest"`, and no other type |
| `mark == "boe"` or `"bound"` | the group of that name |

`loading` counts the items whose price is nil. An item without a price is in its groups all the same. `ns.getShares` stays, the gold tracker uses it.

**4. `kind` and `mark` come from `Signs.lua`,** so that the row and the slots cannot differ. `readSign` and `readMark` become `ns.getSign(item)`, which returns the kind and what `ns.getLeftover` says, and `ns.getMark(item, kind)`. Both take what `ns.readSlot` returns. Neither asks whether "Item signs" is on.
- The row asks for both at every scan **and at every redraw**, from the list it has. What is left over can change without any change in the bags. So `Leftovers.lua` calls `ns.redrawPriceRow()` wherever it calls `ns.redrawSigns()`. That joins into one redraw on the next frame, and does nothing while the row is not visible.
- One function in `PriceRow.lua` asks for both and calls `ns.sumUp`, for the row and for its preview.
- *Rejected:* keeping kind and mark in the scan. `Bags.lua` would then have to know when a quest is done.

**5. Pictures are drawn by `Signs.lua`:** `ns.createCircle(frame, layer, size, middle, subLevel)` and `ns.drawPicture(texture, kind, middle, factor)`, taken out of `ns.createSign` and `ns.drawSign`. The row passes 1.32 (sheet, "Parts"). `ns.signNames` holds the words of the eleven kinds, for the list in the tooltip of "Item signs", for the row and for its page. Only the row says "Left over" instead of "Quest items left over".

### The highlight

**6. `ns.highlight(items)` lights up these items and darkens every other slot, and `ns.clearHighlight()` ends it.** The first is today's `highlight` without the tooltip. It returns how many of the items it has not found and whether any bag window is visible, and nothing with the look Off. **Each overlay gets the quality of its own item.** The rules about bag windows and slots stay as they are (coding skill, "Window").

### How the row is drawn

**7. One maker for the real row and for the preview:** `ns.createPriceRow(parent, name)`. With a name it is the real one: its signs get the mouse for pointing, its gear is a `DropdownButton`. Without one it is the preview: nothing takes the mouse, and the gear is a picture. Three functions draw either, and none of them asks which it is:

| Function | What it does |
|---|---|
| `ns.measurePriceRow(row, summary)` | Returns the width of the widest text that can stand in the middle at this moment, at the Text Size that counts |
| `ns.arrangePriceRow(row, plan)` | Gives the row its size and every part its place. `plan` is from decision 9 |
| `ns.fillPriceRow(row, summary, pointed)` | Texts, colors and alpha. `pointed`: the key of a sign, nil for none. Sets everything each time |

`ns.createRowSign(parent)` and `ns.drawRowSign(sign, key)` make and draw a single sign, for the row and for the boxes on its page.

**8. The signs** are one list in `PriceRow.lua`, in the order of the sheet: key, side, whether it is in at first, and the class of items whose name replaces a long one. The keys are those of decision 3.
- `ns.getSignName(key)` returns the name, measured in the font of the name in the real row. Wider than 102 at a height of 10, it takes `C_Item.GetItemClassInfo` of its class, if it has one and that is shorter. Classes: Weapon, Armor, Consumable, Tradegoods for Reagents, Recipe, Questitem, Key, Container.
- **Brightness, not alpha:** the numbers of the sheet, "States", multiply every color of the sign, and `ns.drawRowSign` and `ns.drawPicture` take them as their last value. Black stays black, and a sign always has alpha 1. The client blends each picture of a frame on its own, so with alpha the ring would shine through its black hole, and all faint rarities would look like filled circles. A faint sign while another one is pointed at has .16, from the mockup (`.hit.is-dim.faint`).

**9. The rule of the layout: `ns.layOutPriceRow(input)`** with `width` (W), `left`, `right` (numbers of signs), `widest` (decision 7), `textSize` (t), `size` (scale of the row by that of the bags) and `prices` (n). It returns the height, the letters, the middle, a place for each sign, those on the left first, and the place of the gear. Everything is measured from the upper left corner, in units of the row. Sheet, "The rule", with these points made exact:
- Need = `widest` + 4. The first of 1, 2, 3 lines whose middle is at least the need counts.
- Beside: letters = t, height = ceil(max(36, 24 x lines + 4, (12 + 18n) t + 6)). Each line is height / lines high, and so are its signs.
- Above: letters = the larger of min(1, t) x min(1, 1 / size) and min(t, t (W - 8) / widest). Columns = floor((W - 34) / 24). One line if all signs fit into it, also if there are none. Height = ceil((12 + 18n) letters + 10 + 24 x lines).
- Name and price lie as one block in the middle of the middle. Heights: 12 x letters and 18 x letters each. Fonts: 10, 15 and 12 x letters.

| W | Signs | widest | t | size | Result |
|---|---|---|---|---|---|
| 430 | 6 + 6 | 102 | 1 | 1 | beside, 1 line, 36 high, middle 106 |
| 430 | 6 + 6 | 103 | 1 | 1 | beside, 2 lines, 52, middle 250 |
| 430 | 7 + 6 | 80 | 1 | 1 | beside, 2 lines, 52, middle 226 |
| 430 | 13 + 6 | 102 | 1 | 1 | beside, 2 lines, 52, middle 154 |
| 430 | none | 102 | 1 | 1 | beside, 1 line, 36, middle 394 |
| 430 | 6 + 6 | 204 | 2 | 1 | beside, 2 lines, 66, middle 250 |
| 430 | 6 + 6 | 290 | 2 | 1 | beside, 3 lines, 76, middle 298 |
| 430 / 1.5 | 6 + 6 | 102 | 1 | 1.5 | beside, 2 lines, 52, middle 106.67 |
| 178 | 6 + 6 | 102 | 1 | 1 | above, 2 lines of 6, 88, letters 1 |
| 178 | 6 + 6 | 204 | 2 | 1 | above, 2 lines of 6, 108, letters 1.667 |
| 178 / 1.5 | 6 + 6 | 146 | 1 | 1.5 | above, 4 lines of 3, 129, letters .758 |
| 178 | 13 + 6 | 102 | 1 | 1 | above, 4 lines of 6, 136, letters 1 |
| 178 | 0 + 3 | 60 | 1 | 1 | beside, 1 line, 36, middle 70 |
| 178 | 3 + 3 | 102 | 1 | 1 | above, 1 line, 64, letters 1 |

**10. What counts for `widest`:** the sum of everything at 15, and at 10 "Sell Price", the names of the signs that are in the row, and the four words "Loading...", `ITEM_UNSELLABLE`, "Bags are empty" and "None in your bags". All times t.
- The words are not in the sheet. It lets them get smaller, down to 10. With few signs above one separate bag the middle can be narrower than such a word at 10, and then it would lie over the signs.
- A text that is wider than the middle all the same, such as a sum that grows while the player points, gets smaller letters until it fits, 3 free on each side. That is one function for sums and words.

**11. What the middle says.** Sheet, "The middle". First match wins.

| | Name | Below it |
|---|---|---|
| Nothing pointed at, no items | `SELL_PRICE` | "Bags are empty" |
| - total is 0, something loads | `SELL_PRICE` | "Loading..." at .65, **and all signs are faint** |
| - total is 0 | `SELL_PRICE` | `ITEM_UNSELLABLE` |
| - something loads | "Loading..." | the total at .65 |
| - else | `SELL_PRICE` | the total |
| A sign, no items in its group | its name | "None in your bags" |
| - its sum is 0, something loads | its name | "Loading..." at .65 |
| - its sum is 0 | its name | `ITEM_UNSELLABLE` |
| - else | its name | its sum, at .65 while anything loads |

"Something loads" always means anything in the bags, because the type of an item that is still loading may be unknown. "Loading..." is `SEARCH_LOADING_TEXT`. A sign that is faint only because everything loads still lights up its items.

### The row in the game

**12. A plain frame, `BaggregatePriceRow`,** in `ns.priceRow`: child of `UIParent`, strata `MEDIUM`, toplevel, clamped to the screen, takes the mouse, in `UISpecialFrames`, `SetDontSavePosition(true)`. Its signs have `EnableMouseMotion` only, so a click on one ends at the row.
- It redraws after each scan, when `Leftovers.lua` asks, and at `ColorManager.OnColorDataUpdated`. For the rest see decision 13. It listens only while it is visible, or does nothing then, as the panel does.
- `pointAt(key)` is the only place that changes what is pointed at. It clears the highlight first, as today.
- Which sign is under the mouse after the row has moved is asked as `partUnderMouse` does today, with `IsMouseMotionFocus` and `IsMouseOver`.
- The tooltip about closed bags: `ANCHOR_NONE`, one line, `GameTooltip_SetTitle(GameTooltip, text, NORMAL_FONT_COLOR)`. The three sentences are today's. **It should hide neither the price nor a slot,** so `ns.findHintSpot` in `RowLayout.lua` takes the first of these places that is free:
  1. Above the row, 2 from its upper edge, with the left edges in line with the sign, for rarities the right ones.
  2. The same with the other edges in line.
  3. Left of the row, 2 beside it, upper edges in line.
  4. Right of the row in the same way.
  - A row left or right of the bags has one place before these: below the row, 2 under it. Left of the bags the right edges are in line for every sign, and right of them the left ones, so that it runs away from the bags.
  - Over the bags it stands below the row, with the edges as in 1, and covers a part of the bags. That cannot be avoided and is accepted.
  - Free means that it touches neither the row nor a bag window nor the bank **where the client holds it:** on the screen, and 25 below its upper edge, which is an inset of the game's tooltip. So a place counts too if the client has to push the tooltip a little to the side.
  - If none is free, it may cover the bank, and if that is not enough, a bag. It only covers the row if there is no other way, because the price is what the player points for. Separate bags with 12 slots each at an interface scale of 115% have no free place: the row has 38 above it, the tooltip needs 61, and the next column is higher than the row. It then covers a part of the top bag there.
  - It gets its place once, after `Show()`, because only then its size is known. If the game hides the size, an estimate takes its place.

**13. When it measures, when it moves.** `arrange()` works out layout and place and applies both. `need` is the widest text so far.

| What | `need` | Then |
|---|---|---|
| The row opens | starts anew | `arrange()` |
| A setting of the row, Text Size, colorblind mode | starts anew | `arrange()` |
| The game lays out its bags, because one opens, closes or moves | starts anew, so the row can get lower again | `arrange()`, also while pointing. Then look what is under the mouse |
| The bank alone opens | stays | the same |
| A redraw, and the widest text is wider than `need` | grows | `arrange()`. While pointing: note it, and do it on the next frame on which nothing is pointed at |
| Any other redraw | stays | nothing moves |

- "On the next frame", because between two signs the mouse leaves the first before it enters the second.
- If the row was noted to need room and a bag opens, its second line comes with it, because `need` starts anew. That is the scenario "Richer and another bag at once".

**14. The place: `ns.findPriceRowSpot(bags, getLayout)`** in `RowLayout.lua`, first match wins. All edges are in units of the screen.

`bags` has the columns from the right to the left, each with its left and right edge, the top of its highest window, that window and its scale; the list of what is in the way, bags and bank; the size of the screen; where the action bars at the right edge begin; the right edge of the open bank; and the chosen size. `getLayout(width, size)` calls decision 9.

1. For each size from the chosen one down to 80, and for each column from the right: above it, as wide as it. The scale is that of the bags times the size, at least .75, and W is the width divided by the scale.
2. Left of the leftmost column, 11 beside, upper edges in line with its highest window, but not above the upper edge of the screen, at the chosen size, 178 times the scale of the bags wide. Has room if it is right of the bank and of the edge of the screen.
3. Right of the rightmost column in the same way, also not above the upper edge of the screen. Ends before the action bars.
4. Over the leftmost column: as 2, but at 80%, with the left edges in line and 8 above. The client pushes it down onto the screen.

- "Has room" for 1 to 3 also means that it touches nothing in the way and is on the screen from top to bottom.
- **A column can be higher than the screen.** A backpack and three bags of 8 slots reach 780 of 768 at an interface scale of 100%. Without the limit in 2 and 3 the row would lie over them, although there is room beside them.
- **Sizes come first, columns second.** The sheet names both rules and not which goes first. What the player has chosen counts more than over which bag the row stands.
- **In 4 the narrow form too.** The sheet does not say. As wide as the bags, the row would cover the coin and the X.
- `PriceRow.lua` applies it: scale, size, then one anchor, at the lower left corner above the bags, else at the upper corner beside them. The numbers 8 and 11 are divided by the scale of the row, because offsets count in units of the frame that is anchored (R, "Offsets"). Beside a column that is higher than the screen this anchor alone would put the row above the screen: the client pushes it down, because the row is clamped (decision 12). The row hangs on the bag window, never the other way round.
- With 128 slots at an interface scale of 100% rule 1 finds a place at 80%: 28.8 high in 31. The sheet names 128 slots as its example for rule 2. That holds above 100%.

**15. Opening, closing and the front** are today's `followBags` and `queueLook`, moved with their comments and with `arrange()` instead of `place(true)`: `leftOpen`, the hidden interface, the look on the next frame, and raising the row once, only in case 4 (decisions 8 and 9 of `add-bag-button`). `ns.startPriceRow()` connects them, sets up the menu and is called by `onAddonLoaded` in `UI.lua`, where the panel is connected today. `ns.togglePriceRow()` replaces `ns.togglePanel()`.

**16. What a scan costs.** Up to five questions for each filled slot, and up to four for the item sign on it. Check 9.8 measures both together: at most 4 ms, and 15 for the first opening. If it takes longer, the row and the item signs share one reading of the slots.

**17. Without a bag window:** size as chosen, scale the size alone, 430 divided by it wide.
- Place: `BaggregateDB.panelPlace`, the field of today, `{ left, bottom }` in units of `UIParent`. The name stays, so that nobody loses the place. Without one, today's place for this case.
- A button from `PanelDragBarTemplate` covers the middle, and is shown only now. It drags the row with callbacks that return nothing, as the title does today. Its hint and its right-click are today's, without the sides and without the light.
- The drag ends when the mouse is let go, when the row hides, and when a bag window appears. Each time the place is saved, if the client tells one. Then the row goes above the bags, if there are any.
- When the button hides under the mouse, `SetCursor(nil)`.
- *Rejected:* the ticker, the blue place and the light. They were for landing at a side.

**18. The gear** is `CreateFrame("DropdownButton", nil, row)` without a template, with one picture (sheet, "Parts"): `-pressedhover-`, `-hover-`, `-pressed-`, `-open-`, or none of them, in this order. It is set at `OnEnter`, `OnLeave`, `OnMouseDown`, `OnMouseUp`, `OnShow` and at the events `OnMenuOpen` and `OnMenuClose`.
- **One menu anchor,** `BOTTOMRIGHT` on `TOPRIGHT` of the row, 0, 4: above the whole row, with the right edges in line. The game turns the menu over by itself when there is no room (R, "The gear").
- Entries: `CreateCheckbox` for each tracker that is not off, `CreateDivider`, `CreateButton(OPTIONS, ...)`, each with today's `fitEntry`. Checked: `isOpen` of its status.
- Both trackers off: our gear has an `OpenMenu` of its own that opens the page instead, else calls `DropdownButtonMixin.OpenMenu`. The click on the button runs through it (DB:100-106, 143-149). So nothing has to be kept in step with the switches.
- An entry makes the sound of the menu, so the tracker must make none: the function from `ns.connectWindow` gets a parameter, `toggle(isSilent)`. **The buttons that call it pass themselves as the first value,** so they need a function around it.

### What hangs on the panel today

**19. The trackers.** `ns.connectWindow(window, measureAndDraw, writeDetails, stop)` has no button any more. `ns.goldButton`, `ns.xpButton`, `ns.arrangeButtons` and `window.panelButton` go. `ns.createSwitch` and `ns.setSwitch` stay for the buttons History.

**20. Our other windows.** `findPlace` goes past the visible row. `edgeOf` divides by the scale of `UIParent` and no longer by that of the panel, because the row has a scale of its own. It becomes `ns.measureFrame(frame)`, for both files. `ns.hasMovedWindow` and `ns.resetPlaces` know only `panelPlace`. A saved `panelSide` does not count.

**21. New texts.** "price row" for "bag panel" in every text of `Options.lua`, and:

| Where | Text |
|---|---|
| X of a tracker | "Open the window again with the gear on the price row." |
| Chat after a login | "Baggregate: Your gold session is paused. Open it with the gear on the price row." The same with "XP". Both: "Baggregate: Your gold and XP sessions are paused. Open them with the gear on the price row." |
| Minimap, both trackers off | "<Click for the price row>" |
| Tooltip of a tracker's switch | "... nothing is counted, and its entry in the menu of the gear, its window, its history and its part of the minimap entry are gone. ..." |
| Reset Position, question | "The places you chose for the price row, the trackers and both histories are lost." |
| - its tooltip | "Moves the price row and this character's trackers and histories back to where they stood at first." |
| Defaults of the first page | "The tracker switches are reset for this character only. Window positions, sessions and both histories stay." |
| Open with the bags | "The price row opens and closes together with your bags. When this is off, open it with the coin at the top of your backpack or with /baggregate." |
| TOC, Notes | "Vendor value of your bags, by item type and quality." |

The tooltip of the coin has no word about the panel and stays.

### Settings

**22. Saved in `BaggregateDB`,** by the rules of `wow-addon-development`: nothing is written for a default, what is not understood counts as the default, and nothing is deleted.

| Field | Value |
|---|---|
| `rowSize` | 80, 90, 110, 125 or 150. Missing: 100 |
| `rowSigns` | `{ [key] = true or false }`, only the signs that differ from how they are at first. Missing: all as at first. Anything but true and false counts as missing. The table goes when it is empty |
| `opensWithBags`, `panelPlace` | as today |
| `hiddenQualities`, `panelSide` | no longer read, written or created |

Only the differences are saved, so a sign that a later version brings, or puts in at first, reaches everybody.
`ns.getRowSize()`, `ns.setRowSize(size)`, `ns.isInRow(key)`, `ns.putInRow(key, isIn)` and `ns.resetRowSettings()`, which also puts `opensWithBags` back. The setters bring an open row up to date at once.

**23. The second page stands in `Options.lua` too,** because it needs the parts of the first one. The functions that make headings, rows, switches and lists get the page they work on. `ns.drawOptions()` draws the page that is visible.
- **The first page keeps every place.** Where "Open with the bags" was, at 116, is now a row "Price row" with a button `OPTIONS`, made like the one of "Window positions". It calls `ns.openRowOptions()`. Tooltip: "Its signs, its size and whether it opens with the bags are on a page of their own." The sheet moves the rows up by 35 instead. But the tooltip of "Item signs" stands above its row and needs 216 to 246. It has 249 there today and would have 214 (decision 6 of `mark-boe-gear`), so the client would push it down over the box.
- `Settings.RegisterCanvasLayoutSubcategory(category, rowPage, "Price Row")`. `ns.openRowOptions()` opens it, by the way of `ns.openOptions()`, with the same line in a fight.
- Its question is a dialog of its own, `BAGGREGATE_ROW_DEFAULTS`. Each page has its own `OnDefault`.
- A box for a sign: `SettingsCheckboxTemplate`, whose hit area reaches over the sign and the name. No tooltip, so both scripts for it are taken off.
- The sign has 24 in the row and gets the scale 21 / 24 here.
- **The preview** watches the bags while the page is visible (decision 2). W = 430 / size, scale = size. The plate reaches 3 beyond the row above and below (sheet, "Parts"), so if (height + 6) x size is above 80, the scale is 80 / (height + 6). That is so at 150% already with the 12 signs of the start: the preview is then 72 high instead of 78.

**24. The preview of Text Size shows the row "Items" of the gold tracker:** `ns.createRow` with `ITEMS`, the picture `Inv_misc_bag_08` and the gray border, as `Tracker.lua` makes it. The row of the bag panel that it shows today is gone. Name and amount follow Text Size as before.

### What meets

| What | What holds |
|---|---|
| A larger sum while pointing | Decision 13: smaller letters, the second line when nothing is pointed at |
| A bag opens while pointing | The row moves at once, then what is under the mouse counts |
| Both | At once, with the second line |
| Loot while pointing | Sum and highlight follow, no sign moves |
| The last item of the group goes while pointing | The sign gets faint, "None in your bags", the bags look normal |
| A tracker is switched off while the menu is open | The options are another window: the click there has closed the menu |
| The bags close with the menu open | The menu closes with its button |
| The bags open during a drag | Decision 17 |
| The player swaps a bag, or changes between combined and separate | Decision 15 and decision 8 of `add-bag-button` |
| Item signs switched off while pointing at Soulbound | Nothing changes in the row (decision 4) |
| A quest is handed in while the row is open | `Leftovers.lua` asks for a redraw |
| Combat starts | Nothing changes. `SetScale` is protected only on protected frames (Docs`SimpleFrameAPIDocumentation.lua:1472`), like the rest in decision 16 of `move-bag-panel` |

## Where this departs from the sheet

| Sheet | Here | Why |
|---|---|---|
| Words get smaller, down to 10 | They also count when the row looks for room | decision 10 |
| "Never smaller than they are at size 100%" | With Text Size Small the limit is that of Small | decision 9. Otherwise Small would do nothing above one separate bag |
| Menu "without room below it" | The game does it | R |
| Menu 10 to the right of the row | Its right edge in line with the row, as in the mockup | decision 18: with the bags at their usual place its background was cut off at the edge of the screen |
| 128 slots as the example for no room | At an interface scale of 100% or less one line still fits above them at 80%, 28.8 high in 31. Above 100% nothing fits | decision 14 |
| "Else above, held on the screen" | in the narrow form, at 80% | decision 14 |
| The row gets lower "never back while open" | Also when a bag opens, closes or moves, and when a setting, Text Size or colorblind mode changes | decision 13, "Poorer again" and assumption 12. Not when the bank alone opens |
| Tooltip about closed bags: 2 above the sign, left edges in line, for rarities the right ones, and below a row left of the bags | 2 above the whole row. Where it would cover the row or a bag there: with the other edges in line, or beside the row. Below a row left of the bags the right edges are in line for every sign, right of them the left ones | decision 12: it would hide the price or slots |
| Height beside the signs with two prices: 4 more, so 58 for the first row of the table | 54 | decision 9, task 1.1 and the test say 54, and the code follows them. There is only one price yet. Whoever adds the second one decides anew |
| Left or right of the bags "upper edges in line" | Not above the upper edge of the screen | decision 14: a column of bags can be higher than the screen |
| First page: everything from "Item signs" on moves up by 35 | Nothing moves, a row "Price row" with a button stands in the free place | decision 23 |
| "States": signs at .38, .28 and .6 of their alpha | At this brightness, with alpha 1 | decision 8: the hole in a ring has to stay black |
| Pointing while something loads: the sum at .65 | A sum of 0 is "Loading..." | decision 11: a zero would look final |
| Preview: "Higher than 80: smaller" | Its plate counts too | decision 23: at 150% the plate would stick out of the box |

## Risks / Trade-offs

- **Clicks through our overlays in a fight** are not confirmed, and the row leans on them more than the panel did. → Check 9.6. The overlays are plain frames without the mouse, as today. If something is blocked: the look Off changes nothing in the bags, until it is solved.
- **The row covers the lower edge of the minimap or a part of the list of quests.** → Assumption 9. A smaller size helps, or taking the row away with the coin.
- **The scale of the bags could be read before the game has set it.** The hook runs after `UpdateContainerFrameAnchors` has set all scales, and the look on the next frame repeats it.
- **A larger sum folds the row at a bad moment,** just as the mouse comes near. → Only at certain sums, once for each opening.
- **The plate may be too light on snow.** → Check 9.2, with the fallback of the sheet.
- **Many tests change.** → `tests/row_test.lua` is there before the panel goes, and covers what `tests/panel_test.lua` covers today about opening, swapping bags and the front.

## New names of the game

Each goes into `forever-api.md` with the task that uses it first, and into `.luacheckrc` if it is a global.

| Name | Source |
|---|---|
| `frame:SetScale(scale)` | `Docs/SimpleFrameAPIDocumentation.lua:1472` |
| `DropdownButton` without a template, `OpenMenu()`, `DropdownButtonMixin.Event.OnMenuOpen` | DB:70-77, 108, 317; `DropdownButton.xml:3` |
| The menu turns over, and sounds of the entries | M:1559, 1626-1681; `MenuTemplates.lua:131-134` |
| `Settings.RegisterCanvasLayoutSubcategory` | R, "A second page" |
| `ITEM_UNSELLABLE`, `SEARCH_LOADING_TEXT`, `HUD_EDIT_MODE_SETTING_MINIMAP_SIZE`, `PERCENTAGE_STRING` | client dump, `GlobalStrings/enUS.lua:13064, 19034, 12245, 16057` |
| `C_Item.GetItemClassInfo` for eight classes | in `forever-api.md` already, only for Key; `Enum.ItemClass` in the dump, `LuaEnum.lua:4653` |
| Atlases `common-dropdown-bg`, `common-dropdown-a-button-settings-shadowless` and its four forms | client dump, `AtlasInfo.lua:3473, 3619-3624` |

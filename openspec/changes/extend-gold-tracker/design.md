## Context

See `proposal.md` for the reasons. **How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** The sheet wins, except for the points in "Where this makes the sheet exact". This file does not repeat its numbers. What others do and what the client allows is in [research.md](research.md) ("R"): findings, not decisions.

What there is today: `Earnings.lua` counts and holds all rules, without the game. `Tracker.lua` reads the two loot messages, puts items on `session.waiting` and counts them when `ns.getVendorPrice` knows their price. `HistoryWindow.lua` draws both histories from a description. `TSM.lua` gives the items of a bag scan their second price.

**Sources.** Docs/ = `Interface/AddOns/Blizzard_APIDocumentationGenerated/`, UI/ = `Interface/AddOns/` of the client's source, branch `forever`, build 1.60.1.71619, GS = `GlobalStrings/enUS.lua` of the client dump. Looked up again for this plan on 2026-12-27.

**Words.** A *line* is one income in the saved list, a *row* a frame that shows one. The *second value* is what TSM adds to the tracker, the *second price* stays that of the price row. *Told* and *drawn* are widths as in `space-price-row`: as the client tells them, and as the player sees them.

## Goals / Non-Goals

**Goals:**
- The way of the vendor amounts stays as it is and comes first. Lines and TSM hang behind it.
- `Earnings.lua` stays free of the game and holds every rule about lines, marks and limits.
- One loot message costs the same with 1 line and with 1,000.
- The least distances are measured on what our own code draws.

**Non-Goals:**
- A second way to count, such as the player's money (R, trap 4).
- Any change to the XP history but D6 and D7, or to the price row.

## Decisions

### Amounts and lines

**1. A line is one text,** its fields with a blank between them:

| What | Text |
|---|---|
| Coins | `<time> <copper>` |
| Coins, a share | `<time> <copper> s` |
| Item | `<time> <vendor> <second> <count> <item>` |

- *time*: `GetServerTime()` at the message. *vendor*, *second*: copper for the whole count. *item*: what stands between `|H` and `|h` in the link of the message, such as `item:2589::::::::14:1491:::::::::`, and the link itself if it has no such part. It comes last, so it may hold anything.
- *vendor* is `?` while the item waits for its price, and `x` if it never comes. *second* is `-` without a TSM price.
- **Why a text.** Measured with LuaJIT on the owner's PC, outside the game, 20,000 lines:

| Form | In the file | In memory | Read in |
|---|---|---|---|
| Text with the item part | 58 bytes | 73 bytes | 5 ms |
| Text with the whole link | 97 bytes | 113 bytes | 6 ms |
| Table with the item part | 124 bytes | 224 bytes | 21 ms |

  1,000 texts are taken apart in 0.25 ms, and only the window does that. Adding one and removing the oldest of 1,000 takes 5 microseconds.
- The item part is enough: the game's own links hand exactly that to a tooltip (UI/`Blizzard_UIPanels_Game/Mainline/ItemRef.lua:6, 25, 392-394`), and `C_Item.GetItemInfo` takes it too (wiki). Name and quality come from the game each time, so they have its language and the present colors.
- Numbers are put into the text with `..` and not with `%d`, whose range in the client is not confirmed. `..` writes whole numbers of up to 14 digits in full.
- *Rejected:* a table for each line, for size and speed. *Rejected:* the item number alone: a cloak "of the Owl" would lose its values. *Rejected:* the whole link: it is larger, and its name keeps the old language.

**2. What a session and an entry get.** All fields may be missing, and missing is what every session and entry has today.

| Session | Entry | Holds |
|---|---|---|
| `lines` | `lines` | The list, **oldest first**. Their place is their order, never the time. An entry has it only with at least one line |
| `isCut` | `isCut` | true once a line went because of the limit of 1,000 |
| `isUnlisted` | `isUnlisted` | true if there is loot in the sums that no line could have |
| `listed` | | `coins + items` when this version last changed one of them (decision 5) |
| `secondMore` | `secondMore` | How much more the counted items bring by their TSM prices than at a vendor. Below 0 if less |
| `secondMissed` | `secondMissed` | true once an item was counted while the second value was not on. An entry has it only beside `secondMore` |
| | `isDropped` | true if its lines went because of the limit of 20 |

`BaggregateCharacterDB.trackerTSM` is `false` while the player has switched the second value off. Anything else is on, and nothing is written for that.

**3. The second value is saved as a difference.** Second sum = `coins + items + (secondMore or 0)`, for an entry `copper + secondMore`. Only `ns.getSecondSum(amounts)` in `Earnings.lua` works it out, for both kinds. It returns nil if `secondMore` is missing in an entry, is no whole number, or makes the sum less than 0 or more than `MAX_SECOND_SUM` = 1e12 copper.
- So loot without a TSM price is in it at its vendor price without any code, also what was looted while TSM was off, before the update, or with an older version in between. It can never lag behind `coins` and `items`.
- *Rejected:* a second sum of its own beside `items`. Every version that does not know it, and every pause of TSM, would leave a hole in it.
- 1e12 copper are 100,000,000 gold. Sixty times that, the most that a rate per hour can make of it, still is an exact number. A TSM price that would lift the sum above it counts as none.

**4. The order in which things happen is the protection.** For each message in `Tracker.lua`:
1. The amounts. Coins: `coins` and `hasShare`. Items: `waiting`, then for each price that is there `waiting[link] = nil` and `items` grows. This is today's code, and nothing new stands in between.
2. `listed`, the second value and the lines, in a loop of its own after **all** prices were counted.
3. Drawing the tracker.
4. The window with the list, last.

An error in 2, 3 or 4 so costs what stands behind it and never an amount. `pcall` stays what it is, for calls of another addon only.

At Reset: count what waits, `ns.toEntry`, `ns.addEntry`, clear the session (all as today), then draw. Only then `ns.moveLines(entry, session)`, which puts `lines` and the marks into the entry, `ns.limitLists(history, entry)`, `ns.showSaved(entry)` and `ns.followReset(entry)`. The entry is in the history before anything looks at a line.

**5. Whether an older version has counted in between is told by `listed`,** the same trick as `zonedSeconds`. Every version saves `coins` and `items`, but only this one brings `listed` along. `ns.reopenLines(session)` runs once after a login or a reload, and only for gold. It comes after `ns.reopenSession`, after the window is open and the zone is set, and is followed by the prices that have arrived meanwhile and a second drawing. So an error in a line costs neither the window, nor the zone, nor what is looted from then on:
- `listed` differs from `coins + items`, or is missing or damaged, and `coins + items` is above 0: `isUnlisted` becomes true, and with `items` above 0 `secondMissed` too. So a session from before the update and a visit to v0.0.14-alpha are one case.
- `lines` is no table: it becomes an empty one. Otherwise a new list is made of those that `ns.readLine` understands, the last 1,000 at most.
- A line with `?` whose item is not in `waiting` any more gets `x`: an older version has counted it and could not tell the line.
- If more pieces of an item wait than its lines with `?` have together, and the session is not `isCut`, `isUnlisted` becomes true: an older version has looted an item whose price had not come by the logout, which `listed` cannot tell, and this version counts it later without a line.
- `secondMore` that `ns.getSecondSum` refuses goes, and with `items` above 0 `secondMissed` becomes true.
- `isUsable` in `Tracker.lua` asks for none of the new fields, or the update would lose sessions.

The lines of an entry are not checked at the login. Who shows them takes only what `ns.readLine` understands.

**6. When the price arrives,** `ns.countWaiting` knows link and count. For each link it goes over the lines **from the newest back**, gives every line with `?` and exactly this item part its values, and stops as soon as the counts of these lines add up to the count that waited.
- A price that the game knows at once so touches the newest line only. Several lines of one link each get their own count. If one was cut meanwhile, the search ends at the oldest line, and the amount is right anyway, because it comes from `waiting`.
- Exactly this part, never the item number: after a new level the same item has another link (R, C9), stands on `waiting` a second time, and finds its own lines.
- *Rejected:* a saved table from links to places in the list. It is one more thing that can be damaged, and every cut would move the places.

**7. The functions of `Earnings.lua`:**

| Function | Does |
|---|---|
| `ns.startSession(...)` | as today, with `lines = {}` and `listed = 0` |
| `ns.addCoins(session, copper, isShare, time)` | new, takes over the sums from `countCoins` in `Tracker.lua`. Returns the line |
| `ns.addItem(session, link, count, time)` | as today, then the line with `?`. Returns the line |
| `ns.countWaiting(session, getPrice, getSecondPrice)` | as today, then decision 6. `getPrice` returns price, quality and how the item binds. `getSecondPrice(link, quality, bindType)` returns the second price of one item, nil for none, and as its second value whether the second value is off. nil in place of the function also means off. It is called only after all vendor amounts are counted. Returns whether items grew, and `{ [old line] = new line }`, nil if none changed |
| `ns.reopenLines(session)` | decision 5 |
| `ns.readLine(text)` | Returns `{ time, copper, second, count, item, isShare, isWaiting, isLost }`, or nil for whatever it does not understand, also for what is no text |
| `ns.getSecondSum(amounts)` | decision 3 |
| `ns.toEntry(...)` | as today, with one value more at the end: whether the second value is on. If it is and the session has no `secondMore`, the entry gets 0, so that a session with only coins has a second value too |
| `ns.moveLines(entry, session)`, `ns.limitLists(history, newest)` | decisions 4 and 8 |

**8. Twenty lists.** `ns.limitLists(history, newest)` counts the entries with `lines`. While there are more than 20, the last one in the history that is not `newest` loses `lines`, `isCut` and `isUnlisted` and gets `isDropped`. It passes over anything in the history that is no table. No sum, no `secondMore` and no place in the list changes.
- It runs only at Reset. A deleted entry takes its lines along, and the next Reset finds room.
- *Rejected:* the first 20 places of the history. An old session of another character would lose its list in the moment it is saved.

### TSM

**9. `ns.getSecondPrice(link, quality, bindType)` in `TSM.lua`** returns whole copper for one, or nil. It uses the same `getPrice(link)` as the bag scan, and so the same memory for each link, the same `pcall` and the same five errors.
- Nil at once unless `quality` is above Poor and `bindType` is None, OnEquip or OnUse of `Enum.ItemBind` (R, B6). So pickup, quest and everything unknown get none, and TSM is not asked for them.
- It asks neither of the two switches and not `ns.getTSMState`. Who calls it does. `ns.addTSMPrices` stays as it is.
- `ns.getVendorPrice` in `Bags.lua` returns the bind type as its third value, return 14 of the call it makes anyway (Docs/`ItemDocumentation.lua:651`). So `Bags.lua` still is the only one that asks for prices.

**10. When the second value is on** is decided in `Tracker.lua`:
- `ns.isTrackerTSMOn()` reads the switch, `ns.switchTrackerTSM(isOn)` writes it, nil or `false`, forgets the yes below and draws tracker, list and options anew. The box and Defaults call it, and nothing else.
- `ns.hasSecondValue()` returns whether it is shown: the switch is on, and `ns.getTSMState()` has been `"works"` once since the login or the last click on the switch. A yes stays, a no is asked again at every measuring, at every drawing of the amounts and by the history before a tooltip. When a no becomes a yes while the tracker is visible, it is measured and drawn anew.
- **Whether an item is counted with TSM is asked anew each time:** the switch is on and the state is `"works"` now. `Tracker.lua` always hands `ns.countWaiting` the same function, and that asks this for each item. While the answer is no, it returns nil and true for "off", and `ns.countWaiting` sets `secondMissed`. So even the question whether TSM has prices comes after all vendor amounts, and an item behind the fifth error of a batch is marked at once, while the line stays in sight.
- TSM has its prices from `PLAYER_LOGIN` on (`forever-api.md`, "Functions of TradeSkillMaster"), and the tracker opens at `PLAYER_ENTERING_WORLD`, which comes later. So the first look after a login already gets a yes.

### Windows

**11. What moves where.**
- `UI.lua` gets what several windows need: `ns.measureSums(fontString, height, texts)` and `ns.hangSum(fontString, height, point, relativeTo, relativePoint, x, y)` (decision 12), `ns.fitNumber(window, text, room)` (D4), and `ns.createListWindow(name)`: a window from `ns.createWindow` with two thin lines, list, scroll bar and X with its own handler, in `UISpecialFrames`, in the fields `upperLine`, `lowerLine`, `list`, `view`, `scrollBar`, `closeButton`. `ns.layOutTop` places a line between number and time if the window has one in the field `secondLine`, and `ns.layOutBottom` takes a list of rows without an icon instead of one.
- `HistoryWindow.lua` builds on `ns.createListWindow` and hands out what a place looks like: `ns.createZone`, `ns.drawZone`, `ns.getZoneWidth`, `ns.formatDay(seconds)`. Its description gets five fields that `XPHistory.lua` leaves out: `click(entry, window)`, with the history as its second value because the list opens beside it, `isOpen(entry)`, `ask(entry)` for the first line of the question, `onDelete(entry)`, and `hangsLeft(window)`, whether the tooltip of a row hangs on its left. Only with `click` are the rows of the type `Button`. So the XP history stays as it is apart from D6 and D7.
- **`LootWindow.lua` is new,** after `XPHistory.lua` in the TOC: the window, its rows, the button in the tracker and what waits. It reads sessions and entries and never writes one.
- `Tracker.lua` stays the only owner of the running session. `ns.getGoldSession()` hands it out for reading. Its second value `lineCount` says how many lines were written since the login, because the number of lines in the session stands still at 1,000 and so cannot tell how many are new.

| Who calls | Function of `LootWindow.lua` | When |
|---|---|---|
| Tracker, history | `ns.toggleLoot(opener, entry)` | A click. `entry`: nil for the running session. `opener`: the window to open beside |
| Tracker | `ns.followLoot(changed)` | After each counted message and each price. `changed`: from `ns.countWaiting`. It gets no line, because the window may have been drawn anew since that was written, and finds the new ones with `lineCount` |
| Tracker | `ns.drawLoot()` | After Start, Pause, Resume and a change of the second value |
| Tracker | `ns.followReset(entry)` | After Reset, nil if nothing was saved. Also draws anew if the session that is shown has just lost its list to the limit of 20 |
| Tracker, history | `ns.closeLoot(entry)` | Without a sound. With an entry only if that one is shown |
| History | `ns.isLootOpen(entry)` | For the lit row |
| History | `ns.isLootRightOf(window)` | Before each tooltip of a row: whether the list is open and reaches beyond the right edge of the history at its height. Then the tooltip hangs on the left |

All but the first return at once while the window is closed. `LootWindow.lua` calls `ns.setLootButton(isOpen)` and `ns.markLoot()` for the pressed button, and for the lit row and its tooltip. The second it calls once more when the list has got its place, because the side of the tooltip goes by that.

**12. The seven faults,** in the order of "Faults found" in the sheet, and where they are fixed:

| | Fault | Fix |
|---|---|---|
| D1 | The number stands too far right, in both forms of the gold tracker and in the gold history | `ns.hangSum` with `CENTER` |
| D2 | The last coins stand out over the end, in the tracker, the gold history and the sample on the options page | `ns.hangSum` with `RIGHT`, columns measured with `ns.measureSums` |
| D3 | Names and digits meet from about 1,000,000 gold on | The gold column has room for the widest of 88,888 gold and what the rows show |
| D4 | The number reaches the button of the small form | `ns.fitNumber`: not higher than leaves 8 on both sides, in both forms, gold and XP |
| D5 | From 100 hours on the time meets "Paused" | The box of the time is then as wide as "000:00:00", gold and XP |
| D6 | The red X lies on the amount above | 12 by 12 and 0.5 lower, 24 by 24 to click, both histories |
| D7 | Two sentences stand 9 left of the middle | 9 further right, both histories |

- Both new functions go by `ns.getCoinRoom(text, height)` of `RowLayout.lua`, which returns shift and growth. Drawn width = told + growth. `CENTER` hangs at -shift, `RIGHT` at -(shift + growth / 2), `LEFT` at -(shift - growth / 2). Without a coin all are 0, so colorblind mode, "--" and XP need no question of their own.
- **Whoever writes a sum hangs it in the same step,** because the number of coins changes with it.
- D3 and D5 can make a window wider. Then it is measured anew in the moment the amount or the time passes the limit, and the upper left corner stays.

**13. The list of the window.** `WowScrollBoxList`, as in the histories. Its elements are small tables, `{ line = text }` or `{ day = text }`, the newest first, made when the window opens.
- **Tables, not the texts themselves:** the list keeps its rows at a new entry only if every element is a table (UI/`Blizzard_SharedXML/Shared/Scroll/ScrollBoxListView.lua:715-723`). With texts each loot would draw all rows anew and end the tooltip.
- A new line goes in with `provider:InsertAtIndex(element, 1)` (UI/`Blizzard_SharedXML/DataProvider.lua:69`). Above 1,000 lines the last element goes with `RemoveIndex`. If more than ten wait, if the new line is of another day than the one on top, or after a change of the size, everything is built anew instead.
- *At its top* is `list:IsAtBegin()`, also for a list that is too short to scroll. *The mouse is on it* is `list:IsMouseOver()`. A list without a line has nothing that could move, so there new loot comes in at once, also with the mouse on it. What waits comes in when the mouse leaves a row or the list, which gets `EnableMouseMotion` for that, when the list was scrolled (`BaseScrollBoxEvents.OnScroll`), and at a click on "3 new", which first calls `ScrollToBegin` without a glide.
- `changed` of `ns.countWaiting` is looked up by the old text. Two lines with the same text get the same new one, so nothing can be mixed up. Only elements that show `?` are looked at.
- **One function lights a row and first puts out the one before,** as in the histories.
- The tooltip of an item is made with `ns.addTooltip`, `SetHyperlink` with the item part, then the last line of ours. The game calls it anew every 0.2 seconds, so our line is there again after the game has built its own part anew.
- Icon and item number come from `C_Item.GetItemInfoInstant`, name and quality from `C_Item.GetItemInfo`, which also makes the game load the item. While the window is visible and a row lacks its name, it listens to `GET_ITEM_INFO_RECEIVED` and draws only the rows of that item number. An item that did not arrive is not asked for again until its row is drawn anew.

**14. What it costs.** A test counts it:

| When | At most |
|---|---|
| One loot message, window closed, 1,000 lines | One line in, one out. No frame, no text set and no width asked in `LootWindow.lua` |
| The same with the window open at its top | One row drawn, two with a new day, and three at the first midnight, because the old day gets its line too. Four widths. A value with more digits than any in the list costs one more for each column, so with TSM coins ask for at most 5 and an item for at most 6. No new frame once 12 rows are there |
| The same while the player reads | No row drawn. The sums and "3 new" |
| A price arrives | Its own rows and the sums |
| Opening 1,000 lines | 12 rows drawn, 100 widths |
| 20,000 loot messages into a full list, `Earnings.lua` alone | 2 seconds in the test |

- **A width is asked for each form of a sum and not for each line:** all digits are equally wide in this font, so every digit counts as an 8, and lines with as many digits of gold, silver and copper need one question together.
- Only the visible rows exist. The window asks for no time and has no ticker: the tracker calls it.

**15. Rows that take a click and still drag the window.** A gold row is a `Button` with `RegisterForDrag("LeftButton")`, which hands `OnDragStart` and `OnDragStop` on to the scripts of its window. The game's bag slots take both in one frame (UI/`Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1653, 1683, 1830`).
- Whether the client sends a click after a drag that ends on the same row is not confirmed. So the row notes at `OnMouseDown` that nothing was dragged and at `OnDragStart` that something was, and `OnClick` does nothing in the second case. It works either way.
- A row that is taken away in the middle of a drag, for example at Reset, ends the drag, because nothing says that the client still sends `OnDragStop`.

**16. The page.** `Options.lua` draws from the top down, so the order of the calls gives the places of the sheet, 62 to 565. `addSwitch` learns the smaller label that stands 15 further right. `TSM_NOTES` moves above both pages. The new switch is gray without a note while `ns.getGoldStatus().isOff`, else as the one on "Price Row".
- The page then ends at 565 of 601. One more row of 35 would end at 600, and then it is full.

**17. Fight and taint.** Frames and textures of ours only. `BaggregateLoot` is created while the files load, its rows when they are first needed, as in the histories. Nothing hooks or writes anything of the game. The list reads no bag, sells and uses nothing, and a click on a line does nothing, so no protected function is near. `UISpecialFrames` closes the window also when the player loses control of the character. New globals: only the frame name `BaggregateLoot`.

### Tests

**18. `tests/window_spacing_test.lua`,** in the way of `tests/spacing_test.lua`. It loads the files of the addon with the stand-ins of `tests/own_frames.lua`, brings each window into a state with the functions of the addon, takes the edges of everything that is visible, and compares each two parts with the table in `tracker-windows`, "Nothing in our windows touches".
- **Its numbers are its own,** written out from the sheet, "Least distances", and from "Measured" of `space-price-row`: digits, coins, blanks, letters, the clear margins of the signs, and that a sum is drawn 1.4 wider and 2.7 further right for each coin than the client tells. It never reads one from `ns.sizes`, `ns.ROW_GAPS` or `ns.getCoinRoom`.
- **It collects and then fails:** it names each pair that is too near once, with the worst distance and its case, and stops at the end. So one run shows all faults.
- It stops at a visible text, picture or button that it does not know, so nothing can be added without a distance.
- **Cases:** six Text Sizes; the client's words in English, German and Russian from its dump; coins and letters; 1 copper, 99 gold 99 silver 99 copper, 1,234 gold, 88,888 gold 88 silver 88 copper and 1,234,567 gold; running, paused, loading, first minute, no session; 59 minutes, 99:59:59 and 100:00:00; both forms; gold and XP. Histories: one entry, four, six, a dungeon, a plus, incomplete, pointed at with its X, not compared. Later with and without TSM, and the list: 0, 5 and 40 lines, waiting, 24 and 12 hours, two days, each sentence and each note.
- **At most 20 seconds here** at low priority. If it is more, languages go together with half of the Text Sizes each, never a state.

**19. `tests/loot_test.lua`** plays the window with every file of the TOC but `Bags.lua`, as `tests/history_test.lua` does. Whole situations, each with what the player sees. The rules of lines are in `tests/earnings_test.lua`, the way from message to amount in `tests/tracker_test.lua`.
- **The vendor amounts are compared, not looked at:** the same random session of 3,000 messages, prices that come late, pauses, reloads and new levels is played with its lines, with a damaged list after each reload, without TSM, with it, with errors and with odd answers. The test adds up by itself what it has sent, and `coins`, `items`, the entry and its rate are the same as that in all of them.
- `tests/own_frames.lua` learns: lists of ten rows, rows of the type `Button`, `InsertAtIndex`, `RemoveIndex`, `IsAtBegin`, `ScrollToBegin`, `ForEachFrame`, the callback `OnScroll`, rows that stay with their element, a click after a drag **in both ways**, `SetHyperlink`, `TimeUtil.BetterDate`, `GetCVarBool`, and money with `|T` in the tests that measure.

## What meets

| What | What holds |
|---|---|
| The price arrives inside `ns.addItem`'s own message | The new line goes to the window once, already with its value (decision 13) |
| Reset while an item waits | The entry is incomplete, as today, and its line has `?`, which a saved session shows as "--" |
| Reset while "3 new" waits | The lines are in the session, only the window has held them back. It shows the entry from its top |
| A line is cut while the mouse is on it | It is the oldest, and the list is not touched while the player reads. It goes when what waits comes in |
| 1,000 lines wait while the player reads | They count as one: everything is built anew when they come in |
| The switch for TSM is clicked while the player reads the list | The columns change at once, and the list starts at its top. The click was the player's |
| TSM's fifth error comes with an item of the tracker | The item counts at the vendor price. Row and preview of the bags have one price from their next scan on |
| The session shown is deleted, or loses its list to a 21st | Deleted: the window closes. Lost: it is drawn anew with the sentence |
| Another character saved its 21st session | The limit counts all together, so a list of this character may go. The window says so |
| Text Size or colorblind mode changes | `ns.fitWindow` with the corner in place, the list from its top, as in the histories |
| The interface is hidden | The game closes the list as it does the histories, and it stays closed |
| The tracker shows "--" in the first minute | So does the line "TSM", and the list already has its sums |

## Where this makes the sheet exact

| Sheet | Here | Why |
|---|---|---|
| "Nothing looted yet." for every session without a line | With `isUnlisted` the sentence is "Loot before the update is not listed. The sum counts it.", and the note line stays empty | The sum on top is not zero then |
| "Loading..." for an item without a price | In a saved session "--" | Nothing loads there any more |
| "<Click for its loot>" at every row | "<Click to hide>" at the row whose loot is open | A second click closes it |
| Texts of the options page | The tooltips of "Text Size" and "Gold tracker" and both texts of Reset Position name the list of loot too, in these words | Its place is lost and its text follows as well, and nothing else would say so |
| 12 hours, "Started" (mockup: 24 hours) and "Coins, your share" (mockup: gray in one picture) | 12 hours, and gold | Slips of the mockup, the sheet is right |
| Notes of the tracker | With an incomplete session as today, that one comes first | The sheet names only the places after the first minute and before the share |
| Sums on top at .65 | While any item of the session waits, from the same moment as "Loading..." in the line. The tracker still waits for the next second, as today | The line is there at once, so a pale sum explains it |
| Yellow sign beside "Incomplete" in the gold history, in the middle of its line | 1.5 lower (`SIGN_LOWER` in `HistoryWindow.lua`), and its word stays in line | It touched a name with a letter like "g" above it by .19 at 86%, and the sign of a dungeon behind the name by 1.43 at 86% and 1.0 at 100%. Neither pair is in the sheet's table: the name needs .9, and the sign of the dungeon must not be touched |
| Gold tracker 395 wide at 200% | 401 | The room for the coins makes the row wider than the buttons. 395 is the width of before |
| From 100 hours on the box of the time is as wide as "000:00:00" | From 1,000 hours on it gets the room of one more digit again | Else the time would meet "Paused" once more |
| "New lines" come in only while the mouse is not on the list, without an exception | Into a list without a line they come in at once, also with the mouse on it | Nothing in it could move, and "Nothing looted yet." beside "1 new" would be odd |
| Nothing about the side of the tooltip of a row. It hangs on the right (sheet of `keep-session-history`) | While the list is open to the right of the gold history, or over its right edge, the tooltip hangs on the left, also at once after the click that opens the list. That of the red X stays on the right | It covered a part of the list, and did so again at each row that was pointed at |
| No fault found in neighbouring coin columns | They were 7.45 apart instead of 8 at 200% | The same cause as D2, and gone with it |
| List 361, 380, 447 and 466 wide, at 200% 590, 704 and 743 | That is with letters, in colorblind mode. With coins 391, with 12 hours 410, with TSM 507 and 526, at 200% 609, 648, 824 and 863 | "88 88 88" with coins needs 99.35 instead of 70 at 100%. The heights stay, and the test checks both |

## Risks / Trade-offs

- **TSM's terms may forbid what this shows or saves.** → Nobody has read them (task 6.1 of `add-tsm-prices`). `ns.hasSecondValue` and `ns.getSecondPrice` are the only ways to it, so switching it off for good is one change, and `secondMore` in the saved file would have to be removed.
- **A coin is drawn differently at other heights than was measured,** at 15 in the price row. → Checks 10.1 and 10.6. The rule has one place, `ns.getCoinRoom`.
- **A click comes after a drag.** → Decision 15, check 10.2.
- **The clear margins of the arrow beside "3 new" and of the X at 12 are not measured.** → Check 10.5. Both are one number each.
- **An item of the list raises an error in `SetHyperlink`.** → The game's own links use the same call. An error there ends only the tooltip.
- **TSM cannot read links "of the ...".** → Then they count at their vendor price, and five such items end the second price everywhere until `/reload`. Check 10.13, open since `add-tsm-prices`.
- **The tests get slower.** → Limits of 20 seconds for the first new test and 10 for the second.
- **Rows are reused while the wheel turns fast,** and a strip could stay. → One function lights rows (decision 13), as in the histories, whose check 7.3 is open.
- **Realm time and the computer's time differ.** → The tooltip of the list button says whose clock it is. Check 10.14 only tells how large the difference can be.

## New names of the game

| Name | Source |
|---|---|
| `C_Item.GetItemInfo`, return 14, in `Bags.lua`; an item part in place of a link | Docs/`ItemDocumentation.lua:626-657`; the second from the wiki, `API_C_Item.GetItemInfo` |
| `GameTooltip:SetHyperlink(item)` with the part between `|H` and `|h` | UI/`Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:590`, Docs/`TooltipInfoDocumentation.lua:337`; used like this in UI/`Blizzard_UIPanels_Game/Mainline/ItemRef.lua:25, 392-394` |
| `provider:InsertAtIndex(element, index)`, `RemoveIndex(index)` | UI/`Blizzard_SharedXML/DataProvider.lua:69, 166` |
| `list:IsAtBegin()`, `ScrollToBegin(noInterpolation)`, `ForEachFrame(func)`, `list:RegisterCallback(BaseScrollBoxEvents.OnScroll, func, owner)` | UI/`Blizzard_SharedXML/Shared/Scroll/ScrollController.lua:160`, `ScrollBox.lua:296, 594, 2-10, 277` in the same folder |
| `ScrollBoxConstants.NoScrollInterpolation` | same folder, `ScrollBox.lua:12-28` |
| `TimeUtil.BetterDate(format, seconds)` | UI/`Blizzard_SharedXML/TimeUtil.lua:46` |
| `TIMESTAMP_FORMAT_HHMMSS_24HR`, `TIMESTAMP_FORMAT_HHMMSS_AMPM`, both with a blank at the end | GS:22882, 22883 |
| `GetCVarBool("timeMgrUseMilitaryTime")`, and `CVarCallbackRegistry` with that name | UI/`Blizzard_FrameXMLUtil/GameTimeUtil.lua:9-10`, Docs/`CVarDocumentation.lua:51`, client dump `CVars.lua:1622`; the second in UI/`Blizzard_SharedXMLBase/CvarUtil.lua:132-143` |
| `minimal-scrollbar-small-arrow-top`, `-over`, `-down`, 17 by 11 | client dump, `AtlasInfo.lua:2408-2410` |
| `SOUNDKIT.U_CHAT_SCROLL_BUTTON` | UI/`Blizzard_SharedXML/Mainline/SoundKitConstants.lua:68`; used by the scroll bar, `Shared/Scroll/MinimalScrollBar.xml:66` |
| `button:RegisterForDrag` and `OnClick` in one frame | UI/`Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1653, 1683, 1830` |

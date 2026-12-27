## Why

The gold tracker says how much an hour brought in, but not what it was made of, and it knows only what a vendor pays. The owner said on 2026-12-27: "Now when we added tsm integration we want get back working on gold tracker and adding new capabilities. We want plan following: * Verbose history of tracker, so it will be possible to view each gold income with timestamp * optional integration with TSM * design polishing, ensuring nothing collides".

## What Changes

**Planned and built on 2026-12-27, groups 1 to 9. It goes out as v0.0.15-alpha on the same day, on the owner's order.** The owner's looks in the game (group 10) are still to come. The owner ordered the plan, and then: "Release it". The main session has looked at [mockup.html](mockup.html) as a picture and takes every recommendation of [build-sheet.md](build-sheet.md) as it stands.

- **A list of every income.** A new window, "Loot of This Session", has one line for each coin and item that the game reports: time with seconds, icon, name, count and value, the newest on top. It opens with a small button in front of "Total" in the large gold tracker, and for a saved session with a click on its row in the gold history.
- **Nothing in the list moves while the player reads.** New loot waits, and "3 new" says so.
- **A second value from TradeSkillMaster (TSM), if the player has it.** The tracker, the list and the tooltip of a saved session also say what the same loot brings if everything with a TSM price is sold at the auction house and the rest to a vendor. The large number, the best session and the bars go on with the vendor price.
- **A switch for it on the page "Baggregate",** for each character, on at first. For that the first page is put in a new order.
- **Limits, and the window says so:** the last 1,000 lines of a session, and lists only for the last 20 saved sessions. **The amounts never come from the lines.** They are counted as today, and a missing line changes none.
- **Room in all windows.** Seven faults are fixed in both trackers and both histories, where coins, times, the red X and two sentences touched something or stood off the middle. A test measures the distances from then on.

Not part of this change:
- A sum per item, a filter, sorting, or an export of the list.
- Quest money, sales, mail, trades, auctions and costs. What counts as loot stays as it is.
- Taking off the cut of the auction house, a choice of the TSM price, or reading prices anew for loot that is already counted.
- A way to the list from the small form, the menu of the gear, the minimap or the chat.
- A list or a second value for the XP tracker. It only gets the room.
- The release. The owner ordered it on 2026-12-27.

**Builds on** `space-price-row` and everything before it, all built and released, none archived.

## Capabilities

### New Capabilities
- `loot-list`: every coin and item of a gold session with its time and value, and the window that shows them
- `tracker-tsm`: a second value from TradeSkillMaster in the gold tracker, its list and its history

### Modified Capabilities
- `earnings-tracker`: when the gold tracker may get wider or higher, and a note that comes before the one about the group share
- `session-history`: the question before deleting names the list
- `session-places`: every session of the gold history has a tooltip, which hangs on the left while the list of loot is in its way
- `tracker-windows`: the second value in the small form, and least distances in all our windows
- `options-page`: a new order of the first page, the new switch, and the list of loot in Text Size, Reset Position, Defaults and switching off
- `tsm-prices`: the gold tracker is no longer as it is without TSM

## Order of archiving

The order in the proposal of `space-price-row` stays, and **this change comes after it, as the seventeenth and last.** It replaces thirteen older requirements in their newest wording: "Why coins grow when others loot" from `track-earnings`, "Tracker window" and "What the small form tells on pointing" from `minimize-trackers`, "Deleting an entry" from `keep-session-history`, "Small form of a tracker" from `keep-xp-history`, "Naming the places" from `mark-dungeons`, "A second price from TradeSkillMaster" from `add-tsm-prices`, and from `add-highlight-row` "The page Baggregate and the ways to it", "A tracker that is switched off", "Settings count at once and are kept", "Text size of our windows", "Reset Position" and "Defaults". All seventeen were archived in this order in a throwaway copy, and the result is valid in strict mode.

**Older decisions that this change replaces:**

| Change | Decided there | Now |
|---|---|---|
| `track-earnings` | "A price source such as TradeSkillMaster comes later. Until then only vendor prices count." The widest amount there is room for is 88,888 gold, and no amount changes the size of the window | The second value is there. Above 88,888 gold, and from 100 hours on, the window may get wider |
| `keep-session-history` | Rows of the history take no clicks, so that the window can be dragged by them. The tooltip of a row hangs on its right. The red X is 14 by 14 | Rows of the gold history take a click and still drag the window. Their tooltip hangs on the left while the list of loot is in its way. The X is 12 by 12 in both histories, with the same 24 by 24 to click |
| `minimize-trackers` | The small form has three things: title, number, time | With TSM a fourth line, 16 higher |
| `add-options-page` | The order Bag Panel, Trackers, All Windows | Text Size, its preview and Window positions first and without a heading, then Bags, then Trackers |
| `mark-dungeons` | A complete gold session in one open zone has no tooltip | Every row of the gold history has one |
| `add-tsm-prices` | "The gold tracker, both histories and the tooltips of items stay as they are", and number 1 of its assumptions: a TSM price for looted items in the gold tracker is not in the change | It is in this one. The price row stays as it is |
| `space-price-row` | Coins in trackers and histories are not counted where they are drawn, because "nobody has reported a fault there" | They are |

**Older checks, if they are done with a version that holds this change:**

| Change | Void | Read with the new rule |
|---|---|---|
| `track-earnings` | | 9.1, 9.9, 9.11: the tracker has the list button in front of "Total", with TSM two lines more. Compared with the mockup and the sheet of this change |
| `keep-session-history` | | 7.3, 7.5: a click on a row opens its loot, and the question names the list if there is one. 7.8, 9.4: the two sentences stand 9 further right. 7.9, 9.5: compared with this mockup. With TSM on the tracker is higher |
| `track-xp`, `keep-xp-history` | | 7.2, 7.6 and 5.5, 5.6, 5.8: the X is smaller, and Reset Position also places the list of loot |
| `minimize-trackers` | | 7.2, 7.5, 7.7, 7.9: with TSM the small gold tracker has the line "TSM" and is 16 higher, and its tooltip has "TSM" below Total |
| `add-options-page` | in 5.2 and 5.10 the heading "All Windows" | 5.2, 5.10: Text Size stands first, and there is a third switch below "Gold tracker". 5.5: the list of loot goes back to its place too. 5.7: it closes with the tracker. 5.8: Defaults also switches TSM in the gold tracker on |
| `mark-dungeons` | | 5.2, 5.6: every row of the gold history has a tooltip, which ends with a green line |
| `mark-item-types`, `mark-boe-gear` | | 8.7, 8.12 and 3.6, 3.8: "Item signs" stands 132 lower on the page |
| `add-highlight-row` | | 9.10, 9.11: the row "Price row" is no longer the first on the page, and Reset Position is above it |
| `add-tsm-prices` | | 6.3 decides for the gold tracker too. 6.4: the same notes stand on the page "Baggregate". 6.8: with the gold tracker and the list open as well |

## Impact

- **Two new files in the addon, `LootWindow.lua` and `LootWindow.xml`,** so the game has to be restarted completely after the update. `Earnings.lua`, `TSM.lua`, `Bags.lua`, `UI.lua`, `Tracker.lua`, `HistoryWindow.lua`, `History.lua`, `XP.lua`, `Options.lua` and `Baggregate.toc` change. `XPHistory.lua`, `Summary.lua`, `RowLayout.lua`, `PriceRow.lua`, `Signs.lua`, `Highlight.lua` and `Leftovers.lua` do not.
- Two new tests, `tests/window_spacing_test.lua` and `tests/loot_test.lua`. All tests together took 98 seconds on the owner's PC before, with the game running. Now they take 108 to 125 seconds, depending on what else runs.
- **More is saved:** the lines of the running session for each character, and those of 20 sessions for the account. A full list is about 58,000 characters, so all of them are at most 1.2 MB. Reading them in takes about 5 thousandths of a second (measured outside the game).
- An older version of the addon leaves all of it alone, and this one notices if such a version has counted in between.
- **TSM's terms for its price data are still unread** (task 6.1 of `add-tsm-prices`, only the owner can do it). This change shows values made from these prices in more places and keeps them in the saved file. If the terms forbid that, the switch, the second value and the saved values have to go again.
  **Note of 2026-12-27:** settled in part with [`name-auction-prices`](../name-auction-prices/proposal.md). One page of the terms, `/public-data`, was read on that day, because the owner named it. What it says is in [its `research.md`](../name-auction-prices/research.md). Still open, and only for the owner: the Terms of Service, and whether prices that Baggregate asks from the player's own TSM addon fall under the same terms.
- README.md, CHANGELOG.md, CLAUDE.md, three skills and `openspec/open-points.md`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them. "Sheet" and a number in brackets is its place in the list at the end of the build sheet, whose wording is kept.

**What the player loses or is not told**

1. Lines above 1,000, and those of all but the last 20 sessions of all characters together, are gone for good. The window says so only afterwards. (Sheet 1)
2. A Reset that saves nothing also loses the list. (Sheet 2)
3. Quest money, sales, mail, trades and auctions are in no line, and nothing says so. (Sheet 3)
4. While TSM is off, saved TSM values are out of sight, and what is looted then keeps its vendor price in the TSM sum for good. (Sheet 4)
5. One odd TSM price can make a TSM sum huge. It sets no record. (Sheet 5)
6. The computer's clock can differ from the one at the minimap. (Sheet 6)
7. Settings on the first page change places. (Sheet 7)
8. With TSM the tracker covers 40 more, small 16. (Sheet 8)
9. **Which list goes when a 21st session with a list is saved:** of the other 20, the one that stands lowest in the history, so the one started first. The session just saved always keeps its list, also if it was started long ago. Deleting a session brings no list back.
10. **If an older version of the addon has counted in between,** its loot is in the sums, but has no line and no TSM price. The list then says "Loot before the update is not listed. The sum counts it.", and with TSM the tracker says "TSM was off for some of the loot." Loot of that time that no vendor buys is not mentioned at all.
11. **An item whose price had not come by the Reset** has "--" in both columns of the saved list. It is in no sum, as today, and the session is marked "Incomplete". The list does not say which of the two belong together.
12. **Loot that the game hides or that cannot be read has no line.** The tracker says so, and so does "Incomplete" at the saved session. The list of the running session does not.
13. **Where only coins count, as in Korean, the list has only coins.** The tracker says why, the list does not.
14. **The gold tracker can get wider while it is open:** with an amount above 88,888 gold and from 100 hours on. Until now nothing changed its size, and such an amount lay on the names.
15. **A TSM price counts only up to 100,000,000 gold for the whole session.** One that would lift the sum above that counts as no price. Nothing says so. Loot without a TSM price still counts above it.
16. **The price row and the gold tracker share the limit of five errors of TSM.** If looted items cause five, the second line of the price row is gone until the next login or `/reload` too. In the tracker the second value stays in sight, what is looted from then on counts at its vendor price, and the note about TSM comes.
17. **An older session has no TSM value, and its tooltip does not say why.** The same goes for a session in which TSM was never there.
18. **The saved file gets larger,** by at most 1.2 MB for the account and 60 KB for each character. If the game crashes, the lines since the last login or `/reload` are lost with the rest of the session, as today.
19. **Only a click with the left button opens the loot of a saved session,** and besides the green line in the tooltip nothing on the row says that it can be clicked.
20. README and CHANGELOG tell of numbers 1 to 18. In the game, the tooltip of the new switch tells of 4 in part, and the list says what is missing in it.

**How it works**

21. Settled by the main session: one line per message, no sums per item, no filter, no export; sums never come from the lines; `first(DBMarket, DBRegionMarketAvg)`, else the vendor price; price fixed at the loot; vendor price for best session and bars. (Sheet 9)
22. Item names in the quality color are an exception to our rule. Blue and purple reach 4 to 1 on this ground instead of 4.5, as elsewhere in the game; border and tooltip repeat the quality. (Sheet 10) The line does not have the name of the quality, as every other row of ours does: it has no room for it, and border and tooltip say it.
23. **The price is fixed when the item is counted,** which is at the loot or, if the game still has to load the item, when its price arrives. The time in the line is always that of the message.
24. **What counts for TSM is told by how an item binds:** never, when equipped or when used. Everything else, also what the game does not tell, is counted at its vendor price, and so is what is gray. A piece that binds when equipped counts with its TSM price, although the player may wear it later.
25. **"TSM was off for some of the loot." goes by items only,** whatever they are worth, because coins have no TSM price. One exception: if an older version has counted in between, it also comes when that was only coins, as long as the session has any items.
26. **With 12 hours the line "Started" has the 12-hour time too,** and "Coins, your share" is gold as "Coins". In both the mockup shows something else in one picture.
27. **A running session that has only loot from before the update** shows the sentence about the update in place of "Nothing looted yet.", which would be wrong.
28. **The row whose loot is open says "<Click to hide>"** in its tooltip instead of "<Click for its loot>", because that is what the click does.
29. **Five texts of the page name the list as well,** which the sheet leaves open: the tooltips of "Text Size" and "Gold tracker", both texts of Reset Position, and the question of Defaults. Otherwise the player would not be told that its place is lost too, nor that Defaults leaves the lists alone.
30. After Reset Position the list opens as the last of our windows, so the others get the better places.

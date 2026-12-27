"Decision" is a decision in `design.md`, D1 to D7 are the faults of decision 12, "sheet" is [build-sheet.md](build-sheet.md), "R" is [research.md](research.md). Names in quotes are requirements or scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` and `forever-api.md` in the task that first uses them.

Each group is one coder run and ends with an addon that works and with all checks passing. None waits for a check in the game. **The vendor amounts must not change in any group:** where a test of today expects an amount, a rate or an entry, that number stays.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 Room in the windows | nothing | trackers and histories in which nothing touches |
| 2 A line for every income | 1 | nothing to see yet, but every loot is noted and kept with the session |
| 3 The TSM price of looted items | 2 | nothing to see yet, but the second value is counted |
| 4 The second value in the tracker | 1, 3 | the line and the row "TSM", in both forms |
| 5 The page "Baggregate" | 4 | the new order, and the switch |
| 6 The list of loot | 4 | the button in front of "Total" and the window, for the running and the just saved session |
| 7 New loot while the list is open | 6 | nothing moves while reading, "3 new" |
| 8 The gold history | 6 | the click on a row, tooltips, the question |
| 9 Documentation | 8 | README and CHANGELOG |
| 10 Looks in the game | 9 and a release | |

## 1. Room in the windows

Files: `UI.lua`, `Tracker.lua`, `HistoryWindow.lua`, `History.lua`, `XP.lua` (only if `ns.fitNumber` or the box of the time needs it), `Options.lua` (only the sample), `tests/window_spacing_test.lua` (new), `tests/own_frames.lua`, and the expected places in `tests/tracker_test.lua`, `history_test.lua`, `xp_test.lua`, `xp_history_test.lua` and `options_test.lua`. Expected numbers come from the sheet, worked out by hand, never copied from what a test prints.

- [x] 1.1 `tests/window_spacing_test.lua` for the four windows as they are today (decision 18), **before** anything is fixed. Verify that it fails on the unchanged addon and names every one of D1 to D7, each at least once with its distance and its case. Report the list. If it names anything else, report that too: it is a wrong number in the test or a fault that the sheet does not know
- [x] 1.2 D1, D2 and D3: `ns.measureSums` and `ns.hangSum` in `UI.lua`, used for the number, the columns of the tracker, the rate in the gold history and the sample on the options page (decision 12). Verify 1.1 names none of the three any more, `tests/tracker_test.lua` covers "More than 88,888 gold" with the corner in place, and a sum that goes from three coins to one ends at the same edge
- [x] 1.3 D4 and D5: `ns.fitNumber`, and the box of the time from 100 hours on, both for gold and XP. Verify "Large number in the small form" and "100 hours" in `tests/tracker_test.lua` and `tests/xp_test.lua`, also when the 100th hour comes while the window is open
- [x] 1.4 D6 and D7 in `HistoryWindow.lua`. Verify in `tests/history_test.lua` and `tests/xp_history_test.lua`: the X is 12 by 12 and 24 by 24 to click, and both sentences stand in the middle of the window, also "No room for the sentence"
- [x] 1.5 Verify `tests/window_spacing_test.lua` passes, takes less than 20 seconds here at low priority, and prints how many cases it has measured. Then, in a throwaway copy from `mktemp -d`, put each of the seven fixes back alone to how it was in commit 673938f and verify that the test fails and names its pair. Report what it said. Verify all checks pass, and `git diff --stat` shows no change in `RowLayout.lua`, `PriceRow.lua` and `XPHistory.lua`

## 2. A line for every income

Files: `Earnings.lua`, `Tracker.lua`, `tests/earnings_test.lua`, `tests/tracker_test.lua`. Nothing visible changes.

- [x] 2.1 `Earnings.lua`: `ns.readLine`, `ns.addCoins`, the line in `ns.addItem`, decision 6 in `ns.countWaiting`, and the limit of 1,000 (decisions 1, 2, 4, 6 and 7), with the head of the file saying what the new fields hold. `getSecondPrice` may be nil and is nil until group 3. Verify `tests/earnings_test.lua` covers "One body", "The same item twice", "Three lines wait for one item", "A new level in between", "A price that comes late", "Exactly 1,000", "One more", a link without `|H`, an amount above 2^31, and `ns.readLine` with everything that it must not understand: no text, an empty one, missing fields, letters in place of numbers
- [x] 2.2 `ns.reopenLines` (decision 5). Verify the test covers a session of today without any new field, "An older version in between" once with coins and once with an item, "An older version without loot", a line with `?` whose item an older version has counted, and damaged fields: `lines` as number, text, table with holes, with numbers and with 5,000 lines, `listed` and both marks of every wrong type. Each time time, coins, items and `waiting` are untouched
- [x] 2.3 `ns.moveLines` and `ns.limitLists` (decisions 4 and 8). Verify the test covers "The 21st session", "Started long ago", "One in between is deleted", entries without lines in between, an entry that is no table, and that `copper`, `seconds` and the order of the history never change
- [x] 2.4 `Tracker.lua` calls all of it in the order of decision 4, with `GetServerTime()` read at the message. Verify `tests/tracker_test.lua` covers coins, a share, items with a price at once and later, a pause, `/reload` and a login in between, "Not counted", "Hidden message", Korean, and Reset with and without saving. Verify that an error put into `ns.readLine`, `ns.moveLines` and `ns.limitLists` by the test, one at a time, leaves coins, items, the saved entry and the empty tracker after Reset as they are without it
- [x] 2.5 The random session of decision 19 in `tests/earnings_test.lua`, first without TSM, and the 20,000 messages of decision 14 in less than 2 seconds. Verify all checks pass, and that every amount that the older tests expect is unchanged

## 3. The TSM price of looted items

Files: `TSM.lua`, `Bags.lua`, `Earnings.lua`, `Tracker.lua`, `tests/tsm_test.lua`, `tests/bags_test.lua`, `tests/earnings_test.lua`, `tests/tracker_test.lua`. Nothing visible changes.

- [x] 3.1 `ns.getSecondPrice` and the third value of `ns.getVendorPrice` (decision 9). Verify `tests/tsm_test.lua` covers each value of `Enum.ItemBind` and an unknown one, each quality and an unknown one, a link that the bag scan has already asked for and the other way round (asked once), five errors of which three come from the bags and two from here, and odd answers. Verify the switch of the price row changes nothing here
- [x] 3.2 `secondMore`, `secondMissed`, `ns.getSecondSum` and the last value of `ns.toEntry` (decisions 2, 3 and 7). Verify `tests/earnings_test.lua` covers every scenario of "What counts for the second value" that has a sum, a price below the vendor's, "A price beyond all bounds" just below and just above the limit, an entry with and without the second value, "Damaged second value", and the random session of 2.5 with TSM, with errors and with odd answers
- [x] 3.3 `Tracker.lua`: `ns.isTrackerTSMOn`, `ns.switchTrackerTSM`, `ns.hasSecondValue`, and `getSecondPrice` only while the switch is on and TSM works now (decision 10). Verify `tests/tracker_test.lua` covers "Switched on in the middle" and "Switched off in the middle" by the saved fields, "TSM keeps failing", a price that arrives after the switch was clicked, two characters with different switches, and that v0.0.14-alpha finds a session that it takes for a good one: `isUsable` of commit 673938f returns true for it
- [x] 3.4 Verify all checks pass, and that "The same session three times" gives the same vendor amounts and the same entry apart from the new fields

## 4. The second value in the tracker

Files: `UI.lua`, `Tracker.lua`, `tests/tracker_test.lua`, `tests/window_spacing_test.lua`, `tests/xp_test.lua` only if a place moves (none should).

- [x] 4.1 The line "TSM" in both forms and the row "TSM" below Total (sheet, "Tracker"; decisions 10 and 11). Verify the sizes of the sheet with and without TSM at 100% and 200%, "Half an hour", "First minute", pale while loading, "--" without a session, and that the XP tracker has none of it
- [x] 4.2 Coming and going: a no is asked again and a yes stays (decision 10), the note "TSM was off for some of the loot." in its place, and the tooltip of the small form with "TSM" below Total. Verify "TSM comes or goes during a session" with all scenarios, "Share and TSM", "Small with TSM" also at the lower edge of the screen with Minimize afterwards, that the first look after a login has the line without anything else happening, and "Without TSM" and "Where TSM does not appear" for tracker, minimap and chat
- [x] 4.3 `tests/window_spacing_test.lua` with TSM: amounts of 1 copper and of 1,234,567 gold in either line, and all notes. Verify it still takes less than 20 seconds and fails if the space between "TSM" and its sum or the height of the new line is 4 smaller (throwaway copy). Verify all checks pass

## 5. The page "Baggregate"

Files: `Options.lua`, `tests/options_test.lua`.

- [x] 5.1 The new order without the heading "All Windows" (decision 16; sheet, "Gold history, and the switch"). Verify the upper edges are 62, 97, 159, 194, 248, 283, 318, 353, 415, 469, 504 and 539 and the end is 565, and each setting works at its new place as before
- [x] 5.2 The switch, its tooltip with the three paragraphs of the sheet, its notes, and Defaults. Verify every scenario of "The switch for TSM in the gold tracker", "Settings count at once and are kept", "Where TSM does not appear" and "Defaults", all five reasons, that a click on the gray box changes and sounds nothing, and that neither switch for TSM writes the field of the other
- [x] 5.3 The five texts that name the list of loot: "Text Size": "... in the price row, the trackers, both histories and the list of loot."; "Gold tracker": "... its window, its history, its list of loot and its part of the minimap entry are gone."; the question of Reset Position: "... for the price row, the trackers, both histories and the list of loot are lost."; its tooltip: "Moves the price row and this character's trackers, histories and list of loot back to where they stood at first."; the question of Defaults: "... Window positions, sessions, both histories and the lists of loot stay." Verify no text is cut off at its place, and all checks pass

## 6. The list of loot

Files: `LootWindow.lua` (new), `Baggregate.toc`, `UI.lua`, `HistoryWindow.lua`, `Tracker.lua`, `tests/loot_test.lua` (new), `tests/own_frames.lua`, `tests/window_spacing_test.lua`, `tests/history_test.lua`, `tests/options_test.lua` (Reset Position). In this group a new line may still draw the whole list anew from its top. Group 7 ends that.

- [x] 6.1 `ns.createListWindow` in `UI.lua`, and `HistoryWindow.lua` built on it, with `ns.createZone`, `ns.drawZone`, `ns.getZoneWidth` and `ns.formatDay` handed out (decision 11). Verify both tests of the histories pass **without any change** to what they expect
- [x] 6.2 `LootWindow.lua`: the window from top to bottom, its rows with coins and items, one and two columns, the heads, and what a row of a running and of a saved session shows (sheet, "The window 'Loot of This Session'"; decision 13). Its line in the TOC stands after `XPHistory.lua`. Verify `tests/loot_test.lua` covers the sizes of the sheet, every scenario of "What a line shows" and "Both columns", a name and a value of each length, "Loading..." and "--", and a changed quality color
- [x] 6.3 The list button in the tracker with its four looks and its tooltip, opening, closing, sounds, Escape, and the place (sheet, "Tracker" and "Opens"; decision 11). Verify "Opening and closing the list", "Where the list opens", "Reset Position", "Text size of our windows" and "A tracker that is switched off" with all scenarios
- [x] 6.4 All states: running, paused, no session, just started, before the update, dropped, cut, TSM off for a part, waiting, 24 and 12 hours, and several days (decisions 13 and "Where this makes the sheet exact"). Verify "Nothing to list", "The time in the list", "Loot from before the update", "Lists of the last 20 sessions" and "Damaged list in the history" with all scenarios, and that the window has one size in all states with the same columns
- [x] 6.5 "Start, Reset and switching off with the list open", and names that come after a login (decision 13). Verify both requirements with all scenarios, and that only the rows of the item that has arrived are drawn anew
- [x] 6.6 `tests/window_spacing_test.lua` with the list and the list button. Verify the widths and heights of the sheet with real letters: 361 by 392, 380 with 12 hours, 447 and 466 by 412 with TSM, at 200% 590 by 578, 704 and 743 by 612, each at most 1 off. Verify "Largest text in colorblind mode", and that it names the pair if the gap between both columns, the one before the icon or the height of a line is 4 smaller (throwaway copy), and still takes less than 20 seconds. Verify opening 1,000 lines draws at most 12 rows and asks for at most 100 widths, and all checks pass

## 7. New loot while the list is open

Files: `LootWindow.lua`, `Tracker.lua`, `tests/loot_test.lua`, `tests/own_frames.lua`, `tests/window_spacing_test.lua` ("3 new").

- [x] 7.1 New lines come in one by one at the top, light up once, and what is above 1,000 goes (decision 13). Prices that arrive change only their own rows and the sums. Verify every other row is the same frame as before and was not drawn, "Three lines wait for one item" with the list open, two lines with the same text, and "Midnight with the list open"
- [x] 7.2 Waiting and "3 new" (sheet, "New lines"). Verify every scenario of "Newest first, and nothing moves while reading", that the tooltip is not closed and not made anew by loot, each of the four ways in which waiting lines come in, a list too short to scroll with the mouse in its empty part, more than ten that wait, more than 1,000 that wait, and that no column gets narrower
- [x] 7.3 Verify every number of the table in decision 14 by counting in `tests/loot_test.lua`, with the window closed and open, and that `tests/loot_test.lua` takes less than 10 seconds here. Verify all checks pass

## 8. The gold history

Files: `HistoryWindow.lua`, `History.lua`, `LootWindow.lua`, `tests/history_test.lua`, `tests/loot_test.lua`, `tests/xp_history_test.lua`, `tests/own_frames.lua`.

- [x] 8.1 Rows that take a click and still drag the window, and the lit row (decisions 11 and 15). Verify every scenario of "Loot of a saved session", a drag that ends on the same row with a client that sends a click and with one that does not, a row that is taken away in the middle of a drag, a click on the X, a right-click, and the wheel under a resting mouse: never more than the pointed and the open row are lit
- [x] 8.2 The tooltip of every row: places, "TSM per Hour", notes, green line, with a gap between two parts. Verify every scenario of "Naming the places" and "The second value in the history", with TSM on, off and missing
- [x] 8.3 The question that names the list, and the window that closes with its session. Verify "Deleting an entry" with all scenarios, that a session whose list was dropped gets the question without it, and that a list which goes because of a 21st session is drawn anew if it is open
- [x] 8.4 Verify the XP history has rows of the type `Frame`, no click, its old question and its old tooltip: `tests/xp_history_test.lua` needs no other change than those of 1.4. Verify all checks pass, run all tests once with their times, and report the sum. More than 145 seconds here is a finding

## 9. Documentation

Files: README.md, CHANGELOG.md, CLAUDE.md, `.claude/skills/`, `openspec/open-points.md`. **README and CHANGELOG say nothing about what was or was not tried in the game,** and name no reporter.

- [x] 9.1 README.md. Verify it is right about each of these, in player language:
  - "The gold tracker": the list of loot with its button, what a line is and what has none, the times, "3 new", the last 1,000; the second value with what counts and what not, and the note about TSM; when the window gets wider
  - "The gold history": the click on a row, the tooltip of every row, lists only for the last 20 sessions and which one goes, what an older session says
  - "The second price": the sentence that TSM is used only in the price row goes, and the five errors count for both
  - "The page Baggregate": the parts in their new order and the new switch. "Reset Position and Defaults" and "Switching a tracker off" with the list
  - every assumption from 1 to 18 of `proposal.md` that a player can notice, above all 1, 2, 4, 9 and 10
  - "Install": one `.lua` file more. "Testing in the game": one step with the list, one with TSM in the tracker
- [x] 9.2 CHANGELOG.md: a new section at the top, `## v0.0.15-alpha (unreleased)`, or the next number that is free, for players, in short sentences: the list, the second value and where to switch it off, the room in the windows, what they lose or have to know (assumptions 1 to 18 of `proposal.md`), and that the game has to be restarted completely, because there is a new file, `LootWindow.lua`. Verify the released sections are unchanged
- [x] 9.3 CLAUDE.md, "Files": `LootWindow.lua`, `tests/window_spacing_test.lua`, `tests/loot_test.lua`, and what `Earnings.lua`, `TSM.lua`, `UI.lua`, `Tracker.lua`, `HistoryWindow.lua`, `History.lua` and `Options.lua` do now. Verify every `.lua` file of the repo is in the list
- [x] 9.4 `wow-addon-design`. Verify:
  - "Chosen direction" has the list of loot, the second value in tracker and history, the list button, and that rows of the gold history take a click. "Quality color" names item names in the list as its one exception, with the reason, and white while pointed at. "Windows that stand alone" says that sums hang where they are drawn and in what cases a tracker gets wider
  - "Pick the surface" and the accessibility check name the list among the windows that Escape closes. The least distances of all windows stand there once, or a link to the sheet
  - `ui-templates.md`, "Options page": the order of the first page, that it ends at 565 of 601, that one more row fits, up to 600, and then it is full, and the smaller label of a switch that belongs to another one
  - `visual-means.md`: the arrow of the small scroll bar and the red X at 12, both with "clear margin not measured"
- [x] 9.5 `wow-addon-coding`. Verify:
  - "New names of the game" from `design.md` are in `forever-api.md` with their sources, and under "Not confirmed" tasks 10.2 and 10.11 to 10.14
  - `SKILL.md`: `LootWindow.lua` in the list of what creates something visible and of who hears item events; that it never writes a session or an entry; amounts first, then lines, then drawing, then the list (decision 4); a sum never comes from the lines; a line is written and read only in `Earnings.lua`; the second value is a difference; `ns.hangSum` for every sum in a window; list elements are tables and why; `ns.getSecondPrice` and that the five errors are shared; rows with click and drag; both new tests; the number of locals of `UI.lua`, `Tracker.lua` and `Options.lua`, measured anew
- [x] 9.6 `wow-addon-development`. Verify "Saved settings" has `trackerTSM`, every new field of session and entry with what an older version does with it, and where a next setting has room; the smoke test has a line for the list, one for TSM in the tracker and one for the click on a row; `lessons.md` has an entry about coins in our other windows: found by measuring, not reported, and why it was left out before
- [x] 9.7 `openspec/open-points.md`. Verify:
  - "What comes next" has a point 10 for this change: the owner's words, what it does in short, that it is built and waits for a word about the release, and its looks 10.1 to 10.17. Point 8 says that TSM's prices are now in the gold tracker too and are saved there, which makes task 6.1 there more important
  - its row in the table of open checks and the new sum, counted with `grep -c "^- \[ \]"` in each `tasks.md`
  - its 30 assumptions under "Defaults the owner has not confirmed", of which 1 to 20 are what the player loses or is not told, with the main ones 1, 2, 4, 9 and 10
  - "Archiving": this change is the seventeenth and last, with the tables of replaced decisions and of older checks from `proposal.md`
- [x] 9.8 Verify `openspec validate --all --strict` passes, all checks pass, and `git diff` holds no local path and no name of a character

## 10. Looks in the game by the owner

10.1 to 10.10 are sheet, "To look at in the game", 10.11 to 10.14 are R, "Not confirmed". What to do if one fails stands under "Risks" in `design.md`. After the update restart the game completely.

- [ ] 10.1 **Owner:** gold tracker, list and history with coins, in both forms of the tracker. The large number stands in the middle above the time. In every row the last coins end where the bar and the button History end
- [ ] 10.2 **Owner:** click a row of the gold history: its loot opens, and the row stays lit. Click it again: closed. Drag the history by a row, once far and once only a little, and let go on the same row: the window moves and no list opens
- [ ] 10.3 **Owner:** open the list of a running session, leave the mouse on an item and loot something: the line and its tooltip stay, and "1 new" stands above. Move the mouse away: the new line comes in. Do the same scrolled down, and click "1 new"
- [ ] 10.4 **Owner:** is the list button in front of "Total" clear at your usual scale, at rest, pointed at and pressed in? If not, it gets 22 instead of 20
- [ ] 10.5 **Owner:** look closely at the arrow beside "3 new" and at the red X in both histories: neither touches the text beside it or the amount above it
- [ ] 10.6 **Owner:** the same windows with Text Size at 200% and with colorblind mode, and, if you can, in German: nothing overlaps, and no amount is cut off
- [ ] 10.7 **Owner, with TSM:** during a session switch "TradeSkillMaster (TSM)" below "Gold tracker" off, loot, and switch it on again: line, row and column go and come at once, Total stays, and the note "TSM was off for some of the loot." is there. The second price in the price row does not change. Compare the TSM value of one item in the list with TSM's own tooltip, times the count
- [ ] 10.8 **Owner:** log in and at once open the loot of a saved session: names that say "Loading..." come by themselves, and pointing at an item shows its tooltip
- [ ] 10.9 **Owner, with TSM:** point at an item in the list, one with and one without a TSM price: do TSM's own lines and ours, "No TSM price: counted at its vendor price.", stand well below each other?
- [ ] 10.10 **Owner:** turn on `/console taintLog 1` and type `/reload`. In a fight, open the list, scroll, click "new", point at items, drag the window, click a row of the history and close all. There is no error and no line about a blocked action
- [ ] 10.11 **Owner, one battleground, can wait:** loot there with a running session. The note "Some loot could not be counted." must not come, and the loot is in the list
- [ ] 10.12 **Owner:** put an item that binds when picked up into the first slot of your backpack and paste this line. Expected: 1
  ```
  /dump select(14, C_Item.GetItemInfo(C_Container.GetContainerItemInfo(0,1).hyperlink))
  ```
- [ ] 10.13 **Owner, with TSM, only if an item "of the ..." is at hand:** task 6.3 of `add-tsm-prices`, which decides for the gold tracker too. Loot such an item in a session, or look for one in the list: does it have a TSM price of its own?
- [ ] 10.14 **Owner:** paste this line. It should show the same time twice. If the clock at your minimap shows another time than the list, say by how much
  ```
  /dump date("!%H:%M", C_DateAndTime.GetServerTimeLocal()), GetGameTime()
  ```
- [ ] 10.15 **Owner, begins before updating:** leave a gold session with loot paused in v0.0.14-alpha and note its time, Coins, Items and Total. Update, restart the game completely and log in: all four are the same. Open the list: "Loot before the update is not listed. The sum counts it." Resume, loot coins and items for some minutes, and compare the new lines with the chat, their times too. Press Reset with the list open: "Saved to the history.", and the list shows the saved session. Click an older session: "No list for this session. It was saved before Baggregate kept one."
- [ ] 10.16 **Owner:** the page "Baggregate": Text Size stands first, everything is in sight, and the new switch stands below "Gold tracker". Without TSM, or with it switched off in the game's addon list, it is gray with the reason. Drag the list, use Reset Position and open it again: it stands beside the tracker. Then run the accessibility check of the `wow-addon-design` skill on tracker, list and history
- [ ] 10.17 **Owner:** send screenshots beside a window of the game: the large and the small tracker with TSM, the list of a running session with both columns, a saved session beside the history with its row lit, a row's tooltip, the red X pointed at, and the page. The designer compares them with `mockup.html` and the sheet, apart from the points in `design.md`, "Where this makes the sheet exact", and each difference is fixed or accepted by the owner

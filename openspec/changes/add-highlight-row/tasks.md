"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md), "R" is [research.md](research.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them.

**Order.** Each group is one coder run and ends with an addon that works and with all checks passing. None waits for a check in the game. **Until group 6 the player has the panel,** and the row is there without anything that opens it. Groups 6 to 8 belong into one version: after 6 the row is there, but its page and README are not.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 Sums, groups and the two rules | nothing | the panel, as before |
| 2 The highlight in its own file | nothing | the panel, as before |
| 3 How the row looks | 1 | the panel, as before |
| 4 The row at the bags | 2, 3 | the panel, as before |
| 5 The row without bags, and the gear | 4 | the panel, as before |
| 6 The row replaces the panel | 5 | the row |
| 7 The options pages | 6 | size and choice of signs |
| 8 Documentation | 7 | README and CHANGELOG |
| 9 Checks in the game | 8 | |

## 1. Sums, groups and the two rules

Files: `RowLayout.lua` (new), `Summary.lua`, `Bags.lua`, `Signs.lua`, `UI.lua` (only the call of the watch), `Baggregate.toc`, `tests/row_layout_test.lua` (new), `tests/summary_test.lua`, `tests/bags_test.lua`, `tests/signs_test.lua`, `tests/own_frames.lua`.

- [x] 1.1 `ns.layOutPriceRow` in `RowLayout.lua` (decision 9; sheet, "The rule"), without a name of the game. Verify `tests/row_layout_test.lua` has every row of the table in decision 9, all places of the parts for one case beside and one above, by hand from the sheet, and a run over bags 178, 220, 300 and 430 wide, each divided by all six sizes, 0 to 13 and 0 to 6 signs, the six text sizes, and `widest` from 50 to 146 times t, in which no two parts overlap, nothing sticks out, and the widest text fits the middle. 146 is about the largest sum at 15. With two prices the height beside is 54 for the first row of the table
- [x] 1.2 `ns.findPriceRowSpot` there (decision 14). Verify the test covers, each with the edges of R "The bag windows": combined bags of 56, 80, 96 and 128 slots at 100% and 115%; separate bags with a full first column; a smaller size, and the next column before a smaller size; left, right and over the bags, each with the bank in the way, and right with action bars; bags shrunk to 75%; a keyring beside combined bags; a single bag at the left edge of the screen
- [x] 1.3 `ns.sumUp` in `Summary.lua` beside `ns.summarize`, which the panel still needs (decision 3). Verify `tests/summary_test.lua` covers every row of the table there, "A green sword", "A left over item", "Mixed bags", "An item of a rarity without a sign", an item without a price in its groups, an item still loading, unknown kind and unknown quality, and empty bags
- [x] 1.4 `Bags.lua`: `hasNoValue` in what `ns.readSlot` returns, the scan built on it, every item asked for, and more than one watcher (decision 2). Verify `tests/bags_test.lua` covers two watchers with one scan, one of which stops, also inside a scan; an item with `hasNoValue` that is not loaded brings one scan when it arrives and never counts as loading; and the number of questions for each slot. All other tests pass, and the panel shows the same
- [x] 1.5 `Signs.lua`: `ns.getSign`, `ns.getMark`, `ns.createCircle`, `ns.drawPicture`, `ns.signNames` (decisions 4 and 5). Verify `tests/signs_test.lua` and `tests/options_test.lua` pass with unchanged values, and the first covers both new questions while "Item signs" is off

## 2. The highlight in its own file

Files: `Highlight.lua` (new), `UI.lua`, `Baggregate.toc`, `tests/highlight_test.lua`, `tests/own_frames.lua`.

- [x] 2.1 Move the looks and the overlays from `UI.lua` to `Highlight.lua`, add `ns.highlight` and `ns.clearHighlight`, and let the panel use them (decision 6). The tooltip about closed bags stays with the panel. Verify `tests/highlight_test.lua` passes with unchanged values for the panel, calls `ns.highlight` with items of three rarities at once ("Different rarities in one type"), and still stops when the addon writes to, hooks or creates anything in a bag window. `grep -n "createOverlay\|drawOverlay" UI.lua` finds nothing

## 3. How the row looks

Files: `PriceRow.lua` (new), `Baggregate.toc`, `.luacheckrc`, `tests/row_test.lua` (new, made from the stand-ins of `tests/panel_test.lua`), `tests/own_frames.lua`.

- [x] 3.1 Teach the stand-ins `SetScale`: a frame of ours answers its edges in units of its own scale, and offsets count in them. Verify all checks pass, and a small case in `tests/row_test.lua` shows a frame at scale .8 at the right edges
- [x] 3.2 The list of signs, `ns.getSignName`, and the two settings with their functions (decisions 8 and 22). Verify the test covers: order and first choice of the sheet, a long name with and without a shorter one, every size, a size and a choice that the addon does not know, a broken table, that nothing is saved for a default, and "A later version"
- [x] 3.3 `ns.createRowSign` and `ns.drawRowSign` (sheet, "Parts"). Verify the test has every number of the sheet for a type, for left over, BoE and Soulbound, and for all six rarities with their holes, and one sign drawn as each other one with nothing left over
- [x] 3.4 `ns.createPriceRow`, `ns.measurePriceRow`, `ns.arrangePriceRow`, `ns.fillPriceRow` (decisions 7, 10 and 11). Verify the test covers:
  - every row of the table in decision 11, and each alpha of a sign (decision 8)
  - fonts and heights at 100%, at Text Size Small and at 200%, and the same with letters in place of coins
  - "Very large sum" above combined bags and above one separate bag, and a sum that is too wide while a sign is pointed at
  - a row without a name: nothing takes the mouse, and the gear is a picture

## 4. The row at the bags

Files: `PriceRow.lua`, `Leftovers.lua`, `tests/row_test.lua`, `tests/leftovers_test.lua`, `tests/own_frames.lua`, and `tests/tracker_test.lua` and `tests/xp_test.lua`, whose list of windows that Escape closes has one name more until group 6. In the game nothing calls `ns.startPriceRow()` yet. The test does, and keeps the panel hidden meanwhile: both would follow the bags, and the panel would clear the highlight of the row. Group 6 takes that out again.

- [x] 4.1 The real row: frame, watching the bags, `ns.redrawPriceRow`, pointing with the highlight, and the tooltip without a bag window (decisions 4, 6 and 12). Verify the test covers all scenarios of "Pointing at a sign", "What the signs stand for", "Stays up to date", "Items still loading" and "Items that cannot be shown", the tooltip above and below the row, "Changed color" and "Colorblind mode" beside an open row, "Click beside a sign", a tooltip of someone else that stays, a window over the row, and that `Leftovers.lua` asks for a redraw of the row wherever it asks for the signs
- [x] 4.2 Measuring and moving (decision 13). Verify the test covers all scenarios of "The signs make room for the price", above all "Richer while pointing", "From one sign to the next", "A bag opens while pointing" and "Richer and another bag at once", and those of "Which signs are in the row" with a choice that changes beside an open row
- [x] 4.3 Place and scale beside the bags (decision 14). Verify the test covers all scenarios of "Place above the bags", "No room above the bags" and "Size of the row" with the edges on the screen, and that the row hangs on the bag window with offsets divided by its scale
- [x] 4.4 `ns.startPriceRow` and `ns.togglePriceRow`: opening and closing with the bags, the look on the next frame, the front (decision 15). Verify the test covers what `tests/panel_test.lua` covers in its parts "Open with the bags", "The panel stays as the player left it until the bags close", the hidden interface and "Over the bags", all with the row

## 5. The row without bags, and the gear

Files: `PriceRow.lua`, `UI.lua` (only `toggle` in `ns.connectWindow`), `tests/row_test.lua`, `tests/tracker_test.lua`, `tests/xp_test.lua`, `tests/own_frames.lua`.

- [x] 5.1 Place, drag, hint and right-click without a bag window (decision 17). Verify the test covers all scenarios of "The row without a bag window of the game", a place that is broken or beyond the screen, at sizes 80% and 150%, a drag that ends because the row hides, and the cursor after each of them
- [x] 5.2 `toggle(isSilent)` in `ns.connectWindow`, with a function around it at the X and at the buttons of the panel (decision 18). Verify a click on each of them still makes its sound
- [x] 5.3 The gear and its menu (decision 18; sheet, "Gear"). "Options" calls `ns.openOptions()` until group 7. Verify the test covers all scenarios of "The gear" except the page it opens, the six pictures in every order of pointing, pressing and opening, both trackers off, and one sound for each click

## 6. The row replaces the panel

Files: `UI.lua`, `Summary.lua`, `Bags.lua`, `BagButton.lua`, `Tracker.lua`, `XP.lua`, `Baggregate.toc`, `.luacheckrc`, all tests. `tests/panel_test.lua` goes.

- [x] 6.1 `UI.lua` starts the row in place of the panel, and everything of the panel goes: window, rows, bar, Filter and its marks, the buttons Gold and XP, the sides, the drag with its blue place and light, and every constant, text and function that nothing uses any more (decisions 1, 15 and 20). `ns.measureFrame` in units of `UIParent`. `ns.summarize` and `icon` go too. Verify all checks pass, `grep -n "goldButton\|xpButton\|arrangeButtons\|togglePanel\|ns\.panel\|hiddenQualities\|panelSide\|summarize" *.lua` finds nothing, and `grep -n -i "filter\|landing\|carry\|panel" UI.lua` finds only templates and art of the game with such a name and `panelPlace`
- [x] 6.2 The trackers without a button, and the new texts of X, chat and minimap (decisions 19 and 21). Verify `tests/tracker_test.lua` and `tests/xp_test.lua` cover "The menu shows that the window is open", "Open and close", "Closed window", all scenarios of "Hints at the buttons" and "Chat line about a paused session out of sight", and "Click with both switched off"
- [x] 6.3 The coin opens and closes the row, `BagButton.lua` loads after `PriceRow.lua`. Verify `tests/button_test.lua` passes with the row in place of the panel, and the row covers neither coin nor X in case 4 of decision 14 with combined bags
- [x] 6.4 Our other windows and Reset Position (decision 20). Verify the tests cover "Where the history opens", "Where the XP window opens", "A tracker opens" of `price-row` with the row at scales .8 and 1.5, "Nothing moved" with a saved `panelSide`, and "A place from the old panel"
- [x] 6.5 The old tests. Verify `tests/highlight_test.lua` and `tests/signs_test.lua` point at signs of the row, `tests/tracker_test.lua` no longer knows a rarity that is switched off, every situation of `tests/panel_test.lua` that still exists is in `tests/row_test.lua`, `tests/panel_test.lua` is deleted, and "Choices from before the update": the saved tables of v0.0.10-alpha come out of a login unchanged. Report how many locals `UI.lua` has at its end, measured as the coding skill says

## 7. The options pages

Files: `Options.lua`, `PriceRow.lua` (the gear opens the second page), `.luacheckrc`, `tests/options_test.lua`, `tests/row_test.lua`, `tests/own_frames.lua`.

- [x] 7.1 The parts of the page for more than one page (decision 23), and the first page: heading "Bags", the row "Price row" with its button in place of "Open with the bags", which calls `ns.openOptions()` until 7.2, every other row where it is today, its texts from decision 21 and from the sheet, "First page". The preview under Text Size (decision 24). Verify `tests/options_test.lua` finds every row that stays at its old place, covers "Previews" and "The switch for the signs", and `grep -n -i "bag panel\|filter" *.lua` finds only the three `BAG_FILTER_` texts of the game
- [x] 7.2 The page "Price Row": rows, boxes and their places (sheet, "Second page"), and `ns.openRowOptions` for the gear and for the button on the first page. Verify the test covers all scenarios of "The page of the price row", every place of the sheet, "To the price row", a click on box, sign and name, "Another language", and the way there from the gear, in a fight and with both trackers off
- [x] 7.3 The preview of the row. Verify the test covers all scenarios of "Preview of the price row", that it stops watching the bags when the page hides, and that row and preview are open at the same time with the same sum
- [x] 7.4 Defaults of both pages. Verify the test covers all scenarios of "Defaults of the price row" and "Defaults", and that never more than one question is open

## 8. Documentation

Files: README.md, CHANGELOG.md, CLAUDE.md, `.claude/skills/`, `openspec/open-points.md`. **Nowhere a word about TradeSkillMaster except in `openspec/open-points.md`, and none about what was or was not tried in the game in README and CHANGELOG.**

- [x] 8.1 README.md. Verify it says, in player language:
  - "What it does": the row, its signs in a table, pointing, the sums, the gear, `/baggregate` and the coin, and every assumption from 1 to 27 of `proposal.md` that a player can notice. Above all that nothing can be left out of the sum, that items without a price light up, and that the trackers are behind the gear
  - "Settings": the second page, the button that leads there, and what moved there. Reset Position and both Defaults
  - everywhere else "price row" for "bag panel": signs, BoE, both trackers, minimap, switching a tracker off
  - "Install": the number of `.lua` files. "Testing in the game": steps 1 to 8, 11, 13 and 16 to 20 with the row
- [x] 8.2 CHANGELOG.md: a new section at the top, `## v0.0.11-alpha (unreleased)`, for players, in short sentences: the row in place of the panel, how to use it, what is gone and what counts again after the update (assumptions 1 to 8), size and signs, where "Open with the bags" is, and that the game has to be restarted completely, because there are three new files. Verify the released sections are unchanged
- [x] 8.3 CLAUDE.md, "Files": the three new files, `tests/row_test.lua` and `tests/row_layout_test.lua`, no `tests/panel_test.lua`, and what `Summary.lua`, `Bags.lua`, `UI.lua`, `Signs.lua`, `BagButton.lua`, `Options.lua` and their tests do now. Verify every `.lua` file of the repo is in the list, and none that is gone
- [x] 8.4 `wow-addon-design`. Verify:
  - "Chosen direction" has this entry: "**Price row** (`add-highlight-row`, with a build sheet of its own): one slim row above the bags, types left, price in the middle, rarities right, gear at the end. Round means point, square means click. The signs fold into more lines when the middle needs room, never while the player points. It hides nothing and keeps nothing switched on. The better the rarity, the smaller the hole in its ring. Size changes the whole row, Text Size only letters."
  - what is no longer true there is gone or changed: Filter and its marks under "Buttons", Filter and the corner button under "Tracker that is switched off", "Items of the row pointed at", "one page" and "The page is full" under "Options page", the panel in line with the left edge under "Button at the bags", and "one number first" under "Order", which now holds only for windows
  - "Pick the surface", "Layout", "Never color alone" and the check for Escape speak of the row: only above the bags and not dragged to another side, and "In the price row the hole of the ring and the name in the middle do this."
  - `ui-templates.md`, "Options page": two pages, `Settings.RegisterCanvasLayoutSubcategory`, and room for one heading and one row on the second, from 491 to 571
- [x] 8.5 `wow-addon-coding`. Verify:
  - every name from "New names of the game" in `design.md` is in `forever-api.md`, with its source, and those of the panel that nothing uses any more are gone. Under "Not confirmed" the two points of R
  - `SKILL.md`: the names of our frames, who reads and who creates what, the rules of `Highlight.lua`, the place and scale of the row, `ns.redrawPriceRow`, more than one watcher of the bags, that offsets count in the scale of the frame, how many locals `UI.lua` has now, and the tests. Nothing about the drag to a side is left
- [x] 8.6 `wow-addon-development`: the saved fields (decision 22), which of the old ones are only left alone, where a next setting goes, and the smoke test with the row. Verify `grep -rn -i "bag panel\|Filter\b" .claude CLAUDE.md README.md` finds only released history and the reports in `lessons.md`
- [x] 8.7 `openspec/open-points.md`. Verify:
  - "What comes next": this change, built, with its checks. The point about TradeSkillMaster: the second page has a free place for its switch, and the middle of the row can take a second price
  - its row in the table of open checks and the new sum, counted with `grep -c "^- \[ \]"` in each `tasks.md`
  - its 39 assumptions under "Defaults the owner has not confirmed", of which 1 to 27 are what the player loses or is not told
  - "Archiving": this change is the fourteenth and last, the table of void and changed checks from `proposal.md`, and the four purposes that have to be changed by hand
  - the accepted small bugs that go with the panel are gone: "The blue place of the bag panel". Changed to the row: "Some windows of the game close the bag panel but not the bags" and "The row note about closed bags can replace the tooltip of another addon", if they still hold in the new code. The list of the rarer ones no longer names what only concerned the drag
- [x] 8.8 Verify `openspec validate --all --strict` passes and all checks pass

## 9. In-game checks by the owner

The ten points of sheet "To look at in the game" and what R does not confirm. What to do if one fails stands in the sheet and under "Risks" in `design.md`.

- [ ] 9.1 **Owner:** update from v0.0.10-alpha, restart the game completely and open the bags. The row stands above them, and there is no panel. If you had switched something off in Filter, the sum has it again. Trackers, histories, text size and highlight are as before. Send a screenshot with combined and one with separate bags
- [ ] 9.2 **Owner:** stand on snow, and at night: the plate is dark enough, and sum and rings can be read. The gear is sharp. If the plate is too light, say so: there is a fallback. Also click just outside the left and the right end of the dark plate, and on the outermost bit of it: it reaches 10 beyond the part that takes clicks. Say so if anything visible lies there where a click goes through to the world
- [ ] 9.3 **Owner:** set the size of the game's interface to 64% and look at the six rarities side by side: the holes differ. If you know someone who is colorblind, ask them which is which
- [ ] 9.4 **Owner:** click the gear. Open and close both trackers there: one sound each, the check follows, the menu stays. Open it with the row at the top of the screen: the menu opens below. Switch one tracker off, then both: the entry is gone, and then the click opens the page "Price Row" at once. "Options" opens that page too, and it stands in the list below Baggregate
- [ ] 9.5 **Owner:** move the mouse slowly and fast across all signs: the bags go from one group to the next and never blink. Compare the sum of two signs with the tooltips of the items, stacks included. With separate bags, close one that holds a weapon and point at Weapons: the sum is the same as before, the weapons in the open bags light up, and no tooltip appears. Log in and open the bags at once: "Loading..." comes and goes by itself. If you ever have close to 1,000 gold in the bags: sum and signs do not touch
- [ ] 9.6 **Owner:** turn on `/console taintLog 1` and type `/reload`. In a fight, open and close the bags, point at signs, use items from the bags right afterwards and from an action bar while you point, and open a tracker from the gear. There is no error and no line about a blocked action. "Options" writes one line into the chat
- [ ] 9.7 **Owner:** try all six sizes above combined and above separate bags, with all 19 signs and with 12: nothing overlaps, and the row is never wider than the bags. Open the bank beside them, swap a bag, open single bags in any order, and change between combined and separate bags: the row is always above a bag and covers none. At size 80% and at 125%, open the bags and then loot something: no sign moves. With bags of 128 slots, or with the interface at its largest, it stands left of them. Does it cover something above the bags that you need, for example at the minimap?
- [ ] 9.8 **Owner, the time it takes:** do check 8.6 of `mark-item-types` with "Open with the bags" switched on and full bags, and point at signs meanwhile. The last number is 4.00 or less, and at the first opening after `/reload` 15.00 or less. Send both and how many items you had
- [ ] 9.9 **Owner, if you can:** look at the row in German and in Russian: every name fits into the middle, and "Consumables" has its short name
- [ ] 9.10 **Owner:** open the page Baggregate and click the button beside "Price row": the page "Price Row" opens. There, change size and signs beside open bags: row and preview follow at once. `/reload`, and log in with another character: it is all still there. Defaults asks and brings everything back. "All Settings" on a page of the game resets both our pages
- [ ] 9.11 **Owner:** with closed bags type `/baggregate`, drag the row by its middle to a corner, close it with Escape, `/reload`, open it again. Point at a sign, there and with the row at the top of the screen: a tooltip says that highlighting works only in the game's own bag windows, and the price can still be read. Right-click the middle: it is back. Open the bags in the middle of a drag: the row goes above them, and the cursor is normal. Drag it once more and use Reset Position on the first page. If you have an addon that replaces the bags, do it there too
- [ ] 9.12 **Owner:** run the accessibility check of the `wow-addon-design` skill on the row and on both pages, and send screenshots: the row at rest, while you point at a type and at a rarity, above one separate bag, with the menu open, and the page "Price Row". The designer compares them with `mockup.html` and the sheet, apart from the points in `design.md`, "Where this departs from the sheet", and each difference is fixed or accepted by the owner

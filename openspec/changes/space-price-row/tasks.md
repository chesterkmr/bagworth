"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` and `forever-api.md` in the task that first uses them.

**The owner has ordered the fix,** so groups 1 to 3 are built right after this plan. Each is one coder run and ends with an addon that works and with all checks passing. None waits for a check in the game.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 A row in which nothing touches | nothing | the new row, above the bags and in the preview |
| 2 The switch higher up | 1 | the switch for TSM directly below "Size" |
| 3 Documentation | 2 | README and CHANGELOG |
| 4 Looks in the game | 3 and a release | |

## 1. A row in which nothing touches

Files: `RowLayout.lua`, `PriceRow.lua`, `tests/spacing_test.lua` (new), `tests/row_layout_test.lua`, `tests/row_test.lua`, `tests/options_test.lua` (only the preview), `tests/history_test.lua`, `tests/xp_test.lua` and `tests/xp_history_test.lua` (only edges and heights of the row), `tests/own_frames.lua`, `forever-api.md`. Between the tasks of this group other tests may fail, after the last one none does. Expected numbers come from the sheet and from the tables in decisions 3 and 4, worked out by hand, never copied from what a test prints.

- [x] 1.1 `RowLayout.lua`: `ns.ROW_GAPS`, `ns.ROW_PLATE_OVERHANG`, `ns.getCoinRoom` and the new rule (decisions 1 to 3). Verify `tests/row_layout_test.lua` has every row and all places of decision 3, `ns.getCoinRoom` with 0 to 3 coins at heights 15 and 30, and its run over all widths, sizes and signs, now with every sign 24 by 24 and no two parts over each other. The test still loads the file without any stand-in for the game
- [x] 1.2 `ns.findPriceRowSpot` with 12 above the bags and with the plate (decision 4). Verify the same test covers the least room of each column of the table there and 1 less than that, combined bags of 120 and of 128 slots at 100% with one price and with two, the plate at the bank, at the edge of the screen and at the action bars, each just touching and just not, a bag at the left edge of the screen, and the run over all interface scales with bags higher than the screen
- [x] 1.3 `PriceRow.lua`: the plate of six textures, no light, the sums as they are drawn, the block with 8, no padding, `HINT_GAP` 6, `SetClampRectInsets`, and nothing left of the four constants of decision 1 (decisions 2, 5 and 6; sheet, "Plate" and "Width of a sum as drawn"). Verify `tests/row_test.lua`, with the coins of decision 11, covers:
  - each of the six textures: color, layer, edges at a row of 38 and of 116, and that the line lies 1 beyond the row on all sides. Nothing lies behind the price
  - the place of a sum with 0, 1, 2 and 3 coins, with one price and with two, at Text Size Small and 200%, in colorblind mode, and with smaller letters while pointing: its middle or its right end as the player sees it
  - both lines ending at one edge from sign to sign, also a sum beside a word
  - every place and height that it has today with the new numbers, the gear 3 lower, signs of 24 by 24, the strips above and below them and the 4 between the groups that belong to no sign, and 12 above the bags, divided by the scale
  - "At the upper edge of the screen", and a dragged row in all four corners: its plate is on the screen
  - when the row moves and when it waits: all scenarios of "The signs make room for the price" and of `tsm-prices`, "The row grows upward for the second price"
- [x] 1.4 `tests/spacing_test.lua` (decision 10). Verify it passes, plays the cases that the decision lists, takes less than 30 seconds here, and prints how many cases it has measured. Then, in a throwaway copy from `mktemp -d`, verify that it fails and names the pair: once with `RowLayout.lua` and `PriceRow.lua` of commit 93f58d7, and once with each single wrong number of decision 10. Report what it said each time
- [x] 1.5 The other tests of this group with the new edges and heights. Verify all checks pass, that `tests/options_test.lua` has the plate inside the box of the preview at every size, Text Size and choice of signs, with one price and with two, and that `git diff --stat` shows no change in `TSM.lua`, `Summary.lua`, `Bags.lua`, `Highlight.lua` and `Signs.lua`

## 2. The switch higher up

Files: `Options.lua`, `tests/options_test.lua`, `tests/row_test.lua` only if it needs a place of the page.

- [x] 2.1 The heading "Prices in the Row" with its switch between "Size" and "Signs in the Row" (decision 9; sheet, "Page 'Price Row'"). Verify all checks pass, and the test has the parts at 225, 279, 314 and 368 with the end at 571, "In sight", every other scenario of "The switch for TradeSkillMaster" with unchanged texts, and a click on each box of a sign at its new place

## 3. Documentation

Files: README.md, CHANGELOG.md, CLAUDE.md, `.claude/skills/`, `openspec/open-points.md`, `openspec/changes/add-tsm-prices/tasks.md`. **README and CHANGELOG say nothing about what was or was not tried in the game,** and name no reporter.

- [x] 3.1 README.md. Verify it is right about each of these, in player language:
  - "Where the row stands": from about 61 slots on it reaches the minimap; above combined bags at 100% the 12 signs of the start stand in two lines, with one price and with two; with 121 to 130 slots it stands left of the bags, with or without a second price. Nothing says any more that it is higher from 1,000 gold on, or that the second price always makes it higher
  - "The second price": without a second line the row is lower only above a separate bag, and above combined bags with few signs
  - the 4 between types and rarities above a separate bag (assumption 8 of `proposal.md`)
  - "Text Size": with two prices above a separate bag the letters hardly get larger
  - "The page Price Row": the parts in their new order, and what the preview does at 150%
  - "Testing in the game": one step that looks at the distances, with the switch for TSM on and off
- [x] 3.2 CHANGELOG.md: a new section at the top, `## v0.0.14-alpha (unreleased)`, for players, in short sentences: nothing in the price row touches any more; the switch for TSM is directly below "Size", with the way to it; and what they lose or have to know, assumptions 1 to 9 of `proposal.md`, above all that the row is higher. `/reload` is enough after an update from v0.0.13-alpha, because there is no new file. Verify the released sections are unchanged
- [x] 3.3 CLAUDE.md, "Files": `tests/spacing_test.lua`, that `RowLayout.lua` also holds the least distances and what a coin adds to a sum, and the plate at `PriceRow.lua`. Verify every `.lua` file of the repo is in the list
- [x] 3.4 `wow-addon-design`. Verify:
  - "Price row" has the least distances of the sheet as a list, the plate of ours and why it is not the game's, and no light behind the price. "Two prices in the row" says 8 between names and sums, and that coins count where they are drawn
  - "The game's part before our own" has the lesson: **art of the game can have clear margins that no source tells, and they can differ with its size. Before something is lined up with its edge, measure it in a screenshot**
  - "Screenshot review" or the part about mockups has the other one: **a coin is drawn further right than the client tells, so a mockup with estimated widths does not prove that nothing touches. Take the measured widths from this sheet, and measure every pair**
  - `visual-means.md`: the margins of `common-dropdown-bg` as measured at two heights, and that the art of the gear is 17.5 by 16.7 in 24, 3 above the middle. `ui-templates.md`, "Options page": the order of the page Price Row, which is still full and ends at 571
- [x] 3.5 `wow-addon-coding`. Verify:
  - "New names of the game" from `design.md` are in `forever-api.md` with their sources, and `GetMoneyString` there says how its coins are written, and how far the drawn width differs from the told one, with the date of the measurement and that it was one size and three coins
  - `SKILL.md`: distances only in `ns.ROW_GAPS`; a sum of the row is measured and hung only with `ns.getCoinRoom`, in `ns.fillPriceRow`; the plate counts for the place; the number of locals of `PriceRow.lua` and `Options.lua`, measured anew; under "Tests" `tests/spacing_test.lua` with its own numbers, and that a stand-in for the game's money writes `|T`
- [x] 3.6 `wow-addon-development`: `lessons.md` gets an entry "2026-12-27: a row in which things touch" with the same four lines as the others: reported, what it was (measured in two screenshots), why it got through (the widths were estimated, the test asked only whether the frames overlap and not what is drawn, and its money had no coins, and the checks in the game were still open), and the rules of 3.4 and 3.5. The line of the smoke test about every size says how much has to be free. Verify `SKILL.md` says that both pages of the options are still full
- [x] 3.7 `openspec/changes/add-tsm-prices/tasks.md`, what the two screenshots have shown. **No box gets a tick, because neither shows a check in full.** Verify:
  - 6.2 has at its end: "**Seen in part on 2026-12-27:** in a screenshot of v0.0.13-alpha two prices stand above combined bags, "Vendor" with 12 gold 80 silver 22 copper and "TSM" with 197 gold 17 silver 89 copper. Pointing, "Loading...", loot and the comparison with TSM's tooltip are not seen yet."
  - 6.6 has at its end: "**Seen in part on 2026-12-27:** both prices above combined and above separate bags at 100%. They overlapped and touched, which the change `space-price-row` fixes. The other sizes, 200% and 64% are not seen yet."
  - 1.1 says that its rest is void with `space-price-row`, and stays unticked until the change is archived
- [x] 3.8 `openspec/open-points.md`. Verify:
  - "What comes next" has a point 9 for this change: the owner's words, what it does in short, that it is built and waits for a word about the release, and its looks 4.1 to 4.4. Point 8 has the same "Seen in part" as 3.7, says that the second price works in the game with the prices of TSM, that the layout had faults which point 9 fixes, that the rest of task 1.1 is void, and that a line for TSM's terms no longer fits below the switch, only at 571 below the signs. Its numbers about a higher box for the preview are marked as those of the old row
  - its row in the table of open checks and the new sum, counted with `grep -c "^- \[ \]"` in each `tasks.md`
  - its 18 assumptions under "Defaults the owner has not confirmed", of which 1 to 13 are what the player loses or is not told, with the main ones 1, 2, 6 and 9
  - "Archiving": this change is the sixteenth and last, and the table of void and changed checks from `proposal.md`
  - "Small things in the documents": the outdated heights and places in the build sheets of `add-highlight-row` and `add-tsm-prices`, with the parts that `proposal.md` names
- [x] 3.9 Verify `openspec validate --all --strict` passes, all checks pass, and `git diff` holds no local path and no name of a character

## 4. Looks in the game by the owner

After the update `/reload` is enough. Built from sheet, "To look at in the game". What to do if one fails stands under "Risks" in `design.md`.

- [ ] 4.1 **Owner, the main one:** open combined bags and then separate ones, with the second price switched on and off. Nothing touches: there is clear room between the last coin and the first ring, and between the lowest rings and the thin line. Prices and names stand in the middle, and the gear in the middle of its line, also pressed and with its menu open. Send a screenshot of each of the four, and one of combined bags while something in them is worth 1,000 gold or more, if you have it
- [ ] 4.2 **Owner:** the same look with colorblind mode on, above a separate bag, and with Text Size at 200%. Point at a sign whose price has only one kind of coin: the sum ends at the same edge as the others. If you can, look at it in German or Russian
- [ ] 4.3 **Owner:** the thin line around the row is sharp and equally thick on all four sides at sizes 80%, 100% and 150%, and to be seen on snow and at night. With bags so full that the row stands beside them, or with the row dragged to the top of the screen, the line is still there on all sides
- [ ] 4.4 **Owner:** click the gear and then Options. "TradeSkillMaster (TSM)" stands directly below "Size". Untick it beside open combined bags: the line "TSM" is gone at once, and the row keeps its height. Tick it again. The designer compares the screenshots of 4.1 and 4.4 with `mockup.html` and the sheet, apart from the points in `design.md`, "Where this makes the sheet exact", and each difference is fixed or accepted by the owner

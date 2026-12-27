"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md), "R" is [research.md](research.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` and `forever-api.md` in the task that first uses them.

**The owner said "Build it" on 2026-12-26,** and groups 2 to 5 were built on that day. They are one coder run each. Each ends with an addon that works and with all checks passing. None waits for group 1 or for a check in the game. Groups 3 to 5 belong into one version: after 3 the second price is there, but no switch for it.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 Two looks | a closed game for 1.1, nothing for 1.2 | nothing new |
| 2 Prices from TSM, not shown yet | nothing | nothing new |
| 3 Two prices in the row | 2 | the second price, if TSM has prices |
| 4 The switch on the page | 3 | the switch and its notes |
| 5 Documentation | 4 | README and CHANGELOG |
| 6 The terms, and checks in the game | 5. All are still to do after the release, 6.1 too | |

## 1. Two looks

Not for `coder`, and no group waits for them. Groups 3 and 4 are built from the numbers of the sheet, which win anyway where the mockup differs.

- [ ] 1.1 **`designer`, once the game is closed. Half done, and the rest is still to do after the release of v0.0.13-alpha.** On 2026-12-26 all seven sections of the rendered `mockup.html` were looked at, and faults that were only in the mockup were corrected. **Left:** render it once more in a hidden browser after these corrections, and look in full at the four new pictures of one separate bag, of which only the upper parts were seen. Correct the mockup, and the sheet where a number is wrong. Verify: pictures of both prices at rest and while pointing, of every state, of 80% and 150%, of Text Size 200%, of one separate bag with the largest sums, and of the page in all seven states, also that after five errors, show nothing that overlaps, is cut off or cannot be read. The heights are those of the table in decision 8, and `design.md`, "Where this makes the sheet exact", still holds. If a place, a size or a text changes, `planner` or `designer` corrects the documents first, and then `coder` gets what was found as a list of fixes. **What is left of this task is void with `space-price-row`:** the heights and places that it should confirm are replaced there, and the mockup of that change was looked at as a picture. It stays unticked until this change is archived
- [x] 1.2 **Owner, whenever it suits, with any version of Baggregate:** log in with TSM and its desktop app in use, and paste this line into the chat. Send what it writes. It holds no names. **Done on 2026-12-27: TSM answered 22 both times**

  `/dump TSM_API.GetCustomPriceValue("DBMarket","i:2589"), (TSM_API.GetCustomPriceValue("first(DBMarket, DBRegionMarketAvg)","i:2589"))`

  Expected: two numbers, near 22, the copper for one Linen Cloth. What another answer changes:

  | Answer | What it means for the plan |
  |---|---|
  | First nil, then a number | TSM has no price for your realm, only for the region. Nothing changes, the second question is there for this |
  | Both nil | TSM has no prices here. The building goes on, and the row stays as it is today, with note 4 on the page. Before the release somebody has to find out why, or nobody ever sees the second price |
  | An error, or `TSM_API` is nil | This TSM has other functions than the one that was read. Only `TSM.lua` and its test change (decisions 5 and 6). `planner` corrects them. The release waits for it |

## 2. Prices from TSM, not shown yet

Files: `TSM.lua` (new), `Bags.lua`, `Summary.lua`, `Baggregate.toc`, `.luacheckrc`, `tests/tsm_test.lua` (new), `tests/bags_test.lua`, `tests/summary_test.lua`, `tests/own_frames.lua`, the other tests only as far as they load `TSM.lua`, `forever-api.md`.

- [x] 2.1 `TSM.lua` with `ns.getTSMState`, `ns.addTSMPrices`, `ns.isTSMOn` and `ns.switchTSM` (decisions 1 to 6 and 11), after `Bags.lua` in the TOC and without `OptionalDeps` (decision 13). Its stand-ins for `C_AddOns`, `UnitGUID` and `TSM_API` go into `tests/own_frames.lua`, because later tests share them. Without a word from the test, TSM is not installed there. Verify all checks pass, and `tests/tsm_test.lua` covers:
  - every row of the table in decision 2, also a missing and a hidden `UnitGUID`, and each of the four test items as the only one with a price
  - a no that becomes a yes at the next question, a yes that stays without another question, TSM that appears only after the first question, and TSM that is loading but not loaded
  - what counts: bound, gray, unknown quality, without vendor price, still loading, each of them and none; the exact price string; nil from `ToItemString`, after which the price is not asked for and the next scan asks again
  - each odd answer of decision 5
  - an error in either function: no error comes out, the item has no price and is not asked again. Four errors, then a price; five errors after TSM has already told prices, all of them inside one scan and spread over two, and then no further question, no `hasTSM` and the state `failed`. `TSM_API` that is nil, no table, or without one of the functions counts no error
  - how often TSM is asked: 128 slots with 40 different links ask 40 times, a second scan not at all, a new link once. With the switch off nobody is asked, neither the client nor TSM
  - the setting: missing, `false`, `true` and a value that is not understood; nothing is written for "on"; it stays untouched in every state
- [x] 2.2 `Bags.lua`: the call of `ns.addTSMPrices` before the list goes to the watchers, and `ns.scanBags` (decision 4), with the comment on what a scan hands on. Verify `tests/bags_test.lua` covers one call for each scan with two watchers, an empty list, a scan whose last watch stops inside it, `ns.scanBags` with and without a watcher, and that the questions to the game are the same as before
- [x] 2.3 `ns.sumUp` with the second price (decision 7). Verify `tests/summary_test.lua` runs every case that it has today a second time with second prices on all items, with the same first sums, and covers "At rest", "Lower than the vendor", "No vendor price, but a TSM price", an item without a second price in its groups, and the groups `quest` and `leftover` of one item. `grep -n "TSM_API\|C_AddOns" *.lua` finds only `TSM.lua`

## 3. Two prices in the row

Files: `PriceRow.lua`, `.luacheckrc`, `tests/row_test.lua`, `tests/row_layout_test.lua`, `tests/own_frames.lua`, `forever-api.md`. `RowLayout.lua` and `Options.lua` do not change.

- [x] 3.1 The rule with two prices. Verify `tests/row_layout_test.lua` has every row of the table in decision 8, and its run over all widths, sizes and signs also with `prices` = 2 and the same range of `widest`, without a change in `RowLayout.lua`. What is wider than that is a matter of 3.2, where the block shrinks
- [x] 3.2 `ns.measurePriceRow` returns the table of decision 8, and the plan carries it. Two entries in `row.prices`, their places and letters, and what stands in them (decision 9; sheet, "The middle with two prices"). Verify `tests/row_test.lua` covers:
  - the whole test as it is today without TSM, with unchanged numbers
  - every number of the sheet for names, sums and words: font, height, color, and both edges of the block
  - every row of the table in decision 9 at rest and while pointing, with the alpha of each part, and all scenarios of "Without a TSM price" and "The second price while the game loads"
  - the block with f below 1: one separate bag at 100% and at 150%, both sums 123,456 gold 78 silver 90 copper ("One separate bag and very large sums")
  - Text Size Small and 200%, letters in place of coins, and a longer word than "Vendor"
  - a row that changes from one price to two and back: nothing is left over from the other one, and the first price looks as before
- [x] 3.3 When the row moves (decision 10). Verify the test covers "Across all signs" with one group whose sum is written longer than that of everything, "Richer while pointing" for a sum of the second line, a column that gets too narrow while a long name hides it, "Two prices", "128 slots" with the switch on and off, "Few signs", "Switched on beside open bags" by `ns.switchTSM`, with the lower edge at the same place, the fifth error while the player points, and "Bags opened right after login"
- [x] 3.4 The first price is safe. Verify the test plays the same bags without TSM, with TSM, with a TSM that raises an error at every question, and with one that gives odd answers, at rest and at every sign: the vendor texts are the same each time. And while the mouse goes across all signs and while `Leftovers.lua` asks for a redraw, TSM is asked nothing

## 4. The switch on the page

Files: `Options.lua`, `PriceRow.lua` (only `ns.resetRowSettings`), `.luacheckrc`, `tests/options_test.lua`, `tests/row_test.lua`, `tests/own_frames.lua`, `forever-api.md`.

- [x] 4.1 `addSwitch` with a switch that cannot be used (decision 12). Verify all checks pass, and `tests/options_test.lua` covers the gray box with and without its tick, the color of label and box art in both directions, a click on box and label without a sound and without a write, the tooltip and the light strip on a gray row, and that the four other switches are as before
- [x] 4.2 Heading "Prices in the Row", the switch, its tooltip and the five notes, and the new tooltip of "Price row" on the first page (sheet, "Page 'Price Row'" and "Texts"). Verify the test covers every place of the sheet, with the end of the page at 571, the exact texts, all scenarios of "The switch for TradeSkillMaster", "TSM is gone and comes back", and the switch in a fight
- [x] 4.3 The preview with two prices. Verify the test covers "Two prices in the preview" at every size and Text Size, always inside its box with its plate, and row and preview open at the same time with the same two sums
- [x] 4.4 Defaults (decision 11; the question from the sheet). Verify the test covers all scenarios of "Defaults of the price row", also beside an open row, and "All Settings" with the page closed

## 5. Documentation

Files: README.md, CHANGELOG.md, CLAUDE.md, `.claude/skills/`, `openspec/open-points.md`. **README and CHANGELOG say nothing about what was or was not tried in the game.**

- [x] 5.1 README.md. Verify it says, in player language:
  - in "What it does", a part of its own about the second price: what the two lines are, what TSM counts and what not, "No price", when there is no second line, and every assumption from 2 to 21 of `proposal.md` that a player can notice. Above all that the TSM line can be the lower one, that a market value is what sellers ask, that the cut is not taken off, that the desktop app is needed, and that new prices count after a login or `/reload`
  - TradeSkillMaster in full with a link to its site, at its first mention and as a credit under "License", with the words that task 6.1 brings, if it is done by then
  - in "Where the row stands": the higher row, and that it stands beside the bags more often. In "Settings": the switch, its notes and Defaults
  - "Install": twenty `.lua` files. "Testing in the game": one step with TSM, and one without it
- [x] 5.2 CHANGELOG.md: a new section at the top, `## v0.0.13-alpha (unreleased)`, or the next number that is free, for players, in short sentences: the second price, what it needs, what it leaves out, that everyone with TSM has it after the update and where to switch it off, that the row is higher with it, and that the game has to be restarted completely, because there is a new file, `TSM.lua`. Verify the released sections are unchanged
- [x] 5.3 CLAUDE.md, "Files": `TSM.lua` and `tests/tsm_test.lua`, and what `Bags.lua`, `Summary.lua`, `PriceRow.lua` and `Options.lua` do now. Verify every `.lua` file of the repo is in the list
- [x] 5.4 `wow-addon-design`. Verify "Price row" under "Chosen direction" also says how two prices look: one block, names in one line on the left, sums on the right, the same size, and that the columns never move from sign to sign; that a missing price has a word and never a zero; and that a setting that needs another addon goes gray with the reason beside it, keeps the player's tick and is never changed by us. `ui-templates.md`, "Options page": the page Price Row is full, it ends at 571 of 601, and `addSwitch` can be gray
- [x] 5.5 `wow-addon-coding`. Verify:
  - every name from "New names of the game" in `design.md` is in `forever-api.md` with its source, those of TSM under a heading of their own for functions of other addons, with the version. Under "Not confirmed": tasks 1.2 and 6.3
  - `SKILL.md` has a part "Other addons" with the rules that hold for each of them: one file that knows it, its functions looked up at each use, `pcall`, only a yes is remembered, a limit for errors and why, asked in a scan and never at a redraw, and never a change to the player's choice because the addon is missing
  - "Globals and files" names `TSM.lua` as the only one that asks TSM, and says that `Bags.lua` still is the only one that asks the game for prices. "Read the bags" and "Tests" have the new fields, `ns.scanBags` and `tests/tsm_test.lua`
- [x] 5.6 `wow-addon-development`. Verify "Saved settings" has `tsmPrices`, that the page Price Row has no room for a next setting, and the smoke test has a line for the second price
- [x] 5.7 `openspec/open-points.md`. Verify point 8 says that it is built, the change has its row in the table of open checks and in the sum, counted with `grep -c "^- \[ \]"` in each `tasks.md`, and "Archiving" and "Defaults the owner has not confirmed" still say what is true
- [x] 5.8 Verify `openspec validate --all --strict` passes and all checks pass

## 6. The terms, and in-game checks by the owner

Built from sheet, "To look at in the game", and R, "Not confirmed". What to do if one fails stands under "Risks" in `design.md`. You need TSM with its desktop app for all but 6.4.

- [ ] 6.1 **Owner. Not done before the release of v0.0.13-alpha on 2026-12-27, and still to do:** read the terms of TradeSkillMaster for its price data on their site. No agent may do that. Do they allow another addon to show the prices? Do they ask for a credit or a link, and where? Paste the sentences that matter. Decision 14 says what changes for each answer, and `coder` or `designer` does it then. On 2026-12-27 the owner was told that this was open, with the advice to ask TSM first, and decided: "Release it"
  **Note of 2026-12-27:** settled in part with [`name-auction-prices`](../name-auction-prices/proposal.md). One page of the terms, `/public-data`, was read on that day, because the owner named it. What it says is in [its `research.md`](../name-auction-prices/research.md). Still open, and only for the owner: the Terms of Service, and whether prices that Baggregate asks from the player's own TSM addon fall under the same terms. So this box stays open
- [ ] 6.2 **Owner:** update, restart the game completely, log in and open the bags at once. Below "Sell Price" stand "Vendor" and "TSM", and after "Loading..." both sums are bright. Move the mouse slowly and fast across all signs: only the numbers change, "Vendor" and "TSM" never move, and the bags never blink. Compare the TSM price of one stack, of one item "of the ..." and of one green item with the tooltip of TSM: "Market Value" times the count, or "Region Market Value Avg" where the first is missing. Loot something: both lines follow. **Seen in part on 2026-12-27:** in a screenshot of v0.0.13-alpha two prices stand above combined bags, "Vendor" with 12 gold 80 silver 22 copper and "TSM" with 197 gold 17 silver 89 copper. Pointing, "Loading...", loot and the comparison with TSM's tooltip are not seen yet.
- [ ] 6.3 **Owner, only if an item "of the ..." is at hand:** put it into the first slot of your backpack and paste this line. It holds no names. Expected: a text that begins with "i:"

  `/dump TSM_API.ToItemString(C_Container.GetContainerItemInfo(0,1).hyperlink)`
- [ ] 6.4 **Owner, four of the five notes:** open the page "Price Row" each time, and the bags. TSM switched off in the game's addon list, then `/reload`: note 2. Its folder taken out of `AddOns` while the game is closed: note 1. Only TradeSkillMaster_AppHelper switched off, then `/reload`: note 4. If the game ever calls TSM out of date: note 3. Note 5, that TSM keeps failing, cannot be called up by hand. Each time the box is gray like a gray one on the game's own pages, a click on it does nothing, its tooltip still comes, and the row is as it was before this version. Put everything back: the second price is there again without a click on the switch. This line tells what the game says of TSM, for TSM switched off it writes true, false, false:

  `/dump C_AddOns.DoesAddOnExist("TradeSkillMaster"), C_AddOns.IsAddOnLoaded("TradeSkillMaster")`
- [ ] 6.5 **Owner:** with open bags, switch the second price off and on again on the page: row and preview follow at once, the lower edge of the row stays, and with 12 signs it is one or two lines of signs high. Log in with another character: the choice counts there too. Confirm Defaults: the second price is on
- [ ] 6.6 **Owner:** look at both lines above combined and above one separate bag, at 80% and 150%, with Text Size at 200%, and with the interface at 64%: "TSM" can be read, and nothing overlaps. With 128 slots or nearly as many the row stands left of the bags: is that all right for you, or does the second price belong on another place there? If you can, look at it in German and in Russian, where "Vendor" is a longer word. **Seen in part on 2026-12-27:** both prices above combined and above separate bags at 100%. They overlapped and touched, which the change `space-price-row` fixes. The other sizes, 200% and 64% are not seen yet.
- [ ] 6.7 **Owner, the time it takes:** do check 8.6 of `mark-item-types` with the second price on and full bags, and point at signs meanwhile. The last number is 4.00 or less, and at the first opening after `/reload` 15.00 or less. If it is more, do it again with the switch off, and send both
- [ ] 6.8 **Owner:** turn on `/console taintLog 1` and type `/reload`. In a fight, open the bags, point at signs, loot, use items, and click the switch if the page is open. There is no error and no line about a blocked action. TSM's own windows and tooltips go on working, and TSM writes no line about a loop into the chat
- [ ] 6.9 **Owner:** run the accessibility check of the `wow-addon-design` skill on row and page, and send screenshots: two prices at rest, while you point at a type, at Poor and at a sign without items, above one separate bag, and the page with the switch usable and gray. The designer compares them with `mockup.html` and the sheet, apart from the points in `design.md`, "Where this makes the sheet exact", and each difference is fixed or accepted by the owner

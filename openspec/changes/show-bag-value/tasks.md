"Sheet" is `build-sheet.md` in this folder. "Decision" is a decision in `design.md`.

## 1. Calculation and checks

- [x] 1.1 Write `ns.summarize` in `Summary.lua` (decision 9 and the table "States") with `tests/summary_test.lua`, and verify `luajit tests/summary_test.lua` passes for:
  - rows and total: several qualities, stacks, a price of zero, a switched-off quality, a quality outside the six, a total of 1,234,567,890 copper
  - states: some items loading, two stacks of one item that is still loading, only loading items, empty bags, only items without a price, the same while their quality is switched off, an item without a price and a loading item that both have no quality, every quality with a price switched off
  - icon: the most valuable stack and not the most valuable single item, and the first one on a tie
  - shares: in proportion, a tiny one raised by the 3% minimum, and all adding up to 1 apart from rounding
- [x] 1.2 Replace the test command in README.md and CLAUDE.md with the line from decision 11 and update "Tests" in the `wow-addon-coding` skill, and verify the line runs both test files and that `bash -c` with it returns an error when only the first file is made to fail
- [x] 1.3 **Owner, on github.com:** in `.github/workflows/ci.yml` replace the line `- run: luajit tests/toc_test.lua` with `- run: (for test in tests/*_test.lua; do luajit "$test" || exit 1; done)`, and verify the next CI run lists `toc_test: ok` and the summary test. This is the only CI edit for all four changes

## 2. Reading the bags

- [x] 2.1 Write the scan and the watching in `Bags.lua` (decisions 9 and 12) with `tests/bags_test.lua` (decision 14), and verify `luacheck .` is clean, every API used has a source in `forever-api.md`, and the test covers:
  - the item event during the price call, after it, and with a failed load, which must not start another scan
  - the item event also for items whose price is already there, during the call and after it: the scans come to an end
  - two stacks of one item that is still loading: both have their price after the event
  - an item without value and without a quality: it is in the list with price 0
  - several bag changes in one frame give one scan, and none after `ns.stopBagWatch`
  - only the backpack, the four bags and the reagent bag are read
- [x] 2.2 Add `BaggregateDB` to the TOC and `.luacheckrc` and create it with an empty `hiddenQualities` on `ADDON_LOADED` when it is missing (decision 8), and verify `luacheck .` and all tests pass and, by reading the code, that a first start without saved data leaves both tables in place

## 3. Panel, opened by command

After this group the owner can install the addon and look at it: `/baggregate` opens the panel. Pointing, motion and Filter follow with group 4, the place beside the bags with group 5.

- [x] 3.1 Build the frame, the title, the number, the bar and the rows with their icons in `UI.lua` (sheet: "Parts", "Layout", "Text"; decision 13). Set the bars at once, and keep the button row empty at its full height, so that nothing moves when Filter arrives. Verify `luacheck .` is clean, every size and color from the sheet is a named constant, every template, font and texture is the one the sheet names, and no price, share or quality is decided in this file
- [x] 3.2 Add the loading states and the three sentences (sheet: "States"; design "States"), and verify each of the six states has its branch and its exact wording
- [x] 3.3 Let `/baggregate` show and hide the panel and let Escape close it (decisions 5 and 6). Until group 5 it always opens at the fixed place, also while bags are open. Showing it starts the bag watch, hiding it in any way stops it. Change the test step in README.md, which still names the old chat message. Verify `BaggregatePanel` is added to `UISpecialFrames`, the old "is loaded" message is gone, and closing with Escape stops the watch as well
- [x] 3.4 Redraw when quality colors, the text size or colorblind mode change, and measure row height, columns and panel width from the text (sheet: "Layout", and colorblind mode under "States"; decision 3). Verify each of the three has its callback, text size and colorblind mode also measure anew, no fixed row height or money width is left in the code, and new rows or amounts cannot make the open panel narrower

## 4. Pointing, motion and the Filter button

- [x] 4.1 Add the look of the row pointed at (sheet: "States"; decision 13), and verify entering, leaving, redrawing and hiding all go through the one function
- [x] 4.2 Add the gliding bar and the light behind the number (sheet: "Motion and sound"), and verify by reading the code that the new number is set before either starts, neither runs when the panel opens, and the light does not run while items load
- [x] 4.3 Add the "Filter" button with its states, marks and menu (sheet: Filter, marks and menu; decision 7), and verify by reading the code that each point of decision 7 is met, a change is saved and redraws the panel, and the menu is not set up before `ADDON_LOADED`

## 5. Beside the bags

- [x] 5.1 Open and close the panel with the game's bags (decisions 1, 2 and 5), and verify by reading the code that no Blizzard function is replaced, no field of a Blizzard frame is written and none of the two rejected functions is called
- [x] 5.2 Place it left of the bags or above them (sheet: "Place"; decisions 3 and 4), and verify every anchor holds the panel at its bottom edge and different scales of bag and panel are taken into account

## 6. Documentation

- [x] 6.1 Update the skills as listed in the design's departure table, and verify each row of the table has its edit
- [x] 6.2 Add the newly used WoW names to `forever-api.md`, among them the colorblind callback of `CVarCallbackRegistry`, and verify each has a source and the build number
- [x] 6.3 Update README.md (what the addon does, how to test it) and the file list in CLAUDE.md, and verify neither still says that the addon only loads

## 7. In-game checks by the owner

- [ ] 7.1 **Owner:** does a vendor pay the listed price? This can be done at the first look, as soon as group 3 is installed. At a merchant, take a stack of a gray item, a damaged piece of armor, an item with some of its charges used, and an item the merchant refuses. Put each into the first slot of the backpack and type `/dump C_Container.GetContainerItemInfo(0,1)` and `/dump (select(11, C_Item.GetItemInfo(C_Container.GetContainerItemInfo(0,1).hyperlink)))`. Then sell it and compare the money received with the second result times `stackCount`. Verify each of the four has a noted price, `stackCount`, `hasNoValue` and money received, or "none at hand"
- [ ] 7.2 Write the result into the open questions of the `wow-addon-development` skill and into `forever-api.md`, and verify the point is gone from "Not confirmed" there. **If a vendor pays something else, or refuses an item whose `hasNoValue` is false, stop and have this change corrected with `/opsx:update` before going on**
- [ ] 7.3 Combined bags, then separate bags with 1, 3 and all bags open: the panel opens and closes with them and covers none, and verify with a screenshot of each
- [ ] 7.4 Send a screenshot of the panel beside an open bag with at least three qualities. The designer compares it with `mockup.html`, the sheet and the bag beside it. Verify the designer reports a match, or that each difference is fixed or accepted by the owner
- [ ] 7.5 Go through every point the sheet lists as still to be looked at in the game, and verify each is fine or has its fallback built
- [ ] 7.6 Compare the Poor and the Common row with the prices in the item tooltips, stacks included, then sell, split, move and loot an item with the panel open, and verify every change shows at once
- [ ] 7.7 Open the bags straight after login, and verify loading items are marked, the total is dimmed, and both resolve without a click
- [ ] 7.8 Switch qualities off, `/reload`, then log in with another character, and verify the choice is kept, the marks on the button and the total match it, and the button did not move while switching
- [ ] 7.9 Open the bags at the bank, a merchant and the mailbox, and open the bank while the bags are already open, with the interface scale at its minimum and maximum. Verify the panel stays on screen and readable, keeps clear of the bank window apart from the limits in decision 3, and the tooltip of a bag item draws on top of it
- [ ] 7.10 Turn on `/console taintLog 1`, open and close bags in combat, right-click an item in combat, and verify there is no error and no blocked action
- [ ] 7.11 Run the accessibility check in the `wow-addon-design` skill and verify every point
- [ ] 7.12 With the bags closed type `/baggregate`, and verify the panel opens at its fixed place with the right numbers and closes with Escape and with the command. If a replacement bag addon is at hand, repeat it there: the bags key must not open the panel, and `/baggregate` must
- [ ] 7.13 Settle the two remaining open questions in the `wow-addon-development` skill (is bag data readable in a dungeon, can a reagent bag be equipped), and verify the answers are written into the skill

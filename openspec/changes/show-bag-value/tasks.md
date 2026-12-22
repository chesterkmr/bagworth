## 1. Calculation and checks

- [ ] 1.1 Write the row, total and state calculation in `Summary.lua` with `tests/summary_test.lua`, and verify `luajit tests/summary_test.lua` passes for: several qualities, stacks, a price of zero, items still loading, empty bags, a switched-off quality, every present quality switched off, a quality outside the six, and a total of 1,234,567,890 copper
- [ ] 1.2 Replace the test command in README.md and CLAUDE.md with the loop from design decision 11 and update the "Tests" section of the `wow-addon-coding` skill, and verify the loop runs both test files and that `bash -e` stops with an error when one of them is made to fail
- [ ] 1.3 **Owner, on github.com:** in `.github/workflows/ci.yml` replace the line `- run: luajit tests/toc_test.lua` with `- run: for test in tests/*_test.lua; do luajit "$test"; done`, and verify the next CI run lists `toc_test: ok` and the summary test. This is the only CI edit for all four changes

## 2. Reading the bags

- [ ] 2.1 Scan the bags in `Bags.lua` and rescan on bag changes and arriving item data while the panel is shown, and verify `luacheck .` is clean and every API used is listed with a source in `forever-api.md`
- [ ] 2.2 Add `BaggregateDB` to the TOC and `.luacheckrc` and store switched-off qualities in it, and verify `luacheck .` and all tests pass

## 3. Panel

- [ ] 3.1 Build the panel in `UI.lua` with rows, total and the five states from the design, opened by `/baggregate`, and verify `luacheck .` is clean and no price is calculated in this file
- [ ] 3.2 Add the "Filter" button with its checkbox menu, and verify in the code that a change redraws the panel and is saved
- [ ] 3.3 Attach the panel to the game's bags with the hook and position rules of design decisions 1 to 3, and verify by reading the code that no Blizzard function is replaced, no field of a Blizzard frame is written and none of the two rejected functions is called
- [ ] 3.4 Redraw when quality colors or the text size change, and measure row height and money width from the text, and verify there is no fixed row height or money width left in the code

## 4. Documentation

- [ ] 4.1 Update the skills as listed in the design's departure table, and verify each row of the table has its edit
- [ ] 4.2 Add the newly used WoW names to `forever-api.md`, and verify each has a source and the build number
- [ ] 4.3 Update README.md (what the addon does, how to test it) and the file list in CLAUDE.md, and verify neither still says that the addon only loads

## 5. In-game checks by the owner

- [ ] 5.1 Combined bags, then separate bags with 1, 3 and all bags open: the panel opens and closes with them and covers none, and verify with a screenshot of each
- [ ] 5.2 Compare the Poor and the Common row with the prices in the item tooltips, stacks included, then sell, split, move and loot an item with the panel open, and verify every change shows
- [ ] 5.3 Open the bags straight after login, and verify loading items are marked and then resolve
- [ ] 5.4 Switch qualities off, `/reload`, then log in with another character, and verify the choice is kept and the total matches the visible rows
- [ ] 5.5 Open the bags at the bank, a merchant and the mailbox, with the interface scale at its minimum and maximum, and verify the panel stays on screen and readable and the tooltip of a bag item draws on top of it
- [ ] 5.6 Turn on `/console taintLog 1`, open and close bags in combat, right-click an item in combat, and verify there is no error and no blocked action
- [ ] 5.7 Run the accessibility check in the `wow-addon-design` skill and verify every point
- [ ] 5.8 Settle the open questions in the `wow-addon-development` skill once (does a vendor pay the listed price, is bag data readable in a dungeon, can a reagent bag be equipped), and verify the answers are written into the skill
- [ ] 5.9 If a replacement bag addon is at hand: type `/baggregate`, and verify the panel opens at its fixed place with the right numbers and closes with Escape

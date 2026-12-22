## 1. Counted slots

- [ ] 1.1 Return the counted bag slots with each row in `Summary.lua` and extend `tests/summary_test.lua`, and verify the test covers: a stack is one slot, an item without a price is in no row's list, an item still loading is in no row's list

## 2. Highlight

- [ ] 2.1 Add the overlay pool with "apply" and "clear" to `UI.lua`, and verify `luacheck .` is clean and, by reading the code, that nothing is written to a Blizzard button and only shown bag windows are asked for buttons
- [ ] 2.2 Apply and clear from the function of `show-bag-value` that sets the row pointed at (design decision 6), without enter and leave handling of its own, and verify no overlay can stay visible once the panel is hidden
- [ ] 2.3 Call that function after every run of the bag layout hook too, and verify by reading the code that no row under the mouse clears the highlight
- [ ] 2.4 Add the tooltip with its two texts (items in closed bags, no game bag window open), and verify it is not shown when every counted item was matched

## 3. Documentation

- [ ] 3.1 Add the newly used WoW names to `forever-api.md` and the sentence about bag windows to the `wow-addon-coding` skill, and verify each name has a source and the build number
- [ ] 3.2 Describe the highlight in README.md, and verify the text matches what the panel does

## 4. In-game checks by the owner

- [ ] 4.1 Point at each row with combined bags and with 3 separate bags open, and verify the glowing items add up to the row, using their tooltip prices
- [ ] 4.2 Close one separate bag and point at a row again, and verify the number in the tooltip matches the stacks in the closed bag
- [ ] 4.3 Keep pointing at a row while opening a bag with a key and while loot arrives, and verify the highlight follows and nothing stays lit afterwards
- [ ] 4.4 Turn on `/console taintLog 1`, point at rows, then use, move and right-click items in and out of combat, and verify there is no error and no blocked action
- [ ] 4.5 Look at the glow and the dimming at the smallest and largest interface scale and send a screenshot, which the designer compares with "Pointing at Common" in the mockup of `show-bag-value`, and verify overlays line up with the slots
- [ ] 4.6 With no bag window open, type `/baggregate` and point at a row, and verify the tooltip says that highlighting works only in the game's own bag windows

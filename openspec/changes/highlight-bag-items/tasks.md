"Decision" is a decision in `design.md`. Names in quotes are scenarios of the spec.

## 1. Counted items

- [x] 1.1 Return `items` with each row in `Summary.lua` (decision 3) and extend `tests/summary_test.lua`, and verify the test covers: a row lists the same item tables that were passed in, a stack is one item, and an item without a price, an item still loading and an item of a switched-off quality are in no row's list

## 2. Highlight

- [x] 2.1 Add the overlays with "apply" and "clear" to `UI.lua` (decisions 1, 2, 4 and 5), and verify `luacheck .` is clean and, by reading the code, that only visible windows are asked for buttons and nothing is called on windows and buttons that decision 8 does not list
- [x] 2.2 Clear at the start and apply at the end of `pointAt(pointed)` (decision 6), without enter and leave handling of its own, and verify by reading the code that `pointAt(nil)` in the panel's `OnHide` hides every overlay
- [x] 2.3 Call `pointAt(partUnderMouse())` in `followBags()` after `place()`, and verify by reading the code that it runs only while the panel is visible and clears the highlight when no row is under the mouse
- [x] 2.4 Add the tooltip with its texts (decision 7) and its names to `.luacheckrc`, and verify `luacheck .` is clean and, by reading the code, that a tooltip of someone else is never hidden
- [x] 2.5 Write `tests/highlight_test.lua` (decision 8), and verify it passes, fails when the windows are asked `IsShown` instead of `IsVisible`, and covers:
  - "Combined bags", "Separate bags" with the reagent bag and the keyring open as well, "Same quality without a vendor price", and "Pointing at the total": only the rows react to the mouse
  - "Leaving the row", "Moving to another row", "Closing the bags with the keyboard"
  - "Two items in a closed bag", the same with one item, with only the keyring open and with a button that has no place, "Everything is visible", and "Replacement bag addon" with windows that are shown but not visible
  - "Item moved", "Bag opened", and "Row disappears" with and without another row under the mouse
  - "Items stay usable": the tooltip of a bag item stays when the panel redraws. "Using an item in combat" can only be checked in the game, see 4.4

## 3. Documentation

- [x] 3.1 Add the newly used WoW names and the glow's file to `forever-api.md`, and to the `wow-addon-coding` skill the sentence about bag windows and the new test, and verify each name has a source and the build number
- [x] 3.2 Describe the highlight in README.md ("What it does" and step 4 of "Testing in the game") and add one line for `tests/highlight_test.lua` to the file list in CLAUDE.md, which the owner has approved, and verify the text matches what the panel does

## 4. In-game checks by the owner

- [ ] 4.1 Point at each row with combined bags and with 3 separate bags open, and verify the glowing items add up to the row, using their tooltip prices. Then point at the total, and verify nothing glows or dims
- [ ] 4.2 Close one separate bag and point at a row again, and verify the number in the tooltip matches the stacks in the closed bag
- [ ] 4.3 Keep pointing at a row while opening a bag with a key and while loot arrives, and verify the highlight follows and nothing stays lit afterwards. Then point at a bag item while loot arrives, and verify its tooltip stays. Then verify each of these:
  - Rest the mouse where a row will appear and open the bags with the key: the row and its items light up
  - Point at a row that has another row above it and holds a single item, and use that item up from an action bar with its key, without moving the mouse: the row that takes its place lights up, and so do its items
  - Have a profession window or the auction house over the panel, and craft or post something while the mouse rests on that window where it covers a row: the bags stay as they are, and so does the tooltip
- [ ] 4.4 Turn on `/console taintLog 1`, point at rows, then use, move and right-click items in and out of combat, and verify there is no error and no blocked action
- [ ] 4.5 After group 5, look at the glow and the dimming at the smallest and largest interface scale and send a screenshot, which the designer compares with "Pointing at Common" in the mockup of `show-bag-value`, apart from the glow, which is the one of decision 2, and verify overlays line up with the slots. Then click a row while another window lies over the bags, and verify neither the glow nor the dimming comes to lie over that window
- [ ] 4.6 With no bag window open, type `/baggregate` and point at a row, and verify the tooltip says that highlighting works only in the game's own bag windows. If a replacement bag addon is at hand, repeat it there with its bags open

## 5. Stronger glow, for v0.0.2-alpha

- [ ] 5.1 Replace the glow in `UI.lua` with the one of decision 2 (`GLOW_SIZE`, `createOverlay()`, `highlight(part)`), and let `tests/highlight_test.lua` check its atlas, blend mode and size instead of `GLOW_FILE`. The stand-ins do not remember an atlas or a blend mode yet: add that in this test, the only one that needs it. Verify `luacheck .` is clean, every test passes, and the highlight test covers:
  - Uncommon items glow green, and after "Moving to another row" the Common ones glow white, although the overlays were made for Uncommon
  - a quality for which the game names no atlas glows white
  - it fails when the atlas is set only once, when the overlay is created
- [ ] 5.2 Say in README.md ("Point at a row" and step 4 of "Testing in the game") that the items glow in the color of their quality, gray and white ones white. In `forever-api.md` add `ColorManager.GetAtlasDataForNewItemQuality` with what decision 2 found out about it, and put the `bags-glow-` atlases in the place of the old file. Verify each new name has a source, and that `grep -rn "store-item-highlight\|light blue" README.md UI.lua tests .claude/skills` finds nothing
- [ ] 5.3 Add the section `## v0.0.2-alpha (unreleased)` at the top of `CHANGELOG.md`, with one line for players: the items of the row you point at now glow in the color of their quality and are easier to see. "Install" and "Problems" move only at the release, see step 1 of "Each release" in `release.md`. Verify the section of v0.0.1-alpha is unchanged

## 6. In-game check of the new glow

- [ ] 6.1 **Owner**: Point at every row you have, gray and white first, and verify the items stand out clearly from the darkened ones, in the color of their quality and without pulsing. Look closely at icons of the same color as the glow, and at very light and very dark ones. Then loot an item and point at its row before you touch the item, and verify it stands out as well. If one is too weak, send a screenshot

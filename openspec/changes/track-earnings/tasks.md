## 1. Find out what the game prints

- [ ] 1.1 **Owner, in game, before anything is built:** go through the eight points in design.md under "What the first task must record" with `/etrace`, including the dungeon check, and verify each point has a noted event and wording, or "nothing appears"
- [ ] 1.2 Compare the result with the table in design decision 1 and write the confirmed texts into `forever-api.md` with the build number, and verify every row marked [Unverified] there is now confirmed or corrected. **If a counted row is wrong, or a row that must not count uses a counted text, stop and correct this change with `/opsx:update` before going on**

## 2. Maths and messages

- [ ] 2.1 Write the pattern building and message reading in `Earnings.lua` with `tests/earnings_test.lua`, and verify the test covers: one item, several items, coins alone, own share, another player's coins and item, bought, crafted, refund, a coin amount that cannot be fully read, Russian plural forms, the Korean share, and that Korean is recognised as "coins only"
- [ ] 2.2 Write the session functions in `Earnings.lua` (start, pause, resume, stop for logout, continue after reload, add coins, add item, gold per hour), and verify the test covers: pause excluded, 8 hours offline excluded, reload while running and while paused, 30 minutes with 1 gold 50 silver gives 3 gold, and no rate before 60 seconds

## 3. Tracking

- [ ] 3.1 Share the price lookup in `Bags.lua` as `ns.getVendorPrice`, use it in the bag scan too, and verify all tests pass and `Bags.lua` is the only file that calls `C_Item.GetItemInfo`
- [ ] 3.2 Add `Earnings.lua` and `Tracker.lua` to the TOC and `BaggregateCharacterDB` to the TOC and `.luacheckrc`, and verify `luacheck .` and all tests pass
- [ ] 3.3 Handle the loot messages, hidden messages and waiting items in `Tracker.lua`, and verify by reading the code that the hidden-value check comes before any other use of the text and that the loot events are registered only while a session runs
- [ ] 3.4 Handle logout, login, reload and other loading screens, and verify by reading the code that each of the four cases follows design decision 6

## 4. Look of the window

Can be done at any time before group 5.

- [ ] 4.1 **Designer:** make `mockup.html` and `build-sheet.md` in this folder for the tracker window, and verify they follow "Chosen direction" in the `wow-addon-design` skill, use the game's own art, and show every state in the design's "What the window shows"
- [ ] 4.2 **Owner:** look at the mockup and approve it, and verify the build sheet names the date of the approval. If it contradicts this plan, correct the plan with `/opsx:update` before group 5

## 5. Window

- [ ] 5.1 Build the tracker window as in `build-sheet.md`, taking from `UI.lua` what both windows draw alike (design decision 8), and verify `luacheck .` is clean, each state in the design's "What the window shows" has its branch, and every template, font, texture, size and color is the one the build sheet names
- [ ] 5.2 Add dragging, the one-second redraw while running, and opening after login when a session exists, and verify the redraw stops when the window is hidden or the session is paused
- [ ] 5.3 Add the "Tracker" button to the bag panel, at the place its build sheet keeps free, and `/baggregate tracker` to the command, and verify `/baggregate` alone still toggles the bag panel

## 6. Documentation

- [ ] 6.1 Update the skills and CLAUDE.md as listed in the design's departure table, and verify each row of the table has its edit
- [ ] 6.2 Add the newly used WoW names to `forever-api.md`, and verify each has a source and the build number
- [ ] 6.3 Describe the tracker in README.md: what counts, what does not, vendor prices only, Korean counts only coins, a crash loses unsaved progress, and verify the text matches the spec

## 7. In-game checks by the owner

- [ ] 7.1 Start a session, loot coins and items alone and in a group, gather, and verify coins and items grow by exactly the amounts in the chat and the tooltips
- [ ] 7.2 With a session running, buy, craft, hand in a quest, take mail, trade, use the bank and sell the loot, and verify neither line changes
- [ ] 7.3 Pause, loot, resume, `/reload` while running and while paused, log out for some minutes and log in, and verify the time and the state after each step
- [ ] 7.4 Drag the window, `/reload`, restart the game, and verify it opens where it was left. If not, save the position as in design decision 12 and check again
- [ ] 7.5 Open and close the bags, press Escape, get stunned, and verify the window stays
- [ ] 7.6 Run a dungeon with a session, and verify the loot is counted, or the note about loot that could not be counted appears
- [ ] 7.7 Run the accessibility check in the `wow-addon-design` skill on the window, except the Escape point, and verify every point
- [ ] 7.8 If the game can be switched to Russian: loot 1 to 5 coins of a kind, and verify the amounts are right. If not tested, README.md says so
- [ ] 7.9 Send a screenshot of the window beside the bag panel. The designer compares it with `mockup.html` and `build-sheet.md`. Verify the designer reports a match, or that each difference is fixed or accepted by the owner

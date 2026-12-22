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

## 4. Window

- [ ] 4.1 Build the tracker window with its lines, buttons, placeholder and notes, and verify `luacheck .` is clean and each state in the design's layout has its branch
- [ ] 4.2 Add dragging, the one-second redraw while running, and opening after login when a session exists, and verify the redraw stops when the window is hidden or the session is paused
- [ ] 4.3 Add the "Tracker" button to the bag panel and `/baggregate tracker` to the command, and verify `/baggregate` alone still toggles the bag panel

## 5. Documentation

- [ ] 5.1 Update the skills and CLAUDE.md as listed in the design's departure table, and verify each row of the table has its edit
- [ ] 5.2 Add the newly used WoW names to `forever-api.md`, and verify each has a source and the build number
- [ ] 5.3 Describe the tracker in README.md: what counts, what does not, vendor prices only, Korean counts only coins, a crash loses unsaved progress, and verify the text matches the spec

## 6. In-game checks by the owner

- [ ] 6.1 Start a session, loot coins and items alone and in a group, gather, and verify coins and items grow by exactly the amounts in the chat and the tooltips
- [ ] 6.2 With a session running, buy, craft, hand in a quest, take mail, trade, use the bank and sell the loot, and verify neither line changes
- [ ] 6.3 Pause, loot, resume, `/reload` while running and while paused, log out for some minutes and log in, and verify the time and the state after each step
- [ ] 6.4 Drag the window, `/reload`, restart the game, and verify it opens where it was left. If not, save the position as in design decision 12 and check again
- [ ] 6.5 Open and close the bags, press Escape, get stunned, and verify the window stays
- [ ] 6.6 Run a dungeon with a session, and verify the loot is counted, or the note about loot that could not be counted appears
- [ ] 6.7 Run the accessibility check in the `wow-addon-design` skill on the window, except the Escape point, and verify every point
- [ ] 6.8 If the game can be switched to Russian: loot 1 to 5 coins of a kind, and verify the amounts are right. If not tested, README.md says so

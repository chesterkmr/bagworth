"Decision" is a decision in `design.md`, "sheet" is `build-sheet.md`. "All checks" means `luacheck .` and every test in `tests/`.

**Order.** Each group ends with something finished that is checked and committed.

| Group | Needs |
|---|---|
| 1 Session and prices | nothing |
| 2 Shared window parts | nothing |
| 3 Tracker window | 1 and 2 |
| 4 Tracker button | 3 |
| 5 What the game prints, closed | nothing |
| 6 Reading the messages | 1 and 5 |
| 7 Counting the loot | 3 and 6 |
| 8 Documentation | 4 and 7 |
| 9 Checks in the game | 8, but 9.1, 9.2 and 9.6 already after 4 |
| 10 Group share | group 8 of `keep-session-history`, where it is built |

From group 3 until group 7 the window counts no loot, so no version is released in between.

## 0. Look of the window

- [x] 0.1 **Designer:** make `mockup.html` and `build-sheet.md` in this folder for the tracker window, and verify they follow "Chosen direction" in the `wow-addon-design` skill, use the game's own art, and show every state in the design's "What the window shows"
- [x] 0.2 **Owner:** look at the mockup and approve it, and verify the build sheet names the date of the approval. Approved on 2026-12-22: layout "Ledger" with a Total line

## 1. Session and prices

- [x] 1.1 Move the price lookup in `Bags.lua` into `ns.getVendorPrice` (decision 8) and use it in the bag scan, extend `tests/bags_test.lua` by a direct call for an item with a price, without one, and still loading, and verify all checks pass and `Bags.lua` is the only file that calls `C_Item.GetItemInfo`
- [x] 1.2 Move the rule for the parts of the bar in `Summary.lua` into `ns.getShares` (decision 8), extend `tests/summary_test.lua` by a list with one 0 and a list of only 0, and verify all checks pass with the older cases unchanged
- [x] 1.3 Write the session, gold per hour and the waiting list in `Earnings.lua` (decisions 6, 7, 8 and 9), without the message reader, with `tests/earnings_test.lua`. Add the file to the TOC above `UI.lua` and to the install list in README.md. Verify all checks pass and the test covers:
  - time: a pause and 8 hours offline are not counted, login pauses, reload while running goes on, reload while paused stays paused, and closing twice in a row counts the time once
  - gold per hour: 30 minutes with 1 gold 50 silver give 3 gold; 00:42:17 with 3 gold 40 silver 15 copper give 4 gold 82 silver; 30 minutes with 40 silver 5 copper give 80 silver 10 copper; nothing at 59 seconds and a number at 60
  - waiting list: a price that is there at once, one that comes later, price 0, several of one item with one price call, one item that arrives while another keeps waiting, and no item counted twice

## 2. Shared window parts

- [x] 2.1 Move the parts both windows draw alike into the functions of the table in decision 8, all in `UI.lua`, and use them for the bag panel. Verify all checks pass with `tests/highlight_test.lua` unchanged. Then compare before and after with a throwaway script outside the repo: with stand-ins like those of `tests/highlight_test.lua` that write down every call on our own frames, the bag panel ends up with the same sizes, anchors, textures, fonts, colors and texts for four qualities, for some items loading, for only loading items and for empty bags

## 3. Tracker window

After this group `/baggregate tracker` opens the window, and time, buttons and saving work. It counts no loot yet.

- [x] 3.1 Create `Tracker.lua` with the window and everything that stands still in it (sheet: "Parts", "Layout", "Text"; decision 11), its two buttons included. They come from `ns.createButton`, which is new in `UI.lua` (decision 8). Add the file to the TOC below `UI.lua` and to the install list in README.md. Verify all checks pass, every template, font, texture, size and color is the one the sheet names, the width is measured from every text the window can show, and no number stands in both `UI.lua` and `Tracker.lua`
- [x] 3.2 Draw the states of the sheet except "Only coins counted" and "Tracker on the bag panel", let the buttons start, pause, resume and reset, and add the ticker and the sounds (decision 10; sheet: "States", "Motion and sound"). Verify each row of the table in decision 10 has its place in the code, Total is always set together with coins and items, and Reset leaves no value and no note behind. Since group 8 of `keep-session-history` it says what became of the session
- [x] 3.3 Save the session in `BaggregateCharacterDB`, handle logout, login, reload and other loading screens, and open the window after login and reload if there is a session (decisions 6 and 7). Add the name to the TOC and `.luacheckrc`. Verify by reading the code that the saved table is touched only after `ADDON_LOADED`, that nothing calls `ns.getSeconds` or `ns.getPerHour` for a saved session before `ns.reopenSession` has run, and that `ns.reopenSession` runs only for a login or a reload and not on any other loading screen
- [x] 3.4 Add dragging, the X with its own click handler, redrawing on Text Size and colorblind mode, and `/baggregate tracker` (decisions 11 and 12), and verify by reading the code that `HideUIPanel` and `UISpecialFrames` are not used for this window, the callbacks have the tracker's own frame as owner, and `/baggregate` alone still toggles the bag panel. `tests/highlight_test.lua` now calls the command with an empty text, as the game does
- [x] 3.5 Write `tests/tracker_test.lua` and move the stand-ins it shares with `tests/highlight_test.lua` into `tests/own_frames.lua` (decision 13), and verify all checks pass and the new test covers:
  - no session, start, first minute, pause, resume and reset, each with the texts of all five values, the note line, the line under Items and the word on the button
  - the clock and the tens of gold per hour with fractions of a second: 59.9 seconds are 00:00:59 and still "--"
  - the ticker runs only while a session runs and the window is visible, and again after the window was hidden and shown
  - gold per hour changes at a multiple of 10 counted seconds and not in between, also when a tick comes late
  - login, reload while running, reload while paused, a loading screen on the way while running, and a character without a session. After each login and reload the stand-in for `GetTime` starts at an unrelated value, once lower and once higher than the saved one, and the counted time is still right. The session is never written into the account-wide `BaggregateDB`
  - Text Size and colorblind mode changed while the window is open, and while it is closed: it is measured anew at once or when it opens, and its top left corner stays in place
  - a saved session with a waiting item, and one that is marked incomplete
  - the X closes the window, and the session goes on

## 4. Tracker button

After this group the owner can take a first look in the game, see 9.1, 9.2 and 9.6.

- [x] 4.1 Add the "Tracker" button to the bag panel with `ns.createButton`, at the place its [build sheet](../show-bag-value/build-sheet.md) keeps free, include it in the width of the panel, and let it open and close the window. Verify all checks pass, with the new names added to the stand-ins of `tests/highlight_test.lua`, and by reading the code that the Filter button and its marks keep their place
- [x] 4.2 Let the button look pressed in while the window is open (decision 11; sheet: "Tracker on the bag panel"), and verify `tests/tracker_test.lua` covers the look after a click on the button, after the X, after the command, and after the bag panel was closed and opened with the tracker open

## 5. What the game prints

- [x] 5.1 Find out which texts the game prints, and verify every row of the table in decision 1 names where that is known from. Settled on 2026-12-23 with what others recorded in this client, **not by the owner's look in the game,** which this task asked for before. What no recording shows is checked in 9.3, 9.4 and 9.7

## 6. Reading the messages

- [x] 6.1 Write `ns.createReader` in `Earnings.lua` (decisions 2, 3, 4 and 8) and extend `tests/earnings_test.lua`, and verify all checks pass and the test covers:
  - counted, as recorded: one item, "x2" and coins alone without a full stop, the own share with one
  - counted in other languages: Russian items with their full stop, French with the space before "x5", the Spanish `ERR_AUTOLOOT_MONEY_S`
  - ignored: a bought item, which has the same text as a quest item, one and several crafted items with their full stop, a refund, quest money, a won roll, another player's item and coins
  - own coins with a second amount: all four texts in English and in Russian are not counted and reported as not understood
  - a coin amount that cannot be fully read
  - Russian plural forms and the Korean share, each with the grammar codes and with the words in their place
  - "only coins" is true for Korean and false for English

## 7. Counting the loot

- [x] 7.1 Listen to the two loot messages while a session runs, count coins and items, and mark the session for a hidden or unreadable one (decisions 1, 3, 5 and 10). Give `CHAT_MSG_LOOT` only to `readItem` and `CHAT_MSG_MONEY` only to `readCoins`, because in Russian and Korean looted items and looted coins have the same text. Add the new names to `.luacheckrc`. Verify all checks pass, by reading the code that the check for a hidden text comes before any other use of it, and that `tests/tracker_test.lua` covers: coins and an item with the window open and closed, the same once more with the Russian texts, where each lands in its own row and nothing is marked, loot while paused and without a session, a hidden message, an unreadable coin message, a Poor item while Poor is switched off in the bag panel, sums that stay when the bags or the player's money change afterwards (loot destroyed or sold), and that nothing is listened to without a running session
- [x] 7.2 Ask for missing prices again when they arrive, also after login (decision 9), and verify the test covers: a price before the next tick, which shows no note; one after it, which shows the note and takes it away; one that arrives inside the price call; one that arrives while paused; Reset while a pass is queued for the next frame, which counts nothing and raises no error; a failed load; and that the event is listened to only while something waits
- [x] 7.3 Add the state "Only coins counted" (decision 4; sheet: "States"), and verify the test covers it with the Korean texts: Total equals the coins, and an item changes nothing
- [x] 7.4 Add the flash of the row that grew and the gliding bar (sheet: "Motion and sound"), and verify by reading the code that the new amounts are set before either starts, neither runs when the window opens, and Total does not flash

## 8. Documentation

- [x] 8.1 Update the skills and CLAUDE.md as listed in the design's departure table, and verify each row of the table has its edit. In CLAUDE.md only the list under "Files" changes. That edit was asked for together with this plan. The line for `tests/panel_test.lua` is already there
- [x] 8.2 Add the newly used WoW names to `forever-api.md`, among them `GetTime` with the reason why it is not `GetServerTime`, `NineSliceUtil.UpdateCornerCropping(frame, height)` (`Blizzard_SharedXML/NineSlice.lua:263`) and `TextSizeManager:GetFontBaseHeight(fontName)`, which returns 0 for an unknown font (`Blizzard_AccessibilityTemplates/TextSizeManager.lua:36`). Add `OnClick`, `OnDragStart`, `OnDragStop`, `OnMouseUp` and `HookScript` to the row of `frame:SetScript` (line 61). Add the loot and coin texts with what is recorded about them (decision 1). Verify each entry has a source and the build number
- [x] 8.3 Describe the tracker in README.md: what counts, what does not, vendor prices only, Korean counts only coins, a crash loses unsaved progress, and how to test it in the game. Say in one sentence that what comes out of an opened container or a disenchanted item counts as loot too, even if that item was counted before. Verify the text matches the spec
- [x] 8.4 Add the tracker to `CHANGELOG.md` as one point like the others, with `/baggregate tracker`, and tick the first blocker in `release.md` of the `wow-addon-development` skill, which waits for it. Verify the point promises nothing the spec does not

## 9. In-game checks by the owner

- [ ] 9.1 **Can be done after group 4, before any loot is counted.** Compare the bag panel with how it looked before: only the Tracker button is new. Start, pause, resume and reset, drag the window, `/reload` while running and while paused, restart the game, and verify the time and the state after each step, and that the window opens where it was left. If it does not, save the position as in decision 12 and check again
- [ ] 9.2 In combat: open the window with the button and with `/baggregate tracker`, press all its buttons, drag it and close it with the X, and verify there is no "action blocked" message. Report one if it comes, do not work around it
- [ ] 9.3 Start a session and verify coins and items grow by exactly the amounts in the chat and the tooltips, and Total is their sum. If something does not count, note its chat line:
  - coins and items alone, and coins in a group: only the own share
  - an herb, a fish, a skinned animal, a chest, a won roll, and with a rogue a picked pocket
  - an opened container and a disenchanted item: what comes out counts
  - full bags: an item that stays on the corpse counts nothing, and once when it is looted later
- [ ] 9.4 With a session running, buy, craft, hand in a quest that pays money and an item, take gold and an item from the mail and from a trade, use the bank and sell the loot, and verify coins, items and Total do not change
- [ ] 9.5 Pause, loot, resume, then log out, log in with another character for some minutes and return, and verify the other character has no session, and the time, the amounts and the state of the first after each step
- [ ] 9.6 Open and close the bags, press Escape, get stunned, and verify the window stays
- [ ] 9.7 Run a dungeon with a session, loot during and after a boss fight, and verify the loot is counted, or the note about loot that could not be counted appears. A "You receive bonus loot" line is not counted: report it if one appears
- [ ] 9.8 Go through every point under "To look at in the game" in the sheet, and verify each is fine or has its fallback built:
  - gray and gold bar quieter than the number, "Paused" readable in it
  - light on and off seen from the corner of the eye, and the flash not disturbing in a fight
  - only the digits of the clock that change move
  - the Tracker button stays pressed in after a click, after closing the bags, and is up again after the X
  - coin icon, bag icon and divider beside the bag panel
  - drag the window to the bottom left corner, set Text Size to the maximum and back: it ends where it was. If it stays higher, `holdCorner` in `Tracker.lua` saved the place the edge of the screen pushed it to. Fallback: do not anchor it again when it already hangs at its top left corner
- [ ] 9.9 Run the accessibility check in the `wow-addon-design` skill on the window, except the Escape point, with 200% text and colorblind mode together as well, and verify every point
- [ ] 9.10 If the game can be switched to Russian: loot 1 to 5 coins of a kind and an item, and verify the amounts are right. If not tested, README.md says so
- [ ] 9.11 Send a screenshot of the window beside the bag panel. The designer compares it with `mockup.html` and `build-sheet.md`. Verify the designer reports a match, or that each difference is fixed or accepted by the owner

## 10. Group share

Added on 2026-12-23: decision 14, and the requirement "Why coins grow when others loot".

- [ ] 10.1 **Nothing to build here.** The code, its tests and the documentation are tasks 8.1 to 8.3, 8.6 and 8.7 of `keep-session-history`, the check in the game is 9.2 there. Tick this when those are ticked. This change is not archived before

"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the spec, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`.

## 1. Rules

- [x] 1.1 Add the functions of decision 2 to `Earnings.lua`, let `ns.getPerHour` call `ns.getRate`, extend the comment on the session's fields, and extend `tests/earnings_test.lua`. Verify all checks pass, the old cases for gold per hour are unchanged, and the test covers:
  - "Saving a running session", "Paused time is left out", "Too short" at 59.9 seconds, "Just long enough", "No loot", and 1 copper in two hours, which is not saved
  - "Hidden loot", "Price still missing", an item without its price as the only loot, which is not saved, `onlyCoins`, and a session without `startedAt` and `zone`
  - adding: the newest first, one that was started earlier but reset later, two with the same start
  - removing: the middle one, one that is no longer in the list, and a second entry with the same values, which stays
  - the best: a tie, a short lucky session, one entry, an empty list

## 2. Saving on Reset

After this group sessions are saved, but nothing shows them yet.

- [x] 2.1 Create `BaggregateDB.history` in `UI.lua` (decision 1), pass time and zone at Start, and save on Reset before clearing (decisions 3 and 4) in `Tracker.lua`. Add the new names to `.luacheckrc`. Extend `tests/tracker_test.lua` with stand-ins for `GetServerTime`, `GetRealZoneText` and `UnitName`. One expected value changes: line 684 finds `hiddenQualities` and `history` in the account data, sorted, because `pairs` has no order. Verify all checks pass and the test covers:
  - Reset while running and while paused saves one entry with zone, start, character and amounts, and the tracker is empty afterwards. "Too short" and "No loot" save none
  - "Zone changed during the session" and "Session over several days", with Pause, Resume, a reload and a login in between, and "Logging out does not save"
  - "Updated during a session": the saved session of v0.0.1-alpha, as the test's `savedSession` builds it today, keeps its time and amounts
  - a price that arrives in the same frame as Reset counts, and the entry is not incomplete. "Only coins counted" with the Korean texts, and the tracker shows no note about it
  - "Two characters", and a `BaggregateDB` from v0.0.1-alpha, which holds only `hiddenQualities`

## 3. Shared parts

Nothing the player sees changes.

- [x] 3.1 Move the shared parts to `UI.lua` (decision 5) and use them for the bag panel and the tracker. Verify all checks pass with the tests unchanged

## 4. The window

- [x] 4.1 Create `History.lua` with the frame, the best session, the lines, the list with its scroll bar, the bars and the state "Nothing saved" (decisions 6 and 10; sheet: "Parts", "Layout", "Text", "States"), measured for all entries, and anew for a new Text Size and for colorblind mode, with the history window as owner of both callbacks. Put its name into `UISpecialFrames`. Add it to the TOC below `Tracker.lua` and the new names to `.luacheckrc`. Verify all checks pass and every template, font, texture, size and color is the one the sheet names. The tests that load the whole TOC change with it:
  - `tests/own_frames.lua` gets one table with everything of the game that only the history needs, among it the scroll list. The stand-in for the list shows five rows and reuses them. `tests/tracker_test.lua` and `tests/panel_test.lua` add the table to their globals. Later tasks extend only this table
  - `tests/tracker_test.lua:381`: three windows listen to the settings instead of two
  - `tests/tracker_test.lua:854`: Escape closes "BaggregatePanel BaggregateHistory"
- [x] 4.2 Add the History button to the tracker and to its width, and let it and the X open and close the window (sheet: "The tracker window", "Motion and sound"). Place the window and make it movable (decision 9; sheet: "Place"). Let Reset refresh an open history: the list scrolls to the new entry, and its row flashes. Verify all checks pass. `HISTORY` goes into the table of 4.1, because `Tracker.lua` now reads it in every test that loads it. In `tests/tracker_test.lua` these expected widths change:
  - at 200% (line 14) 356 instead of 344, because the three buttons are now the widest part
  - with a long `START` or `RESET` (line 776) 86 more, 16 for the gap and 70 for the button. Add the case of a long `HISTORY`
- [x] 4.3 Write `tests/history_test.lua` with the table of 4.1. Verify all checks pass and the test covers:
  - each text of the best session and of a row, "Large amounts in colorblind mode", an entry without zone, the incomplete sign, and the two coin columns above and below 1 gold
  - "Short and lucky", "Best session is incomplete", "Equal sessions", "Half as good", "Nothing saved yet", and the length and color of the bars, also below 3%
  - "Many sessions": the oldest of 200 can be reached with no more rows than for ten, and no row keeps a text, a sign or a bar of the entry before
  - "Saving while it is open", with the scroll and the flash, and nothing at all while it is closed
  - "Beside the tracker" on the left and on the right half of the screen, moved up at the lower edge, no room on either side, "Dragged", the corner that stays when the Text Size changes, and Escape in the middle of a drag, after which the window no longer follows the mouse
  - the button is pressed in after a click and up again after History, X and "Escape". The history stays when the tracker closes

## 5. Pointing and deleting

- [x] 5.1 Add strip, X and both tooltips to the rows (decision 8; sheet: "States", "Text"), and extend `tests/history_test.lua`. Verify all checks pass and the test covers: strip and X stay while the pointer goes from the row to its X, only one row is ever lit, a row that is reused for another entry hides its own tooltip, and a tooltip of someone else is never hidden
- [x] 5.2 Let the X ask and delete (decision 7; sheet: "Delete asks"), with stand-ins for the question box in the table of 4.1, because `History.lua` writes to `StaticPopupDialogs` while it loads. They keep the data of the last call, as the game does. Verify all checks pass and the test covers "Delete one", "Cancel", "Reset while the game asks", "Another session while the game asks", "Closing the history while the game asks", "Best session deleted", "Last entry deleted" and "Deleted for good", and that the place in the list is kept

## 6. Documentation

- [x] 6.1 README.md: say in "The tracker" that Reset saves the session to the history instead of throwing it away, add a section "The history" with what is not saved, when a session is incomplete (in Korean always) and how to delete, name the window in the introduction, change "the five `.lua` files" to six, and add one step to "Testing in the game". Verify the text matches the spec, and that `grep -rn "throws it away" README.md` finds nothing
- [x] 6.2 Add one point about the history to `## v0.0.2-alpha (unreleased)` in `CHANGELOG.md`, for players: the History button, the best session, and that Reset now saves. Verify the section of v0.0.1-alpha is unchanged
- [x] 6.3 Update the skills: in `wow-addon-coding` the rows of the departure table, the tests, and the new names in `forever-api.md`; in `wow-addon-development` the field `history` under "Saved settings". Verify each new name has a source and the build number
- [x] 6.4 Change the list "Files" in CLAUDE.md as quoted in point 14 of the confirmed list in `proposal.md`, and verify nothing else in that file changes

## 7. In-game checks by the owner

In this order. The first one starts before the new version is installed.

- [ ] 7.1 **Before updating:** start a session with the present version, loot for more than a minute and log out. Install the new version, restart and log in: the session is there, paused, with its time and gold. Press Reset and History: the entry says "Unknown" and has today's date
- [ ] 7.2 Start, loot for more than a minute, go to another zone, press Pause, note the number, and press Reset. The entry shows the first zone, today's date, the length and that number. Then reset one session under a minute and one without loot: neither appears
- [ ] 7.3 Open the history with three or more entries: the thin bars have clean ends, and gold and gray are easy to tell apart. With more than five, scroll to the end, also with the pointer resting on the list: strip and X follow, and the X is easy to find. Spin the wheel fast under a resting mouse and stop without moving it: never more than one row is lit. If the row under the mouse stays dark until the mouse moves, report it
- [ ] 7.4 Leave the history open and press Reset on a session worth saving: it appears at the top and lights up. Log in with a second character, save a session, and see both characters' sessions with the right names
- [ ] 7.5 Delete an entry from the middle, once with Cancel and once with Delete, and once more in a fight. Press Escape while the game asks: only the question closes. Then delete an equipment set or a macro, and `/reload`: only the deleted entries are gone, and there was no "action blocked". Last, with our question still open, delete another set or macro (open the macros with `/macro`, because the game menu closes the history) and destroy an item from the bags: again no "action blocked"
- [ ] 7.6 With a tracker that was never dragged, the history opens beside it, level with its top. Close it, move the tracker, open it again: it stands beside the tracker. Drag it, close and open it, `/reload` and restart: it opens where it was left. If not, report it, see decision 9. Then press Escape with the mouse button held in the middle of a drag, and open it again: no Lua error, it is where it was dragged to, and it does not follow the mouse
- [ ] 7.7 Press Escape with both windows open: only the history closes
- [ ] 7.8 Run the accessibility check of the `wow-addon-design` skill on both windows, with the longest zone name you can find, and at 200% with the bags open: the bag panel does not shine through. If you can, look at the German client as well. With 30 or more sessions, set the Text Size to 200%, scroll to the end and lower it to 100%, once with the history open (type `/console userFontScale 1`, because the game menu closes it) and once with it closed: no Lua error, and the list starts at its top. If nobody has 30 sessions yet, this part can wait
- [ ] 7.9 Send a screenshot of the history beside the tracker with the bags open. The designer compares it with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

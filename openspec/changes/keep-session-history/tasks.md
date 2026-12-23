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
- [ ] 7.2 Start, loot for more than a minute, go to another zone, press Pause, note the number, and press Reset. The entry shows the first zone, today's date, the length and that number. Then reset one session under a minute and one without loot: neither appears. What the tracker says about them is checked in 9.1
- [ ] 7.3 Open the history with three or more entries: the thin bars have clean ends, and gold and gray are easy to tell apart. With more than five, scroll to the end, also with the pointer resting on the list: strip and X follow, and the X is easy to find. Spin the wheel fast under a resting mouse and stop without moving it: never more than one row is lit. If the row under the mouse stays dark until the mouse moves, report it
- [ ] 7.4 Leave the history open and press Reset on a session worth saving: it appears at the top and lights up. Log in with a second character, save a session, and see both characters' sessions with the right names
- [ ] 7.5 Delete an entry from the middle, once with Cancel and once with Delete, and once more in a fight. Press Escape while the game asks: only the question closes. Then delete an equipment set or a macro, and `/reload`: only the deleted entries are gone, and there was no "action blocked". Last, with our question still open, delete another set or macro (open the macros with `/macro`, because the game menu closes the history) and destroy an item from the bags: again no "action blocked"
- [ ] 7.6 With a tracker that was never dragged, the history opens beside it, level with its top. Close it, move the tracker, open it again: it stands beside the tracker. Drag it, close and open it, `/reload` and restart: it opens where it was left. If not, report it, see decision 9. Then press Escape with the mouse button held in the middle of a drag, and open it again: no Lua error, it is where it was dragged to, and it does not follow the mouse
- [ ] 7.7 Press Escape with both windows open: only the history closes
- [ ] 7.8 Run the accessibility check of the `wow-addon-design` skill on both windows, with the longest zone name you can find, and at 200% with the bags open: the bag panel does not shine through. If you can, look at the German client as well. With 30 or more sessions, set the Text Size to 200%, scroll to the end and lower it to 100%, once with the history open (type `/console userFontScale 1`, because the game menu closes it) and once with it closed: no Lua error, and the list starts at its top. If nobody has 30 sessions yet, this part can wait
- [ ] 7.9 Send a screenshot of the history beside the tracker with the bags open. The designer compares it with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

## 8. Reset and group coins explain themselves

Added on 2026-12-23. **This group also delivers what was added to `track-earnings` (its decision 14) and to `track-xp` (its decision 13).** One coder run, then reviewer and bughunter. Needs nothing of group 7. "Sheet of the tracker" is the [build sheet of `track-earnings`](../track-earnings/build-sheet.md). What is counted and what is saved does not change.

- [x] 8.1 Let `ns.toEntry` return its reason (decision 11) and `readCoins` say whether the coins are a share of group coins (decision 14 of `track-earnings`), both in `Earnings.lua`. Describe the new field `hasShare` at the top of the file. Verify all checks pass, no present case changes, and `tests/earnings_test.lua` covers:
  - "Too short" at 59.9 seconds, "Too short and nothing counted", "No loot", "Only loot without its price", "Less than 1 copper per hour" with 4 copper in 8 hours, and a saved session, which has no reason
  - the share in English, Russian and Korean is one. `YOU_LOOT_MONEY`, both Spanish texts for coins looted alone, and the four texts with a second amount are none
  - the other player in the list "Not looted, or not by the player" is called Berta, because Anna is the player there
- [x] 8.2 Let `Tracker.lua` say what became of the session (decision 11; sheet: "Added, the note line after Reset") and explain the share (decision 14 of `track-earnings`; sheet of the tracker: "Text", "States"). Measure all five new texts with the other notes. Verify all checks pass. In `tests/tracker_test.lua` these expected values change, and no others:
  - the note after Reset: lines 574, 854, 864 and 1309 "Saved to the history.", line 561 "Not saved: nothing was counted."
  - `SIZE_AT_200` (line 14): 32 + 350 wide, because with the letters of the stand-ins the longest note is now the widest part. In the game it fits, see the risks in `design.md`
  - lines 1015 and 1019: the other player is Berta, not Anna
- [x] 8.3 Play whole situations in `tests/tracker_test.lua`, with the texts of all values and the note after each step. Verify all checks pass and the test covers:
  - "Another member loots": in one frame the game reports that Berta receives an item, that Berta loots coins, and "Your share of the loot is ..." for the player. Only the share counts, once, and Coins flashes. The same with the window closed and opened afterwards, and with the Russian texts (`LOOT_ITEM` and `LOOT_MONEY`, lines 13864 and 13892 of GlobalStrings, for the lines about Berta)
  - "First share", "Playing alone", "Share in the first minute" up to second 60, "Share and hidden loot" in both orders, "Share during a pause", and "After the group" with Pause, a reload and a login
  - "Updated during a session" of the spec `earnings-tracker`: a session without `hasShare` shows no note until the next share, and its amounts stay
  - every scenario of "What Reset tells", those with the open history in `tests/history_test.lua`. After "The session had notes of its own" a new session starts without the old notes
  - a Reset whose saving fails (the last case of the file) leaves the note as it was
- [x] 8.4 Add the tooltip of Reset to both trackers (decision 12; decision 13 of `track-xp`; sheet: "Added, pointing at Reset"). The stand-in for the shared tooltip in `tests/history_test.lua:147-155, 223-224` moves to `tests/own_frames.lua`, learns the second line, and serves `tests/tracker_test.lua` and `tests/xp_test.lua` too. It keeps stopping the test when the tooltip of someone else is hidden. Verify all checks pass, no other `IsOwned` than the one in `ns.hideTooltip` is left in the Lua files, and the tests cover for both trackers:
  - "Before the click", "With the click" without the mouse leaving, and closing the window with the command while the mouse is on Reset
  - both lines with their colors, and the anchor of the sheet
  - a tooltip of someone else that is there by then is not hidden by Reset, by leaving, or by closing
- [x] 8.5 Let the history say what it leaves out (decision 13; sheet: "Added: what is left out", "Added: fewer than five sessions"). Verify all checks pass and `tests/history_test.lua` covers every scenario of "What the history leaves out". For "Four sessions" compare the edges of the text and of the fourth row at 100% and at 200%. The size of the window is the same with and without the text. "No room for the sentence": with the small font 15 high as in Chinese, the sentence is hidden with four sessions and shown with three, at 100% and at 200%. With letters 12 high and four sessions, and with letters 20 high and no session, it is hidden only at 200%
- [x] 8.6 README.md and `CHANGELOG.md`, for players. Verify both match the specs, `grep -n "without a message" README.md` finds nothing, and the sections of the released versions are unchanged:
  - README.md, "The gold tracker": what pointing at Reset and the line after it say, and that in a group the window says "Coins: your share, whoever loots." from the first share on
  - README.md, "The history": in "Not saved", Reset says why instead of clearing without a message, and the window says it too while it holds fewer than five sessions
  - README.md, "The XP tracker": pointing at Reset says that XP sessions are not saved yet
  - README.md, "Testing in the game": step 7 names the note in a group, step 11 begins with a Reset right after Start and its note
  - `CHANGELOG.md`: a new section `## v0.0.4-alpha (unreleased)` on top. Its first paragraph names, as the sections before do, what is not tried in the game yet: the new notes and tooltips, and everything the paragraph of v0.0.3-alpha still lists. The points: Reset says whether the session was saved and why not, the history says what it leaves out, the line about group coins, and the tooltip in the XP tracker. It says that both reports of v0.0.3-alpha led to this, that neither is confirmed, and that what is counted and saved has not changed. "Install" and "Problems" stay where they are until the release
- [x] 8.7 Skills. Verify each new fact has its source and build number:
  - `release.md`: in the first blocker, after the sentence about the history: once the owner has confirmed the notes and tooltips (group 9 of `keep-session-history`), take them out of the first paragraph of `CHANGELOG.md`
  - `forever-api.md`: `ANCHOR_BOTTOMRIGHT` (`Blizzard_LFGUtil/Shared/LFGInvitePopup.xml:59`), the handlers of `UIPanelButtonTemplate` and that a disabled button gets no `OnEnter` (decision 12), and in the row of `LOOT_MONEY_SPLIT` that its text differs from the texts for coins looted alone in every language
  - `wow-addon-design`: under "Windows that stand alone", that the note line also says what became of a session after Reset, and that Reset has a tooltip. Under "Tooltips", `ns.hideTooltip`

## 9. In-game checks by the owner for group 8

- [ ] 9.1 **Owner:** press Start and Reset at once: "Not saved: under one minute." Start, wait more than a minute without loot, Reset: "Not saved: nothing was counted." Start, loot for more than a minute, Reset: "Saved to the history.", and the session is there. Close and open the tracker: it still says so. Press Start: it is gone. Reset once more and type `/reload`: the line is empty. The fourth text needs hours with almost no loot and is not checked in the game
- [ ] 9.2 **Owner, in a group:** start a session and let **another member** loot a corpse with coins. Coins grows by the amount in "Your share of the loot is ..." and by nothing else, and after the first minute the tracker says "Coins: your share, whoever loots." Let the other one loot an item: Items stays. If anything differs, take a screenshot of the chat lines. Leave the group and `/reload`: the line is still there. Reset, then start a session alone and loot coins: it does not come. The result also goes into `lessons.md`, which calls the report "not reproduced"
- [ ] 9.3 **Owner:** point at Reset in the gold and in the XP tracker. The tooltip stands below the window, covers no amount, and is gone after the click without moving the mouse. If it covers something, the sheet has a fallback. Do the same in a fight: no "action blocked"
- [ ] 9.4 **Owner, with fewer than five saved sessions:** open the history: the small sentence stands below the entries, also at 200%. On a Chinese client it may be missing with four sessions, because it does not fit. With four sessions and the history open, save a fifth: the sentence goes and the window keeps its height. Whoever has five or more need not delete any: this can wait for a tester with fewer
- [ ] 9.5 **Owner:** at 200%, both trackers are as wide as before the update. On a Chinese client the gold tracker is wider, see `proposal.md`. Then send screenshots of the tracker after a Reset, of the tracker in a group, of both tooltips, and of the history with fewer than five sessions. The designer compares them with both mockups and sheets, and each difference is fixed or accepted by the owner

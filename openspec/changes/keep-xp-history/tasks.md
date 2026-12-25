"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them or a test is named. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them.

**Order.** Each group is one coder run and ends with an addon that works and with all checks passing.

| Group | Needs |
|---|---|
| 1 One window for two histories | nothing |
| 2 Reset saves the XP session | nothing, but 1 comes first |
| 3 The XP history | 1 and 2 |
| 4 Options page and documentation | 1 to 3 |
| 5 Checks in the game | 4 |

**No version is released between groups 2 and 4.** After group 2 the XP tracker saves sessions that nothing shows yet. After group 3 the options page and README do not know the XP history.

## 1. One window for two histories

Nothing changes for the player, and no test changes.

- [x] 1.1 Move the window from `History.lua` into the new `HistoryWindow.lua` as `ns.createHistory(kind)`, listed right before `History.lua` in `Baggregate.toc` (decision 7). `History.lua` keeps what the table of decision 7 names under "Gold", colorblind mode, and `ns.toggleHistory`, `ns.closeHistory` and `ns.showSaved`. "No best" and "nothing saved" are already told apart (decision 8), although gold never has one without the other. The title does not count for the width yet, that comes with 3.2. The comments at the top of both files say what is where. Verify all checks pass and `git status --short tests` shows nothing
- [x] 1.2 Verify that the parts are where they belong: `grep -niE "copper|coin|gold|level" HistoryWindow.lua` finds at most comments and `sizes.GAP_BEFORE_GOLD`, `grep -n "SetPoint\|CreateTexture" History.lua` finds only the two coin columns, and both files together have 549 lines instead of 446 (`wc -l`). `UI.lua`, `Tracker.lua` and `XP.lua` are unchanged

## 2. Reset saves the XP session

- [x] 2.1 The rules in `Earnings.lua` (decision 9), with the comments at its top. Verify all checks pass, no expected value of `tests/earnings_test.lua` changes, and it covers:
  - "Saving a running session", "Paused time is left out", "XP without a name yet", and all five scenarios of "XP sessions that are not saved"
  - an entry holds exactly the fields of decision 4. Without `startedAt` it gets the time of the Reset. A missing `zone` or `startLevel` stays missing
  - "Near enough", "Above the present level", "Ten minutes" with 599.9 and 600 seconds, "Several levels in one session"
  - `ns.getLowestNear` at levels 1, 2, 3, 23 and 60
  - the best one: "Short and lucky", "Equal sessions", none compared, an empty list
- [x] 2.2 The level stands still during a pause (decision 2). Verify all checks pass, "highest level reached while paused, level" in `tests/earnings_test.lua` expects 59, the line in `tests/options_test.lua` that sets the level to 60 is gone, no other expected value changes, and new cases cover "Levels gained in a pause", Resume at a higher level without any XP after it, and a session that runs into the highest level: its level is 60
- [x] 2.3 Reset in the XP tracker saves and says so (decisions 4, 5 and 10; sheet, "The XP tracker", without the History button). `UI.lua` creates `BaggregateDB.xpHistory`, and `ns.createSessionWindow` loses its last two parameters. Correct the comments at the top of `XP.lua` and `UI.lua`. Verify all checks pass, `luajit tests/toc_test.lua` shows that `UI.lua` still loads, only the expectations that `design.md` lists under "Tests" change apart from the note after Reset, and `tests/xp_test.lua` covers:
  - "Reset while running", "Pointing at Reset", "Both trackers" of `xp-tracker`, and all five scenarios of "What Reset of the XP tracker tells"
  - each of the four notes, that none changes the size of the window at 100% and 200%, and that Start clears it
  - "Updated during a session": a saved session without the three new fields goes on after login and after `/reload`, and can be saved
  - `startedAt`, `zone` and `startLevel` of an entry are those of Start, also after `/reload`, a login and a new level. An empty zone is missing
  - an error while saving leaves the session in the tracker, as "Reset with a damaged history" of `tests/tracker_test.lua` does for gold
  - "Two characters", "Both sessions reset", and "An earlier version in between": a saved table with `xpHistory` and entries is the same after a login

## 3. The XP history

- [x] 3.1 Give the tests what the new one needs (`design.md`, "Tests"): in `tests/own_frames.lua` the second question, `UNIT_LEVEL_TEMPLATE` and `MEETINGSTONE_LEVEL`, the mouse on the rows and the breaking of lines from `tests/history_test.lua`, and the title of a window as a text that can be read and measured. Verify all checks pass with today's Lua files of the addon, and in `git diff tests/history_test.lua` only lines of its stand-ins are gone, no expected value has changed
- [x] 3.2 `XPHistory.lua` after `XP.lua` in `Baggregate.toc`, with the window and everything it shows (decisions 1, 7, 8, 12 and 14; sheet, "Parts" to "Tooltip of a row"), and the new `tests/xp_history_test.lua`. Verify all checks pass, and the new test covers:
  - the title at levels 1, 2, 23 and 60, and all states of sheet "States", each with number, light, both lines, bars and sentence
  - size 304 by 372 at 100% with a list, and 538 high at 200%. The title fits at 200% with an empty list, and the two lines of "Nothing to compare" fit
  - a compared row and one that is not, at 100%, 110% and 200%: the places of zone, amount, facts and X, 7 lower in the second, and bar with both textures hidden. A row that shows one and then the other after scrolling is right both times
  - every scenario of "Which XP sessions are compared" that is about the list, "The best XP session", "Nothing to compare", "What an XP entry shows" and "Pointing at an XP entry", with the exact lines of the tooltip
  - "Deleting an XP entry", with the text of the question, and "What the XP history leaves out"
  - a long zone, a long character and an amount of 1,234,567 make the window wider and cut nothing off
- [x] 3.3 The History button, opening and closing (decision 10; sheet, "The XP tracker" and "Place, motion, sound"). Verify all checks pass, and the tests cover:
  - all scenarios of "XP history window", also at level 60 and without a session, and both sounds
  - the width of the XP tracker with long words on the three buttons, equal in every state and in the small form
  - "The other history" of `options-page` in both directions, "History open" for XP, a login with the XP tracker off, and "History open while the XP tracker gets small"
  - "Both histories ask": Escape closes both questions, the next Escape both histories, and both trackers stay
  - `tests/tracker_test.lua` and `tests/xp_test.lua`: "windows that Escape closes" names one more. In the first, "windows that listen to Baggregate.TextSize" is 5
- [x] 3.4 A new level while it is open (decision 3). Verify all checks pass, and `tests/xp_history_test.lua` covers the three scenarios of "Reaching a level with the XP history open", with the list scrolled to a row and a half: distance and rows stay. While the window is closed the event is not listened to, and colorblind mode draws nothing. Added after group 4, commit 6050b06: a new level during a drag draws everything, but sets no anchors of the window before the drag ends, also if the window closes in the middle of it
- [x] 3.5 The place, and Reset Position (decision 11). Verify all checks pass, every place in `tests/history_test.lua` and `tests/xp_test.lua` stays as it is, and new cases cover:
  - the places of sheet "Place" at 1365 by 768: the XP tracker alone, all four windows, all four and the bag panel. There the last one opened lies on top
  - all scenarios of "Place of the XP history", and "Beyond the XP history" of `session-history`
  - "Open windows" and "Each history beside its tracker" of `options-page`, with each tracker closed as well, and `ns.hasMovedWindow` for a dragged XP history
- [x] 3.6 Verify that gold is as before: `git diff` since the start of group 1 shows no changed expectation in `tests/history_test.lua`, and in `tests/tracker_test.lua` only the three that `design.md` names

## 4. Options page and documentation

- [x] 4.1 The texts in `Options.lua` (sheet, "Options page"). Both trackers now have the same notes, so `getNote` needs only the status. Verify all checks pass, and `tests/options_test.lua` has the seven new texts word for word, "Off without a session" for the XP tracker, and no other changed expectation
- [x] 4.2 README.md. Verify `grep -n "nine \`.lua\`\|not saved to the history yet\|throws it away" README.md` finds nothing, that every link inside the file has its heading, and that it says:
  - at the top, that both kinds of sessions have a history
  - "The history" becomes "The gold history", with the links to it. After "The XP tracker" comes "The XP history", which tells how it differs from the gold one: what Best compares and why, that Best can get smaller at a new level, that such a session has no bar and its tooltip says why, what the tooltip shows, that rested XP is not kept although it makes a session faster, and that it opens from the large XP tracker only
  - under "The XP tracker": what Reset saves and what not, the line after it, also at level 60, and that a session started before the update has no place
  - under "Settings", "Switching a tracker off" and "Reset Position and Defaults": both histories, each with its own tracker
  - under "Install" eleven `.lua` files instead of nine
  - under "Testing in the game": steps 14, 18 and 19 with both histories, and a new last step for the XP history: Reset after more than ten minutes, the row, its tooltip, deleting, and a second character far apart in level
- [x] 4.3 CHANGELOG.md, a new section `## v0.0.8-alpha (unreleased)` at the top, for players. **No version number of the game and no remark that something has or has not been tried in the game.** Verify the sections below are unchanged, and it says in short sentences:
  - what the player gets, and assumptions 1 to 17 of `proposal.md` in player language
  - that the update needs a complete restart, because there are two new files
- [x] 4.4 Skills. Verify each new name of the game in the Lua files is in `forever-api.md` with a source, and:
  - `wow-addon-design`, "Chosen direction": one entry for the XP history with its build sheet: built like the gold history, Best only looks at sessions near the present level and of at least 10 minutes, a row that is not compared has no bar and its lines in the middle, and no word about rested XP. "Small form" and the point about Escape speak of both histories
  - `wow-addon-coding`: both new files in "Globals and files", and that `XPHistory.lua` reads the level too; under "Window" that each history closes with its own tracker, that what both histories share belongs into `HistoryWindow.lua`, and the exception for their rows; under "Tests" the new test
  - `wow-addon-development`: under "Saved settings" `xpHistory`, the three new fields of `xpSession` that older sessions do not have, and that `isUsable` must not ask for them; the paragraph about `ns.placeWindow`; one line for the XP history in the smoke test
  - `forever-api.md`: both texts of the levels, and in the row of `UnitName` what `design.md` says under "Names of characters", with all three sources and that it is not settled
- [x] 4.5 The list of files in `CLAUDE.md`. Verify exactly these lines are changed or new and nothing else in it has changed:
  - changed: "- `Earnings.lua`: time and gold of a farming session, time and XP of an XP session, what both histories keep of them and which session is the best, and the reading of loot and kill messages; no WoW API, so it can be tested"
  - new, before `History.lua`: "- `HistoryWindow.lua`: the window that both histories share: the best session, the list, pointing at a row, and deleting"
  - changed: "- `History.lua`: the gold history: what is its own in that window, and the list of `BaggregateDB.history`"
  - new, after `XP.lua`: "- `XPHistory.lua`: the XP history: what is its own in that window, which levels it compares, and the list of `BaggregateDB.xpHistory`"
  - changed: "- `tests/earnings_test.lua`: checks the session, gold per hour, the waiting list, the counting and splitting of XP, what both histories keep and compare, and the reading of loot and kill messages in `Earnings.lua`"
  - changed: "- `tests/history_test.lua`: checks what the gold history shows, where it opens, and deleting, with the stand-ins of `tests/own_frames.lua`"
  - new, after `tests/xp_test.lua`: "- `tests/xp_history_test.lua`: checks what the XP history shows and compares, where it opens, and deleting, with the stand-ins of `tests/own_frames.lua`"
- [x] 4.6 `openspec/open-points.md`. Verify the numbers with `grep -c "^- \[ \]"` on each `tasks.md`, and that it has:
  - its own point under "What comes next", which says that it is built, its row in the table of open checks and the new sum, its assumptions under "Defaults the owner has not confirmed", and under "Archiving" that this change is the tenth. Since 2026-12-26 the point names the proposal of `mark-dungeons` for the whole order, because that one goes on with the order of this change
  - a new point about the names of characters, from `design.md`, "Names of characters": in both histories two characters with the same first name look alike, realms are not the reason, and assumption 3 of `keep-session-history` names the wrong one. What `UnitName` returns here is open until check 5.3. Nothing is solved yet
- [x] 4.7 Verify `openspec validate --all --strict` passes and all checks pass

## 5. In-game checks by the owner

Every point of sheet "To look at in the game" is in here. What to do if one fails stands there and under "Risks" in `design.md`.

- [ ] 5.1 **Owner, before updating:** start an XP session with v0.0.7-alpha, gain XP for more than a minute and log out. Install the new version, restart the game completely and log in: the session is there, paused, with its time and XP. The gold history and your settings are as before. Press Reset: "Saved to the history." Press History: the entry says "Unknown", has today's day and one level
- [ ] 5.2 **Owner:** press Start and at once Reset: "Not saved: under one minute." Then run a session of more than ten minutes with kills and a quest, go to another zone, note XP per hour and the four amounts, and press Reset with the history open: the entry lights up, shows the first zone, the right levels and that number, and stands on top as Best. Point at it: the tooltip has the same amounts
- [ ] 5.3 **Owner, with a second character far apart in level:** save a session with each. Each character sees both, and only the ones near its own level have a bar. Do rows with and without a bar look finished side by side? Drag the window to the right edge of the screen and point at rows and their X: the tooltip covers neither, and says why a session is not compared. Type `/dump MEETINGSTONE_LEVEL` and `/dump UnitName("player")`, and send only how many names came and whether the first one has a space in it, not the names
- [ ] 5.4 **Owner:** reach a new level with the XP history open: title, number and bars follow at once, and the list stays where it is
- [ ] 5.5 **Owner:** with windows that were never dragged, open both trackers and both histories, with the bags closed and open: upper edges in line, and what does not fit lies on top. Press Escape: both histories close. Open them again, switch the XP tracker off on the options page: only its history closes. In a fight, open the XP history and delete an entry: no "action blocked". Drag it, close, `/reload`, open: it is where it was left. Then use Reset Position: it is beside the XP tracker again
- [ ] 5.6 **Owner:** run the accessibility check of the `wow-addon-design` skill on the XP history and on the large XP tracker, at Gigantic as well, there once with a character whose level no session is near and, if you still can, with an empty list: title and both sentences are there in full. If you can, look at the German client: three buttons, and one size in all states
- [ ] 5.7 **Owner, can wait:** at level 60 press Reset on a session that has stopped by itself: "Saved to the history." stands below "Max Level", and the title of the history says "Levels 58-60"
- [ ] 5.8 **Owner:** send screenshots of the XP history beside its tracker with rows with and without a bar, of a tooltip with a reason, of the state with nothing to compare, and of the XP tracker after a Reset. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`.

**Order.** Each group ends with something finished that is checked and committed.

| Group | Needs |
|---|---|
| 1 Rules | nothing |
| 2 Shared window parts | nothing |
| 3 Places of the windows | 2 |
| 4 XP window and its button | 1, 2 and 3 |
| 5 Kills and quests | 4 |
| 6 Documentation | 5 |
| 7 Checks in the game | 6 |
| 8 Tooltip of Reset | group 8 of `keep-session-history`, where it is built |

From group 4 until group 5 all XP is shown under Other, so no version is released in between.

## 1. Rules

Nothing the player sees changes.

- [x] 1.1 Add counting, splitting, XP per hour and the minutes to the next level to `Earnings.lua` (decisions 1, 2, 3, 5, 6 and the first table of decision 7), describe the fields of the XP session at the top of the file, and extend `tests/earnings_test.lua`. Verify all checks pass, the cases for gold are unchanged, and the test covers:
  - counting: "Compared with the game's own bar", "New level" in the order the design records, with a reading while all values are still old, and in all six orders in which level, XP and maximum can arrive, "Several levels in one session", new XP that equals the old, which counts with the next gain, two equal readings, XP 0 with the old maximum and with maximum 0, and "XP during a pause" across a new level
  - splitting: "A kill", "A kill with a rested bonus in two steps", "The bar moves before the message", also between the two steps of a bonus, "A kill and a quest at once", "A discovery", "Quest reported too late", "A message without XP", a message long after XP that is still waiting, unnamed gains every 0.4 seconds, of which the first reaches Other after one second, and settling without a time
  - after every single step of all these cases: Kills + Quests + Other is Total, and none of the four is lower than before
  - `inLevel`: "Part of this session", "New level", "Earned while paused"
  - "Reached during a session", with maximum 0 and with a new maximum at the highest level, a second reading there, a running session that is already there, which only pauses, and a paused session at that level
  - "Half an hour", "Rounded down", "Small number", 59.9 and 60 seconds, "Nothing earned", 1,000,000 per hour, and all scenarios of "Time to the next level"
- [x] 1.2 Let `toPatterns` in `Earnings.lua` read numbered codes and add `ns.createKillReader` (decision 4). Put the texts it needs into `tests/own_frames.lua` in English, German, Russian and Korean, each with its line in GlobalStrings. Verify all checks pass, every case for loot and coins is unchanged, and `tests/earnings_test.lua` covers:
  - "German client" in German, Russian and Korean, and the same in English: alone, with a rested bonus, in a group and in a raid. Russian and Korean once with the grammar codes and once with the words in their place
  - a creature with digits, a comma and a hyphen in its name
  - not read: "You gain 170 experience.", its variants for groups and raids, a discovery, and a loot message

## 2. Shared window parts

Nothing the player sees changes.

- [x] 2.1 Move the parts of the last table in decision 7 to `UI.lua` and use them in `Tracker.lua` and `History.lua`. Create `BaggregateCharacterDB` in `UI.lua` (decision 9). Verify all checks pass, no constant stands in two files, and the tests are unchanged but for one thing: `tests/highlight_test.lua:312` and `tests/panel_test.lua:119` know neither `type` nor `BaggregateCharacterDB`, which `UI.lua` now uses, so both names are allowed there. Then compare before and after with a throwaway script outside the repo, as for 2.1 of `track-earnings`: the gold tracker without a session, in the first minute, running and paused, and the history with three entries, end up with the same sizes, anchors, textures, fonts, colors and texts, at 100% and at 200%

## 3. Places of the windows

After this group the history opens with its lower edge level with the tracker's.

- [x] 3.1 Move the edges, dragging, `Raise` and `IsUserPlaced` of `tests/history_test.lua:95-129` into `tests/own_frames.lua`, and use them there, in `tests/tracker_test.lua` and `tests/panel_test.lua`. Verify all checks pass and no expected value has changed
- [x] 3.2 Write `ns.placeWindow` (decision 8; sheet: "Place") and use it for the gold tracker, also when it opens after login, and for the history instead of `placeBeside`. Verify all checks pass. In `tests/history_test.lua` these expected places change, because the lower edges are now in line:
  - lines 821 and 824: "276 to 580, 139 to 511". Line 830: "688 to 992, 382 to 754"
  - line 834: "360 to 664, 0 to 372", and at 200% (line 837) 0 to 538
  - lines 859 and 869: 0 to 372 instead of 100 to 472
- [x] 3.3 Extend `tests/history_test.lua` and `tests/tracker_test.lua`, with a plain third window from `ns.createWindow` and `ns.makeMovable` where the XP window will be. Verify all checks pass and the tests cover:
  - every number under "1365 by 768", "1920 by 1080" and "1365 by 768 at 200%" in the sheet, with the bag panel and the bags at the edges it names. For this use plain windows in the sizes of the sheet, because with the letters of the stand-ins the real ones have other widths at 200%
  - "Bag panel in the middle" for the history, and for a window of the XP tracker's size at 200%
  - "Alone", "The XP tracker was opened first", "Dragged before the update", "Beyond the XP tracker", "Tracker on the right" with and without open bags there, "No room", and "Dragged"
  - the gold tracker dragged to the right half, the third window at the left edge, and no room between them, such as 560-812 and 16-268 on 1365 by 768: History opens, the walk ends, and the history is on the screen, at 0-304
  - a window that is hidden is not in the way, a dragged one is, and bags below a hidden frame are not
  - an open window has the same place after another one was opened, and every opened window is raised

## 4. XP window and its button

After this group everything works except that all XP is under Other. Groups 1 to 3 have moved some of the lines named here a little: the names count, not the numbers.

- [x] 4.1 Create `XP.lua` with everything that stands still in the window (decisions 7 and 11; sheet: "Parts", "Layout", "The bar", "Text"), measured from every text it can show. Add it to the TOC after `History.lua` and the new names to `.luacheckrc`. Let `ns.measureColumns` and `ns.getRowWidth` go by the columns of the row (decision 7), also where the bag panel and the gold tracker call them. Share through `UI.lua` instead of writing twice: the minimum width 220, the height 24 of a row without an icon, the bar's height 15, "Shown after one minute.", and the 10 seconds between two numbers. The gap of 16 before the History button too, if `XP.lua` needs it: the widths in the sheet leave that button out. Verify all checks pass, every template, font, texture, size, color and text is the one the sheet names, and no number or text stands in two of `UI.lua`, `Tracker.lua` and `XP.lua`. These tests change with it, because they load the whole TOC:
  - `tests/own_frames.lua` gets the table of decision 12, `tests/tracker_test.lua`, `tests/history_test.lua` and `tests/panel_test.lua` add it to their globals. Later tasks extend only this table
  - `tests/tracker_test.lua:407`: four windows listen to the Text Size instead of three. It stays three for colorblind mode (decision 10). The windows that Escape closes (line 884) stay as they are
- [x] 4.2 Draw every state, let the buttons start, pause, resume and reset, follow the XP events, and add ticker, flash and gliding bar (decisions 6 and 10; sheet: "States, motion, sound"). Verify all checks pass, each row of the table in decision 10 has its place in the code, the three rows and Total are always set together, and:
  - Pause calls `ns.settleXP(session)`, without a time, before `ns.pauseSession` (decision 3)
  - Start and Resume do nothing while `UnitXPMax` is 0: without a right reading, the next one would also count XP from before Start or from the pause. Pause always works (decision 2)
  - `ns.getMinutesToLevel` gets the second value of `ns.getXPPerHour`, the exact one
  - at the highest level the window itself shows "--" for the time to the level. `ns.getMinutesToLevel` would still go by the level before
- [x] 4.3 Save the session and open the window after login and reload if there is one (decision 9). Verify all checks pass, and by reading the code:
  - nothing asks a saved session for its time before `ns.reopenSession`
  - a session without `unnamedSince` is usable, and `unnamed` and `named` are emptied before the first reading
  - logout calls `ns.settleXP(session)`, without a time, before `ns.closeSession`
- [x] 4.4 Open and close the window with `/baggregate xp`, the X and the new XP button, call the present button Gold, and place the window with `ns.placeWindow` (decision 8; sheet: "Bag panel"). Let the empty history say "No sessions yet. Reset in the gold tracker saves one." (`NOTHING_SAVED`, `History.lua:28`). Verify all checks pass, and that `grep -rn '"Tracker"' UI.lua tests` finds only the line that types `/baggregate Tracker` (`tests/tracker_test.lua:879` today), which stays. These lines change:
  - `tests/tracker_test.lua:475, 903-952`: the button is "Gold". `tests/history_test.lua:28`: the new sentence
  - `tests/highlight_test.lua` and `tests/panel_test.lua` get the two words of the buttons. The width in `panel_test.lua:13` stays, because its stand-in for Filter has no width
- [x] 4.5 Write `tests/xp_test.lua`. Verify all checks pass and the test covers:
  - every state of the sheet with the texts of all rows, the note, the word in the bar and on the button, and which button is disabled: "No session yet", "Start", "First minute", "Paused is visible", "Nothing to reset", and "Start before the level is known" and "Resume before the level is known"
  - the time to the next level in the words of the sheet: "< 1 minute", "40 Min", "1 Hr 5 Min", "2 Hr", "115 Hr", "> 999 Hr", and "--"
  - the height of the window from the sheet, 333 and at 200% 451, and that its size is the same in every state and with 1,234,567 XP ("Buttons stay in place"). The width follows the letters of the stand-ins, so it need not be the one of the sheet
  - the bar: length and brightness of its parts and the mark in "Part of this session", "New level", "Earned while paused", "Used up", "More than the level needs", "Resting", and paused. In "Earned while paused" with the window open, the time to the next level gets shorter at once as well
  - "Earned while the window was closed", with a paused session and without one, also across a new level
  - XP under Other after one tick, with the window open and closed, and "XP switched off"
  - Pause while XP is still waiting: it is in Other and Total at once, and nothing is added after Resume
  - the ticker as in the gold tracker, and XP per hour and time that change at a tenth second and not in between
  - "Logout right after a kill" with XP still waiting and with XP 0 at logout, "Reload while running", "Gained while the interface reloads", "Reload while paused", "Loading screen", "Two characters", and a damaged session
  - "Only one runs", "Updated during a gold session", and "Reset while running" with an unchanged history
  - "Opened at level 60", "Level 60 in the first minute", "Reached during a session" with the window open and closed, and after a login at that level
  - "Open and close" with button, command and X, "Bags and Escape", "Closed while running", "Session waiting after login" with both sessions, where the windows stand side by side, "No session after login", "Alone", "Beside the gold tracker", and "Dragged"
  - Text Size changed while the window is open and while it is closed. The corner stays

## 5. Kills and quests

- [x] 5.1 Listen to kill messages and finished quests while a session runs and give them to `ns.nameXP` (decisions 3, 4 and 10). All of it goes into `XP.lua`: the rules and the reader in `Earnings.lua` are finished. A message can bring XP into a row by itself, if that XP was already waiting. So after `ns.nameXP` the amounts are drawn at once if a row has grown, and only while the window is visible, as `follow` does after a reading. In `tests/xp_test.lua`, `game.listens` has to know the two new events, which come along in its expected values while a session runs, and `issecretvalue` has to know a hidden text, as in `tests/tracker_test.lua`. The kill texts are already among the globals of every test that loads the TOC. Verify all checks pass, by reading the code that the check for a hidden text comes before any other use of it, and that `tests/xp_test.lua` covers:
  - the recorded sequences of the design with their times: a kill, a quest with both of its lines, a kill that brings a new level
  - "A kill with a rested bonus in two steps", "The bar moves before the message" with a tick in between, "A discovery", "Quest reported too late", and "Message hidden or not understood"
  - Kills and Total change at the same moment and only the row that grew flashes. Nothing flashes and nothing glides on opening
  - the Korean and the German text of a kill
  - a kill while paused and without a session changes nothing, and nothing is listened to then

## 6. Documentation

- [x] 6.1 README.md: name the XP window in the introduction, call the section "The tracker" "The gold tracker" and its button Gold (lines 3, 22-24, 42, 44, 53), add a section "The XP tracker", write "the seven `.lua` files" (line 61), and change "Testing in the game" (lines 92 and 95) with two new steps for XP. The new section says what the three rows hold, when XP lands in Other, that it can take two seconds to appear, that Reset throws the session away, and what happens at level 60. Like the sections of the other windows it says that this has not been tried in the game yet. Verify the text matches the spec, `grep -n "\*\*Tracker\*\*\|Press Tracker" README.md` finds nothing, and links to the renamed section still work
- [x] 6.2 Add `## v0.0.3-alpha (unreleased)` to `CHANGELOG.md`, for players: the XP tracker, the button that is now called Gold, and the windows side by side. Say that dragged windows and saved sessions stay, and that a full restart of the game is needed because a file is new. Name the XP tracker in the sentence about what has not been tried in the game yet, as the versions before do. Verify the sections of the released versions are unchanged
- [x] 6.3 Update the skills. Verify each new name has a source and the build number, and `grep -rn "Tracker button\|Tracker.lua" .claude/skills` shows no line that is no longer true:
  - `wow-addon-coding`: files, tests, the list of departures, and in `forever-api.md` the names of the last table in `design.md`, among them `GetBottom` and `SetUserPlaced`, the kill texts, what is known about the bonus in the number of a kill message (decision 4), the recorded order of events, and that numbered codes occur
  - `wow-addon-development`: `xpSession` under "Saved settings", the place rule, and in `release.md` that the counting of XP waits for 7.1
  - `wow-addon-design`: the XP window under "Chosen direction" and in the exception for Escape
- [x] 6.4 **Main session, not the coder:** put the five lines quoted in `proposal.md` under "File list in CLAUDE.md" into the list "Files" of that file, and verify nothing else in it changes. The owner agreed on 2026-12-23. A coder does not edit CLAUDE.md, because an agent's word is not enough for that

## 7. In-game checks by the owner

In this order, while playing a character below level 60 that has rested XP. 7.4 needs two new levels, one with a session and one without.

- [ ] 7.1 **Owner:** install the version over v0.0.2-alpha and restart. History, settings and a gold session are still there. Press XP, note the XP on the game's own bar, press Start, and kill something while rested: Kills grows by exactly the number in the chat, and Other stays 0. The chat may write a rested kill without a bracket for the bonus. If Other grows, note both numbers and the chat line. Hand in a quest and discover an area: Quests and Other grow. At the end Total is what the game's bar has gained
- [ ] 7.2 **Owner:** with windows that were never dragged, press Gold, XP and History with the bags open: they stand side by side with their lower edges in line, and none covers the bags. Close the bags and the history, type `/baggregate` and open the history again: it does not cover the panel, if the screen has room for that. Drag one, close and open it, `/reload`, and restart the game with both sessions paused: it opens where it was left. If not, report it, see decision 8. Also log in once at 200% text with both sessions saved and no window ever dragged, and look whether the two windows overlap. If they do, close and open them, which puts them right, and report it
- [ ] 7.3 **Owner:** pause, kill something, resume: nothing was added. `/reload` in the middle of a fight, and log out right after a kill: Total still fits the game's bar
- [ ] 7.4 **Owner:** reach a new level with the window open and a session running: the bar does not jump back, Total grows by the XP of that kill or quest, and the bar starts anew. Reach another one with the window open and no session, and watch whether the bar shows a wrong length for a moment. Use up the rested XP: the bar turns purple and the row says 0. Then rest in an inn with the window open: the bar turns blue. Look at the blue strip and its mark: do they come out at the end of the filling, or run in from the left end of the bar? Report a wrong length and a strip from the left
- [ ] 7.5 **Owner:** run a dungeon in a group, bosses included: Kills grows with every kill, Other stays small, there is no Lua error. For one group kill, note the chat line and the XP on the game's bar before and after it. Open, drag and close the window and press its buttons in a fight: no "action blocked"
- [ ] 7.6 **Owner:** go through "To look at in the game" in the sheet, then run the accessibility check of the `wow-addon-design` skill on the XP window and the bag panel, except the Escape point, at 200% as well. If you can, look at the German client
- [ ] 7.7 **Owner:** send two screenshots, one with the three windows and the bag panel, one of the paused XP window. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner
- [ ] 7.8 **Owner, can wait:** at level 60 the window says "Max Level" and Start cannot be pressed

## 8. Tooltip of Reset

Added on 2026-12-23: decision 13, and the scenarios "Pointing at Reset" and "Both trackers".

- [x] 8.1 **Nothing to build here.** The code and its tests are task 8.4 of `keep-session-history`, the documentation 8.6 and 8.7, the check in the game 9.3 there. Tick this when those are ticked. This change is not archived before

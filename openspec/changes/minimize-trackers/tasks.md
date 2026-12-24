"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. SUP, TT and AC are explained in the sheet.

**Order.** Each group is one coder run and ends with something finished that is checked and committed.

| Group | Needs |
|---|---|
| 1 Upper edges in line | groups 3 and 4 of `move-bag-panel` |
| 2 As you left it | nothing but the order; it changes other places than 1 |
| 3 Small form | 1 and 2 |
| 4 Hints | 3 |
| 5 Entry at the minimap | 2, 3 and 4.1: the entry opens both forms, and its test needs the tooltip stand-in |
| 6 Documentation | 1 to 5 |
| 7 Checks in the game | 6 |

**No version is released between groups 1 and 6.** After group 2 the X does not say yet that a closed window stays closed, after group 3 the notes of a small window cannot be read anywhere, and until group 6 the texts are wrong.

## 1. Upper edges in line

- [x] 1.1 Change `findPlace` as in decision 1, and the comments there that say "lower". Verify all checks pass, `tests/panel_test.lua` keeps every expected value, and the only expected values that change are these. Places are left to right, top to bottom, from the upper left corner of the screen:
  - `tests/xp_test.lua`: beside the gold tracker, and both after login, the upper edge is 511 instead of 590
  - `tests/tracker_test.lua`: `besideIt` is "276 616.5"
  - `tests/history_test.lua`, sheet "Place": XP "276 to 528, 257 to 590", history "536 to 840, 257 to 629"; at 1920 by 1080 "276 to 528, 413 to 746" and "536 to 840, 413 to 785"; at 200% "395 to 710, 208 to 659" and "271 to 780, 208 to 746", in German "341 to 780, 208 to 659"; with the panel in the middle "831 to 1135, 257 to 629", at 200% "879.5 to 1194.5, 208 to 659"
  - `tests/history_test.lua`, all other places of the history: its upper edge is that of the last window of ours that it goes past, at most 396 at 100% text, because it is 372 high. The left edges stay. For example "360 to 664, 50 to 422" beside a tracker dragged to 100, 50, and "688 to 992, 396 to 768" beside one at 1000, 500
- [x] 1.2 Three cases of `tests/history_test.lua` would no longer test what their names say. Give them these bags: "a bag below the history" 629 to 768, "a bag above the history" 0 to 257, both still with "276 to 580, 257 to 629"; "a bag that is touched only because the screen ends" 400 to 490 with the tracker at 16, 500, and "486 to 790, 396 to 768". Rename the case "on the left, lower edges in line". Verify each of the three fails if the check it is about is taken out of `findPlace`, and all checks pass
- [x] 1.3 Verify with `grep -rn "lower edge" UI.lua Tracker.lua XP.lua History.lua tests` that nothing says any more that our windows stand with their lower edges in line

## 2. As you left it

- [x] 2.1 Give the tests what this group needs: `C_Timer.After` in the tests that log in takes a time and keeps the callback until the test lets that time pass; a stand-in for `ChatFrameUtil.DisplaySystemMessageInPrimary` that collects the lines; both names in `.luacheckrc` as far as they are missing. Verify all checks pass before `UI.lua` is touched
- [x] 2.2 Save open and closed, and bring it back (decisions 5 and 6, without `isSmall` and `top`). Verify all checks pass, and `tests/tracker_test.lua` and `tests/xp_test.lua` cover, each for its tracker:
  - "Closed stays closed" after `/reload` with a running session: the time and what was looted behind the closed window count
  - "Open without a session", "Session waiting after login" and "No session after login", each with login and `/reload`
  - "Update with a session": saved data without the new table, first with a session, then without, and after closing it once it stays closed. The same with a damaged session, and with a table field that holds a text or a number instead of a table
  - "Two characters" with the saved data of each
  - "Other loading screens": nothing opens, closes or is written
  - closed by button, X and command, and closed while the whole interface is hidden: each is saved. Hiding and showing the interface alone changes nothing in the saved table
  - at level 60 the XP window comes back as it was left
  - the comparison "nothing is saved after reset" now asks for the session only
- [x] 2.3 Add the chat line (decision 7) with `ns.getGoldStatus` and `ns.getXPStatus` as far as it needs them (decision 11), with the texts of sheet "Chat line". Verify all checks pass, and `tests/xp_test.lua`, which has both trackers, covers: "Both closed", "One open" both ways round, "Closed at logout while running", "Opened before the line", also with Reset, "Reload", another loading screen, "XP session at the highest level", an interface that is hidden when the time is up, no session at all, and exactly one line per login. No line before three seconds

## 3. Small form

After this group everything works, but the notes of a small window can be read only after Maximize.

- [x] 3.1 Give the tests a stand-in for `MaximizeMinimizeButtonFrameTemplate` that does what the real one does (SUP.lua:672-745): the callback runs before the picture changes, `Minimize(nil, true)` and `Maximize(nil, true)` skip it, only the button that is shown can be clicked, and a click plays the sound. Put it into `tests/own_frames.lua`. Verify all checks pass
- [x] 3.2 Move everything below the clock into `window.body` (decision 8). Verify all checks pass, no expected size, place or text changes, and only the finders named in `design.md` under "Tests" do. The bag panel and the history have no `body`
- [x] 3.3 Build the small form with arrow, title offsets, play button, "Paused" and "Max Level" (decisions 8, 9 and 10; sheet "Parts", "Layout of the small window", "Text in the small window" and "States of the small window"). The form is saved in `isSmall` and comes back. Verify all checks pass, and the tests of both trackers cover:
  - sizes: 252 by 84, at 200% 122 high, never lower than 80, always as wide as the large form, and the size of the large form as before. At 200% with the letters of the tests, a word of 11 letters for "Paused" leaves both trackers as wide as they are, and one of 20 letters makes both forms wider. The first fails if button and word are added up instead of taking the larger one. Two comparisons in `tests/xp_test.lua` give "Paused" 100 letters and change on purpose: "width with a long QUEUED_STATUS_SUSPENDED" from 644 to 1,304, which is 32 + 56 + 2 x (8 + 600), and "the word in the bar grows as the title does", at 200%, from 944 to 1,960, which is 32 + 112 + 2 x (8 + 900). The second no longer looks at the word in the bar, so do the same there with `GUILD_RECRUITMENT_MAXLEVEL`, which gives 944
  - every row of sheet "States of the small window", with what is visible and what is not
  - "Pause and resume", "Start", "Highest level", and for XP the click while the level is not known
  - "Loot while small": the number at once; after Maximize the amounts, and no motion
  - "Changed settings while small", also while closed, and "Highest level reached while small"
  - "History open while the gold tracker gets small": it stays open and in place, and its button is out of sight
  - "Small stays small" after closing, `/reload` and login, "One small, one large", and one click sound per click
- [x] 3.4 Build the place (decisions 2, 3 and 4) with `top` in the saved table. Verify all checks pass, and the tests cover:
  - "At the lower edge of the screen" and in the lower right corner, "Reload in between" with a window that counts as dragged, "Dragged in between", "Another text size in between" up and down, closed and opened in between, and a saved `top` that is a text. At the right edge after 200% the upper edge comes back and the left one may have moved in
  - "Large window let go below the edge", once with a stand-in in which `GetTop()` tells where it was let go and once where it is seen: at 100% the small gold tracker has its upper edge at 254 from the bottom both times, the XP tracker at 333
  - "Placed by an earlier version": the corner that the client restored stays through Minimize and Maximize
  - never dragged: small and large open with the same corner, alone and beside the other tracker, in all four mixes of forms, and Maximize moves none of them
  - "One tracker below the other": the one that grows is raised, the other does not move
  - a small XP tracker between the large gold tracker and the history: on 1365 by 768, XP at "276 to 528, 257 to 341" and the history at "536 to 840, 257 to 629"

## 4. Hints

- [x] 4.1 `standIns.newTooltip` learns two columns, white lines, gaps and points of its own, and calls `UpdateTooltip` of its owner when the test asks for it. Verify all checks pass
- [x] 4.2 Add `ns.addTooltip` and the hints at X, arrows and play button (decision 12; sheet "Tooltips"). Verify all checks pass, and the tests of both trackers cover: "Running session", "Paused session", "No session" in both forms, for XP also a session that has stopped at level 60; the words of both arrows; "Paused while pointing"; and that the hint goes on leaving, on closing with a click on the X, and on dragging, but not one that belongs to someone else by then. The tooltip of Reset stays as it is
- [x] 4.3 Make the notes of the gold tracker a list (decision 13) and add the tooltip of the small window to both trackers, with the lines and the two places of sheet "Tooltips". Verify all checks pass, every note in the large window is the one it was, and the tests cover: "Amounts", "Several notes" in all mixes, first minute, only coins (Korean), "Price arrives while pointing", "After Reset" with each of the four sentences, "XP" with each state of the sheet, "Interface hidden while pointing", the side in both halves of the screen, a switch of colorblind mode, and nothing while the window is large

## 5. Entry at the minimap

- [ ] 5.1 Add the three fields to `Baggregate.toc`, the functions to `UI.lua`, `hasSession`, `number` and `seconds` to both statuses, `notes` to that of gold, and `ns.formatMinutes` (decisions 11 and 14; sheet "Entry at the minimap"). The three names go into `.luacheckrc` under `globals`. Verify all checks pass, and `tests/xp_test.lua` reads the names from the TOC, calls them as the game does (AC:110-146), and covers: "Click" and "Right-click" with the window open and closed, large and small, a click without a mouse button, "Pointing with both windows closed", no session, first minute, loot that could not be counted, "Price still loading" with the window open and closed, "Korean client", two of these notes at once, "Highest level with a session" and without one, the tooltip gone after leaving and after a click, no field set on the line of the list, and "Bag panel being dragged" if it can be built there, else in `tests/panel_test.lua`

## 6. Documentation

- [ ] 6.1 README.md: the small form, the pause button, what comes back after login and `/reload`, the chat line, the entry at the minimap and that it is gone if an addon hides the list, and what "What the player loses or is not told" in the proposal says, in the sections of both trackers. Correct "Both times the window opens by itself if there is a session, even if you had closed it" and every sentence that says how windows open side by side. Under "Testing in the game" correct the steps about Pause, `/reload` and logging out in both trackers, about closing the bags and the gold tracker's X, and about opening XP beside the gold tracker, and add two: small and large, and the entry. The steps are named here by what they say, because `move-bag-panel` adds one before them. Verify `grep -n "by itself" README.md` finds nothing about a window
- [ ] 6.2 CHANGELOG.md, for players: add to the section `## v0.0.5-alpha (unreleased)` that group 4 of `move-bag-panel` has begun, and to its first paragraph what this change brings. One section for both changes, no second one. **No version number of the game and no remark that something has not been tried in the game:** the owner wants neither (2026-12-24). Verify the sections of the released versions are unchanged, and the new one says:
  - the red arrow, what the small window shows, and that its notes show only when pointing at it
  - windows come back as you left them, and open once more by themselves after this update if there is a session
  - the chat line, and that nothing on the screen shows a session whose window is closed
  - the entry at the minimap, with the new small number for players without other addons in the list
  - XP tracker and history open lower than before if they were never dragged, and the history opens only from the large gold tracker
- [ ] 6.3 Skills: in `wow-addon-development` the two new fields under "Saved settings", "with the lower edges in line", the line about `AddonCompartmentFunc` in the TOC, and the smoke test; in `wow-addon-design` the small form at both trackers and the row "Opening it" under "Pick the surface"; in `wow-addon-coding` the three globals instead of "later the compartment function", `window.body` under the windows, and that `isOpen` and `isSmall` are written at the click and not in `OnShow` or `OnHide`, `top` also at an opening and at another Text Size. Verify `grep -rn "lower edges\|later the compartment" .claude/skills` finds nothing
- [ ] 6.4 Add every function, template, field of the TOC and texture that is new here to `forever-api.md`, with the sources from the design and the sheet. Verify each new name of the game in `UI.lua`, `Tracker.lua`, `XP.lua` and `Baggregate.toc` is listed there

## 7. In-game checks by the owner

Each row of sheet "To look at in the game" is in here. If something fails, its third column says what to try first.

- [ ] 7.1 **Owner:** before installing, close a gold tracker with a paused session. Install, restart the game completely and log in: it opens once more, large, with its session. Close it and log in again: it stays closed, and after about three seconds one line in the chat says so, below the game's own lines. `/reload`: no line
- [ ] 7.2 **Owner:** click the arrow several times without moving the mouse. The button stays under it, the hint changes at once, the border is whole, and title, number and time do not move. Do it in a fight too, with the pause button, the X and the entry at the minimap: no "action blocked"
- [ ] 7.3 **Owner:** drag a small window to the lower edge of the screen and to the lower right corner. Maximize, `/reload`, Minimize: it is back in its old place. Drag a large window as far below the lower edge as it goes, let go and Minimize: the upper left corner does not move. Then close a dragged window, small once and large once, log out and in twice without opening it, and open it: it is where it was left
- [ ] 7.4 **Owner:** with windows that were never dragged, open the windows with the bags open: gold and XP in all four mixes of small and large, then the history beside the large gold tracker, with XP large, small and closed. The history opens from the large gold tracker only, so there is no mix with a small one, unless gold is made small afterwards: then the history stays where it is. Upper edges in line, and none lies over the bags. This replaces "lower edges in line" in 7.2 of `track-xp`
- [ ] 7.5 **Owner:** run a session small and loot: the number follows. Point at it in the upper and in the lower half of the screen: the amounts are right and cover no button. Point at the X, at the arrow and at the pause button. Look at both pictures of that button at 100% and at 200% text: sharp, and not jumping
- [ ] 7.6 **Owner:** open the list at the minimap. Point at Baggregate, click, right-click: tooltip beside the list and not over it, gone after the click, and each click opens or closes its tracker. If you can, once without other addons in the list
- [ ] 7.7 **Owner:** run the accessibility check of the `wow-addon-design` skill on both small windows, except the Escape point, with 200% text and colorblind mode. If you can, look at the German client: the arrow says "Ausblenden" and "Einblenden"
- [ ] 7.8 **Owner, can wait:** at level 60 the small XP window says "Max Level" and its button cannot be pressed
- [ ] 7.9 **Owner:** send screenshots of both small windows running and paused, of one tooltip in each half of the screen, and of the entry with its tooltip. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

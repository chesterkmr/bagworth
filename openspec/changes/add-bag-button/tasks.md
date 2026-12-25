"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them.

**Order.** Each group is one coder run and ends with an addon that works and with all checks passing.

| Group | Needs |
|---|---|
| 1 The panel stays as it was left | commit e811ff3 |
| 2 The coin | 1 |
| 3 Documentation | 1 and 2 |
| 4 Checks in the game | 3 |

**No version is released between groups 1 and 3.** After group 2 the option names the coin, but README and release text do not know it yet.

## 1. The panel stays as it was left

- [x] 1.1 Give the tests the client's order, before `UI.lua` is touched (`design.md`, "Tests"): the function in `tests/own_frames.lua` that plays the three rows of decision 8, and in `tests/panel_test.lua` a hidden interface that lays out once for each open bag window when it hides, and when it comes back only for the combined window. The interface that comes back also triggers `UI.TopLevelParentShown`. Verify all checks pass with today's `UI.lua` and no expected value changed, as they did when it was tried
- [x] 1.2 `followBags` and `queueLook` with `leftOpen` (decision 8), one new local at file level (decision 11). Correct the comment above `followBags`. Verify all checks pass, and `tests/panel_test.lua` covers, each with the option on and off:
  - "A bag is swapped while the panel is open" and "A bag is swapped while the panel is closed", for putting on a bag with combined bags, and for replacing one with combined bags and with a single separate one. Putting on a bag with separate bags closes nothing (decision 8)
  - "Between combined and separate bags" in both directions, with the chosen side above
  - at the end of the same frame, before the next one begins, the panel is already as it was left, and it was scanned and placed anew
  - "The only open bag is taken off": hidden at the first layout without a bag, and at the next opening the option decides
  - closed by the player and opened again in a later frame: the option decides. The panel is hidden at once at the closing, before any timer runs
  - a swap while another bag stays open changes nothing, and a swap during a drag ends the drag and saves no side
  - it fails when `leftOpen` is not cleared in the next frame, and when it is never set
- [x] 1.3 The hidden interface (decision 9). Verify all checks pass, and `tests/panel_test.lua` covers "The interface is hidden" with combined and with separate bags, option on and off, panel open and closed; "The bags close while the interface is hidden"; `/baggregate` typed while it is hidden; and that a drag still ends
- [x] 1.4 No side has room (decision 10): the third argument of `spotAt`. Verify all checks pass, and:
  - only the six places in `tests/panel_test.lua` that `design.md` names under "Tests" get other expected values. The blue place is "1113 585 252 183" instead of "1103 585 252 183", the one held on the screen "1117 1365 583 771" instead of "1107 1355 583 771"
  - it covers "The coin stays free" with a combined window 430 wide and a panel of 252 and of 375: the panel ends left of 378 from the left edge of the bags. And "No side has room at the right edge of the screen"
- [x] 1.5 Verify that the room for locals is what decision 11 says. In a copy of `UI.lua` outside the repo, compile with `luajit -bl` after adding 1 and then 2 locals right above the block of the minimap, and 3 and then 4 at the end: the smaller number passes, the larger one does not. If the numbers differ, report them, because task 3.3 writes them down

## 2. The coin

- [x] 2.1 Give the tests what the button needs, and add `BagButton.lua`, still empty, after `UI.lua` in `Baggregate.toc` (`design.md`, "Tests"): in `tests/own_frames.lua` the two windows with their `CloseButton`, `SmartNavigation_MarkFrameIgnored`, `C_RestrictedActions` and the tooltip at the button, used in all five tests that load the files of the TOC. Two finders in `tests/panel_test.lua` ask the parent of every frame, `game.marks` and the one that collects what can be dragged, and have to stop at a window of the game. Verify all checks pass, and `tests/highlight_test.lua` is unchanged
- [x] 2.2 Build both buttons with their states, the click and the mark for the controller (decisions 1 to 5 and 7; sheet, "Parts" and "States"), and `ns.panel` in `UI.lua`. Verify all checks pass, and the new `tests/button_test.lua` covers:
  - every size, place, texture coordinate, picture, layer and blend mode of sheet "Parts", equal in both windows, and the level: one above the X. Nothing of ours is written to a window
  - "Combined bags", "Separate bags", "Only the backpack closes" and "No window for it"
  - "Opening it", "Closing it", "The bags are opened anew" with the option on and off, "Right-click", "Let go beside the button", and both sounds, none when bags or command do it
  - "Opened and closed in other ways" for each way, with both trackers off for the minimap, and "The interface comes back"
  - each row of sheet "States": pictures, place of the coin and gold frame, also after pressing with the right button and after the window closed while the button was held
  - one bag swapped, and combined and separate bags switched, with the panel open and closed: the coin that is in sight shows the panel as it is
  - "In a fight" and "Reload in a fight": the button works, and the mark is not asked for. Outside a fight each button is marked once, while the files load
  - it fails when a button is created after loading, when it is created on `UIParent`, and when it looks at `IsVisible` instead of `IsShown`
- [x] 2.3 The tooltip (decision 6; sheet, "Tooltip") and the text of the option in `Options.lua` (sheet, "Texts that change"). Verify all checks pass, `tests/button_test.lua` covers "The panel is closed", "Clicking while pointing", "The bags close under the mouse", the place, and `/baggregate` while pointing; and `tests/options_test.lua` has the new text of the option and no other change
- [x] 2.4 Verify that nothing else has changed: `git diff` of the tests shows new expected values only where 1.4 and 2.3 name them, and `grep -n "SetPoint\|HookScript\|SetScript" BagButton.lua` finds no call on a window of the game

## 3. Documentation

- [x] 3.1 README.md. Verify `grep -n "eight" README.md` finds nothing, and that it says:
  - the four texts of sheet "Texts that change". After the first one, in the same paragraph: "What you click counts until the bags close. With separate bags the coin is only on the backpack, and the sticks of a controller skip it."
  - under "Install", nine `.lua` files instead of eight
  - under "Testing in the game", step 4: the highlight lies over the bags, and a window that lies on the bags stays on top. A new last step for the coin: click it with the bags open, swap a bag, and switch between combined and separate bags
- [x] 3.2 CHANGELOG.md, section `## v0.0.7-alpha (unreleased)`, for players, below the sentence about the highlight. **No version number of the game and no remark that something has or has not been tried in the game.** Verify the sections below are unchanged, and it says:
  - the coin, where it is, what a click does, and that everyone has it after the update, without an option to hide it
  - that a click counts until the bags close, and that the option then decides again
  - that the panel stays as you left it when you swap a bag or switch between combined and separate bags. Nothing about hiding the interface: the game's own key closes the bags first, as before, and a movie is too rare to name
  - that the panel lies in line with the left edge of the bags where no side has room
  - that the sticks of a controller skip the coin, and that bag addons which replace the game's bags have none
- [x] 3.3 Skills. The line about the button in `wow-addon-design` is written already. Verify after it that each new name of the game in the Lua files is in `forever-api.md` with a source, and:
  - `wow-addon-coding`, "Globals and files": the numbers about locals from decision 11, "196" becomes 197, and the date. `BagButton.lua` in the list of files that create anything visible
  - `wow-addon-coding`, "Window": the one exception from "Never create a frame with an open bag window as its parent": `BagButton.lua` creates its two buttons while the files load, when the windows are closed (decision 2). What `leftOpen` is for (decision 8). That the game's key for hiding the interface closes the bags first, and that no bag has closed when something else hides it, such as a movie (decision 9). That only `ns.panel:IsShown()` tells whether the panel is open
  - `wow-addon-coding`, "Tests": `tests/button_test.lua`, and that bags close and reopen in the client's order with the function in `own_frames.lua`
  - `wow-addon-design`, "Pick the surface": the coin in the rows about the bag panel and about opening it
  - `wow-addon-development`, "Smoke test": one line for the coin and a swapped bag
  - `forever-api.md`: the table "Functions of the game that are new here" of `design.md`, the order in which the game closes and reopens bags (decision 8), what the game's key for hiding the interface does before it, and which bag windows lay out when the interface comes back (decision 9)
- [x] 3.4 The list of files in `CLAUDE.md`. Verify exactly these two lines are new and nothing else in it has changed:
  - after `UI.lua`: "- `BagButton.lua`: the button with the coin in the title bar of the game's bag windows, which opens and closes the bag panel"
  - after `tests/panel_test.lua`: "- `tests/button_test.lua`: checks the button with the coin: its look, place, clicks and tooltip, also while the game closes and reopens the bags, with the stand-ins of `tests/own_frames.lua`"
- [x] 3.5 `openspec/open-points.md`: this change under "What comes next" and that it goes out as v0.0.7-alpha with the highlight fix; its row in the table of open checks and the new sum; assumptions 1 to 15 under "Defaults the owner has not confirmed"; the order of archiving now in the proposal of this change, after that of `add-options-page`. Verify the numbers with `grep -c "^- \[ \]"` on each `tasks.md`
- [x] 3.6 Verify `openspec validate --all --strict` passes and all checks pass

## 4. In-game checks by the owner

Every point of sheet "To look at in the game" is in here. What to do if one fails stands there and under "Risks" in `design.md`. Restart the game completely after the update, because there is a new file.

- [ ] 4.1 **Owner:** open the bags, combined and separate. The coin is left of the X, sharp and at the same height, and does not touch "Backpack". Point at it, press it, click it: it gets brighter, then pressed in with a gold frame. The tooltip covers neither the panel nor the X. Send a screenshot of each, with the panel open and closed
- [ ] 4.2 **Owner:** with "Open with the bags" off and on, open and close the panel with the coin, then close and open the bags: the option decides again. Do it once with `/baggregate` instead: coin and panel always agree
- [ ] 4.3 **Owner:** with combined bags, and again with a single separate bag open, replace that bag by another one in the bag bar. Then switch between combined and separate bags in the menu of the bag's picture. Each once with the panel open and once closed: it stays as it was and does not blink
- [ ] 4.4 **Owner:** the highlight. Point at a row with combined and with separate bags: glow and darkening lie over the bags. Open a window that lies on the bags and point again: it stays on top. Then open the bank with combined bags: coin and X stay free. If the panel lies over the bags, all of it is in front, with Gold and XP, and a click on the bags brings them to the front
- [ ] 4.5 **Owner:** in a fight, click the coin twice and point at a row, then use an item from the bags. Type `/reload` in a fight. There is no line about a blocked action in the chat
- [ ] 4.6 **Owner, only if you have a controller:** switch to its interface. The coin is in its place, the steps from slot to slot do not stop at it, and items can be used
- [ ] 4.7 The designer compares the screenshots of 4.1 with `mockup.html` and the sheet. Each difference is fixed or accepted by the owner

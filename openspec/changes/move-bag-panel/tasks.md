"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the spec, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. SUP is explained in `design.md` under "Sources".

**Order.** Each group is one coder run and ends with something finished that is checked and committed.

| Group | Needs |
|---|---|
| 1 Four sides | nothing any more: group 8 of `keep-session-history` is committed, and v0.0.4-alpha is tagged without this change |
| 2 Dragging beside the bags | 1 |
| 3 Place without bag windows | 2 |
| 4 Documentation | 3 |
| 5 Checks in the game | 4 |

This change goes out as v0.0.5-alpha, when the owner asks for it. No version is released between groups 2 and 4: until group 3 the panel cannot be dragged without bag windows, and until group 4 the texts say that it cannot be dragged at all.

## 1. Four sides

With the game's own bags nothing the player sees changes.

- [x] 1.1 Extend the stand-ins: `openBank` in `tests/panel_test.lua` takes all four edges, `AnchorUtil.CreateAnchor` there keeps what it was given, and the test can move bags to any place with `openBag`. In `tests/highlight_test.lua` the bag windows get a right and a lower edge, the screen a size, and `C_Timer.After` a stand-in. `EditModeUtil.GetRightActionBarWidth` gets a stand-in in each test that shows the panel beside bags, in `tests/panel_test.lua` with a width the test can set, and `EditModeUtil` goes into `.luacheckrc`. In the last place block of `tests/panel_test.lua`, the one that begins with "just enough room at the edge of the screen", open a second bag on the right first, `game.openBag(2, 1000, 300)`: its only bag stands in the left half of the screen, where decision 1 lines up with the left edge. Verify all checks pass with these changes before `UI.lua` is touched, and no expected value has changed
- [x] 1.2 Replace the choice in `place()` with the rule and the order of decisions 1 and 2, reading `BaggregateDB.panelSide` as in decision 13, with the places of sheet "Places". Verify all checks pass, **the place cases that exist in `tests/panel_test.lua` keep the expected values they had before 1.1**, and the test covers:
  - without a choice, also with bags moved by another addon (point 9 in the proposal): "Room on the left", "Another bag opens" and "No room on the left" as today, "Never dragged", "No side has room", "Left and above are full", and below as the last side with room
  - right action bars 288 and 720 wide, with the bags 10 before them, and the open bank: above without a choice, and above too with right as the saved side. With moved bags, right has room up to the bars and not beyond
  - with a choice set in `BaggregateDB`: each of the three sides with its anchor, "The chosen side is full" there and back, "Combined and separate bags", and an unknown word and a number as the saved side, which count as left and stay saved
  - bags in the left half of the screen: above and below line up with their left edges (assumption 1 in the proposal)
  - bags shrunk by the game, for right and below
- [x] 1.3 Add the looks of decision 3: the height of the last look, and the second look one frame after the game's layout, joined with the one for the bank, which counts only while the bank is visible. Verify all checks pass and the test covers: "A new row while the panel stands above" with room above only for the lower panel, "Talking to a vendor" with above chosen, five rows and room on the left, "The bank window moves" with another edge of the bank and no event before the amount changes, "A wide amount", "The bank closes", bags moved by another addon after our hook, a new Text Size, and several layouts in one frame, which give one second look
- [x] 1.4 Give the panel its fixed height below (decision 4) and Filter's menu its direction (decision 5). Verify all checks pass and the test covers: "A row disappears" with the panel left, above and right, "A row disappears below the bags", the fixed height equal to that of a panel with six rows that is still loading, also at another Text Size, the natural height again at another side, and the anchor of the menu at the right and at the other sides

## 2. Dragging beside the bags

- [x] 2.1 Add to the stand-ins what decisions 6 to 11 need: the methods of the title bar's template, `SetDontSavePosition`, `RegisterForClicks`, `C_Timer.NewTicker`, `SetCursor`, `NineSliceUtil.ApplyIdenticalCornersLayout` and sound. For the tooltip, `tests/panel_test.lua` takes `standIns.newTooltip`, which learns `GameTooltip_AddInstructionLine` with a mark for its color. Shared ones go into `tests/own_frames.lua`. Frames there accept unknown methods silently, so the title bar gets a stand-in for `PanelDragBarTemplate` that does what the real one does (SUP`.lua:1538-1634`): the two callbacks, `UpdateCursor` with `showCursorOnHover`, which is off at first, and its own `OnEnter`, `OnLeave`, `OnDragStart` and `OnDragStop`. `RegisterForDrag` is recorded for every frame. Add the new global names to `.luacheckrc`. Verify all checks pass
- [x] 2.2 Build picking up, carrying and landing (decisions 6 to 9) and save the side (decision 13). Three things in `UI.lua` change for it: `spotAt` also returns `left`, `bottom`, `width` and `height`, held on the screen in both directions (decision 8). `place()` gives a carried panel its height but no place, and each tick calls `place(true)`, which sets `heightAtLook` (decision 7). The check for a valid `panelSide` moves out of `spotNow` into a function of its own (decision 13), because 2.4 needs it too. Without a visible bag window a drag does nothing until group 3. Verify all checks pass and the test covers:
  - "To another side", "Let go far away", "Dropped where it was", "Dropped where it has stepped aside to", "The bank closes before the drop" with above as the expected choice, "Back to the left by dragging", "Another character" with the saved data of the first
  - "The bank opens during a drag", also with a choice that must stay, the bank closing during a drag, and a drag while no side has room
  - "Only left and above beside the game's own bags", with right action bars 0, 288 and 720 wide, with and without the bank, and the panel carried over all four sides
  - "A row is pointed at", "Loot during a drag": the panel gets no new anchor before it is let go
  - "Picked up below the bags", with the blue place at another side and back below, and with the bank taking the room below during the drag. A new row during a drag from another side, after which above has no room any more: the blue place leaves it at the next tick
  - "The bags close during a drag": ticker stopped, blue place hidden, strata and cursor as before, nothing saved, and a late `OnDragStop` that changes nothing
  - only the panel and the title bar take drags, none of the three buttons does ("On a button")
- [x] 2.3 Build the blue place with its dark ground and the light (decision 10, sheet "Parts"). Verify all checks pass and the test covers: the edges of the blue place around the landing place at each side, with the fixed height below, and also where the landing place is held on the screen: on the left with a panel higher than the room up to the top of the screen, and above without room; hidden without a drag; light after landing and none without; no use of `NineSliceCodeTemplate`
- [x] 2.4 Build the title bar with cursor, tooltip and right click (decision 11, sheet "Text"), both with the check for the saved side from 2.2. An unknown saved word offers no reset. Verify all checks pass and the test covers: "Never dragged, room on the left", "Stepped aside", "Chosen side" and "Chosen and stepped aside" for all four sides, "Leaving the title", "Back to the left", "Reset while left is full", "Nothing to reset", a right click while the panel is carried, and the tooltip gone on picking up, on reset, when the panel steps aside and when it closes, but not one that belongs to someone else by then. The case "only the rows react" in `tests/highlight_test.lua` keeps its expected value, because the title bar has no text of its own
- [x] 2.5 Make the fix in `findPlace` (decision 15) and test the neighbours. Verify all checks pass, every place in `tests/history_test.lua` and `tests/xp_test.lua` keeps its expected value, and `tests/history_test.lua` covers "The other side is free": on a screen of 1365 by 768, with the tracker dragged to 700, 257 and a bag at 300 to 478, 400 to 658, the history is at "960 to 1264, 139 to 511". Today it is at "0 to 304, 139 to 511", over the bag. Verify `tests/panel_test.lua` covers "A tracker opens" for the gold tracker, the XP tracker and the history, with the panel above, right of and below the bags, and "Landing on a tracker"

## 3. Place without bag windows

- [x] 3.1 Let the panel be dragged anywhere while no bag window is visible, save the place and use it (decisions 12 and 13), with the tooltip "Drag to move" and the right click back to the middle. Verify all checks pass and the test covers:
  - "Bag addon", with another character too, "Closed during a drag", "The bag addon is removed", "Two saved places" in both directions
  - "The bags open during a drag without bags", and the bags closing in a drag that began without them, which saves no place
  - "Smaller screen": the panel gets the saved place and is still held on the screen by the client
  - "Replacement bag addon", "Closing it again" and "Hiding it while the bags are open" with a saved place
  - no blue place and no light on landing, light and sound on reset, no "<Right-click to reset>" while no place is saved
  - a saved place that is no table, or has a text or nothing instead of a number: the middle, without an error
  - "A tracker opens" with the panel at a free place at the left edge

## 4. Documentation

- [x] 4.1 README.md: say under "What it does" that the panel opens left of the bags until it is dragged, how to drag it, when it steps aside, how the right click resets it, that right and below need an addon that moves the bags, and that a drop where it has only stepped aside to is not remembered. Say at `/baggregate` that it can be put anywhere there. Under "Testing in the game" correct steps 1, 2 and 6 and add one for dragging. Verify that no sentence of README.md says or implies that the panel has only two places
- [x] 4.2 CHANGELOG.md, for players: a new section `## v0.0.5-alpha (unreleased)` on top. "Install" and "Problems" stay where they are until the release. Its first paragraph is as short as that of v0.0.4-alpha: "For WoW Forever." without a version of the game, and what this version brings. **No remark that something has not been tried in the game:** the owner wants neither in any release text (2026-12-24). Verify the sections of the released versions are unchanged, and the new one says:
  - how to drag the panel, the blue place, the right click, and the place without the game's bags
  - with the game's own bags nothing changes for those who never drag. If another addon moved the bags, the panel may stand somewhere else (point 9 in the proposal and assumption 1)
  - what is not remembered or gets covered: a drop where the panel has only stepped aside to (point 14), another window of ours where it lands (point 10), and the top edge of the bags on a low screen (point 11)
  - the history no longer opens over the bag panel or a bag while the other side of the gold tracker is free
- [x] 4.3 Skills: in `wow-addon-design` the row "The bag panel" under "Pick the surface" (it can be dragged, but only to a side of the bags) and the point about windows that can be dragged under "Layout"; in `wow-addon-development` the two new fields under "Saved settings", the sentence "The bag panel cannot be dragged, so it has no position to save", and a step in "Smoke test"; in `wow-addon-coding` under "Window" why the panel does not use `ns.makeMovable`, and that nothing of the game may be anchored to it. Verify `grep -rn "cannot be dragged" README.md .claude/skills` finds nothing about the panel
- [x] 4.4 Add every function, template and atlas that is new here to `forever-api.md`, with the sources from the design. Verify each new name in `UI.lua` is listed there

## 5. In-game checks by the owner

Each row of sheet "To look at in the game" is in here. If something fails, its third column says what to try first.

- [ ] 5.1 **Owner:** before dragging anything, open the bags with and without the bank: the panel is where it was before the update. Then drag it above the bags and back, from the title, from a row and from an empty spot. It does not jump at the first moment, and Filter, Gold and XP still work. Open the menu of Filter and drag the panel: the menu closes ("Menu of Filter is open"). `/reload`, then log in with another character: it is where it was chosen
- [ ] 5.2 **Owner:** point at the title and leave it: the move cursor comes and goes. Close the bags with their key while pointing at the title: the cursor is normal again. Repeat at a vendor and with an item on the cursor, and drag the panel with that item: the item is still there ("Item on the cursor")
- [ ] 5.3 **Owner:** turn on `/console taintLog 1`. In a fight drag the panel, right-click the title, open and close the bags, and start a fight in the middle of a drag: no error and no "action blocked" ("In combat")
- [ ] 5.4 **Owner:** look at the blue place on snow, at night and over water, and at the light after dropping and after a right click: the line stands just outside the metal, and the light is a hint and not a flash
- [ ] 5.5 **Owner:** at 1366 by 768 and at 1920 by 1080, open the bank with the bags open and close it again, once with left and once with above as the chosen side, and open it once in the middle of a drag. Read the tooltip of the title each time. Switch combined and separate bags with above chosen. If you like, set both right action bars to three columns in Edit Mode, open the bank and drag the panel over them: the blue place stays left or above
- [ ] 5.6 **Owner, with an addon that moves the bags:** put the bags at the left edge, at the top and in the middle, and drag the panel to all four sides. Picked up from below it keeps its height in the hand. Look at the free space below with one or two rows, and open Filter with the panel on the right. Then drag the bags to the left edge while the panel is open: it is right again after closing and opening them
- [ ] 5.7 **Owner, with an addon that replaces the bags:** `/baggregate`, drag the panel to a corner, close it with Escape, open it again, `/reload`, open it again. Close it with Escape in the middle of a drag. Put it at the right edge and raise the UI scale: it opens completely on the screen ("Smaller screen"). Right-click the title: middle. Remove the addon: the panel stands beside the bags. Without such an addon, do the same with closed bags
- [ ] 5.8 **Owner:** with the panel above the bags, open the gold tracker, the XP tracker and the history. Windows that were never dragged cover neither panel nor bags
- [ ] 5.9 **Owner:** run the accessibility check of the `wow-addon-design` skill, also at 200% text with the bank open
- [ ] 5.10 **Owner:** send a screenshot of a drag with the blue place, one of the panel above the bags and one of the tooltip. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

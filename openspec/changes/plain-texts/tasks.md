"Text" and a number is an entry of [texts.md](texts.md), "decision" one in `design.md`. "All checks" are `luacheck .` and every test in `tests/`. No amount, no saved field and no behavior changes: a test that expects one stays as it is, and only quoted texts and the two widths of decision 3 are changed.

| Group | Needs |
|---|---|
| 1 The texts | nothing |
| 2 The docs of the project | 1 |
| 3 Looks in the game | 2 and a release |

## 1. The texts in the game

- [x] 1.1 Texts 1 to 27 in `UI.lua`, `Tracker.lua`, `History.lua`, `XPHistory.lua` and `LootWindow.lua`, pasted from `texts.md`, with the lines that quote them in `tests/` ("Tests that quote old texts"), and the widths of decision 3 with their comment in `tests/window_spacing_test.lua`. Verify `tests/tracker_test.lua`, `loot_test.lua`, `history_test.lua`, `xp_test.lua`, `xp_history_test.lua` and `window_spacing_test.lua` pass
- [x] 1.2 Texts 28 to 55 in `Options.lua`, `PriceRow.lua` and `Signs.lua`, with the lines that quote them in `tests/`, and the list in `tests/own_frames.lua` with its comment: seven lines in place of ten (decision 4). Verify `tests/options_test.lua`, `row_test.lua`, `highlight_test.lua` and `signs_test.lua` pass
- [x] 1.3 Verify that no old text of `texts.md` is left in any `.lua` file, tests included, that the diff of the addon's files changes nothing but texts, and that all checks pass

## 2. The docs of the project

- [x] 2.1 `.claude/skills/wow-addon-design/SKILL.md`, "Prices from another addon": pointing at "Auction" says what the price is, that the cut of the auction house is not taken off, and where it comes from, in place of "that it is no promise". `references/ui-templates.md` there: "This Character's Trackers". Verify neither quotes an old text any more
- [x] 2.2 `.claude/skills/wow-addon-development/references/in-game-test.md`: line 34 with text 13, line 54 with text 3. Verify a search for the old texts finds nothing in `.claude/`
- [ ] 2.3 "Ten" becomes "seven" for the lines that may name TradeSkillMaster: in CLAUDE.md at `tests/own_frames.lua`, and in `.claude/skills/wow-addon-coding/SKILL.md` under "Tests", where the list is then also from `texts.md` of this change. Verify the number is that of the list. The word in CLAUDE.md is still open, because it is left to the owner. So is "about 18,500 cases" there at `tests/window_spacing_test.lua`: there are about 18,800 now
- [x] 2.4 `openspec/open-points.md`. Verify each part is there:
  - Under "What comes next" a point 12 for this change: ordered on 2026-12-28, what it is in two sentences, that groups 1 and 2 are built, and that group 3 waits for a release
  - Below it, as found by the audit and not part of this change: `ns.toEntry` (`Earnings.lua:437-440`) goes only by the vendor price. If nothing that was looted has one, Reset throws the session and its loot list away with "Not saved: nothing was counted.", even while "Auction" shows gold. Found by reading, tried by nobody
  - Under "Defaults the owner has not confirmed" a line for the 12 assumptions of this change, with 1 to 8 as what a player no longer reads
  - Under "Archiving": this change is the nineteenth and last, with the table of older checks and the replaced decisions from the proposal

## 3. Looks in the game

After the release. Each is a look at length and wrapping, in English and at your usual Text Size.

- [ ] 3.1 **Owner:** log out with a paused gold session and its tracker closed, and log in: after about three seconds the chat says "Baggregate: Your gold session is paused. Type /baggregate tracker to open it." The command opens the tracker
- [ ] 3.2 **Owner:** on both options pages point at every row. Does each tooltip read well and fit on the screen? The longest are "Auction prices", "Item signs" and "Size"
- [ ] 3.3 **Owner:** on the page Baggregate click Reset Position and then Defaults, on the page Price Row Defaults, each time with Cancel: each question fits into its box
- [ ] 3.4 **Owner:** open the loot list from the gold tracker: its title is "Session Loot". Close it and press Reset after more than a minute with loot. In the gold history point at the session: the last line says "<Click to show loot>"
- [ ] 3.5 **Owner, if one of your histories is empty:** open it. Both sentences stand in the middle, one above the other, and neither is cut off
- [ ] 3.6 **Owner, with auction prices on:** set the game's Text Scale to its largest step, close all bags, open the price row with `/baggregate` and point at its middle: does the tooltip "Drag to move" cover the row? It should hang above or below it

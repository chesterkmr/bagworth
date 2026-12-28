"Decision" is one in [design.md](design.md). Names in quotes are requirements or scenarios of the specs. "All checks" are `luacheck .` and every test in `tests/`. `XP.lua`, `XPHistory.lua` and everything that is counted stay as they are.

| Group | Needs |
|---|---|
| 1 The rule and the window | nothing |
| 2 The docs of the project | 1 |
| 3 Looks in the game | 2 and a release |

## 1. The rule and the window

- [ ] 1.1 The tests first, before any file of the addon changes. Verify that each case of the new rule fails, and report with what. Those marked "as before" pass before and after:
  - `tests/earnings_test.lua`: only items that no vendor buys, with and without second prices; the only item still waiting, with and without a line; 1 copper in more than an hour; 4 copper in items in 8 hours. Each gives an entry with its amount, `isIncomplete` only while something waits. As before: no loot, `isIncomplete` without a line, less than a minute with each kind of loot, and "Damaged list and only loot that no vendor buys"
  - There too, as before, over many amounts and lengths and with the old condition written out in the test: whatever it saved is saved with the same fields and values as before
  - `tests/tracker_test.lua`: "What Reset tells" with these cases, without auction prices, with them and while they fail: the same row each time
  - `tests/history_test.lua`, with the `math` of decision 6: a history with only such sessions, and one with a usual session beside them. Rows, number on top, bars, tooltip, question and deleting, with each Text Size
  - `tests/loot_test.lua`: such a session is played, saved and clicked in the history: its lines, "0c" on top, "Incomplete" and "--" at an item whose price was missing, both columns with auction prices. It counts for the 20 lists
  - `tests/window_spacing_test.lua`: a history with only such sessions, long names and a dungeon among them
- [ ] 1.2 `Earnings.lua`: `ns.toEntry` with its comment (decisions 1 and 2). Verify `tests/earnings_test.lua` passes, and its long random session without a change
- [ ] 1.3 `Tracker.lua` without `TOO_LITTLE`, and the comment in `UI.lua` (decision 3). Verify `tests/tracker_test.lua` passes with only the lines changed that "Tests that expect the old rule" names, and `tests/xp_test.lua` without a change
- [ ] 1.4 `History.lua` and `HistoryWindow.lua` (decisions 4 and 5). Verify `tests/history_test.lua`, `loot_test.lua` and `window_spacing_test.lua` pass, and `tests/xp_history_test.lua` without a change
- [ ] 1.5 Verify that "under 1 copper per hour" is left in no `.lua` file, and that all checks pass

## 2. The docs of the project

- [ ] 2.1 `openspec/open-points.md`. Verify each part is there:
  - Point 12: its finding about `ns.toEntry` is solved by this change
  - A point 13 for this change: ordered on 2026-12-28 with "Fix it first", what it is in two sentences, that groups 1 and 2 are built, and that group 3 waits for a release
  - Under "Defaults the owner has not confirmed" a line for the 12 assumptions, with 1 to 7 as what the player loses or is not told
  - Under "Archiving": this change is the twentieth and last, with the replaced decisions and the older check from the proposal
- [ ] 2.2 `.claude/skills/wow-addon-coding/SKILL.md`, at "A sum never comes from the lines": one thing does depend on them, whether Reset saves a session with nothing but items that no vendor buys. And that a rate in the gold history can be 0. Verify no other skill states the old rule

## 3. Looks in the game

After the release, with `/console scriptErrors 1`.

- [ ] 3.1 **Owner:** press Start, loot for more than a minute only items whose tooltip says "No sell price", such as quest items or what you get from disenchanting, and press Reset: "Saved to the history." Its row in the history says 0 with the copper coin, and a click shows its loot
- [ ] 3.2 **Owner, with TradeSkillMaster:** the same with an item that has an auction price. Point at the row: the tooltip has "Auction Value per Hour" with an amount
- [ ] 3.3 **Owner, with an empty history if you have one:** such a session as the only one. It stands on top with 0 and has a short bar, and no error comes

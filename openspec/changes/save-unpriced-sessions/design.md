## Context

See `proposal.md` for the reasons. `ns.toEntry` in `Earnings.lua` decides at Reset, after `Tracker.lua` has counted every item whose price is there by then. Nothing new of the game is used, so there is no API to confirm: `GetMoneyString(0, true)` writes "0" with the copper coin in `ns.setAmount` already.

All of this was tried in a throwaway copy of commit 6a9af9e on 2026-12-28.

## Decisions

**1. A session is saved from its first minute on if one of four holds:** `coins + items` is above 0, `session.lines` has a line, something is in `session.waiting`, or `session.isUnlisted` is set. Otherwise the reason is `"nothing"`. The first minute is asked first, as today, and everything below that stays, so an entry that was saved before is the same field by field. The sum is asked besides the lines because an older version counts without lines, and `waiting` because its items can wait without one. `isUnlisted` is for such an item once it is counted at 0: it waits no longer and never gets a line. `ns.reopenLines` sets that mark only where an older version has counted an amount above 0, or where something waits without a line, so a session without loot never has it. `isIncomplete` alone is no loot.
*Rejected:* a new saved field for "something was looted". It would help only with a damaged list, and older versions would not write it. Also `secondMore` and `secondMissed`: both depend on TradeSkillMaster.

**2. No amount comes from the lines, as before.** Only whether there is one is asked, or the mark that one is missing. It is the one thing that depends on the list, and `loot-list` says so.

**3. The gold tracker loses `TOO_LITTLE`** and its place among the texts that `layOut` measures. `XP.lua` keeps its own, and `ns.AFTER_RESET` does not change. In `UI.lua` only the comment there does.

**4. `splitRate` in `History.lua` writes 0 as "0" with the copper coin,** in the column of the smaller coin. `ns.coinText(0)` is empty, so both columns of the row would be. That column has room for "88" with a coin anyway.

**5. `drawRow` in `HistoryWindow.lua` takes 0 as the share while `bestRate` is 0,** and `MIN_SHARE` then gives the bar its least width. 0 / 0 is no number, and what the client does with one in `SetValue` is not known. `findBest` stays: 0 counts as a rate there, and of equal ones the first is the best.

**6. A test has to look for the division itself.** `math.max(0 / 0, 0.03)` is 0.03 in LuaJIT. In plain Lua 5.1 it stays no number, because there a value only wins if it is larger (`lmathlib.c`, `math_max`), and the game very likely does the same (not tried). So with the plain function the bar looks right in a test before the fix. `tests/history_test.lua` hands the addon a `math` whose `max` stops the test at a value that is not equal to itself.

## Every place that a rate or a sum of 0 reaches

| Place | With 0 |
|---|---|
| `HistoryWindow.lua:519`, the bar | Divides by it. Decision 5 |
| `History.lua:12-16`, `splitRate`, for the row and its width | Writes nothing. Decision 4 |
| `Earnings.lua:440`, `ns.toEntry` | Takes it for "nothing" or "tooLittle". Decision 1 |
| `Earnings.lua:501-514`, `findBest` and `ns.getBest` | Right: only nil is left out |
| `HistoryWindow.lua:295, 574`, the number on top | Right: "0c". Only nil is "--" |
| `HistoryWindow.lua:383`, the question before deleting | Right: "0c per hour" |
| `HistoryWindow.lua:517`, the color of the bar | Right: the gold of the best |
| `History.lua:37-39`, the tooltip, and `ns.getSecondSum` | Right: a `copper` of 0 is there, and the second value goes on top |
| `LootWindow.lua`, `drawSums` and `drawValues` | Right: "0c" on top, "No sell price" or "--" at the item |
| `Tracker.lua`, number, notes and minimap entry | Right: as in every session before its first loot |
| `Summary.lua:19`, `ns.getShares` | Right: divides only for a value above 0 |
| The login | Reads nothing of an entry. `UI.lua:1388` only creates the list |
| `XPHistory.lua`, `ns.getBestXP`, `ns.getMinutesToLevel` | Not reached: an XP entry has 1 XP per hour or more |

## Tests that expect the old rule

| File | Lines | Now |
|---|---|---|
| `tests/earnings_test.lua` | 261, 262, 263-267, 282 | Entries with their amounts, no longer a reason. 260 and 1038-1041 stay |
| `tests/tracker_test.lua` | 29, 3890, 3892, 4164 | Saved. The text goes |
| `tests/tracker_test.lua` | 15, 1419 | 324 instead of 350: with the letters of this test the old text decided the width at 200% |
| `tests/tracker_test.lua` | 1475 | The places at 200% for a window that is 26 narrower |
| `tests/tracker_test.lua` | 1495 | The word "Paused" that just fits has 10 letters, and the width is 32 + 324 |

## Risks

- A test that passes before the fix proves nothing → task 1.1 comes first and reports how each one fails.
- More entries take part in the limit of 20 lists → the limit itself does not change, and `tests/loot_test.lua` plays it with such a session.

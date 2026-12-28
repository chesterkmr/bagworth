## Why

Reset throws away gold sessions that have loot. Whether a session is saved goes only by the vendor price, so whoever loots nothing but items that no vendor buys, for example quest items, reads "Not saved: nothing was counted." and loses the session with its loot list, even while "Auction" shows gold. The same happens if the only item still waits for its price, and with a few copper in many hours. The audit of the texts found it, and it was confirmed on 2026-12-28 by playing the real files outside the game. The owner on that day, asked whether it should be fixed before the release: "Fix it first".

## What Changes

- **Reset saves every gold session of at least one minute in which something was looted:** coins, an item, also one that no vendor buys, or an item whose price is still missing. What it is worth does not matter.
- **Such a session stands in the history like any other,** with 0 copper per hour, its loot list, "Incomplete" if a price was missing, and its auction value in the tooltip. Today its row would show no amount at all, and a history with nothing else would divide by 0. Both are fixed with it.
- **"Not saved: under 1 copper per hour." goes away** in the gold tracker, because no session gets there any more.

Not part of this change:
- The XP tracker. It has no list that would be lost, and it stays as it is in every respect.
- Any other text, amount or setting, and any new saved field.
- Bringing back sessions that are gone.
- README.md and CHANGELOG.md. The writer sees to them afterwards.

**Builds on** `plain-texts` and everything before it, all built, none archived.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `session-history`: which sessions are saved, what Reset tells, 0 copper in a row, and the bars while the best session has 0 copper
- `loot-list`: the one thing that is known only from the list, whether an item was looted that no vendor buys

`tracker-tsm` stays: whether a session is saved is still the same with auction prices, without them and whatever TradeSkillMaster answers. No text of `plain-texts` changes.

## Order of archiving

The order in the proposal of `plain-texts` stays, and **this change comes after it, as the twentieth and last.** It replaces five older requirements in their newest wording. All twenty were archived in this order in a throwaway copy on 2026-12-28, and the result is valid in strict mode.

**Older decisions that this change replaces:**

| Change | Decided there | Now |
|---|---|---|
| `keep-session-history` | The third reason, "Not saved: under 1 copper per hour.", which the owner approved on 2026-12-23, and number 7 of its assumptions about it | The gold tracker has two reasons. Such a session is saved |
| `keep-session-history` | Number 5 of its assumptions: a session whose only item still waits for its price is not saved | It is saved, as "Incomplete" |
| `keep-session-history` | `design.md`: the best rate is never 0, so the bars can be divided by it | It can be 0 |
| `extend-gold-tracker` | What Reset saves never depends on the list | It does in one case, see `loot-list` |

**Older checks, if they are done with a version that holds this change:** none becomes void. 9.1 of `keep-session-history` speaks of a fourth text that needs hours with almost no loot. The gold tracker no longer has it.

## Impact

- `Earnings.lua`, `Tracker.lua`, `History.lua` and `HistoryWindow.lua`, and one comment in `UI.lua`. No new file, so `/reload` is enough after the update.
- `tests/earnings_test.lua`, `tracker_test.lua`, `history_test.lua`, `loot_test.lua` and `window_spacing_test.lua`.
- `openspec/open-points.md` and one line in the skill `wow-addon-coding`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later.

**What the player loses or is not told**

1. **Sessions that are gone stay gone,** and nothing in the game says that this has changed.
2. **The history gets sessions with 0 copper per hour,** for example after a minute in which only quest items were looted. Each takes a row and one of the 20 places for loot lists, so an older session can lose its list sooner. It can be deleted like any other.
3. **Nothing says why such a session has 0 copper.** Its loot list has "No sell price" at every item.
4. **Loot that could not be counted at all still saves nothing:** hidden messages, and in Korean every item. Reset then says "Not saved: nothing was counted.", as today.
5. **What v0.0.14-alpha or an older version has counted leaves no trace if no vendor buys it.** A session that was paused in between and has nothing else is still lost at Reset. The same goes for one whose saved list was damaged. An item that such a version left waiting for its price is known, and saves the session.
6. **"Sessions under a minute or with nothing counted aren't saved."** stays at Reset and in the history, because both trackers share it. An item that no vendor buys now counts as something there.
7. **Back in v0.0.16-alpha or older** such a session is still in the history, but its row has no amount, and if the history has nothing else, its bar gets a value that is no number. Whether the game reports an error for that is not known.

**How it works**

8. A price that was missing at Reset is never filled in later. The item keeps "--" in the list, as today.
9. If all sessions have 0 copper per hour, the one started last stands on top as the best, and all bars are the shortest there is, in the gold of the best.
10. An auction price never decides whether a session is saved or which one is the best.
11. The XP tracker still throws away a session with less than 1 XP per hour and says so.
12. No mockup, because nothing new is drawn. **The gold tracker can get narrower where the small letters are high,** as in Chinese, because the text that goes was its longest note: without auction prices about 280 instead of 305 at 100%, and 523 instead of 577 at 200%. In English, German and Russian it keeps its size at every text size. Worked out with the letters of our test, not seen in the game.

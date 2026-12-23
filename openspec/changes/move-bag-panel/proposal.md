## Why

The bag panel stands left of the bags, or above them, and the player has no say in it. Whoever wants to see what is on the left has to close the panel. This change lets the player choose the side by dragging.

It replaces the owner's first decision that the panel cannot be dragged.

## What Changes

- The player can drag the bag panel to another side of the bags: left, above, right or below. A blue place shows where it will land, and it always snaps there.
- When the chosen side has no room, for example with the bank open, the panel steps aside and comes back later. The tooltip of its title says why.
- Right-clicking the title puts it back on the left. All characters share the choice.
- When no bag window of the game is open, because another addon replaces them or the bags are closed, the panel can be dragged anywhere and opens there next time. Right-clicking the title puts it back in the middle.
- The history never opens over the bag panel or a bag any more while the other side of the gold tracker is free. That was an older bug, seen only with bags that another addon had moved.
- **With the game's own bags, nothing changes for a player who never drags,** apart from the cursor and the tooltip at the title. If another addon has moved the bags, point 9 and assumption 1 below say what can change.

Not part of this change:
- An option, a lock, or a command for the side.
- A distance from the bags that the player can set, or a place that depends on the character, on the bank, or on combined and separate bags.
- Moving the panel while another addon drags the open bags. It stands right again at the next opening or change of the bags.
- Moving our other windows out of the way while they are open. They go past the panel when they open.

**Builds on `show-bag-value` and on group 8 of `keep-session-history`,** which brings a helper for tooltips and changes the same file. That group is committed and v0.0.4-alpha is tagged, so this change can be built now.

## Capabilities

### New Capabilities

None.

### Modified Capabilities
- `bag-value`: the panel can be dragged, stands at one of four sides, and keeps its place without bag windows
- `session-history`: the history goes to the other side of the gold tracker before it lies over the bag panel or a bag

## Order of archiving

`bag-value` does not exist in `openspec/specs/` yet. It comes from `show-bag-value`, so that change is archived first. It stays as it was approved, with "SHALL NOT be draggable" in it, and the newer rule replaces that one.

`session-history` comes from `keep-session-history` and is changed by `track-xp`. This change takes over the wording of `track-xp`, so it is archived **after all five other changes,** as the last one.

## Impact

- `UI.lua` and its tests. No new file, and no change to the counting or to what the trackers and the history show. Only the place where the history opens changes in one case.
- `BaggregateDB` gets two more fields. Everything saved so far stays as it is.
- README.md, CHANGELOG.md and three skills say today that the panel cannot be dragged, or only name two sides.
- CLAUDE.md needs no change: its lines about `UI.lua` and `tests/panel_test.lua` still hold.

## Release

The notes of group 8 of `keep-session-history` went out alone as v0.0.4-alpha. This change follows as v0.0.5-alpha, when the owner asks for it.

## Decided by the owner on 2026-12-23

**The design,** in these words, together with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md).

1. "You can grab the panel anywhere except its three buttons. Only the title hints at it, with a move cursor and "Drag to another side of your bags"."
2. "A blue place shows where it will land. It always snaps to the nearest side with room and can't be left loose on the screen."
3. "With the game's own bags only left and above have room. Right and below work only if another addon moved the bags."
4. "If your side has no room, for example with the bank open, the panel steps aside and comes back later. Only the title's tooltip says why."
5. "Right-clicking the title puts it back on the left. All your characters share the choice."
6. "Below the bags the panel is always as tall as six rows, so it can have empty space."
7. "With 200% text and the bank open on a small screen no side has room, so it covers the top of your bags, as it does today."
8. With a bag addon that replaces the game's bags: "Yes, anywhere": "Works like the gold tracker: drag it, and it opens there next time. Right-clicking the title puts it back in the middle."

**The plan,** approved later on the same day with "Yes, build it" to these points, in these words:

9. "If another addon moved your bags and you never drag the panel, it may stand somewhere else after the update: right or below if there is room, instead of covering the bags. With the game's own bags nothing changes."
10. "If one of our other windows is where the panel lands, the panel covers it until you drag one of the two. Open windows never move by themselves, as today."
11. "With the panel above the bags on a low screen, a fifth or sixth color can push it over the top edge of the bags until you open them again, as today."
12. "There is one saved place for when none of the game's bags are open, both with a bag addon and with closed bags. It is kept if you remove that addon."
13. "If the bags close while you are dragging, your side stays as it was."
14. The panel has only stepped aside, and is dropped right there: "Left stays my side": "When the bank closes, the panel goes back to the left. Your drop is not remembered and nothing says so. To choose above for good, drag it there while left has room."

## Assumptions to confirm

Not asked. The plan is built on them, and each is easy to change later.

1. **Above bags in the left half of the screen, the panel lines up with their left edge** instead of their right one, as in the approved design. The half is measured without the game's right action bars. The same goes for below. This is possible only if another addon has moved the bags, and then it can shift the panel of a player who never drags.
2. **An amount can still make the panel step aside.** A new row never changes the side. An amount that makes the panel too wide for its side does, as today, because it would cover the bags or the bank otherwise.
3. **Closed in the middle of a drag without bag windows,** the panel keeps the place to which it was carried, as the gold tracker does.
4. **A saved side that the addon does not know,** for example from a later version, counts as left. There is no message, and the next drag to another side replaces it.
5. **The saved place without bags and the side beside the bags do not influence each other.** Right-clicking the title resets only the one that applies at that moment.
6. **Where a new row pushes the panel against the top of the screen, its buttons move down with it.** That goes for point 11 and for a panel that was dragged close to the top without bag windows.
7. **The panel never lands on the game's right action bars when it goes right of the bags.** Where it would cover them, right counts as full. This matters only if another addon moved the bags. With the game's own bags it keeps point 3 true for players with wide action bars.

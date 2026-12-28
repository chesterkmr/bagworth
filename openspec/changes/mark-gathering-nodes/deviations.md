# What was built differently from the plan

Written by `coder`, group by group. `planner` works it into the plan before the review and then removes this file. "Sheet" is [build-sheet.md](build-sheet.md), "decision" is one in [design.md](design.md), "assumption" is one in [proposal.md](proposal.md).

## Group 2

1. **Decision 1, "no handler gets further than its first line" while the switch is off.** 5 seconds after each login the addon reads `SoftTargetInteractRange` once, also with the switch off. Without that, a crash in the session in which the switch was turned on (decision 14, last row) would never be noticed. It writes only if our mark is in the range or if values of the player are still saved.
2. **Decision 6, "5 seconds after `PLAYER_ENTERING_WORLD`".** They count from `PLAYER_LOGIN`. Both were recorded in the same frame, and `PLAYER_LOGIN` does not come again at other loading screens.
3. **Decision 6, "its own value is forgotten".** If somebody else changes one of the borrowed settings, the new value is saved as the player's own. It is not put back over the new one either, and no value is missing after a crash.
4. **Decision 7 and the sheet, "Parts in the world": "below its `UnitFrame`", strata `BACKGROUND`.** The `UnitFrame` is on the level of the plate itself, and the game's icon one above it. So the full beam keeps to the level and the strata of the plate, with `SetUsingParentLevel`. It lies below the icon and below every window.
5. **Decision 2, professions.** Besides 182 and 186 the numbers 2944 and 2946 count, which this client has below them.
6. **Decision 7, events.** `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`, `PLAYER_CONTROL_GAINED` and `SKILL_LINES_CHANGED` are heard too, while the switch is on. The scenarios about death, flights and professions need them. They are missing in the table of decision 17.

## Before group 3: what the player changes while the addon is off

7. **Decision 14, "Is it ours, leave it".** That took a choice of the player for ours, if the addon was disabled or removed for a while: whoever turned the Interact Key on in that time lost it again at the next logout. Now `ownInteract` has a field `isBack`, true once nothing of ours was left. At a login:

   | `isBack` | Range is 20.25 | What the settings are |
   |---|---|---|
   | yes | no | All are the player's, also those that are the same as ours |
   | yes | yes | The session after that logout crashed. What is ours goes back, as before |
   | no | either | A logout in a fight has left something. What is ours goes back, as before |

   **New limits, for assumptions 1 to 3:**
   - With an own range above 20.25 our mark is never there. After a crash in a later session the present values then count as the player's, so the Interact Key stays on. Before, it went back. After a logout in a fight it still does.
   - The player changes a setting while the addon is off, and the very next session with the addon crashes: then the values from before that change come back, because only a logout saves the new ones.

## Group 3

8. **Decision 16 and the sheet, "Defaults".** The question ends with "The beam is turned off." and not with "Both beams are turned off.", because there is only one switch so far. Group 6 needs the full text of the sheet.
9. **Sheet, "The page Gathering", the game's icon on the full beam.** The sheet does not name it. It is `Cursor_GatherHerbs_32`, 24 times 0.7 large and 57 times 0.7 above the foot, so that everything on the beam has 0.7 of its size. In the mockup it is 24 large and stands 6 higher.
10. **Sheet, "end 336".** With one switch the last row ends at 301. The second one fits at 310, and nothing has to move for it. The right half of the preview is empty until then.
11. **Sheet, texts in the preview.** It gives only their left edges. Their middles are at 62, 80 and 94 of the box, and at 134 for the line about the rays, taken from the mockup.
12. **Decision 16, `ns.getFarBeamState()`.** The first switch has the same: `ns.getNearBeamState()` returns "noSkill", "on", "keyOff" or nothing, the first that applies.

## Group 4

13. **Decision 3, "and so do `UNIT_SPELLCAST_INTERRUPTED` and `UNIT_SPELLCAST_FAILED`".** Only if they are about the same cast. `UNIT_SPELLCAST_FAILED` was recorded for casts that the game refuses at once, each with a name of its own. So a second click on the same herb would very likely have lost the place.
14. **Decision 3, "Then the note is cleared".** It stays in two cases, for the rest of the 10 seconds:
    - The loot is that of a creature. Its second `LOOT_READY` can come after the player has begun with a herb.
    - The loot has no source at all. Nobody has recorded what the first `LOOT_READY` of a herb knows, and the second may bring the number.
15. **Decision 17, "Not for the player".** By the docs the game also hides a spell of the player if it is flagged. So its number is asked for with `issecretvalue`. The events are heard for the player only, because those of others are hidden.
16. **Decision 5, "joins one of the same kind and name within 10 yards: it takes the new spot and number".**
    - All of them within 10 yards are joined, because the new spot can lie between two old ones.
    - A number that is known is not lost if the game hides it the next time.
    - The same number counts like the same name. Otherwise a place would never lose its old name after a change of language, as assumption 22 says, but get a second one beside it. **New limit for assumption 22:** pools have no number, so there the old name stays, and the new one is a second place.
17. **Decision 4, "No line in the water".** After 32 seconds a line counts as gone, also without `UNIT_SPELLCAST_CHANNEL_STOP`, such as at a loading screen.
18. **"With both switches off the addon asks the game nothing new until something is gathered."** Decision 4 needs one question: at each thing under the mouse the addon asks what the character has in the main hand. Without a fishing pole that is all.
19. **Decision 5, for group 5:** `ns.openPlaces` returns the list to search, with the parts of each text. It is there from the login on, also with both switches off. With 5,000 places it takes about 2 MB of memory, calculated and not measured.

**New limit, for assumption 6:** the bobber of another player counts as an object like any other. If the mouse comes to one after the pool and before the line is out, the place is saved as "Fishing Bobber".

## Still missing, by plan

- If the cursor says nothing, a vein has no full beam after its first hit, but from the next nameplate on.
- Task 5.3: `ns.isNearBeamShown()`, and the call of `ns.drawFarBeam()`.
- Sheet, "What we borrow", and assumption 21: while the interface for gamepads is on, the note still says "The game's Interact Key is on too.", although nothing is borrowed.
- If a node already has its nameplate when the switch is turned on, the beam comes with the next node.

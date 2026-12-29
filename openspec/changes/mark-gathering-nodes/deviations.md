# What the fixes after the review changed

Written by `coder` on 2026-12-29. `planner` works the first two parts into the plan and `writer` decides about the last one. Then this file goes. "Decision" is one in [design.md](design.md), "assumption" is one in [proposal.md](proposal.md). [build-sheet.md](build-sheet.md), [mockup.html](mockup.html) and task 12.2 are up to date already.

## Decisions and assumptions

1. **Decision 3, "Any other spell clears the note ... the second one also comes for a click that the game refuses".** A cast that the game refuses because another one is in progress has `UNIT_SPELLCAST_SENT` like every other, and in the same moment `UNIT_SPELLCAST_FAILED_QUIET` (recorded). So `Nodes.lua` keeps the casts since the last herb or vein of 10 seconds. The newest counts. One that fails is taken out, and the one before goes on.
2. **Decision 5, "at most 5,000".** A saved list that is longer is cut at the login, and the oldest places go.
3. **Decision 6, and decision 19, "Without a text".** With the interface for gamepads both switches have a note, on or off: "Doesn't work with the interface for gamepads." The key and the command say "Baggregate: The radar doesn't work with the interface for gamepads." After an error of ours the note is "Stopped after an error. Type /reload to try again." and the line "Baggregate: The radar had an error. Type /reload to try again." If another addon moves or resizes the minimap at once when the radar takes it, only `/reload` helps, so that has words of its own right before those for an addon that has the minimap: the note "Another addon keeps the minimap. Type /reload to try again." and the line "Baggregate: Another addon keeps the minimap. Type /reload to try again." `ns.readMap()` says "denied" then. Of the notes, the gray one comes first, then the error, then the gamepad. Of the lines, the error comes first, because after it the other facts can be old, then the profession, then the gamepad. So assumption 8, "Only the game's own window for errors shows it", is void, and assumption 9 loses the interface for gamepads. **Assumption 34 is void in its second half:** no beam comes with that interface, also not on a node that the game picks by itself. `mayShow` in `NearBeam.lua` asks for it.
4. **Decision 7, flights.** The beam also goes at `PLAYER_CONTROL_LOST`, without asking `UnitOnTaxi`, and comes back at `PLAYER_CONTROL_GAINED`.
5. **Decision 10, `ShouldUseHybridMinimap()`.** Asked at each look too. The map then goes home.
6. **Decision 11, step 2, and decision 14, "Crash".** `rotateMinimap` counts for the account, so the player's value is now `BaggregateDB.ownRotation`. `BaggregateCharacterDB.ownMap` has only both zooms. After a logout in a fight the next character gives the setting back. At `PLAYER_LOGOUT` the value is dropped if the map no longer turns, also if another addon has the minimap then and not everything else is back.
7. **Decision 11, step 3, and the table "Where this leaves the build sheet", "All direct children".** Everything on the map loses the mouse, at any depth and at each look: other addons give it back to pins that they take out of a list of their own. A frame that raises an error twice is left alone, as before. **What another addon takes off the map meanwhile,** such as a sign that goes to the world map, has its mouse back at the next look, and is then no matter of ours. In a fight it waits if it is protected.
8. **Decision 14, "Crash", and assumption 6.** `BaggregateCharacterDB.hadRadar` is true once the radar was open with a character, and never goes. The areas of quests come back 5 seconds after the login if it is there, also with the switch off. What stays of assumption 6: a crash in the very first session with the radar on that character, if the switch is off at the next login. And the zoom, as before.
9. **Decision 14, "Edit Mode".** `Radar.lua` hears its two events only while the switch is on.

**New limits,** all accepted:

- With the interface for gamepads the four settings of the beam can stay ours. It takes somebody who turns the beam on, then that interface, and then the beam off there. They go back once the addon runs without that interface.
- Two herbs clicked within a quarter of a second: only one place is saved, with the name of the second and the number of the first, until one of them is gathered again.
- The dial for day and night stays alone in the corner while the radar is open.
- If the game has refused the setting for turning in a fight, the player logs out in that fight, and the next character has a turning minimap in a layout of its own in Edit Mode, that one does not turn until its next login.

## Specs

10. **`gathering-places`:** gathering goes on to count if the player presses another key or clicks another herb meanwhile, and the game refuses it. A list that is too long is cut.
11. **`gathering-beams`:** the beam goes at the start of a flight, also beside the node. With the interface for gamepads there is none, whatever the game picks.
12. **`gathering-radar`, "The minimap always comes back", scenario "Crash":** the areas of quests also come back if the radar was turned off after the crash, by whichever character. New: after a logout in a fight the minimap of the next character turns only if the player had it so. "An error of the addon": the chat says so at the key and the command. "Ways to turn the radar on and off": the order of the reasons begins with an error of ours, no profession, and the interface for gamepads, and an addon that does not let go comes right before one that has the minimap. Scenario "The other one does not let go": page and chat say that `/reload` helps.
13. **`gathering-radar`, "The radar around the character":** what other addons hang on the minimap takes no mouse for longer than a second, also what they show later. What they take off it meanwhile can be used elsewhere a second later.
14. **`options-page`, "Notes beside the switches":** the notes of 3 and their order. Scenario "Interface for gamepads": the note says that it doesn't work there.

## README.md and CHANGELOG.md

15. New for players: neither the beam nor the radar works with the game's interface for gamepads, and the page says so.
16. After an error the page and the chat say that the radar has stopped, and that `/reload` starts it again. They say the same if another addon does not let go of the minimap.
17. The page Gathering calls the beam "The light beam" and no longer "Full: it's here". Both tooltips say more: for all your characters **with Herbalism or Mining**, point at a school **with your fishing pole in hand**, and that the coordinates and the group finder's eye go with the minimap.
18. Everything else that was fixed was never released, so nobody has to be told.

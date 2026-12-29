# What was built differently from the plan

Written by `coder`, group by group. `planner` works it into the plan before the review and then removes this file. "Sheet" is [build-sheet.md](build-sheet.md), "decision" is one in [design.md](design.md), "assumption" is one in [proposal.md](proposal.md).

## Group 6

1. **Sheet, "Chat".** In the 2 seconds after a fight the radar cannot open either. The key then also says "Baggregate: The radar opens after the fight."
2. **Decision 18, "kind of the zone".** If the game does not tell the zone, the radar stays closed, as beam and places do. The key then gives the line about towns, dungeons and battlegrounds, although that may not be the reason.
3. **Decision 19, "For death, Edit Mode, the interface for gamepads and an error of ours ... both say nothing".** The same for a loading screen and the 3 seconds after it. The page then shows the number of places.

## Group 7

4. **Decision 10, "by its anchor alone".** The size counts too. FarmMode Forever puts the map at the same point as we do. By the anchor alone we would pull its map home each second for the rest of the session. A map at our point with another size is `foreign`, unless something of ours is still missing and the map is invisible or has its own size.
5. **Decision 10, `foreign`.** A map that another addon moves or resizes again at once, when the radar takes it, goes back and counts as `foreign` until the next login or `/reload`. Otherwise the radar would try each second, and the map would flash.
6. **Decision 11, steps 1 and 5.** The zoom is read with `GetZoom()`, that of the other kind when the character goes in or out, and not from the two settings: nobody has recorded that these follow at once. `ClearAllPoints` is not called when the map is taken: the same point takes the place of the one before, so the map is never without a place. It is only called if another addon has put it elsewhere at once.
7. **Decision 12, step 3, "In any case: ... coordinates, eye, children".** Not while the map is stuck in the middle in a fight. They hang on it, so they would be in the middle of the screen too, with their mouse.
8. **Decision 12, `foreign`.** The other addon may also have saved zoom, `rotateMinimap`, the filter and the mouse of a child as we had them. So once the map is home, all of it is looked at once more. And the looks of each second go on until the next login or `/reload`, also after everything is back, because such an addon can put the map into the middle much later.
9. **Decision 13.** In a fight `rotateMinimap` is only written if the button with the name of the zone, the container and the backdrop are not protected, because the game changes these inside our call. No protected call is made on a protected frame at all, or the game would tell the player about it.
10. **Decisions 13 and 14, who listens.** `RadarMap.lua` hears the start and the end of a fight, a loading screen, the logout and Edit Mode by itself while something is taken or missing, and looks each second. So the map comes home even if `Radar.lua` has an error. It also gives a map back that becomes protected outside a fight.
11. **Decision 15, "The filter for quest areas is not in it".** It is: the menu's list has every filter, and the menu writes it anew after each change. That happens in the game's own path one frame later, and no call in it is marked as protected. Sources are in `forever-api.md`, "The minimap".

**New limit, for assumption 7:** if the event about a fight comes after the lockdown and the button with the name of the zone is protected, the small map goes on turning until the fight is over.

**Accepted:** the character counts as inside up to 0.1 seconds before the map changes. If the radar opens or closes in exactly that moment, a zoom can end up on the wrong side of the door.

## Group 8

12. **Decision 18, "What is tracked is read only at `MINIMAP_UPDATE_TRACKING` and after the login".** Also after every other loading screen, and when the switch is turned on, because nothing is heard while it is off. The professions are asked for at each look, so they need no event.
13. **Decision 18, the ticker "while ... something is still owed".** `Radar.lua` looks each second only while its switch is on. What is still owed `RadarMap.lua` gives back with looks of its own (10).
14. **Decision 14, "Every handler".** The end of a loading screen does not go through the `pcall`. It is the one event that is heard while the switch is off, and it only notes the time.

**Limit:** if another addon takes the minimap while the radar is open, our rings stay for up to a second, until the next look.

## Group 9

15. **Sheet, "41 places remembered."** For a single place the note is "1 place remembered."
16. **Sheet, "Our parts of the radar fade in".** All but the button in the corner, which is there at once.

**Limit:** if the player hides the minimap with the game's own key, the note beside the switch says that another addon is using it. The addon cannot tell the two apart.

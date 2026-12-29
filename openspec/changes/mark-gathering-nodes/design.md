## Context

See [proposal.md](proposal.md) for the reason. **How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** Where this plan leaves the sheet, the table "Where this leaves the build sheet" says so. What is known of this client, with sources and marks (C, R, U, O), is in [research.md](research.md) ("research").

**State:** everything is built, and `reviewer` and `bughunter` have checked it on 2026-12-29. On the same day the owner tried v0.0.19-alpha in the game: the kind of a node could not be read, and the look of the beam did not fit. Both are changed since v0.0.20-alpha (decisions 2, 7, 8 and 20). The hollow beam was planned and never built. The radar in its place is decisions 10 to 19.

**Seen in the game by the owner, on 2026-12-29:** the page, a beam at a Copper Vein, name and number of that vein, both plain, and that the picture of the cursor cannot be read. Nothing else in here was run in the game by us. "Measured" is by the author of NodeRadar, on builds 70450 to 70888.

`Options.lua` holds about 120 of 200 locals, more than any other file.

## Goals / Non-Goals

**Goals:**
- The minimap is never lost. Whatever fails, it comes back by itself, and nothing of it depends on our code still running after the next `/reload`.
- Beam, places and radar work without each other.
- With both switches off the addon asks the game nothing new until something is gathered, apart from one setting after a login (decision 6) and the item in the main hand at each thing under the mouse (decision 4). Once the radar was open, the place of the minimap is looked at each second until the next login or `/reload`, also with the switch off (decision 12).
- What decides is in files without WoW API and is tested there.

**Non-Goals:**
- Reading the dots of the game. The client hides what they are.
- Working beside another addon that keeps the minimap in a place of its own.

## Decisions

### The files

**1. Seven files, each with one question.** In the order of the TOC:

| File | What it does | Place in the TOC |
|---|---|---|
| `Nodes.lua` | The only file that asks the game about nodes, professions, the fishing pole, what is tracked, and the place and direction of the character. Hears what is gathered and saves the places | after `Zones.lua` |
| `Gathering.lua` | No WoW API: the numbers of all herbs and veins, spells, rare finds, the list of places | after `RowLayout.lua` |
| `RadarRules.lua` | No WoW API: when the radar may be open, which note and which chat line applies, which places have a ring, and where a ring stands | after `Gathering.lua` |
| `Beams.lua` | Draws the full beam and its samples for the page, and for the radar the sign of a kind and the rays around a place | after `Signs.lua` |
| `NearBeam.lua` | The first switch: the borrowed settings and the plate | after `Beams.lua` |
| `RadarMap.lua` | **The only file that touches the minimap of the game:** takes it, gives it back, and says whose it is. Draws nothing | after `NearBeam.lua` |
| `Radar.lua` | The second switch: events, our parts of the radar, the button in the corner, the key | after `RadarMap.lua` |

`Bindings.xml` is not in the TOC: the game loads a file of this name by itself. *Rejected:* the rules in `Gathering.lua`: it is about what the player gathers, and the rules know nothing of that.

### What a node is

**2. The kind comes from the number of the object.** `ns.readNode(unit)` reads it from `UnitGUID`, and `ns.getNodeKind(number)` in `Gathering.lua` says whether that is a herb or a vein: 101 herbs and 52 veins, all of build 1.60.1. The second way is what was gathered before, for a node that a later version of the game adds. **If the game hides the number, there is no beam.**
- The numbers are facts from three collections, named in the head of the file: byWulf/wow-should-i-grab, ATTWoWAddon/AllTheThings and Wuild/GatherLite. 24 of the 153 are only in GatherLite, whose own part is under MIT and the whole of it under GPL, because of a navigation that it brings along. 45 herbs, all new in this client, are only in AllTheThings. We take numbers and kinds, no text and no code.
- *Rejected after it was built:* the picture of the cursor (`SetUnitCursorTexture`). In front of a Copper Vein it returned true, and then file number and atlas of the texture were nil. *Rejected too:* names in all languages, for which no list has a clear license.
- Professions count by their number, 182 and 186, and by the two that this client has below them, 2944 and 2946. For the radar Fishing comes in: 356 and 2943. `NearBeam.lua` goes on asking for herbs and ore only.

**3. What was gathered is told by two events, in every language.** `UNIT_SPELLCAST_SENT` for "player" says the kind by its spell and the name by its target. `LOOT_READY` within 10 seconds saves the place, with the number of the object as its source.
- **The newest cast counts.** `Nodes.lua` keeps the casts since the last herb or vein, for 10 seconds. Another spell after it ends the wait for the loot, because some objects are looted without a spell. But the game also sends `UNIT_SPELLCAST_SENT` for a cast that it refuses because another one is in progress, and in the same moment `UNIT_SPELLCAST_FAILED_QUIET` (recorded). So a cast that was refused, has failed or was interrupted is taken out, and the one before goes on: a key pressed too early, or a second click, costs no place.
- Accepted: of two herbs clicked within a quarter of a second only one place is saved, with the name of the second and the number of the first, until one of them is gathered again.
- `LOOT_READY` comes twice. The cast stays if the loot is that of a creature, because that of the herb may still come, and if there is no source yet, because the second event may bring the number.
- A source that is hidden saves the place without a number.

**4. Fishing pools have only a name, and only under the mouse.** With a fishing pole in hand and no line in the water, `C_TooltipInfo.GetWorldCursor()` gives the name of what is pointed at. A catch with one of the 19 items of `ns.POOL_ITEMS` within 120 seconds and 10 yards makes it a place, where the character stands. After 32 seconds a line counts as gone, also without its event.

**5. The list of places.** `BaggregateDB.places` is a list of texts, `kind,number,continent,x,y,name`, the last gathered one at the end, at most 5,000. x and y are the yards of `UnitPosition`. `ns.addPlace` joins all of one kind within 10 yards that have the same name or the same number, takes the new spot and name, and keeps a number that is known.
- `ns.openPlaces` makes the list to search. It is there from the login on. 5,000 places take about 255 KB in the file and, calculated, about 2 MB of memory. Going over all of them takes 0.08 ms. A saved list that is longer is cut at the login, and the oldest places go.

### The full beam

**6. The borrowed settings:** `SoftTargetInteract` 3, `SoftTargetIconGameObject` 1, `SoftTargetInteractArc` 2, `SoftTargetInteractRange` 20.25, never lower than the player's own. 20.25 is our mark after a crash. `BaggregateDB.ownInteract` holds the player's own values, written before ours are set, and stays saved while the switch is on.
- Read and written from 5 seconds after `PLAYER_LOGIN` on, never in a fight, not with the interface for gamepads, not for a character without Herbalism and Mining. Once after each login the range is read also with the switch off, or a crash in the first session would never be noticed.
- `ownInteract.isBack` is true once nothing of ours was left. At a login:

| `isBack` | Range is 20.25 | What the settings are |
|---|---|---|
| yes | no | All are the player's, also those that are the same as ours |
| yes | yes | The session after that logout crashed. What is ours goes back |
| no | either | A logout in a fight has left something. What is ours goes back |

- The page says "The game's Interact Key is on too." only while the settings are borrowed: after a click in a fight not before its end.
- **With the interface for gamepads nothing is borrowed, and no beam comes,** also not on a node that the game picks there by itself. The note is "Doesn't work with the interface for gamepads.", with the switch on or off. Accepted: whoever turns the beam on, then that interface, and then the beam off there, keeps our four values until the addon runs without that interface again.
- If somebody else changes a borrowed setting, the new value is saved as the player's own. If it is the Interact Key, the switch goes off, and the page says why.
- A crash in the session in which the switch was turned on leaves no own values. The mark tells, and the game's defaults are set.

**7. The plate.** `NAME_PLATE_UNIT_ADDED` and `_REMOVED` for a unit that `UnitIsGameObject`. One frame of ours moves onto the plate, on the plate's own level and strata (`SetUsingParentLevel`), so below every window. **Never ask the plate, our frame on it or any part of that for an edge, a size or a place:** the game raises an error. The beam goes at once with its plate. Death, flights and professions are heard while the switch is on. At the start of a flight it goes at `PLAYER_CONTROL_LOST`, without asking `UnitOnTaxi`, because nobody knows whether that tells by then, and `PLAYER_CONTROL_GAINED` brings it back.
- **The layers decide what lies over the game's icon.** On the same level the first column covered it. Now the column is on `BORDER`, below the layer of the icon, and our sign on `OVERLAY`, above it. The sign is always there and larger than the icon, so the player sees one sign and not two, and `SoftTargetIconInteract` is not asked for.
- **The lower edge of the plate is not the ground.** It hangs about 10 to 15 units above a vein (screenshot). So the column goes on below it, 100 for ore and 50 for herbs. Sign, rays and name go by the upper edge of the plate. How high that is above the ground is not measured, so neither is how far the sign stands above the foot.

**8. Rare finds: a fixed list of six numbers, `ns.hasRareFind(number)`:** 176589 and 657409 Black Lotus, 175404 and 176644 Rich Thorium Vein, 177388 Ooze Covered Rich Thorium Vein, 566779 Heavy Thorium Vein. The second number of the first two is known by its name only: no collection has counted what these give. Sources and chances are in research, "Nodes with something expensive in them". On it belongs what the node is there for, or what everybody gets from about 1 of 10 nodes, if it is a part of the most expensive recipes. *Rejected:* prices from TradeSkillMaster, which not every player has, which need a second list of what each node gives, and with which the same vein would be marked on one day and not on the next. The rule of `signal-valuable-loot`: it is an idea and not built, and it judges things that are looted and have a price. So ours is "rare find" in code and docs, never "valuable".

**9. The rays of the beam** open once, at most once a minute, never after a fight. The time is a local of `Beams.lua`, and `ns.mayRaysOpen` decides. The opening is a `Scale` motion, so the rays also get wider.

### The radar: the minimap

**10. Whose is the map?** `ns.readMap()` in `RadarMap.lua` answers with one of four:

| Answer | When |
|---|---|
| `home` | Parent is `MinimapCluster.MinimapContainer`, one point, `CENTER` on the `CENTER` of it, 0 and 0, and the map is shown. That is how the game has it, and nothing in the game ever changes it |
| `ours` | One point, `CENTER` on the `CENTER` of `UIParent`, 0 and 0, we have had it in this session, **and it has the size of the radar.** Also without that size, as long as something of ours is still missing and the map is invisible or has its own size, and a map without any point: then something has gone wrong halfway |
| `foreign` | Anything else, also a hidden map, and an anchor that the game hides (`type`, then `issecretvalue`) |
| `denied` | Another addon has moved or resized the map again at once when the radar took it. That stays so until the next login or `/reload` |

- **The size counts** because FarmMode Forever puts the map at the same point as we do. By the anchor alone we would pull its map home each second.
- **`denied`:** everything goes back, and the radar does not try again, or the map would flash each second. If that addon keeps the map in a place of its own, the map gets its size, look and mouse back there, so that it is seen. Only `/reload` helps, so page and chat have words of their own for it.
- The map is only taken from `home`, while it is visible, if `Minimap:IsProtected()` is false and `C_Minimap.ShouldUseHybridMinimap()` too, and if nothing is missing from the last time. Both are asked at each look too, and if one is true, the map goes home.
- `foreign` is "Another addon is using the minimap". The addon cannot tell a map that the player has hidden with the game's key from one that another addon has.
- *Rejected:* taking it from any place and putting it back there: with a second addon that does the same, each would save the other's state as the player's own.

**11. Taking it, `ns.takeMap()`.** First everything is read, then what the game saves is saved by us, then the map gets invisible and loses the mouse, and only then it moves:
1. Read: size and alpha of the map, `rotateMinimap`, what the eye hangs on, inside or outside (`IsIndoors()`), and the zoom with `GetZoom()`. Not from the settings `minimapZoom` and `minimapInsideZoom`: nobody has recorded that they follow at once. The zoom of the other kind is read when the character goes in or out.
2. Save each where the game does: `BaggregateDB.ownRotation`, because `rotateMinimap` counts for the account, and only if the map does not turn. `BaggregateCharacterDB.ownMap = { outside, inside }`, the zooms. And `BaggregateCharacterDB.hadRadar`, true for good, for the areas of quests after a crash (decision 14). What still waits there from before stays, the setting as well as a zoom, because it is the player's and what is there now is not.
3. `SetAlpha(0)`, and the map loses clicks, motion and wheel. Whatever was on is noted.
4. `PlayerCoords` gets alpha 0 and no mouse. The eye, `QueueStatusButton`, only if its first point hangs on `Minimap`: in another place that the player has given it, it stays.
5. `SetPoint` and `SetSize`. The same point takes the place of the one before, so there is no `ClearAllPoints`, and the map is never without a place. The size is 560 times the height of the screen through 768, turned into the map's own scale by `UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()`.
6. `SetZoom(1)`, `SetZoom(0)`, which draws the map anew, and `SetIconScale(1.5)`.
7. `rotateMinimap` "1", and the filter for areas of quests off with `C_Minimap.SetTracking`.
8. Look whether the map is `ours` with our size and not protected. If so, **everything that hangs on the map and on `MinimapBackdrop` loses the mouse, at any depth,** also `ZoomHitArea` and what is hidden. This is done again at the look of each second, because other addons keep their pins in lists of their own, show them later, and give them the mouse anew each time. A frame that raises an error twice is left alone. If the map is not ours, everything goes back.
   - **What another addon takes off the map meanwhile,** such as a pin that goes to the world map, has its mouse back at the next look, and is then no matter of ours. In a fight it waits if it is protected.

**12. Giving it back, `ns.giveMapBack()`.** It can be called at any time and as often as needed. Each step runs in a `pcall` of its own, so that an error, such as one in a hook of another addon, stops no other step. Such an error goes to `geterrorhandler()`, once for each time that the radar takes the map:
1. **Place and size first,** while the map is still invisible and without a mouse: `CENTER` on the container, the size that was read.
2. **Is it `home`** with its size, or has another addon it: the size of the dots, coordinates, eye, and the mouse of what hangs on the map. **Is it still in the middle,** all that waits, because it hangs on the map and would be in the middle of the screen too. `SetIconScale(0.01)` then hides the dots.
3. In any case `rotateMinimap` and the filter.
4. **Only if it is `home`:** zoom, mouse and at last alpha of the map.
5. Is something left, all is tried again: at each second, at the end of a fight, after a loading screen, at Edit Mode. When nothing is left, `ownRotation` and the zoom go from what is saved.

- **`RadarMap.lua` listens by itself** for the start and the end of a fight, a loading screen, the logout and Edit Mode, while something is taken or missing, and looks each second. So the map comes home even if `Radar.lua` has an error.
- **Is the map `foreign` meanwhile,** place, size, alpha, mouse and zoom belong to the other addon and stay. But that addon has probably saved our state as its own, also zoom, `rotateMinimap`, the filter and the mouse of a pin, and puts the map back into the middle, invisible. So once the map is `home`, all of it is looked at once more. **And the looks of each second go on until the next login or `/reload`,** also after everything is back and with the switch off, because such an addon can do that much later.
- **Size of the dots:** the game has a setting for it in Edit Mode. `MinimapCluster:GetSettingValue(Enum.EditModeMinimapSetting.IconScale) / 100`, and 1 if that gives nothing between 0.5 and 2.
- **At `PLAYER_LOGOUT` `ownRotation` goes as soon as the map no longer turns,** also if another addon has the map and not everything else is back. Kept, it would stop the map of the next character.
- **The filter always goes back to on,** because the game's own menu keeps it on.
- **Two zooms.** The map has one inside and one outside. While it is ours, `MINIMAP_UPDATE_ZOOM` notes the zoom of the kind that comes and sets 0. At the end the present kind goes back at once. The other one, if it was changed, waits in `ownMap` for the next change between inside and outside, also over a logout. Accepted: `IsIndoors()` turns up to 0.1 seconds before the map does. If the radar opens or closes in exactly that moment, a zoom can end up on the wrong side of the door.

**13. The start of a fight.** `PLAYER_REGEN_DISABLED` runs `ns.giveMapBack()` at once. **In a fight no protected call is made on a protected frame,** because it would do nothing and the game would tell the player that an addon was blocked: `InCombatLockdown()` and `IsProtected()` are asked before.

| When the event comes | What happens |
|---|---|
| Before the lockdown | Everything is allowed |
| After it, `Minimap` not protected | Everything is allowed too. The game refuses these calls only for protected frames, and moving the map in a fight was measured without a block. `SetAlpha`, `SetZoom`, `SetIconScale` and `SetTracking` are free anyway |
| After it, and another addon has hung something protected on the map since the last look | The map stays invisible and lets every click through until the fight is over. **In that fight there is no minimap** |
| After it, and the button with the name of the zone, the container or `MinimapBackdrop` is protected | `rotateMinimap` stays "1" until the fight is over, because the game changes these three inside our call (decision 15). **The small map goes on turning in that fight.** After a logout in that fight the next character gives the setting back. Accepted: if that one has a turning map in a layout of its own in Edit Mode, its map does not turn until its next login |

A map that becomes protected outside a fight goes back at the next look. The map is only ever taken while `InCombatLockdown()` is false and no fight was heard of in the last 2 seconds.

**14. Every way it can end.**

| How | What gives it back |
|---|---|
| Switch, key, command, button, Defaults, "All Settings" | `ns.switchRadar(false)` |
| Fight | Decision 13 |
| Death, town, dungeon, tracking off | `PLAYER_DEAD`, `PLAYER_UPDATE_RESTING`, `ZONE_CHANGED_NEW_AREA`, `MINIMAP_UPDATE_TRACKING`, and the look of each second for whatever has no event |
| Loading screen | `PLAYER_LEAVING_WORLD`. Taken again at the earliest 3 seconds after `PLAYER_ENTERING_WORLD`, because until then the place can be told wrong (`Zones.lua`) |
| Edit Mode | `EventRegistry`, "EditMode.Enter". `EditModeManagerFrame:IsEditModeActive()` keeps it closed, and "EditMode.Exit" opens it again. `Radar.lua` hears both only while the switch is on |
| Interface for gamepads | The look of each second, `InputUtil.IsGamepadUIEnabled()` |
| Another size of the screen or of the interface | `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED`: closed, and open again with the next look |
| `/reload`, logout, the addon switched off in the game's list | `PLAYER_LOGOUT`. Place, size, alpha, mouse and size of the dots are not saved by the game, so after a loading of the interface they are its own anyway. Saved are zoom, filter and `rotateMinimap` |
| Crash | The same three. **5 seconds after the login** everything that is saved goes back. The filter goes on too if anything was saved, if the radar was open once with this character (`hadRadar`), or if the switch is on. So the areas of quests also come back if the radar was turned off after the crash, by whichever character. If the radar is open by then, it takes over what is saved and gives it back when it closes. `rotateMinimap` and the size of the dots the game sets by itself at each login from Edit Mode (concluded). **Lost: the player's zoom,** because `ownMap` is only on the disk after a logout. The map is then zoomed out. The filter stays off only after a crash in the very first session with the radar on that character, if the switch is off at the next login, until the radar was open once more |
| An error in `Radar.lua` | Every handler, the look of each second and the `OnUpdate` run through one `pcall`. An error hides our parts, runs `ns.giveMapBack()`, closes the radar until the next loading of the interface, and goes on to `geterrorhandler()`, so that the player's settings for errors decide whether it is seen. Page and chat say that the radar has stopped, and that `/reload` helps. An error in taking the map goes the same way. **The one handler without it** is that of `PLAYER_ENTERING_WORLD`, the only event that is heard with the switch off: it notes the time and starts the rest through the `pcall` |
| An error in giving back | Decision 12: the other steps go on, and the step is tried again. The radar can open again once all is back |
| Another addon, or the game lays another map over it | Decisions 10 and 12. Our rings can stay for up to a second, until the next look |
| The game's key "Toggle Minimap" | A hidden map is `foreign`, so the radar closes at the next look. The map stays hidden, as the player wanted, and is `home` once it is shown |

**15. Taint.** We call methods of `Minimap`, `PlayerCoords`, `QueueStatusButton` and children of the map, and write no field of any of them, hook nothing, give nothing a script, and call no function of `MinimapCluster`, Edit Mode or the tracking menu that changes something. `GetSettingValue` and `IsEditModeActive` only read.
- **`rotateMinimap` runs `MinimapCluster:UpdateMinimapConfig()` inside our call.** It sets sizes, pictures, the mask and the level of the button with the name of the zone, and writes no field. What stays of our call is the kept value of this one setting, which only this function reads. So nothing secure reads anything of ours.
- `C_Minimap.SetTracking` is called straight, not through `MinimapUtil` or the menu. **The list of the game's menu has this filter too,** and the menu writes the list anew after each change. That happens one frame later in the game's own path, and no call in it is marked as protected (`forever-api.md`, "The minimap").
- "EditMode.Enter" calls each listener on its own (`EventRegistry`), so our part does not run in the path of Edit Mode.

### The radar: our parts

**16. Turning.** The map turns with `rotateMinimap`, our rings by `GetPlayerFacing()`, which counts against the clock from north. `UnitPosition` gives north and west. For a place dn yards north and dw west, with c and s as cosine and sine of the direction: right is `s * dn - c * dw`, up is `c * dn + s * dw`, times 280 through `C_Minimap.GetViewRadius()`. If the setting is not "1", because Edit Mode or somebody else has changed it meanwhile, the direction counts as 0, so that the rings stay with the dots. The value then counts as the player's own.

**17. Rings.** `ns.chooseRings(places, x, y, continent, kinds, rings)` once a second: from 15 to 180 yards, within 10 yards of each other the one with a rare find or else the nearer, then the 40 nearest. It fills a list that is used again.
- **In each frame,** by the `OnUpdate` of our frame, which runs only while that is shown: `UnitPosition`, `GetPlayerFacing`, one sine, one cosine, and `SetPoint` for at most 40 rings. **No table, no text and no function is made there,** and if place and direction are the same as in the frame before, nothing is done. It is the one `OnUpdate` of the addon, because nothing tells when a character has turned. *Rejected:* 10 times a second: the dots of the game move in every frame, and the rings would tremble behind them.
- **If the game does not tell place or direction,** which it may on a flight, a ship or a map of its own, all rings are hidden in that frame and come back by themselves. `type` and `issecretvalue` are asked, no comparison with nil. **If the continent has no place, there are none either.** That is what is expected on a ship. Nobody has recorded it (research).
- Inside, the radius is smaller, and the line of 200 yards goes. Rings beyond the edge of the map are hidden.

**18. When it is open.** `ns.mayRadarOpen(facts)` in `RadarRules.lua` gets everything as true or false: switch, profession, fight and seconds since, resting, kind of the zone, dead, loading, Edit Mode, gamepads, whose map, tracked kinds, an error of ours. Asked at each event of decision 14 and once a second while the switch is on. What is still missing after that `RadarMap.lua` sees to by itself (decision 12). **If the game does not tell the zone, the radar stays closed,** as beam and places do.
- **The 2 seconds after a fight count only if the radar was on when the fight ended.** They keep it from flickering between two enemies. With the switch off nobody hears the end of a fight, and whoever turns the radar on right after one wants it open.
- What is tracked is read only at `MINIMAP_UPDATE_TRACKING`, after each loading screen and when the switch is turned on: `C_Minimap.GetTrackingInfo` makes about 30 tables. The spells are 2383 and 8387, 2580 and 8388, 43308. If two are on, both kinds have rings, and the sign shows the first. The professions are asked for at each look and need no event.
- `BaggregateDB.radar` is true while the switch is on, and missing otherwise. `ns.isRadarOn()` reads it, `ns.switchRadar(isOn)` is the only one that writes it, `ns.toggleRadar()` is for key, command and button and makes the sound.

**19. Notes and lines.** `ns.getRadarNote(facts)` and `ns.getRadarLine(facts)` return a word for the first that applies, in the order of the sheet.
- **Order of the notes:** no profession, an error of ours, the interface for gamepads, an addon that does not let go, another addon, nothing tracked, the number of places. The error and the gamepad also with the switch off.
- **Order of the lines:** an error of ours first, because after one the other facts can be old, then no profession, the interface for gamepads, a fight, a town, dungeon or battleground, an addon that does not let go, another addon, nothing tracked.
- "The radar opens after the fight." also stands for the 2 seconds after it, if they count. "Outside of towns, dungeons and battlegrounds" also comes if the game does not tell the zone, although that may not be the reason.
- **Without a text:** death, a loading screen and the 3 seconds after it, Edit Mode, a map that another addon has made protected, one of which something is still missing, and one over which the game has laid another map. If nothing else applies then, the chat says nothing, and the page says how many places are remembered.
- **The key:** `Bindings.xml` with one entry, `BAGGREGATERADAR`, that calls the global function `BaggregateToggleRadar`. Heading and name come from the global texts `BINDING_HEADER_BAGGREGATE` and `BINDING_NAME_BAGGREGATERADAR`. All three stand in `Radar.lua`, in `.luacheckrc` and in the list of globals in `wow-addon-coding`.
- **The command:** one more word in `UI.lua`.
- **The button** is a child of `UIParent` and hangs on the container, never the other way round. It is there at once and does not fade in with the rest.

### Pictures and page

**20. The pictures.** `luajit tools/draw_beams.lua write` draws `Beam` for the column, `BeamRay` for all rays, also those of the radar, and `RadarRing`, 64 by 64, in its own colors (sheet). There is no ring on the ground, because the plate does not tell where that is. `tests/images_test.lua` compares each file with what the script gives now. `tests/toc_test.lua` knows that `Bindings.xml` is loaded without the TOC and must not stand in it.

**21. The page** stands in `Options.lua` like the other two. Ring and dot of the preview come from `Radar.lua`, beam and rays from `Beams.lua`. For a single place the note is "1 place remembered."

**22. The calls of the radar.** Those of beam and places are in `forever-api.md`. `Docs/` is the folder of the generated docs, build 71619.

| Call or event | Docs | Hidden, protected | What we do |
|---|---|---|---|
| `Minimap:GetNumPoints`, `GetPoint`, `GetSize`, `GetWidth` | `SimpleScriptRegionResizingAPIDocumentation.lua:52, 65`, `SimpleScriptRegionAPIDocumentation.lua:276, 323` | Hidden if the anchor is. Read by others on 70862 | `type`, `issecretvalue`, then `foreign` |
| `SetPoint`, `ClearAllPoints`, `SetSize` | same files, `:135, 22, 163` | Refused in a fight for protected frames only | Decision 13 |
| `EnableMouseWheel`, `SetMouseClickEnabled`, `SetMouseMotionEnabled`, and what asks for them | `SimpleScriptRegionAPIDocumentation.lua:95, 631, 642, 454, 480, 527` | The same | The same |
| `SetAlpha`, `GetAlpha`, `GetEffectiveScale`, `GetNumChildren`, `GetChildren` | `SimpleFrameAPIDocumentation.lua:1134, 276, 381, 509, 323` | no, as long as nobody sets a hidden value | |
| `IsProtected` | `SimpleScriptRegionAPIDocumentation.lua:540` | A hidden answer counts as yes | Before taking it, at each look, and before each protected call in a fight |
| `GetZoom`, `SetZoom`, `SetIconScale` | `MinimapFrameAPIDocumentation.lua:24, 301, 131` | no | |
| `C_Minimap.GetNumTrackingTypes`, `GetTrackingFilter`, `GetTrackingInfo`, `SetTracking`, `GetViewRadius`, `ShouldUseHybridMinimap` | `MinimapDocumentation.lua:61, 88, 103, 234, 127, 245` | no | The last one before taking the map and at each look |
| `MINIMAP_UPDATE_TRACKING`, `MINIMAP_UPDATE_ZOOM` | same file, `:274, 280` | no. Both are a `UniqueEvent`, so they come later and not inside our call (concluded) | The second is left out while the map is being taken, in case it comes inside |
| `GetPlayerFacing`, `IsIndoors`, `IsResting` | `PlayerScriptDocumentation.lua:828, 1342, 1471` | no. The first can be nil | Decision 17 |
| `UnitPosition` | `UnitDocumentation.lua:2714` | no. Nothing in an instance | Decision 17 |
| `C_CVar.GetCVar`, `SetCVar` with `rotateMinimap` | `CVarDocumentation.lua:20, 131`. Dump, `CVars.lua:1336` | Not protected, but the game sets the level of a button inside it | Decision 13 |
| `MinimapCluster:GetSettingValue`, `EditModeManagerFrame:IsEditModeActive`, "EditMode.Enter", "EditMode.Exit" | `Blizzard_EditMode/Shared/EditModeSystemTemplates.lua:483`, `EditModeManager.lua:149, 105, 124` | They only read | The first in a `pcall`, else 1 |
| `PLAYER_LEAVING_WORLD`, `PLAYER_ENTERING_WORLD`, `PLAYER_LOGOUT`, `PLAYER_UPDATE_RESTING`, `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED`, `ZONE_CHANGED_NEW_AREA`, `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`, `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED` | `SystemDocumentation.lua:147, 136, 159`, `UnitDocumentation.lua:3992, 3887, 3893`, `MapDocumentation.lua:665`, `DeathInfoDocumentation.lua:131, 125, 147`, `UIManagerDocumentation.lua:91`, `VideoDocumentation.lua:137` | no | |

**23. Version 1.60.2.** By the docs of its test build nothing of what radar, beam and places call changes, and no event goes (research, "Version 1.60.2"). So no line of code asks for the version. What could still differ is caught where it happens: a value that is hidden there is asked for with `type` and `issecretvalue`, a map that cannot be moved is noticed by reading it back, and any error ends in decision 14 with the minimap in its corner. **The one thing that can be seen:** the game then cuts a piece out of the edge of the map for the eye of the group finder. If the eye appears while the radar is open, signs at the edge of the small map can stand a little too far inside afterwards.

## Where this leaves the build sheet

What is built, where the sheet still says something else:

| Sheet | Built | Why |
|---|---|---|
| `SetIconScale(1.5)`, "afterwards 1" | Afterwards the size that the player has in Edit Mode | The game has a setting for it, from 50 to 200% |
| "`ClearAllPoints`, `SetPoint`" | Only `SetPoint` | The map is never without a place |
| "its visible children" lose the mouse | Everything on the map, at any depth, also what is hidden, and anew each second | Other addons show theirs later and give them the mouse anew |
| The eye gets alpha 0 | Only while it hangs on the map | The player can put it elsewhere |
| The filter "goes back" | It always goes on | The game's menu keeps it on, and so a crash can be repaired |
| "`rotateMinimap` and the filter are saved first, like the settings of the beam" | `rotateMinimap` for the account, both zooms for the character, and for good that the radar was open once with it | Each where the game saves it. The filter needs no value, only a mark that a crash can have left it off. The zoom is saved by the game and would be lost |
| "nothing at all in a fight" | At the start of a fight the map goes home, also if the lockdown is already there | Decision 13 |
| "We try again when it is back in its place" | Not before the next login or `/reload`, if another addon has moved it again at once | The map would flash each second |
| Table "When it is open" | Closed too: a loading screen and the 3 seconds after it, a zone that the game does not tell, and after an error of ours | Decisions 14 and 18 |
| "The radar opens after the fight.", and "open again 2 seconds after its end" | The line also in these 2 seconds. Both only if the radar was on when the fight ended | Decision 18 |
| Rings "end where dots end" | 180 yards, and never beyond the edge of the map | In caves the map covers 150 yards |
| Chat and notes | No text for what decision 19 lists | For `designer`, if somebody misses it |

## Risks / Trade-offs

- [The ground is not hidden by alpha 0 on this version] → `C_Minimap.SetDrawGroundTextures(false)`, as the game does itself (sheet). It then belongs to steps 3 and 6 of decision 11 and to decision 12. Look 12.1.
- [The minimap does not come back in some case that nobody has thought of] → `/reload` always brings it back, because the game saves neither place nor size nor alpha. The writer says so in README.md.
- [Another addon hooks `SetPoint` of the map and pulls it home at once] → Step 8 of decision 11 notices, everything goes back, and the map is `denied` until the next login or `/reload`.
- [A ship tells a place on the ship with the number of the continent] → Rings would stand wrong for that time. Look 12.7.
- [`OnUpdate` with 40 rings costs time, and so does going over everything on the map each second, such as 1,400 pins of another addon] → Both counted in the tests: no table for each frame, four questions for each pin. Felt in look 12.9.

## Migration Plan

Nothing saved changes its form. Earlier versions leave the new fields alone. An update needs a restart of the game, because files and pictures are new.

**If a coder wants more than knowledge from FarmMode Forever or NodeRadar,** both under MIT: research, "Taking more than knowledge", says what the notice has to be. The plan needs none of their code.

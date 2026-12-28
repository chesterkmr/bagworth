## Context

See [proposal.md](proposal.md) for the reason. **How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** Where this plan leaves the sheet, the table "Where this leaves the build sheet" says so. What is known of this client, with sources and marks (C, R, U, O), is in [research.md](research.md) ("research").

**State:** groups 1 to 4 are built: the full beam with its switch, and the places. Decisions 2 to 9 describe them as they are built. The hollow beam was planned and never built. The radar in its place is decisions 10 to 19.

**Nothing in here was run in the game by us.** "Measured" is by the author of NodeRadar, on builds 70450 to 70888.

`Options.lua` holds about 105 of 200 locals, and the second switch adds about 5.

## Goals / Non-Goals

**Goals:**
- The minimap is never lost. Whatever fails, it comes back by itself, and nothing of it depends on our code still running after the next `/reload`.
- Beam, places and radar work without each other.
- With both switches off the addon asks the game nothing new until something is gathered, apart from one setting after a login (decision 6) and the item in the main hand at each thing under the mouse (decision 4).
- What decides is in files without WoW API and is tested there.

**Non-Goals:**
- Reading the dots of the game. The client hides what they are.
- Working beside another addon that keeps the minimap in a place of its own.

## Decisions

### The files

**1. Seven files, each with one question.** In the order of the TOC:

| File | What it does | Place in the TOC |
|---|---|---|
| `Nodes.lua`, built | The only file that asks the game about nodes, professions, the fishing pole, what is tracked, and the place and direction of the character. Hears what is gathered and saves the places | after `Zones.lua` |
| `Gathering.lua`, built | No WoW API: kinds, spells, rare finds, the list of places | after `RowLayout.lua` |
| `RadarRules.lua` | No WoW API: when the radar may be open, which note and which chat line applies, which places have a ring, and where a ring stands | after `Gathering.lua` |
| `Beams.lua`, built | Draws the full beam and the samples of the page | after `Signs.lua` |
| `NearBeam.lua`, built | The first switch: the borrowed settings and the plate | after `Beams.lua` |
| `RadarMap.lua` | **The only file that touches the minimap of the game:** takes it, gives it back, and says whose it is. Draws nothing | after `NearBeam.lua` |
| `Radar.lua` | The second switch: events, our parts of the radar, the button in the corner, the key | after `RadarMap.lua` |

`Bindings.xml` is not in the TOC: the game loads a file of this name by itself. *Rejected:* the rules in `Gathering.lua`: it is about what the player gathers, and the rules know nothing of that.

### What a node is, built

**2. The kind comes from the picture of the cursor.** `ns.readNode(unit)` lets the game put the picture into a hidden texture (`SetUnitCursorTexture`) and reads it back as file number, path and atlas. A name goes to `ns.getKindByCursor(name)`. If the picture says nothing, the number of the object does, against those that were gathered before. *Rejected:* a list of all nodes by number, which would lack the new ones of this client, and names in all languages, for which no list has a clear license.
- Professions count by their number, 182 and 186, and by the two that this client has below them, 2944 and 2946. For the radar Fishing comes in: 356 and 2943. `NearBeam.lua` goes on asking for herbs and ore only.

**3. What was gathered is told by two events, in every language.** `UNIT_SPELLCAST_SENT` for "player" says the kind by its spell and the name by its target. `LOOT_READY` within 10 seconds saves the place, with the number of the object as its source.
- Any other spell clears the note, and so do `UNIT_SPELLCAST_INTERRUPTED` and `UNIT_SPELLCAST_FAILED`, but only for the same cast: the second one also comes for a click that the game refuses, such as a second one on the same herb.
- `LOOT_READY` comes twice. The note stays if the loot is that of a creature, because that of the herb may still come, and if there is no source yet, because the second event may bring the number.
- A source that is hidden saves the place without a number.

**4. Fishing pools have only a name, and only under the mouse.** With a fishing pole in hand and no line in the water, `C_TooltipInfo.GetWorldCursor()` gives the name of what is pointed at. A catch with one of the 19 items of `ns.POOL_ITEMS` within 120 seconds and 10 yards makes it a place, where the character stands. After 32 seconds a line counts as gone, also without its event.

**5. The list of places.** `BaggregateDB.places` is a list of texts, `kind,number,continent,x,y,name`, the last gathered one at the end, at most 5,000. x and y are the yards of `UnitPosition`. `ns.addPlace` joins all of one kind within 10 yards that have the same name or the same number, takes the new spot and name, and keeps a number that is known.
- `ns.openPlaces` makes the list to search. It is there from the login on. 5,000 places take about 255 KB in the file and, calculated, about 2 MB of memory. Going over all of them takes 0.08 ms.

### The full beam, built

**6. The borrowed settings:** `SoftTargetInteract` 3, `SoftTargetIconGameObject` 1, `SoftTargetInteractArc` 2, `SoftTargetInteractRange` 20.25, never lower than the player's own. 20.25 is our mark after a crash. `BaggregateDB.ownInteract` holds the player's own values, written before ours are set, and stays saved while the switch is on.
- Read and written from 5 seconds after `PLAYER_LOGIN` on, never in a fight, not with the interface for gamepads, not for a character without Herbalism and Mining. Once after each login the range is read also with the switch off, or a crash in the first session would never be noticed.
- `ownInteract.isBack` is true once nothing of ours was left. At a login:

| `isBack` | Range is 20.25 | What the settings are |
|---|---|---|
| yes | no | All are the player's, also those that are the same as ours |
| yes | yes | The session after that logout crashed. What is ours goes back |
| no | either | A logout in a fight has left something. What is ours goes back |

- If somebody else changes a borrowed setting, the new value is saved as the player's own. If it is the Interact Key, the switch goes off, and the page says why.
- A crash in the session in which the switch was turned on leaves no own values. The mark tells, and the game's defaults are set.

**7. The plate.** `NAME_PLATE_UNIT_ADDED` and `_REMOVED` for a unit that `UnitIsGameObject`. One frame of ours moves onto the plate, on the plate's own level and strata (`SetUsingParentLevel`), so below the game's icon and below every window. **Never ask the plate, our frame on it or any part of that for an edge, a size or a place:** the game raises an error. The beam goes at once with its plate. Death, flights and professions are heard while the switch is on.

**8. Rare finds: a fixed list of four numbers, `ns.hasRareFind(number)`:** 176589 Black Lotus, 175404 Rich Thorium Vein, 177388 Ooze Covered Rich Thorium Vein, 566779 Heavy Thorium Vein. Sources and chances are in research, "Nodes with something expensive in them". On it belongs what the node is there for, or what everybody gets from about 1 of 10 nodes, if it is a part of the most expensive recipes. *Rejected:* prices from TradeSkillMaster, which not every player has, which need a second list of what each node gives, and with which the same vein would be marked on one day and not on the next. The rule of `signal-valuable-loot`: it is an idea and not built, and it judges things that are looted and have a price. So ours is "rare find" in code and docs, never "valuable".

**9. The rays of the beam** open once, at most once a minute, never after a fight. The time is a local of `Beams.lua`, and `ns.mayRaysOpen` decides. The opening is a `Scale` motion, so the rays also get wider.

### The radar: the minimap

**10. Whose is the map?** `ns.readMap()` in `RadarMap.lua` answers with one of three, by its anchor alone:

| Answer | When |
|---|---|
| `home` | Parent is `MinimapCluster.MinimapContainer`, one point, `CENTER` on the `CENTER` of it, 0 and 0, and the map is shown. That is how the game has it, and nothing in the game ever changes it |
| `ours` | One point, `CENTER` on the `CENTER` of `UIParent`, 0 and 0, and we have taken it in this session |
| `foreign` | Anything else, also a hidden map, and an anchor that the game hides (`type`, then `issecretvalue`) |

Only from `home` is the map taken, and only if `Minimap:IsProtected()` is false and `C_Minimap.ShouldUseHybridMinimap()` too. `foreign` is "Another addon is using the minimap". *Rejected:* taking it from any place and putting it back there: with a second addon that does the same, each would save the other's state as the player's own.

**11. Taking it.** First everything is read, then `ownMap` is saved, then the map gets invisible and loses the mouse, and only then it moves:
1. Read: size, alpha, clicks, motion and wheel of the map, clicks and motion of its `ZoomHitArea`, both zooms from the settings `minimapZoom` and `minimapInsideZoom`, and `rotateMinimap`.
2. Save `BaggregateCharacterDB.ownMap = { rotate, outside, inside }`.
3. `SetAlpha(0)`, `EnableMouse(false)`, `EnableMouseWheel(false)`. The same mouse for `ZoomHitArea` and for **every direct child of the map and of `MinimapBackdrop`,** also hidden ones, because other addons show and hide theirs. Whatever had the mouse is noted. If their number grows, the new ones follow at the look of each second.
4. `PlayerCoords` gets alpha 0 and no mouse. The eye, `QueueStatusButton`, only if its first point hangs on `Minimap`: in another place that the player has given it, it stays.
5. `ClearAllPoints`, `SetPoint`, `SetSize`. The size is 560 times the height of the screen through 768, turned into the map's own scale by `UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()`.
6. `SetZoom(1)`, `SetZoom(0)`, which draws the map anew, and `SetIconScale(1.5)`.
7. `rotateMinimap` "1", and the filter for areas of quests off with `C_Minimap.SetTracking`.
8. Read the anchor. If it is not `ours`, give everything back.

**12. Giving it back, `ns.giveMapBack()`.** It can be called at any time and as often as needed. Each step runs in a `pcall` of its own, so that an error, such as one in a hook of another addon, stops no other step:
1. **Place and size first,** while the map is still invisible and without a mouse: `CENTER` on the container, the size that was read.
2. Read the anchor. **Only if it is `home`,** alpha and mouse go back, of the map last. Otherwise the map stays invisible, `SetIconScale(0.01)` hides its dots too, and all is tried again: at each second, at the end of a fight, after a loading screen, after Edit Mode.
3. In any case: zoom, dots, `rotateMinimap`, filter, coordinates, eye, children.
4. When nothing is left, `ownMap` goes.

- **Is the map `foreign` meanwhile,** place, size, alpha and mouse belong to the other addon and stay. Only step 3 runs, without the zoom. But that addon has probably saved our state as its own, and puts the map back into the middle, invisible. So the look of each second goes on, also with the switch off, until the map was `home` with its own size and alpha: `ours` then means step 1 again, and `home` with our size, alpha 0 or no mouse means steps 1 and 2.
- **Size of the dots:** the game has a setting for it in Edit Mode. `MinimapCluster:GetSettingValue(Enum.EditModeMinimapSetting.IconScale) / 100`, and 1 if that gives nothing between 0.5 and 2.
- **The filter always goes back to on,** because the game's own menu keeps it on.
- **Two zooms.** The map has one inside and one outside. While it is ours, `MINIMAP_UPDATE_ZOOM` sets 0 for the kind that comes. At the end the present kind goes back at once, by `IsIndoors()`. The other one, if it was changed, waits in `ownMap` for the next change between inside and outside, also over a logout.

**13. The start of a fight.** `PLAYER_REGEN_DISABLED` runs `ns.giveMapBack()` at once.

| When the event comes | What happens |
|---|---|
| Before the lockdown | Everything is allowed |
| After it, `Minimap` not protected | Everything is allowed too. The game refuses these calls only for protected frames, and moving the map in a fight was measured without a block. `SetAlpha`, `SetZoom`, `SetIconScale`, `SetTracking` and `rotateMinimap` are free anyway |
| After it, and another addon has hung something protected on the map since it was taken | `SetPoint`, `SetSize` and the mouse are refused, without an error. Step 2 of decision 12 notices. The map stays invisible and lets every click through until the fight is over. **In that fight there is no minimap** |

The map is only ever taken while `InCombatLockdown()` is false and no fight was heard of in the last 2 seconds.

**14. Every way it can end.**

| How | What gives it back |
|---|---|
| Switch, key, command, button, Defaults, "All Settings" | `ns.switchRadar(false)` |
| Fight | Decision 13 |
| Death, town, dungeon, tracking off | `PLAYER_DEAD`, `PLAYER_UPDATE_RESTING`, `ZONE_CHANGED_NEW_AREA`, `MINIMAP_UPDATE_TRACKING`, and the look of each second for whatever has no event |
| Loading screen | `PLAYER_LEAVING_WORLD`. Taken again at the earliest 3 seconds after `PLAYER_ENTERING_WORLD`, because until then the place can be told wrong (`Zones.lua`) |
| Edit Mode | `EventRegistry`, "EditMode.Enter". `EditModeManagerFrame:IsEditModeActive()` keeps it closed |
| Interface for gamepads | The look of each second, `InputUtil.IsGamepadUIEnabled()` |
| Another size of the screen or of the interface | `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED`: closed, and open again with the next look |
| `/reload`, logout, the addon switched off in the game's list | `PLAYER_LOGOUT`. Place, size, alpha, mouse and size of the dots are not saved by the game, so after a loading of the interface they are its own anyway. Saved are zoom, filter and `rotateMinimap` |
| Crash | The same three. **5 seconds after the login:** if `ownMap` is there, all of it goes back. With the switch on, the filter goes on if it is off. `rotateMinimap` and the size of the dots the game sets by itself at each login from Edit Mode (concluded). **Lost: the player's zoom,** because `ownMap` is only on the disk after a logout. The map is then zoomed out. After a crash in the session in which the radar was turned on for the first time, the switch is not on the disk either, so the filter stays off until the radar was open once more |
| An error in our own code | Every handler, the look of each second and the `OnUpdate` run through one `pcall`. An error runs `ns.giveMapBack()`, hides our parts, closes the radar until the next loading of the interface, and goes on to `geterrorhandler()`, so that the player's settings for errors decide whether it is seen |
| Another addon | Decision 12 |
| The game's key "Toggle Minimap" | A hidden map is `foreign`, so the radar closes at the next look. The map stays hidden, as the player wanted, and is `home` once it is shown |

**15. Taint.** We call methods of `Minimap`, `PlayerCoords`, `QueueStatusButton` and children of the map, and write no field of any of them, hook nothing, give nothing a script, and call no function of `MinimapCluster`, Edit Mode or the tracking menu that changes something. `GetSettingValue` and `IsEditModeActive` only read.
- **`rotateMinimap` runs `MinimapCluster:UpdateMinimapConfig()` inside our call.** It sets sizes, pictures and the mask and writes no field. What stays of our call is the kept value of this one setting, which only this function reads. So nothing secure reads anything of ours.
- `C_Minimap.SetTracking` is called straight, not through `MinimapUtil` or the menu. The game's menu keeps its own list of what is ticked. The filter for quest areas is not in it.
- "EditMode.Enter" calls each listener on its own (`EventRegistry`), so our part does not run in the path of Edit Mode.

### The radar: our parts

**16. Turning.** The map turns with `rotateMinimap`, our rings by `GetPlayerFacing()`, which counts against the clock from north. `UnitPosition` gives north and west. For a place dn yards north and dw west, with c and s as cosine and sine of the direction: right is `s * dn - c * dw`, up is `c * dn + s * dw`, times 280 through `C_Minimap.GetViewRadius()`. If the setting is not "1", because Edit Mode or somebody else has changed it meanwhile, the direction counts as 0, so that the rings stay with the dots. The value then counts as the player's own.

**17. Rings.** `ns.chooseRings(places, x, y, continent, kinds, rings)` once a second: from 15 to 180 yards, within 10 yards of each other the one with a rare find or else the nearer, then the 40 nearest. It fills a list that is used again.
- **In each frame,** by the `OnUpdate` of our frame, which runs only while that is shown: `UnitPosition`, `GetPlayerFacing`, one sine, one cosine, and `SetPoint` for at most 40 rings. **No table, no text and no function is made there,** and if place and direction are the same as in the frame before, nothing is done. It is the one `OnUpdate` of the addon, because nothing tells when a character has turned. *Rejected:* 10 times a second: the dots of the game move in every frame, and the rings would tremble behind them.
- **If the game does not tell place or direction,** which it may on a flight, a ship or a map of its own, all rings are hidden in that frame and come back by themselves. `type` is asked, no comparison with nil. **If the continent has no place, there are none either.** That is what is expected on a ship. Nobody has recorded it (research).
- Inside, the radius is smaller, and the line of 200 yards goes. Rings beyond the edge of the map are hidden.

**18. When it is open.** `ns.mayRadarOpen(facts)` in `RadarRules.lua` gets everything as true or false: switch, profession, fight and seconds since, resting, kind of the zone, dead, loading, Edit Mode, gamepads, whose map, tracked kinds, broken. Asked at each event of decision 14 and once a second by a ticker, which runs while the switch is on or something is still owed.
- What is tracked is read only at `MINIMAP_UPDATE_TRACKING` and after the login: `C_Minimap.GetTrackingInfo` makes about 30 tables. The spells are 2383 and 8387, 2580 and 8388, 43308. If two are on, both kinds have rings, and the sign shows the first.
- `BaggregateDB.radar` is true while the switch is on, and missing otherwise. `ns.isRadarOn()` reads it, `ns.switchRadar(isOn)` is the only one that writes it, `ns.toggleRadar()` is for key, command and button and makes the sound.

**19. Notes and lines.** `ns.getRadarNote(facts)` and `ns.getRadarLine(facts)` return a word for the first that applies, in the order of the sheet. For death, Edit Mode, the interface for gamepads and an error of ours the sheet has no text, so both say nothing.
- **The key:** `Bindings.xml` with one entry, `BAGGREGATERADAR`, that calls the global function `BaggregateToggleRadar`. Its name comes from the global text `BINDING_NAME_BAGGREGATERADAR`. Both start with what the game asks for or with our name, and go into `.luacheckrc` and the list of globals in `wow-addon-coding`.
- **The command:** one more word in `UI.lua`.
- **The button** is a child of `UIParent` and hangs on the container, never the other way round.

### Pictures and page

**20. The pictures.** `luajit tools/draw_beams.lua write` draws `Beam`, `BeamRing` and the new `RadarRing`, 64 by 64, in its own colors (sheet). `BeamHollow` goes. `tests/images_test.lua` and `tests/toc_test.lua` follow by themselves or with one entry. The second one has to know that `Bindings.xml` is loaded without the TOC and must not stand in it.

**21. The page** gets the second switch, the other heading, the right half of the preview and the full question of Defaults. Ring and dot of the preview come from `Radar.lua`.

**22. The calls of the radar.** Those of beam and places are in `forever-api.md`. `Docs/` is the folder of the generated docs, build 71619.

| Call or event | Docs | Hidden, protected | What we do |
|---|---|---|---|
| `Minimap:GetNumPoints`, `GetPoint`, `GetSize` | `SimpleScriptRegionResizingAPIDocumentation.lua:52, 65`, `SimpleScriptRegionAPIDocumentation.lua:276` | Hidden if the anchor is. Read by others on 70862 | `type`, `issecretvalue`, then `foreign` |
| `SetPoint`, `ClearAllPoints`, `SetSize` | same files, `:135, 22, 163` | Refused in a fight for protected frames only | Decision 13 |
| `EnableMouse`, `EnableMouseWheel`, `SetMouseClickEnabled`, `SetMouseMotionEnabled`, and what asks for them | `SimpleScriptRegionAPIDocumentation.lua:73, 95, 631, 642, 454, 480, 527` | The same | The same |
| `SetAlpha`, `GetAlpha`, `GetEffectiveScale`, `GetNumChildren`, `GetChildren` | `SimpleFrameAPIDocumentation.lua:1134, 276, 381, 509, 323` | no, as long as nobody sets a hidden value | |
| `IsProtected` | `SimpleScriptRegionAPIDocumentation.lua:540` | no | Before taking it |
| `GetZoom`, `SetZoom`, `SetIconScale` | `MinimapFrameAPIDocumentation.lua:24, 301, 131` | no | |
| `C_Minimap.GetNumTrackingTypes`, `GetTrackingFilter`, `GetTrackingInfo`, `SetTracking`, `GetViewRadius`, `ShouldUseHybridMinimap` | `MinimapDocumentation.lua:61, 88, 103, 234, 127, 245` | no | |
| `MINIMAP_UPDATE_TRACKING`, `MINIMAP_UPDATE_ZOOM` | same file, `:274, 280` | no. The second comes inside `SetZoom` | Not heard while we set it |
| `GetPlayerFacing`, `IsIndoors`, `IsResting` | `PlayerScriptDocumentation.lua:828, 1342, 1471` | no. The first can be nil | Decision 17 |
| `UnitPosition` | `UnitDocumentation.lua:2714` | no. Nothing in an instance | Decision 17 |
| `C_CVar.GetCVar`, `SetCVar` with `rotateMinimap`, `minimapZoom`, `minimapInsideZoom` | `CVarDocumentation.lua:20, 131`. Dump, `CVars.lua:1336, 1059, 1052` | Not protected | The last two are only read |
| `MinimapCluster:GetSettingValue`, `EditModeManagerFrame:IsEditModeActive`, "EditMode.Enter", "EditMode.Exit" | `Blizzard_EditMode/Shared/EditModeSystemTemplates.lua:483`, `EditModeManager.lua:149, 105, 124` | They only read | In a `pcall`, else 1 |
| `PLAYER_LEAVING_WORLD`, `PLAYER_ENTERING_WORLD`, `PLAYER_LOGOUT`, `PLAYER_UPDATE_RESTING`, `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED`, `ZONE_CHANGED_NEW_AREA`, `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`, `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED` | `SystemDocumentation.lua:147, 136, 159`, `UnitDocumentation.lua:3992, 3887, 3893`, `MapDocumentation.lua:665`, `DeathInfoDocumentation.lua:131, 125, 147`, `UIManagerDocumentation.lua:91`, `VideoDocumentation.lua:137` | no | |

**23. Version 1.60.2.** By the docs of its test build nothing of what radar, beam and places call changes, and no event goes (research, "Version 1.60.2"). So no line of code asks for the version. What could still differ is caught where it happens: a value that is hidden there is asked for with `type` and `issecretvalue`, a map that cannot be moved is noticed by reading it back, and any error ends in decision 14 with the minimap in its corner. **The one thing that can be seen:** the game then cuts a piece out of the edge of the map for the eye of the group finder. If the eye appears while the radar is open, signs at the edge of the small map can stand a little too far inside afterwards.

## Where this leaves the build sheet

| Sheet | Here | Why |
|---|---|---|
| `SetIconScale(1.5)`, "afterwards 1" | Afterwards the size that the player has in Edit Mode | The game has a setting for it, from 50 to 200% |
| The filter "goes back" | It always goes on | The game's menu keeps it on, and so a crash can be repaired |
| "its visible children" lose the mouse | All direct children, and those of `MinimapBackdrop` | Other addons show theirs later |
| The eye gets alpha 0 | Only while it hangs on the map | The player can put it elsewhere |
| "`rotateMinimap` and the filter are saved first, like the settings of the beam" | `rotateMinimap` and both zooms, for this character | The filter needs no memory. The zoom is saved by the game and would be lost |
| Rings "end where dots end" | 180 yards, and never beyond the edge of the map | In caves the map covers 150 yards |
| Chat and notes | **No text for death, Edit Mode, gamepads and an error of ours** | For `designer`, if somebody misses it |

## Risks / Trade-offs

- [The ground is not hidden by alpha 0 on this version] → `C_Minimap.SetDrawGroundTextures(false)`, as the game does itself (sheet). It then belongs to steps 3 and 6 of decision 11 and to decision 12. Look 12.1.
- [The minimap does not come back in some case that nobody has thought of] → `/reload` always brings it back, because the game saves neither place nor size nor alpha. The writer says so in README.md.
- [Another addon hooks `SetPoint` of the map and pulls it home at once] → Step 8 of decision 11 notices, and it counts as `foreign`.
- [A ship tells a place on the ship with the number of the continent] → Rings would stand wrong for that time. Look 12.7.
- [`OnUpdate` with 40 rings costs time] → Counted in the test, and felt in look 12.9.

## Migration Plan

Nothing saved changes its form. Earlier versions leave the new fields alone. An update needs a restart of the game, because files and pictures are new.

**If a coder wants more than knowledge from FarmMode Forever or NodeRadar,** both under MIT: research, "Taking more than knowledge", says what the notice has to be. The plan needs none of their code.

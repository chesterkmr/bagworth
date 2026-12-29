# Research: light beams over herbs, ore and fishing pools

**Findings of 2026-12-28, not decisions.** What was made of them is in [build-sheet.md](build-sheet.md). Nothing was run in the game by us. Marks: **C** = confirmed for this client, by a measurement of others in the game or by reading its source. **R** = reported by addon authors or players. **U** = not verified. **O** = our own conclusion. Numbers in brackets are the sources at the end. "Read again" = `designer` read it once more in the source on the same day.

**The hollow beam is dropped,** and with it all that stands here about the marker of the map pin. Why is at the end, "Read for the radar". The rest holds.

## The question

The owner: "sometimes its hard to see resources in wow forever, such as herbs, ores, fishing. is it possible to add some visual beam effect above them that can be seen from far distance same as radar?" In short: a beam right on the plant works up to about 15 yards. Further away a beam only works over a place that is known from before. A radar does not work.

## Close by: the object that the Interact Key would pick

- C [1], build 1.60.1.70450, read again: the game gives one nameplate at a time to a game object, the one that the Interact Key would pick. A frame anchored to its `BOTTOM` sits right on the plant, height included, on a slope too.
- C [1]: the plate comes at 15.4 to 15.6 yards and goes at 15.3 to 15.7, whatever the settings say. R: current addons still name 13 to 15 yards [5].
- C [1]: only that one. Other things that can be clicked compete for it, once a cactus fruit. The name can be read with `UnitName` on the plate. `PLAYER_SOFT_INTERACT_CHANGED` never came, `NAME_PLATE_UNIT_ADDED` and `_REMOVED` do.
- C [1]: it needs three settings of the game. Each one put back alone took the plate away:

| Setting | At first | Needed | Protected in a fight |
|---|---|---|---|
| `SoftTargetInteract` | 1, gamepad only | 3, always | Yes |
| `SoftTargetIconGameObject` | 0 | 1 | No |
| `SoftTargetInteractRange` | 10 | More, for the full 15 yards. Measured with 60 | Yes |

- C, read in the dump [8] `CVars.lua:1456-1462`: all three are saved **for the whole account**, not for one character.
- C, the same place, line 1459: a fourth one decides how far to the side the game looks. `SoftTargetInteractArc` is 0 at first, "must be directly in front". The measurement at 15 yards ran with 2, "anywhere in targeting area". With 0 the plate also came, while facing the plant. R [1]: in a later run with 0, the author had to face the node exactly. The game itself uses 1 and a range of 20 for gamepads (`Blizzard_Gamepad/Core.lua:26-31` [7]).
- C, `Blizzard_SettingsDefinitions_Frame/Controls.lua:72-85` [7]: `SoftTargetInteract` 3 is the same as ticking "Enable Interact Key" in the game's options.
- C [1]: the game can overwrite these settings a moment after login. That author waits 5 seconds after entering the world. Setting them back at logout also sends late events, which his addon took for a change by somebody else.
- C [1]: a character without Herbalism gets the plate too, but nothing visible stood over the herb.
- R [4]: with the Interact Key on, a helpful spell without a target can land on somebody nearby, and dead mobs kept empty nameplates. Forever Loot Sparkles 2.0.0 removed its herb and ore sparkles for that.
- R [5]: the game never picks fishing pools. One source.
- **The icon of the game:** C in the source [7], `Blizzard_NamePlates/Blizzard_NamePlates.lua:187-211` and `.xml:261-271`: a cursor picture of 24 by 24 above the plate, while `SoftTargetIconInteract` is on, which it is at first. U: how it looks over a herb, and whether an addon can hide it for these plates alone. Switching the setting off would hide it over people too.
- U: what happens in a fight. It was never measured.

## Further away: the marker of the map pin

**Dropped on 2026-12-28.** These findings are kept, but nothing is built on them.

- C [1], read again: an addon can set the map pin (`C_Map.SetUserWaypoint`), have it tracked (`C_SuperTrack.SetSuperTrackedUserWaypoint`) and hang its own art on the frame that the game moves with the camera (`C_Navigation.GetFrame`). Measured at 144 yards with own art.
- C [1]: the column of that author was seen at about 90 yards. It was too large there and had to get smaller with the distance. His small stars were "a speck at 140 yards".
- C: one place at a time. It takes the one map pin and the tracked quest.
- C [1]: it knows no height. A height that is set along is ignored, and the marker stands at the height of the character. The distance is measured flat. On slopes it is too low or too high.
- C [1]: `C_Navigation.GetTargetState()` said `Occluded` in every view, clear or not. So nothing tells whether the place is in sight.
- C [1]: first the tracking off, then the pin. The other way round the tracking stays on. Pin and tracking survive `/reload`, and the frame comes back about 2 seconds later, after a login about 8.
- C [1]: with a levelling guide running, its quest held the marker all the time, and an addon that never takes it from others never showed its beam. C [7]: the game itself tracks a newly accepted quest (`Blizzard_FrameXMLUtil/Mainline/QuestUtils.lua:402-441`).
- C [1]: no blocked action when the pin was set, also not in a fight with five casts.
- **At the edge of the screen,** C in the source [7], `Blizzard_QuestNavigation/SuperTrackedFrame.lua`: while `C_Navigation.WasClampedToScreen()` is true, Blizzard moves its marker onto an oval of 500 by 200 around the middle (161-184, 301), turns an arrow outward (143-159) and hides the distance (200-215). C [1]: the frame itself was held at the edge while the place was behind the player.
- R [3]: since build 71037 of 20 November the option `showInGameNavigation` is gone and the game's own marker is no longer drawn. Position and distance still work, and that addon makes the marker visible again with Blizzard's own `SetTargetAlphaForState`. C [8]: the option is not in the dump of 71619. **U: all of this on 71619.**
- NodeSight, for comparison, as reported to us and not read again: next known place, up to 250 yards at first, not seen within 15, in full from 21, a column 5 yards up and down from the marker. Its code and art are all rights reserved and were not looked at [6].
- C: frames of an addon are drawn over the world. Terrain, trees and characters do not cover them.
- C [1]: a Silverleaf was no longer in view beyond 114 yards, and at 50 yards the author could not find it by eye. One look each.

## Where the places come from

- **The player's own gathering,** starts empty. C [1]: `UNIT_SPELLCAST_SENT` names the plant when gathering starts. The place noted was 2.6 yards beside the character.
- O: for a fishing pool the only place we know is where the player stood, up to a casting distance from the pool.
- R [5]: Glowing Nodes leaves out a spot if nothing is picked for 1.5 seconds within 20 yards, and keeps a gathered one gray for 10 minutes.
- **A list.** GatherLite has more than 26,000 places [2]. R [5]: Glowing Nodes took 23,118 of them for herbs and ore and says that they come from Wowhead. Its pools are from the 1.12 data. **License open:** GatherLite's LICENSE gives MIT for its own code, names parts under GPL-3.0-or-later, asks to pass on the whole under GPL, and says nothing about the source of the places. We are MIT.

## Not possible

- **Knowing what is up beyond about 15 yards.** C [1]: since build 70862 an addon cannot point at the dots of the minimap, and since 70938 their names are hidden from addons. On 71037 the name of a node was still hidden, that of an innkeeper was not. A collaborator of WoWUIBugs: "This is intentional", "Blizzard told us. Minimap is off limits." [9]
- Beams over several plants at once, and an exact beam from far away.

## Art in the client

C in the dump [8]: `Mobile-Herbalism`, `Mobile-Mining`, `Mobile-Fishing` (`AtlasInfo.lua:10675, 10683, 10674`), from the same sheet as `Mobile-Alchemy`, which our signs on the items show already. `Navigation-Tracked-Arrow` (18243). For a beam nothing fits: the search for beam, ray, shaft, pillar and vertical glow brought art of the shop, the login screen and upgrade tooltips. U: how the three pictures look at 14.

C in the source [7], for the rays of a rare find: `SetRotation` turns a slim picture by any angle. Blizzard's profession window does it with `SpecDial_Divider`, 21 by 47 (`AtlasInfo.lua:19193`), and moves it around a circle with sine and cosine as our rays need it (`Blizzard_Professions/Blizzard_ProfessionsSpecializations.lua:799-812`, `.xml:221`). Positive angles turn against the clock (O, from its comment "negation due to clockwise rotation"). U: how a picture of ours looks when it is turned, and whether an animation of the size keeps it in shape.

## Others who do it

NodeRadar (sparkles close by, a column further away, up to 60 yards in the version we read), Lueur ("Ten effects, sparkles and a light beam among them" [4]), Glowing Nodes (glow close by, an arrow on the screen instead of a beam), NodeSight and its Sparkles, Forever Loot Sparkles : Herbs & Ores.

## Not looked at

The page of Lueur, how Forever Loot Sparkles : Herbs & Ores avoids the trouble with spells, comments on CurseForge, and forums.

## Sources

1. github.com/Spotnick2/NodeRadar, `docs/FOREVER-PROBE.md`. Code and textures MIT, its sounds not. Measured mostly on 70450
2. github.com/Wuild/GatherLite, `LICENSE` and README
3. github.com/Hackblarvest/SuperTracker, MIT, README and the head of `SuperTracker.lua`
4. github.com/svengabr/ForeverLootSparkles, README
5. github.com/KullThran/GlowingNodes, `GlowingNodes/CHANGELOG.md`. All rights reserved, only the text was read
6. github.com/Krelock/NodeSight, README. All rights reserved
7. github.com/Gethe/wow-ui-source, branch `forever`, 1.60.1 (71619), below `Interface/AddOns/`
8. github.com/Ketho/BlizzardInterfaceResources, branch `forever`, `Resources/`
9. github.com/Stanzilla/WoWUIBugs/issues/894

# Read for the plan, 2026-12-28

By `planner`, with the same marks. Nothing was run in the game by us. No code was taken from any of these sources.

## How a herb or a vein is told from other objects

- C, the client's own table [LockType](https://wago.tools/db2/LockType?build=1.60.1.71619): a lock of type 2, Herbalism, has the cursor `GatherHerbs`, and one of type 3, Mining, the cursor `Mine`. So the cursor over a node says its kind, in every language and also for nodes that are new in this client.
- C [7]: `SetUnitCursorTexture(texture, unit, style, includeLowPriority, preferGamepadIcon)` puts that picture into a texture (`UnitDocumentation.lua:595`, no `Secret` line). The game does it itself for the icon on a nameplate (`Blizzard_NamePlates.lua:202`). **C, tried by the owner on 2026-12-29 in front of a Copper Vein: it returns true, and `GetTextureFileID()` and `GetAtlas()` of the texture are nil.** So the picture can be shown but not read, and what is said here of telling the kind by it is void.
- R: reading the picture back works on this client, and it comes as a file number, a path or an atlas (README of `alaz-gtn/FarmGod`, after a correction in the game). NodeGlint (MIT) and more than twenty other addons on GitHub tell the kind that way. **U: on 71619 by us.**
- C, W `profession.lua:16`, build 70425: the number of an object comes as plain text. `PLAYER_SOFT_INTERACT_CHANGED` told `GameObject-0-6783-1-5-1731-...` for a Copper Vein, and 1731 is its number in the original game too. R: `UnitGUID` gives it as well (GatherLog, FarmGod). C [7]: the docs mark `UnitGUID` as hidden for whoever is not a player (`SecretPredicatesDocumentation.lua:130-133`), so in a fight it may be. W is named under "Loot messages" in `forever-api.md`.
- C [1]: `UnitExists("softinteract")` is false for an object and true for an NPC, `UnitIsGameObject` is true for an object.
- R (`Bajtlamer/titan-gathered-forever-v3`, `plans/plan-herb-sparkle.md`): asking a nameplate for its edges raises an error. **So nothing that hangs on a plate may be measured.**

## What was gathered

- C, the client's tables SpellEffect and SpellName, build 71619: the spells that open such a lock are 2366, 2368, 2369, 2371, 3570, 11993 and 1312650 (Cultivation) for herbs, and 2575 to 2579, 3564, 10248 and 1264639 for ore. Herbs and ore out of a **corpse** have spells of their own, 1235236 and 1235230, with the effect of skinning.
- C, W `profession.lua:138-193`: `UNIT_SPELLCAST_SENT` told "player", "Copper Vein", an ID and 2576. 3.4 seconds later `GetLootSourceInfo(1)` gave the vein. Each hit on a vein is a cast and a loot of its own. The target of the event is nil for a spell without one.
- C (`timemir/pagle-addon`, `probes/fishing-signals/results/2026-10-11-build70338-report.md`): `LOOT_READY` came for each of 15 catches, `LOOT_OPENED` only for 2.

## Fishing pools

From `jPee2k/wow-addon__one-key-fishing` (MIT), `docs/research/fishing-pools-research.md`, looks in the game on 2026-11-06 and 2026-12-17:

- C: the loot of a pool has the bobber as its source, object 35591, like open water. Pagle's 15 catches say the same.
- C: the Interact Key never picks a pool, only the bobber. That settles the "one source" above.
- C: **the only thing that names a pool is the tooltip under the mouse.** `C_TooltipInfo.GetWorldCursor()` gave type 4, one line, "Oily Blackmouth School", without a number, at the event `WORLD_CURSOR_TOOLTIP_UPDATE`, before the cast and while fishing.
- C: `UnitPosition("player")` gave -6846.10, -4874.30, 0, 1 in Tanaris, in yards. The pool lay 16.0 yards in front of the character.
- Items that come from pools, by that file: 21071, 21153, 7070, 7080, 7079, 20708, 21113, 21150, 21228, 20709, 21114, 21151, 3820, 19807 nearly only from them, and 6358, 6359, 13422, 6522 from open water too. 251524 is the fish of a pool that is new in this client. All 19 are in the client's table ItemSparse.

## Pin, tracking and settings

- C [1]: a height that is set with a pin is stored and read back, and the marker ignores it.
- C [7] `SuperTrackedFrame.lua:71-90`: the game's own marker has no brightness in the states Invalid and Disabled. C [3]: since 71037 the state is always Invalid. So the game draws nothing of its own at our place.
- C [7] `SuperTrackedFrame.lua:285-291`: at `NAVIGATION_DESTINATION_REACHED` the game writes "Reached destination" and ends the tracking of a map pin. C [1]: standing on the node the event did not come.
- C [7] `QuestUtils.lua:426-443`: the game tracks a new quest by itself only while nothing is tracked.
- C [7] `Accessibility.lua:190-207`: the option "Interact Key Icons" writes `SoftTargetIconGameObject` too. C `Blizzard_Gamepad/Core.lua:15-31`: with the interface for gamepads the game sets all these settings for the time being, by `SetTempCVar`.
- C [1]: from an addon the three settings could be written at logout, and events about it came late, also in the next login before `PLAYER_LOGIN`.

## Nodes with something expensive in them

- C, two public collections for this client, both MIT, that agree: `byWulf/wow-should-i-grab`, `tools/veins.txt` and `herbs.txt`, read by its author from Wowhead's pages for Forever on 2026-12-26, and `ATTWoWAddon/AllTheThings`, `.contrib/.db/forever/professions/mining.lua:413-520, 719`. "In 100" is for one loot. A vein is looted several times.

| Node | Number | Finds |
|---|---|---|
| Black Lotus | 176589, and 657409, new in this client and known by its name only | The lotus itself, 13468 |
| Rich Thorium Vein | 175404, and 176644, known by its name only | Arcane Crystal, 12363: 3.3 in 100, of 44,363 |
| Ooze Covered Rich Thorium Vein | 177388 | The same. It is counted with the row above |
| Heavy Thorium Vein, new in this client, Mount Hyjal | 566779 | Fel Crystal, 248819: 2.7 in 100. Torbernite, 248820: 2.2 in 100, of 4,782 |
| Small Thorium Vein, Ooze Covered Thorium Vein | 324, 150082, 176643, 123848 | **No Arcane Crystal,** in neither collection. The first leaves out what is below 0.2 in 100. In other versions of the game these veins do give it |
| Dark Iron Deposit | 165658 | Blood of the Mountain: 0.6 in 100 |

- C: all numbers of the table exist for Forever in Wowhead's service for tooltips, read on 2026-12-28.
- C, Blizzard's hotfixes of 2026-12-17: Gromsblood, Golden Sansam, Dreamfoil, Mountain Silversage, Plaguebloom, Icecap, Black Lotus, Demonsage and Marefoil "have a 1-3% chance to also contain 1 bonus Black Lotus" ([forum](https://us.forums.blizzard.com/en/wow/p/31374554), read in excerpts).
- R: Demonsage and Marefoil gave Death Lotus, 248822, in 8 of 100, by the wiki only with an enchantment on the gloves. It is a part of flasks.
- **U: what any of this costs on a realm.** No source for prices was read. That Black Lotus and Arcane Crystal are expensive is the owner's word, that Fel Crystal is comes from its part in the same kind of recipe (O).
- U: how long a Black Lotus takes to come back on this client.

## Cost

Our own measurement on a PC, LuaJIT without its compiler, whole list each time: finding the nearest of 1,000 places takes 0.02 ms, of 5,000 0.08 ms, of 26,000 0.4 ms. The game's Lua is slower. 5,000 places as texts are about 255 KB.

# Read for the radar, 2026-12-28

From a round of research of the main session, partly read again by `designer`, which is said where it is so. Same marks. Nothing was run in the game by us, apart from the owner's test at the end. No code was taken from any of these sources.

## The hollow beam is dropped

- C [10], read again: in version 1.60.2, on the test server since 18 December and without a release date, "The in-world C_Navigation frame is now disabled in Forever". All six functions of `C_Navigation` that we wanted are gone for addons.
- C [11], read again: `InGameNavigationDocumentation.lua` of the test build says `Environment = "SecureOnly"`. On 71619 it still says "All".
- O: so the hollow beam would have worked until the next update at most. And it never knew whether anything was there.
- The owner then: "to show beam once node is available, go for it", and "you investigate properly and do it, and I'll test the final result".

## The idea

The game draws the dots of tracked nodes on its minimap by itself. An addon may not read them, but it may show the map large, with the ground hidden. Then each dot is a node that is there now, in its real direction. Lights of ours below the dots tell where the player gathered before.

## The map

- C [1], read again: it covers 233.3 yards around the player outside at zoom 0, and 150 inside, by `C_Minimap.GetViewRadius()`. Going in and out sends `MINIMAP_UPDATE_ZOOM`. The size of the frame does not change what it covers: at 24 pixels it still listed every herb in range.
- C [1], read again: nodes were measured on it up to 186 yards away. **U: the furthest.**
- C [1], read again, 70862: with alpha 0 the ground is gone and the dots stay, and so does the player's arrow, until `SetIconScale(0.01)` hides both. R [12], read again: "it would be nice if the Minimap pins would respect the Alpha as well", tested without addons on 15 November.
- C [12], read again: with an alpha that is neither 0 nor 1 the map stays blank after going from outside to inside. Exactly 0 and 1 are fine.
- C [7], read again: Blizzard itself hides the ground with `C_Minimap.SetDrawGroundTextures(false)` (`Blizzard_HybridMinimap/Blizzard_HybridMinimap.lua:44, 52`). It has no line about protection. U: for our use.
- C [1]: `Minimap` is not protected, `MinimapCluster` is. So the cluster may never be moved, scaled or hidden. O: changes only outside a fight.
- C [13], read again, an addon for this client only: it does it with `ClearAllPoints`, `SetPoint` and `SetSize`, and not with `SetScale`, so that the dots keep their size. One step of `SetZoom` away and back makes the map draw itself anew. It closes at `PLAYER_REGEN_DISABLED`, "just before combat lockdown", waits a second after a login, and hides in dungeons and, if wanted, in towns.
- C: `rotateMinimap` "1" turns the map with the player. It is a setting for the account and not protected ([8] `CVars.lua:1336`, read again), and the game's options do not offer it on this client [1]. After a change Blizzard sets mask and border again (`Blizzard_Minimap/Camelot/Minimap.lua:31-60`, read again). The mask is never touched by us.
- C [7], read again: the cluster is on the strata `LOW`, the map 198 by 198 (`Blizzard_Minimap/Mainline/Minimap.xml:3, 60`), and `ZoomHitArea` below it takes the mouse.
- O: there is only one minimap. While it is the radar, its place in the corner is empty, and what other addons have hung on it goes along.

## The dots

- C [8], read again: this client has no `SetBlipTexture` and no `SetPlayerTexture`, only `SetIconScale` (`WidgetAPI.lua`, "Minimap"). It has no function that tells the present value. It makes dots up to twice as large.
- C [1], read again: a dot is about 8 units across, "a lit yellow disc with a darker ring and a yellow rim", measured as 0.92, 0.75, 0.11. It lies within about 2 units of the node. Herbs, ore and rare ones look alike.
- **C [1], read again: there is a sign for the height,** a small white triangle above or below the dot, drawn by the game. It says above or below the character, already on any slope, and not how much.
- C [1]: areas of quests ignore alpha too and flash across the screen. Their filter, `Enum.MinimapTrackingFilter.QuestPOIs`, has to be switched off meanwhile and put back (`docs/PLAN.md`, read again).
- C [1], read again: two parts of the game hang on the map and go with it, the coordinates below it (`MinimapCluster.MinimapContainer.PlayerCoords`) and the eye of the group finder (`QueueStatusButton`). That author gives them alpha 0 and no mouse meanwhile, and starts nothing in Edit Mode or with the interface for gamepads.
- C [1]: quests, members of the group and town services are dots as well.
- R: one tracking at a time. C [7], read again: `C_Minimap.GetTrackingInfo` returns name, active and spellID (`MinimapDocumentation.lua:103, 308`). The spells are Find Herbs 2383 and 8387, Find Minerals 2580 and 8388, Find Fish 43308 (`Mainline/Minimap.lua:34-41`). **U: that schools of fish are dots.**
- Reading the dots, also by moving the map under the mouse, is out. Blizzard has closed that on purpose [9].

## Our rings

- C [1], read again: `GetPlayerFacing()` counts against the clock from north, 0 to 2 pi. `UnitPosition` gives north first, then west. In dungeons, raids and battlegrounds neither can be used, so the radar stays closed there.
- O: a place is where the character stood, 2.6 yards beside the plant in the one case measured. At 1.2 units for a yard a dot then lies about 3 units beside the middle of its ring, at 5 yards about 6.
- O: the map turns with the character and not with the camera. No function for the direction of the camera was found.

## What went wrong for others

R, from their code and changelogs: the map jumped back when a fight began, signs of towns stayed as invisible tooltips, and other addons for the minimap pulled the map away. R [14]: "Minimap and FarmHud can't be displayed at the same time."

## Looked at and not used

ForeverFarmHUD and Lueur do something alike. All rights reserved or not needed: nothing of theirs was read for this or used.

## The owner's test, 2026-12-28

In the Barrens `ClosestGameObjectPosition` returned nothing for 19 herbs and veins, twice. `OBJECT_ENTERED_AOI` can be registered, and brought nothing that was seen. So there is no way to ask the game for nodes directly.

## More sources

1. As above, now also `docs/PLAN.md`
10. warcraft.wiki.gg/wiki/Patch_1.60.2/API_changes
11. github.com/Gethe/wow-ui-source, branch `forever_ptr`
12. github.com/Stanzilla/WoWUIBugs/issues/897
13. github.com/paradosi/FarmMode-Forever, MIT, `Core.lua` and `CHANGELOG.md`, version 1.1.1
14. github.com/HizurosWoWAddOns/FarmHud, GPL-3.0, only the README

# Read for the plan of the radar, 2026-12-28

By `planner`, same marks. Live is build 1.60.1 (71619), test is `forever_ptr`, 1.60.2 (71567), both of [7] and [11]. Paths below `Interface/AddOns/`, `Docs/` is `Blizzard_APIDocumentationGenerated/`. Nothing was run in the game by us. No code was taken.

## The map and a fight

- **C [1], measured on 70862 (`FOREVER-PROBE.md`, "The scan's last round"): `Minimap` moves in a fight without a block,** once in each of three fights. Two of them began while it was away, and it was home 0.3 seconds later. `Minimap:IsProtected()` is false, that of its container too, that of `MinimapCluster` true. Edit Mode entered meanwhile: home at once.
- C [7]: `SetPoint`, `ClearAllPoints`, `SetSize`, `EnableMouse`, `EnableMouseWheel`, `SetMouseClickEnabled` and `SetMouseMotionEnabled` are marked `IsProtectedFunction` (`Docs/SimpleScriptRegionResizingAPIDocumentation.lua:135, 22, 163`, `SimpleScriptRegionAPIDocumentation.lua:73, 95, 631, 642`). The game refuses them in a fight only for a protected frame. `SetAlpha`, `SetZoom`, `SetIconScale` and `C_Minimap.SetTracking` have no such mark.
- O: a frame becomes protected if a protected one hangs on it, such as a button of another addon that casts something. So `IsProtected()` has to be asked before the map is taken.
- `PLAYER_REGEN_DISABLED`: that it comes before the lockdown is only what [13] writes. Nobody has recorded it. With the first point it does not matter.

## What the game itself does with the map

- **The game puts the map nowhere again.** No Lua of the game calls `SetPoint`, `SetSize`, `SetAlpha` or `EnableMouse` on `Minimap` (searched on both). Its place is one point, `CENTER` on `MinimapCluster.MinimapContainer`, 198 by 198 (`Blizzard_Minimap/Mainline/Minimap.xml:56-63`). So after `/reload` it is back by itself, whatever was done to it.
- **Edit Mode has settings for the size of the dots and for turning,** "Icon Scale" from 50 to 200% and "Rotate Minimap" (`Blizzard_EditMode/Shared/EditModeSettingDisplayInfo.lua:127-168`, nothing in the folder `Camelot` takes them away). So the size of the dots is not always 1, and `rotateMinimap` can be the player's choice. [1] says that the options have no such setting, which is right for the options.
- C [7]: at each login and `/reload` the game writes both from Edit Mode anew, because all settings count as changed then (`EditModeSystemTemplates.lua:215-224, 385-407, 1799-1834`). O: so a crash leaves neither a turning map nor large dots behind.
- The value for the dots: `MinimapCluster:GetSettingValue(Enum.EditModeMinimapSetting.IconScale)`, in percent, 0 before Edit Mode has its data (`:483-502`). The function only reads.
- `rotateMinimap`: the event comes inside `SetCVar`, and `MinimapCluster:UpdateMinimapConfig()` runs in our call. It sets sizes, pictures and the mask, and writes no field of a table (`Camelot/Minimap.lua:31-60`). The one value that is kept is that of the setting (`Blizzard_SharedXMLBase/CvarUtil.lua:132-143`), and only this function reads it. O: so nothing of the game stays tainted by it.
- The filter for areas of quests is one that the game's menu always keeps on (`Camelot/MinimapConstants.lua:3-6`). "Uncheck All" in that menu turns it on again (`Mainline/Minimap.lua:738-747`). C, dump `CVars.lua:1056, 1052, 1059`: tracking and both zooms are saved for each character.
- C [1]: the map has two zooms, one inside and one outside. The change between them sends `MINIMAP_UPDATE_ZOOM`, and `IsIndoors()` turns first. The radius inside at zoom 0 is 150.
- The eye of the group finder hangs on the map only in its default place (`Blizzard_QueueStatusFrame/Camelot/QueueStatusFrameOverrides.lua:13-36`, `Blizzard_EditMode/Camelot/EditModePresetLayoutConstants.lua:68-73`).
- The game's key "Toggle Minimap" hides the map (`Mainline/Minimap.lua:154-167`).
- C [1]: with other addons 1,175 to 1,388 frames hung on the map. `GetTrackingInfo` makes a new table for each of about 30 kinds, 12 KB each time all are asked. So never ask it in each frame.
- C [1]: small maps with other addons that pull the map home at each `SetPoint` flashed. A frame of another addon that only hangs on the map, without being its child, goes along and stays visible.

## Place and direction of the character

- C [7]: `GetPlayerFacing()` can be nil (`Docs/PlayerScriptDocumentation.lua:828`). Neither it nor `UnitPosition` is marked as hidden. In an instance the second returns nothing (wiki).
- C [1]: north 6.2, west 1.66, south 3.24, east 4.74. `UnitPosition` was readable outside, inside a house and riding, in each of 56 samples, never nil.
- **U: both on a flight, on a ship and on a zeppelin.** `UnitPosition` also returns the continent. O: if a ship counts as a map of its own, no saved place is on it, so no ring is drawn. If it told the place on the ship with the number of the continent, rings would stand wrong for that time. Nobody has recorded that.

## Version 1.60.2, read in the test build

- **Every function and event that the radar, the full beam and the places use is in the docs of both builds with the same marks.** Compared by a script over 168 entries. The one difference: `GetInstanceInfo()` returns a twelfth value at the end, which we do not read.
- `GetProfessions`, `GetLootSourceInfo`, `IsFishingLoot`, `GetNumLootItems`, `GetLootSlotLink` and `GetInventoryItemID` have no docs in either build. The game's own code uses all but the second in both. **U: `GetLootSourceInfo` there.**
- Gone from the map: `UpdateMouseoverAtPoint`, which we do not use. New: the game cuts a piece out of the edge of the map for the eye, the clock of day and night and one more button (`Blizzard_FrameXMLUtil/Mainline/MinimapUtil.lua:66-148`). It works the angle out from `Minimap:GetCenter()`, when the eye appears or the size changes. O: if that happens while the radar is open, signs at the edge of the small map can stand a little too far inside afterwards, until the eye goes or `/reload`.
- Edit Mode, the nameplates of objects and the settings of the Interact Key are the same in both.

## Taking more than knowledge

FarmMode Forever [13] and NodeRadar [1] are under MIT. **The plan needs no code of either.** If a coder takes a piece all the same, `CREDITS.md`, which is in the zip, gets the name of the addon, its address and the whole MIT text with its own line, "Copyright (c) 2026 paradosi" or "Copyright (c) 2026 Spotnick", and the head of our file names it.

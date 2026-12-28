# Research: light beams over herbs, ore and fishing pools

**Findings of 2026-12-28, not decisions.** What was made of them is in [build-sheet.md](build-sheet.md). Nothing was run in the game by us. Marks: **C** = confirmed for this client, by a measurement of others in the game or by reading its source. **R** = reported by addon authors or players. **U** = not verified. **O** = our own conclusion. Numbers in brackets are the sources at the end. "Read again" = `designer` read it once more in the source on the same day.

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

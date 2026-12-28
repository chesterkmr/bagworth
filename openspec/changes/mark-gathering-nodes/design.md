## Context

See [proposal.md](proposal.md) for the reason. **How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** The sheet follows this plan since the rays were added. The one difference left is in decision 18. What is known of this client, with sources and marks (C, R, U, O), is in [research.md](research.md) ("research").

**Nothing in here was run in the game by us.** Two things carry the change and are the first looks of group 9: that the picture of the cursor tells the kind of a node, and that the marker still has a position on build 71619.

`UI.lua`, `Tracker.lua` and `XP.lua` need no change. `Options.lua` holds 95 of 200 locals, the new page adds about 15.

## Goals / Non-Goals

**Goals:**
- The full beam works without anything of the hollow one, and can go out in a release before it.
- Whatever is borrowed from the game is known to us at the next login, also after a crash.
- With both switches off the addon asks the game nothing new until something is gathered.
- What decides is in a file without WoW API and is tested there.

**Non-Goals:**
- Telling whether a far node is up. The client hides it.
- Taking part in the plates of the game: we hang a frame on one, and read and change nothing else of it.

## Decisions

### The files

**1. Five files, each with one question.** In the order of the TOC:

| File | What it does | Place in the TOC |
|---|---|---|
| `Gathering.lua` | No WoW API: kinds, spells, numbers of rare finds, the list of places, the nearest one, the guide of decision 8, sizes and the oval | after `RowLayout.lua` |
| `Nodes.lua` | The only file that asks the game about nodes, professions, the fishing pole and the position in yards. Hears what is gathered and saves the places | after `Zones.lua` |
| `Beams.lua` | Draws both beams, for the world and for the preview. Knows no game function but those of frames, and `GetTime` for decision 18 | after `Signs.lua`, for `ns.createCircle` |
| `NearBeam.lua` | The first switch: the borrowed settings and the plate | after `Beams.lua` |
| `FarBeam.lua` | The second switch: pin, quest and marker | after `NearBeam.lua` |

`FarBeam.lua` asks `ns.isNearBeamShown()`. `NearBeam.lua` knows nothing of `FarBeam.lua` and only calls `ns.drawFarBeam()` if there is one, so that a release without it works. *Rejected:* one file for all: it would mix what can be tested outside with what cannot.

While files load, only `CreateFrame` and `RegisterEvent` are called. Until something is gathered or a switch is on, no handler gets further than its first line. So the other tests need no new stand-ins.

### What a node is

**2. The kind comes from the picture of the cursor.** `ns.readNode(unit)` in `Nodes.lua` lets the game put the picture into a hidden texture with `SetUnitCursorTexture(texture, unit, nil, true, false)` and reads it back as file number, path and atlas. A number is compared with `GetFileIDFromPath` of the four cursor files `GatherHerbs`, `Mine`, `UnableGatherHerbs` and `UnableMine`. A path or an atlas goes to `ns.getKindByCursor(name)`, which takes only a whole name, with or without size and "Unable": "Cursor_Mine_64" and "Crosshair_GatherHerbs_32" are both in the client, "minecart" is no match.

| Rejected | Why |
|---|---|
| The number of the object against a list of all nodes | Fits every language too. But this client has new nodes, such as Poor Copper Vein, Wilted Peacebloom and Demonsage, and each later one would have no beam until our next version. The cursor needs no list, and the game itself uses the call for its icon |
| Only names or numbers learned by gathering | No full beam on the first herb of each kind |
| Names in all languages | The lists of others come from sources with an open license |

**Second way, if the first says nothing:** the number of the object (`UnitGUID`, sixth part) against the numbers in the saved places. It costs no more data, because each place has its number for decision 12 anyway. Is the number hidden or nil, there is none.

**3. What was gathered is told by two events, in every language.**
- `UNIT_SPELLCAST_SENT` for "player": the spell says the kind (`ns.GATHER_SPELLS`, from the client's own table, research), and `target` the name. This is noted. Any other spell of the player clears the note, and so do `UNIT_SPELLCAST_INTERRUPTED` and `UNIT_SPELLCAST_FAILED`, because some objects are looted without a spell.
- `LOOT_READY` within 10 seconds: if the source of the loot, `GetLootSourceInfo`, is an object, the place is saved with its number, where the character stands. If it is a creature, nothing is. If the source is hidden or missing, the place is saved without a number, because herbs and ore out of corpses have other spells. Then the note is cleared, because the event can come twice.

So skinning, chests, quest rewards and an interrupted attempt never get in. Not `UNIT_SPELLCAST_SUCCEEDED`: it does not tell what was opened. Not `LOOT_OPENED`: it was missing in 13 of 15 catches.

**4. Fishing pools have only a name, and only under the mouse.** At `WORLD_CURSOR_TOOLTIP_UPDATE`, with a fishing pole in hand and no line in the water, `C_TooltipInfo.GetWorldCursor()` gives the name of the object that is pointed at. It is noted with time and position. At `LOOT_READY`, if `IsFishingLoot()` says yes, the note is at most 120 seconds and 10 yards old, and one of the caught items is in `ns.POOL_ITEMS` (19 numbers, research), the place is saved where the character stands. "No line in the water" is between `UNIT_SPELLCAST_CHANNEL_STOP` plus 2 seconds and the next `UNIT_SPELLCAST_CHANNEL_START` of the spells 7620, 7731, 7732 and 18248. That keeps the bobber out. *Rejected:* without the 19 items: a mailbox beside the water would become a pool for good, because nothing can be deleted. A list of names: there is none with a clear license.

**5. The list of places.** `BaggregateDB.places` is a list of texts, `kind,number,continent,x,y,name`, the one that was gathered last at the end. x and y are the yards of `UnitPosition`, with one decimal. The number is 0 if it is not known. Only `Gathering.lua` writes and reads such a text, as with the lines of a session. Missing means none, and an entry that cannot be read is dropped at the login.
- `ns.addPlace` joins one of the same kind and name within 10 yards: it takes the new spot and number and moves to the end. With more than 5,000 the first one goes.
- **Cost, measured outside the game:** the nearest of 5,000 by going over all takes 0.08 ms, once a second, and only while the second switch is on and nothing is led to. 5,000 places are about 255 KB in the file of the account, beside at most 1.2 MB of loot lists. A grid is not worth it, also not for the 26,000 places of a ready-made list (0.4 ms).
- **The way in for a list later:** `ns.findNearest` takes the lists that it searches. Nothing else is built for it. A list with map and percent is turned into yards by `C_Map.GetWorldPosFromMapPos`.

*Rejected:* map and percent as the form: distances would need the size of each map, and a place near a border would be far away on the next map.

### The full beam

**6. The borrowed settings.**

| Setting | Ours | Protected in a fight |
|---|---|---|
| `SoftTargetInteract` | 3 | yes |
| `SoftTargetIconGameObject` | 1 | no |
| `SoftTargetInteractRange` | 20.25, only if it is lower | yes |
| `SoftTargetInteractArc` | 2 | no |

- `BaggregateDB.nearBeam` is true while the switch is on, and missing otherwise. `BaggregateDB.ownInteract` holds the player's own value of each setting. **It is written before the settings are, and stays saved over a logout,** as long as the switch is on. So the file on the disk always knows them, whatever happens later.
- **All reading and writing waits until 5 seconds after `PLAYER_ENTERING_WORLD`,** and for the end of a fight. With the interface for gamepads (`InputUtil.IsGamepadUIEnabled()`) nothing is written, because the game has values of its own there. A character without Herbalism and Mining borrows nothing.
- `CVAR_UPDATE` counts only after these 5 seconds, not while we write, not with the gamepad interface, and not after `PLAYER_LOGOUT`. Is `SoftTargetInteract` then no longer 3, the switch goes off, the other three go back, and the page says why until the next click or login. Is one of the others changed, its own value is forgotten, so that it is not put back over the new one.
- 20.25 is our mark. No option of the game and no addon we know writes it. See decision 14.
- **While the switch is on and a character borrows nothing,** whatever is still ours goes back once after the login, and later changes go straight into `ownInteract`. Otherwise a choice that the player makes with that character would be undone by the next one.

*Rejected:* `SetTempCVar`: whether such a value goes away at a crash or a logout is not known, and the game uses it for gamepads.

**7. The plate.** `NAME_PLATE_UNIT_ADDED` and `_REMOVED` for a unit that `UnitIsGameObject`. The unit is remembered also in a fight, and what it is gets asked when the beam may come. `Beams.lua` makes one frame on `UIParent`, once, and moves it onto the plate with `SetParent`: behind the game's icon, `SetIgnoreParentAlpha(true)`, `SetIgnoreParentScale(true)` and the scale of `UIParent`, because plates have another one. Its sizes are those of the sheet times `UIParent:GetHeight() / 768`, worked out when it comes.
- **Never ask the plate, our frame on it or any part of that for an edge, a size or a place.** The game raises an error (research). All sizes are known before, and the width of a text is measured on a text that hangs on `UIParent`.
- When the plate goes, the beam goes with it, at once.
- Our own sign stands there only if the setting `SoftTargetIconInteract` is off. We do not look at the icon of the game.
- `PLAYER_REGEN_DISABLED` hides the beam, `PLAYER_REGEN_ENABLED` looks at the remembered unit again.

### The hollow beam

**8. A guide without WoW API decides.** `ns.stepGuide(guide, now, facts)` in `Gathering.lua` gets where the character is, which kinds count, whether something is picked and whether the first switch is on. It returns what to show: nothing, a place with its distance, or "Looks empty". It knows the numbers of the sheet: 200, 15 and 1.5 seconds, 3 seconds, 10 yards, 20 yards for pools, 10 minutes. `FarBeam.lua` calls it once a second by a ticker, as long as the switch is on and a profession fits, and 5 times a second from decision 11 while the beam is shown.
- **Picked** is any object with a plate, and `UnitExists("softinteract")` for people. While something is picked that is no herb and no vein, the 1.5 seconds stand still.
- The distance is ours, from `UnitPosition`, and not `C_Navigation.GetDistance()`, which can return nothing.
- What is left out until when, and when a place was found empty, is kept in memory only.
- Which place goes first is decision 13.

**9. Pin and quest.** Only `FarBeam.lua` touches them, and only `lead` and `giveBack` in it.
- **Before the first pin:** `C_Map.HasUserWaypoint()` has to be false, and either nothing is tracked or a quest. Anything else is the player's: the beam waits, and the note names the map pin.
- **`lead`:** note `GetSuperTrackedQuestID()`, turn the yards into a point with `C_Map.GetMapPosFromWorldPos(continent, CreateVector2D(x, y), map)`, first on the map where the character is (`GetBestMapForUnit`, measured by others) and, if the point is not on it, without a map. Ask `CanSetUserWaypointOnMap`, then `SetUserWaypoint` with a **height of 7161.5 as our mark,** which the game keeps and its marker ignores, and `SetSuperTrackedUserWaypoint(true)`. For the next place the same without the note. If the map takes no pin, the place is left out for 10 minutes.
- **`giveBack`:** first the tracking off, then the pin, and the pin only if it still has our mark. Then the quest, if it is still in the log (`C_QuestLog.GetLogIndexForQuestID`) and nothing else is tracked.
- **When:** nothing to lead to for 10 seconds, `IsResting()`, switch off, a pin of the player, `PLAYER_LOGOUT`. A loading screen into a dungeon, a flight and death count as nothing to lead to. In a fight nothing is touched, only `PLAYER_LOGOUT` works there too: the docs restrict none of these calls, and one author saw no block.
- **At `USER_WAYPOINT_UPDATED` and `SUPER_TRACKING_CHANGED`** we compare what is there with what we have set, because the first comes inside our own call and the second later or not at all. No pin any more: the player has removed ours, so the place is left out for 10 minutes. Another pin: it is the player's, only the quest goes back. Our pin, but something else tracked: note a quest as the one to give back, and take the marker again. The second time within 10 seconds: take our pin away, leave the marker, and wait until nothing is tracked, the switch is clicked, or the next login. Our pin and nothing tracked: track it again, at most once in 2 seconds.

**10. No position.** The marker is drawn only while `C_Navigation.GetFrame()` gives a frame and `HasValidScreenPosition()` is true. If that was not once so within 10 seconds after a pin was set, `giveBack` runs, and nothing is tried until the next login or `/reload`. `C_Navigation.GetTargetState()` is not asked: it is always Invalid since 71037. `NAVIGATION_FRAME_DESTROYED` takes our frame off the marker, `_CREATED` puts it back.

**11. The one `OnUpdate` of the addon.** The frame of the hollow beam has one, and it runs only while that frame is shown. The place in the world follows by its anchor. But whether the place has left the screen, and the point of the sign on the oval, change with every turn of the camera, and no event tells. Size and yards change there too, every 0.2 seconds. *Rejected:* a ticker of 0.2 seconds for all: the sign would jump, and after a turn the beam would hang at the edge of the screen for a moment. The skill `wow-addon-coding` gets this exception.

### Rare finds

**12. A fixed list of four numbers, `ns.hasRareFind(number)` in `Gathering.lua`:** 176589 Black Lotus, 175404 Rich Thorium Vein, 177388 Ooze Covered Rich Thorium Vein, 566779 Heavy Thorium Vein. Sources and chances are in research, "Nodes with something expensive in them". The numbers are facts, read from two collections under MIT, no text or code of them is used. The head of the file says so. **What belongs on it:** the find is what the node is there for, or everybody gets it from about 1 of 10 nodes, and it is a part of the most expensive recipes. A rich vein gives a crystal in 3.3 of 100 loots, and about three loots for each vein are an estimate. The eight herbs with 1 to 3 lotuses in 100 are below that. Demonsage and Marefoil give Death Lotus in 8 of 100, but by the wiki only with an enchantment on the gloves. Their numbers, 566786 and 566788, are easy to add.

| Rejected | Why |
|---|---|
| **Prices from TradeSkillMaster** through `TSM.lua` | Not every player has it. It needs a second list, of what each node gives and how often, and a limit in gold. By the highest possible find nearly every herb of a high level would count since 17 December, because it can hold a Black Lotus. By the average a full Dreamfoil could beat a thorium vein. And the same vein would be marked on one day and not on the next |
| **The rule of `signal-valuable-loot`** | It is an idea and not built. Its amount is for one line of loot that has a price. A node has none before it is gathered. To have one meaning of the word, ours is "rare find" in code and docs, and `designer` avoids "valuable" in texts |
| Learned from what the player looted | The first Rich Thorium Vein would have no highlight, and most of the next ones neither |

`Beams.lua` gets `hasRareFind` with each drawing. For a place without a number, and where the number is hidden, it is false, so there are no rays.

**13. What goes first.** `ns.findNearest` compares distances. A place with a rare find counts as half as far, if it is at most 100 yards away and was not found empty in the last hour. *Rejected:* always the rare one first: with many possible places for a Black Lotus the beam would mostly lead to empty ones. Only the look and no right of way: it would be passed by for a Peacebloom 5 yards nearer. While the beam leads, nothing pulls it away, as the sheet has it for every place.

**18. The rays** (sheet, "Parts in the world" and "Motion and sound"). **They are built together with their beam, in groups 2, 3 and 5, and not in a group of their own:** the frame of each beam has to hold them from the start, and its tests draw them anyway.
- One function in `Beams.lua` makes and draws every star: a frame with three textures of `Beam` for each ray, all black ones below all gold ones, and these below all white ones. It gets the angles, the length and the width. The full beam has 4 rays. The frame of the hollow one has 7, of which the beam shows 5 and the sign at the edge all, turned with the arrow. The preview has 8 small ones that never move.
- Each drawing sets all of them, also to hidden, because the frames are used again.
- **The opening** is one `Scale` animation of the star's frame around its middle, from .3 to 1. So the rays also get wider, where the sheet only names their length. *Rejected:* a new length in each frame. It would need a second `OnUpdate`.
- **The minute is one time for both beams,** a local of `Beams.lua`: when rays opened last. It is not saved, so after `/reload` the next ones open. `ns.mayRaysOpen(openedAt, now, isAfterFight)` in `Gathering.lua` says yes if there was none yet or 60 seconds have passed, and always no after a fight. Rays that are there at once do not start a new minute. *Rejected:* a minute for each node: a row of rich veins would open one after another, and we would have to remember nodes that have no place yet.
- **A beam comes** when its column was not there before, also when a place comes back from the edge of the screen. The sign at the edge never opens its rays. `NearBeam.lua` and `FarBeam.lua` say with each drawing whether it is the first one after a fight.

### What goes back, and when

**14. The four ways a session can end.**

| | Settings | Pin and quest |
|---|---|---|
| Logout, `/reload`, and with it switching the addon off in the game's list | Back at `PLAYER_LOGOUT`. Written again 5 seconds after the next login | Back at `PLAYER_LOGOUT` |
| The same in a fight | The game refuses `SoftTargetInteract` and the range. `ownInteract` is on the disk, so the next login knows | Back |
| Crash, switch on since an earlier logout | Still ours. `ownInteract` is on the disk from that logout. The next login sees our values and leaves `ownInteract` as it is | A pin with our mark goes at the next login. **The quest is not known any more** |
| Crash in the session in which the switch was turned on | Nothing is on the disk, and the switch is off. The range is 20.25: so the game's defaults are set (`C_CVar.GetCVarDefault`), each only where our value is. **The player's own values are lost.** Had the player a higher range already, our mark is missing, and the settings stay ours | The same |

At a login, 5 seconds after entering, for each setting: is it the own value, write ours. Is it ours, leave it. Is it something else, somebody changed it meanwhile: that is the new own value, then write ours. Is the switch off and `ownInteract` still there, put back what is ours and delete it.

**Cannot be put back:** what the last two rows say, and everything if the addon is removed after a crash or after a logout in a fight.

### Pictures and page

**15. The pictures.** `luajit tools/draw_beams.lua write`, from the root of the repo, writes `images/Beam.tga`, `images/BeamHollow.tga` and `images/BeamRing.tga`: type 2, 32 bit, upper left corner first, the form that one addon was seen with in this client. Without the word "write" the script only returns its functions, for the test. The shapes are the functions `bell` and `rails` of the mockup's script, and the strengths from top to bottom are in the sheet. `Beam` and `BeamHollow` are white. **`BeamRing` has its own colors,** because one tint cannot make gold, white and black.
- The texture path is `"Interface\\AddOns\\" .. addonName .. "\\images\\Beam"`.
- `.pkgmeta` leaves out `tools`. `images` stays in the zip.
- `tests/toc_test.lua` also looks at `images/`: each picture that a Lua file names is there, and each one there is named.
- LuaJIT is the one tool that is on both computers. *Rejected:* Python, which is not on the Windows PC, and a browser.

**16. The page** stands in `Options.lua`, with `createPage`, `addHeading` and `addSwitch` as they are. Only the box with the preview is new. Its beams are made by `Beams.lua` with a factor for the size. In a release before group 6 the page has one switch, and the full beam and the line about the rays in its preview, and the question of Defaults ends after its first sentence.

The notes of the second switch come from `ns.getFarBeamState()`, which returns the first that applies: no profession, no position, a pin of the player, another addon. The one about the position stays until the next login or `/reload`, also if the player sets a pin meanwhile, but only while the switch is on.

**17. Asked for hidden values, protected calls and fights.** `Docs/` is the folder of the generated docs, build 71619.

| Call or event | Docs | Hidden, protected | What we do |
|---|---|---|---|
| `C_CVar.GetCVar`, `GetCVarBool`, `GetCVarDefault` | `CVarDocumentation.lua:20, 51, 66` | no | |
| `C_CVar.SetCVar` | `:131` | Two settings are refused in a fight (dump, `CVars.lua:1458, 1462`) | Only outside a fight |
| `CVAR_UPDATE` | `ConsoleDocumentation.lua:176` | no | Compare the name in small letters |
| `UnitName(unit)` | `UnitDocumentation.lua:2489` | Hidden for units that are no players | `issecretvalue`, then no text |
| `UnitGUID(unit)` | `:1241` | The same, and nil | `type`, then `issecretvalue`, then no number |
| `UnitIsGameObject`, `UnitExists` | `:1993, 1192` | no | |
| `SetUnitCursorTexture` | `:595` | no | |
| `C_NamePlate.GetNamePlateForUnit` | `NamePlateDocumentation.lua:11` | The frame must not be measured | Decision 7 |
| `NAME_PLATE_UNIT_ADDED`, `_REMOVED` | `NamePlateManagerDocumentation.lua:120, 141` | no | |
| `UNIT_SPELLCAST_SENT` | `UnitDocumentation.lua:4805` | Not for the player, but `target` can be hidden | `type` and `issecretvalue(target)`, then nothing is noted |
| `UNIT_SPELLCAST_CHANNEL_START`, `_STOP`, `_INTERRUPTED`, `_FAILED` | `:4615, 4629, 4744, 4716` | Not for the player | |
| `LOOT_READY` | `LootDocumentation.lua:231` | no | |
| `GetLootSourceInfo`, `IsFishingLoot`, `GetNumLootItems`, `GetLootSlotLink`, `GetProfessions`, `GetProfessionInfo`, `GetInventoryItemID` | None. In the dump of 71619, `GlobalAPI.lua:5577, 6071, 5674, 5575, 5757, 5756, 5506`. The first four are recorded, the two for professions are used by the game (`Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:21, 55`) | Not known | `type` and `issecretvalue` for the source of the loot |
| `C_TooltipInfo.GetWorldCursor`, `WORLD_CURSOR_TOOLTIP_UPDATE` | `TooltipInfoDocumentation.lua:1345`, `CursorDocumentation.lua:52` | The text was plain on about 71427. Texts of the minimap are hidden | `type` and `issecretvalue` for the text |
| `UnitPosition` | `UnitDocumentation.lua:2714` | no. Nothing in an instance | Ask for nil |
| `C_Map.GetBestMapForUnit`, `GetMapPosFromWorldPos`, `CanSetUserWaypointOnMap`, `HasUserWaypoint`, `GetUserWaypoint`, `SetUserWaypoint`, `ClearUserWaypoint` | `MapDocumentation.lua:49, 381, 11, 524, 454, 599, 26`. `UiMapPoint`: `Blizzard_ObjectAPI/Mainline/UiMapPoint.lua:3` | no. Some return nothing | Ask for nil |
| `C_SuperTrack.GetSuperTrackedQuestID`, `IsSuperTrackingAnything`, `IsSuperTrackingQuest`, `IsSuperTrackingUserWaypoint`, `SetSuperTrackedQuestID`, `SetSuperTrackedUserWaypoint` | `SuperTrackManagerDocumentation.lua:65, 83, 119, 128, 159, 169` | no | |
| `C_Navigation.GetFrame`, `HasValidScreenPosition`, `WasClampedToScreen` | `InGameNavigationDocumentation.lua:21, 67, 76` | no | |
| `GetCenter()` of that frame | `SimpleScriptRegionAPIDocumentation.lua:145` | Hidden if its anchor is. One addon read it on 70450 | `type` and `issecretvalue`, then no sign at the edge |
| `UnitIsDeadOrGhost`, `UnitOnTaxi`, `IsResting`, `PLAYER_UPDATE_RESTING` | `UnitDocumentation.lua:1931, 2570`, `PlayerScriptDocumentation.lua:1471`, `UnitDocumentation.lua:3992` | no | |
| `SetIgnoreParentAlpha`, `SetIgnoreParentScale`, `SetGradient`, `SetRotation` | `SimpleFrameAPIDocumentation.lua:1364, 1374`, `SimpleTextureBaseAPIDocumentation.lua:439, 527` | no | |

Dungeon, raid and battleground come from `ns.getZone()`. If it gives no name, there is no beam and no place is saved.

## Risks / Trade-offs

- [The cursor's picture cannot be read back on 71619] → The numbers of gathered nodes take over, except for the first of a kind. Look 9.2 tells, before any release.
- [The marker has no position on 71619] → Decision 10. Groups 1 to 4 are of use without it.
- [Two addons borrow the same settings] → Each value goes back only if ours is still there. What the player has in the end depends on who is last, and is never worse than the Interact Key staying on.
- [The game does not keep the height of a pin over a login] → After a crash our pin counts as the player's. The beam waits, and the page says for what.
- [A healing spell lands on somebody else] → In the tooltip of the switch. Look 9.9.
- [A wrong pool cannot be deleted] → Decision 4 keeps most out. The way to delete is not part of this change.
- [The client cuts a turned picture off, or turns it another way] → Look 9.11 tells. Then the rays are only at 0, 90 and 180 degrees, with `SetTexCoord` (sheet). If the opening looks bad, they fade in.
- [`OnUpdate` costs time] → It runs only while a far beam is shown, with two questions to the game and one point. Blizzard's own marker does more in each frame.

## Migration Plan

Nothing saved changes its form. v0.0.18-alpha does not know the new fields and leaves them as they are, and the settings were given back at the logout before. An update needs a restart of the game, because files and pictures are new.

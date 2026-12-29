# Research: skill, color and arrow for the light beam, and the places of GatherMate2

Read on 2026-12-29 for WoW Forever 1.60.1. Marks: **C** confirmed for this client, **R** reported by authors of addons or by players, **U** unverified, **O** our own conclusion. Nothing here was run in the game by us. `Docs/` is `Blizzard_APIDocumentationGenerated/` below `Interface/AddOns/`, build 71619. Numbers in brackets are the sources at the end. What is known about nameplates, the Interact Key, the radar and the places is in `research.md` of `mark-gathering-nodes`.

## The skill

- **C [1], build 70450:** `C_SkillInfo.GetSkillLineInfoByID(182)` returns plain values, among them `rank`, `modifier` (the bonus) and `maxRank`, and nil for a profession that the character does not have. 182 is Herbalism, 186 Mining (`Docs/SkillInfoDocumentation.lua:74, 113`).
- **C [1]:** `SKILL_LINES_CHANGED` comes with each new point, and `rank` reads new at once.
- **C [1]:** the game's tooltip of a herb in the world shows the line of the profession in the color of its difficulty: orange (ff8040) at 23 above the needed skill, yellow at 37 above, red (ff2020) below it.
- **C [1]:** a herb that is too hard is refused with `UI_ERROR_MESSAGE`, type 291, "Requires Herbalism 50". Without the profession it is type 290, "Requires Herbalism". The words are the client's strings `ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI`, "Requires %s %d", and `ERR_USE_LOCKED_WITH_SPELL_S` (`GlobalStrings/enUS.lua:9242, 9243`). **O:** so a number that we don't know can be learned from a refusal.
- **R:** a point is sure from the needed skill on (orange), likely from 25 above (yellow), seldom from 65 above for herbs and 50 for ore (green), and gone from 100 above (gray). The two colors that [1] saw fit to that.
- **R:** the color goes by the plain skill, whether one can gather by skill and bonus together. **U** for the bonus on this client.
- **O:** at the present maximum (75, 150, 225, 300) no point comes, whatever the color.

## The skill that each node needs

The addon knows 153 numbers of herbs and veins (`Gathering.lua`). For **108** of them the needed skill was found. The other **45** are second versions of herbs. Facts only, no code taken.

Sources, as letters: **A** AllTheThings [2], **G** GatherLite [3], **H** HerbalismAssistant [4], by the number of the object. **N** NodeRadar [1], **R** GatherReady [5], **P** GatherRadar [6], **S** gathering-guide-forever [7], by the English name. S is the most independent one: data of objects from CMaNGOS, joined with the table of locks of the Forever client, build 70959. Most of the others go back to Wowhead or to lists for Classic, so that they agree does not mean "proven twice". **No two sources disagree.** Proven in the game (C [1]): Mageroyal, 50.

**Ore**

| Skill | Name | Numbers | Sources |
|---|---|---|---|
| 1 | Chunk of Amber | 656332 | GP |
| 1 | Copper Vein | 1731, 2055, 3763, 103713, 103714 | GNRS |
| 1 | Large Chunk of Amber | 656333 | G, **only one source** |
| 1 | Poor Copper Vein | 562111 | GNS |
| 65 | Incendicite Mineral Vein | 1610, 1667 | GNRS |
| 65 | Tin Vein | 1732, 2054, 3764, 103711 | AGNRS |
| 65 | Tin Vein | 103709 | GNRS |
| 75 | Lesser Bloodstone Deposit | 2653 | GNRS |
| 75 | Ooze Covered Silver Vein | 73940 | AGNS |
| 75 | Silver Vein | 1733, 105569 | AGNRS |
| 125 | Cold Iron Deposit | 439558 | GP |
| 125 | Iron Deposit | 1735 | AGNRS |
| 125 | Iron Deposit | 73939, 103710, 103712 | GNRS |
| 150 | Indurium Mineral Vein | 19903 | GNRS |
| 155 | Gold Vein | 1734, 150080, 181109 | AGNRS |
| 155 | Ooze Covered Gold Vein | 73941 | AGNS |
| 175 | Fools Gold Vein | 439628 | GP |
| 175 | Mithril Deposit | 2040, 150079, 176645 | AGNRS |
| 175 | Ooze Covered Mithril Deposit | 123310 | AGNS |
| 230 | Dark Iron Deposit | 165658 | AGNRS |
| 230 | Ooze Covered Truesilver Deposit | 123309 | AGNS |
| 230 | Truesilver Deposit | 2047, 150081, 181108 | AGNRS |
| 245 | Greater Moonstone Formation | 439815 | GP |
| 245 | Ooze Covered Thorium Vein | 123848 | AGNS |
| 245 | Small Thorium Vein | 324, 150082, 176643 | AGNRS |
| 245 | Starsilver Vein | 439778 | GP |
| 275 | Hakkari Thorium Vein | 180215 | GS |
| 275 | Ooze Covered Rich Thorium Vein | 177388 | AGNS |
| 275 | Rich Thorium Vein | 175404 | AGNRS |
| 275 | Rich Thorium Vein | 176644 | GNRS |
| 300 | Heavy Thorium Vein | 566779 | AGPS |
| 305 | Large Obsidian Chunk | 181069 | AGS |
| 305 | Small Obsidian Chunk | 181068 | AGS |
**Herbs**

| Skill | Name | Numbers | Sources |
|---|---|---|---|
| 1 | Hyjal Silphium | 654624 | G, **only one source** |
| 1 | Peacebloom | 1618, 3724 | GHNRS |
| 1 | Silverleaf | 1617, 3725 | GHNRS |
| 1 | Stunted Silverleaf | 656161 | GHNS |
| 1 | Wilted Peacebloom | 656160 | GHNS |
| 15 | Earthroot | 1619, 3726 | AGHNRS |
| 50 | Mageroyal | 1620, 3727 | AGHNRS |
| 70 | Briarthorn | 1621, 3729 | AGHNRS |
| 85 | Stranglekelp | 2045 | AGHNRS |
| 100 | Bruiseweed | 1622, 3730 | AGHNRS |
| 115 | Wild Steelbloom | 1623 | AGHNRS |
| 120 | Grave Moss | 1628 | AGHNRS |
| 125 | Kingsblood | 1624 | AGHNRS |
| 125 | Nightmare Moss | 439557 | GP |
| 150 | Liferoot | 2041 | AGHNRS |
| 160 | Fadeleaf | 2042 | AGHNRS |
| 170 | Goldthorn | 2046 | AGHNRS |
| 185 | Khadgar's Whisker | 2043 | AGHNRS |
| 195 | Wintersbite | 2044 | AGHNRS |
| 205 | Dreamroot | 439627 | GP |
| 205 | Firebloom | 2866 | AGHNRS |
| 210 | Purple Lotus | 142140 | AGHNRS |
| 210 | Purple Lotus | 180165 | GHNRS |
| 220 | Arthas' Tears | 142141, 176642 | AGHNRS |
| 230 | Sungrass | 142142, 176636 | AGHNRS |
| 230 | Sungrass | 180164 | GHNRS |
| 235 | Blindweed | 142143 | AGHNRS |
| 235 | Blindweed | 183046 | GNRS |
| 245 | Ghost Mushroom | 142144 | AGHNRS |
| 250 | Gromsblood | 142145, 176637 | AGHNRS |
| 250 | Moonroot | 439810 | GP |
| 250 | Star Lotus | 439762 | GP |
| 260 | Golden Sansam | 176583, 176638 | AGHNRS |
| 260 | Golden Sansam | 180167 | GHNRS |
| 270 | Dreamfoil | 176584, 176639 | AGHNRS |
| 270 | Dreamfoil | 180168 | GHNRS |
| 280 | Mountain Silversage | 176586, 176640 | AGHNRS |
| 280 | Mountain Silversage | 180166 | GHNRS |
| 285 | Sorrowmoss | 176587, 176641 | AGH |
| 290 | Icecap | 176588 | AGHNRS |
| 300 | Black Lotus | 176589 | AGHNRS |
| 300 | Demonsage | 566786 | GHS |
| 300 | Marefoil | 566788 | HS |
"Plaguebloom" is the old name of Sorrowmoss.

**The 45 second versions.** U: very likely what the racial skill Cultivation of the Tauren grows, and what can be picked without any skill. No source gives a number for them. So the beam shows only their name, in the chosen color.

| Name | Numbers | The ordinary one needs |
|---|---|---|
| Silverleaf | 657380, 657457 | 1 |
| Peacebloom | 657382, 657456 | 1 |
| Earthroot | 657383, 657458 | 15 |
| Mageroyal | 657384, 657459 | 50 |
| Briarthorn | 657385, 657460 | 70 |
| Bruiseweed | 657386, 657461 | 100 |
| Wild Steelbloom | 657387 | 115 |
| Kingsblood | 657388 | 125 |
| Grave Moss | 657389 | 120 |
| Liferoot | 657390 | 150 |
| Fadeleaf | 657391 | 160 |
| Khadgar's Whisker | 657392 | 185 |
| Wintersbite | 657393 | 195 |
| Stranglekelp | 657394 | 85 |
| Firebloom | 657395 | 205 |
| Purple Lotus | 657396 | 210 |
| Goldthorn | 657397 | 170 |
| Arthas' Tears | 657398, 657468 | 220 |
| Sungrass | 657399, 657462 | 230 |
| Blindweed | 657400 | 235 |
| Ghost Mushroom | 657401 | 245 |
| Gromsblood | 657402, 657463 | 250 |
| Golden Sansam | 657403, 657464 | 260 |
| Dreamfoil | 657404, 657465 | 270 |
| Mountain Silversage | 657405, 657466 | 280 |
| Icecap | 657406 | 290 |
| Plaguebloom | 657408, 657467 | 285 |
| Black Lotus | 657409 | 300 |
| Demonsage | 657410 | 300 |
| Marefoil | 657411 | 300 |
| Wilted Peacebloom | 657454 | 1 |
| Stunted Silverleaf | 657455 | 1 |
## The arrow

- **C, docs:** `C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)`: "Returns whether the unit to which the nameplate is attached is behind the player's camera." And the event `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED` with the unit and yes or no (`Docs/NamePlateManagerDocumentation.lua:30, 128`). The game's own nameplates use the event (`Blizzard_NamePlates/Blizzard_NamePlateUnitFrame.lua:119, 530`). **U for objects such as herbs.**
- **C, docs:** `SetClampedToScreen` and `SetClampRectInsets` exist (`Docs/SimpleFrameAPIDocumentation.lua:1207, 1193`). The first is marked `IsProtectedFunction`, so in a fight the game refuses it for a protected frame. **U: whether a frame that hangs on a nameplate is held at the edge of the screen, and whether the plate of a herb is still there when the herb is off the screen.**
- **C:** the game raises an error for whoever asks something on a plate for its place or size (`forever-api.md`, "Nodes and nameplates"). So no addon can work out from the beam where the herb is.
- **R, patch 8.2, "done to disable drawing lines to nameplates":** nothing may be anchored to a nameplate and to something else at once. So no line and no trail from the character to the herb.
- **C, tried by the owner's side in the game:** the picture of the cursor over a herb does not tell whether it is in reach.
- **C [1]:** `UnitPosition` and `GetPlayerFacing` are readable outside. So the way to a remembered place can be worked out. **O:** a place is where the character stood, about 2 yards beside the plant. That makes the direction wrong by about 8 degrees at 15 yards, 12 at 10, 24 at 5.
- **C:** the camera can be turned away from where the character looks. **O:** the arrow goes by the character, "behind you" by the camera.

## The color

- **C:** `ColorPickerFrame:SetupColorPickerAndShow(info)` opens the game's palette, with `r`, `g`, `b`, `hasOpacity`, `swatchFunc` and `cancelFunc` (`Blizzard_ColorPickerFrame/Mainline/ColorPickerFrame.lua:158`). The game's options of the chat use it (`Blizzard_ChatFrame/Mainline/ChatConfigFrame.lua:1550`).
- **O:** contrast of the light against a ground, worked out from the drawn grounds. The dark edge carries it where the number is low.

| Color | Grass | Dark red | Sand | Snow | Night |
|---|---|---|---|---|---|
| Gold | 3.5 | 4.7 | 1.2 | 1.3 | 10.8 |
| Sky blue | 2.9 | 3.8 | 1.0 | 1.6 | 8.9 |
| Green | 3.9 | 5.2 | 1.3 | 1.2 | 12 |
| Violet | 2.3 | 3.1 | 1.3 | 1.9 | 7.2 |
| Pink | 2.4 | 3.2 | 1.2 | 1.9 | 7.4 |

## The places of GatherMate2

Read in its source [8], `master` of 2026-12-12. **Its license is not clear: its `LICENSE.txt` names the GPL, its TOC says `X-License: ARR`, all rights reserved, and its data pack names none. So no code and no place of it ever comes into Baggregate.** We only ask it while it runs, as with TradeSkillMaster.

- **C, source:** its TOC names Interface 16001. **U: never run beside Baggregate.**
- **R:** it is there as the global `GatherMate2`. **C, source:** its own files call `GetNodesForZone(zone, nodeType)`, which goes through pairs of a coded place and a number (`Display.lua:762`), `DecodeLoc(place)`, which returns x and y on the map of the zone (`:475, 779`), `GetNameForNode(nodeType, number)` (`:460`) and `GetIDForNode(nodeType, name)` (`:196`). The zone is the number of a map, as in `C_Map`.
- **C, source:** the kinds are "Herb Gathering", "Mining" and "Fishing" (`Constants.lua:15, 185, 386`). It has others too, such as "Treasure", which we don't ask for.
- **C, source: its numbers are its own,** not those of the game's objects. So a place of it can only be compared with a beam by the name, which it has in the language of the client. Versions of a herb are one for it: a Wilted Peacebloom counts as Peacebloom (`Constants.lua:387`).
- **C, source:** it knows the four with a rare find: Black Lotus, Rich Thorium Vein, Ooze Covered Rich Thorium Vein and Heavy Thorium Vein (`Constants.lua:427, 205, 202, 375`). Hakkari Thorium Vein is left out there.
- `C_Map.GetWorldPosFromMapPos(uiMapID, position)` turns a place on a map into the continent and the yards that we use, and may return nothing (`Docs/MapDocumentation.lua:506`).
- **C, source: it draws for the zone of the player only** (`Display.lua:655`). Its signs on the minimap hang on the minimap, which is invisible while our radar is open (`RadarMap.lua`). **O:** so with the radar open they are gone, and our rings have to stand in for them.
- **C, source:** the player can hide kinds in its options (`Config.lua:432-456`). **U: whether `GetNodesForZone` leaves those out.**
- **C, source:** its data pack is the addon `GatherMate2_Data`. The player takes its places over with a button in the options of GatherMate2 (`Config.lua:1111-1188`), after that they are in the same list as the own ones. **U: whether that pack has places for this client, how many, and how exact they are.** Nothing tells an own place from one of the pack.

## Sources

1. github.com/Spotnick2/NodeRadar, MIT, `docs/FOREVER-PROBE.md`
2. github.com/ATTWoWAddon/AllTheThings, MIT
3. github.com/Wuild/GatherLite, LICENSE says MIT, its TOC "GPL-3.0-or-later distribution"
4. github.com/Aipickk/HerbalismAssistant, MIT
5. github.com/justinabrahms/GatherReady, MIT
6. github.com/Pirson-s-Addons/GatherRadar, MIT
7. github.com/cjber/gathering-guide-forever, GPL-3.0
8. github.com/Nevcairiel/GatherMate2, LICENSE.txt names the GPL, its TOC "ARR"

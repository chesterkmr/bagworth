## Context

See [proposal.md](proposal.md) for the reason. **How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** Where this plan leaves the sheet, the table "Where this leaves the build sheet" says so. What is known, with sources and marks (C, R, U, O), is in [research.md](research.md) ("research"). GM is the addon GatherMate2.

**State:** `mark-gathering-nodes` is out as v0.0.20-alpha. The owner has seen the beam in the game, on 2026-12-29, but not the radar.

**The owner's first test is why decision 2 comes before everything else.** A stand-in in the tests said that the picture of the cursor can be read. In the game it cannot, and the beam did not come. Of the calls below only a few were seen on this client, and none by us.

`Options.lua` holds about 120 of 200 locals.

## Goals / Non-Goals

**Goals:**
- The beam comes, looks and goes as today, whatever any of the additions does.
- Each group of the tasks can go out alone, also without the ones after it.
- What decides is in files without WoW API and is tested there.
- With "Herbs and ore nearby" off nothing new is asked, apart from GM's places for the radar and for the page.

**Non-Goals:**
- Finding out where a node is. The game raises an error for whoever asks a nameplate for its place.
- Making a second list of places out of those of GM.

## Decisions

### The files

**1. Three new files, and the rest goes where its like already is.**

| File | What it does | Place in the TOC |
|---|---|---|
| `BeamRules.lua` | No WoW API: what the skill line says, whether a node is too hard, how a color is made lighter, the one spot, the way to it, and which arrow is there | after `RadarRules.lua` |
| `Arrow.lua` | The switch "Arrow to the beam", the arrow with "Behind you", and when the sign at the edge is there | after `Beams.lua` |
| `GatherMate.lua` | **The only file that asks GM.** Draws nothing and listens to nothing, as `TSM.lua` | after `Nodes.lua` |

`Gathering.lua` gets the needed skill of each number, `Nodes.lua` asks for the own skill, `Beams.lua` draws everything on the plate, `NearBeam.lua` puts it together. *Rejected:* the arrow in `Beams.lua`: that file decides nothing and has no motion that depends on where the character is.

### The beam comes first

**2. Nothing new stands between a node and its beam.** `look` in `NearBeam.lua` keeps its order:
1. `ns.readNode`, the professions and the plate, as today.
2. The own skill, in a `pcall`. In any doubt it is nil, and the beam is drawn as today: name alone, in the chosen color.
3. `ns.drawFullBeam`, as today, with the skill line as a part of the label.
4. Only then the additions, each in a `pcall`: refusal, sign at the edge, arrow. **An error in one of them ends only that one, until the next login or `/reload`, and goes on to `geterrorhandler()` once.**

- New events are registered on frames of their own, not in the list that `NearBeam.lua` hands to `ns.listen`: a name that the game does not know would raise an error there and end the beam.
- Everything that the game or GM returns is asked with `type`, then `issecretvalue`, before anything else touches it.

**For each call that nobody has seen on this client:**

| Call | Returns nothing, a hidden value or an error | The beam |
|---|---|---|
| `C_SkillInfo.GetSkillLineInfoByID` (seen by NodeRadar on 70450) | No skill line, never gray | As today |
| `UI_ERROR_MESSAGE` with other words, or none | Nothing is learned from a refusal | As it is |
| Atlas `communities-icon-lock`, file `Minimap-PositionArrows` | The sign or the place after the line is empty. The words say it all the same | Stays |
| `C_NamePlateManager.IsNamePlateUnitBehindCamera` and its event | Counts as not behind: no "Behind you" | Stays |
| `SetClampedToScreen`, `SetClampRectInsets` | On an error there is no sign at the edge. If they work and hold nothing, it lies unseen on the sign of the beam | Stays |
| `UnitPosition`, `GetPlayerFacing` | No arrow toward a place, "Behind you" goes on | Stays |
| `ColorPickerFrame:SetupColorPickerAndShow` | The last square does nothing. The other five work | Keeps its color |
| All of GM, `C_Map.GetBestMapForUnit`, `C_Map.GetWorldPosFromMapPos` | No places of GM. Own places go on, for arrow and radar | Stays |

### The skill

**3. The needed skill: `ns.getNeededSkill(number)` in `Gathering.lua`,** nil for a number that is not known. A list by skill, as `NODES` is one by kind: `[65] = { 1610, 1667, 1732, ... }`. It has the 108 numbers of research, "The skill that each node needs", and none of the 45 second versions. The head of the file names the seven collections with their licenses, as it does for the kinds: AllTheThings, HerbalismAssistant, GatherReady, GatherRadar and NodeRadar under MIT, GatherLite, whose own part is under MIT, and gathering-guide-forever under GPL-3.0. Numbers are facts. No text and no code is taken.
- *Rejected:* reading it from the game's tooltip. It has the line only for what is under the mouse, and in color instead of a number.

**4. The own skill: `ns.getSkill(kind)` in `Nodes.lua`,** from `C_SkillInfo.GetSkillLineInfoByID(182` for herbs, `186)` for ore. Returns name, `rank`, `rank + modifier` and whether `rank` is `maxRank`, or nil if one of them is missing, hidden or no whole number. *Rejected:* `GetProfessionInfo`, which has the same values, but of which only the seventh was seen on this client.

`ns.judgeSkill(kind, needed, skill)` in `BeamRules.lua` returns nil if one of the two is not known, and otherwise the text, whether the node is too hard, and the color of the small arrow or nil:

| Case | Text | Small arrow |
|---|---|---|
| Skill and bonus below the needed | "Needs Mining 65, you have 38" | None. The node is too hard |
| `rank` is the present maximum, or 100 and more above the needed | "Mining 150, needs 1" | None |
| `rank` from 65 (herbs) or 50 (ore) above | the same form | Green |
| `rank` from 25 above | | Yellow |
| Below that, also below the needed if the bonus makes up for it | | Orange |

**5. The label and the light in `Beams.lua`.**
- `createLabel` gets a second text and the small arrow. The client hangs a text by its middle and not by its base line, so the middles are 9 and 25 below the upper edge of the strip, times the letters. That is where the base lines of the sheet, 13 and 29, are. `drawLabel` hides the second line if there is none, and the strip is 18 high as today. Is the name hidden, the skill line stands alone.
- **Colors are set at every drawing** and no longer once at the start: `createLight` only makes the textures, and a new `paintLight(textures, lights, color)` gives them color and strength. So gray, gold and any other color go the same way. `COLUMN` and `RAY` get a second form each for what is too hard, without the white layer.
- The sign has its picture and the lock, and shows one of them.
- **From too hard to possible** while the beam is there: `SKILL_LINES_CHANGED` runs `look`, as today, and `ns.drawFullBeam` starts the growth of the column once more if the last drawing was gray and this one is not.

**6. What a refusal tells.** While a beam stands on a node whose needed skill is not known, `NearBeam.lua` hears `UI_ERROR_MESSAGE`. `ns.readRefusal(message)` in `Nodes.lua` compares the text with the client's own `ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI` and returns skill and number. The type 291 is not asked for: it is a running number that the next version can shift.
- It counts only if the skill is that of the kind, the number is above the own one, and the mouse is not on something with another name (`C_TooltipInfo.GetWorldCursor`, as for pools). The event does not say which node was refused.
- **It never replaces a number of our list:** the player may have clicked the plant beside the beam. Kept by the number of the object until the next login, not saved.
- *Rejected:* saving it. A wrong one would stay for good, and nothing could delete it.

### The color

**7. What is saved.** `BaggregateDB.beamColor`: "skyBlue", "green", "violet", "pink" or "own". Missing, or anything else, means gold. `BaggregateDB.ownBeamColor`: six digits such as "4fd0ff", already made lighter, missing until one was picked. "own" without a color that can be read counts as gold. It stays when the player goes back to one of the five, so that the last square keeps its color.
- Only `Beams.lua` reads and writes both: `ns.getBeamColor()` returns the key, red, green and blue, `ns.setBeamColor(key, r, g, b)` writes and draws the beam anew, and Defaults calls it without a key, which forgets both.
- `ns.fitColor(r, g, b)` in `BeamRules.lua` makes a dark color lighter as the sheet says, and tells whether the result is close to gray.
- **Gold is `NORMAL_FONT_COLOR`, as today,** so that a player who changes nothing sees no other color.

**8. The palette.** The last square calls `ColorPickerFrame:SetupColorPickerAndShow` with the own color, or the present one if there is none, `hasOpacity = false`, `swatchFunc` and `cancelFunc`. The first reads `ColorPickerFrame:GetColorRGB()` and calls `ns.setBeamColor("own", ...)`. The second puts key and own color back as they were at the click.
- **The game counts a click outside of the palette as Cancel** (`ColorPickerFrame.lua:76-85`). So a click on another square, on Defaults or anywhere else first brings the old color back and then does its own work. Nothing of ours has to end the palette.
- It opens the palette in a fight too: nothing in it is protected.

**9. Who takes the color:** `paintLight` for column and rays, the ring of the sign, the arrow, and both samples on the page, which are now painted at each drawing of the page. `ns.createKindSign` and `ns.createPlaceRays` for the radar keep gold and white.

### The arrow

**10. One rule decides, `ns.chooseArrow(facts)` in `BeamRules.lua`:** "place", "behind" or nil.
- nil if the node is too hard, the player has begun to gather it, or ten seconds are over. They count from the coming of the beam, and anew each time the node gets behind the camera.
- "place" if one spot is known and it is 8 yards away or more.
- Otherwise "behind" if the node is behind the camera.

So a known place goes before "Behind you", and once it is nearer than 8 yards, "Behind you" can still come within the ten seconds.

**11. The arrow in `Arrow.lua`** is a frame of `UIParent`, on `BACKGROUND`, below every window, without the mouse. `ns.helpToBeam(unit, node, isNew)` is called after each drawing of the beam, `ns.endHelp()` when it goes, and `ns.tellGathering()` by `Nodes.lua` as the last line of its handler, after the cast is noted, so that nothing here can cost a place.
- **It has an `OnUpdate` of its own, the second of the addon.** It runs only while an arrow is there or a known spot can still bring one, so for ten seconds at a time, and only with the switch on. In each frame `UnitPosition` and `GetPlayerFacing` through `ns.getPosition` and `ns.getDirection`, one `SetPoint` and one `SetRotation`. No table, no text, no function. *Rejected:* that of the radar: it runs only while the radar is open.
- `ns.getWay(place, x, y, direction)` in `BeamRules.lua` returns yards and angle, by the same formula as `ns.getRingSpot`.
- It fades in and out as the sheet says. When the beam goes in a fight, it fades too: it hangs on nothing of the game.

**12. Behind the camera.** `C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)` once when the beam comes, and `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED` for the unit of the beam. The event is heard only while the switch is on and a beam is there.

**13. The sign at the edge is a second sign of its own,** `ns.drawEdgeSign(plate, kind)` in `Beams.lua`. It hangs on the plate at the place of the first one and lies exactly over it while that is on the screen. *Rejected:* holding the beam's own sign: if the game does not do as the docs say, the beam would have lost it.
- The frame is as large as the sign, because the game holds the frame and not what hangs on it. `SetClampedToScreen` and `SetClampRectInsets` are called once, while the frame is new and hangs on `UIParent`: in a fight the game refuses both for a protected frame.
- It is there only with the switch on, for a node that is not too hard and not behind the camera. It goes with the beam and leaves the plate with it (`ns.hideFullBeam`).

**14. The one spot: `ns.findSpot(places, others, node, x, y, continent)` in `BeamRules.lua`.** It goes over the own places of this kind with the same name or number, then over those of GM of the same kind of node, all within 20 yards. One within 10 yards of a spot that was found belongs to it. It returns the place if there is exactly one spot, and nil otherwise. Asked once when the beam comes, and again when the ten seconds begin anew.

### GatherMate2

**15. `GatherMate.lua` follows the rules for other addons in `wow-addon-coding`,** as `TSM.lua` does. It asks the game first whether GM runs (second value of `C_AddOns.IsAddOnLoaded`), looks up `GatherMate2` and its methods at each use, and calls only `GetNodesForZone`, `DecodeLoc` and `GetIDForNode`. No hook, no script, no field read or written, nothing saved.
- **One `pcall` around one whole reading of a zone,** with the loop in it: what `GetNodesForZone` returns is a function of GM, which can raise an error at each step. A reading that fails gives nothing at all, never half a zone.
- After an error it is asked again with the next reading. After five errors not any more until the next login or `/reload`. This number is the one of `TSM.lua`.
- `ns.getMateState()` returns nil if GM does not run, "works", or "failed" while the last reading has failed. `ns.getMatePlaces()` returns the list, empty in the other cases.
- **Its license.** Its own `LICENSE.txt` says GPL, its TOC "ARR". So nothing of it comes into this repo but what is needed to ask it: the names of the methods, the three names of the kinds, and four numbers (decision 17).

**16. A reading.** For the map of `C_Map.GetBestMapForUnit("player")`, by which GM goes too, and the three kinds. Each place becomes `{ kind, continent, x, y, isRare, mateNumber }` in yards.
- **Two corners of the map are enough:** `C_Map.GetWorldPosFromMapPos` for 0, 0 and for 0.5, 0.5, and everything between in proportion. The first value of the place grows to the north, the second to the west, as in `UnitPosition`. The library that GM uses does it like this, and says that the corner 1, 1 is wrong on some maps. *Rejected:* a question for each place: up to some thousand small tables each time.
- **When:** only if somebody asks, and then if the map is another one or the last reading is older than a minute. So nothing has to be heard from GM, and what is new there comes within a minute. If the game names no map or no corner, the list is empty, and that is no error.
- `GetNodesForZone` is called without its third value. So kinds that the player has hidden in GM are left out.

**17. The same herb or vein.** `GetIDForNode(kind, name)` with the name that the game gives the node returns GM's own number for it. It knows the name in the client's language, and "Wilted Peacebloom" gives the number of Peacebloom. A place with the same number is the same herb. *Rejected:* comparing names, as the sheet says: `GetNameForNode` knows only one of the names for each number.
- **Rare finds by four of GM's numbers:** 431 Black Lotus, 215 Rich Thorium Vein, 212 Ooze Covered Rich Thorium Vein, 4201 Heavy Thorium Vein. By name they would only be found in an English client.

**18. The rings.** `ns.chooseRings` in `RadarRules.lua` gets the places of GM as a second list. All rules stay, with this order: the own places from the nearest on, then those of GM from the nearest on, until there are 40. Of places within 10 yards of each other one has a ring: that with a rare find, else the own one, else the nearer. **A rare find of GM that stands within 10 yards of an ordinary own place takes the turn of that one,** so it is there also if more than 40 own places are around.
- A place of GM has `isRare`, an own one is asked with `ns.hasRareFind(place.number)`, as today.
- In `Radar.lua` each ring gets its scale and strength at every choosing, because the frames are used again. **`SetPoint` counts in the scale of the ring:** at .75 the distance from the middle is divided by .75, or all rings of GM stand too near.
- The places of GM are read inside the choosing, once a second at most, and nearly always from the list that is there. An error of GM never gets out of `GatherMate.lua`, so it cannot close the radar.

### The page

**19. The two rows** stand below "Herbs and ore nearby" as children (`isChild` of `addRow`), and "Radar" gets lower by itself. The squares are a new kind of row, `addColors` in `Options.lua`: six buttons, each with the sound of a box. Is the first switch gray or off, both rows are gray and nothing in them can be clicked, but tick and white edge stay.
- `BaggregateDB.beamArrow` is true while the switch is on, and missing otherwise. `ns.isArrowOn()` and `ns.switchArrow(isOn)` in `Arrow.lua`.
- **After an error the arrow says so:** "Stopped after an error. Type /reload to try again.", the words that "Radar" has. What does nothing has to say it (`wow-addon-design`).
- **Texts grow with the groups,** so that no version promises what it does not do:

| Group | `ARROW_TIP` | Defaults |
|---|---|---|
| 2 | not there yet | "The beam and the radar are turned off, and the beam is gold again. Your places are kept." |
| 3 | Its first paragraph, then "The arrow goes after ten seconds or when you start gathering. Nothing points to what is too hard for you." | As in the sheet |
| 4 | Its first paragraph, then "Where you have gathered before, the arrow points toward it, until you are about 8 yards away. It goes after ten seconds or when you start gathering. Nothing points to what is too hard for you." | the same |
| 5 | Letter for letter as in the mockup | the same |

`RADAR_TIP`, the note about GM and both new words of the preview come with group 6. In group 2 the first sentence of `COLOR_TIP` is "Changes the color of the beam, its sign and its rays.", from group 3 on all of it is that of the mockup.

**20. The picture `BeamArrow`,** 64 by 64 for 32 units, by `tools/draw_beams.lua`: the outline of `arrow` in the script of the mockup, turned so that it points up. White with a black edge, so that a tint reaches only the head. The points of the head lie 17 before and 12 behind the middle, 12 to each side. `tests/images_test.lua` compares it as the others.

**21. The calls.** `Docs/` is the folder of the generated docs, build 71619.

| Call or event | Source | Hidden, protected |
|---|---|---|
| `C_SkillInfo.GetSkillLineInfoByID` | `SkillInfoDocumentation.lua:74, 113` | no |
| `UI_ERROR_MESSAGE` | `SystemDocumentation.lua:229`. Words: `GlobalStrings/enUS.lua:9242` of the dump | no. A `UniqueEvent`, so it comes later |
| `C_NamePlateManager.IsNamePlateUnitBehindCamera`, `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED` | `NamePlateManagerDocumentation.lua:30, 128` | no |
| `SetClampedToScreen`, `SetClampRectInsets` | `SimpleFrameAPIDocumentation.lua:1207, 1193` | Refused in a fight for protected frames |
| `ColorPickerFrame:SetupColorPickerAndShow`, `GetColorRGB` | `Blizzard_ColorPickerFrame/Mainline/ColorPickerFrame.lua:158, 96` | no |
| `C_Map.GetBestMapForUnit`, `C_Map.GetWorldPosFromMapPos`, `CreateVector2D` | `MapDocumentation.lua:49, 506` | no. Both can return nothing |
| `C_TooltipInfo.GetWorldCursor`, `UnitPosition`, `GetPlayerFacing`, `C_AddOns.IsAddOnLoaded` | in `forever-api.md` | as there |
| `GatherMate2:GetNodesForZone(map, kind, ignoresHidden)`, `DecodeLoc(place)`, `GetIDForNode(kind, name)` | Its `GatherMate2.lua:527, 686, 543`, `master` of 2026-12-12 | Any answer is possible |

**22. Version 1.60.2.** The docs of its test build (71567) were read for all calls of this table: nothing differs.

**23. Cost.** Nothing runs while no beam is there and the radar is closed. A beam asks once for the skill and goes once over the places. The test gives `ns.chooseRings` 5,000 own places and 3,000 of GM and expects less than 3 ms, and a reading of 3,000 places less than 10 ms.

## Where this leaves the build sheet

| Sheet | Here | Why |
|---|---|---|
| Base lines at 13 and 29 | The middles of both texts at 9 and 25 | The client hangs a text by its middle, and nothing tells its base line |
| "If the game refuses it ... the number is remembered for this node" | Only for a node without a number of its own, until the next login, and not if the mouse is on something else | The event does not say which node was refused. Beside a Peacebloom with the beam, a click on a Mageroyal would turn the Peacebloom gray |
| "`UI_ERROR_MESSAGE`, 291" | By the client's words | The number of the type can shift with a version |
| "The sign of the beam stays at the edge" | A second sign over the first one | Decision 13 |
| "Known place 15 to 8 yards away" | From 20 yards on, as the search | The place is where the character stood, so it can be 17 yards away while the node is at 15 |
| GM: "by the name" | By the number that GM gives to the name | The same result, also for its versions, and right in every language |
| GM: "Rays for the four rare finds" | By four of GM's numbers | Decision 17 |
| GM: "anew when that changes" | Also after a minute | What the player gathers or imports meanwhile |
| Rare find of GM beside an own place | The rare find has the ring | Order of the main session |
| "GatherMate2 can't be read." | With group 6 | It stands beside "Radar" |
| No note beside "Arrow to the beam" | One after an error of ours | Rule of `wow-addon-design` |
| Tooltips and Defaults | Shorter until their group is built | Decision 19 |

**Cannot be built as it stands:** the base lines, and the memory of a refusal for every node. Everything else can, as far as the docs tell.

## Risks / Trade-offs

- [The sign at the edge or "Behind you" never comes in the game] → Look 9.3. The sheet says what is dropped then, with its sentence in `ARROW_TIP`. Neither is needed by anything else.
- [The game takes the plate away while the node is off the screen] → Then beam, sign and arrow go together, as the beam does today, and come back with it.
- [Two signs over each other look darker at their black edge] → Seen in look 9.3. Then the second one gets no black edge.
- [GM changes its methods] → The note says that it can't be read, and own places go on.
- [A place of GM on the wrong side, because the corners are turned] → Look 9.5 shows it at the first ring.
- [The radar has another fault that nobody has seen yet] → Group 6 is last and touches `ns.chooseRings` and the drawing of a ring only. Without it the other five are complete.

## Migration Plan

Nothing saved changes its form. Earlier versions leave the three new fields alone. An update needs a restart of the game, because files and a picture are new. If group 6 is left out, `RadarRules.lua`, `Radar.lua`, `RADAR_TIP`, the note and the preview stay as they are.

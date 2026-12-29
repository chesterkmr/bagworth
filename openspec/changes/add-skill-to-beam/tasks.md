"Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md), "research" is [research.md](research.md). Names in quotes are requirements or scenarios of the specs. "All checks" are `luacheck .` and every test in `tests/`. README.md and CHANGELOG.md belong to the writer.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 The skill line | | The beam says needed and own skill, and is gray where it is too hard |
| 2 The color | 1 | Five colors and one of their own |
| 3 The arrow: behind, and at the edge | 2 | A switch, "Behind you" and the sign at the edge |
| 4 The arrow at own places | 3 | It points toward places that were gathered before |
| 5 GatherMate2 for the arrow | 4 | It points on the first visit too |
| 6 GatherMate2 on the radar | 5 | Smaller rings, and the note beside "Radar" |
| 7 The docs of the project | the last group built | |
| 8 README.md and CHANGELOG.md, **Writer** | 7 | |
| 9 Looks in the game, **Owner** | a release | |

**Each of groups 1 to 6 can go out alone.** Whoever stops before one of them goes on with 7 to 9 and leaves out what is not built.

**Every stand-in for something that nobody has seen in the game is marked "Not seen in the game" in `tests/world.lua`,** and can answer in four ways: as the docs say, with nothing, with a hidden value, and with an error. In all four the beam has to be the same as without the addition (decision 2, "The beam does not depend on its additions"). That is a part of every "Verify" below.

**With "Herbs and ore nearby" and "Radar" off no other test may need a new stand-in.** Each group also puts its calls from decision 21 with their sources into `forever-api.md`, and new globals of the game into `.luacheckrc`.

## 1. The skill line

- [x] 1.1 `Gathering.lua`: `ns.getNeededSkill(number)` with its list, and the sources in the head of the file (decision 3). Verify in `tests/gathering_test.lua`: the 108 numbers with their skill, written out there from research, each of them known to `ns.getNodeKind`, and nil for each of the 45 second versions, which are written out too. 108 and 45 are all 153
- [x] 1.2 `BeamRules.lua` with its line in the TOC after `RadarRules.lua`: `ns.judgeSkill` (decision 4). Verify in `tests/beam_rules_test.lua` each row of the table one below, at and one above its limit, for herbs and ore, with a bonus of 0, 5 and -5, at each of the four maxima, and that nothing comes if one of the two numbers is not known
- [x] 1.3 `Nodes.lua`: `ns.getSkill(kind)`, and `ns.readNode` also hands out the number of the object, in the field `number`. Verify in `tests/near_beam_test.lua`: 182 and 186, no profession, each field missing, hidden and of another type
- [x] 1.4 `Beams.lua` (decision 5, sheet "The skill line"): `createLight` and `paintLight`, the second forms of `COLUMN` and `RAY`, the lock in `createSign`, second line and small arrow in `createLabel` and `drawLabel`, and the growth in `ns.drawFullBeam`. Verify in `tests/near_beam_test.lua`, where "The look" stands: every size and strength of the sheet at UI scale 0.64 and 1 and at 100% and 200% text, the longest line, the distance of the strip from the sign, name hidden, from gray to colored and back, and that an ordinary beam without a line has the same parts, sizes and colors as before
- [x] 1.5 `NearBeam.lua`: `look` in the order of decision 2, with what is new in a `pcall`. `tests/world.lua` gets the skill with its four answers. Verify "The skill at the beam", "A node that is too hard" and "Whether a point is still possible", each scenario, and the long play at the end of `tests/near_beam_test.lua` with skills that rise and calls that fail
- [x] 1.6 The refusal (decision 6): `ns.readRefusal` in `Nodes.lua`, its event in `NearBeam.lua` on a frame of its own, heard only while the beam stands on a node without a number. Verify "Learning from a refusal", each scenario, the message in German and French with the order of its parts turned, a refusal without a number, another message of the game, and that after `/reload` nothing of it is left. Then all checks

## 2. The color

- [x] 2.1 `BeamRules.lua`: `ns.fitColor` (decision 7). Verify in `tests/beam_rules_test.lua`: the five colors stay as they are, black, dark blue and dark red come out at a brightness of .45, white stays, and gray is told from the five
- [x] 2.2 `Beams.lua`: `ns.getBeamColor`, `ns.setBeamColor`, the color in `paintLight` and in the ring of the sign, and both samples painted anew (decisions 7 and 9). Verify in `tests/near_beam_test.lua`: "The color of the beam", each scenario, every part that takes the color and every part that keeps its own, with "Gold" the same numbers as before, damaged saved values, and that sign and rays of the radar have not changed (`tests/radar_test.lua`)
- [x] 2.3 `Options.lua`: `addColors` and the row "Beam color" as a child of "Herbs and ore nearby", the palette, the note, the tooltips of row and squares, and Defaults (decisions 8 and 19, sheet "The page Gathering"). Changed there: the question and the reset in `createPage` of the page Gathering, `addGatheringPreview`, and one block between the two `addSwitch`. Verify in `tests/options_test.lua`: "A color of the player's own", each scenario, places and sizes of the squares, gray while the first switch is off or gray, "Radar" now at y 345, the texts of group 2 letter for letter, and a palette that gives nothing or an error. `tests/world.lua` and `tests/own_frames.lua` get the palette with its Cancel at a click outside. Then all checks

## 3. The arrow: behind, and at the edge

- [ ] 3.1 `tools/draw_beams.lua` and `images/BeamArrow.tga` (decision 20). Verify `luajit tools/draw_beams.lua write` gives four files, three of them unchanged, and in `tests/images_test.lua` that the head points up, is the same on both sides, white inside a black edge, and that nothing is cut off, also not when it is turned
- [ ] 3.2 `BeamRules.lua`: `ns.chooseArrow` (decision 10). Verify every pair of facts, 9.9 and 10 seconds, 7.9 and 8 yards, and the node behind the camera a second time
- [ ] 3.3 `Arrow.lua` with its line in the TOC after `Beams.lua`: the switch, arrow and "Behind you" with their fading, the `OnUpdate`, the event about the camera, and its own `pcall` (decisions 2, 11 and 12). `NearBeam.lua` calls `ns.helpToBeam` as the last step of `look`, and `ns.endHelp` wherever it calls `ns.hideFullBeam`. `Nodes.lua` calls `ns.tellGathering` as the last line of `handlers.UNIT_SPELLCAST_SENT`. Verify in `tests/arrow_test.lua`: "The arrow to the beam" without the scenarios about places, "The arrow goes by itself", each scenario, sizes and places of the sheet, that it takes no mouse, that the place is still saved if `ns.tellGathering` raises an error, and that nothing runs in a frame with the switch off, without a beam and after the ten seconds
- [ ] 3.4 `Beams.lua`: `ns.drawEdgeSign`, and `ns.hideFullBeam` takes it off the plate too (decision 13). `Arrow.lua` says when. Verify "The sign at the edge of the screen", each scenario: the stand-in of the plate can hold a frame inside the screen, or not. Both functions refuse in a fight without an error. Nothing of ours stays on a plate, and nobody asks one for its place
- [ ] 3.5 `Options.lua`: "Arrow to the beam" with its note after an error, the texts of group 3, and Defaults (decision 19). Verify in `tests/options_test.lua`: the rows at 275, 310, 345 and 380, the page ends at 406, each text letter for letter, and "The page Gathering" and "Defaults of the page Gathering", each scenario. Then all checks

## 4. The arrow at own places

- [ ] 4.1 `BeamRules.lua`: `ns.findSpot` with an empty second list, and `ns.getWay` (decisions 11 and 14). Verify in `tests/beam_rules_test.lua`: none, one, two and three spots, 10 and 10.1 yards from each other, a row of three that are 8 yards apart, 20 and 20.1 yards away, the same name with another number and the other way round, another kind, another continent, and north, east, south and west while looking in each of the four directions, against `ns.getRingSpot`
- [ ] 4.2 `Arrow.lua`: the arrow toward the place, by `ns.getPosition` and `ns.getDirection`, and the text of group 4 in `Options.lua`. Verify in `tests/arrow_test.lua` the scenarios about places, place or direction missing for some frames, a place that is saved while the arrow is there, and 600 frames of running and turning without a new table, text or function, counted by `collectgarbage`. Then all checks

## 5. GatherMate2 for the arrow

- [ ] 5.1 `tests/world.lua`: a stand-in for GatherMate2, written from decision 15 and research and not from its code: the three methods, places by zone, kinds that are hidden, versions of a herb, and errors in each method and in the middle of the loop. It is not installed unless a test says so. The map with its corners. Verify in 5.2
- [ ] 5.2 `GatherMate.lua` with its line in the TOC after `Nodes.lua` (decisions 15 to 17). Verify in `tests/gathermate_test.lua`: not installed, switched off, still loading, works, without its global, without each method, an error in each and in the loop, odd and hidden answers, five errors and then no question any more, another zone, a minute, no map and no corner, a place in each corner of a zone against yards worked out by hand, the four numbers with a rare find, and that nothing of it is written or saved. 3,000 places are read in less than 10 ms
- [ ] 5.3 `Arrow.lua` hands its places to `ns.findSpot`, and `ARROW_TIP` is complete. Verify "GatherMate2 is only asked" and "GatherMate2 can never break anything", each scenario that is about the arrow, in `tests/arrow_test.lua`. Then all checks

## 6. GatherMate2 on the radar

- [ ] 6.1 `RadarRules.lua`: `ns.chooseRings` with the second list (decision 18). Verify in `tests/radar_rules_test.lua`: with an empty second list the same as before in every case that is there, each scenario of "Rings where the player gathered before", 39, 40 and 41 own places, a rare find on either side and on both, and 5,000 with 3,000 places in less than 3 ms
- [ ] 6.2 `Radar.lua`: `chooseRings` gives each ring its scale and strength, `moveRings` divides the distance by the scale. Verify in `tests/radar_test.lua`: a ring of GatherMate2 stands exactly where one of an own place would stand, at .75 of its size and .7 of its strength, a frame that was of one kind and then of the other, rays, errors of GatherMate2 while the radar is open, and the long play with it switched on, off and failing
- [ ] 6.3 `Options.lua`: the note beside "Radar", `RADAR_TIP`, and both new texts of the preview in `RADAR_SIGNS`. Verify in `tests/options_test.lua` "Notes beside the switches", each scenario, each text letter for letter, and that every text fits into its place. Then all checks

## 7. The docs of the project

- [ ] 7.1 CLAUDE.md, "Files": the new files and tests, and what is new in `Gathering.lua`, `Nodes.lua`, `Beams.lua`, `NearBeam.lua`, `RadarRules.lua` and `Options.lua`. Verify each file of the TOC has its line
- [ ] 7.2 `wow-addon-coding`: which file asks what, `GatherMate.lua` under "Other addons" beside `TSM.lua`, the second `OnUpdate`, that nothing new stands between a node and its beam, that colors of the beam are set at every drawing, and the new cases of hidden values. The locals of `Options.lua` are counted anew. Verify with `grep -rn "One \`OnUpdate\`\|and no other\|So far there is one" .claude/skills` that no line contradicts the code
- [ ] 7.3 `wow-addon-development`: `beamColor`, `ownBeamColor` and `beamArrow` under "Saved settings", the smoke test, and steps in `references/in-game-test.md`. `wow-addon-design`: skill line, gray with a lock, color and arrow under "Chosen direction" and under "Gold means there now", because the beam can have another color, and how many rows are left on the page Gathering in `references/ui-templates.md`. Verify with `grep -rn "third for seven\|Gathering has seven\|seven on the third" .claude/skills`
- [ ] 7.4 `openspec/open-points.md`: this change with what is still open, its row in the table of open looks with the new sum, the main assumptions, its place in the archive order, and number 29 of `mark-gathering-nodes` as answered. `CREDITS.md`: the collections of the needed skills, and that GatherMate2 is only asked. Verify the sum with the `grep` below that table

## 8. README.md and CHANGELOG.md

- [ ] 8.1 **Writer:** README.md, section "Gathering", and a section in CHANGELOG.md. **Facts:** the second line with both skills and what gray with a lock means, that some herbs have no line, the colors and where they are chosen, the arrow with its switch, when it comes and when it does not, that it points to where the player stood, that GatherMate2 helps arrow and radar if it runs, without a switch and without a copy, and that this update needs a restart of the game. **Decided by the owner:** the skill at the beam, an optional arrow, a color of one's own, GatherMate2 only if it is installed. For what a player loses, see numbers 1 to 19 of the assumptions. Verify against the specs of this change

## 9. Looks in the game

With `/console scriptErrors 1`. The first ones matter most. A line that begins with `/run` is only for the case that its look fails: type it and send what the chat says.

- [ ] 9.1 **Owner, the beam is still there:** walk up to a herb and to a vein, one you can gather and one that is too hard. Each has its beam. Below the name stand both skills, and the numbers are right. The hard one is gray with a lock. `/run local s=C_SkillInfo.GetSkillLineInfoByID(186) print(s and s.name,s and s.rank,s and s.modifier,s and s.maxRank)`
- [ ] 9.2 **Owner, the color:** choose another color beside a beam, then one of your own, confirm it with "Okay", and type `/reload`. The beam has it each time. Then look at it in snow or sand
- [ ] 9.3 **Owner, the arrow:** switch it on and stand 10 yards from a herb at a place where you never gathered. Turn the camera slowly all the way around. The sign stays at the edge of the screen while the herb is beside it, and there is only one sign while it is in sight. With your back to the herb the arrow says "Behind you". Send a screenshot of each. `/run for i=1,40 do local u="nameplate"..i if UnitIsGameObject(u) then print(u,UnitName(u),C_NamePlateManager.IsNamePlateUnitBehindCamera(u)) end end`
- [ ] 9.4 **Owner, a known place:** gather a vein, come back once it has grown again, and walk toward it from different sides. The arrow points toward it, turns with you, and goes when you are close or start gathering
- [ ] 9.5 **Owner, with GatherMate2:** the same at a place that only GatherMate2 knows. Then the radar: its places have smaller rings, with the game's dots in them, and the note beside "Radar" has its number. `/run local n,m=0,C_Map.GetBestMapForUnit("player") for _ in GatherMate2:GetNodesForZone(m,"Mining") do n=n+1 end local c,p=C_Map.GetWorldPosFromMapPos(m,CreateVector2D(0,0)) print(m,n,c,p and p.x,p and p.y)`
- [ ] 9.6 **Owner:** play with all of it for a while, also with Text Size at 200%. Name what is slow or disturbs. `designer` compares the screenshots with [mockup.html](mockup.html) and the sheet, and each difference is fixed or accepted by the owner

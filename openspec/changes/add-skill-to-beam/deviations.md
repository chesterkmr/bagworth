# What the building changed

Written by `coder` on 2026-12-29. `planner` works it into the plan, `designer` the points about the sheet. Then this file goes. "Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md).

## Group 1, the skill line

1. **Decision 2, the order of `look`.** The beam is drawn first, as v0.0.20-alpha drew it, with its name and its color. Only then comes the skill, `ns.drawSkill(line, isTooHard, pointColor)` in `Beams.lua`, together with the question for it in one `pcall`. The player sees both in the same frame. So neither the question nor the drawing of the second line can cost the beam. If something in there fails, `ns.drawFullBeam` draws the beam once more and so takes away what is half done. The order is now: node, professions and plate, beam, skill, refusal.
2. **Decision 4, "or nil if one of them is missing, hidden or no whole number"** holds for all four, and an error counts as in decision 2: no skill line until the next login or `/reload`, and the game hears of the error once. `ns.getSkill` returns a table: `name`, `rank`, `total` (with the bonus) and `isAtMaximum`.
3. **Decision 5, "`createLabel` gets a second text and the small arrow".** They are made at the first beam that has a skill line, with the lock, and not with the beam: an error in them would otherwise cost the beam.
4. **Decision 6, the mouse.** A refusal also does not count if the name of the node is hidden and the mouse is on something, or if the name under the mouse is hidden. It counts if the mouse is on nothing, because then it was the Interact Key.
5. **Sheet, "Longest line 235 wide with its ends, 470 at 200%".** The ends of the strip are 18 at every Text Size, as in v0.0.20-alpha, so that a beam without a skill line looks as before. At 200% the longest line is about 434 wide.

## Group 2, the color

6. **Decision 7, "`ns.getBeamColor()` returns the key, red, green and blue".** It returns the key alone. The parts, and whether they are close to gray, come from `ns.readBeamColor(key)`, because the page needs those of all six squares. The colors with their names are the list `ns.BEAM_COLORS` in `Beams.lua`. `ns.noteBeamColor()` returns a function that brings back what is chosen now, for Cancel.
7. **Decision 7, `ns.fitColor`.** It runs when a color is picked, not again when it is read. Otherwise the rounding to six digits could change it a little each time. A color that is only a little blue, such as (0, 0, .2), is close to gray once it is light enough, and then the note is there.
8. **Decision 8.** By its code the palette tells its first color while it opens. So a click on the last square chooses the player's own color at once, or makes the present color the own one if there is none. Cancel takes both back. If the palette raises an error, that counts as Cancel. If it tells something that is no color, nothing changes.
9. **Decision 9.** `ns.createFullSample` and `ns.createRaysSample` return a second value, the function that paints them. They have no color before its first call.
10. **Decision 19, "tick and white edge stay", and the sheet.** While the row is gray, the edge of the chosen square is gray too (.54), as the mockup draws it: a white one would be the brightest thing in a row that cannot be used. The mockup also has a thin black line between edge and color, so from outside to inside a square is 24, 20 and 18.
11. **Sheet, "a tooltip with its name".** It stands above the square (`ANCHOR_TOP`), and the row is lit meanwhile, as with every other part of a row. The names can be read while the row is gray.

## Group 3, the arrow behind the player and the sign at the edge

12. **Decision 20 and the sheet, "64 by 64 for 32 units", "Drawn 32 by 32".** The picture is 36 by 36 units. The head is as drawn, 29 long and 24 wide with its edge. But its tip and its two corners are 17 from the middle, so a picture of 32 would cut them off, and even more once it is turned.
13. **Decision 2, "An error in one of them ends only that one".** `Arrow.lua` has three parts that can end on their own: the camera, the sign at the edge, and the arrow itself. If the game raises an error when it is asked about the camera, "Behind you" is gone, and the sign at the edge and later the arrow to places go on. The note "Stopped after an error." beside the switch comes with an error in any of the three, so it can also be there while a part still works.
14. **Decision 11, `ns.helpToBeam(unit, node, isNew)`.** Whether the beam is new says `ns.drawFullBeam`, which now returns it. `node.isTooHard` is set by `NearBeam.lua` after the skill was judged. Unit and node are kept with the switch off too, and nothing is asked: so the arrow is there at once when the player turns it on beside a beam. Its ten seconds count from then on.
15. **Decision 11, "the start of gathering".** Any herb or vein that the player begins to gather counts, also one beside that with the beam. The game does not say which of two with the same name it was.
16. **Decision 12.** The event is heard with `RegisterUnitEvent`, as the game's own plates do. So nothing has to compare the unit, which could be hidden.
17. **Decision 13, `ns.drawEdgeSign(plate, kind)`.** It gets only the kind and takes the plate of the beam, so the two can never hang on different ones. The sign has the color of the beam, also a new one at once. So has the arrow, by `ns.paintArrow()`.
18. **Decision 11, the `OnUpdate`.** It belongs to a frame of its own without pictures, the clock, and not to the arrow: an arrow that fades out needs no clock, and one toward a place needs it before it is there. The skill and `tests/toc_test.lua` now allow two such scripts in the addon, and name their files.

## Group 4, the arrow at own places

19. **Decision 14, "One within 10 yards of a spot that was found belongs to it".** With that the answer would depend on the order of the list: of three places in a row, 8 yards apart, there would be one spot if the middle one comes first, and two otherwise. Now places are one spot only if each is within 10 yards of all others. So such a row is no spot, and no arrow points to it.
20. **Decision 14, which place of a spot counts.** The one that was saved last, because the character stood there most recently. One of GatherMate2 only if there is none of the player.
21. **Decision 10, "place".** The arrow also comes when the character walks away from a known place and gets 8 yards from it, within the ten seconds. After those nothing is asked any more, neither place nor direction.
22. **Decision 2, `UnitPosition` and `GetPlayerFacing`.** They are a part of their own in `Arrow.lua`, beside the three of number 13. After an error in one of them "Behind you" and the sign at the edge go on.
23. **`BeamRules.lua` has one function more,** `ns.isArrowOver(facts)`: whether no arrow can come any more. `Arrow.lua` needs it to know when it has to ask for the place, and when its clock can stop.

## Group 5, GatherMate2 for the arrow

24. **New: the TOC has `## OptionalDeps: GatherMate2`,** ordered with this group. So the game loads it before ours. `GatherMate.lua` looks everything up at each use all the same, and works if it comes later.
25. **Decision 16, a second reading.** What has not changed since the last one keeps its table. So a reading after a minute leaves about 35 KB behind in place of 850, for 3,000 places. For that each zone has a list of what is known, by the code of GatherMate2.
26. **Decision 16, "if the map is another one".** The last two zones are kept, or a way along their border would read a zone each second. Each has its own minute.
27. **Decision 15, what counts as an error.** Also an answer of another type than expected, such as a text in place of a number: then nothing of the zone counts, as after an error. A place beyond the edge of the map is left out alone, and that is no error. Neither is it if there is nothing for a zone. An error of the game about the map counts for the five too.
28. **Decision 14.** `node.mateNumber` is set by `Arrow.lua` right before it looks for the spot, and nothing else asks for it. A node whose name the game hides gets none, so no arrow from GatherMate2.

## Group 6, GatherMate2 on the radar

29. **Decision 18, the order at one spot, spelled out.** A rare find of the player, then one of GatherMate2, then an ordinary place of the player, then one of GatherMate2, and among equals the nearer one. So a rare find of GatherMate2 has no ring beside one of the player. Two rare finds of it beside the same own place, but not beside each other, both have one. An ordinary one of it never has a ring beside a place of the player, also if that has none itself.
30. **Decision 18, "read inside the choosing".** `Radar.lua` takes the places in its look of each second and hands the list to the frames. So a large zone is never read in a frame.
31. **Sheet, "anew when that changes".** With the radar open the new zone counts after a second at the latest, and an open page follows. With the radar closed an open page has the number of the zone in which it was drawn last, until it is drawn again.
32. **The 40 rings with a rare find of GatherMate2** can hold one that is up to 10 yards further away than the last own place: it has the turn of the place beside it.

## After the review, before v0.0.21-alpha

33. **Decision 14, new: what was taken lately does not count for the arrow.** Where the player has gathered in the last five minutes, no known place of the same kind within 10 yards counts, neither an own one nor one of GatherMate2, whatever its name. Otherwise the arrow points back at the vein that was just mined, while the beam is on the next one. `Nodes.lua` keeps these spots (`ns.getTakenSpots()`), `ns.findSpot` gets them as a new third value. They are not saved, so after a login or `/reload` the places count at once. The radar goes on as before. **What the player loses:** no arrow to a vein that was left half mined, or that has grown again within five minutes. "Behind you" still comes. Nothing says so.
34. **Decision 11, the ten seconds.** They are worked out at every look at the arrow and not only by the clock. Before that an arrow could flash up when the missing skill point came long after the ten seconds.
35. **Decision 11, new: the player hides the whole interface.** The arrow is gone at once and does not wait for the end of its fading, which may never come. With the interface it comes back only if it still has something to say.
36. **Decision 4.** A skill below 1 counts as not told, so there is no skill line.
37. **Decision 2, new: an update with `/reload` alone.** By what is reported the game does not find new files then. So `Nodes.lua` has stand-ins that do nothing for the eleven functions of `Arrow.lua`, `BeamRules.lua` and `GatherMate.lua` that other files call. The three files write over them. Until the restart the beam is that of v0.0.20-alpha in the chosen color, everything borrowed goes back, and the radar has its own rings. The switch "Arrow to the beam" then goes off again at each click, and nothing on the page says why. The release text asks for the restart.
38. **Decision 19 and the spec `options-page`, three texts.** Defaults also says that the own color is forgotten. The tooltip of the arrow says "can say so" and "can stay", because nobody has seen either in the game, and that it doesn't point if two known places are close together. That of the color says that a click outside the palette cancels. Sheet and mockup have them.

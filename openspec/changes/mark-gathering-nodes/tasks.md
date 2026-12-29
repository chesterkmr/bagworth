"Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are requirements or scenarios of the specs. "All checks" are `luacheck .` and every test in `tests/`. README.md and CHANGELOG.md belong to the writer.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 to 4 Pictures, full beam, page, places | | Built: the beam with its switch, and places are collected |
| 5 The hollow beam goes | nothing | the same |
| 6 The rules of the radar | 5 | the same |
| 7 The minimap, taken and given back | 6 | the same, because nothing calls it |
| 8 The radar | 7 | the same, because no switch turns it on |
| 9 The ways to the radar | 8 | everything |
| 10 The docs of the project | 9 | |
| 11 README.md and CHANGELOG.md, **Writer** | 10 | |
| 12 Looks in the game, **Owner** | a release | |

**Ticked tasks stay as they were done.** Where they speak of `BeamHollow`, group 5 takes it out again. Where they speak of the cursor or of `BeamRing`, the numbers of decision 2 and the look of decision 7 have taken their place in v0.0.20-alpha, after the owner's first look. Their decisions have the numbers of the present design.

**Shared files:** `UI.lua` only in 9.2, one word in the command and the head. `Options.lua` only in 9.1, in the block of the page Gathering and its sizes. `tests/own_frames.lua` only in 9.1, if the page needs it. `Tracker.lua` and `XP.lua` in none.

Each group also puts its calls and events with their sources from decision 22 and `research.md` into `forever-api.md`, and new globals of the game into `.luacheckrc`. **No code of FarmMode Forever or NodeRadar is needed.** Whoever takes some all the same reads "Taking more than knowledge" in `research.md` first.

## 1. The three pictures

- [x] 1.1 `tools/draw_beams.lua` (decision 20): `Beam`, `BeamHollow` and `BeamRing`, shapes as `bell` and `rails` in the script of the mockup, strengths and lines as in the sheet. Writes only with the word "write", else returns its functions. Head of the file: what it is for and how to run it. Verify `luajit tools/draw_beams.lua write` makes three files in `images/`, 64 by 256, 64 by 256 and 128 by 64
- [x] 1.2 `tests/images_test.lua`: each file has the right header and length, is the same as what the script gives now, and has the strengths of the sheet at 0, 40, 68, 80 and 100% of the full column and at 0, 50, 82 and 100% of the hollow one. No picture has a visible point at its left or right edge, and `Beam` none at its top, or a line would show when it is stretched or turned. Verify it fails after one changed byte
- [x] 1.3 `.pkgmeta` leaves out `tools`. `tests/toc_test.lua`: each picture that a Lua file names is in `images/`, each one there is named, and `.pkgmeta` leaves out `tools` and not `images`. Until group 2 names them, the script is what names them. Verify the test fails for a missing file, a file too many, and `images` in the list

## 2. The full beam

- [x] 2.1 `Gathering.lua`, first part, and its line in the TOC: `ns.GATHER_SPELLS`, `ns.getKindByCursor`, `ns.readObjectID`, `ns.hasRareFind` with its sources in the head, `ns.mayRaysOpen` (decisions 2, 3, 8 and 9). Verify in `tests/gathering_test.lua`: names of the cursor with and without size and "Unable", as path and as atlas, "minecart" and other pictures give none. Numbers out of texts of objects, creatures, players, nil and nonsense. The four numbers, and Small Thorium Vein not. Rays may open without an earlier time and after 60 seconds, but not after 59, and never after a fight
- [x] 2.2 `tests/world.lua`, no test of its own: stand-ins for plates, settings, professions, the object that is picked, loot, map, pin, tracking and marker. They hide what `forever-api.md` calls hidden, refuse protected settings in a fight, raise an error when a plate or something on it is measured, and send the late and the synchronous events as recorded. Verify in 2.4
- [x] 2.3 `Beams.lua`, the full beam with ring, own sign and text (sheet, "Parts in the world" and "Motion and sound"), and its 4 rays with their opening (decision 9). It gets name, kind, `hasRareFind`, and whether a fight has just ended. `Nodes.lua`, first part: `ns.readNode(unit)` and `ns.getGatherSkills()` (decision 2). Verify in 2.4
- [x] 2.4 `NearBeam.lua`: borrowed settings (decision 6) and plate (decision 7). Verify in `tests/near_beam_test.lua`:
  - each scenario of "Full beam on the herb or vein right by the player" and "The Interact Key is borrowed and given back", and those of "Moments without a beam" that are not about the hollow one
  - each way of the table of decision 6, by copying what is saved from one login to the next, with and without a fight. After it, each of the four settings has the value that the table says. A crash is a login with the saved tables of the logout before
  - a player's own range of 60, an own Interact Key that was on, another addon that changes one setting, the gamepad interface, a character that borrows nothing and changes the Interact Key itself
  - name and number hidden, cursor without an answer: the second way, or no beam and no error
  - parts, sizes and places on a screen of 768 and of 1440 high, at UI scale 0.64 and 1, and at the largest Text Size. The beam takes no mouse
  - "Nodes with a rare find stand out" and "The rays open once", each scenario about the full beam. Angles, lengths and places of the 4 rays, all below the column. The animation is played once at the first rare node, not at a second one 59 seconds later, again at 60, and not at the first drawing after a fight, which also starts no minute. From a rare node to an ordinary one and back nothing of the rays is left or missing. A hidden number: no rays, no error
- [x] 2.5 Verify that all checks pass, and that with the switch off no test but the new ones needs a new stand-in

## 3. The page with the first switch

- [x] 3.1 `tests/own_frames.lua`, `newOptionsGlobals`: `options.rowPage` is found by the name of the page and no longer the last one below ours, and there is `options.gatheringPage`. Verify `tests/options_test.lua` passes unchanged
- [x] 3.2 `Options.lua`: the page "Gathering" with heading, "Herbs and ore nearby", its notes, tooltip and Defaults (decision 21, sheet "The page Gathering"; tooltip letter for letter as `NEAR_TIP` in the mockup). The comments and the head that speak of two pages. Verify in `tests/options_test.lua`: "The page Gathering", "Notes beside the switches for the beams" and "Defaults of the page Gathering", what is about the first switch, also in a fight and with "All Settings"
- [x] 3.3 The preview with the full beam and below it the line about the rays with its small sign of 8 rays (sheet), drawn by `Beams.lua`. Verify places and text, that nothing in it moves or takes the mouse, that opening the page starts no minute for the rays, and that the page ends at the height of the sheet
- [x] 3.4 Verify all checks. **From here on the full beam can go out alone**

## 4. The places

- [x] 4.1 `Gathering.lua`, second part: the text of a place, `ns.openPlaces`, `ns.addPlace` and `ns.POOL_ITEMS` with its source (decisions 4 and 5). Verify in `tests/gathering_test.lua`: "One spot is one place" and "The list has an end and survives damage", each scenario. Names with commas, umlauts and Chinese letters. 9.9 and 10.1 yards. The same spot on two continents. 5,000 places and one more
- [x] 4.2 `Nodes.lua`, second part: hears herbs and ore (decision 3) and pools (decision 4), and saves. Verify in `tests/places_test.lua`: "Places come from own gathering" and "Fishing pools are remembered where the player stood", each scenario. Also `LOOT_READY` twice, a hidden and a missing source, a hidden name, an object looted without a spell after an interrupted attempt, herbs out of a corpse, no position, a dungeon, and a pool pointed at 121 seconds or 11 yards ago
- [x] 4.3 The numbers of saved places feed the second way of decision 2. Verify in `tests/near_beam_test.lua` with a cursor that says nothing: no beam on the first Mageroyal, one on the second
- [x] 4.4 Verify all checks, and that nothing of this shows on the page yet

## 5. The hollow beam goes

- [x] 5.1 `tools/draw_beams.lua`: `BeamHollow` goes with `rails` and its strengths, and `images/BeamHollow.tga` with it. `RadarRing` comes, 64 by 64 for 32 units, in its own colors: inside black .55, the line of 2 in gray .8 at 13 from the middle, the black edge of 5 at .7 below it (decision 20, sheet "Parts of the radar"). `tests/images_test.lua` follows. Verify `luajit tools/draw_beams.lua write` gives three files, the ring is the same after a quarter turn, and `grep -rn "BeamHollow" --include=*.lua .` finds nothing
- [x] 5.2 `tests/world.lua`: pin, tracked quest and marker go, and what was only for them, also the last part of `tests/near_beam_test.lua` that checks these stand-ins. What it checks of the places stays. The heads of `Beams.lua`, `Gathering.lua`, `Nodes.lua` and `NearBeam.lua` and the comments in them speak of one beam. Verify `grep -rniE "hollow beam|BeamHollow|waypoint|super_\?track|C_Navigation" --include=*.lua .` finds nothing, and that all checks pass
- [x] 5.3 `NearBeam.lua`: with the interface for gamepads `ns.getNearBeamState()` does not return "on". Verify "Interface for gamepads" in `tests/near_beam_test.lua` and `tests/options_test.lua`

## 6. The rules of the radar

- [x] 6.1 `RadarRules.lua` with its line in the TOC (decisions 1, 16 and 17): `ns.chooseRings`, and the place of a ring from distance, direction and radius. Verify in `tests/radar_rules_test.lua`:
  - 14.9, 15, 180 and 180.1 yards, 41 places, two within 10 yards with and without a rare find, three in a row 8 yards apart, another kind, another continent, no place, two kinds tracked
  - north, east, south and west, each while looking in each of the four directions, and a place at 45 degrees. A ring stands where the game would draw the dot, worked out in the test in another way. With direction 0 the same as a map that does not turn. In a cave rings beyond the edge are left out
  - the list of rings is the same table each time, and 5,000 places take less than 2 ms
- [x] 6.2 `RadarRules.lua`: `ns.mayRadarOpen`, `ns.getRadarNote` and `ns.getRadarLine` (decisions 18 and 19). Verify each row of the sheet's table "When it is open", 1.9 and 2 seconds after a fight, and for note and line every pair of reasons that apply at once
- [x] 6.3 `Nodes.lua`: hands out place and direction as plain numbers without a table, nil where the game does not tell, the list of places with its length, which kinds are tracked, and whether the character has Fishing. `NearBeam.lua` goes on by herbs and ore only. Verify in `tests/places_test.lua`: both ranks of each spell, two active at once, a hidden place, no direction. In `tests/near_beam_test.lua`: a character with only Fishing borrows nothing

## 7. The minimap, taken and given back

- [x] 7.1 `tests/world.lua`: the minimap with its container, cluster and children, both zooms with their settings, turning, tracking and filters, coordinates, eye, Edit Mode with the size of the dots, loading screens, `/reload` and crash as research has them. It stops the test when the addon writes a field of one of them, hooks one, gives one a script, calls something on the cluster that is not only for reading, hides the map, gives it another parent or a scale, or sets an alpha that is neither 0 nor the player's. A protected map refuses in a fight without an error. Verify in 7.2
- [x] 7.2 `RadarMap.lua` (decisions 10 to 13 and 15). Verify in `tests/radar_map_test.lua`, each time by comparing the whole map, coordinates, eye, children, settings and filter with those from before:
  - taken and given back, at an own size of 50, 100 and 200%, own zooms of 0 and 3, dots of 50 and 200%, turning on before and off, the eye on the map and elsewhere, children with and without a mouse, and one that comes while it is taken
  - inside and outside changed while it is taken, given back in either, then the other one, also after a logout
  - not taken: a map that is elsewhere, hidden, protected, or whose anchor the game hides
  - the start of a fight, with the event before and after the lockdown, and with a map that has become protected meanwhile: invisible, without a mouse, without dots, and home when the fight ends
  - another addon that takes the map while it is ours, keeps it for a minute and puts back what it has found, also with the switch off by then. One that pulls it home at each `SetPoint`. One whose hook raises an error
  - an error at each single step of taking and of giving back: the map is home at the latest one second later
  - `/reload`, logout and crash with the map taken, and the login after each
- [x] 7.3 Verify all checks, and that no file calls it yet

## 8. The radar

- [x] 8.1 `Radar.lua`: our parts (sheet, "Parts of the radar"), and rings that move in each frame (decisions 16 and 17). Verify in `tests/radar_test.lua`:
  - sizes and places on a screen of 768 and of 1440 high, at UI scale 0.64 and 1 and at the largest Text Size. Everything below the map and without a mouse. In a cave only the first line
  - "The radar around the character" and "Rings where the player gathered before", each scenario that is about our parts
  - 1,000 frames of running and turning with 40 rings make no table, no text and no function, counted by `collectgarbage`, and a frame in which nothing has moved asks for place and direction and does nothing else. A closed radar runs nothing in a frame
  - place or direction missing for some frames: no ring, then all again
- [x] 8.2 `Radar.lua`: the switch, all events and the look of each second (decisions 14 and 18), and the one `pcall` around everything. Verify "The radar opens and closes by itself", "The minimap always comes back" and "Other addons that use the minimap", each scenario, each row of the table of decision 14, and an error in the `OnUpdate`, in the look and in each handler: the map is home, the error reaches the game's handler once, and the radar stays closed until the next login
- [x] 8.3 A long random play, with everything of 7.2 and 8.2 in any order, also two things in one frame: after each step the map is home or ours, never anything between, with the switch off always home within a second after the last fight, and never an error or a blocked call. Verify that all checks pass, and that with the switch off no test but the new ones needs a new stand-in

## 9. The ways to the radar

- [x] 9.1 `Options.lua`: the heading "Herbs, Ore and Fish", the switch "Radar" with its notes and `RADAR_TIP` letter for letter, the right half of the preview, and the full question of Defaults (decision 21, sheet "The page"). Verify in `tests/options_test.lua` the three requirements of the page, each scenario, that note and number follow, and that Defaults and "All Settings" bring the map home, also in a fight
- [x] 9.2 The key, the command and the button in the corner (decision 19, sheet "Texts" and "Motion and sound"): `Bindings.xml`, the global function and the two global texts, one word in `UI.lua` with its head, the button in `Radar.lua`. `tests/toc_test.lua` knows that `Bindings.xml` is loaded without the TOC and must not stand in it, and that the function it calls exists. Verify "Ways to turn the radar on and off", each scenario, in `tests/radar_test.lua`, each line of the chat letter for letter, and that all checks pass

## 10. The docs of the project

- [x] 10.1 CLAUDE.md, "Files": `Gathering.lua`, `Nodes.lua`, `RadarRules.lua`, `Beams.lua`, `NearBeam.lua`, `RadarMap.lua`, `Radar.lua`, `Bindings.xml`, `images/`, `tools/draw_beams.lua` and that it is not in the zip, `tests/world.lua`, the new tests, and `Options.lua` with three pages. The first paragraph says that the addon also marks herbs, ore and pools. Verify each file of the TOC has its line
- [x] 10.2 `wow-addon-coding`: which file asks what, that nothing on a plate is measured, that only `RadarMap.lua` touches the minimap and in which order it goes back, the one `OnUpdate` and that it makes no garbage, what is borrowed for the beam, "rare find" and not "valuable", the new cases of hidden values, the new globals, and the new tests. The number of locals of each file is counted anew. Verify with `grep -rn "No \`OnUpdate\`\|four exceptions\|two pages\|both pages" .claude/skills` that no line contradicts the code
- [x] 10.3 `wow-addon-development`: `nearBeam`, `radar`, `places` and `ownInteract` for the account and `ownMap` for the character under "Saved settings", that pictures need a restart, `xmllint` for `Bindings.xml`, both features in the smoke test, and steps in `references/in-game-test.md`. `images/` and `Bindings.xml` belong to what a clone copies. In `references/lessons.md` how the hollow beam ended: planned on a part of the game that the test version already took away. **Before something new of the game is planned on, the test build is read too.** Verify that the names are those of the code
- [x] 10.4 `wow-addon-design`: beam, rays and radar with the sheet under "Chosen direction", also that beams and rays move once when they come, the third page and the room on it in `references/ui-templates.md`, and own pictures in `references/visual-means.md`. Verify no line still says that there are two pages
- [x] 10.5 `openspec/open-points.md`: this change with what is still open, its row in the table of open looks with the new sum, and at `signal-valuable-loot` the second sentence of number 42 of the assumptions. `CREDITS.md`: that the numbers of nodes and pool items are facts from the named collections, and that no text or picture of them is used. In `forever-api.md` the looks 9.2, 9.3 and 9.11 become 12.5, and 9.5 and 9.6 become 12.8. Verify with the `grep` below that table, and `grep -rn "look 9\." .claude` finds nothing

## 11. README.md and CHANGELOG.md

- [x] 11.1 **Writer:** README.md and a section in CHANGELOG.md. **Facts:** what the beam and the radar show, how far each reaches, that both are off at first, where and how they are turned on, that the radar opens by itself while something is tracked and closes in fights, towns and dungeons, that the minimap is not in its corner meanwhile, that places come from own gathering, how a pool is remembered, what the beam does to the Interact Key, the four kinds of nodes with rays, that rays say "it can" and not "it will", that `/reload` always brings the minimap back, and that this update needs a restart of the game. **Decided by the owner:** both switches off, to see what is there now, and that expensive finds stand out. For what a player loses, see numbers 1 to 42 of the assumptions. Verify against the specs of this change

## 12. Looks in the game

Only once everything is built. With `/console scriptErrors 1`. The first ones matter most. If a look fails, the sheet has what to do under "To look at in the game".

- [ ] 12.1 **Owner, the radar:** turn both switches on and cast Find Herbs or Find Minerals outside a town. The map lies large around your character without any ground, with the dots of the game, and turns with you. Send a screenshot
- [ ] 12.2 **Owner, the minimap comes back:** give the radar a key first. "Open or close the radar" stands in the game's Keybindings under the heading "Baggregate", and the key does that. Zoom the minimap in two steps. Then with the radar open, one after the other: "Close Radar", a fight, a town, a dungeon, Edit Mode, `/reload`, a logout, a logout in the middle of a fight, and the game closed in the task manager. Each time the minimap is in its corner, with its size and mouse. The zoom is yours again each time, except after the task manager
- [ ] 12.3 **Owner, the rings:** gather some herbs, stay in the area, and come back later. The dots lie in the rings, also while you run and turn, and a ring you have just emptied has no dot
- [ ] 12.4 **Owner, the mouse:** right-click a herb and an enemy behind the radar, and use an item from the bags right after a fight has begun. No tooltip of the map, no "action blocked"
- [ ] 12.5 **Owner, the beam:** go to a herb and to a vein of a kind that you have never gathered, and run past one at 8 yards. The beam is there, its foot at the ground, with one round sign and not two, and the name above that. At a Rich Thorium Vein it has rays, not cut off and turned right, that open once. Send a screenshot of a herb and one of a vein
- [ ] 12.6 **Owner, on a character that heals:** the first switch on, no target, somebody near. On whom does a heal land? With the switch off again, the Interact Key is as before
- [ ] 12.7 **Owner, other places:** the radar in a cave, on a flight and on a ship. The rings are right or gone, never beside their dots. Before the flight stand beside a herb with the beam on it, then talk to the flight master and fly off: the beam goes
- [ ] 12.8 **Owner, places and fish:** mine a vein until it is gone, pick a herb and skin an animal: the number beside "Radar" grows by two. With a fishing pole in hand point at a school and fish in it: one more. With Find Fish: is the school a dot?
- [ ] 12.9 **Owner:** a while of playing with it in an area with many places, also with a full group and other addons. With GatherMate2 or Questie, if you have them, the open radar shows no tooltips of theirs and swallows no clicks. Name what is slow or disturbs. `designer` compares all screenshots with [mockup.html](mockup.html) and the sheet, and each difference is fixed or accepted by the owner
- [ ] 12.10 **Owner, after the game's update to 1.60.2:** 12.1, 12.2 and 12.5 once more

"Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are requirements or scenarios of the specs. "All checks" are `luacheck .` and every test in `tests/`. README.md and CHANGELOG.md belong to the writer.

| Group | Needs | A release after it has |
|---|---|---|
| 1 The three pictures | nothing | nothing new |
| 2 The full beam | 1 | nothing new, because no switch turns it on |
| 3 The page with the first switch | 2 | the full beam, complete |
| 4 The places | 2 | the same, and places are collected |
| 5 The hollow beam | 3, 4 | the same |
| 6 The second switch | 5 | both beams |
| 7 The docs of the project | 6 | |
| 8 README.md and CHANGELOG.md, **Writer** | 7 | |
| 9 Looks in the game, **Owner** | 9.1 and 9.2 nothing, the rest a release | |

The rays for rare finds have no group of their own. They are built with their beam, in 2.3, 3.3 and 5.2 (decision 18). So `Beams.lua` is changed only twice.

**Files that another session may be working on:** `Options.lua` in 3.2, 3.3 and 6.1, always in the block of the new page behind that of the page Price Row, and at the top in the sizes and the two comments that speak of two pages. `tests/own_frames.lua` only in 3.1, in `newOptionsGlobals`. `UI.lua`, `Tracker.lua`, `XP.lua` and their tests in none.

Each group also puts its calls and events with their sources from decision 17 and `research.md` into `forever-api.md`, and new globals of the game into `.luacheckrc`.

## 1. The three pictures

- [x] 1.1 `tools/draw_beams.lua` (decision 15): `Beam`, `BeamHollow` and `BeamRing`, shapes as `bell` and `rails` in the script of the mockup, strengths and lines as in the sheet. Writes only with the word "write", else returns its functions. Head of the file: what it is for and how to run it. Verify `luajit tools/draw_beams.lua write` makes three files in `images/`, 64 by 256, 64 by 256 and 128 by 64
- [x] 1.2 `tests/images_test.lua`: each file has the right header and length, is the same as what the script gives now, and has the strengths of the sheet at 0, 40, 68, 80 and 100% of the full column and at 0, 50, 82 and 100% of the hollow one. No picture has a visible point at its left or right edge, and `Beam` none at its top, or a line would show when it is stretched or turned. Verify it fails after one changed byte
- [x] 1.3 `.pkgmeta` leaves out `tools`. `tests/toc_test.lua`: each picture that a Lua file names is in `images/`, each one there is named, and `.pkgmeta` leaves out `tools` and not `images`. Until group 2 names them, the script is what names them. Verify the test fails for a missing file, a file too many, and `images` in the list

## 2. The full beam

- [ ] 2.1 `Gathering.lua`, first part, and its line in the TOC: `ns.GATHER_SPELLS`, `ns.getKindByCursor`, `ns.readObjectID`, `ns.hasRareFind` with its sources in the head, `ns.mayRaysOpen` (decisions 2, 3, 12 and 18). Verify in `tests/gathering_test.lua`: names of the cursor with and without size and "Unable", as path and as atlas, "minecart" and other pictures give none. Numbers out of texts of objects, creatures, players, nil and nonsense. The four numbers, and Small Thorium Vein not. Rays may open without an earlier time and after 60 seconds, but not after 59, and never after a fight
- [ ] 2.2 `tests/world.lua`, no test of its own: stand-ins for plates, settings, professions, the object that is picked, loot, map, pin, tracking and marker. They hide what the table of decision 17 calls hidden, refuse protected settings in a fight, raise an error when a plate or something on it is measured, and send the late and the synchronous events as recorded. Verify in 2.4
- [ ] 2.3 `Beams.lua`, the full beam with ring, own sign and text (sheet, "Parts in the world" and "Motion and sound"), and its 4 rays with their opening (decision 18). It gets name, kind, `hasRareFind`, and whether a fight has just ended. `Nodes.lua`, first part: `ns.readNode(unit)` and `ns.getGatherSkills()` (decision 2). Verify in 2.4
- [ ] 2.4 `NearBeam.lua`: borrowed settings (decisions 6 and 14) and plate (decision 7). Verify in `tests/near_beam_test.lua`:
  - each scenario of "Full beam on the herb or vein right by the player" and "The Interact Key is borrowed and given back", and those of "Moments without a beam" that are not about the hollow one
  - each way of the table of decision 14, by copying what is saved from one login to the next, with and without a fight. After it, each of the four settings has the value that the table says. A crash is a login with the saved tables of the logout before
  - a player's own range of 60, an own Interact Key that was on, another addon that changes one setting, the gamepad interface, a character that borrows nothing and changes the Interact Key itself
  - name and number hidden, cursor without an answer: the second way, or no beam and no error
  - parts, sizes and places on a screen of 768 and of 1440 high, at UI scale 0.64 and 1, and at the largest Text Size. The beam takes no mouse
  - "Nodes with a rare find stand out" and "The rays open once", each scenario about the full beam. Angles, lengths and places of the 4 rays, all below the column. The animation is played once at the first rare node, not at a second one 59 seconds later, again at 60, and not at the first drawing after a fight, which also starts no minute. From a rare node to an ordinary one and back nothing of the rays is left or missing. A hidden number: no rays, no error
- [ ] 2.5 Verify that all checks pass, and that with the switch off no test but the new ones needs a new stand-in

## 3. The page with the first switch

- [ ] 3.1 `tests/own_frames.lua`, `newOptionsGlobals`: `options.rowPage` is found by the name of the page and no longer the last one below ours, and there is `options.gatheringPage`. Verify `tests/options_test.lua` passes unchanged
- [ ] 3.2 `Options.lua`: the page "Gathering" with heading, "Herbs and ore nearby", its notes, tooltip and Defaults (decision 16, sheet "The page Gathering"; tooltip letter for letter as `NEAR_TIP` in the mockup). The comments and the head that speak of two pages. Verify in `tests/options_test.lua`: "The page Gathering", "Notes beside the switches for the beams" and "Defaults of the page Gathering", what is about the first switch, also in a fight and with "All Settings"
- [ ] 3.3 The preview with the full beam and below it the line about the rays with its small sign of 8 rays (sheet), drawn by `Beams.lua`. Verify places and text, that nothing in it moves or takes the mouse, that opening the page starts no minute for the rays, and that the page ends at the height of the sheet
- [ ] 3.4 Verify all checks. **From here on the full beam can go out alone**

## 4. The places

- [ ] 4.1 `Gathering.lua`, second part: the text of a place, `ns.openPlaces`, `ns.addPlace` and `ns.POOL_ITEMS` with its source (decisions 4 and 5). Verify in `tests/gathering_test.lua`: "One spot is one place" and "The list has an end and survives damage", each scenario. Names with commas, umlauts and Chinese letters. 9.9 and 10.1 yards. The same spot on two continents. 5,000 places and one more
- [ ] 4.2 `Nodes.lua`, second part: hears herbs and ore (decision 3) and pools (decision 4), and saves. Verify in `tests/places_test.lua`: "Places come from own gathering" and "Fishing pools are remembered where the player stood", each scenario. Also `LOOT_READY` twice, a hidden and a missing source, a hidden name, an object looted without a spell after an interrupted attempt, herbs out of a corpse, no position, a dungeon, and a pool pointed at 121 seconds or 11 yards ago
- [ ] 4.3 The numbers of saved places feed the second way of decision 2. Verify in `tests/near_beam_test.lua` with a cursor that says nothing: no beam on the first Mageroyal, one on the second
- [ ] 4.4 Verify all checks, and that nothing of this shows on the page yet

## 5. The hollow beam

- [ ] 5.1 `Gathering.lua`, third part: `ns.findNearest`, `ns.stepGuide`, the sizes by distance, the steps of the yards and the oval (decisions 8, 11 and 13; sheet, "Which beam, when" and "Parts in the world"). Verify in `tests/gathering_test.lua`: "Hollow beam over the nearest known place", "Fishing pools" and "Which place goes first", each scenario. The sizes at 40, 100 and 200 yards are 150, 75 and 48. The time for 5,000 places, printed and not judged
- [ ] 5.2 `Beams.lua`: the hollow beam with sign, text, "Looks empty" and the sign at the edge, and its `OnUpdate` (decision 11). Its rays: 5 at the sign, 7 at the edge that turn with the arrow, none at "Looks empty" and at a pool (decision 18). Verify in 5.3
- [ ] 5.3 `FarBeam.lua`: ticker, pin, quest and marker (decisions 9 and 10), and that the two beams make way for each other. Verify in `tests/far_beam_test.lua`:
  - "One beam at a time", "Map pin and tracked quest are borrowed and given back", "No position from the game" and "Moments without a beam", each scenario
  - "Nodes with a rare find stand out" and "The rays open once", each scenario about the hollow beam. The angles at the edge for an arrow in 8 directions, with none where the arrow is. One minute for both beams: opened by the hollow one, the full one 40 seconds later has its rays at once, and the other way round. Back from the edge after a minute they open, at the edge never
  - every order in which both events about pin and tracking can come, also none. "Reached destination" by the game. The player clicks a quest once and twice, sets a pin over ours, removes ours, tracks a point on the map
  - each way of the table of decision 14, with the mark kept and not kept over the login. After each, the map has no pin of ours, or the note says for what the beam waits
  - no frame from the game, no valid position ever, a hidden middle of the frame, a map that takes no pin, a place across the border of a map
  - a long random play with places, fights, towns, flights, pins of the player and another addon: never two beams, never an error, and after switching off always the pin and the quest of the player
- [ ] 5.4 Verify all checks, and that without `FarBeam.lua` in the TOC the full beam still passes its test

## 6. The second switch

- [ ] 6.1 `Options.lua`: "Places further away" with its notes in the order of the sheet, "The game gives no position. Type /reload to try again." right after the gray one, `FAR_TIP` letter for letter, the hollow half of the preview, the count that follows, and the full question of Defaults. Verify in `tests/options_test.lua`: the three requirements of the page, each scenario, and each pair of notes that apply at once
- [ ] 6.2 Both switches together: "Looks empty" with the first on, and going without a word with it off, switched while the beam leads. Verify in `tests/far_beam_test.lua`, and that all checks pass

## 7. The docs of the project

- [ ] 7.1 CLAUDE.md, "Files": the five new files, `images/`, `tools/draw_beams.lua` and that it is not in the zip, `tests/world.lua` and the five new tests, and `Options.lua` with three pages. The first paragraph says that the addon also marks herbs, ore and pools. Verify each file in the TOC has its line
- [ ] 7.2 `wow-addon-coding`: who asks about nodes, that nothing on a plate is measured, the one `OnUpdate`, what is borrowed and in which order it goes back, that `ownInteract` is written before the settings, how the rays are drawn and where their minute is kept, "rare find" and not "valuable", the new cases of hidden values, and the new tests. The number of locals of each file is counted anew. Verify with `grep -rn "No \`OnUpdate\`\|four exceptions\|two pages\|both pages" .claude/skills` that no line contradicts the code
- [ ] 7.3 `wow-addon-development`: `nearBeam`, `farBeam`, `places` and `ownInteract` under "Saved settings", that pictures need a restart, a point for both beams in the smoke test, and steps in `references/in-game-test.md`. `images/` belongs to what a clone copies. Verify that the names are those of the code
- [ ] 7.4 `wow-addon-design`: a point for both beams and the rays with the sheet under "Chosen direction", also that beams and rays move once when they come, beside "Motion: only after a changed amount", the third page and the room on it in `references/ui-templates.md`, and own pictures in `references/visual-means.md`. Verify no line still says that there are two pages
- [ ] 7.5 `openspec/open-points.md`: this change with what is still open, its row in the table of open looks with the new sum, and at `signal-valuable-loot` the sentence of number 31 of the assumptions. `CREDITS.md`: that the numbers of nodes and pool items are facts from the named collections, and that no text or picture of them is used. Verify with the `grep` below that table

## 8. README.md and CHANGELOG.md

- [ ] 8.1 **Writer:** README.md and a section in CHANGELOG.md. **Facts:** both beams, how far each reaches, that both are off at first and where they are turned on, that places come from own gathering, how a pool is remembered, what the first switch does to the Interact Key, what the second one borrows, that the game marks one object at a time, the four kinds of nodes with rays, that rays say "it can" and not "it will", and that this update needs a restart of the game. **Decided by the owner:** the look, both switches off, and that expensive finds stand out. For what a player loses, see numbers 1 to 36 of the assumptions. If only a part is released, only that part. Verify against the specs of this change

## 9. Looks in the game

With `/console scriptErrors 1`. Sheet, "To look at in the game". **9.1 and 9.2 need no release and decide the most,** so they can be done at once.

- [ ] 9.1 **Owner, the marker on the present version:** Ctrl-click the world map about 100 yards away from you, and click the pin so that it is tracked. Turn towards it and type both lines. A yellow bar has to stand there, stay on the spot while you turn, and the chat says "true", "false" and about 100. If not, there will be no hollow beam, and groups 5 and 6 wait
  - `/run local t=UIParent:CreateTexture() t:SetColorTexture(1,.8,0) t:SetSize(20,150) t:SetPoint("BOTTOM",C_Navigation.GetFrame(),"CENTER")`
  - `/run local n=C_Navigation print(n.HasValidScreenPosition(),n.WasClampedToScreen(),n.GetDistance(),n.GetTargetState())`
- [ ] 9.2 **Owner, how the game names a herb:** tick "Enable Interact Key" in the game's options and type `/console SoftTargetIconGameObject 1`. Stand in front of a herb you can pick, so that the game shows its icon over it, and type the line. Send what the chat says: the name, a text that begins with "GameObject", "true", and one or two values for the picture. The same at an ore vein and at a mailbox. Then `/console SoftTargetIconGameObject 0`, and the tick as it was
  - `/run local u,t="softinteract",UIParent:CreateTexture() print(UnitName(u),UnitGUID(u),SetUnitCursorTexture(t,u,nil,true,false),t:GetTextureFileID(),t:GetAtlas())`
- [ ] 9.3 **Owner:** turn the first switch on and stand 10 yards from a herb. The beam stands on it behind the game's icon. Send a screenshot
- [ ] 9.4 **Owner:** run past a herb at 8 yards, with it at your side and behind you. The beam comes. If not: `SoftTargetInteractArc` 1
- [ ] 9.5 **Owner:** mine a vein until it is gone, pick a herb, and skin an animal. The number beside "Places further away" grows by two
- [ ] 9.6 **Owner:** with a fishing pole in hand, point at a pool, fish in it until you catch its fish, and look at the number again: one more
- [ ] 9.7 **Owner:** follow the hollow beam from about 150 yards to a place, once to one that is there and once to an empty one. Screenshots at 200, 100 and 40 yards, on snow, at night, zoomed in and out
- [ ] 9.8 **Owner:** track a quest, let the beam lead, and then each: a fight, a town, `/reload`, a logout, a click on another quest, a pin of your own. Afterwards the quest is tracked again, and the map has only your own pin
- [ ] 9.9 **Owner, on a character that heals:** the first switch on, no target, somebody near. On whom does a heal land? With the switch off again, the Interact Key is as before
- [ ] 9.10 **Owner:** turn both switches on, log out and in, let the hollow beam lead, and close the game in the task manager. Log in, wait 10 seconds and turn both off: the Interact Key is as before, and the map has no pin of ours
- [ ] 9.11 **Owner:** a Rich Thorium Vein, and a Black Lotus if you meet one, from near, from about 100 yards, and with the place behind you. The rays point outward, end softly and are not cut off. They open once, if the last ones were more than a minute ago. Send screenshots. If they are cut off or turned wrong: only 0, 90 and 180 degrees. If the opening looks bad: they fade in (sheet). `designer` compares all of this group with [mockup.html](mockup.html) and the sheet, and each difference is fixed or accepted by the owner

## Why

The owner on 2026-12-28: "sometimes its hard to see resources in wow forever, such as herbs, ores, fishing. is it possible to add some visual beam effect above them that can be seen from far distance same as radar?" Later: "we need to show beam once node is available, go for it", and then "you investigate properly and do it, and I'll test the final result".

**The change took another course on that day.** First there were two beams, a full one close by and a hollow one over places from before. The hollow one is dropped: version 1.60.2 of the game takes away what it stood on, and it never knew whether anything was there. The game does show on its own minimap what is there now. So that minimap becomes a radar.

## What Changes

All of it is built, in groups 1 to 11 of the tasks, reviewed, and out since v0.0.19-alpha. After the owner's first look, v0.0.20-alpha knows every herb and vein by its number, and the beam has a new look. The owner's looks in the game are still open.

- **A full beam on the herb or vein right by you,** up to about 15 yards away, also the first of its kind and in every language. It rises from the foot of the node, with a round sign for herb or ore and the name above that.
- **Places are remembered by themselves,** for all characters together, from the first herb on.
- **A radar around your character while you track herbs, minerals or fish.** It is the game's own minimap, large, without ground, turning with you, so each dot is something that is there now. It opens and closes by itself.
- **Rings at the places where you gathered before,** below the dots. A dot in a ring: there now. An empty ring: nothing now. A dot without a ring: new to you.
- **Herbs and veins that can give something expensive have rays,** in the beam and around their rings: Black Lotus, Rich Thorium Veins and Heavy Thorium Veins. The owner: "we want special highlight for resources that drop expensive stuff, such as arcanite crystal or balck lotus".
- **A third options page, "Gathering",** with one switch for each of the two. Both are off at first. The radar also has a key, `/baggregate radar`, and a button in the empty corner of the minimap.
- **Borrowed from the game, and given back:** four settings around the Interact Key for the beam, and the minimap for the radar.

Not part of this change:
- A beam or a sign in the world for far nodes, and names or distances at the dots. The game does not let addons read them.
- A ready-made list of places. Its license is open. The search takes such a list without a change.
- A button that deletes places, dots on the world map, and settings for size, place, look or distance.
- Tracking herbs and minerals in turns, sounds, and beams over chests, quest objects, corpses and the bobber.
- README.md and CHANGELOG.md are the writer's, group 11 of the tasks.

**The design:** [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md). The owner has seen the first mockup with the beams and said "Yes, build it". The radar came after that. What is known of this client is in [research.md](research.md).

## Capabilities

### New Capabilities

- `gathering-beams`: when the full beam stands where, what it borrows from the game and how that goes back, and which nodes have rays
- `gathering-radar`: when the radar is open, what it shows, how it is turned on and off, and that the minimap always comes back
- `gathering-places`: which places are remembered, how many, and where from

### Modified Capabilities

- `options-page`: a third page "Gathering" with both switches, their notes, a preview and Defaults

## Order of archiving

The order in the proposal of `split-sessions-at-dungeons` stays, and **this change comes after it, as the twenty-second and last.** It replaces no older requirement and voids no older check.

## Impact

- New: `Gathering.lua`, `Nodes.lua`, `RadarRules.lua`, `Beams.lua`, `NearBeam.lua`, `RadarMap.lua`, `Radar.lua`, `Bindings.xml`, three pictures in `images/`, `tools/draw_beams.lua`, and the tests for them.
- Changed: `Options.lua` with a third page, one word in the command in `UI.lua`, `Baggregate.toc`, `.luacheckrc`, `tests/toc_test.lua` and `tests/options_test.lua`.
- Saved for the account: both switches, the places, the player's own values of the four settings, and that of the setting for a turning minimap. For the character: the player's own zooms of the minimap until they are back, and that the radar was open once.
- New files need a restart of the game. `/reload` is not enough after this update.
- CLAUDE.md, the skills, `CREDITS.md` and `openspec/open-points.md`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do", and here once more "do it, and I'll test the final result". Each is easy to change later.

**The radar: what the player loses or is not told**

1. **While the radar is open, there is no minimap in the corner,** so no ground, no roads, and no tooltips on its dots. With it go the coordinates, the eye of the group finder and the buttons that other addons have put around the map. The dial for day and night stays alone in the corner. The tooltip of the switch tells of the minimap, the tooltips, the coordinates and the eye, and nothing of the rest.
2. **With an addon that keeps the minimap in another place or shape, the radar never opens.** The page says "Waiting. Another addon is using the minimap." The same line stands there if the player has hidden the minimap with the game's own key, because the addon cannot tell the two apart. **If another addon moves or resizes the minimap again at once when the radar takes it, the radar stays closed until the next login or `/reload`,** also if that addon is told to stop meanwhile. Page and chat say that `/reload` helps. If another one takes the minimap while the radar is open, our rings stay for up to a second.
3. **Parts of other addons that hang on the map without belonging to it** go to the middle of the screen with it and stay visible there. Nothing says so.
4. **Not every dot is a herb or a vein.** Quests, group members and town services are dots of the game too. Only the colored areas of quests are switched off while the radar is open.
5. **If another addon had switched these areas off for good, they are on again after the radar was open.** In the game's own menu they cannot be switched off.
6. **After a crash with the radar open** the minimap is in its corner again, but zoomed out, and the player's own zoom is lost. The areas of quests come back by themselves, but not if it was the very first session with the radar on that character and the radar is off at the next login. Then they are missing on the map until the radar was open once more, or until "Uncheck All" in the game's tracking menu. Nothing says so.
7. **If the game refuses to move the map at the start of a fight, there is no minimap in that fight.** It is invisible then and lets every click through. By what was measured this happens only if another addon has hung something protected on the map in the meantime. In the same way the small minimap can go on turning until the fight is over, if the button with the name of the zone is protected. If the player logs out in that very fight, and the next character has a turning minimap in a layout of its own in Edit Mode, the map of that one does not turn until its next login. Nothing says so.
8. **After an error in the radar it stays closed until `/reload` or the next login.** The page says so, and so does the chat after the key or the command. What the error was only the game's own window for errors shows, if the player has that switched on.
9. **The radar can be closed without page or chat saying why:** while the character is dead, during a loading screen and for 3 seconds after it, in Edit Mode, if another addon has hung something protected on the minimap, and if the game has laid another map over it. **If the game does not tell the zone, the key gives a wrong reason:** the line about towns, dungeons and battlegrounds.
10. **An empty ring can be wrong.** The place is where the character stood, so a dot can lie a few yards beside the middle of its ring. How far away the game still shows a dot is not known: 186 yards were measured once, and the rings end at 180. Whether something in a cave is a dot while you are outside is not known either.
11. **No rings nearer than 15 yards,** because there the beam takes over, and not more than 40. Of places within 10 yards of each other only one has a ring.
12. **The radar tells direction, not way.** Whether a mountain is between you and the dot it does not say, only the game's small arrow for above and below.
13. **On a flight, a ship or a zeppelin the rings can be missing,** because the game may not tell the place there. The dots stay. On a ship they could also stand wrong. Nobody has recorded it.
14. **That schools of fish are dots at all with Find Fish is not known.** If they are not, the radar is empty while you track fish. The ring of a pool lies at the shore where you stood.
15. Only rings of what is tracked are there. The game tracks one kind at a time, so a character with both professions sees herbs or ore.
16. Between two fights that follow each other closely the radar stays closed. It opens 2 seconds after the last one, and until then the key says that it opens after the fight. These 2 seconds count only if the radar was on when the fight ended. Turned on right after a fight in which it was off, it opens at once.
17. If Edit Mode or another addon changes the setting for a turning minimap while the radar is open, the map stops turning until the radar opens anew. The rings follow that.
18. If another addon has set the size of the dots, it is that of Edit Mode afterwards. And if the radar opens or closes in the tenth of a second in which the character goes into a cave or out of it, the minimap can have the wrong zoom there afterwards. Nothing says so.
19. **With version 1.60.2 of the game** nothing of ours should change, by the docs of its test build. One thing can be seen: if the eye of the group finder appears while the radar is open, signs at the edge of the small minimap can stand a little too far inside until `/reload`.

**The places**

20. **Only pools are remembered that you point at with the mouse,** with a fishing pole in hand, and in which you catch within two minutes and ten yards one of 19 things that are typical of pools. The tooltip of "Radar" says to point at a school with the pole in hand before fishing in it. It does not say that a pool of another kind is never remembered.
21. **Now and then something else than a pool is remembered as one,** such as a mailbox on a pier, or the bobber of another player. It cannot be deleted.
22. **Quest objects that ask for Herbalism or Mining count as herbs and ore.** Corpses do not. Of two herbs clicked within a quarter of a second only one place is saved, with the name of the second and the number of the first. So rays can be missing or wrong there until one of them is gathered again. Nothing says so.
23. **At most 5,000 places are kept, for all characters together.** Then the one that was not gathered for the longest time goes. Nothing says so. They take about 2 MB of memory, also with both switches off.
24. Nothing is remembered in dungeons, raids and battlegrounds.
25. If the language of the game is changed, a place keeps its old name until something is gathered there again. A pool gets a second place then, because it has no number.

**The beam and its settings**

26. **After a crash the Interact Key may stay on until the next login with this addon.** If the addon is removed before that login, it stays on for good, and only the game's own option "Enable Interact Key" turns it off. The same goes for a logout in the middle of a fight.
27. **If the game crashes in the very session in which the switch was turned on, the player's own four values are lost,** and the game's defaults are set. With an own range above ours nothing is recognized after a crash, and the Interact Key stays on. Nothing says so.
28. **What the player changes in these four settings while the addon is off is lost if the very next session with the addon crashes.** Then the values from before that change come back.
29. **The full beam also stands on herbs and veins that your skill is too low for.** Nothing says so.
30. The full beam goes at once and does not fade, because it hangs on a frame that the game takes away.
31. **A herb or vein that a later version of the game adds has no beam the first time,** only after one was gathered. All of version 1.60.1 are known. Nothing says so.
32. If a node was picked by the game already when the switch is turned on, the beam comes with the next one.
33. If another addon changes one of the borrowed settings, its value stays, and the full beam may stop. Only for the Interact Key itself the page has a note. With another addon for the same purpose, such as Lueur or NodeGlint, both draw.
34. A character without Herbalism and Mining borrows nothing. **With the game's interface for gamepads neither the beam nor the radar works,** and the page says so. Whoever turns the beam on, then that interface, and then the beam off there, keeps our four values, with the Interact Key on, until the addon runs without that interface again. Nothing says so.

**The highlight for expensive finds**

35. **Only four kinds of nodes have it:** Black Lotus, Rich Thorium Vein, Ooze Covered Rich Thorium Vein and Heavy Thorium Vein, the first two with both of their numbers. That the last one gives something expensive is our conclusion, and that the second numbers give the same as the first ones comes from their names. The page does not list them.
36. **Small Thorium Veins do not have it.** On Forever they give no Arcane Crystals, by two public collections that agree. In other versions of the game they do. Nobody is told.
37. **Eight other herbs can hold a Black Lotus too since 17 December, in 1 to 3 of 100, and do not have it:** Gromsblood, Golden Sansam, Dreamfoil, Mountain Silversage, Plaguebloom, Icecap, Demonsage and Marefoil. With them almost every herb of a high level would stand out. Nobody is told.
38. **On the radar only a remembered place can have rays.** All dots of the game look alike. So a Black Lotus that you have never picked is a dot like any other, until you stand beside it and the game picks it.
39. **Rays say "it can", not "it will".** A Rich Thorium Vein gave an Arcane Crystal in about 3 of 100 loots. Only one line in the preview explains them.
40. The rays of the beam open at most once a minute and not after a fight. Those of rings never move. There is no sound.
41. **A node whose number the game hides has no beam,** also a Black Lotus. Nothing says so. At a Copper Vein the number was plain.
42. Prices play no part, also not with TradeSkillMaster. "Valuable" has one meaning in this project, that of the idea `signal-valuable-loot`: a line of loot worth more than an amount that the player has set. Ours is called "rare find". If that idea is built, nothing here has to change.

**How it works**

43. One switch for the radar, for all characters. The button in the corner turns it off, it does not only close it.
44. The radar is always in the middle, 560 units large and with dots of one and a half times their size.
45. No key is set at first.
46. The page is only in the list of the game's options and has no way of its own from the page Baggregate.
47. The pictures are drawn by a script in Lua, because LuaJIT is the one tool that is on both computers.

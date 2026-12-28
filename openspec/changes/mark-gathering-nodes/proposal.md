## Why

The owner on 2026-12-28: "sometimes its hard to see resources in wow forever, such as herbs, ores, fishing. is it possible to add some visual beam effect above them that can be seen from far distance same as radar?" A radar is not possible, because the game hides what it knows of far nodes. A beam on the plant right by the player is, and one over places that are known from before.

## What Changes

- **A full beam on the herb or vein right by you,** up to about 15 yards away, also the first of its kind and in every language.
- **A hollow beam over the nearest place where you gathered before,** up to 200 yards away. It is there for herbs and ore, and for fishing pools while a fishing pole is in hand.
- **Places are remembered by themselves,** for all characters together, from the first herb on.
- **A third options page, "Gathering",** with two switches. Both are off at first.
- **Herbs and veins that can give something expensive have rays** around their sign, in both beams: Black Lotus, Rich Thorium Veins and Heavy Thorium Veins. Added by the owner while this plan was written: "we want special highlight for resources that drop expensive stuff, such as arcanite crystal or balck lotus".
- **Borrowed from the game, and given back:** four settings around the Interact Key, the map pin and the tracked quest.

**The game marks one object at a time, and the highlight cannot change that.** Up to 15 yards the beam stands on the one object that the Interact Key would use. If that is a Peacebloom, a Black Lotus beside it gets no beam and no highlight. Far away there is one marker, so one beam.

Not part of this change:
- A ready-made list of places. Its license is open. Such a list could later feed the same search, see decision 4.
- A button that deletes places, a list of them, dots on the map or on the minimap, and an arrow.
- A choice of look, color, size, distance or kinds, and an amount from which something counts as expensive.
- Beams over chests, quest objects, corpses and the bobber, and sounds.
- README.md and CHANGELOG.md are the writer's, group 8 of the tasks.

**The design:** [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), seen by the owner on 2026-12-28: "Yes, build it". The section "Rare finds" came after that, on the owner's wish above, with the look that `designer` recommends. What is known of this client is in [research.md](research.md).

## Capabilities

### New Capabilities

- `gathering-beams`: when which beam stands where, what it says, what it borrows from the game and how that goes back, and which nodes stand out
- `gathering-places`: which places are remembered, how many, and where from

### Modified Capabilities

- `options-page`: a third page "Gathering" with both switches, their notes, a preview and Defaults

## Order of archiving

The order in the proposal of `split-sessions-at-dungeons` stays, and **this change comes after it, as the twenty-second and last.** It replaces no older requirement and voids no older check. `signal-valuable-loot` is only an idea. If it is planned, it reads number 31 below first.

## Impact

- New: `Gathering.lua`, `Nodes.lua`, `Beams.lua`, `NearBeam.lua`, `FarBeam.lua`, three pictures in `images/`, and `tools/draw_beams.lua`, which draws them and is not in the zip.
- Changed: `Options.lua`, `Baggregate.toc`, `.pkgmeta`, `.luacheckrc`, `tests/toc_test.lua`, `tests/options_test.lua`, `tests/own_frames.lua`. **`UI.lua`, `Tracker.lua` and `XP.lua` stay as they are.**
- Saved for the account: both switches, the places, and the player's own values of the four settings while the first switch is on. No session, history or setting that is saved already changes.
- New files need a restart of the game. `/reload` is not enough after this update.
- CLAUDE.md, the skills and `openspec/open-points.md`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". What the owner has settled about this change is not repeated here. Each is easy to change later.

**What the player loses or is not told**

1. **After a crash the game may keep what was borrowed until the next login with this addon.** The Interact Key then stays on, for all characters. If the addon is removed before that login, it stays on for good, and only the game's own option "Enable Interact Key" turns it off. The same goes for a disconnect or a logout in the middle of a fight, because the game refuses the change there.
2. **If the game crashes in the very session in which the first switch was turned on, the player's own four values are lost.** The next login recognizes that and sets the game's defaults. Only if the player had the range higher than ours before, nothing is recognized, and the Interact Key stays on until the player turns it off in the game's options. Nothing says so.
3. **After a crash the tracked quest does not come back,** because nothing was saved. Our map pin is recognized and removed. Should the game not keep the mark in it, it counts as the player's own: the hollow beam then waits, and the page says "Waiting until you remove your map pin."
4. **If the newest version of the game gives no position for the marker, there is no hollow beam at all.** The addon notices after 10 seconds, gives pin and quest back and tries again only after the next login or `/reload`. The page says "The game gives no position. Type /reload to try again.", and in the world nothing does.
5. **Only pools are remembered that you point at with the mouse,** with a fishing pole in hand, and in which you catch within two minutes and ten yards one of 19 things that are typical of pools. The game names a pool nowhere else. The tooltip of the switch says to point at a pool before fishing in it. It does not say that a pool of another kind, such as an unknown one of this version, is never remembered.
6. **Now and then something else than a pool is remembered as one,** such as a mailbox on a pier that you pointed at before a typical catch. It cannot be deleted.
7. **Quest objects that ask for Herbalism or Mining count as herbs and ore,** because the game opens them in the same way. Corpses do not: they have a way of their own.
8. **At most 5,000 places are kept, for all characters together.** Then the one that was not gathered for the longest time goes. Nothing says so.
9. Nothing is remembered in dungeons, raids and battlegrounds, and no hollow beam comes there. A full beam does not come there either, as the build sheet says.
10. **"Looks empty" can be wrong.** The game picks nothing if the plant stands more than 15 yards above or below you, or if something is in the way. The place is then left out for 10 minutes.
11. These 10 minutes are forgotten at `/reload` and at a logout.
12. **What is left out is not one place but all within 10 yards of it,** because two kinds of herbs can grow in turns at one spot. A vein beside an empty herb is then left out too, but the full beam still finds it.
13. **The hollow beam stays with its place although another one is nearer by now,** until it is gathered, empty or more than 200 yards away.
14. **The first click on a quest in the tracker is taken back while the hollow beam leads,** because the beam takes the marker again. The clicked quest is the one that comes back later. A second one within 10 seconds counts, and the beam waits. Only the page says so, with the note about another addon.
15. If the player tracks something else than a quest, such as a point on the map, the hollow beam waits, and the note says "Waiting until you remove your map pin."
16. If the player removes our pin from the map, the beam leaves this place out for 10 minutes and goes on to the next.
17. **The full beam also stands on herbs and veins that your skill is too low for.** Nothing says so.
18. **The full beam goes at once and does not fade,** because it hangs on a frame that the game takes away.
19. If another addon changes one of the borrowed settings, its value stays, and the full beam may stop. Only for the Interact Key itself the page has a note.
20. With another addon for the same purpose, such as Lueur or NodeGlint, both draw.
21. A character without Herbalism and Mining borrows nothing: the Interact Key is then as the player has it, although the switch is on for the account. With the game's interface for gamepads nothing is borrowed either. Whether the full beam comes there by itself is not known.
22. If the language of the game is changed, remembered places keep their old names until they are gathered again.

**The highlight for expensive finds**

23. **It cannot show more than the one object the game picks,** as said above.
24. **Only four kinds of nodes have it:** Black Lotus, Rich Thorium Vein, Ooze Covered Rich Thorium Vein and Heavy Thorium Vein. The last one is new in this version of the game and gives Fel Crystals, which have the part of the Arcane Crystal in new recipes. That those are expensive is our conclusion.
25. **Small Thorium Veins do not have it.** On Forever they give no Arcane Crystals, by two public collections that agree. In other versions of the game they do, so a player may miss them here.
26. **Eight other herbs can hold a Black Lotus too since 17 December, in 1 to 3 of 100, and do not have it:** Gromsblood, Golden Sansam, Dreamfoil, Mountain Silversage, Plaguebloom, Icecap, Demonsage and Marefoil. With them almost every herb of a high level would stand out, and the highlight would say nothing. The last two also give Death Lotus, a part of flasks, in 8 of 100, by the wiki only with an enchantment on the gloves. Nothing tells the player.
27. **It says "can give", not "gives".** A Rich Thorium Vein gave an Arcane Crystal in about 3 of 100 loots.
28. **Prices play no part,** also not with TradeSkillMaster. The list is the same for everybody. What becomes expensive later, or a node that the game adds, comes with a new version of the addon.
29. **From far only places count where you have gathered such a node yourself.** The hollow beam never leads to a Black Lotus that you have never picked.
30. **An expensive place goes before a nearer ordinary one only up to 100 yards, and only if it is at most twice as far.** When it was found empty, it has no such right for an hour, because a Black Lotus has many possible places and is rarely there. It also never pulls the beam away from a place that it already leads to. So one that is 110 yards away can be missed for a Peacebloom. The tooltip of the switch only says that such a place "may go first".
31. **"Valuable" has one meaning in this project, and this is not it.** The idea `signal-valuable-loot` means a line of loot that is worth more than an amount the player has set. It is not built, and it judges things that are looted and have a price. A node has neither. So this list is called "rare finds" in code and docs. If that idea is built, nothing here has to change.
32. **Only one line in the preview on the page explains the rays.** Whoever does not open the page sees them without a word.
33. **The page does not list the four kinds.** So nobody is told that Small Thorium Veins and the eight other herbs are left out.
34. **The rays open at most once a minute, for both beams together.** Those of a second rare node within that minute are there at once, without the movement that catches the eye. The same after a fight, and when the full beam takes over from a hollow one with rays.
35. **A node whose number the game hides or does not tell looks ordinary,** also a Black Lotus. Nothing says so.
36. There is no sound for a rare find.

**How it works**

37. The kind of a node is read from the picture of the cursor that the game has for it. Should that fail, the numbers of nodes that were gathered before tell it. Then the first of each kind has no full beam, and nothing says so.
38. The page has no way of its own from the page Baggregate, only the list of the game's options. That page has room for one more row, and this one does not take it.
39. Both switches count for the account, like the places.
40. The pictures are drawn by a script in Lua, because LuaJIT is the one tool that is on both computers.
41. The Interact range is set to 20.25 and not to 20, so that the addon knows its own value again after a crash.

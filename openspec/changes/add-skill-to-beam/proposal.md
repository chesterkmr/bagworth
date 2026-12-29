## Why

The light beam says that a herb or vein is there, but not whether the character can gather it, and not where it is if the player doesn't see it. The owner on 2026-12-29, after trying the beam in the game: "show required skill needed to collect and show current skill, so its like augmented reality kinda", "optional arrow that points you to ore/herb when reaching beam area, just in case", "users should be able to customize beam color", and "can gathermate data be involved optionally, if addon instaleld for example ?"

## What Changes

- **A second line at the beam:** "Mining 43, needs 1", with a small arrow up while the node can still give a point. If the skill is too low, "Needs Mining 65, you have 38", with gray light and a lock in the sign.
- **The color of the beam:** gold as before, four others, or one of the player's own from the game's palette.
- **An arrow to the beam,** a switch of its own, off at first. Beside the character it points toward a place where this herb or vein was gathered before, or says "Behind you". If the node is beside the screen, a sign stays at the edge.
- **Places of the addon GatherMate2,** if the player has it: the arrow knows them on the first visit, and on the radar they get smaller, fainter rings. No switch, nothing copied, nothing saved.
- **The beam itself never depends on any of this.** Whatever of it the game answers in another way than expected is left out, and the beam stays as it is today.

Each of the first six groups of [tasks.md](tasks.md) leaves the addon working and could go out alone.

Not part of this change:
- An arrow that always knows where the node is, or a line from the character to it. The game does not let addons ask for the place of a beam.
- Names, distances or the needed skill on the radar. The game hides what its dots are.
- Places from GatherMate2 for the list of the player's own places, a ready-made list of places, and a switch for GatherMate2.
- A color for each kind of node, for rare finds or for the radar.
- Teaching the addon the skill of the 45 second versions of herbs. No collection has a number for them.

**The design:** [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md). The owner has seen pictures of all but the rings from GatherMate2. What is known of this client is in [research.md](research.md).

**Builds on** `mark-gathering-nodes`, which is out since v0.0.19-alpha. Of that, the owner has seen the beam in the game, but not the radar.

## Capabilities

### New Capabilities

- `beam-skill`: the line with the needed and the own skill, and how a node looks that is too hard
- `beam-color`: which colors the beam can have, and what takes them
- `beam-arrow`: when the arrow and the sign at the edge are there, and where the arrow points
- `gathermate-places`: what the places of GatherMate2 are used for, and what never happens with them

### Modified Capabilities

- `gathering-beams`: the light of the beam can be gray with a lock, and the beam stays whatever its additions do
- `gathering-radar`: rings from GatherMate2 beside the own ones
- `options-page`: two more rows on the page Gathering, the note about GatherMate2, and what Defaults resets

## Order of archiving

The order in the proposal of `mark-gathering-nodes` stays, and **this change comes after it, as the twenty-third and last.** It replaces five of its requirements in their newest wording: "Full beam on the herb or vein right by the player" of `gathering-beams`, "Rings where the player gathered before" of `gathering-radar`, and all three of `options-page`: "The page Gathering", "Notes beside the switches" and "Defaults of the page Gathering".

**Older checks, if they are done with a version that holds this change.** None becomes void. In 12.5 of `mark-gathering-nodes` the beam also has the second line. In its 12.8 the note beside "Radar" goes on with GatherMate2, if that runs. Its number 29 of the assumptions, that nothing says when the skill is too low, is answered.

## Impact

- New: `BeamRules.lua`, `Arrow.lua`, `GatherMate.lua`, `images/BeamArrow.tga`, and the tests `beam_rules_test.lua`, `arrow_test.lua` and `gathermate_test.lua`.
- Changed: `Gathering.lua`, `Nodes.lua`, `Beams.lua`, `NearBeam.lua`, `Radar.lua`, `RadarRules.lua`, `Options.lua`, `tools/draw_beams.lua`, `Baggregate.toc`, `.luacheckrc`, `tests/world.lua` and the tests of the files named.
- Saved for the account: `beamColor`, `ownBeamColor` and `beamArrow`. Each is missing until the player chooses something else than at first. Nothing else is saved.
- New files and a picture need a restart of the game. `/reload` is not enough after this update.
- CLAUDE.md, the skills, `CREDITS.md` and `openspec/open-points.md`. README.md and CHANGELOG.md are the writer's.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later.

**What the player loses or is not told**

1. **The arrow points to where you stood last time, not to the herb itself.** Close to it, it can be off by about a quarter of a right angle. And if another plant of the same kind has grown nearby, where nobody has gathered yet, it points the wrong way. Nothing says so.
2. **The arrow goes by where your character looks, not by the camera.** With the camera turned to the side it seems to point wrong. "Behind you" goes by the camera. Nothing says so.
3. **At most plants the arrow has nothing to say:** where no place is known, where two places of the same kind lie within 20 yards, and nearer than 8 yards. It goes after ten seconds. Only the tooltip of the switch tells of the last two.
4. **"Behind you" and the sign at the edge may never come.** Whether the game tells of a herb that it is behind the camera, and whether it keeps a sign of ours inside the screen, nobody has tried. If not, they are simply missing, and nothing says so. The look in the game decides whether they stay in the addon.
5. **45 herbs have no skill line,** very likely those that a Tauren grows with Cultivation. Only their name is there, in the chosen color. If the game refuses one of them with a number, the line has that number until the next login. The rare case of a wrong one: two plants of the same name side by side, and the player clicks the other one.
6. **The needed skills come from public collections, not from the game.** Only that of Mageroyal was seen in the game. Hyjal Silphium and Large Chunk of Amber have one source each. If a number is wrong, the beam can be gray at a herb that you could pick. Clicking it works all the same.
7. **A herb or vein that a later version of the game adds has no skill line,** until an update of the addon brings its number.
8. **The small arrow up says that a point is possible, not that it comes.** Orange, yellow and green mean what they mean in the profession window: likely, less likely, seldom. No text explains arrow or colors. If only a bonus makes the node possible, the arrow is orange, which is our conclusion.
9. **What is too hard gets no help:** no arrow, no "Behind you", no sign at the edge. The tooltip says so.
10. **In the game's palette a click anywhere outside of it means Cancel,** and the old color is back. So a color of your own has to be confirmed with "Okay". That is how the game made it, and nothing of ours says so.
11. **One color for everything:** herbs, ore and rare finds, for all characters. The radar stays as it is. A color that is too dark is made lighter, which the tooltip says.
12. **Places of GatherMate2 can be old or wrong.** It knows only what the player or its data pack has put in, and nothing tells the two apart. An empty ring of them says less than one of yours.
13. **Only the places of the zone you are in are there.** Just behind its border GatherMate2 has none for us. The tooltip says "in your zone".
14. **Kinds that you have hidden in the options of GatherMate2 get no ring and no arrow.** That is also the only way to turn its places off without turning GatherMate2 off. Nothing of ours says so.
15. **GatherMate2 does not know every herb and vein of this client,** such as Star Lotus or Cold Iron Deposit, and calls Sorrowmoss "Plaguebloom". For these there is no arrow from it.
16. **With 40 own places around you, no ring from GatherMate2 is left,** apart from one with a rare find that takes the turn of an own one beside it.
17. **What GatherMate2 has learned a moment ago can be missing for up to a minute.**
18. **After five errors of GatherMate2 it is not asked again until `/reload`.** The page then says that it can't be read. With only the arrow in use, nobody looks there.
19. That the sign with the lock means "too hard" is only in the tooltip of "Beam color" and in the line itself.

**How it works**

20. The own number is skill and bonus together, and that decides whether a node is too hard. The small arrow goes by the skill without the bonus, as other addons report it.
21. The arrow switch is off at first. The skill line has no switch and is there with the beam.
22. "Behind you" comes again each time the node gets behind the camera, and stays ten seconds each time. After the first click to gather it does not come again for this plant.
23. If a place is known and the plant is behind the camera, the arrow points toward the place and "Behind you" is left out.
24. A place with a rare find that GatherMate2 knows goes before an ordinary own one within 10 yards, as among own places.
25. "Rare find" at places of GatherMate2 goes by four of its own numbers for kinds, written down in the addon. Without them it would work in one language only. No place, no text and no code of it is in the addon.
26. The rows of the page are those of the sheet. "Radar" stands two rows lower than before.

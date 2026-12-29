# What the first look in the game changed

Written by `coder` on 2026-12-29, after the owner had tried v0.0.19-alpha. `planner` works "Kinds of nodes" and "The look of the beam" into the plan, `designer` brings the mockup up to date, and `writer` decides about the last part. Then this file goes. "Decision" is one in [design.md](design.md), "assumption" is one in [proposal.md](proposal.md). [build-sheet.md](build-sheet.md) is up to date already.

## Kinds of nodes, for `planner`

1. **Decision 2, "The kind comes from the picture of the cursor".** It can't be read. In front of a Copper Vein `SetUnitCursorTexture` returned true, and `GetTextureFileID()` and `GetAtlas()` of the texture were nil. The kind now comes from the number of the object, by a list in `Gathering.lua`, `ns.getNodeKind(number)`: 101 herbs and 52 veins, all of build 1.60.1. The rejected way "a list of all nodes by number" is the one that is built, because the list has the new nodes of this client too. What was gathered before stays as the second way, for nodes that a later version adds. `ns.getKindByCursor` and all calls about the cursor are gone.
2. **Assumption 31, "the first of each kind has no beam",** holds only for a herb or vein that a later version of the game adds. New: if the game hides the number of a node, it has no beam. At a Copper Vein name and number were plain.
3. **Decision 8, "a fixed list of four numbers", and `research.md`, "Nodes with something expensive in them":** now six. 657409 is a second Black Lotus of this client, and 176644 another Rich Thorium Vein. Both have rays too.
4. **Sources of the numbers:** 24 of the 153 are only in GatherLite. Its own part is under MIT, the whole of it goes out under GPL because of a navigation that it brings along. We take numbers and kinds only. 45 herbs, all new in this client, are only in AllTheThings.
5. **Task 12.5** has a line for the chat about the cursor. It is answered and can go. Tasks 2.1 and 4.3 name the cursor too.

## The look of the beam, for `planner`

6. **Decision 7, "on the plate's own level ..., so below the game's icon".** In the game the column covered that icon. Now the layers decide: the column is on `BORDER`, below the layer of the icon, and our sign on `OVERLAY`, above it. The sign is always there, and larger than the icon. `SoftTargetIconInteract` is no longer asked for.
7. **Decision 7, the place.** The lower edge of the plate is not the ground. It hangs about 10 to 15 units above a vein. The column goes on below it: 100 for ore, 50 for herbs. Sign, rays and name go by the upper edge of the plate, also in relation to the column, so how far they are above the ground depends on how high the plate is. That is not measured.
8. **Decision 20, the pictures.** `BeamRing` is gone. The rays have a picture of their own, `BeamRay`, which is the old `Beam`. So those on the radar look as before.
9. **`gathering-beams`, "Nodes with a rare find stand out":** the rays are around our sign and not around the game's icon, and there is no ring. "Right by the player": the beam rises from the foot of the plant or vein, in place of "at the height of the plant".
10. **Task 12.5** says "behind the game's icon". New to look at: one sign and not two, the foot of the beam at the ground, at a herb and at a vein, and the name above the sign.

## The mockup, for `designer`

11. `mockup.html` still has the old beam everywhere: `fullBeam`, `RISING`, `NEAR_RAY`, `SIDES`, the label below the foot, the ring on the ground, and the preview of the page with ring and cursor.
12. On the page the small beam is that of a vein, so its sign has the pick. The brief had no word on that.

## README.md and CHANGELOG.md, for `writer`

13. The beam now has a round sign with a leaf or a pick, and the name is above it. The ring on the ground is gone, and the beam reaches from the foot of the herb or vein upward.
14. In v0.0.19-alpha the beam came only at a kind of herb or vein that the player had gathered since the update. Now every herb and vein has it from the first time on.

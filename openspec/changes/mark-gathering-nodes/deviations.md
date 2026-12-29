# What the first look in the game changed

Written by `coder` on 2026-12-29, after the owner had tried v0.0.19-alpha. `planner` works "Kinds of nodes" into the plan, `designer` brings the mockup up to date, and `writer` decides about the last part. Then this file goes. "Decision" is one in [design.md](design.md), "assumption" is one in [proposal.md](proposal.md). [build-sheet.md](build-sheet.md) is up to date already.

## Kinds of nodes, for `planner`

1. **Decision 2, "The kind comes from the picture of the cursor".** It can't be read. In front of a Copper Vein `SetUnitCursorTexture` returned true, and `GetTextureFileID()` and `GetAtlas()` of the texture were nil. The kind now comes from the number of the object, by a list in `Gathering.lua`, `ns.getNodeKind(number)`: 101 herbs and 52 veins, all of build 1.60.1. The rejected way "a list of all nodes by number" is the one that is built, because the list has the new nodes of this client too. What was gathered before stays as the second way, for nodes that a later version adds. `ns.getKindByCursor` and all calls about the cursor are gone.
2. **Assumption 31, "the first of each kind has no beam",** holds only for a herb or vein that a later version of the game adds. New: if the game hides the number of a node, it has no beam. At a Copper Vein name and number were plain.
3. **Decision 8, "a fixed list of four numbers", and `research.md`, "Nodes with something expensive in them":** now six. 657409 is a second Black Lotus of this client, and 176644 another Rich Thorium Vein. Both have rays too.
4. **Sources of the numbers:** 24 of the 153 are only in GatherLite. Its own part is under MIT, the whole of it goes out under GPL because of a navigation that it brings along. We take numbers and kinds only. 45 herbs, all new in this client, are only in AllTheThings.
5. **Task 12.5** has a line for the chat about the cursor. It is answered and can go. Tasks 2.1 and 4.3 name the cursor too.

## README.md and CHANGELOG.md, for `writer`

6. In v0.0.19-alpha the beam came only at a kind of herb or vein that the player had gathered since the update. Now every herb and vein has it from the first time on.

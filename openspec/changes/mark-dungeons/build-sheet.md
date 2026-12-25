# Build sheet: dungeon or open zone, in both histories

One direction, for the change after `keep-xp-history`. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. **Everything not named here stays as in the build sheets of [the gold history](../keep-session-history/build-sheet.md) and [the XP history](../keep-xp-history/build-sheet.md).** Paths are below `Interface/AddOns/`, branch `forever`, read on 2026-12-25. GS = `GlobalStrings/enUS.lua` of the dump. Nothing here was run in game. The mockup was looked at rendered on 2026-12-25 in the app's browser pane, but not in the game. The signs were looked at: decoded from the art files of build 1.60.1.71619 (5151356, and 6126723 with twice the pixels). Widths were calculated with that build's font files, Friz Quadrata and Arial Narrow.

## What a session and an entry know
| Term | Meaning |
|---|---|
| Place | A name and a kind: open zone, dungeon, raid or battleground. Inside, the name comes from the instance and not from the zone text, because the two can differ. Same name and kind = one place, however often the player goes in. Never tell places apart by a map number |
| Time in a place | Counted seconds only, by the clock of the session. A pause adds nothing |
| **The place that names the session** | The one with the most time. Equal: the one entered first. Not the place of Start any more. The day stays that of Start |
| **Listed places** | The one that names the session, always. Then the next longest with 60 seconds or more, three in all |
| Other places | The time of all that are not listed, together. Time without a name (loading screen) counts here. If there is no name at all: `UNKNOWN`, as today |
| Kind | Goes by the kind the client gives, never by group size. Any other kind counts as open zone: no sign, no word |

## The name of a place: one part, used in the rows and at the top
From left to right, all on the middle of the zone line. The part starts at 0 like the facts and the bar, so the left edge of the list stays straight.
| Part | When | Made of | Size |
|---|---|---|---|
| **Sign** | The session is named after a dungeon, a raid or a battleground | Texture, atlas below, own colors, no tint | 18 by 18, the art's own size, grows with the text (36 at 200%). The art has a dark rim of 1 to 2, so what one sees is as high as the line, 14. The rim reaches 2 over the line on each side, at 200% 4, and there it lies under the text of the facts line |
| Gap | With the sign | | 3, grows with the text |
| Name | Always | `BaggregateFontNormal`, gold, as today | |
| **Plus and second sign** | The session is named after an **open zone**, and one of its listed places is a dungeon, raid or battleground | A space and "+" at the end of the name, same font and color. Then gap 3 and the sign of the longest such place | 11 + 3 + 18 |

| Kind | Atlas | Looks like | Word in the tooltip |
|---|---|---|---|
| Dungeon (`party`) | `questlog-questtypeicon-dungeon` | Blue swirl | `MAP_LEGEND_DUNGEON` "Dungeon" (GS:14175) |
| Raid (`raid`) | `questlog-questtypeicon-raid` | The same swirl in green | `MAP_LEGEND_RAID` "Raid" (GS:14196) |
| Battleground (`pvp`) | `questlog-questtypeicon-pvp` | Crossed swords | `BATTLEGROUND` "Battleground" (GS:1570) |
| Open zone (`none`) | None | | None |

- **Source:** `Blizzard_FrameXMLBase/Constants.lua:525, 531, 528`, 18 by 18 in `Dump/AtlasInfo.lua:20413, 20424, 20421`. Forever's world map marks the entrances with the same two swirls (`Blizzard_UIPanels_Game/Mainline/MapLegendFrameData.lua:26-27`), but with a wide glow, so at the same size the swirl itself is half as large. Forever's quest log shows no signs, only the word in brackets (`Blizzard_FrameXMLUtil/Camelot/QuestUtilsOverrides.lua:3-35`). The tooltip follows that.
- **Dungeon and raid differ only by color.** That is the game's own way. Name and word tell them apart. Open zone and the rest differ by shape.

## Size of the window
| What | Value |
|---|---|
| Height, height of a row | As today: 372 and 50, at 200% 538 and 74 |
| Width | In R (width of a row's content), "zone" becomes the whole part above: sign and gaps included, for the rows and for the best session. Over all entries, as today |
| What the sign costs | **At most 21, the plus with its sign at most 32** (42 and 64 at 200%), and only if that row is the widest. In normal lists nothing: of the 256 the whole zone line needs 170 in the XP history of the mockup and 197 in the gold history |
| Worst names | English "Excavation Site: Wetlands" at 1,234 gold: R 260 instead of 256. Spanish (Mexico) "Sitio de Excavación: Los Humedales" at 74 gold: 301 instead of 280. Portuguese "Contraforte de Eira dos Montes" with plus and sign at 1,234 gold: 301 instead of 270 |

## States
| State | Changes |
|---|---|
| Best session on top | The same part as in its row, sign or plus included, centred as a whole |
| Not compared (XP) | The whole part stands 7 lower with its line |
| Incomplete (gold) | Yellow sign and word stay in the facts line. Both signs can be in one row |
| Saved before the update | No sign, no plus, no places in the tooltip, name as saved. Also when it is the name of a dungeon. Nothing says so |
| **Running or paused during the update** | The same as saved before, to its end: named after the place of Start. It never gets a list of places, because half a list would name the wrong place |
| Nothing saved, nothing to compare, pointed at, X, new entry, deleted | As today. The flash and the light strip lie over the whole row |
| Question before deleting | Names the same place as the row. Name only: no sign, no plus |
| Colorblind mode, new Text Size | As today. Rows are reused: set or hide both signs at every drawing |

## Tooltip of a row
`GameTooltip`, `ANCHOR_RIGHT` of the row, as today. Blocks in this order, a blank line between two of them:
| Block | When | Lines |
|---|---|---|
| **1. Places** | Two or more places are listed, or the only one has a sign | One for each listed place, longest first: name left in gold, time right in white (`ns.addAmount`, `ns.formatMinutes` with full minutes). With a sign, the left text is sign, space, name, space, word in brackets: **"Wailing Caverns (Dungeon)"**. Then "Other places" (ours) with its time, if that is 60 seconds or more |
| 2. Amounts | XP only, always | As planned: Total, Kills, Quests, Other |
| 3. Notes | As today | "Not compared: ..." or "Incomplete: some loot was not counted.", white, with `ns.addNotes` |

- **A gold row has a tooltip** if it has block 1 or is incomplete. Only incomplete: exactly as today. One open zone and complete: none, as today.
- Sign in the text: 16 by 16, so that the lines stay close, `CreateAtlasMarkup(atlas, 16, 16)` (`Blizzard_SharedXMLBase/TextureUtil.lua:289`), used like this in `Blizzard_FrameXMLUtil/Mainline/QuestUtils.lua:505`. Brackets: `PARENS_TEMPLATE` (GS:16002), which has the wide ones in Chinese.
- No runs, no order of the visits, no percent. The minutes can add up to a little less than the length, because each is rounded down.

## Motion and sound
None of its own.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Signs clear at 100% and 200%, both swirls easy to tell apart | `/run for i,n in ipairs{"dungeon","raid","pvp"}do local t=UIParent:CreateTexture()t:SetAtlas("questlog-questtypeicon-"..n)t:SetSize(18,18)t:SetPoint("CENTER",i*24,0)end`, gone after `/reload` | `Dungeon`, `Raid`, `BattleMaster` of the map at 20 |
| Name and kind right on entering, after `/reload` inside, as a ghost, after leaving | Start outside, go in, die, come back, leave, Reset, read the tooltip | Read the place again one second after each loading screen |
| Battleground: name and kind can be read | A session with one battle | Counts as open zone under the zone's name |
| Sign in the tooltip on the middle of the text, long names in one line | Point at a dungeon | Move it with the fifth value of `CreateAtlasMarkup`. Lines: pass false for `wrap` |

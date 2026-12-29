# Build sheet: skill, color and an arrow for the light beam, and the places of GatherMate2

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes of beam, sign, rays and arrow are for a screen 768 high: **multiply them with `UIParent:GetHeight() / 768`.** Texts, strips and the small arrow in the line are UI units and grow with the Text Size. Paths below `Interface/AddOns/`, build 1.60.1 (71619). AI = `AtlasInfo.lua` of the dump, GM = GatherMate2, `master` of 2026-12-12. "As built" = as in `Beams.lua`, `Radar.lua`, `Options.lua` of v0.0.20-alpha. **Nothing here was run in the game,** and the mockup was not seen in a browser. Its pictures were drawn from its own code and looked at.

## The skill line, below the name
| Case | Line | Light |
|---|---|---|
| Can be gathered, a point is possible | "Mining 43, needs 1" and a small arrow up | In the chosen color |
| Can be gathered, no more points, or skill at its present maximum | "Mining 150, needs 1" | the same |
| **Too hard** | **"Needs Mining 65, you have 38"** | **Gray, with a lock in the sign** |
| Needed skill not known, and the 45 second versions of herbs (`research.md`) | None, the name alone | In the chosen color |

- The word is "Herbalism" or "Mining", the name of the skill from the client. Never "38 / 65": the game writes skill and maximum that way. Never red.
- **Own number:** `rank` plus `modifier` of `C_SkillInfo.GetSkillLineInfoByID(182` or `186)`. The same sum decides whether it can be gathered. **The small arrow goes by `rank` alone:** orange (1, .5, .25) from the needed skill on, yellow (1, 1, 0) from 25 above, green (.25, .75, .25) from 65 above for herbs and 50 for ore, none from 100 above, and none if `rank` is `maxRank`.
- **Strip:** one for both lines, black .68, ends of 18, as wide as the longer line, 34 high, with the name alone 18 as built. Lower edge as built, 6 above the gold of the sign, so it grows upward. Longest line 235 wide with its ends, 470 at 200%. Name `BaggregateFontNormal`, base line 13 below the upper edge. Skill `BaggregateFontHighlight`, base line 29. Both centered.
- **Small arrow:** 10 by 10, 5 after the text, centered together with it. Upper half of `Interface\Minimap\Minimap-PositionArrows` (16 by 32, seen by NodeRadar in the game; AI:17814), tinted.
- **Too hard:** column black .3 and gray (.7, .7, .7) .7, without the white layer. Ring of the sign in the same gray, `communities-icon-lock` (AI:12293) 13 by 16 in place of the picture. Rays of a rare find stay: black .3, gray .85, no white.
- **While it is there:** at `SKILL_LINES_CHANGED` the line changes at once. If it can be gathered now, the light takes its color and grows once more, .3 s. If the game refuses it with "Requires Herbalism 50" (`UI_ERROR_MESSAGE`, 291), the number is remembered for this node, and the light turns gray at once.

## The color of the beam
| Square | Color | Square | Color |
|---|---|---|---|
| "Gold", at first | 1, .82, 0, as built | "Violet" | .78, .61, 1 (#c79bff) |
| "Sky blue" | .31, .82, 1 (#4fd0ff) | "Pink" | 1, .54, .85 (#ff8ad8) |
| "Green" | .36, 1, .36 (#5cff5c) | "Your own color" | From the game's palette |

- **Takes it:** the colored layer of the column, the ring of the sign, the middle layer of the rays, the arrow, both samples in the preview. **Keeps its own:** white middle, black edge, the name, the small arrow, everything on the radar, gray with the lock. One color for all characters, herbs, ore and rare finds.
- **Palette:** `ColorPickerFrame:SetupColorPickerAndShow` (`Blizzard_ColorPickerFrame/Mainline/ColorPickerFrame.lua:158`), without opacity. A color counts at once, Cancel brings the old one back.
- **Too dark:** brightness l = .21 r + .72 g + .07 b. Below .45, mix in white by (.45 - l) / (1 - l). The square shows the result. **Close to gray** (largest minus smallest part below .2): allowed, with a note.

## The arrow to the beam: one switch, off at first
| | When | What |
|---|---|---|
| 1 | **Known place** 15 to 8 yards away: exactly one spot of this herb or vein within 20 yards, from own gathering or GM. Two within 10 yards of each other are one spot, and the own one counts | Arrow beside the character, points toward it, also while the beam is in view |
| 2 | Else, if the node is **behind the camera**: `C_NamePlateManager.IsNamePlateUnitBehindCamera`, `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED` | The same arrow straight down, "Behind you" below it |
| Always | The node is **off the screen** | The sign of the beam stays at the edge: its own frame on the plate, `SetClampedToScreen(true)`, `SetClampRectInsets(-10, 10, 10, -10)`, only while the switch is on. No name, no arrow. Hidden while the node is behind the camera |

- **Never for a node that is too hard.** No sound, no mouse. Nothing may be anchored to the plate and to something else at once (`research.md`).
- **New image `BeamArrow`,** 64 by 64, by `tools/draw_beams.lua`: a white head with a black edge that points up, notched below. Drawn 32 by 32, the head 29 by 24 with its edge, tinted. Middle on a circle of 100 around the point 40 below the middle of `UIParent`, turned with `SetRotation` in each frame from `UnitPosition` and `GetPlayerFacing`.
- **"Behind you":** `BaggregateFontHighlight` on a strip, black .68, 18 high, ends of 18, upper edge 22 below the middle of the arrow. Grows downward.
- **Comes** with the beam, and again when the node gets behind the camera: fades in .2 s, `OUT`. **Goes** after 10 seconds, at the start of gathering, in a fight, with the beam, the pointing one below 8 yards: fades out .2 s. The sign at the edge has no such limit.

## GatherMate2: by itself if it runs, no switch
- **Only asked, never copied or saved:** global `GatherMate2`, `GetNodesForZone(zone, kind)` with "Herb Gathering", "Mining", "Fishing", `DecodeLoc`, `GetNameForNode`, then `C_Map.GetWorldPosFromMapPos`. For the zone of the character, anew when that changes. An error or a missing function: own places go on, and the note says it.
- **Same herb or vein** for the arrow: by the name, as GM has it in the client's language. It counts versions as one ("Wilted Peacebloom" as Peacebloom), so do that too.
- **Rings on the radar:** own places first, as built, then those of GM, the nearest first, until there are 40. None within 10 yards of an own one. **Their ring is smaller and fainter: the same parts at .75 of the size and .7 of the strength.** Rays for the four rare finds. Distance 15 to 180 yards, tracked kind only, as built. The dots of the game stay as they are.

## The page Gathering
| Row, upper edge y | Made of |
|---|---|
| "Herbs and ore nearby", 275 | As built |
| **"Beam color", 310** | Child of it: `GameFontNormalSmall` at x 62. Six squares 20 by 20 with a black edge of 2, 28 apart, the first at x 252, y 313, click area 28 by 26. Chosen: white edge. Pointed at: edge .79, .73, .56, and a tooltip with its name. The last one near black with a white plus until a color is picked, then in that color with a dark plus. Note at x 428: "Close to the gray of what is too hard." |
| **"Arrow to the beam", 345** | Child of it, a box |
| "Radar", from 310 to **380** | As built. The page ends at 406 |

While the first box is off, both children are gray without a note and keep their choice. **Tooltips, letter for letter, in the script of the mockup:** `COLOR_TIP`, `ARROW_TIP`, `RADAR_TIP` (new: "If you have the addon GatherMate2, the places it knows in your zone get smaller rings."). `NEAR_TIP` stays.
| Note beside "Radar", in place of the count that is there today. The notes before it stay | Text |
|---|---|
| Without GM | "41 places remembered.", "1 place remembered.", "No places yet. They come when you gather.", as built |
| With GM: own part, then its part | "41 places remembered." or "1 place remembered." or **"No places of your own yet."**, then **"GatherMate2 has 96 in this zone."**, **"GatherMate2 has none in this zone."** or **"GatherMate2 can't be read."** Herbs, ore and fish together |

**Preview:** "There now, where you gathered before" becomes **"There now, at a known place"**, "There now, at a place new to you" becomes **"There now, at a new place"**. **Defaults:** "Reset the settings on this page?", empty line, **"Beam, arrow and radar are turned off, and the beam is gold again. Your own color is forgotten. Your places are kept."**

## To look at in the game
| What | If it fails |
|---|---|
| Sign at the edge: turn until the herb is beside the screen | Drop it, and the sentence "If it's beside the screen, the sign of the beam stays at the edge." |
| "Behind you": turn your back on a herb | Drop 2 of the arrow and its sentence in `ARROW_TIP` |
| Circle of the arrow around the character, at several zooms | Another middle than 40 below |
| Line and strip at 200%, gray and lock on snow, second versions of herbs without skill, a bonus | Name what is wrong |
| With GM: arrow on the first visit, number of rings, dots in its rings, its count | Fewer than 40 |

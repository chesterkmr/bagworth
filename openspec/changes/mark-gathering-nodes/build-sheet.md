# Build sheet: a radar for herbs, ore and fish, and a beam up close

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units for a screen 768 high: **multiply every size with `UIParent:GetHeight() / 768`,** only the texts not. Paths below `Interface/AddOns/`, build 1.60.1 (71619). MM = `Blizzard_Minimap/Mainline/Minimap`, NP = `Blizzard_NamePlates/Blizzard_NamePlates`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. "As the page" = as in the build sheets of `add-options-page` and `add-highlight-row`. **Nothing here was run in the game,** and this version of the mockup has not been seen in a browser. Its pictures were drawn from its own code and looked at.

## Direction
**The hollow beam is dropped** (`research.md`, "The hollow beam is dropped"). In its place comes a **radar**: the game's own minimap, large around the character, without its ground, turning with the player. **Gold means "there now":** the game's dots on the radar, and the full beam up close, which stays as built. Below the dots lie our **rings** at the places where the player gathered before. A dot shines in the dark hole of a ring: there now. An empty ring: nothing now. A dot without a ring: there now, and new to the player.
| Rejected | Why |
|---|---|
| A sign for herb or ore in every ring | A dot beside the leaf reads badly. One kind is tracked at a time, so one sign for all is enough |
| Black, closed holes, or gold rings | Empty rings were the loudest thing on the screen. Gold is for what is there |
| The radar at the side, or only while a key is held | Eyes leave the way. The owner wants to see nodes while playing, without a hand for it |
| Names, distances at each dot, lines for north, settings for size and place | An addon can't read the dots. The rest is left out until somebody misses it |

## When it is open
**One switch, `radar`, off at first.** The box on the page, the key, `/baggregate radar` and the button in the corner all turn the same one. While it is on, the radar opens and closes by itself:
| Moment | Radar |
|---|---|
| Find Herbs (2383, 8387), Find Minerals (2580, 8388) or Find Fish (43308) is `active` in `C_Minimap.GetTrackingInfo`, outside, no fight | Open, also on a flight |
| None of them | Closed. It opens as soon as one is on |
| A fight | Closed at `PLAYER_REGEN_DISABLED`, open again **2 seconds** after its end, so that it doesn't flicker between two enemies |
| Resting, dungeon, raid, battleground, dead or a ghost, Edit Mode, the interface for gamepads | Closed |
| The map is not in its usual place when we want it, or somebody moves it while we have it | Closed, and we give back only what is still ours. We try again when it is back in its place |

## Parts of the radar, from below to above
Middle of all: that of `UIParent`. Yard = 280 / `C_Minimap.GetViewRadius()`: **1.2 units outside (233 yards), 1.87 in caves (150).** Asked anew at `MINIMAP_UPDATE_ZOOM`. Our parts are on `BACKGROUND`, at the lowest level, so below the nameplates with the full beam. The map is on `LOW` (MM`.xml:3`), so its dots lie over both. **Nothing takes the mouse,** neither ours nor the map, its `ZoomHitArea` and its visible children.
| Part | Made of | Size, place |
|---|---|---|
| Two dotted lines, for 100 and 200 yards | `ns.createCircle`, two for each dot: black 4.4 at .45, white 2.4 at .8 | 28 and 56 dots. In caves only the first one. They don't turn |
| "100", "200" | `BaggregateFontHighlightSmall`, white | Middle .74 of the line to the right and below |
| Rays of a rare find | `BeamRay`, two times: black .5 and 1.6 as wide, **white** .95. White, because gold means now | 8 rays, every 45 degrees, 24 long, 10 wide, foot 12 from the middle of the ring |
| Ring | **New image `RadarRing`** in its own colors, no tint: inside black .55, line of 2 in gray .8 at 13 from the middle, black edge of 5 at .7 below that line | Image 32 by 32 |
| Sign of what is tracked | The sign of the beam: black 24.4, gold 22, near black 18.8, picture 14. `Mobile-Herbalism`, `Mobile-Mining`, `Mobile-Fishing` (AI:10675, 10683, 10674) | 258 above the middle, always |
| Map | `Minimap`: `ClearAllPoints`, `SetPoint`, `SetSize(560, 560)`, never `SetScale`. `SetAlpha(0)`, exactly 0. Zoom 0, one step away and back. `SetIconScale(1.5)`, afterwards 1 | 560, worked out in its own scale. Mask untouched |
| Dots, small arrows for above and below, the player's arrow | The game's | A dot is 12, on the minimap 8 |

**Rings:** places of the tracked kind, from 15 to 180 yards, the 40 nearest, chosen once a second. Within 10 yards of each other only one is drawn, the rare one first. Places and turn follow in every frame, from `UnitPosition` and `GetPlayerFacing`. Rays by `ns.hasRareFind`.
**In the corner:** `UIPanelButtonTemplate`, 110 by 22, on `UIParent`, middle on that of `MinimapCluster.MinimapContainer`, only while the radar is open.

## The full beam
New after the first look in the game on 2026-12-29: v0.0.19-alpha had a ring, which floated over the vein, and its column covered the game's icon.
| Part | Made of | Size, place |
|---|---|---|
| Column | `Beam`, three times: black .55, gold .95, white .95. From top to bottom 0, .55 at 28%, 1 at 50%, .85 at 62%, .5 at 70%, .32 at 83%, .13 at 91%, 0 at the foot. Layer `BORDER`, below the game's icon | 43, 24, 10 wide. From the `BOTTOM` of the nameplate 190 up, and down to the foot of the node: 100 for ore, 50 for herbs. So 290 and 240 high, with the same picture |
| Sign, always | Over the game's icon (NP`.lua:187-211`), on `OVERLAY`: black edge .75, gold, near black disc, picture `Mobile-Herbalism` or `Mobile-Mining`. No ring on the ground: the plate does not tell where that is | 33.3, 30, 25.6, 19. Middle 4 above the `TOP` of the nameplate |
| Rays | `BeamRay` turned: black .6 and 1.8 as wide, gold .95, white .95 and .42 as wide | 0, 180, 225, 315 degrees, 46 long, 13 wide, from the middle of the sign |
| Name | `BaggregateFontNormal` on a strip, black .68, 18 high times the letters, ends of 18 | Lower edge 6 above the gold of the sign. A larger text grows upward |

**On the page,** left half of the preview: the column of a vein at .46, middle at x 62, from y 8.6 to its foot at y 142. The sign of ore with gold 20 (edge 22.2, disc 17.1, picture 12.7), middle at y 76. No name, and nothing moves.

**Own images,** 32 bit TGA, by `tools/draw_beams.lua`: `Beam` 64 by 256 for the column, `BeamRay` 64 by 256 for all rays, of the beam, of the radar and on the page, and `RadarRing` 64 by 64. `BeamRay` from top to foot: 0, .55 at 40%, 1 at 68%, .85 at 80%, .14 at the foot.

## Motion and sound
Our parts of the radar fade in .2 s, `OUT`, all but the button in the corner, which is there at once. The dots are there at once, and everything closes at once. The rays of rings don't open: only those of the beam do, .3 s, as built. Nothing pulses. The key, the command and the button in the corner make the sounds of a box, `IG_MAINMENU_OPTION_CHECKBOX_ON` and `_OFF`. What the radar does by itself is silent.

## Texts
| Where | Text |
|---|---|
| Button in the corner, its tooltip | "Close Radar". "Brings your minimap back. Your key, /baggregate radar or the page Gathering opens the radar again." |
| Keybindings, `Bindings.xml` | Heading "Baggregate", line "Open or close the radar", no key at first |
| Chat, only after the key or the command, if the radar can't open at once. The first that applies | "Baggregate: The radar had an error. Type /reload to try again.", "Baggregate: The radar needs Herbalism, Mining or Fishing.", "Baggregate: The radar doesn't work with the interface for gamepads.", "Baggregate: The radar opens after the fight.", "Baggregate: The radar opens outside of towns, dungeons and battlegrounds.", "Baggregate: Another addon keeps the minimap. Type /reload to try again.", "Baggregate: The radar waits. Another addon is using the minimap.", "Baggregate: The radar opens once Find Herbs, Find Minerals or Find Fish is on." Turned off while it was closed: "Baggregate: The radar is off." |

**The page.** The first switch has the tooltip `NEAR_TIP`, and one more note right after the gray one: "Doesn't work with the interface for gamepads." The head of the preview's left half is "The light beam". The heading "Light Beams" becomes **"Herbs, Ore and Fish"**. Second switch at y 310: **"Radar"**, tooltip letter for letter as `RADAR_TIP` in the script of the mockup.
| Note beside it, the first that applies |
|---|
| Gray: "Needs Herbalism, Mining or Fishing." |
| On or off: "Stopped after an error. Type /reload to try again.", then "Doesn't work with the interface for gamepads." |
| On: "Another addon keeps the minimap. Type /reload to try again.", then "Waiting. Another addon is using the minimap.", then "Waiting for Find Herbs, Find Minerals or Find Fish." |
| On or off: "No places yet. They come when you gather." or "41 places remembered.", and for a single one "1 place remembered." |

**Preview,** right half of the box: "On the radar" (gold 12) at x 384, middle at y 28. Below it three lines (white 10) at x 384, middles at 50, 75, 100, with their pictures at x 362, .72 of their size: ring with dot "There now, where you gathered before", ring "Nothing there now", dot "There now, at a place new to you". The dot is `ns.createCircle`, dark 13.2, yellow 12, brown 9.4, light yellow 7.6. **Defaults:** "Reset the settings on this page?", empty line, "The beam and the radar are turned off. Your places are kept." The key stays.

## What we borrow, and how it goes back
Points, size, alpha, zoom and mouse of the map, never its parent, and never `Hide`. Alpha and mouse of two parts of the game that hang on it, the coordinates `MinimapCluster.MinimapContainer.PlayerCoords` and the eye of the group finder `QueueStatusButton`: 0 and none while it is open. Then `rotateMinimap` ("1" while open) and the filter for areas of quests. All of it goes back when the radar closes and at `PLAYER_LOGOUT`. `rotateMinimap` and the filter are saved first, like the settings of the beam, so that a crash leaves nothing behind. **`MinimapCluster` is never touched,** and nothing at all in a fight.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Ground gone, dots there, large, in the middle | Turn it on with Find Herbs | Ground still there: `C_Minimap.SetDrawGroundTextures(false)`, as Blizzard does (`Blizzard_HybridMinimap.lua:44`) |
| Dots sit in their rings, also while running and turning | Gather, come back later | Larger rings, 40 instead of 32 |
| Clicks through the radar, no tooltips. Quests, town, group: what else comes | Right-click a herb behind a dot | Name what disturbs |
| Fight, cave, `/reload`, logout, crash | Each with the radar open | The minimap has to be in its corner every time |
| Fish with Find Fish. How far dots reach | At a school. Walk away from a dot | No dots: the radar leaves fish out. Rings end where dots end |

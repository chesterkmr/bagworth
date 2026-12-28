# Build sheet: light beams for herbs, ore and fishing pools

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units for a screen 768 high: **multiply every size of beam, ring, sign and ray with `UIParent:GetHeight() / 768`,** the texts not. Paths below `Interface/AddOns/`, build 1.60.1 (71619). NP = `Blizzard_NamePlates/Blizzard_NamePlates`, STF = `Blizzard_QuestNavigation/SuperTrackedFrame.lua`, SPEC = `Blizzard_Professions/Blizzard_ProfessionsSpecializations`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. "As the page" = as in the build sheets of `add-options-page` and `add-highlight-row`. **Nothing here was run in the game.** The mockup was seen in a browser, 1024 and 1480 wide, except the section "Rare finds" and the choices for it.

## Direction
**Full means "it is here", hollow means "it may be here".** Up to about 15 yards a full column stands on the plant, in a ring on the ground. From there to 200 yards a hollow one hangs from a sign, and its foot fades away, because nobody knows the height. The name says the same: "Peacebloom", and from far "Peacebloom?". One beam at a time. Look: **Column.** **Rays mean "it can give a rare find":** a star of light around the sign, or around the game's icon in the full beam. They change nothing else: column, ring and question mark stay as they are.
| Rejected | Why |
|---|---|
| Thread: a line of 3, dashed from far. Sparks | Gets lost between trunks and grass. Never stand still, and one author saw his as specks at 140 yards |
| A color for each kind | Green on grass has 1.8 to 1 where gold has 3.5. Picture and name tell the kinds apart |
| Another color for rare finds | Purple and orange are item qualities. On grass purple has 1.1 to 1, orange 2 |
| Rare finds with two rings, three columns, or only larger | From far a bigger sign, which one has to compare. Looks like three places. The size changes with the distance anyway |
| A setting for look, size, distance or kinds | None is needed to begin. Look and distance are constants, and the professions choose the kinds |

## Which beam, when
| Moment | In the world |
|---|---|
| The game picks a herb or vein, 15.3 to 15.7 yards [measured by others] | Full beam. The hollow one goes at once. On any other thing, such as a cactus or a mailbox, nothing of ours |
| Nearest known place 200 yards away or less, none picked | Hollow beam. It keeps its place until that is gathered, empty or too far away. A rare find can go first: decision 13 of `design.md` |
| Within 15 yards of the place for 1.5 seconds, nothing picked | First switch on: "Looks empty" for 3 seconds, then the next place. Off: the beam goes at 10 yards, without a word. This place and all within 10 yards of it are left out for 10 minutes, after gathering too |
| Fishing pool | Only with a fishing pole in hand, and then only pools. Hollow beam down to 20 yards, never a full one, never rays. **Known only if the player pointed at it with the mouse and then caught what is typical of pools** |
| Place off the screen (`C_Navigation.WasClampedToScreen()`) | No beam and no text: sign with arrow, see below |
| `C_Navigation.HasValidScreenPosition()` is false; dead, on a flight, in a dungeon, raid or battleground | Nothing. No position for 10 seconds after our pin was set: pin and quest go back, nothing is tried again until the next login or `/reload`, and the page says so |
| In a fight. Resting (`IsResting()`) | Both gone at once, back when it ends, pin and settings untouched. No hollow beam, pin and quest given back |
| The player's own map pin, or anything tracked that is no quest | No hollow beam until it is gone. Never replaced, never removed |

## Parts in the world
Strata `BACKGROUND`, below every window. **Nothing takes the mouse.** Gold = `NORMAL_FONT_COLOR`. All with `BLEND`: `ADD` is lost on snow and sky, and the dark layer keeps the gold visible there (3.5 to 3.9 to 1).
| Part | Made of | Size, place |
|---|---|---|
| Full column | Own image `Beam`, three times: black .55, gold .95, white .95. From top to bottom it has 0, .55 at 40%, 1 at 68%, .85 at 80%, .14 at the foot, so that the plant stays visible | 43, 24 and 10 wide, 150 high at any distance. Foot on the `BOTTOM` of the nameplate of the picked object |
| Ring | Own image `BeamRing`, in its own colors, drawn without a tint: gold line of 3, white of 1.2 in it, black edge of 6 at .5, gold .16 inside | 68 by 24 for the gold line, middle on the foot |
| The game's icon | NP`.lua:187-211`, NP`.xml:261`: cursor picture, 24 by 24, on from the start (`SoftTargetIconInteract` 1) | Stays. The beam lies behind it: child of the nameplate, below its `UnitFrame`, `SetIgnoreParentAlpha(true)`. Only if that setting is off, our sign of 22 stands there, 57 above the foot |
| Hollow column | Own image `BeamHollow`, twice: black .62 and 9 wider, gold with a quarter of white. From top to bottom 1, .85 at half, .35 at 82%, 0 at the foot. Two lines at the edges, .1 between them | High **8400 / (yards + 12), at least 48, at most 150:** 150 at 40 yards, 75 at 100, 48 at 200. Wide .16 of that, 10 to 22. Foot on the middle of `C_Navigation.GetFrame()` |
| Sign | `ns.createCircle` (`Signs.lua`): black 24.4 at .75, gold 22, near black 18.8. Picture 14: `Mobile-Herbalism`, `Mobile-Mining`, `Mobile-Fishing` (AI:10675, 10683, 10674) | Middle on the upper end of the hollow column. On the items gold rings do not occur, so it is no quality |
| Sign at the edge | The same sign, `Navigation-Tracked-Arrow` (AI:18243, 22 by 18), turned outward, middle 21 from that of the sign | On an oval of 500 by 200 around the middle of the screen, as Blizzard's own marker (STF:143-184, 301) |
| **One ray** | **No new image: `Beam` again,** three times: black .6 and 1.8 as wide, gold .95, white .95 and .42 as wide. Turned with `SetRotation`, as Blizzard does it with a slim picture (SPEC`.lua:799-812`, `.xml:221`) | Its foot lies in the middle of the star, its top points outward. For the angle a (0 right, 90 up) the middle of the picture is half a length from there in this direction, turned by a - 90 degrees |
| Rays, full beam | 4 rays: 0, 45, 135, 180 degrees. Below the column, and with it below the game's icon | 46 long, 13 wide. Middle 57 above the foot, also when our sign stands there |
| Rays, hollow beam | 5 rays: 0, 45, 90, 135, 180. Below column and sign | 34 long, 10 wide, at any distance. Middle on that of the sign |
| Rays, sign at the edge | 7 rays, every 45 degrees from the arrow on, none where the arrow is. Below the sign | As above. They turn with the arrow |
| Text | One line: name in `BaggregateFontNormal`, 8 on the yards in `BaggregateFontHighlight`. "Looks empty" white. Follows Text Size. Below it a strip, black .68, 18 high times the letters, that fades out over 18 on both sides (three textures, `SetGradient`) | Full: 20 below the foot. Hollow: 6 below it. Gold on the strip at least 5.8 to 1, white 8.4, on snow |

**Own images,** 32 bit TGA, drawn by a script of ours: `Beam` 64 by 256 and `BeamHollow` 64 by 256, white on transparent, and `BeamRing` 128 by 64 in its colors. The client has no fitting art. **"Looks empty" has no rays:** they say "look here", and there is nothing to look at. A node whose number is hidden or not known looks ordinary.

## Motion and sound
| Trigger | What | Time |
|---|---|---|
| Full beam comes. Goes | Grows from the foot to its height, ring and text fade in. Goes at once, because the game takes its frame away | .3 s, `OUT`. 0 |
| Hollow beam comes. Goes | Fades | .2 s, .15 s, `OUT` |
| **A beam with rays comes** | **The rays open once,** from .3 of their length to all of it, around their middle. Reason: the side of the eye sees movement before shape. At most once a minute, and not after a fight, where they are there at once with the beam | .3 s, `OUT`, begins .15 s after the beam |
| Distance changes | Size and yards anew, 5 times a second. The place follows by itself | none |

Nothing repeats, nothing pulses. **No sound, also not for a rare find:** from far it would announce a place that is mostly empty, and close by it would come again whenever the Interact Key changes its mind.

## Texts in the world
Full: the name the client gives (`UnitName` of the plate). Hollow: saved name and "?", then `IN_GAME_NAVIGATION_RANGE` "%s yds" (GS:12646), in steps of 5 from 20 yards on. Empty: "Looks empty". The rays have no word of their own. No chat lines, no pop-ups.

## The page "Gathering"
Third page below Baggregate, made as Price Row. As the page, but: preview box at x 17, y 62, 630 by 150. Heading "Light Beams" y 221. Rows y 275 and 310, end 336. In the box both beams, the full one at .7 and the hollow one 94 high, texts at x 128 and 430 of the box: "Full: it's here" (gold 12), "On the herb or vein right by you," / "up to about 15 yards away." (white 10), "Hollow: it may be here", "Where you gathered before," / "up to 200 yards away.". **Below both one line for the rays,** nothing else on the page: a sign of 9 with 8 rays, 10 long and 3 wide, middle at x 172, y 134 of the box, and from x 188 "With rays: it can give a rare find, such as an Arcane Crystal." (white 10).
| Switch, **both off at first** | Note beside it, the first that applies |
|---|---|
| "Herbs and ore nearby" | Gray: "Needs Herbalism or Mining." On: "The game's Interact Key is on too." Off by the player's own change in the game's options: "Off, because the Interact Key was turned off." |
| "Places further away" | Gray: "Needs Herbalism, Mining or Fishing." On: **"The game gives no position. Type /reload to try again.",** then "Waiting until you remove your map pin.", then "Waiting. Another addon keeps setting its own target." Otherwise, on or off: "No places yet. They come when you gather." or "41 places remembered.", with a list "Places from a list, and 41 of your own." |

**Tooltips** letter for letter as `NEAR_TIP` and `FAR_TIP` in the script of the mockup. **Defaults** asks "Reset the settings on this page?", empty line, "Both beams are turned off. Your places are kept."

## What we borrow, and how it goes back
- **First switch:** `SoftTargetInteract` 3, `SoftTargetIconGameObject` 1, `SoftTargetInteractArc` 2, because its default only picks what is straight ahead, and `SoftTargetInteractRange` **20.25, never lower than the player's own.** The .25 is our mark after a crash. Not for a character without Herbalism and Mining, and not with the interface for gamepads. Written 5 seconds after entering the world, never in a fight, and back when switched off and at logout. They count for the whole account. If the player changes the Interact Key, that wins: the switch goes off.
- **Second switch:** map pin and tracked quest. The quest is remembered and set again when there is no place within 200 yards for 10 seconds, in towns, when switched off and at logout. First the tracking off, then the pin. A pin of ours that is left over at login goes. If another addon takes the target twice within 10 seconds, we wait until it is free.
- **Places** are saved for the account from the first herb on, also while both are off. Two of one kind within 10 yards are one.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| The hollow beam on build 71619. The full one behind the game's icon | A pin 100 yards away, our image on `C_Navigation.GetFrame()`. A herb at 10 yards | No hollow beam at all. Beam as child of `UIParent`, own sign |
| **The rays:** turned right, not cut off, soft at the end, opening once | A Rich Thorium Vein near and at 100 yards, the first one after a minute | Cut off or not turned: only 0, 90 and 180 degrees, with `SetTexCoord`. Opening ugly: they fade in, .3 s |
| The full beam while running past, at the side and behind | Run by at 8 yards | `SoftTargetInteractArc` 1, as the game does for gamepads |
| Size and brightness at 10, 40, 100, 200 yards, on snow, in water, at night, zoomed in and out | Screenshot at each, beside this mockup | The numbers above |
| Healing without a target, with somebody near. Quest and pin after a fight, town, `/reload`, logout | On a healer. Track a quest, let the beam lead, then each | Say it more strongly, or leave the first switch out for healers |

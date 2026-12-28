# Build sheet: light beams for herbs, ore and fishing pools

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units for a screen 768 high: **multiply every size of beam, ring and sign with `UIParent:GetHeight() / 768`,** the texts not. Paths below `Interface/AddOns/`, build 1.60.1 (71619). NP = `Blizzard_NamePlates/Blizzard_NamePlates`, STF = `Blizzard_QuestNavigation/SuperTrackedFrame.lua`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. "As the page" = as in the build sheets of `add-options-page` and `add-highlight-row`. **Nothing here was run in the game.** The mockup was seen in a browser, 1024 and 1480 wide.

## Direction
**Full means "it is here", hollow means "it may be here".** Up to about 15 yards a full column stands on the plant, in a ring on the ground. From there to 200 yards a hollow one hangs from a sign, and its foot fades away, because nobody knows the height. The name says the same: "Peacebloom", and from far "Peacebloom?". One beam at a time. Look: **Column.**
| Rejected | Why |
|---|---|
| Thread: a line of 3, dashed from far | Gets lost between trunks and grass |
| Sparks | Never stand still, cost work all the time, and one author saw his as specks at 140 yards |
| A color for each kind | Green on grass has 1.8 to 1 where gold has 3.5. Picture and name tell the kinds apart |
| A setting for look, size, distance or kinds | None is needed to begin. Look and distance are constants, and the professions choose the kinds |

## Which beam, when
| Moment | In the world |
|---|---|
| The game picks a herb or vein, 15.3 to 15.7 yards [measured by others] | Full beam. The hollow one goes at once |
| Any other thing picked: cactus, mailbox, chest | Nothing of ours |
| Nearest known place 200 yards away or less, none picked | Hollow beam. It keeps its place until that is gathered, empty or too far away |
| Within 15 yards of the place for 1.5 seconds, nothing picked, first switch on | "Looks empty" for 3 seconds, then the next place. This one is left out for 10 minutes, a gathered one too |
| The same, first switch off | The hollow beam goes at 10 yards, without a word, and moves on |
| Fishing pool | Only with a fishing pole in hand, and then only pools. Hollow beam down to 20 yards, never a full one |
| Place off the screen (`C_Navigation.WasClampedToScreen()`) | No beam and no text: sign with arrow, see below |
| `C_Navigation.HasValidScreenPosition()` is false; dead, on a flight, in a dungeon, raid or battleground | Nothing |
| In a fight | Both gone at once, back when it ends. Pin and settings stay untouched |
| Resting (`IsResting()`) | No hollow beam, pin and quest given back |
| The player's own map pin | No hollow beam until it is gone. Never replaced, never removed |

## Parts in the world
Strata `BACKGROUND`, below every window. **Nothing takes the mouse.** Gold = `NORMAL_FONT_COLOR`. All with `BLEND`: `ADD` is lost on snow and sky, and the dark layer keeps the gold visible there (3.5 to 3.9 to 1).
| Part | Made of | Size, place |
|---|---|---|
| Full column | Own image `Beam`, three times: black .55, gold .95, white .95 | 43, 24 and 10 wide, 150 high at any distance. Foot on the `BOTTOM` of the nameplate of the picked object |
| Its strength from top to bottom | In the image | 0 at the top, .55 at 40%, 1 at 68%, .85 at 80%, .14 at the foot, so that the plant stays visible |
| Ring | Own image `BeamRing`: gold line of 3, white of 1.2 in it, black edge of 6 at .5, gold .16 inside | 68 by 24 for the gold line, middle on the foot |
| The game's icon | NP`.lua:187-211`, NP`.xml:261`: cursor picture, 24 by 24, on from the start (`SoftTargetIconInteract` 1) | Stays. The beam lies behind it: child of the nameplate, below its `UnitFrame`, `SetIgnoreParentAlpha(true)`. If the game shows none, our sign of 22 stands there, 57 above the foot |
| Hollow column | Own image `BeamHollow`, twice: black .62 and 9 wider, gold with a quarter of white | High **8400 / (yards + 12), at least 48, at most 150:** 150 at 40 yards, 75 at 100, 48 at 200. Wide .16 of that, 10 to 22. Foot on the middle of `C_Navigation.GetFrame()` |
| Its strength | In the image | 1 at the top, .85 at half, .35 at 82%, 0 at the foot. Two lines at the edges, .1 between them |
| Sign | `ns.createCircle` (`Signs.lua`): black 24.4 at .75, gold 22, near black 18.8. Picture 14: `Mobile-Herbalism`, `Mobile-Mining`, `Mobile-Fishing` (AI:10675, 10683, 10674) | Middle on the upper end of the hollow column. On the items gold rings do not occur, so it is no quality |
| Sign at the edge | The same sign, `Navigation-Tracked-Arrow` (AI:18243, 22 by 18), turned outward, middle 21 from that of the sign | On an oval of 500 by 200 around the middle of the screen, as Blizzard's own marker (STF:143-184, 301) |
| Text | One line: name in `BaggregateFontNormal`, 8 on the yards in `BaggregateFontHighlight`. "Looks empty" white. Follows Text Size | Full: 20 below the foot. Hollow: 6 below it |
| Its strip | Black .68, 18 high times the letters, fades out over 18 on both sides (three textures, `SetGradient`) | Gold on it at least 5.8 to 1, white 8.4, on snow |

**Own images,** white on transparent, 32 bit TGA, drawn by a script of ours: `Beam` 64 by 256, `BeamHollow` 64 by 256, `BeamRing` 128 by 64. The client has no fitting art: a search of the dump for beam, ray, shaft, pillar and vertical glow finds nothing but parts of shop, login and tooltip art. **Without own images:** the hollow lines work as flat textures with `SetGradient`, the soft full column does not.

## Motion and sound
| Trigger | What | Time |
|---|---|---|
| Full beam comes | Grows from the foot to its height, ring and text fade in | .3 s, `OUT` |
| Hollow beam comes, any beam goes | Fades | .2 s and .15 s, `OUT` |
| Distance changes | Size and yards anew, 5 times a second. The place follows by itself | none |

Nothing repeats, nothing pulses, no sound in the world.

## Texts in the world
Full: the name the client gives (`UnitName` of the plate). Hollow: saved name and "?", then `IN_GAME_NAVIGATION_RANGE` "%s yds" (GS:12646), in steps of 5 from 20 yards on. Empty: "Looks empty". No chat lines, no pop-ups.

## The page "Gathering"
Third page below Baggregate, made as Price Row. As the page, but: preview box at x 17, y 62, 630 by 150. Heading "Light Beams" y 221. Rows y 275 and 310, end 336. In the box both beams, the full one at .7 and the hollow one 94 high, texts at x 128 and 430 of the box: "Full: it's here" (gold 12), "On the herb or vein right by you," / "up to about 15 yards away." (white 10), "Hollow: it may be here", "Where you gathered before," / "up to 200 yards away.".
| Switch, **both off at first** | Note beside it, the first that applies |
|---|---|
| "Herbs and ore nearby" | Gray: "Needs Herbalism or Mining." On: "The game's Interact Key is on too." Off by the player's own change in the game's options: "Off, because the Interact Key was turned off." |
| "Places further away" | Gray: "Needs Herbalism, Mining or Fishing." On: "Waiting until you remove your map pin." or "Waiting. Another addon keeps setting its own target." Otherwise, on or off: "No places yet. They come when you gather." or "41 places remembered.", with a list "Places from a list, and 41 of your own." |

**Tooltips** letter for letter as `NEAR_TIP` and `FAR_TIP` in the script of the mockup. **Defaults** asks "Reset the settings on this page?", empty line, "Both beams are turned off. Your places are kept."

## What we borrow, and how it goes back
- **First switch:** `SoftTargetInteract` 3, `SoftTargetIconGameObject` 1, `SoftTargetInteractRange` 20, as the game does for gamepads, and `SoftTargetInteractArc` 2, because its default only picks what is straight ahead. Written 5 seconds after entering the world and never in a fight. Back when switched off and at logout, so that nothing stays behind if the addon is removed. They count for the whole account. If the player changes the Interact Key, that wins: the switch goes off.
- **Second switch:** map pin and tracked quest. The number of the quest is remembered and set again when there is no place within 200 yards for 10 seconds, in towns, when switched off and at logout. First the tracking off, then the pin. A pin of ours that is left over at login goes. If another addon takes the target twice within 10 seconds, we wait until it is free.
- **Places** (kind, name, map, spot) are saved for the account from the first herb on, also while both are off. Two of one kind within 10 yards are one.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| The hollow beam still works on build 71619 | A pin on the map 100 yards away, our image on `C_Navigation.GetFrame()` | No hollow beam at all. The first switch still stands alone |
| Beam behind the game's icon, and where the icon hangs | A herb at 10 yards, screenshot | Beam as child of `UIParent`, own sign |
| The full beam while running past, at the side and behind | Run by at 8 yards | `SoftTargetInteractArc` 1, as the game does for gamepads |
| Size and brightness at 10, 40, 100, 200 yards, on snow, in water, at night, zoomed in and out | Screenshot at each, beside this mockup | The numbers above |
| Healing without a target, with somebody near | On a healer | Say it more strongly, or leave the first switch out for healers |
| Quest and pin after a fight, town, `/reload`, logout | Track a quest, let the beam lead, then each | |

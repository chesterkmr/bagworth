# Build sheet: XP tracker, layout "Next Level"

Approved by the owner on 2026-12-23. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. "Scaled 14" is `TextSizeManager:GetScaledValue(14)`. Paths are below `Interface/AddOns/`, build 1.60.1 (71542). SBT = `Blizzard_StatusTrackingBar/`, FS = `Blizzard_Fonts_Shared/Shared/FontStyles.xml`, QI = `Blizzard_UIPanels_Game/Mainline/QuestInfo.xml`, GS = `GlobalStrings/enUS.lua` and AI = `AtlasInfo.lua` of the dump. "As gold" = as in the [build sheet of the gold tracker](../track-earnings/build-sheet.md), same art, same source line. Nothing here was run in game.

## Parts
| Part | Made of | Place, size |
|---|---|---|
| Frame, title, X, dragging, light, number, clock, divider, Start / Pause / Resume, Reset | As gold: `ns.createWindow`, `ns.makeMovable`, `ns.createButton`. Name `BaggregateXP`. Escape does not close it, as gold | As gold. The right end of the button row stays free for History, 16 from Reset. Where it opens: "Place" |
| Bar box, mask | `ns.createBarBox`: `common-stat-bar-BG`, `-Mask`. The pet's XP bar in the character window uses the same template (`Blizzard_UIPanels_Game/Camelot/PaperDollFrame.xml:10,752`) | Content width + 8, 29 high. The bar inside: 6 from its left and right, 15 high |
| Rows "To next level", "Rested", "Total": name and **one** value | **New.** The rows of gold have three coin columns. Light strip as gold, but only Kills, Quests and Other ever flash. No mouse on any row | Content width + 12. Name at the left end of the content, of Total 32 right of it. Value ends at the right end of the content |
| Rows Kills, Quests, Other: the same with an icon | Icon 24 by 24 at the left end, name 8 right of it. Over it `Interface\Common\WhiteIconFrame` in .7, .7, .7 for all three, so it says nothing about item quality | Kills `Interface\Icons\INV_Misc_Bone_Skull_02` (`Blizzard_FrameXML/Mainline/AlertFrameSystems.lua:1088`). Quests: atlas `QuestNormal` on black (AI:17758, `Blizzard_SharedMapDataProviders/QuestOfferDataProvider.xml:18`). Other `Interface\Icons\XP_Icon` (QI:717) |

## Layout
| From top to bottom | Height | Gap above |
|---|---|---|
| Title bar, number, clock, bar box, note line (always reserved) | 20, scaled 24 + 2, scaled 14 + 2, 29, small font as gold | 0, 8, 0, 0, 0 |
| To next level, Rested | each the larger of 24 and scaled 14 + 8 | 4, then 0 |
| Kills, Quests, Other | each the larger of 28 and scaled 14 + 8 | 8, then 0, 0 |
| Divider, Total, buttons. Then 14 to the edge | 1, the larger of 24 and scaled 14 + 8, the larger of 22 and scaled 12 + 8 | 6, 1, 12 |

**252 wide, 333 high** at the normal Text Size, also in German and Russian. **200%:** 315 wide (German 439, Russian 414), 451 high. In Chinese the note line makes it 5 higher, at 200% 10. **Width** = 32 + the widest of 220, a row (name + 16 + value, with 32 for the icon), the buttons, the note line, the word in the bar + 12. Measure all of them, shown or not, and for every value "88 Hr 88 Min" and "8,888,888" in the client's own format, so that no state and no amount changes the size. Measure anew at every opening and for a new Text Size; the top left corner stays. Colorblind mode changes nothing: no coins here, and every row has a name.

## The bar: one level, from 0 to `UnitXPMax`
| Part, from back to front | Meaning, end | Art | Brightness: running / paused |
|---|---|---|---|
| 1 Strip | How far rested XP reaches: (XP + rested) / maximum, at most 1. **Only 5 high, on the bottom of the bar**, so its height tells it from the dark part, also without color | `UI-HUD-ExperienceBar-Fill-Rested` (AI:14281 ff.) | 1 / .32 |
| 2 Bright filling | All XP of this level: XP / maximum. What shows of it is this session's | `-Fill-Rested` (blue) while rested XP is left, else `-Fill-Experience` (purple), as SBT`Mainline/ExpBarOverrides.lua:2,6` | 1 / .32 |
| 3 Dark filling | What was there before: (XP - XP counted in this level) / maximum. Hidden at 0. At its right end an edge, black, 2 wide, as gold. The only edge in this bar | The same as 2 | **.5 (ours)** / .16 |
| 4 Nine lines | Every 10% (SBT`Camelot/StatusTrackingBarConstants.lua:14`), over all of the bar | `ui-hud-experiencebar-divider` (SBT`Mainline/StatusTrackingBarTemplate.xml:48`, AI:14317), 3 wide, 15 high | 1 / 1 |
| 5 Mark | End of the strip. Hidden at 1% or less and 99% or more, as SBT`Shared/ExpBar.lua:141,155`. Above it only the word | `UI-HUD-ExperienceBar-Frame-Pip` (SBT`Mainline/ExpBar.xml:34`), 10 by 14, centred on that end. No mouse | 1 / .32 |

- Parts 1 to 3 are `StatusBar`s from `ns.createBar`, the strip 5 high and 5 below the middle of the box. Brightness is the bar color, `BAR_DARKENED` = .32. `ns.createBar` sets the gold texture and the mask: after setting ours, check that the mask is still on it. No smallest share: a level is a measure, not a comparison.
- **Rested reaches past the level:** strip to the end, no mark; the row still shows all of it. **Rested used up:** purple, no strip, no mark, row "0". **XP earned while paused** joins the dark part and is not counted. **Level 60:** no parts 1 to 5, only the word. **Level-up:** the old values stay until the new XP **and** the new maximum have arrived (reported to take about 0.3 s). Then everything is at 0 at once (`Immediate`) and glides from there. No dark part: all of this level is from the session.

## Text
| Text | Font object | Color | Wording |
|---|---|---|---|
| Title, clock, note line, buttons | As gold | As gold | Title "XP per Hour" (ours). Else as gold: `START` (GS:22262), `RESET` (GS:18682), "Pause", "Resume" (ours). The note is only "Shown after one minute." (ours) |
| Word in the bar | `GameFontHighlightOutline` (FS:257), size as the title: 12, grows half as fast | white | `QUEUED_STATUS_SUSPENDED` "Paused" (GS:17929), `GUILD_RECRUITMENT_MAXLEVEL` "Max Level" (GS:10775) |
| Names | `UserScaledFontGameNormal` (12, FS:444) | gold | `COVENANT_MISSIONS_XP_TO_LEVEL` "To next level" (GS:5344), `TUTORIAL_TITLE26` "Rested" (GS:23769), `QUICKBUTTON_NAME_KILLS` "Kills" (GS:17942; not `KILLS`, in German that means victories), `QUESTS_LABEL` (GS:17740), `OTHER` (GS:15911), `TOTAL` (GS:23211) |
| Number; values in the rows | `NumberFontNormalLarge` (FS:393), scaled 24; `UserScaledFontNumberNormalRight` (14, FS:461), right-aligned in one column | white | See below |

- **XP amounts:** exact, `BreakUpLargeNumbers`, which separates thousands as the client does: 9,840, German 9.840, Russian, French and Spanish 9840. **XP per hour:** rounded down to three digits, the rest zeros: 13,962 is 13,900, 987 stays. "--" without a session and in the first minute, "0" without XP.
- **Time to the level** = missing XP / XP per hour, from the unrounded rate and at the same moment as the number, rounded down to full minutes. Not `SecondsToTime`: it changes to days. "--" while the rate is unknown or 0 and at level 60. **Below 1 minute** "< 1 minute", `LESS_THAN_ONE_MINUTE` (GS:13441). **Below 1 hour** "40 Min", `MINUTES_ABBR` (GS:14335). **Below 100 hours** "1 Hr 5 Min", or "2 Hr" without minutes, `HOURS_ABBR` (GS:11206), `TIME_UNIT_DELIMITER` (GS:22908), `MINUTES_ABBR`. **Below 1,000 hours** "115 Hr". **Above** "> 999 Hr", the ">" is ours.

## States, motion, sound
| State | Changes |
|---|---|
| No session | No light. Number, clock, time, Kills, Quests, Other, Total "--". Rested and the bar are real, all XP dark. Start. Reset disabled |
| Running, first minute | Light. XP counts at once. Number and time "--", note line. Pause |
| Paused, also after login | Light off, bar darkened, the word. Values stay. Resume. With a saved session the window opens by itself after login, as gold |
| Level 60: `GameRulesUtil.IsPlayerAtEffectiveMaxLevel()` (`Blizzard_SharedXML/GameRulesUtil.lua:134`) | "Max Level", no light, time and Rested "--", Start or Resume disabled. Reached during a session: the clock stops by itself, number and amounts stay, Reset works |

**Motion,** as gold: amounts at once, the strip of the row that grew from alpha .2 to 0 in 0.3 s, `OUT`; To next level, Rested and Total do not flash. Bar parts and mark glide together (`Enum.StatusBarInterpolation.ExponentialEaseOut`; hang the mark on the end of the strip's filling, 5 higher). Nothing moves on opening. Number and time: new with XP, on a button, on opening, every 10 counted seconds. **No sound** for XP or a level, the game has its own. Buttons, opening, closing: the sounds of gold.

## Bag panel
Row: Filter, 10, room for the marks 44, 16, **Gold**, 8, **XP** at the right end. Both `ns.createSwitch`, text + 28 wide, pressed in while their window is open. Words: `BONUS_ROLL_REWARD_MONEY` "Gold" (GS:2663) instead of "Tracker", `XP` (GS:25903, German "EP"). Panel, from the mockup: **281 wide instead of 252** (German 280, Russian 324), at 200% 378 as before (Russian 433). Heights stay. `/baggregate xp` does the same as XP.

## Place: one rule for gold tracker, XP and history
For a window that was never dragged (`IsUserPlaced()`), at every opening, after measuring, from real edges. A dragged one opens where it was left. An open window never moves because another one opens. Every window comes to the front (`Raise()`). **In the way** is each of our three windows that is shown, dragged or not, and the bag panel and bags while they are shown. Other windows of the game are not looked at.
1. **First try.** Gold tracker or XP: 16 from the left edge, middle of the height. History: 8 beside the gold tracker, right if the tracker's middle is in the left half of the screen, else left; lower edges in line.
2. **One of our windows is in the way:** 8 beyond it, lower edges in line. Repeat. The walk goes right, for a history left of its tracker it goes left and also past the bag panel and bags. Too tall for the line: moved until it is on the screen.
3. **No room** (it would leave the screen, or walking right touch the bag panel or bags): back until it ends at the edge of the screen or 8 before them, on top of our other windows. Never beyond the left edge.
- **1365 by 768,** left to right edge, top: gold 16-268, 257. XP 276-528, 178. History 536-840, 139. Bag panel 885-1166. XP alone 16-268, 217. **1920 by 1080:** gold 16-268, 413. XP 276-528, 334. History 536-840, 295. Panel 1440-1721.
- **1365 by 768 at 200%:** gold 16-387, 208. XP 395-710, 109. Panel 788-1166. No room for the history: 271-780, 22, **over both trackers.** German at 200%: XP 341-780, over the right part of gold. **After login** gold opens first, then XP. A new Text Size while windows are open keeps their corners, so they may overlap until opened again.

## What this replaces in the approved sheets
- `show-bag-value`: Tracker in "Parts", "Text" and "States", "Buttons" and "252 wide" in "Layout", "at least 264 wide" in the last table. Now "Bag panel" above.
- `track-earnings`: "First place: `LEFT`, 16, 0" holds only if that place is free, else rule 2. The button that opens it is called Gold.
- `keep-session-history`, "Place" 1, 2 and 4: the same **top** edge, over whatever stands there. Now lower edges in line, past XP, never over a bag panel to its right. 3 and "once dragged" stay.
- **New to build:** the one-value row; art, lines, strip and mark of the bar; the place rule. All else is in `UI.lua` and `Tracker.lua`.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| XP art 15 high in our box and mask, strip 5 high, lines not too strong, dark part clear | Start while rested, kill something | `common-stat-bar-white` in the colors of the game's bar. Dark at .35. Lines at alpha .5 |
| "Paused" readable; icon `QuestNormal` at 24 beside its neighbors | Pause | Hide the lines while paused. `Interface\Icons\INV_Misc_Note_02` (QI:541) |
| Level-up: no jump back, no wrong share for a moment. Rested turning to purple | Level up; use up rested XP | Set the bar one second after the level |
| "1 Hr 5 Min" in the number font, also Korean and Chinese; Korean "To next level" reads oddly to me | Those clients | `UserScaledFontGameHighlightRight` (FS:447). `UNIT_LEVEL_TEMPLATE` (GS:23950) with the next level |
| Places after login with both sessions, after dragging, `/reload`, at 200% | Fresh settings, then each | Save the places in `BaggregateDB` |

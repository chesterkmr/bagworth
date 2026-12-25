# Build sheet: XP history

One direction, after the owner's words "use similar design that gold tracker uses". `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. **"As gold" = as `History.lua` and `Tracker.lua` do it today,** also where the [build sheet of the gold history](../keep-session-history/build-sheet.md) says something older. GS = `GlobalStrings/enUS.lua` of the dump, branch `forever`, read on 2026-12-25. Other sources are in the gold sheet under the same part. Nothing here was run in game. The mockup was looked at rendered on 2026-12-25, but not in the game. Sizes were calculated from stand-in fonts.

## Which sessions count
- **Near:** the level at the end of the session is the present level of the character being played or up to 2 below. Whichever character it was. **Compared:** near, and at least 600 counted seconds.
- **Best:** the highest XP per hour among the compared ones, rounded as in the XP window (`ns.getXPPerHour`). Equal rates: as gold, all gold, the newest stands at the top.
- **Present level:** read at every drawing. A level-up while the window is open changes title, top and bars at once and leaves the list where it is.

## Parts
R = width of a row's content, at least 256, as gold.
| Part | Made of | Place, size |
|---|---|---|
| Frame, X, light, number, thin lines, list, scroll bar, light strip, flash, red X | As gold. Name `BaggregateXPHistory`, in `UISpecialFrames`, movable, no small form | As gold |
| Bar | As gold: `UI-HUD-CoolDownManager-Bar`, `ui-damagemeters-bar-shadowbg`, `-shadowedge` | As gold. **Hidden with both of its other textures in a row that is not compared** |
| Amount of a row | **One** text instead of two coin columns | Right-aligned at R, on the middle of the zone line |
| Facts | Day, length, **level**, character. No sign and no word for incomplete | Columns as gold: day, length and level each as wide as the widest in the list, gaps 8 growing with the text. The character comes last because its width varies |

## Layout
| Part | Size |
|---|---|
| Window; row that is compared | As gold: **304 wide, 372 high,** at 200% 538 high and by calculation about 460 to 505 wide. Row: 5, zone, 2, facts, 6, bar 8, 5 |
| **Row that is not compared** | The same height. Zone, amount, facts and red X stand **7 lower,** so 12 above and 12 below the two lines, at every Text Size |
| R | Widest of 256 and, over all entries, zone + 16 + amount and facts + 24; number and facts of the best; **title + 6** (at 200% the title is wider than an empty list); the two lines of "Nothing to compare" while they are shown |

## Text
| Text | Font object, color | Wording |
|---|---|---|
| Title | As gold | **"Best XP per Hour, Levels 21-23"** (ours): the present level and the 2 below, never under 1. At level 1 "Best XP per Hour, Level 1". Always there, also without sessions |
| Number, and amounts in rows | As gold: `NumberFontNormalLarge` at scaled 24, `BaggregateFontNumber`, white | `BreakUpLargeNumbers` of the rounded rate, no unit: the title names it. Nothing to compare, or nothing saved: `ns.NO_VALUE` |
| Zone; day, length, character | As gold | As gold. No zone: `UNKNOWN` (GS:24148) |
| Level | `BaggregateFontHighlightSmall`, white | One level, or no level known at Start: `UNIT_LEVEL_TEMPLATE` "Level %d" (GS:23950). Two: `MEETINGSTONE_LEVEL` "Level %d-%d" (GS:14261). Both read in all ten languages |
| Nothing to compare | In the places of the zone and the facts at the top, centred. First `BaggregateFontHighlight`, second `BaggregateFontHighlightSmall`, white | "No session to compare yet." and "It needs 10 minutes or more at levels 21-23.", at level 1 "... at level 1." (ours) |
| Nothing saved; what is left out | As gold | "No sessions yet. Reset in the XP tracker saves one." (ours); `ns.LEFT_OUT`, word for word |

## States
| State | Changes |
|---|---|
| Bars | Only compared rows have one: rate divided by the best rate, at least 3%. Best `NORMAL_FONT_COLOR`, others .7, .7, .7. **So only a best one is ever full,** also without color. An empty groove would look like zero XP, and a full gray bar like a second best |
| Nothing to compare, but sessions saved | No light, "--", the two lines, no row has a bar. The sentence of the empty list stays hidden |
| Nothing saved | As gold: no light, "--", the two places at the top empty, the sentence in the middle |
| Fewer than five sessions | As gold. The room goes by the number of entries, not by whether there is a best one |
| Others | From before the update: day of the Reset, `UNKNOWN`, only the last level. New, deleted, pointed at, X pressed: as gold. Level 60: the title reads "Levels 58-60". Colorblind mode changes nothing: no coins |

## Tooltip of a row (every row has one), and the question
`GameTooltip`, `ANCHOR_RIGHT` of the row, hidden as gold. Lines as in the tooltip of the small XP window, with `ns.addAmount` and `ns.addNotes`: white `TOTAL` with its amount, then gold `QUICKBUTTON_NAME_KILLS`, `QUESTS_LABEL`, `OTHER` with theirs, exact, `BreakUpLargeNumbers`. If the row is not compared, a gap and in white **every** reason: "Not compared: level 52, you are level 23." (last level of the session, present level), "Not compared: under 10 minutes." (ours). On the X: `DELETE`, as gold.
**Delete asks** as gold, with an entry of its own in `StaticPopupDialogs`, because both histories can be open and each closes its own question. Text (ours): "Delete this session?", new line, "%s, %s XP per hour". First "zone, day", second the amount.

## The XP tracker
| Part | Change |
|---|---|
| **History** | `ns.createSwitch` with `HISTORY` (GS:11144), as in the gold tracker: right end of the content, at least 16 from Reset, pressed in while its window is open, never disabled, also at level 60 and without a session. Not in the small form |
| Width | Main button + 8 + Reset + 16 + History joins what is measured, in every state. English stays 252. German about 310, Russian about 262, French about 320, as wide as the gold tracker. 200%: about 370, German about 480. The small form is as wide |
| Pointing at Reset | "Ends the session and saves it to the history." and `ns.LEFT_OUT`, as gold, word for word. Both old lines go |
| Note line after Reset | As gold, until the next Start: "Saved to the history.", "Not saved: under one minute.", "Not saved: nothing was counted.", and instead of copper **"Not saved: under 1 XP per hour."** Also at level 60. Measure all four with "Shown after one minute." Tooltip of the small form without a session: the same line in white directly under the title, as gold, also under "Max Level". Then Rested as today |

## Place, motion, sound
- **Place:** as the gold history, beside the XP tracker: 8 between them, upper edges in line, past our other windows (`ns.placeWindow`). 1365 by 768: XP tracker alone 16-268, top 217, history 276-580. All four, bags closed: gold 16-268, XP 276-528, gold history 536-840, XP history 848-1152, all at 257. **All four and the bag panel:** no room, so the last one opened lies at 573-877 over the other history. Accepted: it is on top, a click brings the other to the front, both can be dragged.
- **Closing:** X, History, Escape (closes both histories), switching the XP tracker off. Closing the XP tracker leaves it open. Switching the **gold** tracker off does not close it.
- **Motion and sound:** as gold. Only the flash of a new entry. No motion when a level-up changes the bars.

## Options page (`Options.lua`), exact new wording
| Where | Text |
|---|---|
| Gold tracker | "Counts the gold you farm. When this is off, nothing is counted, and its button, its window, its history and its part of the minimap entry are gone. A running session is paused and kept." |
| XP tracker | "Counts the XP you gain. When this is off, nothing is counted, and its button, its window, its history and its part of the minimap entry are gone. A running session is paused and kept." |
| Beside the XP box while off | With a session "Your session is paused and kept, and so is the history.", without "The history is kept." As beside gold |
| Text Size | "For the bag panel, the trackers and both histories. The game's own setting is %s under %s." |
| Window positions | "Moves the bag panel and this character's trackers and histories back to where they stood at first." |
| Reset Position asks | "Reset the window positions?", empty line, "The places you chose for the bag panel, the trackers and both histories are lost." |
| Defaults asks | "Reset the settings on this page?", empty line, "The tracker switches are reset for this character only. Filter, window positions, sessions and both histories stay." |

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Rows without a bar look finished beside rows with one | Sessions of two characters far apart in level | Leave the two lines at 5 instead of 12 |
| Title in full at 200% with an empty list. `MEETINGSTONE_LEVEL` exists: its text is confirmed, but no window that uses it | Text Size Gigantic. `/dump MEETINGSTONE_LEVEL` | Title "Best XP per Hour, 21-23". `LEVEL` (GS:13443), a space, "22-23" |
| Level-up with the window open: title, top and bars follow, the list stays | Level up | Draw it one second later, if the client still names the old level |
| Tooltip covers neither the X nor the row; it goes and comes back between row and X | Point at rows with the window at the right edge of the screen | `ANCHOR_LEFT` there |
| German: three buttons, one size in all states | German client | Correct the width here |

# Build sheet: history window, layout "Best on Top"

Approved by the owner on 2026-12-23. What is marked "Added" came after two reports from a tester and was approved on the same day. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. Paths are below `Interface/AddOns/`, build 1.60.1 (71542). SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml`, FS = `Blizzard_Fonts_Shared/Shared/FontStyles.xml`, SB = `Blizzard_SharedXML/Shared/Scroll/`, SP = `Blizzard_StaticPopup/StaticPopup.lua`, UPG = `Blizzard_UIPanels_Game/Camelot/`, GS = `GlobalStrings/enUS.lua` of the dump. "As tracker" and "as Purse" = as in the build sheets of `track-earnings` and `show-bag-value`. Nothing here was run in game. **Model:** `GroupLootHistoryFrame`, the game's Loot Rolls window (`Blizzard_FrameXML/Mainline/LootHistory.xml:193`): same frame template, movable, a list with the same scroll bar. The lines around the list and the light strip come from Forever's Skills page (UPG`SkillsFrame.xml:70-95, 136, 151`).

## Parts
R = width of a row's content, at least 256. Everything of a row stands between its left end and R.

| Part | Made of | Place, size |
|---|---|---|
| Frame | `BaggregateHistory`, `DefaultPanelFlatTemplate` (SUP:549) through `ns.createWindow`. Strata, toplevel, clamped, dragging, title, X with our own `OnClick`: as tracker. In `UISpecialFrames` | 18 left, 12 right, 14 below. `ns.createWindow` and `ns.fitWindow` keep 14 on the right, so their content is R + 16 wide, and scroll bar and lines reach 2 past it. Where it opens: see "Place" |
| Best session, light | Number, zone, facts (day, length, character, and sign and word if it is incomplete). Behind them `UI-Character-Info-ItemLevel-Bounce`, as Purse, no flare | Centred between the left and right margin. Light 3 more above and below the three lines |
| Two thin lines | Atlas `UI-Character-Info-ScrollLine-Long`, 384 by 8 (UPG`SkillsFrame.xml:136`) | R + 18 wide, 8 high, above and below the list |
| List | `WowScrollBoxList` (SB`ScrollTemplates.xml:4`), linear view, no padding, no spacing, rows of one fixed height. One wheel notch moves two rows, the default of the game's lists (SB`ScrollController.lua:80`) | R + 12 wide, begins 6 left of the content. **Five rows high, always** |
| Scroll bar | `MinimalScrollBar` (SB`MinimalScrollBar.xml:15`), `hideIfUnscrollable` as in UPG`CharacterFrame.xml:365`. Its place stays empty while it is hidden | 8 wide, 4 right of the list, as high as the list |
| Light strip | `ns.createStrip`, one for pointing (alpha .20), one as flash | The whole row, R + 12 |
| Bar | `StatusBar` with atlas `UI-HUD-CoolDownManager-Bar`, behind it `ui-damagemeters-bar-shadowbg`, above it `ui-damagemeters-bar-shadowedge`: the game's damage meter, whose thin style also has its bar below the text (`Blizzard_DamageMeter/DamageMeterEntry.xml:21-34`, `DamageMeterEntry.lua:299`) | R wide, 8 high. The other two reach 2 further on each side |
| Delete | Button with `Interface\Buttons\UI-GroupLoot-Pass-Up`, as on saved equipment sets (UPG`PaperDollFrame.xml:285-318`) | 14 by 14, right edge at R, on the middle of the facts line. `SetHitRectInsets(-5, -5, -5, -5)`: 24 by 24 to click, ends 5 before the scroll bar |
| Incomplete sign | `Interface\DialogFrame\UI-Dialog-Icon-AlertNew` (`Blizzard_MailFrame/MailFrame.xml:338`) | 12 by 12, 3 before its word |

## Layout
| From top to bottom | Height | Gap above |
|---|---|---|
| Title bar, then the number | 20, scaled 24 + 2 | 0, 8 |
| Zone, then facts of the best session | scaled 12 + 4, small font scaled + 4 | 0, 0 |
| Line, list, line | 8, five rows, 8. Then 14 to the edge | 8, 0, 0 |
| **One row** | 5, scaled 14 (zone and amount), 2, small font scaled (facts), 6, bar 8, 5 | |

**304 wide, 372 high** at the normal Text Size, row 50. At 200% 538 high and in the mockup about 510 wide, row 74. The height never depends on the number of entries.
**R** = widest of 256 and, over **all** saved entries: zone + 16 + amount; facts + 24 for the X; also number and facts of the best session. Measure when the window opens, when an entry arrives or goes, for a new Text Size and for colorblind mode. **Columns in a row:** day, length, character, then sign and word. Day and length as wide as the widest in the list, gaps 8, growing with the text. Amount: two right-aligned columns, the larger coin and the next smaller one, the second as wide as two digits and a coin, gap 8. So 74 gold without silver never stands under silver.

## Place
Until the player has dragged it (`IsUserPlaced()`, `Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua:943`, set by `StartMoving`, as with the game's stopwatch), worked out at every opening, after measuring. Read the tracker's edges with `GetLeft`, `GetRight`, `GetTop`, not its anchor: then a tracker that was never dragged needs no rule of its own. Anchor the history to the screen, so that it does not follow a dragged tracker. Once dragged, or measured anew while open, its top left corner stays and rule 2 applies.
1. **Side with more room:** right of the tracker if its middle is in the left half of the screen, else left. 8 between the frames, same top edge.
2. **On the screen:** left edge from 0 to screen width - own width, then moved up until the bottom edge is on the screen. **No room on either side:** the same rule puts it at the edge of the screen on the side of rule 1, over part of the tracker. The other side has even less room. **On top:** `Raise()` after showing, so that it also covers a window clicked last.
3. **What comes out on 1365 by 768,** from the top left: **tracker never dragged** (16 to 268, top 257): history 276 to 580 and 257 to 629. Clear of character, bag panel and bags, but over the right 189 of the chat (430 by 170, `Blizzard_EditMode/Mainline/EditModePresetLayouts.lua:502`, `Camelot/EditModePresetLayoutConstants.lua:66`). **The same at 200%** (16 to 387, top 208): 395 to 904 and 208 to 746, over the character, part of the chat and the left 116 of the bag panel. Accepted: it is on top and can be dragged. **German at 200%, tracker at 443 to 922:** 834 to 1365, over the last 88 of the tracker with History. X and Escape close it. Only large text leaves no room on both sides.

## Text
| Text | Font object | Color | Wording |
|---|---|---|---|
| Title | as tracker | gold | "Best Gold per Hour" (ours) |
| Number | `NumberFontNormalLarge` (FS:393), scaled 24 | white | Highest rate of all entries, however short the session and whichever character. Same rounding as the tracker: full silver from 1 gold up. Empty: "--" |
| Zones | `UserScaledFontGameNormal` (12, FS:444) | gold | The saved zone, or `UNKNOWN` (GS:24148) |
| Facts | `UserScaledFontGameHighlightSmall` (10, FS:450) | white | `FormatShortDate(day, month, year % 100)`: with the full year it reads 12/21/2026. Length: `HOURS_MINUTES_SECONDS` (GS:11207), as the tracker's clock. Character. `INCOMPLETE` (GS:12454) |
| Amounts | `UserScaledFontNumberNormalRight` (14, FS:461) | white | `GetMoneyString`, one coin per column |
| Nothing saved | `UserScaledFontGameHighlight` (12, FS:446), 200 wide, wraps, middle of the list | white | "No sessions yet. Reset in the gold tracker saves one." (ours) |
| **Added:** what is left out | `UserScaledFontGameHighlightSmall` (10, FS:450), centred, wraps. Scaled 200 wide, at most R. Its lower edge 12 above that of the list, so it grows upwards | white | "Not saved: sessions under one minute or with nothing counted." (ours) |
| Tooltips | `GameTooltip`, `ANCHOR_RIGHT` of the row or the X | white, X gold | Incomplete entry: "Incomplete: some loot was not counted." (ours). X: `DELETE` (GS:5776) |

## States
| State | Changes |
|---|---|
| Bars | Rate divided by the highest rate, at least 3%. Best entry `NORMAL_FONT_COLOR`, all others .7, .7, .7, the tracker's two colors. Equal rates: all of them gold, the newest stands at the top |
| Pointed at | Light strip and X, X at alpha .5. Goes by `IsMouseOver()` of the row, so both stay while the pointer is on the X. Rows take mouse motion only, no clicks, so the window can be dragged by them. X pointed at: alpha 1. Pressed: also 1 right and 1 down |
| Nothing saved | No light, "--", no zone, no facts, no bars, the sentence |
| **Added:** fewer than five sessions, none included | What is left out stands in the empty place of the fifth row, always at the same spot. From the fifth session on, and earlier where it does not fit under the last entry (`design.md`, decision 13), it is hidden: the window gets no higher for it, and Reset still says it. It never widens the window |
| New entry, deleted entry | **New:** the list scrolls to it (`ScrollToElementData`) and it flashes. The best session is worked out anew. **Deleted:** the place in the list is kept, the entries below move up at once |

## Delete asks
As the game does for its own lists (equipment sets `Blizzard_StaticPopup_Game/GameDialogDefs.lua:330`, macros `Blizzard_MacroUI/Blizzard_MacroUI.lua:4`). An own entry in `StaticPopupDialogs`. Text, ours: "Delete this session?", new line, "%s, %s per hour". The game fills in **two** texts only (`Blizzard_StaticPopup_Game/GameDialog.lua:124`): first "zone, day", second the amount. Buttons `DELETE` and `CANCEL` (GS:3388). No timeout, also while dead, Escape means Cancel and reaches the box before the window (`Blizzard_StaticPopup_Game/GameDialog.lua:3`, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1190`). Neither `multiple` nor `exclusive`: the second would close an open question of the game, such as looting an item that binds (SP:341, 988).
**The box belongs to the entry, not to a row.** The entry's own table goes in as `data`, the fourth value of `StaticPopup_Show` (SP:309, 407), and comes back in `OnAccept` (SP:731). There, look for that same table in the saved list and remove it. Not found: do nothing. Never keep a number or a row: rows are reused, and Reset moves every entry down. While the box is open:
- **Reset saves a session:** the box stays and still means its entry. The new one appears behind it as usual. **X of another entry:** the same box, now for that entry. The game cancels the first question itself (SP:380-383).
- **Its entry is gone, or the history closes** (X, History, Escape, interface hidden): the box closes (`StaticPopup_Hide`, SP:450) and nothing is deleted. Today only this box removes entries.

## The tracker window
**History:** `ns.createButton` with `HISTORY` (GS:11144), text + 28 wide, right end of the content, at least 16 from Reset. The row then needs main button + 8 + Reset + 16 + History: English fits the 252, in the mockup German needs about 310 and Russian about 262. Never disabled. While the history is open it stays pressed in, exactly as Tracker does on the bag panel. The history stays open when the tracker closes.
**Added, pointing at Reset** while it can be pressed: `GameTooltip`, `ANCHOR_BOTTOMRIGHT` of the button (used in `Blizzard_LFGUtil/Shared/LFGInvitePopup.xml:59`), below the window, so that it covers no amount. First line `GameTooltip_SetTitle`, white: "Ends the session and saves it to the history." Second line `GameTooltip_AddNormalLine`, gold: the same text as "what is left out" (`Blizzard_SharedXML/SharedTooltipTemplates.lua:128, 142`). Not the button's own `tooltipText`, which has one line only (`Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:229-233`). It goes with the click, because the click disables the button. The XP tracker has the same tooltip with its own words: "Ends the session." and "XP sessions are not saved yet." (ours, `design.md` of `track-xp`, decision 13).
**Added, the note line after Reset** (font, color and place as tracker): **saved** "Saved to the history." **Less than 60 counted seconds** "Not saved: under one minute." **Otherwise, Total 0** (no loot, none with a price, price still missing, hidden, or not counted in this language) "Not saved: nothing was counted." **Otherwise, Gold per Hour 0** (4 copper in 8 hours) "Not saved: under 1 copper per hour." All ours. It stays until the next Start, also after closing and opening, a new Text Size and colorblind mode, and is not kept over `/reload` or logout. Measure all four with the other notes: the longest is about a tenth wider than "Some loot could not be counted." and fits the window at 200%. No motion, no color, no sound of its own.

## Motion and sound
Only the flash: strip from alpha .20 to 0 in 0.3 s, `OUT` (`ns.createFade`). Bars never glide (`Enum.StatusBarInterpolation.Immediate`): the list reuses its rows while scrolling. Opening `IG_MAINMENU_OPTION_CHECKBOX_ON`, closing with History or X `IG_MAINMENU_QUIT`, as tracker. The dialog has the game's own sounds.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Thin bar 8 high: clean ends, gold and gray easy to tell apart | Open with three or more entries | Background `UI-HUD-CoolDownManager-Bar-BG` |
| Strip and X follow when the wheel moves the list under a resting pointer. X easy to find at alpha .5, else .75 | Scroll with the pointer on the list | Check `IsMouseOver()` again after `OnScroll` |
| Delete in and after a fight, no "action blocked", also in a later dialog of the game | Delete, then delete an equipment set or a macro | Report it |
| Opens beside a tracker that was never dragged, and where it was left after dragging | Fresh settings. Then drag, close, open, `/reload`, open | Save the place in `BaggregateDB` |
| **Added:** the tooltip of Reset covers no amount and is gone after the click. The notes after Reset at 200% do not widen the tracker | Point, press. Start and Reset at once, then after a minute without loot | Tooltip: `ANCHOR_RIGHT`. Note: "Not saved: 0 per hour." for the longest |
| Light, lines, colorblind mode, German client. At 200% on top of the bag panel, which must not shine through | Beside the tracker, with bags open | Correct this sheet |

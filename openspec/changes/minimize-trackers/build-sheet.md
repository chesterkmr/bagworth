# Build sheet: small trackers and the entry at the minimap

Approved by the owner on 2026-12-24. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. "Scaled 14" is `TextSizeManager:GetScaledValue(14)`. Paths are below `Interface/AddOns/`, build 1.60.1 (71542). SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates`, TM = `Blizzard_TimeManager/Mainline/Blizzard_TimeManager`, TT = `Blizzard_SharedXML/SharedTooltipTemplates.lua`, AC = `Blizzard_Minimap/Mainline/AddonCompartment.lua`, GS = `GlobalStrings/enUS.lua` and AI = `AtlasInfo.lua` of the dump. "As gold", "as XP" = as in the build sheets of [track-earnings](../track-earnings/build-sheet.md) and [track-xp](../track-xp/build-sheet.md). Nothing here was run in game.

## Parts
| Part | Made of | Place, size |
|---|---|---|
| Minimize and Maximize, large and small window | `MaximizeMinimizeButtonFrameTemplate` (SUP.xml:1070, SUP.lua:672), as on the world map (`Blizzard_WorldMap/Blizzard_WorldMap.xml:113`). Atlases `RedButton-Condense`, `RedButton-Expand`, each with `-Pressed`, light `RedButton-Highlight` (AI:2506-2515). No CVar | 28 by 28 on Forever (`Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:7`), size not set by us. `RIGHT` at `LEFT` of the X, 0, 0, as the spellbook (`Blizzard_PlayerSpells/Camelot/Blizzard_PlayerSpellsFrame.xml:18`). Frame level 510 as the X |
| Title | As gold and XP, now `SetTitleOffsets(58, -52)` (`Blizzard_SharedXML/PortraitFrame.lua:25`) instead of 30, -24. Same middle as before, never under the new button | Both windows, both forms |
| **Small window** | The same frame. Everything below the clock is hidden: bar box, note line, rows, divider, Start / Pause / Resume, Reset, History. Border as before; after the new height `NineSliceUtil.UpdateCornerCropping` (`Blizzard_SharedXML/NineSlice.lua:263`), which `ns.fitWindow` calls | See "Layout" |
| Pause and play, small window only | A button with the art of the game's stopwatch: `Interface\TimeManager\PauseButton` (TM.lua:555), `Interface\Buttons\UI-SpellbookIcon-NextPage-Up` (TM.xml:337), light `Interface\Buttons\UI-Common-MouseHilight`, `ADD` (TM.xml:338). Play has `-Down` and `-Disabled` (`Blizzard_Calendar/Mainline/Blizzard_Calendar.xml:281`). Pause has no pressed picture: vertex color .6 while pressed (ours) | 32 by 32, left edge 12 from that of the frame: the art is empty 6 at the left, so what is seen starts at the content edge, 18, and is 24 by 23. Middle of its height = middle of number and clock together |
| "Paused", small window only | One text to the right of the clock | 8 after the clock's box, same middle. The clock does not move |

## Layout of the small window
| From top to bottom | Height | Gap above |
|---|---|---|
| Title bar, number, clock. Then 14 to the edge | 20, scaled 24 + 2, scaled 14 + 2 | 0, 8, 0 |

**252 wide, 84 high,** at 200% 122 high. The large ones are 254 (gold) and 333 (XP), at 200% 352 and 451. **As wide as the large window,** always: 200% gold 371, XP 315 (German 439, Russian 414). So both forms are measured together, as today, plus one more text: clock box + 2 x the larger of 8 + "Paused" and 38, which is the button with its gap. The clock stays in the middle, so each side needs room for one of them only. English at 200%: 216. It never decides in English, German or Russian. **Never lower than 80,** the border's corners need it.

## Text in the small window
| Text | Font object | Color | Wording |
|---|---|---|---|
| Title, number, clock | As in the large window, same place | same | same, also in colorblind mode |
| Paused | `GameFontHighlight`, 12, grows half as fast | white | `QUEUED_STATUS_SUSPENDED` "Paused" (GS:17929) |
| Level 60, in place of the clock, centred | as Paused | white | `GUILD_RECRUITMENT_MAXLEVEL` "Max Level" (GS:10775) |

## States of the small window
| State | Changes |
|---|---|
| Running / first minute | Light on, pause sign / the same, number "--" |
| Paused, also after login | Light off, play sign, "Paused". Three signs without color |
| No session | No light, "--" and "--", play sign |
| XP at level 60 | No light, "Max Level", play disabled. Number of the last session or "--" |
| Pause and play | Do exactly what Start, Pause and Resume do, with their sounds as gold. **No Reset:** it ends the session and stays in the large window |

No flash and no motion in the small window. Switching has no motion either, as in the game. Sound: the template plays `IG_MAINMENU_OPTION_CHECKBOX_ON` both ways; add none.

## Place
- **Switching keeps the top left corner and the width,** so the button stays under the mouse. The window comes to the front (`Raise()`). No other window moves; a large one may cover one below it.
- **At the lower screen edge** the growing window goes up as far as it must. How far is remembered per window, and Minimize brings it back by exactly that. Dragging the large window forgets it.
- **History:** no small form. Escape closes it, and nothing in it changes while farming. **Never dragged:** the rule in track-xp, "Place", with two changes. A small window is placed as if it were large. **Upper edges in line instead of lower ones.** 1365 by 768: gold 16-268, 257; XP 276-528, 257 (was 178); history 536-840, 257 (was 139). 1920 by 1080: all at 413.
- **Kept per character and tracker,** at every click: open or closed, small or large, how far it was pushed up. After login and `/reload` both come back like that, also without a session. The Gold and XP buttons, the commands and the minimap open the form used last. **First login after the update:** large, and open if there is a session, as today.

## Tooltips (`GameTooltip`, does not follow Text Size)
Line kinds: title white and larger (TT:128), gold (TT:142), white (TT:150), green (TT:154), two columns (TT:180), gap (TT:124). Hidden on leaving, dragging and hiding.

| Pointing at | Anchor | Lines |
|---|---|---|
| X, both forms | `ANCHOR_RIGHT` | Running: title "The session goes on.", gold "Open the window again with Gold on the bag panel." Paused or level 60: title "The session is kept.", the same gold line. **No session:** only "Open the window again with Gold on the bag panel." as title, wraps. XP: "with XP". The word is the client's own on that button: `BONUS_ROLL_REWARD_MONEY` (GS:2663), `XP` (GS:25903) |
| Minimize, Maximize | `ANCHOR_LEFT` | `HERO_TALENTS_COLLAPSE` "Minimize", `HERO_TALENTS_EXPAND` "Maximize" (GS:11121), used the same way in `Blizzard_PlayerSpells/ClassTalents/Blizzard_HeroTalentsContainer.lua:724` |
| Pause and play | as the small window | `START` "Start" (GS:22262), "Pause", "Resume" (as gold) |
| Small gold window | `ANCHOR_NONE`; `TOPLEFT` at `BOTTOMLEFT` of the window, 4, -4. Middle of the window in the lower half of the screen: `BOTTOMLEFT` at `TOPLEFT`, 4, 6 | Total as title with the amount, gold "Coins", `ITEMS` with amounts. Gap. White, **every** note that applies: "Some loot could not be counted.", "Shown after one minute.", "Coins: your share, whoever loots.", "Not counted in this language" or `RETRIEVING_ITEM_INFO` (GS:18751). No session: title "No session", white what Reset did, and "Not counted in this language" where only coins count |
| Small XP window | same | "To next level" as title with the time, gold "Rested". Gap. Gold "Total", "Kills", "Quests", "Other". Strings as XP. First minute: gap, "Shown after one minute." Level 60: without the first two, Total as title. No session: title "No session", "Rested"; at level 60 only "Max Level" |

The small window's tooltip is renewed by `UpdateTooltip` on our frame (`Blizzard_GameTooltip/Mainline/GameTooltip.lua:457`). Amounts as in the rows of the large window.

## Entry at the minimap
- **TOC:** `AddonCompartmentFunc`, `AddonCompartmentFuncOnEnter`, `AddonCompartmentFuncOnLeave` (AC:102-145), three global functions. Name and icon come from `Title` and `IconTexture`, which are there. **Left button: gold tracker, right button: XP tracker,** each opens or closes, with the sounds of the buttons on the bag panel. The list closes with the click.
- **Tooltip** at the entry, `ANCHOR_LEFT`, in the left half of the screen `ANCHOR_RIGHT`: title "Baggregate". Gap. Gold "Gold per Hour" with the number, white "Running" (ours) or `QUEUED_STATUS_SUSPENDED` with the time in full minutes, written as in the XP window. If it applies, white "Some loot could not be counted." Gap, the same for "XP per Hour". Gap. Green "<Click for the gold tracker>", "<Right-click for the XP tracker>", in the game's form (GS:1535). **No session:** "No session" in place of the number, no second line. **Level 60:** "Max Level" instead of "Paused", without a session in place of the number. Drawn once, on pointing; set no field on the game's entry.
- The number at the minimap is shown once one addon is in the list (AC:165-172). If it is hidden, the entry is gone; bag panel and commands still work.

## Chat line
After login, not after `/reload` (`PLAYER_ENTERING_WORLD`, `isInitialLogin`: `Blizzard_APIDocumentationGenerated/SystemDocumentation.lua:136`), only for a paused session whose window stays closed. Not for XP at level 60. `ChatFrameUtil.DisplaySystemMessageInPrimary` (`Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:297`), one line, no sound. Words of the buttons as in the X tooltip. **Gold:** "Baggregate: Your gold session is paused. Open it with Gold on the bag panel." **XP:** "Baggregate: Your XP session is paused. Open it with XP on the bag panel." **Both:** "Baggregate: Your gold and XP sessions are paused. Open them with Gold and XP on the bag panel."

## What this replaces
- `track-xp`, "Place" 1 and 2, and its specs for all three windows; `move-bag-panel/specs/session-history`: "lower edges in line" is now "upper". `track-earnings`, `track-xp`: "opens by itself after login" is now "as you left it". X without a tooltip: now with one.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Border whole at 84 high, no gap or double corner | Minimize | Gap below the clock 14 to 20, or `ButtonFrameTemplateNoPortraitMinimizable` (`Blizzard_SharedXML/Mainline/NineSliceLayouts.lua:56`) |
| Arrow and X level, no gap; title centred. The other arrow and its tooltip come at once under the resting mouse | Click twice without moving | Offset of the button. Show the tooltip from the click |
| Pause and play sharp at 32, the two not jumping against each other | Click it at 100% and 200% | 24 by 24 as the stopwatch, 15 from the left |
| Small window at the lower edge, Maximize, `/reload`, Minimize: back in its old place | Try it, also on the right edge | Keep the place of the small window instead of the distance |
| Entry: right click arrives, tooltip beside the list, not over it, gone after the click | List at the minimap, with and without other addons | `ANCHOR_BOTTOMLEFT`. Right click missing: Shift-click for XP, and the green line says so |
| Chat line after the login texts, not lost above them; not after `/reload` | Log in with a closed, paused session | One second later with `C_Timer.After` |
| Minimize, Maximize, pause in a fight, no "action blocked" | In a fight | Report it, no workaround |
| German says "Ausblenden" and "Einblenden" (hide, show) | German client | Our own word, "Verkleinern" and "Vergrößern" |

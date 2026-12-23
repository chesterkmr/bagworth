# Build sheet: move the bag panel to another side of the bags

Approved by the owner on 2026-12-23. `mockup.html` shows it and can be tried. Where the two differ, the numbers here win. **[design.md](design.md), "Where this departs from the sheet", wins over both:** plain frames instead of `NineSliceCodeTemplate`, lining up by the right edge of the bags, a panel that steps aside when an amount makes it too wide, and a drag without bags that is cut off keeps its place. Sizes in UI units. The panel itself is unchanged: [show-bag-value](../show-bag-value/build-sheet.md), its three buttons: [track-xp](../track-xp/build-sheet.md). Paths are below `Interface/AddOns/`, build 1.60.1 (71542). SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates`, EM = `Blizzard_EditMode/Shared/EditModeSystemTemplates`, CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`, TT = `Blizzard_SharedXML/SharedTooltipTemplates.lua`, FA = `Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. Nothing here was run in game. Colors and edges marked "measured" were read from the art files of this build.

## Parts
| Part | Made of | Place, size |
|---|---|---|
| Grip | **The whole panel** outside its three buttons, left button, as the other windows of the addon. Rows only listen to mouse movement, so a drag can start on them | |
| Title bar | `PanelDragBarTemplate` (SUP`.xml:1628`), the game's own bar for dragging, for example on the color picker. `showCursorOnHover` on | Panel's upper edge, full width, **24 high**, above `TitleContainer` (level 510). Takes left drags and right clicks |
| Cursor | `UI_MOVE_CURSOR` (SUP`.lua:1630`), then `SetCursor(nil)`. If it stays the normal one: `Interface\CURSOR\UI-Cursor-Move.blp` (`Blizzard_PTRFeedback/Blizzard_PTRFeedback_Frames.lua:919`) | Over the title bar, and everywhere while the panel is carried |
| **Blue place** | Own frame, child of `UIParent`, `NineSliceCodeTemplate` (SUP`.xml:367`) with `NineSliceUtil.ApplyIdenticalCornersLayout` (`Blizzard_SharedXML/NineSlice.lua:156`), kit `editmode-actionbar-highlight` (EM`.xml:14`, AI:6592-6611). Looks as in Edit Mode, whose own layout (EM`.lua:3304-3315`) is local: corners 8 outside the filling | Around the landing place of the panel: 4 inside its left edge, 0 at the right, 3 above the top, 2 below the bottom. That is where the metal ends (measured), and the 2 wide line stands just outside it. Strata `MEDIUM`, raised at the start of the drag |
| Its look | From the art (measured): line outside #27BFFF, inside #CBF0FF, filling #96E0FF at half alpha. No tint | |
| Dark ground (ours) | One black texture under it, alpha .4 | 3 larger than the blue place on every side |
| Panel while carried | Unchanged and opaque, strata `HIGH`, so above bags, bank and blue place. Then `MEDIUM` again | Clamped to the screen |
| Light after landing | The same blue art without the dark ground, on a frame of the panel above its title | As the blue place |
| Tooltip | `GameTooltip`, `SetOwner(titleBar, "ANCHOR_TOP")`. It does not follow Text Size | Above the title, covers nothing of the panel |

## Places
| Side | Held at | Panel's edge to the bags |
|---|---|---|
| Left (as today) | lower right corner | 11 left of the lowest window of the leftmost column, lower edges in line |
| Above (as today) | lower right corner, or lower left | 8 above the highest window of the leftmost column, outer edges in line |
| Right | lower left corner | 11 right of the lowest window of the rightmost column, lower edges in line |
| Below | lower right corner, or lower left | 8 below the lowest window of the leftmost column, outer edges in line |

- 11 and 8 are the game's gaps between two bags (CF:1400, 1404). **Outer edges:** the right ones while the middle of the bags is in the right half of the screen, else the left ones, as the game does for item tooltips (CF:1624).
- **The buttons never move when a row comes or goes.** Left, above and right: the lower edge is fixed, the panel grows at the top. **Below, the frame always has the height of six rows and the loading note:** 333, at 200% 425. Content from the top, buttons at the bottom, free space between them. So the upper edge stays at the bags and the lower edge stays too.
- **Room:** the whole panel is on the screen and touches no visible bag window and, while it is open, not `BankFrame`. Measured with the height it has now, below with the fixed height.
- **Which side:** the chosen one, else the first with room of left, above, right, below. None: above, held on the screen, covering the top of the bags, as today.
- **When it looks for a side:** on opening, when the game lays out the bags, when the bank opens or closes, on a new Text Size, on landing, on reset. A changed row never changes the side. At 768 height a fifth or sixth row can reach the top of the screen; then the panel is held there and covers the edge of the bags until the next opening.
- **Filter's menu** opens on the left as now. On the right when the panel stands right of the bags, or when the menu has no room on the left.

## Behaviour
| Moment | What happens |
|---|---|
| Title pointed at | Move cursor and tooltip at once. Rest of the panel as before |
| Picked up | Tooltip and row highlight go, Filter's menu closes. Blue place at the side the panel stands on. The panel is not placed by anything else until it is let go |
| Carried | The blue place is at the side **with room whose landing place is nearest**: middle of the carried panel to middle of the landing place. Looked at 20 times a second. It jumps, it does not glide |
| Let go, anywhere | The panel stands at the blue place at once. Another side than before: that side is the new choice. **The same side: the choice stays**, also while the panel has only stepped aside |
| Bags close, Escape or the interface hides while carried | The drag ends, the choice stays |
| Chosen side has no room | The panel is at the next side with room at once, no motion, no sound. The choice stays, and it goes back as soon as there is room. The tooltip says why |
| Right-click on the title | Forgets the choice: left again. Light and sound. Without a choice nothing happens, and the tooltip does not offer it |
| Bags moved by another addon | Same rules, with the real edges of the windows. Look once more one frame after the game's layout: such an addon may move the bags after us |
| No bag window of the game (bag addon, or `/baggregate` with closed bags) | Opens in the middle as today. Can be put anywhere, no blue place. Remembered with its lower left corner, for all characters, held on the screen. Right-click: middle again |

**Saved** in `BaggregateDB`: one word for the side (`above`, `right`, `below`; nothing means left) and, apart from it, the place without bags. Never an offset from the bags.

## Text (all ours, English)
| Line | How | Wording |
|---|---|---|
| First, always | `GameTooltip_SetTitle` (TT:128), white | "Drag to another side of your bags" / without bags "Drag to move" |
| Only while the chosen side has no room | `GameTooltip_AddNormalLine` (TT:142), gold | "Does not fit on the left at the moment." / "Does not fit above at the moment." / "Does not fit on the right at the moment." / "Does not fit below at the moment." |
| Only with a saved choice | `GameTooltip_AddInstructionLine` (TT:154), green, in the form of "<Right-click for settings>" at the bank (GS:1535) | "<Right-click to reset>" |

Not "No room left of your bags": it reads as if the bags were full.

## Motion and sound
- **One motion:** the light on the panel fades from alpha .6 to 0 in 0.3 s, `OUT` (`ns.createFade`), after landing and after a reset. All numbers stay readable. The panel never glides: Edit Mode does not either, and the blue place has already said where it goes.
- **Sound:** picking up, carrying and landing none, as Edit Mode and chat windows. Reset: `IG_MAINMENU_OPTION_CHECKBOX_OFF` (`Blizzard_SharedXML/Mainline/SoundKitConstants.lua:49`), as the Reset buttons of the other windows.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Move cursor over the title, gone afterwards. Also with an item on the cursor and at a vendor | Point at the title, leave it | The texture above. With an item on the cursor: no cursor change |
| Blue place: line just outside the metal, seen on snow, at night, over water | Edit Mode shows the same art. Then drag | Move the four edges. Dark ground at .55 |
| First moment of a drag: no jump. After `/reload` and a new login the panel is where it was chosen | Drag, `/reload`, other character | Try `alwaysStartFromMouse` of `StartMoving` (FA:1548), what it does is not confirmed. Tell the client not to keep the place itself: `SetDontSavePosition` (FA:1228) |
| Dragging and reset during combat, no "action blocked" | In a fight | Report it, no workaround |
| Light after landing: a hint, not a flash | Drop it, right-click | From alpha .35 |
| Bank opens with bags open, bank closes | Bank, 1366 by 768 and 1920 by 1080 | |
| Below: the free space with one or two rows | With an addon that moves the bags | Leave Below out: with bags at the top the panel then goes left or right |
| Bags dragged by such an addon while the panel is open | Drag the bags to the left edge | Known limit: right again at the next opening or change of the bags |

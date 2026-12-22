# Build sheet: bag panel, direction "Purse"

Picked by the owner on 2026-12-22 from three directions. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units, colors as r, g, b, alpha from 0 to 1.
"VM" is `visual-means.md` in the design skill. Other paths are below `Interface/AddOns/` in the UI source it names, build 1.60.1 (71542). Nothing here was run in game.

## What differs from the first plan (accepted by the owner)
| Plan | Here | Why |
|---|---|---|
| Total is the last row, labelled "Total" | Large number at the top, labelled "Sell Price". The word "Total" is not used | It is what the player opens the bags for |
| Filter button top right | Bottom left | The bottom edge is fixed, so the button stays under the mouse when a row disappears |
| Menu opens at the mouse | Opens left of the panel | The rows stay in view while boxes are ticked |
| No hint that rows are switched off (assumption 4) | The button then shows six marks, flat for off | A choice made weeks ago is easily forgotten. No amount is shown |
| Text rows | Bar with each quality's share, and the icon of the most valuable stack per row | Answers "what makes up the money" without reading |
| One money text per row | One column each for gold, silver and copper | Coins line up, and a zero leaves a gap |
| Tracker button below the total | Bottom right, in line with Filter | Nothing moves when `track-earnings` adds it |

## Frame and layout
Own plain frame, own flat textures (VM "Drawing"). No Blizzard frame art. All gaps come from 4, 8, 12, 16: at most 8 inside a group, 16 between groups.

| Part | Position and size | Look |
|---|---|---|
| Panel | At least 236 wide. Grows to the widest of number, rows, buttons. 251 high with four rows. Content starts 13 from every edge: 1 border and 12 | Vertical gradient .173, .137, .102 (top) to .082, .067, .051, alpha 1 |
| Border | 1 black outside, 1 inside it. Along the top edge 2 high | Inside .788, .631, .353, .5. Top: horizontal gradient .941, .776, .412 to .478, .353, .141 |
| Light behind the number | From the top edge, 64 high, 2 in from the sides | Vertical gradient .878, .690, .314, alpha .20 to 0 |
| Label, number | Label at the top of the content, number 4 below it | Large part, then the smaller coins, all 8 apart, on one baseline |
| Bar | 8 below the number, 10 high: groove with 8 high fill inside | Groove .027, .024, .020 with a 1 wide outline, white at .10 |
| Rows | 16 below the bar, or below the loading note, which sits 4 below the bar. Row height: the larger of 28 and text height + 8. No gap between rows | |
| Buttons | 16 below the rows. Height: the larger of 24 and text height + 12. 8 padding left and right | Filter left, right side free for Tracker |

Place: left of the bags with a gap of 11 as planned. Above them with a gap of 8 (`CONTAINER_SPACING`, `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:25, 1404`). With `/baggregate` alone: bottom edge 400 below the top of the screen, centred. **Always anchored at the bottom edge**, so it grows upward.

## Text
| Text | Font object | Color | Wording |
|---|---|---|---|
| Label | `UserScaledFontGameNormalSmall` (10) | .816, .682, .447 | `SELL_PRICE` |
| Number, largest coin | `GameFontNormalHuge3` (25, `Blizzard_Fonts_Shared/Shared/FontStyles.xml:302`), height set to the scaled 25 as in VM "Text" | 1, .827, .420 | `GetMoneyString` of the largest coin that is not zero |
| Number, other coins | `UserScaledFontGameHighlightLarge` (16) | 1, .957, .863 | `GetMoneyString` of each, zero left out |
| Quality name | `UserScaledFontGameHighlight` (12) | .851, .796, .706, pointed at: white. Never the quality color: Rare is too dark to read | `ITEM_QUALITY0_DESC` to `5_DESC` |
| Row amounts | `UserScaledFontGameHighlightRight` (12) | 1, .957, .863 | `GetMoneyString(part, true)` for gold, silver, copper. Zero stays empty |
| Loading note | `UserScaledFontGameHighlightSmall` (10) | .851, .796, .706 | `RETRIEVING_ITEM_INFO` |
| Sentences | `UserScaledFontGameHighlight` (12), wraps | .851, .796, .706 | "Your bags are empty." / "Nothing in your bags has a vendor price." / "Every quality in your bags is switched off." |
| Button | `UserScaledFontGameHighlightSmall` (10) | see Buttons | `FILTER`. Later "Tracker" (ours) |

Each amount column is as wide as its widest text, 8 apart. At least 16 between the longest name and the gold column. Lowest text contrast in the mockup: 5.0 to 1. Passing whole coins to `GetMoneyString` returns only that coin (`Blizzard_SharedXML/FormattingUtil.lua:72`), so letters in colorblind mode work by themselves.

## Bar, rows, states
- **Bar:** one `StatusBar` per row, all the same size and place, range 0 to 1. Each shows its own share plus all shares above it, and the first row's bar lies on top. A 2 wide line in groove color ends every bar except the last. Every share is at least 3%, then all are scaled to 1. Texture `Interface\TargetingFrame\UI-StatusBar` (`Blizzard_UnitFrame/Mainline/UnitFrame.lua:425`), tinted with `ColorManager.GetColorDataForItemQuality`, white if that returns nothing.
- **Icon:** 24 square, 8 before the name. Behind it a 24 square in the quality color, the item icon on it at 22, both cut with `Interface\Common\common-iconmask` (VM "Item icon"). It shows the stack worth most in that row; on a tie the first one in the bags.
- **Row pointed at:** at once, from 8 left to 8 right of the content: horizontal gradient white .17 to .05, a 3 wide strip in the quality color at the left, name white. The other parts of the bar drop to 32% brightness. Change the color, not the alpha: the bar below would shine through. Rows are not clickable.

| State | Changes |
|---|---|
| Some loading | Number in 1, .957, .863 at alpha .65, coins included. The bar ends 26 earlier; there an empty box 24 wide, .200, .176, .149, outline .490, .451, .392. Note below |
| All loading | No number, no rows. The empty box fills the bar. Note below |
| Empty, no price, all switched off | No number, no rows. Groove stays empty. Sentence 16 below it |
| Very large, 200% text | The panel gets wider, nothing is cut. 413 wide in the mockup with both |

## Buttons
| State | Fill | Border 1 | Text |
|---|---|---|---|
| Rest | white .07 | white .14 | .851, .796, .706 |
| Pointed at | .878, .690, .314, .24 | .878, .690, .314 | white |
| Pressed, or menu open | .047, .039, .031 | .553, .424, .188 | white, moved 1 right and 1 down |
| Disabled (later buttons) | none | white .08 | .580, .545, .494 |

- **Marks:** only when a quality is switched off. Six, 4 wide, 4 apart, 8 after the word. On: 10 high in the quality color. Off: 2 high at the bottom, .553, .522, .478.
- **Menu:** the game's checkbox menu, six quality names. The button is a `DropdownButton` without a template (`Blizzard_Menu/DropdownButton.xml:3`) with `SetupMenu` and `SetMenuAnchor` (`DropdownButton.lua:237, 170`), so the menu's bottom right corner meets the panel's bottom left, 4 apart. A second click closes it. Blizzard's damage meter builds on the same bare button (`Blizzard_DamageMeter/DamageMeterSettingsDropdownButton.xml:3`).

## Motion and sound
- **Amounts change while the panel is open:** the bars glide with `ExponentialEaseOut`. The client sets the speed; the mockup shows 0.25 s.
- **The total changes while the panel is open:** the new number is there at once. Behind it a light in 1, .827, .420 fades from alpha .25 to 0 in 0.3 s, `OUT`. It reaches from the top of the number, where it is clear, down to the bar, where it is strongest, 2 in from the sides. Not while items load.
- **Opening, closing, pointing:** no motion. **Sound:** only what the menu plays itself (`Blizzard_Menu/MenuVariants.lua:64, 68`).

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Bar: gloss and tint, clean edges between the parts, speed of the glide | Sell an item with the panel open | Atlas `UI-HUD-CoolDownManager-Bar` (VM "Atlases"). Glide too slow: `Immediate` |
| Number: both sizes on one baseline, coins sit right | Text Size 100% and 200% | One named offset for the smaller coins, times the text scale |
| `common-iconmask` on a 24 icon, `UserScaledFont*` in our own window | Open the bags, change Text Size | Square icon, edges cut off like `Blizzard_DamageMeter/DamageMeterEntry.xml:14`. Fonts: the fixed twins, scaled like the number |
| Menu opens left of the panel | Beside the bags, above them, at the left screen edge | `MenuUtil.CreateCheckboxContextMenu` at the mouse, as first planned |

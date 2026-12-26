# Build sheet: the price row above the bags

Design "Price in the middle", picked by the owner on 2026-12-26, then refined. `mockup.html` shows it and can be tried. Where the two differ, the numbers here win. Sizes in UI units at size 100%. Paths are below `Interface/AddOns/`, build 1.60.1. CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame`, S = `Blizzard_Settings_Shared/`, DB = `Blizzard_Menu/DropdownButton.lua`, TT = `Blizzard_SharedXML/SharedTooltipTemplates.lua`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. "Options" = build sheet of `add-options-page`. The rule of the layout was tried in the mockup with 22,464 combinations of width, size, Text Size, sums and signs: nothing overlaps or is cut. Nothing here was run in game. **It replaces the bag panel.** It highlights and prices, it hides nothing and keeps nothing switched on. Round means point, square means click.

## Parts
| Part | Made of | Place, size |
|---|---|---|
| Row | Plain frame of ours, child of `UIParent`, strata `MEDIUM`, takes the mouse so that no click falls through. In `UISpecialFrames`. No title, no X | As wide as the bags, height from the rule below |
| Plate | `common-dropdown-bg` (AI:3473), the game's menu background, alpha 1 instead of .925 (`Blizzard_Menu/Mainline/MenuTemplates.lua:51-60`) | 10 beyond the row left and right, 3 above and below, as there |
| Light behind the price | `UI-Character-Info-ItemLevel-Bounce`, no tint, as in the bag panel | The middle, all of it |
| Sign | Plain frame, `EnableMouseMotion` only, no click. All circles are the file of the signs, `Interface\CharacterFrame\TempPortraitAlphaMask` | 24 wide, as high as its line, no gap to the next one. Circle of 20 in its middle |
| - of a type | Circle 20 in .29, .26, .22, on it 18.5 black, then the picture of `Signs.lua` times 1.32. Left over: circle 18.8 in .8, black check. BoE: "BoE", `NumberFontNormal` at 10. Soulbound: the padlock, 11 by 13.75 | |
| - of a rarity | Black 20, ring 18.8 in the quality color, black hole on it. Common times .85, so that the sum stays the brightest. **Not times .7 as in `Signs.lua`:** Poor would look like a faint sign | **Hole 13.6, 11.6, 9.4, 7, 4.2, none**, from Poor to Legendary |
| - pointed at | White circle 23.6 and black 20.8 below everything | |
| Gear | `DropdownButton` of ours without a template. Pictures `common-dropdown-a-button-settings-shadowless`, `-hover-`, `-pressed-`, `-pressedhover-`, `-open-` (AI:3618-3624; used in `Blizzard_DamageMeter/DamageMeterSettingsDropdownButton.xml:5-10`) | 24 by 24, always at the right end |

## The rule
W = width of the row in its own units. L, R = number of signs left and right. t = Text Size (`ns.scale`). n = price lines, now 1.
| Step | |
|---|---|
| 1. Need | The widest of: the sum of everything in the number font, "Sell Price", and the names of all signs that are in the row. Plus 4. With n = 2 also the names of the prices + 6 |
| 2. Beside | For 1, then 2, then 3 lines of signs: middle = W - 36 - 24 x (L / lines + R / lines, each rounded up). **The first that is at least as wide as the need counts** |
| 3. Above | If none is: price on top, W - 8 wide, 2 from the upper edge. Below it lines of (W - 34) / 24 signs, rounded down. All signs in one line if they fit, types left, rarities right, else first the types, then the rarities on a new line. Letters grow only as far as the width allows, never smaller than they are at size 100% |
| Height | Beside: the largest of 36, 24 x lines + 4, and (12 + 18n) t + 6 (+ 4 with n = 2). The lines of signs share it. Above: (12 + 18n) t + 10 + 24 x lines |
| Places | Beside: types from x 4, rarities end 32 before the right edge, gear 4 before it, in the middle of the height. Above: gear at the end of the first line of signs |
| When | On opening, and when the bags, a setting, Text Size, colorblind mode or a **larger** sum need it. **Never while pointing, never back while open** |

At first: 12 signs, one line, 36 high, middle 106. Two lines (52) from 1,000 gold on, from 13 signs on, from size 110% on, or from Text Size Large on. One separate bag: 88. All 19 signs fit everywhere.

## The middle
| Text | Font | At rest | Pointing |
|---|---|---|---|
| Name, 12 high | `BaggregateFontNormal` with height `ns.scale(10)`, gold | `SELL_PRICE` | Name of the sign |
| Sum, 18 high | `NumberFontNormalLarge`, `SetFontHeight(ns.scale(15))`, white | `GetMoneyString(sum, true)` of everything | of the group |
| Word instead of a sum | `BaggregateFontHighlight` 12, white. Too wide: smaller, down to 10 | "Bags are empty" / `ITEM_UNSELLABLE` "No sell price" (GS:13064) | `ITEM_UNSELLABLE` / "None in your bags" |
| Loading | | Some: name is `SEARCH_LOADING_TEXT` "Loading..." (GS:19034), sum at alpha .65. All: "Sell Price", the word "Loading..." at .65, all signs faint | Name of the sign, sum at .65 |

**Later, a second price (not in this change).** One more line of 18 below the first, and both get a name in front, gold 10: `BATTLE_PET_SOURCE_3` "Vendor" (GS:1707) and "TSM". Names begin in one column, sums end in one, 6 between. The name above stays. A missing price is a word as above. Without that addon there is one line and no name, as now. So build the middle as a list of prices with one entry, and let the rule count them.

## Signs
| Order | Name in the middle | Lights up | At first |
|---|---|---|---|
| Left | `AUCTION_CATEGORY_WEAPONS`, `ARMOR`, `BAG_FILTER_CONSUMABLES`, `BAG_FILTER_REAGENTS`, `AUCTION_CATEGORY_RECIPES`, `BAG_FILTER_QUEST_ITEMS` | The types of `ItemTypes.lua`. Quest items with those left over | in |
| | "Left over", class name 13 "Key", `HUD_EDIT_MODE_BAGS_LABEL`, "Other gray items", "Everything else", "BoE", `ITEM_SOULBOUND` (GS:13046) | Left over, BoE and Soulbound: exactly the items that show the check, the word, the padlock, also while Item signs is off | out |
| Right | `_G["ITEM_QUALITY" .. q .. "_DESC"]`, Poor to Legendary | All items of the rarity, with or without a price | in |

- **Too long:** a name wider than 102 at 10 takes the class name (`C_Item.GetItemClassInfo`). In the dumps that is German "Verbrauchbare Gegenstände" ("Verbrauchbares") and Russian "предметы для заданий" ("Задание").
- **Fixed order, no moving about.** Fixed places are what makes the row fast. A sign that is taken out leaves no gap.
- **States:** rest. Pointed at: light ring, all others at .38, gear unchanged, bags as today with the look of Item highlight. None in the bags: .28, pointed at .6, bags stay as they are. All at once, no motion, no sound.

## Place and size
| Case | |
|---|---|
| Scale | That of the bags times Size, never below .75. W = width of the bags in that scale, so the row is never wider |
| Where | 8 above, left edges in line. Separate bags: above the first column with room, counted from the right |
| No room for the chosen size | The next smaller step that fits, down to 80%. The choice stays |
| **No room at all**, as with 128 slots | **Left of the bags, 11 beside, upper edges in line, in the form for 178.** No room there either: right. Else above, held on the screen, left edges in line |
| No bag window of the game | 430 wide, at its saved place. Dragged by the middle: `PanelDragBarTemplate` with move cursor, "Drag to move", "<Right-click to reset>", as today. Beside the bags the middle takes no mouse |
| Items in closed bags | `GameTooltip`, gold, without a title: today's sentences. 2 above the sign, left edges in line, for rarities the right ones. Row left of the bags: below the row |

## Gear
Click opens a menu above it (`SetMenuAnchor`, DB:170: `BOTTOMRIGHT` on `TOPRIGHT`, 10, 4), without room below it: checkboxes "Gold tracker" and "XP tracker", checked while their window is open, divider, `OPTIONS`. Entries as those of Filter today. A switched off tracker is not in it. Both off: the click opens the page at once. In a fight the chat line as today.

## Second page "Price Row"
`Settings.RegisterCanvasLayoutSubcategory` (S`Blizzard_Settings.lua:166`), below ours. Fonts, rows and controls as in Options, x and y from its corner.
| y | What | |
|---|---|---|
| 22, 50 | "Price Row", Defaults, line | As the first page. Asks: "Reset the settings on this page?", empty line, "Signs, size and opening with the bags go back to how they were at first." |
| 62 | Box 630 by 84 at x 17, `TooltipBackdropTemplate` | The row over combined bags with these settings and the sum of now, in its middle, no mouse. Higher than 80: smaller, so that it fits |
| 155, 190 | "Open with the bags", moved here from the first page. "Size" (`HUD_EDIT_MODE_SETTING_MINIMAP_SIZE`, GS:12245) | List with arrows: 80, 90, **100**, 110, 125, 150, `PERCENTAGE_STRING` |
| 225, 279 | Heading "Signs in the Row". 19 boxes, 29 apart, columns at x 47, 255, 463: 7 and 6 types, 6 rarities | Box 30 by 29, sign of 21 at 34, name from 61, 143 wide, two lines if needed. Names as above, but "Quest items left over" and `ITEM_BIND_ON_EQUIP` |
| 491 | Free: one heading and one row, to 571 of 601 | For the switch of TSM later |

**First page:** the heading becomes "Bags", everything from "Item signs" on moves up by 35. All settings of the new page count for the account and at once. `hiddenQualities` and `panelSide` go.
- **Tooltip of Size:** "Makes the whole price row larger or smaller, signs and letters. It never gets wider than your bags, so the signs may stand in more lines. Where there is no room above the bags, it is smaller than this. For the letters alone, use Text Size."
- **Text Size:** "For the letters in the price row, the trackers and both histories. The game's own setting is Text Scale under Accessibility." **Item highlight:** "How items stand out in your bags while you point at a sign of the price row." All other texts, that of the coin too: "price row" for "bag panel".

## To look at in the game
1. Plate on snow and at night: dark enough? If not, black at .6 below it. 2. The six holes side by side at an interface scale of 64%. 3. Gear sharp at 24 (its art is 27). 4. Sum of 999 gold beside 12 signs: 2 free on both sides. 5. Mouse across all signs: the bags never blink. 6. Size 80 to 150 over combined and separate bags. 7. 128 slots. 8. In a fight: point, open, use items. 9. German and Russian. 10. Page below ours: opens from the gear, "All Settings" resets it.

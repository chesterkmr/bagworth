# Build sheet: prices from TSM in the price row

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units at size 100%. Paths are below `Interface/AddOns/`, build 1.60.1 (71619). "Row sheet" = build sheet of `add-highlight-row`, "Options sheet" = that of `add-options-page`: everything not named here stays as they say. GS = `GlobalStrings/enUS.lua` of the dump, SC = `Blizzard_Settings_Shared/Blizzard_SettingControls`, AO = `Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua`. Heights were worked out with `RowLayout.lua` itself, text widths are estimates. Nothing here was run in game.

## When the second line is there
| TSM | How to tell | Row | Page |
|---|---|---|---|
| **Works** and the switch is on | Second value of `C_AddOns.IsAddOnLoaded("TradeSkillMaster")` (AO:322), and at least one test item has a price | Two lines | Tick, usable |
| Works, switch off | as above | **As today:** one price, no names, same height | No tick, usable |
| Not installed | `C_AddOns.DoesAddOnExist` false (AO:32) | As today | Gray, note 1 |
| Switched off | Exists, not loaded, `C_AddOns.GetAddOnEnableState(name, UnitGUID("player"))` is `Enum.AddOnEnableState.None` (AO:98, `Blizzard_AddOnList/AddonList.lua:17, 28`) | As today | Gray, note 2 |
| Not loaded | Exists, enabled, not loaded, for example out of date | As today | Gray, note 3 |
| **Runs without prices** | Loaded, but none of the test items has a price | As today | Gray, note 4 |
| **Keeps failing** | Five errors since the login or the last `/reload` | As today | Gray, note 5 |

**Test items:** 2589 Linen Cloth, 2770 Copper Ore, 2318 Light Leather, 2447 Peacebloom, with the price string `first(DBMarket, DBRegionMarketAvg)`, the same as for the line. All four are in the realm and in the region data of the app file of 2026-12-26. TSM loads its prices once at login, so the answer cannot change before the next `/reload`.

## The middle with two prices
The TSM line adds up everything that is not bound, not gray and has a TSM price, times its count. The rest adds nothing, so the line can be lower than "Vendor". There is no sum of both.
t = letters of the plan. S = the widest of: both sums of everything, both sums of every sign in the row, and at height 10 `ITEM_UNSELLABLE`, "No price", `SEARCH_LOADING_TEXT`. N = the wider of the two names. All in the fonts of the row sheet.
| Part | Font, color | Place |
|---|---|---|
| Name of what is shown, 12 high | `BaggregateFontNormal`, 10 t, gold | In the middle, as today. **Never moves,** whatever stands below |
| Two lines, 18 high each | | One block, N + 6 + S wide, in the middle of the middle |
| "Vendor", "TSM" | `BaggregateFontNormal`, 10 t, gold | **Left edges in line,** at the left edge of the block |
| Both sums | `NumberFontNormalLarge`, 15 t, white. Same size, none stands out | **Right edges in line,** at the right edge of the block |
| Word in place of one sum | `BaggregateFontHighlight`, 12 t, smaller down to 10 t if wider than S, white | Right edge as the sums |
| One word for both lines | as above | Alone in the middle of both lines, without "Vendor" and "TSM" |

- **Block and columns get wider for a larger sum,** by its rule (not while pointing), **but not narrower for a smaller one.** They start anew when the row opens, when a bag opens, closes or moves, or when a setting changes. So nothing but the numbers changes from sign to sign. This is new against the row sheet, where the columns followed the texts.
- **Need** for the rule: the widest of N + 6 + S, "Sell Price", the names of the signs, "Bags are empty" and "None in your bags". Plus 4, as today.
- **Block wider than the middle** (only over a separate bag at 150%): names and sums of both lines get smaller by the same factor.

| State | Name | Vendor | TSM |
|---|---|---|---|
| At rest / pointing | `SELL_PRICE` / name of the sign | Sum | Sum |
| Nothing with this price | as above | `ITEM_UNSELLABLE` "No sell price" (GS:13064) | "No price" |
| All vendor prices loading | `SELL_PRICE` | "Loading..." (GS:19034), alpha .65 | Its sum at .65. Nothing yet: "Loading..." at .65 |
| Some loading / pointing meanwhile | "Loading..." / name of the sign | Sum at .65 | Sum at .65, because items whose quality is not known yet are missing in it |
| Empty bags / none in the bags | as at rest / name of the sign | One word for both lines: "Bags are empty" / "None in your bags" | |

## Height
The rule of `RowLayout.lua` stays as it is, with `prices` 2 and the need above. The lower edge stays 8 above the bags, so the row grows upward and never over them. It changes only at login and at a click on the switch. No motion.
| 12 signs | One price | Two | |
|---|---|---|---|
| Combined, 100% | 36, from 1,000 gold on 52 | **54, up to 123,456 gold** | Signs in two lines from about 1 gold on. With less, or with empty bags, they can still stand in one, 54 high too |
| Combined, few signs or none | 36 | 54 | One line, block in the middle |
| Combined, size 80% / 150% | 29 / 78 | 43 / 114 | 150% and the largest sums: 114, 159 |
| Combined, Text Size 200% | 66 | 102 | The largest sums: 76, 130 |
| Separate bag, 100% / 80% / 150% | 88 / 70 / 204 | 106 / 85 / 216 | At 150% letters at 79% |

## Page "Price Row"
Below the signs, in the free place. Content ends at 571 of 601, no scroll bar. Everything above stays.
| y | What | |
|---|---|---|
| 491 | Heading "Prices in the Row" | As "Signs in the Row" |
| 545 | Switch, label "TradeSkillMaster (TSM)", about 137 of 196 wide | `addSwitch`. Account, at once, preview too. On until the player switches it off |
| Note | `GameFontHighlightSmall` 10, white, from 286 to 645, one line, two in longer fonts | Only when gray |
| Gray | Label `GRAY_FONT_COLOR` (SC`.lua:309-319`), box disabled: `checkmark-minimal-disabled` (SC`.xml:80-97`), box art without color | **The tick shows the player's choice, which is never changed.** Row and box still show strip and tooltip (`motionScriptsWhileDisabled`). A click on box or label does nothing, no sound |
| 62 | Preview | Two lines as in the row. Higher than 80 with its plate: smaller, as today. At 150% that is .98, at Text Size 200% .74 |

## Texts
| Where | Text |
|---|---|
| Names in the row | `BATTLE_PET_SOURCE_3` "Vendor" (GS:1707), "TSM" |
| No TSM price | "No price", ours. The game has no fitting word: `ITEM_UNSELLABLE` is "not for sale" in Russian |
| Tooltip of the switch, three paragraphs | "Adds a second line to the price row: the market value of your items, from the addon TradeSkillMaster." / "Left out are soulbound items, gray items and items without such a price. The auction house cut is not taken off." / "The prices come from TradeSkillMaster's desktop app. New ones count after you log in or /reload." |
| Notes 1 to 5 | "TradeSkillMaster is not installed." / "TradeSkillMaster is switched off in the game's addon list." / "The game has not loaded TradeSkillMaster. Its addon list says why." / "TradeSkillMaster has no prices. They come from its desktop app." / "TradeSkillMaster keeps failing. Type /reload to try again." |
| Question of Defaults | "Prices, signs, size and opening with the bags go back to how they were at first." |
| First page, tooltip of "Price row" | "Its signs, its prices, its size and whether it opens with the bags are on a page of their own." |
| Row and its tooltips | Nothing else. No logo, no icon, no link |

## Assumptions beyond the brief, and what the player loses or is not told
1. **TSM without prices: no second line,** instead of "No price" on every sign. Only the page says why. 2. The tick stays under gray, so a player without TSM sees a gray tick. 3. Two more reasons, "not loaded" and "keeps failing", stand beside the three of the brief.
4. The row is 18 higher and covers more of the minimap or the world. **Where 29 to 43 are free above the bags,** as with 121 to 130 slots at an interface scale of 100%, it stands left of the bags instead. Where 43 to 54 are free, it is one or two steps smaller. Nothing says so.
5. Text Size 200% over a separate bag: letters reach about 120% instead of 167%, because name and sum share the width. 6. At size 150% the row in the preview is narrower than at 100%, about 280 instead of 430, and its letters are no larger, because its box limits the height.
7. Poor and Soulbound always say "No price" at TSM. Only the tooltip of the switch says why, and nothing says which items have no price. 8. Nothing says whether a price is that of the realm or of the region, how old it is, or that an item "of the ..." counts as the one without suffix. 9. Both sums are pale while the game loads, although TSM's may be final. 10. Defaults switches the line on again.

## To look at in the game
1. The two lines beside 12 signs at 64% interface scale: "TSM" readable? 2. Mouse across all signs: only numbers change. 3. The real width of "Vendor" and of 999 gold: signs in two lines, 54 high. 4. German and Russian: "Торговец" is longer. 5. Tick and untick with open bags: the lower edge stays. 6. TSM switched off in the list, then removed: both notes. 7. The app's addon TradeSkillMaster_AppHelper switched off: note 4, row as today. 8. The gray tick beside a gray one of the game. 9. 128 slots. 10. TSM's terms for its data, which only the owner can read: whether they ask for a credit or a link.

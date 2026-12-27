# Build sheet: loot list, TSM in the gold tracker, and room in all windows

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. **What is not named here stays as in the build sheets of `track-earnings`, `keep-session-history`, `minimize-trackers`, `mark-dungeons`, `track-xp` and `keep-xp-history`.** Paths are below `Interface/AddOns/`, branch `forever`, read on 2026-12-27. GS = `GlobalStrings/enUS.lua`, AI = `AtlasInfo.lua` of the dump, CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`, SC = `Blizzard_Settings_Shared/Blizzard_SettingControls.lua`. t = Text Size, c = coins in a sum (`|T` in it, 0 in colorblind mode), k = height of its letters / 15. **Nothing here was run in game. The main session has looked at the mockup as a picture on 2026-12-27.**

## The choices, one recommendation each
| Choice | Recommended | Why |
|---|---|---|
| Where the loot stands | A window of its own, "Loot of This Session", one for running and saved sessions | It stays open beside the tracker, and beside the history it follows from row to row |
| Way from the tracker | Large: **a small list button in front of "Total",** where the row has an empty place. Small: none | No window gets wider. A fourth word button would cost 59. The small form is for a glance |
| Way from the history | **A click on the row.** A drag on it still moves the window, the X stays | One frame can take both, as the bag slots do (CF:1653, 1683, 1830) |
| Order, new lines while reading | **Newest first,** opens at the top. New ones **wait,** and "3 new" says so | As the history. Nothing in the list is touched, so neither lines nor tooltip can move |
| Values in a line | With TSM both, in two columns, their sums on top of the window. Time with seconds | Each column adds up to its sum. Several incomes fall into one minute |
| TSM in tracker and history | Line "TSM" below the number, row "TSM" below Total. Small: the line, Total in the tooltip. History: only the tooltip of a row | Word and order as in the price row. Best session and bars go by the vendor price |
| TSM comes in the middle | Second value at once, loot from before at its vendor price, with a note | The switch answers at once, and the sum stays full by its own rule |

## Tracker
**TSM is "on"** when `ns.getTSMState()` is "works" and the new switch is on. Ask at each measuring, and after a no also at each drawing. After a yes the second value stays until the next login, `/reload` or click on the switch, so the window never shrinks in a fight. Off: as today, plus the list button.
- **Line "TSM",** both forms, between number and time, 14 t + 2 high, all below moves down: "TSM" `BaggregateFontNormal` gold, 6 t, sum `BaggregateFontNumber` white, centered together, rounded as the number, "--" without one. **Row "TSM",** directly below Total, made as Total and as high. Both at alpha .65 while loading.
- **List button,** 20 by 20, in the middle of the place of the icon, art as the coin at the bags (`BagButton.lua`) in pieces of 6, 8, 6. On it **our own picture,** the game has none: three lines 8 by 2 at x 8, y 5, 9, 13, each with a dot 2 by 2 at x 4, `NORMAL_FONT_COLOR`. `SetHitRectInsets(-2, -2, -2, -2)`, does not grow, never disabled. Pointed at: the button's light, picture white. Pressed or open: `-Down`, picture 1 right and 1 down. Open, that is while the running session or "No session" is shown: also `CheckButtonHilight`.
- **English:** 269 by 254, small 84 high, **with TSM 294 and 100.** At 200% 395 by 352 and 122, with TSM 418 and 152. The buttons decide the width, as today. **Tooltip of the small form:** Total (white), gold "TSM", Coins, Items, notes. Minimap entry and chat line stay as they are.

## The window "Loot of This Session"
`BaggregateLoot`, made as the history: frame, margins (18 left, 12 right, 14 below), light, thin lines, list, scroll bar, X with our own handler, `UISpecialFrames`. No small form, not opened again after a login. **From the top:** title bar 20, gap 8, number 24 t + 2 (vendor sum, not higher than fits into R), with a TSM value the line "TSM" and 4 more, 12 t + 4, 10 t + 4 (saved: place with sign, then day, length, character, Incomplete, as in the history; running: "Running" or "Paused" in gold, then when it started), gap 8, heads 10 t + 8, thin line 8, **ten lines** each the larger of 24 and 14 t + 8, rounded up, thin line 8, gap 2, note 10 t, always reserved.
| In a line, from the left, on its middle | Made of | Width, and gap before it |
|---|---|---|
| Time | `BaggregateFontHighlightSmall` | Widest time |
| Icon | Item, or `inv_misc_coin_01`. `WhiteIconFrame` in the quality color, coins gold | 20 by 20, 10 |
| Name | `BaggregateFontNormal`. Quality color, white without one, coins gold. **Pointed at white,** because blue and purple get lost on the strip | At most 150 x (1 + (t - 1) / 2) with the count, then "...", 6 |
| "x3", from 2 on, never cut | `BaggregateFontHighlight` | 4 t |
| Vendor, then TSM | `BaggregateFontNumber`, exact, right-aligned. Words `BaggregateFontHighlightSmall`. Heads `BaggregateFontNormal` at 10 t, gold, right edges over the sums, only when there are lines | Widest of "88 88 88", all sums, words, head. 12, then 16 |
- **R** at least 256, window R + 48. English 361 by 392, 12 hours 380, **with TSM 447 and 466 by 412.** At 200% 590 by 578, with TSM 704 and 743 by 612. All lines are measured at opening, later only new ones. While open, columns get wider, never narrower.
- **Lines take mouse motion only,** so the window can be dragged by them. Pointed at: strip, for an item `GameTooltip:SetHyperlink`, `ANCHOR_RIGHT`. A price that arrives changes only its own line and the sums. **Over midnight** each day gets a line above its own ones: the day in gold, no strip.
- **New lines** come in and flash only while the list is at its top and the mouse is not on it. Else they wait while the sums go on. "3 new" stands left in the line of the heads: `minimal-scrollbar-small-arrow-top` 17 by 11 (AI:2408, `-over`, `-down`), 5, text gold 10 t. Pointed at: white with strip. 24 high to click. A click goes to the top and lets them in, with `U_CHAT_SCROLL_BUTTON`, the sound of the scroll bar. The flash, .3 s, is the only motion. Opening and closing sound as the history.
- **Opens** beside the window it was opened from (`ns.placeWindow`), until dragged; `ns.resetPlaces` knows it. The button or row whose loot is shown closes it, another one switches it. **Reset:** it shows the same session as a saved one, or "No session" if none was saved. Entry deleted, or tracker switched off: it closes without a sound.
- **Loading:** "Loading..." at .65 in both columns, sums on top at .65. **No vendor price** "No sell price", **neither** "No price", never a zero. **No TSM price** (coins, gray, bound, unknown, looted while TSM was off): the vendor value there too. **Name not known yet:** "Loading..." white at .65, border gray .7; icon, count, value stand. **No lines:** a sentence, 12, white, at most 240 t wide, in the middle. **Notes,** the first that applies: cut at 1,000, running during the update, TSM off for a part.

## Gold history, and the switch on the page "Baggregate"
- **History:** rows take clicks, the row whose loot is open keeps its strip. **Every row has a tooltip:** places, "TSM per Hour" (TSM on and a value saved), notes, green line (`GameTooltip_AddInstructionLine`, `Blizzard_SharedXML/SharedTooltipTemplates.lua:154`), a gap between two blocks. The XP history gets no clicks.
- **The page has no room:** it ends at 584 of 601, and a row needs 35. So the heading "All Windows" goes, and its group comes first, because it is for everything. Leaving out "Bags" would move "Item signs" up, whose tooltip needs 246 above it. **y:** Text Size 62, Preview 97, Window positions 159, heading Bags 194, Price row 248, Item signs 283, Item highlight 318, Preview 353, heading Trackers of This Character 415, Gold tracker 469, **TradeSkillMaster (TSM) 504,** XP tracker 539, end 565.
- **Switch:** child row, `GameFontNormalSmall`, 15 further right (SC:356-359). For this character, on at first, Defaults switches it on. Gray with the five notes of "Price Row", with the gold tracker off gray without a note. The one on "Price Row" rules the row only.

## Faults found, calculated with the widths measured for `space-price-row`
| Window, parts | Today | New |
|---|---|---|
| Gold tracker both forms, gold history: number against title and time | 5.7 too far right, 11.4 at 200% | `CENTER` at **-2 c k** |
| The same: last coin of a row against the end of line, bar, History | 1.7 beyond, 3.5 at 200%. In the history 3.8 and 2.1 from the arrows of the scroll bar | `RIGHT` at **-2.7 c k**, column told width + 1.4 c k. Also in the sample on the options page |
| Gold tracker: name against digits | On each other at 200% from about 1,000,000 gold, which one odd TSM price can bring | Gold column: the widest of 88,888 and what the rows show |
| Small gold tracker: number against its button | 14 at 200% with 88,888 gold, 2 once it is centered, on it from about 1,000,000 | Number not higher than leaves 8 free on both sides, in both forms, XP too |
| Both small trackers: time from 100 hours on against "Paused" | 1.3 apart, **5.3 on each other at 200%** | From then on the box of the time is as wide as "000:00:00" |
| Both histories: red X against the amount above | Coin 1.4, digits 2. At 86% .5 and 1 | X 12 by 12, .5 lower, click area stays 24 by 24 |
| Both histories: the sentences while the list has room | 9 left of the middle | 9 further right |

## Least distances, from edge to edge of what one sees
| From | To | Least |
|---|---|---|
| Coin or digit | Next column / name before it / end of the content | 8 / 16, in the list 12 / 0 |
| Number / time | Button of the small form | 8 / 12 |
| Time / main button / Reset / "Vendor" column | "Paused" / Reset / History / "TSM" column | 8 / 8 / 16 / 16 |
| Icon, list button | Name / next icon | 8, in the list 6 / 4 |
| Red X | Amount above / bar / facts | 1.9 / 2 / 10 |
| Line of text or coins / arrows of the scroll bar | The line above or below / everything | 3 / 5 |
| Exceptions: dungeon sign with its dark rim / yellow sign with its clear corners | Lines above and below | 1.8 / .9 |

Letters reach from .29 of their height above their middle to .43 below, tails to .63, digits .36 both ways, coins .4. **120,672 cases,** today and new, with the code of the mockup: six Text Sizes, six languages, 1 copper to 1,234,567 gold, with and without TSM, letters, loading, paused, 12 hours. New: none is nearer. The two XP windows were read and worked out by hand, not by the script. **No fault found in:** neighbouring coin columns, buttons in one line, notes, the line under Items, bars, facts beside the X, and all else in the XP tracker, which has no coins.

## Texts
| Where | Text |
|---|---|
| Title, and no lines | "Loot of This Session" / "Nothing looted yet." / "No session. Start in the gold tracker begins one." / "No list for this session. It was saved before Baggregate kept one." / "No list any more. Only the last 20 sessions keep theirs. The sum stays." |
| Notes | "Only the last 1,000 are listed. The sum counts all." / "Loot before the update is not listed. The sum counts it." / "TSM was off for some of the loot.", this one also in the tracker, after the first minute and before the group share, and in the tooltip of the row |
| Lines and heads | "Coins", "Coins, your share", `SEARCH_LOADING_TEXT` (GS:19034), `ITEM_UNSELLABLE` (GS:13064), "No price". `BATTLE_PET_SOURCE_3` "Vendor" (GS:1707) and "TSM", without TSM `SELL_PRICE` (GS:19083). "%d new". Time: `TimeUtil.BetterDate` with `TIMESTAMP_FORMAT_HHMMSS_24HR` or `_AMPM` (GS:22882, 22883) by `timeMgrUseMilitaryTime`, without the blank at its end. "Running", `QUEUED_STATUS_SUSPENDED`, "Started %s, %s" with day and time |
| Tooltip of the list button, hung as that of the small form | White "Loot of This Session", gold "Every coin and item, with the time on your computer's clock.", green "<Click to show>" or "<Click to hide>" |
| History, item | "TSM per Hour", "<Click for its loot>". Question if there are lines: "Delete this session and its list of loot?" Last line at an item: "No TSM price: counted at its vendor price." |
| Tooltip of the switch | "Adds a second value to the gold tracker, its history and the list of loot: what your loot brings if you sell at the auction house what has a price in the addon TradeSkillMaster, and the rest to a vendor." / "Soulbound items, gray items and items without such a price count at their vendor price. The auction house cut is not taken off." / "Each price is kept as it was when you looted the item. The best session always goes by the vendor price." |

## Assumptions, first what the player loses or is not told
1. Lines above 1,000, and those of all but the last 20 sessions of all characters together, are gone for good. The window says so only afterwards. 2. A Reset that saves nothing also loses the list. 3. Quest money, sales, mail, trades and auctions are in no line, and nothing says so. 4. While TSM is off, saved TSM values are out of sight, and what is looted then keeps its vendor price in the TSM sum for good. 5. One odd TSM price can make a TSM sum huge. It sets no record. 6. The computer's clock can differ from the one at the minimap. 7. Settings on the first page change places. 8. With TSM the tracker covers 40 more, small 16. 9. Settled by the main session: one line per message, no sums per item, no filter, no export; sums never come from the lines; `first(DBMarket, DBRegionMarketAvg)`, else the vendor price; price fixed at the loot; vendor price for best session and bars. 10. Item names in the quality color are an exception to our rule. Blue and purple reach 4 to 1 on this ground instead of 4.5, as elsewhere in the game; border and tooltip repeat the quality.

## To look at in the game
1. Tracker, list and history with coins: number in the middle, last coins in line with the bar. 2. Click and drag on a history row: a drag must not open the list. 3. Loot with the mouse on a line: tooltip stays, "1 new". 4. List button clear at 20, else 22. 5. Arrow beside "3 new" and X at 12: their clear margins are not measured. 6. 200%, German, colorblind mode. 7. Switch TSM off and on in a session. 8. An item right after a login. 9. TSM's own lines in the item tooltip next to ours. 10. In a fight: open, scroll, click, no "action blocked".

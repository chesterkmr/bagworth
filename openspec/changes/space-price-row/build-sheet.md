# Build sheet: a price row in which nothing touches

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in units of the row at size 100%. What is not named here stays as the build sheets of `add-highlight-row` and `add-tsm-prices` say, above all signs, words, fonts, heights of letters, pointing, menu and texts. Paths are below `Interface/AddOns/`, build 1.60.1 (71619). DOC = `Blizzard_APIDocumentationGenerated/`, GS = `GlobalStrings/enUS.lua` of the dump, SP = `Blizzard_Settings_Shared/Blizzard_SettingsPanel.xml`. n = prices, 1 or 2. t = Text Size.

## Measured in the owner's two screenshots of v0.0.13-alpha
1.2 pixels for one unit. The rule of today, played with these widths, puts every part within one pixel of both pictures.
| What | Measured |
|---|---|
| Plate `common-dropdown-bg`, inner side of its line, against the row | Combined, row 54 high: 3.4 below the upper edge, 8.4 above the lower one. Separate, 106 high: 4 and 10.4. **So its margins are not the same at each height, and no fixed number can make up for them** |
| Lower circles, light | The circles hang out by 4.9 (combined) and 4.4 (separate). The upper ones touch the line. The light behind the price sticks out 2 above and 7 below the plate |
| Sum of three coins | Drawn 8 beyond its right end and 4 right of its left end, as the client tells them. The cause is most likely the `2` in `UI-GoldIcon:%d:%d:2:0` (GS:5245, 10330, 19325): each coin is drawn 2 further right, and the told width does not hold all of it |
| Gear | The art is 17.5 by 16.7 in its frame of 24, and its middle **3 above** that of the frame. It is the art, not our place |
| Widths | Height 15: digit 7.5, comma or blank 4.1, coin with its gap 17.75 (the coin itself 12.8 by 12), so "197 17 89" is 114. Height 10: "Sell Price" 45.6, "Vendor" 35.5, "TSM" 21.1, capitals 7.2 high |

## Least distances, from edge to edge of what one sees
| From | To | Least | Today, at worst |
|---|---|---|---|
| Digits, coins, words | Circle of a sign | **12** | Overlap by 10 |
| Digits, coins, words, circles, gear | Thin line of the plate | **7** | Out by 9 |
| Circle | Circle of its group, across and down | **4** | 4 |
| Types / last circle of a line | Rarities / gear | **8** / **12** beside the price, **6** below it | 4 / 7 |
| Name above to first price / first to second price / "Vendor", "TSM" to their sum | | **4 / 5 / 8**, times the letters | 4 / 6 / 4 |
| Plate | Metal frame of the bag | **7** | 12 |
| **Exceptions** | The white light around the sign that is pointed at, to its neighbours. Marks above capitals, as in "É" and "Й", to the line | **2 / about 5** | 2 / 0 |

## Plate
Three layers of ours in place of the atlas, flat, with `SetColorTexture` (DOC`SimpleTextureBaseAPIDocumentation.lua:403`). Each is two rectangles, one shorter by 1 at both ends, the other lower by 1 at both ends, so that every corner lacks one unit. All six: `SetRoundLayoutToNearestPixel(true)` (DOC`SimpleScriptRegionAPIDocumentation.lua:701`, used on thin textures in `Blizzard_SharedXML/MarchingAnts.xml:41-47`).
| Layer, from below | Beyond the row on all sides | Color |
|---|---|---|
| Dark edge, for bright ground | 2 | 0, 0, 0 at .6 |
| Line, the bronze of the game's menus as measured | 1 | .57, .45, .29 |
| Ground | 0 | .05, .03, .025, solid |

**The light behind the price goes:** it told nothing. `ns.ROW_PLATE_OVERHANG` = 2. `SetClampRectInsets(-2, 2, 2, -2)` (DOC`SimpleFrameAPIDocumentation.lua:1193`, signs as in `Blizzard_PTRFeedback/Blizzard_PTRFeedback.lua:694`), so the plate stays on the screen.

## The rule, old and new
| | Old | New |
|---|---|---|
| Middle beside the signs, a and b = columns of signs left and right | W - 36 - 24(a + b), from 4 + 24a | **W - 60 - 24(a + b), from 15 + 24a** |
| It counts if it is at least | widest text + 4 | **widest text as drawn, see below** |
| Signs beside | From x 4, rarities end at W - 32. Lines share the height | **From x 5, rarities end at W - 35. Cells of 24 by 24**, all lines together in the middle of the height |
| Height beside | Largest of 36, 24 x lines + 4, (12 + 18n)t + 6 | **Larger of 24 x lines + 10 and (6 + 18n)t + 14**, rounded up |
| Middle above the signs | W - 8, from 4, 2 | **W - 14, from x 7, y 7 - 3 x letters**, (12 + 18n) x letters high |
| First line of signs below the price | (12 + 18n) x letters + 6 | **(7 + (6 + 18n) x letters, rounded up) + 10** |
| Letters there / signs in a line | `RowLayout.lua:73` / (W - 34) / 24, rounded down | The same, with W - 14 / **the same** |
| All in one line there | If types + rarities fit in it, else rarities on the next line | **If 24 x all signs + 40, and + 4 with both groups, is at most W.** Rarities end at W - 35. Else they stand **4 lower than the next line** |
| Height above | End of the last line + 4 | **+ 5** |
| Gear, frame of 24 | x W - 28, middle of its line | x W - 28, **3 lower** |

**Width of a sum as drawn.** c = coins in the text, that is `|T` in it, 0 in colorblind mode. k = height of its letters / 15.
| | Counts as | Anchor |
|---|---|---|
| One price | told width + 1.4 c k | `CENTER` at **-2 c k** from the middle of the middle |
| Two prices | told width + 2.7 c k, for the column too | `RIGHT` at the right edge of the block **- 2.7 c k** |
| Words | told width | As today, so words and coins end at the same place |
| Block of two prices | names + **8 t** (was 6) + column | In the middle of the middle, so centered below its name. `TEXT_PADDING` 3 becomes 0, because the room is free all round already |

## Place and heights
`GAP_ABOVE_BAGS` 8 becomes **12**, in both files: the new plate reaches lower than the visible one of today, and the metal frame of a bag begins 3 above its window. `GAP_BESIDE_BAGS` 11 stays. `HINT_GAP` 2 becomes **6**, so that the tooltip does not touch the plate. The row still never covers the bags.
| 12 signs, on the screen | One price: now, new | Two: now, new |
|---|---|---|
| Combined, 100% | 36 up to 9 gold, 52 from 10 on; **58** | 54; **58** |
| Combined, 80% / 125% / 150% | 29, 65, 114; **30, 73, 123** | 43, 68, 159; **45, 103, 174** |
| Combined, Text Size 200% | 66; **62 to 82** | 130; **130** |
| Combined, 19 signs | 52; **58**, large sums 82 | 76; **82** |
| One separate bag, 100% / 80% / 150% | 88, 70, 204; **98, 78, 219** | 106, 85, 212; **116, 93, 225** |
| Free above the bags for 100%, combined / separate | 60 / 96; **70 / 110** | 62 / 114; **70 / 128** |
| **With less than this it stands beside them** | 37 / 78; **43 / 91** | 51 / 93; **57 / 105** |

## Page "Price Row"
"Prices in the Row" with its switch moves directly below "Size". **y:** heading 225, switch 279, heading "Signs in the Row" 314, boxes 368. The end stays 571. **The last row was never cut off:** the window is 724 high (SP:5), the page 601 (SP:58-72), and the client has nothing to pull it smaller. The place was the only trouble. Texts, notes and gray state stay.

## Checked by script
The code of the mockup itself, with the widths above: 430 and 178 wide, sizes 80 to 150% and three between them as shrunk bags bring them, six Text Sizes, one and two prices, 0 to 13 types with 0 to 6 rarities, seven pairs of sums from none to 123,456 78 90, coins and letters, English, German, Russian, both sentences. **New rule: 0 of 1,016,064 cases are too near.** Today's rule: all of 677,376. If the overhang of a sum depends on its glyphs and not on its coins, coins still stay 9 from a sign and 3 from the line. In colorblind mode over a separate bag, letters could then touch the line: check 3 below.

## Assumptions, and what the player loses or is not told
1. The row is higher and stands 4 further up, so it covers more of the world, the minimap or other windows. **With one price and less than 10 gold it is 58 instead of 36.** With little room above the bags it gets smaller or goes beside them sooner. Nothing says so. 2. Size 125% with two prices now takes three lines, 103 instead of 68. 3. Three types and three rarities over a separate bag take two lines, 98 instead of 64. 4. The strips above and below a sign no longer count as the sign, only its 24 by 24. 5. The plate is no longer the game's art but ours: flat, without its soft shadow, the corners nicked by 1 instead of cut by 6. 6. Over a separate bag at 110 to 150% the letters of two prices are up to a tenth smaller. 7. At 150% with two prices the preview is .67 instead of .71 as large as the row at 100%. 8. The overhang was measured at one size of letters and with three coins. It is taken to grow with both. 9. No entry for TSM in the menu of the gear: the owner asked for the options, and the gear opens this page with one click.

## To look at in the game
1. Combined and separate, one and two prices, a screenshot of each: 12 between last coin and first ring, block centered below its name. 2. The same with a sum of one coin and of 1,000 gold or more. 3. Colorblind mode over a separate bag: letters 7 or more from the line. 4. Line of the plate sharp and equally thick on all sides at 80%, 100% and 150%. 5. Plate on snow and at night. 6. Gear in the middle of its line, also pressed and with open menu. 7. Text Size 200%. 8. German or Russian. 9. Row at the upper edge of the screen: the line stays visible. 10. Options: TSM below Size, untick it with open bags: one line goes, the height stays 58.

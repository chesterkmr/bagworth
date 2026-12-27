## Context

See `proposal.md` for the reasons. **How the row and the page look is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** The numbers of the sheet win, except for the points in "Where this makes the sheet exact". This file does not repeat them all.

What there is today: `ns.layOutPriceRow` and `ns.findPriceRowSpot` in `RowLayout.lua` are arithmetic without the game. In `PriceRow.lua`, `ns.measurePriceRow` tells how much room the middle needs, `ns.arrangePriceRow` gives every part its place, and `ns.fillPriceRow` writes the texts, at every sign that is pointed at. The row and its preview share all three.

**Sources.** Docs/ = `Interface/AddOns/Blizzard_APIDocumentationGenerated/`, UI/ = `Interface/AddOns/` of the client's source, branch `forever`, build 1.60.1.71619. The calls of the sheet were looked up there again for this plan.

**The rule was tried before this plan was written,** in a throwaway copy with the drawing code of the addon. 804,384 cases with every number of signs, none too near. The same measurement fails with today's code, with a coin 10 deep in a ring at worst, as in the screenshots.

**Words.** The *row*, its *signs*, *middle*, *letters* and *block* are those of `add-highlight-row` and `add-tsm-prices`. *Told* is a width as the client tells it, *drawn* one as the player sees it.

## Goals / Non-Goals

**Goals:**
- The least distances stand in one place, with names.
- `RowLayout.lua` stays free of the game.
- A test measures what the player sees, with the drawing code itself.

**Non-Goals:**
- A new rule for when the row moves.
- Counting the drawn width of coins in our other windows.

## Decisions

**1. The least distances are one table at the top of `RowLayout.lua`, handed out as `ns.ROW_GAPS`:** `textToSign` 12, `toLine` 7, `betweenGroups` 8, `nameToSum` 8, `aboveBags` 12, `besideBags` 11. Every place in the rule is worked out from them, from the circle of 20 in its sign of 24 (2 free all round), and from the numbers of the gear in decision 3.
- `PriceRow.lua` takes `nameToSum`, `aboveBags` and `besideBags` from there. Its own `COLUMN_GAP`, `GAP_ABOVE_BAGS`, `GAP_BESIDE_BAGS` and `TEXT_PADDING` go.
- `ns.ROW_PLATE_OVERHANG`, now 2, moves to `RowLayout.lua` too, because decision 4 needs it.
- What follows from other numbers gets a comment and no name: 4 between signs from 24 and 20, 4 and 5 between the texts from the heights 12 and 18 of their lines.
- *Rejected:* two constants in two files, as today for the distance to the bags.

**2. How a sum is drawn is a function of `RowLayout.lua`: `ns.getCoinRoom(text, height)`** returns `shift` and `growth`. `count` is how often `|T` stands in the text, k = height of the letters / 15. `shift` = 2 x count x k, `growth` = 1.4 x count x k. Without a coin both are 0, so colorblind mode needs no question of its own.

| | Counts as | Hangs |
|---|---|---|
| One price | told + growth | `CENTER`, at -shift from the middle of the middle |
| Two prices, also for the width of the column | told + shift + growth / 2 | `RIGHT`, at the right edge of the block - (shift + growth / 2) |

- `|T` is what the client writes for each coin (`GOLD_AMOUNT_TEXTURE_STRING` and its two sisters in the client dump, `GlobalStrings/enUS.lua:10330, 19325, 5245`), and `GetMoneyString` puts one behind each number (UI/`Blizzard_SharedXML/FormattingUtil.lua:72-117`).
- `ns.measurePriceRow` measures each sum on its own, rounded up as today and then with its coins, because the one with the widest text need not be the widest as drawn. Words count as told.
- `ns.fillPriceRow` hangs the sums, not `ns.arrangePriceRow`: the number of coins and the height of the letters change from sign to sign. `ns.arrangePriceRow` notes the line and the edge for it. It does so **after** the letters have their final height.
- A sum that is too wide gets smaller by room / counted width. Everything counted grows with the height, so it fits then, and the padding of 3 is not needed. Both sums of two prices keep one height, as today.
- *Rejected:* counting the coins from the amount. It would have to know colorblind mode and which numbers the client leaves out.

**3. The rule of the layout,** sheet, "The rule, old and new". Its input and what it returns stay as they are. W = width, L and R = numbers of signs, t = Text Size, n = prices.
- Beside the price a sign is 24 high and no longer as high as its line. All lines together stand in the middle of the height.
- The gear: x W - 28, and 3 lower than the middle of its line, because its art stands 3 above the middle of its frame of 24.
- Two groups below the price stand in one line if 24 x (L + R) + 40, and 4 more with both groups, is at most W.
- The block is names + 8 t + column wide, and everything with two prices goes on as in decision 9 of `add-tsm-prices`.

What the rule gives, worked out with the rule of the mockup and with a trial in Lua, which agree in 225,792 cases. "2 of 6" are two lines with at most six signs in one:

| W | Signs | widest | t | size | n | Form | Height | Middle | Letters | Gear, y |
|---|---|---|---|---|---|---|---|---|---|---|
| 430 | 6 + 6 | 82 | 1 | 1 | 1 | beside, 1 of 12 | 38 | 82 | 1 | 10 |
| 430 | 6 + 6 | 83 to 226 | 1 | 1 | 1 | beside, 2 of 6 | 58 | 226 | 1 | 20 |
| 430 | 6 + 6 | 227 | 1 | 1 | 1 | beside, 3 of 4 | 82 | 274 | 1 | 32 |
| 430 | 3 + 3 | 92 | 1 | 1 | 1 | beside, 1 of 6 | 38 | 226 | 1 | 10 |
| 430 | 13 + 6 | 130 | 1 | 1 | 1 | beside, 2 of 10 | 58 | 130 | 1 | 20 |
| 430 | 13 + 6 | 131 | 1 | 1 | 1 | beside, 3 of 7 | 82 | 202 | 1 | 32 |
| 430 | none | 92 | 1 | 1 | 1 | beside | 38 | 370 | 1 | 10 |
| 430 | 6 + 6 | 184 | 2 | 1 | 1 | beside, 2 of 6 | 62 | 226 | 2 | 22 |
| 430 | 6 + 6 | 282 | 2 | 1 | 1 | above, 1 of 12 | 94 | 416 | 2 | 68 |
| 430 / .8 | 6 + 6 | 115 | 1 | .8 | 1 | beside, 1 of 12 | 38 | 189.5 | 1 | 10 |
| 430 / 1.5 | 6 + 6 | 92 | 1 | 1.5 | 1 | beside, 3 of 4 | 82 | 130.67 | 1 | 32 |
| 430 / 1.5 | 6 + 6 | 142 | 1 | 1.5 | 1 | above, 2 of 6 | 98 | 272.67 | 1 | 44 |
| 178 | 6 + 6 | 92 | 1 | 1 | 1 | above, 2 of 6 | 98 | 164 | 1 | 44 |
| 178 | 6 + 6 | 229 | 2 | 1 | 1 | above, 2 of 6 | 109 | 164 | 1.432 | 55 |
| 178 / 1.5 | 6 + 6 | 142 | 1 | 1.5 | 1 | above, 4 of 3 | 140 | 104.67 | .737 | 38 |
| 178 | 13 + 6 | 92 | 1 | 1 | 1 | above, 4 of 6 | 146 | 164 | 1 | 44 |
| 178 | 3 + 2 | 92 | 1 | 1 | 1 | above, 1 of 5 | 70 | 164 | 1 | 44 |
| 178 | 3 + 3 | 92 | 1 | 1 | 1 | above, 2 of 3 | 98 | 164 | 1 | 44 |
| 178 / 1.5 | none | 92 | 1 | 1.5 | 1 | above | 70 | 104.67 | 1 | 44 |
| 430 | 6 + 6 | 164 | 1 | 1 | 2 | beside, 2 of 6 | 58 | 226 | 1 | 20 |
| 430 | 3 + 3 | 164 | 1 | 1 | 2 | beside, 1 of 6 | 56 | 226 | 1 | 19 |
| 430 | 13 + 6 | 164 | 1 | 1 | 2 | beside, 3 of 7 | 82 | 202 | 1 | 32 |
| 430 / .8 | 6 + 6 | 164 | 1 | .8 | 2 | beside, 1 of 12 | 56 | 189.5 | 1 | 19 |
| 430 / 1.25 | 6 + 6 | 164 | 1 | 1.25 | 2 | beside, 3 of 4 | 82 | 188 | 1 | 32 |
| 430 / 1.5 | 6 + 6 | 164 | 1 | 1.5 | 2 | above, 2 of 6 | 116 | 272.67 | 1 | 62 |
| 430 | 6 + 6 | 328 | 2 | 1 | 2 | above, 1 of 12 | 130 | 416 | 2 | 104 |
| 178 | 6 + 6 | 164 | 1 | 1 | 2 | above, 2 of 6 | 116 | 164 | 1 | 62 |
| 178 / 1.5 | 6 + 6 | 164 | 1 | 1.5 | 2 | above, 4 of 3 | 150 | 104.67 | .667 | 48 |

Places of the signs, x and y of the first and the last of each group: 430, 6 + 6, widest 82, n 1: 5 7 to 125 7, and 251 7 to 371 7. The same with widest 164 and n 2: 5 5 to 53 29, and 323 5 to 371 29. 178, 6 + 6, n 2: 5 59 to 125 59, and 5 87 to 125 87. 178, 3 + 2, n 1: 5 41 to 53 41, and 95 41 to 119 41.

**4. The place beside the bags** is that of decision 14 in `add-highlight-row`, with 12 above. **New: the row counts with its plate,** `ns.ROW_PLATE_OVERHANG` times its scale on every side, when the rule asks whether it is on the screen from top to bottom, touches a bag or the bank, begins right of the bank and of the edge of the screen, or ends before the action bars.
- Left and right of the bags its upper edge is that of the bags, but at most the edge of the screen minus the plate. That is where the client pushes it (decision 6). The comparison needs `TOLERANCE`, or a rounding error puts such a place off the screen.
- Above a bag at the left edge of the screen the plate may stick out sideways. That does not count, and the client pushes the row in by 2.
- Without this the client would push a row down towards the bags wherever the room is just enough, and the 7 to the metal frame would be 5.
- So these are needed above the bags, on the screen, with 12 signs:

| | 100% | 90% | 80%, the least |
|---|---|---|---|
| Combined, one price | 72 | 48 | 44 |
| Combined, two prices | 72 | 66 | 58.4, with the largest sums 60 |
| One separate bag, one price | 112 | 102 | 92 |
| One separate bag, two prices | 130 | 118.2 | 106.4 |

- Combined bags leave 81 free with 111 to 120 slots at an interface scale of 100%, and 39 with 121 to 130. So from 121 slots on the row stands left of them, with one price too.
- With 61 to 70 slots the bags end at 477, and row and plate at 549. The map in the minimap ends at 526 at its usual place and size (UI/`Blizzard_Minimap/Mainline/Minimap.xml:47-62`). That is where "about 61 slots" in the proposal comes from.

**5. The plate is made in `ns.createPriceRow`:** six textures of the row, layer `BACKGROUND`, with sublevels 0 to 5 from the lowest up, so that it is never open which one covers the other. Each hangs by two points on the row and so follows its size. For a layer that reaches o beyond the row, one rectangle reaches o - 1 left and right and o above and below, the other o left and right and o - 1 above and below.
- Colors with `SetColorTexture` (Docs/`SimpleTextureBaseAPIDocumentation.lua:403`), thickness with `SetRoundLayoutToNearestPixel(true)` on each texture (Docs/`SimpleScriptRegionAPIDocumentation.lua:701`). The client does the same with thin textures (UI/`Blizzard_SharedXML/MarchingAnts.xml:41-47`).
- The light behind the price goes, with its atlas.
- *Rejected:* the art of the menus with other overhangs. Its margins are not the same at each height (sheet, "Measured"). *Rejected:* `BackdropTemplate`: its border needs a file with an edge, and the plate has to be sharp at 80%.

**6. The real row** gets `SetClampRectInsets(-2, 2, 2, -2)`, with the number of `ns.ROW_PLATE_OVERHANG` (Docs/`SimpleFrameAPIDocumentation.lua:1193`, in the order left, right, top, bottom; signs as in UI/`Blizzard_PTRFeedback/Blizzard_PTRFeedback.lua:694`). So the client keeps the plate on the screen, also while the row is dragged. That the numbers count in units of the row is concluded from its other offsets.
- `HINT_GAP` becomes 6. `HINT_ROOM` stays 100: one line needs 65 now, before 61.
- `MENU_ABOVE` stays 4. The menu has the margins of its art, so nothing touches.

**7. What a sign is for the mouse** follows from the plan: its frame is 24 by 24. The frames of one group touch, so the bags do not blink inside a group. **Between the two groups below the price 4 are free,** as the sheet has it, and there the highlight ends for a moment, as over the price (proposal, 8). *Rejected:* larger hit areas for one of the two lines. Whether `IsMouseOver` counts such an area is not known, and `findSignUnderMouse` leans on it.

**8. What must not change:** when the row moves and when it waits (decision 13 of `add-highlight-row`, decision 10 of `add-tsm-prices`), pointing, the menu, dragging, the texts, the heights of the letters 10, 12 and 15, the brightness of the signs, `getMoneyText` with its limit, and the vendor sums. `TSM.lua`, `Summary.lua`, `Bags.lua`, `Highlight.lua` and `Signs.lua` stay as they are.

**9. The page:** heading "Prices in the Row" and its switch move between "Size" and "Signs in the Row". Only the order of the calls in `Options.lua` changes, `takeRoom` does the rest: 225, 279, 314, 368, and the end at 571 as before. `TSM_NOTES` has to stand above the call. The preview keeps its box of 84 and its limit of 80, now with 2 of plate above and below. So its scale is the smaller one of the chosen size and 80 / (height + 4).

**10. `tests/spacing_test.lua` keeps the owner's demand,** "nothing should colide". It loads `Summary.lua`, `RowLayout.lua` and `PriceRow.lua` with the stand-ins of `tests/own_frames.lua`, makes a row with `ns.createPriceRow`, and for each case measures, lays out, arranges and fills it with the functions of the addon, as `game.open` in `tests/row_test.lua` does. Then it takes the edges of all visible parts and compares each pair with its least distance.
- **Its numbers are its own,** written out from the sheet, and never read from `ns.ROW_GAPS`. Otherwise a wrong number there would pass.
- **Widths from the sheet, "Measured":** digit 7.5, comma and blank 4.1, coin with its gap 17.75, the coin itself 12.8 wide and 4.1 behind the digit, at a height of 15. Letters in colorblind mode 7.5 for "g", 6.8 for "s" and "c". Told = drawn - 1.4 for each coin, rounded up, and drawn 2.7 for each coin beyond the told right end. Sums are 12 high. Texts in gold and white: the widths of the mockup (`ARIAL`, `gold`), from .29 above the middle of the line to .43 below it, times the height. The art of the gear is 17.5 by 16.7, 3.25 and .65 from the corner of its frame. Signs are circles of 20.
- **To the line** means to the edge of the row, on which decision 5 puts it. `tests/row_test.lua` checks that it is there.
- **Cases:** 0, 1, 3, 6, 7 and 13 types with 0, 1, 3 and 6 rarities; 430 and 178 wide, each divided by the six sizes; six Text Sizes; coins and letters; one price and two; the words of the row in English, German and Russian as the mockup has them; and eight pairs of sums: 12 80 22 with 197 17 89, 123,456 78 90 twice, 999 99 99 with 1,234 56 78, 5 copper with 123,456 78 90, 123,456 78 90 with none, none twice, 8 gold with 20 gold, 8 80 with 20 gold 5 copper. So sums have 0 to 3 coins in either line. With the first pair each row is also filled with sums that are too wide for it, as while the player points, and with "Bags are empty".
- That makes 196,992 cases, and in the trial they took 12 seconds on the owner's PC at low priority. All numbers of signs would take a minute and found nothing more. Since the review of 2026-12-27 the test also plays loading, "None in your bags", and pointing at a sign in English: 280,656 cases.
- A failure names the pair, the distance and the case. Tolerance .05, because told widths are rounded.
- **It was tried against wrong numbers.** With `RowLayout.lua` and `PriceRow.lua` of commit 93f58d7, with only one of the two old, and with each of these alone it fails: `textToSign` 11, `toLine` 6, `betweenGroups` 7, `nameToSum` 7, the gear not lower, the rarities one further right, no shift, no growth. The task repeats it with the real code.
- *Rejected:* a copy of the drawing in the test, as in the mockup. It would not find a mistake in `PriceRow.lua`. *Rejected:* more cases in `tests/row_test.lua`, whose letters all have one width.

**11. Stand-ins.** `GetMoneyString` in `tests/row_test.lua` writes its coins as the client does, with `|T...|t`, still two letters wide. What reads the texts turns them back into "()", "[]" and "<>", so the expected texts stay. Otherwise the whole test would run without a single coin, and be kinder than the client. `tests/own_frames.lua` learns `SetClampRectInsets`.

**12. Fight and taint.** Only frames and textures of ours, made while the files load. `SetClampRectInsets` and `SetRoundLayoutToNearestPixel` are protected functions like `SetPoint`, which matters only on protected frames, and the row is none (decision 16 of `move-bag-panel`). Both are called once, at the login. Nothing new touches a bag window.

## What meets

| What | What holds |
|---|---|
| A sum with three coins, then a sign with one | The right end of the coins stays, `ns.fillPriceRow` hangs the sum anew each time |
| A sum that is too wide while pointing | Smaller letters, smaller coins, a smaller shift (decision 2) |
| Colorblind mode is switched on beside an open row | `need` starts anew, as today. No coin, no shift |
| The switch for TSM is clicked beside open combined bags, 12 signs | The height stays 58. Above a separate bag it goes from 116 to 98 |
| Room for the row but not for its plate | The next smaller size, or beside the bags (decision 4) |
| A saved place without bags in a corner of the screen | The client pushes the row in by 2, or 3 at 150%. The saved place stays until the next drag |
| TSM's terms ask for a credit where the prices are shown (decision 14 of `add-tsm-prices`) | The free line is still from 571 to 601, but no longer below the switch. The designer places it anew |

## Where this makes the sheet exact

| Sheet | Here | Why |
|---|---|---|
| "Free above the bags": 70, 110, 70, 128, and 43, 91, 57, 105 as the least | 72, 112, 72, 130, and 44, 92, 58.4, 106.4 | Decision 4: without the plate the sheet's own 7 to the bags would not hold there |
| Plate to the metal frame at least 7 | 7 up to 100%, 6.5 at 125%, 6 at 150% | The plate grows with the row, 12 does not. Nothing touches |
| Assumption 4: only the strips above and below a sign | Also 4 between the groups below the price | Decision 7 |
| Assumption 6: up to a tenth smaller, at 110 to 150% | Up to an eighth, and at larger Text Sizes too | Worked out with the mockup's own code: 14.4 instead of 16.3 at 150%, 15.1 instead of 17 at Text Size 200%, both with 197 gold |
| Dark edge at .6 | In the four corners one unit is darker, .84 | Both rectangles lie there. Not to be seen |

## Risks / Trade-offs

- **The drawn width of a coin depends on something else than was measured,** such as the font of another language. → The rule keeps 9 to a sign and 3 to the line even then (sheet, "Checked by script"). Check 4.2.
- **Letters of other alphabets are higher than the Latin ones,** as in Chinese or Korean. → Heights were measured for Latin only. Widths are asked from the client, so sideways the distances hold.
- **`SetRoundLayoutToNearestPixel` draws the line 1 thick on one side and 2 on the other,** or not at all at 80%. → Check 4.3. The line then gets 2 units, which only the sheet and the number in `ns.createPriceRow` have to follow.
- **The flat plate looks foreign beside the bags.** → Check 4.3, with the designer's comparison.
- **The row covers more.** → Assumptions 1 to 3 of the proposal. A smaller size, or the coin.
- **Many expected numbers in the tests change at once.** → The table above and the sheet say what they have to be. A number that the new rule brings is not right because the test prints it.

## New names of the game

| Name | Source |
|---|---|
| `frame:SetClampRectInsets(left, right, top, bottom)` | Docs/`SimpleFrameAPIDocumentation.lua:1193`; signs in UI/`Blizzard_PTRFeedback/Blizzard_PTRFeedback.lua:694` |
| `texture:SetRoundLayoutToNearestPixel(true)`, known for frames already | Docs/`SimpleScriptRegionAPIDocumentation.lua:701`; on textures in UI/`Blizzard_SharedXML/MarchingAnts.xml:41-47` |

## Why

In the game the parts of the price row touch, overlap and hang out of their plate, with one price and with two. The owner said on 2026-12-27, with two screenshots of v0.0.13-alpha: "i do see, but layout is broken, we need fix design, nothing should colide", "right now even without tsm coins collide with icons", "also it should be possible to disable tsm in options", and for the row above a separate bag "same for this layout, when each bag separated". Before that, on the same version: "Looks good".

The screenshots also show that the second price works: "Vendor" 12 gold 80 silver 22 copper and "TSM" 197 gold 17 silver 89 copper, once above combined and once above separate bags.

Three things together caused it. The plate was the game's art, whose transparent margins differ with its height. The game draws each coin further right than it tells. And the distances were planned with estimated widths. [build-sheet.md](build-sheet.md) has what was measured.

## What Changes

**Planned and built on 2026-12-27. It goes out as v0.0.14-alpha on the same day, on the owner's order.** The owner ordered the fix, and then: "Release it". Groups 1 to 3 of [tasks.md](tasks.md) are built and checked. Also on that day `reviewer` and `bughunter` checked the whole change and found no defects in the addon, and the gaps that they found in tests and texts are closed. The owner's looks in the game (group 4) are still to come.

- **Every part of the row has room around it:** 12 between the price and the signs, 7 from everything to the line of the plate, 4 between signs, 8 between types and rarities. That holds at every size and text size, with one price and two, above combined and separate bags, for every sum.
- **The plate is ours:** a dark ground with a thin bronze line, which runs along the edge of the row at every height. The dark light behind the price is gone.
- **The sum stands in the middle as the player sees it,** with its coins counted where they are drawn, and the gear stands in the middle of its line.
- **The row stands 12 above the bags instead of 8** and is higher, 58 above combined bags with the 12 signs of the start, with one price as with two.
- **The switch "TradeSkillMaster (TSM)" stands directly below "Size"** on the page "Price Row", no longer at its lower end. It does the same as before.
- **A test keeps the distances.** It measures every pair of neighbours in about 280,000 cases, and fails if one of them is too near.

Not part of this change:
- An entry for TSM in the menu of the gear.
- Other signs, fonts, words or sums, another order of the signs, or a choice of distances and colors.
- A larger box for the preview on the page "Price Row".
- Counting coins where they are drawn in the trackers and histories. Their amounts stand in columns with nothing beside them, and nobody has reported a fault there.
- The release. The owner ordered it on 2026-12-27.

**Builds on** `add-highlight-row` and `add-tsm-prices`, both built and released, none archived.

## Capabilities

### New Capabilities

None.

### Modified Capabilities
- `price-row`: the least distances, the plate, 12 above the bags, what belongs to a sign for the mouse
- `tsm-prices`: the row need not be higher with two prices than with one
- `options-page`: the place of the switch for TradeSkillMaster

## Order of archiving

The order in the proposal of `add-tsm-prices` stays, and **this change comes after it, as the sixteenth and last.** It replaces seven older requirements in their newest wording: from `add-highlight-row` "One row above the bags", "Pointing at a sign", "Place above the bags" and "Which signs are in the row", and from `add-tsm-prices` "The signs make room for the price", "The row grows upward for the second price" and "The switch for TradeSkillMaster". All sixteen were archived in this order in a throwaway copy, and the result is valid in strict mode.

**Older checks, if they are done with a version that holds this change:**

| Change | Void | Read with the new rule |
|---|---|---|
| `add-highlight-row` | in 9.2 the fallback for the plate, and the click on its outermost bit, 10 beyond the row | 9.2: the plate is ours and reaches 2 beyond the part that takes clicks. 9.5: 12 are free between sum and signs. 9.7: with 128 slots the row stands left of the bags also at an interface scale of 100%. 9.10: the switch for TSM is between "Size" and the signs. 9.12: compared with the mockup and the sheet of this change |
| `add-tsm-prices` | 1.1, the rest of the look at its mockup: the heights and places that it should confirm are replaced, and the new mockup was looked at as a picture | 6.4: without TSM the row has one price. Above combined bags it is as high as with two. 6.5: with 12 signs the height stays the same at the click. 6.6: with 128 slots the row stands left of the bags with one price too, so the question about another place is now one about the whole row. 6.9: compared with the mockup and the sheet of this change |

**Outdated numbers.** The heights, the places, the plate and the light in the build sheets of `add-highlight-row` ("Parts", "The rule", "Place and size") and of `add-tsm-prices` ("The middle with two prices", "Height", "Page 'Price Row'") no longer hold. What the sheet of this change does not name goes on to hold there: signs, words, fonts, heights of letters, pointing, menu and texts.

## Impact

- `RowLayout.lua`, `PriceRow.lua` and `Options.lua` change, and the tests `row_layout_test.lua`, `row_test.lua`, `options_test.lua`, `history_test.lua`, `xp_test.lua`, `xp_history_test.lua` and `own_frames.lua`. One new test, `tests/spacing_test.lua`.
- No new file in the addon, so `/reload` is enough after an update from v0.0.13-alpha. Nothing new is saved.
- `TSM.lua`, `Summary.lua`, `Bags.lua`, `Highlight.lua` and `Signs.lua` do not change, and neither do the sums, when the row moves, and dragging.
- README.md, CHANGELOG.md, CLAUDE.md, three skills, `openspec/open-points.md` and `openspec/changes/add-tsm-prices/tasks.md`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them. Numbers in brackets are those of the list at the end of the sheet.

**What the player loses or is not told**

1. **The row is higher and stands 4 further up, so it covers more of the world, the minimap or other windows.** With one price and less than 10 gold it is 58 instead of 36. With little room above the bags it gets smaller or goes beside them sooner. Nothing says so (1). **With the bank open there can now be no free place where v0.0.13-alpha still found one, and the row then lies over the upper left corner of the bags.** `bughunter` found it on 2026-12-27 in 108 of 44,064 layouts, nearly all on 4:3 and 16:10 screens. On 16:9 it takes the interface at 115%, a wide bank and 112 to 120 slots.
2. **With 121 to 130 slots in combined bags, at an interface scale of 100%, the row now stands left of the bags also with one price.** Until now it stood above them at 80%, and only the row with two prices stood beside them.
3. **The row reaches the lower edge of the minimap from about 61 slots on,** at an interface scale of 100%, and no longer only from about 72.
4. **Size 125% with two prices now takes three lines of signs, 103 instead of 68** (2). Size 150% with one price and less than 10 gold takes three lines too, 123 instead of 78.
5. **Three types and three rarities over a separate bag take two lines, 98 instead of 64** (3).
6. **Over a separate bag the letters are smaller where the width is short.** At sizes of 110 to 150% those of two prices are up to an eighth smaller than before. The sheet says up to a tenth (6). The same goes for larger text sizes, which the sheet does not name: with two prices from about 100 gold on, Text Size makes the letters there hardly larger than at the normal size. At 200% they reached about 113% before. With one price of that size they reach about 143% instead of 155%. Nothing says so.
7. **The strips above and below a sign no longer count as the sign, only its 24 by 24** (4).
8. **Over a separate bag 4 are free between the last line of types and the first line of rarities, and they belong to no sign.** When the mouse crosses them slowly, the bags look normal for a moment, as they do when it crosses the price. Until now the two groups touched there.
9. **The plate is made of plain textures of ours and no longer of the game's art, because its transparent margins change with the height.** So it is flat, without its soft shadow, and its corners are nicked by 1 instead of cut by 6 (5).
10. **The light behind the price goes.** It told nothing.
11. At size 150% with two prices the preview on the page is .67 instead of .71 as large as the row at 100% (7).
12. **There is no entry for TSM in the menu of the gear:** the owner asked for the options, and the gear opens this page with one click (9).
13. README and CHANGELOG tell of numbers 1 to 8. In the game only the tooltip of "Size" says that the row may have more lines, and that it is smaller where there is no room above the bags.

**How it works**

14. **The switch for TSM exists since v0.0.13-alpha.** The owner very likely did not see it at the lower end of the page, so it moves directly below "Size". It does the same as before.
15. **How much further right a sum is drawn was measured at one size of letters and with three coins.** It is taken to grow with both (8). If it depends on something else, coins still stay 9 from a sign and 3 from the line. Only in colorblind mode over a separate bag could letters then touch the line.
16. The plate counts when the row looks for room, so the row needs 2 more above the bags than the sheet says, 72 instead of 70 for combined bags at 100%. Otherwise the game would push row and plate down towards the bags where the room is just enough.
17. The plate is 7 above the metal frame of the bags at sizes up to 100%, 6.5 at 125% and 6 at 150%, because it grows with the row and the distance to the bags does not.
18. The white light around the sign that is pointed at comes as near as 2 to its neighbours, and a mark above a capital letter, as in "É" and "Й", as near as about 5 to the line.

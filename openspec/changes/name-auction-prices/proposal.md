## Why

"TSM" says nothing to a player who does not know that addon, and nothing in the game says where its prices come from, although its terms ask for a credit. The owner on 2026-12-27, after v0.0.15-alpha went out: "can we replace TSM with Auction mentions, so it will be more clear for end users, TSM not quite clear, but with tooltip on hover explaining from where this data taken according to those rules https://tradeskillmaster.com/public-data".

## What Changes

**Planned and built on 2026-12-27, groups 1 to 4 of [tasks.md](tasks.md). It goes out as v0.0.16-alpha on the same day, on the owner's order.** The owner's looks in the game (group 5) are still to come. The main session has looked at [mockup.html](mockup.html) as a picture and takes every recommendation of [build-sheet.md](build-sheet.md) as it stands. What the page `/public-data` says is in [research.md](research.md).

- **"Auction" in place of "TSM"** in the price row, both forms of the gold tracker, the list of loot, its notes and the tooltip of a saved session. Both switches are called "Auction prices".
- **A tooltip on pointing at "Auction"** says what the price is, that it is no promise, what is left out or counted at its vendor price, and then "Pricing data from TradeSkillMaster" and "tradeskillmaster.com". A light strip answers at once. In the price row the tooltip waits 0.3 seconds, because the mouse crosses that line on its way from sign to sign.
- **The same credit** in the tooltips of the small gold tracker and of a saved session, beside both switches while they can be used, and in their tooltips.
- **Tooltips of both trackers find room:** where one fits neither below nor above its window, it hangs beside it. This also holds for the XP tracker.
- **README and CHANGELOG** say that "TSM" is now called "Auction", and have the credit with a real link.

Not part of this change:
- Any other price, sum, count, color, place, saved field or setting. What is asked of TradeSkillMaster, and when, stays as it is.
- The credit in plain sight beside the prices. Sheet, "What the terms call for", says where it would fit.
- The credit in the tooltip of an item in the list of loot.
- A link that can be clicked in the game. The game cannot open one.
- Reading the Terms of Service of TradeSkillMaster. Only the owner can (task 6.1 of `add-tsm-prices`).
- The release. The owner ordered it on 2026-12-27.

**Builds on** `extend-gold-tracker` and everything before it, all built and released, none archived.

## Capabilities

### New Capabilities
- `auction-credit`: the word "Auction", what pointing at it says, and the credit for the prices in every place that shows one

### Modified Capabilities
- `tsm-prices`: the second line of the price row is called "Auction"
- `price-row`: the word in the table of distances, and the longer hint of a row without an open bag
- `tracker-tsm`: the new words in tracker, list and history, and the credit at a saved session
- `tracker-windows`: the new word, what the small form tells, and where a tooltip of a tracker hangs
- `earnings-tracker`: the word in one scenario
- `session-places`: the order of what the tooltip of a saved session says
- `options-page`: the name of both switches, one reason, and the credit beside them

In the specs TSM stays short for the addon TradeSkillMaster. What the player reads stands in quotes.

## Order of archiving

The order in the proposal of `extend-gold-tracker` stays, and **this change comes after it, as the eighteenth and last.** It replaces 21 older requirements in their newest wording: five of `tsm-prices`, two of `price-row`, five of `tracker-tsm`, three of `tracker-windows`, four of `options-page`, "Tracker window" of `earnings-tracker` and "Naming the places" of `session-places`. All eighteen were archived in this order in a throwaway copy on 2026-12-27, and the result is valid in strict mode.

**Older decisions that this change replaces:**

| Change | Decided there | Now |
|---|---|---|
| `add-tsm-prices` | Decision 14: a credit where the prices are shown is one line below the switch, "Prices: TradeSkillMaster, tradeskillmaster.com". One in the row itself would need a new design | The exact words of the terms, on pointing at "Auction" in every place and beside both switches. The first three rows of that table are answered with this. The last one, that they allow no use in other addons, stays open with the Terms of Service |
| `add-tsm-prices` | The words "TSM" and "TradeSkillMaster (TSM)", the note "TradeSkillMaster is not installed.", and number 30 of its assumptions: nobody has read the terms | "Auction", "Auction prices", "Needs the addon TradeSkillMaster, which is not installed." One page of the terms was read on 2026-12-27 |
| `space-price-row` | "What meets", last row: a credit takes the free line from 571 to 601 of the page "Price Row" | It stands beside the switch and needs no line |
| `extend-gold-tracker` | "TSM", "TSM per Hour", "TSM was off for some of the loot.", "No TSM price: counted at its vendor price.", and 401 as the width of the gold tracker at 200% | The words of the sheet, and 422 with the second value |
| `minimize-trackers` | The tooltip of the small form hangs below or above the window | Beside it where it has no room there |
| `add-highlight-row` | Beside the bags the middle of the row takes no mouse. The hint "Drag to move" hangs directly on the middle | The line "Auction" takes the pointing, but no clicks. The hint hangs 6 above the row, or below it |
| `add-options-page` | A note stands beside a box only for what the player would not see otherwise | The credit stands there all the time while the switch can be used |

**Older checks, if they are done with a version that holds this change.** None becomes void. Everywhere "TSM" as a word on the screen is "Auction", and both switches are "Auction prices".

| Change | Read with the new rule |
|---|---|
| `minimize-trackers` | 7.5, 7.9: with auction prices the tooltip of the small gold tracker has the credit at its end and is about twice as high. A tooltip can hang beside the window |
| `add-highlight-row` | 9.5: with two prices, resting on "Auction" shows a tooltip, crossing it does not. 9.11: the hint hangs 6 above the row and says more with two prices |
| `add-tsm-prices` | 6.1: half of it is answered, see `openspec/open-points.md`. 6.2, 6.6: the word. 6.4: note 1 has its new text, and while the switch can be used, the credit stands there. 6.9: compared with this mockup too |
| `space-price-row` | 4.4: both names |
| `extend-gold-tracker` | 10.7, 10.9: the new note, and "No auction price: counted at its vendor price." 10.16: the switch below "Gold tracker" is "Auction prices". 10.17: compared with this mockup too |

## Impact

- `UI.lua`, `PriceRow.lua`, `Tracker.lua`, `LootWindow.lua`, `History.lua` and `Options.lua` change. No new file in the addon, so `/reload` is enough for a player who comes from v0.0.15-alpha. `TSM.lua`, `Bags.lua`, `Summary.lua`, `Earnings.lua`, `HistoryWindow.lua`, `XP.lua` and what is saved do not change.
- `tests/own_frames.lua` checks every text from then on. Seven tests get the new words, and `tests/xp_test.lua` the new rule for tooltips.
- README.md, CHANGELOG.md, CLAUDE.md, three skills, `openspec/open-points.md`, and a dated note in two older changes.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them. "Sheet" and a number in brackets is its place in the list at the end of the build sheet, whose wording is kept.

**What the player loses or is not told**

1. In the game nothing says that "Auction" is what was called "TSM". Only README and CHANGELOG can. (Sheet 1)
2. At rest nothing shows that one can point at it, and in row, tracker, list and history the credit is there only then. The address cannot be clicked. (Sheet 2)
3. The word is English in every language. (Sheet 3)
4. In the tracker "Auction" could be taken for income from auctions, until one points at it. (Sheet 4)
5. The lines in the list have no credit of their own. (Sheet 5)
6. No tooltip says whether a price is that of the realm or the region, or how old it is. That the cut of the auction house is not taken off only the switches say. (Sheet 6)
7. The tooltip of the small tracker is about twice as high, at every pointing. (Sheet 7)
8. With large text the tracker covers up to 21 more. (Sheet 8)
9. "Unpriced" also means items that TradeSkillMaster does not know. (Sheet 9)
10. **With the longer word the two prices above a separate bag can be up to 1.1% smaller,** and in 5 of 10,368 cases the signs take one more line, for example at size 110% with a text size of 114%. The row then finds its place by its rule, which can be beside the bags.
11. **With the largest text the tooltip can lie over a part of the list of loot,** also over the column that it explains, if the list stands in the middle of the screen and neither side has room for it.
12. **Who rests on the line "Auction" for 0.3 seconds on the way across the row** gets the tooltip, although nothing was wanted. It goes with the next move.
13. **While the player points at "Auction", the tooltip has no amount.** The number stands beside the word, as before.
14. **At a gray switch the credit stands only in the tooltip,** because the reason takes the place beside it, or nothing does while the gold tracker is off.
15. **The preview on the page "Price Row" does not answer to pointing.** The credit for its prices stands beside the switch on the same page.
16. **v0.0.13-alpha to v0.0.15-alpha stay without the credit.** Whoever does not update never sees it. Their sections in CHANGELOG keep the word "TSM", because they describe those versions.
17. **If the game hides the size of its tooltip from addons,** which it may do in fights and dungeons, the tooltip hangs at its usual place without looking for room, and can lie over a part of the window or of the price row. Nothing in the game says so. That the size can be hidden was read in the client's docs on 2026-12-27, and nobody has seen it in the game.

**How it works**

18. Settled by the main session: "Auction" where "TSM" stood, as the counterpart of "Vendor", from the client if a text fits, else English. "TradeSkillMaster" stays as source and cause, "TSM" goes from the game. Credit on pointing in every place, with one or two sentences before it that differ. Both switches have it too. Nothing else changes, saved names neither. (Sheet 10)
19. The terms are followed by our reading. They are written for files that we do not use, the Terms of Service are unread, and three versions went out without the credit. (Sheet 11) **That a credit on pointing is enough is part of that reading.** The main session took the designer's answer: it is enough for now.
20. **The row without an open bag tells of "Auction" only while that line is there,** so not with empty bags.
21. **Where the tooltip in the price row has room neither above nor on the left, it hangs below the row,** which the sheet leaves open. Above separate bags it then lies over them until the mouse leaves.
22. **Where a tooltip of a tracker fits neither below nor above, both are tried before the sides,** and only if none of the four has room, it hangs as today and the game pushes it onto the screen, over the window.
23. **After a drag the tooltip comes with the next pointing,** not by itself. The strip stays as long as the mouse does.
24. **The tooltip that says why nothing lights up without the game's bags stays as it is,** with its own rule for its place.

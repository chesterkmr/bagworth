## Why

The price row says what the items in the bags are worth to a vendor. Many of them bring more in the auction house, and nothing in the row says so. The owner wrote on 2026-12-26: "I want you to design and plan TSM addon integration for items thats are being picked. Which we going to add in to our inventroy panel." Earlier that day: "we may show there another price line with TSM prices afterwards".

TSM is the addon TradeSkillMaster. It runs on Forever and has real auction prices there, which come from its desktop app. [research.md](research.md) has the sources.

## What Changes

**Planned and built on 2026-12-26. It goes out as v0.0.13-alpha on 2026-12-27, on the owner's order.** The owner ordered "Reserach, design, plan" and then, on the same day, "Build it". Groups 2 to 5 of [tasks.md](tasks.md) are built and checked. Also on that day `reviewer` and `bughunter` checked the whole change and found no defects, and their small points are fixed. On 2026-12-27 TSM answered the owner's line in the chat (task 1.2). Not done before the release, and still to do, are the rest of task 1.1, a look at the mockup, and task 6.1, TSM's terms. The owner's checks in the game are still to come.

- **A second price in the price row.** Below the name of what is shown stand two lines, "Vendor" and "TSM", each with its sum: of everything in the bags, or of the items of the sign that the player points at.
- **TSM counts what could be sold in the auction house:** everything that is not soulbound, not gray and has a price from TSM, times its count.
- **A switch, "TradeSkillMaster (TSM)",** on the page "Price Row" in the game's options. It is on until the player switches it off. Without TSM it is gray, and a note beside it says why.
- **Without TSM, without its prices, or with the switch off the row is as it is today.**

Not part of this change:
- **A TSM price in the gold tracker, in both histories and in the tooltips of items.** They stay as they are. If it comes later, it is a second sum, fixed at the moment of looting, and never mixed into the vendor sum. The sessions that are saved already hold only sums and no items, so they can never get a TSM price.
- Prices from other addons, and a choice between the price sources of TSM.
- One sum of both prices, or the better of the two for each item.
- Taking the cut of the auction house off, or counting the deposit.
- A mark on items without a TSM price.
- How old a price is, and whether it is that of the realm or of the region.
- The bank.

**Builds on** `add-highlight-row`, `mark-boe-gear` and `add-options-page`, all built and released, none archived.

## Capabilities

### New Capabilities
- `tsm-prices`: the second price: when it is there, what it counts, what it says without a price, and that it never touches the first one

### Modified Capabilities
- `price-row`: with two prices the signs make room for both columns
- `bag-value`: the sum of everything shares its size with the second price
- `options-page`: a fourth part on the page "Price Row", with its preview and its Defaults

## Order of archiving

The order in the proposal of `add-highlight-row` stays, and **this change comes after it, as the fifteenth and last.** It replaces five requirements that `add-highlight-row` adds: "The signs make room for the price" in `price-row`, "The vendor price of everything in the bags" in `bag-value`, and "The page of the price row", "Preview of the price row" and "Defaults of the price row" in `options-page`. All fifteen were archived in this order in a throwaway copy, and the result is valid in strict mode.

**No older check becomes void.** Some have to be read with the new rule, if they are done with a version that holds this change, with TSM and its prices there. With the switch off, each can be done as it is written.

| Change | Read with the new rule |
|---|---|
| `add-highlight-row` | 9.1, 9.12: the row has two lines of prices, and is compared with the mockup of this change. 9.5: compare the line "Vendor" with the tooltips. 9.7: the signs stand in two lines from about 1 gold on, and with 128 slots the row stands left of the bags also at an interface scale of 100%. 9.8: the questions to TSM are part of the time. 9.10: the page has one more heading and one more switch, and Defaults sets that back too |
| `mark-item-types`, `mark-boe-gear` | 8.6 and 3.7, the time it takes: the questions to TSM are part of it |

## Impact

- One new file, `TSM.lua`, the only one that knows the other addon, and its test `tests/tsm_test.lua`. `Bags.lua`, `Summary.lua`, `PriceRow.lua`, `Options.lua`, `Baggregate.toc`, `.luacheckrc` and the tests change. `RowLayout.lua` stays as it is.
- `BaggregateDB` gets one field, `tsmPrices`. Nothing that is saved already changes.
- README.md, CHANGELOG.md, CLAUDE.md, three skills, `openspec/open-points.md`.
- After the update the game has to be restarted completely, because there is a new file.
- **TSM's terms for its data were not read before the release** (task 6.1, still to do). On 2026-12-27 the owner was told of it, with the advice to ask TSM first, and decided: "Release it". Only the owner can read them: the site does not allow AI agents. What changes if they ask for more than a credit is in `design.md`, decision 14.
- The release is not a task here. The owner ordered it on 2026-12-27.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**How we read the order**

1. **"Our inventory panel" is the price row above the bags.** The TSM price covers everything in your bags, so what you have just picked up too, and the items of a sign while you point at it. The other possible reading, a TSM price for looted items in the gold tracker, is not in this change.

**What the player loses or is not told**

2. **The TSM line can be lower than the vendor line.** It counts only what is not soulbound, not gray and has a TSM price, times its count. The rest adds nothing, and its vendor price does not take the place. Only the tooltip of the switch says what is left out.
3. **Poor and Soulbound always say "No price" at TSM.** Only the tooltip of the switch says why, and nothing says which items have no price.
4. **The price is the market value of your realm, and where that is missing the average market value of your region.** You cannot choose another source. Nothing says whether a price is that of the realm or of the region, how old it is, or that an item "of the ..." counts as the one without suffix. An item with used charges counts like a full one.
5. **The market value is what sellers ask, not what buyers have paid.** For some items it is far more than buyers pay. The word "market value" in the tooltip of the switch is all that you are told.
6. **The cut of the auction house is not taken off,** so you get less than the line says. The tooltip of the switch says that it is not taken off.
7. **If TSM runs but has no prices, there is no second line,** instead of "No price" on every sign. So it is without its desktop app. Only the page "Price Row" says why.
8. **Whether TSM has prices is asked with four common items:** Linen Cloth, Copper Ore, Light Leather and Peacebloom. If none of them has a price on your realm or in your region, there is no second line, even if TSM had one for another item. The page then says that TSM has no prices.
9. **If TSM fails five times in one session, the second line goes** until you log in again or type `/reload`. The page then says "TradeSkillMaster keeps failing. Type /reload to try again." An item at which TSM fails counts as one without a price until then, and nothing says so.
10. **New prices count only after you log in or type `/reload`,** because TSM reads them only then. The tooltip of the switch says so.
11. **Everyone who has TSM gets the second line after the update,** without having asked for it. The switch takes it away again.
12. **Without TSM nothing in the row says that there could be a second price.** Only the page "Price Row" and README do. There the tick stays under gray, so a player without TSM sees a gray tick.
13. **The row is 18 higher and covers more of the minimap or the world.** Where 29 to 43 are free above the bags, as with 121 to 130 slots at an interface scale of 100%, it stands left of the bags instead. Where 43 to 54 are free, it is one or two steps smaller. Nothing says so.
14. **With TSM the signs stand in two lines from about 1 gold on,** because the two columns need more room than twelve signs in one line leave them. With less, or with empty bags, they can still stand in one line. The row is 54 high either way.
15. **With Text Size at 200% above a separate bag** the letters reach about 120% instead of 167%, because name and sum share the width.
16. **At size 150% the row in the preview on the page is narrower than at 100%, and its letters are no larger,** because its box limits the height. Only with prices below about 1 gold, or with few signs in the row, can they be larger.
17. **Both sums are pale while the game loads, although TSM's may be final.** An item whose rarity the game has not told yet is missing in the TSM line until then.
18. **Defaults switches the second line on again,** also if you had switched it off long ago.
19. If you enchant a "BoE" piece in your bags, it is bound from then on. TSM may still count it until something else changes in your bags, as "BoE" may stay there.
20. If another addon starts TSM only after you have logged in, TSM has no prices until the next login or `/reload`.
21. "TSM", "No price" and our own sentences are English in every language of the game. "Vendor" and the rest are the words of your game.
22. **The names of the desktop app and of TSM are all that you are told about where the prices come from.** There is no link in the game, only in README.

**How it works**

23. Two lines, "Vendor" and "TSM", never one sum of both.
24. One switch on the page "Price Row", for all characters, on until the player switches it off. The saved choice is never changed by the addon, also not while TSM is missing. Only the player changes it, with the switch or with Defaults.
25. Without TSM, with the switch off, or if TSM has no prices or keeps failing, the row is as today: one price, no names in front of it, the same height.
26. The note beside the gray switch has five texts. Beside "not installed", "switched off in the game's addon list" and "has no prices" there are two more: "The game has not loaded TradeSkillMaster. Its addon list says why.", for example for a version that is out of date, and "TradeSkillMaster keeps failing. Type /reload to try again." after five errors.
27. "No price" is our own text. The game has no fitting word: "No sell price" means "not for sale" in Russian.
28. The desktop app is named in the tooltip of the switch and in the note about missing prices, because without it nobody would know what to do. The note after five errors does not name it, because the app is not the reason then.
29. The two columns get wider for a larger sum, but not narrower for a smaller one. They start anew only when the row opens, when a bag opens, closes or moves, or when a setting changes. So from sign to sign only the numbers change.
30. README names TradeSkillMaster in full with a link to its site, as credit, because another addon reports that TSM's data terms ask for one. Nobody has read these terms yet: the site does not allow AI agents. The version goes out without that, and it is still the owner's to do (task 6.1).
    **Note of 2026-12-27:** settled in part with [`name-auction-prices`](../name-auction-prices/proposal.md). One page of the terms, `/public-data`, was read on that day, because the owner named it. What it says is in [its `research.md`](../name-auction-prices/research.md). Still open, and only for the owner: the Terms of Service, and whether prices that Baggregate asks from the player's own TSM addon fall under the same terms.

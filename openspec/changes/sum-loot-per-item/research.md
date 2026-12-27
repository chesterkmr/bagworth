# Research: sums per item in the list of loot

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Concluded:** our own. Nothing was run in the game.

## Who asks for it, and who has it

- Seen: asked for in two trackers, [MoneyLooter #12](https://github.com/will0w7/MoneyLooter/issues/12) and [LootAppraiserReloaded #38](https://github.com/berickus/LootAppraiserReloaded/issues/38) ("instead of showing each loot step"). `research.md` of `extend-gold-tracker` had both already.
- Seen: Per Hour and HIVE Farm have it on Forever, MoneyLooter as a second view beside the single lines.
- **The mistake to avoid, seen:** Per Hour made its sums from its saved lines, and those ended at 1,000. The totals of long sessions were too low, and version 2.1.0 had to rebuild them ([release notes](https://github.com/eavidaze/wow-addon-per-hour/blob/main/docs/releases/2.1.0-forever.md)). Our list has the same limit. So the sums need counters of their own.

## What our own code says

- `MAX_LINES` is 1,000 and `MAX_LISTS` 20 (`Earnings.lua:86`). A full list has about 58,000 characters (`proposal.md` of `extend-gold-tracker`).
- Vendor amounts are whole copper. So the vendor values of all items together have to be exactly the "Items" of the tracker. That makes the check against Total exact and cheap (concluded).
- `listed` in a session tells whether an older version has counted in between (`Earnings.lua:38, 289`). The same way works for the sums (concluded).
- `ns.countWaiting` already knows each item that has just been counted, with its link, count, price and second price (`Earnings.lua:380-407`). That is the place for the counters, after the amounts and the lines.
- `LootWindow.lua` holds 109 of the 200 names that Lua allows at the top of a file, so there is room. A view with much code of its own could still go into a file of its own.
- One loot message has to cost the same with 1 line and with 1,000. A sorted view has to find the new place of one line without going over all of them, or count as one change (decision 14 of `extend-gold-tracker`).

## The level in the link

- A link holds the level of the character: `item:2589::::::::14:1491:::::::::` has 14 for the level and 1491 for the class specialization (`forever-api.md`, "Bags and items"). Two Linen Cloth looted at level 14 and 15 have different links.
- So an item is its number and its suffix, without level, specialization and the number that is unique to one piece (concluded).
- **Not known on this client:** where the link keeps "of the Bear". It can be the suffix or one of the numbers at the end. Whether two pieces are the same can also be told by their names.

## Numbers used in the proposal

Runecloth brings 4 silver at a vendor ([ItemSparse](https://wago.tools/db2/ItemSparse?build=1.60.1.71619), item 14047), so 143 are 5 gold 72 silver.

## To settle in the game

- One line, with an item "of the ..." in the first slot of the backpack: `/run print((C_Container.GetContainerItemLink(0,1):gsub("|","!")))`
- The same check helps 10.13 of `extend-gold-tracker`, whether TradeSkillMaster knows such an item.

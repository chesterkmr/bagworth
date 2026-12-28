**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

A farm in melee looks better than it is. The tracker says 7 gold an hour, and then the smith takes 3 of them. Who compares two farms by the tracker compares without that.

## What Changes

The gold tracker shows what was paid for repairs in this session, beside the total, and what is left for each hour after them. **Total and the large number stay as they are.**

**From play**

- After two hours the tracker says 14 gold in Total and 7 gold an hour. At the smith you pay 3 gold 20. A line "Repairs" says 3 gold 20, and "After repairs" says 5 gold 40 an hour. Total still says 14 gold.
- At the same smith you sell your trash. Nothing changes, because sales do not count, as today.
- Your guild pays for the repair. No line comes, because it cost you nothing.

**The rules**

- **What counts is what leaves your own purse for a repair at a vendor,** one piece or all.
- **A repair is recognized by two signs together:** the price of a repair goes down, and the money goes down with it. If the guild pays a part, only your part counts.
- If both do not fit together, for example because something was sold in the same moment, the amount is taken from the price of the repair, and only if money was paid at all. If even that is unclear, nothing is counted, and a note says that a repair is missing.
- It counts from Start until the session ends, with Reset or at another dungeon, also during a pause (question 1).
- **The line comes only after the first repair.** Before that nothing speaks of repairs, also not a zero.
- "After repairs" is Total without the repairs, for the same time as the large number. If the repairs were higher than Total, it says so in words and shows no amount below zero.
- The best session, the bars, and what the history shows in its rows go by Total, as before.

**The first version:** both lines in the tracker, and both in the tooltip of a saved session. **Later:** ammunition, potions and flights, and "after repairs" by the auction price.

Not part of this change: any other cost, what is earned by sales, repairs that somebody else does for you, a warning about worn gear, and repairing by itself.

## What the player loses or is not told

- **The first repair of a session also pays for what was broken before it.** The game tells the price only at a vendor, so nobody can take that part off (question 2).
- **Who repairs only after the session has ended has no costs in it** (question 3), whether it has ended with Reset or because another dungeon has begun a new one. In the second case the repair counts for the new one.
- With the gold tracker switched off, and before Start, no repair is counted.
- Sessions from before the update have no repairs, and nothing says whether there were none or whether they were not counted.

## What it needs from the game

| Need | State |
|---|---|
| The price of a repair | Recorded: `GetRepairAllCost()`, 254 for all, and 228 after one piece was repaired |
| What was paid | Recorded for one piece and for all: durability and money change in the same frame, and the money goes down by exactly the price |
| Vendor opens and closes | `MERCHANT_SHOW`, `MERCHANT_CLOSED`. The second often comes twice |
| A sale in the same moment | Not recorded. Another addon sells first and repairs a second later |
| Repairs by the guild | Not confirmed that they exist here. If they do, durability changes without money (concluded) |

## What is saved

One number with the running session and one with a saved one, both missing without a repair. v0.0.15-alpha leaves them alone. If it goes on counting such a session, repairs of that time are missing. The next login sees that such a version has counted loot, as today, so a note can say it.

## Together with other changes

- **Builds on** `extend-gold-tracker`. **It replaces a part of its decision:** "Quest money, sales, mail, trades, auctions and costs" were left out there. Costs of repairs come in, everything else stays out, and what counts as loot does not change.
- `track-earnings` rejected watching the player's money, because it cannot tell loot from sales, repairs, mail or quests. That still holds for loot. Here the money is only looked at while a vendor is open, and only together with the price of the repair.
- **One file for the vendor,** shared with `remind-of-sold-items`. Whichever is built first brings it.
- `count-dungeon-runs` and `sum-loot-per-item` add to the same saved session.

## Capabilities
### New Capabilities
- `repair-costs`: what counts as a repair, both lines, and when there is none
### Modified Capabilities
- `earnings-tracker`, `tracker-windows`: the new lines in both forms
- `session-history`: what the tooltip of a saved session says

## Impact

One new file for the vendor, `Earnings.lua`, `Tracker.lua`, `HistoryWindow.lua` or `History.lua`, `Baggregate.toc`, a test for the vendor with the recorded orders, and `tests/window_spacing_test.lua`. Rough size: medium. No setting, so no room on the options pages is needed.

## To decide in the proper planning

1. **Does a repair during a pause count?** (a) Yes. (b) No, as with loot. **Recommended: (a).** Who leaves for the smith may press Pause first. It would be the only thing that counts in a pause, and the tooltip has to say so.
2. **Does the addon say that the first repair also pays for older damage?** (a) Yes, in the tooltip of the line. (b) Only in README. **Recommended: (a).** Else a short session after a long evening looks like a loss.
3. **What about a repair right after Reset?** (a) It is lost. (b) It goes to the session that was just saved, until the next Start. **Recommended: (a) at first,** and the tooltip of Reset says "repair before". With (b) a saved session changes afterwards.
4. **Does the history compare after repairs?** (a) No, only the tooltip tells. (b) A second best session. **Recommended: (a).** The large number stays the one of the vendor price, as settled.

## Assumptions to confirm

1. A repair at another smith on the way counts too, as long as the session has not ended, with Reset or at another dungeon.
2. In colorblind mode and with large text both lines follow the rules of the other rows.

## For the designer

- Two more lines in the large tracker, which with auction prices already has two more than without. They come only after the first repair, so the window grows while it is open, or keeps the room free.
- Where "After repairs" stands, so that nobody takes it for the main number.
- The small form: only the tooltip, or a line.
- The words for "repairs were higher than Total", and the note about a repair that is missing.
- The tooltip of a saved session, which has places, the auction price and the credit already.

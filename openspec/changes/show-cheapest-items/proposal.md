**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

Full bags stop the loot in the middle of a farm, and a beginner does not know what can go. The addon that solves this, Delete Cheapest Item, has about 680,000 downloads over several versions of the game. The price row knows every price already, but not which stack is the least worth.

## What Changes

A new sign in the price row, "Make room". Pointing at it lights up the three cheapest stacks in the bags, and the row names the cheapest one and its price. Nothing is deleted, sold or moved.

**From play**

- Your bags are full in the Barrens. You open them and point at "Make room". Five Ruined Pelts, five Broken Fangs and three Cracked Bills glow. The row says "Ruined Pelt x5" and "25 copper". You throw that stack away and loot on.
- Your Mining Pick would sell for 2 copper, the lowest price in your bags. It is never named, because it is a tool.
- Only potions, herbs and quest items are left. Nothing glows, and the row says that there is nothing it would name.

**The rules**

- **The stack decides, not the piece.** A slot is what gets free, so five fangs at 6 copper count 30.
- **Only what is on the list below can be named.** Whatever the addon does not know is left out. A stack that is missing costs a look, a wrong one can cost an item.

| Can be named | Never named |
|---|---|
| Gray items with a price | Anything without a price, blue or better, or soulbound |
| White and green weapons and armor that are not bound | Tools and fishing poles, shirts, tabards |
| Materials: see question 1 | Quest items, keys, bags, recipes, potions, food, ammunition, what spells use up, and "Everything else" |

- What lies in a quiver, a herb bag or the reagent bag is left out, because it frees no normal slot.
- While an item that could be named still loads, the row says "Loading...", because it could be the cheapest. With fewer than three, only those glow.
- The number in the row belongs to the named stack alone, not to all three. With every other sign it is the sum of what glows.

**The first version:** the sign, the three stacks, the name and the price. **Later:** a hint when the bags are full (question 3), "these two stacks fit into one" as a way that costs nothing, and a list of things that are never named.

Not part of this change: a button that deletes or sells, sorting, the bank, other bag addons, and a window for full bags.

## What the player loses or is not told

- A green piece can be worth more to an enchanter or in the auction house. Without auction prices the row cannot know and does not say so.
- White gear that you swap in and out is never bound, so it can be named. An item that you want to keep is named again each time (question 4).
- A stack can lie in a closed bag. The row then names it, and nothing glows for it, as today with every sign.

## What it needs from the game

| Need | State |
|---|---|
| Price, stack, bound, kind of item | There in every scan (`Bags.lua`) |
| What a bag is made for | Confirmed in the docs: second value of `C_Container.GetContainerNumFreeSlots`. Which number a normal bag has: not recorded |
| The moment "Inventory is full", only for question 3 | Confirmed: the game's own loot window waits for it. Whether it also comes with auto loot and quest rewards: not recorded |
| A price that no vendor pays | The game names 125 copper for Blinding Powder. The rules never name it, because it is "Everything else". Whether white gear has such prices is not known |

## What is saved

Nothing but the choice whether the sign is in the row, in `rowSigns` as for every sign. v0.0.15-alpha leaves it alone and shows no such sign.

## Together with other changes

- **Builds on** `add-highlight-row` and `space-price-row`, and on `name-auction-prices` for the word "Auction". It replaces no decision, but bends one: the sum in the row is that of what glows.
- **The page "Price Row" has room for exactly one more sign.** The types fill 13 of 14 places. `mark-unwearable-gear` may want the same place.
- With `explain-materials` the row could leave out materials of the professions that the character has.

## Capabilities
### New Capabilities
- `cheapest-items`: which stacks are the cheapest, what is never named, and what the sign shows
### Modified Capabilities
- `price-row`: one more sign, whose name and number belong to one stack
- `options-page`: one more box

## Impact

`PriceRow.lua`, `Bags.lua`, `Options.lua`, one new file without game functions that picks the stacks, with a test, and `tests/spacing_test.lua`. Rough size: medium.

## To decide in the proper planning

1. **What may be named?** (a) Only gray items: the safest, but often there are none. (b) Also white and green gear that is not bound. (c) Also materials. **Recommended: (b), and materials only while they have an auction price.** A vendor pays 1 copper for almost every enchanting material, also for a Large Brilliant Shard. By vendor price the row would name the most valuable things first.
2. **Which price decides while auction prices are on?** (a) The vendor's. (b) The higher of the two. **Recommended: (b).** Then a green piece that sells well is not named.
3. **What happens at "Inventory is full"?** (a) Nothing. (b) The row opens by itself. (c) The next time you open the bags, the three stacks glow at once. **Recommended: (a) first, then (c).** With closed bags nothing can glow, and a row that pops up in a fight is in the way.
4. **What if you want to keep a stack that is named?** (a) Live with it: two others glow too. (b) A click puts it on a list of your own, which needs a place where you can take it off again. **Recommended: (a) first.**
5. **Is the sign in the row at first?** Beginners never look for it on the page. **Recommended: yes,** although the row can then need one more line of signs.

## Assumptions to confirm

1. Three stacks, not a number of your choice. Of two with the same value the one that comes first in the bags is the cheaper one.
2. The sign works the same at a vendor and with free slots, and closed bags count too, as in every sum of the row.

## For the designer

- The sign and its picture. It must not look like a trash can (our rule for signs on items).
- The name of an item with its count where the short name of a sign stands today, also a long one, and which of the three glowing stacks it is.
- "Nothing to name", "Loading...", and the row with two prices.
- The last free box on the page "Price Row", or a new order there.

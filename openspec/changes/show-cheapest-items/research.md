# Research: the cheapest stacks in the bags

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game. "Table" is the client's own item table, `Item` and `ItemSparse` of build 1.60.1.71619, read as a file from [wago.tools](https://wago.tools/db2/ItemSparse?build=1.60.1.71619).

## Who solves it

- Seen: [Delete Cheapest Item](https://www.curseforge.com/wow/addons/delete-cheapest-item-forever) shows 680,302 downloads, for several game versions together. It is a window with a delete button. At least ten more addons on Forever copy the idea. JunkAway shows three slots and deletes nothing.
- Seen: only one thread on Forever about full bags while looting ([2408866](https://us.forums.blizzard.com/en/wow/t/2408866)). So the demand is known from downloads, not from complaints.
- Reported: all of these addons have a list "never suggest this". We have no place for such a click yet.
- Seen: a player lost an item that an addon destroyed for them ([2403554](https://us.forums.blizzard.com/en/wow/t/2403554)). We destroy nothing.

## What the table says about prices

| Item | Vendor pays | Why it matters |
|---|---|---|
| Mining Pick, Skinning Knife, Blacksmith Hammer, Fishing Pole | 2, 2, 3 and 4 copper | White, not bound, and the cheapest things in a beginner's bags. The first three are weapons of the kind "Miscellaneous" (14), the last is "Fishing Pole" (20) |
| Flint and Tinder, Copper Rod | 33, 24 | Tools that count as materials. Tools of this kind do not stack: only 16 materials that are not bound have a price and a largest stack of 1 |
| 25 of 27 enchanting materials, such as Large Brilliant Shard and Nexus Crystal | 1 | The vendor price says nothing about what a material is worth |
| Rough Arrow, Light Shot, Soul Shard, Hearthstone, Earth Totem | none | They drop out, because what has no price is never named |
| Blinding Powder | 125 | No vendor buys it, see below |

## The price that no vendor pays

- Reported: `C_Item.GetItemInfo` gives 125 for Blinding Powder, no vendor buys it, and the game's tooltip shows no price. One player bought 2,000 of them because of the number ([2427463](https://us.forums.blizzard.com/en/wow/t/2427463)). The table has the same 125.
- **Contradiction:** for Instant Poison the game's tooltip is reported to show a price ([2413605](https://us.forums.blizzard.com/en/wow/t/2413605)), but the table has none for ranks I to VI. Perhaps it was corrected since.
- `Bags.lua` counts 0 where the bags themselves say that an item has no value. Whether they do for Blinding Powder is not known. This is also a question about today's sum in the row.

## What the client allows

- Seen: `UI_ERROR_MESSAGE` with `ERR_INV_FULL` as its second value. The game's loot window waits for it (`Blizzard_UIPanels_Game/Mainline/LootFrame.lua:190-192`).
- Seen: `GetContainerNumFreeSlots(bag)` returns the free slots and the kind of the bag (`ContainerDocumentation.lua:297`).
- Seen: `GetContainerItemEquipmentSetInfo` exists (same file, `:158`). Whether players of Forever can make sets is not known, so no rule depends on it.
- Reported: deleting works only from the player's own click, and an addon's button skips the question of the game.

## To settle in the game

- Blinding Powder in the first slot of the backpack: `/dump C_Container.GetContainerItemInfo(0,1).hasNoValue`
- What kind each bag is: `/run for b=0,5 do print(b, C_Container.GetContainerNumFreeSlots(b)) end`
- Only for question 3, with full bags and auto loot on: `/etrace`, then loot. Does `UI_ERROR_MESSAGE` come?

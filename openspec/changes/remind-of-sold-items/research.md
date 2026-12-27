# Research: sold by mistake

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game.

## How often it happens

- Seen: [2420800](https://us.forums.blizzard.com/en/wow/t/2420800), 19 posts. Five players sold shoulders, a tabard or a ring and could not restore them, two of them while selling trash. One more disenchanted a piece, one destroyed one. All noticed it later.
- Seen: Blizzard's item restoration did not list Forever's own items there, nor many quest and dungeon pieces in [2423866](https://us.forums.blizzard.com/en/wow/t/2423866). On 2026-12-04 it showed no characters of Forever at all ([2438387](https://us.forums.blizzard.com/en/wow/t/2438387)). How it is today is not known.
- Seen, from Classic: [340404](https://us.forums.blizzard.com/en/wow/t/340404) with about 10,450 views and three more threads.

## What others do

| Addon | What it does |
|---|---|
| DontSellMySets (1,500 downloads) | Buys back by itself |
| KeepOrSell (32,600) | Warns in the chat |
| Item Lock (7,300), StayWithMe (330) | Keep an item from being sold. That needs hooks on the slots of the game, which our rules forbid |

None was found that simply reminds the player after the sale. **The mistake to avoid:** chat lines at the vendor annoyed players of Scrap ([#324](https://github.com/Jaliborc/Scrap/issues/324), only title and first lines read). So one line for each visit, and a switch.

## The order of a sale

Recorded in four sales (`github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/vendor.lua:311-368`):

- `ITEM_LOCKED(bag, slot)` comes first. 0.3 to 0.4 seconds later, all in one frame: `PLAYER_MONEY`, `BAG_UPDATE`, `MERCHANT_UPDATE`, `BAG_UPDATE_DELAYED`, `ITEM_COUNT_CHANGED`.
- At `MERCHANT_UPDATE` the list of sales is up to date, with the newest last.
- Buying something sends `MERCHANT_UPDATE` too, but adds nothing to the list. Buying back takes the entry out.
- `MERCHANT_CLOSED` came twice in 13 of 16 cases (`github.com/zmarotrix/ForeverAPI`, `docs/checks.md`).

## The vendor's window, seen in `Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua`

- `BUYBACK_ITEMS_PER_PAGE = 12` (`:2`). The list is read with `GetNumBuybackItems()` and `GetBuybackItemLink(index)` (`:263-267, 547-563`).
- **The page with the goods shows the last sale** at its lower edge, with picture, name, count and price (`:416-425`).
- The button for all junk shows only if `C_MerchantFrame.IsSellAllJunkEnabled()` is true (`:482`). Its question says "will not be able to buy them back" (`GlobalStrings/enUS.lua:19082`). JunkMate reports that the last 12 stay all the same. **The two contradict each other.**

## To settle in the game, in one visit to a vendor

1. `/dump C_MerchantFrame.IsSellAllJunkEnabled()`
2. Sell one green item by hand and two gray ones with the button for all junk.
3. `/run for i=1,GetNumBuybackItems() do print(i,GetBuybackItemLink(i)) end`, then once more after closing the vendor, at another vendor, after `/reload`, and after a new login.
4. The answers also show whether the button for all junk can push something good out of the list.

# Research: repair costs in the gold tracker

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game. W is `github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/repair.lua`.

## Who has it

- Per Hour, HIVE Farm, Farm Diary and Goldwise take repairs off the earnings. **NowForever lists them apart and leaves the earnings as they are,** which fits our rule best.
- Many addons have it, but few players were found asking for it (concluded). It is the idea with the least demand of the nine.

## How a repair looks

| Case | Recorded in W |
|---|---|
| One piece, with the hammer | `:401-481`. The price for all is 254. Then one `UPDATE_INVENTORY_DURABILITY` and `PLAYER_MONEY` in one frame, money 19,116 to 19,090. At the next visit the price is 228, so 26 were paid |
| All | `:603-751`. The price is 228. Then several durability events and one `PLAYER_MONEY` in one frame, money down by exactly 228 |

- **So there are two numbers that say the same:** the drop in the money, and the drop in the price of the repair, `254 - 228 = 26`. Each alone can be wrong. The money also changes with a sale in the same frame, and the price also drops if the guild pays (both concluded). Together they are safe.
- Durability also changes in a fight, but only downwards and with no vendor open.
- `MERCHANT_CLOSED` came twice in 13 of 16 cases (`github.com/zmarotrix/ForeverAPI`, `docs/checks.md`). Whatever adds up there has to stand that.

## The vendor's window

Seen in `Blizzard_UIPanels_Game/Mainline/`:

- `GetRepairAllCost()` returns the price and whether anything can be repaired (`MerchantFrame.lua:961, 977`).
- The buttons call `RepairAllItems()`, and `RepairAllItems(true)` for the guild (`MerchantFrame.xml:268, 383`). A hook behind that call is possible, but the two numbers above do not need one.
- If the money of the guild is not enough, the player pays the rest (`MerchantFrame.xml:346-372`). The drop in the player's own money stays right then.

## What our own code says

- `isUsable` in `Tracker.lua:635` must not ask for a new field, or the update would lose a running session.
- `ns.toEntry` in `Earnings.lua:437` makes the entry of the history, and `ns.getBest` goes by its `copper`. A field of its own for the repairs leaves both alone.
- The tracker listens to loot only while a session runs. Repairs during a pause need a listener of their own (question 1).

## To settle in the game, in the same visit to a vendor as for `remind-of-sold-items`

1. In a guild, at a smith: `/dump CanGuildBankRepair()`. If true, one repair by the guild.
2. `/run local f=CreateFrame("Frame") for _,e in ipairs({"PLAYER_MONEY","UPDATE_INVENTORY_DURABILITY","MERCHANT_UPDATE"}) do f:RegisterEvent(e) end f:SetScript("OnEvent",function(_,e) print(GetTime(),e,GetMoney(),(GetRepairAllCost())) end)`. Then repair one piece, repair all, and sell something right before a repair.

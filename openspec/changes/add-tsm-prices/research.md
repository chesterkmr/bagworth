# Research: prices from TradeSkillMaster in the price row

Findings, not decisions. TradeSkillMaster (TSM) v4.15.15, client build 71619, 2026-12-26. **Nothing was run in the game.** **S** = seen in the source, **R** = reported by others, **C** = our conclusion. T/ = the folder of TradeSkillMaster v4.15.15. Numbers in brackets are the sources at the end.

## TSM on Forever: yes, with real price data

- S: one package for all clients, no cut-down edition. Its single TOC lists 16001 (`T/TradeSkillMaster.toc`). R: Forever support came with 4.15 for the launch on 2026-11-04 (date only from a search result). The earliest file page read is v4.15.4 of 2026-11-07, for 1.60.1 [1].
- S: the desktop app delivers Forever data through the addon TradeSkillMaster_AppHelper, about 7,500 to 8,100 priced items per source in the file of 2026-12-26.
- S: own scans fill no `DB...` source, only the app file does (`T/LibTSMService/Source/AuctionDB/AuctionDB.lua:135-187`). R: tested in game, a TSM search changed nothing [2]. **Without the app there is no TSM market price.**
- S: realm data counts per realm and faction (`T/LibTSMService/Source/AppHelper/AppHelper.lua:416-426`). C: a character elsewhere gets only region prices, unless the app also loads that realm.

## `TSM_API`

All S, `T/App/API.lua`.

| Function | Line | Gives | Raises an error for |
|---|---|---|---|
| `ToItemString(link)` | 323 | The item string, nil if unreadable | Anything but a text |
| `GetCustomPriceValue(source, itemString)` | 279 | Whole copper for ONE item, or nil and a text, never 0 | nil, a link or a bare number as item (535-544) |
| `IsCustomPriceValid(text)` | 269 | true, or false and a text | Anything but a text |
| `GetPriceSourceKeys(table)` | 244 | Fills the table | No table |
| `GetPriceSourceDescription(key)` | 256 | The label | An unknown key |

- An invalid price string gives nil, no error. Calling with a colon raises one (554).
- No callback for prices and no age of the data. Prices load once, at `PLAYER_LOGIN`. New ones need a `/reload`. C: safe from `PLAYER_ENTERING_WORLD` on. Before TSM's own `ADDON_LOADED` a price call would raise an error.

## Price sources

| From | Source | What it is |
|---|---|---|
| App, realm | `DBMarket` | 14-day average of listings, recent days weigh more, outliers thrown out [3][4] |
| | `DBMinBuyout` | Cheapest listing in the last snapshot |
| | `DBRecent` | Like `DBMarket`, last snapshot only |
| | `DBHistorical` | 60 days |
| App, region | `DBRegionMarketAvg`, `DBRegionHistorical` | |
| | `DBRegionSaleAvg` | What TSM users really paid |
| Without the app | `VendorSell`, and `AvgSell` and others | The latter from the player's own sales. `Destroy` uses `DBMarket` |

- No source falls back to another; `first(A, B)` does that. TSM's own defaults are mostly `DBMarket` (S, `T/LibTSMSystem/Source/AddonSettings/Schema.lua:187-188, 229, 239`).
- Measured: `DBMarket` is over 3 times `DBRegionSaleAvg` for 9% of items, over 10 times `DBRegionMarketAvg` for 1%. Item 3371: `DBMinBuyout` 113 copper, `DBMarket` 7.

| Kind of item | What TSM says |
|---|---|
| Bound | The price of an unbound one, TSM never learns that it is bound (C) |
| Gray | Often a price. Item 7073 has 13 copper, region 96, really sold for 6 (S) |
| Random suffix | The price of the base item for every suffix (S, `AuctionDB.lua:221-229`; R [5]) |
| Charges | No difference (C) |
| Never in the auction house | nil. Hearthstone and key 5396 have none (S) |
| Containers | Bags have prices, the 2 lockboxes and 2 clams tried have none (S) |
| Quest items | Not checked one by one. C: bound ones none, tradable ones may have one |

## Other addons

S from code, R from their page. Downloads not compared.

| Addon | Price | Bound, gray | No price | Shown as |
|---|---|---|---|---|
| Kezan, Forever [5] | `DBMarket`, can be chosen | Both at vendor price | Vendor price | One number |
| BagValue, Forever [6] | The lower of `DBMinBuyout` and `DBMarket` | Bound left out | Adds nothing | Vendor and auction on two lines |
| BankGold, Forever [7] R | Auctionator, then `DBMinBuyout` | Bound left out | "No price", adds 0 | One number, "before Auction House fees" |
| MoneyLooter [8] | `DBMarket`, can be edited | Bound: vendor price | Vendor price | One number |
| LootAppraiser Reloaded [9] | `DBRegionMarketAvg`, can be chosen | Bound at vendor price or ignored | | One number |
| RPGLootFeed [10] | `DBMarket`, fixed | Bound not checked | Nothing | One or both, by choice |

Only Forever Price Broker names the 5% cut as subtracted (R [11]). Not looked for in the others.

## To avoid

| | What happened | So |
|---|---|---|
| A1 | R: errors "must be a TSM item string: nil" in two addons [12][13] | Check the item string for nil first, and use `pcall` |
| A2 | R: with TSM switched off, RPGLootFeed overwrote the player's choice [14] | Never change the saved setting |
| A3 | R: MoneyLooter's fallback to another addon brought absurd prices, "BoEs priced at 5k gold" [15] | Stay inside TSM |
| A4 | R: one lone listing made a 2-silver scroll worth 30 gold (Auctionator) [16] | Not `DBMinBuyout` |
| A5 | C: "Baggregate" loads before "TradeSkillMaster" | Look `TSM_API` up at each use, never once at load |
| A6 | R: CraftWise lags with up to thousands of uncached calls; TSM is suspected, not proven [17]. S: TSM caches every answer, nil too | Ask once per item in the bag scan, not at every redraw |
| A7 | R: a TSM rewrite broke ArkInventory in 2018 [18] | Use only `TSM_API` |

Taint: no report found. C: none expected, plain reads only.

## What is allowed

- S: all rights reserved, no copying or modified versions. The license says nothing about calling the API or using the name (`T/LICENSE.md`).
- R: Kezan says TSM's data terms ask for a credit and a link wherever its prices are shown [5]. Not checked.

## This client

S, build 71619, `AddOnsDocumentation.lua`.

- Not installed: `C_AddOns.DoesAddOnExist(name)` is false (:32).
- Running: second value of `IsAddOnLoaded(name)` (:322).
- Installed but neither: switched off or refused. `IsAddOnLoadable` gives the reason (:304), `GetAddOnEnableState` the switch (:98). Blizzard uses these in `Blizzard_AddOnList/AddonList.lua:28, 363-374, 607`.
- Bound: `isBound` is already in `ns.readSlot` (`Bags.lua:52`). Read it fresh each time.

## Tracker and history

- S: LootAppraiser saves each item's value at looting and the source's name per session. No later repricing found.
- R: Kezan follows prices while running and freezes at Stop [19].
- OmnyForever reprices on request, which needs the saved items [16].
- S: our sessions keep only sums, no items (`Earnings.lua:8-14, 178`), so old sessions can never get a TSM price.

## Not confirmed, with a line for the chat

1. That TSM answers here: `/dump TSM_API.GetCustomPriceValue("DBMarket","i:2589")`. Should be near 22. Two authors report that such calls work on Forever [2][19].
2. Suffix items, with a green "of the ..." in the first backpack slot: `/dump TSM_API.ToItemString(C_Container.GetContainerItemInfo(0,1).hyperlink)`
3. TSM off: `/dump C_AddOns.DoesAddOnExist("TradeSkillMaster"), C_AddOns.IsAddOnLoaded("TradeSkillMaster")`. Should be true, false, false.
4. TSM's data terms: the owner has to read them on tradeskillmaster.com, which does not allow AI agents.

## Sources

1. curseforge.com/wow/addons/tradeskill-master/files/9498961
2. github.com/slinkardbrandon/Marginator/issues/8
3. support.tradeskillmaster.com/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean
4. support.tradeskillmaster.com/en_US/tsm-auctiondb/auctiondb-market-value
5. github.com/ogchicken/kezan, `Integrations/TsmPrices.lua`, issue 3 (MIT)
6. github.com/ckpei7ka/BagValue, `Price.lua`, `Scan.lua`, README (MIT)
7. curseforge.com/wow/addons/bankgold-bag-bank-auction-value
8. github.com/will0w7/MoneyLooter, `core/Core.lua`, `data/Constants.lua` (MIT)
9. github.com/berickus/LootAppraiserReloaded, `Core/Const.lua:95`, `Core/LootProcessing.lua:93-148`, `Core/SessionHistory.lua:76-195`
10. github.com/McTalian-WoW-Addons/RPGLootFeed, `AuctionIntegrations.lua:160-172`, issue 601 (MIT)
11. curseforge.com/wow/addons/forever-price-broker
12. github.com/Pierre-Sassoulas/grey-handling/issues/39
13. github.com/scrable/TradeSkillMaster_PriceChecker/issues/9
14. RPGLootFeed issue 543
15. MoneyLooter issue 24
16. github.com/Omnyseus/OmnyForever, `.scratch/golddigger/issues/11-reprice.md`
17. github.com/velibkolay/CraftWise/issues/451
18. github.com/arkayenro/arkinventory/issues/1064
19. Kezan issues 3 and 33

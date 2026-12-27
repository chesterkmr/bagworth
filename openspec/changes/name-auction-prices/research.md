# Research: the credit for the auction prices, and the word for them

Findings, not decisions. In our own words, not those of the site.

## The terms for the price data

- The site tradeskillmaster.com refuses AI agents and automated tools in general, also through the user's browser. It names one address for automated use: `/public-data`. The main session read only that page, on 2026-12-27, because the owner named it. **No agent may open anything else there.**
- What its terms of use say, in short: the data may be used for free, in addons too. Wherever it is shown to other people it has to be credited with the words "Pricing data from TradeSkillMaster" and a link to tradeskillmaster.com. The data itself may not be sold or republished in bulk; showing prices inside a product is fine. A project must not present itself as TradeSkillMaster or as endorsed by it. The data comes without any guarantee. Permission can be withdrawn from whoever breaks the terms. They apply together with the site's Terms of Service.
- **What they do not settle:** they are written for the price files on that page. Baggregate does not download these. It asks the player's own TSM addon in the game. So following them is our reading and not a confirmed permission. The Terms of Service have not been read; only the owner can do that.
- v0.0.13-alpha to v0.0.15-alpha show TSM's prices without that credit in the game. README and CHANGELOG name and link TSM.

## The word in the client

Read by the designer on 2026-12-27 in `Resources/GlobalStrings/<language>.lua` of the dump `Ketho/BlizzardInterfaceResources`, branch `forever`. The line is the same in every language. The file for Italian is a copy of the English one.

| Text of the client | English | German | French | Spanish | Portuguese | Russian | Fits? |
|---|---|---|---|---|---|---|---|
| None for one "Auction" | | | | | | | |
| `AUCTIONS` (1150) | Auctions | Auktionen | **Ventes** | Subastas | Leilões | Аукционы | No. It is the heading over a player's own auctions, and in French it says "sales" |
| `BUTTON_LAG_AUCTIONHOUSE` (3004) | Auction House | Auktionshaus | Hôtel des ventes | Casa de subastas | Casa de leilões | Аукционный дом | Right in meaning everywhere, but about twice as wide as "Vendor" |
| `BATTLE_PET_SOURCE_3` (1707), in use | Vendor | Händler | Vendeur | Vendedor | Comerciante | Торговец | |

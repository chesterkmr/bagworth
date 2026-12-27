# Research: income log, TSM value and list behaviour in the gold tracker

Findings, not decisions. Client source build 1.60.1 (71619), 2026-12-27. **Nothing was run in the game.** **S** = seen in the source, **R** = reported by others, **C** = our conclusion, **?** = not confirmed. Docs/, W and the client dump as in `forever-api.md`. Scroll/ = `Blizzard_SharedXML/Shared/Scroll/`. Numbers in brackets are the sources at the end. TSM basics are in `add-tsm-prices/research.md`.

**In short**
- The closest relative, Per Hour (Forever), shipped such a log and stopped archiving single lines eight days later. Its limit of 1,000 lines had made saved item totals incomplete [1].
- By the docs, loot and coin messages are not hidden in dungeons or battlegrounds. The one hidden line reported came from a different event.
- The link of an item changes when the character levels up, so it cannot be used to group lines.

## A. Income log

**A1. How single incomes are shown**

| Addon (client) | One line | Time | Order, limit |
|---|---|---|---|
| Goldwise (Forever) [2] S | When, who, what, where, amount | "27 Dec 14:05" | Newest first. 400 lines for all characters. Loot of 15 minutes in one zone becomes one line |
| Per Hour 1.6 to 2.0 (Forever) [1] S | Item, count, value | Local clock | 1,000 per session, details of the last 20 of 100 sessions |
| Per Hour since 2.1 [1] S | One row per item: last time, count, total | Time of the last one | Highest total first, 100 sessions |
| Gold Digger [3] R | Time, source, amount | Yes | 11 per page, opens at the newest, limit can be set |
| TSM Ledger S, T/`App/MainUI/Ledger/LedgerTransactionsScrollTable.lua:17-61` | Item, player, type, stack, each, total | Age | Can be sorted, last 30 days at first. Sales within 5 minutes are joined |
| MoneyLooter (Forever, Retail, Classic) [4] S | "2x", icon, item, value | None | Newest last, 200 lines |
| LootAppraiser [5] S | Item, count, value | Saved, used for the export | No limit found |
| Journalator (Retail, Classic) [6] S | Item, zone, count, age | Age | Can be sorted, one store per month |

- Not looked at closely: Accountant Classic and Farmer. My Loot History groups by item, with an optional "Last looted" column (R).
- The game itself has "Chat Timestamps" for its loot lines in the chat (S, dump `enUS.lua:22878`). They carry no value (C).
- **Players ask for the sum per item beside single lines** (R): MoneyLooter #12, LootAppraiser #38 ("instead of showing each loot step"). They also want to leave one item out: FarmLog #2, MoneyLooter #28 and #34.

**A2. What is saved, and limits**
- S: LootAppraiser saves number, link, count, value and time per line, plus name and bonus data.
- S: TSM stops at 55,000 records per type and realm, "without WoW corrupting" the file, and tells the player when it cuts (T/`LibTSMService/Source/Ledger/Transactions.lua:64-65`). GoldPerHour (kejith) keeps 50 feed events and 200 sessions with the 50 best items per category, and saves no links in its global item rows [7]. LootTracker keeps 100 sessions [8].
- R: old data slows loading (Journalator #102), and a search froze the game for 30 seconds with "script ran too long" (#105). An old limit of 65,536 lines per file is said to be fixed since 4.2 [9].
- Measured with LuaJIT on a PC, not in the game:

| Form of a line | In the file | In memory | 20,000 lines read in |
|---|---|---|---|
| Table with link | 148 bytes | 279 bytes | 25 ms |
| Table with item number | 90 bytes | 274 bytes | 20 ms |
| One text | 27 bytes | 75 bytes | 5 ms |

- **C: sensible is 1,000 lines per session, and lines only for the last 20 sessions.** That is at most 3 MB with links. An entry without lines stays about 180 bytes, so the list of sessions itself still needs no limit.

**A3. Income beyond looting**
- S: Per Hour adds quest money and reward items, and leaves out sales, mail, trades and purchases. Goldwise keeps real gold and loot value in two books that never mix. GoldPerHour has "Gold/h", valued at pickup, and a separate "Cash". Kezan shows quest and trade gold outside all its sums [10].
- **The common rule: loot counts at pickup, and selling it later adds nothing.** Ours is the same (`track-earnings`).
- R: adding the player's money to the messages went wrong again and again. GoldPerHour counted coins, group shares and quest gold twice (0.12, 0.22.0, 0.22.1), because the chat line can come up to 1 second after the money. LootTracker needed about ten versions (0.4.181 to 0.4.196) to match sales with loot. MoneyLooter #14: far too much gold.
- C: "each gold income" means each looted item and coin in farm trackers, and each change of money in ledgers. For our tracker the first fits. The extra asked for most is quest money (FarmLog #30). `QUEST_TURNED_IN` brings the amount, but is reported to come late or never.

## B. TSM value in a session

**B4. Market and vendor value**
- S/R: nearly all show one sum: market value, else vendor price. Gray and bound items always count at the vendor price (Per Hour, Goldwise, Kezan, GoldPerHour, Plunder Per Hour). MoneyLooter adds a least price per quality.
- S/R: Goldwise and Plunder always subtract the 5% cut. In Kezan and GoldPerHour it is a setting. Our price row does not.
- S: in our price row an item without a TSM price adds nothing to the TSM line, and the vendor price does not take its place (`Summary.lua`, assumption 2 of `add-tsm-prices`). C: as the only gold per hour, that would come out too low.
- R, complaints: gray items at 2 to 3 times the vendor price (MoneyLooter #28), green gear that nobody buys (FarmLog #3, #36), "one silly listing makes a run look like a fortune" (Goldwise 1.1.0).
- S: Kezan calls a price doubtful when it is over 10 times the highest of its own earlier ones, or over 10,000 times the vendor price. Such a session sets no record.
- R: one KiwiFarm player asked for both values side by side (#9), as our price row does.

**B5. Fixed at the loot, or read again**
- S: fixed in Per Hour, LootAppraiser and Goldwise. Kezan follows prices until Stop, then freezes, with "re-price" on request.
- Fixed: one item can have two prices in a session. What was looted while TSM was off has none (C).
- Read again: FarmLog values the row anew but only adds to its total, so the two drift apart (S, `FarmLog.lua:2214-2245`). Items that are not loaded can turn into 0 for good (S, Kezan's `Repricing.lua` guards against it).
- C: TSM loads prices only at login, so within one login both ways give the same.

**B6. Will it be soulbound?**
- `C_Item.GetItemInfo(link)`, return 14 (`Docs/ItemDocumentation.lua:651`). It comes in the same answer as the vendor price and is missing while the item loads, so our waiting list covers it.
- S: three Forever addons decide this way. 1 (pickup) and 4 (quest) are bound. 0, 2 (equip) and 3 (use) can be sold when freshly looted (Kezan `ItemFacts.lua`, Goldwise `Loot.lua`, LootTracker `Pricing.lua:97-102`).
- `isBound` exists only for a slot in the bags. Tooltip data has a line type for it (`ItemBinding` 20) but adds nothing here (C).
- Do not go by the class "quest": it holds things that can be sold, such as Darkmoon cards (S, `mark-item-types/research.md`). Kezan does and undervalues them (C).
- ? The value for a piece that binds when equipped was seen in the game only through our "BoE" mark, for one on pickup not at all.

## C. This client

**C7. Long lists**
- Both histories use `WowScrollBoxList`, `MinimalScrollBar` and `CreateScrollBoxListLinearView` (`HistoryWindow.lua:217, 218, 452`). Only visible rows exist, so 1,000 lines are fine. The game's own event log keeps 1,000 in the same list (`Blizzard_EventTrace.lua:5, 733-740`).
- **Growing while the player reads:** the list keeps its distance from the top (`Scroll/ScrollBox.lua:154-185`). A line added at the end moves nothing. One added at the top pushes everything down by a row (C). The game appends, and follows only if the player was at the end (`Blizzard_EventTrace.lua:667-684`).
- `SetDataProvider` for each loot rebuilds all visible rows, so tooltip and highlight go. `Insert` or `InsertAtIndex` on the same provider keeps them (`Scroll/ScrollBoxListView.lua:711-745`).
- Our `measure` goes over all entries at every drawing (`HistoryWindow.lua:258-260`). With 1,000 lines per loot that is wasteful (C).
- Tooltip: `GameTooltip:SetHyperlink(link)`. Shift-click: `HandleModifiedItemClick(link)` (`Blizzard_ItemButton/Mainline/ItemButtonTemplate.lua:372`). Avoid `SetItemRef`: it opens a panel (`Blizzard_UIPanels_Game/Mainline/ItemRef.lua:6-26`), and MoneyLooter blocks it in fights. No taint reports found for a list of one's own.
- History rows take no clicks, so that the window can be dragged by them (`HistoryWindow.lua:408`). Opening a log by a click on a row goes against that.

**C8. Clock time**
- `GameTime_GetFormattedTime(hour, minute, true)` follows the player's 12 or 24 hours (`Blizzard_FrameXMLUtil/GameTimeUtil.lua:9`). It has no seconds. With seconds: `TimeUtil.BetterDate(format, time)` with the client's `TIMESTAMP_FORMAT_...` texts (`TimeUtil.lua:46`; dump `enUS.lua:22880-22886`).
- Our history saves `GetServerTime()` and shows only the local day, with `date("*t")` and `FormatShortDate` (`HistoryWindow.lua:51-52`).
- **The clock at the minimap shows realm time unless the player changes it** (`timeMgrUseLocalTime` is "0", dump `CVars.lua:1621`), `date` shows the computer's time. The two can differ by hours. ? `C_DateAndTime.GetServerTimeLocal()` may give realm time; how it behaves is not known.

**C9. The two messages**
- **Hidden text:** the docs mark 41 chat events as hidden in boss fights, PvP matches, dungeons and raids. `CHAT_MSG_LOOT`, `CHAT_MSG_MONEY` and `CHAT_MSG_COMBAT_XP_GAIN` are not among them, `CHAT_MSG_SYSTEM` is (`Docs/ChatInfoDocumentation.lua:1814, 1841, 1458, 2455`; the rule in `SecretPredicatesDocumentation.lua:65`). That explains MoneyLooter #43. It fits the 3,491 readable ones counted by ForeverAPI. ? A reading inside a battleground. Keep our check.
- **Several at once:** three loot lines of one body came in the same moment, each as its own event (S, W `quest.lua:4186-4191`). A second is too coarse to sort by.
- **Loot of others** comes through the same event, and the text tells it apart. The name in the event has the family name, `UnitName` has not (helloforever #39), so never compare names. A won roll prints "You won" and then "You receive loot"; we read only the second.
- **Level in the link:** item 750 reads `...:1:1491:...` at level 1 and `...:2:1491:...` at level 2 (S, W `quest.lua:4186, 5256`). FarmLog listed items twice until it cut the level out (its 1.9).

## Traps to plan for, most important first

1. **Totals never come from the lines.** Keep the sums `coins` and `items`. A limit on lines must not change an amount (Per Hour 2.1).
2. **Old sessions have no lines,** and one that is running during the update has sums but only later lines. Say so, or the log looks wrong.
3. **The waiting list loses the time.** It adds up counts by link (`Earnings.lua:158`), and a price can come much later. The line has to be written at the loot, its value later.
4. **Do not add the player's money** as a second source. That is where most double counting came from.
5. **Bound items need return 14, not `isBound`.** Unknown means no TSM price.
6. **One odd TSM price can make a session the best one.** Decide which value the best session and the bars use. Old entries have only the vendor value, so mixing the two makes them unfair.
7. **Group by item number and suffix, never by the whole link.**
8. **Say it when lines were cut off,** as TSM does. This is a silent loss.
9. **New lines must not move what the player reads,** and must not close the tooltip.
10. **Keep the order in which lines came.** Do not sort by time: equal seconds get shuffled, and the server time is reported to jump back.
11. **Name the clock** if it is the computer's time.
12. **A saved item number has no name after a login until the item loads.** A saved link has, but is larger and in the old language (C).
13. **`TSM.lua` offers only a bag scan.** The tracker needs a price for a link, with the same cache and the same limit of five errors.
14. **Do not measure all lines at each loot.**

## Worth taking, and what to leave out

- **Take:** joining quick repeats of one item into one line (Goldwise, TSM). The sum per item as a second view (MoneyLooter, Per Hour). A dash instead of 0 for a missing price (Per Hour).
- **Leave out:** mail, trades, auctions and costs, a price editor, export, filters, sources per mob. Each made those addons large, and the costliest bugs above come from the first three.

## Not confirmed, with the step that settles it

1. Loot lines in a battleground are readable: loot there with a running session. The note "Some loot could not be counted." must not come.
2. Bind type of an item that binds when picked up. With one in the first backpack slot: `/dump select(14, C_Item.GetItemInfo(C_Container.GetContainerItemInfo(0,1).hyperlink))` should be 1.
3. TSM reads a link "of the ...": still open as task 6.3 of `add-tsm-prices`.
4. Realm time: `/dump date("!%H:%M", C_DateAndTime.GetServerTimeLocal()), GetGameTime()` should show the same time twice.

## Sources

1. github.com/eavidaze/wow-addon-per-hour, `docs/gold-tracking.md`, `docs/performance.md`, `docs/releases/1.6.0-forever.md`, `2.1.0-forever.md`
2. github.com/PhearsumDev/goldwise, `Goldwise/Core.lua:607-629`, `Pages.lua:383-466`, `Loot.lua`, `CHANGELOG.md`
3. curseforge.com/wow/addons/gold-digger, files 7715943 and 7729801
4. github.com/will0w7/MoneyLooter (MIT), `data/Data.lua:23`, `ui/MainUI.lua:44-160, 295`, issues 12, 14, 28, 34, 43
5. github.com/berickus/LootAppraiserReloaded, `Core/SessionHistory.lua:76-107`, issue 38
6. github.com/TheMouseNest/Journalator (MIT), `LootByItem.lua`, `Archiving/Initialize.lua`, issues 102, 105
7. github.com/kejith/GoldPerHour (GPL-3.0), `README.md:12, 138-143`, `CHANGELOG.md`
8. github.com/TKExalia/LootTracker (MIT), `CHANGELOG.md`, `Session.lua:12`, `Pricing.lua`
9. wowace.com/addons/libstringstorage
10. github.com/ogchicken/kezan (MIT), `GLOSSARY.md`, `Core/PriceDoubt.lua`, `Core/Repricing.lua`, `Game/ItemFacts.lua`
11. github.com/E1ila/FarmLog, README and issues 2, 3, 30, 36; github.com/michaelnpsp/KiwiFarm, issue 9
12. github.com/fol2/helloforever/issues/39; github.com/zmarotrix/ForeverAPI, `docs/systems/ChatInfo.md:824-836`
13. curseforge.com/wow/addons/plunder-per-hour and /my-loot-history

**Not readable or not read:** comments on CurseForge (not in the page), the source of RPGLootFeed's loot history, tradeskillmaster.com (does not allow AI agents), one forum thread on lost settings (404). GitHub's search limit ended the search for further addons.

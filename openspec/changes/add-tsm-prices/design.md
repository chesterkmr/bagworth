## Context

The price row was built for this. Its middle is a list of prices with one entry (`createPrice` in `PriceRow.lua`), `ns.layOutPriceRow` counts them, and the page "Price Row" has a free place from 491 to 571. See `proposal.md` for the reasons.

**How the row and the page look and what they say is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** The numbers of the sheet win. This file does not repeat them. What is known about TSM is in [research.md](research.md) ("R").

**Sources.** T/ = the folder of TradeSkillMaster v4.15.15 as it is installed in the game. Its program files were read again for this plan, not its saved data, and nothing of them is copied here. UI/ = `Interface/AddOns/` of the client's source, branch `forever`, build 1.60.1.71619. Docs/ = `Blizzard_APIDocumentationGenerated/` in there. **Nothing was run in the game, except the line of task 1.2,** see "What was checked in TSM, and what was not".

**Words.** The *row*, its *signs*, *groups* and *middle* are those of `add-highlight-row`. The *first price* is the vendor's, the *second* TSM's. The *columns* are the names "Vendor" and "TSM" on the left and the sums on the right, together the *block*.

## Goals / Non-Goals

**Goals:**
- One file knows the other addon. The rest gets a number or nothing.
- The first price takes the same way as today. Nothing that TSM does can reach it.
- TSM is asked in a scan, never at a redraw and never while the player points.
- With one price every place, size and text of the row is as before.

**Non-Goals:**
- Prices from other addons, or a place to plug them in.
- A second price in `Tracker.lua`, `Earnings.lua` or a tooltip.
- A new rule in `RowLayout.lua`.

## Decisions

### TSM

**1. A new file `TSM.lua` is the only one that calls `TSM_API` and asks the client about TSM,** in the way of `Zones.lua`: it draws nothing and listens to nothing. It stands in the TOC after `Bags.lua`, whose `ns.scanBags` it calls.

| Function | What it does |
|---|---|
| `ns.getTSMState()` | Returns `"works"`, `"notInstalled"`, `"switchedOff"`, `"notLoaded"`, `"noPrices"` or `"failed"`, decision 2 |
| `ns.addTSMPrices(items)` | Gives the items of a scan their second price, decision 4 |
| `ns.isTSMOn()`, `ns.switchTSM(isOn)` | The choice of the player, decision 11 |

- *Rejected:* asking TSM in `Bags.lua`. That file reads slots, and its tests would need a second addon.

**2. Which state applies,** first match wins. The names of the states are those of the sheet, "When the second line is there".

| | State |
|---|---|
| TSM has failed five times since the files were loaded (decision 6) | `failed` |
| TSM has told a price for a test item since then | `works` |
| The second value of `C_AddOns.IsAddOnLoaded` is false, and | |
| - `DoesAddOnExist` is false | `notInstalled` |
| - `GetAddOnEnableState(name, guid)` is `None` | `switchedOff` |
| - else | `notLoaded` |
| One of the four test items has a price now | `works` |
| The fifth error came at one of them | `failed` |
| else | `noPrices` |

- `guid` is `UnitGUID("player")`, as Blizzard passes it (UI/`Blizzard_AddOnList/AddonList.lua:16, 28`). The docs mark it as one that can be hidden or missing, and `GetAddOnEnableState` takes no hidden value from an addon (Docs/`UnitDocumentation.lua:1241`, `AddOnsDocumentation.lua:98`). So if it is no text, or `issecretvalue(guid)` is true, the state is `notLoaded`. Its note is right in that case too.
- **`type(guid)` is asked first, and only then `issecretvalue(guid)`,** because the docs mark the parameter of `issecretvalue` with `Nilable = false` (Docs/`FrameScriptDocumentation.lua:287, 295`). An error there would come in the middle of a scan and outside of `pcall`, and the vendor price would not be drawn. `type` may touch a hidden value: the client asks it before `issecretvalue` too (UI/`Blizzard_SharedXML/Dump.lua:308-312`). Read, not tried.
- The test items are asked with their TSM names `"i:2589"`, `"i:2770"`, `"i:2318"` and `"i:2447"`, with the same price string as the bags.
- **Thin data.** The string falls back to the region, so a new or empty realm alone changes nothing. A wrong "no prices" needs a region in which nobody has listed one of four of the most common goods. TSM has next to nothing to say there. Then the row is as today and the page has note 4 (assumption 8). *Rejected:* letting any item in the bags prove it as well. For everyone without the desktop app, TSM would then be asked for all items at every scan.

**3. Only a yes is remembered. A no is worked out anew each time,** except the one after five errors. So no wrong answer can stay, whatever loads first.
- `ns.getTSMState()` is called at every scan while the switch is on, and at every drawing of the page, never at a redraw of the row. After a yes it asks nobody. After a no it asks the client a few short questions, and if TSM runs, TSM for the four test items. TSM answers those from its own cache.
- **Login and `/reload`:** TSM reads the app's data inside `PLAYER_LOGIN`, spread over ten frames that all hear this one event (T/`LibTSMWoW/Source/Service/Lifecycle.lua:21-23, 31-40, 61-74`; `LibTSMService/Source/AuctionDB/AuctionDB.lua:135-158`). So it is done before the player can open anything. If another addon opens the bags earlier, the answer is no, and the next scan asks again. One follows, because the client loads the bags after `PLAYER_ENTERING_WORLD` and fires `BAG_UPDATE` (`forever-api.md`).
- **An early no does not stick in TSM either:** it empties its cache of these sources when the data is there (T/`LibTSMApp/Source/Config/AuctionDBConfig.lua:63-76`).
- **TSM that is started later:** it has missed `PLAYER_LOGIN` and so never reads the data. The state is `noPrices` until the next login or `/reload`, which is true (assumption 20).
- **Never before TSM has loaded:** its price functions raise an error until then (T/`LibTSMTypes/Source/CustomString/Internal/Object.lua:168-170`). The second value of `IsAddOnLoaded` guards that.
- *Rejected:* working it out once after `PLAYER_ENTERING_WORLD`. If a later TSM reads its data a second later, the wrong no would stay for the whole session.

**4. The scan in `Bags.lua` calls `ns.addTSMPrices(items)` once, before it hands the list to the watchers.** What it hands on is as today, with two additions:

| Field | Value |
|---|---|
| `items.hasTSM` | `true` if the switch is on and the state is `works` after the last question, else missing. Also on an empty list |
| `item.tsmPrice` | Copper for one item. Missing if the item does not count or has no price |

- **An item counts if** `isBound` is false, `quality` is known and above Poor. Both come from this very scan, so a piece that was just worn is out at once, and an item of unknown quality comes in with the scan that follows when the game has loaded it.
- An item whose vendor price is still loading, or that has `hasNoValue`, is asked for like any other: TSM needs only the link.
- With the switch off nothing is asked, not even the state.
- One scan serves the row and its preview, so both have the same numbers.
- `ns.scanBags()` is new: it scans at once if anybody watches, and does nothing otherwise. The switch and Defaults need it.
- *Rejected:* asking in `ns.sumUpBags`, where sign and mark are asked. That runs at every redraw.

**5. Each link is asked for once and remembered until `/reload`,** also when TSM has no price, because its prices cannot change before that (decision 3).
- The way: `TSM_API.ToItemString(link)`, then `TSM_API.GetCustomPriceValue("first(DBMarket, DBRegionMarketAvg)", itemString)` (T/`App/API.lua:323, 279`).
- **If the first gives nil, the second is not called,** or it would raise an error (`:535-544`), and nothing is remembered. The next scan asks again. So a link that could not be read the first time gets its price later.
- Remembered by link and not by item number: TSM looks for the exact item first and then for the base item (T/`LibTSMService/Source/AuctionDB/AuctionDB.lua:213-233`), so two suffixes could have two prices one day.
- Only a whole number above 0 counts. nil, a text, 0, a negative number, a fraction, infinity and what is no number are "no price".
- **Why our own memory, although TSM has one:** TSM does not keep an answer that failed, so a broken item would fail at every scan (decision 6).

**6. Every call goes through `pcall`, and after the fifth error nothing is asked any more until `/reload`.** The state is `failed` from then on, already in the answer to the question at which the fifth error came. It is a state of its own with a note of its own, note 5 of the sheet: note 4 would send the player to the desktop app, which has nothing to do with it. The scan in which it happens already hands on no `hasTSM`, so the row goes back to one price at once. An item that failed is remembered as one without a price.
- **The limit protects TSM itself.** It counts how deep its price strings are nested, and an error inside leaves the count one too high (T/`LibTSMTypes/Source/CustomString/Internal/Object.lua:172-182`). At 100 it takes every string for an endless loop: it gives no more prices anywhere, also not in its own windows, and writes a line into the chat (T/`LibTSMApp/Source/Price/CustomPrice.lua:212-217`). `pcall` hides the error but not this. Read in the code, not tried.
- Five is ours: enough for a few broken items, and far from 100.
- `TSM_API` and both functions are looked up at each use, inside the function that calls them. If one is missing, that counts as "no price" and not as an error. Looking them up once does not work: our files load before those of TSM, because "Baggregate" comes before "TradeSkillMaster" (R, A5), and TSM makes the table while its own files load (T/`App/API.lua:30`).

### The sums

**7. `ns.sumUp(items)` in `Summary.lua` adds up the second price beside the first.** It returns two fields more, `tsmTotal` and `hasTSM`, the latter as in the list, and each group gets `tsmValue`. `total`, `loading`, `count`, `value` and `items` are worked out as today, by the same lines. `tsmValue` is `(item.tsmPrice or 0) * item.count`.
- What counts is decided in `TSM.lua` alone. `Summary.lua` adds what it gets.
- `loading` goes on to count only missing vendor prices.

### The row

**8. `ns.measurePriceRow(row, summary)` returns a table instead of a number,** so that one value carries everything that has to stay the same until the row makes room anew (decision 10):

| Field | With one price | With two |
|---|---|---|
| `prices` | 1 | 2 |
| `widest` | as today | the widest of N + 6 + S, "Sell Price", the names of the signs in the row, "Bags are empty" and "None in your bags" |
| `nameWidth` | 0 | N of the sheet |
| `sumWidth` | 0 | S of the sheet: also the sums of every sign in the row, in both lines, and the three words at 10 |

- All at `ns.scale`, as today. `layOut` passes `widest` and `prices` to `ns.layOutPriceRow` and puts `prices`, `nameWidth` and `sumWidth` into the plan that it returns. So `ns.planFreeRow` and `ns.arrangePriceRow` keep their parameters, and the preview in `Options.lua` needs no change.
- **`RowLayout.lua` stays as it is.** The rule with `prices` = 2, worked out with the file itself:

| W | Signs | widest | t | size | Result |
|---|---|---|---|---|---|
| 430 | 6 + 6 | 102 | 1 | 1 | beside, 1 line, 54, middle 106 |
| 430 | 6 + 6 | 142 | 1 | 1 | beside, 2 lines, 54, middle 250 |
| 430 | 6 + 6 | 246 | 1 | 1 | the same: the widest that fits there |
| 430 | 6 + 6 | 247 | 1 | 1 | beside, 3 lines, 76, middle 298 |
| 430 | 3 + 3 | 142 | 1 | 1 | beside, 1 line, 54, middle 250 |
| 430 | none | 142 | 1 | 1 | beside, 1 line, 54, middle 394 |
| 430 / .8 | 6 + 6 | 188 | 1 | .8 | beside, 1 line, 54, middle 213.5 |
| 430 / 1.5 | 6 + 6 | 142 | 1 | 1.5 | beside, 3 lines, 76, middle 154.67 |
| 430 / 1.5 | 6 + 6 | 188 | 1 | 1.5 | above, 106, letters 1 |
| 430 | 6 + 6 | 284 | 2 | 1 | beside, 3 lines, 102, middle 298 |
| 430 | 6 + 6 | 376 | 2 | 1 | above, 130, letters 2 |
| 178 | 6 + 6 | 142 | 1 | 1 | above, 106, letters 1 |
| 178 / 1.5 | 6 + 6 | 142 | 1 | 1.5 | above, 144, letters .779 |
| 178 | 6 + 6 | 284 | 2 | 1 | above, 116, letters 1.197 |

**9. Two prices in the row.** Each entry of `row.prices` gets a third text, `name`: `BATTLE_PET_SOURCE_3` and "TSM", in the font of the row's name. There are always two entries. `ns.arrangePriceRow` and `ns.fillPriceRow` go by `plan.prices` and hide what is not needed, the name of the first entry too.
- With one price everything is placed as today. The points of each text are cleared first, because a row can change between the two.
- **The block:** k = letters / t. f = the smaller of 1 and middle width / ((N + 6 + S) k). The block is (N + 6 + S) k f wide and stands in the middle of the middle. The names hang with their left edge on its left edge, sums and words with their right edge on its right edge. The heights of the lines are not multiplied by f, so the row's name never moves.
- **Letters:** names 10, sums 15 and words 12, each times letters times f. A word wider than the sum column shrinks to its width, but not below 10 x letters x f: S has room for it at that size.
- **A sum wider than its column** can only be there while the player points or while the row waits for room (decision 10). Then both sums get smaller by the same factor, until the wider one fits. The names stay as they are.
- **What stands there,** first match wins:

| | Vendor | TSM |
|---|---|---|
| A sign is pointed at, and it has no items | "None in your bags", once, without the names, in the middle of both lines | |
| The bags are empty | "Bags are empty", the same | |
| The sum of this line is above 0 | the sum | the sum |
| Something loads | "Loading..." | "Loading..." |
| else | `ITEM_UNSELLABLE` | "No price" |

- **No sum beyond 2^53 copper is written,** for neither price. `getMoneyText` in `PriceRow.lua` writes 2^53 in its place. From there on a number has no exact copper left, and an infinite one has none at all. `GetMoneyString` writes silver and copper with `%d` and may raise an error at that (UI/`Blizzard_SharedXML/FormattingUtil.lua:72-117`, concluded, not tried), and then the vendor price would not be drawn either. The player sees 900,719,925,474 gold 9 silver 92 copper, and nothing says that the sum is larger. Only a wrong price from TSM gets there.
- Sums and words are at .65 while anything loads, but not "None in your bags". The two names are never pale. The name above and the signs go by the first price alone, as today.

**10. When the row moves** is decision 13 of `add-highlight-row`. `need` is now the table of decision 8.
- There is more room needed if `widest` **or** `sumWidth` is larger than in `need`. A long name of a sign can hide that only the column got too narrow.
- If `prices` differs from `need`, `need` starts anew at once, as after a click on a setting. That happens only at the switch, at Defaults, after the fifth error, and when an early no has become a yes (decision 3).
- The lower edge stays, because the row hangs on the bags with its lower left corner. Left and right of the bags its upper edge is in line, as today.

### Setting and page

**11. The setting is `BaggregateDB.tsmPrices`:** `false` while the second price is off, anything else is on, missing at first. Only `ns.isTSMOn()` reads it. `ns.switchTSM(isOn)` writes nil or `false` and then calls `ns.scanBags()`, so that row and preview follow at once. **Nothing else writes it but Defaults.** What the state is does not matter for either.
- `ns.resetRowSettings()` in `PriceRow.lua` sets it back too and calls `ns.scanBags()` before it draws anew.
- v0.0.12-alpha does not know the field and leaves it as it is.

**12. The page** (sheet, "Page 'Price Row'" and "Texts").
- `addSwitch` gets one more value from `read`: whether the switch cannot be used now. Then the box is disabled, the label has `GRAY_FONT_COLOR`, and `box:DesaturateHierarchy(1)` takes the color off the art of the box, as the game does it (UI/`Blizzard_Settings_Shared/Blizzard_SettingControls.lua:309-312`). Otherwise the label has `NORMAL_FONT_COLOR` and the art its color. Each drawing sets all three. The other four switches give no such value and stay as they are.
- A click on the label asks `box:IsEnabled()` first, as the game does (`:617-621`). The template keeps the scripts for strip and tooltip while the box is disabled (`.xml:80`), and it brings the gray tick (`:95`).
- The tooltip is one text with an empty line between its three paragraphs.
- The state is asked at each drawing of the page, also with the switch off, because the note needs it. Each state but `works` has a note of its own, five in all (sheet, "Texts").

**13. No `OptionalDeps` in the TOC.** Nothing here needs TSM to load first: it is asked only in a scan or on the page, long after both have loaded, and `TSM_API` is looked up at each use anyway. The line would only change the order in which our files load for one group of players. Our rule is to add a field only when something needs it.

**14. If TSM's terms ask for more than the credit in README** (task 6.1):

| They ask for | What changes |
|---|---|
| A credit with a link where the addon is described | README has it. CHANGELOG and a later project page get it too |
| A credit where the prices are shown | One line below the switch on the page, `GameFontHighlightSmall`, such as "Prices: TradeSkillMaster, tradeskillmaster.com". From 571 to 601 there is room for one line. The designer places it |
| A credit in the row itself | The designer decides anew. The row has no room for a sentence |
| No use in other addons, or only after asking | The version does not go out with this change until the owner has asked them |

**Note of 2026-12-27:** settled in part with [`name-auction-prices`](../name-auction-prices/proposal.md). One page of the terms, `/public-data`, was read on that day, because the owner named it. What it says is in [its `research.md`](../name-auction-prices/research.md). The first three rows are answered with that change: the credit stands word for word in every place that shows a price, on pointing at it, and beside both switches. The last row stays open with the Terms of Service.

**15. Fight and taint.** Only reading: no hook, no script and no written field of TSM or of the game. None of the functions of decision 2 is protected (Docs/`AddOnsDocumentation.lua:32, 98, 322`), and bags can change in a fight, so all of it also runs then. What TSM keeps in its caches because of our questions is its own data, and TSM is no secure code.

## What meets

| What | What holds |
|---|---|
| The switch is off and TSM is gone | One price. The page has a gray box without a tick and the note |
| Defaults while TSM is gone | The choice is "on" again. The box is gray with its tick |
| TSM is switched off in the list while the player is in the game | It goes on running until `/reload`, and so does the second price |
| A larger sum in one line while the player points | Both sums get smaller, the names stay, the room comes afterwards (decisions 9 and 10) |
| The fifth error while the player points | The row goes back to one price at once. What is under the mouse then counts. An open page has note 5 at the same time |
| TSM fails at every question, and the switch is off | Only the page asks, four times at its first drawing. So note 4 stands there until the page is drawn again, and then note 5 |
| Loot of an item that TSM does not know | Only the first sum grows |
| The row and the page are open, and the player clicks the switch | One scan, both follow |
| A vendor price is missing for good | Both sums stay pale, as the first one does today |

## Where this makes the sheet exact

| Sheet | Here | Why |
|---|---|---|
| "The answer cannot change before the next `/reload`" | A no is asked again | decision 3 |
| Block wider than the middle "only over a separate bag at 150%" | Also at 100%, with sums wider than about 128, and at Text Size 200% with the largest ones | Worked out with `RowLayout.lua` and names 36 wide. The rule of the sheet covers it |
| 6 between names and sums | times letters / t | Otherwise the block would be up to 3 too wide where letters are smaller than Text Size |
| Nothing about a sum that is too wide while pointing | Both sums get smaller, the names do not | decision 9 |
| `AddonList.lua:17` | It is line 16 | |

The build sheet of `add-highlight-row` says that a row with two prices is 4 higher beside the signs, 58. Its decision 9 left that to this change. **54 is right:** the new sheet and `RowLayout.lua` agree.

## What was checked in TSM, and what was not

| | |
|---|---|
| **Read:** without the app's data the price string gives nil and a text, no error | Both sources are registered whether there is data or not (T/`LibTSMApp/Source/Config/AuctionDBConfig.lua:22-54`). Each then gives nil (`AuctionDB.lua:213-216`), `first` skips it (`LibTSMTypes/Source/CustomString/Internal/CodeGen.lua:72-81`), and the result is nil with a message (`CustomPrice.lua:127-134`) |
| **Read:** the result is a whole number, never 0 | `Object.lua:187-188`, `CustomString.lua:236-239` |
| **Read:** every answer is kept until the data is read anew, "none" too | `Sources.lua:88-95` in the folder of `Object.lua` |
| **Not checked:** the file with the prices from the app | It is data and not program. That all four test items are in it is taken from the sheet |
| **Seen in the game** on 2026-12-27: a whole number for one item | Task 1.2, asked in the chat and not by Baggregate: 22 for `"i:2589"`, with `DBMarket` and with our price string |
| **Not checked:** any other answer in the game | Tasks 6.2 and 6.3: the name that TSM gives to a link, items "of the ...", and the prices in our row |

## Risks / Trade-offs

- **TSM answers something else than what was read.** → In the game it has answered as read for one item so far (task 1.2). Tasks 6.2 and 6.3 show more. Until then nothing is lost: every way to fail ends in the row of today.
- **TSM changes its `TSM_API`.** → Decision 6. The row then has one price. Only `TSM.lua` has to change.
- **More work in a scan.** The first scan asks TSM for up to 128 links, later ones only for new links. A redraw measures up to about 70 texts, today 25. → Check 6.7. If it is too long, the sums of the signs are measured only when they have more characters than the widest one so far.
- **The row covers more of the screen for everyone with TSM.** → Assumption 13. The switch, a smaller size, or the coin.
- **Players take the market value for what they will get.** → The tooltip of the switch and README say what it is. *Rejected:* the prices that buyers have paid (`DBRegionSaleAvg`). They exist only for the region, and TSM itself uses `DBMarket` nearly everywhere (R, "Price sources").

## New names of the game

Each goes into `forever-api.md` with the task that uses it first, and into `.luacheckrc` if it is a global.

| Name | Source |
|---|---|
| `C_AddOns.DoesAddOnExist(name)`, `GetAddOnEnableState(name, character)`, `IsAddOnLoaded(name)` with `loadedOrLoading, loaded` | Docs/`AddOnsDocumentation.lua:32, 98, 322` |
| `Enum.AddOnEnableState` None 0, Some 1, All 2 | client dump, `LuaEnum.lua:287` |
| `UnitGUID("player")`, can be nil or hidden | Docs/`UnitDocumentation.lua:1241` |
| `GRAY_FONT_COLOR` | used in UI/`Blizzard_Settings_Shared/Blizzard_SettingControls.lua:310` |
| `frame:DesaturateHierarchy(desaturation)` | Docs/`SimpleFrameAPIDocumentation.lua:167` |
| Atlas `checkmark-minimal-disabled`, brought by the template | UI/`Blizzard_Settings_Shared/Blizzard_SettingControls.xml:95` |
| `BATTLE_PET_SOURCE_3` "Vendor" | client dump, `GlobalStrings/enUS.lua:1707` |
| `TSM_API.ToItemString(link)`, `GetCustomPriceValue(priceString, itemString)`: not the game's, but of another addon | T/`App/API.lua:323, 279`, v4.15.15 |

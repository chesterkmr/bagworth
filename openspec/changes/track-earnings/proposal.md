## Why

Players who farm want to know what an hour in a place brings in. Working that out by hand means writing down gold and items at the start and the end, and it goes wrong as soon as they sell, buy or repair in between.

## What Changes

- Add an earnings tracker in its own small window. It can be moved and stays visible while the bags are closed.
- It counts looted coins and the vendor price of every looted item. It shows gold per hour, the time, coins, items and their total.
- It runs only after the player presses Start. Pause, Resume and Reset control the session.
- Logging out pauses the session and keeps it. A `/reload` does not interrupt it. Time spent offline never counts.
- Quest rewards, purchases, crafting, mail, trade, bank and auctions are never counted, and selling the loot later adds nothing.
- The tracker opens from a button on the bag panel and with `/baggregate tracker`.

Not part of this change:
- A list of past sessions (`keep-session-history`). Its button gets the free corner at the bottom right of the window later.
- Auction prices. A price source such as TradeSkillMaster comes later. Until then only vendor prices count.
- An automatic pause when the player is away. The game hides that status from addons in dungeons, raids and battlegrounds.

**Builds on `show-bag-value`**, which is built: this change needs its panel for the button, its command, its price lookup and the parts both windows draw alike. It uses nothing of `highlight-bag-items`, but works in the same file, `UI.lua`, so that change's test has to keep passing.

## Capabilities

### New Capabilities
- `earnings-tracker`: measures the gold per hour a player loots in a session they start, pause and reset themselves

### Modified Capabilities

## Impact

- Two new Lua files, `Earnings.lua` and `Tracker.lua`, and two tests, `tests/earnings_test.lua` and `tests/tracker_test.lua`. The list of files in CLAUDE.md gets them too.
- `Bags.lua` shares its price lookup and `Summary.lua` its rule for the parts of the bar. `UI.lua` hands over what both windows draw alike, gets the Tracker button, and opens the tracker from the command. Apart from the button the bag panel looks and works as before.
- How the window looks is settled: layout "Ledger" with a Total line, in [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), approved by the owner on 2026-12-22.
- The addon saves the running session per character, so the TOC gains a second saved variable.
- **The plan rests on which messages the game prints for loot.** That is known from the game's texts, not from watching it, so the owner checks it in game (task group 5). Only reading and counting the loot depends on the answer (groups 6 and 7). The session, the window and its button come first and do not. If the result differs from the table in design.md, the plan is corrected before group 6.
- **From group 3 until group 7 is built, the window measures time but counts no loot.** No version is released in between.

## Assumptions, all but the first confirmed

These were chosen to fill gaps. The owner confirmed 4 to 13 as they stand on 2026-12-22; 2 and 3 say themselves how they were settled. 1 stays open until task group 5.

1. Herbs, ore, skins, fish, items from opened containers and items won by a roll count as loot, because the game appears to announce them the same way. Task group 5 checks this.
2. **Decided on 2026-12-22:** coins and items are shown on separate lines, with a Total line below them.
3. **In the approved mockup:** gold per hour shows "--" during the first minute, with the note "Shown after one minute."
4. Being away does not pause the session.
5. If the game hides a loot message, the session is marked as incomplete until it is reset. The hidden message may have been about another group member, so the mark can appear although nothing is missing.
6. Sessions are per character.
7. Reset asks for no confirmation and stops the clock. **Until `keep-session-history` is built, a reset session is gone.**
8. Using, destroying or trading away loot later does not subtract it.
9. Closing the window does not stop the session. Escape does not close the window, because players press it all the time while farming.
10. After login or `/reload` the window opens by itself if there is a session, so a paused one is not forgotten.
11. In Korean the game uses the same text for looted and for bought items. There the tracker counts only coins and says so in the window. The approved mockup shows how.
12. If the game crashes, everything since the last login, logout or `/reload` is lost.
13. If the game never delivers the price of an item, the item stays out of the sums, and the note that item information is loading stays until Reset. The tracker asks again after the next login.

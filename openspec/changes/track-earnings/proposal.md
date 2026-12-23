## Why

Players who farm want to know what an hour in a place brings in. Working that out by hand means writing down gold and items at the start and the end, and it goes wrong as soon as they sell, buy or repair in between.

## What Changes

- Add an earnings tracker in its own small window. It can be moved and stays visible while the bags are closed.
- It counts looted coins and the vendor price of every looted item. It shows gold per hour, the time, coins, items and their total.
- It runs only after the player presses Start. Pause, Resume and Reset control the session.
- Logging out pauses the session and keeps it. A `/reload` does not interrupt it. Time spent offline never counts.
- Quest rewards, purchases, crafting, mail, trade, bank and auctions are never counted, and selling the loot later adds nothing.
- The tracker opens from a button on the bag panel and with `/baggregate tracker`.
- **Added after v0.0.3-alpha:** once a share of group coins was counted, the window says that coins are the player's share, whoever loots.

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
- **The plan rests on which messages the game prints for loot.** Others have recorded the most important ones in this client: looted, bought and crafted items, herbs, ore and fish, items from quests, mail and trades, and coins looted alone and in a group. The owner did not check them first. What nobody has recorded is looked at in the game at the end (tasks 9.3, 9.4 and 9.7): skins, chests, pickpocketing, won rolls, opened containers, disenchanting, quest money and a boss fight.
- **From group 3 until group 7 is built, the window measures time but counts no loot.** No version is released in between.

## Added on 2026-12-23, after a report from a tester

A tester reported that the tracker counted loot of another group member. It could not be reproduced. Most likely it was the player's own share of the coins, which the game pays whenever anyone in the group loots ([lessons.md](../../../.claude/skills/wow-addon-development/references/lessons.md)). **The owner approved this on 2026-12-23, in these words:**

- "In a group the tracker says "Coins: your share, whoever loots." until Reset. Playing alone you never see it."
- What is counted and what is saved does not change. No window changes its size.

The look is in [build-sheet.md](build-sheet.md) and [mockup.html](mockup.html), in the parts marked "Added". **Their note that these parts wait for approval is outdated:** this approval covers them.

**It is built in group 8 of `keep-session-history` and checked in the game in group 9 there,** together with what Reset says from now on. That is described in `keep-session-history`, because it is about the history. This change is archived only after that.

## Assumptions to confirm

14. What comes out of an opened container counts as loot, and so does what is left of a disenchanted item. If the player looted that container or item in the same session, both count: a clam and then its meat. The surplus is small: a clam is worth a few copper, and the enchanting materials looked up have no vendor price. It also counts if the container came from a quest, the mail or a vendor. Leaving this out would need extra code that guesses which item was used up.
15. **A session you started before the update:** the older version did not note whether coins were a share. So the window explains the share only from the next one on. The amounts stay. There is no way to find out afterwards.

## Assumptions, confirmed

These were chosen to fill gaps. The owner confirmed 4 to 13 as they stand on 2026-12-22; 1 to 3 say themselves how they were settled.

1. **The owner's order of 2026-12-23:** herbs, ore, skins and fish count as loot, like what mobs and chests drop. Items won by a roll come from mobs too, so they count as well. Task 9.3 checks that the game announces skins, chests and won rolls as loot too.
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

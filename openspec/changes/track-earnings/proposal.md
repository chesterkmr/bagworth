## Why

Players who farm want to know what an hour in a place brings in. Working that out by hand means writing down gold and items at the start and the end, and it goes wrong as soon as they sell, buy or repair in between.

## What Changes

- Add an earnings tracker in its own small window. It can be moved and stays visible while the bags are closed.
- It counts looted coins and the vendor price of every looted item, and shows gold per hour.
- It runs only after the player presses Start. Pause, Resume and Reset control the session.
- Logging out pauses the session and keeps it. A `/reload` does not interrupt it. Time spent offline never counts.
- Quest rewards, purchases, crafting, mail, trade, bank and auctions are never counted, and selling the loot later adds nothing.
- The tracker opens from a button on the bag panel and with `/baggregate tracker`.

Not part of this change:
- A list of past sessions (`keep-session-history`).
- Auction prices. A price source such as TradeSkillMaster comes later. Until then only vendor prices count.
- An automatic pause when the player is away. The game hides that status from addons in dungeons, raids and battlegrounds.

**Depends on `show-bag-value`**, which must be built first: this change needs its panel for the button, its command, and its price lookup. It does not need `highlight-bag-items`.

## Capabilities

### New Capabilities
- `earnings-tracker`: measures the gold per hour a player loots in a session they start, pause and reset themselves

### Modified Capabilities

## Impact

- Two new Lua files, `Earnings.lua` and `Tracker.lua`, and a test file, `tests/earnings_test.lua`.
- `Bags.lua` shares its price lookup. `UI.lua` gets a button and passes `tracker` on from the command.
- How the window looks is not settled yet, only that it looks like a part of the game's own interface. The designer makes a mockup, and the owner approves it before the window is built.
- The addon saves the running session per character, so the TOC gains a second saved variable.
- **The plan rests on which messages the game prints for loot.** That is known from the game's texts, not from watching it. The first task checks it in game. If the result differs from the table in design.md, the plan is corrected before anything is built.

## Assumptions to confirm

These were chosen to fill gaps. The owner has not confirmed them.

1. Herbs, ore, skins, fish, items from opened containers and items won by a roll count as loot, because the game appears to announce them the same way. The first task checks this.
2. Coins and items are shown on separate lines, without a line that adds them up.
3. Gold per hour shows "--" during the first minute.
4. Being away does not pause the session.
5. If the game hides a loot message, the session is marked as incomplete until it is reset. The hidden message may have been about another group member, so the mark can appear although nothing is missing.
6. Sessions are per character.
7. Reset asks for no confirmation and stops the clock. **Until `keep-session-history` is built, a reset session is gone.**
8. Using, destroying or trading away loot later does not subtract it.
9. Closing the window does not stop the session. Escape does not close the window, because players press it all the time while farming.
10. After login or `/reload` the window opens by itself if there is a session, so a paused one is not forgotten.
11. In Korean the game uses the same text for looted and for bought items. There the tracker counts only coins and says so in the window.
12. If the game crashes, everything since the last login, logout or `/reload` is lost.

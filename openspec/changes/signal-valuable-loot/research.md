# Research: a signal for valuable loot

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Concluded:** our own. Nothing was run in the game. "Table" is the client's own item table, `Item` and `ItemSparse` of build 1.60.1.71619, read as a file from [wago.tools](https://wago.tools/db2/ItemSparse?build=1.60.1.71619).

## Who has it, and what went wrong

- LootAppraiser (3.1 million downloads, for Retail) is built around it. On Forever HIVE Farm, Kezan, Plunder Per Hour and Hourly have it.
- Seen: five requests and faults about the alert in [LootAppraiserReloaded](https://github.com/berickus/LootAppraiserReloaded/issues), numbers 3, 4, 24, 31 and 32.
- **The mistakes to avoid:** many sounds at once, which Hourly joins into one, and one odd auction price that sets off the alarm.
- Nobody was found asking for it on the forum of Forever. The demand is known from other addons only.

## What a vendor pays for rare things

Seen in the table. It shows why an amount alone finds little without auction prices.

| Item | Vendor pays |
|---|---|
| Formula: Enchant Weapon - Crusader, green | 75 silver |
| Green recipes, 667 with a price | 12 silver 50 in the middle |
| Blue recipes, 558 with a price | 11 silver 25 in the middle |
| Purple recipes, 83 with a price | 2 gold in the middle |
| Large Brilliant Shard and Nexus Crystal | 1 copper |
| Runecloth, for comparison | 4 silver each |

So 20 Runecloth are worth more to a vendor than Crusader. Some of the counted recipes may not be in the game.

## What our own code says

- `ns.countWaiting` knows link, count, price, quality and second price of each item that it has just counted (`Earnings.lua:380-407`), but it returns only whether the sum has grown and which lines have changed. The signal needs that list too, and so do the sums per item.
- An item whose price is missing waits and is counted later (`Tracker.lua:434-458`), so a late signal comes by itself. After a login old items can be counted too: `reopenLines` does that apart, "and nothing may light up" (`Tracker.lua:661-670`). The signal has to follow that.
- The amounts come first, then the second value and the lines, then the drawing (head of `Tracker.lua`). The signal belongs behind all of them.
- The rows Coins and Items flash for a moment when their amount grows (`Tracker.lua:430, 465`). So a second light in the same window has to be a clearly different one.

## Sounds

- Seen in `Blizzard_SharedXML/Mainline/SoundKitConstants.lua`: `LOOT_WINDOW_COIN_SOUND` (120, line 3), `UI_EPICLOOT_TOAST` (31578, line 120), `UI_LEGENDARY_LOOT_TOAST` (63971, line 235). That they are in the list does not prove that the client of Forever has the files.
- `FlashClientIcon()` lets the icon in the taskbar flash and has no limit in the docs. Left out: it is for players who look at another window.

## To settle in the game

- `/run PlaySound(SOUNDKIT.UI_EPICLOOT_TOAST)`, and the same with `UI_LEGENDARY_LOOT_TOAST` and `LOOT_WINDOW_COIN_SOUND`. Is there a sound, and is it heard in a fight?

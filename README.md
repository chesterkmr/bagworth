# Baggregate

A WoW Forever addon that shows what your bags are worth, and how much gold and XP you make per hour.

- Open your bags, and a row above them shows the vendor price of everything you carry.
- Point at a sign in that row, such as the sword or the green ring. Your weapons or your green items light up in the bags, and the row shows what they're worth.
- A small sign on every item shows its type, and a check marks quest items that a finished quest has left in your bags.
- Two trackers measure your gold and your XP per hour and keep your finished sessions, so you can see where you did best.
- If you have the addon TradeSkillMaster, you also see what your items are worth at the auction house.

Baggregate is still in development. Its own texts are in English in every language of the game.

[Install](#install) · [Commands](#commands) · [Report a problem](#report-a-problem)

## The price row

Signs with a picture are types of items, and colored rings are rarities. The gear at the right end opens the trackers and the options. At first the row has 12 of its 19 signs. You can add the others, such as keys and bags, in the [options](#options).

- Most items count for two signs, their type and their rarity. That's why the signs together come to more than "Sell Price".
- Items without a vendor price light up too. They just don't add to the price.
- The price counts all the bags you carry, but not the bank and the keyring. Only items in an open bag can light up.
- You can't move the row while a bag is open. If it's in your way, close it with the coin at the top of your backpack, or turn off "Open with the bags" in the options.
- If another addon replaces the game's bags, type `/baggregate` to open the row. You get the prices, but nothing lights up, and your items have no signs.

## Signs on your items

The sign is in the upper right corner, in a ring with the color of the item's quality. Point at "Item signs" in the [options](#options) for a list of all signs, or switch them off there.

Weapons and armor also show "BoE" if they bind when you equip them, and a small lock once they're soulbound.

If an item has a check, point at it, and the tooltip tells you why. What's left from quests you handed in before you installed Baggregate has no check, unless the item itself starts a quest that you've done.

**A check doesn't mean that you can throw the item away.** A quest in your log or a later one may still need it, and Baggregate can't always tell. It never sells, deletes or moves anything itself.

If you use Simple Item Level, our sign can cover its number. That addon can move the number to another corner.

## The gold tracker

Open it with the gear on the price row or with `/baggregate tracker`, and press Start. After one minute you see your gold per hour, from the coins you loot and the vendor price of the items. Reset ends the session and saves it to the history.

- Only loot counts, and that includes what you get out of containers or by disenchanting. Quest rewards, purchases, sales, crafted items, mail, trades and auctions don't.
- In Korean only coins count, because the game uses the same message for looted and bought items.
- The session goes on when you close the window. When you log out it's paused, and nothing counts until you press Resume.
- If the game crashes, everything since your last login or `/reload` is lost, including the sessions you saved in that time.

The History button shows the saved sessions of all your characters. Click one to see each coin and item you looted in it. For the running session, the small button in front of "Total" opens the same list.

- Reset doesn't ask first, and a session that is under one minute or has nothing counted is cleared without being saved.
- Only your last 20 sessions keep their loot list, all characters together, and a list holds 1,000 lines at most. Older lists and lines are deleted for good, but the totals still count everything.
- A session is named after the place where you spent the most time. That can be the city where you waited for your group.

## The XP tracker

Open it with the gear or with `/baggregate xp`. It shows your XP per hour, how long the next level will take at that rate, and how much came from kills and quests. "Other" is everything else, such as discoveries or XP whose source the game doesn't name.

It works like the gold tracker, but without a loot list. Each has its own session and history, so start both if you want to measure both.

The best session in the XP history can change when you level up, because it's picked from sessions of at least 10 minutes that ended at your present level or up to 2 levels below it.

## Auction prices

If you have TradeSkillMaster and its desktop app, the price row and the gold tracker show a second price called "Auction". It's the market value on your realm, or the average of your region if your realm has none.

- It's what sellers ask, which for some items is far more than buyers pay, and the auction house cut isn't taken off.
- In the price row, "Auction" leaves out soulbound items, gray items and items without an auction price, so it can be lower than "Vendor". In the gold tracker these items count at their vendor price.
- New prices count after you log in or type `/reload`. What you've already looted keeps the price it had then.
- If the row has no "Auction", tick "Auction prices" under Price Row in the [options](#options). If the box is gray, the note beside it says why.

[Pricing data from TradeSkillMaster](https://tradeskillmaster.com).

## Options

Baggregate has two pages in the game's options, under AddOns. `/baggregate options` opens the first one, and Options in the menu of the gear opens the second.

- Baggregate: text size, the signs on your items, how items light up, switches for both trackers and for the auction prices in the gold tracker, and Reset Position for windows you've moved.
- Price Row: the size of the row, its signs, its auction prices, and whether it opens with your bags.

Settings under "Trackers of This Character" count only for the character you're playing.

When you close the game's options, the game also closes your bags, the price row, both histories and the loot list.

## Install

1. Open the [Releases page](https://github.com/chesterkmr/bagworth/releases). Under Assets of the newest version, download the zip whose name starts with `Baggregate`, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Start the game. If it's already running, restart it.

To update, replace the old `Baggregate` folder with the new one and restart the game. If `/reload` is enough, the release text says so. Your settings, sessions and histories should be kept.

If the game lists Baggregate as out of date, tick "Load out of date AddOns" in the AddOns list.

## Commands

| Command | What it does |
|---|---|
| `/baggregate` | Shows or hides the price row, also while your bags are closed |
| `/baggregate tracker` | Opens or closes the gold tracker |
| `/baggregate xp` | Opens or closes the XP tracker |
| `/baggregate options` | Opens the options |

Baggregate is also in the game's addon list at the minimap. Click it for the gold tracker, right-click it for the options, or point at it to see your gold and XP per hour.

## Report a problem

Open an issue on the [Issues page](https://github.com/chesterkmr/bagworth/issues). Say which version of Baggregate you have, which language your game is in and what you did, and add a screenshot or the text of the Lua error.

- If loot or XP was counted wrongly, add a screenshot of its line in the chat.
- If an item has a check although a quest still needs it, name the item and the quest.
- If "BoE" or the lock is wrong, name the item and say what its tooltip shows.
- If an "Auction" price looks wrong, do the same with TradeSkillMaster's own tooltip.
- If things overlap, say which "Size" and "Text Size" you've chosen in the options.

## Development

There's no build step. Run the checks from the repo root, on Windows in Git Bash:

```sh
luacheck .
(for test in tests/*_test.lua; do luajit "$test" || exit 1; done)
```

How to run a clone in the game and test it is in [in-game-test.md](.claude/skills/wow-addon-development/references/in-game-test.md).

## License

MIT, see [LICENSE](LICENSE).

The auction prices are [pricing data from TradeSkillMaster](https://tradeskillmaster.com). Baggregate is neither from TradeSkillMaster nor endorsed by it.

The item numbers in `GuardList.lua` are data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They were reduced to items that several quests name or that start a daily or weekly quest, and five numbers were added by hand.

# Baggregate

A WoW Forever addon that shows what your bags are worth, and how much gold and XP you make per hour.

- Open your bags, and a row above them adds up the vendor price of everything inside.
- Point at a sign in that row, such as the sword or the green ring. Your weapons or your green items light up in the bags, and the row shows what they're worth.
- A small sign on every item shows its type, and a check marks quest items that a finished quest has left in your bags.
- Two trackers measure your gold and your XP per hour and keep your finished sessions, so you can see where you did best.
- If you have the addon TradeSkillMaster, you also see what your items are worth at the auction house.

Baggregate is still in development. Its own texts are in English, whatever language your game is in.

[Install](#install) · [Commands](#commands) · [Report a problem](#report-a-problem)

## The price row

The signs with a picture are item types and the colored rings are item quality, so a green sword counts for two of them. The gear at the right end opens the trackers and the options. By default, the row shows 12 of its 19 signs. You can add the others, such as keys and bags, in the [options](#options).

- The price counts all the bags you carry, but not the bank and the keyring. Only items in an open bag can light up.
- The vendor prices here and in the gold tracker come from the game, which may list one for an item that no vendor buys, so try selling a single piece before you buy more to resell.
- You can't move the row while a bag is open. If it's in your way, close it with the coin at the top of your backpack, or turn off "Open with the bags" in the options.
- If another addon replaces the game's bags, type `/baggregate` to open the row. You get the prices, but nothing lights up, and your items have no signs.

## Signs on your items

The sign is in the upper right corner, in a ring with the color of the item's quality. Point at "Item signs" in the [options](#options) for a list of all signs, or turn them off there.

Weapons and armor also show "BoE" if they bind when you equip them, and a small lock once they're soulbound.

If an item has a check, point at it, and the tooltip tells you why. What's left from quests you handed in before you installed Baggregate usually has no check.

**A check doesn't mean that you can throw the item away.** A quest in your log or a later one may still need it, and Baggregate can't always tell. It never sells, deletes or moves anything itself.

If you use Simple Item Level, our sign can cover its number. You can move the number to another corner in that addon.

## The gold tracker

Open it with the gear on the price row or with `/baggregate tracker`, and press Start. After one minute you see your gold per hour, from the coins you loot and the vendor price of the items. Reset ends the session and saves it to the history. It doesn't ask first, and a session under one minute or with nothing counted isn't saved.

- When you enter a dungeon or raid, a running session of at least one minute is saved the same way, and a new one starts. If it's the same dungeon as before, the session goes on instead, so press Reset and Start between two runs if you want them apart.
- Only loot counts, and that includes what you get out of containers or by disenchanting. Quest rewards, purchases, sales, crafted items, mail, trades and auctions don't.
- In Korean only coins count, because the game uses the same message for looted and bought items.
- The session keeps running when you close the window. When you log out it's paused, and nothing counts until you press Resume. If you enter another dungeon during a pause, the button says Start, which saves the old session and begins a new one.
- If the game crashes, everything since your last login or `/reload` is lost, including the sessions you saved in that time.

The History button shows the saved sessions of all your characters, each named after the place where you spent the most time. Click one for its loot list, with every coin and item. The small button in front of "Total" opens the list of the running session.

Only your last 20 sessions keep their loot list, all characters together, and a list holds 1,000 lines at most. Older lists and lines are deleted for good, but the totals still count everything.

## The XP tracker

Open it with the gear or with `/baggregate xp`. It shows your XP per hour, how long the next level will take at that rate, and how much came from kills and quests. "Other" is everything else, such as discoveries.

It works like the gold tracker, but without a loot list. Each has its own session and history, so start both if you want to measure both.

## Auction prices

If you have TradeSkillMaster and its desktop app, the price row and the gold tracker show a second price called "Auction". It's the market value on your realm, or the average of your region if your realm has none.

- It's what sellers ask, which for some items is far more than buyers pay, and the auction house cut isn't taken off.
- In the price row, "Auction" leaves out soulbound items, gray items and items without an auction price, so it can be lower than "Vendor". In the gold tracker these items count at their vendor price.
- New prices count after you log in or type `/reload`. What you've already looted keeps the price it had then.
- If the row has no "Auction", tick "Auction prices" under Price Row in the [options](#options). If the box is gray, the note beside it says why.

[Pricing data from TradeSkillMaster](https://tradeskillmaster.com).

## Options

Baggregate has two pages in the game's options, under AddOns. `/baggregate options` opens the first one, and Options in the gear menu opens the second.

- Baggregate: text size, the signs on your items, how items light up, switches for both trackers and for the auction prices in the gold tracker, and Reset Position for windows you've moved.
- Price Row: the size of the row, its signs, its auction prices, and whether it opens with your bags.

Settings under "This Character's Trackers" count only for the character you're playing.

## Install

1. Open the [Releases page](https://github.com/chesterkmr/bagworth/releases). Under Assets of the newest version, download the zip whose name starts with `Baggregate`, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Start the game. If it's already running, restart it.

To update, replace the old `Baggregate` folder with the new one and restart the game. If `/reload` is enough, the release text says so. Your settings, sessions and histories are kept.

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

If it's about an item, name it and add a screenshot of its tooltip. If the item has a check although a quest still needs it, name the quest too. For loot or XP that was counted wrongly, add a screenshot of its line in the chat.

## Development

There's no build step. Run the checks from the repo root, on Windows in Git Bash:

```sh
luacheck .
(for test in tests/*_test.lua; do luajit "$test" || exit 1; done)
```

[in-game-test.md](.claude/skills/wow-addon-development/references/in-game-test.md) explains how to run a clone in the game and test it.

## License

MIT, see [LICENSE](LICENSE), except for the item numbers in `GuardList.lua`.

Those numbers are data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They come from [this dataset](https://github.com/JIVESCORP/eg-link-output-wowf) and were reduced to items that several quests name or that start a daily or weekly quest, and five numbers were added by hand.

The auction prices are [pricing data from TradeSkillMaster](https://tradeskillmaster.com). Baggregate is neither from TradeSkillMaster nor endorsed by it.

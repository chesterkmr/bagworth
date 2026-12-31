# Baggregate

**Baggregate is now four separate addons and gets no more updates.** You can install each one alone:

- [GoblinHub Bags](https://github.com/chesterkmr/goblinhub-bags) shows the vendor price of everything in your bags, by type and by quality, and puts a small sign on each item.
- [GoblinHub Gold](https://github.com/chesterkmr/goblinhub-gold) shows how much gold you make per hour, with a loot list and a history of your sessions.
- [GoblinHub XP](https://github.com/chesterkmr/goblinhub-xp) shows how much XP you make per hour and how long your next level will take at that rate. It has a history too.
- [GoblinHub Gathering](https://github.com/chesterkmr/goblinhub-gathering) helps you find herbs and ore. A light beam marks the herb or vein right by you, and a radar around your character shows what's further away.

They take nothing over from Baggregate. You start with the default settings and without your old sessions, histories and gathering places.

## Switch to the new addons

Remove Baggregate before you install the new ones. If its light beam is still on when GoblinHub Gathering starts, your own settings for the game's Interact Key can be lost. And if you run GoblinHub Gold or GoblinHub XP beside it, your gold or XP is counted and shown twice.

1. If you use the light beam or the radar, log in with a character that has Herbalism or Mining, and type `/baggregate options` while you're not in a fight. On the page Gathering, untick "Herbs and ore nearby" and "Radar".
2. Log out, close the game, and delete the folder `Baggregate` from `World of Warcraft/_forever_/Interface/AddOns`.
3. Install the new addons you want. The page of each has the steps under "Install".

## What Baggregate does

A WoW Forever addon that shows what your bags are worth and how much gold and XP you make per hour. It also helps you find herbs and ore.

- Open your bags, and a row above them adds up the vendor price of everything inside.
- Point at a sign in that row, such as the sword or the green ring. Your weapons or your green items light up in the bags, and the row shows what they're worth.
- A small sign on every item shows its type, and a check marks quest items that a finished quest has left in your bags.
- Two trackers measure your gold and your XP per hour and keep your finished sessions, so you can see where you did best.
- If you have the addon TradeSkillMaster, you also see what your items are worth at the auction house.
- If you gather, a light beam can mark the herb or ore vein next to you and show whether your skill is high enough, and a radar can show what's around you. Both are off until you turn them on.

Baggregate's own texts are in English, whatever language your game is in.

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

## Gathering

A light beam and a radar help you find herbs and ore. Each has a switch on the page Gathering in the [options](#options). Both are off at first, and each counts for all your characters. Neither works with the game's interface for gamepads.

"Herbs and ore nearby" puts the beam on the herb or ore vein right next to you, up to about 15 yards away. It marks one at a time and only what your professions can gather. There's no beam in fights or dungeons.

At the beam you see the name, your skill and the skill you need, for example "Mining 43, needs 1". If your skill is too low, the beam is gray and has a lock. A small arrow behind the numbers means that you can still get a skill point there, and its colors mean the same as in the profession window. Some herbs show only their name, because the skill they need isn't known.

The beam turns on the game's Interact Key for all your characters with Herbalism or Mining. **A healing spell without a target can then land on a player near you instead of yourself.** Your own settings come back when you turn the beam off.

"Beam color" has five colors, and the last square is for one of your own. Confirm that one with Okay, because a click outside the palette cancels it.

"Arrow to the beam" is off at first and helps when a beam has come and you don't see it. If you've gathered that herb or vein nearby before, an arrow beside your character points to where you stood then, so it can be a little off. It goes after ten seconds, when you're close or when you start gathering. There's none for what's too hard for you, or if you've gathered it at two places nearby.

The arrow can also say "Behind you", and the sign of the beam can stay at the edge of the screen while the herb or vein is beside it. Both depend on what the game tells addons, so they may not always come.

"Radar" shows the game's minimap large and see-through around your character while Find Herbs, Find Minerals or Find Fish is on. Up is where your character looks.

- Each dot is something that's there now, which can also be a quest or a group member. The dots have no names, so a rare herb at a new place looks like any other until the beam is on it.
- A gray ring is a place where you gathered before, from 15 to 180 yards away. If it's empty, there's nothing at the moment. Smaller rings are places from the addon GatherMate2.
- Rays around a beam or a ring mean that you can get something expensive there, such as an Arcane Crystal, but they're no promise. Black Lotus, Rich Thorium Veins (the ooze covered ones too) and Heavy Thorium Veins have them.

While the radar is open, your minimap isn't in its corner, and neither are its coordinates, the group finder's eye and the buttons of other addons. The radar closes by itself in fights, towns and dungeons, and opens again afterwards.

If the minimap ever doesn't come back, type `/reload`. That can also help if an error or another addon has stopped the radar, and the page Gathering tells you when that's the case. With an addon that keeps the minimap somewhere else, the radar doesn't open.

You can choose a key for the radar under Baggregate in the game's Keybindings. "Close Radar", the button in the empty corner, turns it off until you turn it on again.

Baggregate remembers where you gather from the first herb on, even with both switches off, and you can't delete these places. To have a school of fish remembered, point at it with your fishing pole in hand, then fish in it until you catch something that's typical of schools.

If you have the addon GatherMate2, the arrow and the radar also use the places it knows in your zone. There's no switch for that, and Baggregate doesn't save them. GatherMate2 records where you gather. For places where you haven't been yet, you also need its data pack, GatherMate2_Data, which you import in the options of GatherMate2.

## Options

Baggregate has three pages in the game's options, under AddOns. `/baggregate options` opens the first one, and Options in the gear menu opens the second. Gathering is listed below them.

- Baggregate: text size, the signs on your items, how items light up, switches for both trackers and for the auction prices in the gold tracker, and Reset Position for windows you've moved.
- Price Row: the size of the row, its signs, its auction prices, and whether it opens with your bags.
- Gathering: the light beam with its color and its arrow, the radar, and a picture that explains the signs.

Settings under "This Character's Trackers" count only for the character you're playing.

## Install

v0.0.21-alpha is the last version of Baggregate. If you're new here, take one of the [new addons](#baggregate) instead.

1. Open the [Releases page](https://github.com/chesterkmr/bagworth/releases). Under Assets of the newest version, download the zip whose name starts with `Baggregate`, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Start the game. If it's already running, restart it.

To update from an older version, replace the old `Baggregate` folder with the new one and restart the game. Your settings, sessions, histories and gathering places are kept.

Before you remove Baggregate, turn off "Herbs and ore nearby" if you use it. Otherwise the game's Interact Key can stay on after a crash or a logout in a fight.

If the game lists Baggregate as out of date, tick "Load out of date AddOns" in the AddOns list.

## Commands

| Command | What it does |
|---|---|
| `/baggregate` | Shows or hides the price row, also while your bags are closed |
| `/baggregate tracker` | Opens or closes the gold tracker |
| `/baggregate xp` | Opens or closes the XP tracker |
| `/baggregate radar` | Turns the radar on or off |
| `/baggregate options` | Opens the options |

Baggregate is also in the game's addon list at the minimap. Click it for the gold tracker, right-click it for the options, or point at it to see your gold and XP per hour.

## Report a problem

This repo is archived, so you can't open an issue here any more, and problems in Baggregate itself won't be fixed. If something is wrong with one of the new addons, open an issue on its own Issues page: [GoblinHub Bags](https://github.com/chesterkmr/goblinhub-bags/issues), [GoblinHub Gold](https://github.com/chesterkmr/goblinhub-gold/issues), [GoblinHub XP](https://github.com/chesterkmr/goblinhub-xp/issues) or [GoblinHub Gathering](https://github.com/chesterkmr/goblinhub-gathering/issues).

## License

MIT, see [LICENSE](LICENSE), except for the item numbers in `GuardList.lua`.

Those numbers are data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). They come from [this dataset](https://github.com/JIVESCORP/eg-link-output-wowf) and were reduced to items that several quests name or that start a daily or weekly quest, and five numbers were added by hand.

The auction prices are [pricing data from TradeSkillMaster](https://tradeskillmaster.com). Baggregate is neither from TradeSkillMaster nor endorsed by it.

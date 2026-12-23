# Baggregate

A World of Warcraft addon that shows what your bags are worth to a vendor: the total, and how much of it is gray, white, green and so on. A second window tracks how much gold per hour you loot, a third one keeps those sessions and shows the best, and a fourth one tracks how much XP per hour you gain.

For WoW Forever 1.60.1 (Interface 16001) only. **In development**, not yet fully tested in the game.

## What it does

Open your bags, and a panel titled "Sell Price" opens to the left of them, or above them when there is no room on the left. It closes with the last bag.

- **The number at the top** is the vendor price of everything in the rows below it.
- **The bar** shows how much of that each item quality makes up.
- **Each row** is one quality, with its sum and the picture of its most valuable stack.
- **Point at a row** to see which items it counts. In the open bags they glow in the color of their quality, gray and white ones white, and every other slot goes dark, empty ones too. The rest of the bar darkens as well. If some of the items are in closed bags, a tooltip says how many. A stack counts as one item. This works only in the game's own bag windows, and if none of them is open, the tooltip tells you that.
- **Filter** at the bottom switches qualities on and off. What is switched off is not in the total. While something is switched off, six small marks beside the button show which: a tall mark is on, a flat gray one is off. The choice is saved for all your characters.
- **`/baggregate`** shows or hides the panel, also while the bags are closed. Use it if another addon replaces the game's bags. Escape closes the panel too.

All the bags you carry are counted, open or not. The bank, the keyring and items without a vendor price are not. While the game is still loading prices, the total is dimmed and a note says so.

The prices are the ones the game lists. Whether a vendor always pays exactly that has not been checked yet.

## The gold tracker

The gold tracker measures a farming session: what you loot, and how much gold per hour that makes. Open and close it with the **Gold** button on the panel or with `/baggregate tracker`. A tester has used it in the game, but whether it counts correctly is not confirmed yet.

- **Start** begins a session, **Pause** and **Resume** interrupt it, and **Reset** ends it: without asking, it saves the session to the [history](#the-history) and clears the tracker. Pointing at Reset tells you so, and that sessions under one minute or with nothing counted are not saved. After the click, the line under the bar says "Saved to the history." or why the session was not saved, until you press Start, type `/reload` or log out. Only time and loot of a running session count.
- **The number at the top** is coins and items divided by the counted time, as gold per hour. It appears after one minute. From 1 gold up it is rounded down to full silver.
- **Coins** are the coins you loot, in a group only your own share, whoever loots the corpse. From the first share until Reset, the window says "Coins: your share, whoever loots." In the first minute, and when some loot could not be counted, the note about that stands there instead.
- **Items** is the vendor price of every item you loot, whatever its quality and whatever Filter says. There is no other source of prices. An item counts once, when you loot it. Selling, using or destroying it later changes nothing.
- **Total** is both together.

What you buy, craft, get from a quest, the mail, a trade, the bank or an auction, and refunds do not count. What comes out of an opened container or a disenchanted item counts as loot too, even if that item was counted before.

While the price of a looted item is still loading, a note says so, and the item is added when the price arrives. If the game hides a loot message, or one about your coins cannot be fully read or names a second amount, such as a share for the guild bank, that loot does not count, and the window says "Some loot could not be counted."

The tracker reads the game's loot messages. In Korean, looted and bought items have the same message, so only coins count there, and the window says so. The same goes for any other language with one text for both.

You can drag the window. Windows that you have never dragged open side by side, as long as there is room. The gold tracker stays open when the bags close and when you press Escape, and a session goes on while the window is closed. Each character has its own session. After logging out it is paused until you press Resume, and after `/reload` it goes on by itself. Both times the window opens by itself if there is a session, even if you had closed it. If the game crashes, everything since your last login or `/reload` is lost.

## The history

The history keeps your finished farming sessions, so that you can compare places and days. Open and close it with the **History** button in the gold tracker. A tester has used it in the game too, but whether it works as it should is not confirmed yet.

- **Reset** in the gold tracker is what saves a session. One that you never reset stays in the tracker, also when you log out, and is not in the list.
- **Not saved** are sessions with less than one minute of counted time, and those in which nothing was counted, such as one without loot or, where only coins count, one without coins. The same goes for less than 1 copper per hour. Reset clears them too, and the gold tracker says why. While the history holds fewer than five sessions, it names the first two reasons as well, if there is room.
- **The number at the top** is your best gold per hour, with the place, day, length and character of that session. Every saved session counts, however short.
- **Each row** is one session: where and on which day you pressed Start, its length without pauses, the character, and its gold per hour. The one started last is on top. The bar compares it with the best session.
- **Incomplete** means that some loot was not counted: the tracker said so during the session, or the price of an item was still loading when you pressed Reset. In Korean, and in any other language where only coins count, every session is incomplete.
- **To delete a session**, point at its row and click the red X. The game asks first. A deleted session cannot be brought back.

All your characters share one list, and nothing leaves it unless you delete it.

You can drag the window. It closes with its X and with Escape, and stays open when the gold tracker closes. If the game crashes, the sessions saved since your last login, logout or `/reload` are lost.

## The XP tracker

The XP tracker measures how fast you level: your XP per hour, where the XP came from, and how long the next level will take. Open and close it with the **XP** button on the panel or with `/baggregate xp`. The XP tracker has not been tried in the game yet.

- **Start** begins a session, **Pause** and **Resume** interrupt it, and **Reset** ends it and, without asking, throws it away: XP sessions are not saved to the history yet. Pointing at Reset tells you that. Only time and XP of a running session count. The gold tracker has a session of its own, and neither changes the other.
- **The number at the top** is the XP of the session divided by the counted time, as XP per hour. It appears after one minute. From 1,000 up it is rounded down to three digits followed by zeros.
- **The bar** is your present level. What the session has added to it is bright, the rest of your XP is dark, and a low strip shows how far your rested XP reaches. The bar is blue while you have rested XP and purple without.
- **To next level** is how long the missing XP will take at that XP per hour. **Rested** is how much rested XP you have left.
- **Kills** is the XP the game reports for dead creatures, and **Quests** the XP it reports for finished quests.
- **Other** is everything else: discoveries, and XP whose source the game does not name, hides or names too late.
- **Total** is all three together. It follows the game's own XP bar and is meant to be exactly what that bar gains.

XP without a known source can take up to two seconds to appear, because the game may still name it. Whether the number the game reports for a kill includes the bonus for rested XP or a group has not been checked yet. If it does not, the bonus is in Other.

At level 60 the window says "Max Level", and no session can be started or resumed. A session that is running when you reach it stops by itself and keeps its numbers until you press Reset.

Dragging, closing, logging out, `/reload` and a crash work as in the gold tracker, and here too each character has its own session.

## Install

1. Open the [Releases page](https://github.com/chesterkmr/bagworth/releases) and download the zip whose name starts with `Baggregate` under Assets of the newest version, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Start the game. If it is already running, restart it.

To work on the addon, clone the repo instead, create the folder `Baggregate` in `AddOns`, and copy `Baggregate.toc` and the seven `.lua` files beside it into that folder.

## Development

There is no build step. After a change, copy the changed files again and type `/reload` in the game. After a change to `Baggregate.toc` or a new file, restart the game if `/reload` does not pick it up.

A link to your clone would save the copying, but it is not yet confirmed that the Forever client loads an addon through one. It must be named `Baggregate`, like the `.toc` file. Remove the `Baggregate` folder from the install first, or the link ends up inside it:

```sh
ln -s /path/to/your/clone "/Applications/World of Warcraft/_forever_/Interface/AddOns/Baggregate"
```

### Checks

`brew install luacheck luajit` once, then from the repo root:

```sh
luacheck .
(for test in tests/*_test.lua; do luajit "$test" || exit 1; done)
```

### Testing in the game

Type `/console scriptErrors 1` first, so that Lua errors show on screen.

1. Open the bags. The panel opens beside them and covers none. Close them, and it closes with the last one.
2. Open the bank with the bags. If there is no room left of the bags, the panel is above them.
3. Compare one row with the prices in the item tooltips, stacks included. Then sell an item: the numbers follow at once.
4. Point at a row. It lights up, and the other parts of the bar darken. In the open bags the items it counts glow in the color of their quality, gray and white ones white, and every other slot goes dark. All of it ends when the mouse leaves. With separate bags, close one that holds some of the items and point at the row again: a tooltip says how many are in closed bags.
5. Click Filter and switch a quality off. Its row disappears, the total drops, the marks appear, and the button stays where it is. Type `/reload`: the quality is still off.
6. Close the bags and type `/baggregate`. The panel opens centred, a little above the middle of the screen. The command or Escape closes it.
7. Press Gold on the panel, then Start. Loot coins and an item: Coins and Items grow by the amounts in the chat and in the item's tooltip, and Total is their sum. In a group, only your share of the coins counts, also when someone else loots, and after the first minute the window says "Coins: your share, whoever loots."
8. With the session running, buy something, craft, hand in a quest, take gold and an item from the mail, and sell the loot. Coins, Items and Total stay as they are.
9. Press Pause and loot something: nothing changes. Press Resume and type `/reload`: the session goes on. Log out and in again: it is paused, with the same time and amounts.
10. Close the bags and press Escape: the gold tracker stays open. Close it with the X, also in a fight. The session goes on, and there is no "action blocked" message.
11. With no session running, press Start and at once Reset. The line under the bar says "Not saved: under one minute." Press Start again: it is gone. Loot for more than a minute and press Reset: it says "Saved to the history." Press History. The session is in the list, with the place and day of its start, its length, your character and its gold per hour. Point at its row and click the X: Cancel keeps it. Click the X again: Delete removes it, and it is still gone after `/reload`.
12. With the gold tracker open and the history closed, press XP on the panel. If no window was ever dragged, it opens beside the gold tracker and covers neither that nor the bags. Note the XP on the game's own bar, press Start and kill something: Kills grows by the number in the chat. If Other grows with it, note that chat line. Hand in a quest and discover an area: Quests and Other grow. Total is what the game's bar has gained.
13. Press Pause and kill something: nothing is added. Press Resume and type `/reload`: the session goes on. Log out and in again: it is paused, with the same time and amounts. Press Escape: the window stays open. Press Reset: time and amounts are "--" again, and the history has no new entry.

## License

MIT, see [LICENSE](LICENSE).

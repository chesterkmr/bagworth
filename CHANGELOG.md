## v0.0.3-alpha

For WoW Forever 1.60.1 only. **Not tried in the game yet:** the new XP tracker and the new places of the windows, and still the glow. Also still open: whether your own loot is counted correctly, whether the history window works as it should, and whether a vendor always pays exactly the price the game lists.

**Known problems of the gold tracker:** two were reported, and neither is confirmed: that it counted loot of another group member, and that a session was missing from the history. In a group, your share of the coins counts, whoever loots. A session under one minute or without counted loot is not saved, and Reset does not say so.

- **XP tracker**, a new window that measures how fast you level. Open it with the new XP button on the bag panel or with `/baggregate xp`, and press Start. It shows your XP per hour, how long the next level will take, and how much rested XP you have left. Like the gold tracker, it opens by itself after login or `/reload` if it still has a session.
- **Kills, Quests and Other** show where the XP came from: dead creatures, finished quests, and everything else. **Total** is meant to be exactly what your XP bar gains while the session runs. Discoveries have no row of their own and count as Other. The bonus for rested XP or a group might end up there too.
- **Reset does not save an XP session yet.** It throws the session away without asking. Only gold sessions go to the history.
- **Gold** is the new name of the Tracker button on the bag panel. `/baggregate tracker` still works. The panel is a little wider to fit both buttons.
- **Windows open side by side** instead of on top of each other, as long as there is room. A window you have dragged should still open where you left it.

### Install

1. Download `Baggregate-v0.0.3-alpha-forever.zip` under Assets, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Restart the game.

To update, replace the old `Baggregate` folder with the new one and restart the game completely, because `/reload` may not find the file that is new in this version. Your settings, the history, the places of dragged windows and a session in the gold tracker should be kept; the session is paused until you press Resume.

### Problems

Report them on the [Issues page](https://github.com/chesterkmr/bagworth/issues), if possible with the text of the Lua error or a screenshot. If loot or XP was counted wrongly, add a screenshot of its line in the chat.

## v0.0.2-alpha

For WoW Forever 1.60.1 only. **Not tried in the game yet:** the new history window and the new glow, which were only checked outside it. Also still open: whether loot is counted correctly, and whether a vendor always pays exactly the price the game lists.

- **Point at a row** and its items now glow in the color of their quality, gray and white ones white, to make them easier to see.
- **History**, a new button in the tracker, opens a list of your finished farming sessions, with your best gold per hour on top. Reset now saves the session there instead of throwing it away. Sessions under a minute or without loot are left out. All your characters share the list. To delete a session, point at its row and click the red X; the game asks first.

## v0.0.1-alpha

The first alpha, for WoW Forever 1.60.1 only. The panel beside the bags, the highlight and the tracker window have been tried in the game, but not in every situation. **Most important, not tried yet:** whether loot is counted correctly, and whether a vendor always pays exactly the price the game lists.

- **A panel beside your bags** opens and closes with them. It shows the vendor price of what you carry: the total, and one row per item quality.
- **Point at a row** and its items glow in the game's open bags, while the other slots go dark.
- **Filter** leaves out the qualities you do not want to count. The choice is saved for all your characters.
- **`/baggregate`** shows or hides the panel, also while the bags are closed.
- **`/baggregate tracker`**, or the Tracker button on the panel, opens a window that measures a farming session: the coins and items you loot, at vendor prices, and your gold per hour. You start, pause and reset it, and each character has its own. In Korean it counts only coins.

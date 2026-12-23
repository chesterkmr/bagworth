## v0.0.2-alpha (unreleased)

- **Point at a row** and its items now glow in the color of their quality, which makes them easier to see.
- **History**, a new button in the tracker, opens a list of your finished farming sessions, with your best gold per hour on top. Reset now saves the session there instead of throwing it away. Sessions under a minute or without loot are left out.

## v0.0.1-alpha

The first alpha, for WoW Forever 1.60.1 only. The panel beside the bags, the highlight and the tracker window have been tried in the game, but not in every situation. **Most important, not tried yet:** whether loot is counted correctly, and whether a vendor always pays exactly the price the game lists.

- **A panel beside your bags** opens and closes with them. It shows the vendor price of what you carry: the total, and one row per item quality.
- **Point at a row** and its items glow in the game's open bags, while the other slots go dark.
- **Filter** leaves out the qualities you do not want to count. The choice is saved for all your characters.
- **`/baggregate`** shows or hides the panel, also while the bags are closed.
- **`/baggregate tracker`**, or the Tracker button on the panel, opens a window that measures a farming session: the coins and items you loot, at vendor prices, and your gold per hour. You start, pause and reset it, and each character has its own. In Korean it counts only coins.

### Install

1. Download `Baggregate-v0.0.1-alpha-forever.zip` under Assets, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Restart the game.

### Problems

Report them on the [Issues page](https://github.com/chesterkmr/bagworth/issues). If loot was counted wrongly, add a screenshot of its line in the chat.

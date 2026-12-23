# Baggregate

A World of Warcraft addon that shows what your bags are worth to a vendor: the total, and how much of it is gray, white, green and so on.

For WoW Forever 1.60.1 (Interface 16001) only. **In development**, not yet fully tested in the game.

## What it does

Open your bags, and a panel titled "Sell Price" opens to the left of them, or above them when there is no room on the left. It closes with the last bag.

- **The number at the top** is the vendor price of everything in the rows below it.
- **The bar** shows how much of that each item quality makes up.
- **Each row** is one quality, with its sum and the picture of its most valuable stack.
- **Point at a row** to see which items it counts. In the open bags they glow light blue, and every other slot goes dark, empty ones too. The rest of the bar darkens as well. If some of the items are in closed bags, a tooltip says how many. A stack counts as one item. This works only in the game's own bag windows, and if none of them is open, the tooltip tells you that.
- **Filter** at the bottom switches qualities on and off. What is switched off is not in the total. While something is switched off, six small marks beside the button show which: a tall mark is on, a flat gray one is off. The choice is saved for all your characters.
- **`/baggregate`** shows or hides the panel, also while the bags are closed. Use it if another addon replaces the game's bags. Escape closes the panel too.

All the bags you carry are counted, open or not. The bank, the keyring and items without a vendor price are not. While the game is still loading prices, the total is dimmed and a note says so.

The prices are the ones the game lists. Whether a vendor always pays exactly that has not been checked yet.

## Install

1. In the game's folder for WoW Forever, open `Interface/AddOns` and create a folder named `Baggregate`.
2. Copy these six files into it: `Baggregate.toc`, `Summary.lua`, `Bags.lua`, `Earnings.lua`, `UI.lua` and `Tracker.lua`.
3. Start the game. If it is already running, restart it.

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
4. Point at a row. It lights up, and the other parts of the bar darken. In the open bags the items it counts glow light blue, and every other slot goes dark. All of it ends when the mouse leaves. With separate bags, close one that holds some of the items and point at the row again: a tooltip says how many are in closed bags.
5. Click Filter and switch a quality off. Its row disappears, the total drops, the marks appear, and the button stays where it is. Type `/reload`: the quality is still off.
6. Close the bags and type `/baggregate`. The panel opens centred, a little above the middle of the screen. The command or Escape closes it.

## License

MIT, see [LICENSE](LICENSE).

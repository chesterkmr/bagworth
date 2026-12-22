# Baggregate

A World of Warcraft addon that shows what the items in your bags sell for at a vendor, totalled by item quality (gray, white, green and so on).

**In development.** `/baggregate` opens a panel with the total, a bar with the share of each quality, and one row per quality.

Supports WoW Forever 1.60.1 (Interface 16001) only.

## Development setup

```sh
brew install luacheck luajit
```

Link your clone into the game's addon folder. The link must be named `Baggregate`, like the `.toc` file:

```sh
ln -s /path/to/bagworth "/Applications/World of Warcraft/_forever_/Interface/AddOns/Baggregate"
```

Not yet confirmed: whether the Forever client loads an addon through a symlink. If it doesn't, copy the folder instead.

## Checks

Run from the repo root. CI runs the same two commands.

```sh
luacheck .
(for test in tests/*_test.lua; do luajit "$test" || exit 1; done)
```

## Testing in game

1. Start the game, or type `/reload` if it is already running and you only edited existing Lua files.
2. Type `/baggregate`. A panel titled "Sell Price" should open above the middle of the screen and show what the items in your bags sell for. Typing the command again or pressing Escape closes it.

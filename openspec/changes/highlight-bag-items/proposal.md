## Why

A row in the bag panel says what a quality is worth, but not which items make up the number. Pointing at a row and seeing exactly those items light up answers that, and shows what is about to be sold.

## What Changes

- Pointing at a quality row makes the items counted in it glow in the color of that quality, and dims everything else in the open bags. Poor and Common items glow white.
- If some counted items are in a closed bag, a tooltip on the row says how many.
- How the row itself looks when pointed at already comes with `show-bag-value` and does not change.
- Works with the game's own bags, combined and separate.

Not part of this change: highlighting inside the windows of replacement bag addons, selecting or selling items, highlighting in the bank.

**Builds on `show-bag-value`**, whose task groups 1 to 6 are done: this change needs its panel, its rows and its list of items.

## Capabilities

### New Capabilities
- `bag-highlight`: shows which items in the open bags are counted in the quality row the player points at

### Modified Capabilities

## Impact

- `Summary.lua` also returns which items each row counted. `UI.lua` gets the highlight.
- One new test file. No new file in the addon, no saved data.
- Released with v0.0.1-alpha. The stronger glow (task group 5) comes with v0.0.2-alpha.

## Confirmed by the owner on 2026-12-22

1. Empty slots are dimmed together with the other items.
2. A stack counts as one item in the tooltip's number.
3. Pointing at the total does nothing.
4. The tooltip appears only when there is something to say, meaning when not every counted item can glow.
5. If none of the game's bag windows is open, or a replacement bag addon is used, nothing glows and the tooltip says that this works only in the game's own bag windows.
6. Changed on 2026-12-23, because the light blue glow was barely visible in the game: the glow has the color of the item quality, like the game's own glow on new items. It stays at full strength while the row is pointed at and does not pulse.

## Assumptions to confirm

1. If a player has changed a quality's color in the game options, the row shows that color, but the glow keeps the game's standard one. The game's own glow on new items does the same.

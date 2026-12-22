## Why

A row in the bag panel says what a quality is worth, but not which items make up the number. Pointing at a row and seeing exactly those items light up answers that, and shows what is about to be sold.

## What Changes

- Pointing at a quality row makes the items counted in it glow and dims everything else in the open bags.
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

## Confirmed by the owner on 2026-12-22

1. Empty slots are dimmed together with the other items.
2. A stack counts as one item in the tooltip's number.
3. Pointing at the total does nothing.
4. The tooltip appears only when there is something to say, meaning when not every counted item can glow.
5. If none of the game's bag windows is open, or a replacement bag addon is used, nothing glows and the tooltip says that this works only in the game's own bag windows.

## Assumptions to confirm

1. The glow is light blue, because the game's own highlight for bag slots is. The mockup of `show-bag-value` draws it in gold.

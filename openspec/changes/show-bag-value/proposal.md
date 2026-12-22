## Why

To learn what their bags are worth to a vendor, a player has to hover over every item and add up the prices. A panel beside the open bags can show it at a glance, split by item quality.

## What Changes

- Add a panel that opens and closes together with the game's bags and sits next to them.
- The panel shows one row per item quality with the summed vendor price, and a total.
- The player chooses which qualities are shown. The total adds up only the rows that are visible.
- Items without a vendor price, such as the hearthstone, are never counted.
- `/baggregate` opens and closes the panel. This is how it is opened with an addon that replaces the game's bags.

Not part of this change: highlighting items (`highlight-bag-items`), the earnings tracker (`track-earnings`), auction prices, an options page.

This is the first of four changes and depends on none of them. `highlight-bag-items` and `track-earnings` build on it.

## Capabilities

### New Capabilities
- `bag-value`: shows what the items in the player's bags sell for at a vendor, per item quality and in total

### Modified Capabilities

## Impact

- `Summary.lua`, `Bags.lua` and `UI.lua` get their first real content.
- The addon saves its first setting, so the TOC gains a saved variable.
- A second test file, `tests/summary_test.lua`. The checks change to run every file in `tests/`. The matching edit in `.github/workflows/ci.yml` has to be made by the repository owner, because it needs a permission the usual login does not have. It is needed once for all four changes.
- The project skills are updated where this panel differs from their defaults.

## Assumptions to confirm

These were chosen to fill gaps. The owner has not confirmed them.

1. A row appears only for a quality that is switched on and present in the bags.
2. All six qualities are switched on at first. The switches are shared by all characters on the account.
3. The switches are behind a "Filter" button on the panel, which opens a menu with six checkboxes.
4. When rows are switched off, the panel gives no hint that there is more value in the bags. Only if every quality present is switched off does it say so.
5. Bank contents are never counted. Neither are keys in the keyring, and opening only the keyring does not open the panel.
6. With separate bags, the panel counts all bags, also the ones that are closed.
7. While the bags are open, `/baggregate` hides the panel until the bags are opened the next time.
8. When none of the game's bag windows is open, `/baggregate` opens the panel at a fixed place near the top of the screen. Escape closes it.
9. If an item of a quality outside the usual six ever has a vendor price, it gets a row that cannot be switched off, so that the total stays right.
10. The panel's own sentences are in English only. Quality names, "Total" and similar words come from the game and are translated.

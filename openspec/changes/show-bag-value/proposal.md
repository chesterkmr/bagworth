## Why

To learn what their bags are worth to a vendor, a player has to hover over every item and add up the prices. A panel beside the open bags can show it at a glance, split by item quality.

## What Changes

- Add a panel that opens and closes together with the game's bags and sits next to them.
- The panel shows the total as one large number. Below it, a bar shows how much of that each item quality makes up.
- Under the bar is one row per quality with the picture of its most valuable stack and the summed vendor price.
- The player chooses which qualities are shown, with a "Filter" button at the bottom. The total adds up only the rows that are visible. While a quality is switched off, marks beside the button show which one.
- Items without a vendor price, such as the hearthstone, are never counted.
- `/baggregate` opens and closes the panel. This is how it is opened with an addon that replaces the game's bags.

The panel looks like a part of the game's own interface, as if it had always been there. [mockup.html](mockup.html) shows it, [build-sheet.md](build-sheet.md) has every value. The owner approved both on 2026-12-22.

Not part of this change: highlighting items (`highlight-bag-items`), the earnings tracker (`track-earnings`), auction prices, an options page.

This is the first of four changes and depends on none of them. `highlight-bag-items` and `track-earnings` build on it.

## Capabilities

### New Capabilities
- `bag-value`: shows what the items in the player's bags sell for at a vendor, per item quality and in total

### Modified Capabilities

## Impact

- **The addon is only right if a vendor pays the price the game lists.** The owner checks that at the first look in game. If it is not so, the work stops and the plan is corrected.
- `Summary.lua`, `Bags.lua` and `UI.lua` get their first real content.
- The addon saves its first setting, so the TOC gains a saved variable.
- Two new test files, `tests/summary_test.lua` and `tests/bags_test.lua`. The checks change to run every file in `tests/`. The matching edit in `.github/workflows/ci.yml` has to be made by the repository owner, because it needs a permission the usual login does not have. It is needed once for all four changes.
- The project skills are updated where this panel differs from their defaults.

## Assumptions, all accepted

These were chosen to fill gaps. The owner accepted them with the plan as a whole on 2026-12-22. The list stays as a record.

1. A row appears only for a quality that is switched on and present in the bags.
2. All six qualities are switched on at first. The switches are shared by all characters on the account.
3. The switches are behind a "Filter" button at the bottom left of the panel. It opens a menu with six checkboxes to the left of the panel.
4. While a quality is switched off, six small marks beside the button show which ones are off. They do not say how much value is hidden.
5. Bank contents are never counted. Neither are keys in the keyring, and opening only the keyring does not open the panel.
6. With separate bags, the panel counts all bags, also the ones that are closed.
7. While the bags are open, `/baggregate` hides the panel until the bags are opened the next time.
8. When none of the game's bag windows is open, `/baggregate` opens the panel at a fixed place, centred and a little above the middle of the screen. Escape closes it.
9. If an item of a quality outside the usual six ever has a vendor price, it gets a row that cannot be switched off, so that the total stays right.
10. The panel's own sentences are in English only. Quality names, "Sell Price" and "Filter" come from the game and are translated.
11. While the panel is open it gets wider when an amount needs it, but not narrower again until it is reopened. Otherwise the Filter button would slide sideways when a quality is switched off.

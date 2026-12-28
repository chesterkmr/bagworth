## Why

Many texts of the addon read as if a machine had written or translated them: "Reset in the gold tracker saves one.", "Left out are soulbound items", tooltips that list five things that are "gone". The owner on 2026-12-28: "We about to prepare release in to curse forge, but before that we need perform audit on texts in addon and perform refinement using writer. We looking to get rid of ai looking texts."

## What Changes

Two writers have read every text of the addon in the game. 55 of them get new words, all listed in [texts.md](texts.md) with file, line, old and new.

- **Whole sentences** in place of "Not compared:", "No auction price:" and the like, and the words a player would use: "turned off", "loot list", "leftover".
- **What to do next** where the old text only stated a fact: "Press Reset to end and save one.", "Open the game's own bags to see where these items are." The chat lines after a login name the command that opens the tracker.
- **"Auction" is explained the same way everywhere:** the market value before the auction house takes its cut.
- **The tooltips of the options are shorter** and say what a setting does.

Not part of this change:
- Any layout, behavior, saved data, setting, amount or price.
- The credit to TradeSkillMaster. It stays letter for letter.
- README.md, CHANGELOG.md and the note in the TOC. The writer revises them separately.
- `ns.toEntry`, which can throw away a session whose loot has no vendor price. The audit found it, and it goes into `openspec/open-points.md`.

**Builds on** `name-auction-prices` and everything before it, all built and released, none archived.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

In each only the quoted texts change, and what a requirement says about a text:

- `auction-credit`: what pointing at "Auction" says before the credit
- `bag-highlight`: the tooltip of a sign while no bag window of the game is open
- `earnings-tracker`: the note about the share of group coins
- `leftover-items`: two of the three reasons for a check
- `loot-list`: the title, the list button, and the sentences and notes of the window
- `options-page`: a heading, notes, a chat line, and the tooltips of "Item signs", "Window positions" and both "Auction prices"
- `price-row`: the name of the sign with the check
- `session-history`: Reset, the empty history, what is not saved, and the question before deleting
- `session-places`: the last line in the tooltip of a saved session
- `tracker-tsm`: the line at an item without an auction price
- `tracker-windows`: the X, the chat lines after a login, and one note of the small form
- `xp-history`: the empty history, nothing to compare, why a session is not compared, and what is not saved
- `xp-tracker`: the tooltip of Reset

## Order of archiving

The order in the proposal of `name-auction-prices` stays, and **this change comes after it, as the nineteenth and last.** It replaces 34 older requirements in their newest wording. All nineteen were archived in this order in a throwaway copy on 2026-12-28, and the result is valid in strict mode.

**It replaces these decisions:** number 34 of the assumptions of `add-highlight-row` for the lines in the chat, but not for the X of a tracker, which still names the gear, and number 6 of those of `name-auction-prices`, that only the switches speak of the cut. Where a build sheet or a design of an older change quotes one of the 55 texts, `texts.md` holds.

**Older checks, if they are done with a version that holds this change.** None becomes void.

| Change | Read with the new text |
|---|---|
| `highlight-bag-items`, `add-highlight-row` | 4.6, 9.11: the tooltip without an open bag is text 50 |
| `keep-session-history` | 9.2: the note about the share is text 13 |
| `add-tsm-prices` | 6.4: notes 2 and 3 are texts 30 and 31 |
| `extend-gold-tracker` | 10.9: the line at an item is text 22. 10.15: the note about loot from before the update is text 27 |

## Impact

- `UI.lua`, `Tracker.lua`, `History.lua`, `XPHistory.lua`, `LootWindow.lua`, `Options.lua`, `PriceRow.lua` and `Signs.lua`: only texts. No new file, so `/reload` is enough after the update.
- Ten files in `tests/` that quote the old texts, and one width in `tests/window_spacing_test.lua`.
- CLAUDE.md, three skills and `openspec/open-points.md`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later.

**What a player no longer reads in the game**

1. The list button no longer says whose clock the times come from.
2. The tooltip of "Auction prices" on the page Baggregate no longer says that each price is kept from when the item was looted. README.md does.
3. The tooltip of "Auction prices" on the page Price Row no longer says that the prices come from the desktop app of TradeSkillMaster. The note for missing prices does.
4. The tooltips of both tracker switches no longer list the entries in the gear menu and at the minimap, which go too when a tracker is turned off, and no longer say in so many words that nothing is counted meanwhile.
5. Nothing says any more that the auction price is "not a promise". The tooltips name the cut of the auction house instead. That buyers may pay less than the market value stands only in README.md.
6. The question of Reset Position says that the windows go back to their default positions, and no longer that the places you chose are lost.
7. A session whose loot list was deleted no longer says "The sum stays." The sum stands on top of the window.
8. The chat lines after a login name the commands and no longer the gear on the price row, because right after a login no bag is open and so no price row is there.

**How it is done**

9. No mockup and no build sheet: no window changes its layout, and no line inside a window gets longer.
10. **One window can get narrower.** The loot window is as wide as its longest note if nothing in it is wider. With Text Size at 200%, in colorblind mode and without auction prices it is 571 instead of 590 wide, or 588 with a clock of 12 hours. Nothing in it touches.
11. The heading "Trackers of This Character" becomes "This Character's Trackers", for the same reason as "Loot of This Session" becomes "Session Loot": "X of This Y" is stiff. README.md names the old heading, so the writer has to change it there.
12. The texts stay English in every language, and the words that come from the game stay the game's.

# Texts: old and new

All 55 texts as decided. File and line are those of commit 163ecdb. "Old" is the code as it stands there, and "new" replaces exactly that. What is not listed here stays. A cell holds the literal without the comma or the comment behind it. Longer ones stand in full below their table.

## UI.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 1 | 86 | Tooltip of "Auction" in the gold tracker and the loot list, first line | `"The market value of your loot at the auction house, not a promise."` | `"The market value of your loot, before the auction house takes its cut."` |
| 2 | 87 | Same tooltip, second line | `"Soulbound, gray and unpriced items count at their vendor price."` | `"Soulbound and gray items, and items without an auction price, count at their vendor price."` |
| 3 | 89 | Title of the loot window, and of the tooltip on the list button | `"Loot of This Session"` | `"Session Loot"` |
| 4 | 93 | Tooltip of Reset, second line; both histories while there is room | `"Not saved: sessions under one minute or with nothing counted."` | `"Sessions under a minute or with nothing counted aren't saved."` |
| 6 | 106 | Tooltip of the X of a tracker while the session runs, first line | `"The session goes on."` | `"Your session keeps running."` |
| 7 | 106 | Same tooltip while it is paused, or at the highest level | `"The session is kept."` | `"Your session is kept."` |
| 8 | 107 | Same tooltip, last line, or the only one without a session | `"Open the window again with the gear on the price row."` | `"Reopen this window with the gear on the price row."` |
| 9 | 112 | Chat, after a login | `"Baggregate: Your gold session is paused. Open it with the gear on the price row."` | `"Baggregate: Your gold session is paused. Type /baggregate tracker to open it."` |
| 10 | 113 | Chat, after a login | `"Baggregate: Your XP session is paused. Open it with the gear on the price row."` | `"Baggregate: Your XP session is paused. Type /baggregate xp to open it."` |
| 11 | 114 | Chat, after a login | `"Baggregate: Your gold and XP sessions are paused. Open them with the gear on the price row."` | `"Baggregate: Your gold and XP sessions are paused. Type /baggregate tracker or /baggregate xp to open them."` |
| 12 | 1431 | Chat, after the command for a tracker that is turned off | `"Baggregate: The %s tracker is switched off. Switch it on again with /baggregate options."` | `"Baggregate: The %s tracker is turned off. Turn it back on with /baggregate options."` |

### 5. UI.lua:103 | tooltip of the small gold tracker and of a row in the gold history, above the credit

Old
```lua
local AUCTION_IN_SHORT = "Auction is a market value, not a promise. Loot without one counts at its vendor price."
```
New
```lua
local AUCTION_IN_SHORT = "Auction is the market value before the auction house cut. Loot without an auction price "
  .. "counts at its vendor price."
```

## Tracker.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 13 | 36 | Note below the bar, and tooltip of the small form | `"Coins: your share, whoever loots."` | `"Coins include your group share."` |
| 14 | 160 | Tooltip of the list button, second line | `"Every coin and item, with the time on your computer's clock."` | `"The loot counted in this session, and when you got it."` |

## History.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 15 | 55 | Tooltip of a row, green last line | `"<Click to hide>" or "<Click for its loot>"` | `"<Click to hide loot>" or "<Click to show loot>"` |
| 16 | 64 | Question before deleting a session with a loot list | `"Delete this session and its list of loot?"` | `"Delete this session and its loot list?"` |
| 17 | 66 | Gold history while nothing is saved | `"No sessions yet. Reset in the gold tracker saves one."` | `"No sessions yet. Press Reset to end and save one."` |

`"<Click to hide>"` and `"<Click to show>"` on the list button (Tracker.lua:161) and on the coin (BagButton.lua) stay.

## XPHistory.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 18 | 25 | XP history while nothing is saved | `"No sessions yet. Reset in the XP tracker saves one."` | `"No sessions yet. Press Reset to end and save one."` |
| 19 | 38 | On top while sessions are saved but none is compared | `"No session to compare yet."` | `"No best session yet."` |
| 20 | 68 | Tooltip of a row without a bar | `"Not compared: level %d, you are level %d."` | `"Ended at level %d and you're level %d, so it isn't compared."` |
| 21 | 71 | Same tooltip, can stand right below 20 | `"Not compared: under 10 minutes."` | `"Too short to compare: under 10 minutes."` |

## LootWindow.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 22 | 26 | Below the game's own tooltip of an item | `"No auction price: counted at its vendor price."` | `"Auction uses the vendor price for this item."` |
| 23 | 32 | Middle of the empty list without a session | `"No session. Start in the gold tracker begins one."` | `"No session. Press Start in the gold tracker."` |
| 24 | 33 | Same place, for a session saved by an older version | `"No list for this session. It was saved before Baggregate kept one."` | `"This session was saved before Baggregate kept loot lists."` |
| 25 | 34 | Same place, for a session whose list went because of the limit | `"No list any more. Only the last 20 sessions keep theirs. The sum stays."` | `"This loot list was deleted. Only your last 20 sessions keep theirs."` |
| 26 | 36 | Note below a list of more than 1,000 lines | `"Only the last 1,000 are listed. The sum counts all."` | `"Only the last 1,000 are kept, but all loot counts."` |
| 27 | 37 | Same place, or in the middle of an empty list | `"Loot before the update is not listed. The sum counts it."` | `"Loot from before the update isn't listed, but it counts."` |

## Options.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 29 | 152 | Tooltip of the button Defaults, both pages | `"Sets everything on this page back to how it was at first."` | `"Resets the settings on this page to their defaults."` |
| 30 | 402 | Note beside a gray "Auction prices", names TradeSkillMaster | `"TradeSkillMaster is switched off in the game's addon list."` | `"TradeSkillMaster is turned off in the game's addon list."` |
| 31 | 403 | Same place, names TradeSkillMaster | `"The game has not loaded TradeSkillMaster. Its addon list says why."` | `"TradeSkillMaster didn't load. The game's addon list says why."` |
| 35 | 453 | Tooltip of "Window positions" while its button is gray | `"You have not moved any window."` | `"You haven't moved any windows."` |
| 36 | 468 | Tooltip of "Price row", page Baggregate | `"Its signs, its prices, its size and whether it opens with the bags are on a page of their own."` | `"Opens the settings for the price row, such as its size, signs and auction prices."` |
| 38 | 476 | Tooltip of "Item highlight" | `"How items stand out in your bags while you point at a sign of the price row."` | `"How items light up in your bags when you point at a sign in the price row."` |
| 39 | 484 | Note beside a tracker that is off while it has a session | `"Your session is paused and kept, and so is the history."` | `"Your session is paused, and the history is kept."` |
| 40 | 490 | Heading on the page Baggregate | `"Trackers of This Character"` | `"This Character's Trackers"` |

### 28. Options.lua:420-421 | question of Defaults, page Baggregate

Its first line, "Reset the settings on this page?" (138), stays.

Old
```lua
  "The tracker switches are reset for this character only. Window positions, sessions, both histories and the lists of "
    .. "loot stay.",
```
New
```lua
  "The tracker settings are reset for this character only. Window positions, sessions, histories and loot lists are "
    .. "kept.",
```

### 32. Options.lua:432-433 | tooltip of "Text Size"

Old
```lua
  ("For the letters in the price row, the trackers, both histories and the list of loot. The game's own setting is %s "
    .. "under %s."):format(ACCESSIBILITY_FONT_SIZE_LABEL, ACCESSIBILITY_LABEL),
```
New
```lua
  ('Sets the text size in the price row, the trackers, the histories and the loot list. "Same as the game" uses the '
    .. "game's %s setting under %s."):format(ACCESSIBILITY_FONT_SIZE_LABEL, ACCESSIBILITY_LABEL),
```
In English: Sets the text size in the price row, the trackers, the histories and the loot list. "Same as the game" uses the game's Text Scale setting under Accessibility.

### 33. Options.lua:442-443 | question of Reset Position

Old
```lua
  "Reset the window positions?\n\nThe places you chose for the price row, the trackers, both histories and the list of "
    .. "loot are lost.",
```
New
```lua
  "Reset the window positions?\n\nThe price row, both trackers, both histories and the loot list go back to their "
    .. "default positions.",
```

### 34. Options.lua:451-452 | tooltip of "Window positions", once a window was moved

Old
```lua
      and "Moves the price row and this character's trackers, histories and list of loot back to where they stood at "
        .. "first."
```
New
```lua
      and "Moves the price row and this character's other windows back to their default positions."
```

### 37. Options.lua:472 | tooltip of "Item signs", first line above the list of signs

Old
```lua
    return "Shows in your bags what each item is. The ring has the color of its quality.\n" .. ns.getSignLegend()
```
New
```lua
    return "Puts a small sign on each item in your bags. The picture shows its type and the ring its quality.\n"
      .. ns.getSignLegend()
```

### 41. Options.lua:492-494 | tooltip of "Gold tracker"

Old
```lua
  "Counts the gold you farm. When this is off, nothing is counted, and its entry in the menu of the gear, its window, "
    .. "its history, its list of loot and its part of the minimap entry are gone. A running session is paused and "
    .. "kept.",
```
New
```lua
  "Shows how much gold you make per hour from loot. Turning it off pauses a running session and hides the tracker, its "
    .. "history and its loot list. Nothing is deleted.",
```

### 42. Options.lua:501-507 | tooltip of "Auction prices", page Baggregate

Old
```lua
  'Adds a second value, "Auction", to the gold tracker, its history and the list of loot: what your loot brings if you '
    .. "sell at the auction house what has a price in the addon TradeSkillMaster, and the rest to a vendor.\n\n"
    .. "Soulbound items, gray items and items without such a price count at their vendor price. The auction house cut "
    .. "is not taken off.\n\n"
    .. "Each price is kept as it was when you looted the item. The best session always goes by the vendor price."
    .. CREDIT_BELOW,
```
New
```lua
  'Adds a second value, "Auction", to the gold tracker, its history and the loot list: the market value of your loot, '
    .. "before the auction house takes its cut.\n\n"
    .. "Soulbound and gray items, and items without an auction price, count at their vendor price. The best session in "
    .. "the history is still picked by vendor price."
    .. CREDIT_BELOW,
```

### 43. Options.lua:515-516 | tooltip of "XP tracker"

Old
```lua
  "Counts the XP you gain. When this is off, nothing is counted, and its entry in the menu of the gear, its window, "
    .. "its history and its part of the minimap entry are gone. A running session is paused and kept.",
```
New
```lua
  "Shows how much XP you make per hour. Turning it off pauses a running session and hides the tracker and its history. "
    .. "Nothing is deleted.",
```

### 44. Options.lua:535 | question of Defaults, page Price Row

Its first line stays, as in 28.

Old
```lua
  "Prices, signs, size and opening with the bags go back to how they were at first.", ns.resetRowSettings)
```
New
```lua
  'Size, signs, "Auction prices" and "Open with the bags" go back to their defaults.', ns.resetRowSettings)
```

### 45. Options.lua:592-593 | tooltip of "Open with the bags"

Old
```lua
  "The price row opens and closes together with your bags. When this is off, open it with the coin at the top of "
    .. "your backpack or with /baggregate.",
```
New
```lua
  "Opens the price row when you open your bags. If this is off, click the coin at the top of your backpack or type "
    .. "/baggregate.",
```

### 46. Options.lua:603-605 | tooltip of "Size"

Old
```lua
  ("Makes the whole price row larger or smaller, signs and letters. It never gets wider than your bags, so the signs "
    .. "may stand in more lines. Where there is no room above the bags, it is smaller than this. For the letters "
    .. "alone, use %s."):format(HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE),
```
New
```lua
  ("Changes the size of the whole price row. It never gets wider than your bags, so its signs may need more lines, and "
    .. "without room above the bags it can be smaller than you chose. To change only the text, use %s.")
    :format(HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE),
```

### 47. Options.lua:610-615 | tooltip of "Auction prices", page Price Row

Old
```lua
  'Adds a second line, "Auction", to the price row: the market value of your items, from the addon '
    .. "TradeSkillMaster.\n\n"
    .. "Left out are soulbound items, gray items and items without such a price. The auction house cut is not taken "
    .. "off.\n\n"
    .. "The prices come from TradeSkillMaster's desktop app. New ones count after you log in or /reload."
    .. CREDIT_BELOW,
```
New
```lua
  'Adds a second price, "Auction", to the price row: the market value of your items, before the auction house takes '
    .. "its cut.\n\n"
    .. '"Auction" leaves out soulbound and gray items, and items without an auction price. New prices count after you '
    .. "log in or type /reload."
    .. CREDIT_BELOW,
```

## PriceRow.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 48 | 51 | Tooltip of "Auction" in the price row, and below "Drag to move" | `"The market value of your items at the auction house, not a promise."` | `"The market value of your items, before the auction house takes its cut."` |
| 49 | 52 | Same tooltip, second line | `"Soulbound, gray and unpriced items are left out."` | `"Leaves out soulbound and gray items, and items without an auction price."` |
| 50 | 656 | Tooltip of a sign while no bag window of the game is open | `"Highlighting works only in the game's own bag windows."` | `"Open the game's own bags to see where these items are."` |
| 55 | 71 | Name of the sign with the check in the middle of the price row | `"Left over"` | `"Leftover"` |

## Signs.lua

| # | Line | Where the player sees it | Old | New |
|---|---|---|---|---|
| 51 | 52 | Name of the sign with the check, in the tooltip of "Item signs" and on the page Price Row | `"Quest items left over"` | `"Leftover quest items"` |
| 52 | 331 | Tooltip of an item with a check that starts a finished quest | `"Starts %s, which you have done."` | `"Starts %s, which you've already done."` |
| 53 | 332 | Tooltip of an item with a check that came for a finished quest | `"Belongs to %s, which you have done."` | `"Belongs to %s, which you've already done."` |
| 54 | 334 | As 52, if the game doesn't tell the name of the quest | `"Starts a quest that you have done."` | `"Starts a quest you've already done."` |

## The list in tests/own_frames.lua, lines 33 to 49

Ten lines may name TradeSkillMaster today, seven after this change.

| Line | Text | What happens |
|---|---|---|
| 33-34 | The comment: "... why there are none, and what the two switches do. Written out from the build-sheet.md of name-auction-prices ..." | It names only the source and the reasons, and `texts.md` of `plain-texts` as the second place that the lines are from |
| 37, 38 | Both forms of the credit | Stay, letter for letter |
| 39, 42, 43 | "Needs the addon ...", "... has no prices ...", "... keeps failing ..." | Stay |
| 40 | "TradeSkillMaster is switched off ..." | New text of 30 |
| 41 | "The game has not loaded ..." | New text of 31 |
| 44 | 'Adds a second line, "Auction", ...' | Goes, text 47 no longer names it |
| 45-46 | 'Adds a second value, "Auction", ...' | Goes, text 42 no longer names it |
| 47 | "The prices come from TradeSkillMaster's desktop app. ..." | Goes, text 47 no longer names it |

## Tests that quote old texts

What stands around a text there, such as `(gold)`, stays.

| File | Lines | Texts |
|---|---|---|
| `tests/tracker_test.lua` | 27; 36, 37; 39; 3274; 3959 | 13; 1, 2; 5; 12; 4 |
| `tests/loot_test.lua` | 4 (comment), 23; 24; 25; 26; 27; 28; 30; 32, 33; 1216; 2646 | 3; 23; 24; 25; 26; 27; 22; 1, 2; 14; 16 |
| `tests/history_test.lua` | 21; 22; 24; 29; 2125; 2213 | 17; 4; 15; 5; 16; 12, only "switched off" |
| `tests/xp_test.lua` | 1564, 1565, 1566; 1729, 1730; 2707; 3103, 3132, 3214; 3119, 3123; 3121, 3132 | 9, 10, 11; 12; 4; 8; 6; 7 |
| `tests/xp_history_test.lua` | 24; 25; 29; 762, 765, 789, 907; 767, 790, 908; 1228 | 18; 4; 19; 20; 21; 12, only "switched off" |
| `tests/options_test.lua` | 839; 912; 945, 1071, 1418, 1574, 1795; 1393-1394; 1395; 1396; 1399-1400; 1401-1403; 1404-1408; 1409; 1426; 1427-1429; 1430-1435; 1436-1438; 1439-1440, 1561-1562; 1504 | 39; 40; 51; 34; 35; 37; 45; 46; 47; 36; 38; 41; 42; 43; 32; 29 |
| `tests/options_test.lua` | 1951; 1954; 2483, 2484; 2485, 2486; 2487; 2541; 2849-2850; 2851-2852; 2853-2854; 1802; 1818 | 30; 31; 48, 49; 1, 2; 5; 15; 33; 28; 44; 46, only its last sentence; 55 |
| `tests/row_test.lua` | 2327, 2356; 3001, 3002; 4198; 1381, 1977, 1998, 2004, 5235, 5237 | 50; 48, 49; 51; 55 |
| `tests/highlight_test.lua` | 21 | 50 |
| `tests/signs_test.lua` | 1422, 1508; 1423; 1424; 1638 | 52; 54; 53; 51 |
| `tests/window_spacing_test.lua` | 1033-1034 (comment), 1037 | No text, but the width that 27 gives the loot window: `letters = { 571, 588, 704, 743 }` for `gigantic` (decision 3 in `design.md`) |

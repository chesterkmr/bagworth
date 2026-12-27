## MODIFIED Requirements

### Requirement: The switch for TradeSkillMaster
Directly below "Size" and above the signs, under the heading "Prices in the Row", the page "Price Row" SHALL have the switch "Auction prices". It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for all characters. Pointing at it SHALL say that it adds a second line, "Auction", with the market value of the items from the addon TradeSkillMaster, that soulbound items, gray items and items without such a price are left out, that the auction house cut is not taken off, that the prices come from TSM's desktop app, that new ones count after logging in or `/reload`, and at the end the credit of `auction-credit`. While TSM has prices, the credit SHALL also stand beside the switch, whether it is on or off.

While TSM cannot give prices, the switch SHALL be gray, and a note beside it SHALL give the reason. Its tick SHALL still show the choice of the player, and pointing at it SHALL still show the tooltip. A click on the box or on its label SHALL then do nothing and make no sound. The addon SHALL never change the choice by itself.

| Reason | Note |
|---|---|
| Not installed | "Needs the addon TradeSkillMaster, which is not installed." |
| Switched off for this character | "TradeSkillMaster is switched off in the game's addon list." |
| Not loaded for another reason | "The game has not loaded TradeSkillMaster. Its addon list says why." |
| Runs without prices | "TradeSkillMaster has no prices. They come from its desktop app." |
| Has failed five times since the login or the last `/reload` | "TradeSkillMaster keeps failing. Type /reload to try again." |

#### Scenario: Switching it off
- **WHEN** TSM has prices, the page and the bags are open, and the player clicks the box or its label
- **THEN** the second price goes from the row and from the preview at once, with the sound of the other boxes, and the credit beside the switch stays
- **AND** it is still gone after logging out and in, and with another character

#### Scenario: Not installed
- **WHEN** a player without TSM opens the page and clicks the box and its label
- **THEN** the box is gray with its tick, the note says "Needs the addon TradeSkillMaster, which is not installed.", and the clicks do nothing and make no sound

#### Scenario: Switched off in the addon list
- **WHEN** TSM is installed and switched off for this character in the game's addon list
- **THEN** the note says "TradeSkillMaster is switched off in the game's addon list."

#### Scenario: Out of date
- **WHEN** TSM is switched on in the addon list, but the game has not loaded it
- **THEN** the note says "The game has not loaded TradeSkillMaster. Its addon list says why."

#### Scenario: No prices
- **WHEN** TSM runs and has a price for none of the four common items that `tsm-prices` names
- **THEN** the note says "TradeSkillMaster has no prices. They come from its desktop app."

#### Scenario: Keeps failing
- **WHEN** TSM has failed five times since the player logged in or typed `/reload`
- **THEN** the switch is gray with the choice of the player, and the note says "TradeSkillMaster keeps failing. Type /reload to try again."

#### Scenario: Usable again
- **WHEN** the player had switched the second price off, removes TSM, opens the page, installs TSM with its prices again and opens the page
- **THEN** the switch is gray without a tick the first time, and usable without a tick the second time

#### Scenario: In sight
- **WHEN** the player opens the page "Price Row"
- **THEN** from the top down there are the preview, "Open with the bags", "Size", the switch "Auction prices" and the boxes of the signs, all without scrolling

### Requirement: The order of the page Baggregate
From the top down the page SHALL have, without a heading, Text Size with its preview and Window positions, under the heading "Bags" the row "Price row", Item signs and Item highlight with its preview, and under the heading "Trackers of This Character" Gold tracker, below it and further to the right "Auction prices", and XP tracker. There SHALL be no heading "All Windows". Everything on the page SHALL be in sight without scrolling.

#### Scenario: In sight
- **WHEN** the player opens the page
- **THEN** all eight settings, both previews and both headings are there in this order without scrolling

### Requirement: The switch for TSM in the gold tracker
Below "Gold tracker" the page Baggregate SHALL have the switch "Auction prices", smaller and further to the right, because it belongs to that tracker. It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for this character. Pointing at it SHALL say what the second value "Auction" is and that its prices are those of the addon TradeSkillMaster, that soulbound items, gray items and items without a TSM price count at their vendor price, that the cut of the auction house is not taken off, that each price is kept as it was when the item was looted, that the best session always goes by the vendor price, and at the end the credit of `auction-credit`. While TSM has prices and the gold tracker is on, the credit SHALL also stand beside the switch, whether it is on or off.

While TSM cannot give prices, it SHALL be gray with the same reason beside it as the switch on the page "Price Row", and while the gold tracker is off, gray without a note. Then its tick SHALL still show the choice of the player, pointing SHALL still show the tooltip, and a click SHALL do nothing and make no sound. The addon SHALL never change the choice by itself. Neither of the two switches for TSM SHALL change the other.

#### Scenario: Switching beside an open tracker
- **WHEN** page, tracker and list are open with TSM, and the player clicks the box or its label
- **THEN** the second value goes from tracker and list at once, with the sound of the other boxes, and the price row stays as it is

#### Scenario: Not installed
- **WHEN** a player without TSM opens the page and clicks the box and its label
- **THEN** the box is gray with its tick, the note says "Needs the addon TradeSkillMaster, which is not installed.", and the clicks do nothing and make no sound

#### Scenario: Gold tracker off
- **WHEN** the player switches the gold tracker off while TSM has prices
- **THEN** the switch below it is gray at once without a note, and usable again with the same tick when the tracker is on again

#### Scenario: Gold tracker off and TSM missing
- **WHEN** the gold tracker is off and TSM is not installed
- **THEN** the switch is gray and has no note, because the row above says why

#### Scenario: Usable again
- **WHEN** the player had switched it off, removes TSM, opens the page, and installs TSM with its prices again
- **THEN** it is gray without a tick the first time, and usable without a tick afterwards

### Requirement: Settings count at once and are kept
Each choice on the page SHALL count at once and be kept after logging out. Item signs, Item highlight and Text Size SHALL count for all characters of the account, Gold tracker, the "Auction prices" below it and XP tracker for the character that is played. Until the player chooses something, the items have their signs, the highlight is Glow, both trackers and TSM in the gold tracker are on and Text Size is Same as the game. A saved choice that the addon does not know SHALL count as that default.

#### Scenario: After the update
- **WHEN** a player with sessions, history, dragged trackers and choices on the page installs this version and changes nothing on the page
- **THEN** item signs, highlight, text size, price row, trackers and histories are as before, and with TSM and its prices the gold tracker has the second value

#### Scenario: Another character
- **WHEN** the player chooses White frame, switches Item signs, the gold tracker and TSM in it off, and logs in with another character
- **THEN** the highlight is White frame there, the items have no signs, and the gold tracker and TSM in it are on

#### Scenario: An earlier version in between
- **WHEN** the player makes choices on the page, installs v0.0.5-alpha, which does not know them, and then this version again
- **THEN** the choices count again
- **AND** a tracker that is off here and has counted there keeps what it counted, and its session is paused

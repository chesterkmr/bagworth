## MODIFIED Requirements

### Requirement: The switch for TradeSkillMaster
Directly below "Size" and above the signs, under the heading "Prices in the Row", the page "Price Row" SHALL have the switch "TradeSkillMaster (TSM)". It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for all characters. Pointing at it SHALL say that it adds a second line with the market value of the items, that soulbound items, gray items and items without such a price are left out, that the auction house cut is not taken off, that the prices come from TSM's desktop app, and that new ones count after logging in or `/reload`.

While TSM cannot give prices, the switch SHALL be gray, and a note beside it SHALL give the reason. Its tick SHALL still show the choice of the player, and pointing at it SHALL still show the tooltip. A click on the box or on its label SHALL then do nothing and make no sound. The addon SHALL never change the choice by itself.

| Reason | Note |
|---|---|
| Not installed | "TradeSkillMaster is not installed." |
| Switched off for this character | "TradeSkillMaster is switched off in the game's addon list." |
| Not loaded for another reason | "The game has not loaded TradeSkillMaster. Its addon list says why." |
| Runs without prices | "TradeSkillMaster has no prices. They come from its desktop app." |
| Has failed five times since the login or the last `/reload` | "TradeSkillMaster keeps failing. Type /reload to try again." |

#### Scenario: Switching it off
- **WHEN** TSM has prices, the page and the bags are open, and the player clicks the box or its label
- **THEN** the second price goes from the row and from the preview at once, with the sound of the other boxes
- **AND** it is still gone after logging out and in, and with another character

#### Scenario: Not installed
- **WHEN** a player without TSM opens the page and clicks the box and its label
- **THEN** the box is gray with its tick, the note says "TradeSkillMaster is not installed.", and the clicks do nothing and make no sound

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
- **THEN** from the top down there are the preview, "Open with the bags", "Size", the switch "TradeSkillMaster (TSM)" and the boxes of the signs, all without scrolling

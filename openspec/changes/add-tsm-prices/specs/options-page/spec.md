## ADDED Requirements

### Requirement: The switch for TradeSkillMaster
Below the signs, under the heading "Prices in the Row", the page "Price Row" SHALL have the switch "TradeSkillMaster (TSM)". It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for all characters. Pointing at it SHALL say that it adds a second line with the market value of the items, that soulbound items, gray items and items without such a price are left out, that the auction house cut is not taken off, that the prices come from TSM's desktop app, and that new ones count after logging in or `/reload`.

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

## MODIFIED Requirements

### Requirement: The page of the price row
Below the page Baggregate the game's options SHALL have a second page, "Price Row". "Options" in the menu of the gear SHALL open it, and it SHALL be in the list of the options below ours. It SHALL have "Open with the bags", "Size" with 80%, 90%, 100%, 110%, 125% and 150%, one box for each of the 19 signs, with the sign itself and its name beside it, and the switch for TradeSkillMaster. A click on box, sign or name SHALL switch it. Each choice SHALL count at once, be kept after logging out, and count for all characters. A saved choice that the addon does not know SHALL count as the default. Everything on the page SHALL be in sight without scrolling.

#### Scenario: From the gear
- **WHEN** the player clicks the gear and then "Options" outside a fight
- **THEN** the menu closes and the page "Price Row" opens

#### Scenario: Beside open bags
- **WHEN** the page and the bags are open and the player takes Recipes out and chooses 125%
- **THEN** the row above the bags and the one on the page follow each time at once

#### Scenario: What Size means
- **WHEN** the player points at "Size"
- **THEN** a tooltip says that the row never gets wider than the bags, that it can be smaller than this where there is no room above them, and that Text Size is for the letters alone

#### Scenario: Another language
- **WHEN** the game runs in German
- **THEN** the names of the signs are German where the game has the word, and a name that is too long for one line stands in two

### Requirement: Preview of the price row
At the top of its page a box SHALL show the price row as it is above combined bags, with the chosen signs, size and text size and what everything in the bags is worth now, also with the second price while the row has it. Where it would be too high for its box, it SHALL be smaller. It SHALL NOT react to the mouse.

#### Scenario: Bags closed
- **WHEN** the player opens the page with closed bags
- **THEN** the preview shows the sum of the bags

#### Scenario: All signs
- **WHEN** the player puts all 19 signs into the row and chooses 150%
- **THEN** the whole row is in the box

#### Scenario: Something is sold
- **WHEN** the page is open and the content of the bags changes
- **THEN** the sum in the preview follows

#### Scenario: Two prices in the preview
- **WHEN** TSM has prices, its switch is on, and the player chooses a text size of 200%
- **THEN** the preview shows both lines, completely inside its box

### Requirement: Defaults of the price row
Defaults on the page "Price Row" SHALL put the second price, the signs, the size and "Open with the bags" back to how they were at first, for all characters, also while the switch of the second price is gray. It SHALL first ask "Reset the settings on this page?" in the game's own box, each time, and say which four things go back. It SHALL change nothing else. "All Settings" of the game's options SHALL do the same without a question of ours. The question SHALL close with the page, without changing anything.

#### Scenario: Confirmed
- **WHEN** the player has chosen 80%, has put Key into the row, has switched "Open with the bags" and the second price off, and confirms Defaults
- **THEN** the row has 100% and its 12 signs, it opens with the bags, and it has the second price if TSM has prices

#### Scenario: Only this page
- **WHEN** the player has chosen another item highlight and confirms Defaults on the page "Price Row"
- **THEN** the highlight stays

#### Scenario: All Settings
- **WHEN** the player clicks Defaults on a page of the game and chooses All Settings there
- **THEN** the settings of both our pages are back to the defaults

#### Scenario: Without TSM
- **WHEN** the player had switched the second price off, has removed TSM since, and confirms Defaults
- **THEN** the switch is gray with its tick, and the second price is there once TSM is back

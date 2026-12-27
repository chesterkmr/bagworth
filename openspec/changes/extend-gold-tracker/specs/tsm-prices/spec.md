## MODIFIED Requirements

### Requirement: A second price from TradeSkillMaster
While TSM runs and has prices, and its switch is on, the price row SHALL show two prices below each other: "Vendor", in the words of the game, and "TSM", each with its sum. Above them SHALL stand the name of what is shown, as with one price. While the player points at no sign, both sums SHALL be those of everything in the bags, and while the player points at a sign, those of its items. Both sums SHALL have the same size and brightness. There SHALL be no sum of both. Where another requirement says in how many lines the signs stand, or speaks of one price in the middle, it means a row without the second price, unless it says otherwise.

#### Scenario: At rest
- **WHEN** the bags hold 20 cloth that a vendor buys for 13 copper each and TSM values at 22 copper each, and nothing else
- **THEN** the row says "Sell Price", "Vendor" with 2 silver 60 copper and "TSM" with 4 silver 40 copper

#### Scenario: Pointing at a sign
- **WHEN** the player points at Reagents
- **THEN** the name above both lines is "Reagents", and both sums are those of the reagents in all bags

#### Scenario: Just picked up
- **WHEN** the row is open and the player loots an item that TSM values at 5 silver and a vendor at 1 silver
- **THEN** the line "Vendor" grows by 1 silver and the line "TSM" by 5 silver at once

#### Scenario: The rest of the addon
- **WHEN** the row shows two prices, TSM is switched off for the gold tracker, and the player loots with a running session and opens the gold tracker, a history and the tooltip of an item
- **THEN** all three are as they are without TSM
- **AND** with that switch on, the tracker and the gold history have the second value of `tracker-tsm`, and the vendor amounts are the same

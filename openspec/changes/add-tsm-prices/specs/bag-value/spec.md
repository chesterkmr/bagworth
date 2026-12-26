## MODIFIED Requirements

### Requirement: The vendor price of everything in the bags
While the player points at no sign, the price row SHALL show what everything in the bags is worth to a vendor as one sum, under the label "Sell Price". Every item in a stack SHALL count. No choice of the player SHALL leave anything out of it. The sum SHALL be readable in full, and no text of the row SHALL be larger or brighter. Only the second price that `tsm-prices` describes SHALL have the same size and brightness.

#### Scenario: Mixed bags
- **WHEN** the bags hold 5 Poor items worth 10 copper each, a stack of 20 cloth worth 13 copper each and 1 Uncommon item worth 2 silver
- **THEN** the row shows "Sell Price" and 5 silver 10 copper

#### Scenario: Very large sum
- **WHEN** the sum is 123,456 gold 78 silver 90 copper
- **THEN** the whole amount is readable, with nothing cut off or overlapping, above combined bags and above a single separate bag

#### Scenario: An item of a rarity without a sign
- **WHEN** an item of a rarity turns up that the game does not use today
- **THEN** it counts in the sum and for the sign of its type

#### Scenario: With and without the second price
- **WHEN** the player switches the second price on and off beside open bags
- **THEN** the vendor sum is the same each time, to the copper

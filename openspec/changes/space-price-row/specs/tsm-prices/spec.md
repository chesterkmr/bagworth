## MODIFIED Requirements

### Requirement: The row grows upward for the second price
With two prices the row MAY be higher than with one, for example above a single separate bag, and its lower edge SHALL stay where it is, so that it covers no bag. It SHALL change its height for the second price only at a login or `/reload`, when the player clicks the switch or confirms Defaults, and when TSM has failed five times. All rules about the place of the row and about room above the bags SHALL hold for the higher row as well.

#### Scenario: Switched on beside open bags
- **WHEN** combined bags are open, with 12 signs in the row, and the player switches the second price on
- **THEN** the row is 58 high, as before the click, its lower edge is where it was, and the signs stand in two lines

#### Scenario: 128 slots
- **WHEN** the player opens combined bags with 128 slots at an interface scale of 100%, and the row has two prices
- **THEN** it stands left of the bags in its narrow form
- **AND** with the switch off it stands there too

#### Scenario: Few signs
- **WHEN** the player has taken most signs out of the row and it has two prices
- **THEN** the signs stand in one line, and both prices stand together in the middle of the free room

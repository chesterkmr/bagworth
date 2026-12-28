## MODIFIED Requirements

### Requirement: What counts for the second value
The second value of an item SHALL be TSM's market value on the realm of the character, or where that is missing its average market value in the region, times the count. Where TSM has no price, and for an item that is gray, that is bound as soon as it is picked up, or of which the game does not tell how it binds, the vendor price SHALL take its place, and so the second value of a session is that of all its loot. Coins SHALL count as they are. The cut of the auction house SHALL NOT be taken off. The value SHALL be fixed when the item is counted and SHALL NOT change afterwards. In the list, pointing at an item without a second value of its own SHALL end the tooltip with "Auction uses the vendor price for this item.", while the column "Auction" is there. This SHALL hold whatever the reason is, so also for a gray or soulbound item for which TSM has a price, and for loot from a time when auction prices were off. Only an item that still waits for its vendor price SHALL NOT have this line.

#### Scenario: Gray
- **WHEN** the player loots a gray item worth 7 silver to a vendor, for which TSM has a price of 20 silver
- **THEN** the second value grows by 7 silver, and its tooltip in the list ends with that sentence

#### Scenario: Binds when picked up
- **WHEN** the player loots a sword that binds when picked up, worth 63 silver to a vendor, for which TSM has a price
- **THEN** the second value grows by 63 silver, and its tooltip in the list ends with that sentence

#### Scenario: Binds when equipped
- **WHEN** the player loots a sword that binds when equipped, worth 1 gold to a vendor and 24 gold by TSM
- **THEN** Total grows by 1 gold and the row "Auction" by 24 gold

#### Scenario: No price at all
- **WHEN** the player loots an item that no vendor buys and TSM does not know
- **THEN** its line says "No sell price" under "Vendor" and "No price" under "Auction", and neither sum changes

#### Scenario: No vendor price, but a TSM price
- **WHEN** the player loots dust that no vendor buys and TSM values at 30 silver
- **THEN** its line says "No sell price" and 30 silver

#### Scenario: Below the vendor price
- **WHEN** TSM values an item at 5 silver that a vendor buys for 8 silver
- **THEN** the second value grows by 5 silver and is lower than Total

#### Scenario: Worn later
- **WHEN** a sword that binds when equipped was counted with its TSM price, and the player wears or sells it
- **THEN** neither value changes

## MODIFIED Requirements

### Requirement: A second price from TradeSkillMaster
While TSM runs and has prices, and its switch is on, the price row SHALL show two prices below each other: "Vendor", in the words of the game, and "Auction", each with its sum. Above them SHALL stand the name of what is shown, as with one price. While the player points at no sign, both sums SHALL be those of everything in the bags, and while the player points at a sign, those of its items. Both sums SHALL have the same size and brightness. There SHALL be no sum of both. Where another requirement says in how many lines the signs stand, or speaks of one price in the middle, it means a row without the second price, unless it says otherwise.

#### Scenario: At rest
- **WHEN** the bags hold 20 cloth that a vendor buys for 13 copper each and TSM values at 22 copper each, and nothing else
- **THEN** the row says "Sell Price", "Vendor" with 2 silver 60 copper and "Auction" with 4 silver 40 copper

#### Scenario: Pointing at a sign
- **WHEN** the player points at Reagents
- **THEN** the name above both lines is "Reagents", and both sums are those of the reagents in all bags

#### Scenario: Just picked up
- **WHEN** the row is open and the player loots an item that TSM values at 5 silver and a vendor at 1 silver
- **THEN** the line "Vendor" grows by 1 silver and the line "Auction" by 5 silver at once

#### Scenario: The rest of the addon
- **WHEN** the row shows two prices, TSM is switched off for the gold tracker, and the player loots with a running session and opens the gold tracker, a history and the tooltip of an item
- **THEN** all three are as they are without TSM
- **AND** with that switch on, the tracker and the gold history have the second value of `tracker-tsm`, and the vendor amounts are the same

### Requirement: What counts for TSM
The TSM sum SHALL add up every item in the bags that is not soulbound, is not gray and has a price from TSM, times its count. The price SHALL be TSM's market value on the realm of the character, and where that is missing its average market value in the region. Nothing SHALL take the place of a missing TSM price, so the TSM line MAY be lower than the vendor line. The cut of the auction house SHALL NOT be taken off. An item whose rarity the game has not told yet SHALL NOT count until it has.

#### Scenario: Soulbound
- **WHEN** the bags hold a soulbound sword worth 4 gold to a vendor, and TSM has a price for that sword
- **THEN** the sword is in the line "Vendor" and adds nothing to the line "Auction"

#### Scenario: Worn once
- **WHEN** a sword that binds when equipped is in the TSM sum, and the player wears it and takes it off again
- **THEN** it is not in the TSM sum any more

#### Scenario: Gray
- **WHEN** the bags hold a gray item for which TSM has a price
- **THEN** it adds nothing to the line "Auction"

#### Scenario: Only a price in the region
- **WHEN** TSM has no market value on the realm for an item, but an average for the region
- **THEN** the item counts with the average for the region

#### Scenario: Lower than the vendor
- **WHEN** the only item without a TSM price is worth 10 gold to a vendor, and all others together are worth 1 gold to a vendor and 3 gold by TSM
- **THEN** the row says "Vendor" with 11 gold and "Auction" with 3 gold

#### Scenario: No vendor price, but a TSM price
- **WHEN** the bags hold only dust that no vendor buys and TSM values at 30 silver
- **THEN** the row says "Vendor" with "No sell price" and "Auction" with 30 silver

### Requirement: Without a TSM price
When nothing that is shown counts for TSM, the line "Auction" SHALL say "No price", and no zero. When the bags are empty, or hold nothing for the sign that the player points at, one sentence SHALL stand in place of both lines, without "Vendor" and "Auction". The name above SHALL NOT move for it.

#### Scenario: Pointing at Poor
- **WHEN** the bags hold gray items worth 50 copper and the player points at Poor
- **THEN** the row says "Vendor" with 50 copper and "Auction" with "No price"

#### Scenario: Neither price
- **WHEN** the bags hold quest items that no vendor buys and TSM does not know, and the player points at Quest Items
- **THEN** the row says "Vendor" with "No sell price" and "Auction" with "No price"

#### Scenario: Nothing for this sign
- **WHEN** the bags hold no recipe and the player points at Recipes
- **THEN** the row says "Recipes" where the name always stands, and "None in your bags" below it, once for both lines

#### Scenario: Empty bags
- **WHEN** the player opens bags that hold no items
- **THEN** the row says "Sell Price" and "Bags are empty", once for both lines, and is as high as with two prices

### Requirement: The second price while the game loads
As long as the game has not delivered the vendor price of an item in the bags, both sums SHALL be pale. A line without a sum SHALL then say "Loading...", in the words of the game, and not that there is no price.

#### Scenario: TSM knows more than the game
- **WHEN** no vendor price is known yet, and TSM has prices for some of the items
- **THEN** the row says "Vendor" with "Loading..." and "Auction" with its sum, both pale

#### Scenario: Nothing known yet
- **WHEN** neither line has a sum yet and the game is still loading
- **THEN** both lines say "Loading...", pale

#### Scenario: Pointing while loading
- **WHEN** the vendor price of one item is missing and the player points at a sign with other items
- **THEN** both sums of the sign are pale

#### Scenario: All there
- **WHEN** the last missing vendor price arrives
- **THEN** both sums are right and bright without the player doing anything

### Requirement: Both columns stand still
The names "Vendor" and "Auction" SHALL begin at one left edge and both sums SHALL end at one right edge. While the player moves the mouse from sign to sign, only the numbers and words SHALL change, never the places of the names, of that right edge or of the name above. The columns SHALL get wider for a sum that is too wide, but not while the player points at a sign: until then it SHALL have smaller letters, and so has the other sum. They SHALL NOT get narrower for a smaller sum. Only when the row opens, when a bag opens, closes or moves, or when a setting, the text size or colorblind mode changes SHALL they start anew.

#### Scenario: Across all signs
- **WHEN** the mouse moves across all signs, among them one whose sum is written longer than that of everything
- **THEN** "Vendor", "Auction" and the right edge of the sums stand still

#### Scenario: Richer while pointing
- **WHEN** the player points at a sign and new loot makes a sum too wide for its column
- **THEN** both sums have smaller letters and nothing else moves, and the column gets its room once the player points at no sign any more

#### Scenario: One separate bag and very large sums
- **WHEN** the row stands above a single separate bag and both sums are 123,456 gold 78 silver 90 copper
- **THEN** names and sums of both lines are smaller by the same factor, and nothing is cut off or overlaps

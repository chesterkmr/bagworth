## Purpose

A second price in the price row, from the addon TradeSkillMaster (TSM): what the items in the bags are worth by its market values, beside what a vendor pays. It never changes the vendor price.

## ADDED Requirements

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
- **WHEN** the row shows two prices, and the player loots with a running session and opens the gold tracker, a history and the tooltip of an item
- **THEN** all three are as they are without TSM

### Requirement: What counts for TSM
The TSM sum SHALL add up every item in the bags that is not soulbound, is not gray and has a price from TSM, times its count. The price SHALL be TSM's market value on the realm of the character, and where that is missing its average market value in the region. Nothing SHALL take the place of a missing TSM price, so the TSM line MAY be lower than the vendor line. The cut of the auction house SHALL NOT be taken off. An item whose rarity the game has not told yet SHALL NOT count until it has.

#### Scenario: Soulbound
- **WHEN** the bags hold a soulbound sword worth 4 gold to a vendor, and TSM has a price for that sword
- **THEN** the sword is in the line "Vendor" and adds nothing to the line "TSM"

#### Scenario: Worn once
- **WHEN** a sword that binds when equipped is in the TSM sum, and the player wears it and takes it off again
- **THEN** it is not in the TSM sum any more

#### Scenario: Gray
- **WHEN** the bags hold a gray item for which TSM has a price
- **THEN** it adds nothing to the line "TSM"

#### Scenario: Only a price in the region
- **WHEN** TSM has no market value on the realm for an item, but an average for the region
- **THEN** the item counts with the average for the region

#### Scenario: Lower than the vendor
- **WHEN** the only item without a TSM price is worth 10 gold to a vendor, and all others together are worth 1 gold to a vendor and 3 gold by TSM
- **THEN** the row says "Vendor" with 11 gold and "TSM" with 3 gold

#### Scenario: No vendor price, but a TSM price
- **WHEN** the bags hold only dust that no vendor buys and TSM values at 30 silver
- **THEN** the row says "Vendor" with "No sell price" and "TSM" with 30 silver

### Requirement: Without a TSM price
When nothing that is shown counts for TSM, the line "TSM" SHALL say "No price", and no zero. When the bags are empty, or hold nothing for the sign that the player points at, one sentence SHALL stand in place of both lines, without "Vendor" and "TSM". The name above SHALL NOT move for it.

#### Scenario: Pointing at Poor
- **WHEN** the bags hold gray items worth 50 copper and the player points at Poor
- **THEN** the row says "Vendor" with 50 copper and "TSM" with "No price"

#### Scenario: Neither price
- **WHEN** the bags hold quest items that no vendor buys and TSM does not know, and the player points at Quest Items
- **THEN** the row says "Vendor" with "No sell price" and "TSM" with "No price"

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
- **THEN** the row says "Vendor" with "Loading..." and "TSM" with its sum, both pale

#### Scenario: Nothing known yet
- **WHEN** neither line has a sum yet and the game is still loading
- **THEN** both lines say "Loading...", pale

#### Scenario: Pointing while loading
- **WHEN** the vendor price of one item is missing and the player points at a sign with other items
- **THEN** both sums of the sign are pale

#### Scenario: All there
- **WHEN** the last missing vendor price arrives
- **THEN** both sums are right and bright without the player doing anything

### Requirement: The vendor price does not depend on TSM
The vendor sums SHALL be the same to the copper with TSM, without it, and whatever TSM answers. An item for which TSM gives an error, a zero, a negative number, a fraction or anything else that is no whole number SHALL count as one without a TSM price. No error of TSM SHALL be seen on the screen because of the price row. When TSM has failed five times since the player logged in or typed `/reload`, the row SHALL go back to one price until the next time, and the page of the price row SHALL say that TSM keeps failing, not that it has no prices.

#### Scenario: One item fails
- **WHEN** TSM fails for one item in the bags and has prices for the others
- **THEN** the vendor sum is as without TSM, the TSM sum has all the others in it, and no error appears

#### Scenario: TSM fails for everything
- **WHEN** a new version of TSM fails at every question while the switch is on
- **THEN** the row shows one price as without TSM, no error appears, and the page of the price row says that TSM keeps failing

### Requirement: Both columns stand still
The names "Vendor" and "TSM" SHALL begin at one left edge and both sums SHALL end at one right edge. While the player moves the mouse from sign to sign, only the numbers and words SHALL change, never the places of the names, of that right edge or of the name above. The columns SHALL get wider for a sum that is too wide, but not while the player points at a sign: until then it SHALL have smaller letters, and so has the other sum. They SHALL NOT get narrower for a smaller sum. Only when the row opens, when a bag opens, closes or moves, or when a setting, the text size or colorblind mode changes SHALL they start anew.

#### Scenario: Across all signs
- **WHEN** the mouse moves across all signs, among them one whose sum is written longer than that of everything
- **THEN** "Vendor", "TSM" and the right edge of the sums stand still

#### Scenario: Richer while pointing
- **WHEN** the player points at a sign and new loot makes a sum too wide for its column
- **THEN** both sums have smaller letters and nothing else moves, and the column gets its room once the player points at no sign any more

#### Scenario: One separate bag and very large sums
- **WHEN** the row stands above a single separate bag and both sums are 123,456 gold 78 silver 90 copper
- **THEN** names and sums of both lines are smaller by the same factor, and nothing is cut off or overlaps

### Requirement: Without prices from TSM
The row SHALL have one price, no name in front of it and the height that it has without this feature, while TSM is not installed, is switched off in the game's list of addons, was not loaded by the game, runs without prices or has failed five times, and while the switch is off. Whether TSM has prices SHALL be told by four common items: Linen Cloth, Copper Ore, Light Leather and Peacebloom. It has prices if it has one for at least one of them.

#### Scenario: Not installed
- **WHEN** a player without TSM opens the bags
- **THEN** the row is as in the version before, and nothing in it says a word about TSM

#### Scenario: Without its desktop app
- **WHEN** TSM runs, but its desktop app has never delivered prices
- **THEN** the row has one price, also while the player points at a sign

#### Scenario: Bags opened right after login
- **WHEN** the player logs in with TSM and its prices and opens the bags at once
- **THEN** the second price is there, without `/reload` and without opening the bags again

#### Scenario: TSM is gone and comes back
- **WHEN** the switch is on, the player switches TSM off in the list of addons, plays, and switches it on again
- **THEN** the row has one price meanwhile and two prices again afterwards, without a click on the switch
- **AND** the same goes for a switch that is off: afterwards it is still off

#### Scenario: Another addon starts TSM later
- **WHEN** another addon starts TSM while the player is already in the game
- **THEN** the row has one price until TSM has prices, which is after the next login or `/reload`

### Requirement: New prices from TSM
The TSM sums SHALL use the prices that TSM has read at the login or at the last `/reload`. New ones from its desktop app SHALL count after the next of the two.

#### Scenario: The app brings new prices
- **WHEN** the desktop app brings a new price for an item while the player is in the game
- **THEN** the TSM line stays the same, and has the new price after `/reload`

### Requirement: The row grows upward for the second price
With two prices the row SHALL be higher than with one, and its lower edge SHALL stay where it is, so that it covers no bag. It SHALL change its height for the second price only at a login or `/reload`, when the player clicks the switch or confirms Defaults, and when TSM has failed five times. All rules about the place of the row and about room above the bags SHALL hold for the higher row as well.

#### Scenario: Switched on beside open bags
- **WHEN** combined bags with items worth more than 1 gold are open, with 12 signs in the row, and the player switches the second price on
- **THEN** the row is 54 high, its lower edge is where it was, and the signs stand in two lines

#### Scenario: 128 slots
- **WHEN** the player opens combined bags with 128 slots at an interface scale of 100%, and the row has two prices
- **THEN** it stands left of the bags in its narrow form
- **AND** with the switch off it stands above them at 80%

#### Scenario: Few signs
- **WHEN** the player has taken most signs out of the row and it has two prices
- **THEN** the signs stand in one line, and both prices stand together in the middle of the free room

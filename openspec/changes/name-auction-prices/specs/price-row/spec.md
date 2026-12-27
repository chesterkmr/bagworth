## MODIFIED Requirements

### Requirement: Nothing in the row touches
Between any two parts of the row SHALL be free room, from edge to edge of what the player sees. A coin counts where it is drawn, which is further right than the game tells. At size 100% these SHALL be the least distances:

| From | To | At least |
|---|---|---|
| Digits, coins and words | the ring or circle of a sign, the gear | 12 |
| Digits, coins, words, signs and gear | the thin line of the plate | 7 |
| A sign | the next one of its group, across and down | 4 |
| The types | the rarities | 8 |
| The last sign of a line | the gear | 12 beside the price, 6 below it |
| The name above | the first price | 4 |
| The first price | the second one | 5 |
| "Vendor" and "Auction" | their sums | 8 |

They SHALL grow and shrink with the size of the row, and the last three also with the letters. They SHALL hold at every size and text size, above combined and above separate bags, with one price and with two, with any number of signs, for every sum, in every language of the game, with letters in place of coins, and while a sum has smaller letters. There are two exceptions: the light ring of the sign that the player points at MAY come as near as 2 to its neighbours, and a mark above a capital letter, as in "É", as near as 5 to the line.

#### Scenario: The last coin and the first ring
- **WHEN** the player opens combined bags with 12 signs in the row, and the two prices are 12 gold 80 silver 22 copper and 197 gold 17 silver 89 copper
- **THEN** 12 or more are free between the last coin and the first ring, and between the gear and the last ring

#### Scenario: One separate bag
- **WHEN** the row stands above a single separate bag with the same two prices
- **THEN** the last coin, the lowest rings and the gear are all 7 or more inside the line of the plate

#### Scenario: One price
- **WHEN** the row has one price of 8 gold 80 silver 22 copper above combined bags
- **THEN** 12 or more are free on both sides of the sum, and the sum as the player sees it stands in the middle below its name

#### Scenario: Three coins, one coin and a word
- **WHEN** the first price is 5 copper and the second one 123,456 gold 78 silver 90 copper, and then the second one is "No price"
- **THEN** both lines end at the same right edge each time, and nothing is nearer than its least distance

#### Scenario: Letters in place of coins
- **WHEN** colorblind mode is on
- **THEN** the same distances hold, and the sum still stands in the middle below its name

#### Scenario: Smaller letters
- **WHEN** the player points at a sign and new loot makes a sum too wide for its room
- **THEN** it has smaller letters and coins, and nothing is nearer than its least distance

### Requirement: The row without a bag window of the game
When no bag window of the game is open, the row SHALL be 430 wide and stand where the player has put it, or else in the middle of the width, below the middle of the height. The player SHALL be able to drag it by its middle. Pointing there SHALL show the cursor for moving and the hint "Drag to move", and once the player has put it somewhere also "<Right-click to reset>", which puts it back to the middle. While the row shows the line "Auction", the hint SHALL go on below a gap with what `auction-credit` says about it. The hint SHALL hang above the row, or below it without room above, and SHALL NOT cover the row. Only while the game hides the size of its tooltip from addons, as it may in a fight, it SHALL hang above whatever room is there. The place SHALL be kept for all characters, and the row SHALL always be completely on the screen. Beside open bags the row SHALL NOT be draggable.

#### Scenario: Dragging it
- **WHEN** the bags are closed, the player types `/baggregate`, drags the row to a corner, closes it, types `/reload` and opens it again
- **THEN** it is in that corner

#### Scenario: Right-click
- **WHEN** the player right-clicks the middle of a row that was dragged
- **THEN** it stands in the middle of the screen again, and the hint offers no reset any more

#### Scenario: Hidden size
- **WHEN** no bag is open, the game hides the size of its tooltip, because that has shown an enemy in a fight, and the player points at the middle of the row
- **THEN** the hint hangs above the row without an error, and is gone when the mouse leaves and at a drag

#### Scenario: Beside the bags
- **WHEN** the bags are open and the player points at the middle of the row
- **THEN** there is no hint about moving and no cursor for moving, and dragging does nothing

#### Scenario: The bags open during a drag
- **WHEN** the player drags the row while no bag is open, and opens the bags with a key
- **THEN** the drag ends, the row stands above the bags, and the place it had reached is kept for the next time without bags

#### Scenario: A place from the old panel
- **WHEN** the player had put the bag panel somewhere without open bags, and updates
- **THEN** the row opens there, moved as far as it must to be completely on the screen

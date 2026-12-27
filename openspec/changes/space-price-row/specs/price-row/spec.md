## ADDED Requirements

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
| "Vendor" and "TSM" | their sums | 8 |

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

### Requirement: The plate behind the row
Behind the row SHALL lie a solid dark plate with a thin bronze line around it, and around that a dark edge, so that it stands out from bright and from dark ground. The line SHALL run along the edge of the row and be equally thick on all four sides, whatever the height and the size of the row. Nothing else SHALL lie behind the price. The plate SHALL be completely on the screen, touch no open bag and not cover the open bank window, except where the row has no room at any side of the bags.

#### Scenario: Low and high
- **WHEN** the row changes from one line of signs to three
- **THEN** all signs are 7 or more inside the line both times, and the line runs along the edge of the row on all four sides

#### Scenario: At the upper edge of the screen
- **WHEN** the row stands beside bags that reach the upper edge of the screen
- **THEN** the line of the plate is to be seen on all four sides

#### Scenario: Snow and night
- **WHEN** the player looks at the row on snow and at night
- **THEN** its line is to be seen both times, and all texts can be read

## MODIFIED Requirements

### Requirement: One row above the bags
The price row SHALL have, from the left, the signs of the types, the price, the signs of the rarities from Poor to Legendary, and a gear at its right end. It SHALL be as wide as the bags it stands above, and have no title and no X. Its signs, its letters and its gear SHALL be made of the game's own parts. Only the plate behind them is ours. It takes the place of the bag panel: there are no rows, no bar and no pictures of items any more. A click anywhere on the row SHALL NOT reach what lies behind it.

#### Scenario: Combined bags
- **WHEN** the player opens combined bags and has changed no setting
- **THEN** the row is above them, as wide as they are, with six types on the left, the price in the middle, six rarities and the gear on the right, and the signs stand in two lines

#### Scenario: Separate bags
- **WHEN** the player uses separate bags and opens all of them
- **THEN** there is one row, as wide as a single bag, and its price is that of all bags

#### Scenario: Click beside a sign
- **WHEN** the player clicks the price or the edge of the row
- **THEN** nothing happens, neither in the row nor in the game world behind it

### Requirement: Pointing at a sign
While the player points at a sign, the sign SHALL get a light ring, all other signs SHALL step back, and the middle SHALL show its name and what its items are worth, as `bag-value` describes. `bag-highlight` describes what happens in the bags. All of it SHALL happen at once and end at once when the mouse leaves the sign. A click on a sign SHALL do nothing. Nothing SHALL be hidden, and nothing SHALL stay switched on.

A sign takes a square of 24 around its circle, and the squares of one group SHALL touch, across and down. What is free above, below and beside a group SHALL belong to no sign, and so do the price and the 4 between the types and the rarities where both stand below the price.

A sign without items in the bags SHALL be faint. Pointing at it SHALL say "None in your bags" and leave the bags as they are.

#### Scenario: Pointing at Armor
- **WHEN** the player points at Armor and the armor in the bags is worth 12 gold
- **THEN** the middle says "Armor" and 12 gold, and the sign has a light ring

#### Scenario: Leaving the sign
- **WHEN** the mouse leaves the sign
- **THEN** the middle says "Sell Price" and the sum of everything, and all signs and the bags look as before

#### Scenario: A faint sign
- **WHEN** the bags hold no recipe and the player points at Recipes
- **THEN** the middle says "Recipes" and "None in your bags", and nothing in the bags changes

#### Scenario: Across all signs
- **WHEN** the mouse moves from sign to sign within the types or within the rarities, without leaving them
- **THEN** the bags change from one group to the next and never look normal in between
- **AND** between the types and the rarities the bags look normal while the mouse is on neither

#### Scenario: Click on a sign
- **WHEN** the player clicks a sign, with either button
- **THEN** nothing happens

#### Scenario: The last item goes
- **WHEN** the player points at Recipes and uses up the only recipe
- **THEN** the sign gets faint, the middle says "None in your bags", and the bags look normal

### Requirement: The signs make room for the price
Nothing in the row SHALL overlap or be cut off. The signs SHALL stand beside the price in one line. If the widest text that can stand in the middle has no room there with its least distances, they SHALL stand in two lines, then in three, and if that is not enough, below the price. With a second price the names and the sums of both lines count together as one text, with room for the longest sum of everything and of any sign in the row. A row with more lines is higher and grows upward.

The signs SHALL change their places only when the row opens, when a bag opens, closes or moves, when a setting, the text size or colorblind mode changes, when the second price comes or goes, and when the sum of everything, or with a second price any of these sums, gets too wide. They SHALL NOT do so for a sum while the player points at a sign, but as soon as the player no longer does. Until then a sum that is too wide SHALL have smaller letters. While the row is open, they SHALL NOT go back to fewer lines because the sum gets smaller.

#### Scenario: A thousand gold
- **WHEN** the items in combined bags are worth 1,000 gold or more and the player opens them
- **THEN** the signs stand in two lines and the whole sum is readable

#### Scenario: Largest text over one separate bag
- **WHEN** the text size is at its maximum and the row stands above a single separate bag
- **THEN** the price stands above the signs, its letters are as large as the width allows, and nothing is cut off

#### Scenario: Two prices
- **WHEN** the row has two prices and 12 signs, and the player opens combined bags with sums from 1 gold up to 123,456 gold
- **THEN** the signs stand in two lines, both sums are readable in full, and the row is 58 high, as with one price

#### Scenario: Richer while pointing
- **WHEN** the player points at a sign and new loot makes the sum of everything too wide for the room beside the signs
- **THEN** no sign moves, and the row gets another line of signs once the player points at no sign any more

#### Scenario: From one sign to the next
- **WHEN** the row waits for another line and the mouse moves straight from one sign to the next
- **THEN** no sign moves under the mouse

#### Scenario: A bag opens while pointing
- **WHEN** the player points at a sign and opens another separate bag with a key
- **THEN** the row stands at its new place at once, and only the sign that is under the mouse then is pointed at, if there is one

#### Scenario: Richer and another bag at once
- **WHEN** the row waits for another line because the player points at a sign, and another bag opens
- **THEN** the row stands at its new place at once, with all the lines it needs

#### Scenario: Poorer again
- **WHEN** the row has one line more than it needs, because the player has sold items
- **THEN** it keeps its lines until it opens anew, a bag opens or closes, or a setting changes

### Requirement: Place above the bags
Beside open bags the row SHALL stand 12 above them, with the left edges in line. With separate bags it SHALL stand above the first column of bags that has room, counted from the right edge of the screen. A place has room when the row with its plate is completely on the screen there and covers neither an open bag nor the open bank window. If the row has no room at the chosen size, it SHALL take the largest smaller size with room, down to 80%. The choice SHALL stay, and count again as soon as there is room. The row SHALL follow when a bag opens or closes, when the bank opens, and when the game shrinks the bags.

#### Scenario: Another bag on top
- **WHEN** separate bags are open and the player opens one more, which the game puts on top of the others in the same column
- **THEN** the row stands above that one, or above the next column to the left if there is no room any more

#### Scenario: The first column is full
- **WHEN** the bags of the right column reach the top of the screen and there is a second column
- **THEN** the row stands above the second one

#### Scenario: Too large for the room
- **WHEN** the player has chosen 150%, and above the bags there is only room for 100%
- **THEN** the row has 100%, and 150% again when the bags leave enough room

#### Scenario: The game shrinks the bags
- **WHEN** the player opens the bank on a narrow screen and the game shrinks the bags
- **THEN** the row shrinks with them and is as wide as they are

#### Scenario: The minimap
- **WHEN** the combined bags are so high that the row reaches the minimap
- **THEN** the row lies in front of its lower edge

### Requirement: Which signs are in the row
The player SHALL be able to choose for each of the 19 signs whether it is in the row. At first Weapons, Armor, Consumables, Reagents, Recipes, Quest Items and the six rarities SHALL be in, and Left over, Key, Bags, Other gray items, Everything else, BoE and Soulbound SHALL be out. Their order SHALL be fixed. A sign that is taken out SHALL leave no gap. The choice SHALL count for all characters. Taking a sign out SHALL change no sum.

#### Scenario: Taking one out
- **WHEN** the row stands above combined bags with the 12 signs of the start, the sum is so wide that 11 signs need two lines too, for example 1,000 gold or more, and the player takes Recipes out
- **THEN** the signs still stand in two lines, Quest Items stands where Recipes was, and "Sell Price" shows the same sum as before

#### Scenario: One sign fewer, one line fewer
- **WHEN** the row has one price of 8 gold 80 silver 22 copper and stands above combined bags with the 12 signs of the start, and the player takes Recipes out
- **THEN** the other 11 signs stand in one line without a gap, the row is 38 high instead of 58, its lower edge is where it was, and "Sell Price" shows the same sum as before

#### Scenario: All of them
- **WHEN** the player puts all 19 into the row above combined bags
- **THEN** they stand in two lines, or in three when the price is very long, and nothing overlaps

#### Scenario: None of them
- **WHEN** the player takes all signs out
- **THEN** the row shows the price and the gear

#### Scenario: A later version
- **WHEN** a later version of the addon brings a new sign
- **THEN** what the player has chosen for the old ones stays

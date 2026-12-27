## MODIFIED Requirements

### Requirement: The signs make room for the price
Nothing in the row SHALL overlap or be cut off. The signs SHALL stand beside the price in one line. If the widest text that can stand in the middle has no room there, they SHALL stand in two lines, then in three, and if that is not enough, below the price. With a second price the names and the sums of both lines count together as one text, with room for the longest sum of everything and of any sign in the row. A row with more lines is higher and grows upward.

The signs SHALL change their places only when the row opens, when a bag opens, closes or moves, when a setting, the text size or colorblind mode changes, when the second price comes or goes, and when the sum of everything, or with a second price any of these sums, gets too wide. They SHALL NOT do so for a sum while the player points at a sign, but as soon as the player no longer does. Until then a sum that is too wide SHALL have smaller letters. While the row is open, they SHALL NOT go back to fewer lines because the sum gets smaller.

#### Scenario: A thousand gold
- **WHEN** the items in combined bags are worth 1,000 gold or more and the player opens them
- **THEN** the signs stand in two lines and the whole sum is readable

#### Scenario: Largest text over one separate bag
- **WHEN** the text size is at its maximum and the row stands above a single separate bag
- **THEN** the price stands above the signs, its letters are as large as the width allows, and nothing is cut off

#### Scenario: Two prices
- **WHEN** the row has two prices and 12 signs, and the player opens combined bags with sums from 1 gold up to 123,456 gold
- **THEN** the signs stand in two lines, both sums are readable in full, and the row is 54 high

#### Scenario: Richer while pointing
- **WHEN** the player points at a sign and new loot makes the sum of everything too wide for one line
- **THEN** no sign moves, and the row gets its second line once the player points at no sign any more

#### Scenario: From one sign to the next
- **WHEN** the row waits for its second line and the mouse moves straight from one sign to the next
- **THEN** no sign moves under the mouse

#### Scenario: A bag opens while pointing
- **WHEN** the player points at a sign and opens another separate bag with a key
- **THEN** the row stands at its new place at once, and only the sign that is under the mouse then is pointed at, if there is one

#### Scenario: Richer and another bag at once
- **WHEN** the row waits for its second line because the player points at a sign, and another bag opens
- **THEN** the row stands at its new place at once, with its second line

#### Scenario: Poorer again
- **WHEN** the row has two lines and the player sells items until one line would be enough
- **THEN** it keeps two lines until it opens anew, a bag opens or closes, or a setting changes

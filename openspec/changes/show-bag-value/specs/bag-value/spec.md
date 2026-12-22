## Purpose

Shows the player what the items in their bags sell for at a vendor, next to the open bags: the total, the share of each item quality in it, and one row per quality.

## ADDED Requirements

### Requirement: Value per quality
The panel SHALL show one row for each item quality that is switched on and has at least one item with a vendor price in the bags. The row SHALL show the name of the quality and the summed vendor price of those items, counting every item in a stack. Rows SHALL be ordered from Poor to Legendary.

#### Scenario: Mixed qualities
- **WHEN** the bags hold 5 Poor items worth 10 copper each and 1 Uncommon item worth 2 silver
- **THEN** the Poor row shows 50 copper and the Uncommon row shows 2 silver
- **AND** the Poor row is above the Uncommon row

#### Scenario: Several stacks of one item
- **WHEN** the bags hold a stack of 20 and a stack of 7 of a Common item worth 13 copper each, and no other Common item
- **THEN** the Common row shows 3 silver 51 copper

#### Scenario: Quality not in the bags
- **WHEN** the bags hold no Rare item
- **THEN** there is no Rare row

#### Scenario: All six qualities
- **WHEN** the bags hold priced items of all six qualities and all are switched on
- **THEN** six rows are shown in the order Poor, Common, Uncommon, Rare, Epic, Legendary

### Requirement: Picture of the most valuable stack
Each row SHALL show the picture of the stack that is worth most in that row. When several stacks are worth the same, it SHALL be the first of them in the bags.

#### Scenario: Stack against single item
- **WHEN** the Common row counts a stack of 20 cloth worth 10 copper each and one ore worth 1 silver
- **THEN** the row shows the picture of the cloth

#### Scenario: Equal worth
- **WHEN** the two most valuable stacks of a row are both worth 2 silver
- **THEN** the row shows the picture of the one that comes first in the bags

### Requirement: Share of each quality
The panel SHALL show a bar in which every visible row has a part, in the order of the rows and in the color of its quality. Each part SHALL be as wide as the row's share of the total, and the parts together SHALL fill the bar. A very small share SHALL still get a part that can be seen.

#### Scenario: Two qualities
- **WHEN** the Poor row shows 1 silver and the Common row shows 3 silver
- **THEN** the first quarter of the bar is the Poor part and the rest is the Common part

#### Scenario: Very small share
- **WHEN** the Poor row shows 1 copper and the Rare row shows 10 gold
- **THEN** the Poor part can still be seen, and the bar is exactly full

#### Scenario: Only one quality
- **WHEN** only the Common row is visible
- **THEN** its part fills the whole bar

### Requirement: Total of the visible rows
The panel SHALL show a total that equals the sum of the rows that are visible. The total SHALL stand at the top, under the label "Sell Price", and be the largest text on the panel.

#### Scenario: All rows visible
- **WHEN** the rows show 50 copper and 2 silver
- **THEN** the total shows 2 silver 50 copper

#### Scenario: One quality switched off
- **WHEN** the rows show Poor 50 copper and Uncommon 2 silver, and the player switches Poor off
- **THEN** the Poor row disappears and the total shows 2 silver

#### Scenario: Only one quality
- **WHEN** only the Common row is visible and shows 3 silver 51 copper
- **THEN** the total shows 3 silver 51 copper

#### Scenario: Very large total
- **WHEN** the total is 123,456 gold 78 silver 90 copper
- **THEN** the whole amount is readable, with nothing cut off or overlapping

### Requirement: Pointing at a row
While the player points at a row, that row SHALL stand out and its part of the bar SHALL stay bright while the other parts darken. Clicking a row SHALL do nothing.

#### Scenario: Pointing at Common
- **WHEN** the player points at the Common row
- **THEN** the Common row stands out, and only the Common part of the bar stays bright
- **AND** everything looks as before once the mouse leaves the row

#### Scenario: Rows move under the mouse
- **WHEN** the player points at a row, and a change in the bags puts another row or none under the mouse
- **THEN** only the row that is now under the mouse stands out, if there is one

### Requirement: Items without a vendor price
The panel MUST NOT count items that have no vendor price in any row or in the total.

#### Scenario: Hearthstone
- **WHEN** the bags hold a hearthstone and 1 Common item worth 5 silver
- **THEN** the Common row and the total both show 5 silver

#### Scenario: Nothing has a price
- **WHEN** the bags hold items but none of them has a vendor price
- **THEN** the panel says that nothing in the bags has a vendor price, and shows no rows and no total

#### Scenario: Nothing has a price and its quality is switched off
- **WHEN** the bags hold only a hearthstone, a Common item, and Common is switched off
- **THEN** the panel says that nothing in the bags has a vendor price, and not that a quality is switched off

### Requirement: Which items are counted
The panel SHALL count the items in all of the player's equipped bags, whether or not each bag is open on screen. It MUST NOT count items in the bank, in the keyring, or worn by the character.

#### Scenario: Some bags closed
- **WHEN** the player uses separate bags, opens only the backpack, and a closed bag holds an Uncommon item worth 2 silver
- **THEN** the Uncommon row includes those 2 silver

#### Scenario: At the bank
- **WHEN** the bank is open and holds a Rare item worth 1 gold, and the bags hold no Rare item
- **THEN** there is no Rare row

### Requirement: Quality switches
The player SHALL be able to switch each of the six qualities on and off from the panel. All six MUST be on when the addon is used for the first time. The choice SHALL be kept between sessions and apply to every character on the account. While a quality is switched off, the panel SHALL show which one, without an amount.

#### Scenario: First use
- **WHEN** a player opens the bags for the first time with the addon installed
- **THEN** all six qualities are switched on, and nothing hints at a switched-off quality

#### Scenario: Several at once
- **WHEN** the player opens the switches and switches off Poor and then Common
- **THEN** the switches stay open, and the rows stay in view and follow each click

#### Scenario: Hint
- **WHEN** Poor is switched off
- **THEN** beside the Filter button there is a mark for each of the six qualities, and the one for Poor differs in shape from the others
- **AND** the marks disappear when Poor is switched on again

#### Scenario: Choice is kept
- **WHEN** the player switches Poor off, logs out, and logs in with another character on the same account
- **THEN** Poor is still switched off

#### Scenario: Switching back on
- **WHEN** Poor is switched off, the bags hold 5 Poor items worth 10 copper each, and the player switches Poor on
- **THEN** the Poor row appears with 50 copper and the total grows by 50 copper

#### Scenario: Everything present is switched off
- **WHEN** the bags hold only Common items with a vendor price and Common is switched off
- **THEN** the panel says that every quality in the bags is switched off, and the switches can still be reached

### Requirement: Buttons stay put
The buttons SHALL be at the bottom edge of the panel, and that edge SHALL keep its place when rows appear or disappear. While the panel is open, a change of rows or amounts MUST NOT make it narrower.

#### Scenario: A row disappears
- **WHEN** the player switches Poor off and the Poor row disappears
- **THEN** the panel gets lower from the top, and the Filter button is exactly where it was

### Requirement: Items still loading
While the game has not yet delivered the price of an item, the panel SHALL show that item information is still loading and SHALL mark the total as not final by dimming it. It MUST NOT treat such an item as worth nothing without saying so.

#### Scenario: Right after login
- **WHEN** the player opens the bags right after login and the prices of 3 items are not known yet
- **THEN** the rows show the items that are known, the total is dimmed, and the panel shows that item information is still loading

#### Scenario: Prices arrive
- **WHEN** the missing prices arrive while the panel is open
- **THEN** the rows and the total update, the total is no longer dimmed and the loading note disappears, without the player doing anything

#### Scenario: Two stacks of one item
- **WHEN** a stack of 20 and a stack of 7 of one Common item are both still loading, and its price of 13 copper arrives
- **THEN** the Common row includes 3 silver 51 copper for them and the loading note disappears

#### Scenario: Nothing known yet
- **WHEN** no price in the bags is known yet
- **THEN** the panel shows only that item information is loading, and no total of zero

#### Scenario: A price never arrives
- **WHEN** the game fails to deliver the price of one item
- **THEN** the loading note stays and the total stays marked as not final

### Requirement: Empty bags
The panel SHALL say that the bags are empty when they hold no items.

#### Scenario: No items
- **WHEN** the player opens bags that hold no items
- **THEN** the panel says the bags are empty, and shows no rows and no total

#### Scenario: An item without a price arrives
- **WHEN** the panel says that the bags are empty and the player gets a hearthstone
- **THEN** the panel says that nothing in the bags has a vendor price

### Requirement: Opens and closes with the bags
The panel SHALL appear when the player opens any of their bags in the game's own bag windows and disappear when the last one is closed. This SHALL work with combined and with separate bags.

#### Scenario: Combined bags
- **WHEN** the player uses combined bags and opens them
- **THEN** the panel appears, and it disappears when the bags are closed

#### Scenario: Separate bags
- **WHEN** the player uses separate bags, has 3 of them open and closes 2
- **THEN** the panel stays until the third is closed

#### Scenario: Escape
- **WHEN** the panel is shown beside open bags and the player presses Escape
- **THEN** the bags and the panel close together

#### Scenario: Only the keyring
- **WHEN** the player opens only the keyring
- **THEN** the panel does not appear

#### Scenario: In combat
- **WHEN** the player opens and closes the bags during combat
- **THEN** the panel appears and disappears as usual, with no error and no blocked action

### Requirement: Place next to the bags
The panel SHALL sit directly left of the open bags. When there is not enough room on the left, it SHALL sit above them. It SHALL stay completely on screen and SHALL NOT be draggable.

#### Scenario: Room on the left
- **WHEN** the bags are open and the space left of them is wider than the panel
- **THEN** the panel is directly left of the leftmost bag window and covers no bag

#### Scenario: Another bag opens
- **WHEN** the panel is open and the player opens a bag that starts a new column on the left
- **THEN** the panel moves so that it covers no bag

#### Scenario: No room on the left
- **WHEN** the bank window is open and the space between it and the bags is narrower than the panel
- **THEN** the panel is above the leftmost bag window

### Requirement: Opening by command
The command `/baggregate` SHALL show the panel when it is hidden and hide it when it is shown, also when an addon replaces the game's bag windows. When no game bag window is open, the panel SHALL appear at a fixed place on the screen, and Escape SHALL close it.

#### Scenario: Replacement bag addon
- **WHEN** the player uses an addon that replaces the game's bags and types `/baggregate`
- **THEN** the panel appears with the same rows and total it would show beside the game's bags

#### Scenario: Closing it again
- **WHEN** the panel was opened by command and the player types `/baggregate` or presses Escape
- **THEN** the panel closes

#### Scenario: Hiding it while the bags are open
- **WHEN** the panel is shown beside open bags and the player types `/baggregate`
- **THEN** the panel is hidden, and it appears again the next time the bags are opened

### Requirement: Stays up to date
While it is open, the panel SHALL follow every change to the contents of the bags. New amounts SHALL be readable at once. Movement in the panel SHALL only follow a changed amount, never the opening of the panel or the mouse.

#### Scenario: Selling an item
- **WHEN** the panel shows Poor 50 copper and the player sells a Poor item worth 10 copper
- **THEN** the Poor row shows 40 copper and the total drops by 10 copper at once
- **AND** a short light behind the total and the gliding bar show that something changed

#### Scenario: Moving an item
- **WHEN** the player moves an item from one bag to another
- **THEN** no row and no total changes

### Requirement: Looks like the game's own interface
The panel SHALL look like a window of the game itself. Its frame, button, menu, text and item pictures SHALL match those of the game's own windows.

#### Scenario: Beside a bag
- **WHEN** the panel is shown beside an open bag of the game
- **THEN** both look as if they belong to the same interface

### Requirement: Readable for every player
Every row SHALL be understandable without telling colors apart. The panel SHALL follow the player's colorblind mode, text size and item quality colors.

#### Scenario: Colorblind mode
- **WHEN** colorblind mode is on, or the player turns it on while the panel is open
- **THEN** each row shows the name of its quality, and amounts use letters for gold, silver and copper instead of coin icons

#### Scenario: Largest text size
- **WHEN** the text size is set to the maximum
- **THEN** no label or amount is cut off or overlaps another

#### Scenario: Changed quality color
- **WHEN** the player changes the color of Uncommon in the game's options
- **THEN** everything on the panel that shows the color of Uncommon, such as its part of the bar, uses the new color without reloading the interface

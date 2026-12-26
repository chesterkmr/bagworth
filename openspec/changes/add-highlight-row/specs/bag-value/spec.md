## ADDED Requirements

### Requirement: The vendor price of everything in the bags
While the player points at no sign, the price row SHALL show what everything in the bags is worth to a vendor as one sum, under the label "Sell Price". Every item in a stack SHALL count. No choice of the player SHALL leave anything out of it. The sum SHALL be the largest and brightest text of the row and readable in full.

#### Scenario: Mixed bags
- **WHEN** the bags hold 5 Poor items worth 10 copper each, a stack of 20 cloth worth 13 copper each and 1 Uncommon item worth 2 silver
- **THEN** the row shows "Sell Price" and 5 silver 10 copper

#### Scenario: Very large sum
- **WHEN** the sum is 123,456 gold 78 silver 90 copper
- **THEN** the whole amount is readable, with nothing cut off or overlapping, above combined bags and above a single separate bag

#### Scenario: An item of a rarity without a sign
- **WHEN** an item of a rarity turns up that the game does not use today
- **THEN** it counts in the sum and for the sign of its type

### Requirement: The vendor price of one group
While the player points at a sign, the row SHALL show the name of the sign and what all items that belong to it are worth to a vendor, in all bags together. An item belongs to several signs, so the sums of all signs together MAY be more than the sum of everything.

#### Scenario: A type
- **WHEN** the bags hold two stacks of 20 and 7 of a leather worth 3 silver each, and no other reagent, and the player points at Reagents
- **THEN** the row shows "Reagents" and 81 silver

#### Scenario: One item, two signs
- **WHEN** the only item in the bags is a green sword worth 4 gold, and the player points at Weapons and then at Uncommon
- **THEN** the row shows 4 gold both times

#### Scenario: Part of it in a closed bag
- **WHEN** the player uses separate bags, a closed bag holds a green item worth 2 silver, and the player points at Uncommon
- **THEN** the sum has these 2 silver in it

### Requirement: What has no vendor price
An item without a vendor price SHALL add nothing to any sum, and SHALL still belong to its signs. When nothing that the player points at has a vendor price, or nothing in the bags has one, the row SHALL say "No sell price" in the words of the game, and no zero.

#### Scenario: Hearthstone
- **WHEN** the bags hold a hearthstone and 1 Common item worth 5 silver, and the player points at Common
- **THEN** the row shows 5 silver, and the hearthstone stands out in the bags too

#### Scenario: Quest items
- **WHEN** the bags hold quest items without a price, and the player points at Quest Items
- **THEN** the row says "Quest Items" and "No sell price", and the quest items stand out in the bags

#### Scenario: Nothing has a price
- **WHEN** the bags hold items but none of them has a vendor price
- **THEN** the row says "Sell Price" and "No sell price"

### Requirement: The row opens and closes with the bags
The price row SHALL appear when the player opens any of their bags in the game's own bag windows and disappear when the last one is closed. This SHALL work with combined and with separate bags. While "Open with the bags" is switched off on the page of the price row, the row SHALL NOT appear with the bags, and SHALL still disappear with the last one. Where another requirement says that the row appears with the bags, that holds while it is switched on.

As long as a bag is open, the row SHALL stay open or closed as the player left it. This SHALL also hold when the game closes the bags and opens them again in one go, and when something such as a movie hides the whole interface while a bag is open. The game's own key for hiding the interface closes the bags first, so the row SHALL close with them.

#### Scenario: Combined bags
- **WHEN** the player uses combined bags and opens them
- **THEN** the row appears, and it disappears when the bags are closed

#### Scenario: Separate bags
- **WHEN** the player uses separate bags, has 3 of them open and closes 2
- **THEN** the row stays until the third is closed

#### Scenario: Escape
- **WHEN** the row is shown with open bags and the player presses Escape
- **THEN** the bags and the row close together

#### Scenario: Only the keyring
- **WHEN** the player opens only the keyring
- **THEN** the row does not appear

#### Scenario: In combat
- **WHEN** the player opens and closes the bags during combat
- **THEN** the row appears and disappears as usual, with no error and no blocked action

#### Scenario: Switched off
- **WHEN** "Open with the bags" is switched off and the player opens the bags
- **THEN** the row does not appear
- **AND** `/baggregate` opens it above the bags, and it disappears when the last bag is closed

#### Scenario: Switched off, and the row is open already
- **WHEN** "Open with the bags" is switched off, the player has opened the row by command, and then opens the bags
- **THEN** the row stays open, stands above the bags, and disappears when the last bag is closed

#### Scenario: A bag is swapped while the row is open
- **WHEN** the row is open, whatever "Open with the bags" says, and the player swaps a bag, so that the game closes the bags and opens them again
- **THEN** the row is open above the bags afterwards and was never out of sight

#### Scenario: A bag is swapped while the row is closed
- **WHEN** "Open with the bags" is switched on, the player has closed the row, and swaps a bag, so that the game closes the bags and opens them again
- **THEN** the row stays closed

#### Scenario: Between combined and separate bags
- **WHEN** the bags are open and the player switches between combined and separate bags
- **THEN** the row is open if it was open before, and closed if it was closed

#### Scenario: The only open bag is taken off
- **WHEN** a single separate bag is open below the row and the player takes that bag off, so that the game closes it and has nothing to open again
- **THEN** the row closes, and "Open with the bags" decides the next time a bag opens

#### Scenario: The interface is hidden
- **WHEN** a movie hides the whole interface while the bags are open, and the interface comes back
- **THEN** the row is open if it was open before, and closed if it was closed

#### Scenario: The bags close while the interface is hidden
- **WHEN** a movie hides the interface while the row is open above the bags, and the game closes the bags before the interface is back
- **THEN** the row is seen for one frame at most when the interface is back, and is closed then

## MODIFIED Requirements

### Requirement: Which items are counted
The row SHALL count the items in all of the player's equipped bags, whether or not each bag is open on screen. It MUST NOT count items in the bank, in the keyring, or worn by the character.

#### Scenario: Some bags closed
- **WHEN** the player uses separate bags, opens only the backpack, and a closed bag holds an Uncommon item worth 2 silver
- **THEN** the sum has these 2 silver in it

#### Scenario: At the bank
- **WHEN** the bank is open and holds a Rare item worth 1 gold, and the bags hold no Rare item
- **THEN** the sign of Rare is faint, and the sum lacks that gold

#### Scenario: A key in the keyring
- **WHEN** all keys are in the keyring, and the player has put the sign Key into the row and points at it
- **THEN** the row says "None in your bags"

### Requirement: Items still loading
While the game has not yet delivered the price of an item, the row SHALL say "Loading...", in the words of the game, in place of "Sell Price", and dim the sum. While it knows no price above zero yet, "Loading..." SHALL stand in place of the sum, and all signs SHALL be faint. While the player points at a sign, the sum of its items SHALL be dimmed as well, and "Loading..." SHALL stand there if none of its items has told a price. The row MUST NOT show a zero, or a sum that looks final, as long as something is loading.

#### Scenario: Right after login
- **WHEN** the player opens the bags right after login and the prices of 3 items are not known yet
- **THEN** the row says "Loading..." and shows the sum of the others, dimmed

#### Scenario: Prices arrive
- **WHEN** the missing prices arrive while the row is open
- **THEN** the sum is right and bright, and the row says "Sell Price", without the player doing anything

#### Scenario: Two stacks of one item
- **WHEN** a stack of 20 and a stack of 7 of one item are both still loading, and its price of 13 copper arrives
- **THEN** the sum has 3 silver 51 copper more

#### Scenario: Nothing known yet
- **WHEN** no price in the bags is known yet
- **THEN** the row says "Sell Price" and "Loading...", and all signs are faint

#### Scenario: Pointing while loading
- **WHEN** the price of one item is missing, and the player points at a sign whose other items are worth 5 silver
- **THEN** the row says the name of the sign and 5 silver, dimmed

#### Scenario: A price never arrives
- **WHEN** the game fails to deliver the price of one item
- **THEN** "Loading..." stays and the sum stays dimmed

### Requirement: Empty bags
The row SHALL say "Bags are empty" when the bags hold no items. All signs SHALL be faint then.

#### Scenario: No items
- **WHEN** the player opens bags that hold no items
- **THEN** the row says "Sell Price" and "Bags are empty", and shows no zero

#### Scenario: An item without a price arrives
- **WHEN** the row says that the bags are empty and the player gets a hearthstone
- **THEN** the row says "No sell price", and the signs that the hearthstone belongs to are bright

### Requirement: Opening by command
The command `/baggregate` SHALL show the price row when it is hidden and hide it when it is shown, also when an addon replaces the game's bag windows. Escape SHALL close it. `price-row` says where it stands without a bag window of the game.

#### Scenario: Replacement bag addon
- **WHEN** the player uses an addon that replaces the game's bags and types `/baggregate`
- **THEN** the row appears with the same signs and sums that it would show above the game's bags

#### Scenario: Closing it again
- **WHEN** the row was opened by command and the player types `/baggregate` or presses Escape
- **THEN** the row closes

#### Scenario: Hiding it while the bags are open
- **WHEN** the row is shown above open bags and the player types `/baggregate`
- **THEN** the row is hidden, and it appears again the next time the bags are opened

### Requirement: Stays up to date
While it is open, the row SHALL follow every change to the contents of the bags at once, also while the player points at a sign. Nothing in it SHALL glide, flash or make a sound because of a new amount.

#### Scenario: Selling an item
- **WHEN** the row shows 50 copper and the player sells an item worth 10 copper
- **THEN** it shows 40 copper at once

#### Scenario: Loot while pointing
- **WHEN** the player points at Reagents and loots a reagent worth 5 copper
- **THEN** the sum of Reagents grows by 5 copper at once

#### Scenario: Moving an item
- **WHEN** the player moves an item from one bag to another
- **THEN** no sum changes

### Requirement: Readable for every player
Every sign SHALL be understandable without telling colors apart: by its picture, or by the hole in its ring and the name in the middle. The row SHALL follow the player's colorblind mode, text size and item quality colors.

#### Scenario: Colorblind mode
- **WHEN** colorblind mode is on, or the player turns it on while the row is open
- **THEN** sums use letters for gold, silver and copper instead of coins, and the signs make room for them

#### Scenario: Largest text size
- **WHEN** the text size is set to the maximum
- **THEN** no name and no sum is cut off or overlaps a sign

#### Scenario: Changed quality color
- **WHEN** the player changes the color of Uncommon in the game's options
- **THEN** the ring of its sign has the new color without reloading the interface

## REMOVED Requirements

### Requirement: Items without a vendor price
**Reason**: it has scenarios about the rows and switches of the bag panel, which are gone.
**Migration**: the rest goes on, with the price row, as "What has no vendor price".

### Requirement: Opens and closes with the bags
**Reason**: it has scenarios about the rows and switches of the bag panel, which are gone.
**Migration**: the rest goes on, with the price row, as "The row opens and closes with the bags".

### Requirement: Value per quality
**Reason**: the price row has no rows. It shows one sum at a time.
**Migration**: point at the sign of a rarity to see its sum, see "The vendor price of one group".

### Requirement: Picture of the most valuable stack
**Reason**: the price row has no rows and no pictures of items.
**Migration**: none. Which stack is worth most is no longer shown.

### Requirement: Share of each quality
**Reason**: the price row has no bar.
**Migration**: none. The shares are no longer shown.

### Requirement: Total of the visible rows
**Reason**: there are no rows, and nothing can be switched off.
**Migration**: replaced by "The vendor price of everything in the bags".

### Requirement: Pointing at a row
**Reason**: there are no rows.
**Migration**: replaced by "Pointing at a sign" in `price-row`.

### Requirement: Quality switches
**Reason**: the owner decided on 2026-12-26 that the row does not filter: "not filter, for that we already have highlight".
**Migration**: every rarity counts again. The saved choice is neither used nor deleted, see "Choices from before the update" in `price-row`.

### Requirement: Buttons stay put
**Reason**: the row has no buttons at a lower edge. Its gear is always at the right end.
**Migration**: replaced by "The signs make room for the price" in `price-row`.

### Requirement: Place next to the bags
**Reason**: the row stands above the bags and has no side to choose.
**Migration**: replaced by "Place above the bags" and "No room above the bags" in `price-row`. A chosen side is neither used nor deleted.

### Requirement: Dragging the panel
**Reason**: beside the bags the row cannot be dragged.
**Migration**: without a bag window of the game it can, see "The row without a bag window of the game" in `price-row`.

### Requirement: What goes on during a drag
**Reason**: beside the bags there is no drag any more.
**Migration**: "The row without a bag window of the game" in `price-row` says what happens when the bags open during a drag.

### Requirement: Hint at the title
**Reason**: the row has no title and no side to choose.
**Migration**: the hint without open bags is in "The row without a bag window of the game" in `price-row`.

### Requirement: Right-click on the title
**Reason**: the row has no title and no side to choose.
**Migration**: the right-click without open bags is in "The row without a bag window of the game" in `price-row`.

### Requirement: Place without the game's bag windows
**Reason**: it described the old panel.
**Migration**: replaced by "The row without a bag window of the game" in `price-row`. The place that the player has chosen is kept.

### Requirement: The panel and our other windows
**Reason**: the row does not land anywhere by a drag beside the bags.
**Migration**: replaced by "The row and our other windows" in `price-row`.

### Requirement: Looks like the game's own interface
**Reason**: the row is no window and has no frame like one.
**Migration**: "One row above the bags" in `price-row` says what it is made of.

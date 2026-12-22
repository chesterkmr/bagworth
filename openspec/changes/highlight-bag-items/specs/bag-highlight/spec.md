## Purpose

Lets the player see which items in the open bags make up a quality row of the bag panel, by pointing at that row.

## ADDED Requirements

### Requirement: Highlight the counted items
While the player points at a quality row, every item counted in that row that is visible in an open bag SHALL glow, and every other slot in the open bags SHALL be dimmed. This SHALL work with combined and with separate bags.

#### Scenario: Combined bags
- **WHEN** the combined bag holds 20 items, 3 of them are counted in the Uncommon row, and the player points at that row
- **THEN** those 3 items glow and the other 17 items are dimmed

#### Scenario: Separate bags
- **WHEN** 3 separate bags are open with one counted Uncommon item in each, and the player points at the Uncommon row
- **THEN** one item glows in each of the 3 bags and everything else in them is dimmed

#### Scenario: Same quality without a vendor price
- **WHEN** the bags hold a Common item worth 5 silver and a hearthstone, and the player points at the Common row
- **THEN** the item worth 5 silver glows and the hearthstone is dimmed

#### Scenario: Pointing at the total
- **WHEN** the player points at the total
- **THEN** nothing glows and nothing is dimmed

### Requirement: Highlight ends
The glow and the dimming SHALL disappear as soon as the player no longer points at the row, or the panel or the bags close.

#### Scenario: Leaving the row
- **WHEN** the player moves the mouse from the Uncommon row to a place outside the panel
- **THEN** all items look as they did before

#### Scenario: Moving to another row
- **WHEN** the player moves the mouse from the Uncommon row to the Common row
- **THEN** only the items counted in the Common row glow

#### Scenario: Closing the bags with the keyboard
- **WHEN** the player points at a row and closes the bags with a key, then opens them again away from the row
- **THEN** nothing glows and nothing is dimmed

### Requirement: Items that cannot be shown
When items counted in the row are in a bag that is not open, the row's tooltip SHALL say how many. A stack SHALL count as one item. When all counted items glow, there SHALL be no tooltip.

#### Scenario: Two items in a closed bag
- **WHEN** 5 stacks are counted in the Common row, 2 of them are in a closed bag, and the player points at the row
- **THEN** 3 stacks glow and the tooltip says that 2 items are in closed bags

#### Scenario: Everything is visible
- **WHEN** all counted items are in open bags and the player points at the row
- **THEN** no tooltip appears

#### Scenario: Replacement bag addon
- **WHEN** the panel was opened with `/baggregate`, none of the game's own bag windows is open, and the player points at a row
- **THEN** nothing glows, and the tooltip says that highlighting works only in the game's own bag windows

### Requirement: Highlight follows the bags
While the player keeps pointing at a row, the highlight SHALL follow changes in the bags.

#### Scenario: Item moved
- **WHEN** the player points at the Common row and a counted stack moves to another open slot
- **THEN** the stack glows in its new slot and the old slot is dimmed

#### Scenario: Bag opened
- **WHEN** the tooltip says that 2 items are in closed bags and that bag is opened with a key while the player still points at the row
- **THEN** those 2 items glow as well and the tooltip disappears

#### Scenario: Row disappears
- **WHEN** the last counted item of the row leaves the bags while the player points at the row
- **THEN** the row disappears and its highlight ends
- **AND** if another row is now under the mouse, the items counted in that row glow instead

### Requirement: Items stay usable
The highlight MUST NOT change what happens when the player clicks, drags or points at an item, in and out of combat.

#### Scenario: Using an item in combat
- **WHEN** a highlight was shown and the player then right-clicks a usable item in the bags during combat
- **THEN** the item is used, with no error and no blocked action

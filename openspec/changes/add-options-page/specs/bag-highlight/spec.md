## MODIFIED Requirements

### Requirement: Highlight the counted items
While the player points at a quality row, every item counted in that row that is visible in an open bag SHALL stand out in the look that the player has chosen on the options page, and every other slot in the open bags SHALL be dimmed. The look SHALL be a glow until the player chooses another one, and where another requirement speaks of a glow, it means the chosen look. With the look "Off", nothing in the bags SHALL change, while the row and its part of the bar still light up. This SHALL work with combined and with separate bags.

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

#### Scenario: Another look
- **WHEN** the player chooses White frame and points at the Uncommon row
- **THEN** the items counted in it have a white frame and no glow, and every other slot is dimmed

#### Scenario: Only darken the rest
- **WHEN** the player chooses Only darken the rest and points at a row
- **THEN** the items counted in it look as always, and every other slot is dimmed

#### Scenario: Off
- **WHEN** the player chooses Off and points at a row
- **THEN** all slots look as always, and the row and its part of the bar light up

### Requirement: Items that cannot be shown
When items counted in the row are in a bag that is not open, the row's tooltip SHALL say how many. A stack SHALL count as one item. When all counted items are visible, or the look is "Off", there SHALL be no tooltip.

#### Scenario: Two items in a closed bag
- **WHEN** 5 stacks are counted in the Common row, 2 of them are in a closed bag, and the player points at the row
- **THEN** 3 stacks glow and the tooltip says that 2 items are in closed bags

#### Scenario: Everything is visible
- **WHEN** all counted items are in open bags and the player points at the row
- **THEN** no tooltip appears

#### Scenario: Replacement bag addon
- **WHEN** the panel was opened with `/baggregate`, none of the game's own bag windows is open, and the player points at a row
- **THEN** nothing glows, and the tooltip says that highlighting works only in the game's own bag windows

#### Scenario: Items in a closed bag with the look Off
- **WHEN** the look is Off, 2 counted items are in a closed bag, and the player points at the row
- **THEN** no tooltip appears

## ADDED Requirements

### Requirement: The highlight ends
The glow and the dimming SHALL disappear as soon as the player no longer points at the sign, or the row or the bags close.

#### Scenario: Leaving the sign
- **WHEN** the player moves the mouse from Uncommon to a place outside the row
- **THEN** all items look as they did before

#### Scenario: Moving to another sign
- **WHEN** the player moves the mouse from Uncommon to Rare
- **THEN** only the items of Rare glow

#### Scenario: Into the bags
- **WHEN** the player moves the mouse from a sign down to an item that glows, to click it
- **THEN** the glow has ended before the mouse is there

#### Scenario: Closing the bags with the keyboard
- **WHEN** the player points at a sign and closes the bags with a key, then opens them again away from the sign
- **THEN** nothing glows and nothing is dimmed

### Requirement: The highlight follows the bags
While the player keeps pointing at a sign, the highlight SHALL follow changes in the bags.

#### Scenario: Item moved
- **WHEN** the player points at Common and one of its stacks moves to another open slot
- **THEN** the stack glows in its new slot and the old slot is dimmed

#### Scenario: Bag opened
- **WHEN** the player points at a sign, 2 of its items are in a closed bag, that bag is opened with a key, and the same sign is still under the mouse afterwards
- **THEN** those 2 items glow as well

#### Scenario: Bag opened, and the row moves away
- **WHEN** the player points at a sign, and a bag that opens takes the place of the row, so that no sign is under the mouse any more
- **THEN** nothing glows and nothing is dimmed

#### Scenario: Last item gone
- **WHEN** the last item of the sign leaves the bags while the player points at the sign
- **THEN** nothing glows and nothing is dimmed any more

## MODIFIED Requirements

### Requirement: Highlight the counted items
While the player points at a sign of the price row, every item that belongs to it and is visible in an open bag SHALL stand out in the look that the player has chosen on the options page, and every other slot in the open bags SHALL be dimmed. That SHALL include items without a vendor price. The look SHALL be a glow in the color of each item's own rarity until the player chooses another one, and where another requirement speaks of a glow, it means the chosen look. With the look "Off", nothing in the bags SHALL change, while the row still shows the name and the sum. When no item in the bags belongs to the sign, nothing in the bags SHALL change either. This SHALL work with combined and with separate bags.

#### Scenario: Combined bags
- **WHEN** the combined bag holds 20 items, 3 of them are weapons, and the player points at Weapons
- **THEN** those 3 items glow and the other 17 items are dimmed

#### Scenario: Separate bags
- **WHEN** 3 separate bags are open with one Uncommon item in each, and the player points at Uncommon
- **THEN** one item glows in each of the 3 bags and everything else in them is dimmed

#### Scenario: Different rarities in one type
- **WHEN** the bags hold a white, a green and a blue sword and the player points at Weapons
- **THEN** the first glows white, the second green and the third blue

#### Scenario: Same quality without a vendor price
- **WHEN** the bags hold a Common item worth 5 silver and a hearthstone, and the player points at Common
- **THEN** both glow

#### Scenario: Pointing at the total
- **WHEN** the player points at the sum or at the gear
- **THEN** nothing glows and nothing is dimmed

#### Scenario: Another look
- **WHEN** the player chooses White frame and points at Uncommon
- **THEN** its items have a white frame and no glow, and every other slot is dimmed

#### Scenario: Only darken the rest
- **WHEN** the player chooses Only darken the rest and points at a sign
- **THEN** its items look as always, and every other slot is dimmed

#### Scenario: Off
- **WHEN** the player chooses Off and points at a sign
- **THEN** all slots look as always, and the row shows the name and the sum

### Requirement: Items that cannot be shown
Items that belong to the sign and are in a bag that is not open SHALL count in its sum like all others, and nothing SHALL say that they cannot stand out. While none of the game's own bag windows is open, a tooltip SHALL say that highlighting works only there. It SHALL stand above the row, or below it where there is no room above, and SHALL NOT cover the row. For a sign without items, or when the look is "Off", there SHALL be no tooltip.

#### Scenario: Two items in a closed bag
- **WHEN** 5 stacks belong to Common, 2 of them are in a closed bag, and the player points at Common
- **THEN** 3 stacks glow, the sum is that of all 5, and no tooltip appears

#### Scenario: Everything is visible
- **WHEN** all items of the sign are in open bags and the player points at it
- **THEN** no tooltip appears

#### Scenario: Replacement bag addon
- **WHEN** the row was opened with `/baggregate`, none of the game's own bag windows is open, and the player points at a sign with items
- **THEN** nothing glows, and a tooltip above the row says that highlighting works only in the game's own bag windows

#### Scenario: No room above the row
- **WHEN** none of the game's own bag windows is open, the player has put the row at the top of the screen and points at a sign with items
- **THEN** the tooltip stands below the row, and the name and the price can be read

#### Scenario: Items in a closed bag with the look Off
- **WHEN** the look is Off, 2 items of the sign are in a closed bag, and the player points at it
- **THEN** no tooltip appears

### Requirement: Items stay usable
The highlight MUST NOT change what happens when the player clicks, drags or points at an item, in and out of combat.

#### Scenario: Using an item in combat
- **WHEN** a highlight was shown and the player then right-clicks a usable item in the bags during combat
- **THEN** the item is used, with no error and no blocked action

#### Scenario: Using an item while pointing
- **WHEN** the player points at a sign during combat and uses an item in the bags by its key on an action bar
- **THEN** the item is used, with no error and no blocked action

### Requirement: A darkened slot is dark up to its edge
Where the highlight darkens a slot, it SHALL also darken everything that the game draws around the picture of the item: the quality border, the gold frame of a quest item and the light of a new item. The gaps between the slots SHALL stay as they are. The preview on the options page SHALL look the same.

#### Scenario: Quest items in the dark
- **WHEN** the player points at Uncommon and the bags hold white quest items
- **THEN** no gold line stays bright around them

#### Scenario: A new item in the dark
- **WHEN** the player points at a sign while a slot that does not belong to it still has the light of a new item
- **THEN** no bright line stays around that slot

## REMOVED Requirements

### Requirement: Highlight ends
**Reason**: it has scenarios about the rows and switches of the bag panel, which are gone.
**Migration**: the rest goes on, with the price row, as "The highlight ends".

### Requirement: Highlight follows the bags
**Reason**: it has scenarios about the rows and switches of the bag panel, which are gone.
**Migration**: the rest goes on, with the price row, as "The highlight follows the bags".

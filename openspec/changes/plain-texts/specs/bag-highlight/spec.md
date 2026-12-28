## MODIFIED Requirements

### Requirement: Items that cannot be shown
Items that belong to the sign and are in a bag that is not open SHALL count in its sum like all others, and nothing SHALL say that they cannot stand out. While none of the game's own bag windows is open, a tooltip SHALL say "Open the game's own bags to see where these items are." It SHALL stand above the row, or below it where there is no room above, and SHALL NOT cover the row. For a sign without items, or when the look is "Off", there SHALL be no tooltip.

#### Scenario: Two items in a closed bag
- **WHEN** 5 stacks belong to Common, 2 of them are in a closed bag, and the player points at Common
- **THEN** 3 stacks glow, the sum is that of all 5, and no tooltip appears

#### Scenario: Everything is visible
- **WHEN** all items of the sign are in open bags and the player points at it
- **THEN** no tooltip appears

#### Scenario: Replacement bag addon
- **WHEN** the row was opened with `/baggregate`, none of the game's own bag windows is open, and the player points at a sign with items
- **THEN** nothing glows, and a tooltip above the row says to open the game's own bags

#### Scenario: No room above the row
- **WHEN** none of the game's own bag windows is open, the player has put the row at the top of the screen and points at a sign with items
- **THEN** the tooltip stands below the row, and the name and the price can be read

#### Scenario: Items in a closed bag with the look Off
- **WHEN** the look is Off, 2 items of the sign are in a closed bag, and the player points at it
- **THEN** no tooltip appears

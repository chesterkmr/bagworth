## ADDED Requirements

### Requirement: A darkened slot is dark up to its edge
Where the highlight darkens a slot, it SHALL also darken everything that the game draws around the picture of the item: the quality border, the gold frame of a quest item and the light of a new item. The gaps between the slots SHALL stay as they are. The preview on the options page SHALL look the same.

#### Scenario: Quest items in the dark
- **WHEN** the player points at the Uncommon row and the bags hold white quest items
- **THEN** no gold line stays bright around them

#### Scenario: A new item in the dark
- **WHEN** the player points at a row while a slot that is not counted still has the light of a new item
- **THEN** no bright line stays around that slot

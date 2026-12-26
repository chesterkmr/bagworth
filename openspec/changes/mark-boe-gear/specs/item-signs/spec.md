## ADDED Requirements

### Requirement: Bound or not, on weapons and armor
Every item whose sign is the one for weapons or the one for armor SHALL also say whether it is bound to the character, with one of two marks in the lower right corner of its slot. This SHALL hold for every quality, gray and white too.

| The piece | Its mark |
|---|---|
| is bound to the character | a small lock on a black disc |
| is not bound and binds when equipped | the word "BoE" in white, like the number of a stack |
| is not bound and does not bind when equipped | none |
| lies in the slot more than once | none: the number of the stack stands there alone |

Items with any other sign SHALL have no mark, also if they are bound or will be. The word SHALL be "BoE" in every language of the game.

#### Scenario: Three swords
- **WHEN** a bag holds a green sword that binds when equipped and was never worn, a blue sword that is soulbound, and a white sword that never binds
- **THEN** the first has "BoE", the second has the lock, and the third has no mark

#### Scenario: Gray and bound
- **WHEN** a gray piece of armor is soulbound
- **THEN** it has the lock

#### Scenario: Boss loot
- **WHEN** a piece of armor from a boss is soulbound, and the group can still get it for some hours
- **THEN** it has the lock

#### Scenario: Bound stack
- **WHEN** a slot holds 200 arrows that are bound
- **THEN** it shows the number 200 and no lock

#### Scenario: Other things that bind
- **WHEN** a bag holds the Hearthstone, a quest item, a recipe that is bound, and a bag that binds when equipped
- **THEN** none of them has a mark

#### Scenario: Sword of a quest
- **WHEN** a soulbound sword starts a quest that the player has not done
- **THEN** it has the "!" and no mark
- **AND** once that quest is done, it has the check and no mark

### Requirement: The mark is true at that moment
The mark SHALL always say what holds for the piece that is in the slot at that moment, and SHALL follow every change without the player closing the bags or pointing at anything. While the game has not told how a piece binds that is not bound, the piece SHALL have its sign without a mark, and it SHALL get "BoE" by itself if the game then says that it binds when equipped. A mark SHALL never be a guess.

#### Scenario: Worn once
- **WHEN** the player equips a sword with "BoE" and takes it off again
- **THEN** it has the lock in the bags

#### Scenario: Two swords change places
- **WHEN** the player drags a sword with "BoE" onto a slot with a soulbound one
- **THEN** each has its own mark in its new slot

#### Scenario: A potion takes the place
- **WHEN** a potion comes into the slot where a sword with "BoE" was
- **THEN** the slot has the sign of the potion and no mark

#### Scenario: Not told yet
- **WHEN** the player logs in and opens the bags before the game has told how an unbound sword binds
- **THEN** the sword has its sign without a mark
- **AND** it gets "BoE" without the player doing anything, as soon as the game has told that it binds when equipped

#### Scenario: Bound, and not told yet
- **WHEN** the game has not told how a sword binds, but the sword is soulbound
- **THEN** it has the lock together with its sign

### Requirement: A mark belongs to its sign
A mark SHALL come and go together with the sign of its slot, and SHALL be dark whenever that sign is. It SHALL lie above the time of a cooldown. Clicking, dragging, splitting, linking and pointing SHALL do on a mark what they do beside it, in and out of a fight, with the mouse and with a controller. Text size, colorblind mode and the colors of the qualities SHALL NOT change a mark.

#### Scenario: Search
- **WHEN** the player types "potion" into the search field of the bags
- **THEN** "BoE" and locks are as dark as the numbers and signs of their slots, and bright again when the field is emptied

#### Scenario: Pointing at a row
- **WHEN** the player points at a row of the bag panel
- **THEN** the marks in the darkened slots are dark, and those of the items that stand out are not

#### Scenario: Switched off
- **WHEN** the bags are open and the player switches "Item signs" off and on again
- **THEN** all marks go with the signs at once, and come back with them at once

#### Scenario: Click on the mark
- **WHEN** the player drags a sword by its mark onto the mark of another one, in a fight
- **THEN** both change places, with no error and no blocked action

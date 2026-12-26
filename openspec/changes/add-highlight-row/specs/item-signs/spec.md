## MODIFIED Requirements

### Requirement: A sign on every item
Every item in an open bag window of the game and in the keyring SHALL carry one round sign in the upper right corner of its slot. Its picture SHALL say which of these ten types the item has, and every item SHALL have exactly one. An empty slot SHALL have no sign. The slots of the bank and of other bag addons SHALL have none.

| Type | Picture | What it is on |
|---|---|---|
| Key | key | what the game counts as a key, also if it belongs to a quest |
| Quest | "!" | quest items, items that start a quest, and what else the game counts as a quest item |
| Weapon | sword | weapons, tools that are held like one, arrows and bullets |
| Armor | shield | what the game counts as armor and any character can wear, also if this one cannot |
| Usable | vial | food, potions, bandages and other things that are used up, and armor that nobody can wear |
| Material | leaf | cloth, leather, ore, herbs, meat and other reagents |
| Recipe | scroll | recipes and books that teach something |
| Bag | backpack | bags, quivers and ammo pouches |
| Junk | coin | gray odds and ends |
| Other | pouch | everything else, such as mounts, pets, lockboxes and the Hearthstone |

If more than one fits, the one that stands higher in the table SHALL count.

#### Scenario: A mixed bag
- **WHEN** the player opens a bag with a potion, a piece of cloth, a sword, a gray bone and the Hearthstone
- **THEN** they carry the vial, the leaf, the sword, the coin and the pouch

#### Scenario: Gray sword
- **WHEN** a bag holds a gray sword
- **THEN** it carries the sword and not the coin

#### Scenario: Key of a quest
- **WHEN** a key belongs to a quest
- **THEN** it carries the key and not the "!"

#### Scenario: Letter that starts a quest
- **WHEN** a letter starts a quest that the player has not done
- **THEN** it carries the "!"

#### Scenario: Cloth that a quest asks for
- **WHEN** a quest in the log asks for Wool Cloth
- **THEN** Wool Cloth carries the leaf, as always

#### Scenario: Armor that cannot be worn
- **WHEN** a bag holds a Mana Agate, which the game counts as armor
- **THEN** it carries the vial

### Requirement: A sign gets dark with its slot
While the game itself darkens a slot, for example because the item does not match the search or cannot be put into the open bank, its sign SHALL be as dark as the slot. While the player points at a sign of the price row, the signs of the darkened slots SHALL be dark too. The sign SHALL lie above the time of a cooldown.

#### Scenario: Search
- **WHEN** the player types "potion" into the search field of the bags
- **THEN** the signs of all items that do not match are dark, and they are bright again when the field is emptied

#### Scenario: Bank open
- **WHEN** the bank is open and the game darkens what cannot be put into it
- **THEN** the signs of those items are dark, and bright again when the bank closes

#### Scenario: Pointing at a row
- **WHEN** the player points at a sign of the price row
- **THEN** the signs in the darkened slots are dark, and those of the items that stand out are not

#### Scenario: Search and row at once
- **WHEN** an item does not match the search and belongs to the sign pointed at
- **THEN** its slot glows, and its sign stays dark

### Requirement: A mark belongs to its sign
A mark SHALL come and go together with the sign of its slot, and SHALL be dark whenever that sign is. It SHALL lie above the time of a cooldown. Clicking, dragging, splitting, linking and pointing SHALL do on a mark what they do beside it, in and out of a fight, with the mouse and with a controller. Text size, colorblind mode and the colors of the qualities SHALL NOT change a mark.

#### Scenario: Search
- **WHEN** the player types "potion" into the search field of the bags
- **THEN** "BoE" and locks are as dark as the numbers and signs of their slots, and bright again when the field is emptied

#### Scenario: Pointing at a row
- **WHEN** the player points at a sign of the price row
- **THEN** the marks in the darkened slots are dark, and those of the items that stand out are not

#### Scenario: Switched off
- **WHEN** the bags are open and the player switches "Item signs" off and on again
- **THEN** all marks go with the signs at once, and come back with them at once

#### Scenario: Click on the mark
- **WHEN** the player drags a sword by its mark onto the mark of another one, in a fight
- **THEN** both change places, with no error and no blocked action

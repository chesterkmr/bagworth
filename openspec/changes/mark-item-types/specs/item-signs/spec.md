## Purpose

Shows on every item in the game's open bags, with one small round sign, what kind of item it is and of which quality, so that the player finds things without pointing at each slot.

## ADDED Requirements

### Requirement: A sign on every item
Every item in an open bag window of the game and in the keyring SHALL carry one round sign in the upper right corner of its slot. Its picture SHALL say which of these ten types the item has, and every item SHALL have exactly one. An empty slot SHALL have no sign. The slots of the bank, of the bag panel and of other bag addons SHALL have none.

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

### Requirement: The ring shows the quality
The ring of a sign SHALL have the color of the item's quality, as the player has chosen it in the game. Gray and white items SHALL have a thinner and dimmer ring than all others. The picture SHALL keep its own colors.

#### Scenario: Two qualities
- **WHEN** a bag holds a white and a green sword
- **THEN** both carry the same sword, the white one with a thin gray ring and the green one with a wider green ring

#### Scenario: Another color
- **WHEN** the bags are open and the player chooses another color for one quality in the game's options
- **THEN** the rings of that quality have it at once

### Requirement: Signs follow the bags
The signs SHALL always be those of the items that are in the slots at that moment, with combined and with separate bags, whichever bags are open and in which order they were opened. After a change they SHALL follow without the player closing the bags or pointing at anything. While the game has not told the type or the quality of an item yet, its slot SHALL have no sign, and it SHALL get the right one as soon as both are known. A sign SHALL never be a guess.

#### Scenario: Item moved
- **WHEN** the player moves a sword to an empty slot of another open bag
- **THEN** the sword has its sign in the new slot, and the old slot has none

#### Scenario: Two items change places
- **WHEN** the player drags a potion onto a slot with a sword
- **THEN** each has its own sign in its new slot

#### Scenario: Slot gets empty
- **WHEN** the player uses up, sells or destroys the last piece of an item
- **THEN** its slot has no sign

#### Scenario: Loot arrives
- **WHEN** the bags are open and an item is looted
- **THEN** it has its sign as soon as it is in its slot and the game knows it

#### Scenario: One bag opened alone
- **WHEN** the player uses separate bags and opens only the third one
- **THEN** its items have their signs, and when a second bag is opened, the items of both have theirs

#### Scenario: Combined and separate
- **WHEN** the player switches between combined and separate bags, or puts on another bag, with the bags open
- **THEN** every item has its own sign, and no sign is left where no slot is

#### Scenario: Item not known yet
- **WHEN** the player logs in and opens the bags before the game knows an item
- **THEN** its slot has no sign, and it gets one without the player doing anything

#### Scenario: The interface was hidden
- **WHEN** a movie hides the interface while bags are open, and it comes back
- **THEN** the items in the open bags have their signs

### Requirement: A sign gets dark with its slot
While the game itself darkens a slot, for example because the item does not match the search or cannot be put into the open bank, its sign SHALL be as dark as the slot. While the player points at a row of the bag panel, the signs of the darkened slots SHALL be dark too. The sign SHALL lie above the time of a cooldown.

#### Scenario: Search
- **WHEN** the player types "potion" into the search field of the bags
- **THEN** the signs of all items that do not match are dark, and they are bright again when the field is emptied

#### Scenario: Bank open
- **WHEN** the bank is open and the game darkens what cannot be put into it
- **THEN** the signs of those items are dark, and bright again when the bank closes

#### Scenario: Pointing at a row
- **WHEN** the player points at a row of the bag panel
- **THEN** the signs in the darkened slots are dark, and those of the items that stand out are not

#### Scenario: Search and row at once
- **WHEN** an item does not match the search and is counted in the row pointed at
- **THEN** its slot glows, and its sign stays dark

### Requirement: The bags work as without signs
The addon SHALL only lay finished pictures of its own over the slots. It MUST NOT change or replace anything in the game's bag windows, MUST NOT tie itself to what a slot does, and MUST NOT make a new picture inside a bag window. A sign MUST NOT take the mouse. Clicking, dragging, splitting, linking and pointing SHALL do on a sign what they do beside it, in and out of a fight, with the mouse and with a controller.

#### Scenario: Click on the sign
- **WHEN** the player right-clicks a potion exactly on its sign, in a fight
- **THEN** the potion is used, with no error and no blocked action

#### Scenario: Dragging by the sign
- **WHEN** the player drags an item with the mouse on its sign and lets go exactly on the sign of another item
- **THEN** both items change places

#### Scenario: Pointing at the sign
- **WHEN** the player points at a sign
- **THEN** the tooltip of the item appears as it does beside the sign

#### Scenario: Bags opened in a fight
- **WHEN** the player opens the bags for the first time during a fight
- **THEN** every item has its sign, and there is no error and no blocked action

### Requirement: Signs can be switched off
While "Item signs" is switched off on the options page, no item SHALL carry a sign, and no tooltip SHALL have a line about left over items. Everything else of the addon SHALL work as before. Both SHALL come and go at once, also while bags are open.

#### Scenario: Switched off with open bags
- **WHEN** the bags are open and the player switches "Item signs" off
- **THEN** all signs are gone at once, and the highlight still works

#### Scenario: Switched on again
- **WHEN** the player switches it on again with the bags open
- **THEN** every item has its sign at once

### Requirement: The bags stay quick
With full bags, opening them, looting, sorting and typing into the search field SHALL NOT make the game stutter because of the signs.

#### Scenario: Sorting full bags
- **WHEN** the player sorts full bags with the game's button
- **THEN** the signs follow, and the picture does not halt longer than with the signs switched off

## Purpose

One slim row directly above the open bags, with round signs for item types and rarities. Pointing at a sign shows in the bags which items belong to it, and in the row what they are worth to a vendor.

## ADDED Requirements

### Requirement: One row above the bags
The price row SHALL have, from the left, the signs of the types, the price, the signs of the rarities from Poor to Legendary, and a gear at its right end. It SHALL be as wide as the bags it stands above, and have no title and no X. It SHALL be made of the game's own parts. It takes the place of the bag panel: there are no rows, no bar and no pictures of items any more. A click anywhere on the row SHALL NOT reach what lies behind it.

#### Scenario: Combined bags
- **WHEN** the player opens combined bags with less than 1,000 gold worth of items and has changed no setting
- **THEN** the row is directly above them, as wide as they are, with six types on the left, the price in the middle, six rarities and the gear on the right, all in one line

#### Scenario: Separate bags
- **WHEN** the player uses separate bags and opens all of them
- **THEN** there is one row, as wide as a single bag, and its price is that of all bags

#### Scenario: Click beside a sign
- **WHEN** the player clicks the price or the edge of the row
- **THEN** nothing happens, neither in the row nor in the game world behind it

### Requirement: What the signs stand for
Each sign SHALL stand for the items in this table. Its name SHALL be in the client's language where the client has the word. If the client's name for a type is too long for the row, its shorter name for that class of items SHALL stand there.

| Sign | Items |
|---|---|
| Weapons, Armor, Consumables, Reagents, Recipes, Quest Items, Key, Bags, Other gray items, Everything else | Those whose sign in the bags has the picture of this type. Quest Items also has those that are left over from a quest |
| Left over | Exactly those that have the check, with the same meaning and the same limits as `leftover-items` describes |
| BoE, Soulbound | Exactly the weapons and armor that have this mark |
| Poor to Legendary | All items of this rarity |

This SHALL hold as well while "Item signs" is switched off and nothing in the bags shows it.

#### Scenario: A green sword
- **WHEN** the bags hold an unbound green sword that binds when equipped
- **THEN** it belongs to Weapons, to Uncommon and to BoE

#### Scenario: A left over item
- **WHEN** a quest has left a potion that has the check
- **THEN** it belongs to Left over, to Quest Items and to its rarity, and not to Consumables

#### Scenario: Item signs switched off
- **WHEN** "Item signs" is switched off and the player points at Soulbound
- **THEN** the same items stand out as if it was switched on

#### Scenario: The check comes later
- **WHEN** the row is open right after a login, and after some seconds the game has told enough for an item to get its check
- **THEN** the item belongs to Left over from then on, without the player doing anything

#### Scenario: Long name
- **WHEN** the game runs in German and the player points at the sign for consumables
- **THEN** the row says "Verbrauchbares" and not the longer "Verbrauchbare Gegenstände"

### Requirement: Pointing at a sign
While the player points at a sign, the sign SHALL get a light ring, all other signs SHALL step back, and the middle SHALL show its name and what its items are worth, as `bag-value` describes. `bag-highlight` describes what happens in the bags. All of it SHALL happen at once and end at once when the mouse leaves the sign. A click on a sign SHALL do nothing. Nothing SHALL be hidden, and nothing SHALL stay switched on.

A sign without items in the bags SHALL be faint. Pointing at it SHALL say "None in your bags" and leave the bags as they are.

#### Scenario: Pointing at Armor
- **WHEN** the player points at Armor and the armor in the bags is worth 12 gold
- **THEN** the middle says "Armor" and 12 gold, and the sign has a light ring

#### Scenario: Leaving the sign
- **WHEN** the mouse leaves the sign
- **THEN** the middle says "Sell Price" and the sum of everything, and all signs and the bags look as before

#### Scenario: A faint sign
- **WHEN** the bags hold no recipe and the player points at Recipes
- **THEN** the middle says "Recipes" and "None in your bags", and nothing in the bags changes

#### Scenario: Across all signs
- **WHEN** the mouse moves from sign to sign without leaving the row
- **THEN** the bags change from one group to the next and never look normal in between

#### Scenario: Click on a sign
- **WHEN** the player clicks a sign, with either button
- **THEN** nothing happens

#### Scenario: The last item goes
- **WHEN** the player points at Recipes and uses up the only recipe
- **THEN** the sign gets faint, the middle says "None in your bags", and the bags look normal

### Requirement: Rarities without color
The better the rarity, the smaller SHALL be the hole in the ring of its sign: from a thin ring for Poor to none at all for Legendary. The colors SHALL be those of the player, also when they are changed while the row is open.

#### Scenario: Weak colors
- **WHEN** a player cannot tell green from gray
- **THEN** the signs of Poor and Uncommon still differ, and pointing at them says their names

#### Scenario: Changed color
- **WHEN** the player changes the color of Uncommon in the game's options while the row is open
- **THEN** its ring has the new color at once

### Requirement: The signs make room for the price
Nothing in the row SHALL overlap or be cut off. The signs SHALL stand beside the price in one line. If the widest text that can stand in the middle has no room there, they SHALL stand in two lines, then in three, and if that is not enough, below the price. A row with more lines is higher and grows upward.

The signs SHALL change their places only when the row opens, when a bag opens, closes or moves, when a setting, the text size or colorblind mode changes, and when the sum of everything gets too wide. They SHALL NOT do so for a sum while the player points at a sign, but as soon as the player no longer does. Until then a sum that is too wide SHALL have smaller letters. While the row is open, they SHALL NOT go back to fewer lines because the sum gets smaller.

#### Scenario: A thousand gold
- **WHEN** the items in combined bags are worth 1,000 gold or more and the player opens them
- **THEN** the signs stand in two lines and the whole sum is readable

#### Scenario: Largest text over one separate bag
- **WHEN** the text size is at its maximum and the row stands above a single separate bag
- **THEN** the price stands above the signs, its letters are as large as the width allows, and nothing is cut off

#### Scenario: Richer while pointing
- **WHEN** the player points at a sign and new loot makes the sum of everything too wide for one line
- **THEN** no sign moves, and the row gets its second line once the player points at no sign any more

#### Scenario: From one sign to the next
- **WHEN** the row waits for its second line and the mouse moves straight from one sign to the next
- **THEN** no sign moves under the mouse

#### Scenario: A bag opens while pointing
- **WHEN** the player points at a sign and opens another separate bag with a key
- **THEN** the row stands at its new place at once, and only the sign that is under the mouse then is pointed at, if there is one

#### Scenario: Richer and another bag at once
- **WHEN** the row waits for its second line because the player points at a sign, and another bag opens
- **THEN** the row stands at its new place at once, with its second line

#### Scenario: Poorer again
- **WHEN** the row has two lines and the player sells items until one line would be enough
- **THEN** it keeps two lines until it opens anew, a bag opens or closes, or a setting changes

### Requirement: Place above the bags
Beside open bags the row SHALL stand 8 above them, with the left edges in line. With separate bags it SHALL stand above the first column of bags that has room, counted from the right edge of the screen. A place has room when the row is completely on the screen there and covers neither an open bag nor the open bank window. If the row has no room at the chosen size, it SHALL take the largest smaller size with room, down to 80%. The choice SHALL stay, and count again as soon as there is room. The row SHALL follow when a bag opens or closes, when the bank opens, and when the game shrinks the bags.

#### Scenario: Another bag on top
- **WHEN** separate bags are open and the player opens one more, which the game puts on top of the others in the same column
- **THEN** the row stands above that one, or above the next column to the left if there is no room any more

#### Scenario: The first column is full
- **WHEN** the bags of the right column reach the top of the screen and there is a second column
- **THEN** the row stands above the second one

#### Scenario: Too large for the room
- **WHEN** the player has chosen 150%, and above the bags there is only room for 100%
- **THEN** the row has 100%, and 150% again when the bags leave enough room

#### Scenario: The game shrinks the bags
- **WHEN** the player opens the bank on a narrow screen and the game shrinks the bags
- **THEN** the row shrinks with them and is as wide as they are

#### Scenario: The minimap
- **WHEN** the combined bags are so high that the row reaches the minimap
- **THEN** the row lies in front of its lower edge

### Requirement: No room above the bags
When the row has no room above any bag, not even at 80%, it SHALL stand left of the bags in the narrow form that it has above one separate bag, 11 beside them, with the upper edges in line, but not above the upper edge of the screen. If there is no room left of them, it SHALL stand right of them in the same way. If there is none either, it SHALL stand in the narrow form at the top of the screen, with its left edge in line with the leftmost bag, and MAY cover the top of the bags. It SHALL then come to the front once. Bags that the player clicks and windows that lie on them SHALL stay in front of it.

#### Scenario: Very large bags
- **WHEN** the player opens combined bags with 128 slots at an interface scale of 115%
- **THEN** the row stands left of them in its narrow form and covers nothing of them

#### Scenario: No room at any side
- **WHEN** such bags and the bank are open on a narrow screen, so that there is no room on the left or right either
- **THEN** the row lies over the upper left corner of the bags, completely on the screen and in front of them
- **AND** the coin and the X of combined bags stay free

#### Scenario: Room again
- **WHEN** the row stands left of the bags and the player switches to separate bags that leave room above
- **THEN** the row stands above them

### Requirement: Size of the row
The player SHALL be able to choose the size of the whole row, signs, letters and gear: 80%, 90%, 100%, 110%, 125% or 150% of the size of the bags. It SHALL be 100% until the player chooses another one, and SHALL count for all characters. The row SHALL never get wider than the bags, so a larger one MAY need more lines. It SHALL never be smaller than 75% of the interface. The text size changes only the letters.

#### Scenario: Larger
- **WHEN** the player chooses 125% beside open combined bags
- **THEN** signs, letters and gear are larger at once, the row is as wide as before, and its signs stand in two lines

#### Scenario: Only the letters
- **WHEN** the player chooses a larger text size
- **THEN** only the texts in the row get larger, and the signs make room for them

#### Scenario: Another character
- **WHEN** the player chooses 80% and logs in with another character
- **THEN** the row has 80% there

### Requirement: Which signs are in the row
The player SHALL be able to choose for each of the 19 signs whether it is in the row. At first Weapons, Armor, Consumables, Reagents, Recipes, Quest Items and the six rarities SHALL be in, and Left over, Key, Bags, Other gray items, Everything else, BoE and Soulbound SHALL be out. Their order SHALL be fixed. A sign that is taken out SHALL leave no gap. The choice SHALL count for all characters. Taking a sign out SHALL change no sum.

#### Scenario: Taking one out
- **WHEN** the player takes Recipes out
- **THEN** Quest Items stands where Recipes was, and "Sell Price" shows the same sum as before

#### Scenario: All of them
- **WHEN** the player puts all 19 into the row above combined bags
- **THEN** they stand in two lines and nothing overlaps

#### Scenario: None of them
- **WHEN** the player takes all signs out
- **THEN** the row shows the price and the gear

#### Scenario: A later version
- **WHEN** a later version of the addon brings a new sign
- **THEN** what the player has chosen for the old ones stays

### Requirement: The row without a bag window of the game
When no bag window of the game is open, the row SHALL be 430 wide and stand where the player has put it, or else in the middle of the width, below the middle of the height. The player SHALL be able to drag it by its middle. Pointing there SHALL show the cursor for moving and the hint "Drag to move", and once the player has put it somewhere also "<Right-click to reset>", which puts it back to the middle. The place SHALL be kept for all characters, and the row SHALL always be completely on the screen. Beside open bags the row SHALL NOT be draggable.

#### Scenario: Dragging it
- **WHEN** the bags are closed, the player types `/baggregate`, drags the row to a corner, closes it, types `/reload` and opens it again
- **THEN** it is in that corner

#### Scenario: Right-click
- **WHEN** the player right-clicks the middle of a row that was dragged
- **THEN** it stands in the middle of the screen again, and the hint offers no reset any more

#### Scenario: Beside the bags
- **WHEN** the bags are open and the player points at the middle of the row
- **THEN** there is no hint and no cursor for moving, and dragging does nothing

#### Scenario: The bags open during a drag
- **WHEN** the player drags the row while no bag is open, and opens the bags with a key
- **THEN** the drag ends, the row stands above the bags, and the place it had reached is kept for the next time without bags

#### Scenario: A place from the old panel
- **WHEN** the player had put the bag panel somewhere without open bags, and updates
- **THEN** the row opens there, moved as far as it must to be completely on the screen

### Requirement: The gear
A click on the gear SHALL open a menu above it, or below it without room above, with the entries "Gold tracker" and "XP tracker" and, below a line, "Options". A tracker SHALL have a check while its window is open. A click on it SHALL open or close that window, and the menu SHALL stay open. A tracker that is switched off SHALL NOT be in the menu. "Options" SHALL open the page of the price row. When both trackers are switched off, a click on the gear SHALL open that page at once. In a fight only the page SHALL stay closed, and the chat SHALL say so in the words of the game.

#### Scenario: Opening a tracker
- **WHEN** the player clicks the gear and then "Gold tracker"
- **THEN** the gold tracker opens, its entry has a check, the menu is still open, and one sound is heard

#### Scenario: Opened in another way
- **WHEN** the XP tracker was opened with `/baggregate xp` and the player clicks the gear
- **THEN** "XP tracker" has a check

#### Scenario: One tracker switched off
- **WHEN** the gold tracker is switched off and the player clicks the gear
- **THEN** the menu has "XP tracker" and "Options"

#### Scenario: In a fight
- **WHEN** the player opens a tracker from the menu during a fight, and then clicks "Options"
- **THEN** the tracker opens, and "Options" only writes "Baggregate: You can't do that while in combat" into the chat

#### Scenario: Gear and sign
- **WHEN** the menu is open and the player points at a sign
- **THEN** the sign works as always, and the menu stays open until the player clicks elsewhere

### Requirement: The row and our other windows
A tracker or a history that was never dragged SHALL NOT open over the price row, as long as the screen has another place for it. The row SHALL NOT move because one of our windows opens.

#### Scenario: A tracker opens
- **WHEN** the row stands left of very large bags and the player opens a tracker that was never dragged
- **THEN** the tracker covers neither the row nor the bags, as long as there is room

### Requirement: Choices from before the update
The row SHALL NOT use what the player had chosen for the bag panel in Filter or by dragging it to a side of the bags. Every rarity counts again. "Open with the bags", the item highlight, the text size and the place without open bags SHALL stay as they were. An earlier version that is installed again SHALL find its old choices as they were.

#### Scenario: Poor was switched off
- **WHEN** the player had switched Poor off in the bag panel and installs this version
- **THEN** the sum has the gray items in it

#### Scenario: Going back
- **WHEN** the player then installs v0.0.10-alpha again
- **THEN** Poor is still switched off there, and the panel stands at the side the player had chosen

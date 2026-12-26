## MODIFIED Requirements

### Requirement: Previews
Under Item highlight the page SHALL show six bag slots, four with items that match and two that do not, in the chosen look. While Item signs is on, each of the six SHALL carry a sign as in the bags: coin, "!", check, shield, coin and sword from the left, dark where the slot is dark. The one with the shield SHALL have the mark "BoE" and the one with the sword the lock, as in the bags. Under Text Size it SHALL show one row of the bag panel in the chosen size. Both SHALL follow each choice at once. They SHALL follow the player's item quality colors and colorblind mode, and SHALL NOT react to the mouse.

#### Scenario: Another look
- **WHEN** the player changes Item highlight from Glow to White frame
- **THEN** the matching slots in the preview get a white frame instead of their glow, and the other two stay dark

#### Scenario: Signs in the preview
- **WHEN** the player switches Item signs off and on again
- **THEN** the six slots lose their signs and both marks and get them back at once, and the look stays

#### Scenario: Another size
- **WHEN** the player chooses Gigantic
- **THEN** the row in the preview is at 200%, fits into its box, and nothing else on the page moves

### Requirement: The switch for the signs
Between Open with the bags and Item highlight the page SHALL have the switch "Item signs". Pointing at it SHALL say "Shows in your bags what each item is. The ring has the color of its quality." and list each sign with its picture and a word, in the client's language where the client has the word. Below them it SHALL explain the two marks in the client's own words: the lock with "Soulbound", and "BoE: Binds when equipped". The heading above SHALL be "Bags and Bag Panel". Everything on the page SHALL still be in sight without scrolling.

#### Scenario: What a sign means
- **WHEN** the player points at "Item signs"
- **THEN** a tooltip lists eleven pictures with a word for each, among them the check with "Quest items left over"
- **AND** its last two lines are the lock with "Soulbound", and "BoE: Binds when equipped"

#### Scenario: Another language
- **WHEN** the game runs in German and the player points at "Item signs"
- **THEN** the last line begins with "BoE:" and goes on with the German words that the game writes on such an item

#### Scenario: Switching beside open bags
- **WHEN** the page and the bags are open and the player clicks the box or its label
- **THEN** the signs and marks in the preview and in the bags go or come at once, with the sound of the other boxes

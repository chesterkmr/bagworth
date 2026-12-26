## MODIFIED Requirements

### Requirement: Settings count at once and are kept
Each choice on the page SHALL count at once and be kept after logging out. Open with the bags, Item signs, Item highlight and Text Size SHALL count for all characters of the account, Gold tracker and XP tracker for the character that is played. Until the player chooses something, the panel opens with the bags, the items have their signs, the highlight is Glow, both trackers are on and Text Size is Same as the game. A saved choice that the addon does not know SHALL count as that default.

#### Scenario: After the update
- **WHEN** a player with sessions, history, dragged windows and a filter installs this version and changes nothing on the page
- **THEN** everything looks, stands and counts as before, except that every item in the bags has its sign

#### Scenario: Another character
- **WHEN** the player chooses White frame, switches Item signs and the gold tracker off, and logs in with another character
- **THEN** the highlight is White frame there, the items have no signs, and the gold tracker is on

#### Scenario: An earlier version in between
- **WHEN** the player makes choices on the page, installs v0.0.5-alpha, which does not know them, and then this version again
- **THEN** the choices count again
- **AND** a tracker that is off here and has counted there keeps what it counted, and its session is paused

### Requirement: Previews
Under Item highlight the page SHALL show six bag slots, four with items that match and two that do not, in the chosen look. While Item signs is on, each of the six SHALL carry a sign as in the bags: coin, "!", check, shield, coin and pouch from the left, dark where the slot is dark. Under Text Size it SHALL show one row of the bag panel in the chosen size. Both SHALL follow each choice at once. They SHALL follow the player's item quality colors and colorblind mode, and SHALL NOT react to the mouse.

#### Scenario: Another look
- **WHEN** the player changes Item highlight from Glow to White frame
- **THEN** the matching slots in the preview get a white frame instead of their glow, and the other two stay dark

#### Scenario: Signs in the preview
- **WHEN** the player switches Item signs off and on again
- **THEN** the six slots lose their signs and get them back at once, and the look stays

#### Scenario: Another size
- **WHEN** the player chooses Gigantic
- **THEN** the row in the preview is at 200%, fits into its box, and nothing else on the page moves

### Requirement: Defaults
Defaults on the page SHALL set Open with the bags, Item signs, Item highlight and Text Size back for all characters, and switch both trackers on for this one. It SHALL first ask "Reset the settings on this page?" in the game's own box, each time. Filter, places of windows, sessions, both histories and what is noted about left over items SHALL stay. "All Settings" of the game's options SHALL do the same without a question of ours. There SHALL never be more than one question of the page at a time, and it SHALL close with the page, without changing anything.

#### Scenario: Confirmed
- **WHEN** the player has chosen Off and Gigantic, has switched Item signs off, has switched the gold tracker off with its window open and a session paused, and confirms Defaults
- **THEN** the items have their signs, the highlight is Glow, our text has the size of the game's, and the gold tracker is open again with its session still paused

#### Scenario: All Settings
- **WHEN** the player clicks Defaults on a page of the game and chooses All Settings there
- **THEN** our settings are back to the defaults too, without a second question

#### Scenario: Leaving the page
- **WHEN** a question of the page is open and the player closes the options or chooses another page
- **THEN** the question closes and nothing changes

#### Scenario: Both buttons
- **WHEN** the question of Reset Position is open and the player clicks Defaults
- **THEN** only the question of Defaults is open

#### Scenario: A fight starts
- **WHEN** a question of the page is open and a fight starts
- **THEN** it stays open, and both its buttons work

## ADDED Requirements

### Requirement: The switch for the signs
Between Open with the bags and Item highlight the page SHALL have the switch "Item signs". Pointing at it SHALL say "Shows in your bags what each item is. The ring has the color of its quality." and list each sign with its picture and a word, in the client's language where the client has the word. The heading above SHALL be "Bags and Bag Panel". Everything on the page SHALL still be in sight without scrolling.

#### Scenario: What a sign means
- **WHEN** the player points at "Item signs"
- **THEN** a tooltip lists eleven pictures with a word for each, among them the check with "Quest items left over"

#### Scenario: Switching beside open bags
- **WHEN** the page and the bags are open and the player clicks the box or its label
- **THEN** the signs in the preview and in the bags go or come at once, with the sound of the other boxes

## MODIFIED Requirements

### Requirement: The page Gathering
Below the page Baggregate the game's options SHALL have a third page, "Gathering", made like the other two. It SHALL have a preview that says what the beam, its rays, and rings and dots on the radar mean, the switches "Herbs and ore nearby" and "Radar", and below the first of them "Beam color", six squares, and the switch "Arrow to the beam". All three switches SHALL be off until the player turns them on. Switches and color SHALL count at once and for all characters of the account. While "Herbs and ore nearby" is off or gray, color and arrow SHALL be gray and SHALL keep what was chosen. Pointing at a switch SHALL say what it does and what it takes from the player meanwhile: for the first one that a healing spell without a target can land on a player nearby, and for "Radar" that the minimap, its coordinates and the eye of the group finder are not in their corner, when the radar closes, how a school of fish is remembered, how to turn it on by key and command, and that places of GatherMate2 get smaller rings. For the arrow it SHALL say when it comes and goes, and for the color what takes it and that a dark one is made lighter. Pointing at a square SHALL name its color.

#### Scenario: After the update
- **WHEN** the player installs this version and changes nothing
- **THEN** all three switches are off, the color is gold, no beam and no radar comes, and no setting of the game has changed

#### Scenario: Turning one on
- **WHEN** the player turns "Herbs and ore nearby" on beside a herb
- **THEN** the beam comes without `/reload`

#### Scenario: An earlier version in between
- **WHEN** the player turns both on, installs an earlier version and then this one again
- **THEN** both are on, and all places are there

#### Scenario: The first switch is off
- **WHEN** "Herbs and ore nearby" is off, and "Violet" and "Arrow to the beam" were chosen before
- **THEN** both rows are gray and cannot be clicked, and both choices count again once the first switch is on

#### Scenario: Update from the version before
- **WHEN** the player had both switches on in the version before
- **THEN** both are still on, the beam is gold, and there is no arrow

### Requirement: Notes beside the switches
Without a profession that fits, a switch SHALL be gray, keep its tick, and a note SHALL name what it needs: Herbalism or Mining for the first, and Fishing too for the second. With the game's interface for gamepads both SHALL say, on or off, that they don't work with it. Otherwise the first one SHALL say that the game's Interact Key is on too, but only while it is, or that the switch is off because the Interact Key was turned off. After an error of the addon the second one SHALL say, on or off and before the note about gamepads, that the radar has stopped, and that `/reload` helps. While it is on, it SHALL say that another addon does not let go of the minimap, and that `/reload` helps, or else that another addon is using it, or else that it waits for Find Herbs, Find Minerals or Find Fish. Otherwise it SHALL say how many places are remembered, also while it is off. If GatherMate2 runs, it SHALL go on with how many places that has in this zone, for herbs, ore and fish together, or that it can't be read. After an error of the addon in the arrow, its switch SHALL say that it has stopped, and that `/reload` helps. The first note that applies SHALL count.

#### Scenario: First day
- **WHEN** nothing has been gathered yet
- **THEN** the note beside "Radar" says "No places yet. They come when you gather."

#### Scenario: Places grow
- **WHEN** the page is open, the radar is off, and the player gathers at a new spot
- **THEN** the number beside "Radar" grows

#### Scenario: A single place
- **WHEN** exactly one place is remembered
- **THEN** the note beside "Radar" says "1 place remembered."

#### Scenario: Another addon and nothing tracked
- **WHEN** "Radar" is on, another addon uses the minimap, and nothing is tracked
- **THEN** the note is that about the other addon

#### Scenario: Only Fishing
- **WHEN** the character has Fishing, but neither Herbalism nor Mining
- **THEN** the first switch is gray, and "Radar" can be used

#### Scenario: Learning a profession
- **WHEN** the page is open, and the character learns Mining
- **THEN** both switches can be used

#### Scenario: Interface for gamepads
- **WHEN** the player uses the game's interface for gamepads, with a character that has Herbalism
- **THEN** both notes say that it doesn't work with that interface, whether the switches are on or off

#### Scenario: After an error
- **WHEN** the radar has stopped after an error of the addon
- **THEN** the note beside "Radar" says so, and that `/reload` helps, also after the player has turned the switch off

#### Scenario: Own places and GatherMate2
- **WHEN** 41 places are remembered, and GatherMate2 has 96 in this zone
- **THEN** the note says "41 places remembered. GatherMate2 has 96 in this zone."

#### Scenario: Only GatherMate2
- **WHEN** nothing has been gathered yet, and GatherMate2 has none in this zone
- **THEN** the note says "No places of your own yet. GatherMate2 has none in this zone."

#### Scenario: GatherMate2 and nothing tracked
- **WHEN** "Radar" is on, GatherMate2 runs, and nothing is tracked
- **THEN** the note is that about Find Herbs, Find Minerals and Find Fish alone

### Requirement: Defaults of the page Gathering
Defaults SHALL ask first and then turn beam, arrow and radar off, with everything that they borrowed given back. The beam SHALL be gold again, and the player's own color SHALL be forgotten. The places and the key SHALL be kept.

#### Scenario: Defaults
- **WHEN** both switches are on with 41 places and the radar open, and the player clicks Defaults and confirms
- **THEN** both are off, the minimap is in its corner, and the note still says that 41 places are remembered

#### Scenario: Defaults of all pages
- **WHEN** the player resets all settings of the game's options
- **THEN** beam, arrow and radar are off too, the color is gold, and the places are kept

#### Scenario: Own color
- **WHEN** the player has a color of their own and confirms Defaults
- **THEN** "Gold" is chosen, and the last square has a white plus as at first

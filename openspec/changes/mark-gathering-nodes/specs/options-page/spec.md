## ADDED Requirements

### Requirement: The page Gathering
Below the page Baggregate the game's options SHALL have a third page, "Gathering", made like the other two. It SHALL have a preview that says what the beam, its rays, and rings and dots on the radar mean, and the switches "Herbs and ore nearby" and "Radar". Both SHALL be off until the player turns them on, SHALL count at once, and SHALL count for all characters of the account. Pointing at a switch SHALL say what it does and what it takes from the player meanwhile: for the first one that a healing spell without a target can land on a player nearby, and for the second one that the minimap is not in its corner, when the radar closes, how a school of fish is remembered, and how to turn it on by key and command.

#### Scenario: After the update
- **WHEN** the player installs this version and changes nothing
- **THEN** both switches are off, no beam and no radar comes, and no setting of the game has changed

#### Scenario: Turning one on
- **WHEN** the player turns "Herbs and ore nearby" on beside a herb
- **THEN** the beam comes without `/reload`

#### Scenario: An earlier version in between
- **WHEN** the player turns both on, installs an earlier version and then this one again
- **THEN** both are on, and all places are there

### Requirement: Notes beside the switches
Without a profession that fits, a switch SHALL be gray, keep its tick, and a note SHALL name what it needs: Herbalism or Mining for the first, and Fishing too for the second. Otherwise the first one SHALL say that the game's Interact Key is on too, but only while it is, or that the switch is off because the Interact Key was turned off. The second one SHALL say while it is on that another addon is using the minimap, or else that it waits for Find Herbs, Find Minerals or Find Fish. Otherwise it SHALL say how many places are remembered, also while it is off. The first note that applies SHALL count.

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
- **WHEN** the first switch is on, and the player uses the game's interface for gamepads
- **THEN** the note does not say that the Interact Key is on too

### Requirement: Defaults of the page Gathering
Defaults SHALL ask first and then turn the beam and the radar off, with everything that they borrowed given back. The places and the key SHALL be kept.

#### Scenario: Defaults
- **WHEN** both switches are on with 41 places and the radar open, and the player clicks Defaults and confirms
- **THEN** both are off, the minimap is in its corner, and the note still says that 41 places are remembered

#### Scenario: Defaults of all pages
- **WHEN** the player resets all settings of the game's options
- **THEN** beam and radar are off too, and the places are kept

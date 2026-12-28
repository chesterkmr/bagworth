## ADDED Requirements

### Requirement: The page Gathering
Below the page Baggregate the game's options SHALL have a third page, "Gathering", made like the other two. It SHALL have a preview with both beams and what each means, with one line that says that rays mean a possible rare find, and the switches "Herbs and ore nearby" and "Places further away". Both SHALL be off until the player turns them on, SHALL count at once, and SHALL count for all characters of the account. Pointing at a switch SHALL say what it does, what it borrows from the game, for the first one that a healing spell without a target can land on a player nearby, and for the second one that a place with a possible rare find may go before the nearest, and that a pool is remembered only if the player points at it before fishing.

#### Scenario: After the update
- **WHEN** the player installs this version and changes nothing
- **THEN** both switches are off, no beam comes, and no setting of the game has changed

#### Scenario: Turning one on
- **WHEN** the player turns "Herbs and ore nearby" on beside a herb
- **THEN** the beam comes without `/reload`

#### Scenario: An earlier version in between
- **WHEN** the player turns both on, installs an earlier version and then this one again
- **THEN** both are on, and all places are there

### Requirement: Notes beside the switches for the beams
Without a profession that fits, a switch SHALL be gray, keep its tick, and a note SHALL name what it needs: Herbalism or Mining for the first, and Fishing too for the second. Otherwise the first one SHALL say that the game's Interact Key is on too, or that the switch is off because the Interact Key was turned off. The second one SHALL say while it is on, in this order: that the game gives no position, and that `/reload` tries again; that it waits for the player's map pin; that another addon keeps the marker. Otherwise it SHALL say how many places are remembered, also while it is off. The first note that applies SHALL count.

#### Scenario: First day
- **WHEN** nothing has been gathered yet
- **THEN** the note says "No places yet. They come when you gather."

#### Scenario: Places grow
- **WHEN** the page is open, and the player gathers at a new spot
- **THEN** the number beside the second switch grows

#### Scenario: No position
- **WHEN** the second switch is on, and the game has given no position for the marker
- **THEN** the note says "The game gives no position. Type /reload to try again."

#### Scenario: No position and an own pin
- **WHEN** the game has given no position, and the player then sets a map pin
- **THEN** the note is still that about the position

#### Scenario: No position and switched off
- **WHEN** the game has given no position, and the player turns the second switch off
- **THEN** the note says how many places are remembered

#### Scenario: Only Fishing
- **WHEN** the character has Fishing, but neither Herbalism nor Mining
- **THEN** the first switch is gray, and the second one can be used

#### Scenario: Learning a profession
- **WHEN** the page is open, and the character learns Mining
- **THEN** both switches can be used

### Requirement: Defaults of the page Gathering
Defaults SHALL ask first and then turn both beams off, with everything that they borrowed given back. The places SHALL be kept.

#### Scenario: Defaults
- **WHEN** both switches are on with 41 places, and the player clicks Defaults and confirms
- **THEN** both are off, and the note still says that 41 places are remembered

#### Scenario: Defaults of all pages
- **WHEN** the player resets all settings of the game's options
- **THEN** both beams are off too, and the places are kept

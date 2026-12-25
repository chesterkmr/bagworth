## MODIFIED Requirements

### Requirement: Opens and closes with the bags
The panel SHALL appear when the player opens any of their bags in the game's own bag windows and disappear when the last one is closed. This SHALL work with combined and with separate bags. While "Open with the bags" is switched off on the options page, the panel SHALL NOT appear with the bags, and SHALL still disappear with the last one. Where another requirement says that the panel appears with the bags, that holds while it is switched on.

#### Scenario: Combined bags
- **WHEN** the player uses combined bags and opens them
- **THEN** the panel appears, and it disappears when the bags are closed

#### Scenario: Separate bags
- **WHEN** the player uses separate bags, has 3 of them open and closes 2
- **THEN** the panel stays until the third is closed

#### Scenario: Escape
- **WHEN** the panel is shown beside open bags and the player presses Escape
- **THEN** the bags and the panel close together

#### Scenario: Only the keyring
- **WHEN** the player opens only the keyring
- **THEN** the panel does not appear

#### Scenario: In combat
- **WHEN** the player opens and closes the bags during combat
- **THEN** the panel appears and disappears as usual, with no error and no blocked action

#### Scenario: Switched off
- **WHEN** "Open with the bags" is switched off and the player opens the bags
- **THEN** the panel does not appear
- **AND** `/baggregate` opens it beside the bags, and it disappears when the last bag is closed

#### Scenario: Switched off, and the panel is open already
- **WHEN** "Open with the bags" is switched off, the player has opened the panel by command, and then opens the bags
- **THEN** the panel stays open, stands beside the bags, and disappears when the last bag is closed

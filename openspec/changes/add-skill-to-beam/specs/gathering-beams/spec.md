## MODIFIED Requirements

### Requirement: Full beam on the herb or vein right by the player
With "Herbs and ore nearby" on, a full beam SHALL stand on the herb or ore vein that the game's Interact Key would use, up to about 15 yards away. It SHALL rise from the foot of the plant or vein, with one round sign that says herb or ore, and the name above that sign. Below the name the skill can stand (`beam-skill`). For a node that is too hard the light SHALL be gray and the sign SHALL have a lock. It SHALL come in every language of the game and also for a kind that the player has never gathered. Only a herb or vein that a later version of the game adds MAY have none until one was gathered. It SHALL come only for what the character's professions gather: herbs with Herbalism, ore with Mining. Nothing of ours SHALL stand on any other object. The beam SHALL NOT take a click: everything behind it can be clicked as without it.

#### Scenario: First herb of its kind
- **WHEN** a character with Herbalism walks up to a Mageroyal for the first time
- **THEN** the full beam stands on it with the name "Mageroyal"

#### Scenario: Two herbs side by side
- **WHEN** a Peacebloom and a Silverleaf stand within 15 yards
- **THEN** only the one that the Interact Key would use has a beam, and the beam moves over when that changes

#### Scenario: Another object
- **WHEN** the Interact Key would use a mailbox, a chest or a cactus
- **THEN** no full beam is there, even if a herb stands beside it

#### Scenario: Profession missing
- **WHEN** a character with Mining but without Herbalism walks up to a herb
- **THEN** no full beam comes

#### Scenario: Right-click through the beam
- **WHEN** the player right-clicks the herb where the beam covers it
- **THEN** the character gathers it as without the beam

#### Scenario: Copper Vein, never mined
- **WHEN** a character with Mining that has never gathered anything walks up to a Copper Vein
- **THEN** the full beam stands on it from its foot upward, with one sign with a pick and the name "Copper Vein" above it

#### Scenario: A herb that a later version of the game adds
- **WHEN** the addon does not know a new herb, and the player has gathered one before
- **THEN** the full beam comes all the same
- **AND** if the player has never gathered it, no beam and no error comes

## ADDED Requirements

### Requirement: The beam does not depend on its additions
Skill line, color, arrow, sign at the edge and the places of other addons SHALL never keep a beam from coming, staying and going as it does without them. If one of them fails, only that one SHALL be missing, until the next login or `/reload` at the latest.

#### Scenario: The arrow fails
- **WHEN** something in the arrow fails while a beam is there
- **THEN** the beam stays with name, skill and color, the next beam comes as usual, and no arrow comes any more

#### Scenario: The game answers nothing new
- **WHEN** the game tells neither the skill of the character nor whether a node is behind the camera
- **THEN** the beam comes with sign and name, in the chosen color

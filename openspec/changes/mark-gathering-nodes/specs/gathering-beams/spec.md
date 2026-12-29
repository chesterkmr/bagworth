## Purpose

Lets players find the herb or ore vein right by them: a light beam stands on the plant or vein that the game's Interact Key would use.

## ADDED Requirements

### Requirement: Full beam on the herb or vein right by the player
With "Herbs and ore nearby" on, a full beam SHALL stand on the herb or ore vein that the game's Interact Key would use, up to about 15 yards away. It SHALL rise from the foot of the plant or vein, with one round sign that says herb or ore, and the name above that sign. It SHALL come in every language of the game and also for a kind that the player has never gathered. Only a herb or vein that a later version of the game adds MAY have none until one was gathered. It SHALL come only for what the character's professions gather: herbs with Herbalism, ore with Mining. Nothing of ours SHALL stand on any other object. The beam SHALL NOT take a click: everything behind it can be clicked as without it.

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

### Requirement: Moments without a beam
No beam SHALL be there in a fight, while the character is dead, on a flight from its very start on, and in a dungeon, a raid or a battleground. With the game's interface for gamepads there SHALL be none either, whatever the game picks there by itself. After a fight the beam SHALL be back without a click.

#### Scenario: Fight
- **WHEN** a fight starts while a beam is there
- **THEN** it goes at once, the settings of the game stay as they are, and it comes back after the fight

#### Scenario: Into a dungeon
- **WHEN** the player enters a dungeon with the switch on
- **THEN** no beam comes there

#### Scenario: Flying off beside a herb
- **WHEN** the character stands beside a herb with the beam on it, talks to a flight master and flies off
- **THEN** the beam goes at once and does not come during the flight

#### Scenario: Interface for gamepads
- **WHEN** the switch is on, the player uses the game's interface for gamepads, and the game picks a herb there by itself
- **THEN** no beam comes

### Requirement: The Interact Key is borrowed and given back
While "Herbs and ore nearby" is on, and a character with Herbalism or Mining is played, the game's Interact Key SHALL be on and reach further and to all sides. The player's own values SHALL come back when the switch is turned off, at a logout and at `/reload`. Nothing of this SHALL be changed in a fight. With the game's interface for gamepads nothing SHALL be borrowed, and what is still borrowed when the player changes to it SHALL go back at the latest at the next logout or login without it. If the player turns the Interact Key off in the game's options, that SHALL count: the switch goes off, and the other settings go back. What the player changes while the addon is disabled SHALL count too.

#### Scenario: Turning it off
- **WHEN** the Interact Key was off before, and the player turns the switch on and off again
- **THEN** it is off again

#### Scenario: It was on before
- **WHEN** the player has used the Interact Key all along and turns the switch on and off again
- **THEN** it is still on

#### Scenario: Click in a fight
- **WHEN** the player clicks the switch during a fight
- **THEN** no blocked action comes, and the settings follow after the fight

#### Scenario: Turned off in the game's options
- **WHEN** the switch is on, and the player turns the Interact Key off in the game's options
- **THEN** the full beam goes, the switch is off, and the note beside it says why

#### Scenario: Turned on while the addon is disabled
- **WHEN** the switch is on, the player disables the addon, turns the Interact Key on in the game's options, enables the addon again and turns the switch off
- **THEN** the Interact Key is still on

#### Scenario: After a crash
- **WHEN** the game crashes while the switch is on, and the player logs in again and turns the switch off
- **THEN** the settings are as the player had them before, if the switch was on at an earlier logout, and otherwise the game's defaults

#### Scenario: Logout in a fight
- **WHEN** the player is disconnected in a fight, logs in again and turns the switch off
- **THEN** the settings are as the player had them before

#### Scenario: Another character
- **WHEN** the switch is on, and the player logs in with a character without Herbalism and Mining
- **THEN** the Interact Key is as the player had it

#### Scenario: Turned off with the interface for gamepads
- **WHEN** the switch is on, the player changes to the interface for gamepads, turns the switch off there, and later logs in without that interface
- **THEN** a few seconds after that login the settings are as the player had them before

### Requirement: Nodes with a rare find stand out
A Black Lotus, a Rich Thorium Vein, an Ooze Covered Rich Thorium Vein and a Heavy Thorium Vein SHALL have rays in the full beam, a star of light around the sign, so that they can be told from other herbs and veins without color. Column, sign and name SHALL be as without them. Nothing SHALL promise that the find is there: no word and no sound comes with the rays. No addon with prices SHALL be needed for them. If the game does not tell which node it is, there SHALL be no beam.

#### Scenario: Rich vein right by the player
- **WHEN** the game picks a Rich Thorium Vein
- **THEN** the full beam stands on it, with rays around the sign

#### Scenario: Small vein
- **WHEN** the game picks a Small Thorium Vein
- **THEN** the full beam stands on it without rays

#### Scenario: Black Lotus beside another herb
- **WHEN** a Black Lotus stands beside a Dreamfoil, and the Interact Key would use the Dreamfoil
- **THEN** the beam stands on the Dreamfoil without rays

#### Scenario: The game hides which node it is
- **WHEN** the game picks a Black Lotus and hides which object it is
- **THEN** no beam and no error comes

#### Scenario: From a rare node to an ordinary one
- **WHEN** the beam goes from a Black Lotus to a Dreamfoil
- **THEN** nothing of the rays is left

### Requirement: The rays open once
When a beam with rays comes, the rays SHALL open once, within 0.3 seconds, and then stand still. This SHALL happen at most once a minute. Otherwise, and when a beam only comes back after a fight, the rays SHALL be there at once.

#### Scenario: First rare node
- **WHEN** the full beam comes on a Black Lotus, and no rays have opened in the last minute
- **THEN** the rays open once and then stand still

#### Scenario: Second one within a minute
- **WHEN** a second rare node gets its beam 30 seconds later
- **THEN** its rays are there at once

#### Scenario: The Interact Key changes its mind
- **WHEN** the Interact Key goes from a Black Lotus to a herb beside it and back, several times within a minute
- **THEN** the rays come and go with the beam and open only the first time

#### Scenario: After a fight
- **WHEN** no rays have opened for ten minutes, and a fight ends beside a Black Lotus
- **THEN** the rays are there at once, together with the beam

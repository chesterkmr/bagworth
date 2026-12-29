## Purpose

Helps the player to find a herb or vein whose beam has come but is not in sight.

## ADDED Requirements

### Requirement: The arrow to the beam
With "Arrow to the beam" on, an arrow SHALL come beside the character together with a beam, if it has something to say. If exactly one place is known where this herb or vein was gathered, within 20 yards and at least 8 yards away, the arrow SHALL point toward it, also while the beam is in sight. Otherwise, if the node is behind the camera, it SHALL point straight down with "Behind you" below it. Places within 10 yards of each other SHALL count as one, and the player's own SHALL count before others. The arrow SHALL have the color of the beam, SHALL make no sound and SHALL take no click. With the switch off nothing of this SHALL be there.

#### Scenario: Known place
- **WHEN** a beam comes on a Copper Vein, and the player has mined one there before, 13 yards away
- **THEN** the arrow points toward that place, and turns when the character turns

#### Scenario: Two places
- **WHEN** two places with Copper Veins are known within 20 yards, 14 yards apart
- **THEN** no arrow points toward either

#### Scenario: Behind the camera
- **WHEN** a beam comes on a herb behind the camera, and no place is known there
- **THEN** the arrow points down, with "Behind you" below it

#### Scenario: Known place behind the camera
- **WHEN** one place is known 12 yards away, and the node is behind the camera
- **THEN** the arrow points toward the place, and "Behind you" is not there

#### Scenario: Nothing to say
- **WHEN** a beam comes in sight, and no place is known there
- **THEN** no arrow comes

#### Scenario: The game does not tell
- **WHEN** the game does not tell where the character is, or whether the node is behind the camera
- **THEN** the arrow that needs this is missing, the beam stays, and no error comes

### Requirement: The arrow goes by itself
The arrow SHALL go after ten seconds, when the player begins to gather, when the beam goes, and in a fight. The one toward a place SHALL also go nearer than 8 yards. When the node gets behind the camera, it SHALL come again for ten seconds, but not once the player has begun to gather this node. It SHALL never come for a node that is too hard.

#### Scenario: Ten seconds
- **WHEN** the arrow has been there for ten seconds
- **THEN** it goes, and the beam stays

#### Scenario: Turning away again
- **WHEN** the arrow has gone after ten seconds, and the player turns the camera so that the node gets behind it
- **THEN** the arrow comes again for ten seconds

#### Scenario: Close, but behind
- **WHEN** the character comes nearer than 8 yards to the known place within the ten seconds, and the node is behind the camera
- **THEN** the arrow toward the place goes, and "Behind you" is there until the ten seconds are over

#### Scenario: Gathering
- **WHEN** the player begins to gather the node and turns the camera away from it
- **THEN** the arrow goes and does not come again

#### Scenario: Too hard
- **WHEN** the beam is gray, and the node is behind the camera
- **THEN** no arrow and no sign at the edge is there

### Requirement: The sign at the edge of the screen
With "Arrow to the beam" on, the sign of a beam whose node is beside the screen SHALL stay at the edge of the screen, on the side where the node is, without the name. It SHALL be there as long as the beam, and not while the node is behind the camera. If the game does not hold it there, the beam SHALL still be as without this switch.

#### Scenario: Turning to the side
- **WHEN** the camera turns until the node has left the screen on the right
- **THEN** its sign stays at the right edge, and goes back to its place when the node is in sight again

#### Scenario: Further around
- **WHEN** the camera turns on until the node is behind it
- **THEN** the sign at the edge is gone

#### Scenario: On the screen
- **WHEN** the node is in sight
- **THEN** the player sees one sign and not two

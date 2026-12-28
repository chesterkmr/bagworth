## Purpose

Lets players find herbs, ore veins and fishing pools more easily: a full beam stands on the plant or vein right by them, and a hollow one over the nearest place where they gathered before.

## ADDED Requirements

### Requirement: Full beam on the herb or vein right by the player
With "Herbs and ore nearby" on, a full beam SHALL stand on the herb or ore vein that the game's Interact Key would use, up to about 15 yards away, at the height of the plant, with its name. It SHALL come in every language of the game and also for a kind that the player has never gathered. It SHALL come only for what the character's professions gather: herbs with Herbalism, ore with Mining. Nothing of ours SHALL stand on any other object. The beam SHALL NOT take a click: everything behind it can be clicked as without it.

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

#### Scenario: The game does not tell the kind
- **WHEN** the game does not tell what kind of object it is, and the player has gathered this kind before
- **THEN** the full beam comes all the same
- **AND** if the player has never gathered it, no beam and no error comes

### Requirement: Hollow beam over the nearest known place
With "Places further away" on, a hollow beam SHALL hang over a remembered place up to 200 yards away, with the name, a question mark and the distance in steps of 5 from 20 yards on. It SHALL lead only to kinds that the character's professions gather. It SHALL stay with its place until that is gathered, found empty or more than 200 yards away, and then go on to the next one. A gathered place, and one that was found empty, SHALL be left out for 10 minutes, together with every other place within 10 yards.

#### Scenario: Next place
- **WHEN** the player gathers a remembered herb, and the next place is 80 yards away
- **THEN** the hollow beam leads there

#### Scenario: Another place gets nearer
- **WHEN** the hollow beam leads to a place 90 yards away, and the player passes another one at 30 yards
- **THEN** the beam stays with the first one

#### Scenario: No place yet
- **WHEN** nothing has been gathered yet
- **THEN** no hollow beam comes, and map pin and tracked quest stay untouched

#### Scenario: Looks empty
- **WHEN** both switches are on, and the player stands within 15 yards of the place for 1.5 seconds without the game picking anything
- **THEN** "Looks empty" stands there for 3 seconds, and then the beam leads to the next place

#### Scenario: Something else is picked at the place
- **WHEN** the player stands at the place, and the Interact Key would use a mailbox or a person
- **THEN** the place does not count as empty for that time

#### Scenario: Only the second switch is on
- **WHEN** "Herbs and ore nearby" is off, and the player comes within 10 yards of the place
- **THEN** the hollow beam goes without a word and leads to the next place

#### Scenario: Place out of view
- **WHEN** the place is behind the player
- **THEN** only a sign with an arrow stands on an oval around the middle of the screen, without a beam and without a text, and points to it

### Requirement: One beam at a time
Only one beam SHALL be there at a time, and the full one SHALL come first.

#### Scenario: Handing over
- **WHEN** the hollow beam leads to a place, and the game picks any herb or vein within 15 yards
- **THEN** the hollow beam goes at once, and the full one stands on what the game has picked

#### Scenario: Herb beside the water
- **WHEN** the player has a fishing pole in hand, the hollow beam leads to a pool, and the game picks a herb
- **THEN** the full beam stands on the herb, and the hollow one is gone for that time

### Requirement: Fishing pools
A hollow beam SHALL lead to fishing pools only while a fishing pole is in hand, and then only to pools. It SHALL go at 20 yards, and a pool SHALL never have a full beam.

#### Scenario: Pole in hand
- **WHEN** the player puts a fishing pole in hand, with a herb remembered 50 yards away and a pool 120 yards away
- **THEN** the hollow beam leads to the pool

#### Scenario: Pole put away
- **WHEN** the player takes the weapon again
- **THEN** the hollow beam leads to herbs and ore again

#### Scenario: At the pool
- **WHEN** the player comes within 20 yards of the place
- **THEN** the hollow beam goes, and "Looks empty" does not come

### Requirement: Moments without a beam
No beam SHALL be there in a fight, while the character is dead or on a flight, and in a dungeon, a raid or a battleground. In a town or an inn no hollow beam SHALL be there, while the full one can be. After a fight the beam SHALL be back without a click.

#### Scenario: Fight
- **WHEN** a fight starts while a beam is there
- **THEN** it goes at once, map pin, tracked quest and game settings stay as they are, and it comes back after the fight

#### Scenario: Into town
- **WHEN** the hollow beam leads somewhere, and the player walks into a town
- **THEN** it goes, and map pin and tracked quest are as before

#### Scenario: Attacked in town
- **WHEN** a fight starts in a town while the full beam is there
- **THEN** the full beam goes, and after the fight only the full one can come back

### Requirement: The Interact Key is borrowed and given back
While "Herbs and ore nearby" is on, and a character with Herbalism or Mining is played, the game's Interact Key SHALL be on and reach further and to all sides. The player's own values SHALL come back when the switch is turned off, at a logout and at `/reload`. Nothing of this SHALL be changed in a fight. If the player turns the Interact Key off in the game's options, that SHALL count: the switch goes off, and the other settings go back.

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

#### Scenario: After a crash
- **WHEN** the game crashes while the switch is on, and the player logs in again and turns the switch off
- **THEN** the settings are as the player had them before, if the switch was on at an earlier logout, and otherwise the game's defaults

#### Scenario: Logout in a fight
- **WHEN** the player is disconnected in a fight, logs in again and turns the switch off
- **THEN** the settings are as the player had them before

#### Scenario: Another character
- **WHEN** the switch is on, and the player logs in with a character without Herbalism and Mining
- **THEN** the Interact Key is as the player had it

### Requirement: Map pin and tracked quest are borrowed and given back
While the hollow beam leads somewhere, it uses the game's map pin and the marker of the tracked quest. A pin of the player SHALL never be replaced or removed: until it is gone, no hollow beam comes. The quest that was tracked SHALL be tracked again, and our pin SHALL be gone, when there has been nothing to lead to for 10 seconds, in a town, when the switch is turned off, at a logout and at `/reload`. A pin of ours that a crash has left SHALL be removed at the next login.

#### Scenario: Quest comes back
- **WHEN** a quest is tracked, the hollow beam leads somewhere, and the player turns the switch off
- **THEN** the same quest is tracked again, and the map has no pin

#### Scenario: Quest handed in meanwhile
- **WHEN** the quest is handed in while the hollow beam leads somewhere
- **THEN** afterwards no quest is tracked, and no error comes

#### Scenario: Own pin
- **WHEN** the player sets a map pin while the hollow beam leads somewhere
- **THEN** the beam goes, the quest is tracked again, and the pin stays until the player removes it

#### Scenario: Another addon wants the marker
- **WHEN** another addon takes the marker twice within 10 seconds
- **THEN** the hollow beam goes, the other one keeps the marker, and the page says that the beam is waiting

#### Scenario: Own pin and another addon
- **WHEN** the player has set a pin, and another addon keeps taking the marker
- **THEN** the hollow beam waits for both, and the page names the pin

### Requirement: No position from the game
If the game gives no position for the marker, no hollow beam, no error and no pin SHALL stay, and the page SHALL say so. The full beam SHALL work as before.

#### Scenario: The game gives nothing
- **WHEN** the switch is on, a place is 100 yards away, and the game gives no position for 10 seconds
- **THEN** map pin and quest are as before, nothing is drawn, and nothing is tried again until the next login or `/reload`

### Requirement: Nodes with a rare find stand out
A Black Lotus, a Rich Thorium Vein, an Ooze Covered Rich Thorium Vein and a Heavy Thorium Vein SHALL have rays in both beams, a star of light around the picture of its kind, so that it can be told from other herbs and veins without color. Column, ring, name and question mark SHALL be as without them. Nothing SHALL promise that the find is there: no word and no sound comes with the rays. No addon with prices SHALL be needed for them. A pool SHALL never have rays, and "Looks empty" none either. If the game does not tell which node it is, it SHALL look like any other.

#### Scenario: Rich vein right by the player
- **WHEN** the game picks a Rich Thorium Vein
- **THEN** the full beam stands on it, with rays around the game's icon

#### Scenario: Small vein
- **WHEN** the game picks a Small Thorium Vein
- **THEN** the full beam stands on it without rays

#### Scenario: Black Lotus beside another herb
- **WHEN** a Black Lotus stands beside a Dreamfoil, and the Interact Key would use the Dreamfoil
- **THEN** the beam stands on the Dreamfoil without rays

#### Scenario: From far
- **WHEN** the hollow beam leads to a place where the player has mined a Rich Thorium Vein
- **THEN** its sign has rays, and the name still ends with a question mark

#### Scenario: Rare one behind the player
- **WHEN** such a place is out of view
- **THEN** the sign at the edge of the screen has rays too, with room for the arrow

#### Scenario: Rare one looks empty
- **WHEN** the player stands at the place of a Black Lotus, and the game picks nothing
- **THEN** "Looks empty" stands there without rays

#### Scenario: The game hides which node it is
- **WHEN** the game picks a Black Lotus and hides which object it is
- **THEN** the full beam stands on it without rays, and no error comes

#### Scenario: From a rare node to an ordinary one
- **WHEN** the beam goes from a Black Lotus to a Dreamfoil
- **THEN** nothing of the rays is left

### Requirement: The rays open once
When a beam with rays comes, the rays SHALL open once, within 0.3 seconds, and then stand still. This SHALL happen at most once a minute, for both beams together. Otherwise, and when a beam only comes back after a fight, the rays SHALL be there at once. The sign at the edge of the screen SHALL never have the movement.

#### Scenario: First rare node
- **WHEN** the full beam comes on a Black Lotus, and no rays have opened in the last minute
- **THEN** the rays open once and then stand still

#### Scenario: Second one within a minute
- **WHEN** a second rare node gets its beam 30 seconds later
- **THEN** its rays are there at once

#### Scenario: From far to near
- **WHEN** the rays of a hollow beam have opened, and the player reaches the vein 40 seconds later
- **THEN** the full beam has its rays at once

#### Scenario: The Interact Key changes its mind
- **WHEN** the Interact Key goes from a Black Lotus to a herb beside it and back, several times within a minute
- **THEN** the rays come and go with the beam and open only the first time

#### Scenario: After a fight
- **WHEN** no rays have opened for ten minutes, and a fight ends beside a Black Lotus
- **THEN** the rays are there at once, together with the beam

### Requirement: Which place goes first
When the hollow beam looks for its next place, the nearest SHALL go first. A place with a rare find SHALL go before a nearer ordinary one if it is at most 100 yards away and at most twice as far. For an hour after such a place was found empty it SHALL count as an ordinary one.

#### Scenario: Rare one a little further
- **WHEN** the next places are a Dreamfoil at 50 yards and a Black Lotus at 90 yards
- **THEN** the hollow beam leads to the Black Lotus

#### Scenario: Rare one much further
- **WHEN** the next places are a Dreamfoil at 40 yards and a Black Lotus at 90 yards
- **THEN** the hollow beam leads to the Dreamfoil

#### Scenario: Rare one was empty
- **WHEN** the place of the Black Lotus was found empty 20 minutes ago, and a Dreamfoil is nearer
- **THEN** the hollow beam leads to the Dreamfoil

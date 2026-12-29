## Purpose

Uses what the addon GatherMate2 knows about herbs, ore and schools of fish, if the player has it, without taking anything over.

## ADDED Requirements

### Requirement: GatherMate2 is only asked
While the addon GatherMate2 runs, its places in the zone of the character SHALL help the arrow and the radar, without a switch. None of them SHALL be saved, and none SHALL count as a place of the player. Without GatherMate2 everything SHALL be as if this did not exist. Kinds that the player has hidden in GatherMate2 SHALL be left out. What is new in GatherMate2 SHALL count at the latest a minute later.

#### Scenario: First visit with GatherMate2
- **WHEN** GatherMate2 knows one Copper Vein within 20 yards, the player has never gathered there, and a beam comes on a Copper Vein 13 yards away
- **THEN** the arrow points toward the place that GatherMate2 knows

#### Scenario: Own place beside it
- **WHEN** the player has gathered 4 yards beside a place of GatherMate2
- **THEN** both are one place, and the arrow points toward the own one

#### Scenario: GatherMate2 is switched off
- **WHEN** the player switches GatherMate2 off and logs in again
- **THEN** its places are gone from arrow and radar, and the player's own are all there

#### Scenario: Another zone
- **WHEN** the character walks into another zone
- **THEN** the places of the new zone count, and those of the old one do not

#### Scenario: Another version of a herb
- **WHEN** the beam comes on a Wilted Peacebloom, and GatherMate2 knows a Peacebloom there
- **THEN** the arrow points toward it

### Requirement: GatherMate2 can never break anything
If GatherMate2 raises an error, lacks something or gives odd answers, beam, arrow and radar SHALL go on with the player's own places, and no error SHALL be shown. After five errors it SHALL not be asked again until the next login or `/reload`.

#### Scenario: An error while the radar is open
- **WHEN** GatherMate2 raises an error while the radar is open
- **THEN** the radar stays open with the rings of the player's own places, and the page says that GatherMate2 can't be read

#### Scenario: Half an answer
- **WHEN** GatherMate2 raises an error in the middle of its list
- **THEN** none of its places is used until it can be read again

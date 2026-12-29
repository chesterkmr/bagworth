## MODIFIED Requirements

### Requirement: Rings where the player gathered before
On the radar a ring SHALL lie at each remembered place of what is tracked, from 15 to 180 yards away, below the dots of the game. At most the 40 nearest SHALL have one, and of places within 10 yards of each other only one, that with a rare find first. A dot in a ring means that it is there now, and an empty ring that nothing is there now. A place where one of the four nodes with a rare find was gathered SHALL have rays around its ring. If the player has the addon GatherMate2, its places in the zone SHALL have rings too, smaller and fainter than the own ones: after the own places, the nearest first, as long as there are fewer than 40. Within 10 yards the order SHALL be: a rare find, then an own place, then the nearer one.

#### Scenario: There now
- **WHEN** a herb grows again at a remembered place 80 yards away
- **THEN** its dot shines inside the ring

#### Scenario: Nothing there
- **WHEN** nothing grows at a remembered place 80 yards away
- **THEN** the ring is empty

#### Scenario: New to the player
- **WHEN** a herb grows where the player has never gathered
- **THEN** its dot is there without a ring

#### Scenario: Only what is tracked
- **WHEN** the character tracks minerals, and herbs and veins are remembered around
- **THEN** only the veins have rings

#### Scenario: Another continent
- **WHEN** places are remembered on another continent only
- **THEN** no ring is there

#### Scenario: Place and direction not known
- **WHEN** the game does not tell where the character is or where it looks
- **THEN** the rings go until it tells again, the dots stay, and no error comes

#### Scenario: A place of GatherMate2
- **WHEN** the character tracks herbs, and GatherMate2 knows a herb 60 yards away where the player has never gathered
- **THEN** a smaller, fainter ring lies there, and a dot in it means that something is there now

#### Scenario: Own place and one of GatherMate2
- **WHEN** both know an ordinary herb, 5 yards from each other
- **THEN** only the own place has a ring

#### Scenario: Rare find of GatherMate2 beside an own place
- **WHEN** the player has gathered a Dreamfoil, and GatherMate2 knows a Black Lotus 5 yards beside it
- **THEN** only the Black Lotus has a ring, smaller and with rays

#### Scenario: Many own places
- **WHEN** 45 own places are around, and GatherMate2 knows a Black Lotus 5 yards beside the nearest of them and other herbs further away
- **THEN** 40 rings are there: that of the Black Lotus and 39 of own places

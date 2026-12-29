## Purpose

Remembers where the player has gathered herbs, ore and fish from pools, so that the radar can show these places later.

## ADDED Requirements

### Requirement: Places come from own gathering
Every herb and every ore vein that the player gathers in the open world SHALL be remembered with its kind, its name and the spot where the character stood, for all characters of the account, also while both switches are off. It SHALL work in every language of the game. Gathering SHALL go on to count if the player meanwhile presses another key or clicks another herb, and the game refuses that. Skinned animals, herbs and ore out of corpses, chests and other objects SHALL NOT be remembered, and nothing in dungeons, raids and battlegrounds.

#### Scenario: Switches off
- **WHEN** both switches are off, and the player picks a Peacebloom
- **THEN** the place is remembered

#### Scenario: Another character
- **WHEN** the player gathers with one character and logs in with another one that has the same profession
- **THEN** the radar has a ring there too

#### Scenario: Gathering is interrupted
- **WHEN** the player starts to gather, moves away before it is done and opens a chest nearby
- **THEN** nothing is remembered

#### Scenario: Clicking twice
- **WHEN** the player clicks a herb again while the character is gathering it
- **THEN** the place is remembered

#### Scenario: Another key meanwhile
- **WHEN** the player presses the key of a spell while the character is gathering a herb, and the game refuses the spell
- **THEN** the place is remembered

#### Scenario: Another spell instead
- **WHEN** the player starts to gather, casts another spell instead and opens a chest
- **THEN** nothing is remembered

#### Scenario: Skinning
- **WHEN** the player skins a wolf beside a herb
- **THEN** nothing is remembered

#### Scenario: Gathering in a fight
- **WHEN** the player gathers a herb while in a fight
- **THEN** the place is remembered, unless the game hides its name, and no error comes

### Requirement: Fishing pools are remembered where the player stood
A pool SHALL be remembered when the player has pointed at it with the mouse, with a fishing pole in hand, and catches something there within two minutes and ten yards that is typical of pools. Its place SHALL be where the player stood.

#### Scenario: Pool
- **WHEN** the player points at an Oily Blackmouth School, casts and catches an Oily Blackmouth
- **THEN** the pool is remembered with its name

#### Scenario: Open water
- **WHEN** the player fishes without having pointed at a pool
- **THEN** nothing is remembered

#### Scenario: The bobber
- **WHEN** the player points only at the own bobber
- **THEN** nothing is remembered

### Requirement: One spot is one place
Two of one kind and name within 10 yards SHALL be one place. Gathering there again SHALL NOT make a second one.

#### Scenario: Several hits on one vein
- **WHEN** a vein is mined four times until it is gone
- **THEN** there is one place

#### Scenario: Two herbs close together
- **WHEN** a Peacebloom and a Silverleaf are gathered 5 yards apart
- **THEN** there are two places

#### Scenario: Another language
- **WHEN** the player changes the language of the game and gathers a remembered herb again
- **THEN** there is still one place, with the new name

### Requirement: The list has an end and survives damage
At most 5,000 places SHALL be kept. With one more, the one that was not gathered for the longest time SHALL go. A saved list that is longer SHALL be cut at the login in the same way. A damaged entry SHALL be dropped without touching the others and without an error.

#### Scenario: Full list
- **WHEN** 5,000 places are remembered, and a new one is gathered
- **THEN** 5,000 are remembered, with the new one

#### Scenario: Too long a list
- **WHEN** the saved list holds 6,000 places at a login
- **THEN** the 5,000 that were gathered last are remembered

#### Scenario: Damaged entry
- **WHEN** one entry of the saved list cannot be read
- **THEN** all others are there after the login

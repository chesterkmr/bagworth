## Purpose

Says at the light beam whether the character can gather a herb or vein, and whether it can still give a point of skill.

## ADDED Requirements

### Requirement: The skill at the beam
Below the name at the beam a second line SHALL say the skill of the character and the skill that the node needs, such as "Mining 43, needs 1". The name of the skill SHALL be that of the game in the player's language. The own number SHALL be the skill with its bonus. If the skill that is needed or the own one is not known, there SHALL be no second line, and the beam SHALL be as without it.

#### Scenario: Copper Vein
- **WHEN** a character with Mining 43 walks up to a Copper Vein
- **THEN** below the name stands "Mining 43, needs 1"

#### Scenario: A bonus
- **WHEN** the character has Herbalism 45 and a bonus of 5, and walks up to a Mageroyal, which needs 50
- **THEN** below the name stands "Herbalism 50, needs 50", and the beam has its usual light

#### Scenario: A herb whose skill nobody knows
- **WHEN** the character walks up to a herb for which the addon has no number
- **THEN** only its name stands there, and the beam has its usual light

#### Scenario: The game does not tell the skill
- **WHEN** the game does not tell the skill of the character
- **THEN** only the name stands there, the beam has its usual light, and no error comes

#### Scenario: Large text
- **WHEN** the Text Size is at 200%
- **THEN** both lines are on one dark strip, nothing is cut off, and the strip has grown upward and covers no part of the sign

### Requirement: A node that is too hard
If skill and bonus together are below what the node needs, the line SHALL say "Needs Mining 65, you have 38", the light SHALL be gray, and the sign SHALL have a lock in place of its picture. Rays of a rare find SHALL be there too, in gray. A click on the node SHALL do what the game does without the addon.

#### Scenario: Tin Vein, too early
- **WHEN** a character with Mining 38 walks up to a Tin Vein, which needs 65
- **THEN** the beam is gray, its sign has a lock, and below the name stands "Needs Mining 65, you have 38"

#### Scenario: The missing point comes
- **WHEN** a character with Herbalism 49 stands at a Mageroyal with a gray beam, and the skill rises to 50
- **THEN** line, light and sign change at once, and the light grows once more

#### Scenario: Rich Thorium Vein, too early
- **WHEN** the game picks a Rich Thorium Vein, and the skill is too low
- **THEN** its rays are there in gray

### Requirement: Whether a point is still possible
While the node can give a point of skill, a small arrow up SHALL stand after the line: orange from the needed skill on, yellow from 25 above it, and green from 65 above it for herbs and from 50 above it for ore. From 100 above it on, and while the skill is at its present maximum, there SHALL be none. This SHALL go by the skill without its bonus. If only the bonus makes the node possible, the arrow SHALL be orange.

#### Scenario: Likely
- **WHEN** a character with Mining 43 stands at a Copper Vein, which needs 1
- **THEN** the small arrow is yellow

#### Scenario: At the maximum
- **WHEN** a character with Mining 75 of 75 stands at a Tin Vein, which needs 65
- **THEN** the line says "Mining 75, needs 65" without a small arrow

#### Scenario: Nothing to learn
- **WHEN** a character with Herbalism 150 of 225 stands at a Peacebloom, which needs 1
- **THEN** there is no small arrow

### Requirement: Learning from a refusal
If the game refuses to let the character gather a node whose needed skill the addon does not know, and says the number, the beam on this node SHALL turn gray at once and have the line of a node that is too hard. This SHALL hold for this kind of node until the next login or `/reload`. It SHALL never replace a number that the addon knows.

#### Scenario: Refused
- **WHEN** the beam stands on a herb without a skill line, the player clicks it, and the game says "Requires Herbalism 50" to a character with Herbalism 20
- **THEN** the beam turns gray and says "Needs Herbalism 50, you have 20"

#### Scenario: The plant beside it
- **WHEN** the beam stands on a Peacebloom, and the player clicks a Mageroyal beside it that is refused
- **THEN** the beam on the Peacebloom stays as it is

#### Scenario: Another plant without a number
- **WHEN** the beam stands on a herb without a skill line, and the mouse is on another herb that is refused
- **THEN** the beam stays as it is

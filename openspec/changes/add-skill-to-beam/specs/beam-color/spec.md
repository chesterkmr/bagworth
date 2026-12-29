## Purpose

Lets the player choose the color of the light beam, so that it stands out from the ground they play on.

## ADDED Requirements

### Requirement: The color of the beam
The player SHALL be able to choose between gold, sky blue, green, violet, pink and a color of their own. Gold SHALL count until something else is chosen. The color SHALL count at once, for all characters, for herbs, ore and rare finds alike. The colored light of the beam, the ring of its sign, its rays, the arrow and both samples on the page SHALL have it. White middle, black edges, the name, the skill line and everything on the radar SHALL keep their own colors, and so SHALL the gray of a node that is too hard.

#### Scenario: Another color beside a beam
- **WHEN** a beam is there with the page open, and the player clicks "Sky blue"
- **THEN** beam and preview are sky blue at once

#### Scenario: Nothing chosen
- **WHEN** the player installs this version and changes nothing
- **THEN** the beam has the same gold as before

#### Scenario: Too hard
- **WHEN** "Pink" is chosen, and the node is too hard
- **THEN** the beam is gray, and the next one that can be gathered is pink

#### Scenario: Another character
- **WHEN** the player chooses "Violet" and logs in with another character
- **THEN** its beam is violet too

### Requirement: A color of the player's own
The last square SHALL open the game's own palette. While it is open, each color that is pointed out SHALL count at once. "Okay" SHALL keep it, and Cancel SHALL bring back what was there before. A color that is too dark to be seen SHALL be made lighter, and the square SHALL show the result. One that is close to gray SHALL be allowed, with a note that it is close to the gray of what is too hard. The own color SHALL still be in its square after another one was chosen.

#### Scenario: Cancel
- **WHEN** the beam is green, and the player opens the palette, moves through some colors and cancels
- **THEN** the beam is green, and the last square is as before

#### Scenario: A click beside the palette
- **WHEN** the palette is open with a new color, and the player clicks "Pink"
- **THEN** the beam is pink, and the new color is not kept

#### Scenario: Almost black
- **WHEN** the player picks a very dark blue
- **THEN** beam and square have a lighter blue

#### Scenario: Close to gray
- **WHEN** the player picks a pale gray blue and keeps it
- **THEN** the note "Close to the gray of what is too hard." stands beside the squares

#### Scenario: The palette does not open
- **WHEN** the game does not open its palette
- **THEN** no error comes, the color stays, and the other five squares work

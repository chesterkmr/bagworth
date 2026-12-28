## MODIFIED Requirements

### Requirement: Hints at the buttons
Pointing at the X of a tracker SHALL say how to open the window again: "Reopen this window with the gear on the price row." While a session runs it SHALL first say "Your session keeps running.", and while one is paused or stopped at the highest level "Your session is kept." Pointing at the arrow SHALL say Minimize or Maximize in the words of the game, and pointing at the button in the small form Start, Pause or Resume, the same word as on the button of the large form. Only where a click would first save the paused session, as `dungeon-sessions` describes, it SHALL say in place of the word "Start saves this session first."

#### Scenario: Running session
- **WHEN** a gold session runs and the player points at the X, in either form
- **THEN** it says "Your session keeps running." and "Reopen this window with the gear on the price row."

#### Scenario: Paused session
- **WHEN** an XP session is paused and the player points at the X
- **THEN** it says "Your session is kept." and "Reopen this window with the gear on the price row."

#### Scenario: No session
- **WHEN** there is no session and the player points at the X
- **THEN** it says only how to open the window again

#### Scenario: Paused while pointing
- **WHEN** the player points at the pause button and clicks it
- **THEN** the hint changes from Pause to Resume without moving the pointer

#### Scenario: Paused in another dungeon
- **WHEN** a gold session of 20 minutes with loot from Stratholme is paused, its tracker is small, and the player points at the button in Scholomance
- **THEN** it says "Start saves this session first."
- **AND** back in Stratholme it says Resume

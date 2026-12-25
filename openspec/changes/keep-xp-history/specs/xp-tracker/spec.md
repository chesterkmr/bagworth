## MODIFIED Requirements

### Requirement: Resetting an XP session
Reset SHALL end the session and clear its time and amounts without asking, after it was saved as `xp-history` describes. It SHALL work for a running and for a paused session, and at the highest level. Pointing at Reset, while it can be pressed, SHALL say: "Ends the session and saves it to the history. Not saved: sessions under one minute or with nothing counted." It SHALL appear and go away as in the gold tracker.

#### Scenario: Reset while running
- **WHEN** the player presses Reset during a running XP session of an hour in which XP was gained
- **THEN** the window shows the state without a session and offers Start, and the XP history has a new entry
- **AND** the line under the bar says "Saved to the history."

#### Scenario: Pointing at Reset
- **WHEN** an XP session runs or is paused and the player points at Reset
- **THEN** the window says that Reset ends the session, saves it to the history, and what is not saved, until the pointer leaves or the player presses Reset

#### Scenario: Both trackers
- **WHEN** both trackers have a session and the player points at Reset in one and then in the other
- **THEN** both say the same

#### Scenario: Nothing to reset
- **WHEN** there is no XP session
- **THEN** Reset cannot be pressed, and pointing at it shows nothing

### Requirement: Highest level
At the highest level the tracker SHALL say so in words and SHALL NOT let a session start or resume. A session that is running when the character reaches it SHALL stop by itself, with the XP up to that level counted. Its values SHALL stay until Reset. Reset SHALL still save the session, and the history SHALL still open, as at any other level.

#### Scenario: Opened at level 60
- **WHEN** a character of level 60 opens the window
- **THEN** it says "Max Level", the time to the next level and the rested row show "--", and Start cannot be pressed

#### Scenario: History at level 60
- **WHEN** a character of level 60 opens the large window, with or without a session, and presses History
- **THEN** the XP history opens

#### Scenario: Reached during a session
- **WHEN** a session runs at level 59 with 300 XP missing, and a quest gives 500 XP
- **THEN** Total grows by 300, the clock stops, XP per hour and the amounts stay, and of the buttons for the session only Reset can be pressed

## MODIFIED Requirements

### Requirement: Resetting an XP session
Reset SHALL end the session and clear its time and amounts without asking, after it was saved as `xp-history` describes. It SHALL work for a running and for a paused session, and at the highest level. Pointing at Reset, while it can be pressed, SHALL say: "Ends the session and saves it to the history. Sessions under a minute or with nothing counted aren't saved." It SHALL appear and go away as in the gold tracker.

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

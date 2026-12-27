## MODIFIED Requirements

### Requirement: Deleting an entry
The player SHALL be able to delete a single entry. The addon SHALL ask first, naming the session, and MUST NOT delete any session but the one named. If the session has a list of its loot, the question SHALL say "Delete this session and its list of loot?", otherwise "Delete this session?" A deleted entry MUST NOT come back.

#### Scenario: Delete one
- **WHEN** the history has 3 entries, the player presses the X of the second and confirms with Delete
- **THEN** the other two remain in their order

#### Scenario: Cancel
- **WHEN** the player presses the X of an entry and then Cancel or Escape
- **THEN** nothing is deleted and the history stays open

#### Scenario: Reset while the game asks
- **WHEN** the game asks about a session, the player presses Reset in the tracker, which saves another one, and then confirms with Delete
- **THEN** the session the question named is deleted, and the new one stays

#### Scenario: Another session while the game asks
- **WHEN** the game asks about one session and the player presses the X of another
- **THEN** the question names the other one, and only that one can be deleted with it

#### Scenario: Closing the history while the game asks
- **WHEN** the game asks about a session and the history closes in any way
- **THEN** the question closes as well and nothing is deleted

#### Scenario: Deleted for good
- **WHEN** the player deletes an entry, logs out and logs in again
- **THEN** the entry is still gone

#### Scenario: With a list of loot
- **WHEN** the player presses the X of a session that has a list, and then that of one from before the update
- **THEN** the first question names the list and the second one does not

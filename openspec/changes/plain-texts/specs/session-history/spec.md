## MODIFIED Requirements

### Requirement: Pointing at Reset
Pointing at Reset in the gold tracker, while it can be pressed, SHALL say: "Ends the session and saves it to the history. Sessions under a minute or with nothing counted aren't saved." It SHALL appear below the tracker, where it covers no amount, as long as the screen has room there. It SHALL go away when the player presses Reset, when the pointer leaves, and when the tracker closes. Reset SHALL NOT ask for confirmation.

#### Scenario: Before the click
- **WHEN** a session runs or is paused and the player points at Reset
- **THEN** the explanation appears below the tracker, and it goes when the pointer leaves

#### Scenario: With the click
- **WHEN** the player presses Reset and leaves the pointer where it is
- **THEN** the explanation is gone at once, and the tracker says what became of the session

#### Scenario: Nothing to explain
- **WHEN** there is no session and the player points at Reset
- **THEN** nothing appears

### Requirement: What the history leaves out
While fewer than five sessions are saved, the history SHALL say: "Sessions under a minute or with nothing counted aren't saved." The sentence SHALL always stand at the same place, below the entries, and MUST NOT change the size of the window. From five sessions on it SHALL be hidden. It SHALL also be hidden where it does not fit below the entries, or below the message that there are no sessions yet, for example with the larger letters of a Chinese client.

#### Scenario: No session saved
- **WHEN** no session is saved, the player opens the history, and there is room below the message that there are no sessions yet
- **THEN** the history shows that message, and below it what is not saved

#### Scenario: Four sessions
- **WHEN** four sessions are saved and the client has the letters of English, also at the largest text size
- **THEN** the sentence stands below the fourth entry, and neither covers the other

#### Scenario: The fifth session arrives
- **WHEN** the history is open with four sessions and its sentence, and Reset saves a fifth
- **THEN** the sentence is gone, the fifth entry is there and lights up, and the window has the same height
- **AND** the tracker says "Saved to the history." until the next Start

#### Scenario: Back to four
- **WHEN** five sessions are saved and the player deletes one
- **THEN** the sentence is there again, if it fits below the fourth entry

#### Scenario: No room for the sentence
- **WHEN** four sessions are saved, and the letters are so large that the sentence does not fit below the fourth entry
- **THEN** the sentence is hidden and covers nothing, and the window has the same size
- **AND** pointing at Reset in the gold tracker, while it can be pressed, still says what is not saved

### Requirement: Deleting an entry
The player SHALL be able to delete a single entry. The addon SHALL ask first, naming the session, and MUST NOT delete any session but the one named. If the session has a list of its loot, the question SHALL say "Delete this session and its loot list?", otherwise "Delete this session?" A deleted entry MUST NOT come back.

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

### Requirement: History window
The history SHALL open and close with a button in the gold tracker, which looks pressed in while the history is open. It SHALL also close with Escape and with its own X, and SHALL stay open when the tracker closes. A new entry SHALL appear in an open history window at once.

#### Scenario: Nothing saved yet
- **WHEN** the player opens the history and no session was ever saved
- **THEN** the window says "No sessions yet. Press Reset to end and save one."

#### Scenario: Last entry deleted
- **WHEN** the player deletes the only entry
- **THEN** the window shows the same message as when nothing was saved yet

#### Scenario: Escape
- **WHEN** the history and the tracker are open and the player presses Escape
- **THEN** the history closes and the tracker stays open

#### Scenario: Saving while it is open
- **WHEN** the history is open and the player resets a session that is worth saving
- **THEN** its entry appears in the list without reopening the window, and lights up briefly

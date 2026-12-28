## MODIFIED Requirements

### Requirement: Nothing to compare
While sessions are saved but none is compared, the XP history SHALL show "--" instead of a number, no bar in any row, and say above the list what a comparison needs: "No best session yet." and at level 23 "It needs 10 minutes or more at levels 21-23.", at level 1 "It needs 10 minutes or more at level 1." It SHALL NOT say that there are no sessions.

#### Scenario: Only sessions of another character
- **WHEN** a character of level 5 opens the history, and all saved sessions ended at level 50 or above
- **THEN** it shows "--" and both sentences, and the list shows all sessions without a bar

#### Scenario: The first session is short
- **WHEN** the first session ever saved has 00:05:00 of counted time
- **THEN** the list shows it without a bar, and above it stand "--" and both sentences

#### Scenario: The last compared session is deleted
- **WHEN** the player deletes the only compared session while others are saved
- **THEN** the history shows "--" and both sentences, and no row has a bar

### Requirement: Pointing at an XP entry
Pointing at an entry SHALL show its Total and how much of it came from Kills, Quests and Other. Above them it SHALL name the places of the session where `session-places` says so. If the entry is not compared, it SHALL also say every reason, below the amounts: "Ended at level 52 and you're level 23, so it isn't compared.", with the last level of the session and the present one, and "Too short to compare: under 10 minutes." The XP history SHALL NOT say anything about rested XP.

#### Scenario: Compared
- **WHEN** the player points at a compared entry with 4,000 XP from kills, 1,500 from quests and 500 from other sources, spent in one open zone
- **THEN** it shows Total 6,000, Kills 4,000, Quests 1,500 and Other 500, and nothing else

#### Scenario: Both reasons
- **WHEN** a character of level 23 points at an entry of 5 minutes at level 52, spent in one open zone
- **THEN** it shows the four amounts and both reasons

#### Scenario: Dungeon at another level
- **WHEN** a character of level 23 points at an entry of an hour at level 52, spent in a dungeon and on the way to it
- **THEN** it shows first both places with their time, then the four amounts, then why the entry is not compared

#### Scenario: From the row to its X and back
- **WHEN** the pointer goes from the row to its red X and back
- **THEN** first the places and amounts are shown, then the word for deleting, then the places and amounts again

### Requirement: What the XP history leaves out
While fewer than five sessions are saved, the XP history SHALL say: "Sessions under a minute or with nothing counted aren't saved." The sentence SHALL stand below the entries, MUST NOT change the size of the window, and SHALL be hidden where it does not fit, as in the gold history.

#### Scenario: Four sessions, none compared
- **WHEN** four sessions are saved, none is compared, and the player opens the history
- **THEN** the sentence stands below the fourth entry

#### Scenario: The fifth session arrives
- **WHEN** the history is open with four sessions and Reset saves a fifth
- **THEN** the sentence is gone, and the window has the same height

### Requirement: XP history window
The XP history SHALL open and close with a History button at the right end of the buttons in the large XP tracker, which looks pressed in while the history is open and can always be pressed. It SHALL also close with Escape, with its own X, and when the XP tracker is switched off. It SHALL stay open when the XP tracker closes. A new entry SHALL appear in an open XP history at once and light up briefly.

#### Scenario: Nothing saved yet
- **WHEN** the player opens the XP history and no XP session was ever saved
- **THEN** it shows "--" and says "No sessions yet. Press Reset to end and save one."

#### Scenario: Last entry deleted
- **WHEN** the player deletes the only entry
- **THEN** the window shows the same message as when nothing was saved yet

#### Scenario: Escape
- **WHEN** both histories and both trackers are open and the player presses Escape
- **THEN** both histories close and both trackers stay open

#### Scenario: Saving while it is open
- **WHEN** the XP history is open and the player resets a session that is worth saving
- **THEN** its entry appears in the list without reopening the window, and lights up briefly, whether it is compared or not

#### Scenario: Buttons stay in place
- **WHEN** the history opens, a note comes or goes, or the first button changes its word
- **THEN** the XP tracker keeps its size, and all three buttons stay where they are

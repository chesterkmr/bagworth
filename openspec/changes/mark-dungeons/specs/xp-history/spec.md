## MODIFIED Requirements

### Requirement: What an XP entry shows
Each entry SHALL show the date on which the session was started, the place that names it as `session-places` describes, its counted length, its first and last level, the character and its XP per hour, rounded as in the tracker. If both levels are the same, or the first one is not known, it SHALL show one level.

#### Scenario: Zone changed during the session
- **WHEN** the player presses Start in Westfall, spends 5 minutes there and 25 in Duskwood, and presses Reset
- **THEN** the entry shows Duskwood

#### Scenario: Session over several days
- **WHEN** a session is started on Monday, continued on Tuesday and reset on Tuesday
- **THEN** the entry shows Monday's date

#### Scenario: Levels
- **WHEN** one session was started and reset at level 22 and another started at level 22 and reset at level 23
- **THEN** the first entry says "Level 22" and the second "Level 22-23"

#### Scenario: Not compared in a dungeon
- **WHEN** a session is named after a dungeon and is not compared
- **THEN** its sign stands beside its name, which is as much lower as the rest of the row

#### Scenario: Largest text
- **WHEN** the text size is at its maximum
- **THEN** the title, every zone, amount and fact is readable in full, and nothing overlaps

### Requirement: Pointing at an XP entry
Pointing at an entry SHALL show its Total and how much of it came from Kills, Quests and Other. Above them it SHALL name the places of the session where `session-places` says so. If the entry is not compared, it SHALL also say every reason, below the amounts: "Not compared: level 52, you are level 23.", with the last level of the session and the present one, and "Not compared: under 10 minutes." The XP history SHALL NOT say anything about rested XP.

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

### Requirement: Two histories
Gold sessions SHALL be only in the gold history and XP sessions only in the XP history. What the player saves, deletes, opens, closes or drags in one SHALL NOT change the other.

#### Scenario: Both sessions reset
- **WHEN** both trackers have a session worth saving and the player resets both
- **THEN** each history has one new entry

#### Scenario: After the update
- **WHEN** a player with gold sessions, a gold history, a running XP session, dragged windows and settings from v0.0.7-alpha installs this version
- **THEN** all of them are as before, and the XP history is empty

#### Scenario: An earlier version in between
- **WHEN** the player has saved XP sessions, installs v0.0.7-alpha, which does not know them, and then this version again
- **THEN** the saved XP sessions are all there again
- **AND** an XP session that was reset with v0.0.7-alpha is not among them

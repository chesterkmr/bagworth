## Purpose

Keeps the farming sessions a player has finished, shows the best one, and lists all of them with date, zone, length and gold per hour, so that places and days can be compared.

## ADDED Requirements

### Requirement: Reset saves the session
When the player resets a session in the earnings tracker, the addon SHALL save it to the history before clearing it. This SHALL work for a running and for a paused session, and for one that was started before the addon had a history.

#### Scenario: Saving a running session
- **WHEN** a session has run for 00:30:00 with 1 gold 50 silver counted and the player presses Reset
- **THEN** the history has a new entry with a length of 00:30:00 and 3 gold per hour
- **AND** the tracker is empty and offers Start

#### Scenario: Paused time is left out
- **WHEN** a session was counted for 00:30:00, was then paused for 2 hours, and the player presses Reset
- **THEN** the new entry has a length of 00:30:00

#### Scenario: Logging out does not save
- **WHEN** the player logs out during a session without pressing Reset
- **THEN** the history has no new entry, and the session is still in the tracker after login

#### Scenario: Updated during a session
- **WHEN** a session was started with v0.0.1-alpha, and the player installs this version, logs in and presses Reset
- **THEN** the session was in the tracker with the same time and amounts
- **AND** its entry shows the client's word for "Unknown" as the zone and the day of the reset as the date

### Requirement: Sessions that are not saved
The addon MUST NOT save a session with less than one minute of counted time, or one whose gold per hour is less than 1 copper, such as one without loot. Reset SHALL clear it without a message.

#### Scenario: Too short
- **WHEN** a session has 00:00:59 of counted time and 5 silver, and the player presses Reset
- **THEN** the session is cleared and the history does not change

#### Scenario: Just long enough
- **WHEN** a session has 00:01:00 of counted time and 5 silver, and the player presses Reset
- **THEN** the history has a new entry

#### Scenario: No loot
- **WHEN** a session has 00:20:00 of counted time and nothing was looted, and the player presses Reset
- **THEN** the session is cleared and the history does not change

### Requirement: What an entry shows
Each entry SHALL show the date and the zone in which the session was started, its counted length, its gold per hour and the name of the character. Gold per hour SHALL be rounded as in the tracker: down to full silver from 1 gold up.

#### Scenario: Zone changed during the session
- **WHEN** the player presses Start in Westfall, travels to Duskwood, and presses Reset there
- **THEN** the entry shows Westfall

#### Scenario: Session over several days
- **WHEN** a session is started on Monday, continued on Tuesday and reset on Tuesday
- **THEN** the entry shows Monday's date

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and an entry earned 12,345 gold 67 silver 89 copper per hour
- **THEN** it shows 12,345 gold 67 silver, with letters instead of coin icons and nothing cut off

### Requirement: The best session
The history SHALL show the saved session with the highest gold per hour above the list, with its gold per hour, zone, date, length and character. Every saved session SHALL count, however short and whichever character it belongs to. If it is incomplete, it SHALL be marked there as well. Each entry in the list SHALL have a bar whose length compares its gold per hour with the best one.

#### Scenario: Short and lucky
- **WHEN** a session of 00:02:10 has the highest gold per hour of all
- **THEN** it is shown as the best session, with its length

#### Scenario: Best session is incomplete
- **WHEN** the session with the highest gold per hour is incomplete
- **THEN** it is marked as incomplete above the list and in the list

#### Scenario: Half as good
- **WHEN** the best session made 10 gold per hour and another one 5 gold
- **THEN** the bar of the other one is half as long as that of the best

#### Scenario: Equal sessions
- **WHEN** two sessions share the highest gold per hour
- **THEN** the one started later is shown above the list, and both have the full bar of the best

#### Scenario: Best session deleted
- **WHEN** the player deletes the best session
- **THEN** the next best one takes its place, and all bars are measured against it

### Requirement: Incomplete sessions stay marked
An entry SHALL say that it is incomplete when its session was marked as incomplete, when the price of a looted item had not arrived by the time of the reset, or when the tracker counts only coins in the language of the game. Pointing at the entry SHALL say why.

#### Scenario: Hidden loot
- **WHEN** a session was marked as incomplete in a dungeon and is reset
- **THEN** its entry is marked as incomplete, and pointing at it says that some loot was not counted

#### Scenario: Price still missing
- **WHEN** the player presses Reset while the tracker still waits for the price of one item, and 10 silver were counted in 5 minutes
- **THEN** the entry shows the gold per hour of those 10 silver and is marked as incomplete

#### Scenario: Only coins counted
- **WHEN** the game runs in Korean, where looted items cannot be told from bought ones, and the player resets a session with 10 silver in coins after 5 minutes
- **THEN** its entry is marked as incomplete

### Requirement: One list for all characters
The history SHALL contain the saved sessions of every character on the account in one list, with the most recently started session on top. It SHALL be kept until the player deletes an entry, and SHALL be scrollable when it is longer than the window.

#### Scenario: Two characters
- **WHEN** one character saved a session started on Monday, and another saved one started on Tuesday
- **THEN** both characters see both entries, with Tuesday's on top and each with its character's name

#### Scenario: Many sessions
- **WHEN** 200 sessions have been saved
- **THEN** the player can scroll to the oldest one

### Requirement: Deleting an entry
The player SHALL be able to delete a single entry. The addon SHALL ask first, naming the session, and MUST NOT delete any session but the one named. A deleted entry MUST NOT come back.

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

### Requirement: History window
The history SHALL open and close with a button in the tracker window, which looks pressed in while the history is open. It SHALL also close with Escape and with its own X, and SHALL stay open when the tracker closes. A new entry SHALL appear in an open history window at once.

#### Scenario: Nothing saved yet
- **WHEN** the player opens the history and no session was ever saved
- **THEN** the window says that there are no sessions yet and that Reset saves one

#### Scenario: Last entry deleted
- **WHEN** the player deletes the only entry
- **THEN** the window shows the same message as when nothing was saved yet

#### Scenario: Escape
- **WHEN** the history and the tracker are open and the player presses Escape
- **THEN** the history closes and the tracker stays open

#### Scenario: Saving while it is open
- **WHEN** the history is open and the player resets a session that is worth saving
- **THEN** its entry appears in the list without reopening the window, and lights up briefly

### Requirement: Place of the history window
Until the player has dragged it, the history SHALL open beside the tracker, level with its top and on the side with more room. It SHALL be moved as far as needed to be completely on the screen. Once dragged, it SHALL open where the player left it.

#### Scenario: Beside the tracker
- **WHEN** the tracker stands in the left half of the screen and the player opens the history for the first time
- **THEN** it opens to the right of the tracker, level with its top

#### Scenario: Dragged
- **WHEN** the player drags the history, closes it and opens it again
- **THEN** it opens at the place where it was left

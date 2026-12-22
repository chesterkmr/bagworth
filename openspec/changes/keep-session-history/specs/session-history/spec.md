## Purpose

Keeps the farming sessions a player has finished and lists them with date, zone, length and gold per hour, so that places and days can be compared.

## ADDED Requirements

### Requirement: Reset saves the session
When the player resets a session in the earnings tracker, the addon SHALL save it to the history before clearing it. This SHALL work for a running and for a paused session.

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

### Requirement: Sessions that are not saved
The addon MUST NOT save a session with less than one minute of counted time, or one in which nothing with a vendor price and no coins were counted.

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
Each entry SHALL show the date and the zone in which the session was started, its counted length, its gold per hour and the name of the character.

#### Scenario: Zone changed during the session
- **WHEN** the player presses Start in Westfall, travels to Duskwood, and presses Reset there
- **THEN** the entry shows Westfall

#### Scenario: Session over several days
- **WHEN** a session is started on Monday, continued on Tuesday and reset on Tuesday
- **THEN** the entry shows Monday's date

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and an entry has 12,345 gold 67 silver 89 copper per hour
- **THEN** the whole amount is readable, with letters instead of coin icons and nothing cut off

### Requirement: Incomplete sessions stay marked
An entry SHALL say that it is incomplete when its session was marked as incomplete, or when the price of a looted item had not arrived by the time of the reset.

#### Scenario: Hidden loot
- **WHEN** a session was marked as incomplete in a dungeon and is reset
- **THEN** its entry says that it is incomplete

#### Scenario: Price still missing
- **WHEN** the player presses Reset while the tracker still waits for the price of one item, and 10 silver were counted in 5 minutes
- **THEN** the entry shows the gold per hour of those 10 silver and says that it is incomplete

### Requirement: One list for all characters
The history SHALL contain the saved sessions of every character on the account in one list, with the most recently started session on top. It SHALL be kept until the player deletes an entry, and SHALL be scrollable when it is longer than the window.

#### Scenario: Two characters
- **WHEN** one character saved a session started on Monday, and another saved one started on Tuesday
- **THEN** both characters see both entries, with Tuesday's on top and each with its character's name

#### Scenario: Many sessions
- **WHEN** 200 sessions have been saved
- **THEN** the player can scroll to the oldest one

### Requirement: Deleting an entry
The player SHALL be able to delete a single entry. It MUST NOT come back.

#### Scenario: Delete one
- **WHEN** the history has 3 entries and the player deletes the second
- **THEN** the other two remain in their order

#### Scenario: Deleted for good
- **WHEN** the player deletes an entry, logs out and logs in again
- **THEN** the entry is still gone

### Requirement: History window
The history SHALL open and close with a button in the tracker window. It SHALL also close with Escape. A new entry SHALL appear in an open history window at once.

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
- **THEN** its entry appears in the list without reopening the window

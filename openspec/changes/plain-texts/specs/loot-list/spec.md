## MODIFIED Requirements

### Requirement: Opening and closing the list
The large gold tracker SHALL have a small button with the picture of a list in front of "Total". A click SHALL open the window "Session Loot" with the loot of the running or paused session, and close it if it shows that already. While it shows that, the button SHALL look pressed in, with a gold frame. Pointing at the button SHALL say "Session Loot", "The loot counted in this session, and when you got it.", and what the click does. The small form SHALL have no such button. The window SHALL also close with its X and with Escape, make the sounds of the history, stay open when the bags or the tracker close, and be closed after a login and `/reload`. All of it SHALL work in a fight, with no blocked action.

#### Scenario: From the tracker
- **WHEN** a session runs and the player clicks the list button twice
- **THEN** the list opens beside the tracker with the button pressed in, and closes again

#### Scenario: Tracker gets small
- **WHEN** the list is open and the player makes the gold tracker small
- **THEN** the list stays open where it is and goes on following the session

#### Scenario: In a fight
- **WHEN** the player opens the list in a fight, scrolls, points at items, drags the window and closes it
- **THEN** all of it works, and the game reports no blocked action

#### Scenario: After a login
- **WHEN** the list is open and the player types `/reload`
- **THEN** it is closed, and opens with one click with all lines from before

#### Scenario: Escape
- **WHEN** the gold tracker, the gold history and the list are open and the player presses Escape
- **THEN** the history and the list close, and the tracker stays open

### Requirement: Start, Reset and switching off with the list open
While the window shows the running session, it SHALL say "Running" or "Paused" and when the session was started. If the player presses Reset, it SHALL go on to show the same loot as that of the saved session, or, if nothing was saved, "No session. Press Start in the gold tracker." While it says that, Start SHALL begin a new list in it. While it shows a saved session, Start, Pause and Reset SHALL change nothing in it. When the gold tracker is switched off, the window SHALL close without a sound, whatever it shows.

#### Scenario: Reset that saves
- **WHEN** the list shows the running session and the player presses Reset after 10 minutes with loot
- **THEN** the lines stay, place, day, length and character stand on top, the button in the tracker is no longer pressed in, and the row of this session in an open history is lit

#### Scenario: Reset that saves nothing
- **WHEN** the list shows the running session and the player presses Reset after 40 seconds
- **THEN** the list is empty and says that there is no session, and the tracker says "Not saved: under one minute."

#### Scenario: Switched off
- **WHEN** the list shows a saved session and the player switches the gold tracker off
- **THEN** the list and the gold history close

### Requirement: The last 1,000 lines
A session SHALL keep its last 1,000 lines. From the 1,001st on the oldest one SHALL go, and the window SHALL say below the list: "Only the last 1,000 are kept, but all loot counts."

#### Scenario: Exactly 1,000
- **WHEN** a session has 1,000 lines
- **THEN** all of them are listed and the window does not say this

#### Scenario: One more
- **WHEN** the 1,001st income comes
- **THEN** the oldest line is gone, the window says so, and all amounts of the tracker are as without a limit

#### Scenario: Still said in the history
- **WHEN** such a session was saved and the player opens its loot
- **THEN** the window says it there too

### Requirement: Lists of the last 20 sessions
Only 20 saved sessions of all characters together SHALL keep their list. When another one with a list is saved, the one of the other 20 that stands lowest in the gold history SHALL lose its list. It SHALL keep everything else, and its window SHALL say: "This loot list was deleted. Only your last 20 sessions keep theirs." Deleting a session SHALL delete its list, and SHALL NOT bring back another one.

#### Scenario: The 21st session
- **WHEN** 20 saved sessions have a list and the player saves another one
- **THEN** the lowest of the 20 has no list any more, but the same row, gold per hour and bar as before

#### Scenario: Started long ago
- **WHEN** 20 saved sessions have a list, and the player resets a session that was started before all of them
- **THEN** the new entry keeps its list, although it stands lowest, and the lowest of the others loses its list

#### Scenario: One in between is deleted
- **WHEN** 25 sessions are saved, the upper 20 with a list, the player deletes the third one and then saves a new one
- **THEN** 20 have a list again, and none has lost one with this

### Requirement: Loot from before the update
Sessions that were saved before the update SHALL stay as they are, and their window SHALL say: "This session was saved before Baggregate kept loot lists." A session that was running or paused during the update SHALL go on with its time and amounts and list what is looted from then on, and the window SHALL say: "Loot from before the update isn't listed, but it counts." The same SHALL hold if an older version of the addon has counted loot in between. If a session has only such loot, this sentence SHALL stand in the middle of the empty list.

#### Scenario: Running during the update
- **WHEN** a session with 4 gold was paused in v0.0.14-alpha, and the player installs this version, resumes it and loots 2 silver
- **THEN** the sum on top is 4 gold 2 silver, the list has one line, and the window says that loot before the update is not listed

#### Scenario: An older version in between
- **WHEN** a session with a list was started in this version, the player installs v0.0.14-alpha, loots 1 gold, and installs this version again
- **THEN** the session has all of its amounts, its lines from before are there, and the window says that loot before the update is not listed

#### Scenario: An older version and an item without its price
- **WHEN** a session with a list was started in this version, the player installs v0.0.14-alpha, loots an item whose price has not come by the logout, and installs this version again
- **THEN** the window says that loot before the update is not listed, and as soon as the price arrives, the item is in the amounts in full, once and without a line

#### Scenario: An older version without loot
- **WHEN** the player only looks around with the older version in between
- **THEN** the window says nothing about an update

#### Scenario: A saved list in an older version
- **WHEN** the history has sessions with lists and the player installs v0.0.14-alpha and then this version again
- **THEN** that version shows its history as always, and afterwards the lists are there again

### Requirement: Nothing to list
Where there is no line, a sentence SHALL stand in the middle of the list: for a session without loot so far "Nothing looted yet.", without a session "No session. Press Start in the gold tracker." The number on top SHALL be "--" only without a session. At most one note SHALL stand below the list, the first that applies: that only the last 1,000 are kept, that loot before the update is not listed, that TSM was off for some of the loot. Notes and sentences SHALL NOT change the size of the window.

#### Scenario: Just started
- **WHEN** the player presses Start and opens the list
- **THEN** it says "Nothing looted yet.", and the sum on top is zero copper

#### Scenario: Two notes
- **WHEN** a session was running during the update and has more than 1,000 lines since then
- **THEN** the window says only that the last 1,000 are kept

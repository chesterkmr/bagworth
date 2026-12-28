## MODIFIED Requirements

### Requirement: Start, Reset and switching off with the list open
While the window shows the running session, it SHALL say "Running" or "Paused" and when the session was started. If the player presses Reset, it SHALL go on to show the same loot as that of the saved session, or, if nothing was saved, "No session. Press Start in the gold tracker." While it says that, Start SHALL begin a new list in it. If a new session begins in another dungeon, as `dungeon-sessions` describes, the window SHALL go on with the new session, and its button in the tracker SHALL stay pressed in. While the player reads in the list, that SHALL wait like a new line: list and sums stay those of the old session, the number above the list counts only the loot of the new one, and the new session comes in as soon as the player has stopped reading or clicks on that number. A click on Start, Pause or Resume in the tracker SHALL bring it in at once. While the window shows a saved session, Start, Pause, Reset and a new dungeon SHALL change nothing in it. When the gold tracker is switched off, the window SHALL close without a sound, whatever it shows.

#### Scenario: Reset that saves
- **WHEN** the list shows the running session and the player presses Reset after 10 minutes with loot
- **THEN** the lines stay, place, day, length and character stand on top, the button in the tracker is no longer pressed in, and the row of this session in an open history is lit

#### Scenario: Reset that saves nothing
- **WHEN** the list shows the running session and the player presses Reset after 40 seconds
- **THEN** the list is empty and says that there is no session, and the tracker says "Not saved: under one minute."

#### Scenario: Switched off
- **WHEN** the list shows a saved session and the player switches the gold tracker off
- **THEN** the list and the gold history close

#### Scenario: Another dungeon
- **WHEN** the list shows the running session from Stratholme, nobody reads in it, and the player enters Scholomance with the session running
- **THEN** the list says "Running", the new start and "Nothing looted yet.", the button in the tracker is still pressed in, and the loot from Stratholme opens with a click in the gold history

#### Scenario: Another dungeon while reading
- **WHEN** the mouse is on a line of the running session, one line waits, the player enters another dungeon, and then 2 silver and an item are looted
- **THEN** the list, the sum on top and the tooltip stay as they were, "1 new" goes at the door, and "2 new" appears with the new loot
- **AND** when the mouse leaves the list, it shows the two lines and the sum of the new session, and the saved session has the line that was waiting

#### Scenario: A click in the tracker while reading
- **WHEN** the list still shows the loot of the last dungeon because the player has scrolled down in it, and the player presses Pause in the tracker, or Start in a session that was paused at the door
- **THEN** the list shows the new session at once

#### Scenario: Reading a saved session in another dungeon
- **WHEN** the list shows a saved session, and a new session begins in another dungeon
- **THEN** nothing in the window changes, also if this saved session has just lost its list because 20 others have a newer one, and only the next opening says that the list was deleted

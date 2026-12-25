## Purpose

Keeps the finished sessions of the XP tracker for all characters, shows the best one near the present level, and lists all of them with date, zone, length, levels and XP per hour, so that a player sees whether what they do now is any good.

## ADDED Requirements

### Requirement: Reset saves the XP session
When the player resets a session in the XP tracker, the addon SHALL save it to the XP history before clearing it. This SHALL work for a running and for a paused session, at the highest level, and for one that was started before the addon had an XP history. XP that still waits for the name of its source at that moment SHALL be saved under Other.

#### Scenario: Saving a running session
- **WHEN** a session has run for 00:30:00 with 4,000 XP from kills and 2,000 from quests, and the player presses Reset
- **THEN** the XP history has a new entry with a length of 00:30:00 and 12,000 XP per hour
- **AND** the tracker shows no amounts any more, says that the session was saved, and offers Start

#### Scenario: Paused time is left out
- **WHEN** a session was counted for 00:30:00, was then paused for 2 hours, and the player presses Reset
- **THEN** the new entry has a length of 00:30:00

#### Scenario: XP without a name yet
- **WHEN** the character has discovered an area for 60 XP and the player presses Reset before those 60 appear in the tracker
- **THEN** the entry holds them under Other, and its Total includes them

#### Scenario: Logging out does not save
- **WHEN** the player logs out during a session without pressing Reset
- **THEN** the XP history has no new entry, and the session is still in the tracker after login

#### Scenario: Updated during a session
- **WHEN** an XP session was started with v0.0.7-alpha, and the player installs this version, logs in and presses Reset
- **THEN** the session was in the tracker with the same time and amounts
- **AND** its entry shows the client's word for "Unknown" as the zone, the day of the reset as the date, and one level, the last one

### Requirement: XP sessions that are not saved
The addon MUST NOT save an XP session with less than one minute of counted time, or one whose XP per hour is less than 1, such as one without XP. Reset SHALL clear it and say why it was not saved.

#### Scenario: Too short
- **WHEN** a session has 00:00:59 of counted time and 300 XP, and the player presses Reset
- **THEN** the session is cleared, the XP history does not change, and the tracker says "Not saved: under one minute."

#### Scenario: Just long enough
- **WHEN** a session has 00:01:00 of counted time and 300 XP, and the player presses Reset
- **THEN** the XP history has a new entry

#### Scenario: No XP
- **WHEN** a session has 00:20:00 of counted time and no XP, and the player presses Reset
- **THEN** the session is cleared, the XP history does not change, and the tracker says "Not saved: nothing was counted."

#### Scenario: Less than 1 XP per hour
- **WHEN** a session has 02:30:00 of counted time and 2 XP, and the player presses Reset
- **THEN** the XP history does not change, and the tracker says "Not saved: under 1 XP per hour."

#### Scenario: Too short and nothing counted
- **WHEN** a session has 00:00:10 of counted time and no XP, and the player presses Reset
- **THEN** the tracker gives one reason, "Not saved: under one minute."

### Requirement: What Reset of the XP tracker tells
After Reset the XP tracker SHALL say in the line under its bar what became of the session: "Saved to the history.", or the one reason why not. It SHALL say so at the highest level too. The line SHALL stay until the player presses Start, whatever happens to the window or the history until then, and SHALL be gone after logging out and after a reload. The small form SHALL say the same while the player points at it, directly under "No session" or "Max Level".

#### Scenario: Until the next Start
- **WHEN** the tracker says what became of the session, and the player closes and opens it, changes the text size and deletes the entry from the history
- **THEN** it still says so, until the player presses Start

#### Scenario: Reload or logout
- **WHEN** the tracker says what became of the session, and the player types `/reload` or logs out and in
- **THEN** the line is empty

#### Scenario: At the highest level
- **WHEN** a session has stopped by itself at level 60 and the player presses Reset
- **THEN** the bar says "Max Level" and the line under it "Saved to the history."

#### Scenario: Small form
- **WHEN** the player presses Reset, makes the XP tracker small and points at it
- **THEN** it says "No session", below that what became of the session, and below that the rested XP

#### Scenario: Small form at the highest level
- **WHEN** a character of level 60 has reset a session, and the player makes the XP tracker small and points at it
- **THEN** it says "Max Level" and below that what became of the session

### Requirement: Which XP sessions are compared
The XP history SHALL compare only sessions of at least 10 minutes of counted time whose last level is the present level of the character being played or up to 2 below it, whichever character they belong to. The last level SHALL be the one at which the session last counted, not one reached while it was paused. From Resume on a session SHALL count at the level that the character then has, even if no XP comes after it. All other sessions SHALL stay in the list without a bar.

#### Scenario: Near enough
- **WHEN** the character is level 23 and three sessions of an hour ended at levels 23, 21 and 20
- **THEN** the first two are compared and the third is not

#### Scenario: Above the present level
- **WHEN** the character is level 23 and another character of the player has saved a session of an hour at level 25
- **THEN** that session is in the list without a bar, whatever its XP per hour

#### Scenario: Ten minutes
- **WHEN** two sessions at the present level have 00:09:59 and 00:10:00 of counted time
- **THEN** only the second one is compared

#### Scenario: Levels gained in a pause
- **WHEN** a session was counted at level 20 and paused, the character reaches level 23 without it, and the player presses Reset
- **THEN** its entry says level 20, and it is not compared

#### Scenario: Resumed at a higher level without more XP
- **WHEN** a session was started at level 20, counted there for an hour and paused, the character reaches level 23 without it, and the player presses Resume and at once Reset
- **THEN** its entry says levels 20 to 23, although all its XP came at level 20, and it is compared

#### Scenario: Several levels in one session
- **WHEN** a session was started at level 18 and reset at level 22, and the character is level 23
- **THEN** its entry says levels 18 to 22, and it is compared

### Requirement: The best XP session
Above the list the XP history SHALL show the compared session with the highest XP per hour, with that number, its zone, date, length, levels and character. The title SHALL name the levels that are compared: at level 23 "Best XP per Hour, Levels 21-23", at level 1 "Best XP per Hour, Level 1", never a level below 1. Each compared entry SHALL have a bar whose length compares its XP per hour with that of the best one, and only a best one SHALL have a full bar.

#### Scenario: Half as good
- **WHEN** the best session made 14,000 XP per hour and another compared one 7,000
- **THEN** the bar of the other one is half as long as that of the best

#### Scenario: Short and lucky
- **WHEN** a session of 00:02:10 has the highest XP per hour of all
- **THEN** it is not the best session, and it has no bar

#### Scenario: Equal sessions
- **WHEN** two compared sessions share the highest XP per hour
- **THEN** the one started later is shown above the list, and both have the full bar of the best

#### Scenario: Another character is played
- **WHEN** the history holds sessions around level 22 and around level 52, and the player opens it with a character of level 23 and then with one of level 52
- **THEN** each time the best session is one near the level of the character being played, and the list is the same

#### Scenario: Best session deleted
- **WHEN** the player deletes the best session
- **THEN** the next best of the compared ones takes its place, and all bars are measured against it

### Requirement: Nothing to compare
While sessions are saved but none is compared, the XP history SHALL show "--" instead of a number, no bar in any row, and say above the list what a comparison needs: "No session to compare yet." and at level 23 "It needs 10 minutes or more at levels 21-23.", at level 1 "It needs 10 minutes or more at level 1." It SHALL NOT say that there are no sessions.

#### Scenario: Only sessions of another character
- **WHEN** a character of level 5 opens the history, and all saved sessions ended at level 50 or above
- **THEN** it shows "--" and both sentences, and the list shows all sessions without a bar

#### Scenario: The first session is short
- **WHEN** the first session ever saved has 00:05:00 of counted time
- **THEN** the list shows it without a bar, and above it stand "--" and both sentences

#### Scenario: The last compared session is deleted
- **WHEN** the player deletes the only compared session while others are saved
- **THEN** the history shows "--" and both sentences, and no row has a bar

### Requirement: Reaching a level with the XP history open
When the character reaches a new level while the XP history is open, title, best session and bars SHALL follow at once, without motion. The list SHALL stay where it was scrolled to, and an open question SHALL stay open for the same session.

#### Scenario: The best session falls out
- **WHEN** the best session ended at level 20, the next best at level 21, the history is open, and the character reaches level 23
- **THEN** the title says "Levels 21-23", the next best session stands above the list, and the old best one is still in the list, without a bar

#### Scenario: Nothing is left to compare
- **WHEN** the only compared session ended at level 20, the history is open, and the character reaches level 23
- **THEN** the history shows "--" and says what a comparison needs

#### Scenario: While the game asks
- **WHEN** the game asks whether to delete a session, the character reaches a new level, and the player then presses Delete
- **THEN** the session that the question named is deleted, and no other

### Requirement: What an XP entry shows
Each entry SHALL show the zone and the date in which the session was started, its counted length, its first and last level, the character and its XP per hour, rounded as in the tracker. If both levels are the same, or the first one is not known, it SHALL show one level.

#### Scenario: Zone changed during the session
- **WHEN** the player presses Start in Westfall, travels to Duskwood, and presses Reset there
- **THEN** the entry shows Westfall

#### Scenario: Session over several days
- **WHEN** a session is started on Monday, continued on Tuesday and reset on Tuesday
- **THEN** the entry shows Monday's date

#### Scenario: Levels
- **WHEN** one session was started and reset at level 22 and another started at level 22 and reset at level 23
- **THEN** the first entry says "Level 22" and the second "Level 22-23"

#### Scenario: Largest text
- **WHEN** the text size is at its maximum
- **THEN** the title, every zone, amount and fact is readable in full, and nothing overlaps

### Requirement: Pointing at an XP entry
Pointing at an entry SHALL show its Total and how much of it came from Kills, Quests and Other. If the entry is not compared, it SHALL also say every reason: "Not compared: level 52, you are level 23.", with the last level of the session and the present one, and "Not compared: under 10 minutes." The XP history SHALL NOT say anything about rested XP.

#### Scenario: Compared
- **WHEN** the player points at a compared entry with 4,000 XP from kills, 1,500 from quests and 500 from other sources
- **THEN** it shows Total 6,000, Kills 4,000, Quests 1,500 and Other 500, and nothing else

#### Scenario: Both reasons
- **WHEN** a character of level 23 points at an entry of 5 minutes at level 52
- **THEN** it shows the four amounts and both reasons

#### Scenario: From the row to its X and back
- **WHEN** the pointer goes from the row to its red X and back
- **THEN** first the amounts are shown, then the word for deleting, then the amounts again

### Requirement: What the XP history leaves out
While fewer than five sessions are saved, the XP history SHALL say: "Not saved: sessions under one minute or with nothing counted." The sentence SHALL stand below the entries, MUST NOT change the size of the window, and SHALL be hidden where it does not fit, as in the gold history.

#### Scenario: Four sessions, none compared
- **WHEN** four sessions are saved, none is compared, and the player opens the history
- **THEN** the sentence stands below the fourth entry

#### Scenario: The fifth session arrives
- **WHEN** the history is open with four sessions and Reset saves a fifth
- **THEN** the sentence is gone, and the window has the same height

### Requirement: One XP list for all characters
The XP history SHALL contain the saved XP sessions of every character on the account in one list, with the most recently started one on top. There SHALL be no limit. The list SHALL be kept until the player deletes an entry, and SHALL be scrollable when it is longer than the window.

#### Scenario: Two characters
- **WHEN** one character saved a session started on Monday, and another saved one started on Tuesday
- **THEN** both characters see both entries, with Tuesday's on top and each with its character's name

#### Scenario: Many sessions
- **WHEN** 200 sessions have been saved
- **THEN** the player can scroll to the oldest one

### Requirement: Deleting an XP entry
The player SHALL be able to delete a single entry with its red X. The addon SHALL ask first, naming zone, day and XP per hour of the session, and MUST NOT delete any session but the one named. A deleted entry MUST NOT come back.

#### Scenario: Delete one
- **WHEN** the history has 3 entries, the player presses the X of the second and confirms with Delete
- **THEN** the other two remain in their order, and the list stays where it was

#### Scenario: Cancel
- **WHEN** the player presses the X of an entry and then Cancel or Escape
- **THEN** nothing is deleted and the history stays open

#### Scenario: Reset while the game asks
- **WHEN** the game asks about a session, the player presses Reset in the XP tracker, which saves another one, and then confirms with Delete
- **THEN** the session the question named is deleted, and the new one stays

#### Scenario: Both histories ask
- **WHEN** the gold history and the XP history each ask about a session, and the player confirms the question of the XP history
- **THEN** only that XP session is deleted, and the other question stays open

#### Scenario: Closing the history while the game asks
- **WHEN** both histories ask about a session and the XP history closes in any way that leaves the gold history open
- **THEN** its question closes and nothing is deleted, and the question of the gold history stays open

### Requirement: XP history window
The XP history SHALL open and close with a History button at the right end of the buttons in the large XP tracker, which looks pressed in while the history is open and can always be pressed. It SHALL also close with Escape, with its own X, and when the XP tracker is switched off. It SHALL stay open when the XP tracker closes. A new entry SHALL appear in an open XP history at once and light up briefly.

#### Scenario: Nothing saved yet
- **WHEN** the player opens the XP history and no XP session was ever saved
- **THEN** it shows "--" and says "No sessions yet. Reset in the XP tracker saves one."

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

### Requirement: Place of the XP history
Until the player has dragged it, the XP history SHALL open beside the XP tracker, on the side with more room and with the upper edges in line. It SHALL go past the addon's other windows, the bag panel and open bags by the same rules as the gold history beside the gold tracker, and SHALL be completely on the screen. Without room for all of this it SHALL lie over the addon's other windows. Once dragged, it SHALL open where the player left it. An open window SHALL NOT move because another one opens.

#### Scenario: Beside the tracker
- **WHEN** the XP tracker stands alone at the left edge and the player opens the XP history for the first time
- **THEN** it opens to the right of the XP tracker, with the upper edges in line

#### Scenario: Four windows
- **WHEN** both trackers and the gold history stand side by side from the left edge, the bags are closed, the screen has room, and the player opens the XP history for the first time
- **THEN** it opens to the right of the gold history and covers nothing

#### Scenario: No room
- **WHEN** both trackers, the gold history and the bag panel are open on a small screen, and the player opens the XP history for the first time
- **THEN** it is completely on the screen and lies over the gold history, in front of it

#### Scenario: Dragged
- **WHEN** the player drags the XP history, closes it, types `/reload` and opens it again
- **THEN** it opens at the place where it was left

### Requirement: Two histories
Gold sessions SHALL be only in the gold history and XP sessions only in the XP history. What the player saves, deletes, opens, closes or drags in one SHALL NOT change the other. The gold history SHALL look and behave as before.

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

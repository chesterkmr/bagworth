## Purpose

Begins a new session of a tracker where the player enters another dungeon or raid, and saves the old one as Reset does. So the loot and the XP of two dungeons never stand under one name, and one run of a dungeon never becomes two sessions.

"Dungeon" means a dungeon or a raid in this file, never a battleground.

## ADDED Requirements

### Requirement: Another dungeon begins a new session
While a session runs and has at least one minute of counted time, entering a dungeon SHALL end it and begin a new one there, unless it is the dungeon in which this session was last. A session that was in no dungeon yet SHALL end at the first one. Two dungeons SHALL be told apart by their name and by whether they are a dungeon or a raid. The old session SHALL be saved as if the player had pressed Reset at that moment, and the new one SHALL run from 00:00:00 as after Start. The addon SHALL ask nothing, open no window, make no sound and offer no way back. Each tracker SHALL do this for its own session, whether its window is large, small or closed, and also in a fight. If the game tells the new place only some moments after the loading screen, the new session SHALL begin then, at most about three seconds late. However often the game reports one door, a tracker SHALL begin at most one session there.

#### Scenario: Two dungeons without Reset
- **WHEN** both trackers run for 40 minutes in Stratholme with loot and XP, and the player goes from there into Scholomance without pressing anything
- **THEN** both histories have a new entry named Stratholme with the amounts and the time until then, and both trackers count from 00:00:00 for Scholomance

#### Scenario: From the open world
- **WHEN** a session has run for 25 minutes in Eastern Plaguelands with loot, and the player enters Stratholme
- **THEN** it is saved under the name Eastern Plaguelands, and a new session begins in Stratholme

#### Scenario: Straight from one dungeon into the other
- **WHEN** a session runs in Stratholme, and the player is brought into Scholomance through one loading screen, without having been outside
- **THEN** the session of Stratholme is saved, and a new one begins in Scholomance

#### Scenario: Into a raid
- **WHEN** a session runs in Blackrock Depths, and the player enters Molten Core
- **THEN** the session of Blackrock Depths is saved, and a new one begins in Molten Core

#### Scenario: There and back
- **WHEN** a session runs for 20 minutes in Stratholme, 20 in Scholomance and 20 in Stratholme again
- **THEN** they are three sessions, and the third is still running

#### Scenario: Only one tracker runs
- **WHEN** the gold tracker runs, the XP tracker has no session, and the player goes from Stratholme into Scholomance
- **THEN** a new gold session begins, and the XP tracker still has none

#### Scenario: Started at different times
- **WHEN** the player enters Scholomance with 20 minutes in the gold tracker and 30 seconds in the XP tracker, both from Stratholme
- **THEN** a new gold session begins, and the XP session goes on

#### Scenario: The game tells the place late
- **WHEN** a session runs in Stratholme, the player enters Scholomance, and the game still names the old place for two seconds after the loading screen
- **THEN** the session of Stratholme goes on for these seconds and is saved then, and one new session begins in Scholomance

#### Scenario: One door, reported several times
- **WHEN** the game reports the same door twice, and the addon looks at the place again after it
- **THEN** the history has one new entry, and the new session goes on

#### Scenario: Window closed
- **WHEN** a session runs with its window closed, and the player enters another dungeon
- **THEN** it is saved and a new one begins, the window stays closed, and it shows the new session when the player opens it

#### Scenario: History open
- **WHEN** a history is open, and a session of its tracker is saved because the player enters another dungeon
- **THEN** the new entry appears in it and lights up, as after Reset

### Requirement: What stays one session
Entering the dungeon in which the session was last SHALL NOT begin a new one, whatever happened in between: the game does not tell a walk back after a death from a new copy, and one run SHALL never become two sessions. Leaving a dungeon SHALL NOT end a session. A battleground SHALL neither end a session nor count as the dungeon in which it was last. `/reload` and a login SHALL NOT end a session. Wings of a dungeon for which the game has one name SHALL be one dungeon. If the game does not tell a name or hides it, the session SHALL go on without an error.

#### Scenario: Dying and walking back
- **WHEN** the character dies in Stratholme, appears outside, walks back for 4 minutes and goes in
- **THEN** the session goes on, with one entry after Reset

#### Scenario: A new copy
- **WHEN** the player leaves Stratholme, resets the dungeon outside and goes in again
- **THEN** the session goes on

#### Scenario: Another wing
- **WHEN** the player goes from one wing of the Scarlet Monastery into another one
- **THEN** the session goes on

#### Scenario: Battleground in between
- **WHEN** a session runs in Stratholme, the player joins Alterac Valley from there and comes back into Stratholme
- **THEN** it is one session

#### Scenario: Battleground and then another dungeon
- **WHEN** a session runs in Stratholme, then in Alterac Valley, and the player then enters Scholomance
- **THEN** the session with Stratholme and Alterac Valley is saved, and a new one begins in Scholomance

#### Scenario: Reload inside
- **WHEN** a session has begun in Scholomance because the player went in, and the player types `/reload` there
- **THEN** it goes on with its time and amounts, and no entry is added

#### Scenario: Questing after the dungeon
- **WHEN** a session runs for 30 minutes in Stratholme, and the player leaves and quests for an hour outside
- **THEN** the session goes on

#### Scenario: Hidden name
- **WHEN** a session runs in Stratholme, and the game hides the name of the next dungeon
- **THEN** the session goes on, and no error appears

### Requirement: Less than one minute
A session with less than one minute of counted time SHALL go on in another dungeon, with its time, its loot and its XP, because it could not be saved. From then on that dungeon SHALL be the one in which it was last. This SHALL come before the rule about a session with nothing to save.

#### Scenario: Start at the entrance
- **WHEN** the player presses Start in front of Stratholme, loots 3 silver, and goes in after 40 seconds
- **THEN** the session goes on in Stratholme with 00:00:40 and the 3 silver, and nothing is said about it

#### Scenario: And then the next dungeon
- **WHEN** that session has run for 20 minutes, and the player enters Scholomance
- **THEN** it is saved under the name Stratholme with the 3 silver, and a new one begins

#### Scenario: One full minute
- **WHEN** a session has 00:01:00 of counted time and some loot, and the player enters another dungeon
- **THEN** it is saved, and a new one begins

#### Scenario: Short and empty
- **WHEN** a session has 00:00:30 and nothing was counted, and the player enters another dungeon
- **THEN** it goes on and shows 00:00:30

### Requirement: Nothing to save
If a session has at least one minute, but Reset would not save it because nothing or too little was counted, a new one SHALL begin all the same, and nothing SHALL be saved. The tracker SHALL say why, in the words that it has for it after Reset: "Not saved: nothing was counted.", or for less than 1 XP per hour "Not saved: under 1 XP per hour." The chat SHALL say nothing.

#### Scenario: Nothing looted on the way
- **WHEN** a gold session has run for 10 minutes without loot, and the player enters a dungeon
- **THEN** a new session begins at 00:00:00, the history does not change, the tracker says "Not saved: nothing was counted.", and no line comes in the chat

#### Scenario: Gold but no XP
- **WHEN** both sessions have run for 10 minutes in Stratholme, one with loot and the other without XP, and the player enters Scholomance
- **THEN** both begin anew, only the gold history has a new entry, and the line in the chat names only the gold session
- **AND** the gold tracker says "Your last session was saved.", and the XP tracker "Not saved: nothing was counted."

#### Scenario: Under 1 XP per hour
- **WHEN** an XP session has 02:30:00 with 2 XP, and the player enters another dungeon
- **THEN** a new one begins, nothing is saved, the tracker says "Not saved: under 1 XP per hour.", and no line comes in the chat

### Requirement: Paused in another dungeon
Entering another dungeon SHALL change nothing in a paused session, and nothing SHALL count until the player clicks. While the character is in another dungeon and the paused session has at least one minute, its button SHALL say "Start" and not "Resume", also after a login there. A click on it SHALL save the session as Reset does, unless there is nothing to save, and begin a new one there, with the one sound of Start. If there is something to save, the tracker SHALL say before the click: "Start saves this session first." Word and sentence SHALL follow the place by themselves after each loading screen. The click SHALL go by where the character is at that moment. In every other place, with less than one minute, and at the highest level in the XP tracker, the button SHALL say what it says today and do the same.

#### Scenario: Paused on the way to another dungeon
- **WHEN** a gold session of 30 minutes with loot from Stratholme is paused, and the player walks into Scholomance
- **THEN** the session is still paused with all it had, the button says "Start", and the line under the bar says "Start saves this session first."
- **AND** a click saves the session under the name Stratholme and begins a new one in Scholomance from 00:00:00

#### Scenario: Out again without a click
- **WHEN** the button says "Start" in Scholomance, and the player leaves or goes back into Stratholme
- **THEN** the button says "Resume" again without the sentence, and Resume goes on with the session

#### Scenario: Login in another dungeon
- **WHEN** a session ran in Stratholme at the logout, and the character is in Scholomance after the next login
- **THEN** the session is paused, and the button says "Start"

#### Scenario: Login in the open world
- **WHEN** a session ran in Stratholme at the logout, the player logs in in a city, presses Resume and later enters Scholomance
- **THEN** Resume goes on with the session, and at the door of Scholomance it is saved and a new one begins

#### Scenario: Paused with less than a minute
- **WHEN** a session of 00:00:40 from Stratholme is paused, and the player walks into Scholomance
- **THEN** the button says "Resume", and a click goes on with the session, which was then last in Scholomance

#### Scenario: Paused with nothing to save
- **WHEN** a session of 10 minutes without loot is paused, and the player walks into another dungeon
- **THEN** the button says "Start" without the sentence, and a click begins a new session and saves nothing
- **AND** after the click the tracker says "Not saved: nothing was counted."

#### Scenario: XP during the pause
- **WHEN** an XP session of level 57 is paused in Stratholme, the character reaches level 58 during the pause, and the player clicks "Start" in Scholomance
- **THEN** the saved session has its old XP and its last level, 57, and the new one begins at level 58 with 0 XP

#### Scenario: Highest level
- **WHEN** an XP session has stopped at the highest level, and the player walks into another dungeon
- **THEN** the button says "Resume" and cannot be pressed, and nothing else is said

#### Scenario: Tracker switched off
- **WHEN** a tracker with a session from Stratholme is switched off, and the player walks into Scholomance and switches it on there
- **THEN** the session was not touched, and the button says "Start"

### Requirement: What the tracker says about it
After a session was saved in one of these two ways, the tracker SHALL say "Your last session was saved." in the line under its bar until five minutes are counted in the new one, and the small form while the player points at it. If there was nothing to save, the reason from "Nothing to save" SHALL stand in its place, just as long. In that line "Start saves this session first." SHALL come first, then what became of the last session, and only then every other note, also the one that gold or XP per hour is shown after one minute. The small form SHALL tell all notes that apply, but never the first of these together with the second. A pause SHALL keep the sentence about the last session. Reset, a login and `/reload` SHALL take it away, and another new session SHALL replace it. None of these sentences SHALL change the size of a window.

#### Scenario: The first five minutes
- **WHEN** a new session has begun because the player entered another dungeon
- **THEN** the number shows "--" and the line says "Your last session was saved.", after a minute the number is there and the line still says so, and once five minutes are counted the sentence goes within 10 seconds

#### Scenario: Small form
- **WHEN** a new session has begun 30 seconds ago, and the player points at the small tracker
- **THEN** it says "Your last session was saved." and "Shown after one minute.", in this order

#### Scenario: Paused in a third dungeon
- **WHEN** the line says "Your last session was saved.", and the player pauses after 2 minutes with loot and walks into another dungeon
- **THEN** the line and the small form say "Start saves this session first." in its place

#### Scenario: The last session had nothing to save
- **WHEN** a new session has begun in another dungeon 30 seconds ago, and nothing was counted in the last one
- **THEN** the line says "Not saved: nothing was counted.", and the small form says this and "Shown after one minute.", in this order
- **AND** once five minutes are counted the sentence goes within 10 seconds

#### Scenario: Reset within the five minutes
- **WHEN** the line says "Your last session was saved.", and the player presses Reset after 3 minutes with loot
- **THEN** it says "Saved to the history.", and after the next Start only what a new session says

#### Scenario: Reload within the five minutes
- **WHEN** the line says "Your last session was saved.", and the player types `/reload`
- **THEN** the session goes on, and the sentence is gone

#### Scenario: Largest text
- **WHEN** the text size is at its maximum, and each of the two sentences appears and goes
- **THEN** both are readable in full, nothing touches, and the window keeps its size

### Requirement: The line in the chat
When a session was saved because the player entered another dungeon, one line SHALL come in the chat about three seconds later: "Baggregate: Your gold session was saved to the history. A new one started in Scholomance.", with "XP" in place of "gold" for the XP tracker, and for both "Baggregate: Your gold and XP sessions were saved to the history. New ones started in Scholomance." It SHALL name the dungeon that was entered, and only trackers whose session was saved. Both trackers SHALL share one line at one door. If they begin anew at two doors within these three seconds, each SHALL have its own line with its own dungeon. After a click on "Start" the line SHALL come at once. It SHALL come with every form of the window and with closed windows.

#### Scenario: Both trackers at one door
- **WHEN** both sessions are saved because the player enters Scholomance, one of them up to two seconds after the other
- **THEN** one line comes and names both

#### Scenario: Two doors within three seconds
- **WHEN** the gold session is saved because the player enters Scholomance, the XP session goes on there with 59 seconds, and is saved two seconds later because the player enters Molten Core
- **THEN** one line says that the new gold session started in Scholomance, and another one that the new XP session started in Molten Core

#### Scenario: Nothing was saved
- **WHEN** a new session begins at a door and nothing was saved
- **THEN** no line comes

#### Scenario: After a click
- **WHEN** the player clicks "Start" in the paused gold tracker in Scholomance and its session is saved
- **THEN** the line about the gold session comes at once

#### Scenario: Reload right after the door
- **WHEN** the player types `/reload` less than three seconds after the door
- **THEN** no line comes, and the saved session is in the history

### Requirement: Every amount in one of the two sessions
Where a new session follows an old one, everything that was counted before it SHALL be in the old one and everything that comes later in the new one, nothing in both and nothing in neither. There SHALL be one exception, the same as at Reset: an item whose price the game has not told yet SHALL be missing in the gold of the old session, which SHALL be marked as incomplete, and SHALL still have its line in the list of loot.

#### Scenario: Added up
- **WHEN** the player loots coins and items in three dungeons one after the other without a click
- **THEN** the gold of the two saved sessions and of the running one is together exactly what one session would have shown

#### Scenario: An item waits for its price
- **WHEN** an item is looted in Stratholme, its price has not come yet, and the player enters Scholomance
- **THEN** the saved session is incomplete, its list of loot has the item with "--", and the item never counts in the new session

#### Scenario: Loot after the loading screen
- **WHEN** the game reports an item that was won in Stratholme only when the player is in Scholomance
- **THEN** it counts for the session of Scholomance

#### Scenario: XP without a name yet
- **WHEN** 60 XP have come right before the door and no message has named their source
- **THEN** they are under Other in the saved session

### Requirement: Sessions from before the update
A session that was running or paused during the update SHALL go on, whatever it holds. If it notes its places, every dungeon that is already among them SHALL count as the one in which it was last, and any other SHALL begin a new session. This SHALL hold until the first dungeon in which it goes on after the update. From then on only that one SHALL count as the last. If it notes no places, because v0.0.7-alpha or an older version has started it or has counted in it, the first dungeon that it meets SHALL count as the one in which it was last. The same SHALL hold after a way back to an older version and forward again. No session SHALL be lost by it, and one that has already mixed two dungeons SHALL stay as it is.

#### Scenario: Updated inside a dungeon
- **WHEN** a session of v0.0.17-alpha runs in Stratholme, and the player updates, types `/reload` in there and later enters Scholomance
- **THEN** it goes on after the update, and at the door of Scholomance it is saved and a new one begins

#### Scenario: Already mixed
- **WHEN** a session of v0.0.17-alpha has 40 minutes in Stratholme and 10 in Scholomance, and the player updates and goes on in either of them
- **THEN** it stays one session, and any other dungeon begins a new one, a third one as well as the other of these two

#### Scenario: No places
- **WHEN** a session of v0.0.7-alpha is paused, and the player updates, resumes it in Stratholme and later enters Scholomance
- **THEN** it goes on in Stratholme, and at the door of Scholomance it is saved and a new one begins

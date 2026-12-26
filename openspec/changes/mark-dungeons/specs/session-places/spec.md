## Purpose

Notes in which open zone, dungeon, raid or battleground the counted time of a session was spent, names the session after the place with the most time, and shows it in both histories, so that a player sees at a glance which sessions were a dungeon run and which were not.

## ADDED Requirements

### Requirement: Time in each place
While a session runs, each tracker SHALL note for its own session how much counted time is spent in which place. A place SHALL be an open zone, a dungeon, a raid or a battleground, told apart by its name and by which of the four it is. However often the player comes back to a place, it SHALL be one place with one time. Time that the session does not count SHALL count for no place. This SHALL work the same while the window of the tracker is small or closed, and the player SHALL NOT have to do anything for it. Anything that the game does not call a dungeon, a raid or a battleground SHALL count as an open zone.

#### Scenario: On the way to a dungeon
- **WHEN** a session runs for 8 minutes in The Barrens and then for 52 minutes in Wailing Caverns
- **THEN** The Barrens has 8 minutes and Wailing Caverns 52

#### Scenario: In and out again
- **WHEN** a session runs for 20 minutes in Wailing Caverns, 5 minutes in The Barrens, and 25 minutes in Wailing Caverns again, in the same or in another run
- **THEN** Wailing Caverns is one place with 45 minutes, and The Barrens has 5

#### Scenario: Death in a dungeon
- **WHEN** the character dies in Wailing Caverns, appears in The Barrens and takes 3 minutes to walk back
- **THEN** those 3 minutes count for The Barrens

#### Scenario: Paused on the way
- **WHEN** the player presses Pause in Wailing Caverns, flies to Orgrimmar for 6 minutes, and presses Resume there
- **THEN** the 6 minutes count for no place, and what comes after them counts for Orgrimmar

#### Scenario: Window closed
- **WHEN** a session runs, its window is closed, and the player goes from The Barrens into Wailing Caverns and out again
- **THEN** both places have the time that was spent in them

#### Scenario: Reload inside
- **WHEN** a session runs in a dungeon and the player types `/reload`
- **THEN** the time before and after it counts for the same dungeon

#### Scenario: Logout inside
- **WHEN** the player logs out in a dungeon during a session, logs in somewhere else and presses Resume
- **THEN** the dungeon keeps its time, and what comes after counts for the place where Resume was pressed

#### Scenario: A zone and a dungeon of the same name
- **WHEN** a session runs for 10 minutes in the open zone Blackrock Depths and for 40 minutes in the dungeon Blackrock Depths
- **THEN** they are two places

#### Scenario: Started at different places
- **WHEN** the player starts the gold tracker in The Barrens, goes into Wailing Caverns and starts the XP tracker there
- **THEN** the gold session has both places, and the XP session only Wailing Caverns

#### Scenario: Highest level in a dungeon
- **WHEN** an XP session stops by itself in a dungeon because the character reaches the highest level, and the player stays there for 20 minutes
- **THEN** the dungeon has the time up to that moment and nothing more

#### Scenario: Tracker switched off
- **WHEN** a session runs in a dungeon, the player switches its tracker off, leaves the dungeon, switches it on again and presses Resume
- **THEN** no time counts between switching off and Resume, and what comes after counts for the new place

### Requirement: The place that names a session
When a session is saved, the addon SHALL name it after the place with the most counted time, wherever Start was pressed. If two have the same time, it SHALL be the one that was entered first. The row, the top of the history and the question before deleting SHALL all name that place. If the game never told a name, it SHALL be the client's word for "Unknown".

#### Scenario: Start at the entrance
- **WHEN** the player presses Start in The Barrens, spends 8 minutes there and 52 in Wailing Caverns, and presses Reset in Orgrimmar right after arriving
- **THEN** the session is named Wailing Caverns

#### Scenario: Mostly questing
- **WHEN** a session has 40 minutes in The Barrens and 30 in Wailing Caverns
- **THEN** it is named The Barrens

#### Scenario: Equally long
- **WHEN** a session has exactly the same time in two places
- **THEN** it is named after the one that was entered first

#### Scenario: Many short stops
- **WHEN** a session of 70 seconds was spent in three zones, none of them for a minute
- **THEN** it is named after the one with the most time

#### Scenario: No name at all
- **WHEN** the game told no name during the whole session
- **THEN** the session is saved, and its name is the client's word for "Unknown"

#### Scenario: The question before deleting
- **WHEN** the player presses the red X of a session that is named after a dungeon or has a plus
- **THEN** the question names the same place as the row, without a sign and without a plus

### Requirement: Signs in both histories
In both histories a sign SHALL stand in front of the name of a session that is named after a dungeon, a raid or a battleground: the small signs with which the game marks the three. A session named after an open zone SHALL have no sign in front. If a dungeon, a raid or a battleground is among the named places of such a session, a plus and the sign of the longest one SHALL follow the name. The best session at the top SHALL show the same as its row. Signs and plus SHALL grow with the text size, SHALL NOT cover a text, and SHALL NOT change the height of the window or of a row.

#### Scenario: Dungeon, raid, battleground
- **WHEN** the history holds a session named after a dungeon, one after a raid and one after a battleground
- **THEN** each has its own sign in front of its name

#### Scenario: Open zone
- **WHEN** a session was spent in open zones only
- **THEN** its row looks as before the update

#### Scenario: Open zone with a dungeon
- **WHEN** a session has 40 minutes in The Barrens and 30 in Wailing Caverns
- **THEN** its row says "The Barrens +" and then shows the sign of a dungeon

#### Scenario: Open zone with a dungeon and a raid
- **WHEN** a session is named after an open zone and names a raid with 20 minutes and a dungeon with 10
- **THEN** after the plus stands the sign of the raid, and no other

#### Scenario: Dungeon with an open zone
- **WHEN** a session has 52 minutes in Wailing Caverns and 8 in The Barrens
- **THEN** its row shows the sign and "Wailing Caverns", without a plus

#### Scenario: A dungeon that is not named
- **WHEN** a session is named after an open zone, and its only dungeon is the fourth longest place or was visited for less than a minute
- **THEN** its row has no plus

#### Scenario: The best session
- **WHEN** the best session is named after a dungeon, or after an open zone with a plus
- **THEN** the top shows its name with the same sign or plus as its row, in the middle of the window

#### Scenario: Incomplete in a dungeon
- **WHEN** a gold session is named after a dungeon and is incomplete
- **THEN** its row has the sign of the dungeon and the mark of an incomplete session

#### Scenario: Scrolling
- **WHEN** sessions with a sign, with a plus and without either are in a long list, and the player scrolls through it and back
- **THEN** each session always has its own sign, its own plus or neither

#### Scenario: Longest names and largest text
- **WHEN** the text size is at its maximum, and the history holds the longest name of a dungeon with a sign and the longest name of a zone with a plus
- **THEN** names, signs and amounts are there in full, nothing overlaps, and all rows have the same width

### Requirement: Naming the places
Pointing at a session SHALL name its places with their time, longest first: the one that names the session, and the next longest with at least a minute, three in all. A dungeon, a raid or a battleground SHALL have its sign in front and behind it the game's word for it in brackets. The time of all other places, and time for which the game told no name, SHALL stand below as "Other places", if it is a minute or more. If the only named place is an open zone, nothing of this SHALL appear, not even "Other places". Times SHALL be full minutes, rounded down, so that together they are never more than the length of the session. What the history told about a session before SHALL stand below the places.

#### Scenario: Dungeon run
- **WHEN** the player points at a session with 52 minutes in Wailing Caverns and 8 in The Barrens
- **THEN** the first line has the sign, "Wailing Caverns (Dungeon)" and 52 minutes, the second "The Barrens" and 8 minutes

#### Scenario: Six zones
- **WHEN** the player points at a session with 21, 14, 9, 3, 2 and 1 minutes in six open zones
- **THEN** it names the first three with their time, and "Other places" with 6 minutes

#### Scenario: One open zone
- **WHEN** a complete gold session was spent in one open zone, and the player points at its row
- **THEN** no tooltip appears

#### Scenario: One open zone and time elsewhere
- **WHEN** the player points at a complete session of 60 minutes with 50 in Westfall, and the other 10 belong to no place or to places with less than a minute each
- **THEN** neither history names a place or says "Other places": the gold history shows no tooltip, and the XP history only what it shows for a session without places

#### Scenario: One dungeon
- **WHEN** a gold session was started in a dungeon and reset there, and the player points at its row
- **THEN** the tooltip has one line, with the sign, the name, the word "Dungeon" in brackets and the time

#### Scenario: A short way to the entrance
- **WHEN** a session has 40 seconds in Westfall and 58 minutes in Deadmines
- **THEN** only Deadmines is named, and nothing says "Other places"

#### Scenario: Incomplete in a dungeon
- **WHEN** the player points at an incomplete gold session that was spent in a dungeon
- **THEN** the place stands first, and below it that some loot was not counted

#### Scenario: Paused time
- **WHEN** a session of 60 counted minutes was paused for two hours in between
- **THEN** the times of its places together are at most 60 minutes

### Requirement: Sessions without places
A session that was saved before the update SHALL keep its name and SHALL have no sign, no plus and no places, also when it is named after a dungeon. The same SHALL hold for a session that was running or paused during the update, or in which an earlier version has counted time: it SHALL be named after the place where Start was pressed, or with the client's word for "Unknown" if the earlier version had not noted that place. Neither SHALL be lost, and the addon SHALL NOT say why the sign is missing.

#### Scenario: Saved before the update
- **WHEN** the history holds a session named Wailing Caverns from before the update
- **THEN** its row and its tooltip look as they did before

#### Scenario: Running during the update
- **WHEN** a session was started in The Barrens with an earlier version, the player updates, resumes it, spends an hour in Wailing Caverns and presses Reset
- **THEN** the session is saved with its full time and amounts, is named The Barrens, and has no sign, no plus and no places

#### Scenario: XP session from v0.0.7-alpha
- **WHEN** an XP session was started in a dungeon with v0.0.7-alpha, which notes no place, and the player updates, resumes it and presses Reset there
- **THEN** it is saved with its full time and amounts under the client's word for "Unknown", without a sign and without places

#### Scenario: The next session
- **WHEN** a session from before the update was reset, and the player presses Start
- **THEN** the new session notes its places

#### Scenario: An earlier version has counted
- **WHEN** a session was started in The Barrens with this version and noted its places, the player installs v0.0.7-alpha, counts 20 minutes with it, and then installs this version again
- **THEN** the session is still in the tracker with its full time and amounts, and after Reset it is named The Barrens and has no sign, no plus and no places

#### Scenario: An earlier version without counting
- **WHEN** a session of this version was paused, the player installs v0.0.7-alpha, does not resume it, and installs this version again
- **THEN** the session has all its places

#### Scenario: Saved sessions in an earlier version
- **WHEN** the history holds sessions with places and the player installs v0.0.7-alpha
- **THEN** that version shows each gold session under the same name, without a sign
- **AND** after the next update signs and places are there again

### Requirement: Places that the game does not tell
If the game hides or does not know where the character is, the addon SHALL NOT raise an error, and the session SHALL go on and be saved like any other. If the game still tells the name of the zone, the time SHALL count for that name as an open zone. Otherwise it SHALL count for no place until the game tells one again.

#### Scenario: Hidden in a battleground
- **WHEN** the game hides in a battleground what kind of place it is, but not the name of the zone
- **THEN** the time counts for that name, without a sign, and gold, XP and time are counted as always

#### Scenario: Everything is hidden
- **WHEN** the game hides both, a session runs on for 10 minutes, and the player then goes to Ashenvale for 30
- **THEN** the session is named Ashenvale, and the 10 minutes belong to no place

#### Scenario: Loading screen
- **WHEN** a session runs, and the player goes from one place to another through a loading screen of 15 seconds
- **THEN** the session counts these 15 seconds, and they belong to neither place

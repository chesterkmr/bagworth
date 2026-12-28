## MODIFIED Requirements

### Requirement: Time in each place
While a session runs, each tracker SHALL note for its own session how much counted time is spent in which place. A place SHALL be an open zone, a dungeon, a raid or a battleground, told apart by its name and by which of the four it is. However often the player comes back to a place, it SHALL be one place with one time. Time that the session does not count SHALL count for no place. Where a session ends because the player enters another dungeon or raid, as `dungeon-sessions` describes, that place SHALL belong to the new session. If the game tells the new place only a moment after a loading screen, the time SHALL count for it from then on, at most three seconds late. This SHALL work the same while the window of the tracker is small or closed, and the player SHALL NOT have to do anything for it. Anything that the game does not call a dungeon, a raid or a battleground SHALL count as an open zone.

#### Scenario: On the way to a dungeon
- **WHEN** a session is started in The Barrens, runs there for 45 seconds and then for 52 minutes in Wailing Caverns
- **THEN** The Barrens has 45 seconds and Wailing Caverns 52 minutes

#### Scenario: On the way from a dungeon
- **WHEN** a session runs for 52 minutes in Wailing Caverns and then for 8 minutes in The Barrens
- **THEN** Wailing Caverns has 52 minutes and The Barrens 8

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
- **WHEN** a session runs, its window is closed, and the player goes from Wailing Caverns into The Barrens and in again
- **THEN** both places have the time that was spent in them

#### Scenario: Reload inside
- **WHEN** a session runs in a dungeon and the player types `/reload`
- **THEN** the time before and after it counts for the same dungeon

#### Scenario: Logout inside
- **WHEN** the player logs out in a dungeon during a session, logs in somewhere else in the open world and presses Resume
- **THEN** the dungeon keeps its time, and what comes after counts for the place where Resume was pressed

#### Scenario: A zone and a dungeon of the same name
- **WHEN** a session runs for 40 minutes in the dungeon Blackrock Depths and then for 10 minutes in the open zone Blackrock Depths
- **THEN** they are two places

#### Scenario: Started at different places
- **WHEN** the player starts the gold tracker in Wailing Caverns, goes out into The Barrens and starts the XP tracker there
- **THEN** the gold session has both places, and the XP session only The Barrens

#### Scenario: Highest level in a dungeon
- **WHEN** an XP session stops by itself in a dungeon because the character reaches the highest level, and the player stays there for 20 minutes
- **THEN** the dungeon has the time up to that moment and nothing more

#### Scenario: Tracker switched off
- **WHEN** a session runs in a dungeon, the player switches its tracker off, leaves the dungeon, switches it on again and presses Resume
- **THEN** no time counts between switching off and Resume, and what comes after counts for the new place

#### Scenario: Two dungeons are two sessions
- **WHEN** a session has run for 40 minutes in Stratholme, and the player goes through Western Plaguelands in 5 minutes into Scholomance
- **THEN** the saved session has Stratholme with 40 minutes and Western Plaguelands with 5, and the new one has only Scholomance

### Requirement: The place that names a session
When a session is saved, by Reset or because a new one begins in another dungeon, the addon SHALL name it after the place with the most counted time, wherever Start was pressed. If two have the same time, it SHALL be the one that was entered first. The row, the top of the history and the question before deleting SHALL all name that place. If the game never told a name, it SHALL be the client's word for "Unknown".

#### Scenario: Start at the entrance
- **WHEN** the player presses Start in The Barrens, spends 45 seconds there and 52 minutes in Wailing Caverns, and presses Reset in Orgrimmar right after arriving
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

#### Scenario: Questing after a dungeon
- **WHEN** a session has 30 minutes in Wailing Caverns, the player leaves and quests in The Barrens for 40 minutes, and presses Reset
- **THEN** it is one session, named The Barrens

## MODIFIED Requirements

### Requirement: Naming the places
Pointing at a session SHALL name its places with their time, longest first: the one that names the session, and the next longest with at least a minute, three in all. A dungeon, a raid or a battleground SHALL have its sign in front and behind it the game's word for it in brackets. The time of all other places, and time for which the game told no name, SHALL stand below as "Other places", if it is a minute or more. If the only named place is an open zone, no place SHALL be named, and not "Other places" either. Times SHALL be full minutes, rounded down, so that together they are never more than the length of the session. What else the history tells about a session SHALL stand below the places. In the gold history every session SHALL have a tooltip: below its places, if any are named, its second value, its notes, with a second value what `auction-credit` says about it, and at its end what a click on it does. A gap SHALL stand between any two of these parts that are there. While the list of loot is open where a tooltip of the gold history hangs, on the right of its rows, the tooltip SHALL hang on their left instead.

#### Scenario: Dungeon run
- **WHEN** the player points at a session with 52 minutes in Wailing Caverns and 8 in The Barrens
- **THEN** the first line has the sign, "Wailing Caverns (Dungeon)" and 52 minutes, the second "The Barrens" and 8 minutes

#### Scenario: Six zones
- **WHEN** the player points at a session with 21, 14, 9, 3, 2 and 1 minutes in six open zones
- **THEN** it names the first three with their time, and "Other places" with 6 minutes

#### Scenario: One open zone
- **WHEN** a complete gold session without a second value was spent in one open zone, and the player points at its row
- **THEN** the tooltip has one line, "<Click to show loot>"

#### Scenario: One open zone and time elsewhere
- **WHEN** the player points at a complete session of 60 minutes with 50 in Westfall, and the other 10 belong to no place or to places with less than a minute each
- **THEN** neither history names a place or says "Other places": the gold history shows its other lines, and the XP history only what it shows for a session without places

#### Scenario: One dungeon
- **WHEN** a gold session was started in a dungeon and reset there, and the player points at its row
- **THEN** the first line of the tooltip has the sign, the name, the word "Dungeon" in brackets and the time, and no other place is named

#### Scenario: A short way to the entrance
- **WHEN** a session has 40 seconds in Westfall and 58 minutes in Deadmines
- **THEN** only Deadmines is named, and nothing says "Other places"

#### Scenario: Incomplete in a dungeon
- **WHEN** the player points at an incomplete gold session that was spent in a dungeon
- **THEN** the place stands first, and below it that some loot was not counted

#### Scenario: Paused time
- **WHEN** a session of 60 counted minutes was paused for two hours in between
- **THEN** the times of its places together are at most 60 minutes

#### Scenario: Everything at once
- **WHEN** the player points at an incomplete gold session with a dungeon, a zone and a second value
- **THEN** the tooltip has, with gaps between them, both places, "Auction Value per Hour", that some loot was not counted, the sentence about auction prices with the credit, and "<Click to show loot>"

#### Scenario: Its loot is open
- **WHEN** the loot of a session is open and the player points at the row of this session
- **THEN** the last line says "<Click to hide loot>"

#### Scenario: The list of loot beside the history
- **WHEN** the list of loot opens to the right of the gold history with a click on a row, and the player then points at other rows
- **THEN** the tooltip hangs on the left of the rows, from the moment of the click on, and covers nothing of the list
- **AND** once the list is closed, or stands to the left of the history, above it or below it, the tooltip hangs on the right as before

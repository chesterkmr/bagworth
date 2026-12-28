## MODIFIED Requirements

### Requirement: Sessions that are not saved
The addon MUST NOT save a session with less than one minute of counted time, or one in which nothing was looted. It SHALL save every other one, whatever its loot is worth: with coins, with an item, also one that no vendor buys, or with an item whose price is still missing. Loot that could not be counted at all, such as that of a hidden message, SHALL NOT count as looted here. Auction prices SHALL play no part in it. An item that no vendor buys is known only from the list of loot: from its line, or, if v0.0.14-alpha or an older version has looted it and left it waiting for its price, from the mark that loot from before the update is not listed. Without either, because such a version has counted it or the saved list was damaged, it SHALL NOT count as looted. Reset SHALL clear a session that is not saved and say why it was not saved.

#### Scenario: Too short
- **WHEN** a session has 00:00:59 of counted time and 5 silver, and the player presses Reset
- **THEN** the session is cleared and the history does not change
- **AND** the tracker says "Not saved: under one minute."

#### Scenario: Just long enough
- **WHEN** a session has 00:01:00 of counted time and 5 silver, and the player presses Reset
- **THEN** the history has a new entry

#### Scenario: No loot
- **WHEN** a session has 00:20:00 of counted time and nothing was looted, and the player presses Reset
- **THEN** the session is cleared and the history does not change
- **AND** the tracker says "Not saved: nothing was counted."

#### Scenario: Too short and nothing counted
- **WHEN** a session has 00:00:10 of counted time and nothing was looted, and the player presses Reset
- **THEN** the tracker gives one reason, "Not saved: under one minute."

#### Scenario: Only loot without its price
- **WHEN** a session has 00:05:00 of counted time, the price of its only looted item is still missing, and the player presses Reset
- **THEN** the history has a new entry with 0 copper per hour, marked as incomplete, and its loot has the line of that item with "--"
- **AND** the tracker says "Saved to the history."

#### Scenario: Only hidden loot
- **WHEN** a session has 00:05:00 of counted time, the game hid the message about its only loot, and the player presses Reset
- **THEN** the history does not change, and the tracker says "Not saved: nothing was counted."

#### Scenario: Less than 1 copper per hour
- **WHEN** a session has 08:00:00 of counted time and 4 copper, and the player presses Reset
- **THEN** the history has a new entry with 0 copper per hour, its loot has the line with 4 copper, and the tracker says "Saved to the history."

#### Scenario: Only loot that no vendor buys
- **WHEN** a session has 00:20:00 of counted time, the player has looted three items that no vendor buys and no coins, and presses Reset
- **THEN** the history has a new entry with 0 copper per hour, its loot has the three lines, and the tracker says "Saved to the history."

#### Scenario: An older version left an item waiting
- **WHEN** v0.0.14-alpha has looted only an item that no vendor buys and left it waiting for its price, the player updates, and presses Reset after 00:20:00 of counted time
- **THEN** the history has a new entry with 0 copper per hour, its loot says that loot from before the update is not listed, and the tracker says "Saved to the history."

#### Scenario: Nothing looted before the update
- **WHEN** a session of v0.0.14-alpha has 00:20:00 of counted time and nothing was looted in it, the player updates and presses Reset
- **THEN** the history does not change, and the tracker says "Not saved: nothing was counted."

#### Scenario: The same loot with and without auction prices
- **WHEN** that session is played without auction prices, with them, and while they keep failing
- **THEN** it is saved each time with the same row, and only with them its tooltip has "Auction Value per Hour"

#### Scenario: Too short with loot that no vendor buys
- **WHEN** a session has 00:00:59 of counted time and only an item that no vendor buys, and the player presses Reset
- **THEN** the history does not change, and the tracker says "Not saved: under one minute."

### Requirement: What Reset tells
After Reset the gold tracker SHALL say in the line under its bar what became of the session: "Saved to the history.", or the reason why not. There SHALL be one reason only, the first of these that applies: "Not saved: under one minute.", "Not saved: nothing was counted." The line SHALL take the place of every note of the session. It SHALL stay until the player presses Start, whatever happens to the window or the history until then, and SHALL be gone after logging out and after a reload.

#### Scenario: Saved
- **WHEN** a session has 00:30:00 of counted time and 1 gold, and the player presses Reset
- **THEN** the tracker says "Saved to the history."

#### Scenario: The session had notes of its own
- **WHEN** the tracker says that some loot could not be counted, or explains the share of group coins, and the player presses Reset after 5 minutes with 10 silver
- **THEN** that note is gone, and the tracker says "Saved to the history."

#### Scenario: Group share in a session that is too short
- **WHEN** the first share of group coins was counted after 20 seconds, and the player presses Reset after 40 seconds
- **THEN** the tracker says "Not saved: under one minute." and nothing about the share

#### Scenario: Until the next Start
- **WHEN** the tracker says what became of the session, and the player closes and opens it, changes the text size and switches colorblind mode on
- **THEN** it still says so, until the player presses Start

#### Scenario: Reload or logout
- **WHEN** the tracker says what became of the session, and the player types `/reload` or logs out and in, and opens the tracker
- **THEN** the line is empty

#### Scenario: Saved while the history is open
- **WHEN** the history is open and the player resets a session that is worth saving
- **THEN** its entry appears in the list and lights up, and the tracker says "Saved to the history."

#### Scenario: Not saved while the history is open
- **WHEN** the history is open and the player resets a session of 41 seconds
- **THEN** the history does not change and nothing in it lights up, and the tracker says why

#### Scenario: Deleted afterwards
- **WHEN** the tracker says "Saved to the history." and the player deletes that session from the history
- **THEN** the tracker keeps saying what Reset did, until the next Start

### Requirement: What an entry shows
Each entry SHALL show the date on which the session was started, the place that names it as `session-places` describes, its counted length, its gold per hour and the name of the character. Gold per hour SHALL be rounded as in the tracker: down to full silver from 1 gold up. If it is less than 1 copper, the entry SHALL say 0 copper.

#### Scenario: Zone changed during the session
- **WHEN** the player presses Start in Westfall, spends 5 minutes there and 25 in Duskwood, and presses Reset
- **THEN** the entry shows Duskwood

#### Scenario: Session over several days
- **WHEN** a session is started on Monday, continued on Tuesday in another zone for a longer time, and reset on Tuesday
- **THEN** the entry shows Monday's date and the zone of Tuesday

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and an entry earned 12,345 gold 67 silver 89 copper per hour
- **THEN** it shows 12,345 gold 67 silver, with letters instead of coin icons and nothing cut off

#### Scenario: Less than 1 copper per hour in a row
- **WHEN** a session of 02:00:00 with 1 copper was saved
- **THEN** its row says 0 copper, in the column of the smaller coins, and so does the question before deleting it

### Requirement: The best session
The history SHALL show the saved session with the highest gold per hour above the list, with its gold per hour, zone, date, length and character. Every saved session SHALL count, however short and whichever character it belongs to. If it is incomplete, it SHALL be marked there as well. Each entry in the list SHALL have a bar whose length compares its gold per hour with the best one, but never shorter than 3 in a hundred. While the best one has 0 copper per hour, every bar SHALL have that least length.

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
- **WHEN** two sessions share the highest gold per hour, and it is 1 copper or more
- **THEN** the one started later is shown above the list, and both have the full bar of the best

#### Scenario: Best session deleted
- **WHEN** the player deletes the best session
- **THEN** the next best one takes its place, and all bars are measured against it

#### Scenario: Only sessions with 0 copper per hour
- **WHEN** the history holds nothing but sessions with 0 copper per hour, and the player opens it
- **THEN** 0 copper stands on top with the session that was started last, every row has the shortest bar in the color of the best, and no error appears

## Purpose

Lists every coin and item that a farming session brought in, each with its time and its value, for the running session and for the last sessions in the gold history, without ever changing an amount.

## ADDED Requirements

### Requirement: Every income has its line
While a gold session runs, the addon SHALL note a line for each message with which the game reports coins or an item that the tracker counts: the time of the message, what it was, how many, and what it is worth. What the tracker does not count SHALL have no line. The addon SHALL NOT join lines, and SHALL keep them in the order in which the game reported them, also when several have the same time or the clock of the game jumps back.

#### Scenario: One body
- **WHEN** a session runs and the player loots 2 silver 14 copper, 2 Silk Cloth and a sword from one body in the same second
- **THEN** the list has three lines with the same time, in the order of the messages

#### Scenario: The same item twice
- **WHEN** the player loots 2 Silk Cloth and a second later 3 Silk Cloth
- **THEN** the list has two lines, "x3" above "x2"

#### Scenario: Share of a group
- **WHEN** another member of the group loots a body, and the game reports that member's item and the player's share of 2 silver
- **THEN** the list has one new line, "Coins, your share" with 2 silver

#### Scenario: Not counted
- **WHEN** the player buys an item, gets 50 silver from a quest, or loots while the session is paused
- **THEN** the list has no new line

#### Scenario: Hidden message
- **WHEN** the game hides a loot message from the addon
- **THEN** the list has no line for it, and the tracker says that some loot could not be counted

### Requirement: The amounts come first
The coins, the items, Total, gold per hour, what Reset saves and the best session SHALL be exactly the same with the list and without it, whatever is in the list, however long it is, and whatever TSM answers. The addon SHALL never work out an amount from the lines. If something about a line or about the list goes wrong, the player SHALL lose lines at most, never an amount and never a session, and Reset SHALL work.

#### Scenario: More lines than are kept
- **WHEN** a session has 1,500 incomes and the player presses Reset
- **THEN** the saved session has the gold per hour of all 1,500

#### Scenario: Damaged list
- **WHEN** the saved list of the running session cannot be read in part or as a whole after a login
- **THEN** the session is there with its time, coins and items, the lines that can be read are listed, and Pause, Resume and Reset work

#### Scenario: Damaged list in the history
- **WHEN** the list of a saved session cannot be read and the player clicks its row
- **THEN** the window opens with the sums of the session and says that there is no list, and no error appears

#### Scenario: A price that comes late
- **WHEN** the line of an item is no longer kept because 1,000 newer ones came, and only then its price arrives
- **THEN** the item is added to the amounts in full, once

### Requirement: What a line shows
A line SHALL show the time with seconds, the icon, the name, from two on the count, and the value of all of them together. For coins the name SHALL be "Coins", or "Coins, your share" for a share of group coins, both in gold. The name of an item SHALL have the color of its quality, and white while the player points at the line. A name that is too long SHALL be cut with "...", and a count or a value SHALL never be cut. An item that no vendor buys SHALL say "No sell price", in the words of the game, and never a zero. Pointing at the line of an item SHALL show the game's own tooltip of that very item, and pointing at coins only the light strip. A click on a line SHALL do nothing.

#### Scenario: Several of one item
- **WHEN** the player loots 3 of an item worth 1 silver 50 copper each
- **THEN** its line says "x3" and 4 silver 50 copper

#### Scenario: No vendor price
- **WHEN** the player loots a quest item that no vendor buys
- **THEN** its line says "No sell price"

#### Scenario: Pointing at an item
- **WHEN** the player points at the line of a cloak "of the Owl"
- **THEN** the game's tooltip shows this cloak with its values, beside the window

#### Scenario: Long name
- **WHEN** an item has a longer name than the column has room for, and there are 12 of it
- **THEN** the name ends with "...", and "x12" and the value are there in full

#### Scenario: Color of a quality changed
- **WHEN** the player changes the color of a quality in the options of the game while the list is open
- **THEN** the names and frames of these items follow at once

### Requirement: An item whose price is not there yet
A line SHALL come at once, with the time of the message, also if the game has not told the price of the item yet. Until then it SHALL say "Loading..." in place of its value, and the sums on top SHALL be pale. When the price arrives, only this line and the sums SHALL change. That SHALL hold after a pause, after `/reload` and after a login in between too. In a saved session an item whose price never came SHALL have "--" in place of its value.

#### Scenario: Three lines wait for one item
- **WHEN** the player loots the same unknown item three times, 1, 2 and 1 of it, and then its price of 4 silver arrives
- **THEN** the three lines say 4 silver, 8 silver and 4 silver, each with the time of its own message, and the items line of the tracker has grown by 16 silver

#### Scenario: A new level in between
- **WHEN** the player loots an unknown item, reaches a new level, loots the same item again, and the price arrives
- **THEN** both lines have their value, and both items are counted once

#### Scenario: Login in between
- **WHEN** the player logs out while a line says "Loading...", and logs in again
- **THEN** the line still says so until the price arrives, and then has its value, although the session is paused

#### Scenario: Reset before the price
- **WHEN** the player presses Reset while the price of an item is missing, and later clicks the saved session
- **THEN** the line of that item has "--", the sum on top is without it, and "Incomplete" stands there

### Requirement: Opening and closing the list
The large gold tracker SHALL have a small button with the picture of a list in front of "Total". A click SHALL open the window "Loot of This Session" with the loot of the running or paused session, and close it if it shows that already. While it shows that, the button SHALL look pressed in, with a gold frame. Pointing at the button SHALL say "Loot of This Session", "Every coin and item, with the time on your computer's clock.", and what the click does. The small form SHALL have no such button. The window SHALL also close with its X and with Escape, make the sounds of the history, stay open when the bags or the tracker close, and be closed after a login and `/reload`. All of it SHALL work in a fight, with no blocked action.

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

### Requirement: Loot of a saved session
A click with the left button on a session in the gold history SHALL open the same window with the loot of that session, and close it if it shows that already. A click on another session SHALL show that one instead. The row whose loot is shown SHALL stay lit. The window SHALL show the sum of the session, its place with its sign, its day, its length, its character and "Incomplete" as the history does. A drag that begins on a row SHALL move the history and SHALL NOT open anything. The X of a row SHALL go on to delete and SHALL NOT open the list. Sessions of the XP history SHALL take no clicks.

#### Scenario: From row to row
- **WHEN** the player clicks one saved session, then another one, and then that one again
- **THEN** the list opens, shows the other session with its row lit, and closes

#### Scenario: Drag on a row
- **WHEN** the player drags the gold history by one of its rows and lets go above the same row
- **THEN** the window has moved and no list has opened

#### Scenario: Deleting the session that is shown
- **WHEN** the list shows a saved session and the player deletes that session
- **THEN** the list closes without a sound

#### Scenario: Deleting another one
- **WHEN** the list shows a saved session and the player deletes another one
- **THEN** the list stays as it is

### Requirement: Start, Reset and switching off with the list open
While the window shows the running session, it SHALL say "Running" or "Paused" and when the session was started. If the player presses Reset, it SHALL go on to show the same loot as that of the saved session, or, if nothing was saved, "No session. Start in the gold tracker begins one." While it says that, Start SHALL begin a new list in it. While it shows a saved session, Start, Pause and Reset SHALL change nothing in it. When the gold tracker is switched off, the window SHALL close without a sound, whatever it shows.

#### Scenario: Reset that saves
- **WHEN** the list shows the running session and the player presses Reset after 10 minutes with loot
- **THEN** the lines stay, place, day, length and character stand on top, the button in the tracker is no longer pressed in, and the row of this session in an open history is lit

#### Scenario: Reset that saves nothing
- **WHEN** the list shows the running session and the player presses Reset after 40 seconds
- **THEN** the list is empty and says that there is no session, and the tracker says "Not saved: under one minute."

#### Scenario: Switched off
- **WHEN** the list shows a saved session and the player switches the gold tracker off
- **THEN** the list and the gold history close

### Requirement: Newest first, and nothing moves while reading
The newest line SHALL stand on top, and the window SHALL open at the top. New lines SHALL come in at the top and light up briefly only while the list is at its top and the mouse is not on it. Otherwise they SHALL wait: the list SHALL stay exactly as it is, with the line that is pointed at and its tooltip, "3 new" with an arrow SHALL stand above the list, and the sums on top SHALL go on. A click on "3 new" SHALL go to the top and let the waiting lines in. They SHALL also come in as soon as the list is at its top and the mouse has left it. While the list has no line, nothing in it could move, so new lines SHALL come in at once, also with the mouse on it. No column SHALL get narrower while the window is open.

#### Scenario: Reading a tooltip
- **WHEN** the player points at a line in the list, and 2 silver and an item are looted
- **THEN** line, tooltip and strip stay where they are, "2 new" appears, and the sums have grown
- **AND** when the mouse leaves the list, both lines come in and light up, and "2 new" is gone

#### Scenario: Scrolled down
- **WHEN** the player has scrolled down, moves the mouse away, and three incomes come
- **THEN** the list does not move and "3 new" stands above it
- **AND** a click on it shows the top of the list with the three lines

#### Scenario: The mouse on an empty list
- **WHEN** the list says "Nothing looted yet." with the mouse on it, and 2 silver are looted
- **THEN** the line comes in at once and lights up, and nothing says "1 new"
- **AND** when an item is looted after that with the mouse still on the list, it waits, and "1 new" appears

#### Scenario: Reset while lines wait
- **WHEN** "3 new" stands above the list and the player presses Reset
- **THEN** the saved session has these three lines, and the list shows them

### Requirement: The time in the list
The time SHALL be that of the player's computer, with 24 hours or with AM and PM as the player has set the clock of the game, also in "Started", and SHALL follow at once when that setting changes. While all lines are from one day, the list SHALL NOT name it. Otherwise each day SHALL have a line of its own above its lines.

#### Scenario: Twelve hours
- **WHEN** the clock of the game is set to 12 hours and the player opens the list
- **THEN** the lines and "Started" have times such as 02:05:12 PM

#### Scenario: Over midnight
- **WHEN** a session has loot from before and after midnight
- **THEN** a line with the new day stands on top, and one with the old day above the first line from before midnight

#### Scenario: Midnight with the list open
- **WHEN** the list is at its top without the mouse on it, all lines are from today, and the first loot comes after midnight
- **THEN** it comes in with the line of the new day above it, and the old day gets its line

### Requirement: The last 1,000 lines
A session SHALL keep its last 1,000 lines. From the 1,001st on the oldest one SHALL go, and the window SHALL say below the list: "Only the last 1,000 are listed. The sum counts all."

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
Only 20 saved sessions of all characters together SHALL keep their list. When another one with a list is saved, the one of the other 20 that stands lowest in the gold history SHALL lose its list. It SHALL keep everything else, and its window SHALL say: "No list any more. Only the last 20 sessions keep theirs. The sum stays." Deleting a session SHALL delete its list, and SHALL NOT bring back another one.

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
Sessions that were saved before the update SHALL stay as they are, and their window SHALL say: "No list for this session. It was saved before Baggregate kept one." A session that was running or paused during the update SHALL go on with its time and amounts and list what is looted from then on, and the window SHALL say: "Loot before the update is not listed. The sum counts it." The same SHALL hold if an older version of the addon has counted loot in between. If a session has only such loot, this sentence SHALL stand in the middle of the empty list.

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
Where there is no line, a sentence SHALL stand in the middle of the list: for a session without loot so far "Nothing looted yet.", without a session "No session. Start in the gold tracker begins one." The number on top SHALL be "--" only without a session. At most one note SHALL stand below the list, the first that applies: that only the last 1,000 are listed, that loot before the update is not listed, that TSM was off for some of the loot. Notes and sentences SHALL NOT change the size of the window.

#### Scenario: Just started
- **WHEN** the player presses Start and opens the list
- **THEN** it says "Nothing looted yet.", and the sum on top is zero copper

#### Scenario: Two notes
- **WHEN** a session was running during the update and has more than 1,000 lines since then
- **THEN** the window says only that the last 1,000 are listed

### Requirement: An item after a login
The list SHALL show items that the game has not loaded yet with their icon, count and value, and "Loading..." in place of the name, until the game tells it. Then the name SHALL come by itself, in the language of the game and in the color of its quality.

#### Scenario: Old session right after a login
- **WHEN** the player logs in and at once opens the loot of a session from last week
- **THEN** every line has its icon, count and value, and missing names appear without a click

### Requirement: Where the list opens
Until the player has dragged it, the list SHALL open beside the window it was opened from, on the side with more room and with the upper edges in line, by the same rules as the histories, and past the addon's other windows, the price row and the bags as long as there is room. The other windows SHALL treat it as one more window of the addon. Once dragged, it SHALL open where the player left it. It SHALL be draggable by its lines too.

#### Scenario: Beside the tracker
- **WHEN** only the gold tracker is open, at the left edge of the screen, and the player opens the list for the first time
- **THEN** it stands to the right of the tracker, with the upper edges in line

#### Scenario: Beside the history
- **WHEN** the gold tracker and the gold history stand side by side and the player clicks a saved session
- **THEN** the list opens beyond the history and covers neither, if the screen has room for it there

#### Scenario: Dragged
- **WHEN** the player drags the list by one of its lines, closes it, types `/reload` and opens it again
- **THEN** it opens where it was left

### Requirement: Readable for every player
With every text size, with colorblind mode on and with sums of more than 100,000 gold, every line and every sum in the list SHALL be readable in full, apart from names that are too long. Both SHALL be followed at once while the window is open.

#### Scenario: Largest text in colorblind mode
- **WHEN** the text size is at 200%, colorblind mode is on and a line is worth 123,456 gold 78 silver 90 copper
- **THEN** the value is there in full with letters in place of coins, and touches nothing

### Requirement: Looting stays quick
The list SHALL NOT make the game stutter while the player loots, with 1,000 lines, with the window open or closed.

#### Scenario: Many bodies at once
- **WHEN** a session has 1,000 lines, the list is open at its top, and the player loots ten bodies in a few seconds
- **THEN** all lines come in, and the picture does not halt longer than with the list closed

## ADDED Requirements

### Requirement: The order of the page Baggregate
From the top down the page SHALL have, without a heading, Text Size with its preview and Window positions, under the heading "Bags" the row "Price row", Item signs and Item highlight with its preview, and under the heading "Trackers of This Character" Gold tracker, below it and further to the right TradeSkillMaster (TSM), and XP tracker. There SHALL be no heading "All Windows". Everything on the page SHALL be in sight without scrolling.

#### Scenario: In sight
- **WHEN** the player opens the page
- **THEN** all eight settings, both previews and both headings are there in this order without scrolling

### Requirement: The switch for TSM in the gold tracker
Below "Gold tracker" the page Baggregate SHALL have the switch "TradeSkillMaster (TSM)", smaller and further to the right, because it belongs to that tracker. It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for this character. Pointing at it SHALL say what the second value is, that soulbound items, gray items and items without a TSM price count at their vendor price, that the cut of the auction house is not taken off, that each price is kept as it was when the item was looted, and that the best session always goes by the vendor price.

While TSM cannot give prices, it SHALL be gray with the same reason beside it as the switch on the page "Price Row", and while the gold tracker is off, gray without a note. Then its tick SHALL still show the choice of the player, pointing SHALL still show the tooltip, and a click SHALL do nothing and make no sound. The addon SHALL never change the choice by itself. Neither of the two switches for TSM SHALL change the other.

#### Scenario: Switching beside an open tracker
- **WHEN** page, tracker and list are open with TSM, and the player clicks the box or its label
- **THEN** the second value goes from tracker and list at once, with the sound of the other boxes, and the price row stays as it is

#### Scenario: Not installed
- **WHEN** a player without TSM opens the page and clicks the box and its label
- **THEN** the box is gray with its tick, the note says "TradeSkillMaster is not installed.", and the clicks do nothing and make no sound

#### Scenario: Gold tracker off
- **WHEN** the player switches the gold tracker off while TSM has prices
- **THEN** the switch below it is gray at once without a note, and usable again with the same tick when the tracker is on again

#### Scenario: Gold tracker off and TSM missing
- **WHEN** the gold tracker is off and TSM is not installed
- **THEN** the switch is gray and has no note, because the row above says why

#### Scenario: Usable again
- **WHEN** the player had switched it off, removes TSM, opens the page, and installs TSM with its prices again
- **THEN** it is gray without a tick the first time, and usable without a tick afterwards

## MODIFIED Requirements

### Requirement: The page Baggregate and the ways to it
The game's options SHALL have a page Baggregate under AddOns. `/baggregate options` and a right-click on the entry at the minimap SHALL open it as well. In a fight these two, and "Options" in the menu of the gear, SHALL NOT open a page but write "Baggregate: You can't do that while in combat" into the chat, in the game's own words, and no page SHALL open by itself later. Its row "Price row", the first one under the heading "Bags", SHALL have a button that leads to the page of the price row. The page SHALL look like a page of the game. Its text SHALL NOT follow any text size. The search in the game's options does not find its settings.

#### Scenario: By command
- **WHEN** the player types `/baggregate options` outside a fight
- **THEN** the game's options open at the page Baggregate

#### Scenario: To the price row
- **WHEN** the player looks for "Open with the bags" on the page and clicks the button in the row "Price row"
- **THEN** the page "Price Row" opens, which has it

#### Scenario: In a fight
- **WHEN** the player uses one of these ways during a fight
- **THEN** the chat says that it cannot be done in combat, nothing opens, and nothing opens when the fight ends

#### Scenario: A fight starts while the page is open
- **WHEN** the page is open and a fight starts
- **THEN** the page stays open and every setting on it still works, with no blocked action

### Requirement: A tracker that is switched off
When the player switches a tracker off, a running session SHALL be paused exactly as with Pause and kept, its window SHALL close, and its entry in the menu of the gear SHALL disappear. While it is off, nothing SHALL be counted for it and nothing SHALL open its window, also after logging in. Its history SHALL close as well, without a question, with the gold tracker the list of loot too, and nothing SHALL open them. What it holds SHALL be kept. The other tracker and the other history SHALL stay as they are. `/baggregate tracker` and `/baggregate xp` SHALL then say in the chat that this tracker is switched off and how to switch it on. The other requirements about a tracker and its history hold while the tracker is switched on.

#### Scenario: With a running session
- **WHEN** a gold session with 5 silver runs and the player switches the gold tracker off, loots 3 silver and switches it on again
- **THEN** the session is paused with 5 silver and the time it had when it was switched off
- **AND** after Resume it goes on from there

#### Scenario: Window as it was
- **WHEN** the gold tracker is open and small where the player has dragged it, and the player switches it off and on again
- **THEN** it is open and small in the same place, and no other window has moved

#### Scenario: Closed window
- **WHEN** the window of a tracker is closed and the player switches it off and on again
- **THEN** its entry is back in the menu of the gear and its window stays closed

#### Scenario: Price arrives after switching off
- **WHEN** the price of an item looted in the session arrives after the gold tracker was switched off
- **THEN** the item is counted in the paused session, once

#### Scenario: XP without a name yet
- **WHEN** XP has come whose source the game has not named yet, and the player switches the XP tracker off
- **THEN** it is counted as Other, once, and XP that comes later is not counted

#### Scenario: Level reached while off
- **WHEN** the XP tracker is off with a paused session, the character gains XP and reaches the next level, and the player switches it on and presses Resume
- **THEN** none of that XP is in the session, and it counts on from there

#### Scenario: History open
- **WHEN** the history of a tracker is open, asks whether to delete a session, and the player switches that tracker off
- **THEN** history and question close, and nothing is deleted

#### Scenario: The other history
- **WHEN** both histories are open and the player switches the gold tracker off
- **THEN** the gold history closes and with it the list of loot, and the XP history stays open where it is
- **AND** the other way round, switching the XP tracker off closes only the XP history

#### Scenario: Login with a tracker off
- **WHEN** a tracker was open with a session and was switched off, and the player logs out and in
- **THEN** its window does not open, and it is switched off with its session paused

#### Scenario: Command while off
- **WHEN** the gold tracker is off and the player types `/baggregate tracker`
- **THEN** nothing opens, and the chat says "Baggregate: The gold tracker is switched off. Switch it on again with /baggregate options."

#### Scenario: The menu of the gear
- **WHEN** the player switches the XP tracker off and clicks the gear
- **THEN** the menu has "Gold tracker" and "Options"
- **AND** with both off, a click on the gear opens the page "Price Row" at once

### Requirement: Settings count at once and are kept
Each choice on the page SHALL count at once and be kept after logging out. Item signs, Item highlight and Text Size SHALL count for all characters of the account, Gold tracker, TradeSkillMaster (TSM) in the gold tracker and XP tracker for the character that is played. Until the player chooses something, the items have their signs, the highlight is Glow, both trackers and TSM in the gold tracker are on and Text Size is Same as the game. A saved choice that the addon does not know SHALL count as that default.

#### Scenario: After the update
- **WHEN** a player with sessions, history, dragged trackers and choices on the page installs this version and changes nothing on the page
- **THEN** item signs, highlight, text size, price row, trackers and histories are as before, and with TSM and its prices the gold tracker has the second value

#### Scenario: Another character
- **WHEN** the player chooses White frame, switches Item signs, the gold tracker and TSM in it off, and logs in with another character
- **THEN** the highlight is White frame there, the items have no signs, and the gold tracker and TSM in it are on

#### Scenario: An earlier version in between
- **WHEN** the player makes choices on the page, installs v0.0.5-alpha, which does not know them, and then this version again
- **THEN** the choices count again
- **AND** a tracker that is off here and has counted there keeps what it counted, and its session is paused

### Requirement: Text size of our windows
Text Size SHALL offer Same as the game, Small, Medium, Large, Extra Large, Huge and Gigantic, in the words and sizes of the game's own setting. The letters of the price row, the menu of its gear, both trackers, both histories and the list of loot SHALL have the chosen size instead of the game's, and what is open SHALL follow at once, trackers, histories and list with their upper left corners in place, as they do when the game's setting changes. Where another requirement speaks of the text size, it means the game's while Same as the game is chosen, and the chosen one otherwise. Tooltips and the boxes that ask SHALL stay as the game draws them.

#### Scenario: Ours instead of the game's
- **WHEN** the game's text is at 200% and the player chooses Medium
- **THEN** our windows look as they do when the game's text is at 100%

#### Scenario: The game's setting changes
- **WHEN** the player has chosen Large and then changes the game's text size
- **THEN** our windows stay as they are
- **AND** with Same as the game they follow at once

#### Scenario: Open windows
- **WHEN** the price row, both trackers, both histories and the list of loot are open and the player chooses Gigantic
- **THEN** all six are larger at once, and no label or amount is cut off, apart from long names of items in the list

### Requirement: Reset Position
Reset Position SHALL put the price row without an open bag back to the middle, for all characters, and the trackers, both histories and the list of loot of this character to where they open when they were never dragged. It SHALL first ask "Reset the window positions?" in the game's own box, each time, and name the list of loot among what loses its place. Windows that are open SHALL stay open and move at once, closed ones SHALL stay closed, and small ones small. The old places SHALL NOT come back after `/reload` or logging in. Above the bags the row has no place to choose, so nothing changes there. While no window has ever been moved, the button SHALL be gray and say so.

#### Scenario: Open windows
- **WHEN** no bag is open, the price row, both trackers, both histories and the list of loot were dragged and are open, and the player confirms
- **THEN** each stands where it opens when it was never dragged, and none covers another as long as there is room

#### Scenario: Each history beside its tracker
- **WHEN** only the XP tracker and the XP history are open, both were dragged, and the player confirms
- **THEN** the XP history stands beside the XP tracker, with the upper edges in line

#### Scenario: Closed windows
- **WHEN** a tracker was dragged and is closed, and the player confirms and opens it
- **THEN** it opens where it opens when it was never dragged

#### Scenario: Cancel
- **WHEN** the box asks and the player clicks Cancel or presses Escape
- **THEN** nothing moves, and the options stay open

#### Scenario: Reload afterwards
- **WHEN** the player confirms and types `/reload` or logs out and in
- **THEN** no window is back at the place it was dragged to

#### Scenario: A tracker that is off
- **WHEN** a tracker that was dragged is switched off, and the player confirms and switches it on again
- **THEN** it opens, if it was open before, where it opens when it was never dragged

#### Scenario: Nothing moved
- **WHEN** no window was ever dragged, or only the old bag panel to another side of the bags, or the button was just used
- **THEN** the button is gray, and pointing at it says "You have not moved any window."

#### Scenario: The list beside the window it came from
- **WHEN** the gold tracker, the gold history and the loot of a saved session are open, all were dragged, and the player confirms
- **THEN** the history stands beside the tracker and the list beside the history, as long as there is room

### Requirement: Defaults
Defaults on the page SHALL set Item signs, Item highlight and Text Size back for all characters, and switch both trackers and TSM in the gold tracker on for this one. It SHALL first ask "Reset the settings on this page?" in the game's own box, each time. The settings of the page "Price Row", places of windows, sessions, both histories, the lists of loot and what is noted about left over items SHALL stay. "All Settings" of the game's options SHALL do the same, for both our pages, without a question of ours. There SHALL never be more than one question of the page at a time, and it SHALL close with the page, without changing anything.

#### Scenario: Confirmed
- **WHEN** the player has chosen Off and Gigantic, has switched Item signs off, has switched the gold tracker off with its window open and a session paused, and confirms Defaults
- **THEN** the items have their signs, the highlight is Glow, our text has the size of the game's, and the gold tracker is open again with its session still paused

#### Scenario: All Settings
- **WHEN** the player clicks Defaults on a page of the game and chooses All Settings there
- **THEN** our settings are back to the defaults too, without a second question

#### Scenario: Leaving the page
- **WHEN** a question of the page is open and the player closes the options or chooses another page
- **THEN** the question closes and nothing changes

#### Scenario: Both buttons
- **WHEN** the question of Reset Position is open and the player clicks Defaults
- **THEN** only the question of Defaults is open

#### Scenario: A fight starts
- **WHEN** a question of the page is open and a fight starts
- **THEN** it stays open, and both its buttons work

#### Scenario: TSM in the gold tracker
- **WHEN** the player has switched TSM in the gold tracker off and confirms Defaults
- **THEN** it is on for this character, and stays as it is for the others

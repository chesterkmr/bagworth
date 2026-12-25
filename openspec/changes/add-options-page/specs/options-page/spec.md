## Purpose

Gives the player one page in the game's options for what Baggregate shows and counts, with a preview of the item highlight and of the text size, and a way back to how everything was at first.

## ADDED Requirements

### Requirement: The page and the ways to it
The game's options SHALL have a page Baggregate under AddOns. `/baggregate options`, the last entry in the menu of Filter, and a right-click on the entry at the minimap SHALL open it as well. In a fight these three SHALL NOT open it but write "Baggregate: You can't do that while in combat" into the chat, in the game's own words, and the page SHALL NOT open by itself later. The page SHALL look like a page of the game. Its text SHALL NOT follow any text size. The search in the game's options does not find its settings.

#### Scenario: By command
- **WHEN** the player types `/baggregate options` outside a fight
- **THEN** the game's options open at the page Baggregate

#### Scenario: From Filter
- **WHEN** the player clicks the last entry in the menu of Filter
- **THEN** the menu closes and the page opens

#### Scenario: In a fight
- **WHEN** the player uses one of the three ways during a fight
- **THEN** the chat says that it cannot be done in combat, nothing opens, and nothing opens when the fight ends

#### Scenario: A fight starts while the page is open
- **WHEN** the page is open and a fight starts
- **THEN** the page stays open and every setting on it still works, with no blocked action

### Requirement: Settings count at once and are kept
Each choice on the page SHALL count at once and be kept after logging out. Open with the bags, Item highlight and Text Size SHALL count for all characters of the account, Gold tracker and XP tracker for the character that is played. Until the player chooses something, the panel opens with the bags, the highlight is Glow, both trackers are on and Text Size is Same as the game. A saved choice that the addon does not know SHALL count as that default.

#### Scenario: After the update
- **WHEN** a player with sessions, history, dragged windows and a filter installs this version and changes nothing on the page
- **THEN** everything looks, stands and counts as before

#### Scenario: Another character
- **WHEN** the player chooses White frame and switches the gold tracker off, and logs in with another character
- **THEN** the highlight is White frame there, and the gold tracker is on

#### Scenario: An earlier version in between
- **WHEN** the player makes choices on the page, installs v0.0.5-alpha, which does not know them, and then this version again
- **THEN** the choices count again
- **AND** a tracker that is off here and has counted there keeps what it counted, and its session is paused

### Requirement: Text size of our windows
Text Size SHALL offer Same as the game, Small, Medium, Large, Extra Large, Huge and Gigantic, in the words and sizes of the game's own setting. The bag panel, the menu of Filter, both trackers and the history SHALL have the chosen size instead of the game's, and open windows SHALL follow at once and keep their upper left corners as they do when the game's setting changes. Where another requirement speaks of the text size, it means the game's while Same as the game is chosen, and the chosen one otherwise. Tooltips and the boxes that ask SHALL stay as the game draws them.

#### Scenario: Ours instead of the game's
- **WHEN** the game's text is at 200% and the player chooses Medium
- **THEN** our windows look as they do when the game's text is at 100%

#### Scenario: The game's setting changes
- **WHEN** the player has chosen Large and then changes the game's text size
- **THEN** our windows stay as they are
- **AND** with Same as the game they follow at once

#### Scenario: Open windows
- **WHEN** the bag panel, both trackers and the history are open and the player chooses Gigantic
- **THEN** all four are larger at once, and no label or amount is cut off

### Requirement: Previews
Under Item highlight the page SHALL show six bag slots, four with items that match and two that do not, in the chosen look. Under Text Size it SHALL show one row of the bag panel in the chosen size. Both SHALL follow each choice at once. They SHALL follow the player's item quality colors and colorblind mode, and SHALL NOT react to the mouse.

#### Scenario: Another look
- **WHEN** the player changes Item highlight from Glow to White frame
- **THEN** the matching slots in the preview get a white frame instead of their glow, and the other two stay dark

#### Scenario: Another size
- **WHEN** the player chooses Gigantic
- **THEN** the row in the preview is at 200%, fits into its box, and nothing else on the page moves

### Requirement: Switching a tracker off
When the player switches a tracker off, a running session SHALL be paused exactly as with Pause and kept, its window SHALL close, and its button on the bag panel SHALL disappear. While it is off, nothing SHALL be counted for it and nothing SHALL open its window, also after logging in. With the gold tracker, the history SHALL close as well, and nothing SHALL open it. `/baggregate tracker` and `/baggregate xp` SHALL then say in the chat that this tracker is switched off and how to switch it on. The other requirements about a tracker and the history hold while the tracker is switched on.

#### Scenario: With a running session
- **WHEN** a gold session with 5 silver runs and the player switches the gold tracker off, loots 3 silver and switches it on again
- **THEN** the session is paused with 5 silver and the time it had when it was switched off
- **AND** after Resume it goes on from there

#### Scenario: Window as it was
- **WHEN** the gold tracker is open and small where the player has dragged it, and the player switches it off and on again
- **THEN** it is open and small in the same place, and no other window has moved

#### Scenario: Closed window
- **WHEN** the window of a tracker is closed and the player switches it off and on again
- **THEN** its button is back and its window stays closed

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
- **WHEN** the history is open, asks whether to delete a session, and the player switches the gold tracker off
- **THEN** history and question close, and nothing is deleted

#### Scenario: Login with a tracker off
- **WHEN** a tracker was open with a session and was switched off, and the player logs out and in
- **THEN** its window does not open, and it is switched off with its session paused

#### Scenario: Command while off
- **WHEN** the gold tracker is off and the player types `/baggregate tracker`
- **THEN** nothing opens, and the chat says "Baggregate: The gold tracker is switched off. Switch it on again with /baggregate options."

#### Scenario: Buttons on the bag panel
- **WHEN** the player switches the XP tracker off while the bag panel is open
- **THEN** Gold stands in the right corner and Filter stays at the left one
- **AND** with both off, only Filter is left, and the panel is at least as wide as with nothing in it

### Requirement: Notes beside the tracker switches
Beside the switch of a tracker the page SHALL say what the player would not see otherwise. For the gold tracker while it is off: "Your session is paused and kept, and so is the history.", or without a session "The history is kept." For the XP tracker while it is off: "Your session is paused and kept.", or without a session nothing. For a tracker that is on and whose session is paused, whatever paused it: "Your session is paused." But beside a tracker that is on it SHALL say nothing while its session runs, without a session, and for the XP tracker at the highest level, whether its session has stopped by itself or the player had paused it before. An XP tracker that is off SHALL keep its note at the highest level. A note SHALL follow at once when the player starts, pauses, resumes or resets the session in the window while the page is open. "Your session is paused." beside the XP tracker SHALL go at once when the character reaches the highest level while the page is open, with the window of the tracker open or closed.

#### Scenario: Switched off and on again
- **WHEN** a gold session runs and the player switches the gold tracker off and on again
- **THEN** the note is first "Your session is paused and kept, and so is the history." and then "Your session is paused.", with the window open or closed

#### Scenario: Paused by the login
- **WHEN** a session ran at the last logout, and the player logs in and opens the page
- **THEN** "Your session is paused." stands beside its tracker

#### Scenario: Resumed beside the open page
- **WHEN** the page shows "Your session is paused." beside a tracker, and the player clicks Resume or Reset in its window
- **THEN** the note is gone at once, and Pause brings it back

#### Scenario: Stopped at the highest level
- **WHEN** the character has the highest level, the XP tracker is on, and its session has stopped by itself or was paused by the player before
- **THEN** nothing stands beside its switch
- **AND** if "Your session is paused." stood there when the level was reached, it is gone at once, with the window open or closed

### Requirement: Reset Position
Reset Position SHALL put the bag panel back to the left of the bags and, without bags, to the middle, for all characters, and the trackers and the history of this character to where they open when they were never dragged. It SHALL first ask "Reset the window positions?" in the game's own box, each time. Windows that are open SHALL stay open and move at once, closed ones SHALL stay closed, and small ones small. The old places SHALL NOT come back after `/reload` or logging in. While no window has ever been moved, the button SHALL be gray and say so.

#### Scenario: Open windows
- **WHEN** the bag panel, both trackers and the history were dragged and are open, and the player confirms
- **THEN** each stands where it opens when it was never dragged, and none covers another as long as there is room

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
- **WHEN** no window was ever dragged, or the button was just used
- **THEN** the button is gray, and pointing at it says "You have not moved any window."

### Requirement: Defaults
Defaults on the page SHALL set Open with the bags, Item highlight and Text Size back for all characters, and switch both trackers on for this one. It SHALL first ask "Reset the settings on this page?" in the game's own box, each time. Filter, places of windows, sessions and history SHALL stay. "All Settings" of the game's options SHALL do the same without a question of ours. There SHALL never be more than one question of the page at a time, and it SHALL close with the page, without changing anything.

#### Scenario: Confirmed
- **WHEN** the player has chosen Off and Gigantic, has switched the gold tracker off with its window open and a session paused, and confirms Defaults
- **THEN** the highlight is Glow, our text has the size of the game's, and the gold tracker is open again with its session still paused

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

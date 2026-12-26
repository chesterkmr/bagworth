## ADDED Requirements

### Requirement: The page of the price row
Below the page Baggregate the game's options SHALL have a second page, "Price Row". "Options" in the menu of the gear SHALL open it, and it SHALL be in the list of the options below ours. It SHALL have "Open with the bags", "Size" with 80%, 90%, 100%, 110%, 125% and 150%, and one box for each of the 19 signs, with the sign itself and its name beside it. A click on box, sign or name SHALL switch it. Each choice SHALL count at once, be kept after logging out, and count for all characters. A saved choice that the addon does not know SHALL count as the default. Everything on the page SHALL be in sight without scrolling.

#### Scenario: From the gear
- **WHEN** the player clicks the gear and then "Options" outside a fight
- **THEN** the menu closes and the page "Price Row" opens

#### Scenario: Beside open bags
- **WHEN** the page and the bags are open and the player takes Recipes out and chooses 125%
- **THEN** the row above the bags and the one on the page follow each time at once

#### Scenario: What Size means
- **WHEN** the player points at "Size"
- **THEN** a tooltip says that the row never gets wider than the bags, that it can be smaller than this where there is no room above them, and that Text Size is for the letters alone

#### Scenario: Another language
- **WHEN** the game runs in German
- **THEN** the names of the signs are German where the game has the word, and a name that is too long for one line stands in two

### Requirement: Preview of the price row
At the top of its page a box SHALL show the price row as it is above combined bags, with the chosen signs, size and text size and what everything in the bags is worth now. Where it would be too high for its box, it SHALL be smaller. It SHALL NOT react to the mouse.

#### Scenario: Bags closed
- **WHEN** the player opens the page with closed bags
- **THEN** the preview shows the sum of the bags

#### Scenario: All signs
- **WHEN** the player puts all 19 signs into the row and chooses 150%
- **THEN** the whole row is in the box

#### Scenario: Something is sold
- **WHEN** the page is open and the content of the bags changes
- **THEN** the sum in the preview follows

### Requirement: Defaults of the price row
Defaults on the page "Price Row" SHALL put the signs, the size and "Open with the bags" back to how they were at first, for all characters. It SHALL first ask "Reset the settings on this page?" in the game's own box, each time, and say which three things go back. It SHALL change nothing else. "All Settings" of the game's options SHALL do the same without a question of ours. The question SHALL close with the page, without changing anything.

#### Scenario: Confirmed
- **WHEN** the player has chosen 80%, has put Key into the row, has switched "Open with the bags" off, and confirms Defaults
- **THEN** the row has 100% and its 12 signs, and it opens with the bags

#### Scenario: Only this page
- **WHEN** the player has chosen another item highlight and confirms Defaults on the page "Price Row"
- **THEN** the highlight stays

#### Scenario: All Settings
- **WHEN** the player clicks Defaults on a page of the game and chooses All Settings there
- **THEN** the settings of both our pages are back to the defaults

### Requirement: The page Baggregate and the ways to it
The game's options SHALL have a page Baggregate under AddOns. `/baggregate options` and a right-click on the entry at the minimap SHALL open it as well. In a fight these two, and "Options" in the menu of the gear, SHALL NOT open a page but write "Baggregate: You can't do that while in combat" into the chat, in the game's own words, and no page SHALL open by itself later. Its first row, "Price row", SHALL have a button that leads to the page of the price row. The page SHALL look like a page of the game. Its text SHALL NOT follow any text size. The search in the game's options does not find its settings.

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
When the player switches a tracker off, a running session SHALL be paused exactly as with Pause and kept, its window SHALL close, and its entry in the menu of the gear SHALL disappear. While it is off, nothing SHALL be counted for it and nothing SHALL open its window, also after logging in. Its history SHALL close as well, without a question, and nothing SHALL open it. What it holds SHALL be kept. The other tracker and the other history SHALL stay as they are. `/baggregate tracker` and `/baggregate xp` SHALL then say in the chat that this tracker is switched off and how to switch it on. The other requirements about a tracker and its history hold while the tracker is switched on.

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
- **THEN** the gold history closes, and the XP history stays open where it is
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

## MODIFIED Requirements

### Requirement: Settings count at once and are kept
Each choice on the page SHALL count at once and be kept after logging out. Item signs, Item highlight and Text Size SHALL count for all characters of the account, Gold tracker and XP tracker for the character that is played. Until the player chooses something, the items have their signs, the highlight is Glow, both trackers are on and Text Size is Same as the game. A saved choice that the addon does not know SHALL count as that default.

#### Scenario: After the update
- **WHEN** a player with sessions, history, dragged trackers and choices on the page installs this version and changes nothing on the page
- **THEN** item signs, highlight, text size, trackers and histories are as before, and the price row stands above the bags in place of the bag panel

#### Scenario: Another character
- **WHEN** the player chooses White frame, switches Item signs and the gold tracker off, and logs in with another character
- **THEN** the highlight is White frame there, the items have no signs, and the gold tracker is on

#### Scenario: An earlier version in between
- **WHEN** the player makes choices on the page, installs v0.0.5-alpha, which does not know them, and then this version again
- **THEN** the choices count again
- **AND** a tracker that is off here and has counted there keeps what it counted, and its session is paused

### Requirement: Text size of our windows
Text Size SHALL offer Same as the game, Small, Medium, Large, Extra Large, Huge and Gigantic, in the words and sizes of the game's own setting. The letters of the price row, the menu of its gear, both trackers and both histories SHALL have the chosen size instead of the game's, and what is open SHALL follow at once, trackers and histories with their upper left corners in place, as they do when the game's setting changes. Where another requirement speaks of the text size, it means the game's while Same as the game is chosen, and the chosen one otherwise. Tooltips and the boxes that ask SHALL stay as the game draws them.

#### Scenario: Ours instead of the game's
- **WHEN** the game's text is at 200% and the player chooses Medium
- **THEN** our windows look as they do when the game's text is at 100%

#### Scenario: The game's setting changes
- **WHEN** the player has chosen Large and then changes the game's text size
- **THEN** our windows stay as they are
- **AND** with Same as the game they follow at once

#### Scenario: Open windows
- **WHEN** the price row, both trackers and both histories are open and the player chooses Gigantic
- **THEN** all five are larger at once, and no label or amount is cut off

### Requirement: Previews
Under Item highlight the page SHALL show six bag slots, four with items that match and two that do not, in the chosen look. While Item signs is on, each of the six SHALL carry a sign as in the bags: coin, "!", check, shield, coin and sword from the left, dark where the slot is dark. The one with the shield SHALL have the mark "BoE" and the one with the sword the lock, as in the bags. Under Text Size it SHALL show the row "Items" of the gold tracker in the chosen size. Both SHALL follow each choice at once. They SHALL follow the player's item quality colors and colorblind mode, and SHALL NOT react to the mouse.

#### Scenario: Another look
- **WHEN** the player changes Item highlight from Glow to White frame
- **THEN** the matching slots in the preview get a white frame instead of their glow, and the other two stay dark

#### Scenario: Signs in the preview
- **WHEN** the player switches Item signs off and on again
- **THEN** the six slots lose their signs and both marks and get them back at once, and the look stays

#### Scenario: Another size
- **WHEN** the player chooses Gigantic
- **THEN** the row in the preview is at 200%, fits into its box, and nothing else on the page moves

### Requirement: Reset Position
Reset Position SHALL put the price row without an open bag back to the middle, for all characters, and the trackers and both histories of this character to where they open when they were never dragged. It SHALL first ask "Reset the window positions?" in the game's own box, each time. Windows that are open SHALL stay open and move at once, closed ones SHALL stay closed, and small ones small. The old places SHALL NOT come back after `/reload` or logging in. Above the bags the row has no place to choose, so nothing changes there. While no window has ever been moved, the button SHALL be gray and say so.

#### Scenario: Open windows
- **WHEN** no bag is open, the price row, both trackers and both histories were dragged and are open, and the player confirms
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

### Requirement: Defaults
Defaults on the page SHALL set Item signs, Item highlight and Text Size back for all characters, and switch both trackers on for this one. It SHALL first ask "Reset the settings on this page?" in the game's own box, each time. The settings of the page "Price Row", places of windows, sessions, both histories and what is noted about left over items SHALL stay. "All Settings" of the game's options SHALL do the same, for both our pages, without a question of ours. There SHALL never be more than one question of the page at a time, and it SHALL close with the page, without changing anything.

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

### Requirement: The switch for the signs
Between the row "Price row" and Item highlight the page SHALL have the switch "Item signs". Pointing at it SHALL say "Shows in your bags what each item is. The ring has the color of its quality." and list each sign with its picture and a word, in the client's language where the client has the word. Below them it SHALL explain the two marks in the client's own words: the lock with "Soulbound", and "BoE: Binds when equipped". The heading above SHALL be "Bags". Everything on the page SHALL still be in sight without scrolling.

#### Scenario: What a sign means
- **WHEN** the player points at "Item signs"
- **THEN** a tooltip lists eleven pictures with a word for each, among them the check with "Quest items left over"
- **AND** its last two lines are the lock with "Soulbound", and "BoE: Binds when equipped"

#### Scenario: Another language
- **WHEN** the game runs in German and the player points at "Item signs"
- **THEN** the last line begins with "BoE:" and goes on with the German words that the game writes on such an item

#### Scenario: Switching beside open bags
- **WHEN** the page and the bags are open and the player clicks the box or its label
- **THEN** the signs and marks in the preview and in the bags go or come at once, with the sound of the other boxes

## REMOVED Requirements

### Requirement: The page and the ways to it
**Reason**: it has scenarios about the bag panel, which is gone.
**Migration**: the rest goes on, with the price row, as "The page Baggregate and the ways to it".

### Requirement: Switching a tracker off
**Reason**: it has scenarios about the bag panel, which is gone.
**Migration**: the rest goes on, with the price row, as "A tracker that is switched off".

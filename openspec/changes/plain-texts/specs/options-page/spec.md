## MODIFIED Requirements

### Requirement: Notes beside the tracker switches
Beside the switch of a tracker the page SHALL say what the player would not see otherwise. For each tracker while it is off: "Your session is paused, and the history is kept.", or without a session "The history is kept." For a tracker that is on and whose session is paused, whatever paused it: "Your session is paused." But beside a tracker that is on it SHALL say nothing while its session runs, without a session, and for the XP tracker at the highest level, whether its session has stopped by itself or the player had paused it before. An XP tracker that is off SHALL keep its note at the highest level. A note SHALL follow at once when the player starts, pauses, resumes or resets the session in the window while the page is open. "Your session is paused." beside the XP tracker SHALL go at once when the character reaches the highest level while the page is open, with the window of the tracker open or closed.

#### Scenario: Switched off and on again
- **WHEN** a session runs and the player switches its tracker off and on again
- **THEN** the note is first "Your session is paused, and the history is kept." and then "Your session is paused.", with the window open or closed

#### Scenario: Off without a session
- **WHEN** a tracker has no session and the player switches it off
- **THEN** "The history is kept." stands beside its switch, also when no session was ever saved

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
- **THEN** the button is gray, and pointing at it says "You haven't moved any windows."

#### Scenario: The list beside the window it came from
- **WHEN** the gold tracker, the gold history and the loot of a saved session are open, all were dragged, and the player confirms
- **THEN** the history stands beside the tracker and the list beside the history, as long as there is room

### Requirement: The switch for the signs
Between the row "Price row" and Item highlight the page SHALL have the switch "Item signs". Pointing at it SHALL say "Puts a small sign on each item in your bags. The picture shows its type and the ring its quality." and list each sign with its picture and a word, in the client's language where the client has the word. Below them it SHALL explain the two marks in the client's own words: the lock with "Soulbound", and "BoE: Binds when equipped". The heading above SHALL be "Bags". Everything on the page SHALL still be in sight without scrolling.

#### Scenario: What a sign means
- **WHEN** the player points at "Item signs"
- **THEN** a tooltip lists eleven pictures with a word for each, among them the check with "Leftover quest items"
- **AND** its last two lines are the lock with "Soulbound", and "BoE: Binds when equipped"

#### Scenario: Another language
- **WHEN** the game runs in German and the player points at "Item signs"
- **THEN** the last line begins with "BoE:" and goes on with the German words that the game writes on such an item

#### Scenario: Switching beside open bags
- **WHEN** the page and the bags are open and the player clicks the box or its label
- **THEN** the signs and marks in the preview and in the bags go or come at once, with the sound of the other boxes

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
- **THEN** nothing opens, and the chat says "Baggregate: The gold tracker is turned off. Turn it back on with /baggregate options."

#### Scenario: The menu of the gear
- **WHEN** the player switches the XP tracker off and clicks the gear
- **THEN** the menu has "Gold tracker" and "Options"
- **AND** with both off, a click on the gear opens the page "Price Row" at once

### Requirement: The switch for TradeSkillMaster
Directly below "Size" and above the signs, under the heading "Prices in the Row", the page "Price Row" SHALL have the switch "Auction prices". It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for all characters. Pointing at it SHALL say that it adds a second price, "Auction", with the market value of the items before the auction house takes its cut, that soulbound and gray items and items without an auction price are left out, that new prices count after logging in or typing `/reload`, and at the end the credit of `auction-credit`. While TSM has prices, the credit SHALL also stand beside the switch, whether it is on or off.

While TSM cannot give prices, the switch SHALL be gray, and a note beside it SHALL give the reason. Its tick SHALL still show the choice of the player, and pointing at it SHALL still show the tooltip. A click on the box or on its label SHALL then do nothing and make no sound. The addon SHALL never change the choice by itself.

| Reason | Note |
|---|---|
| Not installed | "Needs the addon TradeSkillMaster, which is not installed." |
| Switched off for this character | "TradeSkillMaster is turned off in the game's addon list." |
| Not loaded for another reason | "TradeSkillMaster didn't load. The game's addon list says why." |
| Runs without prices | "TradeSkillMaster has no prices. They come from its desktop app." |
| Has failed five times since the login or the last `/reload` | "TradeSkillMaster keeps failing. Type /reload to try again." |

#### Scenario: Switching it off
- **WHEN** TSM has prices, the page and the bags are open, and the player clicks the box or its label
- **THEN** the second price goes from the row and from the preview at once, with the sound of the other boxes, and the credit beside the switch stays
- **AND** it is still gone after logging out and in, and with another character

#### Scenario: Not installed
- **WHEN** a player without TSM opens the page and clicks the box and its label
- **THEN** the box is gray with its tick, the note says "Needs the addon TradeSkillMaster, which is not installed.", and the clicks do nothing and make no sound

#### Scenario: Switched off in the addon list
- **WHEN** TSM is installed and switched off for this character in the game's addon list
- **THEN** the note says "TradeSkillMaster is turned off in the game's addon list."

#### Scenario: Out of date
- **WHEN** TSM is switched on in the addon list, but the game has not loaded it
- **THEN** the note says "TradeSkillMaster didn't load. The game's addon list says why."

#### Scenario: No prices
- **WHEN** TSM runs and has a price for none of the four common items that `tsm-prices` names
- **THEN** the note says "TradeSkillMaster has no prices. They come from its desktop app."

#### Scenario: Keeps failing
- **WHEN** TSM has failed five times since the player logged in or typed `/reload`
- **THEN** the switch is gray with the choice of the player, and the note says "TradeSkillMaster keeps failing. Type /reload to try again."

#### Scenario: Usable again
- **WHEN** the player had switched the second price off, removes TSM, opens the page, installs TSM with its prices again and opens the page
- **THEN** the switch is gray without a tick the first time, and usable without a tick the second time

#### Scenario: In sight
- **WHEN** the player opens the page "Price Row"
- **THEN** from the top down there are the preview, "Open with the bags", "Size", the switch "Auction prices" and the boxes of the signs, all without scrolling

### Requirement: The order of the page Baggregate
From the top down the page SHALL have, without a heading, Text Size with its preview and Window positions, under the heading "Bags" the row "Price row", Item signs and Item highlight with its preview, and under the heading "This Character's Trackers" Gold tracker, below it and further to the right "Auction prices", and XP tracker. There SHALL be no heading "All Windows". Everything on the page SHALL be in sight without scrolling.

#### Scenario: In sight
- **WHEN** the player opens the page
- **THEN** all eight settings, both previews and both headings are there in this order without scrolling

### Requirement: The switch for TSM in the gold tracker
Below "Gold tracker" the page Baggregate SHALL have the switch "Auction prices", smaller and further to the right, because it belongs to that tracker. It SHALL be on until the player switches it off, count at once, be kept after logging out, and count for this character. Pointing at it SHALL say that the second value "Auction" is the market value of the loot before the auction house takes its cut, that soulbound and gray items and items without an auction price count at their vendor price, that the best session is still picked by vendor price, and at the end the credit of `auction-credit`. While TSM has prices and the gold tracker is on, the credit SHALL also stand beside the switch, whether it is on or off.

While TSM cannot give prices, it SHALL be gray with the same reason beside it as the switch on the page "Price Row", and while the gold tracker is off, gray without a note. Then its tick SHALL still show the choice of the player, pointing SHALL still show the tooltip, and a click SHALL do nothing and make no sound. The addon SHALL never change the choice by itself. Neither of the two switches for TSM SHALL change the other.

#### Scenario: Switching beside an open tracker
- **WHEN** page, tracker and list are open with TSM, and the player clicks the box or its label
- **THEN** the second value goes from tracker and list at once, with the sound of the other boxes, and the price row stays as it is

#### Scenario: Not installed
- **WHEN** a player without TSM opens the page and clicks the box and its label
- **THEN** the box is gray with its tick, the note says "Needs the addon TradeSkillMaster, which is not installed.", and the clicks do nothing and make no sound

#### Scenario: Gold tracker off
- **WHEN** the player switches the gold tracker off while TSM has prices
- **THEN** the switch below it is gray at once without a note, and usable again with the same tick when the tracker is on again

#### Scenario: Gold tracker off and TSM missing
- **WHEN** the gold tracker is off and TSM is not installed
- **THEN** the switch is gray and has no note, because the row above says why

#### Scenario: Usable again
- **WHEN** the player had switched it off, removes TSM, opens the page, and installs TSM with its prices again
- **THEN** it is gray without a tick the first time, and usable without a tick afterwards

## Purpose

Measures how much gold per hour a player loots during a farming session that they start, pause and reset themselves.

## ADDED Requirements

### Requirement: Starting a session
The tracker SHALL count time and loot only after the player presses Start. Without a session it SHALL show "--" for every value and offer Start.

#### Scenario: No session yet
- **WHEN** the player loots 5 silver without having pressed Start
- **THEN** gold per hour, time, coins, items and Total all show "--", and the window offers Start

#### Scenario: Start
- **WHEN** the player presses Start
- **THEN** the clock runs from 00:00:00, coins, items and Total show zero, and Pause and Reset are offered

### Requirement: Looted coins
While a session runs, the tracker SHALL add the coins the player loots. In a group it SHALL add only the player's own share, whoever loots.

#### Scenario: Alone
- **WHEN** the player loots 1 gold 22 silver 35 copper alone
- **THEN** the coins line grows by exactly that amount

#### Scenario: Group share
- **WHEN** a group of 5 loots 10 silver and the player's share is 2 silver
- **THEN** the coins line grows by 2 silver

#### Scenario: Someone else's coins
- **WHEN** the game reports coins looted by another player
- **THEN** the coins line does not change

#### Scenario: Another member loots
- **WHEN** another member of the group loots a corpse with 10 silver and a sword, and the game reports that member's loot and the player's share of 2 silver
- **THEN** the coins line grows by 2 silver, once, and the items line does not change
- **AND** after the first minute the window says "Coins: your share, whoever loots."

### Requirement: Why coins grow when others loot
From the first share of group coins that is counted until Reset, the tracker SHALL say "Coins: your share, whoever loots." in the line under its bar. While some loot could not be counted, that note SHALL stand there instead, and otherwise during the first minute the note about the first minute. In a session in which no share was counted the line MUST NOT appear.

#### Scenario: First share
- **WHEN** a session has run for 5 minutes and the first share of group coins is counted
- **THEN** the coins line grows, and the window says at the same moment "Coins: your share, whoever loots."

#### Scenario: Playing alone
- **WHEN** the player loots coins alone during the whole session
- **THEN** the window never says anything about a share

#### Scenario: Share in the first minute
- **WHEN** the first share is counted after 20 seconds
- **THEN** the window keeps saying that gold per hour is shown after one minute, and explains the share as soon as the minute is over

#### Scenario: Share and hidden loot
- **WHEN** a share was counted and the game hides a loot message in the same session, in whichever order
- **THEN** the window says until Reset that some loot could not be counted, and nothing about the share

#### Scenario: Share during a pause
- **WHEN** a session without a share is paused and the group loots coins
- **THEN** nothing is counted, and the window says nothing about a share, also after Resume

#### Scenario: After the group
- **WHEN** a share was counted, and the player leaves the group, pauses, reloads the interface or logs out and in
- **THEN** the window still explains the share, because it is still among the coins

#### Scenario: Updated during a session
- **WHEN** a session from v0.0.3-alpha or before already contains shares, and the player installs this version
- **THEN** its time and amounts stay, and the window explains the share from the next one on

### Requirement: Looted items
While a session runs, the tracker SHALL add the vendor price of every item the player loots, times the number looted, whatever its quality and whatever is switched on in the bag panel.

#### Scenario: Several of one item
- **WHEN** the player loots 5 of an item worth 13 copper each
- **THEN** the items line grows by 65 copper

#### Scenario: Quality switched off in the bag panel
- **WHEN** Poor is switched off in the bag panel and the player loots a Poor item worth 10 copper
- **THEN** the items line grows by 10 copper

#### Scenario: No vendor price
- **WHEN** the player loots a quest item without a vendor price
- **THEN** the items line does not change

#### Scenario: Gathering
- **WHEN** the player gathers 3 herbs worth 25 copper each
- **THEN** the items line grows by 75 copper

#### Scenario: Another player's item
- **WHEN** the game reports that another group member looted an item
- **THEN** the items line does not change

### Requirement: Total of coins and items
The tracker SHALL show a Total that always equals the coins line plus the items line.

#### Scenario: Total adds up
- **WHEN** the coins line shows 1 gold 22 silver 35 copper and the items line shows 2 gold 17 silver 80 copper
- **THEN** Total shows 3 gold 40 silver 15 copper

#### Scenario: Total follows the loot
- **WHEN** the player loots 3 silver
- **THEN** the coins line and Total both grow by 3 silver at the same moment

### Requirement: What never counts
The tracker MUST NOT count coins or items from quest rewards, purchases, crafting, mail, trade, the bank, auctions or refunds.

#### Scenario: Buying
- **WHEN** a session runs and the player buys 20 items worth 1 copper each
- **THEN** coins and items do not change

#### Scenario: Quest reward
- **WHEN** a session runs and a quest gives the player 50 silver and an item worth 1 gold
- **THEN** coins and items do not change

#### Scenario: Crafting
- **WHEN** the player loots 2 pieces of cloth worth 13 copper each and makes a bandage from them
- **THEN** the items line has grown by 26 copper in total and not by the price of the bandage

#### Scenario: Mail, trade and bank
- **WHEN** a session runs and the player takes gold and items from the mailbox, from a trade and from the bank
- **THEN** coins and items do not change

### Requirement: Counted once, at pickup
An item SHALL be counted when the player loots it. Selling, using, destroying or giving it away afterwards MUST NOT subtract anything. What the player gets by opening a container or by disenchanting SHALL count as loot when the game reports it as loot, wherever the opened or disenchanted item came from, and even if that item was counted before.

#### Scenario: Selling the loot
- **WHEN** the items line shows 3 gold and the player sells all of that loot to a vendor
- **THEN** coins, items and Total stay as they are

#### Scenario: Destroying loot
- **WHEN** the player destroys a looted item worth 10 copper
- **THEN** the items line stays as it is

#### Scenario: Opening a looted container
- **WHEN** the player loots a clam worth 5 copper, opens it, and loots the meat worth 10 copper that is in it
- **THEN** the items line has grown by 15 copper in total

#### Scenario: Full bags
- **WHEN** the bags are full, an item worth 2 silver stays on the corpse, and the player makes room and loots it
- **THEN** the items line grows by 2 silver once, when the item is really picked up

### Requirement: Pause and resume
The player SHALL be able to pause and resume a session. Neither time nor loot SHALL count while it is paused.

#### Scenario: Loot during a pause
- **WHEN** a session is paused at 00:10:00, the player waits 5 minutes and loots 1 silver, then presses Resume
- **THEN** the clock continues from 00:10:00 and that silver is not counted

#### Scenario: Paused is visible
- **WHEN** a session is paused
- **THEN** the window says so in words and offers Resume

### Requirement: Reset
Reset SHALL end the session and clear its time, coins, items and marks without asking for confirmation. It SHALL work for a running and for a paused session.

#### Scenario: Reset while running
- **WHEN** the player presses Reset during a running session
- **THEN** gold per hour, time, coins, items and Total all show "--" and not zero, every note of the session is gone, and Start is offered
- **AND** in place of those notes the window says what became of the session, as `session-history` describes

#### Scenario: Nothing to reset
- **WHEN** there is no session
- **THEN** Reset cannot be pressed

### Requirement: Logout and reload
A session SHALL survive logging out and reloading the interface. After a logout it SHALL be paused until the player presses Resume. After a reload a running session SHALL continue by itself. Time offline MUST NOT count.

#### Scenario: Logging out overnight
- **WHEN** a session is running at 00:42:00, the player logs out and logs in 8 hours later
- **THEN** the session is paused at 00:42:00 with its coins and items unchanged

#### Scenario: Reload while running
- **WHEN** a session is running and the player types `/reload`
- **THEN** the clock continues without a click, with coins and items unchanged

#### Scenario: Reload while paused
- **WHEN** a session is paused and the player types `/reload`
- **THEN** it is still paused

### Requirement: One session per character
Each character SHALL have its own session.

#### Scenario: Switching characters
- **WHEN** one character has a session with 2 gold and the player logs in with another character
- **THEN** the other character has no session, and the first still has its 2 gold when the player returns to it

### Requirement: Gold per hour
The tracker SHALL show the coins and items counted so far divided by the time counted so far, as an amount per hour. From 1 gold per hour up it SHALL round the amount down to full silver. While a session runs, the amount shown SHALL be at most 10 seconds old, and it SHALL be up to date at once when loot is counted. During the first minute of counted time the tracker SHALL show "--" instead.

#### Scenario: Half an hour
- **WHEN** 00:30:00 have been counted with 50 silver in coins and 1 gold in items
- **THEN** gold per hour shows 3 gold

#### Scenario: Rounded down to silver
- **WHEN** 00:42:17 have been counted with 1 gold 22 silver 35 copper in coins and 2 gold 17 silver 80 copper in items
- **THEN** gold per hour shows 4 gold 82 silver, without copper

#### Scenario: Below one gold
- **WHEN** 00:30:00 have been counted with 40 silver 5 copper in total
- **THEN** gold per hour shows 80 silver 10 copper

#### Scenario: Nothing looted for a while
- **WHEN** a session runs and the player loots nothing for a minute
- **THEN** gold per hour is worked out anew at least every 10 seconds of that minute

#### Scenario: First minute
- **WHEN** 00:00:40 have been counted and the player has looted 1 silver
- **THEN** gold per hour shows "--", the window says that it is shown after one minute, and coins and Total already show 1 silver

#### Scenario: Paused
- **WHEN** a session is paused for 10 minutes and no item price is still missing
- **THEN** gold per hour does not change during that time

### Requirement: Tracker window
The tracker window SHALL show gold per hour, the counted time, the coins, the items and their Total, and SHALL keep them up to date while a session runs. No state and no amount SHALL move its buttons. The window SHALL stay readable with colorblind mode on, with the largest text size and with very large amounts.

#### Scenario: Clock runs
- **WHEN** a session runs and the window is open
- **THEN** the time advances with every second

#### Scenario: Buttons stay in place
- **WHEN** a note appears or goes, an amount grows, or the first button changes its word
- **THEN** the window keeps its size and both buttons stay where they are

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and the items line is 12,345 gold 67 silver 89 copper
- **THEN** the whole amount is readable, with letters instead of coin icons and nothing cut off

### Requirement: Opening, moving and closing the window
The player SHALL be able to open and close the window with a button on the bag panel and with `/baggregate tracker`, to close it with the X in its corner, and to move it by dragging, all of it in combat as well. The button on the bag panel SHALL look pressed in while the window is open. The window SHALL stay open when the bags close and when Escape is pressed. Closing it MUST NOT stop the session.

#### Scenario: Bags closed
- **WHEN** the window is open and the player closes the bags
- **THEN** the window stays open

#### Scenario: Escape
- **WHEN** the window is open and the player presses Escape
- **THEN** the window stays open

#### Scenario: In combat
- **WHEN** the player is in combat, drags the window, and closes it with the X
- **THEN** it moves and closes, and the game reports no blocked action

#### Scenario: The button shows that the window is open
- **WHEN** the window is open and the player opens the bags, then closes the window with the X
- **THEN** the button on the bag panel looks pressed in at first, and like any other button once the window is closed

#### Scenario: Closed while running
- **WHEN** a session runs, the player closes the window, loots 3 silver and opens the window again
- **THEN** the time has gone on and the 3 silver are counted

#### Scenario: Position is kept
- **WHEN** the player drags the window to a corner, logs out and logs in again with a session
- **THEN** the window opens in that corner

#### Scenario: Session waiting after login
- **WHEN** the player logs in with a character that has a session
- **THEN** the window is open and shows it

#### Scenario: No session after login
- **WHEN** the player logs in with a character that has no session
- **THEN** the window is closed

### Requirement: Price of a looted item not known yet
When the game has not yet delivered the price of a looted item, the tracker SHALL add the item once the price arrives. If the price is still missing at the next second, the tracker SHALL show that item information is loading until no price is missing any more.

#### Scenario: Price arrives at once
- **WHEN** the player loots an item worth 4 silver and the game delivers its price before the next second
- **THEN** the items line grows by 4 silver and no loading note appears

#### Scenario: Price arrives late
- **WHEN** the player loots an item and the game delivers its price of 4 silver three seconds later
- **THEN** the window shows from the next second on that item information is loading, and when the price arrives the items line grows by 4 silver and the note disappears

#### Scenario: Price still missing at logout
- **WHEN** the player logs out while the price of a looted item is missing and logs in again
- **THEN** the item is added as soon as the game delivers its price, although the session is paused

### Requirement: Hidden or unreadable loot messages
When the game keeps a loot message from the addon during a running session, or the amount in the player's own coin message cannot be read or comes with a second amount, the tracker SHALL mark the session as incomplete. The mark SHALL stay until the session is reset.

#### Scenario: Hidden message in a dungeon
- **WHEN** a session runs in a dungeon and the game hides one loot message from the addon
- **THEN** the window says that some loot could not be counted, and keeps saying so after the player leaves the dungeon

#### Scenario: Coins with a second amount
- **WHEN** the game reports 5 silver of the player's own coins together with 1 silver for a guild bank
- **THEN** coins do not change, and the window says that some loot could not be counted

#### Scenario: Nothing hidden
- **WHEN** every loot message of the session could be read and none named a second amount
- **THEN** the window shows no such note

#### Scenario: Hidden message in the first minute
- **WHEN** a loot message is hidden during the first minute
- **THEN** the note that some loot could not be counted takes the place of the note about the first minute

### Requirement: Languages without a difference between loot and purchases
In a game language that uses the same text for looted and for received items, the tracker SHALL count only coins and SHALL say so in the window. Total SHALL then show the coins.

#### Scenario: Korean client
- **WHEN** the game runs in Korean, a session runs, and the player loots 2 silver and an item worth 1 gold
- **THEN** coins and Total grow by 2 silver, the items line shows "--", and the window says that items are not counted in this language

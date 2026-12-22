## Purpose

Measures how much gold per hour a player loots during a farming session that they start, pause and reset themselves.

## ADDED Requirements

### Requirement: Starting a session
The tracker SHALL count time and loot only after the player presses Start.

#### Scenario: No session yet
- **WHEN** the player loots 5 silver without having pressed Start
- **THEN** the tracker shows no time and no earnings, and offers Start

#### Scenario: Start
- **WHEN** the player presses Start
- **THEN** the clock runs from 00:00:00, coins and items show zero, and Pause and Reset are offered

### Requirement: Looted coins
While a session runs, the tracker SHALL add the coins the player loots. In a group it SHALL add only the player's own share.

#### Scenario: Alone
- **WHEN** the player loots 1 gold 22 silver 35 copper alone
- **THEN** the coins line grows by exactly that amount

#### Scenario: Group share
- **WHEN** a group of 5 loots 10 silver and the player's share is 2 silver
- **THEN** the coins line grows by 2 silver

#### Scenario: Someone else's coins
- **WHEN** the game reports coins looted by another player
- **THEN** the coins line does not change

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

### Requirement: What never counts
The tracker MUST NOT count coins or items from quest rewards, purchases, crafting, mail, trade, the bank, auctions or refunds.

#### Scenario: Buying
- **WHEN** a session runs and the player buys 20 items worth 1 copper each
- **THEN** neither line changes

#### Scenario: Quest reward
- **WHEN** a session runs and a quest gives the player 50 silver and an item worth 1 gold
- **THEN** neither line changes

#### Scenario: Crafting
- **WHEN** the player loots 2 pieces of cloth worth 13 copper each and makes a bandage from them
- **THEN** the items line has grown by 26 copper in total and not by the price of the bandage

#### Scenario: Mail, trade and bank
- **WHEN** a session runs and the player takes gold and items from the mailbox, from a trade and from the bank
- **THEN** neither line changes

### Requirement: Counted once, at pickup
An item SHALL be counted when the player loots it. What happens to it afterwards MUST NOT change the earnings.

#### Scenario: Selling the loot
- **WHEN** the items line shows 3 gold and the player sells all of that loot to a vendor
- **THEN** both lines stay as they are

#### Scenario: Destroying loot
- **WHEN** the player destroys a looted item worth 10 copper
- **THEN** the items line stays as it is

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
- **THEN** the clock is stopped at zero, both lines are empty and Start is offered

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
The tracker SHALL show the coins and items counted so far divided by the time counted so far, as an amount per hour. During the first minute of counted time it SHALL show a placeholder instead.

#### Scenario: Half an hour
- **WHEN** 00:30:00 have been counted with 50 silver in coins and 1 gold in items
- **THEN** gold per hour shows 3 gold

#### Scenario: First minute
- **WHEN** 00:00:40 have been counted and the player has looted 1 silver
- **THEN** gold per hour shows the placeholder, and the coins line already shows 1 silver

#### Scenario: Paused
- **WHEN** a session is paused for 10 minutes
- **THEN** gold per hour does not change during that time

### Requirement: Tracker window
The tracker window SHALL show the counted time, the coins, the items and the gold per hour, each on its own line, and SHALL keep them up to date while a session runs. It SHALL stay readable with colorblind mode on, with the largest text size and with very large amounts.

#### Scenario: Clock runs
- **WHEN** a session runs and the window is open
- **THEN** the time advances every second

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and the items line is 12,345 gold 67 silver 89 copper
- **THEN** the whole amount is readable, with letters instead of coin icons and nothing cut off

### Requirement: Opening, moving and closing the window
The player SHALL be able to open and close the window with a button on the bag panel and with `/baggregate tracker`, and to move it by dragging. It SHALL stay open when the bags close and when Escape is pressed. Closing it MUST NOT stop the session.

#### Scenario: Bags closed
- **WHEN** the window is open and the player closes the bags
- **THEN** the window stays open

#### Scenario: Escape
- **WHEN** the window is open and the player presses Escape
- **THEN** the window stays open

#### Scenario: Closed while running
- **WHEN** a session runs, the player closes the window, loots 3 silver and opens the window again
- **THEN** the time has gone on and the 3 silver are counted

#### Scenario: Position is kept
- **WHEN** the player drags the window to a corner, logs out and logs in again
- **THEN** the window opens in that corner

#### Scenario: Session waiting after login
- **WHEN** the player logs in with a character that has a session
- **THEN** the window is open and shows it

### Requirement: Price of a looted item not known yet
When the game has not yet delivered the price of a looted item, the tracker SHALL show that item information is still loading and SHALL add the item once the price arrives.

#### Scenario: Price arrives late
- **WHEN** the player loots an item whose price is unknown and the game delivers a price of 4 silver a moment later
- **THEN** the window first shows that item information is loading, and then the items line grows by 4 silver and the note disappears

### Requirement: Hidden or unreadable loot messages
When the game keeps a loot message from the addon during a running session, or the amount in the player's own coin message cannot be read, the tracker SHALL mark the session as incomplete. The mark SHALL stay until the session is reset.

#### Scenario: Hidden message in a dungeon
- **WHEN** a session runs in a dungeon and the game hides one loot message from the addon
- **THEN** the window says that some loot could not be counted, and keeps saying so after the player leaves the dungeon

#### Scenario: Nothing hidden
- **WHEN** every loot message of the session could be read
- **THEN** the window shows no such note

### Requirement: Languages without a difference between loot and purchases
In a game language that uses the same text for looted and for received items, the tracker SHALL count only coins and SHALL say so in the window.

#### Scenario: Korean client
- **WHEN** the game runs in Korean, a session runs, and the player loots 2 silver and an item worth 1 gold
- **THEN** the coins line grows by 2 silver, the items line shows the placeholder, and the window says that only coins are counted in this language

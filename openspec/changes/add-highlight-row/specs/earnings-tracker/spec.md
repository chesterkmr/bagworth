## ADDED Requirements

### Requirement: Vendor price of looted items
While a session runs, the tracker SHALL add the vendor price of every item the player loots, times the number looted, whatever its quality.

#### Scenario: A gray item
- **WHEN** the player loots a Poor item worth 10 copper
- **THEN** the items line grows by 10 copper

#### Scenario: Several of one item
- **WHEN** the player loots 5 of an item worth 13 copper each
- **THEN** the items line grows by 65 copper

#### Scenario: No vendor price
- **WHEN** the player loots a quest item without a vendor price
- **THEN** the items line does not change

#### Scenario: Gathering
- **WHEN** the player gathers 3 herbs worth 25 copper each
- **THEN** the items line grows by 75 copper

#### Scenario: Another player's item
- **WHEN** the game reports that another group member looted an item
- **THEN** the items line does not change

### Requirement: Opening, moving and closing the gold tracker
The player SHALL be able to open and close the window with "Gold tracker" in the menu of the gear on the price row, with `/baggregate tracker` and with the entry at the minimap, to close it with the X in its corner, and to move it by dragging, all of it in combat as well. The entry in the menu SHALL have a check while the window is open. The window SHALL stay open when the bags close and when Escape is pressed. Closing it MUST NOT stop the session. After login and `/reload` it SHALL be open or closed as `tracker-windows` describes.

#### Scenario: Bags closed
- **WHEN** the window is open and the player closes the bags
- **THEN** the window stays open

#### Scenario: Escape
- **WHEN** the window is open and the player presses Escape
- **THEN** the window stays open

#### Scenario: In combat
- **WHEN** the player is in combat, drags the window, and closes it with the X
- **THEN** it moves and closes, and the game reports no blocked action

#### Scenario: The menu shows that the window is open
- **WHEN** the window is open and the player clicks the gear, then closes the window with the X and clicks the gear again
- **THEN** "Gold tracker" has a check the first time and none the second time

#### Scenario: Closed while running
- **WHEN** a session runs, the player closes the window, loots 3 silver and opens the window again
- **THEN** the time has gone on and the 3 silver are counted

#### Scenario: Position is kept
- **WHEN** the player drags the window to a corner, logs out and logs in again
- **THEN** the window is in that corner, or opens there if it was closed

#### Scenario: Session waiting after login
- **WHEN** the player logs in with a character that has a session and had left the window open
- **THEN** the window is open and shows it

#### Scenario: No session after login
- **WHEN** the player logs in with a character that has no session and had left the window closed
- **THEN** the window is closed

## MODIFIED Requirements

### Requirement: Place of the tracker window
Until the player has dragged it, the window SHALL open at the left edge of the screen in the middle of its height. If another window of the addon stands there, it SHALL open to the right of it, with the upper edges in line. If the price row or an open bag is in the way, it SHALL open to the right of that. It SHALL be completely on the screen. Without room for all of this it SHALL end before the price row and the bags and lie over the addon's other windows instead. Once dragged, it SHALL open where the player left it. An open window SHALL NOT move because another one opens.

#### Scenario: Alone
- **WHEN** the player opens the window for the first time and no other window of the addon is open
- **THEN** it stands at the left edge, in the middle of the height, large or small with the same upper left corner

#### Scenario: The XP tracker was opened first
- **WHEN** the XP tracker stands at the left edge and the player opens the gold tracker for the first time
- **THEN** the gold tracker opens to the right of it without covering it, with the upper edges in line, and the XP tracker does not move

#### Scenario: Dragged before the update
- **WHEN** the player has dragged the window with v0.0.2-alpha and installs this version
- **THEN** the window still opens where it was left

## REMOVED Requirements

### Requirement: Looted items
**Reason**: it has scenarios about the bag panel, which is gone.
**Migration**: the rest goes on, with the price row, as "Vendor price of looted items".

### Requirement: Opening, moving and closing the window
**Reason**: it has scenarios about the bag panel, which is gone.
**Migration**: the rest goes on, with the price row, as "Opening, moving and closing the gold tracker".

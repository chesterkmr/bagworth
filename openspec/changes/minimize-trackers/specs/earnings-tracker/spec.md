## MODIFIED Requirements

### Requirement: Tracker window
In its large form the tracker window SHALL show gold per hour, the counted time, the coins, the items and their Total, and SHALL keep them up to date while a session runs. `tracker-windows` says what the small form shows. In neither form SHALL a state or an amount change the size of the window or move its buttons. The window SHALL stay readable with colorblind mode on, with the largest text size and with very large amounts.

#### Scenario: Clock runs
- **WHEN** a session runs and the window is open
- **THEN** the time advances with every second

#### Scenario: Buttons stay in place
- **WHEN** a note appears or goes, an amount grows, or the first button changes its word or, in the small form, its picture
- **THEN** the window keeps its size and all its buttons stay where they are

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and the items line is 12,345 gold 67 silver 89 copper
- **THEN** the whole amount is readable, with letters instead of coin icons and nothing cut off

### Requirement: Opening, moving and closing the window
The player SHALL be able to open and close the window with the Gold button on the bag panel, with `/baggregate tracker` and with the entry at the minimap, to close it with the X in its corner, and to move it by dragging, all of it in combat as well. The Gold button SHALL look pressed in while the window is open. The window SHALL stay open when the bags close and when Escape is pressed. Closing it MUST NOT stop the session. After login and `/reload` it SHALL be open or closed as `tracker-windows` describes.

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
- **THEN** the Gold button on the bag panel looks pressed in at first, and like any other button once the window is closed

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

### Requirement: Place of the tracker window
Until the player has dragged it, the window SHALL open at the left edge of the screen in the middle of its height. If another window of the addon stands there, it SHALL open to the right of it, with the upper edges in line. If the bag panel or an open bag is in the way, it SHALL open to the right of that. It SHALL be completely on the screen. Without room for all of this it SHALL end before the bag panel and the bags and lie over the addon's other windows instead. Once dragged, it SHALL open where the player left it. An open window SHALL NOT move because another one opens.

#### Scenario: Alone
- **WHEN** the player opens the window for the first time and no other window of the addon is open
- **THEN** it stands at the left edge, in the middle of the height, large or small with the same upper left corner

#### Scenario: The XP tracker was opened first
- **WHEN** the XP tracker stands at the left edge and the player opens the gold tracker for the first time
- **THEN** the gold tracker opens to the right of it without covering it, with the upper edges in line, and the XP tracker does not move

#### Scenario: Dragged before the update
- **WHEN** the player has dragged the window with v0.0.2-alpha and installs this version
- **THEN** the window still opens where it was left

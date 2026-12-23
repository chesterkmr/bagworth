## MODIFIED Requirements

### Requirement: XP window
In its large form the window SHALL show XP per hour, the counted time, the bar, the time to the next level, the rested XP, Kills, Quests, Other and Total, and keep them up to date. `tracker-windows` says what the small form shows. In neither form SHALL a state or an amount change its size or move its buttons. Every name and value SHALL be readable in every language of the client and at the largest text size.

#### Scenario: Buttons stay in place
- **WHEN** the note of the first minute goes, an amount grows from 0 to 1,234,567, or the first button changes its word
- **THEN** the window keeps its size and both buttons stay where they are

#### Scenario: Largest text
- **WHEN** the text size is set to its maximum while the window is open
- **THEN** nothing is cut off or overlaps, and the upper left corner of the window stays

#### Scenario: Colorblind mode
- **WHEN** colorblind mode is on
- **THEN** every row has its name, and the parts of the bar differ in brightness and height, not only in color

#### Scenario: Beside a window of the game
- **WHEN** the window stands beside a window of the game
- **THEN** both look as if they belong to the same interface

### Requirement: Opening, moving and closing the XP window
The player SHALL be able to open and close the window with the XP button on the bag panel, with `/baggregate xp` and with the entry at the minimap, to close it with the X in its corner, and to move it by dragging, all of it in combat as well. The buttons at the bottom of the bag panel SHALL read Filter, Gold and XP, and XP SHALL look pressed in while the window is open. The window SHALL stay open when the bags close and when Escape is pressed. Closing it MUST NOT stop the session. After login and `/reload` it SHALL be open or closed as `tracker-windows` describes.

#### Scenario: Open and close
- **WHEN** the player presses XP on the bag panel, and then types `/baggregate xp`
- **THEN** the window opens and the button looks pressed in, and then the window closes and the button looks like any other

#### Scenario: Bags and Escape
- **WHEN** the window is open, and the player closes the bags and presses Escape
- **THEN** the window stays open

#### Scenario: In combat
- **WHEN** the player is in combat, opens the window, drags it and closes it with the X
- **THEN** it does all of that, and the game reports no blocked action

#### Scenario: Closed while running
- **WHEN** a session runs, the player closes the window, kills a creature for 50 XP and opens the window again
- **THEN** the time has gone on and Kills has grown by 50

#### Scenario: Session waiting after login
- **WHEN** the player logs in with a character that has an XP session and had left the window open
- **THEN** the window is open and shows it

#### Scenario: No session after login
- **WHEN** the player logs in with a character that has no XP session and had left the window closed
- **THEN** the window is closed

### Requirement: Place of the XP window
Until the player has dragged it, the window SHALL open at the left edge of the screen in the middle of its height. If another window of the addon stands there, it SHALL open to the right of it, with the upper edges in line. If the bag panel or an open bag is in the way, it SHALL open to the right of that. It SHALL be completely on the screen. Without room for all of this it SHALL end before the bag panel and the bags and lie over the addon's other windows instead. Once dragged, it SHALL open where the player left it. An open window SHALL NOT move because another one opens.

#### Scenario: Alone
- **WHEN** the player opens the XP window for the first time and no other window of the addon is open
- **THEN** it stands at the left edge, in the middle of the height, large or small with the same upper left corner

#### Scenario: Beside the gold tracker
- **WHEN** the gold tracker stands at the left edge and the player opens the XP window for the first time
- **THEN** it opens to the right of the gold tracker without covering it, with the upper edges in line

#### Scenario: No room
- **WHEN** the gold tracker, the bag panel and the bags are open at the largest text size, and neither between them nor to the right of them is enough room for the XP window
- **THEN** the XP window ends just before the bag panel and lies over a part of the gold tracker

#### Scenario: Bag panel in the middle
- **WHEN** the player has opened the bag panel in the middle of the screen with `/baggregate`, and the XP window fits to the right of it but not between it and the gold tracker
- **THEN** the XP window opens to the right of the bag panel and covers nothing

#### Scenario: Dragged
- **WHEN** the player drags the window, closes it, logs out, logs in and opens it
- **THEN** it opens where it was left, also if another window stands there

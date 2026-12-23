## MODIFIED Requirements

### Requirement: History window
The history SHALL open and close with a button in the gold tracker, which looks pressed in while the history is open. It SHALL also close with Escape and with its own X, and SHALL stay open when the tracker closes. A new entry SHALL appear in an open history window at once.

#### Scenario: Nothing saved yet
- **WHEN** the player opens the history and no session was ever saved
- **THEN** the window says that there are no sessions yet and that Reset in the gold tracker saves one

#### Scenario: Last entry deleted
- **WHEN** the player deletes the only entry
- **THEN** the window shows the same message as when nothing was saved yet

#### Scenario: Escape
- **WHEN** the history and the tracker are open and the player presses Escape
- **THEN** the history closes and the tracker stays open

#### Scenario: Saving while it is open
- **WHEN** the history is open and the player resets a session that is worth saving
- **THEN** its entry appears in the list without reopening the window, and lights up briefly

### Requirement: Place of the history window
Until the player has dragged it, the history SHALL open beside the gold tracker, on the side with more room and with the lower edges in line. If the XP tracker, the bag panel or an open bag is in the way, it SHALL open beyond it. It SHALL be moved as far as needed to be completely on the screen. Without room for all of this on that side it SHALL lie over the addon's other windows instead, and to the right of the gold tracker it SHALL end before the bag panel and the bags. Once dragged, it SHALL open where the player left it.

#### Scenario: Beside the tracker
- **WHEN** the gold tracker stands in the left half of the screen, no XP tracker is open, and the player opens the history for the first time
- **THEN** it opens to the right of the gold tracker, with the lower edges in line

#### Scenario: Beyond the XP tracker
- **WHEN** the gold tracker stands at the left edge with the XP tracker beside it, and the player opens the history for the first time
- **THEN** it opens to the right of the XP tracker and covers neither

#### Scenario: Bag panel in the middle
- **WHEN** both trackers stand at the left edge, the player has opened the bag panel in the middle of the screen with `/baggregate`, and opens the history for the first time
- **THEN** the history opens to the right of the bag panel, if the screen has room for it there, and covers nothing

#### Scenario: Tracker on the right
- **WHEN** the gold tracker was dragged to the right half of the screen and the player opens the history for the first time
- **THEN** it opens to the left of the gold tracker, and further left if the bag panel or a bag is there

#### Scenario: No room
- **WHEN** both trackers and the bag panel are open at the largest text size, and there is no room left for the history, not even to the right of the bags
- **THEN** it ends just before the bag panel and lies over the trackers

#### Scenario: Dragged
- **WHEN** the player drags the history, closes it and opens it again
- **THEN** it opens at the place where it was left

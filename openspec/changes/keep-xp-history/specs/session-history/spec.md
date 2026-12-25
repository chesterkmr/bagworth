## MODIFIED Requirements

### Requirement: Place of the history window
Until the player has dragged it, the history SHALL open beside the gold tracker, on the side with more room and with the upper edges in line. If the XP tracker, the XP history, the bag panel or an open bag is in the way, it SHALL open beyond it. It SHALL be moved as far as needed to be completely on the screen. Without room for all of this on that side it SHALL lie over the addon's other windows instead, and to the right of the gold tracker it SHALL end before the bag panel and the bags. To the left, where it would lie over the bag panel or a bag, it SHALL open to the right of the gold tracker instead, by the same rules. Once dragged, it SHALL open where the player left it.

#### Scenario: Beside the tracker
- **WHEN** the gold tracker stands in the left half of the screen, no XP tracker is open, and the player opens the history for the first time
- **THEN** it opens to the right of the gold tracker, with the upper edges in line

#### Scenario: Beyond the XP tracker
- **WHEN** the gold tracker stands at the left edge with the XP tracker beside it, and the player opens the history for the first time
- **THEN** it opens to the right of the XP tracker and covers neither

#### Scenario: Beyond the XP history
- **WHEN** both trackers stand at the left edge with the XP history beside them, and the player opens the gold history for the first time
- **THEN** it opens to the right of the XP history, if the screen has room for it there, and the XP history does not move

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

#### Scenario: The other side is free
- **WHEN** the gold tracker stands in the right half of the screen, an open bag or the bag panel leaves no room on its left, there is room on its right, and the player opens the history for the first time
- **THEN** it opens to the right of the gold tracker and covers neither the panel nor a bag

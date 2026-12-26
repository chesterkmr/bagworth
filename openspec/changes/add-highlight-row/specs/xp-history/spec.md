## MODIFIED Requirements

### Requirement: Place of the XP history
Until the player has dragged it, the XP history SHALL open beside the XP tracker, on the side with more room and with the upper edges in line. It SHALL go past the addon's other windows, the price row and open bags by the same rules as the gold history beside the gold tracker, and SHALL be completely on the screen. Without room for all of this it SHALL lie over the addon's other windows. Once dragged, it SHALL open where the player left it. An open window SHALL NOT move because another one opens.

#### Scenario: Beside the tracker
- **WHEN** the XP tracker stands alone at the left edge and the player opens the XP history for the first time
- **THEN** it opens to the right of the XP tracker, with the upper edges in line

#### Scenario: Four windows
- **WHEN** both trackers and the gold history stand side by side from the left edge, the bags are closed, the screen has room, and the player opens the XP history for the first time
- **THEN** it opens to the right of the gold history and covers nothing

#### Scenario: No room
- **WHEN** both trackers, the gold history and the price row are open on a small screen, and the player opens the XP history for the first time
- **THEN** it is completely on the screen and lies over the gold history, in front of it

#### Scenario: Dragged
- **WHEN** the player drags the XP history, closes it, types `/reload` and opens it again
- **THEN** it opens at the place where it was left

## MODIFIED Requirements

### Requirement: Small form of a tracker
Each tracker SHALL have a small and a large form, and a red arrow beside its X SHALL switch between them, in combat as well. The small form SHALL be as wide as the large one and show the title, the number and the counted time, or "--" for each of them that the large form would show as "--". While its session is paused it SHALL say "Paused". At the highest level the small XP tracker SHALL say "Max Level" in place of the time. The small form SHALL NOT light up or move when something is counted. Switching SHALL NOT change the session. The two histories SHALL have no small form. Each SHALL be opened from the large form of its own tracker only, and SHALL stay open and where it is when the form of a tracker changes.

#### Scenario: Minimize
- **WHEN** the gold tracker is large with a running session, and the player clicks the arrow
- **THEN** only title, number and time are left, the window has the same width and the same upper left corner, and the arrow is still under the pointer
- **AND** clicking it again brings the large form back with everything it showed before

#### Scenario: Loot while small
- **WHEN** a session runs in the small form and the player loots 3 silver
- **THEN** the number is up to date at once and nothing lights up
- **AND** the large form shows the 3 silver when the player opens it, without lighting up for them

#### Scenario: Changed settings while small
- **WHEN** the player changes the text size or switches colorblind mode on while a tracker is small
- **THEN** it stays small and readable, keeps its upper left corner unless it would leave the screen, and the large form fits the new setting when the player opens it

#### Scenario: Highest level reached while small
- **WHEN** the XP tracker is small, a session runs, and the character reaches the highest level
- **THEN** the light goes out, "Max Level" stands in place of the time, the number stays, and the play button cannot be pressed

#### Scenario: History open while the gold tracker gets small
- **WHEN** the gold history is open and the player makes the gold tracker small
- **THEN** the history stays open where it is, still closes with its X and with Escape, and opens again only after the gold tracker is large

#### Scenario: History open while the XP tracker gets small
- **WHEN** the XP history is open and the player makes the XP tracker small
- **THEN** the history stays open where it is, still closes with its X and with Escape, and opens again only after the XP tracker is large

#### Scenario: One small, one large
- **WHEN** both trackers are open and the player makes the gold tracker small
- **THEN** the XP tracker stays as it is

## MODIFIED Requirements

### Requirement: Tracker window
In its large form the tracker window SHALL show gold per hour, the counted time, the coins, the items and their Total, with TSM also the second value as `tracker-tsm` describes, and SHALL keep them up to date while a session runs. `tracker-windows` says what the small form shows. In neither form SHALL a state or an amount change the size of the window or move its buttons, with three exceptions, in which its upper left corner SHALL stay: it MAY get wider for an amount above 88,888 gold, it MAY get wider from 100 counted hours on, and it SHALL get higher when the second value comes and lower when the player switches that off. The window SHALL stay readable with colorblind mode on, with the largest text size and with very large amounts.

#### Scenario: Clock runs
- **WHEN** a session runs and the window is open
- **THEN** the time advances with every second

#### Scenario: Buttons stay in place
- **WHEN** a note appears or goes, an amount grows, or the first button changes its word or, in the small form, its picture
- **THEN** the window keeps its size and all its buttons stay where they are

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and the items line is 12,345 gold 67 silver 89 copper
- **THEN** the whole amount is readable, with letters instead of coin icons and nothing cut off

#### Scenario: More than 88,888 gold
- **WHEN** the row "Auction" reaches 1,234,567 gold at the largest text size
- **THEN** the whole amount is there, no name lies on it, and the upper left corner of the window has not moved

#### Scenario: 100 hours
- **WHEN** a session reaches 100:00:00 while it runs, and the player pauses it in the small form
- **THEN** time and "Paused" stand beside each other without touching

## MODIFIED Requirements

### Requirement: Why coins grow when others loot
From the first share of group coins that is counted until Reset, the tracker SHALL say "Coins: your share, whoever loots." in the line under its bar. While some loot could not be counted, that note SHALL stand there instead, otherwise during the first minute the note about the first minute, and otherwise, while the second value of `tracker-tsm` is shown and some items were counted without TSM, the note about that. In a session in which no share was counted the line MUST NOT appear.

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

#### Scenario: Share and TSM
- **WHEN** a share was counted, the first minute is over, and TSM was off for some items of the session while its value is shown
- **THEN** the window says that TSM was off for some of the loot, and the small form tells both when the player points at it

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
- **WHEN** the row "TSM" reaches 1,234,567 gold at the largest text size
- **THEN** the whole amount is there, no name lies on it, and the upper left corner of the window has not moved

#### Scenario: 100 hours
- **WHEN** a session reaches 100:00:00 while it runs, and the player pauses it in the small form
- **THEN** time and "Paused" stand beside each other without touching

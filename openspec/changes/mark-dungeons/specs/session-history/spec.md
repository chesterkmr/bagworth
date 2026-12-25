## MODIFIED Requirements

### Requirement: What an entry shows
Each entry SHALL show the date on which the session was started, the place that names it as `session-places` describes, its counted length, its gold per hour and the name of the character. Gold per hour SHALL be rounded as in the tracker: down to full silver from 1 gold up.

#### Scenario: Zone changed during the session
- **WHEN** the player presses Start in Westfall, spends 5 minutes there and 25 in Duskwood, and presses Reset
- **THEN** the entry shows Duskwood

#### Scenario: Session over several days
- **WHEN** a session is started on Monday, continued on Tuesday in another zone for a longer time, and reset on Tuesday
- **THEN** the entry shows Monday's date and the zone of Tuesday

#### Scenario: Large amounts in colorblind mode
- **WHEN** colorblind mode is on, the text size is at its maximum and an entry earned 12,345 gold 67 silver 89 copper per hour
- **THEN** it shows 12,345 gold 67 silver, with letters instead of coin icons and nothing cut off

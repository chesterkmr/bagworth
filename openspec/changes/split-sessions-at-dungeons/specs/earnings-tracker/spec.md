## MODIFIED Requirements

### Requirement: Starting a session
The tracker SHALL count time and loot only after the player presses Start. From then on a new session MAY follow the old one without another click, but only where `dungeon-sessions` says so. Without a session it SHALL show "--" for every value and offer Start.

#### Scenario: No session yet
- **WHEN** the player loots 5 silver without having pressed Start
- **THEN** gold per hour, time, coins, items and Total all show "--", and the window offers Start

#### Scenario: Start
- **WHEN** the player presses Start
- **THEN** the clock runs from 00:00:00, coins, items and Total show zero, and Pause and Reset are offered

### Requirement: Pause and resume
The player SHALL be able to pause and resume a session. Neither time nor loot SHALL count while it is paused. In another dungeon the button of a paused session SHALL say Start and not Resume, as `dungeon-sessions` describes.

#### Scenario: Loot during a pause
- **WHEN** a session is paused at 00:10:00, the player waits 5 minutes and loots 1 silver, then presses Resume
- **THEN** the clock continues from 00:10:00 and that silver is not counted

#### Scenario: Paused is visible
- **WHEN** a session is paused
- **THEN** the window says so in words and offers Resume, or Start where `dungeon-sessions` says so

### Requirement: Why coins grow when others loot
From the first share of group coins that is counted until the session ends, the tracker SHALL say "Coins include your group share." in the line under its bar. While one of the two notes of `dungeon-sessions` applies, that note SHALL stand there instead, otherwise, while some loot could not be counted, the note about that, otherwise during the first minute the note about the first minute, and otherwise, while the second value of `tracker-tsm` is shown and some items were counted without TSM, the note about that. In a session in which no share was counted the line MUST NOT appear.

#### Scenario: First share
- **WHEN** a session has run for 5 minutes and the first share of group coins is counted
- **THEN** the coins line grows, and the window says at the same moment "Coins include your group share."

#### Scenario: Playing alone
- **WHEN** the player loots coins alone during the whole session
- **THEN** the window never says anything about a share

#### Scenario: Share in the first minute
- **WHEN** the first share is counted after 20 seconds
- **THEN** the window keeps saying that gold per hour is shown after one minute, and explains the share as soon as the minute is over

#### Scenario: Share and hidden loot
- **WHEN** a share was counted and the game hides a loot message in the same session, in whichever order
- **THEN** the window says until the session ends that some loot could not be counted, and nothing about the share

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

#### Scenario: Share right after another dungeon
- **WHEN** a new session has begun in another dungeon, "Your last session was saved." stands under the bar, and the first share of group coins is counted after 2 minutes
- **THEN** the large form says so until five minutes are counted and explains the share only then, and the small form tells both when the player points at it

### Requirement: Hidden or unreadable loot messages
When the game keeps a loot message from the addon during a running session, or the amount in the player's own coin message cannot be read or comes with a second amount, the tracker SHALL mark the session as incomplete. The mark SHALL stay until the session ends, by Reset or in another dungeon as `dungeon-sessions` describes. In the large form the two notes of `dungeon-sessions` SHALL stand in front of the one about it.

#### Scenario: Hidden message in a dungeon
- **WHEN** a session runs in a dungeon and the game hides one loot message from the addon
- **THEN** the window says that some loot could not be counted, and keeps saying so after the player leaves the dungeon

#### Scenario: Coins with a second amount
- **WHEN** the game reports 5 silver of the player's own coins together with 1 silver for a guild bank
- **THEN** coins do not change, and the window says that some loot could not be counted

#### Scenario: Nothing hidden
- **WHEN** every loot message of the session could be read and none named a second amount
- **THEN** the window shows no such note

#### Scenario: Hidden message in the first minute
- **WHEN** a loot message is hidden during the first minute
- **THEN** the note that some loot could not be counted takes the place of the note about the first minute

#### Scenario: Hidden message right after another dungeon
- **WHEN** a new session has begun in another dungeon, "Your last session was saved." stands under the bar, and the game hides a loot message after 2 minutes
- **THEN** the large form keeps saying that the last session was saved, and says that some loot could not be counted as soon as five minutes are counted
- **AND** the small form tells both at once when the player points at it

#### Scenario: The mark belongs to its session
- **WHEN** some loot of a session could not be counted, and a new session begins in another dungeon
- **THEN** the saved session is incomplete, and the new one is not

### Requirement: Logout and reload
A session SHALL survive logging out and reloading the interface. After a logout it SHALL be paused until the player presses Resume, or Start where `dungeon-sessions` says so. After a reload a running session SHALL continue by itself. Time offline MUST NOT count.

#### Scenario: Logging out overnight
- **WHEN** a session is running at 00:42:00, the player logs out and logs in 8 hours later
- **THEN** the session is paused at 00:42:00 with its coins and items unchanged

#### Scenario: Reload while running
- **WHEN** a session is running and the player types `/reload`
- **THEN** the clock continues without a click, with coins and items unchanged

#### Scenario: Reload while paused
- **WHEN** a session is paused and the player types `/reload`
- **THEN** it is still paused

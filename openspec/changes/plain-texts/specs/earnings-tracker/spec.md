## MODIFIED Requirements

### Requirement: Looted coins
While a session runs, the tracker SHALL add the coins the player loots. In a group it SHALL add only the player's own share, whoever loots.

#### Scenario: Alone
- **WHEN** the player loots 1 gold 22 silver 35 copper alone
- **THEN** the coins line grows by exactly that amount

#### Scenario: Group share
- **WHEN** a group of 5 loots 10 silver and the player's share is 2 silver
- **THEN** the coins line grows by 2 silver

#### Scenario: Someone else's coins
- **WHEN** the game reports coins looted by another player
- **THEN** the coins line does not change

#### Scenario: Another member loots
- **WHEN** another member of the group loots a corpse with 10 silver and a sword, and the game reports that member's loot and the player's share of 2 silver
- **THEN** the coins line grows by 2 silver, once, and the items line does not change
- **AND** after the first minute the window says "Coins include your group share."

### Requirement: Why coins grow when others loot
From the first share of group coins that is counted until Reset, the tracker SHALL say "Coins include your group share." in the line under its bar. While some loot could not be counted, that note SHALL stand there instead, otherwise during the first minute the note about the first minute, and otherwise, while the second value of `tracker-tsm` is shown and some items were counted without TSM, the note about that. In a session in which no share was counted the line MUST NOT appear.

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

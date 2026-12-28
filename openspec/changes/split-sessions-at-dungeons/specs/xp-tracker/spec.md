## MODIFIED Requirements

### Requirement: Starting an XP session
The XP tracker SHALL count time and XP only after the player presses Start in it. From then on a new session MAY follow the old one without another click, but only where `dungeon-sessions` says so. Without a session it SHALL show "--" for XP per hour, the time, the time to the next level, Kills, Quests, Other and Total, and offer Start. The rested XP and the bar of the level SHALL be shown with and without a session. While the game does not say yet how much XP the level needs, Start SHALL do nothing.

#### Scenario: No session yet
- **WHEN** the player earns 50 XP without having pressed Start
- **THEN** XP per hour, time, time to the next level, Kills, Quests, Other and Total show "--", and the window offers Start
- **AND** the bar shows how full the level is, and the rested row shows how much rested XP is left

#### Scenario: Start
- **WHEN** the player presses Start
- **THEN** the clock runs from 00:00:00, Kills, Quests, Other and Total show 0, and Pause and Reset are offered

#### Scenario: Start before the level is known
- **WHEN** the game does not say yet how much XP the level needs, and the player presses Start
- **THEN** no session starts, and Start works as soon as the game says it

### Requirement: Every gain counts exactly
While a session runs, Total SHALL grow by exactly the XP the character gains, whatever the source, and also across a new level, a loading screen and `/reload`. XP the character had before MUST NOT count. Where a new session follows the old one in another dungeon, each gain SHALL be in exactly one of the two.

#### Scenario: Compared with the game's own bar
- **WHEN** a session starts at 201 of 400 XP and the game's bar later shows 353 of 400
- **THEN** Total shows 152

#### Scenario: New level
- **WHEN** a session runs at 353 of 400 XP and the character gains 50 XP, which leaves 3 of 900 on the next level
- **THEN** Total grows by 50 and never drops or jumps in between

#### Scenario: Several levels in one session
- **WHEN** the character reaches three new levels one after the other during a session
- **THEN** Total is the sum of everything gained since Start

#### Scenario: Gained while the interface reloads
- **WHEN** a session runs, and a gain of 40 XP arrives while the player reloads the interface
- **THEN** Total includes the 40 XP after the reload

#### Scenario: Loading screen
- **WHEN** a session runs, and the player goes through a loading screen to a place where it goes on, for example back into the same dungeon
- **THEN** the clock and the amounts go on, and nothing is counted twice or lost

#### Scenario: XP switched off
- **WHEN** a session runs and the character gains no XP, because the player has switched it off
- **THEN** the amounts stay and the clock runs on

#### Scenario: Loading screen into another dungeon
- **WHEN** an XP session of 40 minutes runs in Stratholme with 5,000 XP, 60 more come during the loading screen, the player enters Scholomance and gains 300 there
- **THEN** both sessions together have 5,360 XP, also if the 60 brought a new level: the 60 are in the saved one if the game has reported them before the new one begins, and otherwise in the new one, even if the game's own bar already shows them at the door

### Requirement: Pausing an XP session
The player SHALL be able to pause and resume the session. Neither time nor XP SHALL count while it is paused. In another dungeon the button of a paused session SHALL say Start and not Resume, as `dungeon-sessions` describes. While the game does not say how much XP the level needs, neither of the two SHALL do anything. Pause SHALL always work.

#### Scenario: XP during a pause
- **WHEN** a session is paused at 00:10:00 with 500 XP, the character earns 200 XP, also across a new level, and the player presses Resume
- **THEN** the clock continues from 00:10:00 and Total still shows 500

#### Scenario: Paused is visible
- **WHEN** a session is paused
- **THEN** the window says so in words and offers Resume, or Start where `dungeon-sessions` says so

#### Scenario: Resume before the level is known
- **WHEN** a session is paused, the game does not say yet how much XP the level needs, and the player presses Resume
- **THEN** the session stays paused, and Resume works as soon as the game says it, without counting XP from the pause

### Requirement: XP session after logout and reload
A session SHALL survive logging out and reloading the interface, with all XP gained until then. After a logout it SHALL be paused until the player presses Resume, or Start where `dungeon-sessions` says so. After a reload a running session SHALL go on by itself. Time and XP between a logout and that click MUST NOT count.

#### Scenario: Logout right after a kill
- **WHEN** Total shows 1,234 and the player logs out and in again
- **THEN** the session is paused, with 1,234 XP, the same split and the same time

#### Scenario: Reload while running
- **WHEN** a session is running and the player types `/reload`
- **THEN** the clock continues without a click, with all amounts unchanged

#### Scenario: Reload while paused
- **WHEN** a session is paused and the player types `/reload`
- **THEN** it is still paused

#### Scenario: Two characters
- **WHEN** one character has an XP session and the player logs in with another
- **THEN** the other character has none, and the first still has its session when the player returns to it

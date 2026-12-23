## Purpose

Measures how much XP per hour a player earns during a session that they start, pause and reset themselves, where that XP came from, and how long the next level will take.

## ADDED Requirements

### Requirement: Starting an XP session
The XP tracker SHALL count time and XP only after the player presses Start in it. Without a session it SHALL show "--" for XP per hour, the time, the time to the next level, Kills, Quests, Other and Total, and offer Start. The rested XP and the bar of the level SHALL be shown with and without a session. While the game does not say yet how much XP the level needs, Start SHALL do nothing.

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
While a session runs, Total SHALL grow by exactly the XP the character gains, whatever the source, and also across a new level, a loading screen and `/reload`. XP the character had before MUST NOT count.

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
- **WHEN** a session runs and the player enters a dungeon
- **THEN** the clock and the amounts go on, and nothing is counted twice or lost

#### Scenario: XP switched off
- **WHEN** a session runs and the character gains no XP, because the player has switched it off
- **THEN** the amounts stay and the clock runs on

### Requirement: Kills, Quests and Other
The tracker SHALL show the XP of the session in three rows. Kills SHALL hold the XP the game reports for a dead creature, with its rested and group bonus. Quests SHALL hold the XP the game reports for a finished quest. Other SHALL hold everything else, such as discoveries and XP whose source the game did not name, hid or named too late. The three rows SHALL add up to Total at every moment. During a session no row SHALL ever show less than before.

#### Scenario: A kill
- **WHEN** the game reports that a creature died and gave 50 XP
- **THEN** Kills and Total grow by 50 at the same moment, and the Kills row lights up briefly

#### Scenario: A kill with a rested bonus in two steps
- **WHEN** the game reports 98 XP for a kill and its bar grows by 49 and shortly after by another 49
- **THEN** Kills grows by 98 in total and Other does not change

#### Scenario: The bar moves before the message
- **WHEN** the game's bar grows by 50 and the message about the kill comes half a second later
- **THEN** Kills grows by 50, and Other has not changed at any time

#### Scenario: A quest
- **WHEN** the player hands in a quest that gives 170 XP
- **THEN** Quests and Total grow by 170, although the game writes more than one line about it

#### Scenario: A kill and a quest at once
- **WHEN** a kill of 50 XP and a quest of 170 XP arrive in one step of 220
- **THEN** Kills grows by 50 and Quests by 170

#### Scenario: A discovery
- **WHEN** the character discovers an area and gains 60 XP
- **THEN** Other and Total grow by 60 together, at most two seconds later

#### Scenario: Message hidden or not understood
- **WHEN** the game hides the message about a kill of 50 XP from the addon, or the addon cannot read it
- **THEN** Other and Total grow by 50, at most two seconds later

#### Scenario: Quest reported too late
- **WHEN** a quest gives 170 XP and the game reports the quest only a minute later
- **THEN** the 170 XP stay in Other and Total is right

#### Scenario: A message without XP
- **WHEN** the game reports 50 XP for a kill and its bar does not move, and ten seconds later the character discovers an area for 60 XP
- **THEN** the 60 XP are in Other and Kills has not changed

### Requirement: XP in every language of the client
The tracker SHALL tell kills apart in every language the client has.

#### Scenario: German client
- **WHEN** the game runs in German, Russian or Korean and reports a kill of 1,234 XP with a rested bonus
- **THEN** Kills grows by 1,234

### Requirement: XP per hour
The tracker SHALL show Total divided by the counted time as XP per hour, rounded down to three digits followed by zeros. It SHALL cover the whole session. While a session runs, the number SHALL be at most 10 seconds old, and it SHALL be up to date at once when an amount changes. During the first minute of counted time it SHALL show "--" and say that it is shown after one minute. If the character reaches the highest level within that minute, the number SHALL stay "--" and the window SHALL NOT say so any more, because none will come.

#### Scenario: Half an hour
- **WHEN** 00:30:00 have been counted with 4,920 XP
- **THEN** XP per hour shows 9,840

#### Scenario: Rounded down
- **WHEN** the XP per hour are 13,962
- **THEN** the window shows 13,900

#### Scenario: Small number
- **WHEN** the XP per hour are 987
- **THEN** the window shows 987

#### Scenario: First minute
- **WHEN** 00:00:40 have been counted with 100 XP
- **THEN** XP per hour shows "--", the window says that it is shown after one minute, and Total already shows 100

#### Scenario: Level 60 in the first minute
- **WHEN** 00:00:30 have been counted at level 59 and the character reaches level 60
- **THEN** the clock stops, XP per hour stays "--", and the window no longer says that it is shown after one minute

#### Scenario: Nothing earned
- **WHEN** 00:05:00 have been counted without any XP
- **THEN** XP per hour shows 0

### Requirement: Time to the next level
The tracker SHALL show how long the missing XP of the level take at the present XP per hour, rounded down to full minutes, and renew it together with that number. It SHALL show "--" while XP per hour is unknown or 0.

#### Scenario: Less than an hour
- **WHEN** 4,000 XP are missing and the session makes 6,000 XP per hour
- **THEN** the row shows 40 minutes

#### Scenario: More than an hour
- **WHEN** 6,500 XP are missing and the session makes 6,000 XP per hour
- **THEN** the row shows 1 hour and 5 minutes

#### Scenario: Almost there
- **WHEN** the missing XP take less than a minute
- **THEN** the row says less than one minute and not 0

#### Scenario: Very slow
- **WHEN** the missing XP take 1,000 hours or more
- **THEN** the row says more than 999 hours

#### Scenario: Not known yet
- **WHEN** a session is in its first minute, or has made no XP
- **THEN** the row shows "--"

### Requirement: Rested XP
The tracker SHALL show how much rested XP is left, and keep it up to date while the window is open.

#### Scenario: Used up
- **WHEN** the rested XP run out during a session
- **THEN** the row shows 0, and the bar changes to the color the game's own bar has without rested XP

#### Scenario: More than the level needs
- **WHEN** the character has more rested XP than are missing to the next level
- **THEN** the row shows all of it, and the strip in the bar ends at the end of the bar

#### Scenario: Resting
- **WHEN** the window is open in an inn and the rested XP grow
- **THEN** the row follows

### Requirement: Bar of the level
The bar SHALL show the present level from 0 to full. What this session has earned in this level SHALL stand out from what was there before, and a strip SHALL show how far the rested XP reach. It SHALL be understandable without telling colors apart.

#### Scenario: Part of this session
- **WHEN** a session starts at 200 of 1,000 XP and earns 300
- **THEN** the bar is half full, the first fifth is dark and the rest of the filling is bright

#### Scenario: New level
- **WHEN** the character reaches a new level during a session
- **THEN** the bar starts anew and all of its filling is bright

#### Scenario: Earned while paused
- **WHEN** a session is paused and the character earns 100 XP
- **THEN** the dark part grows by them and the bright part stays as long as it was

#### Scenario: Earned while the window was closed
- **WHEN** a session is paused, the player closes the window, earns 200 XP and opens it again
- **THEN** the bar and the time to the next level fit the present XP at once, and Total has not changed

### Requirement: Pausing an XP session
The player SHALL be able to pause and resume the session. Neither time nor XP SHALL count while it is paused. While the game does not say how much XP the level needs, Resume SHALL do nothing. Pause SHALL always work.

#### Scenario: XP during a pause
- **WHEN** a session is paused at 00:10:00 with 500 XP, the character earns 200 XP, also across a new level, and the player presses Resume
- **THEN** the clock continues from 00:10:00 and Total still shows 500

#### Scenario: Paused is visible
- **WHEN** a session is paused
- **THEN** the window says so in words and offers Resume

#### Scenario: Resume before the level is known
- **WHEN** a session is paused, the game does not say yet how much XP the level needs, and the player presses Resume
- **THEN** the session stays paused, and Resume works as soon as the game says it, without counting XP from the pause

### Requirement: Resetting an XP session
Reset SHALL end the session and clear its time and amounts without asking. It SHALL work for a running and for a paused session. The session SHALL NOT appear in the history. Pointing at Reset, while it can be pressed, SHALL say: "Ends the session. XP sessions are not saved yet." It SHALL appear and go away as in the gold tracker.

#### Scenario: Reset while running
- **WHEN** the player presses Reset during a running XP session of an hour
- **THEN** the window shows the state without a session and offers Start, and the history has no new entry
- **AND** the line under the bar is empty

#### Scenario: Pointing at Reset
- **WHEN** an XP session runs or is paused and the player points at Reset
- **THEN** the window says that Reset ends the session and that XP sessions are not saved yet, until the pointer leaves or the player presses Reset

#### Scenario: Both trackers
- **WHEN** both trackers have a session and the player points at Reset in one and then in the other
- **THEN** the gold tracker says that the session is saved to the history, and the XP tracker that it is not saved yet

#### Scenario: Nothing to reset
- **WHEN** there is no XP session
- **THEN** Reset cannot be pressed, and pointing at it shows nothing

### Requirement: XP session after logout and reload
A session SHALL survive logging out and reloading the interface, with all XP gained until then. After a logout it SHALL be paused until the player presses Resume. After a reload a running session SHALL go on by itself. Time and XP between a logout and Resume MUST NOT count.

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

### Requirement: Independent of the gold tracker
The XP session and the gold session SHALL NOT influence each other.

#### Scenario: Only one runs
- **WHEN** both sessions run and the player presses Pause in the XP tracker and Reset in the gold tracker
- **THEN** the XP session is paused with its amounts, and the gold session is saved to the history and cleared

#### Scenario: Updated during a gold session
- **WHEN** a character has a gold session, settings and a history from v0.0.2-alpha, and the player installs this version
- **THEN** all of them are as before, and there is no XP session

### Requirement: Highest level
At the highest level the tracker SHALL say so in words and SHALL NOT let a session start or resume. A session that is running when the character reaches it SHALL stop by itself, with the XP up to that level counted. Its values SHALL stay until Reset.

#### Scenario: Opened at level 60
- **WHEN** a character of level 60 opens the window
- **THEN** it says "Max Level", the time to the next level and the rested row show "--", and Start cannot be pressed

#### Scenario: Reached during a session
- **WHEN** a session runs at level 59 with 300 XP missing, and a quest gives 500 XP
- **THEN** Total grows by 300, the clock stops, XP per hour and the amounts stay, and only Reset can be pressed

### Requirement: XP window
The window SHALL show XP per hour, the counted time, the bar, the time to the next level, the rested XP, Kills, Quests, Other and Total, and keep them up to date. No state and no amount SHALL change its size or move its buttons. Every name and value SHALL be readable in every language of the client and at the largest text size.

#### Scenario: Buttons stay in place
- **WHEN** the note of the first minute goes, an amount grows from 0 to 1,234,567, or the first button changes its word
- **THEN** the window keeps its size and both buttons stay where they are

#### Scenario: Largest text
- **WHEN** the text size is set to its maximum while the window is open
- **THEN** nothing is cut off or overlaps, and the upper left corner of the window stays

#### Scenario: Colorblind mode
- **WHEN** colorblind mode is on
- **THEN** every row has its name, and the parts of the bar differ in brightness and height, not only in color

#### Scenario: Beside a window of the game
- **WHEN** the window stands beside a window of the game
- **THEN** both look as if they belong to the same interface

### Requirement: Opening, moving and closing the XP window
The player SHALL be able to open and close the window with the XP button on the bag panel and with `/baggregate xp`, to close it with the X in its corner, and to move it by dragging, all of it in combat as well. The buttons at the bottom of the bag panel SHALL read Filter, Gold and XP, and XP SHALL look pressed in while the window is open. The window SHALL stay open when the bags close and when Escape is pressed. Closing it MUST NOT stop the session.

#### Scenario: Open and close
- **WHEN** the player presses XP on the bag panel, and then types `/baggregate xp`
- **THEN** the window opens and the button looks pressed in, and then the window closes and the button looks like any other

#### Scenario: Bags and Escape
- **WHEN** the window is open, and the player closes the bags and presses Escape
- **THEN** the window stays open

#### Scenario: In combat
- **WHEN** the player is in combat, opens the window, drags it and closes it with the X
- **THEN** it does all of that, and the game reports no blocked action

#### Scenario: Closed while running
- **WHEN** a session runs, the player closes the window, kills a creature for 50 XP and opens the window again
- **THEN** the time has gone on and Kills has grown by 50

#### Scenario: Session waiting after login
- **WHEN** the player logs in with a character that has an XP session
- **THEN** the window is open and shows it

#### Scenario: No session after login
- **WHEN** the player logs in with a character that has no XP session
- **THEN** the window is closed

### Requirement: Place of the XP window
Until the player has dragged it, the window SHALL open at the left edge of the screen in the middle of its height. If another window of the addon stands there, it SHALL open to the right of it, with the lower edges in line. If the bag panel or an open bag is in the way, it SHALL open to the right of that. It SHALL be completely on the screen. Without room for all of this it SHALL end before the bag panel and the bags and lie over the addon's other windows instead. Once dragged, it SHALL open where the player left it. An open window SHALL NOT move because another one opens.

#### Scenario: Alone
- **WHEN** the player opens the XP window for the first time and no other window of the addon is open
- **THEN** it stands at the left edge, in the middle of the height

#### Scenario: Beside the gold tracker
- **WHEN** the gold tracker stands at the left edge and the player opens the XP window for the first time
- **THEN** it opens to the right of the gold tracker without covering it, with the lower edges in line

#### Scenario: No room
- **WHEN** the gold tracker, the bag panel and the bags are open at the largest text size, and neither between them nor to the right of them is enough room for the XP window
- **THEN** the XP window ends just before the bag panel and lies over a part of the gold tracker

#### Scenario: Bag panel in the middle
- **WHEN** the player has opened the bag panel in the middle of the screen with `/baggregate`, and the XP window fits to the right of it but not between it and the gold tracker
- **THEN** the XP window opens to the right of the bag panel and covers nothing

#### Scenario: Dragged
- **WHEN** the player drags the window, closes it, logs out, logs in and opens it
- **THEN** it opens where it was left, also if another window stands there

## Purpose

Lets a player keep the gold tracker and the XP tracker small or out of sight while a session goes on, brings each window back as it was left, and gives both one entry in the game's addon list at the minimap.

## ADDED Requirements

### Requirement: Small form of a tracker
Each tracker SHALL have a small and a large form, and a red arrow beside its X SHALL switch between them, in combat as well. The small form SHALL be as wide as the large one and show the title, the number and the counted time, or "--" for each of them that the large form would show as "--". While its session is paused it SHALL say "Paused". At the highest level the small XP tracker SHALL say "Max Level" in place of the time. The small form SHALL NOT light up or move when something is counted. Switching SHALL NOT change the session. The history SHALL have no small form. It SHALL be opened from the large gold tracker only, and SHALL stay open and where it is when the form of a tracker changes.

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
- **WHEN** the history is open and the player makes the gold tracker small
- **THEN** the history stays open where it is, still closes with its X and with Escape, and opens again only after the gold tracker is large

#### Scenario: One small, one large
- **WHEN** both trackers are open and the player makes the gold tracker small
- **THEN** the XP tracker stays as it is

### Requirement: Pause and play in the small form
The small form SHALL have one button that starts, pauses and resumes the session exactly as Start, Pause and Resume in the large form do. Its picture SHALL show what a click does. It SHALL NOT offer Reset.

#### Scenario: Pause and resume
- **WHEN** a session runs in the small form and the player clicks the button twice
- **THEN** the session is first paused, the light goes out and "Paused" appears, and then it runs again

#### Scenario: Start
- **WHEN** there is no session and the player clicks the button in the small form
- **THEN** a session starts as with Start in the large form

#### Scenario: Highest level
- **WHEN** the character has the highest level
- **THEN** the button in the small XP tracker cannot be pressed

### Requirement: What the small form tells on pointing
Where a requirement says that a tracker shows an amount or says something in its window, the small form SHALL do so while the player points at it, unless title, number, time, "Paused" or "Max Level" already say it. If several notes apply, it SHALL tell all of them, and in the order in which the large form prefers them. It SHALL stay up to date while the player points at it, and go when the pointer leaves, when the player drags the window and when the window closes. Pointing at the large form SHALL show nothing.

#### Scenario: Amounts
- **WHEN** the player points at the small gold tracker during a session
- **THEN** Total, Coins and Items appear beside the window with the amounts that the large form shows

#### Scenario: Several notes
- **WHEN** some loot could not be counted, a share of group coins was counted, and the player points at the small gold tracker
- **THEN** it says both "Some loot could not be counted." and "Coins: your share, whoever loots."

#### Scenario: Price arrives while pointing
- **WHEN** the player points at the small gold tracker while the price of a looted item is missing, and the price arrives
- **THEN** the note about loading goes and the amounts grow without moving the pointer

#### Scenario: After Reset
- **WHEN** the player presses Reset, makes the gold tracker small and points at it
- **THEN** it says "No session" and what became of the session

#### Scenario: XP
- **WHEN** the player points at the small XP tracker during a session
- **THEN** the time to the next level, the rested XP, Total, Kills, Quests and Other appear

#### Scenario: Interface hidden while pointing
- **WHEN** the player points at a small tracker and hides the whole interface
- **THEN** the amounts disappear with it, and the tracker is still small when the interface comes back

### Requirement: Hints at the buttons
Pointing at the X of a tracker SHALL say how to open the window again: "Open the window again with Gold on the bag panel.", in the XP tracker "with XP". While a session runs it SHALL first say "The session goes on.", and while one is paused or stopped at the highest level "The session is kept." Pointing at the arrow SHALL say Minimize or Maximize in the words of the game, and pointing at the button in the small form Start, Pause or Resume.

#### Scenario: Running session
- **WHEN** a gold session runs and the player points at the X, in either form
- **THEN** it says "The session goes on." and "Open the window again with Gold on the bag panel."

#### Scenario: Paused session
- **WHEN** an XP session is paused and the player points at the X
- **THEN** it says "The session is kept." and "Open the window again with XP on the bag panel."

#### Scenario: No session
- **WHEN** there is no session and the player points at the X
- **THEN** it says only how to open the window again

#### Scenario: Paused while pointing
- **WHEN** the player points at the pause button and clicks it
- **THEN** the hint changes from Pause to Resume without moving the pointer

### Requirement: Place when the form changes
The upper left corner of a tracker SHALL stay where it is when its form changes, and no other window SHALL move. If the large form would leave the lower edge of the screen, the window SHALL move up as far as needed, and Minimize SHALL bring it back to exactly the place it had when small, also after closing it, after `/reload` and after a logout. Only its left edge may end up further left, if a larger text has meanwhile made the window too wide for its place at the right edge of the screen. If the player has dragged the large form in the meantime, Minimize SHALL keep the new upper left corner. The tracker whose form changes SHALL come to the front, and it may cover other windows. A tracker that was never dragged SHALL open where its large form has room.

#### Scenario: At the lower edge of the screen
- **WHEN** the player drags the small gold tracker to the lower edge of the screen, clicks the arrow and clicks it again
- **THEN** the large form stands completely on the screen, and the small one is back exactly where it was

#### Scenario: Reload in between
- **WHEN** a tracker was moved up by Maximize, and the player types `/reload` and clicks Minimize
- **THEN** it goes back to the place it had when small

#### Scenario: Dragged in between
- **WHEN** a tracker was moved up by Maximize, and the player drags it to the middle of the screen and clicks Minimize
- **THEN** the upper left corner stays where the player has dragged it

#### Scenario: Large window let go below the edge
- **WHEN** the player drags a large tracker beyond the lower edge of the screen, lets go and clicks Minimize
- **THEN** the upper left corner stays where the player saw it

#### Scenario: Another text size in between
- **WHEN** a tracker was moved up by Maximize, and the player raises the text size and clicks Minimize
- **THEN** its upper edge goes back to where it was when small, or as close to it as the screen allows
- **AND** at the right edge of the screen the window may stand further left than before, because it was wider in between

#### Scenario: One tracker below the other
- **WHEN** the player has dragged a small tracker right below another small one and makes the upper one large
- **THEN** the upper one covers the lower one, and the lower one does not move

#### Scenario: Placed by an earlier version
- **WHEN** the player has dragged a tracker with v0.0.4-alpha, installs this version and clicks Minimize
- **THEN** the large form stands where it was left, and the small one has the same upper left corner

### Requirement: As the player left it
Each tracker SHALL remember for each character whether it is open or closed and whether it is small or large. After login and `/reload` it SHALL come back like that, with and without a session. Every way to open it SHALL bring back the form used last. Hiding the whole interface SHALL NOT count as closing. The first time a character logs in after the update, or at all, each tracker SHALL be large, and open only if there is a session for it.

#### Scenario: Closed stays closed
- **WHEN** a session runs, the player closes the window and types `/reload`
- **THEN** the window stays closed, and the session has gone on when the player opens it

#### Scenario: Small stays small
- **WHEN** the player makes a tracker small, closes it, logs out and in, and opens it with its button on the bag panel
- **THEN** it opens small

#### Scenario: Open without a session
- **WHEN** a tracker is open without a session and the player logs out and in
- **THEN** it is open again and shows "--"

#### Scenario: Update with a session
- **WHEN** the player had closed the gold tracker with a session in v0.0.4-alpha and installs this version
- **THEN** the gold tracker is open and large at the first login, and after closing it again it stays closed

#### Scenario: Two characters
- **WHEN** one character has closed the gold tracker and the player logs in with another who had left it open and small
- **THEN** it is open and small there, and still closed when the player returns to the first

#### Scenario: Other loading screens
- **WHEN** the player enters a dungeon
- **THEN** open windows stay open, closed ones closed, and no form changes

#### Scenario: Highest level
- **WHEN** a character of the highest level left the XP tracker open and small, and logs in
- **THEN** it is open and small and says "Max Level"

### Requirement: Chat line about a paused session out of sight
After login the addon SHALL write one line into the chat if a session is paused and its window is closed: "Baggregate: Your gold session is paused. Open it with Gold on the bag panel.", "Baggregate: Your XP session is paused. Open it with XP on the bag panel.", or for both "Baggregate: Your gold and XP sessions are paused. Open them with Gold and XP on the bag panel." It SHALL come a few seconds after the login, so that it follows the game's own first lines. It SHALL NOT come after `/reload` or another loading screen, for a window that is open in either form, or for an XP session at the highest level. The addon SHALL write at most one line for each login.

#### Scenario: Both closed
- **WHEN** the player logs in, both sessions are paused and both windows stay closed
- **THEN** the chat has one line that names both

#### Scenario: One open
- **WHEN** the player logs in with two paused sessions, the gold tracker comes back small and the XP tracker stays closed
- **THEN** the line names only the XP session

#### Scenario: Closed at logout while running
- **WHEN** a gold session runs, its window is closed, and the player logs out and in
- **THEN** the session is paused, the window stays closed, and the line says so

#### Scenario: Opened before the line
- **WHEN** the player opens the closed window, or resets the session, before the line has come
- **THEN** no line comes about that session

#### Scenario: Reload
- **WHEN** a session is paused, its window is closed, and the player types `/reload`
- **THEN** no line comes

#### Scenario: XP session at the highest level
- **WHEN** a character of the highest level logs in with closed windows, a paused gold session and an XP session that has stopped by itself
- **THEN** the line names only the gold session

### Requirement: Entry in the addon list at the minimap
The game's addon list at the minimap SHALL have one entry, Baggregate. A click SHALL open or close the gold tracker, a right-click the XP tracker, as their buttons on the bag panel do. Pointing at it SHALL tell for each tracker the number per hour and whether its session runs or is paused, with the counted time in full minutes, and what the two clicks do. For gold it SHALL also say if some loot could not be counted, while the price of a looted item is loading, and that items are not counted in a language where only coins count. Without a session it SHALL say "No session", and for XP at the highest level "Max Level".

#### Scenario: Click
- **WHEN** the gold tracker is closed and the player clicks the entry
- **THEN** the gold tracker opens in the form used last, with the sound of its button, and the list closes

#### Scenario: Right-click
- **WHEN** the XP tracker is open and the player right-clicks the entry
- **THEN** the XP tracker closes and its session goes on

#### Scenario: Pointing with both windows closed
- **WHEN** a gold session runs, an XP session is paused, both windows are closed, and the player points at the entry
- **THEN** it shows gold per hour with "Running" and XP per hour with "Paused", each with its time

#### Scenario: Price still loading
- **WHEN** a gold session has looted an item whose price is still missing, and the player points at the entry
- **THEN** it says under gold per hour that item information is loading, in the words of the window

#### Scenario: Korean client
- **WHEN** the game runs in Korean with a gold session, and the player points at the entry
- **THEN** it says under gold per hour that items are not counted in this language

#### Scenario: Highest level with a session
- **WHEN** the character has the highest level and an XP session with a number, and the player points at the entry
- **THEN** it shows that number with "Max Level" and not with "Paused"

#### Scenario: List hidden
- **WHEN** another addon hides the game's addon list
- **THEN** the buttons on the bag panel and the commands still open both trackers

#### Scenario: Bag panel being dragged
- **WHEN** the player drags the bag panel and a tracker that was never dragged is opened by a command at the same moment
- **THEN** the tracker opens beside the place where the panel is then, and neither the drag nor the panel changes

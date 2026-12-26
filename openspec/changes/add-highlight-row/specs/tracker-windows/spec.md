## ADDED Requirements

### Requirement: The entry in the addon list at the minimap
The game's addon list at the minimap SHALL have one entry, Baggregate. A click SHALL open or close the gold tracker, as its entry in the menu of the gear does. If the gold tracker is switched off, a click SHALL do so with the XP tracker, and if both are switched off, with the price row, as `/baggregate` does. A right-click SHALL always open the options page. Pointing at the entry SHALL tell for each tracker that is switched on the number per hour and whether its session runs or is paused, with the counted time in full minutes, and it SHALL always tell what the two clicks do. For gold it SHALL also say if some loot could not be counted, while the price of a looted item is loading, and that items are not counted in a language where only coins count. Without a session it SHALL say "No session", and for XP at the highest level "Max Level".

#### Scenario: Click
- **WHEN** the gold tracker is closed and the player clicks the entry
- **THEN** the gold tracker opens in the form used last, with a sound, and the list closes

#### Scenario: Click with gold switched off
- **WHEN** the gold tracker is switched off and the player points at the entry and clicks it
- **THEN** the tooltip has shown only XP and "<Click for the XP tracker>", and the XP tracker opens

#### Scenario: Click with both switched off
- **WHEN** both trackers are switched off and the player points at the entry and clicks it
- **THEN** the tooltip has shown only the name and what the clicks do, with "<Click for the price row>", and the price row opens

#### Scenario: Right-click
- **WHEN** the player right-clicks the entry outside a fight, with any tracker on or off
- **THEN** the options page opens, and neither tracker opens or closes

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
- **THEN** the menu of the gear and the commands still open both trackers, and `/baggregate options` still opens the options page

#### Scenario: Price row being dragged
- **WHEN** no bag is open, the player drags the price row and a tracker that was never dragged is opened by a command at the same moment
- **THEN** the tracker opens beside the place where the row is then, and neither the drag nor the row changes

## MODIFIED Requirements

### Requirement: Hints at the buttons
Pointing at the X of a tracker SHALL say how to open the window again: "Open the window again with the gear on the price row." While a session runs it SHALL first say "The session goes on.", and while one is paused or stopped at the highest level "The session is kept." Pointing at the arrow SHALL say Minimize or Maximize in the words of the game, and pointing at the button in the small form Start, Pause or Resume.

#### Scenario: Running session
- **WHEN** a gold session runs and the player points at the X, in either form
- **THEN** it says "The session goes on." and "Open the window again with the gear on the price row."

#### Scenario: Paused session
- **WHEN** an XP session is paused and the player points at the X
- **THEN** it says "The session is kept." and "Open the window again with the gear on the price row."

#### Scenario: No session
- **WHEN** there is no session and the player points at the X
- **THEN** it says only how to open the window again

#### Scenario: Paused while pointing
- **WHEN** the player points at the pause button and clicks it
- **THEN** the hint changes from Pause to Resume without moving the pointer

### Requirement: As the player left it
Each tracker SHALL remember for each character whether it is open or closed and whether it is small or large. After login and `/reload` it SHALL come back like that, with and without a session. Every way to open it SHALL bring back the form used last. Hiding the whole interface SHALL NOT count as closing. The first time a character logs in after the update, or at all, each tracker SHALL be large, and open only if there is a session for it.

#### Scenario: Closed stays closed
- **WHEN** a session runs, the player closes the window and types `/reload`
- **THEN** the window stays closed, and the session has gone on when the player opens it

#### Scenario: Small stays small
- **WHEN** the player makes a tracker small, closes it, logs out and in, and opens it with the menu of the gear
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
After login the addon SHALL write one line into the chat if a session is paused and its window is closed: "Baggregate: Your gold session is paused. Open it with the gear on the price row.", "Baggregate: Your XP session is paused. Open it with the gear on the price row.", or for both "Baggregate: Your gold and XP sessions are paused. Open them with the gear on the price row." It SHALL come a few seconds after the login, so that it follows the game's own first lines. It SHALL NOT come after `/reload` or another loading screen, for a window that is open in either form, for an XP session at the highest level, or for a tracker that is switched off. The addon SHALL write at most one line for each login.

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

#### Scenario: Tracker switched off
- **WHEN** both sessions are paused, both windows are closed, the gold tracker is switched off, and the player logs in
- **THEN** the line names only the XP session

## REMOVED Requirements

### Requirement: Entry in the addon list at the minimap
**Reason**: it has scenarios about the bag panel, which is gone.
**Migration**: the rest goes on, with the price row, as "The entry in the addon list at the minimap".

## MODIFIED Requirements

### Requirement: Chat line about a paused session out of sight
After login the addon SHALL write one line into the chat if a session is paused and its window is closed: "Baggregate: Your gold session is paused. Open it with Gold on the bag panel.", "Baggregate: Your XP session is paused. Open it with XP on the bag panel.", or for both "Baggregate: Your gold and XP sessions are paused. Open them with Gold and XP on the bag panel." It SHALL come a few seconds after the login, so that it follows the game's own first lines. It SHALL NOT come after `/reload` or another loading screen, for a window that is open in either form, for an XP session at the highest level, or for a tracker that is switched off. The addon SHALL write at most one line for each login.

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

### Requirement: Entry in the addon list at the minimap
The game's addon list at the minimap SHALL have one entry, Baggregate. A click SHALL open or close the gold tracker, as its button on the bag panel does. If the gold tracker is switched off, a click SHALL do so with the XP tracker, and if both are switched off, with the bag panel, as `/baggregate` does. A right-click SHALL always open the options page. Pointing at the entry SHALL tell for each tracker that is switched on the number per hour and whether its session runs or is paused, with the counted time in full minutes, and it SHALL always tell what the two clicks do. For gold it SHALL also say if some loot could not be counted, while the price of a looted item is loading, and that items are not counted in a language where only coins count. Without a session it SHALL say "No session", and for XP at the highest level "Max Level".

#### Scenario: Click
- **WHEN** the gold tracker is closed and the player clicks the entry
- **THEN** the gold tracker opens in the form used last, with the sound of its button, and the list closes

#### Scenario: Click with gold switched off
- **WHEN** the gold tracker is switched off and the player points at the entry and clicks it
- **THEN** the tooltip has shown only XP and "<Click for the XP tracker>", and the XP tracker opens

#### Scenario: Click with both switched off
- **WHEN** both trackers are switched off and the player points at the entry and clicks it
- **THEN** the tooltip has shown only the name and what the clicks do, with "<Click for the bag panel>", and the bag panel opens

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
- **THEN** the buttons on the bag panel and the commands still open both trackers, and Filter and `/baggregate options` still open the options page

#### Scenario: Bag panel being dragged
- **WHEN** the player drags the bag panel and a tracker that was never dragged is opened by a command at the same moment
- **THEN** the tracker opens beside the place where the panel is then, and neither the drag nor the panel changes

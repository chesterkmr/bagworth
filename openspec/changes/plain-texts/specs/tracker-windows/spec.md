## MODIFIED Requirements

### Requirement: What the small form tells on pointing
Where a requirement says that a tracker shows an amount or says something in its window, the small form SHALL do so while the player points at it, unless title, number, the line "Auction", time, "Paused" or "Max Level" already say it. If several notes apply, it SHALL tell all of them, and in the order in which the large form prefers them. While it shows the second value of a session, it SHALL end with what `auction-credit` says about it. It SHALL stay up to date while the player points at it, and go when the pointer leaves, when the player drags the window and when the window closes. Pointing at the large form SHALL show nothing, except at its buttons and at what says "Auction".

#### Scenario: Amounts
- **WHEN** the player points at the small gold tracker during a session
- **THEN** Total, Coins and Items appear beside the window with the amounts that the large form shows, and with TSM the row "Auction" below Total and the credit at the end

#### Scenario: Several notes
- **WHEN** some loot could not be counted, a share of group coins was counted, and the player points at the small gold tracker
- **THEN** it says both "Some loot could not be counted." and "Coins include your group share."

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
Pointing at the X of a tracker SHALL say how to open the window again: "Reopen this window with the gear on the price row." While a session runs it SHALL first say "Your session keeps running.", and while one is paused or stopped at the highest level "Your session is kept." Pointing at the arrow SHALL say Minimize or Maximize in the words of the game, and pointing at the button in the small form Start, Pause or Resume.

#### Scenario: Running session
- **WHEN** a gold session runs and the player points at the X, in either form
- **THEN** it says "Your session keeps running." and "Reopen this window with the gear on the price row."

#### Scenario: Paused session
- **WHEN** an XP session is paused and the player points at the X
- **THEN** it says "Your session is kept." and "Reopen this window with the gear on the price row."

#### Scenario: No session
- **WHEN** there is no session and the player points at the X
- **THEN** it says only how to open the window again

#### Scenario: Paused while pointing
- **WHEN** the player points at the pause button and clicks it
- **THEN** the hint changes from Pause to Resume without moving the pointer

### Requirement: Chat line about a paused session out of sight
After login the addon SHALL write one line into the chat if a session is paused and its window is closed: "Baggregate: Your gold session is paused. Type /baggregate tracker to open it.", "Baggregate: Your XP session is paused. Type /baggregate xp to open it.", or for both "Baggregate: Your gold and XP sessions are paused. Type /baggregate tracker or /baggregate xp to open them." It SHALL come a few seconds after the login, so that it follows the game's own first lines. It SHALL NOT come after `/reload` or another loading screen, for a window that is open in either form, for an XP session at the highest level, or for a tracker that is switched off. The addon SHALL write at most one line for each login.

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

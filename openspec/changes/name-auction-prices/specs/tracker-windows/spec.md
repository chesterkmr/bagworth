## MODIFIED Requirements

### Requirement: Nothing in our windows touches
In both trackers in both forms, in both histories and in the list of loot, every part SHALL keep at least these distances to the others, measured between the edges of what the player sees, coins where the game draws them. That SHALL hold with every text size, with coins and with letters, for every amount, with and without TSM, running, paused, loading and without a session. A sum in the middle of a window SHALL stand in its middle as the player sees it, and one at the right end SHALL end there.

| From | To | Least |
|---|---|---|
| Coin or digit | The next column | 8 |
| Coin or digit | The name before it | 16, in the list 12 |
| Coin or digit | The end of the content, where bar, lines and buttons end | 0 |
| The large number, the time | The button of the small form | 8, 12 |
| The time | "Paused" beside it | 8 |
| A button | The next one | 8, before History 16 |
| The column "Vendor" | The column "Auction" | 16 |
| An icon, the list button | The name behind it, in the list | 8, 6 |
| An icon, the list button | The next icon | 4 |
| The red X of a row | The amount above it, the bar below it, the facts beside it | 1.9, 2, 10 |
| A line of text or coins | The line above or below it | 3 |
| A line of text or coins | The arrows of a scroll bar | 5 |
| The sign of a dungeon with its dark rim, the yellow sign with its clear corners | The lines above and below | 1.8, 0.9 |

#### Scenario: The middle of the window
- **WHEN** gold per hour has two or three coins at any text size
- **THEN** its left and its right end are equally far from the middle of the window, and it stands above the time

#### Scenario: Coins at the end of a row
- **WHEN** Coins, Items and Total have copper
- **THEN** the last coins end where the divider and the button History end, and none stands out over them

#### Scenario: Large number in the small form
- **WHEN** a tracker is small, the text size is 200% and its number is 88,888 gold or higher
- **THEN** the number is a little smaller, stands in the middle and keeps 8 to the button

#### Scenario: Red X
- **WHEN** the player points at a row in one of the histories
- **THEN** the X lies neither on the amount above it nor on the bar below it, and is as easy to click as before

#### Scenario: Sentences in an empty history
- **WHEN** a history has fewer than five sessions
- **THEN** its sentences stand in the middle of the window

### Requirement: Small form of a tracker
Each tracker SHALL have a small and a large form, and a red arrow beside its X SHALL switch between them, in combat as well. The small form SHALL be as wide as the large one and show the title, the number and the counted time, in the gold tracker with TSM also the line "Auction" between the last two, or "--" for each of them that the large form would show as "--". While its session is paused it SHALL say "Paused". At the highest level the small XP tracker SHALL say "Max Level" in place of the time. The small form SHALL NOT light up or move when something is counted. Switching SHALL NOT change the session. The two histories and the list of loot SHALL have no small form. Each history SHALL be opened from the large form of its own tracker only, and the list of loot from the large form of the gold tracker or from the gold history. Each of the three SHALL stay open and where it is when the form of a tracker changes.

#### Scenario: Minimize
- **WHEN** the gold tracker is large with a running session, and the player clicks the arrow
- **THEN** only title, number and time are left, with TSM also the line "Auction", the window has the same width and the same upper left corner, and the arrow is still under the pointer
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
- **WHEN** the gold history is open and the player makes the gold tracker small
- **THEN** the history stays open where it is, still closes with its X and with Escape, and opens again only after the gold tracker is large

#### Scenario: History open while the XP tracker gets small
- **WHEN** the XP history is open and the player makes the XP tracker small
- **THEN** the history stays open where it is, still closes with its X and with Escape, and opens again only after the XP tracker is large

#### Scenario: One small, one large
- **WHEN** both trackers are open and the player makes the gold tracker small
- **THEN** the XP tracker stays as it is

#### Scenario: Small with TSM
- **WHEN** the gold tracker is small and the player switches TSM on for it
- **THEN** the line "Auction" is there at once between number and time, the window is that much higher, and its upper left corner has not moved unless it would leave the screen

### Requirement: What the small form tells on pointing
Where a requirement says that a tracker shows an amount or says something in its window, the small form SHALL do so while the player points at it, unless title, number, the line "Auction", time, "Paused" or "Max Level" already say it. If several notes apply, it SHALL tell all of them, and in the order in which the large form prefers them. While it shows the second value of a session, it SHALL end with what `auction-credit` says about it. It SHALL stay up to date while the player points at it, and go when the pointer leaves, when the player drags the window and when the window closes. Pointing at the large form SHALL show nothing, except at its buttons and at what says "Auction".

#### Scenario: Amounts
- **WHEN** the player points at the small gold tracker during a session
- **THEN** Total, Coins and Items appear beside the window with the amounts that the large form shows, and with TSM the row "Auction" below Total and the credit at the end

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

## ADDED Requirements

### Requirement: Where a tooltip of a tracker hangs
What a tracker tells about its small form, its play button, the list button and the word "Auction" SHALL hang below the window, or above it while the window stands in the lower half of the screen. Where the whole tooltip has no room there, it SHALL hang on the other of the two sides, then on the right of the window, then on its left, with the upper edges in line. Only if it has room at none of the four, it MAY lie over a part of the window. While the game hides the size of its tooltip from addons, as it may in a fight, it SHALL hang at the first of the four. That SHALL hold for both trackers, with every text size of the game, and also when the tooltip gets longer while the player points.

#### Scenario: Large text, window in the middle
- **WHEN** the text size of the game and ours are at 200%, the large gold tracker stands in the middle of the screen, and the player points at the row "Auction"
- **THEN** the tooltip hangs beside the window and covers nothing of it

#### Scenario: Normal text
- **WHEN** the text size is 100% and the player points at the small XP tracker near the upper edge of the screen
- **THEN** the tooltip hangs below the window, as in the version before

#### Scenario: Longer while pointing
- **WHEN** the player points at a small tracker and a note comes that makes the tooltip too high for its side
- **THEN** the tooltip moves to a side with room, and the window stays where it is

#### Scenario: Hidden size
- **WHEN** the game hides the size of its tooltip, because that has shown an enemy in a fight, and the player points at a small tracker in the upper half of the screen
- **THEN** the tooltip hangs below the window, whatever room is there, without an error, and is gone when the mouse leaves and at a drag

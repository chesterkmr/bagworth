## Purpose

Calls the prices from the addon TradeSkillMaster (TSM) "Auction" wherever the player sees them, and says in each of these places what such a price is and where it comes from, with the credit that TSM asks for.

## ADDED Requirements

### Requirement: The word Auction
Wherever the addon shows a price from TSM, its name SHALL be "Auction", in every language of the game, as the counterpart of "Vendor". No text of the addon in the game SHALL contain "TSM". The name "TradeSkillMaster" SHALL appear only as the source of the prices, as the reason why there are none, and in the explanation of the two switches. Nothing SHALL look as if Baggregate were TradeSkillMaster or endorsed by it: there SHALL be no logo and no name of that addon in a title or beside a price.

#### Scenario: Everywhere the same word
- **WHEN** TSM has prices and the player opens the price row, the gold tracker in both forms, the list of loot and a tooltip of the gold history
- **THEN** each of them says "Auction" at the second price, and none says "TSM"

#### Scenario: Another language
- **WHEN** the game runs in German
- **THEN** the first price is called "Händler" and the second one "Auction"

#### Scenario: TSM keeps failing
- **WHEN** TSM fails for the fifth time
- **THEN** what is still shown says "Auction", and only the notes beside the switches name TradeSkillMaster as the reason

### Requirement: The credit for the prices
In each of these places the addon SHALL say "Pricing data from TradeSkillMaster" and "tradeskillmaster.com", letter for letter, and before that what the price is:

| Place | When | What it says before the credit |
|---|---|---|
| Line "Auction" of the price row | The player points at it | "The market value of your items at the auction house, not a promise." "Soulbound, gray and unpriced items are left out." |
| Middle of the price row without an open bag window | The player points at it and the row shows that line | The hint about moving, then the same |
| Line and row "Auction" of the large gold tracker, line and heading "Auction" of the list of loot | The player points at one of them | "The market value of your loot at the auction house, not a promise." "Soulbound, gray and unpriced items count at their vendor price." |
| Small gold tracker | The player points at it while it shows the second value of a session | Its amounts and notes, then "Auction is a market value, not a promise. Loot without one counts at its vendor price." |
| Session with a second value in the gold history | The player points at it while the second value is on | Its other lines, then the same sentence |
| Both switches "Auction prices" | The player points at one, also at a gray one | The explanation of the switch |

In a tooltip of these windows each of the two lines of the credit SHALL stay in one line. Beside each of the two switches SHALL stand "Pricing data from TradeSkillMaster (tradeskillmaster.com)", in one line, while the switch can be used. Where no such price is shown, none of these places but the two switches SHALL give the credit, and a gray switch only in its tooltip. The game cannot open the address, so nothing SHALL look as if a click opened it.

#### Scenario: In the price row
- **WHEN** the bags are open with two prices and the player keeps the mouse on "Auction"
- **THEN** a tooltip says "Auction", what the price is, what is left out, and below a gap the two lines of the credit

#### Scenario: In the list
- **WHEN** the player points at the heading "Auction" of the list of loot, and then at the line "Auction" on top
- **THEN** both show the same tooltip, which ends with the two lines of the credit

#### Scenario: A line of the list
- **WHEN** the player points at a looted item in the list
- **THEN** the game's own tooltip of the item appears as before, without the credit

#### Scenario: Both pages
- **WHEN** TSM has prices and the player opens each of the two pages and clicks its switch "Auction prices"
- **THEN** the credit stands beside the switch before and after the click

#### Scenario: A gray switch
- **WHEN** TSM is not installed and the player opens a page and points at its switch
- **THEN** the reason stands beside it in place of the credit, and the tooltip still ends with the credit

#### Scenario: Without auction prices
- **WHEN** a player without TSM points at the price row, the gold tracker in both forms, the list of loot and a session of the gold history
- **THEN** nothing says a word about auction prices or their source

#### Scenario: Small without a session
- **WHEN** TSM has prices, no session was started, and the player points at the small gold tracker
- **THEN** it says "No session" as before, without the credit

### Requirement: Pointing at Auction
The whole line, row or heading SHALL answer, not only the word: in the price row the line from the names to the sums, in the gold tracker the line below the number over the width of the window and the row below Total, in the list the line on top and the heading of the column. While the mouse is there, a light strip SHALL lie behind it, as behind the rows of our lists. It SHALL answer as long as the line is there, also with "--", "No price" or "Loading..." in place of the sum. Where the line is not there, as with empty bags or in an empty list without headings, nothing SHALL answer. Pointing SHALL make no sound and move nothing.

#### Scenario: On the number
- **WHEN** the player points at the sum beside "Auction" in the gold tracker
- **THEN** the strip lies behind the whole line, and the tooltip appears

#### Scenario: Still loading
- **WHEN** the price row says "Loading..." beside "Auction" and the player points at it
- **THEN** strip and tooltip come as with a sum

#### Scenario: Empty list
- **WHEN** the list says "Nothing looted yet." and the player points where the heading would be
- **THEN** nothing appears there
- **AND** pointing at the line "Auction" on top still shows the tooltip

### Requirement: The mouse on its way across the price row
In the price row the strip SHALL come at once, the tooltip only when the mouse has stayed on the line for 0.3 seconds. In all other places it SHALL come at once.

#### Scenario: From the types to the rarities
- **WHEN** the mouse crosses the line "Auction" in less than 0.3 seconds
- **THEN** no tooltip appears, also not afterwards, and the signs and the highlight in the bags work as before

#### Scenario: Several times
- **WHEN** the mouse crosses the line five times within a second and rests on a sign at the end
- **THEN** no tooltip appears

#### Scenario: Off and on again
- **WHEN** the mouse leaves the line after 0.2 seconds and comes back at once
- **THEN** the 0.3 seconds begin anew

### Requirement: Where the tooltip about Auction hangs
In the price row beside open bags the tooltip SHALL hang above the row in its middle, where that has no room on the left of the row with the upper edges in line, and where that has none either below the row. In the list of loot it SHALL hang on the right of the window with the upper edges in line, or on its left where the right has no room. In the gold tracker `tracker-windows` says where. The tooltip SHALL NOT cover what the player points at as long as one of these places has room. While the game hides the size of its tooltip from addons, as it may in a fight, it SHALL hang at the first of its places. The history and the switches SHALL keep their places.

#### Scenario: Bags as high as the screen
- **WHEN** the row stands so high that the tooltip has no room above it, and the player points at "Auction"
- **THEN** the tooltip hangs on the left of the row, and the whole row can be seen

#### Scenario: List at the right edge
- **WHEN** the list of loot stands at the right edge of the screen and the player points at its heading "Auction"
- **THEN** the tooltip hangs on the left of the window

#### Scenario: No room at all
- **WHEN** the list has its widest form in the middle of the screen with the largest text, and neither side has room for the tooltip
- **THEN** the tooltip is completely on the screen, lies over a part of the list, and is gone when the mouse leaves

#### Scenario: Hidden size
- **WHEN** the game hides the size of its tooltip, because that has shown an enemy in a fight, and the player points at "Auction" in the price row and in the list
- **THEN** the tooltip hangs above the row and on the right of the list, whatever room is there, without an error
- **AND** it is gone when the mouse leaves and at a drag

### Requirement: Pointing never gets in the way
What answers to pointing SHALL take no clicks. A drag that begins on "Auction" in the gold tracker or in the list SHALL move the window as from any other place, and SHALL end the tooltip. In the price row a click or a right-click on the line SHALL do what it did before: nothing, and it SHALL NOT reach what lies behind the row. Without an open bag window the row SHALL still be dragged and reset by its middle. The addon SHALL never hide a tooltip that belongs to something else. All of it SHALL work in a fight, with no blocked action.

#### Scenario: Drag on the word
- **WHEN** the player drags the gold tracker by its row "Auction"
- **THEN** the window moves, the tooltip is gone during the drag, and comes with the next pointing

#### Scenario: Small tracker
- **WHEN** the gold tracker is small and the mouse moves across its line "Auction"
- **THEN** the tooltip of the small form stays, without a break

#### Scenario: Someone else's tooltip
- **WHEN** the mouse has left the line, and a bag item under it shows its own tooltip
- **THEN** that tooltip stays, whatever is looted meanwhile

#### Scenario: In a fight
- **WHEN** the player points at "Auction" in the row, the tracker and the list during a fight, and uses an item from the bags right afterwards
- **THEN** all of it works, and the game reports no blocked action

### Requirement: Things change while the player points
While the player points at "Auction", loot SHALL change only the numbers: strip and tooltip SHALL stay without a flicker, also when a sum gets longer. When the line goes, because the row, the window or the second price goes, the strip and the tooltip SHALL go at the same moment, and a tooltip that has not come yet SHALL NOT come. When the line comes back, pointing SHALL work again.

#### Scenario: Loot while pointing
- **WHEN** the player points at the row "Auction" of the gold tracker, and items worth more than ever are looted
- **THEN** the sum grows, the window may get wider, and the tooltip stays beside it

#### Scenario: Switched off while pointing
- **WHEN** the tooltip about "Auction" is open and the second price goes, because TSM has failed five times
- **THEN** in the price row line, strip and tooltip are gone at once
- **AND** in the gold tracker, where the second value stays in sight, the tooltip stays too

#### Scenario: Bags closed too early
- **WHEN** the mouse has been on the line for 0.1 seconds and the player closes the bags with a key
- **THEN** no tooltip appears

#### Scenario: Comes under the mouse
- **WHEN** the small tracker is pointed at and TSM is switched on for it
- **THEN** its tooltip has "Auction" below Total and the credit at its end, without moving the mouse

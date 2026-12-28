## MODIFIED Requirements

### Requirement: The credit for the prices
In each of these places the addon SHALL say "Pricing data from TradeSkillMaster" and "tradeskillmaster.com", letter for letter, and before that what the price is:

| Place | When | What it says before the credit |
|---|---|---|
| Line "Auction" of the price row | The player points at it | "The market value of your items, before the auction house takes its cut." "Leaves out soulbound and gray items, and items without an auction price." |
| Middle of the price row without an open bag window | The player points at it and the row shows that line | The hint about moving, then the same |
| Line and row "Auction" of the large gold tracker, line and heading "Auction" of the list of loot | The player points at one of them | "The market value of your loot, before the auction house takes its cut." "Soulbound and gray items, and items without an auction price, count at their vendor price." |
| Small gold tracker | The player points at it while it shows the second value of a session | Its amounts and notes, then "Auction is the market value before the auction house cut. Loot without an auction price counts at its vendor price." |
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

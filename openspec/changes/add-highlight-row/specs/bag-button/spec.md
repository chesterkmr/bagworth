## ADDED Requirements

### Requirement: What the coin says
While the player points at the coin, a tooltip SHALL say "Sell Price" and what a click does: "<Click to show>" while the price row is closed, "<Click to hide>" while it is open. While the row is closed it SHALL also say "The vendor price of the items in your bags." It SHALL change at once with a click. It SHALL NOT cover the X, nor the row above the bags.

#### Scenario: The row is closed
- **WHEN** the row is closed and the player points at the coin
- **THEN** the tooltip has the three lines, the last one "<Click to show>"

#### Scenario: Clicking while pointing
- **WHEN** the player clicks and keeps pointing at the coin
- **THEN** the tooltip says "Sell Price" and "<Click to hide>"

#### Scenario: The bags close under the mouse
- **WHEN** the bags close while the player points at the coin
- **THEN** the tooltip is gone

## MODIFIED Requirements

### Requirement: A coin in the title bar of the bags
While the window of combined bags or the backpack is open, a small button with a gold coin SHALL be in its title bar, left of the X. It SHALL come and go with that window. It SHALL cover neither the X nor the title that the game gives the window, in any language of the game. It SHALL be there whether "Open with the bags" is switched on or off. The price row SHALL NOT cover it, except where a single separate bag is open and the row has no room anywhere.

#### Scenario: Combined bags
- **WHEN** the player uses combined bags and opens them
- **THEN** the coin is left of the X of that window

#### Scenario: Separate bags
- **WHEN** the player uses separate bags and opens the backpack and two more bags
- **THEN** the coin is on the backpack, and the other two bags have none

#### Scenario: Only the backpack closes
- **WHEN** the backpack and another bag are open with the price row, and the player closes only the backpack
- **THEN** the coin is gone, and the row stays
- **AND** when the backpack opens again, the coin shows that the row is open

#### Scenario: No window for it
- **WHEN** only the keyring or another separate bag is open, or an addon replaces the game's bag windows
- **THEN** there is no coin, and `/baggregate` still opens and closes the row

### Requirement: A click opens and closes the price row
A left-click on the coin SHALL open the price row when it is closed and close it when it is open, at once, with a sound. It SHALL do so in a fight as well. The click SHALL count until the last bag closes. After that, "Open with the bags" SHALL decide again. Nothing about it SHALL be saved.

#### Scenario: Opening it
- **WHEN** "Open with the bags" is switched off, the player opens the bags and clicks the coin
- **THEN** the row appears above the bags, as it does with `/baggregate`

#### Scenario: Closing it
- **WHEN** the row is open above the bags and the player clicks the coin
- **THEN** the row closes and the bags stay open
- **AND** it stays closed when another bag opens

#### Scenario: The bags are opened anew
- **WHEN** the player has clicked the coin, closes all bags and opens them again
- **THEN** the row is open if "Open with the bags" is switched on, and closed if it is switched off, whatever the click was

#### Scenario: In a fight
- **WHEN** the player clicks the coin twice during a fight
- **THEN** the row changes both times, with no blocked action

#### Scenario: Right-click
- **WHEN** the player right-clicks the coin
- **THEN** nothing happens

### Requirement: The coin shows whether the price row is open
While the price row is open, the button SHALL be pressed in and have a gold frame. While it is closed, it SHALL have neither. This SHALL be right whatever has opened or closed the row, and in both windows. The difference SHALL be visible without telling colors apart. The button SHALL answer at once when it is pointed at and when it is pressed.

#### Scenario: Opened and closed in other ways
- **WHEN** the row is opened or closed by the bags, by `/baggregate`, by a click at the minimap or by Escape
- **THEN** a coin that is in sight, or comes into sight later, shows the row as it is

#### Scenario: The interface comes back
- **WHEN** a movie hides the whole interface while the bags are open, and the interface comes back
- **THEN** the coin shows the row as it is

#### Scenario: Let go beside the button
- **WHEN** the player presses the mouse on the coin, moves it away and lets go
- **THEN** the row stays as it is, and the coin shows it as before

## REMOVED Requirements

### Requirement: Pointing at the coin explains it
**Reason**: it has scenarios about the bag panel, which is gone.
**Migration**: the rest goes on, with the price row, as "What the coin says".

## RENAMED Requirements

- FROM: `### Requirement: A click opens and closes the panel`
- TO: `### Requirement: A click opens and closes the price row`
- FROM: `### Requirement: The coin shows whether the panel is open`
- TO: `### Requirement: The coin shows whether the price row is open`

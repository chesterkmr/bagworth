## Purpose

Lets the player open and close the bag panel with one click in the game's own bag window, and see there whether it is open.

## ADDED Requirements

### Requirement: A coin in the title bar of the bags
While the window of combined bags or the backpack is open, a small button with a gold coin SHALL be in its title bar, left of the X. It SHALL come and go with that window. It SHALL cover neither the X nor the title that the game gives the window, in any language of the game. It SHALL be there whether "Open with the bags" is switched on or off.

#### Scenario: Combined bags
- **WHEN** the player uses combined bags and opens them
- **THEN** the coin is left of the X of that window

#### Scenario: Separate bags
- **WHEN** the player uses separate bags and opens the backpack and two more bags
- **THEN** the coin is on the backpack, and the other two bags have none

#### Scenario: Only the backpack closes
- **WHEN** the backpack and another bag are open beside the panel, and the player closes only the backpack
- **THEN** the coin is gone, and the panel stays
- **AND** when the backpack opens again, the coin shows that the panel is open

#### Scenario: No window for it
- **WHEN** only the keyring or another separate bag is open, or an addon replaces the game's bag windows
- **THEN** there is no coin, and `/baggregate` still opens and closes the panel

### Requirement: A click opens and closes the panel
A left-click on the coin SHALL open the panel when it is closed and close it when it is open, at once, with the sounds that the buttons Gold and XP make. It SHALL do so in a fight as well. The click SHALL count until the last bag closes. After that, "Open with the bags" SHALL decide again. Nothing about it SHALL be saved.

#### Scenario: Opening it
- **WHEN** "Open with the bags" is switched off, the player opens the bags and clicks the coin
- **THEN** the panel appears beside the bags, as it does with `/baggregate`

#### Scenario: Closing it
- **WHEN** the panel is open beside the bags and the player clicks the coin
- **THEN** the panel closes and the bags stay open
- **AND** it stays closed when another bag opens

#### Scenario: The bags are opened anew
- **WHEN** the player has clicked the coin, closes all bags and opens them again
- **THEN** the panel is open if "Open with the bags" is switched on, and closed if it is switched off, whatever the click was

#### Scenario: In a fight
- **WHEN** the player clicks the coin twice during a fight
- **THEN** the panel changes both times, with no blocked action

#### Scenario: Right-click
- **WHEN** the player right-clicks the coin
- **THEN** nothing happens

### Requirement: The coin shows whether the panel is open
While the panel is open, the button SHALL be pressed in and have a gold frame. While it is closed, it SHALL have neither. This SHALL be right whatever has opened or closed the panel, and in both windows. The difference SHALL be visible without telling colors apart. The button SHALL answer at once when it is pointed at and when it is pressed.

#### Scenario: Opened and closed in other ways
- **WHEN** the panel is opened or closed by the bags, by `/baggregate`, by a click at the minimap or by Escape
- **THEN** a coin that is in sight, or comes into sight later, shows the panel as it is

#### Scenario: The interface comes back
- **WHEN** a movie hides the whole interface while the bags are open, and the interface comes back
- **THEN** the coin shows the panel as it is

#### Scenario: Let go beside the button
- **WHEN** the player presses the mouse on the coin, moves it away and lets go
- **THEN** the panel stays as it is, and the coin shows it as before

### Requirement: Pointing at the coin explains it
While the player points at the coin, a tooltip SHALL say "Sell Price" and what a click does: "<Click to show>" while the panel is closed, "<Click to hide>" while it is open. While the panel is closed it SHALL also say "The vendor price of the items in your bags." It SHALL change at once with a click. It SHALL NOT cover the X, nor the panel where that stands at a side of the bags.

#### Scenario: The panel is closed
- **WHEN** the panel is closed and the player points at the coin
- **THEN** the tooltip has the three lines, the last one "<Click to show>"

#### Scenario: Clicking while pointing
- **WHEN** the player clicks and keeps pointing at the coin
- **THEN** the tooltip says "Sell Price" and "<Click to hide>"

#### Scenario: The bags close under the mouse
- **WHEN** the bags close while the player points at the coin
- **THEN** the tooltip is gone

### Requirement: The bags work as without the coin
The button MUST NOT change what happens when the player opens, closes or sorts the bags or clicks, drags or points at an item, in and out of a fight. A click on it MUST NOT open or close a bag. With a controller, the steps from slot to slot SHALL NOT stop at it, except after a `/reload` during a fight, until the next login or `/reload`.

#### Scenario: Using an item in a fight
- **WHEN** the player has clicked the coin and then uses an item from the bags during a fight
- **THEN** the item is used, with no error and no blocked action

#### Scenario: Controller
- **WHEN** the player uses the interface for controllers and steps through the slots of the bags
- **THEN** every step leads where it would without the coin, and the coin can still be clicked with the mouse

#### Scenario: Reload in a fight
- **WHEN** the player types `/reload` during a fight
- **THEN** the coin is there and works, and no message about a blocked action appears
- **AND** with a controller each step to the side across the coin lands on it, until the next login or `/reload`

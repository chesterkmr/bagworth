## MODIFIED Requirements

### Requirement: Opens and closes with the bags
The panel SHALL appear when the player opens any of their bags in the game's own bag windows and disappear when the last one is closed. This SHALL work with combined and with separate bags. While "Open with the bags" is switched off on the options page, the panel SHALL NOT appear with the bags, and SHALL still disappear with the last one. Where another requirement says that the panel appears with the bags, that holds while it is switched on.

As long as a bag is open, the panel SHALL stay open or closed as the player left it. This SHALL also hold when the game closes the bags and opens them again in one go, and when something such as a movie hides the whole interface while a bag is open. The game's own key for hiding the interface closes the bags first, so the panel SHALL close with them.

#### Scenario: Combined bags
- **WHEN** the player uses combined bags and opens them
- **THEN** the panel appears, and it disappears when the bags are closed

#### Scenario: Separate bags
- **WHEN** the player uses separate bags, has 3 of them open and closes 2
- **THEN** the panel stays until the third is closed

#### Scenario: Escape
- **WHEN** the panel is shown beside open bags and the player presses Escape
- **THEN** the bags and the panel close together

#### Scenario: Only the keyring
- **WHEN** the player opens only the keyring
- **THEN** the panel does not appear

#### Scenario: In combat
- **WHEN** the player opens and closes the bags during combat
- **THEN** the panel appears and disappears as usual, with no error and no blocked action

#### Scenario: Switched off
- **WHEN** "Open with the bags" is switched off and the player opens the bags
- **THEN** the panel does not appear
- **AND** `/baggregate` opens it beside the bags, and it disappears when the last bag is closed

#### Scenario: Switched off, and the panel is open already
- **WHEN** "Open with the bags" is switched off, the player has opened the panel by command, and then opens the bags
- **THEN** the panel stays open, stands beside the bags, and disappears when the last bag is closed

#### Scenario: A bag is swapped while the panel is open
- **WHEN** the panel is open, whatever "Open with the bags" says, and the player swaps a bag, so that the game closes the bags and opens them again
- **THEN** the panel is open beside the bags afterwards and was never out of sight

#### Scenario: A bag is swapped while the panel is closed
- **WHEN** "Open with the bags" is switched on, the player has closed the panel, and swaps a bag, so that the game closes the bags and opens them again
- **THEN** the panel stays closed

#### Scenario: Between combined and separate bags
- **WHEN** the bags are open and the player switches between combined and separate bags
- **THEN** the panel is open if it was open before, and closed if it was closed

#### Scenario: The only open bag is taken off
- **WHEN** a single separate bag is open beside the panel and the player takes that bag off, so that the game closes it and has nothing to open again
- **THEN** the panel closes, and "Open with the bags" decides the next time a bag opens

#### Scenario: The interface is hidden
- **WHEN** a movie hides the whole interface while the bags are open, and the interface comes back
- **THEN** the panel is open if it was open before, and closed if it was closed

#### Scenario: The bags close while the interface is hidden
- **WHEN** a movie hides the interface while the panel is open beside the bags, and the game closes the bags before the interface is back
- **THEN** the panel is seen for one frame at most when the interface is back, and is closed then

### Requirement: Place next to the bags
Beside open bags the panel SHALL stand directly at one of their four sides: left, above, right or below. It SHALL stand at the side the player has chosen, which is left until the player chooses another one. A side has room when the panel fits there on the screen and covers neither an open bag nor the open bank window. On the right, the screen ends where the game's right action bars begin. It MAY be shifted along that side to stay on the screen.

When the chosen side has no room, the panel SHALL stand at the first side with room, in the order left, above, right, below, and SHALL go back to the chosen side as soon as that has room again. When no side has room, it SHALL stand above the bags with its left edge in line with that of the leftmost bag, and MAY cover their top. It SHALL stay completely on screen. A row that appears or disappears MUST NOT change the side.

Where no side has room, the panel SHALL come to the front once, when the bags have opened or when the bank or another bag has just taken the last side with room. After that, bags that the player clicks and windows that lie on them SHALL stay in front of it. When a wide new amount or a larger text takes the last room, or one more separate bag opens while the panel already lies over the bags, the bags MAY lie in front of it. Closing and opening the panel with the coin SHALL then bring it to the front.

#### Scenario: Room on the left
- **WHEN** the player has never dragged the panel, the bags are open, and the space left of them is wider than the panel
- **THEN** the panel is directly left of the leftmost bag window and covers no bag

#### Scenario: Another bag opens
- **WHEN** the panel is open and the player opens a bag that starts a new column on the left
- **THEN** the panel moves so that it covers no bag

#### Scenario: No room on the left
- **WHEN** the player has never dragged the panel, the bank window is open, and the space between it and the bags is narrower than the panel
- **THEN** the panel is above the leftmost bag window

#### Scenario: Never dragged
- **WHEN** a player with the game's own bags updates from v0.0.3-alpha and never drags the panel
- **THEN** the panel stands exactly where it stood before the update, with and without the bank, and however wide the right action bars are, as long as a side has room

#### Scenario: The chosen side is full
- **WHEN** the player has chosen above and another addon has put the bags at the top of the screen
- **THEN** the panel stands left of the bags if there is room, and above them again once the bags leave enough room there

#### Scenario: The bank closes
- **WHEN** the panel has stepped aside because of the bank and the player closes the bank while the bags stay open
- **THEN** the panel is at the chosen side again

#### Scenario: Left and above are full
- **WHEN** another addon has put the bags where the panel fits neither left of them nor above them, but right of them
- **THEN** the panel stands right of them and covers no bag

#### Scenario: No side has room
- **WHEN** the panel fits at no side, for example with the largest text and the open bank on a small screen
- **THEN** the panel stands above the bags, completely on the screen, with its left edge in line with that of the leftmost bag, and covers their top

#### Scenario: In front of the bags
- **WHEN** no side has room, and the bags open with the panel, or the player opens the bank beside open bags and panel
- **THEN** the whole panel lies in front of the bags, with the buttons Gold and XP
- **AND** when the player then clicks the bags, they lie in front of the panel and stay there, also when loot arrives

#### Scenario: The coin stays free
- **WHEN** combined bags of full size and the bank are open, no side has room, and the panel is at most 375 wide
- **THEN** the panel covers neither the coin nor the X of the bags

#### Scenario: No side has room at the right edge of the screen
- **WHEN** no side has room, and the leftmost bag is so near to the right edge of the screen that the panel would stick out there
- **THEN** the panel is moved to the left only as far as it must to stay on the screen

#### Scenario: A new row while the panel stands above
- **WHEN** the panel stands above the bags and a new row makes it reach the top of the screen
- **THEN** it stays above, held on the screen, until the bags are opened anew or change their places, the bank opens, the text size changes, or the player drags the panel or right-clicks its title

#### Scenario: Talking to a vendor
- **WHEN** the panel stands above the bags, a new row has made it reach the top of the screen, and the player talks to a vendor
- **THEN** the panel stays where it is

#### Scenario: The bank window moves
- **WHEN** another window of the game pushes the open bank window to where the panel stands, and then an amount changes
- **THEN** the panel stands at a side with room, or above the bags if there is none

#### Scenario: A wide amount
- **WHEN** a new amount makes the open panel too wide for its side
- **THEN** the panel stands at the next side with room

#### Scenario: Combined and separate bags
- **WHEN** the player has chosen above and switches between combined and separate bags
- **THEN** the panel stands above the bags in both cases

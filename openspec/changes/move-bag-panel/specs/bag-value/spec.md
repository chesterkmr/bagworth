## MODIFIED Requirements

### Requirement: Place next to the bags
Beside open bags the panel SHALL stand directly at one of their four sides: left, above, right or below. It SHALL stand at the side the player has chosen, which is left until the player chooses another one. A side has room when the panel fits there on the screen and covers neither an open bag nor the open bank window. On the right, the screen ends where the game's right action bars begin. It MAY be shifted along that side to stay on the screen.

When the chosen side has no room, the panel SHALL stand at the first side with room, in the order left, above, right, below, and SHALL go back to the chosen side as soon as that has room again. When no side has room, it SHALL stand above the bags and MAY cover their top. It SHALL stay completely on screen. A row that appears or disappears MUST NOT change the side.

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
- **THEN** the panel stands exactly where it stood before the update, with and without the bank, and however wide the right action bars are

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
- **THEN** the panel stands above the bags, completely on the screen, and covers their top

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

### Requirement: Opening by command
The command `/baggregate` SHALL show the panel when it is hidden and hide it when it is shown, also when an addon replaces the game's bag windows. When no game bag window is open, the panel SHALL appear where the player last put it without bag windows, and in the middle of the screen if that never happened. Escape SHALL close it.

#### Scenario: Replacement bag addon
- **WHEN** the player uses an addon that replaces the game's bags and types `/baggregate`
- **THEN** the panel appears with the same rows and total it would show beside the game's bags

#### Scenario: Closing it again
- **WHEN** the panel was opened by command and the player types `/baggregate` or presses Escape
- **THEN** the panel closes

#### Scenario: Hiding it while the bags are open
- **WHEN** the panel is shown beside open bags and the player types `/baggregate`
- **THEN** the panel is hidden, and it appears again the next time the bags are opened

### Requirement: Buttons stay put
The buttons SHALL be at the bottom edge of the panel, and that edge SHALL keep its place when rows appear or disappear. Below the bags the panel SHALL therefore always be as tall as with six rows. Only when the panel would leave the screen at the top MAY the buttons move down. While the panel is open, a change of rows or amounts MUST NOT make it narrower.

#### Scenario: A row disappears
- **WHEN** the player switches Poor off and the Poor row disappears
- **THEN** the panel gets lower from the top, and the Filter button is exactly where it was

#### Scenario: A row disappears below the bags
- **WHEN** the panel stands below the bags and a row disappears
- **THEN** the panel keeps its size, the free space above the buttons grows, and the Filter button is exactly where it was

## ADDED Requirements

### Requirement: Dragging the panel
The player SHALL be able to drag the panel with the left mouse button, starting anywhere on it except on its three buttons. Beside open bags, a blue place SHALL show during the drag where the panel will land: the side with room that is nearest to the panel, and above the bags when no side has room. When the player lets go, the panel SHALL stand there at once.

If that is another side than the one where the panel would stand without the drag, it SHALL become the chosen side. Otherwise the choice SHALL stay as it was. The choice SHALL be the same for all characters and stay after logging out.

#### Scenario: To another side
- **WHEN** left and above have room, the panel stands left of the bags, and the player drags it above them and lets go
- **THEN** the panel stands above the bags, and it opens there from now on

#### Scenario: Let go far away
- **WHEN** the player lets go of the panel in a corner of the screen, far from the bags
- **THEN** the panel stands at the blue place, not in the corner

#### Scenario: Only left and above beside the game's own bags
- **WHEN** no addon has moved the bags, and the player carries the panel to the right of them or below them, however wide the right action bars are
- **THEN** the blue place is only ever left of the bags or above them

#### Scenario: Dropped where it was
- **WHEN** the player picks the panel up and lets go of it near its own place, and the bank has neither opened nor closed in the meantime
- **THEN** it is back at that place, and the choice stays

#### Scenario: Dropped where it has stepped aside to
- **WHEN** the chosen side is left, the panel stands above because of the bank, and the player picks it up and drops it above
- **THEN** it stands above, left stays the chosen side without a message, and the panel goes back there when the bank closes

#### Scenario: The bank closes before the drop
- **WHEN** the chosen side is left, the panel stands above because of the bank, the player picks it up, the bank closes during the drag so that left has room again, and the player drops the panel above, where it was
- **THEN** above is the chosen side from now on

#### Scenario: Back to the left by dragging
- **WHEN** the player has chosen above, left has room, and the player drags the panel to the left of the bags
- **THEN** left is the chosen side again, as if the panel had never been dragged

#### Scenario: On a button
- **WHEN** the player presses the mouse on Filter, Gold or XP and moves it
- **THEN** the panel does not move

#### Scenario: Another character
- **WHEN** the player has chosen above and logs in with another character
- **THEN** the panel stands above the bags there too

#### Scenario: In combat
- **WHEN** the player drags the panel or right-clicks its title during combat, or combat starts during a drag
- **THEN** everything works as outside combat, with no error and no blocked action

### Requirement: What goes on during a drag
While the player carries the panel, nothing else SHALL move it. Its numbers SHALL stay up to date. The highlight of the bag items, the tooltip and the menu of Filter SHALL be gone. When the panel closes during a drag, the drag SHALL end.

#### Scenario: A row is pointed at
- **WHEN** the player starts the drag on a row whose items glow in the bags
- **THEN** the glow and the dark slots are gone during the drag, and they come back only if the mouse is on a row after it

#### Scenario: Menu of Filter is open
- **WHEN** the menu of Filter is open and the player drags the panel
- **THEN** the menu closes and the panel can be dragged

#### Scenario: Loot during a drag
- **WHEN** the player gets an item while carrying the panel
- **THEN** the rows and the total change at once, and the panel stays under the mouse

#### Scenario: Picked up below the bags
- **WHEN** the panel stands below the bags, the player carries it to the left of them, and a row disappears on the way
- **THEN** the panel keeps the height of six rows while it is carried and still has room below, and gets the height of its rows when it lands on the left

#### Scenario: The bank opens during a drag
- **WHEN** the bank opens during a drag and takes the room of the side with the blue place
- **THEN** the blue place moves to a side with room, or above the bags if there is none
- **AND** when the player lets go where the panel would stand anyway, the choice stays as it was

#### Scenario: The bags close during a drag
- **WHEN** the last bag closes while the player carries the panel beside open bags
- **THEN** panel and blue place disappear, and the choice stays as it was

#### Scenario: The bags open during a drag without bags
- **WHEN** the panel was opened with closed bags and the player opens the bags while carrying it
- **THEN** the blue place appears, and the panel lands at a side of the bags

#### Scenario: Item on the cursor
- **WHEN** the player holds an item on the cursor and drags the panel
- **THEN** the panel can be dragged, and the item is still on the cursor afterwards

### Requirement: Hint at the title
Only the title of the panel SHALL hint that it can be dragged: with the game's move cursor and a tooltip. Beside open bags the tooltip SHALL say "Drag to another side of your bags", otherwise "Drag to move". While the chosen side has no room, it SHALL say so. The tooltip SHALL offer the right-click only when there is a choice to reset.

#### Scenario: Never dragged, room on the left
- **WHEN** the player has never dragged the panel, it stands left of the bags, and the player points at the title
- **THEN** the cursor is the move cursor, and the tooltip says only "Drag to another side of your bags"

#### Scenario: Stepped aside
- **WHEN** the panel stands above because left has no room, and the player points at the title
- **THEN** the tooltip also says "Does not fit on the left at the moment."

#### Scenario: Chosen side
- **WHEN** the player has chosen above and points at the title
- **THEN** the tooltip also says "<Right-click to reset>"

#### Scenario: Chosen and stepped aside
- **WHEN** the player has chosen above, there is no room above, and the player points at the title
- **THEN** the tooltip says both "Does not fit above at the moment." and "<Right-click to reset>"

#### Scenario: Leaving the title
- **WHEN** the mouse leaves the title, or the panel closes under it
- **THEN** the cursor is the normal one again and the tooltip is gone

### Requirement: Right-click on the title
A right-click on the title SHALL forget the chosen side, so that left is the chosen side again. When no game bag window is open, it SHALL put the panel back in the middle instead. It SHALL reset only the one that applies.

#### Scenario: Back to the left
- **WHEN** the player has chosen above, left has room, and the player right-clicks the title
- **THEN** the panel stands left of the bags at once, with a short blue light and the sound of the Reset buttons

#### Scenario: Reset while left is full
- **WHEN** the player has chosen above, the bank takes the room on the left, and the player right-clicks the title
- **THEN** the panel stays above, light and sound confirm the click, and the panel goes to the left when the bank closes

#### Scenario: Nothing to reset
- **WHEN** the player has never dragged the panel and right-clicks the title
- **THEN** nothing happens, without light or sound

#### Scenario: Two saved places
- **WHEN** the player has chosen above and has also put the panel somewhere without bags, and right-clicks the title beside open bags
- **THEN** the panel stands left of the bags, and without bags it still opens where the player put it

### Requirement: Place without the game's bag windows
While no game bag window is open, the player SHALL be able to drag the panel anywhere on the screen, without a blue place. The panel SHALL open there the next time no game bag window is open, for all characters, also after logging out. It SHALL stay completely on screen.

#### Scenario: Bag addon
- **WHEN** the player uses an addon that replaces the game's bags, opens the panel by command, drags it to the lower left corner and opens it again later
- **THEN** it is in the lower left corner

#### Scenario: Smaller screen
- **WHEN** the saved place is outside the screen because the resolution or the interface scale has changed
- **THEN** the panel opens completely on the screen, as near to that place as possible

#### Scenario: Closed during a drag
- **WHEN** the player presses Escape while carrying the panel without open bags
- **THEN** the panel closes, and the next time it opens where it was carried to

#### Scenario: The bag addon is removed
- **WHEN** the player removes that addon and opens the game's bags
- **THEN** the panel stands at the chosen side of the bags, and the saved place is used only when the panel is opened with closed bags

### Requirement: The panel and our other windows
Wherever the panel stands, a window of ours that was never dragged SHALL open beside it and not over it, as long as there is a free place on its way: for the trackers from the left edge of the screen to the right, for the history on both sides of the gold tracker. Moving the panel MUST NOT move another window.

#### Scenario: A tracker opens
- **WHEN** the panel stands above, right of or below the bags, or at a free place, and the player opens the gold tracker, the XP tracker or the history for the first time
- **THEN** that window covers neither the panel nor the bags, as long as there is a free place on its way

#### Scenario: Landing on a tracker
- **WHEN** the gold tracker is open and the panel lands where it stands
- **THEN** the panel lies over the gold tracker, and neither moves

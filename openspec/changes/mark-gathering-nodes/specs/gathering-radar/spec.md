## Purpose

Shows the player which herbs, ore veins and schools of fish are there now, and in which direction: the game's own minimap lies large around the character, and rings mark the places where the player gathered before.

## ADDED Requirements

### Requirement: The radar around the character
With "Radar" on, the game's minimap SHALL lie large in the middle of the screen while the character tracks herbs, minerals or fish. It SHALL show no ground, only the dots of the game, each at its real direction, and up SHALL be where the character looks. Two dotted lines SHALL say where 100 and 200 yards are, and a sign above SHALL say what is tracked. Neither the map nor anything of ours SHALL take the mouse: herbs, enemies and people behind it can be clicked as without it. The same SHALL hold for what other addons have hung on the minimap, also for what they show later, within a second. What they take off the minimap meanwhile SHALL take the mouse again a second later.

#### Scenario: Herbs around
- **WHEN** the radar is on, and the character casts Find Herbs outside
- **THEN** the radar opens, and every herb that the game knows of is a dot in its direction

#### Scenario: Turning around
- **WHEN** the character turns to the left
- **THEN** dots and rings turn to the right, and what was behind is in front after half a turn

#### Scenario: Click through a dot
- **WHEN** the player right-clicks a herb that a dot of the radar covers
- **THEN** the character gathers it, and no tooltip of the map comes

#### Scenario: Signs of another addon
- **WHEN** another addon has hung its own signs on the minimap and shows more of them while the radar is open
- **THEN** a second later at the latest none of them has a tooltip or takes a click

#### Scenario: A sign that goes to the world map
- **WHEN** another addon takes such a sign off the minimap and puts it on the world map while the radar is open
- **THEN** a second later the sign can be pointed at and clicked there

#### Scenario: Into a cave
- **WHEN** the character enters a cave with the radar open
- **THEN** it goes on, shows less around the character, and only the line for 100 yards is there

### Requirement: Rings where the player gathered before
On the radar a ring SHALL lie at each remembered place of what is tracked, from 15 to 180 yards away, below the dots of the game. At most the 40 nearest SHALL have one, and of places within 10 yards of each other only one, that with a rare find first. A dot in a ring means that it is there now, and an empty ring that nothing is there now. A place where one of the four nodes with a rare find was gathered SHALL have rays around its ring.

#### Scenario: There now
- **WHEN** a herb grows again at a remembered place 80 yards away
- **THEN** its dot shines inside the ring

#### Scenario: Nothing there
- **WHEN** nothing grows at a remembered place 80 yards away
- **THEN** the ring is empty

#### Scenario: New to the player
- **WHEN** a herb grows where the player has never gathered
- **THEN** its dot is there without a ring

#### Scenario: Only what is tracked
- **WHEN** the character tracks minerals, and herbs and veins are remembered around
- **THEN** only the veins have rings

#### Scenario: Another continent
- **WHEN** places are remembered on another continent only
- **THEN** no ring is there

#### Scenario: Place and direction not known
- **WHEN** the game does not tell where the character is or where it looks
- **THEN** the rings go until it tells again, the dots stay, and no error comes

### Requirement: The radar opens and closes by itself
While it is switched on, the radar SHALL be open when Find Herbs, Find Minerals or Find Fish is on, and closed without one of them, in a fight, in towns and inns, in dungeons, raids and battlegrounds, while the character is dead, during a loading screen and for 3 seconds after it, in Edit Mode, with the game's interface for gamepads, and as long as the game does not tell the zone. After a fight it SHALL open again 2 seconds later. If it is turned on after a fight in which it was off, it SHALL open at once. All this SHALL happen without a sound and without a message.

#### Scenario: Fight
- **WHEN** a fight starts with the radar open
- **THEN** it is closed at once, and the minimap is in its corner during the fight

#### Scenario: Two enemies in a row
- **WHEN** a second fight starts one second after the first has ended
- **THEN** the radar stays closed in between

#### Scenario: Turned on right after a fight
- **WHEN** the radar was off when a fight ended, and the player turns it on one second later with Find Herbs on
- **THEN** it opens at once

#### Scenario: Into town with tracking on
- **WHEN** the character walks into a town with Find Herbs on
- **THEN** the radar closes, and opens again outside

#### Scenario: Fight in town
- **WHEN** a fight in a town ends
- **THEN** the radar stays closed until the character has left the town

#### Scenario: Flight
- **WHEN** the character flies on a gryphon over open land with Find Herbs on
- **THEN** the radar is open

#### Scenario: Zone not known
- **WHEN** the game does not tell which zone the character is in
- **THEN** the radar stays closed, and opens as soon as the game tells an open zone

### Requirement: The minimap always comes back
Whatever closes the radar, the minimap SHALL then be in its corner, with its size, zoom, look and mouse as before, together with its coordinates and the eye of the group finder. This SHALL also hold for `/reload`, a logout, the next login after a crash, and an error in the addon itself, after which the radar SHALL stay closed until the next login or `/reload`. Only the zoom MAY be lost by a crash: the minimap is then zoomed out. If something cannot go back at once, it SHALL go back as soon as it can, also after the radar was switched off. Until the minimap is in its corner again, it SHALL be invisible and let every click through.

#### Scenario: Turning it off
- **WHEN** the player had zoomed the minimap in two steps, opens the radar and turns it off
- **THEN** the minimap is in its corner, zoomed in two steps, and turns only if the player had it so before

#### Scenario: Zoom inside and outside
- **WHEN** the radar opens outside, the character enters a cave, and the radar is turned off there
- **THEN** the zoom of the minimap is the player's own in the cave, and outside again too

#### Scenario: Edit Mode
- **WHEN** the player opens Edit Mode with the radar open
- **THEN** the minimap is in its place there and can be moved and resized, and the radar opens again afterwards

#### Scenario: Crash
- **WHEN** the radar was open with a character in an earlier session, the game crashes with it open, and the player logs in with this character again
- **THEN** the minimap is in its corner with its size and look, turns only if the player had it so before, and shows the areas of quests, also if the radar was turned off with another character in between

#### Scenario: Logout in a fight and another character
- **WHEN** the player logs out in a fight in which the game has refused to stop the minimap from turning, and logs in with another character
- **THEN** the minimap of that one turns only if the player had it so before

#### Scenario: An error of the addon
- **WHEN** something in the radar fails while it is open
- **THEN** the minimap is in its corner, and the radar does not open again until the next login or `/reload`
- **AND** the page, and the chat after the key or the command, say that it had an error, and that `/reload` helps

#### Scenario: Turned off in the middle of a fight
- **WHEN** the player turns the radar off during a fight
- **THEN** the minimap stays in its corner, and the radar does not open after the fight

#### Scenario: The game refuses to move it
- **WHEN** a fight starts with the radar open, and the game refuses to move the minimap because of something that another addon has hung on it
- **THEN** the radar is closed, the minimap is invisible and lets every click through during that fight, and it is in its corner once the fight is over

### Requirement: Other addons that use the minimap
If the minimap is not in the place where the game has it, the radar SHALL NOT take it, and the page SHALL say that another addon is using it. The same SHALL hold for a minimap that the player has hidden with the game's own key. If another addon takes the minimap while the radar is open, the radar SHALL close within a second and leave the minimap to it. If another addon moves or resizes the minimap at once when the radar takes it, the radar SHALL give it up and stay closed until the next login or `/reload`, and page and chat SHALL say that `/reload` helps. When that addon leaves the minimap as the radar had it, it SHALL go back into its corner.

#### Scenario: The other one was first
- **WHEN** another addon shows the minimap large, and the player turns the radar on
- **THEN** nothing changes, and the radar opens after the other one has put the minimap back

#### Scenario: The other one comes later
- **WHEN** the radar is open, and another addon shows the minimap in its own way
- **THEN** the radar closes, and the minimap stays as the other addon has it

#### Scenario: The other one puts it back
- **WHEN** that other addon then puts the minimap back into the middle of the screen, where it has found it
- **THEN** the minimap is in its corner a moment later

#### Scenario: The other one does not let go
- **WHEN** the radar opens, and another addon moves the minimap again at once
- **THEN** the radar closes and does not try again, the minimap is visible and can be used, and the page, and the chat after the key or the command, say that another addon keeps it, and that `/reload` helps

#### Scenario: Hidden by the player
- **WHEN** the radar is open, and the player hides the minimap with the game's own key
- **THEN** the radar closes, and the minimap stays hidden and is in its corner once the player shows it again

### Requirement: Ways to turn the radar on and off
The switch on the page, a key that the player can choose, `/baggregate radar`, and the button "Close Radar" in the empty corner of the minimap SHALL all turn the same switch. In the game's list of keys it SHALL stand under the heading "Baggregate". The key, the command and the button SHALL make the sounds of a box. No key SHALL be set at first. If the radar cannot open at once after the key or the command, one line in the chat SHALL say why, the first that applies: an error of the addon, no profession, the interface for gamepads, a fight or the 2 seconds after one in which the radar was on, a town, dungeon or battleground or a zone that the game does not tell, an addon that does not let go of the minimap, another addon that uses it, nothing tracked. If none of these applies, the chat SHALL say nothing. Turned off by the key or the command while it is closed, the chat SHALL say that it is off.

#### Scenario: The button in the corner
- **WHEN** the radar is open, and the player clicks "Close Radar"
- **THEN** the minimap is back where the button was, and the switch is off

#### Scenario: The key without tracking
- **WHEN** nothing is tracked, and the player presses the key
- **THEN** the switch is on, and the chat says that the radar opens once Find Herbs, Find Minerals or Find Fish is on

#### Scenario: The key in a fight in town
- **WHEN** the player presses the key during a fight in a town
- **THEN** the chat has one line, that about the fight

#### Scenario: The key right after a fight
- **WHEN** the radar was on when a fight outside a town ended, and one second later the player turns it off and on again with the key
- **THEN** the chat says that the radar opens after the fight, and it opens a second later

#### Scenario: The key with the interface for gamepads
- **WHEN** the player uses the game's interface for gamepads and turns the radar on with the key
- **THEN** the switch is on, the radar stays closed, and the chat says that it doesn't work with that interface

#### Scenario: The key while dead
- **WHEN** the character is dead outside a town with Find Herbs on, and the player turns the radar on with the key
- **THEN** the switch is on, the radar stays closed, and the chat says nothing

#### Scenario: It opens at once
- **WHEN** the key opens the radar at once
- **THEN** the chat says nothing

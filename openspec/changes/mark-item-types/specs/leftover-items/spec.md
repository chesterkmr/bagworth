## Purpose

Finds quest items that a finished quest has left in the bags, marks them with a sign of their own and says which quest it was, without ever telling the player that an item can be thrown away.

## ADDED Requirements

### Requirement: What stays after handing in
When the player hands in a quest and still has some of an item that the quest asked for, that item SHALL carry the sign for left over items, a dark check on a light disc, instead of its own. This SHALL hold for items that belong to quests only: the game calls them quest items, they are bound to a quest, and they have no use of their own. It SHALL NOT hold for a quest that can be repeated, and not before the game counts the quest as done.

#### Scenario: One too many
- **WHEN** a quest asks for 10 fangs and the player hands it in with 11
- **THEN** the one that stays carries the check

#### Scenario: The quest takes every copy
- **WHEN** the player hands in a quest with 11 fangs, and the quest takes all of them
- **THEN** nothing carries the check, and fangs that come later carry the "!"

#### Scenario: Abandoned
- **WHEN** the player looks at the window for handing in, closes it, and abandons the quest with fangs in the bags
- **THEN** no fang carries the check

#### Scenario: Repeatable quest
- **WHEN** a quest that can be repeated leaves some of its items
- **THEN** they carry the "!"

#### Scenario: The game is late
- **WHEN** the game counts the quest as done only a while after the player has handed it in
- **THEN** the item carries the "!" until then and the check from then on

#### Scenario: More arrive
- **WHEN** one fang is left over and the player gets another one
- **THEN** both carry the "!", and one of them does so too when the other is used up or destroyed

#### Scenario: Moved, split or put into the bank
- **WHEN** the player moves left over items, splits them, or puts them into the bank and takes them out again while it is open
- **THEN** they carry the check in the bags as before

#### Scenario: Destroyed and handed out anew after a loading screen
- **WHEN** the player destroys the one fang that is left over within seconds after a loading screen, and gets a new one in the same seconds
- **THEN** the new one carries the "!", and does so from then on

#### Scenario: A loading screen in the moment of the turn-in
- **WHEN** the player hands in a quest with 11 fangs, a loading screen begins before the quest has taken 10 of them, and right after it another quest hands out three more
- **THEN** all four carry the "!"

### Requirement: What starts a finished quest
A bound item that starts a quest which the player has done and which cannot be repeated SHALL carry the check, whatever type of item it is, also if the quest was done before the addon was installed. A quest that the addon knows to be daily or weekly SHALL count as one that can be repeated. An item that starts a quest which the player has not done SHALL NOT carry it, whatever else holds.

#### Scenario: A second letter
- **WHEN** a bound letter starts a quest that the player has done
- **THEN** it carries the check

#### Scenario: A quest of every day
- **WHEN** an item starts a quest that comes back every day, and the player has done it today
- **THEN** it carries the "!"

#### Scenario: The quest is in the log
- **WHEN** the player has accepted the quest that a letter starts and has not handed it in
- **THEN** the letter carries the "!"

#### Scenario: Left over, and starts another quest
- **WHEN** an item is left over from one quest and starts another one that the player has not done
- **THEN** it carries the "!"

### Requirement: What came for a quest
An item that was handed out when the player accepted a quest, or that the game offers for use in a quest, and that is still there after the quest is done, SHALL carry the check. This SHALL hold only for items that the game calls quest items and that are bound to a quest. If it is not certain that the item belongs to that quest, it SHALL NOT.

#### Scenario: Something to use
- **WHEN** a quest gives the player a torch to burn a cellar, and the torch is still in the bags after the quest is handed in
- **THEN** the torch carries the check

#### Scenario: Days between
- **WHEN** the player accepts the quest, logs out, and hands it in on another day
- **THEN** the torch carries the check as well

#### Scenario: From a trade
- **WHEN** the player accepts a quest and in the same second gets a Darkmoon card in a trade, by mail or by buying it
- **THEN** the card carries the "!" also after the quest is done

#### Scenario: Two quests at once
- **WHEN** two quests are accepted at almost the same moment and a new quest item appears
- **THEN** it carries the "!" also after both are done, unless the game offers it for use in one of them

#### Scenario: Something else right before
- **WHEN** the player loots, hands in a quest or accepts one, accepts another quest less than five seconds later, and a new quest item appears
- **THEN** the item does not count as handed out for that quest

#### Scenario: Had it already
- **WHEN** the player had the item before accepting the quest
- **THEN** the quest does not count as the one that handed it out

### Requirement: Never on what another quest needs
An item SHALL NOT carry the check if the addon knows of two or more quests that ask for it, hand it out or let it drop, and not while a quest in the log asks for an item of that name, offers the item for use, or has handed it out. An item that two quests have handed out to this character SHALL NOT carry it any more, also after both are done. This SHALL hold whatever the reason for the check is.

#### Scenario: Two quests ask for it
- **WHEN** Tough Wolf Meat is left after a quest, and another quest that the player has not met yet asks for it too
- **THEN** it carries the "!"

#### Scenario: A quest in the log asks for it
- **WHEN** an item is left over, and the player accepts another quest that asks for an item of the same name
- **THEN** it carries the "!" as long as that quest is in the log
- **AND** when that quest is abandoned, it carries the check again if its number has not grown

#### Scenario: A quest in the log offers it for use
- **WHEN** an item is left over from one quest, and the game offers it for use in another quest in the log that does not name it
- **THEN** it carries the "!" as long as that quest is in the log

#### Scenario: Two quests hand it out
- **WHEN** a quest has handed out a package, a second quest hands out the same kind of package and asks for it, and the player hands in the second one while the first one is in the log
- **THEN** the package carries the "!", also after logging in again and after both quests are done

### Requirement: While the game has not told everything
While the game has not told yet what a quest in the log asks for, and in the first seconds after a loading screen, nothing SHALL carry the check. A quest that asks for nothing, for example because it only sends the player to somebody, SHALL NOT keep the check away. Nothing that was left over SHALL be forgotten because the game has not told everything yet. But if its number in the bags falls and grows again in these seconds, it SHALL be forgotten, also if another loading screen begins in between. A loading screen SHALL NOT cost the check of more than the items that change during it, however long the game takes to load the bags within the first minute.

#### Scenario: Only a delivery in the log
- **WHEN** an item is left over, and the only quest in the log sends the player to somebody and asks for nothing else
- **THEN** the item carries the check

#### Scenario: Right after logging in
- **WHEN** the player logs in with a left over item and opens the bags at once
- **THEN** it carries the "!" at first and, without the player doing anything, the check a few seconds later

#### Scenario: A slow login
- **WHEN** the game needs ten seconds after the login until it knows what is in the bags
- **THEN** a left over item carries the "!" at first, and the check a few seconds after that
- **AND** an item that a quest in the log has handed out still counts as handed out by it

#### Scenario: A quest that ends in a loading screen
- **WHEN** items are left over from older quests, and the player hands in another quest that teleports the character away at once
- **THEN** all of them carry the check again a few seconds after the loading screen, and so does what this quest has left

#### Scenario: Two loading screens in a row
- **WHEN** the player destroys a left over fang right after a loading screen, accepts a quest that hands out a fang, and goes through another loading screen before it arrives
- **THEN** the new fang carries the "!"

#### Scenario: A quest without its data
- **WHEN** the game does not know yet what one of the quests in the log asks for
- **THEN** no item carries the check, and it appears as soon as the game knows

### Requirement: The tooltip says why
At the end of the tooltip of an item with the check, in the bags and in the keyring, there SHALL be a small check and the reason: "Left over from Wolves Across the Border" for what stayed after handing in, "Starts The Lost Caravan, which you have done." for what starts a finished quest, and "Belongs to The Burning Cellar, which you have done." with a second line "A later quest may still ask for it." for what came for a quest. If the name of the quest is not known, it SHALL say "Starts a quest that you have done." Items without the check SHALL get no line. The words "stale", "junk", "safe to delete" and "no longer needed" SHALL NOT appear anywhere.

#### Scenario: Pointing at a left over item
- **WHEN** the player points at a fang that is left over
- **THEN** its tooltip ends with a check and "Left over from" and the name of the quest

#### Scenario: The same item elsewhere
- **WHEN** the player points at a link to the same item in the chat
- **THEN** its tooltip has no such line

#### Scenario: Handed out and starts a finished quest
- **WHEN** an item was handed out for a finished quest and also starts a finished quest
- **THEN** its tooltip has only the line about the quest that it starts

### Requirement: Kept for each character
What is left over SHALL be noted for each character and be there again after `/reload` and after logging out. It SHALL be noted as well while "Item signs" is switched off and while the bags are closed. An item that the character no longer has SHALL be forgotten.

#### Scenario: Reload in between
- **WHEN** the player hands in a quest with one item too many and types `/reload` right after it
- **THEN** the item carries the check

#### Scenario: Switched off meanwhile
- **WHEN** "Item signs" is off, the player hands in a quest with one item too many, and switches it on again
- **THEN** the item carries the check

#### Scenario: Another character
- **WHEN** one character has a left over item and the player logs in with another one that holds the same item for a quest
- **THEN** it carries the "!" there

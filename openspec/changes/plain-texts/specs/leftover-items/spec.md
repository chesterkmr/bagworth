## MODIFIED Requirements

### Requirement: The tooltip says why
At the end of the tooltip of an item with the check, in the bags and in the keyring, there SHALL be a small check and the reason: "Left over from Wolves Across the Border" for what stayed after handing in, "Starts The Lost Caravan, which you've already done." for what starts a finished quest, and "Belongs to The Burning Cellar, which you've already done." with a second line "A later quest may still ask for it." for what came for a quest. If the name of the quest is not known, it SHALL say "Starts a quest you've already done." Items without the check SHALL get no line. The words "stale", "junk", "safe to delete" and "no longer needed" SHALL NOT appear anywhere.

#### Scenario: Pointing at a left over item
- **WHEN** the player points at a fang that is left over
- **THEN** its tooltip ends with a check and "Left over from" and the name of the quest

#### Scenario: The same item elsewhere
- **WHEN** the player points at a link to the same item in the chat
- **THEN** its tooltip has no such line

#### Scenario: Handed out and starts a finished quest
- **WHEN** an item was handed out for a finished quest and also starts a finished quest
- **THEN** its tooltip has only the line about the quest that it starts

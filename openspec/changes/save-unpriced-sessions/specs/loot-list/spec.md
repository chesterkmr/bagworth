## MODIFIED Requirements

### Requirement: The amounts come first
The coins, the items, Total, gold per hour, what Reset saves and the best session SHALL be exactly the same with the list and without it, whatever is in the list, however long it is, and whatever TSM answers. The addon SHALL never work out an amount from the lines. If something about a line or about the list goes wrong, the player SHALL lose lines at most, never an amount and never a session, with one exception: that an item was looted that no vendor buys is known only from its line, or from the mark that loot from before the update is not listed. So whether Reset saves a session with nothing else SHALL depend on one line of it that can be read, or on that mark. In every case Reset SHALL work.

#### Scenario: More lines than are kept
- **WHEN** a session has 1,500 incomes and the player presses Reset
- **THEN** the saved session has the gold per hour of all 1,500

#### Scenario: Damaged list
- **WHEN** the saved list of the running session cannot be read in part or as a whole after a login
- **THEN** the session is there with its time, coins and items, the lines that can be read are listed, and Pause, Resume and Reset work

#### Scenario: Damaged list in the history
- **WHEN** the list of a saved session cannot be read and the player clicks its row
- **THEN** the window opens with the sums of the session and says that there is no list, and no error appears

#### Scenario: A price that comes late
- **WHEN** the line of an item is no longer kept because 1,000 newer ones came, and only then its price arrives
- **THEN** the item is added to the amounts in full, once

#### Scenario: Damaged list and only loot that no vendor buys
- **WHEN** a session has only items that no vendor buys, all of them counted and with a line, none of its saved lines can be read after a login, and the player presses Reset
- **THEN** no error appears, the history does not change, and the tracker says "Not saved: nothing was counted."

## MODIFIED Requirements

### Requirement: What the signs stand for
Each sign SHALL stand for the items in this table. Its name SHALL be in the client's language where the client has the word. If the client's name for a type is too long for the row, its shorter name for that class of items SHALL stand there.

| Sign | Items |
|---|---|
| Weapons, Armor, Consumables, Reagents, Recipes, Quest Items, Key, Bags, Other gray items, Everything else | Those whose sign in the bags has the picture of this type. Quest Items also has those that are left over from a quest |
| Leftover | Exactly those that have the check, with the same meaning and the same limits as `leftover-items` describes |
| BoE, Soulbound | Exactly the weapons and armor that have this mark |
| Poor to Legendary | All items of this rarity |

This SHALL hold as well while "Item signs" is switched off and nothing in the bags shows it.

#### Scenario: A green sword
- **WHEN** the bags hold an unbound green sword that binds when equipped
- **THEN** it belongs to Weapons, to Uncommon and to BoE

#### Scenario: A left over item
- **WHEN** a quest has left a potion that has the check
- **THEN** it belongs to Leftover, to Quest Items and to its rarity, and not to Consumables

#### Scenario: Item signs switched off
- **WHEN** "Item signs" is switched off and the player points at Soulbound
- **THEN** the same items stand out as if it was switched on

#### Scenario: The check comes later
- **WHEN** the row is open right after a login, and after some seconds the game has told enough for an item to get its check
- **THEN** the item belongs to Leftover from then on, without the player doing anything

#### Scenario: Long name
- **WHEN** the game runs in German and the player points at the sign for consumables
- **THEN** the row says "Verbrauchbares" and not the longer "Verbrauchbare Gegenstände"

### Requirement: Which signs are in the row
The player SHALL be able to choose for each of the 19 signs whether it is in the row. At first Weapons, Armor, Consumables, Reagents, Recipes, Quest Items and the six rarities SHALL be in, and Leftover, Key, Bags, Other gray items, Everything else, BoE and Soulbound SHALL be out. Their order SHALL be fixed. A sign that is taken out SHALL leave no gap. The choice SHALL count for all characters. Taking a sign out SHALL change no sum.

#### Scenario: Taking one out
- **WHEN** the row stands above combined bags with the 12 signs of the start, the sum is so wide that 11 signs need two lines too, for example 1,000 gold or more, and the player takes Recipes out
- **THEN** the signs still stand in two lines, Quest Items stands where Recipes was, and "Sell Price" shows the same sum as before

#### Scenario: One sign fewer, one line fewer
- **WHEN** the row has one price of 8 gold 80 silver 22 copper and stands above combined bags with the 12 signs of the start, and the player takes Recipes out
- **THEN** the other 11 signs stand in one line without a gap, the row is 38 high instead of 58, its lower edge is where it was, and "Sell Price" shows the same sum as before

#### Scenario: All of them
- **WHEN** the player puts all 19 into the row above combined bags
- **THEN** they stand in two lines, or in three when the price is very long, and nothing overlaps

#### Scenario: None of them
- **WHEN** the player takes all signs out
- **THEN** the row shows the price and the gear

#### Scenario: A later version
- **WHEN** a later version of the addon brings a new sign
- **THEN** what the player has chosen for the old ones stays

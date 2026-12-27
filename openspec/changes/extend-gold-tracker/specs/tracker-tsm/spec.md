## Purpose

Shows in the gold tracker, in its list of loot and in its history what the same loot brings if everything with a price in the addon TradeSkillMaster (TSM) is sold at the auction house and the rest to a vendor, without ever changing the vendor amounts.

## ADDED Requirements

### Requirement: A second value in the gold tracker
While TSM runs and has prices, and the switch for it is on for this character, the gold tracker SHALL show below gold per hour a line "TSM" with the second value per hour, in both forms, and in the large form below Total a row "TSM" with its sum. Both SHALL follow the rules of the amounts beside them: "--" without a session, for the line also in the first minute, rounded alike, pale while the price of an item is loading. The large number, the bar, Coins, Items and Total SHALL stay those of the vendor price. The list of loot SHALL then have two values in each line, under "Vendor" and "TSM", and both sums on top. Each column SHALL add up to its sum as long as every income has its line.

#### Scenario: Half an hour
- **WHEN** 00:30:00 have been counted with 50 silver in coins, a cloth worth 1 silver to a vendor and 10 silver by TSM, and nothing else
- **THEN** gold per hour shows 1 gold 2 silver, the line "TSM" below it 1 gold 20 silver, Total 51 silver and the row "TSM" 60 silver

#### Scenario: First minute
- **WHEN** 00:00:40 have been counted
- **THEN** both values per hour are "--", and Total and the row "TSM" already show their sums

#### Scenario: Both columns
- **WHEN** the player opens the list of a session with TSM
- **THEN** each line has its vendor value and its TSM value, and coins have the same amount in both

### Requirement: What counts for the second value
The second value of an item SHALL be TSM's market value on the realm of the character, or where that is missing its average market value in the region, times the count. Where TSM has no price, and for an item that is gray, that is bound as soon as it is picked up, or of which the game does not tell how it binds, the vendor price SHALL take its place, and so the second value of a session is that of all its loot. Coins SHALL count as they are. The cut of the auction house SHALL NOT be taken off. The value SHALL be fixed when the item is counted and SHALL NOT change afterwards. In the list, pointing at an item without a TSM price SHALL end the tooltip with "No TSM price: counted at its vendor price.", while the column "TSM" is there.

#### Scenario: Gray
- **WHEN** the player loots a gray item worth 7 silver to a vendor, for which TSM has a price of 20 silver
- **THEN** the second value grows by 7 silver

#### Scenario: Binds when picked up
- **WHEN** the player loots a sword that binds when picked up, worth 63 silver to a vendor, for which TSM has a price
- **THEN** the second value grows by 63 silver, and its tooltip in the list ends with that sentence

#### Scenario: Binds when equipped
- **WHEN** the player loots a sword that binds when equipped, worth 1 gold to a vendor and 24 gold by TSM
- **THEN** Total grows by 1 gold and the row "TSM" by 24 gold

#### Scenario: No price at all
- **WHEN** the player loots an item that no vendor buys and TSM does not know
- **THEN** its line says "No sell price" under "Vendor" and "No price" under "TSM", and neither sum changes

#### Scenario: No vendor price, but a TSM price
- **WHEN** the player loots dust that no vendor buys and TSM values at 30 silver
- **THEN** its line says "No sell price" and 30 silver

#### Scenario: Below the vendor price
- **WHEN** TSM values an item at 5 silver that a vendor buys for 8 silver
- **THEN** the second value grows by 5 silver and is lower than Total

#### Scenario: Worn later
- **WHEN** a sword that binds when equipped was counted with its TSM price, and the player wears or sells it
- **THEN** neither value changes

### Requirement: TSM comes or goes during a session
As soon as TSM has prices and the switch is on, the second value SHALL be there, also in the middle of a session. Loot that was counted without TSM SHALL stay in it with its vendor price for good. While the second value is shown and some items of the session were counted without TSM, the tracker SHALL say "TSM was off for some of the loot." This note SHALL come after the one that some loot could not be counted and the one about the first minute, and before the one about the group share. Once the second value is there, it SHALL stay until the next login, `/reload` or click on its switch, so that the window does not get smaller by itself.

#### Scenario: Switched on in the middle
- **WHEN** a session has 1 gold in items that were counted with the switch off, the player switches it on and loots an item worth 1 silver to a vendor and 1 gold by TSM
- **THEN** the row "TSM" was there at once with the same sum as Total, now shows 2 gold in items beside 1 gold 1 silver, and the note is there

#### Scenario: Switched off in the middle
- **WHEN** the second value is shown and the player switches it off
- **THEN** the line, the row and the second column are gone at once, and the vendor amounts have not changed
- **AND** when it is switched on again, what was counted with TSM before still has its TSM price

#### Scenario: Only coins without TSM
- **WHEN** a session has only coins, and TSM is switched on in the middle
- **THEN** no note about TSM appears

#### Scenario: TSM keeps failing
- **WHEN** TSM fails for the fifth time while the tracker shows the second value
- **THEN** the line and the row stay, what is looted from then on counts at its vendor price in both, and the note appears

### Requirement: The vendor amounts do not depend on TSM
Coins, Items, Total, gold per hour, what is saved, whether a session is saved, the best session and the bars SHALL be the same to the copper with TSM, without it, and whatever it answers. An answer of TSM that is no whole number above zero, or that would lift the second value of the session above 100,000,000 gold, SHALL count as no TSM price. Loot without a TSM price MAY lift the second value above that, and then the second value SHALL stay. No error of TSM SHALL be seen on the screen because of the gold tracker. Its errors SHALL count together with those from the price row: after five of them neither asks TSM again until the next login or `/reload`.

#### Scenario: The same session three times
- **WHEN** the same loot is counted without TSM, with it, and with a TSM that fails at every question
- **THEN** Coins, Items, Total, gold per hour and the saved session are the same in all three

#### Scenario: One odd price
- **WHEN** TSM values one looted cloth at 900,000 gold
- **THEN** the second value has it, the window has room for it, and neither the best session nor any bar in the history changes

#### Scenario: A price beyond all bounds
- **WHEN** TSM answers with a price of more than 100,000,000 gold
- **THEN** the item counts at its vendor price in the second value

#### Scenario: Usual loot at the limit
- **WHEN** ten items that TSM values at 9,999,999 gold 99 silver 99 copper each are looted, then 5 silver, and the player types `/reload`
- **THEN** the row "TSM" has all of it, 100,000,000 gold 4 silver 90 copper, before and after `/reload`, and so has the saved session

#### Scenario: Five errors through the tracker
- **WHEN** TSM fails for five looted items while the bags are closed, and the player then opens the bags
- **THEN** the price row has one price, and both pages of the options say that TSM keeps failing

#### Scenario: Damaged second value
- **WHEN** the saved second value of a session cannot be read after a login
- **THEN** the session is there with its vendor amounts, and the second value goes on from the vendor price

### Requirement: The second value in the history
A session SHALL keep its second value when it is saved. While the second value is on for the character that is played, pointing at such a session in the gold history SHALL also say "TSM per Hour" with that amount, and below it "TSM was off for some of the loot." where that is so. Its loot SHALL then have both columns. A session without a second value SHALL have neither, and nothing SHALL say why. The number on top of the history, the rows and the bars SHALL show the vendor price only.

#### Scenario: Pointing at a session
- **WHEN** a saved session of 30 minutes has 1 gold by the vendor price and 5 gold by TSM, and the player points at it
- **THEN** its row says 2 gold, and the tooltip says "TSM per Hour" with 10 gold

#### Scenario: Not the best
- **WHEN** one session has more gold per hour by the vendor price and another one more by TSM
- **THEN** the first one is the best session

#### Scenario: From before the update
- **WHEN** the player points at a session that was saved before the update
- **THEN** the tooltip says nothing about TSM, and its window has one column at most

#### Scenario: Another character without TSM
- **WHEN** a session was saved with a second value, and the player logs in with a character for which the switch is off
- **THEN** its tooltip and its loot say nothing about TSM, and both do again for the first character

### Requirement: Without TSM
Without TSM, without its prices, and while the switch is off, the tracker SHALL look as in the version before apart from the button for the list, the list SHALL have one column under "Sell Price", and nothing in the tracker, the list and the history SHALL say a word about TSM.

#### Scenario: Not installed
- **WHEN** a player without TSM opens the gold tracker, starts a session and opens its loot
- **THEN** the tracker has its old size, and the list has one value in each line

### Requirement: Where TSM does not appear
The entry at the minimap, the line in the chat after a login and the XP tracker SHALL say nothing about TSM. The price row SHALL NOT depend on the switch for the gold tracker, and the gold tracker SHALL NOT depend on that for the price row.

#### Scenario: Only in the tracker
- **WHEN** the switch on the page "Price Row" is off, the one on the page "Baggregate" is on, and TSM has prices
- **THEN** the price row has one price, and the gold tracker has the second value

#### Scenario: Only in the price row
- **WHEN** the switch on the page "Baggregate" is off and the one on the page "Price Row" is on
- **THEN** the price row has two prices, and the gold tracker looks as without TSM

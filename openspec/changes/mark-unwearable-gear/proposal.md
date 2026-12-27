**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

A beginner's bags are full of green and blue gear, and "what do I keep?" is a question that new players ask again and again. The first answer is simple: what your class can never wear does not have to wait for you. The bags of the game do not show which pieces these are.

## What Changes

A mark on weapons and armor that this class can never use, in the bags. A line in the tooltip says why. Later perhaps also a sign in the price row.

**From play**

- Your mage loots a green mail chest. Its slot has the mark, and the tooltip says "Mages can never wear mail." The slot also says "BoE", so you can send it to a friend or sell it.
- Your shaman is level 25 and finds the same chest. There is no mark, because shamans wear mail from level 40. The tooltip says so.
- Your warlock finds a sword and cannot use it yet. There is no mark, because a weapon trainer teaches swords to warlocks.

**The rules**

- **The mark says "never", and only that.** A piece gets it if no level, no trainer and no talent will ever let this class use its kind. The table of which class can learn what comes from the client itself and stands in `research.md`.
- **"Not yet" has no mark:** too low a level, a weapon skill that is not learned, mail and plate before 40.
- **Never marked:** cloaks, necklaces, rings, trinkets, shirts, tabards, what is held in the off hand, tools and fishing poles.
- A weapon that goes only into the off hand is marked for the classes that can never fight with two weapons: all but warriors, hunters, rogues and shamans.
- Bound or not does not matter. "BoE" and the lock stay as they are.
- A piece that belongs to a quest keeps its quest sign and gets no mark, because the quest can ask for it whatever your class is.
- If the game does not tell the class or the kind of a piece, there is no mark.

**The first version:** the mark, its line in the tooltip, and the line "from level 40" for mail and plate. **Later:** the sign in the price row (question 1), pieces that the game keeps for certain classes, and whether a weapon skill is learned already.

Not part of this change: whether a piece is better than what you wear, what fits your talents, other characters, a mark at vendors, in the bank or at the auction house, and selling anything.

## What the player loses or is not told

- **Pieces that say "Classes: ..." in their tooltip get no mark,** although other classes can never wear them. The tooltip of the game says it. About every sixth weapon or piece of armor in the client's table has such a line.
- No mark does not mean that the piece is good for you. A warrior can wear cloth.
- A marked piece can still be worth something: to another character, to an enchanter, or to a quest that takes it. The mark must not sound like "throw it away".

## What it needs from the game

| Need | State |
|---|---|
| Kind of weapon or armor, and where it is worn | There already, `C_Item.GetItemInfoInstant` |
| The class of the character | Confirmed in the docs: `UnitClass("player")`, third value. Read once after the login |
| Which class can learn what | Read in the client's own table of this build. A new build can change it, so it has to be looked at before a release that comes much later |
| Pieces kept for certain classes | Not confirmed. Only for later: a line for the chat is in `research.md` |

## What is saved

Nothing. The mark comes and goes with the switch "Item signs", as "BoE" and the lock do.

## Together with other changes

- **Builds on** `mark-item-types` and `mark-boe-gear`. It replaces the sentence "A line in the tooltips of the items. The game says it there already" of `mark-boe-gear` for this one mark.
- **The upper right corner of a slot has the sign, the lower right one "BoE", the lock or the number.** A third thing needs a third place.
- **The tooltip of "Item signs" is full:** its list with the two marks takes 246 of 249. A new mark has to be explained elsewhere.
- With `explain-materials` it shares the place where our lines are added to a tooltip. The order has to be settled once for all of them.
- With `show-cheapest-items` it may compete for the last free place on the page "Price Row".

## Capabilities
### New Capabilities
- `class-gear`: which weapons and armor a class can never use, the mark and the line in the tooltip
### Modified Capabilities
- `item-signs`: a third mark, and where its explanation stands
- `options-page`: the tooltip of "Item signs", or a new place for the list

## Impact

One new file without game functions that holds the table, with a test for every class, `Signs.lua`, `Options.lua`, and `tests/signs_test.lua`. With the sign in the row also `Summary.lua`, `PriceRow.lua` and `tests/spacing_test.lua`. Rough size: small to medium.

## To decide in the proper planning

1. **A mark on the slot, a sign in the price row, or both?** (a) Only the mark. (b) Only the sign: it lights them up and says what they are worth, and the slots stay calm. (c) Both. **Recommended: (a) first, then (c).** The mark is seen without looking for it. The page of the row has one free box, and `show-cheapest-items` needs it more.
2. **What does the addon say about "not yet"?** (a) Nothing. (b) A line in the tooltip for mail and plate before level 40. (c) Also "a weapon trainer can teach you this". **Recommended: (b).** For (c) the addon would have to know which weapon skills you have already.
3. **Do the marks have a switch of their own?** (a) No, they belong to "Item signs". (b) Yes. **Recommended: (a),** as with "BoE". Who does not like them then has to switch off all signs.
4. **What about gray pieces?** They are for the vendor anyway. (a) Mark them too. (b) Leave them out, so that there are fewer marks. **Recommended: (b).**

## Assumptions to confirm

1. The words name the class and the kind, and never say "useless" or "junk".
2. Weapons that a shaman can use only after choosing a talent count as "can be learned" and get no mark.
3. Races play no part. The table has rows for single races, and together they cover the whole class.

## For the designer

- A third thing on a slot of 37 that already has a sign and "BoE" or a lock. It has to be told apart without color, and it must not look like "delete".
- The line in the tooltip: with "BoE" and the lock on the same piece, and below the line about a finished quest.
- Where the list that explains all signs and marks goes, because its tooltip is full.
- Later: the sign for the price row.

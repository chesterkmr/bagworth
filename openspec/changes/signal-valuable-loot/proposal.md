**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

Who loots twelve bodies with one click does not see what was among it. A good find then lies in the bags unnoticed, and some of them get sold with the trash. The small gold tracker shows no single items at all.

## What Changes

The gold tracker lights up when something is looted that is worth more than an amount the player has set, and names it. With a sound, if the player wants one.

**From play**

- You have set 2 gold. Among thirty lines of loot is a green axe that a vendor buys for 2 gold 40. The tracker lights up and says "Green axe, 2 gold 40".
- With auction prices on, a recipe that a vendor buys for 12 silver lights up too, because it brings 40 gold in the auction house.
- Three good finds come out of one pile. There is one sound and not three, and the tracker says "3 good finds".

**The rules**

- **What counts is the value of one line of loot:** the item times its count. While auction prices are on in the tracker, it is the higher of both values, else the vendor's.
- If the price comes a moment later, the signal comes then.
- Only items, and only those that the gold tracker counts as loot. Nothing for coins, purchases, quest rewards, and what others get.
- Only while a session runs. No signal while it is paused, and none at a login for old loot.
- **Several at once are one signal:** what comes within two seconds is told together, with one sound.
- The signal changes no amount and no line, and an error in it costs neither.
- It stays long enough to be read, and nothing in the window moves for it.

**The first version:** the light with name and value, the amount, and the sound as a choice. **Later:** a mark at such lines in the list of loot, single items of your own choice, a light for the XP tracker.

Not part of this change: a line in the chat, a message for the group, raid warnings, a flashing taskbar, and sounds of our own.

## What the player loses or is not told

- **Without auction prices the signal misses most rare finds,** because a vendor pays little for them (question 1).
- **One odd auction price lights the tracker up for nothing.** The value beside the name shows it.
- An item without any price never gives a signal, also not a rare one that is bound.
- The light is only in the tracker. Who has closed it sees nothing (question 3).

## What it needs from the game

| Need | State |
|---|---|
| Item, count, both prices | There: the gold tracker works them out for each line |
| Sounds of the game | In use for clicks. Sounds for good loot are in the client's list (`UI_EPICLOOT_TOAST`, `LOOT_WINDOW_COIN_SOUND`). Not confirmed: how they sound here, and whether they are loud enough in a fight |
| The rarity, for question 1 | There with the price |

## What is saved

Two settings for each character, because 2 gold are much at level 20 and nothing at level 60: the amount, and whether there is a sound. Both are missing until the player sets them. v0.0.15-alpha leaves them alone. Finds are not saved.

## Together with other changes

- **Builds on** `extend-gold-tracker` and `name-auction-prices`. It replaces no decision.
- **It strains a rule of our design:** light and motion last at most 0.3 seconds and come only after a changed amount. A signal of 0.3 seconds is missed by exactly the players it is for. So it needs something that stays and stands still.
- `sum-loot-per-item` needs the same moment, when an item has just got its price. Whichever comes first brings it, and the other one uses it.
- **It needs two rows on an options page, and there is room for one.** So a new order of the pages has to come first. `explain-materials` and `remind-of-sold-items` need rows too.

## Capabilities
### New Capabilities
- `loot-signal`: what gives a signal, what it says, how several become one, and the sound
### Modified Capabilities
- `options-page`: the amount and the sound
- `tracker-windows`: what the signal looks like in both forms

## Impact

`Earnings.lua` says which items were just counted and for how much, `Tracker.lua` shows it, `Options.lua` has the settings. `tests/tracker_test.lua` plays piles of loot, late prices and pauses, and `tests/window_spacing_test.lua` measures the new text. Rough size: small to medium. The rule is small, the place in the window and on the page is most of it.

## To decide in the proper planning

1. **Only an amount, or also a rarity?** (a) Only the amount. (b) The amount, and beside it "everything blue or better", each with its own switch. **Recommended: (b).** A vendor pays 75 silver for the recipe of Crusader and about 11 silver for the usual blue recipe. Without auction prices no amount can find them, and the idea has to be useful without these prices.
2. **Is it on at first?** (a) Off until you set an amount. (b) On for blue or better, without a sound. **Recommended: (b),** if question 1 is answered with (b). Else (a), because no amount fits every level.
3. **What if the tracker is closed?** (a) Nothing. (b) Only the sound, if it is on. (c) A small sign of its own on the screen. **Recommended: (b).**
4. **Whose value counts while auction prices are on?** (a) The higher one. (b) Only the vendor's. **Recommended: (a).** It is the reason why many would want this.

## Assumptions to confirm

1. The amount is picked from a list of steps, from 10 silver to 50 gold, and not typed. Our pages have lists and no field for text.
2. The amount is meant for the whole line of loot, so 20 cheap potions can reach it.
3. The sound is one of the game's and cannot be chosen.

## For the designer

- The light in both forms of the tracker, with name and value. In the small form there is title, number, time and perhaps "Auction", and no free line.
- How long it stays, what ends it, and how it differs from the short flash that Coins and Items make today.
- One find, several finds, a long name. A signal that can be told without color.
- Two rows or more on an options page, which needs a new order first.

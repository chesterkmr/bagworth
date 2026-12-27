**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

"Hundreds of kills and nothing. Is that normal, or was it nerfed?" Players on Forever ask this again and again and count by hand. Only one small addon was found that answers it.

## What Changes

The player picks one item. From then on Baggregate counts the bodies that they loot, and says how many it has been since the item was last in one, and how often it has been there in all.

**From play**

- You farm Felcloth. The counter says "Felcloth: 61 bodies looted since the last one. Yours: 1 in 38."
- You want a recipe that you have never seen. "None yet in 214 bodies looted." There is no rate, because there is nothing to work one out from.
- In a group a friend loots every second body. Only yours count, and the text says "looted by you".

**What is counted, in honest words**

- **Bodies looted, never "kills".** The game tells an addon what lies in a body only when you loot it. A body without any loot cannot be looted, so it is missing, and the true rate for each kill is a little lower than ours.
- Each body counts once, also if you open it twice or skin it afterwards. Chests, ore, herbs and fishing do not count.
- **"The last one" is the last body that had the item in it,** whether you got it or somebody else won it. Two pieces in one body are one find.
- **Only the kinds of creature count that have had the item,** once it has been found (question 1). Else the wolves on the way would spoil the rate. Before the first find all bodies count, because nobody knows yet.
- The rate is shown from the third find on. Before that it says "2 in 76", because one lucky find would make a nonsense rate.
- The count goes on over days, over Reset and with the gold tracker paused, until you take the item off.
- If the game hides what is in a body, that body is not counted and a note says so.

**The first version:** one item for each character, the two numbers, picked by one way. **Later:** several items, the count by creature with its name, "9 runs since the last one" in dungeons, and a history of finds.

Not part of this change: drop rates of other players or from websites, a guess when it will drop, a map, and an alarm for rare creatures.

## What the player loses or is not told

- What happened before the item was picked is not known, not even from the list of loot, because that has no bodies.
- Bodies without loot, and those that others loot, are in no number. In a group the rate can still be right, but "since the last one" is then not the number of kills.
- **From few finds the rate is a matter of luck, also the third.** The text can say how many finds it is made of, but many will not read it.
- Taking the item off, or picking another one, ends the count for good (question 4).

## What it needs from the game

| Need | State |
|---|---|
| What lies in the loot window | Recorded: `GetLootSlotLink`, at `LOOT_READY` or `LOOT_OPENED`. With auto loot one source saw only the first of the two, so listen to both |
| From which body | Recorded: `GetLootSourceInfo`. The number of a body stays the same, so it can be told that it was counted |
| Several bodies at once | On by default in this client. The function then returns pairs of body and amount. Seen in the code of another addon, not recorded |
| Which kind of creature | Part of that number, readable outside |
| **The same in a dungeon** | **Our sources differ.** One calls it open, the other says that two teams read it there and only the name of the creature is hidden. The second is newer |
| Real kills | `PARTY_KILL` counts them outside. In dungeons the creature is hidden. Not used in the first version |

## What is saved

For each character: the item, the bodies by kind of creature, the finds, and the bodies since the last one. A few hundred characters, because it is numbers for each kind and no list of bodies. v0.0.15-alpha leaves it alone and does not go on counting, so a visit to it leaves a gap that nobody can see.

## Together with other changes

- **A new file, the only one that reads the loot window.** Today the addon reads only messages. No other of the nine ideas needs it.
- Picking the item from the list of loot would replace the rule of `extend-gold-tracker` that a click on a line does nothing.
- `count-dungeon-runs` would bring the better number for bosses, which die once in a run.
- It is not the gold tracker: it counts without a session. Whether its place is still in that window is for the designer.

## Capabilities
### New Capabilities
- `drop-counter`: picking an item, what counts as a body and as a find, both numbers, and when there is no rate
### Modified Capabilities
- `loot-list`, if the item is picked there, and `tracker-windows`, if the counter stands in the tracker

## Impact

Two new files, one that reads the loot window and one without game functions that counts, `UI.lua` or `Tracker.lua` for the display, `Baggregate.toc`, and a test with the recorded orders of looting. Rough size: medium to large, and the largest of the nine to check in the game.

## To decide in the proper planning

1. **Which bodies count?** (a) All that you loot while the item is picked. (b) After the first find only the kinds of creature that have had it. (c) You choose the creature. **Recommended: (b).** (a) is smaller, but its rate is wrong as soon as you do something else on the way.
2. **How do you pick the item?** (a) A click on its line in the list of loot. (b) Put it on the counter from your bags. (c) A link: `/baggregate drop` and the item. **Recommended: (a), and (c) for what you have never had.** The longest droughts are about such items, and only a link can name them.
3. **One item or several?** **Recommended: one.** Several need a window of their own.
4. **What happens to the count when you pick another item?** (a) It is gone. (b) It is kept and goes on when you pick the item again. **Recommended: (b).** It costs little, and nobody wants to lose 800 bodies by a click.

## Assumptions to confirm

1. The counter does not depend on the switch "Gold tracker", and items "of the ..." count by their base item.
2. There is no sound and no light when the item drops. `signal-valuable-loot` is for that.

## For the designer

- A place for one item and two numbers: in the large gold tracker, in a tooltip, or as a small window. The small form of the tracker has no room.
- The states: no item picked, none found yet, one or two finds, many finds, and "some bodies could not be read".
- Picking an item, changing it and taking it off, with a question before a count is lost.
- Words that say "bodies looted" so that nobody reads "kills".

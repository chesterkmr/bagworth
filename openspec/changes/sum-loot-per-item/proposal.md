**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

"How much Runecloth was that?" The list of loot has a line for every single find, so the player would have to add up by hand. Players have asked for sums per item in two other trackers.

## What Changes

A switch in the list of loot, between single lines and one line per item. The second view says for each item how many there were, how many that is in an hour, and what they are worth together, the most valuable first.

**From play**

- After three and a half hours in the Plaguelands you switch the list over. The first line says "Runecloth x143, 41 an hour, 5 gold 72 silver".
- A long evening brings 1,600 finds. The single lines begin somewhere in the middle, because only the last 1,000 are kept. The sums per item still count everything.
- You open last week's session from the gold history and switch it over: the same view, for that evening.

**The rules**

- **One line per item, and one for all coins.** So each column adds up to the sum on top of the window.
- **The same item is one line,** also if you have reached a new level in between. The game writes your level into every link, so the link alone would give two lines. "of the Bear" and "of the Eagle" are two items.
- The count is pieces, not finds. The rate is pieces by the time of the whole session, without pauses. In the first minute there is none, as for gold.
- The highest vendor value comes first. What still loads and what has no price stands at the end.
- With auction prices there is a second column, as in the single lines.
- While you read, nothing moves. New loot waits, and "3 new" says so, as in the single lines.
- **The sums are counted on their own and not made from the lines.** The main amounts do not depend on them: if they ever disagree with Total, Total is right, and a note says that something is missing here.
- **Sessions from before the update:** if their list is complete, the sums are worked out from it once. If lines are missing, the view says that it cannot tell.

**The first version:** the switch and the second view, for the running session and for saved ones. **Later:** sorting by a click on a heading, a goal for an item ("143 of 200"), leaving out an item.

Not part of this change: a filter, an export, sums over several sessions, what an item really sold for, and a list for XP.

## What the player loses or is not told

- The view does not say when an item came, only the single lines do.
- Items that you sold, used or threw away since still count, because it is a list of loot.
- Very old sums go at some point (question 1).
- An item that was looted while auction prices were off keeps its vendor price in the second column, as today.

## What it needs from the game

Nothing new. Everything comes from the messages that the gold tracker reads already.

## What is saved

- For the running session and for saved ones: one short entry per item with count, vendor value and auction value. About 40 characters each, so an evening with 60 kinds of items takes about 2,400. The list of single lines can take 58,000.
- v0.0.15-alpha does not know the sums and goes on counting without them. The next login with the new version sees that, as it does for the single lines today, and the view says that loot is missing.

## Together with other changes

- **Builds on** `extend-gold-tracker` and `name-auction-prices`.
- **It replaces a decision of `extend-gold-tracker`:** "A sum per item, a filter, sorting, or an export of the list" was left out there, and number 21 of its assumptions says "one line per message, no sums per item". The single lines stay as they are. The rest of that sentence stays left out.
- `signal-valuable-loot` needs the same moment, when an item has just got its price. `count-kills-since-drop` could take its item from a line of this list.

## Capabilities
### New Capabilities
- None. The view belongs to the list of loot.
### Modified Capabilities
- `loot-list`: the second view, what it counts and what it says about older sessions
- `session-history`: what is kept with a saved session, and for how long

## Impact

`Earnings.lua` counts and saves, `Tracker.lua` calls it after the lines, `LootWindow.lua` shows it. `tests/earnings_test.lua` has to play its long session with the sums too, `tests/loot_test.lua` counts what one loot message costs, and `tests/window_spacing_test.lua` measures the new view. Rough size: medium. The counting is small, the second view in a window with strict rules is most of it.

## To decide in the proper planning

1. **How long are the sums of saved sessions kept?** (a) As long as the single lines, for the last 20 sessions. (b) For the last 100. (c) For all. **Recommended: (b).** They are small, and comparing with a session of two months ago is what they are good for. A hundred of them take about 240 KB.
2. **By which value are the lines sorted while auction prices are on?** (a) Always by the vendor's. (b) By the auction price. **Recommended: (a),** as the bars and the best session do. Sorting by a click can come later.
3. **Which view opens?** (a) Always the single lines. (b) The one you used last. **Recommended: (b),** with the single lines at first.
4. **Do sessions from before the update get sums?** (a) Yes, where their list is complete. (b) No, only new ones. **Recommended: (a).** It costs one more rule, but the view then works on the first day.

## Assumptions to confirm

1. Below one piece an hour there is no rate, because "0.3 an hour" helps nobody.
2. Coins have no rate of their own in this view. The tracker has it.
3. Pointing at a line shows the tooltip of the item, as in the single lines, and a click does nothing.
4. The switch counts for the window and not for each session.

## For the designer

- The switch in the window with the list of loot. The places near the top hold the sum, the place of the session, "3 new" and the headings.
- A line with name, count, rate and one or two values. Today a line has a time in front, which this view does not need.
- The line for all coins, items without a price, items that still load.
- Two sentences: loot is missing in the sums, and this session has no sums.
- What "3 new" means here, where new loot often changes a line and adds none.

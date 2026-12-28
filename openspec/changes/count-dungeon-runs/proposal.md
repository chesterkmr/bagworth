**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

Ten runs of a dungeon are one long session today, so nobody sees whether the short route pays more. And since 2026-11-20 the game lets players enter each dungeon only five times an hour, but shows no count: it only refuses. The best known tracker for this, Nova Instance Tracker, has 19.9 million downloads over all versions of the game.

## What Changes

**Two parts, which should be two steps.** First the runs inside a gold session, one by one. Then, as a change of its own, how often you have entered in the last hour. The second needs the first, and it has to count without a session too.

**From play**

- You farm Zul'Farrak with the gold tracker running. After the fourth run it says "Run 4: 11 min, 9 gold", and beside it the average and the best run.
- You die in the second run, walk back and go in again. It is still run 2.
- In a group your friend resets the dungeon, and the game tells you nothing. You press "New run". If you forget it, the two runs count as one long run.
- Second step: at the entrance the tracker says "Zul'Farrak: 4 times in the last hour, the first 52 minutes ago."

**The rules for runs**
- A run begins when you enter a dungeon for the first time in the session, when you enter it again after the game has said "Zul'Farrak has been reset.", or after a click on "New run".
- **Everything else goes on with the same run:** dying, walking back, a trip to a vendor, `/reload`, a login.
- **So a mistake goes one way only: two runs can become one, but one run never becomes two.** Other addons made 13 runs out of one visit.
- A run lasts from its first entering to its last leaving, without pauses. The way back after a death is part of it, the time between two runs is not. That time is shown apart, or the runs would look better than the hour.
- Its gold is what you have looted between the two, by the vendor price. An item whose price comes late still belongs to its run.
- The run that goes on when you press Reset is kept, but does not count for average and best.
- Only dungeons. No raids, no battlegrounds, and nothing counts while the tracker is paused. But a reset is noticed during a pause too, or two runs would become one. **Another dungeon ends the session and begins a new one** (`split-sessions-at-dungeons`), so the runs of a session are all of one dungeon. The run that goes on at that door ends with its session.

**The rules for the hour**
- **A wrong count is worse than none.** So the first version tells only what the addon has seen: which dungeon, how often, how long ago. It does not say "2 left" or "next in 12:40" while nobody knows how the game counts.
- If the game refuses, that counts more than our number, and the text says so.

**The first version:** step one, for the running session and in the tooltip of a saved one. **Later:** step two, a list of all runs, runs in the XP tracker, gold per hour at the limit.

Not part of this change: resetting by a click, starting a session when none runs, routes, bosses, and the time that others in the group need.

## What the player loses or is not told

- A reset by somebody else is very likely not seen, and then two runs are one until you press "New run". Neither is an empty dungeon that the server gives up by itself.
- All wings of the Scarlet Monastery and of Dire Maul have one name, so a change of the wing is no new run.
- Runs from before the update do not exist. Entries that were made while the addon was off are missing in the hour.

## What it needs from the game

| Need | State |
|---|---|
| Which dungeon | Read by the owner in Dire Maul: `GetInstanceInfo()`. Leaving is not looked at yet, task 1.1 of `mark-dungeons` |
| **The place can be old for up to three seconds** after a loading screen | Recorded for the text of the zone. Whether it holds for the name of the dungeon is not known. With `split-sessions-at-dungeons` both trackers ask again after one and three seconds, so a run can begin up to three seconds late |
| "... has been reset." | Recorded outside, as a system message. Inside a dungeon such messages can be hidden. Whether others in the group get it: not known |
| The refusal | Seen by another addon, as a system message, not as red text |
| Whether the five count for each dungeon or for all together, for the character or the account, from entering or from leaving | **Not known.** Blizzard's text says "each dungeon". Two addons assume all together. One case speaks for the hour beginning at leaving, or at the reset seconds later |

## What is saved

- With the running session: a short entry per run, with name, start, length and gold. About 60 characters, so 20 runs are 1,200. The history keeps them with the session. The session knows its last dungeon already, in its field `dungeon`. That does not tell runs apart.
- For step two: the entries of the last hour, for the account, because nobody knows yet for whom the game counts. v0.0.15-alpha ignores both. A session that it has counted in between shows its runs with a gap, and the next login has to notice that, as for the single lines.

## Together with other changes

- **It replaces a decision of `mark-dungeons`:** "Counting runs, a list of runs, the hourly limit on instances" was left out there, and number 8 of its assumptions says "Runs are not counted. Two runs of one dungeon in a session are one place." The places of a session stay as they are: the time outside still belongs to the zone outside.
- **`split-sessions-at-dungeons` comes first.** It brings the second reading of the place, the last dungeon of a session and the function that saves a session without Reset. Its rule is the same as here: one run never becomes two.
- `count-kills-since-drop` could say "9 runs since the last one" in dungeons, once runs exist. `show-repair-costs` and `sum-loot-per-item` add to the same saved session, and each needs the same care for older versions.

## Capabilities
### New Capabilities
- `dungeon-runs`: when a run begins and ends, what belongs to it, average and best
- `instance-limit`, in the second step: what is counted in the last hour and what is said about it
### Modified Capabilities
- `earnings-tracker`, `session-history`, `tracker-windows`: where the runs are shown and kept

## Impact

`Zones.lua`, `Earnings.lua`, `Tracker.lua`, `HistoryWindow.lua`, `History.lua` and their tests, with recorded and made-up orders of entering, dying and resetting. Rough size: runs medium to large, the hour small to medium after that.

## To decide in the proper planning

1. **One change or two?** **Recommended: two.** The runs are useful alone, and the hour waits for five answers from the game.
2. **What if a reset was not seen?** (a) The run goes on, and "New run" is there to split. (b) After some minutes outside a new run begins by itself. **Recommended: (a).** With (b) a trip to the vendor becomes a run.
3. **What does the hour say?** (a) Only what was seen. (b) "4 of 5, next in 12:40". **Recommended: (a), and (b) only when the checks have shown how the game counts.**
4. **How long are runs kept?** (a) As long as their session. (b) Only for the last 20 sessions. **Recommended: (a).** They are small.
5. **Which run is the best?** (a) The most gold. (b) The most gold for its time. **Recommended: (b),** as for sessions.

## Assumptions to confirm

1. A run of less than a minute is no run for average and best, and both stand there from the second finished run on.
2. If you visit two dungeons in turn, each has its own session, with its own runs and its own average. Only a session from before that update can hold two.

## For the designer

- In the large tracker: the present run, the average and the best, in a window that must not get higher by accident. In the small one: probably only the tooltip.
- The button "New run", which is needed seldom and must not be pressed instead of Reset.
- In the gold history: the tooltip of a session with runs. In the list of loot: perhaps a heading for each run, like those for days.
- Step two: at the entrance, with the tracker closed as well, and what stands there after a refusal.

## Why

A history is there to compare sessions, but its rows do not say whether a session was a dungeon run or questing in the zone around it. The owner asked on 2026-12-25: "We want to make distinct difference in history if it was exactly zone or dungeon, for both trackers. lets say if it was dungeon we will show the barrens(walling cavenrs) and something like that, find better approach". Nothing else here was decided by the owner. "The Barrens (Wailing Caverns)" is their example, and they asked for something better.

## What Changes

**Built on 2026-12-26, not released.** Groups 2 to 4 of `tasks.md` are the commits 162857a to 28d79f8. On the same day `reviewer` and `bughunter` checked the whole change and found no defects. Still open are the owner's looks at the client and in the game, tasks 1.1 and 5.1 to 5.6.

- **A sign in front of the name** says dungeon, raid or battleground, in every row and at the top of both histories. The dungeon stands there by its own name. An open zone has no sign, or "The Barrens +" and the sign when a dungeon was part of the session.
- **A session is named after the place where most of its time was spent,** no longer after the place where Start was pressed.
- **Pointing at a session names the places with their time,** up to three, and says in words what the sign means: "Wailing Caverns (Dungeon)".
- Both trackers note for their own session how much counted time was spent in each place, also while their windows are closed.
- Sessions from before the update stay as they are, without a sign.

Not part of this change:
- Counting runs, a list of runs, the hourly limit on instances, starting a session by itself.
- Filters, groups, a best session for each dungeon.
- Correcting a session by hand, and marking sessions that were saved before.
- Saying which zone a dungeon lies in, and a table of our own for that.

**Builds on `keep-xp-history`,** which was built on 2026-12-26 and is not released. This change was planned and built on its code: the window that both histories share, the XP entries, and the new fields of the XP session.

## Capabilities

### New Capabilities
- `session-places`: notes where a session was spent, names it after the place with the most time, and shows in both histories whether that was a dungeon, a raid, a battleground or an open zone

### Modified Capabilities
- `session-history`: an entry shows the place with the most time instead of the zone of Start
- `xp-history`: the same, pointing at an entry also names the places, and the sentence that the gold history looks as before goes

## Together with `keep-xp-history`

| | What follows |
|---|---|
| **Both in one version** (recommended) | No player ever sees an XP history without signs. Only sessions that were running or paused at the update have none. The changelog has one section. Its sentences that place and day are those of Start and that the gold history has not changed are replaced before anyone reads them |
| **`keep-xp-history` first, this one later** | Everything works, in this order only. XP sessions saved in between keep the zone of Start and get no sign, and the XP session of the moment counts as an old one a second time. The changelog needs a section of its own, which has to say that the rule has changed |

Both changes are on main and share the unreleased section of the changelog, so a release from main is the first row.

Either way the game has to be restarted completely, because there is a new file.

**It replaces assumption 8 of `keep-xp-history`** ("Zone and day are those where you pressed Start, as with gold, although questing takes you through several zones."). The day stays, the zone does not. Nothing in the files of that change has to be different for this one.

## Order of archiving

The order in the proposal of `keep-xp-history` stays, and **this change comes after it, as the eleventh and last.** It replaces four older requirements in their newest wording: "What an entry shows" from `keep-session-history`, and "What an XP entry shows", "Pointing at an XP entry" and "Two histories" from `keep-xp-history`.

**Before the older changes are archived, two checks have to be read with the new rule,** if they are done with a version that holds this change: 7.2 of `keep-session-history` and 5.2 of `keep-xp-history` both say that the entry shows the first zone. It shows the place with the most time. Then archive all eleven together, in this order. All eleven were archived in this order in a throwaway copy, and the result is valid in strict mode.

## Impact

- A new file, `Zones.lua`, the only one that asks the game where the player is, and its test `tests/zones_test.lua`. `Earnings.lua`, `Tracker.lua`, `XP.lua`, `HistoryWindow.lua`, `History.lua`, `XPHistory.lua`, `Baggregate.toc`, `.luacheckrc` and the tests change. `UI.lua` and `Options.lua` do not.
- The saved session of each tracker gets three more fields, and a history entry one. Nothing that is saved already is changed.
- README.md, CHANGELOG.md, three skills, `openspec/open-points.md`, and the list of files in CLAUDE.md.
- The release is not a task here.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**What the player loses or is not told**

1. **A session is named after the place where most of the counted time was spent, not after the place where you pressed Start. This replaces something you decided:** on 2026-12-23 you confirmed for the gold history "Place and day are those where Start was pressed. The list is sorted by that moment." (point 7 in the proposal of `keep-session-history`). The day and the order of the list stay as you decided, only the place changes, for gold and for XP. The reason: Start is often pressed at the entrance, and then a dungeon run says "The Barrens". Where you pressed Start is no longer told.
2. The dungeon stands by its own name with a sign, not as "Zone (Dungeon)". Which zone it lies in is not said, because the game does not tell us. The other places of the session are in the tooltip.
3. At most three places of a session are named, each with at least a minute. The rest is "Other places".
4. What was behind "Other places" is not saved and cannot be looked up later. If a dungeon is among them, for example the fourth longest place of an evening, the row has no plus and nothing names that dungeon.
5. Sessions saved before the update have no sign and no places, also when they carry a dungeon's name, and nothing in the window says why.
6. A session that is running or paused during the update counts as an old one until its Reset, because half a list would name the wrong place. So the first session of each tracker and character can lack its sign.
7. If you go back to v0.0.7-alpha and let a session count there, it counts as an old one too once you update again: no sign, and the name of the place where you pressed Start. That version does not note places. Sessions that are saved already keep their sign.
8. Runs are not counted. Two runs of one dungeon in a session are one place. If you die and walk back outside, that time counts for the zone outside.
9. There is one Best for everything. Dungeon and open zone are not compared apart, although their rates can differ.
10. The signs of a dungeon and a raid differ only by color, as in the game. If you cannot tell blue from green, the name and the word in the tooltip tell them apart.
11. The wing of the Scarlet Monastery or of Dire Maul is not named, because in both the game has one name for all of them.
12. In the gold history a row gets a tooltip only where it adds something: with two or more places, with a sign, or if the session is incomplete. A row that was one open zone has none, as today. In both histories: if only one open zone would be named, nothing says that a minute or more of the session belonged to no place or to places that are not named, for example loading screens, a place the game did not name, or many places that you only passed through.
13. A row named after a dungeon does not say that you were elsewhere too, and a second dungeon does not show in it either. Only the tooltip names them. The plus stands only behind an open zone.
14. Time is time, whatever you do in it. If you wait an hour in a city for a group and are in the dungeon for 40 minutes, the session is named after the city, with a plus and the sign.
15. Time in a loading screen belongs to no place. After many of them, for example in an evening of battlegrounds, "Other places" can stand in the tooltip although you were nowhere else.
16. One dungeon can stand in the list under two names, such as "The Deadmines" in a session from before the update and "Deadmines" in a new one. The game itself has both names.
17. If the game does not tell us in a battleground or in a fight where you are, that time counts as the open zone whose name it does tell, without a sign. No session is lost by it. Whether this ever happens is not known.

**How it works**

18. Gold and XP tracker each note the places of their own session. If you start them at different places, the same evening can have two names.
19. Equally long places: the one you entered first names the session.
20. The question before deleting names the same place as the row, without sign and plus.
21. The windows get wider only if a row with a sign is the widest one, by at most 21, with plus and sign 32, and twice that at the largest text.

## Why

Whoever levels wants to know whether what they do now is any good. The XP tracker forgets a session as soon as it is reset. On 2026-12-23 the owner decided that the XP history comes as a change of its own, and on 2026-12-25: "Lets plan implementation of xp tracker history, do research for best practice and use similar design that gold tracker uses".

## What Changes

- **Reset in the XP tracker saves the session** and no longer throws it away. The line below the bar says so, or why not.
- **A History button** at the right end of the buttons in the XP tracker opens a window like the gold history: the best XP per hour on top, below it every saved XP session of all characters, newest first, with place, day, length, levels and character.
- **Best only looks at sessions near your present level** and of at least 10 minutes, because XP per hour about triples on the way to 60. The others stay in the list, without a bar.
- Pointing at a session shows how much XP came from kills, quests and other sources, and if it is not compared, why. The red X deletes it after a question.
- The options page speaks of both histories. Each closes with its own tracker.
- **Nothing changes for the gold history.**

Not part of this change:
- Rested XP in the history, see assumption 2.
- Percent of a level, averages, sums, a best session for each character or each level, comparing two sessions with each other.
- Filters, sorting, a limit, exporting, notes on a session.
- An option for the range of levels or for the 10 minutes.
- Tabs or one window for both histories, and other ways to open the XP history, such as a command.
- The secondary names of characters, see assumption 10.

**Builds on `keep-session-history`, `track-xp`, `minimize-trackers` and `add-options-page`.** All are on main and released with v0.0.7-alpha.

## Capabilities

### New Capabilities
- `xp-history`: keeps finished XP sessions, shows the best one near the present level, lists all of them with date, zone, length, levels and XP per hour, and deletes single ones

### Modified Capabilities
- `xp-tracker`: Reset saves the session, and the history opens at the highest level too
- `session-history`: the gold history also goes past an open XP history
- `tracker-windows`: each history opens from the large form of its own tracker only
- `options-page`: text size, switching a tracker off, the notes beside the switches, Reset Position and Defaults cover both histories

## Order of archiving

The order in the proposal of `add-bag-button` stays, and **this change comes after those nine, as the tenth and last:** `show-bag-value`, `highlight-bag-items`, `track-earnings`, `keep-session-history`, `track-xp`, `move-bag-panel`, `minimize-trackers`, `add-options-page`, `add-bag-button`, `keep-xp-history`. It replaces older requirements in their newest wording: two from `track-xp`, two from `minimize-trackers` and five from `add-options-page`. All ten were archived in this order in a throwaway copy, and the result is valid in strict mode. `mark-dungeons` was planned later. If it is built, it follows as the eleventh, and its proposal goes on with this order.

**Before the older changes are archived, these checks have to be read with the new rules,** if they are done with a version that holds this change: 9.3 of `keep-session-history` (both trackers say the same at Reset), 7.7 there (Escape closes both histories), and 5.5 and 5.7 of `add-options-page` (five windows, and with XP switched off its history closes too). Then archive all ten together, in this order.

## Impact

- Two new files: `HistoryWindow.lua` with what both histories share, and `XPHistory.lua`. `History.lua` keeps only what is its own. `Earnings.lua`, `XP.lua`, `Tracker.lua`, `UI.lua`, `Options.lua`, `Baggregate.toc`, `.luacheckrc` and the tests change, and there is a new test, `tests/xp_history_test.lua`.
- `BaggregateDB` gets a second list, `xpHistory`, with one small entry for each session. The saved XP session gets three more fields. Nothing that v0.0.7-alpha has saved is changed, and v0.0.7-alpha leaves what is new as it is.
- README.md, CHANGELOG.md, three skills, `openspec/open-points.md`, and the list of files in CLAUDE.md.
- The release is not a task here.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**What the player loses or is not told**

1. XP sessions that you reset before this update are gone. Nothing can bring them back.
2. Rested XP is not kept and not shown, although it makes a session faster: with half kills and half quests by about half. Nothing in the history says so. The reason: whether this version of the game tells us how much of your XP was rested is not confirmed in the game. Sessions saved until then will never have it.
3. Best only counts sessions of at least 10 counted minutes whose last level is the present level of the character you are playing or up to 2 below. Any character's session counts. Everything else stays in the list, without a bar, however good it was.
4. So Best can get smaller when you reach a new level, because the best session falls out of the range. The list keeps it.
5. The rule of 10 minutes is only told in the tooltip of a session that it leaves out, and in the window while there is nothing to compare. After Reset the tracker says "Saved to the history." about a session of 5 minutes too, and not that it will never be Best.
6. Ten minutes do not rule out luck. If you hand in one large quest in a session of exactly 10 minutes, it can be Best at about twice your usual XP per hour. Nothing marks it. You can delete it.
7. A session under one minute, one in which nothing was counted, and one under 1 XP per hour is not saved. The line after Reset says which of the three it was. The third reason is not in the tooltip of Reset, as with gold, so you learn of it only when the session is gone.
8. Zone and day are those where you pressed Start, as with gold, although questing takes you through several zones.
9. An XP session that you started before the update is not lost. After Reset it stands in the history with the day of the Reset, "Unknown" as the zone, and only its last level.
10. Two characters with the same first name look alike in the list, as in the gold history.
11. The XP history opens only with the History button in the large XP tracker. While the tracker is small, closed or switched off, you cannot open it. One that is already open stays open when you make the tracker small or close it.
12. If both trackers, both histories and the bag panel are open on a small screen, there is no room for all of them, and the one you opened last lies over another. A click brings the other to the front, and you can drag them.
13. Switching the XP tracker off closes its history and keeps what is saved. Until you switch it on again, you cannot open it or delete from it. Switching the gold tracker off does not touch the XP history, and the other way round.
14. With the third button the XP tracker gets wider in some languages, small and large: at the normal text size about 310 in German, 320 in French and 262 in Russian, instead of 252. In English it gets wider only with very large text.
15. The game closes the XP history when you press Escape, when you close the game's options, and when you lose control of your character, for example through fear, as it does with the gold history. An open question closes with it, and nothing is deleted.
16. If you go back to v0.0.7-alpha, your saved XP sessions stay in the file, but that version does not show them, and its Reset throws the XP session away as before. When you update again, the saved ones are back.
17. If the game crashes, the XP sessions saved since your last login, logout or `/reload` are not in the history, as with gold. The session is then back in the tracker as it was last saved.

**How it works**

18. The XP history is a window of its own, without tabs that switch between gold and XP.
19. XP per hour is the large number, not percent of a level.
20. At level 60 Reset still saves the session, and the history can still be opened. The line after Reset stays there until `/reload` or logout, because there is no next Start.
21. There is no limit on saved sessions, and one list for all characters.
22. The last level of a session is the one at which it last counted. If you pause at level 20, play on and press Reset at level 23, the history says level 20. If you press Resume at level 23 before that, even right before Reset, it says levels 20 to 23, and the session counts as one of level 23, although all its XP came at level 20.

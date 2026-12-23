## Why

While leveling, players want to know how fast they are getting on and when the next level comes. The game's own bar shows how full the level is, but not how fast it fills or where the XP came from.

## What Changes

- Add an XP tracker in its own window, built like the gold tracker: Start, Pause, Resume and Reset, one session per character, independent of the gold tracker.
- It shows XP per hour, the counted time, the time to the next level, how much rested XP is left, and the XP of the session split into Kills, Quests and Other. A bar shows the level, with the part of this session standing out.
- The three rows always add up to Total, and Total is what the game's own XP bar has gained.
- At level 60 no session can be started, and a running one stops by itself.
- It opens with a new XP button on the bag panel and with `/baggregate xp`.
- **The button "Tracker" on the bag panel is now called "Gold",** so the row reads Filter, Gold, XP. `/baggregate tracker` stays.
- **Windows that were never dragged open side by side** instead of on top of each other. That covers the gold tracker, the XP tracker and the history. A window that was dragged stays where it was left.
- The empty history says "Reset in the gold tracker saves one.", because there are two trackers now.
- **Added after v0.0.3-alpha:** pointing at Reset says that XP sessions are not saved yet.

Not part of this change:
- A history of XP sessions. It comes as its own change. Until then Reset throws the XP session away. Its button will get the free place at the right end of the button row, and nothing else is prepared for it.
- Kills to the next level, XP of the last minutes, a row for discoveries, and an average over several sessions.
- A `/baggregate gold`. It can be added later with one line.
- A forecast that takes into account that rested XP runs out. The time to the next level follows from the XP per hour of the whole session.

**Builds on `show-bag-value`, `track-earnings` and `keep-session-history`.** All three are built and tagged as v0.0.2-alpha, but not archived. See "Order of archiving".

## Capabilities

### New Capabilities
- `xp-tracker`: measures the XP per hour of a session, splits it into kills, quests and other, and shows the time to the next level and the rested XP that is left

### Modified Capabilities
- `earnings-tracker`: the button that opens it is called Gold, and the window gives way to our other windows when it was never dragged
- `session-history`: the place where it opens, and the sentence in the empty history

`bag-value` does not change: none of its requirements names the button or the width of the panel. What this change replaces in the approved build sheets is listed in [build-sheet.md](build-sheet.md) under "What this replaces".

## Order of archiving

The two modified capabilities do not exist in `openspec/specs/` yet. They come from `track-earnings` and `keep-session-history`. **So `track-xp` is archived last,** after `show-bag-value`, `track-earnings` and `keep-session-history`. Archived in that order, the newer rule replaces the older one. The three older changes stay as they were approved.

Their open in-game checks still hold, read with the new names and places once this change is installed: the button is called Gold (9.1 and 9.8 of `track-earnings`), and the history opens with its **lower** edge level with the tracker's, not its top (7.6 of `keep-session-history`). For 7.8 there, which looks for the bag panel shining through the history at 200%, the history has to be dragged over the panel first, because it no longer opens there.

## Impact

- One new Lua file, `XP.lua`, and one new test, `tests/xp_test.lua`. The rules for counting go into `Earnings.lua`.
- `UI.lua` gets the XP button, the place rule, and the parts that both trackers draw alike. They move there from `Tracker.lua` and `History.lua`.
- The bag panel gets about 281 wide instead of 252 in English, because of the third button.
- Kill messages in German, Russian and Korean use numbered codes that our reader does not know yet. It learns them. Loot and coins are read exactly as before: none of their texts has such codes in any of the ten languages.
- `BaggregateCharacterDB` gets one more field. Sessions, settings and history from v0.0.2-alpha stay as they are.
- **From group 4 until group 5 is built, all XP is shown under Other.** No version is released in between.

## File list in CLAUDE.md

**The owner agreed to these lines on 2026-12-23,** three changed and two new ones. The main session puts them in, not a coder (task 6.4).

- "`Earnings.lua`: time and gold of a farming session, what the history keeps of it, time and XP of an XP session, and the reading of loot and kill messages; no WoW API, so it can be tested"
- "`UI.lua`: the bag panel, its place beside the game's bags, the parts and the places of our other windows, the saved choice in `BaggregateDB`, and the `/baggregate` command"
- new, after `History.lua`: "`XP.lua`: the XP window, the XP events, and the saved XP session in `BaggregateCharacterDB`"
- "`tests/earnings_test.lua`: checks the session, gold per hour, the waiting list, the counting and splitting of XP, and the reading of loot and kill messages in `Earnings.lua`"
- new, after `tests/history_test.lua`: "`tests/xp_test.lua`: checks what the XP window shows, counts and saves, and where it opens, with the stand-ins of `tests/own_frames.lua`"

## Decided by the owner on 2026-12-23

**The owner approved the plan on that day,** with point 6 and points 8 to 13 in the question.

1. An XP tracker as an additional window, after the pattern of the gold tracker. Layout "Next Level", as in [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md).
2. All XP counts, split into Kills, Quests and Other. Discoveries and everything the game does not name go into Other.
3. XP per hour is the large number, covers the whole session and shows "--" in the first minute. The time to the next level is worked out from it.
4. The window shows how much rested XP is left.
5. Its own session, independent of the gold tracker. What is not named here works as there.
6. Reset throws the session away until the XP history is built.
7. Buttons Filter, Gold, XP. Windows never dragged line up side by side.
8. XP without a known source appears up to two seconds later, in Other and Total together. The addon waits that long because the game may still name the source, and so no row ever has to shrink.
9. XP of a quest that the game reports too late stays in Other. Total is right either way.
10. XP earned while paused is not counted. It joins the dark part of the bar.
11. After login the session is paused and its window opens by itself, beside the gold tracker if that has a session too.
12. At level 60 a session stops by itself, keeps its numbers, and only Reset works.
13. `/baggregate tracker` keeps opening the gold tracker.

## Added on 2026-12-23, after v0.0.3-alpha

Reset throws an XP session away, and the window did not say so. **The owner approved this on 2026-12-23, in these words:**

- XP tracker, pointing at its Reset: "Ends the session. XP sessions are not saved yet." It goes away once XP sessions have a history.
- What is counted and what is saved does not change. No window changes its size.

The build sheet of this change does not show it, that of the history names it. It is of the same kind, in the same place and in the same font as the tooltip of the gold tracker. **It is built in group 8 of `keep-session-history` and checked in the game in 9.3 there.** This change is archived only after that. The change that brings the XP history takes the sentence out again.

## Assumptions to confirm

Not asked yet. The plan is built on what each one recommends, and each is easy to change later.

1. **Windows go past the bag panel.** If the bag panel or a bag stands in the way of a window that was never dragged, the window opens to the right of it, if the screen has room there. Without any free place it ends before the panel and lies over our other windows. Recommended, because then nothing is covered without need. The approved build sheet let it stop before the panel in both cases.
2. **XP switched off:** if a player can switch off XP on this client, the window has no sign for it. The clock runs on, and nothing is added. Recommended, because nobody has confirmed that Forever offers it.
3. **The sentence in the empty history** reads "No sessions yet. Reset in the gold tracker saves one."
4. **A single gain that skips a whole level** would count too little, because the game does not tell how large the skipped level was. Accepted: no quest gives that much.
5. **In README.md** the section "The tracker" becomes "The gold tracker".

## Why

Players say that the trackers are not always needed on the screen and take too much of it. Closing one helps only until the next login or `/reload`, because the window then opens by itself again, and nothing in the game says that the session goes on while the window is closed.

The owner's words: "we want to plan minimize feature, so users can collapse tracker or hide under radar or something like that, they complain that its not always needed to be seen so they want to minise it".

## What Changes

- A red arrow beside the X of both trackers switches between the large window and a small one with the number, the time and a pause or play button. Pointing at the small window shows the rest.
- Each window comes back after login and `/reload` as the player left it: open or closed, small or large.
- If a paused session's window stays closed after login, one line in the chat says so.
- Pointing at the X says that the session goes on and how to open the window again.
- The game's addon list at the minimap gets an entry for both trackers.
- **Windows that were never dragged now open with their upper edges in line instead of the lower ones,** so that the numbers of both trackers stand on one line.

Not part of this change:
- An option or a command for the small form, a small form of the history or of the bag panel, and a small form that shows only a title.
- A minimap button of our own, and any library for one.
- A sign on the screen that a session runs while its window is closed.
- Reset in the small window.
- Growing upwards by choice, and moving other windows out of the way.
- Closing the trackers with Escape, or hiding them in a fight.

**Builds on `move-bag-panel`,** whose groups 3 and 4 come first. Both change `UI.lua`, `CHANGELOG.md` and the same skills.

## Capabilities

### New Capabilities
- `tracker-windows`: the small form, what both trackers remember and tell, the chat line, and the entry at the minimap

### Modified Capabilities
- `earnings-tracker`: what the large and the small window show, as you left it instead of "opens by itself", upper edges in line
- `xp-tracker`: the same
- `session-history`: upper edges in line

## Order of archiving

None of these capabilities exists in `openspec/specs/` yet. Each comes from an older change that waits for the owner's checks in the game. The order is `show-bag-value`, `highlight-bag-items`, `track-earnings`, `keep-session-history`, `track-xp`, `move-bag-panel`, and **this change last.**

- The older changes stay as they were approved, with "lower edges in line" and "the window is open" in them. Each requirement changed here replaces the whole older one, so nothing of that is left at the end.
- It takes over the newest wording: for the gold tracker that of `track-xp` ("Tracker window" from `track-earnings`), for the history that of `move-bag-panel`.
- All seven were archived in this order in a throwaway copy. Every step went through, the result is valid in strict mode, and no "lower edges" is left in it.
- **Before the last step the older checks in the game have to be read with the new rules:** 7.2 of `track-xp` says "lower edges in line", and 9.1 of `track-earnings` was written when the window always opened after login. If the checks are done with a version that holds this change, archive all seven together, in this order.

## Impact

- `UI.lua`, `Tracker.lua`, `XP.lua`, `Baggregate.toc`, `.luacheckrc` and the tests. No new file, no change to what is counted or saved in the history. `History.lua` stays as it is.
- `BaggregateCharacterDB` gets two more fields. Sessions, history, settings and the places of dragged windows stay.
- Three new global functions, because the game's addon list calls them by name.
- README.md, CHANGELOG.md and three skills. CLAUDE.md needs no change: its lines about the files still hold.

## Release

The owner on 2026-12-24: "once it ready release next version". So the movable bag panel and this change go out together as v0.0.5-alpha, with one section in `CHANGELOG.md` that `move-bag-panel` begins. The release is not a task here.

## Decided by the owner on 2026-12-24

The design, together with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), in these words:

1. "A red arrow beside the X makes a tracker small and large again. Small, it keeps its width and shows the number and the time."
2. "The X closes it and the session goes on. With the window closed, nothing on screen shows that a session is running."
3. "The game's addon list at the minimap gets one entry, Baggregate: click for gold, right-click for XP. If an addon hides that list, the entry is gone with it. Players without other addons in the list get a new small number at the minimap."
4. "Notes such as "Some loot could not be counted." show on a small window only when you point at it."
5. "After login each window comes back as you left it. If a paused session's window stays closed, a chat line says so at every login until you resume or reset it. After /reload there is no such line."
6. "A tracker made large can cover a small one below it."
7. "The history gets no small form."
8. The pause button: "Start, pause and resume without enlarging the window. Clicking it by accident stops the counting: the light goes out and "Paused" appears." Reset is only in the large window.
9. Upper edges in line instead of the lower ones: "The numbers of both trackers stand on one line, large or small. Beside the gold tracker, XP opens 79 lower and the history 118 lower than today. Windows you've dragged stay where they are."
10. Earlier the same day: hints at the X and at the small window, and what is open and small is kept for each character.

## What the player loses or is not told

Agreed above, or it follows from that. Here in full, because nothing in the game says it.

- **A closed window means no sign at all.** A session can run for hours unseen. After login the chat line helps, after `/reload` nothing does.
- **A small window does not show that it has a note.** It looks the same with "Some loot could not be counted." as without. Only pointing at it tells.
- **A small window does not light up when loot or XP is counted.** The number changes, and that is all.
- **A click on the small window's button by accident pauses the session,** and what is looted from then on is not counted.
- **Without another addon in the game's list, the small number at the minimap is new,** and this addon has no option to hide it.
- **Players who never dragged a window find XP and the history lower than before.**
- **An XP session at level 60 gets no chat line.** It has stopped by itself, and its numbers wait behind the closed window until Reset, without a word about it.
- **While the gold tracker is small, the history cannot be opened,** because the History button is in the large window only. One that is already open stays open.

## Not asked yet

The owner has not seen these. The order from 2026-12-24 is: "if there will be any questions use recommended defaults and ill review it at the morning". The plan is built on the defaults, and each is easy to change later.

1. **A tracker made large can cover more than a small tracker below it:** also the bag panel, the bags, the history or a large tracker, whatever is there. At the lower edge of the screen it moves up and covers what is above it. Default: yes, it always comes to the front, and nothing else moves.
2. **"Until you resume or reset it" is not quite true for the chat line:** logging out pauses every session, as before. If you resume a session, leave its window closed and log out, the line is there again at the next login. Default: keep it, because the session is paused then.
3. **The chat line comes three seconds after login,** so that it stands below the game's first lines. If the server sends the guild's message of the day later than that, it stands below ours. Default: three seconds, as the game waits before a message of its own.
4. **After the update each tracker with a session opens once more, large, even if you had closed it.** The older version did not save that it was closed. Default: once per character, as today.
5. **If the game crashes, the windows come back as they were at the last login, logout or `/reload`,** like the sessions. Default: accept it.
6. **An XP session at level 60 gets no chat line,** although the approved sentence says "at every login until you resume or reset it". It cannot be resumed there, only reset. Default: no line.
7. **While the gold tracker is small, the history cannot be opened,** because the History button is in the large window only. One that is already open stays open. Default: make the tracker large first, no second way to the history.
8. **The tooltip of the entry at the minimap has one more white line than the approved picture:** under gold per hour it says when the price of a looted item is still loading, or that items are not counted in this language. Without it the number would look final. Default: show it.
9. **A `/reload` within three seconds after login drops the chat line,** and none comes until the next login. Default: accept it.

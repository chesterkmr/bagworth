## Why

A tester ran a tracker in Stratholme and then went into the next dungeon without Reset: everything stood under Stratholme. The owner on 2026-12-28: "We just faced bug, tested entered next dungeon without resets and all coupled in to stratholme stats, we need to offer reset or reset automatically once dungeon is entered while tracker did run". The version, the language and the second dungeon are not known. The cause is known from the code: only the Reset button ends a session, and a session is named after the place with the most time.

## What Changes

- **Another dungeon or raid begins a new session.** The old one is saved to the history, exactly as Reset does. No question, no click, no sound, for each tracker on its own. This also holds for the first dungeon after the open world.
- **One run stays one session.** Dying and walking back, leaving, a battleground and the same dungeon again never end one. A session of less than a minute goes on, because it could not be saved.
- **A paused tracker waits.** In another dungeon its button says "Start" in place of "Resume", and the line under the bar says "Start saves this session first."
- **Two texts say what happened:** one line in the chat for both trackers, and "Your last session was saved." in the tracker for its next five minutes. If there was nothing to save, the tracker says why in the same place, as after Reset, and the chat says nothing.
- **An open loot list goes on with the new session,** and waits with it while the player reads.
- **The place is asked again one and three seconds after a loading screen,** in case the game still tells the old one. The places in both histories get more exact by it too.

Not part of this change:
- A pop-up, a way back, and a switch in the options.
- A new session for a second run of the same dungeon, counting runs (`count-dungeon-runs`), and telling wings apart.
- Ending a session when the player leaves a dungeon, or starting one when no session runs.
- Taking apart sessions that are already mixed.
- The name of the dungeon in the tracker window.
- README.md and CHANGELOG.md are the writer's, group 4 of the tasks.

**The design:** [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md). **Builds on** `save-unpriced-sessions` and everything before it, all built, none archived.

## Capabilities

### New Capabilities

- `dungeon-sessions`: when another dungeon begins a new session, what never does, what a paused tracker does there, what the player is told, and that every amount is in exactly one session

### Modified Capabilities

- `earnings-tracker`: Start, Pause and Resume, Logout and reload, the mark for hidden loot, and the order of the notes under the bar
- `xp-tracker`: the same for Start, Pause and Resume and the logout, and every gain is in exactly one session
- `session-places`: which places one session can have, and what names it
- `tracker-windows`: what pointing at the button of the small form says
- `loot-list`: what an open list does at the door

## Order of archiving

The order in the proposal of `save-unpriced-sessions` stays, and **this change comes after it, as the twenty-first and last.** It replaces 13 older requirements in their newest wording: "Starting a session", "Pause and resume", "Hidden or unreadable loot messages" and "Logout and reload" from `track-earnings`, "Starting an XP session", "Every gain counts exactly", "Pausing an XP session" and "XP session after logout and reload" from `track-xp`, "Time in each place" and "The place that names a session" from `mark-dungeons`, and "Why coins grow when others loot", "Hints at the buttons" and "Start, Reset and switching off with the list open" from `plain-texts`. All twenty-one were archived in this order in a throwaway copy on 2026-12-28, and the result is valid in strict mode.

`count-dungeon-runs` is only an idea. If it is built, it comes after this change, because a session then has one dungeon.

**Older decisions that this change replaces:**

| Change | Decided there | Now |
|---|---|---|
| `track-earnings`, `track-xp` | A session begins with Start and ends with Reset | Another dungeon ends one and begins the next |
| `mark-dungeons` | "Not part of this change: ... starting a session by itself." | A running session is followed by a new one at another dungeon. Without a session still nothing starts |
| `mark-dungeons` | The place is asked once at each event | And again after one and three seconds |
| `minimize-trackers` | The tooltip of the button in the small form is its word | In one case it is "Start saves this session first." |
| `extend-gold-tracker` | Only Reset ends the session that the list of loot shows, and the list stays with it | At another dungeon the list goes on with the new session |

**Older checks, if they are done with a version that holds this change.** None becomes void.

| Change | Read with the new rule |
|---|---|
| `mark-dungeons` | 5.2: press Start less than a minute before going in, or inside. The zone in the tooltip then comes from the time after leaving. 5.3: the longer time outside has to come after the dungeon |

## Impact

- `Earnings.lua`, `Zones.lua`, `Tracker.lua`, `XP.lua`, `UI.lua` and `LootWindow.lua`. No new file, so `/reload` is enough after the update from v0.0.17-alpha.
- `tests/own_frames.lua` and the tests for earnings, zones, tracker, XP, both histories, the loot list and the distances of the windows.
- One more field in each running session. Nothing that is saved already changes.
- CLAUDE.md, three skills and `openspec/open-points.md`.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". The order leaves open "offer or automatic". Everything else was settled by the main session, the designer and this plan. The design belongs to them. Each is easy to change later.

**What the player loses or is not told**

1. **There is no common sum any more for an evening through several dungeons,** no switch to get it back, and no way back once a session was saved. The entries in the history are not added up.
2. **The first dungeon after the open world begins a new session too.** The order says "once dungeon is entered while tracker did run", and on 2026-12-25 the owner wanted a "distinct difference in history if it was exactly zone or dungeon". **The researcher recommended the opposite:** the session goes on there, because many press Start at the entrance. So whoever presses Start outside and waits for a minute or more gets an entry for the wait if anything was looted, and the dungeon counts from the door.
3. **After the dungeon nothing is split.** Whoever leaves and quests outside with the tracker running has dungeon and questing in one session, named after the place with the most time, as today.
4. **A second run of the same dungeon stays in the same session,** also in a fresh copy, because the game does not tell it from a walk back after a death. The same holds for the wings of the Scarlet Monastery and of Dire Maul, which have one name each. Nothing says so.
5. **Loot lists go sooner.** Only the last 20 sessions of all characters keep theirs, and now every dungeon makes one. Nothing says so when an old one goes.
6. **A session of a minute or more with nothing counted is dropped,** and with it the mark that some loot could not be counted. So is an XP session under 1 XP per hour. Only the tracker says so, in the words of Reset and until five minutes are counted in the new one: "Not saved: nothing was counted." or "Not saved: under 1 XP per hour." Nothing comes in the chat.
7. **The way to the next dungeon and the loading screen count for the old session** and lower its gold and XP per hour.
8. **Loot from less than a minute before the door counts for the new dungeon,** if Start was pressed that shortly before.
9. **An item whose price the game has not told at the door is missing in the saved sum for good.** The entry is marked as incomplete, and its list has the item with "--", as with Reset today.
10. **An item that was won in the old dungeon and arrives only after the loading screen counts for the new one.** Whether that happens is not known.
11. More short sessions make it easier for a lucky one to become the best gold per hour. The best XP per hour still needs 10 minutes, so more rows of the XP history have no bar.
12. Whoever looks at the tracker only after five counted minutes finds the reason in the chat or in the history.
13. **In these five minutes the large tracker shows no other note** than what became of the last session, saved or not. The number is "--" for the first minute without its reason, and "Some loot could not be counted.", "Auction prices were off for some loot." and "Coins include your group share." come later. The small tracker tells all of them on pointing.
14. `/reload` within three seconds of the door drops the line in the chat, as after a login. The session is saved all the same.
15. **If the game hides the name of a dungeon, no new session begins,** and nothing says why. The old one goes on, as today.
16. **A new session can begin up to about three seconds late,** if the game tells the new place that late. What is looted in these seconds counts for the old one.
17. **At the door nothing tells a player that a tracker is still paused.** Only its open window shows "Start", and with the window closed nothing does, as today.
18. **Sessions that are mixed already stay mixed,** in the history and in a tracker that runs or is paused during the update. A dungeon that such a session already holds does not split it until the first dungeon after the update. From then on that one counts as the last, and any other splits it, also one that it already holds. A session of v0.0.7-alpha or older goes on in the first dungeon after the update, wherever it was started.
19. If the language of the game is changed during a session, the same dungeon has another name and begins a new session once.
20. A saved session that is open in the loot list and loses its list to a newer one still shows its lines until the window is closed.

**How it works**

21. **Automatic and without a pop-up,** although the order would also allow an offer. FarmLog has removed its question at instances, GoldDigger has dropped its own, and the code of Recount calls its pop-up "annoying". Nothing is deleted here, so a wrong guess costs a sum and no data.
22. Going back into a dungeon after another one begins a third session, not the first one again.
23. Battlegrounds neither end a session nor count as the last dungeon.
24. A click on "Start" in a paused tracker saves and begins at once, without a question. The sentence above says so before the click.
25. Gold and XP go apart if they were started at different times: one can begin anew at a door at which the other goes on, because it has less than a minute.
26. The line in the chat names the dungeon that was entered, not the one that was saved.
27. If the game still tells the old place after a loading screen, the button of a paused tracker says "Resume" for up to three seconds before it says "Start". Whoever clicks it in that moment gets the new session a moment later all the same. **The other way round a click can split one run:** paused in Stratholme, brought straight back from Scholomance, and "Start" clicked while the game still says Scholomance. Stratholme is then saved, and its run goes on in a new session. It needs a click within three seconds and an old name of a dungeon, which nobody has recorded.

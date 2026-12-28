## Context

Only the Reset button ends a session. `ns.enterZone` (`Earnings.lua:154`) notes another place in the same session, and `listZones` (`:410`) names the entry after the place with the most time. So Stratholme and the next dungeon become one entry. See [proposal.md](proposal.md) for the report.

**How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** What others do and what is known of this client is in [research.md](research.md).

Words: **to cut** is to save the session as Reset does and to start a new one. **Elsewhere** is in a dungeon or raid that is not the last one of the session. "Dungeon" means both of them. "Zone" in the code is any place, as in `Earnings.lua`.

**Tried:** a rough version of decisions 1 to 11 was built on 2026-12-28 in a throwaway copy and played with the project's own tests. "Tried" below refers to that. Nothing was run in the game. Line numbers are those of commit d695b05.

## Goals / Non-Goals

**Goals:**
- Reset and a cut save with the same code, so they cannot drift apart.
- Whether a place cuts, and whether there is enough to save, is decided in `Earnings.lua` and tested there.
- One door makes at most one cut for each tracker, however many events and timers there are.

**Non-Goals:**
- Telling two copies of one dungeon apart. The client gives nothing reliable for it (`research.md`).
- Counting runs. That is `count-dungeon-runs`.

## Decisions

### The rule

**1. `ns.isSplitAt(session, now, name, kind)` in `Earnings.lua` says whether this place cuts.** The first line that applies:

| Case | Answer |
|---|---|
| No name, or `kind` is neither `"party"` nor `"raid"` | no |
| Less than `MIN_SECONDS` counted (`ns.getSeconds`) | no |
| `session.dungeon` is there | yes if name or kind differ from it |
| It is missing, and the session has no `zones` | no: an old session, see decision 3 |
| It is missing | yes unless this name and kind stand in `zones` |

It works for running and paused sessions and for both kinds, and it changes nothing. Beside it two functions say why Reset would not save, and `ns.toEntry` and `ns.toXPEntry` go by them from now on: `ns.whyNotSaved(session, now)` returns nil, `"tooShort"` or `"nothing"`, and `ns.whyXPNotSaved(session, now)` also `"tooLittle"`. The conditions are the ones of today, moved. `ns.toXPEntry` settles the waiting XP before it asks, as today.
*Rejected:* asking the game for the number of the map or for copies. Name and kind are what the histories already go by.

**2. A session keeps its last dungeon in one new field, the same in both kinds:** `dungeon = { name, kind, seconds }`, missing for none. `ns.enterZone` writes it for `"party"` and `"raid"`, before its first line returns for a session without `zones`. So Start, Resume, a cut and every change of zone keep it up to date, and a battleground leaves it alone. After a cut it is the new dungeon at once, which is why a second event or timer finds nothing to cut.
`seconds` is `activeSeconds` at the last time that this version counted. `moveClock` brings it along, as `zonedSeconds`.
*Rejected:* the number of the zone in `zones`. Sessions from v0.0.7-alpha have no `zones`, and they could then never cut.
*Rejected:* no field, and "every dungeon in `zones` counts as the last one". If a session has met two dungeons in its first minute, going back into the first one would mix them.

**3. Older sessions and older versions.** `isUsable` in both files must not ask for `dungeon`, or the update would lose sessions. `ns.reopenSession` drops it if it is no table or if its `seconds` are not `activeSeconds`: then an older version has counted in between, and may have been in other dungeons.

| Session | What holds |
|---|---|
| v0.0.8-alpha to v0.0.17-alpha, running or paused through the update | No field. A dungeon in `zones` counts as the last one, any other cuts. The next dungeon that it enters writes the field |
| v0.0.7-alpha or older, or one in which such a version has counted | No field and no `zones`. The first dungeon it meets becomes its last one, the next other one cuts. Whether it was started in that first dungeon nobody can tell, and one run must not become two |
| Back to an older version and forward again | That version leaves the field as it is. If it has counted, the field is dropped, and one of the rows above holds |

An entry of the history gets no new field.

### When the place is asked

**4. After both events, and again 1 and 3 seconds later.** Each tracker gets a local `followZone()`, and it is the only thing that these moments call:

| Moment | Does |
|---|---|
| `PLAYER_ENTERING_WORLD` | `openSaved`, then `ns.askZoneAgain(followZone)`, in the gold tracker then `reopenLines` if there is something to reopen, then `followZone()` |
| `ZONE_CHANGED_NEW_AREA`, only while the session runs, as today | `ns.askZoneAgain(followZone)`, `followZone()` |
| `PLAYER_LEAVING_WORLD` | As today: from now on in no zone. **Never a cut:** the target is unknown, and it comes at `/reload` and logout too |

`followZone()` reads `ns.getZone()` once and does one of four things: nothing without a session, draw a paused tracker that is in sight (decision 8), cut if the session runs and `ns.isSplitAt` says yes, and otherwise `ns.enterZone`.
**`ns.askZoneAgain(callback)` in `Zones.lua`** starts two `C_Timer.After`, with 1 and 3 seconds. The file still keeps nothing and listens to nothing.
- **Why it is worth its lines:** the text of the zone was recorded as old for up to three seconds after a loading screen (`research.md`). Whether that holds for the name of the dungeon is not known, and neither is whether the second event comes at every door. If both went wrong, the reported fault would still be there, and only an evening in the game would show it. Today it also puts a few seconds under a wrong place.
- **While a session runs, an old reading can only delay a cut.** The old place is its last dungeon, or no dungeon at all. Neither cuts.
- **A click can go by an old name.** Paused in Stratholme, on into Scholomance and brought straight back: if "Start" is clicked while the game still says Scholomance, Stratholme is saved, and one run becomes two sessions. It needs a click within three seconds and an old name of a dungeon, which nobody has recorded. Accepted (assumption 27).
- **The timers need no owner and no number.** They ask "where is the character now", which is right for whatever session there is by then: none, a paused one, a new one. Recorded at three loading screens: no timer runs before they end (`forever-api.md`, end of "Bags and items").
- **The order in the gold tracker changes:** the zone comes after `reopenLines`, because a cut at `/reload` calls `ns.toEntry`, which reads `session.lines`, and those of an older version are only made there. Should `reopenLines` fail, the timer enters the zone a second later. The window and the listening still come before it.

*Rejected:* asking only at the event, as today. *Rejected:* waiting 0.5 seconds as others do: loot could come in between.

### The cut

**5. In each tracker one local function saves and replaces the session, `finish(now, new)`, and Reset and the cut both call it.** `new` is the new session, nil for Reset. In this order:

| Step | Reset button | Cut |
|---|---|---|
| 1 | | The new session is made: `ns.startSession(now, GetServerTime(), name, kind)` |
| 2 `finish` | Gold: `ns.countWaiting`, `ns.toEntry`, `ns.addEntry`. XP: `ns.toXPEntry`, `ns.addEntry`. Then the local session and the saved one become `new`. Returns the entry, the reason and the old session | The same |
| 3 | `afterReset`, sound, `listen()` | `afterReset` goes, the note of decision 7, `listen()`, the chat line (decision 9) |
| 4 | `draw()` | `draw()`, only if the window is visible |
| 5 last | Gold: `ns.moveLines`, `ns.limitLists`, `ns.showSaved`. XP: `ns.showSavedXP`. In a local function of their own that both call | The same |
| 6 | Gold: `ns.followReset(entry)` | Gold: `ns.drawLoot(true)`, at a click `ns.drawLoot()` (decision 10) |

- **An error costs no session.** Up to `ns.addEntry` the old one is untouched, and the next event or timer tries again. After it only two assignments follow, so there is no moment in which an entry is saved and the old session still runs. That is why the new one is made first. Everything visible comes after both.
- **An item that waits for its price** is not carried over. `ns.toEntry` marks the entry as incomplete, as at Reset. Its price arrives for nobody: `isWaitingFor` goes by the new session.
- **It works in a fight as Reset does:** only plain frames of ours and saved tables.

*Rejected:* calling the click handler of Reset from the cut. It makes a sound, says "Saved to the history." and leaves no session.
*Rejected:* carrying waiting items into the new session. They would count for the wrong dungeon.

**6. XP is counted by the last reading, so no gain gets lost or counted twice.**
- **At the door the bar is not read.** The old session is saved as the events have left it, and the new one starts from its `session.level`, `session.xp` and `session.xpMax`, which are the last reading. XP that the game has told nobody about by then counts in the new one. A `/reload` reads the bar before it asks for the place, as at every reload.
- **The one exception is the highest level:** if `isHighest()` is true at the door, nothing is cut. `follow()` takes the reading, the session stops by itself, and it is drawn as a paused one.
- **What the bar says at that moment does not matter,** so there is no condition "never while `UnitXPMax` is 0". While the client does not know the XP, or tells only half of a new level, both sessions meet at the last reading that was good, and what came since counts in the new one. A cut that waited for the XP would have to be remembered. Tried: 0 at the door, XP during the loading screen and a new level during it each add up.
- **At the click on "Start":** no reading for the old one, because nothing counts during a pause and its last level has to stay. The new one starts from `UnitLevel`, `UnitXP` and `UnitXPMax`, as Start does. While `UnitXPMax` is 0 the click does nothing, as today.
- `ns.toXPEntry` gives unnamed XP to Other. What a message has named and the bar has not brought yet is dropped with the old session, as at Reset.

*Built first, taken back after the review:* reading the bar at the door, so that XP from the loading screen is in the old session. See "Found by the review".

### What the player sees

**7. The notes.** Sheet, "Texts" and "The note line".
- `ns.LAST_SAVED` and `ns.START_SAVES` stand in `UI.lua` beside `ns.FIRST_MINUTE`, and with them the 300 seconds, because both trackers need all three.
- A local of each tracker, in no saved table, holds the note about the session that a cut has ended: `ns.LAST_SAVED` with an entry, and without one the reason that Reset would show, from `ns.AFTER_RESET`, in the XP tracker also `TOO_LITTLE`. The cut sets it, Start takes it away. Both kinds have the same rank and the same 300 seconds.
- `getNotes` of `Tracker.lua` puts `ns.START_SAVES` or this note in front. `XP.lua` gets a `getNotes` too, with "Shown after one minute." as its last, and nothing at the highest level. Large form and tooltip of the small one both go by it, in the XP tracker through `ns.addNotes` below the amounts.
- **`markIncomplete` writes the first of `getNotes`** and no longer `INCOMPLETE` itself.
- Both texts go into the lists that `layOut` measures. Tried: no window changes its size, and `tests/window_spacing_test.lua` still passes.

**8. A paused session elsewhere.** Sheet, "The button".
- `ns.drawSession(window, session, onTick, startsNew, playHint)` gets two values more. `startsNew`: the button of a paused session says `START`. `playHint`: what the tooltip of the play button says in place of the word, nil for the word. It keeps it in `window.playHint`.
- `startsNew` is `ns.isSplitAt` for a paused session at `ns.getZone()`, in the XP tracker never at the highest level. `first` and `playHint` are there if besides nothing speaks against saving (decision 1).
- **Word and notes are worked out at each drawing.** `followZone` draws a paused tracker in sight anew after each loading screen, at once and with both timers. A tracker that is opened draws anyway. `ZONE_CHANGED_NEW_AREA` is still not heard while paused: into a dungeon there is always a loading screen.
- **The click asks again** and goes by that, whatever the button says. Elsewhere it cuts, otherwise it resumes. It makes the sound of Start and no other.
- So `ns.getZone()` is now also asked while a session is paused, but only by a drawing or a click.

**9. One line in the chat for both.** `ns.tellSplit(key, name, isAtOnce)` in `UI.lua`, beside the line after a login. `key`: `"gold"` or `"xp"`. The first report starts one `C_Timer.After(SECONDS_BEFORE_CHAT, ...)`, a second one within that time joins it, and one line is written. If the second one names another dungeon, the line that waits is written first, and the new one waits for its own three seconds. `isAtOnce`, for the click, writes everything that waits now, and the timer then finds nothing. Called only with an entry. If the place came late, the line comes three seconds after the cut and not after the loading screen.

**10. The list of loot follows with `ns.drawLoot(true)`, and one thing in it has to change.** Read in `LootWindow.lua` and tried with nobody reading, with the mouse on a line and scrolled down:
- **It can follow.** `isCurrent()` compares the session itself, so another session counts as outdated. If nobody reads, `draw()` shows the new one. If somebody reads, `isOutdated` is set, nothing moves, and `letIn()` later draws the new session as a whole. `drawSums()` goes by `amounts`, the old session, so its sum stays, and `shown` stays nil, so the button stays pressed in.
- **What the reader keeps is harmless.** The rows come from elements of the window's own. `amounts` is the old session table, which nobody writes any more, and its `lines` are the same table that the saved entry has. A later cut or Reset takes the list from an entry, never lines out of the table.
- **To change: the number of new lines.** `countNew()` counts all lines since the last drawing. If "1 new" of the old session waits at the door, "3 new" would stand there after two new ones, and only two would come in. So where `ns.drawLoot` sets `isOutdated` and the running session is another one than `amounts`, it also sets `listedCount` to the number of lines so far and calls `drawSums()`.
- **A saved session in the window stays as it is,** also if it is the one that loses its list as number 21. After Reset the window says that at once, because there the player has clicked. Here it says so at its next opening.

*Rejected:* `ns.followReset`. The window would stay with the old session, and new loot would come in nowhere in sight (sheet).

**11. Locals and upvalues are no limit.** Tried: 84 locals at the end of `Tracker.lua` (77 today), 82 in `XP.lua` (75), 95 in `UI.lua` (92), of 200. No function gets near the 60 upvalues that Lua allows, the most in these three are 24. The table of the texts for the chat and what waits belong into a `do` block with `ns.tellSplit`.

## What meets

| What meets | What holds |
|---|---|
| Under a minute and nothing counted | Goes on: the minute is asked first |
| Elsewhere, paused, and "Your last session was saved." still applies | "Start saves this session first." alone. With nothing to save the other one stays |
| Hidden loot in the first five minutes after a cut | The large form says it after them, the small form at once |
| Both events and both timers at one door | The first that names the new dungeon cuts, the others find it as the last one |
| Reset, Pause or a click on "Start" between event and timer | The timer finds no session, a paused one, or one that belongs here |
| Resume within three seconds of a loading screen, by an old reading | The session runs, and the timer cuts |
| The place is still old at 59 seconds and new at 61 | It cuts. With the name at the event it would have gone on |
| `/reload` between event and timer | The reading after the reload cuts |
| The highest level is there at the door | Nothing is cut. The reading that is taken only then stops the XP session, so it is paused, and the button stays disabled |
| XP at the door that the game has told nobody about, also with a new level | It counts in the new session, at the next event |
| Start in Stratholme within three seconds of leaving another dungeon, by an old reading | The other one is noted as its last. The timer enters the right one, under a minute |
| The open zone Blackrock Depths and the dungeon of that name | The kind tells them apart: from the zone into the dungeon cuts |
| The language of the game changes during a session | The same dungeon has another name and cuts once. Accepted |
| Gold and XP cut two seconds apart at one door | One line in the chat |
| Gold cuts at one door, and XP within three seconds at the next one, because it had less than a minute at the first | Two lines, each with its own dungeon |

A session that is named after an open zone and lists a raid and a dungeon can now only come from before the update, or from two short visits in the first minute. Sign, plus and tooltip of `mark-dungeons` stay as they are for it.

## Tests that expect the old rule

Tried: these fail, and no other test does. `tests/spacing_test.lua` was not played, it only draws the price row. Each gets a start inside the dungeon, or less than a minute before it, and keeps what it checks.

| Where | Why |
|---|---|
| `tests/own_frames.lua`, `newJourneys`: "on the way to a dungeon", "reload inside", "an earlier version has counted", "an earlier version without counting". Both trackers play them | A minute or more in The Barrens before Wailing Caverns |
| `tests/tracker_test.lua`, "An error in the lines costs lines" (`relog`) | `/reload` in a dungeon after 100 seconds in Duskwood |
| `tests/xp_test.lua`, "Highest level in a dungeon" and "Started at different places" | As the first row |
| `tests/xp_test.lua`, the zone of Start (line 2372) | It moves the character without an event and expects that nobody notices. The timers do |

`tests/zones_test.lua` needs `C_Timer` in its strict globals.

## Found while building group 1

- **Decision 10, the number of new lines, is set back once for each new session.** `ns.drawLoot(true)` also comes when the second value comes or goes. As decided, a tracker that finds the prices of TradeSkillMaster while "2 new" waits would have made the number vanish. So `LootWindow.lua` remembers for which session it has done it. The two lines themselves would have come in either way.
- **Decision 10, a saved session in the window:** `ns.drawLoot` no longer draws what stands around it, because nothing there changes. An entry that loses its list at the door also loses `isCut` and `isUnlisted`, and the note below its lines would have gone.
- **"Tests that expect the old rule", second row:** with an error in `readLine` the place comes a second after a reload (decision 4), so that second is in no zone, and the test expects 1,399 instead of 1,400 seconds there.
- **Assumption 18 said more than decision 3:** "a dungeon that such a session already holds never splits it". As decided and built, that holds until the first dungeon after the update. From then on that one is the last, and another one of the old ones cuts. What is built stays, and the assumption and the spec are corrected.
- **While somebody reads the old loot after a door, Pause and Resume bring the new session in too,** not only Start: all three call `ns.drawLoot()`. That stays, because the player has clicked, and the spec names all three.

## Found while building group 2

- **`ns.whyNotSaved` takes a session without lines, and one with a damaged list.** A login draws the window in `openSaved`, before `reopenLines`, and a session of v0.0.14-alpha or older has no lines then. With neither coins nor items it would have raised an error there, and the login would have stopped. Such a session counts as one without a line until `reopenLines` has drawn it anew.
- **Decision 8, one question for word and click:** `isElsewhere` in each tracker says whether the paused session ends where the character is, for the drawing and for the click. Whether there is something to save is kept from the last drawing, so that button, note and tooltip never say different things. It cannot change in a pause.

## Found by the review

`reviewer` and `bughunter` checked the whole change on 2026-12-28 and found nothing serious.

- **Decision 6, XP at the door.** The bar was read there first. `ns.readXP` has two older limits, and this reading brought them into plays in which they did not happen before. Last reading 300 of 1,000, then 400 of 1,100 at the door, which is 100 XP without an event and the maximum of the new level: it counted 1,100 XP. Last reading 210 of 1,000, 250 of 1,000 at the door, and a level that ends at exactly 250 of 1,100: 1,000 XP were missing until the next gain. Now the bar is not read there. `ns.readXP` stays as it is.
- **Decision 9, the wrong dungeon in the chat.** Gold cut at one door and XP within three seconds at the next one: one line said that both began in the second dungeon. Now there are two lines.
- **Decision 7, a session with nothing counted** began anew without a word. Now the tracker gives the reason that Reset would show. The chat still says nothing.
- **Accepted:** a click on "Start" can go by an old name (decision 4).

## Risks / Trade-offs

- **Nobody has seen the place change at a door on this client** → two events, two later readings, and the owner's first look. If all of them were wrong, the session would go on as today, and nothing would be lost.
- **The ghost state is not known:** if a ghost is told the name of another dungeon, a corpse run could cut. Nothing speaks for it → look 5.2.
- **A new session at every dungeon makes more entries,** each of about 300 bytes, and moves lists out of the last 20 sooner → assumption 5.
- **Back to v0.0.17-alpha:** it leaves `dungeon` alone and never cuts. Nothing has to be undone.

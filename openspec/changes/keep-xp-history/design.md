## Context

`History.lua` is the window of the gold history, 446 lines, written for one list and one tracker. `XP.lua` throws its session away on Reset. The rules of saving, sorting and finding the best session are in `Earnings.lua`.

**Built on 2026-12-26,** commits 53de241 to 01537d6. "Today" in this file means the state before that, and so do the line numbers in our own files. Where the build turned out different, the text below was corrected afterwards.

**How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** This file does not repeat it. Client build 1.60.1 (71619). Nothing was run in game.

Sources, below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`: Docs = `Blizzard_APIDocumentationGenerated/`. GS = `Resources/GlobalStrings/enUS.lua` in `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`.

**Seen** = read in source, docs or client data. **Reported** = others say so. **Concluded** = worked out from the two. **Tried** = done in a throwaway copy of the repo with the tests of today.

## Goals / Non-Goals

**Goals:**
- The window exists once in the code. Each history says only what is different in it.
- The gold history looks and behaves exactly as before.
- Which sessions are compared, and which is the best, is tested without the game.

**Non-Goals:**
- One window that can switch between gold and XP.
- Changing what the XP tracker counts.

## Decisions

### What is compared

**1. Best looks only at sessions whose last level is the present one or up to 2 below, and that have at least 600 counted seconds.**
XP per hour is not fair across levels, and neither is percent of a level per hour. They fail in opposite directions:

| Levels | XP per hour | Levels per hour |
|---|---|---|
| 1-19 | about 9,800 | 112% |
| 20-29 | 12,700 | 38% |
| 30-39 | 16,700 | 25% |
| 40-49 | 23,700 | 21% |
| 50-59 | 33,600 | 19% |

Concluded from the XP that each level needs (seen, `xp.txt` of the client, [build 71619](https://wago.tools/api/casc/1391661?version=1.60.1.71619)) and the hours to 60 that [one source](https://wowforever.be/news/level-42-is-halfway-to-60-in-hours-played/) reports. With all sessions compared, the best one would always be of the highest character.
- **Why 2 levels:** the same file gives 185 XP for a kill at level 28 and 195 at 30, 285 at 48 and 295 at 50 (seen; that this means a monster of the own level is concluded). So within the range a kill differs by about 5% at 30 and 3 to 4% at 50. At level 10 it is 11%, at level 3 it is 20%. Meio Stats uses the same range.
- **Why the last level and not the first:** it is the only one that a session from before the update knows.
- **Why 10 minutes:** one hand-in of 3,900 XP in a session of 2 minutes is 117,000 XP per hour. In gold every session can be the best, however short, because one lucky drop is worth having there. Here the number should say how good a way of leveling is. **10 minutes do not rule out luck:** the same hand-in in exactly 10 minutes is 23,400, about twice what is usual in the 20s. XPLedger asks for 30 minutes before it speaks of a record. With that, most short evenings would never count.
*Rejected:* percent of a level per hour; one best for each character or each level (many numbers, and none of them answers "is this good?").

**2. The last level is the one at which the session last counted.**
Today `ns.readXP` takes over the level while the session is paused too. A session of level 20 that was paused until level 23 would be saved as level 23 and count as Best there. So from now on:
- `ns.readXP` sets `session.level` only while the session runs, also in the reading that reaches the highest level. XP and maximum are taken over while paused, as today.
- Resume in `XP.lua` sets `session.level` to the present level, right after its reading and before the clock runs.

Nothing else reads this field except the test for the highest level in `ns.readXP`, `level > session.level`, and that is only asked of a running session. No new field, and nothing for older sessions to miss.
**Resume alone is enough for the new level.** If a session is paused at level 20, resumed at 23 and reset at once, its last level is 23, because from Resume on it counted time there, although all its XP came at level 20. The entry says "Level 20-23", and at level 23 it is compared. `tests/xp_test.lua` expects this in "levels gained in a pause, resumed, no XP after it" and "resumed and paused again", and it stays.
*Rejected:* a field of its own for the last counted level. It would be missing in every older session, and v0.0.7-alpha would not keep it up to date.

**3. The present level is read at every drawing,** with `UnitLevel("player")`, in `XPHistory.lua`. While the window is visible it listens to `PLAYER_LEVEL_CHANGED` and draws anew with the list where it is: the row height stays the same, as after deleting.
That `UnitLevel` has the new level at this event is inferred: the game's player frame reads it there (`Blizzard_UnitFrame/Mainline/PlayerFrame.lua:119, 321`). Check 5.4 settles it, and the sheet has the way out.
**While the player drags the window,** `update` draws everything as always, but leaves out `holdCorner`, which would give the window new anchors in the middle of the drag. `ns.makeMovable` in `UI.lua` keeps `window.isBeingDragged` for this. The end of the drag sets the corner, also if the window closes in the middle of it. This holds for every drawing during a drag, not only for a new level, and for the gold history too. If the title or the best number gets wider, the window gets its new size at once. What the client does with a window that gets another size in the middle of a drag is not known.

### What is saved

**4. The entries.** `BaggregateDB.xpHistory` is a list like `BaggregateDB.history`, the last started first:

```
{ startedAt, zone, character, seconds, kills, quests, other, startLevel, level }
```

`zone` and `startLevel` are missing if they are not known. Plain values, about 200 bytes each. `UI.lua` creates the list where it creates `history`, behind its own `== nil` check. As with gold, a list or an entry that was changed by hand is not looked for.
*Rejected:* one list for both kinds. Every loop over it would have to ask for the kind, and v0.0.7-alpha would draw the XP entries as gold and raise an error.
*Rejected:* saving the total or the rate. Both follow from the entry.

**5. The session gets three more fields at Start:** `startedAt`, `zone` and `startLevel`, from `GetServerTime()`, `GetRealZoneText()` (empty counts as none) and the level of the first reading, as gold does with the first two. `isUsable` in `XP.lua` **must not** ask for them, or the update would throw the running session away.

**6. Rested XP is not saved.** Rested doubles the XP of a kill but not of a quest (reported), so a rested session with half kills and half quests is about 50% faster (concluded). To tell the player, the addon would have to know the bonus. It cannot be read from the kill message with certainty: reported is a rested kill that read "you gain 252 experience" without a word about a bonus, while the rested XP fell by 252 ([ForeverDungeonXP](https://github.com/ljukas/forever-addons/pull/44)). The other way is to add up what the rested XP loses, but they also grow in an inn, and check 7.1 of `track-xp`, which looks at this, is still open. A wrong number would be worse than none.

### The code

**7. The window moves into a file of its own, `HistoryWindow.lua`, and each history hands it a description.**

```
ns.createHistory(kind)  -->  { window, update(keepsPlace), toggle(tracker), close(), showSaved(entry) }
```

The function builds one window with everything that belongs to it: `bestRate`, `widths`, `heights` and the row pointed at are locals of that call, so two windows cannot get at each other's. What `kind` holds:

| Field | Gold (`History.lua`) | XP (`XPHistory.lua`) |
|---|---|---|
| `name`: of the window. `question`, `questionText`: name and text of its question | `BaggregateHistory`, `BAGGREGATE_DELETE_SESSION`, as today | `BaggregateXPHistory`, `BAGGREGATE_DELETE_XP_SESSION`, sheet |
| `nothingSaved`: the sentence without a session | as today | sheet |
| `columns`: list of `{ name, textOf(entry) }`, what the facts have between length and character | empty | the levels |
| `marksIncomplete`: whether an incomplete entry gets sign and word | yes | left out, so neither is created |
| `getEntries()`: its saved list | `BaggregateDB.history` | `BaggregateDB.xpHistory` |
| `setButton(isOpen)`: draws the button of its tracker | `ns.setHistoryButton` | `ns.setXPHistoryButton` |
| `startDrawing(entries, ruler)`: comes first at every drawing. Returns title, best entry and best rate | Measures the column of the smaller coins with `ruler`. "Best Gold per Hour", `ns.getBest` | Reads the present level. The title with the levels, `ns.getBestXP` |
| `sayNothingCompared()`: returns the two lines for when there is no best entry although something is saved | left out, it cannot happen | sheet, "Nothing to compare" |
| `isCompared(entry)` | always | decision 1 |
| `getRate(entry)`. `formatRate(rate)`: the rate as one text, for the number and the question | `ns.getRate`, `GetMoneyString` | `ns.getXPRate`, `BreakUpLargeNumbers` |
| `createAmount(row)`, `getAmountWidth(rate, ruler)`, `drawAmount(row, rate, middle)`: the amount in a row | two coin columns | one text |
| `needsTooltip(entry)`: whether its row has a tooltip | only if incomplete | always |
| `writeTooltip(entry)`: what it says | "Incomplete: some loot was not counted.", as today with `GameTooltip_SetTitle` | the amounts with `ns.addAmount`, the reasons with `ns.addNotes` |

`ruler` is a text that never shows anything. Amounts are measured with it, because there may be no row yet. `middle` is how far the middle of the amount is below the top of the row.

Everything else is in the shared file: frame, X, Escape, dragging, light, number, thin lines, list, scroll bar, both sentences, `pointAt`, `leave`, the red X, strip, flash, bar, `dayOf`, `zoneOf`, `measure`, `layOut`, `update`, opening, closing, sounds, the options of the question, and a new Text Size. The title counts for the width in both (sheet, "Layout"): for gold it is never the widest part. That came with group 3. In group 1 the title was not measured yet. Nothing is written twice, and the shared file knows neither coins nor levels.
- **The names of the fields that `tests/history_test.lua` reads stay:** `zone`, `largerCoin`, `smallerCoin`, `facts` with `day`, `length`, `character`, `sign` and `word`, `bar`, `flash`, `strip`, `delete`, `entry`.
- **Colorblind mode** is registered by `History.lua` alone, with its window as the owner. The sheet says that it changes nothing in the XP history.
- Order in the TOC: `Tracker.lua`, `HistoryWindow.lua`, `History.lua`, `XP.lua`, `XPHistory.lua`, `Options.lua`. The gold window is created first, which the tests go by.

*Rejected:* one file with both histories in it and an `if` at each of the twelve places. Every change to one would put the other at risk.
*Rejected:* the shared part in `UI.lua`. It has room for 3 more locals and is 2,048 lines long.

**8. "No best" and "nothing saved" are two things.** `History.lua:363-374` takes them for one. In the shared `update`:

| | Something is compared | Saved, nothing compared | Nothing saved |
|---|---|---|---|
| Light, facts of the best | yes | no | no |
| Number | the rate | `ns.NO_VALUE` | `ns.NO_VALUE` |
| The two lines | no | yes | no |
| Sentence in the middle of the list | no | no | yes |
| Room for what is left out goes by | number of entries | number of entries | the sentence |

`drawRow` asks whether the entry is compared before it divides by the best rate. If not, it hides the bar, whose other two textures are its children, and puts the lines 7 lower. Both are set for every row each time, because rows are reused. A compared entry has a rate of at least 1, because Reset saves nothing below, so the best rate is never 0.

**9. `Earnings.lua` holds the rules.** No WoW API, the level is passed in.

| Function | Does |
|---|---|
| `ns.startXPSession(now, level, xp, xpMax, startedAt, zone)` | As before, and keeps the last two and `startLevel` |
| `ns.getXPRate(xp, seconds)` | Returns the rounded rate and the exact one, or nil in the first minute. It is the body of today's `ns.getXPPerHour(session, now)`, which calls it from now on. So there is one formula |
| `ns.toXPEntry(session, now, finishedAt, character)` | Gives XP that waits to Other (`ns.settleXP` without a time), then returns the entry, or nil and `"tooShort"`, `"nothing"` or `"tooLittle"`, as `ns.toEntry` does |
| `ns.compareXP(entry, level)` | Returns whether its last level is near, and whether it is long enough. Compared is what is both. The tooltip needs them apart |
| `ns.getLowestNear(level)` | The level 2 below, at least 1. For the title and the sentence |
| `ns.getBestXP(history, level)` | The compared entry with the highest rounded rate, among equals the first, and that rate. Nil if none is compared |

`ns.getBest(history)` keeps its name and result. It and `ns.getBestXP` share one local loop. `ns.addEntry` and `ns.removeEntry` serve both lists as they are.

**10. The XP tracker follows the gold tracker.**
- **Reset:** `ns.toXPEntry` with `GetServerTime()` and `UnitName("player")`, add the entry, and only then clear the session, so that an error cannot lose it. Then the note, the sound, drawing, and last `ns.showSavedXP(entry)`.
- **The note** is a local `afterReset`, in no saved table. Without a session `drawAmounts` writes it, whatever the level: today that line is always empty at the highest level. Start clears it. At level 60 there is no Start, so there it goes with `/reload` or logout. `writeDetails` writes it right below its first line, for "No session" and for "Max Level".
- **Texts:** both trackers now say the same at Reset. So the two lines move into `ns.createSessionWindow`, which loses its last two parameters. The three notes that are equal go into `UI.lua` beside `ns.LEFT_OUT`, as fields of one table of `ns`, and each tracker keeps only its own `tooLittle`. The gap of 16 before History goes into `ns.sizes`.
- **History button:** `ns.createSwitch(window, HISTORY)`. It and all four notes join what `layOut` measures.
- **Switching off:** `stop` in `XP.lua` calls `ns.closeXPHistory()`, as `stop` in `Tracker.lua` calls `ns.closeHistory()`. Neither knows the other.

**11. The place.** `ns.toggleHistory(tracker)` and `ns.toggleXPHistory(tracker)` put the tracker into the field `tracker` of their window. `ns.resetPlaces` (`UI.lua:1584-1587`) places every window without `state` beside the gold tracker today. From now on it takes `window.tracker` if that is shown, and otherwise none, as today with a closed gold tracker. A window that is open has been opened by its button, so the field is there. The order is gold tracker, XP tracker, gold history, XP history, because the windows register in the order of the files. `ns.placeWindow` itself does not change.

**12. The questions.** Each history has its own entry in `StaticPopupDialogs` and closes only that one. The game shows two boxes with different names at once (seen, `Blizzard_StaticPopup/StaticPopup.lua:309, 156-168`). Escape closes both boxes and leaves the windows open (seen, `:846-861`), the next Escape closes both histories (seen, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1106`).

**13. A window of its own, no tabs.** The owner asked for a design like that of gold. Tabs would work (`PanelTabButtonTemplate`, `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:932`), but choosing one sets a small font of the game (`.lua:629-634` in the same folder), so our Text Size would be lost, and tabs hang below the frame, which `ns.placeWindow` would have to know. Per Hour had to fix a window that changed its size with the tab (reported, 2.0.1).

**14. Texts of the levels.** `UNIT_LEVEL_TEMPLATE` "Level %d" (GS:23950) and `MEETINGSTONE_LEVEL` "Level %d-%d" (GS:14261). In German the second is "Stufe %1$d-%2$d". The client's `format` takes such numbers: `FormatShortDate`, which the gold history calls, uses "%2$d/%1$02d/%3$02d" (GS:19215, `Blizzard_SharedXML/TimeUtil.lua:485-490`). LuaJIT does not, so the tests use the English text.

## What other addons do

Seen in their code or changelog. The comments on CurseForge could not be read, so what players complain about is known from changelogs and issues only.

| Addon | Compares | Keeps |
|---|---|---|
| [Per Hour](https://github.com/eavidaze/wow-addon-per-hour) (Forever) | Two sessions that the player picks, no best one. A button to save and one to throw away | 100 for each character |
| [Meio Stats](https://github.com/MeioNeiz/MeioStats) (Forever) | Bars against the best in view. Zones only at the own level and 2 below | 30 |
| [XPLedger](https://github.com/enylrad/XPLedger) (Forever too) | "+x% vs last session", a record only after 30 minutes | 30 |
| [XP Meter](https://github.com/eekanti/XPMeter) (Forever) | Nothing, the last five in the chat | 20 |

None of them solves the comparison across levels in a list of sessions. What went wrong for them, and what holds here:
- XP counted twice or lost at a new level ([LevelTimer](https://github.com/Noobygames/level-time/pull/14)), after a loading screen, or `/reload` started a new session: covered by `ns.readXP` and `ns.reopenSession` since `track-xp`.
- XP disappeared from old sessions once the character was at the highest level (Per Hour 2.3.1): the tooltip goes by the entry, never by the present level. Only the comparison asks for that.
- A second character with the same first name took over the history (XPLedger 0.1.1): one list for all, nothing hangs on the name.
- Nobody complains about saved data that grows.

## Names of characters

`Tracker.lua:333` saves the first value of `UnitName("player")`, and `XP.lua` will do the same. Assumption 3 of `keep-session-history` gives two realms as the reason why two characters can look alike. That does not fit this client, but what is right is not settled:
- Seen: a character has a main and a secondary name, and only both together are unique (GS:3701).
- Seen: one function of the game takes the second value of `UnitName` for the secondary name (`Blizzard_FrameXMLUtil/NameUtil.lua:5`). Another expects both names in the first value, with a space between them (`:44-54`). The docs call the second value the server (Docs`UnitDocumentation.lua:2502`).

So in both histories two characters with the same first name look alike, or their names are longer than we think. Task 4.6 notes it in `openspec/open-points.md`, and check 5.3 asks the client. Nothing is changed here.

## Old data

- **v0.0.7-alpha to this version:** nothing is converted. The gold session, the gold history, settings and places are not touched. A running XP session goes on, and at Reset it gets the day of the Reset and `UNKNOWN`, because `startedAt`, `zone` and `startLevel` are missing. Its `level` is the last reading of the old version.
- **Back to v0.0.7-alpha:** it ignores `xpHistory` and the three new fields and leaves both in the file (seen: it creates only what is missing, and saves the session table it was given). Reset throws the XP session away there, as before.
- **Forward again:** all entries are there. A session that was started with this version keeps its day, zone and first level. One that was started in between counts as from before the update. If the character gained levels during a pause in v0.0.7-alpha, the entry names the later level.

## What meets

| What meets | What holds |
|---|---|
| Reset, and XP that no message has named yet | It goes to Other before the entry is made |
| Reset, and XP that the game's bar does not have yet | Not counted, as with Pause |
| Reset with the XP history open | The entry appears and lights up, compared or not. If it is the new best one, all bars follow |
| A new level while a new entry lights up | The light ends, everything is drawn anew |
| A new level while the player points at a row | Strip, X and tooltip go. They come back when the game finds the mouse on a row again |
| A new level while the question is open | It stays and means the same session |
| A new level while the player drags the window | Everything is drawn anew at once, the corner only when the drag ends, see decision 3 |
| Resume at a higher level, and Reset at once | The last level is the new one, see decision 2 |
| A new level and the Reset of the same session | The entry has the new level if the reading came first, and the next drawing goes by the new level |
| Only sessions that are not compared, fewer than five | The two lines on top, the list, and below it what is left out |
| The last compared entry is deleted | The two lines. With the last entry of all: the sentence of the empty list |
| Both histories open, gold is switched off | Only the gold history closes |
| XP switched off while its history asks | Question and history close, nothing is deleted |
| Reset Position with the XP history open and its tracker closed | As gold today: from the left edge, past our other windows |
| Highest level | Reset saves, the note stands below "Max Level", History opens |

## Tests

- **Group 1 changes no test.** `git diff --stat tests` is empty, and all checks pass. That is the proof that the move changes nothing.
- **Tried** before the build, with a second window on the list for Escape, a second History button in the XP tracker, the three new fields, the list `xpHistory`, decision 2 and the new lines at Reset: `tests/history_test.lua`, `tests/panel_test.lua`, `tests/button_test.lua`, `tests/highlight_test.lua` and `tests/toc_test.lua` pass as they are. The build changed no expectation in them either. **Only these expectations changed** (`git diff d5f6f6b..01537d6 -- tests`):

| Test | What changes |
|---|---|
| `tests/earnings_test.lua` | "highest level reached while paused, level": 59 instead of 60 |
| `tests/tracker_test.lua` | "saved for the whole account" and "windows that Escape closes" name one more. "windows that listen to Baggregate.TextSize": 5 instead of 4 |
| `tests/options_test.lua` | "the account": `xpHistory` is new, an empty list. "saved at the highest level": the level stays, so the line that sets it to 60 goes |
| `tests/xp_test.lua` | The text at Reset (`EXPLANATION`, near line 2243). "the session" of a switched off tracker has three more fields. "after the update": `xpHistory` is new. "windows that Escape closes" names one more. "width with a wide note": the longest of all five notes counts, "Not saved: nothing was counted.", because the four after Reset are measured too. The widths with a long word on Start or Reset: 16 and the History button more |

  Beside these, `tests/xp_test.lua` gets the note after every Reset, also in the tooltip of the small form ("highest level without a session"). `tests/options_test.lua` gets the new wording of the sheet, and with it both notes of the gold tracker beside the XP tracker that is off. No size of the XP window changes at 100% or 200% with the letters of that test.
- **`tests/xp_history_test.lua`** is new, loads every file of the TOC but `Bags.lua`, and covers what `kind` changes and what the player sees. What the shared window does is in `tests/history_test.lua` already: there one case each is enough.
- **`tests/own_frames.lua`** gets the second question and both texts of the levels. The mouse on the rows and the breaking of lines, which only `tests/history_test.lua` has today, move there (`addRowMouse`, `addLetters`). The title of a window becomes a text with a font (`GetTitleText` and `SetTitle` in `addFonts`), so that it can be read and measured. No expected value of `tests/history_test.lua` changes, and two cases that look at the title are new there.

## Where this departs from the project skills

| Rule | Here |
|---|---|
| Only `XP.lua` reads XP, level and rested XP | `XPHistory.lua` reads the level too |
| The list of files that create anything visible | `HistoryWindow.lua` and `XPHistory.lua` join it |
| Every window follows colorblind mode | Not the XP history: it has no coins, and only a best session has a full bar |

## Functions of the game that are new here

| What | Source |
|---|---|
| `UNIT_LEVEL_TEMPLATE`, `MEETINGSTONE_LEVEL` | GS:23950, 14261, read in all languages. No window of the game uses the second, so check 5.3 looks whether it is there |

Everything else is in `forever-api.md` already: `UnitLevel`, `PLAYER_LEVEL_CHANGED`, `UnitName`, `GetServerTime`, `GetRealZoneText`, `BreakUpLargeNumbers`, the scroll list and the questions.

## Risks / Trade-offs

- [Moving 446 lines changes the gold history] → A group of its own, in which no test changes.
- [One lucky hand-in is Best for a while] → Accepted, assumption 6. The player can delete it.
- [Best can get smaller at a new level] → Accepted, assumption 4.
- [Whether XP per hour within 2 levels is as even as XP per kill is concluded, not measured] → One number in `Earnings.lua`.
- [`UnitLevel` still has the old level at the event] → Check 5.4. The way out is in the sheet.
- [Opening measures every entry, which can stutter with thousands] → As gold: measure with `debugprofilestop()` first.
- [The game crashes after a Reset] → As gold: the entry was not written yet, but neither was the cleared session.
- [Four windows and the bag panel do not fit on a small screen] → Accepted, assumption 12.

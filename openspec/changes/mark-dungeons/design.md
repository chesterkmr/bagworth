## Context

Both trackers save the zone in which Start was pressed, one text (`startOrPause`, `Tracker.lua:297` and `XP.lua:390`), and the window of both histories shows it (`zoneOf`, `HistoryWindow.lua:33`). Nobody notes where the time of a session was spent.

**How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** This file does not repeat it. "KX" is the `design.md` of `keep-xp-history`, which is built. The names of functions, fields and tests here are those of its code (commit 01537d6). Client build 1.60.1 (71619). Nothing was run in game.

Sources, below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`: Docs = `Blizzard_APIDocumentationGenerated/`. GS = `Resources/GlobalStrings/enUS.lua` in `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`.

**Seen** = read in source, docs or client data. **Reported** = others say so. **Concluded** = worked out from the two. **Tried** = done in a throwaway copy of the repo with the tests of today.

**One word for two things:** in this code "place" already means where a window stands (`ns.placeWindow`, `panelPlace`), and the saved field for the name is `zone`. So the code says **zone** for what the sheet calls a place: an open zone, a dungeon, a raid or a battleground.

## Goals / Non-Goals

**Goals:**
- One clock. The times of the zones and the length of a session cannot disagree.
- How time is shared out, which zone names the session and which ones are listed is tested without the game.
- An old session, an old entry and a value that cannot be read never raise an error and never lose anything.

**Non-Goals:**
- Recognising runs or copies of a dungeon.
- Knowing which zone a dungeon lies in.

## What is known

| Fact | |
|---|---|
| `GetInstanceInfo()` returns name and kind first (Docs `InstanceDocumentation.lua:103`). Neither it nor `GetRealZoneText()` (Docs `ZoneScriptDocumentation.lua:28`) is marked as returning hidden values | seen |
| Inside: "Stormwind Stockade", "party". Outside the kind is "none". Right again after `/reload` inside ([ryna_agent](https://github.com/MaddisonM79/ryna_agent), `docs/forever-client-api.md:505-510, 597-604`) | reported |
| A reading in a fight inside, or in a battleground | nobody has recorded one |
| Kinds in the client's table [Map](https://wago.tools/db2/Map?build=1.60.1.71619): `party` the dungeons, nine new ones too. `raid` the raids, The Barrow Deeps and Hyjal Summit. `pvp` Alterac Valley, Warsong Gulch, Arathi Basin and others. Deeprun Tram and Zephras Isle count as open world. No arenas, scenarios or delves | seen |
| One "party" dungeon, Krol'dok Stronghold, is for 10 players, so the size of the group says nothing | reported, [OmnyForever](https://github.com/Omnyseus/OmnyForever) |
| The client has two names for some dungeons: "Deadmines" and "The Deadmines", "Stormwind Stockade" and "The Stockade" (tables Map and [AreaTable](https://wago.tools/db2/AreaTable?build=1.60.1.71619)). In German 8 of 36 differ | seen |
| So the zone text can differ from the name of the dungeon, and inside the Deadmines it could even say "Westfall" | concluded |
| The Scarlet Monastery is one map with one area, so no name tells the wing | concluded |
| Four addons for Forever read the zone at `PLAYER_ENTERING_WORLD`, three of them also at `ZONE_CHANGED_NEW_AREA` (OmnyForever, [XPLedger](https://github.com/enylrad/XPLedger), [Meio Stats](https://github.com/MeioNeiz/MeioStats), [ForeverDungeonXP](https://github.com/ljukas/forever-addons)) | seen |
| No link from a dungeon to the zone around it: no map of a dungeon in UiMap, no encounter journal, no parent of its area | seen |
| Blackrock Depths, Blackrock Spire and The Temple of Atal'Hakkar are also areas outside | seen |

**What went wrong for others,** and what holds here:
- OmnyForever's GoldDigger named sessions after the place of Start and gave that up, because "a Zul'Farrak evening often starts in Tanaris" (seen in its changelog). Hence decision 6.
- It also split one raid into several places, because the map number was missing at times (seen). Here name and kind decide, never a number.
- XPLedger joined two runs into one (seen), and Ryna split one visit into 13 runs (reported). Adding up time per zone knows no runs: dying, coming back and a reset only move seconds (concluded).
- Per Hour asks the map first, so in a dungeon it may write "Kalimdor" (concluded). Here the instance is asked first.
- No addon found shows zone and dungeon together. Meio Stats writes a dim word "dungeon" behind the name.

## Decisions

### Where the time goes

**1. `Zones.lua` is the only file that asks the game where the player is.**
It has one function, `ns.getZone()`, which returns the name and the kind of where the character is now:

| `GetInstanceInfo()` says | Returned |
|---|---|
| `party`, `raid` or `pvp`, with a name | that name, and that kind |
| Anything else, or a name or kind that is empty or hidden | the text of `GetRealZoneText()`, no kind |
| The same, and that text is empty or hidden too | nothing |

**It asks `issecretvalue` about each value before anything else touches it,** also before the comparison with "". The project rule says to add no such guards where the docs mark nothing. Here nobody has recorded a reading in a fight, and an error in an event would stop the counting. The file draws nothing, keeps nothing and listens to nothing. It stands after `Earnings.lua` in the TOC.
*Rejected:* a function in `UI.lua`. It would cost no local, but that file is about windows, and the pattern of this repo is one file per thing that is read (`Bags.lua`, `XP.lua`).
*Rejected:* that this file also listens to the events and tells both trackers. At a login the tracker must first take over its saved session, and the order in which frames get an event is not promised.

**2. When it is asked.** Each tracker does it for its own session, and only while that session runs:

| Moment | What the tracker does |
|---|---|
| Start | The session begins in the present zone |
| Resume | Asks, right after the clock runs |
| `PLAYER_LEAVING_WORLD` | From now on in no zone. This is the loading screen, which the sheet counts under "Other places" |
| `PLAYER_ENTERING_WORLD` | Asks, **after** `openSaved`. After a login the session is paused, so nothing happens |
| `ZONE_CHANGED_NEW_AREA` | Asks |

Between two of these moments the last answer holds. `PLAYER_ENTERING_WORLD` is registered already and stays so. The other two go into the `listen` of both files, `isRunning`. They have nothing to do with the window, so a closed one changes nothing.
**Both handlers end in an `else` for everything not named before it:** the loot messages in `Tracker.lua`, the readings of the XP bar in `XP.lua`. The new events have to be named above it.
If the client still has the old zone at the first event and the second one brings the new one, the old one gets less than a second more. If a zone is unknown, its time belongs to none until the next moment. If `PLAYER_LEAVING_WORLD` does not come, the zone that was left gets the loading screen.
Pause, the switch of a tracker, logout and an XP session that stops at the highest level need nothing of their own: they all stop the clock, see decision 3.
*Rejected:* asking every second. The ticker runs only while a window is visible.

**3. The zones hang on the clock of the session, they have none of their own.**
Today `activeSeconds` is counted up to `runningSince`, and `ns.pauseSession` and `ns.closeSession` move both. From now on one local function in `Earnings.lua` is the only place that moves them. It gives the seconds that go into `activeSeconds` to the present zone too. Pause, logout, Reset and every change of zone go through it. So:
- A pause, a login or a reload cannot add anything to a zone. The only rule for zones in `ns.reopenSession` is the one about older versions, see decision 7.
- What no zone has is the length of the session less the times of all zones. It is always worked out, never kept.
- `activeSeconds` is worked out exactly as today, so no expected length or rate changes.

| Function | Does |
|---|---|
| `ns.startSession(now, startedAt, zone, kind)`, `ns.startXPSession(now, level, xp, xpMax, startedAt, zone, kind)` | As before, and enter that zone. So Start can end its call with `ns.getZone()` |
| `ns.enterZone(session, now, name, kind)` | Books the time up to now, then makes this the present zone. Without a name: none. The same name and kind is the same zone. Does nothing for a session without `zones` |
| `ns.toEntry`, `ns.toXPEntry` | Book the time first, then see decisions 5 and 6 |

*Rejected:* a time stamp for each visit. It would be a second clock with rules of its own for pause, logout and reload.

**4. What the session keeps.** Three more fields, the same in both kinds:

```
zones         { { name, kind, seconds }, ... }   the one entered first comes first. kind is missing for an open zone
inZone        the number of the present one, missing for none
zonedSeconds  activeSeconds at the last time that zones was brought up to date
```

`inZone` is a number and not the table itself, because the saved file would make two tables of it.
**`zone` stays as it is:** the name where Start was pressed. An older version shows it, and decision 7 needs it.
**Size:** 70 to 90 bytes for each zone. Twenty zones flown through are less than 2 KB. The list grows with new zones, never with hours, and the game has about a hundred (estimated). So there is no limit and nothing to clear away. At Reset it is gone.

### What is saved

**5. An entry gets one more field:** `zones`, one to three of `{ name, kind, seconds }`, the longest first. `zone` stays and holds the name of the first of them, so that every version shows it. Without any name both are missing, and the history says `UNKNOWN` as today.
**The seconds elsewhere are not a field.** They are `seconds` of the entry less those of its zones, as KX keeps neither total nor rate, because both follow from the entry. So the tooltip cannot contradict the length. Full minutes are rounded down one by one, and so their sum is never above the length either.
An entry of about 200 bytes grows to about 300, with three long names to 490. Ten sessions every day for a year are then about 1 MB for each history, still without need of a limit.
**`isUsable` in both files must not ask for the new fields,** or an update would throw a running session away.
*Rejected:* leaving `zones` out for a single open zone, which looks the same today. It would save 70 bytes, and nobody could later tell such a session from an old one.
*Rejected:* keeping all zones in the entry. The sheet names three.

**6. Which zone names the session, and which are listed.**
Sort by seconds, equal ones in the order of the first visit. The first is the name, always. The second and third are listed if they have at least 60 seconds. `table.sort` can swap equal ones, so insert each at its place, as `ns.addEntry` does.
*Rejected:* the zone in which most gold or XP was earned. A quest handed in pays outside the dungeon (reported: six quests of the Deadmines pay 18,450 XP), so the session could be named after a town.
*Rejected:* "The Barrens (Wailing Caverns)", the owner's example. The client does not say which zone is around a dungeon. The last zone outside is wrong after a summon or a login inside, and a table of our own needs about 30 rows, care with every new dungeon, and has no answer for Blackrock Mountain. By widths calculated with a stand-in font, 12 of 28 pairs would be too wide in English and 13 to 19 in other languages, and the name that is looked for would stand last. The mockup shows both side by side.

**7. Old sessions and older versions.**
A session without `zones` is an old one: `ns.enterZone` leaves it alone, and its entry gets `zone` as today and no `zones`.
**`ns.reopenSession` drops `zones`, `inZone` and `zonedSeconds` if `zones` is no table or `zonedSeconds` is not equal to `activeSeconds`.** Every version saves `activeSeconds`, but only this one brings `zonedSeconds` along. So they differ exactly if an older version has counted time in between, and then the list would name the wrong zone. Both are the same number in the same file, so they are compared exactly.
- **v0.0.7-alpha to this version:** a running or paused session goes on as an old one. Old entries are not touched.
- **Back to v0.0.7-alpha:** it shows `zone` of each gold entry, which is the right name. It leaves all new fields in the file (seen: it saves the tables it was given).
- **Forward again:** entries have their signs. A session that did not count in between keeps its list. One that counted is an old one, one that was started there too.
- **A version with `keep-xp-history` but without this change** counts as an older version.

### What is shown

**8. The name of a zone is one part, drawn by `HistoryWindow.lua` for the rows and for the top.**
Sheet, "The name of a place". One local function creates the three pieces (sign, text, second sign), one tells the width of the whole for an entry, and one draws it from a given left end. The top calls the last with the middle less half the width.
- **At the top** the place of the name is set in `layOut` today, `bestZone` at its middle, and its text later in `update`. The left end now depends on the best entry. So `update` draws the whole part, and `layOut` only keeps where its middle is. Without a best entry the text is empty and both signs are hidden, also while `upperNote` stands in the same place.
- **Both signs are set or hidden at every drawing,** because rows are reused.
- **They are textures of the row itself, or of `window.content` at the top,** not of a frame of their own. The facts are a child frame and so lie above them, as the sheet wants where the rim reaches into the facts line. That also leaves the text where the tests look for it: `row.zone` stays the text, and the zone at the top stays a text of the content.
- Atlas and word for each kind stand in one local table. A kind that is not in it has no sign.
- `measure(entries, title, upperText, lowerText)` takes the width of the whole part where it takes that of `zoneOf(entry)` today, in the loop over all entries. The best entry is one of them, so the top needs no line of its own. The title counts for the width as before.
- `ns.scale` for 18 and 3. No tint, and never `SetAtlas` with the size of the art, which does not grow.
- The question before deleting needs no change: `askToDelete` takes `zoneOf(entry)`, the name alone. So `zoneOf` stays as it is.

**9. The lines of the places are written by `HistoryWindow.lua` for both tooltips.**
KX lets each history describe the tooltip of a row in two fields of `kind`: `needsTooltip(entry)` and `writeTooltip(entry)`. From now on the shared file writes block 1 of the sheet and then lets the history write what is its own, with a blank line between two blocks and none before the first.
- **`needsTooltip(entry)` stays as it is** and now means whether the history has anything of its own for this entry: XP always, gold only for an incomplete one. The `OnEnter` of a row shows a tooltip if there is block 1 or `needsTooltip` is true, and calls `writeTooltip` only for the second. With neither, no tooltip.
- **`writeTooltip(entry, isBelowPlaces)`** gets a second value: whether block 1 stands above. Then the history itself begins with the blank line. XP calls `GameTooltip_AddBlankLineToTooltip` before its first amount.
- **A gold row that is only incomplete is written as today,** with `GameTooltip_SetTitle`, so that its test stays. With places above it uses `ns.addNotes`, which begins with the blank line.
- `ns.addAmount` for each line of block 1, `ns.formatMinutes` with full minutes. It says "< 1 minute" below one. That function stands in `XP.lua`, which loads after `HistoryWindow.lua`, so call it only while drawing the tooltip.
- The comment on `kind` in `HistoryWindow.lua` says what the two fields mean now.

## What meets

| What meets | What holds |
|---|---|
| Two zones have the same time | The one entered first names the session |
| Named after an open zone, with a dungeon and a raid in the list | The sign of the longer one after the plus |
| Named after a dungeon, with an open zone or another dungeon in the list | One sign, no plus. The tooltip names them |
| Open zone and dungeon of the same name | Two zones: "Blackrock Depths +" and the sign |
| The only dungeon is the fourth longest | No plus. Its time is in "Other places" |
| A dungeon name in a session from before the update | No sign |
| Incomplete and named after a dungeon | Both marks in the row, and places above the reason in the tooltip |
| Not compared and named after a dungeon | No bar, sign and name 7 lower with their line, places above the amounts, the reason last |
| Reset while the session runs | The time up to that moment goes to the present zone first |
| The game's language is changed during a session | One zone can be there under two names. Accepted, as saved names stay in their language today |
| Both trackers run | Each asks and notes for itself |

## Tests

**Tried** on 2026-12-26, decisions 1 to 9 for both trackers and both histories, on main with KX built (commit 01537d6): `luacheck` wants only the new names of the game, and with these changes no expectation of any test is wrong:

| Test | What changes |
|---|---|
| `tests/own_frames.lua` | `GetInstanceInfo`, the words of the three kinds, `PARENS_TEMPLATE` and `CreateAtlasMarkup`. `newHistoryGlobals` is the place for them: every test that loads `HistoryWindow.lua` calls it |
| `tests/history_test.lua`, `tests/xp_history_test.lua` | Their games need `issecretvalue`, which `tests/tracker_test.lua`, `tests/xp_test.lua` and `tests/options_test.lua` have. **No expected value changes,** because entries without `zones` look as before |
| `tests/tracker_test.lua`, `tests/xp_test.lua` | "the session" of a switched off tracker has the three new fields. Nothing else |
| `tests/earnings_test.lua` | "saving a running XP session" has `zones` too. `standIns.listFields` writes a table as its address, so the list needs a check of its own. In "an XP session from before the history" the test takes away three fields, as v0.0.7-alpha did not know them. Now it has to take away the three new ones as well, and then its expected value stays |

In the try an entry with places had the right blocks and blank lines in both tooltips, also a gold one that is incomplete.

Before KX was built, the gold side was tried with 20,000 random sessions with pauses, logouts, reloads and loading screens, saved with 14 digits as in a file: each zone was off by less than a millionth of a second, no list was dropped without a reason, and the zones were never more than the length, apart from the last digits of a number.

Two cases keep their expected values, but not what they say: "zone and day are those of Start" in `tests/tracker_test.lua` and "zone, time and first level are those of Start" in `tests/xp_test.lua`. In both the zone of Start is also the longest one, so their names have to say that. The new cases of task 2.3 have another zone with more time.

**Not tried:** how the signs look, the places at 110% and 200%, and the longest names.

## Where this departs from the project skills

| Rule | Here |
|---|---|
| No guards against hidden values except for chat text | `Zones.lua` asks about both answers, see decision 1 |
| Never color alone | The signs of dungeon and raid differ only by color, as the game's do. The name and the word in the tooltip tell them apart |

## Functions of the game that are new here

| What | Source |
|---|---|
| `GetInstanceInfo` | Docs `InstanceDocumentation.lua:103` |
| `ZONE_CHANGED_NEW_AREA`, `PLAYER_LEAVING_WORLD` | Docs `MapDocumentation.lua:663`, `SystemDocumentation.lua:145`, no payload |
| Atlases `questlog-questtypeicon-dungeon`, `-raid`, `-pvp`, 18 by 18, sharp up to 36 | `Blizzard_FrameXMLBase/Constants.lua:525, 531, 528`; `Resources/AtlasInfo.lua:20413, 20424, 20421` and `20447, 20460, 20457` |
| `CreateAtlasMarkup(atlas, width, height, offsetX, offsetY)` | `Blizzard_SharedXMLBase/TextureUtil.lua:289`, used like this in `Blizzard_FrameXMLUtil/Mainline/QuestUtils.lua:505` |
| `MAP_LEGEND_DUNGEON`, `MAP_LEGEND_RAID`, `BATTLEGROUND`, `PARENS_TEMPLATE` | GS:14175, 14196, 1570, 16002. Read in ten languages, each has all four, and in Chinese the brackets are the wide ones |

Everything else is in `forever-api.md` already.

## Risks / Trade-offs

- [The answer inside, as a ghost or after leaving is not what others report] → Task 1.1 asks the client with one line in the chat, before or during the build. If only the first event has the old answer, nothing changes, see decision 2. If the second event does not come or is wrong too, `Zones.lua` gets a second look one second after a loading screen (sheet, "To look at in the game"). If the kind is wrong, decision 1 has to be written anew before a release.
- [A battleground hides name or kind, or a fight does] → It counts as an open zone, assumption 17. Check 5.4.
- [The name of the dungeon comes in another language or form than the map shows] → Accepted, assumption 16.
- [Someone goes back to an older version, counts there exactly 0 seconds, and comes back] → The list is still right then.
- [The signs are not clear at 200%, or sit too high in the tooltip] → Check 5.5. The way out is in the sheet.
- [Moving the clock at each change of zone adds rounding errors] → Tried, see "Tests".

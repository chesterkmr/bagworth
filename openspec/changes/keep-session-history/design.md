## Context

`track-earnings` keeps one session per character and clears it on Reset. `BaggregateDB` is the account-wide saved table from `show-bag-value`. Source names (UI, CF, Docs, Dump) are the same as in that change's design.md. Client build 1.60.1 (71542). Nothing here was run in game.

## Goals / Non-Goals

**Goals:**
- The rule for what is saved is tested outside the game.
- A list of hundreds of entries costs no more than a short one.

**Non-Goals:**
- Statistics, sorting and filtering.
- Storing single items. An entry is one line.

## Layout

```
 Tracker window                  History window
 +----------------------------+  +------------------------------------------+
 | Tracker                [x] |  | History                              [x] |
 | ...                        |  |                                          |
 | [ Pause ]        [ Reset ] |  | Stranglethorn Vale      2g 68s 94c / h ^ |
 |                            |  | 12/21/2026  Name  00:34:12  [ Delete ] # |
 | [History]                  |  | ---------------------------------------- |
 +----------------------------+  | Westfall                   98s 10c / h # |
                                 | 12/20/2026  Name  01:12:05  [ Delete ] | |
 Nothing saved                   | Incomplete: some loot was not counted. | |
 +----------------------------+  | ---------------------------------------- |
 | History                [x] |  | Duskwood                1g 40s 00c / h | |
 |                            |  | 12/20/2026  Alt   00:20:44  [ Delete ] v |
 | No sessions yet. Reset in  |  +------------------------------------------+
 | the tracker saves one.     |
 +----------------------------+
```

Two lines per entry, so that a long zone name has nearly the full width and the amount is never cut off. "History", "Delete" and "Unknown" are the client's words (Dump `GlobalStrings/enUS.lua:11144, 5776, 24148`).

## Decisions

**1. An entry stores what is needed for one line.**
`BaggregateDB.history` is a list of `{ startedAt, zone, character, seconds, copper, incomplete }`. Gold per hour is calculated when shown, with the function the tracker uses, so both can never disagree. The zone is stored as text in the language the game had at that moment.
*Rejected:* storing coins and items separately. The list does not show them.

**2. `Earnings.lua` turns a session into an entry, or into nothing.**
One function returns nil when fewer than 60 seconds or 0 copper were counted, and otherwise the entry. Items still waiting for a price set `incomplete`. The 60 seconds are the same constant that hides the rate in the tracker, so every saved session has a rate.
*Rejected:* the check in the Reset button. It could not be tested outside the game.

**3. Zone and start time are taken when Start is pressed.**
`GetRealZoneText()` (Docs `ZoneScriptDocumentation.lua:28`) and `GetServerTime()`. Both are added to the session, which `track-earnings` does not store yet. A session that was already going before this change was installed has neither: it gets "Unknown" and the time of the reset.
*Rejected:* the zone at Reset. Players often reset in town.

**4. Sort when saving.**
The new entry is added and the list sorted by `startedAt`, newest first. Without sorting, an old session that one character resets late would stand above newer ones.

**5. The list is Blizzard's scroll list.**
`WowScrollBoxList` and `MinimalScrollBar`, connected with `ScrollUtil.InitScrollBoxListWithScrollBar` (UI `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:137`), a view from `CreateScrollBoxListLinearView` (`ScrollBoxLinearView.lua:246`) with `SetElementInitializer` (`ScrollBoxListView.lua:496`), and the data from `CreateDataProvider` (Dump `FrameXML.lua:1188`). It creates frames only for the visible entries and reuses them.
*Rejected:* one frame per entry (frames are never freed), and pages with buttons (own code for something the client has).

**6. The window is `DefaultPanelTemplate` with `SetTitle` and `UIPanelCloseButtonDefaultAnchors`,** as the design skill says for a window with a title bar. It is named `BaggregateHistory`, movable, and in `UISpecialFrames`, so Escape closes it. It is a window to look something up in. The tracker is one to keep open, and stays out of that list.

**7. Delete is a small `UIPanelButtonTemplate` button in each entry.**
It removes that entry's table from the list, not a position, so a list that changed in between cannot lose the wrong one.
*Rejected:* a right-click menu (nothing would show that deleting is possible), and a confirmation (a click more for every entry; the loss is one line). If the owner wants the confirmation, it is one added step.

**8. Date and length use the client's formats.** `FormatShortDate(day, month, year)` and `SecondsToClock(seconds, true)` (UI `Blizzard_SharedXML/TimeUtil.lua:485, 333`), with the date taken from `date("*t", startedAt)`, the player's local time.

**9. File.** `History.lua` holds the window only. It follows `Tracker.lua` in the TOC.

## Where this departs from the project skills

`track-earnings` already widens the rule that only `UI.lua` creates anything visible. `History.lua` joins that list in the coding skill and in CLAUDE.md. Nothing else departs.

## Other WoW functions used

| Name | Source |
|---|---|
| `UnitName("player")` | Docs `UnitDocumentation.lua:2489`. Its result can be hidden for other units, but by the docs not for player-controlled ones |
| `date` | Dump `GlobalAPI.lua:6944` |
| `DefaultPanelTemplate`, `UIPanelCloseButtonDefaultAnchors`, `UIPanelButtonTemplate` | in the design skill's `ui-templates.md` |

## Risks / Trade-offs

- [The list grows without limit] → About a hundred bytes per entry. A limit can come when someone reaches it.
- [Two characters with the same name on different realms look the same] → Accepted for the first version.
- [Delete is hit by accident] → The entry is lost. See decision 7.
- [The game crashes after a Reset] → The entry was not written yet, but neither was the cleared session: after the crash the last saved state of the session is back.

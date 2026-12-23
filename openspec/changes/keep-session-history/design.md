## Context

`track-earnings` keeps one session per character in `BaggregateCharacterDB.session` and clears it on Reset. `BaggregateDB` is the account-wide saved table. How the window looks is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html), approved by the owner on 2026-12-23, the parts marked "Added" later on the same day. This file does not repeat it. Source names (UI, CF, Docs, Dump) are the same as in the design.md of `show-bag-value`. Client build 1.60.1 (71542). Nothing here was run in game.

## Goals / Non-Goals

**Goals:**
- What is saved, which session is the best and what is deleted are tested outside the game.
- The list creates no more frames for hundreds of sessions than for a few.

**Non-Goals:**
- Statistics other than the best session and the bars measured against it. Sorting and filtering.
- Storing single items. An entry is one session.

## Decisions

**1. An entry is a small table of plain values.**
`BaggregateDB.history` is a list of `{ startedAt, zone, character, seconds, copper, isIncomplete }`, the most recently started first. `UI.lua` creates it empty where it creates `hiddenQualities`, behind its own `== nil` check. `startedAt` is in seconds since 1970, `seconds` keeps its fractions, `copper` is coins and items together. `zone` is text in the language the game had at Start, and is missing when unknown, so that `UNKNOWN` always comes in the current language.
An entry takes about 180 bytes in the saved file. Ten sessions every day for a year make about 0.7 MB, so the list needs no limit.
As with `hiddenQualities`, only a missing list is created. A list of another type or a damaged entry can only come from a file changed by hand and is not looked for: Reset or History then raises an error, and the session stays in the tracker, because it is cleared last.
*Rejected:* storing coins and items separately, or the rate. Nothing shows the first, and the second follows from the entry.

**2. `Earnings.lua` holds all the rules.** It has no WoW API, so all of this is tested.

| Function | Does |
|---|---|
| `ns.getRate(copper, seconds)` | Copper per hour with the tracker's rounding, or nil under one minute. It is the body of today's `ns.getPerHour(session, now)`, which now calls it. So there is one formula |
| `ns.startSession(now, startedAt, zone)` | As before, and keeps the two new values in the session |
| `ns.toEntry(session, now, finishedAt, character, onlyCoins)` | Returns the entry, or nil and the reason when the rate is nil or 0, see decision 11. It is incomplete if the session is, if an item still waits for its price, or with `onlyCoins`. `finishedAt` stands in for a missing `startedAt` |
| `ns.addEntry(history, entry)` | Puts it before the first entry that was not started later |
| `ns.removeEntry(history, entry)` | Removes this very table. Not in the list: does nothing |
| `ns.getBest(history)` | Returns the entry with the highest rate, among equals the first, and its rate. Nil for an empty list |

A rate of 0 covers a session without loot as well as one that earned less than 1 copper per hour, so the best rate is never 0 and the bars can be divided by it.
*Rejected:* the rules in the Reset button, which could be tested only through the window, and `table.sort`, which can swap entries that are equal.

**3. Start notes zone and time, Reset saves.**
Start passes `GetServerTime()` and `GetRealZoneText()`, an empty zone text as nil, because Blizzard's own code expects one too (UI `Blizzard_PVPMatch/Camelot/PVPMatchScoreboard.lua:54-57`). Pause, Resume, logout and `/reload` do not touch them. Reset makes the entry with `UnitName("player")` and adds it **before** the session is cleared. What it says afterwards is decision 11.
Before that it calls `ns.countWaiting` once. A price that arrived in the same frame is counted only on the next one (`Tracker.lua:305`), and the entry would be incomplete without need. It is one line.
Where only coins count, Reset passes `reader.onlyCoins`. The session itself is not marked, because the tracker would then show its note about loot that could not be counted. It goes by the language at Reset.
*Rejected:* the zone at Reset. Players often reset in town.

**4. Sessions from v0.0.1-alpha go on.**
A saved session of that version has neither `startedAt` nor `zone`. `isUsable` in `Tracker.lua` must not ask for them, or the update would throw the session away. Reset then saves it without a zone and with the time of the Reset. No version field and no conversion.

**5. What the windows share moves to `UI.lua`.**

| Function | Comes from |
|---|---|
| `ns.createSwitch(window, word)`, `ns.setSwitch(button, isOpen)`: a button that stays pressed in while its window is open | the Tracker button, `UI.lua:350-371` |
| `ns.makeMovable(window, onMoved)`: dragging with the left button, which also ends when the window is hidden. It hooks `OnHide`, so it is called after the window has set its own | `Tracker.lua:34-35, 403, 405-411` |
| `ns.formatClock(seconds)` | `Tracker.lua:213-215` |
| `ns.coinText(copper)` | the local `coinText`, `UI.lua:198` |

`Tracker.lua` offers `ns.setHistoryButton(isOpen)`, as `UI.lua` offers `ns.setTrackerButton`. `History.lua` offers `ns.toggleHistory(tracker)`, which gets the window to open beside, and `ns.showSaved(entry)` for Reset, which does nothing while the history is closed.

**6. The list is Blizzard's scroll list.**
`WowScrollBoxList` and `MinimalScrollBar`, connected with `ScrollUtil.InitScrollBoxListWithScrollBar`. The view comes from `CreateScrollBoxListLinearView`, with `SetElementExtent` for the row height and `SetElementInitializer("Frame", ...)`. That function creates the parts of a row the first time and sets **everything** every time, because rows are reused: texts, bar, strip, X, and a tooltip that belonged to the row is hidden. Every change hands over a new `CreateDataProvider(history)`. It copies the list but not the entries (UI `Blizzard_SharedXML/DataProvider.lua:14, 58`), so a row knows its entry's own table. After deleting, `ScrollBoxConstants.RetainScrollPosition` keeps the place. Before every other redraw the list is emptied, because its old place can lie beyond the last of rows that got smaller, which raises an error (UI `Blizzard_SharedXML/Shared/Scroll/ScrollBoxViewUtil.lua:65`), but not here, where the row height stays the same and an emptied list would jump to the top.
Measuring goes over all entries (sheet: "Layout"), not only the visible ones.
*Rejected:* one frame per entry (frames are never freed), and pages with buttons (own code for something the client has).

**7. Deleting goes through the game's question box.** Text, buttons and behavior are in the sheet ("Delete asks").
`StaticPopupDialogs.BAGGREGATE_DELETE_SESSION` gets the entry's own table as `data`, and `OnAccept` gives it to `ns.removeEntry`. Rows are reused and Reset moves every entry down, so a row or a number could mean another session by then. The history's `OnHide` closes the box, which covers X, History, Escape and a hidden interface.
*Rejected:* a window of our own for the question, and `exclusive`, which would close an open question of the game.

**8. One row at a time is pointed at.**
The sheet goes by `IsMouseOver()` of the row, because the row loses the mouse to its own X. The code asks the list too, because a row that is cut off reaches beyond it. When another window covers the row, both stay true, and the row stays lit. One function therefore lights a row and first puts out the one before, so at most one is left over until the player points at the next. Nothing can be clicked through the other window.

**9. The place follows the sheet ("Place").**
The window starts out anchored to the middle of the screen, because without any anchor `GetLeft` returns nothing. One function sets the top left corner and keeps the window on the screen. Opening uses it with the place beside the tracker unless `IsUserPlaced()`, and measuring anew with the present corner. `ns.makeMovable` calls `StopMovingOrSizing` only while a drag is running, because the call alone may already mark the window as placed. If the client does not remember a dragged window (task 7.6), its corner is saved in `BaggregateDB`.

**10. Date and length use the client's formats.** `date("*t", startedAt)` gives the player's local day. `FormatShortDate(day, month, year % 100)`, because the format takes the year as it comes (Dump `GlobalStrings/enUS.lua:19215`).

**11. `ns.toEntry` gives the reason, `Tracker.lua` has the words.**
Without an entry it returns nil and one of three reasons, asked in this order. It already works out the rate, so this adds two returns and no second rule.

| Reason | When | Note |
|---|---|---|
| `"tooShort"` | The rate is nil: less than 60 counted seconds | "Not saved: under one minute." |
| `"nothing"` | The rate is 0, and so are coins and items together | "Not saved: nothing was counted." |
| `"tooLittle"` | The rate is 0, the amount is not | "Not saved: under 1 copper per hour." |

`Tracker.lua` keeps the finished text in a local `afterReset`. Reset sets it where it clears the session, so after the saving: if that raises an error, session and note stay as they were. Start sets it to nil. `drawAmounts` writes it when there is no session. So it survives closing, a new Text Size and colorblind mode, and is gone after a reload or logout, because it is in no saved table. All four texts are measured with the other notes in `layOut`.
*Rejected:* a function of its own for the reason (it would ask the same questions a second time and could answer differently), and the texts in `Earnings.lua` (that file shows nothing).

**12. The tooltip of Reset comes from `UI.lua`, for both trackers.**
`ns.createSessionWindow(name, title, whatResetDoes, whatIsNotSaved)` gets its two lines and adds `OnEnter`, `OnLeave` and `OnHide` to the Reset button. Place and colors are in the sheet ("Added, pointing at Reset").
- **With `HookScript`,** because the template has handlers of its own (UI `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:315-320`, `.lua:225-238`). They show nothing for a button without `tooltipText`.
- **Without a session nothing appears:** a disabled button gets no `OnEnter` (UI `Blizzard_SharedXML/UI.xsd:935`, `motionScriptsWhileDisabled` is false unless set).
- **The click hides it in `ns.drawSession`,** where the button is disabled. A disabled button may get no `OnLeave` either. [Inference]
- `hideTooltip` of `History.lua:145-150` moves to `UI.lua` as `ns.hideTooltip(owner)`. The bag panel has the same lines in `clearHighlight` and uses it too.
- The sentence that tooltip and history share is `ns.LEFT_OUT`, beside `ns.FIRST_MINUTE`.

*Rejected:* hiding it in the `OnClick` of each tracker (the same line twice), and `tooltipText` of the template (one line only).

**13. What the history leaves out is one text in the window, not a row of the list.**
It hangs on the lower edge of the list (sheet: "Text", "States"). `layOut` sets its width. `update` shows it only where its height plus the gap below fits under the last entry or, without one, under the other sentence. With `VISIBLE_ROWS` entries there is no room left, so that needs no rule of its own. Every new or deleted entry and every new Text Size already goes through `update`. It is not measured in `measure`, so it never widens the window.
**Why it goes by the room and not only by the number of entries:** on a Chinese client the small font is 15 high instead of 10, and with four sessions the sentence ran into the fourth entry. Found in the bug hunt of group 8. Pointing at Reset still says the same.
*Rejected:* a higher window or a smaller font for this one sentence.

## Where this departs from the sheet

The sheet shows what is left out whenever there are fewer than five sessions. Here it also needs the room, see decision 13.

The sheet says of the tooltip "Only in the gold tracker, not in the XP tracker". The owner has decided otherwise since: see decision 13 of `track-xp`.

## Where this departs from the project skills

| Rule | Here |
|---|---|
| Only `UI.lua` and `Tracker.lua` create anything visible | `History.lua` does too |
| Never change a Blizzard table, except `SlashCmdList` and `UISpecialFrames` | `StaticPopupDialogs` joins the exceptions. It is the client's own way to ask, and its box is also used by protected actions, so task 7.5 looks for "action blocked" |
| Ask `IsMouseMotionFocus()` as well as `IsMouseOver()` | Decision 8 |
| Content keeps 14 from the right edge of the frame | Scroll bar and lines keep 12, see the sheet. `ns.fitWindow` gets a content width of R + 16, and nothing changes in `UI.lua` for it |

## Other WoW functions used

Everything not listed is in the sheet or already in `forever-api.md`.

| Name | Source |
|---|---|
| `GetServerTime`, `GetRealZoneText` | Docs `SystemTimeDocumentation.lua:30`, `ZoneScriptDocumentation.lua:28` |
| `UnitName("player")` | Docs `UnitDocumentation.lua:2489`. Its result can be hidden for other units, but by the docs not for player-controlled ones |
| `date`, `FormatShortDate` | Dump `GlobalAPI.lua:6944`, UI `Blizzard_SharedXML/TimeUtil.lua:485` |
| `ScrollUtil.InitScrollBoxListWithScrollBar`, `CreateScrollBoxListLinearView` | UI `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:137`, `ScrollBoxLinearView.lua:246` |
| `view:SetElementInitializer`, `view:SetElementExtent`, `view:SetPanExtent` | same folder, `ScrollBoxListView.lua:496, 677`, `ScrollBoxView.lua:78` |
| `scrollBox:SetDataProvider`, `RemoveDataProvider`, `ScrollToElementData`, `FindFrame`, `ScrollBoxConstants` | same folder, `ScrollBox.lua:703, 674, 855, 344, 12` |
| `scrollBar:SetHideIfUnscrollable` | same folder, `ScrollBar.lua:209` |
| `CreateDataProvider` | UI `Blizzard_SharedXML/DataProvider.lua:277` |
| `StaticPopupDialogs`, `StaticPopup_Show`, `StaticPopup_Hide` | UI `Blizzard_StaticPopup/StaticPopup.lua:309, 450` |

## Risks / Trade-offs

- [Opening measures the texts of every entry, which can stutter with thousands] → Measure with `debugprofilestop()` before changing anything.
- [Two characters with the same name on different realms look the same] → See assumption 3.
- [The game crashes after a Reset] → The entry was not written yet, but neither was the cleared session: after the crash the last saved state of the session is back.
- [A saved zone stays in the old language after the player changes the language of the game] → Accepted.
- [On a Chinese client the small font is 15 high instead of 10] → "Not saved: under 1 copper per hour." is then the widest text of the tracker, and the window gets wider than in v0.0.3-alpha: 263 instead of 252 at 100%, 494 instead of 449 at 200%. Measured with similar fonts, not in the game. It still has one size in every state. In English, also at 200%, the texts fit in the present width: the longest needs about 320 of 339.
- [All four question boxes of the game are in use] → The X then does nothing, and nothing is deleted.

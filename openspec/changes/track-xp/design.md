## Context

The gold tracker (`track-earnings`) and the history (`keep-session-history`) are built. They give us the session clock in `Earnings.lua`, the window parts in `UI.lua`, and a window with start, pause and reset in `Tracker.lua`.

**How everything looks is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html),** approved by the owner on 2026-12-23. This file does not repeat it. Source names (UI, Docs, Dump, GS) are the same as in the design.md of `track-earnings`. Client build 1.60.1 (71542). Nothing here was run in game by us.

"W" is what others recorded in this client: [wowlua](https://github.com/DomenikIrrgang/wowlua), `crates/wowlua-engine/tests/client/scenarios/quest.lua` and `combat.lua`, build 70425. It shows:

| What happened | In this order |
|---|---|
| Kill or quest, 9 times | First the message, then the XP bar moves, in the same frame or up to 0.42 seconds later |
| New level: 353 of 400, a kill for 50 | Message and `PLAYER_LEVEL_UP` with all values still old. 0.33 seconds later level, XP and maximum change together: `PLAYER_LEVEL_CHANGED`, then `PLAYER_XP_UPDATE` twice, with 3 of 900 |
| Quest for 170 | "You gain 170 experience.", 0.05 seconds later `QUEST_TURNED_IN(33, 170, 0)`, 0.14 seconds after that the bar |

Others report what W does not show. `QUEST_TURNED_IN` can come a minute late or never ([Titan Gathered](https://github.com/Bajtlamer/titan-gathered-forever-v3/blob/HEAD/release-notes/ref-unreleased.md)). The same addon says that a rested or group bonus arrives as a second step of the bar. That is its conclusion, not an observation, and decision 4 names what speaks against it. `UnitXP` is 0 already at `PLAYER_LOGOUT` ([wayledger](https://github.com/cebor/wayledger/blob/HEAD/docs/data-contract.md)). The plan holds in all of these cases.

## Goals / Non-Goals

**Goals:**
- Total is always exact. Which row an amount lands in may be unknown, how much it is may not.
- Counting and splitting run outside the game, so they can be tested.

**Non-Goals:**
- Anything for the later XP history, except the free place in the button row.
- Recognising discoveries or other sources by name. They are Other by decision.

## Decisions

**1. The amount comes only from the XP bar, the messages only say where it came from.**
A reading is XP and maximum, taken together from `UnitXP` and `UnitXPMax`, and the level from `UnitLevel` for decision 6. The session keeps the last one, and what a new one has more is counted. So nothing can count twice or be missed, whatever the messages do.
*Rejected:* adding up the numbers in the messages. A hidden or unknown message would be missing from Total, and a quest has two lines.

**2. What a new reading means, while a session runs below the highest level.** Decision 6 comes first.

| New reading | Counted |
|---|---|
| Maximum 0 | Nothing, and the last reading stays |
| Same maximum | The difference. If XP is lower: nothing, and the last reading stays. That covers the 0 at logout, and new XP that comes before its maximum |
| Other maximum, same XP | Nothing yet, and the last reading stays. The XP is on its way |
| Other maximum, other XP | A new level: last maximum - last XP + new XP |

**The maximum shows a new level, not the number of the level.** So it does not matter in which order level, XP and maximum arrive: a throwaway script tried all six orders, and 20,000 random sessions with them, and the sum was right every time. It needs two levels in a row to have different maximums, as the recorded 400 and 900. [Inference] for the other levels.

- **Several levels at once:** a level that is skipped entirely is missing from the sum, because the game does not tell how large it was. No quest or kill gives that much.
- **`/reload`:** the last reading is saved with the session. Afterwards a running session compares with it, so XP that arrived in between counts, as Other. Nothing is read at `PLAYER_LOGOUT`.
- **Any other loading screen:** nothing to do. The readings before and after it are compared like any two.
- **While paused** a reading is taken as it is, except with maximum 0, and nothing is counted. Resume, every login and **every opening of the window** take one first. So XP from a pause or from before the login never counts, and the bar and the time to the level are right although nothing was listened to while the window was closed.
- **While the client reports a maximum of 0,** Start and Resume do nothing. Both need a right reading: otherwise the next one would also count XP from before Start or from the pause. Pause always works.

`inLevel` is the XP counted in the present level, for the dark part of the bar: 0 at Start, grows with every counted step, becomes the new XP at a new level, and 0 if the maximum changed while paused.
*Rejected:* going by the number of the level. If it came last, the XP of that gain would be lost.

**3. A message names an amount, and the bar pays it out.**
A kill message or `QUEST_TURNED_IN` puts its amount on a list, with its row and the time. When the bar grows, the step goes to the named amounts, **the last named first,** until either is used up. One amount can be paid in several steps, and one step can pay several.
What is left of a step was not named. It waits for **one second**. If a message names it in that time, it goes to that row. Otherwise it goes to Other. **A further unnamed step joins the one that waits and does not start the second anew,** otherwise many quick gains would show nothing for a long time. Until then it is in no row and not in Total. So rows and Total only ever grow, always fit together, and nothing is moved from one row to another in front of the player.
Named amounts are dropped after **five seconds**. The longest recorded wait is 0.42 seconds.

| Case | Result |
|---|---|
| Message, then the bar | At once in its row |
| Bar, then the message within a second | In its row when the message comes |
| Bonus as a second step | Both steps in Kills, if the number in the message includes the bonus (decision 4) |
| Message without XP (quest at level 60, a doubled message) | Dropped after five seconds |
| Quest reported late or never, message hidden, unknown or not read | Other |

The waiting amount is settled by the one-second ticker, which makes it two seconds at most on screen. With the window closed the next event, opening, Pause or logout settles it. **Every function of this decision settles by time first,** so that a message never takes an amount from minutes ago. Pause, logout and the highest level settle everything at once and empty the list. The bar in the window follows the reading at once, as the game's own bar does.
Last named first, because an amount that is still on the list from an earlier message is more likely one whose XP never comes. The known weakness: a quest that is reported more than a second late, however late, finds its own XP already in Other. Its amount then stays on the list for five seconds and can take the XP of a discovery made in that time. The sum stays right.
*Rejected:* showing unnamed XP in Other at once and moving it later (Other would shrink before the player's eyes); matching one message to one step (fails if a bonus is a second step); a longer wait (every discovery would lag).

**4. Kills are read from `CHAT_MSG_COMBAT_XP_GAIN`, quests from `QUEST_TURNED_IN`.**
- **Kills:** `ns.createKillReader(_G)`, made once while `XP.lua` loads, reads the 15 texts that name a creature: `COMBATLOG_XPGAIN_` followed by `FIRSTPERSON`, `EXHAUSTION1`, `EXHAUSTION2`, `EXHAUSTION4` or `EXHAUSTION5`, each alone, with `_GROUP` and with `_RAID` (GS:4388-4402). The first number is the XP. It most likely includes the rested and group bonus. Another addon's author measured that in this client ([notes](https://github.com/ljukas/forever-addons), `CLAUDE.md` lines 45 and 54-61, and [pull request 44](https://github.com/ljukas/forever-addons/pull/44), build 70888): a rested kill of 252 took 252 from the rested XP, and in 371 group kills the number matched the bar. The rested line had no bracket. Against it: Titan Gathered, whose code adds the brackets to the number (`Kills.lua:326-333`) and whose run read 3,639 of 4,604 XP, and [XPLedger](https://github.com/llewellynsj/XPLedger) (`Tracker.lua:192`), which gives no numbers. Tasks 7.1 and 7.5 settle it. If it is not included, the bonus lands in Other and Total stays right.
- **Not read:** the lines without a name (GS:4403-4406). The game uses them for quests as well as for other gains, so they prove nothing.
- **Hidden messages:** `issecretvalue(text)` comes before anything else touches the text, as for loot. `XP.lua` asks it, because the reader knows no WoW function. Such a message is ignored, and its XP ends up in Other. No note, because Total is right.
- **Numbered codes:** German, Russian and Korean write `%1$s` and `%2$d` where the others write `%s` and `%d`. In `toPatterns` in `Earnings.lua` one step before the others removes the number and the `$`. That is allowed only while the order of the codes in the text is the order in which the reader wants them. It is, for the name and the XP, in all ten languages. A throwaway script filled the 15 texts of all ten languages with names, numbers and every form of the grammar codes, 600 messages. Before: none of the German and few of the Russian and Korean ones were read. After: all of them, none with a wrong number, and none of the four unnamed lines or the discovery line was taken for a kill.
- **Separated thousands:** the reader for kills ignores a "," or "." between two digits, so "1,234" and "1.234" are read too. A precaution: nobody has seen this client write a separator there.
- **Loot stays as it is:** none of the loot and coin texts has a numbered code in any language. The same script compared their patterns before and after: identical in all ten.

*Rejected:* a pattern list per language; the system line of a quest (`CHAT_MSG_SYSTEM` can be hidden, Docs `ChatInfoDocumentation.lua:2454`).

**5. One formula for both rates.**
What `ns.getRate` does before it rounds is a local function that both trackers use, `getExactRate`: nothing under 60 seconds, otherwise amount per hour. XP per hour is rounded for showing only. The time to the next level uses the unrounded value of the same moment, and the maximum minus the XP of the last reading.
The rate is worked out from what Total shows, so XP still waiting (decision 3) is not in it yet.

**6. Level 60.**
`GameRulesUtil.IsPlayerAtEffectiveMaxLevel()` (UI `Blizzard_SharedXML/GameRulesUtil.lua:134`) says so. **This is asked before the table of decision 2,** and XP and maximum of such a reading are not looked at: what `UnitXPMax` returns there is not known. If a session runs and the level is higher than in the last reading, the rest of the old level counts, last maximum - last XP, because more does not fit in. Then the session pauses. With the level unchanged it only pauses. A paused session counts nothing and only takes over the level. `PLAYER_LEVEL_CHANGED` is listened to for this moment: whether `PLAYER_XP_UPDATE` still comes is not known.
**XP switched off** (`IsXPUserDisabled`, Docs `PlayerScriptDocumentation.lua:1498`) is not asked for. The bar then does not move and nothing is counted, which is right. No source shows that Forever lets a player switch it off, and the sheet has no state for it.

**7. One new file for the window, the rules go into `Earnings.lua`.**

`Earnings.lua`, no WoW API:

| Function | Does |
|---|---|
| `ns.startXPSession(now, level, xp, xpMax)` | Returns a running session: `{ activeSeconds, runningSince, kills, quests, other, inLevel, level, xp, xpMax, unnamed, unnamedSince, named }` |
| `ns.readXP(session, now, level, xp, xpMax, isHighest)` | Decisions 2, 3 and 6 |
| `ns.nameXP(session, now, row, amount)` | Decision 3. `row` is "kills" or "quests" |
| `ns.settleXP(session, now)` | Decision 3. Without `now` it settles everything and empties the list |
| `ns.getXPPerHour(session, now)` | Returns the rounded number and the exact one, or nil |
| `ns.getMinutesToLevel(session, perHour)` | Full minutes, or nil without a rate or with one below 1, which is shown as 0. `perHour` is the exact number |
| `ns.createKillReader(texts)` | Returns a function that returns the XP of a kill message, or nil |

`ns.getSeconds`, `ns.pauseSession`, `ns.resumeSession`, `ns.closeSession` and `ns.reopenSession` touch only `activeSeconds` and `runningSince`, so the XP session uses them as they are.

`XP.lua`, in the TOC after `History.lua`: the window `BaggregateXP`, its events and its saved session, and `ns.toggleXP()` for the button, the command and the X.

`UI.lua` gets what both trackers draw alike. It existed before, and moves without being written anew. The lines are those from before group 2:

| Handed over | Taken from | What changes |
|---|---|---|
| `ns.createSessionWindow(name, title)`: `ns.createWindow` plus X, clock with its box, bar box, note, divider, main button and Reset, with their constants | `Tracker.lua:32-42, 72-81` | |
| `ns.layOutTop` and `ns.layOutBottom`: the layout down to the note line, and from the divider to the buttons | `Tracker.lua:119-135, 143-148` | |
| `ns.drawSession(window, session, onTick)`: light, word on the main button, Reset, side on which the clock is held, and the ticker | `Tracker.lua:160-168, 231-239, 256-259` | The word in the bar stays with each window, and so does what a tick does |
| `ns.drawClock(window, session, now)`: writes the counted time | `Tracker.lua:215-218, 245` | Returns the tens of the counted seconds. By them each window knows when its number is due |
| `ns.connectWindow(window, button, measureAndDraw)`: opening and closing with the button and the X, dragging, and a new Text Size | `Tracker.lua:400-427` | Returns the function for the command. The buttons are `ns.goldButton` and `ns.xpButton`, instead of `ns.setTrackerButton` |
| `ns.listen(eventFrame, isNeeded)`: switches events on and off | `Tracker.lua:268-282` | Each window hands over its own events, each with whether it is needed now |
| `ns.createStripFrame(row)` | `History.lua:235-241`, the same as `Tracker.lua:52-55` | Now once |
| `ns.createRow(window, name, columns)` | `UI.lua:203-220` | Without `columns` the three coins as now. The XP window passes one, `value` |
| `ns.measureColumns(row)`, `ns.getRowWidth(row, widths)` | `UI.lua` | Go by the columns of the row, as `ns.createRow` and `ns.placeRow` do, with the same results for the coins |
| `ns.createBar(barBox, level, atlas)` | `UI.lua:153-168` | Without `atlas` as now |
| `ns.moveTo(window, left, top)` | `History.lua:356-361` | |
| `ns.holdCorner(window)` | `Tracker.lua:92-96` | Does not push the window onto the screen, because 9.8 of `track-earnings` still has to decide about that. The history keeps using `ns.moveTo` |

The coder may join or split these functions, as long as nothing is written twice. **What stays with each window:** its session, which events it needs when, what a tick does, the drawing of amounts, and saving. Ticker, clock, opening, closing, dragging and the switching of events are shared, because they would stand in both trackers otherwise.
*Rejected:* one tracker with two modes (loot, prices and coins have nothing in common with levels and rested XP); a file of its own for the XP rules (they need the clock and the reader of `Earnings.lua`); `XP.lua` as a copy of `Tracker.lua`.

**8. The place follows the sheet ("Place"), in one function `ns.placeWindow(window, tracker)` in `UI.lua`.**
`tracker` is given only by the history. It is called where a window is really opened, after it was measured: in the toggle function that `ns.connectWindow` makes for both trackers, in `ns.toggleHistory`, and when a saved session opens its window. Not in `OnShow`, which also runs when the player brings the hidden interface back. It ends with `Raise()`.
1. `IsUserPlaced()`: nothing but `Raise()`. That is what keeps the places of existing users. New anchors after a drag or a new Text Size might take this mark away; neither the docs nor Blizzard's code settle it. So `ns.moveTo` and `ns.holdCorner` set the corner through one local function, which calls `SetUserPlaced(true)` afterwards if the mark was there before. A window that was never dragged does not get it.
2. The first try of the sheet.
3. While the place touches another of our three windows that is shown, go 8 beyond it and take over its lower edge. They are known from `ns.makeMovable`, which each of them calls. While it touches none of them but a bag window or the bag panel, go 8 beyond that. The same to the right and to the left.
4. Only going right, if the window does not fit on the screen there: there is no free place. Start again with 2, go past our three windows only, then back to the right edge of the screen, and from there back until 8 before each bag window or bag panel it touches.
5. At the very end, once: never beyond the left edge.

**The steps are worked out in numbers, and the window is moved once, to the result.** The height is held on the screen within the walk, because it decides what the place touches. The left edge is not: a window pushed back to it would touch the same window again, and the walk to the left would never end. As it is, every step goes on in the same direction and leaves the window it has passed behind for good, whatever the height. So there is at most one step for each window.

**Line of the lower edges:** only our three windows set it, not bags or the bag panel. This way the history stays level with its tracker.
Bags are asked for `IsVisible()`, and their edges are converted with `edgeOf` (`UI.lua:661`), as the bag panel does. A throwaway script ran these steps and gave every number the sheet names for 1365 by 768, 1920 by 1080, 200% and German at 200%. With the bag panel in the middle of 1365 by 768, opened with `/baggregate`, the history stands behind it, at 831-1135. In 200,000 random layouts no window left the screen, and none covered anything while a free place was found.
**After login** the gold tracker is expected to open first, because its file registers the event first. [Inference] The other way round the two would only swap places.
Whether the client remembers a dragged window is still open (9.1 of `track-earnings`). If it does not, the places go into `BaggregateDB`, for all windows in this one function (task 7.2).
*Rejected:* moving windows that are open; fixed places for each window (a gap where a closed window would be).

**9. The session is `BaggregateCharacterDB.xpSession`.** The gold session stays in `session`.
Data of v0.0.2-alpha has no such field, which means "no session". Nothing is converted, there is no version number, and nothing else in the saved data is touched. As with gold, a session with a missing or wrong value counts as none. `unnamed` and `named` are not checked but emptied before the first reading. `unnamedSince` may be missing: it is only there once XP was gained.
`UI.lua` creates `BaggregateCharacterDB` where it creates `BaggregateDB`, instead of `Tracker.lua:446`, because two files need it now.
Order at login and reload: `ns.reopenSession`, then a reading, then `ns.settleXP`, then open the window. The window's `OnShow` takes a reading before it draws, which covers every opening and an interface that was hidden and comes back. Order at logout: `ns.settleXP`, then `ns.closeSession`. Before `ns.reopenSession` nothing may ask for the time.

**10. Events and drawing only while needed.**

| Event | While |
|---|---|
| `PLAYER_XP_UPDATE`, `PLAYER_LEVEL_CHANGED` | A session runs, or the window is visible |
| `CHAT_MSG_COMBAT_XP_GAIN`, `QUEST_TURNED_IN` | A session runs |
| `UPDATE_EXHAUSTION` | The window is visible |

The first one also fires for other units. No filter: a reading that brings nothing new changes nothing. `PLAYER_LEVEL_UP` is not used, all values are still old then.
The ticker runs as in the gold tracker, and first settles (decision 3). Number and time to the level are drawn when an amount grew, on a button, on opening and at every tenth counted second. **While paused** no amount grows and no second counts, so there they are drawn with every reading that changes XP or maximum. The number stays the same then, the time to the level does not. The row that grew flashes, the bar glides. Without a session the bar shows the client's present values, with one the last reading.
The window is drawn anew for another Text Size. It does not listen to colorblind mode, which changes nothing here (sheet: "Layout").

**11. The bar follows the sheet ("The bar").** Three `StatusBar`s on the levels strip, bright, dark. Lines, mark and word lie on a frame above them.
Blue and purple are swapped with `SetStatusBarTexture(atlas)`, as the game does on its own bars. The mask is added once: the game's pet frame does the same and swaps the texture of that bar later (UI `Blizzard_UnitFrame/Mainline/PetFrame.lua:38`, `UnitFrame.lua:431, 539`). The mark hangs on the filling of the strip, so it glides with it.

**12. Tests.** `tests/earnings_test.lua` covers the rules, `tests/xp_test.lua` the window with stand-ins. `tests/own_frames.lua` gets one more table with everything of the game that only the XP window needs, like `newHistoryGlobals`, and the edges, dragging and `IsUserPlaced` that `tests/history_test.lua:95-129` has today, because three tests need them now.

**13. The tooltip of Reset is that of the gold tracker with other words.** Added on 2026-12-23, built in group 8 of `keep-session-history`. How it works is decision 12 there.
`XP.lua` hands its two lines to `ns.createSessionWindow`: "Ends the session." in white and "XP sessions are not saved yet." in gold. The gold tracker splits its text the same way: first what Reset does, then what is lost. Neither sheet has this tooltip, and the sheet of the history says "not in the XP tracker". The owner decided it afterwards (`proposal.md`). After Reset the note line stays empty: the approved text is about pointing at the button.

## Where this departs from the sheet

The sheet stays as the owner approved it. In these three places this file and the specs win.

| Sheet | Here |
|---|---|
| "Place", 3: a window that walks right and touches the bag panel or bags goes back | It goes past them if it fits on the screen behind them, as the walk to the left does. Only without any free place does it go back (decision 8). No number in the sheet changes |
| "States", first minute: "XP counts at once" | XP that a message has named does. The rest appears up to two seconds later, in Other and Total together (decision 3) |
| "Text" and "States": the note line belongs to the first minute, and level 60 does not mention it | At level 60 the note line is empty, also if the first minute was not over. The number stays "--", because none will come |

## Where this departs from the project skills

| Rule | Here |
|---|---|
| Escape closes the window | Not the XP tracker, as the gold tracker |
| Only `UI.lua`, `Tracker.lua` and `History.lua` create anything visible | `XP.lua` too |
| The list of files, tests, events and saved fields | `XP.lua`, `tests/xp_test.lua`, the events of decision 10, `xpSession` |

## Other WoW functions used

What is not listed is in the sheet or already in `forever-api.md`.

| Name | Source |
|---|---|
| `UnitLevel`, `UnitXP`, `UnitXPMax` | Docs `UnitDocumentation.lua:2474, 3474, 3489`. Not marked as hidden. Read in dungeon fights by [ryna_agent](https://github.com/MaddisonM79/ryna_agent/blob/HEAD/docs/forever-client-api.md) |
| `GetXPExhaustion()`: rested XP, nil for none | Docs `PlayerScriptDocumentation.lua:1168` |
| `PLAYER_XP_UPDATE`, `PLAYER_LEVEL_CHANGED`, `UPDATE_EXHAUSTION` | Docs `UnitDocumentation.lua:3998, 3820, 4913` |
| `CHAT_MSG_COMBAT_XP_GAIN(text, ...)` | Docs `ChatInfoDocumentation.lua:1458` |
| `QUEST_TURNED_IN(questID, xpReward, moneyReward)` | Docs `QuestLogDocumentation.lua:1396` |
| `BreakUpLargeNumbers(number)` | Docs `LocalizationDocumentation.lua:42` |
| `frame:GetBottom()` | Docs `SimpleScriptRegionAPIDocumentation.lua:130` |
| `frame:SetUserPlaced(userPlaced)` | Docs `SimpleFrameAPIDocumentation.lua:1508` |

## Risks / Trade-offs

- [Pause within half a second of a kill] → Its XP arrives while paused and is not counted. Accepted.
- [Start or Resume within half a second after a kill] → Its XP arrives while the session runs and counts, although it was earned before. Accepted: the bar does not tell when its XP was earned.
- [Start or Resume is pressed between the arrival of XP and of the maximum at a new level] → The session starts from a mixed reading, and Total can be wrong by up to a whole level. Accepted: in W both arrive together.
- [After a new level the XP happen to be exactly what they were before it] → That gain is counted together with the next one. Until then bar and Total are behind, and if the player pauses or logs out first, it is lost. Accepted: it cannot be told from a maximum that comes before its XP, and counting that at once could add most of a level.
- [The number 60 arrives after XP and maximum of that level] → Total would grow by a whole level too much. Accepted: in W the level is new no later than both.
- [The game crashes] → The session falls back to its last saved state, as the gold session.
- [A kill in a raid, or a message in a language with changed texts, is not read] → The XP is in Other, Total is right.
- [Moving the shared parts changes the finished gold tracker or the history] → A group of its own in which no expected value of a test changes, and a comparison before and after.
- [Panel or bags stand closer to the left edge than the window is wide, and there is no free place] → The way back ends at the left edge, over the bag panel or the bags. Accepted.
- [The player opens a window while the whole interface is hidden] → It is placed by its last size and may overlap until opened again. Accepted.
- [The client measures texts such as "88 Hr" with their grammar codes unresolved] → The window would be too wide. Task 7.6 compares it with the mockup.

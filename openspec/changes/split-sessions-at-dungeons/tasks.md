"Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are requirements or scenarios of the specs. "All checks" are `luacheck .` and every test in `tests/`. README.md and CHANGELOG.md belong to the writer.

| Group | Needs |
|---|---|
| 1 A running tracker at the door | nothing |
| 2 A paused tracker in another dungeon | 1 |
| 3 The docs of the project | 2, only 3.1 and 3.2 need nothing |
| 4 README.md and CHANGELOG.md, **Writer** | 3 |
| 5 Looks in the game, **Owner** | a release |

After group 1 a paused tracker still says "Resume" everywhere, as today.

## 1. A running tracker at the door

- [ ] 1.1 `Earnings.lua` with its head: the field `dungeon`, `ns.isSplitAt`, `ns.whyNotSaved`, `ns.whyXPNotSaved`, and what `ns.enterZone`, `moveClock` and `ns.reopenSession` do with the field (decisions 1 to 3). Verify in `tests/earnings_test.lua`, for both kinds of sessions:
  - each row of the table of decision 1, at 59 and at 60 seconds, running and paused. Dungeon, raid, battleground, open zone, no name, an open zone with the name of a dungeon
  - A to B, A to A, A, outside, A, A, battleground, A, two dungeons in the first minute and back into the first
  - "Sessions from before the update": each row of the table of decision 3, also a damaged `dungeon`, and a session that an older version has counted on
  - both `why` functions give the reasons that `ns.toEntry` and `ns.toXPEntry` give, over all cases that the test has for them, and change nothing
- [ ] 1.2 `Zones.lua`: `ns.askZoneAgain` with the head of the file (decision 4). Verify in `tests/zones_test.lua` that it calls back twice, after 1 and 3 seconds
- [ ] 1.3 `UI.lua`: both texts and the 300 seconds (decision 7), and `ns.tellSplit` (decision 9). Verify in 1.5 and 1.6
- [ ] 1.4 The tests under "Tests that expect the old rule" in the design start inside, or less than a minute before the door. Verify that they pass before 1.5 and 1.6 as well, because less than a minute goes on either way
- [ ] 1.5 `Tracker.lua`: `finish`, the cut, `followZone`, the two events, the order at `PLAYER_ENTERING_WORLD`, "Your last session was saved." and `markIncomplete` (decisions 4, 5 and 7). The Reset button does what it does today. Verify in `tests/tracker_test.lua`, each with the window large, small and closed where that can differ:
  - "Another dungeon begins a new session", "What stays one session", "Less than one minute" and "Nothing to save", each scenario
  - The old place at the first event, at both events, and until 1 or 3 seconds later. Both events and both timers make one entry. Reset, Pause, `/reload` and a second door between event and timer do no harm
  - A hidden name and a hidden kind: no entry, no error
  - An item that waits for its price, whose price comes after the door: "An item waits for its price"
  - A session of v0.0.14-alpha that is reloaded in another dungeon has its lines in the entry. The test with an error in `readLine`, `moveLines` and `limitLists` plays a door too: no session is lost, and none is saved twice
  - "Added up": a long random session through dungeons, zones and battlegrounds with late prices, once as it is and once with `ns.isSplitAt` saying no each time. The vendor amounts of all entries and the running session together are the same to the copper, if no item waits at a door
  - "What the tracker says about it", with hidden loot and a share in the first five minutes, and the sentence gone after 300 counted seconds
- [ ] 1.6 `XP.lua`: the same, with decision 6 and a `getNotes`. Verify in `tests/xp_test.lua`: the same doors, "Loading screen into another dungeon", XP that is 0 of 0 at the door, half of a new level at the door, the highest level reached in the loading screen, XP without a name yet, and that the XP of all entries and the running session add up to what the bar has gained. With both trackers: "The line in the chat", each scenario of a door, and one tracker only
- [ ] 1.7 `LootWindow.lua`: what `ns.drawLoot` does with the number of new lines, with its comment (decision 10). Verify in `tests/loot_test.lua` the scenarios "Another dungeon", "Another dungeon while reading" and "Reading a saved session in another dungeon", with the mouse on a line, scrolled down, and with a tooltip open, also with the second value on
- [ ] 1.8 `tests/history_test.lua` and `tests/xp_history_test.lua`: "History open" with one case each. `tests/window_spacing_test.lua`: both sentences in both trackers, at every Text Size and in the languages that it has. No window is wider than without them. Verify that all checks pass

## 2. A paused tracker in another dungeon

- [ ] 2.1 `UI.lua`: the two new values of `ns.drawSession` and the tooltip of the play button (decision 8). Verify in 2.2 and 2.3
- [ ] 2.2 `Tracker.lua`: word, "Start saves this session first.", the click, and the drawing after a loading screen (decisions 7 and 8). Verify in `tests/tracker_test.lua` each scenario of "Paused in another dungeon" that is not about XP, in both forms:
  - the word changes without a click, also when the game tells the place 1 or 3 seconds late. A closed window shows it at its opening
  - the click goes by the place at that moment, not by the word
  - one sound, one line in the chat at once, and the loot list shows the new session at once
  - "Paused in a third dungeon" under "What the tracker says about it"
- [ ] 2.3 `XP.lua`: the same, with decision 6 for the click. Verify in `tests/xp_test.lua`: also "XP during the pause", "Highest level", and that the click does nothing while the game does not know the XP
- [ ] 2.4 `tests/window_spacing_test.lua`: a paused tracker elsewhere in both forms. `tests/options_test.lua`: the note about a paused session beside the switch goes with the click on "Start". Verify that all checks pass

## 3. The docs of the project

- [ ] 3.1 `openspec/open-points.md` with the texts of [doc-texts.md](doc-texts.md). Can be done before group 1. Verify each of the five places has its text
- [ ] 3.2 `openspec/changes/count-dungeon-runs/proposal.md` with the six lines of the same file. Can be done before group 1. Verify `grep -n "small fix of its own"` finds nothing there
- [ ] 3.3 After groups 1 and 2, `openspec/open-points.md` once more: point 15 says that both are built, and the table under "Open in the game" has a row for this change with its unticked looks and the new sum. Verify with the `grep` that stands below that table
- [ ] 3.4 CLAUDE.md, "Files": `Earnings.lua` also says whether another dungeon ends a session. `Zones.lua` can have the place asked again. `UI.lua` has the line about sessions that were saved at a dungeon. `Tracker.lua` and `XP.lua` begin a new session there. `LootWindow.lua` goes on with it. Verify by reading the six lines beside the code
- [ ] 3.5 `.claude/skills/wow-addon-design/SKILL.md`, "Chosen direction": a point for this change with its build sheet, in the style of the others. It says what a player is told at the door, the order of the notes under the bar, that nothing pops up, and when the button says "Start". At "Small form" the tooltip of the button, which is not always its word any more. At "List of loot" that it goes on with the new session at a door, but stays with the saved one after Reset. Verify no other line there states the old rule
- [ ] 3.6 `.claude/skills/wow-addon-coding/SKILL.md`: when the place is asked, also while paused and again after 1 and 3 seconds. That only `finish` ends a session, for Reset and for a dungeon, and that the new session is made before the entry is saved. That a note under the bar is written only through `getNotes`. That the zone comes after `reopenLines`. In `references/forever-api.md`, "Where the character is": how old the text of the zone can be, with the recording of build 70862, and what the hearthstone showed. Verify with `grep -rn "getZone\|enterZone" .claude/skills` that no line contradicts the code
- [ ] 3.7 `.claude/skills/wow-addon-development/SKILL.md`: the field `dungeon` under "Saved settings", and that `isUsable` must not ask for it. The smoke test with a dungeon starts inside, and has a second dungeon after it. The same for step 22 of `references/in-game-test.md`. In `references/lessons.md` the report of 2026-12-28, still as a report: what was asked, the cause, and why it got through (`mark-dungeons` planned one dungeon for each session and tested no second one). Verify that no text there says that a session with two dungeons is what one gets

## 4. README.md and CHANGELOG.md

- [ ] 4.1 **Writer:** README.md and the section v0.0.18-alpha of CHANGELOG.md. **Facts:** what was wrong (one session for two dungeons, reported by a tester), what happens now at another dungeon or raid, that the same dungeon again and a session under a minute go on, that a paused tracker says "Start" there, the line in the chat, and that open sessions survive the update. **Decided by the owner:** that something has to happen at the door, offered or automatic. For what a player loses, see numbers 1 to 20 of the assumptions. `/reload` is still enough from v0.0.17-alpha, because no file is new. Verify against the specs of this change

## 5. Looks in the game

After the release, with `/console scriptErrors 1`. Sheet, "To look at in the game".

- [ ] 5.1 **Owner, the case of the report:** start both trackers in Stratholme, loot and gain XP for more than a minute, and go into another dungeon without pressing anything. After about three seconds one line in the chat names the new dungeon, both trackers count from the beginning and say "Your last session was saved.", and both histories have Stratholme. If one of it is missing: do the same once more with the line from number 4 under "To settle in the game" in `research.md` of `count-dungeon-runs`, and send what it prints
- [ ] 5.2 **Owner:** die in there, walk back and go in. The same session goes on, and no line comes in the chat
- [ ] 5.3 **Owner:** press Pause in both trackers and go into a third dungeon. The button says "Start" without a click on the window. Click it: the old session is in the history, and the new one runs
- [ ] 5.4 **Owner:** send three screenshots, the large tracker with each of the two sentences and the small one with its tooltip, one of them at Gigantic. `designer` compares them with [mockup.html](mockup.html) and the sheet, and each difference is fixed or accepted by the owner

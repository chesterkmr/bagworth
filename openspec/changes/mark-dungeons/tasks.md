"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md), "KX" is the change `keep-xp-history`. Names in quotes are scenarios of the specs, unless "sheet" stands before them or a test is named. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them.

**Order.** Each group from 2 to 4 is one coder run and ends with an addon that works and with all checks passing.

| Group | Needs |
|---|---|
| 1 One look at the client, by the owner | nothing. Can be done at any time, and nothing waits for it |
| 2 Both trackers note the zones | groups 1 to 4 of KX, which are built |
| 3 Both histories show them | 2 |
| 4 Documentation | 3 |
| 5 Checks in the game | 4 |

**Groups 2 to 4 are built** (2026-12-26): group 2 is commit 162857a, group 3 f7028e0, group 4 302af40 and 28d79f8. They belong into one version. With group 2 alone a session is named after the zone with the most time, but no sign tells a dungeon apart, and README says something else.

## 1. One look at the client, by the owner

- [ ] 1.1 **Owner, whenever it suits, also without the new version. Half done.** Read on 2026-12-26: inside Dire Maul both names are "Dire Maul" and the word is "party", as expected, and the same again after `/reload` in there. **Left: outside again after leaving, and as a ghost.** Paste this line into the chat:

  `/run local f=CreateFrame("Frame")f:RegisterEvent("PLAYER_ENTERING_WORLD")f:RegisterEvent("ZONE_CHANGED_NEW_AREA")f:SetScript("OnEvent",function(_,e)print(e:sub(1,4),GetRealZoneText(),GetInstanceInfo())end)`

  Then go into a dungeon, die there, release, walk back in and leave. Each step writes one or two lines into the chat, beginning with PLAY or ZONE. Each line has the name of the zone, a second name, and one word. Expected in the last line of each step: outside, also as a ghost, the first name is that of the zone you see on the map and the word is "none". Inside, the second name is that of the dungeon and the word is "party". Send the lines, they hold no character names. After `/reload` nothing is written any more. What to do if something differs stands under "Risks" in `design.md`

## 2. Both trackers note the zones

- [x] 2.1 The rules in `Earnings.lua` (decisions 3 to 7), for both kinds of sessions, with the comments at its top. Verify all checks pass, no expected length, rate or amount in `tests/earnings_test.lua` changes, and it covers, for a gold and for an XP session where it can differ:
  - all scenarios of "Time in each place" that need no window, "The place that names a session" and "Sessions without places"
  - which ones are listed: 59.9 and 60 seconds, four zones above a minute, one that names the session with less than a minute, equal times in second place, and time without a name
  - `ns.reopenSession`: after a login, after a reload, with `zonedSeconds` unequal to `activeSeconds`, without `zones`, and with `zones` that is no table. The list goes only in the last three
  - a session that stops at the highest level in `ns.readXP`
  - an entry holds exactly the fields of today and `zones`, without a kind for an open zone. "saving a running XP session" and "an XP session from before the history" change as `design.md` says under "Tests". Without any name it has neither `zone` nor `zones`. The entry has tables of its own, not those of the session
  - the seconds of all zones and the time without a zone together are the length of the session, over many pauses, reloads and changes of zone with fractions
- [x] 2.2 `Zones.lua` with `ns.getZone()` (decision 1), listed right after `Earnings.lua` in `Baggregate.toc`, and the new `tests/zones_test.lua`, which loads it as `tests/bags_test.lua` loads `Bags.lua`. Verify all checks pass, and the test covers: each of the three kinds, "none", a kind that nobody knows, an empty name inside, an empty zone text outside and inside, and name, kind and zone text hidden one by one and all together. A hidden value is one that raises an error as soon as anything but `issecretvalue` touches it, also at a comparison with a text, which `HIDDEN` in `tests/tracker_test.lua` lets pass
- [x] 2.3 Both trackers follow (decision 2): Start, Resume and the three events in `Tracker.lua` and `XP.lua`. Neither calls `GetRealZoneText` any more. Give the tests what they need: `GetInstanceInfo` in `tests/own_frames.lua`, where a test can change zone, name and kind and play a loading screen in the order of the client (leaving, then entering), and `issecretvalue` in `tests/history_test.lua` and `tests/xp_history_test.lua`. Today each test has a `GetRealZoneText` of its own, which follows `game.zone` in `tests/tracker_test.lua`, `tests/xp_test.lua` and `tests/xp_history_test.lua`. Verify all checks pass, `grep -n "GetRealZoneText\|GetInstanceInfo" *.lua` finds only `Zones.lua`, only the expectations that `design.md` lists under "Tests" change, and `tests/tracker_test.lua` and `tests/xp_test.lua` cover:
  - "On the way to a dungeon", with the window large, small and closed, and "Loading screen"
  - "Paused on the way", "Reload inside", "Logout inside", "Tracker switched off", "Started at different places", and for XP "Highest level in a dungeon"
  - "Running during the update" with a session saved by v0.0.7-alpha, running and paused, "XP session from v0.0.7-alpha", and both scenarios of "An earlier version", for which the test adds time to `activeSeconds` alone
  - "Hidden in a battleground" and "Everything is hidden": no error, and time and amounts go on
  - neither event is listened to without a running session, and neither reaches the reader of loot messages or the reading of the XP bar
  - "Start at the entrance" and "Session over several days" of `session-history`: the name is that of the longest zone, the day that of Start. "zone and day are those of Start" and "zone, time and first level are those of Start" get names that fit

## 3. Both histories show them

- [x] 3.1 The name with its signs, in the rows and at the top (decision 8; sheet, "The name of a place", "Size of the window" and "States"). `tests/own_frames.lua` gets the words of the three kinds. Verify all checks pass, **no expected value of `tests/history_test.lua` and `tests/xp_history_test.lua` changes for entries without `zones`,** and the first of the two covers every case, the second one of each and what only the XP history has:
  - all scenarios of "Signs in both histories", with the atlas and that no tint is set
  - places at 100%, 110% and 200%: the sign at 0 and in the middle of the zone line, 18, gap 3, and behind an open zone a space, "+", gap 3 and the sign, each growing with the text. The top is centred as a whole
  - in the XP history a row that is not compared: sign and name 7 lower
  - the width of the window with the three worst names of the sheet: name, sign and amount are 16 apart or more, and height and rows stay 372 and 50, at 200% 538 and 74
  - rows that show an entry with a sign, with a plus and without either one after the other
  - "The question before deleting"
- [x] 3.2 The places in both tooltips (decision 9; sheet, "Tooltip of a row"). `tests/own_frames.lua` gets `PARENS_TEMPLATE` and `CreateAtlasMarkup`. The comment on `kind` in `HistoryWindow.lua` says what `needsTooltip` and `writeTooltip` do now. Verify all checks pass, and the tests cover:
  - all scenarios of "Naming the places" and those of "Pointing at an XP entry", with the exact lines and the blank lines between the blocks
  - "Other places" with 59 and 60 seconds, and time without a name in it. None for "One open zone and time elsewhere", which is "one open zone, and ten minutes elsewhere" in `tests/history_test.lua`
  - a gold entry that is only incomplete: the same tooltip as before. A gold entry with one open zone: none
  - after pointing at the X and back, the places are there again
- [x] 3.3 Verify that old sessions look as before: a list of entries without `zones`, some named after a dungeon, gives in both tests the same rows, top, widths and tooltips as at the start of group 2 (`git diff` of both tests shows no changed line for them)

## 4. Documentation

- [x] 4.1 README.md. Verify `grep -n "eleven \`.lua\`\|where and on which day you pressed Start\|with the place and day of its start" README.md` finds nothing, and that it says:
  - under "The gold history" and "The XP history": what names a session, the three signs, the plus, and what pointing at a row shows. The full text once, for the gold history, and the other one refers to it. "Each row" of the gold history no longer says where you pressed Start, only on which day
  - that the place of Start is not told, that a loading screen counts under "Other places" and when that line is missing, that runs are not counted, that the zone around a dungeon is not told, and that sessions from before the update have no sign
  - under "Install" twelve `.lua` files instead of eleven
  - under "Testing in the game": step 12 and step 21, the last one today, which is about the XP history, name the place with the most time and the day of Start, and a new last step 22: Start outside, a longer time in a dungeon, Reset, the sign, the tooltip
- [x] 4.2 CHANGELOG.md. While the section of KX, `## v0.0.8-alpha (unreleased)`, is unreleased, it goes in there. Then "Place and day are those where you pressed Start." under "The XP history" keeps only the day, "**The gold history** has not changed." under "The rest" goes, and the two new files at the top become three. Otherwise a new section at the top. **No version number of the game and no remark that something has or has not been tried in the game.** Verify the released sections are unchanged, and it says for players, in short sentences:
  - first, that a session now has the name of the place with the most time, also in the gold history
  - signs, plus and tooltip, and assumptions 2 to 17 of `proposal.md` in player language
  - that the update needs a complete restart
- [x] 4.3 Skills. Verify each new name of the game in the Lua files is in `forever-api.md` with a source, and:
  - `wow-addon-design`, "Chosen direction": one entry with the build sheet: the game's small signs in front of a name, none for an open zone, a plus for an open zone with a dungeon, the word only in the tooltip, and that dungeon and raid differ only by color
  - `wow-addon-coding`: `Zones.lua` in "Globals and files" as the only file that asks where the player is. Under "Secret values" that it asks `issecretvalue` as well. One point that only one function in `Earnings.lua` moves the clock, because the zones hang on it, and that "zone" in the code also means a dungeon, because "place" means that of a window. Under "Tests" the new test
  - `wow-addon-development`: under "Saved settings" the three new fields of both sessions and `zones` of an entry, that `isUsable` must not ask for them, and why `zonedSeconds` is there. One line in the smoke test
  - `forever-api.md`: the table "Functions of the game that are new here" of `design.md`, and with `GetInstanceInfo` what `design.md` says under "What is known" about kinds, the two names, the readings of the owner and what nobody has recorded
- [x] 4.4 The list of files in `CLAUDE.md`, on top of what KX has changed there. Verify exactly these lines are changed or new and nothing else in it has changed:
  - changed: "- `Earnings.lua`: time and gold of a farming session, time and XP of an XP session, how much of that time was spent in which zone or dungeon, what both histories keep of them and which session is the best, and the reading of loot and kill messages; no WoW API, so it can be tested"
  - new, after it: "- `Zones.lua`: the only file that asks the game where the player is: the name, and whether it is an open zone, a dungeon, a raid or a battleground"
  - changed: "- `tests/earnings_test.lua`: checks the session, gold per hour, the waiting list, the counting and splitting of XP, the time in each zone, what both histories keep and compare, and the reading of loot and kill messages in `Earnings.lua`"
  - new, after it: "- `tests/zones_test.lua`: checks `Zones.lua` with stand-ins for the game's functions"
- [x] 4.5 `openspec/open-points.md`. Verify the numbers with `grep -c "^- \[ \]"` on each `tasks.md`, and that it has:
  - the point of this change under "What comes next": it is built, no longer only planned
  - its row in the table of open checks and the new sum. The sentence that it is not in the table goes
  - its assumptions under "Defaults the owner has not confirmed" without "not built yet". That number 1 replaces a decision of the owner from 2026-12-23 stands there already and stays
  - under "Archiving", where the order already names its proposal, the two older checks that have to be read with the new rule
- [x] 4.6 Verify `openspec validate --all --strict` passes and all checks pass

## 5. In-game checks by the owner

Every point of sheet "To look at in the game" is in here. What to do if one fails stands there and under "Risks" in `design.md`. If 1.1 is still open, do it first.

- [ ] 5.1 **Owner, before updating:** leave a gold session of more than a minute paused in the old version. Install the new one, restart the game completely and log in. The rows of the gold history look as before, without a sign. Press Reset: the session is there with its time and gold, the zone where you had pressed Start, and no sign
- [ ] 5.2 **Owner, one dungeon run:** press Start in both trackers outside, note the time, go in and stay longer than you were outside. Fight, type `/reload` inside, die once, release and walk back in. Leave and press Reset in both. Both rows have the blue swirl and the name of the dungeon. Point at them: the dungeon stands first with "(Dungeon)", the zone below it, and both times are about right and together not more than the length of the row. Press the red X and then Cancel: the question names the dungeon
- [ ] 5.3 **Owner:** a session with more time outside than in a dungeon, and more than a minute in it: the row says the zone, a plus and the blue swirl, at the top as well if it is the best
- [ ] 5.4 **Owner, one battleground,** can wait: start a session before it. During a fight in there type `/run print(issecretvalue((GetInstanceInfo())),GetInstanceInfo())` and send the line. After Reset the row has crossed swords and the name of the battleground
- [ ] 5.5 **Owner:** type `/run for i,n in ipairs{"dungeon","raid","pvp"}do local t=UIParent:CreateTexture()t:SetAtlas("questlog-questtypeicon-"..n)t:SetSize(18,18)t:SetPoint("CENTER",i*24,0)end`: three signs in the middle of the screen, clear, and blue and green are easy to tell apart. They go with `/reload`. Then run the accessibility check of the `wow-addon-design` skill on both histories, at Gigantic as well: signs are clear, sit in the middle of their line and cover nothing. In the tooltip the sign is in the middle of the text, and the longest name has one line
- [ ] 5.6 **Owner:** send screenshots of both histories with a sign and a plus among the rows, at the normal size and at Gigantic, and of a tooltip with places in each. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

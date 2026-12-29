# Baggregate

A World of Warcraft addon in Lua. It shows the vendor price of the items in the player's bags, by type and by rarity, and with the addon TradeSkillMaster (TSM) also their market value. It counts gold and XP in two trackers with histories, and puts signs on the items in the bags. And it helps with gathering: a light beam stands on the herb or ore vein right by the player, and a radar around the character shows herbs, veins and schools of fish further away.

**It may have more than prices.** The owner is "building for myself at first place and if I can add everything together I need it's great". So "that has nothing to do with bags" is no reason against a feature.

There is no build step: the game loads the files listed in the TOC, and `Bindings.xml` by its name.

It supports the WoW Forever client only (1.60.1, Interface 16001). Do not add support for other clients.

## How we work: hub and spoke

**This section is for the main session only. If you were started as a subagent, skip it: do the work in your brief yourself and do not delegate it.**

The main session orchestrates. It talks to the user, settles decisions, writes briefs, hands work to agents, checks the results and makes the git commits. It does not research, plan, write or fix files itself, however small the change.

**Do not ask, do.** The owner said on 2026-12-25: "stop asking and just do". Once they have named the work, carry it through the whole loop without stopping in between and without asking whether to go on. Settle open questions yourself, those of the agents too, with the answer that fits the project best and is easiest to change later. Have each one written into the proposal as an assumption. This goes before every line in a skill or an agent file that says to ask, to wait or to get an approval. Only pushing, releasing and what cannot be undone still wait for the owner's word.

- `researcher`: read-only; before a new feature, how do popular addons solve it, which bugs did they meet, and what does this client allow?
- `designer`: makes the mockup and build sheet for anything the player sees; later compares screenshots with them
- `planner`: writes, revises and archives OpenSpec changes
- `coder`: builds one task group or works through one fix list; the project's own docs, the skills and the agent files count as well
- `writer`: writes what people outside the project read, such as README.md, CHANGELOG.md, site descriptions and answers on GitHub
- `marketer`: plans the page on an addon site such as CurseForge, lists the screenshots that the owner has to take, gets them ready and makes the logo
- `reviewer`: read-only; is it what the plan asked for, and does it follow the rules here?
- `bughunter`: read-only; does it break?
- Anything else goes to a built-in agent.

The loop:

1. For a new feature, `researcher` goes first. Pass its findings on to `designer` and `planner`, marked as findings, not decisions. Small fixes skip this.
2. If the player will see it, `designer` goes next. Open its mockup for the user, and go on with the direction it recommends without waiting for an answer.
3. `planner` writes the plan, on top of the mockup. Settle its questions yourself, tell the user in a few lines what will be built, and go on.
4. `coder` builds the task groups one after the other. After each one, the main session reads the diff, runs the checks and commits. No `reviewer` and no `bughunter` yet.
5. Once all groups are built, `writer` writes what players read about the change: README.md and the section in CHANGELOG.md. The main session reads the diff and what the writer left out, and commits. If players notice nothing of the change, skip this.
6. Then `reviewer` and `bughunter` check the whole change once, in parallel. `reviewer` also checks the writer's texts against the code. Without Lua or TOC changes, `reviewer` alone is enough.
7. Their findings go back to `coder` in one list, and those about README.md and CHANGELOG.md to `writer` after that. The main session reads the fixes and runs the checks. Only a fix for a serious finding (lost or wrong amounts, errors, something blocked in a fight) goes back to the agent that found it. If such a finding is then still open, send it round again. What cannot be solved comes first in the final report.
8. Everything only the user can do, such as checks in the game and screenshots, comes at the very end in one list, once nothing else is left to do. Never stop for it in between. Afterwards `designer` compares their screenshots with the mockup. What differs goes to `coder`.

The page on an addon site is no OpenSpec change and has an order of its own:

1. `marketer` writes `page/plan.md`: pitch, order of the page, shot list, logo. The brief says whether the game is closed.
2. `writer` writes `page/curseforge.md` around the same pitch, and `reviewer` checks both against README.md and the code.
3. The owner takes the screenshots by the shot list, copies them into a folder and names it. No agent does this: software that controls the game could cost the owner the account.
4. `marketer` gets them ready, or says what to take again.
5. Only the owner creates the project and uploads. When a release changes something that a picture shows, that picture has to be taken again.

For both orders:

- Only one agent writes in the repo at a time. Readers can run in parallel, but not while another agent writes.
- A brief names the change, the task numbers, the files, what done means, and the user's decisions. The agent sees nothing of this conversation.
- A report is a claim. Read the diff and the check output before you tell the user that something is done.
- In the final report, quote every assumption in full, above all what the player loses or isn't told. Tell it, do not ask for a confirmation. This list is for the owner. It does not go into README.md or CHANGELOG.md: `writer` picks from it what a player needs.
- When the owner changes a text of `writer`, have `coder` add draft and final text to `references/examples.md` of `wow-addon-writing`, under "Corrections by the owner".
- A tester's report stays "reported" until it is reproduced. Ask for version, language, steps and a screenshot first.

## Files

- `Baggregate.toc`: addon metadata and load order
- `Summary.lua`: adds up what a list of items is worth, by the vendor price and by the second price, all together and for each sign of the price row, and shares out the bar of the gold tracker; no WoW API, so it can be tested
- `Bags.lua`: the only file that reads what is in the slots of the bags, and that asks the game for prices; hands each scan first to `TSM.lua` for the second price, and then to everyone who watches the bags
- `TSM.lua`: the only file that asks the addon TradeSkillMaster, and that asks the game about it: whether it has prices, or why not, the second price of the items of a scan and of looted ones, and which items get none; also the switch for the price row in `BaggregateDB`
- `Earnings.lua`: time and gold of a farming session, the line that it notes for each income, its second value, time and XP of an XP session, how much of that time was spent in which zone or dungeon, whether another dungeon ends a session, what both histories keep of them, their limits and which session is the best, and the reading of loot and kill messages; no WoW API, so it can be tested
- `Zones.lua`: the only file that asks the game in which zone the player is: the name, and whether it is an open zone, a dungeon, a raid or a battleground; also has the trackers ask again a moment later
- `Nodes.lua`: the only file that asks the game about herbs, ore veins and pools: what an object is, which of the three professions the character has and how high its skill is, what a refusal says, what it tracks, where it stands and where it looks; also hears what the player gathers and saves the places in `BaggregateDB`, with all switches off too; knows where something was taken in the last five minutes; and has stand-ins for `Arrow.lua`, `BeamRules.lua` and `GatherMate.lua` until the game is restarted after an update
- `GatherMate.lua`: the only file that asks the addon GatherMate2, and the game for the map of the zone: which places it knows there, in yards, its number for a node, and whether it can be read; without it there is nothing, and nothing of it is saved
- `ItemTypes.lua`: which of ten types an item has; no WoW API, so it can be tested
- `GuardList.lua`: the numbers of the items that never count as left over from a quest, and where they come from
- `RowLayout.lua`: the least distances in the price row and around it, its two rules, where everything in it stands and where it stands beside the bags, and what the coins add to the width of a sum; no WoW API, so it can be tested
- `Gathering.lua`: what is known of herbs, ore and pools: the numbers of all herbs and veins, the skill that each needs, the spells, the nodes with a rare find, what is typical of a pool, and the list of the places where the player has gathered, with its limit; no WoW API, so it can be tested
- `RadarRules.lua`: which places of the player and of GatherMate2 have a ring on the radar and where it stands, when the radar may be open, which note stands beside its switch and which line comes into the chat; no WoW API, so it can be tested
- `BeamRules.lua`: what the beam says about the skill and whether a node is too hard, how a color that is too dark is made lighter, which arrow is there, to which one place it points, and the way there; no WoW API, so it can be tested
- `Fonts.xml`: the five fonts of our windows, which take their size from `UI.lua` and not from the game
- `UI.lua`: what our windows share: their parts, the frame of a window with a list, how wide a sum with coins is and where it hangs, the word "Auction" for the prices from TradeSkillMaster, the credit for them and the tooltips that say what such a price is, where a tooltip hangs on a window, the Text Size, and the places of the trackers, the histories and the list of loot; also the list of the game's bag windows, the saved tables, the lines in the chat after a login and about sessions that were saved at a dungeon, the entry in the game's addon list at the minimap, and the `/baggregate` command
- `Highlight.lua`: what lies over the slots of the open bags while the player points at a sign of the price row, and the look of it that the player has chosen
- `Leftovers.lua`: finds quest items that a finished quest has left in the bags; the only file that asks the game about quests, apart from the XP of a finished one in `XP.lua`, and what it notes in `BaggregateCharacterDB`
- `Signs.lua`: the round signs on the items in the game's open bags, the switch for them, the list of what they mean, and the reason in the tooltip of an item that is left over; also says which sign and which mark an item has, for the price row too
- `Beams.lua`: draws the light beam with its sign, its name, its rays and the line about the skill, gray for what is too hard, the sign at the edge of the screen, a small beam as a sample for the options, and for the radar the sign of what is tracked and the rays around a place; decides nothing; also the color of the beam in `BaggregateDB`
- `Arrow.lua`: the arrow to the beam: when it points toward a known place or says "Behind you", when it goes, when the sign at the edge is there, and the switch for both
- `NearBeam.lua`: when the beam stands on the herb or vein right by the player, what is added to it afterwards and never before it, what is learned from a refusal, the switch for the beam, and the four settings of the game around the Interact Key that it borrows and gives back
- `RadarMap.lua`: the only file that touches the game's minimap: takes it for the radar, gives it back whatever happens, and says whose it is; draws nothing
- `Radar.lua`: the radar: when it opens and closes, the dotted lines, the rings that move in every frame, smaller ones for GatherMate2, the button "Close Radar", the switch for the options, the key and the command, and what the chat says when it cannot open at once
- `PriceRow.lua`: the price row above the bags: the plate behind it, its signs and their names, the price or both prices, pointing at a sign and at "Auction", which shows the credit, the gear with its menu, its place, when it opens and closes, and its settings in `BaggregateDB`
- `BagButton.lua`: the button with the coin in the title bar of the game's bag windows, which opens and closes the price row
- `Tracker.lua`: the tracker window with its button for the list of loot, the loot events, the saved session in `BaggregateCharacterDB`, a new session in another dungeon, when there is a second value, called "Auction", the credit for it on pointing, and the switch for it, also saved there
- `HistoryWindow.lua`: the window that both histories share: the best session, the list, pointing at a row, a click on it if the history has one, and deleting; also how a place, a day and the other facts of a session look, for the list of loot too
- `History.lua`: the gold history: what is its own in that window, such as the click that opens the loot of a session and the second value with its credit in the tooltip, and the list of `BaggregateDB.history`
- `XP.lua`: the XP window, the XP events, the saved XP session in `BaggregateCharacterDB`, and a new one in another dungeon
- `XPHistory.lua`: the XP history: what is its own in that window, which levels it compares, and the list of `BaggregateDB.xpHistory`
- `LootWindow.xml`: the template for a row of the list of loot, which is empty: the client remembers what it knows of a template, but not of a plain frame
- `LootWindow.lua`: the list of loot, a window with a line for each income of the running session or of a saved one: its rows, how it goes on with the new session in another dungeon, what waits while the player reads, the names and prices that come later, and the credit on pointing at "Auction"; only reads sessions and entries
- `Options.lua`: our three pages in the game's options, Baggregate, Price Row and Gathering, with the settings, their previews and the notes beside them, such as the credit beside both switches "Auction prices" or why one is gray, the squares for the color of the beam and the game's palette for one of the player's own, the questions of Reset Position and of all three Defaults, and the functions that open the first two pages
- `Bindings.xml`: the key for the radar, which the player can choose in the game's options; the only file for the game that is not in the TOC, because the game loads it by its name
- `images/`: our own pictures for beam, arrow and radar, `Beam.tga`, `BeamRay.tga`, `BeamArrow.tga` and `RadarRing.tga`; they are in the zip, and only `tools/draw_beams.lua` changes them
- `tools/draw_beams.lua`: draws the pictures in `images/`, with `luajit tools/draw_beams.lua write`; not in the zip
- `tests/toc_test.lua`: checks that the TOC and the files match, that the Lua files compile, that the function of `Bindings.xml` exists, that no picture is missing or left over, that only two files run something in every frame, that GatherMate2 is the one optional dependency, and that the zip leaves out nothing that the game loads
- `tests/summary_test.lua`: checks the sums and the shares of `Summary.lua`, with one price and with two
- `tests/bags_test.lua`: checks `Bags.lua` with stand-ins for the game's functions, also with more than one watcher
- `tests/tsm_test.lua`: checks `TSM.lua`: when there is a second price, which items get one, in the bags and looted ones, odd answers, errors, how often TradeSkillMaster is asked, and that the vendor sums stay the same, with the stand-ins of `tests/own_frames.lua`
- `tests/row_layout_test.lua`: checks both rules of `RowLayout.lua`, and what the coins add to a sum
- `tests/highlight_test.lua`: checks `Highlight.lua` with stand-ins for the game's frames: what lies over the slots while the player points at a sign
- `tests/row_test.lua`: checks the price row: its signs and texts, one price and two, its settings, pointing, where it stands, when it opens and closes, dragging it, and the menu of the gear, with every file of the TOC loaded
- `tests/spacing_test.lua`: checks that nothing in the price row touches: draws it in about 280,000 cases, measures each two parts as the player sees them, also the light strip behind "Auction", and compares them with least distances of its own, with the stand-ins of `tests/own_frames.lua`
- `tests/window_spacing_test.lua`: checks that nothing touches in the trackers, the histories and the list of loot: draws them in about 19,200 cases and measures each two parts as `tests/spacing_test.lua` does
- `tests/button_test.lua`: checks the button with the coin: its look, place, clicks and tooltip, also while the game closes and reopens the bags, with the stand-ins of `tests/own_frames.lua`
- `tests/gathering_test.lua`: checks `Gathering.lua`: which numbers are herbs and veins, the skill that each needs, the rare finds, when rays open, and the list of places with its limit and what damage costs
- `tests/places_test.lua`: checks which places `Nodes.lua` saves when the player gathers and fishes, and what it tells the radar, with the stand-ins of `tests/world.lua`
- `tests/gathermate_test.lua`: checks `GatherMate.lua`: which places come from a made-up GatherMate2 and where they lie, odd answers and errors, how seldom it is asked, and what a large zone costs, with the stand-ins of `tests/world.lua`
- `tests/near_beam_test.lua`: checks the light beam: its look, its color, the line about the skill, refusals, when it is there, that it is the same whatever its additions do, and above all that the four borrowed settings are the player's own again after everything that can end a session, with the stand-ins of `tests/world.lua`
- `tests/beam_rules_test.lua`: checks `BeamRules.lua`: every limit of the skill, colors, which arrow is there, the one spot, and the way there against that of the radar
- `tests/arrow_test.lua`: checks the arrow to the beam and the sign at the edge of the screen: their look, when they come and go, also with places of a made-up GatherMate2, that a frame leaves no garbage, and a long random play in which the beam has to be that of a game without the arrow
- `tests/radar_rules_test.lua`: checks `RadarRules.lua`: which places have a ring and where, also with a second list from GatherMate2, when the radar is open, and which note and which line applies
- `tests/radar_map_test.lua`: checks `RadarMap.lua`: takes the minimap and gives it back in every way that can end the radar, also with errors, in fights and beside another addon, and compares everything with what was there before
- `tests/radar_test.lua`: checks the radar: its parts and rings, when it opens and closes, the key, the command, the button and the chat, errors, that a frame leaves no garbage, and a long random play after which the minimap has to be home
- `tests/images_test.lua`: checks the pictures in `images/`: that the game can load them, and that they are what `tools/draw_beams.lua` draws now
- `tests/leftovers_test.lua`: checks what `Leftovers.lua` counts as left over from a quest, above all what must not count, and the numbers of `GuardList.lua`, with the stand-ins of `tests/own_frames.lua`
- `tests/signs_test.lua`: checks the signs on the items: their look, place and work, and the line in the tooltip, with every file of the TOC loaded
- `tests/earnings_test.lua`: checks the session, gold per hour, the waiting list, the lines of a session with their limits and what an older version leaves of them, the second value, the counting and splitting of XP, the time in each zone, what both histories keep and compare, and the reading of loot and kill messages in `Earnings.lua`
- `tests/zones_test.lua`: checks `Zones.lua` with stand-ins for the game's functions
- `tests/item_types_test.lua`: checks which type `ItemTypes.lua` gives to which item
- `tests/tracker_test.lua`: checks what the tracker window shows, counts and saves, also with TradeSkillMaster, with stand-ins it shares with other tests in `tests/own_frames.lua`
- `tests/history_test.lua`: checks what the gold history shows, where it opens, clicking and dragging its rows, and deleting, with the stand-ins of `tests/own_frames.lua`
- `tests/loot_test.lua`: checks the list of loot: what its lines show, new ones while the player reads, saved sessions, where it opens, what it costs, and that the vendor amounts stay the same whatever happens to the lines, with the stand-ins of `tests/own_frames.lua`
- `tests/xp_test.lua`: checks what the XP window shows, counts and saves, and where it opens, with the stand-ins of `tests/own_frames.lua`
- `tests/xp_history_test.lua`: checks what the XP history shows and compares, where it opens, and deleting, with the stand-ins of `tests/own_frames.lua`
- `tests/options_test.lua`: checks what our three pages in the options show, save and ask, and the ways to them, and that every place with a price from TradeSkillMaster has the credit, with the stand-ins of `tests/own_frames.lua` and, for the page Gathering, of `tests/world.lua`
- `tests/own_frames.lua`: the stand-ins that several tests share; also checks every text that the addon draws: none says "TSM", and only the seven lines listed there name TradeSkillMaster; measures time and memory for the tests; no test of its own
- `tests/world.lua`: the stand-ins for the world around the character: herbs, veins and nameplates, the camera, skills and refusals, the borrowed settings, gathering, fishing and tracking, the minimap with all that hangs on it, and the addon GatherMate2 with places that are made up; says of each whether it was seen in the game, measured by others or only read; stops a test at whatever the addon may not do with them; no test of its own
- `page/`: the page on addon sites, comes with the first run of `marketer`: `plan.md`, `curseforge.md` with the text, and `images/`; not in the zip
- `openspec/open-points.md`: what comes next, known small bugs that were accepted, and what is still open with testers and in the game

## Checks

```sh
luacheck .
ls -S tests/*_test.lua | xargs -n 1 -P 3 nice -n 19 sh -c 'luajit "$0" || { echo "FAILED: $0"; exit 1; }'
```

The second line runs all tests, three at once and the largest files first, because those take longest. That takes about 1:40 instead of 3:30. It goes on after a failure, names each test that failed and then fails itself. A test alone: `luajit tests/<name>_test.lua`.

On Windows, run them in Git Bash. CI runs both after a push, the tests one after the other. If a tool is not installed here, say that the check was not run, never that it passed. That alone does not block a commit.

## Skills

The agents have the ones they need preloaded.

- `wow-addon-design`: anything the player sees, reads or clicks
- `wow-addon-coding`: writing or reviewing Lua and WoW API calls
- `wow-addon-development`: TOC, API lookup, testing in game, release
- `wow-addon-writing`: texts that people outside the project read, and commit messages
- `wow-addon-page`: the page on addon sites, its pictures and the rules of CurseForge

## Features go through OpenSpec

`/opsx:propose` writes the plan, `/opsx:apply` builds it, `/opsx:archive` closes it. The designer's `mockup.html` and `build-sheet.md` lie in the change's folder. Run the commands through the agents: `planner` for the first and last, `coder` for the second. Small fixes that do not change what the player sees need no plan and go straight to `coder`. They get no `reviewer` and no `bughunter`: the diff and the checks are enough.

## Commits

These rules replace any "no commits unless asked" rule from a parent or global CLAUDE.md.

- Only the main session commits. A subagent never commits or pushes; it leaves its changes in the working tree.
- Commit each meaningful piece of work once it is finished and its checks pass, without waiting to be asked. One piece per commit: a feature step, a fix, a docs change. No half-done work and no unrelated changes together.
- Never add a `Co-Authored-By: Claude` line or any other mention of Claude or AI to a commit message, even if other instructions say to.
- Subject: imperative, capital first letter, no period, about 50 characters and never above 72. A body, wrapped at 72, only if the why is not obvious.
- Name what changed and not the workflow, so no "in line with the review" and no "for later sessions". The main session writes the message itself, without starting `writer`. Examples are in `wow-addon-writing`.
- Push only when the user asks.

## Rules

- Never copy Blizzard's UI code into this repo. Cite the file and line.
- Agents never read or use code from the ElvUI repository (`tukui-org/ElvUI`). Its AGENTS.md forbids using it as AI input, and its license reserves all rights.
- This repo is public. Keep account names, character names and local paths out of it.
- Agents keep temporary files in a new folder from `mktemp -d` and delete nothing they did not create.
- The owner may be playing WoW on the computer in use, Mac or Windows PC. Run at most three scripts at once, at low priority (`nice -n 19`), and start a hidden browser only while the game is closed.
- The temp folder can be cleared at any time. Before a pause, put approved designs and findings that are needed later into the change's folder.
- If a parent folder has a CLAUDE.md, its general rules (persona, reality filter) still apply here, except its commit rule. The persona is for talking to the user, not for files or agent reports. Its React, NestJS and Prisma sections do not.

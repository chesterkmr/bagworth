"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are requirements or scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` and `forever-api.md` in the task that first uses them.

Each group is one coder run and ends with an addon that works and with all checks passing. None waits for a check in the game. **No amount, no price, no question to TradeSkillMaster and no saved field may change in any group:** where a test of today expects one, it stays. Expected texts and numbers come from the sheet and from decision 3, worked out by hand, never copied from what a test prints.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 The words | nothing | "Auction" everywhere, still without an explanation |
| 2 The gold tracker, the list and the history | 1 | strip, tooltips and credit there, and tooltips of both trackers that find room |
| 3 The price row and both pages | 2 | strip, tooltip and credit there too, and beside both switches |
| 4 The texts outside the game | 3 | README and CHANGELOG |
| 5 Looks in the game | 4 and a release | |

## 1. The words

Files: `UI.lua`, `PriceRow.lua`, `LootWindow.lua`, `Tracker.lua`, `History.lua`, `Options.lua`, `tests/own_frames.lua`, and the texts and widths in `tests/row_test.lua`, `spacing_test.lua`, `window_spacing_test.lua`, `tracker_test.lua`, `loot_test.lua`, `history_test.lua` and `options_test.lua`. Without the credit in any place: that comes with groups 2 and 3.

- [x] 1.1 `tests/own_frames.lua`: the check of every text (decision 9), called by `SetText`, both tooltips, menu and questions, and by the four tests with a `SetText` of their own. **Before** any text of the addon is changed, verify that `tests/row_test.lua`, `tracker_test.lua`, `loot_test.lua`, `history_test.lua` and `options_test.lua` each stop at it and name the text. Report what they said
- [x] 1.2 The names of decision 1 but `ns.CREDIT` and `ns.AUCTION_OF_LOOT`, and every text of the sheet, "Every text that changes", but the credit: the label, "Auction Value per Hour", the note, the last line at an item, both switches, the first reason, the first paragraphs of both explanations. Verify `ns.TSM`, `NO_TSM_PRICE` and `NO_PRICE` are gone, `grep -n '"Auction"' *.lua` finds the label once and else only the two explanations, "No price" stands in one file, and every scenario of the changed requirements in `tsm-prices`, `tracker-tsm` and `options-page` that names one of these texts is covered with the new one
- [x] 1.3 The widths. Verify `tests/window_spacing_test.lua` passes with 422 by 418 and 422 by 152 at 200% in place of 401 and with no other size changed, and `tests/spacing_test.lua` passes with the new word. In `tests/row_test.lua` the column of the names is 35 wide in place of 30 at letters of 10. Verify "Both columns stand still", and that no height of the row in that test changes. If one does, report it before you change the expectation. Two changed, from 141 to 138 above one bag at 200% and from 56 to 58 with 11 signs, and the main session accepts both: they come from the letters of that test, which are all equally wide, and with the real letters 11 signs needed more than one line before this change too
- [x] 1.4 Verify all checks pass, and `git diff --stat` shows no change in `TSM.lua`, `Bags.lua`, `Summary.lua`, `Earnings.lua`, `RowLayout.lua`, `HistoryWindow.lua`, `XP.lua` and `XPHistory.lua`

## 2. The gold tracker, the list and the history

Files: `UI.lua`, `Tracker.lua`, `LootWindow.lua`, `History.lua`, `tests/own_frames.lua`, `tests/tracker_test.lua`, `loot_test.lua`, `history_test.lua`, `xp_test.lua` and `window_spacing_test.lua` (only so that it knows the areas).

- [x] 2.1 The place of a tooltip (decisions 2, 3 and 10): `ns.hangTooltip` with its places, and `ns.addTooltip`, which moves it after `Show()`. Verify "Where a tooltip of a tracker hangs" with all scenarios in `tests/tracker_test.lua` and `tests/xp_test.lua`, for the small form, the play button and the list button: each of the four places just fitting and just not, both halves of the screen, the 25 at the top, a frame with a scale of its own, room nowhere, and a tooltip that gets longer at the next update. Verify every older expectation of a place still holds with the size of decision 10
- [x] 2.2 `ns.CREDIT`, `ns.AUCTION_OF_LOOT`, `ns.addAuctionLines`, `ns.addAuctionNote` and `ns.explainAuction` (decisions 1, 2 and 4, still without a caller that uses `delay`). Verify in the stand-in that both lines of the credit are written without a line break
- [x] 2.3 Line and row in the large tracker (sheet, "What answers, and where the tooltip hangs"; decision 5). Verify in `tests/tracker_test.lua`: both tooltips line by line, the strip and its edges at 100% and 200%, its level below that of the letters, "On the number", also with "--" and while loading, "Drag on the word" with a drag that begins on each of the two, "Loot while pointing", the second value coming and going while the mouse is there, the window made small meanwhile, and that no frame of ours there takes clicks
- [x] 2.4 The tooltip of the small tracker (decision 6). Verify "What the small form tells on pointing" with all scenarios, "Small tracker", "Small without a session", "Comes under the mouse", and "Without auction prices" for the tracker in both forms
- [x] 2.5 Line and heading in the list. Verify in `tests/loot_test.lua`: "In the list", "A line of the list", "Empty list", "List at the right edge", "No room at all", a drag that begins on each of the two, new loot while the heading is pointed at, with a column that gets wider and without, and every number of `extend-gold-tracker`, decision 14, unchanged
- [x] 2.6 The tooltip of a saved session. Verify in `tests/history_test.lua`: "Naming the places" and "The second value in the history" with all scenarios, each part with one gap in front, and that a session without a second value has the tooltip of today
- [x] 2.7 Verify all checks pass, `tests/window_spacing_test.lua` names no part that it does not know, and in a throwaway copy from `mktemp -d` that `tests/tracker_test.lua` or `tests/loot_test.lua` fails when one letter of the credit is wrong, and when an area takes clicks

## 3. The price row and both pages

Files: `PriceRow.lua`, `Options.lua`, `UI.lua` only if the delay needs it, `tests/row_test.lua`, `spacing_test.lua` (the stand-in for `ns.explainAuction`), `options_test.lua`.

- [x] 3.1 The line "Auction" beside open bags (sheet, "What answers, and where the tooltip hangs"; decisions 3 to 5). Verify in `tests/row_test.lua`: "In the price row", "Still loading", "The mouse on its way across the price row" and "Things change while the player points" with all scenarios, the area above combined bags and above a separate one, at size 150%, at 200% and with smaller letters, its strip 8 from the nearest ring and 3 from the line of the plate, "Bags as high as the screen", and the place below the row. Verify the preview has no area
- [x] 3.2 Nothing of today breaks there. Verify in the same test: a click and a right-click on the line do nothing and do not fall through; the mouse from the types over the line to the rarities, slowly and fast, lights up the same items at the same moments as before; "Someone else's tooltip"; TSM fails for the fifth time while pointing, before and after the 0.3 seconds; the last bag closes and the first one opens while the mouse is there
- [x] 3.3 The hint of the row without an open bag (decision 6). Verify "The row without a bag window of the game" with all scenarios, with one price, with two and with empty bags, before and after the row was moved, at the top of the screen, and that drag, right-click and cursor work as before
- [x] 3.4 Both pages: the credit beside the box and at the end of both explanations (sheet, "Every text that changes"; decision 7). Verify every scenario of "The switch for TradeSkillMaster" and "The switch for TSM in the gold tracker", the credit before and after a click, all five reasons in its place, no note while the gold tracker is off, and that the credit fits into the room for the note in one line
- [x] 3.5 The one test over everything (decision 9). Verify it has each place of the table in "The credit for the prices", with TSM on, off and failing, and that in a throwaway copy it fails and names the place if one of them loses its credit. Verify all checks pass, run all tests once with their times and report the sum

## 4. The texts outside the game

Files: README.md, CHANGELOG.md, CLAUDE.md, `.claude/skills/`, `openspec/open-points.md`, `openspec/changes/add-tsm-prices/` and `openspec/changes/extend-gold-tracker/` (only the dated notes of 4.6). **README and CHANGELOG say nothing about what was or was not tried in the game,** and name no reporter. No agent opens anything on tradeskillmaster.com. What its page says is in `research.md`.

- [x] 4.1 README.md. Verify:
  - "The second price", "The second value", "The gold tracker", "The gold history", "The page Baggregate", "The page Price Row", "Testing in the game" and every other part name what is on the screen now. "TSM" is left only as the short name of the addon, and `grep -n '"TSM' README.md` finds only the sentence that "Auction" was called "TSM" up to v0.0.15-alpha
  - it says what pointing at "Auction" shows, and that nothing marks the word as something to point at
  - the credit stands word for word, "Pricing data from TradeSkillMaster", with a real link to https://tradeskillmaster.com, where the second price is explained and under "License", there with the sentence that Baggregate is neither from TradeSkillMaster nor endorsed by it
  - every assumption from 1 to 15 of `proposal.md` that a player can notice, above all 1, 3, 4 and 6
- [x] 4.2 CHANGELOG.md: a new section at the top, `## v0.0.16-alpha (unreleased)`, for players, in short sentences: **"TSM" is now called "Auction",** it is the same price, and both switches are called "Auction prices" and keep the choice; what pointing at it says; the credit word for word with the real link; tooltips of both trackers that find room; what they lose or have to know (assumptions 1 to 15); and that `/reload` is enough after an update from v0.0.15-alpha. Verify the released sections are unchanged
- [x] 4.3 CLAUDE.md, "Files": that `UI.lua` holds the word, the credit and the tooltips about it, that `PriceRow.lua`, `Tracker.lua`, `LootWindow.lua` and `History.lua` show them, that both pages have the credit, and that `tests/own_frames.lua` checks every text. Verify every `.lua` file of the repo is in the list
- [x] 4.4 `wow-addon-design`. Verify:
  - no part names the old words any more: "Second value from TSM", "Small form", "Distances in the price row", "Two prices in the row", "A setting that needs another addon", and in `ui-templates.md` the four places about the switch
  - "Chosen direction" has a point for prices from another addon: the word, no name and no logo of that addon beside a price, the credit letter for letter on pointing in every place that shows such a price, the strip, and the 0.3 seconds in the price row with the reason. **Whoever shows such a price in a new place gives it the credit there**
  - the credit beside both switches is the one exception to "a note only for what the player would not see otherwise"
  - "Tooltips" says where they hang and that one goes beside its window if it has no room above or below
- [x] 4.5 `wow-addon-coding` and `wow-addon-development`. Verify:
  - "New names of the game" from `design.md` are in `forever-api.md` with their sources, and under "Not confirmed" that the height of a tooltip counts broken lines right after `Show()` (look 5.6) and that a frame with only the mouse's motion lets a drag through (look 5.4)
  - `SKILL.md` of the first: the words only in `UI.lua`; `ns.explainAuction` for every area; that an area is shown or hidden once in a drawing; the levels of strip and letters; `ns.hangTooltip` with places and why it moves after `Show()`; the check of every text in `tests/own_frames.lua` and its list of ten lines
  - `SKILL.md` of the second: the two lines of the smoke test with the new words, and one more that points at "Auction" in row, tracker and list
- [x] 4.6 `openspec/open-points.md` and the older changes. Verify:
  - "What comes next" has a point 11 for this change: the owner's words, what it does in short, that it is built and waits for a word about the release, and its looks 5.1 to 5.10
  - **Task 6.1 of `add-tsm-prices` is settled in part, and its box stays open.** Point 8 says so in place of the sentences that nobody has read the terms, that they are unread, and that no agent may read anything there: the page `/public-data` was read on 2026-12-27, because the owner named it, and it is the one address that the site names for automated use. What it says is in `research.md` of this change. Open is only the owner's part: the Terms of Service, and whether prices that Baggregate asks from the player's own TSM addon fall under the same terms. No agent opens anything else on that site
  - a dated note with a link to this change, without changing the old words, at 6.1 in `tasks.md`, at decision 14 in `design.md` and at number 30 of the assumptions of `add-tsm-prices`, and at the risk about the terms in `design.md` and under "Impact" of `extend-gold-tracker`
  - point 8, "Not taken after the look of task 1.1": the line that the terms may ask for needs no room on the page any more, so that reason against the higher box is gone. It is still not ordered
  - "Known small bugs" calls the switch "Auction prices"
  - its row in the table of open checks and the new sum, counted with `grep -c "^- \[ \]"` in each `tasks.md`
  - its 23 assumptions under "Defaults the owner has not confirmed", of which 1 to 16 are what the player loses or is not told, with the main ones 1, 2, 4 and 18
  - "Archiving": this change is the eighteenth and last, with the tables of replaced decisions and of older checks from `proposal.md`
- [x] 4.7 Verify `openspec validate <name> --strict` passes for every change that has specs, which the nine rough ideas of 2026-12-27 do not have by intent, all checks pass, and `git diff` holds no local path and no name of a character

## 5. Looks in the game by the owner

5.1 to 5.9 are sheet, "To look at in the game", and 5.11 is the scenario "In a fight". What to do if one fails stands under "Risks" in `design.md`. After the update `/reload` is enough. All of them need TSM with its prices.

- [ ] 5.1 **Owner:** the price row above combined and above separate bags: keep the mouse on "Auction". A light strip comes at once, and a moment later the tooltip. Then go across all signs several times, from one side to the other: no tooltip comes on the way. Click and right-click the line: nothing happens
- [ ] 5.2 **Owner:** open bags as high as your screen allows and point at "Auction": the tooltip hangs on the left of the row and does not cover it
- [ ] 5.3 **Owner:** close the bags, type `/baggregate` and point at the middle of the row: "Drag to move", and below it what "Auction" is. Drag the row by its middle, and put it back with a right-click
- [ ] 5.4 **Owner:** begin a drag on the word "Auction" in the large tracker, once in the line below the number and once in the row below Total, and in the list on top and on the heading: each time the window moves, and the tooltip is gone
- [ ] 5.5 **Owner:** keep the mouse on "Auction" in the row, in the tracker and in the list while loot comes in: the numbers change, and strip and tooltip do not blink
- [ ] 5.6 **Owner:** set the text size of the game and ours to 200% and put the tracker into the middle of the screen. Point at "Auction", and at the small form: the tooltip hangs beside the window and does not cover it
- [ ] 5.7 **Owner:** look at how the game breaks the lines of these tooltips. "Pricing data from TradeSkillMaster" and "tradeskillmaster.com" each stay in one line
- [ ] 5.8 **Owner:** both pages of the options: beside "Auction prices" stands "Pricing data from TradeSkillMaster (tradeskillmaster.com)" in one line. Switch it off and on: the credit stays, and row and tracker follow
- [ ] 5.9 **Owner:** is the tooltip of the small tracker too long for a glance? If so, say it, and the credit can wait there as in the price row
- [ ] 5.10 **Owner:** send screenshots of the tooltip in the row, in the large and the small tracker, in the list and at a saved session, and of both pages. The designer compares them with `mockup.html` and the sheet, apart from the points in `design.md`, "Where this makes the sheet exact", and each difference is fixed or accepted by the owner
- [ ] 5.11 **Owner:** type `/console scriptErrors 1` and `/console taintLog 1`, and then `/reload`. In a fight, best in a dungeon, point at an enemy, so that the game shows its tooltip. Right after that point at a small tracker, and at "Auction" in the price row, in the large tracker and in the list, and use an item from the bags at once: no error comes up, no "action blocked", and each tooltip goes when the mouse leaves. Afterwards type `/console scriptErrors 0` and `/console taintLog 0`

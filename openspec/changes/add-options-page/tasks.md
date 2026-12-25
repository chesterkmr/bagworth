"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them.

**Approved on 2026-12-25 with "Yes, but build later". On the same day the owner said to build groups 1 to 4.**

**Order.** Each group is one coder run and ends with an addon that works and with all checks passing.

| Group | Needs |
|---|---|
| 1 Text size of our own | `minimize-trackers`, which is built |
| 2 What the settings do | 1 |
| 3 The page | 1 and 2 |
| 4 Documentation | 1 to 3 |
| 5 Checks in the game | 4 |

**No version is released between groups 1 and 4.** After 1 and 2 nothing has changed for the player, because no way leads to the settings yet.

## 1. Text size of our own

- [ ] 1.1 Add `Fonts.xml` with the five fonts, list it before `UI.lua` in `Baggregate.toc` (decisions 1 and 3), and give the tests what it needs (`design.md`, "Tests"): `readToc` gives only the Lua files; `tests/toc_test.lua` asks of a listed `.xml` that it is there, and of an `.xml` in the root that it is listed; `tests/own_frames.lua` gets the stand-in for `GetFontInfo`, which knows only the names in `Fonts.xml`, takes the heights from the test, and gives each font a `SetFontHeight` that every text in this font follows; `EventRegistry` gets `TriggerEvent` wherever a test has it. No Lua file of the addon changes yet. Verify `xmllint --noout Fonts.xml` is silent and all checks pass
- [x] 1.2 Add `ns.scale`, `ns.getTextSize` and `ns.applyTextSize`, and replace every font, call and registration that decision 4 counts. Remove `HALF_SCALED`, and add no local at file level (decision 2, also for groups 2 and 3). Verify:
  - all checks pass, and in the existing tests only names of fonts and stand-ins have changed, no expected value
  - `grep -n "UserScaled" *.lua` finds nothing, and `grep -n "TextSizeManager" *.lua` finds only `UI.lua`: the size in `ns.scale` and the event in `onAddonLoaded`
- [x] 1.3 Test the saved size, by setting `BaggregateDB.textSize` before the addon loads and by changing it and calling `ns.applyTextSize()`. Verify `tests/panel_test.lua`, `tests/tracker_test.lua`, `tests/xp_test.lua` and `tests/history_test.lua` each cover for their window:
  - "Ours instead of the game's": the game at 200% and ours `"medium"` give the sizes of 100% without a setting, the game at 100% and ours `"gigantic"` those of 200%
  - "The game's setting changes", with ours chosen and without
  - "Open windows": the size follows at once, and the upper left corner of the trackers and the history stays. For a tracker also small, and closed in between
  - one value that is unknown (`"tiny"`) and one that is a number: as without a setting
  - in `tests/panel_test.lua`: the game reports its Text Scale before `ADDON_LOADED`, and nothing fails

## 2. What the settings do

- [x] 2.1 Open with the bags (decision 6). Verify all checks pass, and `tests/panel_test.lua` covers "Switched off", "Switched off, and the panel is open already", switching it off while the panel stands beside open bags, and a saved value that is no `false`, such as `0` or `"no"`: on
- [x] 2.2 The looks of the highlight (decision 7; sheet, "Highlight looks"). `createOverlay` becomes `ns.createOverlay` (decision 2). Verify all checks pass, the existing cases of `tests/highlight_test.lua` keep their values, and it covers:
  - "Another look", "Only darken the rest", "Off", and "Items in a closed bag with the look Off", also without any bag window
  - Strong glow shows the art of the quality twice, both 39 of 37
  - from each look to each other on the same overlays: nothing is left of the one before
  - an unknown word: Glow
- [x] 2.3 Switch the trackers off and on (decisions 8 and 9, without the entry at the minimap): `stop`, `ns.switchTracker`, `ns.switchXP`, `ns.closeHistory`, `isOff` in both statuses, `ns.openAsLeft`, `openSaved`, the buttons and the width of the panel, `tellPaused`, and the lines for `/baggregate tracker` and `xp`. No sound from any of it. Verify all checks pass, and:
  - `tests/tracker_test.lua` covers "With a running session", "Price arrives after switching off" with the price before and after switching on again, "Window as it was" small and large, "Closed window", "Login with a tracker off" and the same with `/reload`, "Command while off", and that no tick and no loot event is left while it is off
  - `tests/xp_test.lua` covers the same for XP where it applies, "XP without a name yet" with the message coming afterwards and with it never coming, "Level reached while off", switching off at the highest level, and in the chat "Tracker switched off" both ways round and with both off
  - both cover a session that is saved as running while its tracker is off, after a login and after a `/reload`: it is paused with what it had, and the time until then counts once
  - `tests/history_test.lua` covers "History open", and that the history is closed and stays so after a login with gold off
  - `tests/panel_test.lua` covers "Buttons on the bag panel" for gold off, XP off and both off, with the panel open and closed, with and without the marks of Filter, and the width: 252 with both off and short amounts
  - switching to what it is already changes nothing: no window moves, nothing is paused
  - an `isOff` that is not `true`: on
- [x] 2.4 `ns.resetPlaces` and `ns.hasMovedWindow` (decision 10). Verify all checks pass. `tests/xp_test.lua`, which has all windows, covers "Open windows" with the values that never-dragged windows have there today, "Closed windows", "A tracker that is off", a small tracker, one with a saved `top`, the history beside the gold tracker and without it, and `/reload` afterwards with nothing placed by the client. `tests/panel_test.lua` covers the panel with a chosen side, with a chosen place, with both, open and closed. Both cover `ns.hasMovedWindow` before, after a drag and after the reset

## 3. The page

- [x] 3.1 Give the tests what the page needs: one function in `tests/own_frames.lua` with the stand-ins for `Settings`, `SettingsTooltip`, `InCombatLockdown` and the texts of the sheet, used in every test that loads all files; the box for questions knows more than one question, one box each, and `StaticPopup_Hide` for each. Add `tests/options_test.lua`, which loads all files. Verify all checks pass with an empty `Options.lua` at the end of `Baggregate.toc`
- [x] 3.2 Build the page with its rows, lists, notes and tooltips (decisions 9 and 11; sheet, "Where it is and how to get there", "Head and rows", "Settings", "A tracker that is off", row "Page, beside its box", and "Texts"), and `ns.drawOptions()` at the end of `ns.drawSession`. The note "Your session is paused." is not in the sheet: `design.md`, "Where the sheet needs a word". Verify all checks pass, and `tests/options_test.lua` covers:
  - every y, x, width and height of sheet "Head and rows", and that nothing reaches below 549
  - for each setting: what the page shows without a saved value, with each value, and with a damaged one; and what is saved after each choice. The default saves nothing
  - "Another character" for both kinds of settings
  - each choice reaches its part: a font height, a look, a button on the panel, a window
  - the sound of both switches and a click on a label
  - the notes, for each tracker on and off, with a running session, a paused one and none: "Switched off and on again", "Paused by the login", "Resumed beside the open page" with Start, Pause, Resume and Reset in the large form and with the button of the small one, and "Stopped at the highest level", also when the level is reached while the page is open, with the window open and closed. While the page is closed, a click in a tracker draws nothing on it
  - the gray button and both of its tooltips: "Nothing moved", and a window dragged while the page is open
- [x] 3.3 Build both previews (decisions 7 and 11; sheet, "The two previews"). Verify all checks pass, and `tests/options_test.lua` covers "Another look" in all five looks, "Another size" with every place on the page unchanged, a changed quality color, colorblind mode, and that pointing at a row of the bag panel does not change the preview, nor the other way round
- [x] 3.4 Add both questions and `OnDefault` (decision 12; sheet, "Defaults and Reset Position ask first"). Verify all checks pass, and `tests/options_test.lua` covers "Confirmed", "All Settings" with our page shown and with another one shown, "Cancel" with the button and with Escape, "Leaving the page", "Both buttons" both ways round, that each asks again every time, that no `fullScreenCover` is set, and that filter, places, sessions and history are the same tables with the same content after Defaults
- [x] 3.5 Add the ways in (decisions 9 and 13; sheet, "A tracker that is off", row "Minimap", and "Texts"): `ns.openOptions`, `/baggregate options`, the end of the menu of Filter, and the entry at the minimap with its parts, clicks and green lines. Correct the comments in `UI.lua` that say what the entry does. Verify all checks pass, and:
  - `tests/options_test.lua` covers "By command", "From Filter" with a divider before it, "In a fight" for all three ways with nothing opening afterwards, and "A fight starts while the page is open"
  - `tests/xp_test.lua` covers "Click", "Click with gold switched off", "Click with both switched off" and "Right-click", each with the four mixes of on and off and the tooltip of each. Its three places about the old right-click change: the green line in `entryOf`, the comparison of clicks with the button on the panel, and "closing with a right-click", which becomes a left click with gold off
  - `tests/panel_test.lua`: the case "XP at the minimap" becomes a click with gold off
- [x] 3.6 Verify that a player who touches nothing keeps everything: `tests/options_test.lua` loads saved tables of v0.0.5-alpha with sessions, history, window tables, filter and both places of the panel, opens and closes the page, logs out, and finds the same tables, with no new field

## 4. Documentation

- [x] 4.1 README.md: a section "Settings" after "At the minimap", with the ways to the page, what each setting does and for whom, and everything that "What the player loses or is not told" in the proposal says. Correct what is no longer true for everyone: that the panel opens with the bags, what pointing at a row does, "Click it to open or close the gold tracker, right-click it for the XP tracker" under "At the minimap", "no option to hide it" stays. Under "Install", the `.lua` files are eight now, and `Fonts.xml` belongs to them. Under "Testing in the game", correct the step about the minimap and add one about the page, one about a tracker switched off, and one about Reset Position with `/reload`. Verify `grep -n -i "right-click" README.md` finds the XP tracker nowhere, and `grep -n "seven" README.md` nothing
- [x] 4.2 CHANGELOG.md, for players: a new section `## v0.0.6-alpha (unreleased)` above the others. **No version number of the game and no remark that something has or has not been tried in the game.** Verify the sections below are unchanged, and the new one says:
  - **first, that a right-click at the minimap now opens the options and no longer the XP tracker,** and how to open that
  - the page, the ways to it, that it cannot be opened in a fight, and that the search of the options does not find it
  - each setting, which ones count for all characters, and that nothing changes until one is touched
  - what a tracker that is off does not do, that its session is kept and paused, that it stays paused after switching on again until Resume, which the page says beside the switch, and that the history cannot be opened without gold
  - that Reset Position and Defaults ask first, and that "All Settings" of the game resets ours too
- [x] 4.3 Skills. Verify after it that `grep -rn "Vertical Settings page\|Use the vertical page\|right-click for XP\|UserScaledFontGame" .claude/skills` finds only the table of the game's fonts and the reasons against, and that each new name of the game in the Lua files and `Fonts.xml` is in `forever-api.md`
  - `wow-addon-design`: "Pick the surface" (options: our own canvas page; opening: click and right-click), the rules about fonts, `ns.scale` in place of `TextSizeManager`, the looks of the highlight, and the page under "Chosen direction". In `ui-templates.md` the five fonts beside the game's, and the canvas page with the reason against the vertical one (WoWUIBugs issue 873). In `visual-means.md` how the height of a number is set
  - `wow-addon-coding`: our own event for the text size, `isOff` beside `isOpen` and `isSmall`, `ns.switchTracker`, that every new way to a tracker has to ask for `isOff`, and the line about 200 locals, which is not right today: "With three more it does not load" holds only at the end of the file. It says instead what decision 2 says, with the numbers after this change: how many more fit above the end of the block of the minimap and how many below it, and that a `do ... end` block counts while it is open
  - `wow-addon-development`: the new fields under "Saved settings", that a listed file may be an `.xml`, and the smoke test: the entry at the minimap, the page, a tracker off and on
  - `forever-api.md`: functions, templates, textures and strings that are new, with the sources of the sheet and the design
- [x] 4.4 The list of files in `CLAUDE.md`. The owner has agreed to exactly these lines on 2026-12-25: "Yes, update the list". Verify these lines are there and nothing else in it has changed:
  - new, after `Earnings.lua`: "`Fonts.xml`: the five fonts of our windows, which take their size from `UI.lua` and not from the game"
  - new, after `XP.lua`: "`Options.lua`: the page in the game's options with the settings and both previews, the questions of Reset Position and Defaults, and the function that opens it"
  - new, after `tests/xp_test.lua`: "`tests/options_test.lua`: checks what the options page shows, saves and asks, and the ways to it, with the stand-ins of `tests/own_frames.lua`"
  - in the line of `UI.lua`: "the saved choice in `BaggregateDB`" becomes "the saved settings in `BaggregateDB` and what they do"
  - in the line of `tests/toc_test.lua`: "checks that the TOC and the Lua files match and compile" becomes "checks that the TOC and the files match, and that the Lua files compile"
- [x] 4.5 Verify `openspec validate --all --strict` passes and all checks pass

## 5. In-game checks by the owner

Every point of sheet "To look at in the game" is in here. What to do if one fails stands under "Risks" in `design.md`.

- [ ] 5.1 **Owner:** install, restart the game completely and open the bags, both trackers and the history without touching a setting: every text is there, in the size and color it had. Change the game's Text Scale: they follow. If you can, look at the Russian or Korean client once. This can be checked as soon as group 1 is built
- [ ] 5.2 **Owner:** open the page beside a page of the game: title, line, labels, boxes and lists stand in line. Look at the six pictures and at all five looks in the preview and in the bags, on gray and white items and beside a new item that glows by itself. If you can, German and Russian: the word on Defaults fits
- [ ] 5.3 **Owner:** use both lists and their arrows with the mouse and once with the controller UI, and afterwards the controller's buttons elsewhere. Type a word into the search of the options before and after opening our page: no "blocked"
- [ ] 5.4 **Owner:** open the page in all four ways, the minimap with gold on, gold off and both off. In a fight: the chat line, and once through the game's own menu. Let a fight start while the page and one of its questions are open, and change every setting: no "action blocked"
- [ ] 5.5 **Owner:** drag all four windows, press Reset Position and Cancel, then Reset: they stand where they stood at first. Type `/reload`, then log out and in: no old place comes back. Do it once with closed windows, and once with a small tracker
- [ ] 5.6 **Owner:** game at 200% with ours at Medium, and the other way round. The bag panel at Gigantic beside the bags: nothing is cut off
- [ ] 5.7 **Owner:** switch gold off with a running session and the history open, loot something, log out and in: no window, no line in the chat, no part in the tooltip at the minimap. Switch it on: the session is paused with the old amounts, and the page says "Your session is paused." beside the switch. Click Resume and Pause in the window beside the page: the note goes and comes back. The same with XP and a kill. **Can wait** until a character is one level below the highest: pause its XP session, close the XP window, and reach the highest level with the page open: the note is gone at once
- [ ] 5.8 **Owner:** open a question of the page: it stands above the options. Escape closes only the question. Change something and choose Defaults, then "All Settings" on a page of the game: ours is back to the start too. Close the options with the bags open: the game closes both
- [ ] 5.9 **Owner:** run the accessibility check of the `wow-addon-design` skill on the page and on the bag panel at Small and Gigantic
- [ ] 5.10 **Owner:** send screenshots of the page as it is at first, with a tracker off, and with one on that has a paused session, of both questions, and of the entry at the minimap in its three forms. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

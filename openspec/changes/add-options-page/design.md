## Context

`UI.lua` holds the bag panel, the parts that all windows share, the saved tables and the ways in. `Tracker.lua`, `XP.lua` and `History.lua` each build one window from it. There is no setting yet apart from Filter.

**How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html),** approved by the owner on 2026-12-24. This file does not repeat it. Client build 1.60.1. The sheet cites 71542; the current 71619 differs only in `version.txt` and `Blizzard_SettingsDefinitions_Shared/Network.lua`, and every line that the sheet cites was looked up there again. Nothing here was run in game.

Sources: UI, Docs, S, SP, SC, GS as in the sheet. TSM = UI `Blizzard_AccessibilityTemplates/TextSizeManager.lua`.

## Goals / Non-Goals

**Goals:**
- A setting that was never touched leaves every number, place and picture as it is. The tests of today prove it: their expected values stay.
- One place in the code for each setting. No list of settings, no classes, no events for each of them.
- `UI.lua` stays below Lua's limit of 200 locals.

**Non-Goals:**
- A way for later settings to register themselves. The page is written out by hand.
- Preparing anything for another addon.

## Decisions

**1. Two new files.**

| File | Place in the TOC | What |
|---|---|---|
| `Fonts.xml` | before `UI.lua` | the five fonts of our windows (decision 3) |
| `Options.lua` | last | the page with both previews, both questions, `ns.openOptions()` and `ns.drawOptions()` |

What `Options.lua` uses from `ns`: `ns.applyTextSize()`, `ns.getTextSize()`, `ns.getHighlight()`, `ns.createOverlay(parent)`, `ns.drawOverlay(overlay, quality, isCounted)`, `ns.createRow`, `ns.switchTracker(isOn)`, `ns.switchXP(isOn)`, `ns.getGoldStatus()`, `ns.getXPStatus()`, `ns.hasMovedWindow()`, `ns.resetPlaces()`, `ns.sizes`. It writes `BaggregateDB` itself, as `Tracker.lua` does with the history. `UI.lua` uses only `ns.openOptions()` and `ns.drawOptions()` from it, when the player clicks and when a session changes, so after all files have loaded.

**2. How much room `UI.lua` has.** The limit of 200 is not for the file but for each place in it: what counts are the locals above that place which are still alive. Today there are 198 at the end of the file, but 199 inside the `do ... end` block of the entry at the minimap, because its own three count while it is open. Tried by adding locals at every place between two parts of the file:

| More locals that stay alive | Today | After this change, measured on the built file |
|---|---|---|
| declared above or in the block of the minimap | 1 | 2 |
| declared below it | 2 | 4 |

This change removes two at file level: `HALF_SCALED` (task 1.2) and `createOverlay`, which becomes an `ns.` function (task 2.2). The block of the minimap gets a fourth of its own, `getTarget` (task 3.5). So there are 196 at the end of the file and 198 inside that block.
- A new `do ... end` block counts the same way while it is open, and costs nothing below its `end`. After the two are gone, one beside `ns.getTitleHeight` or beside the highlight has room for more than 50 locals, one right above the block of the minimap for 6.
- **This change needs no new local at file level.** What other parts or files call are `ns.` functions. The six sizes and the font heights stand in one block with `ns.scale`, the four words in one with `ns.getHighlight`. The two lines for the command are one text with a gap for the name, inside the function of the command.
- So every group stays inside: 1 ends with one local less at file level than today, 2 and 3 with two, and 3 adds the one in the block of the minimap. `tests/toc_test.lua` compiles every file with LuaJIT, which has the same limit, and fails otherwise.

### Text size

**3. Fonts of our own, because the game's follow its Text Scale by themselves.**
Our windows use five fonts `UserScaledFont...`. The game changes their height itself for every Text Scale (TSM:52-61), so with them no window of ours can have another size. They are shared by the whole interface, so we must not change them either.
`Fonts.xml` defines `BaggregateFontNormal`, `BaggregateFontHighlight`, `BaggregateFontHighlightSmall`, `BaggregateFontDisable` and `BaggregateFontNumber`. Each inherits the game font that its present one inherits (`GameFontNormal`, `GameFontHighlight`, `GameFontHighlightSmall`, `GameFontDisable`, `NumberFontNormalRight`), in the way the game defines its own (UI `Blizzard_Fonts_Shared/Shared/FontStyles.xml:444-461`), only without `canBeUserScaled`. So color, shadow and the letters of every language are the same, and the game leaves them alone (TSM:19-30).
Their heights are read once at load, before anything changes them, with `GetFontInfo(name)`: fields `height` and `fontObject` (Docs`FontDocumentation.lua:26`, used so in TSM:25-27).
*Rejected:* `CreateFont` with `CopyFontObject` in Lua. No new file, but nothing confirms that it keeps the letters of Russian, Korean and Chinese.
*Rejected:* `SetFontHeight` on each text. Buttons and Filter put their font object back whenever they are switched off, on or pointed at, and the size would be gone.
*Rejected:* a scale for the windows. It moves every place and makes borders uneven, and the owner wants no window size.

**4. One function multiplies, one function tells.**
- `ns.scale(value, weight)`: `value` times the text size that counts, `weight` 0.5 for what grows half as fast, as in TSM:119-131. The size that counts is that of `BaggregateDB.textSize`, or `TextSizeManager:GetScale()` without a valid one. The six sizes are those of the sheet.
- It replaces all 13 calls of `TextSizeManager:GetScaledValue...` in `UI.lua` and `History.lua`. `ns.getNoteHeight` takes the read height of `BaggregateFontHighlightSmall` instead of `GetFontBaseHeight`. The five fonts replace the 21 places with a `UserScaledFont...`: 12 lines in `UI.lua`, one in `Tracker.lua`, 8 in `History.lua`. The fixed fonts `NumberFontNormalLarge`, `GameFontHighlight` and `GameFontHighlightOutline` get their height from us today already, at each measuring, and need nothing more.
- `ns.applyTextSize()`: gives the five fonts their height, then triggers `Baggregate.TextSize` with `EventRegistry:TriggerEvent`. The registry allows names it does not know (UI `Blizzard_SharedXMLBase/GlobalCallbackRegistry.lua:5`). The three registrations of today, bag panel, trackers and history, listen to that name instead of `TextSizeManager.OnTextScaleUpdated`, with the same functions and owners. So open windows follow as they do now, and closed ones are measured when they open.
- It runs when the saved tables are there (`onAddonLoaded`), when the game reports another Text Scale, and when the player chooses on the page. The game's event is registered in `onAddonLoaded` too, because it may come before the saved tables. Fonts first, then windows: with one function there is no other order.
- Never trigger the game's own event: other addons listen to it.
- Tooltips use fonts that follow no text size (same `FontStyles.xml:314, 317`), today as well. The boxes that ask are the game's.

### Settings

**5. What is saved.** Missing means the default. No default is written, no version field, nothing is deleted.

| Field | Values | Anything else |
|---|---|---|
| `BaggregateDB.opensWithBags` | `false` for off | on |
| `BaggregateDB.highlight` | `"strong"`, `"frame"`, `"dark"`, `"off"` | Glow |
| `BaggregateDB.textSize` | `"small"`, `"medium"`, `"large"`, `"extraLarge"`, `"huge"`, `"gigantic"` | same as the game |
| `BaggregateCharacterDB.trackerWindow.isOff`, `.xpWindow.isOff` | `true` for off | on |

- `ns.getHighlight()` and `ns.getTextSize()` return the word, or nil for the default and for anything unknown. Words and not numbers, because 1.1429 may not come back from the file as the same number.
- `isOff` stands in the table that each tracker has already (`window.state`, decision 5 of `minimize-trackers`). It comes with it at login, and a damaged table counts as on, like the rest of it.
- v0.0.5-alpha ignores all of it and keeps it. There a tracker that is off here opens and counts. Back here it is off again, see decision 8.

*Rejected:* `Settings.RegisterAddOnSetting`. It belongs to the game's list page and writes the default into our table (S`Blizzard_Setting.lua:398-435`), so a later default would never reach anyone.

**6. Open with the bags.** Only `followBags` changes: when the first bag opens, it shows the panel only if this is on. When the last one closes, it hides the panel either way. A panel that is already open by command stays and moves beside the bags, as today. Choosing changes nothing until bags open or close.

**7. One way to draw a slot, for the bags and for the preview.**
- `ns.createOverlay(parent)` returns a frame with all textures that the looks need. `ns.drawOverlay(overlay, quality, isCounted)` shows those of the present look (sheet, "Highlight looks") and hides the others every time, because overlays are reused. With "off" it hides the overlay.
- For the bags `highlight` creates them on `UIParent`, makes each one a child of the bag window whose slot it covers, and keeps them in `overlays`. They have no strata of their own. Until commit e811ff3 of 2026-12-25 they stayed children of `UIParent` with the strata `MEDIUM` and lay behind the bags, see decision 1 of `highlight-bag-items`. Those of the preview are children of its slots and never come into that list, or `clearHighlight` would hide them.
- With "off", `highlight` returns before it looks at the bags. So there is no tooltip either, while `pointAt` has already lit row and bar.

**8. A tracker is switched off by its own window.**
`ns.connectWindow` gets one more argument and one more return value:

```lua
ns.toggleTracker, ns.switchTracker = ns.connectWindow(tracker, ns.goldButton, measureAndDraw, writeDetails, stop)
```

`stop`: pauses the session if it runs, exactly as the button Pause does, without its sound. The click handler and `stop` share that code. XP first gives waiting XP to Other and drops waiting names (`ns.settleXP(session)`), then pauses, then `listen()`. Gold pauses, `listen()`, and closes the history with a new `ns.closeHistory()` in `History.lua`, a plain `Hide`, whose `OnHide` closes the question about deleting.
`switch(isOn)` does nothing if it is so already. Otherwise:

| Off | On |
|---|---|
| `state.isOff = true` | `state.isOff = nil` |
| `stop()`, then `window:Hide()`. Not `toggle`: `isOpen`, `isSmall` and `top` have to stay | if `state.isOpen`: `window:Show()` and `ns.placeWindow(window)` |
| hide the button on the bag panel | show it |

Then it arranges the buttons: gold hangs in the right corner while XP is hidden, else beside XP as today. `measureAnew` counts only the buttons that are shown, without the gap after the marks if there is none, and an open panel is measured and drawn again.

What this leaves for the rest:
- **Tick, light, tooltip** end with `OnHide`, as today.
- **Loot waiting for its price** still listens for that price, as in every paused session, and counts once. New loot is not listened to.
- **XP** that comes while the tracker is off: neither event nor window is there. At Resume a reading is taken before the session runs, as today, so it does not count, also over a new level.
- **Login and `/reload`** (`openSaved`): the session is taken over as today. `ns.openAsLeft` hides the button and does not show the window if `isOff`. Then `openSaved` calls `stop` if `isOff`, for a session that v0.0.5-alpha has left running before a `/reload`.
- **The first login of a character** saves `isOpen` as today. Nothing is off then.
- **The history** has one way in, the button in the gold tracker. It is gone with the window.

*Rejected:* ending the session and saving it to the history. The owner wants it paused and kept.

**9. Who asks whether a tracker is on.** Both statuses get the field `isOff`.
- `tellPaused` leaves out a tracker that is off.
- `/baggregate tracker` and `xp` write the line of the sheet instead of calling `toggle`.
- The entry at the minimap writes only the parts of the trackers that are on. Left, or any button but the right one: gold, else XP, else what `/baggregate` does, without a sound as there. Right: `ns.openOptions()`. The words of the green lines are in the sheet.
- The page draws switches and notes from them. Off: the notes of the sheet. On: "Your session is paused." if `isPaused` and not `isHighest`, which is what `tellPaused` asks as well. Gold has no `isHighest`, so one condition serves both. No field remembers why a session is paused.
- **An open page hears of it from `ns.drawSession`,** which ends with `ns.drawOptions()`. Both trackers call it for every Start, Pause, Resume and Reset and at the highest level, always after the session has changed. Those clicks need a visible window. While it is closed, `ns.drawSession` does not run, and two things can still change the note: the switch, after which the page draws itself, and the highest level.
- **For the highest level the page itself listens to `PLAYER_LEVEL_CHANGED`** while it is shown. If the player has paused the XP session and closed its window, `XP.lua` listens to no level, and "Your session is paused." would stay beside the switch, although Resume does nothing any more. A running session that stops there has no note before and gets none.

*Rejected:* a look every second while the page is open. It would come late and run for nothing nearly always.

**10. Reset Position.** `ns.resetPlaces()`, in this order:
1. `panelSide` and `panelPlace` of `BaggregateDB` to nil.
2. For all three windows in `movableWindows`, open or not: `SetUserPlaced(false)` (Docs`SimpleFrameAPIDocumentation.lua:1508`). All three are movable, which the call needs. The game does the same when it does not want its own window to come back where it was dragged (UI `Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:1397`, UI `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:620`).
3. The open ones also lose their anchors (`ClearAllPoints`), so that none is in the way of another at its old place: a frame without a place is skipped by `findPlace` already.
4. `place(true)` for an open bag panel, because the others go past it.
5. `ns.placeWindow` for the open ones: gold, XP, then the history, beside the gold tracker if that is open, as from its button. The trackers are the windows with `state`, gold is the first of them.

Closed windows get their place at the next opening, as every window that was never dragged. `ns.placeWindow` also clears `state.top`. Form and open or closed stay.
`ns.hasMovedWindow()` is true if `chosenSide()` or `chosenPlace()` finds something or one of the three `IsUserPlaced()`. The page asks when it opens, after a reset, and when the mouse comes onto that row or button, because a window can be dragged beside the options. The button has `SetMotionScriptsWhileDisabled(true)` (Docs`SimpleButtonAPIDocumentation.lua:403`), so that it can say why it is gray.

### The page

**11. One frame, built once when the file loads, drawn from the saved tables when it is shown.**
- Registered at load as in the sheet. The game gives the frame parent and size and shows it (SP.lua:948-968), so it starts hidden, without size.
- The numbers, parts and texts are those of the sheet. The client's words come from its global strings.
- One function, `ns.drawOptions()`, sets switches, notes, lists, the button and both previews, and does nothing while the page is not visible. It runs in `OnShow`, after each choice, after Reset Position and Defaults, and after every change of a session (decision 9). Only while the page is shown, it also runs at `ColorManager.OnColorDataUpdated` and at `colorblindMode`, with the page as owner, and at `PLAYER_LEVEL_CHANGED`. `OnShow` registers these three and `OnHide` takes them back: a hidden page draws nothing, and `OnShow` sets everything anew.
- The lists get `SetupMenu` in `OnShow`, not at load and without a `GenerateMenu()`: it generates the menu by itself and asks at once what is chosen (UI `Blizzard_Menu/DropdownButton.lua:237-264`), and while the files load there is no `BaggregateDB` yet.
- `ns.drawOptions()` calls `SignalUpdate()` on both lists, so after each choice and after Defaults. After a click on an arrow the game's template changes only the text of the list (same file, `:341-350, 381-389`), and the arrows would stay as they were: none would go gray at an end of the list.
- `SettingsCheckboxTemplate` brings picture and tooltip but no sound: the game plays it one level higher (SC.lua:656-663). So the page plays the same two. The arrows and lists bring theirs.
- The row of the text preview comes from `ns.createRow({ content = box }, name, { "amount" })`. It has our fonts, so it follows without help.
- Tooltips with `SettingsTooltip` and `Settings.InitTooltip` (S`Blizzard_Settings.lua:289`), as every page of the game does. `ns.addTooltip` writes into `GameTooltip`, so it is not used here.

**12. Two questions, one function each.**
`StaticPopupDialogs.BAGGREGATE_RESET_POSITION` calls `ns.resetPlaces()`, `BAGGREGATE_DEFAULTS` calls the same function as `page.OnDefault`. Flags and texts are in the sheet, the form is that of `BAGGREGATE_DELETE_SESSION` in `History.lua`. `OnAccept` returns nothing, because a returned value would keep the box open. Each button hides the box of the other before it asks. `OnHide` of the page hides both.
Defaults: the three account fields to nil, `ns.applyTextSize()`, both trackers on, `ns.drawOptions()`. The game calls `OnDefault` also while another page is shown (SP.lua:600).

**13. `ns.openOptions()` asks `InCombatLockdown()` first** and writes the chat line with `ChatFrameUtil.DisplaySystemMessageInPrimary`, else `Settings.OpenToCategory(category:GetID())`. Filter gets `menu:CreateDivider()` and `menu:CreateButton(OPTIONS, ns.openOptions)` after the six qualities. It takes `fitEntry` like them, because a button has the same `fontString` (UI `Blizzard_Menu/MenuTemplates.lua:305-310`). It returns nothing, and a button without an answer closes the menu, unlike a checkbox (same file, `:380`).

## Two things at once

| What meets | What holds |
|---|---|
| Both trackers off, bag panel open | Filter alone. The panel is as wide as its rows and number need, at least 252 |
| A tracker goes off while an item waits for its price | Counted once when it comes. The entry and the chat do not show it, the window does after switching on |
| A tracker goes off in the first second after XP came | That XP is in Other. A message that names it later is not listened to any more |
| Reset Position with a tracker off | Its old place is forgotten too, and it opens at the first place when it is switched on |
| Defaults with a tracker off that was open | It opens, paused, where it was. Other windows stay |
| Our Text Size chosen, the game's changes | Fonts and windows are set again to ours, so nothing changes |
| Panel open by command, "Open with the bags" off, bags open and close | The panel moves beside them and closes with the last |
| Fight starts with the page open | Page, questions and settings go on. Nothing of ours is protected |
| Page open, a session is paused or resumed in the window beside it | The note comes or goes with the click |
| XP tracker on, session stopped at the highest level | No note and no chat line. Its window says "Max Level" |
| Page open, the player drags a tracker beside it | The gray button wakes up when the mouse comes to it |
| Highlight changed while a bag is open | Counts at the next pointing at a row. The mouse cannot be on the page and on a row |

## Where the sheet needs a word

- **One more note beside a tracker's box:** "Your session is paused.", while the tracker is on and its session is paused. The owner asked for it on 2026-12-25, after the sheet was approved, so neither the sheet nor the mockup has it. Place, font and color are those of the other notes in the sheet: from 286, `GameFontHighlightSmall` 10, white. It is shorter than each of them, so it fits.
- **"Filter does not move":** it keeps its place at the left end of the panel. Beside the bags the panel hangs on its right edge, so when it gets narrower without a button, its left edge and Filter with it come closer to the bags.
- **"In a fight":** the call is blocked for addons only. The game's own menu should still open its options, with our page in them [concluded], so the page has to work in a fight.
- **"Whether the bags stay open behind the options"** (its last point 10): opening closes nothing. The options have no `area`, so the game only shows them (UI `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:890-894`). Closing them runs what Escape runs (SP.lua:295-303): it closes the bags and every window in `UISpecialFrames`, which is the bag panel and the history, or opens the game's menu if nothing was open (same file, `:1175-1194`). It does so for every page, and we do not work against it.

## Shape of the code

| File | What changes |
|---|---|
| `UI.lua` | `ns.scale`, `ns.applyTextSize`, the font names; `ns.createOverlay`, `ns.drawOverlay`, `highlight`; `followBags`; `ns.connectWindow`, `ns.openAsLeft`, `ns.drawSession`, buttons of the panel, `measureAnew`; `tellPaused`, the entry at the minimap, the command, the menu; `ns.resetPlaces`, `ns.hasMovedWindow` |
| `Tracker.lua`, `XP.lua` | `stop`, the status, `openSaved`, in `Tracker.lua` also the font name |
| `History.lua` | `ns.closeHistory`, `ns.scale`, the font names |
| `Options.lua`, `Fonts.xml`, `Baggregate.toc`, `.luacheckrc` | new, or new names |

## Tests

- **Nothing changes without a setting:** in group 1 and 2 no expected value of an existing test changes, only names of fonts and what stands in for the game. In group 3 those about the right-click do.
- `tests/own_frames.lua` gets a stand-in for `GetFontInfo` that reads the names from `Fonts.xml`. So a font that is missing there, or misspelled in a Lua file, stops every test. `EventRegistry` there and in the tests learns `TriggerEvent`. `readToc` gives only the Lua files, and `tests/toc_test.lua` asks of a listed `.xml` only that it is there, and of one in the root that it is listed.
- The page is tested in the new `tests/options_test.lua`, which loads every file of the TOC but `Bags.lua`, as `tests/history_test.lua` does. The other tests that load the files of the TOC load `Options.lua` as well. What it needs of the game comes from one function in `own_frames.lua`, like `newXPGlobals` for XP.
- The question of the page needs the stand-in for `StaticPopup_Show`, which knows only the question of the history today.

## Risks / Trade-offs

- [The client may not accept our fonts as expected, and then no window has text] → the first check in the game, 5.1. It can be done as soon as group 1 is built. If it fails: `CreateFont` with `CopyFontObject`, and the owner looks at the letters of another language.
- [`SetUserPlaced(false)` may not keep the client from bringing an old place back at login] → 5.5. If it fails: a mark for each window in `BaggregateCharacterDB`, set by Reset Position and removed by the next drag, that repeats the call after login.
- [The lists with arrows may trouble the controller UI, as others report for pages of addons] → 5.3. If it fails, the designer decides on another part.
- [`UI.lua` reaches 200 locals] → decision 2, with the room that is left.
- [`isOff` of a tracker lies in the table of its window] → a table that is damaged loses both. It switches the tracker on, which is seen at once.

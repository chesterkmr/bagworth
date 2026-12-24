## Context

Both trackers are built by `ns.createSessionWindow` and `ns.connectWindow` in `UI.lua`. `Tracker.lua` and `XP.lua` measure, draw and count. After a login or `/reload` each opens its window itself if there is a session (`openSaved`).

**How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html),** approved by the owner on 2026-12-24. This file does not repeat it. Where it departs from the sheet, a section below says so. Client build 1.60.1 (71542). Nothing here was run in game.

The plan was compared with the code as group 2 of `move-bag-panel` left it. Groups 3 and 4 of that change come first. They touch the bag panel and the texts, not the parts used here. Functions are named, not numbered, because lines move.

Sources:
- UI: `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`
- Docs: UI `Blizzard_APIDocumentationGenerated/`
- SUP, TM, TT, AC, GS: as in the sheet

## Goals / Non-Goals

**Goals:**
- One frame per tracker with two forms. Nothing is measured, drawn or counted twice.
- One table per tracker says what comes back, and it is written at the click, not at logout.
- Places of dragged windows, sessions and settings from v0.0.4-alpha stay.

**Non-Goals:**
- Saving the places of the windows ourselves. That stays the open question of 9.1 in `track-earnings`.
- Making the small form usable for the history or the bag panel.

## Decisions

### The place

**1. Upper edges in line.**
In `findPlace` the walk takes over the upper edge of our other window instead of the lower one, held on the screen before the next look as today. Everything else stays: start in the middle of the height, past our windows, the bags and the panel, the second walk to the right, the last resort before the bags.
Compared outside the game with the tests' stand-ins, today's rule against the new one, with the same random layouts: four screens from 1024 by 768 to 1920 by 1080, text at 100 and 200%, the game's own bags or bags moved anywhere, with and without the panel, trackers dragged or not.

| Windows that were never dragged | Today | New |
|---|---|---|
| Over bags or panel, the game's own bags, 26,225 windows | 2,891 | 2,924 |
| Over bags or panel, moved bags, 26,387 windows | 3,834 | 3,835 |
| Of these with a free place in their line on the way | 0 | 0 |
| Not completely on the screen | 0 | 0 |
| The game's own bags, 100% text, 1365 by 768 and larger: over bags or panel | 0 | 0 |

So a window lies over the bags as often as before, and only where its way has no free place: with the game's own bags on a screen of 1024 by 768, and at 200% on 1365 by 768. Our own windows lie over each other a little more often without room (4,876 instead of 4,680 of 26,225), because they stand lower, where bags and panel are.
*Rejected:* a second walk with the lower edges when the first finds no place. It would put the numbers on two lines again, for one layout in a thousand.

**2. A small window is placed as if it were large.**
`ns.layOutBottom` keeps the height of the large form in a field, `window.fullHeight`, and `findPlace` goes by it. The history has no such field, so its own height counts. Other windows are seen with their real edges.
So a tracker that was never dragged never has to move when it grows. On its line two never-dragged trackers stand side by side in every mix of forms.
*Rejected:* placing it by its real height. The small gold tracker would open 85 lower than the large one, the XP tracker 124.5, so the numbers would not stand on one line, and Maximize could grow into the bags.

**3. The corner stays, and the place of the small window is remembered, not the distance.**
At a click on the arrow, in this order:
1. Read the left edge and the wanted upper edge: `wanted = state.top or math.max(window:GetTop(), window:GetHeight())`. Before the size changes, because the client may already push the window up when it grows. The height counts, because a large window let go below the lower edge is seen with its upper edge at its own height, while `GetTop()` may still tell the lower one where it was let go. The small window would then drop by as much.
2. Set the form, lay out, draw.
3. Anchor the window at `left` and `math.max(wanted, height)`, which moves it up only as far as needed. Not with `ns.moveTo`: it would move a window at the right edge to the left for good once a larger text has made it wider.
4. Keep `wanted` in `state.top` if the window now stands higher than that, else clear it.
5. `Raise()`.

**Another Text Size changes the height too, so steps 1, 3 and 4 also run for it**, and at every opening but the first after a login, because the Text Size may have changed while the window was closed. Without them a window at the lower edge stayed as high as the larger text had pushed it, or Minimize went to that place. Here step 3 runs only if `state.top` was already kept; otherwise the corner that the layout holds stays, as in v0.0.4-alpha.
`state.top` is also cleared when a drag ends and when `ns.placeWindow` finds a place for a window that was never dragged. Closing and opening keep it.
Tried in a throwaway copy with the tests' stand-ins: a window dragged small to the lower edge and to the lower right corner, both ways, with 200% in between, with a drag in between, closed and opened in between. The upper edge came back to the unit each time, and after the drag the new corner stayed. The left edge came back too, but 200% was tried away from the right edge only.
**The left edge is not remembered.** At the right edge a larger text makes both forms wider, so the window moves in to the left. If `GetLeft()` then tells the held edge, it stays there when the text gets smaller. That is so today.
*Rejected:* the distance, as in the sheet. With another Text Size in between, the window has moved by another distance than the one remembered. And it is not known whether `GetTop()` tells the pushed or the wanted edge while the client holds a window on the screen. The sheet names the place as its fallback.

**4. Nothing else about places changes.**
`ns.holdCorner` still ends every layout. The first layout after a login fits the size first and reads the corner then, because it is not known at which corner the client restores a dragged window. So the form has to be known before `Show()`. A window dragged with v0.0.4-alpha comes back large at its place, and Minimize keeps its upper left corner.

### What is kept

**5. One table per tracker and character, in `BaggregateCharacterDB`: `trackerWindow` and `xpWindow`.**

```lua
{ isOpen = true, isSmall = true, top = 84 } -- top: decision 3, usually missing
```

- `window.state` is that table. Only the two trackers have one, so `ns.placeWindow` has to do without it for the history. It starts as an empty one when the file loads, so nothing has to ask whether it is there, and `openSaved` puts the saved one in its place.
- Written where the player acts: `toggle` (button, X, command, minimap), the arrow, the end of a drag. `isOpen` and `isSmall` never in `OnShow` or `OnHide`, because Alt+Z hides the windows too. `top` is also written at an opening and at another Text Size (`measureInPlace`, decision 3).
- **Missing or no table:** the first login of this character with this version. `isOpen` is then whether a usable session was found, the rest is empty, and the table is saved at once. So the window opens by itself for the last time.
- `isOpen` and `isSmall` count as yes or no, whatever they hold. `top` counts only as a number.
- Older versions ignore both fields. No version field, no migration.

*Rejected:* one table for both windows or for all characters. Characters play differently, and the owner wants it per character.

**6. `openSaved` takes over the session as today, and then the window.**
On `PLAYER_ENTERING_WORLD` with `isInitialLogin` or `isReloadingUi` (Docs`SystemDocumentation.lua:136`):

| Saved | Window |
|---|---|
| No table, usable session | open, large |
| No table, no session or a damaged one | closed |
| Table | as in it, with or without a session, at level 60 too |

Opening goes as today: set the arrow to the saved form, `Show()`, `ns.placeWindow`. No sound. A closed window is neither laid out nor placed. Any other loading screen changes nothing.
A running session after `/reload` counts on behind a closed window, as it does today when the player closes it.

**7. The chat line: one function in `UI.lua`, three seconds after the login.**
The frame that waits for `ADDON_LOADED` also hears `PLAYER_ENTERING_WORLD`. Only with `isInitialLogin` it calls `C_Timer.After(3, ...)`. When the time is up, it asks both trackers (decision 11) and prints one line for those whose session is paused, whose window is closed, and which are not at the highest level.
- **Never twice:** the event has that mark once per login, the timer runs once, and one function writes for both.
- **Never wrong:** asked at that moment, not before. If the player has opened or reset it by then, nothing is said.
- **After the game's lines:** the game uses the same event and the same three seconds for a message of its own (UI `Blizzard_ChatFrameBase/Mainline/ChatFrameOverrides.lua:98-102`). The message of the day of a guild comes with an event of the server (same file, `:129-139`), so nothing can promise that it is first. If it is later, both lines are there in the other order.
- Printed with `ChatFrameUtil.DisplaySystemMessageInPrimary` (UI `Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:297`).

*Rejected:* at the event, as the sheet tries first. `Tracker.lua` and `XP.lua` may hear it later than `UI.lua`, and the game's own lines come after it.
*Rejected:* waiting for the guild's message. It never comes without a guild.

### The small form

**8. A frame for everything below the clock.**
`ns.createSessionWindow` makes `window.body`, a frame that covers `window.content`. Bar box, note, divider, rows and the red buttons become its children and keep their anchors. The small form hides `body` and shows a second frame, `window.smallBody`, with the play button and the word "Paused". Title, light, number and clock stay where they are. A long "Max Level" in place of the time is not measured for the small form: the longest of the client's languages, Russian, fits beside the button.
- `ns.createBarBox`, `ns.createRow` and `ns.createButton` take `window.body or window.content`, so the bag panel stays as it is.
- `ns.layOutTop` and `ns.layOutBottom` lay out both forms at every measuring, and `ns.layOutBottom` ends with the height of the present one: that of the sheet, at least 80 (`ns.fitWindow` calls `NineSliceUtil.UpdateCornerCropping`).
- `measureAndDraw` runs at every switch, so nothing old is left and no motion goes on.
- Texts and bars in the hidden `body` are drawn as before. That costs a few `SetText` calls and saves a second way to draw. Flashes start there too and cannot be seen. The next `draw()` ends them.

*Rejected:* hiding the parts one by one. The rows of XP and gold differ, and the bars show and hide themselves while drawing.
*Rejected:* a second window. It would have a place, a drag and an X of its own.

**9. The arrow is the game's template with its two callbacks.**
`MaximizeMinimizeButtonFrameTemplate` (SUP.xml:1070-1105, SUP.lua:672-745). The callbacks do decision 3. Its own sound comes with the click. `Minimize(nil, true)` and `Maximize(nil, true)` set the picture without callback and without sound, which is what `openSaved` uses. No CVar.
In the callback the picture has not changed yet (SUP.lua:707-737), so nothing there may ask the template for the form. `state.isSmall` is the only truth.
The template calls nothing that is protected, and our windows are not protected either. So a click in a fight should work, which is concluded and checked by the owner.

**10. The play button runs what the red button runs.**
One function per tracker, today the handler of `mainButton`, for both buttons. `ns.drawSession` sets picture and "Paused" beside the text of the red button. XP also disables both at the highest level, and the word there is "Max Level", with the clock hidden.
The History button is in `body`, so the history can be opened only from the large gold tracker. There is no other way to it, and this change adds none (sheet, "Parts"). One that is already open stays.
While the client does not know the level yet, the click does nothing, as Start and Resume today.

### What it tells

**11. Each tracker answers one question for the chat line and the entry.**
`ns.getGoldStatus()` and `ns.getXPStatus()` return the state of the session and of the window. Only `number` and `notes` are texts:

```lua
{ isOpen, hasSession, isPaused, isHighest, number, seconds, notes } -- number: nil for "--". notes: decision 14, only gold
```

`UI.lua` makes the chat line and the tooltip of the entry from them. XP first lets waiting XP settle (`ns.settleXP`), as its tick does, because behind a closed window nothing ticks. Neither needs a visible window.

**12. One helper for the new tooltips, in `UI.lua`.**
`ns.addTooltip(frame, anchor, write, isNeeded)`: on `OnEnter` it sets the owner, calls `write` and shows the tooltip. `isNeeded` may be left out. It returns whether there is anything to say, and is asked before the tooltip is taken: taking it first would remove one of someone else for nothing, such as at the large window. The large window and a disabled play button say nothing. The same function is the field `UpdateTooltip` of our own frame, which the game calls every 0.2 seconds while that frame owns the tooltip (UI `Blizzard_GameTooltip/Mainline/GameTooltip.lua:444-462`). So an arriving price, a new level and Pause turning into Resume need nothing of their own. Hidden with `ns.hideTooltip` on `OnLeave` and `OnHide`.
Used for the X, both arrows, the play button and the small window. Hooked, because the templates may have handlers of their own. The arrows are the two buttons inside the template, `MaximizeButton` and `MinimizeButton`: they get the mouse, not the frame around them. For the small window `anchor` is a function, because its side depends on the place on the screen (sheet). Two columns come from `GameTooltip_AddColoredDoubleLine` (TT:180). The first line has the large font on both sides (UI `Blizzard_SharedXML/SharedTooltipTemplates.xml:12-13`).
A drag hides the last hint of ours in `ns.makeMovable`, whichever frame it belongs to, because the mouse can slip from the window onto the X before the drag begins. It comes back when the pointer leaves and returns.
Reset keeps its own handlers: it is approved, tested, and only its text would move.

**13. The notes of the gold tracker become a list.**
Today `drawAmounts` picks one of them. A function returns all that apply, in that order, and the large window writes the first. The tooltip writes all, then "Not counted in this language" or the loading note, or without a session what Reset did (`afterReset`) and "Not counted in this language" where only coins count, so that the player knows it before Start. So both forms cannot disagree.

### The entry at the minimap

**14. Three fields in the TOC and three global functions.**

```
## AddonCompartmentFunc: BaggregateMinimapClick
## AddonCompartmentFuncOnEnter: BaggregateMinimapEnter
## AddonCompartmentFuncOnLeave: BaggregateMinimapLeave
```

- The game reads them for every enabled addon at its first `PLAYER_ENTERING_WORLD` (AC:102-160). Name and icon are the `Title` and `IconTexture` that are there. There is nothing to register, update or remove. The list and its number are the game's.
- The click brings the addon's name and the mouse button (AC:127-129). "RightButton" is `ns.toggleXP()`, everything else `ns.toggleTracker()`. Those are the functions of the buttons on the bag panel, with their sounds, places and saved state.
- Pointing brings the name and the game's line of the list (AC:131-144), which only becomes the owner of the tooltip. **No field is set on it:** the game reuses these lines for other menus. So this tooltip is drawn once and does not follow the time.
- The game marks the call as insecure before it runs our function (AC:118-124), so nothing of ours can spread into the list or to other addons. We touch neither `AddonCompartmentFrame` nor its menu.
- The list closes with the click, and the game then runs `OnLeave` for its line (UI `Blizzard_Menu/Menu.lua:1735-1765`). The click hides our tooltip as well, if it still belongs to that line, which is kept in a local.
- `tests/toc_test.lua` skips lines that begin with `#`, so it needs no change. A new check calls the three names as the game does, read from the TOC.
- **What the gold number leaves out stands under it,** in white, one line each, only with a session: "Some loot could not be counted.", and what the large window writes under Items while something is missing there: "Not counted in this language" where only coins count, else `RETRIEVING_ITEM_INFO` while a looted item waits for its price (`session.waiting`, so also behind a closed window). `Tracker.lua` has these words and hands them over as `notes`. No new text.
- Full minutes are written by `formatMinutes` in `XP.lua`, which becomes `ns.formatMinutes`.

*Rejected:* `AddonCompartmentFrame:RegisterAddon`. It does the same and touches a frame of the game.
*Rejected:* a minimap button of our own or a library for it. The owner chose the game's list.

## Two things at once

| What meets | What holds |
|---|---|
| Loot, XP or a price while small | Number at once, no light. The tooltip follows within 0.2 seconds |
| Loot that the game hides, while small | No sign. The note is there on pointing (approved) |
| Highest level while small | The session stops as today. `drawState` shows "Max Level" and disables play |
| Reset, then Minimize | The tooltip says "No session" and what Reset did, until Start |
| Text Size or colorblind mode while small | The small form is measured again with the texts of both forms. The large one fits at Maximize |
| The same while closed | Measured at the next opening, as today |
| Maximize at the lower edge, then a larger Text Size | The client holds the window on the screen. Minimize goes back to `state.top` |
| A drag that ends because the window closes | `onMoved` runs as today and clears `state.top` |
| Alt+Z while small, or while pointing at it | The tooltip goes. State, form and place stay, also for a toggle by command meanwhile |
| Alt+Z before the chat line | `IsShown` still says that the window is open, so no line about it |
| The entry while the bag panel is dragged | With the mouse it cannot happen: the button is held for the drag. By command or macro the tracker opens beside the panel where it is at that moment. If the panel then lands on it, the panel covers it (point 10 of `move-bag-panel`) |
| Both trackers with a paused session, one open | The line names the closed one |
| Login into a fight | Showing, placing and printing are not protected |
| The history is open and the gold tracker is made small, or large again | The history stays open and where it is. X and Escape close it. Opening it again needs the large gold tracker |

## Where this departs from the sheet

- **"How far is remembered per window":** the place of the small window is (decision 3). The player sees the same, and with another Text Size in between the better result.
- **"Chat line [...] one second later" as the fallback:** three seconds from the start (decision 7).
- **"Kept [...] how far it was pushed up":** `top`, for the same reason.
- **Tooltip of the entry:** one more white line for gold while a price is loading or where only coins count (decision 14). Without it the number would look final. The sheet has only the line about loot that could not be counted.

The width of the small form is corrected in the sheet itself: it added the button to "Paused" instead of taking the larger one. XP would have been 324 wide at 200% instead of the approved 315.

## Shape of the code

| File | What changes |
|---|---|
| `UI.lua` | `findPlace`, `ns.placeWindow`, `ns.makeMovable` (hides the tooltip); `ns.createSessionWindow` with arrow, `body`, `smallBody`; `ns.layOutTop`, `ns.layOutBottom`, `ns.drawSession`, `ns.connectWindow` with the switch and the state; `ns.addTooltip`; chat line; the three global functions |
| `Tracker.lua`, `XP.lua` | the function of both start buttons, the lines of the small window's tooltip, the status, `openSaved`; `Tracker.lua` the list of notes, `XP.lua` "Max Level" in the small form |
| `Baggregate.toc`, `.luacheckrc` | three fields, new names |

## Other WoW functions used

| What | Source |
|---|---|
| `SetTitleOffsets` | UI `Blizzard_SharedXML/PortraitFrame.lua:25-28`, mixed into our template by `DefaultPanelMixin` (same file) |
| `C_Timer.After` | Docs`UITimerDocumentation.lua`, used in `Tracker.lua` today |
| `GameTooltip_AddHighlightLine`, `GameTooltip_AddBlankLineToTooltip`, `GameTooltip_AddInstructionLine` | TT:150, TT:124, TT:154 |
| `SetNormalTexture`, `SetPushedTexture`, `SetDisabledTexture`, `SetHighlightTexture` | Docs`SimpleButtonAPIDocumentation.lua` |

## Tests

- Group 1 changes expected values on purpose. A trial in a throwaway copy showed which: 2 comparisons in `tests/xp_test.lua`, 3 in `tests/tracker_test.lua`, and most places in `tests/history_test.lua`. All others kept their values, those of `tests/panel_test.lua` too. Task 1.1 lists the new ones.
- `window.body` moves rows, bar and red buttons one level down. The finders in the tests that ask for `window.content` as the parent need `window.body` for them. Clock and number stay in `content`.
- `standIns.newTooltip` learns two columns, white lines and gaps. `C_Timer.After` gets a stand-in with a time in the tests that log in.
- "Paused" is there twice from group 3 on, so `find("word in the bar")` in `tests/tracker_test.lua` has to ask for the parent as well.

## Risks / Trade-offs

- [The client may restore a dragged window at another corner, or save it wrongly while it is small or was never shown] → 7.3 checks both. If it fails, save the places ourselves, as decision 12 of `track-earnings` says, for all windows.
- [The other arrow may not get `OnEnter` under a resting mouse] → its hint then comes with the next movement. The sheet has a fallback.
- [The border at 84 high may look wrong] → the sheet has a fallback, and it is only a number.
- [A right-click may not arrive] → the sheet has a fallback. Then this plan is corrected first, because the texts name the right button.
- [The three global names could meet those of another addon] → all begin with `Baggregate`.

## Context

`followBags` in `UI.lua` opens and closes the bag panel with the bags, `ns.togglePanel` does it for `/baggregate` and the minimap, and Escape hides it through `UISpecialFrames`. Nothing on the screen does.

**How the button looks, where it stands and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** This file does not repeat it. Client build 1.60.1 (71619). Everything cited here was looked up in that build. Nothing was run in game.

Sources, below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`:
- CF: `Blizzard_UIPanels_Game/Mainline/ContainerFrame`, `.lua` unless said otherwise
- SN: `Blizzard_GamepadSmartNavigation/`
- Docs: `Blizzard_APIDocumentationGenerated/`
- W: the notes of `github.com/DomenikIrrgang/wowlua`, `docs/reference/api/notes/BAG_UPDATE.md`. The order of the events there is recorded on 1.60.1 (70425), except `BAG_CONTAINER_UPDATE` for a bag that is put on

"Tried" means tried in a throwaway copy of the repo with the tests of today.

## Goals / Non-Goals

**Goals:**
- Nothing is written to the game's windows: no field, no `parentKey`, no hook, no script.
- One function draws both buttons, and it asks the panel itself.
- With "Open with the bags" untouched and the panel never closed by hand, the panel does what it does today, except where no side has room.

**Non-Goals:**
- Remembering a click beyond the last bag.
- Making `ns.createSwitch` serve this button too. It is made of a template and a word, this one has neither.

## Decisions

### The button

**1. A file of its own, `BagButton.lua`, listed right after `UI.lua`.**
It uses `ns.togglePanel()`, `ns.addTooltip()` and the new field `ns.panel`, which `UI.lua` sets beside the line for `UISpecialFrames`. It costs `UI.lua` no local.
*Rejected:* a `do ... end` block in `UI.lua`. There is room for one, but `tests/highlight_test.lua` loads `UI.lua` and stops at any frame created inside a bag window. That ban stays whole only if the one exception lives elsewhere.

**2. Both buttons are created while the file loads, directly as children of the two windows.**
`CreateFrame("Button", nil, window)` for `ContainerFrameCombinedBags` and `ContainerFrame1`. Three facts make that safe:
- **The windows are there.** `Blizzard_UIPanels_Game` creates them with its XML (CF.xml:298, 313), and it does not load on demand. `UI.lua` reads the same names while it loads, and has since v0.0.1-alpha.
- **They are closed.** Both are `hidden="true"` (CF.xml:229, 313), and a bag opens only through a key, a click or an event of the running game. `/reload` builds them anew, so "with open bags" does not exist there either.
- **Our files cannot come later.** The TOC has no `LoadOnDemand`, and the game's addon list loads only addons with it without a reload (`Blizzard_AddOnList/AddonList.lua:560-606`).

So the hook of the controller navigation on `CreateFrame` finds no open window around the button and does nothing: `GetParentPanelInfo` returns at once without an active panel (SN`SmartNavigation.lua:260, 1032-1035, 1799`).
`ContainerFrame1` is always the backpack: only it can take bag 0, and it takes no other (CF:436-441, 2796-2798).
*Rejected:* creating them on `UIParent` and moving them with `SetParent`, as the overlays are. The overlays are created while bags are open. Here it would protect against nothing.
*Rejected:* creating them when the bags first open. That is the case the hook punishes.

**3. Level.** `SetFrameLevel` once, to the level of `window.CloseButton` plus 1. Reading a field of a window of the game is allowed. The button gets no strata. As a child it is raised with its window, by whatever number the client uses ("Window" in the skill `wow-addon-coding`).

**4. One function tells both buttons whether the panel is open.**

```
drawButton(button, isHeld)   -- art, place of the coin and gold frame, from ns.panel:IsShown()
drawAll()                    -- both
```

`drawAll` runs in `OnShow` and `OnHide` of the panel, with `HookScript`, so for the bags, the command, the minimap and Escape alike. `drawButton` runs in `OnShow`, `OnMouseDown` and `OnMouseUp` of each button. No other place sets the look, and no variable remembers it.
- `IsShown` and not `IsVisible`: while the interface is hidden the panel counts as shown, and that is what the player gets back.
- With the interface hidden, a change of the panel runs no `OnHide`. The buttons are out of sight then too, and their own `OnShow` draws them.
- `isHeld` is true only in `OnMouseDown` with the left button. A right-click changes nothing.
*Rejected:* the panel calling a function of this file, as `ns.drawSession` calls `ns.drawOptions`. `tests/highlight_test.lua` loads `UI.lua` without this file.

**5. A click** calls `ns.togglePanel()`, then plays `IG_MAINMENU_OPTION_CHECKBOX_ON` or `IG_MAINMENU_QUIT` by what the panel is now, then writes the tooltip anew if it belongs to the button (`GameTooltip:IsOwned`, `button.UpdateTooltip`). `RegisterForClicks` is not needed: a button takes only the left click unless told otherwise.
It calls nothing of the game's bags. The button takes the mouse, so the window below gets no click.

**6. The tooltip** comes from `ns.addTooltip`, after the button has its own `OnShow`. The anchor is a function: `SetOwner(button, "ANCHOR_NONE")` and `SetPoint`, place and lines as in the sheet.

**7. Controller: `SmartNavigation_MarkFrameIgnored(button)`, once for each button, unless a fight is going on.**
- It is always there: `Blizzard_GamepadSmartNavigation` has neither `LoadOnDemand` nor a condition in its TOC, also with the interface for controllers switched off, and the game's own menus call it without asking (`Blizzard_Menu/MenuTemplates.lua:299`). So no guard for a missing function. Without that interface nobody reads the mark.
- It writes the mark through secure code (SN`SecureHelper.lua:47-79, 144-157`). Setting the field `smartNavigationIgnored` ourselves would taint what the navigation reads.
- **In a fight it is refused,** and the game writes "blocked" into the chat (SN`SecureHelper.lua:26-28, 77`, `Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:317`). That would meet everyone who types `/reload` in a fight. So the same question comes first that the game asks there: `C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat)`. If it says yes, the mark is left out until the next login or `/reload`. Until then the coin is a column of its own in the grid of the bags (SN`SmartNavigation.lua:1332-1390`), so each step to the side across it lands on it. `bughunter` ran the game's own `UpdateGrid` for this. From the coin the next step goes to the lowest slot of the next column (`:1415-1460`, read, not run).
*Rejected:* `InCombatLockdown()`. Whether it says the same while files load is not known.
*Rejected:* catching up when the fight ends. An event and a list for a controller player who reloads in a fight.

### The panel

**8. The panel stays as it was left while the game reopens the bags.**
The game's layout function runs, and with it `followBags`, whenever a window closes (CF:785, 808) or opens (CF:1295-1314; the combined window also in its `OnShow`, before it is raised, CF:2857-2860). In one go this happens:

| What the player does | What the game does |
|---|---|
| Switches between combined and separate bags | One call: `CloseAllBags()` hides one window after the other, each with a layout. Then `OpenBag` for each bag that was open (CF:2474-2499) |
| Puts on a bag, with combined bags | One call at `BAG_CONTAINER_UPDATE`: hides the window, then opens it (CF:2502-2534). With separate bags it closes nothing (CF:2503) |
| Takes off or replaces a bag | Two events. `BAG_CLOSED` hides the window that shows this bag, which is the only one with combined bags, and notes it (CF:594-596, 2536-2547). `BAG_CONTAINER_UPDATE` opens what is noted and still has slots. W has them in this order, with `BAG_UPDATE` between them and `BAG_UPDATE_DELAYED` at the end of the same frame. It has not recorded `BAG_CONTAINER_UPDATE` for a bag that is put on, so for a replaced bag this is concluded |

At the first layout without a bag nothing tells whether the bags come back. So the panel hides at once, as today, and `followBags` keeps in one new local, `leftOpen`, whether it was shown:

```
the last bag closes      leftOpen = panel:IsShown(), then panel:Hide()
the first bag opens      show it if leftOpen is true, or if it is nil and the option is on
the next frame           leftOpen = nil, at the end of what queueLook calls back
```

Every layout already queues that look on the next frame, so there is no new timer. Within one frame nothing is painted, so the player sees no blink. Tried with the option on and off and the panel open and closed: right in all four, and so is a normal closing and opening afterwards.
- Opened again, the panel runs its `OnShow` as at any opening: it scans the bags and looks for its side in the same frame, and neither the light behind the total nor the bar moves. A drag has ended, as `move-bag-panel` has it.
- **When the player closes the bags,** nothing has changed: the panel is gone with the last layout, also in a fight.
*Rejected:* waiting a frame before hiding. The panel would outlive the bags.
*Rejected:* comparing `GetTime()` at closing and opening. Only the wiki says that it stands still within a frame, and the look is there anyway.
*Rejected for now:* reading the game's own note, `ContainerFrameSettingsManager.checkReopenBags`. It is an inner matter of the game. It is the way out if check 4.3 shows that the two events of the third row come in different frames: then `leftOpen` has to live until that note is empty.

**9. When the interface is hidden with the bags open, no bag has closed.**
It can be hidden in two ways:
- **With the game's own key.** It calls `CloseAllWindows` before it hides anything (`Blizzard_FrameXML/Bindings_Camelot.xml:1310-1318`), and that begins with `CloseAllBags` (`Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1174-1176`). So the panel closes with the last bag, as at any closing, and the option decides at the next opening. Nothing in this decision is about the key.
- **By something else, with the bags open,** for example a movie, which only hides `UIParent` and shows it again (`Blizzard_FrameXML/MovieFrame.lua:59-75`). That is read in the source, not seen, and there is no practical check for it in the game.

The rest is about the second way. Until now every bag window that disappeared with the interface ran its `OnHide` and so a layout, `followBags` saw no visible bag and hid the panel for good. When the interface came back, the combined window laid out again and the option decided. Separate bags do not (CF:811-838), and the panel stayed away. Both break "until the bags close".
So `followBags` returns at once while `UIParent:IsShown()` is false. The panel stays shown below the hidden `UIParent` and comes back with it.
The game may close the bags meanwhile, and a window that is out of sight runs no `OnHide`. So `EventRegistry:RegisterCallback("UI.TopLevelParentShown", ...)` queues one look when the interface is back (`Blizzard_UIParent/UIParent.lua:5-7`): it sets `wereBagsLaidOut` and calls `queueLook()`, as the hook does. It is registered beside that hook, on `UpdateContainerFrameAnchors`. **The look comes on the next frame, so the panel closes one frame after the interface is back.** Not at once: whether the bag windows count as visible already at that event is not known.
`tests/panel_test.lua` covers both ways, with combined and with separate bags. The panel's own `OnHide` runs as before: a drag ends, the highlight goes, the scan stops.

**10. Where no side has room, `spotNow` asks for "above" with the left edges in line.** `spotAt` gets a third argument for the edge that is in line, left out everywhere else. `nearestSpot` starts from `spotNow`, so the blue place follows by itself. If the panel has room there after all, because the bank was only in the way of the right-aligned place, it covers nothing.
**It comes to the front there, once.** Panel and bags overlap, and the game shows a bag window first and raises it after that (CF:1304-1305). The combined window lays out the bags in its `OnShow` already (CF:2857-2860), and `followBags` opens the panel at that layout. So the panel would lie behind the combined window, and behind every separate one that opens after the first, with Gold, XP and the lowest rows covered.
The look on the next frame (`queueLook`) raises the panel, but only if it is visible, has no room, and has just come there. That is one of two:
- **The bags have opened** since the last look, whether they have opened the panel or it was open by command. `followBags` notes that in a field of the panel, `isBehindBags`. A bag that the game closes and reopens counts too.
- **The panel stood at a side with room until now,** and the bank or another bag has taken the last one. The callers of `queueLook` pass that in as `hadRoom`, read before the bags are followed.

It costs no local at file level.
**Accepted:** a wide new amount or a larger text that takes the last room raises nothing, and neither does one more separate bag that opens while the panel already lies over the bags. The bags can lie in front then. Two clicks on the coin bring the panel to the front, because the game raises a toplevel window when it is shown (from the wiki, not confirmed).
*Rejected:* raising the panel at every look. It would cover bags that the player has clicked, and windows that lie on them.
*Rejected:* left edges for "above" in general. It would move the panel of everyone who has chosen above.

**11. Locals.** `UI.lua` gets one more at file level, `leftOpen`, beside `bagsWereOpen`. Measured on the tried copy with LuaJIT:

| More locals that fit | Today | After this change |
|---|---|---|
| above or in the block of the minimap | 2 | 1 |
| below it | 4 | 3 |
| in a new block right above the block of the minimap | 6 | 5 |

The file then holds 197 at its end. `tests/toc_test.lua` fails with one too many.
*Rejected:* wrapping `followBags` and `queueLook` into a block, which would win three. It moves 45 lines for room that nobody needs yet. The next change to `UI.lua` can do it.

## What meets

| What meets | What holds |
|---|---|
| The bags open while the panel is open by command | It stays open and moves beside them, as today |
| A click closes the panel, then another bag opens | Closed. Only the first bag opens it |
| Backpack closed, another bag open, panel open | No coin, the panel stays. When the backpack comes back, its `OnShow` draws the coin |
| A bag is swapped while another one stays open | The bags count as open all the time |
| The bag that was taken off was the only open one | Nothing is reopened. The panel is hidden already, and the next frame forgets `leftOpen` |
| A bag is swapped during a drag of the panel | The drag ends, no side is chosen, and the panel is back at its side |
| The bags open, or are swapped, where no side has room | The panel comes to the front on the next frame, once |
| The bank or another bag takes the last side with room | The same |
| The panel lies over the bags, and the player clicks them or opens a window on them | They stay in front of the panel, whatever is laid out or looted after that |
| A wide amount or a larger text takes the last room, or one more separate bag opens while the panel lies over the bags | The bags can lie in front. Accepted (decision 10) |
| The game's key hides the interface with the bags open | Bags and panel close first. When the interface is back, both are closed |
| A movie hides the interface with the bags open | Panel and coin come back as they were |
| The bags close behind a movie | The panel closes one frame after the interface is back |
| The interface is hidden during a drag | The drag ends, no side is chosen. After a movie the panel is back at its side, with the key it closes with the bags |
| The mouse is on the coin when the bags close | The tooltip goes with the button (`ns.addTooltip`). When the game reopens the window in one go, it comes back when the mouse points at the coin anew |
| The mouse is held on the coin when the bags close | Its `OnShow` draws it anew the next time |
| `/baggregate` while the mouse is on the coin | Art at once, tooltip within 0.2 seconds (`UpdateTooltip`) |
| "Open with the bags" is changed while the bags are open | Nothing until the bags are opened anew, as today |
| Combined bags, only a bag with a window of its own is open | Panel by the option, no coin |
| Interface for controllers | Always combined bags (CF:2460-2468), without the X (CF:3083). The coin stands at the window, not at the X |

## Tests

- **`tests/own_frames.lua`** gets what several tests need, with the line of the source beside each:
  - one function that plays the three rows of the table in decision 8 in the client's order, given how a test hides a window, shows it, raises it and lays out. `tests/panel_test.lua` and `tests/button_test.lua` use the same one.
  - the two windows as the button needs them: `CloseButton` with its level 510, and nothing that can be written. The five tests that load the files of the TOC today take them from here too.
  - `SmartNavigation_MarkFrameIgnored` takes only a button of ours and stops the test in a fight. `C_RestrictedActions` says whether there is one.
  - `newTooltip` allows a tooltip only at one of our windows so far. It learns to take the button too.
- **`CreateFrame` with a bag window as its parent** passes only while the files load and that window is closed, and stops the test at any other time. In `tests/highlight_test.lua` it stays forbidden at all times.
- **The hidden interface:** today `tests/panel_test.lua` lays out the bags only when the interface comes back. The client does it when it hides, once for each open window, and when it comes back only for the combined window. The stand-in does the same from now on, and tells `EventRegistry` as `UIParent` does. All tests of today pass with it. The game's key is a case of its own: the bags close, then the interface hides.
- **`tests/button_test.lua`** is new and loads every file of the TOC but `Bags.lua`, as `tests/options_test.lua` does. Its bag windows run `OnShow` and `OnHide` of what hangs on them, are raised after they are shown, and have no `Show` or `Hide` that the addon could call. It checks what the player sees: the button lies over border, title and X of its window and under whatever covers that window.
- **What lies in front:** `tests/panel_test.lua` keeps the order in which panel, bags and another window were raised outside of the frames, because no function tells it. It covers the panel over combined bags, one and two separate ones: opened by the bags, the coin and the command, after a swap, when the bank or another bag takes the room, and that no later look and no wide amount raises it.
- **Six places in `tests/panel_test.lua` get other expected values,** all where no side has room (tried): "no room beside the bank", "no side has room", both "bars of 720", the block "no side has room, blue place" with its place for each chosen side, "above, bars of 720, bank open", and "above, held on the screen". Everything else there and in the other tests keeps its values.

## Functions of the game that are new here

| What | Source |
|---|---|
| `ContainerFrame1`, `ContainerFrameCombinedBags`, field `CloseButton` | CF.xml:298, 313; `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:670-674`, level 510 in line 134 |
| `SmartNavigation_MarkFrameIgnored(frame)` | SN`Utility.lua:46` |
| `C_RestrictedActions.IsAddOnRestrictionActive(type)`, `Enum.AddOnRestrictionType.Combat` | Docs`RestrictedActionsDocumentation.lua:55`, `RestrictedActionsConstantsDocumentation.lua:26` |
| `UI.TopLevelParentShown`, for `EventRegistry` | `Blizzard_UIParent/UIParent.lua:5-7` |
| `OnMouseDown`, `OnMouseUp` of a button, with the mouse button as second value | `Blizzard_SharedXML/UI.xsd:406-407`, used with it in `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:354` |
| Layer `HIGHLIGHT` | `Blizzard_SharedXML/UI.xsd:38`, used in CF.xml:61 |
| `frame:CreateTexture(name, layer, template, subLevel)` | Docs`SimpleFrameAPIDocumentation.lua:131`. The fourth value orders pictures inside one layer. The three of the light have 0, 1 and 2 from bottom to top, and the first one leaves it out. That a missing one counts as 0 is inferred |
| Pictures: `Interface\Buttons\UI-Panel-Button-Highlight`, `Interface\Buttons\CheckButtonHilight`, atlas `coin-gold` | the sheet |

`SetTexCoord`, `SetBlendMode`, `SetAtlas`, `SetHitRectInsets`, `SetFrameLevel`, `GetFrameLevel`, `HookScript` and `EventRegistry` are in `forever-api.md`.

## Risks / Trade-offs

- [The two events of a replaced bag may come in different frames. Then the window of the game disappears for a moment, the panel with it, and afterwards the option decides, as in v0.0.6-alpha] → Check 4.3. The way out is in decision 8.
- [A child of ours in a bag window could influence item clicks in a fight in a way the sources do not show] → Check 4.5. The overlays of the highlight are children since e811ff3, so both are seen together. If it fails, report it, no workaround.
- [That the steps of a controller skip the coin is concluded from the source] → Check 4.6. If it fails, the button is left out in that interface.
- [The panel can still cover the coin: wider than 375, bags shrunk by the game, very large text beside a backpack open alone] → Accepted, assumption 7. Command and Escape close it.
- [The panel can lie behind the bags where no side has room, after a wide amount, a larger text or one more separate bag] → Accepted, decision 10 and assumption 7. Two clicks on the coin bring it to the front.
- [That the game raises a toplevel window when it is shown or clicked is from the wiki] → Check 4.4 shows what lies in front with the bank open.
- [Another addon with a button in the same place] → Accepted, assumption 5. The sheet has a second place if a tester reports it.
- [Going back to an older version] → Nothing is saved, so nothing is left over.

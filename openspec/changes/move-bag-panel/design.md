## Context

`place()` in `UI.lua` puts the panel left of the bags, or above them. `draw()` and `followBags()` call it, so today it runs after every change of rows, amounts or bags.

**How everything looks is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html),** approved by the owner on 2026-12-23. This file does not repeat it. Where it departs from the sheet, the section below says so. Client build 1.60.1 (71542). Nothing here was run in game.

Functions of `UI.lua` are named, not numbered, because lines move. The plan was compared with `UI.lua` and `tests/own_frames.lua` as group 8 of `keep-session-history` left them. That group brought two things used here: `ns.hideTooltip(owner)`, which can be hooked to a script as it is, and `standIns.newTooltip(gold)` for the tests.

Sources:
- UI: `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`
- CF: UI `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`
- Docs: UI `Blizzard_APIDocumentationGenerated/`
- SUP: UI `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates`

## Goals / Non-Goals

**Goals:**
- One function decides the side, for opening, stepping aside, the blue place, landing and reset.
- Without a choice and with the game's own bags, the result is that of v0.0.3-alpha to the unit.

**Non-Goals:**
- Making the drag code of our other windows more general.
- Following bags that another addon drags while the panel is open.

## Decisions

### The side

**1. One rule for "has room", with the held place.**
Each side has a place (sheet, "Places"). It is first held on the screen along that side, then tested:

| Side | Has room when |
|---|---|
| Left | its left edge is not below 0, and with the bank open not left of the bank's right edge, whatever the height. This is the test of today's `place()`; the game lays out the bags with the same limit at every height (CF:1335) |
| Right | its right edge is not beyond the right end, and it touches no visible bag window and not the visible bank |
| Above, below | its whole height is on the screen, and it touches no visible bag window and not the visible bank |

**The right end** is where the game's right action bars begin: `UIParent:GetWidth() - EditModeUtil:GetRightActionBarWidth()`. The game measures from there too: its bags end 10 or 20 units before it (CF:1320-1326). Edit Mode allows two such bars with 1 to 4 columns and icons of 50 to 200% (UI `Blizzard_EditMode/Shared/EditModeSettingDisplayInfo.lua:52-78`), so they can be wider than the panel. Without them the function gives 0, and the right end is the edge of the screen.
All edges are compared in the panel's units with `edgeOf`, because the game shrinks the bags to as little as 0.75 (CF:28).
Above and below line up with the right edges of the bags when the right edge of the rightmost window lies beyond the middle between the left edge of the screen and the right end, else with the left ones.
*Rejected:* the middle of the bags, as in the sheet. With seven separate bags on a 1024 wide screen it can move the panel of a player who never drags. The game's own bags always end just before the right end, so with their right edge the result is always today's.
*Rejected:* the edge of the screen as the right end. Beside two bars of three columns, 288 wide, the panel with its 281 would have room on the right. It would go there on its own when the bank is open, on top of the bars.

**2. The order: the chosen side, then left, above, right, below. None: above, held on the screen.**
Without a choice the chosen side is left. With the game's own bags right and below never have room, however wide the right action bars are: the bags leave 10 or 20 units to the right end and 85 to the bottom (CF:21, CF:1320-1326). The panel needs about 292 on the right in English, and 341 below, gaps included. So left, else above remains, which is today's `place()`.
Checked outside the game with a model of its layout: in the review of this plan 18 million looks with right action bars up to 720 wide, none different from today. With the edge of the screen as the right end, 338,803 of 9 million were, all from above to right. The place cases in `tests/panel_test.lua` keep their expected values. One block there gets a second bag on the right first, because its only bag stands in the left half of the screen, where the game never puts one alone (task 1.1).
With bags moved by another addon the result can differ from today's. The owner agreed to that for right and below (point 9 in the proposal), lining up with the left edge is assumption 1 there.
*Rejected:* keeping today's order as a separate branch while nothing is saved. The blue place would then offer sides that the panel never takes by itself, and the panel would go on covering bags beside free room.

**3. When the panel looks for a side.**
At a look, `place()` measures the bags, the bank, and the height the panel has now. Looks happen on opening, in `followBags`, in `measureAndRedraw` (Text Size, colorblind mode), during and at the end of a drag, and on reset.
**A redraw that is no look measures the bags, the bank and the width anew as well. Only the height is that of the last look.** So a row never changes the side, and an amount that makes the panel too wide still makes it step aside, as today. Widths only grow while the panel is open, so an amount cannot make it jump back and forth. And the panel leaves the bank, as today, when the game has moved that window without laying out the bags, for example because the character window opened (UI `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:300-426`).
Another addon may move the bags after our hook on `UpdateContainerFrameAnchors`. So each layout is followed by a second look one frame later. The second look runs `followBags` again. That is harmless: it only shows or hides the panel when the bags have opened or closed since. `followBags` places nothing until the panel has been drawn once (`contentHeight`), because the game can lay out its windows, the keyring among them, before that. The first drawing is a look anyway.
`PLAYER_INTERACTION_MANAGER_FRAME_SHOW` waits a frame already. It also comes at a vendor or a mailbox, where open bags are not laid out again (CF:2153-2164). There it must not be a look: with above chosen and a fifth row, the panel would jump to the left. So that frame later it counts only while `BankFrame` is visible. One queue serves both: the look happens if the bags were laid out or the bank is visible by then.
A new UI scale or resolution lays out the bags again (CF:620-621), which is a look.

**4. Below, the height is the larger one of the content and six rows with the loading note.**
`layOut` keeps the natural height for the other sides. The fixed one is built from the same functions (`ns.getNumberHeight`, `ns.getNoteHeight`, `ns.getRowHeight`, `ns.getButtonHeight`), so it follows Text Size: 333, at 200% 425. Content hangs from the top and the buttons from the bottom already, so only the frame gets taller. A seventh quality makes it taller than that, as an exception. If it arrives while the panel is below, the panel grows over the lower edge of the bags until their next layout, by 10 units and by more with more rows. Accepted, because it is very rare.
The side is known before the size: the test for below uses the fixed height, the tests for the other sides the natural one.

**5. Filter's menu.**
`filter:SetMenuAnchor` gets a new anchor when the side changes: `BOTTOMLEFT` at the panel's `BOTTOMRIGHT` with the same two distances when the panel stands right of the bags, else the one of today. The menu reads it when it opens (UI `Blizzard_Menu/DropdownButton.lua:170`). The sheet's second case, no room on the left of the screen, needs no code: the game flips such a menu itself (UI `Blizzard_Menu/Menu.lua:1571-1672`).

### Dragging

**6. The panel gets drag code of its own.**
`pickUp()` and `putDown()` serve the panel (`OnDragStart`, `OnDragStop`) and the title bar. `putDown()` also runs from the panel's `OnHide` and does nothing when nothing is carried.
*Rejected:* `ns.makeMovable`. It adds the window to the list whose lower edges the other windows line up with, and the panel is only something they go past.
The title bar is a `PanelDragBarTemplate` (SUP`.xml:1628`). Its callbacks (SUP`.lua:1607-1613`) return nothing, so the template does not move the panel itself (SUP`.lua:1559-1605`).
`SetDontSavePosition(true)` keeps the client from storing the place too. Blizzard does the same for frames whose place it keeps itself (UI `Blizzard_EditMode/Shared/EditModeManager.xml:4`).

**7. While the panel is carried,** a ticker of `C_Timer.NewTicker(0.05, ...)` looks at the bags and moves the blue place. It also sets the cursor each time, because the template resets it when the mouse slips off the title (SUP`.lua:1621-1634`). No `OnUpdate`.
- `place()` still sets the height of the panel and the anchor of the menu, but gives it no new place. `draw()` still updates rows and numbers.
- **The height is that of the side where the panel would stand now** (decision 2), as in the mockup (`scene`, `home.tall`). So a panel picked up from below keeps its six rows in the hand, wherever the blue place is, and gets its natural height when it lands elsewhere. Only if below loses its room during the drag does it get it earlier. *Rejected:* the natural height for every carried panel. It would shrink in the hand at the next redraw and grow again when it lands below.
- Each tick calls `place(true)`. That makes it a look and sets `heightAtLook`, which the four places are measured with.
- `pointAt` treats every row as not pointed at. `putDown()` ends with `pointAt(partUnderMouse())`.
- Tooltip of the title: hidden, and not shown again until the panel is put down.
- Strata `HIGH`, then `MEDIUM` again.

**8. The nearest side** is the one with room whose middle is nearest to the middle of the carried panel. On a tie the first in the order of decision 2 wins. When no side has room it is above. The first look happens in `pickUp()`, so the blue place is there at once.
Both this and the blue place need the edges of a spot. `spotAt` works them out already and returns them from now on: `left`, `bottom`, `width` and `height`, **held on the screen in both directions**. For a spot on the left, and for above without room, only the client holds the panel today, and the blue place would hang over the edge of the screen. They are held after the test for room, which for above needs the height that sticks out.
A held panel for which the client has no rectangle counts as standing where it would without the drag, so the drop saves nothing.

**9. Landing compares with the side of now, not with the side at the start of the drag.**
`putDown()` takes the side of a last look. If it differs from the side that decision 2 gives at that moment with the present choice, it becomes the choice; left is saved as nothing. If it is the same, the choice stays. This one comparison covers the bank opening or closing during the drag, "no side has room", and dropping the panel where it was.
It has one result that may surprise: the panel has stepped aside to above, is picked up, the bank closes during the drag, and it is dropped where it was. Left has room by then, so above becomes the choice. That is what point 14 in the proposal says: "To choose above for good, drag it there while left has room."
*Rejected:* comparing with the side at the start. If the bank opens during a drag, the panel would lose its choice although the player had no other side to drop it on.
So a drop where the panel has only stepped aside to is not remembered, and nothing says so. The owner decided that (point 14 in the proposal).

**10. Blue place and light** are plain frames with `NineSliceUtil.ApplyIdenticalCornersLayout(container, textureKit)` (UI `Blizzard_SharedXML/NineSlice.lua:156`, layout in `Mainline/NineSliceLayouts.lua:386`), made by one local function, kit `editmode-actionbar-highlight`. The layout is the client's own, so no table of Blizzard is copied. It lacks the 8 units by which Edit Mode moves the corners outside. So the frame is 8 larger on every side, and afterwards the two points of its filling, `Center`, are set 8 inside it. The picture is that of Edit Mode.
*Rejected:* `NineSliceCodeTemplate`, as in the sheet. Without a layout of its own it takes that of its parent when it is created (`NineSlice.lua:304-318`). On the panel this is the metal window frame.
The blue place is a child of `UIParent`, anchored to the screen by the edges of the landing place. The light is a child of the panel, so it goes along. Its motion is `ns.createFade`.

**11. Title bar.** A right click (`RegisterForClicks("RightButtonUp")`) forgets the choice that applies: without bag windows the saved place, else the side. It then places the panel, plays light and sound, and hides the tooltip. Without that choice, and while the panel is carried, it does nothing.
The tooltip is written at `OnEnter`. Whether the chosen side has no room is what the last look or redraw found. When the side changes under a resting mouse it is hidden instead of rewritten, because it would hang at the old place. `HookScript` is used for `OnEnter` and `OnLeave`, because the template has handlers of its own.

**12. Without a visible bag window** there is no blue place. The panel is put at the saved place with its lower left corner, or in the middle as today. `SetClampedToScreen`, which every window of ours has, holds it on the screen.
Whether a drag is "without bags" is what its **last look** saw, not what is visible when it ends: when the bags close, their windows may be hidden before our `OnHide` runs. So a drag beside bags that is cut off saves nothing, and a drag without bags saves the place it has reached, as `ns.makeMovable` does for the gold tracker. No light after landing there, as there was no blue place; after a reset there is one.

**13. Saved in `BaggregateDB`:**

| Field | Value |
|---|---|
| `panelSide` | `"above"`, `"right"` or `"below"`. Missing: left |
| `panelPlace` | `{ left = number, bottom = number }` in units of `UIParent`. Missing: the middle |

No default is written and no version field is added. A `panelSide` that is none of the three words counts as missing, also for the tooltip and the right click. That check stands inside `spotNow` so far. It becomes a function of its own, which all three ask. A `panelPlace` counts only if it is a table with two numbers. Neither is deleted when it is not understood. The two never influence each other.

### What meets

**14. Things that can happen at the same time:**

| What | What holds |
|---|---|
| The bank opens or closes during a drag | The next tick looks again. The blue place goes where there is room. Landing: decision 9, also for a panel dropped where it was |
| The bank window moves, because another window opened | No look. The next redraw sees it (decision 3) |
| A vendor or a mailbox is opened beside open bags | No look (decision 3) |
| The bags close during a drag, also by Escape or a hidden interface | The panel hides, the drag ends, ticker, blue place, strata and cursor are reset. Saved: decision 12 |
| The bags open during a drag without bags | The next tick finds them, and the blue place appears |
| An item is on the cursor | Dragging works, the item stays. Only the picture of the cursor is not confirmed (task 5.2) |
| Combat starts during a drag | Nothing changes (decision 16) |
| Combined and separate bags are switched | The game closes the bags and opens them again in one go (CF:2474-2499). The panel hides and shows again with the same choice. A drag ends |
| Text Size changes | Measured anew, then a look. During a drag only the blue place moves |
| UI scale or resolution changes | The game lays out open bags again, which is a look. A place without bags is held on the screen |
| A row comes or goes | Same side (decision 3). During a drag the panel changes its height and the blue place follows. Picked up from below it keeps its height (decision 7) |
| The menu of Filter is open | Pressing the mouse outside it closes it (UI `Blizzard_Menu/Menu.lua:2007-2019`), so a drag never has it open. If the panel steps aside with an open menu, the menu goes along and opens in the new direction the next time |
| A tooltip is open | That of the title and of a row are hidden on picking up. A tooltip of a bag item is not ours and stays |
| A highlight is on | Off while carried. Afterwards on again only if the mouse is on a row |
| Dropped at its own place | Panel back, light, choice stays, unless its chosen side has got room during the drag (decision 9) |
| A bag addon was removed | Beside the game's bags the side counts. `panelPlace` stays and is used for `/baggregate` with closed bags |
| An unknown saved word | Left (decision 13) |
| Right click during a drag | Nothing |

**15. Our other windows: one small fix in `findPlace`.** It asks the visible panel for its real edges, wherever it stands. The panel stays out of the list of windows that line up (decision 6). An open window never moves because of another one, as `ns.placeWindow` says since `track-xp`, so the panel can land on one and lies over it.
**The fix:** the history opens on the side of the gold tracker with more room. When the walk to the left leads off the screen, it is held at the left edge, even if the panel or a bag is there and the right side is free. From now on it walks to the right in that case, with the rules `findPlace` has for that already. It is about five lines after the first walk: if `left` is below 0, take 0, and if the window touches the panel or a bag there, walk again to the right.
Tried in a throwaway copy with the bug hunter's rig: in 3,000 random games with moved bags in two thirds of them, 48 histories lay over the panel or a bag beside a free place before, none afterwards. In 1,500 games with only the game's own bags the counts were the same before and after. All tests of today pass with unchanged values.
*Rejected:* going to the other side also when the history would only lie over our other windows. `track-xp` decided that it does, and `tests/history_test.lua` has a case for it. *Rejected:* a narrower promise in the spec. The fix is shorter than the exception would be.

**16. Combat.** `StartMoving`, `StopMovingOrSizing`, `SetFrameStrata`, `Raise`, `SetPoint` and `ClearAllPoints` are marked as protected functions (Docs `SimpleFrameAPIDocumentation.lua:1548, 1571, 1293, 1000`; `SimpleScriptRegionResizingAPIDocumentation.lua:135, 22`). They are blocked in combat only on a protected frame. A frame is protected when it was created so, or when a protected frame is its child or is anchored to it ([wiki](https://warcraft.wiki.gg/wiki/API_ScriptRegion_IsProtected)). None of this holds for the panel, its title bar, the blue place and the light: they are plain frames, and only our own frames hang on them. The panel is anchored to a bag window, never the other way round, and the bag windows and the bank are only read. **Never anchor anything of the game to the panel.** That nothing is blocked is our conclusion until 5.3.

## Where this departs from the sheet

| Sheet | Here | Why |
|---|---|---|
| `NineSliceCodeTemplate` | plain frames | decision 10 |
| Outer edges by the middle of the bags | by the right edge of the bags | decision 1 |
| "A changed row never changes the side" | holds for rows, but an amount that is too wide still does | decision 3: it would cover bags or bank, and it is so today |
| A drag that is cut off: "the choice stays" | without bags the place is kept | decision 12: "Works like the gold tracker" |
| Room: "the whole panel is on the screen" | on the right it ends at the game's right action bars | decision 1: otherwise the panel could go on top of wide bars by itself |
| Above and below: "outer edges in line" | the panel is first shifted to stay on the screen and then tested for room, so it can stand there without lining up with the bags | decision 1: otherwise a side would count as full although the panel fits there, and today the panel above is held on the screen too |
| Room: the panel does not touch the open bank | with the bank open, left also counts as full when the panel would reach past the bank's right edge, at any height | decision 1: this is today's test, so nothing changes for a player who never drags |
| Without bags: "no blue place" | no light after landing there either, but a reset shows the blue light | decision 12: the light confirms the right click |

The designer has accepted the last three. The one before them came from the review of this plan.

## Shape of the code

Only as a sketch, names may change:

```
measureBags()         -> built: the windows and edges that the four places need, or nil without a bag window
spotAt(side, bags)    -> built: where the panel would stand at that side: anchor, hasRoom. New: its edges (decision 8)
spotNow(bags)         -> built: the spot of decision 2
place(isLook)         -> built: puts the panel there, sets its height and the anchor of the menu. New: no place while carried
chosenSide()          -> new: the saved side, or nil for left (decision 13)
nearestSpot(bags)     -> new: the spot of decision 8
pickUp(), putDown()   -> new
```

## Other WoW functions used

| What | Source |
|---|---|
| `EditModeUtil:GetRightActionBarWidth()`, only read | UI `Blizzard_EditMode/Shared/EditModeUtil.lua:65`, used for the bags in CF:1325 |
| `SetMovable`, `RegisterForDrag`, `SetDontSavePosition` | Docs `SimpleFrameAPIDocumentation.lua:1405, 1054, 1228` |
| `RegisterForClicks` | Docs `SimpleButtonAPIDocumentation.lua:271` |
| `SetCursor(name or nil)` | Docs `GameCursorDocumentation.lua:106`; `"UI_MOVE_CURSOR"`: SUP`.lua:1630` |
| `C_Timer.NewTicker` | Docs `UITimerDocumentation.lua:22`, already used by `Tracker.lua` |
| `GameTooltip_SetTitle`, `GameTooltip_AddNormalLine`, `GameTooltip_AddInstructionLine` | UI `Blizzard_SharedXML/SharedTooltipTemplates.lua:128, 142, 154` |
| `SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF` | UI `Blizzard_SharedXML/Mainline/SoundKitConstants.lua:49` |

## Tests

`tests/panel_test.lua` covers sides, dragging, saving and the title. Its place cases of today keep their expected values (decision 2). A drag is simulated as in `tests/history_test.lua`: call `OnDragStart`, set the place, run the ticker, call `OnDragStop`. The other four tests that load `UI.lua` only need stand-ins for the new names and no other expected value. The stand-ins used by more than one test go into `tests/own_frames.lua`.
The frames there accept every method they do not know and do nothing. A forgotten stand-in, such as `SetOnDragStartCallback`, therefore gives no error: the drag from the title would just never start. So the title bar gets a stand-in for its template that does what the real one does, with the handlers of its own, and records what is registered for dragging. `SetScript` instead of `HookScript`, or a forgotten `showCursorOnHover`, then fails a test.

## Risks / Trade-offs

- [The cursor keeps the move picture after the panel closes under the mouse] → The template resets it at `OnLeave`. Whether that comes when a frame hides is not confirmed. Task 5.2 checks it. If not, call the template's `UpdateCursor` from the title bar's `OnHide`.
- [The panel jumps at the first moment of a drag, because it was anchored to a bag] → Task 5.1. If so, try the argument of `StartMoving` named in the sheet.
- [Bags dragged by another addon while the panel is open take the panel along, even off its side] → Known limit from the sheet. The next opening or layout corrects it.
- [Right and below can only be tried with an addon that moves the bags] → The tests cover the rule, task 5.6 the look.
- [Right action bars that hide or show in combat, a setting of Edit Mode (`EditModeSettingDisplayInfo.lua:98-100`), move the right end while the bags stay where they are] → Only with bars wider than the panel, open bags and no room on the left can the panel then go right instead of above, at the next redraw. And because the middle moves with the right end, a panel above can line up with the left edges of the bags instead of the right ones. The next layout of the bags corrects both. Accepted: found by reading the source, not seen.
- [Going back to an older version] → It ignores the two fields. Nothing else changes.

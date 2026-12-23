## Context

Before this change the three Lua files held only comments and a test command, and nothing was saved. The coding skill fixes who does what: `Summary.lua` calculates without WoW functions, `Bags.lua` reads bags, `UI.lua` shows.

**Everything visible is settled in [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), not here.** That covers frame, background, buttons, menu, bar, fonts, colors and sizes, and which templates and art of the game they use. Where the two differ, the build sheet wins. The owner approved both on 2026-12-22. This file says how the panel works and links to the sheet instead of repeating its numbers.

Sources used below, all for client build 1.60.1 (71542), branch `forever`, read on 2026-12-22. Nothing here was run in game.

- **UI** = `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`
- **CF** = UI `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`. The Camelot file of the same name only changes an icon and a portrait mask.
- **Docs** = UI `Blizzard_APIDocumentationGenerated/`
- **Dump** = `https://github.com/Ketho/BlizzardInterfaceResources`, branch `forever`, `Resources/`

Which bag mode a player has depends on the preset they picked at first login: the Classic preset uses separate bags, the Enhanced preset one combined bag (Dump `GlobalStrings/enUS.lua:9422, 9430`). Neither mode is a special case.

## Goals / Non-Goals

**Goals:**
- One code path for both bag modes.
- Never write to a Blizzard frame or fill one of its caches from our code.

**Non-Goals:**
- Support for the windows of replacement bag addons. They get `/baggregate`.
- An options page, a minimap entry, translations of our own sentences.

## States

| State | When | What the panel shows |
|---|---|---|
| Normal | At least one row, nothing loading | Total, bar, rows |
| Some loading | At least one row, something loading | The same, with the total dimmed, an open end on the bar, and the loading note under the bar |
| All loading | No row yet, something loading | The open bar and the loading note. No total |
| Bags empty | No items | "Your bags are empty." No total |
| Nothing has a price | Items, but none with a price, whatever is switched off | "Nothing in your bags has a vendor price." No total |
| All switched off | Items with a price, all of them in switched-off qualities | "Every quality in your bags is switched off." No total |

Loading wins over the three sentences: as long as something is loading, none of them is certain.

Label, button and loading note use the client's words `SELL_PRICE`, `FILTER` and `RETRIEVING_ITEM_INFO` (Dump `GlobalStrings/enUS.lua:19083, 9517, 18751`). `TOTAL` is not used.

## Decisions

**1. One hook on `UpdateContainerFrameAnchors`, and one moment it misses.**
Blizzard lays out the bags with this global function (CF:1380). Opening or closing a bag while the interface is visible ends there: closing in `ContainerFrame_OnHide` (CF:785-808), which the combined bag also reaches (CF:2875, 2739), and opening in `ContainerFrame_GenerateFrame` (CF:1295-1314). After each run we check which bag windows are visible, then show, move or hide the panel. `hooksecurefunc` runs our code after theirs and leaves theirs untouched. The hook is set at `ADDON_LOADED`, because the panel needs the saved choice.

It misses the bank opening while bags are already open: `OpenAllBags` then returns early (CF:2158). So `PLAYER_INTERACTION_MANAGER_FRAME_SHOW`, the event that opens the bank window, makes us look again. It fires for every kind of interaction, not only for bankers. We look one frame later, because the window gets its final width only at the end of its `OnShow` (UI `Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua:63, 97-102`). Closing the bank runs the layout by itself (same file, `:108`).

Hiding the interface needs nothing extra: the `OnHide` of each open bag window runs the layout [Inference], and the game closes all windows when the interface returns (UI `Blizzard_UIParent/UIParent.lua:5`, `Blizzard_Game/Shared/Game.lua:91`).
*Rejected:* the `ContainerFrame.OpenBag` and `CloseBag` callbacks (CF:814, 786), which fire before the layout is done, so the position would need this hook anyway; `BANKFRAME_OPENED`, because the bank window does not depend on it; a script hook on `BankFrame`, which is not needed.

**2. Find bag windows by name.**
`ContainerFrameCombinedBags`, and `_G["ContainerFrame" .. index]` for 1 to `NUM_CONTAINER_FRAMES` (CF:8). A window counts as "bags open" when it is visible and its `GetID()` is not the keyring. For the position every visible window counts, the keyring too. Visible means `IsVisible()`, for the bank as well: replacement bag addons keep the game's windows below a hidden frame, where `IsShown()` stays true. Bagnon, which lists this client as supported, does so (`github.com/Jaliborc/BagBrother`, `core/features/uiOverrides.lua:60-68`).
*Rejected:* `ContainerFrameUtil_EnumerateContainerFrames` and `ContainerFrameSettingsManager:GetBagsShown()`. They fill a cache on first use, and a cache first filled by an addon can taint Blizzard's bag code. [Inference from CF:2316-2380, 2615-2629]

**3. Position.**
Take the leftmost column of visible bag windows.
- Left: our bottom right corner to the bottom left corner of the lowest window in it.
- The left side has room when the panel's left edge stays right of the screen edge and, while `BankFrame` is visible, right of the bank window. Blizzard's layout respects the same limit (CF:1335).
- Otherwise above: our bottom right corner to the top right corner of the highest window in that column.
- `SetClampedToScreen(true)` keeps the panel on screen in the remaining cases.

The distances are in the sheet under ["Place"](build-sheet.md#layout).

The panel is held at its bottom edge in every place, so it grows upward and the buttons stay where they are. Beside the bags its right edge is fixed as well, and a narrower panel would pull the Filter button sideways. So the columns are fixed or only grow while the panel is open, as the sheet says under ["Width"](build-sheet.md#layout). It also names what measures them anew. The place is worked out after each run of the hook, one frame after the event in decision 1, and at every redraw.

Known limits:
- With no room on the left or above, for example many separate bags on a small screen with the bank open, the panel covers a bag. `/baggregate` hides it.
- On a very small screen the panel can stick out over the bank.
- With no room on the left the panel goes above the bags and can then also cover the right part of the bank, mostly with separate bags on 4:3 or 16:10, or with a UI scale above 1.
- Of the game's windows only the bank limits the place. An auction house open beside combined bags on a 16:9 screen can overlap the panel. The game raises it later, so it probably covers part of the panel. [Inference]
- When another window pushes the bank to the right, the panel moves only at the next layout or redraw.

Our frame is anchored to theirs, never the other way round, so their layout never depends on us.
*Rejected:* being a child of a bag window, or joining Blizzard's bag list.

**4. The panel keeps its own scale.**
Blizzard shrinks bags to as little as 75% when space is short (CF:1328-1378). Copying that would push our text below the skill's minimum size.
*Rejected:* `SetScale(bag:GetScale())`.

**5. `/baggregate` toggles the panel; the first bag opening and the last one closing override it.**
One flag remembers whether any bag window other than the keyring was visible at the last look. From no to yes shows the panel, from yes to no hides it, and in between bag changes only move it. The command shows or hides the panel and leaves the flag alone, so a panel hidden by command stays hidden until all bags are closed and one is opened again. "Open all bags" with only some open brings it back, because the game closes those first (CF:2173-2212).

With only the keyring open, the command puts the panel beside it. Without any bag window it goes to the fixed place from the sheet's ["Place"](build-sheet.md#layout), centred: bags sit at the bottom right and the game's own windows on the left.
*Rejected:* a different meaning for the command with and without a replacement addon. It would need detection code per addon.

**6. Escape.**
The panel has the global name `BaggregatePanel` and is listed in `UISpecialFrames`. Escape runs `CloseAllWindows`, which closes the bags and then these frames (UI `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1175-1190`), so one press closes both.

**7. The switches are a checkbox menu on a "Filter" button.**
Which button and menu of the game are used is in the build sheet. The menu must:
- have one checkbox per quality, with the game's name for it
- open to the left of the panel, so that the rows stay in view
- stay open while boxes are ticked
- close with a second click on the button, and when the panel hides
- show on the button that it is open

Two things the button's template does not do by itself:
- It keeps the look of an open menu after the menu has closed. So Filter redraws on its own `OnMenuClose` event.
- It still looks pressed if the panel was hidden while Filter was held down. So the panel's `OnShow` disables and enables it and clears the offset of its text.

**Set the menu up only after `ADDON_LOADED`.** The game's dropdown button asks for every tick as soon as it gets its menu (UI `Blizzard_Menu/DropdownButton.lua:237-250, 279-286, 32`), and before that event the saved choice does not exist.
*Rejected:* six checkboxes always on the panel (doubles its height); a Settings page (far from the panel, and out of scope).

**8. Save only what is switched off.**
`BaggregateDB.hiddenQualities[quality] = true`, removed again when switched on. Nothing stored means everything is on. On `ADDON_LOADED`, `UI.lua` creates the two tables if they are missing, so a first start works too.
*Rejected:* six true/false values. They need default handling, and a saved `false` is easy to lose.

**9. Data flow.**
- `Bags.lua`: `ns.startBagWatch(onItems)` and `ns.stopBagWatch()`. Starting scans at once. While it watches, it calls `onItems(items)` after every scan. `items` is a list of `{ bag, slot, quality, count, price, icon }` in the order of the bags. `price` is nil while loading and 0 for an item without a price. `icon` is the `iconFileID` of the bag scan. An item the game marks as without value stays in the list with price 0, and its price is not asked for. `quality` can be nil when `price` is nil or 0: a loading item has none yet, and for an item without value the docs allow nil (Docs `ContainerDocumentation.lua:773`).
- `Summary.lua`: `ns.summarize(items, hiddenQualities)` returns `{ rows, total, loading, message }`. It looks at the price first: nil counts as loading, 0 only means that there is an item. It uses `quality` only for a price above 0, because nil as a table key is a Lua error. A row is `{ quality, value, share, icon }`. `share` is its part of the bar: at least 3%, then all are scaled so that they add up to 1. `icon` is that of the stack with the highest price times count, on a tie the first in the list. `loading` is the number of stacks without a price yet. `message` is `"empty"`, `"noPrice"`, `"allHidden"` or nil, as in the table above.
- `UI.lua` draws the result. It keeps the last list, so a switch, a new color or a new text size redraws without another scan. No price, share or quality is decided in `UI.lua`.

**10. Panel look.** As in the build sheet. Two things are decided here:
- No close button, because the bags, `/baggregate` and Escape close the panel.
- Below a height of 171 the lower corners of the frame would lie over the upper ones. `ns.fitWindow` cuts them with `NineSliceUtil.UpdateCornerCropping(window, height)` (UI `Blizzard_SharedXML/NineSlice.lua:263-298`), as the game does for its own bags (CF:981). The corners are 95 and 100 high and stick out 16 above and 8 below; the 8 is Forever's own value (UI `Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua:14-18`). Only a panel without rows is that low.

**11. All checks run through one line.**
`(for test in tests/*_test.lua; do luajit "$test" || exit 1; done)`, the same in README.md, CLAUDE.md and CI. It stops at the first failing file and reports the failure. Tried on 2026-12-22 in sh, bash, `bash -e` and zsh with a failing first and a passing last file. The outer brackets keep `exit` from closing the terminal it is pasted into. Later test files need no CI edit.
*Rejected:* the loop without `|| exit 1` (it reports success when only an earlier file fails, unless the shell runs with `-e`), one CI line per test file (a permission-bound edit for each), and a runner script (another file for one line of shell).

**12. Only an item without a price starts another scan.**
`GET_ITEM_INFO_RECEIVED` is marked `SynchronousEvent` (Docs `ItemDocumentation.lua:1813-1816`), which the source does not explain. Two things are not known:
- Can it fire inside `C_Item.GetItemInfo`? Blizzard's loader for the sister event expects just that (UI `Blizzard_ObjectAPI/Mainline/AsyncCallbackSystem.lua:47-60`).
- Does it also fire for items the client already has? Probably not: the wiki names only items that had to be fetched, and Blizzard's loot journal asks for known items again on every event, which would never end (UI `Blizzard_EncounterJournal/Mainline/Blizzard_LootJournalItems.lua:203-221`). [Inference]

This rule is right in every case:
- A scan starts with two empty lists, "missing" and "arrived". Each ID whose call gave no price goes into "missing".
- The event handler acts only if `success` is true. It puts the ID into "arrived", and if the ID is in "missing", it queues a scan for the next frame. It never scans itself, because it may be running inside a scan.
- At its end, a scan queues another one if an ID is in both lists. That catches an event that fired inside the call, before the ID was in "missing".

A model of all orders, with two stacks of one item and with a failed load, ended after at most two scans.
*Rejected:* a scan for every ID that was asked for, as the coding skill has it now (if the event also fires for known items, each scan queues the next; the model did not end); looking only at "missing" (an event inside the call would be missed, and the loading note would stay).

**13. One row and one bar part per quality, created once.**
A part that belongs to a quality keeps its color, so only its edge moves when the bar glides. A quality outside the six gets its row and part when it first turns up. Rows change their place on the screen when another one comes or goes, so after every redraw the row under the mouse is looked up again: only if one of our rows has `IsMouseMotionFocus()`, and then by its place with `IsMouseOver()`. Decision 6 of `highlight-bag-items` says why it takes both. One function sets the row pointed at, or none. Entering, leaving, redrawing and hiding all go through it, and `highlight-bag-items` builds on it.
*Rejected:* rows by position. Colors would jump between the parts of the bar while it glides.

**14. `Bags.lua` is tested with stand-ins for the game's functions.**
`tests/bags_test.lua` loads the file into its own environment with `setfenv`, where `CreateFrame`, `C_Container`, `C_Item` and `C_Timer` are small tables of the test. The orders in decision 12 cannot be brought about on purpose in the game.
*Rejected:* checking this only by reading the code.

## Where this departs from the project skills

| Skill says | This change | Skill is updated |
|---|---|---|
| Smoke test: drag the window, reload, position is kept | Does not apply to this panel | development, "Smoke test" |
| Every item ID that was asked for can queue a scan | Only one whose price is missing, see decision 12 | coding, the example in "Read the bags" and "Items that are still loading" |
| `GET_ITEM_INFO_RECEIVED` is listed without its mark | It is marked `SynchronousEvent` | `forever-api.md`, "Events" |
| Only `Summary.lua` has a test | `Bags.lua` has one too, with stand-ins | coding, "Tests" |
| Add each test file's command to CI, README and CLAUDE.md | One line for all | coding, "Tests" |
| No saved settings yet | `BaggregateDB` | development, "Saved settings" |
| Use one event frame | One per file, plus the panel's own event from decision 1 | coding, "Events": one event frame per file, and a frame of ours may handle an event of its own |
| Create the window with a default position | The panel gets its place at the first drawing | coding, "Window": the default position is only for windows that can be dragged |

## Other WoW functions used

| Name | Source |
|---|---|
| Bag scanning, `C_Item.GetItemInfo`, `BAG_UPDATE`, `GET_ITEM_INFO_RECEIVED`, `ColorManager`, `TextSizeManager`, `GetMoneyString` | already in `forever-api.md` |
| Everything that draws the panel, its button, its menu and its motion | the build sheet, and `visual-means.md` and `ui-templates.md` in the design skill |
| `CVarCallbackRegistry` with `"colorblindMode"` | UI `Blizzard_SharedXMLBase/CvarUtil.lua:132-143` |
| `ADDON_LOADED` | Docs `AddOnsDocumentation.lua:391` |
| `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` | Docs `PlayerInteractionManagerDocumentation.lua:113` |
| `hooksecurefunc` | Dump `GlobalAPI.lua:6888` |
| `EnableMouseMotion`, `IsMouseOver`, `GetLeft`, `GetRight`, `GetTop` | Docs `SimpleScriptRegionAPIDocumentation.lua:84, 507, 178, 211, 308` |
| `GetEffectiveScale` | Docs `SimpleRegionAPIDocumentation.lua:38` |
| `SetClampedToScreen` | Docs `SimpleFrameAPIDocumentation.lua:1207` |

## Risks / Trade-offs

- [The listed price may not be what a vendor pays] → The owner checks it at the first look in game, see task 7.1. Another result stops the change until the plan is corrected. The text says "Sell Price", the game's own word for it.
- [Some parts of the look can only be judged in game] → The build sheet lists them with a fallback each, see task 7.5.
- [The tooltip of a bag item opens up and to the left of the item (CF:1624-1634), so it covers the panel while the player hovers over bag items] → Accepted. The tooltip goes away with the mouse. Whether it always draws on top is part of the in-game check.
- [A replacement bag addon may still trigger Blizzard's layout function] → We only react to windows that are visible (`IsVisible`). [Unverified] until task 7.12 has passed with such an addon.
- [Another addon hides the panel's place with its own window] → Not handled.

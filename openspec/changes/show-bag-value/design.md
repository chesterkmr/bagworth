## Context

The three Lua files hold only comments and a test command. Nothing is saved yet. The coding skill fixes who does what: `Summary.lua` calculates without WoW functions, `Bags.lua` reads bags, `UI.lua` shows.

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

## Layout

```
 +------------------------------+  +---------------------
 | Sell Price          [Filter] |  | (the game's bags)
 |                              |  |
 | Poor                 3s 40c  |  |
 | Common           1g 12s 05c  |  |
 | Uncommon         2g 50s 00c  |  |
 | ---------------------------- |  |
 | Total            3g 65s 45c  |  |
 +------------------------------+  +---------------------

 Filter menu         Still loading                     No rows
 +---------------+   +------------------------------+  +-----------------------------+
 | [x] Poor      |   | Poor                 3s 40c  |  | Sell Price         [Filter] |
 | [x] Common    |   | ---------------------------- |  |                             |
 | [ ] Uncommon  |   | Total     (gray)     3s 40c  |  | Your bags are empty.        |
 | [x] Rare      |   | Retrieving item information  |  +-----------------------------+
 | [x] Epic      |   +------------------------------+
 | [x] Legendary |
 +---------------+
```

| State | What the panel shows |
|---|---|
| Bags empty | "Your bags are empty." No total |
| Nothing has a price | "Nothing in your bags has a vendor price." No total |
| Every quality present is switched off | "Every quality in your bags is switched off." No total |
| Some items loading | Known rows, the total in gray, and the client's `RETRIEVING_ITEM_INFO` text below it |
| All items loading | Only the `RETRIEVING_ITEM_INFO` text |

The loading text wins over the three sentences: as long as something is loading, none of them is certain.

Title, button and total use the client's words `SELL_PRICE`, `FILTER` and `TOTAL` (Dump `GlobalStrings/enUS.lua:19083, 9517, 23211`). `RETRIEVING_ITEM_INFO` is at `:18751`.

## Decisions

**1. One hook on `UpdateContainerFrameAnchors` for opening, closing and moving.**
Blizzard lays out the bags with this global function (CF:1380). Every way to open or close a bag ends there: closing in `ContainerFrame_OnHide` (CF:785-808), which the combined bag also reaches (CF:2875, 2739), and opening in `ContainerFrame_GenerateFrame` (CF:1295-1314). After each run we check which bag windows are shown, then show, move or hide the panel. `hooksecurefunc` runs our code after theirs and leaves theirs untouched.
*Rejected:* the `ContainerFrame.OpenBag` and `CloseBag` callbacks (CF:814, 786). They fire before the layout is done, so the position would need this hook anyway.

**2. Find bag windows by name.**
`ContainerFrameCombinedBags`, and `_G["ContainerFrame" .. index]` for 1 to `NUM_CONTAINER_FRAMES` (CF:8). A window counts as "bags open" when it is shown and its `GetID()` is not the keyring. For the position every shown window counts, the keyring too.
*Rejected:* `ContainerFrameUtil_EnumerateContainerFrames` and `ContainerFrameSettingsManager:GetBagsShown()`. They fill a cache on first use, and a cache first filled by an addon can taint Blizzard's bag code. [Inference from CF:2316-2380, 2615-2629]

**3. Position.**
Take the shown window with the smallest left edge.
- Left: our bottom right corner to its bottom left corner, 11 apart. That is the gap Blizzard uses between bag columns (CF:1400).
- The left side has room when the panel's left edge stays right of the screen edge and, while `BankFrame` is shown, right of the bank window. Blizzard's layout respects the same limit (CF:1335).
- Otherwise above: our bottom right corner to the top right corner of the highest window in that column.
- `SetClampedToScreen(true)` keeps the panel on screen in the remaining cases.

Our frame is anchored to theirs, never the other way round, so their layout never depends on us.
*Rejected:* being a child of a bag window, or joining Blizzard's bag list.

**4. The panel keeps its own scale.**
Blizzard shrinks bags to as little as 75% when space is short (CF:1328-1378). Copying that would push our 12 point text below the skill's minimum of 10.
*Rejected:* `SetScale(bag:GetScale())`.

**5. `/baggregate` toggles the panel; bags opening or closing overrides it.**
One flag remembers whether the panel is attached to open bags. Opening the bags shows and attaches it, closing them hides it, the command flips it at any time. Without bag windows it goes to a fixed point at the top centre of the screen: bags sit at the bottom right and the game's own windows on the left.
*Rejected:* a different meaning for the command with and without a replacement addon. It would need detection code per addon.

**6. Escape.**
The panel has the global name `BaggregatePanel` and is listed in `UISpecialFrames`. Escape runs `CloseAllWindows`, which closes the bags and then these frames (UI `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1175-1190`), so one press closes both.

**7. The switches are a checkbox menu on a "Filter" button.**
A `UIPanelButtonTemplate` button calls `MenuUtil.CreateCheckboxContextMenu(button, isOn, toggle, {name, quality}, ...)` (UI `Blizzard_Menu/MenuUtil.lua:382`; Blizzard's example for exactly this is in `Blizzard_Menu/11_0_0_MenuImplementationGuide.lua:391`). The Camelot build loads this folder (`Blizzard_Menu.toc`). The menu stays open while boxes are ticked (`MenuTemplates.lua:369-382`), so several can be changed at once.
*Rejected:* six checkboxes always on the panel (doubles its height); a Settings page (far from the panel, and out of scope).

**8. Save only what is switched off.**
`BaggregateDB.hiddenQualities[quality] = true`, removed again when switched on. Nothing stored means everything is on, so no defaults have to be filled in.
*Rejected:* six true/false values. They need default handling, and a saved `false` is easy to lose.

**9. Data flow.**
`Bags.lua` scans as the coding skill describes and hands over a list of `{ bag, slot, quality, count, price }`, where `price` is nil while loading and 0 for an item without a price. `Summary.lua` takes the list and `hiddenQualities` and returns the rows, the total, the number still loading, and which of the three sentences applies. `UI.lua` draws the result. No price or quality is decided in `UI.lua`.

**10. Panel look.** `BackdropTemplate` as in the design skill, `UserScaledFontGame*` fonts, money through `GetMoneyString(copper, true)`, no close button because the bags and Escape close it.

**11. All checks run through one loop.**
`for test in tests/*_test.lua; do luajit "$test"; done` in README.md, CLAUDE.md and CI. GitHub runs steps with `bash -e`, so the first failing file fails the job. Later test files need no CI edit.
*Rejected:* one CI line per test file (a permission-bound edit for each), and a runner script (another file for one line of shell).

## Where this departs from the project skills

| Skill says | This change | Skill is updated |
|---|---|---|
| The summary is a small movable panel with a close button | Attached to the bags, not movable, no close button | design, "Pick the surface" and "Layout" |
| Smoke test: drag the window, reload, position is kept | Does not apply to this panel | development, "Smoke test" |
| Add each test file's command to CI, README and CLAUDE.md | One loop for all | coding, "Tests" |
| No saved settings yet | `BaggregateDB` | development, "Saved settings" |

## Other WoW functions used

| Name | Source |
|---|---|
| Bag scanning, `C_Item.GetItemInfo`, `BAG_UPDATE`, `GET_ITEM_INFO_RECEIVED`, `ColorManager`, `TextSizeManager`, `GetMoneyString` | already in `forever-api.md` |
| `ADDON_LOADED` | Docs `AddOnsDocumentation.lua:391` |
| `hooksecurefunc` | Dump `GlobalAPI.lua:6888` |
| `GetLeft`, `GetRight`, `GetTop` | Docs `SimpleScriptRegionAPIDocumentation.lua:178, 211, 308` |
| `GetEffectiveScale` | Docs `SimpleRegionAPIDocumentation.lua:38` |
| `SetClampedToScreen` | Docs `SimpleFrameAPIDocumentation.lua:1207` |
| `UIPanelButtonTemplate` | UI `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:315` |

## Risks / Trade-offs

- [The tooltip of a bag item opens up and to the left of the item (CF:1624-1634), so it covers the panel while the player hovers over bag items] → Accepted. The tooltip goes away with the mouse. Whether it always draws on top is part of the in-game check.
- [Both the left side and the space above are full, for example many separate bags on a small screen with the bank open] → The panel stays on screen and overlaps a bag. `/baggregate` hides it.
- [A replacement bag addon may still trigger Blizzard's layout function] → We only react to windows that are really shown. [Unverified]
- [The listed price may not be what a vendor pays] → The text says "Sell Price", the game's own word for it. Settled once in game, see tasks.
- [Another addon hides the panel's place with its own window] → Not handled.

## Context

`show-bag-value` gives us the panel, its rows, and a list of items with their bag, slot, quality and price. It also settles how a row looks when the player points at it. This change adds only the glow, the dimming and the tooltip. A preview of glow and dimming is in that change's [mockup.html](../show-bag-value/mockup.html), under "Pointing at Common"; the glow there is gold and out of date, see decision 2. Source names (UI, CF, Docs, Dump) are the same as in that change's design.md, and XML is UI `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml`. Client build 1.60.1 (71542). The highlight is part of v0.0.1-alpha. The owner has tried it in the game, but the checks in `tasks.md` are still open.

The bag's item buttons are also what the player clicks to use an item. Code of ours that writes to them can make the game block those clicks in combat. That rules out most ways of changing how they look.

## Goals / Non-Goals

**Goals:**
- What glows and what the row adds up can never disagree.
- Nothing is written to a bag window or an item button of the game.

**Non-Goals:**
- Windows of replacement bag addons. Each needs its own integration: other Forever addons carry separate code for Bagnon, Baganator and others.
- Animation. The glow does not pulse.

## Decisions

**1. Own frames laid over the item buttons.**
One overlay per slot, taken from a pool that is created on first use and reused. It is a plain frame, a child of the bag window whose slot it covers, and covers the button with `SetAllPoints(button)`. It takes no mouse, the default for a frame (UI `Blizzard_SharedXML/UI.xsd:558`), so clicks and tooltips reach the item. It shows either the glow or a dark layer.
Parent, place and level are set every time, in this order: the overlay may have covered a slot of another window before, and a new parent changes the level. It has no strata of its own, so it takes `MEDIUM` from the bags (XML:229, 313), and lies 5 above the button's `GetFrameLevel()`. That is above the button's cooldown and padlock (XML:157, CF:2036) and below the game's menus (`FULLSCREEN_DIALOG`, UI `Blizzard_Menu/Menu.lua:2248`) and tooltip (`TOOLTIP`, UI `Blizzard_SharedXML/SharedTooltipTemplates.xml:95`).
The addons ForeverLevelingBiS and Pawn also use own frames on this client (seen in their installed files).
**Changed on 2026-12-25 with commit e811ff3, for v0.0.7-alpha.** Up to v0.0.6-alpha the overlays were children of `UIParent` with the strata `MEDIUM`. The owner reported with a screenshot that the other items do not go dark, whichever look is chosen: the overlays were in the right places, but behind the bag window. The game raises that window with all its children when it opens (CF:1305), very likely by a number that `GetFrameLevel` does not tell, so no level of ours was enough [Inference]. A child of the window is raised with it. The fix has not been seen in the game yet: check 4.4 of `add-bag-button`.
They are still created on `UIParent` and only then moved with `SetParent`. The controller navigation of the game hooks `CreateFrame` and would look for the buttons of an open bag window anew, which it refuses to an addon in a fight (UI `Blizzard_GamepadSmartNavigation/SmartNavigation.lua:260, 1799`).
*Rejected:*
- `SetMatchesSearch` on the buttons, which is how the game dims items itself. It writes to Blizzard's buttons and can taint item use. [Inference]
- `C_Container.SetItemSearch`. It would overwrite what the player typed in the bag search, and it cannot express "counted in this row". [Inference]
- Textures created on the buttons. Works in other addons, but leaves our objects on the buttons that the player clicks.
- Children of `UIParent`. Built that way at first, see above.
- Children of our panel. It is toplevel, so a click on a row raises it with all its children, and the dark layer was then drawn over any window that lies on the bags.
- The strata `HIGH`. The loot window and the split dialog are there (UI `Blizzard_UIPanels_Game/Mainline/LootFrame.xml:116`, `Blizzard_FrameXML/Camelot/StackSplitFrame.xml:3`), and the dark layer could cover them.

**2. The glow is the one the game lays on new items, in the color of the quality.**
Decided by the owner on 2026-12-23, after the first glow was barely visible in the game. That may have been the same mistake as in decision 1, a glow behind the bag window, and not a weak picture [guess, not checked]. The stronger glow stays: it is the one of the game. It is the `NewItemTexture` of the item buttons (XML:116): centred, blend mode `ADD`. Ours stays at full strength, where the game lets it pulse between 1 and 0.2 (XML:87-88).

- **Picture:** `ColorManager.GetAtlasDataForNewItemQuality(quality)` returns the name of an atlas, or nil for a quality without one. Then it is `bags-glow-white`, as in the game (CF:1888-1893). Poor and Common are white, Uncommon green, Rare blue, Epic purple, Legendary orange (UI `Blizzard_Colors/Mainline/ColorConstants.lua:52-61`). Nothing in `Camelot/` overrides this.
- **When it is set:** in `highlight(part)`, for `part.quality`, on every overlay that glows. Overlays are reused, so one would otherwise keep the color of the row before.
- **Player's own quality colors:** the function leaves them out (UI `Blizzard_Colors/Mainline/ColorManager.lua:154-157`). The row then has the player's color and the glow the standard one, like the game's own glow on new items.
- **Size:** 39/37 of the overlay's `GetWidth()`. The atlases are 39 by 39 (Dump `AtlasInfo.lua:3936-3949`), the button 37 by 37 (XML:78). The atlas size itself would be too large when the game shrinks the bags, because the panel keeps its scale. Slots lie 5 apart (CF:26-27), so the glow does not reach the next one.
- **On an item just looted** the game's glow of the same color lies below ours, so the item shines a little brighter and pulses slightly, and one that is not counted pulses faintly under the dark layer. Neither is wrong, so nothing is built for it. [Inference]

The dark layer is black at 60%, a named constant. Bright against dark also works without telling colors apart.
*Rejected:*
- The light blue `Interface\Store\store-item-highlight`, which marks the items of a bag slot the player points at (XML:126). Built and tried in v0.0.1-alpha. With its blend mode `BLEND` it covers the icon instead of adding light. Calculated from the textures of this build on plain test areas, it brightens dark ones, gray and colored ones only a little, and darkens light ones. The new glow brightens all of them (files 902180 and 969828, read at wago.tools).
- `bags-glow-white`, tinted with the player's quality color. It would follow a changed color, but Poor would glow gray, and the white picture is fainter at the edge than the colored ones.

**3. `Summary.lua` returns the counted items with each row.**
`row.items` lists the items as `Bags.lua` delivered them, each with its `bag` and `slot`. `ns.summarize` adds an item right where it adds its value to the row, so the two cannot drift apart. `drawParts` keeps the list with the row's part, where `pointAt` finds it.
*Rejected:* comparing the quality again in `UI.lua`. It would light up items without a price.

**4. Find the buttons when needed, never store them.**
For each window in `bagWindows` that is `IsVisible()`, `EnumerateValidItems()` gives the buttons, and `button:GetBagID()` and `button:GetID()` give bag and slot (CF:575, 1845). Not `IsShown()`: replacement bag addons keep these windows below a hidden frame, where it stays true (decision 2 of `show-bag-value`). The game hands buttons out anew each time a bag opens (CF:1058-1078), so a stored button may later belong to another slot.
On a visible window these calls only read. The one write behind them fills in a missing window size (CF:536-544, 2938-2939), and a window gets its size before it is shown (CF:1300, 1304).
The game shows and places every button in all kinds of bags (CF:1863, 1080-1102), except those of a bag collapsed in the controller interface: they count as shown but have no place (CF:1084). So a button gets an overlay only if it is `IsVisible()` and `GetLeft()` returns a value. Counted items without an overlay are the number in the tooltip.

**5. Everything that is not counted is dimmed, empty slots and an open keyring included.**
Telling empty slots apart would mean reading bag contents in `UI.lua`, for no visible gain.

**6. The highlight hangs on `pointAt(pointed)`.**
Entering, leaving, `draw()` and the panel's `OnHide` already go through it, and `draw()` passes `partUnderMouse()`. It clears the highlight first, so that no error after that can leave the bags dark, and at its end applies the one for this part. That happens only while the panel is visible, because a hidden panel does not hide the overlays. `bagWindows` moves above `pointAt`, which needs it now. `followBags()` also calls `pointAt(partUnderMouse())` after `place()`, because a bag that opens or closes changes which items can glow without changing any amount.

`partUnderMouse()` returns a row only if one of our rows has `IsMouseMotionFocus()`, and then finds it by its place with `IsMouseOver()`. Each alone can be wrong:
- A row below another window has its place under the mouse but not the focus [Inference]. It gets no `OnEnter`, so no `OnLeave` would end its highlight, and the bags would stay dark. An example is crafting in a profession window that lies over the panel.
- Right after rows have shifted under a still mouse, the focus may still be on the old row.

*Rejected:*
- The place alone, or the focus alone. With either one `tests/highlight_test.lua` fails, at "a window covers the row" and at "row disappears, another row under the mouse".
- Hooking `UpdateItems` on every bag window. It fires at the same moments and adds a hook per window.

**7. Tooltip with the shared `GameTooltip`, anchored `ANCHOR_LEFT` to the row.**
Title is the name of the quality, below it one normal line, in the colors the game's helpers give them:
- "1 item is in a closed bag." or "2 items are in closed bags."
- "Highlighting works only in the game's own bag windows." when no window in `bagWindows` is `IsVisible()`. The keyring counts as one.

It opens above and to the left of the row and does not cover the bags. Blizzard uses the same anchor for the bag slots (CF:2068).
`pointAt` hides the tooltip only if `GameTooltip:IsOwned(row)` is true for one of our rows. It also runs while the player points at a bag item, whose tooltip must stay.

**8. The highlight is tested with stand-ins for the game's frames.**
`tests/highlight_test.lua` loads `Summary.lua` and `UI.lua` the way `bags_test.lua` loads `Bags.lua`. Our own frames accept every call. On the game's, a written field, a call not listed here, or `EnumerateValidItems` on a window that is not visible stops the test.
- Window: `IsVisible`, `GetID`, `GetLeft`, `GetTop`, `GetEffectiveScale`, `EnumerateValidItems`
- Button: `IsVisible`, `GetLeft`, `GetFrameLevel`, `GetBagID`, `GetID`

*Rejected:* a separate Lua file for the highlight. The way to it through `followBags` and `draw` would stay untested.

## Where this departs from the project skills

The design skill wants quality colors to follow the player's own. The glow does not, see decision 2. The coding skill says only `Bags.lua` reads bags. `UI.lua` here looks at the game's bag windows, not at bag contents. The skill gets one sentence that says so, and one on the new test.

## Other WoW functions used

Everything not listed is already in `forever-api.md`.

| Name | Source |
|---|---|
| `EnumerateValidItems`, `GetBagID` | CF:575, 1845 |
| `ColorManager.GetAtlasDataForNewItemQuality` | UI `Blizzard_Colors/Mainline/ColorManager.lua:154`, used in CF:1888 |
| Atlases `bags-glow-white`, `-green`, `-blue`, `-purple`, `-orange` | UI `Blizzard_Colors/Mainline/ColorConstants.lua:52-61` |
| `IsMouseMotionFocus` | Docs `SimpleScriptRegionAPIDocumentation.lua:493`, used in CF:1290 |
| `GameTooltip:SetOwner`, `IsOwned` | Dump `WidgetAPI.lua:1213, 1204`, used in CF:2068 and UI `Blizzard_UIPanels_Game/Mainline/LootFrame.lua:465` |
| `GameTooltip_SetTitle`, `GameTooltip_AddNormalLine` | UI `Blizzard_SharedXML/SharedTooltipTemplates.lua:128, 142` |

## Risks / Trade-offs

- [The new glow could still be too weak. On very dark icons the white one of Poor and Common brightens about as much as the old one did, and on nearly white icons there is little left to brighten] [Inference] → Task 6.1 looks at these first. If it is too weak, ask the owner about laying the same picture twice.
- [One overlay per slot means a hundred or more frames with large bags] → They are made once, when a row is first pointed at. Measure with `debugprofilestop()` before changing anything.
- [Overlays could still influence item clicks in combat in a way the sources do not show] → The combat check in the tasks. If it fails, the highlight is not shown in combat.
- [If the game does not report the new focus while the mouse is still, the row now under it can stay unlit until the mouse moves. That also goes for a panel that opens below the mouse] [Unverified] → Low, see task 4.3.
- [If the panel redraws or a bag opens or closes while the mouse is exactly on the border of two rows, for example after a Text Size change, the wrong one of the two can be lit until the mouse leaves the row] [Inference] → Accepted.

## Context

`show-bag-value` gives us the panel, its rows, and a list of bag slots with their quality and price. Source names (UI, CF, Docs, Dump) are the same as in that change's design.md. Client build 1.60.1 (71542). Nothing here was run in game.

The bag's item buttons are also what the player clicks to use an item. Code of ours that writes to them can make the game block those clicks in combat. That rules out most ways of changing how they look.

## Goals / Non-Goals

**Goals:**
- What glows and what the row adds up can never disagree.
- Nothing is written to a Blizzard button.

**Non-Goals:**
- Windows of replacement bag addons. Each needs its own integration: other Forever addons carry separate code for Bagnon, Baganator and others.
- Animation.

## Layout

```
 +------------------------------+   +-----------------------------+
 | Sell Price          [Filter] |   |  [ ## ] [ ## ] [*24*] [ ## ]|
 |                              |   |  [ ## ] [*12*] [ ## ] [ ## ]|
 | Poor                 3s 40c  |   |  [*05*] [ ## ] [ ## ] [ ## ]|
 |>Common          1g 12s 05c  <|   +-----------------------------+
 | Uncommon        2g 50s 00c   |     *..*  glows    ##  dimmed
 | ---------------------------- |
 | Total           3g 65s 45c   |
 +------------------------------+

 Tooltip, left of the row, only when needed:
 +--------------------------------+
 | Common                         |
 | 2 items are in closed bags     |
 +--------------------------------+
```

## Decisions

**1. Own frames laid over the item buttons.**
One overlay per slot, taken from a pool that is created on first use and reused. It is parented to our panel, covers the button with `SetAllPoints(button)`, sits in a higher strata than the bags (theirs is `MEDIUM`, UI `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:229, 313`) and does not take the mouse, so clicks and tooltips reach the item. It shows either the glow or a dark layer.
The addons ForeverLevelingBiS and Pawn use the same approach on this client (seen in their installed files).
*Rejected:*
- `SetMatchesSearch` on the buttons, which is how the game dims items itself. It writes to Blizzard's buttons and can taint item use. [Inference]
- `C_Container.SetItemSearch`. It would overwrite what the player typed in the bag search, and it cannot express "counted in this row". [Inference]
- Textures created on the buttons. Works in other addons, but leaves our objects on Blizzard's frames.

**2. The glow is the texture the game uses itself.**
`Interface\Store\store-item-highlight` marks the items of a bag slot the player points at in the combined bag (`BagIndicator`, UI `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:126`). The dark layer is black at 60%, a named constant. Bright against dark also works without telling colors apart.
*Rejected:* a glow in the quality's color. Poor would glow gray and be nearly invisible.

**3. `Summary.lua` returns the counted slots with each row.**
A slot is added to the list on the same line that adds its value to the row, so the two cannot drift apart.
*Rejected:* comparing the quality again in `UI.lua`. It would light up items without a price.

**4. Find the buttons when needed, never store them.**
For each shown bag window, `frame:EnumerateValidItems()` gives the buttons, and `button:GetBagID()` and `button:GetID()` give bag and slot (CF:575, 1845). The game hands buttons out anew each time a bag opens (CF:1058-1085), so a stored button may later belong to another slot. Only shown windows are asked, because the size lookup behind this call writes to a window that has none yet (CF:535-541).
Counted slots that no button matched are the number in the tooltip.

**5. Everything that is not counted is dimmed, empty slots included.**
Telling empty slots apart would mean reading bag contents in `UI.lua`, for no visible gain.

**6. Redraw the highlight in the two places that already exist.**
The panel redraws after every scan, and the layout hook runs after every bag opens or closes. Both end with "apply the highlight for the row under the mouse, or clear it". The row, not the quality, is remembered, because after a redraw the same row can show another quality.
*Rejected:* hooking `UpdateItems` on every bag window. It fires at the same moments and adds a hook per window.

**7. Tooltip with the shared `GameTooltip`, anchored `ANCHOR_LEFT`.**
It opens above and to the left of the row and does not cover the bags. Blizzard uses the same anchor for the bag slots (CF:2068).

## Where this departs from the project skills

Nothing in the design skill. The coding skill says only `Bags.lua` reads bags. `UI.lua` here looks at the game's bag windows, not at bag contents. The skill gets one sentence that says so.

## Other WoW functions used

| Name | Source |
|---|---|
| `SetAllPoints` | Docs `SimpleScriptRegionResizingAPIDocumentation.lua:111` |
| `SetFrameStrata` | Docs `SimpleFrameAPIDocumentation.lua:1293` |
| `EnableMouse` | Docs `SimpleScriptRegionAPIDocumentation.lua:73` |
| `SetColorTexture` | Docs `SimpleTextureBaseAPIDocumentation.lua:403` |

## Risks / Trade-offs

- [One overlay per slot means a hundred or more frames with large bags] → They are made once, when a row is first pointed at. Measure with `debugprofilestop()` before changing anything.
- [Overlays could still influence item clicks in combat in a way the sources do not show] → The combat check in the tasks. If it fails, the highlight is not shown in combat.
- [When a row vanishes under the mouse, the game may not report that the mouse left it] [Unverified] → Decision 6 clears it on every redraw anyway.
- [In the controller interface, bags inside the combined window can be collapsed] → Items in a collapsed bag may not be counted as hidden. Not handled in the first version.

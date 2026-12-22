---
name: wow-addon-design
description: Designs and reviews the in-game UI of the Baggregate addon on the WoW Forever client, covering windows, layout, Blizzard templates, fonts, item quality colors, gold/silver/copper display, tooltips, wording, scaling, and accessibility (colorblind mode, text size). Use when adding or changing anything the player sees, choosing a template, laying out rows, picking colors or fonts, designing an options page, or reviewing an in-game screenshot.
---

# Baggregate UI design

Covers what the player sees, reads and clicks. How to write the Lua is in `wow-addon-coding`. Testing in game and releasing are in `wow-addon-development`.

Read [references/ui-templates.md](references/ui-templates.md) when choosing a template or font, or designing an options page.

## Hard rules

- **Quality color:** read `ColorManager.GetColorDataForItemQuality(quality)` every time you draw. Players can override these colors, and the client then replaces the whole color table, so a stored color goes stale. It can return nil: keep the font's own color then.
- **Redraw** when the client reports `ColorManager.OnColorDataUpdated`.
- **Never color alone.** Every row also shows the quality name.
- **Use the client's own words** where they exist, because they are already translated: `_G["ITEM_QUALITY" .. quality .. "_DESC"]`, `TOTAL`, `SELL_PRICE`.
- **Money:** `GetMoneyString(copper, true)`. It separates thousands and switches from coin icons to letters in colorblind mode. In a tooltip use `GameTooltip_AddMoneyLine(GameTooltip, copper)`.
- **Fonts:** font objects only, never `SetFont` with a file path. A font object switches to the right font per alphabet; a path does not.
- **Body text:** use the `UserScaledFontGame*` fonts. They follow the player's Text Size setting; the plain `GameFont*` ones do not. Not confirmed: how they look in an addon window. Check with a screenshot.
- **Blizzard art first.** Use a template or atlas before drawing anything custom.
- **No symbols such as ✓ or ▾ in text.** Reported to show as empty boxes. Use a texture.
- **Say "vendor price", meaning the price the game lists.** Do not promise that a vendor pays it. That is not confirmed.

## Pick the surface

| Need | Default |
|---|---|
| The summary | Small movable `BackdropTemplate` panel on `UIParent`, with a close button |
| A window with a title bar, if a spec asks for one | `DefaultPanelTemplate` with `SetTitle()`. It has no close button of its own: add `UIPanelCloseButtonDefaultAnchors` |
| Detail about one row | `GameTooltip` |
| Opening it | `/baggregate`. If a spec asks for a click target, the addon compartment on the minimap; no minimap button library |
| Options, once there is a real one | Vertical Settings page |

Edit Mode: no documented way for addon frames to join it was found. Use a normal movable frame.

## Layout

- Give padding, row height and gaps named constants.
- Put labels on the left and money right-aligned in one column, so the digits line up.
- Order rows Poor, Common, Uncommon, Rare, Epic, Legendary. Forever does not use Artifact and Heirloom.
- Rows must add up to the total. If an item of another quality turns up, give it a row instead of hiding it.
- Measure text to get row height and money column width. Fixed sizes break with larger text and with long German or Russian words. Never cut off money.
- Measure again when the client reports `TextSizeManager.OnTextScaleUpdated`.
- Keep the window on screen and draggable with the left button.
- Follow the player's UI scale. Never change it.
- Body text at least 10, click targets at least 24 by 24. These are community guidance; no Blizzard number was found.
- For crisp 1px borders use `frame:SetRoundLayoutToNearestPixel(true)`. `PixelUtil.SetSize`, `SetWidth`, `SetHeight` and `SetPoint` are marked deprecated.

## States to design

Decide what each one looks like before any code is written:

1. Bags are empty.
2. Some items are still loading. It must not look like zero, and the total must not look final.
3. Nothing in the bags has a vendor price.
4. Only one quality is present.
5. All six qualities are present.
6. The total is very large, for example 123,456 gold 78 silver 90 copper.

## Tooltips

- `GameTooltip:SetOwner(row, anchor)`, add the lines, then `GameTooltip:Show()`.
- `GameTooltip:Hide()` on `OnLeave`.
- Do not create tooltip frames of your own.

## Accessibility check

Run for every change to what the player sees:

- [ ] Colorblind mode on: money shows letters and every row is still understandable
- [ ] One quality color changed in the game options: the row follows without `/reload`
- [ ] Text Size at maximum: nothing overlaps or is cut off
- [ ] UI scale at minimum and at maximum
- [ ] Escape closes the window
- [ ] The longest labels fit

## Screenshot review

1. Ask the user for a screenshot that also shows a Blizzard window at the same scale.
2. Compare alignment, spacing, text size and borders.
3. Name each defect with the frame and the constant to change.
4. Do not describe a look you have not seen.

---
Adapts ideas from (MIT): toresoysal/wow-forever-addon-creator, danieldichterheineman/wow-addon-skills, Wafhi3n/wow-addon-workspace, elithrar/dotfiles, V2-VanishsVault/VaultUI, bdbch/wow-skills.

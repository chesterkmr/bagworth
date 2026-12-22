---
name: wow-addon-design
description: Designs and reviews the in-game UI of the Baggregate addon on the WoW Forever client, covering visual style, windows, layout, motion, sound, Blizzard templates, fonts, item quality colors, gold/silver/copper display, tooltips, wording, scaling, and accessibility (colorblind mode, text size). Use when adding or changing anything the player sees, choosing a template, laying out rows, picking colors or fonts, designing an options page, making a mockup, or reviewing an in-game screenshot.
---

# Baggregate UI design

Covers what the player sees, reads and clicks. How to write the Lua is in `wow-addon-coding`. Testing in game and releasing are in `wow-addon-development`.

Read [references/ui-templates.md](references/ui-templates.md) when choosing a template or font, or designing an options page. Read [references/visual-means.md](references/visual-means.md) when deciding or building how something looks, moves or sounds.

## Chosen direction

**"Purse":** a warm, dark panel with a gold edge, picked by the owner on 2026-12-22. `mockup.html` and `build-sheet.md` of the change `show-bag-value` show it and hold every value. Every window follows this:

- **Order:** at the top the one number the player came for, under a small label. Below it what the number is made of, at the bottom the buttons. Whatever appears or disappears never moves the buttons.
- **Frame:** own plain frame, flat opaque textures, square corners. Vertical gradient .173, .137, .102 to .082, .067, .051. A border of 1 black and, inside it, 1 gold (.788, .631, .353, alpha .5). A gold line of 2 along the top and a soft gold light behind the number.
- **Text colors:** number 1, .827, .420. Amounts 1, .957, .863. Other text .851, .796, .706. Labels .816, .682, .447.
- **Quality colors** come from `ColorManager` and appear on shapes only, such as bars, marks and icon edges. Never on text.
- **Fonts:** `UserScaledFontGame*`, 10 for labels, notes and buttons, 12 for rows, 16 for the smaller coins. The number is `GameFontNormalHuge3` at the scaled 25.
- **Money:** in the number, the largest coin is large and the others small. In a list, gold, silver and copper have a column each.
- **Pictures before words:** a share is a bar, an item is its icon at 24 with an edge in its quality color.
- **Spacing:** 4, 8, 12, 16. 12 inside the border, 16 between groups, at most 8 inside one. Rows at least 28 high, buttons at least 24.
- **Buttons:** own flat buttons with the states of the build sheet. A window that stands on its own can be dragged and has a `UIPanelCloseButton` at the top right.
- **A value that is not final** is dimmed to alpha .65 as a whole, coins included.
- **Motion and sound:** new values show at once. Bars glide, and a light behind the number fades in 0.3 seconds. Nothing moves on opening, closing or pointing. No sounds of our own.

## Quality bar

The window should feel modern and rich, and be easy and pleasant to use. It does when each of these is true:

- [ ] **One thing is seen first.** The number the player came for is at least 1.5 times the body size, and nothing else is as large or as bright. It still stands out when the picture is shrunk to a quarter.
- [ ] **It shows, not only tells.** At least one element besides text and lines carries information at a glance, such as a bar for each quality's share or an item icon. Decoration that says nothing comes out.
- [ ] **It belongs to this addon.** If the layout would suit a damage meter as well with other words, it is not finished.
- [ ] **Spacing has a system.** All gaps come from one short scale, and the gap between groups is at least twice the gap inside one.
- [ ] **Everything clickable answers.** Rest, hover, pressed and disabled look different, and not by color alone. Hover shows at once. Nothing looks clickable that is not.
- [ ] **Motion explains.** It follows a click or a changed value, lasts 0.1 to 0.3 seconds, slows down at the end, never repeats and never moves what the player is about to click. The final values are readable without waiting for it.
- [ ] **It needs no manual.** A new player can say what the window shows and what each button does. The most common action takes one click.
- [ ] **Text stands out** from the brightest and the darkest spot behind it, at least 4.5 to 1.

"Rich" never outranks a hard rule or the accessibility check below.

## Hard rules

- **Quality color:** read `ColorManager.GetColorDataForItemQuality(quality)` every time you draw. Players can override these colors, and the client then replaces the whole color table, so a stored color goes stale. It can return nil: keep the font's own color then.
- **Redraw** when the client reports `ColorManager.OnColorDataUpdated`.
- **Never color alone.** Every row also shows the quality name.
- **Use the client's own words** where they exist, because they are already translated: `_G["ITEM_QUALITY" .. quality .. "_DESC"]`, `TOTAL`, `SELL_PRICE`.
- **Money:** `GetMoneyString(copper, true)`. It separates thousands and switches from coin icons to letters in colorblind mode. In a tooltip use `GameTooltip_AddMoneyLine(GameTooltip, copper)`.
- **Fonts:** font objects only, never `SetFont` with a file path. A font object switches to the right font per alphabet; a path does not.
- **Body text:** use the `UserScaledFontGame*` fonts. They follow the player's Text Size setting; the plain `GameFont*` ones do not. Not confirmed: how they look in an addon window. Check with a screenshot.
- **Only what the client can draw.** Use the means in `visual-means.md`: Blizzard's art or own shapes, whichever the chosen direction asks for. Ship an own image file only when neither can do it.
- **No symbols such as ✓ or ▾ in text.** Reported to show as empty boxes. Use a texture.
- **Say "vendor price", meaning the price the game lists.** Do not promise that a vendor pays it. That is not confirmed.

## Pick the surface

| Need | Default |
|---|---|
| The summary | Small movable panel on `UIParent`, with a close button. Its frame comes from the chosen direction |
| A window with a title bar, if a spec asks for one | `DefaultPanelTemplate` with `SetTitle()`. It has no close button of its own: add `UIPanelCloseButtonDefaultAnchors` |
| Detail about one row | `GameTooltip` |
| Opening it | `/baggregate`. If a spec asks for a click target, the addon compartment on the minimap; no minimap button library |
| Options, once there is a real one | Vertical Settings page |

Edit Mode: no documented way for addon frames to join it was found. Use a normal movable frame.

## Layout

- Give padding, row height and gaps named constants.
- Put labels on the left and amounts that are compared right-aligned in one column, so the digits line up. The one large number may stand elsewhere.
- Order rows Poor, Common, Uncommon, Rare, Epic, Legendary. Forever does not use Artifact and Heirloom.
- Rows must add up to the total. If an item of another quality turns up, give it a row instead of hiding it.
- Measure text to get row height and money column width. Fixed sizes break with larger text and with long German or Russian words. Never cut off money.
- Measure again when the client reports `TextSizeManager.OnTextScaleUpdated`.
- Keep the window on screen and draggable with the left button.
- Follow the player's UI scale. Never change it.
- Body text at least 10 at the normal Text Size, click targets at least 24 by 24. These are community guidance; no Blizzard number was found.
- For crisp 1px borders use `frame:SetRoundLayoutToNearestPixel(true)`. `PixelUtil.SetSize`, `SetWidth`, `SetHeight` and `SetPoint` are marked deprecated.

## States to design

Decide what each one looks like before any code is written:

1. Bags are empty.
2. Some items are still loading. It must not look like zero, and the total must not look final.
3. Nothing in the bags has a vendor price.
4. Only one quality is present.
5. All six qualities are present.
6. The total is very large, for example 123,456 gold 78 silver 90 copper.

Add the states the feature brings with it, such as a paused session.

## Tooltips

- `GameTooltip:SetOwner(row, anchor)`, add the lines, then `GameTooltip:Show()`.
- `GameTooltip:Hide()` on `OnLeave`.
- Do not create tooltip frames of your own.

## Accessibility check

Run for every change to what the player sees:

- [ ] Colorblind mode on: money shows letters and every row is still understandable
- [ ] One quality color changed in the game options: the row follows without `/reload`
- [ ] Text Size at maximum, which is 200%: nothing overlaps or is cut off
- [ ] UI scale at minimum and at maximum
- [ ] Escape closes the window
- [ ] The longest labels fit

## Screenshot review

1. The screenshot should also show a Blizzard window at the same scale. If it does not, ask for one that does.
2. Compare it with the approved mockup and build sheet, if there are any: alignment, spacing, text size, borders, colors.
3. Name each defect with the frame and the constant to change.
4. Do not describe a look you have not seen.

---
Adapts ideas from (MIT): toresoysal/wow-forever-addon-creator, danieldichterheineman/wow-addon-skills, Wafhi3n/wow-addon-workspace, elithrar/dotfiles, V2-VanishsVault/VaultUI, bdbch/wow-skills.

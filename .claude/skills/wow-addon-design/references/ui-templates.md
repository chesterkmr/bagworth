# UI templates, fonts and settings on Forever

Checked against build 1.60.1 (71542). Paths are below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`. Line numbers move with new builds: search for the name.

## Templates

In `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml` unless a path is given.

| Template | Use it for | Line |
|---|---|---|
| `BackdropTemplate` | Plain panel; set the look with `SetBackdrop` | `Blizzard_SharedXML/Backdrop.xml:5` |
| `DefaultPanelTemplate` | Window with title bar and rock background. No close button | 528 |
| `DefaultPanelFlatTemplate` | The same with a flat background | 549 |
| `UIPanelCloseButtonDefaultAnchors` | Close button that places itself in the top right corner | 153 |
| `UIPanelCloseButton` | Close button you place yourself | 148 |
| `ButtonFrameTemplate` | Large window with portrait corner, close button, inset and room for bottom buttons | 711 |
| `PortraitFrameTemplate` | Window with portrait corner and close button | 658 |
| `InsetFrameTemplate` | Sunken content area inside a window | 389 |
| `NineSlicePanelTemplate` | Border only | 381 |
| `UIPanelButtonTemplate` | Standard push button | 315 |
| `UISliderTemplateWithLabels` | Slider outside the Settings page | 345 |
| `PanelTabButtonTemplate` | Tab below a window | 932 |
| `PanelDragBarTemplate` | Drag handle | 1628 |
| `PanelResizeButtonTemplate` | Resize corner | 1642 |
| `TooltipBackdropTemplate` | Dark box with the border of a tooltip, as around the previews on the options page | `Blizzard_SharedXML/SharedTooltipTemplates.xml:111` |
| `SettingsCheckboxTemplate`, `SettingsDropdownWithButtonsTemplate` | Box to tick, and list with an arrow on each side, as on the game's options pages | `Blizzard_Settings_Shared/Blizzard_SettingControls.xml:80, 191` |

`SetTitle()` comes from `TitledPanelMixin` (`Blizzard_SharedXML/PortraitFrame.lua:12`), which both `DefaultPanel` templates include.

## Fonts

Sizes are for Latin text at the normal Text Size. Other alphabets can differ by a point or two.

Our windows use five fonts of our own from `Fonts.xml`. Each inherits a font of the game, and with it its color, its shadow and the letters of every language. `ns.applyTextSize` in `UI.lua` sets their height.

| Ours | Inherits | Size |
|---|---|---|
| `BaggregateFontNormal` | `GameFontNormal` | 12 |
| `BaggregateFontHighlight` | `GameFontHighlight` | 12 |
| `BaggregateFontHighlightSmall` | `GameFontHighlightSmall` | 10 |
| `BaggregateFontDisable` | `GameFontDisable` | 12 |
| `BaggregateFontNumber` | `NumberFontNormalRight` | 14 |

A sixth one also needs its name in the list in `UI.lua`, or it keeps its height. No font there may be marked `canBeUserScaled`: the game would then set its height too.

The game's own. Do not use those in the left column in our windows: they follow the game's Text Scale and not our Text Size.

| Scales with the game's Text Scale | Fixed twin | Size |
|---|---|---|
| `UserScaledFontGameNormal`, `UserScaledFontGameHighlight` | `GameFontNormal`, `GameFontHighlight` | 12 |
| `UserScaledFontGameHighlightRight` | `GameFontHighlightRight` | 12 |
| `UserScaledFontGameNormalSmall`, `UserScaledFontGameHighlightSmall`, `UserScaledFontGameDisableSmall` | `GameFontNormalSmall`, `GameFontHighlightSmall`, `GameFontDisableSmall` | 10 |
| `UserScaledFontGameNormalLarge`, `UserScaledFontGameHighlightLarge` | `GameFontNormalLarge`, `GameFontHighlightLarge` | 16 |

`Normal` is gold, `Highlight` is white, `Disable` is gray.

Source: `Blizzard_Fonts_Shared/Shared/FontStyles.xml:444-457`, sizes in `Fonts.xml` beside it. The scaling is in `Blizzard_AccessibilityTemplates/TextSizeManager.lua`.

## Options page

`Options.lua` builds three canvas pages, Baggregate and below it Price Row and Gathering: frames of our own that the game lays into its options. In `Blizzard_Settings_Shared/Blizzard_Settings.lua`:

| Call | Line |
|---|---|
| `Settings.RegisterCanvasLayoutCategory(frame, name)` | 162 |
| `Settings.RegisterCanvasLayoutSubcategory(category, frame, name)`, for the second and the third page. They need no `RegisterAddOnCategory` | 166 |
| `Settings.RegisterAddOnCategory(category)` | 134 |
| `Settings.OpenToCategory(categoryID, scrollToElementName)` | 144 |

- **A new setting is one more row,** drawn by hand with `addSwitch`, `addList` or `addButton`, which get the page they work on. The build sheet of `add-options-page` has all sizes, that of `add-highlight-row` those of the parts of the second page, and that of `space-price-row` where these stand now. From the top these are the preview, "Open with the bags", "Size", the heading "Prices in the Row" with the switch "Auction prices", and the heading "Signs in the Row" with the 19 boxes.
- **The order of the first page** is in the build sheet of `extend-gold-tracker`. From the top: Text Size with its preview and Window positions without a heading, because they are for everything. Under "Bags" the button to the page Price Row, "Item signs" and "Item highlight" with its preview. Under "This Character's Trackers" "Gold tracker", below it its switch "Auction prices", and "XP tracker".
- **The order of the third page,** Gathering, is in the build sheets of `mark-gathering-nodes` and `add-skill-to-beam`. From the top: one preview for both, 150 high, with the beam on the left and the signs of the radar on the right, then under "Herbs, Ore and Fish" the switch "Herbs and ore nearby", the squares of "Beam color" and the switch "Arrow to the beam", which both belong to it, and the switch "Radar".
- **How much room is left:** no page has a scroll bar, and each has 601. A row takes 35. The first page ends at 565, so **one more row fits, up to 600, and then it is full.** The second ends at 571 and is full. The third ends at 406, so five more rows fit, but only for what belongs to gathering. So a setting of the price row, and the second new one on the first page, need a scroll bar, a page of their own, or a place that another one gives up, and `designer` decides which.
- **A switch that belongs to the one above it,** as "Auction prices" does to "Gold tracker", is made with true as the last value of `addSwitch`: its label has the font `GameFontNormalSmall` and stands 15 further right, as the game does it. While the one above is off, it is gray without a note, because that one says why.
- **`addSwitch` can be gray.** Its `read` returns up to three values, for both switches "Auction prices" from `readTSMSwitch`: whether the setting is on, the note beside the box, nil for none, there the reason or else the credit, and true if the player cannot switch it now. Then the box is disabled, its art has no color and its label is gray, but tick, tooltip and the light strip stay. It is asked at every drawing of the page.
- **Each page has its own Defaults and its own `OnDefault`,** which puts back what stands on that page and nothing else. "All Settings" of the game calls all three, also those of the pages that are not visible. So `OnDefault` must not need a visible page.
- **The tooltip of "Item signs" is full too.** Its lower edge stands on the upper edge of its row, and the client pushes a tooltip that is too high down over the box. At an interface scale of 100% there is room for 249, and its list with the two marks takes up to 246 (worked out in decision 6 of `mark-boe-gear`, see check 3.6 there). So it has no room for another line: a new sign or mark needs another place for its explanation.
- **Not the page with a list** (`Settings.RegisterVerticalLayoutCategory`, line 154), although the game draws its rows by itself. Lists of addons break the search of the options: typing a word there can end in "blocked from an action only available to the Blizzard UI" (`github.com/Stanzilla/WoWUIBugs/issues/873`, reported on Forever too, build 70170). Another Forever addon notes the same for options hidden with a `shown` condition.
- **The price:** the search of the options does not find our settings.
- **Not `Settings.RegisterAddOnSetting`** either (line 174). It belongs to the list and writes the default into our saved table, so a later default would never reach anyone.
- Reported by another addon author: blocked actions with a list page while the controller UI is on. Whether our page is free of it is not confirmed, see check 5.3 of `add-options-page`.

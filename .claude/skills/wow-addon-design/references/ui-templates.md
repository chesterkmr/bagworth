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

`SetTitle()` comes from `TitledPanelMixin` (`Blizzard_SharedXML/PortraitFrame.lua:12`), which both `DefaultPanel` templates include.

## Fonts

Sizes are for Latin text. Other alphabets can differ by a point or two.

| Scales with Text Size | Fixed twin | Size |
|---|---|---|
| `UserScaledFontGameNormal`, `UserScaledFontGameHighlight` | `GameFontNormal`, `GameFontHighlight` | 12 |
| `UserScaledFontGameHighlightRight` | `GameFontHighlightRight` | 12 |
| `UserScaledFontGameNormalSmall`, `UserScaledFontGameHighlightSmall`, `UserScaledFontGameDisableSmall` | `GameFontNormalSmall`, `GameFontHighlightSmall`, `GameFontDisableSmall` | 10 |
| `UserScaledFontGameNormalLarge`, `UserScaledFontGameHighlightLarge` | `GameFontNormalLarge`, `GameFontHighlightLarge` | 16 |

`Normal` is gold, `Highlight` is white, `Disable` is gray.

Source: `Blizzard_Fonts_Shared/Shared/FontStyles.xml:444-457`, sizes in `Fonts.xml` beside it. The scaling is in `Blizzard_AccessibilityTemplates/TextSizeManager.lua`.

## Settings page

In `Blizzard_Settings_Shared/Blizzard_Settings.lua`. Blizzard's own guide with examples is `Blizzard_ImplementationReadme.lua` in the same folder.

| Call | Line |
|---|---|
| `Settings.RegisterVerticalLayoutCategory(name)` | 154 |
| `Settings.RegisterAddOnSetting(category, variable, variableKey, variableTbl, variableType, name, defaultValue)` | 174 |
| `Settings.CreateCheckbox(category, setting, tooltip)` | 388 |
| `Settings.CreateSlider(category, setting, options, tooltip)` | 404 |
| `Settings.RegisterAddOnCategory(category)` | 134 |
| `Settings.OpenToCategory(categoryID, scrollToElementName)` | 144 |

- Use the vertical page. Another addon author reports blocked actions with it when the controller UI is on. Not confirmed: test once with the controller UI, and move to a canvas page only if it happens.
- Do not hide options with a `shown` condition. Another Forever addon notes that it taints the options search.

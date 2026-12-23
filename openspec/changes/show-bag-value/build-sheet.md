# Build sheet: bag panel, layout "Purse" in the game's own look

Approved by the owner on 2026-12-22. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. "Scaled 14" is `TextSizeManager:GetScaledValue(14)`. Paths are below `Interface/AddOns/` in the UI source named in `visual-means.md` ("VM"), build 1.60.1 (71542). SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml`, FS = `Blizzard_Fonts_Shared/Shared/FontStyles.xml`, CC = `Blizzard_UIPanels_Game/Camelot/`, MT = `Blizzard_Menu/MenuTemplates.lua`. Nothing here was run in game.

## Parts
**Content** is the area 18 from the left edge of the frame, 14 from the right and bottom, 20 from the top. The background starts 6 inside the frame on the left and 2 on the right (SUP:551), so this leaves 12 on both sides.

| Part | Made of | Layer, place, size |
|---|---|---|
| Frame | `BaggregatePanel`, child of `UIParent`, template `DefaultPanelFlatTemplate` (SUP:549): metal corners and flat background of the bags (SUP:670), without portrait and close button. Not in `UIPanelWindows`, no bag template | Strata `MEDIUM`, toplevel, takes mouse clicks, all like the bags (`Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:313`). Clamped to the screen, hidden at first. The template sets the levels: background 0, border 500, title 510. Ours lie between |
| Title | The template's `TitleContainer.TitleText`, set with `SetTitle` | Clear its points, then `LEFT` and `RIGHT` of its container. From the template it hangs 5 below the top, which is too low for larger text |
| Light behind the number, and its flare | Twice the atlas `UI-Character-Info-ItemLevel-Bounce`, behind Item Level in CC`CharacterFrame.xml:507` | Light: `BACKGROUND`, no tint, content width, 3 more than the number's row above and below. Flare: `BORDER`, same place, blend mode `ADD`, tint 1, .82, 0, alpha 0 except in motion |
| Number | One text | `ARTWORK`, centred on the content, one line |
| Bar box | Atlas `common-stat-bar-BG`, `Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml:16` | `BACKGROUND` of an own frame, content width + 8 (4 beyond on each side), 29 high |
| Bar | One `StatusBar` per quality, texture `common-stat-bar-white` | Children of the box: 6 from its left and right, 15 high, centred. Poor has the highest frame level, each next quality one less |
| Bar mask, bar edges | Mask: `CreateMaskTexture`, atlas `common-stat-bar-Mask`, both wrap modes `CLAMPTOBLACKADDITIVE` (same file `:25`). Edge: black, 2 wide | One mask covers the box and is added to the texture of every bar. Edge: `OVERLAY` of each bar, at the inner right end of its filling (`GetStatusBarTexture()`) |
| Loading note, sentence | One text each | `ARTWORK`, centred on the content. The sentence wraps at `GetScaledValueWeighted(160, { useScaleWeight = true })`, 240 at 200% |
| Row | Frame with `EnableMouseMotion`, no clicks | Content width + 12 (6 beyond on each side) |
| Light strip | Atlases `charactercreate-customize-dropdown-linemouseover-side` (6 wide, right one mirrored with texture coordinates 1, 0, 0, 1) and `-middle`, CC`SkillsFrame.xml:70-95` | `BACKGROUND` of the row, all of it. White, alpha .20, only while pointed at |
| Item picture | Item icon, over it `Interface\Common\WhiteIconFrame`, `Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:43` | 24 by 24 at the left end of the content, centred in the row. Icon `ARTWORK`, border `OVERLAY`, same size |
| Name, coins | Four texts in the row | `ARTWORK`, one line. Name 8 right of the icon. Copper ends at the right end of the content, silver 8 left of the copper column, gold 8 left of the silver column |
| Filter | `WowStyle1FilterDropdownTemplate`, `Blizzard_Menu/Mainline/MenuTemplates.xml:66` | Left end of the content, H - 4 high, centred in the button row. Its art reaches 4 beyond it, so `SetHitRectInsets(-4, -4, -4, -4)` makes all of it clickable (26 high) |
| Marks | Six flat textures, each on a black one 1 larger on every side | `ARTWORK` over `BORDER`. First one 10 right of Filter, 4 wide, 4 apart. Lower ends on one line, 5 below the middle of the button row |
| Tracker (`track-earnings` only) | `UIPanelButtonTemplate`, SUP:315 | Right end of the content, H high, text + 28 wide, `SetHitRectInsets(0, 0, -1, -1)` |

## Layout
| From top to bottom | Height | Gap above |
|---|---|---|
| Title bar | 20, fixed | |
| Number | scaled 24 + 2 | 12 |
| Bar box | 29, its art has about 5 empty above and below | 4, without number 16 |
| Loading note | the base height of the small font, scaled: 10 for Latin and Cyrillic, 11 for Korean, 15 for Chinese | 0 |
| Rows, no gap between them. Or the sentence | each row the larger of 28 and scaled 14 + 8. Sentence: its text | 12 |
| Buttons | H = larger of 22 and scaled 12 + 8 | 16 |

**Width** = 32 + the widest of 220, number, row and buttons. Row = 24 + 8 + name + 16 + gold + 8 + silver + 8 + copper. Buttons = Filter + 10 + 44 for the marks, whether shown or not, with Tracker + 16 + Tracker. With four rows the panel is **252 wide and 267 high**.

The name column fits the longest of the six names, shown or not. Silver and copper always fit two digits with their coin. While the panel is open, the gold column, the number and the panel only grow. Opening it, a new text size and colorblind mode measure anew.

**Place.** Left of the bags with 11 between the frames, above them with 8, Blizzard's gaps between two bags (`Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1400, 1404`). Panel and bags have the same border art with the same offset. `/baggregate` alone: bottom edge **440** below the top of the screen, centred. The tallest panel is 425 high, in Chinese 435: six rows, 200% text, loading. Always anchored at the bottom edge.

## Text
| Text | Font object | Color | Wording |
|---|---|---|---|
| Title | `GameFontNormal` from the template. It does not follow Text Size: `SetFontHeight(TextSizeManager:GetScaledValueWeighted(12, { useScaleWeight = true }))`, 18 at 200%, because the title bar cannot grow | gold, from the font | `SELL_PRICE` |
| Number | `NumberFontNormalLarge`, FS:393, then `SetFontHeight` with the scaled 24 (VM "Text") | white, from the font | `GetMoneyString(total, true)` |
| Quality name | `UserScaledFontGameNormal` (12), left | gold, pointed at `HIGHLIGHT_FONT_COLOR`. Never the quality color: Rare and Epic are too dark to read | `_G["ITEM_QUALITY" .. quality .. "_DESC"]` |
| Row amounts | `UserScaledFontNumberNormalRight` (14), FS:461, right | white, from the font | `GetMoneyString(part, true)` per coin, `part` in copper: 21 gold is 210000. Zero is an empty text, `GetMoneyString(0)` would show "0" |
| Loading note | `UserScaledFontGameHighlightSmall` (10) | white | `RETRIEVING_ITEM_INFO` |
| Sentences | `UserScaledFontGameHighlight` (12) | white | "Your bags are empty." / "Nothing in your bags has a vendor price." / "Every quality in your bags is switched off." |
| Filter | `UserScaledFontGameNormal`, disabled `UserScaledFontGameDisable`. After creating it: set both as `baseFontObject` and `disableFontObject`, put the first on `Text`, `resizeToTextPadding` = 48, `Text` height 0 and only `CENTER` (Blizzard: `Blizzard_SocialUIShared/SocialUISharedTemplates.lua:127`), then `SetText(FILTER)`. That last call sets the width (MT:740), so repeat it after a new text size | gold | `FILTER` |
| Menu | Does not follow Text Size by itself. `AddInitializer` per checkbox: `button.fontString` gets `UserScaledFontGameHighlight`, the larger of 20 and scaled 12 + 8 as height, then `SetTextToFit`. Return nothing, then the menu measures the entry (`Blizzard_Menu/Menu.lua:1031-1050`) | white | the quality names |
| Tracker | `UserScaledFontGameNormal`, `-Highlight`, `-Disable` as normal, highlight and disabled font | gold, pointed at white | "Tracker" (ours) |

## States
| State | Changes |
|---|---|
| Normal | Range of every bar 0 to 1, value = its own share plus all shares before it. A quality without a row has the value of the bar before it. Bar edges hidden on the last visible bar and on bars without a row. Tint of bar, icon border and mark: `ColorManager.GetColorDataForItemQuality`, white if it returns nothing. Same color as in the row's bar, even though the bags draw Common darker and Poor without a border |
| Row pointed at, at once | Light strip, name white, all other bars at 32% of their color (color, not alpha) |
| Some loading | Number with its coins at alpha .65. All bars end 26 earlier (32 from the right edge of the box) and show the empty bar. Note |
| All loading | No number, light or rows. All bars 0, note |
| Empty, no price, all switched off | No number, light or rows. All bars 0, sentence |
| A quality is switched off | All six marks appear. On: 10 high in the quality color. Off: 2 high in `DISABLED_FONT_COLOR`. None is off: no marks |
| Colorblind mode | `GetMoneyString` writes letters by itself. Draw and measure anew with `CVarCallbackRegistry:RegisterCallback("colorblindMode", ...)`: it fires after the value `GetMoneyString` reads is updated (`Blizzard_SharedXMLBase/CvarUtil.lua:132-143`) |
| Filter, Tracker | Pointed at, pressed, disabled, menu open: from the templates |

- **No red X on Filter.** The template has a hidden reset button (`Blizzard_Menu/Mainline/MenuTemplates.xml:83`). Only `ValidateResetState` shows it, and only if an is-default callback was set (MT:953-957). So never call `SetIsDefaultCallback` and never show `ResetButton`. The marks are the only sign.
- **Menu:** `SetMenuAnchor(AnchorUtil.CreateAnchor("BOTTOMRIGHT", panel, "BOTTOMLEFT", -10, 4))` (`Blizzard_Menu/DropdownButton.lua:170`). Its art reaches 10 beyond it (`Blizzard_Menu/Mainline/MenuTemplates.lua:57`). `CreateCheckbox` keeps it open while boxes are ticked (MT:369-380). A second click on Filter closes it (`DropdownButton.lua:100-106`), and so does hiding the panel (`Blizzard_Menu/Menu.lua:2542-2554`): no code of ours.

## Motion and sound
- **Amounts change while the panel is open:** `SetValue(value, Enum.StatusBarInterpolation.ExponentialEaseOut)`. The client sets the speed; the mockup shows 0.25 s. Not on opening: then the values are set at once.
- **The total changes:** the new number is there at once. The flare fades from alpha .3 to 0 in 0.3 s, `OUT`. Not on opening, not while items load. Opening, closing and pointing have no motion. **Sound:** only what the menu plays itself.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Frame, title and edges line up with the bag | `/loot` opens a game window with the same template. Then our panel beside combined and separate bags | Change 18 and 14, or the title's offset |
| Bar: art stretched to 228, edges between parts, tint not louder than the number, glide | Skills in the character window. Then sell an item | Colors times .8. Glide too slow: `Immediate` |
| Light behind the number, at rest and flaring | Item Level in the character window | Leave it out at rest |
| Filter: arrow clear of the word at 48, art at 28 high, left edge under the bar's; menu place | Filter at a class trainer. Then 100% and 200% | 60 instead of 48, panel at least 264 wide |

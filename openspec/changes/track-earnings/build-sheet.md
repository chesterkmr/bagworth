# Build sheet: tracker window, layout "Ledger" with Total

Approved by the owner on 2026-12-22. What is marked "Added" came after a report from a tester and was approved on 2026-12-23. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. "Scaled 14" is `TextSizeManager:GetScaledValue(14)`. Paths are below `Interface/AddOns/`, build 1.60.1 (71542). SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml`, FS = `Blizzard_Fonts_Shared/Shared/FontStyles.xml`, TM = `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua`, GS = `GlobalStrings/enUS.lua` of the dump. "As Purse" = as in the [build sheet of the bag panel](../show-bag-value/build-sheet.md), same art, same source line. Nothing here was run in game.

## Parts
**Content** as Purse: 18 from the left edge of the frame, 14 from the right and bottom, 20 from the top.

| Part | Made of | Place, size |
|---|---|---|
| Frame | `BaggregateTracker`, child of `UIParent`, `DefaultPanelFlatTemplate` (SUP:549). The game's own loot window is the same template, movable (`Blizzard_FrameXML/Mainline/LootHistory.xml:193`) | Strata `MEDIUM`, toplevel, takes the mouse, movable, clamped, dragged with the left button anywhere outside the buttons. First place: `LEFT` of `UIParent`, 16, 0, clear of the bags |
| Title, close button | `TitleContainer.TitleText`, anchored as Purse. `UIPanelCloseButtonDefaultAnchors` (SUP:153) with **an `OnClick` of our own** that hides the frame, as the stopwatch does (TM:585). The template's own calls `HideUIPanel`, which an addon may not do in combat (`Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:854`) | Size and place of the button come from the template, we set neither. On Forever 28 by 28 at `TOPRIGHT` 0, 3: `Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5` replaces the 24 by 24 of the Mainline file. It ends 25 below the top edge, the number starts at 28 |
| Light | Atlas `UI-Character-Info-ItemLevel-Bounce`, as Purse, no flare | Content width, behind number and clock, 3 more above and below |
| Number, clock | One text each | Number centred on the content. Clock: left-aligned in a box as wide as "00:00:00", the box centred, so only the digits that change move |
| Bar box, bar, mask, edge | As Purse: `common-stat-bar-BG`, `-white`, `-Mask`. Two `StatusBar`s, coins above items | Box content width + 8, 29 high |
| Paused | One text in the middle of the bar, above both bars. The game's own bar has its text there (`Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml:36`) | |
| Row, light strip, icon border, columns | As Purse. No mouse on the rows. The strip here is the flash, on an own frame inside the row | Content width + 12 |
| Row icons | Coins `Interface\Icons\inv_misc_coin_01` (`Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:715`), items `Interface\Icons\Inv_misc_bag_08`, the backpack (`Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:938`). Over both `Interface\Common\WhiteIconFrame` in the color of the bar | 24 by 24 |
| Divider | Atlas `Options_HorizontalDivider` (`Blizzard_Settings_Shared/Blizzard_SettingsList.xml:19`) | Content width, 1 high |
| Start / Pause / Resume, Reset | **One** `UIPanelButtonTemplate` (SUP:315) that changes its word. Reset: a second one | Left end of the content, H high, widest of the three words + 28 wide. Reset 8 right of it, text + 28 wide. Both `SetHitRectInsets(0, 0, -1, -1)` as Tracker, so 24 high to click |
| History, **later** (`keep-session-history`) | `UIPanelButtonTemplate` | Right end of the content, as Tracker on the bag panel. Until then the place stays empty; it needs 16 to Reset |

## Layout
| From top to bottom | Height | Gap above |
|---|---|---|
| Title bar | 20, fixed | |
| Number | scaled 24 + 2 | 8 |
| Clock | scaled 14 + 2 | 0 |
| Bar box | 29 | 0 |
| Note line, **always reserved** | the base height of the small font, scaled: 10 for Latin and Cyrillic, 11 for Korean, 15 for Chinese | 0 |
| Coins, Items | each the larger of 28 and scaled 14 + 8 | 4, then 0 |
| Line under Items, always there | as the note line. Starts at the name, 3 below its lower edge | |
| Divider | 1 | 6 |
| Total: no icon, name in line with the other names | the larger of 24 and scaled 14 + 8 | 1 |
| Buttons | H = larger of 22 and scaled 12 + 8. Then 14 to the edge | 12 |

**252 wide, 254 high** at the normal Text Size, 352 high at 200%. In Chinese, where small text and names are higher, about 266 and 375. **Width** = 32 + the widest of 220, a row, the buttons, the note line, 32 + the line under Items. Measure every text this window can show and a gold column for 88,888, whether shown or not. Then no state and no amount moves a button. Measure anew each time the window opens, for a new text size and for colorblind mode: a change of either while it is closed would be missed otherwise. The top left corner stays in place each time.

## Text
| Text | Font object | Color | Wording |
|---|---|---|---|
| Title | As Purse: 12, grows half as fast | gold | "Gold per Hour" (ours) |
| Number | `NumberFontNormalLarge` (FS:393), scaled 24 | white | `GetMoneyString(perHour, true)`. From 1 gold up rounded down to full silver, so the copper does not twitch. "--" |
| Clock | `UserScaledFontNumberNormalRight` (14, FS:461), left-aligned | white | `HOURS_MINUTES_SECONDS` (GS:11207), filled with hours that go on past 24, minutes and seconds, or "--", centred. Not `SecondsToClock`: it leaves out whole days (`Blizzard_SharedXML/TimeUtil.lua:316-333`) |
| Paused | `GameFontHighlight`, 12, grows half as fast, 18 at 200% | white | `QUEUED_STATUS_SUSPENDED` = "Paused" (GS:17929) |
| Note line | `UserScaledFontGameHighlightSmall` (10), centred | white | "Some loot could not be counted." Without that, in the first minute: "Shown after one minute." **Added,** without both, once a group share was counted: "Coins: your share, whoever loots." (all ours). Without a session: what Reset did, see the [sheet of the history](../keep-session-history/build-sheet.md), "The tracker window" |
| Row names | `UserScaledFontGameNormal` (12) | gold | "Coins" (ours), `ITEMS` (GS:12661), `TOTAL` (GS:23211) |
| Row amounts | As Purse. Zero shows "0" with the copper coin. "--" ends at the right end of the content | white | |
| Line under Items | `UserScaledFontGameHighlightSmall` (10) | white | `SELL_PRICE` (GS:19083), `RETRIEVING_ITEM_INFO` (GS:18751) or "Not counted in this language" (ours) |
| Buttons | `UserScaledFontGameNormal`, `-Highlight`, `-Disable`, as Tracker | gold | `START` (GS:22262), "Pause", "Resume" (ours), `RESET` (GS:18682), later `HISTORY` (GS:11144) |

## States
| State | Changes |
|---|---|
| No session | No light. Bars 0. Number, clock and all amounts "--". Start. Reset disabled |
| Running | Light on. Bars in full color: coins `NORMAL_FONT_COLOR`, items .7, .7, .7. Each share above zero at least 3%. Pause |
| First minute | Number "--", note line. Nothing looted yet: bars 0, amounts 0 |
| Paused | **Three signs without color: light off, bars at 32% of their color (`BAR_DARKENED`), the word in the bar.** Resume |
| Item information loading | Number, items and Total at alpha .65, words under Items. Appears with the next tick or button press, not with the loot itself, so short waits do not flicker. Goes at once when the price is there. The bar keeps its full width, unlike Purse: here it would jump with every new item |
| Loot not counted | Note line, until Reset. Can come together with one of the texts under Items, never with a third |
| **Added:** coins in a group | Note line, from the first counted coins that the game reports with `LOOT_MONEY_SPLIT` (GS:13894, a text of its own in all ten languages of the dump) until Reset, also after a pause, `/reload` and leaving the group: the shares are still in Coins. Last in rank, so "Some loot could not be counted." and the first minute take its place. It comes with the flash of Coins, without motion of its own. **Playing alone: never, the line stays empty** |
| Only coins counted | Items "--", words under Items, bar all coins. Total = Coins |
| Tracker on the bag panel | Window open: `Left`, `Middle` and `Right` stay on `Interface\Buttons\UI-Panel-Button-Down`. The template puts `-Up` back in `OnMouseUp` and `OnShow` (`Blizzard_SharedXML/SecureUIPanelTemplates.lua:52-68`), so set it again after both and whenever the window opens or closes |

## Motion and sound
- **Clock:** the one-second ticker. No `OnUpdate`. **Number:** new when loot is counted, on a button, when the window opens, and every 10 counted seconds. Total divided by the counted time, both as they are at that moment.
- **Loot:** the new amount is there at once. The strip of the row that grew fades from alpha .2 to 0 in 0.3 s, `OUT`. Total does not flash. The bars glide with `Enum.StatusBarInterpolation.ExponentialEaseOut`. Nothing moves on opening. No sound for loot.
- **Sound,** as the stopwatch (TM:240-247, 585-588, 698-711): Start, Resume and opening with Tracker `IG_MAINMENU_OPTION_CHECKBOX_ON`, Pause and Reset `..._CHECKBOX_OFF`, closing `IG_MAINMENU_QUIT`.

**Shared with `UI.lua`:** frame with title, light, number font, bar box with mask and edge, strip, row with icon and coin columns, column measuring, `coinText` (with a zero), the heights of title, number, note line, rows and buttons, the red button (`ns.createButton`, `ns.fitButton`), the size constants. Not shared: the redraw on Text Size and colorblind mode, each window has its own (design decision 11).

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Gray and gold bar quieter than the number, "Paused" readable in it | Start, loot, Pause | Colors times .8 |
| Light on and off seen from the corner of the eye; flash not disturbing in a fight | Pause and Resume while looking at the character. Loot in a fight | Flash from alpha .12 |
| Clock stands still except its digits | Watch ten seconds | Box as wide as "88:88:88" |
| X, dragging and all buttons during combat, no "action blocked" | In a fight | Report it, no workaround |
| Tracker stays pressed in after click, after closing the bags, after X | Bag panel | Set it one frame later with `C_Timer.After(0)` |
| **Added:** the group note comes with the first share, also when another member loots, and never alone | In a group, let the other one loot. Then a session alone | Report the line in the chat |
| 200% text and colorblind mode, coin and bag icon, divider | Settings, then beside the bag panel | Correct the sheet |

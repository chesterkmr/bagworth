# Build sheet: the options page

Approved by the owner on 2026-12-24, with two answers: a right-click at the minimap always opens the options, and Defaults and Reset Position both ask first. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. Paths are below `Interface/AddOns/`, build 1.60.1 (71542). S = `Blizzard_Settings_Shared/`, SP = `S/Blizzard_SettingsPanel`, SL = `S/Blizzard_SettingsList`, SC = `S/Blizzard_SettingControls`, SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates`, MT = `Blizzard_Menu/MenuTemplates`, TT = `Blizzard_SharedXML/SharedTooltipTemplates.lua`, GS = `GlobalStrings/enUS.lua` and AI = `AtlasInfo.lua` of the dump, POP = `Blizzard_StaticPopup/StaticPopup.lua`, GD = `Blizzard_StaticPopup_Game/GameDialog`. "As the panel", "as minimap" = as in the build sheets of show-bag-value and minimize-trackers. Nothing here was run in game.

## Where it is and how to get there
| What | How |
|---|---|
| Page | One frame of ours, `Settings.RegisterCanvasLayoutCategory(frame, "Baggregate")` (`S/Blizzard_Settings.lua:162`), then `Settings.RegisterAddOnCategory` (:134). Never the game's list page: lists of addons break the search of the options on Forever. The price: the search does not find these settings. The game puts it over its canvas (SP.lua:948-968): 665 by 601, from the anchors in SP.xml:4-110. No scroll bar: the content ends at 549 |
| Ways in | `/baggregate options`, last entry of Filter, right-click on the minimap entry, and the game's list under AddOns. `Settings.OpenToCategory(category:GetID())` (:144). **In a fight** opening is blocked for addons (`Blizzard_APIDocumentationGenerated/SettingsUtilDocumentation.lua:15-17`). Ask `InCombatLockdown()` (`RestrictedActionsDocumentation.lua:45`) first and write the chat line instead. It does not open by itself later |

## Head and rows
x from the left edge of the page, y from its top. All fonts are those of the game's own pages; they do not follow Text Scale, so the page does not grow. From top to bottom, y of the upper edge: Bag Panel 62, Open with the bags 116, Item highlight 151, Preview 186 (53 high), Trackers of This Character 248, Gold tracker 302, XP tracker 337, All Windows 372, Text Size 426, Preview 461 (53 high), Window positions 523.
| Part | Made of | Place, size |
|---|---|---|
| Name, line | "Baggregate", `GameFontHighlightHuge` 20, white. `Options_HorizontalDivider` 630 by 1 (SL.xml:4-60, :19) | Name at 7, 22. Line in the middle, y 50 |
| Defaults | `UIPanelButtonTemplate` (SL.xml:27), `SETTINGS_DEFAULTS` (GS:19114). Ours, because the game hides its own on such a page | 96 by 22, right edge 36 from the right, y 16 |
| Heading | `GameFontHighlightLarge` 16, white (SC.xml:12-35) | 45 high, text at 17, 16 below its top |
| Row | 26 high, 9 apart (SL.lua:44-47), from x 10, 635 wide, middle at 327.5. Pointed at: white .1 from 0 to 640 (SC.xml:4-10), not on the two Preview rows | first heading at y 62 |
| Label | `GameFontNormal` 12, gold, no wrap (SC.lua:355-360) | from 47 to 242. Child row "Preview": `GameFontNormalSmall` 10, from 62 (indent 15, SC.lua:1) |
| Checkbox | `SettingsCheckboxTemplate` (SC.xml:80-97) with its sounds (SC.lua:656-663). A click on the label switches too. Note beside it: `GameFontHighlightSmall` 10, white | 30 by 29, left edge 247.5. Note from 286, to 645 at most |
| List with arrows | `SettingsDropdownWithButtonsTemplate` (SC.xml:171-191), entries `CreateHighlightRadio` (MT.lua:483): chosen gold, others light gray. Arrows stop at both ends | list 220 by 25 from 281, arrows 26 by 25, all from 250 to 531 |
| Button | `UIPanelButtonTemplate` | 200 by 22, from 287.5 (SC.lua:946-1012) |

## The two previews
Box: `TooltipBackdropTemplate` (`Blizzard_SharedXML/SharedTooltipTemplates.xml:111`), 281 by 53, x 250 to 531, in line with the arrows. The game shows its own Text Scale sample in the same frame (`Blizzard_SettingsDefinitions_Shared/Mainline/TextSizePreview.xml:3`).
| Preview | Content |
|---|---|
| Highlight | Six slots of 37, 5 apart, in the middle. Background `bags-item-slot64` (`Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.xml:571`), icon, border `WhiteIconFrame` in the quality color, none on Poor, gray on Common, as in the bags. From the left: Poor lit, dark, Common lit, Uncommon lit, dark, Rare lit. Only pictures: no tooltip, no click. **Icons**, in this order, from `Interface\Icons\`: `INV_Misc_Bone_Skull_02` (`Blizzard_FrameXML/Mainline/AlertFrameSystems.lua:1088`), `INV_Misc_Note_02` (`Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:541`), `INV_Scroll_04` (`Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:122`), `INV_Helmet_08` (`Blizzard_GroupFinder/Mainline/PVEFrame.lua:188`), `INV_Misc_Coin_02` (`AlertFrameSystems.xml:867`), `INV_Misc_PocketWatch_01` (`Blizzard_TimeManager/Mainline/Blizzard_TimeManager.xml:56`) |
| Text size | One row of the bag panel: pocket watch 24 by 24, `ITEM_QUALITY3_DESC` in gold 12, `GetMoneyString(42000, true)` in the number font 14, both times the chosen size. 14 from the box on both sides. The box has room for 200%, so nothing moves. In colorblind mode letters |

## Settings
Changes count at once; Close keeps them. No motion on the page, no pulsing in the bags. **Defaults** sets the first five back, the trackers for this character only. **`OnDefault` of the frame does the same at once, without our box:** the game calls it for "All Settings" on any page (SP.lua:2-3, 459-498, 600), and has asked by then. A saved value the addon does not know counts as the default.
| Setting | Choices, first is the default | Saved | Takes effect |
|---|---|---|---|
| Open with the bags | on, off | account | Next time bags open or close. Off: `/baggregate` opens the panel, and it still closes with the bags |
| Item highlight | Glow, Strong glow, White frame, Only darken the rest, Off (`OFF`) | account | At once, preview too |
| Gold tracker, XP tracker | on, off | character | At once, see below |
| Text Size (`HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE`, GS:12194) | Same as the game, then the client's words for Small .8571, Medium 1, Large 1.1429, Extra Large 1.4286, Huge 1.7143, Gigantic 2 (GS:97-103, `Blizzard_SettingsDefinitions_Shared/Mainline/Text.lua:74-79`) | account | At once in the bag panel, Filter menu, trackers and history. Replaces the game's value, never multiplies it. Upper left corners stay as with Text Scale today |
| Window positions | Button `RESET_POSITION` (GS:18694), gray while nothing was moved | nothing | Bag panel: side and place forgotten. Trackers and history of this character: `SetUserPlaced(false)` (`SimpleFrameAPIDocumentation.lua:1508`), then the places of the first time. Open or closed, small or large stay |

## Highlight looks, over the bag slots and in the preview
| Look | Matching items | All others, empty slots too |
|---|---|---|
| Glow | As today: `bags-glow-*` by quality, Poor and Common white, 39 of 37, `ADD` | black .6 |
| Strong glow | The same art twice, one over the other | black .6 |
| White frame | `Interface\Common\WhiteIconFrame`, no tint, 37 (`Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:43`) | black .6 |
| Only darken the rest | nothing | black .6 |
| Off | nothing | nothing. The row still gets its strip and its part of the bar stays lit. Its tooltip about closed bags goes away |

## A tracker that is off
| Place | Change |
|---|---|
| Session | Paused at the click if it runs, and kept. Switched on again: still paused, the window as it was before, open or closed. Nothing is counted for the time between. The chat line about paused sessions leaves this tracker out |
| Page, beside its box | Gold with a session: "Your session is paused and kept, and so is the history." Gold without: "The history is kept." XP with a session: "Your session is paused and kept." XP without: nothing |
| Bag panel, windows | Its button is gone, the other one stands in the right corner. Filter does not move. Both off: Filter alone. Width at least 252. Its window closes at once; with gold the history too, and nothing opens it |
| Minimap | Only the part of a tracker that is on, both amounts as today. **Left click** opens or closes, with its sounds as today: the gold tracker; with gold off the XP tracker; with both off the bag panel, as `/baggregate`. **Right click:** always this page, in a fight the chat line. Two green lines: "<Click for the gold tracker>", "<Click for the XP tracker>" or "<Click for the bag panel>", then "<Right-click for the options>". Replaces in the sheet of minimize-trackers, "Entry at the minimap": "Left button: gold tracker, right button: XP tracker, each opens or closes" and its two green lines. The entry cannot be taken away |

## Defaults and Reset Position ask first
The game's box (`StaticPopupDialogs`), one entry each, as our "Delete this session?" and as the game's box for its own Defaults, `GAME_SETTINGS_APPLY_DEFAULTS` (`S/Blizzard_Dialogs.lua:2`). **One difference:** no `fullScreenCover`, because that cover takes the mouse and the keys of the whole screen (GD.xml:163), so in a fight the player would stand still [concluded].
- **Reset Position:** "Reset the window positions?", empty line, "The places you chose for the bag panel, the trackers and the history are lost." **Defaults:** "Reset the settings on this page?", empty line, "The tracker switches are reset for this character only. Filter, window positions, sessions and the history stay." Buttons `RESET` "Reset" (GS:18682) and `CANCEL` "Cancel" (GS:3388).
- **Look and place** are the game's, sounds too: 320 wide, about 118 high, text white 12, buttons 120 by 21, in the middle, 135 below the upper edge of the screen (POP:935). Layer `DIALOG` (POP:910), so above the options (`HIGH`, SP.xml:4). It follows the game's Text Scale, not ours: at 200% 480 wide, up to about 223 high.
- **Escape** is Cancel: only the box closes, nothing changes, the options go with the next Escape (`Blizzard_GameMenuEsc/Blizzard_GameMenuEsc.lua:6`). **Options closed or another page chosen:** the page's `OnHide` closes the box (`StaticPopup_Hide`, POP:450), nothing changes. **A fight starts:** box and page stay and both buttons work, nothing of this is protected. Flags: `timeout` 0, `whileDead`, `hideOnEscape`; not `exclusive`, not `multiple`, as in the history. Each button first closes the box of the other, so there is never more than one.

## Texts
Tooltips: `SettingsTooltip`, `ANCHOR_RIGHT` of the label's half of the row, name white, text gold (`S/Blizzard_Settings.lua:289`, SC.lua:26-46). Defaults: under the button.
| Where | Text |
|---|---|
| Open with the bags | "The bag panel opens and closes together with your bags. When this is off, open it with /baggregate." |
| Item highlight | "How the items of one quality stand out in your bags while you point at its row on the bag panel." |
| Gold tracker | "Counts the gold you farm. When this is off, nothing is counted, and its button, its window, the history and its part of the minimap entry are gone. A running session is paused and kept." XP: "Counts the XP you gain. ...", without the history |
| Text Size | "For the bag panel, the trackers and the history. The game's own setting is Text Scale under Accessibility.", with `ACCESSIBILITY_FONT_SIZE_LABEL` (GS:100) and `ACCESSIBILITY_LABEL` (GS:108) |
| Window positions, Defaults | "Moves the bag panel and this character's trackers and history back to where they stood at first." Gray: "You have not moved any window." **Defaults:** "Sets everything on this page back to how it was at first." |
| Preview, Filter's last entry | `PREVIEW` (GS:16917). A divider (`CreateDivider`, `Blizzard_Menu/MenuUtil.lua:270`), then `OPTIONS` (GS:15215), a plain entry without a box that closes the menu |
| Chat | **In a fight:** "Baggregate: " and `ERR_NOT_IN_COMBAT` "You can't do that while in combat" (GS:8654). **`/baggregate tracker` or `xp` while off:** "Baggregate: The gold tracker is switched off. Switch it on again with /baggregate options.", "The XP tracker ..." |

## Later, not in this change: another addon
A row between the text sample and Window positions; the page then ends at 584 and is full. A second such row needs a scroll bar. Missing: label `GRAY_FONT_COLOR`, box gray (SC.lua:309-319), white note "TradeSkillMaster is not installed." or "TradeSkillMaster is switched off in the game's addon list." The choice is kept.

## To look at in the game
1. The page beside a page of the game: edges of title, line, labels, boxes and lists in line. 2. The six icons, and all five looks in preview and bags, on gray and white items and beside a new item that glows by itself. 3. Both lists and the arrows with mouse and with the controller UI, and afterwards the controller's buttons elsewhere. 4. The search of the options, before and after opening our page. 5. Every way in, in a fight and outside. Both boxes above the options, Escape, and a fight that starts while one is open. 6. Game at 200% with ours at Medium, and the other way round; the bag panel at Gigantic beside bags. 7. Reset Position, then `/reload` and login: the client must not bring the old places back. 8. German and Russian: `По умолчанию` in 96 is tight. 9. "All Settings" on a page of the game sets ours back too, without our box. 10. Whether the bags stay open behind the options, so that a change can be seen in the bags right away.

# WoW API confirmed for Forever

Read in Blizzard's UI source for build 1.60.1 (71542) on 2026-12-22, unless a row says otherwise. Nothing here was run in game.

Paths are below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`. `Docs/` stands for `Blizzard_APIDocumentationGenerated/`. Line numbers move with new builds: search for the name.

## Bags and items

| Name | Facts | Source |
|---|---|---|
| `C_Container.GetContainerNumSlots(bag)` | Returns the number of slots | `Docs/ContainerDocumentation.lua:313` |
| `C_Container.GetContainerItemInfo(bag, slot)` | Returns one table, or nothing for an empty slot | `:192`, fields `:766` |
| `C_Item.GetItemInfo(itemInfo)` | 18 returns, or nothing while the item loads | `Docs/ItemDocumentation.lua:626` |
| `Enum.BagIndex` | Keyring -1, Backpack 0, Bag_1 to Bag_4, ReagentBag 5, bank from 6 | `Docs/BagIndexConstantsDocumentation.lua` |
| `NUM_TOTAL_EQUIPPED_BAG_SLOTS` | Bags plus reagent bag: 5 | `Blizzard_FrameXMLBase/Constants.lua:170`; value from the client dump below |
| `Enum.ItemQuality` | Poor 0, Common 1, Uncommon 2, Rare 3, Epic 4, Legendary 5, Artifact 6, Heirloom 7, WoWToken 8 | client dump, `LuaEnum.lua:5104` |
| `Enum.ItemQualityMeta.NumValues` | How many qualities there are | read by `Blizzard_Colors/Mainline/ColorManager.lua:22` |

Fields of the `GetContainerItemInfo` table: `iconFileID`, `stackCount`, `isLocked`, `quality`, `isReadable`, `hasLoot`, `hyperlink`, `isFiltered`, `hasNoValue`, `itemID`, `isBound`, `itemName`. Only `quality` can be nil.

Returns of `C_Item.GetItemInfo` that matter here: 1 name, 2 link, 3 quality, 8 largest stack, 11 sell price in copper.

## Events

| Event | Payload | Source |
|---|---|---|
| `BAG_UPDATE` | `bagID` | `Docs/ContainerDocumentation.lua:661` |
| `GET_ITEM_INFO_RECEIVED` | `itemID, success`. Marked `SynchronousEvent`, which the source does not explain: it might fire inside `C_Item.GetItemInfo` | `Docs/ItemDocumentation.lua:1815-1816` |
| `ADDON_LOADED` | `addOnName, containsBindings` | `Docs/AddOnsDocumentation.lua:391` |
| `MERCHANT_SHOW` | none | `Docs/MerchantFrameDocumentation.lua:112` |
| `MERCHANT_CLOSED` | none | `Docs/MerchantFrameDocumentation.lua:96` |
| `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` | `type`, from `Enum.PlayerInteractionType`. Opens the bank window, for three types of banker. `BANKFRAME_OPENED` exists too, but the window does not depend on it | `Docs/PlayerInteractionManagerDocumentation.lua:113`, `Blizzard_UIPanels_Game/Shared/PlayerInteractionFrameManager.lua:171`, `Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua:111-135`, `Docs/BankDocumentation.lua:398` |

That `GetItemInfo` is answered only by `GET_ITEM_INFO_RECEIVED`, and `RequestLoadItemDataByID` only by `ITEM_DATA_LOAD_RESULT`, was observed on 1.60.1 by the author of the QuestieTrace addon.

## Color, text and money

| Name | Facts | Source |
|---|---|---|
| `ColorManager.GetColorDataForItemQuality(quality)` | Table with `r`, `g`, `b`, `hex`, `color`, or nil. Includes the player's own colors | `Blizzard_Colors/Mainline/ColorManager.lua:52` |
| `ColorManager.OnColorDataUpdated` | `EventRegistry` callback, no arguments | same file, `:16` |
| `TextSizeManager.OnTextScaleUpdated` | `EventRegistry` callback with the new scale | `Blizzard_AccessibilityTemplates/TextSizeManager.lua:140` |
| `EventRegistry:RegisterCallback(event, func, owner)` | `func` is called as `func(owner, ...)` | `Blizzard_SharedXMLBase/CallbackRegistry.lua:112` |
| `CVarCallbackRegistry:RegisterCallback("colorblindMode", func, owner)` | The same call for a console variable. Runs after the value that `GetMoneyString` reads has changed | `Blizzard_SharedXMLBase/CvarUtil.lua:132-143`, read in `Blizzard_SharedXML/FormattingUtil.lua:78` |
| `TextSizeManager:GetScaledValue(value)`, `GetScaledValueWeighted(value, { useScaleWeight = true })` | `value` times the player's Text Size. The second grows less | `Blizzard_AccessibilityTemplates/TextSizeManager.lua:125, 129` |
| `GetMoneyString(money, separateThousands)` | Text with coin icons, or letters in colorblind mode | `Blizzard_SharedXML/FormattingUtil.lua:72` |
| `COPPER_PER_SILVER`, `COPPER_PER_GOLD` | 100 and 10000 | same file, `:54, 56` |
| `GameTooltip_AddMoneyLine(tooltip, copper)` | Adds a white money line | `Blizzard_GameTooltip/Mainline/GameTooltip.lua:320` |
| `GameTooltip:SetOwner(frame, anchor)`, `IsOwned(frame)` | We use the anchor `ANCHOR_LEFT`. The whole interface shares this tooltip, so hide it only if `IsOwned` is true for a frame of ours | client dump, `WidgetAPI.lua:1213, 1204`; used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:2068`, `Blizzard_UIPanels_Game/Mainline/LootFrame.lua:465` |
| `GameTooltip_SetTitle(tooltip, text)`, `GameTooltip_AddNormalLine(tooltip, text)` | The first empties the tooltip and writes a line in `HIGHLIGHT_FONT_COLOR`, the second adds one in `NORMAL_FONT_COLOR` | `Blizzard_SharedXML/SharedTooltipTemplates.lua:128, 142` |
| `NORMAL_FONT_COLOR`, `HIGHLIGHT_FONT_COLOR`, `DISABLED_FONT_COLOR` | Tables with `r`, `g`, `b`: the gold, white and gray of the game's texts. The values come from the client | created by `Blizzard_SharedXMLBase/Color.lua:80`, used in `Blizzard_Menu/MenuTemplates.lua:224, 493` |
| `ITEM_QUALITY0_DESC` to `ITEM_QUALITY8_DESC`, `TOTAL`, `SELL_PRICE`, `FILTER`, `RETRIEVING_ITEM_INFO` | Translated by the client | client dump, `GlobalStrings/enUS.lua:13002, 23211, 19083, 9517, 18751` |

## Frames and timing

| Name | Facts | Source |
|---|---|---|
| `CreateFrame(frameType, name, parent, template)` | | client dump, `GlobalAPI.lua:5156`; used in `Blizzard_Menu/Menu.lua:1793` |
| `UIParent` | The parent of our windows | client dump, `Frames.lua:365` |
| `frame:RegisterEvent(event)`, `UnregisterAllEvents()` | | `Docs/SimpleFrameAPIDocumentation.lua:1019, 1588` |
| `frame:SetScript(script, handler)` | We use `OnEvent`, `OnShow`, `OnHide`, `OnEnter` and `OnLeave` | `Docs/SimpleScriptRegionAPIDocumentation.lua:712`; `Blizzard_SharedXML/UI.xsd:402-411` |
| `EnableMouse(enable)`, `EnableMouseMotion(enable)` | The second is for pointing only, without clicks | `Docs/SimpleScriptRegionAPIDocumentation.lua:73, 84` |
| `IsMouseOver()`, `IsMouseMotionFocus()` | Inferred: the first checks only the position, so it is true below another window too, the second is not | same file, `:507, 493`; the second used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1290` |
| `C_Timer.After(seconds, callback)` | 0 means the next frame | `Docs/UITimerDocumentation.lua:11` |
| `UISpecialFrames` | List of global frame names that Escape hides | `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:21` |
| `frame:SetClampedToScreen(clamped)`, `SetMovable`, `StartMoving`, `StopMovingOrSizing`, `RegisterForDrag` | | `Docs/SimpleFrameAPIDocumentation.lua` |
| `region:SetRoundLayoutToNearestPixel(enabled)` | | `Docs/SimpleScriptRegionAPIDocumentation.lua:701` |
| `fontString:GetStringHeight()`, `GetStringWidth()` | | `Docs/SimpleFontStringAPIDocumentation.lua:325` |
| `fontString:GetUnboundedStringWidth()`, `GetUnboundedStringWidthForText(text)` | The second measures a text without setting it | same file, `:398, 412` |
| `fontString:SetFontObject(font)`, `SetFontHeight(height)`, `SetTextColor(r, g, b)`, `GetText()`, `SetText(text)`, `SetTextToFit(text)` | The font can be given by name. The last one also sets the width | same file, `:529, 519, 675, 353, 664, 709` |
| `frame:CreateFontString(name, layer, fontObject)`, `CreateTexture(name, layer)`, `CreateMaskTexture()` | | `Docs/SimpleFrameAPIDocumentation.lua:78, 131, 113` |
| `frame:SetFrameStrata(strata)`, `SetToplevel(enabled)`, `SetFrameLevel(level)`, `GetFrameLevel()` | | same file, `:1293, 1496, 1281, 421` |
| `Show()`, `Hide()`, `SetShown(shown)`, `IsShown()`, `IsVisible()` | On frames, textures and texts. `IsShown` stays true while only the parent is hidden, `IsVisible` does not | `Docs/SimpleScriptRegionAPIDocumentation.lua:751, 357, 725, 568, 582` |
| `SetPoint(point, relativeTo, relativePoint, x, y)`, `SetAllPoints(region)`, `ClearAllPoints()`, `SetSize(width, height)`, `SetWidth(width)`, `SetHeight(height)` | On frames, textures and texts | `Docs/SimpleScriptRegionResizingAPIDocumentation.lua:135, 111, 22, 163, 175, 124` |
| `region:ClearPointsOffset()` | Takes back every `AdjustPointsOffset`, which button templates use to shift their text while pressed | same file, `:43` |
| `GetWidth()` | On frames, textures and texts | `Docs/SimpleScriptRegionAPIDocumentation.lua:323` |
| `frame:SetHitRectInsets(left, right, top, bottom)` | Below 0 makes the clickable area larger than the frame | `Docs/SimpleFrameAPIDocumentation.lua:1315` |
| `region:SetAlpha(alpha)`, `SetVertexColor(r, g, b)` | The second tints a texture | `Docs/SimpleRegionAPIDocumentation.lua:123, 191` |
| `statusBar:SetStatusBarTexture(asset)`, `SetMinMaxValues(min, max)`, `SetStatusBarColor(r, g, b)` | The asset can be the name of an atlas, as in `Blizzard_UnitFrame/Mainline/AlternatePowerBarBase.lua:233` | `Docs/SimpleStatusBarAPIDocumentation.lua:318, 229, 282` |
| `statusBar:SetValue(value, interpolation)`, `SetToTargetValue()`, `GetStatusBarTexture()` | With `Enum.StatusBarInterpolation.ExponentialEaseOut` the bar glides to the value. The second ends a running glide at its target | same file, `:355, 346, 136`; `Docs/SimpleStatusBarConstantsDocumentation.lua:28` |
| `texture:SetTexture(file)`, `SetAtlas(name, useAtlasSize, filterMode, resetTexCoords, wrapModeHorizontal, wrapModeVertical)`, `SetColorTexture(r, g, b, alpha)`, `SetBlendMode(mode)` | `SetTexture` takes a path or an item's `iconFileID`. The `alpha` of `SetColorTexture` can be left out | `Docs/SimpleTextureBaseAPIDocumentation.lua:604, 368, 403, 383`; `Blizzard_ItemButton/Mainline/ItemButtonTemplate.lua:93` |
| `texture:AddMaskTexture(mask)` | | `Docs/SimpleTextureAPIDocumentation.lua:10` |
| `texture:SetTexCoord(left, right, top, bottom)` | `1, 0, 0, 1` mirrors it, also with an atlas, as in `Blizzard_OrderHallUI/Blizzard_OrderHallTalents.lua:936` | `Docs/SimpleTextureBaseAPIDocumentation.lua:580` |
| `region:CreateAnimationGroup()` | | `Docs/SimpleAnimatableObjectAPIDocumentation.lua:10` |
| `animationGroup:CreateAnimation(type)`, `Restart()`, `Stop()` | | `Docs/SimpleAnimGroupAPIDocumentation.lua:10, 295, 359` |
| `animation:SetDuration(seconds)`, `SetSmoothing(smoothing)` | | `Docs/SimpleAnimAPIDocumentation.lua:308, 386` |
| `alphaAnimation:SetFromAlpha(alpha)`, `SetToAlpha(alpha)` | | `Docs/SimpleAnimAlphaAPIDocumentation.lua:38, 49` |
| `button:Disable()`, `Enable()` | On a dropdown button they also clear the pressed and pointed-at look, `Blizzard_SharedXMLBase/ButtonStateBehavior.lua:102` | `Docs/SimpleButtonAPIDocumentation.lua:54, 63` |
| `DropdownButtonMixin.Event.OnMenuClose` | Callback of a dropdown button: `button:RegisterCallback(event, func, owner)`. The menu is already gone when it runs | `Blizzard_Menu/DropdownButton.lua:85, 320` |
| `dropdownButton:SetMenuAnchor(anchor)`, `SetupMenu(generator)` | `generator(button, menu)` fills the menu. It runs at once if the button is shown, and asks every entry whether it is ticked | same file, `:170, 237-262, 279-286, 32` |
| `dropdownButton:SetText(text)`, `OnButtonStateChanged()`, fields `Text`, `baseFontObject`, `disableFontObject`, `resizeToTextPadding` | Of `WowStyle1FilterDropdownTemplate`. `SetText` also sets the width, the second redraws the button's art | `Blizzard_Menu/MenuTemplates.lua:731-760, 1007-1054` |
| `menu:CreateCheckbox(text, isSelected, setSelected, data)` | Both functions are called with `data`. The menu stays open if `setSelected` returns nothing | `Blizzard_Menu/MenuUtil.lua:216, 279`, `Blizzard_Menu/MenuTemplates.lua:369` |
| `menuEntry:AddInitializer(func)` | `func(frame)` changes the entry, its text is `frame.fontString`. If it returns nothing, the menu measures the entry | `Blizzard_Menu/Menu.lua:443, 1031-1050`, `Blizzard_Menu/Mainline/MenuVariants.lua:18` |
| `AnchorUtil.CreateAnchor(point, relativeTo, relativePoint, x, y)` | For `SetMenuAnchor` of a dropdown button | `Blizzard_SharedXMLBase/AnchorUtil.lua:112` |
| `panel:SetTitle(title)`, `GetTitleText()`, field `TitleContainer` | The title of the `DefaultPanel` templates and the frame it hangs in | `Blizzard_SharedXML/PortraitFrame.lua:12, 4`, `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:486` |
| `GetLeft()`, `GetRight()`, `GetTop()` | In units of the frame's own scale, so multiply by `GetEffectiveScale()` to compare two frames. Return nothing while the frame has no place | `Docs/SimpleScriptRegionAPIDocumentation.lua:178, 211, 308` |
| `frame:GetEffectiveScale()`, `GetID()` | A bag window's ID is its `Enum.BagIndex`, an item button's ID is its slot | `Docs/SimpleFrameAPIDocumentation.lua:381, 495`; `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:863, 1861` |
| `hooksecurefunc(name, func)` | Runs `func` after the global function `name` and leaves that one untouched | client dump, `GlobalAPI.lua:6888` |
| `UpdateContainerFrameAnchors()` | The game's layout of its bag windows. Runs after one opens or closes, but not when the bank opens while bags are open. Inferred: also when the interface hides, because the `OnHide` of each open window runs it | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1380, 808, 1314, 2155` |
| `ContainerFrameCombinedBags`, `ContainerFrame1` to `ContainerFrame7`, `NUM_CONTAINER_FRAMES` | The bag windows, one for combined bags and the others for separate bags, reagent bag and keyring, and how many of the others there are | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:298-304, 313`; `ContainerFrame.lua:8` |
| `bagWindow:EnumerateValidItems()` | For a `for` loop: index and item button of every slot, empty ones included. Ask only visible windows, because the call writes the size into a window that has none yet. Never store a button: the game hands them out anew each time a bag opens | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:575, 535-541, 1058-1078` |
| `itemButton:GetBagID()` | The bag its slot belongs to, also in the window for combined bags | same file, `:1845` |
| `BankFrame` | The bank window. Has its place before it is shown, but its final width only after its `OnShow` has opened the bags | `Blizzard_UIPanels_Game/Camelot/BankFrame.xml:59, 92`, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:494-498`, `Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua:97-102, 1115` |
| `SlashCmdList` | Handlers of the slash commands | `Blizzard_ChatFrameBase/Shared/SlashCommandsRegistry.lua:16` |
| `## AddonCompartmentFunc` in the TOC | Names a global function, called with the addon name and the mouse button | `Blizzard_Minimap/Mainline/AddonCompartment.lua` |
| `C_SettingsUtil.OpenSettingsPanel` | Marked `HasRestrictions`; `Settings.OpenToCategory` calls it | `Docs/SettingsUtilDocumentation.lua:15` |

## Templates, fonts and art in use

More to choose from is in `ui-templates.md` and `visual-means.md` of the `wow-addon-design` skill.

| Name | Source |
|---|---|
| `DefaultPanelFlatTemplate` | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:549` |
| `WowStyle1FilterDropdownTemplate` | `Blizzard_Menu/Mainline/MenuTemplates.xml:66` |
| `NumberFontNormalLarge`, `UserScaledFontGameNormal`, `UserScaledFontGameDisable`, `UserScaledFontGameHighlight`, `UserScaledFontGameHighlightSmall`, `UserScaledFontNumberNormalRight` | `Blizzard_Fonts_Shared/Shared/FontStyles.xml:393, 444, 445, 446, 450, 461` |
| Atlas `UI-Character-Info-ItemLevel-Bounce` | `Blizzard_UIPanels_Game/Camelot/CharacterFrame.xml:507` |
| Atlases `common-stat-bar-BG`, `common-stat-bar-white`, `common-stat-bar-Mask` | `Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml:16, 19, 25` |
| Atlases `charactercreate-customize-dropdown-linemouseover-side`, `charactercreate-customize-dropdown-linemouseover-middle` | `Blizzard_UIPanels_Game/Camelot/SkillsFrame.xml:73, 88` |
| File `Interface\Common\WhiteIconFrame` | `Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:43` |
| File `Interface\Store\store-item-highlight` | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:126` |
| Values for `layer`, `point`, frame strata, blend mode, wrap mode and smoothing | `Blizzard_SharedXML/UI.xsd:32, 4, 18, 42, 178, 1503` |

## Not on Forever

These old globals are missing from the client dump: `GetItemInfo`, `GetContainerItemInfo`, `GetContainerNumSlots`, `GetItemQualityColor`, `GetCoinTextureString`, `GetAddOnMetadata`.

## Not confirmed

- That a vendor pays exactly `sellPrice` times the count. The author of another Forever addon reports items that show a price but that vendors refuse.
- That bag data is never secret in combat. No bag, item or timer function above is documented as returning secret values. `GetStringHeight` and `GetStringWidth` are marked `SecretWhenAnchoringSecret`.
- Whether players can equip a reagent bag.
- Whether the client restores the window position as the wiki describes.

The client dump is `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`, folder `Resources/`, build 1.60.1 (71139), slightly older than the source above.

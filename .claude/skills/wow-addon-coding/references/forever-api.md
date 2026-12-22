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

Fields of the `GetContainerItemInfo` table: `iconFileID`, `stackCount`, `isLocked`, `quality`, `isReadable`, `hasLoot`, `hyperlink`, `isFiltered`, `hasNoValue`, `itemID`, `isBound`, `itemName`. Only `quality` can be nil.

Returns of `C_Item.GetItemInfo` that matter here: 1 name, 2 link, 3 quality, 8 largest stack, 11 sell price in copper.

## Events

| Event | Payload | Source |
|---|---|---|
| `BAG_UPDATE` | `bagID` | `Docs/ContainerDocumentation.lua:661` |
| `GET_ITEM_INFO_RECEIVED` | `itemID, success` | `Docs/ItemDocumentation.lua:1815` |
| `ADDON_LOADED` | `addOnName, containsBindings` | `Docs/AddOnsDocumentation.lua:391` |
| `MERCHANT_SHOW` | none | `Docs/MerchantFrameDocumentation.lua:112` |
| `MERCHANT_CLOSED` | none | `Docs/MerchantFrameDocumentation.lua:96` |

That `GetItemInfo` is answered only by `GET_ITEM_INFO_RECEIVED`, and `RequestLoadItemDataByID` only by `ITEM_DATA_LOAD_RESULT`, was observed on 1.60.1 by the author of the QuestieTrace addon.

## Color, text and money

| Name | Facts | Source |
|---|---|---|
| `ColorManager.GetColorDataForItemQuality(quality)` | Table with `r`, `g`, `b`, `hex`, `color`, or nil. Includes the player's own colors | `Blizzard_Colors/Mainline/ColorManager.lua:52` |
| `ColorManager.OnColorDataUpdated` | `EventRegistry` callback, no arguments | same file, `:16` |
| `TextSizeManager.OnTextScaleUpdated` | `EventRegistry` callback with the new scale | `Blizzard_AccessibilityTemplates/TextSizeManager.lua:140` |
| `EventRegistry:RegisterCallback(event, func, owner)` | `func` is called as `func(owner, ...)` | `Blizzard_SharedXMLBase/CallbackRegistry.lua:112` |
| `GetMoneyString(money, separateThousands)` | Text with coin icons, or letters in colorblind mode | `Blizzard_SharedXML/FormattingUtil.lua:72` |
| `GameTooltip_AddMoneyLine(tooltip, copper)` | Adds a white money line | `Blizzard_GameTooltip/Mainline/GameTooltip.lua:320` |
| `ITEM_QUALITY0_DESC` to `ITEM_QUALITY8_DESC`, `TOTAL`, `SELL_PRICE` | Translated by the client | client dump, `GlobalStrings/enUS.lua:13002, 23211, 19083` |

## Frames and timing

| Name | Facts | Source |
|---|---|---|
| `CreateFrame(frameType)` | | client dump, `GlobalAPI.lua:5156` |
| `frame:RegisterEvent(event)`, `UnregisterAllEvents()` | | `Docs/SimpleFrameAPIDocumentation.lua:1019, 1588` |
| `frame:SetScript(script, handler)` | | `Docs/SimpleScriptRegionAPIDocumentation.lua:712` |
| `C_Timer.After(seconds, callback)` | 0 means the next frame | `Docs/UITimerDocumentation.lua:11` |
| `UISpecialFrames` | List of global frame names that Escape hides | `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:21` |
| `frame:SetClampedToScreen(clamped)`, `SetMovable`, `StartMoving`, `StopMovingOrSizing`, `RegisterForDrag` | | `Docs/SimpleFrameAPIDocumentation.lua` |
| `region:SetRoundLayoutToNearestPixel(enabled)` | | `Docs/SimpleScriptRegionAPIDocumentation.lua:701` |
| `fontString:GetStringHeight()`, `GetStringWidth()` | | `Docs/SimpleFontStringAPIDocumentation.lua:325` |
| `## AddonCompartmentFunc` in the TOC | Names a global function, called with the addon name and the mouse button | `Blizzard_Minimap/Mainline/AddonCompartment.lua` |
| `C_SettingsUtil.OpenSettingsPanel` | Marked `HasRestrictions`; `Settings.OpenToCategory` calls it | `Docs/SettingsUtilDocumentation.lua:15` |

## Not on Forever

These old globals are missing from the client dump: `GetItemInfo`, `GetContainerItemInfo`, `GetContainerNumSlots`, `GetItemQualityColor`, `GetCoinTextureString`, `GetAddOnMetadata`.

## Not confirmed

- That a vendor pays exactly `sellPrice` times the count. The author of another Forever addon reports items that show a price but that vendors refuse.
- That bag data is never secret in combat. No bag, item or timer function above is documented as returning secret values. `GetStringHeight` and `GetStringWidth` are marked `SecretWhenAnchoringSecret`.
- Whether players can equip a reagent bag.
- Whether the client restores the window position as the wiki describes.

The client dump is `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`, folder `Resources/`, build 1.60.1 (71139), slightly older than the source above.

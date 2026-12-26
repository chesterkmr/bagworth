# Build sheet: a sign for the type of every item

One direction. `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units, y up as in the client. Paths are below `Interface/AddOns/`, build 1.60.1 (71619). CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame`, IB = `Blizzard_ItemButton/`, Docs = `Blizzard_APIDocumentationGenerated/`, TT = `Blizzard_SharedXML/SharedTooltipTemplates.lua`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. "Drawn" = decoded from the art files of this build and drawn on a bag of 48 items at 1.2 pixels per unit, the scale of a real screenshot. Nothing here was run in game.

## One sign
A plain frame of ours per slot that holds an item, 16 by 16, `TOPRIGHT` on `TOPRIGHT` of the slot, 0, 0. Made, reused and given to the bag window like the overlay of the highlight (`UI.lua`, `ns.createOverlay`), no mouse. Level: that of the slot **+ 4**, above the cooldown and below the highlight (+ 5). Four pictures, no mask:
| Layer | Made of | Size, color |
|---|---|---|
| `BACKGROUND`, ring | `Interface\CharacterFrame\TempPortraitAlphaMask` as a plain picture. It is a full, nearly white circle that reaches the edges and brings its own smaller copies (measured; as a mask in IB`Mainline/ItemButtonTemplate.xml:6`) | 16. `ColorManager.GetColorDataForItemQuality`, read at every drawing. **Poor and Common times .7** |
| `BORDER`, disc | The same file | **14 for Poor and Common (ring 1), 13 for all others (ring 1.5).** Black. **Leftover: .8, .8, .8** |
| `ARTWORK`, picture | See below | See below |
| `OVERLAY`, shade | The same file | 16, black at .8. Only while the game darkens the slot |

- **Why flush in the corner:** the ring touches the slot's own border and reads as part of it. Set in by 1 it is a second object. 5 stay free above the number of a stack (IB`Shared/ItemButtonTemplate.xml:23-26`).
- **Why 16:** at 14 the pictures are 9 wide and turn to mush (drawn). 18 would touch the number.
- **Why the quiet ring:** 7 of 10 items are Common. With every ring in full color and 1.5 wide the bag looks dotted, and blue and green get lost (drawn). The wide ring also says "better than Common" without color.
- Without the ring it is calmer still, but the sign no longer shows the quality.

## The pictures
Own colors, no tint, except the leftover. Each lies in a circle of about 6.2 around the middle. "Seen" is what is left without the empty edge of the art.
| Sign | Art | Draw at | Place x, y | Seen |
|---|---|---|---|---|
| Weapon | `Crosshair_Attack_32` (AI:4696) | 10.5 x 10.5 | 0, 0 | 10 x 10 |
| Armor | `Warfronts-BaseMapIcons-Empty-Armory` (AI:25795), a shield. The chest is a gray block at this size | 21.5 x 20.5 | 0, 0 | 10.5 x 12 |
| Usable | `Mobile-Alchemy` (AI:10667), **mirrored left to right**, or without color it looks like the sword (drawn). `SetTexture` and `SetTexCoord` with left and right swapped, numbers from `C_Texture.GetAtlasInfo` (Docs`TextureUtilsDocumentation.lua:75, 215`), as `Blizzard_SharedXML/NineSlice.lua:259` | 10.5 x 10.5 | 0, 0 | 10 x 10.5 |
| Material | `Mobile-Herbalism` (AI:10675), the green leaf. The one of the minimap is gold, and gold belongs to quests here | 10 x 10 | 0, 0 | 10 x 10 |
| Recipe | `Crosshair_WorkOrders_32` (AI:5059) | 12 x 12 | -1.5, 0 | 9.5 x 11 |
| Quest | `QuestNormal` (AI:17758; `Blizzard_SharedMapDataProviders/QuestOfferDataProvider.xml:18`) | 13 x 13 | 0, 0 | 5 x 11.5 |
| **Leftover** | `checkmark-minimal` (AI:3824; on Forever `Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:315`), `SetVertexColor(0, 0, 0)` | 17 x 16.5 | -1.75, -3 | 12 x 10 |
| Bag | `gamepad-radial-icon-bags` (AI:8347; `Blizzard_Gamepad/UI/Radials/GamepadRadial.lua:622`) | 13.5 x 14 | 0, 0 | 11 x 11.5 |
| Junk | `bags-junkcoin` (AI:3934; CF.xml:139) | 15 x 13.5 | 0, 0 | 10.5 x 9 |
| Other | `Crosshair_buy_32` (AI:4732) | 12.5 x 12.5 | -1, 0 | 9 x 12 |
| Key | `Interface\Icons\INV_Misc_Key_14`, file 134248, the picture of "Key to Searing Gorge" (item 5396). It has a round head; `inv_misc_key_03` looks like a blade. Its black ground melts into the disc, so no mask | 9 x 9, texture coordinates .06 to .94 | 0, 0 | 9 x 9 |

## The leftover
**Dark check on a light disc.** The only sign that is light where all others are dark, and another shape: found at once among nine quest items, also in gray (drawn). A check means "done" all over the game. Candidates that lost: gold check on dark (overlooked among gold "!"), plus (says "add"), clock (says "runs out"), gray "?" (the game's sign for a quest that is not ready yet). The game's own "!" on the left of a starter stays, although its quest is done: we do not touch the slot.

## Next to what the game draws
| On the slot | Result |
|---|---|
| Quest frame, new-item glow, junk coin at a vendor, "!" of a starter | All below the sign or beside it. Nothing changes |
| Cosmetic item (pale corners, IB`Mainline/ItemButtonTemplate.lua:274-276`) | The same sign on top. A tip of about 2 stays outside the ring. The corner below left still says cosmetic |
| Cooldown with its time | The sign lies above. The time is in the middle; only tall letters may touch the sign |
| Search, bank, enchanting, feeding: the game's black at .8 (IB`Shared/ItemButtonTemplate.lua:79-116`) | Shade on. The sign is then as dark as if it lay below |
| Our highlight | The sign needs nothing: glow and dark layer lie above it. The glow tints it a little, even Strong glow leaves the picture readable. Darkened at .6 it is as quiet as pictures and numbers, so it is not hidden: 40 signs that come and go with every row would be louder |
| Empty slot, or type or quality not known yet | No sign. Never a guessed one |
| Bag shrunk by the game, interface scale | The sign shrinks with the slot. Text Size, colorblind mode: nothing changes |

**Dark layer of the highlight, new size:** 39 by 39, `CENTER` of the slot, so `GLOW_SIZE` (39/37) times the width of the overlay, like the glow. Today it is 37 by 37. The quest frame is 37 by 38 and hangs from the top (CF.xml:95-102), the glow of a new item 39 by 39 (AI:3941): both stay bright 1 beyond it. Slots lie 5 apart, so 3 stay free between two layers. In the preview on the options page too.

## Words
In the item's tooltip, last lines, only for a leftover and only for a slot of the bags or the keyring (`TooltipDataProcessor.AddTooltipPostCall`, `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:199`; `Enum.TooltipDataType.Item`). `GameTooltip_AddHighlightLine` (TT:150), white, wraps. In front `CreateAtlasMarkup("checkmark-minimal", 15, 15, 0, -2)`, exactly as the game does it (`Blizzard_FrameXMLUtil/CollectionsUtil.lua:352`). The quest name in gold, `NORMAL_FONT_COLOR`, so that names with "?" or "!" at the end read well.
| Rule | Text |
|---|---|
| A, surplus after handing in | "Left over from Wolves Across the Border" |
| B, starts a finished quest | "Starts The Lost Caravan, which you have done." Name not known yet (`C_QuestLog.GetTitleForQuestID`, Docs`QuestLogDocumentation.lua:668`): "Starts a quest that you have done." |
| C, handed out for a quest or used in it | "Belongs to The Burning Cellar, which you have done." Next line, without a check: "A later quest may still ask for it." Not "Came with": some of these were looted |

All other items get no line. Their own tooltip already says "Sword", "Quest Item" or "Cloth".

## The switch
| What | Value |
|---|---|
| Place | Options page, new row between "Open with the bags" and "Item highlight", upper edge at y 151. Everything below moves down by 35; the page ends at 584 of 601 and is **full**. The next setting needs a scroll bar |
| Heading above | "Bag Panel" becomes "Bags and Bag Panel", because two of three rows change the bags |
| Name, control | "Item signs". Box like the others, on from the start, saved for the account. No note beside it |
| Tooltip | "Shows in your bags what each item is. The ring has the color of its quality." Then one line per sign: picture at 14 high and word. "Weapons" `AUCTION_CATEGORY_WEAPONS` (GS:1167), "Armor" `ARMOR` (GS:1006), "Consumables" `BAG_FILTER_CONSUMABLES` (GS:1482), "Reagents" `BAG_FILTER_REAGENTS` (GS:1490), "Recipes" `AUCTION_CATEGORY_RECIPES` (GS:1165), "Quest Items" `BAG_FILTER_QUEST_ITEMS` (GS:1489), "Quest items left over" (gold check), "Key" `C_Item.GetItemClassInfo(13)` (Docs`ItemDocumentation.lua:404`), "Bags" `HUD_EDIT_MODE_BAGS_LABEL` (GS:11991), "Other gray items", "Everything else" |
| Preview | The six slots show the signs, from the left: coin, "!", check, shield, coin, pouch. The second and fifth lie under the dark layer as in the bags. Off: no signs, at once |
| Off | No signs, no line in tooltips. Finished quests are still noted, so nothing is missing when it is on again. "Defaults" sets it back too |
| Only one switch | The check takes the place of the "!", so leftovers add nothing to the bag that one could want to switch off alone |

No motion, no sound but that of the box. A sign appears, changes and goes at once with its item.

## To look at in the game
1. The circle as a plain picture: round, no edge. If not: `SetColorTexture` with the same file as mask. 2. Vial, leaf and backpack come without smaller copies: do they flicker or look rough? Then the vial from file 134833 and the bag from 133633, 9 by 9 like the key, and `Professions_Tracking_Herb` (AI:18097) tinted .5, .85, .3 at 10.5. 3. The whole bag with combined and with separate bags, once a colorblind tester. 4. Point at a row of the panel: no gold or white line left on dark slots. 5. Search, bank, enchanting. 6. Hearthstone on cooldown: time readable. 7. Legend tooltip in one piece at interface scale 100%. 8. Use, move and split items in a fight, by clicking on the sign.

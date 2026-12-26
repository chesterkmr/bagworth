# Build sheet: soulbound or BoE, on every piece of gear in the bags

Recommended: **B, both are marked.** `mockup.html` shows it beside A and C. Where mockup and sheet differ, the numbers here win. Sizes in UI units, y up as in the client. Paths are below `Interface/AddOns/`, build 1.60.1 (71619). CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame`, IB = `Blizzard_ItemButton/`, Fonts = `Blizzard_Fonts_Shared/`, Docs = `Blizzard_APIDocumentationGenerated/`, AI = `AtlasInfo.lua` and GS = `GlobalStrings/enUS.lua` of the dump. "Drawn" = with the art of this build at 0.9, 1.2 and 1.41 pixels per unit, 1.2 being the scale of the owner's screenshot. The word was drawn in Arial at 82% width, because the game's Arial Narrow was not at hand. Nothing here was run in game.

## Which piece gets what
Only slots whose sign is weapon or armor. Any quality, gray and white too: the mark says what is true, not what is usual.
| State of the piece | Mark |
|---|---|
| `isBound` is true (Docs`ContainerDocumentation.lua:780`) | **Lock**, whatever the bind type is |
| Not bound, bind type `Enum.ItemBind.OnEquip` (Docs`ItemDocumentation.lua:651`; dump `LuaEnum.lua:4641-4644`) | **"BoE"** |
| Not bound, any other bind type | Nothing: it never binds |
| Not bound, bind type not known yet | Nothing, and the sign shows. The word comes as soon as the game knows |
| `stackCount` above 1 (Docs`ContainerDocumentation.lua:771`) | Nothing: **the number wins** |

Everything else gets no mark, bound or not: quest items, starters, leftovers, bags, recipes, mounts. Read both values fresh at every drawing, so that the word becomes the lock once the piece was worn.

## The two marks
Parts of the sign's own frame, so they come, go, get reused and take no mouse exactly like it. The frame stands 4 levels above the slot (`Signs.lua`, `RAISE`): above the stack number, which is in `ARTWORK` of the slot (IB`Shared/ItemButtonTemplate.xml:22-27`), above the cooldown, below the highlight (+ 5).
| Part | Made of | Size | Place | Layer | Color |
|---|---|---|---|---|---|
| Word "BoE" | Font string, `NumberFontNormal`, the font of the stack number (IB`Shared/ItemButtonTemplate.xml:23`; Fonts`Shared/FontStyles.xml:389`): Arial Narrow 14, thin black outline (Fonts`Mainline/Fonts.xml:874-877`). No own size, no shadow | Letters 20 by 10 (drawn) | `BOTTOMRIGHT` on `BOTTOMRIGHT` of the slot, -5, 2, as the number (same file `:25`) | `ARTWORK` | White, `HIGHLIGHT_FONT_COLOR`, as the number (IB`Mainline/ItemButtonTemplate.lua:29`) |
| Disc of the lock | The circle of the signs, `Interface\CharacterFrame\TempPortraitAlphaMask` | 14 by 14, **no ring** | `CENTER` on `BOTTOMRIGHT` of the slot, -8, 8. The sign's middle is 8 from the right edge too | `BORDER` | Black |
| Lock | `communities-icon-lock`, 24x30 (AI:12293) | 9 by 11.25 | Middle of the disc | `ARTWORK` | Its own, no tint |

- **Why a word for one and a picture for the other:** the piece you can still sell is the one you look for, so it is white. The lock only answers. In a bag with 21 bound pieces the two BoE ones were still seen first (drawn).
- **Why the disc:** the bare lock is brown on brown and drowned in most pictures (drawn at 8.8 by 11 and 10.4 by 13). On black its light parts reach 6.0 to 1. No ring, because a ring means quality.
- **Why this lock:** 23 padlocks were drawn. `QuestSharing-Padlock`, which the game puts on action buttons (`Blizzard_ActionBar/Mainline/ActionButtonTemplate.xml:66`), is nearly black at this size.
- **Why not smaller letters:** at 12 and 11 they are readable, but no longer look like the game's own number.
- **Not a font of `Fonts.xml`:** those grow with Text Size, and "BoE" at 200% would be wider than the slot. The stack number does not grow either.

## Why not the other two
| Direction | Why it lost |
|---|---|
| A, only "BoE" | A soulbound wand and a knife that never binds look the same. So "no mark" is no answer, and a bag without a BoE piece looks as it does today, although the owner asked for a distinction |
| C, open ring on BoE | Calmest, but not found at 1.2 pixels per unit (drawn), and without meaning until someone explains it |
| Lock as a small badge on the sign | Bites into the sign and is mush at 6 by 8 (drawn) |

## Every state
| State | Word | Lock |
|---|---|---|
| Search, bank, enchanting: the game's black at .8 (IB`Shared/ItemButtonTemplate.lua:96-110`) | Text color .2, .2, .2. That is what the black makes of a white number | The sign's shade once more: the circle, 14, black at .8, `OVERLAY`, on the disc |
| Our highlight | Nothing to do: glow and dark layer lie above | The same |
| Picked up or in a trade | Unchanged. **The client darkens nothing here:** it only turns the picture gray (CF.lua:1199, 1225; IB`Mainline/ItemButtonTemplate.lua:142-146`), and number and sign stay | Unchanged |
| New item, cooldown | On top of both. The time stands in the middle | The same |
| Cosmetic item, pale corners (IB`Mainline/ItemButtonTemplate.lua:275`) | On top, the outline keeps it readable | The disc covers most of the pale corner. The one below left still says cosmetic |
| Colorblind mode, Text Size, changed quality color | Nothing changes | Nothing changes |
| Item signs off | Gone with the signs, at once | The same |

Set color, disc, lock and shade at every drawing and hide what is not needed, because a reused sign may have had another mark. No motion, no sound.

**Numbers:** in the item table only `Ice Threaded Arrow` and `Ice Threaded Bullet` and a few odd pieces are bound and stack. Throwing weapons do not stack on this client, so the "140" of the screenshot is most likely ammunition, which never binds.

## Options page
| What | Value |
|---|---|
| Row | The one of "Item signs". No new one, no other name |
| Tooltip | As today, then three lines at the end of the list: **"On weapons and armor:"** in the gold of the sentence; the lock and **"Soulbound"**, `ITEM_SOULBOUND` (GS:13046); **"BoE: Binds when equipped"**, "BoE: " and `ITEM_BIND_ON_EQUIP` (GS:12673). The last two white like the other words. Lock in the text: `CreateAtlasMarkup("communities-icon-lock", 11, 14)` (`Blizzard_SharedXMLBase/TextureUtil.lua:289`) |
| Preview | Slot 4, the helmet, gets "BoE". Slot 6 becomes `INV_Sword_27` (file 135328, the picture of item 864), Rare, counted, sign weapon, with the lock. The other four stay |
| Item tooltips | No line of ours: the game writes "Soulbound" or "Binds when equipped" there itself |

**Dropped after this sheet was written:** the tooltip has only the last two of the three lines, and "On weapons and armor:" is left out, because with it the tooltip could cover its own box at an interface scale of 100% too (decision 6 in `design.md`), so its absence in a screenshot is no fault.

**Other languages:** "BoE" stays everywhere, like all our texts. No file of the dump's `GlobalStrings` has the word, so there is nothing to translate it with. The tooltip explains it in the language of the game, for example "BoE: Wird beim Anlegen gebunden".

## Questions, with what I recommend
1. Lock on bound gray and white gear too? **Yes**, or "no mark" would mean two things again. 2. Boss loot that the group can still get for some hours shows the lock? **Accept**, only its tooltip knows. 3. Marks on bags, recipes and mounts that bind? **Not now**, few exist. 4. A switch of its own? **No.** 5. A second addon that marks bound gear, such as Simple Item Level below left? **Accept**, the corners differ.

## To look at in the game
1. "BoE" beside a stack number: same height, same line, free of the sign. Also in Korean and Chinese, where the font is another one (Fonts`Mainline/Fonts.xml:878-886`). 2. Wear a BoE piece and take it off: the word becomes the lock. 3. The lock: clear, not rough. If not, `legionmission-lock` (AI:10624) at 8.5 by 11.25. 4. Search and bank: word as dark as a number. 5. The tooltip of the switch is about 40 higher now: does it cover the box at interface scale 100%? If so, leave out "On weapons and armor:". 6. A colorblind tester: word, lock, nothing.

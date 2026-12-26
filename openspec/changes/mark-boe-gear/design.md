## Context

`Signs.lua` lays a round sign over every filled slot of the game's open bags. It reads a slot with `ns.readSlot` from `Bags.lua`, which already returns `isBound`, and the options page draws its preview with the same functions. How that works is in `design.md` of `mark-item-types`, decisions 3 to 10 and 17, and all of it stays.

**How the marks look and what they say is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html),** direction B, with the five answers that the sheet recommends. One line of the sheet is left out, see decision 6. This file does not repeat the rest. What is known about the client, with its sources, is in [research.md](research.md) ("R"). Client build 1.60.1 (71619). Nothing was run in the game.

CF, IB, Docs, Dump and W as in R.

**Words:** a *sign* is the round picture in the upper right corner. A *mark* is what this change adds in the lower right one: the *word* "BoE" or the *lock*. *Gear* is an item whose sign is `"weapon"` or `"armor"`. The *bind type* says how an item binds, `isBound` whether this piece is bound.

## Goals / Non-Goals

**Goals:**
- A mark is part of a sign and has no life of its own: no list, no event, no frame, no switch, nothing saved.
- Never a guessed mark. While something is not known, there is none.
- The limits of `mark-item-types` hold: one redraw for each frame, at most 2 ms for full bags.

**Non-Goals:**
- Reading the text of tooltips, for example to find boss loot that can still be traded.
- Knowing the bind type of anything but gear.

## Decisions

**1. No new file and no new local in `UI.lua`.** The marks belong into `Signs.lua`. `ns.readSlot` gets one field more, `count`, from `stackCount` of the slot. The scan for the bag panel stays as it is.

**2. The bind type is asked by `Signs.lua`, return 14 of `C_Item.GetItemInfo(item.link)`, at every redraw, and only if the answer decides something** (decision 3). It is not kept.
- It never changes for an item number, so keeping it would be right too. But then there is a second store beside the slots, and it saves one question for each unbound piece of gear. If check 3.7 shows more than 2 ms, a table by item number is the first thing to add.
- *Rejected:* a field of `ns.readSlot`. That one also serves the tooltip, several times a second, and `Leftovers.lua`. Neither needs the bind type.
- "Only `Bags.lua` reads what is in a slot" still holds: how an item binds is no matter of its slot. `Leftovers.lua` asks for it in the same way.

**3. Which mark, first match wins.** `kind` is what the sign shows, so an item that is left over or starts a quest is no gear here.

| When | Mark | Bind type asked |
|---|---|---|
| `kind` is neither `"weapon"` nor `"armor"` | none | no |
| `item.count` is above 1 | none | no |
| `item.isBound` | `"bound"` | no |
| The bind type is nil | none, and the item counts as still loading | yes |
| It is `Enum.ItemBind.OnEquip` | `"boe"` | yes |
| Anything else | none | yes |

- **Still loading:** the sign is drawn, and the item ID goes into `missing` as well. The two sets of `Signs.lua` then do the rest as they do for a missing type: the same call has started the load, and `GET_ITEM_INFO_RECEIVED` with success brings one redraw, whether it comes inside the call or later. Without success nothing happens, and the piece stays without a mark.
- Only `redraw` works the mark out. `readSign` also serves the tooltip and stays as it is, so pointing at a sword still costs three questions.
- `isBound` and the count come with the slot and are never nil (Docs`ContainerDocumentation.lua:771, 780`). So a bound piece has its lock in the first redraw in which it has its sign.

**4. The parts of a mark are made with the sign, in `ns.createSign`,** and lie in its frame: the word, and for the lock a disc, the picture and a shade. Sizes, layers, colors and art: sheet, "The two marks".
- `ns.placeSign(sign, slot)` also hangs the word and the disc on the slot, at its `BOTTOMRIGHT`. Lock and shade hang on the middle of the disc. The frame of the sign keeps its 16 by 16: what hangs outside of it is drawn all the same.
- `ns.drawSign(sign, kind, quality, isShaded, mark)` gets the mark last: `"boe"`, `"bound"`, or nil for none. It sets every part each time, because signs are reused: the word with its color, disc, lock and shade, each shown or hidden.
- Anchoring our parts to a slot writes nothing to it. The sign does the same today.
- The word uses the game's font object `NumberFontNormal` and gets no size of ours. This departs from the rule "Body text: use the fonts of `Fonts.xml`". Those follow our Text Size, and the number beside it does not. At 200% the word would be wider than its slot.
- *Rejected:* making the parts only when a sign first needs a mark. Signs are used from the first on, so after some sorting nearly all would have them, and every place that draws would have to ask. If the first opening takes too long (check 3.7), this is what to change.
- *Rejected:* a frame of its own for the mark. Twice as many frames, parents and levels to set, and nothing gained.

**5. The mark is dark when its sign is,** by the same `isShaded`. The word gets the gray that the game's black makes of a white number, the lock its own shade (sheet, "Every state"). For our highlight nothing is needed: glow and dark layer lie above the whole frame.

**6. The tooltip of "Item signs" gets two lines, not three. "On weapons and armor:" is left out.** The sheet left that to a look in the game. The numbers settle it:

The lower edge of the tooltip stands on the upper edge of its row (`ANCHOR_RIGHT`), and the client pushes a tooltip that is too high down onto the screen (`clampedToScreen`), here over the box. At an interface scale of 100% there is room for **249**: the screen is 768 high, the options are 724 high and stand in the middle, so 22 above them, then 76 down to the page and 151 to the row.

| Lines below the title | Height if a line is 12 | If the pictures make it 14 | Fits into 249 |
|---|---|---|---|
| 13, as today | 192 | 218 | yes |
| 15, without "On weapons and armor:" | 216 | 246 | **yes, both ways** |
| 16, with it | 228 | 260 | only if a line is 12 |

- The height is 10 above and below, 14 for the title, 2 between title and text, and the lines. The sentence takes two of them. The font is 12 high and the pictures 14. Whether a picture makes its line higher is not known, and neither are the 10 and the two lines of the sentence: the client decides them. So check 3.6 looks once.
- **Above 100%** the room gets smaller, 199 at 115%, the largest scale. The tooltip covers part of the box from 101% on if a line is 14 high, and from 110% on if it is 12 (assumption 12). Today it does so from 109% on, or never. A click still goes through, because the tooltip takes no mouse.
- What is lost is the hint that only weapons and armor have marks. README says it (assumption 4).
- *Rejected:* another place for the tooltip. All rows of the page and of the game's own pages have it there.

Sources: size and place of the options `Blizzard_Settings_Shared/Blizzard_SettingsPanel.xml:4-8, 56-69` and `.lua:62`, the tooltip `:115`; `Blizzard_SharedXML/SharedTooltipTemplates.xml:10, 95` for `clampedToScreen` and `.lua:206` for the 2; `Blizzard_Fonts_Shared/Shared/Fonts.xml:1273, 1385` for 14 and 12; `Blizzard_SettingsDefinitions_Shared/Graphics.lua:931` for the largest scale; 151 from the sheet of `mark-item-types`.

**7. The two lines come from `ns.getSignLegend()`,** after "Everything else", white like the other words: the lock, made with `CreateAtlasMarkup` as in the sheet, and `ITEM_SOULBOUND`; then "BoE: " and `ITEM_BIND_ON_EQUIP`. Both texts are the client's own and translated.

**8. The preview:** a new field `mark` in `SLOTS` of `Options.lua`, handed on to `ns.drawSign`. The fourth slot gets `"boe"`. The sixth becomes the sword with `"bound"` (sheet, "Options page", row "Preview"). The row under Text Size keeps its watch.

**9. What a redraw may cost now:** at most one question more for an unbound single piece of gear. So three for most filled slots, four for such a piece or for a missing type or quality, and one for an empty slot. An item whose quality only `GetItemInfo` knows can cost a fifth. Bound gear costs nothing more. Events, joining into one frame and reuse stay as they are.

**10. What this change may never do** is decision 17 of `mark-item-types`: no hook on, no script on, no write to and no frame created in a window or a slot of the game, and nothing that takes the mouse. Its tests already stop at each of them.

## What meets

| What meets | What holds |
|---|---|
| Bound, and the bind type is not known | The lock |
| Bound, and more than one in the slot | The number alone |
| Bound, and the group can still get it | The lock |
| Not bound, and the type or quality is not known | No sign, so no mark |
| Gear that starts a quest, or is left over | "!" or check, no mark |
| Gear that the game calls a quest item | "!", no mark |
| The piece gets bound while it lies in the bag | The lock at the next redraw. If the game sends no event, "BoE" stays until then (assumption 13) |
| The game darkens the slot, and the player points at a row that counts it | Glow over a dark sign and a dark mark |
| The type gets known, the bind type does not | The sign without a mark |
| The bags close before the answer comes | Nothing is drawn. The next opening asks again |
| "Item signs" is off | No sign, no mark, and nothing is asked |

## Tests

| Test | What changes |
|---|---|
| `tests/own_frames.lua` | `addFonts` knows `NumberFontNormal`, 14 high, without the list of each test: every test that loads `Options.lua` makes six signs. `newSignGlobals` gets the two texts |
| `tests/bags_test.lua` | `count` in every expected slot, once above 1 |
| `tests/signs_test.lua` | `describe` and `readSign` also look at the marks. Swords and plate without `isBound` cost a `GetItemInfo` now, so the numbers in "The work of a redraw" and beside it change. `Enum.ItemBind` gets `OnEquip` |
| `tests/options_test.lua` | The slot of its bag gets a count and `isBound`. Preview, list, and the list in another language |

`game.unknown` in `tests/signs_test.lua` can have a third word for an item whose type and quality are known and whose bind type is not. **A stand-in must not be kinder than the client:** text color, font and place of the word have to be kept and compared, because the frames of the tests pass over a method that they do not know.

## Functions of the game that are new here

| What | Source |
|---|---|
| `C_Item.GetItemInfo`, return 14, the bind type. Nothing while the item loads | Docs`ItemDocumentation.lua:626, 651`. Used in `Leftovers.lua` |
| `Enum.ItemBind`: None 0, OnAcquire 1, OnEquip 2, OnUse 3, Quest 4, two unused, and three for the account that no item has | Dump, `LuaEnum.lua:4641` |
| `isBound`, `stackCount` of `C_Container.GetContainerItemInfo` | Docs`ContainerDocumentation.lua:780, 771`. True at the first `BAG_UPDATE` after taking off a blue piece: W `equip.lua:117-122` |
| `NumberFontNormal` | `Blizzard_Fonts_Shared/Shared/FontStyles.xml:389`; the number of a stack: IB`Shared/ItemButtonTemplate.xml:23` |
| Atlas `communities-icon-lock`, 24 by 30 | Dump, `AtlasInfo.lua:12293`. Drawn from the art file, not seen in the game |
| `ITEM_SOULBOUND`, `ITEM_BIND_ON_EQUIP` | Dump, `GlobalStrings/enUS.lua:13046, 12673` |
| File `Interface\Icons\INV_Sword_27`, 135328 | The picture of item 864 in the item table of the client |

None of them is marked as hidden in a fight, so there are no guards against hidden values.

## Risks / Trade-offs

- [A piece that binds when equipped does not read as not bound and `OnEquip`, or not as bound after it was worn. Nobody has recorded one] → Check 3.1, one line for the chat, works with every version. So it can be done before a release. If it fails, the marks are wrong and decision 3 has to be thought about again.
- [Enchanting a piece in the bag sends no `BAG_UPDATE`] → "BoE" stays until the next change (assumption 13). Check 3.3. If so, `Signs.lua` needs an event that comes with it.
- [Fresh boss loot does not read as bound] → Then it has "BoE" or nothing, which is no worse. Check 3.3.
- [The lock looks rough] → Sheet, "To look at in the game", names `legionmission-lock` at 8.5 by 11.25.
- [The word is not in line with the numbers in Korean and Chinese, where the font is 12 or 13 high] → Accepted. It hangs on the same point as the number.
- [In Russian the last line of the tooltip wraps] → One line more, so the tooltip may cover the box at 100% there.
- [Eight parts for each sign instead of four make the first opening slower] → Check 3.7. If it is above 10 ms, make them on first use (decision 4).
- [Another addon writes into the lower right corner] → Accepted. BindsWhen does.

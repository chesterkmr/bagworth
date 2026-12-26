# Research: telling soulbound and BoE gear apart in the bags

Findings, not decisions. **What was decided differs in one point:** both kinds are marked, "BoE" and bound, as in answer (c) of question 1 below, because the owner asked for a distinction and a missing mark is none. The other three questions were answered as recommended. See [proposal.md](proposal.md).

Client build 1.60.1 (71619), dump 71139, item table 71619. Nothing was run in the game. **Seen** = read in the source, **reported** = others say so, **concluded** = mine. CF, IB, Docs and W as in [research.md](../mark-item-types/research.md) of `mark-item-types`. "Gear" = our signs weapon and armor.

**Recommendation (concluded):** mark only gear that is not bound yet and binds when equipped. Put it in the lower right corner, where gear has no stack number, and let it follow the switch "Item signs", so it is on from the start. Colored gear without the mark is soulbound. Gray and white gear mostly never binds.

**The game has**
- The state is only in the tooltip ("Soulbound", "Binds when equipped") and in a warning box when you equip. The slot code receives `isBound` but never uses it (seen, IB`Mainline/ItemButtonTemplate.lua:265`).
- No darkening for vendor, mail, trade or auction house. The guild bank darkens what it refuses (seen, `Blizzard_FrameXMLUtil/ItemUtil.lua:32-51, 80-115`).
- Slot, upper left: junk coin at a vendor, Pawn's arrow. Left: the "!" of a starter. Upper right: our sign. Lower right: only the stack number. Lower left: free. Cosmetic items have pale corners in all four.

**Which items** (item table; it also holds items nobody can get)
| Kind | Bind type | A mark? |
|---|---|---|
| Green, blue, epic gear | 3,943 on pickup, 1,116 on equip, about 20 never | Helps, this is the question |
| Gray and white gear | 1,176 never, 443 on pickup, 29 on equip | Noise |
| Bags | 27 on equip | Rare, leave out |
| Mounts, pets, toys | about 40 on use. Recipes: 1 | Rare, leave out |
| Quest items, Hearthstone, bound recipes | bound | Noise, the sign says enough |
| Cloth, potions, ore | never | Noise |

**Players expect**
- Only unbound gear marked: BlizzardBags_BoE (game's bags, Retail and Classic) and Bagnon_BoE (also Forever), "BoE" in the lower left, always on [1][2]. BindsWhen, in place of the stack number [3]. BagTags (Forever), a pouch in the upper left, on [4]. Baganator offers it, but not by default (its public copy is from July 2024) [5].
- Only bound gear marked: Simple Item Level (Forever too), a blue diamond of 10 in the lower left, **on by default** [6].
- Both: BindMark (Forever, 0.1.0 unreleased), upper right, with a glow in violet or gold [7].
- No mark: BetterBags (seen in its item code). AdiBags and ArkInventory were asked for one [8][9].

**Avoid**
- A1 reported: bound items still labelled BoE. Bagnon_BoE fixed this at least five times, once "when equipping items" [2]. Read `isBound` fresh at every redraw and never store it.
- A2 seen: ArkInventory fell back to "bind on equip" when it could not read the state [10]. Unknown means no mark.
- A3 reported: labels stayed on empty slots or came only after moving the item [2]. Our redraw covers both, if `drawSign` sets the mark every time.
- A4 reported: text in quality colors was unreadable. It was brightened several times, then got a switch to white [2][11]. Use white.
- A5 seen: BindMark dropped the lock as its default because it "felt too restrictive", and says another Forever addon uses a lock for "keep" [7]. A bound item can still be sold to a vendor.
- A6 seen: BindMark was blocked in fights and at the bank by frames and fields on slots [7]. This confirms our rule.

**This client**
- `isBound`: never nil (Docs`ContainerDocumentation.lua:780`), a normal value in combat [12]. `ns.readSlot` has it already. `C_Item.IsBound` adds nothing.
- Bind type: return 14 of `C_Item.GetItemInfo`, nothing while the item loads, normal in combat [12]. `readSlot` lacks it. Ask only for unbound gear, and draw the sign without the mark until it is there. That is one call more for each such piece: decision 9 and `tests/signs_test.lua:1297, 1305` count calls.
- `Enum.ItemBind` has ten values, `forever-api.md:21` names four: also None 0, Unused 5 and 6, account 7 to 9 (dump `LuaEnum.lua:4641`). No item has 7 to 9. 33 items carry an account flag, none of them gear that matters here.
- In 74 recorded slots `isBound` fits the bind type every time: 0 is unbound, 1 and 4 are bound. **No BoE piece is among them.**
- Taking off gear: `BAG_UPDATE` comes with `isBound` already true (W `equip.lua:122-127`).
- **Bound boss loot can be traded for about 4 hours.** Reported from a dungeon on 1.60.1.71346: "for the next 3 |4hour:hrs; 58 min" [13]. Only the tooltip tells it (`C_TooltipInfo.GetBagItem`, line type `TradeTimeRemaining` 36). `isBound` is most likely true meanwhile, because Baganator looks for that line only on bound items [5].

**Art** (drawn from this build's files at 8 to 14, in color and gray)
- "BoE" in white, in the font of the stack number: needs no legend and no color. Its width is not measured.
- `Auctioneer`, 32x32 (`AtlasInfo.lua:17725`): a stack of coins, clear at 10. But gold coins already mean gray junk here, and in gray the two look alike.
- For "bound": `communities-icon-lock`, 24x30 (`:12293`), the best of seven locks, clear at 10 in gray too. Then `LFG-lock`, 17x21 (`:17199`).
- Not: `Soulbind-32x32` (`:18055`), blue like Rare. `Crosshair_lock_32`, an open lock, dull. `common-icon-chatlink` is a speech bubble.

**Not confirmed**
- That a BoE piece reads false and 2, and true after equipping. Everything depends on it. With a BoE piece in the bags, before and after wearing it (244 characters):
  `/run for b=0,4 do for s=1,C_Container.GetContainerNumSlots(b) do local i=C_Container.GetContainerItemInfo(b,s) if i then local t=select(14,C_Item.GetItemInfo(i.hyperlink)) if t==2 or i.isBound then print(i.hyperlink,i.isBound,t) end end end end`
- That enchanting a BoE piece in the bag sends `BAG_UPDATE`. If not, the mark stays until the next change. `/etrace`, then enchant one.
- That fresh boss loot reads as bound: the same line after a boss.
- One report has soulbound items shown as unbound in the Forever bank, only with ArkInventory on [14]. It matters once the bank gets signs.

**Worth taking:** BindsWhen's place, the spot of the stack number: looks like the game's own and is free of the defaults of Simple Item Level, Pawn, BagTags and BindMark.
**Leave out:** glows and frames (our highlight and the quality border use them), red wash at mail and auction house, a choice of corner, bind status by tooltip text. Also the game's own "can be auctioned" check: reported to refuse damaged gear, so marks would come and go [15].

**Elsewhere in Baggregate:** a vendor pays the same either way, so the totals need nothing. The planned TSM prices will need it: a soulbound piece has no auction price.

**Questions**
1. Which gear gets a mark? (a) only what you can still sell or trade, (b) only soulbound, (c) both. **(a)**: fewest marks, fits an addon about value, and never doubles Simple Item Level's diamond. Its price: soulbound shows only by the missing mark, and an unmarked white piece may be either. (b) needs no bind type, but a lock reads as "do not sell". (c) answers the owner's words most literally and marks nearly every colored piece.
2. The word "BoE" or a picture? **The word**, if it fits. A picture needs a twelfth line in the list on the options page.
3. A switch of its own? **No.** The page is full, so a new row means a scroll bar.
4. Mark boss loot that the group can still get? **Not now.** It means reading the tooltip of every bound piece, and the game's tooltip says it.

**Sources:** 1 github.com/GoldpawsStuff/BlizzardBags_BoE `main.lua:97-152` (MIT) · 2 github.com/GoldpawsStuff/Bagnon_BoE `CHANGELOG.md` 1.0.3, 1.0.4, 1.0.24, 1.0.33, 1.0.38, 1.0.43, 2.0.76; issues 6, 9, 10 · 3 github.com/phanx-wow/BindsWhen `BindsWhen.lua:119-137` (all rights reserved) · 4 github.com/nicolasbrugneaux/BagTags `BagTags.lua:33, 508, 589` · 5 github.com/doneykoo/Baganator `API/ItemButton.lua:78-187`, `Core/Config.lua:98-101` · 6 github.com/kemayo/wow-simpleitemlevel `addon.lua:37, 116, 127, 358` · 7 github.com/jlblancolb/bind-mark `PLAN.md`, `Bind.lua` (MIT) · 8 github.com/AdiAddons/AdiBags/issues/955 · 9 github.com/arkayenro/arkinventory/issues/1812 · 10 same repo, `VersionHistory.md:260` · 11 Bagnon_BoE issue 3 · 12 github.com/zmarotrix/ForeverAPI `docs/systems/Container.md:188`, `Item.md` · 13 github.com/robpaolella/bureaucracy-forever-addon/issues/206#issuecomment-7660497728 · 14 arkinventory issue 2171 · 15 github.com/Cidan/BetterBags/issues/1242. Item counts: wago.tools/db2/ItemSparse and /Item.
**Not readable:** CurseForge (bot check), icy-veins.com (403), Blizzard's support page on loot trading (login). Pawn's source was not read.

**Added while planning,** counted in the same item table:

| Class | Gray and white: never, on pickup, on equip, on use, quest | Colored: the same |
|---|---|---|
| Weapon | 807, 109, 20, 0, 7 | 42, 634, 169, 0, 0 |
| Armor | 1,151, 473, 100, 3, 12 | 26, 3,390, 978, 3, 2 |

The class "armor" also holds things that nobody can wear, which have the vial, so these numbers are a little higher than those above. Of the six that bind on use, three are for tests or marked as deprecated.

Taking off gear is recorded with a blue piece: in the frame of its `BAG_UPDATE` the slot already reads `isBound=true` (W `equip.lua:122-127`).

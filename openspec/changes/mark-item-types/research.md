# Research for `mark-item-types`

From two researchers and the planner on 2026-12-26, client build 1.60.1 (71619). Findings, not decisions: those are in [proposal.md](proposal.md) and [design.md](design.md). Nothing was run in the game, except where a line says so.

**Seen** = read in the source or in a recording of this client. **Reported** = others say so. **Concluded** = inferred. **Corrected** = the planner found something else than the first research.

CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame`, IB = `Blizzard_ItemButton/`, Docs = `Blizzard_APIDocumentationGenerated/`, all below `github.com/Gethe/wow-ui-source`, branch `forever`, `Interface/AddOns/`. Dump = `Resources/AtlasInfo.lua` in `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`. W = `github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/`, recordings of this client. Q = `github.com/Questie/Questie`, branch `master`, read for facts only: its code and data must not be used here. API = `github.com/zmarotrix/ForeverAPI`, `docs/`.

## What the owner said

- Mark each item with an icon for its type; its rarity is shown by color. Armor gets an armor icon, a resource a common reagent icon, a quest item a quest mark.
- "Stale" quest items get their own mark. Example 1: a quest needs 10, the player turns it in with 11, one stays in the bags. Example 2: a quest item that is there to be used and still lies in the bags after the quest is done.
- The icon sits in the right corner of the slot.
- "If there are other types of stale items that are possible let me know."

## The slot

- Lower right: stack count from 2 up (IB`Shared/ItemButtonTemplate.xml:23-26`). Upper left: junk coin, only at a vendor (CF.xml:139, CF.lua:1916), and the upgrade arrow (CF.xml:104), never shown by the game's bag code but used by Pawn. Left side: the "!" of an item that starts a quest (CF.lua:1866-1876). Whole slot: quality border, gold quest frame, new-item glow, cooldown.
- Upper right is free, except for a pale corner on the 124 cosmetic items (IB`Mainline/ItemButtonTemplate.lua:274-276`).
- The game dims slots itself, black at 80%: while searching, and for items that do not fit while the bank is open, while enchanting or feeding a pet (IB`Shared/ItemButtonTemplate.lua:79-116`, `Blizzard_FrameXMLUtil/ItemUtil.lua:80-115`). A sign of ours would stay bright on top (concluded). **Corrected:** one picture of the slot, `ItemContextOverlay`, is shown for both (`:49-51, 79-105`), so nothing else has to be asked, not even `isFiltered`.
- A quality border is there already from Common up, none for Poor (CF.lua:1222). So the color says something new only for gray items and for quest items, whose gold frame lies over the border. The type is the real gain.
- Colorblind mode changes nothing on slots, but players can choose six quality colors there. Use `ColorManager.GetColorDataForItemQuality`, not the bag border colors, which make Common gray too.

## Reading the type

`C_Item.GetItemInfoInstant(link)`, returns 6 and 7 are class and subclass; may return nothing (Docs`ItemDocumentation.lua:659`). The names of the classes: `Resources/LuaEnum.lua:4653` beside Dump.

| Sign | Classes | Examples and odd ones |
|---|---|---|
| Quest | `GetContainerItemQuestInfo` says quest item or names a quest, or class 12 | 153 items are quest-bound in another class; 155 in 0/8 start a quest (Craftsman's Writs) |
| Key | 13 | 34 are quest-bound; keep them keys. Silver Skeleton Key is 0/8 |
| Weapon | 2, 6 | Mining Pick 2/14, Fishing Pole 2/20, arrows 6/2, bullets 6/3 |
| Armor | 4, only if it can be worn | Rings, trinkets, shirts, off-hands 4/0, shields 4/6 |
| Usable | 0, and 4 that cannot be worn | Potion 0/1, food 0/5, bandage 0/7, poisons and Healthstone 0/8, enchant scrolls 0/6. Mana Agate 5514 and Firestones are 4/0 without a slot. 31 such items |
| Material | 7, 5, 15/1 | Cloth 7/5, leather 7/6, ore 7/7, meat 7/8, herb 7/9, Ankh 5/0, Soul Shard 15/1 |
| Recipe | 9 | Spell books 9/0 |
| Bag | 1, 11 | Reagent bags 1/11, quivers 11/2, ammo pouches 11/3 |
| Junk | 15/0 with quality Poor | About 400 items |
| Other | the rest, mostly 15 | Hearthstone 15/0, lockboxes 15/0, pets 15/2, holiday 15/3, mounts 15/5 |

- Class 12 but not what a player calls a quest item: Juju Power, Darkmoon cards, class books, Un'Goro Soil. They get the quest sign.
- Ordinary items that quests ask for (Wool Cloth, Bear Meat) stay what they are.
- After a loot `GetContainerItemInfo` can read a new slot as empty until the item's data is there. Then `BAG_UPDATE` comes again (W, notes on `BAG_UPDATE`).

## Art

- The game's six bag pictures (`bags-icon-equipment` and so on) are mush at 16.
- Clearly best in the tests: dark round ground of 16, ring in the rarity color, picture of about 11 inside. A tinted picture gets lost for gray, white, blue and purple.
- What was chosen, with sizes and sources, is in [build-sheet.md](build-sheet.md). It replaced some of the first candidates: another leaf, another key, the shield instead of a chest.
- Pictures of about 128 have no smaller copies in the file, so they may look rough when small. `Cursor_*_32` has a stray triangle in the corner; `Crosshair_*` does not.

## What went wrong for others

- Signs stay after an item moved, or bags opened singly are missed (CanIMogIt #296, #31). Every slot showed "!" because a part was never hidden (BetterBags #1053). Colors missing after login (BetterBags #1224).
- Marks stay bright while searching, "too much visual noise" (Bagnon #2195). No off switch (Bagnon #1136, #1151).
- Clicks on bag items blocked (Pawn 2.7.4, Bagnon #2240 on Forever). Keep our rule: never hook or write to item buttons.
- 64 ms per loot for 124 slots (BetterBags #1061). A leaf on a quiver "isn't accurate" (BetterBags #1300).
- Asked for by a very colorblind player: a corner icon instead of colors (Bagnon #1271). The shape carries the type.
- On Forever, BagTags marks purpose at 13 in the upper left on a dark ground, with a switch per tag; its own pins sit upper right.
- Simple Item Level can write its number into the same corner. Its settings can move it.

## Drawing and events

- Open, close, bag swap, combined or separate: `UpdateContainerFrameAnchors`. When a bag opens, its slots are handed out and filled before that function runs (CF.lua:1295-1314). The combined window runs it once more, earlier, in its `OnShow` (CF.lua:2857-2860).
- Loot, move, split, sort: `BAG_UPDATE`, joined on the next frame, registered only while a bag window is visible.
- Dimming: `INVENTORY_SEARCH_UPDATE` (Docs`ContainerDocumentation.lua:715`) and `ItemButtonUtil.Event.ItemContextChanged`, both one frame later.
- `GetContainerItemInfo`, `GetContainerItemQuestInfo` and `GetItemInfoInstant` returned normal values in combat (API `systems/Container.md`, `systems/Item.md`).
- The client measures every addon by itself: `C_AddOnProfiler.GetAddOnMetric(name, metric)`, in milliseconds (Docs`AddOnProfilerDocumentation.lua:45`), "enabled for all users" (`:121-123`).

## Leftover quest items

What the client says:

- It never ties a bag item to a quest by item ID, except when a quest is handed in: `GetQuestID()`, `GetNumQuestItems()` and `GetQuestItemInfo("required", i)` at `QUEST_PROGRESS`. Seen (W `quest.lua:8707-8715`): quest 33 gave "Tough Wolf Meat", 133972, 8, 1, true, 750, the last one being the item ID. `GetQuestID()` still gives 33 at `QUEST_COMPLETE` (`:8731`).
- **A turn-in in the recording** (W `quest.lua:8767-8858`), in seconds: 122.232 `QUEST_TURNED_IN`, the completed flag still false. 122.368 `BAG_UPDATE`, all eight pieces are gone, `BAG_UPDATE_DELAYED`, `QUEST_LOG_UPDATE`, `QUEST_REMOVED`. 122.376 `QUEST_LOG_UPDATE`. 122.537 `BAG_UPDATE` once more, for the reward.
- **Corrected:** `BAG_UPDATE_DELAYED` comes before `QUEST_REMOVED`. The first research wanted to wait for one after it. Without a reward item none may ever come. Decision 11 needs no waiting.
- Q writes that on Forever `QUEST_TURNED_IN` can come up to a minute after `QUEST_REMOVED`, or not at all, and that the flag is set by `QUEST_REMOVED` (`Modules/EventHandler/QuestEventHandler.lua:447-450`). So decide by the flag.
- `C_Container.GetContainerItemQuestInfo(bag, slot)`: `isQuestItem`, `questID` (nil unless the item starts a quest), `isActive` (Docs`ContainerDocumentation.lua:281, 817`).
- `C_QuestLog.IsQuestFlaggedCompleted`, `IsOnQuest`, `IsRepeatableQuest`: Docs`QuestLogDocumentation.lua:916, 825, 1036`.
- `C_Item.GetItemInfo`: return 12 class (12 = quest), return 14 bind type (4 = quest).
- `GetQuestLogSpecialItemInfo(logIndex)`: link of the usable item of a quest in the log (`Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerShared.lua:53`). Not recorded on this client.
- Never call `SetAbandonQuest()`: with the game's abandon question open, Yes could drop another quest.

What the server does: some quests take every copy, others only the required number. Leftovers after Light's Justice (25 Intact Limbs, item 268580) are reported on Forever, not recorded.

### What a quest in the log still asks for

`C_QuestLog.GetQuestObjectives(questID)`: rows with a text such as "0/8 Tough Wolf Meat", no item ID. The name in the text matches the item in nearly all cases. Three states look alike there, an empty list:

| State | How often | How to tell |
|---|---|---|
| The quest has no objectives | 1,501 of 5,811 quests, so about every fourth | `HaveQuestData(questID)` is true and `C_QuestLog.GetNumQuestObjectives(questID)` is 0 |
| Its data is not loaded | Unknown | `HaveQuestData(questID)` is false. Blizzard's own tooltip then writes "Retrieving data" (`Blizzard_GameTooltip/Mainline/GameTooltip.lua:643`), and `Blizzard_FrameXML/PVPUITemplates.lua:142-148` asks it before it reads the rows |
| A loading screen | At each | **Not to be told by any function.** Q writes that between `PLAYER_LEAVING_WORLD` and `PLAYER_ENTERING_WORLD` the client answers no rows for every quest in the log, and that `HaveQuestData` can be true meanwhile (`Modules/Quest/QuestLogCache.lua:87, 115-122`). Only the time tells it |

Two more things that Q reports: `HaveQuestData` can be true before a row has its type (`:132`), and some quests have rows with an empty text for good, so waiting for those never ends (`Modules/Libs/QuestieLib.lua:439-444`).

- **After a loading screen** the client loads the bags in one go. Seen in three recordings, the login and the `/reload` in `crates/wowlua-engine/data/camelot-login.txt` and `camelot-reload.txt` of the same repository, build 70425, the hearthstone in W `hearth.lua:361-436, 523-1702`. In seconds after `PLAYER_ENTERING_WORLD`:

  | | `LOADING_SCREEN_DISABLED` | The bags, `BAG_UPDATE_DELAYED` | `QUEST_LOG_UPDATE` with them |
  |---|---|---|---|
  | Login | 2.62 | 2.62 | 2.62 |
  | `/reload` | 0 | 0.58 | 0.58 |
  | Hearthstone | 0 | 0.22 | 0.22 |

  At the hearthstone 79 `BAG_UPDATE` came in that one frame, and already at the first of them every slot could be read. Right before `PLAYER_ENTERING_WORLD` the character wore nothing: `GetInventoryItemDurability` returned nothing for any slot (`:361-381`). So the items are gone at first, and a number that only appears is no new item. What `GetItemCount` says in between is concluded from that, not recorded. No timer runs until `LOADING_SCREEN_DISABLED` (`crates/wowlua-engine-core/src/login.rs`, notes at the top).
- `HaveQuestData` has no page in Blizzard's docs, but it is in the client (Dump's folder, `GlobalAPI.lua:6025`) and Blizzard's code calls it in 12 places.
- `C_QuestLog.RequestLoadQuestByID(questID)` asks for the data, `QUEST_DATA_LOAD_RESULT` answers with `questID, success` (Docs`QuestLogDocumentation.lua:1219, 1338`; Blizzard uses the pair in `Blizzard_ObjectAPI/Mainline/AsyncCallbackSystem.lua:17`).
- Quests below a closed heading of the log are in the list too (W `questlog.lua:31-40`).
- The text in the ten other languages is "name: 0/8" or "0/8 name" (`QUEST_ITEMS_NEEDED`, `GlobalStrings/` in Dump's folder). **Corrected:** French has a no-break space before the colon.
- Q writes that a failed quest loses its rows (`Modules/Quest/QuestLogCache.lua:119`), and that a quest which was done before and is removed again cannot be told from a finished one by the flag (`QuestEventHandler.lua:448`).

### Which items two quests name

See [guard-list.md](guard-list.md). **Corrected:** the first research had 22 numbers and "43 more". It had left out pairs of quests with the same title and items of which only one is asked for. The new count leaves nothing out and has 640. After `reviewer` 224 more came, which start a daily quest: `flags` of the quests, together with `StartQuestID` of the client's table ItemSparse. QuestieDB must not be shipped (GPL-3 or all rights reserved).

**Looks left over but is not:** Ensorcelled Parchment 3706 (starts 551, 554 takes it), Extra-Dimensional Ghost Revealer 22115, Lieutenant's Insignia 14544 (handed back by the next quest), Bloodscalp Tusk 3901 (9 for one quest, 30 for another), Zorbin's Ultra-Shrinker 18904, Minion's Scourgestone 12840, Mallet of Zul'Farrak 9240, Drakefire Amulet 16309, Shadowforge Key 11000, Coin of Ancestry 21100, Un'Goro Soil 11018. All eleven are on the list.

**Mistakes of others:** three addons marked a chain item after its first quest (Magic Eraser, Quest Item Tip, QuestTips); one player could not finish a quest. Quest Item Purge stuttered from too many rescans.

## Other kinds of items that nobody needs any more

The answer to the owner's last question:

| Verdict | Kinds |
|---|---|
| Certain enough | Bound starter of a finished quest (rule B, this change). Bound recipe, mount or toy already known: second version, after one look at the tooltip line `ITEM_SPELL_KNOWN` (`enUS.lua:13050`; requirement type `NotAlreadyKnown` 14, Docs`TooltipInfoSharedDocumentation.lua:148`) |
| Only with softer words | Items handed out for a quest (rule C). Known recipes that are not bound: they can be sold or given to another character |
| Left out | Starters this character can never take, recipes for a missing profession, keys and attunements, old food, potions, bandages, ammunition, reagents of other classes, soul shards, event items, reputation turn-ins, timed and conjured items, used-up charges, gear that is weak or cannot be worn. The game does not say it, or it is a matter of taste |

## Seen in the game

A screenshot of the owner from 2026-12-26, with combined bags:
- Our overlays lie in front of the slots, glow and darkening. Not seen yet: separate bags, another window on top of the bags, the bank.
- A gold line of about one pixel stays bright under darkened quest items. Likely reason: the game's quest frame is 37 by 38 and hangs from the top (CF.xml:95-102), our dark layer is 37 by 37.
- The game's pale corners on a cosmetic item, one of them in the upper right.

## Open until somebody looks in the game

Group 8 of [tasks.md](tasks.md) has a check for each, and nothing waits for them: what `isQuestItem` covers, and whether an item still names the quest it starts when that quest is done; that a surplus stays after a turn-in; when a handed-out item arrives, and whether it stays; which quests have a usable item; whether daily quests count as repeatable; that a Mana Agate counts as not wearable; how all signs look, above all the vial and the backpack.

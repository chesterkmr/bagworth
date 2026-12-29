# WoW API confirmed for Forever

Read in Blizzard's UI source for build 1.60.1 (71542) between 2026-12-22 and 2026-12-26, unless a row says otherwise. Build 71619 differs only in `version.txt` and `Blizzard_SettingsDefinitions_Shared/Network.lua`. Nothing here was run in game, except the readings under "Where the character is" and the answer under "Functions of TradeSkillMaster". What was seen or measured in a screenshot says so in its own entry.

Paths are below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`. `Docs/` stands for `Blizzard_APIDocumentationGenerated/`. Line numbers move with new builds: search for the name.

## Bags and items

| Name | Facts | Source |
|---|---|---|
| `C_Container.GetContainerNumSlots(bag)` | Returns the number of slots | `Docs/ContainerDocumentation.lua:313` |
| `C_Container.GetContainerItemInfo(bag, slot)` | Returns one table, or nothing for an empty slot | `:192`, fields `:766` |
| `C_Item.GetItemInfo(itemInfo)` | 18 returns, or nothing while the item loads. Also takes only the part of a link that says which item it is, such as `item:2589::::::::14:1491:::::::::`. That is from the wiki, `API_C_Item.GetItemInfo` | `Docs/ItemDocumentation.lua:626` |
| `C_Item.GetItemInfoInstant(itemInfo)` | Returns 1 item ID, 4 the place where it is worn, 5 the picture, 6 class, 7 subclass. May return nothing. The item cannot be worn if return 4 is empty or begins with `INVTYPE_NON_EQUIP`: there are two such texts, `INVTYPE_NON_EQUIP` and `INVTYPE_NON_EQUIP_IGNORE`. Whether a Mana Agate has one of the three is check 8.1 of `mark-item-types` | same file, `:659, 671-677`; client dump, `GlobalStrings/enUS.lua:12626, 12627` |
| `C_Container.GetContainerItemQuestInfo(bag, slot)` | Returns one table: `isQuestItem`, `questID` of the quest that the item starts, nil for none, and `isActive`. What `isQuestItem` covers, and whether the ID is still there once that quest is done, is not known: check 8.1 of `mark-item-types` | `Docs/ContainerDocumentation.lua:281, 817` |
| `C_Item.GetItemCount(itemInfo, includeBank)` | How many the character has, with `true` also those in the bank. Whether that is right before the bank was open once is not known | `Docs/ItemDocumentation.lua:451` |
| `C_Item.GetItemSpell(itemInfo)` | The spell that using the item casts. Returns nothing if it has no use | same file, `:970` |
| `C_Item.GetItemClassInfo(classID)` | The name of a class of items, translated by the client. We take "Key" from it, and for the price row the shorter name of seven more classes when that of a sign is too long. The docs say that it is never nil, so an empty text counts as no name too | same file, `:404` |
| `Enum.ItemClass` | Consumable 0, Container 1, Weapon 2, Armor 4, Reagent 5, Projectile 6, Tradegoods 7, Recipe 9, Quiver 11, Questitem 12, Key 13, Miscellaneous 15 | client dump, `LuaEnum.lua:4653` |
| `Enum.ItemMiscellaneousSubclass` | Of class 15: Junk 0, Reagent 1, CompanionPet 2, Holiday 3, Other 4, Mount 5 | same file, `:5012` |
| `Enum.ItemBind` | How an item binds, return 14 of `C_Item.GetItemInfo`: None 0, OnAcquire 1, OnEquip 2, OnUse 3, Quest 4, Unused1 5, Unused2 6, ToWoWAccount 7, ToBnetAccount 8, ToBnetAccountUntilEquipped 9. Weapons and armor have 0, 1 and 2, a few 3 or 4. No item has 7 to 9 | same file, `:4641`; counted in the item table of the client, `research.md` of `mark-boe-gear` |
| `Enum.BagIndex` | Keyring -1, Backpack 0, Bag_1 to Bag_4, ReagentBag 5, bank from 6 | `Docs/BagIndexConstantsDocumentation.lua` |
| `NUM_TOTAL_EQUIPPED_BAG_SLOTS` | Bags plus reagent bag: 5 | `Blizzard_FrameXMLBase/Constants.lua:170`; value from the client dump below |
| `Enum.ItemQuality` | Poor 0, Common 1, Uncommon 2, Rare 3, Epic 4, Legendary 5, Artifact 6, Heirloom 7, WoWToken 8 | client dump, `LuaEnum.lua:5104` |

Fields of the `GetContainerItemInfo` table: `iconFileID`, `stackCount`, `isLocked`, `quality`, `isReadable`, `hasLoot`, `hyperlink`, `isFiltered`, `hasNoValue`, `itemID`, `isBound`, `itemName`. Only `quality` can be nil.

`isBound` says whether this piece is bound to the character (`Docs/ContainerDocumentation.lua:780`). It is true at once when a bound piece is taken off: recorded with a blue one, whose slot reads `isBound=true` in the same frame as its `BAG_UPDATE` (`github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/equip.lua:122-127`, build 70450).

Returns of `C_Item.GetItemInfo` that matter here: 1 name, 2 link, 3 quality, 8 largest stack, 11 sell price in copper, 12 class, 14 bind type (`:649, 651`).

Right after a loot, `GetContainerItemInfo` can read a new slot as empty until the client has the item. `BAG_UPDATE` then comes again (`github.com/DomenikIrrgang/wowlua`, `docs/reference/api/notes/BAG_UPDATE.md`).

After a loading screen the client loads all bags in one frame, with one `BAG_UPDATE` after the other, and `QUEST_LOG_UPDATE` comes in the same frame. Before that the character has none of its items, at least nothing worn (`hearth.lua:361-381`), so the bags are very likely empty too. Recorded in the same repository, in seconds after `PLAYER_ENTERING_WORLD`: 2.6 at a login, 0.6 at a `/reload` (`crates/wowlua-engine/data/camelot-login.txt`, `camelot-reload.txt`, build 70425), 0.22 at a hearthstone (`crates/wowlua-engine/tests/client/scenarios/hearth.lua:409, 523-1702`). `LOADING_SCREEN_DISABLED` comes in the same frame as the bags at the login, and right after `PLAYER_ENTERING_WORLD` at the two others. No timer runs before it.

## Events

| Event | Payload | Source |
|---|---|---|
| `BAG_UPDATE` | `bagID` | `Docs/ContainerDocumentation.lua:661` |
| `GET_ITEM_INFO_RECEIVED` | `itemID, success`. Marked `SynchronousEvent`, which the source does not explain: it might fire inside `C_Item.GetItemInfo` | `Docs/ItemDocumentation.lua:1815-1816` |
| `INVENTORY_SEARCH_UPDATE` | none. The game has darkened the slots that do not match the search, or lit them up again | `Docs/ContainerDocumentation.lua:715` |
| `LOOT_READY` | `autoloot`. Recorded: up to twice for one body, and the item was in the bags up to a second later (W `quest.lua:943-993`, see "Loot messages") | `Docs/LootDocumentation.lua:231` |
| `QUEST_ACCEPTED` | `questId` | `Docs/QuestLogDocumentation.lua:1312` |
| `QUEST_PROGRESS`, `QUEST_COMPLETE` | none. The two pages of the window for handing in, see "Quests" | `Docs/QuestOfferDocumentation.lua:97`, `Docs/QuestLogDocumentation.lua:1332` |
| `QUEST_REMOVED` | `questID, wasReplayQuest`. The quest has left the log, handed in or abandoned | same file, `:1385` |
| `QUEST_LOG_UPDATE` | none. Something in the quest log has changed | same file, `:1373` |
| `QUEST_DATA_LOAD_RESULT` | `questID, success`. Answers `C_QuestLog.RequestLoadQuestByID` | same file, `:1338` |
| `ADDON_LOADED` | `addOnName, containsBindings` | `Docs/AddOnsDocumentation.lua:391` |
| `PLAYER_ENTERING_WORLD` | `isInitialLogin, isReloadingUi`. Inferred: both are false on any other loading screen | `Docs/SystemDocumentation.lua:136` |
| `PLAYER_LEAVING_WORLD` | none. Inferred: a loading screen begins | same file, `:145` |
| `ZONE_CHANGED_NEW_AREA` | none. Inferred: comes also without a loading screen, on the way from one open zone to the next | `Docs/MapDocumentation.lua:663` |
| `PLAYER_LOGIN` | none. Once at a login and once at a reload. Recorded in the same frame as the first `PLAYER_ENTERING_WORLD`, right before it (`github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/data/camelot-login.txt:306, 308`, `camelot-reload.txt:246, 248`, build 70425) | `Docs/SystemDocumentation.lua:153` |
| `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED` | none. A fight begins and ends. Not recorded: that `InCombatLockdown()` is still false at the first and false again at the second. `NearBeam.lua` also keeps what the first one said | `Docs/UnitDocumentation.lua:3887, 3893` |
| `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST` | none. Inferred: the second also comes when the ghost leaves the body, so ask `UnitIsDeadOrGhost` | `Docs/DeathInfoDocumentation.lua:131, 125, 147` |
| `PLAYER_UPDATE_RESTING` | none. Into a town or an inn, or out of it. Ask `IsResting()` | `Docs/UnitDocumentation.lua:3992`, `Docs/PlayerScriptDocumentation.lua:1471` |
| `UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED` | none. Another size of the interface, or of the screen | `Docs/UIManagerDocumentation.lua:91`, `Docs/VideoDocumentation.lua:137` |
| `PLAYER_CONTROL_LOST`, `PLAYER_CONTROL_GAINED` | none. Inferred: also at the start and at the end of a flight. Whether `UnitOnTaxi` already says yes at the first is not known | `Docs/LossOfControlDocumentation.lua:140, 134` |
| `SKILL_LINES_CHANGED` | none. A profession or its skill has changed. It comes often | `Docs/SkillInfoDocumentation.lua:105` |
| `CVAR_UPDATE` | `eventName, value`: the name of a setting, whose capital letters can differ from ours. See "Settings of the game" | `Docs/ConsoleDocumentation.lua:176` |
| `NAME_PLATE_UNIT_ADDED`, `NAME_PLATE_UNIT_REMOVED` | `unitToken`, such as "nameplate3". See "Nodes and nameplates" | `Docs/NamePlateManagerDocumentation.lua:120, 141` |
| `UNIT_SPELLCAST_SENT` | `unitTarget, target, castGUID, spellID`. `target` is the name of what the spell is for, nil if there is none (recorded). See "What was gathered" | `Docs/UnitDocumentation.lua:4805` |
| `UNIT_SPELLCAST_INTERRUPTED`, `UNIT_SPELLCAST_FAILED`, `UNIT_SPELLCAST_FAILED_QUIET` | `unitTarget, castGUID, spellID`, and more that we do not use. The last one is for a cast that the game refuses because another one is in progress. See "What was gathered" | same file, `:4744, 4716, 4730` |
| `UNIT_SPELLCAST_CHANNEL_START`, `UNIT_SPELLCAST_CHANNEL_STOP` | `unitTarget, castGUID, spellID`, and more. Fishing is such a spell, for 30 seconds or until something bites | same file, `:4615, 4629` |
| `MINIMAP_UPDATE_ZOOM` | none. Another zoom, or the map has changed between inside and outside. See "The minimap" | `Docs/MinimapDocumentation.lua:280` |
| `WORLD_CURSOR_TOOLTIP_UPDATE` | `anchorType`, 0 when the mouse leaves. The mouse has come to something in the world, or left it | `Docs/CursorDocumentation.lua:52` |
| `PLAYER_LOGOUT` | none. Also before a reload, just before the saved tables are written, according to the wiki | `Docs/SystemDocumentation.lua:159` |
| `CHAT_MSG_LOOT`, `CHAT_MSG_MONEY` | `text` comes first. Items in the first, coins in the second, see "Loot messages" | `Docs/ChatInfoDocumentation.lua:1816, 1843` |
| `CHAT_MSG_COMBAT_XP_GAIN` | `text` comes first. For kills, but also for quests, see "XP" | `Docs/ChatInfoDocumentation.lua:1458` |
| `QUEST_TURNED_IN` | `questID, xpReward, moneyReward`. Reported to come a minute late at times, or never, see "XP" | `Docs/QuestLogDocumentation.lua:1396` |
| `PLAYER_XP_UPDATE` | `unitTarget`. Also fires for other units | `Docs/UnitDocumentation.lua:3998` |
| `PLAYER_LEVEL_CHANGED` | `oldLevel, newLevel, real`. Inferred: `UnitLevel` has the new level by then, because the game's own player frame reads it at this event | same file, `:3820`; used in `Blizzard_UnitFrame/Mainline/PlayerFrame.lua:119, 307, 321` |
| `UPDATE_EXHAUSTION` | none. The rested XP has changed | same file, `:4913`; used in `Blizzard_StatusTrackingBar/Shared/ExpBar.lua:120` |
| `MERCHANT_SHOW` | none | `Docs/MerchantFrameDocumentation.lua:112` |
| `MERCHANT_CLOSED` | none | `Docs/MerchantFrameDocumentation.lua:96` |
| `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` | `type`, from `Enum.PlayerInteractionType`. Opens the bank window, for three types of banker. `BANKFRAME_OPENED` exists too, but the window does not depend on it | `Docs/PlayerInteractionManagerDocumentation.lua:113`, `Blizzard_UIPanels_Game/Shared/PlayerInteractionFrameManager.lua:171`, `Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua:111-135`, `Docs/BankDocumentation.lua:398` |

That `GetItemInfo` is answered only by `GET_ITEM_INFO_RECEIVED`, and `RequestLoadItemDataByID` only by `ITEM_DATA_LOAD_RESULT`, was observed on 1.60.1 by the author of the QuestieTrace addon.

## Loot messages

The text alone says whose loot it is and how it came. `Earnings.lua` makes its patterns from the client's own texts. Lines are those of `GlobalStrings/enUS.lua` in the client dump, build 1.60.1 (71139), and are the same in the other languages. "Recorded" means that someone wrote the line down in this client:

- W: `github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/`, build 70425, `mail2.lua` build 70450
- O: `github.com/Omnyseus/OmnyForever`, `.scratch/golddigger/issues/01-module-and-session.md:59`, 2026-12-09
- A: `github.com/MaddisonM79/ryna_agent`, `docs/forever-client-api.md:602`, 2026-11-20

| Text | Line | In the game | Known from |
|---|---|---|---|
| `LOOT_ITEM_SELF`, `LOOT_ITEM_SELF_MULTIPLE` | 13878, 13879 | "You receive loot: [item]", for two "[item]x2" | Recorded for a mob and for ore: W `combat.lua:984`, `profession.lua:100, 331`. For an herb: `github.com/McTalian-WoW-Addons/RPGLootFeed/issues/627`, build 70170 |
| `LOOT_ITEM_PUSHED_SELF` | 13874 | "You receive item: [item]", for what is bought, from a quest or from mail | Recorded: W `vendor.lua:618`, `quest.lua:8783`, `mail.lua:495` |
| `YOU_LOOT_MONEY`, `ERR_AUTOLOOT_MONEY_S` | 25924, 7853 | "You loot 3 Silver, 8 Copper". The two differ in Spanish and Chinese | Recorded: O. Which of the two it was cannot be seen in English |
| `LOOT_MONEY_SPLIT` | 13894 | "Your share of the loot is 42 Copper." In all eleven language files it differs from both texts of the row above, so the text alone tells a share from coins looted alone | Recorded in a group: A. The comparison: `GlobalStrings/`, build 71139 |
| `YOU_LOOT_MONEY_GUILD`, `YOU_LOOT_MONEY_MOD`, `LOOT_MONEY_SPLIT_GUILD`, `LOOT_MONEY_SPLIT_MOD` | 25925, 25926, 13895, 13896 | Own coins with a second amount | Only the text. Whether the game ever prints them is not known |
| `GOLD_AMOUNT`, `SILVER_AMOUNT`, `COPPER_AMOUNT` | 10327, 19323, 5243 | "3 Silver", part of every coin message | Recorded: silver and copper in O, copper in A. Gold is not recorded |

- In Korean the first two rows have the same text, so loot cannot be told from a purchase. In Russian and Korean looted items and looted coins have the same text, so only the event tells them apart.
- Some texts hold grammar codes, `|4one:few:many;` or `|1a;b;`. Whether they are still in the message is not known, so both forms are read.
- Selling, buying back, gold from mail and the bank print no such message (W `vendor.lua`, `mail2.lua`, `bank.lua`).
- `issecretvalue(value)` tells whether the game hides a value (`Docs/FrameScriptDocumentation.lua:287`). It is marked `AllowedWhenUntainted`, and no one here has tried it with a text that is really hidden. One addon counted 2,746 loot and 745 coin messages, 994 of them in combat, and none was hidden (`github.com/zmarotrix/ForeverAPI`, `docs/systems/ChatInfo.md:829, 836`). That does not hold everywhere: a hidden chat message was reported from a battleground (`github.com/will0w7/MoneyLooter/issues/43`, 2026-12-02). By the lines in the error it was a `CHAT_MSG_SYSTEM` (`core/Core.lua:414, 459, 490` of its version 2.1.1). Whether loot messages are hidden there too is not known, so `Tracker.lua` and `XP.lua` ask for every message. `Zones.lua` asks too, see "Where the character is".
- **Nil and `issecretvalue`:** the docs mark its parameter with `Nilable = false` (same file, `:295`), so do not hand it nil. Blizzard itself does, for `/dump` and `/etrace`, so it may raise no error (concluded, not tried). Both ask `type(value)` before and compare its answer, also for a hidden value, so `type` may touch one (`Blizzard_SharedXML/Dump.lua:308-312`, `Blizzard_EventTrace/Blizzard_EventTrace.lua:783-797`).

## XP

W and A are the recordings named under "Loot messages".

| Name | Facts | Source |
|---|---|---|
| `UnitXP("player")`, `UnitXPMax("player")`, `UnitLevel("player")` | XP in the present level, how much this level needs, and the level. The docs do not mark them as hidden, and they were readable in dungeon fights (A). Reported: the first is already 0 at `PLAYER_LOGOUT` (`github.com/cebor/wayledger`, `docs/data-contract.md`) | `Docs/UnitDocumentation.lua:3474, 3489, 2474`; used in `Blizzard_StatusTrackingBar/Shared/ExpBar.lua:19-21` |
| `GetXPExhaustion()` | The rested XP that is left, nil for none | `Docs/PlayerScriptDocumentation.lua:1168`; used in `Blizzard_StatusTrackingBar/Shared/ExpBar.lua:128` |
| `GameRulesUtil.IsPlayerAtEffectiveMaxLevel()` | Whether the character is at the highest level. What `UnitXPMax` returns there is not known | `Blizzard_SharedXML/GameRulesUtil.lua:134` |
| `BreakUpLargeNumbers(number)` | Text that separates thousands as the client does | `Docs/LocalizationDocumentation.lua:42`; used for XP in `Blizzard_AdventureMap/AM_QuestDialog.lua:113` |

The amount comes only from the XP bar. Messages only say where it came from. Their texts are in `GlobalStrings/enUS.lua` of the client dump, build 1.60.1 (71139), on the same lines in every language.

- **Kills:** 15 texts, `COMBATLOG_XPGAIN_` followed by `FIRSTPERSON`, `EXHAUSTION1`, `EXHAUSTION2`, `EXHAUSTION4` or `EXHAUSTION5`, each alone, with `_GROUP` and with `_RAID` (lines 4388-4402). "Young Wolf dies, you gain 50 experience." is recorded (W `combat.lua:689`).
- **Not kills:** the four texts without a name, such as "You gain 170 experience." (lines 4403-4406). The game writes that one for a quest (W `quest.lua:8754`), so such a line does not prove a kill.
- **Numbered codes:** `%1$s` and `%2$d` instead of `%s` and `%d` stand in all 15 texts in German and in 13 of them in Russian and in Korean. `Earnings.lua` drops the number, which is right only while the codes stand in the order in which the reader wants them. No text about loot or coins has such codes.
- **Order,** recorded in W, never with a bonus:
  - Kill or quest: first the message, then `PLAYER_XP_UPDATE`, in the same frame or up to 0.42 seconds later.
  - New level: message and `PLAYER_LEVEL_UP` while all values are still old. 0.33 seconds later `PLAYER_LEVEL_CHANGED`, then `PLAYER_XP_UPDATE` twice, with XP and maximum both new (`quest.lua:4954-5045`).
  - Quest: the line without a name, 0.05 seconds later `QUEST_TURNED_IN`, 0.14 seconds after that the bar (`quest.lua:8754-8786`). Another addon reports that `QUEST_TURNED_IN` can come a minute late or never (`github.com/Bajtlamer/titan-gathered-forever-v3`, `release-notes/ref-unreleased.md`).
- **Bonus for rested XP or a group:** the number in a kill message most likely includes it, but that is not settled. For it: a rested kill of 252 took 252 from the rested XP, and the number matched the bar in 371 group kills (`github.com/ljukas/forever-addons`, `CLAUDE.md:45, 54-61` and pull request 44, build 70888). Against it: two other addons add the bonus to the number. Decision 4 of `track-xp` names them, and its tasks 7.1 and 7.5 settle it.

## Quests

Only `Leftovers.lua` asks. W is the recording named under "Loot messages". Q is `github.com/Questie/Questie`, branch `master`, read for facts only: its code and data must not be used here.

| Name | Facts | Source |
|---|---|---|
| `GetQuestID()` | The quest whose window is open. Recorded at `QUEST_DETAIL`, the window with Accept, and at `QUEST_PROGRESS` and `QUEST_COMPLETE` | Not in the docs. Client dump, `GlobalAPI.lua:5770`; W `quest.lua:103, 8712, 8731`; used in `Blizzard_UIPanels_Game/Mainline/QuestFrame.lua:48` |
| `GetTitleText()` | The name of that quest | Not in the docs. Client dump, `GlobalAPI.lua:5931`; W `quest.lua:8708`; used in the same file, `:212` |
| `GetNumQuestItems()`, `GetQuestItemInfo("required", index)` | How many kinds of items the quest takes, and one of them. Recorded at `QUEST_PROGRESS`: "Tough Wolf Meat", 133972, 8, 1, true, 750, the last one being the item ID. Ask only up to that number: decision 11 of `mark-item-types` says that the second raises an error beyond it, but names no source. What both say at `QUEST_COMPLETE` of a quest that takes nothing is not recorded, so we ask only at `QUEST_PROGRESS` | Not in the docs. Client dump, `GlobalAPI.lua:5682, 5771`; W `quest.lua:8714-8715`; used in the same file, `:231, 271` |
| `GetQuestLogSpecialItemInfo(logIndex)` | The item that a quest in the log offers for use, such as a torch: link, then picture. Returns nothing without one (concluded). Not recorded on this client | Not in the docs. Client dump, `GlobalAPI.lua:5794`; used in `Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerShared.lua:53` |
| `AcceptQuest()` | The click on Accept. We only hook it. Quests that begin with `AcknowledgeAutoAcceptQuest` or `ConfirmAcceptQuest` do not run it | Not in the docs. `Blizzard_UIPanels_Game/Mainline/QuestFrame.lua:639-649` |
| `HaveQuestData(questID)` | Whether the client has the data of a quest. Without it Blizzard's own tooltip writes "Retrieving data" | Not in the docs. Client dump, `GlobalAPI.lua:6025`; used in `Blizzard_GameTooltip/Mainline/GameTooltip.lua:643` |
| `C_QuestLog.RequestLoadQuestByID(questID)` | Asks the server for that data. `QUEST_DATA_LOAD_RESULT` answers | `Docs/QuestLogDocumentation.lua:1219` |
| `C_QuestLog.GetNumQuestLogEntries()`, `GetInfo(logIndex)`, `GetLogIndexForQuestID(questID)` | The first counts the headings too. The second returns one table or nil, with `questID`, `isHeader` and `frequency`, which can be nil. Quests below a closed heading are in the list too (recorded, W `questlog.lua:31-40`) | same file, `:303, 191, 206`, the fields `:1547` |
| `Enum.QuestFrequency` | Default 0, Daily 1, Weekly 2, ResetByScheduler 3 | client dump, `LuaEnum.lua:6700`; `Docs/QuestLogDocumentation.lua:1486` |
| `C_QuestLog.GetQuestObjectives(questID)`, `GetNumQuestObjectives(questID)` | The first returns a list of rows with `text` and `type`, among others, or nothing. The text is like "0/8 Tough Wolf Meat", without an item ID | same file, `:477, 1581, 313` |
| `C_QuestLog.IsQuestFlaggedCompleted(questID)`, `IsOnQuest(questID)`, `IsRepeatableQuest(questID)`, `IsFailed(questID)` | Whether the quest is done, is in the log, can be repeated, has failed. Whether the third is true for daily quests is not known, check 8.1 of `mark-item-types`, so `frequency` is asked too | same file, `:916, 825, 1036, 764` |
| `C_QuestLog.GetTitleForQuestID(questID)` | The name of any quest, nil while the client does not know it | same file, `:668` |
| `OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION` | "%s (Optional)", put around the text of a goal that the player may leave out | client dump, `GlobalStrings/enUS.lua:15198` |

Never call `SetAbandonQuest()`: with the game's question open, its Yes could then drop another quest.

### What a quest in the log asks for

`GetQuestObjectives` gives an empty list in several cases, and only the first means that the quest asks for nothing:

| Case | How to tell |
|---|---|
| The quest has no goals. About every fourth: 1,501 of the 5,811 quests that were counted for the guard list | `HaveQuestData` is true, `GetNumQuestObjectives` is 0, and `IsFailed` is false |
| Its data is not loaded | `HaveQuestData` is false |
| A loading screen | **No function tells it.** Q writes that between `PLAYER_LEAVING_WORLD` and `PLAYER_ENTERING_WORLD` the client answers no rows for every quest in the log, and that `HaveQuestData` can be true meanwhile (`Modules/Quest/QuestLogCache.lua`). Only the time tells it, so `Leftovers.lua` waits until five seconds after the bags are there |
| The quest has failed and lost its rows | `IsFailed`. Reported by Q in the same file |

- Q also reports that `HaveQuestData` can be true before a row has its type, and that some quests have rows with an empty text for good, so never wait for those.
- **A row can have its count before it has the name of its item,** such as `0/8 `. The forms, in the eleven files of `GlobalStrings/`: `QUEST_ITEMS_NEEDED`, `QUEST_ITEMS_NEEDED_NOPROGRESS`, `QUEST_INTERMEDIATE_ITEMS_NEEDED` and `ERR_QUEST_ADD_ITEM_SII` (`enUS.lua:17777, 17778, 17776, 8871`). They have the name before or behind the count, with colons, brackets and spaces that differ by language, in Chinese the wide ones. Only the first is recorded, in English. So look for a letter of a name, not for the signs of a count: `isNameless` in `Leftovers.lua`.

### The order of a turn-in

Recorded once, with a quest that takes 8 of an item and gives another (W `quest.lua:8767-8858`), in seconds:

| Time | What comes |
|---|---|
| 122.232 | `QUEST_TURNED_IN`. `IsQuestFlaggedCompleted` is still false, and all copies are still in the bags |
| 122.368 | `BAG_UPDATE`, the copies are gone. Then `BAG_UPDATE_DELAYED`, `QUEST_LOG_UPDATE` and `QUEST_REMOVED`, all in the same frame |
| 122.376 | `QUEST_LOG_UPDATE`, the quest is gone from the log |
| 122.537 | `BAG_UPDATE` once more, for the reward |

- `BAG_UPDATE_DELAYED` comes before `QUEST_REMOVED`, and without a reward none may ever come after it.
- Q writes that `QUEST_TURNED_IN` can come up to a minute after `QUEST_REMOVED` or not at all, and that the flag is set by `QUEST_REMOVED` (`Modules/EventHandler/QuestEventHandler.lua`). So decide by the flag.
- Whether the quest takes every copy or only the number it asks for depends on the quest. That some stay is reported, not recorded: check 8.8 of `mark-item-types`.
- In which order `QUEST_ACCEPTED` and the item that the quest hands out come is not recorded: check 8.10.

## Where the character is

Only `Zones.lua` asks. `GetInstanceInfo()` (`Docs/InstanceDocumentation.lua:103`) returns 11 values, and we use the first two: the name of the instance and its kind. The docs mark neither it nor `GetRealZoneText()` as returning hidden values. A is the recording named under "Loot messages".

| `GetInstanceInfo()` | Known from |
|---|---|
| Inside Dire Maul: "Dire Maul", "party", 1, "Normal", 5, 0, false, 429, and `GetRealZoneText()` also gives "Dire Maul". The same again after `/reload` inside | Read in the game by the owner on 2026-12-26 |
| Inside Dire Maul `issecretvalue` says false for the name. This was asked for as a reading in a fight, but whether the owner was in one is not known. The kind was not asked about, but was printed as "party" | The same |
| Inside: "Stormwind Stockade", "party". Outside the kind is "none" | Reported: A, lines 505-510 and 597-604 |
| **Outside again after leaving, as a ghost, in a battleground, for certain in a fight** | Nobody has recorded it. Checks 1.1 and 5.4 of `mark-dungeons` |

- **Kinds** in the client's table [Map](https://wago.tools/db2/Map?build=1.60.1.71619): `party` are the dungeons, `raid` the raids, The Barrow Deeps and Hyjal Summit too, `pvp` Alterac Valley, Warsong Gulch, Arathi Basin and others. Deeprun Tram and Zephras Isle count as open world. There are no arenas, scenarios or delves. Never go by the size of the group: Krol'dok Stronghold is a "party" dungeon for 10 players (reported, `github.com/Omnyseus/OmnyForever`).
- **Two names:** the client has two for some dungeons, one in Map and one in [AreaTable](https://wago.tools/db2/AreaTable?build=1.60.1.71619): "Deadmines" and "The Deadmines", "Stormwind Stockade" and "The Stockade". In German 8 of 36 differ. So the text of `GetRealZoneText()` can differ from the name of the dungeon, and inside the Deadmines it could even say "Westfall" (concluded). That is why the instance is asked first.
- **Wings:** the Scarlet Monastery is one map with one area, so no name tells the wing. The same holds for Dire Maul, which has one name and the map number 429 (concluded).
- **An open zone with the name of a dungeon:** Blackrock Depths, Blackrock Spire and The Temple of Atal'Hakkar are also areas outside. So name and kind together tell two zones apart.
- **How old the answer can be:** the text of the zone was recorded as still the old one at the event, and as new within the next three seconds, with build 70862 (`github.com/zmarotrix/ForeverAPI`, `docs/checks.md`). At `PLAYER_ENTERING_WORLD` that was so in 11 of 19 loading screens, 16 of 20 ways by a spell and 3 of 18 on foot, at `ZONE_CHANGED_NEW_AREA` in 0 of 4, 3 of 36 and 7 of 51. The page does not speak of `GetInstanceInfo()`. After a hearthstone within Kalimdor that one answered at `PLAYER_ENTERING_WORLD`, and `ZONE_CHANGED_NEW_AREA` came 0.15 seconds later (recorded, build 70425, `github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/hearth.lua:186-490`). That does not show whether the name of a dungeon can be old too: check 5.1 of `split-sessions-at-dungeons`. So `ns.askZoneAgain` has the trackers ask again after 1 and 3 seconds.
- **Which zone lies around a dungeon** the client does not say: no map of a dungeon in UiMap, no encounter journal, no parent of its area.

## Settings of the game

Read in the source and the client dump of build 71619. "Measured" is from `github.com/Spotnick2/NodeRadar`, `docs/FOREVER-PROBE.md:774-860`, build 70450. Only `NearBeam.lua` writes settings.

| Name | Facts | Source |
|---|---|---|
| `C_CVar.GetCVar(name)`, `GetCVarBool(name)`, `GetCVarDefault(name)` | A text, true or false, and the default as a text. Each can be nil. A number can be written as "10.000000", so compare with `tonumber` | `Docs/CVarDocumentation.lua:20, 51, 66` |
| `C_CVar.SetCVar(name, value)` | Returns true, and nothing if the game refuses. It refuses protected ones in a fight. Read the value again to know | same file, `:131`, and "FailureMode" at its end |
| `InputUtil.IsGamepadUIEnabled()` | With the interface for gamepads the game puts values of its own over the settings of the Interact Key, for the time being | `Blizzard_SharedXML/Mainline/InputUtil.lua:11`; `Blizzard_Gamepad/Core.lua:15-31` |

| Setting | Default | Protected in a fight | What it does |
|---|---|---|---|
| `SoftTargetInteract` | 1 | yes | 3 is the option "Enable Interact Key", 1 only with a gamepad |
| `SoftTargetIconGameObject` | 0 | no | Whether objects of the game count too |
| `SoftTargetInteractRange` | 10 | yes | Yards. For objects never more than about 15 (measured) |
| `SoftTargetInteractArc` | 0 | no | 0 only straight ahead, 1 in front, 2 to all sides |
| `SoftTargetIconInteract` | 1 | no | Whether the game draws its icon over what the Interact Key would use. We neither change nor read it: our sign covers the icon |

- All five are saved for the whole account, not for one character (client dump, `CVars.lua:1456-1462`).
- **After a login the game can still write its own values over them,** a moment later (measured). So wait 5 seconds before you read or write one.
- **`CVAR_UPDATE` comes inside `SetCVar`,** because it is marked `SynchronousEvent`, and once more much later: after a logout even in the next login, before `PLAYER_LOGIN` (measured). So go by the value that is there now, never by the one that comes with the event.
- Measured: they can be written at `PLAYER_LOGOUT`. Not measured: whether the game keeps what was written if it crashes.

## Nodes and nameplates

"Node" is a herb or an ore vein. Read in the source of build 71619. The rest is from `research.md` of `mark-gathering-nodes`, which marks what was measured by others and what is only reported. **What has the date 2026-12-29 was read or seen in the game with this addon.**

| Name | Facts | Source |
|---|---|---|
| `SetUnitCursorTexture(texture, unit, style, includeLowPriority, preferGamepadIcon)` | Puts the picture of the cursor over that unit into the texture. The game uses it for its own icon on a plate. **It shows the picture and does not tell which one it is.** Read on 2026-12-29 in front of a Copper Vein: it returns true, and `GetTextureFileID()` and `GetAtlas()` of the texture are nil. So we don't use it | `Docs/UnitDocumentation.lua:595`; `Blizzard_NamePlates/Blizzard_NamePlates.lua:202` |
| `UnitIsGameObject(unit)` | True for an object (measured). Inferred: false for a creature, so also for a corpse with herbs or ore | `Docs/UnitDocumentation.lua:1993` |
| `UnitName(unit)`, `UnitGUID(unit)` | Of an object: its name in the language of the game, and its number in the sixth place. Read on 2026-12-29 at a Copper Vein, both plain: `GameObject-0-58908-1-914901-1731-F66730EEB4`. By the docs both can be hidden, the second also nil: `type` first, then `issecretvalue` | same file, `:2489, 1241` |
| `C_NamePlate.GetNamePlateForUnit(unit)` | The frame of the plate, or nil. **Its lower edge is not the ground:** about 10 to 15 units above a Copper Vein, on a screen 768 high (screenshot of 2026-12-29). Others had measured it as the ground | `Docs/NamePlateDocumentation.lua:11` |
| `C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)`, `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED` with `unitTarget, isBehindCamera` | Whether what the plate belongs to is behind the camera. The game's own plates hear the event with `RegisterUnitEvent`. Whether it tells of herbs and veins nobody has seen | `Docs/NamePlateManagerDocumentation.lua:30, 128`; used in `Blizzard_NamePlates/Blizzard_NamePlateUnitFrame.lua:118, 145` |
| `UnitIsDeadOrGhost("player")`, `UnitOnTaxi("player")` | | `Docs/UnitDocumentation.lua:1931, 2570` |
| `GetProfessions()`, `GetProfessionInfo(profession)` | The first returns up to five values, any of which can be nil. The seventh value of the second is the number of the skill: 182 Herbalism, 186 Mining, 356 Fishing. Seen to work on 2026-12-29. The table SkillLine of this client has 2944, 2946 and 2943 below them, so we take these too | client dump, `GlobalAPI.lua:5757, 5756`; used in `Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:21, 55` |
| `C_SkillInfo.GetSkillLineInfoByID(id)` | The skill of the character: a table with `name`, `rank`, `modifier` (the bonus) and `maxRank`, or nil without it. 182 is Herbalism, 186 Mining. Measured by others on build 70450: plain values, and new at once with `SKILL_LINES_CHANGED`. Not seen in the game by us | `Docs/SkillInfoDocumentation.lua:74, 113`; used in `Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua:730` |
| `UI_ERROR_MESSAGE` with `errorType, message` | What the game writes in red in the upper middle. For a herb or vein that is too hard "Requires Herbalism 50", the client's text `ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI`, "Requires %s %d", which other languages can turn around. Measured by others with the type 291: a running number, so go by the words. It does not say which object was refused. It is a `UniqueEvent`, so it comes later than the refusal | `Docs/SystemDocumentation.lua:229`; words from the client dump, `GlobalStrings/enUS.lua:9242` |

- **Whether an object is a herb or a vein no function tells.** Its number does, by the list in `Gathering.lua`, which has all of build 1.60.1. For a node that a later version adds there is what was gathered before.
- **An object has a nameplate only while the Interact Key would use it,** so there is one at a time, up to about 15 yards away, and only with the settings above (measured). That a herb or vein has one was seen on 2026-12-29.
- **Never measure a plate, a frame that hangs on one or any part of that.** Asking for an edge raises an error (reported). Measure a text on another one that hangs on nothing of the game.
- **Never write a field of a plate, hook it or give it a script.** `SetParent` and `SetPoint` on a frame of ours write nothing to it.
- **Levels:** the frame with name and health keeps to the level of its plate, and the icon is one above it (`Blizzard_NamePlates.xml:93, 261`). A child of the plate would be on the level of the icon. `frame:SetUsingParentLevel(true)` keeps ours on that of the plate, as the game does with its parts (`Docs/SimpleFrameAPIDocumentation.lua:1518`). **Even so our column covered the icon** while both were on the layer `ARTWORK` (screenshot of 2026-12-29). Why is not known. So go by layers: `BORDER` for what should lie below the icon, `OVERLAY` for what should lie above it.
- **Scale and brightness of a plate change,** and a new one is faint at first (measured). `frame:SetIgnoreParentScale(true)` and `SetIgnoreParentAlpha(true)` keep them away from ours (same file, `:1374, 1364`). Then set the scale to `UIParent:GetEffectiveScale()`. Seen to work on 2026-12-29.

### What was gathered

Only `Nodes.lua` asks. Read in the source of build 71619 on 2026-12-28. W is the recording named under "Loot messages", here `profession.lua`. P is another one, `github.com/timemir/pagle-addon`, `probes/fishing-signals/results/2026-10-11-build70338-report.md`, and F is `github.com/jPee2k/wow-addon__one-key-fishing`, `docs/research/fishing-pools-research.md`. Only facts are taken from them. The line numbers of W are those of the file.

| Name | Facts | Source |
|---|---|---|
| `frame:RegisterUnitEvent(event, unit)` | Hears the event only for this unit. The game itself listens to the spells of the player like that | `Docs/SimpleFrameAPIDocumentation.lua:1064`; `Blizzard_ChatFrameBase/Shared/CastSequenceManager.lua:134-138` |
| `GetNumLootItems()`, `GetLootSlotLink(slot)` | The slots of the loot from 1 on, and the link of an item. Inferred: nil for coins | client dump, `GlobalAPI.lua:5674, 5575`. No docs |
| `GetLootSourceInfo(slot)` | What the loot is from, as the game's own name of it, and how many. More pairs may follow. Recorded for a vein: the object (W 89), and seen so on 2026-12-29. For a catch: the bobber, object 35591, also in a pool (P, F) | same file, `:5577`. No docs |
| `IsFishingLoot()` | True for a catch, from a pool or not (P) | same file, `:6071`. No docs; used in `Blizzard_UIPanels_Game/Mainline/LootFrame.lua:138` |
| `UnitPosition("player")` | x, y, height and the number of the continent, in yards. x grows to the north and y to the west. -6846.10, -4874.30, 0, 1 in Tanaris (F). Nothing in an instance (wiki). On a flight or a ship nobody has recorded it | `Docs/UnitDocumentation.lua:2714` |
| `GetInventoryItemID("player", INVSLOT_MAINHAND)` | The number of the item, nil for none. The slot is 16 | client dump, `GlobalAPI.lua:5506`; `Blizzard_FrameXMLBase/Constants.lua:151` |
| `Enum.ItemWeaponSubclass.Fishingpole` | 20, of the class Weapon. All five poles that were looked up in the client's table [Item](https://wago.tools/db2/Item?build=1.60.1.71619) have it, and all are worn in both hands | client dump, `LuaEnum.lua:5267` |
| `C_TooltipInfo.GetWorldCursor()` | What the mouse points at in the world: a table with `type`, for an object 4, `Enum.TooltipDataType.Object`, and `lines` with `leftText`. May return nothing. For a pool there is one line with the name, and nothing else tells of it (F) | `Docs/TooltipInfoDocumentation.lua:1345`; used in `Blizzard_GameTooltip/Mainline/GameTooltip.lua:979`, whose comment says that lines can be hidden |

- **The spells of others are hidden, and so are those of the player if the game has flagged the spell** (`SecretWhenUnitSpellCastRestricted`, `Docs/SecretPredicatesDocumentation.lua:115`). So listen for the player only, and still ask `issecretvalue` about the number before it is used as a key, and about the name.
- **All events about one cast have the same `castGUID`** (W 28, 29, 53). **A cast that the game refuses because another one is in progress** has `UNIT_SPELLCAST_SENT` like every other, and right after it `UNIT_SPELLCAST_FAILED_QUIET` with the same name (W 2446-2447, and five more until 2652). So whoever goes by the last cast that was sent has to go back to the one before. Concluded: the same for a second click on a herb. Other casts that are refused have `UNIT_SPELLCAST_FAILED` or `UNIT_SPELLCAST_FAILED_QUIET` alone, with a name of their own and without `UNIT_SPELLCAST_SENT` before it (W 2527, `combat.lua:598`, `auradeath.lua:1463-1755` of the same recordings). The game's cast bar compares the names too (`Blizzard_UIPanels_Game/Shared/CastingBarFrame.lua:541`).
- **`LOOT_READY` comes twice:** in the frame in which the spell ends, and 0.27 seconds later with `LOOT_OPENED` (W 53, 55, 84, 92). The source was asked for only at the second one.
- A creature that is looted has its events at the same time as everything else, so one of them can come after the player has begun with a herb (concluded).

### Where the character looks, and what it tracks

Only `Nodes.lua` asks, for the radar. Read in the source of build 71619 on 2026-12-28. "Measured" is from `research.md` of `mark-gathering-nodes`.

| Name | Facts | Source |
|---|---|---|
| `GetPlayerFacing()` | Radians against the clock from north, 0 to 2 pi (measured), nil if the game does not tell. Where the character looks, not the camera | `Docs/PlayerScriptDocumentation.lua:828` |
| `C_Minimap.GetNumTrackingTypes()`, `C_Minimap.GetTrackingInfo(index)` | What the minimap can mark, from 1 on. The second returns a new table each time, or nil, with `name`, `active` and `spellID`, which can be nil. There are about 30 (measured), so never ask in each frame | `Docs/MinimapDocumentation.lua:61, 103, 308` |

- **The spells that track:** Find Herbs 2383 and 8387, Find Minerals 2580 and 8388, Find Fish 43308 (`Blizzard_Minimap/Mainline/Minimap.lua:34-41`). Their names are the same in the client's table [SpellName](https://wago.tools/db2/SpellName?build=1.60.1.71619).
- None of the three is marked as returning hidden values. Place and direction are asked with `type` and `issecretvalue` all the same (decision 23 of that change).

### The minimap

Only `RadarMap.lua` touches it. Read in the source of build 71619 on 2026-12-28, the whole of it searched for the map. MX and MM are `Blizzard_Minimap/Mainline/Minimap.xml` and `.lua`, MC is `Blizzard_Minimap/Camelot/Minimap.lua`. "Measured" is from `github.com/Spotnick2/NodeRadar`, `docs/FOREVER-PROBE.md`, builds 70450 to 70888.

| Name | Facts | Source |
|---|---|---|
| `Minimap` | 198 by 198, one point: `CENTER` on the `CENTER` of `MinimapCluster.MinimapContainer` (measured too). It takes clicks, motion and the wheel | MX:56-62, 280 |
| `region:GetNumPoints()`, `GetPoint(index)`, `GetWidth()`, `GetSize()` | The last three are hidden together if the anchor is. `GetPoint` may return nothing | `Docs/SimpleScriptRegionResizingAPIDocumentation.lua:52, 65`, `Docs/SimpleScriptRegionAPIDocumentation.lua:323, 276` |
| `region:SetPoint(point, relativeTo, relativePoint, x, y)` | The same point once more takes the place of the one before (wiki, its example). So a map with one point moves without `ClearAllPoints`, and is never without a place | same file, `:135` |
| `region:IsProtected()` | Also true while a protected frame is a child of it or hangs on it, recursively, and not any more once that is gone (wiki). Measured: false for the map and its container, true for the cluster | `Docs/SimpleScriptRegionAPIDocumentation.lua:540` |
| `SetPoint`, `ClearAllPoints`, `SetSize`, `SetMouseClickEnabled`, `SetMouseMotionEnabled`, `EnableMouse`, `EnableMouseWheel` | On a protected frame in a fight they do nothing, without an error ("ReturnNothing"), and the game tells the player that an addon was blocked. Measured: the map can be moved in a fight as long as nothing protected is on it. So ask `IsProtected()` first | `Docs/SimpleScriptRegionResizingAPIDocumentation.lua:135, 22, 163`, `Docs/SimpleScriptRegionAPIDocumentation.lua:631, 642, 73, 95`, `Docs/UISharedDocumentation.lua:45` |
| `IsMouseClickEnabled()`, `IsMouseMotionEnabled()`, `IsMouseWheelEnabled()` | What a frame takes of the mouse | `Docs/SimpleScriptRegionAPIDocumentation.lua:454, 480, 527` |
| `Minimap:GetZoom()`, `SetZoom(zoom)`, `GetZoomLevels()` | 0 to 5. The map has a zoom of its own for inside and for outside, and changes by itself. `IsIndoors()` turns first, up to 0.1 seconds before `MINIMAP_UPDATE_ZOOM`. Setting what is there already sends no event (all measured) | `Docs/MinimapFrameAPIDocumentation.lua:24, 301, 37` |
| `Minimap:SetIconScale(scale)` | The size of the dots and of the player's arrow. Nothing tells the present one. 0.01 hides them, alpha 0 does not (measured) | same file, `:131` |
| `MinimapCluster:GetSettingValue(Enum.EditModeMinimapSetting.IconScale)` | That size as the player has it in Edit Mode, 50 to 200 percent, 0 before Edit Mode has its data. The function only reads | `Blizzard_EditMode/Shared/EditModeSystemTemplates.lua:483-502`, `EditModeSettingDisplayInfo.lua:155-166` |
| `C_Minimap.GetTrackingFilter(index)`, `SetTracking(index, on)` | The filter for the areas of quests has `filterID` `Enum.MinimapTrackingFilter.QuestPOIs`, 0x10000. It is on by default, and the game's menu always keeps it on | `Docs/MinimapDocumentation.lua:88, 234`, `Blizzard_Minimap/Camelot/MinimapConstants.lua:3-6`, client dump `CVars.lua:1056` |
| `C_Minimap.ShouldUseHybridMinimap()` | The game then lays another map over this one | `Docs/MinimapDocumentation.lua:245`, MM:236 |
| `C_Minimap.GetViewRadius()` | Yards from the middle of the map to its edge. At zoom 0 they are 233.3 outside and 150 inside, whatever the size of the map (measured, `github.com/Spotnick2/NodeRadar`) | `Docs/MinimapDocumentation.lua:127` |
| `EditModeManagerFrame:IsEditModeActive()` | nil until Edit Mode was open once. Already true at "EditMode.Enter" of `EventRegistry`, and false at "EditMode.Exit". It only reads | `Blizzard_EditMode/Shared/EditModeManager.lua:98-106, 116-126, 149` |
| `IsIndoors()` | | `Docs/PlayerScriptDocumentation.lua:1342` |
| `geterrorhandler()` | The function that gets the errors of all addons | client dump, `GlobalAPI.lua:6886` |

- **The game never puts the map anywhere again.** No Lua of it calls `SetPoint`, `SetSize`, `SetAlpha` or `EnableMouse` on it. Only the game's key "Toggle Minimap" hides and shows it (MM:154-167). After `/reload` it is a new one in its place.
- **What hangs on the map in the game:** its children and those of `MinimapBackdrop`, the coordinates `MinimapCluster.MinimapContainer.PlayerCoords` (MX:287-291), and the eye of the group finder, `QueueStatusButton`, but only where the game puts it (`Blizzard_QueueStatusFrame/Camelot/QueueStatusFrameOverrides.lua:13-36`).
- **Edit Mode** changes the size of the map by the scale of its container (MM:418), so the map keeps its 198 units. It writes size, dots and `rotateMinimap` anew at each login (`EditModeSystemTemplates.lua:215-224, 385-407, 1799-1838`), and at "EditMode.Enter" each listener runs on its own (`EditModeManager.lua:98-106`, `Blizzard_SharedXMLBase/CallbackRegistry.lua:184-214`).
- **`rotateMinimap` runs code of the game inside our call,** because `CVAR_UPDATE` comes inside `SetCVar`: it sets the size of the container and of `MinimapBackdrop`, and at last the frame level of `MinimapCluster.ZoneTextButton`, which is a protected call (MC:31-60, 95-99). So in a fight ask first whether one of the three is protected.
- **A filter runs code of the game too, one frame later or inside our call.** The tracking menu keeps a list of everything that can be tracked, filters too. At `MINIMAP_UPDATE_TRACKING`, and at `CVAR_UPDATE` for `minimapTrackedInfov4`, it writes that list anew and sets each entry once more, for two of them through `Settings.SetValue` (MM:881-918, 51-55, `Blizzard_FrameXMLUtil/Mainline/MinimapUtil.lua:44-51`). The first event is a `UniqueEvent`, so it comes later and in the game's own path. Should the second one come inside our call, what it writes is written again one frame later by the first. None of the calls in it is marked as protected.
- **Both events of the map are a `UniqueEvent`** (`Docs/MinimapDocumentation.lua:275, 281`): concluded, once and later, not inside the call.
- **What the game saves of it, and for whom:** `rotateMinimap` for the account, both zooms and which areas and things are shown for each character (client dump, `CVars.lua:1336, 1052, 1059, 1056`).
- **Pins of other addons** are children of the map, also while they are hidden. GatherMate2 takes them out of a list of its own and calls `EnableMouse(true)` each time it shows one, so their number says nothing. RestedXP has a button inside its pin. Others have counted up to 1,400 frames on one minimap. Read in those addons or reported, not seen in the game by us.
- **Another addon may do the same as ours.** FarmMode Forever puts the map at the same point of `UIParent`, with another size, and puts back what it has found, also zoom, `rotateMinimap` and the mouse of `Minimap.ZoomHitArea`. So the anchor alone does not tell whose the map is.

## Other addons

`TSM.lua` asks the addon TradeSkillMaster, TSM for short, with the folder name `TradeSkillMaster`, and `GatherMate.lua` the addon GatherMate2, with the folder name `GatherMate2`. Nobody else asks another addon.

| Name | Facts | Source |
|---|---|---|
| `C_AddOns.DoesAddOnExist(name)` | Whether the addon is installed | `Docs/AddOnsDocumentation.lua:32` |
| `C_AddOns.IsAddOnLoaded(name)` | Returns `loadedOrLoading, loaded`. Only the second value says that it runs | same file, `:322` |
| `C_AddOns.GetAddOnEnableState(name, character)` | Whether it is switched on in the game's list of addons, as `Enum.AddOnEnableState`. Blizzard passes `UnitGUID("player")`. Takes no hidden value from an addon | same file, `:98`; `Blizzard_AddOnList/AddonList.lua:16, 28` |
| `Enum.AddOnEnableState` | None 0, Some 1, All 2 | client dump, `LuaEnum.lua:287` |
| `UnitGUID("player")` | The game's own name for the character. Can be nil or hidden, so ask `type` and then `issecretvalue` before anything else touches it, see "Loot messages" | `Docs/UnitDocumentation.lua:1241` |

### Functions of TradeSkillMaster

Not the game's. Read in the addon, v4.15.15. Numbers without a file are lines of its `App/API.lua`, other paths begin at its folder. `TSM_API` is there once the files of TSM have loaded, which is after ours (`:30`), and it has prices only since `PLAYER_LOGIN` (`LibTSMService/Source/AuctionDB/AuctionDB.lua:135-158`).

| Name | Facts | Source |
|---|---|---|
| `TSM_API.ToItemString(link)` | The name that TSM gives to an item, such as `"i:2589"`, or nil if it cannot read the link. Raises an error for anything but a text | `:323` |
| `TSM_API.GetCustomPriceValue(priceString, itemString)` | Whole copper for one item, or nil and a text, never 0. Raises an error for what is no item name of TSM, nil too, and before TSM has loaded. **Confirmed in the game for a TSM item name** by the owner on 2026-12-27: 22 for `"i:2589"`, with `"DBMarket"` and with the price string of `TSM.lua` | `:279, 535-544`; `LibTSMTypes/Source/CustomString/Internal/Object.lua:168-170, 187-188` |

- **An error inside `GetCustomPriceValue` harms TSM itself:** it counts how deep its price strings are nested, and the count stays one too high. At 100 it gives no price any more, also not in its own windows, and writes a line into the chat. `pcall` does not help against that (`Object.lua:172-182` in the same folder, `LibTSMApp/Source/Price/CustomPrice.lua:212-217`). So `TSM.lua` stops after five errors.
- The market prices come only from the desktop app of TSM, and TSM reads them only at a login or `/reload`.

### Functions of GatherMate2

Not the game's. From `research.md` of `add-skill-to-beam`, read there in `master` of 2026-12-12. **Its license is not clear:** its `LICENSE.txt` names the GPL, its TOC says "ARR", all rights reserved, and its data pack names none. So nothing else of it is written down here or anywhere in this repo. Its table is the global `GatherMate2`. Never seen to run beside Baggregate.

| Name | Facts | Source |
|---|---|---|
| `GatherMate2:GetNodesForZone(map, kind, ignoresHidden)` | For a loop, `for code, number in ... do`: a place of this kind on the map, coded, and its own number for the herb, vein or school. `map` as in `C_Map`. The kinds that we ask for are "Herb Gathering", "Mining" and "Fishing". Without the third value it leaves out what the player has hidden there | `GatherMate2.lua:527` |
| `GatherMate2:DecodeLoc(code)` | How far right and how far down on the map, each from 0 to 1 | same file, `:686` |
| `GatherMate2:GetIDForNode(kind, name)` | Its number for a name in the language of the client, nil for one that it does not know. Versions of a herb have the same number | same file, `:543` |

The game's functions that it takes to turn such a place into yards:

| Name | Facts | Source |
|---|---|---|
| `C_Map.GetBestMapForUnit("player")` | The number of the map on which the character is, nil for none | `Docs/MapDocumentation.lua:49` |
| `C_Map.GetWorldPosFromMapPos(map, position)` | The number of the continent and the place in the world, a table with `x` to the north and `y` to the west, as `UnitPosition` has them. Nothing for some maps. **Reported: the corner at 1, 1 is wrong on some.** So we ask for 0, 0 and for 0.5, 0.5. Not seen in the game by us | same file, `:506` |
| `CreateVector2D(x, y)` | A place on a map for the function above | `Blizzard_SharedXML/Vector2D.lua:55` |

## Color, text and money

| Name | Facts | Source |
|---|---|---|
| `ColorManager.GetColorDataForItemQuality(quality)` | Table with `r`, `g`, `b`, `hex`, `color`, or nil. Includes the player's own colors | `Blizzard_Colors/Mainline/ColorManager.lua:52` |
| `ColorManager.GetColorDataForBagItemQuality(quality)` | The color that the game gives the border of an item in the bags, with `r`, `g`, `b`, or nil for no border. Gray for Common, nil for Poor, except where the player has chosen a color of their own. For the slots in the preview on the options page | same file, `:92, 105`; `Blizzard_Colors/Mainline/ColorConstants.lua:21-30` |
| `ColorManager.GetAtlasDataForNewItemQuality(quality)` | Name of the atlas for the glow on new items, or nil. White for Poor and Common, then green, blue, purple and orange up to Legendary. For nil the game takes `bags-glow-white`. Leaves out the player's own colors | same file, `:154-157`; `Blizzard_Colors/Mainline/ColorConstants.lua:52-61`; used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1888-1893` |
| `ColorManager.OnColorDataUpdated` | `EventRegistry` callback, no arguments | same file, `:16` |
| `TextSizeManager.OnTextScaleUpdated` | `EventRegistry` callback with the new scale. Only `UI.lua` listens to it, see `Baggregate.TextSize` in the skill. Never trigger it: other addons listen too | `Blizzard_AccessibilityTemplates/TextSizeManager.lua:140` |
| `EventRegistry:RegisterCallback(event, func, owner)`, `UnregisterCallback(event, owner)`, `TriggerEvent(event, ...)` | `func` is called as `func(owner, ...)`. `EventRegistry` allows names it does not know, so events of our own work too. Give ours a name that starts with `Baggregate.` | `Blizzard_SharedXMLBase/CallbackRegistry.lua:112, 225, 184`; the names in `GlobalCallbackRegistry.lua:5` in the same folder |
| `CVarCallbackRegistry:RegisterCallback("colorblindMode", func, owner)`, `UnregisterCallback("colorblindMode", owner)` | The same calls for a console variable, because it is made from the same mixin (`CvarUtil.lua:114`). Runs after the value that `GetMoneyString` reads has changed | `Blizzard_SharedXMLBase/CvarUtil.lua:132-143`, read in `Blizzard_SharedXML/FormattingUtil.lua:78` |
| `TextSizeManager:GetScale()` | The game's Text Scale as a factor, 1 for the normal one and never below 0.8. `ns.scale` takes it while the player has chosen no size of ours. `GetScaledValue` and `GetScaledValueWeighted` know only the game's size, so do not use them | `Blizzard_AccessibilityTemplates/TextSizeManager.lua:72, 8, 125, 129` |
| `GetFontInfo(name)` | Table with `height` and `fontObject`, among others, or nil. Read it before anything changes the height. The game itself scales only fonts whose `canBeUserScaled` is true | `Docs/FontDocumentation.lua:26, 69`; used in `Blizzard_AccessibilityTemplates/TextSizeManager.lua:25-28` |
| `font:SetFontHeight(height)` | On a font object it changes every text in that font at once. Only on fonts of our own | `Docs/SimpleFontAPIDocumentation.lua:213`; used in `Blizzard_AccessibilityTemplates/TextSizeManager.lua:56` |
| `<Font name inherits virtual>` in an `.xml` file | A font of our own that takes letters, color and shadow from one of the game. Without `canBeUserScaled` the game leaves its height alone | `Blizzard_Fonts_Shared/Shared/FontStyles.xml:444-461` |
| `<Frame name virtual>` in an `.xml` file | A template of our own, for the rows of a list: the empty `BaggregateLootRowTemplate`. The client can tell its type, width and height | `Docs/XMLUtilDocumentation.lua:10-25, 43-55`; used like this in `Blizzard_EventTrace/Blizzard_EventTrace.xml:138` and `.lua:448` |
| `GetMoneyString(money, separateThousands)` | Text with coin icons, or letters in colorblind mode. It gets silver and copper by subtraction and writes them with `%d`. Beyond 2^53 a number has no exact copper left, and at infinity they are no numbers at all, so there it may raise an error (concluded, not tried). `PriceRow.lua` never asks for more than 2^53. Behind each number stands its coin, as a picture in the text that begins with `|T`, such as `UI-GoldIcon:%d:%d:2:0`. **Such a sum is drawn wider and further right than the client tells its width:** with letters of 15 and three coins it ended 8 beyond its told right end and began 4 right of its told left end. Measured on 2026-12-27 in two screenshots of v0.0.13-alpha, at this one size and with three coins. So it is 1.4 wider for each coin, and its middle is 2 further right. The cause is most likely the `2` in that text. `ns.getCoinRoom` in `RowLayout.lua` takes both to grow with the number of coins and with the letters. The price row goes by it, and our other windows with `ns.measureSums` and `ns.hangSum` in `UI.lua` | `Blizzard_SharedXML/FormattingUtil.lua:72-117`; client dump, `GlobalStrings/enUS.lua:10330, 19325, 5245` |
| `COPPER_PER_SILVER`, `COPPER_PER_GOLD` | 100 and 10000 | same file, `:54, 56` |
| `CreateAtlasMarkup(atlas, width, height, offsetX, offsetY)` | Text that shows an atlas inside a line. The last two shift it and can be left out | `Blizzard_SharedXMLBase/TextureUtil.lua:289`; used like this in `Blizzard_FrameXMLUtil/Mainline/QuestUtils.lua:505` |
| `CreateTextureMarkup(file, fileWidth, fileHeight, width, height, left, right, top, bottom)` | The same for a file, with the part of it to show. Neither can mirror a picture for certain | same file, `:263` |
| `color:WrapTextInColorCode(text)` | The text in that color, for a part of a line. Of `NORMAL_FONT_COLOR` and `HIGHLIGHT_FONT_COLOR` | `Blizzard_SharedXMLBase/Color.lua:68` |
| `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, func)` | The game's way for addons to add lines to a tooltip. Calls `func(tooltip)` for every tooltip of an item, also of a link, and anew several times a second while the player points at one. It keeps the calls of addons apart from its own. `Enum.TooltipDataType.Item` is 0 | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:199, 181-193`; client dump, `LuaEnum.lua:7780` |
| `tooltip:GetProcessingTooltipInfo()` | Inside such a call: a table with `getterName`, `"GetBagItem"` for a slot of a bag, and `getterArgs`, there bag and slot | same file, `:397, 499-502, 543` |
| `GameTooltip_AddMoneyLine(tooltip, copper)` | Adds a white money line | `Blizzard_GameTooltip/Mainline/GameTooltip.lua:320` |
| `GameTooltip:SetHyperlink(item)` | Fills the tooltip with the item, from the same part of a link as `C_Item.GetItemInfo`. The game's own links hand over that part too | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:590`, `Docs/TooltipInfoDocumentation.lua:337`; used in `Blizzard_UIPanels_Game/Mainline/ItemRef.lua:25, 392-394` |
| `GameTooltip:SetOwner(frame, anchor)`, `IsOwned(frame)` | We use the anchors `ANCHOR_LEFT`, `ANCHOR_RIGHT` and `ANCHOR_BOTTOMRIGHT`, and `ANCHOR_NONE` before a `SetPoint` of our own. `SettingsTooltip` also gets `ANCHOR_BOTTOM`, for Defaults on the options page. After the anchor two more values can shift the tooltip. The whole interface shares this tooltip, so hide it only if `IsOwned` is true for a frame of ours | client dump, `WidgetAPI.lua:1213, 1204`; used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:2068`, `Blizzard_UIPanels_Game/Mainline/LootFrame.lua:465`, `Blizzard_UIPanels_Game/Camelot/CharacterFrame.lua:350`, the third anchor in `Blizzard_LFGUtil/Shared/LFGInvitePopup.xml:59`, the fourth in `Blizzard_GameTooltip/Mainline/GameTooltip.lua:186`, the last in `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1267` |
| `GameTooltip:ClearAllPoints()`, and a second `SetPoint` while it is shown | Hangs it in another place. We do it in the same run of the code as `Show()`, before anything is drawn | `Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua:2217-2226` |
| `GameTooltip:GetWidth()`, `GetHeight()` right after `Show()` | How large it is with its lines. The client keeps 25 free above it. That the height already counts the lines that the client breaks is concluded, not tried in the game: check 5.6 of `name-auction-prices`. **Both can be hidden values,** as can its edges and its place: see "Hidden sizes and places" | `Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua:53-85`, `Blizzard_GameTooltip/Mainline/GameTooltip.lua:764-772`; the 25 in `Blizzard_SharedXML/SharedTooltipTemplates.lua:14` |
| `frame.UpdateTooltip` | A field for a frame of ours. While the frame owns the tooltip, the game calls it as `frame:UpdateTooltip()` every 0.2 seconds | `Blizzard_GameTooltip/Mainline/GameTooltip.lua:441-464`, `Blizzard_SharedXML/SharedConstants.lua:145` |
| `GameTooltip_SetTitle(tooltip, text, color)`, `GameTooltip_AddNormalLine(tooltip, text)`, `GameTooltip_AddInstructionLine(tooltip, text)` | The first empties the tooltip and writes a line in `color`, without one in `HIGHLIGHT_FONT_COLOR`. The second adds one in `NORMAL_FONT_COLOR`, the third one in `GREEN_FONT_COLOR`, for what a click does | `Blizzard_SharedXML/SharedTooltipTemplates.lua:128, 142, 154` |
| `GameTooltip_AddHighlightLine(tooltip, text, wrap)`, `GameTooltip_AddBlankLineToTooltip(tooltip)`, `GameTooltip_AddColoredDoubleLine(tooltip, leftText, rightText, leftColor, rightColor)` | A white line, a gap, and a line with a second text at its right end. With `wrap` false the client never breaks the white line, left out it may. The first line of a tooltip has the large font on both sides | `Blizzard_SharedXML/SharedTooltipTemplates.lua:150, 124, 180`, `wrap` in `:166-172`; the font in `SharedTooltipTemplates.xml:12-13` in the same folder |
| `NORMAL_FONT_COLOR`, `HIGHLIGHT_FONT_COLOR`, `GRAY_FONT_COLOR` | Tables with `r`, `g`, `b`: the gold and white of the game's texts, and the gray of a setting that cannot be used. The values come from the client. `GameFontNormal` has the first by itself | created by `Blizzard_SharedXMLBase/Color.lua:80`, used in `Blizzard_Menu/MenuTemplates.lua:224, 493`, the third in `Blizzard_Settings_Shared/Blizzard_SettingControls.lua:310`; the font in `Blizzard_Fonts_Shared/Shared/FontStyles.xml:50-52` |
| `ITEM_QUALITY0_DESC` to `ITEM_QUALITY8_DESC`, `TOTAL`, `SELL_PRICE`, `RETRIEVING_ITEM_INFO` | Translated by the client | client dump, `GlobalStrings/enUS.lua:13002, 23211, 19083, 18751` |
| `START`, `RESET`, `ITEMS`, `QUEUED_STATUS_SUSPENDED`, `HOURS_MINUTES_SECONDS` | Translated too. The fourth is "Paused", the last `%.2d:%.2d:%.2d`, to be filled with three numbers | same file, `:22262, 18682, 12661, 17929, 11207` |
| `AUCTION_CATEGORY_WEAPONS`, `ARMOR`, `BAG_FILTER_CONSUMABLES`, `BAG_FILTER_REAGENTS`, `AUCTION_CATEGORY_RECIPES`, `BAG_FILTER_QUEST_ITEMS`, `HUD_EDIT_MODE_BAGS_LABEL` | "Weapons", "Armor", "Consumables", "Reagents", "Recipes", "Quest Items", "Bags", for the list of the signs and the names in the price row | same file, `:1167, 1006, 1482, 1490, 1165, 1489, 11991` |
| `ITEM_SOULBOUND`, `ITEM_BIND_ON_EQUIP` | "Soulbound" and "Binds when equipped", for the two marks at the end of that list, and for their signs in the price row and on its page. The client has no text for "BoE" | same file, `:13046, 12673` |
| `ITEM_UNSELLABLE`, `SEARCH_LOADING_TEXT` | "No sell price" and "Loading...", in place of a sum in the price row and in the list of loot, there the second also in place of a name | same file, `:13064, 19034` |
| `BATTLE_PET_SOURCE_3` | "Vendor", in front of the first of two prices in the price row, and above the first of two columns in the list of loot | same file, `:1707` |
| `HISTORY`, `INCOMPLETE`, `UNKNOWN`, `DELETE`, `CANCEL` | Translated too | same file, `:11144, 12454, 24148, 5776, 3388` |
| `UNIT_LEVEL_TEMPLATE`, `MEETINGSTONE_LEVEL` | "Level %d" and "Level %d-%d", to be filled with one level and with two. The second is "Stufe %1$d-%2$d" in German, which the client's `format` takes and LuaJIT does not. No window of the game uses it, so check 5.3 of `keep-xp-history` looks whether it is there | same file, `:23950, 14261` |
| `MAP_LEGEND_DUNGEON`, `MAP_LEGEND_RAID`, `BATTLEGROUND`, `PARENS_TEMPLATE` | "Dungeon", "Raid", "Battleground", and "(%s)", to be filled with a text. Read in ten languages, each has all four. In Chinese the brackets are the wide ones | same file, `:14175, 14196, 1570, 16002` |
| `COVENANT_MISSIONS_XP_TO_LEVEL`, `TUTORIAL_TITLE26`, `QUICKBUTTON_NAME_KILLS`, `QUESTS_LABEL`, `OTHER`, `GUILD_RECRUITMENT_MAXLEVEL` | "To next level", "Rested", "Kills", "Quests", "Other", "Max Level". Not `KILLS`, which means victories in German | same file, `:5344, 23769, 17942, 17740, 15911, 10775` |
| `HERO_TALENTS_COLLAPSE`, `HERO_TALENTS_EXPAND` | "Minimize" and "Maximize". German says "Ausblenden" and "Einblenden", which means hide and show | same file, `:11121, 11122`; used in `Blizzard_PlayerSpells/ClassTalents/Blizzard_HeroTalentsContainer.lua:723` |
| `ACCESSIBILITY_FONT_SIZE_SMALL_LABEL`, `ACCESSIBILITY_FONT_SIZE_MEDIUM_LABEL`, `ACCESSIBILITY_FONT_SIZE_LARGE_LABEL`, `ACCESSIBILITY_FONT_SIZE_EXTRA_LARGE_LABEL`, `ACCESSIBILITY_FONT_SIZE_HUGE_LABEL`, `ACCESSIBILITY_FONT_SIZE_GIGANTIC_LABEL` | The game's words for its six text sizes, "Small" to "Gigantic" | same file, `:103, 102, 101, 97, 99, 98`; the sizes in `Blizzard_SettingsDefinitions_Shared/Mainline/Text.lua:74-79` |
| `ACCESSIBILITY_FONT_SIZE_LABEL`, `ACCESSIBILITY_LABEL`, `HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE` | "Text Scale", the page "Accessibility" it is on, and "Text Size" | same file, `:100, 108, 12194` |
| `HUD_EDIT_MODE_SETTING_MINIMAP_SIZE`, `PERCENTAGE_STRING` | "Size", and `%d%%`, to be filled with a number, for the size of the price row | same file, `:12245, 16057` |
| `OFF`, `OPTIONS`, `PREVIEW`, `RESET_POSITION`, `SETTINGS_DEFAULTS`, `ERR_NOT_IN_COMBAT` | "Off", "Options", "Preview", "Reset Position", "Defaults", "You can't do that while in combat" | same file, `:15172, 15215, 16917, 18694, 19114, 8654` |
| `LESS_THAN_ONE_MINUTE`, `MINUTES_ABBR`, `HOURS_ABBR`, `TIME_UNIT_DELIMITER` | "< 1 minute", "40 Min", "2 Hr", and what stands between two units. The second and the third are to be filled with a number and hold grammar codes. Whether the client measures them with the codes resolved is not known | same file, `:13441, 14335, 11206, 22908` |
| `FormatShortDate(day, month, year)` | The client's short date, "12/21/26" in the US client. It writes the year as it gets it, so pass `year % 100` | `Blizzard_SharedXML/TimeUtil.lua:485`; client dump, `GlobalStrings/enUS.lua:19215` |

## Frames and timing

| Name | Facts | Source |
|---|---|---|
| `CreateFrame(frameType, name, parent, template)` | Never with a parent inside an open bag window: the game's controller navigation hooks it, see "Window" in the skill | client dump, `GlobalAPI.lua:5156`; used in `Blizzard_Menu/Menu.lua:1793`; the hook in `Blizzard_GamepadSmartNavigation/SmartNavigation.lua:260` |
| `UIParent` | The parent of our windows | client dump, `Frames.lua:365` |
| `frame:RegisterEvent(event)`, `UnregisterEvent(event)`, `UnregisterAllEvents()` | | `Docs/SimpleFrameAPIDocumentation.lua:1019, 1598, 1588` |
| `frame:SetScript(script, handler)`, `HookScript(script, handler)` | We use `OnEvent`, `OnShow`, `OnHide`, `OnEnter`, `OnLeave`, `OnClick`, `OnDragStart`, `OnDragStop`, `OnMouseDown` and `OnMouseUp`. The last two get the mouse button as the second value, such as `"LeftButton"`. `HookScript` keeps the handler that is there and runs ours after it. Only on our own frames | `Docs/SimpleScriptRegionAPIDocumentation.lua:712, 365`; `Blizzard_SharedXML/UI.xsd:402-417`; the mouse button in `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:354` |
| `frame:GetScript(script)` | Returns the handler that is set. A row that keeps the mouse from its window hands a drag on to that of the window | `Docs/SimpleScriptRegionAPIDocumentation.lua:257` |
| `EnableMouse(enable)`, `EnableMouseMotion(enable)` | The second is for pointing only, without clicks | `Docs/SimpleScriptRegionAPIDocumentation.lua:73, 84` |
| `IsMouseOver()`, `IsMouseMotionFocus()` | Inferred: the first checks only the position, so it is true below another window too, the second is not | same file, `:507, 493`; the second used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1290` |
| `TimeUtil.BetterDate(format, seconds)` | `date(format, seconds)`, but with the client's words `TIMEMANAGER_AM` and `TIMEMANAGER_PM` in place of `%p` | `Blizzard_SharedXML/TimeUtil.lua:46` |
| `TIMESTAMP_FORMAT_HHMMSS_24HR`, `TIMESTAMP_FORMAT_HHMMSS_AMPM` | `"%H:%M:%S "` and `"%I:%M:%S %p "`, each with a blank at its end | client dump, `GlobalStrings/enUS.lua:22882, 22883` |
| `GetCVarBool("timeMgrUseMilitaryTime")` | Whether the player has set the clock of the game to 24 hours. At first it has 12. `CVarCallbackRegistry` tells of a change under the same name, see `colorblindMode` | `Docs/CVarDocumentation.lua:51`, `Blizzard_FrameXMLUtil/GameTimeUtil.lua:9-10`; client dump, `CVars.lua:1622` |
| `C_Timer.After(seconds, callback)` | 0 means the next frame | `Docs/UITimerDocumentation.lua:11` |
| `C_Timer.NewTicker(seconds, callback)` | Runs until `Cancel()` is called on the ticker it returns | same file, `:22`; `Blizzard_Menu/Compositor.lua:350` |
| `GetTime()` | Seconds with fractions, for measuring how long something took. May start anew between two logins. Inferred, not confirmed: it stands still during a frame. `ns.getBagItemInfo` relies on it only to ask less. Not `GetServerTime()`: that one is reported to go back when the computer's clock is set back, and a counted time would shrink (`github.com/Stanzilla/WoWUIBugs/issues/533`, not tried on this client) | `Docs/SystemTimeDocumentation.lua:57`; used for a clock in `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:354-360` |
| `GetServerTime()`, `date("*t", seconds)` | The first says when something happened, the second turns it into a table with `day`, `month` and `year`. Inferred: seconds since 1970 and the player's local day, as in plain Lua | `Docs/SystemTimeDocumentation.lua:30`; client dump, `GlobalAPI.lua:6944`; both used on the same times in `Blizzard_EncounterJournal/Mainline/Blizzard_MonthlyActivities.lua:50-51, 180` |
| `GetInstanceInfo()` | Name and kind of the dungeon, raid or battleground the character is in, see "Where the character is" | `Docs/InstanceDocumentation.lua:103` |
| `GetRealZoneText()` | The zone in the language of the game. May be empty, which Blizzard's own code expects too. Only for open zones, see "Where the character is" | `Docs/ZoneScriptDocumentation.lua:28`; `Blizzard_PVPMatch/Camelot/PVPMatchScoreboard.lua:54-57` |
| `UnitName("player")` | We save the first value. What the two values hold is not settled, see check 5.3 of `keep-xp-history`: a character has a main and a secondary name, and only both together are unique. The docs call the second value the server. One function of the game takes it for the secondary name, another one expects both names in the first value, with a space between them. By the docs the game hides only names of units that are neither player-controlled nor in the group | `Docs/UnitDocumentation.lua:2489, 2502`; client dump, `GlobalStrings/enUS.lua:3701`; `Blizzard_FrameXMLUtil/NameUtil.lua:5, 44-54`; `Docs/SecretPredicatesDocumentation.lua:130-137` |
| `PlaySound(sound)`, `SOUNDKIT` | We use `IG_MAINMENU_OPTION_CHECKBOX_ON`, `IG_MAINMENU_OPTION_CHECKBOX_OFF`, `IG_MAINMENU_QUIT` and `U_CHAT_SCROLL_BUTTON`, the sound of a scroll bar | `Docs/SoundDocumentation.lua:52`; `Blizzard_SharedXML/Mainline/SoundKitConstants.lua:48, 49, 46, 68` |
| `UISpecialFrames` | List of global frame names that Escape hides | `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:21` |
| `frame:SetClampedToScreen(clamped)`, `SetMovable(movable)`, `RegisterForDrag(button)`, `StartMoving()`, `StopMovingOrSizing()` | The last two belong in `OnDragStart` and `OnDragStop`. A button can take drags and clicks both, and a child of a window can move that. By a comment of Blizzard's, a frame that gets hidden in the middle of a drag loses it. Not confirmed: whether it still gets `OnDragStop`, and whether a click comes after a drag that ends on the same frame | `Docs/SimpleFrameAPIDocumentation.lua:1207, 1405, 1054, 1548, 1571`; both in one frame in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1652-1653, 1683, 1830`; the child in `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1559-1605`; the comment in `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:1097-1099` |
| `frame:SetClampRectInsets(left, right, top, bottom)` | What of the frame `SetClampedToScreen` holds on the screen, from its own edges. Positive numbers go right and up, so `(-2, 2, 2, -2)` holds 2 more on all sides. Concluded from the other offsets of a frame: the numbers count in units of its own scale. `IsProtectedFunction`, as `SetClampedToScreen` is: in a fight the game refuses both for a protected frame | `Docs/SimpleFrameAPIDocumentation.lua:1193`; signs in `Blizzard_PTRFeedback/Blizzard_PTRFeedback.lua:694` |
| `frame:SetDontSavePosition(dontSave)` | Inferred from the name: keeps the client from storing where the player has dragged the frame. Blizzard sets it on frames such as the window of Edit Mode | same file, `:1228`; as an attribute in `Blizzard_EditMode/Shared/EditModeManager.xml:4` |
| `titleBar:SetOnDragStartCallback(func)`, `SetOnDragStopCallback(func)`, field `showCursorOnHover` | Of `PanelDragBarTemplate`, a button that drags its parent. If the two functions return nothing, it leaves the moving to them. The field is false unless set, and true also shows the move cursor without a drag. The template has its own `OnEnter`, `OnLeave`, `OnDragStart` and `OnDragStop`, so use `HookScript` | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1538-1634`, `SharedUIPanelTemplates.xml:1628-1640` in the same folder |
| `SetCursor(name)` | `"UI_MOVE_CURSOR"` is the cursor for moving, nil the normal one. `PanelDragBarTemplate` sets it anew at `OnEnter` and `OnLeave` and at both ends of a drag | `Docs/GameCursorDocumentation.lua:106`; `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1630, 1689` |
| `EditModeUtil:GetRightActionBarWidth()` | How far the action bars at the right edge of the screen reach into it, 0 without them. Counts only a visible bar at its default position. The game lays out its bags from there | `Blizzard_EditMode/Shared/EditModeUtil.lua:65, 39-62`; used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1325` |
| `frame:IsUserPlaced()`, `SetUserPlaced(userPlaced)`, `Raise()` | The first tells whether the player has dragged the frame. Inferred: `StartMoving` sets it. The second sets it by hand. Nothing says whether new anchors take it away, so `UI.lua` sets it again after them. `SetUserPlaced(false)` is for Reset Position: the game uses it for windows of its own that should not come back where they were dragged. The third lays the frame over the others of its strata | `Docs/SimpleFrameAPIDocumentation.lua:943, 1508, 1000`; the first two used in `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:615, 661, 609`, with false in the same file, `:620`, and in `Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:1397` |
| `region:SetRoundLayoutToNearestPixel(enabled)` | Also on a texture, which the client does with thin ones | `Docs/SimpleScriptRegionAPIDocumentation.lua:701`; on textures in `Blizzard_SharedXML/MarchingAnts.xml:41-47` |
| `fontString:GetStringHeight()`, `GetStringWidth()` | | `Docs/SimpleFontStringAPIDocumentation.lua:325` |
| `fontString:GetUnboundedStringWidth()`, `GetUnboundedStringWidthForText(text)` | The second measures a text without setting it | same file, `:398, 412` |
| `fontString:SetFontObject(font)`, `SetFontHeight(height)`, `SetTextColor(r, g, b)`, `GetText()`, `SetText(text)`, `SetTextToFit(text)` | The font can be given by name. The last one also sets the width | same file, `:529, 519, 675, 353, 664, 709` |
| `fontString:SetJustifyH(justify)`, `SetWordWrap(wrap)` | `"LEFT"` keeps a text at the left end of its width. Without wrapping it stays in one line, and the client cuts it at its width and ends it with "...". The cut is known from `IsTruncated()` (`:442`), by which the game shows the whole text in a tooltip (`Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:272`), the three dots are inferred | same file, `:560, 720` |
| `frame:CreateFontString(name, layer, fontObject)`, `CreateTexture(name, layer, template, subLevel)`, `CreateMaskTexture()` | `subLevel` orders the pictures inside one layer, the highest on top. Inferred: without it a picture has 0. The client shows the layer `HIGHLIGHT` only while the player points at the frame | `Docs/SimpleFrameAPIDocumentation.lua:78, 131, 113`; the layer in `Blizzard_SharedXML/UI.xsd:38`, used in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:61` |
| `frame:SetFrameStrata(strata)`, `SetToplevel(enabled)`, `SetFrameLevel(level)`, `GetFrameLevel()` | The game raises a toplevel window when it is shown or clicked. That is from the wiki, the client's docs do not describe it. Inferred: a level says only what lies over what inside one raised window, because the last one leaves out how far the game has raised that window, see the next row | same file, `:1293, 1496, 1281, 421` |
| `frame:GetRaisedFrameLevel()` | Not used. Inferred from the name and from a highlight that lay behind the bags, not confirmed: a toplevel window is raised by a number of its own, for itself and all its children, and only this function tells it | same file, `:564`; without a description there, and not used in Blizzard's own code |
| `frame:SetScale(scale)`, `GetScale()` | Size, edges and offsets of a frame count in units of its own scale. So divide an offset by the scale if it should be as wide as in the units of the parent. `SetScale` is protected only on protected frames | `Docs/SimpleFrameAPIDocumentation.lua:1472, 621`; the offsets in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1384-1393` |
| `frame:SetParent(parent)` | Also changes strata and level, so set the level after it. Blizzard puts both back by hand where they should stay. Nothing in Blizzard's Lua hooks it, unlike `CreateFrame`. The game uses it to move its search box into a bag window that it has already raised | `Docs/SimpleScriptRegionAPIDocumentation.lua:653`; `Blizzard_SharedXMLBase/FrameUtil.lua:591-600`; `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1305, 1313, 1125` |
| `Show()`, `Hide()`, `SetShown(shown)`, `IsShown()`, `IsVisible()` | On frames, textures and texts. `IsShown` stays true while only the parent is hidden, `IsVisible` does not | `Docs/SimpleScriptRegionAPIDocumentation.lua:751, 357, 725, 568, 582` |
| `SetPoint(point, relativeTo, relativePoint, x, y)`, `SetAllPoints(region)`, `ClearAllPoints()`, `SetSize(width, height)`, `SetWidth(width)`, `SetHeight(height)` | On frames, textures and texts | `Docs/SimpleScriptRegionResizingAPIDocumentation.lua:135, 111, 22, 163, 175, 124` |
| `GetWidth()`, `GetHeight()` | On frames, textures and texts | `Docs/SimpleScriptRegionAPIDocumentation.lua:323, 161` |
| `frame:SetHitRectInsets(left, right, top, bottom)` | Below 0 makes the clickable area larger than the frame | `Docs/SimpleFrameAPIDocumentation.lua:1315` |
| `region:SetAlpha(alpha)`, `SetVertexColor(r, g, b)` | The second tints a texture | `Docs/SimpleRegionAPIDocumentation.lua:123, 191` |
| `frame:DesaturateHierarchy(desaturation)` | Takes the color off the art of the frame and of all in it: 1 for all of it, 0 gives it back. The game does it with the row of a setting that cannot be used, and also writes its label in gray | `Docs/SimpleFrameAPIDocumentation.lua:167`; used in `Blizzard_Settings_Shared/Blizzard_SettingControls.lua:309-312` |
| `statusBar:SetStatusBarTexture(asset)`, `SetMinMaxValues(min, max)`, `SetStatusBarColor(r, g, b)` | The asset can be the name of an atlas, as in `Blizzard_UnitFrame/Mainline/AlternatePowerBarBase.lua:233` | `Docs/SimpleStatusBarAPIDocumentation.lua:318, 229, 282` |
| `statusBar:SetValue(value, interpolation)`, `SetToTargetValue()`, `GetStatusBarTexture()` | With `Enum.StatusBarInterpolation.ExponentialEaseOut` the bar glides to the value. The second ends a running glide at its target | same file, `:355, 346, 136`; `Docs/SimpleStatusBarConstantsDocumentation.lua:28` |
| `texture:SetTexture(file)`, `SetAtlas(name, useAtlasSize, filterMode, resetTexCoords, wrapModeHorizontal, wrapModeVertical)`, `SetColorTexture(r, g, b, alpha)`, `SetBlendMode(mode)` | `SetTexture` takes a path or an item's `iconFileID`. The `alpha` of `SetColorTexture` can be left out | `Docs/SimpleTextureBaseAPIDocumentation.lua:604, 368, 403, 383`; `Blizzard_ItemButton/Mainline/ItemButtonTemplate.lua:93` |
| `texture:AddMaskTexture(mask)` | | `Docs/SimpleTextureAPIDocumentation.lua:10` |
| `texture:SetTexCoord(left, right, top, bottom)` | `1, 0, 0, 1` mirrors it, also with an atlas, as in `Blizzard_OrderHallUI/Blizzard_OrderHallTalents.lua:936`. `UI.lua` does it for a texture that never changes. For one that is used again, Blizzard first sets the coordinates back with `SetAtlas(name, useAtlasSize, nil, true)` (`:930-936` there). We do not use that way: the vial among the signs is mirrored with the next row | `Docs/SimpleTextureBaseAPIDocumentation.lua:580` |
| `C_Texture.GetAtlasInfo(atlas)` | Table with `file` or `filename` and the four coordinates `leftTexCoord`, `rightTexCoord`, `topTexCoord`, `bottomTexCoord`, or nil. With `SetTexture` and `SetTexCoord` it shows a part of an atlas, or the picture mirrored, with left and right swapped | `Docs/TextureUtilsDocumentation.lua:75, 207-222`; used so in `Blizzard_SharedXML/NineSlice.lua:237-259` |
| `region:CreateAnimationGroup()` | | `Docs/SimpleAnimatableObjectAPIDocumentation.lua:10` |
| `animationGroup:CreateAnimation(type)`, `Restart()`, `Stop()` | | `Docs/SimpleAnimGroupAPIDocumentation.lua:10, 295, 359` |
| `animation:SetDuration(seconds)`, `SetSmoothing(smoothing)` | | `Docs/SimpleAnimAPIDocumentation.lua:308, 386` |
| `alphaAnimation:SetFromAlpha(alpha)`, `SetToAlpha(alpha)` | | `Docs/SimpleAnimAlphaAPIDocumentation.lua:38, 49` |
| `animationGroup:Play()`, `SetToFinalAlpha(keeps)`, `animation:SetStartDelay(seconds)`, `SetEndDelay(seconds)` | With the second the frame keeps the last alpha of the motion. Before the start delay is over the frame looks as without a motion. `SetScript("OnFinished", func)` on the group: runs when it has come to its end, not after `Stop()` | `Docs/SimpleAnimGroupAPIDocumentation.lua:276, 349`; `Docs/SimpleAnimAPIDocumentation.lua:396, 319` |
| `scaleAnimation:SetOrigin(point, x, y)`, `SetScaleFrom(x, y)`, `SetScaleTo(x, y)` | | `Docs/SimpleAnimScaleAPIDocumentation.lua:67, 90, 101` |
| `texture:SetRotation(radians)` | Positive turns against the clock (inferred from a comment there) | `Docs/SimpleTextureBaseAPIDocumentation.lua:527`; used in `Blizzard_Professions/Blizzard_ProfessionsSpecializations.lua:799-812` |
| `texture:SetGradient(orientation, minColor, maxColor)`, `CreateColor(r, g, b, a)` | "HORIZONTAL" goes from left to right (inferred). The colors are those of the second | same file, `:439`; `Blizzard_SharedXMLBase/Color.lua:3`; used in `Blizzard_NamePlates/Blizzard_NamePlates.lua:657` |
| `button:SetEnabled(enabled)`, `IsEnabled()`, `SetText(text)`, `GetFontString()`, `SetNormalFontObject(font)`, `SetHighlightFontObject(font)`, `SetDisabledFontObject(font)` | | `Docs/SimpleButtonAPIDocumentation.lua:336, 257, 476, 112, 423, 381, 315` |
| `button:Click()`, `SetMotionScriptsWhileDisabled(enabled)` | The first does what a click does. With the second a disabled button gets `OnEnter` too, so that a tooltip can say why it is gray | same file, `:42, 403` |
| `checkButton:GetChecked()`, `SetChecked(checked)` | A click has already changed the first when `OnClick` runs | `Docs/SimpleCheckboxAPIDocumentation.lua:10, 49`; used so in `Blizzard_Settings_Shared/Blizzard_SettingControls.lua:593-595` |
| `button:SetNormalTexture(file)`, `SetPushedTexture(file)`, `GetPushedTexture()` | The second is shown while the button is pressed. The third returns it, so that it can be placed anew or tinted | same file, `:433, 465, 204` |
| `button:SetDisabledTexture(file)`, `SetHighlightTexture(file, blendMode)` | The second is shown while the player points at the button | same file, `:325, 391` |
| `button:RegisterForClicks(buttons)` | Which clicks run `OnClick`. We pass `"RightButtonUp"` or `"LeftButtonUp"` | same file, `:271`; the first value in `Blizzard_UnitFrame/Mainline/TotemFrame.lua:51`, both in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1652` |
| `button.Left`, `Middle`, `Right` | The art of `UIPanelButtonTemplate`. The template sets `Interface\Buttons\UI-Panel-Button-Down` on mouse-down and `-Up` on mouse-up and `OnShow`, so a button that should stay pressed in needs its art set again after both | `Blizzard_SharedXML/SecureUIPanelTemplates.xml:47-63`, `SecureUIPanelTemplates.lua:44-69` |
| `OnEnter`, `OnLeave` of `UIPanelButtonTemplate` | The template has handlers of its own, so use `HookScript`. The first shows nothing for an enabled button without `tooltipText`. The second hides the shared tooltip, whoever owns it. A disabled button gets no `OnEnter`, because `motionScriptsWhileDisabled` is false unless set | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:315-320`, `SharedUIPanelTemplates.lua:225-238` in the same folder, `Blizzard_SharedXML/SharedTooltipTemplates.lua:322-334`, `Blizzard_SharedXML/UI.xsd:935` |
| `OnClick` of `UIPanelCloseButtonDefaultAnchors` | Give the button a handler of our own. The template's calls `HideUIPanel`, which refuses addons in combat and shows "action blocked" | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:152-164`, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:854-861` |
| `CreateFrame("DropdownButton", nil, parent)` without a template | A type of its own, a button with the menu but without any picture. When the left mouse button goes down, it opens or closes its menu by itself, before our `OnMouseDown`. That goes through its `OpenMenu()`, so a function of ours with this name on the button can do something else instead, and `DropdownButtonMixin.OpenMenu(button)` is the one of the game. `IsMenuOpen()` tells whether the menu is open. The game fills the menu anew each time it opens, and closes it a frame after the button has disappeared. Use `HookScript` for its scripts. Not confirmed that it works like one with a template: check 9.4 of `add-highlight-row` | `Blizzard_Menu/DropdownButton.xml:3-17`, `DropdownButton.lua:100-149, 275` and `Menu.lua:2541-2555` in the same folder; the client's own one with a template in `Blizzard_DamageMeter/DamageMeterSettingsDropdownButton.xml:3` |
| `DropdownButtonMixin.Event.OnMenuOpen`, `OnMenuClose` | Callbacks of a dropdown button: `button:RegisterCallback(event, func, owner)`. When the first runs, the menu is already there, and when the second runs, it is already gone. The game makes a sound for both | `Blizzard_Menu/DropdownButton.lua:70-77, 85, 127-133, 314-324` |
| `dropdownButton:SetMenuAnchor(anchor)`, `SetupMenu(generator)` | `generator(button, menu)` fills the menu. It runs at once if the button is shown, and asks every entry whether it is ticked. While the files load, the saved tables are not there yet, so the gear gets its menu at `ADDON_LOADED`, and the lists on the options pages get theirs in the `OnShow` of their page | same file, `:170, 237-262, 279-286, 32` |
| `dropdownButton:SignalUpdate()` | Works out anew what is chosen: the text of the list, and which arrow beside it can be pressed. After a click on an arrow the game changes only the text, so the arrows would stay as they were | same file, `:279, 341-350, 381-389`; the arrows follow the event `OnUpdate` in `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1375-1381` |
| `menu:CreateCheckbox(text, isSelected, setSelected, data)` | Both functions are called with `data`. The menu stays open if `setSelected` returns nothing. The entry makes a sound at every click, like a plain one, so what it calls must make none | `Blizzard_Menu/MenuUtil.lua:216, 279`, `Blizzard_Menu/MenuTemplates.lua:369, 42-52, 129-137` |
| `menu:CreateHighlightRadio(text, isSelected, setSelected, data)` | An entry of a list in which one is chosen, as in the lists of the game's options: gold if chosen, else light gray. Both functions are called with `data`. The menu closes if `setSelected` returns nothing | `Blizzard_Menu/MenuUtil.lua:245`, `Blizzard_Menu/MenuTemplates.lua:483-566` |
| `menu:CreateButton(text, callback, data)`, `CreateDivider()` | A plain entry and a line. The menu closes if `callback` returns nothing. The text of the entry is `frame.fontString`, as for a checkbox | `Blizzard_Menu/MenuUtil.lua:209, 270`, `Blizzard_Menu/MenuTemplates.lua:305-318, 568` |
| `menuEntry:AddInitializer(func)` | `func(frame)` changes the entry, its text is `frame.fontString`. If it returns nothing, the menu measures the entry | `Blizzard_Menu/Menu.lua:443, 1031-1050`, `Blizzard_Menu/Mainline/MenuVariants.lua:18` |
| `AnchorUtil.CreateAnchor(point, relativeTo, relativePoint, x, y)` | For `SetMenuAnchor` of a dropdown button. The menu always has the scale of the interface, so the offsets count in its units, also on a frame of ours with another scale. If the menu would leave the screen, the game turns it over: from above to below or the other way round, with the offset turned over too | `Blizzard_SharedXMLBase/AnchorUtil.lua:112`; `Blizzard_Menu/Menu.lua:2278, 1551-1567, 1626-1681` |
| `sizeButton:SetOnMinimizedCallback(func)`, `SetOnMaximizedCallback(func)`, `Minimize(isAutomaticAction, skipCallback)`, fields `MinimizeButton`, `MaximizeButton` | Of `MaximizeMinimizeButtonFrameTemplate`, a frame around two buttons, of which one is shown. On Forever it is 28 by 28. A click runs the callback before the picture changes, and then makes a sound of its own. `Minimize(nil, true)` only changes the picture. The two buttons get the mouse, not the frame | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:672-749`, `SharedUIPanelTemplates.xml:1070` in the same folder, `Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:7` |
| `panel:SetTitle(title)`, `GetTitleText()`, `SetTitleOffsets(left, right)`, field `TitleContainer` | The title of the `DefaultPanel` templates and the frame it hangs in. The third says how far that frame stays from the sides of the panel | `Blizzard_SharedXML/PortraitFrame.lua:12, 4, 25`, `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:486` |
| `NineSliceUtil.UpdateCornerCropping(frame, height)` | Crops the lower corners of the frame's border where they would lie over the upper ones, for a very low window | `Blizzard_SharedXML/NineSlice.lua:263` |
| `GetLeft()`, `GetRight()`, `GetTop()`, `GetBottom()` | In units of the frame's own scale, so multiply by `GetEffectiveScale()` to compare two frames. Return nothing while the frame has no place. Whether a frame that has a place but no size yet tells its edges is not known, so ask only after it was measured | `Docs/SimpleScriptRegionAPIDocumentation.lua:178, 211, 308, 130` |
| `frame:GetEffectiveScale()`, `GetID()` | A bag window's ID is its `Enum.BagIndex`, an item button's ID is its slot | `Docs/SimpleFrameAPIDocumentation.lua:381, 495`; `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:863, 1861` |
| `hooksecurefunc(name, func)` | Runs `func` after the global function `name` and leaves that one untouched. We hook two: `UpdateContainerFrameAnchors` and `AcceptQuest` | client dump, `GlobalAPI.lua:6888` |
| `UpdateContainerFrameAnchors()` | The game's layout of its bag windows. Runs after one opens or closes, but not when the bank opens while bags are open. Inferred: also when the interface hides, because the `OnHide` of each open window runs it. See "How the game closes and reopens its bag windows" | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1380, 808, 1314, 2155` |
| `ContainerFrameCombinedBags`, `ContainerFrame1` to `ContainerFrame7`, `NUM_CONTAINER_FRAMES` | The bag windows, one for combined bags and the others for separate bags, reagent bag and keyring, and how many of the others there are. The game raises each one when it opens, so what should lie over its slots has to be its child, see "Window" in the skill. The one for combined bags is toplevel itself, the others are children of `ContainerFrameContainer`, which is. All of them are there, and closed, before addons load. `ContainerFrame1` is always the backpack | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:298-304, 313, 227-229`; `ContainerFrame.lua:8, 1305, 2796` |
| `bagWindow.CloseButton` | The X of a bag window, with level 510. Only read it. Hidden in the interface for controllers | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:670-674, 134`; `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:3083` |
| `UI.TopLevelParentShown` | `EventRegistry` callback, no arguments. Runs in the `OnShow` of `UIParent`, so whenever the hidden interface comes back. Whether the windows in it count as visible by then is not known, so look on the next frame | `Blizzard_UIParent/UIParent.lua:5-7` |
| `SmartNavigation_MarkFrameIgnored(frame)` | The steps of a controller pass over the frame. For a frame of ours in a window of the game. Never set the field behind it by hand, which would taint what the navigation reads. In a fight the game refuses the call and writes "blocked" into the chat, so ask the next row first | `Blizzard_GamepadSmartNavigation/Utility.lua:46`, `SecureHelper.lua:26-28, 47-79, 144-157` in the same folder; used in `Blizzard_Menu/MenuTemplates.lua:299` |
| `C_RestrictedActions.IsAddOnRestrictionActive(type)`, `Enum.AddOnRestrictionType.Combat` | Whether that restriction is active at the moment. The game asks the same before the row above. Use it while the files load: whether `InCombatLockdown()` already tells of a fight then is not known | `Docs/RestrictedActionsDocumentation.lua:55`, `Docs/RestrictedActionsConstantsDocumentation.lua:26` |
| `bagWindow:EnumerateValidItems()` | For a `for` loop: index and item button of every slot, empty ones included. Ask only visible windows, because the call writes the size into a window that has none yet. Never store a button: the game hands them out anew each time a bag opens | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:575, 535-541, 1058-1078` |
| `itemButton.ItemContextOverlay` | The one dark picture, black at .8, that the game shows on a slot for the search and for the bank, enchanting and feeding a pet. Only read `IsShown()`, on the frame after the event | `Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:40`, `ItemButtonTemplate.lua:96-110` in the same folder |
| `ItemButtonUtil.RegisterCallback(ItemButtonUtil.Event.ItemContextChanged, func, owner)` | The game darkens slots for another reason than the search, or stops. Made from the same mixin as `EventRegistry` | `Blizzard_FrameXMLUtil/ItemUtil.lua:59-69`; used in `Blizzard_ItemButton/Shared/ItemButtonTemplate.lua:27` |
| `itemButton:GetBagID()` | The bag its slot belongs to, also in the window for combined bags | same file, `:1845` |
| `BankFrame` | The bank window. Has its place before it is shown, but its final width only after its `OnShow` has opened the bags | `Blizzard_UIPanels_Game/Camelot/BankFrame.xml:59, 92`, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:494-498`, `Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua:97-102, 1115` |
| `CreateScrollBoxListLinearView()`, `view:SetElementInitializer(frameType, func)` | The game's list for any number of entries. `frameType` is `"Frame"`, or `"Button"` for rows that take clicks, or the name of a template from an `.xml` file. At every change of its entries the client asks for the template of each, in sight or not. What it learns of a template it remembers meanwhile, but of a plain type nothing, so it asks anew for each entry. So take a template, even an empty one, for a list that is long and changes often. `func(row, entry)` fills a row. Rows are reused, so it creates the parts once and sets everything every time | `Blizzard_SharedXML/Shared/Scroll/ScrollBoxLinearView.lua:246`, `ScrollBoxListView.lua:480-507, 573-600` in the same folder, `Blizzard_SharedXMLBase/FrameFactory.lua:12-41`, `TemplateInfoCache.lua:18-35, 46-52` in the same folder |
| `view:SetElementExtent(height)`, `view:SetPanExtent(height)` | Height of a row, and half of what one notch of the mouse wheel moves. The view works out the second itself, but only once, so set both when the row height changes | same folder, `ScrollBoxListView.lua:677, 646-661`, `ScrollBoxView.lua:78`, `ScrollController.lua:79-80` |
| `ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)`, `scrollBar:SetHideIfUnscrollable(hide)` | Connects list, scroll bar and view | same folder, `ScrollUtil.lua:137`, `ScrollBar.lua:209` |
| `scrollBox:SetDataProvider(provider, retainScrollPosition)`, `ScrollBoxConstants.RetainScrollPosition`, `CreateDataProvider(list)` | Shows the entries, from the top without the second value. The provider copies the list but not the entries | same folder, `ScrollBox.lua:703, 17`; `Blizzard_SharedXML/DataProvider.lua:277, 14, 58` |
| `scrollBox:RemoveDataProvider()` | Empties the list. Needed before the rows get smaller: the old place can lie beyond the last of them, which raises an error | same folder, `ScrollBox.lua:674`, `ScrollBoxViewUtil.lua:64-65` |
| `scrollBox:ScrollToElementData(entry)`, `FindFrame(entry)` | The first brings the entry to the middle, if possible. The second returns its row, or nil while it is out of sight | same folder, `ScrollBox.lua:855, 344`, `ScrollBoxListView.lua:173` |
| `scrollBox:ForEachFrame(func)` | Calls `func(row, entry)` for each row that the list has at the moment, which are only those in sight, and ends as soon as it returns something | same folder, `ScrollBox.lua:594`, `ScrollBoxListView.lua:150-159` |
| `provider:InsertAtIndex(entry, index)`, `GetCollection()`, `GetSize()` | The first changes the list on the screen at once. If every entry is a table, a row that stays in sight stays with its entry and is not filled anew. A list at its top stays there, any other keeps its distance from the top. It also goes over all entries once, in the client's own code. The second returns the table behind the provider. The list does not hear of what changes in there, until the next `InsertAtIndex`. So several changes cost no more than one | `Blizzard_SharedXML/DataProvider.lua:69, 46, 50`; `Shared/Scroll/ScrollBoxListView.lua:333-351, 573-595, 711-744`, `ScrollBox.lua:154-194` in the same folder |
| `scrollBox:IsAtBegin()`, `ScrollToBegin(noInterpolation)`, `ScrollBoxConstants.NoScrollInterpolation` | The first is also true for a list that is too short to scroll. The second goes to the top, at once with that constant | `Blizzard_SharedXML/Shared/Scroll/ScrollController.lua:160`, `ScrollBox.lua:296, 304-312, 16` in the same folder |
| `scrollBox:RegisterCallback(BaseScrollBoxEvents.OnScroll, func, owner)` | Calls `func(owner, ...)` whenever the list lays out its rows, also if it has not moved. That is in the middle of the layout, and what changes the list then would not be drawn before the next one. So wait for the next frame. The scroll bar has a callback of its own, so take another owner | same folder, `ScrollBox.lua:2-10, 264-277, 762-798`, `ScrollUtil.lua:55-61`; `Blizzard_SharedXMLBase/CallbackRegistry.lua:112-142` |
| `StaticPopupDialogs[name]` | The game's box for questions. We set `text`, `button1`, `button2`, `OnAccept(dialog, data)`, `timeout`, `whileDead` and `hideOnEscape`. If `OnAccept` returns true, the box stays open. Never set `fullScreenCover`: that cover takes the mouse and the keys of the whole screen, so in a fight the player would stand still (concluded) | `Blizzard_StaticPopup/StaticPopup.lua:21, 731, 613`; used in `Blizzard_MacroUI/Blizzard_MacroUI.lua:4`; the cover in `Blizzard_StaticPopup_Game/GameDialog.xml:163` |
| `StaticPopup_Show(name, text1, text2, data)`, `StaticPopup_Hide(name)` | The two texts fill the `%s` of `text`, more are not possible. A second question of the same name cancels the first. If all boxes of the game are in use, nothing appears | `Blizzard_StaticPopup/StaticPopup.lua:309, 380-402, 450`; `Blizzard_StaticPopup_Game/GameDialog.lua:124` |
| `C_AddOnProfiler.GetAddOnMetric(name, metric)` | How long an addon takes, in milliseconds. Metric 3, `LastTime`, is the most recent tick. Not in our code: the owner types it for check 8.6 of `mark-item-types` | `Docs/AddOnProfilerDocumentation.lua:45`, `Docs/AddOnProfilerConstantsDocumentation.lua:29` |
| `SlashCmdList` | Handlers of the slash commands | `Blizzard_ChatFrameBase/Shared/SlashCommandsRegistry.lua:16` |
| `Bindings.xml`, `<Binding name="X" category="Y">code</Binding>` | A key that the player can choose. The game loads the file by its name, so it must not stand in the TOC (wiki, "Creating key bindings"). `category` names the global text that is the heading in the list of keys, and `BINDING_NAME_X` the one beside the key. The code runs once at each press, as code of an addon. `default` would set a key | `Blizzard_FrameXML/Bindings_Camelot.xml`; `Blizzard_SettingsDefinitions_Frame/Keybindings.lua:222-229, 245-262`; `Blizzard_SharedXML/BindingUtil.lua:142-149` |
| `## AddonCompartmentFunc`, `## AddonCompartmentFuncOnEnter`, `## AddonCompartmentFuncOnLeave` in the TOC | Each names a global function for the entry in the game's addon list. All get the addon's name first, then the first gets the mouse button and the other two the line of the list. Set no field on that line: the game reuses it for other menus. The list and its number are at the minimap only while an addon is in it | `Blizzard_Minimap/Mainline/AddonCompartment.lua:102-145, 166-172` |
| `ChatFrameUtil.DisplaySystemMessageInPrimary(text)` | Writes a line into the main chat window, in the color of system messages | `Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:297` |
| `C_SettingsUtil.OpenSettingsPanel` | Marked `HasRestrictions`; `Settings.OpenToCategory` calls it | `Docs/SettingsUtilDocumentation.lua:15` |
| `InCombatLockdown()` | Whether a fight blocks restricted calls at the moment | `Docs/RestrictedActionsDocumentation.lua:45` |
| `Settings.RegisterCanvasLayoutCategory(frame, name)`, `Settings.RegisterAddOnCategory(category)`, `Settings.OpenToCategory(category:GetID())` | The first makes a page of a frame of ours and returns its category, the second puts it under AddOns, the third opens it. When the page is chosen, the game gives the frame parent, place and size and shows it, so it starts hidden and without a size | `Blizzard_Settings_Shared/Blizzard_Settings.lua:162, 134, 144`, `Blizzard_Category.lua:13`, `Blizzard_SettingsPanel.lua:948-968` in the same folder |
| `Settings.RegisterCanvasLayoutSubcategory(category, frame, name)` | Makes a page of a frame of ours too, below the page of that category in the list, and returns a category of its own. It needs no `RegisterAddOnCategory`. `Settings.OpenToCategory` finds it by its ID and unfolds the page above it in the list | `Blizzard_Settings_Shared/Blizzard_Settings.lua:166`, `Blizzard_SettingsInbound.lua:195-203` and `Blizzard_CategoryList.lua:285-312, 363-373` in the same folder |
| `page.OnDefault` | A field for the frame of the page. The game calls it for "All Settings" in the question of its own Defaults button, whichever page is shown then, and for every page, also for one below another | `Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua:1-5, 489, 567-578, 600` |
| Closing the options | Does what Escape does: it closes the bags and every window in `UISpecialFrames`, or opens the game's menu if nothing was open | same file, `:295-303`; `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1175-1194` |
| `SettingsTooltip`, `Settings.InitTooltip(name, tooltip)` | The tooltip of the options pages, used like `GameTooltip`. The second writes the name in white and the text in gold. `tooltip` is a text or a function that returns one | client dump, `Frames.lua:312`; `Blizzard_Settings_Shared/Blizzard_Settings.lua:289` |
| `ColorPickerFrame:SetupColorPickerAndShow(info)`, `ColorPickerFrame:GetColorRGB()` | The game's palette for a color. `info` has `r`, `g`, `b`, `hasOpacity`, `swatchFunc` and `cancelFunc`. **`swatchFunc` comes while it opens too,** then for each color that is pointed out, and once more with "Okay". A click anywhere outside of it is Cancel, before the thing that was clicked hears of it, and so is Escape. Nothing of it is protected. Not seen in the game by us | `Blizzard_ColorPickerFrame/Mainline/ColorPickerFrame.lua:158, 96`; the order `:4-20, 25-40, 76-94` |
| `checkbox:SetCustomTooltipAnchoring(parent, anchor, x, y)`, `SetTooltipFunc(func)`, `OnLeave()` | Of `SettingsCheckboxTemplate`. Pointing at the box shows `SettingsTooltip` beside `parent` with what `func` writes, and lights the row up. `OnLeave` ends both, and does not run by itself when the page hides. What it lights up is all of the frame that the box lies in. Without `func` the tooltip is empty, so a box that needs none gets nil for both scripts, `OnEnter` and `OnLeave`. The template makes no sound: the game plays it one level higher. While the box is disabled, strip and tooltip still come and the tick is gray, atlas `checkmark-minimal-disabled`, but the art of the box keeps its color, see `DesaturateHierarchy`. A click on the label asks `IsEnabled()` before `Click()`, as the game does. Not confirmed: how a gray box looks, check 6.4 of `add-tsm-prices` | `Blizzard_Settings_Shared/Blizzard_SettingControls.lua:5-58, 576-587, 617-621, 656-663`, `Blizzard_SettingControls.xml:4-10, 80-97` in the same folder |
| Fields `Dropdown`, `DecrementButton`, `IncrementButton` | Of `SettingsDropdownWithButtonsTemplate`: the list and the arrow on each side. They make their own sounds | `Blizzard_Settings_Shared/Blizzard_SettingControls.xml:171-191`, `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1364-1402` |

### Hidden sizes and places

Read on 2026-12-27 in build 71619. Nothing of it was tried in the game: check 5.11 of `name-auction-prices`.

- The docs mark every function that measures a frame, a texture or a text with `SecretWhenAnchoringSecret`: "produce secret values when an object has secret anchoring information" (`Docs/SecretPredicatesDocumentation.lua:75-77`). These are `GetWidth`, `GetHeight`, `GetSize`, `GetLeft`, `GetRight`, `GetTop`, `GetBottom`, `GetCenter`, `GetRect`, `GetScaledRect`, `Intersects` and `IsMouseOver` (`Docs/SimpleScriptRegionAPIDocumentation.lua:131-511`), `GetPoint` (`Docs/SimpleScriptRegionResizingAPIDocumentation.lua:68`), and the widths and heights of a text (`Docs/SimpleFontStringAPIDocumentation.lua:231-444`).
- A hidden text is enough. By a comment of Blizzard's a text has to lose it before `ClearAllPoints`, "so anchoring stops being secret" (`Blizzard_RaidWarning/RaidWarning.lua:39`).
- **So the size and the place of `GameTooltip` can be hidden** once it has shown something hidden, such as an enemy in a fight. Every sum and comparison with them then raises an error in the code of an addon. Ask `issecretvalue` first, as `ns.hangTooltip` does.
- **Which frames it reaches the client's docs do not say.** The wiki does, on its page "Secret Values": it goes from a frame to what hangs on it, and not back. By that our windows are safe, also while the tooltip hangs on them: they hang on `UIParent` and get nothing hidden to show. The price row also hangs on a bag window, and nothing in the client's code of the bags speaks of hidden values.

## How the game closes and reopens its bag windows

Read in build 1.60.1 (71619). Line numbers without a file are those of `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`. `UpdateContainerFrameAnchors` runs for every window that closes (`:785-808`) and for every one that opens (`:1295-1314`), for the combined one also in its `OnShow`, before it is raised (`:2857-2860`).

| What the player does | What the game does | Source |
|---|---|---|
| Switches between combined and separate bags | One call closes all bag windows, one after the other, and then opens each bag that was open | `:2474-2499` |
| Puts on a bag, with combined bags | One call at `BAG_CONTAINER_UPDATE` closes the window and opens it again. With separate bags nothing closes | `:2502-2534` |
| Takes off or replaces a bag | Two events. `BAG_CLOSED` closes the window that shows this bag, which with combined bags is the only one, and notes it. `BAG_CONTAINER_UPDATE` opens what is noted and still has slots | `:594-596, 2536-2547, 2502-2534` |

- **What lies in front:** the game shows a bag window, raises it after its `OnShow` and then lays out the bags (`:1304-1305, 1314`). The combined window has already laid them out in its `OnShow`. So a window of ours that opens at the first layout comes to lie behind the combined window, and behind every separate one that opens after the first. Where the price row has to lie over the bags, `PriceRow.lua` raises it on the next frame, see "Window" in the skill.
- **Order of the events:** `BAG_CLOSED`, `BAG_UPDATE`, `BAG_CONTAINER_UPDATE`, and `BAG_UPDATE_DELAYED` at the end of the same frame. Recorded in this client, build 70425, except `BAG_CONTAINER_UPDATE` for a bag that is put on (`github.com/DomenikIrrgang/wowlua`, `docs/reference/api/notes/BAG_UPDATE.md`).
- **The game's own key for hiding the interface** closes all windows before it hides anything, the bags first (`Blizzard_FrameXML/Bindings_Camelot.xml:1310-1318`, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1174-1176`).
- **Something else can hide it with the bags open.** A movie only hides `UIParent` and shows it again (`Blizzard_FrameXML/MovieFrame.lua:59-75`). Inferred: every open bag window then runs its `OnHide` and so a layout, although no bag has closed. When the interface comes back, only the combined window lays out again. The `OnShow` of separate ones does not (`:811-838`). Inferred too: a window that the game closes while it is out of sight runs no `OnHide`.

## Templates, fonts and art in use

More to choose from is in `ui-templates.md` and `visual-means.md` of the `wow-addon-design` skill.

| Name | Source |
|---|---|
| `DefaultPanelFlatTemplate` | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:549` |
| `UIPanelButtonTemplate`, `UIPanelCloseButtonDefaultAnchors`, `PanelDragBarTemplate`, `MaximizeMinimizeButtonFrameTemplate` | same file, `:315, 153, 1628, 1070` |
| `WowScrollBoxList` | `Blizzard_SharedXML/Shared/Scroll/ScrollTemplates.xml:4` |
| `MinimalScrollBar`, for a frame of the type `EventFrame` | `Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.xml:15`, used in `Blizzard_Menu/Menu.lua:1795` |
| `SettingsCheckboxTemplate`, `SettingsDropdownWithButtonsTemplate` | `Blizzard_Settings_Shared/Blizzard_SettingControls.xml:80, 191` |
| `TooltipBackdropTemplate` | `Blizzard_SharedXML/SharedTooltipTemplates.xml:111` |
| `GameFontNormal`, `GameFontHighlight`, `GameFontHighlightSmall`, `GameFontDisable`, `NumberFontNormalRight`: the fonts that ours in `Fonts.xml` inherit | `Blizzard_Fonts_Shared/Shared/FontStyles.xml:50, 62, 92, 86, 401` |
| `NumberFontNormalLarge`, `GameFontHighlightOutline`. Like `GameFontHighlight` they follow no text size, so our files set their height | same file, `:393, 257` |
| `GameFontHighlightHuge`, `GameFontHighlightLarge`, `GameFontNormalSmall`, for the options page | same file, `:215, 196, 56` |
| `NumberFontNormal`, the font of the number of a stack, for the word "BoE". Follows no text size, and the word has to stay so, or it would not fit into its slot | same file, `:389`; the number in `Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:23` |
| Atlas `UI-Character-Info-ItemLevel-Bounce` | `Blizzard_UIPanels_Game/Camelot/CharacterFrame.xml:507` |
| Atlases `common-stat-bar-BG`, `common-stat-bar-white`, `common-stat-bar-Mask` | `Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml:16, 19, 25` |
| Atlases `charactercreate-customize-dropdown-linemouseover-side`, `charactercreate-customize-dropdown-linemouseover-middle` | `Blizzard_UIPanels_Game/Camelot/SkillsFrame.xml:73, 88` |
| Atlas `UI-Character-Info-ScrollLine-Long`, 384 by 8 | same file, `:136`; size from the client dump, `AtlasInfo.lua:18429` |
| Atlas `minimal-scrollbar-small-arrow-top`, 17 by 11, the arrow of a small scroll bar. Also with `-over` and `-down` at its end | client dump, `AtlasInfo.lua:2408-2410` |
| Atlases `UI-HUD-CoolDownManager-Bar`, `ui-damagemeters-bar-shadowbg`, `ui-damagemeters-bar-shadowedge` | `Blizzard_DamageMeter/DamageMeterEntry.xml:21, 24, 29` |
| Atlases `UI-HUD-ExperienceBar-Fill-Experience`, `UI-HUD-ExperienceBar-Fill-Rested` | `Blizzard_StatusTrackingBar/Mainline/ExpBarOverrides.lua:2, 6` |
| Atlases `ui-hud-experiencebar-divider`, `UI-HUD-ExperienceBar-Frame-Pip` | `Blizzard_StatusTrackingBar/Mainline/StatusTrackingBarTemplate.xml:52`, `ExpBar.xml:34` in the same folder |
| Atlases `questlog-questtypeicon-dungeon`, `questlog-questtypeicon-raid`, `questlog-questtypeicon-pvp`, 18 by 18, sharp up to 36 | `Blizzard_FrameXMLBase/Constants.lua:525, 531, 528`; size from the client dump, `AtlasInfo.lua:20413, 20424, 20421`, with twice the pixels `:20447, 20460, 20457` |
| Atlas `QuestNormal` | `Blizzard_SharedMapDataProviders/QuestOfferDataProvider.xml:18` |
| Atlases of the signs: `Crosshair_Attack_32`, `Warfronts-BaseMapIcons-Empty-Armory`, `Mobile-Alchemy`, `Mobile-Herbalism`, `Crosshair_WorkOrders_32`, `Crosshair_buy_32`. How they look at 16 was drawn from the art files, not seen in the game | client dump, `AtlasInfo.lua:4696, 25795, 10667, 10675, 5059, 4732` |
| Atlases of the light beams: `Mobile-Herbalism`, `Mobile-Mining`, and for the radar `Mobile-Fishing` | client dump, `AtlasInfo.lua:10675, 10683, 10674` |
| File `Interface\Minimap\Minimap-PositionArrows`, 16 by 32, whose upper half is a small arrow up, behind the second line of the beam. Seen in the game by others, not by us | client dump, `AtlasInfo.lua:17814` |
| Atlases of the signs too: `checkmark-minimal`, `gamepad-radial-icon-bags`, `bags-junkcoin` | `Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:315`, `Blizzard_Gamepad/UI/Radials/GamepadRadial.lua:622`, `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:139` |
| Atlas `common-dropdown-bg`, 68 by 68, the background of the game's menus, which reaches 10 beyond them on the left and right and 3 above and below. The price row had it until v0.0.13-alpha. Its clear margins change with its height, see `visual-means.md` of the skill `wow-addon-design` | `Blizzard_Menu/Mainline/MenuTemplates.lua:53-60`; size from the client dump, `AtlasInfo.lua:3473` |
| Atlas `common-dropdown-a-button-settings-shadowless`, 27 by 27, a gear. Also with `-hover`, `-pressed`, `-pressedhover` and `-open` in front of `-shadowless` | `Blizzard_DamageMeter/DamageMeterSettingsDropdownButton.xml:6-10`; size from the client dump, `AtlasInfo.lua:3619-3624` |
| Atlas `communities-icon-lock`, 24 by 30, the lock on soulbound weapons and armor, and at 13 by 16 in the sign of a node that is too hard. The first was seen in the game at 9 by 11.25, in a screenshot of v0.0.10-alpha from 2026-12-26: it is clear | client dump, `AtlasInfo.lua:12293` |
| File `Interface\CharacterFrame\TempPortraitAlphaMask`, the game's round mask. As a plain picture it is a white circle that reaches the edges (measured in the file, not seen in the game) | `Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml:6` |
| File `Interface\Icons\INV_Misc_Key_14`, file 134248, the picture of item 5396 | Build sheet of `mark-item-types`, "The pictures", from the item table of the client |
| File `Interface\Icons\INV_Sword_27`, file 135328, the picture of item 864, for the preview | Build sheet of `mark-boe-gear`, "Options page", from the item table of the client |
| Atlas `coin-gold`, the coin in the game's money, 20 by 20 | `Blizzard_MoneyFrame/Mainline/MoneyFrame.lua:277`; size from the client dump, `AtlasInfo.lua:18229` |
| Files `Interface\Buttons\UI-Panel-Button-Highlight`, the light of `UIPanelButtonTemplate`, and `Interface\Buttons\CheckButtonHilight`, the frame around a chosen picture, both with `ADD` | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:3`, `Blizzard_UIPanels_Game/Camelot/PaperDollFrame.xml:369` |
| Atlas `Options_HorizontalDivider` | `Blizzard_Settings_Shared/Blizzard_SettingsList.xml:19` |
| Atlas `bags-item-slot64`, the background of a bag slot | `Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.xml:571` |
| Files `Interface\Icons\inv_misc_coin_01`, `Interface\Icons\Inv_misc_bag_08` | `Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:715`, `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:938` |
| Files `Interface\Icons\INV_Misc_Bone_Skull_02`, `Interface\Icons\XP_Icon` | `Blizzard_FrameXML/Mainline/AlertFrameSystems.lua:1088`, `Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:717` |
| Files `Interface\Icons\INV_Misc_Note_02`, `INV_Scroll_04`, `INV_Helmet_08`, `INV_Misc_Coin_02`, for the previews | `Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:541`, `Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:122`, `Blizzard_GroupFinder/Mainline/PVEFrame.lua:188`, `Blizzard_FrameXML/Mainline/AlertFrameSystems.xml:867` |
| Files `Interface\Buttons\UI-GroupLoot-Pass-Up`, `Interface\DialogFrame\UI-Dialog-Icon-AlertNew` | `Blizzard_UIPanels_Game/Camelot/PaperDollFrame.xml:292`, `Blizzard_MailFrame/MailFrame.xml:338` |
| Files `Interface\Buttons\UI-SpellbookIcon-NextPage-Up`, `-Down` and `-Disabled` | `Blizzard_Calendar/Mainline/Blizzard_Calendar.xml:280-282` |
| Files `Interface\TimeManager\PauseButton`, `Interface\Buttons\UI-Common-MouseHilight`, the second with `ADD` | `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:555`, `Blizzard_TimeManager.xml:338` in the same folder |
| File `Interface\Common\WhiteIconFrame` | `Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:43` |
| Atlases `bags-glow-white`, `bags-glow-green`, `bags-glow-blue`, `bags-glow-purple`, `bags-glow-orange`: 39 by 39, laid with `ADD` over an item button of 37 by 37 | `Blizzard_Colors/Mainline/ColorConstants.lua:52-61`, `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:78, 116`; size from the client dump, `AtlasInfo.lua:3936-3941` |
| Values for `layer`, `point`, frame strata, blend mode, wrap mode and smoothing | `Blizzard_SharedXML/UI.xsd:32, 4, 18, 42, 178, 1503` |

## Not on Forever

These old globals are missing from the client dump: `GetItemInfo`, `GetContainerItemInfo`, `GetContainerNumSlots`, `GetItemQualityColor`, `GetCoinTextureString`, `GetAddOnMetadata`.

## Not confirmed

- That a vendor pays exactly `sellPrice` times the count. The author of another Forever addon reports items that show a price but that vendors refuse.
- That bag data is never secret in combat. No bag, item or timer function above is documented as returning secret values. `GetStringHeight` and `GetStringWidth` are marked `SecretWhenAnchoringSecret`.
- Whether players can equip a reagent bag.
- That the game closes and reopens a replaced bag within one frame. The event that opens it was not recorded for a bag that is put on. Check 4.3 of `add-bag-button` shows it.
- That an overlay which `SetParent` has moved into a bag window lies over its slots. **Seen with combined bags,** in a screenshot of the owner from 2026-12-26: glow and dark layer lie over the slots. Not seen yet: separate bags, another window that lies on the bags, and the open bank. See check 4.4 of `add-bag-button`.
- That a click on an item works in a fight while one of our overlays lies over its slot. The price row leans on it more than anything before, because pointing is its purpose. See check 9.6 of `add-highlight-row`.
- That a `DropdownButton` without a template works like one with it. The gear of the price row is one. See check 9.4 of `add-highlight-row`.
- That a toplevel window is raised when it is shown or clicked, as the wiki says.
- That a controller skips a frame marked with `SmartNavigation_MarkFrameIgnored`. Concluded from the source, see check 4.6 of `add-bag-button`.
- Whether the client restores the window position as the wiki describes, and whether `SetUserPlaced(false)` keeps it from doing so.
- That the client takes the fonts of `Fonts.xml` as the game's own are taken, in every language.
- That a piece that binds when equipped reads `isBound` true after it was worn. The lock on such a piece depends on it. **Before wearing it reads `isBound` false and bind type 2:** seen in the game with v0.0.10-alpha on 2026-12-26, through the mark and not through the line in the chat. A screenshot shows "BoE", which `Signs.lua` writes only for these two values. See check 3.1 of `mark-boe-gear`.
- That enchanting such a piece in the bag sends `BAG_UPDATE`. If not, it keeps its "BoE" until something else changes in the bags. See check 3.3 of `mark-boe-gear`.
- That fresh boss loot, which the group can still get for some hours, reads as bound. See check 3.3 of `mark-boe-gear`.
- That the prices of TradeSkillMaster in the price row are those of its own tooltip. **That it gives Baggregate prices is seen,** in two screenshots of v0.0.13-alpha from 2026-12-27, with combined and with separate bags. So it can read at least some links. Everything else about it was read in its program files, and the tests use a stand-in made from them. See check 6.2 of `add-tsm-prices`.
- That a sum is drawn further right in the same way at other heights of letters, with fewer coins and in other languages. See `GetMoneyString` above, check 4.2 of `space-price-row`, and checks 10.1 and 10.6 of `extend-gold-tracker` for our other windows.
- That `SetRoundLayoutToNearestPixel` keeps the thin line around the price row equally thick on all sides at every size, and that the numbers for `SetClampRectInsets` count in units of the frame. See check 4.3 of `space-price-row`.
- That `TSM_API.ToItemString` can read the link of an item with a random suffix, "of the ...". See task 6.3 of `add-tsm-prices`. The gold tracker depends on it too, see check 10.13 of `extend-gold-tracker`.
- Whether the client sends a click after a drag that ends on the same row, and whether a row that is taken away in the middle of a drag still gets its `OnDragStop`. Our code works either way. See check 10.2 of `extend-gold-tracker`.
- That the loot messages in a battleground can be read. The docs promise nothing for chat text, and nobody has recorded it. See check 10.11 of `extend-gold-tracker`.
- That return 14 of `C_Item.GetItemInfo` is 1 for an item that binds when picked up. The second value of the gold tracker leaves these at their vendor price because of it. See check 10.12 of `extend-gold-tracker`.
- That `GetHeight()` of a tooltip right after `Show()` already counts the lines that the client breaks. If not, a tooltip hangs at its first place, and the client pushes it over the window. See check 5.6 of `name-auction-prices`.
- That the game really hides the size of its tooltip after it has shown an enemy in a fight, and that our own windows never get hidden sizes from it. See "Hidden sizes and places" above, and check 5.11 of `name-auction-prices`.
- That a frame with only `EnableMouseMotion` leaves clicks and drags to the window below it. The rows of the list of loot and all that answers to pointing at "Auction" count on it. See check 5.4 of `name-auction-prices`, and check 10.3 of `extend-gold-tracker`.
- How far `GetServerTime()`, which we write with `date` in the time of the player's computer, is from the clock at the minimap. That one shows the time of the realm unless the player has changed it (client dump, `CVars.lua:1621`). See check 10.14 of `extend-gold-tracker`.
- That our column on the layer `BORDER` lies below the game's icon on a nameplate, and our sign on `OVERLAY` above it. See look 12.5 of `mark-gathering-nodes`.
- That the foot of the beam, 50 below the plate for herbs and 100 for veins, is at the ground. Plates were seen over a Copper Vein only. See look 12.5 of `mark-gathering-nodes`.
- The second line of the beam: that the own skill is told as others have measured it, also with a bonus, that the small arrow is the picture that we expect, and that a refusal comes with the words of `ERR_USE_LOCKED_WITH_SPELL_KNOWN_SI`. See look 9.1 of `add-skill-to-beam`.
- That the game's palette opens from our page and tells each color, and that a click beside it brings the old one back. See look 9.2 of `add-skill-to-beam`.
- That GatherMate2 answers beside Baggregate as described, and that the two corners of a map give the right yards. See look 9.5 of `add-skill-to-beam`.
- The arrow to the beam: that the game says of herbs and veins that they are behind the camera, that `SetClampedToScreen` holds a frame that hangs on a nameplate, that a node beside the screen keeps its plate, and that the turned picture of the arrow is not cut off. See look 9.3 of `add-skill-to-beam`.
- That a turned picture is not cut off, and that a frame with turned pictures keeps its shape while a `Scale` motion runs. See look 12.5 of `mark-gathering-nodes`.
- That the first of the two `LOOT_READY` of a herb already knows the source. Our code takes the number from the second one too. That a vein names itself as the source, not hidden, was seen on 2026-12-29. See look 12.8 of `mark-gathering-nodes`.
- That herbs out of a corpse have the creature as their source. If not, they still have spells of their own.
- That the end of one fishing line comes before the start of the next when the player casts again at once. If not, the bobber could count as a pool. See look 12.8 of `mark-gathering-nodes`.
- That the ground of the map is gone at alpha 0 while it is large, and that one step of the zoom draws it anew. See look 12.1 of `mark-gathering-nodes`.
- That a frame loses the mouse at once when its mouse is switched off below the pointer, so that no tooltip of the map stays. See look 12.4 of `mark-gathering-nodes`.
- That dots and rings of the radar lie on each other, also while the character runs and turns: the map turns by itself, and our rings follow `GetPlayerFacing()`. See look 12.3 of `mark-gathering-nodes`.
- What makes `MinimapCluster` protected, and whether the button with the name of the zone is so too. Then the small map could go on turning until the end of a fight, if `PLAYER_REGEN_DISABLED` comes after the lockdown.
- That the filter for the areas of quests reads as set right after `SetTracking`, and that its event comes for a filter too.

The client dump is `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`, folder `Resources/`, build 1.60.1 (71139), slightly older than the source above.

## Context

`UI.lua` already lays frames of ours over the slots of the game's bags, for the highlight (`highlight`, `ns.createOverlay`, `ns.drawOverlay`), and follows the bag windows through a hook on `UpdateContainerFrameAnchors`. `Bags.lua` reads the bags for the panel, but only the price and quality of each item. Nothing of ours knows quests, except `XP.lua`, which hears of `QUEST_TURNED_IN` for its amounts.

**How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** This file does not repeat it. What is known about the client, with its sources, is in [research.md](research.md) ("R"), and the numbers that never count as left over in [guard-list.md](guard-list.md). Client build 1.60.1 (71619). Nothing was run in the game.

CF, IB and Docs as in R. **Seen**, **reported** and **concluded** as there.

**Words:** a *sign* is the round picture on a slot. A *type* is one of the ten kinds of items. An item is *left over* if rule A (what stays after handing in), B (what starts a finished quest) or C (what came for a quest) says so and nothing speaks against it. The code says `leftover`.

## Goals / Non-Goals

**Goals:**
- Nothing is written to, hooked on or created in a window or a slot of the game.
- The type is worked out without the game, and so are the rules of what speaks against a mark, as far as they need no function of the game. Each can be tested.
- A wrong mark is worse than a missing one. Where the game does not say something for certain, there is no mark.
- One redraw for each frame, however many events come, and at most 2 ms for full bags.

**Non-Goals:**
- Knowing which quests a character can still do.
- Finding what older quests have left, except rule B.
- Serving the bank or other bag addons.

## Decisions

### Files

**1. Four new files, because `UI.lua` has room for one more local.**

| File | Does | In the TOC |
|---|---|---|
| `ItemTypes.lua` | `ns.getItemType(item)`: which of the ten types. No WoW API | after `Zones.lua` |
| `GuardList.lua` | `ns.guardList[itemID] = true` for the 864 numbers, and the credit line as a comment. Nothing else | after `ItemTypes.lua` |
| `Leftovers.lua` | The three rules, the noted items in `BaggregateCharacterDB`, the reading of the quest log. The only file that asks about quests, apart from the XP of a turn-in in `XP.lua`. Creates nothing visible | after `BagButton.lua` |
| `Signs.lua` | The signs, when they are drawn, the line in the tooltip, the words of the list on the options page, whether the switch is on | after `Leftovers.lua` |

`Bags.lua` stays the only file that reads what is in a slot and gets `ns.readSlot`. `UI.lua` hands out its list of bag windows as `ns.bagWindows`, a field and no local.
*Rejected:* a block in `UI.lua`. It would fit, but that file has over 2,000 lines, and `tests/highlight_test.lua` loads it without the rest.

### The dark layer

**2. The dark layer of the highlight gets the size of the glow, `GLOW_SIZE` times the width of the overlay, `CENTER` on `CENTER`.** So 39 by 39 on a slot of 37 (sheet, "Dark layer of the highlight, new size"). `ns.drawOverlay` works the size out at each call, not only for a slot that counts, and sets it for both glows and the dark layer. The white frame stays at the size of the overlay. The preview uses the same two functions and follows by itself.
This is group 1 and needs none of the rest.

### Reading

**3. `ns.readSlot(bag, slot)` in `Bags.lua`** returns nil for an empty slot, or a table:

```
itemID, link, name, quality, isBound     GetContainerItemInfo
classID, subclassID                      GetItemInfoInstant, returns 6 and 7
isWearable                               the same call, return 4, worked out only for class 4
isQuestItem, startsQuest                 GetContainerItemQuestInfo: isQuestItem and questID
```

- `quality` can be nil there, and `GetItemInfoInstant` can return nothing. Only if one of the two is missing, `C_Item.GetItemInfo(link)` is asked: only that call makes the client load the item, and then it answers with `GET_ITEM_INFO_RECEIVED`. Its return 3 serves as the quality if the slot has none.
- Return 4 names the place where an item is worn. The item cannot be worn if that text is empty or begins with `INVTYPE_NON_EQUIP`. The place is the same for every character, so plate in a mage's bag is still armor.
- What the game does not tell stays nil in the table. The caller decides what follows.
- The scan for the panel does not change. It asks for a price, this one does not.
*Rejected:* one scan for both. The panel is often closed while signs are needed, and the keyring belongs to the signs only.

**4. `ns.getItemType(item)`** takes that table and returns `"key"`, `"quest"`, `"weapon"`, `"armor"`, `"usable"`, `"material"`, `"recipe"`, `"bag"`, `"junk"` or `"other"`, or nil while class or quality is nil. First match wins:

| Type | When |
|---|---|
| key | class 13 |
| quest | `isQuestItem`, `startsQuest`, or class 12 |
| weapon | class 2 or 6 |
| armor | class 4 and `isWearable` |
| usable | class 0, or class 4 and not `isWearable` |
| material | class 5 or 7, or class 15 with subclass 1 |
| recipe | class 9 |
| bag | class 1 or 11 |
| junk | class 15, subclass 0, quality Poor |
| other | everything else |

The numbers stand in a table of the file with their names and the source (`Resources/LuaEnum.lua:4653`), because `Enum` belongs to the game. Left over items are not known here: `Signs.lua` asks for them first, so that a finished starter of any type gets the check (assumption 27).

### Signs

**5. One sign is a plain frame with four pictures,** made by `ns.createSign(parent)` and set by `ns.drawSign(sign, kind, quality, isShaded)`. `kind` is one of the ten types or `"leftover"`. Layers, sizes, places, colors and pictures: sheet, "One sign" and "The pictures". They stand in one table by kind.
- `drawSign` sets every part each time, because signs are reused: picture, texture coordinates, tint, size, place, ring, disc, shade. The coordinates and the tint are the easy ones to forget: only the vial is mirrored, only the key is a file, only the check is black.
- The mirrored vial: `C_Texture.GetAtlasInfo`, then `SetTexture(info.file or info.filename)` and `SetTexCoord` with left and right swapped, as `Blizzard_SharedXML/NineSlice.lua:237-259` does with a piece of a border. If the game returns nothing for the atlas, `SetAtlas` without mirroring.
- The color of the ring is asked for at every drawing, white if the game names none. It is multiplied for Poor and Common.
- `ns.placeSign(sign, slot)` sets the place (`TOPRIGHT` on `TOPRIGHT`) and then the level, that of the slot plus 4. The overlay of the highlight has plus 5.
- Type `Frame`, no mouse, no script, as the skill wants it for overlays. So a click, a drag and the pointer go through to the slot, and the controller passes over it.

**6. A sign is created on `UIParent` and then given to the bag window with `SetParent`,** each time it is drawn, before place and level. All reasons are in "Window" of the skill `wow-addon-coding`: a child of the window is raised with it, a new parent changes the level, and creating a frame inside an open bag window runs a hook of the controller navigation that is refused in a fight. Signs are kept in a list and used from the first on, like the overlays, so there are never more than the slots that were open at once.
Buttons are asked for at every redraw and never stored. A slot counts only if its button is visible and has a place (`GetLeft`), as in `highlight`.

**7. When signs are drawn.** `ns.redrawSigns()` asks for one redraw on the next frame. Asking again before that changes nothing. When the frame comes, nothing is read or drawn if no window of `ns.bagWindows` is visible or the switch is off.

| Moment | What happens |
|---|---|
| `UpdateContainerFrameAnchors` has run (a hook of its own, set while the file loads) | At once: hide the signs whose window is not visible. Then ask for a redraw, and listen or stop listening to the events below |
| `BAG_UPDATE`, `INVENTORY_SEARCH_UPDATE` | Redraw. Only listened to while a bag window is visible |
| `GET_ITEM_INFO_RECEIVED` with success, for an item whose type or quality was missing | Redraw. Listened to in the same way. Two sets of item IDs as in `Bags.lua` ("Items that are still loading" in the skill), so that it can neither be missed nor run forever |
| `ItemButtonUtil.Event.ItemContextChanged` | Redraw. The bank, enchanting, feeding |
| `ColorManager.OnColorDataUpdated` | Redraw |
| `UI.TopLevelParentShown` | On the next frame the same as after a layout. Separate bags do not lay out when the interface comes back, and whether they count as visible at the event itself is not known |
| The quest log or what is left over has changed (decision 13) | Redraw |
| The switch | Off: hide all at once. On: draw at once, not on the next frame |

- Signs of a closed window are hidden at once because its slots belong to other items when it opens again. Without that the old ones would be there for one frame. A window that opens has none for one frame.
- Signs of a window that stays open are not hidden before the redraw, so they do not blink.
- `BAG_UPDATE` alone, not `BAG_UPDATE_DELAYED` (skill, "Events"). A looted item can read as an empty slot at first. The game sends the event again when it knows more (R, "Reading the type").
- The keyring is one of the windows. It is ID -1, and `ns.readSlot` takes that as it is.
*Rejected:* calling this from `followBags` in `UI.lua`. It decides about the panel, and `tests/highlight_test.lua` loads `UI.lua` without this file.

**8. A sign is shaded while the game's own dark picture is shown on its slot:** `button.ItemContextOverlay:IsShown()`, read in the redraw. The game shows the same picture for the search and for the bank, enchanting and feeding (IB`Shared/ItemButtonTemplate.lua:49-51, 79-105`), and it has set it by the next frame. Reading a field of a slot is allowed, writing is not. For our highlight the sign needs nothing: the dark layer lies above it.
*Rejected:* `isFiltered` of the item for the search and the picture for the rest. Two answers to one question.

**9. The limit for one redraw: 2 ms with 128 filled slots,** the target that the skill names for a full refresh. The first opening after a login may take 10 ms, because the frames are made then.
- **Counted by a test,** which the coder can do: per redraw at most three questions to the game for a filled slot (`GetContainerItemInfo`, `GetContainerItemQuestInfo`, `GetItemInfoInstant`), a fourth only for a missing type or quality, one for an empty one. What an item costs that is noted or starts a quest comes on top. The quest log is read at most once, and not at all if no item needs it. The second redraw creates nothing. Twenty events in one frame are one redraw. Opening six separate bags in one frame is one redraw.
- **Measured by the owner,** check 8.6: the client measures every addon by itself, `C_AddOnProfiler.GetAddOnMetric` with `LastTime`, "Total time in the most recent tick", in milliseconds (Docs`AddOnProfilerDocumentation.lua:45`, `AddOnProfilerConstantsDocumentation.lua:29`). With the bag panel switched off, so that only the signs count.
- **If it is above 2 ms:** first set only what has changed, by keeping in our own table what each sign shows. Only then think of tracking single slots.
*Rejected:* a counter with `debugprofilestop()` in the addon. It would stay in there for one check.

### The switch

**10. `BaggregateDB.itemSigns` is `false` while signs are off. Missing, and anything else, means on.** `ns.areSignsOn()` in `Signs.lua` is the only place that reads it. On the page it is an `addSwitch` between "Open with the bags" and "Item highlight" (sheet, "The switch"). `ns.switchSigns(isOn)` in the same file writes it, nil for on, and draws at once. The box and `page.OnDefault` call it.
- Its place moves every row below by 35 without a number to change: `takeRoom` hands the places out.
- **The list in the tooltip** is a text from `ns.getSignLegend()`, given as a function, so that it is made when it is shown. Pictures with `CreateAtlasMarkup`, the key with `CreateTextureMarkup` (`Blizzard_SharedXMLBase/TextureUtil.lua:289, 263`), 14 by 14. The words are in the sheet, white as in the mockup (`color:WrapTextInColorCode`). A picture in a text cannot be mirrored for certain, so the vial there stands the other way round (assumption 20).
- **The preview:** each of the six slots gets a sign with `ns.createSign` and `ns.placeSign`, and its overlay the level of the slot plus 5, as in the bags: `ns.OVERLAY_RAISE`, which `UI.lua` hands out. Before this change the overlay had no level of its own. Which sign: a new field in `SLOTS`.
- Until group 5 the list has ten lines and the third slot of the preview has the "!", because no item has a check before that.

### What is left over

**11. Rule A: an item is noted at the moment the quest leaves the log, and shown only while the game counts the quest as done.**

```
BaggregateCharacterDB.leftovers = { [itemID] = { quest = number, title = text, left = number, isHandedOut = true } }
```

`isHandedOut` is there only for rule C.

| Moment | What happens |
|---|---|
| `QUEST_PROGRESS` | Keep in memory for `GetQuestID()`: the title (`GetTitleText()`) and the item ID of each required item (`GetQuestItemInfo("required", i)`, return 6, only up to `GetNumQuestItems()`, because the game raises an error beyond). Nothing for a quest that is repeatable, or of which the game does not say that it is not: `HaveQuestData` is false, `C_QuestLog.IsRepeatableQuest`, it is flagged as completed already, or `C_QuestLog.GetInfo` names no `frequency` or another than 0 |
| `QUEST_TURNED_IN` or `QUEST_REMOVED`, whichever comes first for this quest | Note every kept item that the character has, that has class 12 and bind type 4, no use (`C_Item.GetItemSpell` returns nothing), and is not on the guard list. `left` is the number now. Then forget what was kept, so that the second event finds nothing. At `QUEST_REMOVED` of a quest that is not flagged, an item that is noted already stays as it is: this one may be abandoned |
| `BAG_UPDATE`, once per frame, only listened to while something is noted | Tidy up: more than `left`, or none: forget the item. Fewer: `left` is that number. Until the game has settled after a loading screen, only what was noted since then. For the rest see below |
| `QUEST_ACCEPTED` | Forget what was noted for this quest. It is not done after all |
| `PLAYER_ENTERING_WORLD` | Look every half second, and at `BAG_UPDATE`, until the game has settled. As long as there is nothing at all in the bags, and something noted is missing or a quest has a link (decision 16), they are not there yet, and nothing follows from it |
| The first look that finds the bags there | The five seconds begin. Keep the number of each noted item in the bags. Forget an item that has become more than `left`, or of which some is gone, also with the bank, if a quest has come into the log or something was looted since the loading screen |
| Each look after that | More of an item in the bags than at the look before, or more than `left` with the bank: forget it for good |
| `PLAYER_LEAVING_WORLD` before the game has settled | Forget each item of which some was gone at the last look, also with the bank |
| Five seconds after the first look that found the bags, or a minute after `PLAYER_ENTERING_WORLD` | The game has settled. One last look of that kind, then tidy up, and forget what was noted before the loading screen and belongs to a quest that is not flagged as completed: it was abandoned |

- **No required item is read at `QUEST_COMPLETE`** (corrected while building). A quest that takes something always shows `QUEST_PROGRESS` first, as in the recording. One that takes nothing comes straight to `QUEST_COMPLETE`, and nobody has recorded what `GetNumQuestItems()` says then. If it still tells the items of the window before, they would be noted for the wrong quest. Rule C reads the title and the usable item there.
- **Nothing waits for an event after the turn-in.** In the recording `QUEST_TURNED_IN` came while all copies were still there, 0.14 s before they were taken. So `left` is too high at first and falls with the next `BAG_UPDATE`, to nothing if the quest took all. If `QUEST_TURNED_IN` is late or missing, `QUEST_REMOVED` does the same, after the copies are gone.
- **No wrong check in between:** the flag was still false at `QUEST_TURNED_IN` and is reported to be set by `QUEST_REMOVED`. It is asked at every drawing, `C_QuestLog.IsQuestFlaggedCompleted(quest)`. So a late flag and an abandoned quest need no code of their own, and `/reload` right after the turn-in loses nothing.
- The number is `C_Item.GetItemCount(itemID, true)`, with the bank, so that putting something there is no change. If the client does not know the bank, the item is forgotten when it goes there, and no wrong check follows.
- Tidying also runs while the bags are closed. Otherwise one left over piece could be destroyed and a new one handed out, and the number would be the same.
- **The time after a loading screen counts too** (added after `bughunter`, and corrected after its second look). At first nothing was followed there, so one left over piece could be destroyed and a new one handed out in that time, and it kept its check. The same went for pieces of a new quest if the old one took its items in the moment of the loading screen: `left` was still the number before that.
  - **Why the bags have to be there first:** right after `PLAYER_ENTERING_WORLD` the client has none of the character's items, and then it loads all of them in one frame, 0.2 to 2.6 seconds later in the recordings (R, "After a loading screen"). So what appears in that frame is old, and what rises after it is new. Whether they are there is asked in the bags, because nothing tells it for certain. It only matters while something noted is missing, or for a link: the quest log comes with the bags, and a link whose quest is not in the log is deleted at the end.
  - **Why the five seconds begin there** and not at `PLAYER_ENTERING_WORLD`: on a slow computer or with a slow server the bags could be there later than that, and every note would be lost for good.
  - **Why not at `LOADING_SCREEN_DISABLED`:** in all three recordings that event comes with the bags or before them, never after them. So the first look that finds the bags is the later and safer of the two, also when the server is what is slow, and one event less is needed. Before that event no timer runs, so there is no look either.
  - **Why a quest that leaves the log does not count** among what may have brought an item, unlike in decision 16: a quest that is handed in and teleports the character leaves the log during the loading screen. Every older note was lost by that.
  - What may be lost, always of single items: an item that goes into the bank and comes out again in this time. One of which the quest has taken some in the moment of the loading screen, if then a quest is accepted or something looted before the bags are there, or if a second loading screen begins before the game has settled. And everything noted that is not there, if the bags stay empty for a minute.
  - What stays open: the old quest takes its items in the moment of the loading screen, and new ones are there already at the first look, without a quest or loot. That can happen during the whole loading screen, until the bags are there, and for up to half a second more. `bughunter` expects it practically never.
*Rejected:* counting everything as new that appears after an accepted quest or loot. If that happens before the bags are there, all notes are lost.
- A table that is damaged counts as empty, an entry without number, title or quest is dropped. `v0.0.8-alpha` leaves the field as it is.
*Rejected:* waiting for `BAG_UPDATE_DELAYED` after the quest is gone, as the first research had it. In the recording it comes before `QUEST_REMOVED`, and a later one came only because of the reward.
*Rejected:* a list of quests that are waiting for their flag.

**12. Rule B needs nothing noted.** `item.startsQuest` is there, the item is bound, the quest is flagged as completed, is not in the log again (`C_QuestLog.IsOnQuest`) and is not repeatable. The last one and the title are known only if `HaveQuestData(quest)` is true. If not, ask for the data (decision 13) and show nothing until it is there.

**13. What the quests in the log still ask for, and how the gap is closed.** An empty list of objectives has three reasons (R, "What a quest in the log still asks for"), and a failed quest is a fourth. For each quest in the log, first match wins:

| What the game says | What it means | Then |
|---|---|---|
| A loading screen is on, or the game has not settled after it (decision 11) | Nothing is certain. The client then has no rows for any quest, and says that it has the data | No check on anything |
| `HaveQuestData` is false | **Not loaded yet** | No check on anything. Ask once per login with `C_QuestLog.RequestLoadQuestByID`, and look again at `QUEST_DATA_LOAD_RESULT` and `QUEST_LOG_UPDATE` |
| It is false, and the answer to our question was "no success" | The game cannot describe this quest | Counts as one that asks for nothing (assumption 7) |
| `GetQuestObjectives` or `GetInfo` returns nothing at all, fewer rows than `C_QuestLog.GetNumQuestObjectives`, a row without a text, one with a text but without a type, or one of the type `item` that has no name yet: no letter but an `x`, without the words of `OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION`. Or `GetQuestLogSpecialItemInfo` has a picture but no link | Loaded in part | No check on anything |
| No rows, and `C_QuestLog.IsFailed` | It had some and has lost them (reported) | No check on anything |
| No rows, and the number is 0 | **Has none,** about every fourth quest | Asks for nothing. The others decide |
| Rows | Asks for what they say | An item whose name is part of any of these texts has no check |

- **An item that a quest in the log offers for use never has a check,** under any rule, also if no goal names it: `GetQuestLogSpecialItemInfo` of its place in the log, compared by item ID. The same holds for one that a quest in the log has handed out (decision 16).
- **A goal has a name if it has a letter** (corrected while building): a Latin one but the `x`, or a character that begins with one of the bytes 208 to 225 or 228 to 237, which are Cyrillic, Chinese, Korean and others. First it was the other way round, a list of the signs that can stand around a count, and `: (3)` in every language and `：0/8`, `：(3)` and `：（3）` in both Chinese ones counted as names. Now a sign that nobody has thought of leads to no check instead of a wrong one. The forms are from `QUEST_ITEMS_NEEDED`, `QUEST_ITEMS_NEEDED_NOPROGRESS`, `QUEST_INTERMEDIATE_ITEMS_NEEDED` and `ERR_QUEST_ADD_ITEM_SII` in all eleven files of `GlobalStrings/`. Which of them the client uses for a goal is recorded only for the first, in English.
- A row with an empty text is passed over: some quests have such rows for good (reported), and waiting for them would never end.
- The name is looked for as a plain text, in rows of every type. Too much is found that way ("Wolf Meat" in "Tough Wolf Meat"), never too little.
- **What it costs:** for five seconds after a loading screen a left over item shows the "!", and while a quest is still loading too. If a quest had objectives and the client named none without a reason from this table, an item could have a wrong check until the next `QUEST_LOG_UPDATE`. That is not reported by anyone, and the guard list is asked before.
- The log is read when an item needs it, and kept until `QUEST_LOG_UPDATE`, `QUEST_ACCEPTED`, `QUEST_REMOVED`, `QUEST_DATA_LOAD_RESULT` or a loading screen says that it is old. Those events also call `ns.redrawSigns()`. `C_QuestLog.GetInfo(i)` for `i` up to `C_QuestLog.GetNumQuestLogEntries()`, without the headings. Quests below a closed heading are in there (recorded).
- Two loading screens in a row: the time counts from the later one.
*Rejected:* no check while any quest has no objectives, as the first research had it. With a delivery in the log, which is every fourth quest, there would never be a check.
*Rejected:* waiting for `QUEST_LOG_UPDATE` after a loading screen. It came with the bags in all three recordings, but that it always does is not known. Five seconds end by themselves.

**14. `ns.getLeftover(item)`** gives the answer for a slot, nil or `{ kind, title }`, `kind` being `"surplus"`, `"starter"` or `"handedOut"`. In this order:

1. On the guard list: nil.
2. It starts a quest: rule B decides alone. If that quest is not done, nil, whatever is noted (assumption 33).
3. Not noted, or the noted quest is not flagged as completed, or more of it there than `left`: nil.
4. The table of decision 13, with the name and the ID of the item: nil if it is wanted, offered for use, handed out by a quest in the log or by two quests, or not certain. This is last, so that the log is read only for the few items that get here. Rule B asks it too.

**The guard list comes first because it knows about quests that the player has not met.** The log only knows those that are accepted. The list, how it was counted and why it has 864 numbers in two groups, for items that several quests name and for those that start a daily or weekly quest: [guard-list.md](guard-list.md). One list for all three rules: an item that two quests name is not safe under any of them.
*Rejected:* a list for each rule. Three questions and the same answer, and an item can fall under two rules.
*Rejected:* leaving a pair of quests out if they have the same title, or if no race can do both. That needs a judgement about each pair, and a wrong one costs the player a quest.

**15. The line in the tooltip:** `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, func)` (`Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:199`), once, while `Signs.lua` loads. The game calls `func` for every tooltip of an item, so it leaves at once unless all of this holds: the switch is on, the tooltip is `GameTooltip`, `tooltip:GetProcessingTooltipInfo()` has the `getterName` `"GetBagItem"`, and the first of its `getterArgs` is a bag from -1 to 5. The two are bag and slot (`:499-502, 543`). Then `ns.getLeftover(ns.readSlot(bag, slot))` and the texts of the sheet.
- This is the way that the game offers to addons. It keeps such calls apart from its own (`:149, 181-193`). Nothing is hooked and the slot is not touched.
- The game builds the tooltip anew several times a second while the mouse is on an item. So the function creates nothing and asks for one slot only.
- It also works in bag addons that show their items with the game's function (assumption 15).
*Rejected:* a hook on `GameTooltip`. *Rejected:* finding the slot through the owner of the tooltip, which can be any frame.

**16. Rule C: two links between an item and its quest.** Both only for quests of which decision 11 has kept something at the turn-in, and **nothing is noted through either of them that is not class 12 with bind type 4,** as in rule A. If the game does not know that at the turn-in, nothing is noted.

| Link | How | Certain because |
|---|---|---|
| The usable item of the quest | At `QUEST_PROGRESS` and `QUEST_COMPLETE`, while the quest is in the log: `GetQuestLogSpecialItemInfo(C_QuestLog.GetLogIndexForQuestID(quest))`, the first return is a link. Kept in memory with the rest. Ask only if the index is not nil | The game says so |
| Handed out at Accept | A hook on the global function `AcceptQuest` notes `GetQuestID()` and what is in the bags. One second after `QUEST_ACCEPTED` of this quest: each class 12 item in the bags that was not there belongs to it | Only if nothing else has happened that can bring an item, from five seconds before the click until then, and the bank has none of the item (`GetItemCount` with and without it). Otherwise nothing is linked |

The second link has to last until the turn-in, which can be days later: `BaggregateCharacterDB.handedOut = { [itemID] = questID }`, or 0 for an item that two quests have handed out. A link goes at `QUEST_REMOVED` of that quest, after it was used, and, once the game has settled after a login, if the quest is not in the log.
At the turn-in every linked item that the character has and that is not on the guard list is noted as in decision 11, with `isHandedOut`. If rule A has noted the same item, rule A stays: "Left over from" is the more exact word. Everything from there on is decisions 11, 13 and 14.
- **Why the bind type is asked** (added after `bughunter`): a trade, the mail and a purchase have no event that we listen to. Before, a class 12 item that came that way in the second around Accept, such as a Darkmoon card, was linked to the quest and had the check after it. That is no quest item in the sense of assumption 9. What can be traded or sent is not bound to a quest. It is asked where items are noted and not where they are linked, because the link has a second duty, see below: 282 of the 560 items that start a quest are class 12 and only bound on pickup, and other quests hand some of them out.
- **What is left** and accepted, number 1 of the assumptions: an item that is bound to a quest and comes from talking to somebody, from a spell or from a roll in the second around Accept, or in another way without an event.
- **What can bring an item** (added while building): another quest that comes into the log or leaves it, another click on Accept, loot (`LOOT_READY`; in the recordings an item is there up to a second later) and a loading screen. "Exactly one quest since the click" was not enough: the item of a quest that was accepted right before could be late and would then belong to the wrong one. Five seconds is a guess on the safe side. The price: whoever accepts quests one after the other, or a new one right after handing in, gets this link only for a quest with five quiet seconds before it. The first link does not depend on that.
- `GetQuestID()` knows the quest at `QUEST_DETAIL` (recorded, W `quest.lua:99-103`, and `Blizzard_UIPanels_Game/Mainline/QuestFrame.lua:48`). A click that the game refuses, for example with full bags, counts for five seconds.
- **While the quest is in the log, the link also keeps the check away** (added while building), because the quest still needs the item, whatever another one has left.
- **If a second quest hands out an item that has a link, the link becomes 0** (corrected after `bughunter`): it belongs to several quests, and the game never says which has which piece. It never has a check again on this character, whatever the rule. The 0 is saved, stays after a login and stays when both quests are gone. First the link was only deleted. Then the item had the check as soon as the second quest was handed in, if that one asked for it too or offered it for use, although the first one was still in the log. An item that was simply there before has no link and gets none.
- The comparison works whether the item arrives before or after `QUEST_ACCEPTED`. Nobody has recorded that order.
- `hooksecurefunc` leaves `AcceptQuest` as it is. Quests that begin with `AcknowledgeAutoAcceptQuest` or `ConfirmAcceptQuest` have no link (assumption 8).
*Rejected:* the list of items that the game would destroy when a quest is abandoned. It needs `SetAbandonQuest()`, and with the game's question open, its Yes could then drop another quest.
*Rejected:* linking by the name of the item in the text of the quest.

### The game's own windows

**17. What this change may never do,** as in the skill, and tested in `tests/signs_test.lua` with windows and slots that stop the test at a written field, a hook, a script or a frame created in them:
- no hook on, no script on and no write to a bag window or a slot
- no frame created inside a bag window: on `UIParent` first, then `SetParent`
- no sign that takes the mouse
- nothing of the game anchored to a sign

Two functions of the game are hooked, `UpdateContainerFrameAnchors` as before and `AcceptQuest`. Neither is a method of a bag window.

## What meets

| What meets | What holds |
|---|---|
| Left over, and one of the ten types | The check. Without it, it would be the "!", or the key |
| Left over from one quest, starts another that is not done | "!" |
| Noted for a quest, and starts a finished one | The check, and only the line about the quest that it starts |
| Asked for by the quest and handed out by it | Rule A: "Left over from". With a use, rule C |
| Left over, and on the guard list | "!" |
| Left over, and a quest in the log asks for it, offers it for use or has handed it out | "!" until that quest is gone, then the check |
| Handed out by one quest, and then by a second one | "!" for good, also after both are done, and if a third one leaves some of it |
| Handed out at Accept, and not bound to a quest | Its usual sign after the quest. While the quest is in the log, no check for another reason either |
| Starts a daily or weekly quest that is done | "!", as long as our data knows that quest |
| That quest is handed in too, with some left | Noted anew, for the later quest |
| That quest is abandoned, also after a look at its window for handing in | The check again, for the earlier quest |
| Left over, and only a delivery in the log | The check |
| Left over, and the log is not certain | "!" , nothing is forgotten |
| The number grows while the bags are closed | Forgotten |
| The number grows within five seconds after a login | Forgotten |
| It falls in that time and grows again, also to the same number, and also with a second loading screen in between | Forgotten |
| It only appears in that time, because the game has loaded the bags | Noted as before |
| The bags are there only ten seconds after the login | Noted as before, and links stay. The check comes five seconds after that |
| A quest is handed in and teleports the character | All older notes stay, and what this quest leaves has the check |
| Handed in while the switch is off | Noted |
| `/reload` between the turn-in and the flag | Noted already. The check comes when the flag is there |
| `QUEST_REMOVED` first, `QUEST_TURNED_IN` a minute later | The second one finds nothing kept |
| The game darkens the slot, and the player points at a row that counts it | Glow over a dark sign |
| The game darkens the slot, and so does the highlight | Both. The sign is hardly to be seen, like its slot |
| The type is known, the quality is not, or the other way round | No sign, and the game is asked to load the item |
| A redraw is asked for, and the bags close in the same frame | Nothing is drawn |
| The bags close and open again in one frame | The signs are hidden and drawn anew once, on the next frame |
| The bags are open during a loading screen | The signs stay, the check changes to "!" for five seconds |

## Tests

There are 13 tests now. New: `tests/item_types_test.lua` (decision 4), `tests/signs_test.lua` (5 to 10, 15, 17), `tests/leftovers_test.lua` (11 to 14, 16). What changes in the others:

| Test | What changes |
|---|---|
| `tests/highlight_test.lua` | The dark layer: 39 by 39 in the middle, instead of all points of the overlay. Tried in a throwaway copy: no other test notices, so `tests/options_test.lua` gets a check of its own |
| `tests/options_test.lua` | One row more, every place below it plus 35, the heading "Bags and Bag Panel", signs in the preview, `itemSigns` with the defaults |
| `tests/bags_test.lua` | Cases for `ns.readSlot`. Those for the scan stay as they are |
| `tests/panel_test.lua`, `tests/button_test.lua`, `tests/options_test.lua` | Their `hooksecurefunc` keeps one function. It has to keep a list by name now |
| All tests that load the files of the TOC | Stand-ins for the names below, from `tests/own_frames.lua`. A finder that goes through all frames may meet a sign |

**A stand-in must not be kinder than the client.** The quest log of `tests/leftovers_test.lua` answers as R says: no rows and "has data" for every quest between leaving and entering a world, the events of a turn-in in the recorded order and distance, and in the two other orders that are reported.

## Functions of the game that are new here

| What | Source |
|---|---|
| `C_Item.GetItemInfoInstant`, `GetItemSpell`, `GetItemCount(item, includeBank)`, `GetItemClassInfo` | Docs`ItemDocumentation.lua:659, 970, 451, 404`. Returns 4, 6 and 7 of the first: `:674, 676, 677`. Returns 12 and 14 of `GetItemInfo`: `:649, 651` |
| `INVTYPE_NON_EQUIP`, `INVTYPE_NON_EQUIP_IGNORE`, two texts that return 4 can have | `GlobalStrings/enUS.lua:12626, 12627` in Dump's folder |
| `Enum.ItemClass` | `LuaEnum.lua:4653` in Dump's folder |
| `C_Container.GetContainerItemQuestInfo` | Docs`ContainerDocumentation.lua:281, 817` |
| `INVENTORY_SEARCH_UPDATE` | same file, `:715` |
| `button.ItemContextOverlay` | IB`Shared/ItemButtonTemplate.xml:40`, `ItemButtonTemplate.lua:96-105` in the same folder. Only read |
| `ItemButtonUtil.RegisterCallback(event, func, owner)`, `ItemButtonUtil.Event.ItemContextChanged` | `Blizzard_FrameXMLUtil/ItemUtil.lua:59-69`, made from the same mixin as `EventRegistry`, used in IB`Shared/ItemButtonTemplate.lua:27` |
| `C_Texture.GetAtlasInfo` | Docs`TextureUtilsDocumentation.lua:75, 207-222` |
| `CreateTextureMarkup` | `Blizzard_SharedXMLBase/TextureUtil.lua:263` |
| `color:WrapTextInColorCode(text)` | `Blizzard_SharedXMLBase/Color.lua:68` |
| `TooltipDataProcessor.AddTooltipPostCall`, `tooltip:GetProcessingTooltipInfo()` | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:199, 397`; the fields `:499-502`, `"GetBagItem"` `:543` |
| `HaveQuestData(questID)` | Not in the docs. `GlobalAPI.lua:6025` of the client dump, used in `Blizzard_GameTooltip/Mainline/GameTooltip.lua:643` |
| `C_QuestLog.GetNumQuestLogEntries`, `GetInfo`, `GetLogIndexForQuestID`, `GetQuestObjectives`, `GetNumQuestObjectives`, `IsQuestFlaggedCompleted`, `IsRepeatableQuest`, `IsOnQuest`, `GetTitleForQuestID`, `RequestLoadQuestByID`, `IsFailed` | Docs`QuestLogDocumentation.lua:303, 191, 206, 477, 313, 916, 1036, 825, 668, 1219, 764` |
| `Enum.ItemBind`, `Enum.QuestFrequency`, `Enum.TooltipDataType` | `LuaEnum.lua:4641, 6700, 7780` in Dump's folder |
| `OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION`, "%s (Optional)" | `GlobalStrings/enUS.lua:15198` in Dump's folder |
| `QUEST_ACCEPTED`, `QUEST_COMPLETE`, `QUEST_DATA_LOAD_RESULT`, `QUEST_LOG_UPDATE`, `QUEST_REMOVED` | same file, from `:1312` on. `QUEST_PROGRESS`: Docs`QuestOfferDocumentation.lua:97` |
| `GetQuestID()`, `GetNumQuestItems()`, `GetQuestItemInfo("required", i)`, `GetTitleText()` | Not in the docs. Recorded, see R |
| `GetQuestLogSpecialItemInfo(logIndex)`, `AcceptQuest()` | Not in the docs. `Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerShared.lua:53`, `Blizzard_UIPanels_Game/Mainline/QuestFrame.lua:646`. The first returns link and picture first |
| `LOOT_READY` | Docs`LootDocumentation.lua:231`. Recorded, W `quest.lua:943-993` |
| `C_AddOnProfiler.GetAddOnMetric` | Docs`AddOnProfilerDocumentation.lua:45`. Only typed by the owner, not in the code |
| Pictures and words | Sheet |

None of the functions for items and slots returned a hidden value in a fight (R), and the docs mark none, so there are no guards against hidden values.

## Where this departs from the project skills

| Rule | Here |
|---|---|
| Only `Bags.lua` handles bag events | `Signs.lua` and `Leftovers.lua` listen to `BAG_UPDATE` too, each for its own question. What is in a slot is still read by `Bags.lua` alone |
| Take the quality from `C_Item.GetItemInfo` | For a sign the quality of the slot is enough. `GetItemInfo` is asked if it or the type is missing. No price is needed |
| A setting has a row with room on the page | The page is full now (assumption 2) |

`wow-addon-coding` gets the first two as rules.

## Risks / Trade-offs

- [A needed item gets the check] → Guard list first, then the log, then softer words for rule C. The rest is assumption 1 and the last sentence of assumption 10. A report about such an item is a serious finding: its number goes onto the list by hand at once.
- [`isQuestItem` covers less or more than expected, or an item no longer names the quest that it starts once that is done] → Check 8.1. In the second case rule B marks nothing and has to be thought about again. Nothing wrong is shown.
- [A quest takes every surplus copy on this server] → Then rule A has nothing to do. Check 8.8.
- [`GetItemCount` with the bank says less than there is right after a login] → Only the bags are followed until five seconds after they are there. If that is too short, an item is forgotten, and no wrong check follows.
- [`GetQuestItemInfo` has no item ID in some quest] → That item is passed over.
- [The frames of the first opening take too long in a fight] → They are 128 plain frames with four pictures. Check 8.6 looks at it.
- [The vial, the leaf or the backpack look rough] → Sheet, "To look at in the game", names other pictures.
- [Another addon puts a frame of its own above the slot] → Accepted. Which one is on top depends on its level.
- [The list on the options page is higher than the room above the row] → Check 8.7. The client keeps a tooltip on the screen.
- [The data of the list lacks a quest] → It holds what players' games have seen up to 2026-12-25. Count anew before a release that comes much later.

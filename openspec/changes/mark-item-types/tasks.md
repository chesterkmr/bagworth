"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md), "R" is [research.md](research.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them, and new files into `Baggregate.toc` in the task that creates them (decision 1).

**Order.** Each group from 1 to 7 is one coder run and ends with an addon that works and with all checks passing. No group waits for a check in the game.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 The dark layer up to the edge | nothing. Can go out alone | no bright line in the darkened bags |
| 2 Reading the type | nothing | nothing yet |
| 3 Signs on the slots | 2 | the ten signs, always on |
| 4 The switch, the preview and the list | 3 | a way to switch them off, and what they mean |
| 5 Left over: rules A and B | 4 | the check and its line in the tooltip |
| 6 Left over: rule C | 5 | the check on what came for a quest |
| 7 Documentation | 6 | |
| 8 Checks in the game | 7. Only 8.1 can be done at any time | |

Groups 2 to 7 belong into one version.

## 1. The dark layer up to the edge

- [x] 1.1 Give the dark layer the size and place of decision 2 in `ns.createOverlay` and `ns.drawOverlay`. No new local at the top level of `UI.lua`. Verify all checks pass; `tests/highlight_test.lua` and, new there, `tests/options_test.lua` expect 39 by 39 on a slot of 37, `CENTER` on `CENTER`, in every look, also for an overlay that had another size before; and no other expected value changes
- [x] 1.2 `CHANGELOG.md`: a new section at the top, `## v0.0.9-alpha (unreleased)`, with one line for players: the darkening of the item highlight now covers the gold frame of quest items and the light of new items. Verify the section of v0.0.8-alpha is unchanged

## 2. Reading the type

- [x] 2.1 `ItemTypes.lua` with `ns.getItemType(item)` (decision 4), free of WoW globals, and `tests/item_types_test.lua`, which loads it as `tests/summary_test.lua` loads `Summary.lua`. Verify all checks pass, and the test covers:
  - every row of the table in the spec, "A sign on every item", with the class and subclass of each example in R, "Reading the type"
  - each neighbour in the order: a key that is a quest item, a key that starts a quest, a sword that is a quest item, a recipe that starts a quest
  - "Gray sword", a gray potion, gray cloth, 15/0 in Poor and in Common, 15/1 in Poor
  - class 4 that can be worn and that cannot
  - class nil, quality nil, both nil: nil. A class that nobody knows: "other"
- [x] 2.2 `ns.readSlot(bag, slot)` in `Bags.lua` (decision 3). Verify all checks pass, the cases of today in `tests/bags_test.lua` are unchanged, and new ones cover: an empty slot, every field, the keyring as bag -1, a quality that only `GetItemInfo` knows, one that nobody knows yet, `GetItemInfoInstant` with no answer, what can be worn (an empty place, both `INVTYPE_NON_EQUIP...` texts, a real place, a ring, a trinket, and nothing for any class but 4), and that no price is asked for

## 3. Signs on the slots

- [x] 3.1 `Signs.lua` with `ns.createSign`, `ns.placeSign` and `ns.drawSign` (decision 5), and the new `tests/signs_test.lua`. Verify all checks pass, and the test covers every number of sheet "One sign" and "The pictures" for the ten types and the check: size, place, layer, color, texture coordinates; the narrow and the wide ring; the vial mirrored, and not mirrored when the game has no data for it; a quality without a color; and a sign that is drawn as each kind after each other kind, with nothing left over from the one before
- [x] 3.2 Signs in the bags (decisions 6 to 8). `ns.bagWindows` in `UI.lua` beside `ns.panel`. Tests that keep one hooked function keep a list by name now ("Tests" in `design.md`). Verify all checks pass, and `tests/signs_test.lua` covers:
  - all scenarios of "Signs follow the bags": moved, two change places, slot gets empty, loot that reads as empty first, one bag opened alone and then a second one, combined and separate with `reopenBags`, a bag put on, not known yet with the event inside and after the call, and the interface hidden by a movie
  - all scenarios of "A sign gets dark with its slot", with the level: above the cooldown, below the overlay of the highlight
  - the keyring has signs. The bank has none
  - an open window whose signs are not hidden before the redraw, and a closed one whose signs are hidden at once
  - the events are only listened to while a bag window is visible, and nothing is drawn if the bags close before the next frame
- [x] 3.3 The rules about the game's windows (decision 17). Verify `tests/signs_test.lua` stops at a written field, a hook, a script and a new frame on or in a window or slot of the game, fails when a sign is created inside a window, when it takes the mouse and when it has a script, and covers "Bags opened in a fight"; and `grep -n "HookScript\|SetScript\|EnableMouse" Signs.lua` finds only the event frame
- [x] 3.4 The work of a redraw (decision 9). Verify `tests/signs_test.lua` counts it with 128 filled slots: the questions to the game per slot, one redraw for twenty events and for six bags opened in one frame, and no new frame at the second redraw

## 4. The switch, the preview and the list

- [x] 4.1 `ns.areSignsOn()`, `BaggregateDB.itemSigns` and the row on the options page with its heading (decision 10; sheet, "The switch"), without the list in the tooltip. Verify all checks pass; `tests/options_test.lua` has the row at 151, everything below it 35 lower, the page ending at 584, and the new heading; it covers both scenarios of "Settings count at once and are kept" that name signs, a saved value that nobody knows, the sound, and "Confirmed" and "All Settings"; and `tests/signs_test.lua` covers "Switched off with open bags" and "Switched on again", and that with the switch off nothing is listened to and no slot is read
- [x] 4.2 The list in the tooltip of the row, `ns.getSignLegend()`: ten lines in the order of the sheet, still without "Quest items left over". Verify `tests/options_test.lua` has the exact text with every picture, in English and with words of another language
- [x] 4.3 The signs in the preview (sheet, "The switch", row "Preview"), the third slot with the "!" for now. Verify `tests/options_test.lua` covers "Signs in the preview" and "Another look": which sign each slot has, that those of the two dark slots lie under the dark layer, and that another quality color shows in the ring

## 5. Left over: rules A and B

- [x] 5.1 `GuardList.lua` from [guard-list.md](guard-list.md), with its credit line. Verify the new `tests/leftovers_test.lua` checks the copy with the four numbers under "To check the copy": how many, the first, the last, the sum
- [x] 5.2 `Leftovers.lua`: what the quests in the log still ask for (decision 13). Verify all checks pass, and `tests/leftovers_test.lua` covers each row of the table there, and:
  - "Only a delivery in the log", also together with a quest that asks for something else
  - a quest without its data: asked for once, then answered with success, answered without success, and never answered
  - a loading screen during which every quest has no rows and still says that it has its data; five seconds after it; a second one within the five seconds
  - rows without a type, with an empty text, with a count and no name in the three forms of the languages, and texts with the name before and behind the count
  - a quest below a closed heading
  - the log is read once for many items, and again after each of the events
- [x] 5.3 Rule A and the noted items (decision 11). Verify the test covers:
  - "One too many" in the recorded order of events, with `QUEST_REMOVED` first and `QUEST_TURNED_IN` a minute later, and without `QUEST_TURNED_IN`
  - "The quest takes every copy", "Abandoned", "Repeatable quest" for both ways to know it, "The game is late"
  - "More arrive", also with the bags closed and in the first five seconds after a login, and one used up and a new one handed out
  - "Moved, split or put into the bank"
  - an item with a use, one of another class, one with another bind type, a required item without an ID
  - the quest is accepted again
  - "Reload in between" at each step between the window and the flag, "Another character", a damaged table and damaged entries, and a table that v0.0.8-alpha has saved again
- [x] 5.4 Rule B, the guard list and the order (decisions 12 and 14). Verify the test covers all scenarios of "What starts a finished quest" and "Never on what another quest needs", a starter that is not bound, one whose quest is repeatable, one whose quest data is missing at first, and from the guard list for rule A 750, 921 and 3901, for rule B 3706, 11463 and 18706, and each of the five numbers added by hand
- [x] 5.5 The check on the slots, in the preview and in the list, and the line in the tooltip (decisions 14 and 15; sheet, "The leftover" and "Words"). Verify all checks pass, `tests/options_test.lua` has the check on the third slot and the eleventh line, and `tests/signs_test.lua` covers all scenarios of "The tooltip says why" that need no rule C, the exact text of rules A and B with picture and colors, a tooltip that is not the game's shared one, a slot of the bank, a link, the keyring, the switch off, and that a quest with nothing to say costs one read of one slot
- [x] 5.6 Verify the limits again with 128 slots of which ten are noted: the log is read once per redraw (decision 9), and no item outside the noted ones and the starters asks for anything about quests

## 6. Left over: rule C

- [x] 6.1 Both links (decision 16). Verify `tests/leftovers_test.lua` covers all scenarios of "What came for a quest", and:
  - the item arrives before and after `QUEST_ACCEPTED`, and later than a second after it
  - the usable item of the quest, an index that is nil, a usable item of another class
  - a quest accepted without the click on Accept, two quests accepted at once, an item that the bank has already
  - abandoned after the item was handed out, and a login with the quest no longer in the log
  - `/reload` and a login between accepting and handing in
  - a linked item on the guard list, one that a quest in the log asks for, and one that rule A has noted too
  - a quest that is handed in without its window: nothing
- [x] 6.2 The two lines of the tooltip for rule C (sheet, "Words"). Verify `tests/signs_test.lua` has the exact text, only the first line with the check, and "Handed out and starts a finished quest"

## 7. Documentation

- [x] 7.1 README.md. Verify `grep -n "twelve \`.lua\`" README.md` finds nothing, and that it says:
  - a part of its own, "Signs on your items": what each of the ten signs and the ring mean, what the check means and its three reasons, that the check is no promise, and what never gets one. Every assumption from 1 to 21 of `proposal.md` that a player can notice is in there, in player language. "Stale" and "safe to delete" do not appear
  - under "Settings": the switch, that it counts for all characters, and that finished quests are still noted while it is off. The heading of the page and Defaults
  - that Simple Item Level can write into the same corner and can move its number
  - under "Install" sixteen `.lua` files instead of twelve
  - under "Testing in the game" two new last steps, one for the signs and one for a left over item, and in step 4 that no gold line stays bright
  - under "License" that the numbers in `GuardList.lua` come from Efficient Games under CC BY 4.0, with both links
- [x] 7.2 CHANGELOG.md, the unreleased section of 1.2. **No version number of the game and no remark that something has or has not been tried in the game.** Verify the released sections are unchanged, and it says for players, in short sentences: that every item has a sign from now on and where to switch that off; what the check means and that it is no promise; what never gets a check; that quests from before the update leave none, except through items that start one; and that the update needs a complete restart because of four new files
- [x] 7.3 Skills. Verify each new name of the game in the Lua files is in `forever-api.md` with a source, and:
  - `wow-addon-design`, "Chosen direction": one entry with the build sheet: the sign, its ring, that only the check is light, that a picture is chosen by its shape first, and that no word may sound like "can be thrown away". "Options page": the page is full
  - `wow-addon-coding`: the four files in "Globals and files", and which one asks for what. That `Signs.lua` and `Leftovers.lua` listen to `BAG_UPDATE` too, and that signs take the quality from the slot (`design.md`, "Where this departs"). Under "Window" that signs follow the same rules as overlays, with level plus 4. That a check needs the guard list, and that a number is never taken off by hand. That an empty list of objectives has three meanings. Under "Tests" the three new ones
  - `wow-addon-development`: under "Saved settings" `itemSigns`, `leftovers` and `handedOut`. In the smoke test one line for the signs and one for a left over item
  - `forever-api.md`: the table "Functions of the game that are new here" of `design.md`, the three meanings, the recorded order of a turn-in, and what R says about loading screens. Under "Not confirmed" that an overlay lies over its slots is seen with combined bags
- [x] 7.4 The list of files in `CLAUDE.md`: the four new files and the three new tests, each beside its neighbours, and `Bags.lua` and `UI.lua` only if their line is no longer true. Verify nothing else in it has changed
- [x] 7.5 `openspec/open-points.md`: the point of this change under "What comes next" says that it is built, and the bright line under "Known small bugs" goes. Verify the numbers with `grep -c "^- \[ \]"` on each `tasks.md`
- [x] 7.6 Verify `openspec validate --all --strict` passes and all checks pass

## 8. In-game checks by the owner

Every point of sheet "To look at in the game" and of R "Open until somebody looks in the game" is in here. What to do if one fails stands in the sheet and under "Risks" in `design.md`. Restart the game completely after the update, because there are new files.

- [ ] 8.1 **Owner, whenever it suits, also with the version of today:** paste these three lines into the chat, one after the other, with quest items in the bags and quests in the log, and send what they write. They hold no character names
  - `/run local c=C_Container for b=0,4 do for s=1,c.GetContainerNumSlots(b)do local q,i=c.GetContainerItemQuestInfo(b,s),c.GetContainerItemInfo(b,s)if q.isQuestItem or q.questID then print(i.hyperlink,q.isQuestItem,q.questID,q.isActive,i.isBound)end end end`
  - `/run for i=1,60 do local q=C_QuestLog.GetInfo(i)if q and not q.isHeader then local d=q.questID print(q.title,HaveQuestData(d),C_QuestLog.GetNumQuestObjectives(d),C_QuestLog.IsRepeatableQuest(d),q.frequency,(GetQuestLogSpecialItemInfo(i)))end end`
  - `/dump C_Item.GetItemInfoInstant(5514)`

  Expected: every quest item is there, and an item that starts a quest has a number, also if that quest is done. The last word of each line says whether the item counts as bound to you: "true" if its tooltip says "Soulbound" or "Quest Item". If it is "false" there for an item that starts a quest, that item can never have a check. Every quest has "true" and then the number of its goals, 0 for one that only sends you to somebody. The last line is about a Mana Agate: behind [4] stands an empty text or one that begins with `INVTYPE_NON_EQUIP`. If you have a daily quest: does it have "true" or a 1 behind the number of its goals?
- [ ] 8.2 **Owner:** open the bags, combined and separate, and the keyring. Every item has a round, clean sign in the upper right corner, and the pictures are clear, above all vial, leaf and backpack. An empty slot has none. Send a screenshot of each. If you know someone who is colorblind, ask them once. **Seen in part on 2026-12-26:** the owner sent a screenshot of v0.0.9-alpha with combined bags and said "it looks good". Every item has its round sign in the upper right corner, pictures and rings can be read, and empty slots have none. **Left:** separate bags and the keyring. Two more things show in it. No item has the light check, so nothing about left over items is confirmed by it (8.8 to 8.10). And one green key has the pouch: most likely the game does not count it as a key. The owner is asked for its name
- [ ] 8.3 **Owner:** with the bags open, move, split, sort, loot, sell and destroy something, open single bags in any order, put on another bag, and switch between combined and separate bags: each item keeps its own sign, and none stays behind. Log in and open the bags at once: missing signs come by themselves
- [ ] 8.4 **Owner:** type into the search field, open the bank, enchant something or feed a pet: the signs get dark with their slots and bright again. Then point at each row of the panel, with quest items and a new item in the bags: no gold or white line stays bright on a dark slot
- [ ] 8.5 **Owner:** turn on `/console taintLog 1` and type `/reload`. In a fight, open the bags, use, drag and split items by clicking exactly on their signs, and accept and hand in a quest. There is no error and no line about a blocked action. If you have a controller, step through the slots once
- [ ] 8.6 **Owner, the time it takes:** switch "Open with the bags" off, fill the bags as far as you can, open and close them once, and type `/run local m=0 C_Timer.NewTicker(0,function()local t=C_AddOnProfiler.GetAddOnMetric("Baggregate",3)if t>m then m=t print(("%.2f ms"):format(t))end end,2000)`. Then, for about half a minute, open and close the bags, search, sort and loot. The last number that the chat shows is the longest time: it is 2.00 or less. Then `/reload`, type the line first and open the bags for the first time: 10.00 or less. Send both numbers and how many items you had
- [ ] 8.7 **Owner:** on the options page, point at "Item signs" with the interface at 100% and at its largest: the list is there in one piece and leaves the preview free. Switch it off and on beside open bags: signs and preview follow at once. Switch it off, `/reload`, log in with another character: still off. Defaults brings it back
- [ ] 8.8 **Owner, one item too many:** loot one more than a quest asks for, of an item that only this quest names, and note `/dump C_Item.GetItemCount(ITEMID)` before and after handing in. If one stays, it has the light check, and its tooltip says "Left over from" and the quest. Type `/reload` and open the bags at once: "!" first, the check after about five seconds. Do it while a quest is in the log that only sends you to somebody
- [ ] 8.9 **Owner, if you have one:** an item that starts a quest which you have done has the check, and its tooltip says so
- [ ] 8.10 **Owner:** with `/etrace` open, accept a quest that hands you an item, and note the order of `QUEST_ACCEPTED`, `ITEM_PUSH` and `BAG_UPDATE`. Log out and in once, do the quest and hand it in. If the item is still there, it has the check, and its tooltip has two lines
- [ ] 8.11 **Owner:** keep an eye on every check for some days of playing. If an item has one and a quest still wants it, send its name and that quest at once
- [ ] 8.12 **Owner:** run the accessibility check of the `wow-addon-design` skill on bags and options page, and send screenshots: the whole bag at your usual scale, the same while you point at a row, a tooltip of a left over item, and the options page with the list. The designer compares them with `mockup.html` and the sheet, and each difference is fixed or accepted by the owner

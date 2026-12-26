## Why

Forty pictures in a bag do not say which of them is a reagent, a quest item or something to drink, and nothing tells that a quest item has done its duty. The owner asked on 2026-12-26 for an icon on each item that shows its type, with its rarity as a color, in the right corner of the slot, and for a mark of their own on quest items that are left over: one too many after handing in ten, or a quest item that was there to be used and still lies in the bags after the quest is done. They also asked which other kinds of such items there are. The answer is in [research.md](research.md), under "Other kinds of items that nobody needs any more".

## What Changes

**Planned and built on 2026-12-26, not checked in the game.**

- **A small round sign in the upper right corner of every item** in the game's open bags and the keyring. The picture says what it is: quest item, key, weapon, armor, consumable, reagent, recipe, bag, other gray items, everything else. The ring around it has the color of its quality.
- **A quest item left over from a finished quest** has a light sign with a check instead, and its tooltip says which quest it was for: "Left over from Wolves Across the Border".
- **One switch,** "Item signs", on the options page. It is on from the start. Pointing at it lists what each sign means, and the preview shows six of them.
- **The darkening of the highlight** covers the whole slot. Before, a thin gold line stayed bright under darkened quest items.

Not part of this change:
- Signs in the bank, in our own panel, in the bags of other addons.
- A choice of corner, size or single signs. Signs by armor slot or by cloth, leather, mail and plate.
- Known recipes, mounts and toys, and all other kinds of items that nobody needs any more.
- Selling, deleting or moving anything.
- Finding out about quests that were done before the update, except through items that start one.

**Builds on `highlight-bag-items`, `add-options-page` and `add-bag-button`,** which are built. The prices from TradeSkillMaster come after it and lose their row on the options page to it (assumption 2).

## Capabilities

### New Capabilities
- `item-signs`: shows on every item in the game's open bags what kind of item it is and of which quality
- `leftover-items`: finds quest items that a finished quest has left in the bags, marks them and says which quest it was

### Modified Capabilities
- `bag-highlight`: a darkened slot is dark up to its edge
- `options-page`: the new switch counts for the account, is in the preview, and goes back with Defaults

## Order of archiving

The order in the proposal of `mark-dungeons` stays, and **this change comes after it, as the twelfth and last.** It replaces three requirements of `options-page`: "Settings count at once and are kept" and "Previews" from `add-options-page`, and "Defaults" in the wording of `keep-xp-history`. All twelve were archived in this order in a throwaway copy, and the result is valid in strict mode.

Before the older changes are archived, 5.2 and 5.10 of `add-options-page` have to be read with the new rule, if they are done with a version that holds this change: the page has one row more, everything below it stands 35 lower, and the first heading is "Bags and Bag Panel".

## Impact

- Four new files: `ItemTypes.lua`, `Signs.lua`, `GuardList.lua` and `Leftovers.lua`. Three new tests: `tests/item_types_test.lua`, `tests/signs_test.lua` and `tests/leftovers_test.lua`. `Bags.lua`, `Options.lua`, `Baggregate.toc`, `.luacheckrc` and the tests change. `UI.lua` gets no new local.
- `BaggregateDB` gets one field, `BaggregateCharacterDB` two. Nothing that is saved already is changed, and older versions leave them as they are.
- README.md, CHANGELOG.md, three skills, `openspec/open-points.md`, and the list of files in CLAUDE.md. A credit line for the source of the guard list.
- After the update the game has to be restarted completely, because there are new files.
- The release is not a task here.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**What the player loses or is not told**

1. **The check is not a promise, and only one of its three texts says so.** An item can have it although a later quest asks for it, if nobody's game has told the source of our list about that quest, or if the quest needs the item without naming it. "Left over from ..." and "Starts ..., which you have done." do not warn of that. Only an item that was handed out for a quest or used in it has the line "A later quest may still ask for it." If you destroy an item because of the check, that is your risk. **One gap is known and accepted:** if two quests hand out the same item, our list does not know it, and for one of the two it is not certain that it handed the item out (number 8), the item can have the check after one of them is done although the other one still needs it. It does not matter which of the two you accepted first. **A second one, accepted too:** in the second around your click on Accept you get another quest item that is bound to a quest, from talking to somebody, from a spell or from a roll. The addon then takes it for an item of the quest you have just accepted, and it can have the check after that quest although its own quest still needs it. Nothing tells the addon where such an item is from. What you get in a trade or by mail is not meant: it is not bound to a quest and never gets the check this way.
2. **The switch takes the place on the options page that was kept for the TradeSkillMaster prices.** The page is full then. Those prices will need a scroll bar or another page. You lose nothing now.
3. You never read "stale", "junk", "safe to delete" or "no longer needed", and see no trash can and no red X. The words are "Left over from" and the name of the quest. "Stale" reads as "safe to destroy", and a wrong mark can cost you a quest.
4. What quests have left that you handed in before the install gets no check, except items that start a quest which you have done. Nothing says that these items were not looked at. A quest that you accepted before and hand in afterwards counts, except for what it has handed out (number 8).
5. **864 items never get the check,** also if you have done all their quests: 640, nearly all because a second quest names them, and 224 because they start a daily quest. Of the 619 kinds of quest items of which a quest asks for more than one, that is 46. They keep the "!", and nothing says why.
6. For five seconds after logging in, `/reload` or a loading screen, on a slow computer until five seconds after the game has loaded your bags, and until the game has told what the quests in your log ask for, no item has a check. It shows "!" as before, and then changes. **While a quest that has failed and shows no goals is in your log, no item has a check at all.** The same goes for a quest of which the game says nothing at all about its goals. Nothing tells you that, or which quest it is.
7. If the game answers that it cannot describe a quest in your log at all, that quest counts as one that asks for nothing. Otherwise one such quest would switch off every check for as long as you have it. The price: an item that only this quest needs can have a check.
8. An item that was handed out for a quest or used in it gets a check only if its link to the quest is certain. It is missing for a quest that somebody in your group was starting and that you joined, for those that begin without the Accept button, for items that you had already, for quests that you accept less than five seconds after a loading screen, after you looted something, or after you accepted, handed in or abandoned another one, and for quests that you accepted before the update, unless the game shows the item as the usable one of the quest. Then there is no check, and nothing says so.
9. Other left over items without a check: those that can be sold or are not bound to quests, letters and keys, what a finished chain of quests no longer needs, and what is left after a quest that was handed in without the window for it, for example by another addon. **An item that two quests have handed out to your character never gets the check again,** also after both are done, because the addon does not know which quest has which piece. **And what a quest in your log offers for use or has handed out,** also if another quest has left it: it has no check for as long as that quest is in your log.
10. A quest that can be repeated never leaves a check, because you may need the rest for the next time. Daily and weekly quests count as repeatable. For an item that starts a quest, only the game's own word on "repeatable" and our list of 224 such items are asked. If the game does not call a daily quest repeatable and our data lacks it, its item has the check until the quest is back in your log, and you may need it the next day.
11. If you get more of an item than was left over, the addon forgets that it was left over: something hands it out again. The check is gone until another quest leaves some of it. The same goes for an item that goes and comes back within the first five seconds after a loading screen, for example into the bank and out again. And if a loading screen begins while a quest is taking its items, what it leaves of them can lose the check. The same goes for what is left of an item if some of it goes in these five seconds and a second loading screen begins before they are over. Nothing says so.
12. An item that starts a quest does not show what else it is. A sword or a recipe that starts one has the "!", and the check once you have done that quest.
13. All players have the signs after the update, without having asked for them. There is one switch on the options page, for all of them together, and no choice of corner or size. The check cannot be switched off alone.
14. The bank has no signs. It is separate work for later.
15. A bag addon that replaces the game's bags shows no signs, and nothing in the game says so. The line in the tooltip can still appear there.
16. If the addon Simple Item Level writes its number in the same corner, the sign lies over it. README says so. That addon can move its number.
17. The sign covers most of one of the four pale corners by which the game marks cosmetic items.
18. Mounts, pets, lockboxes, the Hearthstone and everything else without a sign of its own get the pouch, because you want every item marked.
19. Some items that you would not call quest items have the quest sign, because the game counts them as such: Juju Power, Darkmoon cards, class books, Un'Goro Soil. A few things that you would call keys, such as the Silver Skeleton Key, have the sign for consumables, because the game counts them as such and they are used up.
20. Only the tooltip of the switch and README explain what the signs mean. Pointing at an item in the bags does not, except for a left over one. In that tooltip the vial is mirrored compared with the bags.
21. Known recipes, mounts and toys that are bound come in a second version. All other kinds of items that nobody needs any more are left out, see [research.md](research.md).

**How it works**

22. The signs are on the slots of the game's own bag windows, not in our panel. The panel has rows per quality and no slots. Bags and keyring only.
23. Upper right corner. The lower right one holds the number of a stack.
24. Rarity is a ring in the quality color around a small dark disc; the picture inside keeps its own colors. A tinted picture gets lost for gray, white, blue and purple.
25. Ten signs: Quest, Key, Weapon, Armor, Usable, Material, Recipe, Bag, Junk, Other. Weapon and armor are two signs. No signs by armor slot or by cloth, leather, mail and plate.
26. Gray weapons and armor keep their own sign with a gray ring. The coin is only for gray odds and ends.
27. Order of the types: left over first, then Key, then Quest, then the rest. So a key that belongs to a quest stays a key, and an item of any type that starts a finished quest gets the check.
28. Something left over has one look, whatever the reason. The tooltip of the item gives the reason in one line, for an item handed out for a quest in two.
29. Three rules make an item left over: what stays after handing in, what starts a finished quest, and what was handed out for a quest or used in it. The third is the owner's second example. It is the last part to be built, and it marks nothing when its link to the quest is missing.
30. A list of item numbers ships with the addon and holds what never counts as left over, with one credit line for its source. It holds every item that two or more quests name, for all three rules, five that were added by hand, and every item that starts a daily or weekly quest.
31. While the switch is off, finished quests are still noted, so nothing is missing when it is on again.
32. What is left over is noted for each character. The switch counts for all of them.
33. An item that starts a quest which you have not done is never left over, even if an earlier quest has left it.
34. The darkening of the highlight up to the edge of the slot belongs to this change, as its first part. It is a fix that the owner's screenshot asked for and can go out alone.
35. The addon only marks. It never sells, deletes or moves anything.

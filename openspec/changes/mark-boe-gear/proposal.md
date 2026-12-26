## Why

Since v0.0.9-alpha every item in the open bags has a sign for its type, but a sword that you can still sell to other players looks like one that is bound to you for good. Only the tooltip of each piece tells them apart. The owner wrote on 2026-12-26, after seeing v0.0.9-alpha in the game with combined bags: "it looks good but, there no some kind of distinction on item pieces in bag for soulbond and boe".

## What Changes

**Planned on 2026-12-26. Groups 1 and 2 were built on the same day.** The checks in the game, group 3, are still open.

- **"BoE" on weapons and armor that are not bound yet** and bind when you equip them: in white, in the lower right corner of the slot, where a stack has its number.
- **A small lock on a black disc on weapons and armor that are bound to you,** in the same corner.
- **Nothing on weapons and armor that never bind.**
- **"BoE" becomes the lock** as soon as the piece is bound, for example after you have worn it.
- **The marks belong to the signs:** they come and go with the switch "Item signs" and get dark with their slot. Its tooltip on the options page explains both, and the preview there shows both.

Not part of this change:
- Marks on bags, recipes, mounts and all other things that can bind.
- Marks in the bank, in our own panel and in the bags of other addons.
- A switch of its own, another corner, another size.
- Telling boss loot apart that the group can still trade.
- A line in the tooltips of the items. The game says it there already.
- Using this for prices. Those from TradeSkillMaster will need it later, because a bound piece has no price in the auction house.

**Builds on `mark-item-types`,** which is built and released, but not archived.

## Capabilities

### New Capabilities

None.

### Modified Capabilities
- `item-signs`: weapons and armor also say whether they are bound
- `options-page`: the tooltip of "Item signs" explains the two marks, and the preview shows them

## Order of archiving

The order in the proposal of `mark-item-types` stays, and **this change comes after it, as the thirteenth and last.** It adds to `item-signs` and replaces two requirements of `options-page` in their newest wording, both from `mark-item-types`: "Previews" and "The switch for the signs". All thirteen were archived in this order in a throwaway copy, and the result is valid in strict mode.

Before `mark-item-types` is archived, three of its checks have to be read with the new rule, if they are done with a version that holds this change: in 8.2 and 8.12 weapons and armor also have their marks, and in 8.7 the list has two lines more, the helmet in the preview has "BoE", and the last slot shows a sword with a lock instead of the watch with the pouch.

## Impact

- `Signs.lua`, `Bags.lua`, `Options.lua`, `.luacheckrc` and the tests change. There is no new file, so `/reload` is enough after an update from v0.0.9-alpha.
- Nothing new is saved, and nothing that is saved already changes.
- README.md, CHANGELOG.md, three skills and `openspec/open-points.md`.
- The release is not a task here. It waits for the owner's word.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**What the player loses or is not told**

1. **A lock does not mean that a vendor refuses the piece.** It only says that the piece is bound to your character. You can sell it to a vendor as before, and it counts in the bag panel as before. Nothing in the game says so, only README.
2. **Boss loot that your group can still get has the lock too.** The game very likely counts such a piece as bound from the start and still lets you hand it on for some hours. Only its own tooltip tells you that, not the lock.
3. **A weapon or a piece of armor without a mark does not bind when you equip it, or the game has not told yet how it binds.** Nothing shows which of the two it is. In the second case "BoE" comes by itself if the piece binds when you equip it. A handful of pieces that bind when you use them have no mark either.
4. **Only weapons and armor have marks.** A bag that binds when you equip it, a recipe, a mount or the Hearthstone has none, also if it is bound. Nothing in the game says so, only README.
5. A weapon or a piece of armor that starts a quest has the "!" and no mark, and one that a finished quest has left has the check and no mark.
6. If a slot holds more than one, it shows only their number. So a bound stack, for example of Ice Threaded Arrows, has no lock.
7. "BoE" is English in every language of the game. The tooltip of "Item signs" explains it in the words of your game.
8. All players have the marks after the update, without having asked for them. They come and go with "Item signs": you cannot switch them off alone, or move or resize them.
9. The bank has no marks, and neither has a bag addon that replaces the game's bags. Nothing in the game says so.
10. If you use the addon Simple Item Level, bound pieces have two marks: its blue diamond in the lower left corner and our lock.
11. On cosmetic items the marks cover a second one of the four pale corners by which the game shows them. The sign covers one already.
12. If you set the size of the game's interface above 100%, the tooltip of "Item signs" on the options page can cover the box it belongs to. The box still works, but you see its tick only when the mouse has left.
13. If you enchant a "BoE" piece in your bags, it is bound from then on. Whether the game tells the addon so at once is not known. If it does not, "BoE" stays until something else changes in your bags.

**How it works**

14. Every bound weapon and piece of armor has the lock, gray and white ones too. Otherwise "no mark" could also mean "bound".
15. "BoE" is white and looks like the number of a stack, because a piece that you can still sell or give away is the one you look for. The lock is small and quiet. Its disc has no ring, because a ring stands for the quality.
16. The marks are in the lower right corner, because weapons and armor hardly ever have a number there.
17. Whether a piece is bound is asked anew each time the signs are drawn. It is never saved.
18. The addon adds no line to the tooltip of an item, because the game writes "Soulbound" or "Binds when equipped" there itself.
19. The tooltip of "Item signs" gets two lines: the lock with "Soulbound", and "BoE: Binds when equipped". The mockup has a third one above them, "On weapons and armor:". It is left out, because with it the tooltip could cover its own box at the normal size of the interface too.
20. In the preview on the options page the green helmet has "BoE". The watch in the last slot becomes a blue sword with the lock, so the preview no longer shows the pouch.

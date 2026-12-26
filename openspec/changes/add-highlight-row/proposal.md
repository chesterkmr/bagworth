## Why

The bag panel "Sell Price" is a window beside the bags, although the signs, the marks and the highlight now live in the bags themselves. The owner wrote on 2026-12-26: "we want redesign sell price window to be on top of inventory, above it. as horizontal row, providing filtering buttons, which on hover highlight item category or rarirty", and "it also should display price of items that falling in category". Then: "not filter, for that we already have highlight".

## What Changes

**Planned and built on 2026-12-26.** Groups 1 to 8 of [tasks.md](tasks.md) are built and checked. It is out as v0.0.11-alpha since that day, and goes out without the tooltip about closed bags as v0.0.12-alpha, also on that day. The owner's checks in the game are still to come.

- **The price row takes the place of the bag panel:** one slim row directly above the open bags. Round signs for six item types on the left, the price in the middle, the six rarities on the right, a gear at the end.
- **Pointing at a sign lights up its items in the bags,** with the highlight that exists already, and the middle shows its name and what these items are worth to a vendor. Nothing is hidden, and nothing stays switched on.
- **The player can set the size of the row,** 80% to 150%, **and choose which of 19 signs are in it.** Both are on a second page in the game's options, "Price Row", together with "Open with the bags".
- **The trackers and the options open from the gear.**
- **BREAKING: the bag panel is gone,** with its rows, its bar, the pictures, Filter and its marks, the buttons Gold and XP, and dragging it to a side of the bags.

**Settled by the owner on 2026-12-26:** the row above the bags, pointing instead of filtering, design B "Price in the middle", a middle that can take a second price later, the choice of size and of signs. Their words: "i love b, but you should consider that we may show there another price line with TSM prices afterwards, so design should be refined, and also this row should be scalable and customizible". They have seen the refined [mockup.html](mockup.html) and a summary of it and have not objected. That is no yes to each point, so all points are listed below.

Not part of this change:
- **Prices from TradeSkillMaster.** Nothing about them is built, shown or named in the game or in README. The middle is a list of prices with one entry, and the second page has room for one heading and one setting.
- Keeping a highlight on by a click.
- Changing the order of the signs, or the place of the row beside the bags.
- Highlight, signs or prices in the bank and in the bags of other addons.
- A line in the game that says what the holes in the rings mean.

**Builds on** `mark-item-types`, `mark-boe-gear`, `add-options-page` and `add-bag-button`, all built and released, none archived.

## Capabilities

### New Capabilities
- `price-row`: the row, its signs and their choice, its size and place, and the gear

### Modified Capabilities
- `bag-value`: one sum in place of the rows. The switches for qualities, the bar, the pictures, the places and the drag are gone
- `bag-highlight`: pointing at a sign, items without a price, a color for each item
- `bag-button`: the coin opens and closes the row
- `options-page`: a second page, and a first one without "Open with the bags"
- `earnings-tracker`, `xp-tracker`: opened from the menu of the gear
- `tracker-windows`: hints, chat line and minimap name the gear and the row
- `session-history`, `xp-history`: they open past the row instead of the panel
- `item-signs`: dark while the player points at a sign of the row

## Order of archiving

The order in the proposal of `mark-boe-gear` stays, and **this change comes after it, as the fourteenth and last.** All fourteen were archived in this order in a throwaway copy, and the result is valid in strict mode. Where a scenario of an older requirement is gone, that requirement goes on under a new name, because archiving refuses to drop a scenario.

**By hand afterwards:** the purpose at the top of four specs still describes the panel, and a change cannot alter it: `bag-value`, `bag-highlight`, `bag-button`, and `options-page`, which speaks of one page.

**Unticked checks of older changes, if they are done with a version that holds this one:**

| Change | Void, because the thing is gone | Read with the new rule |
|---|---|---|
| `show-bag-value` | 7.4, 7.5 (look of the panel), 7.8 (Filter) | 7.3, 7.9 to 7.12: the row. 7.6: point at Poor and at Common. 7.7: the row says "Loading..." |
| `highlight-bag-items` | 4.2 (the tooltip with the number of items in closed bags, gone after v0.0.11-alpha), in 4.3 the row that takes the place of another one, in 4.5 the comparison with the mockup of `show-bag-value` | 4.1, 4.3 to 4.6, 6.1: point at the signs. What lights up also has items without a price, so it need not add up to the sum |
| `move-bag-panel` | 5.1 to 5.6, 5.9, 5.10 | 5.7: the middle of the row instead of the title. 5.8: past the row |
| `add-bag-button` | in 4.4 "with Gold and XP" | 4.1 to 4.5, 4.7: the row above the bags instead of the panel beside them |
| `track-earnings` | in 9.1 the comparison of the bag panel, in 9.8 the Tracker button that stays pressed in | 9.2, 9.11: the gear and the row |
| `track-xp` | | 7.1, 7.2, 7.6, 7.7: Gold and XP are in the menu of the gear, and the row stands in the screenshots |
| `minimize-trackers` | | 7.1: the line in the chat names the gear. 7.5: the X does too |
| `keep-session-history` | in 7.8 the panel that must not shine through | 7.9: the row is in the screenshot |
| `add-options-page` | in 5.6 and 5.9 the bag panel | 5.2, 5.10: the first heading is "Bags", the first row is "Price row" with a button, and there is a second page. 5.4: the gear instead of Filter, and it opens the second page. 5.5: the row only without open bags. 5.8: "All Settings" resets both pages |
| `mark-item-types` | | 8.4, 8.12: point at the signs of the row. 8.6: "Open with the bags" is on the second page. 8.7: nothing changes, the row "Item signs" stays where it is |
| `mark-boe-gear` | | 3.4, 3.8: point at the signs of the row. 3.6: nothing changes. 3.7: as 8.6 above |

The owner can do each of them with v0.0.10-alpha as it is written. Void ones are ticked off as void when that change is archived.

## Impact

- Three new files: `RowLayout.lua`, `Highlight.lua` and `PriceRow.lua`. `Summary.lua`, `Bags.lua`, `Signs.lua`, `UI.lua`, `BagButton.lua`, `Leftovers.lua`, `Tracker.lua`, `XP.lua`, `Options.lua`, `Baggregate.toc` and `.luacheckrc` change. `UI.lua` loses about 900 of its 2,056 lines, and with them its trouble with Lua's limit of 200 locals.
- `tests/panel_test.lua` goes. `tests/row_test.lua` and `tests/row_layout_test.lua` come.
- `BaggregateDB` gets two fields, `rowSize` and `rowSigns`. `hiddenQualities` and `panelSide` are no longer read or written, and not deleted.
- README.md, CHANGELOG.md, CLAUDE.md, three skills, `openspec/open-points.md`.
- After the update the game has to be restarted completely, because there are new files.
- The release is not a task here. It waits for the owner's word.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**What the player loses or is not told**

1. **You no longer see all rarities at once.** The rows, the bar and the picture of the most valuable stack are gone. The row shows one sum: of everything, or of the sign you point at.
2. **Filter is gone, and what you had switched off counts again.** If you had switched gray off, "Sell Price" is higher after the update, and nothing in the game tells you why. Nothing can be left out of the sum any more. The addon does not delete your old choice: v0.0.10-alpha would find it again.
3. **All players get the row in place of the panel.** There is no way back to the panel.
4. **The highlight ends when the mouse leaves the sign.** You cannot keep it while you go down into the bags to click an item. A click on a sign does nothing.
5. **Items without a price light up too.** So you may see ten items light up of which only seven are in the sum, and nothing says which. If none of them has a price, the row says "No sell price".
6. **Every item belongs to more than one sign,** at least to its type and its rarity. So the sums of all signs together are more than the sum of everything. Nothing in the game says so.
7. **The trackers take two clicks instead of one:** the gear, then the tracker. Whether one is open shows only in that menu. Nothing on the row says that the trackers are behind the gear. The X of a tracker, the line in the chat after a login and README do.
8. **The panel can no longer be dragged to another side of the bags.** If you had chosen one, that choice does not count any more, and nothing tells you. The row stands above the bags. Only without an open bag can you put it anywhere, and the place you had chosen for that stays.
9. **The row covers what is above the bags:** a strip of the game world and of the list of quests, and from about 72 slots on, with the interface at 100%, the lower edge of the minimap. What lies under the row cannot be clicked.
10. **Without room above the bags the row gets smaller by itself, down to 80%,** and if that is not enough, it stands left of the bags in a narrow form, for example with 128 slots at an interface scale of 115%. With 128 slots at 100% it stands above them at 80%. Only the tooltip of "Size" says that this can happen.
11. If there is no room left or right of the bags either, the row lies over their upper left corner and covers their title and part of the search field. With combined bags the coin and the X stay free. This needs very large bags, the open bank and a narrow screen.
12. **The row gets higher when its price needs more room,** for example from 1,000 gold on. It gets lower again only when it opens anew, when a bag opens or closes, or when a setting changes. While you point at a sign, it waits, and a sum that is too wide has smaller letters until then.
13. A larger size never makes the row wider than the bags. Above a single separate bag it mainly gets higher.
14. With separate bags there is one row, above one of the bags, and it shows the sum of all of them. **Nothing tells you that some items of a sign are in a bag that is not open:** they are in its sum, but cannot light up. Settled by the owner on 2026-12-26, after seeing the tooltip that said so in v0.0.11-alpha: "Remove the note".
15. **At first the row has 12 signs. Left over, Key, Bags, Other gray items, Everything else, BoE and Soulbound are not in it.** Only the page "Price Row" and README tell you that they exist. A key or a mount belongs only to the sign of its rarity until then.
16. You cannot change the order of the signs.
17. **"Open with the bags" moves to the page "Price Row".** In its place on the first page stands "Price row" with a button that leads there.
18. "Left over", "BoE" and "Soulbound" work also while "Item signs" is switched off. Then nothing in the bags shows why an item lights up.
19. The sign "Left over" is no promise that you can throw the items away, as little as the check is. In the row nothing says so, only the tooltip of some of these items and README.
20. An item that is left over from a quest lights up under Quest Items and Left over, and not under its own type. A left over potion does not light up under Consumables.
21. **Nothing flashes or glides any more when an amount changes.** The new sum is simply there.
22. The names of the rarities stand nowhere until you point at a ring. That a smaller hole means a better rarity is told only in README.
23. "Left over", "BoE", "Other gray items", "Everything else", "Bags are empty", "None in your bags" and our own sentences on the page "Price Row" are English in every language of the game. Long names of the client are replaced by its shorter ones, such as "Verbrauchbares" in German.
24. If another addon replaces the game's bags, `/baggregate` shows the row with all sums, but nothing lights up. A tooltip says so, as today.
25. In a fight "Options" in the menu of the gear only writes a line into the chat, as in Filter today.
26. A row without open bags is 430 wide and so wider than the panel was. If you had put the panel near the right edge of the screen, the row stands further to the left than that.
27. Reset Position only puts the row back that you have moved without open bags. Above the bags it has no place to choose.

**How it works**

28. Each item glows in the color of its own rarity, so a type can light up in several colors.
29. The better the rarity, the smaller the hole in its ring. White is a little darker than the others, so that the sum stays the brightest.
30. A size is chosen first and a column of separate bags second: the row rather goes to the next column than getting smaller. This is ours, the build sheet leaves it open.
31. Text Size changes only the letters, also in the menu of the gear, and Size the whole row. With Text Size "Small" the letters are smaller above a single separate bag too. The mockup keeps them at the normal size there.
32. The words in the middle, such as "No sell price", count when the row looks for room. So in a language with a long word for it, the row may have two lines from the start. The build sheet only makes them smaller.
33. Under Text Size on the first page the preview shows the row "Items" of the gold tracker, because the row of the bag panel that it showed is gone.
34. The X of a tracker says "Open the window again with the gear on the price row.", and the line in the chat "Open it with the gear on the price row."
35. A click on the name or the sign of a box on the page "Price Row" does the same as a click on the box.
36. The preview of the row shows the sum of your bags of now. It stands above no bag and is as wide as above combined bags, also if you use separate ones.
37. If the bags open while you drag the row, the drag ends, and the place it had reached is kept.
38. The gear has no tooltip.
39. **The row "Price row" on the first page is ours and not in the build sheet.** The sheet moves everything up into the free place. Then the list in the tooltip of "Item signs" would no longer have room above its row and would cover the box you click, at the normal size of the interface.

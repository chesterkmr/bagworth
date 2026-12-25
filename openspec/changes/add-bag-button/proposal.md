## Why

While the bags are open, nothing on the screen opens or closes the bag panel. Whoever switches "Open with the bags" off is left with a typed command. The owner on 2026-12-25 about that option: "it makes no sense since its not possible to open it from bag when its open, we need to design it and plan and then implement".

## What Changes

- **A small button with a gold coin in the title bar of the bag window, left of the X.** One click opens the bag panel, the next one closes it. It is in the window of combined bags and on the backpack.
- While the panel is open, the button is pressed in and has a gold frame. Pointing at it says what a click does.
- **What the player clicks counts until the bags close.** Swapping a bag, switching between combined and separate bags, or a movie that hides the interface no longer opens a panel that the player has closed, and no longer closes one that they have opened.
- **Where no side of the bags has room, the panel lies in line with the left edge of the bags** and no longer with the right one, so that coin and X stay free. It comes to the front there, once.
- The tooltip of "Open with the bags" on the options page names the coin.

Not part of this change:
- An option that hides the button, or another place for it.
- Finding out whether another addon has a button in the same place.
- Steps of a controller onto the button.
- A button in the windows of addons that replace the game's bags, on the bag bar, or for the trackers.
- TradeSkillMaster. The free row on the options page stays for it.

**Builds on `add-options-page`,** released with v0.0.6-alpha, and on commit e811ff3, which shows the highlight over the bags. Both are on main.

## Capabilities

### New Capabilities
- `bag-button`: the button in the title bar of the bag window, what a click does, what it shows and says, and that the game's bags work as without it

### Modified Capabilities
- `bag-value`: the panel stays as the player left it until the bags close, and where no side has room it lies in line with the left edge of the bags and in front of them

## Order of archiving

The order in the proposal of `add-options-page` stays, and **this change comes after it, as the ninth and last.** It replaces two older requirements in their newest wording: "Opens and closes with the bags" from `add-options-page` and "Place next to the bags" from `move-bag-panel`. All nine were archived in this order in a throwaway copy, and the result is valid in strict mode.

**Before `move-bag-panel` is archived, its check 5.1 has to be read with the new rule:** it says that the panel is where it was before the update, with and without the bank. From v0.0.7-alpha on that holds only while a side has room. If that check is done with a version that holds this change, archive all nine together, in this order.

## Impact

- One new file, `BagButton.lua`, and its test `tests/button_test.lua`. `UI.lua`, one text in `Options.lua`, `Baggregate.toc`, `.luacheckrc` and the tests change.
- Nothing new is saved, and nothing changes in what is counted.
- README.md, CHANGELOG.md, the skills, `openspec/open-points.md`, and two lines in the list of files in CLAUDE.md.
- It goes out as v0.0.7-alpha together with the highlight fix. The release is not a task here.

## Assumptions to confirm

Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Each is easy to change later. The design, with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), belongs to them.

**What the player loses or is not told**

1. After the update every player has the coin in the bag window, also with "Open with the bags" switched on. There is no option to hide it.
2. A click counts until the last bag closes. The next time the bags open, "Open with the bags" decides again. Nothing in the game says so. So a player who has the option on and closes the panel with the coin sees it again at the next opening, and has to switch the option off to keep it closed.
3. With separate bags the coin is only on the backpack. If you close only the backpack, the coin is gone and the panel stays. It closes with the last bag, with Escape or with `/baggregate`. The same would go for combined bags when only a bag with a window of its own is still open. That could only be a reagent bag, and whether you can equip one in this version of the game is not known.
4. With a controller the sticks skip the coin, and nothing says so. You need the mouse or `/baggregate`.
5. If another addon puts a button of its own in the same place, it covers ours, and nothing says so. Known is Dropit. `/baggregate` still works.
6. With an addon that replaces the game's bags there is no coin, because the game's own bag windows never appear. `/baggregate` works as before.
7. Where no side of the bags has room, for example with the bank open, the panel still covers the top of your bags, but now from their left edge on. With combined bags that is the menu of the bag's picture and most of the search field, depending on how tall the panel is. A click on the coin takes the panel away. A panel that is wider than about 375, or bags that the game has made smaller, can still cover the coin. So can very large text beside a backpack that is open alone. Then `/baggregate` or Escape closes the panel. The panel comes to the front when it gets there, but the bags can lie in front of it if a wide new amount or a larger text has taken the last room, or if you open one more separate bag after that. Click the coin twice then.
8. The tooltip of the coin says "Sell Price", like the title of the panel, and not that the button belongs to Baggregate.
9. If you type `/reload` during a fight, a controller does not skip the coin until your next login or `/reload`: each step to the side across it lands on the coin.

**How it works**

10. If the game closes and reopens the bags in one go, because you swapped a bag or switched between combined and separate bags, the panel stays as you left it, open or closed, whatever the option says, and it does not blink. If the bag you took off was the only open one, the panel closes with it.
11. If you hide the interface with the game's own key, the game closes your bags first, and the panel closes with them. When the interface is back, both are closed, and "Open with the bags" decides the next time the bags open, as before. Only when something else hides the interface while your bags are open, for example a movie, is the panel afterwards as you left it. Until now "Open with the bags" decided then, or the panel stayed away.
12. The coin makes the same sounds as Gold and XP on the panel. When the bags or the command open the panel, there is no sound, as before.
13. The coin does not grow with a text size, neither with the game's nor with ours. It stands in the game's title bar, which does not grow either. It gets smaller together with bags that the game has made smaller.
14. Only a left-click does something. A right-click on the coin does nothing.
15. The tooltip of "Open with the bags" now ends with: "When this is off, open it with the coin at the top of your backpack or with /baggregate."

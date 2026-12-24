## v0.0.5-alpha

For WoW Forever. This version lets you make both trackers small, brings them back after login as you left them, adds an entry at the minimap, and lets you drag the bag panel to another side of your bags.

### Trackers

- **The red arrow** beside the X makes a tracker small, and large again. Small, it shows the number, the time and a button to start and pause. A click on that button by accident pauses the session, and what you loot or gain in XP from then on does not count.
- **Point at a small tracker** to see the rest: the amounts and every note. The small window itself does not show that there is a note, such as "Some loot could not be counted."
- **The X** closes the window, and the session goes on. Nothing on the screen then shows that a session is running. Pointing at the X tells you how to open the window again.
- **After login and `/reload`** each tracker comes back as you left it: open or closed, small or large. After this update, one with a session opens once more, even if you had closed it.
- **A line in the chat** after login tells you about a paused session whose window is closed. There is none after `/reload`, and none for an XP session that has stopped at level 60.
- **At the minimap**, the game's addon list has an entry for Baggregate. Click it for the gold tracker, right-click it for the XP tracker. Point at it to see both numbers.
- **A new small number at the minimap** appears if you have no other addon in that list. Baggregate has no option to hide it.
- **Windows you have never dragged** now stand with their upper edges in line. So the XP tracker beside the gold tracker, and the history, open lower than before.
- **The history** opens only from the large gold tracker. One that is already open stays open when you make the tracker small.

### Bag panel

- **Drag the bag panel** by any spot except its three buttons. A blue place shows where it will land: at the nearest side of your bags where it fits. It opens there from then on, for all your characters. Right-click its title to put it back on the left.
- **The game's own bags** leave room only on the left and above. Right and below need an addon that moves the bags.
- **When its side has no room**, for example because the bank is open, the panel steps aside and goes back later. Only the tooltip of its title says why. If you drop it where it has only stepped aside to, that is not remembered, and nothing tells you. To keep it there, drag it there while its own side has room.
- **While none of the game's bags is open**, you can drag the panel anywhere on the screen, and `/baggregate` opens it there the next time. Right-click its title to put it back in the middle.
- **If you never drag the panel**, it opens beside the game's own bags where it did before. If another addon has moved your bags, it may stand somewhere else now: right of them or below them instead of over them, or above them in line with their left edge instead of their right one.
- **What the panel can cover:** another window of this addon, if the panel lands on it, until you drag one of the two. And above the bags on a low screen, a fifth or sixth item quality can push it over their top edge until you open them again, as before.
- **The history** may now open to the right of a gold tracker in the right half of the screen, instead of over the bag panel or a bag. If there is no room on either side, it covers the tracker.

### Install

1. Download `Baggregate-v0.0.5-alpha-forever.zip` under Assets, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Restart the game.

To update, replace the old `Baggregate` folder with the new one and restart the game completely, because `/reload` may not find the new entry at the minimap. Your settings, the history, the places of dragged windows and the sessions in both trackers should be kept; a session is paused until you press Resume, and its tracker opens once after the update.

### Problems

Report them on the [Issues page](https://github.com/chesterkmr/bagworth/issues), if possible with the text of the Lua error or a screenshot. If loot or XP was counted wrongly, add a screenshot of its line in the chat.

## v0.0.4-alpha

For WoW Forever. This version tells you what Reset saves and how coins count in a group.

The two reports named under v0.0.3-alpha led to this version: that the gold tracker counted loot of another group member, and that a session was missing from the history. Neither is confirmed. What is counted and what is saved has not changed. The windows only say more about it.

- **Reset in the gold tracker** says whether the session was saved to the history, and if not, why: it was under one minute, nothing was counted, or it made less than 1 copper per hour. The line stays until the next Start, `/reload` or logout. Pointing at Reset tells you beforehand about the first two reasons.
- **The history** names the same two reasons, as long as it holds fewer than five sessions and there is room.
- **Coins in a group:** from your first share of group coins until Reset, the gold tracker says "Coins: your share, whoever loots." The line comes after the first minute, and not while the window says that some loot could not be counted. As before, only your share is meant to count. A session you started with an older version says so only from the next share on.
- **Reset in the XP tracker:** pointing at it says that XP sessions are not saved yet.

## v0.0.3-alpha

For WoW Forever. This version brings the XP tracker, and windows that open side by side.

**Known problems of the gold tracker:** two were reported, and neither is confirmed: that it counted loot of another group member, and that a session was missing from the history. In a group, your share of the coins counts, whoever loots. A session under one minute or without counted loot is not saved, and Reset does not say so.

- **XP tracker**, a new window that measures how fast you level. Open it with the new XP button on the bag panel or with `/baggregate xp`, and press Start. It shows your XP per hour, how long the next level will take, and how much rested XP you have left. Like the gold tracker, it opens by itself after login or `/reload` if it still has a session.
- **Kills, Quests and Other** show where the XP came from: dead creatures, finished quests, and everything else. **Total** is meant to be exactly what your XP bar gains while the session runs. Discoveries have no row of their own and count as Other. The bonus for rested XP or a group might end up there too.
- **Reset does not save an XP session yet.** It throws the session away without asking. Only gold sessions go to the history.
- **Gold** is the new name of the Tracker button on the bag panel. `/baggregate tracker` still works. The panel is a little wider to fit both buttons.
- **Windows open side by side** instead of on top of each other, as long as there is room. A window you have dragged should still open where you left it.

## v0.0.2-alpha

For WoW Forever. This version brings the history, and a colored glow for the items in your bags.

- **Point at a row** and its items now glow in the color of their quality, gray and white ones white, to make them easier to see.
- **History**, a new button in the tracker, opens a list of your finished farming sessions, with your best gold per hour on top. Reset now saves the session there instead of throwing it away. Sessions under a minute or without loot are left out. All your characters share the list. To delete a session, point at its row and click the red X; the game asks first.

## v0.0.1-alpha

The first alpha, for WoW Forever.

- **A panel beside your bags** opens and closes with them. It shows the vendor price of what you carry: the total, and one row per item quality.
- **Point at a row** and its items glow in the game's open bags, while the other slots go dark.
- **Filter** leaves out the qualities you do not want to count. The choice is saved for all your characters.
- **`/baggregate`** shows or hides the panel, also while the bags are closed.
- **`/baggregate tracker`**, or the Tracker button on the panel, opens a window that measures a farming session: the coins and items you loot, at vendor prices, and your gold per hour. You start, pause and reset it, and each character has its own. In Korean it counts only coins.

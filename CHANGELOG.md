## v0.0.15-alpha (unreleased)

For WoW Forever. **The gold tracker now lists every coin and item that you loot, each with its time.** If you have the addon [TradeSkillMaster](https://tradeskillmaster.com), TSM for short, it also shows what your loot is worth at the auction house. And in both trackers and both histories nothing touches any more.

After the update, restart the game completely: this version has new files, and `/reload` may not load them.

### The list of loot

- **Click the small button in front of "Total"** in the large gold tracker. The window "Loot of This Session" opens: time, item, how many, and what they are worth, the newest on top.
- **Click a session in the gold history** to see its loot. Click it again to close the list.
- **Nothing moves while you read.** New loot waits, and "3 new" above the list says so.
- **Point at an item** to see its tooltip.

### The second value from TSM

- **You need TSM and its desktop app.** If you have both, the second value is there after the update, without a click.
- **It is what your loot brings** if you sell everything that has a price from TSM at the auction house, and the rest to a vendor. Soulbound and gray items count at their vendor price.
- **It stands in a line of its own** in the gold tracker, in the list of loot and in the tooltip of a saved session. The large number, Total, the best session and the bars go by the vendor price as before.
- **To switch it off,** type `/baggregate options` and click "TradeSkillMaster (TSM)" below "Gold tracker". This counts only for the character you are playing. The price row has a switch of its own.

### Room in the windows

- **Coins, times, buttons and the red X keep clear of each other** in both trackers and both histories, with large letters and large sums too.
- **The number at the top stands in the middle,** and the last coins end where the bar ends.
- **The red X in the histories is a little smaller.** It is as easy to click as before.

### What you should know about the list

- **A session keeps only its last 1,000 lines.** Older ones are gone for good. The window tells you only afterwards. The sums still count everything.
- **Only the last 20 sessions keep their list,** all your characters together. When you save another one, the lowest of the others in the history loses its list for good. The one you have just saved always keeps it. Deleting a session brings no list back.
- **If Reset does not save the session,** for example because it is under one minute, its list is lost too.
- **Sessions from before the update have no list.** A session that is paused while you update goes on with its time and amounts, but what you looted before is not listed. The same goes for what you loot with an older version, if you install one in between.
- **Gold from quests, sales, the mail, trades and auctions** is not in the list, and nothing in the list says so. It does not count in the gold tracker either.
- **Loot that could not be counted is not listed.** Only the tracker and the word "Incomplete" at the saved session tell you about it.
- **Where only coins count, as in Korean,** the list has only coins. The tracker says why, the list does not.
- **An item whose price was still loading at Reset** has "--" in place of its amounts and is in no sum. The session then says "Incomplete", and nothing tells you that this item is the reason.
- **The times are those of your computer's clock,** which can differ from the clock at the minimap.
- **Your saved data gets larger,** by up to 1.2 MB for all your characters together and by up to 60 KB more for each of them. If the game crashes, the lines since your last login or `/reload` are lost, as the session is.

### What you should know about the second value

- **Prices stay as they were when you looted.** While TSM is off or has no prices, your loot counts at its vendor price in the second value, and that stays so. The tracker then says "TSM was off for some of the loot.", and at once if you update in the middle of a session that has items already.
- **While the switch is off,** saved values from TSM are out of sight. They are back when you switch it on again.
- **One odd price from TSM can make the sum huge.** It sets no record. A price that would lift the sum of a session above 100,000,000 gold does not count, and nothing says so.
- **If TSM fails five times,** neither the gold tracker nor the price row asks it again until you log in or type `/reload`. Loot counts for these five times too, so the second price in the price row can go because of it. The second value stays in the gold tracker, but what you loot from then on counts at its vendor price in it, and the note that TSM was off comes.
- **Older sessions have no value from TSM,** and nothing says why.
- **With it the gold tracker is higher** and covers more of what is below it.

### What else has changed

- **The page "Baggregate" has a new order.** Text Size and Reset Position are at the top now, then come the bags and the trackers.
- **Defaults on that page** also switches TSM in the gold tracker on again.
- **The gold tracker can get wider while it is open,** with more than 88,888 gold and from 100 hours on.
- **Every session in the gold history has a tooltip now.** Its last line says what a click does.

## v0.0.14-alpha

For WoW Forever. **Nothing in the price row touches any more.** Coins, words, signs, rings and the gear have clear room around them, with one price and with two, above combined and above separate bags. In v0.0.13-alpha coins could lie over the rings, and signs could stick out of the row.

If you update from v0.0.13-alpha, `/reload` is enough: this version has no new files. If you update from an older version, restart the game completely, because `/reload` may not load the files that have come since then.

### The price row

- **The same clear room** at every size and Text Size, and for large sums too.
- **The price stands in the middle** below its name, and the gear in the middle of its line.
- **The ground behind the row is new:** dark and flat, with a thin bronze line around it. The soft shadow and the darker spot behind the price are gone.

### Switching the price from TSM off

- **Click the gear at the right end of the row, then "Options".** The switch "TradeSkillMaster (TSM)" is now directly below "Size". Before, it was at the lower end of that page.
- **It does the same as before,** and your choice is kept. The menu of the gear itself has no such switch.

### What you should know

- **The row is higher and stands a little further above the bags,** so it covers more of what is there. At size 100% and with normal letters, the 12 signs that are in the row at first now stand in two lines above combined bags, with one price and with two. Before, they stood in one line with a small price. Nothing in the game says so.
- **The row reaches the minimap sooner.** With the game's interface at 100% it covers the lower edge of the minimap from about 61 slots in combined bags on. Before, it was about 72.
- **With 121 to 130 slots in combined bags** and the game's interface at 100%, the row now stands left of the bags with one price too, and not only with two. With little room above the bags it also gets smaller sooner, and while the bank is open it lies over the upper left corner of the bags in a few more cases, nearly all of them on narrow screens.
- **Large sizes can have one more line of signs:** above combined bags 125% with two prices, and 150% with one small price.
- **Above a separate bag,** three types and three rarities now stand in two lines and no longer in one.
- **Above a separate bag the letters can be smaller than before,** at sizes from 110% on and at large Text Sizes. With two prices from about 100 gold on, neither of the two settings makes them larger there.
- **Point at the sign itself.** The free strips above and below it no longer count as the sign.
- **Above a separate bag there is a narrow gap** between the types and the rarities. When the mouse crosses it slowly, the bags look normal for a moment.

### Install

1. Download `Baggregate-v0.0.14-alpha-forever.zip` under Assets, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Restart the game.

To update, replace the old `Baggregate` folder with the new one. If you come from v0.0.13-alpha, type `/reload`. If you come from an older version, restart the game completely, see the top. Your settings, both histories, the places of dragged windows and the sessions in both trackers should be kept. Only if you come from v0.0.10-alpha or older, what you chose in Filter and the side of the bag panel no longer count. After `/reload` a running session goes on, after a restart it is paused until you press Resume. If you come from v0.0.4-alpha or older, the tracker of a session opens once.

### Problems

Report them on the [Issues page](https://github.com/chesterkmr/bagworth/issues), if possible with the text of the Lua error or a screenshot. If loot or XP was counted wrongly, add a screenshot of its line in the chat. If an item has a check although a quest still needs it, report the name of the item and of the quest. If a weapon or a piece of armor has "BoE" or the lock and its tooltip says something else, report the name of the item and what its tooltip says. If a price in the line "TSM" looks wrong, report the name of the item and what TSM's own tooltip says, and add a screenshot. If parts of the price row touch each other or stick out of it, add a screenshot, and say which "Size" and "Text Size" you have chosen in the game's options.

## v0.0.13-alpha

For WoW Forever. **The price row can show a second price: the market value of your items, from the addon [TradeSkillMaster](https://tradeskillmaster.com), TSM for short.** It stands below the vendor price, for everything in your bags or for the sign that you point at.

After the update, restart the game completely: this version has a new file, `TSM.lua`, and `/reload` may not load it.

### The second price

- **You need TradeSkillMaster and its desktop app,** because the market values come from there. Without them the row stays as it was.
- **If you have both, the second price is there after the update,** without a click. To switch it off, open the page "Price Row" in the game's options and click "TradeSkillMaster (TSM)".
- **Two lines,** "Vendor" and "TSM", each with its price. The vendor price is the same as before. There is no sum of both.
- **The line "TSM" leaves out** soulbound items, gray items and items without a price from TSM. So it can be lower than the line "Vendor". If nothing counts, it says "No price".
- **A market value is what sellers ask,** not what buyers have paid. The cut of the auction house is not taken off, so you get less.
- **It is the market value of your realm,** or the average of your region where that is missing. You cannot choose another price, and nothing says how old it is.
- **New prices count** after you log in or type `/reload`.
- **The row is higher with two prices** and covers more of what is above the bags. With many slots it stands left of the bags more often.
- **Without prices from TSM** the switch is gray, and a note beside it says why. Your choice is kept.
- **Defaults** on the page "Price Row" also switches the second price on again.
- **The gold tracker and both histories** go on with vendor prices only.

## v0.0.12-alpha

For WoW Forever. **The tooltip "1 item is in a closed bag." is gone.** The price of a sign still counts all your bags, but only items in an open bag light up, and nothing says any more that some are in a bag that is not open. If none of the game's own bag windows is open, a tooltip still tells you why nothing lights up.

If you update from v0.0.11-alpha, `/reload` is enough: this version has no new files. If you update from an older version, restart the game completely, because `/reload` may not load the files that have come since then.

## v0.0.11-alpha

For WoW Forever. **A slim price row above your bags takes the place of the bag panel "Sell Price".** Point at one of its signs, and the items of that type or rarity light up in your bags, with what they are worth.

After the update, restart the game completely: this version has three new files, `RowLayout.lua`, `Highlight.lua` and `PriceRow.lua`, and `/reload` may not load them.

### The price row

- **It opens and closes with your bags,** directly above them. In the middle is what everything in your bags is worth to a vendor, on the left are signs for six types of items, on the right a ring for each rarity, and at the end a gear.
- **Point at a sign:** its items glow in the open bags, the other slots go dark, and the row shows the name of the sign and what its items are worth.
- **It ends when the mouse leaves the sign.** You cannot keep the glow while you go down into the bags. A click on a sign does nothing.
- **Items without a price light up too,** and nothing says which ones they are. If none of them has a price, the row says "No sell price".
- **Every item belongs to more than one sign,** at least to its type and its rarity. So the prices of all signs together are more than "Sell Price".
- **The better the rarity, the smaller the hole in its ring.** The name of a rarity is there only while you point at its ring.
- **With separate bags** there is one row above one of them. It shows the price of all of them.
- **The row covers what is above the bags,** such as a part of the list of quests, and with many slots the lower edge of the minimap. What lies under it cannot be clicked. The coin at the top of the bags takes the row away.
- **When the price needs more room,** for example from 1,000 gold on, the row gets higher. It gets lower again when it opens anew, when a bag opens or closes, or when you change a setting.
- **Without room above the bags** it gets smaller by itself, down to 80%. If that is not enough, it stands left or right of them, and in rare cases over their upper left corner.

### What is gone, and what counts again

- **The bag panel is gone for everyone,** and there is no way back to it. You no longer see all rarities at once, and the bar and the pictures of the most valuable stacks are gone.
- **Filter is gone, and what you had switched off counts again.** If you had switched gray items off, "Sell Price" is higher after the update. Nothing in the game tells you why. Nothing can be left out of the price any more.
- **The trackers are behind the gear** at the right end of the row: click it, and then the tracker. That is one click more than before, and nothing on the row says so. Whether a tracker is open shows only in that menu.
- **You cannot choose a side of the bags any more.** If you had dragged the panel to another side, that does not count any more. Without an open bag you can still put the row anywhere: drag it by its middle. The place that you had chosen for that stays. The row is wider than the panel was, so near the right edge of the screen it stands further to the left.
- **Nothing flashes or glides any more** when the price changes.
- **If you go back to v0.0.10-alpha,** your old choices in Filter and the side of the panel are still there.

### Size and signs

- **A second page in the game's options, "Price Row",** is below the page Baggregate. "Options" in the menu of the gear opens it, or the button beside "Price row" on the page Baggregate.
- **Size:** 80% to 150%, for signs and letters together. The row never gets wider than your bags, so a larger one can have more lines. Text Size changes only its letters.
- **Seven more signs** are not in the row at first: Left over, Key, Bags, Other gray items, Everything else, BoE and Soulbound. On this page you choose which of the 19 signs are in the row. You cannot change their order.
- **Left over** lights up what has the check in your bags. It is no promise that you can throw these items away, and the row does not say so. Such an item is under Quest Items and Left over, not under its own type.
- **"Open with the bags"** has moved to this page. If you had switched it off, it is still off.
- **Defaults** on each page sets back only what is on that page. Reset Position puts the row back only if you have moved it without an open bag.
- **Text Size** on the page Baggregate now shows a line of the gold tracker as its example.
- **All of it counts for all your characters.**

## v0.0.10-alpha

For WoW Forever. **Weapons and armor in your open bags now show whether they are bound to you:** "BoE" if they bind when you equip them and are not bound yet, a small lock if they are soulbound.

If you update from v0.0.9-alpha, `/reload` is enough: this version has no new files. If you update from an older version, restart the game completely, because `/reload` may not load the files that have come since then.

### "BoE" and soulbound

- **"BoE"** in white, in the lower right corner of the item: the piece binds when you equip it, and it is not bound yet. You can still sell it to other players or give it away.
- **A small lock** on a black disc, in the same corner: the piece is soulbound. "BoE" becomes the lock once the piece is bound, for example after you have worn it.
- **No mark:** the piece does not bind when you equip it, or the game has not told yet how it binds. Nothing shows which of the two it is. In the second case "BoE" comes by itself if the piece binds when you equip it.
- **Only weapons and armor have a mark.** Bags, recipes, mounts, the Hearthstone and everything else have none, also if they are bound. A weapon or a piece of armor has none either if it starts a quest or is left over from one, or if the slot holds more than one.
- **A lock does not keep a vendor from buying the piece.** It only says that the piece is bound to your character.
- **No mark tells you whether your group can still get a piece.** If loot from a boss can still be traded for a while, only its tooltip says so.
- **Everyone has the marks after the update,** unless you have switched off "Item signs" on the page Baggregate in the game's options. They come and go with that switch. You cannot switch them off alone, or choose another corner or size.
- **What the marks mean** is in the tooltip of that switch, below the signs.
- **There are no marks** in the bank, in the bag panel and in addons that replace the game's bags.

## v0.0.9-alpha

For WoW Forever. **Every item in your open bags now has a small round sign** that shows what kind of item it is. **Quest items that a finished quest has left** in your bags have a sign with a check.

After the update, restart the game completely: this version has four new files, `ItemTypes.lua`, `GuardList.lua`, `Leftovers.lua` and `Signs.lua`, and `/reload` may not load them.

### Signs on your items

- **The sign** is in the upper right corner of each item, in the game's own bags and in the keyring. There are ten: a key, "!" for quests, a sword for weapons, a shield for armor, a vial for potions and food, a leaf for reagents, a scroll for recipes, a backpack for bags, a coin for gray odds and ends, and a pouch for everything else.
- **The ring around it** has the color of the item's quality.
- **Everyone has the signs after the update.** To switch them off, use "Item signs" on the page Baggregate in the game's options. It counts for all your characters. It switches off all signs at once, the check too. You cannot choose another corner or size.
- **What each sign means** is in the tooltip of that switch.
- **The type is the game's own.** A few things have a sign you may not expect: Juju Power and Darkmoon cards count as quest items, and the Silver Skeleton Key has the vial.
- **An item that starts a quest** has the "!", also if it is a sword or a recipe.
- **There are no signs** in the bank, in the bag panel and in addons that replace the game's bags.
- **If the addon Simple Item Level** writes its number into the same corner, the sign lies over it. That addon can move its number.

### Items left over from a quest

- **A light sign with a dark check** means that a quest you have done has left the item in your bags. Point at the item: the end of its tooltip says which quest it was.
- **An item gets it** if it stays after you hand in a quest that asked for it, if it starts a quest that you have done, or if it was handed out for a quest or used in it.
- **The check is no promise.** It only says where the item is from. A later quest can still ask for it, and only one of the three texts in the tooltip warns you of that. Whether you keep the item is your own decision. The addon never sells, deletes or moves anything.
- **Quests that you handed in before the update leave no check,** except through items that start one of them: these have it.
- **These never get a check:** 864 items on a list, nearly all because two or more quests name them or because they start a daily quest, what is left of a quest that can be repeated, what can be sold or is not bound to a quest, unless it starts one that you have done, an item that two quests have handed out to your character, and an item that was handed out for a quest if that is not certain. Nothing in the game says why.
- **No item has a check** for five seconds after logging in, `/reload` or a loading screen, and while a failed quest without goals is in your log.
- **While a quest in your log asks for the item,** offers it for use or has handed it out, the item has no check.
- **If you get more of an item than was left over,** the check is gone until another quest leaves some of it.
- **What is left over is noted for each character,** also while the signs are switched off.
- **If you go back to v0.0.8-alpha,** the quests that you hand in there leave no check, except through items that start one of them.

### The highlight in the bags

- **Point at a row** and the other slots go dark up to their edge: the darkening now also covers the gold frame of quest items and the light of new items.

## v0.0.8-alpha

For WoW Forever. **A session is now named after the place where you spent the most time,** in the gold history too, and no longer after the place where you pressed Start. **Reset in the XP tracker now saves the session** to a history of its own and no longer throws it away.

After the update, restart the game completely: this version has three new files, `Zones.lua`, `HistoryWindow.lua` and `XPHistory.lua`, and `/reload` may not load them.

### Dungeons and other places, in both histories

- **Only counted time decides the name.** If you wait an hour in a city for a group and are in the dungeon for 40 minutes, the session is named after the city. The day is still the one on which you pressed Start. Where you pressed it is no longer told.
- **A sign in front of the name** marks a dungeon (a blue swirl), a raid (the same swirl in green) or a battleground (crossed swords). An open zone has none. Dungeon and raid differ only by color. If you cannot tell the two apart, point at the session: the tooltip has the word.
- **A plus and a sign behind the name,** as in "The Barrens +", mean that a dungeon, a raid or a battleground was part of a session that is named after an open zone. A session named after a dungeon does not say in its row that you were elsewhere too, not even in a second dungeon.
- **Point at a session** to see its places with their time: the one that names it, and up to two more with at least a minute. If only one open zone would be named, neither history shows any places: an XP session then shows its amounts without them, and a gold session has no tooltip, unless it is incomplete.
- **"Other places"** is the time in all the rest, if it is a minute or more. Which ones they were is not saved. If a dungeon is among them, the row has no plus for it, and nothing names it. If only one open zone would be named, this line is missing too, even if you spent more than a minute elsewhere, in loading screens or where the game told no name.
- **Loading screens** belong to no place. After many of them, for example in an evening of battlegrounds, "Other places" can appear although you were nowhere else.
- **Runs are not counted.** Two runs of one dungeon are one place with one time. If you die and walk back, the time outside counts for the zone there.
- **Which zone a dungeon lies in** is not told, because the game does not tell the addon. The wing is not told either where the game has one name for all of them, as in the Scarlet Monastery and Dire Maul.
- **There is one best session for everything.** Dungeons and open zones are not compared apart, although they can bring very different amounts.
- **If the game hides in a battleground or in a fight where you are,** that time counts as the open zone whose name it does tell, without a sign. If it tells no name at all, the time belongs to no place, like that of a loading screen. No session is lost by it.
- **Sessions you saved before this update** have no sign and no places, also if they are named after a dungeon, and nothing in the window says why.
- **A session that is running or paused during the update** counts as an old one until its Reset. So the first session of each tracker and character can lack its sign.
- **One dungeon can have two names in the list,** such as "The Deadmines" in a session from before this update and "Deadmines" in a new one. The game itself has both.
- **If you go back to v0.0.7-alpha** and let a session count there, it is an old one too after you update again: no sign, and the name of the place where you pressed Start. Sessions that are saved already keep their sign.

### The XP history

- **A new History button** in the large XP tracker opens it: your finished XP sessions in one list for all your characters, the one started last on top, each with its place, day, length, levels, character and XP per hour. Two characters with the same first name look alike.
- **It opens only there.** While the XP tracker is small, closed or switched off, you cannot open it. If it is already open, it stays open when you make the tracker small or close it.
- **It closes** with Escape, when you close the game's options, and when you lose control of your character, for example through fear, as the gold history does.
- **The best XP per hour** stands at the top. It only counts sessions of at least 10 minutes whose last level is your present level or up to 2 below it, from any of your characters, because XP per hour grows with the level. All others stay in the list without a bar, however good they were.
- **When you reach a new level,** the best number can get smaller, because the best session is then too far below your level. The list keeps it.
- **The 10 minutes** are only named when you point at a session that is shorter, and in the window while there is nothing to compare. After Reset, the tracker says "Saved to the history." about a short session too, and not that it will never be the best one.
- **One large quest** can still make a session of just over 10 minutes the best one, and nothing marks that. You can delete such a session.
- **Point at a session** to see how much of its XP came from kills, quests and other sources, and why it is not compared. The red X deletes it, after a question.
- **Rested XP is not kept,** and nothing in the history says so, although it makes a session faster. The sessions you save with this version will never show it.

### Reset in the XP tracker

- **The line under the bar** says "Saved to the history." or why the session was not saved: it was under one minute, nothing was counted, or it made less than 1 XP per hour. Pointing at Reset names only the first two reasons beforehand.
- **XP sessions that you reset before this update are gone.**
- **An XP session that you started before this update** is not lost. After Reset it stands in the history with the day of the Reset, "Unknown" as the place, and only its last level.
- **If the game crashes,** the sessions saved since your last login, logout or `/reload` are missing from the history, as with gold.
- **If you go back to v0.0.7-alpha,** it does not show your saved XP sessions, and its Reset throws the session away. After you update again, the saved ones are back.

### The rest

- **When you switch the XP tracker off,** its history closes too. What is saved is kept, but you can delete from it only after you switch the tracker on again. Switching one tracker off does not touch the history of the other.
- **Text Size and Reset Position** on the options page count for both histories.
- **On a small screen** there is no room for both trackers, both histories and the bag panel at once. The one you open last then lies over another. A click brings the other to the front, and you can drag them.
- **The XP tracker is wider** in some languages, such as German, French and Russian, because of its third button, and so is its small window. In English it is wider only with very large text.

## v0.0.7-alpha

For WoW Forever. When you point at a row of the bag panel, its items now stand out in your open bags and the other slots go dark. Before, neither could be seen.

### The coin at your bags

- **A small button with a gold coin** is now at the top of your bags, left of the X. One click opens the bag panel, the next one closes it. While the panel is open, the button is pressed in and has a gold frame. After the update everyone has it, also with "Open with the bags" switched on, and there is no option to hide it.
- **What you click counts until the last bag closes.** The next time you open your bags, "Open with the bags" decides again, and nothing in the game says so. To keep the panel closed for good, switch that option off.
- **With separate bags** the coin is only on the backpack. If you close only the backpack, the coin is gone and the panel stays. It closes with the last bag, with Escape or with `/baggregate`.
- **The sticks of a controller** skip the coin. Use the mouse or `/baggregate`. After `/reload` in a fight their steps to the side do land on the coin, until you log in or type `/reload` again.
- **With an addon that replaces the game's bags** there is no coin. Another addon with a button of its own in the same place can cover the coin. `/baggregate` works in both cases.
- **Its tooltip** says "Sell Price", like the title of the panel, and does not name Baggregate.

### The bag panel

- **When you swap a bag or switch between combined and separate bags,** the panel stays as you left it, open or closed. Before, "Open with the bags" decided then. If you take off the only bag that is open, the panel closes with it.
- **When no side of the bags has room,** for example with the bank open, the panel still covers the top of your bags, but in line with their left edge and no longer with their right one. So the coin and the X stay free. With combined bags it now covers the menu of the bag's picture and most of the search field. A click on the coin takes the panel away. It now opens in front of the bags, which could cover its lower part before. The bags can still lie in front of it if a much larger amount or a larger text takes the last room, or if you open one more separate bag while it lies there: close it with the coin and open it again. A very wide panel, very large text, or bags that the game has made smaller can still make it cover the coin. Then close it with `/baggregate` or Escape.

## v0.0.6-alpha

For WoW Forever. **A right-click at the minimap now opens the options, and no longer the XP tracker.** Open the XP tracker with the XP button on the bag panel or with `/baggregate xp`. A click still opens the gold tracker. The options are new in this version.

### The options page

- **Where it is:** in the game's options, under AddOns, as the page Baggregate. `/baggregate options`, the new last entry in the menu of Filter, and a right-click on the entry at the minimap open it too.
- **In a fight** these three do not open it. The chat says so, and the page does not open by itself later. Through the game's own menu it should still open.
- **The search** in the game's options does not find these settings.
- **Nothing changes until you touch a setting,** apart from the right-click and the new entry in Filter.
- **Closing the game's options** also closes your bags, the bag panel and the history. If nothing was open, the game's menu appears. The game does this after every page of its options.

### Settings

- **Open with the bags** can be switched off. Then you open the bag panel with `/baggregate`. It still closes with the bags.
- **Item highlight** is how the items of a row stand out in your bags while you point at it: Glow as before, Strong glow, White frame, Only darken the rest, or Off. With Off, nothing says any more that some of the items are in closed bags.
- **Text Size** sets the text of the bag panel, the menu of Filter, the trackers and the history. It replaces the game's Text Scale there, unless you leave it at "Same as the game". Tooltips and the boxes that ask keep the game's size, and the page itself does not grow.
- **Gold tracker** and **XP tracker** can each be switched off.
- **What counts for whom:** the two tracker switches count for the character you are playing, all other settings for all your characters.

### A tracker that is switched off

- **Its button, its window and its part of the entry at the minimap are gone,** and nothing is counted. What you loot or gain in XP in that time is never added later.
- **Its session is paused and kept.** Only the options page mentions it, and no line in the chat reminds you of it.
- **Without the gold tracker** the history cannot be opened. It is kept. A click at the minimap then opens the XP tracker, and with both trackers off the bag panel.
- **When you switch it on again,** its window opens at once if it was open before. The session stays paused, and nothing is counted until you press Resume. The page says "Your session is paused." beside the switch, except for an XP session at level 60.

### Reset Position and Defaults

- **Reset Position** moves the bag panel back to where it stood at first for all your characters, and the trackers and the history for the one you are playing. The places you chose are lost. It asks first.
- **Defaults** sets everything on the page back, the tracker switches only for the character you are playing. Filter, window places, sessions and the history stay. It asks first.
- **"All Settings"** in the question of the game's own Defaults button resets this page too, without naming Baggregate.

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

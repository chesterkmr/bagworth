# Baggregate

A World of Warcraft addon that shows what your bags are worth to a vendor: everything together, and one kind of item while you point at its sign, such as weapons, reagents or green items. A second window tracks how much gold per hour you loot and lists every coin and item with its time, and a third one tracks how much XP per hour you gain. Both have a history, a window that keeps the finished sessions and shows the best one. In your bags, a small sign on every item shows what kind of item it is, and a check marks quest items that a finished quest has left. If you also have the addon [TradeSkillMaster](https://tradeskillmaster.com), a second price shows the market value of what is in your bags and of what you loot.

For WoW Forever. **In development.**

## What it does

Open your bags, and the price row opens directly above them. It closes with the last bag. In its middle stand "Sell Price" and what everything in your bags is worth to a vendor. Left of the price are round signs for types of items, right of it a ring for each rarity, and at the right end a gear. With TradeSkillMaster there can be [a second price](#the-second-price) below the first one.

- **Point at a sign** to see its items. In the open bags they glow, each in the color of its own rarity, gray and white ones white, and every other slot goes dark, empty ones too. The middle of the row then shows the name of the sign and what its items are worth. The [settings](#settings) offer other looks than the glow, and Off.
- **All of it ends when the mouse leaves the sign.** You cannot keep the glow while you go down into the bags to click an item. A click on a sign does nothing.
- **Items without a vendor price light up too.** So you may see ten items light up of which only seven are in the price, and nothing says which. If none of them has a price, the row says "No sell price".
- **Every item belongs to more than one sign,** at least to its type and its rarity. So the prices of all signs together are more than "Sell Price", and nothing in the game says so.
- **Nothing can be left out of "Sell Price".** It counts all the bags you carry, open or not, and also what belongs to no sign in the row. It does not count the bank and the keyring.
- **A sign is faint** while your bags hold nothing for it. Point at it, and the row says "None in your bags". So it is with the sign for keys if all of them are in the keyring.
- **The price counts all your bags, but only items in an open bag can light up.** If some of the items are in a bag that is not open, nothing says so. Items light up only in the game's own bag windows, and if none of them is open, a tooltip tells you that.
- **While the game is still loading prices,** the row says "Loading..." and dims the price. When something in your bags changes, the price follows at once, and nothing flashes.

The vendor prices are the ones the game lists.

### The second price

With the addon TradeSkillMaster, TSM for short, two lines stand below "Sell Price" or the name of a sign:

- **"Vendor"** is the price that this page otherwise calls "Sell Price". TSM never changes it.
- **"Auction"** is the market value of the same items in the auction house. There is no sum of both.

[Pricing data from TradeSkillMaster](https://tradeskillmaster.com).

Up to v0.0.15-alpha "Auction" was called "TSM", here and in the gold tracker. It is the same price, and nothing in the game says that it has a new name.

**You need TSM's desktop app too,** because the market values come from there. New ones count after you log in or type `/reload`. If you have both, the second line is there without a click. To take it away, click the gear at the right end of the row, then Options, and then "Auction prices" directly below "Size".

**Point at the line "Auction"** to see what this price is, what is left out, and where it comes from:

- **Nothing marks the line** as something to point at. Only when the mouse is on it, a light strip appears behind it. A click does nothing.
- **The tooltip waits for a moment,** so that it does not come each time you move the mouse from the types to the rarities. If you rest on the line on your way, it comes too.
- **It has no amount.** That stands beside the word.
- **While no bag is open,** point at the middle of the row. The tooltip about dragging says the same below.
- **The game cannot open the address** in the tooltip.

What you should know about the line "Auction":

- **It can be lower than "Vendor".** It counts only what is not soulbound, not gray and has a price from TSM. The rest adds nothing, not even its vendor price. Items that TSM does not know have no price either.
- **"No price"** means that none of the items counts for TSM. Poor and Soulbound always say so. Nothing shows which items have no price.
- **A market value is what sellers ask, not what buyers have paid.** For some items it is far more than buyers pay.
- **The cut of the auction house is not taken off.** You get less than the line says. Only the tooltips of the switches in the [settings](#settings) tell you that.
- **It is the market value of your realm,** and where that is missing the average of your region. You cannot choose another price. Nothing says which of the two it is, or how old it is.
- **An item "of the ..." counts like the one without that part of its name,** and an item with used charges counts like a full one. Nothing says so.
- **Both prices are pale while the game is still loading,** also if that of TSM is final. An item whose rarity the game has not told yet is missing in the line "Auction" until then.
- **If you enchant a "BoE" piece in your bags,** it is bound from then on. The line "Auction" can still count it until something else changes in your bags.

The gold tracker shows market values too, by a rule of its own and with a switch of its own, see [The second value](#the-second-value). The tooltips of your items and the XP tracker show none.

**Without a second line** the row has one price and no name in front of it. Above a separate bag it is then lower. Above combined bags it can be lower too, with fewer signs or at another size. But with the 12 signs that are in it at first, at size 100% and with normal letters, it is just as high. Nothing in the row says why there is only one price, or that there could be a second price. Only the page Price Row does. These are the reasons:

- **TSM is not installed, or it is switched off** in the game's addon list, or the game has not loaded it, for example because it is out of date.
- **TSM has no prices,** for example without its desktop app. Baggregate finds out with four common items: Linen Cloth, Copper Ore, Light Leather and Peacebloom. If TSM has a price for none of them, neither for your realm nor for your region, there is no second line, even if it has one for another item.
- **Another addon has started TSM after you logged in.** Then TSM has no prices until you log in again or type `/reload`.
- **TSM has failed five times,** with items in your bags and with looted ones in the gold tracker taken together. The second line then stays away until you log in again or type `/reload`. Both pages of the settings say "TradeSkillMaster keeps failing. Type /reload to try again." Before the fifth time, an item at which TSM fails counts as one without a price, and nothing says so.

### The signs of the row

| Sign | What lights up | In the row at first |
|---|---|---|
| Weapons, Armor, Consumables, Reagents, Recipes | Items whose [sign in your bags](#signs-on-your-items) has the same picture | Yes |
| Quest Items | Items with the "!", and those that a finished quest has left | Yes |
| Left over | Items with the check, see [Left over from a quest](#left-over-from-a-quest) | No |
| Key, Bags, Other gray items, Everything else | Items whose sign in your bags has the same picture | No |
| BoE, Soulbound | Weapons and armor with this mark, see [BoE and soulbound](#boe-and-soulbound) | No |
| Six rings, from Poor to Legendary | All items of this rarity | Yes |

- **At first the row has 12 of the 19 signs.** You can put in the others, and take any of them out, on the page Price Row in the [settings](#settings). Until then, a key or a mount belongs only to the sign of its rarity. You cannot change their order.
- **The rings** have the colors of the rarities, also those that you have chosen yourself in the game's options. The better the rarity, the smaller the black hole in its ring: Poor is a thin ring, and Legendary has no hole at all. The name of a rarity stands in the row only while you point at its ring.
- **An item that is left over from a quest** lights up under Quest Items and Left over, and not under its own type. A left over potion does not light up under Consumables.
- **A sign ends a little outside its circle.** What is free above and below the signs belongs to none of them. Where types and rarities stand below the price, such as above a separate bag, there is also a narrow gap between the two. When the mouse crosses it slowly, the bags look normal for a moment, as they do when it crosses the price.
- **Left over is no promise** that you can throw the items away, as little as the check in the bags is. The row does not say so.
- **Left over, BoE and Soulbound** work also while "Item signs" is switched off. Then nothing in the bags shows why an item lights up.
- **Some words are English in every language of the game:** "Left over", "BoE", "Other gray items", "Everything else", "Bags are empty", "None in your bags", "Auction", "No price", and our own sentences in tooltips and settings. Where the game's name for a type is too long for the row, its shorter one stands there, such as "Verbrauchbares" in German.

### Where the row stands

- **It is as wide as the bags below it.** With separate bags there is one row above one of them, and it shows the price of all of them. While a bag is open, you cannot move it.
- **It covers what is above the bags:** a strip of the game world and of the list of quests. With many slots in combined bags, from about 61 on with the game's interface at 100%, it also covers the lower edge of the minimap. What lies under the row cannot be clicked.
- **Above combined bags the 12 signs that are in the row at first stand in two lines,** at size 100% and with normal letters, with one price and with two. Above a separate bag a second price makes the row higher, and above combined bags it can do so with fewer signs or at another size. It grows upward, so it covers no bag for it.
- **It gets higher when the price needs more room,** for example with 11 signs and one price from about 10 gold on: the signs then stand in two lines. It gets lower again only when it opens anew, when a bag opens or closes, or when you change a setting. While you point at a sign, no sign moves for a new price, and one that is too wide has smaller letters until then.
- **Without room above the bags** the row gets smaller by itself, down to 80%. If that is not enough, for example with 121 to 130 slots and the game's interface at 100%, it stands left of the bags in a narrow form, or else right of them. With that many slots it does so with one price and with two. Nothing says why the row is smaller or stands there. If there is no room either, for example because the bank is open on a narrow screen or with the game's interface enlarged, it lies over the upper left corner of the bags. It then covers their title and part of the search field. With combined bags the coin and the X stay free.
- **The coin** at the top of your backpack, left of the X, closes and opens the row while the bags are open. What you click counts until the bags close. With separate bags the coin is only on the backpack, and the sticks of a controller skip it. In the [settings](#settings) you can switch off that the row opens with the bags.
- **`/baggregate`** shows or hides the row, also while the bags are closed. Use it if another addon replaces the game's bags: the row then has all prices, but nothing lights up.
- **While none of the game's bags is open,** the row is as wide as above combined bags and stands a little below the middle of the screen. Drag it by its middle to any place. It opens there the next time none is open, for all your characters. Right-click its middle to put it back. Escape closes the row too.

### The gear

The trackers are behind the gear at the right end of the row, and so are the settings of the row. Nothing on the row says so, and the gear has no tooltip.

- **Gold tracker** and **XP tracker** open and close a tracker. The check beside them shows whether it is open, and nothing else on the row does. The menu stays open until you click somewhere else.
- **Options** opens the page Price Row in the [settings](#settings). In a fight it only writes a line into the chat.
- **A tracker that you have switched off** is not in the menu. If both are off, a click on the gear opens the page Price Row at once.

## Signs on your items

Every item in your open bags and in the keyring has a small round sign in the upper right corner. The picture says what the item is:

| Sign | What it is on |
|---|---|
| Key | What the game counts as a key, also if it belongs to a quest |
| "!" | Quest items, items that start a quest, and what else the game counts as a quest item, such as Juju Power, Darkmoon cards, class books and Un'Goro Soil |
| Sword | Weapons, tools that are held like one, such as a Mining Pick, arrows and bullets |
| Shield | Armor that any character can wear, also if yours cannot |
| Vial | Potions, food, bandages and other things that are used up, among them a few that you may call armor or a key, such as a Mana Agate and the Silver Skeleton Key |
| Leaf | Cloth, leather, ore, herbs, meat and other reagents |
| Scroll | Recipes and books that teach something |
| Backpack | Bags, quivers and ammo pouches |
| Coin | Gray odds and ends |
| Pouch | Everything else, such as mounts, pets, lockboxes and the Hearthstone |

If more than one fits, the one that stands higher in this list counts. So a sword or a recipe that starts a quest has the "!", and nothing on it shows what else it is.

- **The ring around the sign** has the color of the item's quality, also one that you have chosen yourself in the game's options. On gray and white items it is thinner and dimmer. Gray weapons and armor keep their sword or shield, with a gray ring.
- **No sign** means that the slot is empty, or that the game has not told yet what the item is. Then the sign comes by itself.
- **Signs get dark with their slot,** for example while you search, while the bank is open, or while you point at a sign of the price row.
- **What a sign means** is only told here and in the tooltip of the switch in the [settings](#settings). Pointing at an item does not tell it, unless the item is left over from a quest. In the tooltip of the switch the vial is mirrored.
- **Only the game's own bags and the keyring have signs.** The bank has none. If another addon replaces the game's bags, there are none either, and nothing in the game says so. Only the line in the tooltip of an item that is left over from a quest can still appear there.
- **Cosmetic items** have four pale corners in the game. The sign covers most of one of them, and on weapons and armor "BoE" or the lock covers a second one.
- **The addon Simple Item Level** can write its number into the same corner. The sign then lies over it. That addon can move its number to another corner. It also marks what is bound, with a blue diamond in the lower left corner. A soulbound weapon or piece of armor then has two marks, the diamond and our lock.

The signs are on from the start, together with "BoE" and the lock. One switch in the [settings](#settings) is for all of them.

### BoE and soulbound

Weapons and armor can also have a mark in the lower right corner, where a stack has its number:

- **"BoE"** in white means that the piece binds when you equip it, and that it is not bound yet. You can still sell it to other players or give it away.
- **A small lock** on a black disc means that the piece is soulbound. "BoE" becomes the lock by itself once the piece is bound, for example after you have worn it.
- **No mark** means that the piece does not bind when you equip it, or that the game has not told yet how it binds. Nothing shows which of the two it is. In the second case "BoE" comes by itself if the piece binds when you equip it. The few pieces that bind when you use them have no mark either.

What you should know about them:

- **A lock does not keep a vendor from buying the piece.** It only says that the piece is bound to your character. You can sell it to a vendor as before, and it counts in the price row as before.
- **No mark tells you whether your group can still get a piece.** Some loot from a boss can be traded for a while with players who could have looted it too. Only the tooltip of the piece says so.
- **Only weapons and armor have marks.** Bags, recipes, mounts, the Hearthstone and everything else have none, also if they are bound or will be.
- **A weapon or a piece of armor that starts a quest** has the "!" and no mark. One that is left over from a quest has the check and no mark.
- **If a slot holds more than one,** only their number is there. So a bound stack, for example of Ice Threaded Arrows, has no lock.
- **If you enchant a "BoE" piece in your bags,** it is bound from then on. "BoE" can stay there until something else changes in your bags.
- **"BoE" is the same in every language of the game.** The tooltip of the switch in the [settings](#settings) explains it in the words of your game.
- **There are no marks in the bank,** and none if another addon replaces the game's bags. Nothing in the game says so.

The marks get dark together with their signs. You cannot switch them off alone, or choose another corner or size.

### Left over from a quest

A light sign with a dark check, instead of the usual one, says that a quest you have done has left this item in your bags. Point at the item, and the end of its tooltip gives the reason:

- **"Left over from ..."** and the name of the quest: you handed in that quest, and some of what it asked for is still there, for example one fang too many.
- **"Starts ..., which you have done."** The item is bound to you and starts a quest that you have done and that cannot be repeated. This works for any type of item, and also if you did the quest before you installed Baggregate. If the game does not tell the name, it says "Starts a quest that you have done."
- **"Belongs to ..., which you have done."** The item was handed out for that quest or used in it. A second line says "A later quest may still ask for it."

**The check is no promise that you do not need the item any more.** It only says where the item is from. A later quest can still ask for it. The addon looks at the quests in your log and at a list of 864 items that never get a check: 640, nearly all because two or more quests name them, and 224 that start a daily quest. That list can lack a quest, and a quest can need an item without naming it. The first two reasons do not warn you of that in the game. So whether you keep an item is your own decision. Baggregate never sells, deletes or moves anything.

Four cases are known in which a check can be wrong:

- **The game cannot describe a quest in your log.** That quest then counts as one that asks for nothing. An item that only this quest needs can have a check.
- **Two quests hand out the same item,** the list does not know it, and for one of the two it was not certain that it handed the item out, see below. The check can then come after one of them is done although the other one still needs the item, whichever you accepted first.
- **An item starts a daily or weekly quest,** the game does not say that this quest can be repeated, and the list does not know it. The item then has the check after the first time, although you may need it again the next day.
- **You get a quest item in the second in which you accept another quest,** for example from somebody you talk to, from a spell or from a roll. The addon then takes it for an item of the quest you accept, and it can have the check after that quest although its own quest still needs it. What you get in a trade or by mail is not meant.

These never get a check, and nothing in the game says why:

- **The 864 items of the list,** also if you have done all of their quests.
- **What quests have left that you handed in before you installed this version,** except items that start a quest which you have done.
- **What is left of a quest that can be repeated,** daily and weekly ones too, because you may need it the next time.
- **What can be sold or is not bound to a quest,** letters and keys, unless they start a quest that you have done, and what a finished chain of quests no longer needs.
- **What is left of a quest that you handed in without its window,** for example with the help of another addon.
- **An item that was handed out for a quest, if that is not certain.** It is not certain if you had such an item already, if somebody in your group was starting the quest and you joined in, if there was no Accept button, or if you accepted the quest before the update. The same goes if, in the five seconds before you accepted the quest, you looted something, saw a loading screen, or accepted, handed in or abandoned another quest. If the game offers the item for use in that quest, it can have a check all the same.
- **An item that two quests have handed out to your character,** also after both are done, because Baggregate does not know which quest has which piece.
- **Everything that has nothing to do with a quest,** such as a recipe, a mount or a toy that you know already.

And a check can come later or go again:

- **For five seconds after logging in, `/reload` or a loading screen,** and until the game has told what the quests in your log ask for, no item has a check. It shows its usual sign until then. On a slow computer the five seconds begin when the game has loaded your bags.
- **A failed quest in your log** can lose its goals. As long as such a quest is there, no item has a check at all. The same goes for a quest of which the game says nothing about its goals. Nothing tells you which quest it is.
- **While a quest in your log asks for an item of that name,** offers it for use or has handed it out, the item has no check.
- **If you get more of an item than was left over,** the addon forgets that it was left over. The check is gone until another quest leaves some of it. The same goes for an item that goes and comes back in the first five seconds after a loading screen, for example into the bank and out again. And if a loading screen begins while a quest is taking its items, what it leaves of them can lose the check. The same goes for what is left of an item if some of it goes in these five seconds and a second loading screen begins before they are over.

What is left over is noted for each character.

## The gold tracker

The gold tracker measures a farming session: what you loot, and how much gold per hour that makes. Open and close it with the [gear](#the-gear) on the price row, with `/baggregate tracker`, or [at the minimap](#at-the-minimap).

- **Start** begins a session, **Pause** and **Resume** interrupt it, and **Reset** ends it: without asking, it saves the session to the [gold history](#the-gold-history) and clears the tracker. Pointing at Reset tells you so, and that sessions under one minute or with nothing counted are not saved. After the click, the line under the bar says "Saved to the history." or why the session was not saved, until you press Start, type `/reload` or log out. Only time and loot of a running session count.
- **The number at the top** is coins and items divided by the counted time, as gold per hour. It appears after one minute. From 1 gold up it is rounded down to full silver.
- **Coins** are the coins you loot, in a group only your own share, whoever loots the corpse. From the first share until Reset, the window says "Coins: your share, whoever loots." Three notes go before it and then stand there instead: "Some loot could not be counted.", the one about the first minute, and, with the [second value](#the-second-value), "Auction prices were off for some loot."
- **Items** is the vendor price of every item you loot, whatever its quality. No other prices count here, also not those of TradeSkillMaster, which have [a line of their own](#the-second-value). An item counts once, when you loot it. Selling, using or destroying it later changes nothing.
- **Total** is both together. The small button in front of it opens [the list of loot](#the-list-of-loot).

What you buy, craft, get from a quest, the mail, a trade, the bank or an auction, and refunds do not count. What comes out of an opened container or a disenchanted item counts as loot too, even if that item was counted before.

While the price of a looted item is still loading, a note says so, and the item is added when the price arrives. If the game hides a loot message, or one about your coins cannot be fully read or names a second amount, such as a share for the guild bank, that loot does not count, and the window says "Some loot could not be counted."

The tracker reads the game's loot messages. In Korean, looted and bought items have the same message, so only coins count there, and the window says so. The same goes for any other language with one text for both.

- **The red arrow** beside the X makes the window small, and large again. Small, it shows the number, the time and one button that starts, pauses and resumes. Point at the window to see the amounts and every note. With the [second value](#the-second-value) this tooltip is about twice as high, because it also says what that value is and where it comes from. The small window does not show that there is a note, not even "Some loot could not be counted.", and it does not light up when something is counted. If you click its button by accident, the session is paused: "Paused" appears, and what you loot from then on does not count.
- **Reset, History and the button of the list** are in the large window only. A history or a list that is already open stays open.
- **The X** closes the window, and the session goes on. Nothing on the screen then shows that a session is running. Point at the X to see how to open the window again.
- **After logging in and after `/reload`** the window is as you left it: open or closed, small or large. If the session is paused and the window is closed, one line in the chat says so a few seconds after each login. After `/reload` there is no such line.

The tooltip of the small window hangs below or above it, and beside it where there is no room for that. The tooltip of "Auction" in the large window does the same, and so does that of the small XP tracker. If the game hides the size of its tooltip from addons, which it may do in fights and dungeons, these tooltips and those of "Auction" in the list of loot and in the price row hang at their usual place without looking for room, and can lie over a part of the window or of the price row.

You can drag the window. Windows that you have never dragged open side by side with their upper edges in line, as long as there is room. A small window that gets large keeps its upper left corner and may cover what is below it. At the lower edge of the screen it moves up as far as it must, and back when you make it small again.

The window can get wider while it is open: with an amount above 88,888 gold, and from 100 hours on. It gets higher when the second value from TradeSkillMaster comes, and lower when you switch that off. With large letters it also gets a little wider with it. Its upper left corner stays where it is.

The gold tracker stays open when the bags close and when you press Escape. Each character has its own session. After logging out it is paused until you press Resume, and after `/reload` it goes on by itself. If the game crashes, everything since your last login or `/reload` is lost, the lines in the list of loot too.

### The list of loot

The window "Loot of This Session" has a line for every coin and item of a session, the newest on top. The small button in front of "Total" in the large gold tracker opens and closes it. A click on a session in the [gold history](#the-gold-history) shows the loot of that one in the same window.

- **A line** has the time, the icon, the name, how many you got at once, and what all of them together are worth to a vendor. Lines are never joined, so an item that you loot ten times has ten lines, and nothing adds them up. "Coins, your share" is your part of the coins of a group. Point at an item to see its tooltip. A click on a line does nothing.
- **Words in place of an amount:** "Loading..." while the game has not told the price yet, and "No sell price" for what no vendor buys. The name can say "Loading..." for a moment too, above all after you have logged in.
- **The time is that of your computer's clock,** with 12 or 24 hours as you have set the clock of the game. It can differ from the clock at the minimap. If the loot is from more than one day, each day stands above its own lines.
- **What does not count in the gold tracker has no line,** such as gold from quests, sales, the mail, trades and auctions. Nothing in the list says so. Loot that the tracker could not count has no line either. The tracker says "Some loot could not be counted.", but the list of the running session does not. Where only coins count, as in Korean, the list has only coins, and only the tracker says why.
- **Nothing moves while you read.** While the mouse is on the list, or while you have scrolled down, new loot waits, and "3 new" with an arrow stands above the list. The sum at the top goes on. Click "3 new", or move the mouse away while the list is at its top, and the new lines come in and light up for a moment.
- **Only the last 1,000 lines of a session are kept.** Older ones are gone for good, and the window tells you only afterwards: "Only the last 1,000 are listed. The sum counts all."
- **A missing line never changes an amount.** The sum at the top, the gold tracker and the history count all of your loot, listed or not.
- **When you press Reset,** the window goes on to show the same loot, now as that of the saved session. If the session is not saved, for example because it is under one minute, its list is lost too.
- **If you update in the middle of a session,** time and amounts go on, but what you looted before has no line: "Loot before the update is not listed. The sum counts it." The same goes for what you loot with an older version of Baggregate, if you install that in between. If no vendor buys any of that, the window does not mention it at all.

The window opens beside the one you clicked in, on the side with more room, and you can drag it, by its lines too. It closes with its X, with Escape, when you lose control of your character, when you switch the gold tracker off, and with `/reload`. It stays open when you close the bags or the gold tracker, or make that small.

The lists make your saved data larger: by up to 1.2 MB for all your characters together, and by up to 60 KB more for each of them.

### The second value

With the addon TradeSkillMaster, TSM for short, and its desktop app, the gold tracker also shows what the same loot brings if you sell everything that has a price from TSM at the auction house, and the rest to a vendor. The line "Auction" below the number at the top is that value per hour. The row "Auction" below Total is its sum. In the list of loot each line then has two amounts, under "Vendor" and "Auction". The small window has the line too, and its tooltip the sum.

[Pricing data from TradeSkillMaster](https://tradeskillmaster.com).

If you have both, the second value is there without a click. To take it away, type `/baggregate options` and click "Auction prices" below "Gold tracker". That counts only for the character you are playing. The second price of the [price row](#the-second-price) has another switch, and neither changes the other.

- **"Auction" is not what you have earned with auctions.** Gold from your own auctions counts neither here nor in Total. The word alone does not say so, but pointing at it does say what it is.
- **Point at the line or the row "Auction"** in the large window, or in the list of loot at the line on top or the word above the amounts, to see what the value is and where it comes from. Here the tooltip comes at once. Nothing marks these places as something to point at. In the list with the largest letters the tooltip can lie over a part of the window, if there is no room beside it.
- **The tooltip of an item in the list** is the game's own and does not say where the price comes from.
- **Everything else goes by the vendor price as before:** the number at the top, Coins, Items, Total, what is saved, the best session and the bars in the history.
- **It leaves nothing out.** Coins count as they are. Gray items, quest items, what is soulbound as soon as you pick it up, and items without a price from TSM count at their vendor price. So does an item of which the game does not tell how it binds. In the list the tooltip of such an item ends with "No auction price: counted at its vendor price." The line "Auction" of the price row is different: there these items add nothing.
- **A piece that binds when you equip it** counts with its price from TSM, also if you wear it later.
- **It can be lower than Total,** because an item can bring less at the auction house than at a vendor.
- **"No price"** in the list means that neither a vendor nor TSM has a price for the item.
- **Each price stays as it was when you looted the item.** If the game had to load the item first, it is the price from the moment in which that was done. New prices from TSM change nothing that is already counted.
- **The market value is the same as in the price row:** what sellers ask, on your realm or else in your region, and without taking off the cut of the auction house.
- **One odd price from TSM can make the sum huge.** It sets no record, because the best session goes by the vendor price. A price that would lift the sum of a session above 100,000,000 gold counts as none, and nothing says so.
- **While TSM is off or has no prices,** what you loot counts at its vendor price in this sum, and that stays so when TSM is back. The window then says "Auction prices were off for some loot." The same goes for items from before the update, and for what you loot with an older version of Baggregate in between.
- **While the switch is off,** the window looks as without TSM, and values that are already saved are out of sight. They are back when you switch it on again.
- **TSM has failed five times,** with looted items and with those in your bags taken together: neither the gold tracker nor the price row asks it again until you log in or type `/reload`. The second price of the price row is then gone. A second value that is already there stays in the gold tracker, but what you loot from then on counts at its vendor price in it.
- **The window is higher with it** and covers more of what is below it: two lines when it is large, one when it is small.

The entry at the minimap and the line in the chat go on with the vendor price only.

## The gold history

The gold history keeps your finished farming sessions, so that you can compare places and days. Open and close it with the **History** button in the large gold tracker.

- **Reset** in the gold tracker is what saves a session. One that you never reset stays in the tracker, also when you log out, and is not in the list.
- **Not saved** are sessions with less than one minute of counted time, and those in which nothing was counted, such as one without loot or, where only coins count, one without coins. The same goes for less than 1 copper per hour. Reset clears them too, and the gold tracker says why. While the history holds fewer than five sessions, it names the first two reasons as well, if there is room.
- **The number at the top** is your best gold per hour, with the place, day, length and character of that session. Every saved session counts, however short, whether it was a dungeon or an open zone.
- **Each row** is one session: its place, the day on which you pressed Start, its length without pauses, the character, and its gold per hour. The one started last is on top. The bar compares it with the best session.
- **The place** is the one where you spent the most counted time. The history does not tell where you pressed Start. If you wait an hour in a city for a group and are in the dungeon for 40 minutes, the session is named after the city.
- **A sign in front of the place** marks a dungeon (a blue swirl), a raid (the same swirl in green) or a battleground (crossed swords). An open zone has none. A plus and a sign behind it, as in "The Barrens +", mean that a dungeon, a raid or a battleground was part of a session that is named after an open zone. A session named after a dungeon does not say in its row that you were elsewhere too.
- **Point at a row** to see its places with their time, the longest first, and in words what a sign means, as in "Wailing Caverns (Dungeon)". It names the place of the session and up to two more in which you spent at least a minute. The time in all others is together under "Other places", and so is the time in loading screens. That line appears only from one minute on. Which places those were is not saved: if a dungeon is one of them, nothing names it, and the row has no plus for it. With only one open zone to name, the tooltip names no place at all.
- **Click a row** with the left button to see [its loot](#the-list-of-loot), and click it again to close that. The row stays lit as long as its loot is open. Besides the last line of its tooltip, nothing says that a row can be clicked. You can still drag the window by its rows.
- **Only the last 20 sessions keep their list of loot,** all your characters together. When you save another one, the lowest of the others in the history loses its list for good, which is the one that was started first. The session you have just saved always keeps its list. The one that loses it keeps its row and its amounts, and a click on it says "No list any more. Only the last 20 sessions keep theirs. The sum stays." Nothing tells you before. Deleting a session brings no list back.
- **With TradeSkillMaster** the tooltip of a row also says "Auction Value per Hour", the [second value](#the-second-value) of the session, and near its end what that is and where the prices come from. Rows, bars and the number at the top go by the vendor price only. A session that was saved before the update, or while there was no second value, has none, and its tooltip does not say why.
- **Not told** is how often you went into a dungeon: two runs are one place with one time. If you die and walk back, the time outside counts for the zone there. Which zone a dungeon lies in is not told either, nor its wing where the game has one name for all of them, as in the Scarlet Monastery and Dire Maul.
- **Sessions from before the update,** which you saved with v0.0.7-alpha or older, have no sign and no places, also if they are named after a dungeon. Their place is the one where you pressed Start. The same goes for a session that was running or paused while you updated. Nothing in the window says so. Sessions that you saved with v0.0.14-alpha or older have no list of loot. If you click one, the window with the loot says so.
- **Incomplete** means that some loot was not counted: the tracker said so during the session, or the price of an item was still loading when you pressed Reset. Such an item has "--" in place of its amounts in the list of loot and is in no sum, and nothing says that "Incomplete" comes from it. In Korean, and in any other language where only coins count, every session is incomplete.
- **To delete a session**, point at its row and click the red X. The game asks first. If the session has a list of loot, that is deleted too, and the question says so. A deleted session cannot be brought back.

All your characters share one list, and no session leaves it unless you delete it. Only their lists of loot go by themselves, because the last 20 sessions alone keep theirs. In both histories, two characters with the same first name look alike.

You can drag the window. It closes with its X, with Escape and when you lose control of your character, for example through fear. It stays open when you close the gold tracker or make it small. If the game crashes, the sessions saved since your last login, logout or `/reload` are lost.

## The XP tracker

The XP tracker measures how fast you level: your XP per hour, where the XP came from, and how long the next level will take. Open and close it with the [gear](#the-gear) on the price row or with `/baggregate xp`. While the gold tracker is switched off, a click [at the minimap](#at-the-minimap) does it too.

- **Start** begins a session, **Pause** and **Resume** interrupt it, and **Reset** ends it: without asking, it saves the session to the [XP history](#the-xp-history) and clears the tracker. Not saved are sessions under one minute, those in which nothing was counted, and those with less than 1 XP per hour. Pointing at Reset names the first two. After the click, the line under the bar says "Saved to the history." or why the session was not saved, until you press Start, type `/reload` or log out. Only time and XP of a running session count. The gold tracker has a session of its own, and neither changes the other.
- **The number at the top** is the XP of the session divided by the counted time, as XP per hour. It appears after one minute. From 1,000 up it is rounded down to three digits followed by zeros.
- **The bar** is your present level. What the session has added to it is bright, the rest of your XP is dark, and a low strip shows how far your rested XP reaches. The bar is blue while you have rested XP and purple without.
- **To next level** is how long the missing XP will take at that XP per hour. **Rested** is how much rested XP you have left.
- **Kills** is the XP the game reports for dead creatures, and **Quests** the XP it reports for finished quests.
- **Other** is everything else: discoveries, and XP whose source the game does not name, hides or names too late.
- **Total** is all three together. It follows the game's own XP bar and is meant to be exactly what that bar gains.

XP without a known source can take up to two seconds to appear, because the game may still name it. If the number the game reports for a kill does not include the bonus for rested XP or a group, that bonus is in Other.

At level 60 the window says "Max Level", and no session can be started or resumed. A session that is running when you reach it stops by itself and keeps its numbers until you press Reset. If its window is closed, no line in the chat tells you about it. Reset saves the session at level 60 too, and the line under the bar says so. As there is no next Start, that line stays until you type `/reload` or log out.

A session that you started with v0.0.7-alpha or older goes on after the update. The addon did not note its start, so after Reset the history shows "Unknown" instead of the place, the day of the Reset, and only the last level.

The red arrow makes this window small too, and here as well Reset and History are in the large window only. Point at the small window to see the time to the next level, your rested XP, Total, Kills, Quests and Other. It does not light up when XP is counted. If you click its button by accident, the session is paused, and the XP you gain from then on does not count.

Dragging, closing, logging out, `/reload` and a crash work as in the gold tracker, with the same line in the chat: a closed window comes back closed, and nothing on the screen then shows that a session is running. Here too each character has its own session.

## The XP history

The XP history keeps your finished XP sessions. Open and close it with the **History** button in the large XP tracker, also at level 60. There is no other way to open it. It works like the [gold history](#the-gold-history): one list for all your characters, the session started last on top, the same places with their signs, a red X for deleting, the same ways to drag and close it, and the same loss if the game crashes. It stays open when you close the XP tracker or make it small. This is different:

- **The number at the top** is the best XP per hour among the sessions that are compared. These are the ones of at least 10 minutes whose last level is your present level or up to 2 below it, whichever of your characters they belong to. The title names the levels, for example "Best XP per Hour, Levels 21-23". XP per hour grows with the level, so if all sessions counted, the best one would usually be from your highest character. And in a session of a few minutes, one large quest would be enough to make it the best. In one of just over 10 minutes it still can be.
- **When you reach a new level**, the best number can get smaller, because the best session is then too far below your level. It stays in the list.
- **A session that is not compared** has no bar. Point at its row, and a tooltip says why. If none can be compared, the window shows "--" and says what it needs. The tracker does not say at Reset whether a session will be compared.
- **Each row** also shows the level of the session, or the first and the last one. The last one is where the session last counted, not a level you reached while it was paused.
- **Point at a row** to see its Total, and how much of that came from Kills, Quests and Other. Its places stand above that, but not if only one open zone would be named.
- **A click on a row does nothing.** There is no list of what gave the XP.
- **Rested XP is not kept**, although it makes a session faster, and nothing in the history says so.

## At the minimap

The game's addon list at the minimap has an entry for Baggregate.

- **Click it** to open or close the gold tracker. If you have switched that one off in the [settings](#settings), a click does the same with the XP tracker, and if both are off, with the price row.
- **Right-click it** to open the settings, whichever tracker is on.
- **Point at it** to see gold and XP per hour, and whether each session is running or paused, also while both windows are closed. A tracker that is off is not mentioned.

The list is the small number at the minimap. If you have no other addon in it, that number is new, and Baggregate has no option to hide it. If another addon hides the list, the entry is gone with it. The gear on the price row and the commands still work.

## Settings

Baggregate has two pages in the game's options, under AddOns: Baggregate, and below it Price Row. `/baggregate options` and a right-click on the entry at the minimap open the first one. **Options** in the menu of the gear opens the second, and so does the button beside "Price row" on the first one.

In a fight none of these opens a page: the chat says so, and the page does not open by itself later. Through the game's own menu it should still open. The search in the game's options does not find these settings.

Every change counts at once and is kept. Until you change something, everything is as described above. All settings count for all your characters, except those under "Trackers of This Character": they count only for the one you are playing.

### The page Baggregate

From top to bottom:

- **Text Size:** for the letters in the price row and in the menu of its gear, and for the trackers, both histories and the list of loot. "Same as the game" follows Text Scale in the game's options. Any other choice replaces it. A line of the gold tracker below it shows the size. Above a single separate bag the letters in the row cannot get as large as you may choose. With two prices they hardly get larger than normal, and from about 100 gold on not at all. With one price of that size they reach about 140%. The windows get larger with their letters, above all the list of loot with its two amounts in each line. At a large Text Size it may not fit beside the gold tracker and the gold history together, and then it opens over them. You can drag it. The two pages, the tooltips and the boxes that ask do not follow this setting.
- **Window positions** has the button Reset Position, which puts all windows back, see below.
- **Price row** has a button that leads to the page Price Row. "Open with the bags" is there too.
- **Item signs:** the [signs on your items](#signs-on-your-items) and the marks ["BoE" and lock](#boe-and-soulbound), all of them together. When this is off, no item has a sign, a check or a mark, and no tooltip has a line about left over items. The signs of the price row stay. Finished quests are still noted while it is off, so nothing is missing when you switch it on again. Point at it for a list of what each sign and both marks mean. If you have set the size of the game's interface above 100%, this list can cover the box. A click on the box still works, but you see its tick only when the mouse has left. You cannot switch off the check or the marks alone, or choose another corner or size.
- **Item highlight:** how items stand out in your bags while you point at a sign of the price row: Glow, Strong glow, White frame, Only darken the rest, or Off. With Off nothing changes in the bags, only the row shows name and price. Six slots below it show the look, and the signs too while they are on.
- **Gold tracker** and **XP tracker** switch a tracker off and on, see below.
- **Auction prices** stands between the two, further to the right, because it belongs to the gold tracker. It switches [the second value](#the-second-value) of the tracker, the gold history and the list of loot off and on, and is on at first. Beside it stands where the prices come from. While TSM cannot give prices, the box is gray, a click on it does nothing, and a note says why in the same place. Then only the tooltip of the switch says where the prices come from. While the gold tracker is off, it is gray without a note. The tick still shows your choice, and Baggregate never changes it by itself. The price row has a switch of the same name on its own page.

### The page Price Row

At the top you see the row with your settings and with the price of what is in your bags now. It is as wide as above combined bags, also if you use separate ones. At large sizes it is smaller there than above the bags, so that it fits into its box. With the 12 signs of the start it is even smaller there at 150% than at 100%, with two prices by up to a third. Only with few signs in the row is it larger. It does not answer when you point at it, also not at "Auction". Below it are the settings, in this order:

- **Open with the bags:** when this is off, the row does not open with your bags. Open it with the coin at the top of your backpack or with `/baggregate`. It still closes with the last bag.
- **Size** makes the whole row smaller or larger, signs and letters, from 80% to 150%. The row never gets wider than your bags, so its signs may stand in more lines. Above a single separate bag it mainly gets higher, and with two prices from about 100 gold on its letters do not get larger there at all. Where there is no room above the bags, it is smaller than you have chosen. For the letters alone, use Text Size.
- **Auction prices** stands directly below "Size", under the heading "Prices in the Row". It switches [the second price](#the-second-price) off and on. Beside it stands where the prices come from. While TSM cannot give prices, the box is gray, a click on it does nothing, and a note says why in the same place. The tick still shows your choice. At first the second price is on, so you see a gray tick also if you never had TSM. Your choice is kept until TSM is there.
- **Signs in the Row** has a box for each of the 19 signs. A click on the sign or on its name does the same as one on the box. A sign that you take out leaves no gap, and "Sell Price" stays the same. With fewer signs the row can get lower.

### Switching a tracker off

- **A running session is paused and kept.** The window of the tracker closes. Its entry in the menu of the gear and its part of the entry at the minimap are gone, and `/baggregate tracker` or `/baggregate xp` only says in the chat how to switch it on again.
- **What you loot or gain in XP while a tracker is off is never added later.** Outside of the settings, only the missing entry in the menu of the gear and at the minimap shows that it is off.
- **Its paused session is mentioned only on the page.** No line in the chat reminds you of it after logging in.
- **The history of the tracker closes too,** and with the gold tracker the list of loot. Both are kept, but you cannot open them or delete sessions until you switch the tracker on again. The history of the other tracker stays as it is.
- **What came before still counts.** An item you looted before is added to the session when its price arrives. XP whose source the game has not named yet counts as Other, as with Pause.
- **After switching it on again, nothing is counted until you press Resume.** The window opens at once if it was open before. If it was closed, only the page says that the session is paused, and the line in the chat after the next login.

While a tracker is on and its session is paused, "Your session is paused." stands beside its switch. An XP session that has stopped at level 60 is not mentioned there.

### Reset Position and Defaults

Both ask first.

- **Reset Position** forgets the places you chose. The price row goes back to the middle of the screen, for all your characters. That is only the place you chose while no bag was open: above the bags there is none to choose. The trackers, both histories and the list of loot go back only for the character you are playing. What is open moves at once, what is closed stays closed. This cannot be undone. The button is gray while you have not moved any window.
- **Defaults** at the top of each page sets everything on that page back, and nothing on the other. On the page Baggregate that is the item signs, the highlight and the text size for all your characters, and for this one the switches of both trackers and of the auction prices in the gold tracker. A tracker you had switched off while its window was open opens again at once, still paused. The second value from TradeSkillMaster is on again too, also if you had switched it off long ago. On the page Price Row it is the second price, the signs in the row, its size and opening with the bags, for all your characters. So Defaults also switches the second price on again if you had switched it off long ago. The places of the windows, the sessions, both histories, the lists of loot and what is noted about left over items stay.
- **"All Settings"** in the question of the game's own Defaults button, on any other page of the options, resets both our pages too, without naming Baggregate. The game asks only once, for everything.

When you close the game's options, the game also closes your bags, the price row, both histories and the list of loot. If nothing was open, the game's menu appears. It does this after every page of its options.

## Install

1. Open the [Releases page](https://github.com/chesterkmr/bagworth/releases) and download the zip whose name starts with `Baggregate` under Assets of the newest version, not "Source code".
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns`, so that `AddOns/Baggregate/Baggregate.toc` exists.
3. Start the game. If it is already running, restart it.

If a later version of the game lists Baggregate as out of date, tick "Load out of date AddOns" in the AddOns list.

To work on the addon, clone the repo instead, create the folder `Baggregate` in `AddOns`, and copy `Baggregate.toc`, the two `.xml` files and the twenty-one `.lua` files beside it into that folder.

## Development

There is no build step. After a change, copy the changed files again and type `/reload` in the game. After a change to `Baggregate.toc` or a new file, restart the game if `/reload` does not pick it up.

A link to your clone would save the copying, but it is not yet confirmed that the Forever client loads an addon through one. It must be named `Baggregate`, like the `.toc` file. Remove the `Baggregate` folder from the install first, or the link ends up inside it.

On a Mac:

```sh
ln -s /path/to/your/clone "/Applications/World of Warcraft/_forever_/Interface/AddOns/Baggregate"
```

On Windows, in PowerShell, without admin rights:

```powershell
New-Item -ItemType Junction -Path "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Baggregate" -Target "C:\path\to\your\clone"
```

### Checks

Install the tools once:

- On a Mac: `brew install luacheck luajit`
- On Windows: `winget install DEVCOM.LuaJIT`, and put `luacheck.exe` from the [luacheck releases](https://github.com/lunarmodules/luacheck/releases) into a folder that is on the PATH

Then from the repo root, on Windows in Git Bash:

```sh
luacheck .
(for test in tests/*_test.lua; do luajit "$test" || exit 1; done)
```

### Testing in the game

Type `/console scriptErrors 1` first, so that Lua errors show on screen. If the row has a second price, the first 24 steps mean the line "Vendor" where they speak of the price in the row.

1. Open the bags. The price row opens directly above them, as wide as they are, and covers none. Close them, and it closes with the last one. With separate bags, open one after the other: the row always stands above one of them.
2. Open the bank with the bags. As long as there is room, the row covers neither the bank nor a bag. If the game makes the bags smaller, the row gets smaller with them.
3. Point at a ring and compare the price in the row with those in the item tooltips, stacks included. Then sell an item: the price follows at once.
4. Point at a sign. It gets a light ring, all others step back, and the middle of the row shows its name and a price. In the open bags its items glow in the color of their own rarity, gray and white ones white, and every other slot goes dark up to its edge: no gold line stays bright around a quest item. The glow and the dark lie over the bags, with combined and with separate bags. A window that lies on the bags, such as the gold tracker after you have dragged it there, stays on top. Move the mouse from sign to sign, first across the types and then across the rarities: within each of the two the bags never look normal in between. All of it ends when the mouse leaves the signs. With separate bags, close one that holds some of the items and point at the sign again: the price is the same, and only the items in the open bags glow.
5. Point at a faint sign: the row says "None in your bags", and nothing in the bags changes. Point at Quest Items while you have only quest items without a price: they light up, and the row says "No sell price".
6. Close the bags and type `/baggregate`. If you never dragged the row, it opens centred, a little below the middle of the screen. Point at its middle: the cursor changes, and a tooltip says "Drag to move". With a second price it goes on with what "Auction" is. Drag the row to a corner. The command or Escape closes it, and the command opens it in that corner again. Right-click its middle: it is back in the middle of the screen.
7. Drag the row again, and open the bags with their key while you drag: the row goes above the bags, and the cursor is normal. Point at its middle: no tooltip says "Drag to move", and you cannot drag it. Close the bags and type `/baggregate`: the row is where the drag had ended.
8. Click the gear and then Gold tracker: it opens, its entry gets a check, and the menu stays open. Press Start in the tracker. Loot coins and an item: Coins and Items grow by the amounts in the chat and in the item's tooltip, and Total is their sum. In a group, only your share of the coins counts, also when someone else loots, and after the first minute the window says "Coins: your share, whoever loots."
9. With the session running, buy something, craft, hand in a quest, take gold and an item from the mail, and sell the loot. Coins, Items and Total stay as they are.
10. Press Pause and loot something: nothing changes. Press Resume and type `/reload`: the window is open again, and the session goes on. Log out and in again: the window is open, and the session is paused, with the same time and amounts. Close the window, log out and in: it stays closed, and after about three seconds one line in the chat says that the session is paused. Type `/reload`: the window stays closed, and no line comes.
11. Click the gear and then Gold tracker, and press Resume. Close the bags and press Escape: the gold tracker stays open. Point at its X: a tooltip says that the session goes on and how to open the window again. Close it with the X, also in a fight: there is no "action blocked" message. Open it again: the time has gone on.
12. With no session running, press Start and at once Reset. The line under the bar says "Not saved: under one minute." Press Start again: it is gone. Loot for more than a minute and press Reset: it says "Saved to the history." Press History. The session is in the list, with the place where you spent the most time, the day of its start, its length, your character and its gold per hour. Point at its row and click the X: Cancel keeps it. Click the X again: Delete removes it, and it is still gone after `/reload`.
13. With the gold tracker open and both histories closed, click the gear and then XP tracker. If no window was ever dragged, it opens beside the gold tracker with the upper edges in line, and covers neither that nor the bags. Note the XP on the game's own bar, press Start and kill something: Kills grows by the number in the chat. If Other grows with it, note that chat line. Hand in a quest and discover an area: Quests and Other grow. Total is what the game's bar has gained.
14. Press Pause and kill something: nothing is added. Press Resume and type `/reload`: the window is open again, and the session goes on. Log out and in again: the window is open, and the session is paused, with the same time and amounts. Press Escape: the window stays open. If the time is under one minute, press Resume and wait. Then press Reset: time and amounts are "--" again, and the line under the bar says "Saved to the history." Press History in both trackers: the session is in the XP history, and the gold history has no new entry.
15. Start a session in both trackers and click the red arrow of each: only the number, the time and a pause button are left, and the arrow stays under the mouse. Point at the small window: a tooltip shows the amounts. Click the pause button: "Paused" appears. Type `/reload`: both windows are small again. Drag one to the lower edge of the screen and click its arrow: the large window is completely on the screen. Click again: the small one is back in its place.
16. Open the addon list at the minimap and point at Baggregate: a tooltip shows gold and XP per hour, and whether the sessions are running or paused. Click the entry: the gold tracker closes, or opens in the form it had. Right-click it: the game's options open at the page Baggregate. Switch both trackers off there: a click on the entry now opens and closes the price row, and a click on the gear opens the page Price Row at once. Switch both on again.
17. On the page Baggregate, choose another Item highlight and another Text Size, once from the list and once with an arrow: the preview below each follows, and open windows of the addon change their text at once. Close the options, open the bags and point at a sign: its items stand out in the look you chose. Click the gear and then Options: the page Price Row opens. Choose another Size, take one sign out and put another one in: the row at the top of the page and the one above the bags follow at once. Switch "Open with the bags" off. Close the bags and open them again: the row stays closed until you click the coin at the top of the backpack. Type `/reload`: every choice is still there. Click Defaults and then Reset on one page: its choices are back to how they were at first, and those of the other page stay. Do the same there. In a fight, `/baggregate options` opens nothing, and the chat says why.
18. Start a session in the large gold tracker, press History there and in the large XP tracker, and switch the gold tracker off on the page: it closes with its history, the XP history stays open, the menu of the gear has no Gold tracker any more, and the page says that session and history are kept. Loot something, log out and in: the gold tracker does not open, and no line about it comes in the chat. Point at the entry at the minimap: it shows only XP per hour. Switch the tracker on again: it opens, paused, with the time and amounts it had, and the page says "Your session is paused." Press Resume in its window: the note is gone. Press History in both trackers again and switch the XP tracker off: it closes with its history, and the gold history stays open. Switch it on again.
19. Close the bags and type `/baggregate`. Drag the price row, both trackers, both histories and the list of loot to other places, and click Reset Position on the page Baggregate. A box asks: with Cancel nothing moves. Click it again and then Reset: every window that is open stands where it opened at first, and the button is gray. Type `/reload`: no window is back at its old place.
20. Open the bags. With combined and with separate bags there is a button with a gold coin left of the X, with separate ones only on the backpack. Click it: the price row closes, and the gold frame around the coin is gone. Click it again: both are back. Point at it: a tooltip says what the next click does. Then swap a bag in the bag bar, and switch between combined and separate bags in the menu of the bag's picture, each once with the row open and once with it closed: row and coin stay as they were. Close the bags and open them again: "Open with the bags" decides again.
21. Run a session in the XP tracker for more than ten minutes, with kills and a quest. Press Pause, and note XP per hour and the four amounts. Press History and then Reset: the line under the bar says "Saved to the history.", and the session lights up in the list, with the place where you spent the most time, the day of its start, its length, its level, your character and that XP per hour. It has a bar. Point at its row: a tooltip shows Total, Kills, Quests and Other as you noted them. Click the red X: Cancel keeps the session. Click it again: Delete removes it, and it is still gone after `/reload`. Save another session of more than ten minutes and log in with a character whose level is far from it: the title names the levels near this character, the session is in the list without a bar, and its tooltip says why.
22. Outside a dungeon, press Start in both trackers and wait for more than a minute. Then go in and stay longer than you were outside, with some loot and XP. Leave, press Reset in both and open both histories: the session has a blue swirl and the name of the dungeon, not that of the zone where you pressed Start. Point at its row: the dungeon stands first, with "(Dungeon)" behind its name, and below it the zone outside, each with its time. Together the times are not more than the length of the session. Click the red X: the question names the dungeon. Cancel keeps the session.
23. Open the bags, combined and separate, and the keyring. Every item has a round sign in its upper right corner, and an empty slot has none. A weapon or a piece of armor that binds when equipped has "BoE" in its lower right corner. If you want to keep it, wear it and take it off again: it has a lock there instead. Move an item, split a stack and sort the bags: each item keeps its own sign and mark, and none stays behind. Type something into the search field: the signs of the dark slots are dark too. Right-click a potion exactly on its sign: it is used. Open the page Baggregate beside the bags and point at "Item signs": a tooltip lists eleven signs with a word for each, and ends with two lines about the lock and "BoE". Click the box: all signs and marks are gone at once, in the preview too. Click it again: they are back.
24. Collect one more than a quest asks for, of an item that only this quest needs, and hand the quest in. If one stays in your bags, it has a light sign with a dark check, and its tooltip ends with "Left over from" and the name of the quest. Type `/reload` and open the bags at once: the item has the "!" first, and the check after about five seconds.
25. With TradeSkillMaster and its desktop app: log in and open the bags at once. Below "Sell Price" stand "Vendor" and "Auction", each with a price. Move the mouse across the signs: only numbers and words change, and "Vendor" and "Auction" stay where they are. Point at Poor: beside "Auction" stands "No price". Point at a sign of which you have only one kind of item: the price beside "Auction" is what TSM calls "Market Value" in the tooltip of the item, or "Region Market Value Avg" where the first is missing, times the number of items. Open the page Price Row beside the bags: beside "Auction prices" stands "Pricing data from TradeSkillMaster (tradeskillmaster.com)". Click the box: the second line is gone at once, in the row and at the top of the page, and the lower edge of the row stays where it is. Click it again: it is back.
26. Without TradeSkillMaster, or with TradeSkillMaster switched off in the game's addon list and `/reload` afterwards: open the bags. The row has one price and no "Vendor" in front of it. On the page Price Row the box "Auction prices" is gray, and the note beside it says why. A click on it does nothing. Switch TradeSkillMaster on again and type `/reload`: the second price is there again.
27. Open combined bags, and then separate ones, and look at the row. If you have TradeSkillMaster, do it with the switch "Auction prices" on and then off. Nothing touches: between the last coin and the first ring is about as much room as a coin is wide, the last ring stays clear of the gear, and everything stays clear of the thin line around the row. The price stands in the middle below its name, and the gear in the middle of its line. The thin line is equally thick on all four sides. Do the same at size 80% and 150%.
28. Start a session in the large gold tracker and click the small button in front of "Total": the window "Loot of This Session" opens beside the tracker, and the button stays pressed in with a gold frame. Loot coins and items: each has a line with its time, its name and its value, the newest on top, and together they make the sum at the top. Leave the mouse on the line of an item and loot something: the line and its tooltip stay, and "1 new" stands above the list. Move the mouse away: the new line comes in. Loot for more than a minute and press Reset: the window shows the same lines, now with the place, day and length of the session. Close it, press History and click the session: its loot opens beside the history, the row stays lit, and no tooltip of a row lies on the list. Click the row again: the list closes. Drag the history by a row: it moves, and no list opens. Point at the row and click the red X: the question names the list of loot. Cancel keeps both.
29. With TradeSkillMaster and its desktop app: open the gold tracker. A line "Auction" stands below the number, and a row "Auction" below Total. Start a session and loot some items, one of them gray: Total grows by the vendor prices, the row "Auction" by the prices of TradeSkillMaster, and for the gray item by its vendor price. Open the list of loot: each line has two amounts, under "Vendor" and "Auction". On the page Baggregate click "Auction prices" below "Gold tracker": line, row and the second column are gone at once, and Total stays. Loot an item and click the switch again: all three are back, and after the first minute the window says "Auction prices were off for some loot." The price row has not changed.
30. With TradeSkillMaster and its desktop app: open the bags and leave the mouse on "Auction" in the price row. A light strip comes at once, and a moment later a tooltip that ends with "Pricing data from TradeSkillMaster" and "tradeskillmaster.com". It does not cover the row. Move the mouse across all signs several times, from one side to the other: no tooltip comes on the way. Point at "Auction" in the large gold tracker, below the number and below Total, and in the list of loot, on top and above the amounts: the tooltip comes at once, and it stays while you loot. Begin a drag there: the window moves, and the tooltip is gone. Make the tracker small, put it into the middle of the screen and point at it: the tooltip does not cover it. Point at a session in the gold history that has "Auction Value per Hour": its tooltip has the same two lines near its end.

## License

MIT, see [LICENSE](LICENSE).

The market values in everything that says "Auction": [Pricing data from TradeSkillMaster](https://tradeskillmaster.com). Baggregate asks that addon for them in the game and brings none of its own. Baggregate is neither from TradeSkillMaster nor endorsed by it.

The item numbers in `GuardList.lua` come from another source: data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), reduced to the numbers of items that several quests name, or that start a daily or weekly quest. Five numbers were added by hand.

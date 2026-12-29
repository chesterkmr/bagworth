## v0.0.21-alpha

The light beam now shows which skill a herb or ore vein needs and what you have, for example "Mining 43, needs 1". If your skill is too low, the beam is gray and has a lock.

- A small arrow behind the numbers means that you can still get a skill point there. Some herbs show only their name, because the skill they need isn't known.
- You can change the color of the beam with "Beam color" on the page Gathering in the options. There are five colors, and the last square is for one of your own. Confirm that one with Okay, because a click outside the palette cancels it.
- "Arrow to the beam", on the same page and off at first, helps when a beam has come and you don't see it. If you've gathered that herb or vein nearby before, an arrow beside your character points to where you stood then, so it can be a little off.
- The arrow can also say "Behind you", and the sign of the beam can stay at the edge of the screen while the herb or vein is beside it. Both depend on what the game tells addons, so they may not always come.
- If you have the addon GatherMate2, the arrow uses the places it knows in your zone too, and the radar shows them as smaller rings. There's no switch for that. For places where you haven't gathered yet, you also need its data pack, GatherMate2_Data, which you import in the options of GatherMate2.

Restart the game after the update, because `/reload` isn't enough.

[How to install](https://github.com/chesterkmr/bagworth#install), and where to [report a problem](https://github.com/chesterkmr/bagworth#report-a-problem).

## v0.0.20-alpha

The light beam now comes at every herb and ore vein from the first time on, if your character has the profession for it. In v0.0.19-alpha it came only at kinds that you had gathered since that update.

- The beam has a new look. It's longer, rises from the foot of the herb or vein, and has a round sign with a leaf or a pick in it and the name above. The ring on the ground is gone.
- Its lower end may not meet the ground exactly, because the game doesn't tell addons where the ground is.
- Fixed missing rays at a second kind of Black Lotus and one more kind of Rich Thorium Vein.

Restart the game after the update, because `/reload` isn't enough.

## v0.0.19-alpha

New for gathering: a light beam marks the herb or ore vein next to you, and a radar shows what else is around. Both are off until you turn them on, on the new page Gathering in the options. Neither works with the game's interface for gamepads.

- "Herbs and ore nearby" puts the beam on one herb or vein at a time, up to about 15 yards away, with its name.
- Rays around the beam mean you can get something expensive there, such as an Arcane Crystal, but they're no promise. Black Lotus, Rich Thorium Veins and Heavy Thorium Veins have them.
- The beam turns on the game's Interact Key for all your characters with Herbalism or Mining. A healing spell without a target can then land on a player near you instead of yourself. Turning the beam off brings your own settings back.
- "Radar" shows the game's minimap large and see-through around your character while Find Herbs, Find Minerals or Find Fish is on. Each dot is something that's there now. None has a name, so a rare herb at a new place looks like any other until the beam is on it.
- Gray rings mark where you gathered before. An empty one means nothing is there now.
- While the radar is open, your minimap isn't in its corner, and neither are its coordinates, the group finder's eye and the buttons of other addons. The radar closes by itself in fights, towns and dungeons.
- If the minimap ever doesn't come back, type `/reload`. That can also help if an error or another addon has stopped the radar. The radar doesn't open if an addon keeps the minimap elsewhere.
- You can also turn the radar on and off with `/baggregate radar` or a key, set under Baggregate in the game's Keybindings.
- Baggregate now remembers where you gather, even with both switches off, and you can't delete these places. To add a school of fish, point at it with your fishing pole in hand before you fish in it.

The beam and the radar are new, so please report anything that looks wrong.

Restart the game after the update, because `/reload` isn't enough.

## v0.0.18-alpha

If you enter another dungeon or raid while a tracker is running, your session is now saved to the history and a new one starts. Before, both dungeons ended up in one session under the name of only one of them, unless you pressed Reset in between.

- Both trackers do this, each with its own session, also when you come from the open world. A session under one minute simply goes on inside.
- Leaving a dungeon doesn't end the session. Neither does going back into the same one, because the addon can't tell a second run from the walk back after a death. If you want each run on its own, press Reset and Start in between.
- A paused tracker waits. In another dungeon its button says Start instead of Resume, and a click saves the old session before the new one begins.
- You can't turn this off, and there's no total over several dungeons any more. A line in the chat tells you when a session was saved.
- Every dungeon is now a session of its own, so older loot lists are deleted sooner. Only your last 20 sessions keep theirs, all characters together.
- Sessions that already mix two dungeons stay as they are. One that's running or paused while you update goes on.
- Baggregate now asks the game less often for items that are still loading, both in your bags and in the gold tracker.

Coming from v0.0.17-alpha, `/reload` is enough. From anything older, restart the game.

## v0.0.17-alpha

Reset in the gold tracker now saves a session of at least one minute even if no vendor buys anything you looted, for example only quest items. Before, it was thrown away together with its loot list. Sessions you've already lost that way can't be brought back.

- The history goes by the vendor price, so such a session shows 0 copper per hour there. Its loot list and its "Auction" value are saved with it.
- A session with only a few copper in many hours is saved now too.
- Many tooltips and notes have new wording, and the loot list is now titled "Session Loot". Pointing at "Auction" now also tells you that the auction house cut isn't taken off.
- If a session is paused after you log in and its tracker is closed, the chat message now tells you which command opens it.

Coming from v0.0.16-alpha, `/reload` is enough. From anything older, restart the game.

Pricing data from TradeSkillMaster (https://tradeskillmaster.com).

## v0.0.16-alpha

The "TSM" price is now called "Auction". It's still the market value from the addon TradeSkillMaster, under a name that says what it is.

- Point at "Auction" in the price row, the large gold tracker or the loot list, and a tooltip explains the price and where it comes from.
- Both switches in the options are now called "Auction prices". Your setting is kept.
- The tooltip of a small tracker now opens beside it if there's no room above or below. Before, it could cover the tracker.

Coming from v0.0.15-alpha, `/reload` is enough. From anything older, restart the game.

Pricing data from TradeSkillMaster (https://tradeskillmaster.com).

## v0.0.15-alpha

The gold tracker now keeps a list of every coin and item you loot, with the time. If you have the addon TradeSkillMaster, TSM for short, it also shows what your loot would bring at the auction house.

- To open the loot list, click the small button in front of "Total" in the large tracker. For a finished session, click it in the gold history.
- While your mouse is on the list or you've scrolled down, new loot waits so that nothing moves. "3 new" above the list tells you how much is waiting.
- Only your last 20 sessions keep their loot list, all characters together, and a list holds 1,000 lines at most. Older lists and lines are deleted for good, but the totals still count everything.
- If Reset doesn't save a session, for example because it's under one minute, its list is lost too. If the game crashes, everything since your last login or `/reload` is lost, not only the list.
- Sessions you saved before the update have no list and no "TSM" value. One that's running or paused while you update keeps its time and amounts, but what you looted before isn't in its list and counts at its vendor price.
- "TSM" is what you'd get if you sold everything with a TSM price at the auction house, before its cut, and the rest to a vendor. Soulbound and gray items count at their vendor price. You need TSM's desktop app for it.
- Each item keeps the price it had when you looted it. Whatever you loot while TSM is off, has no prices or is switched off in our options counts at its vendor price for good.
- To hide the second value, untick "TradeSkillMaster (TSM)" below "Gold tracker" in the options. That counts only for the character you're playing.
- Coins, times and buttons in the trackers and histories don't touch each other any more, even with large letters or large sums.

Restart the game after the update, because `/reload` may not load the new files.

Pricing data from TradeSkillMaster (https://tradeskillmaster.com).

## v0.0.14-alpha

Fixed parts of the price row touching each other. In v0.0.13-alpha, coins could lie over the rings and signs could stick out of the row.

- The row is higher and covers more of what's above your bags. Above combined bags, the 12 default signs now need two lines at normal size. With the game's interface at 100%, the row reaches the minimap once you have about 61 slots. Before, it was about 72.
- The price row has a new background, flat and dark with a thin bronze border.
- "TradeSkillMaster (TSM)", the switch for the second price, is now directly below "Size" on the page Price Row in the options.

Coming from v0.0.13-alpha, `/reload` is enough. From anything older, restart the game.

Pricing data from TradeSkillMaster (https://tradeskillmaster.com).

## v0.0.13-alpha

With the addon TradeSkillMaster, TSM for short, the price row now shows a second price: the market value of everything in your bags, or of the sign you point at.

- You need TSM and its desktop app, because the prices come from there. If you have both, the second price is there right after the update. Otherwise its switch in the options is gray, and the note beside it says why.
- It's the market value on your realm, or the average of your region if your realm has none. That's what sellers ask, and the auction house cut isn't taken off, so you'll usually get less.
- The line "TSM" leaves out soulbound items, gray items and items without a TSM price. It can be lower than "Vendor" because of that.
- New prices count after you log in or type `/reload`.
- To get rid of the second price, untick "TradeSkillMaster (TSM)" on the page Price Row in the options.

Restart the game after the update.

Pricing data from TradeSkillMaster (https://tradeskillmaster.com).

## v0.0.12-alpha

The tooltip "1 item is in a closed bag." is gone from the price row. Items in closed bags still count in the price, but only those in an open bag light up.

Coming from v0.0.11-alpha, `/reload` is enough. From anything older, restart the game.

## v0.0.11-alpha

A slim price row above your bags replaces the bag panel. It shows the vendor price of everything in your bags. Point at one of its signs, and the items of that type or rarity light up in your open bags while the row shows what they're worth.

- Filter is gone, and whatever you had switched off in it counts again. If that was gray items, "Sell Price" is higher after the update.
- You no longer see all rarities at once, and the bar and the pictures of your most valuable stacks are gone too.
- To open the trackers, click the gear at the right end of the row.
- You can't choose a side of the bags any more, and if you had dragged the panel to another one, that no longer counts. While no bag is open you can still drag the row anywhere, and the place you had chosen for that is kept.
- Items without a vendor price light up too. They just don't add to the price.
- An item counts for its type and for its rarity, so all the signs together come to more than "Sell Price".
- The row has its own page in the options, called Price Row. You can set its size there, from 80% to 150%, and choose which of the 19 signs it shows. Seven are off at first, such as Left over, Key and BoE. "Open with the bags" has moved to this page, and your setting is kept.
- The row covers what's above your bags, such as a part of the quest list. The coin at the top of the bags closes it. If there isn't enough room, the row gets smaller or moves beside the bags.

Restart the game after the update.

## v0.0.10-alpha

Weapons and armor in your open bags now show "BoE" if they bind when you equip them, and a small lock once they're soulbound.

- If a piece shows neither, it doesn't bind when you equip it, or the game hasn't told the addon yet. A "BoE" that's missing for that reason appears by itself.
- Weapons and armor that start a quest or are left over from one have no mark.
- The lock doesn't say whether boss loot can still be traded to your group for a while. Only the item's own tooltip does.
- Both marks come and go with "Item signs" on the page Baggregate in the options. You can't switch them off separately.

Coming from v0.0.9-alpha, `/reload` is enough. From anything older, restart the game.

## v0.0.9-alpha

Every item in your open bags now has a small round sign for its type, such as a sword for weapons or a leaf for reagents, in a ring with the color of its quality. Quest items that a finished quest has left in your bags have a check instead.

- To see what each sign means, open the page Baggregate in the game's options and point at "Item signs". A click there switches all of them off, the check too.
- Point at an item with a check, and the end of its tooltip tells you why it has one.
- Items left from quests you handed in before this update don't get a check, unless the item itself starts one of those quests.
- Some items never get a check, for example those that several quests use, or what's left from a quest you can repeat.
- The types are the game's own, so a few may surprise you. Juju Power counts as a quest item, and the Silver Skeleton Key has the vial of potions and food.
- There are no signs in the bank or in addons that replace the game's bags.
- If Simple Item Level writes its number into the same corner, our sign covers it. That addon can move the number.
- When you point at a row of the bag panel, the other slots now go dark up to their edge.

**A check doesn't mean that you can throw the item away.** A later quest can still ask for it. Baggregate never sells, deletes or moves anything itself.

Restart the game after the update.

## v0.0.8-alpha

Reset in the XP tracker now saves your session to a history instead of throwing it away. And in both histories, a session is now named after the place where you spent the most time. Before, it was the place where you pressed Start.

- The new History button in the large XP tracker opens the list, with the sessions of all your characters. Point at one to see how much of its XP came from kills, quests and other sources.
- Reset saves a session only if it's at least one minute long and made at least 1 XP per hour. The line under the bar tells you if it wasn't saved.
- XP sessions you reset before this update are gone. One you started before it is saved with "Unknown" as the place, the day of the Reset and only its last level.
- The best XP per hour can change when you level up, because it's picked from sessions of at least 10 minutes that ended at your present level or up to 2 levels below it.
- A sign in front of the name marks a dungeon, a raid or a battleground. A plus behind it, as in "The Barrens +", means that one of these was part of a session named after an open zone.
- Waiting counts too. After an hour in a city and 40 minutes in a dungeon, the session is named after the city. Point at it to see up to three places with their times.
- Sessions from before the update have no signs and no places. That includes one that's running or paused while you update.
- If the game crashes, the sessions you saved since your last login or `/reload` are lost, in both histories.

Restart the game after the update.

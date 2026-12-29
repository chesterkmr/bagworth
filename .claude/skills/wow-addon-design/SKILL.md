---
name: wow-addon-design
description: Designs and reviews the in-game UI of the Baggregate addon on the WoW Forever client, covering visual style, windows, layout, motion, sound, Blizzard templates, fonts, item quality colors, gold/silver/copper display, tooltips, wording, scaling, and accessibility (colorblind mode, text size). Use when adding or changing anything the player sees, choosing a template, laying out rows, picking colors or fonts, designing an options page, making a mockup, or reviewing an in-game screenshot.
---

# Baggregate UI design

Covers what the player sees, reads and clicks. How to write the Lua is in `wow-addon-coding`. Testing in game and releasing are in `wow-addon-development`.

Read [references/ui-templates.md](references/ui-templates.md) when choosing a template or font, or designing an options page. Read [references/visual-means.md](references/visual-means.md) when deciding or building how something looks, moves or sounds.

## Chosen direction

**"Purse"**, picked by the owner on 2026-12-22: built from the game's own parts, so that it looks as if it had always been there. `mockup.html` and `build-sheet.md` of the change `show-bag-value` show it and hold every value. Every window follows this:

- **Order in a window:** one number first, then what it is made of as a picture, then the rows, buttons at the bottom edge. Whatever appears or disappears never moves the buttons.
- **The game's part before our own.** Look for the place where Blizzard shows the same thing on Forever and use its template or atlas. Draw our own shape only where there is none, and say so in the build sheet. Never use templates that belong to bag or panel management. **Art of the game can have clear margins that no source tells, and they can differ with its size.** Before something is lined up with the edge of such art, measure it in a screenshot.
- **Frame:** `DefaultPanelFlatTemplate`, the bags' metal frame without a portrait. The title says what the number is. Content keeps 12 from the background: 18 from the frame on the left, 14 on the right and bottom. In a window with a scroll bar, the bar and the lines around its list end 12 from the frame on the right: `ns.createWindow` and `ns.fitWindow` keep 14, so they reach 2 past the content.
- **Text colors as Blizzard uses them:** gold for titles, labels and buttons, white for values and sentences, gray only for disabled. No tones of our own.
- **Fonts:** the five of `Fonts.xml`. They look like the game's: money as the numbers in the bags, everything else as in its windows. Where a text has a font of the game, such as the large number, set its height with `ns.scale`.
- **Quality color** on borders, bars and marks, never on text. **One exception: the names of items in the list of loot,** because players know these names in these colors from everywhere in the game. Blue and purple reach only 4 to 1 on that ground instead of 4.5, as elsewhere in the game, so border and tooltip say the quality too. While the player points at the line, the name is white, because blue and purple get lost on the light strip.
- **Item pictures:** the real icon with `WhiteIconFrame`. **Bars:** `common-stat-bar-*`. **Row pointed at:** light strip of the game's lists.
- **Items of the sign pointed at** (`add-options-page`): the player chooses how they stand out in the bags, each in the color of its own quality. Glow is the default and the game's own glow on new items. Strong glow is the same art twice, White frame is `WhiteIconFrame` without a tint, Only darken the rest leaves them as they are. With these four, black at 0.6 lies over every other slot. Off changes nothing in the bags. No look pulses.
- **Buttons:** `UIPanelButtonTemplate`.
- **Not final yet:** dim the number, never show a zero.
- **Windows that stand alone** (`track-earnings`): close button with our own click handler, because the template's is blocked in combat. Notes get a reserved line. After Reset that line says what became of the session, until the next Start. Reset has a tooltip that explains it before the click. A sum stands below `Options_HorizontalDivider`, without an icon. The main button is bottom left, a button that opens another window bottom right. **Sums hang where the client draws them, not where it tells** (`extend-gold-tracker`): the large number stands in the middle as the player sees it, and the last coins end where bar and divider end. The window keeps its size in every state, with three exceptions, in which its upper left corner stays: an amount above 88,888 gold and 100 counted hours can make it wider, and the second value makes it higher.
- **XP window** (`track-xp`, with a build sheet of its own): built like the gold tracker. Its bar is not what the number is made of but the level, in the blue and purple of the game's own XP bar: dark what was there before the session, bright what the session added, and a low strip for the rested XP. The time to the next level and the rested XP stand above the three parts of Total, in rows without an icon. XP is written with `BreakUpLargeNumbers`, in the fonts of money.
- **XP history** (`keep-xp-history`, with a build sheet of its own): built like the gold history. The best number only looks at sessions near the present level and of at least 10 minutes, and the title names these levels. A row that is not compared has no bar, because an empty one would look like zero XP, and its two lines stand in the middle of the row. Its tooltip says why. Nothing in the window says a word about rested XP.
- **Dungeon or open zone, in both histories** (`mark-dungeons`, with a build sheet of its own): one of the game's small signs stands in front of the name of a dungeon, a raid or a battleground, 18 by 18 and without a tint. An open zone has none. If one of the three was part of a session that is named after an open zone, a plus and its sign stand behind the name. The word, such as "Dungeon", stands only in the tooltip, in brackets behind the name. Dungeon and raid differ only by color, as in the game: the name and the word tell them apart.
- **A new dungeon is a new session** (`split-sessions-at-dungeons`, with a build sheet of its own): at the door nothing pops up, nothing asks and nothing makes a sound. The player is told in two places: one line in the chat for both trackers, three seconds later, which names the dungeon that was entered, and "Your last session was saved." under the bar, until five minutes are counted. If there was nothing to save, the chat says nothing, and under the bar stands the reason that Reset would show, such as "Not saved: nothing was counted.", just as long. The name of the dungeon does not stand in the tracker, because the window would have to be as wide as the longest one.
  - **The button of a paused tracker says "Start" and not "Resume"** only where a click begins a new session: in another dungeon or raid than the last one of the session, with at least one minute counted, and never at the highest level. If there is something to save, "Start saves this session first." stands under the bar before the click. Word and note follow the place by themselves. The click makes the one sound of Start.
  - **Order of the notes under the bar,** of which the large form shows the first and the small one all: "Start saves this session first.", or else "Your last session was saved." or why it was not, then loot that could not be counted, the first minute, auction prices that were off, and the group share.
- **List of loot** (`extend-gold-tracker`, with a build sheet of its own): one window for the running session and for a saved one, built like the histories: the sum on top, then what it belongs to, then a line for each income, the newest first. Time, icon with the border of its quality, name, count, value. Names that are too long end with "...", counts and values are never cut. Pointed at, a line has the light strip and an item the game's own tooltip. A click on a line does nothing. **Nothing in the list moves while the player reads,** which is while the mouse is on it or it is scrolled down: what is new waits, and "3 new" with an arrow above it says so. Only a list without a line takes new ones at once. Below the list is one reserved line for a note, and no state changes the size of the window. In another dungeon it goes on with the new session, and while the player reads, that waits too, until a click in the tracker at the latest. After Reset it stays with the saved session, because there the player has ended it.
- **Ways to the list:** in the large tracker a square button of 20 in the empty place of the icon in front of "Total", with the art of the coin at the bags and a picture of our own, three lines with dots. It is pressed in, with the gold frame, only while the running session or "No session" is shown. In the gold history a click on a row. The row whose loot is open keeps its strip, and the last line of its tooltip, in green, says what a click does. Nothing else on it says that it can be clicked. A drag on it still moves the window. The rows of the XP history take no clicks. While the list stands where the tooltip of a row would hang, the tooltip hangs on the other side.
- **Prices from another addon** (`name-auction-prices`, with a build sheet of its own): the player sees a word that says what the price is, "Auction" as the counterpart of "Vendor". No name and no logo of that addon stands beside a price or in a title: "TradeSkillMaster" is only the source and the cause, and "TSM" is nowhere in the game.
  - **Pointing at it says what the price is, that the cut of the auction house is not taken off, and where it comes from,** with the credit letter for letter: "Pricing data from TradeSkillMaster" and "tradeskillmaster.com", each in one line. **Whoever shows such a price in a new place gives it the credit there.** The one exception are the lines in the list of loot: they keep the item's own tooltip, because the credit is at the head of their column.
  - The whole line answers, the word with its sum, and not only the word. At rest nothing shows that. While the mouse is there, the light strip of our lists lies behind the line, at once, and as long as the line is there. The place that answers is as wide as its columns and never follows a sum.
  - The tooltip comes at once, but in the price row after 0.3 seconds: the mouse crosses that line on its way from the types to the rarities. It has no number of its own.
- **Second value "Auction"** (`extend-gold-tracker`, the word from `name-auction-prices`): a line "Auction" below the number, much smaller than that, and a row "Auction" below Total that looks like it. In the small form only the line, with the sum in the tooltip. In the list of loot a second column, under "Vendor" and "Auction", and each column adds up to its own sum on top. In the history only a line in the tooltip of a row. The large number, bars and the best session always go by the vendor price. Without TSM nothing in tracker, list and history says a word about it.
- **Small form** (`minimize-trackers`, with a build sheet of its own): both trackers have one, both histories and the list of loot do not. The game's red arrow beside the X switches. The small form is as wide as the large one and keeps title, number and time in their places. With auction prices the gold tracker has its line "Auction" between the last two, and its tooltip ends with what that is and the credit. To the left of them is one button to start and pause, to the right "Paused". Nothing in it flashes. Everything else that the large form shows, every note too, stands in a tooltip while the player points at the window. X, arrow and button have a tooltip as well. That of the button is the word of the large one, or "Start saves this session first." where a click does that.
- **Options pages** (`add-options-page` and `add-highlight-row`, each with a build sheet of its own, `extend-gold-tracker` for the order of the first, and `mark-gathering-nodes` and `add-skill-to-beam` for the third): Baggregate under AddOns in the game's options, and below it Price Row and Gathering. What belongs to the price row alone stands on the second, beam, arrow and radar on the third, everything else on the first. What is for everything stands on top without a heading. A switch that belongs to another one stands below it, with a smaller label further to the right, and is gray without a note while that one is off. All copy the places, fonts and parts of the game's own pages, not those of our windows, and grow with no text size. Previews show the highlight, the text size, the price row, and beam and radar with the same code as the bags, the gold tracker, the row and the radar itself. A note stands beside a box only for what the player would not see otherwise. **Two exceptions:** the credit beside both switches "Auction prices", all the time while they can be used, and beside "Radar" how many places are remembered, and how many GatherMate2 has in this zone, because nothing else shows it. **What does nothing has to say so:** a switch that can be clicked but has no effect, such as beam and radar with the interface for gamepads or the radar and the arrow after an error of ours, has a note with the reason and, if there is one, the way out. Everything that cannot be taken back asks first, in the game's own box. **A color is chosen with a row of squares** (`add-skill-to-beam`): 20 by 20, 28 apart, the chosen one with a white edge, each with its name as a tooltip, and the last one for a color of the player's own from the game's palette. The first page has room for one more row, the second for none and the third for five, so the next setting needs a design first.
- **A setting that needs another addon** (`add-tsm-prices`): while that addon is missing, has nothing to give or keeps failing, the whole setting is gray, box and label, and a note beside it gives the reason, in the place where the credit stands otherwise. The name of the setting says what it brings, "Auction prices", and the reason names the addon. The tick still shows what the player has chosen, and pointing at it still shows its tooltip. A click does nothing and makes no sound. We never change the choice because the addon is missing.
- **Tracker that is switched off:** its entry in the menu of the gear, window, chat line and its part of the entry at the minimap are gone. With the gold tracker the list of loot closes too. With both off, a click on the gear opens the page Price Row at once.
- **Button at the bags** (`add-bag-button`, with a build sheet of its own): one gold coin of 14 on the art of the game's red buttons, 22 by 22, 2 left of the X, in the combined window and in the backpack. It opens and closes the price row. While the row is open, the button is pressed in and the game's gold frame for a chosen picture lies around it, because the pressed art alone is lost at this size. Its tooltip hangs inside the bag window. The game's title is not moved. Where the row has to lie over the bags, it is narrow and in line with their left edge, so that button and X stay free.
- **Price row** (`add-highlight-row`, with a build sheet of its own): one slim row above the bags, types left, price in the middle, rarities right, gear at the end. Round means point, square means click. The signs fold into more lines when the middle needs room, never while the player points. It hides nothing and keeps nothing switched on. The better the rarity, the smaller the hole in its ring. Size changes the whole row, Text Size only letters. A sign steps back by darker colors, never by alpha: the client would let its ring shine through the black hole.
- **Distances in the price row** (`space-price-row`, with a build sheet of its own, whose heights, places and plate replace the older ones): nothing in it touches. These are the least distances, from edge to edge of what the player sees, in units of the row. `tests/spacing_test.lua` keeps them.
  - From digits, coins and words to the ring of a sign or to the gear: 12
  - From everything to the thin line of the plate: 7
  - From a sign to the next one of its group, across and down: 4. From the types to the rarities: 8
  - From the last sign of a line to the gear: 12 beside the price, 6 below it
  - Times the letters: 4 from the name above to the first price, 5 from the first price to the second, 8 from "Vendor" and "Auction" to their sums
  - From the light strip behind "Auction" to the ring of a sign or to the gear: 8. To the thin line: 3. It is as high as its line, 18 times the letters, but above and below the letters it reaches no further than 4, as on both sides
  - From the plate to the metal frame of the bags: 7 up to size 100%, 6 at 150%. For that the row stands 12 above the bag window.
  - Two exceptions: the light ring of the sign that is pointed at comes as near as 2 to its neighbours, and a mark above a capital letter as near as about 5 to the line.
- **Distances in the trackers, the histories and the list of loot** (`extend-gold-tracker`): nothing in them touches either. The least distances stand once, in its build sheet under "Least distances". `tests/window_spacing_test.lua` keeps them, with numbers of its own. Whoever adds a part to one of these windows gives it a distance there.
- **The plate of the price row is ours:** a flat dark ground, a thin bronze line along the edge of the row, and a dark edge around that for bright ground. Not the background of the game's menus, because its clear margins change with the height of the row. No light lies behind the price: it told nothing.
- **Two prices in the row** (`add-tsm-prices`, with a build sheet of its own): one block in the middle of the middle. The name of what is shown stands above it, as with one price. In the block, the names of the prices, "Vendor" and "Auction", have their left edges in line on the left, and the sums their right edges on the right, with 8 between the names and the widest sum. Coins count where they are drawn, not where the client tells, so that words and coins end at the same place. Both sums have the same size and brightness, because neither is the better one, and there is no sum of both. **The columns never move from sign to sign:** only numbers and words change. They get wider only while the player points at nothing, and until then both sums get smaller together. A missing price has a word, "No sell price" or "No price", and never a zero. If nothing is there at all, one sentence stands in place of both lines, without their names. With one price the row looks as if there had never been a second one.
- **Signs on the items** (`mark-item-types`, with a build sheet of its own): one round sign of 16 in the upper right corner of every slot with an item, flush with the edge. A dark disc, a picture in its own colors, and around it a ring in the quality color, thinner and dimmer for Poor and Common, because most items are one of the two. Choose a picture by its shape first: at this size and without color it still has to be told from the others. A tinted picture gets lost. **Only the check for a left over item is light,** a dark check on a light disc, so that it is found at once: never make another sign light. No word may sound like "can be thrown away", because a later quest can still ask for the item: say "Left over from" and the name of the quest, never "stale", "junk", "safe to delete" or "no longer needed", and draw no trash can and no red X.
- **Marks on weapons and armor** (`mark-boe-gear`, with a build sheet of its own): they say whether the piece is bound, in the lower right corner of its slot. What the player looks for, a piece that can still be sold or given away, has a word in white: "BoE". The rest, what is soulbound, has a quiet lock on a black disc, without a ring, because a ring stands for the quality. The word has the place and the font of the stack number, and like that number it does not follow Text Size. Where there is nothing to say, there is nothing: no mark on what never binds, none beside the number of a stack, and none while the game has not told yet. The marks belong to their sign and have no switch of their own. That only the check is light goes on to hold for the signs.
- **Gold means there now** (`mark-gathering-nodes`, with a build sheet of its own that has all sizes). For everything that shows herbs, ore and fish: what is there at this moment is gold, the game's dots on the radar and the light beam. What is only remembered is dark with a gray line and has no gold. So the player sees without a word what is worth the way. **The beam alone can have another color,** because the player may choose one that stands out from the ground they play on. On the radar gold goes on to mean now, whatever was chosen.
- **Light beam:** a column of gold and white light that rises from the foot of the herb or vein right by the player, 240 high for a herb and 290 for a vein, faint in front of the node and brightest above it. In it is the round sign of the kind, over the game's own icon, and above that the name. No ring: the game doesn't tell where the ground is. Black below the gold keeps it visible on snow and in the sky. Only one stands at a time, that on the node which the Interact Key would pick.
- **Skill at the beam** (`add-skill-to-beam`, with a build sheet of its own that has all sizes): a second line in white below the name, on the same dark strip, "Mining 43, needs 1". Never "38 / 65", because the game writes skill and maximum like that, and never red. A small arrow up behind it says that a point is possible, in the colors of the profession window. Without a number the line is missing, and never guessed.
- **Too hard is gray and has a lock:** the light without its white middle, the ring of the sign and the rays are gray, the lock of the bags stands in place of the picture, and the line begins with "Needs". So it can be told without color too, and a chosen color never means anything. Nothing points to what is too hard.
- **Color of the beam:** gold until the player chooses another one. The colored light, the ring of the sign, the rays, the arrow and both samples on the page have it. White middle, black edges, name, skill line and everything on the radar keep their own. A color that is too dark is made lighter, and one close to gray gets a note.
- **Arrow to the beam,** off at first: it helps only with what the player does not see. Toward a place that is known it points and turns along, but never to one where the player has gathered in the last five minutes, otherwise it points down and says "Behind you". It stands on a circle around the character, below every window, takes no click, makes no sound and goes after ten seconds. The words are needed: an arrow down alone could mean "here". While the node is beside the screen, the sign of the beam stays at that edge, without a name.
- **Radar:** the game's own minimap, 560 of 768 high in the middle of the screen, without its ground, so that only its dots are seen. It turns with the character, and up is where the character looks. Below the dots lie two dotted lines for 100 and 200 yards, which do not turn, the sign of what is tracked above, and our rings.
  - **A ring** stands where the player gathered before. Three states need no legend: a dot in a ring is there now, an empty ring is not there now, a dot without a ring is new to the player. Rings are dark and quiet, because most of them are empty. **Places of the addon GatherMate2** have the same ring at .75 of the size and .7 of the strength: they say less than those of the player, because nobody knows how old they are.
  - **It never takes the mouse,** neither ours nor the map. It lies below all windows and below the beam.
  - It opens and closes by itself while its switch is on, without a sound or a word. The chat says something only after the key or the command, one line, and only if the radar cannot open at once or nothing else shows that it is off.
  - **While it is open, the corner of the minimap is empty,** and there stands "Close Radar". Whoever takes away something that the player knows leaves the way back in its place.
- **Rare find:** nodes that can give something expensive have rays. The rays of the beam have its color and open once, those of a ring are white, because gold means there now, and never move. The words are "it can give a rare find", never "it will" and never "valuable".
- **Spacing:** 4, 8, 12, 16. **Motion:** after a changed amount, at most 0.3 s. Something that comes into the world may move once, also at most 0.3 s: the beam grows and its rays open, at most once a minute and not after a fight, and our parts of the radar fade in. Nothing pulses, and what goes is gone at once. **Sound:** only the game's own.

## Quality bar

The window should feel modern and rich, and be easy and pleasant to use. It does when each of these is true:

- [ ] **One thing is seen first.** The number the player came for is at least 1.5 times the body size, and nothing else is as large or as bright. It still stands out when the picture is shrunk to a quarter.
- [ ] **It shows, not only tells.** At least one element besides text and lines carries information at a glance, such as a bar for each quality's share or an item icon. Decoration that says nothing comes out.
- [ ] **It belongs to this addon.** If the layout would suit a damage meter as well with other words, it is not finished.
- [ ] **Spacing has a system.** All gaps come from one short scale, and the gap between groups is at least twice the gap inside one.
- [ ] **Everything clickable answers.** Rest, hover, pressed and disabled look different, and not by color alone. Hover shows at once. Nothing looks clickable that is not.
- [ ] **Motion explains.** It follows a click or a changed value, lasts 0.1 to 0.3 seconds, slows down at the end, never repeats and never moves what the player is about to click. The final values are readable without waiting for it.
- [ ] **It needs no manual.** A new player can say what the window shows and what each button does. The most common action takes one click.
- [ ] **Text stands out** from the brightest and the darkest spot behind it, at least 4.5 to 1.

"Rich" never outranks a hard rule or the accessibility check below.

## Hard rules

- **Quality color:** read `ColorManager.GetColorDataForItemQuality(quality)` every time you draw. Players can override these colors, and the client then replaces the whole color table, so a stored color goes stale. It can return nil: use white then.
- **Redraw** when the client reports `ColorManager.OnColorDataUpdated`.
- **Never color alone.** Every row also shows the quality name. In the price row the hole of the ring and the name in the middle do this. **One exception: the lines of the list of loot.** They have no room for the word, and the border of the icon and the item's tooltip repeat the quality.
- **Use the client's own words** where they exist, because they are already translated: `_G["ITEM_QUALITY" .. quality .. "_DESC"]`, `TOTAL`, `SELL_PRICE`.
- **Money:** `GetMoneyString(copper, true)`. It separates thousands and switches from coin icons to letters in colorblind mode. In a tooltip use `GameTooltip_AddMoneyLine(GameTooltip, copper)`.
- **Fonts:** font objects only, never `SetFont` with a file path. A font object switches to the right font per alphabet; a path does not.
- **Body text:** use the fonts of `Fonts.xml`, for money `BaggregateFontNumber`. They follow our Text Size: the one chosen on the options page, or else the game's. Not the game's `UserScaledFontGame*`: the game sets their height itself, so our setting would not reach them. The plain `GameFont*` follow neither. Only the options page uses them as they are. Not confirmed: how our fonts look in the game. Check with a screenshot.
- **Only what the client can draw.** Use the means in `visual-means.md`: Blizzard's art or own shapes, whichever the chosen direction asks for. Ship an own image file only when neither can do it.
- **No symbols such as ✓ or ▾ in text.** Reported to show as empty boxes. Use a texture.
- **Say "vendor price", meaning the price the game lists.** Do not promise that a vendor pays it. That is not confirmed.

## Pick the surface

| Need | Default |
|---|---|
| The price row | Plain frame, child of `UIParent`, only above the bags, or beside them where there is no room. It closes with them, so it has no X. It opens with them too, unless the player has switched that off. While they are open, the coin in their title bar opens and closes it, and it cannot be dragged. While no bag window of the game is open, it can be put anywhere, by its middle |
| A window that stands on its own | `DefaultPanelFlatTemplate` with `SetTitle()`, movable. It has no close button of its own: add `UIPanelCloseButtonDefaultAnchors` |
| Detail about one row | `GameTooltip` |
| Something about one item in the bags | Its sign, and a line at the end of the item's own tooltip |
| Opening it | `/baggregate`, and the coin in the title bar of the bags, for the price row. The trackers are in the menu of its gear, and there is one entry in the game's addon list at the minimap. A click opens the gold tracker, with gold switched off the XP tracker, and with both off the price row. A right-click always opens the page Baggregate. No minimap button of our own and no library for one |
| A list that can get long | A window from `ns.createListWindow`, as both histories and the list of loot have it: the game's list between two thin lines, ten rows or fewer in sight, closed by its X and by Escape |
| Something in the world by the player | The light beam, on the nameplate that the game gives to a herb or a vein. Other things in the world have no place that an addon can ask for. Where the beam itself is no addon can ask either, so an arrow can only point to a place that was remembered |
| Something further away | The radar. The game hides from addons what its dots are, so they cannot be named, counted or colored |
| Options | A row on one of our three pages in the game's options, all of them canvas pages. One more row fits on the first, none on the second, five on the third. See "Options page" in `ui-templates.md` |

Edit Mode: no documented way for addon frames to join it was found. Use a normal movable frame.

## Layout

- Give padding, row height and gaps named constants.
- Put labels on the left and amounts that are compared right-aligned in one column, so the digits line up. The one large number may stand elsewhere.
- Order rarities Poor, Common, Uncommon, Rare, Epic, Legendary. Forever does not use Artifact and Heirloom.
- In a window, rows must add up to the total. The signs of the price row do not, because an item belongs to several of them. An item of another quality has no ring, and still counts in the sum and for its type.
- Measure text to get row height and money column width. Fixed sizes break with larger text and with long German or Russian words. Never cut off money.
- Multiply sizes with `ns.scale`, not with the game's `TextSizeManager`, which does not know the size chosen on the options page. Measure again at our own event `Baggregate.TextSize`.
- Keep every window on screen. Each can be dragged with the left button and stays where it is let go. The price row can be dragged only while no bag window of the game is open, and never to a side of the bags.
- Follow the player's UI scale. Never change it.
- Body text at least 10 at the normal Text Size, click targets at least 24 by 24. These are community guidance; no Blizzard number was found.
- For crisp 1px borders use `frame:SetRoundLayoutToNearestPixel(true)`. `PixelUtil.SetSize`, `SetWidth`, `SetHeight` and `SetPoint` are marked deprecated.

## States to design

Decide what each one looks like before any code is written:

1. Bags are empty.
2. Some items are still loading. It must not look like zero, and the total must not look final.
3. Nothing in the bags has a vendor price.
4. Only one quality is present.
5. All six qualities are present.
6. The total is very large, for example 123,456 gold 78 silver 90 copper.

Add the states the feature brings with it, such as a paused session or a tracker that is switched off.

## Tooltips

- `GameTooltip:SetOwner(row, anchor)`, add the lines, then `GameTooltip:Show()`.
- Hide it with `ns.hideTooltip(owner)`, which does so only while the tooltip belongs to that part of ours. The game shares this tooltip, so a redraw would otherwise close the one of a bag item.
- Do not create tooltip frames of your own.
- **It never covers what the player points at,** as long as there is room. It hangs on the whole window or on the whole row, not on the part that is pointed at:

  | On | Places, the first with room counts |
  |---|---|
  | A tracker | Below or above it, in the lower half of the screen above first, then beside it: right, then left |
  | The list of loot | Beside it: right, then left |
  | The price row beside open bags | Above it in its middle, on its left, below it |
  | The price row without an open bag | Above it, below it |

  So a tooltip goes beside its window if it has no room above or below. Beside a window the upper edges are in line. The rows of both histories and of the list, the X, the arrow, Reset and the coin have places of their own.

## Accessibility check

Run for every change to what the player sees:

- [ ] Colorblind mode on: money shows letters and every row is still understandable
- [ ] One quality color changed in the game options: the row follows without `/reload`
- [ ] Text Size at maximum, which is 200% or Gigantic on the options page: nothing overlaps or is cut off
- [ ] UI scale at minimum and at maximum
- [ ] Escape closes the price row and every window, such as both histories and the list of loot, except those that have to stay open in a fight: the gold tracker and the XP tracker
- [ ] The longest labels fit

## Screenshot review

1. The screenshot should also show a Blizzard window at the same scale. If it does not, ask for one that does.
2. Compare it with the approved mockup and build sheet, if there are any: alignment, spacing, text size, borders, colors.
3. Name each defect with the frame and the constant to change.
4. Do not describe a look you have not seen.

A mockup proves less than a screenshot. **The client draws a coin further right than it tells, so a mockup with estimated widths does not prove that nothing touches.** Take the widths that were measured in the game, from the build sheet of `space-price-row`, "Measured", and measure every pair of neighbours, not only whether the frames overlap. The two tests for distances do that with what our own code draws.

---
Adapts ideas from (MIT): toresoysal/wow-forever-addon-creator, danieldichterheineman/wow-addon-skills, Wafhi3n/wow-addon-workspace, elithrar/dotfiles, V2-VanishsVault/VaultUI, bdbch/wow-skills.

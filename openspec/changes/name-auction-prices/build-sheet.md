# Build sheet: "Auction" instead of "TSM", and where the prices come from

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units, those of the price row in units of the row at size 100%. **What is not named here stays as in the build sheets of `add-tsm-prices`, `space-price-row` and `extend-gold-tracker`,** above all places, fonts, colors, distances, what is counted, asked and saved, and the names of saved fields. Paths are below `Interface/AddOns/`, branch `forever`, read on 2026-12-27. GS = `GlobalStrings/enUS.lua` of the dump, ST = `Blizzard_SharedXML/SharedTooltipTemplates.lua`. t = Text Size, letters = those of the prices in the row. **Nothing here was run in the game.**

## The choices, one recommendation each
| Choice | Recommended | Why |
|---|---|---|
| The word | "Auction", our own text, English in every language | The client has none for one auction. `AUCTIONS` (GS:1150) is a heading over the player's own auctions and "Ventes", sales, in French. `BUTTON_LAG_AUCTIONHOUSE` (GS:3004) "Auction House" is right everywhere, but twice as wide: over a separate bag the prices would shrink to 67 to 85% |
| What is pointed at | The word with its number, in each place | Whoever wonders about a number moves the mouse onto it |
| Can one see that? | Not at rest. Pointed at, the light strip of our lists answers | An "i" would look like a second button below the list button, and the price row has no room for one |
| Price row: when | Strip at once, **tooltip after 0.3 s** | The mouse crosses this line on its way from the types to the rarities |
| Credit in plain sight | **Beside both switches,** in the place of the note, which is empty while they work | It takes no room and moves nothing |
| Lines in the list of loot | Keep the item's own tooltip, without the credit | It stands at the head of the same column and at the sum on top |

## What answers, and where the tooltip hangs
| Place | Area | Tooltip hangs |
|---|---|---|
| Price row, bags open | Line "Auction": the block of names and sums and 4 more on both sides, 18 x letters high. Its width is set when the row is arranged, not by the sum that is shown | 6 above the row, in its middle. No room: 6 left of it, upper edges in line |
| Price row, no bag open | None of its own. The middle drags the row, and its tooltip "Drag to move" gets the text below a gap | 6 above the row, in its middle. No room: 6 below it. Until now `ANCHOR_TOP`, where a higher tooltip could be pushed onto the row |
| Tracker, large | Line below the number: content and 6 on both sides wide, 14 t + 2 high. Row below Total: the whole row | As the list button: 4 or 6 below or above the window. **New for all that hangs there, also in the XP tracker:** if it does not fit there, 4 right of the window, else 4 left of it, upper edges in line. Needed from a Text Size of 171% on |
| Tracker, small | The window, as today. The line must not take the mouse there, or the tooltip of the window would go | The same |
| List of loot | Line below the number: from 6 left of the content to its right end. Head "Auction": its column and 6 on both sides, as high as the line of the heads | **4 right of the window,** upper edges in line. No room: 4 left. Below a window 412 high it would be far away |
| Gold history, both switches | As today | As today |

- **Takes mouse motion only,** never clicks, as the lines of the list do. So a drag that begins there still moves the window, and a click in the row falls on the row as before.
- **Strip:** the one of our lists at .2, behind the letters. In the row it stays 8 from the rings and 3 from the line of the plate.
- **Never flickers:** no area follows the width of a sum, so growing sums do not take the mouse away. The tooltip has no number of its own, except in the small tracker, where it is written anew as today.
- "Fits" counts the height of the finished tooltip and the 25 that the client keeps free above it (ST:14).
- **It goes** when the mouse leaves, the row or window hides, a drag begins, or the line does. That also ends the 0.3 s. No motion, no sound.
- **States.** While something loads, and with "No price" or "--" in place of the sum, all of it answers. With empty bags the row has no such line, and an empty list has no head, so nothing answers there. Pointing at a sign has no tooltip, as today. Without auction prices nothing says a word about them, as today.

## Tooltips
Title white (`GameTooltip_SetTitle`, ST:128), sentences gold (`GameTooltip_AddNormalLine`, ST:142), credit white (`GameTooltip_AddHighlightLine`, ST:150). **The two lines of the credit never wrap** (third value false).
| Place | Lines |
|---|---|
| Price row | "Auction" / "The market value of your items at the auction house, not a promise." / "Soulbound, gray and unpriced items are left out." / gap / credit |
| Tracker large, list | "Auction" / "The market value of your loot at the auction house, not a promise." / "Soulbound, gray and unpriced items count at their vendor price." / gap / credit |
| Middle of the row, no bag open | As today, then a gap and the lines of the price row |
| Tracker small | As today with "Auction" below Total, notes, gap, "Auction is a market value, not a promise. Loot without one counts at its vendor price.", credit. Without a session as today, without auction prices neither sentence nor credit |
| Row of the history with such a value | Places, gap, "Auction Value per Hour" with its amount, gap, notes, gap, the sentence of the small tracker, credit, gap, green line. A row without the value: as today |
| **Credit** | **"Pricing data from TradeSkillMaster"** / **"tradeskillmaster.com"**, letter for letter. The game cannot open it |

Estimated sizes at 100%: 260 by 128, small tracker 263 by 156 instead of 76 high, history 315 by 162. At 200% 432 by 238, small 432 by 294. Where the client breaks a line is not known.

## Every text that changes
| Place | Old | New |
|---|---|---|
| Row, second line. Tracker, line and row. Tooltip of the small one. List, line on top and head | "TSM" | "Auction" |
| Tooltip of a history row | "TSM per Hour" | "Auction Value per Hour". "Auction per Hour" could be read as a count |
| Note in tracker and list, tooltips | "TSM was off for some of the loot." | "Auction prices were off for some loot." 369 wide at 200%, so it widens nothing. "of the" would make it 432 |
| Last line at an item in the list | "No TSM price: counted at its vendor price." | "No auction price: counted at its vendor price." |
| Both switches, also the titles of their tooltips | "TradeSkillMaster (TSM)" | "Auction prices" |
| Beside a switch that can be used, ticked or not | | "Pricing data from TradeSkillMaster (tradeskillmaster.com)", font and place of the note, 284 of 359 wide |
| Beside it, addon missing | "TradeSkillMaster is not installed." | "Needs the addon TradeSkillMaster, which is not installed." |
| The four other reasons, "No price", headings and questions | | As they are. A gray switch still shows its tooltip, and with the gold tracker off it has no note at all |
| Tooltip, page Price Row | First paragraph | "Adds a second line, "Auction", to the price row: the market value of your items, from the addon TradeSkillMaster." The other two stay. **Fourth:** the credit in two lines, gold as all of it |
| Tooltip, page Baggregate | First paragraph | "Adds a second value, "Auction", to the gold tracker, its history and the list of loot: what your loot brings if you sell at the auction house what has a price in the addon TradeSkillMaster, and the rest to a vendor." The other two stay. **Fourth:** the same credit |

## What gets wider: played with the layout code of the addon in a copy with the new words
"Auction" is 37.5 wide at 10, "Vendor" 36.5, "TSM" 21.7. **Both distance tests find nothing too near,** 280,656 cases of the row and 18,558 of the windows. Only the expected width at 200% has to change in `tests/window_spacing_test.lua`: **422 by 418, small 422 by 152.**
| | Changes |
|---|---|
| Tracker, both forms, English | Same up to 114%: 269, 287. At 143% 329 instead of 323, 171% 378 instead of 359, **200% 422 instead of 401.** From 1,000,000 gold on 279 instead of 269, at 200% 457 instead of 436. The upper left corner stays, no height changes |
| Tracker and row in German and Russian. List, history, both pages | Nothing. Their own words are wider already |
| Price row, English | Nothing at 100%: 58 high above combined bags, 116 above a separate one with 12 signs, and 130 at Text Size 200%. |
| The same, elsewhere | Above a separate bag prices up to 1.1% smaller. In 5 of 10,368 cases the signs take one more line, for example at size 110% with Text Size 114%, 82 high instead of 62. Then the row finds its place by its rule, which can be beside the bags |

**What gives way:** at large text the width of the tracker, over a separate bag the size of both prices together. Never a distance.

## What the terms call for, and what is only cautious
- **Called for,** as the main session has summed them up: the exact words and a link wherever the prices are shown to others. We have them on pointing, in every place. **That pointing is enough is our reading.** And no look of being TradeSkillMaster or endorsed by it: no logo, no "TSM", its name only as source or cause.
- **Only cautious:** the credit in plain sight on both pages, and the same words with a real link in README and CHANGELOG.
- **If they want it in plain sight beside the prices:** tracker and list have a reserved line for notes, where "Pricing data from TradeSkillMaster" fits without changing a size, but only while no note stands there. The address would stay in the tooltip. The row has no room for it.

## Assumptions, first what the player loses or is not told
1. In the game nothing says that "Auction" is what was called "TSM". Only README and CHANGELOG can. 2. At rest nothing shows that one can point at it, and in row, tracker, list and history the credit is there only then. The address cannot be clicked. 3. The word is English in every language. 4. In the tracker "Auction" could be taken for income from auctions, until one points at it. 5. The lines in the list have no credit of their own. 6. No tooltip says whether a price is that of the realm or the region, or how old it is. That the cut of the auction house is not taken off only the switches say. 7. The tooltip of the small tracker is about twice as high, at every pointing. 8. With large text the tracker covers up to 21 more. 9. "Unpriced" also means items that TradeSkillMaster does not know.
10. Settled by the main session: "Auction" where "TSM" stood, as the counterpart of "Vendor", from the client if a text fits, else English. "TradeSkillMaster" stays as source and cause, "TSM" goes from the game. Credit on pointing in every place, with one or two sentences before it that differ. Both switches have it too. Nothing else changes, saved names neither. 11. The terms are followed by our reading. They are written for files that we do not use, the Terms of Service are unread, and three versions went out without the credit.

## To look at in the game
1. Row above combined and separate bags: point at "Auction", then go across all signs several times: no tooltip on the way. 2. Bags as high as the screen allows: the tooltip hangs left of the row. 3. No bag open: drag by the middle, right-click, tooltip. 4. Tracker and list: begin a drag on "Auction". 5. Keep the mouse there while loot comes in. 6. Text Size of the game and ours at 200%, tracker in the middle of the screen: the tooltip hangs beside it. 7. How the client breaks the lines, and that both lines of the credit stay whole. 8. Both pages: the credit beside the box in one line, switch off and on. 9. The small tracker: is its tooltip too long for a glance?

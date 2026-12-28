# Open points

Last brought up to date: 2026-12-28. Whoever settles or finds a point changes it here in the same commit.

## What comes next

1. **The coin at the bags,** change `add-bag-button`, ordered by the owner on 2026-12-25. Its groups 1 to 3 were built on the same day. Also on 2026-12-25 `reviewer` and `bughunter` checked the whole change and found no defects, and their small findings are fixed. It goes out as v0.0.7-alpha on 2026-12-25 together with the fix of the highlight (commit e811ff3), on the owner's order. Still to come after the release: the owner's checks 4.1 to 4.6 in the game and the designer's comparison 4.7.
2. **The settings page,** change `add-options-page`. Its groups 1 to 4 were built and committed on 2026-12-25. On the same day `reviewer` and `bughunter` checked the whole change and found no defects, and their small findings are fixed. It goes out as v0.0.6-alpha on 2026-12-25, on the owner's order. Still to come after the release: the owner's checks 5.1 to 5.10 in the game, and the run of `xmllint` below.
   - Task 1.1 is open only because `xmllint` is not installed on the Windows PC. `xmllint --noout Fonts.xml LootWindow.xml` has to run once, for example on the Mac, and say nothing. The second file is from `extend-gold-tracker`.
3. **A history for XP sessions,** like the one for gold, change `keep-xp-history`. The owner ordered the plan on 2026-12-25 and said on 2026-12-26 to build it. Its groups 1 to 4 were built on that day. On the same day `reviewer` and `bughunter` checked the whole change and found no defects, and their small findings are fixed. It goes out as v0.0.8-alpha on 2026-12-26, on the owner's order. Still to come after the release: the owner's checks 5.1 to 5.7 in the game and the designer's comparison 5.8.
4. **Signs for dungeons, raids and battlegrounds in both histories,** change `mark-dungeons`. The owner ordered the plan on 2026-12-25 and said on 2026-12-26 to build it. Its groups 2 to 4 were built on that day. On the same day `reviewer` and `bughunter` checked the whole change and found no defects, and their small findings are fixed. It goes out as v0.0.8-alpha on 2026-12-26 together with `keep-xp-history`, on the owner's order. Still to come after the release: the owner's checks 5.1 to 5.5 in the game, of which 5.1 begins in the old version, before the update, and the designer's comparison 5.6.
   - Task 1.1, one look at the client by the owner, is half done. On 2026-12-26, inside Dire Maul, `GetRealZoneText()` gave "Dire Maul" and `GetInstanceInfo()` "Dire Maul", "party", 1, "Normal", 5, 0, false, 429, and the same again after `/reload`. That is what the plan expects. **Left:** walk out of a dungeon, and go in, die and release, with the line of 1.1 pasted before. Outside, also as a ghost, the last line of each step has to name the zone on the map and have the word "none".
   - A second reading there says that the name is not hidden. It was asked for as one in a fight, but whether the owner was in one is not known. A battleground is not read yet either, see check 5.4. Until then `Zones.lua` asks whether a value is hidden.
   - Worth one look, asked for by `bughunter`: with `/etrace` open, go into a dungeon once and out again. Does `ZONE_CHANGED_NEW_AREA` come between `PLAYER_LEAVING_WORLD` and `PLAYER_ENTERING_WORLD`? If it does, and the client still has the old zone then, the loading screen counts for that zone instead of for none. That is a few seconds at most.
5. **A sign for the type of every item, and a check on quest items that are left over,** change `mark-item-types`. The owner asked for it on 2026-12-26. Researched, designed and planned on that day, and its groups 1 to 7 were built on the same day. Also on that day `reviewer` and `bughunter` checked the whole change, and `bughunter` checked the fixes of its serious findings again. All findings are fixed, and no look of theirs is open any more. It goes out as v0.0.9-alpha on 2026-12-26, on the owner's order. Still to come after the release: the owner's checks 8.1 to 8.12 in the game, with the designer's comparison in the last one. **Seen in part on 2026-12-26:** in a screenshot of v0.0.9-alpha with combined bags every item has its sign, and the owner said "it looks good". Separate bags, the keyring and the check on left over items are not seen yet, and the name of a green key that has the pouch is asked for (check 8.2).
   - Check 8.1, three lines for the chat, works with every version, so the owner can do it at once.
   - **A wrong check is a serious finding.** Whoever hears of a check on an item that a quest still needs adds its number to `GuardList.lua` at once. The cases that are known and accepted stand in numbers 1, 7 and 10 of the assumptions there.
   - **A second version** could also mark recipes, mounts and toys that are bound and that the character knows already (assumption 21 there). It first needs one look at the game, at the line "Already known" in their tooltips. `research.md` of the change has the sources, under "Other kinds of items that nobody needs any more". Not ordered and not planned: the owner has only asked to be told about such other kinds.
6. **"BoE" and a lock on weapons and armor in the bags,** change `mark-boe-gear`. The owner asked for it on 2026-12-26, after seeing the signs in the game. Researched, designed and planned on that day, and its groups 1 and 2 were built on the same day. It builds on `mark-item-types` and comes and goes with the switch "Item signs". Also on that day `reviewer` and `bughunter` checked the whole change and found no defects in the code, and the corrections to the texts are done. It goes out as v0.0.10-alpha on 2026-12-26, on the owner's order. Still to come after the release: the owner's checks 3.1 to 3.8 in the game, with the designer's comparison in the last one. **Seen in part on 2026-12-26:** in a screenshot of v0.0.10-alpha with combined bags "BoE" and the lock look as planned, and the owner said "looks good". Separate bags and a piece after it was worn are not seen yet (checks 3.1 to 3.3).
   - Check 3.1, one line for the chat with a piece that binds when equipped, before and after wearing it, works with every version, so the owner can do it at once. The answer before wearing follows from the screenshot. The one after wearing is open, and the lock on such a piece depends on it.
7. **The price row above the bags, in place of the bag panel,** change `add-highlight-row`. The owner ordered it on 2026-12-26. Researched and designed on that day. The owner picked design B, "Price in the middle", from three, and asked for a middle that can take a second price, for a size and for a choice of signs. Refined, planned and built on the same day by the owner's order: its groups 1 to 8 are built. Out as v0.0.11-alpha since 2026-12-26, on the owner's order.
   - **Reviewed on 2026-12-26.** `reviewer` checked the whole change and found one gap in the README. `bughunter` found two defects in the tooltip about closed bags. None was serious, and all are fixed. About 2,200 random sessions and more than a million layouts of bags ran without a wrong amount, an error or a highlight that stays.
   - **The tooltip about items in closed bags is gone again.** The owner saw "1 item is in a closed bag." in the game with v0.0.11-alpha on 2026-12-26, found it confusing, and said: "Remove the note". So nothing tells any more that some items of a sign are in a bag that is not open. Only without a bag window of the game a tooltip still says why nothing lights up. The version without this tooltip goes out as v0.0.12-alpha on the same day, on the owner's order.
   - Still to come after the release: the owner's checks 9.1 to 9.12 in the game, with the designer's comparison in the last one. None of them is confirmed yet.
   - Three checks can change something: 9.2, whether the plate behind the row is dark enough on snow (the fallback in the build sheet is void with `space-price-row`, which has a plate of ours), 9.6, whether items can be used in a fight while the row is pointed at, and 9.8, the time it takes. If that is too long, the row and the signs on the items share one reading of the bags (decision 16).
8. **Prices from the addon TradeSkillMaster (TSM),** change `add-tsm-prices`. The owner wants them, and on 2026-12-26 again: "we may show there another price line with TSM prices afterwards". On the same day the owner ordered "I want you to design and plan TSM addon integration for items thats are being picked. Which we going to add in to our inventroy panel." and "Reserach, design, plan", and then "Build it". Researched, designed and planned on 2026-12-26, and its groups 2 to 5 were built on the same day. Out as v0.0.13-alpha since 2026-12-27, on the owner's order. In short: a second line "TSM" below "Vendor" in the price row, for everything that is not soulbound, not gray and has a TSM price, with a switch on the page "Price Row". The gold tracker, both histories and the tooltips of items stay as they are.
   - **With point 10 the prices of TSM are in the gold tracker too, in its history and in the list of loot, and they are saved there.** So what is still open of task 6.1 matters more than before: if TSM's terms forbid showing or keeping such values, more has to go again than one line in the price row. **v0.0.15-alpha went out with that task open.** On 2026-12-27, before the order, the owner was told again that the terms had not been read by then and that this version uses TSM's prices in more places, and then decided: "Release it". **v0.0.16-alpha goes out with it open too.** On the same day, before that order, the owner was told that the Terms of Service are unread and that a credit on pointing is our reading, and decided again: "Release it".
   - **The second price works in the game with the prices of TSM.** Two screenshots of the owner from 2026-12-27 show both lines, once above combined and once above separate bags. **The layout had faults, which point 9 fixes:** coins lay on the signs, and signs stuck out of the plate.
   - **Seen in part on 2026-12-27** (check 6.2): in a screenshot of v0.0.13-alpha two prices stand above combined bags, "Vendor" with 12 gold 80 silver 22 copper and "TSM" with 197 gold 17 silver 89 copper. Pointing, "Loading...", loot and the comparison with TSM's tooltip are not seen yet.
   - **Seen in part on 2026-12-27** (check 6.6): both prices above combined and above separate bags at 100%. They overlapped and touched, which the change `space-price-row` fixes. The other sizes, 200% and 64% are not seen yet.
   - **Reviewed on 2026-12-26.** `reviewer` and `bughunter` checked the whole change and found no defects, and their small points are fixed. Among them: after five errors of TSM the page says that it keeps failing, and no longer that it has no prices.
   - **What `bughunter` could not show outside the game:** five different links at which the real TSM raises an error, for example of items "of the ...", would switch the second price off until the next login or `/reload`. Task 1.2 raised none, but it asked for one item by its TSM name and not by a link. Tasks 6.2 and 6.3 show more. And `/dump issecretvalue(nil)` tells whether the game takes nil there. That is only interesting: nothing in `TSM.lua` depends on it.
   - **Our reading of the order is an assumption:** "our inventory panel" is the price row. The other possible reading, a TSM price for looted items in the gold tracker, is not in the change (assumption 1 there). It is in point 10.
   - **TSM answers on this client.** Task 1.2 is done: on 2026-12-27 the owner asked it in the chat for Linen Cloth, and it gave 22 copper, for `DBMarket` and for our price string. That is one item, asked by its TSM name and outside of Baggregate. Since then the two screenshots have shown its prices in our row, so TSM can read at least some links. Not seen yet: an item "of the ...", and whether our prices are those of TSM's own tooltip (tasks 6.2 and 6.3).
   - **Task 6.1 is settled in part, and its box stays open.** v0.0.13-alpha went out before anybody had read TSM's terms for its price data. On 2026-12-27 the owner was told of it, with the advice to ask TSM first, and decided: "Release it". Later on that day the page `/public-data` was read, because the owner named it, and it is the one address that the site names for automated use. What it says is in `research.md` of `name-auction-prices`: in short, the data may be used, in addons too, with a credit wherever it is shown. Point 11 brings that credit. **Open is only the owner's part:** the Terms of Service, and whether prices that Baggregate asks from the player's own TSM addon fall under the same terms. No agent opens anything else on that site.
   - Known besides: the `LICENSE.md` in TSM's own folder (v4.15.15) reserves all rights. It forbids distribution and, except for personal use, changed versions, and parts of TSM may be used elsewhere only with permission. It says nothing about calling `TSM_API`, and it names an address for questions. Decision 14 of the change says what changes for each answer. Its first three rows are answered with point 11. The last one, for terms that allow no use in other addons or only after asking, stays open with the Terms of Service. It was meant to keep the version back, which it no longer can.
   - **The rest of task 1.1 is void with `space-price-row`.** It was the look at the mockup as a picture, and it was half done. The heights and places that it should confirm are replaced now, and the mockup of the new change was looked at as a picture. The box stays unticked until `add-tsm-prices` is archived.
   - **Not taken after the look of task 1.1:** a box for the preview on the page "Price Row" that is 26 higher. The page would then end at 597 of 601. That it would have no room for a line that TSM's terms may ask for (decision 14) no longer speaks against it: with point 11 the credit stands beside the switch and needs no line. The box is still not ordered. **The numbers for it are those of the old row** and have to be worked out anew: with prices of a few hundred gold it would have shown Text Size 200% at 98% of its full size instead of 74%, and size 150% at 86% instead of 65%.
   - Still to come after the release: the owner's checks 6.2 to 6.9 in the game, with the designer's comparison in the last one. Two can change something: 6.6, whether the second price belongs on another place where the row stands left of full bags, and 6.7, the time it takes.
   - Read in TSM's program files (v4.15.15), not tried: without the desktop app its prices are simply missing, without an error. After about 100 errors in its price functions TSM would stop giving prices to everyone, so Baggregate stops asking after five (decision 6).
9. **A price row in which nothing touches,** change `space-price-row`. The owner ordered it on 2026-12-27, with two screenshots of v0.0.13-alpha: "i do see, but layout is broken, we need fix design, nothing should colide", "right now even without tsm coins collide with icons", "also it should be possible to disable tsm in options", and "same for this layout, when each bag separated". Designed and planned on that day, and its groups 1 to 3 were built on the same day. It goes out as v0.0.14-alpha on 2026-12-27, on the owner's order. In short: every part of the row has its least distance to every other one, with one price and with two, above combined and above separate bags. The plate is ours, with a thin bronze line. The switch "TradeSkillMaster (TSM)" stands directly below "Size". `tests/spacing_test.lua` measures the distances in about 280,000 cases.
   - The switch exists since v0.0.13-alpha. The owner very likely did not see it at the lower end of the page (assumption 14 there).
   - **Reviewed on 2026-12-27.** `reviewer` and `bughunter` checked the whole change and found no defects in the addon. The gaps that they found in tests and texts are closed.
   - **What would show that the coins were measured wrong,** worked out by `bughunter`: at a normal Text Size two parts touch only if coins are drawn 1.88 times as far to the right as measured, and at 200% from 1.45 times on. The last coin then reaches the thin line first. A coin counts there with the narrow empty strip behind it.
   - **The two looks that matter most in 4.2:** a sum with only one kind of coin above a separate bag at a large Text Size, and three coins in both lines at 200%.
   - **For 4.3:** the thin line can be thinner than one pixel of the screen where size x interface scale x screen height / 768 is below 1.
   - Still to come after the release: the owner's looks 4.1 to 4.4 in the game, with the designer's comparison in the last one. The main one is 4.1. Two can change something: 4.2, whether coins are drawn as far to the right at other letters as was measured, and 4.3, whether the thin line is equally thick on all sides.
10. **A list of every income, prices from TSM in the gold tracker, and room in all windows,** change `extend-gold-tracker`. The owner ordered it on 2026-12-27: "Now when we added tsm integration we want get back working on gold tracker and adding new capabilities. We want plan following: * Verbose history of tracker, so it will be possible to view each gold income with timestamp * optional integration with TSM * design polishing, ensuring nothing collides". Researched, designed, planned and built on that day, its groups 1 to 9. It goes out as v0.0.15-alpha on 2026-12-27, on the owner's order. In short: a new window "Loot of This Session" with a line for each coin and item, for the running session and for the last 20 saved ones, opened by a button in front of "Total" and by a click in the gold history. A second value "TSM" in the gold tracker, the list and the tooltip of a saved session, with a switch for each character on the page "Baggregate", which has a new order. And least distances in both trackers, both histories and the list, which `tests/window_spacing_test.lua` measures in about 18,500 cases.
   - **Reviewed on 2026-12-27.** `reviewer` and `bughunter` checked the whole change and found nothing serious, and all their small findings are fixed. `bughunter` played about 287,000 random steps, 320,000 steps through four versions of the addon, and 4,000 plays with damaged data, and no vendor amount was wrong.
   - **The vendor amounts are the same as before,** whatever happens to the lines and whatever TSM answers. `tests/earnings_test.lua` plays the same random session of 3,000 messages with damaged lists, without TSM, with it, with errors and with odd answers, and adds up by itself.
   - Still to come after the release: the owner's looks 10.1 to 10.17 in the game, with the designer's comparison in the last one. **10.15 begins before the update,** with a session that is paused in v0.0.14-alpha. Four can change something: 10.4, whether the list button is clear at 20, 10.5, whether the arrow beside "3 new" and the smaller red X touch anything, 10.12, whether the game tells that an item binds when picked up, and 10.13, whether TSM knows an item "of the ...". **10.3 is worth a second look with a full list of 1,000 lines, if one is at hand:** does the picture halt while you loot with the list open? What the client itself does for each line then is counted outside the game (decision 14) but not measured in it.

11. **"Auction" in place of "TSM", and where the prices come from,** change `name-auction-prices`. The owner ordered it on 2026-12-27, after v0.0.15-alpha went out: "can we replace TSM with Auction mentions, so it will be more clear for end users, TSM not quite clear, but with tooltip on hover explaining from where this data taken according to those rules https://tradeskillmaster.com/public-data". Researched, designed, planned and built on that day, its groups 1 to 4. It goes out as v0.0.16-alpha on 2026-12-27, on the owner's order. In short: the second price is called "Auction" in the price row, the gold tracker, the list of loot and the history, and both switches are called "Auction prices". Pointing at the word says what the price is and ends with "Pricing data from TradeSkillMaster" and "tradeskillmaster.com". The same credit stands beside both switches. Tooltips of both trackers hang beside the window where they have no room below or above it. No price, no sum and nothing that is saved has changed.
   - **Checked on 2026-12-27 by `reviewer` and `bughunter`, with one serious finding:** the game can hide the size of its tooltip from addons once that has shown something hidden, such as an enemy in a fight. Then pointing at a small tracker, its play button, the list button, "Auction" or the middle of a row without a bag would have raised an error, again at every update. Now such a tooltip stays at its first place. Found by reading the client's docs and playing outside the game, seen by nobody in it. The small findings are fixed too. `bughunter` played about 120,000 random steps in the price row, 105,600 in the windows and 12,000 in the options, each with the version before too, without a difference in amounts, saved data or questions to TSM. **Checked again on 2026-12-27:** `bughunter` looked at both fixes, the one for the hidden size and the one that shows no tooltip during a drag, and found no defect. 51,300 steps in the price row and 60,300 in the windows were the same as in v0.0.15-alpha, apart from the tooltips that are meant to differ.
   - **v0.0.13-alpha to v0.0.15-alpha are out without the credit in the game,** although the terms ask for it. This change is the remedy, for everyone who updates.
   - **That a credit on pointing is enough is our reading of the terms** (assumption 19 there). If they want it in plain sight beside the prices, its build sheet has the place in tracker and list, under "What the terms call for". The price row has no room for it.
   - Still to come after the release: the owner's looks 5.1 to 5.11 in the game, with the designer's comparison in 5.10. Five can change something: 5.1, whether 0.3 seconds are right in the price row, 5.4, whether a drag that begins on "Auction" moves the window, 5.6, whether the tooltip finds its place with large text, 5.9, whether the tooltip of the small tracker is too long for a glance, and 5.11, whether an error comes in a fight.

12. **Plainer words for the texts in the game,** change `plain-texts`. The owner ordered it on 2026-12-28: "We looking to get rid of ai looking texts." 55 texts of the addon now say in plainer words what they mean, such as "loot list", "turned off" and "Press Reset to end and save one." No amount, no setting, no layout and nothing that is saved has changed. Its groups 1 and 2 were built on that day. It goes out as v0.0.17-alpha on 2026-12-28, on the owner's order.
   - The two numbers in CLAUDE.md that were left to the owner here are right since `split-sessions-at-dungeons`, and task 2.3 is done.
   - **Found by the audit of the texts, and solved by point 13:** Reset threw away a session that had loot, because `ns.toEntry` went only by the vendor price. Confirmed on 2026-12-28 by playing the real files outside the game, and seen by nobody in it.
   - **One more look for the owner, from `bughunter`** (3.6): with the game's Text Scale on its largest step, no bag open and auction prices on, does the tooltip "Drag to move" cover the price row?
   - Still to come after the release: the owner's looks 3.1 to 3.6 in the game.

13. **Sessions whose loot no vendor buys are saved,** change `save-unpriced-sessions`. The owner ordered it on 2026-12-28, asked whether the finding of point 12 should be fixed before the release: "Fix it first". In short: Reset saves every gold session of at least one minute in which something was looted, whatever that is worth, also if the only item still waits for its price. Such a session stands in the history with 0 copper per hour and its loot list, and the gold tracker no longer says "Not saved: under 1 copper per hour." Its groups 1 and 2 were built on that day. It goes out as v0.0.17-alpha on 2026-12-28, on the owner's order.
   - Still to come after the release: the owner's looks 3.1 to 3.3 in the game.

14. **An audit of the addon before CurseForge.** The owner ordered it on 2026-12-28, to know that no rule is broken before the first upload. Result: nothing was found that breaks a rule of Blizzard or CurseForge, and no copied Blizzard code was found. The small findings were fixed on the same day: the game is asked less often for items that it has not loaded, CurseForge gets the changelog as Markdown, the credit for the item numbers of `GuardList.lua` names the dataset, both credits are in the zip with the new `CREDITS.md`, and the rules in `release.md` and in the skill `wow-addon-page` are up to date. That the game is asked less often goes out as v0.0.18-alpha on 2026-12-28, on the owner's order.
   - **Open for the owner, the Terms of Service of TradeSkillMaster:** do they cover prices that Baggregate reads through the player's own TSM? Do they forbid the use by other software, or allow only personal use? May the prices be saved? Do reward points of CurseForge count as commercial use? This belongs to task 6.1 in point 8.
   - **Open for the owner:** whether v0.0.13-alpha to v0.0.15-alpha are taken down from GitHub. They show these prices without the credit.
   - **Open for the owner, the Mod Authors Terms of CurseForge:** only the owner can accept them, and has to decide whether GitHub Releases go on beside CurseForge. What section 3.5(b) says is in the skill `wow-addon-page`.
   - **Open in the game:** type `/console taintLog 1` and `/reload`, then use the bags, the price row and the trackers in a fight. The game's log must name no action that was blocked because of Baggregate.
15. **Another dungeon begins a new session,** change `split-sessions-at-dungeons`. The owner ordered it on 2026-12-28, after a test in the game: "We just faced bug, tested entered next dungeon without resets and all coupled in to stratholme stats, we need to offer reset or reset automatically once dungeon is entered while tracker did run". The cause is confirmed by reading the code: only the Reset button ended a session. Researched, designed and planned on that day. In short: with at least one minute counted, another dungeon or raid saves the session as Reset does and starts a new one, for each tracker on its own and without a question. The same dungeon again never does, because a walk back after a death and a fresh copy look the same. A paused tracker says "Start" there and does it at the click. One line in the chat and one in the tracker say what happened.
   - **What the owner left open** was "offer or automatic". Everything else is settled by us (27 assumptions there). The main one: the first dungeon after the open world begins a new session too, although `researcher` recommended the opposite.
   - **Still missing from the tester:** version, language and the second dungeon.
   - Not known until the first look in the game: whether the game names the new dungeon at once, or an old one for a moment, and what place a ghost is told. So the place is asked again after one and three seconds.
   - **Both are built since 2026-12-28,** the tracker that runs at the door and the one that is paused, and with them the docs of the project, README.md and CHANGELOG.md. It goes out as v0.0.18-alpha on 2026-12-28, on the owner's order, who knew that nobody had tried it in the game yet. Still to come after the release: the owner's looks 5.1 to 5.4 in the game.
   - **Reviewed on 2026-12-28.** `reviewer` and `bughunter` checked the whole change and found nothing serious. In 6,700 random plays with about 10,700 gold and 9,740 XP cuts at doors and about 4,250 by click no amount was lost and none counted twice, and 4,300 of them were also played with the version before. All findings are fixed but one, which is accepted: a click on "Start" can go by an old name of a dungeon. They stand in its `design.md` under "Found by the review".

Without a place in this order:

- **A page on CurseForge that gets players interested.** The owner asked for it on 2026-12-28. The agent `marketer` and the skill `wow-addon-page` exist since that day. As preparation README.md, CHANGELOG.md and the texts in the game (point 12) were revised on that day too. Still to do: the plan with the shot list (`marketer`), the text (`writer`), the screenshots, the project and the token (owner), and the first full release, whose time the owner decides. What the project, the token and that release need is in `release.md` of the skill `wow-addon-development`.
- **Publishing on Wago.** Never decided. What it needs is in the same file.

## Ideas, planned roughly

Nine ideas that the owner picked on 2026-12-27 from a list of 18, each worked out in its change as a `proposal.md` and a `research.md`. None of them is designed, planned in full or ordered to be built, and each proposal ends with what is still to be decided.

1. `sum-loot-per-item`: one line per item in the list of loot. Depends on nothing and needs nothing new from the game.
2. `show-cheapest-items`: the sign "Make room" for the three cheapest stacks. Takes the last free place for a sign on the page "Price Row".
3. `explain-materials`: a line in the tooltip that says which profession uses a material. Takes the last free row on the page "Baggregate".
4. `mark-unwearable-gear`: a mark for "not for your class". Shares the place in the tooltip with number 3, and needs no setting.
5. `show-repair-costs`: repairs beside Total. Brings the file for the vendor, and needs no setting.
6. `signal-valuable-loot`: the tracker lights up for a good find. Uses the moment of the price that number 1 brings, and **waits for a new order of the options pages,** because it needs two rows and they are full by then.
7. `remind-of-sold-items`: "still under Buyback". Needs the file from number 5 and one more row of the options pages.
8. `count-dungeon-runs`: runs one by one, and as a second step the entries of the last hour. Waits for the look in a dungeon below.
9. `count-kills-since-drop`: bodies looted since the last drop. Waits for the same look, and is the largest to check.

Three looks in the game settle most of what is open. The lines for the chat are in `research.md` of each change:

- **One visit to a smith,** with a green item, some trash and Blinding Powder: how long sales stay under Buyback, whether the button for all junk fills it, what a repair tells, and whether a price that no vendor pays is in our sum. That is for 2, 5 and 7.
- **One evening in a dungeon with a group,** in which somebody else resets: whether the others are told, how the five entries are counted, whether the place is old after a loading screen, and what a body tells there. That is for 8 and 9, and the place matters for both histories and for `split-sessions-at-dungeons`, which asks it again after one and three seconds.
- **Two lines right after a login,** with an item "of the ..." in the first slot: the names of the professions, and how the game writes such an item. That is for 1 and 3.

## Known small bugs, accepted

Read in the code on 2026-12-25. What concerns the price row was read on 2026-12-26. "Noted" marks what was not checked again. "Since" is the first version with it.

**Places of the windows**

- **After a visit to v0.0.4-alpha** a small tracker can drop to the lower edge of the screen. It takes a tracker that had moved up there when it was made large, and was then dragged in the older version. That version does not know the saved `top`. Since v0.0.5-alpha.
- **A large tracker opens too high once,** if it had moved up at the lower edge, and Text Size got smaller while it was closed, with a login or `/reload` before it opens again. The next opening is right. Noted: by up to 128. Since v0.0.5-alpha.
- **At the right edge, after 200% text and back,** a window stays further to the left. Only the upper edge is remembered (decision 5 of `minimize-trackers`). Noted: that the client reports the edge it has pushed the window to. Since v0.0.1-alpha.
- **Login with the interface hidden:** a window that was never dragged is placed before it is measured, so it can stand at a wrong height or over another one until it is opened again. Since v0.0.3-alpha.
- **A window that was never dragged can lie over another one although there is a free place,** because the search only goes sideways. Rare. Since v0.0.3-alpha.

**Opening and closing**

- **Some windows of the game close the price row but not the bags,** such as the death recap: they close everything that Escape closes, except the bags (`UIParentPanelManager.lua:287-292, 1168`). The coin opens the row again. Found by reading. Since v0.0.1-alpha, until v0.0.10-alpha with the bag panel.

**The price row**

- **In the preview on the page "Price Row" the sign "Leftover" follows only at the next drawing of the page.** When a quest is handed in or the game has told enough for a check, the row above the bags follows by itself. The preview waits until something in the bags changes, a setting is clicked, or the page is opened again. Since v0.0.11-alpha.
- **A click on "Options" in the menu of the gear makes two sounds,** both the game's own: that of the entry and that of the options that open. Since v0.0.11-alpha.
- **With a controller, the gray switch "Auction prices" can still be reached.** On the game's own pages a gray setting is taken out of the navigation with the controller, on our page it is not. A press on it does nothing. Found by reading. Since v0.0.13-alpha.
- **On a 4:3 screen the row can lie on a bag** when separate bags stand in five columns. The game lets the leftmost bag hang off the screen, and the client then pushes the row above it onto the next one. In 16 of about 2.35 million layouts that `bughunter` played on 2026-12-27, and in 13 of them also before `space-price-row`. Very likely since v0.0.11-alpha, the first version with the row.

**Prices from TSM and the list of loot**

- **If another window covers the list of loot and the mouse is there,** new loot waits as if the player was reading. It then comes in with the next loot or a click on "3 new", and not when the mouse moves away. The client's question for the mouse, `IsMouseOver()`, goes by the position only (inferred). Since v0.0.15-alpha.

**Tooltips and the line in the chat**

- **`/reload` within three seconds after login** drops the line about a paused session. The next one comes at the next login. Since v0.0.5-alpha. The same goes for the line about a session that was saved at a dungeon, if `/reload` comes within three seconds of the door.
- **In the upper right corner of the screen** the hint of the X covers a small tracker while the mouse is on the X. Noted. Since v0.0.5-alpha.
- **The tooltips of Reset, and of the rows and the red X of both histories, can come while a window is being dragged** against the edge of the screen, where the mouse goes on without the window. That of Reset can also stay during a drag, if the mouse slips from the window onto the button before the drag begins. A drag holds back and hides only the tooltips made with `ns.addTooltip`. That of Reset since v0.0.4-alpha. All of them are older than `name-auction-prices`: seen outside the game in v0.0.15-alpha too.
- **If the client never told the end of a drag while the window stays open,** no tooltip of `ns.addTooltip` would come until the next drag, until that window closes, or until `/reload`. No source says that this happens. Since v0.0.16-alpha.
- **The tooltip of the price row can replace the tooltip of another addon,** if the row redraws while the mouse is on one of its signs. After v0.0.11-alpha only while no bag window of the game is open, because otherwise a sign has no tooltip any more. Since v0.0.1-alpha, until v0.0.10-alpha with the bag panel.

**Numbers**

- **The entry at the minimap and an open tracker can differ,** because the window works out its number only every 10 seconds while no amount changes. By up to 14% in the second minute of a session, by less than 8% after two minutes. Since v0.0.5-alpha.
- **XP within half a second of a click:** a kill right before Pause may not count, one right before Start or Resume may count. Since v0.0.3-alpha.
- **Total would lack a whole level** if a new level brought only the new XP first, and more of it than before (`ns.readXP` in `Earnings.lua`). The next gain would bring it in, but a Pause or Reset in between would lose it, so Reset would save too little. Read in the code on 2026-12-26. In the recordings XP and maximum arrive together, so it was never seen in the game. Since v0.0.3-alpha.

- **The price row and the gold tracker can count an item differently,** if the bags mark it as having no vendor price and the game lists one all the same. The row counts it as 0 (`hasNoValue` in the scan of `Bags.lua`). The tracker counts the listed price, because a looted item is only a link, without that mark: in the session, in the gold per hour, in the loot list and in the history. Follows from the code, read on 2026-12-28. Whether there is such an item is not known, not for Blinding Powder either (`research.md` of `show-cheapest-items`). The check at a vendor in `release.md` of the skill `wow-addon-development` would show it. Since v0.0.1-alpha.

Rarer ones stand under "Risks / Trade-offs" in `design.md` of `track-xp`, `highlight-bag-items`, `add-bag-button`, `add-highlight-row`, `add-tsm-prices`, `space-price-row`, `extend-gold-tracker` and `name-auction-prices`. What the first three say of the place of the bag panel is void.

## Open with testers

Two reports of 2026-12-23 are explained but not reproduced: that a session was missing from the history, and that the gold tracker counted loot of another group member. See `lessons.md` of the skill `wow-addon-development`. Still missing: the version, the language of the game, the steps, a screenshot of the line in the chat, and whether the session was missing at once or only after the next login.

## Open in the game

| Change | Unticked tasks |
|---|---|
| `show-bag-value` | 13 |
| `highlight-bag-items` | 7 |
| `track-earnings` | 11 |
| `keep-session-history` | 14 |
| `track-xp` | 8 |
| `move-bag-panel` | 10 |
| `minimize-trackers` | 9 |
| `add-options-page` | 11 |
| `add-bag-button` | 7 |
| `keep-xp-history` | 8 |
| `mark-dungeons` | 7 |
| `mark-item-types` | 12 |
| `mark-boe-gear` | 8 |
| `add-highlight-row` | 12 |
| `add-tsm-prices` | 10 |
| `space-price-row` | 4 |
| `extend-gold-tracker` | 17 |
| `name-auction-prices` | 11 |
| `plain-texts` | 6 |
| `save-unpriced-sessions` | 3 |
| `split-sessions-at-dungeons` | 4 |
| **Together** | **192** |

Counted anew in every `tasks.md` on 2026-12-28, with `grep -c "^- \[ \]"`. **Five of them are no checks in the game:** 1.1 of `add-options-page`, which waits for `xmllint`, 1.1 of `add-tsm-prices`, a look at the mockup by `designer`, whose rest is void with `space-price-row`, 6.1 there, the rest of the terms that the owner has to read, 7.2 of `show-bag-value`, which only writes down what 7.1 has shown, and 4.7 of `add-bag-button`, the designer's comparison of the screenshots from 4.1. No agent can tick the others. The owner said on 2026-12-24 that they do try the addon in the game. So an unticked box does not mean that the part does not work, only that nobody has reported the result.

The highlight in the bags very likely lay behind the bag window in every version up to v0.0.6-alpha. The fix goes out with v0.0.7-alpha on 2026-12-25, on the owner's order. **Seen in part:** in a screenshot of the owner from 2026-12-26 with combined bags, glow and darkening lie over the slots. Not seen yet are separate bags, another window that lies on the bags, and the open bank. So check 4.4 of `add-bag-button` stays unticked.

No check in the game covers two situations yet: kills with experience messages switched off in the chat settings, and a kill right before a loading screen.

## Defaults the owner has not confirmed

The addon is built on them, and each is easy to change. If a later change touches one, ask then. They stand in the proposals, and only there in full: since its rewrite of 2026-12-28 README.md holds only what a player needs. Its old text is in commit 76678fc.

- `minimize-trackers`, "Not asked yet": 9. The main ones (1, 2, 4, 6, 7 and 8) were told to the owner after the release of v0.0.5-alpha, with the offer to change them. No answer is recorded.
- `move-bag-panel`, "Assumptions to confirm": 7. With `add-highlight-row` all but number 3 are void, because the bag panel is gone. Number 3 holds for the price row: closed in the middle of a drag, it keeps the place that it has reached.
- `track-xp`, "Assumptions to confirm": 5
- `keep-session-history`, "Assumptions to confirm": 7
- `track-earnings`, "Assumptions to confirm": 2, numbers 14 and 15
- `add-options-page`, "What the player loses or is not told": 1. "XP that waits for the name of its source when you switch the XP tracker off counts as Other, as it does with Pause. An item looted before you switch the gold tracker off still counts when its price arrives." It was put to the owner on 2026-12-25. No answer is recorded.
- `add-bag-button`, "Assumptions to confirm": 15, numbers 1 to 15, and with them the design in `mockup.html` and `build-sheet.md`. Settled without asking, because the owner said on 2026-12-25 "stop asking and just do". Numbers 1 to 9 are what the player loses or is not told. The main ones: everyone has the coin, and no option hides it (1). A click counts only until the last bag closes, and nothing in the game says so (2).
- `keep-xp-history`, "Assumptions to confirm": 22, and with them the design in `mockup.html` and `build-sheet.md`. Settled without asking, for the same reason. Numbers 1 to 17 are what the player loses or is not told. The main ones: rested XP is not kept, although it makes a session faster, and nothing in the history says so (2). The best number only counts sessions of at least 10 minutes near the present level (3), so it can get smaller at a new level (4).
- `mark-dungeons`, "Assumptions to confirm": 21. Settled without asking, for the same reason. Numbers 1 to 17 are what the player loses or is not told. **Number 1 replaces a decision of the owner from 2026-12-23:** a session is named after the place where most of its time was spent, no longer after the place where Start was pressed. That was point 7 under "Confirmed by the owner on 2026-12-23" in the proposal of `keep-session-history`. It also replaces the zone in number 8 of `keep-xp-history`, and the day in there stays.
- `mark-item-types`, "Assumptions to confirm": 35, and with them the design in `mockup.html` and `build-sheet.md`. Settled without asking, for the same reason. Numbers 1 to 21 are what the player loses or is not told. The main ones: the check is no promise, only one of its three texts says so, and the cases in which it can be wrong are known and accepted (1, 7 and 10). The switch takes the row on the options page that was kept for TSM (2). 864 items never get the check, and nothing says why (5). While a failed quest without goals is in the log, no item has one, and nothing says that either (6). All players have the signs after the update (13).
- `mark-boe-gear`, "Assumptions to confirm": 20, and with them the design in `mockup.html` and `build-sheet.md`. Settled without asking, for the same reason. Numbers 1 to 13 are what the player loses or is not told. The main ones: a lock does not mean that a vendor refuses the piece, and nothing in the game says so (1). Boss loot that the group can still get very likely has the lock too, and no mark says that it can still be traded (2). Only weapons and armor have marks (4). All players have them after the update and cannot switch them off alone (8). If a "BoE" piece is enchanted in the bags, the word may stay until something else changes there (13).
- `add-highlight-row`, "Assumptions to confirm": 39, and with them the design in `mockup.html` and `build-sheet.md`. Settled without asking, for the same reason. The owner has seen the refined mockup and a summary of it and has not objected, which is no yes to each point. Numbers 1 to 27 are what the player loses or is not told. The main ones: Filter is gone, and what was switched off in it counts again, without a word in the game (2). All players get the row, and there is no way back to the panel (3). The highlight ends when the mouse leaves the sign (4). Items without a price light up too, and nothing says which (5). The trackers take two clicks, and nothing on the row says that they are behind the gear (7). The row covers what is above the bags (9). Seven of the 19 signs are not in the row at first, and only the page "Price Row" and README tell of them (15).
- `add-tsm-prices`, "Assumptions to confirm": 30, and with them the design in `mockup.html` and `build-sheet.md`. Out as v0.0.13-alpha since 2026-12-27. Settled without asking, for the same reason. Number 1 is how we read the order, and numbers 2 to 22 are what the player loses or is not told. The main ones: the TSM line can be lower than the vendor line, because what is soulbound, gray or without a TSM price adds nothing (2). The price is what sellers ask, not what buyers have paid (5), and the cut of the auction house is not taken off (6). Everyone with TSM gets the second line after the update (11). The row is 18 higher and stands left of the bags more often, for example with 121 to 130 slots (13). With `space-price-row` number 13 holds only in part: above combined bags at 100% the 12 signs of the start take the same height with one price, and with 121 to 130 slots the row stands left of the bags with one price too.
- `space-price-row`, "Assumptions to confirm": 18, and with them the design in `mockup.html` and `build-sheet.md`. It goes out as v0.0.14-alpha on 2026-12-27. Settled without asking, for the same reason. Numbers 1 to 13 are what the player loses or is not told. CHANGELOG.md of commit 163ecdb tells of numbers 1 to 8. The main ones: the row is higher and stands 4 further up, so it covers more of the world, the minimap or other windows (1). With 121 to 130 slots in combined bags it stands left of them with one price too (2). Above a separate bag the letters are smaller where the width is short, and a larger Text Size hardly changes them (6). The plate is made of plain textures of ours and no longer of the game's art, so it is flat and without its soft shadow (9).
- `extend-gold-tracker`, "Assumptions to confirm": 30, and with them the design in `mockup.html` and `build-sheet.md`. It goes out as v0.0.15-alpha on 2026-12-27. Settled without asking, for the same reason. Numbers 1 to 20 are what the player loses or is not told. CHANGELOG.md of commit 163ecdb tells of numbers 1 to 18. The main ones: only the last 1,000 lines of a session and the lists of the last 20 sessions of all characters together are kept, and the window says so only afterwards (1). A Reset that saves nothing also loses the list (2). What is looted while TSM is off keeps its vendor price in the TSM sum for good (4). When a 21st list is saved, the lowest of the others in the history goes, and deleting a session brings none back (9). Loot that an older version has counted in between has no line and no TSM price (10).
- `name-auction-prices`, "Assumptions to confirm": 24, and with them the design in `mockup.html` and `build-sheet.md`. It goes out as v0.0.16-alpha on 2026-12-27. Settled without asking, for the same reason. Numbers 1 to 17 are what the player loses or is not told. CHANGELOG.md of commit 163ecdb tells of numbers 1 to 15 and of 17. The main ones: nothing in the game says that "Auction" is what was called "TSM" (1). At rest nothing shows that one can point at it, and apart from the two switches the credit is there only then (2). In the tracker "Auction" could be taken for income from auctions, until one points at it (4). The terms are followed by our reading, also that a credit on pointing is enough, and three versions went out without it (19).
- `plain-texts`, "Assumptions to confirm": 12. It has no mockup and no build sheet. It goes out as v0.0.17-alpha on 2026-12-28. Settled without asking, for the same reason. Numbers 1 to 8 are what a player no longer reads in the game. The main ones: the options no longer say that each auction price is kept from when the item was looted (2). Nothing says any more that this price is "not a promise", the tooltips name the cut of the auction house instead (5). The question of Reset Position no longer says that the places you chose are lost (6).
- `save-unpriced-sessions`, "Assumptions to confirm": 12. No mockup and no build sheet, because nothing new is drawn. It goes out as v0.0.17-alpha on 2026-12-28. Settled without asking, for the same reason. Numbers 1 to 7 are what the player loses or is not told. The main ones: sessions that are gone stay gone (1). A session with 0 copper per hour takes a row and one of the 20 places for loot lists, so an older one can lose its list sooner (2). Loot that no vendor buys is still lost at Reset if an older version has counted it or the saved list was damaged, and the session has nothing else (5).
- `split-sessions-at-dungeons`, "Assumptions to confirm": 27, and with them the design in `mockup.html` and `build-sheet.md`. It goes out as v0.0.18-alpha on 2026-12-28. Settled without asking, for the same reason. Numbers 1 to 20 are what the player loses or is not told. The main ones: there is no common sum any more for an evening through several dungeons, no switch and no way back (1). The first dungeon after the open world begins a new session too (2). A second run of the same dungeon stays in the same session (4). Every dungeon takes one of the 20 places for loot lists (5). A session with nothing counted is dropped, and only the tracker says so, for five minutes (6).

## Archiving

Nothing is archived yet, and `openspec/specs` is empty. It waits for the owner's checks. The order is in the proposal of `mark-item-types`, under "Order of archiving": the one from the proposal of `mark-dungeons`, with that change as the eleventh, and after it `mark-item-types` as the twelfth. `mark-boe-gear` comes after that, as the thirteenth, `add-highlight-row` as the fourteenth, `add-tsm-prices` as the fifteenth, `space-price-row` as the sixteenth, `extend-gold-tracker` as the seventeenth, `name-auction-prices` as the eighteenth, `plain-texts` as the nineteenth, `save-unpriced-sessions` as the twentieth, and `split-sessions-at-dungeons` as the twenty-first and last, as their own proposals say. By the last of them all twenty-one were archived in this order in a throwaway copy on 2026-12-28, and the result was valid in strict mode. If the owner's checks of the older ones are done first, those can be archived without the later ones.

Before that, two older checks have to be read with the new rule, if they are done with a version that holds `mark-dungeons`: 7.2 of `keep-session-history` and 5.2 of `keep-xp-history` say that the entry shows the first zone. It shows the place with the most time. The same goes for 5.2 and 5.10 of `add-options-page` with a version that holds `mark-item-types`: the page has one row more, everything below it stands 35 lower, and the first heading is "Bags and Bag Panel". And it goes for three checks of `mark-item-types` with a version that holds `mark-boe-gear`: in 8.2 and 8.12 weapons and armor also have their marks, and in 8.7 the list has two lines more, the helmet in the preview has "BoE", and the last slot shows a sword with a lock instead of the watch with the pouch.

**With a version that holds `add-highlight-row`** more of the older checks change, because the bag panel is gone. The list is from its proposal. "Void" ones are ticked off as void when their change is archived. With v0.0.10-alpha each of them can still be done as it is written.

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

**With a version that holds `add-tsm-prices`** no older check becomes void. With TSM and its prices there, these are read with the new rule: 9.1, 9.5, 9.7, 9.8, 9.10 and 9.12 of `add-highlight-row`, 8.6 of `mark-item-types` and 3.7 of `mark-boe-gear`. Its proposal says how. With the switch "TradeSkillMaster (TSM)" off, each can be done as it is written.

**With a version that holds `space-price-row`** these change, also with that switch off. The list is from its proposal.

| Change | Void | Read with the new rule |
|---|---|---|
| `add-highlight-row` | in 9.2 the fallback for the plate, and the click on its outermost bit, 10 beyond the row | 9.2: the plate is ours and reaches 2 beyond the part that takes clicks. 9.5: 12 are free between sum and signs. 9.7: with 128 slots the row stands left of the bags also at an interface scale of 100%. 9.10: the switch for TSM is between "Size" and the signs. 9.12: compared with the mockup and the sheet of `space-price-row` |
| `add-tsm-prices` | 1.1, the rest of the look at its mockup | 6.4: without TSM the row has one price. Above combined bags it is as high as with two. 6.5: with 12 signs the height stays the same at the click. 6.6: with 128 slots the row stands left of the bags with one price too, so the question about another place is now one about the whole row. 6.9: compared with the mockup and the sheet of `space-price-row` |

**With a version that holds `extend-gold-tracker`** these change. The list is from its proposal.

| Change | Void | Read with the new rule |
|---|---|---|
| `track-earnings` | | 9.1, 9.9, 9.11: the tracker has the list button in front of "Total", with TSM two lines more. Compared with the mockup and the sheet of `extend-gold-tracker` |
| `keep-session-history` | | 7.3, 7.5: a click on a row opens its loot, and the question names the list if there is one. 7.8, 9.4: the two sentences stand 9 further right. 7.9, 9.5: compared with the new mockup. With TSM on the tracker is higher |
| `track-xp`, `keep-xp-history` | | 7.2, 7.6 and 5.5, 5.6, 5.8: the X is smaller, and Reset Position also places the list of loot |
| `minimize-trackers` | | 7.2, 7.5, 7.7, 7.9: with TSM the small gold tracker has the line "TSM" and is 16 higher, and its tooltip has "TSM" below Total |
| `add-options-page` | in 5.2 and 5.10 the heading "All Windows" | 5.2, 5.10: Text Size stands first, and there is a third switch below "Gold tracker". 5.5: the list of loot goes back to its place too. 5.7: it closes with the tracker. 5.8: Defaults also switches TSM in the gold tracker on |
| `mark-dungeons` | | 5.2, 5.6: every row of the gold history has a tooltip, which ends with a green line |
| `mark-item-types`, `mark-boe-gear` | | 8.7, 8.12 and 3.6, 3.8: "Item signs" stands 132 lower on the page |
| `add-highlight-row` | | 9.10, 9.11: the row "Price row" is no longer the first on the page, and Reset Position is above it |
| `add-tsm-prices` | | 6.3 decides for the gold tracker too. 6.4: the same notes stand on the page "Baggregate". 6.8: with the gold tracker and the list open as well |

It also replaces these decisions of older changes:

| Change | Decided there | Now |
|---|---|---|
| `track-earnings` | Only vendor prices count until another price source comes. There is room for 88,888 gold, and no amount changes the size of the window | The second value is there. Above 88,888 gold, and from 100 hours on, the window may get wider |
| `keep-session-history` | Rows of the history take no clicks. The tooltip of a row hangs on its right. The red X is 14 by 14 | Rows of the gold history take a click and still drag the window. Their tooltip hangs on the left while the list of loot is in its way. The X is 12 by 12 in both histories, with the same 24 by 24 to click |
| `minimize-trackers` | The small form has three things: title, number, time | With TSM a fourth line, 16 higher |
| `add-options-page` | The order Bag Panel, Trackers, All Windows | Text Size, its preview and Window positions first and without a heading, then Bags, then Trackers |
| `mark-dungeons` | A complete gold session in one open zone has no tooltip | Every row of the gold history has one |
| `add-tsm-prices` | The gold tracker, both histories and the tooltips of items stay as they are, and number 1 of its assumptions | Tracker, gold history and list have the second value. The price row stays as it is |
| `space-price-row` | Coins in trackers and histories are not counted where they are drawn | They are |

**With a version that holds `name-auction-prices`** no older check becomes void. Everywhere "TSM" as a word on the screen is "Auction", and both switches are "Auction prices". These change besides. The list is from its proposal.

| Change | Read with the new rule |
|---|---|
| `minimize-trackers` | 7.5, 7.9: with auction prices the tooltip of the small gold tracker has the credit at its end and is about twice as high. A tooltip can hang beside the window |
| `add-highlight-row` | 9.5: with two prices, resting on "Auction" shows a tooltip, crossing it does not. 9.11: the hint hangs 6 above the row and says more with two prices |
| `add-tsm-prices` | 6.1: half of it is answered, see point 8 above. 6.2, 6.6: the word. 6.4: note 1 has its new text, and while the switch can be used, the credit stands there. 6.9: compared with the mockup of `name-auction-prices` too |
| `space-price-row` | 4.4: both names |
| `extend-gold-tracker` | 10.7, 10.9: the new note, and "No auction price: counted at its vendor price." 10.16: the switch below "Gold tracker" is "Auction prices". 10.17: compared with the mockup of `name-auction-prices` too |

It also replaces these decisions of older changes:

| Change | Decided there | Now |
|---|---|---|
| `add-tsm-prices` | Decision 14: a credit where the prices are shown is one line below the switch, "Prices: TradeSkillMaster, tradeskillmaster.com". One in the row itself would need a new design | The exact words of the terms, on pointing at "Auction" in every place and beside both switches. The first three rows of that table are answered with this. The last one, that they allow no use in other addons, stays open with the Terms of Service |
| `add-tsm-prices` | The words "TSM" and "TradeSkillMaster (TSM)", the note "TradeSkillMaster is not installed.", and number 30 of its assumptions: nobody has read the terms | "Auction", "Auction prices", "Needs the addon TradeSkillMaster, which is not installed." One page of the terms was read on 2026-12-27 |
| `space-price-row` | "What meets", last row: a credit takes the free line from 571 to 601 of the page "Price Row" | It stands beside the switch and needs no line |
| `extend-gold-tracker` | "TSM", "TSM per Hour", "TSM was off for some of the loot.", "No TSM price: counted at its vendor price.", and 401 as the width of the gold tracker at 200% | The words of the build sheet, and 422 with the second value |
| `minimize-trackers` | The tooltip of the small form hangs below or above the window | Beside it where it has no room there |
| `add-highlight-row` | Beside the bags the middle of the row takes no mouse. The hint "Drag to move" hangs directly on the middle | The line "Auction" takes the pointing, but no clicks. The hint hangs 6 above the row, or below it |
| `add-options-page` | A note stands beside a box only for what the player would not see otherwise | The credit stands there all the time while the switch can be used |

**With a version that holds `plain-texts`** no older check becomes void. These are read with the new text, and the numbers of the texts are those of its `texts.md`. The list is from its proposal, except for 7.1 of `minimize-trackers` and text 24.

| Change | Read with the new text |
|---|---|
| `highlight-bag-items`, `add-highlight-row` | 4.6, 9.11: the tooltip without an open bag is text 50 |
| `minimize-trackers` | 7.1: the line in the chat names the command and no longer the gear, texts 9 to 11 |
| `keep-session-history` | 9.2: the note about the share is text 13 |
| `add-tsm-prices` | 6.4: notes 2 and 3 are texts 30 and 31 |
| `extend-gold-tracker` | 10.9: the line at an item is text 22. 10.15: the note about loot from before the update is text 27, and the sentence for an older session is text 24 |

It also replaces these decisions of older changes. Where a build sheet or a design of an older change quotes one of the 55 texts, `texts.md` holds.

| Change | Decided there | Now |
|---|---|---|
| `add-highlight-row` | Number 34 of its assumptions: the X of a tracker and the line in the chat name the gear on the price row | The line in the chat names the command. The X still names the gear |
| `name-auction-prices` | Number 6 of its assumptions: only the switches say that the cut of the auction house is not taken off | Every place that explains "Auction" says it |

**With a version that holds `save-unpriced-sessions`** no older check becomes void. 9.1 of `keep-session-history` speaks of a fourth text that needs hours with almost no loot: the gold tracker no longer has it. The change replaces these decisions of older ones. The list is from its proposal.

| Change | Decided there | Now |
|---|---|---|
| `keep-session-history` | The third reason, "Not saved: under 1 copper per hour.", which the owner approved on 2026-12-23, and number 7 of its assumptions about it | The gold tracker has two reasons. Such a session is saved |
| `keep-session-history` | Number 5 of its assumptions: a session whose only item still waits for its price is not saved | It is saved, as "Incomplete" |
| `keep-session-history` | `design.md`: the best rate is never 0, so the bars can be divided by it | It can be 0 |
| `extend-gold-tracker` | What Reset saves never depends on the list | It does in one case, see the spec `loot-list` |

**With a version that holds `split-sessions-at-dungeons`** no older check becomes void. Two of `mark-dungeons` have to be read with the new rule. 5.2: press Start less than a minute before going in, or inside. 5.3: the longer time outside has to come after the dungeon. The decisions that it replaces are in its proposal.

**By hand after archiving:** the purpose at the top of four specs still describes the bag panel, and a change cannot alter it: `bag-value`, `bag-highlight`, `bag-button`, and `options-page`, which speaks of one page.

## Names of characters

In both histories two characters with the same first name look alike. Realms are not the reason, so assumption 3 of `keep-session-history` names the wrong one: a character has a main and a secondary name, and only both together are unique. Both trackers save the first value of `UnitName("player")`. Whether that is the main name alone or both names is open until check 5.3 of `keep-xp-history`. The sources are in the `design.md` of that change, under "Names of characters". Nothing is solved yet.

## Small things in the documents

- The build sheet of `track-xp` cites line 48 of `StatusTrackingBarTemplate.xml` for the atlas of the divider. It is line 52.
- Heights, places, plate and light in two older build sheets no longer hold since `space-price-row`: in `add-highlight-row` under "Parts", "The rule" and "Place and size", and in `add-tsm-prices` under "The middle with two prices", "Height" and "Page 'Price Row'". What the sheet of `space-price-row` does not name goes on to hold there: signs, words, fonts, heights of letters, pointing, menu and texts.

## Context

`show-bag-value` is built and gives us the bag panel, the `/baggregate` command, and the handling of items that are still loading. Source names (UI, Docs, Dump) are the same as in that change's design.md. Client build 1.60.1 (71542). **Nothing here was run in game.** What others recorded there is marked in decision 1.

The client is at build 71619 by now. Its UI source differs only in `version.txt` and `Blizzard_SettingsDefinitions_Shared/Network.lua`, so every line cited here still holds. The texts and atlases in Dump are older, from build 71139. Those used here are the same in the lists for 71619 at wago.tools, in all ten languages.

"GS" below is Dump `GlobalStrings/enUS.lua`. The same line numbers hold in the other languages. "Sheet" is [build-sheet.md](build-sheet.md).

What the code offered before this change, and what this change does with it:

| In the code | Before | Here |
|---|---|---|
| Price lookup | Inside the bag scan, not callable from outside. The scan takes price **and** quality from it (`Bags.lua:26`) | Becomes `ns.getVendorPrice`, see decision 8 |
| Items still loading | `missing` and `arrived` belong to one scan, and are followed only while the bag panel is open (`Bags.lua:11, 84-95`) | Not shared. The tracker keeps its own waiting list, see decision 9 |
| `/baggregate` | Ignores what is typed after it (`UI.lua:665`) | Gets the word `tracker` |
| Parts both windows draw alike | Local to `UI.lua`. The columns and one row per quality are wired to the bag panel | The table in decision 8 |
| Least part of the bar, 3% | Inside `ns.summarize` (`Summary.lua:50-57`) | Becomes `ns.getShares`, see decision 8 |
| Redraw on Text Size and colorblind mode | Registered with `ns` as owner (`UI.lua:590-592`) | The tracker needs an owner of its own, see decision 11 |

## Goals / Non-Goals

**Goals:**
- An honest number: rather say "incomplete" than show a low or a wrong one.
- The maths and the reading of messages run outside the game, so they can be tested.

**Non-Goals:**
- Any price source other than the vendor price. Nothing is prepared for one.
- An automatic pause while away. `UnitIsAFK` is hidden from addons in instances (Docs `UnitDocumentation.lua:1778-1780`).
- A history. Reset throws the session away until `keep-session-history` is built.
- A window library. Only what both windows draw alike today is shared.

## What the window shows

**Everything visible is settled in [mockup.html](mockup.html) and the [build sheet](build-sheet.md), layout "Ledger" with Total.** The owner approved both on 2026-12-22. Where the two differ, the sheet wins. The table says when each state applies; how it looks is in the sheet under "States".

| State | When | Shown |
|---|---|---|
| No session | Before Start, after Reset | "--" for gold per hour, time, coins, items and Total. Start, and a Reset that cannot be pressed. After Reset also what became of the session: decision 11 of `keep-session-history` |
| First minute | Fewer than 60 counted seconds, running or paused | "--" for gold per hour, everything else counts. "Shown after one minute." |
| Running | | Gold per hour, time, coins, items, Total. Pause and Reset |
| Paused | | The same values and the word "Paused". Resume and Reset |
| Item information loading | A price was still missing at the last tick, button press or opening | Gold per hour, items and Total dimmed, the client's loading text under Items |
| Loot not counted | A message was hidden or unreadable, until Reset | "Some loot could not be counted." Takes the place of the first-minute note |
| Group share | A share of group coins was counted, until Reset | "Coins: your share, whoever loots." The two notes above take its place (decision 14) |
| Only coins counted | The language of decision 4 | "--" for items, "Not counted in this language" under Items, Total = coins |

Under Items stands `SELL_PRICE` unless one of the last texts takes its place.

The client's words: `START`, `RESET`, `ITEMS`, `TOTAL`, `SELL_PRICE`, `RETRIEVING_ITEM_INFO` and `QUEUED_STATUS_SUSPENDED` for "Paused" (GS:22262, 18682, 12661, 23211, 19083, 18751, 17929). Ours, in English: "Gold per Hour" (the title), "Tracker", "Coins", "Pause", "Resume", "Shown after one minute.", "Some loot could not be counted.", "Coins: your share, whoever loots." and "Not counted in this language". The client's `INCOMPLETE` is not used: in Russian and Korean it reads as "not completed", as for a task.

## Decisions

**1. Loot is read from the messages the game prints in the chat, and their text alone decides.**
`CHAT_MSG_LOOT` and `CHAT_MSG_MONEY` (Docs `ChatInfoDocumentation.lua:1816, 1843`). It is the only source found that names the reason an item or a coin arrived. "Recorded" means that others wrote the line down in this client:
- W: [wowlua](https://github.com/DomenikIrrgang/wowlua), `crates/wowlua-engine/tests/client/scenarios/`, build 70425, `mail2.lua` build 70450
- O: [OmnyForever](https://github.com/Omnyseus/OmnyForever), `.scratch/golddigger/issues/01-module-and-session.md:59`, 2026-12-09
- F: [ForeverAPI](https://github.com/zmarotrix/ForeverAPI), `docs/systems/`, which counted events
- I: [wow-forever-intrepid](https://github.com/nkarkosh84-sketch/wow-forever-intrepid), `docs/design/loot-addon.md`
- R: [RPGLootFeed issue 627](https://github.com/McTalian-WoW-Addons/RPGLootFeed/issues/627), build 70170

| What happened | Text (GS) | Counted | Known from |
|---|---|---|---|
| Item looted from a mob, ore mined | `LOOT_ITEM_SELF`, `LOOT_ITEM_SELF_MULTIPLE` (13878, 13879) | yes | Recorded: "You receive loot: [item]", for two "[item]x2", without a full stop (W `combat.lua:984`, `profession.lua:100, 331`) |
| Herb, fish | the same | yes | Recorded: "[item]x2" for an herb (R), one line per loot slot for fish ([one-key-fishing](https://github.com/jPee2k/wow-addon__one-key-fishing), `docs/research/luremaster-research.md:251, 286`) |
| Skin, chest, pickpocketing, won by a roll | the same | yes | [Unverified] |
| Taken out of an opened container, disenchanted | the same | yes, see below | [Unverified] The author of O says so |
| The roll itself is won | `LOOT_ROLL_YOU_WON` and its variants (13941-13946) | no, or the item would count twice | Its text |
| Bought, quest item, item from mail or a trade | `LOOT_ITEM_PUSHED_SELF` (13874) | no | Recorded: "You receive item: [item]" (W `vendor.lua:618`, `quest.lua:8783`, `mail.lua:495`; trade: I `:66`) |
| Crafted | `LOOT_ITEM_CREATED_SELF` (13869) | no | Recorded: "You create: [item]." (W `profession.lua:564`) |
| Coins looted alone | `YOU_LOOT_MONEY` (25924), `ERR_AUTOLOOT_MONEY_S` (7853) | yes | Recorded as `CHAT_MSG_MONEY`: "You loot 3 Silver, 8 Copper" (O) |
| Share of group coins | `LOOT_MONEY_SPLIT` (13894) | yes | Recorded in a dungeon: "Your share of the loot is 42 Copper." ([ryna_agent](https://github.com/MaddisonM79/ryna_agent), `docs/forever-client-api.md:602`) |
| Own coins with a second amount, for a guild bank or as a bonus | `YOU_LOOT_MONEY_GUILD`, `YOU_LOOT_MONEY_MOD`, `LOOT_MONEY_SPLIT_GUILD`, `LOOT_MONEY_SPLIT_MOD` (25925, 25926, 13895, 13896) | no, marks the session incomplete | Their text. Whether they exist on this client is [Unverified] |
| Another player's coins, refunds | `LOOT_MONEY`, `LOOT_MONEY_REFUND` (13892, 13893) | no | Their text |
| Quest money | `ERR_QUEST_REWARD_MONEY_S` (8946) | no | Its text. The recorded quest paid no money (W `quest.lua:8767`) |
| Sale, buyback, gold from mail, bank | no message | no | Recorded (W `vendor.lua`, `mail2.lua`, `bank.lua`) |

Anything that matches none of the counted texts is ignored, also `LOOT_ITEM_BONUS_ROLL_SELF` (13867, "You receive bonus loot"): whether this client has bonus rolls is not known. What is [Unverified] here is looked at in tasks 9.3, 9.4 and 9.7. If a text differs there, that loot is missing from the sums.
**Whatever the game reports as "You receive loot" counts,** also what comes out of a container or an item that was counted before. That counts a little twice: a clam is worth a few copper, and the enchanting materials looked up have no vendor price (no source for that: the item table of build 1.60.1.71619 says 1 copper, read on 2026-12-28, not seen in the game). No code for it.
*Rejected:*
- Watching the player's money, alone or beside the messages. It cannot tell loot from sales, repairs, mail or quests.
- Comparing the bags. Moving, buying, mail and the bank look the same as loot.
- The loot window, also as a second check. It shows the whole pile, not the player's share. And real loot would be dropped, because autoloot can empty the window before `LOOT_OPENED` (I `:62`).
- Comparing player names, or filtering out repeated messages. The text already says whose loot it is, the name in the message is not always `UnitName("player")` (R), and two equal lines are two items.

**2. The patterns are made from the client's own texts, once, when the addon loads.**
`Tracker.lua` passes the texts in, `Earnings.lua` turns them into patterns.
- **Each pattern covers the whole message,** so that no other text matches with a part of it. Punctuation comes from the client's text: Russian loot ends with a full stop, English does not, French and Spanish have a space before the "x5".
- **Order:** the item text with a count before the one without, or "x5" would end up inside the item link. The four texts with a second amount before the three counted coin texts, because in most languages one of those would match them too.
- **All three counted coin texts get a pattern.** `ERR_AUTOLOOT_MONEY_S` reads the same as `YOU_LOOT_MONEY` in English, but not in Spanish and Chinese.
- **Grammar codes:** a text with `|4one:few:many;` or `|1a;b;` is tried in its raw form and with each combination of its words. Needed for Russian coin names (`%d |4золотая:золотые:золотых;`) and the Korean group share. Whether the codes are still in the message is open (task 9.10), so both forms are read.

A throwaway script ran this over the real texts of all ten languages in Dump, in 912 cases. Everything was read or ignored as decision 1 says, except bought items in Korean, see decision 4.
*Rejected:* a list of patterns per language (goes stale, and misses languages we cannot read).

**3. Every number in an own coin message must be understood, or the session is marked incomplete.**
The four texts with a second amount are recognised by their own patterns, are not counted, and mark the session. Without patterns of their own some would be missed without a mark: `LOOT_MONEY_SPLIT_GUILD` and `LOOT_MONEY_SPLIT_MOD` already in English. In the three counted texts at least one gold, silver or copper part must be found, and no digit may be left after they are taken out.

**4. Korean counts only coins.**
There `LOOT_ITEM_SELF` and `LOOT_ITEM_PUSHED_SELF` are the same text. Of the ten languages in Dump it is the only one. The addon compares the two texts, not the language, so any other language with the same problem is covered as well. `CHAT_MSG_LOOT` is then not listened to at all, so a hidden item message does not mark the session either.
*Rejected:* counting every such message (would count purchases and quest rewards); ignoring messages while a merchant, mail, trade or auction window is open (would still count quest rewards, and nobody here can test it). If Korean players ask, that is the next step.

**5. A hidden message is recognised with `issecretvalue(text)`** (Docs `FrameScriptDocumentation.lua:287`) before anything else touches it. None is expected: this build does not mark the two events as hidden, and F saw 2,746 loot and 745 coin messages without a hidden one, 994 of them in combat (`ChatInfo.md:829, 836`). The guard stays for what nobody has recorded, such as a boss fight (task 9.7). The coding skill says to add no such guards for bag data. This is chat text, where the docs promise nothing. The docs mark the function itself as restricted for addon code that passes a hidden value, on Retail too, yet TradeSkillMaster calls it exactly this way on this client.

**6. The clock stores counted seconds plus the moment it last started.**
`activeSeconds` and `runningSince`. `Tracker.lua` passes `GetTime()` as "now" (Docs `SystemTimeDocumentation.lua:57`). It only runs forward, and the game's own minimap clock measures its seconds with it (UI `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:354-360`). `runningSince` is nil while paused.
- On `PLAYER_LOGOUT` (Docs `SystemDocumentation.lua:157`; it fires on logout and on reload) the elapsed time is added to `activeSeconds` and `runningSince` is set to that moment. That it is set at all is the sign that the session was running.
- `PLAYER_ENTERING_WORLD` (`:134-142`) says whether this is a login or a reload. After a reload `runningSince` becomes now. After a login it becomes nil, which is "paused". On any other loading screen both of its values are false, and then `ns.reopenSession` must not be called: it would pause a running session.
- `GetTime()` may start anew between two logins, so a saved `runningSince` means nothing after loading except that it is set. **Until `ns.reopenSession` has run, nothing may call `ns.getSeconds` or `ns.getPerHour`.** So `Tracker.lua` takes the session out of the saved table only after that call. Times from two logins are then never compared.

*Rejected:* storing only a start time (offline time would count); `GetServerTime()` (reported to go back when the computer's clock is set back while the game is open, and the counted time would shrink: `github.com/Stanzilla/WoWUIBugs/issues/533`, not tried on this client).

**7. The session is saved per character with `## SavedVariablesPerCharacter: BaggregateCharacterDB`.**
Several installed addons for this client use this field. The table holds `session`, or nothing without one:
`{ activeSeconds, runningSince, coins, items, waiting = { [link] = count }, isIncomplete, hasShare }`. The last is decision 14. Amounts are in copper.
*Rejected:* a table by character name inside `BaggregateDB`. More code for the same result.

**8. Two new files, and only what both windows need is shared.**
The TOC lists `Summary.lua`, `Bags.lua`, `Earnings.lua`, `UI.lua`, `Tracker.lua`. A file goes into the TOC in the same task that creates it, because `tests/toc_test.lua` fails on a file that is not listed.

- `Earnings.lua`: session, gold per hour, waiting list, and later patterns and messages. No WoW functions; time, texts and the price lookup are passed in. Tested by `tests/earnings_test.lua`.

  | Function | Does |
  |---|---|
  | `ns.startSession(now)` | Returns a new running session |
  | `ns.pauseSession(session, now)`, `ns.resumeSession(session, now)` | |
  | `ns.closeSession(session, now)`, `ns.reopenSession(session, now, isReload)` | Logout, and login or reload, as in decision 6 |
  | `ns.getSeconds(session, now)` | Counted seconds, with fractions. Whoever shows or compares them rounds down first, see decision 10 |
  | `ns.getPerHour(session, now)` | Copper per hour, from 1 gold up rounded down to full silver. Nil below 60 counted seconds. The only place that knows both rules |
  | `ns.addItem(session, link, count)`, `ns.countWaiting(session, getPrice)` | Decision 9. The second returns whether the items line grew |
  | `ns.createReader(texts)` (group 6) | `texts` holds the client's texts under their own names. Returns `{ onlyCoins, readItem(text), readCoins(text) }`. `readItem` returns link and count, or nil. `readCoins` returns the copper, and as a third value whether it is a share of group coins (decision 14), nil for a message that does not count, or nil and true for an own message with a second amount or one that is not fully understood |

- `Tracker.lua`: events, saved session and the window. Tested by `tests/tracker_test.lua`, see decision 13.
- `Bags.lua` gets `ns.getVendorPrice(link)`, which returns **price and quality**. The price is that of one item, 0 for none, nil while loading. The bag scan uses it too, and it stays the only place that asks for item prices.
- `Summary.lua` gets `ns.getShares(values)`: a list of parts of the bar that add up to 1. A value above 0 is first raised to at least 3%, then all are scaled to add up to 1, so a tiny part ends slightly below 3%. The bag panel has always done the same. A 0 gets 0, and if all are 0, so are the parts. `ns.summarize` uses it for its rows.
- `UI.lua` hands over the following. All of it except the button exists in the file today, in the lines named, and task 2.1 moves it into functions without writing it anew. The button comes in group 3, so group 2 changes nothing about the bag panel:

  | Handed over | Taken from | What changes |
  |---|---|---|
  | `ns.createWindow(name, title)`: frame, title, content, light, number | 76-82, 86-96, 113 | Escape, pointing and bags stay outside. **Each window places its light and its number itself:** the bag panel's number hangs on the middle of the light (line 114), the tracker's light lies behind number and clock |
  | `ns.createBarBox(window)`, `ns.createBar(barBox, level)`: box, background, mask, bar with its edge | 117, 120-125, 293-305 | |
  | `ns.createStrip(parent)` | 270-287 | Nothing |
  | `ns.createFade(region, alpha)`: keeps a region invisible and returns the motion that lets it light up and fade in 0.3 seconds | 104-110 | For the bag panel's flare and the flash of the tracker's rows. Moved in task 7.4 with its second user |
  | `ns.createRow(window, name)`: icon, border, name, three coin columns | 307, 312-324 | Strip and mouse are added by the bag panel, because the tracker's rows take no mouse |
  | `ns.setAmount(row, copper)` | 358-361, 382-384 | Writes "0" with the copper coin for an amount of 0. The bag panel never has one |
  | `ns.placeRow(row, widths, top, height)`, and the measuring of columns, row and window width from `widths` | 340-355, 412-419, 458, 541-542 | `widths` is passed in, because each window has its own |
  | The heights of title, number, note line, rows and buttons | 440, 454, 528-529 | |
  | `ns.createButton(window, words)`, `ns.fitButton(button)`: the red button with its three fonts and its click area; its height, and the widest of its words + 28 as its width | **new**, height from 454 | For Start, which changes its word, Reset, and Tracker on the bag panel. Created in task 3.1 with its first two users |
  | `ns.sizes`: the constants both use | 7-40 | A constant only one window uses stays local in its file. No number is written in both files |

  The coder may join or split these functions as long as nothing is written twice and nothing else is handed over. Not shared: the place beside the bags, pointing, highlight, Filter with its marks and menu, the flare, the rule that widths only grow, and the redraw on Text Size and colorblind mode (decision 11).

*Rejected:* a separate file for the shared parts (moves working code and adds a file for two users); one for the tracker window (one more file, although only the tracker uses it); putting the tracker into `UI.lua` (the bag panel and a session with its events in one file).

**9. Price at pickup, with a waiting list.**
Every looted item goes into `session.waiting` first, by its link, and several of one item are added up. Then `ns.countWaiting` asks for the price of everything in the list, adds what has a price and takes it out. An item without a vendor price has price 0 and is taken out too.
`GET_ITEM_INFO_RECEIVED` is listened to only while something waits. If it reports success, the list is gone through again **on the next frame**, joined into one pass, as `Bags.lua` does. It never counts at once, because the event may fire while a price is being asked for (decision 12 of `show-bag-value`), and then an item could be counted twice or be missed. The pass works on the session that exists when it runs, and does nothing if there is none, because Reset may have come in between.
A failed load starts nothing. Such an item is asked for again when the price of another item arrives, and after login or `/reload`, because the list is saved with the session. This goes on while the session is paused: the item was looted before.
*Rejected:* using `missing` and `arrived` of `Bags.lua`. They are emptied by each bag scan and exist only while the bag panel is open.

**10. Events and drawing only while needed.**
The two loot events are registered while a session runs, also with the window closed. A one-second `C_Timer.NewTicker` (Docs `UITimerDocumentation.lua:22`, ended with `Cancel()` as in UI `Blizzard_Menu/Compositor.lua:350`) runs only while a session runs and the window is visible. No `OnUpdate`, as the coding skill demands.

| Moment | Clock | Gold per hour | Loading note |
|---|---|---|---|
| Each tick | moves | only when the counted seconds have passed a multiple of 10, or the note comes or goes | may come |
| Loot is counted, or a missing price arrives | | worked out anew | goes when nothing waits any more, never comes |
| Start, Pause, Resume, Reset | set | worked out anew | may come |
| Window opens, after everything is measured anew | set | worked out anew | may come |

The counted seconds have fractions. They are rounded down once per drawing, and that whole number serves both the clock and the comparison of tens, so the two change at the same moment.
"Passed a multiple of 10" compares the tens of these whole seconds with those of the last drawing. A plain test for `seconds % 10 == 0` would miss a ten when a tick comes late. It also makes the first number appear as soon as the minute is full.
Coins, items and Total are drawn together with every amount that changes, so Total can never lag behind.
*Rejected:* working the number out every second. Its silver would run down all the time and draw the eye.

**11. The window.**
Frame, parts and look are in the sheet. Named `BaggregateTracker`, created while the file loads, movable with the left button and kept on screen.
- **Not in `UISpecialFrames`:** that list is closed by Escape and also when the player loses control of the character (UI `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1106-1190`), which would hide the tracker in the middle of a fight.
- **The X gets a click handler of its own.** The template's calls `HideUIPanel` (UI `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:152-164`), which refuses addons in combat and shows "action blocked" (`UIParentPanelManager.lua:854-861, 905-922`). Ours calls `Hide()`, as the game's stopwatch does (UI `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:585-588`).
- **One function opens and closes it:** `ns.toggleTracker()` in `Tracker.lua`, for the X, the Tracker button and the command. It plays the sheet's sounds. Opening by itself after login has none.
- **The Tracker button** belongs to `UI.lua`, because the width of the bag panel depends on it. The tracker's `OnShow` and `OnHide` pass `IsShown()` to `ns.setTrackerButton(isOpen)`, which keeps the value and sets the art. The button's own `OnMouseUp` and `OnShow` set it again, because the template puts the normal art back there (UI `Blizzard_SharedXML/SecureUIPanelTemplates.lua:52-69`). It is our own button, so `HookScript` on it is allowed. `ns.toggleTracker()` passes it as well: while the player has hidden the whole interface, `OnHide` does not run for a window that is closed, for example by a macro with `/baggregate tracker`, and the button would stay pressed in.
- **Redraw on Text Size and colorblind mode** with the tracker's own frame as owner. An owner has one callback per event, and registering a second one with `ns` would silently end that of the bag panel (UI `Blizzard_SharedXMLBase/CallbackRegistry.lua:128-130`). It acts only while the window is visible. A change made while it is closed is caught because every opening measures anew, as the bag panel does.
- **`/baggregate tracker`:** the game hands over the text after the command already trimmed (UI `Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua:271`). Capital letters are accepted. Anything else after `/baggregate` opens the bag panel, as today.

**12. Position.** The first place is in the sheet. The client is said to store the place of a named window by itself. [Unverified, from the wiki] The owner's check decides. If it fails, the position goes into `BaggregateCharacterDB` at logout, the way the game's stopwatch saves its own (UI `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:598-625`). When the window is measured anew, its top left corner stays where it is.

**13. `Tracker.lua` is tested with stand-ins for the game's functions,** like `Bags.lua` and the highlight. Logging in and out, a hidden message, a price that comes late and a language with only coins cannot be brought about on purpose in the game. The test loads the real `Summary.lua`, `Earnings.lua`, `UI.lua` and `Tracker.lua`, so it also shows that the shared parts fit. The stand-ins for our own frames, which `tests/highlight_test.lua` has already, move into `tests/own_frames.lua`, so that both tests use one copy. The test line in CLAUDE.md runs only files that end in `_test.lua`, so it skips that one.
*Rejected:* checking this only by reading the code, as this plan had it before.

**14. A group share is told by its text, and the session remembers that there was one.** Added on 2026-12-23, built in group 8 of `keep-session-history`.
- **The text:** `LOOT_MONEY_SPLIT` gets patterns of its own instead of standing with the two texts for coins looted alone. `readCoins` returns `copper, nil, isShare`. The second value stays what it is, the mark for coins that were not understood. A throwaway script gave the coin texts of all eleven language files in Dump to both groups of patterns: the share is read only by its own and coins looted alone only by theirs, so their order does not matter. The four texts with a second amount are still tried first. They are not counted, so they are no share either.
- **The session:** `hasShare` becomes true when the first share is counted, before the amounts are drawn, so note and flash come together. It is missing until then, and `ns.startSession` does not change. It is saved with the session and so survives Pause, `/reload` and logout. The history does not get it.
- **A session from an older version** has no `hasShare`. That means "none counted yet": the note comes with the next share. `isUsable` does not ask for it.
- **The note** is the last in rank in `drawAmounts`: loot not counted, first minute, group share. At second 60 the number is drawn anyway, and with it the note changes.

*Rejected:* asking the game whether the player is in a group (`IsInGroup`). It would say so before any share was counted and stop when the group is left, although the shares are still in Coins. And counting who looted: the text already says that it is the player's share.

## Where this departs from the project skills

| Skill says | This change | Skill is updated |
|---|---|---|
| Escape closes the window | Not the tracker | design, "Accessibility check"; coding, "Window" |
| Only `UI.lua` creates anything visible | `Tracker.lua` creates its own window from the parts `UI.lua` hands over | coding, "Globals and files"; CLAUDE.md, "Files" |
| Only `Bags.lua` handles item events | `Tracker.lua` listens for its own waiting items | coding, "Globals and files" |
| Keep `Summary.lua` free of WoW globals | The same for `Earnings.lua` | coding, "Globals and files" |
| Add no guards for hidden values | Guard for chat messages | coding, "Secret values" |
| One saved table | A second one per character | development, "Saved settings"; coding, list of globals |
| Register callbacks with a table of ours as owner | Each window needs its own | coding, "Events" |
| The list of tests | `tests/earnings_test.lua`, `tests/tracker_test.lua`, `tests/panel_test.lua`, and the shared `tests/own_frames.lua` | coding, "Tests"; CLAUDE.md, "Files" |

## Risks / Trade-offs

- [A text nobody has recorded differs from the table] → That loot is missing from the sums, without a mark. Tasks 9.3, 9.4 and 9.7 look for it, and the chat line shows which text it was.
- [Moving the shared parts changes the bag panel, which is finished and in use] → It is a group of its own. A comparison of every call before and after shows any difference, see task 2.1.
- [A hidden message may be about another group member] → The note says "could not be counted" and may appear needlessly. Better than a silent gap.
- [An item has a price but vendors refuse it] → It is counted. The bag panel has a flag for such items, a loot message does not.
- [The game crashes] → The session falls back to its last saved state. `PLAYER_LOGOUT` is the last chance to save.
- [A ticker may fire a little late, so the clock may now and then skip a second on screen] → The counted time is right all the same. Accepted.
- [The test file needs the client's texts] → It holds only the few short lines it checks, with their source, for English, Russian, Korean, French and Spanish.

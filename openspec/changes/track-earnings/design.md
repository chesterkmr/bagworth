## Context

`show-bag-value` is built and gives us the bag panel, the `/baggregate` command, and the handling of items that are still loading. Source names (UI, Docs, Dump) are the same as in that change's design.md. Client build 1.60.1 (71542). **Nothing here was run in game.**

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
- What does not depend on the game's messages can be built before anyone has looked at them.

**Non-Goals:**
- Any price source other than the vendor price. Nothing is prepared for one.
- An automatic pause while away. `UnitIsAFK` is hidden from addons in instances (Docs `UnitDocumentation.lua:1778-1780`).
- A history. Reset throws the session away until `keep-session-history` is built.
- A window library. Only what both windows draw alike today is shared.

## What the window shows

**Everything visible is settled in [mockup.html](mockup.html) and the [build sheet](build-sheet.md), layout "Ledger" with Total.** The owner approved both on 2026-12-22. Where the two differ, the sheet wins. The table says when each state applies; how it looks is in the sheet under "States".

| State | When | Shown |
|---|---|---|
| No session | Before Start, after Reset | "--" for gold per hour, time, coins, items and Total. Start, and a Reset that cannot be pressed |
| First minute | Fewer than 60 counted seconds, running or paused | "--" for gold per hour, everything else counts. "Shown after one minute." |
| Running | | Gold per hour, time, coins, items, Total. Pause and Reset |
| Paused | | The same values and the word "Paused". Resume and Reset |
| Item information loading | A price was still missing at the last tick, button press or opening | Gold per hour, items and Total dimmed, the client's loading text under Items |
| Loot not counted | A message was hidden or unreadable, until Reset | "Some loot could not be counted." Takes the place of the first-minute note |
| Only coins counted | The language of decision 4 | "--" for items, "Not counted in this language" under Items, Total = coins |

Under Items stands `SELL_PRICE` unless one of the last texts takes its place.

The client's words: `START`, `RESET`, `ITEMS`, `TOTAL`, `SELL_PRICE`, `RETRIEVING_ITEM_INFO` and `QUEUED_STATUS_SUSPENDED` for "Paused" (GS:22262, 18682, 12661, 23211, 19083, 18751, 17929). Ours, in English: "Gold per Hour" (the title), "Tracker", "Coins", "Pause", "Resume", "Shown after one minute.", "Some loot could not be counted." and "Not counted in this language". The client's `INCOMPLETE` is not used: in Russian and Korean it reads as "not completed", as for a task.

## Decisions

**1. Loot is read from the messages the game prints in the chat.**
`CHAT_MSG_LOOT` and `CHAT_MSG_MONEY` (Docs `ChatInfoDocumentation.lua:1816, 1843`). It is the only source found that names the reason an item or a coin arrived. Which text means what:

| What happened | Text (GS) | Counted | Known? |
|---|---|---|---|
| Item looted | `LOOT_ITEM_SELF`, `LOOT_ITEM_SELF_MULTIPLE` (13878, 13879) | yes | Used this way by ForeverDungeonJournal, an addon for this client |
| Gathered, skinned, fished, from a container, won by a roll | the same | yes | [Unverified] |
| The roll itself is won | `LOOT_ROLL_YOU_WON` and its variants (13941-13946) | no, or the item would count twice | [Unverified] |
| Bought | `LOOT_ITEM_PUSHED_SELF` (13874) | no | TradeSkillMaster recognises purchases by it on this client |
| Quest item reward | probably `LOOT_ITEM_PUSHED_SELF` | no | [Unverified] |
| Crafted | `LOOT_ITEM_CREATED_SELF` (13869) | no | By its name |
| From mail, trade or bank | unknown | no | [Unverified] |
| Coins looted alone | `YOU_LOOT_MONEY` (25924). `ERR_AUTOLOOT_MONEY_S` (7853) has the same text in English | yes | By its text. [Unverified] whether auto loot prints it as `CHAT_MSG_MONEY` or as a system message |
| Share of group coins | `LOOT_MONEY_SPLIT` (13894) | yes | By its text |
| Another player's coins, refunds | `LOOT_MONEY`, `LOOT_MONEY_REFUND` (13892, 13893) | no | By its text |
| Quest money | `ERR_QUEST_REWARD_MONEY_S` (8946), a system message | no | [Unverified] |

Anything that matches none of the counted texts is ignored.
*Rejected:*
- Watching the player's money. It cannot tell loot from sales, repairs, mail or quests.
- Comparing the bags. Moving, buying, mail and the bank look the same as loot.
- The loot window. It shows the whole pile, not the player's share, and not whether the item was received.

**2. The patterns are made from the client's own texts, once, when the addon loads.**
`Tracker.lua` passes the texts in, `Earnings.lua` turns them into patterns. The version with a count is tried first, or "x5" would end up inside the item link. One small rule covers grammar codes: a text with `|4one:few:many;` or `|1a;b;` is tried in its raw form and with each of the words. This is needed for Russian coin names (`%d |4золотая:золотые:золотых;`) and for the Korean group share.
A throwaway script ran this rule over the real texts of six languages from Dump (English, German, French, Russian, Korean, Simplified Chinese). All of these were read correctly: single and stacked items, coins alone and as a share, with every plural form. Bought, crafted and refunded items and other players' loot were ignored, except bought items in Korean, see decision 4. **That proves the rule against the texts, not what the game really prints.** Open are whether it writes coin names or coin icons (`GOLD_AMOUNT` or `GOLD_AMOUNT_TEXTURE`, GS:10327, 10329; the icon form has numbers of its own inside), and whether the grammar codes are still in the text. Both can be seen only in the raw text, so the first look prints that.
*Rejected:* a list of patterns per language (goes stale, and misses languages we cannot read).

**3. Every number in an own coin message must be understood, or the session is marked incomplete.**
After the gold, silver and copper parts are taken out, no digit may be left. This catches unexpected forms such as "(+%s)" and "deposited to guild bank" (`YOU_LOOT_MONEY_MOD`, `YOU_LOOT_MONEY_GUILD`, GS:25926, 25925) in most languages. In Russian and Korean those two forms are not recognised at all and would be missed silently. Whether they exist on this client is [Unverified].

**4. Korean counts only coins.**
There `LOOT_ITEM_SELF` and `LOOT_ITEM_PUSHED_SELF` are the same text. Of the ten languages in Dump it is the only one. The addon compares the two texts, not the language, so any other language with the same problem is covered as well. `CHAT_MSG_LOOT` is then not listened to at all, so a hidden item message does not mark the session either.
*Rejected:* counting every such message (would count purchases and quest rewards); ignoring messages while a merchant, mail, trade or auction window is open (would still count quest rewards, and nobody here can test it). If Korean players ask, that is the next step.

**5. A hidden message is recognised with `issecretvalue(text)`** (Docs `FrameScriptDocumentation.lua:287`) before anything else touches it. The current build does not mark the two events as hidden, while it does mark `CHAT_MSG_SYSTEM` (`ChatInfoDocumentation.lua:2454-2455`), so loot should be readable in dungeons. [Unverified] The coding skill says to add no such guards for bag data. This is chat text, where the docs promise nothing. The docs mark the function itself as restricted for addon code that passes a hidden value, on Retail too, yet TradeSkillMaster calls it exactly this way on this client. The dungeon check in task 5.1 shows whether it answers or raises an error.

**6. The clock stores counted seconds plus the moment it last started.**
`activeSeconds` and `runningSince`. `Tracker.lua` passes `GetTime()` as "now" (Docs `SystemTimeDocumentation.lua:57`). It only runs forward, and the game's own minimap clock measures its seconds with it (UI `Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:354-360`). `runningSince` is nil while paused.
- On `PLAYER_LOGOUT` (Docs `SystemDocumentation.lua:157`; it fires on logout and on reload) the elapsed time is added to `activeSeconds` and `runningSince` is set to that moment. That it is set at all is the sign that the session was running.
- `PLAYER_ENTERING_WORLD` (`:134-142`) says whether this is a login or a reload. After a reload `runningSince` becomes now. After a login it becomes nil, which is "paused". On any other loading screen both of its values are false, and then `ns.reopenSession` must not be called: it would pause a running session.
- `GetTime()` may start anew between two logins, so a saved `runningSince` means nothing after loading except that it is set. **Until `ns.reopenSession` has run, nothing may call `ns.getSeconds` or `ns.getPerHour`.** So `Tracker.lua` takes the session out of the saved table only after that call. Times from two logins are then never compared.

*Rejected:* storing only a start time (offline time would count); `GetServerTime()` (reported to go back when the computer's clock is set back while the game is open, and the counted time would shrink: `github.com/Stanzilla/WoWUIBugs/issues/533`, not tried on this client).

**7. The session is saved per character with `## SavedVariablesPerCharacter: BaggregateCharacterDB`.**
Several installed addons for this client use this field. The table holds `session`, or nothing without one:
`{ activeSeconds, runningSince, coins, items, waiting = { [link] = count }, isIncomplete }`. Amounts are in copper.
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
  | `ns.createReader(texts)` (group 6) | Returns `{ onlyCoins, readItem(text), readCoins(text) }`. `readItem` returns link and count, or nil. `readCoins` returns the copper, nil for a message that does not count, or nil and true for an own message that is not fully understood |

- `Tracker.lua`: events, saved session and the window. Tested by `tests/tracker_test.lua`, see decision 13.
- `Bags.lua` gets `ns.getVendorPrice(link)`, which returns **price and quality**. The price is that of one item, 0 for none, nil while loading. The bag scan uses it too, and it stays the only place that asks for item prices.
- `Summary.lua` gets `ns.getShares(values)`: a list of parts of the bar that add up to 1. A value above 0 is first raised to at least 3%, then all are scaled to add up to 1, so a tiny part ends slightly below 3%. The bag panel has always done the same. A 0 gets 0, and if all are 0, so are the parts. `ns.summarize` uses it for its rows.
- `UI.lua` hands over the following. All of it except the button exists in the file today, in the lines named, and task 2.1 moves it into functions without writing it anew. The button comes in group 3, so group 2 changes nothing about the bag panel:

  | Handed over | Taken from | What changes |
  |---|---|---|
  | `ns.createWindow(name, title)`: frame, title, content, light, number | 76-82, 86-96, 113 | Escape, pointing and bags stay outside. **Each window places its light and its number itself:** the bag panel's number hangs on the middle of the light (line 114), the tracker's light lies behind number and clock |
  | `ns.createBarBox(window)`, `ns.createBar(barBox, level)`: box, background, mask, bar with its edge | 117, 120-125, 293-305 | |
  | `ns.createStrip(parent)` | 270-287 | Nothing |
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

## What depends on the look at the messages

| Needs the result | Does not |
|---|---|
| Which text counts, the patterns, coin names or icons (decisions 1 to 3) | Session time, logout and reload (6, 7) |
| Whether hidden messages can be recognised (5) | Gold per hour, Total, the parts of the bar (8) |
| When "Only coins counted" applies (4) | Price lookup and waiting list (8, 9): they need a link and a count, wherever these come from |
| | The window, its button, command, position (10 to 12) |

So groups 1 to 4 can be built before the look, and nothing in them has to change if a text differs. **One risk stays:** if the messages cannot tell loot from purchases at all, there is no other source (decision 1), and a tracker window without loot would be of no use. The points that would show this are 1, 2 and 4 below. They take one kill, one purchase and one quest.

## What the first look must record

**Owner, in game.** Paste this line into the chat once. It lasts until the next `/reload` or logout; paste it again after that.
**If the game asks whether to allow custom scripts, say Yes and paste the line again.** The first time it only asks, and Yes gives the permission without running the line (UI `Blizzard_ChatFrameBase/Shared/SlashCommands.lua:1231-1234`, `Blizzard_StaticPopup_Game/GameDialogDefs.lua:3205-3216`). So "nothing appears" is a result only after a first `BG` line has appeared. If neither the question nor a `BG` line ever comes, report that: the game can also ignore such lines without a word (`SlashCommands.lua:1229-1230`).

```
/run local f=CreateFrame("Frame")for _,e in ipairs{"LOOT","MONEY","SYSTEM"}do f:RegisterEvent("CHAT_MSG_"..e)end f:SetScript("OnEvent",function(_,e,t)print("BG",e:sub(10),issecretvalue(t)and"HIDDEN"or t:gsub("\124","\124\124"))end)
```

It prints each message a second time, with "BG" and its kind in front, or `HIDDEN` where the addon may not read it. The kinds are `LOOT`, `MONEY` and `SYSTEM`. For an item it looks like this:

```
You receive loot: [Linen Cloth]x5
BG LOOT You receive loot: |cnIQ1:|Hitem:2589::::::::5:::::::::|h[Linen Cloth]|h|rx5
```

**The second line has to show the raw text, codes included,** because the patterns are matched against that. Printed as it is, a link and a coin icon would look the same as in the first line, and nobody could tell a coin icon from a coin name with a picture behind it, or see a grammar code. That is what `gsub` is for: it doubles every `|`, and the game then shows the codes instead of acting on them. `\124` stands for `|`, because the chat box changes a typed one. [Inference from UI `Blizzard_GlueXML/Mainline/AccountLogin.lua:213`]
The line has 231 characters; the chat box is said to take 255. [Unverified, from the wiki] It was run outside the game with stand-ins, not in the game.

A screenshot of the chat for each point is enough. **This repo is public:** whoever writes the result down replaces character names with "Name".

1. Coins, alone and in a group, with auto loot on and off. `MONEY` or `SYSTEM`? Names or icons (`|T...|t`)?
2. One item, and several of one item at once.
3. An herb or ore vein, a skinned animal, a fish, an opened container, a won roll. Does the roll print "You receive loot" once, besides "You won"?
4. A bought item, a crafted item, a quest with money and an item.
5. Mail with gold and an item, a trade with gold and an item, an item from the bank.
6. Full bags: does anything appear for an item that stays on the corpse? Then make room and loot it: does "You receive loot" appear once?
7. Loot messages switched off in the chat window settings: do the `BG` lines still appear?
8. In a dungeon, out of combat and during a boss: do the `BG LOOT` and `BG MONEY` lines show the text or `HIDDEN`? If an error appears instead, or the game prints loot without a `BG` line, note that. `BG SYSTEM HIDDEN` is expected and does not matter.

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

- [The game prints other texts than the table says] → Group 5 comes before anything that reads them, and 5.2 stops the work until the plan is corrected.
- [Moving the shared parts changes the bag panel, which is finished and in use] → It is a group of its own. A comparison of every call before and after shows any difference, see task 2.1.
- [A hidden message may be about another group member] → The note says "could not be counted" and may appear needlessly. Better than a silent gap.
- [An item has a price but vendors refuse it] → It is counted. The bag panel has a flag for such items, a loot message does not.
- [The game crashes] → The session falls back to its last saved state. `PLAYER_LOGOUT` is the last chance to save.
- [A ticker may fire a little late, so the clock may now and then skip a second on screen] → The counted time is right all the same. Accepted.
- [The test file needs the client's texts] → It holds only the few short lines it checks, with their source, for English, Russian, Korean and French.

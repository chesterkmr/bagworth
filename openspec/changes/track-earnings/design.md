## Context

`show-bag-value` gives us the bag panel, the `/baggregate` command, and the price lookup with its handling of items that are still loading. Source names (UI, Docs, Dump) are the same as in that change's design.md. Client build 1.60.1 (71542). **Nothing here was run in game.**

"GS" below is Dump `Resources/GlobalStrings/enUS.lua`. The same line numbers hold in the other languages.

## Goals / Non-Goals

**Goals:**
- An honest number: rather say "incomplete" than show a low or a wrong one.
- The maths and the reading of messages run outside the game, so they can be tested.

**Non-Goals:**
- Any price source other than the vendor price. Nothing is prepared for one.
- An automatic pause while away. `UnitIsAFK` is hidden from addons in instances (Docs `UnitDocumentation.lua:1778-1780`).
- A history. Reset throws the session away until `keep-session-history` is built.

## Layout

```
 No session                      Running
 +----------------------------+  +----------------------------+
 | Tracker                [x] |  | Tracker                [x] |
 |                            |  |                            |
 | Time                   --  |  | Time             00:34:12  |
 | Coins                  --  |  | Coins             48s 20c  |
 | Items                  --  |  | Items         1g 05s 10c   |
 | Per hour               --  |  | Per hour      2g 68s 94c   |
 |                            |  |                            |
 | [ Start ]        ( Reset ) |  | [ Pause ]        [ Reset ] |
 +----------------------------+  +----------------------------+

 Paused, with every note         Bag panel with the new button
 +----------------------------+  +------------------------------+
 | Tracker                [x] |  | Sell Price          [Filter] |
 |                            |  | ...                          |
 | Time     Paused  00:34:12  |  | Total            3g 65s 45c  |
 | Coins             48s 20c  |  |                              |
 | Items         1g 05s 10c   |  | [Tracker]                    |
 | Per hour      2g 68s 94c   |  +------------------------------+
 |                            |
 | Some loot could not be     |  ( Reset ) = cannot be pressed
 | counted.                   |  --        = placeholder
 | Retrieving item information|
 |                            |
 | [ Resume ]       [ Reset ] |
 +----------------------------+
```

`START`, `RESET`, `ITEMS` and `RETRIEVING_ITEM_INFO` are the client's words (GS:22262, 18682, 12661, 18751). "Tracker", "Coins", "Per hour", "Pause", "Resume", "Paused" and the notes are ours, in English. The client's `INCOMPLETE` is not used: in Russian and Korean it reads as "not completed", as for a task.

## Decisions

**1. Loot is read from the messages the game prints in the chat.**
`CHAT_MSG_LOOT` and `CHAT_MSG_MONEY` (Docs `ChatInfoDocumentation.lua:1816, 1843`). It is the only source found that names the reason an item or a coin arrived. Which text means what:

| What happened | Text (GS) | Counted | Known? |
|---|---|---|---|
| Item looted | `LOOT_ITEM_SELF`, `LOOT_ITEM_SELF_MULTIPLE` (13878, 13879) | yes | Used this way by ForeverDungeonJournal, an addon for this client |
| Gathered, skinned, fished, from a container, won by a roll | the same | yes | [Unverified] |
| Bought | `LOOT_ITEM_PUSHED_SELF` (13874) | no | TradeSkillMaster recognises purchases by it on this client |
| Quest item reward | probably `LOOT_ITEM_PUSHED_SELF` | no | [Unverified] |
| Crafted | `LOOT_ITEM_CREATED_SELF` (13869) | no | By its name |
| From mail, trade or bank | unknown | no | [Unverified] |
| Coins looted alone | `YOU_LOOT_MONEY` (25924) | yes | By its text |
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
A throwaway script ran this rule over the real texts of six languages from Dump (English, German, French, Russian, Korean, Simplified Chinese). All of these were read correctly: single and stacked items, coins alone and as a share, with every plural form. Bought, crafted and refunded items and other players' loot were ignored, except bought items in Korean, see decision 4. **That proves the rule against the texts, not what the game really prints**, for example whether it writes coin names or coin icons.
*Rejected:* a list of patterns per language (goes stale, and misses languages we cannot read).

**3. Every number in an own coin message must be understood, or the session is marked incomplete.**
After the gold, silver and copper parts are taken out, no digit may be left. This catches unexpected forms such as "(+%s)" and "deposited to guild bank" (`YOU_LOOT_MONEY_MOD`, `YOU_LOOT_MONEY_GUILD`, GS:25926, 25925) in most languages. In Russian and Korean those two forms are not recognised at all and would be missed silently. Whether they exist on this client is [Unverified].

**4. Korean counts only coins.**
There `LOOT_ITEM_SELF` and `LOOT_ITEM_PUSHED_SELF` are the same text. The addon compares the two texts, not the language, so any other language with the same problem is covered as well.
*Rejected:* counting every such message (would count purchases and quest rewards); ignoring messages while a merchant, mail, trade or auction window is open (would still count quest rewards, and nobody here can test it). If Korean players ask, that is the next step.

**5. A hidden message is recognised with `issecretvalue(text)`** (Docs `FrameScriptDocumentation.lua:287`) before anything else touches it. The current build does not mark the two events as hidden, while it does mark `CHAT_MSG_SYSTEM` (`ChatInfoDocumentation.lua:2454-2455`), so loot should be readable in dungeons. [Unverified] The coding skill says to add no such guards for bag data. This is chat text, where the docs promise nothing. The docs mark the function itself as restricted for addon code that passes a hidden value, on Retail too, yet TradeSkillMaster calls it exactly this way on this client. The dungeon check in task 1.1 shows whether it answers or raises an error.

**6. The clock stores counted seconds plus the moment it last started.**
`activeSeconds` and `runningSince`, both based on `GetServerTime()` (Docs `SystemTimeDocumentation.lua:30`), which the player cannot change. `runningSince` is nil while paused.
- On `PLAYER_LOGOUT` (Docs `SystemDocumentation.lua:157`; it fires on logout and on reload) the elapsed time is added to `activeSeconds`, and `runningSince` stays set as the sign that the session was running.
- `PLAYER_ENTERING_WORLD` (`:134-142`) says whether this is a login or a reload. After a reload `runningSince` becomes now. After a login it becomes nil, which is "paused". Other loading screens change nothing.

*Rejected:* storing only a start time. Offline time would count. `GetTime()` depends on the computer's uptime.

**7. The session is saved per character with `## SavedVariablesPerCharacter: BaggregateCharacterDB`.**
Several installed addons for this client use this field.
*Rejected:* a table by character name inside `BaggregateDB`. More code for the same result.

**8. Two new files.**
- `Earnings.lua`: patterns, reading a message, session time and gold per hour. No WoW functions; time and texts are passed in. Tested by `tests/earnings_test.lua`.
- `Tracker.lua`: events, saved session and the window.

`Bags.lua` offers `ns.getVendorPrice(link)`, which returns the price, 0 for none, or nil while loading, and uses it itself. It stays the only place that asks for item prices.
*Rejected:* a separate file for the window (one more file for about 100 lines), and putting the tracker into `UI.lua` (the two windows share nothing but the button).

**9. Price at pickup, with a waiting list.**
An item whose price is unknown goes into `session.pending` with its link and count and is added when `GET_ITEM_INFO_RECEIVED` reports it. The list is saved with the session and asked for again after login. As in `show-bag-value`, a failed load is not repeated.

**10. Events only while needed.** The two loot events are registered while a session runs. A one-second `C_Timer.NewTicker` (Docs `UITimerDocumentation.lua:22`) redraws the window only while a session runs and the window is shown. No `OnUpdate`, as the coding skill demands.

**11. The window.** `BackdropTemplate` with `UIPanelCloseButton`, named `BaggregateTracker`, created while the file loads, movable with the left button, kept on screen, colors and text size as in the bag panel. It is **not** in `UISpecialFrames`: that list is closed by Escape and also when the player loses control of the character (UI `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1106-1190`), which would hide the tracker in the middle of a fight.

**12. Position.** The client is said to store the place of a named window by itself. [Unverified, from the wiki] The owner's check decides. If it fails, the position goes into `BaggregateCharacterDB`.

## What the first task must record

Turn on `/etrace`, filter for `CHAT_MSG_LOOT` and `CHAT_MSG_MONEY`, and note the event and the wording for each row. Replace character names with "Name".

1. Coins alone and in a group. Are gold, silver and copper written as words or as icons?
2. One item, and several of one item at once.
3. An herb or ore vein, a skinned animal, a fish, an opened container, a won roll.
4. A bought item, a crafted item, a quest with money and an item.
5. Mail with gold and an item, a trade with gold and an item, an item from the bank.
6. Full bags: does anything appear for an item that stays on the corpse?
7. Loot messages switched off in the chat window settings: do the events still appear?
8. In a dungeon, out of combat and during a boss, with this line typed once before:

   `/run local f=CreateFrame("Frame") f:RegisterEvent("CHAT_MSG_LOOT") f:RegisterEvent("CHAT_MSG_MONEY") f:SetScript("OnEvent",function(_,e,t) print(e,issecretvalue(t)) end)`

   It prints `false` for every message the addon may read.

## Where this departs from the project skills

| Skill says | This change | Skill is updated |
|---|---|---|
| Escape closes the window | Not the tracker | design, "Accessibility check"; coding, "Window" |
| Only `UI.lua` creates anything visible | `Tracker.lua` creates its own window | coding, "Globals and files"; CLAUDE.md, "Files" |
| Only `Bags.lua` handles item events | `Tracker.lua` listens for its own waiting items | coding, "Globals and files" |
| Add no guards for hidden values | Guard for chat messages | coding, "Secret values" |
| One saved table | A second one per character | development, "Saved settings"; coding, list of globals |

## Risks / Trade-offs

- [The game prints other texts than the table says] → Task 1.1 comes first, and 1.2 stops the work until the plan is corrected.
- [A hidden message may be about another group member] → The note says "could not be counted" and may appear needlessly. Better than a silent gap.
- [An item has a price but vendors refuse it] → It is counted. The bag panel has a flag for such items, a loot message does not.
- [The game crashes] → The session falls back to its last saved state. `PLAYER_LOGOUT` is the last chance to save.
- [The test file needs the client's texts] → It holds only the few short lines it checks, with their source, for English, Russian, Korean and French.

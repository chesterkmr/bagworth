## Why

Gold per hour is only useful when it can be compared: this place against that one, today against last week. The tracker forgets a session as soon as it is reset.

## What Changes

- Reset first saves the session and then clears it.
- A new History button in the tracker opens a window with the best session large on top. Below it stands every saved session, newest first, with place, day, length, character and gold per hour, and a bar measured against the best one.
- Sessions shorter than one minute or without loot are not saved.
- Every session can be deleted. The game asks first.
- One list for all characters of the account.
- **Added after v0.0.3-alpha:** Reset says whether the session was saved, and if not, why. Pointing at Reset says so before the click, and the history says what it leaves out while it holds fewer than five sessions and has room for it.

Not part of this change: averages and sums, comparing anything but gold per hour with the best session, filters, sorting by column, exporting, notes on a session, auction prices.

**Builds on `track-earnings`**, whose task groups 1 to 8 are done: this change needs its session, its Reset button and the free corner at the bottom right of its window. That change's rules for Reset stay as they are. This change adds two: save before clearing, and say what became of the session. Whether loot is counted correctly is still open there (9.3 and 9.4). The history saves what the tracker has counted.

## Capabilities

### New Capabilities
- `session-history`: keeps finished farming sessions, shows the best one, and lists all of them with date, zone, length and gold per hour

### Modified Capabilities

## Impact

- One new Lua file, `History.lua`, and one new test, `tests/history_test.lua`. The rules for what is saved go into `Earnings.lua`. `Tracker.lua` saves on Reset and gets the button. A few parts move to `UI.lua`, because both windows need them.
- With the third button the tracker gets wider in some languages: in the mockup about 310 in German and 262 in Russian. In English it stays 252.
- `BaggregateDB` grows by one small entry per session. Nothing is removed automatically.
- Nobody loses a running session by updating from v0.0.1-alpha.
- Released together with the new glow of `highlight-bag-items` as v0.0.2-alpha.

## Confirmed by the owner on 2026-12-23

1. Layout "Best on Top", as in [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md).
2. Reset saves the session. There is no separate button to finish one.
3. The full list shows date, place, length and gold per hour.
4. Delete asks first, in the game's own box with Delete and Cancel.
5. Every saved session can be the best one, however short.
6. All characters share one list.
7. Place and day are those where Start was pressed. The list is sorted by that moment.
8. Reset clears a session of less than a minute, or one without loot, without saving it.
9. If some loot could not be counted, the entry is marked "Incomplete". That includes an item whose price was still loading at Reset.
10. A session that is never reset stays in the tracker and is not in the list.
11. There is no limit on saved sessions.
12. The history opens only with the History button. Escape closes it.
13. It opens level with the top of the tracker, although it then covers the right part of the chat where the game puts both at first. It can be dragged away.
14. The file list in CLAUDE.md gets one changed and two new lines:
    - "`Earnings.lua`: time and gold of a farming session, what the history keeps of it, and the reading of loot messages; no WoW API, so it can be tested"
    - "`History.lua`: the history window with the best session, the list of `BaggregateDB.history`, and deleting"
    - "`tests/history_test.lua`: checks what the history window shows, where it opens, and deleting, with the stand-ins of `tests/own_frames.lua`"

## Added on 2026-12-23, after two reports from a tester

A tester missed a session in the history. Most likely it was one that Reset does not save, and nothing said so ([lessons.md](../../../.claude/skills/wow-addon-development/references/lessons.md)). **The owner approved this on 2026-12-23, in these words:**

- "After Reset, the line under the bar says "Saved to the history." or why not: "Not saved: under one minute.", "Not saved: nothing was counted.", or, very rarely, "Not saved: under 1 copper per hour." It stays until the next Start, but not after /reload or logout."
- "Pointing at Reset shows: "Ends the session and saves it to the history. Not saved: sessions under one minute or with nothing counted.""
- "The history shows that second sentence too, but only while it holds fewer than five sessions. After that only Reset says it."
- What is counted and what is saved does not change. No window changes its size.

The look is in [build-sheet.md](build-sheet.md) and [mockup.html](mockup.html), in the parts marked "Added". **Their note that these parts wait for approval is outdated:** this approval covers them.

**Two things differ from these words on a Chinese client,** where the small letters are higher. The main session has told the owner about both. Neither is the owner's own decision.

- **The second sentence in the history** also stays away where it does not fit below the entries, for example with four sessions. The approved words name only the number of sessions. The main session decided this on 2026-12-23, because the sentence ran into the fourth entry. Pointing at Reset still says it.
- **The gold tracker gets wider** than in v0.0.3-alpha, because the longest new line needs the room: 263 instead of 252 at the normal text size, 494 instead of 449 at 200%. Measured with similar fonts, not in the game. It still keeps one size in every state.

On the same day the owner approved one line about group coins in the gold tracker (proposal of `track-earnings`) and one about Reset in the XP tracker (proposal of `track-xp`). **All three are built in group 8 of this change and checked in the game in group 9.** The three changes are archived only after that.

## Assumptions to confirm

The owner has approved building the history, but was not asked about these in so many words. The plan is built on what each one recommends.

1. **A session you started before the update** stays in the tracker with its time and gold. The old version did not note place and day, so after Reset the list shows "Unknown" and the day of the Reset. Recommended. Without any day it would have no place in the list.
2. **Losing control:** the game also closes the history when you lose control of your character, for example through fear, as it does with its own windows. An open question closes with it, and nothing is deleted. Recommended. The alternative is a window that stays like the tracker, but then Escape does not close it either.
3. **Same name on two realms:** two characters with the same name look the same in the list. Recommended: accept it for now.
4. **Korean client:** only coins count there, because the game writes looted and bought items the same way. So every session you reset in that language is marked "Incomplete". Recommended, because its gold per hour is too low beside the others.
5. **Only loot still loading:** if the price of the only item you looted is still loading at Reset, the session has no gold yet and is not saved. Recommended. It takes a session of more than a minute with nothing else in it. Since group 8 the tracker then says "Not saved: nothing was counted."
6. **Deleted right after Reset:** if you delete the session you have just saved, the tracker keeps saying "Saved to the history." until the next Start. Recommended, because the line says what Reset did.
7. **Under 1 copper per hour:** neither the text at Reset nor the sentence in the history names this third reason. You learn of it only from the line after Reset, when the session is already gone. This follows from the approved texts. Recommended, because it takes hours with almost no loot.

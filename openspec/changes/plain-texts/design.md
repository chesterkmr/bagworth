## Context

See `proposal.md` for the reasons. **[texts.md](texts.md) settles every text.** This file only says how they get into the code. Nothing new of the game is used, so there is no API to confirm.

## Decisions

**1. Each text is replaced where it stands.** No new constant, no new function and no file for texts. *Rejected:* one file with all texts. It would move code for a change that only touches words.

**2. The code expressions in `texts.md` are pasted as they are.** They keep the order of every `%s` and `%d` and stay within the 120 characters that `luacheck` allows. On 2026-12-28 all 55 were put into a throwaway copy of commit 163ecdb: each old one was found once at its line, and `luacheck` had no warning.

**3. The loot window goes on measuring its notes.** `measure` in `LootWindow.lua` takes the longest of three notes, and text 27 is narrower than before. So the first two of the widths `letters` for `gigantic` in `tests/window_spacing_test.lua` become 571 and 588. They follow from the letters of that test: the note has 522.1 at 200%, the columns with 12 hours have 540, and 48 come on top. *Rejected:* a least width that keeps the 590. Nothing touches without it. No other window goes by a text that changes.

**4. The list in `tests/own_frames.lua` gets shorter, not looser.** Seven whole lines may name TradeSkillMaster. The three that go were in the tooltips of the two switches, where the credit at the end still names it.

## Risks

- A tooltip wraps at another place than expected in the game → group 3 looks at the longest ones.
- A test that looks for a part of a text is easily missed → `texts.md` lists the three known ones, and all tests run in 1.3.

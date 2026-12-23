# Lessons from what got through

Add an entry after every report from the game that our checks should have caught, once it is investigated. Give it the same four lines, and write the rule also into the file where it takes effect. "Proven" means reproduced. No names of testers or characters.

## 2026-12-23: a session missing from the history

- **Reported:** the history did not save a session of the gold tracker.
- **What it was (concluded, not proven):** Reset throws away a session under one minute or without counted loot, and nothing on the screen says so.
- **Why it got through:** the first plan of `keep-session-history` (commit `4ca8bfd`) assumed that this happens "without a message". The decision the owner confirmed no longer has these words, but the requirement "Sessions that are not saved" does. The build sheet has no state for it. Tests, reviewer and bughunter compare with the plan, so nobody asked whether the player can tell what happened.
- **Rule:** ask the owner about every silent loss, design what the player sees, and report it even where the plan accepts it. See `planner.md`, `designer.md`, `reviewer.md` and `bughunter.md` in `.claude/agents/`, and "How we work" in CLAUDE.md.

## 2026-12-23: loot of another group member

- **Reported:** the gold tracker counted loot of a party member.
- **What it was (concluded, not reproduced):** probably the player's own share of the coins, "Your share of the loot is ...", after another member had looted. Counting it is right.
- **Why it got through:** `track-earnings` has the scenarios "Group share" and "Someone else's coins", but none for both at once. The tests play single messages, and the other player in `tests/tracker_test.lua` has the player's own name. The in-game checks in a group (tasks 9.3 and 9.7 of that change) were still open at the release. Afterwards `CHANGELOG.md` told the report as a fact.
- **Rule:** plan and test the whole situation, and call a report a report until it is reproduced. See `planner.md`, "Tests" in `wow-addon-coding`, "Reports from testers" in `wow-addon-development`, "Each release" in `release.md`, and "How we work" in CLAUDE.md.

## 2026-12-23: a test that failed only on GitHub

- **Reported:** by GitHub, not from the game: `tests/xp_test.lua` failed right before `v0.0.3-alpha`.
- **What it was (proven):** the test printed exactly 0.125 with `%.2f`. One version of LuaJIT makes 0.12 of it, the one on GitHub 0.13. The addon was right.
- **Why it got through:** before the push, the tests had run with only one of the two versions.
- **Rule:** no expected value on a rounding tie. See "Tests" in `wow-addon-coding`.

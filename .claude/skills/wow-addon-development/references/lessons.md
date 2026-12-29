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

## 2026-12-25: a highlight behind the bags

- **Reported:** while pointing at a row of the bag panel, the other items in the bags do not go dark, and those of the row are hard to tell from them, whichever look is chosen. With a screenshot.
- **What it was (concluded, not yet confirmed in the game):** the overlays were shown in the right places, but behind the bag window. They were children of `UIParent`. The game raises a bag window when it opens, very likely by a number that `GetFrameLevel` does not tell.
- **Why it got through:** the stand-in was kinder than the client. `tests/highlight_test.lua` added the raise to the level that an item button tells, so the overlays seemed to lie on top. It also asked for `UIParent` as their parent and so held on to the mistake. The checks of `highlight-bag-items` in the game were still open at every release.
- **Rule:** a stand-in keeps apart what the client keeps apart, and a test checks what the player sees, not only the values that our code sets. See "Tests" and "Window" in `wow-addon-coding`.

## 2026-12-27: a row in which things touch

- **Reported:** in v0.0.13-alpha coins lie on the signs of the price row, with one price and with two, above combined and above separate bags. With two screenshots.
- **What it was (measured in both screenshots):** the client draws a sum with three coins up to 8 further right than it tells. The plate was art of the game whose clear margins change with its height, so the lower signs stuck out of it by 4 to 5. And the art of the gear stands 3 above the middle of its frame.
- **Why it got through:** the distances were planned with estimated widths. The test asked only whether the frames overlap, not what is drawn, and its money had no coins. The checks of `add-highlight-row` and `add-tsm-prices` in the game were still open at the release.
- **Rule:** measure art and coins in a screenshot before anything is lined up with them, and let a test measure every pair of neighbours as the player sees it, with numbers of its own. See "Chosen direction" and "Screenshot review" in `wow-addon-design`, and "Window" and "Tests" in `wow-addon-coding`.

## 2026-12-27: coins in our other windows

- **Reported:** by nobody. Found by calculating with the widths that were measured for the price row, when the owner asked for a design in which nothing collides.
- **What it was (worked out and reproduced with `tests/window_spacing_test.lua`, not seen in the game):** seven faults in the trackers and histories. The large number stood 5.7 too far right and at 200% 11.4, and the last coins stood out over the end of their row by 1.7. Names and digits met from about 1,000,000 gold on, the number and the time could reach the button and the word beside them in the small form, the red X lay on the amount above it, and two sentences stood 9 left of the middle.
- **Why it was left out before:** `space-price-row` measured how the client draws coins, but used it for the price row only, because "nobody has reported a fault there". The windows had the same coins and the same mistake.
- **Rule:** when a cause is found, look for every other place that has it, reported or not, and fix it there too or write down why not. See "Window" in `wow-addon-coding`.

## 2026-12-27: a tooltip whose size the game hides

- **Reported:** by nobody. Found by `bughunter` in the client's docs, and played outside the game, before `name-auction-prices` was released.
- **What it was (reproduced with a stand-in, not seen in the game):** `ns.hangTooltip` counted with the width and the height of the game's tooltip to find a place with room. The client may hide both from addons once the tooltip has shown something hidden, such as an enemy in a fight. Then pointing at a small tracker or at "Auction" would have raised an error, again every 0.2 seconds.
- **Why it got through:** the plan took both functions from the client's own code, which is allowed to count with hidden values, and says nothing of the line `SecretWhenAnchoringSecret` in their entries in the docs. `forever-api.md` already had that word for the widths of texts. The stand-in was kinder than the client again: it always told a number.
- **Rule:** read the whole entry of a function in the docs, above all each line with `Secret`, and let the stand-in hide what the client may hide. See "Look up an API before using it" in `wow-addon-development`, and "Secret values" and "Tests" in `wow-addon-coding`.

## 2026-12-28: two dungeons in one session

- **Reported:** a tracker ran in Stratholme, the player went into the next dungeon without Reset, and everything stood under Stratholme. Asked for: that Reset is offered there or comes by itself. Still missing: the version, the language and the second dungeon.
- **What it was (read in the code, not played in the game):** only the Reset button ended a session. Another dungeon was one more place in the same session, and the history names a session after the place with the most time.
- **Why it got through:** it was built as planned. `mark-dungeons` had one dungeon for each session in mind, and its tasks and the walk through the game had only one too. Nobody asked what a second one does to the first, and no test played it.
- **Rule:** play what a player does next, and not only once: the second dungeon, the second item, the second login. See "The end of a session" in `wow-addon-coding`, and step 22 of `in-game-test.md`.


## 2026-12-28: a light beam planned on something that the game takes away

- **Reported:** by nobody. Found by reading the test build of version 1.60.2, when groups 1 to 4 of `mark-gathering-nodes` were built and the next one was the second beam.
- **What it was (read in the docs of both builds, not tried in the game):** a hollow beam was to stand in the world over places where the player had gathered before. It hung on the marker of the map pin, `C_Navigation`. In the test build all six functions that it needed are marked `Environment = "SecureOnly"`, so an addon cannot call them any more. The beam would have worked until the next update at most. It had a design, a plan and a picture by then.
- **Why it got through:** research, design and plan read only the build that is live. The test build had been on the test server for ten days. And nobody had asked early what the player would learn from the hollow beam: it never knew whether anything was there.
- **Rule:** before something new of the game is planned on, read the test build too, and ask what the player learns from it that is not known yet. See "Look up an API before using it" in `wow-addon-development`.

## 2026-12-29: no beam on a vein that was never mined

- **Reported:** by the owner, on v0.0.19-alpha. The light beam came only at a kind of node that had been gathered before.
- **What it was (read in the game):** the addon took the kind of a node from the picture of the cursor. `SetUnitCursorTexture` returned true in front of a Copper Vein, and then `GetTextureFileID()` and `GetAtlas()` were nil. The second way, the numbers of what was gathered before, was all that worked.
- **Why it got through:** that the picture can be read back was reported by others and never tried. `tests/world.lua` acted it out in three forms, as if it were known. So every test passed, and the feature failed in the game. It stood as open in `forever-api.md` and in the in-game check, but nobody asked for that one line in the chat before the release.
- **Rule:** a stand-in that says what nobody has seen hides exactly the bug that matters. Mark it with "Not seen in the game", as `tests/world.lua` does. Before the first release of something new, write one `/run` line for the chat for each such stand-in that the feature stands on, and ask the owner for the answers. See "Tests" in `wow-addon-coding`, and "Each release" in `release.md`.
- **How the next change answers it (`add-skill-to-beam`):** what works in the game is drawn first, the beam with its name and its color. Everything new comes after it, each part in a `pcall` of its own, so a call that answers in another way than expected costs only that part. The tests play each such call in four ways, as the docs say, with nothing, with a hidden value and with an error, and compare the beam part for part with that of a world without the new. And the looks in the game begin with "the beam is still there" and have a `/run` line for each answer that the chat can show, the skill, the camera, GatherMate2 and the corners of the map, so that one line tells what is wrong. Do it like this whenever something new is added to a thing that works. See "Globals and files" and "Tests" in `wow-addon-coding`.

# Texts for the project's docs

Ready to copy, for tasks 3.1 and 3.2. They need no code, so both can also be done right away, together with this plan.

## `openspec/open-points.md`

**Under "What comes next", after point 14:**

15. **Another dungeon begins a new session,** change `split-sessions-at-dungeons`. The owner ordered it on 2026-12-28, after a test in the game: "We just faced bug, tested entered next dungeon without resets and all coupled in to stratholme stats, we need to offer reset or reset automatically once dungeon is entered while tracker did run". The cause is confirmed by reading the code: only the Reset button ended a session. Researched, designed and planned on that day. In short: with at least one minute counted, another dungeon or raid saves the session as Reset does and starts a new one, for each tracker on its own and without a question. The same dungeon again never does, because a walk back after a death and a fresh copy look the same. A paused tracker says "Start" there and does it at the click. One line in the chat and one in the tracker say what happened.
   - **What the owner left open** was "offer or automatic". Everything else is settled by us (27 assumptions there). The main one: the first dungeon after the open world begins a new session too, although `researcher` recommended the opposite.
   - **Still missing from the tester:** version, language and the second dungeon.
   - Not known until the first look in the game: whether the game names the new dungeon at once. So the place is asked again after one and three seconds.

**Under "Ideas, planned roughly", in the second of the three looks,** in place of "and the place matters for both histories today": "and the place matters for both histories and for `split-sessions-at-dungeons`, which asks it again after one and three seconds".

**Under "Known small bugs, accepted", at "`/reload` within three seconds after login",** one more sentence: "The same goes for the line about a session that was saved at a dungeon, if `/reload` comes within three seconds of the door."

**Under "Defaults the owner has not confirmed", at the end:**

- `split-sessions-at-dungeons`, "Assumptions to confirm": 27, and with them the design in `mockup.html` and `build-sheet.md`. Settled without asking, for the same reason. Numbers 1 to 20 are what the player loses or is not told. The main ones: there is no common sum any more for an evening through several dungeons, no switch and no way back (1). The first dungeon after the open world begins a new session too (2). A second run of the same dungeon stays in the same session (4). Every dungeon takes one of the 20 places for loot lists (5). A session with nothing counted is dropped, and only the tracker says so, for five minutes (6).

**Under "Archiving",** in the first paragraph: `save-unpriced-sessions` as the twentieth, "and `split-sessions-at-dungeons` as the twenty-first and last", and "By the last of them all twenty-one were archived in this order in a throwaway copy on 2026-12-28, and the result was valid in strict mode." After the table of `save-unpriced-sessions`, before "By hand after archiving":

**With a version that holds `split-sessions-at-dungeons`** no older check becomes void. Two of `mark-dungeons` have to be read with the new rule. 5.2: press Start less than a minute before going in, or inside. 5.3: the longer time outside has to come after the dungeon. The decisions that it replaces are in its proposal.

## `openspec/changes/count-dungeon-runs/proposal.md`

| Where | Today | Then |
|---|---|---|
| "The rules for runs", the last point | "Only dungeons. No raids, no battlegrounds, and nothing counts while the tracker is paused. But a reset is noticed during a pause too, or two runs would become one." | The same, and after it: "**Another dungeon ends the session and begins a new one** (`split-sessions-at-dungeons`), so the runs of a session are all of one dungeon. The run that goes on at that door ends with its session." |
| "What it needs from the game", the row "The place can be old for up to three seconds" | "`Zones.lua` reads only at the event, so a run could begin at the wrong place. It has to look again a moment later" | "With `split-sessions-at-dungeons` both trackers ask again after one and three seconds, so a run can begin up to three seconds late" |
| "What is saved", the first point, at its end | | "The session knows its last dungeon already, in its field `dungeon`. That does not tell runs apart" |
| "Together with other changes", the second point | "Reading the place a second time also helps the places in both histories. It could be a small fix of its own, before this." | "**`split-sessions-at-dungeons` comes first.** It brings the second reading of the place, the last dungeon of a session and the function that saves a session without Reset. Its rule is the same as here: one run never becomes two." |
| "Not part of this change" | "starting a session by itself" | "starting a session when none runs" |
| "Assumptions to confirm", number 2 | "If you visit two dungeons in turn, each has its own runs and its own average." | "If you visit two dungeons in turn, each has its own session, with its own runs and its own average. Only a session from before that update can hold two." |

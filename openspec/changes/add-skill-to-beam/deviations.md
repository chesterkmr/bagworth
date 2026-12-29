# What the building changed

Written by `coder` on 2026-12-29. `planner` works it into the plan, `designer` the points about the sheet. Then this file goes. "Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md).

## Group 1, the skill line

1. **Decision 2, the order of `look`.** The beam is drawn first, as v0.0.20-alpha drew it, with its name and its color. Only then comes the skill, `ns.drawSkill(line, isTooHard, pointColor)` in `Beams.lua`, together with the question for it in one `pcall`. The player sees both in the same frame. So neither the question nor the drawing of the second line can cost the beam. If something in there fails, `ns.drawFullBeam` draws the beam once more and so takes away what is half done. The order is now: node, professions and plate, beam, skill, refusal.
2. **Decision 4, "or nil if one of them is missing, hidden or no whole number"** holds for all four, and an error counts as in decision 2: no skill line until the next login or `/reload`, and the game hears of the error once. `ns.getSkill` returns a table: `name`, `rank`, `total` (with the bonus) and `isAtMaximum`.
3. **Decision 5, "`createLabel` gets a second text and the small arrow".** They are made at the first beam that has a skill line, with the lock, and not with the beam: an error in them would otherwise cost the beam.
4. **Decision 6, the mouse.** A refusal also does not count if the name of the node is hidden and the mouse is on something, or if the name under the mouse is hidden. It counts if the mouse is on nothing, because then it was the Interact Key.
5. **Sheet, "Longest line 235 wide with its ends, 470 at 200%".** The ends of the strip are 18 at every Text Size, as in v0.0.20-alpha, so that a beam without a skill line looks as before. At 200% the longest line is about 434 wide.

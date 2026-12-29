# What the building changed

Written by `coder` on 2026-12-29. `planner` works it into the plan, `designer` the points about the sheet. Then this file goes. "Decision" is one in [design.md](design.md), "sheet" is [build-sheet.md](build-sheet.md).

## Group 1, the skill line

1. **Decision 2, the order of `look`.** The beam is drawn first, as v0.0.20-alpha drew it, with its name and its color. Only then comes the skill, `ns.drawSkill(line, isTooHard, pointColor)` in `Beams.lua`, together with the question for it in one `pcall`. The player sees both in the same frame. So neither the question nor the drawing of the second line can cost the beam. If something in there fails, `ns.drawFullBeam` draws the beam once more and so takes away what is half done. The order is now: node, professions and plate, beam, skill, refusal.
2. **Decision 4, "or nil if one of them is missing, hidden or no whole number"** holds for all four, and an error counts as in decision 2: no skill line until the next login or `/reload`, and the game hears of the error once. `ns.getSkill` returns a table: `name`, `rank`, `total` (with the bonus) and `isAtMaximum`.
3. **Decision 5, "`createLabel` gets a second text and the small arrow".** They are made at the first beam that has a skill line, with the lock, and not with the beam: an error in them would otherwise cost the beam.
4. **Decision 6, the mouse.** A refusal also does not count if the name of the node is hidden and the mouse is on something, or if the name under the mouse is hidden. It counts if the mouse is on nothing, because then it was the Interact Key.
5. **Sheet, "Longest line 235 wide with its ends, 470 at 200%".** The ends of the strip are 18 at every Text Size, as in v0.0.20-alpha, so that a beam without a skill line looks as before. At 200% the longest line is about 434 wide.

## Group 2, the color

6. **Decision 7, "`ns.getBeamColor()` returns the key, red, green and blue".** It returns the key alone. The parts, and whether they are close to gray, come from `ns.readBeamColor(key)`, because the page needs those of all six squares. The colors with their names are the list `ns.BEAM_COLORS` in `Beams.lua`. `ns.noteBeamColor()` returns a function that brings back what is chosen now, for Cancel.
7. **Decision 7, `ns.fitColor`.** It runs when a color is picked, not again when it is read. Otherwise the rounding to six digits could change it a little each time. A color that is only a little blue, such as (0, 0, .2), is close to gray once it is light enough, and then the note is there.
8. **Decision 8.** By its code the palette tells its first color while it opens. So a click on the last square chooses the player's own color at once, or makes the present color the own one if there is none. Cancel takes both back. If the palette raises an error, that counts as Cancel. If it tells something that is no color, nothing changes.
9. **Decision 9.** `ns.createFullSample` and `ns.createRaysSample` return a second value, the function that paints them. They have no color before its first call.
10. **Decision 19, "tick and white edge stay", and the sheet.** While the row is gray, the edge of the chosen square is gray too (.54), as the mockup draws it: a white one would be the brightest thing in a row that cannot be used. The mockup also has a thin black line between edge and color, so from outside to inside a square is 24, 20 and 18.
11. **Sheet, "a tooltip with its name".** It stands above the square (`ANCHOR_TOP`), and the row is lit meanwhile, as with every other part of a row. The names can be read while the row is gray.

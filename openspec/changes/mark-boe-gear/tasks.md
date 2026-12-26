"Decision" is a decision in `design.md`, "sheet" is [build-sheet.md](build-sheet.md), "R" is [research.md](research.md). Names in quotes are scenarios of the specs, unless "sheet" stands before them. "All checks" are `luacheck .` and every test in `tests/`. New names of the game go into `.luacheckrc` in the task that first uses them.

**Order.** Groups 1 and 2 are one coder run each. Each ends with an addon that works and with all checks passing, and neither waits for a check in the game. They belong into one version: after group 1 the marks are in the bags, and nothing explains them yet.

| Group | Needs | What the player has after it |
|---|---|---|
| 1 Marks in the bags | nothing | "BoE" and the lock on weapons and armor |
| 2 Options page and documentation | 1 | both explained in the tooltip of "Item signs" and in README, both in the preview |
| 3 Checks in the game | 2. Only 3.1 can be done at any time | |

## 1. Marks in the bags

Files: `Bags.lua`, `Signs.lua`, `tests/own_frames.lua`, `tests/bags_test.lua`, `tests/signs_test.lua`, `tests/options_test.lua`.

- [x] 1.1 `count` in what `ns.readSlot` returns (decision 1), with its comment. Verify all checks pass, and `tests/bags_test.lua` expects it in every slot, once above 1, and the questions to the game are the same as before
- [x] 1.2 The parts of a mark in `ns.createSign`, `ns.placeSign` and `ns.drawSign`, which gets the mark as its last value (decisions 4 and 5). `NumberFontNormal` in `standIns.addFonts`. Verify all checks pass, the preview on the options page has no mark yet, and `tests/signs_test.lua` covers:
  - every number of sheet "The two marks": size, place on the slot, layer, art, font, color, and that the word has no size of its own
  - both marks bright and dark (sheet, "Every state"), and no mark if the last value is missing
  - each of the three, none, `"boe"` and `"bound"`, after each other one, bright after dark and dark after bright, with nothing left over from the one before
  - that the four pictures of the sign and its 16 by 16 are as before
- [x] 1.3 Which piece gets which mark (decisions 2 and 3), only in the redraw. Verify all checks pass, and `tests/signs_test.lua` covers:
  - all scenarios of "Bound or not, on weapons and armor", with every row of the table in decision 3, and an unbound piece with each of the bind types 0, 1, 3 and 4
  - "Worn once", "Two swords change places", "A potion takes the place"
  - "Not told yet", with the event inside the call and later, and "Bound, and not told yet". An answer without success, and none at all: the sign stays without a mark. In each case no redraw follows without end
  - "Search", "Pointing at a row" and "Switched off", the last one also with a piece whose bind type gets known while the signs are off
  - "Click on the mark" as far as a test can: nothing of a mark takes the mouse or has a script, and the test still stops at a written field, a hook, a script or a new frame on or in a window or slot of the game
  - the bags closed, reopened, and switched between combined and separate: no mark stays where no piece is
- [x] 1.4 The work of a redraw (decision 9). Verify `tests/signs_test.lua` counts with 128 filled slots: one question more for each unbound single piece of gear, none more for bound gear and for a stack, no new frame or picture at the second redraw, and still three questions for the tooltip of an unbound sword. And `grep -n "HookScript\|SetScript\|EnableMouse" Signs.lua` finds only the event frame

## 2. Options page and documentation

Files: `Signs.lua`, `Options.lua`, `.luacheckrc`, `tests/own_frames.lua`, `tests/options_test.lua`, README.md, CHANGELOG.md, `.claude/skills/`, `openspec/open-points.md`. No file is added, so CLAUDE.md stays as it is.

- [x] 2.1 The two lines at the end of `ns.getSignLegend()` and both marks in the preview (decisions 6 to 8; sheet, "Options page"). **Without "On weapons and armor:",** although sheet and mockup have it: decision 6 says why. Verify all checks pass, and `tests/options_test.lua` covers:
  - the exact text of the tooltip with the lock 11 by 14, in English and with words of another language ("What a sign means", "Another language")
  - "Signs in the preview": the fourth slot with "BoE", the sixth with the sword, its picture and the lock, no mark in the others, and the watch still in the row under Text Size
  - both marks gone and back with the switch and with Defaults
- [x] 2.2 README.md. Verify it says, in player language and without a word on what was tried in the game:
  - in "Signs on your items": what "BoE" and the lock mean, and every assumption from 1 to 13 of `proposal.md` that a player can notice. Above all that a lock does not keep a vendor from buying, that no mark tells whether the group can still get a piece, and that only weapons and armor have marks
  - the lines there about cosmetic items and Simple Item Level, brought up to date
  - under "Settings", that the switch is for signs and marks together
  - under "Testing in the game", in the step about the signs: a "BoE" piece has the word, and the lock once it was worn, and the tooltip of the switch ends with two lines about them
- [x] 2.3 CHANGELOG.md: a new section at the top, `## v0.0.10-alpha (unreleased)`, for players, in short sentences: what the two marks mean, on what they are and on what not, that a lock does not keep a vendor from buying, that no mark tells whether the group can still get a piece, that the marks come with the switch "Item signs" and cannot be switched off alone, and that `/reload` is enough after v0.0.9-alpha, while older versions need a complete restart. **No remark that something has or has not been tried in the game.** Verify the released sections are unchanged
- [x] 2.4 Skills. Verify each new name of the game in the Lua files is in `forever-api.md` with a source, and:
  - `forever-api.md`: all values of `Enum.ItemBind` and which of them gear has; that `isBound` is never nil and is true at once after taking off a piece, with its source; the font, the lock, the file of the sword and the two texts. Under "Not confirmed": that a piece that binds when equipped reads `false` and 2, and `true` after it was worn; that enchanting it in the bag sends `BAG_UPDATE`; that fresh boss loot reads as bound. Each with its check in group 3
  - `wow-addon-design`, "Chosen direction": one entry for the marks with the build sheet: a white word for what the player looks for, a quiet lock without a ring for the rest, in the place and font of the stack number, nothing where there is nothing to say. "Only the check is light" goes on to hold for signs. `ui-templates.md`, "Options page": the tooltip of "Item signs" has no room for another line at an interface scale of 100%
  - `wow-addon-coding`: `ns.drawSign` with its last value; that `isBound` is asked at every drawing and never stored; that `Signs.lua` asks for the bind type, only for unbound single gear, and that such an item counts as loading although its sign is there
  - `wow-addon-development`: the line about the signs in the smoke test, with a "BoE" piece before and after wearing it
- [x] 2.5 `openspec/open-points.md`: the point of this change under "What comes next" says that it is built; its row in the table of open checks and the new sum; its 20 assumptions under "Defaults the owner has not confirmed", of which 1 to 13 are what the player loses or is not told; under "Archiving" that this change is the thirteenth and last, and which three checks of `mark-item-types` have to be read with the new rule (`proposal.md`, "Order of archiving"). Verify the numbers with `grep -c "^- \[ \]"` on each `tasks.md`
- [x] 2.6 Verify `openspec validate --all --strict` passes and all checks pass

## 3. In-game checks by the owner

Every point of sheet "To look at in the game" and of R "Not confirmed" that matters here is in this group, except the bank addon. What to do if one fails stands in the sheet and under "Risks" in `design.md`.

- [ ] 3.1 **Owner, whenever it suits, also with v0.0.9-alpha:** put a piece into your bags whose tooltip says "Binds when equipped", and paste this line into the chat. Then wear the piece, take it off, and paste the line again. Send what it writes both times. It holds no character names

  `/run for b=0,4 do for s=1,C_Container.GetContainerNumSlots(b) do local i=C_Container.GetContainerItemInfo(b,s) if i then local t=select(14,C_Item.GetItemInfo(i.hyperlink)) if t==2 or i.isBound then print(i.hyperlink,i.isBound,t) end end end end`

  Expected: the piece with "false 2" before and "true 2" after. Everything else in the list has "true" and is something that is bound to you. **Seen in part on 2026-12-26:** a screenshot of v0.0.10-alpha shows a piece with "BoE", and the code writes that only for "false 2". So the first half follows from it, without the line in the chat. **Left:** the same after wearing the piece
- [ ] 3.2 **Owner:** open the bags, combined and separate. Weapons and armor that you have not worn and that bind when equipped have "BoE", everything soulbound has the lock, and what never binds has nothing. "BoE" is as high as the number of a stack beside it and stands on the same line, and it does not touch the round sign. The lock is clear, not rough. Send a screenshot of each at your usual scale. **Seen in part on 2026-12-26:** the owner sent a screenshot of v0.0.10-alpha with combined bags and said "looks good". One piece has "BoE", two have the lock, three white ones have no mark, and a stack has only its number. The word is as high as the stack numbers beside it, stands on their line and does not touch the round sign. The lock is clear. No difference from the sheet was found. The tooltips of these pieces are not in it, so it does not show that each has the right mark. **Left:** separate bags
- [ ] 3.3 **Owner:** wear a "BoE" piece and take it off: it has the lock, without closing the bags. Move it, and let two pieces change places: each keeps its own mark. Log in and open the bags at once: a missing "BoE" comes by itself. If you have a cheap "BoE" piece that may get bound, enchant it in your bags: does "BoE" become the lock at once? And if you get a piece from a boss in a group: does it have the lock at once, while its tooltip still offers to trade it?
- [ ] 3.4 **Owner:** type into the search field, open the bank, and point at a row of the bag panel: "BoE" gets as dark as the number of a stack, and the lock as dark as its sign. All are bright again afterwards
- [ ] 3.5 **Owner:** turn on `/console taintLog 1` and type `/reload`. In a fight, equip and drag weapons by clicking exactly on "BoE" and on a lock. There is no error and no line about a blocked action
- [ ] 3.6 **Owner:** set the size of the game's interface to 100% and point at "Item signs" on the options page: the tooltip ends with the lock and "Soulbound", and with "BoE: Binds when equipped", and its lower edge leaves the box free. In the preview the helmet has "BoE" and the blue sword the lock. Switch it off and on beside open bags: the marks go and come with the signs
- [ ] 3.7 **Owner, the time it takes:** do check 8.6 of `mark-item-types` with this version, with many weapons and pieces of armor in the bags. It holds for both: 2.00 or less, and 10.00 or less for the first opening. **One more look, asked for by `bughunter`:** log in, type `/etrace` and open the bags at once. `GET_ITEM_INFO_RECEIVED` stops after a few seconds and does not go on for the same item. The reason: if the game reported success for an item again and again without knowing it, the signs would be drawn anew in every frame. No source says that the client does that, and the bag panel and the signs of v0.0.9-alpha would do the same
- [ ] 3.8 **Owner:** run the accessibility check of the `wow-addon-design` skill on bags and options page. If you know someone who is colorblind, ask them whether they can tell "BoE", lock and nothing apart. The designer compares the screenshots with `mockup.html` and the sheet, apart from the line that decision 6 leaves out, and each difference is fixed or accepted by the owner

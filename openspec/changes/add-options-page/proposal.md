## Why

Baggregate has no settings. The panel opens with every bag, both trackers are always there, and the only way to larger text is the game's own setting, which changes the text of the whole interface. A player who wants one part of the addon and not another has no choice but to live with all of it.

## What Changes

- A page **Baggregate** in the game's options, under AddOns, with six settings: Open with the bags, Item highlight, Gold tracker, XP tracker, Text Size, and a button Reset Position. Two small previews show the highlight and the text size.
- Three more ways to that page: `/baggregate options`, the new last entry in Filter, and a right-click on the entry at the minimap. In a fight the chat says that it cannot be opened.
- **A right-click at the minimap no longer opens the XP tracker.** It always opens the options. A click opens the gold tracker, the XP tracker if gold is switched off, and the bag panel if both are.
- A tracker can be switched off for a character: no button, no window, no counting, no line in the chat, nothing about it at the minimap. Its session is paused and kept.
- Text Size sets the text of our windows alone, instead of the game's Text Scale.
- Reset Position and Defaults ask first.
- **Nothing changes for a player who touches no setting,** apart from the right-click and the new entry in Filter.

Not part of this change:
- TradeSkillMaster or any other addon, and the gray switch for a missing one.
- Pulsing or other motion in the highlight, a window size, transparency, a lock.
- Finding our settings in the search of the game's options.
- An option for the entry at the minimap, for the line in the chat, for the sounds, or for Reset in the trackers.
- Settings for each character apart from the two trackers, profiles, and copying settings.
- Our text size in tooltips and in the boxes that ask. They keep the game's size, as today.

**Builds on `minimize-trackers`,** which is built and released with v0.0.5-alpha.

## Capabilities

### New Capabilities
- `options-page`: the page, the ways to it, what each setting does, both previews, switching a tracker off, the notes beside its switch, Reset Position and Defaults

### Modified Capabilities
- `bag-value`: the panel opens with the bags only while that is switched on
- `bag-highlight`: the look can be chosen, and Off
- `tracker-windows`: the clicks and the content of the entry at the minimap, and no chat line for a tracker that is off

## Order of archiving

None of these capabilities exists in `openspec/specs/` yet. Each comes from an older change that waits for the owner's checks in the game. The order is `show-bag-value`, `highlight-bag-items`, `track-earnings`, `keep-session-history`, `track-xp`, `move-bag-panel`, `minimize-trackers`, and **this change last.**

- The older changes stay as they were approved. Each requirement changed here replaces the whole older one, in its newest wording: "Opens and closes with the bags" from `show-bag-value`, two from `highlight-bag-items`, two from `minimize-trackers`.
- All eight were archived in this order in a throwaway copy. Every step went through, and the result is valid in strict mode.
- **Before the last step, 7.6 of `minimize-trackers` has to be read with the new rule:** it says that a right-click at the minimap opens the XP tracker. If that check is done with a version that holds this change, archive all eight together, in this order.

## Impact

- Two new files: `Options.lua` with the page, `Fonts.xml` with the five fonts of our windows. `UI.lua`, `Tracker.lua`, `XP.lua`, `History.lua`, `Baggregate.toc`, `.luacheckrc` and the tests change. Nothing changes in what is counted or in the history.
- `BaggregateDB` gets three more fields, the two window tables in `BaggregateCharacterDB` one each. All are missing until the player chooses something. v0.0.5-alpha ignores them, so going back and forward again loses nothing.
- README.md, CHANGELOG.md, three skills, and the list of files in CLAUDE.md.

## Decided by the owner on 2026-12-24

The design, together with [mockup.html](mockup.html) and [build-sheet.md](build-sheet.md), in these words:

1. "It is a page called Baggregate in the game's options under AddOns. You also get there with /baggregate options or the new last entry in Filter."
2. "The search in the game's options won't find our settings, and in a fight the page can't be opened: the chat says so."
3. "Open with the bags, item highlight and text size count for all your characters. The two tracker switches count for the character you are playing."
4. "With "Open with the bags" off, you open the panel with /baggregate. It still closes with the bags."
5. "Highlight: Glow (as today), Strong glow, White frame, Only darken the rest, Off. With Off, the note about counted items in closed bags is gone too."
6. "A tracker switched off loses its button, window, counting and chat line. Its session is paused and kept, and nothing is counted for the time in between. With gold off, the history can't be opened."
7. "Our text size replaces the game's Text Scale in our windows. The options page itself doesn't grow with it."
8. "Two small previews show the highlight and the text size."
9. At the minimap: "Right-click: always settings". Click: the gold tracker, with gold off the XP tracker, with both off the bag panel.
10. "Reset Position moves the bag panel, both trackers and the history back to where they stood at first. The places you chose are lost." and "Defaults sets everything on the page back: panel, highlight, text size, and the tracker switches of this character. Filter, window places, sessions and history stay." Both ask first.
11. No pulsing, no window size. A missing addon such as TradeSkillMaster gets a gray switch with the reason, in a later change.

## What the player loses or is not told

It follows from the decisions above. Here in full, because nothing in the game says it.

- **With both trackers on, the minimap no longer opens the XP tracker.** Its button on the bag panel and `/baggregate xp` do. Only the green line in the tooltip and the release text tell.
- **What you loot or gain while a tracker is off is never added later.** On the screen only the missing button shows that it is off.
- **A paused session of a tracker that is off is mentioned only on the page.** No line in the chat reminds you of it.
- **A tracker that is switched on again does not count until you press Resume.** If its window was closed, only the page says so, and the line in the chat after the next login.
- **XP that waits for the name of its source when you switch the XP tracker off counts as Other,** as it does with Pause. An item looted before you switch the gold tracker off still counts when its price arrives.
- **With gold off, the history cannot be opened or cleaned up.** It is kept.
- **With the highlight Off, nothing says any more that counted items lie in closed bags.**
- **Reset Position cannot be undone.** The bag panel moves for all your characters, trackers and history for this one.
- **"All Settings" on any page of the game's options resets our page too, without naming Baggregate.** The game asks only once, for everything.
- **Closing the game's options also closes the bags, the bag panel and the history.** If nothing else was open, the game's menu appears. The game does so after every page of its options.
- **In a fight the page should still open through the game's own menu.** Only our three ways are blocked. Concluded from the game's source and checked in 5.4.

## Decided by the owner on 2026-12-25

**"Yes, but build later": the plan is approved, and nothing is built until the owner says so.**

Agreed to in these words:

1. "Closing the game's options also closes your bags, the bag panel and the history. If nothing was open, the game's menu appears. The game does this after every options page, and we don't work against it."
2. ""All Settings" in the game's own Defaults question resets our page too, without naming Baggregate."
3. "What you loot or gain in XP while a tracker is off is never added later. Its paused session is mentioned only on the settings page."
4. "Switching a tracker on again, or pressing Defaults, opens its window at once if it was open before, still paused." The other open windows stay where they are.
5. "Reset Position moves the bag panel for all your characters, but the trackers and the history only for the one you are playing."
6. "Tooltips and question boxes keep the game's text size."
7. "In a fight the page should still open through the game's own menu. Only our three ways are blocked."
8. "It goes out as v0.0.6-alpha." The release is not a task here.
9. A tracker switched on again whose session is still paused: "Should the settings page say so?" "Yes, beside the switch". "Your session is paused." stands there for every tracker that is on and has a paused session, whatever paused it.
10. With "Open with the bags" off, the X of a tracker and the line in the chat after login still say "Open the window again with Gold on the bag panel.", and not that you first have to open that panel with /baggregate: "Keep the words".
11. The list of files in CLAUDE.md: "Yes, update the list", with the lines in task 4.4.

## Chosen in the plan

Too small to ask, and easy to change:

- Reset Position puts the open windows in a row as at a first opening: gold tracker, XP tracker, history. Closed ones find their place when you open them.
- A saved setting that the addon does not understand, for example from a later version, counts as the default and is not deleted.
- For an XP session that has stopped at the highest level the page says nothing beside the switch, like the chat line: Resume does nothing there.

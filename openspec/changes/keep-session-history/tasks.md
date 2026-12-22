## 1. Saving

- [ ] 1.1 Add the function that turns a session into a history entry to `Earnings.lua` and extend `tests/earnings_test.lua`, and verify the test covers: 59 and 60 seconds, no loot, a paused session, a session marked incomplete, an item still waiting for its price, and a session without zone and start time
- [ ] 1.2 Store zone and start time in the session when Start is pressed, and verify by reading the code that Pause, Resume and a reload do not change them
- [ ] 1.3 On Reset, save the entry to `BaggregateDB.history`, sort, then clear the session, and verify `luacheck .` and all tests pass and that saving comes before clearing

## 2. Look of the window

Can be done at any time before group 3.

- [ ] 2.1 **Designer:** make `mockup.html` and `build-sheet.md` in this folder for the history window and the "History" button in the tracker window, and verify they follow "Chosen direction" in the `wow-addon-design` skill, use the game's own art, and show every part and state in the design's "What the window shows"
- [ ] 2.2 **Owner:** look at the mockup and approve it, and verify the build sheet names the date of the approval. If it contradicts this plan, correct the plan with `/opsx:update` before group 3

## 3. History window

- [ ] 3.1 Add `History.lua` to the TOC with the window, the scroll list and the message for an empty history as in `build-sheet.md`, and verify `luacheck .` and all tests pass and every template, font, texture, size and color is the one the build sheet names
- [ ] 3.2 Fill the entries as in `build-sheet.md`, with the note on incomplete sessions, and verify gold per hour comes from the same function as in the tracker
- [ ] 3.3 Add the Delete button, and verify by reading the code that it removes the entry itself and not a list position
- [ ] 3.4 Add the "History" button to the tracker window and refresh an open history after a Reset, and verify the button opens and closes the window

## 4. Documentation

- [ ] 4.1 Add `History.lua` to the file lists in CLAUDE.md and the `wow-addon-coding` skill, and the newly used WoW names to `forever-api.md`, and verify each name has a source and the build number
- [ ] 4.2 Describe the history in README.md, including what is not saved, and verify the text matches the spec

## 5. In-game checks by the owner

- [ ] 5.1 Reset a session of more than a minute with loot, and verify the entry shows the start zone, today's date, the length and the rate the tracker showed
- [ ] 5.2 Reset a session under one minute and one without loot, and verify neither appears
- [ ] 5.3 Start in one zone and reset in another, and verify the entry shows the first
- [ ] 5.4 Save a session with a second character, and verify both characters see both entries with the right names
- [ ] 5.5 Delete an entry from the middle, `/reload`, and verify only that one is gone
- [ ] 5.6 Save enough sessions to scroll, and verify the list scrolls to the oldest and entries are not mixed up while scrolling
- [ ] 5.7 Press Escape with both windows open, and verify only the history closes
- [ ] 5.8 Run the accessibility check in the `wow-addon-design` skill on the history window, including the longest zone name you can find, and verify every point
- [ ] 5.9 Send a screenshot of the history window beside the tracker window. The designer compares it with `mockup.html` and `build-sheet.md`. Verify the designer reports a match, or that each difference is fixed or accepted by the owner

## 1. Saving

- [ ] 1.1 Add the function that turns a session into a history entry to `Earnings.lua` and extend `tests/earnings_test.lua`, and verify the test covers: 59 and 60 seconds, no loot, a paused session, a session marked incomplete, an item still waiting for its price, and a session without zone and start time
- [ ] 1.2 Store zone and start time in the session when Start is pressed, and verify by reading the code that Pause, Resume and a reload do not change them
- [ ] 1.3 On Reset, save the entry to `BaggregateDB.history`, sort, then clear the session, and verify `luacheck .` and all tests pass and that saving comes before clearing

## 2. History window

- [ ] 2.1 Add `History.lua` to the TOC with the window, the scroll list and the message for an empty history, and verify `luacheck .` and all tests pass
- [ ] 2.2 Fill the entries as in the design's layout, with the note on incomplete sessions, and verify gold per hour comes from the same function as in the tracker
- [ ] 2.3 Add the Delete button, and verify by reading the code that it removes the entry itself and not a list position
- [ ] 2.4 Add the "History" button to the tracker window and refresh an open history after a Reset, and verify the button opens and closes the window

## 3. Documentation

- [ ] 3.1 Add `History.lua` to the file lists in CLAUDE.md and the `wow-addon-coding` skill, and the newly used WoW names to `forever-api.md`, and verify each name has a source and the build number
- [ ] 3.2 Describe the history in README.md, including what is not saved, and verify the text matches the spec

## 4. In-game checks by the owner

- [ ] 4.1 Reset a session of more than a minute with loot, and verify the entry shows the start zone, today's date, the length and the rate the tracker showed
- [ ] 4.2 Reset a session under one minute and one without loot, and verify neither appears
- [ ] 4.3 Start in one zone and reset in another, and verify the entry shows the first
- [ ] 4.4 Save a session with a second character, and verify both characters see both entries with the right names
- [ ] 4.5 Delete an entry from the middle, `/reload`, and verify only that one is gone
- [ ] 4.6 Save enough sessions to scroll, and verify the list scrolls to the oldest and entries are not mixed up while scrolling
- [ ] 4.7 Press Escape with both windows open, and verify only the history closes
- [ ] 4.8 Run the accessibility check in the `wow-addon-design` skill on the history window, including the longest zone name you can find, and verify every point

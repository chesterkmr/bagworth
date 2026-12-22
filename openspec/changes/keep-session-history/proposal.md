## Why

Gold per hour is only useful when it can be compared: this place against that one, today against last week. The tracker forgets a session as soon as it is reset.

## What Changes

- Reset first saves the finished session and then clears it.
- A history window lists all saved sessions with date, zone, length, gold per hour and character, newest first.
- Sessions shorter than one minute or without loot are not saved.
- Every entry can be deleted.

Not part of this change: averages and comparisons, filters, sorting by column, exporting, notes on a session, auction prices.

**Depends on `track-earnings`**, which must be built first: this change needs its session and its Reset button. That change's rules for Reset stay as they are. This change adds one: save before clearing.

## Capabilities

### New Capabilities
- `session-history`: keeps finished farming sessions and lists them with date, zone, length and gold per hour

### Modified Capabilities

## Impact

- One new Lua file, `History.lua`, for the window. The rule for what is saved goes into `Earnings.lua` and its test.
- How the window looks is not settled yet, only that it looks like a part of the game's own interface. The designer makes a mockup, and the owner approves it before the window is built.
- The account-wide saved data grows by one small entry per session. Nothing is removed automatically.

## Assumptions to confirm

These were chosen to fill gaps. The owner has not confirmed them.

1. The history is one list for the whole account, and each entry names its character.
2. The zone is the one where Start was pressed, and the date is the day Start was pressed. The list is sorted by that moment.
3. The history opens from a "History" button in the tracker window. There is no command for it.
4. "Without loot" means that nothing with a value was counted. A session with only worthless items is not saved.
5. When Reset does not save a session because it is too short or empty, it clears it without a message.
6. Delete removes the entry at once, without asking.
7. An incomplete session is saved with its mark. A session whose last item prices had not arrived yet is saved without those items and is marked as well.
8. There is no limit on the number of entries.
9. A session that is never reset is never saved. It stays in the tracker.

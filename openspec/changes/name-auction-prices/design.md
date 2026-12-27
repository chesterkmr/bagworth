## Context

See `proposal.md` for the reasons. **How everything looks and what it says is settled in [build-sheet.md](build-sheet.md) ("the sheet") and [mockup.html](mockup.html).** The sheet wins, except for the points in "Where this makes the sheet exact". This file does not repeat its texts and numbers. What the terms say is in [research.md](research.md).

What there is today: the label "TSM" stands in the code twice, as `ns.TSM` in `UI.lua` and in `getPriceNames` of `PriceRow.lua`, "No price" too, and four files have sentences or names with "TSM" in them. `ns.addTooltip` in `UI.lua` gives a frame a tooltip that follows changes every 0.2 seconds, `ns.hangTooltip` hangs it below or above a tracker, before a line is written and so without knowing its height. The rows of the list of loot already take the mouse without clicks (`EnableMouseMotion`), so that a drag that begins on them moves the window.

**Sources.** UI/ = `Interface/AddOns/` of the client's source, branch `forever`, build 1.60.1.71619, looked up again for this plan on 2026-12-27.

**Words.** An *area* is a frame of ours without a picture of its own that answers to pointing at "Auction". The *credit* is "Pricing data from TradeSkillMaster" and "tradeskillmaster.com".

## Goals / Non-Goals

**Goals:**
- Each word and sentence stands in the code once.
- One function makes every area. The files only say where it is and which sentences belong to it.
- Nothing that counts, asks or saves is touched.

**Non-Goals:**
- A new way for tooltips that are not named in the sheet: the X, the arrow, Reset, the coin at the bags, the rows of both histories and of the list, and `explainNoHighlight` of the price row stay as they are.
- New names for what really holds TSM's answers: `TSM.lua`, `ns.getTSMState`, `ns.addTSMPrices`, `ns.isTSMOn`, `ns.switchTSM`, `ns.isTrackerTSMOn`, `ns.switchTrackerTSM`, the fields `hasTSM`, `tsmPrice`, `tsmTotal` and `tsmValue`, and the saved `tsmPrices` and `trackerTSM`.

## Decisions

### Words

**1. The words stand in `UI.lua`,** beside the other texts that several files show:

| Name | Holds | Who shows it |
|---|---|---|
| `ns.AUCTION`, in place of `ns.TSM` | "Auction" | Row, tracker, list |
| `ns.NO_PRICE`, in place of `NO_TSM_PRICE` and `NO_PRICE` | "No price" | Row, list |
| `ns.SECOND_MISSED`, as today | "Auction prices were off for some loot." | Tracker, list, history |
| `ns.CREDIT` | The two lines, as a list | Every tooltip here, both pages |
| `ns.AUCTION_OF_LOOT` | The two sentences for tracker and list | Both |

- What only one file shows stays there: the two sentences of the price row and its 0.3 seconds in `PriceRow.lua`, "Auction Value per Hour" in `History.lua`, "No auction price: ..." in `LootWindow.lua`, and the name "Auction prices", the reasons and explanations in `Options.lua`. The sentence for the small tracker and the history is local to `UI.lua`, because one function there writes it for both.
- `Options.lua` builds the credit beside the box, and the last paragraph of both explanations, from `ns.CREDIT`.
- *Rejected:* building "Auction prices" and the sentences from `ns.AUCTION`. They would be harder to read and to search for, and in "No auction price" the word is written differently anyway.
- *Rejected:* a file of its own for the words. Five texts do not need one.

### Tooltips

**2. The functions of `UI.lua`:**

| Function | Does |
|---|---|
| `ns.addTooltip(frame, anchor, write, isNeeded, delay)` | As today, with two additions. `delay`: seconds until it comes, left out for at once (decision 4). If `anchor` is a function, what it returns, if anything, is called once the tooltip is written and shown |
| `ns.hangTooltip(frame, other, places)` | Takes the tooltip for `frame`, hangs it at the first of the places on the frame `other`, and returns the function that moves it if it has no room there (decision 3). `places` left out: those of a tracker |
| `ns.addAuctionLines(sentences, isBelow)` | "Auction", the sentences in gold, a gap, the credit in white and without a line break. `isBelow`: below other lines, with a gap in front and "Auction" as a white line, because the title would empty the tooltip |
| `ns.addAuctionNote()` | The sentence for the small tracker and the history, then the credit. The gap in front belongs to who calls it |
| `ns.explainAuction(area, hang, sentences, delay)` | Makes the area take the mouse without clicks, gives it the strip of our lists, which it shows while the mouse is there, and with `ns.addTooltip` the tooltip of `ns.addAuctionLines` |

- The strip shows and hides with `OnEnter`, `OnLeave` and `OnHide` of the area, never with the tooltip. So a drag ends the tooltip, as today through the field `hinted` in `ns.makeMovable`, and leaves the strip while the mouse is still there. Until the drag ends, `ns.addTooltip` shows no other one: at the edge of the screen the mouse goes on without the window and can come to something with a tooltip. `ns.isDragging` says so, set by `ns.makeMovable` and by the price row.
- *Rejected:* one tooltip for the whole window that finds out what is under the mouse. It needs a look at every move of the mouse.

**3. Where it hangs.** A place is `{ point, relativePoint, x, y }`, as `SetPoint` takes it. The first that has room counts, and if none has, the first:

| Who | Places, in this order |
|---|---|
| Tracker, all that calls it today and both areas | below, 4 in and 4 down; above, 4 in and 6 up; right, 4; left, 4. In the lower half of the screen above comes before below, as today |
| List of loot | right, 4; left, 4 |
| Price row beside open bags | above in the middle, 6; left, 6; below in the middle, 6 |
| Price row without an open bag | above in the middle, 6; below in the middle, 6 |

- Beside a window the upper edges are in line. Beside goes by the width of the tooltip, above and below by its height, and above keeps the 25 free that the client holds there (UI/`Blizzard_SharedXML/SharedTooltipTemplates.lua:14`). The edges of the other frame come from `ns.measureFrame`, because the price row has a scale of its own. What sticks out at a side above or below a window the client pushes in, and it covers nothing then.
- **The size of the tooltip is known only after `Show()`.** So it hangs at its first place from the start, and moves in the same run of the code, before anything is drawn. The client measures its own tooltips right after showing them (UI/`Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua:53-85`, `Blizzard_GameTooltip/Mainline/GameTooltip.lua:764-772`) and hangs one anew on the other side of a window without room (UI/`Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua:2217-2226`).
- **While the client hides that size from addons, the tooltip stays at its first place** (see "Risks"). Its width and height are read once, and nothing counts with them before `issecretvalue` was asked.
- It is worked out anew at each update, every 0.2 seconds, so a tooltip that gets longer finds its place too.
- *Rejected:* a fixed height to go by, like `HINT_ROOM` in `PriceRow.lua`. The tooltip is 128 to 294 high, and nobody knows where the client breaks its lines.

**4. The 0.3 seconds.** `C_Timer.After` cannot be taken back, so each visit of the mouse has a number. Entering, leaving and hiding count it up, and the timer shows the tooltip only if its number is still the last one. So none comes after the mouse has left, after the row has closed, or twice.

**5. The areas:**

| Area | Is | There while |
|---|---|---|
| Tracker, line | A new frame in `tracker.body`, over the second line, content and 6 on both sides | `showsSecond` |
| Tracker, row | `secondRow` itself | as today |
| List, line | A new frame over the second line, from 6 left of the content to its right end | `hasSecond` |
| List, heading | A new frame, the column and 6 on both sides, as high as the line of the headings | `secondHead` is shown |
| Price row | A new frame in the row, twice `row.sumRight` and 8 wide, 18 x `row.plan.letters` high, in the middle of the second line | The second name is shown and `grip` is not |

- **`tracker.body` is hidden in the small form,** so the area takes no mouse from the window there, and the tooltip of the small form stays without a word of code about it.
- **The price row belongs to `priceRow` alone,** in the part "The row in the game". `ns.createPriceRow`, `ns.arrangePriceRow` and `ns.fillPriceRow` stay as they are, and so the preview takes no mouse. `arrange` gives the area its place, right after `ns.arrangePriceRow`. `pointAt` shows and hides it after `ns.fillPriceRow`, because every drawing ends there. The area never calls `pointAt` itself, so it cannot change what is highlighted.
- **Never hidden and shown again in one drawing.** The client would send `OnLeave`, and the tooltip would blink. Each is shown or hidden once, with the value that holds at the end.
- **Strip below the letters.** `ns.createStripFrame` puts the strip one level below its area, and which of two frames of one level lies on top is not settled. So the second lines of tracker and list, and the middle of the price row, get a level above that of the strip.

**6. The other tooltips.** `writeDetails` in `Tracker.lua` ends with a gap and `ns.addAuctionNote()` while `showsSecond` and there is a session. `writeTooltip` in `History.lua` gets it as a part of its own between notes and green line, if there is a second value. The tooltip of `grip` gets `ns.addAuctionLines(sentences, true)` while the second name is shown, and hangs by decision 3 instead of `ANCHOR_TOP`.

**7. The pages.** The reasons and whether a switch is gray go by `ns.getTSMState()` as today. If there is no reason, the note is the credit. The row "Gold tracker" switched off goes on to return no note. In the explanations the credit is part of one text, as every explanation there, so the client may break its lines, for which there is room.

**8. Fight and taint.** Only frames of ours, made while the files load. `EnableMouseMotion` is protected like `SetPoint`, which matters only on protected frames. Nothing is hooked, and `GameTooltip` is used as before: its owner, its place and its lines.

### Tests

**9. Every text is checked where it is drawn.** `tests/own_frames.lua` gets one function that the stand-ins call for each text: `SetText`, both tooltips, the menu and the questions. It stops the test at "TSM" in any text, and at "TradeSkillMaster" in any line that is not on a list of ten, written out there from the sheet: the credit and the credit beside the box, the five reasons, the first paragraphs of both explanations and the last but one of the price row. So all states that all tests play are checked, with the second value on, off and failing. `tests/loot_test.lua`, `tracker_test.lua`, `xp_test.lua` and `xp_history_test.lua` have a `SetText` of their own and call it too.
- **One test goes over everything at once,** in `tests/options_test.lua`, whose game has the row, both trackers, both histories, the list and both pages. It plays TSM on, off and failing, points at each place of the table in `auction-credit`, "The credit for the prices", and expects both lines of the credit there letter for letter, or no word about auction prices. After the fifth error the price row has none, while tracker, list and history still show the value and so the credit too.
- *Rejected:* only that one test. It would check the states that somebody has thought of.
- *Rejected:* a search in the files of the addon. It cannot tell a text from a name in the code.

**10. The stand-in of the tooltip** in `tests/own_frames.lua` learns a size, `ClearAllPoints` and a second place after that. Unless a test sets it, it is 200 wide and as high as its lines, 14 each and 20 more, with the 25 at the top of the screen. It can also hide width, height or both, as values that raise an error at every sum and comparison. Expected places come from decision 3, worked out by hand.

**11. Both tests for distances** get the new word. Tried on 2026-12-27 with the four words changed in a copy: 280,656 cases of the row and 18,558 of the windows, and nothing was too near. Only the expected width of the gold tracker at 200% with the second value changes, from 401 to 422 in both forms. `tests/spacing_test.lua` loads `PriceRow.lua` without `UI.lua`, so it needs the words and `ns.explainAuction` as stand-ins.

## What meets

| What | What holds |
|---|---|
| Loot makes the row need more room while the player points at "Auction" | No sign is pointed at, so it makes room at once, as today. The area goes along, and the tooltip hangs on the row. If the line is no longer under the mouse, the strip goes when the client says so |
| The fifth error of TSM while pointing | Price row: the line goes, and with it strip and tooltip. Tracker and list: both stay, because the second value does |
| The switch is clicked while the small tracker is pointed at | The tooltip follows within 0.2 seconds, and finds its place anew |
| Bags open or close while pointing | The area and `grip` change places in the same drawing. Only one of them is there |
| The player points at a sign | The row says "Auction" for the items of that sign too. Nobody can point at both at once |
| A sign without items, or empty bags | One sentence, no line, no area. The hint of the row without a bag has nothing about "Auction" then |
| The mouse goes from "Auction" to a sign | `OnLeave` ends strip and visit, and the sign lights up as today |
| The list draws anew while its heading is pointed at | The area stays. It gets its new width in the same step |
| The list is empty, then the first line comes | The heading comes, and answers from the next move of the mouse on |
| Tracker made small while its line is pointed at | The area goes with `tracker.body`, and the window answers from then on |

## Where this makes the sheet exact

| Sheet | Here | Why |
|---|---|---|
| Price row: above, else left | If the left has no room either, below | A row left of many separate bags with large letters has none |
| Tracker: below or above, else right, else left | Below and above are both tried first | The 25 at the top can make the difference |
| Nothing about a tooltip that has room nowhere | The first place, and the client pushes it onto the screen. It lies over the window then | With 200% the list is up to 863 wide and the tooltip about 432: on a screen 1,365 wide neither side has room in the middle |
| "Middle of the row, no bag open": the lines of the price row | Only while the line "Auction" is shown | "Without auction prices nothing says a word about them", and with empty bags there is no line |
| "The two lines of the credit never wrap" | Not in the tooltips of the two switches | Their text is one, and the page's own function breaks it (UI/`Blizzard_Settings_Shared/Blizzard_Settings.lua:289-298`) |
| "It goes" at a drag | The tooltip. The strip stays while the mouse is there | As at the rows of the list |
| Price row: the strip is as high as its line, 18 x letters, and stays 8 from the rings and 3 from the line of the plate | It is 12 x letters + 8 high where that is less, so with letters above 133%: 32 instead of 36 at 200%. It stays in the middle of the line. What takes the mouse keeps 18 x letters | With large letters both cannot hold. The strip came as near as 6 to the rings below the price and 1 to the line of the plate. Now it ends 4 from the letters above and below, as on both sides, so no letter sticks out in any case. `tests/spacing_test.lua` measures it |

Apart from the last row, nothing in the sheet contradicts itself, and all of it can be built.

## Risks / Trade-offs

- **The client tells another height than it draws,** or an old one. → Then the tooltip hangs as today, and the client pushes it onto the window. Look 5.6. The order of the places is one table.
- **The client hides the size of its tooltip from addons.** By its docs it may, once that has shown something hidden, such as an enemy in a fight, and then every sum with it raises an error. Found by `bughunter` on 2026-12-27, not seen in the game. → The tooltip stays at its first place, whatever room that has, and the client pushes it onto the screen, if need be over the window. For the trackers that is where it hung in v0.0.15-alpha. Look 5.11.
- **A frame that takes only the mouse's motion still keeps clicks or drags from the window.** → The rows of the list do the same since v0.0.15-alpha, whose check 10.3 is open. Looks 5.1 and 5.4. If so, the area hands the drag on as `takeClicks` in `HistoryWindow.lua` does.
- **0.3 seconds are too short or too long.** → One number in `PriceRow.lua`. Look 5.1.
- **The tooltip of the small tracker is too long for a glance.** → Look 5.9. The credit can then wait as in the price row.
- **The terms ask for the credit in plain sight, or forbid the use.** → Sheet, "What the terms call for", has the place in tracker and list. For the rest see decision 14 of `add-tsm-prices`. Only the owner can find out.
- **The word is taken for income from auctions.** → Assumption 4. One name, `ns.AUCTION`.

## New names of the game

| Name | Source |
|---|---|
| `GameTooltip:ClearAllPoints()` and a second `SetPoint` while it is shown | UI/`Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua:2217-2226` |
| `GameTooltip:GetWidth()`, `GetHeight()` right after `Show()` | UI/`Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua:53-85`, `Blizzard_GameTooltip/Mainline/GameTooltip.lua:764-772`. That the height already counts broken lines is concluded, not tried in the game. **Both can be hidden:** `SecretWhenAnchoringSecret` in UI/`Blizzard_APIDocumentationGenerated/SimpleScriptRegionAPIDocumentation.lua:161-163, 323-325` |
| `issecretvalue(value)`, as in `Tracker.lua` | `FrameScriptDocumentation.lua:287` in the same folder |
| `GameTooltip_AddHighlightLine(tooltip, text, wrap)`: false for one line, breaks if left out | UI/`Blizzard_SharedXML/SharedTooltipTemplates.lua:150, 166-172` |

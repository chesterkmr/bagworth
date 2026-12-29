---
name: wow-addon-development
description: Runs the development workflow of the Baggregate addon on the WoW Forever client, covering the TOC file and load order, adding saved settings, looking up APIs in Blizzard's UI source, the /reload loop, in-game debugging, smoke tests, and packaging and release. Use when adding, renaming or removing files, editing Baggregate.toc, saving data between sessions, checking whether an API exists on Forever, testing or debugging in game, or preparing a release.
---

# Baggregate development workflow

Covers which files exist, how they load, and how a change is proven in game. Writing the Lua is in `wow-addon-coding`. Look and layout are in `wow-addon-design`.

Read [references/release.md](references/release.md) before packaging, tagging or publishing, and before renaming the addon.

Read [references/lessons.md](references/lessons.md) when a report comes in from the game.

## Look up an API before using it

Forever runs the Mainline (Retail) client family. Blizzard's internal name for it is Camelot. Retail examples are leads to check. Classic examples are usually wrong here.

Check in this order and stop at the first clear answer:

1. The running client. Ask the user for a `/dump`.
2. Blizzard's UI source, `github.com/Gethe/wow-ui-source`, branch `forever`. If both a `Camelot/` and a `Mainline/` file exist, read both: Camelot can override Mainline.
3. The generated docs in that branch, `Interface/AddOns/Blizzard_APIDocumentationGenerated/`. They give arguments, returns and restrictions. An API missing there is unknown, not absent.
4. Globals, enums, templates and strings dumped from a running client: `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`. It can be a build behind.
5. [warcraft.wiki.gg](https://warcraft.wiki.gg), then other addons.

Rules:

- Fetch raw files and search them. GitHub code search only covers the default branch, which is not Forever.

  ```sh
  curl -s https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua \
    | grep -A32 'Name = "GetItemInfo"'
  ```

- **Before something new of the game is planned on, read the test build too:** the same files in the branch `forever_ptr`, if there is a newer version on the test server. What the next update hides from addons or takes away is no ground to build on. The hollow light beam was planned on such a part, see [references/lessons.md](references/lessons.md).
- Compare `version.txt` on the branch with `/dump GetBuildInfo()`, and note the build next to every fact you record.
- Read the whole entry in the generated docs, above all each line with `Secret`: what it returns can be hidden from addons. That Blizzard's own code counts with it proves nothing, because that code is allowed to.
- Treat anything in a `Blizzard_Deprecated*` folder as absent.
- If nothing confirms an API, say so. Do not write code that assumes it.

## TOC and files

- Keep one `Baggregate.toc` without a suffix. Its name must match the addon folder's name.
- Files load from top to bottom. List a new file below the files it uses. A file that is not listed never loads, and `tests/toc_test.lua` fails on it.
- A listed file may be an `.xml` too, such as `Fonts.xml`, which has to load before `UI.lua`. The test only looks whether it is there and listed. `LootWindow.xml` is another one. Whether they are well-formed tells `xmllint --noout Fonts.xml LootWindow.xml Bindings.xml`. A Mac brings that tool. On Windows, Git Bash has none: say that the check was not run, and leave it for the Mac.
- **`Bindings.xml` must not be listed.** The game loads it by its name and makes a key of each entry. What it calls and the two texts for the list of keys are globals in `Radar.lua`. The test checks all of that.
- `images/` holds our own pictures. They are not listed either: a Lua file names them by their path, without an ending.
- Lines are read up to 1,024 characters.
- Add a field only when something needs it, such as `X-Curse-Project-ID` with the CurseForge project.
- `AddonCompartmentFunc`, `AddonCompartmentFuncOnEnter` and `AddonCompartmentFuncOnLeave` make the entry in the game's addon list at the minimap. They name three global functions of `UI.lua`, which stand in `.luacheckrc` too. Change a name in all three files.
- No libraries and no Ace3. The client already covers what this addon needs.

## Saved settings

**A setting of the options pages is missing until the player chooses something else than its default.** Missing means the default, and so does a value that the addon does not understand, for example from a later version. Nothing of that kind is deleted.

`BaggregateDB` is saved for the whole account. It holds `history`, the list of the saved gold sessions of all characters, and `xpHistory`, the same for XP. `Earnings.lua` says what the entries hold, `Tracker.lua` and `XP.lua` add them, and `HistoryWindow.lua` shows and deletes them. v0.0.7-alpha does not know `xpHistory` and leaves it as it is.

Twelve more hold settings of the options pages. `nearBeam`, `beamArrow` and `radar` are off at first.

- `opensWithBags`: `false` if the price row should not open with the bags. Anything else means on. `Options.lua` writes it, and `followBags` in `PriceRow.lua` does what it says.
- `rowSize`: how large the price row is, in percent of the bags: 80, 90, 110, 125 or 150. Missing means 100. `ns.getRowSize()` returns it, `ns.setRowSize(size)` writes it.
- `rowSigns`: `[key] = true or false`, only for the signs that differ from how they are at first. So a sign that a later version brings, or puts in at first, reaches everybody. Missing means that none differs, and the table goes when it is empty. Anything but true and false counts as missing. `ns.isInRow(key)` returns whether a sign is in, `ns.putInRow(key, isIn)` writes it. The keys are those of `SIGNS` in `PriceRow.lua`.
- `highlight`: `"strong"`, `"frame"`, `"dark"` or `"off"`. Missing means Glow. `Options.lua` writes it, and `ns.getHighlight()` in `Highlight.lua` returns it.
- `textSize`: `"small"`, `"medium"`, `"large"`, `"extraLarge"`, `"huge"` or `"gigantic"`. Missing means the game's. `Options.lua` writes it, and `ns.getTextSize()` in `UI.lua` returns it. Call `ns.applyTextSize()` after a change.
- `itemSigns`: `false` while the signs on the items are off. Anything else means on. Only `ns.areSignsOn()` reads it, and only `ns.switchSigns(isOn)` writes it, which also draws at once. The box on the page and `page.OnDefault` call that one. v0.0.8-alpha does not know it and leaves it as it is.
- `tsmPrices`: `false` while the second price from TradeSkillMaster in the price row is off. The gold tracker has a switch of its own, `trackerTSM` below. Anything else means on. Only `ns.isTSMOn()` reads it, and only `ns.switchTSM(isOn)` writes it, both in `TSM.lua`. The second one also scans the bags at once, so that row and preview follow. The box on the page and `ns.resetRowSettings()` call it, and nothing else may: the choice stays as it is while TradeSkillMaster is missing. v0.0.12-alpha does not know it and leaves it as it is.
- `nearBeam`: `true` while the light beam, "Herbs and ore nearby", is on. Anything else means off. Only `ns.isNearBeamOn()` reads it, and only `ns.switchNearBeam(isOn)` writes it, both in `NearBeam.lua`. The second one also borrows the settings of the game or gives them back.
- `beamColor`: `"skyBlue"`, `"green"`, `"violet"`, `"pink"` or `"own"`, the color of the light beam. Missing means gold, and so does `"own"` without a color that can be read. Only `Beams.lua` reads and writes it: `ns.getBeamColor()` returns the color that counts, and `ns.setBeamColor(key, red, green, blue)` writes both this one and the next, and paints what is there at once.
- `ownBeamColor`: six digits such as `"4fd0ff"`, the color that the player has picked in the game's palette, already made lighter if it was too dark. Missing until one was picked. It stays when the player chooses another color, so that its square keeps it. `ns.setBeamColor()` without a key forgets both, as Defaults does.
- `beamArrow`: `true` while "Arrow to the beam" is on. Anything else means off. Only `ns.isArrowOn()` reads it, and only `ns.switchArrow(isOn)` writes it, both in `Arrow.lua`. v0.0.20-alpha knows none of these three and leaves them as they are.
- `radar`: `true` while the radar is on. Anything else means off. Only `ns.isRadarOn()` reads it, and only `ns.switchRadar(isOn)` writes it, both in `Radar.lua`. The key, the command and the button in the corner call `ns.toggleRadar()`, which calls that one, makes the sound and writes into the chat. v0.0.18-alpha knows neither this one nor `nearBeam` and leaves them as they are.

The functions that write `rowSize`, `rowSigns` and everything on the page Price Row at once (`ns.resetRowSettings()`) stand in `PriceRow.lua` and bring an open row up to date at once. v0.0.10-alpha does not know the first two and leaves them as they are.

One more field holds where the player has put the price row while no bag window of the game was open. `PriceRow.lua` reads and writes it. It is missing until then and gets no default. A value that is not understood counts as missing and is not deleted.

- `panelPlace`: `{ left = number, bottom = number }`, the lower left corner in units of `UIParent`. Missing means the middle. The name is older than the row and stays, so that nobody loses the place.

Three more belong to beam and radar and are no settings. v0.0.18-alpha knows none of them and leaves them as they are.

- `places`: list of texts, `"kind,number,continent,x,y,name"`, one for each place where a character has gathered, the last one at the end, at most 5,000. It is missing until the first one. It is filled all the time, also with both switches off, and never emptied: Defaults keeps it. The head of the places in `Gathering.lua` says what the parts mean. Only `ns.openPlaces` and `ns.addPlace` change it, and what cannot be read is taken out at the login without touching the rest. The full list takes about 255 KB.
- `ownInteract`: the player's own values of the four settings that the beam borrows, `[name] = text`, from before the first of ours is written until the last one is back and the switch is off. `isBack` in it is true once nothing of ours was left. Only `NearBeam.lua` reads and writes it. **Never drop it because it looks odd:** without it the player's settings are lost, see "What is borrowed from the game" in `wow-addon-coding`.
- `ownRotation`: `"0"` while the radar has made the minimap turn and the player does not have it so, and afterwards until the setting is back. For the whole account, as `rotateMinimap` itself. Only `RadarMap.lua` reads and writes it.

**Two fields of v0.0.10-alpha and older are only left alone:** `hiddenQualities` and `panelSide`. Nothing reads, writes or deletes them, so that an older version finds them again. Never use these two names for something else.

`BaggregateCharacterDB` is saved for each character. It holds one setting of the options pages:

- `trackerTSM`: `false` while the second value of the gold tracker from TradeSkillMaster is off for this character. Anything else means on. Only `ns.isTrackerTSMOn()` reads it, and only `ns.switchTrackerTSM(isOn)` writes it, both in `Tracker.lua`. The second one also draws tracker, list of loot and page anew. The box on the page and `page.OnDefault` call it, and nothing else may: the choice stays as it is while TradeSkillMaster is missing. v0.0.14-alpha does not know it and leaves it as it is.

It also holds `session`, the session of the gold tracker, and `xpSession`, that of the XP tracker. Each is missing without a session. `Earnings.lua` says what they hold. `Tracker.lua` takes over the first after a login or a reload, `XP.lua` the second, and a damaged one counts as none.

`startedAt`, `zone` and `startLevel` of `xpSession` are missing in a session that was started with v0.0.7-alpha or older, and `zone` also where the game named none. `isUsable` in `XP.lua` must not ask for them: the session would count as damaged, and the update would throw it away.

Three more fields of both sessions hold where the time was spent. All three are missing in a session that was started with v0.0.7-alpha or older, so `isUsable` in `Tracker.lua` and in `XP.lua` must not ask for them either.

- `zones`: list of `{ name, kind, seconds }`, the one entered first comes first. `kind` is missing for an open zone.
- `inZone`: the number of the present one, missing for none.
- `zonedSeconds`: `activeSeconds` at the last time that `zones` was brought up to date. It is there because an older version saves a new `activeSeconds` and leaves this one as it is. If the two differ after a login or a reload, such a version has counted in between, and the list would name the wrong zone. So `ns.reopenSession` drops all three, and the session counts as an old one.

One more field of both sessions, since `split-sessions-at-dungeons`: `dungeon`, `{ name, kind, seconds }`, is the dungeon or raid in which the session was last. Another one ends it. It is missing for none, and in a session of v0.0.17-alpha or older until the first dungeon after the update, so `isUsable` in both files must not ask for it. `seconds` is `activeSeconds` at the last time that this version counted. An older version leaves the field as it is. If the two differ after a login or a reload, such a version has counted in between, maybe in other dungeons, and `ns.reopenSession` drops the field. An entry gets nothing of it.

An entry of `history` and `xpHistory` also has `zones`, one to three of them, the longest first. Without it the history shows no sign and no places: the entry is from an older version, from a session without the three fields, or the game never told a name. `zone` holds the name of the first, so that v0.0.7-alpha shows the right one in the gold history.

Six more fields of `session` are for the list of loot and the second value, since `extend-gold-tracker`. The head of `Earnings.lua` says what a line looks like. All of them can be missing: `isUsable` in `Tracker.lua` must not ask for them. v0.0.14-alpha knows none of them. It leaves them as they are and goes on counting `coins` and `items`, so `ns.reopenLines` puts them right after the next login with this version.

- `lines`: one text for each income, the oldest first, at most 1,000. A damaged list counts as empty, and a line that `ns.readLine` does not understand is dropped.
- `isCut`: true once a line went because there were more than 1,000.
- `isUnlisted`: true if there is loot without a line, because an older version has counted some.
- `listed`: `coins + items` when this version last changed one of them. If they differ after a login, an older version has counted in between.
- `secondMore`: how much more the counted items bring by their prices from TradeSkillMaster than at a vendor, below 0 if less. A damaged one counts as missing.
- `secondMissed`: true once an item was counted without asking for such a price.

An entry of `history` can have six more too. An older version shows its history as always and leaves them as they are. When it deletes an entry, they go with it.

- `lines`, `isCut` and `isUnlisted`: as in the session. `lines` is missing without a line. Only the last 20 entries that were saved with a list keep theirs, of all characters together: `ns.limitLists` sees to that each time a session is saved.
- `isDropped`: true if `lines` went because of that limit.
- `secondMore`: as in the session, but 0 if the second value was on and no item had such a price. Missing means that the entry has no second value.
- `secondMissed`: as in the session, only beside `secondMore`.

All lists together take at most 1.2 MB in the file of the account, and that of the running session 60 KB in the file of the character.

Two more fields of `BaggregateCharacterDB` hold how the player has left the two windows: `trackerWindow` and `xpWindow`, each `{ isOpen = boolean, isSmall = boolean, top = number, isOff = true }`. `UI.lua` reads and writes them.

- `top` is where the upper edge of the window belongs. It is there only while the window had to move up from there, because its large form had no room at the lower edge of the screen.
- `isOff` is there only while the player has switched this tracker off for the character. Anything else than `true` means on. The other fields stay as they are, so that the window comes back as it was. v0.0.5-alpha does not know it and may leave the session running, so it is paused again at the login.
- Without a table there, the window is large, and open if there is a session. So it is at the first login of a character, and once after an update from v0.0.4-alpha or older. The table is then saved at once.

Two more fields belong to the radar. Only `RadarMap.lua` reads and writes them.

- `ownMap`: `{ outside = number, inside = number }`, the player's zooms of the minimap. It is there while the radar is open, and afterwards for as long as one of them is not back. That can take days, until the character next goes in or out. What is damaged in it counts as missing.
- `hadRadar`: `true` once the radar was open with this character. Never delete it: the next crash can come in any later session, and then nothing else on the disk tells of it. After a crash it says that the areas of quests may be off, which the game saves for each character.

The list of loot has no such field: it is closed after every login and `/reload`. Two more fields hold what quests have left. `Leftovers.lua` reads and writes them, also while the signs are off. Each is missing until there is something to note. A damaged table counts as empty, and a damaged entry is dropped. v0.0.8-alpha knows neither and leaves them as they are.

- `leftovers`: `[itemID] = { quest = number, title = text, left = number, isHandedOut = true }`. `left` is how many there were at the last count, with the bank. More of them, or none, and the entry goes. `isHandedOut` is there only for what came for the quest. The entry is made when a quest leaves the log whose window for handing in was open before, also if it was abandoned: only the game's flag for a finished quest makes a check of it.
- `handedOut`: `[itemID] = questID`, from one second after a quest was accepted until it leaves the log. 0 instead of a quest means that two quests have handed the item out. That stays for good, and the item never has a check.

For another setting in `BaggregateDB`:

1. Read and write it only after `ADDON_LOADED` with our own addon name. Saved data is not there before that.
2. Write no default. Ask for the value the way `ns.getHighlight()` does, so that everything unknown counts as the default. `x = x or true` turns a saved `false` back on. Only a table that has to be there, such as `history`, is created in `UI.lua`, behind its own `== nil` check.
3. Give it a row on an options page, and set it back in the Defaults of that page: the last value that `createPage` in `Options.lua` gets. The page Baggregate has room for one more row, the page Price Row has none, and Gathering has five for what belongs to gathering. `designer` finds the place first. See "Options page" in `ui-templates.md` of the skill `wow-addon-design`.
4. Add no version field and no migration code until the shape of the table changes for the first time.

The price row is the only one of our frames whose place we save ourselves, apart from `top` above. For the windows, the wiki says the client restores the position; that is not confirmed on Forever. The smoke test below checks it. If it fails, save the positions of all windows in `BaggregateDB` and let `ns.placeWindow` use them. Reset Position on the options page calls `ns.resetPlaces()`, which uses `SetUserPlaced(false)` to let the client forget its places too. That is not confirmed either, see check 5.5 of `add-options-page`.

Until a window is dragged, `ns.placeWindow` in `UI.lua` finds its place at every opening: for both trackers at the left edge of the screen, for each history beside its own tracker, and for the list of loot beside the window that it was opened from. `ns.resetPlaces` knows that window from the field `opener` of both, and places the list last. It goes past our other windows, with the upper edges in line, and past the price row and the bags. A small tracker is placed as if it were large, so that it has room to grow. Without a free place it lies over our other windows. An open window never moves because another one opens, except after a login or a reload: when a dragged tracker comes back, the one that was never dragged looks for its place once more. The others make room for a new window only if it calls `ns.makeMovable`.

## Work loop

1. Edit.
2. Run `luacheck .` and every test in `tests/`.
3. Ask the user to type `/reload` and check the result in game.

- The tools for step 2 are installed once. On a Mac: `brew install luacheck luajit`. On Windows: `winget install DEVCOM.LuaJIT`, and put `luacheck.exe` from the [luacheck releases](https://github.com/lunarmodules/luacheck/releases) into a folder that is on the PATH.
- **After a new file or a new picture, restart the game.** `/reload` should also pick up new files and TOC edits, according to the wiki, but one Forever author reports it did not. So an update that brings any says so in its release text. For a changed Lua file `/reload` is enough.
- Renaming or deleting a TOC file that is already loaded needs a full restart.
- The user puts the addon into the game folder: a release as "Install" in README.md says, a clone as "A clone in the game folder" in [references/in-game-test.md](references/in-game-test.md) says. If it is a copy, the changed files have to be copied again before `/reload`. Do not write to the game folder yourself.

## Debugging in game

| Command | Shows |
|---|---|
| `/console scriptErrors 1` | Lua errors on screen |
| `/dump <expression>` | The value of an expression |
| `/etrace` | Events as they fire, with arguments |
| `/fstack` | The frames under the mouse |
| `/tinspect` | The contents of a table or frame |
| `/console taintLog 1`, then `/reload` | Writes blocked actions to a log file |

Fix the first error first. Later ones are often caused by it.

## Reports from testers

- Ask first for the version, the language of the game, the steps, and a screenshot of the chat line.
- Until it is reproduced, every text calls it "reported", the release notes too.

## Smoke test

You cannot see the game. Give the user the steps that match the change, wait for the results, and list what was not tested as untested.

This is the short list. The full walk through the addon is in [references/in-game-test.md](references/in-game-test.md). `coder` keeps that file up to date with each change that players see.

- [ ] Log in and open the bags straight away: the price row says "Loading...", and then the price is there by itself
- [ ] Only for a window that can be dragged: `/reload`, open, close, drag, `/reload` again: the position is kept
- [ ] Make one tracker small and close the other. `/reload`: both are as you left them. Drag the small one to the lower edge of the screen, make it large and small again: it is back in its place
- [ ] Log in with a paused session whose window is closed: one line in the chat after about three seconds, none after `/reload`
- [ ] In the game's addon list at the minimap, point at Baggregate, click and right-click: a tooltip, the gold tracker, the page Baggregate. With gold switched off a click opens the XP tracker, with both off the price row
- [ ] Open the page Baggregate with `/baggregate options`, at the minimap and in the game's own menu, the page Price Row with the gear and with the button on the first page, and the page Gathering in the game's list. Choose another highlight, text size and size of the row, and take a sign out: previews, bags, row and windows follow, and `/reload` keeps them. In a fight only a line in the chat comes for all but the game's own menu
- [ ] Start a session, open the list of loot with the button in front of Total and loot coins and items: each has its line on top, and the lines add up to the sum. Loot with the mouse on a line: the line and its tooltip stay, "1 new" stands above, and the line comes in once the mouse is away. `/reload`, open it again: all lines are there. Press Reset with it open: it shows the saved session
- [ ] In the gold history click a row: its loot opens beside the history, the row stays lit, and the tooltips of the rows hang on the other side. Click it again: closed. Drag the history by a row: it moves, and no list opens. Delete the session: the question names the list
- [ ] With TradeSkillMaster and its desktop app: the gold tracker has the line and the row "Auction", and the list two columns. Switch "Auction prices" below "Gold tracker" off, loot, and switch it on again: Total stays, the note "Auction prices were off for some loot." is there, and the price row does not change
- [ ] The same, and point at "Auction": in the price row beside open bags, at the line and the row of the large tracker, at the small tracker, and at the line and the head of the list. Each time a tooltip ends with "Pricing data from TradeSkillMaster" and "tradeskillmaster.com" and covers nothing of its window. In the price row it comes after a moment, and not while the mouse goes on to a sign. A drag that begins on "Auction" in tracker and list moves the window. Beside both switches "Auction prices" stands the same credit
- [ ] Switch a tracker off with a running session, then loot or gain XP, and log out and in: no window, no entry in the menu of the gear, no line in the chat. Switch it on again: paused, with the old amounts, open if it was open
- [ ] Reset an XP session of more than ten minutes with the XP history open: its row lights up and shows the numbers of the tracker, and its tooltip the four amounts. Log in with a character far apart in level: the row has no bar, and its tooltip says why. Delete it: only this one is gone
- [ ] Start both trackers inside a dungeon and stay there for some minutes, with loot and XP, and type `/reload` in there. Leave, stay outside for more than a minute, but not as long, and go into a second dungeon without pressing anything: after about three seconds one line in the chat names it, both trackers count from the beginning and say "Your last session was saved.", and both histories have a row with the sign and the name of the first dungeon, whose tooltip has the time in both places. With more time outside, the row has the name of the zone, a plus and the sign
- [ ] After more than a minute in there, with loot and XP, press Pause in both and go back into the first dungeon: both buttons say "Start", and both windows "Start saves this session first." Leave again: "Resume". Go in and click "Start": one sound, a line in the chat at once, the old session is in the history, and the new one runs
- [ ] Drag every window, the list of loot too, use Reset Position and type `/reload`: no old place comes back
- [ ] Close the bags, type `/baggregate` and drag the price row by its middle to a corner. `/reload`: it opens there again. A right-click on its middle puts it back. Open the bags in the middle of a drag: it goes above them, and the cursor is normal
- [ ] With the price row open: loot, split, move, destroy and sell an item, and swap a bag. Point at a sign meanwhile: price and glow follow
- [ ] Move the mouse across the types of the row, and then across the rarities: within each of the two the bags go from one group to the next and never blink. A click on a sign does nothing. Click the gear, open both trackers there and close them: one sound each, and the menu stays
- [ ] With TradeSkillMaster and its desktop app, log in and open the bags at once: "Vendor" and "Auction" below "Sell Price", each with its price. Move the mouse across the signs: only the numbers change. Switch "Auction prices" off and on beside open bags: row and preview follow. Switch TradeSkillMaster off in the game's addon list and type `/reload`: one price, and the switch is gray with a note
- [ ] Look at the row at every size above combined and above separate bags, with the bank open, and with the largest bags at hand, with one price and with two: it covers no bag as long as there is room, and nothing in it touches. In units of the row 12 have to be free between the last coin and the first ring, which is about the width of a coin, 7 between everything and the thin line, 4 between two rings, and 8 between the types and the rarities
- [ ] Click the coin at the top of the bags twice: the price row closes and opens. Swap a bag, and switch between combined and separate bags, each once with the row open and once closed: row and coin stay as they were
- [ ] Open the bags, combined and separate, and the keyring: every item has its sign in the upper right corner, and an empty slot has none. Move, split, sort, loot and search, also in a fight and by clicking exactly on a sign: each sign stays with its item and gets dark with its slot. A weapon or a piece of armor that binds when equipped has "BoE" in the lower right corner, and after it was worn a lock. Switch "Item signs" off and on beside open bags
- [ ] Hand in a quest with one more of an item than it asks for, of one that no other quest needs: if one stays, it has the check, and its tooltip names the quest. `/reload`: "!" at first, the check after about five seconds.
- [ ] On the page Gathering switch all three on, with a character that has Herbalism or Mining. Beside the first switch stands that the Interact Key is on too, beside "Radar" how many places are remembered. Walk up to a herb and to a vein: the beam rises from its foot, with one round sign in it, the name above that and both skills below the name, and goes when you walk away or a fight begins. One that is too hard is gray, with a lock. Switch the first one off: the Interact Key is as before, and "Beam color" and "Arrow to the beam" are gray and keep what was chosen
- [ ] Beside a beam choose another color, and then one of your own in the game's palette: beam and preview follow at once, and `/reload` keeps it. Turn your back on a herb where you never gathered: "Behind you". Come back to a vein that you have mined before: the arrow points toward it and turns with you
- [ ] With the addon GatherMate2: the note beside "Radar" has the number of its places in this zone, and with the radar open they have smaller, fainter rings. Without it nothing on the page speaks of it but two tooltips
- [ ] Zoom the minimap in two steps and cast Find Herbs or Find Minerals outside a town. The radar opens: only dots, large around the character, turning with it, and no minimap in the corner. Then one after the other: "Close Radar", `/baggregate radar`, a fight, a town, a cave, Edit Mode, `/reload`, logout. **Each time the minimap is back in its corner with its size, its zoom and its mouse**
- [ ] With the radar open: right-click a herb and an enemy behind a dot, use an item from the bags right after a fight has begun, and look at a place where you gathered before: a ring, with a dot in it if something is there now. No tooltip of the map and no "action blocked" comes
- [ ] Open empty bags, or as close to that as possible: the price row says "Bags are empty"
- [ ] In combat, open and close the bags, point at signs, use an item from the bags right afterwards, and make a tracker small and large
- [ ] Point at one sign and compare its price with the tooltip prices of its items, stacks included
- [ ] For a visible change, the accessibility check in `wow-addon-design`

Open questions to settle once in game, then record in `wow-addon-coding`:

- [ ] A vendor pays exactly the listed price. Try a gray item, damaged armor, an item with used charges, and an item the vendor refuses. The whole addon depends on this.
- [ ] `/dump issecretvalue(C_Container.GetContainerItemInfo(0,1).stackCount)` prints `false` in combat and in a dungeon, with an item in the first backpack slot.
- [ ] `/dump C_Container.GetContainerNumSlots(5)` is ever above 0, meaning players can equip a reagent bag.

## Privacy

The game's `WTF`, `Logs`, `Cache` and `Screenshots` folders contain account and character names. Read them only when the user asks, and never copy those names into the repo.

---
Adapts ideas from (MIT): toresoysal/wow-forever-addon-creator, danieldichterheineman/wow-addon-skills, Wafhi3n/wow-addon-workspace, elithrar/dotfiles, V2-VanishsVault/VaultUI, bdbch/wow-skills.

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

- Compare `version.txt` on the branch with `/dump GetBuildInfo()`, and note the build next to every fact you record.
- Treat anything in a `Blizzard_Deprecated*` folder as absent.
- If nothing confirms an API, say so. Do not write code that assumes it.

## TOC and files

- Keep one `Baggregate.toc` without a suffix. Its name must match the addon folder's name.
- Files load from top to bottom. List a new file below the files it uses. A file that is not listed never loads, and `tests/toc_test.lua` fails on it.
- A listed file may be an `.xml` too, such as `Fonts.xml`, which has to load before `UI.lua`. The test only looks whether it is there and listed. Whether it is well-formed tells `xmllint --noout Fonts.xml`. A Mac brings that tool. On Windows, Git Bash has none: say that the check was not run, and leave it for the Mac.
- Lines are read up to 1,024 characters.
- Add a field only when something needs it, such as `X-Curse-Project-ID` with the CurseForge project.
- `AddonCompartmentFunc`, `AddonCompartmentFuncOnEnter` and `AddonCompartmentFuncOnLeave` make the entry in the game's addon list at the minimap. They name three global functions of `UI.lua`, which stand in `.luacheckrc` too. Change a name in all three files.
- No libraries and no Ace3. The client already covers what this addon needs.

## Saved settings

**A setting of the options page is missing until the player chooses something else than its default.** Missing means the default, and so does a value that the addon does not understand, for example from a later version. Nothing of that kind is deleted.

`BaggregateDB` is saved for the whole account. It holds `hiddenQualities`, with `[quality] = true` for each quality that is switched off, `history`, the list of the saved gold sessions of all characters, and `xpHistory`, the same for XP. `Earnings.lua` says what the entries hold, `Tracker.lua` and `XP.lua` add them, and `HistoryWindow.lua` shows and deletes them. v0.0.7-alpha does not know `xpHistory` and leaves it as it is.

Four more hold settings of the options page. `Options.lua` writes the first three itself, and `UI.lua` does what they say. The fourth belongs to `Signs.lua` alone.

- `opensWithBags`: `false` if the bag panel should not open with the bags. Anything else means on.
- `highlight`: `"strong"`, `"frame"`, `"dark"` or `"off"`. Missing means Glow. `ns.getHighlight()` returns it.
- `textSize`: `"small"`, `"medium"`, `"large"`, `"extraLarge"`, `"huge"` or `"gigantic"`. Missing means the game's. `ns.getTextSize()` returns it. Call `ns.applyTextSize()` after a change.
- `itemSigns`: `false` while the signs on the items are off. Anything else means on. Only `ns.areSignsOn()` reads it, and only `ns.switchSigns(isOn)` writes it, which also draws at once. The box on the page and `page.OnDefault` call that one. v0.0.8-alpha does not know it and leaves it as it is.

Two more fields hold where the player has dragged the bag panel. `UI.lua` reads and writes them. Both are missing until then and get no default. A value that `UI.lua` does not understand counts as missing and is not deleted.

- `panelSide`: `"above"`, `"right"` or `"below"` the bags. Missing means left.
- `panelPlace`: `{ left = number, bottom = number }`, the lower left corner in units of `UIParent`, for the panel without a bag window of the game. Missing means the middle.

`BaggregateCharacterDB` is saved for each character. It holds `session`, the session of the gold tracker, and `xpSession`, that of the XP tracker. Each is missing without a session. `Earnings.lua` says what they hold. `Tracker.lua` takes over the first after a login or a reload, `XP.lua` the second, and a damaged one counts as none.

`startedAt`, `zone` and `startLevel` of `xpSession` are missing in a session that was started with v0.0.7-alpha or older, and `zone` also where the game named none. `isUsable` in `XP.lua` must not ask for them: the session would count as damaged, and the update would throw it away.

Three more fields of both sessions hold where the time was spent. All three are missing in a session that was started with v0.0.7-alpha or older, so `isUsable` in `Tracker.lua` and in `XP.lua` must not ask for them either.

- `zones`: list of `{ name, kind, seconds }`, the one entered first comes first. `kind` is missing for an open zone.
- `inZone`: the number of the present one, missing for none.
- `zonedSeconds`: `activeSeconds` at the last time that `zones` was brought up to date. It is there because an older version saves a new `activeSeconds` and leaves this one as it is. If the two differ after a login or a reload, such a version has counted in between, and the list would name the wrong zone. So `ns.reopenSession` drops all three, and the session counts as an old one.

An entry of `history` and `xpHistory` also has `zones`, one to three of them, the longest first. Without it the history shows no sign and no places: the entry is from an older version, from a session without the three fields, or the game never told a name. `zone` holds the name of the first, so that v0.0.7-alpha shows the right one in the gold history.

Two more fields hold how the player has left the two windows: `trackerWindow` and `xpWindow`, each `{ isOpen = boolean, isSmall = boolean, top = number, isOff = true }`. `UI.lua` reads and writes them.

- `top` is where the upper edge of the window belongs. It is there only while the window had to move up from there, because its large form had no room at the lower edge of the screen.
- `isOff` is there only while the player has switched this tracker off for the character. Anything else than `true` means on. The other fields stay as they are, so that the window comes back as it was. v0.0.5-alpha does not know it and may leave the session running, so it is paused again at the login.
- Without a table there, the window is large, and open if there is a session. So it is at the first login of a character, and once after an update from v0.0.4-alpha or older. The table is then saved at once.

Two more fields hold what quests have left. `Leftovers.lua` reads and writes them, also while the signs are off. Each is missing until there is something to note. A damaged table counts as empty, and a damaged entry is dropped. v0.0.8-alpha knows neither and leaves them as they are.

- `leftovers`: `[itemID] = { quest = number, title = text, left = number, isHandedOut = true }`. `left` is how many there were at the last count, with the bank. More of them, or none, and the entry goes. `isHandedOut` is there only for what came for the quest. The entry is made when a quest leaves the log whose window for handing in was open before, also if it was abandoned: only the game's flag for a finished quest makes a check of it.
- `handedOut`: `[itemID] = questID`, from one second after a quest was accepted until it leaves the log. 0 instead of a quest means that two quests have handed the item out. That stays for good, and the item never has a check.

For another setting in `BaggregateDB`:

1. Read and write it only after `ADDON_LOADED` with our own addon name. Saved data is not there before that.
2. Write no default. Ask for the value the way `ns.getHighlight()` does, so that everything unknown counts as the default. `x = x or true` turns a saved `false` back on. Only a table that has to be there, such as `hiddenQualities`, is created in `UI.lua`, behind its own `== nil` check.
3. Give it a row on the options page, and set it back in `page.OnDefault` in `Options.lua`. The page is full, see "Options page" in `ui-templates.md` of the skill `wow-addon-design`.
4. Add no version field and no migration code until the shape of the table changes for the first time.

The bag panel is the only window whose place `UI.lua` saves itself, apart from `top` above. For the others, the wiki says the client restores the position; that is not confirmed on Forever. The smoke test below checks it. If it fails, save the positions of all windows in `BaggregateDB` and let `ns.placeWindow` use them. Reset Position on the options page calls `ns.resetPlaces()`, which uses `SetUserPlaced(false)` to let the client forget its places too. That is not confirmed either, see check 5.5 of `add-options-page`.

Until a window is dragged, `ns.placeWindow` in `UI.lua` finds its place at every opening: for both trackers at the left edge of the screen, for each history beside its own tracker, which `ns.resetPlaces` knows from the field `tracker` of its window. It goes past our other windows, with the upper edges in line, and past the bag panel and the bags. A small tracker is placed as if it were large, so that it has room to grow. Without a free place it lies over our other windows. An open window never moves because another one opens, except after a login or a reload: when a dragged tracker comes back, the one that was never dragged looks for its place once more. The others make room for a new window only if it calls `ns.makeMovable`.

## Work loop

1. Edit.
2. Run `luacheck .` and every test in `tests/`.
3. Ask the user to type `/reload` and check the result in game.

- `/reload` should also pick up new files and TOC edits, according to the wiki. One Forever author reports it did not. If a new file does not load, restart the game.
- Renaming or deleting a TOC file that is already loaded needs a full restart.
- The user puts the addon into the game folder as README.md describes. If it is a copy, the changed files have to be copied again before `/reload`. Do not write to the game folder yourself.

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

- [ ] Log in, open the window straight away: loading items are marked and then resolve
- [ ] Only for a window that can be dragged: `/reload`, open, close, drag, `/reload` again: the position is kept
- [ ] Make one tracker small and close the other. `/reload`: both are as you left them. Drag the small one to the lower edge of the screen, make it large and small again: it is back in its place
- [ ] Log in with a paused session whose window is closed: one line in the chat after about three seconds, none after `/reload`
- [ ] In the game's addon list at the minimap, point at Baggregate, click and right-click: a tooltip, the gold tracker, the options page. With gold switched off a click opens the XP tracker, with both off the bag panel
- [ ] Open the options page in all four ways: `/baggregate options`, Filter, the minimap, the game's own menu. Choose another highlight and another text size: previews, bags and windows follow, and `/reload` keeps them. In a fight only a line in the chat comes for the first three
- [ ] Switch a tracker off with a running session, then loot or gain XP, and log out and in: no window, no button, no line in the chat. Switch it on again: paused, with the old amounts, open if it was open
- [ ] Reset an XP session of more than ten minutes with the XP history open: its row lights up and shows the numbers of the tracker, and its tooltip the four amounts. Log in with a character far apart in level: the row has no bar, and its tooltip says why. Delete it: only this one is gone
- [ ] Start both trackers outside a dungeon and stay there for more than a minute. Go in and stay longer, with loot and XP, and type `/reload` in there. Leave and press Reset in both: both rows have the sign and the name of the dungeon, and their tooltips the time in both places. With more time outside, a row has the name of the zone, a plus and the sign
- [ ] Drag every window, use Reset Position and type `/reload`: no old place comes back
- [ ] Drag the bag panel above the bags, and to a corner while the bags are closed. `/reload`: it opens at both places again. A right-click on its title puts it back, on the left and in the middle
- [ ] With the window open: loot, split, move, destroy and sell an item, and swap a bag
- [ ] Click the coin at the top of the bags twice: the bag panel closes and opens. Swap a bag, and switch between combined and separate bags, each once with the panel open and once closed: panel and coin stay as they were
- [ ] Open the bags, combined and separate, and the keyring: every item has its sign in the upper right corner, and an empty slot has none. Move, split, sort, loot and search, also in a fight and by clicking exactly on a sign: each sign stays with its item and gets dark with its slot. A weapon or a piece of armor that binds when equipped has "BoE" in the lower right corner, and after it was worn a lock. Switch "Item signs" off and on beside open bags
- [ ] Hand in a quest with one more of an item than it asks for, of one that no other quest needs: if one stays, it has the check, and its tooltip names the quest. `/reload`: "!" at first, the check after about five seconds.
- [ ] Open the window with empty bags, or as close to that as possible
- [ ] Open and close it in combat, and make a tracker small and large there
- [ ] Compare one row with the tooltip prices of its items, stacks included
- [ ] For a visible change, the accessibility check in `wow-addon-design`

Open questions to settle once in game, then record in `wow-addon-coding`:

- [ ] A vendor pays exactly the listed price. Try a gray item, damaged armor, an item with used charges, and an item the vendor refuses. The whole addon depends on this.
- [ ] `/dump issecretvalue(C_Container.GetContainerItemInfo(0,1).stackCount)` prints `false` in combat and in a dungeon, with an item in the first backpack slot.
- [ ] `/dump C_Container.GetContainerNumSlots(5)` is ever above 0, meaning players can equip a reagent bag.

## Privacy

The game's `WTF`, `Logs`, `Cache` and `Screenshots` folders contain account and character names. Read them only when the user asks, and never copy those names into the repo.

---
Adapts ideas from (MIT): toresoysal/wow-forever-addon-creator, danieldichterheineman/wow-addon-skills, Wafhi3n/wow-addon-workspace, elithrar/dotfiles, V2-VanishsVault/VaultUI, bdbch/wow-skills.

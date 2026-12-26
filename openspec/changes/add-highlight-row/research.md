# Research: a row above the bags that highlights and prices

Findings, not decisions. Client build 1.60.1 (71619), dump 71139. **Nothing was run in the game.** *Seen* = read in the source, *concluded* = ours. Paths are below `Interface/AddOns/` of `github.com/Gethe/wow-ui-source`, branch `forever`. CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`, DB = `Blizzard_Menu/DropdownButton.lua`, M = `Blizzard_Menu/Menu.lua`, SP = `Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua`, Docs = `Blizzard_APIDocumentationGenerated/`.

## Other addons

- None was found with both, highlight on pointing and a price per group.
- GudaBags (also on Forever): a strip with colored squares for quality and words for types, 14 high. Combuctor 8.2.8: 6 quality buttons of 18.
- A player asked BetterBags to "hover a category, see its total value" (`github.com/Cidan/BetterBags/issues/757`).

## The bag windows

| What | Seen |
|---|---|
| Width | Combined 430 with 10 columns. A single separate bag, the reagent bag and the keyring 178 with 4 (CF:24, 953, 2980-2990) |
| Scale | The game shrinks all bag windows together, down to 75%, until they fit beside the bank (CF:28, 1324-1376, 1391) |
| Offsets | In units of the frame that is anchored: the game divides them by the scale it has just set (CF:1384-1393). So do the same for a scaled frame of ours |
| Columns | From the right edge of the screen to the left, 11 apart, their lower edges in line. In a column the bags stack upward from the backpack, 8 apart (CF:1389-1407). So "above" means above the top bag of a column |
| Bank | On the left. The bags stay right of it |

**Free room above the bags,** 8 already taken off, in units of the screen, at an interface scale of 100% / 115%:

| Combined, slots | 56 | 80 | 88 | 96 | 128 |
|---|---|---|---|---|---|
| Room | 325 / 225 | 241 / 141 | 199 / 99 | 157 / 57 | 31 / none |

| Separate, by column from the right | Room |
|---|---|
| Backpack and 4 of 8 slots | none, 539 / 24, 295 |
| Backpack and 4 of 12 | 40, 311 / 126, 25 |
| Backpack and 4 of 16 | 184, none / 84, 127, 355 |
| Backpack and 4 of 18 | 142, 143, 413 / 42, 43, 313 |

- **With 128 slots at 100% there are 31.** A row of one line at size 80% is 28.8 high and fits. From an interface scale of 101% on nothing fits.
- From about 72 slots on, at 100%, the row lies over the lower edge of the minimap. The minimap has the strata `LOW` (`Blizzard_Minimap/Mainline/Minimap.xml:3`), the row `MEDIUM`, so the row is in front.

## Pointing

- A gap between two signs would clear the highlight and light it again, so the dark layer would blink (concluded). The areas have to touch.
- Combat: placing, showing and scaling are blocked only on protected frames (`Docs/SimpleFrameAPIDocumentation.lua:1472` for `SetScale`, for the rest decision 16 of `move-bag-panel`). The row is a plain child of the screen and hangs on a bag window, never the other way round. A frame created inside an open bag window is refused in a fight (`forever-api.md`, first row of "Frames and timing").
- Our code before this change: only items with a price are in the list of a row (`Summary.lua`), the scan of `Bags.lua` knows no type and skips the keyring, and all items that stand out glow in one color.

## The gear and its menu

- `DropdownButton` is a type of its own and needs no template (`DropdownButton.xml:3`). It opens its menu when the mouse goes down, through its own `SetMenuOpen` and `OpenMenu` (DB:100-106, 108-135, 143).
- It fills the menu anew at every opening (DB:117-118).
- **The game turns a menu over by itself** if it would leave the screen, here from above the gear to below it (M:1559, 1626-1681).
- Each entry makes its own sound (`Blizzard_Menu/MenuTemplates.lua:131-134`): `IG_MAINMENU_OPTION_CHECKBOX_ON` or `_OFF`. So whatever the entry calls must make none.
- The gear of the game's damage meter has the same six pictures, 27 by 27 (`Blizzard_DamageMeter/DamageMeterSettingsDropdownButton.xml`, `AtlasInfo.lua:3619-3624`).

## A second page in the options

- `Settings.RegisterCanvasLayoutSubcategory(parentCategory, frame, name)` returns its category (`Blizzard_Settings.lua:166`, `Blizzard_SettingsInbound.lua:99, 195-203`). It needs no `RegisterAddOnCategory` of its own.
- `Settings.OpenToCategory` finds it by its ID (`Blizzard_CategoryList.lua:285-312`) and unfolds the page above it in the list on the left (`:363-373`). Opening our first page unfolds that one too, so "Price Row" is in sight below it (SP:318).
- "All Settings" calls `OnDefault` of every page, also of one below another (SP:567-578, 600, 1-5).

## Not confirmed

- That clicks on items still work in a fight while our overlays lie over them. The row leans on it more than the panel did, because pointing is its purpose. Check 9.6 of this change.
- That a `DropdownButton` without a template works like one with it. Check 9.4.
- How the plate, the six holes and the gear look in the game. The build sheet lists them, checks 9.2 and 9.3.

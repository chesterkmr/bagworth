# Build sheet: a button at the bags for the bag panel

Direction "Beside the X". The main session chose it on 2026-12-25, under the owner's "stop asking and just do". `mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units, x and y from the upper left corner of the bag window. Paths are below `Interface/AddOns/`, build 1.60.1 (71619). CF = `Blizzard_UIPanels_Game/Mainline/ContainerFrame`, SUP = `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml`, SEC = `Blizzard_SharedXML/SecureUIPanelTemplates.xml`, SN = `Blizzard_GamepadSmartNavigation/`, TT = `Blizzard_SharedXML/SharedTooltipTemplates.lua`, AI = `AtlasInfo.lua` of the dump. "Measured": read from the art files of the game, its font, or the owner's screenshot. Nothing here was run in game.

## Parts
| Part | Made of | Place, size |
|---|---|---|
| Two buttons, one per window, the same in both | Plain `Button` frames of ours, without a template. Children of `ContainerFrameCombinedBags` and of `ContainerFrame1`, which is always the backpack (CF.lua:2796). Created when the files load, never moved to another parent. Each comes and goes with its window. **Nothing is written to the game's windows:** no field, no `parentKey`, no hook, and the title stays where it is | **22 by 22.** `TOPRIGHT` at `TOPRIGHT` of the window, -30, 0. That is 2 left of the X, with the same middle (X: 28 by 28 at 0, 3, `Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua`). Held at the window, not at the X, which can be hidden |
| - combined window, 430 wide | | x 378 to 400 |
| - backpack, 178 wide | | x 126 to 148. "Backpack" ends at about 122, what is seen of the X begins at 151 (measured): 3 to 4 free on both sides |
| - controller interface | The combined window without X and sort button (CF.lua:3083, 1130) | The same place. It does not jump into the empty corner |
| Click area | `SetHitRectInsets(-1, -1, -1, -1)`. Left button only | 24 by 24, ends 1 before the X |
| Layer | Strata of the window (`MEDIUM`). Border 500 (SUP:381), title and X 510 (SUP:600, 134) | Level of that window's X **+ 1**, set once after creating it |
| Red art, `BACKGROUND` | The file of Gold and XP, `Interface\Buttons\UI-Panel-Button-Up`, pressed `-Down` (SEC:47-70), **with cropped ends:** the template needs 12 for each end, the drawn corner only 5 (measured) | Three pieces side by side, 22 high, **6, 10, 6** wide. Texture coordinates left to right 0 to .046875, .265625 to .359375, .578125 to .625, all of them 0 to .6875 from the top. Nothing is squeezed but the plain middle |
| Coin, `ARTWORK` | Atlas `coin-gold` (AI:18229, 20x20), the coin in all of the game's money (`Blizzard_MoneyFrame/Mainline/MoneyFrame.lua:277`). No tint | 14 by 14, `CENTER` 0, 0 |
| **Gold frame, `OVERLAY`, only while on** | `Interface\Buttons\CheckButtonHilight`, `ADD`, whole file, no tint. The game's frame around a chosen picture (`Blizzard_UIPanels_Game/Camelot/PaperDollFrame.xml:369`, `Blizzard_SharedXML/Shared/Tabs/RightSideTab.xml:41`) | Exactly the button, 22 by 22. Its line lies on the steel edge and needs no room of its own |
| Light, layer `HIGHLIGHT`, which the client shows only while pointed at (as CF.xml:61) | From bottom to top: `Interface\Buttons\UI-Panel-Button-Highlight`, `ADD`, coordinates 0 to .625, 0 to .6875. The coin again. The coin once more, `ADD`, alpha .4 | Red light: the button. Both coins: `SetAllPoints` of the coin. Without them the red light turns the coin orange, like copper (measured) |

## States
| State | Look |
|---|---|
| Off: panel closed | `-Up`, coin in the middle, no frame |
| Pointed at, off or on | The light on top: red and coin brighter. At once |
| Pressed | `-Down`, coin at 0, -1: the art goes dark at its upper edge |
| **On: panel open** | As pressed, and **the gold frame around it**. Seen at 22 wide without color too: a bright line that is there or is not (measured, also in gray) |
| Disabled | Does not exist. The panel has something to say with empty bags too |

On or off follows the panel itself, whatever opened or closed it: bags, button, `/baggregate`, the minimap, Escape. Both buttons always show the same. Letting go of the mouse and showing the window draw the state anew. No motion.
**Why the frame.** The pressed art alone is lost at this size. The template's light kept on looks like "pointed at" (measured). The game marks an open bag in the bag bar the same way, with a light around it while its window is open (`Blizzard_MainMenuBarBagButtons/Shared/MainMenuBarBagButtons.lua:146`). Gold and XP stay as they are: they are wider and carry a word.
**Why a coin.** The panel it opens is made of the same coins. The sort button is a yellow broom on gray, 20 by 18 (measured), one row lower; no button of the game's bag windows has a coin. Not an arrow: our trackers have one in this spot, where it means "make small", and it would have to turn whenever the panel changes its side. Not a word: there are 27 between title and X. Not the bag of coins of the vendor: that one sells the junk.

## Tooltip
`GameTooltip` with `ns.addTooltip`. **Place:** `ANCHOR_NONE`, `TOPRIGHT` at `BOTTOMLEFT` of the button, 0, -4. So it hangs inside the bag window and never lies over the panel, X or sort button. It changes at once with the click. It does not follow Text Size.
| Line | How | Panel closed | Panel open |
|---|---|---|---|
| 1 | `GameTooltip_SetTitle` (TT:128), white | `SELL_PRICE` "Sell Price" | the same |
| 2 | `GameTooltip_AddNormalLine` (TT:142), gold | "The vendor price of the items in your bags." | none: the panel shows it, and the tooltip stays narrow |
| 3 | `GameTooltip_AddInstructionLine` (TT:154), green | "<Click to show>" | "<Click to hide>" |

## Behaviour
| Moment | What happens |
|---|---|
| Click | Opens or closes the panel at once, as `/baggregate`. Sound as Gold and XP: `IG_MAINMENU_OPTION_CHECKBOX_ON` (856) when it opens, `IG_MAINMENU_QUIT` (854) when it closes. None when the bags or the command do it |
| Bags close | The panel closes with the last one, the click is forgotten. Next time "Open with the bags" decides. Nothing is saved |
| The game closes and reopens the window in one go: bag swapped, "Combine Bags" (CF.lua:2474) | Panel and button are as the player left them, open or closed, whatever the option says. The panel must not blink |
| X of the backpack while other bags stay open (CF.lua:848) | The button goes with the backpack, as search and sort do (CF.lua:1122). The panel stays. It closes with the last bag, with Escape or `/baggregate`. A click on the backpack in the bag bar brings the button back in the right state |
| **No side has room**, for example with the bank open | Today the panel lies over the top of the bags, right edges in line, and would cover button and X. **New: left edges in line,** wherever the bags stand. With bags of full size it leaves both free up to 375 wide. Changes "None: above, held on the screen" in `move-bag-panel` |
| Fight | The same. The panel is a plain frame of ours; nothing here is protected |
| Controller | The game would give the button a column of its own between two columns of slots, and a step to the side would jump to the title bar [concluded from SN`Utility.lua:279`, SN`SmartNavigation.lua:1332, 1399`]. So take it out of its steps, once at load: `SmartNavigation_MarkFrameIgnored(button)` (SN`Utility.lua:46`), which the game allows addons outside a fight |
| A bag addon hides the game's windows | No button. `/baggregate`, as today |

## Text, scale, languages
- **Text Size 200%:** the button keeps its size. It stands in the game's title bar, which does not grow either (`GameFontNormal`).
- **Interface scale:** it shrinks and grows with the bag window and its X. Smallest case, 1080 lines at 64% with bags at 75%: button 15, coin 9 pixels wide.
- **Colorblind mode:** nothing changes. On and off differ by the frame, not by color. The coin only says "money".
- **Languages:** the title has 63 before it would reach the button. All client strings `BAG_NAME_BACKPACK` of the dump fit, widths from the game's font at 12 (on the screen about 2% more): "Backpack" 53, "Sac à dos" 53, "Rucksack" 52, "Mochila" 46, "Рюкзак" 40; Korean and Chinese have two signs. **None runs under the button.** If another addon writes a longer one there, the button hides its end. In the combined window (`COMBINED_BAG_TITLE`) there are 315, the longest needs 129: "Kombinierter Rucksack", "Объединенный рюкзак".

## Texts that change
| Where | New |
|---|---|
| Tooltip of "Open with the bags", `Options.lua:327` | "The bag panel opens and closes together with your bags. When this is off, open it with the coin at the top of your backpack or with /baggregate." |
| README, "What it does", first paragraph, after "It closes with the last bag." | "The coin at the top of your backpack, left of the X, closes and opens it while the bags are open." |
| README, Settings, "Open with the bags" | "when this is off, the bag panel does not open with your bags. Open it with the coin at the top of your backpack or with `/baggregate`. It still closes with the last bag." |
| README, check 17 | "the panel stays closed until you click the coin at the top of the backpack" |

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| Button beside the X: same middle, corners whole, coin sharp | Bags open, combined and separate | Ends 7 wide, middle 8. Coin 12 |
| Gold frame: seen at once, lies on the edge of the button, stays clear of the X. Coin stays gold when pointed at | Click it, point at it | Frame 24 by 24, 1 beyond the button on every side |
| Tooltip over nothing of the panel, with the panel left of the bags and above them | Point at the coin, click, keep pointing | `ANCHOR_LEFT` |
| "Backpack" and the button do not touch | Separate bags | Button 20 wide: middle 8, still 2 from the X |
| Swap a bag, combine and separate bags, once with the panel open and once closed | Bag bar, menu of the portrait | |
| Bank open with combined bags on a small screen: button and X free | Bank | |
| Fight: open and close, no "action blocked". Afterwards use an item from the bags | In a fight | Report it, no workaround |
| Controller interface: button seen in its place, steps from slot to slot do not stop at it, items can still be used | Switch the interface | Leave the button out there |
| Another addon in the same spot: Dropit lays its button 58 by 18 over ours | Only if a tester reports it | Below the portrait: `TOPLEFT` at `TOPLEFT`, 7, -40, tooltip `TOPLEFT` at `BOTTOMRIGHT` |

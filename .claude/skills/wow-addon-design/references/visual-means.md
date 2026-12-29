# What a rich window can use on Forever

Read in Blizzard's UI source for build 1.60.1 (71542) on 2026-12-22. **Nothing here was run in game.** An atlas name proves that the art exists, not how it looks.

Paths are below `https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/`. `Docs/` stands for `Blizzard_APIDocumentationGenerated/`, `Dump/` for `https://github.com/Ketho/BlizzardInterfaceResources/blob/forever/Resources/`. Line numbers move with new builds: search for the name.

## Contents

Drawing, atlases, text, motion, sound, own files, what the client cannot do, not confirmed, where the quality bar comes from

## Drawing

| Means | How | Source | Watch out |
|---|---|---|---|
| Flat color | `SetColorTexture` | `Docs/SimpleTextureBaseAPIDocumentation.lua:403` | |
| Gradient | `SetGradient("VERTICAL" or "HORIZONTAL", color, color)`, alpha included | same file `:439`, used in `Blizzard_NamePlates/Blizzard_NamePlates.lua:657` | Two colors only. For more, stack textures |
| Frame that stretches | One texture with `SetTextureSliceMargins` | same file `:622`; the docs prefer it to nine separate pieces | Corners need a texture that has them |
| Rounded corners | A sliced texture, or a mask: `CreateMaskTexture`, `AddMaskTexture` | `Docs/SimpleFrameAPIDocumentation.lua:113`, `Docs/SimpleTextureAPIDocumentation.lua:10` | A mask cuts textures, not text or child frames |
| Shadow, glow | A soft texture, for a glow with `SetBlendMode("ADD")` | `Docs/SimpleTextureBaseAPIDocumentation.lua:383` | There is no blur. `ADD` disappears on a bright background |
| Bar | `StatusBar`; it glides by itself with `SetValue(value, Enum.StatusBarInterpolation.ExponentialEaseOut)` | `Docs/SimpleStatusBarAPIDocumentation.lua:355`, `Docs/SimpleStatusBarConstantsDocumentation.lua:27` | The speed cannot be set, so judge it in the game. Not `SmoothStatusBarMixin`: it keeps all bars in one Blizzard table |
| Item icon | `iconFileID` from `C_Container.GetContainerItemInfo`, or `C_Item.GetItemIconByID`; round the corners with `Interface\Common\common-iconmask` | `Docs/ItemDocumentation.lua:611`, `Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:19` | Items in the bags are 37 wide. Below about 16 icons turn to mush (a guess) |
| Tint | `SetVertexColor` on white or gray art | `Docs/SimpleRegionAPIDocumentation.lua:191` | The way to follow a player's own quality colors |
| Dim something made of several textures | `SetVertexColor` with darker colors for each of them, `SetTextColor` for a text | as above | Never `SetAlpha` on their frame: the client blends each texture on its own, so what lies below shines through. The rings of the price row would lose their black holes |
| Button states | `SetNormalAtlas`, `SetHighlightAtlas`, `SetPushedAtlas`, `SetDisabledAtlas`, `SetPushedTextOffset` | `Docs/SimpleButtonAPIDocumentation.lua:305-454` | |

All of this is safe in combat as long as it sits on our own plain frames.

## Atlases

Each is in `Dump/AtlasInfo.lua` and used by a Blizzard window that loads on Forever. Sizes in pixels.

| Atlas | Size | Blizzard uses it for |
|---|---|---|
| `damagemeters-background` | 154x148 | Damage meter window, `Blizzard_DamageMeter/DamageMeterSessionWindow.xml:87` |
| `ui-damagemeters-header-bar` | 280x28 | Its header, same file `:15` |
| `UI-HUD-CoolDownManager-Bar`, `ui-damagemeters-bar-shadowbg`, `ui-damagemeters-bar-shadowedge` | 124x10, 128x14, 128x14 | Bar, its groove and its edge, `Blizzard_DamageMeter/DamageMeterEntry.xml:21-29` |
| `common-stat-bar-white`, `common-stat-bar-BG`, `common-stat-bar-Mask` | 480x30, 134x58, 134x58 | Rounded bar made for Forever, `Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml` |
| `common-dropdown-bg` | 68x68 | Menu background, `Blizzard_Menu/Mainline/MenuTemplates.lua:55`. **Its clear margins change with its height,** see below |
| `common-dropdown-a-button-settings-shadowless` | 27x27 | A gear, `Blizzard_DamageMeter/DamageMeterSettingsDropdownButton.xml:6`. In a frame of 24 by 24 its art is 17.5 by 16.7, and the middle of the art is 3 above that of the frame (measured) |
| `Options_List_Hover`, `Options_HorizontalDivider` | 187x21, 630x1 | Settings list, `Blizzard_Settings_Shared/Blizzard_CategoryList.lua:63`, `Blizzard_SettingsList.xml:19` |
| `auctionhouse-itemicon-border-white` | 136x136 | Item border that takes a tint, `Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml:43` |
| `coin-gold`, `coin-silver`, `coin-copper` | 20x20 | Coins, `Blizzard_MoneyFrame/Shared/MoneyFrame.lua:350` |
| `minimal-scrollbar-small-arrow-top`, with `-over` and `-down` | 17x11 | Upper arrow of the small scroll bar, `Dump/AtlasInfo.lua:2408-2410`. We have it beside "3 new" in the list of loot. **Clear margin not measured** |

- **Measure the clear margins of an atlas before you line something up with its edge.** No source tells them. Measured on 2026-12-27 in two screenshots of v0.0.13-alpha: `common-dropdown-bg` was laid 3 beyond the price row above and below, as the game does it with its menus. With a row 54 high the inner side of its line was 3.4 below the upper edge of the row and 8.4 above the lower one, with a row 106 high 4 and 10.4. So no fixed number makes up for them. The plate of the price row is made of plain textures instead.
- **The red X in both histories** is a file and no atlas, `Interface\Buttons\UI-GroupLoot-Pass-Up`, drawn at 12 by 12 and 24 by 24 to click. **Clear margin not measured** either. Check 10.5 of `extend-gold-tracker` looks whether it and the arrow above touch anything.
- To find others, search `Dump/AtlasInfo.lua`, then the Blizzard source. The dump also lists art of windows that Forever never loads: check `AllowLoadGameType` in that window's `.toc`.
- Atlases that come in quality colors, such as `bags-glow-green`, ignore the player's own colors (`Blizzard_Colors/Mainline/ColorManager.lua:154`). Tint white art instead. Exception: the glow on bag items in `Highlight.lua` uses them on purpose, so that it looks like the game's own glow on new items (decision 2 of `highlight-bag-items`). The preview on the options page draws the same glow.
- Before a design depends on an atlas, let the owner look at it. This line shows one on a gray square; `/reload` removes it:

  `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(300,200)f:SetPoint("CENTER")local b=f:CreateTexture(nil,"BACKGROUND")b:SetAllPoints()b:SetColorTexture(.3,.3,.3)local t=f:CreateTexture()t:SetAllPoints()t:SetAtlas("damagemeters-background")`

## Text

- Text Size runs from 86% to 200% (`Blizzard_SettingsDefinitions_Shared/Mainline/Text.lua:73`), the one on our options page too. A 12 point label becomes 24 high and twice as wide. This decides the layout more than anything else.
- The largest of our own fonts is 14. For a bigger amount take `NumberFontNormalLarge` (16) and set `fontString:SetFontHeight(ns.scale(24))` on every redraw and at our event `Baggregate.TextSize` (`Docs/SimpleFontStringAPIDocumentation.lua:519`). `ns.fitTexts` does it for the number and the title of a window. For what should grow half as fast, as the title does, pass 0.5 as the second value.
- Emphasis comes from size and color. There are no font weights to choose from, no letter spacing and no colored gradient in text. A text shadow is one hard copy with an offset.
- A player can pick a dark quality color. On a bar or an edge beside white text that is harmless; text in that color may become unreadable.

## Motion

| Means | How | Source |
|---|---|---|
| Fade, move, scale, tint | `CreateAnimationGroup`, then `CreateAnimation("Alpha")`, `"Translation"`, `"Scale"`, `"VertexColor"`; `SetDuration`, `SetSmoothing("OUT")`, `SetToFinalAlpha(true)` | `Docs/SimpleAnimatableObjectAPIDocumentation.lua:10`, `Docs/SimpleAnimGroupAPIDocumentation.lua:10`, `Docs/SimpleAnimAPIDocumentation.lua:386`; smoothing names in `Blizzard_SharedXML/UI.xsd:1503` |
| Number that counts up | `C_Timer.NewTicker(0.03, step, 10)` ends by itself, so it needs no `OnUpdate`. The two that we have are those of the radar and of the arrow to the beam. The last step writes the exact amount | `Docs/UITimerDocumentation.lua:22` |

- Smoothing is `NONE`, `IN`, `OUT`, `IN_OUT` or `OUT_IN`. There are no springs or custom curves.
- A new value stops the running animation and starts from what is shown.
- Do not use `UIFrameFadeIn`: it writes our frame into a table shared with Blizzard's code (`Blizzard_SharedXMLBase/FrameUtil.lua:5, 373`).
- No setting for less motion was found. `ShakeStrengthUI` covers shaking only (`Dump/CVars.lua:1370`). So keep motion short, and never let it carry information.

## Sound

`PlaySound(SOUNDKIT.NAME)` (`Docs/SoundDocumentation.lua:52`). Names in `Blizzard_SharedXML/Mainline/SoundKitConstants.lua`: `IG_MAINMENU_OPTION_CHECKBOX_ON` and `_OFF` (48), `IG_CHARACTER_INFO_TAB` (38), `LOOT_WINDOW_COIN_SOUND` (3).

Only after a click, never for an update. The game already plays a sound when bags open.

## Own files

- **We have four,** for beam, arrow and radar, because the client has no art for a light in the world: `images/Beam.tga` for the column and `BeamRay.tga` for every ray, 64 by 256 each, and `BeamArrow.tga` and `RadarRing.tga`, 64 by 64 each. `luajit tools/draw_beams.lua write` draws them. Change the script and never a picture: `tests/images_test.lua` compares the two. The first two are white with alpha and get their color with `SetVertexColor`. The arrow is white in a black edge, so that the color reaches only its head. The ring has its own colors. **A picture that is turned needs room:** nothing in it may be further from its middle than half its size, or it is cut off.
- Layers of one white picture make a light: black and wide below, then gold, then white and narrow. Without the black it is lost on snow and in the sky.
- Images: BLP, TGA or PNG, each side a power of two; PNG needs its extension in the path (wiki, `API_TextureBase_SetTexture`). Questie ships PNG files on this client. Ours are TGA with 32 bits, without compression.
- After a new picture the game has to be restarted. Whether `/reload` would do is not confirmed.
- An own image is one more file to draw, license and ship. White on transparent can be tinted and reused.
- Own fonts: avoid. One file rarely has Cyrillic, Korean and Chinese. `CreateFontFamily` takes a font per alphabet (`Docs/FontDocumentation.lua:10`) but nobody here has tried it.

## What the client cannot do

Leave these out of a mockup, because they promise something the game will not show: blurred shadows without a texture, blur behind a window, gradients with three or more colors or in a circle without a texture, font weights, letter spacing, gradient text, springs.

## Not confirmed

- The look of every atlas above, and whether Forever's version differs from Retail's
- Whether an atlas brings its own slice margins. `C_Texture.GetAtlasInfo(name).sliceData` tells (`Docs/TextureUtilsDocumentation.lua:75, 223`)
- How `SetGradient` combines with an atlas or a tint
- Whether digits have equal width. Right-align a number that counts, so it does not wobble

## Where the quality bar comes from

- Blizzard names less clutter and more room as aims of its modern interface ([post](https://worldofwarcraft.blizzard.com/en-us/news/23837944/get-into-the-grid-of-things-with-the-updated-ui-and-hud)). Its damage meter shows the recipe: rows of 24, a bar that shows the share, almost no frame.
- In search excerpts of forum threads, players praise Narcissus, Plumber and Dialogue UI for being clean, sleek, in the spirit of the game and easy to read. They complain about clutter, tiny text and mixed fonts. A handful of posts, not a survey.

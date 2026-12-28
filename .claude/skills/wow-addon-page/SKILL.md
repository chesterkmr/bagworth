---
name: wow-addon-page
description: Plans and checks the page of the Baggregate addon on CurseForge or another addon site, so that a player who sees it wants to install the addon and gets what the page promised. Covers the pitch, the order of the page, the shot list for the owner, settings for sharp screenshots, cropping and captions, the logo, the rules of CurseForge, and who does what. Use when planning or revising the page, choosing or cropping screenshots, making the logo, writing or reviewing the page text, and before an upload. Not for how a sentence reads (wow-addon-writing), windows inside the game (wow-addon-design), or packaging and tags (wow-addon-development).
---

# The page on addon sites

A listing shows little more than the logo, the name and the summary. Whoever clicks sees the first picture and the first lines. These five carry the page. Everything below them is for players who are interested already.

## The pitch

One main reason to install, then two or three more. Each is something the player gets, and something that the addon does today. Starting point, to be changed if the look at similar addons speaks for something else: first "see what your bags are worth", then gold per hour.

- Put the main reason into one sentence. The summary, the first picture and the first line all promise that same thing. The words differ, because CurseForge wants no summary that is copied out of the description.
- Say what sets us apart from the similar addons that were found. Never talk another addon down, also not in `page/plan.md`, which is public.
- No claims about downloads, users, tests or quality.
- Say "vendor price". That a vendor really pays it is still open, see `.claude/skills/wow-addon-development/references/release.md`.

## The files

The folder `page/` comes with the first run of `marketer`. It is public like the whole repo, and it is not in the zip.

- `page/plan.md`, by `marketer`: the version of the addon that the pictures show, then the pitch and why, with sources; the order of the page; the shot list; the chosen pictures, each with caption and alt text; the logo; what is open.
- `page/images/`, by `marketer`: the finished pictures, the logo and its source. Never an untouched screenshot.
- `page/curseforge.md`, by `writer`: the summary and the text of the page.

## Order of the page

1. The pitch, in one or two sentences, and the first picture
2. What you get, most used first, with the other pictures in between
3. What it needs, and what it does not do if a player would be disappointed otherwise
4. The commands, and where to report a problem
5. The two credits of README.md, and links at the very bottom

"Install" of README.md does not belong here: it sends players to a download on another site, which CurseForge does not allow.

## The shot list

Four to six pictures, in the order of the page. The first has to explain the addon without any text. The owner takes them with only this list at hand, so an entry leaves no question open. It has the name of the finished file, such as `1-bags.png`, so that the text can name its place early, and says

- in one sentence what the picture has to say
- which windows are open and how they are set, what has to be in the bags or the session, and where the mouse points
- where to stand: a calm, dark background, away from other players
- what must not be in it, and which part is kept after the crop

Starting list, checked against README.md and the code on 2026-12-28:

1. **What your bags are worth.** Combined bags, full, with many types and rarities and a high total. The price row above them, with the mouse away from it, so that it says "Sell Price" and the sum of everything.
2. **Point at a sign, and its items light up.** The same bags. The mouse is on a sign that has five to eight items in them, and the highlight is Glow, the default. A type such as Weapon shows several colors, a rarity only one. Only items in open bags light up.
3. **How much gold you make per hour.** The large gold tracker while farming, 20 minutes or more after Start, running and not paused, with coins and items in it.
4. **Where you did best.** The gold history with five sessions or more, because five rows are in sight, from different zones, and the best one on top. It shows names, see below.
5. **What a finished quest has left behind.** Close up: the light sign with the check, the mouse on that item, and its tooltip with the quest. Only a quest that was handed in with Baggregate installed leaves such an item, or the item starts a quest that is done already. After a login or `/reload` the check takes about five seconds. The caption must not sound as if the item could be thrown away.

For every picture:

- The mouse is away from our windows unless the entry says otherwise. In a history it brings a red X and a tooltip.
- Amounts and sessions come from real play. Never edit SavedVariables or a picture to get better ones.
- Only the game's own interface, and no other addon. TradeSkillMaster has to be off in the game's addon list too, or the row and the tracker show "Auction".
- The exception is a picture about "Auction" prices. Its caption has the credit "Pricing data from TradeSkillMaster (https://tradeskillmaster.com)".
- Nothing may look as if TradeSkillMaster or Blizzard endorsed us.

## No names

No picture shows the name of a character, another player, a guild or a realm, no chat and no note about a friend. Look at name plates, portraits, the group, the chat, and at item tooltips, which can say "Made by" or "Gift from" and a name.

Our own windows show the character's name only here (`HistoryWindow.lua` and `LootWindow.lua`, read on 2026-12-28):

- **Both histories:** in every row, in the small line below the place, after day and length, in the XP history after the levels too. Once more in the same line on top, below the place of the best session.
- **The list of loot of a saved session:** in the line below the place. That of the running session has no name, so take that one.

In a history no crop gets the names out without losing the rows. So choose: only the upper part, from the title down to the place of the best session, or the rows with a cover over each name. The cover is the last way: one plain area in the color of the ground beside it, as small as the name.

## Settings for sharp screenshots

The owner types these before the pictures, and the last column afterwards. It sets back what the game has at first.

| Before | Why | Afterwards |
|---|---|---|
| `/console screenshotFormat png` | At first it is "jpeg", which blurs small letters. That this client takes "png" is not confirmed: look whether the new file ends in `.png` | `/console screenshotFormat jpeg` |
| `/console screenshotQuality 10` | At first it is 3 of 10 | `/console screenshotQuality 3` |
| `/console HardwareCursor 0` | Only for pictures with the mouse in them. By its description the game then draws the cursor itself, and it can be in the screenshot. Not tried yet | `/console HardwareCursor 1` |

Seen on 2026-12-28 in `Resources/CVars.lua`, lines 928, 1342 and 1343, of `github.com/Ketho/BlizzardInterfaceResources`, branch `forever`.

- The files land in the game's folder `Screenshots`. The owner copies the good ones into another folder and names that one. No agent opens `Screenshots`.
- Alt+Z hides our windows too, so it is no help. Crop instead.
- If letters are too small on the page, take the picture again with a larger UI Scale, because no picture is ever enlarged.

## Working on a picture

Allowed: crop, scale down, a plain frame, a short caption beside or below, and the cover over a name. Not allowed: enlarge, recolor, repaint, or add, remove or move anything else that the game shows.

On Windows, in Git Bash. Tested on 2026-12-28 with a picture made for it:

```sh
IN="$(cygpath -w "<screenshot>")" OUT="$(cygpath -w "page/images/<name>.png")" \
CUT="400,200,800,500" WIDTH=800 COVER="" nice -n 19 powershell.exe -NoProfile -Command '
  $ErrorActionPreference = "Stop"; Add-Type -AssemblyName System.Drawing
  $shot = New-Object Drawing.Bitmap $env:IN
  $brush = [Drawing.Graphics]::FromImage($shot)
  foreach ($area in -split $env:COVER -ne "") {
    $x, $y, $w, $h = [int[]]($area -split ",")
    $brush.FillRectangle((New-Object Drawing.SolidBrush $shot.GetPixel($x - 1, $y)), $x, $y, $w, $h)
  }
  $x, $y, $w, $h = [int[]]($env:CUT -split ",")
  $width = [math]::Min($w, [int]$env:WIDTH); $height = [int][math]::Round($h * $width / $w)
  $part = $shot.Clone((New-Object Drawing.Rectangle $x, $y, $w, $h), "Format24bppRgb")
  $result = New-Object Drawing.Bitmap $width, $height, "Format24bppRgb"
  $edges = New-Object Drawing.Imaging.ImageAttributes; $edges.SetWrapMode("TileFlipXY")
  $pen = [Drawing.Graphics]::FromImage($result)
  $pen.InterpolationMode = "HighQualityBicubic"; $pen.PixelOffsetMode = "HighQuality"
  $pen.DrawImage($part, (New-Object Drawing.Rectangle 0, 0, $width, $height), 0, 0, $w, $h, "Pixel", $edges)
  $result.Save($env:OUT, [Drawing.Imaging.ImageFormat]::Png); "$width x $height"'
```

`CUT` is left, top, width and height in pixels of the screenshot. `WIDTH` is the width of the result, and never makes it larger than the cut. `COVER` holds the areas over names, written like `CUT` with a space between them, each in the color of the pixel left of its upper left corner. The screenshot itself stays as it is.

On a Mac, not tried yet. `sips` can draw no cover:

```sh
sips -s format png -c <height> <width> --cropOffset <top> <left> "<screenshot>" --out "page/images/<name>.png"
sips --resampleWidth <width> "page/images/<name>.png" # only to make it smaller
```

Open every result with Read, at the size that it has on the page: no name, no cut edge, and every number can be read.

## The logo

Our own shapes in HTML or SVG. Render them with the Chrome command under "Look at it" in `.claude/agents/designer.md`, with the window at 400 by 400 and the scale factor at 1, and only while the game is closed. Not tried yet, so check the size of the result. Then make a copy of 32 pixels with the command above and look at it: it still has to be recognizable.

Not the coin of the game that the TOC names as our icon, no art of Blizzard, and no words about quality.

## The rules of CurseForge

Read on 2026-12-28, here in our own words. **Read them again before the first upload.** `curl` gets these help pages. For another site, read its own rules first. What the project, the token and the first full release need is in `.claude/skills/wow-addon-development/references/release.md`.

From [Moderation Policies](https://support.curseforge.com/en/support/solutions/articles/9000197279):

- Everything is in English. Another language may only follow below the English text, and never in the name.
- The name has no name of a game or class in it and no version number.
- The summary is short, best one sentence, and not copied from the description. The description says concretely what the addon adds or changes.
- The logo has 400 by 400 pixels, is no single color and shows nothing copyrighted. No WebP, because of a known bug.
- No links to downloads elsewhere. Personal sites and pages on other hosts only at the bottom, and modest in size.
- Name, logo, summary and description are distinct, and not those of another project.
- Content of others needs a license that allows it, or permission, and in both cases a credit. So the page says that the item numbers in `GuardList.lua` are CC BY 4.0, with their credit, and the rest is MIT.
- A showcase picture that was made, edited or enhanced with AI and could mislead about the addon needs a clear, visible note.
- Every file has a changelog. No updates without real changes.
- If a project is rejected, do not delete it and upload it again.

From [Creating and submitting a project](https://support.curseforge.com/en/support/solutions/articles/9000197241-creating-and-submitting-a-project):

- A name that is taken is rejected.
- The summary is what the listings show.
- One main category and up to four more that fit.
- The gallery needs a picture only for texture packs and Sims projects. We want pictures although nobody asks for them.

From [Project Submission Guide and Tips](https://support.curseforge.com/support/solutions/articles/9000199552):

- The logo is square, a PNG, original, and no generic picture of the game.
- The summary says what the addon does, not who made it or for whom.
- Use screenshots from the game with the addon switched on.
- The text can be written in a visual editor or in Markdown. The source and the issue tracker have fields of their own.

From the [Code and File Safety Policy](https://support.curseforge.com/support/solutions/articles/9000305672) of 2026-12-16, read on 2026-12-28:

- The addon does what its description says. A feature that is not declared can be a reason for rejection, even a harmless one.
- Nothing is obfuscated, and no executables are in the file.
- A program that a feature needs is downloaded by the player. The page says what it is and why it is needed, with a disclaimer. For us that is the desktop app of TradeSkillMaster, without which there are no "Auction" prices.

From the [Mod Authors Terms](https://legal.overwolf.com/docs/curseforge/mod-authors-terms), read on 2026-12-28. Whoever uploads accepts them, so only the owner can do that:

- The author holds all the rights that the addon needs, and gives the credits that they require.
- Section 3.5(b), read literally, forbids distributing the addon in any other way than through the platform. The part about ending the agreement leaves distribution elsewhere open. Whether GitHub Releases go on beside CurseForge is the owner's decision, and only Overwolf can say for sure.

About texts written with AI we found no rule there. Other sites have begun to ask for a disclosure. Whether we say something is the owner's decision.

Not found out: limits in characters, picture sizes for the gallery, how long the review takes, and which categories there are for WoW addons.

## Who does what

`marketer` plans, `writer` writes the text around the same pitch, `reviewer` checks both against README.md and the code, the owner takes the screenshots, `marketer` gets them ready or asks for a retake, and the owner creates the project and uploads everything. No agent takes the screenshots, because software that controls the game could cost the owner the account.

When a release changes something that a picture shows, that picture has to be taken again.

## Check before you finish

- [ ] Every promise has a line in README.md or in the code
- [ ] Summary, first picture and first line promise the same thing
- [ ] No name in any picture, each one opened after its last change
- [ ] The credit is wherever "Auction" shows
- [ ] `page/plan.md` names the version that the pictures show, and what is open

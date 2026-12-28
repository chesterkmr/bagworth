# Examples from our own texts

The "before" lines are real, with the place they come from. Whatever is quoted or counted from `CHANGELOG.md` in here is from its version of commit 163ecdb, before it was rewritten on 2026-12-28. The "after" lines were written on the same day. CHANGELOG.md and README.md have changed since then, so they need not be there word for word.

## A whole release: v0.0.16-alpha

Before, `CHANGELOG.md`, 1,037 words with 22 bullets under six headings. Some of it, without the link to TradeSkillMaster:

> For WoW Forever. **"TSM" is now called "Auction".** It is the same price as before: the market value from the addon TradeSkillMaster, TSM for short. Point at "Auction", and a tooltip says what this price is and where it comes from.
>
> - **"Auction" stands wherever "TSM" stood:** in the price row, in the gold tracker, in the list of loot and in the tooltip of a saved session.
> - **Nothing else about the prices has changed,** neither what counts nor what is saved.
> - **A light strip and a tooltip** answer in the price row, in the large gold tracker, and in the list of loot on top and above the amounts.

After, about 110 words:

> The "TSM" price is now called "Auction". It's still the market value from the addon TradeSkillMaster, under a name that says what it is.
>
> - Point at "Auction" in the price row, the large gold tracker or the loot list, and a tooltip explains the price and where it comes from.
> - Both switches in the options are now called "Auction prices". Your setting is kept.
> - The tooltip of a small tracker now opens beside it if there's no room above or below. Before, it could cover the tracker.
>
> Coming from v0.0.15-alpha, `/reload` is enough. From anything older, restart the game.
>
> [How to install](https://github.com/chesterkmr/bagworth#install), and where to [report a problem](https://github.com/chesterkmr/bagworth#report-a-problem).
>
> Pricing data from TradeSkillMaster (https://tradeskillmaster.com).

What went, and why: the 14 bullets of "What you should know", because no player loses anything by them or has to do something. "Install" and "Problems", because a link does. "It's still the market value" stays although nothing changed there, since a new name makes people wonder whether the number is a new one too.

### The same text, corrected too far

Don't write this. Everything about the evening is made up.

> Big one today. "TSM"? Gone. It's "Auction" now. Same price. Better name.
>
> I kept mixing the two up while farming in Westfall last night, so yeah, that had to go. Point at it. Get a tooltip. Done.
>
> Happy farming!

It's shorter than ours and worse. The evening in Westfall is a lie, the fragments leave out where to point and what the tooltip is for, and nobody learns whether `/reload` is enough.

## Limits that belong in a changelog

Before, `CHANGELOG.md`, v0.0.15-alpha, two of ten bullets about the list of loot:

> - **A session keeps only its last 1,000 lines.** Older ones are gone for good. The window tells you only afterwards. The sums still count everything.
> - **Only the last 20 sessions keep their list,** all your characters together. When you save another one, the lowest of the others in the history loses its list for good. The one you have just saved always keeps it. Deleting a session brings no list back.

After:

> - Only your last 20 sessions keep their loot list, all characters together, and a list holds 1,000 lines at most. Older lists and lines are deleted for good, but the totals still count everything.

The player loses something here, so it stays, with "only", "at most" and both numbers. Which list goes first and what the window says about it can stay in `openspec/`.

## How to update

Before, `CHANGELOG.md`, v0.0.14-alpha, and almost word for word in v0.0.10-alpha, v0.0.12-alpha and v0.0.16-alpha:

> If you update from v0.0.13-alpha, `/reload` is enough: this version has no new files. If you update from an older version, restart the game completely, because `/reload` may not load the files that have come since then.

After:

> Coming from v0.0.13-alpha, `/reload` is enough. From anything older, restart the game.

Players need to know what to do. Why the game needs the restart doesn't change that.

## Words that nobody says

Before, `CHANGELOG.md`, v0.0.14-alpha:

> - **The ground behind the row is new:** dark and flat, with a thin bronze line around it. The soft shadow and the darker spot behind the price are gone.

After:

> - The price row has a new background, flat and dark with a thin bronze border.

"The ground behind the row" is how our build sheets talk. Whoever sees the new background doesn't need a list of what was there before.

## README.md

Before, `README.md`, "What it does", as of v0.0.16-alpha:

> - **Items without a vendor price light up too.** So you may see ten items light up of which only seven are in the price, and nothing says which. If none of them has a price, the row says "No sell price".

After:

> - Items without a vendor price light up too. They just don't add to the price.

The second sentence answers the question that the first one raises. "No sell price" explains itself once it's on the screen.

## Commit messages

| Commit | Before | After |
|---|---|---|
| 89575c4 | Describe the auction prices and their source for players and for later sessions (79) | Document the auction prices and their source (44) |
| 8cfa8d1 | Bring the texts about the auction prices in line with the review (64) | Document that tooltip sizes can be hidden (41) |
| f849cee | Place a tooltip without its size while the game hides that, and show none during a drag (87) | Two commits, "Avoid an error when the tooltip size is hidden" (46) and "Show no tooltip while a window is dragged" (41) |

The first two named their readers and the review instead of the content. The third needed 87 characters because it did two things. The first of the two has a reason that a subject can't hold, so it gets a body:

```
Avoid an error when the tooltip size is hidden

By its docs, the game may hide the size of its tooltip from addons once
it has shown an enemy in a fight. Comparing a hidden size raises an
error, so the tooltip then stays at the first place we try.
```

## Leave these alone

- `CHANGELOG.md`, v0.0.7-alpha: "When you point at a row of the bag panel, its items now stand out in your open bags and the other slots go dark. Before, neither could be seen." It says what the player sees and what was wrong.
- `Baggregate.toc`: "Vendor price of everything in your bags, plus your gold and XP per hour." One sentence, no hype.
- 8e498da: "Let new loot wait while the player reads the list". Anybody can tell what changed, in 49 characters.

## Corrections by the owner

Whenever the owner changes a text of the writer, the pair is added here, draft and final, with the date. `coder` does it, because `writer` doesn't edit skills. Nothing shows the owner's voice better, so these pairs count more than everything above.

Nothing here yet.

## Sources

- [Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing), Wikipedia: bold lead-ins, one shape for everything, naming what was kept. It describes and doesn't ban, and warns that hiding the signs doesn't make a text good.
- [Keep a Changelog](https://keepachangelog.com/en/1.1.0/): a changelog is for people and holds only what is worth noting, never the commit log.
- [Common Changelog](https://common-changelog.org/): the most important change first, one line for each, long explanations somewhere else.
- [How to Write a Git Commit Message](https://cbea.ms/git-commit/), Chris Beams: 50 and 72 characters, imperative, a body for what and why.
- [Pawn's version history](https://github.com/VgerMods/Pawn/blob/main/Version%20history.md): the best model from a person, since it's plain, uneven in length and says what to do when something is gone.

How long people make it, measured on 2026-12-28 in releases from before December 2022, and ours beside it. All are medians for one release, except the last column, which counts all entries, with us the numbered steps under "Install" too. The words were counted with another script than the one in the skill, which finds a few more.

| Addon | Words | Entries | Words per entry | Entries that start in bold |
|---|---|---|---|---|
| Pawn | 45 | 2 | 22 | 0% |
| Bagnon | 16 | 2 | 9 | 0% |
| OmniCC | 11.5 | 1 | 8 | 0% |
| Baggregate, up to v0.0.16-alpha | 542 | 17 | 29 | 98% |

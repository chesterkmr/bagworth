---
name: wow-addon-writing
description: Writes and edits the texts about the Baggregate addon that people outside the project read, so that they are short, specific and sound like a developer talking to players. Covers the changelog and release text, README.md, descriptions for addon sites and GitHub, the TOC note, commit messages, and answers to issues and pull requests, with what to leave out, which facts count, length and shape of each kind, and a check for repetition. Use when writing, shortening or reviewing any of these. Not for wording inside the game (wow-addon-design), plans, agent files or code comments.
---

# Writing for people outside the project

Read [references/examples.md](references/examples.md) before the first draft. It shows our own texts before and after, and it is the place for what the owner has corrected.

## The aim

One developer tells other players what's new. The text is short and specific, and the player can do something with it. Before you keep a sentence, ask whether you would say it in guild chat to somebody who wants to know what the update does.

Our older texts were correct and far too long. In CHANGELOG.md up to commit 163ecdb, the release text of v0.0.16-alpha took 1,037 words for a new label and a tooltip. Better wording wouldn't have fixed that, because most of it shouldn't have been there. The file was rewritten on 2026-12-28.

## Decide what stays out, before writing

This does more for a text than everything below it. Go through the facts and ask of each one what a player would do with it.

- A limit goes in only if the player loses something, has to do something, or would report it as a bug. That older sessions have no loot list goes in, because somebody will look for it. That a tooltip shows no amount doesn't.
- What hasn't changed stays out. The exception is data that players would worry about, as in "Your sessions are kept."
- Proposals list what the player loses or isn't told, and final reports list assumptions. Treat both as material. Most of it stays in `openspec/`, where it's already written down.
- A bug that never reached a release isn't a "Fixed" line, because no player has met it.
- How the work went stays out too: names of changes, task and check numbers, reviews, agents, sessions.

What you leave out goes into your report, one line each with the reason. Then the main session can object, and the player doesn't have to read it.

## Facts

They come from the brief, the diff, the specs or the code, and from nowhere else.

- Keep conditions and numbers, and the small words that go with them: "only", "about", "up to", "if". "At most 20" must not turn into "20".
- If a detail is missing, stay plain or report the gap. Don't fill it.
- Never invent testing, playing time, feelings, people who reported something, typos or jokes to seem human. Readers would be right to feel cheated.
- "I" is only for what the owner really did, decided or plans, and only if the brief says so.
- Never claim or hint that no AI was involved. If somebody asks, that question goes to the owner.

## How it reads

Start a bullet with what the player sees, or with Fixed, Added, "X now" or "X no longer". One fact per bullet is enough. If there's a second sentence, it gives a reason or tells the player what to do.

Don't start bullets in bold. In CHANGELOG.md up to commit 163ecdb all 186 did, and you noticed it before you'd read a word. That was corrected on 2026-12-28. Use bold at most once per release section, for something that breaks or gets lost.

Leave out headings while a section has fewer than eight bullets, and never put one above fewer than about four. Contractions are fine. Write whole sentences and keep the because, so and when in them, since a row of fragments is harder to follow than one long sentence. Let one bullet have five words and the next one thirty if that's what they need. Don't vary them just to vary them.

Say the thing itself. Usually that means dropping

- "not X but Y", unless readers really believe X
- a third item that's only there to make three
- ratings such as improved, robust or seamless
- a run-up before the news, and a last sentence that sums up or praises

Use the verbs players use. In our old texts a price "stands" in a line and a strip "answers". People say that the row shows a price and that a tooltip pops up.

Words of the game and of our windows are written as they appear on the screen, such as "Auction prices" or Reset. Look them up in the Lua files.

Dashes are fine too. If you replace them with commas one by one, you get two sentences glued together, so rewrite the sentence instead.

One hit of anything above may stand. Act when it repeats. If a text is already good, change nothing and say so.

## Kinds of text

| Kind | Length | Shape |
|---|---|---|
| Changelog, small release | one or two sentences | What's different, updating, links |
| Changelog, normal release | 40 to 150 words, 3 to 8 bullets | See below |
| Changelog, new window or other large feature | up to about 300 words | The same |
| README.md | aim below 1,500 words | What it does, what it looks like in use, install and update, commands, how to report a problem, license |
| Addon site, GitHub | one sentence as the summary, then a short page | What the player gets, most used first, then what it needs and the commands. The whole order for an addon site is in `wow-addon-page` |
| TOC note | one short sentence | Without the name of the addon, as now |
| Commit message | subject about 50 characters, never above 72 | See below |
| Issue or pull request | as short as the question allows | The answer first, then what happens next |

### Changelog and release text

The first sentence is the biggest change for the player, then come the bullets. Every section ends with a line on updating (`/reload` or restart, from which version). The lengths are a guide: never cut a warning about a loss.

Only the newest section has the links to "Install" and "Report a problem" in README.md, because the whole file is shown on one page. Whoever writes the next section moves them there. They are full addresses, since README.md isn't in the zip.

Leave released sections as they are unless the brief says otherwise.

The whole CHANGELOG.md is the release text. The owner's rules for it hold for README.md and site descriptions as well:

- Nothing about what was or wasn't tried in the game, and no claim that something was tested or works either (owner, 2026-12-24).
- What a tester reported stays "reported" until we've reproduced it.
- No version number of the game.
- Whatever speaks about prices from TradeSkillMaster has the credit "Pricing data from TradeSkillMaster (https://tradeskillmaster.com)". A link with these words does it too.

### README.md and addon sites

README.md is for somebody who decides whether to install the addon, or who has just done it. How it behaves in rare cases belongs in `openspec/`. Release texts link to its headings "Install" (with updating) and "Report a problem", so they keep these names.

However short it gets, README.md keeps two credits. The one for the item numbers of `GuardList.lua` (Efficient Games, CC BY 4.0, with both links, the link to the dataset and what was changed) is there because the license asks for it. The one for TradeSkillMaster comes with the sentence that Baggregate is neither from TradeSkillMaster nor endorsed by it, because its terms ask for the credit and forbid looking endorsed. Both are in `CREDITS.md` too, which goes into the zip, while README.md does not. Whoever changes a credit in one of the two files changes it in the other as well.

For an addon site, read `.claude/skills/wow-addon-page/SKILL.md` and `page/plan.md` first. They have the pitch, the order of the page and the rules of the site, also those about AI.

### Commit messages

Imperative, capital first letter, no period. If the why isn't obvious, add a blank line and a body wrapped at 72 characters that says what was wrong or missing, and why it matters.

Name the thing that changed. "In line with the review", "for later sessions" and "small findings" describe our workflow, and somebody who reads the log in a year can't use that. No mention of AI or Claude either (CLAUDE.md, "Commits").

### Issues and pull requests

Thank people by the name they use there, if there is one. As long as nobody has seen a fix work in the game, write "should be fixed in the next version".

## Check before you finish

Count, don't guess. This block is written for Git Bash and for a Mac. Run it in one go, with your file in the first line.

```sh
f=CHANGELOG.md # or README.md, or the file with your draft

# Words, bullets, and bullets that start in bold, for each "## " section
awk 'function show() { if (words) print words, bullets + 0, bold + 0, name }
  BEGIN { print "words bullets bold section"; name = "(top)" }
  /^## / { show(); name = substr($0, 4); words = bullets = bold = 0; next }
  /^ *[-*] / { bullets++ }
  /^ *[-*] [*][*]/ { bold++ }
  { sub(/^ *([-*]|#+|[0-9]+[.]) /, ""); words += NF }
  END { show() }' "$f"

# Phrases we repeat: how often, and in which lines. Of CHANGELOG.md only the newest section
awk 'BEGIN { n = split("nothing says|nothing in|nothing shows|as before|stays as|no longer|not only|what you should know", phrase, "|") }
  FILENAME ~ /CHANGELOG/ && /^## / && ++sections > 1 { exit }
  { line = tolower($0)
    for (i = 1; i <= n; i++) if (hits = gsub(phrase[i], "&", line)) { count[i] += hits; lines[i] = lines[i] " " NR } }
  END { for (i = 1; i <= n; i++) if (count[i]) print count[i] "x", phrase[i] ", line" lines[i] }' "$f"

# Length of the last commit subjects. For a draft: echo "Subject" | awk '{ print length($0) }'
git log -10 --format=%s | awk '{ print length($0), $0 }'
```

The output only points to lines. You decide whether something has to change.

Then read the text twice: against the source, for what you added and for anything important that got lost, and once as a player who knows nothing of the plan.

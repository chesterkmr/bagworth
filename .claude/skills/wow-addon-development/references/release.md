# Packaging and release

Tag, push, upload or create a project page only when the user explicitly asks for it.

Decided on 2026-12-23: the first version is `v0.0.1-alpha`, on GitHub Releases only. The license is MIT.

`v0.0.2-alpha` goes out on the owner's order of 2026-12-23 with the history, the glow, the loot counting and the vendor prices not yet confirmed in the game.

`v0.0.3-alpha` goes out on the owner's order of 2026-12-23 with the XP tracker, the new places of the windows, the history, the glow, the loot counting and the vendor prices not yet confirmed in the game.

`v0.0.4-alpha` goes out on the owner's order of 2026-12-23 with the notes and tooltips of group 8 of `keep-session-history`, and everything named for `v0.0.3-alpha`, not yet confirmed in the game.

`v0.0.6-alpha` goes out on the owner's order of 2026-12-25 with the settings page (checks 5.1 to 5.10 of `add-options-page`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.7-alpha` goes out on the owner's order of 2026-12-25 with the coin at the bags and the highlight fix (checks 4.1 to 4.6 of `add-bag-button`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.8-alpha` goes out on the owner's order of 2026-12-26 with the XP history (checks 5.1 to 5.7 of `keep-xp-history`), the dungeon signs (checks 1.1 and 5.1 to 5.5 of `mark-dungeons`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.9-alpha` goes out on the owner's order of 2026-12-26 with the item signs and the leftover quest items (checks 8.1 to 8.12 of `mark-item-types`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.10-alpha` goes out on the owner's order of 2026-12-26 with the marks for soulbound and BoE gear (checks 3.1 to 3.8 of `mark-boe-gear`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.11-alpha` goes out on the owner's order of 2026-12-26 with the price row in place of the bag panel (checks 9.1 to 9.12 of `add-highlight-row`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.12-alpha` goes out on the owner's order of 2026-12-26 without the tooltip about closed bags, with the checks 9.1 to 9.12 of `add-highlight-row` and what is open from the earlier versions not yet confirmed in the game.

`v0.0.13-alpha` goes out on the owner's order of 2026-12-27 with the second price from TradeSkillMaster (checks 6.2 to 6.9 of `add-tsm-prices`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.14-alpha` goes out on the owner's order of 2026-12-27 with the new spacing of the price row and the new place of the switch for TradeSkillMaster (looks 4.1 to 4.4 of `space-price-row`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.15-alpha` goes out on the owner's order of 2026-12-27 with the list of loot, the value from TradeSkillMaster in the gold tracker and the room in the windows (looks 10.1 to 10.17 of `extend-gold-tracker`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.16-alpha` goes out on the owner's order of 2026-12-27 with "Auction" in place of "TSM" and the source of the prices (looks 5.1 to 5.11 of `name-auction-prices`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.17-alpha` goes out on the owner's order of 2026-12-28 with plainer words for the texts in the game (looks 3.1 to 3.6 of `plain-texts`), the saving of sessions whose loot no vendor buys (looks 3.1 to 3.3 of `save-unpriced-sessions`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.18-alpha` goes out on the owner's order of 2026-12-28 with the new session at another dungeon (looks 5.1 to 5.4 of `split-sessions-at-dungeons`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.19-alpha` goes out on the owner's order of 2026-12-29 with the light beam and the radar (looks 12.1 to 12.10 of `mark-gathering-nodes`), and what is open from the earlier versions, not yet confirmed in the game.

`v0.0.20-alpha` goes out on the owner's order of 2026-12-29 with the light beam at every herb and vein and its new look (look 12.5 of `mark-gathering-nodes`), and what is open from the earlier versions, not yet confirmed in the game. The owner has seen the beam itself in v0.0.19-alpha, but not the radar.

`v0.0.21-alpha` goes out on the owner's order of 2026-12-29 with the skill, a color and an arrow for the light beam and the places of GatherMate2 (looks 9.1 to 9.6 of `add-skill-to-beam`), and what is open from the earlier versions, not yet confirmed in the game.

## Blockers before the first release

- [x] **The earnings tracker counts loot:** group 7 of `track-earnings`. Then add the tracker to `CHANGELOG.md`. Once the owner has seen in the game whether Kills includes the bonus for rested XP (7.1 of `track-xp`) and that of a group (7.5), tell `writer`, who decides whether README.md says it.
- [x] **Check the name once more.** Baggregate must still be free on CurseForge, Wago Addons and WoWInterface, and no other addon may use `/baggregate`. Checked on 2026-12-23: no addon with that name on Wago Addons and WoWInterface. CurseForge showed a bot check; the name was last seen free there on 2026-12-22. A search of public GitHub code found no other use of `/baggregate`, which does not cover every addon. After release, never rename the folder or the SavedVariables: players would lose their settings.
- [ ] **Confirm in game that vendors pay the listed price.** `v0.0.1-alpha` goes out with this point open, on the owner's order of 2026-12-23. If they do not, say so in the description. README.md says since 2026-12-28 that the game may list a price for an item that no vendor buys. The check should include such an item, for example Blinding Powder: compare what the price row, the gold tracker and the vendor say. The row counts 0 if the bags mark the item as having no vendor price, and the tracker always counts the listed one. The tracker only counts what is looted while a session runs, not what is bought or crafted. For such a piece in the first slot of the backpack, `/dump C_Container.GetContainerItemInfo(0,1).hasNoValue` tells it: with `true` and a listed price above 0 the two differ.

Needed only for CurseForge, later:

- [ ] **The user creates the CurseForge project.** Its ID goes in the TOC as `## X-Curse-Project-ID`.
- [ ] **The user stores a CurseForge API token** as the GitHub Actions secret `CF_API_TOKEN` and adds it to the release job: in `release.yml`, below `GH_API_TOKEN`, the line `CF_API_TOKEN: ${{ secrets.CF_API_TOKEN }}`. The packager reads it under that name, confirmed in `release.sh` of v2.7.0, line 506. Never ask for the token in chat and never write it to a file.
- [ ] **The first full release.** A project syncs to the CurseForge app once a file of the type "Release" or "Beta" is approved. Beta and alpha files reach only players who chose to receive them, and a project with only alphas is on the website only ([File & Project Types](https://support.curseforge.com/support/solutions/articles/9000197242), read on 2026-12-28). Another line on the same page still says that at least one "Release" is needed, so a full release is the safe way. All our tags so far are alphas, so this needs a tag without `-alpha` or `-beta`. When that happens is the owner's decision, and the point about vendor prices above should be settled first. Not found out: whether a project with only alphas appears in the search of the site.

Blizzard's [add-on policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534), read on 2026-12-28:

- An addon is free, without paid extras, and everyone can read its code.
- It does no harm to the realms or to other players, for example by flooding the chat or slowing down the game.
- It has no advertising in it, for anything.
- It does not ask for donations in the game. The project page may.
- Nothing in it goes beyond a Teen rating.
- Blizzard may switch off any function of an addon.

## How packaging works

`BigWigsMods/packager` builds the zip. Checked against `release.sh` of v2.7.0.

- The tag decides the kind of release: `v0.0.1-alpha` and `v0.1.0-beta` become a GitHub pre-release, `v1.0.0` a full one.
- It replaces `@project-version@` in the TOC with the whole tag, `v` included. Do not edit the version by hand.
- It recognises Forever from Interface 16xxx. No game version flag is needed.
- The zip holds one folder, named by `package-as`.
- It leaves out everything that starts with a dot. Any other new file or folder that players do not need goes in the `ignore` list in `.pkgmeta`.
- The whole `CHANGELOG.md` becomes the release text and goes into the zip, so keep it short. GitHub shows it as Markdown, and so does CurseForge, because `markup-type: markdown` is set below `manual-changelog` in `.pkgmeta`. Without that line the packager sends it there as plain text.
- A site without its ID in the TOC is skipped without an error. Wago Addons needs `WAGO_API_TOKEN` and `## X-Wago-ID`. v2.7.0 cannot upload Forever to WoWInterface.

## Release job

`.github/workflows/release.yml`, which only the user adds and edits, on github.com:

- A pushed tag `v*` makes the release. Started by hand, it only builds the zip.
- It first runs the checks of `ci.yml`. Change both together.
- The packager can write to the repo, so it is pinned to a commit. Read what changed before updating it.

Everything else on GitHub is done with `gh`, not by clicking on github.com, as the owner wants. `gh` has to be installed and signed in once with `gh auth login`, on the Mac (`brew install gh`) and on the Windows PC (`winget install --id GitHub.cli`).

- `gh workflow run release.yml --ref main` starts the job by hand.
- `gh run list --workflow release.yml` shows the `<id>` of each run, also of the one that a pushed tag started.
- `gh run watch <id>` waits until the run is done.
- `gh run view <id> --log` shows its log. The files in the zip are the lines with `adding: Baggregate/`.
- `gh release view <tag>` shows the kind of the release and its files.

## Each release

1. `writer` writes or finishes the section for the version at the top of `CHANGELOG.md`, by the skill `wow-addon-writing`, and takes "unreleased" out of its heading. The brief names the version, the commits since the last tag, and what the owner decided. In place of sections of its own it has the links to "Install" and "Report a problem" in README.md. They move there from the section before, because only the newest one has them. Sections older than about ten versions can go.
2. Only for the first release: let "Install" in README.md point to the zip on the Releases page.
3. Run `luacheck .` and every test in `tests/`.
4. Before the first release of something new, search `tests/` for "Not seen in the game". For each of these on which the feature stands, give the user one `/run` line for the chat that shows whether it is so. A feature whose first step is wrong otherwise fails for everybody, although every test passes. The user completes the smoke test. List anything untested, and name each open in-game check that concerns the player's amounts or data. Both go to the user only.
5. When the user asks for the release, push `main`, then start the release job by hand with `gh workflow run release.yml --ref main` and wait with `gh run watch <id>`. Its log, `gh run view <id> --log`, must show `Baggregate.toc`, the Lua files, `Fonts.xml`, `LootWindow.xml`, `Bindings.xml`, the four pictures in `images/`, `LICENSE`, `CREDITS.md` and `CHANGELOG.md` in the zip, and nothing else.
6. Create an annotated tag such as `v0.0.1-alpha` on that same commit and push it.
7. When the job of the tag is done, check with `gh release view <tag>` that the release has the zip and the right kind.

What release texts and README.md may say about tests, reports, the version of the game and TradeSkillMaster is in `wow-addon-writing`, under "Changelog and release text".

When the client's Interface number has gone up, check the addon and raise `## Interface` in the TOC, so that the game does not list it as out of date.

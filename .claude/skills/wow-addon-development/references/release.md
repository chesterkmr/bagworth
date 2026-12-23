# Packaging and release

Tag, push, upload or create a project page only when the user explicitly asks for it.

Decided on 2026-12-23: the first version is `v0.0.1-alpha`, on GitHub Releases only. The license is MIT.

`v0.0.2-alpha` goes out on the owner's order of 2026-12-23 with the history, the glow, the loot counting and the vendor prices not yet confirmed in the game.

`v0.0.3-alpha` goes out on the owner's order of 2026-12-23 with the XP tracker, the new places of the windows, the history, the glow, the loot counting and the vendor prices not yet confirmed in the game.

`v0.0.4-alpha` goes out on the owner's order of 2026-12-23 with the notes and tooltips of group 8 of `keep-session-history`, and everything named for `v0.0.3-alpha`, not yet confirmed in the game.

## Blockers before the first release

- [x] **The earnings tracker counts loot:** group 7 of `track-earnings`. Then add the tracker to `CHANGELOG.md`. Once the owner has confirmed the counting in the game (9.3, 9.4 and 9.7 of `track-earnings`), take the sentence "A tester has used it in the game, but whether it counts correctly is not confirmed yet." out of README.md and the part about loot out of the first paragraph of `CHANGELOG.md`. Once the owner has tried the history (group 7 of `keep-session-history`), take "A tester has used it in the game too, but whether it works as it should is not confirmed yet." out of README.md and the history out of the same paragraph of `CHANGELOG.md`. Once the owner has confirmed the notes and tooltips (group 9 of `keep-session-history`), take them out of the same paragraph. Once the owner has confirmed the glow (6.1 of `highlight-bag-items`), take it out of there too. Once the owner has confirmed the counting of XP (7.1 of `track-xp`), take the sentence "The XP tracker has not been tried in the game yet." out of README.md and the XP tracker out of the same paragraph of `CHANGELOG.md`, and write in the section "The XP tracker" of README.md whether Kills includes the bonus for rested XP. For the bonus of a group that waits for 7.5. Once the owner has confirmed the places of the windows (7.2 of `track-xp`), take them out of that paragraph too. That paragraph is always the one of the newest section; older sections keep theirs.
- [x] **Check the name once more.** Baggregate must still be free on CurseForge, Wago Addons and WoWInterface, and no other addon may use `/baggregate`. Checked on 2026-12-23: no addon with that name on Wago Addons and WoWInterface. CurseForge showed a bot check; the name was last seen free there on 2026-12-22. A search of public GitHub code found no other use of `/baggregate`, which does not cover every addon. After release, never rename the folder or the SavedVariables: players would lose their settings.
- [ ] **Confirm in game that vendors pay the listed price.** `v0.0.1-alpha` goes out with this point open and named in the release text, on the owner's order of 2026-12-23. If they do not, say so in the description. If they do, take the sentence "Whether a vendor always pays exactly that has not been checked yet." out of README.md and the same point out of the first paragraph of `CHANGELOG.md`.

Needed only for CurseForge, later:

- [ ] **The user creates the CurseForge project.** Its ID goes in the TOC as `## X-Curse-Project-ID`.
- [ ] **The user stores a CurseForge API token** as the GitHub Actions secret `CF_API_TOKEN` and adds it to the release job. Never ask for it in chat and never write it to a file.

Blizzard's [add-on policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) requires addons to be free, without paid extras, and their code to be readable.

## How packaging works

`BigWigsMods/packager` builds the zip. Checked against `release.sh` of v2.7.0.

- The tag decides the kind of release: `v0.0.1-alpha` and `v0.1.0-beta` become a GitHub pre-release, `v1.0.0` a full one.
- It replaces `@project-version@` in the TOC with the whole tag, `v` included. Do not edit the version by hand.
- It recognises Forever from Interface 16xxx. No game version flag is needed.
- The zip holds one folder, named by `package-as`.
- It leaves out everything that starts with a dot. Any other new file or folder that players do not need goes in the `ignore` list in `.pkgmeta`.
- The whole `CHANGELOG.md` becomes the release text and goes into the zip, so keep it short. GitHub shows it as Markdown; CurseForge would also need `markup-type: markdown` in `.pkgmeta`.
- A site without its ID in the TOC is skipped without an error. Wago Addons needs `WAGO_API_TOKEN` and `## X-Wago-ID`. v2.7.0 cannot upload Forever to WoWInterface.

## Release job

`.github/workflows/release.yml`, which only the user adds and edits, on github.com:

- A pushed tag `v*` makes the release. Started by hand, it only builds the zip.
- It first runs the checks of `ci.yml`. Change both together.
- The packager can write to the repo, so it is pinned to a commit. Read what changed before updating it.

## Each release

1. Write a section for the version at the top of `CHANGELOG.md`, for players, and take "unreleased" out of its heading. Move "Install" and "Problems" from the previous section into the new one and put the new zip name in: the whole file is the release text every time. Sections older than about ten versions can go.
2. Only for the first release: let "Install" in README.md point to the zip on the Releases page.
3. Run `luacheck .` and every test in `tests/`.
4. The user completes the smoke test. List anything untested. Name each open in-game check that concerns the player's amounts or data, to the user and in the first paragraph of the new section.
5. When the user asks for the release, push `main`, then start the release job by hand on `main`. Its log must show `Baggregate.toc`, the Lua files, `LICENSE` and `CHANGELOG.md` in the zip, and nothing else.
6. Create an annotated tag such as `v0.0.1-alpha` on that same commit and push it.
7. Check that the release on GitHub has the zip and the right kind.

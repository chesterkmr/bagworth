# Packaging and release

Tag, push, upload or create a project page only when the user explicitly asks for it.

Decided on 2026-12-23: the first version is `v0.0.1-alpha`, on GitHub Releases only. The license is MIT.

## Blockers before the first release

- [x] **The earnings tracker counts loot:** group 7 of `track-earnings`. Then add the tracker to `CHANGELOG.md`.
- [ ] **Check the name once more.** Baggregate must still be free on CurseForge, Wago Addons and WoWInterface, and no other addon may use `/baggregate`. Last checked 2026-12-22: no addon with that name on those three sites; the slash command was not checked. After release, never rename the folder or the SavedVariables: players would lose their settings.
- [ ] **Confirm in game that vendors pay the listed price.** If not, say so in the description. If they do, take the sentence "Whether a vendor always pays exactly that has not been checked yet." out of `CHANGELOG.md` and README.md.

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

1. Write a section for the version at the top of `CHANGELOG.md`, for players, and take "unreleased" out of its heading. Sections older than about ten versions can go.
2. Only for the first release: let "Install" in README.md point to the zip on the Releases page.
3. Run `luacheck .` and every test in `tests/`.
4. The user completes the smoke test. List anything untested.
5. When the user asks for the release, push `main`, then start the release job by hand on `main`. Its log must show `Baggregate.toc`, the Lua files, `LICENSE` and `CHANGELOG.md` in the zip, and nothing else.
6. Create an annotated tag such as `v0.0.1-alpha` on that same commit and push it.
7. Check that the release on GitHub has the zip and the right kind.

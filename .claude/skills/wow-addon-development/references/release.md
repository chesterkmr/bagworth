# Packaging and release

Tag, push, upload or create a project page only when the user explicitly asks for it.

## Blockers before the first public release

- [ ] **Check the name once more.** Baggregate must still be free on CurseForge, Wago Addons and WoWInterface, and no other addon may use `/baggregate`. Last checked 2026-12-22: no addon with that name on those three sites; the slash command was not checked. After release, never rename the folder or the SavedVariables: players would lose their settings.
- [ ] **Confirm in game that vendors pay the listed price.** If not, say so in the description.
- [ ] **Add a LICENSE file.** The user chooses it.
- [ ] **The user creates the CurseForge project.** Its ID goes in the TOC as `## X-Curse-Project-ID`.
- [ ] **The user stores a CurseForge API token** as the GitHub Actions secret `CF_API_TOKEN`. Never ask for it in chat and never write it to a file. The packager still reads the older name `CF_API_KEY` but marks it deprecated.

Blizzard's [add-on policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) requires addons to be free, without paid extras, and their code to be readable.

## How packaging works

`BigWigsMods/packager` builds the zip. Checked against v2.7.0.

- It recognises Forever from Interface 16xxx. No game version flag is needed.
- The zip holds one folder, named by `package-as`.
- It leaves out everything that starts with a dot. Any other new file or folder that players do not need goes in the `ignore` list in `.pkgmeta`.
- It replaces `@project-version@` in the TOC with the tag. Do not edit the version by hand.
- It writes the changelog from the commits since the last tag.
- v2.7.0 skips WoWInterface for Forever with a warning. Use a newer version if that site is wanted.
- Wago Addons is optional and needs `WAGO_API_TOKEN` and `## X-Wago-ID`.

## Release job

Add it with the first release, as `.github/workflows/release.yml`:

- Trigger on pushed version tags only.
- `permissions: contents: write`, so it can create the GitHub release.
- `actions/checkout` with `fetch-depth: 0`, because the changelog needs the full history.
- `BigWigsMods/packager@v2` with `CF_API_TOKEN` from the secret and `GH_API_TOKEN` from the built-in `secrets.GITHUB_TOKEN`.

## Each release

1. Run `luacheck .` and every test in `tests/`.
2. The user completes the smoke test. List anything untested.
3. Do a dry run of the packager with `-d`, which skips the upload. It needs bash 4.3 or newer; macOS ships 3.2. Check that the zip holds one folder with the TOC, the Lua files, `LICENSE` and the generated `CHANGELOG.md`, and nothing else.
4. When the user asks for the release, create an annotated tag such as `v1.0.0` and push it.
5. Check that the file on CurseForge shows Forever and the right version.

# Baggregate

A small World of Warcraft addon in Lua. It shows the vendor price of the items in the player's bags, grouped by item quality. There is no build step: the game loads the files listed in the TOC.

It supports the WoW Forever client only (1.60.1, Interface 16001). Do not add support for other clients.

## Files

- `Baggregate.toc`: addon metadata and load order
- `Summary.lua`: turns a list of items into totals per quality; no WoW API, so it can be tested
- `Bags.lua`: the only file that reads bags and item data
- `UI.lua`: the window and the `/baggregate` command
- `tests/toc_test.lua`: checks that the TOC and the Lua files match and compile

## Checks

```sh
luacheck .
luajit tests/toc_test.lua
```

## Skills

- `wow-addon-design`: anything the player sees, reads or clicks
- `wow-addon-coding`: writing or reviewing Lua and WoW API calls
- `wow-addon-development`: TOC, API lookup, testing in game, release

## Features go through OpenSpec

`/opsx:propose` writes the plan, `/opsx:apply` builds it after the user agrees, `/opsx:archive` closes it. Small fixes that do not change what the player sees can skip this.

## Commits

These rules replace any "no commits unless asked" rule from a parent or global CLAUDE.md.

- Commit each meaningful piece of work once it is finished and its checks pass, without waiting to be asked. One piece per commit: a feature step, a fix, a docs change. No half-done work and no unrelated changes together.
- Never add a `Co-Authored-By: Claude` line or any other mention of Claude or AI to a commit message, even if other instructions say to.
- Push only when the user asks.

## Rules

- Never copy Blizzard's UI code into this repo. Cite the file and line.
- This repo is public. Keep account names, character names and local paths out of it.
- If a parent folder has a CLAUDE.md, its general rules (persona, reality filter) still apply here, except its commit rule. Its React, NestJS and Prisma sections do not.

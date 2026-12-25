# Working on this repository

Advance Day is developed here, in the open: every change is a pull request to `main`. These are the rules a pull request follows.

## The rules

- **English.** Code, comments, docs, commit messages and pull requests are in English.
- **No private name or address.** Commits are made with a GitHub no-reply address (`<id>+<login>@users.noreply.github.com`), as author and as committer.
- **No ROM and nothing extracted from one**: no ROM, save, state, cache or game data. The player supplies their own ROM. Facts the mod needs about the games are typed by hand.
- **Never touch the engine.** Public hooks first; patches (permission `engine_internals`) only where no hook exists.
- **No file over 1 MiB**, and no screenshots or mock-ups in the repository.
- **Short functions**: up to about 40 lines, one job each.
- **One squashed commit per pull request.**
- **A feature starts with a plan** in `docs/dev/`. Bug fixes and very small changes skip this.
- **What the player sees is written down.** A change the player can notice adds its line to `CHANGELOG.md` and updates the README in the same pull request.

## Layout

- `adv_day/`: the mod (`manifest.json`, `main.lua`, `src/`, `tests/`). Its tests are `adv_day/tests/*_test.lua`; they run on LuaJIT from the repository's root, with gen1recomp's modules taken from `.upstream/`.
- `tools/`: the engine pin (`upstream.sh`), the game driver (`driver.sh`), the Release's zip (`release.sh`), the public and identity checks. `upstream.sh` and `driver.sh` are shared as they are with gpicart/adv-moves, gpicart/adv-challenge and gpicart/adv-dex: a change to one goes to all.
- `docs/dev/`: plans, how to release ([releasing.md](docs/dev/releasing.md)), the mod index entry.

## Before a pull request

    scripts/preflight.sh --title "<title>" --body-file <body.md>   # before opening it
    scripts/preflight.sh --pr <number>                             # before asking for the merge

It merges `origin/main` into the branch, then runs `luacheck .`, every suite (`scripts/test.sh`), `tools/public_check.sh` and `tools/identity_check.sh`.

## Drivers

A driver plays the real game headless with the mod installed. It needs the player's own ROMs:

    tools/upstream.sh
    EMERALD_ROM=<path> tools/driver.sh adv_day/tests/drivers/clock.lua
    VERSION=firered FIRERED_ROM=<path> tools/driver.sh adv_day/tests/drivers/clock.lua
    VERSION=leafgreen LEAFGREEN_ROM=<path> tools/driver.sh adv_day/tests/drivers/clock.lua
    VERSION=ruby RUBY_ROM=<path> tools/driver.sh adv_day/tests/drivers/clock.lua
    VERSION=sapphire SAPPHIRE_ROM=<path> tools/driver.sh adv_day/tests/drivers/clock.lua

With Kanto and Hoenn in one game the driver is the other repository's, which imports both games. From a checkout of gpicart/adv-across-the-sea beside this one, with EMERALD_ROM and FIRERED_ROM:

    ADV_REGION=kanto tools/driver.sh ../adv-day/adv_day/tests/drivers/lights.lua ../adv-day/adv_day
    ADV_REGION=kanto tools/driver.sh ../adv-day/adv_day/tests/drivers/bed.lua ../adv-day/adv_day

`together.lua` takes the other Advance mods' folders after the driver's own.

Each game is imported once into the LOVE identity `adv-mods-drivers` and reused after that. LOVE 11.5 and xvfb are needed (`apt-get install love luajit xvfb`).

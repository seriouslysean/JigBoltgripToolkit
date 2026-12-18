# Jig Boltgrip's Toolkit library

Three Lua files, embedded by every toolkit addon: `JigBoltgripToolkit.lua`, the core that exists once per game session, through LibStub (`JigBoltgripToolkit-2.0`); `Work.lua`, which each addon loads into its own namespace to get `ns.toolkit`; and `Share.lua`, sharing, which only an addon that shares loads after it. Client: WoW Forever 1.60.1 (Interface 16001). Blizzard's UI source for this client: [Gethe/wow-ui-source, `forever` branch](https://github.com/Gethe/wow-ui-source/tree/forever).

How every toolkit addon is written, this library included, ending with the checklist before a release: [docs/rules.md](docs/rules.md). What the client does, and how to act on Blizzard's UI without taint: [docs/game.md](docs/game.md). Every choice across the toolkit and its modules, one file each with dates, cited reasons, versions and tests: [docs/decisions/](docs/decisions/README.md); module sessions add theirs there.

## Rules

- Any change to the core raises its `MINOR`. Every addon then takes the identical files; copies never differ at the same `MINOR`. A call of the core is never removed or renamed (`tests/public-api.txt`); `Work.lua` and `Share.lua` call only those.
- A newer core can load after an older one has modules and commands registered. State lives on the library table (`lib.modules`, `lib.commands`) and is kept with `lib.x = lib.x or {}`; behavior that older hooks rely on goes in methods, so it runs the newest code. `Work.lua` keeps its state in its own tables, one set for each addon.
- Blizzard's templates, Settings initializers, global strings and chat colors only. Mark any copied value with the file it came from.
- The only globals are the slash commands, the binding header, the three addon menu functions and one named frame, all the core's (see `.luacheckrc`); the work file sets only each module's slash word and saved variables.
- Comment why, briefly.

## Checks

Run before every commit; see `README.md`, "Checks". The checks run on PUC Lua 5.1, the client's and CI's; `tools/setup-lua.sh` builds it with CI's busted and luacheck.

# Jig Boltgrip's Toolkit library

Three Lua files embedded by every toolkit addon. `JigBoltgripToolkit.lua` is the core, which exists once per game session through LibStub (`JigBoltgripToolkit-2.0`). `Work.lua` loads into each addon's own namespace as `ns.toolkit`. `Share.lua` holds sharing, and only an addon that shares loads it, after `Work.lua`.

The client is WoW Forever 1.60.1 (Interface 16001), and Blizzard's UI source for it is [Gethe/wow-ui-source, `forever` branch](https://github.com/Gethe/wow-ui-source/tree/forever).

| Read | For |
|---|---|
| [docs/rules.md](docs/rules.md) | How every toolkit addon is written, this library included, with the release checklist |
| [docs/game.md](docs/game.md) | What the client does, and how to act on Blizzard's UI without taint |
| [docs/decisions/](docs/decisions/README.md) | Every choice across the toolkit and its modules, and where a module's new one goes |

## Rules

- Raise the core's `MINOR` with any change to it, so copies never differ at the same `MINOR` ([rules.md](docs/rules.md), "Versions").
- Never remove or rename a core call, and have `Work.lua` and `Share.lua` call only those in `tests/public-api.txt`.
- Keep state on the library table (`lib.modules`, `lib.commands`) with `lib.x = lib.x or {}`, because a newer core can load after an older one has registered modules and commands.
- Put behavior that older hooks rely on in methods, so it runs the newest code.
- Keep `Work.lua`'s state in its own tables, one set for each addon.
- Use only Blizzard's templates, Settings initializers, global strings and chat colors, and mark any copied value with the file it came from.
- Add no global beyond the slash commands, the binding header, the three addon menu functions and two named frames, all the core's (`.luacheckrc`), and each module's slash word and saved variables, which the work file sets.
- Say why in a comment, briefly.

## Checks

Run only the specs that cover your change while you work. Leave `scripts/check` to the push, whose hook runs it once ([README.md](README.md), "Checks").

# Jig Boltgrip's Toolkit

The code that Jig Boltgrip's addons for WoW Forever share. You don't install it: pick an addon below.

For developers: each addon embeds a core, loaded once per game session, a work file, loaded into the addon's own namespace, and, only if it shares data with other players, a sharing file.

## Modules

> I make single purpose addons that are small, well tested and solve a real problem I've run into.

| Module | What it does |
|---|---|
| [Recipe Vacuum](https://github.com/seriouslysean/RecipeVacuum) | Remembers the recipes you come across and where you saw them |
| [Tackletron](https://github.com/seriouslysean/Tackletron) | Keeps your pole, lure and food handy for fishing |
| [Sparklescope 6000](https://github.com/seriouslysean/Sparklescope6000) | Makes the things you gather easy to spot |
| [Buzzbuckle](https://github.com/seriouslysean/Buzzbuckle) | Tells you which creatures might have what your quest needs |
| [Buffulator](https://github.com/seriouslysean/Buffulator) | Buffs players who need yours and thanks those who buff you |
| [Omniadjustor](https://github.com/seriouslysean/Omniadjustor) | Disenchants, picks locks and reads scrolls from your bags with one key |
| [Transmogocle](https://github.com/seriouslysean/Transmogocle) | Spots the looks you have not collected |
| [Druidic Manalyzer](https://github.com/seriouslysean/DruidicManalyzer) | Watches your mana while you are shapeshifted |
| [Grab-o-Matic](https://github.com/seriouslysean/GrabOMatic) | Sells junk and repairs your gear at a vendor |
| [Pocket Posturizer](https://github.com/seriouslysean/PocketPosturizer) | Opens a wheel of emotes with one key |
| [Bindarang](https://github.com/seriouslysean/Bindarang) | Sets out your gamepad action bars and puts them back |

Each module's README follows `tests/readme-template.md`.

## Docs

| Doc | What it holds |
|---|---|
| [docs/rules.md](docs/rules.md) | How every module is written, ending with the checklist before a release |
| [docs/game.md](docs/game.md) | What the client does, and how to act on Blizzard's UI without taint |
| [docs/options.md](docs/options.md) | Options pages |
| [docs/sharing.md](docs/sharing.md) | Sharing between players of one module |
| [docs/setup.md](docs/setup.md) | Taking a newer kit, test copies and logs |
| [docs/assets.md](docs/assets.md) | Logo, icon, page images, project page and translations |
| [docs/lingo.md](docs/lingo.md) | How the game names a device and words its text |
| [docs/decisions/](docs/decisions/README.md) | Every choice, one file each |

## What it gives a module

- One "Jig Boltgrip's Toolkit" category in Blizzard's Settings panel, with a page per installed module.
- Slash commands: `/boltgrip <name> <command>` and `/<name> <command>`, with a `help` command built from the module's command table.
- A Commands section on each module's page, built from the same table.
- A window with selectable text, for copying text out of the game.
- Sharing between players of one module: party, raid, guild and friends.
- A shared key binding header, `BINDING_HEADER_JIGBOLTGRIPTOOLKIT`.

## Using it in a module

Embed `LibStub` and the kit's three files, and load them before the module's own files:

```
Libs\LibStub\LibStub.lua
Libs\JigBoltgripToolkit\JigBoltgripToolkit.lua
Libs\JigBoltgripToolkit\Work.lua
```

A module that shares finds also embeds ChatThrottleLib and loads `Libs\JigBoltgripToolkit\Share.lua` after it and `Work.lua` ([docs/sharing.md](docs/sharing.md)). No other module lists either.

Set `## Category: Jig Boltgrip's Toolkit` in the TOC. `Work.lua` sets `ns.toolkit`, so no file looks the kit up. Then, once saved variables have loaded:

```lua
local toolkit = ns.toolkit
-- The class (a RAID_CLASS_COLORS key) colors the module's name in chat.
local module = toolkit:RegisterModule(addonName) -- the record NewModule made at file load, so a file can name the module before settings
-- The whole page is data: the kit builds every row, in one order, from Blizzard's controls.
toolkit:BuildOptions(module, savedTable, {
	{ heading = L["Thing Sources"], place = "sources", rows = {
		{ kind = "choice", key = "level", label = L["Thing Sources"], default = toolkit.SOURCE_LEVEL.FRIENDS,
			values = toolkit:SourceChoices({ self = L["Only track things you find yourself."],
				friends = L["Track things you, your party, your guild and your friends find."] }) },
	} },
	{ heading = L["Things"], place = "features", rows = {
		{ kind = "checkbox", key = "record", label = L["Record Things"], default = true, tooltip = L["Remember the things you see."] },
	} },
})
toolkit:RegisterCommands(module, { -- the kit adds the "open the options" entry and help
	{ action = "go", description = L["Do the thing"], run = function() end },
})
toolkit:FinishModule(module)
```

- Never add a row by hand. The conformance check rejects it.
- Row kinds, fields and the section order are in [docs/rules.md](docs/rules.md), "Options".
- A command entry is `{ action, usage, description, note, run, troubleshooting, label, button }`.
- Entries marked `troubleshooting = true` show in the chat help only.

## Versions

Every module carries its own copy of the three files, LibStub keeps the newest core loaded and each module's work file runs in that module only. [docs/rules.md](docs/rules.md), "Versions", says how the files change.

## Checks

- `scripts/check` runs every check, which the pre-push hook and CI also run.
  - Lua 5.1 syntax, ShellCheck, shfmt, actionlint and luacheck.
  - File modes, the comment rule and client calls on the three kit files.
  - The voice and other-addon checks and the specs (busted).
- Turn the hook on once per clone with `git config core.hooksPath .githooks`, unless the machine's own pre-push hook already runs `scripts/check`.
- Each module runs the kit's shared check from its embedded copy, `Libs/JigBoltgripToolkit/tests/module-check.sh`, through its own `scripts/check`.
- A module's CI calls the shared workflow `.github/workflows/module-ci.yml` at a pinned commit.
- A new module starts from `skeleton/`.

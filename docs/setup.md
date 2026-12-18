# Moving off the one-file kit (core MINOR 113)

For a module that embeds the one-file kit (`JigBoltgripToolkit-1.0`). The kit is a core, `JigBoltgripToolkit-2.0`, `Work.lua`, which sets `ns.toolkit`, and `Share.lua` for a module that shares ([rules.md](rules.md), "Versions"). Calls on `ns.toolkit` stay as written.

1. Copy `JigBoltgripToolkit.lua`, `Work.lua`, `Share.lua` and the shared files of `tests/` byte for byte into `Libs/JigBoltgripToolkit`.
   - For a module already on `JigBoltgripToolkit-2.0`, `tools/sync-modules.sh` does this step and the opening of `AGENTS.md`. It skips a module on the one-file kit.
   - Shared: `stubs.lua`, `conformance.lua`, `module-check.sh`, `check-steps.sh`, `deploy.sh`, `deploy-deck.sh`, `agents-opening.md`, `deprecated.lua`, `globalstrings.lua`, `clientapi.lua`, `listing.lua`.
2. In the TOC, add `Libs\JigBoltgripToolkit\Work.lua` on the line after `JigBoltgripToolkit.lua`, before the module's own files.
   - A module that shares adds `Libs\JigBoltgripToolkit\Share.lua` on the line after that.
3. In `Core.lua`, delete `ns.toolkit = LibStub("JigBoltgripToolkit-1.0")`. Keep `local toolkit = ns.toolkit`.
4. Fix the specs:
   - Each load of the addon makes its own `ns.toolkit`. Place a stand-in on the load under test's, or on `LibStub("JigBoltgripToolkit-2.0")` for a core function (`tests/public-api.txt`).
   - Break the code each such spec guards. See it fail.
   - A spec that loads the kit file directly loads the work file after it, with `assert(loadfile(repo .. "/Libs/JigBoltgripToolkit/Work.lua"))(addonName, ns)`. Make `ns` first. Replace `ns.toolkit` after.
   - In a module that shares, such a spec loads `Share.lua` the same way, right after `Work.lua`.
5. Update the `Libs/JigBoltgripToolkit` row in the module's `AGENTS.md`, and its `docs/dev.md` where it calls the kit one file.
6. Run `scripts/check`.

- A module still on the one-file kit works beside a moved one, with two toolkit pages.
- Release the first module on the new form before a second module's first release.

# Adopting MINOR 129

For a module whose heading is a global string (`FISHING`, `COMBAT_LABEL`, `GENERAL`).

- `BuildOptions` refuses a section with no heading, other than the lead block.
- A spec that builds the page without `tests/stubs.lua` has no global strings. Its heading is nil.
- Set those globals from `Libs/JigBoltgripToolkit/tests/globalstrings.lua` in that spec before the page is built (Tackletron 117630c).

# Adopting MINOR 57

For a module that embeds an older kit. Do the steps in order, running `scripts/check` after each. An old `-1.0` call keeps working until moved.

1. Module record, `Say`, `Trace`. At the top of `Core.lua`, once:

   ```lua
   ns.module = toolkit:NewModule(addonName, "DRUID")
   toolkit:Say(ns.module, ns.voice.intake, count, name)   -- a first argument of 1 picks the entry's reportOne
   toolkit:Trace(ns.module, "SEEN %s closed", window)     -- formats only while logging
   ```

   - `RegisterModule(addonName)` in `Settings.lua` adopts the same table, with no class argument.
   - A `Voice.lua` entry written `{ noise, report }` becomes `{ noise = ..., report = ... }`.
   - Delete: `ns.device`, `ns.logModule`, the local `device` stand-ins in `Troubleshooting.lua`, `ns.title`, `ns.Say`, `ns.Trace`, `ns.Log` (use `toolkit:Print`), every `if ns.module` guard, `ns.module = ...` in `Settings.lua`.
2. Secret values and GUIDs: `toolkit.Readable(v)`, `toolkit.Describe(v)`, `toolkit.GUID(guid)`.

   ```lua
   local unitType, npcID = toolkit.GUID(guid)   -- nothing when the GUID is nil or hidden; npcID is a number or nil
   ```

   - `Readable(v)` is false for nil and for a hidden value. A nil that was passed on before is now skipped.
   - Delete: bare `issecretvalue` tests, `ns.Readable`, `ns.Hidden`, `Describe`/`Text`/`Is` helpers, hand-made `strsplit("-", guid)` with `tonumber`.
3. Gamepad check: `toolkit.IsGamepadUI()`. Delete `GamepadStyle` and unguarded `InputUtil.IsGamepadUIEnabled()`.
4. Commands: `toolkit:RegisterCommands(module, entries)`. The kit inserts the options entry first.
   - Delete the `{ action = "" }` entry and `L["Open the options"]` in `Locales/enUS.lua`. A table that keeps its own `""` entry keeps it.
   - Pass a slash word that is not the addon's name in lower case once, as `NewModule`'s third argument.
5. Say once: `toolkit:SayOnce(ns.module, db, "soundTold", ns.voice.sound)`. Delete the `if not db.xTold then db.xTold = true; Say(...)` blocks.
6. Working build: `toolkit:StartLog(...)` calls `EnableWorkingBuild`. Delete every `EnableWorkingBuild()` call.
7. Saved data. Delete the schema loop, the defaults loop and the newer-save guard:

   ```lua
   EventUtil.ContinueOnAddOnLoaded(addonName, function()
   	local db = toolkit:LoadSaved(ns.module, addonName .. "DB", {
   		schema = SCHEMA, migrations = migrations, defaults = defaults,
   		legacy = function(saved) return saved.sources and 1 end,   -- only for a save with no schema number
   	})
   ```

   - `migrations[step](db, characterDb)` runs for each step above the saved number, in order. The number is saved after each.
   - `character = "GlobalName"` and `characterDefaults` load a per-character table, passed as the second argument.
   - Steps that touch only that table go in `characterMigrations[step](characterDb)`. Each character runs them from its own number. An account step reaches only the character logging in when it runs, so a character's setup goes here.
   - A save from a newer build is left alone. The module runs on an empty copy, does not share, and the player is told each login.
   - A save that is not a table is set aside under `setAside` in a fresh table, and the module starts as on a first run. The player is told once.
   - Each line is the module's voiced `newer` or `unreadable` (`{ noise = ..., report = ... }`) when given. A string is printed plain. Else it is the kit's plain one.
   - Name the saved variable `addonName .. "DB"`. Conformance bans the addon's name in strings.
8. Event frames: a table keyed by event, each value `function(...)` taking the event's own arguments.

   ```lua
   toolkit:EventFrame(ns.module, { LOOT_CLOSED = function() ... end })
   ```

   - Delete every `CreateFrame("Frame")` made to listen, its `RegisterEvent` lines and its `SetScript("OnEvent")`, debug blocks included.
   - Conformance fails a module file that contains `SetScript("OnEvent"` or `WatchEvents(`.
   - For several events with one body, build the handlers in a loop, `handlers[event] = function(...) Body(event, ...) end`.
   - `options.later = { EVENT = true }`: an event registered and unregistered while something waits. Keep the returned frame.
   - `options.unit = { UNIT_AURA = "player" }`: a unit event.
   - For a frame that is also a window, move its events to an `EventFrame`, registered from its `OnShow`/`OnHide` (Recipe Vacuum's place menu, `GLOBAL_MOUSE_DOWN`).

## Check

- A spec that replaced `ns.Say`, `ns.Trace` or a frame's `script` replaces `ns.toolkit` with a proxy, `setmetatable({ Say = ... }, { __index = ns.toolkit })` (Recipe Vacuum's `tests/simulate_spec.lua`).

# Rules

How every Jig Boltgrip's Toolkit addon is written: the ethos, Lua practice, WoW addon standards, then the checklist before a release.

- Each rule names what enforces it: the kit at runtime, the shared conformance test, or review.
- A module's `AGENTS.md` adds only what is specific to that module and links here.
- Worked examples: [Recipe Vacuum](https://github.com/seriouslysean/RecipeVacuum) and Tackletron.

# Part 1. Ethos

These rules outrank everything below, and the first three outrank the rest.

1. Fit WoW. Follow the game's design language: Blizzard's templates, atlases, fonts, colors, global strings, enums and APIs, on Forever's own frames. Where standing out and matching the game pull apart, match the game. Enforced by: review, conformance.
2. Stay consistent. The kit holds the shared way; every module follows it. Enforced by: the kit, conformance, review.
3. Be clear. Every label, line and doc says one thing plainly. Enforced by: conformance, review.
4. Do one job the game leaves undone, well. Anything outside it is left out or becomes its own module. Enforced by: review, quality bar.
5. Keep it simple. Enforced by: review.
   - The smallest version that does the job; one place for each thing.
   - Data in tables, not branches, once a table has more than one reader or more than a few entries.
   - Duplicate only for a measured hot path, and ask first.
   - Share only code with the same semantics. A helper moves to the kit when two or more modules need it.
   - No parameter nobody passes. A one-caller helper stays only when its name carries an idea; a module's interface functions stay.
6. Work from data. Behavior comes from tables and the game's data. A reading of the source or a simulation only predicts: where the game can be asked, ask it first. Enforced by: review.
7. Write as one author. Enforced by: conformance, luacheck, review.
   - One way to write each job. Parts share a shape only where their jobs are alike; no field or twin method for symmetry.
   - Docs, decision records and comments are imperative, in one voice: no third person, no attribution or quote of who decided (decision 0081).
8. Follow the game's patterns. Enforced by: conformance, review.
   - Blizzard's own code is the default and needs no citation; game data and our in-game tests are the other evidence.
   - Nothing names another addon as a source, model or comparison (decision 0086). Embedded libraries with their licenses, development tools, game-data sites and run-time compatibility checks may be named.
   - Cite an outside data source where its numbers are used (the data tool, the generated file's header, the docs), never in code comments.
   - Nothing custom without a real need. Use Blizzard's form (Part 3, "Blizzard's form") wherever it works on this client.
   - A departure needs a measured reason and the owner's approval before it is built on. Another addon doing something is not a reason.
   - Record it under "Departs from Blizzard" in the module's `docs/design.md`: Blizzard's way, ours, the measurement with build and device, the approval date, what would let the module return.
9. Stay quiet. Speak only when the module did something the player wants to know, in plain game words and the machine voice (Part 3, "Voice"). Enforced by: conformance, quality bar.
10. Serve both inputs. Enforced by: review, quality bar.
    - Mouse and keyboard and gamepad are both first-class. Never break the controller.
    - Only an extra beside the main feature may be mouse and keyboard only, and it never gets in the controller's way.
    - No minimap icons. No release until both are checked in game.
11. Self found and friends first. Enforced by: review.
    - Public data (included tables, outside databases) is opt-in. The source choice defaults to Friends where the module shares, else Self Found.
    - Exceptions, shipped on for everyone with no Public level: Sparklescope 6000's chest list (its `docs/design.md`, "How each kind is recognized") and Tackletron's zone fishing levels, for the zone the player stands in.
12. Test only known bugs (Part 2, "Tests"). Enforced by: review.
13. Docs hold the why. Reasons, decisions and history live in the docs; a comment gives the reason only (Part 2, "Comments"). Enforced by: conformance (history words), review.
14. Guard only what is real. Enforced by: review.
    - Build no guard for a failure nobody has seen: record it as a known risk with what would make it real.
    - A case other developers' shipped code shows is real counts as seen. Correctness, taint and conformance are never deferred.
    - Delete a guard only when a caller you can point at makes the bad value impossible.
    - Keep a guard on a game function that may be absent, a value the client may hide, or a second copy of the kit. A fallback whose value is data (`or 0` for a saved key) stays.

## Look before designing

- Before building a surface, list what Blizzard's equivalent does for the player, from its source, and hold ours to that list.
- Look first at Blizzard's UI source ([Gethe/wow-ui-source, `forever`](https://github.com/Gethe/wow-ui-source/tree/forever)), Forever's strings ([Ketho/BlizzardInterfaceResources, `forever`](https://github.com/Ketho/BlizzardInterfaceResources/tree/forever), `Resources/GlobalStrings/enUS.lua`) and the game itself.
- Then see how installed addons handle it, to learn what to test. Re-derive what is kept from Blizzard's source or our own test; copy nothing (decision 0086).
- A survey of other projects clones and reads them, lists what was read and reports a thin one as thin. Their volume of rules, tests or guards is not evidence.
- To learn whether an approach works in game, build it on the real code path and deploy it, never a stand-in behind a debug switch.
- Mark a value or pattern copied from Blizzard's source once, with its file, never a line number. Name a copied value at the top of the file.
- Never imitate the game's message formats ("says:", "whispers:", bracketed names).
- Color is never the only signal: show a second one, at least while the `colorblindMode` CVar is on (`AuraUtil.SetAuraSymbol`, `GetMoneyString`). Enforced by: review, quality bar.

## Writing

Every file a person reads: docs, rules, changelogs, pages, commit messages.

1. Cut what no reader needs. Compact where it makes sense.
2. Write only what was asked. Propose an addition; never add it.
3. Write simple whole sentences, terse: one idea each, short everyday words. Imperative where it is an instruction.
4. Lists first. A table only when it makes a difference. Basic markdown.
5. Keep exact names: API, path, game term, a number with its build and device.
6. State a fact once; link to it elsewhere.
7. History and rejected tries go only in decision records.
8. A rule obeys itself.

Format:

- Short imperative bullets; two levels of bullets at most.
- Basic markdown: headings, bullets, numbered lists, inline code, plain links.
- The same plain form in every file.

Never cut: a measurement, taint evidence, a known gap with who reaches it, a privacy disclosure, legal text.

Record an unknown only when being wrong would matter to a player, no one has seen it in game and a named action settles it; remove it once settled, and leave looks to a screenshot.

# Part 2. Lua

Lua 5.1, as the client runs. Blizzard's own code wins on style (tabs, `PascalCase` functions, `UPPER_CASE` constants); otherwise the [LuaRocks style guide](https://github.com/luarocks/lua-style-guide).

## Comments

- A comment says only what the code cannot: why this and not the obvious thing, a measured number with its build and device, or a trap.
- Never what the code does, and never history: no quotes, dates, review findings or who decided.
- Point to `docs/` at most once a function, where a reader needs the measurement behind a choice.
- Exempt: debug-only blocks, third-party libraries, tests.
- Enforced by: conformance (history), review.

## Tests

Blizzard publishes no testing standard; these follow community practice for WoW addons and Lua.

1. Test only to prevent a specific, known bug. The title says what the test asserts.
2. Run under Lua 5.1 semantics.
3. Use busted, found through a `.busted` file in the repository root ([busted docs](https://lunarmodules.github.io/busted/)).
4. Stand in for only the game calls the code makes. A frame or region the kit's stand-ins make without a template, of a type the client's docs give a widget system, answers only the documented widget methods (`tests/clientapi.lua`); any other name is nil, as in the client. They do not hold a type to its own methods: neither the docs nor Blizzard's Lua say which systems a type inherits, so any documented widget method passes on any such type. A template adds methods the docs do not list, so its frames answer any name.
5. Run the addon's real files; never re-implement them in a test.
6. Assert what a player or a saved file would see, never which internal calls were made.
7. Test the release build as well as the working build.
8. Never let a test skip itself; a missing input fails the run.
9. Prove each new test can fail: break the code, watch it fail, restore it.
10. Offline tests are evidence, not proof; confirm in the client before calling work done.
11. Never test offline what only the client decides: taint, combat lockdown, gamepad navigation, frame timing, load order, cost on the device.
    - Check those in game and record the result with build and device: the game's behavior in the kit's `game.md`, a module's choice in its `docs/design.md`.
12. A fixture's first lines say where it came from: a real saved file, a recorded payload, or made up to a named shape.
13. No target for coverage or test count, no stand-in for the whole client. Remove a spec that guards no named bug.

Enforced by: review, the check script (rules 2, 7, 8), the kit's stand-ins and conformance (rule 4).

## Code

- Namespace: `local addonName, ns = ...`. The only globals are saved variables, slash commands and frames the game finds by name, all listed in `.luacheckrc`.
- Constants: name every path, and every number used more than once, copied or measured, at the top of the file. A one-off layout offset may stay inline.
- Names written once. Enforced by: conformance, except numeric IDs, handles and names of concepts (review).
  - `Core.lua` looks the libraries up once and keeps them on the namespace (`ns.toolkit`, `ns.L`).
  - The addon's name comes from the TOC (`local addonName = ...`), never a string; saved variables are read in the one file that keeps them (`ns.db`).
  - A string that is a contract (a message prefix, an export format) and a numeric ID used in more than one file are named constants.
  - One concept keeps one name across files.
- Hooks: after Blizzard's code only (`hooksecurefunc`, `ScrollUtil.AddInitializedFrameCallback`).
- State on Blizzard frames: a weak-keyed side table, never fields on their frames.
- Module record: `ns.module = toolkit:NewModule(addonName, class, command)` in `Core.lua`, at file load. No stand-in, wrapper or `if ns.module` guard; `RegisterModule(addonName)` adopts the same table.
- Settings and commands: `RegisterModule`, `RegisterCommands`, `FinishModule`. One command table drives chat help and the settings rows.
- Events: `lib:EventFrame(module, handlers)`; a module never creates a listening frame or sets `OnEvent` ("Working build helpers").
- Chat lines: all in one `Voice.lua`; code never holds a line inline.
- `luacheck`: reads of WoW globals allowed, writes reported; embedded libraries left out with `exclude_files`; `tests/` gets busted's globals (`std = "+busted"`).
- Files: `Core.lua` (saved data, schema, migrations), `Voice.lua`, `Settings.lua`, `Troubleshooting.lua`, feature files, `Data/`, `tools/`, `tests/`, `docs/`.
- Build a new surface as Blizzard does: a mixin per part (`Mixin`, `CreateFromMixins`), methods on the mixin, state on the frame (`self`), one part per file.
  - `Blizzard_Professions/Blizzard_ProfessionsCrafting.lua`: 1,575 lines, 9 file-level locals, 49 methods on 5 mixins.
  - A file near Lua's 200 locals in a main chunk or 60 upvalues in a function needs the mixin structure, not regrouped locals.
  - Restructuring an existing file to it is a designed change with an in-game pass on both inputs.
- A change for readability or tidiness changes no saved key, wire field, public kit function, player-facing text or callback another file holds. Prove its risk. Enforced by: review.
  - Comment-only: the same code once comments are stripped from both sides (a Lua-aware strip, compared token for token; stripped bytecode still carries line numbers).
  - Debug-only: an identical release tree, each file with its `--@debug@` blocks dropped as `tests/module-check.sh` builds it.
  - Anything else is a behavior change, tested as one.

## Checks

- `scripts/check` runs every check. The pre-push hook (`.githooks/pre-push`, copied byte for byte from splitleafhq/.github) and CI run it.
- Turn the hook on once per clone with `git config core.hooksPath .githooks`; never skip it.
- A clone symlinked into the game's `AddOns` folder sets `git config core.fileMode false`; a new script gets its bit with `git update-index --chmod=+x` ([game.md](game.md), "Repository and CI").
- A module's `scripts/check` runs the kit's shared steps, `Libs/JigBoltgripToolkit/tests/module-check.sh`:
  - Lua 5.1 syntax, ShellCheck and shfmt, `xmllint` on the module's own XML, file modes, luacheck, conformance;
  - the release build with debug blocks removed, and the specs on the source and on that build.
- Each step prints one `ok` or `FAIL` line with its seconds; a failure shows its output.
- `scripts/check` provisions what a spec needs (Blizzard's UI source at a pinned commit, a saved file), passed as environment variables, or the spec uses a made-up fixture in `tests/fixtures`.
- A module's `.github/workflows/ci.yml`, named `CI`, has one job, `test`, calling the kit's `.github/workflows/module-ci.yml` at a full commit hash: the one that last changed the workflow. Enforced by: conformance.
- Every check runs on PUC Lua 5.1, at home as in CI; `tools/setup-lua.sh` builds it (decision 0082).
- Run a workflow change with act on the local Podman before pushing it.
- The kit's `scripts/check` also lints its workflows with actionlint. Dependabot (`.github/dependabot.yml`) alone refreshes actions pinned by commit, weekly, as splitleafhq/.github's repo standard sets.
- Start a new module with `tools/new-module.sh`: it copies `skeleton/`, embeds the kit's two files, LibStub and AceLocale, turns the hook on and runs the check.
- Specs are `tests/*_spec.lua`. A spec wraps its `it` and `setup` functions to set the client's globals on the real global table.
- A test stand-in never shares a value with the code under test: a stand-in color equal to the constant it was compared with hid a bug until seen in game.

## Pull requests

- Each repository's `main` has the standard ruleset: a pull request with CI's `test` passing, squash only, no force push. The owner's account can bypass it.
- The owner's own work goes straight to `main`.
- A session's feature or issue work goes on a branch, pushed as the machine account, never the owner's login, and reaches `main` through a pull request. The session merges it once `scripts/check` passed locally and CI is green on the head it tested.
- A module takes the kit only from the kit's `main`. A module's pull request waits until the kit's pull request merged, then copies `Libs/JigBoltgripToolkit` and its `tests/` from `main`.
- Kit work happens in a git worktree, so the kit checkout beside the modules always equals `main`: a module's check compares against it.
- A test build may embed a kit branch to be tried in game, and it is never pushed.

## Conformance

`tests/conformance.lua` runs the rules marked "Enforced by: conformance" on each addon's own files, so a rule lands in every addon at once. It travels in `Libs/JigBoltgripToolkit/tests/` with `tests/stubs.lua` and `tests/clientapi.lua`; packaging leaves that folder out. Run: `lua Libs/JigBoltgripToolkit/tests/conformance.lua .` on PUC Lua 5.1, with its `luac` beside it; another compiler is refused. It also checks:

- No call to a function only Blizzard's `Blizzard_Deprecated*` addons define, in the files their TOCs load for `camelot` (`tests/deprecated.lua`, built by `tools/deprecated.lua`).
- Calls the client lacks, where the check can tell. Each call in a TOC file is read from `luac`'s listing (`tests/listing.lua`) and checked only when the origin of its function is certain: the instruction that loaded it reaches the call on every path, with no jump into the run from outside it, or it is an upvalue whose local is written once, at its declaration, and never set by an inner function. A call to a global, or to a field of a global `C_` table read with a constant key, passes when `tests/clientapi.lua` lists it, the addon or its libraries set it as a global, Lua has it, or the same file tests that name's value anywhere (`if C_X.Y then`, `C_X.Y and C_X.Y()`, `X ~= nil`). An alias resolves to its global when its origin is certain (`local f = Missing; f()`, in the same function or an inner one).
  - The list holds what `Blizzard_APIDocumentationGenerated` documents, and what the Lua and XML this client loads call or define: the files each Blizzard TOC names for Forever's game type, `camelot`, a `mainline` type. `tools/client-api.lua` builds it from Gethe/wow-ui-source; run it on each client update.
  - Not checked: an alias whose local is captured by a function and written after its declaration, or whose value at the call depends on a branch or a loop (a straight-line reassignment is resolved); a function passed as an argument (`pcall(Missing)`, `C_Timer.After(1, Missing)`); the iterator of a generic `for`, which makes no CALL; `_G.Name()`, `_G["Name"]()`, `rawget`, a key that is not a constant, a field of a table that is not `C_`, names in strings (secure snippets, macros), any method call (`frame:Method()`). One test of a name anywhere in a file excuses every call to that name in the file. The list does not cover a native neither the docs nor Blizzard's Lua names, a template's or mixin's methods, frames, constants or globals made at run time.
  - Declare a native the list lacks in `.luacheckrc`, one a line, with what shows the client has it: `-- undocumented: <name>, <reason>`. A declaration no call needs fails.
- No chat, options rows or working-build setup outside the kit: `DEFAULT_CHAT_FRAME`, `print(`, `Settings.Create*`, `CreateSettingsListSectionHeaderInitializer`, `SetCVar("scriptErrors")`.
- The banned controls and options text rules ([options.md](options.md), "Banned controls", "Checks").
  - In a working-build block only `Settings.CreateDropdown` and `Settings.OpenToCategory` pass; `Settings.CreateElementInitializer` never does.
- No XML. Packager markers alone on their lines and in pairs.
- Log calls: a call or `...` as the last value fails unless parenthesized; `Debug` takes a finished string.
- The embedded kit: the same two files as the toolkit checkout beside the addon; the TOC loads the core, then `Work.lua`; no module file looks the kit up.
- `AGENTS.md`: its first `##` section is the kit's `tests/agents-opening.md`, word for word.
- Namespace fields: every field set on the module's namespace is read somewhere else in the module.
- Locale keys: every key in `Locales/enUS.lua` is written as `L["key"]` in code; a key built at run time says `-- run time: <where>` on its line.
- Lint declarations: every `read_globals` name in `.luacheckrc` is an identifier in the module's Lua, tests or tools.
  - Limit for these three: a name that appears as a string, or a table indexed by a variable, counts as read.
- Other addons' names: no tracked file holds one. The names are kept as SHA-256 hashes (decision 0086).
- Docs and comments: no line names who decided. The kit's own checks run the same patterns with `--voice`.

Runtime checks stay for what would break the page or the line; style is never a load error for a player. A rule marked "Enforced by: review" has no check yet.

# Part 3. WoW addon standards

Blizzard's UI Add-On policy, Forever's own interface code and our own in-game tests.

## Blizzard's form

Read Blizzard's way of doing a job before writing a pattern.

- Paths are under `Interface/AddOns/` in [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), `forever`, read at d9c22e3 (1.60.1, build 71139).
- `AG/` is `Blizzard_APIDocumentationGenerated/`: it marks what may return nothing (`MayReturnNothing`, `Nilable`) and what is secret.
- `tools/client-audit.sh` reports what a new build changes.

| Job | Blizzard's form | Read |
|---|---|---|
| Start after the addon and its saved variables load | `EventUtil.ContinueOnAddOnLoaded`, `ContinueAfterAllEvents` | `Blizzard_SharedXML/EventUtil.lua` |
| Events between our own parts | `CallbackRegistryMixin`, `EventRegistry` | `Blizzard_SharedXMLBase/CallbackRegistry.lua` |
| A burst of events | A dirty flag and one deferred pass: `RunNextFrame` | `Blizzard_SharedXMLBase/FunctionUtil.lua` |
| Item or spell data not loaded yet | `Item:ContinueOnItemLoad`; `C_Item.RequestLoadItemDataByID` with `ITEM_DATA_LOAD_RESULT` for many items; `ContinuableContainer`. Nil means not loaded; the callback also runs on failure | `Blizzard_ObjectAPI/Mainline/Item.lua`, `ContinuableContainer.lua`, `AsyncCallbackSystem.lua`; `AG/ItemDocumentation.lua` |
| Reading a tooltip | `C_TooltipInfo` lines by type and ID, `TooltipDataProcessor`; never the text | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua`; `AG/TooltipInfoDocumentation.lua` |
| A list | A data provider and a ScrollBox. Ours is a native scroll frame ("Gamepad UI") | `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua`, `ScrollBoxListView.lua` |
| Reusing frames | `CreateUnsecuredFramePool`, `CreateObjectPool`, with a reset function | `Blizzard_SharedXMLBase/Pools.lua` |
| Options | The Settings API ("Options") | `Blizzard_Settings_Shared/Blizzard_ImplementationReadme.lua` |
| A menu | `MenuUtil`; taints under the Gamepad UI when opened from addon code (game.md, "Clean paths") | `Blizzard_Menu/11_0_0_MenuImplementationGuide.lua` |
| A tooltip of our own | `GameTooltip_SetTitle`, `GameTooltip_AddNormalLine` | `Blizzard_SharedXML/SharedTooltipTemplates.lua` |
| Gamepad navigation of our frames | Buttons, `SmartNavigation_Mark*`, `SmartNavigation_SetCustomCursorAnchorPointForFrame`, out of combat ("Gamepad UI") | `Blizzard_GamepadSmartNavigation/Utility.lua`, `SecureHelper.lua` |
| Secret values and restrictions | `issecretvalue`, `C_RestrictedActions` | `AG/FrameScriptDocumentation.lua`, `AG/RestrictedActionsDocumentation.lua` |
| Export and addon messages | `C_EncodingUtil`; `C_ChatInfo.SendAddonMessage` ("Sharing") | `AG/EncodingUtilDocumentation.lua`, `AG/ChatConstantsDocumentation.lua` |
| Measuring cost | `C_AddOnProfiler`, `MeasureCall` ("Performance") | `AG/AddOnProfilerDocumentation.lua`; `Blizzard_AddOnList/AddonList.lua` |
| An entry in the game's addon menu | `AddonCompartmentFunc` in the TOC | `Blizzard_Minimap/Mainline/AddonCompartment.lua` |

Blizzard defers once and rebuilds; it never spreads work across frames with a time budget. Ours ("Resilience", "Performance") is a departure, kept for the measured cost on the Deck; each module lists where it uses one (Part 1, rule 8).

## IDs, never text

- Identify everything by ID: items, spells, recipes, NPCs, quests, maps, categories. Names are for display.
- Never match English text. Where a test on text is unavoidable, test its shape against the game's own localized string.
- Before settling for a name match, look for the ID in `C_TooltipInfo` lines: a recipe item's `ItemSpellTriggerLearn` line holds the recipe's spell ID.
- Take labels from Blizzard's global strings where one exists (`DISPLAY`, `SOURCES`, `MISCELLANEOUS`, `UNKNOWN`).

## Data

Each kind of data has one home; none is copied into another.

- Seed (what the game says about itself): a generated file in `Data/`, shipped. Generated from the client, never hand-edited, IDs only.
- What players saw: saved variables. Found and shared stay apart; a later sighting updates and never deletes.
- Cache of game facts: saved variables, stamped with the game build, rebuilt when it changes.
- Development captures: saved variables, working build only, never read by released code.
- Seed data never enters saved data. Save only what the seed lacks; drop it at load once the seed covers it.
- A generator refuses to remove or change entries without an explicit flag.
- Received data is validated field by field and never executed.

Saved data loads through `lib:LoadSaved(module, globalName, { schema, migrations, defaults, legacy, character, characterDefaults, newer, unreadable })`. Enforced by: the kit.

- A schema number and ordered migrations, one function per step. Only a step repairs saved data, never the live path (Blizzard's form: `Blizzard_CooldownViewer/CooldownViewerSettingsDataStoreSerialization.lua`, `ReadDataVersion1` to `ReadDataVersion5`).
- A save from a newer build is never rewritten: the module runs on an empty copy.
  - When either the account or the character save is newer, neither is written in that load, the other not even when it is not a table: a repaired table beside a newer one would pair data of two builds.
  - The player is told at every login: the module's voiced `newer` line when it gives one, else the kit's plain "Saved data is from a newer version of %s; it was left unchanged."
  - The module's share does not connect: an empty copy's collection is new each session, so every peer would be asked for everything again (`module.savedHeld`, read by `Share:Wanted`).
  - Once the log starts it writes `saved held reason=newer sharing=false`, which every build keeps, a release included. The log is the empty copy's, which is not saved: the line shows in that session's log only.
- A saved variable that is not a table is repaired: a fresh table takes its place, holding the old value under `setAside` (a string, number or boolean; a string up to 65,536 bytes, the kit's `EXPANDED_LIMIT`; anything else dropped). It then loads as a first run does, stamped current, and the module shares.
  - The player is told once, at the login that repairs it: the module's voiced `unreadable` line when it gives one, else the kit's plain "Saved data for %s could not be read; it was set aside and started again."
  - Once the log starts it writes `saved repaired which=<account|character|account,character>`, kept in every build.
- A module's voiced line for either cause is `{ noise = ..., report = ... }`, a `Voice.lua` entry, said through `lib:Say`. A string, the form released kits take, is printed plain; any other value gives the kit's line. A table without a noise and a report string gives the kit's line, so the load goes on; a whole one is said through `lib:Say`, so a fault in the kit's own code still raises. The newer line is said once the empty copies exist; the repair line once the repaired tables are in place and stamped, before any step runs, so a step that fails cannot leave the repair untold.
- Defaults fill nil keys, key by key inside a keyed table; a list is one value.
- A character table has its own `schema` and `characterMigrations[step](characterDb)`; an unnumbered one is taken as current.
- An account step gets the character table of the character that logs in when the account runs that step, and no other character's. A missing account, or one repaired, runs no account step. Set up a character table in `characterMigrations`, which each character runs from its own number.
- Write a step safe to run twice: one that errors has already changed the table and runs again.
- Known gap, a repaired account table: it loses the count of character numbers given (`characters`). Each character's own number puts the count back when it logs in, so a character made before the higher-numbered ones log in can take a number in use.
  - Reach: a player whose account saved variable was not a table.
  - Effect: two characters share a number in the log and in whatever a module keys by it.
- Known gap, a repaired character table: it gets a new number, and any account data a module keeps under the old number is left with no character.
  - Reach: a player whose character saved variable was not a table.
- Known gap, a held save leaves nothing in the file: `saved held` and the rest of that session's log go to the empty copy, which is not saved.
  - Reach: a player whose save came from a newer build.
  - Not fixed by writing to the newer save's own log: a newer save is left untouched.
- Known gap, `setAside` is never cleared: it holds up to 65,536 bytes in the file a player sends, for as long as the save lasts.
  - Reach: a player whose saved variable was a string, a number or a boolean.

## Resilience

- Item and spell data load on demand. Check `C_Item.IsItemDataCachedByID` (or the spell equivalent) before reading a tooltip: one read early lacks lines and looks complete.
- Never save a fact read from data that may be incomplete. Return "not known yet" and try again.
- Read each fact from the thing that owns it: a requirement shown on a recipe can belong to the item it makes.
- Ask once of what will not answer: an item that never loads, a peer that cannot be reached.
- Cap every loop over game data the client does not bound. Split one that cannot fit a frame, with a time budget; a step always advances at least one item.
- A ticker runs its step in `pcall`, so an error ends the work.
- Decide before acting: check that a whisper can arrive (online, this realm, this faction). Never hide anything from the player's chat.
- Guard values the client may hide through `lib.Readable(value)`, `lib.Describe(value)` and `lib.GUID(guid)`; never a bare `issecretvalue`. Enforced by: review.
- A gamepad check is `lib.IsGamepadUI()`.
- Additive first: add a new path beside the old one until it is proven in game.
- Keep a fallback for what the seed or cache lacks: a game update degrades to slower, not broken.

## Performance

- Measure, then fix what the numbers name. The working build times its own work all session and writes the table to the saved log.
- The game judges by `C_AddOnProfiler`: "Current CPU" (`RecentAverageTime`), "Peak CPU" (`PeakTime`) (`Blizzard_AddOnList/AddonList.lua`), and its own warning (`C_AddOnProfiler.CheckForPerformanceMessage`, polled every 10 s out of combat, `Blizzard_AddOnPerformance/AddOnPerformance.lua`).
  - It counts all of an addon's code in a frame, in buckets over 1, 5, 10, 50, 100, 500 and 1000 ms (`Enum.AddOnProfilerMetric`).
  - Its number is the truth; the kit's timing (`slow frame`, `timing`) says where the time went. A frame it counts that the kit's timing does not explain is untimed code (`peak rose`).
- Tiers by a frame's milliseconds: under 5 not logged; 5 to 10 `watch`; 10 to 50 `slow`; 50 to 100 `hitch`; 100 and over `freeze`.
  - Always look into a hitch or a freeze. Blizzard's performance warning never fires for a module; its threshold is not published.
- Repeated work (a scroll step, a cursor move, an event in combat) above 5 ms is a finding. A scroll step measures 1 to 2 ms (Recipe Vacuum's list, Deck, 2026-11-30).
- A one-off (login, a window opening) is judged by time to ready and its worst frame against one display frame, about 16 ms. Split or move a one-off frame over that.
- A split keeps its progress and advances at least one item a frame. Never "stop and try again next time" on a time cap: slower hardware would never pass it.
- Exempt, with the cost logged each time: a frame whose only work is one indivisible item, and a named atomic section listed in the module's `docs/design.md` with its reason.
- `tools/perf-deck` reads each module's numbers from its Deck log and fails on a hitch or a freeze; the two bars are judged on the `slow frame` lines.
- Make frames from a Blizzard template under a hidden holder, ahead of need, a few a frame, and move them in on use.
  - Made inside a shown hierarchy: 6 to 19 ms a frame. Under a hidden holder: about 0.16 ms (35 frames in 7.6 ms; Recipe Vacuum, Deck, 2026-11-30, build 71139).
- Each working-build session logs per module: the profiler's session average, peak and frames over 1, 5, 10, 50 and 100 ms.
  - And memory as Blizzard's AddOns list reads it (`UpdateAddOnMemoryUsage`, `GetAddOnMemoryUsage`), at login plus 10 s and at logout, with the growth and all addons' Lua total.
  - Measure a change that moves either on the Deck before and after. Set memory budgets from the first week of logged play.
- Cache what is expensive, with a named event that clears it.
- Do first-open work lazily: only for rows on screen, with one coalesced redraw when answers arrive.
- Read what is fixed for a game build once per build.
- Skip work whose inputs have not changed: key it on the selection, a change counter and the zone.
- Pace server requests in small batches, only for what has never been asked.
- Ordinary play costs almost nothing: non-relevant loot is one item-class check.

## Gamepad UI

Under the Gamepad UI (Steam Deck) anything addon code adds into Blizzard's Settings list or menus is tainted, and gamepad navigation refuses it. One way for every input, never a gamepad-only branch. Shared findings: [game.md](game.md).

- Never use `HelpTip:Show`: it writes onto pooled Blizzard frames, and Blizzard's action bar update then reads them tainted and is blocked in combat (Tackletron, 2026-11-27). Enforced by: conformance.
- Never write into Blizzard's lists, menus or panels. Enforced by: conformance.
  - Exceptions: a frame's name in `UISpecialFrames`, and the window's scroll frame for the right stick.
  - Evidence: a custom row built with `Settings.CreateElementInitializer` could not be reached with the d-pad and broke the list's navigation (in game, 2026-11-26).
  - `SmartNavigation.lua` refuses an insecure target (`EnsureIsSecure`); the client reports `ADDON_ACTION_FORBIDDEN` for `SetPreferredGamepadInteractTarget`.
- No addon-owned dropdowns or menus (`Settings.CreateDropdown`, `Menu.ModifyMenu`, `MenuUtil.CreateContextMenu`, `SetupMenu`); a choice is Blizzard's slider. Enforced by: conformance.
  - Evidence: the menu takes gamepad focus and taints; the kit's source-choice dropdowns broke Settings navigation on the Steam Deck, and the slider fixed it (2026-11-26).
- No row hidden by state (`AddShownPredicate`), none added through `Settings.RegisterInitializer`, no checkbox with a slider or dropdown in one row ([options.md](options.md)). Enforced by: conformance.
  - Evidence, Steam Deck, 2026-11-26, other addons off: a shown predicate blocked the page switch; registrar rows could not be reached; checkbox and slider rows blocked once, passed once.
- No `StaticPopup_Show`: its gamepad bindings activate tainted. Say it in chat. Enforced by: conformance.
- No `ShowUIPanel`, `HideUIPanel`, `OpenWorldMap` or `ToggleWorldMap` from addon code. Enforced by: conformance.
  - Hand Blizzard data: a secure button whose macro names a game slash command (`/mappin <map> <x> <y>`), or whose `click` action presses a Blizzard button.
  - Never `/run`, `/script` or `/dump` in a macro: script text runs tainted even from a secure button.
  - Read [game.md](game.md), "Clean paths" before opening, clicking or changing anything of Blizzard's.
  - Evidence, decision 0068 (Steam Deck, 2026-11-27): the map opened or moved from addon code tainted the gamepad bindings until a reload; `/mappin` from a secure button stayed clean through combat.
- Our own controls are real `Button`s, so the gamepad cursor can focus and click them. Enforced by: review.
- A control that needs a protected frame has one behavior (decision 0083). Enforced by: review.
  - On `PLAYER_REGEN_DISABLED` hide and unanchor the frame and grey the control, with `ERR_NOT_IN_COMBAT` as its tooltip; place it again on `PLAYER_REGEN_ENABLED`.
  - No combat fallback that does part of the job. If the control's window is open when combat starts, the device says why, once a session.
- A decoration on a Blizzard frame lives in our weak table keyed by that frame. Enforced by: review.
  - Evidence: Recipe Vacuum's rows inserted into Blizzard's recipe list stopped the d-pad, refused in `EnsureIsSecure` (Steam Deck, 2026-11-26).
- A panel of ours is a child of a Blizzard window, never a window of its own; one that extends a window shares its gamepad record. Enforced by: review.
  - Forever shows one window at a time: opening the character window from the gamepad radial closed Professions (Steam Deck, 2026-11-26).
  - The one shared value it may set is the window's scroll frame, through `SmartNavigation:SetScrollFrameForFrame`, restoring the value it read.
- Navigation between our frames and Blizzard's is the game's nearest-button search; never move the cursor after it lands. Enforced by: review.
  - Arrange or mark our frames so the search answers right: ignored, or a cursor anchor at a wide row's left edge (`Blizzard_Settings_Shared/Blizzard_CategoryList.lua`).
  - Measured: `game.md`, "Gamepad"; Recipe Vacuum's `docs/design.md`, "Entering the panel".
- Open the options page through `lib:OpenOptions(module)`, never `Settings.OpenToCategory`. Enforced by: conformance.
  - The call selects our category from addon code, and the Steam Deck log shows that selection blocked (`SettingsPanel.lua` `FocusContainer`, `SelectButton`, `EnsureIsSecure`).
  - Under the Gamepad UI the kit says where the page is instead.
  - Ask the interface style where it is used; never keep it: the client switches on `INPUT_DEVICE_INTERFACE_TRANSITION` without a reload.
  - Untested on the Deck: whether `C_SettingsUtil.OpenSettingsPanel` alone avoids the block.
- A list of ours is a native `ScrollFrame` (`UIPanelScrollFrameTemplate` or `ScrollFrameTemplate`) holding the list's full height in one child. Enforced by: review.
  - Real `Button`s only for items near the view, at their true positions, from `CreateUnsecuredFramePool`. A frame in the window never takes another item while there.
  - Measured: 88 and 104 cursor moves with no refusal (Recipe Vacuum, Steam Deck, build 71139, 2026-11-30).
  - A `ScrollBox` made by addon code is refused at selection (`EnsureIsSecure` under `SelectButton`; `game.md`, "Gamepad").
  - A pool of one screenful of relabelled rows left the d-pad stuck at the last row shown (Steam Deck, 2026-11-26).
- A press (gamepad A or a click) selects, and what it shows stays; moving the cursor or hovering only shows a tooltip. Enforced by: review.
  - Nothing changes layout on focus: a layout that moves on focus moves rows under the cursor (Recipe Vacuum's panel, 2026-11-26).

## Voice

Chat lines show a gnomish machine at work: its noise, then its report. The model: "Boltgrip's Recipe Vacuum whirs and rattles. Intake complete! 2 recipes from Corporal Bluth!"

- Name an item in a chat line by its link, through `lib.ItemText(itemID)`.
- No tutorial tips (`HelpTip`, `HelpTipTemplate`). First-use guidance is a once-only voiced line through `lib:SayOnce` (decision 0074). Enforced by: conformance.

1. Two parts, `lib:Say(module, noise, report)` (decision 0093). Enforced by: runtime (both required), conformance (the end marks).
   - The noise: a short present-tense phrase with no end mark ("whirs and rattles"); the library adds the period.
   - The report: one or more beats, each ending in "!", with no "I" and no subject ("Intake complete!").
   - A monitoring line uses one fuller diagnostic sentence, two beats at most ("Line extended, sensors monitoring bobber for splash coherence!"). Alerts stay short.
2. The noise never repeats the device's name. No doubled words, no questions, no jokes.
3. Facts stay exact: real counts, names and places. An invented reading is flavor, never with a number (decision 0093).
   - A line that changes a setting ends with the plain effect ("A lure for every cast!"); no other line explains what the addon will do.
4. Read real in-game gnome text first and model on it without copying: Homing Robot OOX-17/TN ([Rescue OOX-17/TN!](https://warcraft.wiki.gg/wiki/Rescue_OOX-17/TN!)), the Mobile Alert System, Tinkmaster Overspark.
5. Each device speaks in the terms of what it does, from the game's own machines (the OOX homing robots, Gnomeregan's Target Acquisition Device copters). Game terms first; on-brand invented words fit too (decisions 0084, 0093).
6. Word bank for a new monitoring line; the line is still chosen before it ships.
   - Readings, game terms: resonance, coherence, pressure, polarity, flux, static, anomaly. On-brand: vibration, tension, cohesion.
   - Device words: aquadynamic, gyromatic, gyrostabilizer, hyperconductive, microfilament, sensors, lens, detector.
   - Tackletron: anti-escape countermeasures, scanning life forms, ripples, velocity quotient.
   - Recipe Vacuum: flow gauge, collectronic, gizmonitor, triangulated.
   - Sparklescope 6000: hyper-radiant, telescopic lens, spatial lock, residue.
   - Buffulator and Omniadjustor: recalibrating, calibrate, supercharge, overcharge, servo-balancers, combobule rating.
   - Noises: Recipe Vacuum "whirs and rattles", Sparklescope 6000 "flickers", Tackletron "whirs and clicks", Omniadjustor "clicks and whirs".
   - Sources: a Classic 1.12.1 database dump and build 1.60.1.71091's item and spell names. A word there is not proof a Forever player meets it.
7. Never borrow one of the game's chat colors (whisper, emote, system announcement).
8. Each device has its own shape on the shared theme and structure. Enforced by: review.
   - A device uses one noise of its own on its routine lines.
   - An alert or a fault keeps its own noise ("clicks rapidly", "sputters").
   - A report says what is done ("siphoned", "calibrated"), and a monitoring line may say what goes on.

### Plain text

Everything a player reads outside the voiced line: labels, tooltips, notes, option descriptions, command help, window titles.

1. Name the exact game thing (Fishing skill, lure, trainer, recipe). Never the addon's machinery: addon, data, database, community, server, sync, export, record. Enforced by: conformance (a word list).
2. Say the number and what it is for ("%d to cast, %d so no fish get away").
3. Prefer the game's own phrases and global strings.
4. A setting's text says exactly what changes when it is on.
5. Source choices share one sentence shape ("Options"). Enforced by: runtime (`lib:SourceChoices`), conformance.
6. Short sentences: no colons or semicolons; 16 words a sentence at most; a note 120 characters at most. Enforced by: conformance.

### Translations

- Look every player string up through AceLocale-3.0, the key being the English text, in the module's `Locales/enUS.lua`. The kit registers its own as "JigBoltgripToolkit".
- Embed `Libs/AceLocale-3.0` before the kit; without it the kit's English stands.
- Releases ship English. Add a language as [assets.md](assets.md) describes. Working-build lines stay English.
- Enforced by: conformance (player text written in place outside working-build blocks fails; a language file's keys and format arguments match English).

### Delivery

The library prints every chat line; an addon keeps no chat formatting.

- `lib:Say(module, line, ...)`: a voiced line. `line` is a `Voice.lua` entry `{ noise, report, reportOne }`; the arguments format the report; a first argument of 1 picks `reportOne`.
  - Prints the gear mark, "Boltgrip's", the device's name, the noise and a period, the report.
- `lib:Print(text)`: a plain notice in Blizzard's light grey, with the mark and no device voice (decision 0091).
  - Short and dry, like the game's system text (`ERR_NOT_IN_COMBAT`); use a Blizzard global string when one says it.
- `lib:PrintBlock(header, rows)`: lines that belong together, such as help.
- The mark is the world map's gear. The line color is a teal (5BD9DE) that matches none of the game's chat colors.
  - Measured against the client's `ChatTypeInfo`, 2026-11-25: its nearest neighbours are party chat and the Battle.net whisper.
- Only the device's name has its own color: a `RAID_CLASS_COLORS` class color with a quarter of the line color mixed in, named once at `NewModule`.
  - Recipe Vacuum Druid, Tackletron Shaman, the sparkle tool Paladin, the buff tool Warlock. Never Mage: too close to the line color.
- A failure is a voiced line, then the error's exact text on a plain line.
- Help lists commands in Blizzard's shape (`CHAT_HELP_TEXT_LINE*`): "/command <arguments> - What it does", one line each, help itself unlisted.
  - Each description says exactly what happens and what each argument does. An entry's `usage` holds its arguments ("on|off").
- Settings labels and tooltips are not in this voice ("Options").

Known limits:

- Text copied out of chat may lose the gear (not tested). Lines get no Blizzard timestamp.
- A line goes to every chat window that shows System messages, and to the default window when none does (MINOR 117). Not yet seen in game.
  - A line carries the family's color and no System type id, so a change to the System color leaves it teal (`ChatFrameUtil.lua:312-315` passes the id).

## Side panels

A panel drawn to sit beside or match a Blizzard frame:

- Measure Blizzard's live frame, then draw ours. A script diff of matching anchors, sizes and gaps passes before anyone looks in game (decision 0071).
- On a second correction of the same kind, stop, name the cause and extend the diff to catch it.

## Working in a session

Every module session follows these (decision 0071).

- Read our saved data and the game's data before stating a game fact or asking for one.
- When told a point was missed, restate it in one line and wait for a yes.
- Asked why or what something means, give the effect seen in game and one example.
- Test steps: one module at a time, one named action per step, buttons and menu actions only. Never "press every …"; no Reload UI or settings change unless it is the test.
- Write the rule the first time a correction costs a round.
- Review every committed batch, release and Deck copy with the `module-review` skill, against this file and [game.md](game.md), "Clean paths"; `tools/review-collect.sh` collects the facts.
- Build with the `module-build` skill.
- Debug, profile or measure in game with the `module-profile` skill: one question per run, `tools/deck-session.sh` to read the log back.
- Audit every client update and every move of Gethe's `forever` branch with the `client-audit` skill and `tools/client-audit.sh` (decision 0085).
- The skills are in `.claude/skills/<name>/SKILL.md`.

## Working build helpers

Calls are on the module's toolkit (`ns.toolkit`); `core:` names the core's own. Safe in a release: `lib:Trace`, `lib:Coalesce`, `lib:EventFrame`, `lib:SayOnce`. Call the rest only from a `--@debug@` block.

- `EnableWorkingBuild`: `StartLog` calls it; a module never does. It turns on Lua errors and the taint log as temporary values, and prints blocked actions (`ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`).
  - Each blocked action, "interface action failed" message and Lua error is written once, with its stack, to the log of the module the stack names ([decision 0065](decisions/0065-errors-and-blocks-are-logged-once-blamed-from-the-stack.md)).
  - A stack through kit code only is tagged `[kit, via <Folder>'s copy]`; one with no addon file `[game blames <addon>]`.
- `lib:Time(module, name, started)`, `lib:TimeMs(module, name, ms)`: record a timing. `lib:TimingLines(module)` returns them.
- `lib:Coalesce(module, fn[, delay[, name[, maxWait]]])`: any number of calls run `fn` once, on the next frame or after `delay` seconds; with `maxWait`, each call restarts the wait, so `fn` runs once the calls have stopped for `delay` seconds, and never more than `maxWait` seconds after the burst's first call; it also returns a second function that ends the burst waiting with no run ([decision 0089](decisions/0089-a-burst-of-calls-shares-one-run-through-the-kit.md)).
  - Every refresh a burst of events can ask for goes through it, never a hand-written flag and timer. Enforced by: review.
- `lib:StartLog(module, saved, handlers)`: once saved data is loaded. The log lives in the module's saved table (`devLog`, `devLogRun`, `devLogKind`; an older build's `watch` is cleared); `handlers` run while it logs (a tester build's only those its lists name).
  - A working build always logs: at most 20,000 lines per module (about 1.1 MB, 17 ms per load), trimmed back to 19,000.
  - Each session's timings and the `cpu` line are logged at logout; the `cpu` line again under each session header and 10 seconds in.
- `lib:Trace(module, "event", key, value, ...)`: writes a line only while logging. `lib:IsLogging(module)` lets a caller skip building one.
- `lib:LoggedCommand(module, action, run, details)`: wraps a command with a header and shows its lines.
- `lib:EventFrame(module, handlers, options)`: registers every event `handlers` names, sets the one `OnEvent`, runs `handlers[event](...)`.
  - It counts each event for the log: once a second, one line of every event and its count, by name (`events names=BAG_UPDATE:3,LOOT_READY:1`).
  - `options.unit = { EVENT = "player" }`: a unit event. `options.later = { EVENT = true }`: unregistered until the module calls `frame:RegisterEvent`.
  - Enforced by: conformance (no `SetScript("OnEvent"` or `WatchEvents(` in a module's files).
- `lib:FrameWork(module, name, ms)` (MINOR 109): sums a module's work a frame. The dispatcher and `lib:Coalesce` report theirs; a module reports only work it puts off itself.
  - A frame of 5 ms or more is one line: `slow frame at=<time> work_ms=<total> tier=<watch|slow|hitch|freeze> ran=<name:ms,...>` (the six largest).
  - At most 40 a session, the last marked `capped`; the first 10 seconds are marked `login` and not counted. Not in a tester build.
  - Enforced by: `tests/loadorder_spec.lua`.
- Peak watch: a working build reads the addon's `PeakTime` once a second. A rise to 10 ms or more is one line, at most 40 a session.
  - `peak rose to_ms=76.1 tier=hitch timed_ms=5.0 timed_part=BIG login=false capped=-`. A large `to_ms` beside a small `timed_ms` is code the kit does not time.
  - Enforced by: `tests/loadorder_spec.lua`.
- The `zone` line gives IDs first (uiMapID, explored area IDs), then names; inside an instance `instance_type` and `instance_id` (MINOR 109).
  - A dungeon has no map on this client (Recipe Vacuum, Mac log 2026-11-28, Shadowfang Keep: 153 loot windows with no map).
- Each d-pad release is one `pad move` line in every working log, built by `lib:PadMove`, which the hook only calls, so the newest copy's line reaches a hook any copy at MINOR 126 or later made; a hook a released copy made writes its own line inline: `dir` and `to` always; `recipe`, `cursor` and `tainted_by` only when set. A missing one means no recipe and a clean cursor.
- `/boltgrip log [all|clear]` acts on every module that started a log, one section per module. Listed in help only once a log has started.

## Sharing

- A module that shares uses the kit's share, never its own transport: [sharing.md](sharing.md).
- The module's part: the row shape, validation against game data, the merge, and the two layers (found and shared), kept apart.
- Both directions of every step are logged under events starting `share `; a tester build keeps only the ones the kit lists (sharing.md, "Logging").
- Enforced by: review.

## Options

The library builds every options page from data: `lib:BuildOptions(module, db, sections)`, then `lib:RegisterCommands` and `lib:FinishModule`. Controls, wording, order, defaults and validation: [options.md](options.md). Enforced by: conformance for the rules options.md lists under "Checks", review for the rest.

- A module never builds rows. Every row is one of Blizzard's own controls ("Gamepad UI").
- The library ships no XML: a named template in an embedded library is defined again by every addon, and the client warns on the second (in game, 2026-11-25).
- One section order on every page. Each section declares `place = "sources" | "features" | "blizzard"`. Enforced by: runtime.
  1. Sources: the source choice, headed "<what> Sources", with sharing under it.
  2. The module's own features.
  3. Sections Blizzard names, titled with its page titles (`COMBAT_LABEL`, `SETTINGS_KEYBINDINGS_LABEL`, `AUDIO_LABEL`), in its page order (`CUSTOM_GAMEPLAY_SETTINGS_ORDER`).
  4. The kit's Commands and Links, added by `lib:FinishModule`.
- `BuildOptions` errors on a section without a place, or a sources section that does not start with its source choice.
- `sections = { { heading = text, rows = { row, ... } }, ... }`. A row may have a `note`, a section a `tooltip`. Values live in `db[key]`; the setting is named `<addon>_<key>`.
  - `{ kind = "checkbox", key, label, tooltip, default, onChange, under = key of the checkbox it is indented under }`
  - `{ kind = "choice", key, label, tooltip, default = a value, values = { { value, label, description }, ... }, onChange, under }`
  - `{ kind = "keybinding", binding = the Bindings.xml name }`
- A `choice` is Blizzard's slider with a name at each stop. Its saved value is the option's `value`; a saved value no option has reads as the default. Enforced by: conformance (row kinds).
- A note is the tooltip's last line. A command's note goes in its Run button's tooltip. A key binding row takes none. Enforced by: conformance.
- A command's description is 60 characters at most, with its arguments in `usage`. Enforced by: conformance.
- `lib:SourceChoices(spec)` gives a `choice` row's values: Solo Self Found, Self Found, Friends, Public (`lib.SOURCE_LEVEL` 0, 1, 2, 3). Enforced by: runtime (`BuildOptions` refuses source choices not made here).
  - `spec.self`, `spec.solo`, `spec.public`: the module's whole sentences ("Tracks only recipes you see for yourself."); nil leaves the option out. Whole, because word order changes around a slot in other languages.
  - `spec.friends = true` when it shares; the kit words it ("Also tracks what your party, guild and friends find.").
  - `spec.openings = false` leaves out the "Short range." / "Medium range." / "Long range." openings (Tackletron).
- `lib:SourceRows(module, options, spec)`: the two rows first in a sources section, the level (`sourceLevel`, default Friends where offered) and Share My Finds (`shareFinds`, default on).
  - Share My Finds is one switch for the account (MINOR 110, decision 0103); `lib:SharesFinds(module)` answers it.
  - While the player's chat is unavailable the share does not connect, Share My Finds is unavailable with Blizzard's reason as its tooltip, and the level row keeps its steps and says why ([decision 0107](decisions/0107-sharing-waits-while-chat-is-unavailable.md)).
  - `spec` adds `label` ("Track <things> From"), `shareTooltip`, `shareNote`, `onChange`.
  - A saved level the module does not offer becomes the nearest below that it does.
  - Own finds are sent while Share My Finds is on, whatever the level; friends' finds are taken at Friends and above (`lib.TakesFriends(options)`).
- `lib:ShareRow(module, spec)`: the Share My Finds row alone, for a module whose finds have no levels (Tackletron, decision 0063; Sparklescope 6000). It sits in a features section; friends' finds are always taken.
- `lib:RegisterCommands` takes entries `{ action, usage, description, run, troubleshooting, label, button }` (options.md, "Toolkit page").
  - Troubleshooting entries show in chat help under their own heading, never on the page; a tester build leaves them out.
  - The kit adds the `{ action = "" }` entry that opens the options, and `help`, and takes the slash word from `NewModule`.
  - Each module answers to `/boltgrip <module>` and `/<module>`: full names, since slash clashes resolve unpredictably.

## Working build

- Log only through `lib:Trace(module, "event", key, value, ...)`. The core's `Log` and `LogAll` are the kit's; conformance fails a module calling them (decision 0074).
- The kit builds every log line (`lib.LogLine`), as logfmt ([Brandur, logfmt](https://brandur.org/logfmt)). Enforced by: conformance.
  - The event is a literal of one to three lowercase words; the facts are key, value pairs, each key a string literal.
  - The kit writes snake_case keys, `-` for nil, a float or any `ms` key to one decimal, quotes around a value with a space, quote or `=`.
  - IDs are keys (`id=171`, `npc=5392`); times are `ms=`, `frames=` or `_s` keys.
  - No sentences and no per-row lines: one summary line per build or pass, such as `list shown id=171 rows=16 groups=2 ms=1.4 frames=1`.
  - A development tool logs only when its button is pressed. Exception: one layout record per session for each view a module names, in the working build.
- `lib:SayOnce` lists each key it uses; register a module's own once-ever flags with `lib:RememberOnce(module, db, key)`. The toolkit page's "Once-Only Lines" (Reset) clears them.
- A working-build line in chat goes through `lib:Debug`: `GRAY_FONT_COLOR` with a `[Debug]` tag. Releases print none.
- Code between `--@debug@` and `--@end-debug@` exists in a checkout and in a tagged build ("Tester build"): the release workflow renames the markers out of the BigWigs packager's reach.
  - Development commands, captures and timing live there. Feature code reads no development-only global.
- `tests/module-check.sh` drops the marked blocks, so the specs also run on code with none. A file must compile without them.
- A module releases from a tag through `.github/workflows/module-release.yml`; a tag with "beta" in it is a beta on GitHub and CurseForge (decision 0099).
- Commands for a player reporting a problem are listed in chat help only. A development command prints one or two lines and logs the detail; remove it once its question is answered.
- Report a timing one way: `lib:TimeMs` or `lib:Time`, summed per name into the `timing` lines at logout. Enforced by: review.
  - A budget that decides when work yields, and a number on a status line, are not timings to report.
  - No function exists only to time another. No file wraps another file's function to time or log it: replacing a callback Blizzard's secure code calls taints.
- A trace that answers an in-game question is temporary. `Troubleshooting.lua` names each once: `-- question <event>: <the question it answers>`. Enforced by: conformance.
  - Conformance fails an entry no `Trace` writes, and a listed `Trace` outside a debug block that neither `module.testerKeep` nor `module.releaseKeep` keeps.
- A test copy is labeled by its commit and copy second: the TOC version becomes `<short>[+]@SS <full hash> <UTC time>`. Enforced by: conformance.
  - `+` marks uncommitted work, which `deploy-deck` keeps as a snapshot commit under `refs/deck/`. No build counter.
  - Every module's `scripts/deploy-deck` is the skeleton's one line, calling the kit's `tests/deploy-deck.sh`. Releases take the tag through `@project-version@`.
- Name the test device outside every repository. Enforced by: the scripts.
  - `tests/deploy-deck.sh` and `tools/perf-deck` read the environment, or the file `JBT_DECK_CONFIG` names (default `~/.config/jig-boltgrip-toolkit/deck.env`).
  - `JBT_DECK_HOST`: the ssh host. `JBT_DECK_ADDONS`: the game's `Interface/AddOns` folder. `JBT_DECK_SAVED`: the account's `SavedVariables` folder.
- Every test step is a button or a menu action. A module's development commands are buttons in a "Working Build" section on its own page. Enforced by: the kit.
- A working build names itself in the top-left corner: `jbg<MINOR> / <short>.<token> / ...` (`jbg57 / rv.a81c4ef@08`). Releases never show it. Enforced by: the kit.
- A working build starts its log through `ns.StartWorkingLog`, defined in `Troubleshooting.lua` and called by `Core.lua` after `ns.InitSettings`. Enforced by: review.

## Game settings

- Change a game setting only as a temporary value (`C_CVar.SetTempCVar`), so removing the addon leaves the player's settings as they were.
- A temporary value has one holder, shared with every addon: another's `RemoveTempCVar` clears ours.
  - Only ever ask for a setting on. Put the value back when it reverts while still needed; remove it once it is not.
- The first time a module changes something the player did not set, one voiced line says what changed, once ever: `lib:SayOnce(module, db, key, line, ...)`.

## Tester build

A working build handed to other players: every beta and release. The release workflow stamps the copy's TOC with `## X-Toolkit-Build: tester` and keeps the debug blocks. Enforced by: the kit's specs.

- It changes no setting, logs no d-pad, counts no events, shows no corner label or working rows, and has no switch.
- Beta or release, by the TOC's `Version`, the tag the packager filled in: one holding `alpha` or `beta`, in any case, is a beta; any other, a missing one included, is a release, which keeps less (`work.IsRelease`). A numeric pre-release part (`1.0.0-1`) or a fourth number (`1.2.3.4`) without either word is a release. It is the rule the release publishes by: `module-release.yml` runs the BigWigs packager, whose `release.sh` sets `file_type` to alpha or beta for a tag holding either word. The tester stamp is the gate, so a working build's stamp is never read as either.
  - A beta keeps what this section lists for a tester build: `testerKeep`, `testerWatch`, `testerFacts` and the timings at logout, and everything a release keeps, `releaseKeep` and `releaseWatch` included. A release keeps less, never something a beta lacks.
  - A release keeps only the kit's own lines: session, `watch on` (the run's start), device, `character`, `state`, `cpu`, `memory`, `perf session`, `input`, its own errors and blocks, `saved held`, `saved repaired`, and the share's `session`, failure, `connected`, `chat`, `restrictions`, `prefixes`, `validation` and `validated` lines, and the first of each refusal reason (sharing.md, "Logging"). It adds only the module's lines in `module.releaseKeep` and runs only the handlers in `module.releaseWatch`, the same shapes as the tester pair; absent, a release adds nothing. It takes no `testerFacts` and writes no timings.
- A beta's log keeps the kit's session, device, performance and handler-error lines, the share lines the kit lists (sharing.md, "Logging"), and the module's lines named in `module.testerKeep` and `module.releaseKeep`; a release's keeps what its bullet above says. At most 4,000 lines.
- Add a line to `testerKeep` or `releaseKeep` only for a question someone will answer with it.
- `devLogKind` records which kind of build wrote the log; a tester build empties a log it did not write (MINOR 116).
- Privacy: the player's characters are written `me-1`, `me-2`, other players `peer-1`, for that session only.
  - An error line keeps only our own frames, with the player's name taken out. Other names inside free error text cannot be known.
  - A character's number is kept in its own saved table (`Character`); the account's file holds no character ID. Mark data by that number, never a GUID.
  - Write another player's name only under the key `name` or `target`. Never list free game text (an error message, a macro) in `testerKeep` or `releaseKeep`.
- The session line says class, race and level (`CharacterFacts`); a `character` line gives level and profession ranks once the world has loaded, and when they change.
- Nothing leaves the player's disk until they send the file. The README's player part ends with "Bugs, Suggestions?", two lines and nothing else:
  - "Open an issue on GitHub and attach your log.", GitHub linking the module's issues.
  - The file's path on its own line.
- No development commands: `RegisterCommands` leaves out every `troubleshooting` entry. `/boltgrip log` stays.
- State: `module.state` (a function returning key, value pairs) and `module.stateCVars` name what a report needs. The kit writes one `state` line when the world loads and after a fault, when it differs. In every build.
- `module.testerFacts` asks for `place` (map, areas and zone) and `position`. Say where the player stands only through `lib:Place(module)`.
  - The `zone` line is held, and written only just before the module's next line, an `input` line included, so lines stay in time order. A zone held at logout is dropped (`core:DropContext`): a zone change with nothing after it writes nothing (`core:LogContext`).
- Of the handlers passed to `StartLog`, a beta runs only the events in `module.testerWatch` and `module.releaseWatch`, a release only those in `module.releaseWatch`.

## Versions

The kit is two files. Enforced by: the load-order, split and wire specs.

- `JigBoltgripToolkit.lua`, the core: what can exist once per session. The registry, the toolkit page, `/boltgrip`, the copy window, the log's storage and views, the fault listeners, the corner label.
  - It follows LibStub: the major is in the name (`JigBoltgripToolkit-2.0`), `MINOR` rises with every change, and the highest copy runs.
- `Work.lua`: everything a module calls. Each addon loads it into its own namespace, where it sets `ns.toolkit`; another addon's copy never replaces it.
- A call of the core is never removed and never changes what it takes or returns; new behavior is a new call. A new major is the last resort.
  - `tests/public-api.txt` lists every core call. The load-order spec fails on a listed call gone, a declared call unlisted, or `Work.lua` calling an unlisted one.
- Fields the core reads on a module's record (`addon`, `title`, `short`, `workingSection`, `tester`, `once`, `state`, `stateCVars`) and writes (`category`, `layout`) are part of the promise. A new need is a new field.
- Saved-table fields both generations share are never renamed or reshaped: `devLog`, `devLogRun`, `onceKeys`, `exchange`, `characters`, `setAside`.
- `tests/released.txt` lists each kit commit a release has put in players' hands. The load-order spec loads each beside the current kit, in both orders.
  - The wire spec has a released share on other prefixes and the current one take nothing from each other, and holds a released share on the same prefixes to the same wire-format source.
- Known gap, mixed generations: an addon on `JigBoltgripToolkit-1.0` (MINOR 110) beside one on the 2.0 core.
  - Reach: a tester with Recipe Vacuum v0.1.0-beta.2 and a newer module.
  - Effect: two "Jig Boltgrip's Toolkit" options entries; `/boltgrip` reaches only the generation loaded last; a working build writes a fault twice.
  - Ends when the older addon updates. No shim stands in for 1.0.
- No second module's first release goes out on the 1.0 kit; Recipe Vacuum's next beta goes out before any other module's first release.

## Repository

- Root files: `README.md`, `AGENTS.md`, a one-line `CLAUDE.md`, `LICENSE` (GPL-3.0), `.pkgmeta`, `.luacheckrc`, `.busted`, `.gitignore`, `.editorconfig`, `scripts/check`, `scripts/deploy-deck`, `.githooks/pre-push`, `.github/workflows/ci.yml`. Every other document in lowercase `docs/`. Enforced by: conformance.
- `AGENTS.md`: the kit's opening, then rules, file layout, a table of the docs.
- An embedded Ace3 library comes with `Libs/Ace3-LICENSE.txt`. The embedded tests folder holds only the kit's shared files. Enforced by: conformance.
- A release needs `CHANGELOG.md`, `manual-changelog` in `.pkgmeta`, `.github/workflows/release.yml` calling the kit's `module-release.yml`, and `X-Curse-Project-ID` in the TOC. Enforced by: the release workflow's first step.
- `CHANGELOG.md` is for players:
  - A line only for what a player sees or feels: verb first, one idea, no period, no semicolons, the fewest words that name the exact thing.
  - Keep the game's words and the addon's terms. Join only lines that share one verb and one place.
  - A fix names what the player saw, not its cause.
  - Head a release `## vX.Y.Z (YYYY-MM-DD)`, then `### Added`, `### Changed`, `### Fixed`; leave out an empty group.
- `README.md` has one shape, from `tests/readme-template.md`; change only the placeholders (`<Module>`, `<Folder>`, `<module-slug>`, `<Brief description>`, `<Main image>`, `<Image N>`, `<Story>`, `<Features>`, `<Settings>`). It is the module's one page for a player: a module has no `docs/using.md`. Enforced by: conformance (Install, the toolkit link); the rest, by review.
  - In order: the title, the brief description, the main image, the images in a collapsed block, Jig's intro and his story in one quote, `## Features`, `## Settings`, `## Install`, `## Bugs, Suggestions?`, "Part of Jig Boltgrip's Toolkit" linking the kit. The license is the `LICENSE` file alone: plain GPL-3.0, no added terms, no License section and no notice line in source files (decision 0113).
  - The brief description is a question about the chore, then one sentence naming the module and what the character gains. It is word for word the TOC's `Notes` and the project page's summary.
  - Jig's intro is the same in every addon: `The name's Jig Boltgrip! I make gadgets to make my life easier. Why, you ask? It's simple. I may be smart, but I'm a warrior at heart. Every second saved is another for smashing!` His story follows it in the same quote. The story is Jig's own account, in the first person: a moment where a chore wasted his time, what he built for it, and what that frees him to do (decision 0112). It is the owner's text; edit it only for grammar.
- TOC fields. Enforced by: conformance.
  - `Title`, `Notes`, `Author`, `Version: @project-version@`, `X-License: GPL-3.0`.
  - `Category: Jig Boltgrip's Toolkit`, so the AddOns list groups the modules.
  - `IconTexture`: a Blizzard icon (`Interface\Icons\...`) or the module's own, `Interface\AddOns\<Module>\Art\Icon`, shipped as `.tga`, `.blp` or `.png` ([assets.md](assets.md), "In-game icon").
  - The icon reads at 20 and 16 px (`AddonList.lua`, `AddonCompartment.lua`), judged in game.
- Logo: built by `tools/logo/logo.py`. Keep `logo.png`, `logo-1200.png` and `logo-ink.png` in `docs/`; ship `Art/Icon.tga` ([assets.md](assets.md)).
- Page images. Enforced by: review.
  - At most six, in `docs/media/`, named in page order (`1-...png`).
  - 1 and 2: the main view with a mouse, then on a gamepad, same framing. 3: the choice a new player makes first.
  - Then up to three, one per thing the module does, showing the result. Never an options page.
  - Cropped to the module's own windows: no character's name, no other player, no other addon. A chat image holds the module's lines only.
  - `main.png`: up to four of them tiled, in the order a player meets them, no two alike. Built by `tools/media/composite.py`.
  - The README shows `main.png` after the brief description, then every image in a collapsed block.
  - The project page's gallery is the numbered set, uploaded by hand.
  - The project page's description is the README from the brief description to its last line, "Part of Jig Boltgrip's Toolkit", word for word, without the badges, the images and the Install section: the gallery holds the images and the page is the install. The project page shows its summary only in listings, so its description repeats it.
- The execute bit is for scripts: `tests/check-steps.sh` fails a tracked file with the bit and no `#!` line.
- Docs, the same set in every module. Enforced by: conformance.
  - `design.md`: this addon's rules and choices, each with its test or measurement in the same bullet.
  - `data.md`: saved data and the wire only.
  - `voice.md`: the chat voice.
  - `dev.md`: setup, checks, tools, release.
- What the game does goes in the kit's `game.md`; what an addon decided goes in its `design.md`. A module has no `client-notes.md`. Enforced by: conformance.
- A doc says how things are now. It lists no pending work: no to-do, no "remove once", no "until". Pending work goes on its issue. Enforced by: review.
  - `dev.md` has "Development commands". It says `/<module> help` lists them, then the log's commands. It does not list them one by one.
  - A module has no "Temporary code" section.
- Aim for these sizes: design 2,500 words, data 2,500, dev 1,000, voice 700. Go over when the other choice is a line a newcomer cannot read. Enforced by: review.
- Before a cut, list every unknown, known gap and taint finding; keep each or record its cut. Never cut a taint finding. Enforced by: review.
- The README's player part. Enforced by: review.
  - Change only what the owner was shown; never add a section.
  - Rewrite Features and Settings whole. Never append.
  - Name each option by its label.
- Files. Enforced by: review, except where named.
  - Every tracked file has a reader: the game (a TOC line), the packager, a check, a named tool or a doc that links it.
  - Every tool under `tools/` has a line in `dev.md`. Enforced by: conformance.
  - `.pkgmeta` ignores only paths that exist, and excludes all that is not the addon: `AGENTS.md`, `CLAUDE.md`, `docs`, `scripts`, `tests`, `tools`, `Libs/JigBoltgripToolkit/tests`.
- Never commit working notes: keep them out through `.git/info/exclude`, and list the tracked files before a first push. Decisions go in the kit's `docs/decisions`.
- The kit's two files are embedded unchanged. Any change to the core raises its `MINOR`, and every module takes the identical files ([setup.md](setup.md) is the move to the two-file form).

# Part 4. Quality bar

Check every line before a release.

## Fits the game

- [ ] Every frame, control, icon, font, color and label is Blizzard's own, or is listed as custom with its reason.
- [ ] Nothing native is replaced or restyled.
- [ ] Wording and capitalization follow Blizzard's; labels use the game's own strings where one exists.
- [ ] The options page follows [options.md](options.md): allowed controls only, and its rules for labels, headings, tooltips and notes.
- [ ] Chat lines use none of the game's own chat colors (whisper, emote, system) and change nothing in normal chat.
- [ ] Color is never the only signal, at least while Blizzard's colorblind mode is on.
- [ ] A value copied from Blizzard's source names its file, never a line number; nothing names another addon as a source.
- [ ] Where standing out and matching the game pull apart, it matches the game.

## Every way to play

- [ ] Every feature works with mouse and keyboard and with a gamepad; nothing is reachable only one way.
- [ ] Both were checked in game: mouse and keyboard on a desktop, a gamepad on the Steam Deck.
- [ ] The options page passed options.md, "Validating a page".
- [ ] A panel of ours in or beside a Blizzard gamepad window does what the window's own frames do, seen on a gamepad:
  - [ ] The cursor starts on a sensible button, and again when it enters our frames.
  - [ ] A row is one stop.
  - [ ] Leaving a list and returning lands on the row left.
  - [ ] The right stick scrolls the list in focus and hands back to Blizzard's when the cursor leaves it.
  - [ ] The focus glow matches the window's, and the stick icon shows on the bar being scrolled.
  - [ ] A selects and the d-pad only moves.
  - [ ] B and the hint bar act on our frames as on the window's own; any difference is recorded.
  - [ ] When the focused button disappears, the cursor lands on one still there.
  - [ ] Nothing is set or cleared in combat.
- Blizzard's code for that panel: `Blizzard_GamepadSmartNavigation/SmartNavigation.lua` and `Utility.lua`, `Blizzard_GamepadSharedUtility/FrameControlsManager.lua`, `Blizzard_SharedXMLBase/FocusEffects.lua`.
- A measured account: Recipe Vacuum's `docs/design.md`, "Entering the panel", "Focus glow".

## Does one job

- [ ] A player can say its one purpose in a sentence.
- [ ] Every option, dependency, command and thing on screen can say what needs it.
- [ ] No setting exists for a taste few will change.
- [ ] Nothing makes a Blizzard window busier than it has to be.
- [ ] It stores only what a feature reads.

## Quiet

- [ ] It speaks only when it did something the player wants to know: one line, which can be turned off.
- [ ] The first time it changes something the player did not set, one line says what, once ever.
- [ ] No window opens by itself.
- [ ] Diagnostics go to a log, not to chat.
- [ ] Development commands and traces go once their question is answered. A tagged build keeps the rest as a tester build ("Tester build").

## Correct and honest

- [ ] Everything is identified by ID; nothing depends on English text.
- [ ] What is not known shows as unknown, under the game's own word. Nothing is guessed.
- [ ] Facts are read only from loaded data. Nothing is saved from data that may be incomplete.
- [ ] Shipped data, saved data and caches each have one home. Shipped data is generated, never hand-edited.
- [ ] Edge cases are checked: several of a thing, the not-yet state, the long name, the other faction, no data.

## Resilient

- [ ] Missing, late or bad data, and a game update, make it slower, never broken.
- [ ] Every loop is bounded; nothing is asked twice of something that will not answer.
- [ ] It decides before acting, and never hides what the game shows the player.
- [ ] Hooks run after Blizzard's code, nothing is stored on Blizzard's frames, and its few globals are listed.

## Fast

- [ ] Speed is measured in the game, not judged from the code; the working build logs its own timings.
- [ ] No frame of ours over its bar, repeated work or one-off (Part 3, "Performance"), in a Deck session that used every feature.
- [ ] `tools/perf-deck` passes. Login (its first 10 s) is measured and reported apart (decision 0003).
- [ ] Every cache has a named reason it refreshes. Per-row and per-redraw work is cached or done only for what is on screen.
- [ ] Ordinary play costs next to nothing.

## Voiced lines

- [ ] Every chat line is in one file and printed by the library: one action, exact facts, no explaining what the addon will do.
- [ ] The lines are modeled on real in-game text and copy none of it.
- [ ] A voiced line has the kit's form (Part 3, "Voice").
- [ ] Settings and tooltips are in Blizzard's wording, not in the voice.

## Proven

- [ ] `luac`, `luacheck` and the offline tests pass, and a stripped release build still compiles.
- [ ] Tests run the addon's real code, and each title says what it asserts.
- [ ] Everything has been seen working in the game. What has not is reported as untested.
- [ ] Before any Deck copy: `scripts/check` and the layout diff pass, and the last frame-time table has no frame of ours over its bar.
- [ ] No new control type goes out without a clean Deck pass.
- [ ] A bug reported twice gets a test at its cause before the next copy (decision 0071).
- [ ] Before a release the code audit ran (`module-review`, "Code audit"), each fix picked its own commit.

## Kept in order

- [ ] A comment says only what the code cannot. History and long reasoning are in `docs/`.
- [ ] No working notes and nothing private are in the repository.
- [ ] It carries the same library file, license, layout and standards as its sibling addons.

## How it was built

- [ ] The game's own way was researched before designing.
- [ ] Design questions were talked through before anything was built.
- [ ] Small requests got small changes; what was approved was left alone.
- [ ] The tester's part of each test was short: the addon collects its own data.
- [ ] A current, ordered list of what was needed from the tester was kept.
- [ ] Session work reached `main` through a pull request with green CI, and nothing was released without approval.

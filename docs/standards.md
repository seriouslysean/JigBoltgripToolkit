# Toolkit standards

How every Jig Boltgrip's Toolkit addon is written, in three parts: the ethos first, because it decides everything else, then Lua practice, then WoW addon standards. Each rule says what enforces it: the kit at runtime, the shared conformance test, or review. A module's own `AGENTS.md` adds only what is specific to that module and links here.

The bar an addon is checked against before a release: [quality-bar.md](quality-bar.md). Worked examples: [Recipe Vacuum](https://github.com/seriouslysean/RecipeVacuum) and Tackletron.

# Part 1. Ethos

These rules outrank everything below, and the first three outrank the rest.

1. Fit WoW. Text, wording and behavior follow the game's own standards and design language: Blizzard's templates, atlases, fonts, colors, global strings, enums and APIs, on Forever's own frames. When standing out and matching the game pull apart, match the game. Enforced by: review, conformance.
2. Stay consistent. Every addon matches the others; the kit holds the shared way and every module follows it. Enforced by: the kit, conformance, review.
3. Be clear. Every label, line and doc says one thing plainly. Enforced by: conformance, review.
4. Do one job. Each module does one job the game leaves undone, does it well and keeps it working. Anything outside that job, or that doesn't fit it, is left out or becomes its own module. Enforced by: review, quality bar.
5. Keep it simple. The smallest version that does the job, one place for each thing, data in tables, not branches, once a table has more than one reader or more than a few entries (below that, a few plain lines read better). Duplicate only for a measured hot path, and ask before doing it. Share only code with the same semantics: code that looks alike but continues different work, stores a different shape or answers a different question stays separate. A helper moves to the kit only when two or more modules already need it; until then it is module-local. No parameter nobody passes; a helper with one caller stays only when its name carries an idea, and a module's interface functions stay even when they only forward. Enforced by: review.
6. Work from data. Behavior comes from tables and the game's own data, decisions from the docs. Back every claim with data from the game: a reading of the source or a simulation only predicts what the game does, and where the game can be asked, ask it before building on the prediction. Enforced by: review.
7. Write as one author. One way to write each job, enforced by tooling where it can be; parts share a shape only where their jobs are alike, and no field or twin method is added for symmetry (a field whose nil and false differ stays). Write docs, decision records and comments imperatively in one voice: no third person, no attributions or quotes of who decided (decision 0081). Enforced by: conformance, luacheck, review.
8. Follow the game's patterns. Patterns follow Blizzard's own code, which is the default and needs no citation; game data and our own in-game tests are the other evidence. Nothing names another addon as a source, model or comparison; embedded libraries with their licenses, development tools, game-data sites and compatibility checks at run time may be named (decision 0086). Cite an outside data source where its numbers are used (the data tool, the generated file's header, the docs), never in code comments. Nothing custom without a real need. Use Blizzard's form for a job (Part 3, "Blizzard's form") wherever it works on this client. A departure needs a measured reason and the owner's approval before it is built on, and is recorded under "Departs from Blizzard" in the module's `docs/design.md`: what Blizzard does, what the module does, the measurement with its build and device, the approval with its date, and what would let the module return. Another addon doing something is not a reason. Enforced by: conformance, review.
9. Stay quiet. Speak only when the module has done something the player wants to know, in plain game words and the machine voice (Part 3, "Voice"). Enforced by: conformance, quality bar.
10. Serve both inputs. Mouse and keyboard and gamepad are both first-class: every feature works and reads clearly either way. Never break the controller. Information or an action the player needs is reachable both ways; only an extra beside the main feature may be mouse and keyboard only, and it never gets in the controller's way. No minimap icons. No release until both are checked in game. Enforced by: review, quality bar.
11. Self found and friends first. Show what the player and their friends come across; public data (included tables, outside databases) is opt-in, never the default. The source choice defaults to Friends where the module shares, else Self Found. The suite reads as Jig Boltgrip building what he finds useful for himself and others. Built-in exceptions, each shipped on for everyone, with the player's own and friends' finds added to the shipped data and no Public level: Sparklescope 6000's chest list (fixed world objects, so one shipped list serves everyone; Sparklescope `docs/design.md`, "Chests"), and Tackletron's zone fishing levels, used only for the zone the player stands in. Enforced by: review.
12. Test only known bugs. Each test guards a known bug (Part 2, "Tests"); none for coverage, completeness or habit. Enforced by: review.
13. Docs hold the why. Reasons, decisions and history live in the docs; code comments give the reason only (Part 2, "Comments"). Enforced by: conformance (history words), review.
14. Guard only what is real. Build no guard for a failure nobody has seen anywhere; record it as a known risk with what would make it real. A case that other developers' shipped code shows is real counts as seen, and correctness, taint and conformance to these standards are never deferred for want of our own sighting. Delete a guard only when a caller you can point at makes the bad value impossible; a guard on a game function that may be absent, a value the client may hide or a second copy of the kit stays, and a fallback whose value is itself data (an `or 0` where 0 is a saved key) is not filler. Enforced by: review.

## Look before designing

- Before building a surface, list what Blizzard's own equivalent does for the player, from its source, and hold ours to that list. A list of prohibitions is not a specification.
- For anything the player sees, look at what the game does first: Blizzard's UI source ([Gethe/wow-ui-source, `forever`](https://github.com/Gethe/wow-ui-source/tree/forever)), Forever's own strings ([Ketho/BlizzardInterfaceResources, `forever`](https://github.com/Ketho/BlizzardInterfaceResources/tree/forever), `Resources/GlobalStrings/enUS.lua`), and the game itself.
- Then see how installed addons handle it, to learn what to test. Whatever is kept is re-derived from Blizzard's source or our own test, and nothing is copied (decision 0086). A survey of other projects clones and reads them, lists what was read, and reports a thin one as thin; their volume of rules, tests or guards is not evidence of quality.
- To learn whether an approach works in game, build the real implementation on the real code path and deploy it, never a stand-in behind a debug switch.
- A value or pattern copied from Blizzard's source because no API exposes it is marked once, where it is copied, with the file it came from, never a line number (line numbers go stale); a copied value (a size, an anchor, a texture path) is named at the top of the file.
- Never imitate the game's own message formats ("says:", "whispers:", bracketed names). Fit in beside them.
- Color is never the only signal. Where a color carries meaning, show a second signal, at least while the `colorblindMode` CVar is on, as Blizzard does: a letter on a debuff (`Blizzard_FrameXMLUtil/AuraUtil.lua`, `AuraUtil.SetAuraSymbol`), symbols on money (`Blizzard_SharedXML/FormattingUtil.lua`, `GetMoneyString`). Enforced by: review, quality bar.

## Writing

Every file a person reads: docs, rules, changelogs, pages, commit messages.

1. Write only what was asked. Propose an addition; never add it.
2. One fact a bullet, imperative, 25 words at most.
3. Lists first. A table only when it makes a difference. Basic markdown.
4. Keep exact names: API, path, game term, a number with its build and device.
5. State a fact once; link to it elsewhere.
6. History and rejected tries go only in decision records.
7. Cut what no reader acts on.
8. A rule obeys itself.

Format:

- Short imperative bullets; two levels of bullets at most.
- Basic markdown: headings, bullets, numbered lists, inline code, plain links.
- The same plain form in every file.

Never cut: a measurement, taint evidence, a known gap with who reaches it, "not seen in game", a privacy disclosure, legal text.

# Part 2. Lua

Lua 5.1, as the client runs. Where WoW practice and general Lua practice differ, Blizzard's own code wins (tabs, `PascalCase` functions, `UPPER_CASE` constants); otherwise the [LuaRocks style guide](https://github.com/luarocks/lua-style-guide) (one reference among several it cites, with its reasons given).

## Comments

No comment unless it says what the code cannot: why this and not the obvious thing, a measured number with its client build and device, or a trap. A comment says why, never what the code does, and never history: no quotes, dates, review findings or who decided. Point to `docs/` at most once a function, and only where a reader needs the measurement behind a choice. Debug-only blocks, third-party libraries and tests are exempt. The LuaRocks guide puts it the same way: "the implementation should be simple enough so that comments aren't needed". Enforced by: conformance (history), review.

## Tests

Rules for every module's tests, from the community's practice for WoW addons and Lua; Blizzard publishes no testing standard.

1. Test only to prevent a specific, known bug. The test's title says what it asserts; a comment names the bug only where the title cannot carry it.
2. Run tests under Lua 5.1 semantics, as the client does.
3. Use the community's test runner (busted), not a home-made one. It finds the specs through a `.busted` file in the repository root ([busted docs](https://lunarmodules.github.io/busted/): "You can create a .busted file in the root").
4. Stand in for only the game calls the code makes, and check the stand-ins against the client's own API documentation so they cannot drift.
5. Run the addon's real files; never re-implement them in a test.
6. Assert what a player or a saved file would see, never which internal calls were made.
7. Test the release build as well as the working build.
8. Never let a test skip itself; a missing input fails the run.
9. Prove each new test can fail: break the code, watch it fail, restore it.
10. Treat offline tests as evidence, not proof; confirm in the client before calling work done.
11. Never test offline what only the client decides: taint, combat lockdown, gamepad navigation, frame timing, load order and cost on the device. Check those in game, and record the result with its build and device: what the game does in the kit's `game.md`, a module's choice in its `docs/design.md`.
12. A fixture's first lines say where it came from: a real saved file, a recorded payload, or made up to a named shape.
13. Set no target for coverage or for the number of tests, and build no stand-in for the whole client. A spec that guards no named bug is removed.

Enforced by: review, the check script (rules 2, 7, 8), conformance (stand-ins, once checked against the API docs).

## Code

| Pattern | Rule |
|---|---|
| Namespace | `local addonName, ns = ...`; nothing global but saved variables, slash commands and frames the game must find by name (a key binding's click target, a window closed by Escape), all listed in `.luacheckrc` |
| Constants | Name every path, and every number used more than once, copied from Blizzard's source or measured, at the top of the file; a number used once as a plain local offset in a layout may stay inline |
| Names written once | `Core.lua` looks the libraries up once and keeps them on the namespace (`ns.toolkit`, `ns.L`); locale tables are named by the addon's name from the TOC (`local addonName = ...`), never a string. The addon's own name and its saved variables follow the same rule: the name comes from the TOC, and saved variables are read in the one file that keeps them on the namespace (`ns.db`). A string that is a contract (a message prefix, an export format) is a named constant. A numeric ID used in more than one file is named once too. Other files reach a shared object by one name (a part may keep its own reference to its owner), and one concept keeps one name across files. Enforced by: conformance, except numeric IDs, handles and names of concepts (review) |
| Hooks | After Blizzard's code only: `hooksecurefunc`, `ScrollUtil.AddInitializedFrameCallback` |
| State on Blizzard frames | In a weak-keyed side table, never as fields on their frames |
| Module record | `ns.module = toolkit:NewModule(addonName, class, command)` in `Core.lua`, at file load: the one handle every file passes to the kit (`Say`, `Trace`, `Log`, `EventFrame`); no per-module stand-in, wrapper or `if ns.module` guard. `RegisterModule(addonName)` later adopts the same table |
| Settings and commands | Through the toolkit library: `RegisterModule`, `RegisterCommands`, `FinishModule`; one command table drives chat help and the settings rows |
| Events | A frame that listens for events comes from `lib:EventFrame(module, handlers)`; a module never creates one itself or sets `OnEvent` (Working build helpers) |
| Chat lines | All in one `Voice.lua`; code never holds a line inline |
| Lua | 5.1, as the client runs; `luacheck` with reads of WoW globals allowed and writes reported. Embedded libraries are left out with `exclude_files`, and `tests/` gets busted's globals through a `files[...]` entry ([luacheck config](https://luacheck.readthedocs.io/en/stable/config.html)) |

Suggested files: `Core.lua` (saved data, schema, migrations), `Voice.lua`, `Settings.lua`, `Troubleshooting.lua`, feature files, `Data/` for shipped data, `tools/` for generators, `tests/`, `docs/`.

A new surface is built as Blizzard builds one: a mixin per part whose methods share state on a frame (`Mixin`, `CreateFromMixins`; `Blizzard_SharedXMLBase/Mixin.lua`), its methods on the mixin table and its state on the frame (`self`), one part per file, file-level locals kept for constants. `Blizzard_Professions/Blizzard_ProfessionsCrafting.lua` is 1,575 lines with 9 file-level locals and 49 methods on 5 mixins. A file near Lua's 200 locals in a main chunk or 60 upvalues in a function shows this form was not followed; the remedy is the mixin structure, not regrouping locals. Restructuring an existing file to it is a designed change with an in-game pass on both inputs, not a drive-by.

A change made for readability, tidiness or simplification changes no saved key, wire field, public kit function, player-facing text or callback another file already holds. Its risk is proven, not labelled: a comment-only change leaves the same code once comments are stripped from both sides (a Lua-aware strip, compared token for token; stripped bytecode still carries line numbers, so it differs when a comment line goes); a debug-only change leaves the release tree identical (each file with its `--@debug@` blocks dropped, as `tests/module-check.sh` builds it, compared before and after); anything else is a behavior change and is tested as one. Enforced by: review.

## Checks

- One command, `scripts/check`, runs every check; the pre-push hook (`.githooks/pre-push`, copied byte for byte from splitleafhq/.github) runs it before every push, and CI runs it on every pull request and push to `main`. Turn the hook on once per clone with `git config core.hooksPath .githooks`; never skip it. A clone symlinked into the game's `AddOns` folder also sets `git config core.fileMode false`, and a new script gets its execute bit with `git update-index --chmod=+x` ([client-notes.md](client-notes.md), "Repository and CI").
- A module's `scripts/check` exports what its specs read and runs the kit's shared steps, `Libs/JigBoltgripToolkit/tests/module-check.sh`: Lua 5.1 syntax, ShellCheck and shfmt on `scripts/check`, `xmllint` on the module's own XML when it has any (the client reads `Bindings.xml` by name, so nothing else parses it), file modes (a tracked file with the execute bit must start with `#!`), luacheck, conformance, the release build with debug blocks removed, and the specs on the source and on that release build. Each step prints one `ok` or `FAIL` line with its seconds; a failure shows its output and fails the run. Inputs a spec needs (Blizzard's UI source at a pinned commit, a saved file) are provisioned by `scripts/check` or kept as made-up fixtures in `tests/fixtures`, so no spec ever skips.
- A module's `.github/workflows/ci.yml`, named `CI`, has one job, `test`, which calls the kit's `.github/workflows/module-ci.yml` at a pinned commit; that workflow installs the pinned tools (Lua 5.1, luacheck 1.2.0, busted 2.3.0, ShellCheck 0.11.0, shfmt 3.14.1, actionlint 1.7.12, and `xmllint` from the runner's `libxml2-utils`) and runs `scripts/check`. Every module pins the same kit commit, the one that last changed the workflow; conformance fails a `ci.yml` without a full commit hash. Every check runs on PUC Lua 5.1, at home as in CI; `tools/setup-lua.sh` builds it (decision 0082). A change to a workflow is run with act on the local Podman before it is pushed.
- The kit's own `scripts/check` also lints its workflows with actionlint, since a mistake in the shared release workflow would otherwise show only when a module pushes a tag. Dependabot (`.github/dependabot.yml`) opens a pull request each month when an action pinned by commit has a newer release; nothing else refreshes those pins.
- A new module starts from `tools/new-module.sh` in the kit, which copies `skeleton/` (the smallest module that passes every check), embeds the kit's two files, LibStub and AceLocale, turns the hook on and runs the check.
- Specs are `tests/*_spec.lua`, found by the `.busted` file in the repository root. Inputs the specs need (a UI source checkout, a saved file) come in as environment variables, not fixed paths. The client's globals are set on the real global table (busted gives each spec function its own environment, which the loaded addon files cannot see), so a spec wraps its `it` and `setup` functions to run there.
- `luacheck` lints `tests/` with busted's globals (`std = "+busted"`).
- Tests run the addon's real code, against a real saved-variables file and, where the interface matters, against Blizzard's real UI code from the source mirror.
- A test stand-in must not share a value with the code under test. A stand-in color defined equal to the constant it was compared with hid a bug here until it was seen in game.

## Conformance

One checker, `tests/conformance.lua` (not a busted spec: it runs on each addon's own files), runs the rules above on each addon's own files, so a rule lands in every addon at once and no addon drifts. It travels with the library in `Libs/JigBoltgripToolkit/tests/` together with `tests/stubs.lua`, the kit's stand-ins for every client call it makes; the addon's packaging leaves that folder out. Each addon's checks run `lua Libs/JigBoltgripToolkit/tests/conformance.lua .` on PUC Lua 5.1. It checks:

- the addon's own files: no call to a function only Blizzard's `Blizzard_Deprecated*` addons define (`tests/deprecated.lua`, from the Forever source); no chat, options rows or working-build setup outside the kit (`DEFAULT_CHAT_FRAME`, `print(`, `Settings.Create*`, `CreateSettingsListSectionHeaderInitializer`, `SetCVar("scriptErrors")`); nothing that taints the Gamepad UI ("Gamepad UI" below: `Settings.CreateDropdown`, `Settings.CreateElementInitializer`, `Menu.ModifyMenu`, `MenuUtil.CreateContextMenu`, `SetupMenu`, `ShowUIPanel`, `HideUIPanel`, `OpenWorldMap`, `StaticPopup_Show` (its gamepad bindings activate tainted; say it in chat instead), `AddShownPredicate`, `Settings.RegisterInitializer`, `Settings.RegisterCanvasLayoutCategory`, `Settings.RegisterCanvasLayoutSubcategory`, and the banned initializers listed in [options.md](options.md), "Banned controls"; inside a working-build block only `Settings.CreateDropdown` and `Settings.OpenToCategory` pass, the two Control Test measures, and `Settings.CreateElementInitializer` never does); a row kind other than checkbox, choice or keybinding; the options-page text rules in [options.md](options.md), "Checks"; no XML; packager markers alone on their lines and in pairs;
- log calls: every `Trace`, `Log`, `LogAll` and `LogLine` call, debug blocks included, has a literal event, then pairs of a string-literal key that passes the logger's own pattern (read from `JigBoltgripToolkit.lua`) and one value. Limits: a call or `...` as the last value may return several, so it fails unless parenthesized; one as the last argument where a key belongs is a list of pairs and is left to the logger when it runs; `Debug` takes a finished string and its keys are not read;
- temporary lines: each `-- question <event>:` entry in `Troubleshooting.lua` names an event some `Trace` writes, and each such `Trace` sits in a debug block or is kept by a tester build ("Working build");
- the embedded kit: no XML, and the same two files as the toolkit checkout beside the addon when there is one; the TOC loads the core, then `Work.lua`; no module file looks the kit up (the work file sets `ns.toolkit`);
- `AGENTS.md`: its first `##` section is the kit's `tests/agents-opening.md`, word for word, so every module's agents read the same rules first;
- translations: every key in a `Locales/<locale>.lua` is an English key, with the same format arguments;
- namespace fields: every field set on the module's namespace, or on a table kept there, is read somewhere else in the module;
- locale keys: every key in `Locales/enUS.lua` is written as `L["key"]` in code; a key built at run time says `-- run time: <where>` on its line;
- lint declarations: every `read_globals` name in `.luacheckrc` is an identifier in the module's Lua, tests or tools. One limit holds for all three: a name that appears as a string, or a table walked or indexed by a variable, counts as read;
- the repository ("Repository" below): every root file is there; `LICENSE` is GPL-3.0; an embedded Ace3 library comes with `Libs/Ace3-LICENSE.txt`; the TOC sets `Title`, `Notes`, `Author`, `Category: Jig Boltgrip's Toolkit`, `Version: @project-version@`, `X-License: GPL-3.0` and `IconTexture`; `ci.yml` calls the kit's workflow at a full commit hash; `.pkgmeta` leaves out the repository-only folders; `README.md` has the one shape; every hand-written file of the addon, and the kit's two files, opens with the license notice; the embedded tests folder holds only the shared files;
- other addons' names: no tracked file holds one, code included. The names are kept as SHA-256 hashes, so the checker names none (decision 0086);
- docs and comments: no line of a tracked `.md` file or Lua comment names who decided (an `owner` with a date or a quote, an assistant named as a source, a quoted-words section); the kit's own checks run the same pattern list with `--voice`;
- the addon loaded on the stand-ins: headings, labels, tooltips, command descriptions, source choices and voiced lines against the rules marked "Enforced by: conformance".

Runtime checks stay for what would break the page or the line; style is never a load error for a player. A rule marked "Enforced by: review" has no check yet.

# Part 3. WoW addon standards

Blizzard's UI Add-On policy, Forever's own interface code and our own in-game tests; each section cites its source.

## Blizzard's form

Where to read Blizzard's way of doing each recurring job, before writing a pattern. Paths are under `Interface/AddOns/` in [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), branch `forever`; `AG/` is `Blizzard_APIDocumentationGenerated/`, the client's own API documentation, which marks what may return nothing (`MayReturnNothing`, `Nilable`) and what is secret. Read at d9c22e3 (1.60.1, build 71139); `tools/client-audit.sh` reports what a new build changes.

| Job | Blizzard's form | Read |
|---|---|---|
| Start after the addon and its saved variables load | `EventUtil.ContinueOnAddOnLoaded`, `ContinueAfterAllEvents` | `Blizzard_SharedXML/EventUtil.lua` |
| Events between our own parts | `CallbackRegistryMixin`, `EventRegistry` | `Blizzard_SharedXMLBase/CallbackRegistry.lua` |
| A burst of events | A dirty flag and one deferred pass: `RunNextFrame`, which is `C_Timer.After(0)` | `Blizzard_SharedXMLBase/FunctionUtil.lua` |
| Item or spell data not loaded yet | `Item:ContinueOnItemLoad` for one item; `C_Item.RequestLoadItemDataByID` answered by `ITEM_DATA_LOAD_RESULT` where many items share one handler; `ContinuableContainer`; nil means not loaded, and the callback also runs on failure | `Blizzard_ObjectAPI/Mainline/Item.lua`, `ContinuableContainer.lua`, `AsyncCallbackSystem.lua`; `AG/ItemDocumentation.lua` |
| Reading a tooltip | `C_TooltipInfo` lines by type and ID, `TooltipDataProcessor`; never the text | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua`; `AG/TooltipInfoDocumentation.lua` |
| A list | A data provider and a ScrollBox, which makes only the rows in view. Under the Gamepad UI a list of ours is a native scroll frame with a window of frames from Blizzard's pool, because a ScrollBox made by addon code is refused at selection ("Gamepad UI" below) | `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua`, `ScrollBoxListView.lua`; `Blizzard_ProfessionsTemplates/Blizzard_Professions.lua` |
| Reusing frames | `CreateUnsecuredFramePool`, `CreateObjectPool`, with a reset function | `Blizzard_SharedXMLBase/Pools.lua` |
| Options | The Settings API | `Blizzard_Settings_Shared/Blizzard_ImplementationReadme.lua`; "Options" below |
| A menu | `MenuUtil` (taints under the Gamepad UI when opened from addon code: clean-paths.md) | `Blizzard_Menu/11_0_0_MenuImplementationGuide.lua` |
| A tooltip of our own | `GameTooltip_SetTitle`, `GameTooltip_AddNormalLine` and the rest | `Blizzard_SharedXML/SharedTooltipTemplates.lua` |
| Gamepad navigation of our frames | Buttons, the `SmartNavigation_Mark*` functions and `SmartNavigation_SetCustomCursorAnchorPointForFrame` for a wide row, out of combat | `Blizzard_GamepadSmartNavigation/Utility.lua`, `SecureHelper.lua`; "Gamepad UI" below |
| Secret values and restrictions | `issecretvalue`, `C_RestrictedActions` | `AG/FrameScriptDocumentation.lua`, `AG/RestrictedActionsDocumentation.lua` |
| Export and addon messages | `C_EncodingUtil`; `C_ChatInfo.SendAddonMessage` and its result codes | `AG/EncodingUtilDocumentation.lua`, `AG/ChatConstantsDocumentation.lua`; "Sharing" below |
| Measuring cost | `C_AddOnProfiler` metrics and `MeasureCall` | `AG/AddOnProfilerDocumentation.lua`; `Blizzard_AddOnList/AddonList.lua`; "Performance" below |
| An entry in the game's addon menu | `AddonCompartmentFunc` in the TOC | `Blizzard_Minimap/Mainline/AddonCompartment.lua` |

Blizzard's interface does not spread work across frames with a time budget: it defers once and rebuilds, and its lists make only the rows in view. The family's per-frame time budget ("Resilience" and "Performance" below) is therefore a departure of its own, kept for the measured cost of work on the Deck, and each module lists where it uses one (Part 1, rule 8).

## IDs, never text

- Identify everything by ID: items, spells, recipes, NPCs, quests, maps, categories. Names are for display.
- Never match English text. Where a test on text is unavoidable, test its shape, not its words: "is there a number in it", "is the category empty", compared against the game's own localized string.
- Before settling for a name match, look for the ID in tooltip data. `C_TooltipInfo` lines carry fields the plain API does not: a recipe item's `ItemSpellTriggerLearn` line holds the recipe's spell ID, which replaced a whole name-matching scheme.
- Labels come from Blizzard's global strings where one exists (`DISPLAY`, `SOURCES`, `MISCELLANEOUS`, `UNKNOWN`), so they are translated for free.

## Data

Each kind of data has one home, and none is copied into another.

| Kind | Home | Rule |
|---|---|---|
| Seed: what the game says about itself | A generated file in `Data/`, shipped | Generated by a script from the client, never edited by hand, IDs only |
| What players saw | Saved variables | Found and shared kept apart; a later sighting updates and never deletes |
| Cache of game facts | Saved variables, stamped with the game build | Rebuilt when the build changes |
| Development captures | Saved variables, working build only | Never read by released code |

- Saved data has a schema number and ordered migrations, one function per step, and only a step repairs it, never the live path (Blizzard steps its own saved data by version number: `Blizzard_Console/Blizzard_Console.lua`, `DeveloperConsoleMixin:OnEvent`, and one reader per data version in `Blizzard_CooldownViewer/CooldownViewerSettingsDataStoreSerialization.lua`, `ReadDataVersion1` to `ReadDataVersion5` and `DeserializeLayouts`), run by `lib:LoadSaved(module, globalName, { schema, migrations, defaults, legacy, character, characterDefaults })` once the saved variable has loaded. A save from a newer build is never rewritten: the module runs on an empty copy and the saved variable keeps its newer data and schema number, because lowering the number would run the steps again on migrated data after the next upgrade. Defaults are copied in for keys that are nil, and key by key inside a keyed table of defaults (a list is one value and is never topped up). A saved variable that is not a table is treated like a newer save. When either the account or the character saved variable is newer (or not a table), neither is written in that load, no stamp, no defaults, no step, and the module runs on empty copies of both. A character table has its own `schema` and runs `characterMigrations[step](characterDb)` from its own number; an unnumbered one is taken as current (stamped with this build's number, no step runs for it), whatever the account's own number is. A migration step is written to be safe to run twice, because one that errors has already changed the table and runs again on the next load. Enforced by: the kit.
- Seed data never enters saved data. Save only what the seed lacks, and drop it at load once the seed covers it.
- A generator refuses to remove or change existing entries without an explicit flag, so a capture cut short cannot ship.
- Received data is validated field by field and never executed.

## Resilience

- Item and spell data load on demand. Check `C_Item.IsItemDataCachedByID` (or the spell equivalent) before reading a tooltip; a tooltip read too early comes back with lines missing and looks complete.
- Never save a fact read from data that might be incomplete. Return "not known yet" and try again later.
- A requirement shown on a recipe can belong to the item it makes. Read each fact from the thing that owns it.
- Remember what will not answer. An item that never loads, or a peer that cannot be reached, is asked once, not on every run.
- A loop over game data whose size the client does not bound has a hard cap. One that cannot fit a frame is split across frames with a time budget (a step always advances at least one item; a departure each module lists, "Blizzard's form" above), and a ticker runs its step in `pcall`, so an error ends the work instead of repeating every frame. The budget gives way only to the exemption under Performance.
- Decide before acting rather than hiding the result. Check that a whisper can arrive (online, this realm, this faction) instead of filtering the game's error line; never hide anything from the player's chat.
- Guard values the client may hide before comparing or formatting them, through the kit: `lib.Readable(value)` (false for nil and for a hidden value), `lib.Describe(value)` (`"<secret>"` or `tostring`) and `lib.GUID(guid)` (kind and numeric ID, nothing for an unreadable GUID); never a bare `issecretvalue`. Enforced by: review.
- A gamepad check is `lib.IsGamepadUI()`, the kit's, nil-safe where the client lacks `InputUtil`.
- Additive first: a new path for a case the old one missed is added beside the old path until it is proven in game.
- Keep a fallback for what the seed or cache lacks, so a game update degrades to "slower", not "broken".

## Performance

- Measure, then fix what the numbers name. The working build times its own work all session and writes the table to the saved log; a guess about the slow part was wrong once here and the table was right.
- What the game judges by. Blizzard's addon list shows each addon's "Current CPU" (`RecentAverageTime`) and "Peak CPU" (`PeakTime`) (`Blizzard_AddOnList/AddonList.lua`, `UpdateOverallMetric`), and the client raises its own performance warning for an addon (`C_AddOnProfiler.CheckForPerformanceMessage`, polled every 10 s out of combat in `Blizzard_AddOnPerformance/AddOnPerformance.lua`). The profiler counts all of an addon's code in a frame: hooks, frame scripts, template setup and tooltip callbacks, not only what the kit times. Its count buckets are frames over 1, 5, 10, 50, 100, 500 and 1000 ms (`Enum.AddOnProfilerMetric`). The profiler's number is the truth; the kit's own timing (`slow frame`, `timing`) says where the time went, and a frame the profiler counts that the kit's timing does not explain is untimed code (the `peak rose` line shows the gap).
- Tiers, by a frame's milliseconds, the profiler's buckets: under 5 not logged; 5 to 10 `watch`; 10 to 50 `slow`; 50 to 100 `hitch`; 100 and over `freeze`. 5 ms stays the signal worth looking at, not the game's cutoff (the client decides its warning itself, and its threshold is not published). A hitch or a freeze is always looked into, whatever caused it. Blizzard's performance warning never fires for a module.
- Context decides what a tier costs. Work repeated on every input (a scroll step, a cursor move, an event in combat) stays small: a scroll step measures 1 to 2 ms (Recipe Vacuum's list, Deck, 2026-11-30), and any repeated work above 5 ms is a finding. A one-off (login, a window opening) is judged by its time to ready and by its worst frame against one display frame, about 16 ms at 60 frames a second: a one-off frame over that is split or moved off the frame that shows it.
- Work that cannot fit is split across frames. A split keeps its progress and always advances at least one item per frame, so slower hardware finishes later and never starves; never "stop and try again next time" on a time cap, which slower computers would never get past. Two things are exempt from these bars, with the measured cost logged each time: a frame whose only work is one indivisible item (one tooltip, one call that cannot be split), and a named atomic section that must not span frames, listed in the module's client notes with the reason. `tools/perf-deck` reads each module's numbers from its Deck log and fails on a hitch or a freeze; the profiler's counts cannot tell a one-off from repeated work, so the two bars are judged on the `slow frame` lines.
- A frame made from a Blizzard template costs by where it is made. Created inside a shown hierarchy it cost 6 to 19 ms a frame on the Deck; created under a hidden holder and moved into place it cost about 0.16 ms (35 frames in 7.6 ms; Recipe Vacuum, Deck, 2026-11-30, build 71139). Make frames under a hidden holder, ahead of need and a few a frame, and move them in on use. An older note blamed garbage collection for the cost; that was a guess and the measurement does not support it.
- CPU and memory are first-class, validated like any other behavior. Each working-build session writes, per module, at logout: the game's CPU measure (`C_AddOnProfiler`: session average, peak, frames over 1, 5, 10, 50 and 100 ms) and memory as Blizzard's AddOns list reads it (`UpdateAddOnMemoryUsage`, `GetAddOnMemoryUsage`; `AddonList.lua`, `AddonListMixin:UpdateAddOnMemoryUsage`), at login plus 10 s and at logout, with the growth and all addons' Lua total. `tools/perf-deck` shows both for every module; a change that moves either is measured on the Deck before and after. Budgets for memory and growth are set from the first week of logged play, not guessed.
- Cache what is expensive, with a named event that clears it. Know for each cache what refreshes it.
- Do first-open work lazily: only for rows on screen, as they are drawn, with one coalesced redraw when answers arrive.
- What is fixed for a game build is read once per build and kept, not once per session.
- Skip work whose inputs have not changed: key it on the selection, a change counter and the zone.
- Server requests are paced in small batches, and only for what has never been asked.
- Ordinary play costs almost nothing: non-relevant loot is one item-class check.

## Gamepad UI

On WoW Forever with the Gamepad UI (Steam Deck), anything addon code adds into Blizzard's Settings list or menus is tainted, and Blizzard's gamepad navigation refuses to work on it. The same rule holds for every input: one way, not a gamepad-only branch: no cards, Blizzard's standard controls, and enough supporting text.

Never use Blizzard's shared HelpTip (`HelpTip:Show`): it writes onto pooled Blizzard frames, and Blizzard's action bar update then reads them tainted and is blocked in combat (Tackletron, 2026-11-27). No module shows a tutorial tip at all ("Voice" below). Enforced by: conformance.

- Never write into Blizzard's lists, menus or panels from addon code. The exceptions are adding a frame's name to `UISpecialFrames`, which Blizzard reads as a list of names for addons (`CloseSpecialWindows`, `UIParentPanelManager.lua`, which it runs through `securecall`), and the window's scroll frame for the right stick (a panel of ours, below). Evidence: the kit's source cards, a custom row built with `Settings.CreateElementInitializer`, could not be reached or changed with the d-pad and broke navigation of the list (seen in game, 2026-11-26); `SmartNavigation.lua` refuses an insecure target (`EnsureIsSecure`) and the client reports `ADDON_ACTION_FORBIDDEN` for `SetPreferredGamepadInteractTarget`. Enforced by: conformance.
- No addon-owned dropdowns or menus (`Settings.CreateDropdown`, `Menu.ModifyMenu`, `MenuUtil.CreateContextMenu`, `SetupMenu`); a choice is Blizzard's slider. Evidence: opening an addon-owned Settings dropdown runs the addon's option function, then the menu takes gamepad focus and taints; the kit's own source-choice dropdowns broke Settings navigation on the Steam Deck, and Blizzard's slider fixed it (2026-11-26). Enforced by: conformance.
- No row hidden by state (`AddShownPredicate`), no row added through `Settings.RegisterInitializer`, and no checkbox with a slider or a dropdown in one row. Evidence, Steam Deck, 2026-11-26, other addons off: a shown predicate blocked the page switch; registrar rows could not be reached and rendered differently; a page with checkbox and slider rows blocked once and passed once. The full list of allowed and banned controls is in [options.md](options.md). Enforced by: conformance.
- No `ShowUIPanel`, `HideUIPanel`, `OpenWorldMap` or `ToggleWorldMap` from addon code. To open a Blizzard window, hand Blizzard data and let its own code run: a secure button whose macro names one of the game's slash commands (`/mappin <map> <x> <y>` opens the map on its zone), or whose `click` action presses a Blizzard button. Never `/run`, `/script` or `/dump` in a macro: script text runs tainted even from a secure button. Every clean path and trap, measured or not, is in [clean-paths.md](clean-paths.md); read it before opening, clicking or changing anything of Blizzard's. Evidence: decision 0068 (Steam Deck, 2026-11-27): the map opened from addon code, and moved to another zone from addon code, each tainted the gamepad bindings until a reload; `/mappin` from a secure button stayed clean through combat. Enforced by: conformance.
- Our own controls are real `Button`s, so the gamepad cursor can focus and click them (same sources). Enforced by: review.
- A control that needs a protected frame has one behaviour. In combat, when the protected frame can be neither shown, hidden, moved nor given attributes, hide and unanchor it on `PLAYER_REGEN_DISABLED`, grey out the control with the game's `ERR_NOT_IN_COMBAT` as its tooltip, and place it again on `PLAYER_REGEN_ENABLED`; no combat fallback that does part of the job. If the control's window is open when combat starts, the device says why once a session, in its voice. Decision 0083. Enforced by: review.
- A decoration on a Blizzard frame lives in our own weak table keyed by that frame, and nothing is written onto Blizzard's frames. Evidence: Recipe Vacuum's rows inserted into Blizzard's recipe list stopped the d-pad, refused in `SmartNavigation` `EnsureIsSecure` (Steam Deck, 2026-11-26). Enforced by: review.
- Under the Gamepad UI Forever shows one window at a time: opening the character window from the gamepad radial closed Professions (seen on the Steam Deck, 2026-11-26). A panel of ours is a child of a Blizzard window, never a window of its own, and one that extends a window shares its gamepad record. The one shared value it may set is the window's scroll frame for the right stick, through `SmartNavigation:SetScrollFrameForFrame`, restoring the value it read. Enforced by: review.
- Navigation between our frames and Blizzard's is the game's own nearest-button search, and the addon never moves the cursor after it lands (a visible hop). Our frames are arranged or marked so the search answers right: ignored, or given a cursor anchor at a wide row's left edge, as Blizzard's Settings category list does (`Blizzard_Settings_Shared/Blizzard_CategoryList.lua`), because the search measures a wide row from its centre and small buttons beat it. Measured: `game.md`, "Gamepad"; Recipe Vacuum's `docs/design.md`, "Entering the panel". Enforced by: review.
- The options page opens through `lib:OpenOptions(module)`, never `Settings.OpenToCategory`: the open itself is Blizzard's (`Blizzard_Settings.lua`: the call only asks the client, whose `SETTINGS_PANEL_OPEN` the panel answers with its own `ShowUIPanel`), but the call then selects our category from addon code, and the Steam Deck log shows that selection (`SettingsPanel.lua` `FocusContainer`, `SelectButton`, `EnsureIsSecure`) blocked. So under the Gamepad UI the kit says where the page is instead, and the Open buttons print that line when pressed. The interface style is asked where it is used and never kept, because the client switches it on `INPUT_DEVICE_INTERFACE_TRANSITION` without a reload (`Blizzard_SharedXML/InputUtil.lua`). Whether `C_SettingsUtil.OpenSettingsPanel` alone avoids the block is untested on the Deck. Enforced by: conformance.
- A list of our own is a native `ScrollFrame` (`UIPanelScrollFrameTemplate` or `ScrollFrameTemplate`) holding the list's full height in one child, with real `Button`s only for the items near the view, placed at their true positions and taken from Blizzard's `CreateUnsecuredFramePool` (`Blizzard_SharedXMLBase/Pools.lua`). The gamepad moves between buttons that exist and scrolls the frame with the engine's own calls, which Blizzard's secure navigation accepts: 88 and 104 cursor moves with no refusal (Recipe Vacuum, Steam Deck, build 71139, 2026-11-30). A frame in the window is never given another item while it is in the window. A `ScrollBox` made by addon code cannot be used: it is refused at selection (`EnsureIsSecure` under `SelectButton`), as recorded in `game.md`, "Gamepad". Evidence for the second half: a pool of one screenful of relabelled rows left the d-pad stuck at the last row shown (Steam Deck, 2026-11-26). Enforced by: review.
- Selection works as Blizzard's lists do: a press (gamepad A or a click) selects, and what it shows stays until the next selection; moving the gamepad cursor or hovering only shows a tooltip. Nothing changes layout on focus: the d-pad has to leave a row to reach the controls its selection shows, and a layout that moves on focus moves rows under the cursor (Recipe Vacuum's panel, 2026-11-26). Enforced by: review.
- Shared findings about the client are in [client-notes.md](client-notes.md).

## Voice

- An item named in a chat line is its link, as the game names items in chat, through `lib.ItemText(itemID)`: the link, or the name until the item is cached.

- No tutorial tips (`HelpTip`, `HelpTipTemplate`): the Gamepad UI never shows them. First-use guidance is a once-only voiced chat line through `lib:SayOnce`, the same on every device and held in the kit (decision 0074). Conformance fails a tip.

The toolkit's chat lines show a gnomish machine at work: the noise it makes, then its own report, the way the game's robots speak. "Boltgrip's Recipe Vacuum whirs and rattles. Intake complete! 2 recipes from Corporal Bluth!" is the model for every line in every module.

1. Two parts (enforced by: runtime, both required; conformance, the end marks). The noise: a short present-tense phrase, no end mark ("whirs and rattles", "starts whirring and beeping"); the library adds the period after it. The report: one or more robot-speak beats, each ending in "!", with no "I" and no subject ("Intake complete!", "Hostile contact detected!"). A monitoring line, where a device watches or measures, uses one fuller diagnostic sentence instead, at most two beats in all ("Line extended, sensors monitoring bobber for splash coherence!"); alerts stay short. Decision 0093. In code, `lib:Say(module, noise, report)`.
2. The noise never repeats the device's name. No doubled words, no questions, no jokes.
3. Facts stay exact: real counts, names and places. An invented reading may be named as flavor, never with a number (decision 0093). A line that changes a setting ends its report with the plain effect ("A lure for every cast!"); other lines do not explain what the addon will do.
4. Read real in-game gnome text before writing a line and model on it without copying it: Homing Robot OOX-17/TN ("Flight systems online! CLUCK! Engaging rockets for transport to Booty Bay!", [Rescue OOX-17/TN!](https://warcraft.wiki.gg/wiki/Rescue_OOX-17/TN!)), the Mobile Alert System, Tinkmaster Overspark ("Our scanners report...").
5. Each device speaks in the terms of what it does, taken from the game's own machines: Recipe Vacuum's pin locks coordinates, triangulates a place and deploys a pin, and refuses to triangulate under fire. Read the game's escort robots and gnomish devices for those terms (the OOX homing robots, the Target Acquisition Device copters of Gnomeregan) before naming a new action. The game's terms come first; other on-brand words, invented ones included, fit too. Decisions 0084 and 0093.
6. Word bank. A new monitoring line picks from these words, game terms first, mixed and matched, or uses another on-brand word; the line itself is still chosen before it ships.
   - Readings, game terms: resonance, coherence, pressure, polarity, flux, static, anomaly. Then on-brand: vibration, tension, cohesion.
   - Device words: aquadynamic, gyromatic, gyrostabilizer, hyperconductive, microfilament, sensors, lens, detector.
   - Tackletron: anti-escape countermeasures, scanning life forms (not everything it catches is alive: chests and the like), ripples, velocity quotient.
   - Recipe Vacuum: flow gauge, collectronic, gizmonitor, triangulated (the verb, as in the pin line).
   - Sparklescope 6000: hyper-radiant, telescopic lens, spatial lock, residue.
   - Buffulator and Omniadjustor: recalibrating, calibrate, supercharge, overcharge, servo-balancers, combobule rating.
   - The per-device words come from the game's text: dialogue, quests and books in a Classic 1.12.1 database dump, items and spells in build 1.60.1.71091. Being in that text is not proof it is in Forever.
   - The shared game terms are item and spell names in the client's data (build 1.60.1.71091), and "sensors" is from OOX-17/TN. A name in the data is not proof a player meets it.
7. Fitting the game's forms is the aim. What a line never borrows is one of the game's own chat colors (whisper, emote, system announcement), which would make it read as that kind of message.

### Plain text

Everything a player reads outside the voiced line: options labels, tooltips, notes, option descriptions, command help, window titles. Be specific and use game terms, as the voiced line does.

1. Name the exact game thing: Fishing skill, lure, fishing pole, trainer, vendor, recipe, "a fish got away". Never the addon's machinery: addon, data, database, community, server, sync, export, record. Enforced by: conformance (a word list).
2. Say the number and what it is for ("%d to cast, %d so no fish get away", not "from %d").
3. Prefer the game's own phrases and global strings.
4. A setting's text says exactly what changes when it is on.
5. Source choices share one sentence shape in every module (rule under Options). Enforced by: runtime (`lib:SourceChoices` writes the sentences) and conformance.
6. WoW-style plain language in simple, short sentences: no colons or semicolons in labels, tooltips, notes, option descriptions or command help; sentences of 16 words at most; a note 120 characters at most. Enforced by: conformance.

### Translations

Every string a player reads is looked up through AceLocale-3.0 (Ace3), English by default, the key being the English text. Each module keeps its own `Locales/enUS.lua`; the kit registers its own strings as "JigBoltgripToolkit". An addon embeds `Libs/AceLocale-3.0` before the kit, and without it the kit's English stands. Releases ship English only for now; other languages are added as files, made with Opus against Blizzard's own translated game terms, as [translations.md](translations.md) describes (whole sentences, format arguments kept, game terms read by ID with `tools/glossary.lua`). Working-build lines stay English. Enforced by: conformance (player text written in place outside working-build blocks fails; a language file's keys and format arguments must match English).

### Delivery

The library prints every chat line, and an addon keeps no chat formatting of its own.

| Call | Prints | Use |
|---|---|---|
| `lib:Say(module, line, ...)` | the gear mark, "Boltgrip's", the device's name, the noise and a period, the report | a voiced line: `line` is a `Voice.lua` entry `{ noise, report, reportOne }`, the arguments format the report, and a first argument of 1 picks `reportOne` |
| `lib:Print(text)` | the gear mark, the text, in Blizzard's light grey | a plain notice: a short fact for the player (where a macro went), an error's text, a development answer; no device voice (decision 0091) |
| `lib:PrintBlock(header, rows)` | the header with the mark, then rows aligned under its text | several lines that belong together, such as help |

- The mark is the world map's gear. The line color is the family's own, a teal (5BD9DE) chosen in game because it matches none of the game's chat colors; measured against the client's `ChatTypeInfo` on 2026-11-25, its nearest neighbours are party chat and the Battle.net whisper.
- Only the device's name has its own color: a class color from `RAID_CLASS_COLORS`, with a quarter of the line color mixed in so the names sit together. A module names its class once, at `NewModule`.
- Devices: Recipe Vacuum Druid, Tackletron Shaman, the sparkle tool Paladin, the buff tool Warlock. Mage is not used: it is too close to the line color.
- A failure is a voiced line followed by the error's text on a plain line, so the text stays exact.
- A plain notice is grey and dry: it reads like the game's own system and settings text (`ERR_NOT_IN_COMBAT`, "Bindings saved."), short, in game terms, with no device voice; use a Blizzard global string when one says it (decision 0091).

Known limits: text copied out of chat may lose the gear (not tested), and "Boltgrip's" carries the family either way; lines printed this way get no Blizzard timestamp. They are not a chat type of their own, so the game's chat settings have no entry for them: a line goes to every chat window that shows System messages, and to the default window when none does (MINOR 117), so moving or unticking System on a tab moves them with it; not yet seen in game.

Help lists commands in Blizzard's own shape (`CHAT_HELP_TEXT_LINE*`): "/command <arguments> - What it does", one short line each, help itself not listed. Rows sit under the header's text, after a blank the gear's size (Blizzard's `Interface\\Common\\spacer`), as a tooltip's lines sit under its heading. Commands are in the device's color; the description stays in the line color. Help must be clear above all: each description says exactly what happens, in plain words, and says what each argument does; no shorthand a new player would have to guess at. An entry's `usage` field holds its arguments ("on|off", "[all|clear]").

Settings labels and tooltips are not in this voice. They follow Blizzard's wording and capitalization ("Auto Loot", "Enable Sound").

## Side panels

A panel drawn to sit beside or match a Blizzard frame (Recipe Vacuum's panel beside the professions window is the first):

- Measure Blizzard's live frame, then draw ours; a script diff of matching anchors, sizes and gaps passes before anyone looks in game (decision 0071).
- On a second correction of the same kind, stop, name the cause, and extend the diff to catch it.

## Working in a session

Every module session follows these (decision 0071).

- Read our saved data and the game's data before stating a game fact or asking for one.
- When told a point was missed, restate it in one line and wait for a yes before acting.
- When asked why or what something means, give the effect seen in game and one example.
- Test steps: one module at a time, one named action per step, buttons and menu actions only, never a typed command. Never "press every …"; leave Reload UI and anything that changes settings out unless it is the test.
- Write the rule the first time a correction costs a round, not the second.
- Review every committed batch, and every release or Deck copy, with the kit's `module-review` skill (`.claude/skills/module-review/SKILL.md`): `tools/review-collect.sh` collects the facts, the review judges them on correctness, taint, speed, the preferred way and the reason, against this file, [clean-paths.md](clean-paths.md) and [quality-bar.md](quality-bar.md).
- Build in a module with the kit's `module-build` skill (`.claude/skills/module-build/SKILL.md`): Blizzard's form first, departures approved and recorded, the real code path, the smallest proper fix.
- Debug or profile a module in game, measure a change's cost, or explain a slow or blocked action with the kit's `module-profile` skill (`.claude/skills/module-profile/SKILL.md`): one question per run, a working build on the Deck, `tools/deck-session.sh` to read the log back, judged by "Performance" above.
- Audit every client update, and every move of Gethe's `forever` branch, with the kit's `client-audit` skill (`.claude/skills/client-audit/SKILL.md`): `tools/client-audit.sh` reports what Blizzard changed and where the kit and every module meet it; the audit judges each item and files follow-ups per module (decision 0085).

## Working build helpers

The kit holds the working-build helpers, so every module gets the same ones and no release runs them. A call below is on the module's toolkit (`ns.toolkit`, set by `Work.lua`); `core:` names the core's own call. The files are identical in every build. A helper marked safe in a release (`lib:Trace`, `lib:Coalesce`, `lib:EventFrame`, `lib:SayOnce`) is called from anywhere; the rest a module calls only from its own `--@debug@` block:

- `EnableWorkingBuild`, which `StartLog` calls and a module never does: turns on the game's Lua error display and the taint log as temporary values (put back if another addon reverts them) and prints any action the client blocked (`ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`). Each blocked action, "interface action failed" message and Lua error is written once, to the log of the module its stack names, with the stack (and for a block, the tainted gamepad fields); a stack through kit code only is tagged `[kit, via <Folder>'s copy]`, one with no addon file `[game blames <addon>]` (`core:OnBlocked`, `core:OnInterfaceBlocked`, `core:OnLuaError`; [decision 0065](decisions/0065-errors-and-blocks-are-logged-once-blamed-from-the-stack.md)). A module's own watch writes the zone, input and screenshot lines to that module's log only; a line of the core's own, such as a setting it changed or a d-pad move, goes to every full build's log.
- `lib:Time(module, name, started)` and `lib:TimeMs(module, name, ms)`: record a timing; `lib:TimingLines(module)` returns them for the module's own log.
- `lib:Coalesce(module, fn[, delay[, name]])` returns a function: any number of calls run `fn` once, with no arguments, on the next frame, or after `delay` seconds. Every refresh that a burst of events can ask for goes through it, never a hand-written flag and timer; it is safe in a release, and while the module logs each run is timed under `name` ("coalesced" without one) ([decision 0089](decisions/0089-a-burst-of-calls-shares-one-run-through-the-kit.md)). Enforced by: review.
- The working-build log, one per module, kept in the module's own saved table (`devLog`, `devLogRun`, `devLogKind`, `watch`), since the library has no saved variables:
  - `lib:StartLog(module, saved, handlers)` once saved data is loaded; `handlers` are `{ [event] = function(...) }` that run while the watch is on.
  - `core:Log(module, line)` appends a timestamped line; `core:ShowLog(module, all)` opens it in the copy window. They are the core's, so a module reaches them only through `Trace` and `LoggedCommand`.
  - A working build logs from the start, always; nothing turns it off. It keeps at most 20,000 lines per module, about 1.1 MB and 17 ms per load; past that it trims back to 19,000 at once. The log window clears its log marker whenever other text is shown, so only the log views are treated as logs. Each log gets the session's timings at logout as one dated block, and its lines are timestamped so a long watch reads as a timeline. `lib:IsLogging(module)` lets a caller skip building a line nobody will keep. `lib:Trace(module, "event", key, value, ...)` writes a line only while logging (the line is built only then), so shipped code can trace events (sharing, timers) at no cost in a release, where no log is started.
  - `lib:LoggedCommand(module, action, run, details)` wraps a command with a header and shows its lines.
  - `lib:EventFrame(module, handlers, options)` creates a frame that listens for events: it registers every event `handlers` names, sets the frame's one `OnEvent`, counts each event for the log (`event name=<EVENT> count=<n>` once a second while logging) and runs `handlers[event](...)` with the event's arguments. The kit owns the frames, so every module follows one standard. `options.unit = { EVENT = "player" }` registers a unit event; `options.later = { EVENT = true }` leaves an event unregistered until the module calls `frame:RegisterEvent` (an event only wanted while something waits). The count lives in the kit's own dispatcher, not in a hook: a hook set by `WatchEvents` is dropped by a later `SetScript("OnEvent")`, which logged no EVENT lines in Tackletron. So a module never calls `SetScript("OnEvent")` or `WatchEvents`, and needs no debug block for events. Enforced by: conformance (no `SetScript("OnEvent"` or `WatchEvents(` in a module's files).
  - Slow frames (MINOR 109): in a working build `lib:FrameWork(module, name, ms)` sums a module's own work a frame: the dispatcher reports each event handler, `lib:Coalesce` each run (`coalesced:<name>`), and a module reports work it puts off itself (`RunNextFrame`, a timer) by the same call. A frame of 5 ms or more is one line, `slow frame at=<time> work_ms=<total> tier=<watch|slow|hitch|freeze> ran=<name:ms,...>` (the six largest), written on the frame after, asked for only when the bar is crossed. At most 40 a session, the last marked `capped`; the first 10 seconds are marked `login` and not counted, as the quality bar reports login apart. Work never reported is not in the sum, so it reads beside the `cpu` line's `over_5ms`, the game's count for the whole addon. A handler that errors is not timed. Not in a tester build. Enforced by: `tests/loadorder_spec.lua`.
  - Peak watch: a working build (never a tester build) reads the addon's `PeakTime` once a second from one ticker per module, started with the log; the client has no event for a new peak. When it has risen and is at least 10 ms, one line is written, at most 40 a session: `peak rose to_ms=76.1 tier=hitch timed_ms=5.0 timed_part=BIG login=false capped=-`. `timed_ms` is the largest frame total the kit timed since the last look and `timed_part` its largest part, so a large `to_ms` beside a small `timed_ms` is code the kit does not time (hooks, frame scripts, template setup, tooltip callbacks), with the second it happened. The profiler's peak carries over a reload, so a rise is reported only above the peak at the start. The `cpu` line also carries `over_50ms` and `over_100ms` where the client has them. Enforced by: `tests/loadorder_spec.lua`.
  - The `zone` line carries `instance_type` and `instance_id` (`select(8, GetInstanceInfo())`) inside an instance, and nothing more outside one (MINOR 109): a dungeon has no map on this client (Recipe Vacuum, Mac log 2026-11-28, Shadowfang Keep: 153 loot windows with no map).
  - `/boltgrip log [all|clear]` acts on every module that started a log; there is no per-module form, only kit commands. The log window shows one section per module, not merged by time. Both are listed in `/boltgrip` help only once a log has started, so release builds never show them.
  - The split: each module says which events it watches and what its lines mean; the core owns the window, the log's storage and its views, and the listeners for blocked actions and Lua errors; the module's work file owns its timings, its one watch frame, and the context written into the module's log: a session header at each load, zone changes while watching, blocked actions with the call stack, and Lua errors (hooked on Blizzard's error window, since `AddLuaErrorHandler` takes secure code only). Each session's timings are logged at logout, with the game's own measurement of the addon (`C_AddOnProfiler`, read as Blizzard's addon list reads it: share of frame time, peak, the frame-count buckets of "Performance"). The same `cpu` line is written under each session header and again with the login memory reading, 10 seconds in: the game's profiler runs on through `/reload`, so the header's line still holds the session before with its logout, and the difference to the next line is the login's work. The zone line gives IDs first (uiMapID and explored area IDs), names after, so anything that reads it back uses the IDs.
  - Offline tests: since MINOR 22, `StartLog` calls `GetBuildInfo`, `date`, `UnitName`, `UnitLevel`, `C_AddOns.GetAddOnMetadata`, `C_Map`, `C_MapExplorationInfo`, `GetSubZoneText`, `EventUtil` and `hooksecurefunc`, so a test that loads the library and starts a log stubs those (tests/loadorder_spec.lua shows the set).

## Sharing

A module that shares with other players uses the kit's share, not its own transport: [sharing.md](sharing.md) holds the design, the API and what a module supplies. Both directions of every share step are logged, under events starting `share ` that a tester build keeps (sharing.md, "Logging"). The module's own part is the row shape, the validation against game data, the merge and the two layers (found and shared), which stay apart. Enforced by: review.

## Options

Every module's options page is built by the library from data: `lib:BuildOptions(module, db, sections)`, then `lib:RegisterCommands` and `lib:FinishModule`. A module never builds rows itself. The library ships no XML: a named template in an embedded library is defined again by every addon that embeds it, and the client warns on the second (seen in game, 2026-11-25). Every row is one of Blizzard's own controls (checkbox, slider, button, key binding); the kit adds no row of its own ("Gamepad UI", Part 3). The row kinds and fields are listed below.

- One order on every page, the same language, positions and order in every addon, sources first:
  1. Sources: the source choice, headed "<what> Sources" ("Recipe Sources", "Fishing Sources"), with sharing under them if the module shares.
  2. The module's own features ("Personal Finds", "Lures").
  3. Sections Blizzard names, titled with its Settings page titles (`COMBAT_LABEL`, `SETTINGS_KEYBINDINGS_LABEL`, `AUDIO_LABEL`), in the order of Blizzard's own pages (`CUSTOM_GAMEPLAY_SETTINGS_ORDER`); a page not in that table comes after, in the order listed.
  4. The kit's Commands and Links (added by `lib:FinishModule`).
  Each section declares `place = "sources" | "features" | "blizzard"`; `lib:BuildOptions` puts them in this order, Blizzard's sections among themselves in the order of its own pages, and stops with an error on a section without a place, or on a sources section that does not start with its one source choice. Enforced by: runtime.
- The source choices are the kit's, words included, so they match how each module really finds things: `lib:SourceChoices(spec)` gives the values of a `choice` row: Solo Self Found (only when the module gives `spec.solo`), Self Found, Friends and Public (`lib.SOURCE_LEVEL` 0, 1, 2, 3), each as `{ value, label, description }`, with the "Short range." / "Medium range." / "Long range." openings and each description's sentence: "Tracks only <what> you see for yourself." (or the verb the finds really come from: "Tracks only the chests you open yourself."), "Also tracks what your party, guild and friends find.", "Also tracks <public>.". The module passes only `what` (game terms), `friends = true` if it shares, `public` if it has a Public level, and `openings = false` to leave out the range openings (Tackletron). Enforced by: runtime (BuildOptions refuses source choices not made here).
- The controls, the wording of labels, headings, tooltips and notes, dependent settings, order, defaults and how a page is validated are in [options.md](options.md). It follows Blizzard's own Settings pages. Enforced by: conformance for the rules options.md lists under "Checks", review for the rest.
- A choice is a `choice` row: Blizzard's slider with a name at each stop, never a dropdown ("Gamepad UI"). Its tooltip is the row's tooltip, then each stop's name over its description. Enforced by: conformance (row kinds).
- A note is the tooltip's second sentence: a cost, a limit or need, or another place to set the same thing. The kit adds it as the tooltip's last line. A command's note goes into its Run button's tooltip, after its description. A key binding row shows no tooltip, so it takes no note. Enforced by: conformance.
- A command's description is short (60 characters) with its arguments in `usage`. Enforced by: conformance.
- Row kinds, in `lib:BuildOptions(module, db, sections)`, where `sections = { { heading = text, rows = { row, ... } }, ... }`. Every row may have a `note`, and a section a `tooltip` (shown on its heading). Saved values live in `db[key]`; the setting is named `<addon>_<key>`; it returns the settings by key.
  - `{ kind = "checkbox", key, label, tooltip, default, onChange, under = key of a checkbox it is indented under }`
  - `{ kind = "choice", key, label, tooltip, default = a value, values = { { value, label, description }, ... }, onChange, under }`: the slider's value is the option's position; the module's saved value stays its own `value`, and a saved value no option has reads as the default. `onChange` gets the option's `value`.
  - `{ kind = "keybinding", binding = the Bindings.xml name }`
- `lib:SourceRows(module, options, spec)`: the two rows a module that keeps finds puts first in its sources section, the level (`sourceLevel`, default Friends where offered) and Share My Finds (`shareFinds`, default on), under the same keys, defaults and label everywhere. Share My Finds is one switch for the account (MINOR 110, decision 0103): its row is kept in the account's table (`account = true`), `lib:SharesFinds(module)` answers it, and a character's own older answer is taken once, off turning the account's off. `spec` is `SourceChoices`' plus `label` ("Track Recipes From": "Track <things> From"), `shareTooltip`, `shareNote` and `onChange`. A saved level the module does not offer becomes the nearest below it that it does, so Public is not offered while no data ships and a saved Public loads as Friends. A share made with `options` takes its rules from the kit: own finds are sent while Share My Finds is on, whatever the level, and friends' finds are taken at Friends and above. A module that shows friends' finds asks `lib.TakesFriends(options)`, the same rule. A module whose finds have no levels takes `lib:ShareRow(module, spec)`, the Share My Finds row alone, and its share's `options` holds no `sourceLevel`, so friends' finds are always taken in: Tackletron, whose zone levels are one rule of the server (decision 0063), and Sparklescope 6000, whose point is to show chests, so every chest known is shown. Levels are for a module where finding things yourself is the play: Recipe Vacuum. With no level there is no sources section (it opens with the level): the Share My Finds row sits in a features section, with the rows for what is shared. No module writes these rows or rules itself.
- `lib:SourceChoices(spec)`: `spec.self` is the module's whole sentence for the Self Found option ("Tracks only recipes you see for yourself."); `spec.solo` is its whole sentence for Solo Self Found, this character alone ("Tracks only recipes this character sees."), nil leaves the option out; `spec.friends` is true when it shares with party, guild and friends, otherwise there is no Friends option (the kit words it); `spec.public` is the module's whole sentence for what Public adds ("Also tracks recipes people link in chat."), nil leaves out the Public option; `spec.openings = false` leaves out the range openings (Tackletron, which uses game terms with no range opening). Whole sentences, not a word slotted into the kit's, because word order, case and gender change around the slot in other languages.
- Commands: `lib:RegisterCommands` takes a table of entries, `{ action = "" | word, usage = arguments shown in help ("on|off"), description, run = function(arguments), troubleshooting = true for diagnostics, label = the row's name on the page, button = its verb }` (docs/options.md, "Toolkit page"). It drives both the chat help and the Commands rows. Troubleshooting entries show in chat help under their own heading, not on the settings page; a tester build leaves them out ("Tester build"). The kit adds the first entry, `{ action = "" }` that opens the module's options (a table that has its own keeps it) and `help`, and takes the slash word from `NewModule` (the addon's name in lower case unless it passes one), so a module writes neither. Each module answers to `/boltgrip <module>` and `/<module>`: full names, not aliases, since slash clashes resolve unpredictably (`ChatFrameUtil.lua` imports `SlashCmdList`).

## Working build

- A module logs only through `lib:Trace(module, "event", key, value, ...)`. The core's `Log` and `LogAll` take finished lines and are the kit's own; conformance fails a module calling them (decision 0074; a `Log` call with pairs wrote only its event name, Tackletron, 2026-11-27).

- Log lines are built by the kit, never by a module: all logs pipe through the kit, so there is one standard, and a line built in a module breaks DRY and KISS. A module calls `lib:Trace(module, "event name", "key", value, ...)`: the event is a literal of one to three lowercase words, the facts are ordered key, value pairs, and the kit writes the line (`lib.LogLine`): snake_case keys, `-` for nil, `true`/`false`, integers as integers, a float or any `ms` key to one decimal (two under 0.1), quotes around a value with a space, quote or `=`. It costs nothing while not logging. Conformance fails a Trace, Log or LogAll call whose event is anything else (a format string, a built line). Each key is a string literal followed by exactly one value, and a call that may return several values is wrapped in parentheses; conformance fails the rest. `LogAll` takes the same shape for shared context.
- Log lines are logfmt, the community's simple, clear debugging format ([Brandur, logfmt](https://brandur.org/logfmt), Better Stack's logfmt guide, Grafana's Loki logging best practices): a short lowercase event name, then `key=value` facts, written by the kit as above (`lib.LogLine`, `lib.LogValue`):
  - IDs are keys (`id=171`, `npc=5392`); times are `ms=`, `frames=` or `_s` keys;
  - no sentences, and no per-row lines: one summary line per build or pass;
  - a development tool logs only when its button is pressed; one exception: a layout record may be taken by itself once per session for each view a module names, in the working build only, since a record nobody had to ask for is what lets an edge be compared after the fact.

  ```
  profession open id=171 name=Alchemy list=waiting
  known id=171 found=38 no_trainer=15
  recipe seen id=2550 counted=false reason=source_known
  list shown id=171 rows=16 groups=2 ms=1.4 frames=1
  pool ready rows=59 ms=2.1
  trainer read npc=5392 used=2 saved=1 ms=23.5
  blocked event=ADDON_ACTION_FORBIDDEN addon=Tackletron call=SetPreferredGamepadInteractTarget owner=Tackletron
  ```

- Once-ever lines can be shown again for a test: `lib:SayOnce` lists each key it uses in the module's saved table, a module registers its own once-ever flags with `lib:RememberOnce(module, db, key)`, and the toolkit page's Working Build row "Once-Only Lines" (Reset) clears them for every module.

- A working-build line in chat (blocked actions, errors from a watch handler, troubleshooting answers) goes through `lib:Debug`: Blizzard's grey, `GRAY_FONT_COLOR`, with a `[Debug]` tag, so it reads apart from a player's line in chat and in a screenshot. Releases print none.

- Code between `--@debug@` and `--@end-debug@` exists in a checkout and in a tagged build, which is a tester build and keeps it ("Tester build"); the BigWigs packager would strip it (its README, on `debug` blocks: "never. Code will only run when using an unpackaged source."), so the release workflow renames the markers out of its reach. Development commands, captures and timing live there, and feature code reads no development-only global.
- The release copy the checks build is our own: `tests/module-check.sh` drops the marked blocks from Lua files with one `awk` line, so the specs run on the code with no debug block. A module releases from a tag through `.github/workflows/module-release.yml`; a tag with "beta" in it is a beta on GitHub and CurseForge (the packager's `release.sh`, v2.7.0; decision 0099).
- A file must still compile with the marked blocks removed; check it.
- Commands for players reporting a problem are listed in the chat help only; a tester build has none ("Tester build"). Development commands are removed once their question is answered.
- A development command prints one or two lines to chat and puts the detail in the log.
- A working build logs what a device run is read from: the short list of status lines the module names (`module.testerKeep`, `module.state`) and faults. A module reports a timing one way: `lib:TimeMs(module, name, ms)`, or `lib:Time(module, name, started)`, which reads the clock for it, summed per name into the `timing` lines at logout. The kit already times every event handler and coalesced run into those lines and into its `slow frame` sums (`lib:FrameWork`), which a module calls only for work it puts off itself. Two uses of the clock are not timing to report, so not a second mechanism: a budget that decides when work yields, and a number on a status line the owner reads. No function exists only to time another. No file wraps a function of another of the module's files to time or log it: event tables, hooks, coalescers and mixin copies keep the reference taken before the wrap, and replacing a callback Blizzard's secure code calls taints. Enforced by: review.
- A trace added to answer an in-game question is temporary, and goes once the question is answered. The module's `Troubleshooting.lua` names each such event once, on its own line, `-- question <event>: <the question it answers>`, so what can be deleted is a list. Conformance fails an entry no `Trace` writes, and a `Trace` of a listed event outside a debug block that `module.testerKeep` does not keep. Enforced by: conformance.
- A test copy to a device is labeled by its commit and copy second: the copied TOC's version becomes `<short>[+]@SS <full hash> <UTC time>`, for example `a81c4ef@08 a81c4ef... 2026-11-26T14:03:08Z`; `+` marks uncommitted work, which `deploy-deck` keeps as a snapshot commit under `refs/deck/` so the hash always resolves to the code that ran, and a second copy in the same second takes tenths. The module shows the first word where it shows its version, and the session log shows all of it. No build counter (a counter numbers copies, not code, and lives in one clone). Releases take the tag through `@project-version@`. Every module's `scripts/deploy-deck` is the skeleton's one line, calling the kit's shared `tests/deploy-deck.sh`. Enforced by: conformance.
- The test device is named outside every repository, so no machine name, home path or account folder is committed. `tests/deploy-deck.sh` and `tools/perf-deck` read three variables from the environment, or from the file `JBT_DECK_CONFIG` names (default `~/.config/jig-boltgrip-toolkit/deck.env`, a shell file of `NAME=value` lines), and stop with a message when one is missing. Enforced by: the scripts.

  | Variable | What it holds | Read by |
  |---|---|---|
  | `JBT_DECK_HOST` | The device's ssh host | both; a first argument overrides it |
  | `JBT_DECK_ADDONS` | The game's `Interface/AddOns` folder on the device | `deploy-deck.sh` |
  | `JBT_DECK_SAVED` | The account's `WTF/Account/<account>/SavedVariables` folder on the device | `perf-deck` |

- Every test step is a button or a menu action, never a typed command: the toolkit's own options page holds only the kit's: its "Working Build" section has the log viewer and the once-only reset as buttons; a module's own development commands are buttons in a "Working Build" section on that module's page, since only kit-level controls belong on the toolkit's page. Enforced by: the kit.
- A working build names itself in the top-left corner: `jbg<MINOR> / <short>.<token> / <short>.<token>`, for example `jbg57 / rv.a81c4ef@08 / sc.7bd31fa+@42`: the short name is `module.short`, else the capitals of the title, and the token is the first word of the TOC Version that `deploy-deck` writes (short commit, `+` if dirty, `@` and the seconds), so every screenshot shows which builds it caught. Releases never show it. Enforced by: the kit.
- A working build starts its log through one hook, `ns.StartWorkingLog`, defined in the module's debug-only `Troubleshooting.lua` and called by the skeleton's `Core.lua` after `ns.InitSettings`, the same in every module, since they share one grouping. Enforced by: review.

## Game settings

- A module changes a game setting only as a temporary value (`C_CVar.SetTempCVar`), never a saved one, so removing the addon leaves the player's settings as they were.
- A temporary value has one holder in the game, shared with every addon: another addon's `RemoveTempCVar` clears ours. So a module only ever asks for a setting on (never forces one off, which would fight any addon that wants it on), puts its value back when it sees it reverted while it still needs it, and removes it only once it no longer does. There is no shared holder in the kit.
- The first time a module changes something the player did not set (a game setting, the sound mix), one line in its voice says what changed; a saved flag keeps it from ever saying it again. Every module follows this; the line need not name an option that turns it off. `lib:SayOnce(module, db, key, line, ...)` is that rule: it says the line unless `db[key]` is set, sets it and returns whether it spoke. Tackletron's sound line is the example: "whirs softly. Splash amplifier enabled! Dampening world audio!"

## Tester build

A working build handed to other players, which every beta and release is, so their finds and faults come back without their settings or names. The copy's TOC carries `## X-Toolkit-Build: tester`; nothing in the repository does. The release workflow makes one from every tag: it stamps the TOC and keeps the debug blocks the packager would strip (`.github/workflows/module-release.yml`). So a debug block removes nothing from a shipped beta; `module.testerKeep` and `module.testerWatch` decide what it logs.

- It changes no setting, logs no d-pad, counts no events and shows no corner label or working rows.
- Its log keeps the session, device, performance, sharing and handler-error lines of the kit, and the module's own lines named in `module.testerKeep`. At most 4,000 lines. The saved table records which kind of build wrote the log (`devLogKind`), and a tester build empties a log it did not write, since a working build's lines name the character; a log with no kind counts as a working build's (MINOR 116).
- The player's characters are written as `me-1`, `me-2`; other players as `peer-1`, for that session only, in the kit's lines and the module's alike. An error line, a handler's error included, keeps only our own frames and has the player's own name taken out. Other names inside free error text cannot be known.
- A character's number is kept in its own saved table (`Character`), and the account's table keeps only how many were given: the account's file, the one a player sends, holds no character ID. A module that marks data by character uses that number, never a GUID.
- The session line says class, race and level (`CharacterFacts`), in place of who the character is; a `character` line gives the level and each profession's rank once the world has loaded, because the game has no ranks yet at load, and again only when they change.
- It has no switch. Nothing leaves the player's disk until they send the file, so the log is always on. A module shows no notice of it. Its `docs/using.md` ends with "Bugs, Suggestions?", two lines that promise nothing:
  - "Open an issue on GitHub and attach your log.", GitHub linking the module's issues.
  - The file's path on its own line.
  - Nothing else.
- It has no development commands: `RegisterCommands` leaves out every entry marked `troubleshooting`, so none runs and none is listed in help. The kit's own `/boltgrip log` stays. What a report needs of a module's state is in the log, not behind a command (next line).
- State: a module names what a report needs of it once, `module.state` (a function returning key and value pairs) and `module.stateCVars` (game settings by name), and the kit writes them as one `state` line when the world loads and after a fault, only when the line differs from the last. In every build. No module writes its own settings line or ships a status command for it.
- Facts a tester log takes only when the module asks, in `module.testerFacts`: `place` (the map, areas and zone on the session line and on each zone change) and `position` (the spot on the module's own lines). A module says where the player stands only through `lib:Place(module)`, which returns `map`, `pos` and `instance` pairs and leaves out what the module did not take; a working build has all of it. Input device changes are always kept. D-pad moves and event counts are never in a tester log.
- A module adds a line to `testerKeep` only for a question someone will answer with it.
- Of the watch handlers a module passes to `StartLog`, a tester build runs only the events named in `module.testerWatch`; with no list it runs none. The module passes every handler and keeps no build check of its own.
- A module writes another player's name only under the key `name` or `target`; the kit labels those in every line (`Trace`). Free text from the game (an error message, a macro) is not listed in `testerKeep`.
- Enforced by: the kit's specs.

## Versions

The kit is two files, and the split between them is what makes it safe to change. `JigBoltgripToolkit.lua` is the core: only what can exist once per game session, which is the registry of modules and the toolkit's options page, `/boltgrip`, the copy window, the working-build log's storage and views, the fault listeners and their hooks, the corner label, the plain chat lines and the gamepad check. It follows LibStub's versioning, as Ace3 does: the major is in the name (`JigBoltgripToolkit-2.0`) and promises compatible calls; `MINOR` rises with every change, and LibStub keeps the highest copy any addon embeds. `Work.lua` is everything a module calls: saved data, voice, option rows, commands, events, timing, the log's lines and sharing. Each addon loads it into its own namespace (`local _, ns = ...`), where it sets `ns.toolkit`, so a module runs on the work file it shipped with and another addon's copy never replaces it. Enforced by: the load-order, split and wire specs.

- Why two files: a page, a command, a window and a fault hook can only exist once a session, so they stay shared; everything else was shared only by accident, and one shared copy meant an older module ran on a newer kit, where any change to a call could break it. With the work in each module, the promise covers the small shared part only.
- The promise: a call of the core is never removed and never changes what it takes or returns; new behavior is a new call. `tests/public-api.txt` lists every call the core declares. The load-order spec fails when a listed call is gone, when a declared call is not listed, and when `Work.lua` calls `core:Name` or `core.Name` that is not listed, so the work file can only ever call the frozen part and a removal or a rename is a decision, never a slip. The work file has no list: it changes with the module that carries it.
- The core reads fields of the module's record (`addon`, `title`, `short`, `workingSection`, `tester`, `once`, `state`, `stateCVars`) and writes two (`category`, `layout`); they are listed at the top of the file and are part of the promise. Saved-table fields the two generations share (`devLog`, `devLogRun`, `watch`, `onceKeys`, `exchange`, `characters`) are never renamed or reshaped.
- `tests/released.txt` lists each kit commit a module release has put in players' hands. The load-order spec loads that real copy beside the current core and work file, in both orders: nothing errors and each addon's own command runs. A copy of an older generation keeps its own toolkit page and `/boltgrip` beside the current core; a copy of the current generation shares the one core (the higher MINOR) with one page and one `/boltgrip`, and each module builds its options on its own work file. A commit with one file is a whole kit; one with two is a core and a work file, loaded as a module loads them. The wire spec has a released share and the current one exchange a reply in each direction, since players on both read each other's messages (same prefix and protocol). A relabelled copy of the current file cannot show either.
- Known gap, mixed generations. The whole kit before the split is `JigBoltgripToolkit-1.0` (MINOR 110, in the first betas of Recipe Vacuum). Trigger: an addon on that kit installed beside an addon on the 2.0 core, which today is only a tester who has Recipe Vacuum v0.1.0-beta.2 and a newer module. Effect: two options entries both titled "Jig Boltgrip's Toolkit", one for each generation; `/boltgrip` and `/boltgrip log` belong to whichever generation loaded last and reach only its addons, while each addon's own slash command works; in a working build a Lua error or blocked action is written twice, once by each generation. The copy window is a global frame named `JigBoltgripToolkitCopyWindow` in 2.0, so it cannot collide with 1.0's. What ends it: updating the older addon. No shim stands in for 1.0 and the 2.0 core does not adopt its page.
- The rule that follows: no second module's first release goes out on the 1.0 kit, and Recipe Vacuum's next beta goes out before any other module's first release.
- A call that must change is a new call beside the old one, as Ace3's libraries grow. A new major is the last resort, since the shared page, command and window would then exist twice.
- A field the work file sets on a module's record for the core to read is a new field, never a changed one, for the same reason.

## Repository

- `README.md`, `AGENTS.md` (the kit's opening, then rules, file layout, a table of the docs), a one-line `CLAUDE.md`, `LICENSE` (GPL-3.0), `.pkgmeta`, `.luacheckrc`, `.busted`, `.gitignore`, `.editorconfig`, `scripts/check`, `scripts/deploy-deck`, `.githooks/pre-push` and `.github/workflows/ci.yml` at the root; every other document in lowercase `docs/`. Enforced by: conformance.
- A release needs `CHANGELOG.md` (the players' changelog), `manual-changelog` in `.pkgmeta`, `.github/workflows/release.yml` calling the kit's `module-release.yml`, and `X-Curse-Project-ID` in the TOC. The skeleton carries the first three; the ID comes with the module's CurseForge project. Enforced by: the release workflow's first step, which fails the tag when one is missing.
- `CHANGELOG.md` is for players:
  - A line only for what a player sees or feels.
  - Verb first, one idea, no period, no semicolons.
  - The fewest words that still name the exact thing.
  - The game's words and the addon's own terms stay (System Messages, the right stick, sources).
  - Join lines that share one verb and one place; nothing else.
  - A fix names what the player saw, not its cause.
  - Head a release `## vX.Y.Z (YYYY-MM-DD)`, then `### Added`, `### Changed`, `### Fixed`; leave out an empty group.
- `README.md` has one shape, in this order:
  1. The title.
  2. The brief description: one sentence, word for word the TOC's `Notes` and the project page's summary.
  3. "Part of Jig Boltgrip's Toolkit", linking the kit as the main repository.
  4. `## Install`.
  5. The kit's License section (`tests/readme-license.md`), word for word.
  - Start from `tests/readme-template.md`; change only the placeholders (`<Module>`, `<Folder>`, `<module-slug>`, `<Brief description>`).
  - How to use the addon goes in `docs/using.md`.
  - Enforced by: conformance (Install, License, the toolkit link); the one sentence, by review.
- Every hand-written Lua file the addon ships opens with one line, `-- GPL-3.0 with additional terms under section 7: README.md, "License".`, and the kit's two files with the same line naming the toolkit's README: section 7 of the license wants its added terms in each source file or a notice there saying where they are. A generated data table carries its generator's line instead. Enforced by: conformance.
- TOC fields:
  - `IconTexture`: one of Blizzard's icons (`Interface\Icons\...`) or the module's own, `Interface\AddOns\<Module>\Art\Icon` (no extension).
  - The module's own icon ships (`.pkgmeta` keeps its folder) as `.tga`, `.blp` or `.png`, built from its logo: [logos.md](logos.md), "In-game icon".
  - It reads at 20 and 16 px (`AddonList.lua`, `AddonCompartment.lua`), judged in game.
  - `X-License: GPL-3.0`.
  - `Category` is the family's own name, a named exception to the wiki's standard names, so the AddOns list groups the modules.
  - Enforced by: conformance.
- Logo: built by `tools/logo/logo.py`. Keep `logo.png`, `logo-1200.png` and `logo-ink.png` in `docs/`; ship `Icon.tga` as `Art/Icon.tga`. Steps and rules: [logos.md](logos.md).
- Page images, where a module has them:
  - At most six, in `docs/media/`, named in page order (`1-...png`).
  - 1 and 2: the main view with a mouse, then on a gamepad, same framing.
  - 3: the choice a new player makes first, where there is one.
  - Then up to three, one per thing the module does, showing the result.
  - Never an options page.
  - Cropped to the module's own windows: no character's name, no other player, no other addon.
  - A chat image holds the module's own lines only.
  - `docs/using.md` opens with images 1 and 2; the project page's gallery is the same set, uploaded by hand.
  - Enforced by: review.
- The execute bit is for scripts. A clone symlinked into the game's `AddOns` folder has its modes changed from outside, so it sets `core.fileMode false`, and only such a clone does; the checks' shared `tests/check-steps.sh` fails a tracked file with the bit and no `#!` line.
- Docs, the same set in every module:
  - `using.md`: what a player does with it, in the project page's own words.
  - `design.md`: this addon's rules and choices, each with its test or measurement in the same bullet.
  - `data.md`: saved data and the wire only.
  - `voice.md`: the chat voice.
  - `dev.md`: setup, checks, tools, release.
- What the game does goes in the kit's `game.md`; what an addon decided goes in its `design.md`. A module has no `client-notes.md`. Enforced by: conformance.
- Word limits: design 2,500, data 2,500, dev 1,000, voice 700. Cut a doc over its limit; never reword it to fit. Enforced by: conformance.
- Before a cut, list every "not seen in game", known gap and taint finding; keep each or record its cut. Never cut a taint finding. Enforced by: review.
- `using.md`:
  - After images 1 and 2, Jig's quote, word for word the same in every addon: `The name's Jig Boltgrip! I make gadgets to make my life easier. Why, you ask? It's simple. I may be smart, but I'm a warrior at heart. Every second saved is another for smashing!`
  - Change only what the owner was shown; never add a section.
  - Enforced by: review.
- Files:
  - Every tracked file has a reader: the game (a TOC line), the packager, a check, a named tool or a doc that links it. Remove a file with none.
  - Every tool under `tools/` has a line in `dev.md`. Enforced by: conformance.
  - `.pkgmeta` ignores only paths that exist.
  - Enforced by: review, except where named.
- Working notes are never committed. Keep them out through `.git/info/exclude`, and list the tracked files before a first push. Decisions go in the kit's `docs/decisions`.
- `.pkgmeta` excludes everything that is not the addon: `AGENTS.md`, `CLAUDE.md`, `docs`, `scripts`, `tests`, `tools`, `Libs/JigBoltgripToolkit/tests`.
- The toolkit's two files are embedded unchanged in every module. Any change to the core raises its `MINOR`, and every module takes the identical files; [adopting.md](adopting.md) is the move to the two-file form.

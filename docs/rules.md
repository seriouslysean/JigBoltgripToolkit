# Rules

How every Jig Boltgrip's Toolkit addon is written. Ethos, Lua, WoW addon standards, then the checklist before a release.

- Review checks every rule.
- A rule's other check is named in parentheses. A rule that names none has only review.
- A module's `AGENTS.md` adds only what is its own and links here.
- See [Recipe Vacuum](https://github.com/seriouslysean/RecipeVacuum) and Tackletron for worked examples.

# Part 1. Ethos

These addons are physical devices that Jig, a gnome engineer and warrior, builds to make life better for himself and his friends. They exist in the game's world, so each one looks, works and speaks like something from vanilla.

These outrank everything below. The first five outrank the rest.

1. Help the player use what they earn by playing, and never hand it to them.
   - Pick, suggest or equip only an item the character can use now, its level and skill included.
   - Showing an item the character cannot use yet as information, as a recipe or drop list does, is fine.
2. Assume the game knows, and try every way to ask it before shipping a list.
3. Fit WoW (conformance).
   - Use Blizzard's templates, atlases, fonts, colors, global strings, enums and APIs.
   - Build on Forever's own frames.
   - Build for Forever only. Write no code, test or review finding for a case only another WoW client has.
     - Blizzard's source for this client still holds shared code for the others. A function or event in it does not prove the case happens in Forever.
     - Ask first when the source does not settle it.
     - A matchmade dungeon group is one such case.
   - Match the game over standing out.
4. Stay consistent (the kit, conformance).
   - The kit holds the shared way. Every module follows it.
5. Be clear (conformance).
   - Every label, line and doc says one thing plainly.
6. Do one job the game leaves undone, well (quality bar).
   - Leave anything else out, or make it its own module.
7. Keep it simple.
   - Build the smallest version that does the job.
   - Keep one place for each thing.
   - Put data in tables, not branches, once a table has more than one reader or more than a few entries.
   - Duplicate only for a measured hot path, and ask first.
   - Share only code with the same semantics.
   - Move a helper to the kit when two or more modules need it.
   - Add no parameter nobody passes.
   - Keep a one-caller helper only when its name carries an idea. A module's interface functions stay.
8. Work from data.
   - Drive behavior from tables and the game's data.
   - Treat a reading of the source or a simulation as a prediction. Ask the game first where it can be asked.
   - When a "likely" decides what ships, test it before building on it.
   - Ask the game first and shipped data second. Log both in a working build, so shipped data never hides what the game gives.
   - Log what the game gives, in a working build, before shipping data to fill a gap.
   - Ship only what the game leaves out. Cut an entry once the log shows the game gives it.
9. Write as one author (conformance, luacheck).
   - Write each job one way.
   - Give parts the same shape only where their jobs are alike. Add no field or twin method for symmetry.
   - Write docs, decision records and comments in the imperative, in one voice, with no person words.
   - Name the player, the module or the game where a person word would go. The README's story is the one exception, told by Jig (decision 0112).
   - Never say or quote who decided (decision 0081).
10. Follow the game's patterns (conformance).
   - Blizzard's own code is the default, and following it needs no citation. Game data and in-game tests are the other evidence.
   - Mark a value or pattern copied from Blizzard's source once, with its file and no line number. Lines move with each client.
   - Cite `file:line` only in `docs/game.md`, which names the commit its lines were read at.
   - Never name another addon as a source, model or comparison (decision 0086).
   - Name embedded libraries with their licenses, development tools, game-data sites and run-time compatibility checks freely.
   - Cite an outside data source where its numbers are used. Use the data tool, the generated file's header or the docs, never a code comment.
   - Build nothing custom without a real need. Use Blizzard's form (Part 3) wherever it works on this client.
   - Get a measured reason and approval before building on a departure. Another addon doing it is not a reason.
   - Record each departure under "Departs from Blizzard" in the module's `docs/design.md`. Give Blizzard's way, the module's, the measurement with build and device, the approval date, and what would let the module return.
11. Stay quiet (conformance, quality bar).
   - Speak only when the module did something the player wants to know, or needs a setting changed.
   - Speak only to the device's own player. Never send visible chat to other people for them. The kit's sharing uses addon messages, which no chat window shows.
   - Use plain game words and the machine voice (Part 3, "Voice").
12. Serve both inputs (quality bar).
    - Treat mouse and keyboard and gamepad as first-class.
    - Never break the controller.
    - Only an extra beside the main feature may be mouse and keyboard only. It never gets in the controller's way.
    - Add no minimap button. The game's addon menu holds each module's one entry.
    - Release only after both are checked in game.
13. Put Self Found and friends first.
    - Know what the character could know. Their own finds come first, then what friends, guild or group told them, kept apart.
    - Make public data (included tables, outside databases) opt-in.
    - Default the source choice to Friends where the module shares, else Self Found.
    - Ship data on by default only where the game tells the player something an addon cannot read, and a decision names it (decision 0021).
    - Three exceptions ship on for everyone. Sparklescope 6000's chest list (its `docs/design.md`, "How each kind is recognized"). Tackletron's fishing level for the zone the player stands in. Buzzbuckle's quest drop list.
14. Test only known bugs (Part 2, "Tests").
15. Keep the why in docs (conformance for history words).
    - Reasons, decisions and history live in docs.
    - A comment gives the reason only (Part 2, "Comments").
16. Guard only what is real.
    - Build no guard for a failure nobody has seen. Record it as a known risk with what would make it real.
    - Count a case other developers' shipped code shows as seen.
    - Never defer correctness, taint or conformance.
    - Delete a guard only when a caller you can point at makes the bad value impossible.
    - Keep a guard on a game function that may be absent, a value the client may hide, or a second copy of the kit.
    - Keep a fallback whose value is data (`or 0` for a saved key).

## Look before designing

- List what Blizzard's equivalent does for the player, from its source, before building a surface. Hold the module's to that list.
- Look first at [Blizzard's UI source](https://github.com/Gethe/wow-ui-source/tree/forever) (`forever`), [Forever's strings](https://github.com/Ketho/BlizzardInterfaceResources/tree/forever) (`Resources/GlobalStrings/enUS.lua`) and the game.
- Then see how installed addons handle it, to learn what to test.
- Re-derive what is kept from Blizzard's source or an in-game test. Copy nothing (decision 0086).
- Clone and read the projects a survey covers. List what was read. Report a thin survey as thin.
- Never count another project's volume of rules, tests or guards as evidence.
- Learn whether an approach works by building it on the real code path and deploying it. Never use a stand-in behind a debug switch.
- Name a copied value at the top of the file.
- Never imitate the game's message formats ("says:", "whispers:", bracketed names).
- Never use color as the only signal (quality bar).
  - Show a second signal, at least while the `colorblindMode` CVar is on (`AuraUtil.SetAuraSymbol`, `GetMoneyString`).
  - Where Blizzard's own control shows a state by color alone, follow it and add nothing. An action button only shades its icon when its action cannot be used (`ActionButton.lua`, `UpdateUsable`).

## Writing

Applies to every file a person reads. Docs, rules, changelogs, pages, commit messages.

1. Cut what no reader needs.
2. Write only what was asked. Propose an addition, never add it.
3. Write short, whole sentences in everyday words. One idea each.
4. Use the imperative for an instruction.
5. Use lists first. Use a table only when it makes a difference.
6. Keep exact names. API, path, game term, a number with its build and device.
7. State a fact once. Link to it elsewhere.
8. Put history and rejected tries only in decision records.
9. Make each rule obey itself.

Format.

- Write short imperative bullets, two levels at most.
- Use basic markdown. Headings, bullets, numbered lists, inline code, plain links.
- Never glue clauses with a colon or semicolon.
- Use the same plain form in every file.

Never cut these.

- A measurement.
- Taint evidence.
- A known gap with who reaches it.
- A privacy disclosure.
- Legal text.

Record an unknown only when all three hold.

- Being wrong would matter to a player.
- No one has seen it in game.
- A named action settles it.

Remove it once settled. Leave looks to a screenshot.

# Part 2. Lua

- Write Lua 5.1, as the client runs.
- Follow Blizzard's style (tabs, `PascalCase` functions, `UPPER_CASE` constants).
- Follow the [LuaRocks style guide](https://github.com/luarocks/lua-style-guide) where Blizzard's is silent.

## Comments

Conformance checks history words.

- Say only what the code cannot. Why this and not the obvious thing, a measured number with its build and device, or a trap.
- Never say what the code does.
- Never write history. No quotes, dates, review findings or who decided.
- Point to `docs/` at most once a function, where a reader needs the measurement behind a choice.
- Exempt debug-only blocks, third-party libraries and tests.

## Tests

These follow community practice for WoW addons and Lua. Blizzard publishes no standard.

1. Test only to prevent a specific, known bug.
2. Title a test with what it asserts.
3. Run under Lua 5.1 (the check script).
4. Use [busted](https://lunarmodules.github.io/busted/), found through a `.busted` file in the root.
5. Stand in for only the game calls the code makes (the kit's stand-ins, conformance).
   - A frame or region made without a template, of a type the client's docs give a widget system, answers only the documented widget methods (`tests/clientapi.lua`). Any other name is nil, as in the client.
   - Any documented widget method passes on any such type. Neither the docs nor Blizzard's Lua say which systems a type inherits.
   - A frame made from a template answers any name. A template adds methods the docs do not list.
6. Run the addon's real files. Never re-implement them in a test.
7. Assert what a player or a saved file would see. Never assert which internal calls were made.
8. Test the release build and the working build (the check script).
9. Never let a test skip itself. A missing input fails the run (the check script).
10. Prove each new test can fail. Break the code, watch it fail, restore it.
11. Treat offline tests as evidence, not proof. Confirm in the client before calling work done.
12. Never test offline what only the client decides. Taint, combat lockdown, gamepad navigation, frame timing, load order, cost on the device.
    - Check those in game. Record the result with build and device.
    - Put what the game or the Deck does in the kit's `game.md`, never only in a module's memory or transcript. Put a module's choice in its `docs/design.md`.
13. Open a fixture with where it came from. A real saved file, a recorded payload, or made up to a named shape.
14. Set no target for coverage or test count. Build no stand-in for the whole client.
15. Remove a spec that guards no named bug.

## Code

- Open each file with `local addonName, ns = ...`.
- Keep globals to saved variables, slash commands and frames the game finds by name. List them all in `.luacheckrc`.
- Name every path at the top of the file.
- Name every copied, measured or repeated number at the top of the file. A one-off layout offset may stay inline.
- Write each name once (conformance, except numeric IDs, handles and concept names).
  - Look the libraries up once in `Core.lua` and keep them on the namespace (`ns.toolkit`, `ns.L`).
  - Take the addon's name from the TOC (`local addonName = ...`), never a string.
  - Read saved variables in the one file that keeps them (`ns.db`).
  - Name a contract string (a message prefix, an export format) as a constant.
  - Name a numeric ID used in more than one file as a constant.
  - Keep one name for one concept across files.
- Hook only after Blizzard's code (`hooksecurefunc`, `ScrollUtil.AddInitializedFrameCallback`).
- Keep state for a Blizzard frame in a weak-keyed side table. Never set fields on its frames.
- Make the module record in `Core.lua`, at file load, with `ns.module = toolkit:NewModule(addonName, class, command)`.
  - Add no stand-in, wrapper or `if ns.module` guard. `RegisterModule(addonName)` adopts the same table.
- Register settings and commands with `RegisterModule`, `RegisterCommands` and `FinishModule`.
- Drive chat help and the settings rows from one command table.
- Take events through `lib:EventFrame(module, handlers)`. Never create a listening frame or set `OnEvent` ("Working build helpers").
- Keep every chat line in `Voice.lua`. Never hold a line inline.
- Set up `luacheck` this way.
  - Allow reads of WoW globals. Report writes.
  - Leave embedded libraries out with `exclude_files`.
  - Give `tests/` busted's globals (`std = "+busted"`).
- Lay files out as `Core.lua` (saved data, schema, migrations), `Voice.lua`, `Settings.lua`, `Troubleshooting.lua`, feature files, `Data/`, `tools/`, `tests/`, `docs/`.
- Build a new surface as Blizzard does.
  - Make a mixin per part (`Mixin`, `CreateFromMixins`).
  - Put methods on the mixin and state on the frame (`self`).
  - Keep one part per file.
  - Blizzard's `Blizzard_Professions/Blizzard_ProfessionsCrafting.lua` has 1,575 lines, 9 file-level locals and 49 methods on 5 mixins.
  - Move a file near Lua's limits (200 locals in a main chunk, 60 upvalues in a function) to mixins. Never regroup its locals.
  - Treat restructuring an existing file as a designed change, with an in-game pass on both inputs.
- Change nothing a reader relies on in a readability or tidiness change. No saved key, wire field, public kit function, player text or callback another file holds.
  - Prove its risk.
  - Comment-only means the same code once comments are stripped from both sides. Use a Lua-aware strip and compare token for token. Stripped bytecode still carries line numbers.
  - Debug-only means an identical release tree, each file with its `--@debug@` blocks dropped as `tests/module-check.sh` builds it.
  - Test anything else as a behavior change.

## Checks

- Run every check with `scripts/check`.
- The pre-push hook and CI run it. The hook is `.githooks/pre-push`, copied byte for byte from splitleafhq/.github.
- Turn the hook on once per clone with `git config core.hooksPath .githooks`. Never skip it.
- Copy a build into the game's `AddOns` folder with `scripts/deploy-mac`, never a link ([game.md](game.md), "Repository and CI").
- Give a new script its bit with `git update-index --chmod=+x`.
- Run the kit's shared steps from a module's `scripts/check` with `Libs/JigBoltgripToolkit/tests/module-check.sh`.
  - Lua 5.1 syntax, ShellCheck, shfmt, `xmllint` on the module's own XML, file modes, luacheck and conformance.
  - The page as a beta and as a release gets it, debug blocks in and the TOC stamped (`JBT_BUILD`). A section named by neither the locale file nor Blizzard fails.
  - The release build with debug blocks removed.
  - The specs, on the source and on that build.
- Print one `ok` or `FAIL` line per step, with its seconds. Show a failure's output.
- Provision what a spec needs in `scripts/check` (Blizzard's UI source at a pinned commit, a saved file) and pass it as environment variables. Otherwise use a made-up fixture in `tests/fixtures`.
- Name a module's workflow `.github/workflows/ci.yml`, `CI`, with one job, `test` (conformance).
  - Call the kit's `.github/workflows/module-ci.yml` at the full commit hash that last changed it.
- Run every check on PUC Lua 5.1, at home as in CI. `tools/setup-lua.sh` builds it (decision 0082).
- Run a workflow change with act on the local Podman before pushing it.
- Lint the kit's workflows with actionlint in its `scripts/check`.
- Let Dependabot (`.github/dependabot.yml`) alone refresh actions pinned by commit, weekly, as splitleafhq/.github sets.
- Start a new module with `tools/new-module.sh`. It copies `skeleton/`, embeds the kit's three files, LibStub and AceLocale, turns the hook on and runs the check.
- Name specs `tests/*_spec.lua`.
- Wrap a spec's `it` and `setup` functions to set the client's globals on the real global table.
- Never let a stand-in share a value with the code under test.
  - A stand-in color equal to the constant it was compared with hid a bug until seen in game.

## Pull requests

- Give each repository's `main` the standard ruleset. A pull request with CI's `test` passing, squash only, no force push.
- Only the repository's admin can bypass it, and that work goes straight to `main`.
- Put any other feature or issue work on a branch.
- Bring it to `main` through a pull request.
- Merge once `scripts/check` passed locally and CI is green on the head it tested.
- Take the kit into a module only from the kit's `main`.
- Hold a module's pull request until the kit's pull request merges. Then copy `Libs/JigBoltgripToolkit` and its `tests/` from `main`.
- Do kit work in a git worktree. The kit checkout beside the modules stays equal to `main`, and a module's check reads its pinned kit commit from it.
- Embed a kit branch only in a test build tried in game. Never push it.

## Conformance

- `tests/conformance.lua` runs every rule marked conformance on each addon's own files. A rule lands in every addon at once.
- It travels in `Libs/JigBoltgripToolkit/tests/` with `tests/stubs.lua` and `tests/clientapi.lua`. Packaging leaves that folder out.
- Run it with `lua Libs/JigBoltgripToolkit/tests/conformance.lua .` on PUC Lua 5.1, with its `luac` beside it. It refuses another compiler.
- The player is a warrior. `module-check.sh` runs it once more as each class the module's code names in quotes (`"DRUID"`).
  - Run one class alone with `JBT_CLASS=DRUID` before the command.
  - A class named only as a table key, or reached only by class ID, gets no run of its own.
- A spell's name read with `C_Spell.GetSpellName` is the game's own. The rules on words and punctuation pass over it. A name typed into the module's text gets no pass.

It also checks these.

- No call to a function only Blizzard's `Blizzard_Deprecated*` addons define, in the files their TOCs load for `camelot` (`tests/deprecated.lua`, built by `tools/deprecated.lua`).
- No call the client lacks, where the check can tell.
  - Each call in a TOC file is read from `luac`'s listing (`tests/listing.lua`).
  - A call is checked only when its function's origin is certain. Either the loading instruction reaches the call on every path with no jump in from outside, or it is an upvalue whose local is written once, at its declaration, and never set by an inner function.
  - A call to a global, or to a field of a global `C_` table read with a constant key, passes when one of these holds.
    - `tests/clientapi.lua` lists it.
    - The addon or its libraries set it as a global.
    - Lua has it.
    - The same file tests that name's value anywhere (`if C_X.Y then`, `C_X.Y and C_X.Y()`, `X ~= nil`).
  - An alias resolves to its global when its origin is certain (`local f = Missing; f()`, in the same function or an inner one).
  - The list holds what `Blizzard_APIDocumentationGenerated` documents, and what the Lua and XML this client loads call or define. Those are the files each Blizzard TOC names for Forever's game type, `camelot`, a `mainline` type.
  - `tools/client-api.lua` builds the list from Gethe/wow-ui-source. Run it on each client update.
  - Not checked.
    - An alias whose local is captured by a function and written after its declaration.
    - An alias whose value at the call depends on a branch or a loop. A straight-line reassignment is resolved.
    - A function passed as an argument (`pcall(Missing)`, `C_Timer.After(1, Missing)`).
    - The iterator of a generic `for`, which makes no CALL.
    - `_G.Name()`, `_G["Name"]()`, `rawget`, a key that is not a constant, a field of a table that is not `C_`.
    - Names in strings (secure snippets, macros).
    - Any method call (`frame:Method()`).
  - One test of a name anywhere in a file excuses every call to that name in the file.
  - The list misses a native neither the docs nor Blizzard's Lua names, a template's or mixin's methods, frames, constants and globals made at run time.
  - Declare a native the list lacks in `.luacheckrc`, one a line, with what shows the client has it (`-- undocumented: <name>, <reason>`).
  - A declaration no call needs fails.
- No chat, options rows or working-build setup outside the kit. `DEFAULT_CHAT_FRAME`, `print(`, `Settings.Create*`, `CreateSettingsListSectionHeaderInitializer`, `SetCVar("scriptErrors")`.
- The banned controls and options text rules ([options.md](options.md), "Banned controls", "Checks").
  - Only `Settings.CreateDropdown` and `Settings.OpenToCategory` pass in a working-build block. `Settings.CreateElementInitializer` never does.
- No XML.
- Packager markers alone on their lines and in pairs.
- A log call with a call or `...` as its last value is parenthesized.
- `Debug` takes a finished string.
- The embedded kit is the same three files as the toolkit's at the commit the module's workflows pin. A newer kit `main` is a notice, not a failure.
- The TOC loads the core, then `Work.lua`. It loads `Share.lua` after them when the module calls `NewShare`, and only then.
- No module file looks the kit up.
- `AGENTS.md` opens with the kit's `tests/agents-opening.md` as its first `##` section, word for word.
- Every field set on the module's namespace is read elsewhere in the module.
- Every key in `Locales/enUS.lua` is written as `L["key"]` in code. A key built at run time says `-- run time: <where>` on its line.
- Every `L["text"]` in code is a key in `Locales/enUS.lua`. AceLocale errors in game on one that is not.
- Every `read_globals` name in `.luacheckrc` is an identifier in the module's Lua, tests or tools.
- A name that appears as a string, or a table indexed by a variable, counts as read for the last three checks.
- No tracked file holds another addon's name. The names are kept as SHA-256 hashes (decision 0086).
- No line in docs or comments names who decided. The kit's own checks run the same patterns with `--voice`.
- The kit's `--voice` also fails a person word (Ethos 9). Modules take that check once their docs pass it.

Keep runtime checks for what would break the page or the line. Never make style a load error for a player.

# Part 3. WoW addon standards

Built from Blizzard's UI Add-On policy, Forever's own interface code and in-game tests.

## Blizzard's form

Read Blizzard's way of doing a job before writing a pattern.

- Paths are under `Interface/AddOns/` in [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), `forever`, read at d3c9f5a (1.60.1, build 71542).
- `AG/` is `Blizzard_APIDocumentationGenerated/`. It marks what may return nothing (`MayReturnNothing`, `Nilable`) and what is secret.
- `tools/client-audit.sh` reports what a new build changes.

| Job | Blizzard's form | Read |
|---|---|---|
| Start after the addon and its saved variables load | `EventUtil.ContinueOnAddOnLoaded`, `ContinueAfterAllEvents` | `Blizzard_SharedXML/EventUtil.lua` |
| Events between a module's own parts | `CallbackRegistryMixin`, `EventRegistry` | `Blizzard_SharedXMLBase/CallbackRegistry.lua` |
| A burst of events | A dirty flag and one deferred pass with `RunNextFrame` | `Blizzard_SharedXMLBase/FunctionUtil.lua` |
| Item or spell data not loaded yet | `Item:ContinueOnItemLoad`. `C_Item.RequestLoadItemDataByID` with `ITEM_DATA_LOAD_RESULT` for many items. `ContinuableContainer`. Nil means not loaded. The callback also runs on failure | `Blizzard_ObjectAPI/Mainline/Item.lua`, `ContinuableContainer.lua`, `AsyncCallbackSystem.lua`, `AG/ItemDocumentation.lua` |
| Reading a tooltip | `C_TooltipInfo` lines by type and ID, `TooltipDataProcessor`. Never the text | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua`, `AG/TooltipInfoDocumentation.lua` |
| A list | A data provider and a ScrollBox. The kit's is a native scroll frame ("Gamepad UI") | `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua`, `ScrollBoxListView.lua` |
| Reusing frames | `CreateUnsecuredFramePool`, `CreateObjectPool`, with a reset function | `Blizzard_SharedXMLBase/Pools.lua` |
| Options | The Settings API ("Options") | `Blizzard_Settings_Shared/Blizzard_ImplementationReadme.lua` |
| A menu | `MenuUtil`. Taints under the Gamepad UI when opened from addon code (game.md, "Clean paths") | `Blizzard_Menu/11_0_0_MenuImplementationGuide.lua` |
| A module's own tooltip | `GameTooltip_SetTitle`, `GameTooltip_AddNormalLine` | `Blizzard_SharedXML/SharedTooltipTemplates.lua` |
| Gamepad navigation of a module's frames | Buttons, `SmartNavigation_Mark*`, `SmartNavigation_SetCustomCursorAnchorPointForFrame`, out of combat ("Gamepad UI") | `Blizzard_GamepadSmartNavigation/Utility.lua`, `SecureHelper.lua` |
| Secret values and restrictions | `issecretvalue`, `C_RestrictedActions` | `AG/FrameScriptDocumentation.lua`, `AG/RestrictedActionsDocumentation.lua` |
| Export and addon messages | `C_EncodingUtil`, `C_ChatInfo.SendAddonMessage` ("Sharing") | `AG/EncodingUtilDocumentation.lua`, `AG/ChatConstantsDocumentation.lua` |
| Measuring cost | `C_AddOnProfiler`, `MeasureCall` ("Performance") | `AG/AddOnProfilerDocumentation.lua`, `Blizzard_AddOnList/AddonList.lua` |
| An entry in the game's addon menu | `AddonCompartmentFunc` in the TOC, naming the core's `JigBoltgripToolkit_OnAddonCompartment*` functions | `Blizzard_Minimap/Mainline/AddonCompartment.lua` |

- Blizzard defers once and rebuilds. It never spreads work across frames with a time budget.
- The kit's does ("Resilience", "Performance"). It is a departure kept for the measured cost on the Deck.
- List each place a module uses one (Part 1, rule 10).

## IDs, never text

- Identify everything by ID. Items, spells, recipes, NPCs, quests, maps, categories.
- Use names for display only.
- Never match English text.
- Test text's shape against the game's own localized string where a text test is unavoidable.
- Look for the ID in `C_TooltipInfo` lines before settling for a name match. A recipe item's `ItemSpellTriggerLearn` line holds the recipe's spell ID.
- Take labels from Blizzard's global strings where one exists (`DISPLAY`, `SOURCES`, `MISCELLANEOUS`, `UNKNOWN`).

## Data

Give each kind of data one home. Never copy one into another.

- Ship the seed (what the game says about itself) as a generated file in `Data/`.
  - Generate it from the client. Never hand-edit it.
  - Store IDs only.
- Keep what players saw in saved variables.
  - Keep found and shared apart.
  - Let a later sighting update, never delete.
- Keep a cache of game facts in saved variables, stamped with the game build. Rebuild it when the build changes.
- Keep development captures in saved variables, working build only. Released code never reads them.
- Never put seed data in saved data.
- Save only what the seed lacks. Drop it at load once the seed covers it.
- Make a generator refuse to remove or change entries without an explicit flag.
- Validate received data field by field. Never execute it.

### Saved data

Load saved data through `lib:LoadSaved(module, globalName, { schema, migrations, defaults, legacy, character, characterDefaults, newer, unreadable })` (the kit).

- Keep a schema number and ordered migrations, one function per step.
- Repair saved data only in a step, never on the live path.
  - Blizzard's form is `Blizzard_CooldownViewer/CooldownViewerSettingsDataStoreSerialization.lua`, `ReadDataVersion1` to `ReadDataVersion5`.
- Never rewrite a save from a newer build. The module runs on an empty copy.
  - Write neither save in that load when either the account or the character save is newer. This holds even when the other is not a table. A repaired table beside a newer one would pair data of two builds.
  - Tell the player at every login. Use the module's voiced `newer` line, else the kit's plain "Saved data is from a newer version of %s; it was left unchanged."
  - Keep the share off (`module.savedHeld`, read by `Share:Wanted`). An empty copy's collection is new each session, so every peer would be asked for everything again.
  - Write `saved held reason=newer sharing=false` once the log starts, in every build, a release included.
  - That line shows only in that session's log. The log is the empty copy's, which is not saved.
- Repair a saved variable that is not a table.
  - Put a fresh table in its place, holding the old value under `setAside`.
  - Keep a string, number or boolean. Keep a string up to 65,536 bytes, the kit's `EXPANDED_LIMIT`. Drop anything else.
  - Load it as a first run does, stamped current. The module shares.
  - Tell the player once, at the login that repairs it. Use the module's voiced `unreadable` line, else the kit's plain "Saved data for %s could not be read; it was set aside and started again."
  - Write `saved repaired which=<account|character|account,character>` once the log starts, in every build.
- Give a module's voiced line for either cause as `{ noise = ..., report = ... }`, a `Voice.lua` entry, said through `lib:Say`.
  - A string, the form released kits take, prints plain.
  - Any other value, or a table without a noise and a report string, gives the kit's line, so the load goes on.
  - A whole table is said through `lib:Say`, so a fault in the kit's own code still raises.
  - Say the newer line once the empty copies exist.
  - Say the repair line once the repaired tables are in place and stamped, before any step runs. A failing step cannot leave the repair untold.
- Fill nil keys with defaults, key by key inside a keyed table. A list is one value.
- Give a character table its own `schema` and `characterMigrations[step](characterDb)`. Take an unnumbered one as current.
- Pass an account step the character table of the character that logs in when the account runs that step. No other character's.
- Run no account step for a missing account or a repaired one.
- Set up a character table in `characterMigrations`. Each character runs it from its own number.
- Write a step safe to run twice. One that errors has already changed the table and runs again.

Known gaps.

- A repaired account table loses the count of character numbers given (`characters`).
  - Each character's own number restores the count when it logs in. A character made before the higher-numbered ones log in can take a number in use.
  - Reaches a player whose account saved variable was not a table.
  - Two characters then share a number in the log and in whatever a module keys by it.
- A repaired character table gets a new number. Account data a module keeps under the old number is left with no character.
  - Reaches a player whose character saved variable was not a table.
- A held save leaves nothing in the file. `saved held` and the rest of that session's log go to the empty copy, which is not saved.
  - Reaches a player whose save came from a newer build.
  - Writing to the newer save's own log would not fix it. A newer save is left untouched.
- `setAside` is never cleared. It holds up to 65,536 bytes in the file a player sends, for as long as the save lasts.
  - Reaches a player whose saved variable was a string, a number or a boolean.

## Resilience

- Load item and spell data on demand.
- Check `C_Item.IsItemDataCachedByID` (or the spell equivalent) before reading a tooltip. An early read lacks lines and looks complete.
- Never save a fact read from data that may be incomplete. Return "not known yet" and try again.
- Read each fact from the thing that owns it. A requirement shown on a recipe can belong to the item it makes.
- Ask once of what will not answer. An item that never loads, a peer that cannot be reached.
- Cap every loop over game data the client does not bound.
- Split a loop that cannot fit a frame, with a time budget. Advance at least one item a step.
- Run a ticker's step in `pcall`, so an error ends the work.
- Decide before acting. Check a whisper can arrive (online, this realm, this faction).
- Never hide anything from the player's chat.
- Guard values the client may hide with `lib.Readable(value)`, `lib.Describe(value)` and `lib.GUID(guid)`. Never a bare `issecretvalue`.
- Check for the gamepad with `lib.IsGamepadUI()`.
- Add a new path beside the old one until it is proven in game.
- Keep a fallback for what the seed or cache lacks. A game update makes it slower, not broken.

## Performance

- Measure, then fix what the numbers name.
- The working build times its own work all session and writes the table to the saved log.
- Read `C_AddOnProfiler`, the measure the game warns by.
  - "Current CPU" is `RecentAverageTime`. "Peak CPU" is `PeakTime` (`Blizzard_AddOnList/AddonList.lua`).
  - The game's warning is `C_AddOnProfiler.CheckForPerformanceMessage`, polled every 10 s out of combat (`Blizzard_AddOnPerformance/AddOnPerformance.lua`).
  - It counts all of an addon's code in a frame, in buckets over 1, 5, 10, 50, 100, 500 and 1000 ms (`Enum.AddOnProfilerMetric`).
  - It charges a path to the addon that started it ([decision 0119](decisions/0119-an-addons-delayed-work-runs-from-its-own-frame.md), tested on the Deck).
  - An event, timer or hook that another addon's code sets off is charged to that other addon. An `OnUpdate` is charged to the addon that made its frame while it loaded.
  - It counts nothing on a path that Blizzard's code starts ([warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/API_C_AddOnProfiler.GetAddOnMetric)). `EventUtil.ContinueOnPlayerLogin` is taken to be one, not yet tested.
  - A module's number can miss its own work. Bindarang's read 0.0 while its own timing had 13 frames over 10 ms (Deck, 2026-12-12).
  - A module's number can hold another module's work. Match the frame's time and size against every module's log first.
  - Judge a module by its own `slow frame` and `timing` lines.
  - A counted frame no module's timing explains is untimed code (`peak rose`), another addon or the game. Call it unknown.
- Tier a frame by its milliseconds.
  - Under 5 is not logged.
  - 5 to 10 is `watch`.
  - 10 to 50 is `slow`.
  - 50 to 100 is `hitch`.
  - 100 and over is `freeze`.
- Always look into a hitch or a freeze. Blizzard's warning never fires for a module, and its threshold is not published.
- Treat repeated work (a scroll step, a cursor move, an event in combat) above 5 ms as a finding.
  - A scroll step measures 1 to 2 ms (Recipe Vacuum's list, Deck, 2026-11-30).
- Judge a one-off (login, a window opening) by its time to ready and its worst frame against one display frame, about 16 ms.
- Split or move a one-off frame over 16 ms.
- Keep a split's progress. Advance at least one item a frame.
- Never stop on a time cap and try again next time. Slower hardware would never pass it.
- Exempt two cases, logging the cost each time.
  - A frame whose only work is one indivisible item.
  - A named atomic section listed with its reason in the module's `docs/design.md`.
- `tools/perf-deck` reads each module's numbers from the Deck logs kept on the Mac. It fails on a hitch or a freeze and judges the two bars on the `slow frame` lines.
- Make frames from a Blizzard template under a hidden holder, ahead of need, a few a frame. Move them in on use.
  - Made inside a shown hierarchy, a frame costs 6 to 19 ms.
  - Under a hidden holder it costs about 0.16 ms (35 frames in 7.6 ms, Recipe Vacuum, Deck, 2026-11-30, build 71139).
- Log per module in each working-build session.
  - The profiler's session average, peak and frames over 1, 5, 10, 50 and 100 ms.
  - Memory as Blizzard's AddOns list reads it (`UpdateAddOnMemoryUsage`, `GetAddOnMemoryUsage`), at login plus 10 s and at logout, with the growth and all addons' Lua total.
- Never read addon memory during play in a tester build. The game reads every addon in one frame.
- Measure a change that moves either on the Deck before and after.
- Set memory budgets from the first week of logged play.
- Cache what is expensive, with a named event that clears it.
- Do first-open work lazily, only for rows on screen, with one coalesced redraw when answers arrive.
- Read what is fixed for a game build once per build.
- Skip work whose inputs have not changed. Key it on the selection, a change counter and the zone.
- Pace server requests in small batches, only for what was never asked.
- Keep ordinary play near free. Non-relevant loot is one item-class check.

## Gamepad UI

- Under the Gamepad UI (Steam Deck) anything addon code adds to Blizzard's Settings list or menus is tainted. Gamepad navigation refuses it.
- Build one way for every input. Never a gamepad-only branch.
- Shared findings are in [game.md](game.md). What is safe, what taints and what is unknown: "Gamepad UI at a glance".

Rules.

- Never use `HelpTip:Show` (conformance).
  - It writes onto pooled Blizzard frames. Blizzard's action bar update then reads them tainted and is blocked in combat (Tackletron, 2026-11-27).
- Never write into Blizzard's lists, menus or panels (conformance).
  - Two exceptions. A frame's name in `UISpecialFrames`. The window's scroll frame for the right stick.
  - A custom row built with `Settings.CreateElementInitializer` could not be reached with the d-pad and broke the list's navigation (in game, 2026-11-26).
  - `SmartNavigation.lua` refuses an insecure target (`EnsureIsSecure`). The client reports `ADDON_ACTION_FORBIDDEN` for `SetPreferredGamepadInteractTarget`.
- Make no addon-owned dropdown or menu (`Settings.CreateDropdown`, `Menu.ModifyMenu`, `MenuUtil.CreateContextMenu`, `SetupMenu`). Use Blizzard's slider for a choice (conformance).
  - The menu takes gamepad focus and taints. The kit's source-choice dropdowns broke Settings navigation on the Steam Deck. The slider fixed it (2026-11-26).
- Make a one-time action a button, never a checkbox.
- Hide no row by state (`AddShownPredicate`), add none through `Settings.RegisterInitializer`, and never put a checkbox with a slider or dropdown in one row ([options.md](options.md), conformance).
  - Steam Deck, 2026-11-26, other addons off. A shown predicate blocked the page switch. Registrar rows could not be reached. Checkbox and slider rows blocked once and passed once.
- Never call `StaticPopup_Show`. Its gamepad bindings activate tainted. Say it in chat (conformance).
- Never call `ShowUIPanel`, `HideUIPanel`, `OpenWorldMap` or `ToggleWorldMap` from addon code (conformance).
  - Hand Blizzard data through a secure button instead. Its macro names a game slash command (`/mappin <map> <x> <y>`), or its `click` action presses a Blizzard button.
  - Never put `/run`, `/script` or `/dump` in a macro. Script text runs tainted even from a secure button.
  - Read [game.md](game.md), "Clean paths", before opening, clicking or changing anything of Blizzard's.
  - Decision 0068 (Steam Deck, 2026-11-27). The map opened or moved from addon code tainted the gamepad bindings until a reload. `/mappin` from a secure button stayed clean through combat.
- Make every control a real `Button`, so the gamepad cursor can focus and click them.
- Give a control that needs a protected frame one behavior (decision 0083).
  - On `PLAYER_REGEN_DISABLED` hide and unanchor the frame. Grey the control with `ERR_NOT_IN_COMBAT` as its tooltip.
  - Place it again on `PLAYER_REGEN_ENABLED`.
  - Build no combat fallback that does part of the job.
  - Say why once a session if the control's window is open when combat starts.
- Keep a decoration on a Blizzard frame in the module's weak table keyed by that frame.
  - Recipe Vacuum's rows inserted into Blizzard's recipe list stopped the d-pad, refused in `EnsureIsSecure` (Steam Deck, 2026-11-26).
- Make a module's panel a child of a Blizzard window, never a window of its own.
  - Share the gamepad record of a window the panel extends.
  - Forever shows one window at a time. Opening the character window from the gamepad radial closed Professions (Steam Deck, 2026-11-26).
  - Set only one shared value, the window's scroll frame, through `SmartNavigation:SetScrollFrameForFrame`. Restore the value it read.
- Let the game's nearest-button search move between the module's frames and Blizzard's. Never move the cursor after it lands.
  - Arrange or mark the module's frames so the search answers right. Ignore them, or set a cursor anchor at a wide row's left edge (`Blizzard_Settings_Shared/Blizzard_CategoryList.lua`).
  - Measurements are in `game.md`, "Gamepad", and Recipe Vacuum's `docs/design.md`, "Entering the panel".
- Open the options page with `lib:OpenOptions(module)`, never `Settings.OpenToCategory` (conformance).
  - That call selects the module's category from addon code. The Steam Deck log shows the selection blocked (`SettingsPanel.lua` `FocusContainer`, `SelectButton`, `EnsureIsSecure`).
  - The kit says where the page is under the Gamepad UI instead.
  - Ask for the interface style where it is used. Never keep it. The client switches on `INPUT_DEVICE_INTERFACE_TRANSITION` without a reload.
  - Untested on the Deck is whether `C_SettingsUtil.OpenSettingsPanel` alone avoids the block.
- Make a module's list a native `ScrollFrame` (`UIPanelScrollFrameTemplate` or `ScrollFrameTemplate`) holding the list's full height in one child.
  - Make real `Button`s only for items near the view, at their true positions, from `CreateUnsecuredFramePool`.
  - Never give a frame another item while it is in the window.
  - Measured 88 and 104 cursor moves with no refusal (Recipe Vacuum, Steam Deck, build 71139, 2026-11-30).
  - A `ScrollBox` made by addon code is refused at selection (`EnsureIsSecure` under `SelectButton`, `game.md`, "Gamepad").
  - A pool of one screenful of relabelled rows left the d-pad stuck at the last row shown (Steam Deck, 2026-11-26).
- Select on a press (gamepad A or a click), and keep what it shows. Show only a tooltip on cursor move or hover.
- Change no layout on focus. A layout that moves on focus moves rows under the cursor (Recipe Vacuum's panel, 2026-11-26).

## Voice

Chat lines show a gnomish machine at work, its noise then its report.

- The model line is "Boltgrip's Recipe Vacuum whirs and rattles. Intake complete! 2 recipes from Corporal Bluth!"
- Make each line a little odd and mostly helpful, the way a gnomish device talks.
- Say it in terms of what the device does in the world, never in screen or controller terms.
  - Rejected, "Right stick takes over the bags while they're open!"
  - Rejected, "Dimming everything but the usable items while the bags are open!"
- Name an item in a chat line by its link, through `lib.ItemText(itemID)`.
- Show no tutorial tip (`HelpTip`, `HelpTipTemplate`). Give first-use guidance as a once-only voiced line through `lib:SayOnce` (decision 0074, conformance).

1. Say a line in two parts with `lib:Say(module, noise, report)` (decision 0093, the kit requires both, conformance checks end marks).
   - Write the noise as a short present-tense phrase with no end mark ("whirs and rattles"). The library adds the period.
   - Write the report as one or more beats, each ending in "!", with no "I" and no subject ("Intake complete!").
   - Give a monitoring line one fuller diagnostic sentence, two beats at most ("Line extended, sensors monitoring bobber for splash coherence!").
   - Keep alerts short.
2. Never repeat the device's name in the noise.
3. Use no doubled words, questions or jokes.
4. Keep facts exact. Real counts, names and places.
5. Keep an invented reading as flavor, never with a number (decision 0093).
6. End a line that changes a setting with the plain effect ("A lure for every cast!"). No other line explains what the addon will do.
   - A line may tell the player to change a setting, when it sounds plausible in the game or like a switch on the device (decision 0108).
7. Read real in-game gnome text first. Model on it without copying.
   - The game's name and text shapes are in [lingo.md](lingo.md).
   - Homing Robot OOX-17/TN ([Rescue OOX-17/TN!](https://warcraft.wiki.gg/wiki/Rescue_OOX-17/TN!)), the Mobile Alert System, Tinkmaster Overspark.
8. Let each device speak in the terms of what it does, from the game's own machines (the OOX homing robots, Gnomeregan's Target Acquisition Device copters).
   - Use game terms first. On-brand invented words fit too (decisions 0084, 0093).
9. Draw a new monitoring line from the word bank ([lingo.md](lingo.md), "Word bank"). Still choose the line before it ships.
10. Never borrow one of the game's chat colors (whisper, emote, system announcement).
11. Give each device its own shape on the shared theme and structure.
    - Use one noise of its own on its routine lines.
    - Give an alert or a fault its own noise ("clicks rapidly", "sputters").
    - Say what is done in a report ("siphoned", "calibrated"). A monitoring line may say what goes on.

### Plain text

Applies to everything a player reads outside the voiced line. Labels, tooltips, notes, option descriptions, command help, window titles.

Case text as Blizzard does. Options text is in [options.md](options.md), "Labels", "Headings" and "Tooltips".

- Write a button, a Commands row's label, a key binding and a window or panel title in Title Case with no end mark.
  - Blizzard: key binding names 483 of 488, buttons 269 of 292, titles 237 of 249 (Ketho/BlizzardInterfaceResources `forever`, e230342).
  - Conformance checks a Commands row's label and button.
- Write an error and a plain chat line as a sentence that ends in a period.
- End a command's help line with no period. Blizzard's chat help has none.
- Make a panel's title its setting's label.

1. Name the exact game thing (Fishing skill, lure, trainer, recipe).
2. Never name the addon's machinery. No addon, data, database, community, server, sync, export or record (conformance word list).
3. Say the number and what it is for ("%d to cast, %d so no fish get away").
4. Prefer the game's own phrases and global strings.
5. Say exactly what a setting changes when it is on.
6. Give source choices one sentence shape ("Options", the kit's `lib:SourceChoices`, conformance).
7. Write short sentences (conformance).
   - No colons or semicolons.
   - 16 words a sentence at most.
   - 120 characters a note at most.

### Translations

Conformance checks these. Player text written in place outside working-build blocks fails. A language file's keys and format arguments match English.

- Look every player string up through AceLocale-3.0 in the module's `Locales/enUS.lua`. The key is the English text.
- The kit registers its own strings as "JigBoltgripToolkit".
- Embed `Libs/AceLocale-3.0` before the kit. Without it the kit's English stands.
- Ship releases in English.
- Add a language as [assets.md](assets.md) describes.
- Keep working-build lines in English.

### Delivery

The library prints every chat line. An addon keeps no chat formatting.

- Say a voiced line with `lib:Say(module, line, ...)`.
  - `line` is a `Voice.lua` entry `{ noise, report, reportOne }`.
  - The arguments format the report. A first argument of 1 picks `reportOne`.
  - It prints the gear mark, "Boltgrip's", the device's name, the noise and a period, then the report.
- Print a plain notice with `lib:Print(text)`, in Blizzard's light grey, with the mark and no device voice (decision 0091).
  - Keep it short and dry, like the game's system text (`ERR_NOT_IN_COMBAT`).
  - Use a Blizzard global string when one says it.
  - A notice that names its addon does so inside the sentence, never as a prefix (decision 0110).
- Let a required line always speak, one the player must know or act on (decision 0109).
  - A fault said at load is required.
  - Show Chat Alerts turns off every other line a module says on its own. Help and the answer to a command are not alerts.
- Print lines that belong together, such as help, with `lib:PrintBlock(header, rows)`.
- The mark is the world map's gear.
- The line color is a teal (5BD9DE) that matches none of the game's chat colors.
  - Measured against the client's `ChatTypeInfo`, 2026-11-25. Its nearest neighbours are party chat and the Battle.net whisper.
- Color only the device's name. Use a `RAID_CLASS_COLORS` class color with a quarter of the line color mixed in, named once at `NewModule`.
  - Recipe Vacuum is Druid, Tackletron Shaman, the sparkle tool Paladin, the buff tool Warlock.
  - Never use Mage. It is too close to the line color.
- Report a failure as a voiced line, then the error's exact text on a plain line.
- List help commands in Blizzard's shape (`CHAT_HELP_TEXT_LINE*`). "/command <arguments> - What it does", one line each. Leave help itself out.
  - Say exactly what happens and what each argument does.
  - Put an entry's arguments in `usage` ("on|off").
- Keep settings labels and tooltips out of this voice ("Options").

Known limits.

- Text copied out of chat may lose the gear (not tested).
- Lines get no Blizzard timestamp.
- A line goes to every chat window that shows System messages, and to the default window when none does (MINOR 117). Not yet seen in game.
  - A line carries the family's color and no System type id, so a change to the System color leaves it teal (`ChatFrameUtil.lua:312-315` passes the id).

## Side panels

Applies to a panel drawn to sit beside or match a Blizzard frame.

- Measure Blizzard's live frame, then draw the module's.
- Pass a script diff of matching anchors, sizes and gaps before anyone looks in game (decision 0071).
- Stop on a second correction of the same kind. Name the cause and extend the diff to catch it.

## Working build helpers

- Call these on the module's toolkit (`ns.toolkit`). `core:` names the core's own.
- `lib:Trace`, `lib:Coalesce`, `lib:EventFrame` and `lib:SayOnce` are safe in a release.
- Call the rest only from a `--@debug@` block.

Calls.

- `EnableWorkingBuild` runs from `StartLog`. A module never calls it.
  - It turns on Lua errors and the taint log as temporary values.
  - It prints blocked actions (`ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`).
  - It writes each blocked action, "interface action failed" message and Lua error once, with its stack, to the log of the module the stack names ([decision 0065](decisions/0065-errors-and-blocks-are-logged-once-blamed-from-the-stack.md)).
  - It tags a stack through kit code only `[kit, via <Folder>'s copy]`, and one with no addon file `[game blames <addon>]`.
- `lib:Time(module, name, started)` and `lib:TimeMs(module, name, ms)` record a timing. `lib:TimingLines(module)` returns them.
- `lib:Coalesce(module, fn[, delay[, name[, maxWait]]])` runs `fn` once for any number of calls ([decision 0089](decisions/0089-a-burst-of-calls-shares-one-run-through-the-kit.md)).
  - It runs on the next frame, or after `delay` seconds. It can come one frame later than that, `maxWait` included. A call in that frame joins the run.
  - With `maxWait`, each call restarts the wait. `fn` runs once calls stop for `delay` seconds, never more than `maxWait` seconds after the burst's first call.
  - It also returns a function that ends the waiting burst with no run.
  - `fn` runs from the addon's own frame, so the game charges it to the addon. A test's stand-in client runs shown frames' `OnUpdate` after its timers.
  - Route every refresh a burst of events can ask for through it. Never a hand-written flag and timer.
- `lib:StartLog(module, saved, handlers)` starts the log once saved data is loaded.
  - The log lives in the module's saved table (`devLog`, `devLogRun`, `devLogKind`). An older build's `watch` is cleared.
  - `handlers` run while it logs. A tester build runs only those its lists name.
  - A working build always logs. At most 20,000 lines per module (about 1.1 MB, 17 ms per load), trimmed back to 19,000.
  - It logs each session's timings and the `cpu` line at logout. It logs the `cpu` line again under each session header and 10 seconds in.
- `lib:Trace(module, "event", key, value, ...)` writes a line only while logging. `lib:IsLogging(module)` lets a caller skip building one.
- `lib:LoggedCommand(module, action, run, details)` wraps a command with a header and shows its lines.
- `lib:EventFrame(module, handlers, options)` registers every event `handlers` names, sets the one `OnEvent` and runs `handlers[event](...)`.
  - It counts each event for the log. Every 10 seconds it writes one line of every event and its count, by name (`events names=BAG_UPDATE:3,LOOT_READY:1`). Logout writes what is left.
  - `options.unit = { EVENT = "player" }` makes a unit event.
  - `options.later = { EVENT = true }` leaves an event unregistered until the module calls `frame:RegisterEvent`.
  - Conformance fails `SetScript("OnEvent"` or `WatchEvents(` in a module's files.
- `lib:FrameWork(module, name, ms)` (MINOR 109) sums a module's work a frame (`tests/loadorder_spec.lua`).
  - The dispatcher, `lib:Coalesce` and the `StartLog` handlers (as `log <EVENT>`, MINOR 150) report theirs. A module reports only work it puts off itself.
  - A frame of 5 ms or more writes one line, `slow frame at=<time> work_ms=<total> tier=<watch|slow|hitch|freeze> ran=<name:ms,...>`, with the six largest.
  - At most 40 a session. The last is marked `capped`.
  - The first 10 seconds are marked `login` and not counted.
  - A tester build writes none.
- The peak watch reads the addon's `PeakTime` once a second in a working build (`tests/loadorder_spec.lua`).
  - A rise to 10 ms or more writes one line, at most 40 a session.
  - `peak rose to_ms=76.1 tier=hitch timed_ms=5.0 timed_part=BIG login=false capped=-`.
  - A large `to_ms` beside a small `timed_ms` is code the kit does not time.
- A working build watches the first 3 seconds of each NPC window, trainers and merchants included (MINOR 143, `tests/loadorder_spec.lua`).
  - A frame of 50 ms or more writes `long frame window=Trainer after_s=0.1 frame_ms=120.0 game_ms=120.0 addons_ms=94.0 top=<addon:ms,...>`, at most five a window.
  - One line ends it: `window frames window=Trainer seconds=3.0 frames=150 long=1 worst_ms=120.0 addons_ms=382.0`.
  - `addons_ms` and `top` are the long frame's own (docs/game.md).
  - Work in the frame before can still cause a long frame. Read the lines around it before calling it the game's.
  - A slow window with no long frame waited on the server.
- The `zone` line gives IDs first (uiMapID, explored area IDs), then names. Inside an instance it adds `instance_type` and `instance_id` (MINOR 109).
  - A dungeon has no map on this client (Recipe Vacuum, Mac log 2026-11-28, Shadowfang Keep, 153 loot windows with no map).
- Each d-pad release writes one `pad move` line in every working log, built by `lib:PadMove`.
  - The hook only calls `lib:PadMove`, so the newest copy's line reaches a hook any copy at MINOR 126 or later made.
  - A hook a released copy made writes its own line inline.
  - `dir` and `to` are always there. `recipe`, `cursor` and `tainted_by` only when set.
  - A missing one means no recipe and a clean cursor.
- `/boltgrip log [all|clear]` acts on every module that started a log, one section per module.
  - Help lists it only once a log has started.

## Sharing

- Use the kit's share for a module that shares. Never a transport of its own ([sharing.md](sharing.md)).
- The module owns the row shape, validation against game data, the merge and the two layers.
- Keep the found and shared layers apart.
- Log both directions of every step under events starting `share `.
- A tester build keeps only the share lines the kit lists (sharing.md, "Logging").

## Options

- Build every options page from data with `lib:BuildOptions(module, db, sections)`, then `lib:RegisterCommands` and `lib:FinishModule`.
- Controls, wording, order, defaults and validation are in [options.md](options.md). Conformance checks what it lists under "Checks".
- Never build rows in a module. Every row is one of Blizzard's own controls ("Gamepad UI").
- Ship no XML in the library.
  - Every addon defines a named template in an embedded library again, and the client warns on the second (in game, 2026-11-25).

Sections.

- Keep one section order on every page.
- Give each section `place = "lead" | "sources" | "features" | "blizzard" | "working"` (the kit).
  0. The lead block. No heading. The keys and switches that act on the whole module (options.md, "Headings").
  1. Sources. The source choice, headed "<what> Sources", with sharing under it.
  2. The module's own features.
  3. Sections Blizzard names, titled with its page titles (`COMBAT_LABEL`, `AUDIO_LABEL`), in its page order (`CUSTOM_GAMEPLAY_SETTINGS_ORDER`).
  4. The kit's Commands, added by `lib:FinishModule`. `help` and development commands get no row.
  5. A working build's own section, last of all, inside `--@debug@`. A tester build refuses it.
- `BuildOptions` errors on a section without a place, a second lead block, a heading on the lead block, a section elsewhere without one, a sources section that does not start with its source choice, or a working section in a tester build.
- Write sections as `sections = { { heading = text, rows = { row, ... } }, ... }`.
- Give a row a `note` or a headed section a `tooltip` as needed.
- Values live in `db[key]`. The setting is named `<addon>_<key>`.

Rows.

- `{ kind = "checkbox", key, label, tooltip, default, onChange, under = key of the checkbox it is indented under }`
- `{ kind = "choice", key, label, tooltip, default = a value, values = { { value, label, description }, ... }, onChange, under }`
- `{ kind = "keybinding", binding = the Bindings.xml name }`
- A `choice` is Blizzard's slider with a name at each stop (conformance checks row kinds).
  - Its saved value is the option's `value`.
  - A saved value no option has reads as the default.
- A note is the tooltip's last line (conformance).
  - A command's note goes in its Run button's tooltip.
  - A key binding row takes none.
- Keep a command's description to 60 characters, with its arguments in `usage` (conformance).

Sources and sharing.

- Get a `choice` row's source values from `lib:SourceChoices(spec)`. Self Found and Friends (`lib.SOURCE_LEVEL` 1 and 2), and both share (decision 0126). `BuildOptions` refuses source choices made elsewhere.
  - `spec.self` takes the module's whole sentence ("Tracks only recipes you see for yourself.").
  - Use whole sentences. Word order changes around a slot in other languages.
  - Set `spec.friends = true` when the module shares. The kit words it ("Also tracks what your party, guild and friends find.").
  - Set `spec.openings = false` to leave out the "Short range." / "Medium range." openings (Tackletron).
- `lib:SourceRows(module, options, spec)` makes the first row of a sources section.
  - The level (`sourceLevel`, default Friends where offered).
  - Its tooltip ends with `shareTooltip` and `shareNote`, the one place the page says finds are sent.
  - While the player's chat is unavailable the share does not connect. The level row keeps its steps and says why ([decision 0107](decisions/0107-sharing-waits-while-chat-is-unavailable.md)).
  - `spec` adds `label` ("Track <things> From"), `shareTooltip`, `shareNote` and `onChange`.
  - A saved level the module does not offer becomes the nearest below that it does.
  - Own finds are sent and friends' finds taken in at every level ([decision 0126](decisions/0126-finds-are-always-shared-and-the-level-sets-what-shows.md), MINOR 145). An old "off" in a save is not read.
  - Friends' finds show at Friends and above (`lib.TakesFriends(options)`). Ask it before listing, marking or announcing one, never before merging.
- A module whose finds have no levels has no row for them. Its README says they are sent.

Commands.

- `lib:RegisterCommands` takes entries `{ action, usage, description, run, troubleshooting, label, button }` (options.md, "Toolkit page").
- Troubleshooting entries show in chat help under their own heading, never on the page. A tester build leaves them out.
- The kit adds the `{ action = "" }` entry that opens the options, and `help`.
- The kit takes the slash word from `NewModule`.
- Each module answers to `/boltgrip <module>` and `/<module>`. Use full names, since slash clashes resolve unpredictably.

## Working build

Logging.

- Log only through `lib:Trace(module, "event", key, value, ...)`.
- `Log` and `LogAll` are the core's. Conformance fails a module calling them (decision 0074).
- The kit builds every log line (`lib.LogLine`) as [logfmt](https://brandur.org/logfmt) (conformance).
  - Make the event a literal of one to three lowercase words.
  - Give facts as key, value pairs, each key a string literal.
  - The kit writes snake_case keys and `-` for nil.
  - It writes a float or any `ms` key to one decimal.
  - It quotes a value with a space, quote or `=`.
  - Make IDs keys (`id=171`, `npc=5392`).
  - Use `ms=`, `frames=` or `_s` keys for times.
  - Write no sentences and no per-row lines. Write one summary line per build or pass (`list shown id=171 rows=16 groups=2 ms=1.4 frames=1`).
  - Log from a development tool only when its button is pressed.
  - One exception is one layout record per session for each view a module names, in the working build.
- List each key `lib:SayOnce` uses.
- Register a module's own once-ever flags with `lib:RememberOnce(module, db, key)`.
- The toolkit page's "Once-Only Lines" (Reset) clears them.
- Send a working-build line in chat through `lib:Debug`, in `GRAY_FONT_COLOR` with a `[Debug]` tag. Releases print none.

Debug blocks.

- Code between `--@debug@` and `--@end-debug@` exists in a checkout and in a tagged build ("Tester build").
- The release workflow renames the markers out of the BigWigs packager's reach.
- Keep development commands, captures and timing there.
- Read no development-only global from feature code.
- `tests/module-check.sh` drops the marked blocks, so the specs also run on code without them.
- Make every file compile without them.

Releases and commands.

- Release a module from a tag through `.github/workflows/module-release.yml`.
- A tag with "beta" in it is a beta on GitHub and CurseForge (decision 0099).
- List commands for a player reporting a problem in chat help only.
- Make a development command print one or two lines and log the detail.
- Remove a development command once its question is answered.

Timings.

- Report a timing one way, with `lib:TimeMs` or `lib:Time`. They sum per name into the `timing` lines at logout.
- A budget that decides when work yields is not a timing to report. Neither is a number on a status line.
- Write no function only to time another.
- Never wrap another file's function to time or log it. Replacing a callback Blizzard's secure code calls taints.

Traces.

- Treat a trace that answers an in-game question as temporary.
- Name each once in `Troubleshooting.lua` as `-- question <event>: <the question it answers>` (conformance).
- Conformance fails an entry no `Trace` writes.
- Conformance fails a listed `Trace` outside a debug block that neither `module.testerKeep` nor `module.releaseKeep` keeps.

Test copies.

- Label a test copy by its commit and copy second (conformance). The TOC version becomes `<short>[+]@SS <full hash> <UTC time>`.
  - `+` marks uncommitted work. The copy keeps it as a snapshot commit under `refs/deck/`.
  - Use no build counter.
- Copy a test build with `scripts/deploy-deck` for the Deck and `scripts/deploy-mac` for the Mac, the skeleton's one-line scripts. Both run the kit's shared copy, `tests/deploy.sh`.
- Copy into the Mac's `AddOns` folder, never link a checkout there (decision 0133). `deploy-mac` refuses a link.
- Releases take the tag through `@project-version@`.
- Name the test device outside every repository (the scripts).
  - `tests/deploy.sh` and `tools/deck-pull.sh` read the environment, or the file `JBT_DECK_CONFIG` names (default `~/.config/jig-boltgrip-toolkit/deck.env`).
  - `JBT_DECK_HOST` is the ssh host.
  - `JBT_DECK_ADDONS` is the game's `Interface/AddOns` folder.
  - `JBT_DECK_SAVED` is the account's `SavedVariables` folder.
  - `JBT_MAC_ADDONS` is the Mac's `AddOns` folder, by default the Forever client's.
- Read the Deck's logs on the Mac. Do not log in to the Deck for a log.
  - `tools/deck-pull.sh` copies every module's saved file, `taint.log`, the game's `Screenshots` and the Deck's Steam captures in one login.
  - Screenshots on the Deck are Steam captures (Steam + R1), not the game's binding. "Capped" means a Steam capture. Set `JBT_DECK_STEAM_SHOTS` to the game's folder under `.local/share/Steam/userdata/<steam id>/760/remote/`. The captures land in `game/<app id>/screenshots/`.
  - List a test's captures with `tools/captures.sh deck|mac <Module>`. It names each capture since the last mark, the session it fell in and its full path.
  - Open captures only for a test reported to the session. Read every one from that test's sessions before answering, then run the `--mark` line the listing ends with.
  - Open none taken for another module's test or with no test reported, and run the `--mark` line.
  - The Deck keeps a copy of each save until it is pulled, the newest 200 (`tools/deck-keep.sh`, decision 0120). The pull collects them all, so several reloads between two pulls lose nothing.
  - Run it when asked, or once a session on the Deck is over. The game may be running. It saves its logs only at logout and reload, so never poll.
  - Read `~/.local/share/jig-boltgrip-toolkit/deck/logs/<Module>.log`. Every line carries its date. Lines the game has dropped since stay.
  - A line dated `0000-00-00` came before the first dated line. Its day is not known.
  - A `-- gap` line marks lines the game dropped before they were copied.
  - The folder holds character names. Keep it out of every repository.
  - Copy a build to the Deck when asked, with the game running or not. A reload loads it. A new addon's folder needs the game restarted.
- Smoke-test each Deck copy before relying on it ([game.md](game.md), "Gamepad UI at a glance").
  - Enable only that module, then open the game menu and AddOns by pad, close them, open and close the bags, and open the radial.
  - Reload, run `tools/deck-pull.sh`, then `tools/deck-smoke.sh <Module> <commit>`.
  - Exit 0 passes, 1 is a refusal to fix before anything else, and 2 gives no verdict, so run the path again.
- Type a module's development commands in chat. `/<module> help` lists them.
  - On the Deck that is the on-screen keyboard.
  - The toolkit page keeps Working Log and Once-Only Lines.
- A working build names itself in the top-left corner, `jbg<MINOR> / <short>.<token> / ...` (`jbg57 / rv.a81c4ef@08`). Releases never show it (the kit).
- Start a working build's log through `ns.StartWorkingLog`.
  - Define it in `Troubleshooting.lua`.
  - Call it from `Core.lua` after `ns.InitSettings`.

## Game settings

- Change a game setting only as a temporary value (`C_CVar.SetTempCVar`). Removing the addon leaves the player's settings as they were.
- Hold it with `lib:HoldCVar(module, name, value)` and let go with `lib:ReleaseCVar(module, name)` (MINOR 145, [decision 0127](decisions/0127-modules-hold-a-temporary-cvar-together.md)). The client keeps one temporary value for all addons.
  - `HoldCVar` returns the value before this call raised it, else nil.
  - The highest demand wins, and the value goes with the last holder. Ask again whenever it is needed; that puts back a removed one.
  - The kit waits out a fight for a secure CVar and holds nothing on the gamepad interface.
  - A setting where the lower value is wanted is the module's own to set and remove.
  - Write the player's own value back only where Blizzard's options panel saved over it ([game.md](game.md), "Temporary CVars").
- Say what changed in one voiced line the first time a module changes something the player did not set, once ever. Use `lib:SayOnce(module, db, key, line, ...)`.

## Tester build

- A tester build is a working build handed to other players. Every beta and release is one.
- The release workflow stamps the copy's TOC with `## X-Toolkit-Build: tester` and keeps the debug blocks (the kit's specs).
- It changes no setting, logs no d-pad, counts no events, shows no corner label or working rows, and has no switch.

Beta or release.

- The TOC's `Version`, the tag the packager filled in, decides it (`work.IsRelease`).
  - A tag holding `alpha` or `beta`, in any case, is a beta.
  - Any other, a missing one included, is a release.
  - A numeric pre-release part (`1.0.0-1`) or a fourth number (`1.2.3.4`) without either word is a release.
  - This is the rule the release publishes by. `module-release.yml` runs the BigWigs packager, whose `release.sh` sets `file_type` to alpha or beta for a tag holding either word.
  - The tester stamp is the gate, so a working build's stamp is never read as either.
- A release keeps less than a beta, never something a beta lacks.

What a beta keeps.

- `testerKeep`, `testerWatch`, `testerFacts` and the timings at logout.
- Everything a release keeps, `releaseKeep` and `releaseWatch` included.
- In its log, the kit's session, device, performance and handler-error lines, the share lines the kit lists (sharing.md, "Logging"), and the module's lines named in `module.testerKeep` and `module.releaseKeep`.
- At most 4,000 lines.
- It runs only the `StartLog` handlers for events in `module.testerWatch` and `module.releaseWatch`.

What a release keeps.

- Only the kit's own lines.
  - Session (the run's start), device, `character`, `state`, `cpu`, `memory`, `perf session`, `input`.
  - Its own errors and blocks, `saved held`, `saved repaired`.
  - The share's `session`, failure, `connected`, `chat`, `restrictions`, `prefixes`, `validation` and `validated` lines, and the first of each refusal reason (sharing.md, "Logging").
- Only the module's lines in `module.releaseKeep`. Absent, it adds nothing.
- Only the `StartLog` handlers for events in `module.releaseWatch`.
- `releaseKeep` and `releaseWatch` have the same shapes as the tester pair.
- No `testerFacts` and no timings.

Rules.

- Add a line to `testerKeep` or `releaseKeep` only for a question someone will answer with it.
- Before reading anything only for a log line, ask `lib:Keeps(module, event)` (MINOR 145).
- `devLogKind` records which kind of build wrote the log. A beta empties a working build's, a release empties a beta's too (MINOR 145).
- Write the player's characters `me-1`, `me-2` and other players `peer-1`, for that session only.
  - Keep only the toolkit's own frames in an error line, with the player's name taken out.
  - Other names inside free error text cannot be known.
  - Keep a character's number in its own saved table (`Character`). The account's file holds no character ID.
  - Mark data by that number, never a GUID.
  - Write another player's name only under the key `name` or `target`.
  - Never list free game text (an error message, a macro) in `testerKeep` or `releaseKeep`.
- The session line says class, race and level (`CharacterFacts`).
- A `character` line gives level and profession ranks once the world has loaded, and when they change.
- Nothing leaves the player's disk until they send the file.
- End the README's player part with "Bugs, Suggestions?", two lines and nothing else.
  - "Open an issue on GitHub and attach your log.", GitHub linking the module's issues.
  - The file's path on its own line.
- Ship no development commands. `RegisterCommands` leaves out every `troubleshooting` entry. `/boltgrip log` stays.
- Name what a report needs with `module.state` (a function returning key, value pairs) and `module.stateCVars`.
  - The kit writes one `state` line when the world loads and after a fault, when it differs, in every build.
- Ask for `place` (map, areas and zone) and `position` with `module.testerFacts`.
- Say where the player stands only through `lib:Place(module)`.
  - The `zone` line is held and written only just before the module's next line, an `input` line included. Lines stay in time order.
  - A zone held at logout is dropped (`core:DropContext`). A zone change with nothing after it writes nothing (`core:LogContext`).

## Versions

The kit is three files (the load-order, split and wire specs).

- `JigBoltgripToolkit.lua` is the core. It holds what can exist once per session.
  - The registry, the toolkit page, `/boltgrip`, the copy window, the log's storage and views, the fault listeners, the corner label.
  - It follows LibStub. The major is in the name (`JigBoltgripToolkit-2.0`), `MINOR` rises with every change, and the highest copy runs.
- `Work.lua` holds everything a module calls.
  - Each addon loads it into its own namespace, where it sets `ns.toolkit`.
  - Another addon's copy never replaces it.
- `Share.lua` holds sharing ([sharing.md](sharing.md)). Only a module that shares loads it, after `Work.lua`, into the same namespace.
  - Every module embeds it, so the embedded kit is the same everywhere.
  - Left out of the TOC it saves about 146 KB of memory, measured on PUC Lua 5.1 outside the game.
- Never remove a core call or change what it takes or returns. Make new behavior a new call.
- Make a new major only as the last resort.
- List every core call in `tests/public-api.txt`.
  - The load-order spec fails on a listed call gone, a declared call unlisted, or `Work.lua` or `Share.lua` calling an unlisted one.
- Treat the fields the core reads on a module's record as promised. `addon`, `title`, `short`, `workingSection`, `tester`, `once`, `state`, `stateCVars`.
- Treat the fields it writes as promised. `category`, `layout`.
- Make a new need a new field.
- Never rename or reshape saved-table fields both generations share. `devLog`, `devLogRun`, `onceKeys`, `exchange`, `characters`, `setAside`.
- List each kit commit a release has put in players' hands in `tests/released.txt`.
  - The load-order spec loads each beside the current kit, in both orders.
  - The wire spec checks a released share on other prefixes and the current one take nothing from each other.
  - It holds a released share on the same prefixes to the same wire-format source.
- Send no second module's first release out on the 1.0 kit.
- Send Recipe Vacuum's next beta before any other module's first release.

Known gap, mixed generations.

- An addon on `JigBoltgripToolkit-1.0` (MINOR 110) beside one on the 2.0 core.
- Reaches a tester with Recipe Vacuum v0.1.0-beta.2 and a newer module.
- Shows two "Jig Boltgrip's Toolkit" options entries.
- `/boltgrip` reaches only the generation loaded last.
- A working build writes a fault twice.
- Ends when the older addon updates. No shim stands in for 1.0.

## Repository

### Name

- Capitalize each word of the title ("Recipe Vacuum").
- Write a coined word as one word with one capital ("Tackletron").
- Name the folder, the TOC file and the repository for the title's letters and digits, starting with a letter (`RecipeVacuum`, `GrabOMatic` for "Grab-o-Matic").
- `tools/new-module.sh` refuses an addon name that differs.

### Root files

Conformance checks these.

- Name the TOC file for the title's letters and digits. Only the case may differ.
- Keep `README.md`, `AGENTS.md`, a one-line `CLAUDE.md`, `LICENSE`, `.pkgmeta`, `.luacheckrc`, `.busted`, `.gitignore` and `.editorconfig`.
- Keep `scripts/check`, `scripts/deploy-deck`, `scripts/deploy-mac`, `.githooks/pre-push` and `.github/workflows/ci.yml`.
- Put every other document in lowercase `docs/`.
- Open `AGENTS.md` with the kit's opening, then rules, file layout and a table of the docs.
- Ship `Libs/Ace3-LICENSE.txt` with embedded Ace3.
- Keep only the kit's shared files in the embedded tests folder.
- Embed the kit's three files unchanged ([setup.md](setup.md)).
- Raise `MINOR` on a core change. Every module then takes the same files.
  - Run `tools/sync-modules.sh` after a kit merge. It copies the three files, the shared `tests/` files and the opening into each module, points its workflows at the kit's commit, then runs its `scripts/check`.
  - `--dry-run` lists what differs, with each module's kit `MINOR`, workflow pin and newest released kit.
  - Call the kit's workflows at the one commit the sync writes. Every module shares it.

### License

- GPL-3.0, in `LICENSE` alone (decision 0113).
- Add no terms, no License section and no notice in source files.

### Release

The release workflow's first step checks these.

- Keep `CHANGELOG.md`, and set `manual-changelog` in `.pkgmeta`.
- Call the kit's `module-release.yml` from `.github/workflows/release.yml`.
- Set `X-Curse-Project-ID` in the TOC.
- Embed the kit's three files as they are at the commit `release.yml` calls. The release fails otherwise.

### Changelog

- Write it for players.
- Write one line per thing a player sees or feels.
- Leave out a change no player sees or feels, such as a refactor, a test or a doc.
- Start with the verb. One idea, no period, no semicolons (conformance checks the period).
- Keep the game's words and the addon's terms.
- Join only lines that share one verb and one place.
- Name what the player saw in a fix, not its cause.
- Head a release `## vX.Y.Z (YYYY-MM-DD)`, then `### Added`, `### Changed`, `### Fixed`.
- Leave out an empty group.

### README

Conformance checks Install and the toolkit link. Review checks the rest.

- Copy `tests/readme-template.md`. Change only its placeholders.
- Make it the module's one player page. Keep no `docs/using.md`.
- Open the brief description with a question about the chore.
- Follow it with one sentence naming the module and what the character gains.
- Tell the story as Jig, in the first person (decision 0112).
- Give the story three beats. A chore wasted his time, he built something, and it frees him.
- Start the story from a rough line, and trade drafts until one is approved (`module-voice`, "Jig's story"). After that, fix only grammar.
- Change only what was shown and approved. Never add a section.
- Rewrite Features and Settings whole. Never append.
- Write each Features and Settings bullet as a fragment with no period (conformance).
- Name an option in bold, then say what it does, with no colon between (conformance).
- Name each option by its label.

### TOC

Conformance checks these.

- Set `Title`, `Notes`, `Author`, `Version: @project-version@` and `X-License: GPL-3.0`.
- Use the brief description as `Notes`, word for word.
- Set `Category: Jig Boltgrip's Toolkit`.
- Set `AddonCompartmentFunc: JigBoltgripToolkit_OnAddonCompartmentClick`, `AddonCompartmentFuncOnEnter: JigBoltgripToolkit_OnAddonCompartmentEnter` and `AddonCompartmentFuncOnLeave: JigBoltgripToolkit_OnAddonCompartmentLeave`. The sync writes them. A press opens the module's options out of combat.
- Point `IconTexture` at a Blizzard icon (`Interface\Icons\...`), or at `Interface\AddOns\<Module>\Art\Icon`.
- Ship the module's own icon as `.tga`, `.blp` or `.png`.
- Make the icon read at 20 and 16 px (`AddonList.lua`, `AddonCompartment.lua`). Judge it in game.

### Logo

- Build it with `tools/logo/logo.py` ([assets.md](assets.md)).
- Keep `logo.png`, `logo-1200.png` and `logo-ink.png` in `docs/`.
- Ship `Art/Icon.tga`.

### Page images

Review checks these.

- Keep at most six in `docs/media/`, named in page order (`1-...png`).
- Make 1 and 2 the main view with a mouse, then on a gamepad, same framing.
- Make 3 the choice a new player makes first, when the module asks for one. Otherwise number the next images from 3.
- Add up to three more, one per thing the module does, showing the result.
- Never show an options page.
- Crop to the module's own windows.
- Show no character's name, other player or other addon.
- Show only the module's lines in a chat image.
- Tile up to four into `main.png`, in the order a player meets them, no two alike.
- Build `main.png` with `tools/media/composite.py`.

### Project page

- Use the brief description as the summary, word for word.
- Use the README as the description, from the brief description to its last line, "Part of Jig Boltgrip's Toolkit", word for word.
- Leave the badges, the images and Install out of the description.
- Print both from the release tag's README with `tools/curseforge-page.lua`, and paste them at each release.
- Paste the description in the editor's Markdown mode and save. That save breaks the path of the saved file, and doubling its backslash does not help.
  - Switch to WYSIWYG, replace the text of the path with `_forever_\WTF\Account\<account>\SavedVariables\<Module>.lua`, keep it as code, and save again.
  - Reload the editor and check that the path reads `Account\<account>\`, not `Account&lt;account&gt;\`. The public page can lag by several minutes.
- Upload `main.png` and the numbered images to the gallery by hand.
  - Order them `main.png` first, then 1, 2, 3 as in the README.
  - Star `main.png` and the images that show the module's main use. A star puts an image in the slideshow above the description.
  - Leave the extras, such as a chat line, unstarred.
- Create the module's GitHub repository before its CurseForge project, so the README's issue link works.
- Give every project the same settings.
  - Choose the module's own main category and the Addons class, allow comments and keep the project listed.
  - Set the license to GNU General Public License version 3 (GPLv3) and allow distribution to 3rd parties.
  - Set the donation method to PayPal with the address the other projects use, and keep that address out of every repository.
  - Set Source to GitHub with `https://github.com/seriouslysean/<Repo>`, on the legacy site's Source settings page.
  - Set the issue tracker to External with `https://github.com/seriouslysean/<Repo>/issues`, on the legacy site's Issues settings page.

### Docs

Conformance checks the set. Review checks the rest.

- Put this addon's rules and choices in `design.md`, each with its test or measurement in the same bullet.
- Put saved data and the wire in `data.md`, and nothing else.
- Put the chat voice in `voice.md`.
- Put setup, checks, tools and release in `dev.md`.
- Give `dev.md` a "Development commands" section. It says `/<module> help` lists them, then the log's commands. It does not list them.
- Put game facts in the kit's `game.md`. Keep no `client-notes.md`.
- Say how things are now. Write no to-do, "remove once" or "until".
- Put pending work on its issue.
- Keep no "Temporary code" section.
- Aim for 2,500 words in design, 2,500 in data, 1,000 in dev and 700 in voice.
- Go over a size rather than write a line a newcomer cannot read.
- Before a cut, list every unknown, known gap and taint finding. Keep each or record its cut.
- Never cut a taint finding.

### Files

Review checks these, except where named.

- Give the execute bit only to scripts (`tests/check-steps.sh` checks it).
- Give every tracked file a reader. A reader is the game, the packager, a check, a named tool or a doc that links it.
- Give every tool under `tools/` a line in `dev.md` (conformance checks it).
- Exclude `AGENTS.md`, `CLAUDE.md`, `docs`, `scripts`, `tests`, `tools` and `Libs/JigBoltgripToolkit/tests` from the package in `.pkgmeta`, whether or not the module has them yet.
- Add any other path there only when it exists.
- Never commit working notes. Keep them out through `.git/info/exclude`.
- List the tracked files before a first push.
- Put decisions in the kit's `docs/decisions`.

# Part 4. Quality bar

Check every line before a release. Parts 1 to 3 hold too. These lines add what they do not say.

## Fits the game

- [ ] Every frame, control, icon, font, color and label is Blizzard's own, or is listed as custom with its reason.
- [ ] Nothing native is replaced or restyled.
- [ ] Wording and capitalization follow Blizzard's.
- [ ] The options page follows [options.md](options.md), with allowed controls only and its rules for labels, headings, tooltips and notes.
- [ ] Nothing changes in normal chat.
- [ ] Color is never the only signal, at least while Blizzard's colorblind mode is on, except where Blizzard's own control uses color alone.

## Every way to play

- [ ] Every feature works with mouse and keyboard and with a gamepad.
- [ ] Nothing is reachable only one way.
- [ ] Both were checked in game, mouse and keyboard on a desktop and a gamepad on the Steam Deck.
- [ ] The options page passed options.md, "Validating a page".
- [ ] A module's panel in or beside a Blizzard gamepad window does what the window's own frames do, seen on a gamepad.
  - [ ] The cursor starts on a sensible button, and again when it enters the module's frames.
  - [ ] A row is one stop.
  - [ ] Leaving a list and returning lands on the row left.
  - [ ] The right stick scrolls the list in focus and hands back to Blizzard's when the cursor leaves it.
  - [ ] The focus glow matches the window's, and the stick icon shows on the bar being scrolled.
  - [ ] A selects and the d-pad only moves.
  - [ ] B and the hint bar act on the module's frames as on the window's own. Any difference is recorded.
  - [ ] When the focused button disappears, the cursor lands on one still there.
  - [ ] Nothing is set or cleared in combat.
- Blizzard's code for that panel is `Blizzard_GamepadSmartNavigation/SmartNavigation.lua` and `Utility.lua`, `Blizzard_GamepadSharedUtility/FrameControlsManager.lua` and `Blizzard_SharedXMLBase/FocusEffects.lua`.
- A measured account is in Recipe Vacuum's `docs/design.md`, "Entering the panel", "Focus glow".

## Does one job

- [ ] A player can say its one purpose in a sentence.
- [ ] Every option, dependency, command and thing on screen can say what needs it.
- [ ] No setting exists for a taste few will change.
- [ ] Nothing makes a Blizzard window busier than it has to be.
- [ ] It stores only what a feature reads.

## Quiet

- [ ] It speaks only when it did something the player wants to know or needs a setting changed, in one line.
- [ ] Every line that is not required can be turned off ("Delivery").
- [ ] No window opens by itself.
- [ ] Diagnostics go to a log, not to chat.
- [ ] Development commands and traces go once their question is answered. A tagged build keeps the rest as a tester build ("Tester build").

## Correct and honest

- [ ] Everything is identified by ID. Nothing depends on English text.
- [ ] What is not known shows as unknown, under the game's own word. Nothing is guessed.
- [ ] Facts are read only from loaded data. Nothing is saved from data that may be incomplete.
- [ ] Shipped data is generated, never hand-edited.
- [ ] Edge cases are checked. Several of a thing, the not-yet state, the long name, the other faction, no data.

## Resilient

- [ ] Missing, late or bad data, and a game update, make it slower, never broken.
- [ ] Every loop is bounded.
- [ ] It decides before acting, and never hides what the game shows the player.

## Fast

- [ ] Speed is measured in the game, not judged from the code.
- [ ] No frame of the module's is over its bar (Part 3, "Performance") in a Deck session that used every feature.
- [ ] `tools/perf-deck 4 <Module>` passes.
- [ ] Login (its first 10 s) is measured and reported apart (decision 0003).
- [ ] Every cache has a named reason it refreshes.
- [ ] Per-row and per-redraw work is cached or done only for what is on screen.

## Voiced lines

- [ ] Each line has one action and exact facts, and never explains what the addon will do.
- [ ] Settings and tooltips are in Blizzard's wording, not in the voice.

## Proven

- [ ] `scripts/check` passes.
- [ ] Everything has been seen working in the game. What has not is reported as untested.
- [ ] Before any Deck copy, `scripts/check` and the layout diff pass, and the last frame-time table has no frame of the module's over its bar.
- [ ] No new control type goes out without a clean Deck pass.
- [ ] A bug reported twice gets a test at its cause before the next copy (decision 0071).
- [ ] Before a release the code audit ran (`module-review`, "Code audit"), each fix in its own commit.

## Kept in order

- [ ] Nothing private is in the repository.

## How it was built

- [ ] Design questions were talked through before anything was built.
- [ ] Small requests got small changes. What was approved was left alone.
- [ ] The tester's part of each test was short. The addon collects its own data.
- [ ] A current, ordered list of what was needed from the tester was kept.
- [ ] Nothing was released without approval.

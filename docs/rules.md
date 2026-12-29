# Rules

How every Jig Boltgrip's Toolkit addon is written, ending with the checklist before a release.

- Review checks every rule.
- A rule's other check is named in parentheses.
- A module's `AGENTS.md` adds only what is its own and links here.
- See [Recipe Vacuum](https://github.com/seriouslysean/RecipeVacuum) and [Tackletron](https://github.com/seriouslysean/Tackletron) for worked examples.

# Part 1. Ethos

These addons are physical devices that Jig, a gnome engineer and warrior, builds to make life better for himself and his friends. They exist in the game's world, so each one looks, works and speaks like something from vanilla.

These outrank everything below. The first five outrank the rest.

1. Help the player use what they earn by playing, and never hand it to them.
   - Pick, suggest or equip only an item the character can use now, its level and skill included.
   - Showing an item the character cannot use yet as information, as a recipe or drop list does, is allowed.
2. Assume the game knows, and try every way to ask it before shipping a list.
3. Fit WoW (conformance).
   - Use Blizzard's templates, atlases, fonts, colors, global strings, enums and APIs.
   - Build on Forever's own frames.
   - Build for Forever only, and write no code, test or review finding for a case only another WoW client has. Blizzard's source holds shared code for other clients, so a function or event in it does not prove that a case happens in Forever. A matchmade dungeon group is one such case.
   - Ask first when the source does not settle whether a case happens.
   - Match the game over standing out.
4. Stay consistent (the kit, conformance).
   - Follow the shared way the kit holds.
5. Be clear (conformance).
   - Say one thing plainly in every label, line and doc.
6. Do one job the game leaves undone, and do it well (quality bar).
   - Add to the game's own windows, and never replace them.
   - Leave anything else out, or make it its own module.
7. Keep it simple.
   - Build the smallest version that does the job.
   - Keep one place for each thing.
   - Put data in tables instead of branches once a table has more than one reader or more than a few entries.
   - Duplicate only for a measured hot path, and ask first.
   - Share only code with the same semantics.
   - Move a helper to the kit when two or more modules need it.
   - Add no parameter nobody passes.
   - Keep a one-caller helper only when its name carries an idea or it is part of a module's interface.
8. Work from data.
   - Drive behavior from tables and the game's data.
   - Treat a reading of the source or a simulation as a prediction, and ask the game where it can be asked.
   - Test a "likely" before it decides what ships.
   - Ask the game first and shipped data second.
   - Log what the game gives in a working build before shipping data to fill a gap, and keep logging it so shipped data never hides it.
   - Ship only what the game leaves out, and cut an entry once the log shows the game gives it.
9. Write as one author (conformance, luacheck).
   - Write each job one way.
   - Give parts the same shape only where their jobs are alike, and add no field or twin method for symmetry.
   - Write docs, decision records and comments in the imperative, in one voice, with no person words.
   - Name the player, the module or the game where a person word would go, except in a README's quoted lines, such as the story Jig tells.
   - Never say or quote who decided.
10. Follow the game's patterns (conformance).
    - Follow Blizzard's own code by default, which needs no citation.
    - Take other evidence from game data and in-game tests.
    - Mark a value or pattern copied from Blizzard's source once, with its file and no line number, because lines move with each client.
    - Cite `file:line` only in [game.md](game.md) and [options.md](options.md), which name the commit their lines were read at, and in a decision, which has a date.
    - Never name another addon as a source, model or comparison (conformance).
    - Name embedded libraries with their licenses, development tools, game-data sites and run-time compatibility checks freely.
    - Cite an outside data source where its numbers are used, in the data tool, the generated file's header or the docs, never in a code comment.
    - Build nothing custom without a real need, and use Blizzard's form (Part 3) wherever it works on this client.
    - Get a measured reason and the maintainer's approval before building on a departure, and never count another addon doing it as the reason.
    - Record each departure under "Departs from Blizzard" in the module's `docs/design.md`, with Blizzard's way, the module's way, the measurement with build and device, the approval date and what would let the module return.
11. Stay quiet (conformance, quality bar).
    - Speak only when the module did something the player wants to know or needs a setting changed, and say it in one line.
    - Speak only to the device's own player, and never send visible chat to other people for them. The kit's sharing uses addon messages, which no chat window shows.
    - Use plain game words and the machine voice (Part 3, "Voice").
12. Serve both inputs (quality bar).
    - Treat mouse and keyboard and gamepad as first-class.
    - Never break the controller.
    - Make only an extra beside the main feature mouse and keyboard only, and keep it out of the controller's way.
    - Add no minimap button, because the game's addon menu holds each module's one entry.
    - Check each feature in game on one device before a release.
    - Check it on the other device too only when its keys or buttons, its Blizzard window or the module's code differ there.
13. Put Self Found and friends first.
    - Know only what the character could know.
    - Put the player's own finds first and what friends, guild or group told them second, kept apart.
    - Make public data, such as included tables and outside databases, opt-in.
    - Default the source choice to Friends where the module shares, else Self Found.
    - Ship data on by default only where the game tells the player something an addon cannot read and a decision record names it.
    - Keep to the four lists that ship on for everyone ([decision 0021](decisions/0021-built-in-data-self-found-first-with-named-exceptions.md)), which are Sparklescope 6000's chest list (its `docs/design.md`, "How each kind is recognized"), Tackletron's fishing level for the zone the player stands in, Buzzbuckle's quest drop list and Recipe Vacuum's trainer rank rows.
14. Test only known bugs (Part 2, "Tests").
15. Keep the why in docs (conformance for history words).
    - Put reasons, decisions and history in docs.
    - Give only the reason in a comment (Part 2, "Comments").
16. Guard only what is real.
    - Build no guard for a failure nobody has seen, and record it as a known risk with what would make it real.
    - Count a case other developers' shipped code handles as seen.
    - Never defer correctness, taint or conformance.
    - Delete a guard only when a caller you can point at makes the bad value impossible.
    - Keep a guard on a game function that may be absent, a value the client may hide or a second copy of the kit.
    - Keep a fallback whose value is data, such as `or 0` for a saved key.

## Look before designing

- List what Blizzard's equivalent does for the player, from its source, before building a surface, and hold the module's surface to that list.
- Look first at [Blizzard's UI source](https://github.com/Gethe/wow-ui-source/tree/forever) (`forever`), [Forever's strings](https://github.com/Ketho/BlizzardInterfaceResources/tree/forever) (`Resources/GlobalStrings/enUS.lua`) and the game.
- Then see how installed addons handle it, to learn what to test.
- Derive what is kept from Blizzard's source or an in-game test, and copy nothing.
- Clone and read the projects a survey covers, list what was read and report a thin survey as thin.
- Never count another project's volume of rules, tests or guards as evidence.
- Learn whether an approach works by building it on the real code path and deploying it, never with a stand-in behind a debug switch.

## Writing

These apply to every file a person reads, commit messages included.

1. Cut what no reader needs.
2. Write only what was asked, and propose an addition instead of adding it.
3. Write short, whole sentences in everyday words, one idea each.
4. Use the imperative for an instruction.
5. Use lists first, and a table only when it makes a difference.
6. Keep exact names, such as an API, a path, a game term or a number with its build and device.
7. State a fact once and link to it elsewhere.
8. Put history and rejected tries only in decision records.
9. Make each rule obey itself.

Format.

- Write short imperative bullets, two levels at most.
- Use basic markdown, which is headings, bullets, numbered lists, inline code and plain links.
- Never glue clauses with a colon or semicolon.
- Use the same plain form in every file.

Never cut a measurement, taint evidence, a known gap with who reaches it, a privacy disclosure or legal text.

Record an unknown only when all three hold, and remove it once settled.

- Being wrong would matter to a player.
- Nobody has seen it in game.
- A named action settles it.

Leave looks to a screenshot.

# Part 2. Lua

- Write Lua 5.1, as the client runs.
- Follow Blizzard's style (tabs, `PascalCase` functions, `UPPER_CASE` constants).
- Follow the [LuaRocks style guide](https://github.com/luarocks/lua-style-guide) where Blizzard's is silent.

## Comments

Conformance checks history words.

- Say only what the code cannot, such as why this and not the obvious thing, a measured number with its build and device, or a trap.
- Never say what the code does.
- Never write history, quotes, dates, review findings or who decided.
- Point to `docs/` at most once a function, where a reader needs the measurement behind a choice.
- Debug-only code, third-party libraries and tests are exempt.

## Tests

These follow community practice for WoW addons and Lua, because Blizzard publishes no standard.

1. Test only to prevent a specific, known bug.
   - Name the bug or the failure a player would see before adding a test, and extend a test that already fails on it.
   - Add none for a new function or option, moved code or coverage alone.
   - Never test in a module what the kit's own specs test.
2. Title a test with what it asserts.
3. Run tests under Lua 5.1 (the check script).
4. Use [busted](https://lunarmodules.github.io/busted/), found through a `.busted` file in the root.
5. Stand in for only the game calls the code makes (the kit's stand-ins, conformance).
   - A frame or region made without a template, of a type the client's docs give a widget system, answers only the documented widget methods (`tests/clientapi.lua`), and any other name is nil as in the client.
   - Any documented widget method passes on any such type, because neither the docs nor Blizzard's Lua say which systems a type inherits.
   - A frame made from a template answers any name, because a template adds methods the docs do not list.
6. Run the addon's real files and never re-implement them in a test.
7. Assert what a player or a saved file would see, never which internal calls were made, what a stand-in was told to answer or the code said again.
8. Test the files a player gets (the check script).
9. Never let a test skip itself, and fail the run on a missing input (the check script).
10. Prove each new test can fail by breaking the code, watching the test fail and restoring the code.
11. Treat offline tests as evidence, not proof, and confirm in the client before calling work done.
12. Never test offline what only the client decides, such as taint, combat lockdown, gamepad navigation, frame timing, load order or cost on the device.
    - Check those in game and record the result with build and device.
    - Put what the game or the Deck does in [game.md](game.md), and a module's choice in its `docs/design.md`.
13. Open a fixture by saying where it came from, such as a real saved file, a recorded payload or a made-up shape.
14. Set no target for coverage or test count, and build no stand-in for the whole client.
15. Remove a spec that guards no named bug, in the same change that touches what it tests.

## Code

- Open each file with `local addonName, ns = ...`.
- Keep globals to saved variables, slash commands and frames the game finds by name, and list them all in `.luacheckrc`.
- Name every path at the top of the file.
- Name every copied, measured or repeated number at the top of the file, except a one-off layout offset.
- Write each name once (conformance, except numeric IDs, handles and concept names).
  - Look the libraries up once in `Core.lua` and keep them on the namespace (`ns.toolkit`, `ns.L`).
  - Take the addon's name from the TOC (`local addonName = ...`), never a string.
  - Read saved variables in the one file that keeps them (`ns.db`).
  - Name a contract string, such as a message prefix or an export format, as a constant.
  - Name a numeric ID used in more than one file as a constant.
  - Keep one name for one concept across files.
- Hook only after Blizzard's code (`hooksecurefunc`, `ScrollUtil.AddInitializedFrameCallback`).
- Keep state for a Blizzard frame in a weak-keyed side table, and never set fields on its frames.
- Make the module record in `Core.lua` at file load with `ns.module = toolkit:NewModule(addonName, class, command)`.
  - Add no stand-in, wrapper or `if ns.module` guard, because `RegisterModule(addonName)` adopts the same table.
- Register settings and commands with `RegisterModule`, `RegisterCommands` and `FinishModule`.
- Drive chat help and the settings rows from one command table.
- Take events through `lib:EventFrame(module, handlers)`, and never create a listening frame or set `OnEvent` (conformance).
- Keep every chat line in `Voice.lua`, never inline.
- Set up `luacheck` to allow reads of WoW globals, report writes, skip embedded libraries with `exclude_files` and give `tests/` busted's globals (`std = "+busted"`).
- Lay files out as `Core.lua` (saved data, schema, migrations), `Voice.lua`, `Settings.lua`, `Troubleshooting.lua`, feature files, `Data/`, `tools/`, `tests/` and `docs/`.
- Build a new surface as Blizzard does, as in `Blizzard_Professions/Blizzard_ProfessionsCrafting.lua` (1,575 lines, 9 file-level locals, 49 methods on 5 mixins).
  - Make a mixin per part (`Mixin`, `CreateFromMixins`).
  - Put methods on the mixin and state on the frame (`self`).
  - Keep one part per file.
  - Move a file near Lua's limits (200 locals in a main chunk, 60 upvalues in a function) to mixins instead of regrouping its locals.
  - Treat restructuring an existing file as a designed change with an in-game pass on each input whose code it touches.
- Change nothing a reader relies on in a readability or tidiness change, such as a saved key, a wire field, a public kit function, player text or a callback another file holds.
- Prove the risk of a readability or tidiness change before calling it safe.
  - A comment-only change leaves the same code once a Lua-aware strip removes comments from both sides, compared token for token. Stripped bytecode still carries line numbers.
  - A debug-only change leaves the code a player runs identical.
  - Test anything else as a behavior change.

## Checks

- Run only the specs that cover a change while working on it.
- Run the quickest check that can prove a change wrong first, and prove a kit change in the kit or one module before every module takes it.
- Leave `scripts/check`, which runs every check, to the push. The pre-push hook and CI run it.
- Run `scripts/check` by hand only where no hook runs it.
- Keep no copy of the hook in a repository, because the machine's own pre-push hook runs `scripts/check` in every clone.
- Never skip the hook.
- Copy a build into the game's `AddOns` folder with `scripts/deploy-mac` or `scripts/deploy-deck`, never a link ([game.md](game.md), "Repository and CI").
- Give a new script its execute bit with `git update-index --chmod=+x`.
- Run the kit's shared steps from a module's `scripts/check` with `Libs/JigBoltgripToolkit/tests/module-check.sh`.
  - It checks Lua 5.1 syntax, ShellCheck, shfmt, the module's XML, file modes, luacheck, conformance, the options page as a player gets it and the specs.
- Print one `ok` or `FAIL` line per step with its seconds, and show a failure's output.
- Provision what a spec needs in `scripts/check`, such as Blizzard's UI source at a pinned commit or a saved file, and pass it as environment variables.
- Use a made-up fixture in `tests/fixtures` where a spec needs none of that.
- Name a module's workflow `CI`, in `.github/workflows/ci.yml` (conformance checks that the file is there), with one job, `test`.
- Give it the skeleton's `concurrency` lines, so `main` has one run at a time and keeps only the newest one waiting.
- Call the kit's `.github/workflows/module-ci.yml` at the full commit hash of the kit the module embeds (conformance).
- Run every check on PUC Lua 5.1, at home as in CI, built by `tools/setup-lua.sh`.
- Run a workflow change, and a module's first CI, with act on the local Podman before pushing.
- Lint the kit's workflows with actionlint in its `scripts/check`.
- Let Dependabot (`.github/dependabot.yml`) alone refresh the kit's actions pinned by commit, weekly.
- Give a module no Dependabot file, because its only actions are the kit's workflows and `tools/sync-modules.sh` moves that pin together with the kit files.
- Start a new module with `tools/new-module.sh`, which copies `skeleton/`, embeds the kit, LibStub and AceLocale and runs the check.
- Name specs `tests/*_spec.lua`.
- Wrap a spec's `it` and `setup` functions to set the client's globals on the real global table.
- Never let a stand-in share a value with the code under test, because a shared color once hid a bug until it showed in game.

## Pull requests

- Protect each repository's `main` with a ruleset that requires a pull request, CI's `test` passing, squash merges and no force push.
- Let only the repository's admin bypass it, and take that work straight to `main`.
- Put any other feature or issue work on a branch and bring it to `main` through a pull request.
- Merge once `scripts/check` passed in the push and CI is green on the head it tested.
- Take the kit into a module only from the kit's `main`.
- Hold a module's pull request until the kit's pull request merges, then copy `Libs/JigBoltgripToolkit` and its `tests/` from `main`.
- Do kit work in a git worktree, so the kit checkout beside the modules stays equal to `main` for their checks.
- Embed a kit branch only in a test build tried in game, and never push it.

## Conformance

- `tests/conformance.lua` runs every rule marked conformance on each addon's own files.
- It travels with `tests/stubs.lua` and `tests/clientapi.lua` in `Libs/JigBoltgripToolkit/tests/`, which packaging leaves out.
- Run it with `lua Libs/JigBoltgripToolkit/tests/conformance.lua .` on PUC Lua 5.1, with its `luac` beside it.
- It assumes a warrior, and `module-check.sh` runs it once more for each class the module's code names in quotes (`"DRUID"`). `JBT_CLASS=DRUID` runs one class alone.
- Only the plain run scans the addon's source, its docs and the embedded kit, because a class or a build changes none of them. The others check what the loaded addon does.
- A spell's name read with `C_Spell.GetSpellName` passes the rules on words and punctuation, and a name typed into the module's text does not.
- Keep runtime checks for what would break the page or the line, and never make style a load error for a player.

It also checks these.

- No call to a function only Blizzard's `Blizzard_Deprecated*` addons define (`tests/deprecated.lua`, built by `tools/deprecated.lua`).
- No call the client lacks, where the check can tell ([listing.lua](../tests/listing.lua) says how it reads a call).
  - A call passes when `tests/clientapi.lua` lists it, the addon or its libraries set it, Lua has it, or the same file tests that name's value anywhere.
  - `tools/client-api.lua` builds the list from Blizzard's UI source, and runs on each client update.
  - It does not see a method call, a function passed as an argument, a name in a string, or a native that neither Blizzard's docs nor its Lua names.
  - Declare a native the list lacks in `.luacheckrc`, one a line with what shows the client has it (`-- undocumented: <name>, <reason>`), and drop a declaration no call needs.
- No chat, options rows or working-build setup outside the kit.
- The banned controls and options text rules ([options.md](options.md), "Banned controls" and "Checks").
- No XML.
- No packager marker in a Lua file, and the TOC's `#@debug@` blocks closed in pairs.
- `Troubleshooting.lua` in the TOC's debug block, and every other file the TOC loads in the zip.
- The TOC's Interface is the client's, and its saved variables are the ones `LoadSaved` is given.
- Every call on `ns.toolkit` is one the kit has.
- The log starts in a working build, a beta and a release.
- A log call with a call or `...` as its last value is parenthesized.
- `Debug` takes a finished string.
- The embedded kit is the same three files as the toolkit's at the commit the module's workflows pin, and a newer kit on `main` is a notice, not a failure.
- The TOC loads the core, then `Work.lua`, then `Share.lua` only when the module calls `NewShare`, with ChatThrottleLib before it.
- No module file looks the kit up.
- `AGENTS.md` opens with `tests/agents-opening.md` as its first `##` section, word for word.
- Every field set on the module's namespace is read elsewhere in the module.
- Every key in `Locales/enUS.lua` is written as `L["key"]` in code, and a key built at run time says `-- run time: <where>` on its line.
- Every `L["text"]` in code is a key in `Locales/enUS.lua`.
- Every `read_globals` name in `.luacheckrc` appears in the module's Lua, tests or tools.
- No tracked file holds another addon's name.
- No line in docs or comments names who decided or holds a person word. A module may write "our" for its own frames and code against Blizzard's.

# Part 3. WoW addon standards

Built from Blizzard's UI Add-On policy, Forever's own interface code and in-game tests.

## Blizzard's form

Read Blizzard's way of doing a job before writing a pattern.

- Paths are under `Interface/AddOns/` in [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), `forever`, read at 2b3f093 (1.60.1, build 71619).
- `AG/` is `Blizzard_APIDocumentationGenerated/`, which marks what may return nothing (`MayReturnNothing`, `Nilable`) and what is secret.
- `tools/client-audit.sh` reports what a new build changes.

| Job | Blizzard's form | Read |
|---|---|---|
| Start after the addon and its saved variables load | `EventUtil.ContinueOnAddOnLoaded`, `ContinueAfterAllEvents` | `Blizzard_SharedXML/EventUtil.lua` |
| Events between a module's own parts | `CallbackRegistryMixin`, `EventRegistry` | `Blizzard_SharedXMLBase/CallbackRegistry.lua` |
| A burst of events | A dirty flag and one deferred pass with `RunNextFrame` | `Blizzard_SharedXMLBase/FunctionUtil.lua` |
| Item or spell data not loaded yet | `Item:ContinueOnItemLoad`, or `C_Item.RequestLoadItemDataByID` with `ITEM_DATA_LOAD_RESULT` for many items, or `ContinuableContainer`. Nil means not loaded, and the callback also runs on failure | `Blizzard_ObjectAPI/Mainline/Item.lua`, `ContinuableContainer.lua`, `AsyncCallbackSystem.lua`, `AG/ItemDocumentation.lua` |
| Reading a tooltip | `C_TooltipInfo` lines by type and ID, `TooltipDataProcessor`, never the text | `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua`, `AG/TooltipInfoDocumentation.lua` |
| A list | A data provider and a ScrollBox. The kit's is a native scroll frame ("Gamepad UI") | `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua`, `ScrollBoxListView.lua` |
| Reusing frames | `CreateUnsecuredFramePool`, `CreateObjectPool`, with a reset function | `Blizzard_SharedXMLBase/Pools.lua` |
| Options | The Settings API ("Options") | `Blizzard_Settings_Shared/Blizzard_ImplementationReadme.lua` |
| A menu | `MenuUtil`, which taints under the Gamepad UI when opened from addon code ([game.md](game.md), "Clean paths") | `Blizzard_Menu/11_0_0_MenuImplementationGuide.lua` |
| A module's own tooltip | `GameTooltip_SetTitle`, `GameTooltip_AddNormalLine` | `Blizzard_SharedXML/SharedTooltipTemplates.lua` |
| Gamepad navigation of a module's frames | Buttons, `SmartNavigation_Mark*`, `SmartNavigation_SetCustomCursorAnchorPointForFrame`, out of combat ("Gamepad UI") | `Blizzard_GamepadSmartNavigation/Utility.lua`, `SecureHelper.lua` |
| Secret values and restrictions | `issecretvalue`, `C_RestrictedActions` | `AG/FrameScriptDocumentation.lua`, `AG/RestrictedActionsDocumentation.lua` |
| Export and addon messages | `C_EncodingUtil` for an export, `C_ChatInfo.SendAddonMessage` through the kit's share ("Sharing") | `AG/EncodingUtilDocumentation.lua`, `AG/ChatConstantsDocumentation.lua` |
| Measuring cost | `C_AddOnProfiler`, `MeasureCall` ("Performance") | `AG/AddOnProfilerDocumentation.lua`, `Blizzard_AddOnList/AddonList.lua` |
| An entry in the game's addon menu | `AddonCompartmentFunc` in the TOC, naming the core's `JigBoltgripToolkit_OnAddonCompartment*` functions | `Blizzard_Minimap/Mainline/AddonCompartment.lua` |

- Blizzard defers once and rebuilds, and never spreads work across frames with a time budget. The kit does, a departure kept for the measured cost on the Deck.
- List each place a module uses one (Part 1, rule 10).
- Never use color as the only signal (quality bar).
  - Show a second signal at least while the `colorblindMode` CVar is on (`AuraUtil.SetAuraSymbol`, `GetMoneyString`).
  - Where Blizzard's own control shows a state by color alone, follow it and add nothing. An action button only shades its icon when its action cannot be used (`ActionButton.lua`, `UpdateUsable`).

## IDs, never text

- Identify items, spells, recipes, NPCs, quests, maps and categories by ID.
- Use names for display only.
- Never match English text.
- Where a text test is unavoidable, test the text's shape against the game's own localized string.
- Look for the ID in `C_TooltipInfo` lines before settling for a name match. A recipe item's `ItemSpellTriggerLearn` line holds the recipe's spell ID.
- Take labels from Blizzard's global strings where one exists (`DISPLAY`, `SOURCES`, `MISCELLANEOUS`, `UNKNOWN`).

## Data

Give each kind of data one home and never copy one into another.

- Ship what the game says about itself, the seed, as a file in `Data/` generated from the client, holding IDs only, never edited by hand.
- Keep what players saw in saved variables, found and shared apart, and let a later sighting update it but never delete it.
- Keep a cache of game facts in saved variables stamped with the game build, and rebuild it when the build changes.
- Keep data gathered to build the addon in working builds only, apart from the log and from what is shared, and never read it from code a player runs.
- Never put seed data in saved data.
- Save only what the seed lacks, and drop it at load once the seed covers it.
- Save only what shipped code or a named tool reads.
- Make a generator refuse to remove or change entries without an explicit flag.
- Validate received data field by field and never execute it.

### Saved data

- Load saved data through `lib:LoadSaved(module, globalName, spec)`, whose `spec` holds `schema`, `oldest`, `migrations`, `characterMigrations`, `defaults`, `character`, `characterDefaults`, `newer` and `fresh`.
- Save options on the account and facts about a character on the character.
- Let one character keep its own in every module. Name a `character` table in `spec` and set `ns.options = lib:CharacterSettings(module, db)` straight after `LoadSaved` (decisions 0144 and 0148).
  - Read and write every option as `ns.options.<key>`, never `ns.db.<key>`, which is the account's whatever the character chose (conformance). Look by hand for `ns.db[key]` and for `ns.db` passed on under another name. What has no row stays in `ns.db`.
  - Never walk `ns.options` with `pairs`, which finds nothing.
  - Repair a value of the wrong kind in both sets, `ns.db` and `characterDb.settings`, since either can come into use without a new login.
  - Give `ns.options` to `BuildOptions`, `SourceRows` and `TakesFriends`.
  - Where an account step changes an option, change the character's in `characterMigrations` too, at `characterDb.settings[key]`. `characterDb.settings` is nil for a character that never had its own.
- Save a said-once flag under its own key and list that key in `onceKeys`, as `SayOnce` and `RememberOnce` do.
- Keep a schema number and ordered migrations, one function per step.
- Write a step only when it saves the last beta's players something they would miss.
- Set `oldest` to the last beta's schema and delete the steps up to it. A player who skipped that beta starts fresh, and without `oldest` nobody does.
- Repair saved data only in a step, never on the live path, as `Blizzard_CooldownViewer/CooldownViewerSettingsDataStoreSerialization.lua` does with `ReadDataVersion1` to `ReadDataVersion5`.
- Fill nil keys with defaults, key by key inside a keyed table, and treat a list as one value.
- Give a character table its own `schema` and `characterMigrations[step](characterDb)`.
- Set up a character table in `characterMigrations`, which each character runs from its own number.
- Pass an account step only the character table of the character that logs in when the account runs it.
- Steps work on a copy of both saves, which replaces them once every step has run, so one that errors leaves the saves whole for the next login.

The kit leaves a save from a newer build untouched and runs the module on an empty copy.

- It writes neither save in that load, even when only one of the account and character saves is newer, because a repaired table beside a newer one would pair data of two builds.
- It tells the player at every login with the module's voiced `newer` line, else "%s is out of date. Update it to use your saved data."
- It keeps the share off (`module.savedHeld`), because an empty copy has a new ID each session and would ask every player for everything again.
- It writes `saved held reason=newer sharing=false`.

The kit starts a save fresh when it is not a table, or when `oldest` is set and the save's `schema` is below it or missing.

- The account and the character are judged apart, so one kept beside one started fresh is normal.
- It loads the fresh table as a first run does, and the module shares.
- It tells the player with the module's voiced `fresh` line, else "Your %s data has been reset." It says so before any step runs, so a failing step cannot leave it untold.
- It leaves a module's own `fresh` line unsaid when only the character's table was reset, because that line names what the account held. The log still has it.
- It writes `saved fresh account=<old|unreadable|-> character=<old|unreadable|->`.

A `newer` or `fresh` line is a `Voice.lua` entry `{ noise = ..., report = ... }`, and nil gets the kit's line.

Known gaps.

- A fresh account table loses the count of character numbers given (`characters`), so a character made before the higher-numbered ones log in can take a number in use. Two characters then share a number in the log and in whatever a module keys by it.
- A fresh character table gets a new number, so account data a module keeps under the old number is left with no character.
- An account step moves only what the first character to log in held. A new character logging in first moves nothing, and an account table with no number runs no step, so the characters' old choices are dropped. It reaches a beta player once, who sets them again.
- A held save leaves nothing in the file, because `saved held` and the rest of that session's log go to the empty copy, and a newer save is left untouched. It reaches a player whose save came from a newer build.

## Resilience

- Load item and spell data on demand.
- Check `C_Item.IsItemDataCachedByID`, or the spell equivalent, before reading a tooltip, because an early read lacks lines and looks complete.
- Never save a fact read from data that may be incomplete. Return "not known yet" and try again.
- Read each fact from the thing that owns it, because a requirement shown on a recipe can belong to the item it makes.
- Ask only once for what will not answer, such as an item that never loads or a peer that cannot be reached.
- Cap every loop over game data the client does not bound.
- Split a loop that cannot fit a frame, with a time budget, advancing at least one item a step.
- Run a ticker's step in `pcall`, so an error ends the work.
- Decide before acting, such as checking that a whisper can arrive (online, this realm, this faction).
- Never hide anything from the player's chat, or anything else the game shows them.
- Guard values the client may hide with `lib.Readable(value)`, `lib.Describe(value)` and `lib.GUID(guid)`, never a bare `issecretvalue`.
- Read a game object's ID with `lib.ObjectID(guid)`, and tell the fishing bobber by `lib.BOBBER_ID`.
- Check for the gamepad with `lib.IsGamepadUI()`.
- Check for an open gamepad menu with `ns.toolkit.GamepadMenuOpen()`, and leave the pad's buttons alone while one is open.
- Add a new path beside the old one until it is proven in game.
- Keep a fallback for what the seed or cache lacks, so missing, late or bad data, or a game update, makes the module slower, not broken.

## Performance

What the game's profiler counts and misses is in [game.md](game.md), "Profiler".

- Measure in game, then fix what the numbers name.
- Run nothing on a frame where nothing moves.
- Answer a burst of events with one run on the next frame through `lib:Coalesce`.
- Follow Blizzard's own redraw to mark its buttons.
- Hear an event only for the unit asked about and only while its answer matters.
- Make the cheapest check first.
- Read only the bag, unit or slot the event names.
- Compare before writing a texture, text, point, attribute, key or macro.
- Skip work whose inputs have not changed, keyed on the selection, a change counter and the zone.
- Cache what is expensive, and name beside each cache the event that clears it.
- Cache per-row and per-redraw work, or do it only for what is on screen.
- Read what is fixed for a game build once per build.
- Keep ordinary play near free, such as one item-class check for loot that does not matter.
- Do first-open work lazily, only for rows on screen, with one coalesced redraw when answers arrive.
- Pace server requests in small batches, only for what was never asked.
- Make frames from a Blizzard template under a hidden parent, a few a frame, before they are needed, and move them in on use. A frame made inside a shown hierarchy costs 6 to 19 ms, and under a hidden holder about 0.16 ms (35 frames in 7.6 ms, Recipe Vacuum, Steam Deck, build 71139, 2026-11-30).
- Treat repeated work above 5 ms, such as a scroll step, a cursor move or an event in combat, as a finding. A scroll step of Recipe Vacuum's list measures 1 to 2 ms (Deck, 2026-11-30).
- Judge a one-off, such as login or a window opening, by its time to ready and its worst frame against one display frame, about 16 ms.
- Split or move work over 5 ms in play, and over 16 ms at login or as a window opens.
- Keep a split's progress and advance at least one item a frame.
- Never stop on a time cap to try again next time, because slower hardware would never pass it.
- Exempt a frame whose only work is one indivisible item, and a named atomic section listed with its reason in the module's `docs/design.md`, and log the cost each time.
- Judge a module by its own `slow frame` and `timing` lines, and call a counted frame no module's timing explains unknown.
- Tier a frame by its time.

| Frame | Tier |
|---|---|
| Under 5 ms (10 ms in a beta) | not logged |
| 5 to 10 ms | `watch` |
| 10 to 50 ms | `slow` |
| 50 to 100 ms | `hitch` |
| 100 ms and over | `freeze` |

- Always look into a hitch or a freeze, because Blizzard's warning never fires for a module and its threshold is not published.
- Run `tools/perf-deck` on the Deck logs, which fails on a frame of 50 ms or more, and judge the 5 and 16 ms bars on the `slow frame` lines.
- Read addon memory only in a working build, at logout, because the game reads every addon in one frame.
- Measure a change that moves memory or frame time on the Deck before and after.

## Gamepad UI

Under the Gamepad UI (Steam Deck), anything addon code adds to Blizzard's Settings list or menus is tainted and gamepad navigation refuses it. What is safe, what taints and what is unknown is in [game.md](game.md), "Gamepad UI at a glance".

- Build one way for every input, never a gamepad-only branch.
- Never write into Blizzard's lists, menus or panels, except a frame's name in `UISpecialFrames` and the window's scroll frame for the right stick (conformance).
- Never call `HelpTip:Show` (conformance).
- Make no addon-owned dropdown or menu (`Settings.CreateDropdown`, `Menu.ModifyMenu`, `MenuUtil.CreateContextMenu`, `SetupMenu`), and use Blizzard's slider for a choice (conformance).
- Never call `StaticPopup_Show`, whose gamepad bindings activate tainted, and say it in chat (conformance).
- Never call `ShowUIPanel`, `HideUIPanel`, `OpenWorldMap` or `ToggleWorldMap` from addon code (conformance).
- Hand Blizzard data through a secure button whose macro names a game slash command (`/mappin <map> <x> <y>`) or whose `click` action presses a Blizzard button.
- Never put `/run`, `/script` or `/dump` in a macro, because script text runs tainted even from a secure button (conformance).
- Read [game.md](game.md), "Clean paths", before opening, clicking or changing anything of Blizzard's.
- Make a one-time action a button, never a checkbox.
- Hide no options row by state, register none through `Settings.RegisterInitializer`, and put no checkbox with a slider or dropdown in one row (conformance, [options.md](options.md)).
- Make every control a real `Button`, so the gamepad cursor can focus and click it.
- Give a control that needs a protected frame one behavior in combat, and build no fallback that does part of the job.
  - On `PLAYER_REGEN_DISABLED`, hide and unanchor the frame and gray out the control with `ERR_NOT_IN_COMBAT` as its tooltip.
  - Place the frame again on `PLAYER_REGEN_ENABLED`.
  - Say why once a session if the control's window is open when combat starts.
- Draw a mark as a texture the item button makes, and use the module's own frame on `UIParent` only where a texture can't do the job.
  - Make it with `lib.NewMark(button)`, size and place `mark.Icon`, and call `mark:SetAtlas(atlas)` and `mark:SetShown(shown)`. A black outline follows the icon (MINOR 167).
- Give a mark or a color the same meaning in every addon (decision 0151).
  - Put a check on something the player has, such as a known recipe or an owned look.
  - Gray out something the player can't use now, such as a recipe out of reach.
- Keep a decoration on a Blizzard frame in the module's weak table keyed by that frame.
- Make a module's panel a child of a Blizzard window, never a window of its own, because Forever shows one window at a time.
  - Share the gamepad record of a window the panel extends.
  - Set only one shared value, the window's scroll frame, through `SmartNavigation:SetScrollFrameForFrame`, and restore the value it read.
- Let the game's nearest-button search move between the module's frames and Blizzard's, and never move the cursor after it lands.
  - Arrange or mark the module's frames so the search answers right, by ignoring them or setting a cursor anchor at a wide row's left edge (`Blizzard_Settings_Shared/Blizzard_CategoryList.lua`).
- Open the options page with `lib:OpenOptions(module)`, never `Settings.OpenToCategory` (conformance). Under the Gamepad UI the kit says where the page is instead.
- Ask for the interface style where it is used and never keep it, because the client switches it without a reload.
- Stop the closed vendor window from moving the controller's cursor with `lib:QuietVendor(module, wanted)`, and never by the module's own hook on `MerchantFrame` (MINOR 167; [game.md](game.md), "Bags").
  - The kit asks `wanted()` once, as the window closes, and the answer holds until it opens again. Answer with the module's own option, never with what can change meanwhile, such as whether a controller is in use.
- Offer a quick action on a controller with `lib:SetPadChoice(module, direction, button, onHold)`, and take no controller button in the module for it (MINOR 164, decision 0152).
  - Holding Y gives each d-pad direction to one addon. Up is kept for Tackletron's fishing pole and down for Pocket Posturizer's wheel. Left and right are kept for Tackletron's lure and food while the pole is on.
  - Offer a direction only while its action can run, because the kit leaves Y to the game when nothing is offered.
  - Name a button the module owns. The kit binds the direction to it once Y has been held for half a second.
  - `onHold` hears `"begin"`, `"full"` and `"end"`, for the prompts a module draws. `"end"` comes as a direction is used or as the hold ends. An offer made during a hold counts from the next one, and an offer taken back during a hold still hears its `"end"` (MINOR 165).
  - Read a gamepad bar slot's key with `lib:PadKey(slot)`, because `GetBindingKey` leaves out a key an override has taken.
  - The kit reads whether a key is down only with `lib.KeyDown(key)`, which is nil for a key the client refuses ([game.md](game.md), "Gamepad buttons and bars"). It leaves such a button to the game, ends a hold it happens in and logs the key once as `key refused` (MINOR 168).
- Make a module's list a native `ScrollFrame` (`UIPanelScrollFrameTemplate` or `ScrollFrameTemplate`) holding the list's full height in one child.
  - Make real `Button`s only for items near the view, at their true positions, from `CreateUnsecuredFramePool`.
  - Never give a frame another item while it is in the window.
- Select on a press (gamepad A or a click) and keep what it shows, and show only a tooltip on cursor move or hover.
- Change no layout on focus, because a layout that moves on focus moves rows under the cursor.

## Voice

Chat lines show a gnomish machine at work, its noise then its report.

- The model line is "Boltgrip's Recipe Vacuum whirs and rattles. Intake complete! 2 recipes from Corporal Bluth!"
- Make each line a little odd and mostly helpful, the way a gnomish device talks.
- Say it in terms of what the device does in the world, never in screen or controller terms such as "Right stick takes over the bags while they're open!".
- Name an item in a chat line by its link, through `lib.ItemText(itemID)`.
- Never imitate the game's message formats, such as "says:", "whispers:" or bracketed names.
- Show no tutorial tip (`HelpTip`, `HelpTipTemplate`), and give first-use guidance as a once-only voiced line through `lib:SayOnce` (conformance).

1. Say a line in two parts with `lib:Say(module, noise, report)`, both required (conformance checks end marks).
   - Write the noise as a short present-tense phrase with no end mark ("whirs and rattles"), and the library adds the period.
   - Write the report as one or more beats, each ending in "!", with no "I" and no subject ("Intake complete!").
   - Give a monitoring line one fuller diagnostic sentence of two beats at most ("Line extended, sensors monitoring bobber for splash coherence!").
   - Keep alerts short.
2. Never repeat the device's name in the noise.
3. Use no doubled words, questions or jokes.
4. Keep real counts, names and places exact.
5. Keep an invented reading as flavor, never with a number.
6. End a line that changes a setting with the plain effect ("A lure for every cast!"), and let no other line explain what the addon will do.
   - Keep a voiced line in the world. It never says PvP, a nameplate, a setting, a named key or anything else of the screen, but it may ask for a press, because a device has its own button (decision 0141).
   - Give it a `notice` where the player needs the game's side ("Buffing flagged players will flag you for PvP."). It ends the line in light gray parentheses (decision 0146).
7. Read real in-game gnome text first and model on it without copying.
   - The game's name and text shapes are in [lingo.md](lingo.md).
   - Read Homing Robot OOX-17/TN ([Rescue OOX-17/TN!](https://warcraft.wiki.gg/wiki/Rescue_OOX-17/TN!)), the Mobile Alert System and Tinkmaster Overspark.
8. Let each device speak in the terms of what it does, as the game's own machines do, such as the OOX homing robots and Gnomeregan's Target Acquisition Device copters.
   - Use game terms first, and on-brand invented words too.
9. Draw a new monitoring line from the word bank ([lingo.md](lingo.md), "Word bank"), and still choose the line before it ships.
10. Never borrow one of the game's chat colors (whisper, emote, system announcement).
11. Give each device its own shape on the shared theme and structure.
    - Use one noise of its own on its routine lines.
    - Give an alert or a fault its own noise ("clicks rapidly", "sputters").
    - Say what is done in a report ("siphoned", "calibrated"), and in a monitoring line what goes on.

### Plain text

These apply to everything a player reads outside the voiced line, such as labels, tooltips, notes, option descriptions, command help and window titles. Options text is also in [options.md](options.md), "Labels", "Headings" and "Tooltips".

- Case text as Blizzard does.
- Write a button, a Commands row's label, a key binding and a window or panel title in Title Case with no end mark (conformance checks a Commands row's label and button). Blizzard does in 483 of 488 key binding names, 269 of 292 buttons and 237 of 249 titles (Ketho/BlizzardInterfaceResources `forever`, e230342).
- Write an error and a plain chat line as a sentence that ends in a period.
- End a command's help line with no period, as Blizzard's chat help does.
- Make a panel's title its setting's label.

1. Name the exact game thing (Fishing skill, lure, trainer, recipe).
2. Never name the addon's machinery, such as addon, data, database, community, server, sync, export or record (conformance word list).
3. Say a number and what it is for ("%d to cast, %d so no fish get away").
4. Prefer the game's own phrases and global strings.
5. Say exactly what a setting changes when it is on.
6. Give source choices one sentence shape through `lib:SourceChoices` (conformance, "Options").
7. Write short sentences (conformance).
   - No colons or semicolons. The kit puts Blizzard's own colon between a stop's name and its description in a tooltip (`Blizzard_Settings.lua`, `CreateOptionsInitTooltip`).
   - At most 16 words a sentence, and 20 in a tooltip or a stop.
   - At most 120 characters a note.

### Translations

Conformance checks that player text written in place outside working-build blocks fails, and that a language file's keys and format arguments match English.

- Look every player string up through AceLocale-3.0 in the module's `Locales/enUS.lua`, with the English text as the key.
- The kit registers its own strings as "JigBoltgripToolkit".
- Embed `Libs/AceLocale-3.0` before the kit, or the kit's English stands.
- Ship releases in English.
- Add a language as [assets.md](assets.md), "Translations", describes.
- Keep working-build lines in English.

### Delivery

The library prints every chat line, and an addon keeps no chat formatting.

- Say a voiced line with `lib:Say(module, line, ...)`.
  - `line` is a `Voice.lua` entry `{ noise, report, reportOne, notice }`.
  - The arguments format the report, and a first argument of 1 picks `reportOne`.
  - It prints the gear mark, "Boltgrip's", the device's name, the noise and a period, then the report, then the notice.
  - Write a notice as one sentence that ends in a period, with no parentheses of its own (conformance).
  - Never follow a voiced line with `lib:Print` for the same event.
- Print a plain notice that stands alone with `lib:Print(text)`, in Blizzard's light gray, with the mark and no device voice.
  - Keep it short and dry, like the game's system text (`ERR_NOT_IN_COMBAT`).
  - Use a Blizzard global string when one says it.
  - Name the addon inside the sentence, never as a prefix, when a notice names it.
- Always speak a required line, one the player must know or act on, such as a fault said at load.
- Let Show Chat Alerts turn off every other line a module says on its own. Help and the answer to a command are not alerts.
- Print lines that belong together, such as help, with `lib:PrintBlock(header, rows)`.
- The mark is the world map's gear.
- The line color is a teal (5BD9DE) that matches none of the game's chat colors (measured against `ChatTypeInfo`, 2026-11-25). The nearest are party chat and the Battle.net whisper.
- Color only the device's name, with a `RAID_CLASS_COLORS` class color mixed with a quarter of the line color, named once at `NewModule`.
  - Recipe Vacuum is Druid, Tackletron Shaman, the sparkle tool Paladin and the buff tool Warlock.
  - Never use Mage, which is too close to the line color.
- Report a failure as a voiced line, then the error's exact text on a plain line.
- List help commands in Blizzard's shape (`CHAT_HELP_TEXT_LINE*`), "/command <arguments> - What it does", one line each, leaving help itself out.
  - Say exactly what happens and what each argument does.
  - Put an entry's arguments in `usage` ("on|off").
- Keep settings labels and tooltips out of this voice.

Known limits.

- Text copied out of chat may lose the gear (not tested).
- Lines get no Blizzard timestamp.
- A line goes to every chat window that shows System messages, and to the default window when none does (MINOR 117), which is not yet seen in game.

## Side panels

These apply to a panel drawn to sit beside or match a Blizzard frame.

- Measure Blizzard's live frame, then draw the module's.
- Pass a script diff of matching anchors, sizes and gaps before anyone looks in game.
- Stop on a second correction of the same kind, name the cause and extend the diff to catch it.

## Options

- Build every options page from data with `lib:BuildOptions(module, db, sections)`, then `lib:RegisterCommands` and `lib:FinishModule`.
  - `db` is the table `CharacterSettings` returned, or the character's own where the whole page saves there (decision 0139).
  - The kit adds the "Character Specific Settings" row for a module that calls `CharacterSettings`, so never write one.
- Never build rows in a module, because every row is one of Blizzard's own controls.
- Ship no XML in the library, because every addon defines a named template in an embedded library again.
- Controls, wording, order, defaults and validation are in [options.md](options.md).

Sections.

- Give each section `place = "lead" | "sources" | "features" | "blizzard" | "working"`, and the kit keeps one section order on every page.

| Place | Section |
|---|---|
| `lead` | No heading, the keys and switches that act on the whole module ([options.md](options.md), "Headings") |
| `sources` | The source choice, headed "<what> Sources", with sharing under it |
| `features` | The module's own features |
| `blizzard` | Sections Blizzard names, titled with its page titles (`COMBAT_LABEL`, `AUDIO_LABEL`), in its page order (`CUSTOM_GAMEPLAY_SETTINGS_ORDER`) |
| none | The kit's Commands, added by `lib:FinishModule`, with no row for `help` or development commands |
| `working` | A working build's own section, last, kept out of players' builds |

- `BuildOptions` errors on a section without a place, a second lead block, a heading on the lead block, another section without one, a sources section that does not start with its source choice and a working section in a player's build.
- Write sections as `sections = { { heading = text, rows = { row, ... } }, ... }`.
- Give a row a `note`, or a headed section a `tooltip`, as needed.
- A row's value lives in `db[key]`, and the setting is named `<addon>_<key>`.
- Make `onChange` safe to run twice for one change. A slider on the open page sets its value again when its setting tells it one, as with the Defaults button (`Blizzard_Settings_Shared/Blizzard_SettingControls.lua`).

Rows.

- `{ kind = "checkbox", key, label, tooltip, default, onChange, under = key of the checkbox that grays it }`
- `{ kind = "choice", key, label, tooltip, default = a value, values = { { value, label, description }, ... }, onChange, under }`
- `{ kind = "keybinding", binding = the Bindings.xml name }`
- A `choice` is Blizzard's slider with a name at each stop, its saved value is the option's `value`, and a saved value no option has reads as the default (conformance checks row kinds).
- A note is the tooltip's last line, a blank line under the rest and in green, with only the reason chat is unavailable under it, a command's note goes in its Run button's tooltip and a key binding row takes none (conformance).
- Keep a command's description to 78 characters, with no end period and its arguments in `usage` (conformance). The kit adds the period to its button's tooltip.

Sources and sharing.

- Take a `choice` row's source values from `lib:SourceChoices(spec)`, which gives Self Found and Friends (`lib.SOURCE_LEVEL` 1 and 2), and `BuildOptions` refuses choices made elsewhere.
  - Give `spec.self` and, when the module shares, `spec.friends` a whole sentence each, because word order changes around a slot in other languages.
  - Write them "Only track recipes you find yourself." and "Track recipes you, your party, your guild and your friends find." (conformance).
- Make the first row of a sources section with `lib:SourceRows(module, options, spec)`.
  - It holds the level (`sourceLevel`, default Friends where offered), and `spec` adds `label` ("Track <things> From"), `shareTooltip`, `shareNote` and `onChange`.
  - Its tooltip ends with `shareTooltip` and `shareNote`, the one place the page says finds are sent.
  - While the player's chat is unavailable the share does not connect, and the level row keeps its steps and says why.
  - A saved level the module does not offer becomes the nearest one below it that it does.
  - Own finds are sent and friends' finds taken in at every level, and an old "off" in a save is not read.
- Ask `lib.TakesFriends(options)` before listing, marking or announcing a friend's find, never before merging it.
- Say in the README that finds are sent when a module's finds have no levels, because it has no row for them.

Commands.

- Give `lib:RegisterCommands` entries `{ action, usage, description, note, run, troubleshooting, label, button }` ([options.md](options.md), "Toolkit page").
- Troubleshooting entries show in chat help under their own heading, never on the page, and a player's build leaves them out.
- The kit adds the `{ action = "" }` entry that opens the options, and `help`.
- The kit takes the slash word from `NewModule`.
- Each module answers to `/boltgrip <module>` and `/<module>`, so use full names, because slash clashes resolve unpredictably.

## Game settings

- Change a game setting only as a temporary value (`C_CVar.SetTempCVar`), so removing the addon leaves the player's settings as they were.
- Hold it with `lib:HoldCVar(module, name, value, kind)` and let go with `lib:ReleaseCVar(module, name)`, because the client keeps one temporary value for all addons (MINOR 145).
  - `HoldCVar` returns the value before this call raised it, else nil, and nil too when the player's own value comes back.
  - The kind is `"at least"`, the default, or `"at most"` (MINOR 159). Ask for both where one exact value is needed.
  - Hold whole numbers, since a fraction may read back rounded and be taken for another addon's value.
  - The highest "at least" and the lowest "at most" win, "at most" beats "at least", and the value goes with the last holder.
  - Ask again whenever the value is needed, which puts back a removed one. The kit asks again itself when the game's settings load after world entry (MINOR 162).
  - The kit waits out a fight for a secure CVar and holds nothing on the gamepad interface.
  - Write the player's own value back only where Blizzard's options panel saved over it ([game.md](game.md), "Temporary CVars").
- Say what changed in one voiced line the first time a module changes something the player did not set, once ever, with `lib:SayOnce(module, db, key, line, ...)`.

## Sharing

- Use the kit's share for a module that shares, never a transport of its own ([sharing.md](sharing.md)).
- The module owns how a find is written, read, checked and counted, and the two layers.
- Keep the found and shared layers apart.
- Send nothing about the player who found it, and nothing the module does not show.
- Give the share's own lines events starting `share ` ([sharing.md](sharing.md), "Log").

## Working build

A module ships one build, and its version says which log level runs. A tag is `v` and a number such as `v0.1.0`. One holding `alpha` or `beta` is a beta, any other is a release, and a checkout or test copy is a working build.

| Written | Release | Beta | Working |
|---|---|---|---|
| Errors, blocked actions, share failures, and one line a session with settings, device and level | yes | yes | yes |
| One line at logout saying how many slow frames | yes | yes | yes |
| What the player asked for, and what the addon refused and why | no | yes | yes |
| Each frame of the addon's own over 10 ms with what ran, ten a session at most | no | yes | yes |
| Everything a named question or page needs, timings and event counts | no | no | yes |
| Data gathered to build the addon | no | no | yes |

Logging.

- Write a line with `ns.module.log.release`, `.beta` or `.working`, each `("event", key, value, ...)`, named for the least build that keeps it (conformance).
- Work nothing out for a line the build drops, behind `if ns.module.log.WORKING then` or `log.BETA`.
- Start the log in every build (conformance), or players keep no errors.
- Add a release or beta line only for a question someone will answer with it.
- The log stays in memory during play, is saved at logout or reload as one text a session, and keeps the last 20 sessions, up to 2 MB.
- Write no line for a d-pad move that did nothing wrong.
- Write lines as [logfmt](https://brandur.org/logfmt), which the kit builds (`lib.LogLine`, conformance).
  - Make the event a literal of one to three lowercase words.
  - Give facts as key and value pairs, each key a string literal.
  - The kit writes snake_case keys, `-` for nil, one decimal for a float or an `ms` key, and quotes a value with a space, quote or `=`.
  - Make IDs keys (`id=171`, `npc=5392`).
  - Use `ms=`, `frames=` or `_s` keys for times.
  - Write no sentences and no per-row lines, only one summary line per build or pass (`list shown id=171 rows=16 groups=2 ms=1.4 frames=1`).
  - Log from a development tool only when its button is pressed.
  - Log one layout record per session for each view a module names, in a working build.
- List each key `lib:SayOnce` uses.
- Register a module's own once-ever flags with `lib:RememberOnce(module, db, key)`, so the toolkit page's "Once-Only Lines" (Reset) clears them.
- Send a working build's chat line through `lib:Debug`, in `GRAY_FONT_COLOR` with a `[Debug]` tag.

Development code.

- Keep development commands, captures and data gathering in `Troubleshooting.lua`.
- List `Troubleshooting.lua` between `#@debug@` and `#@end-debug@` in the TOC and under `ignore` in `.pkgmeta`, so only a checkout or a test copy loads it (conformance).
- Put no packager marker in a Lua file, so players run the code the checks ran (conformance).
- Gate a working line in a shipped file on its level, and call nothing that only `Troubleshooting.lua` defines without testing for it (`if ns.Probe then`).
- Read no development-only global from feature code.
- Release a module from a tag through `.github/workflows/module-release.yml`, where a tag with "beta" in it is a beta on GitHub and CurseForge.
- List commands for a player reporting a problem in chat help only.
- Make a development command print one or two lines and log the detail.
- Remove a development command once its question is answered.

Timings.

- Time a function with `lib:Timed(module, name, fn)`, which gives a release the function itself, and part of one with `lib:Time` or `lib:TimeMs`. All sum per name into the `timing` lines at logout.
- Do not report a budget that decides when work yields, or a number on a status line, as a timing.
- Write no function only to time another.
- Never wrap another file's function to time or log it, because replacing a callback Blizzard's secure code calls taints.

Traces.

- Name the question or tool a working line serves in `Troubleshooting.lua` as `-- question <event>: <the question it answers>` (conformance fails an entry no line writes).
- Delete a question's line and its probe in the pull request that uses the answer.

Test copies.

- Label a test copy by its commit and copy second (conformance), with no build counter.
- Copy a test build with `scripts/deploy-deck` or `scripts/deploy-mac`, never a link ([setup.md](setup.md), "Test copies").
- Smoke-test each Deck copy before relying on it ([setup.md](setup.md), "Smoke test").
- Read the Deck's logs from the copy `tools/deck-pull.sh` makes, never by logging in to the Deck for a log ([setup.md](setup.md), "Deck logs").

## Builds for players

A beta or a release changes no setting, shows no corner label or working rows and has no switch for its log. A release keeps less than a beta, never something a beta lacks.

Privacy.

- Write the player's characters `me-1`, `me-2` and other players `peer-1`, for that session only.
- Keep only the toolkit's own frames in an error line, with the player's name taken out. Other names inside free error text cannot be known.
- Keep a character's number in its own saved table (`Character`), and no character ID in the account's file.
- Mark data by that number, never a GUID.
- Write another player's name only under the key `name` or `target`.
- Never give a release or beta line free game text, such as an error message or a macro.
- Send nothing off the player's disk, which only the player does by sending the file.

What a report needs.

- Name it with `module.state` (a function returning key and value pairs) and `module.stateCVars`, from which the kit writes one `state` line when the world loads and after a fault, when it differs.
- The session line says class, race and level. A `character` line gives level, profession ranks and the UI scale, read each time the world loads and written when one differs from the last.
- The options builder writes `setting changed key=... value=...` for each option the player changes, in a beta and a working build, so a module logs none itself (MINOR 162).
- Every line an addon says in chat is a `said` line in a beta and a working build, with its `line`, its `notice` or both ([decision 0147](decisions/0147-a-beta-s-log-keeps-what-an-addon-says.md)). The line is the text before its arguments, so pass a player's name as an argument, never inside the text. The command help is one line, its heading. A working build's `lib:Debug` lines are not kept.
- Say where the player stands only through `lib:Place(module)`, which in a release gives only `instance=`.
- Ship no development commands. `RegisterCommands` leaves out every `troubleshooting` entry, and `/boltgrip log` stays.

## Working build helpers

- Call these on the module's toolkit (`ns.toolkit`), and `core:` names the core's own.
- Every call is safe in every build, and does nothing below its level.
- `EnableWorkingBuild` runs from `StartLog` and a module never calls it.
  - It turns on Lua errors and the taint log as temporary values and prints blocked actions (`ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`).
  - It writes each blocked action, "interface action failed" message and Lua error once, with its stack, to the log of the module the stack names.
  - It tags a stack through kit code only as `owner=kit copy=<Folder>`, and one with no toolkit addon as `owner=unknown blamed=<addon>`.
  - On a blocked action it lists the fields an addon wrote in the gamepad and action bar tables (`tainted field path=... addon=...`, depth 4, first 40, gamepad tables first), and a burst gets one list, then a `blocked again count=...` line each time the count doubles.
  - It also walks `GamepadSharedUtility.InputBindingManager` as the options close, after the input device changes and after a refused interface action, and writes `taint scan why=... paths=... ms=... by=<addon>:<count>`, at most five paths an addon, waiting for a fight to end.
  - Where the client keeps that table from addons, as 1.60.2 does, both lists say `bindings=hidden`. That is not a clean scan.
- `lib:StartLog(module, saved, { release = {}, beta = {}, working = {} })` starts the log, from `Core.lua` after `ns.InitSettings`. Each level lists `EVENT = handler`, and a build listens only for its own level's and the lesser ones'.
- `lib:LoggedCommand(module, action, run, details)` wraps a command with a header and shows its lines.
- `lib:EventFrame(module, handlers, options)` registers every event `handlers` names, sets the one `OnEvent` and runs `handlers[event](...)` (conformance fails `SetScript("OnEvent"` and `WatchEvents(`).
  - A working build counts each event and writes the totals, a beta times each handler, and a release calls the handler directly.
  - `options.unit = { EVENT = "player" }` makes a unit event.
  - `options.later = { EVENT = true }` leaves an event unregistered until the module calls `frame:RegisterEvent`.
- `lib:Coalesce(module, fn[, delay[, name[, maxWait]]])` runs `fn` once for any number of calls, and every refresh a burst of events can ask for goes through it, never a hand-written flag and timer.
  - It runs on the next frame, or after `delay` seconds, possibly one frame later, and a call in that frame joins the run.
  - With `maxWait`, each call restarts the wait, so `fn` runs once calls stop for `delay` seconds, never more than `maxWait` seconds after the burst's first call.
  - It returns the function to call, then one that ends the waiting burst with no run.
  - `fn` runs from the addon's own frame, so the game charges it to the addon.
- `lib:Timed(module, name, fn)`, `lib:Time(module, name, started)` and `lib:TimeMs(module, name, ms)` record a timing, and `lib:TimingLines(module)` returns them. `started` is a `debugprofilestop()` reading.
- `lib:FrameWork(module, name, started)`, where `started` is a `debugprofilestop()` reading, sums a module's work a frame, and counts work inside other work once.
  - The dispatcher, `lib:Coalesce` and the `StartLog` handlers (as `log <EVENT>`, MINOR 150) report theirs, and a module reports only work it puts off itself.
  - A slow frame writes `slow frame at=<time> work_ms=<total> tier=<watch|slow|hitch|freeze> ran=<name:ms,...>` with the six largest parts.
  - A working build writes one for a frame of 5 ms or more, at most 40 a session, and a beta for 10 ms or more, at most 10. The last is marked `capped`. Those of login are marked `login` and not counted, and it ends 10 seconds after the world first loads (up to MINOR 166, after the log started).
- The `cpu` line at logout gives the addon's own numbers from the game's profiler, in every build.
  - `game_avg_ms`, `game_peak_ms`, `game_over_50ms` and `game_over_100ms` are the whole game's frames, so one log says how smooth the game ran (MINOR 167).
  - The counts are from the log's start. The average and the peak are the profiler's own and can reach back before it.
  - They have not been compared with a second frame counter yet.
- A working build's peak watch reads the addon's `PeakTime` once a second and writes a rise to 10 ms or more, at most 40 a session.
  - `peak rose to_ms=76.1 tier=hitch timed_ms=5.0 timed_part=BIG login=false capped=-`
  - A large `to_ms` beside a small `timed_ms` is code the kit does not time.
- `lib:PictureWhen(module, rows)` says which moment shows each open test step, and a working build takes a screenshot at it ([decision 0150](decisions/0150-a-working-build-takes-pictures-itself.md)) (MINOR 163).
  - Give each row the step's id, an event the module writes with `ns.module.log`, and the values its line must hold, as in `{ "om-next", "loot closed", focus_now = true }`.
  - Add a second row for the step gone wrong, as in `{ "om-next-lost", "loot closed", focus_now = false }`.
  - Pick a line written while the result is on the screen. Write one where there is none.
  - Take a row out once its step has passed.
  - Each row is taken once a session. One held back waits for the next such line.
  - The kit takes its own for a Lua error, a blocked action and a refused interface action.
  - It takes one in 10 seconds and 20 a session for all addons together, and none in a fight.
  - It writes `picture why=lua_error count=1 frame_ms=41.0 usual_ms=16.7`, or `picture skipped` with the reason.
- The `zone` line gives IDs first (uiMapID, explored area IDs), then names, and adds `instance_type` and `instance_id` inside an instance (MINOR 109).
- A d-pad move whose cursor is tainted writes one `pad move` line with `dir`, `to`, `cursor=tainted` and `tainted_by`, and any other move writes none.
- The `builds` line gives the corner's code and the version of every working build, at login and when either changes ([setup.md](setup.md), "Test copies") (MINOR 160).
- `/boltgrip log [all|clear]` acts on every module that started a log, one section per module. It shows this session, `all` adds the saved ones, and help lists it once a log has started.

## Versions

The kit is three files (the load-order and split specs).

- `JigBoltgripToolkit.lua` is the core. It holds what can exist once per session, such as the registry, the toolkit page, `/boltgrip`, the copy window, the log's storage and views, the fault listeners and the corner label. It follows LibStub with the major in its name (`JigBoltgripToolkit-2.0`), and the highest copy runs.
- `Work.lua` holds everything a module calls. Each addon loads it into its own namespace, where it sets `ns.toolkit`, so another addon's copy never replaces it.
- `Share.lua` holds sharing ([sharing.md](sharing.md)). Only a module that shares loads it, after `Work.lua`, into the same namespace. Every module embeds it, so the embedded kit is the same everywhere. Left out of the TOC it saves about 50 KB of memory, and ChatThrottleLib about 28 KB more (PUC Lua 5.1, outside the game).

Rules.

- Raise `MINOR` on any change to the core, and give every module the same files, so copies never differ at the same `MINOR`.
- Never remove a core call or change what it takes or returns, and make new behavior a new call.
- Make a new major only as the last resort.
- List every core call in `tests/public-api.txt`. The load-order spec fails on a listed call gone, a declared call unlisted, and `Work.lua` or `Share.lua` calling an unlisted one.
- Keep the fields the core reads on a module's record (`addon`, `title`, `short`, `workingSection`, `tester`, `release`, `once`, `state`, `stateCVars`, `saved`, `savedHeld`, `openOptions`) and writes (`category`, `layout`).
- Make a new need a new field.
- Never rename or reshape the saved-table fields both generations share (`log`, `logLevel`, `onceKeys`, `characters`). `exchange` names its own format, and one of another format is replaced ([sharing.md](sharing.md), "Saved data").
- List each kit commit a release has put in players' hands in `tests/released.txt`.
  - The load-order spec loads each beside the current kit, in both orders.
- Send no second module's first release out on the 1.0 kit.

Known gap, mixed generations. An addon on `JigBoltgripToolkit-1.0` (MINOR 110) beside one on the 2.0 core shows two "Jig Boltgrip's Toolkit" options entries, `/boltgrip` reaches only the generation loaded last and a working build writes a fault twice. It reaches a tester with Recipe Vacuum v0.1.0-beta.2 and a newer module, and ends when the older addon updates. No shim stands in for 1.0.

## Repository

### Name

- Capitalize each word of the title ("Recipe Vacuum").
- Write a coined word as one word with one capital ("Tackletron").
- Name the folder, the TOC file and the repository for the title's letters and digits, starting with a letter (`RecipeVacuum`, `GrabOMatic` for "Grab-o-Matic"). `tools/new-module.sh` refuses a name that differs.

### Root files

Conformance checks these.

- Name the TOC file for the title's letters and digits, where only the case may differ.
- Keep `README.md`, `AGENTS.md`, a one-line `CLAUDE.md`, `LICENSE`, `.pkgmeta`, `.luacheckrc`, `.busted`, `.gitignore` and `.editorconfig`.
- Keep `scripts/check`, `scripts/deploy-deck`, `scripts/deploy-mac` and `.github/workflows/ci.yml`.
- Put every other document in lowercase `docs/`.
- Open `AGENTS.md` with the kit's opening, then rules, file layout and a table of the docs.
- Ship `Libs/Ace3-LICENSE.txt` with embedded Ace3.
- Keep only the kit's shared files in the embedded tests folder.
- Embed the kit's three files unchanged.
- Take a newer kit with the module's next change, not with each kit merge, unless it fixes something the module needs.
  - Copy it with `tools/sync-modules.sh --no-check` ([setup.md](setup.md), "Newer kit").
- Call the kit's workflows at the one commit the sync writes, which every module shares.

### License

- License under GPL-3.0, in `LICENSE` alone.
- Add no terms, no License section and no notice in source files.

### Release

The release workflow's first two steps check these.

- Keep `CHANGELOG.md`, with a section headed by the tag's name, and set `manual-changelog` in `.pkgmeta`.
- Call the kit's `module-release.yml` from `.github/workflows/release.yml`.
- Set `X-Curse-Project-ID` in the TOC.
- Embed the kit's three files as they are at the commit `release.yml` calls.

### Changelog

- Write it for players, one line per thing a player sees or feels.
- Leave out a change no player sees or feels, such as a refactor, a test or a doc.
- Say what the player can do now, or what went wrong and what happens now.
- Give each line one idea and end it with no period (conformance checks the period).
- Put a line that costs the player something first in its group, with what happens next.
- Keep the game's words and the addon's terms.
- Join only lines that share one verb and one place.
- Name what the player saw in a fix, not its cause.
- Head a release `## vX.Y.Z (YYYY-MM-DD)`, then `### Added`, `### Changed`, `### Fixed`, leaving out an empty group.

### README

Conformance checks Install and the toolkit link.

- Copy `tests/readme-template.md` and change only its placeholders.
- Make it the module's one player page, with no `docs/using.md`.
- Open the brief description with a question about the chore, then one sentence naming the module and what the character gains.
- Keep the brief description and the story to an overview, and let Features cover everything the module does.
- Name no key or button in the brief description.
- Tell the story as Jig, in the first person, as one small everyday moment.
- Give the story three beats, a chore that wasted his time, something he built and the freedom it gives.
- Start the story from a rough line and trade drafts until one is approved (`module-voice`, "Jig's story"), then fix only grammar.
- Change only what was shown and approved, and never add a section.
- Change an approved line only when it is no longer true, and keep the rest of its words. Never copy a tooltip into the README.
- Rewrite Features and Settings whole, never appending.
- Give each Features bullet one separate feature, and leave out what the brief description or Settings already says.
- End Features with "Works with a controller" in every module with first-class controller support.
- Write each Features and Settings bullet as a fragment with no period (conformance).
- Name an option in bold by its label, then say what it does, with no colon between (conformance).
- End the player part with "Bugs, Suggestions?", two lines and nothing else.
  - "Open an issue on GitHub and attach your log.", with GitHub linking the module's issues.
  - The file's path on its own line.
- Close the README with one plain sentence that says what the module is, in the words a player would search for, and links the toolkit. It is the line a search engine or an AI answer can repeat, since the brief description is in the device's world. It may say addon and run past 16 words, which text in the game may not.

### TOC

Conformance checks these.

- Set `Title`, `Notes`, `Author`, `Version: @project-version@` and `X-License: GPL-3.0`.
- Use the brief description as `Notes`, word for word. Conformance checks only that there is one.
- Set `Category: Jig Boltgrip's Toolkit`.
- Let the sync write `AddonCompartmentFunc: JigBoltgripToolkit_OnAddonCompartmentClick`, `AddonCompartmentFuncOnEnter: JigBoltgripToolkit_OnAddonCompartmentEnter` and `AddonCompartmentFuncOnLeave: JigBoltgripToolkit_OnAddonCompartmentLeave`, whose press opens the module's options out of combat.
- Point `IconTexture` at a Blizzard icon (`Interface\Icons\...`) or at `Interface\AddOns\<Module>\Art\Icon`.
- Ship the module's own icon as `.tga`, `.blp` or `.png`.
- Make the icon read at 20 and 16 px (`AddonList.lua`, `AddonCompartment.lua`), judged in game.

### Logo

- Follow [assets.md](assets.md), "Logos".

### Page images

- Follow [assets.md](assets.md), "Page images".

### Project page

- Follow [assets.md](assets.md), "Project page".

### Docs

Conformance checks the set.

- Put the addon's rules and choices in `design.md`, each with its test or measurement in the same bullet.
- Put saved data and the wire in `data.md`, and nothing else.
- Put the chat voice in `voice.md`.
- Put setup, checks, tools and release in `dev.md`.
- Give `dev.md` a "Development commands" section that says `/<module> help` lists them and then gives the log's commands, without listing them.
- Put game facts in [game.md](game.md) and keep no `client-notes.md`.
- Say how things are now, with no to-do, "remove once" or "until".
- Put pending work on its issue, with no "Temporary code" section.
- Aim for 2,500 words in design, 2,500 in data, 1,000 in dev and 700 in voice, and go over rather than write a line a newcomer cannot read.
- Before a cut, list every unknown, known gap and taint finding, and keep each or record its cut.
- Never cut a taint finding.

### Files

- Give the execute bit only to scripts (`tests/check-steps.sh` checks it).
- Give every tracked file a reader, which is the game, the packager, a check, a named tool or a doc that links it.
- Give every tool under `tools/` a line in `dev.md` (conformance).
- Exclude `AGENTS.md`, `CLAUDE.md`, `docs`, `scripts`, `tests`, `tools` and `Libs/JigBoltgripToolkit/tests` from the package in `.pkgmeta`, whether or not the module has them yet.
- Exclude `Libs/JigBoltgripToolkit/Share.lua` too unless the module shares, because every module embeds it and only one that shares loads it (conformance).
- Name each path there in full, with no wildcard and no quotes (conformance).
- Add any other path there only when it exists.
- Never commit working notes, and keep them out through `.git/info/exclude`.
- List the tracked files before a first push.
- Put decisions in the kit's [decision records](decisions/README.md).

# Part 4. Quality bar

Check every line before a release. Parts 1 to 3 hold too, and these lines add what they do not say.

## Fits the game

- [ ] Every frame, control, icon, font, color and label is Blizzard's own, or is listed as custom with its reason.
- [ ] Nothing native is replaced or restyled.
- [ ] Wording and capitalization follow Blizzard's.
- [ ] The options page follows [options.md](options.md), with allowed controls only and its rules for labels, headings, tooltips and notes.
- [ ] Nothing changes in normal chat.

## Every way to play

- [ ] Every feature works with mouse and keyboard and with a gamepad.
- [ ] Nothing is reachable only one way.
- [ ] Every feature was checked in game on one device, and on the other where its keys or buttons, its Blizzard window or the module's code differ.
- [ ] The options page passed [options.md](options.md), "Validating a page".
- [ ] A module's panel in or beside a Blizzard gamepad window does what the window's own frames do, seen on a gamepad.
  - [ ] The cursor starts on a sensible button, and again when it enters the module's frames.
  - [ ] A row is one stop.
  - [ ] Leaving a list and returning lands on the row left.
  - [ ] The right stick scrolls the list in focus and hands back to Blizzard's when the cursor leaves it.
  - [ ] The focus glow matches the window's, and the stick icon shows on the bar being scrolled.
  - [ ] A selects and the d-pad only moves.
  - [ ] B and the hint bar act on the module's frames as on the window's own, or the difference is recorded.
  - [ ] When the focused button disappears, the cursor lands on one still there.
  - [ ] Nothing is set or cleared in combat.

Blizzard's code for such a panel is `Blizzard_GamepadSmartNavigation/SmartNavigation.lua` and `Utility.lua`, `Blizzard_GamepadSharedUtility/FrameControlsManager.lua` and `Blizzard_SharedXMLBase/FocusEffects.lua`. Recipe Vacuum's `docs/design.md`, "Entering the panel" and "Focus glow", holds a measured account.

## Does one job

- [ ] A player can say its one purpose in a sentence.
- [ ] Every option, dependency, command and thing on screen can say what needs it.
- [ ] No setting exists for a taste few will change.
- [ ] Nothing makes a Blizzard window busier than it has to be.

## Quiet

- [ ] No window opens by itself.
- [ ] Diagnostics go to a log, not to chat.

## Correct and honest

- [ ] What is not known shows as unknown, under the game's own word, and nothing is guessed.
- [ ] Edge cases are checked, such as several of a thing, the not-yet state, the long name, the other faction and no data.

## Fast

- [ ] Speed is measured in the game, not judged from the code.
- [ ] No frame of the module's is over its bar (Part 3, "Performance") in a Deck session that used every feature.
- [ ] `tools/perf-deck 4 <Module>` passes.
- [ ] Login, up to 10 seconds after the world first loads, is measured and reported apart.

## Voiced lines

- [ ] Each line has one action and exact facts, and never explains what the addon will do.

## Proven

- [ ] `scripts/check` passes.
- [ ] Everything has been seen working in the game, and what has not is reported as untested.
- [ ] Before any Deck copy, `scripts/check` and the layout diff pass, and the last frame-time table has no frame of the module's over its bar.
- [ ] No new control type goes out without a clean Deck pass.
- [ ] A bug reported twice gets a test at its cause before the next copy.
- [ ] The code audit ran before the release (`module-review`, "Code audit"), each fix in its own commit.

## Kept in order

- [ ] Nothing private is in the repository.

## How it was built

- [ ] Design questions were talked through before anything was built.
- [ ] Small requests got small changes, and what was approved was left alone.
- [ ] The tester's part of each test was short, and the addon collected its own data.
- [ ] A current, ordered list of what was needed from the tester was kept.
- [ ] Nothing was released without approval.

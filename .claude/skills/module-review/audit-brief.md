Read-only analysis, do not modify any file.

Audit <Module>, a World of Warcraft Forever addon (client <version>, build <build>, Lua 5.1), at commit <commit>. The folder `<copy>` holds the module's tracked files at that commit, and every path below is inside it. Treat each of your findings as wrong until the source proves it.

Read first:
- `AGENTS.md`, `docs/design.md`, `docs/data.md` and `docs/voice.md`: the module's own rules, its choices with their evidence, its departures from Blizzard and its known gaps.
- `.audit/rules.md`: the toolkit's rules (Part 1 ethos, Part 2 Lua, Part 3 WoW standards, Part 4 quality bar).
- `.audit/game.md`: what the game does, and the clean paths that avoid taint.
- `Libs/` is the toolkit's code and third-party libraries. Use it as reference and do not audit it.
- Blizzard's UI source is not here, except for these files in `.audit/`: <copied Blizzard files, or none>. Mark any other claim about Blizzard's code or the client's behavior UNVERIFIED, and name the file you believe holds it.

Audit <every module file in full, with files, tests and tools listed by name; or the change in `.audit/change.diff` and every file it touches>.

Judge every line against each of these, and cite the rule:
1. Correctness: wrong behavior in some state (none, one, several, in combat, gamepad or mouse and keyboard, after a reload, no data, <the module's own states>).
2. Taint and security: a protected action or secure attribute touched from insecure code in combat, a Blizzard frame or table written to, a hook that could spread taint (`game.md`, clean paths and traps).
3. Blizzard's form: is each job done Blizzard's way (`rules.md`, Part 3, "Blizzard's form")? Global strings, enums, templates and atlases; IDs, never text; no departure missing from `docs/design.md`, "Departs from Blizzard".
4. Quality bar: `rules.md`, Part 4, line by line; saved data against `docs/data.md`; only the globals `AGENTS.md` lists; the voice rules.
5. Lua: `rules.md`, Part 2 (comments, code, tests), PUC Lua 5.1, locals, naming, nil handling, closures in hot paths, table churn.
6. Readability: does a first reader follow it? Names say what a thing is, a function does one job, a comment gives the why or a measurement and never history, the same job is written one way everywhere, nothing is clever where plain would do (`rules.md`, Part 1, rules 7 and 9).
7. Performance and resilience: per-frame or per-event work not cached, a timer where an event exists, work repeated whose inputs did not change; a fact read before its data loaded, a loop over game data with no cap, a value the client may hide read bare (`rules.md`, "Performance", "Resilience").
8. Simplicity: duplication, needless machinery, dead code, a guard for a failure nobody has seen, a one-caller helper whose name carries no idea, a parameter nobody passes (`rules.md`, Part 1, rules 7 and 16).
9. Tests: a spec that cannot fail, restates the code, or only checks that a stand-in was called (`rules.md`, "Tests").

Write a pick list, most severe first. Each finding gives: file:line, what is wrong, the failure scenario (inputs or state, then the wrong result), the fix in a line or two, its size (S, M or L), the risk of the fix (none, spec-covered, needs a gamepad check, needs a mouse check), module or kit, whether Blizzard ships the helper, and the rule. Then write a short "do not do" list: look-alikes that stay as they are, and why. Where a lens finds nothing real, say so. Write no praise and no summary of what the code does.

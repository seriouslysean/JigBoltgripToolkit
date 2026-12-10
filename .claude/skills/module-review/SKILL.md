---
name: module-review
description: Review a toolkit module's change, release candidate or whole module against the kit's standards, clean paths and quality bar - performance, security (taint), the preferred way, why, two antagonist models and alignment with the sibling modules. Use after each committed batch, before every release or Deck copy, and for a full pass on command.
---

# Module review

Review a Jig Boltgrip's Toolkit module the same way every time. Building is `module-build`; proving in game is `module-profile`. Scripts collect the facts; you judge them against the kit's docs and report findings with their sources.

## Read first

From the kit repository (`~/Developer/JigBoltgripToolkit`), the current versions:

- `docs/rules.md`: the rules, each with its evidence and how it is enforced.
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint": what makes Blizzard's UI act without taint, measured (DECK), read in source (SRC) or unverified, and the traps.
- `docs/rules.md`, Part 4: the release checklist.
- `docs/decisions/README.md`: every choice made; never reopen one without new evidence.
- The module's own `AGENTS.md` and `docs/design.md`.

## Steps

1. Collect the facts:

   ```sh
   ~/Developer/JigBoltgripToolkit/tools/review-collect.sh <module-root> [base-ref]
   ```

   Expected: the checks with their exit code, the changed files, and changed lines grouped by topic. A failing check is the first finding.

2. Judge each changed line the script groups, then the rest of the diff, on seven questions. Cite the rule, decision or `file:line` for each answer:
   - **Correct:** does it do what the change says, in every state (none, one, several, the other faction, no data, in combat, under the Gamepad UI and with mouse and keyboard)?
   - **Secure:** does any Blizzard call, open, click or write start in our code? Match it to a clean-paths row. A DECK row is settled; an SRC or UNVERIFIED row needs its section E Deck test before release; a trap (section D) is a finding.
   - **Fast:** is per-row or per-redraw work cached, and events used over timers?
   - **Preferred:** is this Blizzard's form for the job (rules.md, Part 3, "Blizzard's form": read the file it names)? A pattern that departs from it is a finding unless the module's `docs/design.md`, "Departs from Blizzard", records it with a measurement and the owner's approval. A departure that is recorded but not approved is reported as pending, never as settled. What another addon does is not a reason.
   - **Tested for a reason:** does each new or changed spec name the bug or contract it guards, run the module's real files, and assert what a player or the saved file would see (rules.md, "Tests")? A spec that cannot fail, restates the code, or only checks that a stand-in was called is a finding: remove it. Work that only the client can prove (taint, gamepad, timing, cost) is listed as untested in game, not covered by a spec.
   - **Why:** does each comment say what the code cannot, and do docs and records read in one imperative voice?
   - **Needed:** could anything in the change (a comment, a trace, a guard, a helper, a parameter) be removed without loss, by the rules for helpers and guards (rules.md, Part 1, rules 5 and 14)?

3. Run the antagonists (below) on the change. A release runs them once, in the code audit.

4. For a release, also walk `docs/rules.md`, Part 4 line by line, marking each met, not met, or untested in game, and run the code audit below. Judge Part 4's line on sibling addons by Alignment, below.

## Full pass

Run on command, on a whole module at its current head, not only a change.

1. Collect the facts. Against the empty tree every line counts as changed; each topic is capped, so read it as a pointer, not a list:

   ```sh
   ~/Developer/JigBoltgripToolkit/tools/review-collect.sh <module-root> "$(git hash-object -t tree /dev/null)"
   ~/Developer/JigBoltgripToolkit/tools/align-collect.sh <module-root>
   ```

2. Judge every module file in full on the seven questions (Steps, step 2).
3. Walk `docs/rules.md`, Part 4 line by line (Steps, step 4).
4. Run the code audit; the antagonists take the same brief at the same time.
5. Judge alignment (below).
6. Report.

Where each standard is judged:

| Standard | Judged by |
|---|---|
| Code a first reader follows: plain, one place for each thing, standard practice | Questions Why and Needed; audit lenses 5, 6 and 8; rules.md, Part 1, rules 5 and 7, Part 2, "Code" |
| Performance and resilience to the kit's and Blizzard's standards | Question Fast and audit lens 7 for performance; audit lens 7 for resilience; rules.md, "Performance", "Resilience", Part 4, "Fast", "Resilient" |
| Blizzard's way unless a departure is approved with its reason | Question Preferred; audit lens 3; rules.md, Part 1, rule 8, Part 3, "Blizzard's form" |
| Work from data: a measurement, the game's data or Blizzard's source behind each choice | rules.md, Part 1, rules 6 and 8, "Look before designing", "Comments", Part 4, "Correct and honest", "Proven"; audit lens 4; the report's evidence rule |
| No other addon copied, or named as a source, model or comparison | rules.md, Part 1, rule 8, "Look before designing"; decision 0086; conformance; question Preferred |
| Terse imperative docs, kept tidy | rules.md, "Writing", Part 1, rule 7, Part 4, "Kept in order"; decision 0081; conformance; question Why |
| Antagonists on every change | Antagonists, below: set here, not in rules.md |
| The modules read as one author | Alignment |

## Code audit (before a release)

One agent audits, not one per principle: duplication, needless machinery and misplaced responsibility are usually the same code. Research into other projects is not this audit and does not replace it.

1. The agent reads every module file in full, on the nine lenses of [audit-brief.md](audit-brief.md), and writes a pick list, while the antagonists run the same brief. Each finding: files and lines, the failure scenario, the fix in a line or two, size, risk (none, spec-covered, needs a gamepad check, needs a mouse check), module or kit, whether Blizzard ships the helper, and the rule. A "do not do" list names look-alikes that stay separate (rules.md, Part 1, rule 5).
2. A second agent attacks the merged list: each finding is wrong until checked against the source, and a "no reader" claim is verified over tests, tools, docs, the kit and the sibling modules, computed keys included.
3. The owner picks. Each fix is its own commit, with the checks run.

## Antagonists

Two runners attack every change and every full pass, in parallel and read-only: a Claude subagent on the Fable tier, and Grok through xAI's `grok` CLI in a read-only sandbox. A model of another family finds what the one that wrote the code passes over.

- This skill sets the two runners and the Claude tier. Take only each runner's current model id, read-only flags and way of waiting from the machine's runner notes (the `model-crosscheck` skill and the notes it names) or the runner's own help, at run time. Never write an id or a flag into this file.
- A runner that is missing or fails is reported as not run, by name, with its error. Never run another model in its place. The review is then incomplete, and its verdict says so.

1. Export the tree under review into a new empty folder outside the module (`<copy>`), and copy the kit's rules and game notes into it, because a sandboxed runner reads nothing outside its folder. `<base>` is the base the review collected against:

   ```sh
   mkdir -p <copy>/.audit
   git -C <module-root> archive <commit> | tar -x -C <copy>
   cp ~/Developer/JigBoltgripToolkit/docs/rules.md ~/Developer/JigBoltgripToolkit/docs/game.md <copy>/.audit/
   git -C <module-root> diff <base> <commit> -- . ':!Libs' >"<copy>/.audit/change.diff"   # a change only
   ```

2. Fill the placeholders of [audit-brief.md](audit-brief.md): the client version and build from `docs/game.md`, "Audited source"; the module's own states from its `docs/design.md`. The scope is every module file for a full pass or a release; for a change, `.audit/change.diff` and every file it touches. Send the same brief to both runners, each with the copy as its folder.
3. Merge their findings into the code audit's pick list or the review's table, each marked with its runner. Verify every one against the source before reporting it: two models agreeing is not a check.
4. Remove the copy: `rm -rf <copy>`.

## Alignment

The modules read as if one person wrote them (rules.md, Part 1, rules 2 and 7; Part 4, "Kept in order"). Judge shape, never content: a file, heading or command may exist for the module's own job.

1. Read `tools/align-collect.sh`'s output: the module beside each sibling (every folder next to it whose TOC loads the kit's work file), at each one's HEAD.
2. Skip what conformance already fails on (rules.md, "Conformance", "Repository"): the root files, the five docs, the opening section of `AGENTS.md`, the README's Install section, License section and toolkit link, the TOC fields, the CI workflow's pinned call, `scripts/deploy-deck`, the embedded kit and its tests folder, `.pkgmeta`'s exclusions, the license line of each Lua file, a line in `dev.md` for each tool, attributions and other addons' names.
3. Judge the rest from the output, then read the files it points to:
   - **Files:** a job the siblings share (settings, troubleshooting, a seed, its tool) lives in a file of the same name; each extra doc has a reader (rules.md, "Repository").
   - **Docs:** `AGENTS.md` and each doc in `docs/` have the same sections in the same order where their jobs are alike.
   - **Module record:** made the same way (rules.md, "Code", "Module record"); tester fields and commands set in the same files.
   - **Names:** functions in PascalCase and constants in UPPER_CASE (rules.md, Part 2), except names the client or the kit calls; every other kind of name written one way across modules.
   - **Comments:** the opening comments, and the comments of a sample of files read in full, say why in one voice (rules.md, "Comments").
   - **Specs:** named, laid out and titled one way (rules.md, "Tests", "Checks").
4. Two shapes for one job is a finding (Part 1, rule 7). Where rules.md names the shape, the other shape is the fix. Where it does not, list each shape with the modules that use it, and leave the pick to the owner; a count of modules decides nothing.

## Report

One table, most severe first. Never print the whole diff.

| # | File:line | Finding | Rule or source | Evidence | Fix |
|---|---|---|---|---|---|

- Evidence is a measurement, a source line or a check's output, never an impression. What has not been seen in game is "untested", with the smallest Deck or Mac test that would settle it.
- A claim that a change carries no risk names the proof run (rules.md, "Code": the same code with comments stripped, an identical release tree); without one, the change is judged as a behavior change.
- A finding outside the change is listed apart, as existing, not as part of this change.
- Name each antagonist as run or not run, and how many of its findings held.
- End with the verdict: ready, ready after the listed fixes, blocked (by what), or incomplete (the runner not run).

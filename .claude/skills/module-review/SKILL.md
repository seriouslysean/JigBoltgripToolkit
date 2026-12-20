---
name: module-review
description: Review a toolkit module's change, release candidate or whole module against the kit's standards, clean paths and quality bar - performance, security (taint), the preferred way, and why. Use after each committed batch, before every release or Deck copy, and for a full pass on command.
---

# Module review

Review a Jig Boltgrip's Toolkit module the same way every time. Building is `module-build`; proving in game is `module-profile`. A script collects the facts; you judge them against the kit's docs and report findings with their sources.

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
   - **Secure:** does any Blizzard call, open, click or write start in the module's code? Match it to a clean-paths row. A DECK row is settled; an SRC or UNVERIFIED row needs its section E Deck test before release; a trap (section D) is a finding.
   - **Fast:** is per-row or per-redraw work cached, and events used over timers?
   - **Preferred:** is this Blizzard's form for the job (rules.md, Part 3, "Blizzard's form": read the file it names)? A pattern that departs from it is a finding unless the module's `docs/design.md`, "Departs from Blizzard", records it with a measurement and its approval. A departure that is recorded but not approved is reported as pending, never as settled. What another addon does is not a reason.
   - **Tested for a reason:** does each new or changed spec name the bug or contract it guards, run the module's real files, and assert what a player or the saved file would see (rules.md, "Tests")? A spec that cannot fail, restates the code, or only checks that a stand-in was called is a finding: remove it. Work that only the client can prove (taint, gamepad, timing, cost) is listed as untested in game, not covered by a spec.
   - **Why:** does each comment say what the code cannot, and do docs and records read in one imperative voice?
   - **Needed:** could anything in the change (a comment, a trace, a guard, a helper, a parameter) be removed without loss, by the rules for helpers and guards (rules.md, Part 1, rules 7 and 16)?

3. Run the antagonists below on a change of behavior. A release runs them in its code audit.
   - Skip them for a log-only change or an obvious one-line fix. The checks still run, and the PR says why the antagonists did not.

4. For a release, also walk `docs/rules.md`, Part 4 line by line, marking each met, not met, or untested in game, and run the code audit below.

## Code audit (before a release)

One agent audits, not one per principle: duplication, needless machinery and misplaced responsibility are usually the same code. Research into other projects is not this audit and does not replace it.

1. The agent reads every module file in full, on the nine lenses of [audit-brief.md](audit-brief.md), and writes a pick list. Each finding: files and lines, the failure scenario, the fix in a line or two, size, risk (none, spec-covered, needs a gamepad check, needs a mouse check), module or kit, whether Blizzard ships the helper, and the rule. The antagonists below take the same brief, and their findings join the list. A "do not do" list names look-alikes that stay separate (rules.md, Part 1, rule 7).
2. A second agent attacks the list: each finding is wrong until checked against the source, and a "no reader" claim is verified over tests, tools, docs, the kit and the sibling modules, computed keys included.
3. The pick is not the reviewer's; wait for it. Each fix is its own commit, with the checks run.

## Antagonists

Two runners attack a change once, read-only and in parallel. One is a Claude subagent on the Fable tier, the other is Grok. The machine's `model-crosscheck` skill gives the current model ids and flags. The two runners named here stand over that skill's own choice.

1. Export the tree into a new folder outside the module. A sandboxed runner reads nothing else. `<base>` is the `base-ref` of step 1 in "Steps".

   ```sh
   mkdir -p <copy>/.audit
   git -C <module-root> archive <commit> | tar -x -C <copy>
   cp ~/Developer/JigBoltgripToolkit/docs/rules.md ~/Developer/JigBoltgripToolkit/docs/game.md <copy>/.audit/
   git -C <module-root> diff <base> <commit> -- . ':!Libs' ><copy>/.audit/change.diff   # a change only
   ```

   Copy the Blizzard source files the change rests on into `<copy>/.audit/` too, and name them in the brief (its Blizzard files line).

2. Fill [audit-brief.md](audit-brief.md) and send both the same brief.
   - Run Grok with every flag of the machine's command, `--tools read_file,grep,list_dir` included. Without that list it asks for the web or a shell, and a headless run is cancelled there with no findings. It can still exit 0.
   - Count a Grok run only when its JSON has `"stopReason": "end_turn"` and an answer in `text`.
3. Check every finding against the source. Two models agreeing is not a check.
4. Report only what is seen or proven by reading. Remove the copy.
5. Report a runner that did not run by name, with its error. Put no other model in its place.

## Full pass

Run on command, on a whole module at its head.

1. Judge every module file on the seven questions.
2. Walk `docs/rules.md`, Part 4.
3. Run the code audit, with the antagonists on the same brief.
4. Compare the module with two siblings. They must read as one author's work (rules.md, Part 1, rule 9).
   - Compare file names, the sections of `AGENTS.md` and `docs/`, the module record, naming, comments and spec titles.
   - Skip what conformance checks.
   - Two shapes for one job is a finding. Where rules.md names no shape, list both and leave the pick open.
5. Report.

## Report

One table, most severe first. Never print the whole diff.

| # | File:line | Finding | Rule or source | Evidence | Fix |
|---|---|---|---|---|---|

- Evidence is a measurement, a source line or a check's output, never an impression. What has not been seen in game is "untested", with the smallest Deck or Mac test that would settle it.
- A claim that a change carries no risk names the proof run (rules.md, "Code": the same code with comments stripped, an identical release tree); without one, the change is judged as a behavior change.
- A finding outside the change is listed apart, as existing, not as part of this change.
- Name each antagonist as run or not run, and how many of its findings held.
- End with the verdict: ready, ready after the listed fixes, or blocked (by what).

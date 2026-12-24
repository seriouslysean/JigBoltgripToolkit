---
name: module-review
description: Review a toolkit module's change, release candidate or whole module against the kit's standards, clean paths and quality bar - performance, security (taint), the preferred way, and why. Use on each finished batch, before every release or Deck copy, and for a full pass on command.
---

# Module review

Review a module the same way every time. A script collects the facts, and you judge them against the kit's docs and report findings with their sources. Building is `module-build`, and proving in game is `module-profile`.

## Read first

Read the current versions in the toolkit checkout beside the module, `<kit>` below.

- `docs/rules.md`, the rules and their checks, with Part 4 as the release checklist.
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint", with what is measured (DECK), read in source (SRC) or unverified, and the traps.
- `docs/decisions/README.md`, and never reopen a decision without new evidence.
- The module's own `AGENTS.md` and `docs/design.md`.

## Steps

1. Collect the facts.

   ```sh
   <kit>/tools/review-collect.sh <module-root> [base-ref]
   ```

   It prints the checks with their exit code, the changed files and the changed lines by topic. A failing check is the first finding.

2. Judge each line the script groups, then the rest of the diff, on seven questions, citing the rule, decision or `file:line` for each answer.
   - **Correct.** Does it do what the change says in every state (none, one, several, the other faction, no data, in combat, under the Gamepad UI, with mouse and keyboard)?
   - **Secure.** Does any Blizzard call, open, click or write start in the module's code? Match it to a clean-paths row. A DECK row is settled, an SRC or UNVERIFIED row needs its section E Deck test before release, and a trap (section D) is a finding.
   - **Fast.** Is per-row or per-redraw work cached, and are events used over timers?
   - **Preferred.** Is this Blizzard's form for the job (rules.md, "Blizzard's form", and the file it names)? A departure is a finding unless the module's `docs/design.md`, "Departs from Blizzard", records it with a measurement and approval. Report a recorded departure not yet approved as pending.
   - **Tested for a reason.** Does each new or changed spec name the bug or contract it guards and meet rules.md, "Tests"? Remove a spec that cannot fail, restates the code or only checks that a stand-in was called. List work only the client can prove (taint, gamepad, timing, cost) as untested in game.
   - **Why.** Does each comment say what the code cannot, and do docs and records read in one imperative voice?
   - **Needed.** Could a comment, trace, guard, helper or parameter be removed without loss (rules.md, Part 1, rules 7 and 16)?
3. Run the outside review below once on a finished batch that changes behavior. A release needs one only for what no batch review covered.
   - Never run it on each commit or small change. A small change waits for the batch it belongs to.
   - Skip it for a batch with no change of behavior and for a kit update, which the kit's own review covers, and say in the PR why it did not run.
4. For a release, mark each line of rules.md, Part 4, as met, not met or untested in game, and run the code audit.

## Code audit

Run it before a release, with one auditing agent rather than one per principle, because duplication, needless machinery and misplaced responsibility are usually the same code. Research into other projects does not replace it.

1. The agent reads every module file in full on the nine lenses of [audit-brief.md](audit-brief.md) and writes a pick list.
   - Each finding gives files and lines, the failure scenario, the fix in a line or two, size, risk (none, spec-covered, needs a gamepad check, needs a mouse check), module or kit, whether Blizzard ships the helper and the rule.
   - An outside review still due (step 3 above) takes the same brief, and its findings join the list.
   - A "do not do" list names look-alikes that stay separate (rules.md, Part 1, rule 7).
2. A second agent attacks the list. Treat each finding as wrong until checked against the source, and verify a "no reader" claim over tests, tools, docs, the kit and the sibling modules, computed keys included.
3. Wait for the pick, which is not the reviewer's to make.
4. Make each fix its own commit with the checks run.

## Outside review

One model that did not write the batch attacks it once, read-only. Take the current model IDs and flags from the machine's cross-check setup.

- Take the first eligible one of Grok, Codex and Fable. One that wrote the change, has no allowance left or failed its run is not eligible.
- Never run two outside reviewers on one batch, or the same one twice.
- Never wait for an allowance to reset.
- Run Grok and Codex as the machine's cross-check setup says. Start Fable as a fresh subagent on the `fable` model, with the filled brief and nothing else.
- Add a subagent on another Claude model when it helps, but never count it as the outside review.
- Report the review as blocked when no eligible one is left, and do not call the change ready.

1. Export the tree into a new folder outside the module, because a sandboxed runner reads nothing else. `<base>` is the `base-ref` of step 1 above.

   ```sh
   mkdir -p <copy>/.audit
   git -C <module-root> archive <commit> | tar -x -C <copy>
   cp <kit>/docs/rules.md <kit>/docs/game.md <copy>/.audit/
   git -C <module-root> diff <base> <commit> -- . ':!Libs' ><copy>/.audit/change.diff   # a change only
   ```

2. Copy the Blizzard source files the change rests on into `<copy>/.audit/` and name them in the brief's Blizzard files line.
3. Fill [audit-brief.md](audit-brief.md), with the absolute path of `<copy>`, and send it to the reviewer.
   - Run Grok with every flag of the machine's cross-check command, `--tools read_file,grep,list_dir` included. Without that list it asks for the web or a shell, and a headless run is cancelled there with no findings, sometimes with exit 0.
   - Count a Grok run only when its JSON has `"stopReason": "end_turn"` and an answer in `text`.
   - When a reviewer fails, note its name and error and send the same brief to the next eligible one.
4. Check every finding against the source, because a model's word is not a check.
5. Fix what holds and prove each fix with a test, with no second review. Put a fix that changes the design in the next batch's review.
6. Report only what is seen or proven by reading.
7. Remove the copy once a review is in or no eligible reviewer is left.

## Full pass

Run it on command, on a whole module at its head.

1. Judge every module file on the seven questions.
2. Walk rules.md, Part 4.
3. Run the code audit, with the outside review on the same brief.
4. Compare the module with two siblings, because they must read as one author's work (rules.md, Part 1, rule 9).
   - Compare file names, the sections of `AGENTS.md` and `docs/`, the module record, naming, comments and spec titles.
   - Skip what conformance checks.
   - Report two shapes for one job, and where rules.md names no shape, list both and leave the pick open.
5. Report.

## Report

Give one table, most severe first, and never print the whole diff.

| # | File:line | Finding | Rule or source | Evidence | Fix |
|---|---|---|---|---|---|

- Make the evidence a measurement, a source line or a check's output, never an impression.
- Call what has not been seen in game "untested", with the smallest Deck or Mac test that would settle it.
- Name the proof run for a claim that a change carries no risk (rules.md, "Code"), and judge it as a behavior change without one.
- List a finding outside the change apart, as existing.
- Name the outside reviewer that ran, with how many of its findings held, and each one passed over, with the reason or its error.
- End with the verdict, which is ready, ready after the listed fixes, or blocked and by what.

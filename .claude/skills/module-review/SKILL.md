---
name: module-review
description: Review a toolkit module's change or release candidate against the kit's standards, clean paths and quality bar - performance, security (taint), the preferred way, and why. Use after each committed batch and before every release or Deck copy.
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
   - **Secure:** does any Blizzard call, open, click or write start in our code? Match it to a clean-paths row. A DECK row is settled; an SRC or UNVERIFIED row needs its section E Deck test before release; a trap (section D) is a finding.
   - **Fast:** is per-row or per-redraw work cached, and events used over timers?
   - **Preferred:** is this Blizzard's form for the job (rules.md, Part 3, "Blizzard's form": read the file it names)? A pattern that departs from it is a finding unless the module's `docs/design.md`, "Departs from Blizzard", records it with a measurement and the owner's approval. A departure that is recorded but not approved is reported as pending, never as settled. What another addon does is not a reason.
   - **Tested for a reason:** does each new or changed spec name the bug or contract it guards, run the module's real files, and assert what a player or the saved file would see (rules.md, "Tests")? A spec that cannot fail, restates the code, or only checks that a stand-in was called is a finding: remove it. Work that only the client can prove (taint, gamepad, timing, cost) is listed as untested in game, not covered by a spec.
   - **Why:** does each comment say what the code cannot, and do docs and records read in one imperative voice?
   - **Needed:** could anything in the change (a comment, a trace, a guard, a helper, a parameter) be removed without loss, by the rules for helpers and guards (rules.md, Part 1, rules 5 and 14)?

3. For a release, also walk `docs/rules.md`, Part 4 line by line, marking each met, not met, or untested in game, and run the code audit below.

## Code audit (before a release)

One agent audits, not one per principle: duplication, needless machinery and misplaced responsibility are usually the same code. Research into other projects is not this audit and does not replace it.

1. The agent reads every module file in full, on the nine lenses of [audit-brief.md](audit-brief.md), and writes a pick list. Each finding: files and lines, the failure scenario, the fix in a line or two, size, risk (none, spec-covered, needs a gamepad check, needs a mouse check), module or kit, whether Blizzard ships the helper, and the rule. A "do not do" list names look-alikes that stay separate (rules.md, Part 1, rule 5).
2. A second agent attacks the list: each finding is wrong until checked against the source, and a "no reader" claim is verified over tests, tools, docs, the kit and the sibling modules, computed keys included.
3. The owner picks. Each fix is its own commit, with the checks run.

### Other model families (optional)

A model of another family finds what the family that wrote the code passes over. Add it when the session has such runners; the audit is complete without them.

1. Make a read-only copy of the module at the commit under audit, and copy the kit's rules and game notes into it, because a sandboxed runner reads nothing outside its folder:

   ```sh
   git -C <module-root> worktree add --detach <copy> <commit>
   mkdir <copy>/.audit
   cp ~/Developer/JigBoltgripToolkit/docs/rules.md ~/Developer/JigBoltgripToolkit/docs/game.md <copy>/.audit/
   ```

2. Fill the placeholders of [audit-brief.md](audit-brief.md) and send the same brief to each runner in parallel, read-only, with the copy as its folder.
3. Merge the lists into step 1's pick list, each finding marked with the model that found it. Step 2 then checks every one: two models agreeing is not a check.
4. Remove the copy: `git -C <module-root> worktree remove --force <copy>`.

## Report

One table, most severe first. Never print the whole diff.

| # | File:line | Finding | Rule or source | Evidence | Fix |
|---|---|---|---|---|---|

- Evidence is a measurement, a source line or a check's output, never an impression. What has not been seen in game is "untested", with the smallest Deck or Mac test that would settle it.
- A claim that a change carries no risk names the proof run (rules.md, "Code": the same code with comments stripped, an identical release tree); without one, the change is judged as a behavior change.
- A finding outside the change is listed apart, as existing, not as part of this change.
- End with the verdict: ready, ready after the listed fixes, or blocked (by what).

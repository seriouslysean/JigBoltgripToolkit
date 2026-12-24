---
name: client-audit
description: Audit a WoW Forever client update across the kit and every module - new and removed API, new restrictions, deprecations, global strings, changed hook targets and moved source citations. Use on each client update and whenever Gethe/wow-ui-source's forever branch moves.
---

# Client audit

Audit each client update the same way every time. A script collects what Blizzard's source changed and where toolkit code meets it, and you judge each item against the source and the kit's docs and report with sources.

## When

- Each Forever client update (a new build in `version.txt` on Gethe/wow-ui-source `forever`).
- Each new commit on that branch, even within one build, because Blizzard's UI files change between builds too.

## Read first

Read the current versions in the toolkit checkout beside the modules, `<kit>` below.

- `docs/game.md`, the client facts and "Audited source", the last audited commit.
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint", the taint-free patterns and the Blizzard lines they rest on.
- `docs/rules.md`, "Conformance", for what `tests/deprecated.lua` feeds.
- `docs/decisions/README.md`, and never reopen a decision without new evidence.
- Each module's own `docs/design.md`.

## Steps

1. Collect the facts.

   ```sh
   <kit>/tools/client-audit.sh -o reports/client-audit-<new build>.md [--strings] [old-ref [new-ref]]
   ```

   - It writes one report in five sections in a few seconds.
   - With no refs it runs from the recorded commit to `origin/forever`.
   - `WOW_UI_SOURCE` names the source clone (default `${XDG_CACHE_HOME:-~/.cache}/wow-ui-source`, cloned when missing).
   - `--strings` reads Ketho's global strings over the network.
   - `reports/` is not tracked.

2. Read the report top down. Section 1 says how big the update is, 2 and 3 what changed, 4 what of it the toolkit uses and 5 what to check again in game.

3. Judge each row of section 4 and each section 3 change, citing the Blizzard `file:line` at the new ref.
   - **Calls.** A removed function is a break, and so is a new argument, return or flag (`HasRestrictions`, `SecretArguments` tightened to `AllowedWhenUntainted`, `IsProtectedFunction`) where a toolkit call meets it. Say which.
   - **Hooks.** For a target whose file changed, read the function at both refs and check that it still runs at the moment the toolkit relies on, with the same arguments. "Find by hand" rows are engine functions or set on a frame, so check that they still exist.
   - **Citations.** Fix the line numbers the report maps ("now 1783-1796"). Read the cited code again for a citation "inside a changed hunk", and set a clean-paths row resting on it back to SRC until a Deck test confirms it.
   - **Deprecations.** A name added to the list is a call conformance now rejects, and a removed one is gone from the client or native now.
   - **New API.** Note only what replaces something the toolkit does by hand or what a rule would prefer (rules.md, Part 1, rules 3 and 10).

4. Update the generated lists with their tools, never by hand, and run the specs that read them.

   ```sh
   lua tools/deprecated.lua <source>/Interface/AddOns "<version, e.g. 1.60.1 (71139)>"
   lua tools/global-strings.lua <Ketho forever commit>
   lua tools/client-api.lua <source>
   ```

5. Fix the kit's own items in the kit, and send whoever works on each module its rows with the finding, the source line and the fix. Never edit a module from the kit.

6. Move "Audited source" in `docs/game.md` to the new commit and build, and commit it with the regenerated lists.

7. Leave each section 5 row as it is until it is measured again on the new build, and then update the note's build and date.

## Report

One table, breaks first. Never paste the whole report.

| # | Where the toolkit uses it | What changed | Source at the new ref | Impact | Action |
|---|---|---|---|---|---|

- Judge impact as break, risk, citation only or none from the source read at both refs, never an impression.
- Name who acts, which is the kit, a module (with what was sent) or the smallest Deck test.
- End with the commit range audited, the counts per section and the new "Audited source" line.

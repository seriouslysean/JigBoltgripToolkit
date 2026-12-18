---
name: module-build
description: The method of building in a Jig Boltgrip's Toolkit module - Blizzard's form first, departures approved and recorded, the real code path, the smallest proper fix, what belongs in the kit. Use before writing or changing a pattern or a feature in a module.
---

# Module build

Build in a Jig Boltgrip's Toolkit module the same way every time. Proving a build in game is `module-profile`; reviewing the batch is `module-review`.

## Read first

From the kit repository (`~/Developer/JigBoltgripToolkit`), the current versions:

- `docs/rules.md`: Part 1 (ethos), Part 2 (Lua, "Tests"), and Part 3 ("Blizzard's form", "Gamepad UI", "Versions").
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint": what makes Blizzard's UI act without taint.
- `docs/decisions/README.md`: every choice made; never reopen one without new evidence.
- The module's own `AGENTS.md` and `docs/design.md`.

## Steps

1. Find Blizzard's form for the job, and list what its equivalent does for the player (rules.md, "Look before designing"). Read the row in rules.md, Part 3, "Blizzard's form", then the file it names in the UI source (`~/.cache/wow-ui-source`, branch `forever`) and the client's API documentation tables, and use that form. Take sizes and positions from the module's measured layout record of the live frame, not from reading Blizzard's XML (rules.md, Part 1, rule 8). What another addon does is not a reason.

2. A departure from Blizzard's form needs a measured reason and approval before anything is built on it. Record it in the module's `docs/design.md`, "Departs from Blizzard": what Blizzard does, what the module does, the measurement with build and device, the approval with its date, and what would let the module return. A departure not yet approved is reported as pending, never as settled.

3. Before building a design that other work will rest on (a data shape, a wire change, the saved-data layout, anything shared), have a separate agent attack it, with the code and not your conclusion. Report what survived and what changed.

4. Build the real implementation in the real code path. An alternative lives on a branch, never behind a runtime toggle or a debug switch. To learn whether an approach works in game, deploy the real one, never a stand-in.

5. Build the smallest version of the proper fix, at its cause. Nothing custom without a real need; solve no case that cannot occur; count a case that other developers' shipped code handles as a real case. Write a comment only where the code cannot say it (rules.md, "Comments"), and a trace only to answer an open in-game question, removed once it is answered (rules.md, "Working build").

6. Put shared code in the kit only when two or more modules already need it, and only code of the same semantics (rules.md, Part 1, rule 7); until then it stays in the module and the module's docs say so. The kit's core changes only by adding (rules.md, "Versions").

7. Explore player-facing words in drafts, and ship only an approved one. Offer options with a recommendation; do not decide them (`docs/voice.md` in the module). Write a chat line with the `module-voice` skill.

8. Tests: a spec only for a named bug, seen to fail with the code broken; nothing offline for what only the client decides (rules.md, "Tests", "Prove each new test can fail" and "Never test offline what only the client decides").

9. Before a commit, `scripts/check` exits 0, read by its exit code. Before a push, a tag or a release, an explicit yes, each time.

10. Hand over: `module-profile` to prove the build in game, `module-review` for the batch.

## Report

What was built and which Blizzard form it follows (file); each departure with its status (approved with date, or pending); what the attacking agent found; the checks with their exit codes; what only the game can settle.

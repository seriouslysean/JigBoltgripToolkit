---
name: module-build
description: The method of building in a Jig Boltgrip's Toolkit module - Blizzard's form first, departures approved and recorded, the real code path, the smallest proper fix, what belongs in the kit. Use before writing or changing a pattern or a feature in a module.
---

# Module build

Build in a module the same way every time. Proving a build in game is `module-profile`, and reviewing the batch is `module-review`.

## Read first

Read the current versions in the toolkit checkout beside the module.

- `docs/rules.md`, Part 1, Part 2 (Lua and "Tests") and Part 3 ("Blizzard's form", "Gamepad UI", "Versions").
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint".
- `docs/decisions/README.md`, and never reopen a decision without new evidence.
- The module's own `AGENTS.md` and `docs/design.md`.

## Steps

1. Find Blizzard's form for the job.
   - List what Blizzard's equivalent does for the player (rules.md, "Look before designing").
   - Read the row in rules.md, "Blizzard's form", then the file it names in the UI source (`~/.cache/wow-ui-source`, branch `forever`) and the client's API documentation tables, and use that form.
   - Take sizes and positions from the module's measured layout record of the live frame, not from reading Blizzard's XML.
2. Get a measured reason and the maintainer's approval before building on a departure from Blizzard's form.
   - Record it as rules.md, Part 1, rule 10, says.
   - Report a departure not yet approved as pending, never as settled.
3. Have a separate agent attack a design that other work will rest on, such as a data shape, a wire change, the saved-data layout or anything shared.
   - Give it the code, not your conclusion.
   - Report what survived and what changed.
4. Build the real implementation in the real code path.
   - Keep an alternative on a branch, never behind a runtime toggle or a debug switch.
   - Deploy the real one, never a stand-in, to learn whether an approach works in game.
5. Build the smallest version of the proper fix, at its cause.
   - Solve no case that cannot occur, and count a case that other developers' shipped code handles as real.
   - Write a comment only where the code cannot say it (rules.md, "Comments").
   - Add a trace only to answer an open question (rules.md, "Working build").
6. Put shared code in the kit only when two or more modules already need it and only code of the same semantics.
   - Until then, keep it in the module and say so in the module's docs.
   - Change the kit's core only by adding (rules.md, "Versions").
7. Explore player-facing words in drafts and ship only an approved one.
   - Offer options with a recommendation and leave the choice open (`docs/voice.md` in the module).
   - Write a chat line with the `module-voice` skill.
8. Write a spec only for a named bug, and see it fail with the code broken (rules.md, "Tests", rules 10 and 12).
9. Run the specs that cover the change before a commit, and leave `scripts/check` to the push.
10. Get an explicit yes before each push, tag and release.
11. Hand over to `module-profile` to prove the build in game and to `module-review` for the batch.

## Report

- What was built and which Blizzard form it follows, with its file.
- Each departure with its status, approved with a date or pending.
- What the attacking agent found.
- The checks with their exit codes.
- What only the game can settle.

---
name: module-profile
description: The method of debugging, validating and testing a toolkit module in game on the Deck - one question per run, a working build, the log read back and judged by Blizzard's own measures. Use to debug or profile a module in game, measure a change's cost, explain a slow or blocked action, or settle what only the game can.
---

# Module profile

Debug and prove a Jig Boltgrip's Toolkit module in game the same way every time. A script collects the log; you read it in a fixed order and judge it by the game's own measures. How the thing is built is `module-build`; reviewing a batch is `module-review`.

## Read first

From the kit repository (`~/Developer/JigBoltgripToolkit`), the current versions:

- `docs/rules.md`: "Performance" (what the game judges by, the tiers), "Working build helpers", "Working build", "Tester build".
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint": what makes Blizzard's UI act without taint.
- The module's own `docs/design.md` and the kit's `game.md`: what has been seen, so a run does not repeat one.

## Steps

1. State the question the run answers before deploying anything, and what the log must show for yes and for no. A run without one is not started.

2. Add a bounded trace line only when it answers that question, and name the question in the module's `Troubleshooting.lua` (rules.md, "Working build"). What is deployed is the real code path (`module-build`, step 4); never a stand-in behind a switch.

3. Deploy a working build with `scripts/deploy-deck` from any checkout or worktree of the module. The script names the Deck folder from the `.toc`.

4. In game, the owner does one action per message from you. A development command is typed with the Deck's on-screen keyboard. Other addons are disabled when attributing taint or cost. The owner logs out to save the log.

5. Collect the session once the owner says they have played or asks for it. The first command is the only one that logs in to the Deck, and it copies every module's log:

   ```sh
   ~/Developer/JigBoltgripToolkit/tools/deck-pull.sh
   ~/Developer/JigBoltgripToolkit/tools/deck-session.sh <module-folder-name> [commit-prefix]
   ```

   Expected: the session header, events by name, faults with their stacks, `slow frame` and `peak rose` lines, timings by `max_ms`, the `cpu` and `memory` lines, tier counts, and the log's path last. The first fails if the Deck is unreachable, the second if no session names the commit. Read the session by its header's commit and date. Never quote a character name. When the owner says they "capped" something, it is a Steam capture: read the newest file in `~/.local/share/jig-boltgrip-toolkit/deck/game/<app id>/screenshots/` and match it to the log by the time in its name (rules.md, "Working build").

6. Read in this order:
   - Errors and blocked actions with their stacks. A refusal names Blizzard's own function: read that function in the UI source (`~/.cache/wow-ui-source`, branch `forever`) before guessing.
   - The `cpu` line and its tiers (`over_5ms`, `over_10ms`, `over_50ms`, `over_100ms`). It can miss the module's work or hold another's (rules.md, "Performance"), so the `slow frame` and `timing` lines decide.
   - Each `peak rose` against its `timed_ms`: a large `to_ms` beside a small `timed_ms` is code the kit does not time (hooks, frame scripts, template setup, tooltip callbacks).
   - Then the `slow frame` parts and the `timing` lines by `max_ms`.

7. Judge by Blizzard's measures (rules.md, "Performance"): repeated work against one-offs, the tiers, and the game's own performance warning never firing. A hitch or a freeze is always looked into.

8. Change one thing per build, and time the suspected part by itself so the trace can tell which change mattered. Compare builds by the same lines in a small table (build, the same action, the same numbers).

9. Check the known causes first; each has its evidence:
   - A frame created inside a shown hierarchy: 6 to 19 ms a frame, against about 0.16 ms under a hidden holder (rules.md, "Performance").
   - Work done while a Blizzard window is opening (the module's `docs/design.md`, "Window of frames").
   - A rebuild per event instead of one coalesced pass (`lib:Coalesce`, rules.md, "Working build helpers").
   - A cached list of Blizzard's buttons not refreshed after the list changes (`SmartNavigation`'s button groups).
   - Methods written by addon code called by Blizzard's secure navigation (`EnsureIsSecure`; rules.md, "Gamepad UI").

10. Release checks only the game can settle, each recorded with its build: mouse and keyboard and gamepad both; combat; a dungeon; two players for sharing; a real saved file carried through an upgrade.

11. Record what was seen, a game fact in the kit's `game.md` and a module's result in its `docs/design.md`, as a seen-in-game record: client build, device and input, the steps to reproduce, what happened with the stack or the numbers, the date, and how to retest. A guess is labelled a guess.

## Report

One table of before and after. Then what is confirmed, what is still unexplained and how it is now tracked (the `peak rose` line, a named timing), and what the owner is to do next.

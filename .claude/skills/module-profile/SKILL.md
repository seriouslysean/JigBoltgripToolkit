---
name: module-profile
description: The method of debugging, validating and testing a toolkit module in game on the Deck - one question per run, a working build, the log read back and judged by Blizzard's own measures. Use to debug or profile a module in game, measure a change's cost, explain a slow or blocked action, or settle what only the game can.
---

# Module profile

Debug and prove a module in game the same way every time. A script collects the log, and you read it in a fixed order and judge it by the game's own measures. Building is `module-build`, and reviewing a batch is `module-review`.

## Read first

Read the current versions in the toolkit checkout beside the module, `<kit>` below.

- `docs/rules.md`, "Performance", "Working build helpers", "Working build" and "Builds for players".
- `docs/game.md`, "Clean paths: make Blizzard's UI act without taint" and "Profiler".
- `docs/setup.md`, for test copies, Deck logs and captures.
- The module's own `docs/design.md` and the kit's `docs/game.md`, so a run does not repeat what has been seen.

## Steps

1. State the question the run answers and what the log must show for yes and for no, before deploying anything. Start no run without them.
2. Add a bounded trace line only when it answers that question, and name the question in the module's `Troubleshooting.lua` (rules.md, "Working build").
3. Deploy a working build with `scripts/deploy-deck`, or `scripts/deploy-mac` on the Mac, from any checkout or worktree of the module.
4. Ask the player to do one action per message.
   - A development command is typed with the Deck's on-screen keyboard.
   - Disable other addons when attributing taint or cost.
   - The player logs out to save the log.
5. Collect the log once play on the Deck is over, or when asked.

   ```sh
   <kit>/tools/deck-pull.sh
   <kit>/tools/deck-session.sh <module-folder-name> [commit-prefix]
   ```

   - Only the first command logs in to the Deck, and it copies every module's log.
   - The second prints the session header, events by name, faults with their stacks, `slow frame` and `peak rose` lines, timings by `max_ms`, the `cpu` and `memory` lines, tier counts and the log's path.
   - The first fails if the Deck is unreachable, and the second if no session names the commit.
   - Read the session by its header's commit and date.
   - Never quote a character name.
   - Read the newest capture and match it to the log by the time in its name ([setup.md](../../../docs/setup.md), "Captures").
6. Read in this order.
   1. Errors and blocked actions with their stacks. A refusal names Blizzard's own function, so read it in the UI source (`~/.cache/wow-ui-source`, branch `forever`) before guessing.
   2. The `cpu` line and its tiers (`over_5ms`, `over_10ms`, `over_50ms`, `over_100ms`). It can miss the module's work or hold another's, so the `slow frame` and `timing` lines decide.
   3. Each `peak rose` against its `timed_ms`. A large `to_ms` beside a small `timed_ms` is code the kit does not time, such as hooks, frame scripts, template setup and tooltip callbacks.
   4. The `slow frame` parts and the `timing` lines by `max_ms`.
7. Judge by Blizzard's measures (rules.md, "Performance").
   - Separate repeated work from one-offs, apply the tiers and expect no performance warning from the game.
   - Always look into a hitch or a freeze.
8. Change one thing per build, and time the suspected part by itself so the trace can tell which change mattered.
9. Compare builds by the same lines in a small table of build, action and numbers.
10. Check the known causes first.
    - A frame created inside a shown hierarchy (game.md, "Profiler").
    - Work done while a Blizzard window is opening (the module's `docs/design.md`, "Window of frames").
    - A rebuild per event instead of one coalesced pass (`lib:Coalesce`).
    - A cached list of Blizzard's buttons not refreshed after the list changes (`SmartNavigation`'s button groups).
    - Methods written by addon code called by Blizzard's secure navigation (`EnsureIsSecure`, rules.md, "Gamepad UI").
11. Check what only the game can settle before a release, each recorded with its build.
    - Mouse and keyboard and gamepad.
    - Combat.
    - A dungeon.
    - Two players for sharing.
    - A real saved file carried through an upgrade.
12. Record what was seen, a game fact in the kit's `game.md` and a module's result in its `docs/design.md`.
    - Give the client build, device and input, the steps, what happened with the stack or numbers, the date and how to retest.
    - Label a guess as a guess.

## Report

- One table of before and after.
- What is confirmed.
- What is still unexplained and how it is now tracked, such as the `peak rose` line or a named timing.
- What the player is to do next.

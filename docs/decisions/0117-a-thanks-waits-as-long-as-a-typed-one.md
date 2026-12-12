# 0117. A thanks waits as long as a typed one

- Date: 2026-12-12
- Status: accepted, not checked in game
- Scope: Buffulator
- Kind: thanks
- Supersedes: the ranges in 0013 and 0097, and the restart rule in 0014

## Context

A product choice. Quick at 2 to 4 seconds and Relaxed at 3 to 5 often thanked a player who had already run past. A second buff from the same player started the wait over.

## Decision

Quick waits 1.5 to 2.5 seconds. Relaxed waits 2.5 to 3.5. A second buff from the same player leaves the wait alone. A buff from another player restarts it.

## Reasons

- The thanks has to look typed. Reacting, choosing and typing `/ty` takes about 1.5 to 1.7 seconds at the fastest (sources in Buffulator `docs/design.md`, "Thanks"). Noticing the buff takes longer, by an estimated 0.5 to 1 second.
- Two players running at each other close about 14 yards a second (7 each, not measured in Forever). One who buffs you from 30 yards passes in about 2 seconds.

## Rejected

- Quick at 1 to 2 seconds: faster than typing, and 1 to 3 felt instant in play (0097).
- Relaxed up to 4 seconds: too long.
- Timing by distance: not known to read for a stranger, and much code for one emote.

## Versions

- Buffulator `4e2d82f`
- client 1.60.1 (71346)

## Tests

- `tests/behavior_spec.lua`, "waits ... seconds on Quick at the random draw ..." and "has sent ... thanks by the first buff's wait when a second comes from ...".

## Reopen if

- Quick feels instant in play.
- Forever's run speed or buff range differs.

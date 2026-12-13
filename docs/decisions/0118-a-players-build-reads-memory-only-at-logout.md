# 0118. A player's build reads memory only at logout

- Date: 2026-12-12
- Status: accepted, cost not yet measured in game
- Scope: kit, every module
- Kind: performance

## Context

Every build called `UpdateAddOnMemoryUsage` 10 seconds after a login or reload, for the `memory` line's growth. The game reads every addon in that one frame.

## Decision

A tester build reads memory only at logout. Its `memory` line has no login figure and no growth. A working build still reads it after login and times it as `memory reading`.

## Reasons

- On the Deck, 18 frames that the kit did not time fell 8 to 10 seconds after a session began. They took 34.2 to 46.8 ms, median 38.9 (six modules, 2026-12-08 to 2026-12-12). The reading falls at that moment. The match is strong, but the call itself was never timed.
- Two display frames at 60 Hz are 33 ms, so a player would see it.
- At logout nothing is being played.

## Rejected

- Reading it later in play: the same frame at a worse time.
- Dropping it from every build: memory growth has to be measured somewhere.

## Versions

- kit `MINOR` 138
- client 1.60.1 (71346)

## Tests

- `tests/loadorder_spec.lua`, "a tester build reads memory only at logout" and "a working build reads memory after login too, and times it".
- In game: the next working-build session's `timing name="memory reading"`. Not run yet.

## Reopen if

- The timed reading costs under 5 ms on the Deck. Then the unexplained frames have another cause.

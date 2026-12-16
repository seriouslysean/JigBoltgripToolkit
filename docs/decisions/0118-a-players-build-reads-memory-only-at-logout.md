# 0118. A player's build reads memory only at logout

- Date: 2026-12-12
- Status: accepted, measured on the Steam Deck
- Scope: kit, every module
- Kind: performance

## Context

Every build called `UpdateAddOnMemoryUsage` 10 seconds after a login or reload, for the `memory` line's growth. The game reads every addon in that one frame.

## Decision

A tester build reads memory only at logout. Its `memory` line has no login figure and no growth. A working build still reads it after login and times it as `memory reading`.

## Reasons

- On the Deck, 18 frames of 34.2 to 46.8 ms, median 38.9, came within a second after a logged reading (seven modules' logs, 2026-12-07 to 2026-12-12). The kit timed almost none of them. No other such frame fell 7 to 13 seconds into a session. The call itself was first timed after this decision (Tests).
- Two display frames at 60 Hz are 33 ms, so a player would see it.
- The logout reading also runs on a reload. A loading screen follows both.

## Known gap

- The reading stops only when every installed module has `MINOR` 138. One older module still makes it for all.

## Rejected

- Reading it later in play: the same frame at a worse time.
- Dropping it from every build: memory growth has to be measured somewhere.

## Versions

- kit `MINOR` 138
- client 1.60.1 (71346)

## Tests

- `tests/loadorder_spec.lua`, "a tester build reads memory only at logout" and "a working build reads memory after login and every round outside a fight, once for all modules, and times it" (renamed in 0130).
- In game: `timing name="memory reading"` read 46.7 ms in one frame, 10 seconds after a reload (Deck, 2026-12-12).

## Reopen if

- The one module that logs a `memory reading` in a session shows under 5 ms on the Deck. Then the unexplained frames have another cause.

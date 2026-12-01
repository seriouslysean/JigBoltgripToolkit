# 0003. A split always advances; no frame of ours over 5 ms

- Date: 2026-11-26
- Status: accepted, the 5 ms bar for first opens superseded by the tiers (`docs/standards.md`, "Performance")
- Scope: all modules
- Kind: performance

## Context

Work too big for one frame is spread across frames. An earlier draft gave up after a time cap.

## Decision

Work spread across frames moves forward at least one item a frame, sized to the 5 ms bar, and never gives up on a timer. A Blizzard call that must stay in one frame is a named atomic exception, logged as such.

The bar covers normal play, first opens included. Login is not held to it: its first 10 s are measured and reported apart, and worked on only when they can be noticed. Whether a login frame shows or is hidden by the loading screen is not measured.

## Reasons

- A time cap starves slower hardware: the work never finishes there (`docs/standards.md`, "Performance").

## Rejected

- A give-up cap on time or attempts for splits.

## Versions

- JigBoltgripToolkit `1284623`, `9dca153`
- client 1.60.1 (71139)

## Tests

- `tools/perf-deck` exits 1 for any logged frame over 5 ms. Deck run: pending.
- Login, Deck, 2026-11-28, peak in the first 10 s, two logins each: Recipe Vacuum 5.3 and 3.4 ms, Buffulator 5.1 and 2.4, Sparklescope 6000 4.1 and 2.4, Tackletron 6.3 and 10.6 (the 10.6 with the pole on; 41.8 to 43.9 before its burst fix). `tools/perf-deck` does not separate login from play yet, so a login frame still makes it exit 1.

## Reopen if

A frame budget other than 5 ms is shown to matter on the Deck.

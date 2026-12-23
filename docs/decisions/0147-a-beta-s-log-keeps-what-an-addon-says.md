# 0147. A beta's log keeps what an addon says

- Date: 2026-12-23
- Status: accepted, not checked in game
- Scope: kit, every module
- Kind: log
- Builds on: 0135, on the three log levels

## Context

A player who sends a log often says what they saw in chat, and the log held none of it. Whether a line had shown, and when, could only be worked out from the events around it.

## Decision

- Every line an addon says in chat is a `said` line in its own log, in a beta and a working build. A release writes none.
- The line is the words before their arguments go in, so a player's name given to a line is never kept.
- Each addon's log stands alone. A player may run one addon or all of them, and `/boltgrip log` already shows every log in one window to copy.

## Rejected

- One log for all the addons: a player with one addon would need the rest of it explained, and the busiest addon would push the others out.
- The finished line with names swapped for labels: more work for each line, and a name the swap misses is kept.

## Known gaps

- A name written into the words, not passed as an argument, is kept.
- The command help is one line, its heading.
- A working build's `lib:Debug` lines are for whoever is testing it, and are not kept.

## Versions

- Kit MINOR 160, `Work.lua`

## Tests

- `tests/loadorder_spec.lua`: a voiced line, a plain notice, one said before the log starts, the help and the options directions are kept in a beta and a working build and not in a release, and a name given to a line is in none of them.

## Reopen if

- A log is hard to read because of its `said` lines.

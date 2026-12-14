# 0109. A required line always speaks

- Date: 2026-12-09
- Status: accepted, each line's kind not yet settled
- Scope: all modules
- Kind: chat
- Supersedes: 0043
- Amends: 0102, its first point

## Context

A product choice, 2026-12-09. 0043 gives a switch to a line that repeats. A fault that repeats would go silent with the rest.

## Decision

- A required line is one the player must know or act on. It always speaks.
- Show Chat Alerts turns off every other line a module says on its own, whether it repeats or not. It is on by default.
- A fault said at load is required.
- A once-only line is required when it is the only place a player is told why something does not work (2026-12-14). Sparklescope's dungeon line is one.

## Reasons

- A line the player must act on cannot hang on a switch for the device's chatter.
- A save that cannot be read holds the switch too.
- Nothing else in the game explains a missing sparkle in a dungeon. Unsaid, it looks like a bug.

## Rejected

- The switch by repetition (0043).

## Known gaps

- No list says which lines are required, beyond faults at load and Sparklescope's dungeon line. Settle a line's kind when it is written or changed.
- Not settled, whether any other once-only line is required, such as one that greets a first use. 0038 gives Omniadjustor's no switch, by 0043.
- Bindarang, Buffulator and Omniadjustor have no Show Chat Alerts row.

## Versions

- Recipe Vacuum `5591200`, `Voice.lua` (`savedRepaired`, `savedNewer`)

## Tests

- none in the kit.

## Reopen if

- A required line comes so often that players ask to turn it off.
- Players say the dungeon line is unwanted with Show Chat Alerts off. No data yet.

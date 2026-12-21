# 0130. A working build reads memory every ten minutes outside a fight

- Date: 2026-12-16
- Status: superseded by 0135
- Scope: kit, every module
- Kind: performance

## Context

A working build read addon memory 10 seconds after login and again at logout (0118), so its log showed growth across a whole session but not when it happened.

## Decision

A working build also reads memory every 600 seconds, and skips a round that falls in a fight. Each module logs a `memory` line at each round. One walk serves every module's round within 60 seconds of it, and only the module that made it times it as `memory reading`. A tester build still reads only at logout.

## Reasons

- Blizzard's AddOns list calls `UpdateAddOnMemoryUsage` an "Expensive call" and reads it at most every 15 seconds (`AddonList.lua`, 1.60.1.71427). Ten minutes is 40 times rarer.
- One call refreshes every addon, so a second module's walk a moment later would cost another frame and add nothing.
- A fight's frames are where a stutter is felt most.
- Each reading costs 35 to 47 ms on the Deck (0118). Only a working build pays it, and only those who test run one.

## Rejected

- Readings in a tester build. It stays at logout only (0118).

## Versions

- kit `MINOR` 147
- client 1.60.1 (71427)

## Tests

- `tests/loadorder_spec.lua`, "a working build reads memory after login and every round outside a fight, once for all modules, and times it".

## Reopen if

- A working build's log shows a round's `memory reading` well above 47 ms.

# 0149. Not built: one after-fight queue

- Date: 2026-12-24
- Status: not built
- Scope: kit, all modules
- Kind: performance

## Context

Work the client refuses in a fight waits for `PLAYER_REGEN_ENABLED`. Five modules hear the event in their own code. One list in the kit, of functions to run then, was proposed for all of them.

## Decision

Not built. A module goes on hearing the event and settling its own state.

## Reasons

- Read in all five modules, 2026-12-24: ten handlers, and none keeps a list of changes to make. Each works out from its present state what to show, so what changed twice in a fight is done once.
- Every handler also clears its own fight flags, starts its scan again or writes a log line, so all ten would stay beside a queue. The kit would gain about 15 lines and a call, and no module would lose its handler.
- Where the kit itself waits, it does the same: held game settings are settled once from the demands at that time (0127).
- Order matters in four of the modules. Omniadjustor clears its secure buttons before it binds keys, for example, and a shared queue would run work in the order the modules asked.

## Rejected

- A queue that joins calls by name, so the last one wins: it gives what the handlers do now, with a name to keep unique.

## Versions

- Buffulator `0d16fec`, Omniadjustor `b6f6f03`, Recipe Vacuum `9ed8ca4`, Sparklescope 6000 `260219b`, Tackletron `e7c3af4`

## Tests

- Review only.

## Reopen if

- Two modules each keep a list of work that waits for a fight to end.

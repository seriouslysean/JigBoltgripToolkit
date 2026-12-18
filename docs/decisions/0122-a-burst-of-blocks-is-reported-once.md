# 0122. A burst of blocks is reported once, and taint is looked for between fights

- Date: 2026-12-13
- Status: accepted, not checked in game
- Scope: kit, every module's working build
- Kind: logging

## Context

Seen on the Steam Deck, 2026-12-13 09:41:25, Tackletron `00e255e`, `MINOR` 139, client 1.60.1. The input device changed from gamepad to mouse in a fight and the game then blocked 453 calls, blamed on Tackletron.

- The working build scanned and wrote about 43 lines for each block. Frames froze, and the lines from before the fault left the log.
- Reading the blocked call's stack raised 67 errors of the kit's own, `attempt to index a secret string value`.
- Every field was already tainted by the first block, so nothing showed when the taint began.

## Decision

- The first block of a burst gets the full report. After that one line is written each time the count doubles. A burst ends after 10 seconds without a block.
- In a fight that first report is written at once with the stack, and the walk of the tables runs as the fight ends (`MINOR` 145).
- A Lua error that repeats is counted the same way (`MINOR` 145).
- A stack the game hides is logged as `stack hidden by the game`, never read.
- A working build also looks at the gamepad's bindings (`GamepadSharedUtility.InputBindingManager`) out of combat, one frame after the options close and a second after the input device changes. Device scans are at least 10 seconds apart. It writes a count for each addon and up to five paths for each, with how many fields share the path.

## Reasons

- The reports of one burst name the same fields.
- A walk of every table the blocked report reads took 194 to 238 ms (Deck, 2026-12-13, Tackletron `2203edb` and `90991bc`), a freeze a player sees. It found only the fields any addon's own option rows and frames have. The fault tainted every binding, so the bindings are what to watch.
- The trackpad flips the device often, so device changes share a scan.
- A scan between fights dates the taint to the step before it.

## Known gaps

- A second fault of the same module within a burst is only counted. Its call shows if the count doubles on it. A fault whose stack names another module gets its own report.
- The scan is set up when a working build starts its log. If the newest kit copy comes with an addon that starts none and loads later, the scan does not run that session. Reach: only a mix of the toolkit's own test builds.
- The cost of the narrower scan is not measured. Its line gives it.
- What taints the binding table is not known. This finds the step, not the cause.

## Versions

- kit `MINOR` 141
- client 1.60.1

## Tests

- Specs in `tests/loadorder_spec.lua`: "a burst of blocks gets one full report and a count that doubles", "a block or refused interface action with a secret stack is logged without reading it", "a scan between fights names who wrote the gamepad's bindings, in a few lines, and none runs in a fight", "a block inside another module's burst is filed by its own stack", "a working build scans as the options close, and once for a run of device changes".

## Reopen if

- A burst hides a block that mattered.
- The scan shows in a frame a player notices.

# 0089. A burst of calls shares one run through the kit

- Date: 2026-11-28
- Status: accepted
- Scope: all modules
- Kind: performance

## Context

The client sends some events in bursts: bag, inventory and aura events arrive many times in one frame at login and after a loot. A handler that redraws on each one repeats work nobody sees. On the Deck, Tackletron's row refreshed 134 times in one login frame, 42 ms.

Each place that met this wrote the same thing by hand, a flag and a timer, in four shapes:

| Where | Shape |
|---|---|
| Recipe Vacuum `Heard.lua`, `QueueBagSync` | `if flag then return end`, then `C_Timer.After(0, …)` that clears the flag |
| Recipe Vacuum `Heard.lua`, `refreshQueued` | the flag inside a longer condition, `C_Timer.After(1, …)` |
| Buffulator `Buffs.lua`, `ns.RequestRefresh` | `if not pending then`, `RunNextFrame(Refresh)`; `Refresh` clears the flag elsewhere |
| Tackletron `UI.lua`, `Refresh` (f8fe7e2) | a three-line `if flag then return end`, then `RunNextFrame(…)` |
| The kit, `Share:ScheduleRefresh` | a field on the share, `C_Timer.After(0, …)`; `Share:Refresh` clears it |

## Decision

`lib:Coalesce(module, fn[, delay[, name]])` returns a function. Any number of calls to it run `fn` once, with no arguments: on the next frame, or after `delay` seconds. A call made after that run asks for the next one.

- Every refresh that a burst can ask for goes through it. No module writes the flag and timer by hand.
- While the module logs (a working build), each run is timed with `lib:Time` under `name`, or "coalesced" without one. A release never times.
- The kit's own `Share:ScheduleRefresh` uses it.
- Conformance does not check for the hand-written form; review does.

## Reasons

- One way to write it (rules.md, Ethos 7), and the timing comes with it, so each module's log shows the run count of every coalesced refresh without a debug block.
- The next frame is `C_Timer.After(0, …)`, which is all Blizzard's `RunNextFrame` does (`Blizzard_SharedXMLBase/FunctionUtil.lua:126`), so one call serves both forms.
- The flag clears before `fn` runs, so an error in `fn` cannot leave the function dead for the session.
- A pattern cannot tell the hand-written form from other code. The form "if flag then return end" before a timer matches two of the five copies above. The wider form, a flag set to true within two lines of a timer call, matches eleven places in the modules, and at least four of them are not this: Recipe Vacuum's step loops (`Panel.lua`, `pool.running`, three places) and Sparklescope 6000's one-shot wait (`Troubleshooting.lua`, `zoomPending`).

## Rejected

- Leaving each copy in place: five shapes of one idea, and only Buffulator's times its run.
- Passing the calls' arguments on to `fn`: the calls of a burst disagree, and no copy above passes any.
- A trailing run and a leading run both (run now, then once more after the burst): no copy above needs the first run sooner than the next frame.
- A trailing run and a leading run both stays rejected. The optional `maxWait` argument restarts the one wait on each call, for a burst that ends only when its events stop (the share's hello after a group forms), and caps the wait so a burst that never stops still runs; no copy above needed it.
- A conformance check now: unreliable, as above. A false failure would stop a module's commits over code that is right.

## Versions

- Kit `MINOR` 91 (`lib:Coalesce`, `Share:ScheduleRefresh`).
- The `maxWait` argument is in `Work.lua` on the share branch; the core's `MINOR` is unchanged.
- The four module copies above are replaced by their own modules, each in its own change.

## Tests

- `tests/charge_spec.lua` (moved from `tests/loadorder_spec.lua` by decision 0119), "a coalesced function runs once for a burst of calls, and again after it": 134 calls before the timer fires run the work once, and one more call after it runs it again. It fails with the guard removed (134 runs) and with the flag never cleared (no second run).
- Not tested in game: no module calls it yet.

## Reopen if

- A caller needs the arguments of the last call, or a first run inside the same frame.
- A hand-written copy comes back after the modules have moved: write the conformance check then, from the shapes found.

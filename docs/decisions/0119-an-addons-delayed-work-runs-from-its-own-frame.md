# 0119. An addon's delayed work runs from its own frame

- Date: 2026-12-12
- Status: accepted, the kit's change not yet checked in game
- Scope: kit, every module
- Kind: performance

## Context

The game's per-addon CPU numbers put stutters on the wrong addon. Bindarang read 0.0 in every session while its own timing had 13 frames over 10 ms in one. Buffulator was charged 10 such frames in that session and timed none. Its macro edit makes Bindarang read its bars again.

Two throwaway addons burned 20 ms down each path on the Deck, three rounds of twelve, every round the same.

| Path | Charged to |
|---|---|
| The working addon's own ticker | the working addon |
| An event the game fires, or a timer or `OnUpdate` started from it | the working addon |
| An event another addon's code sets off | the other addon |
| A timer started from that event | the other addon |
| A hook on a function another addon calls | the other addon |
| An `OnUpdate` frame of the working addon, shown from that event | the working addon |

Frames made while the addon loads and inside `EventUtil.ContinueOnAddOnLoaded` gave the same results.

## Decision

`Coalesce` hands its run to one `OnUpdate` frame the work file makes as it loads. The frame is hidden when nothing waits.

## Reasons

- The last row of the table is the only one that puts work set off by another addon where it belongs.
- Bindarang's slow frames are almost all `Coalesce` runs, so the same change should count them.
- Why it read 0.0 is inferred, not tested. It makes its frames in `ContinueOnPlayerLogin`, whose event frame is Blizzard's, and the game counts nothing on a path Blizzard's code starts (warcraft.wiki.gg, `C_AddOnProfiler.GetAddOnMetric`).

## Rejected

- A ticker per addon: it runs all the time.
- Event frames made at load for a module that starts at login: no test shows they are charged differently.
- Changing each module: the same cause is in all of them.

## Known gaps

- An event handler that works at once is still charged to the addon that set the event off. So is a hook.
- An event handler on a frame made at login may still count for nobody.
- `Share.lua` timers, and timers a module starts itself, are charged to whoever started the path.
- The run can come up to one frame later than the timer, so past `maxWait` by that frame. A call in that frame joins the run and does not restart the wait.

## Versions

- kit `MINOR` 139
- client 1.60.1 (71346)

## Tests

- `tests/charge_spec.lua`, on a stand-in that charges timers and `OnUpdate` as the table does. It does not cover events or hooks.
- In game: Bindarang's `cpu` line reads above 0.0, and Buffulator's count no longer follows Bindarang's frames. Not run yet.

## Reopen if

- Bindarang still reads 0.0 with `MINOR` 139.
- A client update changes what the table shows.

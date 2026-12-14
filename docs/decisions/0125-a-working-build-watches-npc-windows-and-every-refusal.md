# 0125. A working build watches NPC windows, and every refused interface action

- Date: 2026-12-13
- Status: accepted
- Scope: the toolkit and every module
- Kind: logging

## Context

Seen on the Deck, 2026-12-13, client 1.60.1 (71346).

- A trainer took 1 to 2 seconds to load. The modules' own lines covered 75 ms of it. The game charged one module a 114.4 ms frame with 1.6 ms timed, and nothing said what the rest was.
- "Interface action failed because of an AddOn" came before both faults that broke the action bars, and also three times with no fault after it. Blizzard prints it once a session, so later ones were not logged.
- A slow frame's line could name the next frame's work: a 9.1 ms frame read `ran=SPELLS_CHANGED:0.0`.

## Decision

In full working builds only:

- For 3 seconds after an NPC window opens, each frame's length is read beside what the game's profiler charges to all addons. A frame of 50 ms or more gets a line with its three largest addons, at most five a window. The line also gives the readings of the frames before and after (`MINOR` 144). One line then sums the window up.
- Every refused interface action is heard where Blizzard reports it (`DisplayInterfaceActionBlockedMessage`), in bursts as decision 0122 counts blocks. A blocked call ends in the same function and already has its own report, so it is passed over. The gamepad's bindings are looked at after each burst.
- A look at the bindings asked for in a fight runs as the fight ends.

In every working build that times frames, a slow frame keeps its own sums until its line is written.

## Reasons

- The profiler counts every addon, so the line can name one that is not ours, or none.
- The window's frame runs only for those seconds, so nothing is added to play.
- The core does it once a session, not once for each module.
- A fault that starts in a fight is dated to that fight, not to the next time the options close.

## Rejected

- Watching every frame all session: work that never stops, for a question about windows.
- Timing more of each module: it cannot show the game's or another addon's part.

## Known gaps

- The core's comment at `MINOR` 144 says a long frame's addon reading is not that frame's. It is (docs/game.md). The next core change corrects the comment.
- The cost of the watch is not measured.
- A long frame's line is held for one frame. A reload in that frame loses it. Reach: only our own full builds.
- Inside a burst, a refusal from another place under the same owner is only counted. Most read `owner=unknown`, so a second kind within 10 seconds shows no call.
- If the newest kit copy comes with a tester build, an older full build beside it gets none of this. Reach: only a mix of our own test builds.
- A window opened within 3 seconds of another ends the first one's watch early. Its line gives the seconds it had.

## Versions

- kit `MINOR` 143, the readings on both sides in 144
- client 1.60.1 (71346)

## Tests

- Specs in `tests/loadorder_spec.lua`: "an NPC window's first seconds are watched: long frames with their addons, then one line of the whole", "each burst of refused interface actions is logged, and the bindings are looked at once the fight ends", "a frame whose work ran over the bar is one line naming it, in a working build only".
- Deck, 2026-12-14, `MINOR` 143: 7 trainer and 14 vendor windows logged. `game_ms` matched `frame_ms`. `addons_ms` did not hold the same frame's work (docs/game.md).

## Reopen if

- The lines do not say whose time a slow window was.
- The watch shows in a frame a player notices.

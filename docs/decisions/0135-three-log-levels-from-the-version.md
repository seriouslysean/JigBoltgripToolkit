# 0135. One build, three log levels, from the version

- Date: 2026-12-21
- Status: accepted, not checked in game
- Scope: kit, every module
- Kind: logging and performance

## Context

A tester build and a working build were two builds of one tag. Each new line needed a keep list, and the checks ran on a stripped copy no player got: an error in a build stamped `tester` passed every check (Tackletron and Druidic Manalyzer, 2026-12-21). The log was a table of up to 20,000 lines, read at every login. Ten saves from the Steam Deck held 14.7 MB of it, 93 ms to read (PUC Lua 5.1 on a Mac, 2026-12-21). D-pad moves were 30% of the lines, and none of 23,873 showed a fault.

## Decision

- The TOC's version names the level. `alpha` or `beta` in a tag is a beta, any other tag is a release, and a checkout or a test copy is a working build.
- A line names its level where it is written: `module.log.release`, `.beta` or `.working`. A dropped level is an empty function, and a build does not listen for events only a fuller one logs.
- A release keeps errors, blocked actions, share failures, one session line and one line of frame counts. A beta adds the place, what the player asked for, what was refused and why, and frames of the module's own over 10 ms. A working build keeps everything a named question needs.
- The log stays in memory and is saved at logout as one text a session, the last 20 sessions, up to 2 MB.
- Every build loads the same Lua. Only `Troubleshooting.lua`, in the TOC's debug block, is a working build's alone.
- A working build reads memory once, at logout. A d-pad move is written only when its cursor is tainted. NPC windows are not watched.
- An error belongs to the first addon on its stack with a file of its own there. When that is no toolkit addon and the kit's code is above it, the error is the kit's. Any other frame in an addon's `Libs` names nobody.
- A save is started fresh only when it is not a table or is below the `oldest` a module names. Migration steps work on a copy.

## Reasons

- One text a session is read as one value: the same ten saves come to 3.2 MB and 7 ms.
- The packager drops a TOC's `#@debug@` block from every tag and fills `@project-version@` (BigWigsMods/packager, `release.sh`, `toc_filter`), so nothing has to be stamped or stripped.
- A memory reading stops the game for 41 ms on the Steam Deck.
- LibStub runs one copy of a library for every addon, so a library's folder does not say whose call failed.

## Rejected

- A command that raises the level in play: what a report needs has to be written before the player knows to ask.
- One log for all modules: one file would hold the fault of an addon the player has removed.
- Keeping a repaired save's old value under `setAside`: nobody has read one.

## Known gaps

- A saved text of 1 MB is not yet seen to survive a reload in game.
- A working line that names no question or tool in `Troubleshooting.lua` passes conformance. Only a test copy writes one, so no player meets it. Check it when a working log is too long to read.

## Versions

- kit `MINOR` 156
- kit `MINOR` 158: at logout a player's log counts the refusals it can pin on no toolkit addon (`unowned refusals count=`), one for each burst, and names nobody for them

## Tests

`tests/loadorder_spec.lua`:

- "version ... is a ... build and logs as one"
- "logout saves the session as one text, with the lines that come after, and the oldest session goes"
- "the log of an addon with the kit of ... goes on beside the current kit's, ... first"
- "without oldest no save is started again", "a step that fails leaves both saves as they were"

## Reopen if

- A report from a release lacks what its fault needed, or a saved text comes back cut.

# 0116. Each module keeps its own sharing connection, in a file only sharers load

- Date: 2026-12-12
- Status: accepted, not checked in game
- Scope: all sharing modules
- Kind: performance

## Context

Two modules share finds and a third is approved. Each has its own connection: events, friends and group reads, hellos, prefixes and request queue. The sharing code sat in `Work.lua`, so every module loaded it, shared or not.

## Decision

- Keep one connection for each module.
- Move sharing from `Work.lua` to `Share.lua`. A module lists it in its TOC only when it calls `NewShare`.
- Embed `Share.lua` in every module, so the embedded kit is the same everywhere.

## Reasons

- One friends and group read takes about 0.1 ms, at most 1.1 ms, usually once a session (`share refresh` log lines, Steam Deck and Mac). Joining the reads saves that for each extra module.
- One hello for all modules saves up to 30 whispers at login for each extra module, about 3 seconds of ChatThrottleLib's 800 bytes a second (estimated from the code).
- No two modules learn the same data. One records recipe sources, one chest object IDs, one quest item drops.
- A shared hello needs a new wire format, and released kits from `MINOR` 126 on speak today's.
- `Work.lua` compiled to 258 KB with sharing and 112 KB without (PUC Lua 5.1, outside the game).

## Rejected

- One friends and group read in the core. It adds core calls that can never be removed, for 0.1 ms.
- One transport with one request queue. One module's long sync, or a peer that stops answering for up to 90 seconds, holds up every module.
- One transport with a named queue for each module. It removes that wait and saves only the hellos.

## Versions

- client 1.60.1
- kit MINOR 137

## Tests

- `tests/loadorder_spec.lua`, "a module that does not load the sharing file gets its page and commands".
- Conformance, "the TOC loads the kit's sharing file when the addon shares, and only then".
- In game, no saving shows. Tackletron's `login_kb` read 2,091, 2,322, 2,297 and 2,344 after the split, against a median of 2,227 before (Deck, 2026-12-12).

## Reopen if

- Two modules learn the same data.
- A log shows hellos crowding out replies, or the reads together over 5 ms in a frame.

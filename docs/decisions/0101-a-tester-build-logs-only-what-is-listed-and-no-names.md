# 0101. A tester build logs only what is listed, and no names

- Date: 2026-11-28
- Status: accepted; to measure in game
- Scope: all modules
- Kind: performance and privacy

## Context

A working build's log is made for the owner's own clients. On the Deck it held 19,672 lines, at the 20,000 cap, with d-pad moves 24% and event counts 15% of its bytes; the save was 3.8 MB and took 100 to 135 ms to load. It also holds character names, other players' names in sharing lines, errors from other addons, and turns on the taint log. A build for friends has to send back finds, drops, boss and sharing results, performance and errors only.

## Decision

- A build is a tester build when its TOC has `X-Toolkit-Build: tester`, stamped on the copy (standards.md, "Tester build").
- It logs an allow list, not a deny list: new lines are left out until a module lists them.
- Names are replaced before a line is written, so none reach the save.

## Reasons

- An allow list fails toward less data: a new trace line cannot leak by being forgotten.
- Writing labels, not cleaning names later, keeps the save itself safe to send.

## Rejected

- Trimming the full log when it is read: the names would already be in the save.

## Tests

- `tests/loadorder_spec.lua`, "a tester build changes no setting, keeps no name and logs only what is listed": it fails when a setting is changed, a name is kept, or an unlisted line is written.
- In game: save size, load time and login work of a tester build against the working build. Pending.

## Reopen if

- A tester build's log leaves a question unanswered that a listed line would answer.

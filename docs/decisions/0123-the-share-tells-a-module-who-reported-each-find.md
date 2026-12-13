# 0123. The share tells a module who reported each find, by account code

- Date: 2026-12-13
- Status: accepted, not checked in game
- Scope: kit, every sharing module
- Kind: sharing

## Context

A product choice. The share knows who sent a batch and drops it before the module merges the rows. No module can tell a friend's find from a guild member's, or say how many players reported one.

## Decision

- `merge(rows, reporter)` gets the sender's collection ID, whether they were a friend as the batch arrived, and the time.
- Count reports by collection ID, one for each ID.
- The module decides what the reports mean: its labels, its levels, and what it saves.

## Reasons

- The friends list names only characters who are online, so whether a sender is a friend cannot be worked out later.
- A cursor can start again from 0 and bring every row a second time. One report for each ID makes that harmless.
- The ID is already in every reply, so no message grows.

## Rejected

- The sender's name. A count and a label need none.

## Known gaps

- The count is of collection IDs, not people. A second account or a lost save makes another ID.
  - Reach: any player with two accounts. Fix on: a count that matters and is off by this.
- The kit gives a collection a new ID when its counter is behind its entries or two entries hold one revision (`Share:Load`), and that player then counts twice.
  - Reach: a player whose save was edited or merged by hand. Fix on: a `counter reset` line in a log from a save nobody edited.
- A save that keeps IDs links each one to finds, places and times. It stays in the player's own file. Data built from saves leaves the IDs out.

## Versions

- kit `MINOR` 142

## Tests

- Spec: "the module's merge is told who sent the rows, and whether a friend did" (`tests/share_spec.lua`).

## Reopen if

- A module needs to know more about the sender than these three.

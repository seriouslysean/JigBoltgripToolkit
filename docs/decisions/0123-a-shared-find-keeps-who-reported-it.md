# 0123. A shared find keeps who reported it, by account code

- Date: 2026-12-13
- Status: accepted, not checked in game
- Scope: kit, every sharing module
- Kind: sharing

## Context

A product choice. The share knows who sent a batch and drops it before the module merges the rows. No module can tell a friend's find from a guild member's, or say how many players reported one.

## Decision

- `merge(rows, reporter)` gets the sender's collection ID, whether they were a friend as the batch arrived, and the time.
- A module keeps one report for each collection ID, and works these out from the reports:
  - Verified: the player saw it. No number of reports makes a find verified.
  - Trusted: a friend reported it. Used as a verified find is.
  - Untrusted: only guild or group members who are not friends reported it. It never replaces a better find.
  - The count: how many collection IDs reported it.
- A report keeps the value it gave where reports can differ, such as a price.
- Nothing received is sent on.

## Reasons

- The friends list names only characters who are online, so whether a sender is a friend cannot be worked out later.
- A cursor can start again from 0 and bring every row a second time. One report for each ID makes that harmless.
- The ID is already in every reply, so no message grows.

## Rejected

- The sender's name. A count and a level need none.
- Sending a find on once two friends report it. Few players share today, and the saved reports will show when it would reach anyone.

## Known gaps

- The count is of collection IDs, not people. A second account or a lost save makes another ID.
  - Reach: any friend with two accounts. Fix on: a count that matters and is off by this.
- A modified client can report under an ID it made up.
  - Reach: a friend, guild or group member. Never seen. Fix on: a report of it.
- A save now links an ID to finds, with their places and times. It stays in the player's own file. Data built from saves leaves the IDs out.

## Versions

- kit `MINOR` 142

## Tests

- Spec: "the module's merge is told who sent the rows, and whether a friend did" (`tests/share_spec.lua`).

## Reopen if

- Two friends often report one find that a third player lacks.

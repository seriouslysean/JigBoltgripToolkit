# 0126. Finds are always shared, and the level sets what shows

- Date: 2026-12-14
- Status: accepted, not checked in game
- Scope: all modules that share finds
- Kind: sharing

## Context

A module that shares had two settings: the level (Self Found, Friends) and Share My Finds. The level also stopped friends' finds from being taken in, so a player at Self Found who moved up to Friends started empty and waited for every peer to send again. Two modules used the words in different ways.

## Decision

- A player's own finds are always sent. The Share My Finds row is gone.
- Friends' finds are always taken in and kept apart from the player's own.
- The level sets only what shows. Below Friends nothing a friend found is listed, marked or said in chat.
- `SourceRows` gives one row, the level. Its tooltip carries the module's sentences on what is sent.
- A player who had turned Share My Finds off stays off. `SharesFinds` reads the saved answer, and nothing turns it on for them.
- Chat being unavailable still stops the share (0107), and so does a module's own off switch.

## Reasons

- One choice in place of two, and the one left is about the player's own screen.
- Moving up to Friends shows what came in before, with no wait.
- A found list is worth more with more players in it, and a find names no player ([sharing.md](../sharing.md)).

## Rejected

- Keeping the switch and taking friends' finds in at every level: the page still asks two questions about one thing.
- Turning old switches back on: that answer was the player's.

## Known gaps

- A player who had sharing off has no row to turn it on again.
- A module whose finds have no levels has no row that says finds are sent. Its README says so.
- Not seen in game: a find taken in at Self Found, then shown on moving to Friends.

## Versions

- kit `MINOR` 145
- client 1.60.1 (71346)

## Tests

- Specs in `tests/loadorder_spec.lua`: "the source rows and the share's rules are the kit's", "finds are sent unless the player had turned sharing off".

## Reopen if

- Players ask for a way to keep finds to themselves.

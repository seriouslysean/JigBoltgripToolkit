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
- The levels are Self Found and Friends, and both share. Solo Self Found and Public are not offered (2026-12-16); a level saved on either loads as the nearest offered one.
- A player who had turned Share My Finds off shares again. The saved answer is no longer read, and `SharesFinds` is gone.
- Chat being unavailable still stops the share (0107), and so does a module's own off switch.

## Reasons

- One choice in place of two, and the one left is about the player's own screen.
- Moving up to Friends shows what came in before, with no wait.
- A found list is worth more with more players in it, and a find names no player ([sharing.md](../sharing.md)).

## Rejected

- Keeping the switch and taking friends' finds in at every level: the page still asks two questions about one thing.
- Keeping an old "off": there is no row left to undo it, so that player could never share again.

## Known gaps

- A player who had sharing off is not told that it is on.
- A module whose finds have no levels has no row that says finds are sent. Its README says so.
- Not seen in game: a find taken in at Self Found, then shown on moving to Friends.

## Versions

- kit `MINOR` 145; two levels, `MINOR` 148
- client 1.60.1 (71346)

## Tests

- Specs in `tests/loadorder_spec.lua`: "the source rows and the share's rules are the kit's".

## Reopen if

- Players ask for a way to keep finds to themselves.

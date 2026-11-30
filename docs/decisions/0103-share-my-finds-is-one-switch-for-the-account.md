# 0103. Share My Finds is one switch for the account

- Date: 2026-11-29
- Status: accepted; to measure in game
- Scope: all modules that share finds
- Kind: sharing

## Context

Share My Finds was kept for each character, while a module's finds and its collection are the account's. A character with it on sent what a character with it off had found, and turning it on later sent everything found while it was off. The guides said off keeps finds to the player. Found by a review of Tackletron and read in the kit's source (`NewShare`'s `sending` read the logged-in character's `shareFinds`), 2026-11-29. Reachable by any player with two characters on different settings.

## Decision

- Share My Finds is one switch for the account: off means nothing found on any character is sent.
- The row is kept in the account's saved table (`account = true` on the row; `lib:SharesFinds(module)` answers it).
- A character's own older answer is taken once, when that character next logs in: off turns the account's off, on changes nothing. The character's copy is then cleared.

## Reasons

- The switch sits where the data sits, so its promise is true with no bookkeeping.
- Less friction: one answer, not one for each character.
- Taking an older "off" over an older "on" errs towards not sending.

## Rejected

- Keep it for each character and send only what characters with it on found: every find would need its character, which one module records and the others do not.
- Leave it and reword the guides: the switch would stay weaker than its name.

## Known gaps

- A character that had it off, and has not logged in since the account's was turned on, turns it off again once at its next login.
- Unmeasured in game: the row showing the same answer on two characters, and nothing sent with it off (two clients).

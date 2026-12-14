# 0092. Buffulator sends a failed player to the back of the line

- Date: 2026-11-28
- Status: accepted
- Scope: Buffulator
- Kind: behavior

## Context

A Buff Next press whose cast fails (out of sight, a stronger buff, a `/targetexact` miss) or casts nothing held that player back 15 seconds. In a crowd that worked. With one player left behind a wall, the line went empty for 15 seconds and presses did nothing. On the Steam Deck (build fa2f410) a player behind a wall failed twice, 15 seconds apart, before landing.

## Decision

- A failed player goes behind every player who can take a buff, party members included, and never comes before one.
- When only failed players are left, the one who failed longest ago is offered again after a wait: 5 seconds, then 10, 20, 40, and at most 60 for each failure in a row on that player.
- A cast that lands on them starts their count over. With no failure for 2 minutes, they are taken as gone from the scan and start over.
- A press during the global cooldown sends no one back, as before.
- The failure's reason (sight, range, a stronger buff) is not read.

## Reasons

- Every press goes to a player who can take the buff.
- The line never sits empty for long when the blocked player is the only one, and a player stuck behind a wall stops costing a press every few seconds.
- The 5, 10, 20, 40 and 60 second waits are chosen, not measured: 5 seconds is about the time to step around a corner, and 60 keeps a stuck player from costing a press more than once a minute.
- Reading the reason needs `UI_ERROR_MESSAGE`, which carries no cast or target (`SystemDocumentation.lua`), so with quick presses a reason can attach to the wrong press; its order against `UNIT_SPELLCAST_FAILED` is not in Blizzard's source.

## Rejected

- Keep the 15 second hold: the line goes empty when the blocked player is the only one.
- A 10 second hold, offering the soonest when only held players remain: a lone player behind a wall errors on every press.
- A flat 5 second retry: a player stuck behind a wall costs a press every 5 seconds forever.
- Dropping a player after three failures: they may step into sight a moment later.
- Skipping by reason: not reliable on this client yet, as above.

## Versions

- Buffulator after 98425e3.

## Tests

- `tests/behavior_spec.lua`, "A press that does not cast": a lone failed player comes back after 5 seconds and not before, then after 10; a failed party member goes behind a stranger; a cast that lands starts the count over. Each fails with the doubling, the fallback, the reset, the wait check, the timer or the deferral removed.
- Not tested in game.

## Reopen if

- The working log shows `UI_ERROR_MESSAGE` arriving in a fixed order with the failed cast, so the reason can be read per press.
- Players find a 60 second wait too long for a party member in a dungeon.

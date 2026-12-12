# 0097. Quick thanks waits 2 to 4 seconds

- Date: 2026-11-28
- Status: superseded by 0117; its finding that 1 to 3 seconds felt instant stands
- Scope: Buffulator
- Kind: thanks
- Supersedes: the Quick range in 0013

## Context

Quick thanks, 1 to 3 seconds, felt instant in play on the Steam Deck.

## Decision

Quick waits 2 to 4 seconds. Relaxed stays 3 to 5.

## Reasons

- An emote that lands on the buff's heels reads as a bot (0013).

## Rejected

- Moving Relaxed too: nobody asked for it, and the two ranges may overlap.

## Versions

- Buffulator `be7a81f`

## Tests

- `tests/behavior_spec.lua`, "thanks a player once when their buff lands, after the delay".

## Reopen if

- Quick and Relaxed are hard to tell apart in play.

# 0021. Built-in data: self found first, with named exceptions

- Date: 2026-11-27
- Status: accepted
- Scope: all modules
- Kind: data

## Context

The toolkit's rule 11 makes public data opt-in.

## Decision

Shipped data shows only at the Public level. A module may ship data on for everyone where a decision names it, with a source choice of Self Found and Friends that augments it. Named so far: Sparklescope 6000's chest list (0022) and Tackletron's zone fishing levels.

## Amended 2026-12-13: a third exception, and the test for one

- Buzzbuckle's quest drop list ships on for everyone, at Self Found too. It holds only ordinary items a quest wants: the client links quest-bound items to their creatures itself.
- Ship data on by default only where the game tells the player something an addon cannot read. A quest's text can say what drops an ordinary item, and we found no call that gives an addon the creature before one has dropped it (the creature's tooltip has no quest line: quest 555, creature 2408, build 71346).
- The player's own finds still come first, and what others told them is kept apart.

## Reasons

- Fixed world data is not what other players found; Tackletron's levels are used only for the zone the player stands in (`docs/rules.md`, Part 1, rule 11).

## Rejected

- Public as the only way to get shipped data.

## Versions

- JigBoltgripToolkit `88c78a5`, `549f75d`

## Tests

- none yet

## Reopen if

A fourth module needs shipped data on for everyone.

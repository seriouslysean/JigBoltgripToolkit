# 0021. Built-in data: self found first, with named exceptions

- Date: 2026-11-27
- Status: accepted, amended 2026-12-13 and 2026-12-16
- Scope: all modules
- Kind: data

## Context

The toolkit's rule 13 makes public data opt-in.

## Decision

Shipped data shows only at the Public level. A module may ship data on for everyone where a decision names it, with a source choice of Self Found and Friends that augments it. Named so far: Sparklescope 6000's chest list (0022) and Tackletron's zone fishing levels.

## Amended 2026-12-13: a third exception, and the test for one

- Buzzbuckle's quest drop list ships on for everyone, at Self Found too.
- Ship data on by default only where the game tells the player something an addon cannot read.
- The client's tooltip names the creature for some ordinary quest items and not for others, and no other call was found that does before one drops. The list is to hold only the ones it leaves out, once the working log shows which they are.
  - Left out: quest 555's turtles had no quest line in 169 reads. Named: quest 384's Crag Boar had one, in 1 read (build 71346).
  - Known gap: what decides it is not known, and the list also holds items the client names. How many is not known.
- The player's own finds still come first, and what others told them is kept apart.

## Amended 2026-12-16: a fourth exception

- Recipe Vacuum's trainer rank rows come from built-in data. A master who tells of a recipe has not taught it, so knowing of the rank is not having it (0128).

## Reasons

- Fixed world data is not what other players found; Tackletron's levels are used only for the zone the player stands in (`docs/rules.md`, Part 1, rule 13).

## Rejected

- Public as the only way to get shipped data.

## Versions

- JigBoltgripToolkit `88c78a5`, `549f75d`

## Tests

- none yet

## Reopen if

A fifth module needs shipped data on for everyone.

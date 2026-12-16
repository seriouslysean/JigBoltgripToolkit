# 0128. Help the player use what they earn by playing

- Date: 2026-12-15
- Status: accepted, each module's review against it open
- Scope: all modules
- Kind: process

## Context

The ethos said what a module does and how it looks, but not where its help stops. A module that shows what the player has not yet found plays that part of the game for them.

## Decision

Rule 1 of the ethos, ahead of the rest: "Help the player use what they earn by playing, and never hand it to them." Each module is reviewed against it. Every conflict found goes to the owner with a fix to choose, and nothing changes until then.

## Reasons

- Finding things out is part of the game. A module that shows what the player has not found yet takes that part away.
- Self Found and friends first (rule 13) and built-in data with named exceptions (0021) already follow this in part. Rule 1 states the reason above them.

## Rejected

- A rule in several parts. One sentence states the position, and the review applies it.

## Versions

- Kit `docs/rules.md`, this commit. Ethos rules 1 to 14 became 2 to 15, and their references moved with them.

## Tests

- Review only (rules.md, "Review checks every rule").

## Reopen if

- A module's review finds a case the sentence cannot settle.

# 0128. Help the player use what they earn by playing

- Date: 2026-12-15
- Status: accepted, seven modules reviewed 2026-12-15 and 2026-12-16
- Scope: all modules
- Kind: process

## Context

The ethos said what a module does and how it looks, but not where its help stops. A module that shows what the player has not yet found plays that part of the game for them.

## Decision

Rule 1 of the ethos, ahead of the rest: "Help the player use what they earn by playing, and never hand it to them." Each module is reviewed against it. Every conflict found goes for approval with a fix to choose, and nothing changes until then.

What a quest or a trainer already implies, or what players commonly know, counts as earned. The reviews kept these on that ground.

| Module | Kept | Why |
|---|---|---|
| Sparklescope 6000 | The chest list (0022) | A player would notice a container, and the game gives an addon no way to tell one |
| Tackletron | The mark on a zone too hard to fish (0063) | The first cast tells the player |
| Buzzbuckle | The quest drop list (0021), and the mark where the game hides a creature's tooltip | The quest implies both |
| Recipe Vacuum | A trainer's rank rows from built-in data (0021) | A master who tells of a recipe has not taught it |
| Buffulator | The blessing each class starts with (0095) | Players commonly know who prefers what |

Open: which of Omniadjustor's shipped item lists stay. Each is learned from the player's own tries, or kept with the in-game test that shows the game cannot tell.

## Reasons

- Finding things out is part of the game. A module that shows what the player has not found yet takes that part away.
- Self Found and friends first (rule 13) and built-in data with named exceptions (0021) already follow this in part. Rule 1 states the reason above them.

## Rejected

- A rule in several parts. One sentence states the position, and the review applies it.

## Versions

- Kit `docs/rules.md`, this commit. Ethos rules 1 to 14 became 2 to 15, and their references moved with them.

## Tests

- Review only (rules.md, "Review checks every rule"). Reviewed: Bindarang, Buffulator, Buzzbuckle, Omniadjustor, Recipe Vacuum, Sparklescope 6000, Tackletron. Transmogocle, Grab-o-Matic, Druidic Manalyzer and Pocket Posturizer came later and are read against it with the rest of the rules.

## Reopen if

- A module's review finds a case the sentence cannot settle.

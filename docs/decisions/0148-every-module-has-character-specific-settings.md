# 0148. Every module has Character Specific Settings

- Date: 2026-12-24
- Status: accepted, not checked in game for the three modules it adds
- Scope: Buffulator, Grab-o-Matic and Omniadjustor
- Kind: data
- Supersedes: 0090, "per character" in 0098, and the three modules' exception in 0139 and 0144

## Context

Three modules saved their whole page on the character, with no Character Specific Settings row (0139, 0144). The other seven save on the account and have the row.

- Product choice, 2026-12-24, after a Steam Deck run of all ten (client build 71619): the three need the row too.
- In that run the row was used by controller in six modules, with no blocked action. In Druidic Manalyzer one character kept its own options over two later logins, and the others kept the account's.

## Decision

- Buffulator, Grab-o-Matic and Omniadjustor save their options on the account and have the row, as the other modules do. It is off until the player turns it on.
- Facts about one character stay on it.

## Reasons

- The ten pages work the same way, so a player learns the row once.
- A choice made once holds for every character. Where characters differ, the row covers it.
- Disenchant Epics and Disenchant Item Sets stay off by default, and act only for a character who knows Disenchant.

## Rejected

- The three as they were: a player who looks for the row finds it missing, and sets the same options again on each character.
- The row on by default in the three: the same checkbox would start differently from page to page.

## Known gaps

- Disenchant Epics allowed on the account is allowed for every character who disenchants, unless that character has its own settings.

## Versions

- Each module's next version. No kit change.

## Tests

- `tests/loadorder_spec.lua` covers the row and its two sets.
- Deck, pending: the row in each of the three, by controller.

## Reopen if

- A player disenchants an item another character's choice allowed.

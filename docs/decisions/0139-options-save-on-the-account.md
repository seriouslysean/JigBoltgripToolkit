# 0139. Options save on the account

- Date: 2026-12-21
- Status: accepted
- Scope: every module
- Kind: data

## Context

Five modules kept options on the character and the others on the account, and a new module had no rule to follow. Buffulator kept every option on the character on purpose (0090), and Omniadjustor its two disenchant options (0098).

## Decision

- An option saves on the account, so a player sets it once.
- An option saves on the character only where characters need different answers. Its row names that table as `store`, so one page can hold both.
- Omniadjustor's two disenchant options move to the account, which amends 0098.
- Buffulator stays on the character. So do Tackletron's weapons and cast bar place, and Bindarang's bars.

## Reasons

- Setting the same thing again on each character is friction.
- Each class has its own buffs, and bars, weapons and places are facts about one character.

## Rejected

- Every option on the character: each new character starts from nothing.
- Profiles a player picks: a second control for a handful of options.

## Reopen if

- A module's option needs both, one answer for the account and one for a character.

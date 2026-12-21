# 0139. Options save on the account

- Date: 2026-12-21
- Status: accepted
- Scope: every module
- Kind: data

## Context

Buffulator keeps every option on the character (0090), and other modules keep theirs on the account. A new module had no rule to follow.

## Decision

- An option saves on the account, so a player sets it once.
- An option saves on the character only where characters need different answers.
- Buffulator stays on the character. So do Tackletron's weapons and cast bar place, and Bindarang's bars.

## Reasons

- Setting the same thing again on each character is friction.
- Each class has its own buffs, and bars, weapons and places are facts about one character.

## Rejected

- Every option on the character: each new character starts from nothing.
- Profiles a player picks: a second control for a handful of options.

## Reopen if

- A module's option needs both, one answer for the account and one for a character.

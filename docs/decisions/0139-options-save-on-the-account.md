# 0139. Options save on the account

- Date: 2026-12-21
- Status: accepted, its last rejected option amended by 0144, its three modules' exception superseded by 0148
- Scope: every module
- Kind: data

## Context

Seven modules kept options on the character and three on the account, and a new module had no rule to follow. Buffulator kept every option on the character on purpose (0090), and Omniadjustor its two disenchant options (0098).

## Decision

- An option saves on the account, so a player sets it once.
- A module whose characters need different answers saves its whole page on the character: Buffulator, Grab-o-Matic and Omniadjustor. One page saves in one place.
- Recipe Vacuum, Tackletron and Sparklescope move to the account. Buzzbuckle, Druidic Manalyzer and Transmogocle are there.
- Bindarang stays on the character while it is unreleased.
- Facts about one character stay on it, such as Tackletron's weapons and cast bar place.

## Reasons

- Setting the same thing again on each character is friction.
- Each class has its own buffs. Characters sell and repair differently, and can be in different guilds.
- Only an enchanter disenchants, and a wrong press destroys the item, so allowing it on one character must not allow it on another.

## Rejected

- A store for each row, so one page could save in both places: no module needs it, and a player could not tell which rows are which.
- Every option on the character: each new character starts from nothing.
- Profiles a player picks: a second control for a handful of options. One checkbox was added later (0144).

## Reopen if

- A module's option needs both, one answer for the account and one for a character.

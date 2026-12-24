# 0090. Buffulator saves its options per character

- Date: 2026-11-28
- Status: superseded by 0148
- Scope: Buffulator
- Kind: data

## Context

Buffulator saved every option for the account. An emote picked for one character's thanks changed every character's thanks, and each class's buff checkboxes sat in one list with every other class's.

## Decision

- Every option on Buffulator's page saves per character (`SavedVariablesPerCharacter: BuffulatorCharDB`, through `lib:LoadSaved`'s `character`).
- The account keeps what is said once per account (`pvpAsked`, `plateSettingsTold`) and the working log.
- Schema step 5 moves the account's options into `newCharacter`. A character's first load starts from those values, then from the defaults.

## Reasons

- Characters thank and buff differently: the emote suits the character, and each class has its own buffs.
- Each character starting from the account's options keeps what the player already chose; nothing has to be set again.
- One store for every option keeps one `BuildOptions` table; splitting the page needs a per-section table the kit does not have.
- A line said once is about the player, not the character, so it stays on the account.

## Rejected

- Thanks options per character, buff options for the account: needs a per-section store in `BuildOptions`, and the buff options differ by class anyway.
- Profiles a character picks: a second control and a second concept for one module's handful of options.
- Seeding only through the account's migration step: the step runs once for the account, so only the first character to log in would get the old values.

## Versions

- Buffulator schema 5.

## Tests

- `tests/behavior_spec.lua`, "Saved options": the first and a later character start from the account's options, the account keeps its once-ever line and loses the options, and a character's own options win. Each fails with the seed copy removed, the move removed, or every load treated as a first load.
- Not tested in game.

## Reopen if

- A player wants one change to reach every character.

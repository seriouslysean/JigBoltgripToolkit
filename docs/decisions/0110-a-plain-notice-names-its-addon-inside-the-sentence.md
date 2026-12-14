# 0110. A plain notice names its addon inside the sentence

- Date: 2026-12-09
- Status: accepted
- Scope: all modules
- Kind: chat

## Context

A product choice, 2026-12-09. Plain notices named their addon in four ways, one of them a "Title:" prefix.

## Decision

A plain notice that names its addon does so inside the sentence, never as a prefix.

## Reasons

- It reads as the game's own system text (0091).

## Rejected

- A "Title:" prefix.

## Known gaps

- Not settled, whether every notice must name its addon.
- The toolkit's help header still opens with its title (`JigBoltgripToolkit.lua`).

## Versions

- JigBoltgripToolkit `3ac4b68`

## Tests

- none. Review reads the line.

## Reopen if

n/a

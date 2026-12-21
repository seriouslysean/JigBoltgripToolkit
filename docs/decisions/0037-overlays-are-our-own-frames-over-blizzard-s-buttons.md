# 0037. Overlays are the module's own frames over Blizzard's buttons

- Date: 2026-11-27
- Status: superseded by 0138
- Scope: Omniadjustor
- Kind: keys and marks

## Context

The first marks were children of Blizzard's item buttons.

## Decision

The marks are the module's own frames, positioned over the buttons and drawn just above them.

## Reasons

- The toolkit's Gamepad UI rule puts nothing of a module's on Blizzard's frames (`docs/rules.md`, "Gamepad UI").

## Rejected

- Children of the item buttons.

## Versions

- AutoOmniadjustor `798ccdd`
- client 1.60.1 (71139)

## Tests

- Deck: pending; the module is off.

## Reopen if

The marks don't sit on top or follow a raised bag on the Deck.

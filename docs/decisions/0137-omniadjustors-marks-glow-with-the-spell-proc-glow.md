# 0137. Omniadjustor's marks glow with Blizzard's spell proc glow

- Date: 2026-12-21
- Status: accepted, not checked in game
- Scope: Omniadjustor
- Kind: keys and marks

## Context

The autocast corners and lights of 0017 were hard to see over an item.

## Decision

- Every usable item has Blizzard's spell proc glow in its action's color, at 30%. The selected or hovered one has it at full. The glow is 1.6 times the slot.
- In Blizzard's colorblind mode each marked item also shows its action's icon.
- The marks go for a fight and come back after it.
- The colors of 0017 stand.

## Reasons

- The proc glow is Blizzard's own sign for "this acts now".
- A colored border made a green item look epic.

## Rejected

- A colored border, a glow on the hovered item only, 40% for the rest, an icon at all times.

## Versions

- Omniadjustor `29bfa05`
- client 1.60.1 (71542)

## Tests

- `tests/usekey_spec.lua`, "shows the icons as colorblind mode is turned on" and "hides the marks for a fight and shows them after it".

## Reopen if

- 30% and full can't be told apart in play.

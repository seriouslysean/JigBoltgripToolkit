# 0017. Marks: autocast corners, a color per action

- Date: 2026-11-26
- Status: accepted, the corners and lights superseded by 0137; the colors stand
- Scope: Omniadjustor
- Kind: keys and marks

## Context

Marked items need to show which action applies.

## Decision

Corners on every usable item, circling lights on the selected one. Disenchant uses the epic purple, Pick Lock and keys the rogue color, Comprehend Scroll the mage color.

## Reasons

- The pet bar's autocast look is Blizzard's own pattern for "this acts".

## Rejected

- One color for all.

## Versions

- AutoOmniadjustor `0a2883d` (`Marks.lua`, `AutoCastOverlayTemplate`), `798ccdd` (cached actions, two-item redraw)
- client 1.60.1 (71139)

## Tests

- none yet
- Deck: pending; the module is off.

## Reopen if

The open questions on color-blind players and on purple against epic borders (from review) are decided.

# 0146. The game's side ends the device's line in parentheses

- Date: 2026-12-23
- Status: accepted, not checked in game
- Scope: all modules
- Kind: chat
- Amends: 0091 and 0141, on where a notice goes when it explains a voiced line

## Context

A voiced line that needed the game's side of it was followed by a plain notice on a line of its own (0141). On the Mac (1.60.1, 71619, 2026-12-23) Sparklescope 6000's login line and its notice read as two messages in a row, teal and then gray, each with its own gear mark. The gray context was worth keeping. The second line was clutter.

## Decision

- The notice ends the voiced line, in light gray parentheses, in the same message.
- A `Voice.lua` entry holds it as `notice`, and `lib:Say` prints it.
- The model is "Boltgrip's Sparklescope 6000 sputters. Lens array offline! Sparkle resonance lost! ("Enable Interact Key" must be enabled to see sparkles.)"
- A notice with no voiced line stays a line of its own (0091).

## Reasons

- The game adds its own side to a chat line the same way: "This instance will close at %s. (%s remaining)" (`ERR_CHALLENGE_MODE_PERIOD_RESET_SS`), "%s dies, you gain %d experience. (%s exp %s bonus)" (`COMBATLOG_XPGAIN_EXHAUSTION1`).
- The device still speaks only of the world. The parentheses and the gray set the rest apart as the game's note.

## Rejected

- The gray sentence with no parentheses: only its color tells it from the device.
- The gray notice alone: the device says nothing when it is off.
- The voiced line alone, with the reason on the options page: the player has to go and look for it.

## Versions

- Kit MINOR 160, `Work.lua`
- client 1.60.1 (71619)

## Tests

- `tests/loadorder_spec.lua`: a line's notice ends it in gray parentheses, and a line without one has none.
- Conformance: a notice is a sentence that ends in a period, with no parentheses of its own.

## Reopen if

- A notice needs more than one sentence.

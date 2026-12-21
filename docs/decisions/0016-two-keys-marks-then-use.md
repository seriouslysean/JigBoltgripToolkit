# 0016. Two keys: marks, then use

- Date: 2026-11-26
- Status: accepted, the stick presses superseded by 0136
- Scope: Omniadjustor
- Kind: keys and marks

## Context

Finding which bag items an action applies to.

## Decision

The marks key shows every item the use key can act on, and the use key acts on the selected item. On a controller, with the bags open and no key of the player's own, the left stick press is the marks key and the right stick press the use key.

## Reasons

- Acting by hover is friction; two keys need none.
- The gamepad bags leave both stick presses free (AutoOmniadjustor `docs/client-notes.md`).

## Rejected

- Hover-to-reveal: acting by hover is the friction this removes.

## Versions

- AutoOmniadjustor `0a2883d` (keys and stick defaults), `798ccdd` (stick keys dropped in combat by a secure state driver)
- client 1.60.1 (71139)

## Tests

- Offline: conformance "a keybinding row has no note or tooltip" passes (`scripts/check` at `fe01115`).
- Deck: pending; the module is off until its taint fix lands.

## Reopen if

The stick press overrides lose to the gamepad bags' focus on the Deck.

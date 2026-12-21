# 0049. One key setting: the binding; with none bound, Interact fishes, or F when Interact has no key

- Date: 2026-11-23
- Status: accepted
- Scope: Tackletron
- Kind: keys and marks

## Context

Fishing needs a key, and players should not have to learn a setting for it.

## Decision

Tackletron has one key setting, its own binding in Keybindings, shown as Blizzard's row. A bound key is always active and equips the pole. With none bound for the device, the Interact key fishes while a pole is equipped, and F does when Interact has no key. On a controller it is the pad's Interact button. It fishes only when Interact has nothing to loot, use or attack. The keys are read with Tackletron's overrides cleared, because an override hides a key from `GetBindingKey`.

## Reasons

- Blizzard's Interact Key and Extra Action Button have one binding and no key checkboxes.
- F targeted nearby players when it kept its usual job, so with a pole it must only fish (2026-11-23).

## Rejected

- Key checkboxes, Interact Key borrowing and key capture of the module's own (`03b03db`).
- F with its usual job while a pole is in hand.

## Versions

- Tackletron `03b03db`, `c6fcbc8`, `b50a288`, `b260c15`
- kit MINOR 8 (library shared with Recipe Vacuum)

## Tests

- Specs "bound in Keybindings: F is released right away, J fishes", "controller mode, pole on: the Interact button presses Tackletron's button".

## Reopen if

Blizzard binds F or Interact to something that cannot yield to the fishing key.

# 0136. Holding Alt hands the bags to Omniadjustor

- Date: 2026-12-21
- Status: accepted, not checked in game
- Scope: Omniadjustor
- Kind: keys and marks

## Context

The marks key and the use key of 0016 were borrowed stick presses on a controller, each told once (0038). The left stick press is autorun.

## Decision

- Holding Alt with the bags open hands the bags to Omniadjustor. Usable items glow, every other slot is dimmed and takes no click, and a click acts.
- With Press to Toggle, Ctrl and Alt together start and end it.
- On a controller, a right stick press on a bag item starts and ends it, and A acts.
- It ends as the bags close or a fight starts. It never starts when no open bag holds a usable item.
- The marks key and the use key stay, with no default stick keys.
- One chat line, once ever, says so the first time it starts. A stick press has no line.

## Reasons

- Two keys to learn is one too many. The bags are already open, and a click or A is what acts there.
- Y on a bag item is Blizzard's More Actions (`ContainerFrame.lua`).

## Rejected

- Hold Y, a left stick press, the triggers.

## Versions

- Omniadjustor `29bfa05`
- client 1.60.1 (71542)

## Tests

- `tests/usekey_spec.lua`, "takeover", "pad keys" and "says its line the first time it starts".

## Reopen if

- Blizzard gives the right stick press a job in the bags.

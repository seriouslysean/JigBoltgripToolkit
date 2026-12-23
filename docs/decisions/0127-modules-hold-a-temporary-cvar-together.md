# 0127. Modules hold a temporary CVar together

- Date: 2026-12-14
- Status: accepted, seen on the Mac with the keyboard
- Scope: kit, every module that holds a game setting
- Kind: game settings

## Context

The client keeps one temporary value for a CVar, whoever set it, and removing it raises no event ([game.md](../game.md), "Temporary CVars"). Tackletron (0050) and Sparklescope 6000 (0114) both hold `SoftTargetInteract`. Read in both sources: unequipping a fishing pole removed the value Sparklescope's checked option still asked for. 0114 left a shared hold out until two modules held one CVar at once.

## Decision

- `lib:HoldCVar(module, name, value)` and `lib:ReleaseCVar(module, name)`. The core keeps each module's demand.
- The highest demand wins. The value goes with the last demand. Nothing is set where the player's own value is already as high.
- A value another addon raises above the kit's is theirs. The kit leaves it, and does not remove it.
- A value another addon lowers is put back, on `CVAR_UPDATE`. One it removes is put back when a holder asks again.
- In a fight a secure CVar waits for the end of it. A reload in a fight leaves a claim in the holder's saved table (another module's when the holder's is not written), and the next load takes the value back or removes it.
- On the gamepad interface the kit sets and removes nothing, and settles up when the keyboard's comes back. Blizzard sets and removes the same values there.

## Reasons

- Only the core sees every module, and the client keeps one value for all of them.
- Every CVar held so far is a switch or a range, where the higher value also serves the lower demand.

## Rejected

- Each module asking again when another lets go: a removal raises nothing, so it would have to poll.
- Saving the player's value and writing it back: a crash would leave the setting changed.

## Known gaps

- A CVar where a lower value is the stronger demand does not fit. Tackletron's sound levels stay its own.
- Between another addon's removal and the next ask, the value is the player's.
- Not seen in game: the claim after a reload in a fight.

## Versions

- kit `MINOR` 145
- client 1.60.1 (71346)

## Tests

- Specs in `tests/loadorder_spec.lua`: "a temporary CVar two addons want goes with the last of them", "a hold never lowers the player's own value, and takes back one another addon changed or removed", "a secure value waits for the fight to end, and a reload in one is taken back from the save", "on the gamepad interface nothing is held or removed, and the keyboard's return puts it back".
- Mac, keyboard, 2026-12-18: Tackletron's pole went on and off, `SoftTargetInteract` still read 3 for Sparklescope, and a herb sparkled before any reload.

## Reopen if

- A module needs the lower of two values.

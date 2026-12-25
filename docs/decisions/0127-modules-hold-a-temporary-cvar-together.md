# 0127. Modules hold a temporary CVar together

- Date: 2026-12-14
- Status: accepted, seen on the Mac with the keyboard; amended 2026-12-23 ("at most") and 2026-12-24 (settings that load late), neither yet seen in game
- Scope: kit, every module that holds a game setting
- Kind: game settings

## Context

The client keeps one temporary value for a CVar, whoever set it, and removing it raises no event ([game.md](../game.md), "Temporary CVars"). Tackletron (0050) and Sparklescope 6000 (0114) both hold `SoftTargetInteract`. Read in both sources: unequipping a fishing pole removed the value Sparklescope's checked option still asked for. 0114 left a shared hold out until two modules held one CVar at once.

## Decision

- `lib:HoldCVar(module, name, value)` and `lib:ReleaseCVar(module, name)`. The core keeps each module's demand.
- The highest demand wins. The value goes with the last demand. Nothing is set where the player's own value is already as high.
- Amended 2026-12-23: `lib:HoldCVar(module, name, value, "at most")` asks for a value no higher. Any "at most" beats every "at least", and the lowest "at most" wins. It may lower the player's own value until it is let go. A module that needs one exact value asks for both.
- A value another addon sets is theirs while it fits what the modules ask for. The kit leaves it, and does not remove it.
- A value another addon lowers is put back, on `CVAR_UPDATE`. One it removes is put back when a holder asks again.
- In a fight a secure CVar waits for the end of it. A reload in a fight leaves a claim in the holder's saved table (another module's when the holder's is not written), and the next load takes the value back or removes it.
- Amended 2026-12-24: when the game's settings load (`VARIABLES_LOADED`) the kit settles every hold again a frame later. Blizzard's keyboard setup waits for that event and removes the temporary value of every setting the gamepad interface uses, soft interact's among them (`Blizzard_Gamepad/Core.lua`), and it can come after the world entry a module holds at.
- On the gamepad interface the kit sets and removes nothing, and settles up when the keyboard's comes back. Blizzard sets and removes the same values there.

## Reasons

- Only the core sees every module, and the client keeps one value for all of them.
- Most CVars held are a switch or a range, where the higher value also serves the lower demand. `SoftTargetInteractArc` is not: a wide arc finds more to sparkle, and picks a person beside the player in place of the bobber.
- What a hold means decides between two of them, so a third module needs no rank.

## Rejected

- A priority for each module: every new module would have to be ranked against the others.
- Each module asking again when another lets go: a removal raises nothing, so it would have to poll.
- Saving the player's value and writing it back: a crash would leave the setting changed.

## Known gaps

- Tackletron sets its sound levels itself, as it did before "at most".
- Between another addon's removal and the next ask, the value is the player's.
- Not seen in game: the claim after a reload in a fight.

## Versions

- kit `MINOR` 145, "at most" 159, late settings 162
- client 1.60.1 (71346)

## Tests

- Specs in `tests/loadorder_spec.lua`: "a temporary CVar two addons want goes with the last of them", "a hold never lowers the player's own value, and takes back one another addon changed or removed", "a secure value waits for the fight to end, and a reload in one is taken back from the save", "on the gamepad interface nothing is held or removed, and the keyboard's return puts it back", "at most beats at least, lowers the player's own value while it is held, and gives it back", "a lowered value waits for a fight's end, and a reload in one gives it back", "a hold comes back when the game's settings load late, on an older copy's frame too".
- Mac, keyboard, 2026-12-23: Sparklescope 6000 held four values at 14:44:08 and had to hold all four again at 14:44:09, as the client downloaded that character's settings (`Logs/AccountData.log`).
- Deck, 2026-12-15 to 21: the settings loaded after world entry in 12 of 210 loads, up to 2 s later (Sparklescope 6000's log).
- Mac, keyboard, 2026-12-18: Tackletron's pole went on and off, `SoftTargetInteract` still read 3 for Sparklescope, and a herb sparkled before any reload.

## Reopen if

- Two modules need different exact values at once.

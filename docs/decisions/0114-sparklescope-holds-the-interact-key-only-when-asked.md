# 0114. Sparklescope holds the Interact Key only when asked

- Date: 2026-12-11
- Status: accepted; the hold is the shared one (0127)
- Scope: Sparklescope 6000
- Kind: game settings

## Context

On keyboard and mouse, sparkles need Enable Interact Key (`SoftTargetInteract` with its keyboard flag). 0072 had Sparklescope never set it and say so once. 0072 reopens if keyboard sparkles are missed because the key is off. On the Mac they kept being missed.

## Decision

- Sparklescope gets a checkbox, "Auto Enable Interact Key", off by default.
- Checked, it holds `SoftTargetInteract` at `Enum.SoftTargetEnableFlags.Any` as a temporary value, on keyboard, while any sparkle kind is on.
- With the Gamepad UI it holds nothing.
- Unticking Blizzard's Enable Interact Key while it is held turns the option off. That removes the temporary value and leaves the player's saved one.
- The module learns of the untick from `Settings.SetOnValueChangedCallback("PROXY_ENABLE_INTERACT")`.

## Reasons

- 0072's reopen condition is met. Keyboard sparkles kept being missed on the Mac with the key off.
- `SetCVar` under a temporary value changes only the saved value, so Blizzard's box alone cannot turn a held key off (seen, Mac, keyboard, 2026-12-11; [game.md](../game.md), "Temporary CVars"). The callback restores the player's control, which was 0072's first reason against a hold.
- A temporary value is never saved, so it does not sync to the player's other machines.
- The option is off by default, so the player's own choice stands until they make another.

## Rejected

- A counted hold in the kit, shared across modules. Only Tackletron overlaps (0050), and it would need a new core call. Fable and Grok both advised against it for now.
- Watching `CVAR_UPDATE` or the settings window to spot the untick.
- The option on by default.

## Versions

- client 1.60.1
- Sparklescope6000 8fa4aad

## Tests

- In game, Mac, keyboard, 2026-12-11: with `SetTempCVar("SoftTargetInteract", 3)` held, unticking the box left `GetCVar` at 3 and the box reopened ticked. `RemoveTempCVar` then gave 1.
- In game, Mac, keyboard, 2026-12-11, Sparklescope6000 0ed5474: with the key off and the option checked, sparkles showed. Unchecking Blizzard's box turned the option off, the box stayed unchecked, and no error was raised.
- Not tested, the same on the Deck. The Gamepad UI holds nothing there.
- Not tested, whether Blizzard's "no interact key assigned" tip shows for a held key with no Interact binding (0072, "Tests").

## Reopen if

The callback taints the settings window, or two toolkit modules hold this CVar at once, which calls for the shared hold.

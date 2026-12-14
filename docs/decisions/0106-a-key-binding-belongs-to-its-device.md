# 0106. A key binding belongs to its device

- Date: 2026-12-02
- Status: accepted; seen on a Steam Deck (build 71139) in one module
- Scope: all modules
- Kind: follows Blizzard

## Context

A module with a press-to-act action has a default for each device and lets the player bind a key of their own in its key binding row.

Blizzard's row has two slots and no column per device. Either slot takes a keyboard key, a mouse button or a pad button (`Blizzard_Settings_Shared/Blizzard_Keybindings.lua:3-8`, `:76`). Bindings save for the account unless Character Specific Keybindings is on (`Blizzard_SettingsDefinitions_Frame/Keybindings.lua:295-303`), so a key bound at a keyboard is also there on a Steam Deck. Blizzard tells a pad key from a keyboard key with `IsBindingForGamePad(key)` (`Blizzard_ActionBar/Shared/ActionButton.lua:507`). Its pad-only bindings live in a context of their own, active only in controller mode (`Blizzard_Gamepad/Core.lua:54-56`, `Blizzard_Gamepad/Bindings.xml`).

Seen on a Steam Deck, 2026-12-02, build 71139: a keyboard key bound on a Mac counted as the module's own key on the controller. The module gave up its controller default, and the controller button did nothing.

## Decision

- A key counts only on the device it is on. Ask `IsBindingForGamePad(key)` of each bound key and compare it with the device in use.
- A key for the other device never takes this device's default.
- The key binding row stays as Blizzard builds it.

## Reasons

- It is how Blizzard's own bindings behave: one saved set, read per device.
- A player who binds a key at the keyboard has said nothing about the controller.

## Rejected

- Ignoring every keyboard key on a controller, pad keys or not: a pad button bound in the row would then not count either.
- A column or row per device: Blizzard's row has none, and the kit leaves it as built.

## Known gaps

- Seen in one module on a Steam Deck. The other way round, a pad button only and the keyboard's default, is not yet seen in game.
- `lib.KeysHere(...)` keeps the keys of the device in use (`MINOR` 145). A module passes it `GetBindingKey`'s answer.

## Reopen

- A second module needs the same read: move it into the kit.
- A client where `IsBindingForGamePad` is missing or answers wrongly for a bound key.

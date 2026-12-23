# 0100. The module's rows leave nothing that Options search reads unprotected

- Date: 2026-11-28
- Status: accepted, checks in game pending
- Scope: all modules
- Kind: gamepad and taint

## Context

Options search raised `ADDON_ACTION_FORBIDDEN` for `IsUserOAuthed`, blamed on Buffulator (0075). Search walks every row of every category in one execution (`Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua:612-640`) and then draws what matched, where Blizzard's Discord row asks `C_Discord.IsUserOAuthed` (`Blizzard_SettingsDefinitions_Frame/Social.lua:290-338`). The list itself is read through `securecallfunction` (`Blizzard_SettingsLayouts.lua:49`). Two fields of the module's rows are not:

- `initializer:MatchesSearchTags(words)` (`:628`). `CreateKeybindingEntryInitializer`, run by an addon, replaces that function on the row with one of its own (`Blizzard_Keybindings.lua:546`).
- `initializer.parentInitializer` (`:712`), read for each match. `SetParentInitializer`, run by an addon, writes it (`Blizzard_SettingControls.lua:145`). One letter matches nearly every row.

A slider could not be a child either: `BuildOptions` ignored `under` on a `choice`.

## Decision

- A key binding row is `Settings.CreateElementInitializer("KeyBindingFrameBindingTemplate", { bindingIndex, search = true })`, the template and data Blizzard's helper passes. Options search no longer finds the module's row by its key; Blizzard's Keybindings page still lists the binding. `docs/options.md` bans `CreateElementInitializer` with a module's own template, which is what the Deck measured; here the helper makes the same call (`Blizzard_Keybindings.lua:534`) and then replaces the search function, so the row differs from the helper's only there.
- `under` works on a checkbox and on a choice. The kit calls `Indent`, `AddModifyPredicate` and `AddEvaluateStateCVar` with the parent setting's variable, and never `SetParentInitializer`. Those are read in a row's `Init`, which runs inside `securecallfunction` (`Blizzard_SettingsList.lua`, the element factory).

## Reasons

- Blizzard's child listens for its parent through the same event, `SetOnValueChangedCallback` on the variable (`Blizzard_SettingControls.lua:338`, `:352`), and greys through the same predicates, so a slider greys as a checkbox does: dimmed, its stepper off, skipped by the d-pad (`:309-319`, `:782-787`).

## Rejected

- Leaving it as Blizzard's gap: 0075's evidence was two reads Blizzard does protect.
- Hiding the module's rows from search: `SetSearchIgnoredInLayout` writes a field search reads earlier still.

## Versions

- Kit MINOR 93.

## Tests

- `tests/loadorder_spec.lua`: a checkbox and a choice under a checkbox indent, grey and hear it change; no row sets a parent initializer; a key binding row is built without the helper; `under` names a checkbox above. Each fails with its rule removed.
- Mac, pending: with every module on 93, type one letter, then "discord", in Options search. Pass is no blocked action.
- Deck and Mac, pending: a child checkbox and a child choice grey with their parent; the d-pad skips them, and stops on them again when it is back on.
- Deck, pending: the d-pad stops on a key binding row, and A there takes a key, as it does on one the helper builds.

## Reopen if

- The d-pad cannot reach a key binding row on 93.
- Search still blocks on 93: read the blocked entry's tainted fields; another addon can taint the same search.

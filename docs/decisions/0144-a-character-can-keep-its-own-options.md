# 0144. A character can keep its own options

- Date: 2026-12-23
- Status: accepted, its three modules' exception superseded by 0148
- Scope: every module that saves its options on the account
- Kind: data

## Context

Options save on the account (0139), with no way for one character to differ. 0139 is to be reopened when an option needs both answers. A player who turns sparkles on for a gatherer has them on for every character.

- Blizzard shares most options and lets a character leave with one checkbox: "Character Specific Keybindings" (`Blizzard_SettingsDefinitions_Frame/Keybindings.lua:303`), "Character Specific Settings" for text to speech (`Blizzard_ChatFrame/Mainline/ChatConfigFrame.lua:2642-2666`) and "Character Specific Layout" in Edit Mode (`Blizzard_EditMode/Shared/EditModeDialogs.xml:23`).
- Product choice, 2026-12-23, after the same comparison with widely used addons, which share by default and let one character leave.

## Decision

- A module that saves its options on the account has one more checkbox, "Character Specific Settings", in Blizzard's words. It is off until the player turns it on.
- The kit adds the row, first on the page and above Enable, as "Character Specific Keybindings" is on Blizzard's Keybindings page. The Enable checkbox is in the set too. A module names a character's table in `LoadSaved`, and reads and writes its options through the table `CharacterSettings` returns.
- Turning it on the first time changes nothing, because the character starts from the account's options.
- Turning it off goes back to the account's options. The character's are kept for the next time.
- Buffulator, Grab-o-Matic and Omniadjustor stay on the character, with no such row.
- A working build's own section stays the account's.

## Reasons

- The two sets stay in their own saved tables and are never copied over each other. A session that ends badly, a failed step or a reset of one table cannot give the account a character's options.
- The returned table goes to the set in use on each read and write, and a write never depends on what the set holds, as the kit's `choice` rows already do for their own value. No module code asks which set it is.
- The character's set holds a value for every row, so a later change to the account's never shows through. An option added later starts from the account's.
- The row has no default. Blizzard's Defaults button skips a setting without one (`Blizzard_Settings_Shared/Blizzard_Setting.lua:139-148`), so it resets the set in use and never swaps the two.
- Each value that differs is told through the setting's `NotifyUpdate`, Blizzard's call for a value changed outside its setting (`Blizzard_Setting.lua:180-188`, `Blizzard_Settings.lua:206-211`). The open page and the module both hear it. What a row writes for the gamepad then goes through Blizzard's own secure helper (`Blizzard_GamepadSmartNavigation/Utility.lua:46-57`).

## Rejected

- Named profiles: a list to manage for a handful of options.
- The character's values put in the account's table for the session, and the account's put back at logout: no module would change a line, but an update's steps could run on one character's values, and a session with no logout would leave them as the account's.
- A checkbox beside each option: a player could not tell which rows are shared.
- The row last in the lead block, under Enable, as first built on 2026-12-23: it read as one more option of the addon's.

## Versions

- Kit `Work.lua` only, with no `MINOR` change.

## Tests

- `tests/loadorder_spec.lua`: a character's own options never reach the account or another character. Turning it on changes nothing, and off goes back. A step sees each set's own values. A missing value, an option added later, a write before the page is built and an option that is gone are each covered, and Defaults resets the set in use.
- `tests/conformance.lua`: a module with the row names no option as `ns.db.<key>`. It does not see `ns.db[key]`, or `ns.db` passed on under another name.
- Steam Deck, 2026-12-24, client build 71619: the row was turned on and off with the controller in six modules. The other rows followed at once, and the log has no blocked action.

## Reopen if

- The controller is blocked after the row is used.
- Players ask for more than two sets of options.

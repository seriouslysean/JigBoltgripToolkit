# Client notes

What WoW Forever's client does that any toolkit module can run into, as measured or read in Blizzard's own code. A fact only one module depends on stays in that module's `docs/client-notes.md`. Blizzard's UI source for this client: [Gethe/wow-ui-source, `forever` branch](https://github.com/Gethe/wow-ui-source/tree/forever). Rules that follow from these are in [standards.md](standards.md), "Gamepad UI".

## Gamepad

- Gamepad navigation refuses to move when it reads a value addon code wrote: `SmartNavigation:Navigate` calls `SelectButton`, whose `EnsureIsSecure` fails, prints "Interface action failed because of an AddOn" and drops the move (`SmartNavigation.lua`). Scrolling a Blizzard `ScrollBox` reads each row's element data (`HandleScroll`), so rows an addon inserts break navigation of the whole list (Recipe Vacuum, Steam Deck, 2026-11-26).
- That message fires no event, and the taint log stays empty for it. A working build logs it where Blizzard prints it (`ChatFrameUtil.AddSystemMessage`), with the stack. It prints once per session.
- Opening a Blizzard menu or panel from addon code hands the gamepad frame manager tainted state; a later secure reader is then blocked with `ADDON_ACTION_FORBIDDEN: SetPreferredGamepadInteractTarget()` (`MainActionBarFrame.lua`, `UpdateInteractIcons`). Reported for Forever as Stanzilla/WoWUIBugs#896. The fix is not doing it (Recipe Vacuum, Deck, 2026-11-26).
- Taint spreads: after Recipe Vacuum's list insertion, opening the character window from the gamepad radial raised "attempt to compare a secret number value (execution tainted by 'RecipeVacuum')" in `TextStatusBar.lua`.
- Smart navigation focuses any `Button` or `EditBox`, and anything with an `OnMouseUp` or `OnMouseDown` script (`Utility.lua`, `SmartNavigation_CanFocusFrame`), found among a window's child frames. A plain `ScrollFrame` it scrolls with `SetVerticalScroll` only.
- An addon can jump the d-pad between its own buttons with `SmartNavigation_AddJumpNavigationOverride(button, SMART_NAV_INPUT_DIRECTION.RIGHT, target)` and the matching Clear functions (`Utility.lua`). Only out of combat: an override set from addon code is refused in combat, and a stale one shows the blocked-action message there (`SmartNavigation.lua`, the override handling in `Navigate`). Set and clear them out of combat, and again after `PLAYER_REGEN_ENABLED` (Recipe Vacuum, 2026-11-26).
- A template from a load-on-demand Blizzard addon (`CollectionsProgressBarTemplate` in `Blizzard_Collections`) does not exist until that addon loads, and `CreateFrame` errors on it. Loading Blizzard's addon from ours risks taint; build the frame from the template's own textures instead (Recipe Vacuum, Deck, 2026-11-26).
- `ProfessionsOutputButtonTemplate`'s ring is 68 px on a 47 px button, so it needs about 10 px clear on each side; Blizzard's schematic gives it 28.
- The professions window's gamepad Create press clicks `CraftingPage.CreateButton` whenever it is enabled, even while hidden (`Blizzard_ProfessionsFrame.lua`, `CanCreate`).
- Under the Gamepad UI, Forever shows one UI window at a time. Forever's `InputUtil.lua` switches interface style (Mkb or Gamepad) on `INPUT_DEVICE_INTERFACE_TRANSITION` with no reload, so a check made at load can go stale; the kit asks `IsGamepadUI()` at each use. Not yet seen on the Deck: whether `InputUtil.IsGamepadUIEnabled()` itself changes on a live switch.
- Taint blame follows the file a function came from. LibStub keeps the first-loaded copy of the highest `MINOR`, so the core's code is the copy in the alphabetically first addon carrying it, and the game names that addon for any taint the core causes; the work file runs from each module's own folder, so its code is named for its own module. The split's taint attribution is not yet seen on the Deck. Seen on the Deck, 2026-11-27: `taint.log` showed Tackletron's options built from `AutoOmniadjustor/Libs/JigBoltgripToolkit`. A blame line naming one module can be the kit's, so the working build files each error and block under the module its stack names, not the game's blame (decision 0065).
- A block with no "Execution tainted ... while reading global" line before it means the tainted value is a field on a Blizzard table, which `taintLog` never names. The working build therefore lists, on each blocked action, every field an addon wrote in the gamepad tables (log lines `tainted field path=… addon=…`) (`GamepadSharedUtility`, `GamepadMainActionBarFrame`, `SmartNavigation`, `GamepadMode`, `CVarCallbackRegistry`; depth 4, first 40), with the addon `issecurevariable` names: the log line "tainted gamepad fields". Added 2026-11-27 for the SetPreferredGamepadInteractTarget blocks (Tackletron 11:50, AutoOmniadjustor 07:02).
- A gamepad bar trigger held with a face button arrives as that button's own binding: RT + X as plain `PAD3`, LT + X as `SHIFT-PAD3` (LT is also the emulated Shift). `GamepadMode.OnCrossBarModifierChanged`, run by the `GAMEPADLEFTMOD`/`GAMEPADRIGHTMOD` bindings, is the hookable moment a trigger changes (Tackletron, 2026-11-26).
- In the Gamepad UI, a normal key binding on a pad button loses to the gamepad bars' own binding context (`GamepadModeInGameCore`); only an override binding outranks it. A module that wants a pad button sets an override click on its own secure frame, out of combat (Tackletron, 2026-11-26).
- `GAME_PAD_ACTIVE_CHANGED (isActive)` fires on switching between gamepad and keyboard and mouse; working-build logs record it as `input device=…` lines.
- On the Steam Deck the controller layout's key picker has no Print Screen; bind a numpad key (Num Pad \* is untouched by Num Lock) to a back button with Double Press, and WoW's Screen Shot to that key. Each WoW screenshot is logged (`SCREENSHOT_SUCCEEDED`) with the file's own time stamp.

## Settings pages

- Blizzard orders its own Settings pages with `CUSTOM_GAMEPLAY_SETTINGS_ORDER` (`GameplaySettingsGroup.lua`) and titles them `COMBAT_LABEL`, `SETTINGS_KEYBINDINGS_LABEL`, `AUDIO_LABEL`.
- `CreateSettingsButtonInitializer`'s click handler receives the clicked button (`Blizzard_SettingControls.lua`), not text.
- Known gap, not fixed: a row of an addon's options page drawn in combat prints "Interface action failed because of an AddOn" (Mac, 2026-11-28, Options open in combat; the stack holds Blizzard files only). Each row's `Init` marks its tooltip for gamepad navigation (`Blizzard_SettingControls.lua:376`, `SmartNavigation_SetButtonFrame`); the row's data was made by addon code, so the write runs insecure and `SecureHelper.lua:26-28` refuses it in combat. Read from the source, not measured: Blizzard's own rows write directly (`SecureHelper.lua:145-150`), and the frame only lacks its tooltip mark until it is drawn again out of combat. Reached by opening or scrolling any addon's options page mid-fight; nothing in the kit or the modules redraws a settings list. A fix would mean no settings rows at all.
- An addon's Settings dropdown runs the addon's option function when opened, so it taints under the Gamepad UI; Blizzard's slider does not open a menu.

## Text and language

- `string.lower` folds only A to Z; `CaseAccentInsensitiveParse(text)` is the client's own fold for every language, and `strcmputf8i` compares the same way.

## Saved data

- Saved variables are written only at logout, `/reload` or quitting the game; a crash loses the session's log.

## Repository and CI

- The Battle.net Agent sets every file under `/Applications/World of Warcraft` to mode 777 and follows the `AddOns` symlinks into the module clones (2026-11-28; its log reads "Build marked non-playable for wowf: Permissions check failure (2113)", then "Start Update of wowf", in the second the modes change). So every clone symlinked into `AddOns` sets `git config core.fileMode false`, or git shows each file as changed to 100755.
- With `core.fileMode false` a new script is committed without its execute bit, and CI cannot run it (exit 126). Give it the bit in the index: `git update-index --chmod=+x <file>`.
- Run a module's CI with act before its first push, not only the kit's.

- `GetProfessions()` gives nothing while an addon's files load: a session line written at `ADDON_LOADED` read no profession ranks for a level 30 character with professions (Deck, 2026-11-29, 8 of 8 session lines). The kit writes them on `PLAYER_ENTERING_WORLD` instead (`LogCharacter`). Unverified until the next Deck log: that they read there.

## Audited source

The commit of Gethe/wow-ui-source `forever` the kit's lists, citations and notes were last checked against; `tools/client-audit.sh` starts from it, and each audit moves it (`.claude/skills/client-audit/SKILL.md`).

- Last audited: 1.60.1.71139, `d9c22e32cb240afb82bb2ecefbb78ef935333f59`.

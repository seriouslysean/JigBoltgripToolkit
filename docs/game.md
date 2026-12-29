# Game

What WoW Forever's client does, measured or read in Blizzard's code. Put game facts here and each module's decisions in its `docs/design.md`.

- Blizzard's UI source: [Gethe/wow-ui-source, `forever` branch](https://github.com/Gethe/wow-ui-source/tree/forever).
- The rules that follow from these: [rules.md](rules.md), "Gamepad UI".
- Seen: in game on 71037 or a later 1.60.1 build, not again on 71139, device named only when recorded.
- Source: Blizzard's UI source at 2b3f093, build 71619.
- Not seen: open.

## Gamepad

- In the Gamepad UI the trade window has buttons forbidden to addons. `GetDebugName` on one raises an error (Deck, 2026-12-12). Ask `IsForbidden` before any other method on a button the cursor lands on.
- Navigation refuses to move when it reads a value addon code wrote. `SmartNavigation:Navigate` calls `SelectButton`, whose `EnsureIsSecure` fails and prints "Interface action failed because of an AddOn" (`SmartNavigation.lua`).
- Scrolling a Blizzard `ScrollBox` reads each row's element data (`HandleScroll`). Rows an addon inserts break the whole list (Recipe Vacuum, Steam Deck, 2026-11-26).
- That message fires no event and leaves the taint log empty. Blizzard prints it once a session (`ChatFrameUtilOverrides.lua`, `DisplayInterfaceActionBlockedMessage`).
  - A working build logs every burst of refusals with the stack, and a player's build logs the one Blizzard prints.
- Opening a Blizzard menu or panel from addon code taints the gamepad frame manager's state (Recipe Vacuum, Deck, 2026-11-26, and Stanzilla/WoWUIBugs#896).
  - A later secure reader is blocked with `ADDON_ACTION_FORBIDDEN: SetPreferredGamepadInteractTarget()` (`MainActionBarFrame.lua`, `UpdateInteractIcons`).
- Taint spreads. After Recipe Vacuum's list insertion, opening the character window from the gamepad radial raised "attempt to compare a secret number value (execution tainted by 'RecipeVacuum')" in `TextStatusBar.lua`.
- Smart navigation focuses any `Button` or `EditBox`, and anything with an `OnMouseUp` or `OnMouseDown` script, among a window's child frames (`Utility.lua`, `SmartNavigation_CanFocusFrame`). A plain `ScrollFrame` it scrolls with `SetVerticalScroll` only.
- `SmartNavigation_AddJumpNavigationOverride(button, SMART_NAV_INPUT_DIRECTION.RIGHT, target)` and the matching Clear functions jump the d-pad between an addon's buttons (`Utility.lua`).
  - An override set in combat is refused, and a stale one shows the blocked-action message there. Set and clear out of combat, and after `PLAYER_REGEN_ENABLED` (Recipe Vacuum, 2026-11-26).
- A template from a load-on-demand Blizzard addon (`CollectionsProgressBarTemplate`, `Blizzard_Collections`) does not exist until that addon loads. `CreateFrame` errors on it (Recipe Vacuum, Deck, 2026-11-26).
  - Loading Blizzard's addon from a module risks taint. Build the frame from the template's own textures.
- `ProfessionsOutputButtonTemplate`'s ring is 68 px on a 47 px button. It needs about 10 px clear on each side. Blizzard's schematic gives it 28.
- The professions window's gamepad Create press clicks `CraftingPage.CreateButton` whenever it is enabled, even hidden (`Blizzard_ProfessionsFrame.lua`, `CanCreate`).
- Under the Gamepad UI Forever shows one UI window at a time. Opening the character window from the gamepad radial closed Professions (Steam Deck, 2026-11-26).
- `InputUtil.lua` switches interface style (Mkb or Gamepad) on `INPUT_DEVICE_INTERFACE_TRANSITION` with no reload. The kit asks `IsGamepadUI()` at each use.
  - Not yet seen on the Deck, whether `InputUtil.IsGamepadUIEnabled()` itself changes on a live switch.
  - The event carries `newMode, oldMode` (source, `Blizzard_APIDocumentationGenerated/InputDocumentation.lua:343-349`).
- Taint blame follows the file a function came from. LibStub keeps the first-loaded copy of the highest `MINOR`. The game names the alphabetically first addon carrying the core for any taint the core causes.
  - Seen on the Deck, 2026-11-27. `taint.log` showed Tackletron's options built from `AutoOmniadjustor/Libs/JigBoltgripToolkit`.
  - `Work.lua` runs from each module's folder and is named for its module. Its taint attribution is not yet seen on the Deck.
  - A refusal made in Blizzard's own code names no addon, and its stack may hold no toolkit addon. The kit's line then adds `stack_addon=`, the first other addon on the stack. On the Deck, 2026-12-15, two refusals in `SecureHelper.lua` (`RefreshButtonGroups`) were set off by another addon's `CreateFrame` on the loot window, and were logged as `owner=unknown blamed=-`.
  - The kit keeps a stack's top 12 lines and bottom 8, because the top alone lost the code that opened a menu in a refusal under `Menu.lua` (Deck, 2026-12-15).
- A block with no "Execution tainted ... while reading global" line before it means the tainted value is a field on a Blizzard table, which `taintLog` never names. The working build's field list names it ([rules.md](rules.md), "Working build helpers").
  - A row of any addon's options page has fields that addon wrote (`tooltipFunc`, the cursor anchor), as Blizzard draws it with the row's own `InitFrame`. Alone they are no fault (Deck, 2026-12-13, every toolkit page).
  - Touching the Deck's trackpad fires `GAME_PAD_ACTIVE_CHANGED` and not `INPUT_DEVICE_INTERFACE_TRANSITION`: six flips wrote no line for the second (Deck, 2026-12-13, Tackletron `2203edb`).
  - The gamepad tables walked are `GamepadSharedUtility`, `GamepadMainActionBarFrame`, `GamepadMode`, `CVarCallbackRegistry` and, last, `SmartNavigation`, the ones behind the `SetPreferredGamepadInteractTarget` blocks of 2026-11-27.
  - The action bar tables walked are `OverrideActionBar`, `MainActionBar`, `ActionBarButtonEventsFrame`, `ActionBarActionEventsFrame` and `HelpTip`, the ones behind the `OverrideActionBarButton3:SetAttribute()` block of 2026-11-25.
  - A frame in the list is named by its global name, else by its path, with `[table]` where a set keys it.
- Every button made from `ActionBarButtonTemplate` registers in `ActionBarButtonEventsFrame.frames`, a list, when it loads. The gamepad bars' standard buttons load through the same code (read in source, `Blizzard_ActionBar/Shared/ActionButton.lua:469` and `1714-1716`, `Blizzard_GamepadActionBars/ActionBarButton.lua:1055-1058`).
- `ActionBarActionEventsFrame.frames` is a set keyed by the button frames themselves, each set to itself (read in source, `ActionButton.lua:348-350`).
- A frame pool keeps its active frames as keys set to `true`, so `HelpTip.framePool.activeObjects` reaches each shown tip only through a key (read in source, `Blizzard_SharedXMLBase/Pools.lua:150`, `Blizzard_SharedXML/HelpTip.lua:150`).
- `issecurevariable` takes only a string key. A module's scan that passed a frame key raised `Usage: issecurevariable([table,] "variable")` in game.
- Blizzard's aura container asks a frame it is handed `IsForbidden` before it uses the frame (read in source, `Blizzard_AuraContainer/Blizzard_AuraContainerUtil.lua:315`). The scan asks the same before it reads a frame's name or fields, and skips a forbidden one.
- Not seen in game, whether the scan names the writer of the `OverrideActionBarButton3:SetAttribute()` block, and what one scan costs on the Deck.
- A gamepad bar trigger held with a face button arrives as that button's binding, RT + X as `PAD3`, LT + X as `SHIFT-PAD3` (Tackletron, 2026-11-26).
  - `GamepadMode.OnCrossBarModifierChanged`, run by the `GAMEPADLEFTMOD`/`GAMEPADRIGHTMOD` bindings, is the hookable moment a trigger changes.
- 1.60.2 removes `GamepadSharedUtility.InputBindingManager` and keeps its replacement private (source, test client build 71567, `Blizzard_GamepadSharedUtility/GamepadSharedUtility.lua`, `Blizzard_GamepadInputStack/Secure.lua`).
  - A working build's scan can't read the bindings there, and its lines say `bindings=hidden`, so a `count=0` beside it covers the other tables only ([rules.md](rules.md), "Working build helpers").
  - A gamepad bar's `IsActionBarUsable()` gives the same answer on 1.60.1 and 1.60.2 in play and in menus (source, `Blizzard_GamepadActionBars/MainActionBarFrame.lua`, `AreActionBarsUsable`).
  - It is always true in Edit Mode. On 1.60.1 it is also true while `GamepadActionBarEditFrame` takes the buttons (source, `Blizzard_Gamepad/Utility/Bindings/HoldBindings.lua`, `SetOverrideAllowLeftRightModifiers`).
  - `Gamepad.PreferredGamepadInteractTargetChanged` does not fire for Edit Mode. An addon that waits for that event listens to `EditMode.Enter` and `EditMode.Exit` too, and asks a frame later (source, `MainActionBarFrame.lua`, `Blizzard_EditMode/Shared/EditModeManager.lua:105`, `:124`).
- A normal key binding on a pad button loses to the gamepad bars' binding context (`GamepadModeInGameCore`). Only an override binding outranks it (Tackletron, 2026-11-26).
  - Set an override click on the addon's own secure frame, out of combat.
- `GAME_PAD_ACTIVE_CHANGED (isActive)` fires on switching between gamepad and keyboard and mouse. Every build's log has it as `input device=…`.
- The Steam Deck's key picker has no Print Screen. Bind a numpad key (Num Pad \* ignores Num Lock) to a back button with Double Press, and WoW's Screen Shot to that key.
  - Each screenshot is logged (`SCREENSHOT_SUCCEEDED`) with the file's time stamp.
  - An addon may call `Screenshot()` itself, with no key pressed (read in source, `ClientDocumentation.lua:95`, build 71619).
- An addon-made `ScrollBox` is refused at selection. `EnsureIsSecure` under `SelectButton` prints "Interface action failed because of an AddOn". Its rows are found (Deck, 71139, 2026-11-30).
- A plain `ScrollFrame` scrolled by engine calls navigates clean, over a hundred moves (Deck, 71139, 2026-11-30). Recipe Vacuum's list, with real buttons near the view only, took 88 and 104 cursor moves with no refusal.
- A pool of one screenful of relabelled rows left the d-pad stuck at the last row shown (Steam Deck, 2026-11-26).
- The nearest-button search measures a button from its rect's center unless it has a custom cursor anchor (`SmartNavigation_SetCustomCursorAnchorPointForFrame`). Small controls beat a 270 px row (Deck, 71139, 2026-11-30).
- `HandleScroll` centers the button the search lands on, so each re-entry can move a list half a view (Deck, 71139, 2026-11-30).
- A frame that comes back gets the cursor on the button it was last on, else on its `SetTargetButtonForFrame` button (source, `SmartNavigation.lua:951-954`).
- `SmartNavigation:HideCursor()` also forgets the button the cursor was on. Pass `true` to keep it (source, `SmartNavigation.lua:396-409`).
- The wrapped `SelectTopLeftButton()` and `SetTargetButtonForFrame(activeInfo.frame, button)` move the cursor from addon code out of combat, clean (Deck, 2026-11-29, build not recorded).
- `SetScrollFrameForFrame` on a Blizzard window's record points the right stick at an addon's scroll frame, clean (Deck, 71139, 2026-11-30).
- The cursor stays drawn where a button was when that button hides (Deck, 2026-11-29).
- `MenuUtil.CreateContextMenu` and `Menu.ModifyMenu` entries from addon code taint. Opening the world map from addon code taints, `/mappin` from a secure button does not (decision 0068, Deck, 2026-11-27).
- The map takes the left panel slot and pushes the profession window to the center (Deck).
- The bags under the Gamepad UI bind Y, A, X, B and Back in their footer, and the shoulders in a binding group of their own (source, `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:3430-3555`, `SetupGamepad`; key names in `Blizzard_SharedXML/Shared/GamepadConstants.lua:7-37`).
  - Smart navigation binds the d-pad, A to click, B to close and the right stick to scroll (source, `SmartNavigation.lua:230-244`).
  - The frame controls manager binds both triggers to move between windows (source, `Blizzard_GamepadSharedUtility/FrameControlsManager.lua:181-185`).
  - None of the three binds a stick press.

- A layout that moves on focus moves rows under the cursor (Recipe Vacuum's panel, 2026-11-26).

## Gamepad buttons and bars

All read from source.

- Interact (slot 5) acts on release for a tap and at 0.5 s for a hold (`MainActionBarFrame.lua`, `SetupNonBindableInteractFunction`; `InputButtonUtility.lua`).
- Inspect (slot 6) acts on release and opens the target's menu. With no target it does nothing (`SetupNonBindableInspect`).
  - An addon's secure button bound to Inspect's key can pass a tap on as a `click` on `topBar.Right.ActionButton2`, with `useOnKeyDown` false. The menu opened on both taps with a target and on none of 10 holds of 0.77 s or more, 2 of them with a target. No action was blocked (Deck, 71619, 2026-12-26).
- Y and every other gamepad bar button act on the page's active bar. `GamepadMainActionBarFrame.PageUnit:GetActiveBar()` is the top bar only with no trigger held and no pet or stance bar in its place (source, `PageUnit.lua`, `ActionBarModKeyDownStateCheck`).
- A gamepad bar button that is pressed keeps its release, even if its key is bound to something else in between (`MainActionBarFrame.lua`, `PressActionButton`). Take a key before its press or after its release.
- `IsKeyDown` accepts any string and raises "bad argument #1" for `nil`, `true`, `false` and a table. It took all 49 strings tried, `""` and made-up names among them, also with no controller active (seen, Deck, 1.60.1 build 71619, 2026-12-29).
  - So the error a player's Tackletron v0.1.0-beta.5 logged there (1.60.1, 2026-12-29) came from a call with no key, not from a key's name or a controller that is off.
- While a targeting modifier is held, Inspect's icon becomes the next raid marker.
- Both shoulders page the action bars. A shoulder picks a party member (`GamepadPersistentInputLegend.lua`).
- The radial's choice acts on the direction's release and ignores a release it never saw pressed (`GamepadRadial.lua`, `OnButton`).
- `GamepadMode.IsTargetingModifierDown()` is false while both shoulders are held, when `IsHUDBindingModifierDown()` is true (`HoldBindings.lua`, `SetTargetModifier`).
- Asking changes nothing. The same file's registration calls announce the changes.
- The pad bars' buttons force `useOnKeyDown` true (`ActionBarButton.lua`, `GamepadActionBarStandardButtonMixin:OnLoad`).
- The pad bars draw D-pad buttons square (40) and face buttons round (38), art set from code (`ActionBarStyles.lua`; `ActionBarButton.lua`).
- The action button template's art depends on files the client picks (`Blizzard_ActionBar.toc`, `ActionButtonOverrides.lua`).
- Blizzard's class action button shows its pad prompt whenever it shows (`ClassActionFlyout.lua`, `OnShow`).
- The bars show their prompts only with Edit Mode's button prompts on, off in the preset (`MainActionBarFrame.lua`, `SetShowButtonPrompts`).

## Interact and soft targets

- The Interact Key is unbound by default, and Enable Interact Key is off by default (seen).
- Keyboard and mouse soft interact is `SoftTargetInteract` with `Enum.SoftTargetEnableFlags.Kbm` (source).
- Nearby players count as soft interact targets (seen).
- With nothing soft-targeted, `INTERACTTARGET` acts on the current target (source).
- On a controller Blizzard sets a temporary `SoftTargetInteract` of 1 on every target and combat change (source, `Blizzard_GamepadTargeting/TargetLogic.lua`, `UpdateSoftTargetInteract`).
- It sets 0 only in combat with an attackable target (same source). This covers the Deck's Enable Interact Key being off (2026-11-27).
- Keyboard and mouse reach: `SoftTargetInteractRange` 10, `SoftTargetInteractArc` 0, directly ahead (Ketho/BlizzardInterfaceResources, `forever`).
- On a controller Blizzard sets temporary 20 and 1 (source, `Blizzard_Gamepad/Core.lua`, `SetupCVarsForInputMode`).
- `SoftTargetInteractRange` sets how far a target is picked, not how far it is reached (seen, Deck, gamepad, 2026-12-11).
- Past reach the pick still shows and the Interact button is grayed out. A press does nothing (same test).
- The nearest object takes the pick (same test).
- With the range at 20, a herb stays the pick out to 16.1 yd and is not picked from 17.4 yd (seen, Mac, 2026-12-11).
- `UnitPosition("player")` returns a position on this client (same test).
- Not measured, whether the client accepts a range above 20, and how far other kinds of object are picked.

## Secure buttons and combat

- Order the templates `ActionButtonTemplate, SecureActionButtonTemplate`, as `ActionButton.lua` does (seen).
- The other order lets `Flyout_OnClick` (`Blizzard_Flyout/Flyout.xml`) replace the secure click, and the button does nothing (seen).
- A button registered for `AnyUp` only needs `useOnKeyDown` false, or `SecureActionButton_OnClick` waits for a down click (seen).
- Cast on Key Down is on by default (seen).
- A secure button with `useOnKeyDown` false acts on the release, a pad press included (source, `SecureTemplates.lua`, `SecureActionButton_OnClick`).
- A mouse click on an action button acts on release. Only keys follow Cast on Key Down (source, `SecureTemplates.lua`, `isSecureMousePress`). An addon cannot pass `isSecureAction`.
- A protected frame cannot anchor to a texture ("Cannot anchor protected frames to regions"). Anchor it to the frame (seen).
- Key bindings arrive as `LeftButton`, so a right-click is never a key press (source).
- `/equipslot` and `/use` in a secure macro equip on a key press (seen).
- `PLAYER_REGEN_DISABLED` fires before lockdown. `InCombatLockdown()` is still false inside it (source).
- In that handler `C_Item.EquipItemByName("item:<id>", slot)` from addon code equipped weapons. Later in combat it does not (seen, 2026-11-25).
- A secure button whose macro was set before combat swaps weapons in combat (seen).
- `SetOverrideBinding` with no action clears one key (source, `Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua`, `HANDLE:ClearBinding`).
- An override click binding on a pad button delivers the release as well as the press. 25 taps gave 25 casts (Deck, 2026-12-01, Tackletron 7eeeb7d).
- A button whose key is rebound while it is down stays drawn pressed (Deck capture 141759, 2026-12-01).
- Blizzard resets such a button with `SetButtonState("NORMAL")` itself (source, `Blizzard_GamepadActionBars/ActionBar.lua`, `CollapseActionButtons`).
- Not seen, where the release goes when a held pad button's binding changes.
- `EditMacro` gets slower with more action slots that hold a macro, cause unknown (Buffulator, Deck, client build 71346, 2026-12-13 and 2026-12-14).
  - 2 slots and 8 macros, 0.2 ms, one edit.
  - 7 slots and 10 macros, 3.3 ms on average over 177 edits.
  - 14 slots and 27 macros, 4.7 to 10.0 ms over 15 edits. A later run gave 6.4 ms on average, 8.7 at most, over 50.
  - 24 slots and 28 macros, 5.3 to 6.7 ms for a whole run with one edit, over 6 runs (Bindarang, Deck, 71619, 2026-12-27).
  - A new icon costs the same as a new body.
- A secure attribute and a macro body set in `PLAYER_REGEN_DISABLED` hold through the fight. `EditMacro` there took 6.5 ms (Buffulator de4adb8, Deck, 71542, 2026-12-18).
- Auras still read in `PLAYER_REGEN_DISABLED` (Buffulator de4adb8, Deck, 71542, 2026-12-18).
- A self buff cast from a macro in cat form leaves the form and casts (Buffulator de4adb8, Deck, 71542, 2026-12-18).
- A `/castsequence` starts over at its first step after its last step succeeds (source, `Blizzard_ChatFrameBase/Shared/CastSequenceManager.lua:44-50`, and seen on the Deck, 71542, 2026-12-18).
- `C_Spell.GetSpellQueueWindow()` gives milliseconds. It read 400 (Buffulator 5443fd2, Deck, 71346, 2026-12-14). The API documentation names no unit.
- `PlayerCastingBarFrame` is a bottom managed frame with anchor points only while shown (source, `ManagedFrameSystem.lua`).
- What is anchored to the cast bar is not drawn while it is hidden, and jumps when it hides (seen).

## Taint

- `HelpTip:Show` writes the tip's `info` on a pooled Blizzard frame (source, `Blizzard_SharedXML/HelpTip.lua`, `Show`, `HelpTipTemplateMixin:Init`).
- Blizzard's action bar update then reads it tainted and is blocked in combat (Tackletron, 2026-11-27).
- The override bar's buttons walk every active tip on each slot change, and the next sets a protected attribute (source, `OverrideActionBar.lua`, `ActionButton.lua`).
- That is the likely cause of "ADDON_ACTION_BLOCKED Tackletron, OverrideActionBarButton3:SetAttribute()" (2026-11-25). Read in source, a Mac `taint.log` would confirm it.
- `hooksecurefunc` on `GamepadSharedUtility.InputBindingManager`'s `AddBindingSet`, `RemoveSet` and `ClearBindings` was followed by blocks on `SetPreferredGamepadInteractTarget` (Deck `taint.log`, 2026-11-27).
- The blocks came through `RemoveSet` when B closed the bags and `AddBindingSet` when a radial opened (same log).
- Unconfirmed that the hooks caused them, until the same steps run clean.
- `UpdateInteractIcons` fires `Gamepad.PreferredGamepadInteractTargetChanged` after that protected call (source, `MainActionBarFrame.lua`).

## Temporary CVars

- `C_CVar.SetTempCVar` values are never saved. `C_CVar.RemoveTempCVar` brings back the saved value (source, `Blizzard_Gamepad/Core.lua`).
- A reload keeps temporary values. `PLAYER_LOGOUT` fires on a reload too.
- The game's settings can load after world entry. `VARIABLES_LOADED` came after `PLAYER_ENTERING_WORLD` in 12 of 210 loads, up to 2 s later (Deck, 2026-12-15 to 21), and the client downloads a character's settings then (Mac, `Logs/AccountData.log`, 2026-12-23).
  - Not measured, whether `GetCVar` gives the player's own value before it.
  - Blizzard's keyboard setup waits for it, then removes its temporary values, an addon's among them (source, `Blizzard_Gamepad/Core.lua`).
- `SetTempCVar` raises `CVAR_UPDATE`. Three sets logged `count=6` nearly every time, two frames listening (Deck and Mac, 71139, 2026-11-27 and 28).
- `RemoveTempCVar` raised none in 18 of 18 clean removals, 15 Deck and 3 Mac (same logs).
- Two removals in combat logged one event each, consistent with Blizzard's own `SoftTargetInteract` write. Two others overlapped a set within 2 s (same logs).
- `SetCVar` under a temporary value changes only the saved value (seen, Mac, keyboard, 2026-12-11).
  - `GetCVar` and Blizzard's checkbox keep showing the temporary value.
  - `RemoveTempCVar` then brings back that newest saved value, not the one from before the temporary.
  - Not measured, whether that `SetCVar` raises `CVAR_UPDATE`.
- The temporary value is one, shared by every addon. Another addon's set raises `CVAR_UPDATE`. Its removal raises nothing.
- Once the Audio page has been open in a session, its slider can save a temporary value as the player's own (Mac, 71139, 2026-12-04, Music went 0.9, 0.2, 0.05, 0).
  - The panel answers `CVAR_UPDATE` (`Blizzard_SettingsPanel.lua`, `OnCVarChanged`). The slider then holds the value snapped to its step, and `OnSliderValueChanged` sets it (`Blizzard_SettingControls.lua`).
  - A value already on a step is saved too. The check is exact (`Blizzard_Setting.lua`), and `GetCVar` returns 14-digit text.
  - Keep the player's value when setting the temporary one. Write it back on removal if the saved value moved.
  - Give the player's values back while `SettingsPanel` is open (Tackletron `Sound.lua`).
- A force-quit kept nothing the slider had saved. `WTF/Config.wtf` still held the old volumes (Mac, 71139, 2026-12-04, one run).
- Changing sound volumes in combat lockdown blocks nothing (Mac, 2026-11-27, 14:58:51, the music came back and `taint.log` held no block).

## Settings pages

- An XML template in an embedded library is defined again by each addon that embeds it, and the client warns on the second (in game, 2026-11-25).
- Blizzard orders its Settings pages with `CUSTOM_GAMEPLAY_SETTINGS_ORDER` (`GameplaySettingsGroup.lua`) and titles them `COMBAT_LABEL`, `SETTINGS_KEYBINDINGS_LABEL`, `AUDIO_LABEL`.
- `CreateSettingsButtonInitializer`'s click handler receives the clicked button (`Blizzard_SettingControls.lua`), not text.
- An addon's Settings dropdown runs the addon's option function when opened, so it taints under the Gamepad UI. Blizzard's slider opens no menu.
- Known gap, not fixed. A row of an addon's options page drawn in combat prints "Interface action failed because of an AddOn" (Mac, 2026-11-28, Options open in combat, the stack holds Blizzard files only).
  - One such moment raised 297 refusals in 3 seconds (Deck, 71346, 2026-12-13).
  - Read from source, not measured. Each row's `Init` marks its tooltip for gamepad navigation (`Blizzard_SettingControls.lua:376`, `SmartNavigation_SetButtonFrame`). The row's data is addon-made, so `SecureHelper.lua:26-28` refuses the write in combat.
  - Blizzard's own rows write directly (`SecureHelper.lua:145-150`). The frame lacks only its tooltip mark until drawn again out of combat.
  - Who reaches it. Anyone opening or scrolling any addon's options page mid-fight. A fix would mean no settings rows at all.

## Templates

- `AutoCastOverlayTemplate` needs no action button. `Corners` always shows. `Shine` shows and rotates only after `ShowAutoCastEnabled(true)`, while the frame is shown (source, `Blizzard_UIPanelTemplates/Mainline/AutoCastTemplates.xml:3-41`; `AutoCastTemplates.lua:3-26`).

## Text and language

- `string.lower` folds only A to Z. `CaseAccentInsensitiveParse(text)` is the client's fold for every language, and `strcmputf8i` compares the same way.
- A chat line with no System type id keeps its own color when the player changes the System color, because only the id applies it (source, `ChatFrameUtil.lua:312-315`).

## Saved data

- Saved variables are written only at logout, `/reload` or quitting the game. A crash loses the session's log.

## Repository and CI

- The Battle.net Agent sets every file under `/Applications/World of Warcraft` to mode 777 and follows `AddOns` symlinks into what they point at (2026-11-28).
  - Its log reads "Build marked non-playable for wowf: Permissions check failure (2113)", then "Start Update of wowf", in the second the modes change.
  - A linked checkout then shows each file changed to 100755 unless it sets `git config core.fileMode false`.
- CurseForge's Update writes through an `AddOns` symlink (Mac, 2026-12-16).
  - It deletes from the link's target every folder its package ships, sets most remaining files to mode 777, then puts a real folder in place of the link.
  - Folders and top-level files the package does not ship stay.
  - It updates only the addons listed in its `AddonGameInstance.json`.
- With `core.fileMode false` a new script is committed without its execute bit, and CI cannot run it (exit 126).

## Addon list and menu

Read from source, `forever` branch, 2026-11-30.

- The AddOns list draws `IconTexture`, else `IconAtlas`, whole at 20 px before the title (`AddonList.lua`). With neither, `INV_Misc_QuestionMark`.
- The addon menu lists each enabled addon whose TOC has `AddonCompartmentFunc`, its icon at 16 px (`AddonCompartment.lua`).
- The menu calls the named global after `forceinsecure()`. The function always runs tainted.

## Tooltips

- The game rebuilds an item tooltip on `TOOLTIP_DATA_UPDATE` and drops lines added after the first build (Mac, 71139, 2026-12-01).
- Add lines in `TooltipDataProcessor.AddTooltipPostCall`. It runs on every build.
- Added `GameTooltip` lines stay when the frame the tooltip is anchored to has `UpdateTooltip`. `GameTooltip_OnUpdate` then never runs `RefreshData` (Tackletron; source, `Blizzard_GameTooltip/Mainline/GameTooltip.lua`).

## Bags

- A bag item button triggers `ContainerFrameItemButton.EnterButton` and `ContainerFrameItemButton.ExitButton` on `EventRegistry` from its `OnEnter` and `OnLeave`, with the button (source, `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1718,1732`).
- Do not read `GameTooltip:SetBagItem` as a hover. The button's `UpdateTooltip` is its `OnUpdate`, which sets the tooltip again every `TOOLTIP_UPDATE_TIME` (0.2 s) while it owns the tooltip, and on each bag update (source, `ContainerFrame.lua:1655,1735-1750,1234,2006-2009`; `Blizzard_GameTooltip/Mainline/GameTooltip.lua:450-460`; `Blizzard_SharedXML/SharedConstants.lua:145`).
- `ContainerFrame.CloseBag` fires from every container frame's `OnHide`, the combined bags included. It fires on any hide, not only the player's close (source, `ContainerFrame.lua:785-786,2739-2740,2875-2876`; `ContainerFrame.xml:274`).
- `MerchantFrame` never unregisters `BAG_UPDATE`, so it redraws on each bag change after it closes. Closed on the Buyback tab, that redraw calls `SmartNavigation:SelectTopLeftButton()`, which moves the controller's cursor in the window now in use (source, `Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua:11,102-104,598-599`; `SmartNavigation.lua:968-976`). The core's `QuietVendor` stops both events while the window is closed.
- `ContainerFrame1` to `ContainerFrame7` and `ContainerFrameCombinedBags` are made at load from XML, each with its own copy of its mixin's functions (source, `ContainerFrame.xml:298-313`).
  - The derived container mixins, the backpack's and the combined bags' among them, copy `ContainerFrameMixin` with `CreateFromMixins` (source, `ContainerFrame.lua:846,2692,2730,2790,2822`).
  - Hook each frame's `UpdateItems`. A hook on `ContainerFrameMixin` reaches none of them.
- Put an overlay on bag items in the `HIGH` strata. The bag frames are `toplevel` in `MEDIUM`, so an opened bag is raised above every other `MEDIUM` frame, and an overlay there draws under the items at any frame level. Blizzard puts the combined bags' `CountContainer` in `HIGH` for this (source, `ContainerFrame.xml:227-229,313,326`). Seen on the Deck, build 71427: 17 marks shown at level 15 over buttons at level 10, none visible.
- Put an overlay on the gamepad's Loot Rolls window (`GamepadGroupLootRollFrame`) in the `HIGH` strata too. The window is in `MEDIUM` at level 1, and a `MEDIUM` frame at level 6 over it is hidden. `HIGH` is the lowest strata that shows. Seen on the Deck, build 71542, 2026-12-20 (Transmogocle 872cbe6).

## Instances

- Inside a party instance the target, the last cast's target and a corpse's tooltip name are hidden (Stockade, Deck, 2026-11-29; corpse 6 of 6, Deadmines, 71139, 2026-12-01).
- Inside, `C_Map.GetBestMapForUnit("player")` is nil (Stockade, Deck, 2026-11-29; Shadowfang Keep, Mac, 2026-11-28, 153 loot windows with no map).
- Inside, `GetSubZoneText()` is the dungeon's name. `GetInstanceInfo()` gives type, ID and name.
- Inside, every quest field of a unit's tooltip (`C_TooltipInfo.GetUnit`) is hidden, in and out of combat: the title's `id`, the player line's `guid`, `completed`, `numFulfilled` and `numRequired` (Buzzbuckle, Deck, instance 2998, 71346, 2026-12-13).
  - None of 77 titles, 296 player lines and 296 objectives was readable. Outside, all 1222 objectives were.
  - The line's `type` stays readable. So does `C_QuestLog.UnitIsRelatedToActiveQuest`.
- `FORBIDDEN_NAME_PLATE_UNIT_ADDED`, a nameplate addon code may not touch, came almost only inside a dungeon: 400 of 401 times, beside 2,150 ordinary plates in the same play (Buzzbuckle, Deck, 71346 to 71542, to 2026-12-20). Marks that follow `NAME_PLATE_UNIT_ADDED` miss those plates.
- `GetRealZoneText(id)` can differ from the zone text, "Deadmines" against "The Deadmines" (71139).
- A loot slot's source GUID stays readable inside, with the creature's ID. So does the looter GUID of the player's own loot line.
- `ENCOUNTER_END`'s unit list came back empty both times. Its encounter name was readable (Deadmines, solo, 71139, 2026-12-01).
- `ENCOUNTER_LOOT_RECEIVED` fires for every looter. Its fifth argument is the looter's name, as `BossBannerToast.lua` reads it.
- `ENCOUNTER_LOOT_RECEIVED` came with encounter 0 for an ordinary creature's rare item (Stockade, Deck, 2026-11-29).
- The dungeon journal does not load. `C_EncounterJournal` and `EJ_GetNumTiers` are nil (71091, 2026-11-25).

## Names, loot and places

- `GetLeft` on a nameplate's health bar raises an error from addon code: "Action[FrameMeasurement] failed because[Can't measure restricted regions]" (Buzzbuckle 27ffedb, Deck, 2026-12-12).
  - `GetHeight` on the same bar has raised none. The other position calls are not tested.
  - A mark anchored to the target frame's portrait measures fine.
- `GetUnitSpeed` gives the speed of a friendly stranger through their nameplate (Buffulator 8f57b07, Deck, client build 71346, 2026-12-14).
  - It read every one in every scan that saw a stranger, up to 15 in one scan.
  - Not seen, a dungeon and a fight. The documentation lets it be hidden (`SecretWhenUnitStatsRestricted`, `UnitDocumentation.lua`), so guard it.
- `UnitDistanceSquared` has measured no stranger, in 6890 scans (Buffulator, Deck, to 2026-12-13).
- A creature's name by ID is `C_TooltipInfo.GetHyperlink("unit:Creature-0-0-0-0-<id>-0000000000")`, first line's `leftText`. Guard it. The link is made up.
- That lookup is hidden inside a dungeon. Not seen, whether it names the creature outside one.
- No client call names a game object by ID. Only the target of the player's opening cast does.
- `UNIT_QUEST_LOG_CHANGED` without a unit filter also arrives for `targettarget`, 5 times in a day's play. Check its unit (Buzzbuckle, Deck, 71346, 2026-12-13).
  - It arrives for party members too, `party1` to `party3` 97 times over two days in a group (Buzzbuckle, Deck, 71542, 2026-12-20).
- `GetLootSourceInfo(slot)` gives the source GUID. Field 6 of a Creature or GameObject GUID is its ID. Fishing's source is the bobber.
- `GetLootSlotInfo`'s seventh value, the quest item flag, matches the item's binding (the fourteenth of `C_Item.GetItemInfo`, 4 for a quest item). It was true for 51 of 293 pairs of item and creature, each with binding 4, and false for the rest, none with it (Buzzbuckle, Deck, 71427 and 71542, to 2026-12-21).
- `LOOT_OPENED` alone misses auto loot. Read `LOOT_READY` too (Mac, 2026-11-27, 23 against 6).
- `START_LOOT_ROLL` and another player's `CHAT_MSG_LOOT` never name the source.
- `C_Map.GetBestMapForUnit("player")` can give a continent, 1 of 83 saved positions, map 1415.
- Subzones have IDs, from `C_MapExplorationInfo.GetExploredAreaIDsAtPosition`, named by `C_Map.GetAreaInfo` (71091, 2026-11-25).
- `C_MapExplorationInfo.GetExploredAreaIDsAtPosition` is often nil at a shore or dock. It knows explored areas only (Tackletron, 2026-11-25).
- Whispers do not reach a Battle.net friend's character on another realm.
- Blizzard's Live Update 2 (2026-11-19) says the calls that give a realm name or ID give an empty string or zero on Forever, `GetRealmName`, `GetRealmID` and the Battle.net game account fields among them ([Patch 1.60.1 API changes](https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes)).
  - `GetRealmID()` is 0. Three Battle.net friends in this game each gave a `realmID` that is not 0 (seen, Mac, Recipe Vacuum's `realm` line, 2026-12-11).
  - Blizzard's friends tooltip asks `C_BattleNet.IsGameAccountOnSameRealm(gameAccountID)` where it compared realm IDs (source, `Blizzard_FriendsFrame/Camelot/FriendsFrame.lua:2062-2063`). The share asks it too, and whispers no friend it does not say yes for.
  - Not seen in game, what that call gives for a friend, and whether an addon may call it.

## Professions and trainers

- `C_TradeSkillUI.GetFilteredRecipeIDs()` omits unlearned recipes even with Show Unlearned on. `GetAllRecipeIDs()` has them.
- `C_TradeSkillUI.GetRecipeSourceText` returns nothing.
- `relativeDifficulty` and `canSkillUp` are real for unlearned recipes (Alchemy 206, Deck, 2026-11-27).
- `C_Item.GetItemSpell` on a recipe item gives "Learning" (402265). The tooltip's `ItemSpellTriggerLearn` line holds the recipe's `spellID`.
- A specialization requirement line carries no ID. An unmet requirement is `ffff2020`, not `RED_FONT_COLOR` (71037).
- `SKILL_LINES_CHANGED` fires three times at each login.
- The trainer window rebuilds its list on each `TRAINER_UPDATE`, which `SetTrainerServiceTypeFilter` fires. A filter held across frames flickers (Deck, 2026-11-27).
- `IsTradeskillTrainer()` is false for some NPCs that teach recipes (Odd Child, Westfall).
- A service's spell ID is the `id` of `C_TooltipInfo.GetTrainerService(index)`.
- `GetProfessions()` gives nothing while an addon's files load. A session line written at `ADDON_LOADED` read no ranks for a level 30 character with professions (Deck, 2026-11-29, 8 of 8 session lines).
  - The kit writes them on `PLAYER_ENTERING_WORLD` instead (`LogCharacter`). Not seen whether the ranks can be read there.
- `GetProfessions` returns a different order on Forever (Tackletron; source, `Camelot/Blizzard_ProfessionsFrame.lua`). Read a skill with `C_SkillInfo.GetSkillLineInfoByID(skillLine)`.
- Its `modifier` is the live bonus the Skills frame prints as "(+N)". Fishing rose from 55 to 63 on eating Bristle Whisker Catfish (Tackletron, seen).

## Items, effects and messages

- `UI_INFO_MESSAGE` and `UI_ERROR_MESSAGE` types are indexes. `GetGameMessageInfo(type)` gives the string ID (source, `UIErrorsFrame.lua`, `VoiceUtils.lua`).
- Not seen, whether `GetGameMessageInfo(418)` gives `ERR_FISH_ESCAPED` (type 418, working log, 2026-11-25).
- `UI_ERROR_MESSAGE` type 57 is every failed cast, "Skill not high enough", "Can't do that while moving" and more (working log, 2026-11-25).
- `C_PaperDollInfo.GetTemporaryEnchantmentInfo(slot)` gives `remainingTimeMs`. Nothing gives the total length.
- `C_Item.GetFirstTriggeredSpellForItem(itemID, 1)` gives the use spell, not the buff. 4593 gives 1249508 (seen).
- No API maps an item or spell to its effects (source, `Blizzard_APIDocumentationGenerated`).
- No event or API reports a bobber's splash, or whether water is in range (same source).
- The player's current mana is a secret value to addon code, in and out of combat (Druidic Manalyzer, Deck and Mac, 71542, to 2026-12-20: every one of 215 readings while shifting).
  - `UnitPower` hides each power type not flagged as never secret, and the documentation names no combat condition (`SecretWhenUnitPowerRestricted`, `SecretPredicatesDocumentation.lua`).
  - `UnitPowerMax` hides the maximum only for a unit no player controls, unless the power type is flagged (`SecretWhenUnitPowerMaxRestricted`, source only).
  - Draw it without reading it: pass `UnitPowerPercent` with a `C_CurveUtil` curve to a call that takes secrets, such as `SetAlpha` (Druidic Manalyzer).
- Ask `C_Secrets.ShouldAurasBeSecret()` before a `C_UnitAuras` call marked `RequiresUnitAuraAccess`, which raises an error while auras are secret (`FailureMode` "Error", `SecretPredicatesDocumentation.lua:48`, build 71619).
  - `GetUnitAuras` is one, though it takes no index, slot or instance (`UnitAuraDocumentation.lua:495`).
  - `GetUnitAuras` raised it 4 times in one day of play (Buffulator, Deck, 71619, 2026-12-27).

## A Blizzard error at the mailbox

- `SoftCursor.lua:174: attempt to perform arithmetic on local 'inX' (a nil value)` names no addon (Deck, 71619, 2026-12-25 and 2026-12-27, once each).
  - On `QUEST_LOG_UPDATE` with a gamepad, `QuestMapFrame_DoFullUpdate` moves the cursor off a button that is hidden, to a quest's row or, with none, to the world map (read in source, `QuestMapFrame.lua:544-558`).
  - The rows are made only while the map is open (`QuestMapFrame.lua:916-921`). A map never opened since login has none, and no position either.
  - A mail that is emptied hides its row and leaves the cursor on it (`MailFrame.lua:425-456`).
  - The map's cursor is marked ready and the interface's cursor suspended before the line that fails (`MapCanvas_ScrollContainerMixin.lua:887-905`). A reload clears both.
  - 1.60.2 still has the same steps and the line that fails (build 71567, source only, `SoftCursor.lua:227`).
  - Not tried yet with every addon off.

## Item data

- Blizzard waits for item data with `GET_ITEM_INFO_RECEIVED` in its item buttons, the merchant window and the trade window (source, `Blizzard_ItemButton/Shared/ItemButtonTemplate.lua:36,170-176`; `Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua:113,238-245`; `Blizzard_UIPanels_Game/Mainline/TradeFrame.lua:14,46`).
- `Item:ContinueOnItemLoad` calls back on failure too, with `(itemID, success)`. Check `success` (source, `Blizzard_ObjectAPI/Mainline/Item.lua:330-333`; `Blizzard_ObjectAPI/Mainline/AsyncCallbackSystem.lua:31-38,76`).

## Profiler

- `C_AddOnProfiler` is the measure the game warns by. "Current CPU" is `RecentAverageTime` and "Peak CPU" is `PeakTime` (`Blizzard_AddOnList/AddonList.lua`).
- The game's warning is `C_AddOnProfiler.CheckForPerformanceMessage`, polled every 10 s out of combat (`Blizzard_AddOnPerformance/AddOnPerformance.lua`).
- It counts all of an addon's code in a frame, in buckets over 1, 5, 10, 50, 100, 500 and 1000 ms (`Enum.AddOnProfilerMetric`).
- It charges a path to the addon that started it (tested on the Deck).
  - An event, timer or hook that another addon's code sets off is charged to that other addon.
  - An `OnUpdate` is charged to the addon that made its frame while it loaded.
- It counts nothing on a path that Blizzard's code starts ([warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/API_C_AddOnProfiler.GetAddOnMetric)). `EventUtil.ContinueOnPlayerLogin` is taken to be one, not yet tested.
- An addon's number can miss its own work. Bindarang's read 0.0 while its own timing had 13 frames over 10 ms (Deck, 2026-12-12).
- An addon's number can hold another's work, so match the frame's time and size against every module's log first.
- `LastTime`, read in `OnUpdate`, is the frame `elapsed` measures, for the whole game and for addons (Deck, 71346, 2026-12-14).
  - `GetApplicationMetric` matched `elapsed` on every long frame.
  - Over two trainer visits (Recipe Vacuum 5591200, core `MINOR` 144), an addon's 2.1 ms and 0.6 ms steps ran in the frame after a 315 ms and a 163 ms frame. The next frame's `GetTopKAddOnsForMetric` gave that addon 2.6 and 1.1 ms, and the long frame's own reading did not name it.
- A frame made inside a shown hierarchy costs 6 to 19 ms, and under a hidden holder about 0.16 ms (35 frames in 7.6 ms, Recipe Vacuum, Deck, 71139, 2026-11-30).

## Audited source

- This is the Gethe/wow-ui-source `forever` commit the kit's lists, citations and notes were last checked against. `tools/client-audit.sh` starts from it, and each audit moves it ([client-audit](../.claude/skills/client-audit/SKILL.md)).
- Last audited: 1.60.1.71619, `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`.

# Clean paths: make Blizzard's UI act without taint

WoW Forever 1.60.1 (Interface 16001), Camelot overrides, Gamepad UI. Read this before any code that opens, clicks or changes something of Blizzard's.

- Every `file:line` is under `Interface/AddOns/` of [Gethe/wow-ui-source, `forever`](https://github.com/Gethe/wow-ui-source/tree/forever).
- DECK: measured on the Steam Deck.
- SRC: read in Blizzard's source for this client.
- WEB: warcraft.wiki.gg, fetched 2026-11-27.
- UNVERIFIED: inferred. Run its test in E before relying on it, then mark it DECK.
- The source tree has no `GlobalStrings`. Read a typed slash string in game from `_G["SLASH_"..KEY.."1"]`.

## Gamepad UI at a glance

What addon code can do under the Gamepad UI, each row with its source. Safe is measured clean on the Deck. Taints is measured on the Deck (DECK) or read in Blizzard's source (SRC). Unknown is untested, contradicted or a cause not yet separated. Only a proven cause becomes a ban in [rules.md](rules.md).

| Call or path | Status | Source |
|---|---|---|
| Secure button `type="click"` on a Blizzard button (`MinimapCluster.ZoneTextButton`) | safe | B1, DECK |
| SmartNavigation's A press on an addon's secure button | safe | B2, DECK |
| Secure button macro `/mappin` | safe | B3, B4, DECK |
| Blizzard queries that build shared state on first use: `IsAnyBagOpen`, `IsBagOpen`, `ContainerFrameUtil_Enumerate*` | taints | D20, DECK |
| `OpenWorldMap`, `ToggleWorldMap`, `ShowUIPanel`, `HideUIPanel` from addon code | taints | D1 DECK, D4 SRC |
| Collapsing a gamepad bag from addon code (`isCollapsed`, `ContainerFrame_GenerateFrame`) | taints | D21, DECK |
| `/run`, `/script`, `/dump` in a macro | taints | D3, DECK |
| Writing into Blizzard frames, menus, Settings lists, `ScrollBox` data, `HelpTip:Show` | taints | D5, D17, DECK |
| SmartNavigation methods called directly | taints | D6, DECK |
| A function as a proxy setting's default or name | taints | D19, DECK |
| `SetOverrideBindingClick`, `ClearOverrideBindings` from insecure Lua on a module's own binding frame | safe | D20, DECK |
| Other secure button types and macro slash commands | unknown | B1, B3, B5, E1, E2 |
| `C_SettingsUtil.OpenSettingsPanel`, `Settings.OpenToCategory` | unknown | D14, E6 |
| Loading a Blizzard load-on-demand addon | unknown | D8, E4 |

## A. Rule of thumb

1. Whoever starts the Lua execution decides taint. A Blizzard function called by addon code runs tainted, and so is all it writes or selects.
2. Hand Blizzard data, not code. That is a button attribute, a macro line naming a Blizzard slash command, a hyperlink, a binding name, a C API that fires an event.
3. Let the engine or Blizzard start the call. That is a press on a `SecureActionButtonTemplate`, a binding, a hyperlink clicked in a Blizzard chat frame, an event.
   - Addon code runs before (`PreClick`) or after (`PostClick`, `hooksecurefunc`), never inside.
4. Script text is code: `/run`, `/script`, `/dump` and any `macrotext` that runs them taint (DECK: `ForceTaint_Strong`). A Blizzard-handled slash command (`/mappin`) does not (DECK).
5. Reading is free (post-hooks, events, `C_*` getters). Taint starts at a write into Blizzard tables, frames, menus, panels, `UIPanelWindows` or SmartNavigation state, or a `ShowUIPanel`/`HideUIPanel` call.
6. In combat no protected frame can be shown, hidden, moved, enabled or given attributes. Hide and unanchor the addon's on `PLAYER_REGEN_DISABLED`. Place them again on `PLAYER_REGEN_ENABLED` ([rules.md](rules.md), "Gamepad UI").

## B. Clean patterns

- B1. Secure button, `type="click"`, `clickbutton=<Blizzard button>`: runs that button's own OnClick untainted.
  - `SECURE_ACTIONS.click` calls `delegate:Click(button)` unless the delegate has access constraints or the `ScriptedInput` forbidden aspect (SRC `Blizzard_FrameXML/SecureTemplates.lua:557-564`).
  - Micro buttons: `Blizzard_MicroMenu/Mainline/MainMenuBarMicroButtons.xml:51-344`. Camelot's `ProfessionMicroButton` toggles `ProfessionsFrame` (`Blizzard_MicroMenu/Camelot/MainMenuBarMicroButtonsOverrides.lua:33`).
  - `MinimapCluster.ZoneTextButton`: DECK clean. Other buttons: SRC only, UNVERIFIED on the Deck (E1).
- B2. SmartNavigation's gamepad A press clicks any focusable `Button`, an addon's own secure button included.
  - Call path: `SmartNavigationMixin:Click`, `PerformClick`, `SecureHelper.SecureCallOptionalFunction(button,"MouseDown"/"MouseUp")`. A field `OnSmartNavClick` replaces the click (SRC `Blizzard_GamepadSmartNavigation/SmartNavigation.lua:1639-1652`, `SecureHelper.lua:206-210`).
  - Addon `PreClick` runs tainted without tainting the secure OnClick. DECK clean (map opened, bags and game menu clean after; RecipeVacuum 85d4bb9).
- B3. Secure button, `type="macro"`, `macrotext="/<blizzard slash> args"`: runs any slash handler Blizzard registered (C).
  - Call path: `SECURE_ACTIONS.macro`, `C_Macro.RunMacroText`, `SetMacroExecuteLineCallback`, private `MacroEditBox:SendText`, `ParseText(1)` (SRC `SecureTemplates.lua:450-463`, `Blizzard_ChatFrameBase/Shared/MacroExecutionManager.lua:1-29`, `ChatFrameEditBox.lua:250-283`).
  - `/mappin`: DECK clean. `/run`: DECK taints. Other commands: UNVERIFIED (E2).
- B4. `/mappin <uiMapID> <x> <y>` (percent, 0-100, one decimal): sets the pin and opens the world map on the pin's zone, with a ping.
  - Fails silently if `C_Map.CanSetUserWaypointOnMap(mapID)` is false.
  - `C_Map.SetUserWaypoint`, then `OpenMapToUserWaypoint`, which calls `OpenWorldMap(waypoint.uiMapID)` (SRC `Blizzard_SharedMapDataProviders/WaypointLocationDataProvider.lua:185-229`, `Blizzard_WorldMap/Blizzard_WorldMap.lua:1454-1488`).
  - DECK clean (38 pad moves, bags, game menu after; RecipeVacuum 91a2101, 3cefaa4).
- B5. The other secure button types with plain attributes ("SECURE_ACTIONS"): SRC `SecureTemplates.lua:262-665`, not tested on the Deck.
- B6. `SetOverrideBinding(owner, true, key, "<BINDING NAME>")`, `SetOverrideBindingClick(owner, true, key, "<global button name>", button)`, `SetOverrideBindingMacro`: the client runs the binding body from the press.
  - Names: `TOGGLEPROFESSIONBOOK` (`ToggleProfessionsBook()`), `TOGGLEWORLDMAP`, `TOGGLEQUESTLOG`, `TOGGLESPELLBOOK`, `TOGGLETALENTS`, `TOGGLECOLLECTIONS*`, `TOGGLEFRIENDSTAB`, `TOGGLEGAMEMENU`, `CLICK <button>:<mouse button>` (SRC `Blizzard_FrameXML/Bindings_Camelot.xml:1169-1271`).
  - Out of combat only, for the addon that made the frame. Restricted-snippet form: `Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua:545-596`.
  - UNVERIFIED on the Deck (E3). Override bindings outrank the gamepad bar context (Tackletron, 2026-11-26).
- B7. A hyperlink the player clicks in a Blizzard chat frame runs Blizzard's handler ("Hyperlink handlers").
  - Call path: `ChatFrameMixin:OnHyperlinkClick`, `SetItemRef`, `LinkUtil.ProcessLink` (SRC `Blizzard_ChatFrameBase/Shared/ChatFrame.lua:19-25`, `Blizzard_UIPanels_Game/Mainline/ItemRef.lua:6-26`, `Blizzard_SharedXML/LinkUtil.lua:1-65,170-205`).
  - SRC only: UNVERIFIED on the Deck (E5), as is whether a gamepad can click a chat link.
- B8. A C API asks the client and Blizzard's frame answers the event: `C_TradeSkillUI.OpenRecipe(recipeID)`, `OpenTradeSkill(skillLineID)`.
  - They fire `OPEN_RECIPE_RESPONSE`, `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`. Blizzard's handler runs `ShowUIPanel` itself, as its objective tracker relies on (SRC `Blizzard_ObjectiveTracker/Blizzard_ProfessionsRecipeTracker.lua:40-52`, `Blizzard_Professions/Blizzard_ProfessionsFrame.lua:134-202`, `Blizzard_Game/Mainline/EventImplementation.lua:475-477`).
  - No `HasRestrictions` (`Blizzard_APIDocumentationGenerated/TradeSkillUIDocumentation.lua:1103,1113`). UNVERIFIED (E4). Needs `Blizzard_Professions` loaded (D8).
- B9. Settings open the same way, by `Settings.OpenToCategory`, `C_SettingsUtil.OpenSettingsPanel` (`HasRestrictions`), `SETTINGS_PANEL_OPEN`, `SettingsPanelMixin:OnEvent` (SRC `Blizzard_Settings_Shared/Blizzard_Settings.lua:144-146`, `Blizzard_SettingsPanel.lua:145-153`).
  - UNVERIFIED, untested alone (E6). The Deck blocked a version of this (D14).
- B10. Read state with post-hooks and events: `hooksecurefunc`, `HookScript`, `EventRegistry:RegisterCallback`, `EventUtil.*`, `RegisterEvent`.
  - Callbacks run through `securecallfunction`/`secureexecuterange`: a tainted callback does not taint the trigger (SRC `Blizzard_SharedXMLBase/CallbackRegistry.lua:1-3,184-`; WEB).
- B11. SmartNavigation's addon-facing helpers: `SecureHelper:SetSecureValue` and `:WrapFunction` set a tainted caller's values from secure code, out of combat (`IsSecureOrOutOfCombatRestriction`).
  - Functions: `SmartNavigation_MarkFrameIgnored/Focusable/SetButtonFrame/MarkFrameSubSection/MarkFrameBlockingSmartNavClick/SetCustomCursorAnchorPointForFrame/UseVerticalCursorForFrame`, `AddJumpNavigationOverride`, `AddBidirectionalJumpNavigationOverride`, `ClearJumpNavigationOverrides*`, `RegisterOutgoingDirNavCallback`.
  - Wrapped methods: `SetTargetButtonForFrame`, `SelectFirstButton`, `SelectTopLeftButton`, `ShowCursor`, `HideCursor`, `RefreshButtonGroups`, `HandlePanelOpen`, `SetScrollFrameForFrame`, `SetWrapping`, `SetUseGridNavigation`, `SetRightStickScrollingEnabled`.
  - SRC `Blizzard_GamepadSmartNavigation/SecureHelper.lua:1-224`, `Utility.lua:18-180,414-600`, `SmartNavigation.lua:274-1797`. `SelectButton` is not wrapped (`EnsureIsSecure`, line 652): use `SetTargetButtonForFrame`.
  - DECK, 2026-11-29, Recipe Vacuum `85ec518`, tester build, out of combat: `SelectTopLeftButton()` moved the cursor to the active window's first button.
  - Same pass: `SetTargetButtonForFrame(activeInfo.frame, button)` moved it to an addon button and to a Blizzard tab, then took `nil` to clear. No "Interface action failed", no error in the log ("Gamepad" above).
  - UNVERIFIED (E7): the refusal in combat, windows opened later in the session, the rest of the list.
  - A wrapped call validates the call, not the values: reading a tainted argument inside can still taint.
- B12. Tooltips: `GameTooltip:SetItemByID`, `SetSpellByID` and the like run through secure delegates, so tainted code may show standard tooltips (SRC `Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:489-503`).
- B13. `UISpecialFrames`: Esc closes the addon's frame. `CloseSpecialWindows` reads the name list through `securecall` (SRC `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1093-1168`).
- B14. `|Haddon:...|h` links in Blizzard chat text: the `LinkTypes.AddOn` handler triggers `EventRegistry:TriggerEvent("SetItemRef", link, text, button, frame)`. The addon's callback runs isolated (SRC `Shared/ItemRefHandlersShared.lua:279`). UNVERIFIED on the Deck.
- B15. Restricted environment (SecureHandlers): snippets change the addon's protected frames in combat with `Run`, `SetAttribute`, `Show/Hide`, `SetBinding*`. `CallMethod` forces insecure (SRC `Blizzard_RestrictedAddOnEnvironment/*`).
  - They cannot touch Blizzard panels: `GetFrameHandle` serves only protected frames and handles the addon passes.
- B16. CVars as data Blizzard's UI reads (`ActionButtonUseKeyDown`): `SetCVar` needs a valid, public, non-secure, non-read-only CVar and no secret arguments (SRC `Blizzard_APIDocumentationGenerated/CVarDocumentation.lua:131-136`).

### SECURE_ACTIONS (SecureTemplates.lua)

Each type with its line.

- `menu` (262): runs the `menu-function` attribute, which is addon code and insecure. Never for Blizzard menus.
- `togglemenu` (269) opens `UnitPopup_OpenMenu` for `unit`. UNVERIFIED under the Gamepad UI: addon-built menus took gamepad focus and tainted.
- Plain attributes: `actionbar` (322), `action`, `actionrelease` (341, 362), `pet`, `flyout`, `multispell` (370-395), `spell` (396), `toy` (407), `item` (418), `equipmentset` (441).
- More of the same: `cancelaura`, `leavevehicle`, `destroytotem`, `stop` (471-505), `target`, `focus`, `assist` (506-530), `maintank`, `mainassist` (545-556), `raidtarget` (582), `worldmarker` (605), `teleporthome`, `returnhome`, `visithouse` (623-648), `outfit` (650).
- `macro` (450) runs `macro` or `macrotext` (B3).
- `click` (557) clicks `clickbutton` (B1, D10).
- `attribute` (566): `frame:SetAttribute(name, value)` from `attribute-frame`, `attribute-name`, `attribute-value`. Writing to a Blizzard frame is UNVERIFIED and against kit rules.
- Custom `_<type>` or `rawget(self,type)` (730-757): a function runs after `forceinsecure()`. A string runs as a `SecureHandler_OnClick` restricted snippet.

Click rules (SRC `SecureTemplates.lua:759-826`):

- Set attributes only out of combat. `SecureActionButtonTemplate` makes the button and its parents protected (WEB). Hide protected buttons before combat. A press in combat is unmeasured (E9).
- The action fires on the down event when `useOnKeyDown`, else on up: `useOnKeyDown = not isSecureMousePress and (attribute useOnKeyDown, else CVar ActionButtonUseKeyDown, or pressAndHoldAction)` (line 792-811).
- Register `"AnyUp","AnyDown"` and set the `useOnKeyDown` attribute explicitly (D11). The Deck log showed `down=true`: the pad press arrived as a down event.
- `typerelease` and `pressAndHoldAction` are the release-side variants (line 691-757).
- After any action, `item` included, a spell waiting for an item target takes `target-bag` with `target-slot` (a bag slot), `target-slot` alone (an equipped slot) or `target-item` (SRC line 768-784).
- `PreClick` and `PostClick` get `down` (SRC `Blizzard_ActionBar/Shared/MultiCastActionBarFrame.xml:46`). On a button registered for both phases `SecureActionButton_OnClick` acts on one (`clickAction`, line 811). UNVERIFIED that both hooks run on each phase: read `down` before acting in them.

### Hyperlink handlers (all `LinkUtil.RegisterLinkHandler`, Blizzard code, run when a link is clicked in a Blizzard chat frame)

- `worldmap`: `C_Map.SetUserWaypoint` and `OpenMapToUserWaypoint`, the map on the pin's zone (`Mainline/ItemRefHandlers.lua:219`).
- `addon`: `EventRegistry "SetItemRef"` for addons (`Shared/ItemRefHandlersShared.lua:279`).
- `worldquest`: `OpenWorldMap()` (`Shared/ItemRefHandlersShared.lua:78`). `eventpoi`: `OpenMapToEventPoi(id)` (`Mainline/ItemRefHandlers.lua:291`).
- `talentpane`, `honortalent`, `specpane`, `talentbuild`: `PlayerSpellsUtil` (`Mainline/ItemRefHandlers.lua:72,89`).
- Each opens its own panel: `transmogappearance`, `transmogset`, `customset`, `transmogillusion`, `mountequipment`, `battleground`, `pvpbgs`, `lfd`, `calendarEvent`, `community`, `clubTicket`, `clubFinder`, `journal`, `perksactivity`, `initiativetask`, `housingdecor`, `housingblueprint`, `lootHistory`, `death`, `player`, `BNplayer`, `storecategory`, `aadcopenconfig`.
- No handler: `item`, `spell`, `quest`, `achievement`, `enchant`, `trade`, `unit`, `currency`. They show `ItemRefTooltip` and open no panel (`ItemRef.lua:6-26`).
- An addon cannot replace a Blizzard handler: `LinkUtil.RegisterLinkHandler` refuses a duplicate type (SRC `LinkUtil.lua:198-210`).

### API documentation flags (SRC `Blizzard_APIDocumentationGenerated`)

- `SecretArguments = "AllowedWhenUntainted"` (3686 functions), `"AllowedWhenTainted"`, `"NotAllowed"`: when arguments may be secret values. Semantics UNVERIFIED beyond the name.
- `HasRestrictions = true` (288 functions): a precondition predicate, FailureMode ReturnNothing (`ActionDocumentation.lua:10-13`).
  - On `OpenWorldMap`, `C_SettingsUtil.OpenSettingsPanel`, `C_Macro.RunMacroText`, `C_FriendList.SendWho/AddFriend`, `C_Calendar.AddEvent`, `C_CraftingOrders.PlaceNewOrder/ClaimOrder`, `CreateSecureDelegate`. The exact rule is UNVERIFIED: no definition on disk or the wiki.
  - DECK: it does not forbid the call. Tainted `OpenWorldMap` ran and tainted afterwards. `RunMacroText` ran from a secure button. Read it as "do not call from addon code".
- `RequiresValidAndPublicCVar`, `RequiresNonSecureCVar`, `RequiresNonReadOnlyCVar`: `SetCVar` preconditions (`CVarDocumentation.lua:131-136`).
- `ForbiddenAspect` (15 values): `ScriptedInput` forbids synthetic `Click`. `/click` and `type="click"` check it (`ForbiddenAspectConstantsDocumentation.lua:13-27`, `SlashCommands.lua:735`).
- `C_RestrictedActions`: `AddOnRestrictionType` Combat, Encounter, ChallengeMode, PvPMatch, Map, Chat, and `CheckAllowProtectedFunctions` (`RestrictedActionsDocumentation.lua`, `...ConstantsDocumentation.lua:26-31`).
- `CreateSecureDelegate` wraps a function so tainted callers run it untainted (`FrameScriptDocumentation.lua:113-129`). Addons cannot use it (D15).

## C. Slash commands useful from a secure macro

- A macro reaches every command: `ChatFrameEditBoxBaseMixin:ParseText(1)` checks `hash_SecureCmdList` (Blizzard-only, `SlashCommandsRegistry.lua:1-13`), then `hash_SlashCmdList`.
- Secure or plain decides who may register a command, not whether a macro can run it.
- Registration is filtered by `C_GameRules.GetActiveGameMode()` (`SlashCommands.lua:253-300`). Forever behaves as Standard, shown by `/mappin` working.
- A typed string marked `?` is UNVERIFIED: its key is in source, the string is not on disk or the wiki.

Commands that serve an addon, each with its key:

- `/mappin <mapID> <x%> <y%>` (MAPPIN, `WaypointLocationDataProvider.lua:213`): DECK clean.
- `/click <globalFrameName> [button] [down]` (CLICK, secure, `SlashCommands.lua:726-743`): B1 by macro. Refused if access-constrained or `ScriptedInput` forbidden.
- `/calendar` (CALENDAR, `Mainline/SlashCommandsOverrides.lua:191-207`): `Calendar_LoadUI`, `Calendar_Toggle`.
- `/achievements`? (ACHIEVEMENTUI, `SlashCommands.lua:1357-1371`): `ToggleAchievementFrame`. Needs a completed achievement or a guild.
- `/friends`? (FRIENDS, `SlashCommands.lua:1124-1141`): `ToggleFriendsPanel`.
- `/dungeons`? (DUNGEONS, wiki `/dungeonfinder`, `Mainline/SlashCommandsOverrides.lua:181`): `ToggleLFDParentFrame`.
- `/raidfinder` (RAIDFINDER, `SlashCommands.lua:1484-1488`).
- Secure, in `SlashCommands.lua`: `/use`, `/cast` (`:365-388`), `/equip`, `/equipslot` (`:420-445`), `/target` and its kin (`:479-600`), `/equipset` (`:812-820`), and `/usetoy` (`Mainline/SlashCommandsOverrides.lua:28-33`).
- Maybe: `/who` (`:1106-1117`), `/customset`? (`Mainline/SlashCommandsOverrides.lua:311-317`), `/tm` (`:1451-1478`), `/changeactionbar`, `/swapactionbar` (`:447-477`), `/console` (`:840`, CVars as data).
- Never: `/run`, `/script` (SCRIPT, `SlashCommands.lua:1224`: `RunScript` forces taint) and `/dump`.
- No slash command opens professions, the spellbook, the talents panel, collections, the quest log, Options categories, the encounter journal, the character panel, bags or an achievement by id. Use B1, B6, B8 or B9.
  - UNVERIFIED that no other exists: the grep covered `CheckAddSlashCommand`, `CheckAddSecureSlashCommand`, `SecureCmdList[`, `SlashCmdList[`, `RegisterNewSlashCommand` across `AddOns/`.

Macro-run caveats:

- A macro line is at most 255 characters. Secure button macro text cannot `/click` buttons that run other macros (WEB).
- `SecureCmdOptionParse` conditionals (`[combat]`, `[mod:shift]`) work in macro text (SRC).
- An addon can overwrite `SlashCmdList[KEY]`. The handler is then addon code and taints.
- Game-rule gates inside handlers (`Kiosk.IsEnabled()`, `DISALLOW_FRAME_TOGGLING`, `C_GameRules.IsGameRuleActive(...)`) can silently no-op.

## D. Traps (look fine, taint or break)

- D1. `OpenWorldMap(id)`, `ToggleWorldMap()`, `ShowUIPanel(WorldMapFrame)` from addon code run tainted. DECK.
  - `FocusDetails`/`SetGamepadFocus` then select SmartNavigation buttons from tainted state, and `SetPreferredGamepadInteractTarget`, `SpellStopCasting`, `ClearTarget` are forbidden until reload.
  - SRC `Blizzard_WorldMap/Blizzard_WorldMap.lua:616` (`SelectFirstButton`), `:634` (`ScrollContainer:SetGamepadFocus(true)`), `SmartNavigation.lua:652`.
- D2. `WorldMapFrame:SetMapID` after a clean open: the next pad press fails in `SetGamepadFocus`, through `MapCanvas_ScrollContainerMixin.lua:901` to `SuspendCursor`. DECK.
- D3. `macrotext="/run ..."`, `/script` or `/dump` from a secure button: the `RunScript` path is `ForceTaint_Strong`. DECK.
- D4. `ShowUIPanel`, `HideUIPanel`, `ToggleFrame`, `ToggleUIPanel` from addon code: passes tainted `frame`/`force` attributes to the forbidden `FramePositionDelegate`, and starts with `SetGamePadCursorControl(true)`.
  - Blocked in combat for insecure callers (`CheckProtectedFunctionsAllowed`). SRC `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:124-147,851-935`.
- D5. Writing into Blizzard frames, menus (`MenuUtil.CreateContextMenu`, `Menu.ModifyMenu`), Settings lists (`Settings.CreateDropdown`, `CreateElementInitializer`, `AddShownPredicate`), `ScrollBox` data providers, `UIPanelWindows`/`RegisterUIPanel`, `HelpTip:Show`.
  - Gamepad navigation reads those values and `EnsureIsSecure`/`issecurevalue` fails. Menus take gamepad focus and taint. DECK. SRC `SmartNavigation.lua:74-90`.
- D6. Calling `SmartNavigation:SelectButton`, `SuspendCursor`, `ActivateBinding`, `EnterFocusGroup`, `SetUseGridNavigation` directly: `EnsureIsSecure` shows "Interface action failed because of an AddOn" and drops the call.
  - Only the `WrapFunction` list (B11) is a supported door. SRC `SmartNavigation.lua:74-90,652`. DECK block messages.
- D7. Panels that select a SmartNavigation button on show taint when addon code began the open (D1) or addon-owned rows sit in their button groups.
  - `WorldMapMixin:FocusDetails/FocusMap` (`Blizzard_WorldMap.lua:611-640`), and `SettingsPanelMixin` (`Blizzard_SettingsPanel.lua:197,1041,1052,1171`, `Blizzard_CategoryList.lua:251`).
  - Professions book page (`Blizzard_ProfessionsFrame.lua:644`), recipe page (`:716`), search box (`:989`), `CharacterFrame.lua:401-496` (Camelot), and merchant, loot, quest, gossip frames.
- D8. Loading a load-on-demand Blizzard addon from addon code (`ProfessionsFrame_LoadUI()`, `C_AddOns.LoadAddOn("Blizzard_*")`, `Calendar_LoadUI()`) risks taint. UNVERIFIED whether the load alone taints.
  - Blizzard's own handlers load untainted (`HandleTradeSkillShow` calls `ShowProfessionsFrame`, SRC `Blizzard_Game/Mainline/EventImplementation.lua:475`).
- D9. Calling `SetItemRef(link, ...)` or `ChatFrame:OnHyperlinkClick` from an addon frame's OnHyperlinkClick: the handler runs under addon taint, like D1 (SRC `ChatFrame.lua:19-25`, `ItemRef.lua:6`).
- D10. `type="click"` on a delegate with `ScriptedInput` forbidden or access constraints: silently refused (SRC `SecureTemplates.lua:561`).
- D11. A secure button registered `AnyUp` only while `ActionButtonUseKeyDown` is 1, or the reverse, does nothing: the click fires on the event `useOnKeyDown` selects (SRC `SecureTemplates.lua:792-826`).
- D12. A custom `_type` function, `menu-function`, `OnSmartNavClick` and `PreClick` are addon code and run insecure (`forceinsecure()`, `SecureTemplates.lua:744`). Fine for the addon's frame, never for Blizzard state.
- D13. Changing attributes of, showing, hiding, moving or enabling a protected button in combat is refused. SmartNavigation overrides likewise (`IsSecureOrOutOfCombatRestriction`). WEB. SRC `SecureHelper.lua:25-27`.
- D14. `C_SettingsUtil.OpenSettingsPanel` or `Settings.OpenToCategory` from addon code: `FocusContainer`/`SelectButton` were blocked after it. Whether the event path alone is clean is unmeasured.
  - SRC `Blizzard_Settings.lua:144`, `Blizzard_SettingsPanel.lua:145`.
- D15. `CreateSecureDelegate`, `secretunwrap`, `loadstring_untainted`, `CreateSecureMixinCopy` are `nil` after Blizzard loads (SRC `Blizzard_EnvironmentCleanup/Mainline/EnvironmentCleanup.lua:272-277`).
- D16. Never cache the interface style at load (`InputUtil.IsGamepadUIEnabled`): it switches on `INPUT_DEVICE_INTERFACE_TRANSITION` without a reload.
- D17. Addon-inserted rows in a Blizzard `ScrollBox` or Settings list: `HandleScroll` reads each row's element data, and tainted rows break the whole list. DECK.
- D18. Camelot has no `ProfessionsBookFrame`: the Professions micro button toggles `ProfessionsFrame` (SRC `Camelot/MainMenuBarMicroButtonsOverrides.lua:33`).
- D19. A function as a proxy setting's default or name, from addon code: `ProxySettingMixin:Init` calls it unprotected, so `SettingsPanel:RegisterSetting` writes a tainted entry in `SettingsPanel.settings`. Every action button's click walks that table (`Settings.GetValue("lockActionBars")`) and is blocked when the walk passes the entry first. DECK, 71309, 2026-12-07 (`UseAction()` blocked from a gamepad press, 1 of 3 sessions).
  - SRC `Blizzard_Settings_Shared/Blizzard_Setting.lua:3,32,46,340`, `Blizzard_SettingsInbound.lua:213-216`, `Blizzard_SettingsPanel.lua:760,778-786`, `Blizzard_ActionBar/Shared/ActionButton.lua:1409`. Getter and setter are called under `securecallfunction` and are safe ([decision 0107](decisions/0107-sharing-waits-while-chat-is-unavailable.md)).

- D20. A Blizzard query that builds shared state the first time it is asked runs that build under the caller's taint. DECK.
  - SRC: `IsAnyBagOpen` reaches `IsBagOpen` through `CheckIsBagOpen_Internal`, and `IsBagOpen` reaches `ContainerFrameUtil_EnumerateContainerFrames` through `ContainerFrameUtil_GetShownFrameForID`. That function fills the private `containerFrames` and `bagFrames` tables when they are empty. `InitializeGamepad` empties them, as does a switch between combined and separate bags (`Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:368-376,2219-2238,2346-2372,2416-2422,2491,2498,3082-3088`).
  - DECK, 71542, 2026-12-19: a login call that reached `IsAnyBagOpen` with the bags closed blocked the first game-menu click (`ADDON_ACTION_FORBIDDEN: SetPreferredGamepadInteractTarget()`, `InputBindingManager.activeBindings.*` tainted). Reading the bag frames' `IsShown` in its place cleared it, with the module's `SetOverrideBindingClick` and `ClearOverrideBindings` calls from insecure Lua kept: two sessions, no refusal, clean taint scans (Omniadjustor 71364ea, 799937f). The bag query was the cause, not the binding calls.
  - Read the bag frames' `IsShown` instead of asking these queries.

- D21. Collapsing a bag under the Gamepad UI from addon code taints the gamepad bindings. Blizzard's own collapse sets the bag button's `isCollapsed` and calls `ContainerFrame_GenerateFrame(containerFrame, 0, 0)` from the pad's context action (SRC `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:3345-3354,3493`). The same two steps from addon code, on `GamepadBagBar:GetBagButton(bag)` and `ContainerFrameCombinedBags`, run the rebuild tainted.
  - DECK, 71542, 2026-12-19: `InputBindingManager.activeBindings` (PAD1, PAD3, PAD4, PADBACK) turned tainted, and `ADDON_ACTION_FORBIDDEN: SetPreferredGamepadInteractTarget()` was blocked (`Blizzard_GamepadActionBars/MainActionBarFrame.lua:373`, `tools/deck-smoke.sh` exit 1, Omniadjustor f643481). The builds just before and after it, without those steps, ran clean (3b8deab, dfa2ffe).
  - Leave a bag's collapse to the player's pad.

## E. Smallest Deck tests for the unverified patterns

- Working build only. One action per press, one test per session, a reload between.
- After each, open bags and the game menu and make 5 pad moves through the opened panel.
- Pass needs no `blocked`, `tainted field` or `ADDON_ACTION_FORBIDDEN` line in the log.

- E1. `type="click"`, `clickbutton=ProfessionMicroButton`, pressed by the pad. Again with `TalentMicroButton` or `QuestLogMicroButton`. Pass: `ProfessionsFrame` opens and pad moves inside it work.
- E2. `type="macro"` with `macrotext="/calendar"`, then `/achievements`, then `/click ProfessionMicroButton`. Pass: the panel opens. Confirms any Blizzard slash handler is clean, not only `/mappin`.
- E3. `SetOverrideBinding(ownerFrame, true, "PAD5"?, "TOGGLEPROFESSIONBOOK")` out of combat. Also `SetOverrideBindingClick(owner, true, key, "ProfessionMicroButton")`. Pass: it opens. The override outranks the gamepad bar context.
- E4. `C_TradeSkillUI.OpenRecipe(<known recipeID>)` from a secure button's PreClick, Professions closed. Pass: it opens on the recipe and the pad cursor works.
  - Run twice: with and without `ProfessionsFrame_LoadUI()` first (D8).
- E5. Print a `|Hworldmap:<...>|h` link (`C_Map.GetUserWaypointHyperlink()` after `C_Map.SetUserWaypoint`) to `DEFAULT_CHAT_FRAME`. Click it with the Deck cursor. Pass: the map opens on the pin's zone.
  - Check a pad can click a chat link at all. If not, B7 is mouse-only.
- E6. `C_SettingsUtil.OpenSettingsPanel(<the module's categoryID>)` from PreClick of a secure button with a harmless action (`type="click"` on a hidden dummy). Pass: Settings opens on the module's category with pad focus.
  - Compare with `Settings.OpenToCategory`, and with a secure click on `MainMenuMicroButton` then Options.
- E7. `SmartNavigation:SetTargetButtonForFrame(panel, button)` out of combat after the module's panel shows. Pass: the cursor lands on its button. Then in combat: it refuses without taint.
- E8. `type="click"` with `RegisterForClicks("AnyUp","AnyDown")`, `useOnKeyDown` false and true, `ActionButtonUseKeyDown` 0 and 1. Pass: exactly one action per pad press in all four (resolves D11).
- E9. A protected secure button pressed in combat, `type="macro"`, `/mappin ...`. Pass: the map opens in combat. Decision 0068 lists this as unmeasured.
- E10. `type="togglemenu"` with `unit="target"`. Pass: the unit popup opens and the pad navigates it. Run only if an addon wants a unit menu.

## Clean-path sources

- WEB: [Secure Execution and Tainting](https://warcraft.wiki.gg/wiki/Secure_Execution_and_Tainting): taint rules, post-hooks. It does not cover `securecall`, macro taint, `forceinsecure` or secrets.
- WEB: [SecureActionButtonTemplate](https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate): action types, the 255-character macro limit, `useOnKeyDown`.
- WEB: [Macro commands](https://warcraft.wiki.gg/wiki/Macro_commands): typed strings. It has no taint or secure-command information.
- WEB: [Category RestrictedActions](https://warcraft.wiki.gg/wiki/Category:API_systems/RestrictedActions): function and event list only.
- The wiki's `Template:Restrictedapi` and `Module:API info/restricted` define no `HasRestrictions`.
- WoWUIBugs and Blizzard's forums were not consulted, bar Stanzilla/WoWUIBugs#896 ("Gamepad").

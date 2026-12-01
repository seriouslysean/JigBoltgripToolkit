# Client notes

What WoW Forever's client does, as measured or read in Blizzard's own code. Every module's game facts go here; what a module decided goes in its `docs/design.md`.

- Blizzard's UI source: [Gethe/wow-ui-source, `forever` branch](https://github.com/Gethe/wow-ui-source/tree/forever).
- The rules that follow from these: [standards.md](standards.md), "Gamepad UI".
- Seen: in game on 71037 or a later 1.60.1 build, not measured again on 71139; device not recorded unless named.
- Source: Blizzard's UI source at d9c22e3, build 71139.
- Not seen: open.
- A section marked Tackletron was read from Tackletron's notes at c897b75.

## Gamepad

- Navigation refuses to move when it reads a value addon code wrote: `SmartNavigation:Navigate` calls `SelectButton`, whose `EnsureIsSecure` fails and prints "Interface action failed because of an AddOn" (`SmartNavigation.lua`).
- Scrolling a Blizzard `ScrollBox` reads each row's element data (`HandleScroll`): rows an addon inserts break the whole list (Recipe Vacuum, Steam Deck, 2026-11-26).
- That message fires no event and leaves the taint log empty, once per session. A working build logs it where Blizzard prints it (`ChatFrameUtil.AddSystemMessage`), with the stack.
- Opening a Blizzard menu or panel from addon code taints the gamepad frame manager's state (Recipe Vacuum, Deck, 2026-11-26; Stanzilla/WoWUIBugs#896).
  - A later secure reader is blocked: `ADDON_ACTION_FORBIDDEN: SetPreferredGamepadInteractTarget()` (`MainActionBarFrame.lua`, `UpdateInteractIcons`).
- Taint spreads: after Recipe Vacuum's list insertion, opening the character window from the gamepad radial raised "attempt to compare a secret number value (execution tainted by 'RecipeVacuum')" in `TextStatusBar.lua`.
- Smart navigation focuses any `Button` or `EditBox`, and anything with an `OnMouseUp` or `OnMouseDown` script, among a window's child frames (`Utility.lua`, `SmartNavigation_CanFocusFrame`). A plain `ScrollFrame` it scrolls with `SetVerticalScroll` only.
- `SmartNavigation_AddJumpNavigationOverride(button, SMART_NAV_INPUT_DIRECTION.RIGHT, target)` and the matching Clear functions jump the d-pad between our buttons (`Utility.lua`).
  - An override set in combat is refused, and a stale one shows the blocked-action message there. Set and clear out of combat, and after `PLAYER_REGEN_ENABLED` (Recipe Vacuum, 2026-11-26).
- A template from a load-on-demand Blizzard addon (`CollectionsProgressBarTemplate`, `Blizzard_Collections`) does not exist until that addon loads; `CreateFrame` errors on it (Recipe Vacuum, Deck, 2026-11-26).
  - Loading Blizzard's addon from ours risks taint: build the frame from the template's own textures.
- `ProfessionsOutputButtonTemplate`'s ring is 68 px on a 47 px button: it needs about 10 px clear on each side; Blizzard's schematic gives it 28.
- The professions window's gamepad Create press clicks `CraftingPage.CreateButton` whenever it is enabled, even hidden (`Blizzard_ProfessionsFrame.lua`, `CanCreate`).
- Under the Gamepad UI Forever shows one UI window at a time.
- `InputUtil.lua` switches interface style (Mkb or Gamepad) on `INPUT_DEVICE_INTERFACE_TRANSITION` with no reload; the kit asks `IsGamepadUI()` at each use.
  - Not yet seen on the Deck: whether `InputUtil.IsGamepadUIEnabled()` itself changes on a live switch.
- Taint blame follows the file a function came from. LibStub keeps the first-loaded copy of the highest `MINOR`: the game names the alphabetically first addon carrying the core for any taint the core causes.
  - Seen on the Deck, 2026-11-27: `taint.log` showed Tackletron's options built from `AutoOmniadjustor/Libs/JigBoltgripToolkit`.
  - The work file runs from each module's folder and is named for its module. Not yet seen on the Deck: the split's taint attribution.
  - The working build files each error and block under the module its stack names, not the game's blame (decision 0065).
- A block with no "Execution tainted ... while reading global" line before it means the tainted value is a field on a Blizzard table, which `taintLog` never names.
  - The working build lists, on each blocked action, every field an addon wrote in the gamepad tables: `tainted field path=… addon=…`, depth 4, first 40.
  - Tables: `GamepadSharedUtility`, `GamepadMainActionBarFrame`, `SmartNavigation`, `GamepadMode`, `CVarCallbackRegistry`. Added 2026-11-27 for the `SetPreferredGamepadInteractTarget` blocks (Tackletron 11:50, AutoOmniadjustor 07:02).
- A gamepad bar trigger held with a face button arrives as that button's binding: RT + X as `PAD3`, LT + X as `SHIFT-PAD3` (Tackletron, 2026-11-26).
  - `GamepadMode.OnCrossBarModifierChanged`, run by the `GAMEPADLEFTMOD`/`GAMEPADRIGHTMOD` bindings, is the hookable moment a trigger changes.
- A normal key binding on a pad button loses to the gamepad bars' binding context (`GamepadModeInGameCore`); only an override binding outranks it (Tackletron, 2026-11-26).
  - Set an override click on our own secure frame, out of combat.
- `GAME_PAD_ACTIVE_CHANGED (isActive)` fires on switching between gamepad and keyboard and mouse; working-build logs record it as `input device=…`.
- The Steam Deck's key picker has no Print Screen: bind a numpad key (Num Pad \* ignores Num Lock) to a back button with Double Press, and WoW's Screen Shot to that key.
  - Each screenshot is logged (`SCREENSHOT_SUCCEEDED`) with the file's time stamp.
- An addon-made `ScrollBox` is refused at selection: `EnsureIsSecure` under `SelectButton` prints "Interface action failed because of an AddOn"; its rows are found (Deck, 71139, 2026-11-30).
- A plain `ScrollFrame` scrolled by engine calls navigates clean: over a hundred moves (Deck, 71139, 2026-11-30).
- The nearest-button search measures a button from its rect's centre unless it has a custom cursor anchor (`SmartNavigation_SetCustomCursorAnchorPointForFrame`): small controls beat a 270 px row (Deck, 71139, 2026-11-30).
- `HandleScroll` centres the button the search lands on, so each re-entry can move a list half a view (Deck, 71139, 2026-11-30).
- The wrapped `SelectTopLeftButton()` and `SetTargetButtonForFrame(activeInfo.frame, button)` move the cursor from addon code out of combat, clean (Deck, 2026-11-29, build not recorded).
- `SetScrollFrameForFrame` on a Blizzard window's record points the right stick at an addon's scroll frame, clean (Deck, 71139, 2026-11-30).
- The cursor stays drawn where a button was when that button hides (Deck, 2026-11-29).
- `MenuUtil.CreateContextMenu` and `Menu.ModifyMenu` entries from addon code taint; opening the world map from addon code taints, `/mappin` from a secure button does not (decision 0068, Deck, 2026-11-27).
- The map takes the left panel slot and pushes the profession window to the center (Deck).

## Gamepad buttons and bars

Tackletron; all read from source.

- Interact (slot 5) acts on release for a tap and at 0.5 s for a hold (`MainActionBarFrame.lua`, `SetupNonBindableInteractFunction`; `InputButtonUtility.lua`).
- Inspect (slot 6) acts on release and opens the target's menu; with no target it does nothing (`SetupNonBindableInspect`).
- While a targeting modifier is held, Inspect's icon becomes the next raid marker.
- Both shoulders page the action bars; a shoulder picks a party member (`GamepadPersistentInputLegend.lua`).
- The radial's choice acts on the direction's release and ignores a release it never saw pressed (`GamepadRadial.lua`, `OnButton`).
- `GamepadMode.IsTargetingModifierDown()` is false while both shoulders are held, when `IsHUDBindingModifierDown()` is true (`HoldBindings.lua`, `SetTargetModifier`).
- Asking changes nothing; the same file's registration calls announce the changes.
- The pad bars' buttons force `useOnKeyDown` true (`ActionBarButton.lua`, `GamepadActionBarStandardButtonMixin:OnLoad`).
- The pad bars draw D-pad buttons square (40) and face buttons round (38), art set from code (`ActionBarStyles.lua`; `ActionBarButton.lua`).
- The action button template's art depends on files the client picks (`Blizzard_ActionBar.toc`, `ActionButtonOverrides.lua`).
- Blizzard's class action button shows its pad prompt whenever it shows (`ClassActionFlyout.lua`, `OnShow`).
- The bars show their prompts only with Edit Mode's button prompts on, off in the preset (`MainActionBarFrame.lua`, `SetShowButtonPrompts`).

## Interact and soft targets

Tackletron.

- The Interact Key is unbound by default, and Enable Interact Key is off by default (seen).
- Keyboard and mouse soft interact is `SoftTargetInteract` with `Enum.SoftTargetEnableFlags.Kbm` (source).
- Nearby players count as soft interact targets (seen).
- With nothing soft-targeted, `INTERACTTARGET` acts on the current target (source).
- On a controller Blizzard sets a temporary `SoftTargetInteract` of 1 on every target and combat change (source, `Blizzard_GamepadTargeting/TargetLogic.lua`, `UpdateSoftTargetInteract`).
- It sets 0 only in combat with an attackable target (same source); this covers the Deck's Enable Interact Key being off (2026-11-27).
- Keyboard and mouse reach: `SoftTargetInteractRange` 10, `SoftTargetInteractArc` 0, directly ahead (Ketho/BlizzardInterfaceResources, `forever`).
- On a controller Blizzard sets temporary 20 and 1 (source, `Blizzard_Gamepad/Core.lua`, `SetupCVarsForInputMode`).

## Secure buttons and combat

Tackletron.

- Order the templates `ActionButtonTemplate, SecureActionButtonTemplate`, as `ActionButton.lua` does (seen).
- The other order lets `Flyout_OnClick` (`Blizzard_Flyout/Flyout.xml`) replace the secure click, and the button does nothing (seen).
- A button registered for `AnyUp` only needs `useOnKeyDown` false, or `SecureActionButton_OnClick` waits for a down click (seen).
- Cast on Key Down is on by default (seen).
- A secure button with `useOnKeyDown` false acts on the release, a pad press included (source, `SecureTemplates.lua`, `SecureActionButton_OnClick`).
- A mouse click on an action button acts on release; only keys follow Cast on Key Down (source, `SecureTemplates.lua`, `isSecureMousePress`). An addon cannot pass `isSecureAction`.
- A protected frame cannot anchor to a texture ("Cannot anchor protected frames to regions"); anchor it to the frame (seen).
- Key bindings arrive as `LeftButton`, so a right-click is never a key press (source).
- `/equipslot` and `/use` in a secure macro equip on a key press (seen).
- `PLAYER_REGEN_DISABLED` fires before lockdown: `InCombatLockdown()` is still false inside it (source).
- In that handler `C_Item.EquipItemByName("item:<id>", slot)` from addon code equipped weapons; later in combat it does not (seen, 2026-11-25).
- A secure button whose macro was set before combat swaps weapons in combat (seen).
- `SetOverrideBinding` with no action clears one key (source, `Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua`, `HANDLE:ClearBinding`).
- An override click binding on a pad button delivers the release as well as the press: 25 taps gave 25 casts (Deck, 2026-12-01, Tackletron 7eeeb7d).
- A button whose key is rebound while it is down stays drawn pressed (Deck capture 141759, 2026-12-01).
- Blizzard resets such a button with `SetButtonState("NORMAL")` itself (source, `Blizzard_GamepadActionBars/ActionBar.lua`, `CollapseActionButtons`).
- Not seen: where a release goes when its binding changes while the button is down.
- `PlayerCastingBarFrame` is a bottom managed frame with anchor points only while shown (source, `ManagedFrameSystem.lua`).
- What is anchored to the cast bar is not drawn while it is hidden, and jumps when it hides (seen).

## Taint

Tackletron.

- `HelpTip:Show` writes the tip's `info` on a pooled Blizzard frame (source, `Blizzard_SharedXML/HelpTip.lua`, `Show`, `HelpTipTemplateMixin:Init`).
- The override bar's buttons walk every active tip on each slot change, and the next sets a protected attribute (source, `OverrideActionBar.lua`, `ActionButton.lua`).
- That is the likely cause of "ADDON_ACTION_BLOCKED Tackletron, OverrideActionBarButton3:SetAttribute()" (2026-11-25); read in source, a Mac `taint.log` would confirm it.
- `hooksecurefunc` on `GamepadSharedUtility.InputBindingManager`'s `AddBindingSet`, `RemoveSet` and `ClearBindings` was followed by blocks on `SetPreferredGamepadInteractTarget` (Deck `taint.log`, 2026-11-27).
- The blocks came through `RemoveSet` when B closed the bags and `AddBindingSet` when a radial opened (same log).
- Unconfirmed: that the hooks caused them, until the same steps run clean.
- `UpdateInteractIcons` fires `Gamepad.PreferredGamepadInteractTargetChanged` after that protected call (source, `MainActionBarFrame.lua`).

## Temporary CVars

Tackletron.

- `C_CVar.SetTempCVar` values are never saved; `C_CVar.RemoveTempCVar` brings back the saved value (source, `Blizzard_Gamepad/Core.lua`).
- A reload keeps temporary values; `PLAYER_LOGOUT` fires on a reload too.
- `SetTempCVar` raises `CVAR_UPDATE`: three sets logged `count=6` nearly every time, two frames listening (Deck and Mac, 71139, 2026-11-27 and 28).
- `RemoveTempCVar` raised none in 18 of 18 clean removals, 15 Deck and 3 Mac (same logs).
- Two removals in combat logged one event each, consistent with Blizzard's own `SoftTargetInteract` write; two others overlapped a set within 2 s (same logs).
- The temporary value is one, shared by every addon: another addon's set raises `CVAR_UPDATE`; its removal raises nothing.
- Changing sound volumes in combat lockdown blocks nothing (Mac, 2026-11-27, 14:58:51: the music came back, `taint.log` held no block).

## Settings pages

- Blizzard orders its Settings pages with `CUSTOM_GAMEPLAY_SETTINGS_ORDER` (`GameplaySettingsGroup.lua`) and titles them `COMBAT_LABEL`, `SETTINGS_KEYBINDINGS_LABEL`, `AUDIO_LABEL`.
- `CreateSettingsButtonInitializer`'s click handler receives the clicked button (`Blizzard_SettingControls.lua`), not text.
- An addon's Settings dropdown runs the addon's option function when opened, so it taints under the Gamepad UI; Blizzard's slider opens no menu.
- Known gap, not fixed: a row of an addon's options page drawn in combat prints "Interface action failed because of an AddOn" (Mac, 2026-11-28, Options open in combat; the stack holds Blizzard files only).
  - Read from source, not measured: each row's `Init` marks its tooltip for gamepad navigation (`Blizzard_SettingControls.lua:376`, `SmartNavigation_SetButtonFrame`); the row's data is addon-made, so `SecureHelper.lua:26-28` refuses the write in combat.
  - Blizzard's own rows write directly (`SecureHelper.lua:145-150`). The frame lacks only its tooltip mark until drawn again out of combat.
  - Reach: opening or scrolling any addon's options page mid-fight. A fix would mean no settings rows at all.

## Text and language

- `string.lower` folds only A to Z; `CaseAccentInsensitiveParse(text)` is the client's fold for every language, and `strcmputf8i` compares the same way.

## Saved data

- Saved variables are written only at logout, `/reload` or quitting the game; a crash loses the session's log.

## Repository and CI

- The Battle.net Agent sets every file under `/Applications/World of Warcraft` to mode 777 and follows the `AddOns` symlinks into the module clones (2026-11-28).
  - Its log reads "Build marked non-playable for wowf: Permissions check failure (2113)", then "Start Update of wowf", in the second the modes change.
  - Set `git config core.fileMode false` in every clone symlinked into `AddOns`, or git shows each file changed to 100755.
- With `core.fileMode false` a new script is committed without its execute bit, and CI cannot run it (exit 126): `git update-index --chmod=+x <file>`.
- Run a module's CI with act before its first push, not only the kit's.

## Addon list and menu

Read from source, `forever` branch, 2026-11-30.

- The AddOns list draws `IconTexture`, else `IconAtlas`, whole at 20 px before the title (`AddonList.lua`); with neither, `INV_Misc_QuestionMark`.
- The addon menu lists each enabled addon whose TOC has `AddonCompartmentFunc`, its icon at 16 px (`AddonCompartment.lua`).
- The menu calls the named global after `forceinsecure()`: the function always runs tainted.

## Tooltips

- The game rebuilds an item tooltip on `TOOLTIP_DATA_UPDATE` and drops lines added after the first build (Mac, 71139, 2026-12-01).
- Add lines in `TooltipDataProcessor.AddTooltipPostCall`: it runs on every build.
- Added `GameTooltip` lines stay when the owner has `UpdateTooltip`: `GameTooltip_OnUpdate` then never runs `RefreshData` (Tackletron; source, `Blizzard_GameTooltip/Mainline/GameTooltip.lua`).

## Instances

- Inside a party instance the target, the last cast's target and a corpse's tooltip name are hidden (Stockade, Deck, 2026-11-29; corpse 6 of 6, Deadmines, 71139, 2026-12-01).
- Inside, `C_Map.GetBestMapForUnit("player")` is nil (Stockade, Deck, 2026-11-29; Shadowfang Keep, Mac, 2026-11-28).
- Inside, `GetSubZoneText()` is the dungeon's name; `GetInstanceInfo()` gives type, ID and name.
- `GetRealZoneText(id)` can differ from the zone text: "Deadmines" against "The Deadmines" (71139).
- A loot slot's source GUID stays readable inside, with the creature's ID; so does the looter GUID of the player's own loot line.
- `ENCOUNTER_END`'s unit list came back empty both times; its encounter name was readable (Deadmines, solo, 71139, 2026-12-01).
- `ENCOUNTER_LOOT_RECEIVED` fires for every looter: its fifth argument is the looter's name, as `BossBannerToast.lua` reads it.
- `ENCOUNTER_LOOT_RECEIVED` came with encounter 0 for an ordinary creature's rare item (Stockade, Deck, 2026-11-29).
- The dungeon journal does not load: `C_EncounterJournal` and `EJ_GetNumTiers` are nil (71091, 2026-11-25).

## Names, loot and places

- A creature's name by ID: `C_TooltipInfo.GetHyperlink("unit:Creature-0-0-0-0-<id>-0000000000")`, first line's `leftText`; guard it, the link is made up.
- That lookup is hidden inside a dungeon; outside, not measured.
- No client call names a game object by ID; only the target of the player's opening cast does.
- `GetLootSourceInfo(slot)` gives the source GUID; field 6 of a Creature or GameObject GUID is its ID; fishing's source is the bobber.
- `LOOT_OPENED` alone misses auto loot; read `LOOT_READY` too (Mac, 2026-11-27: 23 against 6).
- `START_LOOT_ROLL` and another player's `CHAT_MSG_LOOT` never name the source.
- `C_Map.GetBestMapForUnit("player")` can give a continent: 1 of 83 saved positions, map 1415.
- Subzones have IDs: `C_MapExplorationInfo.GetExploredAreaIDsAtPosition`, named by `C_Map.GetAreaInfo` (71091, 2026-11-25).
- `C_MapExplorationInfo.GetExploredAreaIDsAtPosition` is often nil at a shore or dock: it knows explored areas only (Tackletron, 2026-11-25).
- Whispers do not reach a Battle.net friend's character on another realm.

## Professions and trainers

- `C_TradeSkillUI.GetFilteredRecipeIDs()` omits unlearned recipes even with Show Unlearned on; `GetAllRecipeIDs()` has them.
- `C_TradeSkillUI.GetRecipeSourceText` returns nothing.
- `relativeDifficulty` and `canSkillUp` are real for unlearned recipes (Alchemy 206, Deck, 2026-11-27).
- `C_Item.GetItemSpell` on a recipe item gives "Learning" (402265); the tooltip's `ItemSpellTriggerLearn` line holds the recipe's `spellID`.
- A specialization requirement line carries no ID; an unmet requirement is `ffff2020`, not `RED_FONT_COLOR` (71037).
- `SKILL_LINES_CHANGED` fires three times at each login.
- The trainer window rebuilds its list on each `TRAINER_UPDATE`, which `SetTrainerServiceTypeFilter` fires; a filter held across frames flickers (Deck, 2026-11-27).
- `IsTradeskillTrainer()` is false for some NPCs that teach recipes (Odd Child, Westfall).
- A service's spell ID is the `id` of `C_TooltipInfo.GetTrainerService(index)`.
- `GetProfessions()` gives nothing while an addon's files load: a session line written at `ADDON_LOADED` read no ranks for a level 30 character with professions (Deck, 2026-11-29, 8 of 8 session lines).
  - The kit writes them on `PLAYER_ENTERING_WORLD` instead (`LogCharacter`). Unverified until the next Deck log: that they read there.
- `GetProfessions` returns a different order on Forever (Tackletron; source, `Camelot/Blizzard_ProfessionsFrame.lua`); read a skill with `C_SkillInfo.GetSkillLineInfoByID(skillLine)`.
- Its `modifier` is the live bonus the Skills frame prints as "(+N)": Fishing rose from 55 to 63 on eating Bristle Whisker Catfish (Tackletron, seen).

## Items, effects and messages

Tackletron.

- `UI_INFO_MESSAGE` and `UI_ERROR_MESSAGE` types are indexes; `GetGameMessageInfo(type)` gives the string ID (source, `UIErrorsFrame.lua`, `VoiceUtils.lua`).
- Not seen: `GetGameMessageInfo`'s answer for `ERR_FISH_ESCAPED` (type 418, working log, 2026-11-25).
- `UI_ERROR_MESSAGE` type 57 is every failed cast: "Skill not high enough", "Can't do that while moving" and more (working log, 2026-11-25).
- `C_PaperDollInfo.GetTemporaryEnchantmentInfo(slot)` gives `remainingTimeMs`; nothing gives the total length.
- `C_Item.GetFirstTriggeredSpellForItem(itemID, 1)` gives the use spell, not the buff: 4593 gives 1249508 (seen).
- No API maps an item or spell to its effects (source, `Blizzard_APIDocumentationGenerated`).
- No event or API reports a bobber's splash, or whether water is in range (same source).

## Audited source

- The commit of Gethe/wow-ui-source `forever` the kit's lists, citations and notes were last checked against. `tools/client-audit.sh` starts from it; each audit moves it (`.claude/skills/client-audit/SKILL.md`).
- Last audited: 1.60.1.71139, `d9c22e32cb240afb82bb2ecefbb78ef935333f59`.

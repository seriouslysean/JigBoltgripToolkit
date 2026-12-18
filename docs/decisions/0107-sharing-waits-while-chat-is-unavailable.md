# 0107. Sharing waits while chat is unavailable

- Date: 2026-12-04
- Status: accepted, not checked in game; the Share My Finds row superseded by 0126
- Scope: all sharing modules
- Kind: product choice, follows Blizzard

## Context

Sharing sends addon messages, which the client does not send or deliver while the player's chat is disabled. A second account with chat disabled logged `chat_disabled=true can_send_chat=false can_receive_chat=false`, received no addon message and had its sends reach no one, with nothing on its options page to say so. Seen in game, 2026-12-04, two clients in a party.

Blizzard counts a muted account and an age-verification restricted one as chat disabled too (`Blizzard_SettingsDefinitions_Frame/Social.lua`, `GetDisableChatValue`). Its Communities Chat tab stays visible, marked unavailable, with the reason in its tooltip (`Blizzard_Communities/CommunitiesFrame.lua`, `ValidateDisplayMode`). Its settings rows grey with a modify predicate and ask again on a frame event (`Blizzard_Settings_Shared/Blizzard_SettingControls.lua`, `AddModifyPredicate`, `AddEvaluateStateFrameEvent`), and take a tooltip function.

A proxy setting registered by an addon with a function default taints Blizzard's settings table and can block action buttons. Seen in game, Steam Deck, client build 71309, 2026-12-07: two gamepad action presses logged "An action was blocked because of taint from RecipeVacuum - UseAction()", after a lone `(for generator)()` line in `taint.log`; two other sessions ran clean. The chain, read in source:

- `ProxySettingMixin:Init` runs `ErrorIfInvalidSettingArguments`, which calls a function default directly (`Blizzard_Settings_Shared/Blizzard_Setting.lua:340`, `:46`, `:9`, `:3`, `GetOrCallDefaultValue`), and a function name the same way (`:32`, `:14`). Only the later reads go through `securecallfunction` (`:355`, `:359`).
- The inbound handler runs that `Init` and then `SettingsPanel:RegisterSetting` (`Blizzard_SettingsInbound.lua:213-216`), which writes `self.settings[setting] = category` while tainted (`Blizzard_SettingsPanel.lua:760`).
- An action button's click reads `Settings.GetValue("lockActionBars")` (`Blizzard_ActionBar/Shared/ActionButton.lua:1409`), and `GetSetting` walks `pairs(self.settings)` unprotected (`Blizzard_SettingsPanel.lua:778-786`). When the walk passes the tainted entry first, the click is tainted and `UseAction` is blocked. The walk's order differs by session.
- Blizzard's own Disable Chat row passes a plain default and swaps its default accessor afterwards (`Blizzard_SettingsDefinitions_Frame/Social.lua:67-69`); its function is Blizzard's, so it taints nothing.

## Decision

- One function, `work.ChatBlock()`, answers why chat is unavailable, or nil: age verification, muted, then disabled.
- While it answers, the share does not connect: no hello, offer, request or queued message. `Share:Wanted()` is the one gate. The saved settings are not touched. `CHAT_DISABLED_CHANGED` and `CHAT_DISABLED_CHANGE_FAILED` connect or disconnect with no reload.
- The Share My Finds row is unavailable (a modify predicate), its tooltip gaining the reason in red, as Blizzard's Disable Chat row does. The level row stays changeable, since Solo and Self need no chat, and its tooltip gains the same reason.
- The Share My Finds row is a proxy setting (`Settings.RegisterProxySetting`) with a plain default, its getter and setter reading and writing the module's table. Defaults ignores a modify predicate, so the setter refuses a write while chat is unavailable and Defaults leaves the choice alone, as Blizzard's Disable Chat row does (`Social.lua`, `GetDisableChatDefaultValue`). Blizzard calls the getter and setter under `securecallfunction` (`Blizzard_Setting.lua:346-352`). The kit passes no function as any setting's default or name, and writes nothing on the setting object Blizzard owns.
- An unset choice stays unset in the saved data and the getter answers the default; every reader treats an absent value as the default (`~= false`).
- The reason is Blizzard's string: `RESTRICT_CHAT_MESSAGE_SUPPRESSED`, `ERR_PARENTAL_CONTROLS_CHAT_MUTED`, or the age strings of the Social page. No text of the module's, and no chat line.
- A working build logs `chat chat_available=` on each change and reads the `restrictions` line again.

## Reasons

- Blizzard's own form for a thing that needs chat, so a page reads as the game's.
- The choice the player made stays, and sharing resumes when chat is turned on.

## Rejected

- A function default on the proxy setting: its creation calls it unprotected and taints the settings table every action button reads (Context). Refused by the kit's settings stand-ins.
- A function default on the add-on setting: its inbound call refuses a function in any argument (`Blizzard_SettingsInbound.lua:18-31`, `ErrorIfFunctionArgs`).
- Writing the default accessor on the setting, as Blizzard's Disable Chat row does: a field of the module's on an object Blizzard owns.
- Greying the level row: it would lock the steps that need no chat.
- A chat line or a text of the module's: the reason is Blizzard's and the row shows it.

## Known gaps

- Not checked in game: the rows' look and tooltip, and the connect on the change event.
- Defaults while chat is unavailable leaves the saved choice, but the checkbox shows the default until the row is drawn again: `ApplyValue` announces the value it was given after the setter refuses (`Blizzard_Setting.lua:124-137`). Read in source, not seen in game. The row is greyed then, and the share reads the saved choice.
- The Instruction line of the Communities tooltip is left out: it names a Shift click that is that tab's.

## Reopen

- A client where the change event does not fire when chat changes.

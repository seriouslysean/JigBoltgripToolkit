# 0107. Sharing waits while chat is unavailable

- Date: 2026-12-04
- Status: accepted, not checked in game
- Scope: all sharing modules
- Kind: product choice, follows Blizzard

## Context

Sharing sends addon messages, which the client does not send or deliver while the player's chat is disabled. A second account with chat disabled logged `chat_disabled=true can_send_chat=false can_receive_chat=false`, received no addon message and had its sends reach no one, with nothing on its options page to say so. Seen in game, 2026-12-04, two clients in a party.

Blizzard counts a muted account and an age-verification restricted one as chat disabled too (`Blizzard_SettingsDefinitions_Frame/Social.lua`, `GetDisableChatValue`). Its Communities Chat tab stays visible, marked unavailable, with the reason in its tooltip (`Blizzard_Communities/CommunitiesFrame.lua`, `ValidateDisplayMode`). Its settings rows grey with a modify predicate and ask again on a frame event (`Blizzard_Settings_Shared/Blizzard_SettingControls.lua`, `AddModifyPredicate`, `AddEvaluateStateFrameEvent`), and take a tooltip function.

## Decision

- One function, `work.ChatBlock()`, answers why chat is unavailable, or nil: age verification, muted, then disabled.
- While it answers, the share does not connect: no hello, offer, request or queued message. `Share:Wanted()` is the one gate. The saved settings are not touched. `CHAT_DISABLED_CHANGED` and `CHAT_DISABLED_CHANGE_FAILED` connect or disconnect with no reload.
- The Share My Finds row is unavailable (a modify predicate), its tooltip gaining the reason in red, as Blizzard's Disable Chat row does. The level row stays changeable, since Solo and Self need no chat, and its tooltip gains the same reason.
- The Share My Finds row is a proxy setting (`Settings.RegisterProxySetting`), its getter and setter reading and writing the module's table. Its default is a function that answers the saved value while chat is unavailable, so Defaults, which ignores a modify predicate, leaves the choice alone, as Blizzard's Disable Chat row does (`Social.lua`, `GetDisableChatDefaultValue`). The setting's own accessor calls it (`Blizzard_Setting.lua`, `GetOrCallDefaultValue`); nothing is written on the setting object Blizzard owns. The add-on setting cannot: its inbound call refuses a function in any argument (`Blizzard_SettingsInbound.lua`, `ErrorIfFunctionArgs` in `SecureUnpackArgs`). The proxy setting's inbound call takes them (`SecureWrapFunctionArgs`). A setter that only refused writes would not do: Defaults would still announce the default to the checkbox.
- An unset choice stays unset in the saved data and the getter answers the default; every reader treats an absent value as the default (`~= false`).
- The reason is Blizzard's string: `RESTRICT_CHAT_MESSAGE_SUPPRESSED`, `ERR_PARENTAL_CONTROLS_CHAT_MUTED`, or the age strings of the Social page. No text of ours, and no chat line.
- A working build logs `chat chat_available=` on each change and reads the `restrictions` line again.

## Reasons

- Blizzard's own form for a thing that needs chat, so a page reads as the game's.
- The choice the player made stays, and sharing resumes when chat is turned on.

## Rejected

- Greying the level row: it would lock the steps that need no chat.
- A chat line or a text of ours: the reason is Blizzard's and the row shows it.

## Known gaps

- Not checked in game: the rows' look and tooltip, and the connect on the change event.
- The Instruction line of the Communities tooltip is left out: it names a Shift click that is that tab's.

## Reopen

- A client where the change event does not fire when chat changes.

# 0108. A voiced line may ask for a setting

- Date: 2026-12-09
- Status: accepted
- Scope: all modules
- Kind: product choice
- Amends: rules.md, "Voice", 3; decision 0091, Reasons 2

## Context

A product choice, 2026-12-09. Three shipped lines ask the player to change a setting: Sparklescope 6000's `interactOff` ("Please enable the "Enable Interact Key" setting!"), and Buffulator's `flagged` ("Disable the "Buff PvP-Flagged Players" setting to skip flagged players!") and `plates` ("Please enable the "Always Show Nameplates" and "Friendly Player Nameplates" settings!").

- "Voice", 3 bans only explaining what the addon will do; it says nothing of telling the player what to do.
- Decision 0091, Reasons 2, keeps the device voice for the device's work, "not for telling the player where something went".
- Omniadjustor's `docs/voice.md` forbids it for its own lines: "never a key, a button or where to turn it off".

## Decision

A voiced line may tell the player to change a setting, when it is done thoughtfully and when it sounds like a plausible thing in game or like a toggle or setting on the device.

## Reasons

- A setting the player must change is a fact the player needs, at the moment it matters.
- Said as something on the device, the request reads as the machine at work (decision 0084).

## Rejected

- A voiced line never tells the player to change a setting.

## Follow-ups

- Review against this decision's condition, without rewording yet; each names a Blizzard setting in the settings menu's words:
  - Sparklescope 6000 `interactOff`, which decision 0072 requires ("Sparklescope says once per install ... Please enable the "Enable Interact Key" setting!", 0072, Decision);
  - Buffulator `flagged` and `plates`;
  - decision 0057's line for lowered sounds, which says where to turn them off (0057, Decision).
- Omniadjustor: its `docs/voice.md`, "Rules", forbids this for its own lines ("never a key, a button or where to turn it off"). Decide whether that stays.

## Versions

- Kit `c9fd3b0`; Sparklescope 6000 `c4f96f4` (`Voice.lua`); Buffulator `ab781c0` (`Voice.lua`); Omniadjustor `4d3c9ce` (`docs/voice.md`).

## Tests

- Review: the request is done thoughtfully, and sounds like a plausible thing in game or like a toggle or setting on the device.

## Reopen

- A request to change a setting is read as the game's own instruction.

# 0108. A voiced line may ask for a setting, in the device's terms

- Date: 2026-12-09
- Status: accepted
- Scope: all modules
- Kind: product choice
- Amends: rules.md, "Voice", 3

## Context

A product choice, 2026-12-09. Two shipped lines already ask the player to change a setting: Sparklescope 6000's `interactOff` ("Please enable the "Enable Interact Key" setting!") and Buffulator's `flagged` and `plates` ("Disable the "Buff PvP-Flagged Players" setting...", "Please enable the "Always Show Nameplates" and "Friendly Player Nameplates" settings!"). "Voice", 3 bans only explaining what the addon will do, and says nothing of telling the player what to do. Omniadjustor's `docs/voice.md` forbids it outright ("never a key, a button or where to turn it off").

## Decision

- A voiced line may tell the player to change a setting when the request reads as something plausible on the device, or as a setting of the device.
- Name the setting by its options label, Blizzard's global string where the setting is Blizzard's.
- A line still never explains what the addon will do ("Voice", 3).

## Reasons

- A setting the player must change is a fact the player needs, at the moment it matters.
- Said in the device's terms, the request reads as the machine at work, not as help text (decision 0084).

## Rejected

- Plain notices for every request to change a setting: the shipped lines read as the device at work, and they move nothing the player cannot see in chat.

## Follow-ups

- Omniadjustor: `docs/voice.md`, "Rules", the line "Lines say what changed for the player, never a key, a button or where to turn it off." contradicts this decision.

## Tests

- Review: a request names the setting by its options label or global string.

## Reopen

- A request to change a setting is read as the game's own instruction.

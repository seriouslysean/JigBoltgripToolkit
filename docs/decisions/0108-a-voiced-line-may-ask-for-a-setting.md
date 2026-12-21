# 0108. A voiced line may ask for a setting

- Date: 2026-12-09
- Status: superseded by 0141
- Scope: all modules
- Kind: voice
- Amends: 0091, its second reason

## Context

A product choice, 2026-12-09. Buffulator and Sparklescope 6000 already ask the player to change a setting in the device's voice. 0091 keeps that voice for the device's own work.

## Decision

A voiced line may tell the player to change a setting. It must sound like a plausible thing in the game, or like a switch on the device.

## Reasons

- A setting the player must change is a fact they need at that moment.
- Said as a switch on the device, it still reads as the machine at work (0084).

## Rejected

- Never asking for a setting in a voiced line.

## Versions

- Buffulator `36ee1f9`, `Voice.lua` (`flagged`, `plates`)
- Sparklescope 6000 `8fa4aad`, `Voice.lua` (`interactOff`)

## Tests

- none. Review reads the line.

## Reopen if

- Players take such a line for the game's own instruction.

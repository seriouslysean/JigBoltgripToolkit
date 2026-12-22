# 0141. A device speaks only of the world

- Date: 2026-12-21
- Status: accepted
- Scope: all modules
- Kind: voice
- Supersedes: 0108

## Context

0108 let a voiced line ask for a setting. Buffulator and Sparklescope 6000 did, and their lines read like software: "Activate "Enable Interact Key" or Sparklescope setting "Auto Enable Interact Key"!".

## Decision

- A device speaks only of what is in the world: what it senses, what it does and what stops it.
- It never says PvP, a nameplate, a setting, a named key or anything else of the screen.
- It may ask for a press, because a device has a button of its own ("Press to retract pole!").
- Where the player needs the game's side of it, a plain notice (0091) follows the voiced line. It states the fact as Blizzard would, and names a setting only when nothing else explains it.
- The notice shows with its line, never alone and never more often.
- Example: "Danger! Thrall is a target for the Alliance! Any aid makes you one too!", then "Buffing flagged players will flag you for PvP."

## Reasons

- The device is part of the game, and the screen's words break that.
- The game does the same: none of the 3,377 item flavor texts in Forever 1.60.1.71346 says PvP, nameplate, setting, option, click, screen or interface (`ItemSparse`, wago.tools). They say enemy, Horde, Alliance, danger and battle.
- Color already tells the two kinds of line apart (0091).
- Whoever built the device gave it a button, so pressing it is part of the world.

## Rejected

- The voiced line alone where the feature is off: the player never learns why.
- A device word standing in for the setting ("Interact relay disengaged!"): a riddle, not a hint.

## Versions

- Kit MINOR 157
- Tackletron `745f1b7`

## Tests

- none. Review reads the line.
- Known gap: NPC speech is not in the client's files, so it was not counted.

## Reopen if

- Players miss what the plain notice says.

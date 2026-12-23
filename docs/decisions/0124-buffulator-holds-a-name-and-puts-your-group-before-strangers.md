# 0124. Buffulator holds a name, and puts your group before strangers

- Date: 2026-12-13
- Status: accepted
- Scope: Buffulator
- Kind: buffing
- Supersedes: the order in 0096

## Context

A stranger who buffed you came before your group. Among strangers the next name was whichever nameplate the game listed first, so one who stayed could be passed over again and again. Nothing said when the player on the line walked out of reach.

## Decision

- The order for a buff a player has none of is you, your party or raid, a stranger who buffed you, your target, then other strangers. In your group, a member who buffed you comes first.
- A stranger who buffed you keeps that place for a weaker rank too. Every other weaker rank, and a buff of you or your group about to run out, comes after all of these.
- A name stays on the line until that player is buffed, leaves reach, or a player higher in the order needs a buff. Moving changes nothing.
- Once the line is free, strangers on the move come before strangers standing still. Strangers who are away come last. In each, whoever has been in reach longest comes first.
- A speed or an away flag the game hides counts as standing still and here.
- A player who leaves reach, or whose cast fails, starts over.
- Reach is checked every `TOOLTIP_UPDATE_TIME` (0.2 s), out of combat, only while a player in view needs a buff.
- These stand from 0096. Players with mana come first for Arcane Intellect and Divine Spirit, and that buff has its option for warriors and rogues. A failed player comes last (0092).
- The player under the cursor takes their place in the order like any other. They are read last, so they lose a tie. Their range is not checked between scans.

## Reasons

- A name has to hold still to be read and pressed.
- A player on the move is gone in seconds. One standing still is there for the next press.
- A simulation, not kept, had a stranger come into reach every 0.5 seconds and a press every 1.5 seconds.
  - While you stand still, newest first reached 34% of those who stayed. Longest first reached all of them, and 4% of those running past.
  - While you move, letting the newest take the line at once changed the name 127 times a minute and reached 18% of those running past. Holding the name, with longest first, reached 27%.
  - Strangers on the move first is not simulated.
- No event says when a stranger walks into or out of a spell's range (`UnitDocumentation.lua`).

## Rejected

- The newest stranger takes the line while you move. The name changes before it can be pressed.
- Newest first once the line is free. It passes over those who stay.
- A shortest time for each name. Holding it until it is settled does the same with no number to pick.
- Taking newest and longest in turn. It is harder to explain, and no better in total.
- Nearest first. `UnitDistanceSquared` measures no stranger (docs/game.md).

## Versions

- Buffulator `8f57b07`
- client 1.60.1 (71346)

## Tests

- `tests/behavior_spec.lua`, "The player on the line" and "Rebuff". Each rule fails its test when removed.
- The scan reads everyone in view. It took 3.7 ms at most with up to 28 nameplates (Steam Deck, 2026-12-13, working build 303edad).
- In a crowd of up to 16 nameplates, 9 buffs landed in 10 seconds and each name stayed until its buff landed. The scan took 2.1 ms at most over 378 scans (Steam Deck, 2026-12-14, working build 8f57b07).
- Not seen, a dungeon.

## Reopen if

- Strangers who stand still are never reached in a city.
- A scan still passes 5 ms in a crowd once it keeps who each player is. Before that, 20 of 175 sessions had one, 12.0 ms at most (Steam Deck, to 2026-12-21).

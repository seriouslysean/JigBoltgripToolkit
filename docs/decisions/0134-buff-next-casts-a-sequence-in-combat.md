# 0134. Buff Next casts a sequence in combat

- Date: 2026-12-18
- Status: accepted, check in game pending
- Scope: Buffulator
- Kind: buffing
- Supersedes: the out-of-combat limit of 0094
- Exception to: 0083

## Context

Buff Next wrote its cast into the macro only out of combat (0094). In combat the macro and the secure button are locked, so a press did nothing. On the Steam Deck a druid chained fights, and 22 presses in one fight cast nothing while Thorns was missing (Buffulator log, 2026-12-17, build 71542).

A test build set a cast sequence of the player's missing buffs when the fight started (Deck log, 2026-12-18, build 71542, Buffulator de4adb8). The sequence cast. Then it cast its one step again on every press, because a sequence starts over after its last step.

## Decision

A product choice, 2026-12-18 (`cairn:5rkag`).

- On `PLAYER_REGEN_DISABLED`, Buff Next's macro body and secure button get one line: `/castsequence [combat,@target,help,nodead][combat,@player] reset=target/combat`, then every buff the player can cast, by pass, whatever they wear.
- A friendly target takes the list from its first step. Changing target starts it over.
- After the last step the sequence starts over, as the game's cast sequences do.
- A blessing chosen by class is picked for the player, since the list is set before the target is known.
- On `PLAYER_REGEN_ENABLED` the out-of-combat cast returns (0094).
- In a fight the list goes to whoever the player targets. That includes a PvP-flagged stranger with Buff PvP-Flagged Players off (0033), Thorns on a player who is no tank and a druid's buffs on a druid (0076). No macro condition reads any of these.

## Reasons

- An attribute and a macro body set in `PLAYER_REGEN_DISABLED` held through the fight. The edit took 6.5 ms (Deck log, 2026-12-18).
- Macro conditionals such as `[@target,help,nodead]` are read at the press, so the target choice needs no addon code in combat (game.md, "C. Slash commands useful from a secure macro").
- No addon can read auras in combat. Restricted code has no aura call (source, `Blizzard_RestrictedAddOnEnvironment/RestrictedEnvironment.lua:81-93`). A list set before the fight is the only choice.
- The player still targets and buffs anyone by hand.

## Rejected

- Only missing buffs: the list is the same every fight, and a fully buffed player had nothing to cast on a friend.
- A last step that can never cast, to stop the list: not a pattern in Blizzard's code, and its error would show on every press.
- Buff Next off in combat (0083's form): a press in a fight did nothing while buffs were missing.

## Versions

- Buffulator after 81c9091
- client 1.60.1 (71542)

## Tests

- Deck, Buffulator de4adb8, 2026-12-18: the fight line was set and held, a press in cat form left the form and cast, and with nothing needed a press did nothing.
- Pending: a fight with a friend targeted, and one with no target.

## Reopen if

- A press in a fight casts on the wrong player, or the sequence stops casting.
- The client lets restricted code read auras.

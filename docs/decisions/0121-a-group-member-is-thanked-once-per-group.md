# 0121. A group member is thanked once per group

- Date: 2026-12-12
- Status: accepted, not checked in game
- Scope: Buffulator
- Kind: thanks
- Supersedes: 0015 for group members

## Context

A player counted as thanked until their buff ran out (0015). A warrior's Battle Shout runs out in minutes, so a party member was thanked for it again and again.

## Decision

Thank a group member once until you leave that group, whatever they cast. Dying does not reset it. A player outside your group stays under 0015.

## Reasons

- On the Steam Deck (2026-12-12, spell 11549) one party member's shout was thanked at 22:19:06 and again at 22:25:21.
- Any length of buff can repeat in a long group, so a limit by length leaves some repeats in.

## Rejected

- No thanks for short buffs. A cutoff high enough to stop 10-minute buffs repeating also drops the first thanks for a warlock's or a shaman's.
- A reset when you die. Each death would bring one more thanks for a shout.
- Saving who was thanked. A reload forgets it, so a member can be thanked once more after one.

## Versions

- Buffulator `678ccf7` (once per group), `cec1f35` (an instance group's end keeps your own party's list)
- client 1.60.1 (71346)

## Tests

- Spec: "thanks a group member once until you leave the group" (`tests/behavior_spec.lua`).
- Not seen in game: `GROUP_LEFT` and its category when an instance group ends beside your own party.

## Reopen if

- A thanks after a reload reads as spam.
- Players expect a thanks for a rebuff after a death.

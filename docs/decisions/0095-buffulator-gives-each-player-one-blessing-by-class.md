# 0095. Buffulator gives each player one blessing, by class

- Date: 2026-11-28
- Status: accepted, checks in game pending
- Scope: Buffulator
- Kind: buffing

## Context

A player keeps one blessing from each paladin: "Players may only have one Blessing on them per Paladin at any one time" (spell text, client 1.60.1.71139). Offered as three buffs, each cast would wipe the last. Might, Wisdom and Kings last 60 minutes and cost no reagent; Greater Blessings cost one.

## Decision

| Class | First | Then | Then |
|---|---|---|---|
| Warrior, rogue | Might | Kings | |
| Mage, priest, warlock | Wisdom | Kings | |
| Hunter | Kings | Wisdom | |
| Druid, paladin, shaman | Kings | Wisdom | Might |

- The first one that is turned on, known, able to land at their level and not on them already, from anyone. Greater Blessings count as that blessing and are never cast.
- A player who wears a blessing from you keeps that one; it is refreshed or raised in rank, never swapped.
- A player wearing a blessing whose caster is hidden is passed over, since it may be yours.
- The options page has a Blessings checkbox and a Primary Blessing choice: Best for Class (the default, the table above), or one blessing given first to every class it is in the table for; the rest of the table follows.

## Reasons

- Might is attack power for melee only (`SpellEffect`, aura 99): 25, 61 and 133 at levels 20, 40 and 60. Wisdom is 12, 24 and 40 mana every 5 seconds. Kings is 10% of every stat.
- A warrior or rogue has no mana. For them Might outdoes Kings while levelling; the crossover is near full raid gear: the Classic Era simulator's stat weights put Kings at about 180 attack power for a fully buffed fury warrior and 132 for a rogue, against Might's 133 (wowsims/classic `7779ebb`, worked out from its published stats and weights, not run; Classic Era, not Forever). At about half those stats Kings is 90 and 66.
- A stranger's spec cannot be read, and Kings helps every one of a druid's, paladin's and shaman's. The same figures put Might ahead of Kings for retribution (78) and enhancement (114), and behind for a fully buffed cat druid (155).
- For a hunter Might has no ranged effect. Kings over Wisdom is a judgment: power over less drinking.
- A blessing given by hand is a choice the next press must not undo.

## Rejected

- A checkbox per blessing: it takes a blessing away and cannot put one first.
- A second choice for the alternate: the same blessing could be set twice, and the class table is the better alternate.
- Kings for everyone: half the attack power for melee, less mana for casters.
- Swapping your own blessing for a better pick: it undoes a hand cast.
- A rule for camp benefits, which can hold the same effects (spell 1229741): what happens when both land is not known.

## Versions

- Buffulator after `48975b4`
- client 1.60.1 (71139)

## Tests

- `tests/behavior_spec.lua`, "Paladin blessings": every class's order, yours kept, rank raised, Greater counted, hidden caster, one turned off, Might alone. Each rule fails its test when removed.
- In game: Buffulator `docs/client-notes.md` 26 and 27.

## Reopen if

- The game hides who cast a blessing on another player.
- Players of a class keep asking for another blessing.
- A blessing is seen to strip a camp benefit.

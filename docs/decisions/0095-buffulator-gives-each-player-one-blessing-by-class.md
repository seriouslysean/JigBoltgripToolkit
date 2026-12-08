# 0095. Buffulator gives each player one blessing, by class

- Date: 2026-11-28; the table and the camp benefit rule 2026-12-01
- Status: accepted, checks in game pending; the camp benefit rule waits on a Deck check
- Scope: Buffulator
- Kind: buffing

## Context

A player keeps one blessing from each paladin: "Players may only have one Blessing on them per Paladin at any one time" (spell text, client 1.60.1.71139). Offered as three buffs, each cast would wipe the last. Might, Wisdom and Kings last 60 minutes and cost no reagent; Greater Blessings cost one.

A camp benefit can hold a blessing's effect: Fish Bowl for Kings, Lodestone for Might, Mana Well for Wisdom, each "mutually exclusive with" its blessing (spell text, client 1.60.1.71139).

## Decision

| Player | First | Then | Then |
|---|---|---|---|
| Warrior, rogue | Kings | Might | |
| Paladin | Kings | Might | Wisdom |
| Mage, priest, warlock | Wisdom | Kings | |
| Hunter | Kings | Wisdom | |
| Druid, shaman | Kings | Wisdom | Might |
| A group member whose role is healer | Wisdom | Kings | |

- The first one that is turned on, known, able to land at their level and not on them already, from anyone. Greater Blessings count as that blessing and are never cast.
- A player who wears a blessing from you keeps that one; it is refreshed or raised in rank, never swapped.
- A player wearing a blessing whose caster is hidden is passed over, since it may be yours.
- The options page has a Blessings checkbox and a Primary Blessing choice: Best for Class (the default, the table above), or one blessing given first to every class it is in the table for; the rest of the table follows.
- Camp benefits: skip a blessing whose camp benefit the player wears and give their next one. Build this only once a Deck check shows those camp benefits can be read on a player; until then, no change.

## Reasons

- Might is attack power for melee only (`SpellEffect`, aura 99): 25, 61 and 133 at levels 20, 40 and 60. Wisdom is 12, 24 and 40 mana every 5 seconds. Kings is 10% of every stat.
- The order is what each class gains outside a raid, measured on Forever: one blessing at a time, solo and in a dungeon group, levels 20, 40 and 60, 13 specs, 3000 iterations, seed locked (swingtimer.com sims, 2026-12-01: WoWSims Forever `87ce9ed` at 60, the tool's estimate engine at 20 and 40). The ranking is the same solo and in a group.
- Kings is first or tied for warriors (Kings +5.2 to 5.7%, Might +1.9 to 4.8%), for rogues at 20 and 40 (a tie at 60), and for hunters, cat druids, retribution and enhancement. Retribution goes Kings, Might, Wisdom.
- Wisdom is first for elemental at 40 and 60, balance at 40, and holy priest and restoration druid at 60; frost, shadow and affliction have Kings and Wisdom within about 0.5%. Drinking and downtime between fights were not measured (2-minute fights, no running out of mana); they favor Wisdom while levelling, so casters take Wisdom first.
- A stranger's spec cannot be read: for a druid or shaman Kings is first for the melee spec, Wisdom for some casters.
- A group member's role is the one place what a player does can be read; healing gains most from Wisdom. Holy paladins, tanks and restoration shamans were not measured.
- For a hunter Might has no ranged effect.
- A blessing given by hand is a choice the next press must not undo.
- A blessing and the camp benefit that holds its effect cannot both be kept, so the next blessing helps more.

## Rejected

- A checkbox per blessing: it takes a blessing away and cannot put one first.
- A second choice for the alternate: the same blessing could be set twice, and the class table is the better alternate.
- Kings for everyone: less mana for casters and healers, where Wisdom is first or tied.
- Swapping your own blessing for a better pick: it undoes a hand cast.
- Might first for warriors and rogues: Kings is first or tied for them outside a raid at every level measured.
- No rule for camp benefits: each one is mutually exclusive with a blessing, so one of the two is lost.

## Versions

- Buffulator after `48975b4`; the table and the healer's Wisdom after `8f0fd7d`
- Buffulator `207eede`: the working log says once which camp benefit it read on a player, by spell ID (`Buffs.lua`, `CAMP`); the skip itself is not built
- `cairn:5rkag`
- client 1.60.1 (71139)

## Tests

- `tests/behavior_spec.lua`, "Paladin blessings": every class's order, yours kept, rank raised, Greater counted, hidden caster, one turned off, Might alone, a group's healer given Wisdom, a damage dealer in the group and a healer outside it given their class's order. Each rule fails its test when removed.
- In game: Buffulator `docs/client-notes.md` 26, 27 and 28 (28 is the camp benefit read).

## Reopen if

- The game hides who cast a blessing on another player.
- Players of a class keep asking for another blessing.
- The Deck check finds camp benefits cannot be read on a player.

# 0095. Buffulator gives each player one blessing, by class

- Date: 2026-11-28. The order amended 2026-12-01
- Status: accepted, checks in game pending
- Scope: Buffulator
- Kind: buffing

## Context

A player keeps one blessing from each paladin: "Players may only have one Blessing on them per Paladin at any one time" (spell text, client 1.60.1.71139). Offered as three buffs, each cast would wipe the last. Might, Wisdom and Kings last 60 minutes and cost no reagent; Greater Blessings cost one.

## Decision

| Player | First | Then | Then |
|---|---|---|---|
| A healer in your group, by role | Wisdom | Kings | |
| Warrior, rogue | Kings | Might | |
| Mage, priest, warlock | Wisdom | Kings | |
| Hunter | Kings | Wisdom | |
| Paladin | Kings | Might | Wisdom |
| Druid, shaman | Kings | Wisdom | Might |

- The healer's row stands in place of their class's.
- The first one that is turned on, known, able to land at their level and not on them already, from anyone. Greater Blessings count as that blessing and are never cast.
- A player who wears a blessing from you keeps that one; it is refreshed or raised in rank, never swapped.
- A player wearing a blessing whose caster is hidden is passed over, since it may be yours.
- The options page has a Blessings checkbox and a Primary Blessing choice: Best for Class (the default, the table above), or one blessing given first to every class it is in the table for; the rest of the table follows.

## Reasons

- Might is attack power for melee only (`SpellEffect`, aura 99): 25, 61 and 133 at levels 20, 40 and 60. Wisdom is 12, 24 and 40 mana every 5 seconds. Kings is 10% of every stat.
- The order is what each class gains outside a raid on Forever (swingtimer.com sims, 2026-12-01, WoWSims Forever `87ce9ed` at 60 and the site's estimate at 20 and 40). One blessing at a time, solo and in a dungeon group, 13 specs.
  - Kings is first or tied for warriors (Kings +5.2 to 5.7%, Might +1.9 to 4.8%), rogues, hunters, cat druids, retribution and enhancement. Retribution gains more from Might than from Wisdom.
  - Wisdom is first for elemental at 40 and 60, for balance at 40, and for holy priests and restoration druids at 60.
  - Frost, shadow and affliction have the two within about 0.5%. Drinking was not measured and favors Wisdom, so casters take Wisdom first.
  - Holy paladins, tanks and restoration shamans were not measured.
- A stranger's spec cannot be read. Kings is first for a druid's or shaman's melee spec and helps every other.
- A group member's role can be read. Wisdom is first for the two healers measured, holy priest and restoration druid.
- For a hunter Might has no ranged effect.
- A blessing given by hand is a choice the next press must not undo.

## Rejected

- A checkbox per blessing: it takes a blessing away and cannot put one first.
- A second choice for the alternate: the same blessing could be set twice, and the class table is the better alternate.
- Might first for warriors and rogues: Kings is first or tied outside a raid.
- Kings for everyone: less mana for casters and healers.
- Swapping your own blessing for a better pick: it undoes a hand cast.

## Known gaps

- A blessing can wipe a camp benefit. Fish Bowl, Lodestone and Mana Well are each "mutually exclusive with" Kings, Might and Wisdom (spell text, build 71139).
  - Passing over such a blessing waits until one of the three is seen on a player. The Deck log of 2026-12-08 read spell 1229741 nine times and none of the three.

## Versions

- Buffulator after `48975b4`. The order and the healer's Wisdom, `8f0fd7d`. The camp benefit log line, `207eede`
- client 1.60.1 (71139)

## Tests

- `tests/behavior_spec.lua`, "Paladin blessings": every class's order, yours kept, rank raised, Greater counted, hidden caster, one turned off, Might alone, a group's healer. Each rule fails its test when removed.
- In game: Buffulator `docs/client-notes.md` 26 and 27.

## Reopen if

- The game hides who cast a blessing on another player.
- Players of a class keep asking for another blessing.
- A blessing is seen to strip a camp benefit.

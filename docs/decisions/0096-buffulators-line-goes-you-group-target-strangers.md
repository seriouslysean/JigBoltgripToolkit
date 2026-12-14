# 0096. Buffulator's line goes you, your group, your target, strangers

- Date: 2026-11-28
- Status: accepted, its order superseded by 0124
- Scope: Buffulator
- Kind: buffing

## Context

Your own top-up waited behind a stranger with nothing. A player under the cursor came before the nameplates, so the name changed 25 times in 3 seconds as the cursor crossed a crowd (Steam Deck log, 2026-11-28). Arcane Intellect and Divine Spirit do less for a warrior or rogue than for a player with mana.

## Decision

- The order is you, a player who buffed you in the last 2 minutes, your group, your target, players on nameplates, then the player under the cursor. A missing buff comes before a top-up; a failed player comes last (0092).
- Arcane Intellect and Divine Spirit go to everyone (0076), players with mana first: a warrior or rogue waits behind the rest of your group, or of the strangers. A group member never waits behind a stranger, your target included. Your target is your pick, so a warrior or rogue you target does not wait behind other strangers.
- Intellect (or Spirit) for Warriors and Rogues, a checkbox under Arcane Intellect or Divine Spirit, is on by default; off, warriors and rogues are not offered that buff, your target included.

## Reasons

- Your own buffs are the ones you always have in reach.
- The name must hold still long enough to press.
- The character sheet gives a warrior or rogue weapon skill from Intellect (`WARRIOR_INTELLECT_TOOLTIP`, `ROGUE_INTELLECT_TOOLTIP`) and health regeneration out of combat from Spirit (`WARRIOR_SPIRIT_TOOLTIP`, `ROGUE_SPIRIT_TOOLTIP`; `Blizzard_UIPanels_Game/Camelot/PaperDollFrameStats.lua:268`). 0076 cites `SPIRIT_TOOLTIP`, which the sheet does not show.

## Rejected

- Arcane Intellect and Divine Spirit to players with mana only, without a choice: the others get a benefit.
- Casters first across your group and strangers together: your group comes first.

## Versions

- Buffulator `e87753e`, `48b1eaf`, `aeaa7b1`
- client 1.60.1 (71139)

## Tests

- `tests/behavior_spec.lua`, "Rebuff" (you first, nameplate before cursor) and "Casters first". Each rule fails its test when removed.

## Reopen if

- Players want their group before themselves, or a warrior or rogue is never reached in a crowd.

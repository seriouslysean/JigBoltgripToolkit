# 0076. Buffulator's buffs go to everyone, each with a switch

- Date: 2026-11-27. Thorns amended 2026-12-09
- Status: accepted, except in a fight (0134)
- Scope: Buffulator
- Kind: buffing

## Context

Buffulator offered every buff it knew to anyone missing it, Thorns only to your group's tanks and your target. A druid has Mark of the Wild and Thorns, but not everyone needs both, so each buff gets a switch with logical defaults.

## Decision

Every buff goes to anyone missing it, with these exceptions.

- Thorns goes to you and to group members who read as tanks, by the tank role or by a tank's form or stance. Targeting a player gives them nothing more. A player outside your group never gets it.
- Another druid is offered no Mark of the Wild and no Thorns, even as a tank.
- A player is offered one blessing, not all three (0095).

The options page has one checkbox per buff your class casts, all on by default, labeled with the spell's own name. Blessings share one (0095). There is no per-class grid.

## Reasons

- Forever's own stat tooltips say Intellect raises weapon skill gain for warriors and rogues (`WARRIOR_INTELLECT_TOOLTIP`, `ROGUE_INTELLECT_TOOLTIP`) and Spirit raises health and mana regeneration for everyone (`SPIRIT_TOOLTIP`), so no buff is wasted on a class.
- Thorns adds threat, which healers and damage dealers do not want (vanilla wiki, "Druid tactics", read through a search summary; unverified in game).
- One checkbox per buff is one d-pad stop per buff, and checkboxes are the gamepad-safe control (kit `docs/options.md`). A per-class grid is too many d-pad stops.
- A form or stance is the only sign of a tank without a role. An inspect is dropped by the server when flooded (`Blizzard_InspectUI.lua`).
- A druid casts both buffs on themself.

## Rejected

- Thorns to your target, whoever they are.
- Arcane Intellect and Divine Spirit to mana users only, with a checkbox for warriors and rogues.
- The research's table: also Shadow Protection on your target only and off by default.
- A "group only" switch.

## Versions

- Buffulator after kit MINOR 85: `Buffs.lua` (`Allowed`), `Settings.lua` (`BuffRows`).
- Buffulator `cc37f1d` (no Thorns outside the group), `1b77d57` (only those who read as tanks, and druids passed over)

## Tests

- `tests/behavior_spec.lua`, the Thorns cases. They cover a group member in Defensive Stance, one whose role is tank, and a stranger.
- `tests/behavior_spec.lua`: "offers Thorns to yourself" and "offers no buff the player turned off" (each fails with its rule removed, checked by mutation).

## Reopen if

Players report a buff as unwanted on some class, or Thorns on yourself pulls threat you did not want.

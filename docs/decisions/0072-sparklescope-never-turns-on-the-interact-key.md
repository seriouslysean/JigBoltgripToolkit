# 0072. Sparklescope never turns on the Interact Key

- Date: 2026-11-27; the line at each login 2026-12-08
- Status: accepted
- Scope: Sparklescope 6000
- Kind: game settings

## Context

On keyboard and mouse, sparkles need Enable Interact Key (`softTargetInteract` with its keyboard flag); with it off the game picks nothing. Blizzard's checkbox switches the value between Any and Gamepad (`Blizzard_SettingsDefinitions_Frame/Controls.lua:72-86`). A module could hold it as a temporary value, as Tackletron does while a pole is equipped (0050).

## Decision

Sparklescope never sets it. The options page says sparkles need it on with keyboard and mouse (0027), and the module reads the player's own value. At each login (not on a reload) on keyboard, with the key off and any kind turned on, Sparklescope says "sputters. Unable to augment object visual glitter factor! Please enable the \"Enable Interact Key\" setting!", naming the setting by the client's own string, since the options page alone went unseen: two listed chests and a Peacebloom showed no sparkle on the Mac on 2026-11-28 with the key off.

## Reasons

- Sparklescope would hold it whenever a keyboard player plays, not for a short task as Tackletron does, so it would stand in for the player's own choice in Blizzard's menu: the checkbox reads the temporary value, and a player who unticks it would have it set again.
- Blizzard shows a "no interact key assigned" tip when the value is above Gamepad and Interact has no binding (`Blizzard_Tutorials/Blizzard_Tutorials_Frame_Tutorials.lua:94-116`); hiding it means writing the saved `interactKeyWarningTutorial`, which the kit's game-settings rule forbids.
- A line said once per install goes unseen by a later session that needs it: on the Mac on 2026-12-08 a Khadgar's Whisker showed no sparkle with `softTargetInteract` 1 (keyboard part off); the line had been said on 2026-11-28, so nothing said why. With the key turned on, the sparkle showed.
- The line meets the quality bar's Quiet rule ("one line, which can be turned off", `docs/rules.md`, "Quiet"): it stops once the Interact Key is on, and that setting is its off switch (`cairn:4bpdf`, 2026-12-08).

## Rejected

- A temporary value with a one-time line, as Sparklescope holds object plates.
- A temporary value plus an override binding of Interact to satisfy the tip: unverified that the tip's `GetBinding` sees override bindings.
- Turning the key on for the player: the setting stays the player's own.
- The line once per install: a later session with the key off gets no reason for the missing sparkle.
- A checkbox to turn the line off, or back to once only: turning the Interact Key on is the line's off switch.

## Versions

- client 1.60.1
- Sparklescope6000 d2d7ea7; 50a3179 (the once-only line); f540ad7 (the line at each login; schema 7 drops `interactOffTold`)

## Tests

- In game, Mac, 2026-11-27, level 29 character, keyboard: Interact Key on, no Interact binding, `interactKeyWarningTutorial` reset to 0, relogged: no tip showed. The tutorial's load gating for this character was not read, so the tip's risk is not ruled out for every player.
- In game, Mac, 2026-12-08, keyboard, `softTargetInteract` 1: no sparkle on a Khadgar's Whisker and no line; with the key turned on, the sparkle showed.
- `tests/learn_spec.lua`, "the Interact Key line": said at login with the key off, said again at a later login, not said at a reload, with the key on for keyboard or with every kind off.

## Reopen if

Players report keyboard sparkles missing because the key is off, or the tip is shown never to appear for a temporary value.

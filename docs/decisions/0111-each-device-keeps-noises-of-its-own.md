# 0111. Each device keeps noises of its own

- Date: 2026-12-09
- Status: accepted, for now
- Scope: all modules
- Kind: product choice
- Amends: rules.md, "Voice", 6 and 8

## Context

A product choice, 2026-12-09. "Voice", 8 gives each device one routine noise and lets an alert or a fault keep its own, but does not say whether two devices may share one. Each device's noises today are in rules.md, "Voice", the table of noises, read from each `Voice.lua` at the versions below.

- No noise string is used by two devices. Tackletron's "whirs and clicks" and Omniadjustor's "clicks and whirs" hold the same words reversed; Omniadjustor's comes from game text (its `Voice.lua`: the Servo robot, creature 2922, broadcast text 899).
- "Hostile contact detected!" opens a report in both Bindarang and Tackletron; it is a report, not a noise.

## Decision

Each device keeps noises of its own, chosen for what that device might sound like, for now.

## Reasons

- A noise chosen for the device is part of its character, as its terms are (decision 0084).

## Rejected

- A shared pool of noises, or pools grouped by kind of machine, picked at random: set aside for now.

## Known gaps

- Two noises are on lines "Voice", 8 does not give a noise of their own: Buffulator's "beeps twice" (said once ever while nameplates are off, asking for a setting) and Tackletron's "pings twice" (the zone reading). The table in rules.md lists them as outside "Voice", 8.

## Follow-ups

- Recipe Vacuum: `underFire`, an alert, uses the routine noise ("Voice", 8).
- Tackletron's "whirs and clicks" and Omniadjustor's "clicks and whirs" (see Context): choose whether either changes.

## Versions

- Recipe Vacuum `3c3e89d`; Bindarang `7a19fcc`; Buffulator `ab781c0`; Omniadjustor `4d3c9ce`; Tackletron `8555eee`; Sparklescope 6000 `c4f96f4`.

## Tests

- Review: a new noise is checked against every device's `Voice.lua`.

## Reopen

- A shared or grouped pool of noises is taken up again.

# 0111. Each device keeps noises of its own

- Date: 2026-12-09
- Status: accepted
- Scope: all modules
- Kind: product choice
- Amends: rules.md, "Voice", 6 and 8

## Context

A product choice, 2026-12-09. "Voice", 8 gives each device one routine noise and lets an alert or a fault keep its own, but does not say whether two devices may share one. The noises each `Voice.lua` uses (each module at its `HEAD`):

| Device | Routine | Alert | Fault | Other |
|---|---|---|---|---|
| Recipe Vacuum | whirs and rattles | none of its own: `underFire` uses the routine noise | none | |
| Bindarang | whirs and ratchets | grinds to a halt (combat) | clunks (incomplete, nothing saved, refused) | |
| Buffulator | none yet | buzzes (PvP flag) | | beeps twice (nameplates, first use) |
| Omniadjustor | clicks and whirs | | | |
| Tackletron | whirs and clicks | clicks rapidly (escape), starts whirring and beeping (combat) | | pings twice (zone, monitoring) |
| Sparklescope 6000 | flickers | | sputters (Interact Key off) | |

No noise string is used by two devices. "whirs and clicks" (Tackletron) and "clicks and whirs" (Omniadjustor) are the same words reversed. "Hostile contact detected!" opens a report in both Bindarang and Tackletron; it is a report, not a noise.

## Decision

- Each device keeps noises of its own, chosen for what that device would sound like.
- No noise is shared between devices. No noise is picked at random.

## Reasons

- A noise tells the player which device spoke before its name is read.
- A noise chosen for the device is part of its character, as its terms are (decision 0084).

## Rejected

- A shared pool of noises, or pools grouped by kind of machine: set aside for now.
- A noise picked at random per line: the same event would sound different each time.

## Follow-ups

- Recipe Vacuum: `underFire`, an alert, uses the routine noise ("Voice", 8).
- Tackletron and Omniadjustor: "whirs and clicks" and "clicks and whirs" read as one noise; choose whether either changes.

## Tests

- Review: a new noise is checked against every device's `Voice.lua`.

## Reopen

- A shared pool by kind of machine is taken up again.

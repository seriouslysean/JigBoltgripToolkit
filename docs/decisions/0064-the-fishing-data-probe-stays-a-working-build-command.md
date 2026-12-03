# 0064. The fishing-data probe stays a working-build command

- Date: 2026-11-23
- Status: accepted
- Scope: Tackletron
- Kind: scope

## Context

Detecting lures and Fishing food without a list needed to see what the client reports for each usable consumable in the bags.

## Decision

The probe lists what the client reports for the player's fishing food and lures. It began as a temporary research aid and was to be removed once detection was settled. Detection settled on ID tables (0056), and the probe remains a working-build command, with taint, shown as a button there and stripped from releases. `/tackletron status` ships in every build.

- Amended 2026-11-29, replacing "`/tackletron status` ships in every build": status is a working-build command like the probe. Both sit in the debug block of `Troubleshooting.lua` and are marked `troubleshooting`, so a tester build, which every beta and release is, has neither (rules.md, "Tester build"). What a report needs of status is the kit's `state` line, from `module.state` and `module.stateCVars` (0101).
- Amended 2026-12-03, replacing "with taint": `/tackletron taint` is gone. The game's `taint.log` answers what it answered.

## Reasons

- The kit's standard keeps development commands, status included, out of tester builds; the `state` line carries what a report needs (rules.md, "Tester build").

## Rejected

- Shipping the probe in releases.

## Versions

- Tackletron `4d6cef9`, `7294206`, `df4c385`; status a working-build command `3cb8006`; taint removed `093467d`
- kit MINOR 51, 54

## Tests

- none since `3cb8006`, which removed the spec "status ships in every build".

## Reopen if

Tables stop needing a check against the client, so the probe can go.

# 0109. A chat line is required or flavor

- Date: 2026-12-09
- Status: accepted; each line's kind not yet settled
- Scope: all modules
- Kind: product choice
- Amends: 0043; options.md, "Order and grouping", 7; rules.md, "Delivery"; rules.md, Part 4, "Quiet"

## Context

A product choice, 2026-12-09. Decision 0043 sets the switch by repetition: "A chat line that repeats gets one Announce checkbox, on by default; a once-ever line needs none." `docs/options.md`, "Order and grouping", 7 repeats it for Show Chat Alerts. `docs/rules.md`, Part 4, "Quiet" says every line "can be turned off". None says what happens to a line the player must see.

## Decision

- A required line always speaks.
- Every chat line that is not required can be switched off by Show Chat Alerts.
- A fault said at load is required.
- This replaces 0043's sentence above: the lines Show Chat Alerts switches off are the ones that are not required, whether they repeat or not.

## Reasons

- A line the player must act on cannot depend on a checkbox turned off for the device's chatter.

## Rejected

- The switch by repetition (0043): a required line that repeats would be silenced with the rest.

## Known gaps

- Which lines are required is not yet settled; the table of lines follows.
- A once-ever line classed flavor is never said with alerts off, including the line for the first time a module changes something the player did not set (rules.md, "Game settings"; Part 4, "Quiet") and a first-use line ("Voice").

## Follow-ups

- The table of lines, per module, each line required or flavor.
- Decisions that rest on 0043's once-ever clause: 0038, 0057, 0079, 0102.
- Tackletron: `docs/voice.md:25` ("Silence the zone, escape and fight lines when Show Chat Alerts is off").
- Recipe Vacuum: `AGENTS.md`, "Quiet" ("all turned off by Show Chat Alerts").
- Bindarang, Buffulator and Omniadjustor have no Show Chat Alerts row.

## Versions

- Kit `c9fd3b0`; Recipe Vacuum `3c3e89d`; Bindarang `7a19fcc`; Buffulator `ab781c0`; Omniadjustor `4d3c9ce`; Tackletron `8555eee`.

## Tests

- Review, against the table of lines once it exists.

## Reopen

- A required line is said so often that players ask to turn it off.

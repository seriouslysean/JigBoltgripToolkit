# 0110. A plain notice names its addon inside the sentence

- Date: 2026-12-09
- Status: accepted; open whether every notice must name its addon, and where the name comes from
- Scope: all modules
- Kind: product choice
- Amends: rules.md, "Delivery"

## Context

A product choice, 2026-12-09. Plain notices that name an addon do it in several forms, among others (kit `c9fd3b0`, Buffulator `ab781c0`):

- Inside the sentence, from `module.title`: the kit's newer-save notice (`Work.lua`, "Saved data is from a newer version of %s; it was left unchanged.").
- As a step of a path: the kit's `Work.lua` ("Find it in Options, then %s, %s, %s.").
- As a "Title:" prefix: the kit's missing-binding warning (`Work.lua`, `module.title .. ": no key binding ..."`) and help header (`JigBoltgripToolkit.lua`).
- Typed into the locale string: Buffulator's full-macros notice ("...Jig Boltgrip's Toolkit, Buffulator.").

## Decision

A plain notice that names its addon names it inside the sentence.

## Reasons

- Inside the sentence reads as the game's own system text (decision 0091); a prefix does not.

## Rejected

- A "Title:" prefix: the game's system lines carry none.

## Open questions

- Must every notice name its addon, or only one that needs to?
- Where the name comes from. Proposal: the module's title (`module.title`), never typed into the string and never the folder name, so one source keeps every notice right when a title changes and keeps the name out of the strings a translator sees.

## Follow-ups

- Buffulator: `Macro.lua`'s two notices ("%s macro created...", "%s is already in your macros.") name the macro (`MACRO_NAME = addonName`), not the addon; reword them or leave them out of this decision.
- The kit: the "Title:" prefixes in the missing-binding warning and the help header.
- Related text, not plain notices and not covered, to review against the open questions: binding names (Tackletron `Core.lua:27`, "Fish with %s"), option and command text (Buffulator `Settings.lua:8`; Sparklescope 6000 `Locales/enUS.lua:10`; Recipe Vacuum's "who use Recipe Vacuum"), window titles (Omniadjustor `Troubleshooting.lua:19` and `:30`; kit `JigBoltgripToolkit.lua:403`, `Work.lua:1093`; Recipe Vacuum `Finds.lua`).

## Versions

- Kit `c9fd3b0`; Recipe Vacuum `3c3e89d`; Buffulator `ab781c0`; Omniadjustor `4d3c9ce`; Tackletron `8555eee`; Sparklescope 6000 `c4f96f4`.

## Tests

- Review. No conformance check.

## Reopen

- A notice that must name an addon other than its own.

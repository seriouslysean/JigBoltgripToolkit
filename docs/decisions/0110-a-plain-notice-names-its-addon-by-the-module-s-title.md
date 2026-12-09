# 0110. A plain notice names its addon by the module's title

- Date: 2026-12-09
- Status: accepted
- Scope: all modules
- Kind: product choice
- Amends: rules.md, "Delivery"

## Context

A product choice, 2026-12-09. Across the kit and the six modules, player text names its addon in these forms (each module at its `HEAD`, the kit at `c9fd3b0`):

- The title inside the sentence, from `module.title`: the kit's newer-save notice, `Work.lua` ("Saved data is from a newer version of %s; it was left unchanged.").
- The title as a step of a path: the kit's `Work.lua` ("Find it in Options, then %s, %s, %s.").
- A "Title:" prefix before the sentence: the kit's help header (`JigBoltgripToolkit.lua`, `lib.title .. ": /boltgrip ..."`), its missing-binding warning (`Work.lua`, `module.title .. ": no key binding ..."`), Recipe Vacuum's copy window title (`Finds.lua`).
- A "%s commands:" header from the title: the kit's command help (`Work.lua`).
- The folder name through `%s` (`addonName`): Buffulator's `Macro.lua` ("%s macro created in General Macros...", "%s is already in your macros."), Tackletron's `Core.lua` (the binding name "Fish with %s").
- The title typed into the locale string: Buffulator ("...Jig Boltgrip's Toolkit, Buffulator."), Recipe Vacuum and Sparklescope 6000 option text ("who use Recipe Vacuum", "Sparklescope 6000 did not know yet").
- No name: Recipe Vacuum's trainer-read notices, in a working-build block.

## Decision

- A plain notice names its addon inside the sentence, from the module's title (`module.title`).
- Never type the title into the string, and never use the folder name (`addonName`).

## Reasons

- The title is the name the player sees in the AddOns list and on the options page; a folder name can differ from it ("Sparklescope6000").
- One source for the name keeps every notice right when a title changes, and keeps it out of the strings a translator sees.
- Inside the sentence reads as the game's own system text (decision 0091); a "Title:" prefix does not.

## Rejected

- A "Title:" prefix: the game's system lines carry none.

## Follow-ups

- Buffulator: `Macro.lua`'s two notices format the folder name; the full-macros notice types the title.
- Tackletron: `Core.lua`'s binding name formats the folder name.
- Recipe Vacuum and Sparklescope 6000: option text types the title.
- The kit: its "Title:" prefixes, in help and the missing-binding warning, are not notices of a module; review them under this decision.

## Tests

- Review. No conformance check yet.

## Reopen

- A notice that must name an addon other than its own.

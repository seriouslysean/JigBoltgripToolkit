# 0109. A chat line is required or flavor

- Date: 2026-12-09
- Status: accepted; the table of lines follows
- Scope: all modules
- Kind: product choice
- Amends: 0043; options.md, "Order and grouping", 7; rules.md, Part 4, "Quiet"

## Context

A product choice, 2026-12-09. Three texts set when a chat line can be turned off, and they differ:

- Decision 0043: "A chat line that repeats gets one Announce checkbox, on by default; a once-ever line needs none."
- `docs/options.md`, "Order and grouping", 7: "A repeating chat line gets one checkbox, "Show Chat Alerts" (...), on by default, in its feature's section. A once-ever line needs none."
- `docs/rules.md`, Part 4, "Quiet": "It speaks only when it did something the player wants to know: one line, which can be turned off."

None says what happens to a line the player must see, such as a save that cannot be read.

## Decision

- Every chat line, voiced or plain, is required or flavor.
- A required line always speaks: no checkbox turns it off.
- A flavor line can be turned off, by the module's Show Chat Alerts checkbox, on by default.
- Which a line is gets settled per line with the owner. The table of lines follows this decision.
- A fault said at load is required: a save that cannot be read, a save from a newer version.
- Where 0043, options.md "Order and grouping" 7, or Part 4 "Quiet" differ from this, this decision stands. The switch follows the kind of line, not whether it repeats.

## Reasons

- A line the player must act on cannot depend on a checkbox the player turned off for another reason.
- Flavor is the device's voice, and a player who wants quiet chat turns it all off at once.

## Rejected

- The switch by repetition alone (0043): a required line that repeats would be silenced with the flavor.
- A checkbox per line: no setting for a taste few will change (Part 4, "Does one job").

## Tests

- Review, against the table of lines once it exists.

## Reopen

- A required line is said so often that players ask to turn it off.

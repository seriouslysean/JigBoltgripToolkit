# 0129. Assume the game knows

- Date: 2026-12-16
- Status: accepted
- Scope: all modules
- Kind: process

## Context

Bindarang ranked consumables with built-in lists, such as the First Aid skill each bandage needs. The game describes each item's type, stats and requirements, so the lists stood in for data the game may already give. Rule 8, "Work from data", says to ask the game first. It does not say how hard to look before deciding the game cannot answer.

## Decision

Rule 2 of the ethos, after rule 1: "Assume the game knows, and try every way to ask it before shipping a list." Before a module ships a list, it names every client call that could answer the question, from the client's API documentation, and tries each one in a working build. Reading text the game shows, such as a tooltip, comes next and needs the owner's approval. A shipped list comes last, with the tries in its decision record.

## Reasons

- A list goes stale when the game changes, and the game's own answer does not.
- A list hands the player knowledge the game would have shown them (rule 1).
- Rule 8 says to ask first, and this sets how hard to look.

## Rejected

- A bullet under rule 8. It sets how every module starts on a gap, so it sits in the top tier.

## Versions

- Kit `docs/rules.md`, this commit. Ethos rules 2 to 15 became 3 to 16, and their references moved with them. References PR 83 missed are fixed here.

## Tests

- Review only (rules.md, "Review checks every rule").

## Reopen if

- The client's API documentation stops listing its calls, so a full list of routes cannot be made.

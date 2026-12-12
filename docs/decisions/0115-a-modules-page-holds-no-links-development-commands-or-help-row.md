# 0115. A module's page holds no Links, development commands or help row

- Date: 2026-12-11
- Status: accepted, not checked in game
- Scope: all modules
- Kind: options pages

## Context

The kit added three things to every module's page after its own sections. A Links section, with a button for each address in the TOC. A Working Build section in a working build, with a button for each development command. A "/<command> help" row under Commands. Seen on Recipe Vacuum's page in game, the links did not belong in the addons menu and the working build buttons were hard to press.

## Decision

- A module's page has no Links section. The links do not move to the toolkit page.
- A module's page has no Working Build section. Development commands are typed in chat.
- The toolkit page keeps Working Log and Once-Only Lines.
- Commands has no row for help. Typing the command still works.

## Reasons

- A row never shows a slash command (0029). The help row's label was one.
- An address is on the addon's project page, where a player looks for it.
- On the Deck a typed command needs the on-screen keyboard. That cost was put to the choice and accepted.

## Rejected

- Links on the toolkit page.
- Development commands as buttons on the toolkit page.

## Versions

- client 1.60.1
- kit MINOR 132

## Tests

- `tests/loadorder_spec.lua`, "a module's page gets its commands' rows, and no help row, development command or Links section". It fails on MINOR 131's `Work.lua`.
- Not tested in game.

## Reopen if

A test step cannot be reached from chat on the Deck.

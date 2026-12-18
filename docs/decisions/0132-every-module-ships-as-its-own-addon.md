# 0132. Every module ships as its own addon

- Date: 2026-12-16
- Status: accepted
- Scope: kit, every module
- Kind: scope

## Context

Some modules are large and some are a single small feature. The small ones could be gathered into one addon, either always loaded with a toggle for each feature or as load-on-demand parts loaded by command.

## Decision

Every module, large or small, is its own addon with the kit embedded. No bundle and no load-on-demand parts.

## Reasons

- The game names one addon for taint and blocked actions. Separate addons keep that name to one module. On 2026-12-16 the blame for a Deck controller block was settled only because the kit core's stack named the addon whose copy LibStub kept.
- A player turns one module off in the game's addon list, with nothing of the toolkit's in the way.
- The release work separate addons add is already the kit's: `tools/sync-modules.sh`, conformance and the shared Deck tools.
- Loading by command adds a step every session, typed on the Deck's on-screen keyboard.

## Rejected

- One bundle of small modules, each with a toggle. Every refusal reads as the bundle's, and features left off still load unless each is built to stay idle.
- Load-on-demand parts under one parent. Blame stays per part, but the player loads each by hand.

## Reopen if

- The release work for many small modules grows past what the kit's tools carry.

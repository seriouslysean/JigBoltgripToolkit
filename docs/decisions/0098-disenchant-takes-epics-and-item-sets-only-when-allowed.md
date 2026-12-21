# 0098. Disenchant takes epics and item sets only when allowed

- Date: 2026-11-28
- Status: accepted, options per character superseded by 0139
- Scope: Omniadjustor
- Kind: safety
- Supersedes: "no other gate yet" in 0002

## Context

Disenchanting can't be undone, and only equipment set items were refused. Item set pieces are often greens and blues that look like any other.

## Decision

- Two options per character, Disenchant Epics and Disenchant Item Sets, both off. An item they don't allow shows grey, and the use key does nothing. An epic in an item set needs both.
- Equipment set items and legendaries are never disenchanted, with no option.
- An item whose data has not loaded is refused, since its item set is unknown.
- Item sets are read from the game (`C_Item.GetItemInfo`, `setID`), never from the generated tables.

## Reasons

- A wrong press destroys the item, so the safe side is the default.
- The generated tables miss items: 11,159 of 19,080 weapon and armor rows have no `ItemSparse` row on build 1.60.1.71139 (Omniadjustor `docs/data.md`).

## Rejected

- An option for equipment sets: the player put those items there to keep them.
- Equipment sets only, as before: one press can destroy an epic or a set piece.

## Versions

- Omniadjustor `1ec3d59`

## Tests

- `tests/usekey_spec.lua`, "Disenchant". The epic, item set, equipment set and unloaded refusals each fail with their check removed.
- Not tested in game.

## Reopen if

- `setID` is empty for item set pieces on this client.

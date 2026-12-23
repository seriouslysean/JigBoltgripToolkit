# 0143. A look is marked though the character can't wear it

- Date: 2026-12-17
- Status: accepted, seen on the Steam Deck
- Scope: Transmogocle
- Kind: scope

## Context

`C_TransmogCollection.PlayerCanCollectSource` returns `hasItemData` and `canCollect`. A druid sold Training Sword of the Eagle (item 8178), for which `canCollect` was false, and the game added its look to the collection. 26 other items that druid can't use read as collected, and so did a mask only rogues wear (item 7997). Steam Deck, 2026-12-17.

## Decision

- Mark any look the account does not have, whoever is looking at the item.
- Read `hasItemData` and let `canCollect` decide nothing.

## Reasons

- `canCollect` was false for a look the game then taught, so it can't be what hides a mark. That any character learns any look this way is assumed from the looks above.
- Hiding the mark would let the player give away a look they could have had.

## Rejected

- No mark where `canCollect` is false: the sword above would have had none.

## Known gaps

- The sale shows that false does not always mean a look can't be learned. It does not show that it never does. An item nobody can collect, as Arclight Spanner (item 6219) may be, keeps a mark that never clears. A working build logs each such source type once.

## Versions

- Transmogocle `2c9710e`, its log of source types `17fe3f7`

## Reopen if

- The logged source types tell a look nobody can collect from one this character can't wear.

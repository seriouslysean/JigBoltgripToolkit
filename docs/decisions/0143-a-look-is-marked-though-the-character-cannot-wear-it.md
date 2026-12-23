# 0143. A look is marked though the character can't wear it

- Date: 2026-12-17
- Status: accepted, seen on the Steam Deck
- Scope: Transmogocle
- Kind: scope

## Context

`C_TransmogCollection.PlayerCanCollectSource` returns `hasItemData` and `canCollect`. A druid sold Training Sword of the Eagle (item 8178), for which `canCollect` was false, and the game added its look to the collection. Chat said so, and the look read as collected afterwards. 26 other items that druid can't use read as collected on the account, and so did a mask only rogues wear (item 7997), but which character learned those was not logged. Steam Deck, 2026-12-17.

## Decision

- Mark any look the account does not have, whoever is looking at the item.
- Read `hasItemData` and let `canCollect` decide nothing.

## Reasons

- Forever is taken to let any character unlock any look. The Deck showed it once, for a sword the druid can't use, sold to a vendor. No published guide found says otherwise or says it outright.
- `canCollect` was false for a look the game then taught, so it can't be what hides a mark.
- Hiding the mark would let the player give away a look they could have had.

## Rejected

- No mark where `canCollect` is false: the sword above would have had none.

## Known gaps

- The sale shows that false does not always mean a look can't be learned. It does not show that it never does. An item nobody can collect, as Arclight Spanner (item 6219) may be, keeps a mark that never clears. A working build logs each such source type once.
- Not yet seen: a look learned by disenchanting, or by a character of a class the item is locked against.

## Versions

- Transmogocle `2c9710e`, its log of source types `17fe3f7`

## Reopen if

- The game shows, in play, a look that no character can unlock. Hide no mark on the word of a call alone.

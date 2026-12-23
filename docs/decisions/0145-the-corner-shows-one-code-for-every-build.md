# 0145. The corner shows one code for every build

- Date: 2026-12-23
- Status: accepted, not checked in game
- Scope: kit, every module's working build
- Kind: process

## Context

Working builds wrote every addon's short name, commit and copy second along the top of the screen. With ten addons the line covered 78% of the Steam Deck's width and ran under the buff icons. A screenshot still has to name the builds it shows.

## Decision

- Show one code in the bottom-left corner, the kit's MINOR and four characters made from every working build's version (`jbg160.1e41`).
- Write the code beside the full list once a session, in every working log.
- Print the same list in chat with `/boltgrip builds`.

## Reasons

- The code is the same length for any number of addons.
- The session line of each log already names its addon's commit, so the list can be made again if the `builds` line is gone.
- The bottom-left corner was empty in ten Steam Deck and six Mac screenshots. Tooltips and bags open at the bottom right on the Mac.

## Rejected

- Four characters of each commit: 41% of the width with ten addons, more with each new one, and some commits share their first four.
- Nothing on screen, matched by the screenshot's time: it fails once the picture loses its time.

## Known gaps

- Two sets of builds can share a code, about one pair in 65,536. The screenshot's time tells them apart.

## Versions

- Kit MINOR 160
- client 1.60.1 (71619)

## Tests

- `tests/loadorder_spec.lua`: the code is in every working log beside the list, changes with one copy, and does not change with the load order.
- Not seen in game: the code clear of the experience bar and the action bars.

## Reopen if

- Something of the game's opens in the bottom-left corner.

# 0120. The Deck keeps each save until it is pulled

- Date: 2026-12-12
- Status: accepted
- Scope: the kit's tools
- Kind: tooling

## Context

A module's log holds its newest 20,000 lines, and the game overwrites the file at each reload and logout. One module logged about 18,500 lines in a day. Enough saves between two pulls lose lines.

## Decision

- The Deck copies every working build's saved file after each save, compressed, into one folder. It keeps the newest 200.
- Its own systemd starts the copy when the folder of saved variables changes. The script waits 5 seconds, copies, and ends. Nothing stays running.
- It copies again when the game wrote during the copy. It copies nothing with under 5 GB free.
- `tools/deck-pull.sh` collects the copies in its one login and adds their lines oldest first. It deletes nothing on the Deck.

## Reasons

- No line depends on the Mac being on or in reach.
- `systemd.path` is the system's own way to act on a changed file.
- It runs at the lowest CPU priority, with idle disk priority.

## Rejected

- The Deck sending each save to the Mac: it needs a key on the Deck that opens the Mac, and the copy on the Deck already keeps every line.
- A timer, or a program that watches all the time: battery spent with nothing to copy.
- A larger log in the game: every load and save gets slower.

## Known gap

- A save replaced within 5 seconds by the next is not copied. The next holds its lines, up to the 20,000.
- The copies hold character names. The folder is the Deck user's own (mode 700).
- `taint.log` and the screenshots are copied only by the pull.

## Tests

- `tests/deckpull_spec.lua`: three saves that share no line are all collected, an older save adds nothing, a save is copied once, and the count and free-space limits hold.
- On the Deck, 2026-12-12: three saves within two minutes of play were each copied, and one pull added all their lines with no gap.

## Reopen if

- The copy shows up in a play session's frame times.

# 0153. The Mac keeps every save

- Date: 2026-12-27
- Status: accepted
- Scope: the kit's tools
- Kind: tooling
- Builds on: 0120, on the Deck's copies

## Context

The game writes an addon's saved file only at logout and reload, and replaces the last one. A log in it holds its newest 20 sessions, up to 2 MB. The Mac's own backups run every hour and every six hours, and the hourly ones are thinned to one a day. The Mac's logs show 8 sessions in a day at most, so no line is known to be lost there. A test day on the Deck had 91 between two of the six-hour runs, and the lines of 71 would have been.

## Decision

- `tools/deck-keep.sh mac install` has the Mac's launchd run the Deck's copy script when an account's folder of saved variables changes. It also runs once at login.
- Each account has its own folder of copies, under `~/.local/share/jig-boltgrip-toolkit/mac/saves`. None is ever deleted.
- It copies the files that hold a toolkit log, as on the Deck, and nothing with under 5 GB free.

## Reasons

- One script does both, so a fix to the copy reaches both.
- The game renames the old file and writes a new one, so the folder itself changes, which is what `WatchPaths` sees.
- Twelve addons' files are 115 KB compressed. The busiest test day seen would add 10 MB.

## Rejected

- Only the new log lines, as `tools/deck-pull.sh` keeps them: whole files also keep each addon's settings and data as they were.
- `fswatch`: a program that stays running, for the same event.
- A timer.

## Known gaps

- Apple's `launchd.plist` page says `WatchPaths` can miss a change. The next save brings the lines, up to the 20 sessions.
- A save replaced within 5 seconds by the next is not copied. Accounts are copied one after another, so each one adds 5 seconds to that.
- An account used for the first time is watched after the next `mac install`.
- The copies hold character names. The folder is the user's own (mode 700).
- The readers for the Deck's logs don't read these copies.

## Tests

- `tests/deckpull_spec.lua`: two accounts are kept apart, three saves give three copies, the job watches each account and no clock, and removing it leaves the copies.
- On the Mac, 2026-12-27, with a copy of the real saves and the job's own command, but not loaded: both accounts were copied in 21 s at 0.5 s of processor time, and a second run with nothing new made no copy.

## Reopen if

- The folder passes 1 GB.

# 0150. A working build takes pictures itself

- Date: 2026-12-25
- Status: accepted, amended 2026-12-26
- Scope: kit, every module's working build
- Kind: log
- Builds on: 0135, on the three log levels

## Context

A log says what an addon did and not how it looked, so most steps of a test run asked for a screenshot by hand. On the Steam Deck that is two buttons at the right moment, and a fault is often gone before they are pressed.

## Decision

- A working build takes a screenshot when it writes a Lua error, a blocked action or a refused interface action to its log.
- A module lists which log line shows each open test step (`ns.toolkit:PictureWhen`), and the picture is taken as that line is written, once a session, with the step's id as its reason.
- There is one every 10 seconds at most and 20 a session, for all the addons together, and none in a fight.
- A beta and a release take none.
- Each picture writes a line with its reason and what it cost in milliseconds. The `screenshot` line beside it has the file's name.

## Reasons

- `Screenshot` takes no arguments and carries no restriction in Blizzard's documentation (`ClientDocumentation.lua:95`, build 71619).
- [Memoria](https://www.curseforge.com/wow/addons/memoria) and [Multishot](https://www.curseforge.com/wow/addons/multishot) take screenshots by themselves at level-ups, achievements and boss kills.
- The Deck's copy script already fetches the game's `Screenshots` folder.

## Amended 2026-12-26

- The first eight pictures on the Steam Deck took from 7 ms less than a usual frame to 20 ms more, and three were over the 10 ms this record set for another look (kit MINOR 163, build 71619).
- Pictures stay as they are. None is taken in a fight, a session takes 20 at most, and no player's build takes one.
- The limit is now a hitch, 50 ms ([rules.md](../rules.md), "Performance"). An addon's own work passes 10 ms now and then too.

## Rejected

- A call in the module's code at each moment: the log already writes those moments, and a list in one place is cleared as steps pass.
- Pictures in a beta: they would fill a player's folder and show other players' names, which a player has not agreed to send.
- A picture for each line of the log: a long session writes thousands.

## Known gaps

- `frame_ms` is the longer of the two frames after the picture is asked for, so it counts everything else in that frame too. The picture's own share is not known.
- A picture can show other players' names. It stays on the machine that took it and the one that copies it.

## Versions

- Kit MINOR 163, `Work.lua`

## Tests

- `tests/loadorder_spec.lua`: an error, a block and a listed step each take a picture, one within 10 seconds of another and one in a fight do not, a step held back is taken the next time and only once, a session stops at 20, and a player's build takes none.

## Reopen if

- A picture holds up the Deck for a hitch (50 ms) beyond a usual frame.

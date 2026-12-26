# 0150. A working build takes pictures itself

- Date: 2026-12-25
- Status: accepted, not checked in game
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

## Rejected

- A call in the module's code at each moment: the log already writes those moments, and a list in one place is cleared as steps pass.
- Pictures in a beta: they would fill a player's folder and show other players' names, which a player has not agreed to send.
- A picture for each line of the log: a long session writes thousands.

## Known gaps

- What a picture costs on the Deck is not measured. The limits stand until `frame_ms` says.
- A picture can show other players' names. It stays on the machine that took it and the one that copies it.

## Versions

- Kit MINOR 163, `Work.lua`

## Tests

- `tests/loadorder_spec.lua`: an error, a block and a listed step each take a picture, one within 10 seconds of another and one in a fight do not, a step held back is taken the next time and only once, a session stops at 20, and a player's build takes none.

## Reopen if

- A picture holds up the Deck for longer than a slow frame (10 ms) beyond a usual one.

# 0069. Buffulator's need frame is one line under the portrait

- Date: 2026-11-27
- Status: accepted, check in game pending
- Scope: Buffulator
- Kind: look

## Context

The need frame, shown only while someone needs a buff of yours and you are out of combat, was two lines under the portrait: your buff's icon and the player's name, then the buff's name, or "Buffed you" when that player had just buffed you. A pet was considered, and a slimmer one-line form that still shows both who to buff and with what, and who just buffed you and with what, the second going away after a while, was wanted.

## Decision

One line under the portrait, below whatever Blizzard stacks there (pet frame, class bars, totems in `PlayerBottomManagedFrameContainer`): your buff's icon, the player's name in class color, then how many others in reach wait, as in "Testa +2". When that player buffed you, a small return arrow sits on the icon's corner, for 2 minutes at most. The frame still shows only when there is a buff to give.

## Reasons

- The pet frame does not cover it: `PetFrame` inherits `PlayerBottomManagedFrameTemplate` and sits in the portrait's managed container (`Blizzard_UnitFrame/Mainline/PetFrame.xml`, Gethe/wow-ui-source `forever`), and the frame anchors below that container whenever it is shown and taller than empty.
- The arrow says that this player buffed you, without a second row that would show when nothing needs a press.
- One line is half the old height; the icon already names the buff to give, so the buff's name line carried little.

## Rejected

- Above the action bar, on the Buff Next button only (no tooltip hover on a gamepad), or a position the player moves (no Edit Mode for addons without a third-party library; a kit-wide job).
- Two stacked rows, one for the buff to give and one for the buff received: shows more often and is two lines tall.
- One row that switches to the incoming buff for a few seconds: hides the next player while it shows.
- The buff to give only, with nothing for incoming buffs.
- The incoming buff's own icon beside yours. Two icons do not say which one you cast.

## Versions

- Buffulator after kit MINOR 82: `NeedFrame.lua`; `Thanks.lua` keeps the incoming buff's spell in `ns.buffedBy`.
- The return arrow in place of the incoming buff's icon, 2026-12-12, Buffulator `09eacc9`.
- The count after the name, 2026-12-13, Buffulator `c9c94af`.

## Tests

- `tests/behavior_spec.lua`, "counts after the name the others in reach who wait". It fails with the count removed.
- In game: Buffulator `docs/client-notes.md` checks 11 and 20.

## Reopen if

The arrow or the count cannot be read on the Deck's screen.

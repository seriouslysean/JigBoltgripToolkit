# 0138. A mark is a texture on Blizzard's button

- Date: 2026-12-21
- Status: accepted, bags and loot seen on the Steam Deck
- Scope: every module that marks an item button
- Kind: keys and marks

## Context

Since 0037 a mark is the module's own frame over the button. Such a frame needs a hook for each time its button hides, clips, scales or fades, and a toplevel window draws over it at any level (Mac, 2026-12-18).

## Decision

- Draw a mark as a texture the item button makes, `button:CreateTexture`, in its `OVERLAY` layer.
- Use the module's own frame, on `UIParent`, only where a texture can't do the job, such as a mark that takes a click or shows a cooldown. Record it in the module's `docs/design.md`, "Departs from Blizzard".
- Never make a mark's frame with a Blizzard parent.
- Write no field on the button. Keep the mark in a weak table keyed by the button.

## Reasons

- This is Blizzard's form for an item overlay (`Blizzard_ItemButton`, `IconOverlay`).
- Smart navigation hooks `CreateFrame`, not `CreateTexture` (`Blizzard_GamepadSmartNavigation/SmartNavigation.lua`).
- A texture hides, clips, scales, fades and layers with its button.

## Rejected

- The module's own frame for every mark (0037).

## Versions

- Transmogocle `f290993`
- client 1.60.1 (71542)

## Tests

- Steam Deck, clean d-pad: the loot window (Transmogocle `227fe36`, 2026-12-18) and the bags (`a036037`, 2026-12-19).

## Known gap

- The merchant, quest rewards, mail and auction house are not seen in game.

## Reopen if

- A mark drawn as a texture on a button causes a blocked action.

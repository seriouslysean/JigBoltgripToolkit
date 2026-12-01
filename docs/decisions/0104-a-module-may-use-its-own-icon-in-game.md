# 0104. A module may use its own icon in game

- Date: 2026-11-30
- Status: accepted; checks in game pending
- Scope: all modules
- Kind: product choice

## Context

The standards kept the in-game icon to one of Blizzard's own, and the logo to the project page. A product choice, 2026-11-30: a module's own mark in the AddOns list is the common form, and installed addons set `IconTexture` to their own `.tga`, `.blp` and `.png` textures. The game reads the field in two places, both in Blizzard's source: the AddOns list (`Blizzard_AddOnList/AddonList.lua`, `IconTexture` then `IconAtlas`, drawn at 20x20) and the addon menu (`Blizzard_Minimap/Mainline/AddonCompartment.lua`, drawn at 16x16).

## Decision

- `IconTexture` is one of Blizzard's icons or the module's own texture, `Interface\AddOns\<Module>\Art\Icon`, made from its logo.
- The texture ships with the addon and exists as a `.tga`, `.blp` or `.png`; conformance checks both, reading `.pkgmeta`'s ignore list for the second.
- It is the module's own drawing, cropped and scaled, never generated or redrawn (the logo rule).
- It has to read at 16 and 20 pixels, judged in game.

## Reasons

- Where players look for an addon, its own mark finds it faster than a stock icon shared by many.
- The field is the game's own, and a texture in the addon's folder needs no code.

## Rejected

- Keep Blizzard's icons only: the logo would never show where the addon is used.
- Draw the icon fresh or generate it: it would not be the module's own drawing.

## Known gaps

- Conformance cannot judge how the icon reads at 16 and 20 pixels, or that the texture is 64x64: the first is for the eye in game, the second is not read.
- Every module re-copies `tests/conformance.lua` to take the relaxed check.

## Reopen

- An icon that cannot be made to read at 16 pixels from the logo's ink.

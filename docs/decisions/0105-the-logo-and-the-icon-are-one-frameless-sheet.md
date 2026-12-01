# 0105. The logo and the icon are one frameless sheet

- Date: 2026-12-01
- Status: accepted; seen in game on a Mac (build 71139), Steam Deck pending
- Scope: all modules
- Kind: product choice, with a measured reason

## Context

Decision 0104 let a module ship its own icon, made from its logo, and the first one was the whole logo scaled to 64 x 64: white lines on blue inside a white hand-drawn frame that ran to the picture's edge. In the AddOns list it sat a pixel off beside the game's own icons.

The game draws `IconTexture` whole, in a 20 x 20 box inline in the addon's title, trimming nothing (`Blizzard_AddOnList/AddonList.lua`, `CreateSimpleTextureMarkup(iconTexture, 20, 20)`), so the picture's own edge is all that places it. Measured on 2026-12-01, build 71139, from captures on a Mac and a Steam Deck, pixel by pixel:

| Icon | Result beside the game's icons |
|---|---|
| Frame to the edge, no margin | one pixel larger: its bright edge started a pixel left of theirs |
| Frame, 8% clear margin (64 px) | level side to side, two pixels short top to bottom |
| Frame, 5% clear margin (128 px) | one pixel smaller each side |
| Frame, 3% clear margin, frame evened | one pixel larger each side |
| Frame thickened to about 1.2 screen px | left 1.5 px, right 1.0 px |

The frame is about half a screen pixel wide at that size and bright, and the box does not sit on the pixel grid, so a sub-pixel shift moves the visible edge a whole pixel. The game's own icons have a dark border about a pixel wide, where the same shift does not show. The custom icons of other addons installed on the same client leave a clear margin of 3 to 5% (measured from their files) and none is opaque to its edge.

## Decision

- The logo has no frame. It is a sheet of blueprint paper: the drawing and the grid on Prussian blue, cut to a shared hand-cut shape (`tools/logo/punch.png`), clear around it, with a faint shadow just inside the sheet's edge.
- The logo and the icon are one picture at three sizes, written together by `tools/logo/logo.py`: `logo-1200.png`, `logo.png` (400 px) and `Icon.tga` (128 x 128). They always match.
- The grid stops at the drawing's outline: the drawing's whole shape, every part of it, is filled with the sheet's blue. The grid's upright lines sit at even spacing: the pen's own strokes, moved, none added.
- A drawing sits with room at the sheet's edge.
- Conformance reads a module's own `.tga`: 128 x 128, uncompressed, 32-bit, clear at its corners.

## Reasons

- A dark edge is the only one that sits level at 20 px on every screen; the measurements above are four tries at tuning a bright one.
- One picture for the page and the game means a module's mark is the same wherever it is seen, and one command rebuilds all of it.
- The shared punch gives every module the same edge, as the shared grid gives the same paper.
- A filled shape separates from its ground: a closed region with a plain inside is read as the object, and lines of the ground crossing the hatching compete with it, most of all at 20 px where only the outline survives. These are the standard findings on figure and ground and on icon simplicity, taken as reasoning here and not checked against the papers for this record; the choice was made by eye from the two built side by side.

## Rejected

- Tuning the frame's margin: three margins gave one pixel large, one small, one large.
- Thickening the frame: its sides still differed by half a pixel, and it was no longer the pen's line.
- A plain ruled band in place of the frame: not the hand-drawn mark.
- The grid through the drawing at full strength, at half and at a quarter; the grid hidden only where an outline closed inside the cropped square, which left some parts of a gadget gridded and others not; copied grid lines to fill a gap: each was built and looked at.
- Keeping a framed logo for the page and a frameless icon for the game: the two would not match.

## Known gaps

- Seen in the AddOns list on a Mac; not yet on the Steam Deck, nor in the addon menu on either.
- A `.png` or `.blp` icon of a module's own is not read by conformance.
- The fill needs a closed outline: a drawing open by more than 6 px lets the grid into its shape, and nothing checks for that but the eye.
- 0104 says the texture is 64 x 64 and that its size is not read: this decision replaces both.

## Reopen

- A screen where the sheet's edge reads a pixel off beside the game's icons.
- A drawing that cannot keep room at the sheet's edge and still read at 20 px.

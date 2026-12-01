# Logos

A module's logo is its own ink drawing set on the toolkit's blueprint: white lines on a sheet of Prussian blue paper with a hand-drawn grid, clear around the sheet's hand-cut edge. It is for the project page (CurseForge, GitHub), and the in-game icon is the same picture, smaller ("In-game icon" below). It has to be decent, not perfect, and it does not have to pass for a game icon.

## What is fixed

- Two colours: the field is Prussian blue `#003153`, the pigment a real blueprint is made of, and the lines are near-white `#eef4ff`. The lines measure 12.2:1 against the field (WCAG contrast).
- The grid is a tint between the two, 31% of the way from field to line, and stops at the drawing's outline: the drawing's whole shape is filled with the field, every part of it, so the gadget reads as one solid thing on the sheet and its hatching is the only thing inside it. The shape is everything the blank paper round the drawing cannot reach, with pen gaps up to 6 px closed (`PEN_GAP` in `logo.py`); an outline left open wider than that lets the paper in and the grid shows there, and the cure is to close the line in the ink. The grid's lines are the pen's own strokes; its six upright lines were moved to even spacing (172 px apart, from gaps of 122 to 227 as drawn), none added or copied. It is texture: it fades below 64 px by design.
- The sheet has no frame. Its edge is the punch's, hand-cut, with a faint shadow just inside it so it reads as paper; around it the picture is clear.
- Every line is the pen's. The tool draws nothing and thickens nothing; the one thing it adds is the faint shadow inside the sheet's edge. Tilt is chosen for each drawing: a gadget whose parts have a right way up (a canister that stands upright) keeps the lean it was drawn with, and one that is free to lean (a float) takes the lean that reads best, with `--tilt`.
- The grid and the punch are shared parts, `tools/logo/grid.png` and `tools/logo/punch.png`, so every module's logo matches: the grid lifted once from one ink drawing, the punch the sheet's shape, cut by hand (white is kept, black is cleared).

## Steps

1. Draw the gadget in black ink, about as large as a palm, with a bold outline. Blank paper is best; ruled paper works with step 4. One object, posed on a diagonal, reads best in a square.
2. Photograph it straight on, in even light, with nothing dark crossing the drawing.
3. Run the tool. It needs `uv`, which fetches what the script names at its top.

   ```sh
   uv run tools/logo/logo.py photo.jpg out/
   ```

   It writes `out/logo.png` (400 px, the size CurseForge takes), `out/logo-1200.png`, `out/logo-ink.png`, the cleaned drawing, and `out/Icon.tga`, the in-game icon.
4. Clean up only as far as the photo needs, and look at `logo-ink.png` after each change:
   - `--region L T R B` when the page holds more than the drawing (another sketch, a spiral binding, a hand): the part of the photo to read, in its pixels.
   - `--ruled` on ruled paper. It removes thin, long, level strokes, so check that no stroke of the drawing went with them.
   - `--erase X0 X1 Y`, once for each stub a ruled line left where the drawing crossed it: only the thin strokes within 6 px of `Y`, from `X0` to `X1`, in pixels of the cleaned drawing. A small mark such as a rivet is kept; a sliver the height of a line is dropped.
5. Turn the drawing with `--tilt DEG`, clockwise, only where a different lean reads better, then choose the square with `--crop CX CY SIDE`, in pixels of the cleaned and tilted drawing. The default fits the whole drawing with a little room. A tighter square that lets the drawing run off the sheet fills the logo better; keep the part that says what the gadget is inside it, and leave it room at the sheet's edge: a corner that nearly touches the edge reads as cut (Recipe Vacuum's device was moved left for this).
6. Look at the 400 px logo, and at 64 and 36 px. The outline should still read; fine hatching turning to a mid-tone is expected. Check that no grid shows inside the gadget: where it does, its outline is open there.
7. Keep three files in the module's `docs/`: `logo.png`, `logo-1200.png` and `logo-ink.png`, and ship the fourth, `Icon.tga`, as `Art/Icon.tga`. Record the options used in the commit message and under "Built so far", so the logo can be rebuilt.
8. To re-crop or rebuild later, without the photo:

   ```sh
   uv run tools/logo/logo.py docs/logo-ink.png out/ --ink --tilt DEG --crop CX CY SIDE
   ```

## In-game icon

A module may use its own icon in the AddOns list and the addon menu (standards.md, "Repository"). The tool writes it with the logo, as `Icon.tga`; ship it as `Art/Icon.tga`.

- The icon is the logo, scaled once, evenly, to 128 x 128: the same sheet, edge and shadow, an uncompressed 32-bit TGA. The two always match, because one picture makes both.
- Why the sheet has no frame: the game draws the TOC's `IconTexture` whole, in a 20 x 20 box inline in the title, trimming nothing (`Blizzard_AddOnList/AddonList.lua`, `CreateSimpleTextureMarkup(iconTexture, 20, 20)`), so where the picture's edge falls is all that places it. The logo once had a white hand-drawn frame at its edge, about half a screen pixel wide at that size. Measured (build 71139, 2026-12-01, a Mac and a Steam Deck): edge to edge it read one pixel larger than the game's own icons beside it; inset by 5% one pixel smaller; by 3% one larger again; and its left and right sides differed by half a pixel, because the box does not sit on the pixel grid. A dark edge hides that shift, as the game's own icons' dark borders do; a bright hairline cannot.
- The clear surround is the icon's margin, about 3% a side. The custom icons of other addons leave 3 to 5% (measured from their files on the same client), and none is opaque edge to edge.
- The shadow reaches 30 px of the 1200 in from the sheet's edge and is 22% dark at the edge, falling off to nothing (`SHADOW_REACH`, `SHADOW_DEPTH` in `logo.py`). It is faint by design and close to invisible at 20 px.
- Judge it in the game, beside the game's own icons, in the AddOns list and the addon menu; the client reads a changed picture only after a full restart.
- Enforced by: conformance reads a module's own `.tga`: 128 x 128, uncompressed, 32-bit, clear at its four corners. How it reads at 20 px is for the eye.

## Built so far

| Module | Options |
|---|---|
| Recipe Vacuum | `--ink --crop 560.5 994.5 1156` on its `docs/logo-ink.png`: the device sits left of centre, so its far corner has room at the sheet's right edge |
| Tackletron | `--ink --tilt -45 --crop 422 570 1447` on its `docs/logo-ink.png`: the float stands upright, centred, at 80% of the square |

## A new grid or punch

Draw eight to ten grid lines each way, running past the square. The grid is a 1200 px mask, white where the ink is. The punch is a 1200 px mask of the sheet: white inside, black outside, its edge cut by hand a little inside the square so the clear surround is about 3% a side. Replacing either changes every logo and icon built afterwards; rebuild each module's from its `logo-ink.png`.

#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "scipy"]
# ///
"""Make a module's logo from an ink drawing: white lines on a sheet of blueprint paper with the toolkit's hand-drawn grid.

    uv run tools/logo/logo.py DRAWING OUT_DIR [--ink] [--region L T R B] [--ruled] [--erase X0 X1 Y]... [--tilt DEG] [--crop CX CY SIDE] [--open X Y]...

DRAWING is a photo of black ink on paper, or with --ink an already clean image (black lines on white). --region keeps
one part of the photo, in its pixels, where the page holds more than the drawing. --ruled removes a notebook's ruled
lines: thin, long, level strokes go, so check the result. --erase clears what is left of one, the thin strokes only in
a band 6 px either side of Y from X0 to X1, in pixels of the cleaned drawing. --tilt turns the drawing clockwise, for
a gadget that reads better at another lean. --crop takes the square to keep, its centre and side in pixels of the
cleaned and tilted drawing; the default fits the whole drawing. --open
names a point in a gap the gadget really has, such as a buckle's opening, in the same pixels as --crop, and the grid
shows through that gap. The steps are in docs/assets.md. Writes OUT_DIR/logo.png
(400 px, the size CurseForge takes), logo-1200.png, logo-ink.png, the cleaned drawing, which --ink reads back, so
a logo can be rebuilt or re-cropped without the photo, and Icon.tga, the in-game icon. Nothing is drawn or thickened:
every line is the pen's.

grid.png and punch.png beside this file are the shared parts, 1200 px masks. The grid was lifted from one ink drawing;
the punch is the sheet's shape, cut by hand: the paper is kept inside it and clear outside. The field is Prussian
blue, the pigment of a real blueprint; the grid is a tint of the two colours and stops at the drawing's outline: the drawing's whole shape is filled with the field,
but for the gaps --open names.

The logo and the icon are one picture at three sizes: the paper alone, with a faint shadow just inside its edge. A
bright frame at the edge was dropped: at the 20 px the game draws an icon it is half a pixel wide and lands a pixel
large or small by screen, where the paper's dark edge does not (docs/assets.md, "In-game icon").
"""
import argparse
import pathlib
import struct

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as ndi

HERE = pathlib.Path(__file__).parent
SIZE, SMALL = 1200, 400
FIELD, LINE = np.array([0, 49, 83.0]), np.array([238, 244, 255.0])  # #003153, #eef4ff
GRID_TINT = 0.31  # how far the grid sits from the field toward the line colour
PEN_GAP = 6  # an outline's break this small, in pixels of the drawing, is still closed
INK_BELOW = 0.42  # a pixel this dark against the paper around it is ink
MIN_STROKE = 2500  # a mark with this much ink is always kept, in pixels
SPECK, SLIVER = 150, 14  # a smaller mark is kept with this much ink and this much height: a rivet, not a line's stub
ERASE_REACH = 6  # an --erase band reaches this far above and below its line, in pixels
FIT = 1.10  # the default crop: the drawing's longer side with this much room
ICON = 128  # the icon's side, in pixels
SHADOW_REACH, SHADOW_DEPTH = 30, 0.22  # the paper's edge shadow: how far in it reaches, of 1200 px, and how dark at the edge


def disk(radius):
    y, x = np.ogrid[-radius : radius + 1, -radius : radius + 1]
    return x * x + y * y <= radius * radius


def clean(photo, ruled, region):
    """The drawing's ink as 0..1 paper brightness, cut to its bounds."""
    grey = np.asarray(ImageOps.exif_transpose(photo).convert("L"), np.float32)
    paper = ndi.gaussian_filter(ndi.maximum_filter(grey, size=41), 40)  # evens out the photo's lighting
    ink = grey / np.maximum(paper, 1) < INK_BELOW
    if region:
        left, top, right, bottom = (int(edge) for edge in region)
        inside = np.zeros_like(ink)
        inside[top:bottom, left:right] = True
        ink &= inside
    if ruled:
        bold = ndi.binary_opening(ink, structure=disk(4))
        thin = ndi.binary_dilation(ink & ~bold, structure=np.ones((3, 1), bool))
        lines = ndi.binary_opening(thin, structure=np.ones((1, 55), bool))
        ink &= ~ndi.binary_dilation(lines, structure=np.ones((7, 5), bool)) | bold
    # Dust and what is left of a ruled line go: a small mark is kept only when it is taller than a line's sliver.
    labels, count = ndi.label(ndi.binary_dilation(ink, iterations=10))
    sizes = ndi.sum(ink, labels, range(1, count + 1))
    tall = [box[0].stop - box[0].start - 20 > SLIVER for box in ndi.find_objects(labels)]
    keep = [size > MIN_STROKE or (size > SPECK and high) for size, high in zip(sizes, tall)]
    ink &= np.isin(labels, 1 + np.nonzero(keep)[0])
    rows, cols = np.nonzero(ink)
    soft = 1 - ndi.gaussian_filter(ink.astype(np.float32), 0.8)
    return soft[rows.min() : rows.max() + 1, cols.min() : cols.max() + 1]


def erase(paper, bands):
    """Clear the thin strokes in each band: what a ruled line leaves where the drawing crossed it."""
    ink = paper < 0.5
    thin = ink & ~ndi.binary_opening(ink, structure=disk(4))
    for x0, x1, y in bands:
        band = np.zeros_like(ink)
        band[int(y) - ERASE_REACH : int(y) + ERASE_REACH + 1, int(x0) : int(x1)] = True
        paper[ndi.binary_dilation(thin & band, iterations=1) & band] = 1.0
    return paper


def tilt(paper, degrees):
    """The drawing turned clockwise, cut to its new bounds."""
    turned = Image.fromarray((paper * 255).astype(np.uint8)).rotate(-degrees, resample=Image.BICUBIC, expand=True, fillcolor=255)
    turned = np.asarray(turned, np.float32) / 255
    rows, cols = np.nonzero(turned < 0.5)
    return turned[rows.min() : rows.max() + 1, cols.min() : cols.max() + 1]


def square(paper, cx, cy, side):
    """A square of the drawing, padded with paper where it runs past the edge."""
    height, width = paper.shape
    padded = np.ones((height + 2 * side, width + 2 * side), np.float32)
    padded[side : side + height, side : side + width] = paper
    left, top = int(cx - side / 2) + side, int(cy - side / 2) + side
    cut = Image.fromarray((padded[top : top + side, left : left + side] * 255).astype(np.uint8))
    return 1 - np.asarray(cut.resize((SIZE, SIZE), Image.LANCZOS), np.float32) / 255


def silhouette(paper):
    """The drawing's whole shape, as paper: black wherever the blank paper round the drawing cannot reach."""
    ink = paper < 0.5
    blank, _ = ndi.label(~np.pad(ndi.binary_dilation(ink, iterations=PEN_GAP), 1, constant_values=False))
    inside = ~(blank == blank[0, 0])[1:-1, 1:-1]
    inside = ndi.binary_fill_holes(ndi.binary_erosion(inside, iterations=PEN_GAP) | ink)
    return 1 - inside.astype(np.float32)


def opened(body, paper, holes):
    """The shape with the openings the points name cut out of it, so the sheet shows through them."""
    ink = ndi.binary_dilation(paper < 0.5, iterations=PEN_GAP)
    blank, _ = ndi.label(~ink)
    for x, y in holes:
        name = blank[int(y), int(x)]
        assert name, f"{x:.0f},{y:.0f} is on a line, not in an opening"
        gap = ndi.binary_dilation(blank == name, iterations=PEN_GAP) & (paper >= 0.5)
        print(f"opening at {x:.0f},{y:.0f}: {gap.mean():.1%} of the drawing")
        body = np.maximum(body, gap)
    return body


def compose(lines, body):
    grid = np.asarray(Image.open(HERE / "grid.png"), np.float32) / 255
    body = ndi.gaussian_filter(np.clip(body, 0, 1), 1.5)
    tint = FIELD + (LINE - FIELD) * GRID_TINT
    image = FIELD + (tint - FIELD) * (grid * (1 - body))[..., None]
    image += (LINE - image) * np.clip(lines, 0, 1)[..., None]
    return sheet(image)


def sheet(image):
    """The picture as a sheet of paper: SIZE px RGBA, clear outside the punch, a faint shadow inside its edge."""
    paper = np.asarray(Image.open(HERE / "punch.png").convert("L"), np.float32) / 255
    inside = ndi.distance_transform_edt(paper > 0.5)
    shade = 1 - SHADOW_DEPTH * np.clip(1 - inside / SHADOW_REACH, 0, 1) ** 2
    return np.dstack([image * shade[..., None], paper * 255]).astype(np.uint8)


def scaled(rgba, side):
    """Box averaging of colour weighted by cover, so the clear surround tints nothing at the paper's edge."""
    cover = rgba[..., 3].astype(np.float32) / 255
    colour = rgba[..., :3].astype(np.float32) * cover[..., None]
    edges = [int(round(index * SIZE / side)) for index in range(side + 1)]
    rows = np.add.reduceat(np.add.reduceat(colour, edges[:-1], axis=0), edges[:-1], axis=1)
    kept = np.add.reduceat(np.add.reduceat(cover, edges[:-1], axis=0), edges[:-1], axis=1)
    cells = np.outer(np.diff(edges), np.diff(edges))
    rgb = np.where(kept[..., None] > 0, rows / np.maximum(kept, 1e-6)[..., None], 0)
    return np.dstack([rgb, np.clip(kept / cells * 255, 0, 255)]).astype(np.uint8)


def save_tga(rgba, path):
    """An uncompressed 32-bit TGA, rows from the bottom up, as the game's own tools write one."""
    height, width = rgba.shape[:2]
    header = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0]) + struct.pack("<HH", width, height) + bytes([32, 8])
    path.write_bytes(header + rgba[::-1, :, [2, 1, 0, 3]].tobytes() + bytes(8) + b"TRUEVISION-XFILE.\x00")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("drawing", type=pathlib.Path)
    parser.add_argument("out", type=pathlib.Path)
    parser.add_argument("--ink", action="store_true", help="the drawing is already clean: black lines on white")
    parser.add_argument("--region", type=float, nargs=4, metavar=("L", "T", "R", "B"), help="the part of the photo to read")
    parser.add_argument("--ruled", action="store_true", help="remove a notebook's ruled lines from a photo")
    parser.add_argument("--erase", type=float, nargs=3, action="append", default=[], metavar=("X0", "X1", "Y"))
    parser.add_argument("--tilt", type=float, default=0, metavar="DEG", help="turn the drawing clockwise")
    parser.add_argument("--crop", type=float, nargs=3, metavar=("CX", "CY", "SIDE"))
    parser.add_argument("--open", type=float, nargs=2, action="append", default=[], metavar=("X", "Y"))
    args = parser.parse_args()

    source = Image.open(args.drawing)
    if args.ink:
        paper = np.asarray(source.convert("L"), np.float32) / 255
    else:
        paper = clean(source, args.ruled, args.region)
    paper = erase(paper.copy(), args.erase)
    placed = tilt(paper, args.tilt) if args.tilt else paper
    height, width = placed.shape
    cx, cy, side = args.crop or (width / 2, height / 2, max(width, height) * FIT)
    logo = compose(square(placed, cx, cy, int(side)), square(opened(silhouette(placed), placed, args.open), cx, cy, int(side)))

    args.out.mkdir(parents=True, exist_ok=True)
    Image.fromarray(logo, "RGBA").save(args.out / "logo-1200.png", optimize=True)
    Image.fromarray(scaled(logo, SMALL), "RGBA").save(args.out / "logo.png", optimize=True)
    Image.fromarray((paper * 255).astype(np.uint8)).save(args.out / "logo-ink.png", optimize=True)
    save_tga(scaled(logo, ICON), args.out / "Icon.tga")
    print(f"drawing {width}x{height}, crop centre {cx:.0f},{cy:.0f} side {int(side)}")


if __name__ == "__main__":
    main()

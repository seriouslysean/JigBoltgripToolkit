#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "scipy"]
# ///
"""Make a module's logo from an ink drawing: white lines on blueprint blue, over the toolkit's hand-drawn grid and frame.

    uv run tools/logo/logo.py DRAWING OUT_DIR [--ink] [--ruled] [--crop CX CY SIDE]

DRAWING is a photo of black ink on paper, or with --ink an already clean image (black lines on white). --ruled removes a
notebook's ruled lines from a photo: thin, long, level strokes go, so check the result. --crop takes the square to keep,
its centre and side in pixels of the cleaned drawing; the default fits the whole drawing. Writes OUT_DIR/logo.png
(400 px, the size CurseForge takes), logo-1200.png and logo-ink.png, the cleaned drawing, which --ink reads back, so
a logo can be rebuilt or re-cropped without the photo. Nothing is drawn, thickened or rotated: every line is the pen's.

grid.png and frame.png beside this file are the shared parts, 1200 px masks lifted from one ink drawing. The field is
Prussian blue, the pigment of a real blueprint; the grid is a tint of the two colours, hidden behind the drawing.
"""
import argparse
import pathlib

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as ndi

HERE = pathlib.Path(__file__).parent
SIZE, SMALL = 1200, 400
FIELD, LINE = np.array([0, 49, 83.0]), np.array([238, 244, 255.0])  # #003153, #eef4ff
GRID_TINT = 0.31  # how far the grid sits from the field toward the line colour
INK_BELOW = 0.42  # a pixel this dark against the paper around it is ink
MIN_STROKE = 2500  # smaller specks are dust, in pixels
FIT = 1.10  # the default crop: the drawing's longer side with this much room


def disk(radius):
    y, x = np.ogrid[-radius : radius + 1, -radius : radius + 1]
    return x * x + y * y <= radius * radius


def clean(photo, ruled):
    """The drawing's ink as 0..1 paper brightness, cut to its bounds."""
    grey = np.asarray(ImageOps.exif_transpose(photo).convert("L"), np.float32)
    paper = ndi.gaussian_filter(ndi.maximum_filter(grey, size=41), 40)  # evens out the photo's lighting
    ink = grey / np.maximum(paper, 1) < INK_BELOW
    if ruled:
        bold = ndi.binary_opening(ink, structure=disk(4))
        thin = ndi.binary_dilation(ink & ~bold, structure=np.ones((3, 1), bool))
        lines = ndi.binary_opening(thin, structure=np.ones((1, 55), bool))
        ink &= ~ndi.binary_dilation(lines, structure=np.ones((7, 5), bool)) | bold
    labels, count = ndi.label(ndi.binary_dilation(ink, iterations=10))
    sizes = ndi.sum(ink, labels, range(1, count + 1))
    ink &= np.isin(labels, 1 + np.nonzero(sizes > MIN_STROKE)[0])
    rows, cols = np.nonzero(ink)
    soft = 1 - ndi.gaussian_filter(ink.astype(np.float32), 0.8)
    return soft[rows.min() : rows.max() + 1, cols.min() : cols.max() + 1]


def square(paper, cx, cy, side):
    """A square of the drawing, padded with paper where it runs past the edge."""
    height, width = paper.shape
    padded = np.ones((height + 2 * side, width + 2 * side), np.float32)
    padded[side : side + height, side : side + width] = paper
    left, top = int(cx - side / 2) + side, int(cy - side / 2) + side
    cut = Image.fromarray((padded[top : top + side, left : left + side] * 255).astype(np.uint8))
    return 1 - np.asarray(cut.resize((SIZE, SIZE), Image.LANCZOS), np.float32) / 255


def compose(lines):
    grid = np.asarray(Image.open(HERE / "grid.png"), np.float32) / 255
    frame = np.asarray(Image.open(HERE / "frame.png"), np.float32) / 255
    body = ndi.binary_fill_holes(ndi.binary_closing(lines > 0.4, iterations=6))
    body = ndi.gaussian_filter(ndi.binary_dilation(body, iterations=5).astype(np.float32), 1.5)
    tint = FIELD + (LINE - FIELD) * GRID_TINT
    image = FIELD + (tint - FIELD) * (grid * (1 - body))[..., None]
    image += (LINE - image) * np.clip(np.maximum(lines, frame), 0, 1)[..., None]
    return Image.fromarray(image.astype(np.uint8))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("drawing", type=pathlib.Path)
    parser.add_argument("out", type=pathlib.Path)
    parser.add_argument("--ink", action="store_true", help="the drawing is already clean: black lines on white")
    parser.add_argument("--ruled", action="store_true", help="remove a notebook's ruled lines from a photo")
    parser.add_argument("--crop", type=float, nargs=3, metavar=("CX", "CY", "SIDE"))
    args = parser.parse_args()

    source = Image.open(args.drawing)
    paper = np.asarray(source.convert("L"), np.float32) / 255 if args.ink else clean(source, args.ruled)
    height, width = paper.shape
    cx, cy, side = args.crop or (width / 2, height / 2, max(width, height) * FIT)
    logo = compose(square(paper, cx, cy, int(side)))

    args.out.mkdir(parents=True, exist_ok=True)
    logo.save(args.out / "logo-1200.png", optimize=True)
    logo.resize((SMALL, SMALL), Image.LANCZOS).save(args.out / "logo.png", optimize=True)
    Image.fromarray((paper * 255).astype(np.uint8)).save(args.out / "logo-ink.png", optimize=True)
    print(f"drawing {width}x{height}, crop centre {cx:.0f},{cy:.0f} side {int(side)}")


if __name__ == "__main__":
    main()

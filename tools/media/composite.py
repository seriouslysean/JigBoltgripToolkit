#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Tile a module's page images into one picture for the top of its README.

    uv run tools/media/composite.py OUT_PNG IMAGE...

Lays the images, in the order given, in two columns on a clear sheet. Each image is scaled to the
column's width and keeps its shape; a row is as tall as its taller image, and the shorter one sits in the middle.
An image narrower than the column is refused, since scaling it up blurs it (docs/assets.md, "Page images").
"""
import sys
from PIL import Image

COLUMN, GAP = 800, 20

def main(out, files):
    shots = []
    for p in files:
        im = Image.open(p).convert("RGBA")
        if im.width < COLUMN:
            sys.exit(f"composite: {p} is {im.width} pixels wide; crop it at least {COLUMN} wide from the screenshot")
        shots.append(im.resize((COLUMN, round(im.height * COLUMN / im.width)), Image.LANCZOS))
    rows = [shots[i:i + 2] for i in range(0, len(shots), 2)]
    heights = [max(im.height for im in row) for row in rows]
    sheet = Image.new("RGBA", (COLUMN * 2 + GAP, sum(heights) + GAP * (len(rows) - 1)), (0, 0, 0, 0))
    y = 0
    for row, h in zip(rows, heights):
        x = 0 if len(row) == 2 else (sheet.width - COLUMN) // 2
        for im in row:
            sheet.alpha_composite(im, (x, y + (h - im.height) // 2))
            x += COLUMN + GAP
        y += h + GAP
    sheet.save(out, optimize=True)

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])

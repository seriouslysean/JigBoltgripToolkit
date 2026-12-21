#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Tile a module's page images into one picture for the top of its README.

    uv run tools/media/composite.py OUT_PNG IMAGE...

Lays the images, in the order given, two to a row, edge to edge with no gap and no bar: each row's images are scaled
to one height so together they fill the sheet's width, and a last odd one fills a row alone. The sheet is as wide as
it can be with no image scaled up, since scaling up blurs it. A crop under 800 pixels wide is refused: it is cut too
tight to show the module's part with what is around it (docs/assets.md, "Page images").
A sheet of 2 MB or more also gets a lossless WebP copy beside it, which the gallery takes.
"""
import os
import sys

from PIL import Image

NARROWEST = 800
GALLERY_LIMIT = 2 * 1000 * 1000  # CurseForge: "upload files smaller than 2 MB"


def main(out, files):
    shots = [Image.open(p).convert("RGBA") for p in files]
    if not shots:
        sys.exit(__doc__)
    for p, im in zip(files, shots):
        if im.width < NARROWEST:
            sys.exit(f"composite: {p} is {im.width} pixels wide; crop it at least {NARROWEST} wide from the screenshot")
    rows = [shots[i:i + 2] for i in range(0, len(shots), 2)]
    # A row W wide is W / sum(width/height) tall; no image may grow, so W is at most each image's height times that sum.
    width = min(int(im.height * sum(s.width / s.height for s in row)) for row in rows for im in row)
    placed = []
    for row in rows:
        ratios = [im.width / im.height for im in row]
        height = round(width / sum(ratios))
        widths = [round(r * height) for r in ratios]
        widths[-1] = width - sum(widths[:-1])  # rounding goes to the last, so the row meets both edges
        # A thin strip beside a tall image, under a narrower row, can leave one of them a sliver or nothing.
        for p, im, w in zip(files[2 * len(placed):], row, widths):
            if w < im.width / 4 or height < 1:
                sys.exit(f"composite: {p} would be shrunk to {w} pixels wide beside images of another shape; "
                         "crop the images closer to one shape or order them so like shapes share a row")
        placed.append([(im.resize((w, height), Image.LANCZOS), w) for im, w in zip(row, widths)])
    sheet = Image.new("RGBA", (width, sum(row[0][0].height for row in placed)), (0, 0, 0, 0))
    y = 0
    for row in placed:
        x = 0
        for im, w in row:
            sheet.alpha_composite(im, (x, y))
            x += w
        y += row[0][0].height
    sheet.save(out, optimize=True)
    if os.path.getsize(out) >= GALLERY_LIMIT:
        copy = os.path.splitext(out)[0] + ".webp"
        sheet.save(copy, lossless=True)
        print(f"composite: {out} is over CurseForge's 2 MB; upload {copy} to the gallery")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])

#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Cover a player's name in a page image with the texture beside it.

    uv run tools/media/cover.py IMAGE X0 Y0 X1 Y1 [X0 Y0 X1 Y1 ...]

Each box, in the image's own pixels (names.py prints them), is replaced by a same-size patch from just left of it,
else right, above or below: the first that fits in the image and touches no box, so one name is never copied over
another. The pixels are replaced, so nothing can be read back, as a blur could be. Every box is placed before any is
pasted; if one has no room, the image is left as it was. Look at the result.
"""
import sys

from PIL import Image


def overlaps(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def source(box, boxes, size):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    for sx, sy in ((x0 - w, y0), (x1, y0), (x0, y0 - h), (x0, y1)):
        patch = (sx, sy, sx + w, sy + h)
        if sx >= 0 and sy >= 0 and patch[2] <= size[0] and patch[3] <= size[1] and not any(
            overlaps(patch, b) for b in boxes
        ):
            return patch
    return None


def cover(path, boxes):
    """Covers every box or none; returns the boxes that had no room."""
    original = Image.open(path)
    original.load()
    image = original.convert("RGBA") if original.mode == "P" else original.copy()
    plan = [(box, source(box, boxes, image.size)) for box in boxes]
    stuck = [box for box, patch in plan if patch is None]
    if stuck:
        return stuck
    patches = [(box, image.crop(patch)) for box, patch in plan]
    for box, patch in patches:
        image.paste(patch, box[:2])
    extra = {"icc_profile": original.info["icc_profile"]} if "icc_profile" in original.info else {}
    if path.lower().endswith(".webp"):
        image.save(path, "WEBP", lossless=True, quality=100, method=6, **extra)
    else:
        image.save(path, optimize=True, **extra)
    return []


def main(path, numbers):
    if not numbers or len(numbers) % 4:
        sys.exit(__doc__)
    stuck = cover(path, [tuple(numbers[i:i + 4]) for i in range(0, len(numbers), 4)])
    if stuck:
        sys.exit(f"cover: no clear patch beside {stuck} in {path}; nothing changed")


if __name__ == "__main__":
    main(sys.argv[1], [int(n) for n in sys.argv[2:]])

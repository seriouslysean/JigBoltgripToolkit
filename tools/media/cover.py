#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Cover a player's name in a page image with the texture beside it.

    uv run tools/media/cover.py IMAGE X0 Y0 X1 Y1 [X0 Y0 X1 Y1 ...]

Each box, in the image's own pixels (names.py prints them), is replaced by a same-size patch from just left
of it, or right where the left runs out. The pixels are replaced, so nothing can be read back, as a blur could be.
Pad a box by a pixel or two, then look at the result.
"""
import sys

from PIL import Image


def cover(path, boxes):
    image = Image.open(path)
    for x0, y0, x1, y1 in boxes:
        width = x1 - x0
        source = x0 - width if x0 - width >= 0 else x1
        if source + width > image.width:
            sys.exit(f"cover: no room beside {x0} {y0} {x1} {y1} for a patch {width} wide")
        image.paste(image.crop((source, y0, source + width, y1)), (x0, y0))
    image.save(path, optimize=True)


def main(path, numbers):
    if not numbers or len(numbers) % 4:
        sys.exit(__doc__)
    cover(path, [numbers[i:i + 4] for i in range(0, len(numbers), 4)])


if __name__ == "__main__":
    main(sys.argv[1], [int(n) for n in sys.argv[2:]])

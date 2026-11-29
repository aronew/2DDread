"""Cut a small fix-up painting down to the cells it is meant to fix, as an RGBA patch that
the game layers over the existing paintings (list it after them in the layout's PAINTS).

    python3 tools/rooms/patch_cells.py PAINTING GUIDE_JSON LAYOUT_GD OUT.png "i,j i,j ..."

Keeps the listed cells, the plain-floor cells around them (8 neighbours, so the new stone
blends into the old), and a strip below each listed cell where SOL painted its cliff face
into the lava; feathered edges. Props, columns and braziers around them keep the old
painting's art. Made for the Phlegethon gap fixes (docs/paint_guides/phl_fix_*).
"""
import json
import re
import sys

from PIL import Image, ImageDraw, ImageFilter

paint, guide, layout, out, cells_s = sys.argv[1:6]
src = open(layout).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
a, b, c, d, tx, ty = json.load(open(guide))["world_to_image"]
cells = [tuple(int(v) for v in s.split(",")) for s in cells_s.split()]
im = Image.open(paint).convert("RGB")
if im.size != (1536, 1024):
    im = im.resize((1536, 1024), Image.LANCZOS)


def P(i, j, drop=0.0):
    return (a * (i - j) * 128 + tx, d * (i + j) * 64 + ty + drop)


def ch(i, j):
    return rows[j][i] if 0 <= j < len(rows) and 0 <= i < len(rows[j]) else " "


mask = Image.new("L", im.size, 0)
dr = ImageDraw.Draw(mask)
keep = set(cells)
for i, j in cells:
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            if ch(i + di, j + dj) in ":.,wS":
                keep.add((i + di, j + dj))
for i, j in keep:
    dr.polygon([P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)], fill=255)
cliff = 0.7 * 128 * d   # the painted drop below a new stone cell's near edges
for i, j in cells:
    dr.polygon([P(i + 1, j), P(i + 1, j + 1), P(i, j + 1), P(i, j + 1, cliff), P(i + 1, j + 1, cliff), P(i + 1, j, cliff)], fill=255)
mask = mask.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(5))
rgba = im.convert("RGBA")
rgba.putalpha(mask)
rgba.save(out)
print(out, len(keep), "cells")

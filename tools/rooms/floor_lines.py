"""Line art for a floor-first paint guide: the floor's outline (thick) and its 2 m cells
(faint), drawn with the guide's camera, black on white. guide_lines.py traces a rendered
guide's edges, which on a floor-only guide is mostly tile seams; this draws only the shape.

    python3 tools/rooms/floor_lines.py GUIDE_JSON LAYOUT_GD OUT.png [GUIDE_PNG]

With GUIDE_PNG, also blacks out everything in that guide image that is not floor (a hidden
wall still leaves its floor tile; the guide must show only where you can walk), in place.
"""
import json
import re
import sys

from PIL import Image, ImageDraw

guide, layout, out = sys.argv[1:4]
src = open(layout).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
g = json.load(open(guide))
a, b, c, d, tx, ty = g["world_to_image"]
W, H = g.get("size", [1536, 1024]) if isinstance(g.get("size"), list) else (1536, 1024)
WALLS = set(" PWMOQIRKU=x|_")


def floor(i, j):
    return 0 <= j < len(rows) and 0 <= i < len(rows[j]) and rows[j][i] not in WALLS


def P(i, j):
    return (a * (i - j) * 128 + tx, d * (i + j) * 64 + ty)


S = 2   # drawn at 2x, then scaled down (smooth lines)
im = Image.new("L", (W * S, H * S), 255)
dr = ImageDraw.Draw(im)
PS = lambda i, j: tuple(v * S for v in P(i, j))
for j in range(len(rows)):
    for i in range(len(rows[j])):
        if floor(i, j):
            dr.polygon([PS(i, j), PS(i + 1, j), PS(i + 1, j + 1), PS(i, j + 1)], outline=200)
for j in range(len(rows) + 1):
    for i in range(max(len(r) for r in rows) + 1):
        if floor(i, j) != floor(i, j - 1):    # edge along i between rows j-1 and j
            dr.line([PS(i, j), PS(i + 1, j)], fill=0, width=5 * S)
        if floor(i, j) != floor(i - 1, j):    # edge along j between columns i-1 and i
            dr.line([PS(i, j), PS(i, j + 1)], fill=0, width=5 * S)
im.resize((W, H), Image.LANCZOS).save(out)
if len(sys.argv) > 4:
    mask = Image.new("L", (W * S, H * S), 0)
    mr = ImageDraw.Draw(mask)
    for j in range(len(rows)):
        for i in range(len(rows[j])):
            if floor(i, j):
                mr.polygon([PS(i, j), PS(i + 1, j), PS(i + 1, j + 1), PS(i, j + 1)], fill=255)
                # the floor's lip drops a little below its near edges on screen
                lip = 18 * S * d
                mr.polygon([PS(i + 1, j), PS(i + 1, j + 1), PS(i, j + 1),
                            (PS(i, j + 1)[0], PS(i, j + 1)[1] + lip), (PS(i + 1, j + 1)[0], PS(i + 1, j + 1)[1] + lip),
                            (PS(i + 1, j)[0], PS(i + 1, j)[1] + lip)], fill=255)
    gim = Image.open(sys.argv[4]).convert("RGB")
    black = Image.new("RGB", gim.size, 0)
    black.paste(gim, (0, 0), mask.resize((W, H), Image.LANCZOS))
    black.save(sys.argv[4])
print(out)

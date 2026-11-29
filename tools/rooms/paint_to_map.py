"""Make part of a layout follow a painting (the reverse of a paint guide), for a painting
whose islands don't match the map (the Phlegethon's crossroads east wing, 2026-11-29).

    python3 tools/rooms/paint_to_map.py LAYOUT_GD GUIDE_JSON PAINTING "i0,j0,i1,j1 ..." [keep]

Inside the rectangles every cell becomes plain floor ':' where the painting shows island
stone at the cell's centre AND 0.8 cell further toward the camera (so a cliff face below
an island's edge doesn't count), else lava ' '. Cells holding S, X, e (nests) or C (chest)
are kept. Writes the layout back and prints the region before and after.
"""
import json
import re
import sys

import numpy as np
from PIL import Image

layout, guide, painting, rects = sys.argv[1:5]
src = open(layout).read()
m = re.search(r"const MAP := \[\n(.*?)\n\]", src, re.S)
rows = [list(r) for r in re.findall(r'^\t"(.*)",$', m.group(1), re.M)]
R0 = [tuple(int(v) for v in r.split(",")) for r in sys.argv[4].split()]
W = max([len(r) for r in rows] + [r[2] + 1 for r in R0])
for r in rows:
    r.extend(" " * (W - len(r)))
a, b, c, d, tx, ty = json.load(open(guide))["world_to_image"]
im = np.asarray(Image.open(painting).convert("RGB")).astype(int)
R = [tuple(int(v) for v in r.split(",")) for r in rects.split()]


def stone(ti, tj):
    x, y = (ti - tj) * 128.0, (ti + tj) * 64.0
    X, Y = int(a * x + tx), int(d * y + ty)
    if not (0 <= X < im.shape[1] and 0 <= Y < im.shape[0]):
        return False
    r, g, bb = im[Y, X]
    lava = r > 140 and r > g * 1.35 and r > bb * 1.8
    return not lava and max(r, g, bb) > 30


def show(tag):
    print(tag)
    for (i0, j0, i1, j1) in R:
        for j in range(j0, j1 + 1):
            print("%3d %s" % (j, "".join(rows[j][i0:i1 + 1])))


show("before")
for (i0, j0, i1, j1) in R:
    for j in range(j0, j1 + 1):
        for i in range(i0, i1 + 1):
            if rows[j][i] in "SXeC":
                continue
            ok = all(stone(i + dx, j + dy) and stone(i + dx + 0.8, j + dy + 0.8) for dx, dy in ((0.5, 0.5), (0.3, 0.3), (0.7, 0.7)))
            rows[j][i] = ":" if ok else " "
show("after")
new = "\n".join('\t"%s",' % "".join(r).rstrip() for r in rows)
open(layout, "w").write(src[:m.start()] + "const MAP := [\n" + new + "\n]" + src[m.end():])

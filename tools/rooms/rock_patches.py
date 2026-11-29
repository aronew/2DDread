"""Find walkable cells the Phlegethon's paintings show as lava (or don't cover), so the game
can lay black lava-rock floor over them and every path visibly connects (the owner's call,
2026-11-29: "just add black floor to have it connect").

    python3 tools/rooms/rock_patches.py LAYOUT_GD

Samples 9 points per walkable cell in whichever imported painting (the layout's PAINTS)
draws them; a cell is a patch when its middle, or at least 4 of the 9 points, are lava-orange or
unpainted (an island edge that only touches lava at a corner keeps its painted cliff). Writes the
list into the layout as `const ROCK := [...]` (LavaShore draws them).
"""
import json
import os
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
layout = sys.argv[1]
src = open(layout).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
paints = re.findall(r'"res://(assets/rooms/[^"]+)"', re.search(r"const PAINTS := \[(.*?)\]", src, re.S).group(1))
P = []
for p in paints:
    info = json.load(open(os.path.join(ROOT, p + ".json")))
    arr = np.asarray(Image.open(os.path.join(ROOT, p + ".png")).convert("RGBA")).astype(int)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    lava = ((r > 170) & (g < r * 0.8) & (r > b * 2.2)).astype(np.uint8) * 255
    # keep only big lava regions: an opening removes small orange things (gold plates,
    # brazier flames, embers) that would otherwise read as lava
    m = Image.fromarray(lava).filter(ImageFilter.MinFilter(17)).filter(ImageFilter.MaxFilter(21))
    P.append((info["world_to_image"], arr, np.asarray(m) > 128))
walk = lambda ch: ch not in " PWMIRKOQU=x|"
pts = [(fx, fy) for fx in (0.2, 0.5, 0.8) for fy in (0.2, 0.5, 0.8)]
cells = []
for j, row in enumerate(rows):
    for i, ch in enumerate(row):
        if ch not in ":.,wS":
            continue   # props, columns and braziers have their own painted art (and flames)
        nbad = 0
        centre_bad = False
        for fx, fy in pts:
            x, y = (i + fx - j - fy) * 128.0, (i + fx + j + fy) * 64.0
            px = None
            for (a, b, c, d, tx, ty), arr, lv in reversed(P):   # the game draws later paintings on top
                X, Y = int(a * x + tx), int(d * y + ty)
                if 0 <= X < arr.shape[1] and 0 <= Y < arr.shape[0] and arr[Y, X, 3] > 160:
                    px = lv[Y, X]
                    break
            if px is None or px:
                nbad += 1
                centre_bad = centre_bad or (fx, fy) == (0.5, 0.5)
        # mostly lava, or lava under the middle: an island edge that only touches lava at a
        # corner keeps its painted cliff
        if centre_bad or nbad >= 4:
            cells.append([i, j])
body = "const ROCK := [%s]" % ", ".join("Vector2i(%d, %d)" % (i, j) for i, j in cells)
note = "## Walkable cells the paintings show as lava or leave unpainted: LavaShore lays black lava rock\n## over them so every path visibly connects (tools/rooms/rock_patches.py writes this list).\n"
if "const ROCK := [" in src:
    src = re.sub(r"const ROCK := \[.*?\]", lambda m: body, src, flags=re.S)
else:
    src = src.replace("const ROOMS := [", note + body + "\n\nconst ROOMS := [", 1)
open(layout, "w").write(src)
print(len(cells), "rock patches")

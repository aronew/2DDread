"""List where the layout and the imported Phlegethon paintings disagree: walkable cells the
paintings show as lava, and lone floor cells painted as a dark pit.

    python3 tools/rooms/lava_mismatch.py LAYOUT_GD [--fix CARVE_JSON]

--fix: walkable cells painted as lava become lava in the layout, one by one, as long as
every walkable cell stays reachable from S (rims of islands); the rest (causeways the
paintings left out) are written to CARVE_JSON for own_clip.py, which cuts the paintings
away there so the kit's stone path shows.
"""
import json
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
src = open(sys.argv[1]).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
paints = re.findall(r'"res://(assets/rooms/[^"]+)"', re.search(r"const PAINTS := \[(.*?)\]", src, re.S).group(1))
P = []
for p in paints:
    info = json.load(open(os.path.join(ROOT, p + ".json")))
    P.append((info["world_to_image"], np.asarray(Image.open(os.path.join(ROOT, p + ".png")).convert("RGBA")).astype(int)))


def sample(i, j):
    """Votes over 5 points of the cell from whichever painting draws them: lava / stone / dark."""
    v = {"lava": 0, "stone": 0, "dark": 0, "none": 0}
    for ti, tj in ((i + .5, j + .5), (i + .25, j + .3), (i + .75, j + .7), (i + .3, j + .75), (i + .7, j + .25)):
        x, y = (ti - tj) * 128.0, (ti + tj) * 64.0
        got = None
        for (a, b, c, d, tx, ty), arr in P:
            X, Y = int(a * x + tx), int(d * y + ty)
            if 0 <= X < arr.shape[1] and 0 <= Y < arr.shape[0] and arr[Y, X, 3] > 128:
                got = arr[Y, X]
                break
        if got is None:
            v["none"] += 1
            continue
        r, g, b = got[0], got[1], got[2]
        if r > 140 and r > g * 1.35 and r > b * 1.8:
            v["lava"] += 1
        elif max(r, g, b) < 34:
            v["dark"] += 1
        else:
            v["stone"] += 1
    return v


bad = []
for j, row in enumerate(rows):
    for i, ch in enumerate(row):
        if ch in ":.,w":
            v = sample(i, j)
            if v["lava"] >= 3:
                bad.append(("lava", i, j))
            elif v["dark"] >= 4:
                bad.append(("pit", i, j))
for kind in ("lava", "pit"):
    cells = [(i, j) for k, i, j in bad if k == kind]
    print(kind, len(cells), cells)


if "--fix" in sys.argv:
    out = sys.argv[sys.argv.index("--fix") + 1]
    grid = [list(r) for r in rows]
    W = max(len(r) for r in grid)
    for r in grid:
        r.extend(" " * (W - len(r)))
    walk = lambda ch: ch not in " PWMIRKOQU=x|"
    get = lambda i, j: grid[j][i] if 0 <= j < len(grid) and 0 <= i < W else " "

    def reach_ok():
        s0 = [(i, j) for j, r in enumerate(grid) for i, ch in enumerate(r) if ch == "S"][0]
        seen, st = {s0}, [s0]
        while st:
            i, j = st.pop()
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (i + di, j + dj)
                if n not in seen and walk(get(*n)):
                    seen.add(n)
                    st.append(n)
        return len(seen) == sum(1 for r in grid for ch in r if walk(ch))

    carve = []
    for kind, i, j in bad:
        if kind != "lava":
            continue
        old = grid[j][i]
        grid[j][i] = " "
        if not reach_ok():
            grid[j][i] = old
            carve.append([i, j])
    new = "\n".join('\t"%s",' % "".join(r).rstrip() for r in grid)
    m = re.search(r"const MAP := \[\n(.*?)\n\]", src, re.S)
    open(sys.argv[1], "w").write(src[:m.start()] + "const MAP := [\n" + new + "\n]" + src[m.end():])
    json.dump(carve, open(out, "w"))
    print("made %d rim cells lava; %d causeway cells to carve:" % (len([b for b in bad if b[0] == "lava"]) - len(carve), len(carve)), carve)

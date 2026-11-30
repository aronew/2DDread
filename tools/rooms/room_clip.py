"""Share an enclosed, floor-first level (Cocytus) between overlapping room paintings that
paint their own walls: every walkable cell is drawn by the painting of the room that owns
it, and each painting keeps its walls with their height, but never paints a wall over
another room's floor higher than the game's own wall stands there (so an actor on that
floor is never seen walking over a painted wall).

    python3 tools/rooms/room_clip.py LAYOUT_GD SPEC_JSON OUT_DIR [SCALE]

SCALE (default 1): output at SCALE x the guide's size (the generator paints at 2048 px or
more, the guides are 1536 px), with OUT_DIR/NAME_guide.json, the guide's camera scaled to
match, to import with.

SPEC_JSON: {"name": {"painting": PATH, "guide": GUIDE_JSON, "own": "i0,j0,i1,j1 ...",
            "fit": [scale, dx, dy] (optional, guide px, as overlay_lines.py takes)}, ...}
* Walkable cells belong to the painting whose `own` rectangles hold them (nearest guide
  centre on a tie).
* Wall cells (the layout's walls and every empty cell touching the floor, as ENCLOSE makes
  them) belong to the painting owning the floor in front of them (+i, +j: the room whose
  back wall it is), else the floor behind them (a near wall).
* A pixel is kept by painting N if its ground point is in a cell N owns; or if some point
  below it on screen, up to the wall's height, is in a wall cell N owns (6 m for the game's
  tall back walls, 3 m for others, 0 for near walls); or, when its ground point is not
  another room's floor, if some point up to MAX_H below it is in a cell N owns (tall painted
  walls and their tops rising over the void).
Writes OUT_DIR/NAME.png (RGBA, alpha = kept, feathered) for import_room_paint.py.
"""
import json
import os
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

HPX = 78.3837            # screen px per metre of height
MAX_H = 9.0              # metres: how tall painted walls may rise over the void
layout, spec_path, out_dir = sys.argv[1:4]
SCALE = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
spec = json.load(open(spec_path))
src = open(layout).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
OFF = 8
NI = max(len(r) for r in rows) + 2 * OFF
NJ = len(rows) + 2 * OFF
SOLID = set("PWMIRKOQU=x|")


def ch(i, j):
    return rows[j][i] if 0 <= j < len(rows) and 0 <= i < len(rows[j]) else " "


def walkable(i, j):
    c = ch(i, j)
    return c != " " and c not in SOLID


def floorish(i, j):   # in the game's floor_kind (walkable, or a column/prop standing on floor)
    c = ch(i, j)
    return c != " " and c not in "PWMIRKU=x|"


wall = {}
for j in range(-OFF, NJ - OFF):
    for i in range(-OFF, NI - OFF):
        if floorish(i, j) and ch(i, j) not in "OQ":
            continue
        if ch(i, j) in SOLID or any(walkable(i + a, j + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b):
            wall[(i, j)] = True


def back_wall(i, j):
    # dungeon._is_back_wall: nothing walkable within 4 cells behind, floor beside
    for a, b in ((-1, 0), (0, -1), (-1, -1)):
        for k in range(1, 5):
            if walkable(i + a * k, j + b * k):
                return False
    return any(walkable(i + a, j + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b)


def near_wall(i, j):
    if any(walkable(i + a, j + b) for a, b in ((1, 0), (0, 1), (1, 1))):
        return False
    return any(walkable(i + a, j + b) for a, b in ((-1, 0), (0, -1), (-1, -1)))


names = list(spec)
imgs, mats, centres, rects = {}, {}, {}, {}
for n in names:
    s = spec[n]
    g = json.load(open(s["guide"]))
    W, H = int(round(g["size"][0] * SCALE)), int(round(g["size"][1] * SCALE))
    g["size"] = [W, H]
    g["world_to_image"] = [v * SCALE for v in g["world_to_image"]]
    os.makedirs(out_dir, exist_ok=True)
    json.dump(g, open(os.path.join(out_dir, n + "_guide.json"), "w"), indent=1)
    im = Image.open(s["painting"]).convert("RGBA").resize((W, H), Image.LANCZOS)
    if "fit" in s:
        sc, dx, dy = s["fit"]
        dx, dy = dx * SCALE, dy * SCALE
        inv = 1.0 / sc
        im = im.transform((W, H), Image.AFFINE, (inv, 0, W / 2 * (1 - inv) - dx * inv, 0, inv, H / 2 * (1 - inv) - dy * inv),
                          Image.BICUBIC, fillcolor=(0, 0, 0, 0))
    imgs[n] = im
    mats[n] = g["world_to_image"]
    a, b, c, d, tx, ty = g["world_to_image"]
    x, y = (W / 2 - tx) / a, (H / 2 - ty) / d
    centres[n] = ((x / 128 + y / 64) / 2, (y / 64 - x / 128) / 2)
    rects[n] = [tuple(int(v) for v in r.split(",")) for r in s["own"].split()]

owner = {}
for j in range(-OFF, NJ - OFF):
    for i in range(-OFF, NI - OFF):
        if floorish(i, j) and (i, j) not in wall:
            cands = [n for n in names if any(r[0] <= i <= r[2] and r[1] <= j <= r[3] for r in rects[n])]
            if cands:
                owner[(i, j)] = min(cands, key=lambda n: (centres[n][0] - i) ** 2 + (centres[n][1] - j) ** 2)
unowned = [(i, j) for (i, j) in [(i, j) for j in range(len(rows)) for i in range(NI)] if walkable(i, j) and (i, j) not in owner]
wall_h = {}
for (i, j) in wall:
    front = [owner.get((i + a, j + b)) for a, b in ((1, 0), (0, 1), (1, 1))]
    front = [f for f in front if f]
    behind = [owner.get((i + a, j + b)) for a, b in ((-1, 0), (0, -1), (-1, -1), (1, -1), (-1, 1))]
    behind = [f for f in behind if f]
    if front or behind:
        owner[(i, j)] = (front or behind)[0]
    wall_h[(i, j)] = 0.0 if near_wall(i, j) else (6.0 if back_wall(i, j) else 3.0)

# grids over the padded map
own_idx = np.full((NJ, NI), -1, np.int16)
is_floor = np.zeros((NJ, NI), bool)
hgt = np.zeros((NJ, NI), np.float32)
for (i, j), n in owner.items():
    own_idx[j + OFF, i + OFF] = names.index(n)
for j in range(-OFF, NJ - OFF):
    for i in range(-OFF, NI - OFF):
        if walkable(i, j):
            is_floor[j + OFF, i + OFF] = True
        hgt[j + OFF, i + OFF] = wall_h.get((i, j), -1.0)

os.makedirs(out_dir, exist_ok=True)
for k, n in enumerate(names):
    im = imgs[n]
    w, h = im.size
    a, b, c, d, tx, ty = mats[n]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float64)
    wx = (xs - tx) / a

    def cell_at(t):
        wy = (ys + t - ty) / d
        ci = np.floor((wx / 128.0 + wy / 64.0) / 2.0).astype(int) + OFF
        cj = np.floor((wy / 64.0 - wx / 128.0) / 2.0).astype(int) + OFF
        ok = (ci >= 0) & (cj >= 0) & (ci < NI) & (cj < NJ)
        ci = np.where(ok, ci, 0)
        cj = np.where(ok, cj, 0)
        return ok, ci, cj

    ok0, ci0, cj0 = cell_at(0.0)
    o0 = np.where(ok0, own_idx[cj0, ci0], -1)
    other_floor = ok0 & is_floor[cj0, ci0] & (o0 != k)
    keep = o0 == k
    step = 4.0 * SCALE
    for t in np.arange(step, MAX_H * HPX * d + step, step):
        ok, ci, cj = cell_at(t)
        ot = np.where(ok, own_idx[cj, ci], -1) == k
        hm = hgt[cj, ci]
        wall_hit = ot & (hm >= 0) & (t <= hm * HPX * d + 2)
        keep |= wall_hit
        keep |= ot & ~other_floor
    # the painted black void, wherever it is (also enclosed by kept walls, where the
    # importer's border flood-fill can't reach it): big near-black regions, not ink lines
    rgb = np.asarray(im)[:, :, :3]
    dark = Image.fromarray(((rgb.max(-1) < 16) * 255).astype(np.uint8))
    k9 = int(9 * SCALE) | 1
    void = dark.filter(ImageFilter.MinFilter(k9)).filter(ImageFilter.MaxFilter(k9)).filter(ImageFilter.MaxFilter(3))
    keep &= np.asarray(void) < 128
    alpha = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.5 * SCALE))
    al = np.minimum(np.asarray(alpha), np.asarray(im)[:, :, 3])
    out = np.asarray(im).copy()
    out[:, :, 3] = al
    Image.fromarray(out).save(os.path.join(out_dir, n + ".png"))
    cnt = sum(1 for (i, j), o in owner.items() if o == n and walkable(i, j))
    print(n, "owns %d floor cells, keeps %.0f%% of the frame" % (cnt, 100.0 * (al > 128).mean()))
print("walkable cells no painting owns:", unowned[:40], len(unowned))

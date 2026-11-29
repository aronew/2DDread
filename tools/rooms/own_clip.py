"""Share a whole level between overlapping paintings that paint everything, lava included
(the owner's Phlegethon repaint, 2026-11-29): every spot is drawn by exactly one painting.

    python3 tools/rooms/own_clip.py LAYOUT_GD SPEC_JSON OUT_DIR [CARVE_JSON]

SPEC_JSON: {"name": {"painting": PATH (RGBA, alpha = picture coverage, e.g. from
fit_paint.py), "guide": GUIDE_JSON, "own": "i0,j0,i1,j1 ..."}, ...}
* Island cells (walkable in the layout) belong to the painting whose `own` rectangles hold
  them (the nearest guide centre if several do).
* Lava cells belong to the painting that owns the nearest island cell, among paintings whose
  picture covers that cell; a cell no painting covers stays unowned (the game's own lava).
* Each output pixel is kept if its ground point, or the ground point up to 3.5 m below it on
  screen, lies in a cell the painting owns, so tall things keep their painted height; the
  ownership edge is feathered over ~12 px so lava seams blend.
CARVE_JSON (from lava_mismatch.py --fix): walkable cells no painting shows as stone; no
painting keeps them, so the game's own stone tiles show there.
Writes OUT_DIR/NAME.png (RGBA) for import_room_paint.py (which keeps a painting's alpha).
"""
import json
import os
import re
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

HPX = 78.3837
layout, spec_path, out_dir = sys.argv[1:4]
spec = json.load(open(spec_path))
src = open(layout).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
NI = max(len(r) for r in rows) + 12
NJ = len(rows) + 12
OFF = 6  # cells of margin around the map (lava beyond it)
get = lambda i, j: rows[j][i] if 0 <= j < len(rows) and 0 <= i < len(rows[j]) else " "
walk = lambda ch: ch not in " PWMIRKOQU=x|"

names = list(spec)
imgs, mats, covers, centres, rects = {}, {}, {}, {}, {}
for n in names:
    s = spec[n]
    im = Image.open(s["painting"]).convert("RGBA")
    imgs[n] = im
    g = json.load(open(s["guide"]))
    mats[n] = g["world_to_image"]
    covers[n] = np.asarray(im)[:, :, 3]
    a, b, c, d, tx, ty = g["world_to_image"]
    w, h = im.size
    # the guide centre in tile coords
    x, y = (w / 2 - tx) / a, (h / 2 - ty) / d
    centres[n] = ((x / 128 + y / 64) / 2, (y / 64 - x / 128) / 2)
    rects[n] = [tuple(int(v) for v in r.split(",")) for r in s["own"].split()]


def covered(n, i, j):
    a, b, c, d, tx, ty = mats[n]
    X = a * (i + 0.5 - (j + 0.5)) * 128 + tx
    Y = d * (i + 0.5 + j + 0.5) * 64 + ty
    cv = covers[n]
    return 0 <= int(X) < cv.shape[1] and 0 <= int(Y) < cv.shape[0] and cv[int(Y), int(X)] > 20


carve = {tuple(c) for c in json.load(open(sys.argv[4]))} if len(sys.argv) > 4 else set()
owner = {}
q = deque()
for j in range(-OFF, NJ - OFF):
    for i in range(-OFF, NI - OFF):
        if (i, j) in carve:
            continue
        if walk(get(i, j)) and get(i, j) != " ":
            cands = [n for n in names if any(r[0] <= i <= r[2] and r[1] <= j <= r[3] for r in rects[n])]
            cands = [n for n in cands if covered(n, i, j)] or cands
            if cands:
                n = min(cands, key=lambda n: (centres[n][0] - i) ** 2 + (centres[n][1] - j) ** 2)
                owner[(i, j)] = n
                q.append((i, j))
# grow ownership over the lava (and walls/props cells) by BFS, only into covered cells
while q:
    i, j = q.popleft()
    n = owner[(i, j)]
    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        c = (i + di, j + dj)
        if c in owner or c in carve or not (-OFF <= c[0] < NI - OFF and -OFF <= c[1] < NJ - OFF):
            continue
        if covered(n, *c):
            owner[c] = n
            q.append(c)

# leftovers: lava cells no neighbouring owner's painting covers go to any painting that does
# (else the game's own lava shows through as a square)
for j in range(-OFF, NJ - OFF):
    for i in range(-OFF, NI - OFF):
        if (i, j) in owner or (i, j) in carve:
            continue
        cands = [n for n in names if covered(n, i, j)]
        if cands:
            owner[(i, j)] = min(cands, key=lambda n: (centres[n][0] - i) ** 2 + (centres[n][1] - j) ** 2)

os.makedirs(out_dir, exist_ok=True)
for n in names:
    im = imgs[n]
    w, h = im.size
    a, b, c, d, tx, ty = mats[n]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float64)
    wx = (xs - tx) / a
    keep = np.zeros((h, w), bool)
    own = np.zeros((NJ + 2 * OFF, NI + 2 * OFF), bool)
    isl = np.zeros_like(own)
    for (i, j), o in owner.items():
        if o == n:
            own[j + OFF, i + OFF] = True
            isl[j + OFF, i + OFF] = walk(get(i, j)) and get(i, j) != " " or get(i, j) in "OQ"
    for t, mask in ((0.0, own),) + tuple((t, isl) for t in np.arange(6.0, 3.5 * HPX * d + 6.0, 6.0)):
        wy = (ys + t - ty) / d
        ci = np.floor((wx / 128.0 + wy / 64.0) / 2.0).astype(int) + OFF
        cj = np.floor((wy / 64.0 - wx / 128.0) / 2.0).astype(int) + OFF
        ok = (ci >= 0) & (cj >= 0) & (ci < mask.shape[1]) & (cj < mask.shape[0])
        hit = np.zeros((h, w), bool)
        hit[ok] = mask[cj[ok], ci[ok]]
        keep |= hit
    alpha = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))
    al = np.minimum(np.asarray(alpha), np.asarray(im)[:, :, 3])
    out = np.asarray(im).copy()
    out[:, :, 3] = al
    Image.fromarray(out).save(os.path.join(out_dir, n + ".png"))
    print(n, "owns %d cells, keeps %.0f%% of the frame" % (int(own.sum()), 100.0 * (al > 128).mean()))
print("unowned cells inside the map:", sum(1 for j in range(len(rows)) for i in range(NI - 2 * OFF) if (i, j) not in owner))

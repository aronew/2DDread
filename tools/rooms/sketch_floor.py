"""Read the walkable floor off a grid-paper dungeon sketch (light squares inside inked
walls, like the owner's room sketches) and print it as layout MAP rows of ':' floor.

    python3 tools/rooms/sketch_floor.py SKETCH PITCH GX GY "x,y x,y ..." [--margin=N]
        [--open="i,j i,j ..."] [--overlay=OUT.png]

PITCH is the grid's square size in pixels and (GX, GY) the pixel position of any grid line
crossing; the x,y points are anywhere on the floor (the room labels). Floor is flood-filled
from them across light squares, never across an inked wall line; small holes (the red
labels and their digits) are filled, then the squares beside the floor that are mostly light
are added (the ones under the walls' ink line). --open adds cells by hand (doorways drawn
as thin lines in a wall), in output coordinates. Sketch x is map i, sketch y is map j.
--overlay draws the result over the sketch to check it.
"""
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw

args = [a for a in sys.argv[1:] if not a.startswith("--")]
opts = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
path, pitch, gx, gy, pts = args[0], float(args[1]), float(args[2]), float(args[3]), args[4]
margin = int(opts.get("margin", 2))
LIGHT_EDGE = float(opts.get("edge", 0.55))   # how light a square under a wall line must be to count as floor
im = Image.open(path).convert("RGB")
A = np.asarray(im).astype(int)
L = A.sum(2) / 3
red = (A[..., 0] > 200) & (A[..., 1] < 140)
X0 = gx - pitch * int(gx / pitch + 1)
Y0 = gy - pitch * int(gy / pitch + 1)
W = int((im.width - X0) / pitch)
H = int((im.height - Y0) / pitch)


def box(cx, cy):
    x0, y0 = X0 + cx * pitch, Y0 + cy * pitch
    return int(y0 + 2), int(y0 + pitch - 1), int(x0 + 2), int(x0 + pitch - 1)


light = np.zeros((H, W))
for y in range(H):
    for x in range(W):
        a, b, c, d = box(x, y)
        sub = L[a:b, c:d]
        if sub.size:
            light[y, x] = 1.0 if red[a:b, c:d].mean() > 0.2 else (sub > 200).mean()

m = np.zeros((H, W), bool)
q = deque()
for p in pts.split():
    px, py = (float(v) for v in p.split(","))
    s = (int((px - X0) / pitch), int((py - Y0) / pitch))
    m[s[1], s[0]] = True
    q.append(s)
while q:
    x, y = q.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if not (0 <= nx < W and 0 <= ny < H) or m[ny, nx] or light[ny, nx] <= 0.93:
            continue
        if dx:   # the edge between the two squares must not be an ink line
            ex = X0 + max(x, nx) * pitch
            seg = L[int(Y0 + y * pitch + 2):int(Y0 + y * pitch + pitch - 1), int(ex - 1):int(ex + 2)]
        else:
            ey = Y0 + max(y, ny) * pitch
            seg = L[int(ey - 1):int(ey + 2), int(X0 + x * pitch + 2):int(X0 + x * pitch + pitch - 1)]
        if (seg < 120).mean() > 0.5:
            continue
        m[ny, nx] = True
        q.append((nx, ny))

# fill small enclosed holes (labels, digits)
seen = np.zeros_like(m)
for y in range(H):
    for x in range(W):
        if m[y, x] or seen[y, x]:
            continue
        comp, edge, q = [], False, deque([(x, y)])
        seen[y, x] = True
        while q:
            cx, cy = q.popleft()
            comp.append((cx, cy))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = cx + dx, cy + dy
                if not (0 <= nx < W and 0 <= ny < H):
                    edge = True
                elif not m[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    q.append((nx, ny))
        if not edge and len(comp) <= 12:
            for cx, cy in comp:
                m[cy, cx] = True
# the squares under the walls' ink line: beside the floor and mostly light (the hatching
# outside a wall is dark, so this never leaks outside)
add = np.zeros_like(m)
for y in range(1, H - 1):
    for x in range(1, W - 1):
        if not m[y, x] and light[y, x] > LIGHT_EDGE and (m[y - 1, x] or m[y + 1, x] or m[y, x - 1] or m[y, x + 1]):
            add[y, x] = True
m |= add

ys, xs = np.where(m)
ox, oy = xs.min() - margin, ys.min() - margin
out = np.zeros((ys.max() - oy + 1 + margin, xs.max() - ox + 1 + margin), bool)
out[ys - oy, xs - ox] = True
for c in opts.get("open", "").split():
    i, j = (int(v) for v in c.split(","))
    out[j, i] = True
for j in range(out.shape[0]):
    print('\t"%s",' % "".join(":" if v else " " for v in out[j]).rstrip())
if "overlay" in opts:
    d = ImageDraw.Draw(im, "RGBA")
    for j in range(out.shape[0]):
        for i in range(out.shape[1]):
            if out[j, i]:
                x, y = X0 + (i + ox) * pitch, Y0 + (j + oy) * pitch
                d.rectangle([x + 2, y + 2, x + pitch - 2, y + pitch - 2], fill=(0, 120, 255, 90))
    im.resize((im.width * 2, im.height * 2)).save(opts["overlay"])

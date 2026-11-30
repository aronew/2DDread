"""Room-only line art and guide for a floor-first level (Cocytus): like floor_lines.py, but
only the walkable cells inside the room's own cell rectangles are drawn, so the image
generator sees one room and not the pieces of its neighbours that the frame also shows
(it tends to merge those into the room). Doorways out of the room stay open: an edge
between a drawn cell and a walkable cell outside the rectangles is left undrawn, and the
floor runs one cell on through it.

    python3 tools/rooms/room_lines.py GUIDE_JSON LAYOUT_GD "i0,j0,i1,j1 ..." OUT_LINES.png OUT_GUIDE.png [GUIDE_PNG]

OUT_GUIDE is the floor filled flat grey on black (or GUIDE_PNG masked to those cells).
"""
import json
import re
import sys

from PIL import Image, ImageDraw

guide, layout, rect_s, out_lines, out_guide = sys.argv[1:6]
src = open(layout).read()
rows = re.findall(r'^\t"(.*)",$', re.search(r"const MAP := \[(.*?)\n\]", src, re.S).group(1), re.M)
g = json.load(open(guide))
a, b, c, d, tx, ty = g["world_to_image"]
W, H = g["size"]
WALLS = set(" PWMOQIRKU=x|_")
rects = [tuple(int(v) for v in r.split(",")) for r in rect_s.split()]


def walk(i, j):
    return 0 <= j < len(rows) and 0 <= i < len(rows[j]) and rows[j][i] not in WALLS


def mine(i, j):
    return walk(i, j) and any(r[0] <= i <= r[2] and r[1] <= j <= r[3] for r in rects)


# the floor drawn: the room's cells, plus one cell through each doorway
stub = set()
for j in range(len(rows)):
    for i in range(len(rows[j])):
        if mine(i, j):
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if walk(i + di, j + dj) and not mine(i + di, j + dj):
                    stub.add((i + di, j + dj))
drawn = lambda i, j: mine(i, j) or (i, j) in stub

S = 2


def PS(i, j):
    return ((a * (i - j) * 128 + tx) * S, (d * (i + j) * 64 + ty) * S)


im = Image.new("L", (W * S, H * S), 255)
dr = ImageDraw.Draw(im)
NI = max(len(r) for r in rows) + 1
for j in range(len(rows)):
    for i in range(len(rows[j])):
        if drawn(i, j):
            dr.polygon([PS(i, j), PS(i + 1, j), PS(i + 1, j + 1), PS(i, j + 1)], outline=200)
for j in range(len(rows) + 1):
    for i in range(NI):
        for (p, q, e) in (((i, j), (i, j - 1), [PS(i, j), PS(i + 1, j)]), ((i, j), (i - 1, j), [PS(i, j), PS(i, j + 1)])):
            if drawn(*p) == drawn(*q):
                continue
            inside = p if drawn(*p) else q
            outside = q if drawn(*p) else p
            if inside in stub and walk(*outside):
                continue   # the stub's far end: the doorway carries on, open
            dr.line(e, fill=0, width=5 * S)
im.resize((W, H), Image.LANCZOS).save(out_lines)

mask = Image.new("L", (W * S, H * S), 0)
mr = ImageDraw.Draw(mask)
for j in range(len(rows)):
    for i in range(len(rows[j])):
        if drawn(i, j):
            mr.polygon([PS(i, j), PS(i + 1, j), PS(i + 1, j + 1), PS(i, j + 1)], fill=255)
mask = mask.resize((W, H), Image.LANCZOS)
if len(sys.argv) > 6:
    base = Image.open(sys.argv[6]).convert("RGB")
else:
    base = Image.new("RGB", (W, H), (120, 120, 112))
out = Image.new("RGB", (W, H), 0)
out.paste(base, (0, 0), mask)
out.save(out_guide)
print(out_lines, out_guide)

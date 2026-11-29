"""Fit a painting that paints its own walls (Cocytus) onto its floor guide when the image
generator scaled or shifted the room: fit_paint.py compares stone masks, which painted walls
spoil, so this compares the floor itself. The painted floor is told apart from its walls
and the black void by brightness and by sitting below a wall line: we use the guide's floor
mask (from the guide PNG: floor = not black) against the painting's "floor-like" mask,
the pixels whose colour is close to the painting's own floor colour (sampled inside the
guide's floor where the unfitted painting most likely has floor: the guide floor eroded).

    python3 tools/rooms/fit_floor.py PAINTING GUIDE_PNG [LINES_PNG]

Prints the best `scale dx dy` (guide px, about the frame centre), the form overlay_lines.py
and room_clip.py's "fit" take, and its score against no fit.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

paint, guide = sys.argv[1:3]
G = Image.open(guide).convert("L")
W, H = G.size
D = 4
gm = np.asarray(G.resize((W // D, H // D))) > 18
P = Image.open(paint).convert("RGB").resize((W, H), Image.LANCZOS)
lines = sys.argv[3] if len(sys.argv) > 3 else None


def floor_like(img):
    a = np.asarray(img.resize((W // D, H // D), Image.BILINEAR)).astype(float)
    return a


core = np.asarray(Image.fromarray(gm.astype(np.uint8) * 255).filter(ImageFilter.MinFilter(9))) > 0
A0 = floor_like(P)
ref = np.median(A0[core], axis=0)
sd = np.std(A0[core], axis=0).mean() + 8


def mask_of(img):
    a = floor_like(img)
    dist = np.sqrt(((a - ref) ** 2).sum(-1))
    m = (dist < 2.2 * sd) & (a.max(-1) > 14)
    # floors are big smooth regions: smooth the mask
    m = np.asarray(Image.fromarray(m.astype(np.uint8) * 255).filter(ImageFilter.MedianFilter(5))) > 127
    return m.astype(float)


def scaled(s, dx, dy):
    inv = 1.0 / s
    return P.transform((W, H), Image.AFFINE, (inv, 0, W / 2 * (1 - inv) - dx * inv, 0, inv, H / 2 * (1 - inv) - dy * inv),
                       Image.BILINEAR, fillcolor=(0, 0, 0))


g = gm.astype(float)


def iou(m):
    i = (m * g).sum()
    return i / (m.sum() + g.sum() - i + 1e-9)


def best_shift(pm):
    h, w = g.shape
    F = lambda x: np.fft.rfft2(x, s=(2 * h, 2 * w))
    inter = np.fft.irfft2(F(g) * np.conj(F(pm)), s=(2 * h, 2 * w))
    sc = inter / (g.sum() + pm.sum() - inter + 1e-9)
    lim_y, lim_x = h // 4, w // 4
    mk = np.zeros_like(sc, bool)
    mk[:lim_y, :lim_x] = mk[:lim_y, -lim_x:] = mk[-lim_y:, :lim_x] = mk[-lim_y:, -lim_x:] = True
    sc[~mk] = -1
    k = np.unravel_index(np.argmax(sc), sc.shape)
    dy = k[0] if k[0] < h else k[0] - 2 * h
    dx = k[1] if k[1] < w else k[1] - 2 * w
    return sc[k], dx * D, dy * D


base = iou(mask_of(P))
best = (base, 1.0, 0, 0)
for s in np.arange(0.76, 1.25, 0.02):
    sc, dx, dy = best_shift(mask_of(scaled(s, 0, 0)))
    if sc > best[0]:
        best = (sc, s, dx, dy)
sc, s, dx, dy = best
# refine at full step around the best
for s2 in np.arange(s - 0.02, s + 0.021, 0.005):
    for ddx in range(-6, 7, 3):
        for ddy in range(-6, 7, 3):
            v = iou(mask_of(scaled(s2, dx + ddx, dy + ddy)))
            if v > best[0]:
                best = (v, s2, dx + ddx, dy + ddy)
sc, s, dx, dy = best
print("IoU %.3f -> %.3f   fit: %.3f %d %d" % (base, sc, s, dx, dy))

"""Fit a painting onto its floor outline by its painted border: Cocytus paintings edge every
floor with a bright silver meander band, so the band's pixels (bright, unsaturated) are
matched against the guide's outline strokes (LINES_PNG, black) over scales and shifts.

    python3 tools/rooms/fit_border.py PAINTING LINES_PNG

Prints `scale dx dy` (guide px, about the frame centre) as overlay_lines.py and
room_clip.py's "fit" take. Always check the result with overlay_lines.py.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

paint, lines = sys.argv[1:3]
L = Image.open(lines).convert("L")
W, H = L.size
D = 2
tgt = (np.asarray(L.resize((W // D, H // D))) < 120).astype(np.uint8) * 255
tgt = np.asarray(Image.fromarray(tgt).filter(ImageFilter.GaussianBlur(3))).astype(float) / 255.0
P = Image.open(paint).convert("RGB").resize((W, H), Image.LANCZOS)


def silver(img):
    a = np.asarray(img.resize((W // D, H // D), Image.BILINEAR)).astype(float)
    mx, mn = a.max(-1), a.min(-1)
    m = (mx > 120) & ((mx - mn) < 0.28 * mx)
    return m.astype(float)


def scaled(s):
    inv = 1.0 / s
    return P.transform((W, H), Image.AFFINE, (inv, 0, W / 2 * (1 - inv), 0, inv, H / 2 * (1 - inv)), Image.BILINEAR, fillcolor=(0, 0, 0))


h, w = tgt.shape
F = lambda x: np.fft.rfft2(x, s=(2 * h, 2 * w))
Ft = F(tgt)


def best_shift(src):
    c = np.fft.irfft2(Ft * np.conj(F(src)), s=(2 * h, 2 * w)) / (np.sqrt(src.sum()) + 1e-9)
    lim_y, lim_x = h // 5, w // 5
    mk = np.zeros_like(c, bool)
    mk[:lim_y, :lim_x] = mk[:lim_y, -lim_x:] = mk[-lim_y:, :lim_x] = mk[-lim_y:, -lim_x:] = True
    c[~mk] = -1
    k = np.unravel_index(np.argmax(c), c.shape)
    dy = k[0] if k[0] < h else k[0] - 2 * h
    dx = k[1] if k[1] < w else k[1] - 2 * w
    return c[k], dx * D, dy * D


v0 = best_shift(silver(P))
c0 = (np.fft.irfft2(Ft * np.conj(F(silver(P))), s=(2 * h, 2 * w)) / (np.sqrt(silver(P).sum()) + 1e-9))[0, 0]
best = (v0[0], 1.0, v0[1], v0[2])
for s in np.arange(0.8, 1.21, 0.01):
    v, dx, dy = best_shift(silver(scaled(s)))
    if v > best[0]:
        best = (v, s, dx, dy)
print("score %.2f (unfitted %.2f)   fit: %.3f %d %d" % (best[0], c0, best[1], best[2], best[3]))

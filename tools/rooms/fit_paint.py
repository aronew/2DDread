"""Fit a painting onto its paint guide when the image generator shifted or rescaled the
frame: search a scale and an offset that best overlay the painting's island stone on the
guide's floor (intersection over union of the two masks, via FFT cross-correlation), then
write the painting resampled into the guide's frame (RGBA: alpha 0 where the fit left\nthe frame empty).

    python3 tools/rooms/fit_paint.py PAINTING GUIDE_PNG OUT [lava]

`lava`: the painting has painted lava (the Phlegethon repaint): stone = pixels that are
neither near-black nor lava-orange. Otherwise stone = not near-black.
Prints the best scale, offset and IoU (and the IoU before fitting).
"""
import sys

import numpy as np
from PIL import Image

paint, guide, out = sys.argv[1:4]
lava = len(sys.argv) > 4 and sys.argv[4] == "lava"
D = 4   # work at 1/4 size
G = Image.open(guide).convert("RGB")
W, H = G.size
g = np.asarray(G.resize((W // D, H // D))).astype(float)
gm = (g.max(axis=2) > 18).astype(float)
P = Image.open(paint).convert("RGB")
if P.size != (W, H):
    P = P.resize((W, H), Image.LANCZOS)


def stone(img):
    a = np.asarray(img.convert("RGB")).astype(float)
    r, gg, b = a[..., 0], a[..., 1], a[..., 2]
    m = a.max(axis=2) > 30
    if lava:
        m &= ~((r > 140) & (r > gg * 1.35) & (r > b * 1.8))
    return m.astype(float)


def best_shift(pm):
    # IoU for every integer shift of pm over gm (circular FFT, padded)
    h, w = gm.shape
    F = lambda x: np.fft.rfft2(x, s=(2 * h, 2 * w))
    inter = np.fft.irfft2(F(gm) * np.conj(F(pm)), s=(2 * h, 2 * w))
    iou = inter / (gm.sum() + pm.sum() - inter + 1e-9)
    # keep shifts within +-25% of the frame
    lim_y, lim_x = h // 4, w // 4
    mask = np.zeros_like(iou, bool)
    mask[:lim_y, :lim_x] = mask[:lim_y, -lim_x:] = mask[-lim_y:, :lim_x] = mask[-lim_y:, -lim_x:] = True
    iou[~mask] = -1
    k = np.unravel_index(np.argmax(iou), iou.shape)
    dy = k[0] if k[0] < h else k[0] - 2 * h
    dx = k[1] if k[1] < w else k[1] - 2 * w
    return iou[k], dx, dy


def scaled(s):
    # the painting scaled by s about the frame centre, in the guide's frame
    inv = 1.0 / s
    return P.transform((W, H), Image.AFFINE, (inv, 0, W / 2 * (1 - inv), 0, inv, H / 2 * (1 - inv)),
                       Image.BICUBIC, fillcolor=(0, 0, 0, 0) if P.mode == "RGBA" else (0, 0, 0))


base = stone(P.resize((W // D, H // D)))
iou0 = (base * gm).sum() / (base.sum() + gm.sum() - (base * gm).sum())
best = (-1, 1.0, 0, 0)
for s in np.arange(0.8, 1.26, 0.02):
    pm = stone(scaled(s).resize((W // D, H // D)))
    iou, dx, dy = best_shift(pm)
    if iou > best[0]:
        best = (iou, s, dx, dy)
iou, s, dx, dy = best
P.putalpha(255)   # coverage: where the frame has picture after the fit (borders it leaves stay transparent)
img = scaled(s).transform((W, H), Image.AFFINE, (1, 0, -dx * D, 0, 1, -dy * D), Image.BICUBIC, fillcolor=(0, 0, 0, 0))
img.save(out)
print("%s: IoU %.3f -> %.3f  scale %.2f  shift %+d,%+d px" % (paint.split("/")[-1], iou0, iou, s, dx * D, dy * D))

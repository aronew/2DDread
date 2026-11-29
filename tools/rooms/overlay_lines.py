"""Draw a guide's floor outline (its _lines.png, black strokes) in red over a painting, to
check that the painted floor lies on the layout's floor.

    python3 tools/rooms/overlay_lines.py PAINTING LINES_PNG OUT [scale dx dy]

The painting is resized to the guide's size first; `scale dx dy` (optional) also scales it
about the frame centre and shifts it by dx, dy guide pixels, as fit_floor.py reports.
"""
import sys

import numpy as np
from PIL import Image

paint, lines, out = sys.argv[1:4]
L = Image.open(lines).convert("L")
W, H = L.size
P = Image.open(paint).convert("RGB").resize((W, H), Image.LANCZOS)
if len(sys.argv) > 6:
    s, dx, dy = float(sys.argv[4]), float(sys.argv[5]), float(sys.argv[6])
    inv = 1.0 / s
    P = P.transform((W, H), Image.AFFINE, (inv, 0, W / 2 * (1 - inv) - dx * inv, 0, inv, H / 2 * (1 - inv) - dy * inv), Image.BICUBIC)
a = np.asarray(P).copy()
m = np.asarray(L) < 80
a[m] = (255, 30, 30)
Image.fromarray(a).save(out)

"""The Phlegethon's enemies (the owner's "Ashen Underworld" sheet, 2026-11-28,
docs/concept/enemies_ashen_underworld.webp): purple cloth, gold, bone and lava cracks.
8 directions, one sheet per animation, same rig and stylizer as build_enemies.py.

  hoplite  Ash Hoplite      skeleton spearman, round shield, crested helm   (walk, thrust)
  votary   Pyre Votary      robed priest swinging a burning skull censer    (glide, swing)
  cinder   Cinder Hound     two-headed hound, bone spikes, sickle tail       (run, bite)
  amphora  Amphora Spitter  walking amphora with a claw arm, fire in its mouth (waddle, spit)
  warden   Ribbound Warden  huge rib-caged skeleton, coffin shield, crescent axe (walk, chop)
  talos    Talos Remnant    bronze giant with a molten core and a hammer     (walk, slam)

    ~/venvs/bpy/bin/python tools/blender/build_ashen.py -- hoplite votary   (default: all)
    ~/venvs/bpy/bin/python tools/blender/build_ashen.py -- preview          (contact sheet)
"""
import math
import random
import sys

import common as C  # noqa: E402  (imports bpy, which provides mathutils)
from mathutils import Vector

import build_enemies as BE

DIRS = 8   # like the titan: 8 directions keep render time and VRAM down for a whole roster


def materials():
    M = BE.materials()
    M.update({
        "cloth": C.mat("a_cloth", (0.34, 0.1, 0.33), rough=0.8),
        "cloth_dk": C.mat("a_cloth_dk", (0.17, 0.05, 0.18), rough=0.85),
        "cloth_hi": C.mat("a_cloth_hi", (0.5, 0.18, 0.44), rough=0.75),
        "lava": C.mat("a_lava", (1.0, 0.45, 0.1), emit=(1.0, 0.42, 0.08), emit_strength=7),
        "lava2": C.mat("a_lava2", (1.0, 0.6, 0.2), emit=(1.0, 0.55, 0.15), emit_strength=10),
        "stone": C.mat("a_stone", (0.3, 0.13, 0.3), rough=0.65),
        "hide": C.mat("a_hide", (0.26, 0.1, 0.27), rough=0.7),
        "hide2": C.mat("a_hide2", (0.4, 0.18, 0.4), rough=0.65),
        "horse": C.mat("a_horse", (0.55, 0.1, 0.12), rough=0.8),
        "fire": C.mat("a_fire", (1.0, 0.5, 0.12), emit=(1.0, 0.45, 0.1), emit_strength=12),
        "skin": C.mat("a_skin", (0.78, 0.55, 0.22), metal=0.8, rough=0.3),
    })
    return M


L = BE._limb


def _cracks(parent, M, pts, w=0.02):
    """Glowing lava cracks: short boxes along a polyline (parent space)."""
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b)
        C.tube_between(a, b, w, M["lava"], parent, verts=6)


def _flame(parent, M, loc, h=0.35, r=0.12, n=5, seed=1):
    rng = random.Random(seed)
    for i in range(n):
        ang = i * 2 * math.pi / n
        off = Vector((math.cos(ang) * r * 0.5, math.sin(ang) * r * 0.5, 0))
        C.cyl(r * (0.6 + 0.4 * rng.random()), h * (0.6 + 0.6 * rng.random()), Vector(loc) + off + Vector((0, 0, h * 0.4)),
              M["fire"], parent, r2=0.0, verts=8, rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))


def _skull(parent, M, loc, s=1.0, eyes="lava"):
    head = C.empty("skull", loc, parent)
    C.sphere(0.14 * s, (0, 0, 0.02 * s), M["bone"], head, scale=(1.1, 0.95, 1.05))
    C.box((0.1 * s, 0.16 * s, 0.08 * s), (0.08 * s, 0, -0.08 * s), M["bone_dk"], head, bevel=0.015 * s)
    for k in (-1, 1):
        C.sphere(0.038 * s, (0.12 * s, 0.05 * k * s, 0.02 * s), M["dark"], head, segs=8)
        C.sphere(0.02 * s, (0.14 * s, 0.05 * k * s, 0.02 * s), M[eyes], head, segs=6)
    return head


def _ribs(parent, M, loc, w=0.22, n=4, mat="bone"):
    for i in range(n):
        C.torus(w * (1.0 - 0.08 * i), 0.022, (loc[0], loc[1], loc[2] - i * 0.09), M[mat], parent,
                rot=(0, 0.25, 0), seg=18, mseg=6)
    C.tube_between((loc[0] - 0.2, loc[1], loc[2] + 0.06), (loc[0] - 0.2, loc[1], loc[2] - n * 0.1), 0.03, M[mat], parent)


def _tatters(parent, M, z, r, n, mat, seed=3, h=0.3):
    rng = random.Random(seed)
    for i in range(n):
        a = i * 2 * math.pi / n
        C.box((0.18, 0.04, h * (0.7 + 0.6 * rng.random())), (r * math.cos(a), r * math.sin(a), z), M[mat], parent,
              bevel=0.01, rot=(0.0, 0.25, a))


# =================================================================== ASH HOPLITE

def hoplite(M):
    root = C.empty("hoplite")
    body = C.empty("body", (0, 0, 1.05), root)
    C.tube_between((-0.04, 0, -0.1), (-0.04, 0, 0.5), 0.04, M["bone"], body)  # spine
    _ribs(body, M, (0.0, 0, 0.42), w=0.17, n=4)
    C.box((0.2, 0.34, 0.1), (0, 0, -0.06), M["bone_dk"], body, bevel=0.03)  # pelvis
    C.box((0.24, 0.44, 0.24), (0.0, 0, -0.2), M["cloth"], body, bevel=0.02)  # skirt
    _tatters(body, M, -0.36, 0.22, 8, "cloth_dk", seed=4, h=0.28)
    cape = C.empty("cape", (-0.14, 0, 0.5), body)
    C.wedge((0.05, 0.6, 1.0), (-0.06, 0, -0.42), M["cloth"], cape, taper=(1.0, 0.6), bevel=0.02)
    for i in range(4):
        C.box((0.04, 0.14, 0.3), (-0.08, -0.22 + i * 0.15, -0.95), M["cloth_dk"], cape, bevel=0.01, rot=(0.15 * (i - 1.5), 0, 0))
    for s in (-1, 1):
        C.sphere(0.12, (0, 0.24 * s, 0.5), M["gold"], body, scale=(1.2, 1.0, 0.6))
    head = _skull(body, M, (0.03, 0, 0.72), 1.0)
    helm = C.empty("helm", (0, 0, 0.04), head)
    C.sphere(0.17, (-0.01, 0, 0.04), M["gold"], helm, scale=(1.1, 1.0, 1.0))
    for s in (-1, 1):
        C.box((0.03, 0.06, 0.18), (0.13, 0.08 * s, -0.04), M["gold"], helm, bevel=0.01)
    C.box((0.5, 0.06, 0.2), (-0.08, 0, 0.26), M["horse"], helm, bevel=0.04, rot=(0, 0.2, 0))
    C.box((0.42, 0.07, 0.03), (-0.04, 0, 0.17), M["gold"], helm, bevel=0.008)
    # shield arm (left): the round shield faces forward = frontal armour
    sh = C.empty("shield_arm", (0.06, 0.28, 0.42), body)
    L(sh, (0, 0, 0), (0.22, 0.02, -0.26), 0.045, 0.04, M["bone"])
    shield = C.empty("shield", (0.36, -0.04, -0.24), sh)
    C.cyl(0.42, 0.07, (0, 0, 0), M["stone"], shield, rot=(0, math.pi / 2, 0), verts=32, bevel=0.02)
    C.torus(0.42, 0.035, (0.0, 0, 0), M["gold"], shield, rot=(0, math.pi / 2, 0), seg=32, mseg=6)
    C.cyl(0.09, 0.08, (0.06, 0, 0), M["gold"], shield, rot=(0, math.pi / 2, 0), r2=0.02, verts=16)
    _cracks(shield, M, [(0.04, -0.3, 0.12), (0.04, -0.12, 0.05), (0.04, 0.05, 0.2), (0.04, 0.24, -0.1)])
    _cracks(shield, M, [(0.04, -0.05, -0.3), (0.04, 0.1, -0.12)])
    # spear arm (right)
    sp = C.empty("spear_arm", (0.02, -0.28, 0.42), body)
    L(sp, (0, 0, 0), (0.18, -0.04, -0.26), 0.045, 0.04, M["bone"])
    spear = C.empty("spear", (0.2, -0.04, -0.28), sp)
    C.tube_between((-0.7, 0, 0.05), (1.0, 0, 0.05), 0.022, M["bronze"], spear)
    C.cyl(0.05, 0.28, (1.12, 0, 0.05), M["gold"], spear, r2=0.0, verts=6, rot=(0, math.pi / 2, 0))
    legs = []
    for s in (-1, 1):
        hip = C.empty("hip", (-0.02, 0.12 * s, -0.1), body)
        L(hip, (0, 0, 0), (0.05, 0.02 * s, -0.46), 0.05, 0.04, M["bone"])
        knee = C.empty("knee", (0.05, 0.02 * s, -0.46), hip)
        L(knee, (0, 0, 0), (-0.02, 0, -0.44), 0.04, 0.035, M["bone"])
        C.wedge((0.12, 0.12, 0.32), (0.04, 0, -0.2), M["gold"], knee, taper=(0.8, 0.85), bevel=0.02)
        C.box((0.22, 0.1, 0.05), (0.05, 0, -0.47), M["bone_dk"], knee, bevel=0.015)
        legs.append((hip, knee, s))
    return root, {"body": body, "sh": sh, "sp": sp, "cape": cape, "legs": legs}


def hoplite_walk(R, t):
    p = t * 2 * math.pi
    for hip, knee, s in R["legs"]:
        q = p + (0 if s > 0 else math.pi)
        hip.rotation_euler = (0, -0.45 * math.sin(q), 0)
        knee.rotation_euler = (0, 0.55 * max(0.0, math.cos(q)), 0)
    R["body"].location.z = 1.05 + 0.04 * math.cos(2 * p)
    R["body"].rotation_euler = (0, 0.08, 0)
    R["sp"].rotation_euler = (0, 0.12 * math.sin(p), 0)
    R["cape"].rotation_euler = (0, 0.25 + 0.08 * math.sin(p), 0)


def hoplite_thrust(R, t):
    # spear drawn back behind the shield (telegraph) -> lunge thrust -> recover
    if t < 0.5:
        k = math.sin(t / 0.5 * math.pi / 2)
        draw, lean, step = -0.35 * k, -0.12 * k, 0.0
    elif t < 0.68:
        k = (t - 0.5) / 0.18
        draw, lean, step = -0.35 + 0.75 * k, -0.12 + 0.36 * k, 0.25 * k
    else:
        k = (t - 0.68) / 0.32
        draw, lean, step = 0.4 * (1 - k), 0.24 * (1 - k), 0.25 * (1 - k)
    R["sp"].location.x = 0.02 + draw
    R["sp"].rotation_euler = (0, 0.1, 0)
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location = (step, 0, 1.05 - 0.08 * abs(lean))
    R["cape"].rotation_euler = (0, 0.3 + 0.3 * abs(lean), 0)
    for hip, knee, s in R["legs"]:
        hip.rotation_euler = (0, -0.45 * s * (0.4 + abs(lean)), 0)
        knee.rotation_euler = (0, 0.35, 0)


# =================================================================== PYRE VOTARY

def votary(M):
    root = C.empty("votary")
    body = C.empty("body", (0, 0, 0.2), root)
    C.cyl(0.5, 1.4, (0, 0, 0.6), M["cloth"], body, r2=0.17, verts=24, bevel=0.02)
    for z, r in ((0.05, 0.47), (0.55, 0.32)):
        C.torus(r, 0.025, (0, 0, z), M["gold"], body, seg=28, mseg=6)
    C.box((0.04, 0.12, 1.2), (0.36, 0, 0.6), M["gold"], body, bevel=0.01, rot=(0, -0.24, 0))  # stole
    _tatters(body, M, -0.08, 0.48, 11, "cloth_dk", seed=7, h=0.34)
    for s in (-1, 1):
        C.cyl(0.07, 0.02, (0.24, 0.13 * s, 0.85), M["gold"], body, rot=(0, math.pi / 2, 0), verts=14)  # medallions
    smoke = C.empty("smoke", (-0.2, 0, 1.4), body)
    C.wedge((0.36, 0.7, 0.3), (0, 0, 1.3), M["cloth_dk"], body, taper=(0.8, 0.6), bevel=0.04)  # shoulders
    head = C.empty("head", (0.02, 0, 1.5), body)
    C.wedge((0.46, 0.44, 0.6), (-0.04, 0, 0.1), M["cloth_dk"], head, taper=(0.3, 0.3), bevel=0.03)  # pointed hood
    C.wedge((0.22, 0.12, 0.3), (0.12, 0, -0.02), M["mask"], head, taper=(0.4, 0.6), bevel=0.02, rot=(0, 0.25, 0))  # beak mask
    for s in (-1, 1):
        C.sphere(0.02, (0.16, 0.04 * s, 0.06), M["lava2"], head, segs=6)
    for i in range(7):  # laurel crown
        a = -1.2 + i * 0.4
        C.box((0.06, 0.03, 0.02), (0.02 + 0.13 * math.cos(a), 0.15 * math.sin(a), 0.2), M["gold"], head, bevel=0.005,
              rot=(0, 0.4, a))
    arm = C.empty("arm", (0.06, -0.3, 1.25), body)
    C.wedge((0.5, 0.16, 0.14), (0.24, 0, 0), M["cloth"], arm, taper=(0.6, 0.6), bevel=0.02, rot=(0, math.pi / 2, 0))
    L(arm, (0.3, 0, 0), (0.55, 0, -0.05), 0.035, 0.03, M["bone"])
    chain = C.empty("chain", (0.58, 0, -0.06), arm)
    for i in range(6):
        C.torus(0.03, 0.008, (0, 0, -0.06 - i * 0.06), M["gold"], chain, rot=(0, 0, (i % 2) * math.pi / 2), seg=10, mseg=4)
    censer = _skull(chain, M, (0.0, 0, -0.5), 1.0)
    C.torus(0.13, 0.015, (0, 0, -0.02), M["gold"], censer, seg=16, mseg=5)
    _flame(censer, M, (0, 0, 0.12), h=0.28, r=0.1, n=5, seed=2)
    arm2 = C.empty("arm2", (0.0, 0.3, 1.25), body)
    C.wedge((0.45, 0.16, 0.14), (0.2, 0, 0), M["cloth"], arm2, taper=(0.6, 0.6), bevel=0.02, rot=(0, math.pi / 2 + 0.4, 0))
    L(arm2, (0.18, 0, -0.32), (0.35, 0.05, -0.55), 0.03, 0.025, M["bone"])
    return root, {"body": body, "arm": arm, "chain": chain, "smoke": smoke}


def votary_glide(R, t):
    p = t * 2 * math.pi
    R["body"].location.z = 0.2 + 0.05 * math.sin(p)
    R["chain"].rotation_euler = (0.25 * math.sin(p), 0.2 * math.cos(p), 0)
    R["arm"].rotation_euler = (0, -0.1 + 0.08 * math.sin(p), 0)
    R["smoke"].rotation_euler = (0, 0.2 * math.sin(p), 0)


def votary_swing(R, t):
    # the censer whirls up and back (telegraph), then flings forward (the fire is lobbed)
    if t < 0.55:
        k = t / 0.55
        arm, ch, lean = -1.2 * k, -1.6 * k, -0.12 * k
    elif t < 0.72:
        k = (t - 0.55) / 0.17
        arm, ch, lean = -1.2 + 1.6 * k, -1.6 + 3.0 * k, -0.12 + 0.3 * k
    else:
        k = (t - 0.72) / 0.28
        arm, ch, lean = 0.4 * (1 - k), 1.4 * (1 - k), 0.18 * (1 - k)
    R["arm"].rotation_euler = (0, arm, 0)
    R["chain"].rotation_euler = (0, ch, 0)
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location.z = 0.2


# =================================================================== CINDER HOUND

def cinder(M):
    root = C.empty("cinder")
    root.scale = (1.2, 1.2, 1.2)
    body = C.empty("body", (0, 0, 0.7), root)
    C.sphere(0.28, (0.16, 0, 0.04), M["hide"], body, scale=(1.35, 1.05, 1.1), subsurf=1)
    C.sphere(0.22, (-0.3, 0, 0.0), M["hide"], body, scale=(1.3, 0.9, 0.95), subsurf=1)
    for i in range(7):  # bone spikes along the spine
        x = 0.36 - i * 0.12
        C.cyl(0.06, 0.3 - i * 0.025, (x, 0, 0.28 - i * 0.02), M["bone"], body, r2=0.0, verts=6, rot=(0, -0.7, 0), smooth=False)
    for s in (-1, 1):  # bone shoulder plates and flank ribs
        C.wedge((0.26, 0.06, 0.2), (0.24, 0.24 * s, 0.1), M["bone"], body, taper=(0.6, 1.0), bevel=0.02, rot=(0.3 * s, 0, 0))
        for i in range(3):
            C.box((0.04, 0.02, 0.2), (-0.1 - i * 0.12, 0.2 * s, 0.02), M["bone_dk"], body, bevel=0.005, rot=(0.25 * s, 0.2, 0))
        C.box((0.3, 0.01, 0.03), (0.02, 0.215 * s, -0.06), M["lava"], body, bevel=0.0, rot=(0, 0.25, 0))
    heads = []
    for s in (-1, 1):  # two heads, splayed
        neck = C.empty("neck", (0.48, 0.12 * s, 0.14), body, rot=(0, 0, 0.22 * s))
        C.tube_between((-0.1, 0, -0.04), (0.12, 0, 0.04), 0.1, M["hide"], neck)
        head = C.empty("head", (0.16, 0, 0.06), neck)
        C.wedge((0.3, 0.2, 0.18), (0.04, 0, 0.0), M["hide"], head, taper=(0.8, 0.8), bevel=0.04)
        C.wedge((0.26, 0.16, 0.12), (0.24, 0, -0.02), M["bone"], head, taper=(0.75, 0.7), bevel=0.03)  # bony snout
        jaw = C.empty("jaw", (0.12, 0, -0.07), head)
        C.wedge((0.26, 0.13, 0.06), (0.12, 0, -0.02), M["hide2"], jaw, taper=(0.8, 0.8), bevel=0.02)
        C.box((0.18, 0.1, 0.02), (0.14, 0, 0.02), M["fire"], jaw, bevel=0.0)  # fire in the mouth
        for k in (-1, 1):
            C.sphere(0.035, (0.17, 0.075 * k, 0.06), M["lava2"], head, segs=8)
            C.cyl(0.035, 0.22, (-0.06, 0.08 * k, 0.12), M["bone"], head, r2=0.0, verts=6, rot=(0.5 * k, -0.9, 0))
            C.cyl(0.014, 0.06, (0.33, 0.045 * k, -0.08), M["teeth"], head, r2=0.0, verts=6, rot=(math.pi, 0, 0))
        heads.append((neck, head, jaw, s))
    legs = []
    for (x, front) in ((0.26, True), (-0.32, False)):
        for s in (-1, 1):
            hip = C.empty("hip", (x, 0.15 * s, -0.08), body)
            knee_p = Vector((0.06 if front else -0.08, 0.02 * s, -0.3))
            L(hip, (0, 0, 0), knee_p, 0.08 if front else 0.09, 0.055, M["hide"])
            knee = C.empty("knee", knee_p, hip)
            paw_p = Vector((-0.04 if front else 0.08, 0, -0.3))
            L(knee, (0, 0, 0), paw_p, 0.05, 0.045, M["hide"])
            C.torus(0.06, 0.018, paw_p + Vector((0, 0, 0.08)), M["gold"], knee, seg=14, mseg=5)
            C.box((0.14, 0.09, 0.05), paw_p + Vector((0.04, 0, -0.02)), M["hide2"], knee, bevel=0.02)
            for k in (-1, 0, 1):
                C.cyl(0.012, 0.07, paw_p + Vector((0.12, 0.03 * k, -0.03)), M["bone"], knee, r2=0.0, verts=6,
                      rot=(0, math.pi / 2 + 0.4, 0))
            legs.append((hip, knee, front, s))
    tail = C.empty("tail", (-0.52, 0, 0.08), body)
    segs = []
    par = tail
    for i in range(6):  # segmented scorpion tail curling up and forward
        seg = C.empty("seg", (-0.0 if i == 0 else -0.13, 0, 0.0 if i == 0 else 0.0), par, rot=(0, -0.45, 0))
        C.sphere(0.07 - i * 0.006, (-0.07, 0, 0), M["hide2"], seg, scale=(1.3, 1.0, 1.0))
        C.cyl(0.02, 0.06, (-0.07, 0, 0.07), M["bone"], seg, r2=0.0, verts=5)
        segs.append(seg)
        par = seg
    sickle = C.empty("sickle", (-0.18, 0, 0.0), par)
    C.torus(0.16, 0.03, (-0.1, 0, 0.06), M["gold"], sickle, rot=(math.pi / 2, 0, 0), seg=20, mseg=6)
    return root, {"body": body, "heads": heads, "legs": legs, "tail": tail, "segs": segs}


def cinder_run(R, t):
    p = t * 2 * math.pi
    for hip, knee, front, s in R["legs"]:
        q = p + (0.0 if front else math.pi * 0.9) + (0.25 if s > 0 else 0.0)
        hip.rotation_euler = (0, -0.75 * math.sin(q), 0)
        knee.rotation_euler = (0, (0.5 if front else -0.6) * max(0.0, math.cos(q)), 0)
    R["body"].location.z = 0.7 + 0.05 * math.cos(2 * p)
    R["body"].rotation_euler = (0, 0.08 * math.sin(p), 0)
    for neck, head, jaw, s in R["heads"]:
        head.rotation_euler = (0, -0.08 * math.sin(p + s), 0)
        jaw.rotation_euler = (0, 0.15 + 0.12 * math.sin(p * 2 + s), 0)
    for i, sg in enumerate(R["segs"]):
        sg.rotation_euler = (0.05 * math.sin(p + i), -0.45 - 0.05 * math.sin(p), 0)


def cinder_bite(R, t):
    if t < 0.45:
        k = t / 0.45
        z, pitch, fwd, jaw, leg = 0.7 - 0.15 * k, 0.15 * k, -0.05 * k, 0.2 + 0.5 * k, 0.4 * k
    elif t < 0.75:
        k = (t - 0.45) / 0.3
        z, pitch, fwd, jaw, leg = 0.55 + 0.24 * math.sin(k * math.pi), 0.15 - 0.35 * k, -0.05 + 0.45 * k, 0.7 - 0.6 * k, -0.9
    else:
        k = (t - 0.75) / 0.25
        z, pitch, fwd, jaw, leg = 0.7, -0.2 * (1 - k), 0.4 * (1 - k), 0.1, 0.0
    R["body"].location = (fwd, 0, z)
    R["body"].rotation_euler = (0, pitch, 0)
    for neck, head, jw, s in R["heads"]:
        jw.rotation_euler = (0, jaw, 0)
    for hip, knee, front, s in R["legs"]:
        hip.rotation_euler = (0, leg if front else -leg * 0.6, 0)
        knee.rotation_euler = (0, 0.4 if front else -0.5, 0)
    for i, sg in enumerate(R["segs"]):
        sg.rotation_euler = (0, -0.45 - 0.15 * min(1.0, t * 2), 0)


# =================================================================== AMPHORA SPITTER

def amphora(M):
    root = C.empty("amphora")
    body = C.empty("body", (0, 0, 0.55), root)
    C.sphere(0.42, (0, 0, 0.32), M["stone"], body, scale=(1.0, 1.0, 1.05), subsurf=1)
    C.cyl(0.2, 0.3, (0, 0, 0.82), M["stone"], body, r2=0.24, verts=20)  # neck
    C.torus(0.26, 0.04, (0, 0, 0.98), M["gold"], body, seg=24, mseg=6)  # lip
    C.torus(0.41, 0.03, (0, 0, 0.12), M["gold"], body, seg=28, mseg=6)
    C.torus(0.36, 0.03, (0, 0, 0.6), M["gold"], body, seg=28, mseg=6)
    for s in (-1, 1):  # handles
        C.torus(0.16, 0.035, (0, 0.36 * s, 0.72), M["gold"], body, rot=(0, math.pi / 2, 0), seg=16, mseg=6)
    for s in (-1, 1):  # gold laurel on the belly
        for i in range(5):
            C.box((0.02, 0.08, 0.04), (0.42, 0.04 * s + 0.05 * i * s, 0.42 - i * 0.06), M["gold"], body, bevel=0.005,
                  rot=(0.6 * s, 0, 0))
    _cracks(body, M, [(0.38, -0.2, 0.2), (0.41, -0.05, 0.08), (0.4, 0.12, 0.18), (0.33, 0.28, 0.02)])
    _cracks(body, M, [(0.3, -0.3, 0.45), (0.4, -0.15, 0.36)])
    C.cyl(0.18, 0.04, (0, 0, 0.98), M["lava2"], body, verts=16)
    flame = C.empty("flame", (0, 0, 1.0), body)
    _flame(flame, M, (0, 0, 0.0), h=0.4, r=0.14, n=6, seed=5)
    legs = []
    for s in (-1, 1):
        hip = C.empty("hip", (0, 0.2 * s, 0.0), body)
        L(hip, (0, 0, 0), (0.05, 0.04 * s, -0.36), 0.12, 0.1, M["stone"])
        C.torus(0.11, 0.025, (0.03, 0.02 * s, -0.2), M["gold"], hip, seg=16, mseg=5)
        C.box((0.28, 0.18, 0.1), (0.1, 0.04 * s, -0.48), M["stone"], hip, bevel=0.04)
        legs.append((hip, s))
    arm = C.empty("arm", (0.1, -0.38, 0.38), body)
    L(arm, (0, 0, 0), (0.3, -0.18, 0.1), 0.05, 0.04, M["bone"])
    L(arm, (0.3, -0.18, 0.1), (0.62, -0.18, 0.18), 0.04, 0.035, M["bone"])
    claw = C.empty("claw", (0.62, -0.18, 0.18), arm)
    for k in range(4):
        a = -0.6 + k * 0.4
        C.cyl(0.018, 0.2, (0.1 * math.cos(a), 0.08 * math.sin(a), 0.04), M["bone"], claw, r2=0.0, verts=6,
              rot=(0, math.pi / 2 - 0.4, a))
    return root, {"body": body, "legs": legs, "arm": arm, "flame": flame}


def amphora_walk(R, t):
    p = t * 2 * math.pi
    for hip, s in R["legs"]:
        q = p + (0 if s > 0 else math.pi)
        hip.rotation_euler = (0, -0.4 * math.sin(q), 0)
    R["body"].location.z = 0.55 + 0.04 * abs(math.sin(p))
    R["body"].rotation_euler = (0.12 * math.sin(p), 0, 0)  # waddle
    R["arm"].rotation_euler = (0, 0.2 * math.sin(p), 0.1 * math.sin(p))
    s = 1.0 + 0.12 * math.sin(p * 2)
    R["flame"].scale = (s, s, s)


def amphora_spit(R, t):
    if t < 0.55:
        k = t / 0.55
        lean, fl = -0.3 * k, 1.0 + 0.6 * k
    elif t < 0.72:
        k = (t - 0.55) / 0.17
        lean, fl = -0.3 + 0.7 * k, 1.6 + 0.4 * k
    else:
        k = (t - 0.72) / 0.28
        lean, fl = 0.4 * (1 - k), 2.0 - 1.0 * k
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location.z = 0.55
    R["flame"].scale = (fl, fl, fl)
    R["arm"].rotation_euler = (0, -0.6 * lean, 0)
    for hip, s in R["legs"]:
        hip.rotation_euler = (0, 0.3 * lean, 0)


# =================================================================== RIBBOUND WARDEN

def warden(M):
    root = C.empty("warden")
    body = C.empty("body", (0, 0, 1.45), root, rot=(0, 0.25, 0))  # hunched forward
    _ribs(body, M, (0.04, 0, 0.62), w=0.36, n=6)
    C.sphere(0.2, (0.0, 0, 0.35), M["lava"], body, scale=(1.0, 1.2, 1.2))
    head = _skull(body, M, (0.22, 0, 0.36), 1.35)  # nested low inside the ribcage
    C.box((0.34, 0.6, 0.18), (0, 0, -0.05), M["bone_dk"], body, bevel=0.05)  # pelvis
    C.box((0.4, 0.8, 0.5), (-0.02, 0, -0.3), M["cloth"], body, bevel=0.03)
    _tatters(body, M, -0.62, 0.4, 10, "cloth_dk", seed=9, h=0.42)
    cape = C.empty("cape", (-0.3, 0, 0.75), body)
    C.wedge((0.06, 1.0, 1.1), (-0.06, 0, -0.5), M["cloth"], cape, taper=(1.0, 0.7), bevel=0.02)
    for s in (-1, 1):
        C.sphere(0.24, (0, 0.5 * s, 0.82), M["bone"], body, scale=(1.1, 1.0, 0.8))
        C.torus(0.22, 0.03, (0, 0.5 * s, 0.82), M["gold"], body, rot=(0.4 * s, 0, 0), seg=20, mseg=6)
    # shield arm (left): the coffin shield
    sh = C.empty("shield_arm", (0.12, 0.52, 0.72), body)
    L(sh, (0, 0, 0), (0.32, 0.04, -0.4), 0.09, 0.08, M["bone"])
    shield = C.empty("shield", (0.5, -0.06, -0.5), sh, rot=(0, -0.25, 0))
    C.wedge((0.12, 0.9, 1.8), (0, 0, 0), M["stone"], shield, taper=(1.0, 0.72), bevel=0.04)
    for z in (0.82, -0.82):
        C.box((0.13, 0.9, 0.06), (0, 0, z), M["gold"], shield, bevel=0.01)
    for i in range(6):
        C.box((0.13, 0.1, 0.03), (0.0, -0.12 + (i % 2) * 0.24, 0.42 - i * 0.07), M["gold"], shield, bevel=0.005,
              rot=(0.7 * (1 if i % 2 else -1), 0, 0))
    _cracks(shield, M, [(0.065, 0.3, -0.2), (0.065, 0.12, -0.45), (0.065, 0.25, -0.75)])
    # axe arm (right): a crescent axe
    ax = C.empty("axe_arm", (0.04, -0.52, 0.72), body)
    L(ax, (0, 0, 0), (0.28, -0.06, -0.46), 0.09, 0.08, M["bone"])
    axe = C.empty("axe", (0.3, -0.06, -0.5), ax)
    C.tube_between((-0.2, 0, 0), (1.2, 0, 0), 0.04, M["bronze"], axe)
    for k in range(9):  # a crescent blade: wedges along an arc, widest in the middle
        a = -1.3 + k * 0.325
        w = 0.07 + 0.09 * math.cos(a * 1.1)
        C.box((w, 0.05, 0.14), (1.12 + 0.34 * math.cos(a), 0, 0.34 * math.sin(a)), M["gold"], axe, bevel=0.01,
              rot=(0, -a, 0))
    legs = []
    for s in (-1, 1):
        hip = C.empty("hip", (-0.1, 0.24 * s, -0.25), root)
        hip.location = (-0.04, 0.26 * s, 1.15)
        L(hip, (0, 0, 0), (0.08, 0.04 * s, -0.55), 0.11, 0.09, M["bone"])
        knee = C.empty("knee", (0.08, 0.04 * s, -0.55), hip)
        L(knee, (0, 0, 0), (-0.02, 0, -0.5), 0.09, 0.08, M["bone"])
        C.wedge((0.24, 0.22, 0.46), (0.06, 0, -0.24), M["gold"], knee, taper=(0.8, 0.85), bevel=0.03)
        _cracks(knee, M, [(0.18, 0.0, -0.1), (0.18, 0.04, -0.3)], w=0.018)
        C.box((0.36, 0.2, 0.09), (0.06, 0, -0.54), M["bone_dk"], knee, bevel=0.02)
        legs.append((hip, knee, s))
    return root, {"body": body, "sh": sh, "ax": ax, "cape": cape, "legs": legs}


def warden_walk(R, t):
    p = t * 2 * math.pi
    for hip, knee, s in R["legs"]:
        q = p + (0 if s > 0 else math.pi)
        hip.rotation_euler = (0, -0.32 * math.sin(q), 0)
        knee.rotation_euler = (0, 0.4 * max(0.0, math.cos(q)), 0)
    R["body"].location.z = 1.45 + 0.05 * math.cos(2 * p)
    R["body"].rotation_euler = (0.05 * math.sin(p), 0.25, 0)
    R["ax"].rotation_euler = (0, 0.15 * math.sin(p), 0)
    R["cape"].rotation_euler = (0, 0.2 + 0.06 * math.sin(p), 0)


def warden_chop(R, t):
    if t < 0.55:
        k = math.sin(t / 0.55 * math.pi / 2)
        arm, lean = -2.5 * k, 0.25 - 0.25 * k
    elif t < 0.7:
        k = (t - 0.55) / 0.15
        arm, lean = -2.5 + 3.2 * k, 0.0 + 0.55 * k
    else:
        k = (t - 0.7) / 0.3
        arm, lean = 0.7 - 0.7 * k, 0.55 - 0.3 * k
    R["ax"].rotation_euler = (0, arm, 0)
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location.z = 1.45 - 0.15 * max(0.0, lean - 0.25)
    for hip, knee, s in R["legs"]:
        hip.rotation_euler = (0, -0.2 * s, 0)
        knee.rotation_euler = (0, 0.3, 0)


# =================================================================== TALOS REMNANT

def talos(M):
    root = C.empty("talos")
    body = C.empty("body", (0, 0, 1.35), root)
    C.wedge((0.5, 0.86, 0.8), (0.0, 0, 0.5), M["skin"], body, taper=(0.9, 1.15), bevel=0.06)  # torso
    C.box((0.06, 0.4, 0.42), (0.25, 0, 0.5), M["dark"], body, bevel=0.02)  # chest opening
    C.sphere(0.17, (0.22, 0, 0.5), M["lava2"], body, scale=(0.5, 1.0, 1.1))  # molten core
    _cracks(body, M, [(0.26, -0.25, 0.8), (0.26, -0.1, 0.62), (0.27, 0.05, 0.75), (0.26, 0.2, 0.55), (0.26, 0.32, 0.72)], w=0.02)
    _cracks(body, M, [(0.26, -0.18, 0.32), (0.27, 0.0, 0.22), (0.26, 0.2, 0.3)], w=0.018)
    C.box((0.42, 0.74, 0.12), (0, 0, 0.08), M["gold"], body, bevel=0.03)  # belt
    for i in range(8):  # purple pteruges skirt
        a = -1.4 + i * 0.4
        C.box((0.1, 0.14, 0.5), (0.24 * math.cos(a), 0.36 * math.sin(a), -0.2), M["cloth"], body, bevel=0.01,
              rot=(0, 0, a))
    for s in (-1, 1):  # big pauldrons with spirals
        C.sphere(0.26, (0, 0.52 * s, 0.86), M["gold"], body, scale=(1.1, 1.0, 0.75))
        C.torus(0.14, 0.03, (0.06, 0.62 * s, 0.86), M["bronze"], body, rot=(math.pi / 2, 0, 0), seg=20, mseg=6)
    head = C.empty("head", (0.04, 0, 1.08), body)
    C.box((0.24, 0.24, 0.3), (0, 0, 0.05), M["skin"], head, bevel=0.06)
    C.box((0.05, 0.2, 0.06), (0.12, 0, 0.08), M["dark"], head, bevel=0.01)
    for s in (-1, 1):
        C.box((0.02, 0.05, 0.02), (0.14, 0.05 * s, 0.08), M["lava2"], head, bevel=0.0)
    for i in range(9):  # laurel crown
        a = -1.6 + i * 0.4
        C.box((0.07, 0.03, 0.025), (0.13 * math.cos(a), 0.15 * math.sin(a), 0.22), M["gold"], head, bevel=0.005,
              rot=(0, 0.5, a))
    arms = []
    for s in (-1, 1):
        sh = C.empty("arm", (0.0, 0.56 * s, 0.78), body)
        C.wedge((0.22, 0.22, 0.42), (0.06, 0.02 * s, -0.24), M["skin"], sh, taper=(0.85, 0.85), bevel=0.04)
        C.box((0.26, 0.26, 0.3), (0.12, 0.04 * s, -0.58), M["gold"], sh, bevel=0.05)  # gauntlet
        _cracks(sh, M, [(0.13, 0.0, -0.1), (0.13, 0.05, -0.3)], w=0.016)
        arms.append((sh, s))
    hammer = C.empty("hammer", (0.18, 0.0, -0.75), arms[0][0])  # right hand (s=-1)
    C.tube_between((-0.25, 0, 0), (1.05, 0, 0), 0.05, M["bronze"], hammer)
    C.box((0.42, 0.42, 0.7), (1.15, 0, 0), M["stone"], hammer, bevel=0.04, rot=(0, 0, 0))
    for z in (0.3, -0.3):
        C.box((0.44, 0.44, 0.07), (1.15, 0, z), M["gold"], hammer, bevel=0.01)
    legs = []
    for s in (-1, 1):
        hip = C.empty("hip", (0.0, 0.24 * s, -0.25), body)
        L(hip, (0, 0, 0), (0.06, 0.02 * s, -0.55), 0.13, 0.11, M["skin"])
        knee = C.empty("knee", (0.06, 0.02 * s, -0.55), hip)
        C.wedge((0.26, 0.26, 0.5), (0.02, 0, -0.26), M["gold"], knee, taper=(0.85, 0.85), bevel=0.04)
        C.box((0.38, 0.24, 0.1), (0.07, 0, -0.52), M["skin"], knee, bevel=0.03)
        legs.append((hip, knee, s))
    return root, {"body": body, "arms": arms, "hammer": hammer, "legs": legs}


def talos_walk(R, t):
    p = t * 2 * math.pi
    for hip, knee, s in R["legs"]:
        q = p + (0 if s > 0 else math.pi)
        hip.rotation_euler = (0, -0.35 * math.sin(q), 0)
        knee.rotation_euler = (0, 0.45 * max(0.0, math.cos(q)), 0)
    R["body"].location.z = 1.35 + 0.05 * math.cos(2 * p)
    R["body"].rotation_euler = (0.04 * math.sin(p), 0.05, 0)
    for sh, s in R["arms"]:
        sh.rotation_euler = (0, 0.25 * math.sin(p + (0 if s > 0 else math.pi)), 0)


def talos_slam(R, t):
    if t < 0.55:
        k = math.sin(t / 0.55 * math.pi / 2)
        arm, lean = -2.7 * k, -0.15 * k
    elif t < 0.7:
        k = (t - 0.55) / 0.15
        arm, lean = -2.7 + 3.4 * k, -0.15 + 0.55 * k
    else:
        k = (t - 0.7) / 0.3
        arm, lean = 0.7 - 0.7 * k, 0.4 * (1 - k)
    for sh, s in R["arms"]:
        sh.rotation_euler = (0, arm if s < 0 else arm * 0.6, 0)
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location.z = 1.35 - 0.12 * max(0.0, lean)
    for hip, knee, s in R["legs"]:
        hip.rotation_euler = (0, -0.25 * s, 0)
        knee.rotation_euler = (0, 0.3, 0)


ENEMIES = {
    # name: (builder, frame (w, h, origin), {anim: (frames, pose_fn)})
    "hoplite": (hoplite, (360, 360, (180, 272)), {"walk": (8, hoplite_walk), "attack": (6, hoplite_thrust)}),
    "votary": (votary, (300, 340, (150, 270)), {"float": (6, votary_glide), "attack": (6, votary_swing)}, {"dirs": 8}),
    "cinder": (cinder, (300, 250, (150, 175)), {"run": (8, cinder_run), "attack": (6, cinder_bite)}),
    "amphora": (amphora, (230, 240, (115, 190)), {"walk": (6, amphora_walk), "attack": (6, amphora_spit)}, {"dirs": 8}),
    "warden": (warden, (420, 440, (210, 330)), {"walk": (8, warden_walk), "attack": (7, warden_chop)}, {"dirs": 8}),
    "talos": (talos, (400, 430, (200, 320)), {"walk": (8, talos_walk), "attack": (7, talos_slam)}, {"dirs": 8}),
}


def render_enemy(name, threads=0):
    build, (fw, fh, org), anims = ENEMIES[name][:3]
    dirs = (ENEMIES[name][3] if len(ENEMIES[name]) > 3 else {}).get("dirs", DIRS)
    for anim, (nf, pose) in anims.items():
        C.reset_scene()
        C.set_threads(threads)
        C.setup_lights()
        M = materials()
        root, R = build(M)
        C.setup_camera(fw, fh, org)
        sw = C.SheetWriter("enemies", "%s_%s" % (name, anim), fw, fh, org, dirs, nf,
                           meta={"dirs": dirs, "frames": nf, "anim": anim})
        for d in range(dirs):
            root.rotation_euler = (0, 0, C.yaw_for_ground_angle(d * 2 * math.pi / dirs))
            for f in range(nf):
                pose(R, f / nf)
                sw.put(d, f, C.render_stylized())
            print(name, anim, "dir", d, flush=True)
        sw.save()


def preview(names, out="/tmp/ashen_preview.png"):
    """One contact sheet: each enemy at 3 directions, move frame 0 and the attack's strike."""
    import numpy as np
    from PIL import Image
    tiles = []
    for name in names:
        build, (fw, fh, org), anims = ENEMIES[name][:3]
        row = []
        for anim, (nf, pose) in anims.items():
            C.reset_scene()
            C.setup_lights()
            M = materials()
            root, R = build(M)
            C.setup_camera(fw, fh, org)
            for d in (2, 4, 7) if anim != "attack" else (4,):
                root.rotation_euler = (0, 0, C.yaw_for_ground_angle(d * 2 * math.pi / DIRS))
                pose(R, 0.0 if anim != "attack" else 0.62)
                img = C.render_stylized()["color"]
                if img.dtype != np.uint8:
                    img = (np.clip(img, 0, 1) * 255).astype(np.uint8)
                row.append(Image.fromarray(img))
        tiles.append(row)
    w = max(sum(t.width for t in r) for r in tiles)
    h = sum(max(t.height for t in r) for r in tiles)
    sheet = Image.new("RGBA", (w, h), (70, 60, 70, 255))
    y = 0
    for r in tiles:
        x = 0
        for t in r:
            sheet.alpha_composite(t.convert("RGBA"), (x, y))
            x += t.width
        y += max(t.height for t in r)
    sheet.save(out)
    print("wrote", out)


if __name__ == "__main__":
    what = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ENEMIES.keys())
    if what and what[0] == "preview":
        preview(what[1:] or list(ENEMIES.keys()))
    else:
        threads = 0
        for a in list(what):
            if a.startswith("threads="):
                threads = int(a[8:])
                what.remove(a)
        for n in what or list(ENEMIES.keys()):
            render_enemy(n, threads)

"""Underworld enemy roster, ink/cel-shaded, 16 directions, one sheet per animation
(move, attack, idle, hit; the boss has move and attack only).

Gameplay roles (ids in data/enemies stay stable):
  hound  -> mite     fast flanking swarmer, pounce bite
  witch  -> spitter  floating caster, crystal shard volleys
  legion -> brute    shield-wall heavy, overhead sword slam
  skull  -> bloater  flying flaming skull that detonates
"""
import math
import random
import common as C  # noqa: E402  (imports bpy, which provides mathutils)
from mathutils import Vector

DIRS = 16


def materials():
    return {
        "fur": C.mat("e_fur", (0.11, 0.09, 0.1), rough=0.8),
        "fur2": C.mat("e_fur2", (0.2, 0.12, 0.12), rough=0.8),
        "ember": C.mat("e_ember", (0.9, 0.3, 0.08), emit=(1.0, 0.38, 0.1), emit_strength=6),
        "eye_r": C.mat("e_eye_r", (1.0, 0.15, 0.1), emit=(1.0, 0.2, 0.12), emit_strength=9),
        "bone": C.mat("e_bone", (0.86, 0.8, 0.66), rough=0.5),
        "bone_dk": C.mat("e_bone_dk", (0.52, 0.46, 0.36), rough=0.6),
        "teeth": C.mat("e_teeth", (0.95, 0.92, 0.82), rough=0.4),
        "robe": C.mat("e_robe", (0.5, 0.06, 0.2), rough=0.7),
        "robe_dk": C.mat("e_robe_dk", (0.22, 0.05, 0.16), rough=0.75),
        "mask": C.mat("e_mask", (0.9, 0.86, 0.8), rough=0.4),
        "gold": C.mat("e_gold", (0.95, 0.66, 0.22), metal=1.0, rough=0.25),
        "bronze": C.mat("e_bronze", (0.36, 0.25, 0.12), metal=0.6, rough=0.45),
        "steel": C.mat("e_steel", (0.62, 0.66, 0.7), metal=0.9, rough=0.25),
        "crest": C.mat("e_crest", (0.75, 0.08, 0.07), rough=0.7),
        "rag": C.mat("e_rag", (0.07, 0.22, 0.2), rough=0.85),
        "orb": C.mat("e_orb", (1.0, 0.2, 0.25), emit=(1.0, 0.22, 0.3), emit_strength=8),
        "ghost": C.mat("e_ghost", (0.35, 1.0, 0.6), emit=(0.4, 1.0, 0.6), emit_strength=7),
        "ghost2": C.mat("e_ghost2", (0.2, 0.85, 0.5), emit=(0.25, 0.95, 0.5), emit_strength=4),
        "dark": C.mat("e_dark", (0.04, 0.03, 0.04), rough=0.9),
        "chitin": C.mat("e_chitin", (0.2, 0.07, 0.26), rough=0.55),
        "chitin2": C.mat("e_chitin2", (0.36, 0.13, 0.43), rough=0.5),
        "plate": C.mat("e_plate", (0.9, 0.64, 0.12), metal=0.35, rough=0.5),
        "heart": C.mat("e_heart", (1.0, 0.62, 0.15), emit=(1.0, 0.58, 0.12), emit_strength=8),
        "heart2": C.mat("e_heart2", (1.0, 0.42, 0.08), emit=(1.0, 0.4, 0.06), emit_strength=4),
        "hex": C.mat("e_hex", (1.0, 0.25, 0.9), emit=(1.0, 0.22, 0.85), emit_strength=7),
        "ivory": C.mat("e_ivory", (0.92, 0.86, 0.72), rough=0.45),
    }


def _limb(parent, p0, p1, r0, r1, mat, name="limb"):
    C.tube_between(p0, p1, r0, mat, parent, r2=r1, name=name)
    C.sphere(r1 * 1.1, p1, mat, parent, segs=10)


# =================================================================== HELLHOUND

def hound(M):
    root = C.empty("hound")
    body = C.empty("body", (0, 0, 0.62), root)
    C.sphere(0.24, (0.16, 0, 0.02), M["fur"], body, scale=(1.35, 1.0, 1.1), subsurf=1)
    C.sphere(0.2, (-0.26, 0, 0.0), M["fur"], body, scale=(1.35, 0.9, 0.95), subsurf=1)
    for i in range(6):  # spiky mane along the spine
        x = 0.3 - i * 0.12
        C.cyl(0.06, 0.24 - i * 0.02, (x, 0, 0.24 - i * 0.015), M["fur2"], body, r2=0.0, verts=6,
              rot=(0, -0.9, 0), smooth=False)
    for s in (-1, 1):  # glowing ember cracks on the flanks
        C.box((0.34, 0.01, 0.03), (0.0, 0.19 * s, 0.04), M["ember"], body, bevel=0.0, rot=(0.0, 0.3, 0.1 * s))
        C.box((0.2, 0.01, 0.025), (-0.24, 0.17 * s, -0.02), M["ember"], body, bevel=0.0, rot=(0.0, -0.4, 0))
    head = C.empty("head", (0.46, 0, 0.12), body)
    C.wedge((0.3, 0.22, 0.2), (0.0, 0, 0.0), M["fur"], head, taper=(0.8, 0.8), bevel=0.05)
    C.wedge((0.24, 0.15, 0.12), (0.2, 0, -0.03), M["fur2"], head, taper=(0.7, 0.7), bevel=0.03)
    jaw = C.empty("jaw", (0.08, 0, -0.07), head)
    C.wedge((0.24, 0.13, 0.06), (0.11, 0, -0.02), M["fur2"], jaw, taper=(0.8, 0.8), bevel=0.02)
    for s in (-1, 1):
        C.sphere(0.035, (0.12, 0.08 * s, 0.05), M["eye_r"], head, segs=8)
        C.cyl(0.04, 0.2, (-0.06, 0.08 * s, 0.14), M["bone"], head, r2=0.0, verts=8, rot=(0.4 * s, -0.7, 0))
        C.cyl(0.014, 0.06, (0.27, 0.04 * s, -0.08), M["teeth"], head, r2=0.0, verts=6, rot=(math.pi, 0, 0))
        C.cyl(0.012, 0.05, (0.2, 0.04 * s, 0.0), M["teeth"], jaw, r2=0.0, verts=6)
    legs = []
    for (x, front) in ((0.24, True), (-0.3, False)):
        for s in (-1, 1):
            hip = C.empty("hip", (x, 0.13 * s, -0.08), body)
            knee_p = Vector((0.06 if front else -0.08, 0.02 * s, -0.26))
            _limb(hip, (0, 0, 0), knee_p, 0.07 if front else 0.08, 0.05, M["fur"])
            knee = C.empty("knee", knee_p, hip)
            paw_p = Vector((-0.04 if front else 0.08, 0, -0.27))
            _limb(knee, (0, 0, 0), paw_p, 0.045, 0.04, M["fur"])
            C.box((0.12, 0.08, 0.05), paw_p + Vector((0.04, 0, -0.02)), M["fur2"], knee, bevel=0.02)
            legs.append((hip, knee, front, s))
    tail = C.empty("tail", (-0.48, 0, 0.06), body)
    _limb(tail, (0, 0, 0), (-0.22, 0, 0.16), 0.05, 0.03, M["fur"])
    C.cyl(0.07, 0.22, (-0.3, 0, 0.26), M["ember"], tail, r2=0.0, verts=8, rot=(0, -0.6, 0))
    return root, {"body": body, "head": head, "jaw": jaw, "legs": legs, "tail": tail}


def hound_run(R, t):
    p = t * 2 * math.pi
    for hip, knee, front, s in R["legs"]:
        q = p + (0.0 if front else math.pi * 0.9) + (0.25 if s > 0 else 0.0)
        hip.rotation_euler = (0, -0.75 * math.sin(q), 0)
        knee.rotation_euler = (0, (0.5 if front else -0.6) * max(0.0, math.cos(q)), 0)
    R["body"].location.z = 0.62 + 0.05 * math.cos(2 * p)
    R["body"].rotation_euler = (0, 0.09 * math.sin(p), 0)
    R["head"].rotation_euler = (0, -0.08 * math.sin(p), 0)
    R["jaw"].rotation_euler = (0, 0.15 + 0.1 * math.sin(p * 2), 0)
    R["tail"].rotation_euler = (0.3 * math.sin(p), 0.2, 0)


def hound_bite(R, t):
    # crouch (telegraph) -> leap with jaws open -> land
    if t < 0.45:
        k = t / 0.45
        z, pitch, fwd, jaw, leg = 0.62 - 0.14 * k, 0.15 * k, -0.05 * k, 0.2 + 0.4 * k, 0.4 * k
    elif t < 0.75:
        k = (t - 0.45) / 0.3
        z, pitch, fwd, jaw, leg = 0.48 + 0.22 * math.sin(k * math.pi), 0.15 - 0.35 * k, -0.05 + 0.4 * k, 0.6 - 0.5 * k, -0.9
    else:
        k = (t - 0.75) / 0.25
        z, pitch, fwd, jaw, leg = 0.62, -0.2 * (1 - k), 0.35 * (1 - k), 0.1, 0.0
    R["body"].location = (fwd, 0, z)
    R["body"].rotation_euler = (0, pitch, 0)
    R["jaw"].rotation_euler = (0, jaw, 0)
    for hip, knee, front, s in R["legs"]:
        hip.rotation_euler = (0, leg if front else -leg * 0.6, 0)
        knee.rotation_euler = (0, 0.4 if front else -0.5, 0)


def hound_idle(R, t):
    # standing, flanks heaving, head low and sweeping (sniffing for the hunter), panting
    p = t * 2 * math.pi
    for hip, knee, front, s in R["legs"]:
        hip.rotation_euler = (0, 0.06 if front else -0.05, 0)
        knee.rotation_euler = (0, 0.12 if front else -0.18, 0)
    R["body"].location = (0, 0, 0.6 + 0.012 * math.sin(p))
    R["body"].rotation_euler = (0, 0.04 + 0.015 * math.sin(p), 0)
    R["head"].rotation_euler = (0, 0.14 + 0.05 * math.sin(p * 2), 0.2 * math.sin(p))
    R["jaw"].rotation_euler = (0, 0.22 + 0.14 * math.sin(p * 2), 0)
    R["tail"].rotation_euler = (0.3 * math.sin(p), 0.25, 0)


# hit reaction keys (also the stagger: frames 1-2 alternate while dazed):
# the blow lands, recoil, reeling, recovering
HOUND_HIT = (
    dict(fwd=-0.12, z=0.64, pitch=-0.25, roll=0.0, head=(-0.35, 0.0), jaw=0.55, fl=0.35, bl=0.3),
    dict(fwd=-0.16, z=0.55, pitch=-0.08, roll=-0.12, head=(-0.1, 0.4), jaw=0.4, fl=0.1, bl=0.5),
    dict(fwd=-0.12, z=0.54, pitch=0.12, roll=0.25, head=(0.35, -0.25), jaw=0.3, fl=-0.2, bl=0.35),
    dict(fwd=-0.05, z=0.6, pitch=0.0, roll=0.05, head=(0.05, 0.0), jaw=0.2, fl=0.05, bl=0.05),
)


def hound_hit(R, t):
    k = HOUND_HIT[int(round(t * len(HOUND_HIT))) % len(HOUND_HIT)]
    for hip, knee, front, s in R["legs"]:
        hip.rotation_euler = (0.08 * s, k["fl"] if front else -k["bl"], 0)
        knee.rotation_euler = (0, 0.3 if front else -0.4, 0)
    R["body"].location = (k["fwd"], 0, k["z"])
    R["body"].rotation_euler = (k["roll"], k["pitch"], 0)
    R["head"].rotation_euler = (0, k["head"][0], k["head"][1])
    R["jaw"].rotation_euler = (0, k["jaw"], 0)
    R["tail"].rotation_euler = (0.2, -0.3, 0)


# =================================================================== HEX WITCH

def witch(M):
    root = C.empty("witch")
    body = C.empty("body", (0, 0, 0.55), root)
    C.cyl(0.42, 1.0, (0, 0, 0.35), M["robe"], body, r2=0.16, verts=24, bevel=0.02)
    C.torus(0.4, 0.035, (0, 0, -0.1), M["gold"], body, seg=28, mseg=6)
    rng = random.Random(5)
    for i in range(9):  # tattered hem
        a = i * 2 * math.pi / 9
        C.box((0.16, 0.04, 0.16), (0.41 * math.cos(a), 0.41 * math.sin(a), -0.17 - rng.random() * 0.04), M["robe_dk"],
              body, bevel=0.01, rot=(0.0, 0.5, a))
    C.wedge((0.26, 0.36, 0.38), (0, 0, 0.98), M["robe_dk"], body, taper=(0.75, 0.7), bevel=0.04)
    cape = C.empty("cape", (-0.1, 0, 1.12), body)
    C.wedge((0.05, 0.7, 1.25), (-0.08, 0, -0.55), M["robe"], cape, taper=(1.0, 0.55), bevel=0.02)
    for s in (-1, 1):
        C.sphere(0.12, (0, 0.2 * s, 1.14), M["gold"], body, scale=(1.1, 1.0, 0.6))
        C.cyl(0.04, 0.2, (0, 0.27 * s, 1.24), M["gold"], body, r2=0.0, verts=6, rot=(0.6 * s, 0, 0))
    head = C.empty("head", (0.02, 0, 1.36), body)
    C.sphere(0.15, (-0.03, 0, 0.02), M["robe_dk"], head, scale=(1.0, 1.0, 1.15))  # hood
    C.sphere(0.11, (0.05, 0, 0.0), M["mask"], head, scale=(0.8, 0.85, 1.05))  # mask
    for s in (-1, 1):
        C.box((0.02, 0.035, 0.012), (0.14, 0.04 * s, 0.03), M["orb"], head, bevel=0.0)
        C.cyl(0.03, 0.28, (0.0, 0.09 * s, 0.2), M["gold"], head, r2=0.0, verts=8, rot=(-0.45 * s, -0.15, 0))
    C.torus(0.2, 0.014, (-0.1, 0, 0.12), M["gold"], head, rot=(0, math.pi / 2 - 0.2, 0), seg=28, mseg=6)  # halo
    for i in range(7):
        a = -math.pi * 0.9 + i * (math.pi * 1.8 / 6)
        C.cyl(0.018, 0.1, (-0.1, 0.24 * math.cos(a), 0.12 + 0.24 * math.sin(a)), M["gold"], head, r2=0.0, verts=6,
              rot=(-a + math.pi / 2, 0, 0))
    arm = C.empty("arm", (0.05, -0.22, 1.12), body)
    _limb(arm, (0, 0, 0), (0.34, -0.06, -0.1), 0.06, 0.05, M["robe_dk"])
    orb = C.empty("orb", (0.42, -0.07, -0.1), arm)
    C.sphere(0.09, (0, 0, 0), M["orb"], orb, segs=14)
    C.torus(0.12, 0.012, (0, 0, 0), M["gold"], orb, rot=(0.5, 0.3, 0), seg=20, mseg=6)
    arm2 = C.empty("arm2", (0.0, 0.22, 1.12), body)
    _limb(arm2, (0, 0, 0), (0.12, 0.1, -0.32), 0.06, 0.05, M["robe_dk"])
    return root, {"body": body, "cape": cape, "arm": arm, "orb": orb, "head": head}


def witch_float(R, t):
    p = t * 2 * math.pi
    R["body"].location.z = 0.55 + 0.07 * math.sin(p)
    R["cape"].rotation_euler = (0.06 * math.sin(p + 1), 0.25 + 0.08 * math.sin(p), 0)
    R["arm"].rotation_euler = (0, 0.1 * math.sin(p), 0)
    s = 1.0 + 0.1 * math.sin(p * 2)
    R["orb"].scale = (s, s, s)


def witch_cast(R, t):
    if t < 0.55:
        k = t / 0.55
        arm, orb, lean = -1.4 * k, 1.0 + 0.6 * k, -0.15 * k
    elif t < 0.72:
        k = (t - 0.55) / 0.17
        arm, orb, lean = -1.4 + 1.7 * k, 1.6 - 0.4 * k, -0.15 + 0.3 * k
    else:
        k = (t - 0.72) / 0.28
        arm, orb, lean = 0.3 * (1 - k), 1.2 - 0.2 * k, 0.15 * (1 - k)
    R["arm"].rotation_euler = (0, arm, 0)
    R["orb"].scale = (orb, orb, orb)
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location.z = 0.55
    R["cape"].rotation_euler = (0, 0.3 + 0.2 * k, 0)


def witch_idle(R, t):
    # hovering in place: a slow bob and turn, hands weaving over the orb, the cape stirring
    p = t * 2 * math.pi
    R["body"].location = (0, 0, 0.55 + 0.05 * math.sin(p))
    R["body"].rotation_euler = (0.03 * math.sin(p + 1), 0.02, 0.06 * math.sin(p))
    R["head"].rotation_euler = (0, 0.05 * math.sin(p + 0.5), 0.14 * math.sin(p))
    R["cape"].rotation_euler = (0.08 * math.sin(p + 1), 0.22 + 0.1 * math.sin(p), 0)
    R["arm"].rotation_euler = (0.15 * math.sin(p), -0.25 + 0.2 * math.sin(p + 1.2), 0)
    s = 1.0 + 0.15 * math.sin(p * 2)
    R["orb"].scale = (s, s, s)


WITCH_HIT = (
    dict(z=0.62, roll=0.0, pitch=-0.32, head=-0.3, arm=-0.8, orb=0.7, cape=0.65),
    dict(z=0.56, roll=0.16, pitch=-0.15, head=-0.1, arm=-0.3, orb=0.8, cape=0.5),
    dict(z=0.45, roll=-0.12, pitch=0.25, head=0.32, arm=0.5, orb=0.6, cape=0.15),
    dict(z=0.52, roll=0.03, pitch=0.05, head=0.05, arm=0.0, orb=0.95, cape=0.3),
)


def witch_hit(R, t):
    k = WITCH_HIT[int(round(t * len(WITCH_HIT))) % len(WITCH_HIT)]
    R["body"].location = (0, 0, k["z"])
    R["body"].rotation_euler = (k["roll"], k["pitch"], 0)
    R["head"].rotation_euler = (0, k["head"], 0)
    R["cape"].rotation_euler = (0, k["cape"], 0)
    R["arm"].rotation_euler = (0, k["arm"], 0)
    R["orb"].scale = (k["orb"],) * 3


# =================================================================== SHADE LEGIONNAIRE

def legion(M):
    root = C.empty("legion")
    body = C.empty("body", (0, 0, 1.15), root)
    # ribcage glimpsed under the cuirass, ghost fire inside
    C.sphere(0.2, (-0.02, 0, 0.32), M["ghost2"], body, scale=(1.0, 1.2, 1.2))
    C.wedge((0.36, 0.56, 0.5), (0.02, 0, 0.38), M["bronze"], body, taper=(0.85, 0.8), bevel=0.05)
    for z in (0.22, 0.38, 0.54):
        C.box((0.38, 0.58, 0.025), (0.02, 0, z), M["gold"], body, bevel=0.008)
    C.box((0.22, 0.5, 0.3), (0, 0, 0.02), M["rag"], body, bevel=0.03)  # tunic
    for i in range(6):  # pteruges (leather strips)
        a = -1.2 + i * 0.48
        C.box((0.06, 0.1, 0.32), (0.22 * math.cos(a), 0.26 * math.sin(a), -0.16), M["bronze"], body, bevel=0.01,
              rot=(0, 0, a))
    for s in (-1, 1):
        C.sphere(0.17, (0, 0.34 * s, 0.6), M["bronze"], body, scale=(1.2, 1.0, 0.7))
        C.torus(0.15, 0.015, (0, 0.34 * s, 0.6), M["gold"], body, rot=(0.4 * s, 0, 0), seg=20, mseg=6)
    head = C.empty("head", (0.04, 0, 0.84), body)
    C.sphere(0.15, (0, 0, 0), M["bone"], head, scale=(1.1, 0.95, 1.1))
    for s in (-1, 1):
        C.sphere(0.04, (0.12, 0.05 * s, 0.02), M["ghost"], head, segs=8)
    C.box((0.08, 0.14, 0.05), (0.12, 0, -0.1), M["bone_dk"], head, bevel=0.015)  # jaw
    helm = C.empty("helm", (0, 0, 0.04), head)
    C.sphere(0.18, (-0.01, 0, 0.03), M["bronze"], helm, scale=(1.1, 1.0, 1.05))
    C.box((0.03, 0.08, 0.2), (0.16, 0.08, -0.05), M["bronze"], helm, bevel=0.01)
    C.box((0.03, 0.08, 0.2), (0.16, -0.08, -0.05), M["bronze"], helm, bevel=0.01)
    C.box((0.42, 0.06, 0.16), (-0.04, 0, 0.24), M["crest"], helm, bevel=0.03)
    C.box((0.44, 0.07, 0.03), (-0.04, 0, 0.16), M["gold"], helm, bevel=0.008)
    # shield arm (left) — the tower shield covers the front: this IS the frontal armour
    sh = C.empty("shield_arm", (0.1, 0.36, 0.5), body)
    _limb(sh, (0, 0, 0), (0.28, -0.05, -0.28), 0.06, 0.05, M["bone"])
    shield = C.empty("shield", (0.42, -0.12, -0.32), sh)
    C.box((0.08, 0.62, 1.1), (0, 0, 0), M["bronze"], shield, bevel=0.04)
    C.box((0.085, 0.66, 0.05), (0, 0, 0.53), M["gold"], shield, bevel=0.01)
    C.box((0.085, 0.66, 0.05), (0, 0, -0.53), M["gold"], shield, bevel=0.01)
    C.torus(0.16, 0.025, (0.05, 0, 0.08), M["gold"], shield, rot=(0, math.pi / 2, 0), seg=24, mseg=6)
    C.sphere(0.08, (0.06, 0, 0.08), M["ghost"], shield, segs=12, scale=(0.5, 1, 1))
    # sword arm (right)
    sw = C.empty("sword_arm", (0.0, -0.36, 0.52), body)
    _limb(sw, (0, 0, 0), (0.2, -0.08, -0.4), 0.06, 0.05, M["bone"])
    blade = C.empty("blade", (0.22, -0.08, -0.44), sw)
    C.box((0.08, 0.1, 0.04), (0, 0, 0), M["gold"], blade, bevel=0.01)
    C.box((0.86, 0.09, 0.02), (0.48, 0, 0), M["steel"], blade, bevel=0.008)
    C.box((0.84, 0.012, 0.025), (0.48, 0, 0), M["ghost2"], blade, bevel=0.0)
    legs = []
    for s in (-1, 1):
        hip = C.empty("hip", (-0.02, 0.15 * s, -0.12), body)
        _limb(hip, (0, 0, 0), (0.04, 0.02 * s, -0.48), 0.07, 0.055, M["bone"])
        knee = C.empty("knee", (0.04, 0.02 * s, -0.48), hip)
        _limb(knee, (0, 0, 0), (-0.02, 0, -0.46), 0.05, 0.045, M["bone"])
        C.wedge((0.12, 0.13, 0.36), (0.04, 0, -0.22), M["bronze"], knee, taper=(0.8, 0.85), bevel=0.02)
        C.box((0.24, 0.12, 0.07), (0.05, 0, -0.5), M["bronze"], knee, bevel=0.02)
        legs.append((hip, knee, s))
    return root, {"body": body, "head": head, "sh": sh, "sw": sw, "legs": legs}


def legion_walk(R, t):
    p = t * 2 * math.pi
    for hip, knee, s in R["legs"]:
        q = p + (0 if s > 0 else math.pi)
        hip.rotation_euler = (0, -0.42 * math.sin(q), 0)
        knee.rotation_euler = (0, 0.5 * max(0.0, math.cos(q)), 0)
    R["body"].location.z = 1.15 + 0.04 * math.cos(2 * p)
    R["body"].rotation_euler = (0.04 * math.sin(p), 0.06, 0)
    R["sw"].rotation_euler = (0, 0.25 * math.sin(p), 0)
    R["sh"].rotation_euler = (0, 0.05 * math.sin(p), 0)


def legion_slam(R, t):
    # sword raised overhead (telegraph) -> smash -> recover; shield stays up
    if t < 0.5:
        k = math.sin(t / 0.5 * math.pi / 2)
        arm, lean = -2.6 * k, -0.2 * k
    elif t < 0.65:
        k = (t - 0.5) / 0.15
        arm, lean = -2.6 + 3.1 * k, -0.2 + 0.5 * k
    else:
        k = (t - 0.65) / 0.35
        arm, lean = 0.5 - 0.5 * k, 0.3 * (1 - k)
    R["sw"].rotation_euler = (0, arm, 0)
    R["body"].rotation_euler = (0, lean, 0)
    R["body"].location.z = 1.15 - 0.1 * max(0.0, lean)
    R["sh"].rotation_euler = (0, -0.1, 0)
    for hip, knee, s in R["legs"]:
        hip.rotation_euler = (0, -0.25 * s, 0)
        knee.rotation_euler = (0, 0.25, 0)


def legion_idle(R, t):
    # on guard: feet apart, shield up, the sword low and restless, the skull turning
    p = t * 2 * math.pi
    for hip, knee, s in R["legs"]:
        hip.rotation_euler = (0.06 * s, -0.14 if s > 0 else 0.12, 0)
        knee.rotation_euler = (0, 0.12, 0)
    R["body"].location = (0, 0, 1.14 + 0.012 * math.sin(p))
    R["body"].rotation_euler = (0.02 * math.sin(p), 0.05 + 0.015 * math.sin(p), 0)
    R["head"].rotation_euler = (0, 0.03 * math.sin(p + 1), 0.18 * math.sin(p))
    R["sw"].rotation_euler = (0, 0.18 + 0.1 * math.sin(p + 0.6), 0)
    R["sh"].rotation_euler = (0, -0.05 + 0.03 * math.sin(p), 0)


# the reeling frame drops the shield: a staggered Legionnaire is open
LEGION_HIT = (
    dict(z=1.12, lean=-0.25, head=-0.3, sh=(0.3, 0.35), sw=-0.6, hips=(-0.1, 0.35), knee=0.15),
    dict(z=1.08, lean=-0.1, head=-0.05, sh=(0.2, 0.3), sw=-0.2, hips=(-0.15, 0.3), knee=0.3),
    dict(z=1.02, lean=0.25, head=0.35, sh=(0.1, 0.65), sw=0.45, hips=(-0.2, 0.2), knee=0.45),
    dict(z=1.12, lean=0.05, head=0.05, sh=(0.0, 0.05), sw=0.15, hips=(-0.12, 0.12), knee=0.15),
)


def legion_hit(R, t):
    k = LEGION_HIT[int(round(t * len(LEGION_HIT))) % len(LEGION_HIT)]
    for hip, knee, s in R["legs"]:
        hip.rotation_euler = (0.05 * s, k["hips"][0] if s > 0 else k["hips"][1], 0)
        knee.rotation_euler = (0, k["knee"], 0)
    R["body"].location = (0, 0, k["z"])
    R["body"].rotation_euler = (0, k["lean"], 0)
    R["head"].rotation_euler = (0, k["head"], 0)
    R["sh"].rotation_euler = (k["sh"][0], k["sh"][1], 0)
    R["sw"].rotation_euler = (0, k["sw"], 0)


# =================================================================== FLAMING SKULL

def skull(M):
    root = C.empty("skull")
    body = C.empty("body", (0, 0, 1.2), root)
    C.sphere(0.27, (0, 0, 0.04), M["bone"], body, scale=(1.15, 0.95, 1.0), subsurf=1)
    C.box((0.18, 0.3, 0.16), (0.16, 0, -0.1), M["bone"], body, bevel=0.05)
    for s in (-1, 1):
        C.sphere(0.075, (0.24, 0.1 * s, 0.03), M["dark"], body, segs=12)
        C.sphere(0.035, (0.27, 0.1 * s, 0.03), M["ghost"], body, segs=8)
    C.cyl(0.03, 0.06, (0.31, 0, -0.06), M["dark"], body, r2=0.0, verts=6, rot=(0, math.pi / 2, 0))
    for i in range(6):
        C.box((0.03, 0.035, 0.05), (0.27, -0.09 + i * 0.036, -0.17), M["teeth"], body, bevel=0.005)
    jaw = C.empty("jaw", (0.08, 0, -0.18), body)
    C.box((0.2, 0.28, 0.06), (0.1, 0, -0.03), M["bone_dk"], jaw, bevel=0.025)
    for i in range(5):
        C.box((0.03, 0.035, 0.045), (0.19, -0.07 + i * 0.035, 0.015), M["teeth"], jaw, bevel=0.005)
    flames = C.empty("flames", (0, 0, 0), body)
    return root, {"body": body, "jaw": jaw, "flames": flames, "M": M}


def _skull_flames(R, t, power):
    for ob in list(R["flames"].children):
        C.bpy.data.objects.remove(ob, do_unlink=True)
    rng = random.Random(int(t * 1000) + 7)
    M = R["M"]
    for i in range(11):
        a = i * 2 * math.pi / 11 + rng.uniform(-0.2, 0.2)
        r = 0.22 + rng.uniform(0, 0.05)
        h = (0.28 + rng.uniform(0, 0.22)) * power
        pos = (-0.06 + r * 0.6 * math.cos(a) - 0.05, r * math.sin(a), 0.16 + 0.08 * math.cos(a))
        C.cyl(0.08 * power, h, pos, M["ghost2"] if i % 3 else M["ghost"], R["flames"], r2=0.0, verts=8,
              rot=(rng.uniform(-0.3, 0.3), -0.9 + rng.uniform(-0.25, 0.25), 0))
    for i in range(3):  # trailing tail
        C.cyl(0.12 * power * (1 - i * 0.25), 0.36 * power, (-0.28 - i * 0.16, rng.uniform(-0.05, 0.05), 0.1 + i * 0.05),
              M["ghost2"], R["flames"], r2=0.0, verts=8, rot=(0, -1.25, 0))


def skull_fly(R, t):
    p = t * 2 * math.pi
    R["body"].location.z = 1.2 + 0.07 * math.sin(p)
    R["body"].rotation_euler = (0.08 * math.sin(p), 0.05, 0)
    R["jaw"].rotation_euler = (0, 0.12 + 0.12 * max(0.0, math.sin(p * 2)), 0)
    _skull_flames(R, t, 1.0)


def skull_prime(R, t):
    p = t * 2 * math.pi
    R["body"].location = (0.03 * math.sin(p * 3), 0.03 * math.cos(p * 5), 1.2)
    R["jaw"].rotation_euler = (0, 0.55, 0)
    _skull_flames(R, t + 0.37, 1.45)


def skull_idle(R, t):
    # hovering in place, bobbing and looking about, jaw chattering, the flames flickering
    p = t * 2 * math.pi
    R["body"].location = (0, 0, 1.2 + 0.05 * math.sin(p))
    R["body"].rotation_euler = (0.06 * math.sin(p), 0.04, 0.12 * math.sin(p))
    R["jaw"].rotation_euler = (0, 0.1 + 0.16 * max(0.0, math.sin(p * 3)), 0)
    _skull_flames(R, t + 0.11, 0.9)


SKULL_HIT = (
    dict(fwd=-0.1, z=1.26, rot=(0.0, -0.5, 0.0), jaw=0.5, fire=0.7),
    dict(fwd=-0.14, z=1.22, rot=(0.3, -0.2, 0.2), jaw=0.4, fire=0.8),
    dict(fwd=-0.1, z=1.1, rot=(0.5, 0.2, 0.45), jaw=0.35, fire=0.6),
    dict(fwd=-0.04, z=1.18, rot=(0.08, 0.0, 0.08), jaw=0.15, fire=1.0),
)


def skull_hit(R, t):
    i = int(round(t * len(SKULL_HIT))) % len(SKULL_HIT)
    k = SKULL_HIT[i]
    R["body"].location = (k["fwd"], 0, k["z"])
    R["body"].rotation_euler = k["rot"]
    R["jaw"].rotation_euler = (0, k["jaw"], 0)
    _skull_flames(R, 0.53 + i * 0.17, k["fire"])


# =================================================================== TITAN: ARACHNE (boss)
# The owner's own design: a colossal spider (~7 m across) of purple chitin with glowing
# magenta cracks, a bone skull mask with magenta eyes and two great ivory tusks, huge
# yellow-gold plates arching along its back, and an amber heart glowing out of the rear
# of the abdomen and through its belly (the weak point).

TITAN_LEGS = [0.95, 0.35, -0.3, -0.95]   # spread of each leg pair from straight out (rad, + = forward)


def titan(M):
    root = C.empty("titan")
    body = C.empty("body", (0, 0, 1.6), root)
    ch, ch2 = M["chitin"], M["chitin2"]
    C.sphere(0.95, (0.55, 0, 0.0), ch, body, scale=(1.3, 1.1, 0.62), subsurf=1)      # cephalothorax
    C.sphere(0.68, (0.55, 0, 0.36), ch2, body, scale=(1.05, 0.82, 0.36))                # its carapace
    C.sphere(0.42, (-0.4, 0, 0.08), ch2, body, scale=(1.0, 0.9, 0.8))                  # waist
    for s in (-1, 1):   # glowing magenta cracks in the carapace
        C.box((0.9, 0.035, 0.04), (0.5, 0.42 * s, 0.5), M["hex"], body, bevel=0.0, rot=(0.5 * s, 0.1, 0.25 * s))
        C.box((0.5, 0.035, 0.04), (0.9, 0.62 * s, 0.32), M["hex"], body, bevel=0.0, rot=(0.6 * s, 0.0, -0.5 * s))
    abd = C.empty("abdomen", (-0.55, 0, 0.2), body)
    C.sphere(1.32, (-1.3, 0, 0.32), ch, abd, scale=(1.42, 1.12, 0.9), subsurf=1)
    # the soul-fire heart, glowing out of the rear, and cracks of it along the flanks
    C.sphere(0.78, (-3.15, 0, 0.24), M["heart"], abd, scale=(0.62, 1.0, 0.95))
    C.sphere(0.98, (-2.92, 0, 0.24), M["heart2"], abd, scale=(0.4, 1.08, 1.02))
    for s in (-1, 1):   # the heart's glow showing through the belly, between the legs
        C.sphere(0.55, (-1.35, 0.72 * s, -0.48), M["heart2"], abd, scale=(1.4, 0.7, 0.45))
    C.torus(0.86, 0.06, (-2.84, 0, 0.24), M["gold"], abd, rot=(0, math.pi / 2, 0), seg=32, mseg=6)
    for s in (-1, 1):
        for k in range(4):
            C.box((0.6, 0.05, 0.08), (-0.6 - k * 0.55, s * (1.42 - abs(k - 1.5) * 0.1), 0.05 + 0.12 * k), M["hex"],
                  abd, bevel=0.0, rot=(0.35 * s, 0.25, 0.12 * s))
    # bronze shield plates standing along the back, leaning back, gold-rimmed
    for k, (x, r) in enumerate(((-0.1, 1.08), (-0.72, 1.24), (-1.34, 1.26), (-1.96, 1.12), (-2.5, 0.9))):
        z = 1.05 + 0.16 * math.sin((k + 0.5) / 5 * math.pi)
        rot = (0, math.pi / 2 - 0.55, 0)
        C.cyl(r, 0.16, (x, 0, z), M["plate"], abd, rot=rot, verts=32, bevel=0.04)
        C.torus(r * 0.99, 0.06, (x + 0.02, 0, z + 0.02), M["bronze"], abd, rot=rot, seg=32, mseg=6)
        for c in range(3):   # dark cracks across the plate
            a = (c - 1) * 0.7
            C.box((0.02, r * 0.9, 0.025), (x + 0.1, r * 0.35 * math.sin(a), z + r * 0.25 * math.cos(a)), M["chitin"],
                  abd, bevel=0.0, rot=(a + 0.3 * c, math.pi / 2 - 0.55, 0))
    head = C.empty("head", (1.55, 0, 0.08), body)
    C.sphere(0.62, (0.15, 0, 0.05), M["bone"], head, scale=(1.0, 1.1, 0.8), subsurf=1)      # skull mask
    C.box((0.36, 0.86, 0.2), (0.52, 0, -0.22), M["bone_dk"], head, bevel=0.06)              # its jaw plate
    for s in (-1, 1):
        C.sphere(0.17, (0.55, 0.24 * s, 0.14), M["dark"], head, segs=12, scale=(0.6, 1.0, 1.0))  # sockets
    for (ex, ey, ez, r) in ((0.66, 0.22, 0.16, 0.09), (0.6, 0.38, 0.06, 0.075), (0.55, 0.1, 0.34, 0.065)):
        for s in (-1, 1):
            C.sphere(r, (ex, ey * s, ez), M["hex"], head, segs=10)
    for s in (-1, 1):
        C.cyl(0.14, 0.95, (-0.18, 0.36 * s, 0.5), M["bone"], head, r2=0.0, verts=8, rot=(0.5 * s, -1.05, 0))
    tusks = []
    for s in (-1, 1):
        # great ivory tusks: forward and down out of the jaw, then sweeping up and in
        t = C.empty("tusk", (0.55, 0.32 * s, -0.3), head)
        # (the owner's design: huge tusks, longer than the head, sweeping out, down and up)
        pts = [(0, 0, 0), (0.6, 0.38 * s, -0.62), (1.35, 0.62 * s, -1.0), (2.05, 0.6 * s, -0.82),
               (2.55, 0.36 * s, -0.3), (2.7, 0.1 * s, 0.25)]
        radii = [0.24, 0.22, 0.18, 0.13, 0.08, 0.025]
        for a_, b_, r0, r1 in zip(pts[:-1], pts[1:], radii[:-1], radii[1:]):
            C.tube_between(a_, b_, r0, M["ivory"], t, r2=r1)
            C.sphere(r1 * 1.04, b_, M["ivory"], t, segs=8)
        tusks.append((t, s))
    legs = []
    for k, spread in enumerate(TITAN_LEGS):
        for s in (-1, 1):
            theta = s * (math.pi / 2 - spread)
            hip = C.empty("hip", (1.0 - k * 0.45, 0.62 * s, -0.05), body, rot=(0, 0, theta))
            # three segments: the femur rises steeply, the knee arches high above the body,
            # the shin reaches out and the last segment plants nearly straight down
            knee = Vector((0.95, 0, 1.3))
            ankle = Vector((2.0, 0, 0.6))
            foot = Vector((2.4, 0, -1.6))
            _limb(hip, (0, 0, 0), knee, 0.24, 0.18, ch)
            _limb(hip, knee, ankle, 0.18, 0.13, ch2)
            _limb(hip, ankle, foot, 0.12, 0.05, ch)
            C.box((0.5, 0.03, 0.03), (knee + ankle) * 0.5 + Vector((0, 0, 0.14)), M["hex"], hip, bevel=0.0,
                  rot=(0, math.atan2(-(ankle.z - knee.z), ankle.x - knee.x), 0))
            C.cyl(0.1, 0.55, knee + Vector((0.0, 0, 0.25)), M["bone"], hip, r2=0.0, verts=8, rot=(0, -0.25, 0))
            C.cyl(0.07, 0.38, ankle + Vector((0.1, 0, 0.15)), M["bone"], hip, r2=0.0, verts=8, rot=(0, 0.5, 0))
            C.cyl(0.06, 0.32, foot + Vector((0.0, 0, 0.12)), M["bone"], hip, r2=0.0, verts=8, rot=(0, math.pi, 0))
            legs.append((hip, theta, k, s))
    return root, {"body": body, "abd": abd, "head": head, "tusks": tusks, "legs": legs}


def _titan_legs(R, p, lift_front=0.0, swing_front=0.0):
    for hip, theta, k, s in R["legs"]:
        group_a = (k + (0 if s > 0 else 1)) % 2 == 0
        q = p + (0.0 if group_a else math.pi)
        swing = -s * 0.22 * math.sin(q)
        lift = 0.28 * max(0.0, math.cos(q))
        if k == 0:
            lift += lift_front
            swing += -s * swing_front
        hip.rotation_euler = (0, -lift, theta + swing)


def titan_walk(R, t):
    p = t * 2 * math.pi
    _titan_legs(R, p)
    R["body"].location.z = 1.6 + 0.06 * math.cos(2 * p)
    R["body"].rotation_euler = (0.03 * math.sin(p), 0.0, 0.0)
    R["abd"].rotation_euler = (0.04 * math.sin(p), 0.0, 0.05 * math.sin(p))
    for tk, s in R["tusks"]:
        tk.rotation_euler = (0, 0, s * 0.06 * math.sin(2 * p))


def titan_slam(R, t):
    # rears up, front legs and tusks raised (telegraph) -> slams down -> settles
    if t < 0.55:
        k = math.sin(t / 0.55 * math.pi / 2)
        pitch, z, lf, sf, tusk = -0.42 * k, 1.6 + 0.45 * k, 1.0 * k, 0.35 * k, 0.32 * k
    elif t < 0.72:
        k = (t - 0.55) / 0.17
        pitch, z, lf, sf, tusk = -0.42 + 0.6 * k, 2.05 - 0.7 * k, 1.0 - 1.2 * k, 0.35 - 0.2 * k, 0.32 - 0.4 * k
    else:
        k = (t - 0.72) / 0.28
        pitch, z, lf, sf, tusk = 0.18 * (1 - k), 1.35 + 0.25 * k, -0.2 * (1 - k), 0.15 * (1 - k), -0.08 * (1 - k)
    _titan_legs(R, 0.0, lf, sf)
    R["body"].rotation_euler = (0, pitch, 0)
    R["body"].location.z = z
    R["abd"].rotation_euler = (0, -pitch * 0.5, 0)
    for tk, s in R["tusks"]:
        tk.rotation_euler = (0, 0, s * tusk)


ENEMIES = {
    # name: (builder, frame (w,h,origin), {anim: (frames, pose_fn)})
    # idle: a loop played while it stands still; hit: the blow lands, recoil, reeling,
    # recovering (a flinch, and frames 1-2 alternate while it is staggered)
    "hound": (hound, (200, 184, (100, 126)), {"run": (8, hound_run), "attack": (6, hound_bite),
                                              "idle": (6, hound_idle), "hit": (4, hound_hit)}),
    "witch": (witch, (200, 264, (100, 224)), {"float": (6, witch_float), "attack": (6, witch_cast),
                                              "idle": (6, witch_idle), "hit": (4, witch_hit)}),
    "legion": (legion, (272, 360, (136, 274)), {"walk": (8, legion_walk), "attack": (7, legion_slam),
                                                "idle": (6, legion_idle), "hit": (4, legion_hit)}),
    "skull": (skull, (176, 216, (88, 184)), {"fly": (6, skull_fly), "attack": (4, skull_prime),
                                             "idle": (6, skull_idle), "hit": (4, skull_hit)}),
    # the boss is huge: 8 directions and no normal map keep its sheets' VRAM in check
    "titan": (titan, (760, 660, (380, 450)), {"walk": (6, titan_walk), "attack": (6, titan_slam)},
              {"dirs": 8, "passes": ("color", "emit")}),
}


def render_enemy(name, only=None):
    """Render an enemy's sheets: every animation, or only those named in `only`."""
    build, (fw, fh, org), anims = ENEMIES[name][:3]
    opts = ENEMIES[name][3] if len(ENEMIES[name]) > 3 else {}
    dirs = opts.get("dirs", DIRS)
    for anim, (nf, pose) in anims.items():
        if only and anim not in only:
            continue
        C.reset_scene()
        C.setup_lights()
        M = materials()
        root, R = build(M)
        C.setup_camera(fw, fh, org)
        sw = C.SheetWriter("enemies", "%s_%s" % (name, anim), fw, fh, org, dirs, nf,
                           passes=opts.get("passes", ("color", "normal", "emit")),
                           meta={"dirs": dirs, "frames": nf, "anim": anim})
        for d in range(dirs):
            root.rotation_euler = (0, 0, C.yaw_for_ground_angle(d * 2 * math.pi / dirs))
            for f in range(nf):
                pose(R, f / nf)
                sw.put(d, f, C.render_stylized())
            print(name, anim, "dir", d, flush=True)
        sw.save()


if __name__ == "__main__":
    import sys
    # names, or name:anim[,anim] for single animations (e.g. -- hound:idle,hit)
    what = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ENEMIES.keys())
    for n in what:
        name, _, anims = n.partition(":")
        render_enemy(name, anims.split(",") if anims else None)

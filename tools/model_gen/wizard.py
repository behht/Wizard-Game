"""The wizard: old, long white beard, floppy hat, velvet robe, gnarled staff.
Front faces -Z, right hand is +X, feet at y = 0.
Run:  python3 wizard.py [quality]   (quality 1 = final, 2 = fast preview)
"""
import sys

import numpy as np

from build import Skeleton, build_character
from sdf import (capsule, ellipsoid, fbm, mirror_x, rbox, smax, smin, sphere, ssub,
                 torus, tube, v3, vnoise)

Q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
OUT = sys.argv[2] if len(sys.argv) > 2 else "../../models/characters/wizard.glb"
rng = np.random.default_rng(7)

# ----------------------------------------------------------- skeleton -------
S = Skeleton()
S.add("Root", None, (0, 0, 0))
S.add("Hips", "Root", (0, 0.98, 0), (0, 1.12, 0))
S.add("Spine", "Hips", (0, 1.12, 0))
S.add("Chest", "Spine", (0, 1.3, 0))
S.add("Neck", "Chest", (0, 1.5, -0.01))
S.add("Head", "Neck", (0, 1.6, -0.03), (0, 1.76, -0.03))
S.add("HatBase", "Head", (0, 1.84, -0.02))
S.add("HatMid", "HatBase", (0.005, 2.02, 0.01))
S.add("HatTip", "HatMid", (0.02, 2.2, 0.08), (0.04, 2.24, 0.3))
S.add("Beard1", "Head", (0, 1.54, -0.12))
S.add("Beard2", "Beard1", (0, 1.34, -0.19))
S.add("Beard3", "Beard2", (0, 1.16, -0.2), (0, 0.96, -0.19))
S.add("HairBack", "Head", (0, 1.62, 0.08), (0, 1.36, 0.13))
for s, side in ((-1, "L"), (1, "R")):
    S.add("Shoulder_" + side, "Chest", (0.08 * s, 1.42, 0.0))
    S.add("UpperArm_" + side, "Shoulder_" + side, (0.2 * s, 1.42, 0.0))
    if side == "R":
        S.add("Forearm_R", "UpperArm_R", (0.27, 1.14, 0.02))
        S.add("Hand_R", "Forearm_R", (0.292, 0.97, -0.2), (0.3, 0.94, -0.27))
    else:
        S.add("Forearm_L", "UpperArm_L", (-0.27, 1.13, 0.02))
        S.add("Hand_L", "Forearm_L", (-0.3, 0.91, -0.12), (-0.31, 0.8, -0.15))
    S.add("Sleeve_" + side, "Forearm_" + side, (0.29 * s, 1.03, 0.03), (0.33 * s, 0.84, 0.0))
    S.add("Thigh_" + side, "Hips", (0.1 * s, 0.92, 0.0))
    S.add("Shin_" + side, "Thigh_" + side, (0.11 * s, 0.5, 0.0))
    S.add("Foot_" + side, "Shin_" + side, (0.11 * s, 0.09, 0.02), (0.12 * s, 0.04, -0.2))
S.add("SkirtF", "Hips", (0, 0.86, -0.18), (0, 0.08, -0.31))
S.add("SkirtB", "Hips", (0, 0.86, 0.17), (0, 0.08, 0.3))
S.add("SkirtL", "Hips", (-0.2, 0.86, 0.0), (-0.36, 0.08, 0.0))
S.add("SkirtR", "Hips", (0.2, 0.86, 0.0), (0.36, 0.08, 0.0))

STAFF_X, STAFF_Z = 0.3, -0.272
CRYSTAL_C = v3(STAFF_X + 0.01, 2.0, STAFF_Z)


def loft(P, ys, rx, rz, cz):
    y = P[:, 1]
    RX = np.interp(y, ys, rx)
    RZ = np.interp(y, ys, rz)
    CZ = np.interp(y, ys, cz)
    k = np.sqrt((P[:, 0] / RX) ** 2 + ((P[:, 2] - CZ) / RZ) ** 2)
    d = (k - 1.0) * np.minimum(RX, RZ)
    return np.maximum(d, np.maximum(ys[0] - y, y - ys[-1])), RX, RZ, CZ


# --------------------------------------------------------------- head -------

def head_sdf(P):
    M = mirror_x(P)
    d = ellipsoid(P, v3(0, 1.685, -0.02), (0.092, 0.108, 0.104))
    d = smin(d, ellipsoid(P, v3(0, 1.625, -0.062), (0.079, 0.088, 0.083)), 0.04)
    d = smin(d, ellipsoid(P, v3(0, 1.556, -0.078), (0.062, 0.042, 0.058)), 0.035)
    d = smin(d, ellipsoid(M, v3(0.05, 1.636, -0.112), (0.03, 0.022, 0.026)), 0.02)
    d = smin(d, capsule(M, v3(0.012, 1.684, -0.131), v3(0.062, 1.688, -0.11), 0.0135, 0.011), 0.015)
    # eye sockets, then hooded lids and under-eye bags
    d = ssub(d, ellipsoid(M, v3(0.034, 1.656, -0.133), (0.023, 0.016, 0.02)), 0.012)
    lid = smax(sphere(M, v3(0.034, 1.657, -0.123), 0.0142), -(M[:, 1] - 1.6585), 0.003)
    d = smin(d, lid, 0.004)
    d = smin(d, ellipsoid(M, v3(0.035, 1.641, -0.127), (0.016, 0.006, 0.008)), 0.008)
    # the nose: long, a bit hooked, bulbous tip
    d = smin(d, capsule(P, v3(0, 1.672, -0.13), v3(0, 1.618, -0.166), 0.0105, 0.0145), 0.012)
    d = smin(d, sphere(P, v3(0, 1.612, -0.168), 0.0165), 0.01)
    d = smin(d, sphere(M, v3(0.0165, 1.607, -0.154), 0.0105), 0.008)
    d = ssub(d, sphere(M, v3(0.009, 1.598, -0.16), 0.005), 0.004)
    # lips hiding in the beard, ears under the hair
    d = smin(d, ellipsoid(P, v3(0, 1.578, -0.133), (0.026, 0.008, 0.01)), 0.01)
    ear = ellipsoid(M, v3(0.094, 1.642, -0.005), (0.012, 0.032, 0.021))
    ear = ssub(ear, ellipsoid(M, v3(0.103, 1.642, -0.008), (0.006, 0.022, 0.013)), 0.004)
    d = smin(d, ear, 0.01)
    d = smin(d, capsule(P, v3(0, 1.44, 0.0), v3(0, 1.6, -0.035), 0.046), 0.03)
    # wrinkles + skin
    fore = np.clip(1 - np.abs(P[:, 1] - 1.717) / 0.025, 0, 1) * (P[:, 2] < -0.07)
    d = d + 0.0011 * np.sin(P[:, 1] * 420 + np.sin(P[:, 0] * 60) * 2) * fore
    crow = np.clip(1 - np.abs(M[:, 0] - 0.066) / 0.012, 0, 1) * np.clip(1 - np.abs(P[:, 1] - 1.652) / 0.02, 0, 1)
    d = d + 0.0008 * np.sin(np.arctan2(P[:, 1] - 1.655, M[:, 0] - 0.04) * 26) * crow
    d = d + 0.0007 * vnoise(P * 160.0, 3)
    return d


def eye_sdf(P):
    M = mirror_x(P)
    return sphere(M, v3(0.034, 1.656, -0.124), 0.0122)


def eye_color(V, N):
    M = np.abs(V[:, 0])
    c = v3(0, 1.656, -0.124)
    rel = np.stack([M - 0.034, V[:, 1] - 1.656, V[:, 2] + 0.124], 1) / 0.0122
    front = -rel[:, 2]
    col = np.tile(v3(0.75, 0.72, 0.65), (len(V), 1))
    iris = np.clip((front - 0.87) / 0.015, 0, 1)
    col = col * (1 - iris[:, None]) + v3(0.18, 0.36, 0.62) * iris[:, None]
    pupil = np.clip((front - 0.955) / 0.01, 0, 1)
    col = col * (1 - pupil[:, None]) + v3(0.01, 0.01, 0.015) * pupil[:, None]
    return col


def hands_sdf(P):
    # right fist wrapped round the staff
    d = 1e9
    for i, y in enumerate((0.912, 0.936, 0.96, 0.984)):
        r = 0.0105 - i * 0.0004 if i else 0.0098
        pts, rads = [], []
        for k, a in enumerate(np.radians([10, -40, -100, -160, -205])):
            rr = 0.035 if k else 0.04
            pts.append(v3(STAFF_X + rr * np.cos(a), y - 0.004 * k * (i == 0), STAFF_Z + rr * np.sin(a)))
            rads.append(r * (1.0 - 0.06 * k))
        d = np.minimum(d, tube(P, pts, rads))
    d = smin(d, ellipsoid(P, v3(STAFF_X + 0.036, 0.95, STAFF_Z + 0.012), (0.022, 0.05, 0.032)), 0.014)
    d = smin(d, capsule(P, v3(STAFF_X + 0.022, 0.955, STAFF_Z + 0.05), v3(0.292, 0.975, -0.19), 0.03, 0.033), 0.02)
    thumb = tube(P, [v3(STAFF_X + 0.04, 0.95, STAFF_Z + 0.03), v3(STAFF_X + 0.02, 0.99, STAFF_Z + 0.04),
                     v3(STAFF_X - 0.005, 0.998, STAFF_Z + 0.036), v3(STAFF_X - 0.022, 0.993, STAFF_Z + 0.02)],
                 [0.013, 0.012, 0.011, 0.0095])
    d = smin(d, thumb, 0.01)
    # left hand hanging relaxed, fingers curled a little
    L = d * 0 + 1e9
    palm_c = v3(-0.305, 0.852, -0.142)
    L = ellipsoid(P, palm_c, (0.02, 0.045, 0.036))
    L = smin(L, capsule(P, v3(-0.3, 0.905, -0.125), v3(-0.304, 0.86, -0.14), 0.03, 0.028), 0.02)
    for i, zo in enumerate((-0.026, -0.009, 0.008, 0.024)):
        ln = (0.045, 0.05, 0.047, 0.038)[i]
        a = v3(-0.305, 0.815, -0.142 + zo)
        b = a + v3(0.004, -ln * 0.6, -0.004)
        c = b + v3(0.014, -ln * 0.35, -0.0)
        e = c + v3(0.016, -ln * 0.1, 0.0)
        L = smin(L, tube(P, [a, b, c, e], [0.0105, 0.0095, 0.0088, 0.008]), 0.006)
    L = smin(L, tube(P, [v3(-0.296, 0.87, -0.172), v3(-0.29, 0.84, -0.19), v3(-0.284, 0.815, -0.192)],
                     [0.013, 0.011, 0.0095]), 0.01)
    d = np.minimum(d, L)
    # knuckles and veins
    d = d + 0.0006 * vnoise(P * 220.0, 9)
    return d


def skin_color(V, N):
    col = np.tile(v3(0.62, 0.38, 0.28), (len(V), 1))
    nose = np.exp(-np.sum((V - v3(0, 1.612, -0.165)) ** 2, 1) / 0.0004)
    cheeks = np.exp(-((np.abs(V[:, 0]) - 0.052) ** 2 + (V[:, 1] - 1.625) ** 2 + (V[:, 2] + 0.115) ** 2) / 0.0005)
    ruddy = np.clip(nose * 0.9 + cheeks * 0.5, 0, 1)
    col = col * (1 - ruddy[:, None]) + v3(0.66, 0.24, 0.2) * ruddy[:, None]
    spots = np.clip(fbm(V * 60.0, 3, 21) * 3 - 1.4, 0, 1) * (V[:, 1] > 1.5)
    col = col * (1 - 0.35 * spots[:, None])
    col = col * (0.92 + 0.08 * fbm(V * 30.0, 2, 4)[:, None])
    return col


# --------------------------------------------------------------- hair -------

def _strand(P, root, length, sway, seed, r0=0.02, r1=0.004, toward=None, depth=None):
    pts, rad = [], []
    for k in range(7):
        t = k / 6
        x = root[0] * (1 - 0.5 * t) + 0.012 * np.sin(t * 7 + seed) * sway
        y = root[1] - length * t
        z = root[2] if depth is None else depth(y, root[2], t)
        pts.append(v3(x, y, z))
        rad.append(r0 + (r1 - r0) * t ** 0.8)
    return tube(P, pts, rad)


def beard_depth(y, z0, t):
    # beard drapes forward over the chest, then hangs
    front = -0.2 + 0.015 * np.sin(y * 9.0)
    return z0 + (front - z0) * min(1.0, t * 2.2)


BEARD = []
for i in range(46):
    phi = np.radians(-82 + 164 * (i + rng.uniform(-0.3, 0.3)) / 45)
    root = v3(0.074 * np.sin(phi), 1.585 - 0.04 * np.cos(phi) + rng.uniform(-0.01, 0.01),
              -0.03 - 0.095 * np.cos(phi))
    length = 0.42 + 0.2 * np.cos(phi) ** 2 + rng.uniform(-0.06, 0.06)
    BEARD.append((root, length, rng.uniform(0.5, 1.5), rng.uniform(0, 6), rng.uniform(0.017, 0.024)))
HAIR = []
for i in range(30):
    a = np.radians(rng.uniform(-115, 115))
    root = v3(0.095 * np.sin(a), 1.73 + rng.uniform(-0.03, 0.02), 0.0 + 0.09 * np.cos(a))
    HAIR.append((root, rng.uniform(0.24, 0.36), rng.uniform(0.5, 1.5), rng.uniform(0, 6), a))


def hair_sdf(P):
    M = mirror_x(P)
    Qb = P.copy()
    Qb[:, 0] *= 0.78
    core = tube(Qb, [v3(0, 1.575, -0.1), v3(0, 1.47, -0.165), v3(0, 1.32, -0.2), v3(0, 1.17, -0.205),
                     v3(0, 1.04, -0.195)], [0.06, 0.082, 0.078, 0.058, 0.025])
    core = smin(core, capsule(M, v3(0.086, 1.68, -0.02), v3(0.065, 1.565, -0.085), 0.022, 0.034), 0.03)
    d = core
    for (root, ln, sway, seed, r0) in BEARD:
        d = smin(d, _strand(P, root, ln, sway, seed, r0, 0.004, depth=beard_depth), 0.006)
    # mustache
    d = smin(d, tube(M, [v3(0.004, 1.597, -0.168), v3(0.03, 1.588, -0.166), v3(0.052, 1.55, -0.152),
                         v3(0.06, 1.49, -0.14)], [0.0105, 0.012, 0.009, 0.004]), 0.008)
    # eyebrows (bushy, flicking out)
    brow = tube(M, [v3(0.01, 1.693, -0.139), v3(0.04, 1.701, -0.135), v3(0.07, 1.71, -0.112)],
                [0.006, 0.0075, 0.005])
    for k in range(7):
        x0 = 0.014 + k * 0.009
        y0 = 1.694 + 0.002 * k
        z0 = -0.139 + 0.0035 * k * (k > 3)
        tip = v3(x0 + 0.012 + 0.002 * k, y0 + 0.012 + 0.002 * (k % 3), z0 - 0.006 + 0.003 * k * (k > 4))
        brow = smin(brow, capsule(M, v3(x0, y0, z0), tip, 0.0045, 0.0012), 0.003)
    d = np.minimum(d, brow)
    # long hair behind and at the sides
    back = smax(ellipsoid(P, v3(0, 1.69, 0.012), (0.104, 0.1, 0.106)), -(P[:, 2] + 0.03), 0.02)
    back = smax(back, P[:, 1] - 1.8, 0.02)
    hd = back
    for (root, ln, sway, seed, a) in HAIR:
        def dep(y, z0, t, a=a):
            return z0 + 0.06 * t * (np.cos(a) * 0.6 + 0.6)
        r = _strand(P, root, ln, sway, seed, 0.02, 0.005, depth=dep)
        hd = smin(hd, r, 0.015)
    d = np.minimum(d, hd)
    # strand grooves
    g = vnoise(np.stack([P[:, 0] * 160, P[:, 1] * 9, P[:, 2] * 160], 1), 5)
    g2 = vnoise(np.stack([P[:, 0] * 60, P[:, 1] * 4, P[:, 2] * 60], 1), 6)
    return d + 0.0012 * g + 0.0045 * g2


def hair_color(V, N):
    g = vnoise(np.stack([V[:, 0] * 160, V[:, 1] * 9, V[:, 2] * 160], 1), 5)
    col = np.tile(v3(0.72, 0.71, 0.74), (len(V), 1)) * (0.88 + 0.12 * g)[:, None]
    mouth = np.exp(-((V[:, 0]) ** 2 + (V[:, 1] - 1.57) ** 2 + (V[:, 2] + 0.16) ** 2) / 0.0012)
    col = col * (1 - 0.4 * mouth[:, None]) + v3(0.55, 0.46, 0.32) * 0.4 * mouth[:, None]
    grey = np.clip(fbm(V * np.array([30, 3, 30]), 2, 8) * 2, 0, 1)
    return col * (1 - 0.25 * grey[:, None])


def hair_mask(V):
    # strand direction hint for the shader: 1 = hangs vertically
    return np.ones(len(V))


# --------------------------------------------------------------- robe -------
RY = np.array([0.03, 0.3, 0.7, 0.95, 1.15, 1.3, 1.43, 1.52])
RX = np.array([0.37, 0.31, 0.24, 0.198, 0.2, 0.212, 0.195, 0.08])
RZ = np.array([0.33, 0.27, 0.2, 0.152, 0.148, 0.148, 0.13, 0.07])
RC = np.array([0.0, 0.0, 0.0, 0.0, -0.005, -0.012, -0.005, 0.0])


def sleeve(P, s):
    sh, el = v3(0.19 * s, 1.415, 0.0), v3(0.27 * s, 1.13, 0.025)
    wr = v3(0.292 * s, 0.97, -0.2) if s > 0 else v3(-0.3, 0.91, -0.12)
    fdir = (wr - el) / np.linalg.norm(wr - el)
    cuff = wr + fdir * 0.035 + v3(0, -0.02, 0)
    d = tube(P, [sh, el, cuff], [0.074, 0.08, 0.108])
    droop = capsule(P, el + v3(0, -0.04, 0.01), cuff + v3(0, -0.055, 0.025), 0.05, 0.085)
    d = smin(d, droop, 0.05)
    inner = capsule(P, el + fdir * 0.1, cuff + fdir * 0.2, 0.05, 0.098)
    d = smax(d, -inner, 0.01)
    return d


def robe_sdf(P):
    d, rx, rz, cz = loft(P, RY, RX, RZ, RC)
    ang = np.arctan2(P[:, 0], P[:, 2] - cz)
    low = np.clip((0.95 - P[:, 1]) / 0.9, 0, 1)
    fold = np.sin(ang * 9 + fbm(np.stack([ang * 2, P[:, 1] * 1.5, ang * 0], 1), 2, 3) * 3)
    d = d - (0.008 + 0.03 * low ** 1.2) * fold
    d = d + 0.004 * fbm(P * 9.0, 3, 1)
    hem = 0.04 + 0.018 * np.sin(ang * 5 + 1) + 0.01 * np.sin(ang * 13)
    d = np.maximum(d, hem - P[:, 1])
    # shoulders, a rolled hood at the back of the neck
    M = mirror_x(P)
    d = smin(d, capsule(M, v3(0.07, 1.445, 0.005), v3(0.19, 1.415, 0.005), 0.075, 0.07), 0.06)
    d = smin(d, torus(P, v3(0, 1.48, 0.005), 0.098, 0.034), 0.03)
    hood = ellipsoid(P, v3(0, 1.43, 0.115), (0.14, 0.1, 0.075))
    hood = hood + 0.006 * np.sin(P[:, 1] * 70 + P[:, 0] * 30)
    d = smin(d, hood, 0.04)
    d = smin(d, sleeve(P, 1), 0.04)
    d = smin(d, sleeve(P, -1), 0.04)
    # front opening seam
    d = d + 0.0045 * np.exp(-(P[:, 0] / 0.006) ** 2) * (P[:, 2] < 0)
    return d


def robe_mask(V):
    """Smooth field, > 0 where the gold trim goes (hem and cuffs). The shader
    thresholds it, so the edge stays clean between vertices."""
    _, rx, rz, cz = loft(V, RY, RX, RZ, RC)
    ang = np.arctan2(V[:, 0], V[:, 2] - cz)
    hem = 0.04 + 0.018 * np.sin(ang * 5 + 1) + 0.01 * np.sin(ang * 13)
    m = (hem + 0.065) - V[:, 1]
    for s in (1, -1):
        el = v3(0.27 * s, 1.13, 0.025)
        wr = v3(0.292 * s, 0.97, -0.2) if s > 0 else v3(-0.3, 0.91, -0.12)
        fdir = (wr - el) / np.linalg.norm(wr - el)
        rel = V - el
        along = rel @ fdir
        radial = np.linalg.norm(rel - along[:, None] * fdir, axis=1)
        cuff = np.where(radial < 0.16, along - 0.255, -1.0)
        m = np.maximum(m, cuff)
    return m


def robe_color(V, N):
    m = np.clip(robe_mask(V) / 0.01 + 0.5, 0, 1)
    base = v3(0.07, 0.035, 0.24) * (0.85 + 0.15 * fbm(V * 6, 2, 2))[:, None]
    gold = v3(0.75, 0.5, 0.16)
    return base * (1 - m[:, None]) + gold * m[:, None]


# ---------------------------------------------------------------- hat -------
HAT_PTS = [v3(0, 1.8, -0.02), v3(0, 1.94, -0.005), v3(0.006, 2.06, 0.02), v3(0.014, 2.16, 0.065),
           v3(0.024, 2.23, 0.13), v3(0.034, 2.245, 0.2), v3(0.04, 2.21, 0.265), v3(0.045, 2.16, 0.29)]
HAT_R = [0.128, 0.105, 0.083, 0.062, 0.044, 0.03, 0.017, 0.006]


def hat_sdf(P):
    c = v3(0, 1.8, -0.02)
    q = P - c
    r = np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2)
    ang = np.arctan2(q[:, 0], q[:, 2])
    R = 0.31 + 0.02 * np.sin(ang * 3 + 0.5)
    t = np.clip(r / R, 0, 1.2)
    ty = -0.065 * t ** 2 + 0.03 * np.sin(ang * 3 + 2.0) * t ** 2 + 0.015 * (q[:, 2] > 0) * t
    brim = np.maximum(np.abs(q[:, 1] - ty) - 0.0135, r - R)
    brim = smax(brim, 0.06 - r, 0.0) if False else brim
    cone = tube(P, HAT_PTS, HAT_R)
    d = smin(brim, cone, 0.05)
    d = d + 0.005 * fbm(P * 14.0, 3, 11)
    d = d - 0.0035 * np.sin(P[:, 1] * 55 + np.sin(ang * 2) * 2) * (P[:, 1] > 1.86)
    band = torus(P, v3(0, 1.835, -0.018), 0.122, 0.017)
    return smin(d, band, 0.006)


def hat_mask(V):
    return np.where(np.hypot(V[:, 0], V[:, 2] + 0.018) < 0.16, 0.022 - np.abs(V[:, 1] - 1.835), -1.0)


def hat_color(V, N):
    m = np.clip(hat_mask(V) / 0.006 + 0.5, 0, 1)
    base = v3(0.075, 0.035, 0.25) * (0.85 + 0.15 * fbm(V * 5, 2, 31))[:, None]
    band = v3(0.03, 0.015, 0.06)
    return base * (1 - m[:, None]) + band * m[:, None]


# ------------------------------------------------------- belt + shoes -------

def gear_sdf(P):
    # belt following the robe at the waist
    d0, rx, rz, cz = loft(P, RY, RX + 0.01, RZ + 0.01, RC)
    belt = np.maximum(np.abs(d0 + 0.004) - 0.009, np.abs(P[:, 1] - 0.985) - 0.024)
    belt = smin(belt, rbox(P, v3(0, 0.985, -0.162), (0.03, 0.032, 0.012), 0.005), 0.004)
    pouch = ellipsoid(P, v3(0.165, 0.925, -0.085), (0.045, 0.06, 0.035))
    pouch = smin(pouch, ellipsoid(P, v3(0.168, 0.968, -0.088), (0.048, 0.016, 0.04)), 0.01)
    vial = smin(capsule(P, v3(-0.15, 0.91, -0.11), v3(-0.15, 0.86, -0.115), 0.02, 0.024),
                capsule(P, v3(-0.15, 0.91, -0.11), v3(-0.15, 0.95, -0.11), 0.008), 0.01)
    d = np.minimum(np.minimum(belt, pouch), vial)
    M = mirror_x(P)
    shoe = tube(M, [v3(0.11, 0.05, 0.07), v3(0.115, 0.05, -0.08), v3(0.12, 0.05, -0.18),
                    v3(0.123, 0.085, -0.245), v3(0.122, 0.12, -0.24)], [0.05, 0.048, 0.034, 0.016, 0.008])
    shoe = smax(shoe, -P[:, 1], 0.01)
    return np.minimum(d, shoe)


def gear_mask(V):
    buckle = (np.abs(V[:, 0]) < 0.034) & (np.abs(V[:, 1] - 0.985) < 0.036) & (V[:, 2] < -0.15)
    vial = (np.abs(V[:, 0] + 0.15) < 0.03) & (V[:, 1] < 0.94) & (V[:, 1] > 0.83)
    return buckle * 1.0 + vial * 0.5


def gear_color(V, N):
    m = gear_mask(V)
    col = np.tile(v3(0.12, 0.06, 0.03), (len(V), 1)) * (0.8 + 0.2 * fbm(V * 40, 2, 6))[:, None]
    col[m > 0.9] = v3(0.8, 0.55, 0.18)
    col[(m > 0.4) & (m < 0.9)] = v3(0.2, 0.9, 0.35)
    return col


# -------------------------------------------------------------- staff -------

def staff_axis(y):
    return (STAFF_X + 0.012 * np.sin(y * 5.0) + 0.006 * np.sin(y * 13.0),
            STAFF_Z + 0.01 * np.cos(y * 4.3))


def staff_sdf(P):
    ys = np.linspace(0.0, 1.9, 24)
    pts = [v3(staff_axis(y)[0], y, staff_axis(y)[1]) for y in ys]
    rads = [0.017 + 0.004 * np.sin(y * 3) + (0.012 * max(0, y - 1.7) / 0.2) for y in ys]
    d = tube(P, pts, rads)
    for (ky, kx, kz, kr) in ((0.42, 0.012, 0.0, 0.016), (0.75, -0.012, 0.006, 0.014),
                             (1.28, 0.006, -0.012, 0.015), (1.55, -0.01, -0.006, 0.014)):
        ax = staff_axis(ky)
        d = smin(d, sphere(P, v3(ax[0] + kx, ky, ax[1] + kz), kr), 0.02)
    top = staff_axis(1.9)
    C = CRYSTAL_C
    for k in range(4):
        a = k * np.pi / 2 + 0.4
        dx, dz = np.cos(a), np.sin(a)
        tine = [v3(top[0] + dx * 0.015, 1.88, top[1] + dz * 0.015),
                v3(C[0] + dx * 0.045, 1.95, C[2] + dz * 0.045),
                v3(C[0] + dx * 0.04, 2.03, C[2] + dz * 0.04),
                v3(C[0] + dx * 0.017, 2.075, C[2] + dz * 0.017)]
        d = smin(d, tube(P, tine, [0.015, 0.011, 0.008, 0.004]), 0.012)
    # bark: deep vertical grooves + knobbles
    g = vnoise(np.stack([P[:, 0] * 110, P[:, 1] * 7, P[:, 2] * 110], 1), 13)
    return d + 0.0028 * g + 0.0012 * vnoise(P * 150, 14)


def staff_color(V, N):
    g = vnoise(np.stack([V[:, 0] * 110, V[:, 1] * 7, V[:, 2] * 110], 1), 13)
    col = v3(0.16, 0.085, 0.04) * (0.75 + 0.35 * g)[:, None]
    worn = np.exp(-((V[:, 1] - 0.95) / 0.06) ** 2)
    return col * (1 + 0.5 * worn[:, None])


def crystal_sdf(P):
    q = P - CRYSTAL_C
    q = q @ np.array([[np.cos(0.3), 0, np.sin(0.3)], [0, 1, 0], [-np.sin(0.3), 0, np.cos(0.3)]])
    ax, az = np.abs(q[:, 0]), np.abs(q[:, 2])
    hexd = np.maximum(ax * 0.866 + az * 0.5, az)
    return np.maximum(hexd - 0.022, np.abs(q[:, 1]) + hexd * 0.9 - 0.05)


def crystal_color(V, N):
    return np.tile(v3(0.3, 0.75, 1.0), (len(V), 1))


# --------------------------------------------------------------- build ------

def scene(P):
    return np.minimum.reduce([robe_sdf(P), head_sdf(P), hair_sdf(P), hat_sdf(P), gear_sdf(P),
                              hands_sdf(P), staff_sdf(P)])


ARM_R = {"UpperArm_R": 1, "Forearm_R": 1, "Hand_R": 1}
ARM_L = {"UpperArm_L": 1, "Forearm_L": 1, "Hand_L": 1}
parts = [
    dict(name="Robe", fn=robe_sdf, lo=(-0.48, 0.0, -0.44), hi=(0.48, 1.6, 0.42), h=0.007 * Q, tris=9000,
         color=robe_color, mask=robe_mask, mat=(0.85, 0.0),
         bones={"Hips": 1.2, "Spine": 1, "Chest": 1.2, "Neck": 0.3, "UpperArm_L": 1, "UpperArm_R": 1,
                "Forearm_L": 1, "Forearm_R": 1, "Sleeve_L": 0.8, "Sleeve_R": 0.8, "Thigh_L": 0.5,
                "Thigh_R": 0.5, "Shin_L": 0.35, "Shin_R": 0.35, "SkirtF": 0.6, "SkirtB": 0.6,
                "SkirtL": 0.6, "SkirtR": 0.6}),
    dict(name="Skin", fn=lambda P: np.minimum(head_sdf(P), hands_sdf(P)), lo=(-0.36, 0.7, -0.33),
         hi=(0.36, 1.82, 0.12), h=0.0028 * Q, tris=9000, color=skin_color, mat=(0.6, 0.0),
         bones={"Head": 1, "Neck": 0.4, "Hand_R": 1, "Hand_L": 1, "Forearm_R": 0.3, "Forearm_L": 0.3},
         ao=0.03),
    dict(name="Eyes", fn=eye_sdf, lo=(-0.06, 1.63, -0.15), hi=(0.06, 1.68, -0.1), h=0.0012 * Q, tris=1200,
         color=eye_color, mat=(0.1, 0.0), bones="Head", bake_ao=False),
    dict(name="Hair", fn=hair_sdf, lo=(-0.2, 0.84, -0.3), hi=(0.2, 1.84, 0.22), h=0.0045 * Q, tris=9000,
         color=hair_color, mask=hair_mask, mat=(0.7, 0.0), ao=0.04,
         bones={"Head": 1.2, "Beard1": 1, "Beard2": 1, "Beard3": 1, "HairBack": 1}),
    dict(name="Hat", fn=hat_sdf, lo=(-0.38, 1.64, -0.4), hi=(0.38, 2.3, 0.38), h=0.0045 * Q, tris=7000,
         color=hat_color, mask=hat_mask, mat=(0.85, 0.0),
         bones={"HatBase": 1.5, "HatMid": 1, "HatTip": 1}, power=3.0),
    dict(name="Gear", fn=gear_sdf, lo=(-0.25, 0.0, -0.3), hi=(0.25, 1.03, 0.21), h=0.004 * Q, tris=3500,
         color=gear_color, mask=gear_mask, mat=(0.6, 0.0),
         bones={"Hips": 1, "Foot_L": 1, "Foot_R": 1, "Shin_L": 0.2, "Shin_R": 0.2}),
    dict(name="Staff", fn=staff_sdf, lo=(0.2, -0.02, -0.38), hi=(0.4, 2.1, -0.16), h=0.0035 * Q, tris=3500,
         color=staff_color, mat=(0.8, 0.0), bones="Hand_R"),
    dict(name="Crystal", fn=crystal_sdf, lo=(0.25, 1.93, -0.32), hi=(0.36, 2.07, -0.22), h=0.002 * Q, tris=400,
         color=crystal_color, mat=(0.1, 0.0), bones="Hand_R", bake_ao=False),
]

if __name__ == "__main__":
    import os
    os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
    build_character(OUT, "Wizard", S, parts, scene)

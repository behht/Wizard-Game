"""A goblin: hunched, skinny, pot-bellied, huge ears, hooked nose, tusks.
Skin colour is tinted in Godot (each goblin gets its own), so the skin's
vertex colour is detail around 0.5 grey. Variant hats are separate meshes
named Acc_<variant>, hidden unless used.
Front -Z, right hand +X, feet at y = 0.
"""
import sys

import numpy as np

from build import Skeleton, build_character
from sdf import (capsule, ellipsoid, fbm, mirror_x, rbox, smax, smin, sphere, ssub,
                 torus, tube, v3, vnoise, cyl)

Q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
OUT = sys.argv[2] if len(sys.argv) > 2 else "../../models/characters/goblin.glb"
rng = np.random.default_rng(11)

S = Skeleton()
S.add("Root", None, (0, 0, 0))
S.add("Hips", "Root", (0, 0.52, 0.02), (0, 0.64, 0.03))
S.add("Spine", "Hips", (0, 0.64, 0.03))
S.add("Chest", "Spine", (0, 0.77, 0.0))
S.add("Neck", "Chest", (0, 0.87, -0.06))
S.add("Head", "Neck", (0, 0.924, -0.139), (0, 1.106, -0.165))
S.add("Ear_L", "Head", (-0.11, 1.015, -0.126), (-0.351, 1.054, -0.009))
S.add("Ear_R", "Head", (0.11, 1.015, -0.126), (0.351, 1.054, -0.009))
for s, side in ((-1, "L"), (1, "R")):
    S.add("Shoulder_" + side, "Chest", (0.07 * s, 0.83, -0.01))
    S.add("UpperArm_" + side, "Shoulder_" + side, (0.16 * s, 0.83, -0.01))
    S.add("Forearm_" + side, "UpperArm_" + side, (0.215 * s, 0.6, 0.02))
    S.add("Hand_" + side, "Forearm_" + side, (0.24 * s, 0.39, -0.03), (0.25 * s, 0.31, -0.06))
    S.add("Thigh_" + side, "Hips", (0.085 * s, 0.5, 0.03))
    S.add("Shin_" + side, "Thigh_" + side, (0.115 * s, 0.28, -0.02))
    S.add("Foot_" + side, "Shin_" + side, (0.11 * s, 0.06, 0.03), (0.12 * s, 0.02, -0.13))
S.add("Loin", "Hips", (0, 0.46, -0.1), (0, 0.24, -0.13))

HEAD_C = v3(0, 1.0, -0.13)
CLUB_A = v3(0.25, 0.35, -0.06)
CLUB_B = v3(0.29, 0.06, -0.36)


def head_sdf(P):
    M = mirror_x(P)
    d = ellipsoid(P, v3(0, 1.02, -0.11), (0.083, 0.088, 0.095))
    d = smin(d, ellipsoid(P, v3(0, 1.04, -0.06), (0.07, 0.07, 0.08)), 0.04)  # skull juts back
    d = smin(d, ellipsoid(P, v3(0, 0.955, -0.165), (0.07, 0.05, 0.06)), 0.04)  # muzzle
    d = smin(d, ellipsoid(P, v3(0, 0.918, -0.16), (0.055, 0.03, 0.05)), 0.03)  # jutting chin
    d = smin(d, ellipsoid(M, v3(0.048, 0.99, -0.168), (0.03, 0.025, 0.028)), 0.02)  # cheeks
    d = smin(d, capsule(M, v3(0.0, 1.045, -0.19), v3(0.06, 1.05, -0.17), 0.018, 0.014), 0.02)  # heavy brow
    d = ssub(d, ellipsoid(M, v3(0.034, 1.018, -0.198), (0.021, 0.015, 0.02)), 0.008)  # sockets
    d = smin(d, smax(sphere(M, v3(0.034, 1.018, -0.186), 0.0122), -(M[:, 1] - 1.021), 0.003), 0.004)  # lids
    # long hooked nose
    d = smin(d, tube(P, [v3(0, 1.03, -0.2), v3(0, 1.0, -0.245), v3(0, 0.975, -0.268), v3(0, 0.962, -0.262)],
                     [0.013, 0.017, 0.016, 0.012]), 0.015)
    d = smin(d, sphere(M, v3(0.015, 0.968, -0.235), 0.012), 0.008)
    # wide mouth: groove, lips
    mouth = capsule(M, v3(0.0, 0.935, -0.214), v3(0.052, 0.945, -0.185), 0.0065)
    d = ssub(d, mouth, 0.006)
    d = smin(d, capsule(M, v3(0.0, 0.928, -0.208), v3(0.048, 0.935, -0.18), 0.009, 0.006), 0.006)
    # neck
    d = smin(d, capsule(P, v3(0, 0.84, -0.04), v3(0, 0.96, -0.12), 0.04, 0.045), 0.03)
    # wrinkles, warts
    fore = np.clip(1 - np.abs(P[:, 1] - 1.075) / 0.03, 0, 1) * (P[:, 2] < -0.12)
    d = d + 0.0016 * np.sin(P[:, 1] * 330 + np.sin(P[:, 0] * 50) * 2) * fore
    nose_w = np.exp(-((P[:, 1] - 1.0) ** 2) / 0.0004) * (np.abs(P[:, 0]) < 0.03) * (P[:, 2] < -0.2)
    d = d + 0.0012 * np.sin(P[:, 1] * 500) * nose_w
    d = d - 0.004 * np.clip(fbm(P * 45, 2, 77) * 4 - 2.2, 0, 1)
    return d + 0.0012 * vnoise(P * 110, 5)


def ears_sdf(P):
    M = mirror_x(P)
    # leaf-shaped ear: flattened tapered capsule, hollow on the front side
    a, b = v3(0.075, 1.0, -0.1), v3(0.27, 1.05, -0.01)
    d = capsule(M, a, b, 0.055, 0.006)
    # flatten: limit thickness along the ear's front normal
    nrm = np.array([0.15, 0.35, -0.92])
    nrm = nrm / np.linalg.norm(nrm)
    t = (M - a) @ nrm
    d = smax(d, np.abs(t) - 0.012, 0.006)
    inner = capsule(M + nrm * 0.03, a + v3(0.03, 0, 0), b - v3(0.05, 0.008, 0), 0.032, 0.004)
    d = smax(d, -inner, 0.006)
    d = smin(d, sphere(M, v3(0.085, 0.995, -0.1), 0.02), 0.02)
    # a few notches bitten out
    d = ssub(d, sphere(M, v3(0.2, 1.06, -0.03), 0.01), 0.004)
    return d + 0.0008 * vnoise(P * 120, 8)


def body_sdf(P):
    M = mirror_x(P)
    d = ellipsoid(P, v3(0, 0.76, 0.0), (0.12, 0.09, 0.09))  # chest
    d = smin(d, ellipsoid(P, v3(0, 0.6, -0.025), (0.12, 0.11, 0.12)), 0.06)  # pot belly
    d = smin(d, ellipsoid(P, v3(0, 0.52, 0.025), (0.11, 0.07, 0.09)), 0.05)  # hips
    d = smin(d, capsule(M, v3(0.04, 0.83, -0.0), v3(0.16, 0.83, -0.01), 0.045, 0.042), 0.04)  # shoulders
    hunch = ellipsoid(P, v3(0, 0.8, 0.055), (0.09, 0.07, 0.06))
    d = smin(d, hunch, 0.05)
    # spine bumps + ribs
    sp = np.exp(-(P[:, 0] / 0.012) ** 2) * (P[:, 2] > 0.04)
    d = d - 0.004 * sp * (0.5 + 0.5 * np.sin(P[:, 1] * 160))
    rib = np.clip(1 - np.abs(P[:, 1] - 0.73) / 0.06, 0, 1) * (np.abs(P[:, 0]) > 0.05)
    d = d + 0.0025 * rib * np.sin(P[:, 1] * 190)
    # navel
    d = ssub(d, sphere(P, v3(0, 0.585, -0.145), 0.008), 0.006)
    # skinny long arms, knobbly elbows
    for s in (1, -1):
        sh, el = v3(0.16 * s, 0.83, -0.01), v3(0.215 * s, 0.6, 0.02)
        wr = v3(0.24 * s, 0.39, -0.03)
        d = smin(d, tube(P, [sh, el], [0.042, 0.03]), 0.03)
        d = smin(d, sphere(P, el + v3(0, 0, 0.012), 0.028), 0.02)
        d = smin(d, tube(P, [el, wr], [0.03, 0.022]), 0.015)
        d = smin(d, ellipsoid(P, (sh + el) / 2 + v3(0, 0, -0.01), (0.035, 0.07, 0.035)), 0.02)  # bicep
    # bowed legs, knobbly knees, long feet
    for s in (1, -1):
        hp, kn, an = v3(0.085 * s, 0.5, 0.03), v3(0.115 * s, 0.28, -0.02), v3(0.11 * s, 0.075, 0.03)
        d = smin(d, tube(P, [hp, kn], [0.055, 0.035]), 0.04)
        d = smin(d, sphere(P, kn + v3(0, 0, -0.012), 0.033), 0.02)
        d = smin(d, tube(P, [kn, an], [0.032, 0.022]), 0.02)
        foot = ellipsoid(P, v3(0.112 * s, 0.03, -0.03), (0.04, 0.03, 0.085))
        d = smin(d, foot, 0.03)
        for k, (dx, ln) in enumerate(((-0.02, 0.045), (0.0, 0.05), (0.022, 0.04))):
            base = v3(0.112 * s + dx * s, 0.025, -0.09)
            d = smin(d, capsule(P, base, base + v3(dx * 0.4 * s, -0.012, -ln), 0.014, 0.009), 0.012)
    d = smax(d, -P[:, 1] + 0.002, 0.01)
    return d


def hands_sdf(P):
    d = 1e9
    # right fist round the club handle
    ax = (CLUB_B - CLUB_A) / np.linalg.norm(CLUB_B - CLUB_A)
    side = np.cross(ax, v3(0, 0, -1))
    side /= np.linalg.norm(side)
    fwd = np.cross(side, ax)
    for i in range(4):
        c = CLUB_A + ax * (0.012 + i * 0.019)
        pts = [c + 0.03 * (np.cos(a) * side + np.sin(a) * fwd) for a in np.radians([0, 70, 140, 200, 245])]
        d = np.minimum(d, tube(P, pts, [0.0105, 0.01, 0.0092, 0.0085, 0.006]))
    d = smin(d, ellipsoid(P, CLUB_A + ax * 0.035 + side * 0.028, (0.025, 0.035, 0.028)), 0.015)
    d = smin(d, capsule(P, v3(0.24, 0.39, -0.03), CLUB_A + side * 0.02, 0.022, 0.026), 0.02)
    # left hand: long clawed fingers hanging
    L = ellipsoid(P, v3(-0.245, 0.345, -0.045), (0.018, 0.04, 0.032))
    L = smin(L, capsule(P, v3(-0.24, 0.39, -0.03), v3(-0.245, 0.35, -0.045), 0.021, 0.02), 0.02)
    for k, zo in enumerate((-0.022, -0.004, 0.014)):
        a = v3(-0.248, 0.31, -0.045 + zo)
        b = a + v3(0.004, -0.045, -0.006)
        c = b + v3(0.014, -0.035, -0.004)
        e = c + v3(0.012, -0.012, 0)
        L = smin(L, tube(P, [a, b, c, e], [0.0095, 0.0085, 0.007, 0.003]), 0.006)
    L = smin(L, tube(P, [v3(-0.236, 0.36, -0.07), v3(-0.228, 0.33, -0.088), v3(-0.222, 0.31, -0.09)],
                     [0.011, 0.009, 0.004]), 0.008)
    d = np.minimum(d, L)
    return d + 0.0006 * vnoise(P * 200, 3)


def skin_sdf(P):
    return np.minimum.reduce([big(head_sdf)(P), body_sdf(P), hands_sdf(P), big(ears_sdf)(P)])


def skin_color(V, N):
    V = np.where((V[:, 1] > 0.86)[:, None], HEAD_PIV0 + (V - HEAD_PIV1) / HEAD_K, V)
    lum = 0.5 * (0.88 + 0.16 * fbm(V * 18, 3, 2))
    col = np.stack([lum, lum, lum], 1)
    # paler belly, darker back, rosy nose + ear tips
    belly = np.exp(-((V[:, 1] - 0.6) ** 2 + (V[:, 2] + 0.12) ** 2 + V[:, 0] ** 2) / 0.006)
    col *= (1 + 0.25 * belly)[:, None]
    back = np.clip(V[:, 2] * 8, 0, 1)
    col *= (1 - 0.15 * back)[:, None]
    nose = np.exp(-np.sum((V - v3(0, 0.975, -0.26)) ** 2, 1) / 0.0006)
    ears = np.clip((np.abs(V[:, 0]) - 0.17) / 0.08, 0, 1) * (V[:, 1] > 0.95)
    rosy = np.clip(nose + ears * 0.8, 0, 1)
    col = col * (1 - rosy[:, None]) + (col * v3(1.6, 0.8, 0.75)) * rosy[:, None]
    warts = np.clip(fbm(V * 45, 2, 77) * 4 - 2.2, 0, 1)
    col *= (1 - 0.3 * warts)[:, None]
    return col


def bits_head(P):
    """Eyes, tusks, teeth."""
    M = mirror_x(P)
    eyes = sphere(M, v3(0.034, 1.017, -0.186), 0.0105)
    tusks = capsule(M, v3(0.032, 0.92, -0.19), v3(0.04, 0.975, -0.212), 0.0095, 0.002)
    teeth = 1e9
    for x in (0.008, 0.019):
        teeth = np.minimum(teeth, capsule(M, v3(x, 0.94, -0.212), v3(x, 0.932, -0.214), 0.0035, 0.002))
    return np.minimum.reduce([eyes, tusks, teeth])


def bits_body(P):
    d = 1e9
    for s in (1, -1):
        for dx, ln in ((-0.02, 0.045), (0.0, 0.05), (0.022, 0.04)):
            tip = v3(0.112 * s + dx * s + dx * 0.4 * s, 0.013, -0.09 - ln)
            d = np.minimum(d, capsule(P, tip + v3(0, 0.002, 0.012), tip + v3(0, -0.002, -0.008), 0.008, 0.003))
    for zo in (-0.022, -0.004, 0.014):
        tip = v3(-0.248 + 0.03, 0.31 - 0.092, -0.045 + zo - 0.01)
        d = np.minimum(d, capsule(P, tip, tip + v3(0.008, -0.012, 0), 0.0035, 0.001))
    return d


def bits_color(V, N):
    V = np.where((V[:, 1] > 0.8)[:, None], HEAD_PIV0 + (V - HEAD_PIV1) / HEAD_K, V)
    col = np.tile(v3(0.62, 0.55, 0.38), (len(V), 1))  # yellowed teeth/nails
    M = np.abs(V[:, 0])
    eye = (np.abs(V[:, 1] - 1.016) < 0.016) & (M > 0.018) & (M < 0.05) & (V[:, 2] < -0.17)
    rel = np.stack([M - 0.034, V[:, 1] - 1.017, V[:, 2] + 0.186], 1) / 0.0105
    front = -rel[:, 2]
    iris = np.clip((front - 0.6) / 0.06, 0, 1)
    ecol = v3(0.55, 0.45, 0.1) * (1 - iris[:, None]) + v3(0.9, 0.4, 0.02) * iris[:, None]
    slit = np.clip(1 - np.abs(rel[:, 0]) / 0.18, 0, 1) * (front > 0.75)
    ecol = ecol * (1 - slit[:, None])
    col[eye] = ecol[eye]
    return col


def bits_mask(V):
    V = np.where((V[:, 1] > 0.8)[:, None], HEAD_PIV0 + (V - HEAD_PIV1) / HEAD_K, V)
    M = np.abs(V[:, 0])
    return ((np.abs(V[:, 1] - 1.016) < 0.016) & (M > 0.018) & (M < 0.05) & (V[:, 2] < -0.17)).astype(float)


def cloth_sdf(P):
    M = mirror_x(P)
    # loincloth: belt + hanging flap front and back with torn edges
    belt = torus(P, v3(0, 0.505, 0.015), 0.105, 0.016)
    belt = smin(belt, ellipsoid(P, v3(0, 0.505, 0.015), (0.122, 0.028, 0.105)), 0.01)
    belt = smax(belt, -ellipsoid(P, v3(0, 0.505, 0.015), (0.1, 0.06, 0.085)), 0.005)
    d = belt
    for zs, zc in ((-1, -0.1), (1, 0.105)):
        flap = rbox(P, v3(0, 0.39, zc + zs * 0.01), (0.07, 0.11, 0.008), 0.006)
        tear = 0.29 + 0.025 * np.sin(P[:, 0] * 90) + 0.015 * np.sin(P[:, 0] * 230)
        flap = smax(flap, tear - P[:, 1], 0.004)
        d = smin(d, flap, 0.02)
    # strap across the chest with a pouch
    strap_pts = [v3(0.13, 0.84, -0.02), v3(0.05, 0.76, -0.1), v3(-0.06, 0.64, -0.12), v3(-0.115, 0.56, -0.06),
                 v3(-0.1, 0.62, 0.08), v3(0.02, 0.75, 0.1), v3(0.13, 0.84, 0.03)]
    strap = 1e9
    for i in range(len(strap_pts) - 1):
        strap = np.minimum(strap, capsule(P, strap_pts[i], strap_pts[i + 1], 0.013))
    d = np.minimum(d, strap)
    d = np.minimum(d, ellipsoid(P, v3(-0.12, 0.5, -0.05), (0.032, 0.04, 0.03)))  # pouch
    # forearm wraps
    for s in (1, -1):
        el, wr = v3(0.215 * s, 0.6, 0.02), v3(0.24 * s, 0.39, -0.03)
        wrap = capsule(P, el + (wr - el) * 0.55, wr, 0.028, 0.025)
        wrap = wrap + 0.003 * np.sin(P[:, 1] * 220)
        d = np.minimum(d, wrap)
    return d + 0.0012 * vnoise(P * 140, 21)


def cloth_color(V, N):
    col = np.tile(v3(0.16, 0.09, 0.045), (len(V), 1))
    col *= (0.75 + 0.3 * fbm(V * 30, 3, 12))[:, None]
    belt = np.abs(V[:, 1] - 0.505) < 0.03
    col[belt] *= 0.6
    return col


def club_sdf(P):
    ax = (CLUB_B - CLUB_A)
    d = capsule(P, CLUB_A - ax * 0.12, CLUB_A + ax * 0.55, 0.016, 0.024)
    d = smin(d, capsule(P, CLUB_A + ax * 0.5, CLUB_B, 0.032, 0.05), 0.05)
    d = smin(d, sphere(P, CLUB_A + ax * 0.75, 0.035), 0.03)
    g = vnoise(np.stack([P[:, 0] * 80, P[:, 1] * 80, P[:, 2] * 80], 1), 31)
    d = d + 0.003 * g
    # iron spikes / nails
    for k in range(9):
        t = 0.62 + 0.35 * (k / 8)
        a = k * 2.4
        n = np.array([np.cos(a), 0.3 * np.sin(a * 1.7), np.sin(a)])
        n /= np.linalg.norm(n)
        base = CLUB_A + ax * t
        d = smin(d, capsule(P, base, base + n * 0.075, 0.009, 0.0015), 0.004)
    return d


def club_mask(V):
    ax = CLUB_B - CLUB_A
    t = ((V - CLUB_A) @ ax) / (ax @ ax)
    proj = CLUB_A + t[:, None] * ax
    r = np.linalg.norm(V - proj, axis=1)
    rr = 0.016 + np.clip(t, 0, 1) * 0.034
    return np.clip((r - rr - 0.012) / 0.01, 0, 1)


def club_color(V, N):
    m = club_mask(V)
    wood = v3(0.2, 0.11, 0.05) * (0.8 + 0.3 * vnoise(V * np.array([20, 20, 20]), 4))[:, None]
    iron = v3(0.22, 0.2, 0.2)
    return wood * (1 - m[:, None]) + iron * m[:, None]


# ------------------------------------------------------------- variants -----

def acc_pot(P):
    d = cyl(P, v3(0, 1.1, -0.1), 0.085, 0.04)
    d = smin(d, sphere(P, v3(0, 1.08, -0.1), 0.09), 0.03)
    d = smax(d, -(P[:, 1] - 1.05), 0.01)
    d = smin(d, torus(P, v3(0, 1.055, -0.1), 0.093, 0.009), 0.005)
    d = smin(d, capsule(P, v3(0.09, 1.1, -0.1), v3(0.14, 1.12, -0.1), 0.008), 0.01)
    return d + 0.0015 * vnoise(P * 60, 41)


def acc_shroom(P):
    q = P - v3(0, 1.13, -0.1)
    r = np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2)
    cap = ellipsoid(P, v3(0, 1.12, -0.1), (0.19, 0.11, 0.19))
    cap = smax(cap, -(q[:, 1] + 0.02 + 0.04 * (r / 0.19) ** 2), 0.02)
    return cap + 0.002 * vnoise(P * 50, 42)


def acc_shroom_color(V, N):
    col = np.tile(v3(0.75, 0.12, 0.45), (len(V), 1))
    spots = vnoise(V * 28, 43) > 0.45
    col[spots] = v3(1, 0.95, 0.95)
    under = (V[:, 1] < 1.1)
    col[under] = v3(0.85, 0.75, 0.7)
    return col


def acc_shroom_mask(V):
    return (vnoise(V * 28, 43) > 0.45).astype(float)


def acc_bog(P):
    q = P - v3(0, 1.095, -0.1)
    pad = np.maximum(np.abs(q[:, 1] - 0.02 * (q[:, 0] ** 2 + q[:, 2] ** 2) * 20) - 0.006,
                     np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2) - 0.17)
    notch = np.maximum(np.abs(q[:, 0]) - 0.01 - 0.4 * np.maximum(-q[:, 2], 0), -q[:, 2])
    pad = smax(pad, -notch, 0.004)
    flower = sphere(P, v3(0.06, 1.12, -0.09), 0.025)
    for k in range(6):
        a = k * np.pi / 3
        flower = smin(flower, ellipsoid(P, v3(0.06 + np.cos(a) * 0.025, 1.12, -0.09 + np.sin(a) * 0.025),
                                        (0.018, 0.008, 0.018)), 0.006)
    slime = capsule(P, v3(-0.1, 1.08, -0.15), v3(-0.11, 1.0, -0.17), 0.012, 0.006)
    return np.minimum.reduce([pad, flower, slime])


def acc_bog_color(V, N):
    col = np.tile(v3(0.1, 0.3, 0.06), (len(V), 1))
    fl = np.linalg.norm(V - v3(0.06, 1.12, -0.09), axis=1) < 0.05
    col[fl] = v3(1.0, 0.5, 0.8)
    sl = V[:, 1] < 1.07
    col[sl] = v3(0.3, 0.9, 0.1)
    return col


def acc_frost(P):
    d = torus(P, v3(0, 1.08, -0.1), 0.085, 0.012)
    for k in range(7):
        a = k * 2 * np.pi / 7
        base = v3(np.cos(a) * 0.085, 1.08, -0.1 + np.sin(a) * 0.085)
        tip = base + v3(np.cos(a) * 0.03, 0.12 + 0.05 * (k % 2), np.sin(a) * 0.03)
        d = smin(d, capsule(P, base, tip, 0.018, 0.002), 0.008)
    return d


def acc_frost_color(V, N):
    return np.tile(v3(0.6, 0.85, 1.0), (len(V), 1))


def acc_shadow(P):
    hood = tube(P, [v3(0, 0.98, -0.07), v3(0, 1.1, -0.08), v3(0, 1.22, -0.03), v3(0, 1.3, 0.05)],
                [0.115, 0.1, 0.05, 0.01])
    hood = smax(hood, -ellipsoid(P, v3(0, 1.0, -0.17), (0.08, 0.1, 0.1)), 0.02)
    hood = smax(hood, -(P[:, 1] - 0.9), 0.01)
    drape = ellipsoid(P, v3(0, 0.88, -0.02), (0.15, 0.06, 0.13))
    drape = smax(drape, -ellipsoid(P, v3(0, 0.85, -0.02), (0.12, 0.06, 0.1)), 0.01)
    return smin(hood, drape, 0.04) + 0.003 * vnoise(P * 40, 44)


def acc_shadow_color(V, N):
    return np.tile(v3(0.04, 0.025, 0.06), (len(V), 1))


def acc_ember(P):
    d = 1e9
    for k, (x, h) in enumerate(((-0.05, 0.14), (0.0, 0.2), (0.05, 0.15), (-0.02, 0.1), (0.03, 0.11))):
        z = -0.07 + 0.03 * (k % 2)
        d = smin(d, tube(P, [v3(x, 1.06, z), v3(x * 1.3, 1.06 + h * 0.5, z + 0.02),
                             v3(x * 0.9 + 0.01, 1.06 + h, z + 0.05)], [0.035, 0.022, 0.003]), 0.02)
    return d


def acc_ember_color(V, N):
    t = np.clip((V[:, 1] - 1.06) / 0.18, 0, 1)
    return v3(1.0, 0.3, 0.03) * (1 - t[:, None]) + v3(1.0, 0.85, 0.2) * t[:, None]


def acc_golden(P):
    band = smax(np.abs(np.sqrt(P[:, 0] ** 2 + (P[:, 2] + 0.1) ** 2) - 0.085) - 0.008,
                np.abs(P[:, 1] - 1.1) - 0.03, 0.004)
    d = band
    for k in range(5):
        a = k * 2 * np.pi / 5 + 0.3
        base = v3(np.cos(a) * 0.085, 1.12, -0.1 + np.sin(a) * 0.085)
        d = smin(d, capsule(P, base, base + v3(0, 0.05, 0), 0.012, 0.003), 0.006)
        d = smin(d, sphere(P, base + v3(0, 0.056, 0), 0.008), 0.004)
    gem = sphere(P, v3(0, 1.1, -0.19), 0.014)
    return np.minimum(d, gem)


def acc_golden_color(V, N):
    col = np.tile(v3(1.0, 0.72, 0.2), (len(V), 1))
    gem = np.linalg.norm(V - v3(0, 1.1, -0.19), axis=1) < 0.018
    col[gem] = v3(1.0, 0.1, 0.2)
    return col


HEAD_PIV0 = v3(0, 0.9, -0.08)
HEAD_PIV1 = v3(0, 0.885, -0.1)
HEAD_K = 1.3


def big(fn):
    """Goblins have big heads: scales a head-space shape up around the neck."""
    def f(P):
        return fn(HEAD_PIV0 + (P - HEAD_PIV1) / HEAD_K) * HEAD_K
    return f


def to_big(p):
    return HEAD_PIV1 + (np.asarray(p, float) - HEAD_PIV0) * HEAD_K


def head_part_color(fn):
    def f(V, N):
        return fn(HEAD_PIV0 + (V - HEAD_PIV1) / HEAD_K, N)
    return f


def scene(P):
    return np.minimum.reduce([skin_sdf(P), cloth_sdf(P), club_sdf(P), bits_all(P)])


def bits_all(P):
    head = big(bits_head)(P)
    return np.minimum(head, bits_body(P))


SKIN_BONES = {"Hips": 1, "Spine": 1, "Chest": 1, "Neck": 0.8, "Head": 1.2, "Ear_L": 1.5, "Ear_R": 1.5,
              "Shoulder_L": 0.5, "Shoulder_R": 0.5, "UpperArm_L": 1, "UpperArm_R": 1, "Forearm_L": 1,
              "Forearm_R": 1, "Hand_L": 1, "Hand_R": 1, "Thigh_L": 1, "Thigh_R": 1, "Shin_L": 1,
              "Shin_R": 1, "Foot_L": 1, "Foot_R": 1}
B = dict(lo=(-0.36, 0.78, -0.4), hi=(0.36, 1.48, 0.16))
parts = [
    dict(name="Skin", fn=skin_sdf, lo=(-0.42, -0.01, -0.4), hi=(0.42, 1.22, 0.17), h=0.0035 * Q,
         tris=12000, color=skin_color, mat=(0.6, 0.0), bones=SKIN_BONES, ao=0.035, power=5.0),
    dict(name="Bits", fn=bits_all, lo=(-0.3, -0.01, -0.36), hi=(0.3, 1.06, 0.0), h=0.0015 * Q, tris=2500,
         color=bits_color, mask=bits_mask, mat=(0.2, 0.0), bake_ao=False,
         bones={"Head": 1, "Foot_L": 1, "Foot_R": 1, "Hand_L": 1}),
    dict(name="Cloth", fn=cloth_sdf, lo=(-0.3, 0.25, -0.17), hi=(0.3, 0.88, 0.16), h=0.0035 * Q, tris=4000,
         color=cloth_color, mat=(0.9, 0.0), ao=0.03,
         bones={"Hips": 1, "Spine": 1, "Chest": 1, "Loin": 0.7, "Forearm_L": 1.5, "Forearm_R": 1.5,
                "Thigh_L": 0.3, "Thigh_R": 0.3}),
    dict(name="Club", fn=club_sdf, lo=(0.12, -0.05, -0.47), hi=(0.42, 0.42, 0.06), h=0.0035 * Q, tris=2500,
         color=club_color, mask=club_mask, mat=(0.75, 0.0), bones="Hand_R"),
    dict(name="Acc_pot", fn=big(acc_pot), h=0.003 * Q, tris=1200, mat=(0.5, 0.6), bones="Head", ao=0.02,
         color=lambda V, N: np.tile(v3(0.25, 0.23, 0.22), (len(V), 1)), **B),
    dict(name="Acc_shroom", fn=big(acc_shroom), h=0.003 * Q, tris=1500, mat=(0.6, 0.0), bones="Head",
         color=head_part_color(acc_shroom_color), mask=lambda V: acc_shroom_mask(HEAD_PIV0 + (V - HEAD_PIV1) / HEAD_K), **B),
    dict(name="Acc_bog", fn=big(acc_bog), h=0.0025 * Q, tris=1500, mat=(0.5, 0.0), bones="Head",
         color=head_part_color(acc_bog_color), **B),
    dict(name="Acc_frost", fn=big(acc_frost), h=0.0025 * Q, tris=1200, mat=(0.15, 0.0), bones="Head",
         color=acc_frost_color, bake_ao=False, **B),
    dict(name="Acc_shadow", fn=big(acc_shadow), h=0.004 * Q, tris=1800, mat=(0.9, 0.0), bones="Head",
         color=acc_shadow_color, **B),
    dict(name="Acc_ember", fn=big(acc_ember), h=0.003 * Q, tris=1200, mat=(0.5, 0.0), bones="Head",
         color=head_part_color(acc_ember_color), bake_ao=False, **B),
    dict(name="Acc_golden", fn=big(acc_golden), h=0.0022 * Q, tris=1500, mat=(0.25, 1.0), bones="Head",
         color=head_part_color(acc_golden_color), **B),
]

if __name__ == "__main__":
    import os
    os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
    build_character(OUT, "Goblin", S, parts, scene)

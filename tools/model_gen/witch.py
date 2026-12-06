"""A witch riding a broom: hooked nose with a wart, stringy black hair,
pointed hat, tattered dress and cloak. Built in her riding pose.
The broom points along -Z (her front). Root sits at the broom's middle.
"""
import sys

import numpy as np

from build import Skeleton, build_character
from sdf import (capsule, ellipsoid, fbm, mirror_x, rbox, smax, smin, sphere, ssub,
                 torus, tube, v3, vnoise)

Q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
OUT = sys.argv[2] if len(sys.argv) > 2 else "../../models/characters/witch.glb"
rng = np.random.default_rng(5)
HC = v3(0, 1.1, -0.03)  # head centre

S = Skeleton()
S.add("Root", None, (0, 0, 0))
S.add("Broom", "Root", (0, 0.55, 0.0), (0, 0.55, -0.9))
S.add("Hips", "Root", (0, 0.63, 0.15), (0, 0.75, 0.12))
S.add("Spine", "Hips", (0, 0.75, 0.12))
S.add("Chest", "Spine", (0, 0.9, 0.06))
S.add("Neck", "Chest", (0, 1.0, 0.01))
S.add("Head", "Neck", (0, 1.06, -0.02), (0, 1.2, -0.04))
S.add("HatTip", "Head", (0, 1.32, 0.03), (0.02, 1.5, 0.22))
S.add("Hair1", "Head", (0, 1.1, 0.07))
S.add("Hair2", "Hair1", (0, 0.95, 0.24), (0, 0.84, 0.42))
for s, side in ((-1, "L"), (1, "R")):
    S.add("UpperArm_" + side, "Chest", (0.15 * s, 0.96, 0.06))
    S.add("Forearm_" + side, "UpperArm_" + side, (0.19 * s, 0.78, -0.07))
    S.add("Hand_" + side, "Forearm_" + side, (0.07 * s, 0.62, -0.3), (0.04 * s, 0.6, -0.36))
    S.add("Thigh_" + side, "Hips", (0.09 * s, 0.6, 0.12))
    S.add("Shin_" + side, "Thigh_" + side, (0.16 * s, 0.46, -0.12))
    S.add("Foot_" + side, "Shin_" + side, (0.15 * s, 0.17, 0.0), (0.15 * s, 0.13, -0.14))
    S.add("Cloak_" + side, "Chest", (0.12 * s, 0.96, 0.12), (0.22 * s, 0.5, 0.6))
    S.add("Skirt_" + side, "Hips", (0.13 * s, 0.58, 0.14), (0.22 * s, 0.3, 0.3))


def H(P):
    return P - HC


def head_sdf(P):
    q = H(P)
    M = mirror_x(q)
    d = ellipsoid(q, v3(0, 0.02, 0.01), (0.078, 0.095, 0.092))
    d = smin(d, ellipsoid(q, v3(0, -0.04, -0.035), (0.062, 0.07, 0.07)), 0.04)
    d = smin(d, ellipsoid(q, v3(0, -0.105, -0.06), (0.025, 0.03, 0.03)), 0.04)  # pointy chin
    d = smin(d, ellipsoid(M, v3(0.048, -0.01, -0.07), (0.022, 0.016, 0.02)), 0.015)  # cheekbones
    d = ssub(d, ellipsoid(M, v3(0.045, -0.05, -0.065), (0.02, 0.03, 0.02)), 0.02)  # sunken cheeks
    d = smin(d, capsule(M, v3(0.012, 0.022, -0.09), v3(0.055, 0.028, -0.075), 0.01, 0.008), 0.012)
    d = ssub(d, ellipsoid(M, v3(0.031, 0.0, -0.09), (0.019, 0.013, 0.016)), 0.01)
    lid = smax(sphere(M, v3(0.031, 0.001, -0.082), 0.0125), -(M[:, 1] - 0.0035), 0.003)
    d = smin(d, lid, 0.004)
    # long crooked nose with a wart
    d = smin(d, tube(q, [v3(0, 0.012, -0.092), v3(0.004, -0.02, -0.13), v3(0.002, -0.05, -0.15),
                         v3(-0.004, -0.062, -0.14)], [0.009, 0.012, 0.009, 0.006]), 0.012)
    d = smin(d, sphere(q, v3(0.012, -0.03, -0.138), 0.0065), 0.003)
    d = smin(d, sphere(M, v3(0.012, -0.048, -0.112), 0.009), 0.008)
    # thin grinning mouth
    grin = capsule(q, v3(-0.03, -0.068, -0.082), v3(0.0, -0.075, -0.09), 0.004)
    grin = np.minimum(grin, capsule(q, v3(0.0, -0.075, -0.09), v3(0.032, -0.064, -0.08), 0.004))
    d = ssub(d, grin, 0.005)
    ear = ellipsoid(M, v3(0.08, -0.005, 0.01), (0.01, 0.025, 0.016))
    d = smin(d, ear, 0.008)
    d = smin(d, capsule(P, v3(0, 0.95, 0.04), v3(0, 1.06, -0.02), 0.035), 0.03)
    wr = np.clip(1 - np.abs(q[:, 1] + 0.06) / 0.04, 0, 1) * np.clip(1 - np.abs(M[:, 0] - 0.04) / 0.02, 0, 1)
    d = d + 0.001 * np.sin(q[:, 1] * 300) * wr
    return d + 0.0008 * vnoise(P * 150, 3)


def eye_sdf(P):
    return sphere(mirror_x(H(P)), v3(0.031, 0.0, -0.08), 0.0112)


def eye_color(V, N):
    q = mirror_x(H(V))
    rel = (q - v3(0.031, 0.0, -0.08)) / 0.0112
    front = -rel[:, 2]
    col = np.tile(v3(0.7, 0.68, 0.45), (len(V), 1))
    iris = np.clip((front - 0.85) / 0.02, 0, 1)
    col = col * (1 - iris[:, None]) + v3(0.35, 0.8, 0.1) * iris[:, None]
    pupil = np.clip((front - 0.96) / 0.01, 0, 1)
    return col * (1 - pupil[:, None])


def hands_sdf(P):
    d = 1e9
    for s in (1, -1):
        hc = v3(0.065 * s, 0.6, -0.3)
        palm = ellipsoid(P, hc + v3(0.012 * s, 0.01, 0), (0.016, 0.03, 0.036))
        d = np.minimum(d, palm)
        for i, zo in enumerate((-0.026, -0.009, 0.008, 0.024)):
            a = v3(0.07 * s, 0.6, -0.3 + zo)
            pts = [a + v3(-0.005 * s, -0.005, 0)]
            for ang in np.radians([60, 140, 210]):
                pts.append(v3(0, 0.55, -0.3 + zo) + 0.032 * v3(np.cos(ang) * s, np.sin(ang), 0) * np.array([1, 1, 0]))
            d = smin(d, tube(P, pts, [0.009, 0.0085, 0.0075, 0.005]), 0.006)
        d = smin(d, capsule(P, v3(0.19 * s, 0.78, -0.07) + (v3(0.07 * s, 0.62, -0.3) - v3(0.19 * s, 0.78, -0.07)) * 0.6,
                            hc + v3(0.01 * s, 0.015, 0.02), 0.022, 0.02), 0.015)
    return d + 0.0006 * vnoise(P * 200, 7)


def skin_color(V, N):
    col = np.tile(v3(0.3, 0.38, 0.22), (len(V), 1)) * (0.88 + 0.14 * fbm(V * 30, 2, 2))[:, None]
    wart = np.linalg.norm(V - (HC + v3(0.012, -0.03, -0.138)), axis=1) < 0.009
    col[wart] = v3(0.25, 0.2, 0.12)
    lips = (np.abs(H(V)[:, 1] + 0.072) < 0.01) & (H(V)[:, 2] < -0.075) & (np.abs(V[:, 0]) < 0.035)
    col[lips] *= np.array([0.6, 0.4, 0.5])
    return col


HAIR = []
for i in range(34):
    a = np.radians(rng.uniform(-125, 125))
    root = HC + v3(0.088 * np.sin(a), 0.05 + rng.uniform(-0.03, 0.02), 0.02 + 0.085 * np.cos(a))
    HAIR.append((root, rng.uniform(0.25, 0.45), rng.uniform(0, 6), a))


def hair_sdf(P):
    q = H(P)
    d = smax(ellipsoid(q, v3(0, 0.03, 0.02), (0.092, 0.09, 0.098)), -(q[:, 2] + 0.05), 0.02)
    for (root, ln, seed, a) in HAIR:
        pts, rad = [], []
        for k in range(7):
            t = k / 6
            # hair streams back in the wind
            side = np.sin(a) * (0.09 + 0.05 * t)
            pts.append(v3(side + 0.015 * np.sin(t * 6 + seed), root[1] - ln * 0.45 * t - 0.03 * np.sin(seed) * t,
                          root[2] + ln * t * 0.95 + 0.01 * np.cos(t * 5 + seed)))
            rad.append(0.014 * (1 - t) + 0.003)
        d = smin(d, tube(P, pts, rad), 0.008)
    g = vnoise(np.stack([P[:, 0] * 150, P[:, 1] * 150, P[:, 2] * 10], 1), 5)
    return d + 0.0015 * g


def hair_color(V, N):
    g = vnoise(np.stack([V[:, 0] * 150, V[:, 1] * 150, V[:, 2] * 10], 1), 5)
    col = np.tile(v3(0.025, 0.02, 0.03), (len(V), 1)) * (0.8 + 0.4 * g)[:, None]
    streak = (np.abs(V[:, 0] - 0.03) < 0.02) & (V[:, 1] > 1.0)
    col[streak] = v3(0.35, 0.33, 0.36)
    return col


def hat_sdf(P):
    q = H(P)
    r = np.sqrt(q[:, 0] ** 2 + (q[:, 2] - 0.0) ** 2)
    ang = np.arctan2(q[:, 0], q[:, 2])
    R = 0.24 + 0.015 * np.sin(ang * 4)
    t = np.clip(r / R, 0, 1.2)
    ty = 0.075 - 0.04 * t ** 2 + 0.03 * t ** 2 * np.cos(ang)  # brim lifts at the back in the wind
    brim = np.maximum(np.abs(q[:, 1] - ty) - 0.01, r - R)
    cone = tube(P, [HC + v3(0, 0.08, 0.0), HC + v3(0, 0.18, 0.02), HC + v3(0.005, 0.27, 0.06),
                    HC + v3(0.012, 0.33, 0.13), HC + v3(0.02, 0.35, 0.21), HC + v3(0.025, 0.34, 0.26)],
                [0.105, 0.075, 0.048, 0.028, 0.013, 0.004])
    d = smin(brim, cone, 0.04)
    d = d + 0.004 * fbm(P * 15, 3, 9)
    band = torus(P, HC + v3(0, 0.1, 0.004), 0.098, 0.014)
    return smin(d, band, 0.005)


def hat_color(V, N):
    col = np.tile(v3(0.03, 0.025, 0.04), (len(V), 1)) * (0.8 + 0.3 * fbm(V * 8, 2, 4))[:, None]
    band = (np.abs(H(V)[:, 1] - 0.1) < 0.018) & (np.hypot(V[:, 0], H(V)[:, 2]) < 0.13)
    col[band] = v3(0.3, 0.05, 0.4)
    buckle = band & (H(V)[:, 2] < -0.08) & (np.abs(V[:, 0]) < 0.02)
    col[buckle] = v3(0.8, 0.6, 0.2)
    return col


def dress_sdf(P):
    M = mirror_x(P)
    # torso leaning forward over the broom
    d = ellipsoid(P, v3(0, 0.86, 0.08), (0.12, 0.13, 0.085))
    d = smin(d, ellipsoid(P, v3(0, 0.7, 0.13), (0.13, 0.1, 0.1)), 0.06)
    d = smin(d, capsule(M, v3(0.05, 0.96, 0.07), v3(0.15, 0.955, 0.065), 0.05, 0.045), 0.05)
    # sleeves, flared at the wrist
    for s in (1, -1):
        sh, el = v3(0.15 * s, 0.96, 0.06), v3(0.19 * s, 0.78, -0.07)
        wr = v3(0.07 * s, 0.62, -0.3)
        cuff = el + (wr - el) * 0.72
        d = smin(d, tube(P, [sh, el, cuff], [0.05, 0.048, 0.06]), 0.03)
    # thighs and the skirt draped over them, streaming back
    for s in (1, -1):
        hp, kn = v3(0.09 * s, 0.6, 0.12), v3(0.16 * s, 0.46, -0.12)
        an = v3(0.15 * s, 0.17, 0.0)
        d = smin(d, tube(P, [hp, kn], [0.075, 0.06]), 0.05)
        skirt = tube(P, [hp + v3(0.04 * s, 0, 0.05), kn + v3(0.03 * s, -0.04, 0.14),
                         an + v3(0.05 * s, 0.05, 0.3)], [0.08, 0.075, 0.05])
        d = smin(d, skirt, 0.06)
    # tattered hem
    hem_cut = 0.14 + 0.06 * np.sin(P[:, 2] * 40 + P[:, 0] * 25) + 0.03 * np.sin(P[:, 2] * 95)
    d = smax(d, hem_cut - P[:, 1], 0.01)
    d = d - 0.01 * np.sin(P[:, 0] * 60 + P[:, 2] * 25) * np.clip((0.6 - P[:, 1]) / 0.3, 0, 1)
    # cloak flying out behind
    for s in (1, -1):
        cl = tube(P, [v3(0.1 * s, 0.97, 0.12), v3(0.17 * s, 0.85, 0.3), v3(0.22 * s, 0.7, 0.5),
                      v3(0.24 * s, 0.6, 0.66)], [0.02, 0.02, 0.018, 0.012])
        wing = capsule(P, v3(0.0, 0.95, 0.15), v3(0.22 * s, 0.62, 0.62), 0.05, 0.11)
        wing = smax(wing, np.abs((P - v3(0, 0.95, 0.15)) @ np.array([0, 0.87, 0.49]) * 1.0) - 0.012, 0.006)
        d = smin(d, smin(cl, wing, 0.02), 0.03)
    # collar
    d = smin(d, torus(P, v3(0, 0.99, 0.03), 0.07, 0.022), 0.02)
    return d + 0.003 * fbm(P * 20, 3, 13)


def dress_color(V, N):
    col = np.tile(v3(0.035, 0.03, 0.055), (len(V), 1)) * (0.75 + 0.4 * fbm(V * 12, 3, 3))[:, None]
    purple = V[:, 1] > 0.96
    col[purple & (V[:, 2] < 0.1)] = v3(0.22, 0.05, 0.3)
    return col


def boots_sdf(P):
    M = mirror_x(P)
    d = tube(M, [v3(0.155, 0.3, -0.03), v3(0.15, 0.17, 0.0), v3(0.15, 0.13, -0.1), v3(0.15, 0.15, -0.2),
                 v3(0.152, 0.2, -0.24)], [0.04, 0.042, 0.035, 0.018, 0.006])
    return d + 0.001 * vnoise(P * 120, 1)


def boots_color(V, N):
    return np.tile(v3(0.04, 0.03, 0.025), (len(V), 1))


def broom_sdf(P):
    ys = np.linspace(0.62, -0.95, 18)
    pts = [v3(0.008 * np.sin(z * 7), 0.55 + 0.015 * np.sin(z * 3.3) + 0.04 * max(0, -z - 0.6), z) for z in ys]
    d = tube(P, pts, [0.022] * len(pts))
    d = smin(d, sphere(P, pts[-1] + v3(0, 0.02, -0.02), 0.03), 0.02)
    # bristles: bundle of twigs flaring out behind
    for k in range(70):
        a = rng.uniform(0, 2 * np.pi)
        r0 = rng.uniform(0.0, 0.04)
        r1 = rng.uniform(0.07, 0.15)
        L = rng.uniform(0.42, 0.55)
        st = v3(np.cos(a) * r0, 0.55 + np.sin(a) * r0, 0.58)
        en = v3(np.cos(a) * r1, 0.55 + np.sin(a) * r1 * 0.8 - 0.02, 0.58 + L)
        d = np.minimum(d, capsule(P, st, en, 0.012, 0.006))
    d = smin(d, capsule(P, v3(0, 0.55, 0.6), v3(0, 0.55, 0.72), 0.055, 0.075), 0.02)
    d = np.minimum(d, torus(P, v3(0, 0.55, 0.62), 0.05, 0.008, rot=np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]])))
    g = vnoise(np.stack([P[:, 0] * 90, P[:, 1] * 90, P[:, 2] * 8], 1), 17)
    return d + 0.0015 * g


def broom_color(V, N):
    g = vnoise(np.stack([V[:, 0] * 90, V[:, 1] * 90, V[:, 2] * 8], 1), 17)
    col = v3(0.2, 0.11, 0.05) * (0.75 + 0.35 * g)[:, None]
    bristle = V[:, 2] > 0.59
    col[bristle] = (v3(0.42, 0.32, 0.14) * (0.7 + 0.4 * g)[:, None])[bristle]
    cord = (np.abs(V[:, 2] - 0.62) < 0.012)
    col[cord] = v3(0.3, 0.08, 0.35)
    return col


def scene(P):
    return np.minimum.reduce([head_sdf(P), hands_sdf(P), hair_sdf(P), hat_sdf(P), dress_sdf(P),
                              boots_sdf(P), broom_sdf(P)])


parts = [
    dict(name="Skin", fn=lambda P: np.minimum(head_sdf(P), hands_sdf(P)), lo=(-0.16, 0.5, -0.4),
         hi=(0.16, 1.22, 0.12), h=0.003 * Q, tris=7000, color=skin_color, mat=(0.6, 0.0),
         bones={"Head": 1, "Neck": 0.5, "Hand_L": 1, "Hand_R": 1, "Forearm_L": 0.5, "Forearm_R": 0.5}),
    dict(name="Eyes", fn=eye_sdf, lo=(-0.06, 1.08, -0.13), hi=(0.06, 1.12, -0.06), h=0.0012 * Q, tris=800,
         color=eye_color, mat=(0.1, 0.0), bones="Head", bake_ao=False),
    dict(name="Hair", fn=hair_sdf, lo=(-0.26, 0.78, -0.14), hi=(0.26, 1.22, 0.66), h=0.004 * Q, tris=6000,
         color=hair_color, mat=(0.5, 0.0), bones={"Head": 1.5, "Hair1": 1, "Hair2": 1}),
    dict(name="Hat", fn=hat_sdf, lo=(-0.27, 1.12, -0.27), hi=(0.27, 1.48, 0.33), h=0.004 * Q, tris=4000,
         color=hat_color, mat=(0.85, 0.0), bones={"Head": 2.0, "HatTip": 1}, power=3.0),
    dict(name="Dress", fn=dress_sdf, lo=(-0.38, 0.05, -0.32), hi=(0.38, 1.05, 0.78), h=0.006 * Q, tris=7000,
         color=dress_color, mat=(0.9, 0.0),
         bones={"Hips": 1, "Spine": 1, "Chest": 1.2, "UpperArm_L": 1, "UpperArm_R": 1, "Forearm_L": 1,
                "Forearm_R": 1, "Thigh_L": 1, "Thigh_R": 1, "Shin_L": 0.6, "Shin_R": 0.6, "Cloak_L": 1.2,
                "Cloak_R": 1.2, "Skirt_L": 1, "Skirt_R": 1}),
    dict(name="Boots", fn=boots_sdf, lo=(-0.22, 0.08, -0.28), hi=(0.22, 0.36, 0.06), h=0.003 * Q, tris=1500,
         color=boots_color, mat=(0.5, 0.0), bones={"Foot_L": 1, "Foot_R": 1, "Shin_L": 0.5, "Shin_R": 0.5}),
    dict(name="Broom", fn=broom_sdf, lo=(-0.2, 0.36, -1.02), hi=(0.2, 0.74, 1.17), h=0.004 * Q, tris=6000,
         color=broom_color, mat=(0.85, 0.0), bones="Broom"),
]

if __name__ == "__main__":
    import os
    os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
    build_character(OUT, "Witch", S, parts, scene)

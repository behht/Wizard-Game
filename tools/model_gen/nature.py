"""Rocks, pines and big gnarled trees for the landscape (static meshes).
Run: python3 nature.py [quality]
UV2.y mask: rocks 0; trees 0 = bark, 1 = needles/leaves, 2 = glowing fungus, 3 = moss.
"""
import sys

import numpy as np

from build import build_static
from sdf import capsule, ellipsoid, fbm, smax, smin, sphere, tube, v3, vnoise, cyl

Q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
OUT = "../../models/nature/"


# ------------------------------------------------------------------ rocks ---
def make_rock(seed):
    rng = np.random.default_rng(seed)
    rad = np.array([rng.uniform(0.8, 1.2), rng.uniform(0.5, 0.8), rng.uniform(0.7, 1.1)])
    planes = [(lambda n: n / np.linalg.norm(n))(rng.normal(size=3) * np.array([1, 0.6, 1])) for _ in range(8)]
    offs = [rng.uniform(0.3, 0.6) for _ in range(8)]

    def fn(P):
        q = P - v3(0, rad[1] * 0.55, 0)
        d = ellipsoid(q, v3(0, 0, 0), rad)
        for n, o in zip(planes, offs):
            d = smax(d, q @ n - o * float(np.abs(n) @ rad), 0.035)  # fractured faces
        d = d + 0.06 * fbm(P * 1.6, 4, seed) + 0.03 * fbm(P * 7, 3, seed + 5)
        d = d + 0.012 * np.sin(P[:, 1] * 28 + fbm(P * 2, 2, seed + 9) * 4)  # strata
        return smax(d, -P[:, 1] - 0.15, 0.05)

    def color(V, N):
        base = v3(0.33, 0.31, 0.4) * (0.8 + 0.3 * fbm(V * 3, 3, seed + 2))[:, None]
        streak = np.clip(fbm(V * np.array([2, 8, 2]), 2, seed + 3) * 2, 0, 1)
        return base * (1 - 0.25 * streak[:, None])
    return dict(fn=fn, lo=(-1.6, -0.3, -1.6), hi=(1.6, 1.8, 1.6), h=0.035 * Q, tris=1100, color=color)


# ------------------------------------------------------------------- pine ---
def pine_parts(seed):
    rng = np.random.default_rng(seed)
    H = 4.6

    def trunk(P):
        d = capsule(P, v3(0, -0.2, 0), v3(0, H * 0.92, 0), 0.13, 0.03)
        return d + 0.01 * vnoise(np.stack([P[:, 0] * 30, P[:, 1] * 3, P[:, 2] * 30], 1), seed)

    tiers = []
    for k in range(9):
        t = k / 8
        top = 0.9 + t * (H - 0.9)
        R = 1.25 * (1 - t) ** 0.9 + 0.12
        tiers.append((top, R, rng.uniform(0, 6)))

    def needles(P):
        d = 1e9
        r = np.sqrt(P[:, 0] ** 2 + P[:, 2] ** 2)
        ang = np.arctan2(P[:, 0], P[:, 2])
        for (top, R, ph) in tiers:
            depth = R * 0.75 + 0.25
            Rj = R * (0.78 + 0.22 * np.abs(np.sin(ang * 3.5 + ph)) ** 0.6)
            frac = np.clip((top - P[:, 1]) / depth, 0, 1)
            # drooping skirt: radius grows down the tier, edges sag
            surf = r - Rj * frac ** 0.8
            thick = np.maximum(P[:, 1] - top, (top - depth) - P[:, 1] + 0.15 * (r / max(R, 0.1)) ** 2)
            di = np.maximum(surf, thick)
            d = np.minimum(d, di)
        return d + 0.05 * fbm(P * 4, 3, seed) + 0.02 * vnoise(P * 14, seed + 1)

    def needle_color(V, N):
        c = v3(0.04, 0.11, 0.09) * (0.7 + 0.5 * fbm(V * 2.5, 2, seed + 4))[:, None]
        tip = np.clip((np.sqrt(V[:, 0] ** 2 + V[:, 2] ** 2) - 0.3) / 1.0, 0, 1)
        return c * (0.8 + 0.5 * tip[:, None])

    def bark_color(V, N):
        return np.tile(v3(0.12, 0.08, 0.06), (len(V), 1))
    scene = lambda P: np.minimum(trunk(P), needles(P))
    return [dict(fn=trunk, lo=(-0.3, -0.3, -0.3), hi=(0.3, H, 0.3), h=0.03 * Q, tris=250, color=bark_color, mask=0.0),
            dict(fn=needles, lo=(-1.6, 0.0, -1.6), hi=(1.6, H + 0.2, 1.6), h=0.045 * Q, tris=1500,
                 color=needle_color, mask=1.0, ao=0.4)], scene


# ---------------------------------------------------------- gnarled tree ---
def gnarled_parts(seed):
    rng = np.random.default_rng(seed)
    branches = []  # (points, radii)
    # twisting trunk
    pts, rads = [], []
    for k in range(9):
        t = k / 8
        a = t * 2.5 + seed
        pts.append(v3(np.sin(a) * 0.35 * t, t * 4.2, np.cos(a) * 0.3 * t))
        rads.append(0.55 * (1 - t) ** 1.2 + 0.12)
    branches.append((pts, rads))
    top = pts[-1]

    def grow(start, direction, length, r0, depth):
        p, d = start, direction / np.linalg.norm(direction)
        ps, rs = [p], [r0]
        for k in range(5):
            d = d + rng.normal(size=3) * 0.35 + v3(0, 0.12 if depth < 2 else -0.1, 0)
            d /= np.linalg.norm(d)
            p = p + d * length / 5
            ps.append(p)
            rs.append(r0 * (1 - (k + 1) / 6) + 0.025)
        branches.append((ps, rs))
        if depth < 2:
            for _ in range(2):
                i = rng.integers(2, 5)
                grow(ps[i], d + rng.normal(size=3) * 0.8, length * 0.55, rs[i] * 0.75, depth + 1)
    for k in range(4):
        ang = k * np.pi / 2 + rng.uniform(-0.4, 0.4)
        start = pts[rng.integers(5, 8)]
        grow(start, v3(np.cos(ang), rng.uniform(0.3, 0.8), np.sin(ang)), rng.uniform(2.2, 3.2), 0.2, 0)
    grow(top, v3(0, 1, 0.2), 1.8, 0.14, 1)
    roots = []
    for k in range(6):
        ang = k * np.pi / 3 + rng.uniform(-0.3, 0.3)
        dx, dz = np.cos(ang), np.sin(ang)
        roots.append(([v3(dx * 0.2, 0.6, dz * 0.2), v3(dx * 0.7, 0.2, dz * 0.7), v3(dx * 1.3, -0.05, dz * 1.3),
                       v3(dx * 1.8, -0.25, dz * 1.8)], [0.3, 0.2, 0.12, 0.05]))
    fungus = [(rng.uniform(0.6, 3.0), rng.uniform(0, 2 * np.pi)) for _ in range(7)]

    def bark(P):
        d = 1e9
        for (ps, rs) in branches + roots:
            d = smin(d, tube(P, ps, rs), 0.12)
        g = vnoise(np.stack([P[:, 0] * 14, P[:, 1] * 2.2, P[:, 2] * 14], 1), seed)
        return d + 0.03 * g + 0.012 * fbm(P * 10, 2, seed + 3)

    def trunk_r(y):
        t = np.clip(y / 4.2, 0, 1)
        return 0.55 * (1 - t) ** 1.2 + 0.12

    def fungus_fn(P):
        d = 1e9
        for (y, a) in fungus:
            t = y / 4.2
            ax = t * 2.5 + seed
            c = v3(np.sin(ax) * 0.35 * t, y, np.cos(ax) * 0.3 * t)
            r = trunk_r(y)
            c2 = c + v3(np.cos(a), 0, np.sin(a)) * (r + 0.05)
            shelf = ellipsoid(P, c2, (0.22, 0.05, 0.22))
            d = np.minimum(d, smax(shelf, -(P[:, 1] - c2[1] + 0.02), 0.01))
        return d

    moss = []
    for (ps, rs) in branches[1:]:
        if len(moss) > 14:
            break
        p = ps[len(ps) // 2]
        moss.append((p, rng.uniform(0.5, 1.1)))

    def moss_fn(P):
        d = 1e9
        for (p, L) in moss:
            d = np.minimum(d, capsule(P, p, p + v3(0.05, -L, 0.03), 0.06, 0.015))
        return d + 0.015 * vnoise(P * np.array([30, 4, 30]), seed + 7)

    def bark_color(V, N):
        g = vnoise(np.stack([V[:, 0] * 14, V[:, 1] * 2.2, V[:, 2] * 14], 1), seed)
        return v3(0.1, 0.075, 0.08) * (0.7 + 0.5 * g)[:, None]
    scene = lambda P: np.minimum(np.minimum(bark(P), fungus_fn(P)), moss_fn(P))
    lo, hi = (-4.5, -0.5, -4.5), (4.5, 8.5, 4.5)
    return [dict(fn=bark, lo=lo, hi=hi, h=0.04 * Q, tris=6000, color=bark_color, mask=0.0, ao=0.3),
            dict(fn=fungus_fn, lo=lo, hi=hi, h=0.025 * Q, tris=600, mask=2.0, bake_ao=False,
                 color=lambda V, N: np.tile(v3(0.3, 0.9, 1.0), (len(V), 1))),
            dict(fn=moss_fn, lo=lo, hi=hi, h=0.025 * Q, tris=900, mask=3.0, bake_ao=False,
                 color=lambda V, N: np.tile(v3(0.12, 0.2, 0.1), (len(V), 1)))], scene


if __name__ == "__main__":
    import os
    only = sys.argv[2] if len(sys.argv) > 2 else "all"
    os.makedirs(OUT, exist_ok=True)
    rocks = []
    for i in range(5):
        r = make_rock(100 + i)
        rocks.append((f"Rock{i}", [r], r["fn"]))
    if only in ("all", "rocks"):
        build_static(OUT + "rocks.glb", rocks)
    if only == "rocks":
        sys.exit()
    pines = []
    for i in range(2):
        parts, scene = pine_parts(200 + i)
        pines.append((f"Pine{i}", parts, scene))
    build_static(OUT + "pines.glb", pines)
    trees = []
    for i in range(2):
        parts, scene = gnarled_parts(300 + i)
        trees.append((f"Gnarled{i}", parts, scene))
    build_static(OUT + "gnarled_trees.glb", trees)

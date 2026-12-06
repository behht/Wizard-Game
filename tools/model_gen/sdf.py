"""Tiny signed-distance-field sculpting kit.

Characters are sculpted as smooth blends of soft shapes (no boxes), meshed
with marching cubes, decimated, coloured per vertex with baked ambient
occlusion, skinned to a simple skeleton and written out as .glb files that
Godot imports on its own.

Every shape function takes points P (N,3) and returns distances (N,).
"""
import numpy as np

# ------------------------------------------------------------------ noise ---

def _hash(ix, iy, iz, seed=0):
    h = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263
         + iz.astype(np.int64) * 2147483647 + seed * 1013904223) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFF).astype(np.float64) / 65535.0


def vnoise(P, seed=0):
    """Smooth value noise in [-1, 1]."""
    i = np.floor(P)
    f = P - i
    u = f * f * f * (f * (f * 6 - 15) + 10)
    ix, iy, iz = i[:, 0].astype(np.int64), i[:, 1].astype(np.int64), i[:, 2].astype(np.int64)
    out = 0.0
    for dx in (0, 1):
        wx = u[:, 0] if dx else 1 - u[:, 0]
        for dy in (0, 1):
            wy = u[:, 1] if dy else 1 - u[:, 1]
            for dz in (0, 1):
                wz = u[:, 2] if dz else 1 - u[:, 2]
                out = out + wx * wy * wz * _hash(ix + dx, iy + dy, iz + dz, seed)
    return out * 2.0 - 1.0


def fbm(P, octaves=4, seed=0, lac=2.0, gain=0.5):
    amp, tot, norm = 1.0, 0.0, 0.0
    Q = P.copy()
    for o in range(octaves):
        tot = tot + amp * vnoise(Q, seed + o * 17)
        norm += amp
        amp *= gain
        Q = Q * lac + 3.17
    return tot / norm


# ----------------------------------------------------------------- shapes ---

def v3(*a):
    return np.array(a, dtype=np.float64)


def sphere(P, c, r):
    return np.linalg.norm(P - c, axis=1) - r


def ellipsoid(P, c, rad):
    rad = np.asarray(rad, dtype=np.float64)
    q = (P - c) / rad
    k0 = np.linalg.norm(q, axis=1)
    k1 = np.linalg.norm(q / rad, axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def capsule(P, a, b, ra, rb=None):
    """Tapered capsule from a (radius ra) to b (radius rb)."""
    if rb is None:
        rb = ra
    ba = b - a
    pa = P - a
    L2 = max(float(ba @ ba), 1e-12)
    t = np.clip((pa @ ba) / L2, 0.0, 1.0)
    d = np.linalg.norm(pa - t[:, None] * ba, axis=1)
    return d - (ra + (rb - ra) * t)


def tube(P, pts, radii):
    """Smooth chain of tapered capsules through a list of points."""
    d = None
    for i in range(len(pts) - 1):
        di = capsule(P, pts[i], pts[i + 1], radii[i], radii[i + 1])
        d = di if d is None else np.minimum(d, di)
    return d


def rbox(P, c, half, r, rot=None):
    q = P - c
    if rot is not None:
        q = q @ rot
    q = np.abs(q) - (np.asarray(half) - r)
    return (np.linalg.norm(np.maximum(q, 0.0), axis=1)
            + np.minimum(np.max(q, axis=1), 0.0) - r)


def torus(P, c, R, r, rot=None):
    q = P - c
    if rot is not None:
        q = q @ rot
    xz = np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2) - R
    return np.sqrt(xz ** 2 + q[:, 1] ** 2) - r


def cyl(P, c, r, h, rot=None):
    q = P - c
    if rot is not None:
        q = q @ rot
    d0 = np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2) - r
    d1 = np.abs(q[:, 1]) - h
    return np.minimum(np.maximum(d0, d1), 0.0) + np.sqrt(
        np.maximum(d0, 0) ** 2 + np.maximum(d1, 0) ** 2)


def rot_x(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_y(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_z(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


# ------------------------------------------------------------- operators ---

def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def ssub(a, b, k):
    """a minus b."""
    return smax(a, -b, k)


def sunion(ds, k):
    d = ds[0]
    for x in ds[1:]:
        d = smin(d, x, k)
    return d


def mirror_x(P):
    Q = P.copy()
    Q[:, 0] = np.abs(Q[:, 0])
    return Q

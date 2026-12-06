"""Meshing, skinning and .glb export for the SDF characters."""
import json
import struct

import fast_simplification
import numpy as np
import scipy.sparse as sp
from skimage.measure import marching_cubes


def eval_grid(fn, lo, hi, h, chunk=400_000):
    lo = np.asarray(lo, float)
    hi = np.asarray(hi, float)
    n = np.ceil((hi - lo) / h).astype(int) + 1
    xs = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    X, Y, Z = np.meshgrid(*xs, indexing="ij")
    P = np.stack([X.ravel(), Y.ravel(), Z.ravel()], axis=1)
    out = np.empty(len(P))
    for s in range(0, len(P), chunk):
        out[s:s + chunk] = fn(P[s:s + chunk])
    return out.reshape(n), lo


def sdf_normals(fn, V, eps):
    e = np.eye(3) * eps
    g = np.stack([fn(V + e[i]) - fn(V - e[i]) for i in range(3)], axis=1)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12)


def project(fn, V, iters=2, eps=1e-3):
    """Nudges vertices back onto the surface after decimation."""
    for _ in range(iters):
        N = sdf_normals(fn, V, eps)
        V = V - N * fn(V)[:, None]
    return V


def mesh_part(fn, lo, hi, h, target_tris):
    vol, origin = eval_grid(fn, lo, hi, h)
    if vol.min() >= 0:
        raise ValueError("part is empty inside its bounds")
    faces = {"-x": vol[0], "+x": vol[-1], "-y": vol[:, 0], "+y": vol[:, -1], "-z": vol[:, :, 0], "+z": vol[:, :, -1]}
    hit = [k for k, f in faces.items() if f.min() < 0]
    if hit:
        print("   ! warning: shape touches its bounds at", hit)
    V, F, _, _ = marching_cubes(vol, 0.0, spacing=(h, h, h))
    V = V + origin
    if len(F) > target_tris:
        V, F = fast_simplification.simplify(V.astype(np.float32), F.astype(np.int32),
                                            target_reduction=1.0 - target_tris / len(F))
        V = V.astype(np.float64)
    V = project(fn, V, 2, h * 0.25)
    N = sdf_normals(fn, V, h * 0.5)
    # Make triangles wind counter-clockwise seen from outside (glTF front face).
    fn_ = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    if (fn_ * N[F[:, 0]]).sum() < 0:
        F = F[:, ::-1]
    return V, F.astype(np.uint32), N


def bake_ao(scene_fn, V, N, dist=0.06, steps=5):
    occ = np.zeros(len(V))
    w = 1.0
    for i in range(1, steps + 1):
        hh = dist * i / steps
        d = scene_fn(V + N * hh)
        occ += w * np.clip(hh - d, 0.0, None) / hh
        w *= 0.7
    return np.clip(1.0 - occ * 0.55, 0.25, 1.0)


def _adjacency(F, n):
    i = np.concatenate([F[:, 0], F[:, 1], F[:, 2], F[:, 1], F[:, 2], F[:, 0]])
    j = np.concatenate([F[:, 1], F[:, 2], F[:, 0], F[:, 0], F[:, 1], F[:, 2]])
    A = sp.coo_matrix((np.ones(len(i)), (i, j)), shape=(n, n)).tocsr()
    A.data[:] = 1.0
    deg = np.asarray(A.sum(axis=1)).ravel()
    return sp.diags(1.0 / np.maximum(deg, 1)) @ A


def seg_dist(P, a, b):
    ba = b - a
    t = np.clip(((P - a) @ ba) / max(ba @ ba, 1e-12), 0, 1)
    return np.linalg.norm(P - a - t[:, None] * ba, axis=1)


def skin_weights(V, F, skeleton, allowed, power=4.0, smooth=3):
    """allowed: {bone_name: multiplier}. Returns joints (N,4) and weights (N,4)."""
    names = list(allowed.keys())
    idx = np.array([skeleton.index(nm) for nm in names])
    W = np.zeros((len(V), len(names)))
    for k, nm in enumerate(names):
        a, b = skeleton.segment(nm)
        d = seg_dist(V, a, b)
        W[:, k] = allowed[nm] / (d + 0.015) ** power
    W /= W.sum(axis=1, keepdims=True)
    if smooth and len(names) > 1:
        M = _adjacency(F, len(V))
        for _ in range(smooth):
            W = 0.5 * W + 0.5 * (M @ W)
    order = np.argsort(-W, axis=1)[:, :4]
    top = np.take_along_axis(W, order, axis=1)
    if top.shape[1] < 4:
        pad = 4 - top.shape[1]
        top = np.pad(top, ((0, 0), (0, pad)))
        order = np.pad(order, ((0, 0), (0, pad)))
    top[top < 0.02] = 0.0
    top /= np.maximum(top.sum(axis=1, keepdims=True), 1e-9)
    joints = idx[order]
    joints[top == 0] = 0
    return joints.astype(np.uint16), top.astype(np.float32)


class Skeleton:
    """Bones with identity rest rotations; only positions matter at rest.
    tail: where the bone 'points' (used for skin weights)."""

    def __init__(self):
        self.bones = []  # (name, parent, head, tail)

    def add(self, name, parent, head, tail=None):
        head = np.asarray(head, float)
        self.bones.append([name, parent, head, None if tail is None else np.asarray(tail, float)])
        return name

    def index(self, name):
        for i, b in enumerate(self.bones):
            if b[0] == name:
                return i
        raise KeyError(name)

    def segment(self, name):
        b = self.bones[self.index(name)]
        if b[3] is not None:
            return b[2], b[3]
        kids = [c for c in self.bones if c[1] == name]
        if kids:
            return b[2], kids[0][2]
        return b[2], b[2] + np.array([0, 0.01, 0])


# ------------------------------------------------------------- glb writer ---

class GLB:
    def __init__(self):
        self.bin = bytearray()
        self.views, self.accessors, self.meshes, self.materials = [], [], [], []

    def _blob(self, data, target=None):
        while len(self.bin) % 4:
            self.bin += b"\0"
        off = len(self.bin)
        self.bin += data
        v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
        if target:
            v["target"] = target
        self.views.append(v)
        return len(self.views) - 1

    def acc(self, arr, ctype, typ, target=None, minmax=False, normalized=False):
        view = self._blob(np.ascontiguousarray(arr).tobytes(), target)
        a = {"bufferView": view, "componentType": ctype, "count": int(len(arr)), "type": typ}
        if minmax:
            a["min"] = [float(x) for x in arr.min(axis=0)]
            a["max"] = [float(x) for x in arr.max(axis=0)]
        if normalized:
            a["normalized"] = True
        self.accessors.append(a)
        return len(self.accessors) - 1

    def material(self, name, rough=0.8, metal=0.0, emissive=None):
        m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1],
             "metallicFactor": metal, "roughnessFactor": rough}}
        if emissive:
            m["emissiveFactor"] = list(emissive)
        self.materials.append(m)
        return len(self.materials) - 1

    def mesh(self, name, V, N, F, color, uv0, uv1, joints=None, weights=None, mat=0):
        attrs = {
            "POSITION": self.acc(V.astype(np.float32), 5126, "VEC3", 34962, minmax=True),
            "NORMAL": self.acc(N.astype(np.float32), 5126, "VEC3", 34962),
            "COLOR_0": self.acc(color.astype(np.float32), 5126, "VEC4", 34962),
            "TEXCOORD_0": self.acc(uv0.astype(np.float32), 5126, "VEC2", 34962),
            "TEXCOORD_1": self.acc(uv1.astype(np.float32), 5126, "VEC2", 34962),
        }
        if joints is not None:
            attrs["JOINTS_0"] = self.acc(joints.astype(np.uint16), 5123, "VEC4", 34962)
            attrs["WEIGHTS_0"] = self.acc(weights.astype(np.float32), 5126, "VEC4", 34962)
        ind = self.acc(F.reshape(-1).astype(np.uint32), 5125, "SCALAR", 34963)
        self.meshes.append({"name": name, "primitives": [
            {"attributes": attrs, "indices": ind, "material": mat}]})
        return len(self.meshes) - 1

    def write(self, path, skeleton, mesh_entries, root_name, skinned):
        """mesh_entries: list of (node_name, mesh_index, skinned_bool, parent_bone_or_None)."""
        nodes = [{"name": root_name, "children": []}]
        joint_nodes = []
        bone_node = {}
        for (name, parent, head, _tail) in skeleton.bones:
            pnode = None if parent is None else bone_node[parent]
            phead = np.zeros(3) if parent is None else skeleton.bones[skeleton.index(parent)][2]
            nodes.append({"name": name, "translation": [float(x) for x in head - phead]})
            idx = len(nodes) - 1
            bone_node[name] = idx
            joint_nodes.append(idx)
            if pnode is None:
                nodes[0]["children"].append(idx)
            else:
                nodes[pnode].setdefault("children", []).append(idx)
        ibm = []
        for (_n, _p, head, _t) in skeleton.bones:
            m = np.eye(4)
            m[:3, 3] = -head
            ibm.append(m.T.reshape(-1))  # column-major
        ibm_acc = self.acc(np.array(ibm, dtype=np.float32), 5126, "MAT4")
        skins = [{"name": root_name + "Skin", "joints": joint_nodes,
                  "inverseBindMatrices": ibm_acc, "skeleton": joint_nodes[0]}]
        for (nname, mi, is_skinned, _pb) in mesh_entries:
            node = {"name": nname, "mesh": mi}
            if is_skinned:
                node["skin"] = 0
            nodes.append(node)
            nodes[0]["children"].append(len(nodes) - 1)
        gltf = {
            "asset": {"version": "2.0", "generator": "wizard-game sdf sculptor"},
            "scene": 0, "scenes": [{"name": root_name, "nodes": [0]}],
            "nodes": nodes, "meshes": self.meshes, "materials": self.materials,
            "skins": skins, "accessors": self.accessors, "bufferViews": self.views,
            "buffers": [{"byteLength": len(self.bin)}],
        }
        js = json.dumps(gltf, separators=(",", ":")).encode()
        js += b" " * ((4 - len(js) % 4) % 4)
        while len(self.bin) % 4:
            self.bin += b"\0"
        total = 12 + 8 + len(js) + 8 + len(self.bin)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total))
            f.write(struct.pack("<II", len(js), 0x4E4F534A))
            f.write(js)
            f.write(struct.pack("<II", len(self.bin), 0x004E4942))
            f.write(self.bin)


# ---------------------------------------------------------------- driver ---

def build_character(path, root_name, skeleton, parts, scene_fn, ao_dist=0.05, verbose=True):
    """parts: list of dicts with keys
         name, fn, lo, hi, h, tris, color(V,N)->(N,3), bones {bone: mult} or rigid bone name,
         mat (rough, metal), mask(V)->(N,) optional"""
    g = GLB()
    entries = []
    total = 0
    for p in parts:
        V, F, N = mesh_part(p["fn"], p["lo"], p["hi"], p["h"], p["tris"])
        # stored gamma-encoded: Godot keeps vertex colours as 8 bits, and dark
        # colours band badly in linear. Shaders square it back (pow 2.2).
        rgb = np.clip(p["color"](V, N), 0, 1) ** (1 / 2.2)
        ao = bake_ao(scene_fn, V, N, p.get("ao", ao_dist)) if p.get("bake_ao", True) else np.ones(len(V))
        col = np.concatenate([rgb, ao[:, None]], axis=1)
        mask = p["mask"](V) if "mask" in p else np.zeros(len(V))
        uv0 = V[:, :2].copy()
        uv1 = np.stack([V[:, 2], mask], axis=1)
        bones = p["bones"]
        if isinstance(bones, str):
            joints = np.zeros((len(V), 4), np.uint16)
            joints[:, 0] = skeleton.index(bones)
            weights = np.zeros((len(V), 4), np.float32)
            weights[:, 0] = 1
        else:
            joints, weights = skin_weights(V, F, skeleton, bones, p.get("power", 4.0), p.get("smooth", 3))
        rough, metal = p.get("mat", (0.8, 0.0))
        mi = g.mesh(p["name"], V, N, F, col, uv0, uv1, joints, weights, g.material(p["name"], rough, metal))
        entries.append((p["name"], mi, True, None))
        total += len(F)
        if verbose:
            print(f"  {p['name']:<14} {len(F):>6} tris")
    g.write(path, skeleton, entries, root_name, True)
    if verbose:
        print(f"  -> {path}  ({total} tris)")


def build_static(path, objects, verbose=True):
    """objects: list of (name, parts, scene_fn). Each object's parts are merged
    into one mesh (one surface), so a single shader can tell them apart by mask."""
    g = GLB()
    nodes = [{"name": "Root", "children": []}]
    total = 0
    for (oname, parts, scene_fn) in objects:
        Vs, Ns, Fs, Cs, M = [], [], [], [], []
        off = 0
        for p in parts:
            V, F, N = mesh_part(p["fn"], p["lo"], p["hi"], p["h"], p["tris"])
            rgb = np.clip(p["color"](V, N), 0, 1) ** (1 / 2.2)
            ao = bake_ao(scene_fn, V, N, p.get("ao", 0.08)) if p.get("bake_ao", True) else np.ones(len(V))
            Vs.append(V); Ns.append(N); Fs.append(F + off)
            Cs.append(np.concatenate([rgb, ao[:, None]], 1))
            m = p["mask"](V) if callable(p.get("mask")) else np.full(len(V), float(p.get("mask", 0.0)))
            M.append(m)
            off += len(V)
        V = np.concatenate(Vs); N = np.concatenate(Ns); F = np.concatenate(Fs); C = np.concatenate(Cs)
        mask = np.concatenate(M)
        uv0 = V[:, :2].copy()
        uv1 = np.stack([V[:, 2], mask], 1)
        mi = g.mesh(oname, V, N, F.astype(np.uint32), C, uv0, uv1, mat=g.material(oname))
        nodes.append({"name": oname, "mesh": mi})
        nodes[0]["children"].append(len(nodes) - 1)
        total += len(F)
        if verbose:
            print(f"  {oname:<14} {len(F):>6} tris")
    gltf = {"asset": {"version": "2.0", "generator": "wizard-game sdf sculptor"}, "scene": 0,
            "scenes": [{"name": "Root", "nodes": [0]}], "nodes": nodes, "meshes": g.meshes,
            "materials": g.materials, "accessors": g.accessors, "bufferViews": g.views,
            "buffers": [{"byteLength": len(g.bin)}]}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    while len(g.bin) % 4:
        g.bin += b"\0"
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(g.bin)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A))
        f.write(js)
        f.write(struct.pack("<II", len(g.bin), 0x004E4942))
        f.write(g.bin)
    if verbose:
        print(f"  -> {path}  ({total} tris)")

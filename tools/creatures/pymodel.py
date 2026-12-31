"""The creature kit in numpy, for looking at a species while its data is being written: the same meshes, paint and poses
as creature_mesh.gd, creature_painter.gd and creature_motion.gd, read from the same JSON, with no engine. An author's
aid only: the game never uses it, and the pictures that count are the game's."""
import copy
import json
import math
import os

import numpy as np

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "creatures")
S = 1 / 16.0
KINDS = {k: i for i, k in enumerate("matte coat hair leather metal eye glow cloth veil slime flame water leaf scale membrane chitin air ember crystal stone".split())}


def V(*a):
    return np.array(a, float)


# ---------------------------------------------------------------- spec
def merge(a, b):
    for k, v in b.items():
        if isinstance(a.get(k), dict) and isinstance(v, dict):
            merge(a[k], v)
        elif isinstance(a.get(k), list) and isinstance(v, list) and v and all(isinstance(q, dict) and "name" in q for q in v):
            for q in v:
                at = next((i for i, o in enumerate(a[k]) if isinstance(o, dict) and o.get("name") == q["name"]), -1)
                if q.get("drop"):
                    if at >= 0:
                        a[k].pop(at)
                elif at >= 0:
                    a[k][at] = merge(copy.deepcopy(a[k][at]), q)
                else:
                    a[k].append(q)
        else:
            a[k] = v
    return a


def read(rel):
    with open(os.path.join(DATA, rel), encoding="utf8") as f:
        return json.load(f)


def load(sid, outfits=()):
    d = read(sid + ".json")
    if "extends" in d:
        d = merge(load(d["extends"]), d)
        d.pop("extends")
    for o in outfits:
        od = read("outfits/" + o + ".json")
        paint_ops = d.get("paint", []) + od.pop("paint", [])
        d = merge(d, {k: v for k, v in od.items() if k not in ("id", "doc")})
        d["paint"] = paint_ops
    return d


def other(n):
    if n.endswith("_l"):
        return n[:-2] + "_r"
    i = n.rfind("_l")
    return n[:i] + "_r" + n[i + 2:] if i >= 0 and n[i + 2:].isdigit() else n


def euler(e):
    x, y, z = e
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return V([cy, 0, sy], [0, 1, 0], [-sy, 0, cy]) @ V([1, 0, 0], [0, cx, -sx], [0, sx, cx]) @ V([cz, -sz, 0], [sz, cz, 0], [0, 0, 1])


def tilt(a):
    return V([1, 0, 0], [0, math.cos(a), math.sin(a)], [0, -math.sin(a), math.cos(a)])


def frame(spec, p):
    b = tilt(math.radians(p.get("dir", 0)))
    if "rot" in p:
        b = euler(np.radians(p["rot"])) @ b
    o = np.array(p.get("at", [0, 0, 0])[:3], float)
    if "on" in p:
        fo, fb = frame(spec, next(q for q in spec["parts"] if q["name"] == p["on"]))
        return fo + fb @ o, fb @ b
    return o, b


def bones_of(spec):
    flat = []
    for b in spec.get("bones", []):
        p = frame(spec, b)[0]
        flat.append((b["name"], b.get("parent", ""), p))
        if b.get("mirror"):
            flat.append((other(b["name"]), other(b.get("parent", "")), p * V(-1, 1, 1)))
    for leg in legs_of(spec):
        par = leg["parent"]
        for i in range(len(leg["joints"]) - 1):
            flat.append(("%s%d" % (leg["name"], i), par, leg["joints"][i]))
            par = "%s%d" % (leg["name"], i)
    out, have = [], {""}
    while flat:
        rest = []
        for b in flat:
            if b[1] in have:
                out.append(b)
                have.add(b[0])
            else:
                rest.append(b)
        if len(rest) == len(flat):
            raise ValueError("%s: bone %s has no parent %s" % (spec["id"], flat[0][0], flat[0][1]))
        flat = rest
    return out


def legs_of(spec):
    out = []
    for q in spec.get("legs", []):
        for m in ((1, -1) if q.get("mirror") else (1,)):
            ax = np.array(q.get("axis", [1, 0, 0]), float)
            ax = ax / np.linalg.norm(ax) * V(1, m, m)
            out.append({"name": q["name"] if m > 0 else other(q["name"]), "parent": q.get("parent", "") if m > 0 else other(q.get("parent", "")),
                        "joints": [np.array(j, float) * V(m, 1, 1) for j in q["joints"]], "bend": q.get("bend", []), "glide": q.get("glide", 0), "axis": ax})
    return out


# ---------------------------------------------------------------- mesh
def quad_normal(a0, b0, a1, b1, inner):
    n = np.cross(b1 - a0, a1 - b0)
    if np.linalg.norm(n) < 1e-6:
        n = np.cross(b0 - a0, a1 - a0)
    n = n / max(1e-9, np.linalg.norm(n))
    return n if n @ ((a0 + b0 + a1 + b1) * .25 - inner) >= 0 else -n


class Mesh:
    def __init__(self, spec):
        self.spec, self.texel = spec, spec.get("texel", .5)
        self.bones = bones_of(spec)
        self.bi = {b[0]: i for i, b in enumerate(self.bones)}
        self.strips, self.rings, self.frames = [], {}, {}
        for p in spec["parts"]:
            self.part(p, False)
            if p.get("mirror"):
                self.part(p, True)
        self.pack()

    def bone(self, n, mir):
        n = other(n) if mir else n
        if n not in self.bi:
            raise ValueError("%s: no bone '%s'" % (self.spec["id"], n))
        return self.bi[n]

    def part(self, p, mir):
        name = p["name"]
        if mir:
            name = other(name) if other(name) != name else name + "_r"
        if "wrap" in p:
            return self.wrap(p, name)
        fo, fb = frame(self.spec, p)
        mx = V(-1, 1, 1) if mir else V(1, 1, 1)
        rings, only = [], []
        if "tube" in p:
            pts = p["tube"]
            cs = [fo + fb @ np.array(q[:3], float) for q in pts]
            up = np.array(p.get("up", [0, 1, 0]), float)
            bn = p.get("bones", [])
            for i, c in enumerate(cs):
                d = cs[min(i + 1, len(cs) - 1)] - cs[max(i - 1, 0)]
                d = d / max(1e-9, np.linalg.norm(d))
                if abs(d @ up) > .95:
                    up = V(0, 0, 1) if abs(d[2]) < .9 else V(1, 0, 0)
                u = np.cross(up, d)
                u /= np.linalg.norm(u)
                v = np.cross(d, u)
                up = v / np.linalg.norm(v)
                rw = pts[i][3] if len(pts[i]) > 3 else p.get("r", .3)
                rh = pts[i][4] if len(pts[i]) > 4 else rw
                corners = np.array([(c + u * x + up * y) * mx for x, y in ((-rw, rh), (rw, rh), (rw, -rh), (-rw, -rh))])
                rings.append((corners, self.bone(bn[i] if i < len(bn) else p.get("bone", ""), mir), c * mx, float(i)))
        else:
            c0 = p.get("c", 0.0)
            sides = p.get("sides", 8 if c0 > 0 else 4)
            for q in p["rings"]:
                at = V(q.get("x", 0), q.get("v", 0), q.get("s", 0))
                rb = fb @ tilt(math.radians(q.get("tilt", 0)))
                w, h = q.get("w", 1), q.get("h", 1)
                wt, wb = w * q.get("top", p.get("top", 1)), w * q.get("bot", p.get("bot", 1))
                if sides == 8:
                    c = min(q.get("c", c0), min(wt, wb, h) * .8)
                    pt = [(-wt + c, h), (wt - c, h), (wt, h - c), (wb, -h + c), (wb - c, -h), (-wb + c, -h), (-wb, -h + c), (-wt, h - c)]
                else:
                    pt = [(-wt, h), (wt, h), (wb, -h), (-wb, -h)]
                cen = fo + fb @ at
                rings.append((np.array([(cen + rb @ V(x, y, 0)) * mx for x, y in pt]), self.bone(q.get("bone", p.get("bone", "")), mir), cen * mx, at[2]))
            only = p.get("only", [])
            self.rings[name] = rings
        self.frames[name] = (fo, fb)
        self.strips_of(name, rings, p.get("mat", "coat"), (fo, fb), mir, only, p.get("caps", [True, True]), p.get("two_sided", False))

    def strips_of(self, name, rings, mat, fr, mir, only, caps, two):
        n = len(rings[0][0])
        for k in range(n):
            if only and k not in only:
                continue
            self.add(name, mat, [q[0][k] for q in rings], [q[0][(k + 1) % n] for q in rings], [q[1] for q in rings], [q[2] for q in rings], fr, mir, two)
        for e in (0, 1):
            if not caps[e]:
                continue
            q, nx = (rings[0], rings[1]) if e == 0 else (rings[-1], rings[-2])
            ia, ib = ((0, 7, 6, 5), (1, 2, 3, 4)) if n == 8 else ((0, 3), (1, 2))
            self.add(name, mat, [q[0][i] for i in ia], [q[0][i] for i in ib], [q[1]] * len(ia), [nx[2]] * len(ia), fr, mir, False)

    def add(self, name, mat, a, b, bn, inner, fr, mir, two):
        a, b = np.array(a), np.array(b)
        wmax = np.linalg.norm(a - b, axis=1).max()
        mid = (a + b) * .5
        along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(mid, axis=0), axis=1))])
        if along[-1] < .02 or wmax < .02:
            return
        self.strips.append(dict(part=name, mat=mat, a=a, b=b, bone=bn, inner=np.array(inner), fr=fr, mir=mir, along=along, two=two,
                                w=max(1, int(math.floor(wmax / self.texel + .5))), h=max(1, int(math.floor(along[-1] / self.texel + .5)))))

    def wrap(self, p, name):
        rings = self.rings[p["wrap"]]
        fo, fb = self.frames[p["wrap"]]
        s0, s1 = p["s"]
        ss = [s0] + [q[3] for q in rings if s0 + .05 < q[3] < s1 - .05] + [s1]
        ax, grow = fb[:, 2], p.get("grow", .25)
        out = []
        for s in ss:
            for i in range(1, len(rings)):
                r0, r1 = rings[i - 1], rings[i]
                if s <= r1[3] or i == len(rings) - 1:
                    t = min(1, max(0, (s - r0[3]) / max(.001, r1[3] - r0[3])))
                    pts, bn, c = r0[0] * (1 - t) + r1[0] * t, r0[1] if t < .5 else r1[1], r0[2] * (1 - t) + r1[2] * t
                    break
            n = len(pts)
            grown = []
            for i in range(n):
                to, ns = pts[i] - c, []
                for e in (pts[i] - pts[i - 1], pts[(i + 1) % n] - pts[i]):
                    v = np.cross(e, ax)
                    v /= max(1e-9, np.linalg.norm(v))
                    ns.append(v if v @ to >= 0 else -v)
                m = ns[0] + ns[1]
                m /= max(1e-9, np.linalg.norm(m))
                grown.append(pts[i] + m * grow / max(.4, m @ ns[0]))
            out.append((np.array(grown), bn, c, s))
        n = len(out[0][0])
        for k in range(n):
            if p.get("sides") and k not in p["sides"]:
                continue
            c = p.get("cut", {}).get(str(k), [0, 1])
            a = [q[0][k] * (1 - c[0]) + q[0][(k + 1) % n] * c[0] for q in out]
            b = [q[0][k] * (1 - c[1]) + q[0][(k + 1) % n] * c[1] for q in out]
            self.add(name, p.get("mat", "cloth"), a, b, [q[1] for q in out], [q[2] for q in out], (fo, fb), False, True)
        self.frames[name] = (fo, fb)

    def pack(self):
        order = sorted(range(len(self.strips)), key=lambda i: (-self.strips[i]["h"], i))
        self.size = 32
        while not self.try_pack(order, self.size):
            self.size += 32

    def try_pack(self, order, w):
        x = y = row = 0
        for i in order:
            st = self.strips[i]
            sw, sh = st["w"] + 2, st["h"] + 2
            if sw > w:
                return False
            if x + sw > w:
                x, y, row = 0, y + row, 0
            if y + sh > w:
                return False
            st["x"], st["y"] = x + 1, y + 1
            x += sw
            row = max(row, sh)
        return True

    def arrays(self):
        vs, ns, uv, bk, ix = [], [], [], [], []
        mats = self.spec.get("mats", {})
        for st in self.strips:
            kind = KINDS.get(mats.get(st["mat"], {}).get("kind", "matte"), 0)
            a, b, al, bn, inr = st["a"], st["b"], st["along"], st["bone"], st["inner"]
            x0, x1 = st["x"] / self.size, (st["x"] + st["w"]) / self.size
            for i in range(len(a) - 1):
                n = quad_normal(a[i], b[i], a[i + 1], b[i + 1], (inr[i] + inr[i + 1]) * .5)
                y0, y1 = [(st["y"] + al[j] / al[-1] * st["h"]) / self.size for j in (i, i + 1)]
                q = [a[i], b[i], b[i + 1], a[i + 1]]
                qb = [bn[i], bn[i], bn[i + 1], bn[i + 1]]
                quv = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
                for back in range(2 if st["two"] else 1):
                    base = len(vs)
                    for j in range(4):
                        vs.append((q[j] - self.bones[qb[j]][2]) * S)
                        ns.append(-n if back else n)
                        uv.append(quv[j])
                        bk.append((qb[j], kind))
                    ix += [(base, base + 1, base + 2), (base, base + 2, base + 3)]
        # each face wound to its rest normal, as creature_mesh.gd does it: preview.py takes its front from its corners then
        ix = np.array(ix, int).reshape(-1, 3)
        rest = np.array(vs, float) + np.array([self.bones[b][2] for b, _ in bk], float) * S
        turn = np.einsum("ij,ij->i", np.cross(rest[ix[:, 1]] - rest[ix[:, 0]], rest[ix[:, 2]] - rest[ix[:, 0]]), np.array(ns, float)[ix[:, 0]]) < 0
        ix[turn] = ix[turn][:, ::-1]
        return {"wound": True, "v": np.array(vs, np.float32), "n": np.array(ns, np.float32), "uv": np.array(uv, np.float32), "bk": np.array(bk, np.float32), "i": ix}


def rounded(m):
    """The mesh with its `smooth` parts rounded as creature_mesh.gd arrays() draws them; `b2` is [second bone, share] of each point.
    For looking only (lineup.py): what holds a body to the floor is worked out on the corners."""
    parts = {}
    for p in m.spec["parts"]:
        parts[p["name"]] = parts[other(p["name"]) if other(p["name"]) != p["name"] else p["name"] + "_r"] = (int(p.get("smooth", 1)), p.get("bulge", .7))
    key = lambda q: tuple(np.round(q * 50).astype(int))
    at = {}
    for st in m.strips:
        a, b, inr = st["a"], st["b"], st["inner"]
        for i in range(len(a) - 1):
            n = quad_normal(a[i], b[i], a[i + 1], b[i + 1], (inr[i] + inr[i + 1]) * .5) * max(.01, np.linalg.norm(np.cross(b[i + 1] - a[i], a[i + 1] - b[i])))
            for q in (a[i], b[i], a[i + 1], b[i + 1]):
                k = (st["part"], key(q))
                at[k] = at.get(k, 0) + n
    vs, ns, uv, bk, b2, ix = [], [], [], [], [], []
    for st in m.strips:
        sub, bulge = parts[st["part"]]
        kind = KINDS.get(m.spec["mats"].get(st["mat"], {}).get("kind", "matte"), 0)
        a, b, al, bn, inr = st["a"], st["b"], st["along"], st["bone"], st["inner"]
        x0, x1 = st["x"] / m.size, (st["x"] + st["w"]) / m.size
        for i in range(len(a) - 1):
            n = quad_normal(a[i], b[i], a[i + 1], b[i + 1], (inr[i] + inr[i + 1]) * .5)
            y0, y1 = [(st["y"] + al[j] / al[-1] * st["h"]) / m.size for j in (i, i + 1)]
            q = [a[i], b[i], b[i + 1], a[i + 1]]
            cn = [(lambda x: x / max(1e-9, np.linalg.norm(x)))(at[st["part"], key(p)]) for p in q] if sub > 1 else [n] * 4
            low = min(p[1] for p in q)
            for back in range(2 if st["two"] else 1):
                for gv in range(sub):
                    for gu in range(sub):
                        base = len(vs)
                        for cx, cy in ((0, 0), (1, 0), (1, 1), (0, 1)):
                            u, v = (gu + cx) / sub, (gv + cy) / sub
                            w = ((1 - u) * (1 - v), u * (1 - v), u * v, (1 - u) * v)
                            p = sum(q[j] * w[j] for j in range(4))
                            if sub > 1:
                                p = p + (sum((p - cn[j] * np.dot(p - q[j], cn[j])) * w[j] for j in range(4)) - p) * bulge
                                if low < .8:
                                    p[1] = max(p[1], low)
                            vs.append(p * S)
                            ns.append(-n if back else n)
                            uv.append((x0 + (x1 - x0) * u, y0 + (y1 - y0) * v))
                            bk.append((bn[i], kind))
                            b2.append((bn[i + 1], v * v * (3 - 2 * v)))
                        ix += [(base, base + 1, base + 2), (base, base + 2, base + 3)]
    vs, ix = np.array(vs, float), np.array(ix, int)
    turn = np.einsum("ij,ij->i", np.cross(vs[ix[:, 1]] - vs[ix[:, 0]], vs[ix[:, 2]] - vs[ix[:, 0]]), np.array(ns, float)[ix[:, 0]]) < 0
    ix[turn] = ix[turn][:, ::-1]
    return {"wound": True, "rest": vs, "n": np.array(ns, np.float32), "uv": np.array(uv, np.float32), "bk": np.array(bk, np.float32), "b2": np.array(b2, float), "i": ix}


def posed(m, d, M):
    """The points of `rounded` as they stand under the bones M."""
    out = 0
    for b, w in ((d["bk"][:, 0].astype(int), 1 - d["b2"][:, 1]), (d["b2"][:, 0].astype(int), d["b2"][:, 1])):
        o = np.array([m.bones[i][2] for i in b], float) * S
        out = out + (np.einsum("nij,nj->ni", M[b][:, :, :3], d["rest"] - o) + M[b][:, :, 3]) * w[:, None]
    return out


# ---------------------------------------------------------------- paint
def hash01(x, y, z):
    M = 0x7FFFFFFF
    with np.errstate(over="ignore"):
        h = (np.asarray(x, np.int64) * 374761393 + np.asarray(y, np.int64) * 668265263 + np.asarray(z, np.int64) * 2147483647) & M
        h = ((h ^ (h >> 13)) * 1274126177) & M
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def noise(p, s):
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dz in (0, 1):
        for dy in (0, 1):
            for dx in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * hash01((i[..., 0] + dx) * 73 + s, (i[..., 1] + dy) * 179 + s, (i[..., 2] + dz) * 283 + s)
    return out


def cells(p, s):
    i = np.floor(p).astype(np.int64)
    d = np.full(p.shape[:-1], 9.0)
    for dz in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                c = i + np.array([dx, dy, dz])
                x, y, z = c[..., 0], c[..., 1], c[..., 2]
                j = np.stack([hash01(x * 73 + s, y * 179, z * 283), hash01(x * 31 + s, y * 57, z * 91), hash01(x * 17 + s, y * 23, z * 41)], -1)
                d = np.minimum(d, np.linalg.norm(c + j - p, axis=-1))
    return np.clip(1 - d, 0, 1)


def col(n, colors):
    for _ in range(4):
        n = colors.get(n, n)
    n = n.lstrip("#")
    try:
        return np.array([int(n[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    except ValueError:
        return V(1, 0, 1)


def named(part, globs):
    return any(part == q or (q.endswith("*") and part.startswith(q[:-1])) for q in globs)


def cover(o, q, qn, dith, X, Y, h, w):
    """How much of operation `o` each texel takes (creature_painter.gd _cover)."""
    k = np.ones((h, w))
    if "n" in o:
        on = np.array(o["n"], float)
        k[(qn @ (on / np.linalg.norm(on))) < o.get("nmin", .5)] = 0
    soft = o.get("soft", 0)

    def edge(k, e):
        return np.where(e < 0, 0, k) if soft <= 0 else np.minimum(k, np.clip(.5 + e / soft, 0, 1))
    for i, ch in enumerate("xyz"):
        rg = o["ax"] if i == 0 and "ax" in o else o.get(ch)
        if rg is not None:
            v = np.abs(q[..., 0]) if i == 0 and "ax" in o else q[..., i]
            k = edge(k, np.minimum(v - rg[0], rg[1] - v))
    if "ball" in o:
        br = np.array(o["ball"].get("r", [1, 1, 1]), float)
        k = edge(k, (1 - np.linalg.norm((q - np.array(o["ball"]["at"], float)) / br, axis=-1)) * br.min())
    if o.get("chance", 1) < 1:
        k[dith > o["chance"]] = 0
    if "spots" in o:
        s = o["spots"]
        kd = s.get("kind", "noise")
        if kd == "weave":
            ss = max(2, int(s.get("scale", 3)))
            row = Y // ss
            uu, ww = (X + (row % 2) * (ss >> 1)) % ss, Y % ss
            v = np.where((uu == 0) & (ww == 0), 1, np.where((uu == ss - 1) & (ww == ss - 1), 0, .5))
        else:
            v = (cells if kd == "cells" else noise)(q * np.array(s.get("stretch", [1, 1, 1]), float) / s.get("scale", 3), int(s.get("seed", 1)))
        k[(v < s.get("min", .5)) | (v > s.get("max", 9))] = 0
    q3 = k * 3
    return np.where(k >= 1, 1, (np.floor(q3) + ((dith * 7.13) % 1 < q3 % 1)) / 3) * (k > 0)


def paint(m, coat):
    sp = m.spec
    cd = sp.get("coats", {}).get(coat, {})
    colors = dict(sp.get("colors", {}), **cd.get("colors", {}))
    ops = sp.get("paint", []) + cd.get("paint", [])
    img = np.zeros((m.size, m.size, 4), np.float32)
    h32 = 5381
    for ch in sp["id"]:
        h32 = (h32 * 33 + ord(ch)) & 0xFFFFFFFF
    seed0 = h32 % 9973
    for si, st in enumerate(m.strips):
        w, h, mat, al = st["w"], st["h"], st["mat"], st["along"]
        base = col(sp.get("mats", {}).get(mat, {}).get("color", mat), colors)
        mf = sp.get("finish", {}).get(mat, sp.get("finish", {}).get("all", {}))
        d = (np.arange(h) + .5) / h * al[-1]
        seg = np.clip(np.searchsorted(al, d, side="left") - 1, 0, len(al) - 2)
        t = np.clip((d - al[seg]) / np.maximum(1e-4, al[seg + 1] - al[seg]), 0, 1)[:, None]
        pa, pb = [q[seg] * (1 - t) + q[seg + 1] * t for q in (st["a"], st["b"])]
        nn = np.array([quad_normal(st["a"][i], st["b"][i], st["a"][i + 1], st["b"][i + 1], (st["inner"][i] + st["inner"][i + 1]) * .5) for i in range(len(al) - 1)])[seg]
        X, Y = np.meshgrid(np.arange(w), np.arange(h))
        u = ((X + .5) / w)[..., None]
        P = pa[:, None] * (1 - u) + pb[:, None] * u
        fo, fb = st["fr"]
        mx = V(-1, 1, 1) if st["mir"] else V(1, 1, 1)
        LP = (P * mx - fo) @ fb
        LN = np.repeat(((nn * mx) @ fb)[:, None], w, 1)
        N = np.repeat(nn[:, None], w, 1)
        c = np.tile(base, (h, w, 1))
        alpha = np.ones((h, w))
        dith = hash01(X + si * 131, Y + 977, seed0)
        for o in ops:
            if o.get("parts") and not named(st["part"], o["parts"]) or o.get("mats") and mat not in o["mats"]:
                continue
            mode = o.get("mode", "mix")
            if mode == "fringe":
                a, b = o["z"]
                alpha[LP[..., 2] > a + (b - a) * hash01(X * 7 + si * 131, 4409, seed0)] = 0
                continue
            k = cover(o, *((LP, LN) if o.get("space") == "part" else (P, N)), dith, X, Y, h, w)
            oc = col(o.get("color", "#000000"), colors)
            ka = (k * o.get("a", 1))[..., None]
            if mode == "mix":
                c = c * (1 - ka) + oc * ka
            elif mode == "mul":
                c = c * (1 - ka) + c * oc * ka
            else:
                alpha[k > 0] = 0
        grain, streak = mf.get("grain", .05), mf.get("streak", 3) or 1e-9
        g = 1 + (hash01(si * 7919 + X, Y, seed0) - .5) * grain + (hash01(si * 7919 + X, np.minimum(Y / streak, 1e6).astype(int) + 31, seed0) - .5) * grain * 1.6
        g = g + np.where(N[..., 1] > 0, N[..., 1] * mf.get("top", .06), N[..., 1] * mf.get("under", .16))
        if w > 3:
            g[:, [0, -1]] -= mf.get("edge", .05)
        x0, y0 = st["x"], st["y"]
        img[y0:y0 + h, x0:x0 + w, :3] = np.clip(c * g[..., None], 0, 1)
        img[y0:y0 + h, x0:x0 + w, 3] = alpha
    return img


# ---------------------------------------------------------------- motion
def smooth(u):
    u = min(1, max(0, u))
    return u * u * (3 - 2 * u)


def rot_axis(ax, a):
    x, y, z = ax
    c, s = math.cos(a), math.sin(a)
    C = 1 - c
    return V([c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C])


def between(a, b):
    v = np.cross(a, b)
    s, c = np.linalg.norm(v), a @ b
    return np.eye(3) if s < 1e-6 else rot_axis(v / s, math.atan2(s, c))


def rot_part(R, t):
    a = math.acos(min(1, max(-1, (np.trace(R) - 1) / 2)))
    if a < 1e-6 or abs(math.sin(a)) < 1e-6:
        return np.eye(3) if a < 1e-6 else R
    return rot_axis(V(R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]) / (2 * math.sin(a)), a * t)


class Motion:
    N, LO, HI = 56, -.35, 1.85

    def __init__(self, spec):
        self.spec, self.size = spec, spec.get("size", 1.0)
        self.bones = bones_of(spec)
        self.ix = {b[0]: i for i, b in enumerate(self.bones)}
        self.par = [self.ix[b[1]] if b[1] else -1 for b in self.bones]
        self.loc = [b[2] - (self.bones[p][2] if p >= 0 else 0) for b, p in zip(self.bones, self.par)]
        self.legs, self.legb = [], set()
        for q in legs_of(spec):
            js = q["joints"]
            ids = [self.ix["%s%d" % (q["name"], i)] for i in range(len(js) - 1)]
            self.legb.update(ids)
            segs = [js[i + 1] - js[i] for i in range(len(js) - 2)]
            bd = [math.radians(q["bend"][i]) if i < len(q["bend"]) else 0 for i in range(len(segs))]
            ends = []
            for k in range(self.N):
                phi, a, e = self.LO + (self.HI - self.LO) * k / (self.N - 1), 0, V(0, 0, 0)
                for s, b in zip(segs, bd):
                    a += b * phi
                    e = e + rot_axis(q["axis"], a) @ s
                ends.append(e)
            dist = [np.linalg.norm(e) for e in ends]
            f = 0
            for k in range(1, self.N):
                if dist[k] <= dist[f]:
                    break
                f = k
            for k in range(f):
                dist[k], ends[k] = dist[f], ends[f]
            for k in range(f + 1, self.N):
                dist[k] = min(dist[k], dist[k - 1])
            self.legs.append(dict(q, ids=ids, p=self.ix[q["parent"]] if q["parent"] else -1, hip=self.loc[ids[0]], segs=segs, bd=bd, ends=ends, dist=dist, sole=js[-1] - js[-2], rest=js[-1]))

    def _gather(self, clip, ph):
        n = len(self.bones)
        rot, off = np.zeros((n, 3)), np.zeros((n, 3))
        foot, pit, att = np.zeros((len(self.legs), 3)), np.zeros(len(self.legs)), 0.0
        c = self.spec["clips"].get(clip)
        if c is None:
            return rot, off, foot, pit, att

        def addp(p, w):
            for b, v in p.items():
                if b not in self.ix:
                    raise ValueError("%s %s: no bone %s" % (self.spec["id"], clip, b))
                rot[self.ix[b]] += np.radians(v[:3]) * w
                if len(v) >= 6:
                    off[self.ix[b]] += np.array(v[3:6]) * w
        addp(c.get("pose", {}), 1)
        for o in c.get("osc", []):
            for b in o.get("bones", [o.get("bone")]):
                v = o["amp"] * math.cos(math.tau * (o.get("k", 1) * ph - o.get("at", 0)))
                ch = ["rx", "ry", "rz", "x", "y", "z"].index(o["ch"])
                if ch < 3:
                    rot[self.ix[b]][ch] += math.radians(v)
                else:
                    off[self.ix[b]][ch - 3] += v
        att = c.get("attach", 0)
        ks = c.get("keys", [])
        if ks:
            i = 0
            while i < len(ks) - 2 and ph > ks[i + 1]["t"]:
                i += 1
            a, b = ks[i], ks[min(i + 1, len(ks) - 1)]
            u = (ph - a["t"]) / max(1e-4, b["t"] - a["t"])
            u = min(1, max(0, u)) if c.get("even") else smooth(u)
            for k, w in ((a, 1 - u), (b, u)):
                addp(k.get("pose", {}), w)
                for j, q in enumerate(self.legs):
                    f = k.get("feet", {}).get(q["name"])
                    if f:
                        foot[j] += np.array(f[:3], float) * w
                        pit[j] += math.radians(f[3] if len(f) > 3 else 0) * w
            att = a.get("attach", c.get("attach", 0)) * (1 - u) + b.get("attach", c.get("attach", 0)) * u
        lg = c.get("legs", {})
        duty = lg.get("duty", 0)
        for j, q in enumerate(self.legs):
            foot[j] += np.array(c.get("feet", {}).get(q["name"], [0, 0, 0])[:3], float)
            if duty <= 0:
                continue
            ln = c.get("stride", 0) / S * duty
            s = (ph - lg.get("contact", {}).get(q["name"], 0)) % 1
            tuck, up = math.radians(lg.get("tuck", 0)), 0
            if s < duty:
                u = s / duty
                at = .5 - u
                pt = tuck * .35 * max(0, (u - .72) / .28) ** 2
            else:
                u = (s - duty) / (1 - duty)
                m = -.55 * (1 - duty) / duty
                at = (2 * u ** 3 - 3 * u * u + 1) * -.5 + (u ** 3 - 2 * u * u + u) * m + (-2 * u ** 3 + 3 * u * u) * .5 + (u ** 3 - u * u) * m
                up = max(0, math.sin(math.pi * u ** .85)) ** 1.2 * lg.get("lift", 0) * lg.get("lift_of", {}).get(q["name"], 1)
                pt = tuck * (.35 * (1 - smooth(u / .3)) + math.sin(math.pi * min(1, u * 1.1 + .04)) * (1 - .45 * u))
            foot[j] += V(0, up, at * ln)
            pit[j] += pt
        return rot, off, foot, pit, att

    def pose(self, clip, ph):
        """One 3x4 matrix a bone, metres, as the game's `xf`."""
        rot, off, foot, pit, att = self._gather(clip, ph)
        X = [None] * len(self.bones)
        for i in range(len(self.bones)):
            if i in self.legb:
                continue
            b, o = euler(rot[i]), self.loc[i] + off[i]
            p = self.par[i]
            X[i] = (X[p][0] @ b, X[p][1] + X[p][0] @ o) if p >= 0 else (b, o)

        def base(q):
            return X[q["p"]] if q["p"] >= 0 else (np.eye(3), V(0, 0, 0))

        def hip(q, f):
            R, o = base(q)
            return o + R @ (q["hip"] + off[q["ids"][0]] + V(0, 0, f[2] * q["glide"]))
        if att < .5 and self.legs:
            low = 0
            for j, q in enumerate(self.legs):
                to = q["rest"] + foot[j] - rot_axis(q["axis"], pit[j]) @ q["sole"] - hip(q, foot[j])
                rr = q["dist"][0] * .998
                fl = to[0] ** 2 + to[2] ** 2
                if not (to @ to <= rr * rr or fl >= rr * rr):
                    low = max(low, -to[1] - math.sqrt(rr * rr - fl))
            low = min(low, 2.0) * (1 - att * 2)
            if low > 0:
                X = [None if x is None else (x[0], x[1] - V(0, low, 0)) for x in X]
        for j, q in enumerate(self.legs):
            h = hip(q, foot[j])
            want, fb = q["rest"] + foot[j], rot_axis(q["axis"], pit[j])
            if att > .001:
                R, o = base(q)
                rh = q["rest"] - q["sole"] - sum(q["segs"])
                want = want * (1 - att) + (o + R @ (q["hip"] + q["rest"] - rh + foot[j])) * att
                fb = rot_part(R, min(1, max(0, att))) @ fb
            to = want - fb @ q["sole"] - h
            d = np.linalg.norm(to)
            D = q["dist"]
            if d >= D[0]:
                lo, hi = 0, 1
            elif d <= D[-1]:
                lo, hi = self.N - 2, self.N - 1
            else:
                lo, hi = 0, self.N - 1
                while hi - lo > 1:
                    mid = (lo + hi) >> 1
                    lo, hi = (mid, hi) if D[mid] >= d else (lo, mid)
            sp = D[lo] - D[hi]
            u = min(1, max(0, (D[lo] - d) / sp)) if sp > 1e-5 else 0
            phi = self.LO + (self.HI - self.LO) * (lo + u) / (self.N - 1)
            e = q["ends"][lo] * (1 - u) + q["ends"][hi] * u
            aim = between(e / np.linalg.norm(e), to / d) if d > 1e-3 and np.linalg.norm(e) > 1e-3 else np.eye(3)
            p, a = h, 0
            for i, s in enumerate(q["segs"]):
                a += q["bd"][i] * phi
                b = aim @ rot_axis(q["axis"], a)
                X[q["ids"][i]] = (b, p)
                p = p + b @ s
            X[q["ids"][-1]] = (fb, p)
        k = self.size
        return np.array([np.concatenate([x[0] * k, (x[1] * S * k)[:, None]], 1) for x in X], np.float32)

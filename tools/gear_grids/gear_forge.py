"""Gear forge: turns parametric forms (centimetres) into voxels on any grid, and voxels into merged quads.

A form is a list of parts; each part is one op below with its sizes in centimetres, so the same sword can be
cut at 1/32, 1/64 or 1/96 m and keep its proportions. Later parts overwrite earlier ones (`"air": true` only
fills empty cells). Data: data/combat/voxel_gear_forms.json; command line: gear_grids.py.

Item frame, weapons: z along the item from the butt (z 0), y the edge axis (-y the striking edge), x the
thickness; x = y = 0 is the axis. Shields: x across the face, y up, z out of the face (z 0 = the arm).
"""
from __future__ import annotations

import base64
import math
import sys
import re

import numpy as np

# ---------------------------------------------------------------------------
# small maths
# ---------------------------------------------------------------------------


def _ease(t):
    return t * t * (3.0 - 2.0 * t)


def profile(keys, z, col=1, smooth=False):
    """Value of column `col` of [[z, a, b..], ..] at z (array)."""
    zs = np.array([k[0] for k in keys], float)
    vs = np.array([k[min(col, len(k) - 1)] for k in keys], float)
    if not smooth or len(keys) < 2:
        return np.interp(z, zs, vs)
    i = np.clip(np.searchsorted(zs, z, "right") - 1, 0, len(zs) - 2)
    t = np.clip((z - zs[i]) / np.maximum(zs[i + 1] - zs[i], 1e-9), 0.0, 1.0)
    return vs[i] + (vs[i + 1] - vs[i]) * _ease(t)


def svg_path(d, n=14):
    """Points of an absolute M/L/Q/C/Z path."""
    tok = re.findall(r"[MLQCZ]|-?\d+(?:\.\d+)?", d)
    pts, i, cmd = [], 0, "M"

    def num():
        nonlocal i
        i += 1
        return float(tok[i - 1])
    while i < len(tok):
        if tok[i] in "MLQCZ":
            cmd = tok[i]
            i += 1
            if cmd == "Z":
                continue
        if cmd in "ML":
            pts.append((num(), num()))
            if cmd == "M":
                cmd = "L"
            continue
        p0 = pts[-1]
        ctl = [(num(), num()) for _ in range(2 if cmd == "Q" else 3)]
        for k in range(1, n + 1):
            t = k / n
            u = 1 - t
            if cmd == "Q":
                w = (u * u, 2 * u * t, t * t)
                c = [p0] + ctl
            else:
                w = (u ** 3, 3 * u * u * t, 3 * u * t * t, t ** 3)
                c = [p0] + ctl
            pts.append((sum(a * q[0] for a, q in zip(w, c)), sum(a * q[1] for a, q in zip(w, c))))
    return np.array(pts, float)


def inside(poly, a, b):
    """Even-odd point in polygon for arrays a, b."""
    out = np.zeros(a.shape, bool)
    n = len(poly)
    for i in range(n):
        x0, y0 = poly[i]
        x1, y1 = poly[(i + 1) % n]
        if y0 == y1:
            continue
        hit = ((y0 > b) != (y1 > b)) & (a < (x1 - x0) * (b - y0) / (y1 - y0) + x0)
        out ^= hit
    return out


def dist_to(poly, a, b, closed=False):
    best = np.full(a.shape, 1e9)
    n = len(poly)
    for i in range(n if closed else n - 1):
        p, q = poly[i], poly[(i + 1) % n]
        dx, dy = q[0] - p[0], q[1] - p[1]
        ll = dx * dx + dy * dy
        t = np.clip(((a - p[0]) * dx + (b - p[1]) * dy) / ll, 0, 1) if ll > 0 else 0.0
        best = np.minimum(best, np.hypot(a - p[0] - t * dx, b - p[1] - t * dy))
    return best


def spline(pts, n=10):
    """Catmull-Rom through 3D points."""
    p = np.array(pts, float)
    if len(p) < 3:
        return p
    ext = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = [p[0]]
    for i in range(1, len(ext) - 2):
        a, b, c, d = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(1, n + 1):
            t = k / n
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def hash01(*k):
    """Stable 0..1 hash of integer arrays (no RNG)."""
    h = np.zeros(np.broadcast(*k).shape, np.uint32) + np.uint32(2166136261)
    with np.errstate(over="ignore"):
        for v in k:
            h = (h ^ (np.asarray(v).astype(np.int64) & 0xFFFFFFFF).astype(np.uint32)) * np.uint32(16777619)
            h ^= h >> np.uint32(13)
            h = h * np.uint32(0x5BD1E995)
        h ^= h >> np.uint32(15)
    return (h & np.uint32(0xFFFFFF)).astype(float) / float(0x1000000)


# ---------------------------------------------------------------------------
# the voxel canvas
# ---------------------------------------------------------------------------

class Canvas:
    """Voxels on a grid of `g` cm. Cells are centred on the axis in x and y (an odd width is symmetric); z
    cells start at the butt: cell k spans [k g, (k + 1) g)."""

    def __init__(self, g, lo, hi):
        self.g = g
        self.i0 = [int(math.floor(lo[0] / g)) - 1, int(math.floor(lo[1] / g)) - 1, int(math.floor(lo[2] / g)) - 1]
        n = [int(math.ceil(hi[a] / g)) + 2 - self.i0[a] for a in range(3)]
        self.v = np.zeros(n, np.int16)
        self.X = (np.arange(n[0]) + self.i0[0]) * g
        self.Y = (np.arange(n[1]) + self.i0[1]) * g
        self.Z = (np.arange(n[2]) + self.i0[2] + 0.5) * g
        self.mats = []          # (role, shade, glow)
        self.facets = []        # (four points in cm, material): gear_facets.py
        self.index = {}

    def mat(self, role, shade):
        key = (role, round(float(shade), 2))
        if key not in self.index:
            self.mats.append(key)
            self.index[key] = len(self.mats)
        return self.index[key]

    def put(self, mask, role, shade, part):
        """shade: a number or an array of the canvas' shape."""
        if part.get("air"):
            mask = mask & (self.v == 0)
        if part.get("over"):
            mask = mask & (self.v != 0)
        if np.isscalar(shade):
            self.v[mask] = self.mat(role, shade)
            return
        sh = np.round(np.broadcast_to(shade, self.v.shape), 2)
        for s in np.unique(sh[mask]):
            self.v[mask & (sh == s)] = self.mat(role, float(s))


def _grid(c):
    return np.meshgrid(c.X, c.Y, c.Z, indexing="ij", sparse=True)


def shade_of(c, spec, x, y, z, cx=0.0, cy=0.0):
    """A part's shade: a number, or a dict {k: wrap | grain | rings | facet, s: [..]}."""
    if not isinstance(spec, dict):
        return float(spec)
    s = spec["s"]
    k = spec["k"]
    ang = np.arctan2(y - cy, x - cx) / (2 * math.pi)
    if k == "wrap":          # a strap wound round a grip: bands that climb, the groove between them darker
        ph = np.mod((z + spec.get("turns", 1) * spec["pitch"] * ang) / spec["pitch"], 1.0)
        return np.where(ph < spec.get("gap", 0.34), float(s[1]), float(s[0]))
    if k == "grain":         # long streaks that run with the wood
        col = np.round(np.mod(ang, 1.0) * spec.get("cols", 9)).astype(int)
        row = np.floor((z + hash01(col, col * 7 + 3) * 40.0) / spec.get("len", 16.0)).astype(int)
        h = hash01(col, row)
        out = np.full(np.broadcast(x, y, z).shape, float(s[0]))
        step = spec.get("rate", 0.45) / max(len(s) - 1, 1)
        for i in range(1, len(s)):
            out = np.where(h < step * (len(s) - i), float(s[i]), out)
        return out
    if k == "rings":
        ph = np.mod(z / spec["pitch"], 1.0)
        return np.broadcast_to(np.where(ph < spec.get("gap", 0.5), float(s[1]), float(s[0])), np.broadcast(x, y, z).shape)
    if k == "facet":         # lit on the edge side, shaded on the back
        return np.where(y - cy < -1e-6, float(s[0]), np.where(y - cy > 1e-6, float(s[2]), float(s[1])))
    if k == "cells":         # the maker's hand: broad soft patches (forge scale, hammered metal)
        q = spec.get("cell", 3.0)
        h = hash01(np.floor(x / q + 0.5).astype(int), np.floor(y / q + 0.5).astype(int), np.floor(z / q).astype(int))
        return np.where(h < spec.get("rate", 0.3), float(s[1]), float(s[0]))
    raise ValueError("unknown shade rule %r" % k)


# ---------------------------------------------------------------------------
# ops
# ---------------------------------------------------------------------------

def op_loft(c, p):
    """A solid along z: round, oct or rect section, radius keys [[z, rx, ry]], optional centre path [[z, x, y]]."""
    x, y, z = _grid(c)
    r = p["r"]
    z0, z1 = p.get("z", [r[0][0], r[-1][0]])
    sm = p.get("smooth", False)
    rx, ry = profile(r, z, 1, sm), profile(r, z, 2, sm)
    path = p.get("path", [[0, 0, 0]])
    cx, cy = profile(path, z, 1, True), profile(path, z, 2, True)
    cx = np.round(cx / c.g) * c.g
    cy = np.round(cy / c.g) * c.g
    u, v = np.abs(x - cx), np.abs(y - cy)
    h = 0.5 * c.g * 0.98
    rx, ry = np.maximum(rx, h), np.maximum(ry, h)
    shape = p.get("shape", "round")
    if shape == "round":
        m = (u / rx) ** 2 + (v / ry) ** 2 <= 1.0 + 1e-9
    elif shape == "oct":
        m = (u <= rx) & (v <= ry) & (u / rx + v / ry <= 1.5)
    elif shape == "star":                  # mace flanges: `n` of 4 or 8, `t` thick, round a core of `core`
        ux, uy = x - cx, y - cy
        rr = np.hypot(ux, uy)
        m = rr <= p.get("core", 1.5)
        for q in range(p.get("n", 8) // 2):
            th = math.pi * q / (p.get("n", 8) // 2)
            wide = 1.42 if q % 2 and p.get("n", 8) == 8 else 1.0     # a diagonal needs the width to hold together
            m = m | ((np.abs(ux * math.sin(th) - uy * math.cos(th)) <= p.get("t", 1.0) * 0.5 * wide + 1e-6) & (rr <= rx) & (rr >= p.get("inner", 0.0)))
    elif shape == "diamond":
        m = (u / rx + v / ry) <= 1.0 + 1e-9
    else:
        m = (u <= rx) & (v <= ry)
    m = m | ((u < h) & (v < h))
    m = m & (z >= z0) & (z < z1)
    c.put(m, p["role"], shade_of(c, p.get("s", 1), x, y, z, cx, cy), p)


def op_blade(c, p):
    """A blade in the y-z plane from its two outlines [[z, y]]: lit edges, a lit and a shaded facet, a fuller."""
    x, y, z = _grid(c)
    z0, z1 = p["z"]
    sm = p.get("smooth", False)
    if "w" in p:
        hw = profile(p["w"], z, 1, sm) * 0.5
        mid = profile(p.get("mid", [[0, 0]]), z, 1, True)
        lo, hi = mid - hw, mid + hw
    else:
        lo, hi = profile(p["front"], z, 1, sm), profile(p["back"], z, 1, sm)
        mid = (lo + hi) * 0.5
    h = 0.5 * c.g * 0.98
    lo, hi = np.minimum(lo, np.round(mid / c.g) * c.g - h), np.maximum(hi, np.round(mid / c.g) * c.g + h)
    # the back outline steps half a cell before the front one, so a taper loses one cell at a time, not two
    sk = p.get("skew", 0.5 if p.get("edges", 2) == 2 else 0.0) * c.g
    within = (y >= lo) & (y <= np.maximum(hi - sk, np.round(mid / c.g) * c.g)) & (z >= z0) & (z < z1)
    hi = hi - sk
    de_lo, de_hi = y - lo, hi - y
    t = p.get("thick", 1.0)
    half = np.full(np.broadcast(y, z).shape, t * 0.5) if not isinstance(t, list) else profile(t, z) * 0.5
    bev = p.get("bevel", 1.5)
    d = np.minimum(de_lo, de_hi) if p.get("edges", 2) == 2 else de_lo
    half = half * np.clip((d + 0.5 * c.g) / bev, 0.0, 1.0)
    m = within & (np.abs(x) <= np.maximum(half, h))
    s = p.get("s", [0, 1, 2])              # edge, front facet, back facet
    cell = c.g * p.get("edge_cells", 1)
    sh = np.where(y <= mid + 1e-6, float(s[1]), float(s[2]))
    sh = np.where(de_lo < cell, float(s[0]), sh)
    if p.get("edges", 2) == 2:
        sh = np.where(de_hi < cell, float(p.get("back_edge", s[0])), sh)
    f = p.get("fuller")
    if f:
        fw = profile(f["w"], z) * 0.5 if isinstance(f["w"], list) else f["w"] * 0.5
        fy = f.get("y", 0.0) + mid
        fm = (np.abs(y - fy) <= np.maximum(fw, h)) & (z >= f["z"][0]) & (z < f["z"][1])
        sh = np.where(fm, float(f.get("s", 3)), sh)
        if f.get("cut", 0) > 0:
            m = m & ~(fm & (np.abs(x) > np.maximum(half - f["cut"], h)))
    c.put(m, p["role"], np.broadcast_to(sh, c.v.shape), p)


def op_plate(c, p):
    """A flat plate in the y-z plane from an outline path (y z pairs). `edge` is its cutting line: `thick` and
    `s` are then keys by distance from it ([[cm, value]]); without one they are by distance from the outline."""
    x, y, z = _grid(c)
    a, b = np.broadcast_arrays(y[0], z[0])
    polys = [svg_path(d) for d in (p["path"] if isinstance(p["path"], list) else [p["path"]])]
    m2 = np.zeros(a.shape, bool)
    for q in polys:
        m2 |= inside(q, a, b)
    for hole in p.get("holes", []):
        m2 &= ~inside(svg_path(hole), a, b)
    if "edge" in p:
        edges = p["edge"] if isinstance(p["edge"], list) else [p["edge"]]
        d = np.min([dist_to(svg_path(e), a, b) for e in edges], axis=0)
    else:
        d = np.min([dist_to(q, a, b, True) for q in polys], axis=0)
    t = p.get("thick", 1.0)
    half = profile(t, d) * 0.5 if isinstance(t, list) else np.full(a.shape, t * 0.5)
    m = m2[None] & (np.abs(x - p.get("x", 0.0)) <= np.maximum(half, 0.49 * c.g)[None])
    s = p.get("s", 1)
    if isinstance(s, list):                # steps [cm, shade, role?]: a step runs to its distance
        prev = -1.0
        for k in s:
            band = (d >= prev) & ((d < k[0]) | (k is s[-1]))
            c.put(m & band[None], k[2] if len(k) > 2 else p["role"], k[1], p)
            prev = k[0]
    else:
        c.put(m, p["role"], shade_of(c, s, x, y, z), p)
    for t2 in p.get("paint", []):
        q = svg_path(t2["path"])
        lay = inside(q, a, b) if not t2.get("line") else dist_to(q, a, b) <= t2["line"] * 0.5
        c.put(m & lay[None], t2["role"], t2.get("s", 1), p)


def op_ball(c, p):
    """An ellipsoid or a disc: `at` [x, y, z], `r` [rx, ry, rz]; `p` the power (2 round, 8 nearly a box)."""
    x, y, z = _grid(c)
    ax, ay, az = p["at"]
    r = [max(q, 0.49 * c.g) for q in p["r"]]
    n = p.get("p", 2)
    u, v, w = np.abs(x - ax) / r[0], np.abs(y - ay) / r[1], np.abs(z - az) / r[2]
    m = u ** n + v ** n + w ** n <= 1.0 + 1e-9
    if "z" in p:
        m = m & (z >= p["z"][0]) & (z < p["z"][1])
    s = p.get("s", 1)
    if isinstance(s, dict) and s["k"] == "lit":   # lit upper front, dark under
        t = (-(y - ay) / r[1] * 0.6 + (z - az) / r[2] * 0.6 * s.get("dir", 1))
        q = s["s"]
        sh = np.where(t > 0.35, float(q[0]), np.where(t < -0.35, float(q[2]), float(q[1])))
        sh = np.broadcast_to(sh, c.v.shape)
    else:
        sh = shade_of(c, s, x, y, z, ax, ay)
    c.put(m, p["role"], sh, p)


def op_box(c, p):
    x, y, z = _grid(c)
    (x0, x1), (y0, y1), (z0, z1) = p["x"], p["y"], p["z"]
    e = 1e-6
    m = (x >= x0 - e) & (x <= x1 + e) & (y >= y0 - e) & (y <= y1 + e) & (z >= z0 - e) & (z < z1)
    c.put(m, p["role"], shade_of(c, p.get("s", 1), x, y, z), p)


def op_tube(c, p):
    """A tube along a smooth 3D line `pts` [[x, y, z]]; radius `r` (number or [[0..1, r]]); `flat` squashes it in
    x (bow limbs are wider than deep: flat > 1 widens x)."""
    pts = spline(p["pts"], p.get("steps", 12)) if p.get("smooth", True) else np.array(p["pts"], float)
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    along = np.concatenate([[0], np.cumsum(seg)]) / max(seg.sum(), 1e-9)
    flat = p.get("flat", 1.0)
    x, y, z = _grid(c)
    best = np.full(c.v.shape, 1e9)
    at = np.zeros(c.v.shape)
    r = p["r"]
    rmax = r if not isinstance(r, list) else max(k[1] for k in r)
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        pad = rmax * max(flat, 1.0) + 2 * c.g
        sl = []
        for ax, arr in enumerate((c.X, c.Y, c.Z)):
            lo, hi = min(a[ax], b[ax]) - pad, max(a[ax], b[ax]) + pad
            k0, k1 = np.searchsorted(arr, lo), np.searchsorted(arr, hi)
            sl.append(slice(k0, k1))
        xs, ys, zs = x[sl[0]], y[:, sl[1]], z[:, :, sl[2]]
        d = b - a
        ll = float(d @ d)
        if ll < 1e-12:
            continue
        t = np.clip(((xs - a[0]) * d[0] + (ys - a[1]) * d[1] + (zs - a[2]) * d[2]) / ll, 0, 1)
        dd = np.sqrt(((xs - a[0] - t * d[0]) / flat) ** 2 + (ys - a[1] - t * d[1]) ** 2 + (zs - a[2] - t * d[2]) ** 2)
        tt = along[i] + t * (along[i + 1] - along[i])
        cur = best[sl[0], sl[1], sl[2]]
        nearer = dd < cur
        best[sl[0], sl[1], sl[2]] = np.where(nearer, dd, cur)
        at[sl[0], sl[1], sl[2]] = np.where(nearer, tt, at[sl[0], sl[1], sl[2]])
    rad = np.interp(at, [k[0] for k in r], [k[1] for k in r]) if isinstance(r, list) else r
    m = best <= np.maximum(rad, 0.56 * c.g)
    s = p.get("s", 1)
    if isinstance(s, list):                # keys along the line [[0..1, shade]]
        sh = np.full(c.v.shape, float(s[-1][1]))
        for k in reversed(s[:-1]):
            sh = np.where(at < k[0], float(k[1]), sh)
    else:
        sh = shade_of(c, s, x, y, z)
    c.put(m, p["role"], sh, p)


def op_helix(c, p, draw=None):
    """Tendrils that climb round the axis: `n` of them, `turns` over z0..z1, distance from the axis `r` keys
    [[z, cm]], thickness `t` (radius keys over 0..1)."""
    z0, z1 = p["z"]
    for q in range(p.get("n", 3)):
        pts = []
        for k in range(17):
            zz = z0 + (z1 - z0) * k / 16.0
            a = 2 * math.pi * (p.get("phase", 0.0) + q / p.get("n", 3) + p.get("turns", 0.5) * k / 16.0)
            rr = float(profile(p["r"], np.array([zz]), 1, True)[0])
            pts.append([p.get("at", [0, 0])[0] + rr * math.cos(a), p.get("at", [0, 0])[1] + rr * math.sin(a), zz])
        (draw or op_tube)(c, dict(p, op="tube", pts=pts, r=p["t"], steps=4))


def bow_limb(t, b):
    """Centre line [[y, z]] of the upper limb at draw t (0 rest .. 1 full) and the string's nock point y. The
    limb keeps its length and the string keeps its own: the limb's lean grows along it (`lean` power) until the
    tip is one half-string away from the drawn nock point."""
    rest = np.array(b["limb"], float)
    pts = np.array([[q[0], q[1]] for q in spline([[q[0], q[1], 0.0] for q in rest], 8)])
    k_nock = int(np.argmin(np.hypot(pts[:, 0] - b["nock"][0], pts[:, 1] - b["nock"][1])))
    seg = np.diff(pts, axis=0)
    ln = np.hypot(seg[:, 0], seg[:, 1])
    s = np.concatenate([[0], np.cumsum(ln)])
    S = s[k_nock]
    L = math.hypot(pts[k_nock, 0] - b["string_y"][0], pts[k_nock, 1])
    ny = b["string_y"][0] + (b["string_y"][1] - b["string_y"][0]) * t

    def bent(phi):
        a = phi * np.clip((s[:-1] + ln * 0.5) / S, 0, 1) ** b.get("lean", 0.8)
        d = np.stack([seg[:, 0] * np.cos(a) + seg[:, 1] * np.sin(a), -seg[:, 0] * np.sin(a) + seg[:, 1] * np.cos(a)], 1)
        return np.vstack([pts[0], pts[0] + np.cumsum(d, axis=0)])
    lo, hi = 0.0, 1.6
    for _ in range(40):
        mid = (lo + hi) * 0.5
        q = bent(mid)[k_nock]
        if math.hypot(q[0] - ny, q[1]) > L:
            lo = mid
        else:
            hi = mid
    out = bent((lo + hi) * 0.5 if t > 0 else 0.0)
    return out, out[k_nock], ny


def op_limbs(c, p):
    """Both limbs of a bow at draw `t` (see bow_limb), mirrored about z `mid`."""
    line, _, _ = bow_limb(p.get("t", 0.0), p)
    for sg in (1, -1):
        pts = [[0.0, q[0], p["mid"] + sg * q[1]] for q in line]
        op_tube(c, dict(p, op="tube", pts=pts, smooth=False))
        for tip in p.get("tip", []):      # a stretch of the limb in another stuff (horn ears, bindings)
            n = len(pts)
            i0, i1 = int(tip["span"][0] * (n - 1)), int(math.ceil(tip["span"][1] * (n - 1)))
            op_tube(c, dict(op="tube", pts=pts[i0:i1 + 1], smooth=False, role=tip["role"], s=tip.get("s", 1), r=tip["r"], flat=tip.get("flat", 1.0)))


def op_crystal(c, p):
    """A cut stone along z: a diamond section that swells and closes, each facet its own shade."""
    x, y, z = _grid(c)
    ax, ay = p.get("at", [0, 0])
    rx, ry = profile(p["r"], z, 1), profile(p["r"], z, 2)
    u, v = x - ax, y - ay
    m = (np.abs(u) / np.maximum(rx, 1e-6) + np.abs(v) / np.maximum(ry, 1e-6) <= 1.0) | (
        (np.abs(u) < 0.49 * c.g) & (np.abs(v) < 0.49 * c.g))
    m = m & (z >= p["r"][0][0]) & (z < p["r"][-1][0])
    s = p["s"]                              # [lit, mid, dark]
    up = z > p.get("waist", (p["r"][0][0] + p["r"][-1][0]) / 2)
    sh = np.where(v < -1e-6, np.where(up, s[0], s[1]), np.where(v > 1e-6, np.where(up, s[1], s[2]), np.where(up, s[0], s[1])))
    c.put(m, p["role"], np.broadcast_to(sh.astype(float), c.v.shape), p)


def op_board(c, p, carved_only=False):
    """A shield board from its outline path (x y pairs): `curve` bends it back round the arm (z falls by curve *
    x^2 + curve_y * y^2), `z` the back of its middle, `thick` the board, `rim` its binding, `paint` the face."""
    x, y, z = _grid(c)
    a, b = np.broadcast_arrays(x[:, :, 0], y[:, :, 0])
    out = svg_path(p["path"])
    m2 = inside(out, a, b)
    d = dist_to(out, a, b, True)
    cy = p.get("cy", 0.0)
    drop = p.get("curve", 0.0) * a * a + p.get("curve_y", 0.0) * (b - cy) ** 2
    base = np.round((p["z"] - drop) / c.g) * c.g
    th = max(1, int(round(p["thick"] / c.g)))
    zc = z
    k = np.floor((zc - base[:, :, None]) / c.g + 1e-6)
    on = m2[:, :, None]
    rim = p.get("rim")
    planks = p.get("planks")
    if carved_only:                        # gear_facets made the board and its rim: only rivets and boss here
        on, planks = on & False, None
    bx = np.broadcast_to(a[:, :, None], c.v.shape)
    if planks:
        pw = planks["w"]
        pi = np.floor(bx / pw + 0.5)
        seam = (np.abs(bx / pw + 0.5 - np.round(bx / pw + 0.5)) * pw) < 0.5 * c.g
        sh = np.where(np.mod(pi, 2) == 0, float(planks["s"][0]), float(planks["s"][1]))
        sh = np.where(seam, float(planks["s"][2]), sh)
        c.put(on & (k >= 0) & (k < th), planks["role"], sh, p)
    front = on & (k == th - 1)
    if not carved_only:
        c.put(front, p["role"], p.get("s", 1), p)
    for t2 in p.get("paint", []):
        lay = np.zeros(a.shape, bool)
        paths = t2["path"] if isinstance(t2["path"], list) else [t2["path"]]
        for d2 in paths:
            q = svg_path(d2)
            lay |= (dist_to(q, a, b) <= t2["line"] * 0.5) if t2.get("line") else inside(q, a, b)
            if t2.get("mirror"):
                lay |= (dist_to(q, -a, b) <= t2["line"] * 0.5) if t2.get("line") else inside(q, -a, b)
        if "inset" in t2:
            lay &= d > t2["inset"]
        up = t2.get("up", 0)
        if up:
            c.put(on & lay[:, :, None] & (k >= th) & (k < th + up), t2["role"], t2.get("s", 1), p)
        else:
            c.put(front & lay[:, :, None], t2["role"], t2.get("s", 1), p)
    if p.get("border"):
        e = p["border"]
        ring = (d > e["from"]) & (d <= e["from"] + e["w"])
        c.put(front & ring[:, :, None], e["role"], e.get("s", 1), p)
    if rim:
        ring = d <= rim["w"]
        hi = th + rim.get("up", 0)
        s = rim.get("s", [0, 1, 2])
        sh = np.where(b > cy + rim.get("lit", 12), float(s[0]), np.where(b < cy - rim.get("lit", 12), float(s[2]), float(s[1])))
        c.put(on & ring[:, :, None] & (k >= 0) & (k < hi), rim["role"], np.broadcast_to(sh[:, :, None], c.v.shape), p)
    for rv in p.get("rivets", []):
        for sx in ((1, -1) if rv.get("mirror", True) else (1,)):
            lay = np.hypot(a - sx * rv["at"][0], b - rv["at"][1]) <= max(rv.get("r", 0.8), 0.75 * c.g)
            c.put(lay[:, :, None] & (k >= 0) & (k < th + rv.get("up", 1)), rv["role"], rv.get("s", 0), p)
    bo = p.get("boss")
    if bo:
        rr = np.hypot(a - bo["at"][0], b - bo["at"][1])
        hgt = bo["h"] * np.sqrt(np.clip(1 - (rr / bo["r"]) ** 2, 0, 1))
        lay = rr <= bo["r"]
        s = bo.get("s", [0, 1, 2])
        t = ((b - bo["at"][1]) + 0.35 * (a - bo["at"][0])) / bo["r"]
        sh = np.where(t > 0.3, float(s[0]), np.where(t < -0.3, float(s[2]), float(s[1])))
        c.put(lay[:, :, None] & (k >= th - 1) & ((k - th + 1) * c.g <= hgt[:, :, None] + 0.3 * c.g), bo["role"], np.broadcast_to(sh[:, :, None], c.v.shape), p)
        if bo.get("hollow"):
            inner = rr <= bo["r"] - 1.6 * c.g
            c.v[(inner[:, :, None]) & (k >= 0) & ((k - th + 2) * c.g <= hgt[:, :, None] - 0.4 * c.g)] = 0


OPS = {"loft": op_loft, "blade": op_blade, "plate": op_plate, "ball": op_ball, "box": op_box, "tube": op_tube,
       "crystal": op_crystal, "board": op_board, "helix": op_helix, "limbs": op_limbs}


# ---------------------------------------------------------------------------
# forms -> voxels
# ---------------------------------------------------------------------------

def parts_for(form, tier, draw=0.0, facets=True):
    """The parts of a form at one tier: `tiers` / `not` filters, then `at_<tier>` overrides, then those in the part's
    `facet`. `draw` bends a bow. `facets` = False gives the all-voxel look of the same form (validation, comparisons)."""
    out = []

    def at(q, src):
        q.update({k: v for k, v in src.items() if not k.startswith("at_")})
        for k, v in src.items():
            if k.startswith("at_") and tier in k[3:].split("+"):
                q.update(v)
    for p in form["parts"]:
        if "tiers" in p and tier not in p["tiers"]:
            continue
        if tier in p.get("not", []) or p.get("only") == ("voxel" if facets else "facet"):
            continue
        q = {}
        at(q, p)
        if facets and isinstance(p.get("facet"), dict):
            at(q, p["facet"])
        if q["op"] == "limbs":
            q = dict(form["bow"], **q)
            q["t"] = draw
        out.append(q)
    return out


def bow_string(form, draw):
    """The string at a draw: two straight rods [[x, y, z], [x, y, z], half thickness] and the nock point (cm)."""
    b = form["bow"]
    mid = b.get("mid", form["markers"]["pivot"][1])
    _, nock, ny = bow_limb(draw, b)
    pt = [0.0, ny, mid]
    return [[[0.0, float(nock[0]), mid + float(nock[1])], pt, b["string_r"]],
            [pt, [0.0, float(nock[0]), mid - float(nock[1])], b["string_r"]]], pt


def build(parts, g, bounds, facets=True):
    import gear_facets
    c = Canvas(g, bounds[0], bounds[1])
    for p in parts:
        try:
            if facets and gear_facets.wants(p):
                gear_facets.FACET_OPS[p["op"]](sys.modules[__name__], c, p)
            else:
                OPS[p["op"]](c, p)
        except Exception as e:
            raise ValueError("part %r: %s" % (p.get("name", p.get("op")), e)) from e
    return c


def floating(v):
    """Cells not face-connected to the largest piece."""
    todo = {tuple(k) for k in np.argwhere(v != 0)}
    parts = []
    while todo:
        seed = todo.pop()
        part, stack = [seed], [seed]
        while stack:
            x, y, z = stack.pop()
            for nb in ((x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z), (x, y, z + 1), (x, y, z - 1)):
                if nb in todo:
                    todo.discard(nb)
                    part.append(nb)
                    stack.append(nb)
        parts.append(part)
    parts.sort(key=len, reverse=True)
    return [k for q in parts[1:] for k in q]


# ---------------------------------------------------------------------------
# voxels -> quads
# ---------------------------------------------------------------------------

# axis of the normal, its sign, and the two in-plane axes u, v
FACES = [(0, 1, 1, 2), (0, -1, 1, 2), (1, 1, 0, 2), (1, -1, 0, 2), (2, 1, 0, 1), (2, -1, 0, 1)]


def quads(v):
    """Merged quads of a voxel array: rows [x, y, z, w, h, face, material, ao] (cells; ao = four 2-bit corner
    levels, 3 = open). Faces merge when they share a material and lie in the open; a face in a crease keeps
    its own corners, so the crease still reads."""
    solid = np.pad(v != 0, 1)
    out = []
    for f, (ax, sg, ua, va) in enumerate(FACES):
        nb = np.roll(solid, -sg, axis=ax)
        face = solid & ~nb
        # occlusion is read in the layer the face looks into
        lay = nb
        s1p, s1m = np.roll(lay, -1, ua), np.roll(lay, 1, ua)
        s2p, s2m = np.roll(lay, -1, va), np.roll(lay, 1, va)
        cor = {}
        for du in (0, 1):
            for dv in (0, 1):
                a = s1p if du else s1m
                b = s2p if dv else s2m
                k = np.roll(a, -1 if dv else 1, va)
                cor[(du, dv)] = np.where(a & b, 0, 3 - a.astype(int) - b.astype(int) - k.astype(int))
        ao = cor[(0, 0)] | (cor[(1, 0)] << 2) | (cor[(1, 1)] << 4) | (cor[(0, 1)] << 6)
        inner = tuple(slice(1, -1) for _ in range(3))
        face, ao = face[inner], ao[inner]
        key = np.where(face, v.astype(int) * 256 + ao, 0)
        key = np.moveaxis(key, (ax, ua, va), (0, 1, 2))
        for s in range(key.shape[0]):
            sl = key[s]
            if not sl.any():
                continue
            done = np.zeros(sl.shape, bool)
            U, V = sl.shape
            for i, j in np.argwhere(sl != 0):
                if done[i, j]:
                    continue
                k = sl[i, j]
                w = h = 1
                a = int(k) & 255
                flat = len({(a >> q) & 3 for q in (0, 2, 4, 6)}) == 1
                along_v = ((a & 3) == ((a >> 6) & 3)) and (((a >> 2) & 3) == ((a >> 4) & 3))
                along_u = ((a & 3) == ((a >> 2) & 3)) and (((a >> 6) & 3) == ((a >> 4) & 3))
                if flat or along_v:
                    while j + h < V and sl[i, j + h] == k and not done[i, j + h]:
                        h += 1
                if flat or along_u:
                    while i + w < U and (sl[i + w, j:j + h] == k).all() and not done[i + w, j:j + h].any():
                        w += 1
                done[i:i + w, j:j + h] = True
                cell = [0, 0, 0]
                cell[ax], cell[ua], cell[va] = s, int(i), int(j)
                out.append(cell + [w, h, f, int(k) >> 8, a])
    return out


def crop(v):
    idx = np.argwhere(v != 0)
    if len(idx) == 0:
        return v[:1, :1, :1], np.zeros(3, int)
    lo, hi = idx.min(0), idx.max(0) + 1
    return v[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]], lo


def pack(rows):
    a = np.array(rows, dtype=np.int64)
    if a.size and (a.min() < 0 or a.max() > 255):
        raise ValueError("a quad field does not fit a byte (item longer than 255 cells?)")
    return base64.b64encode(a.astype(np.uint8).tobytes()).decode("ascii")


def unpack(s):
    return np.frombuffer(base64.b64decode(s), np.uint8).reshape(-1, 8).astype(int)


def cut(form, tier, g, bounds, draw=0.0, facets=True):
    """One mesh of a form: {cells (array), origin (cm, the low corner), mats, quads, facets}."""
    c = build(parts_for(form, tier, draw, facets), g, bounds, facets)
    v, lo = crop(c.v)
    org = [(c.i0[0] + int(lo[0]) - 0.5) * g, (c.i0[1] + int(lo[1]) - 0.5) * g, (c.i0[2] + int(lo[2])) * g]
    return {"cells": v, "origin": org, "mats": c.mats, "quads": quads(v) if (v != 0).any() else [], "facets": c.facets}


# ---------------------------------------------------------------------------
# preview (no Godot): a small z-buffered orthographic view
# ---------------------------------------------------------------------------

AO_LEVEL = (0.62, 0.76, 0.88, 1.0)       # VoxelGear.AO_LEVEL


def quad_corners(q, g, org):
    """Four corners (cm) of a packed quad, counter-clockwise seen from outside, with their ao levels."""
    x, y, z, w, h, f, _, ao = [int(k) for k in q]
    ax, sg, ua, va = FACES[f]
    base = np.array([x, y, z], float)
    if sg > 0:
        base[ax] += 1
    eu, ev = np.zeros(3), np.zeros(3)
    eu[ua], ev[va] = w, h
    pts = [base, base + eu, base + eu + ev, base + ev]
    lv = [(ao >> k) & 3 for k in (0, 2, 4, 6)]
    return [np.array(org) + p * g for p in pts], [AO_LEVEL[k] for k in lv]


def view_basis(right, up):
    r, u = np.array(right, float), np.array(up, float)
    r /= np.linalg.norm(r)
    u -= r * (u @ r)
    u /= np.linalg.norm(u)
    return np.array([r, u, np.cross(r, u)])     # third row points at the viewer


def render_mesh(mesh, colors, g, basis, px_per_cm, light=(0.35, 0.75, 0.55), pad=8):
    """RGBA image (uint8 array) of one cut form. colors: material number -> (r, g, b) 0..1 or with a 4th 'glow'."""
    lv = np.array(light, float)
    lv /= np.linalg.norm(lv)
    faces = [quad_corners(q, g, mesh["origin"]) + (q[6], FACES[q[5]]) for q in mesh["quads"]]
    faces += [(p, [1.0] * 4, m, None) for p, m in mesh.get("facets", [])]
    tris = []
    for p, ao, mat, ax in faces:
        p = np.array(p)
        four = np.linalg.norm(p[3] - p[2]) > 1e-6
        n = np.cross(p[2] - p[0], p[3] - p[1]) if four else np.cross(p[1] - p[0], p[2] - p[0])
        if ax is not None:
            n = np.eye(3)[ax[0]] * ax[1]
        n = basis @ (n / max(np.linalg.norm(n), 1e-9))
        col = colors[mat]
        e = p @ basis.T
        if n[2] <= 1e-6:
            continue
        k = 1.25 if len(col) > 3 and col[3] else 0.42 + 0.68 * max(0.0, float(n @ lv))
        tris.append((e[[0, 1, 2]], [ao[0] * k, ao[1] * k, ao[2] * k], col))
        if four:
            tris.append((e[[0, 2, 3]], [ao[0] * k, ao[2] * k, ao[3] * k], col))
    if not tris:
        return np.zeros((4, 4, 4), np.uint8)
    allp = np.vstack([t[0] for t in tris])
    lo, hi = allp.min(0), allp.max(0)
    W, H = int((hi[0] - lo[0]) * px_per_cm) + 2 * pad, int((hi[1] - lo[1]) * px_per_cm) + 2 * pad
    ox, oy = pad - lo[0] * px_per_cm, pad + hi[1] * px_per_cm
    img = np.zeros((H, W, 4), np.uint8)
    zb = np.full((H, W), -1e9)
    for p, k, col in tris:
        sx, sy = ox + p[:, 0] * px_per_cm, oy - p[:, 1] * px_per_cm
        x0, x1 = max(int(sx.min()), 0), min(int(sx.max()) + 2, W)
        y0, y1 = max(int(sy.min()), 0), min(int(sy.max()) + 2, H)
        det = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sy[1] - sy[0]) * (sx[2] - sx[0])
        if x0 >= x1 or y0 >= y1 or abs(det) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5 - sx[0], np.arange(y0, y1) + 0.5 - sy[0])
        u = (gx * (sy[2] - sy[0]) - gy * (sx[2] - sx[0])) / det
        v = (gy * (sx[1] - sx[0]) - gx * (sy[1] - sy[0])) / det
        z = p[0, 2] + u * (p[1, 2] - p[0, 2]) + v * (p[2, 2] - p[0, 2])
        m = (u >= -1e-3) & (v >= -1e-3) & (u + v <= 1 + 1e-3) & (z > zb[y0:y1, x0:x1])
        if not m.any():
            continue
        s = (k[0] * (1 - u - v) + k[1] * u + k[2] * v)[m]
        rgb = np.clip(np.array(col[:3])[None] * s[:, None], 0, 1) * 255
        img[y0:y1, x0:x1][m] = np.concatenate([rgb, np.full((len(rgb), 1), 255)], 1).astype(np.uint8)
        zb[y0:y1, x0:x1][m] = z[m]
    return img

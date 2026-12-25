"""Faceted forms for the gear forge: the parts whose stepped edge would look false (blades, axe bits, hafts, bow
limbs, shield faces, guards, pommels) as low-poly geometry with crisp planes, painted in texels of the item's own grid.
A part can ask to stay voxels (`"facet": false`); both end in one mesh (gear_forge.cut).

Same part fields as the voxel ops in gear_forge.py. A face is four points (cm) and a material; a triangle repeats its
last point. Docs: tools/gear_grids/README.md.
"""
import math

import numpy as np

FACET_OPS = {}


def wants(p):
    f = p.get("facet")
    if f is False:
        return False
    if f is not None:
        return True
    return p["op"] in FACET_OPS


def face(c, pts, role, shade, out):
    """One flat face; `out` is any vector pointing away from the solid."""
    q = []
    for p in pts:
        p = np.asarray(p, float)
        if not q or np.linalg.norm(p - q[-1]) > 0.02:
            q.append(p)
    if len(q) > 1 and np.linalg.norm(q[0] - q[-1]) <= 0.02:
        q.pop()
    if len(q) < 3:
        return
    n = np.cross(q[2] - q[0], q[3] - q[1]) if len(q) == 4 else np.cross(q[1] - q[0], q[2] - q[0])
    if np.linalg.norm(n) < 2e-3:
        return
    if n @ np.asarray(out, float) < 0:
        q.reverse()
    if len(q) == 3:
        q.append(q[2])
    c.facets.append((np.array(q), c.mat(role, shade)))


def cap(c, ring, role, shade, out):
    """Closes a convex ring with quads fanned from its first point."""
    n = len(ring)
    for k in range(1, n - 1, 2):
        face(c, [ring[0], ring[k], ring[k + 1], ring[min(k + 2, n - 1)]], role, shade, out)


def section(shape, n):
    """Unit outline points of a section, starting half a side off the x axis so flats face the sides."""
    if shape == "diamond":
        return [(1, 0), (0, 1), (-1, 0), (0, -1)]
    if shape == "rect":
        return [(1, -1), (1, 1), (-1, 1), (-1, -1)]
    if shape == "oct":
        return [(1, -.5), (1, .5), (.5, 1), (-.5, 1), (-1, .5), (-1, -.5), (-.5, -1), (.5, -1)]
    k = 0.985 / math.cos(math.pi / n)
    return [(k * math.cos(2 * math.pi * (i - 0.5) / n), k * math.sin(2 * math.pi * (i - 0.5) / n)) for i in range(n)]


def shade_at(f, c, spec, x, y, z, cx, cy):
    if not isinstance(spec, dict):
        return float(spec)
    return float(np.asarray(f.shade_of(c, spec, np.array([x]), np.array([y]), np.array([z]), cx, cy)).reshape(-1)[0])


def loft(f, c, p):
    """A prism along z. Windings and grain are painted on its sides a texel at a time."""
    r = p["r"]
    if p.get("shape") == "star":
        return flanges(f, c, p)
    z0, z1 = p.get("z", [r[0][0], r[-1][0]])
    sm = p.get("smooth", False)
    # a long haft darkens where hands and weather work on it: under the head and at the foot
    worn = p.get("worn", 0.7 if p["role"] == "wood" and z1 - z0 > 40 else 0.0)
    path = p.get("path", [[0, 0, 0]])
    big = max(max(k[1:]) for k in r)
    sec = section(p.get("shape", "round"), p.get("sides", 8 if big < 2.9 else 12))
    n = len(sec)

    def at(z):
        q = np.array([z])
        rx, ry = float(f.profile(r, q, 1, sm)[0]), float(f.profile(r, q, 2, sm)[0])
        cx, cy = float(f.profile(path, q, 1, True)[0]), float(f.profile(path, q, 2, True)[0])
        return [np.array([cx + a * rx, cy + b * ry, z]) for a, b in sec], cx, cy
    cuts = {z0, z1} | {k[0] for k in r if z0 < k[0] < z1}
    if sm or len(path) > 1:
        m = max(2, int((z1 - z0) / 4.0))
        cuts |= {z0 + (z1 - z0) * k / m for k in range(1, m)}
    cuts = sorted(cuts)
    spec = p.get("s", 1)
    for za, zb in zip(cuts, cuts[1:]):
        if zb - za < 0.02:
            continue
        steps = max(1, int(round((zb - za) / c.g))) if isinstance(spec, dict) else 1
        rings = [at(za + (zb - za) * k / steps) for k in range(steps + 1)]
        for i in range(n):
            j = (i + 1) % n
            run, prev = 0, None
            for k in range(steps + 1):
                s = None
                if k < steps:
                    ring, cx, cy = rings[k]
                    mid = (ring[i] + ring[j] + rings[k + 1][0][i] + rings[k + 1][0][j]) / 4
                    s = shade_at(f, c, spec, mid[0], mid[1], mid[2], cx, cy)
                    if worn:
                        edge = min(mid[2] - z0, z1 - mid[2]) + 5.0 * float(f.hash01(i, int(mid[2] / 3.0)))
                        s = round(min(s + (worn if edge < 9.0 else (worn * 0.5 if edge < 17.0 else 0.0)), 3.0), 2)
                if s != prev:
                    if prev is not None:
                        a, b = rings[run][0], rings[k][0]
                        out = (a[i] + a[j]) / 2 - np.array([rings[run][1], rings[run][2], 0])
                        out[2] = 0
                        face(c, [a[i], a[j], b[j], b[i]], p["role"], prev, out)
                    run, prev = k, s
    s0 = spec if not isinstance(spec, dict) else spec["s"][0]
    cap(c, at(z0)[0], p["role"], s0, [0, 0, -1])
    cap(c, at(z1)[0], p["role"], s0, [0, 0, 1])


def flanges(f, c, p):
    """Mace flanges: wedges that thin from the core to a lit lip."""
    r = [k[:2] for k in p["r"]]
    n, ht, lip = p.get("n", 8), p.get("t", 1.0) * 0.6, p.get("lip", 1.0)
    inner = max(p.get("core", 1.5), 1.5)
    s = p.get("s", 1)
    s = s["s"][0] if isinstance(s, dict) else s
    for q in range(n):
        th = 2 * math.pi * q / n
        d, e = np.array([math.cos(th), math.sin(th), 0]), np.array([-math.sin(th), math.cos(th), 0])

        def pt(rr, z, w):
            return d * rr + e * w + np.array([0, 0, z])
        for (za, ra), (zb, rb) in zip(r, r[1:]):
            ma, mb = max(ra - lip, inner), max(rb - lip, inner)
            for sg in (1, -1):
                face(c, [pt(inner, za, sg * ht), pt(ma, za, sg * ht * .62), pt(mb, zb, sg * ht * .62), pt(inner, zb, sg * ht)], p["role"], s + 0.6, e * sg)
                face(c, [pt(ma, za, sg * ht * .62), pt(ra, za, sg * .12), pt(rb, zb, sg * .12), pt(mb, zb, sg * ht * .62)], p["role"], 0, e * sg)
            face(c, [pt(ra, za, .12), pt(ra, za, -.12), pt(rb, zb, -.12), pt(rb, zb, .12)], p["role"], 0, d)


def blade(f, c, p):
    """A ground blade: two bevels to a true edge, two flats that meet on a ridge or a sunk fuller, a real point.
    `w` keys (or `front_path` / `back_path`), `grind` the bevel's width, `body` the thickness keys; `edges` 1 gives
    it a back."""
    z0, z1 = p["z"]
    sm = p.get("smooth", False)
    two = p.get("edges", 2) == 2
    s = p.get("s", [0, 1, 2])
    fu = p.get("fuller")
    cuts = {z0, z1}
    if "front_path" in p:
        fr, bk = f.svg_path(p["front_path"]), f.svg_path(p["back_path"])
        fr, bk = fr[np.argsort(fr[:, 1], kind="stable")], bk[np.argsort(bk[:, 1], kind="stable")]
        cuts |= {float(z) for z in np.linspace(z0, z1, p.get("rows", 15))}

        def edges(z):
            return float(np.interp(z, fr[:, 1], fr[:, 0])), float(np.interp(z, bk[:, 1], bk[:, 0]))
    else:
        cuts |= {k[0] for k in p["w"]}
        if sm:
            cuts |= {float(z) for z in np.linspace(z0, z1, 13)}

        def edges(z):
            w = float(f.profile(p["w"], np.array([z]), 1, sm)[0]) * 0.5
            m = float(f.profile(p.get("mid", [[0, 0]]), np.array([z]), 1, True)[0])
            return m - w, m + w
    if fu:
        cuts |= {fu["z"][0], fu["z"][1], fu["z"][0] + 1.5, fu["z"][1] - 1.5}
    cuts = sorted(z for z in cuts if z0 <= z <= z1)
    thick = p.get("body", [[z0, 1.6], [z0 + (z1 - z0) * 0.8, 1.1], [z1, 0.14]])

    def row(z):
        lo, hi = edges(z)
        w = hi - lo
        t = float(f.profile(thick, np.array([z]))[0]) * 0.5
        bv = min(p.get("grind", 1.75), w * 0.32)
        m = (lo + hi) * 0.5
        fw = 0.0
        if fu and fu["z"][0] < z < fu["z"][1]:
            if "from_back" in fu:
                m = hi - fu["from_back"]
            k = f.profile(fu["w"], np.array([z]))[0] if isinstance(fu["w"], list) else fu["w"]
            fw = float(k) * 0.62
        elif fu and "from_back" in fu:
            m = hi - min(fu["from_back"], w * 0.4)
        deep = t * (0.7 if fw > 0 else 1.0)
        tb = t * (0.84 if two else 0.9)
        back = hi - (bv if two else 0.0)
        return [(lo, 0.0), (lo + bv, t * 0.84), (m - fw, t), (m, deep), (m + fw, t), (back, tb), (hi, 0.0 if two else tb)]
    fs = float(fu.get("s", 3)) if fu else 0.0
    shades = [s[0], s[1], max(fs - 0.5, 0), fs + 0.2, s[2], p.get("back_edge", s[0])]
    roles = [p["role"]] * 6
    if fu and fu.get("role"):
        roles[2] = roles[3] = fu["role"]
        shades[2], shades[3] = fu.get("rs", [0.4, 1.2])
    rows = [row(z) for z in cuts]
    for a, b, za, zb in zip(rows, rows[1:], cuts, cuts[1:]):
        for k in range(6):
            for sx in (1, -1):
                pts = [(sx * a[k][1], a[k][0], za), (sx * a[k + 1][1], a[k + 1][0], za), (sx * b[k + 1][1], b[k + 1][0], zb), (sx * b[k][1], b[k][0], zb)]
                face(c, pts, roles[k], shades[k], [sx, 0, 0])
        if not two:
            face(c, [(a[6][1], a[6][0], za), (-a[6][1], a[6][0], za), (-b[6][1], b[6][0], zb), (b[6][1], b[6][0], zb)], p["role"], p.get("spine", 1), [0, 1, 0])


def along(pts, n=None, at=None):
    """Points along a polyline: `n` evenly spread, or at the distances `at`."""
    pts = np.array(pts, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    t = np.linspace(0, d[-1], n) if at is None else np.clip(at, 0, d[-1])
    return np.stack([np.interp(t, d, pts[:, k]) for k in range(pts.shape[1])], 1)


def flat_shade(s):
    return float(s) if not isinstance(s, (dict, list)) else float((s["s"] if isinstance(s, dict) else s)[0])


def ball(f, c, p):
    """A knob cut like a stone, or a wheel pommel: flat faces across its thinnest way, a bevel, a rim of plane sides."""
    o, r = np.array(p["at"], float), np.array(p["r"], float)
    ax = int(np.argmin(r))
    u, v = [k for k in range(3) if k != ax]
    n = p.get("sides", 6 if max(r) < 1.2 else (8 if max(r) < 2.8 else 12))
    s = flat_shade(p.get("s", 1))
    sec = [(math.cos(2 * math.pi * (i + 0.5) / n), math.sin(2 * math.pi * (i + 0.5) / n)) for i in range(n)]
    rings = []
    for x, k in ((-1.0, 0.62), (-0.5, 1.03), (0.5, 1.03), (1.0, 0.62)):
        ring = []
        for a, b in sec:
            q = o.copy()
            q[ax] += x * r[ax]
            q[u] += a * k * r[u]
            q[v] += b * k * r[v]
            ring.append(q)
        rings.append(ring)
    for k, dark in enumerate((0.45, 0.8, 0.45)):
        for i in range(n):
            j = (i + 1) % n
            q = [rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]]
            face(c, q, p["role"], s + dark, sum(q) / 4 - o)
    for k, d in ((0, -1.0), (3, 1.0)):
        out = np.zeros(3)
        out[ax] = d
        cap(c, rings[k], p["role"], s, out)


def box(f, c, p):
    """A block with its long edges planed off."""
    lo = np.array([min(p[k]) for k in "xyz"], float)
    hi = np.array([max(p[k]) for k in "xyz"], float)
    ax = int(np.argmax(hi - lo))
    u, v = [k for k in range(3) if k != ax]
    h, o = (hi - lo) / 2, (hi + lo) / 2
    b = min(0.22 * min(h[u], h[v]) * 2, 0.5)
    s = flat_shade(p.get("s", 1))
    sec = [(h[u], -h[v] + b), (h[u], h[v] - b), (h[u] - b, h[v]), (-h[u] + b, h[v]),
           (-h[u], h[v] - b), (-h[u], -h[v] + b), (-h[u] + b, -h[v]), (h[u] - b, -h[v])]
    rings = []
    for x in (-h[ax], h[ax]):
        ring = []
        for a, e in sec:
            q = o.copy()
            q[ax] += x
            q[u] += a
            q[v] += e
            ring.append(q)
        rings.append(ring)
    for i in range(8):
        j = (i + 1) % 8
        q = [rings[0][i], rings[0][j], rings[1][j], rings[1][i]]
        face(c, q, p["role"], s + (0.0 if i % 2 == 0 else 0.35), sum(q) / 4 - o)
    for k, d in ((0, -1.0), (1, 1.0)):
        out = np.zeros(3)
        out[ax] = d
        cap(c, rings[k], p["role"], s + 0.2, out)


def plate(f, c, p):
    """A flat piece cut from its outline; with an `edge` and shade steps it is an axe bit (see bit)."""
    s = p.get("s", 1)
    if "edge" in p and isinstance(s, list) and len(s) > 2:
        return bit(f, c, p)
    t = p.get("thick", 1.0)
    ed = f.svg_path(p["edge"]) if "edge" in p else None
    x = p.get("x", 0.0)

    def shade(m):
        if not isinstance(s, list):
            return p["role"], (s if not isinstance(s, dict) else 1)
        dm = float(f.dist_to(ed, np.array([m[0]]), np.array([m[1]]))[0])
        k = next((k for k in s if dm < k[0]), s[-1])
        return (k[2] if len(k) > 2 else p["role"]), k[1]
    for d in (p["path"] if isinstance(p["path"], list) else [p["path"]]):
        q = np.array(f.svg_path(d))
        keep = [0]
        for k in range(1, len(q)):
            if np.linalg.norm(q[k] - q[keep[-1]]) > 0.3:
                keep.append(k)
        q = q[keep]
        if np.linalg.norm(q[0] - q[-1]) < 0.3:
            q = q[:-1]
        dist = f.dist_to(ed, q[:, 0], q[:, 1]) if ed is not None else np.full(len(q), 99.0)
        h = np.array([float(f.profile(t, np.array([k]))[0]) if isinstance(t, list) else t for k in dist]) * 0.5
        h = np.where(dist < 0.4, 0.06, h)
        for tri in earclip(q):
            role, sh = shade(q[list(tri)].mean(0))
            for sx in (1, -1):
                face(c, [(x + sx * h[k], q[k][0], q[k][1]) for k in tri], role, sh, [sx, 0, 0])
        area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1])
        for k in range(len(q)):
            j = (k + 1) % len(q)
            e = (q[j] - q[k]) * (1 if area > 0 else -1)
            role, sh = shade((q[k] + q[j]) / 2)
            face(c, [(x + h[k], *q[k]), (x - h[k], *q[k]), (x - h[j], *q[j]), (x + h[j], *q[j])], role, sh + 0.2, [0, e[1], -e[0]])


def earclip(q):
    """Triangles (index triples) of a simple polygon, shortest cuts first."""
    n = len(q)
    area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1])
    idx = list(range(n)) if area > 0 else list(range(n))[::-1]
    out = []

    def cr(a, b, d):
        return (b[0] - a[0]) * (d[1] - a[1]) - (b[1] - a[1]) * (d[0] - a[0])
    while len(idx) > 3:
        best = None
        for k in range(len(idx)):
            i, j, m = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            if cr(q[i], q[j], q[m]) <= 1e-9:
                continue
            if any(cr(q[i], q[j], q[o]) >= 0 and cr(q[j], q[m], q[o]) >= 0 and cr(q[m], q[i], q[o]) >= 0 for o in idx if o not in (i, j, m)):
                continue
            # Rounded so mirrored ears tie exactly on every numpy build and CPU (the first one wins); a BLAS norm
            # can differ in the last bit between machines and reorder the faces of a symmetric outline.
            ln = round(math.hypot(float(q[i][0] - q[m][0]), float(q[i][1] - q[m][1])), 9)
            if best is None or ln < best[0]:
                best = (ln, k, (i, j, m))
        if best is None:
            break
        out.append(best[2])
        idx.pop(best[1])
    if len(idx) == 3:
        out.append(tuple(idx))
    return out


def bit(f, c, p):
    """An axe bit: the cutting edge, the two horn lines and the socket line span a patch that thickens from a
    sharp edge to the socket; `s` steps and `thick` keys are distances from the edge, `cols` its facets along it."""
    poly, ed = np.array(f.svg_path(p["path"])), np.array(f.svg_path(p["edge"]))
    if np.linalg.norm(poly[0] - poly[-1]) < 1e-6:
        poly = poly[:-1]
    n = len(poly)
    i0 = int(np.argmin(np.linalg.norm(poly - ed[0], axis=1)))
    i1 = int(np.argmin(np.linalg.norm(poly - ed[-1], axis=1)))
    rest = [poly[(i1 + k) % n] for k in range((i0 - i1) % n + 1)]      # edge end, round the socket, edge start
    if len(rest) < 4:
        raise ValueError("the edge must follow the outline's own direction")
    top = max(q[0] for q in rest)
    back = [k for k, q in enumerate(rest) if q[0] > top - 1e-6]
    low, up = rest[:back[0] + 1], rest[back[-1]:][::-1]
    nv, U = p.get("cols", 10), 24
    E, A, B = along(ed, nv + 1), along(up, U + 1), along(low, U + 1)
    K = np.linspace(A[-1], B[-1], nv + 1)
    u, v = np.linspace(0, 1, U + 1)[:, None, None], np.linspace(0, 1, nv + 1)[None, :, None]
    P = ((1 - u) * E[None] + u * K[None] + (1 - v) * A[:, None] + v * B[:, None]
         - (1 - u) * (1 - v) * E[0] - (1 - u) * v * E[-1] - u * (1 - v) * K[0] - u * v * K[-1])
    t, steps = p.get("thick", 1.0), p["s"]
    keys = [k[0] for k in t] if isinstance(t, list) else []
    length = max(float(np.linalg.norm(np.diff(P[:, k], axis=0), axis=1).sum()) for k in range(nv + 1))
    D = sorted({0.0, length} | {k[0] for k in steps if k[0] < length} | {k for k in keys if 1.5 < k < length})
    G = np.stack([along(P[:, k], at=np.array(D)) for k in range(nv + 1)], 1)
    h = [0.04 if d == 0.0 else max(float(f.profile(t, np.array([d]))[0]) if isinstance(t, list) else t, 0.5) * 0.5 for d in D]
    for i in range(len(D) - 1):
        st = next((k for k in steps if (D[i] + D[i + 1]) / 2 < k[0]), steps[-1])
        role = st[2] if len(st) > 2 else p["role"]
        for j in range(nv):
            for sx in (1, -1):
                face(c, [(sx * h[a], *G[a, b]) for a, b in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))], role, st[1], [sx, 0, 0])
        for j, o in ((0, 1), (nv, -1)):
            side = G[i, j] - G[i, j + o]
            face(c, [(h[i], *G[i, j]), (-h[i], *G[i, j]), (-h[i + 1], *G[i + 1, j]), (h[i + 1], *G[i + 1, j])], role, st[1] + 0.4, [0, side[0], side[1]])


def tube(f, c, p):
    pts = f.spline(p["pts"], p.get("steps", 6)) if p.get("smooth", True) else np.array(p["pts"], float)
    t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    t = t / max(t[-1], 1e-9)
    r, flat, s, role = p["r"], p.get("flat", 1.0), p.get("s", 1), p["role"]
    sec = section("round", p.get("sides", 6))
    n = len(pts)
    rings, side = [], np.array([1.0, 0, 0])
    for k in range(n):
        d = pts[min(k + 1, n - 1)] - pts[max(k - 1, 0)]
        d = d / max(np.linalg.norm(d), 1e-9)
        e = side - d * (side @ d)
        if np.linalg.norm(e) < 1e-3:
            e = np.array([0, 1.0, 0]) - d * d[1]
        side = e / np.linalg.norm(e)
        up = np.cross(d, side)
        q = float(np.interp(t[k], [v[0] for v in r], [v[1] for v in r])) if isinstance(r, list) else r
        rings.append([pts[k] + side * a * q * flat + up * b * q for a, b in sec])

    def sh(k, out):
        if isinstance(s, list):
            return float(next((v[1] for v in s if (t[k] + t[k + 1]) / 2 < v[0]), s[-1][1]))
        if isinstance(s, dict) and s["k"] == "facet":       # the belly, the sides, the back of a limb
            o = out[1] / max(np.linalg.norm(out), 1e-9)
            return float(s["s"][0 if o < -0.5 else (2 if o > 0.5 else 1)])
        return float(s) if not isinstance(s, dict) else float(s["s"][0])
    for k in range(n - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(len(sec)):
            j = (i + 1) % len(sec)
            out = (a[i] + a[j] + b[i] + b[j]) / 4 - (pts[k] + pts[k + 1]) / 2
            face(c, [a[i], a[j], b[j], b[i]], role, sh(k, out), out)
    cap(c, rings[0], role, sh(0, pts[0] - pts[1]), pts[0] - pts[1])
    cap(c, rings[-1], role, sh(n - 2, pts[-1] - pts[-2]), pts[-1] - pts[-2])


def helix(f, c, p):
    f.op_helix(c, dict(p, sides=p.get("sides", 5)), lambda c2, q: tube(f, c2, dict(q, steps=1)))


def limbs(f, c, p):
    line, _, _ = f.bow_limb(p.get("t", 0.0), p)
    n = len(line)
    for sg in (1, -1):
        pts = np.array([[0.0, q[0], p["mid"] + sg * q[1]] for q in line])
        keep = sorted(set(range(0, n, 2)) | {n - 1})
        tube(f, c, dict(p, pts=pts[keep], smooth=False))
        for tip in p.get("tip", []):
            i0, i1 = int(tip["span"][0] * (n - 1)), int(math.ceil(tip["span"][1] * (n - 1)))
            rr = tip["r"] + 0.1
            tube(f, c, dict(pts=pts[i0:i1 + 1], smooth=False, role=tip["role"], s=tip.get("s", 1), flat=tip.get("flat", 1.0),
                            r=rr if i1 < n - 1 else [[0, rr], [0.7, rr * 0.8], [1, rr * 0.45]]))


def crystal(f, c, p):
    ax, ay = p.get("at", [0, 0])
    r, s, n = p["r"], p["s"], p.get("sides", 6)
    ang = [2 * math.pi * i / n + 0.3 for i in range(n)]
    rings = [[np.array([ax + k[1] * math.cos(a), ay + k[2] * math.sin(a), k[0]]) for a in ang] for k in r]
    for k in range(len(r) - 1):
        for i in range(n):
            j = (i + 1) % n
            q = [rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]]
            m = sum(q) / 4
            face(c, q, p["role"], s[(i + (0 if k == len(r) - 2 else 1)) % len(s)], m - np.array([ax, ay, m[2]]))


def board(f, c, p):
    """A shield's board: flat planks set round the arm, painted in texels, bound by a rim that follows the outline.
    Without `planks` it is a dished round of metal (dish)."""
    if "planks" not in p:
        return dish(f, c, p)
    g = c.g
    out = np.array(f.svg_path(p["path"]))
    a, b = np.meshgrid(c.X, c.Y, indexing="ij")
    d = f.dist_to(out, a, b, True)
    pl = p["planks"]
    cells = max(1, int(round(pl["w"] / g)))
    knots = np.array([(k + 0.5) * cells * g for k in range(-8, 8)])
    zk = p["z"] - p.get("curve", 0.0) * knots ** 2

    def zat(x):
        return float(np.interp(x, knots, zk))
    col = np.round(a / g).astype(int)
    pi = np.floor(col / cells + 0.5).astype(int)
    seam = np.mod(col + cells // 2, cells) == 0
    streak = f.hash01(col, np.floor(b / 13.0 + f.hash01(col) * 5).astype(int)) < 0.16

    def ink(role, s):
        return c.mat(role, s)
    back = np.where(seam, ink(pl["role"], pl["s"][2]), np.where(streak, ink(pl["role"], 1.5),
                    np.where(pi % 2 == 0, ink(pl["role"], pl["s"][0]), ink(pl["role"], pl["s"][1]))))
    s = float(p.get("s", 1))
    front = np.where(f.hash01(pi, np.floor(b / 17.0).astype(int)) < 0.3, ink(p["role"], s + 0.2), ink(p["role"], s))
    front = np.where(seam, ink(p["role"], s + 0.55), front)
    if p.get("border"):
        e = p["border"]
        front = np.where((d > e["from"]) & (d <= e["from"] + e["w"]), ink(e["role"], e.get("s", 1)), front)
    for t in p.get("paint", []):
        lay = np.zeros(a.shape, bool)
        for d2 in (t["path"] if isinstance(t["path"], list) else [t["path"]]):
            q = f.svg_path(d2)
            for sx in ((1, -1) if t.get("mirror") else (1,)):
                lay |= (f.dist_to(q, sx * a, b) <= t["line"] * 0.5) if t.get("line") else f.inside(q, sx * a, b)
        if "inset" in t:
            lay &= d > t["inset"]
        ts = t.get("s", 1)
        front = np.where(lay, np.where(seam, ink(t["role"], ts + 0.5), ink(t["role"], ts)), front)
    keep = f.inside(out, a, b) & (d > 1.1)         # no corner of a texel comes through the rim
    for grid, off, o in ((front, p["thick"], 1), (back, 0.0, -1)):
        key = np.where(keep, grid, 0)
        done = np.zeros(key.shape, bool)
        for i, j in np.argwhere(key != 0):
            if done[i, j]:
                continue
            k = key[i, j]
            w = h = 1
            while j + h < key.shape[1] and key[i, j + h] == k and not done[i, j + h]:
                h += 1
            while i + w < key.shape[0] and pi[i + w, j] == pi[i, j] and (key[i + w, j:j + h] == k).all() and not done[i + w, j:j + h].any():
                w += 1
            done[i:i + w, j:j + h] = True
            lap = g / 2 + 0.03                     # a hair over the neighbour: no sky through the seams
            x0, x1 = c.X[i] - lap, c.X[i + w - 1] + lap
            y0, y1 = c.Y[j] - lap, c.Y[j + h - 1] + lap
            za, zb = zat(x0) + off, zat(x1) + off
            c.facets.append((np.array([(x0, y0, za), (x1, y0, zb), (x1, y1, zb), (x0, y1, za)][::o]), int(k)))
    rim(f, c, p, out, zat)
    for q in p.get("rivets", []):
        for sx in ((1, -1) if abs(q["at"][0]) > 0.1 else (1,)):
            x = sx * q["at"][0]
            dome(c, x, q["at"][1], zat(x) + p["thick"] - 0.15, [(1.25, 0.0), (0.85, 0.75)], 6, q["role"], [q["s"]] * 3)
    if p.get("boss"):
        b = p["boss"]
        boss(c, b, zat(b["at"][0]) + p["thick"] - 0.2)


def dome(c, x, y, z, keys, n, role, s, inner=False):
    """A round of flat faces: `keys` (radius, height) from the foot to the top; `s` its shades lit, level, turned away."""
    rings = [[np.array([x + r * np.cos(2 * np.pi * (i + 0.5) / n), y + r * np.sin(2 * np.pi * (i + 0.5) / n), z + h])
              for i in range(n)] for r, h in keys]
    for A, B in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            mid = (A[i] + A[j]) / 2
            out = np.array([mid[0] - x, mid[1] - y, 0.0]) / max(keys[0][0], 1e-6)
            t = s[1] + (s[0] - s[1]) * max(out[1], 0) + (s[2] - s[1]) * max(-out[1], 0)
            out[2] = 0.6
            face(c, [A[i], A[j], B[j], B[i]], role, t, -out if inner else out)
    cap(c, rings[-1], role, s[0] if not inner else s[2], np.array([0, 0, -1.0 if inner else 1.0]))


def boss(c, b, z):
    r, h = b["r"], b["h"]
    dome(c, b["at"][0], b["at"][1], z, [(r * 1.18, 0.0), (r * 1.14, 0.7), (r * 0.94, 0.8), (r * 0.84, h * 0.55),
                                         (r * 0.56, h * 0.88), (r * 0.2, h)], 12, b["role"], b["s"])


def dish(f, c, p):
    """A round hollow shield of sheet metal: facets from rim to boss, raised ribs, room for the fist under the boss."""
    n, big = 16, float(np.abs(np.array(f.svg_path(p["path"]))).max())
    b, k = p["boss"], p.get("curve", 0.0)
    s = float(p.get("s", 1))
    radii = [big - 0.6, big * 0.72, b["r"] * 0.98]

    def zed(r):
        return p["z"] - k * r * r
    for off, sign in ((p["thick"], 1), (0.0, -1)):
        for r0, r1 in zip(radii, radii[1:]):
            for i in range(n):
                t0, t1 = 2 * np.pi * (i + 0.5) / n, 2 * np.pi * (i + 1.5) / n
                q = [np.array([r * np.cos(t), r * np.sin(t), zed(r) + off]) for r, t in ((r0, t0), (r0, t1), (r1, t1), (r1, t0))]
                lit = -0.35 * np.sin((t0 + t1) / 2) + (0.25 if r0 == radii[0] else 0.0)
                face(c, q, p["role"], max(s + lit + (0.6 if sign < 0 else 0.0), 0), np.array([0, 0, float(sign)]))
    for t in p.get("ribs", []):
        for i in range(t["n"]):
            a = 2 * np.pi * i / t["n"]
            e, w = np.array([np.cos(a), np.sin(a), 0.0]), np.array([-np.sin(a), np.cos(a), 0.0])
            lo, hi = [np.array([0, 0, zed(x) + p["thick"] - 0.1]) + e * x for x in t["r"]]
            up = np.array([0, 0, t["up"] + 0.1])
            A = [lo - w * t["w"] * 0.5, lo + up * 0.8, lo + w * t["w"] * 0.5]
            B = [hi - w * t["w"] * 0.5, hi + up, hi + w * t["w"] * 0.5]
            for m, side in ((0, -w), (1, w)):
                face(c, [A[m], A[m + 1], B[m + 1], B[m]], t["role"], t["s"] + (0.0 if side[1] > -0.1 else 0.8), side + np.array([0, 0, 0.7]))
            face(c, B, t["role"], t["s"] + 0.6, e)
    rim(f, c, p, np.array(f.svg_path(p["path"])), lambda x: zed(big))
    boss(c, b, zed(b["r"]) + p["thick"] - 0.2)
    if b.get("hollow"):
        dome(c, 0, 0, zed(b["r"]), [(b["r"] * 0.99, 0.0), (b["r"] * 0.8, b["h"] * 0.6), (b["r"] * 0.45, b["h"] * 0.92)], 12, p["role"], [1.4, 1.7, 2.2], True)


def rim(f, c, p, q, zat):
    """The binding: a chamfered strip that follows the outline, smooth where texels would step."""
    r = p["rim"]
    if np.linalg.norm(q[0] - q[-1]) < 1e-6:
        q = q[:-1]
    keep = [0]
    for k in range(1, len(q)):
        if np.linalg.norm(q[k] - q[keep[-1]]) > 1.8 and np.linalg.norm(q[k] - q[0]) > 1.0:
            keep.append(k)
    q = q[keep]
    n = len(q)
    area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1])
    hw, hh = r["w"] * 0.5 + 0.15, p["thick"] * 0.5 + r.get("bead", 0.45)
    cy = p.get("cy", 0.0)
    sec = [(1, -.45), (1, .45), (.45, 1), (-.8, 1), (-1.25, .6), (-1.25, -.6), (-.8, -1), (.45, -1)]
    rings = []
    for k in range(n):
        e = q[(k + 1) % n] - q[k - 1]
        e = e / np.linalg.norm(e)
        o = np.array([e[1], -e[0]]) * (1 if area > 0 else -1)      # outward in the plane
        ring = []
        for u, v in sec:
            at = q[k] + o * hw * (u - 0.75)
            ring.append(np.array([at[0], at[1], zat(at[0]) + p["thick"] * 0.5 + v * hh]))
        rings.append(ring)
    s, lit = r.get("s", [0, 1, 2]), r.get("lit", 12)
    for k in range(n):
        A, B = rings[k], rings[(k + 1) % n]
        mid = (sum(A) + sum(B)) / 16
        base = s[0] if mid[1] > cy + lit else (s[2] if mid[1] < cy - lit else s[1])
        for i in range(8):
            j = (i + 1) % 8
            out = (A[i] + A[j] + B[i] + B[j]) / 4 - mid
            face(c, [A[i], A[j], B[j], B[i]], r["role"], max(base + (-0.2 if i == 1 else (0.5 if i in (4, 5, 6) else 0)), 0), out)


FACET_OPS.update({"loft": loft, "blade": blade, "plate": plate, "tube": tube, "helix": helix, "limbs": limbs,
                  "crystal": crystal, "board": board, "ball": ball, "box": box})

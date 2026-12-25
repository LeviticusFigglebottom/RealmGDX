"""Four-legged and winged monsters: make_species.quad's body, the monster's clips, and wings that fold.

A beast is a page of quad() proportions (see make_species.py) turned into a Kit, so the helpers of monster_kit work on
it. `two=True` takes the fore legs away and stands it on its hind legs (wyverns, great birds)."""
import copy
import math

import make_species as ms
from monster_kit import Kit, both, lerp, mix, r

ring = ms.ring


def rmat(ax, d):
    a = math.radians(d)
    c, s = math.cos(a), math.sin(a)
    return {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax]


def turn(*steps):
    """Euler degrees (Godot's order) of turns applied in the order given: turn(("y", 40), ("z", 70)) turns, then tilts."""
    m = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
    for ax, d in steps:
        q = rmat(ax, d)
        m = [[sum(q[i][k] * m[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    x = math.asin(max(-1, min(1, -m[1][2])))
    return [r(math.degrees(x), 2), r(math.degrees(math.atan2(m[0][2], m[2][2])), 2), r(math.degrees(math.atan2(m[1][0], m[1][1])), 2)]


def beast(P, two=False):
    P = dict(P)
    P.setdefault("coats", {"wild": {}})
    P["clips"], P["drop_clips"] = {}, []
    d = ms.quad(P)
    k = Kit(P["id"], P["doc"], P.get("texel", .5), P.get("size", 0))
    k.bones, k.legs, k.parts, k.paint = d["bones"], d["legs"], d["parts"], d["paint"]
    k.mats, k.colors, k.finish, k.coats, k.life = d["mats"], d["colors"], d["finish"], copy.deepcopy(d["coats"]), d["life"]
    k.look = P.get("look", {"rim": .3, "eye_shine": .5})
    k.base = d["clips"]
    fH, hH = P["fore"][2], P["hind"][2]
    k.two, k.P = two, P
    k.wing = None
    if two:
        k.legs = [q for q in k.legs if not q["name"].startswith("fore")]
        k.parts = [q for q in k.parts if not q["name"].startswith("fore")]
        k.paint = [q for q in k.paint if q.get("parts") != ["fore_*"]]
    k.u = (hH if two else fH) / 11.0
    k.geo = dict(fH=fH, hH=hH, body_y=P.get("body_y", fH * .98), tails=[b["name"] for b in k.bones if b["name"].startswith("tail")], u=k.u)
    for q in k.parts:                                     # a limb slopes into the body, it is not a post set against it
        if q["name"] in ("fore_l", "hind_l"):
            q["rings"][0]["w"], q["rings"][0]["h"] = r(q["rings"][0]["w"] * .62), r(q["rings"][0]["h"] * .62)
    k.mats.setdefault("tooth", {"kind": "matte", "color": "tooth"})
    k.mats.setdefault("claw", {"kind": "matte", "color": "claw"})
    k.mats.setdefault("horn", {"kind": "matte", "color": "horn"})
    k.mats.setdefault("maw", {"kind": "matte", "color": "maw"})
    for c, v in (("tooth", "#d9cfb0"), ("claw", "#2a231d"), ("horn", "#6b5d48"), ("maw", "#4a1c1a")):
        k.colors.setdefault(c, v)
    return k


def on_head(k, name, mat, pts, bone="head", mirror=None, **kw):
    """A tube in the head's own frame (x left, y up, z along the muzzle)."""
    kw["on"] = "head"
    if mirror is not None:
        kw["mirror"] = mirror
    return k.tube(name, mat, bone, pts, **kw)


def fangs(k, upper=(), lower=()):
    """(x, y, z, length, radius) in the head's frame, both sides."""
    for i, (x, y, z, n, w) in enumerate(upper):
        on_head(k, "fang%d_l" % i, "tooth", [[x, y, z, w, w], [x, y - n * .6, z + n * .05, w * .7, w * .7], [x, y - n, z - n * .1, .04, .04]])
    for i, (x, y, z, n, w) in enumerate(lower):
        on_head(k, "lfang%d_l" % i, "tooth", [[x, y, z, w, w], [x * 1.05, y + n * .6, z + n * .05, w * .7, w * .7], [x * 1.05, y + n, z, .04, .04]], bone="jaw")


def claws(k, n=3, length=1.2, w=.3, feet=("fore", "hind")):
    """Claws on every paw."""
    for f in feet:
        leg = next((q for q in k.legs if q["name"] == f + "_l"), None)
        if leg is None:
            continue
        x, y, z = leg["joints"][-1]
        pw, ph, pl = k.P.get("paw", (1, 1, 3))
        for i in range(n):
            cx = x + pw * (-.62 + 1.24 * i / max(1, n - 1))
            k.tube("%sclaw%d_l" % (f, i), "claw", "%s_l3" % f, [[cx, ph * .55, z + pl * .48, w, w], [cx, ph * .5, z + pl * .55 + length * .5, w * .75, w * .75], [cx, .08, z + pl * .55 + length, .05, .05]])


def ridge(k, name, mat, pts, n, h=(1.0, 2.0), w=.35, lean=.5):
    """A row of plates or spines along the back through pts [(y, z, bone)], tallest in the middle."""
    seg = [math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1)]
    total = sum(seg)
    for i in range(n):
        d = total * (i + .5) / n
        j = 0
        while j < len(seg) - 1 and d > seg[j]:
            d -= seg[j]
            j += 1
        t = d / seg[j]
        y, z = lerp(pts[j][0], pts[j + 1][0], t), lerp(pts[j][1], pts[j + 1][1], t)
        q = math.sin(math.pi * (i + .5) / n)
        hh = lerp(h[0], h[1], q)
        k.tube("%s%d" % (name, i), mat, pts[j][2] if t < .5 else pts[j + 1][2], [[0, y - .4, z, w, hh * .48], [0, y + hh * .5, z - hh * lean * .4, w * .7, hh * .3], [0, y + hh, z - hh * lean, .05, .05]], up=[0, 0, 1])


def topline(k, upto=99):
    """The line of its back, nape to tail tip, from its own proportions: [(y, z, bone)] for ridge()."""
    P = k.P
    (y0, z0), (y1, z1), rows = P["neck"]
    a = math.atan2(y1 - y0, z1 - z0)
    n = math.hypot(y1 - y0, z1 - z0)
    out = []
    for f, v, _, h in sorted(rows, reverse=True):
        if f <= 0:
            continue
        s, v = f * n, v + h
        out.append((y0 + math.sin(a) * s + math.cos(a) * v, z0 + math.cos(a) * s - math.sin(a) * v, "neck1" if f < .5 else "neck2"))
    fz, hz = P["fore"][1], P["hind"][1]
    if k.two:
        fz = P["fore"][1]
    for s, v, _, h in sorted(P["torso"], reverse=True):
        if s < out[-1][1] - 1.0:
            out.append((v + h, s, "hind" if s < hz + (fz - hz) * .3 else ("chest" if s > fz - (fz - hz) * .3 else "body")))
    for i, (y, z, _, h) in enumerate(P["tail"][:-1]):
        if z < out[-1][1]:
            out.append((y + h, z, "tail%d" % min(i, len(P["tail"]) - 2)))
    y, z = P["tail"][-1][:2]
    out.append((y, z, "tail%d" % (len(P["tail"]) - 2)))
    return out[:upto]


def wings(k, at, arm, fore, fingers, hip, kind="skin", parent="chest", mat="membrane", bone_mat="coat", thick=.6, body="body", fold=None, feathers=None):
    """A pair of wings, drawn spread flat and folded by their joints. `at` the shoulder, `arm` and `fore` the lengths of
    the two arm bones, `fingers` four lengths fanned from the wrist, `hip` (x, y, z) where the web meets the flank.
    `kind` skin (a web between the fingers, scalloped) or feather. `fold` which way, folded, the upper arm, the forearm
    and the quills point: 0 up, 90 back, 180 down."""
    ax, ay, az = at
    E = [ax + arm * .96, ay + arm * .10, az - arm * .25]
    W = [E[0] + fore * .93, E[1] + fore * .10, E[2] + fore * .33]
    head = [6, 36, 66, 96] if kind == "skin" else [18, 42, 66, 90]
    k.bone("wing0_l", at, parent, True)
    k.bone("wing1_l", E, "wing0_l", True)
    if kind != "skin":                                    # the inner feathers swing on their own as the wing shuts
        k.bone("wingq1_l", [(E[q] + W[q]) / 2 for q in range(3)], "wing1_l", True)
        k.bone("wingq0_l", [(E[q] + at[q]) / 2 for q in range(3)], "wing0_l", True)
    tips = []
    for i, n in enumerate(fingers):
        k.bone("wing2%s_l" % "abcd"[i], W, "wing1_l", True)
        a = math.radians(head[i])
        tips.append([W[0] + math.cos(a) * n, W[1] - .03 * n, W[2] - math.sin(a) * n])
    t = thick
    k.tube("wingarm_l", bone_mat, "wing0_l", [[ax - t, ay, az, t * 1.7, t * 1.5], [ax + arm * .4, lerp(ay, E[1], .4), lerp(az, E[2], .4), t * 1.35, t * 1.2], [E[0], E[1], E[2], t * 1.05, t]], up=[0, 1, 0])
    k.tube("wingfore_l", bone_mat, "wing1_l", [[E[0] - t * .5, E[1], E[2], t * 1.1, t], [lerp(E[0], W[0], .5), lerp(E[1], W[1], .5), lerp(E[2], W[2], .5), t * .9, t * .85], [W[0], W[1], W[2], t * .8, t * .75]], up=[0, 1, 0])
    if kind == "skin":
        k.tube("wingthumb_l", "claw", "wing1_l", [[W[0], W[1] + t * .4, W[2] + t * .4, t * .45, t * .45], [W[0] + t * .4, W[1] + t * .9, W[2] + t * 1.8, t * .35, t * .35], [W[0] + t * .6, W[1] + t * .5, W[2] + t * 3.0, .06, .06]])
        rows, bones = [], []
        mid = [(ax + hip[0]) / 2, (ay + hip[1]) / 2, (az + hip[2]) / 2]
        rows.append([mid[0], mid[1], mid[2], abs(az - hip[2]) / 2, .06])
        bones.append(body)
        for i in (3, 2, 1, 0):
            c = [(W[j] + tips[i][j]) / 2 for j in range(3)]
            rows.append(c + [fingers[i] / 2, .06])
            bones.append("wing2%s_l" % "abcd"[i])
        k.tube("web_l", mat, None, rows, bones=bones, up=[0, 1, 0], two_sided=True, caps=[False, False])
        for i, n in enumerate(fingers):
            k.tube("wingbone%s_l" % "abcd"[i], bone_mat, "wing2%s_l" % "abcd"[i], [W + [t * .55, t * .55], [(W[j] + tips[i][j]) / 2 for j in range(3)] + [t * .38, t * .38], tips[i] + [.08, .08]], up=[0, 1, 0])
        for a, b in ((tips[0], tips[1]), (tips[1], tips[2]), (tips[2], tips[3]), (tips[3], list(hip))):
            g = math.dist(a, b)
            m = [(a[j] + b[j]) / 2 for j in range(3)]
            out = math.atan2(-(m[2] - W[2]), m[0] - W[0])
            for sx in (1, -1):
                k.cut(["web_*"], ball={"at": [r(sx * (m[0] + math.cos(out) * g * .16)), r(m[1]), r(m[2] - math.sin(out) * g * .16)], "r": [r(g * .40), 99, r(g * .40)]})
    else:
        fk = dict(dict(w=1.15, prim="feather", sec="feather", cov="covert"), **(feathers or {}))
        fw = fk["w"] * fore * .115

        def feather(name, m, bone, base, deg, n, w, lift):
            a = math.radians(deg)
            dx, dz = math.cos(a), -math.sin(a)
            k.tube(name, m, bone, [[base[0], base[1] + lift, base[2], w * .7, .07], [base[0] + dx * n * .55, base[1] + lift - .02 * n, base[2] + dz * n * .55, w, .06], [base[0] + dx * n * .9, base[1] + lift - .05 * n, base[2] + dz * n * .9, w * .72, .05], [base[0] + dx * n, base[1] + lift - .06 * n, base[2] + dz * n, w * .2, .04]],
                   up=[0, 1, 0], two_sided=False)
        j = 0
        for i, n in enumerate(fingers):
            for q in (0, 1):
                deg = head[i] + q * 12
                feather("prim%d_l" % j, fk["prim"], "wing2%s_l" % "abcd"[i], W, deg, n * (1.0 - .06 * q), fw, -.05 * j)
                j += 1
        for i in range(5):
            f = (i + .4) / 5
            base = [lerp(W[q], E[q], f) for q in range(3)]
            feather("sec%d_l" % i, fk["sec"], "wingq1_l", base, 92 + i * 2, fingers[3] * (.92 - .05 * i), fw * 1.12, -.05 * (i + 8))
        for i in range(3):
            f = (i + .4) / 3
            base = [lerp(E[q], at[q], f) for q in range(3)]
            feather("tert%d_l" % i, fk["sec"], "wingq0_l", base, 98 + i * 3, fingers[3] * (.68 - .09 * i), fw * 1.15, -.05 * (i + 13))
        for nm, b, p, q, n in (("cov0_l", "wingq1_l", E, W, fingers[3] * .42), ("cov1_l", "wingq0_l", at, E, fingers[3] * .36)):
            k.tube(nm, fk["cov"], b, [[p[0], p[1] + .28, p[2] - n * .42, n * .5, .16], [q[0], q[1] + .28, q[2] - n * .38, n * .44, .14]], up=[0, 1, 0])
        k.tint("feather_deep", .8, ["prim*", "sec*", "tert*"], spots={"scale": r(fw * .8), "min": .60, "seed": 3, "stretch": [1, 1, .3]})
        k.tint("feather_deep", .6, ["cov0_*", "cov1_*"], spots={"scale": r(fw * .9), "max": .22, "min": -1, "kind": "cells", "seed": 5})
    hu, hf, ht = fold or ((55, -35, 118) if kind == "skin" else (78, -62, 100))
    fo = {"wing0_l": turn(("y", hu - 14), ("z", 70 if kind == "skin" else 76)), "wing1_l": [0, hf - hu + 33, 0]}
    for i in range(4):
        fo["wing2%s_l" % "abcd"[i]] = [0, r(ht + i * (11 if kind == "skin" else 4) - hf - head[i] - 19, 1), 0]
    if kind != "skin":
        fo["wingq1_l"], fo["wingq0_l"] = [0, r(ht + 8 - 96 - hf - 19, 1), 0], [0, r(ht + 14 - 101 - hu + 14, 1), 0]
    pose = lambda tilt, back, curl: dict({"wing0_l": turn(("y", back), ("z", tilt)), "wing1_l": [0, -curl, 0]}, **{"wing2%s_l" % "abcd"[i]: [0, r(curl * .5), 0] for i in range(4)})   # noqa: E731
    k.wing = {"fold": pair(fo), "show": pair(pose(42, 4, 16)), "up": pair(pose(58, 0, 10)), "down": pair(pose(-12, 6, 4)), "flat": pair(pose(8, 0, 2)), "limp": pair(pose(88, 22, 26))}
    return k


def pair(pose):
    """A pose of the left side written for both."""
    return both({(n[:-1] + "*" if n.endswith("_l") else n): v for n, v in pose.items()})


def _bite(k, u):
    w = {"body": [-3, 0, 0, 0, -1.2 * u, -2.2 * u], "chest": [4, 0, 0], "neck1": [-24, 0, 0], "neck2": [-8, 0, 0], "head": [12, 0, 0], "jaw": [34, 0, 0]}
    h = {"body": [4, 0, 0, 0, -.6 * u, 2.6 * u], "chest": [4, 0, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [-12, 0, 0], "jaw": [5, 0, 0]}
    return w, {}, h, {"fore_l": [0, 0, 2.6 * u], "fore_r": [0, 0, 1.6 * u], "hind_l": [0, 0, .8 * u]}, .5, .3


def _pounce(k, u):
    w = {"body": [-8, 0, 0, 0, -3.6 * u, -3.0 * u], "chest": [10, 0, 0], "hind": [-10, 0, 0], "neck1": [26, 0, 0], "neck2": [8, 0, 0], "head": [-28, 0, 0], "jaw": [30, 0, 0], "tail0": [36, 0, 0]}
    h = {"body": [-10, 0, 0, 0, 2.0 * u, 2.4 * u], "hind": [-8, 0, 0], "neck1": [8, 0, 0], "head": [-2, 0, 0], "jaw": [40, 0, 0], "tail0": [30, 0, 0]}
    return w, {"fore_l": [.5 * u, 0, 1.6 * u], "fore_r": [-.5 * u, 0, 1.6 * u], "hind_l": [.4 * u, 0, .5 * u], "hind_r": [-.4 * u, 0, -.4 * u]}, h, {"fore_l": [0, 4.2 * u, 6.2 * u, 20], "fore_r": [0, 3.6 * u, 5.4 * u, 20], "hind_l": [0, .6 * u, -4.4 * u, 45], "hind_r": [0, .5 * u, -4.0 * u, 45]}, .6, .36


def _swipe(k, u):
    w = {"body": [-13, -6, 8, 0, .6 * u, -1.4 * u], "chest": [-6, -16, 0], "neck1": [-6, 10, 0], "head": [2, 8, 0], "jaw": [28, 0, 0]}
    h = {"body": [4, 8, -6, 0, -.6 * u, 1.8 * u], "chest": [4, 18, 0], "neck1": [8, -8, 0], "head": [-6, -6, 0], "jaw": [16, 0, 0]}
    return w, {"fore_r": [-2.2 * u, 8.0 * u, 1.2 * u, 30], "fore_l": [0, 0, .8 * u]}, h, {"fore_r": [2.8 * u, 2.2 * u, 6.0 * u, 10], "fore_l": [0, 0, -.6 * u]}, .55, .32


def _slam(k, u):
    w = {"body": [-46, 0, 0, 0, 3.6 * u, -3.4 * u], "chest": [-6, 0, 0], "neck1": [18, 0, 0], "neck2": [10, 0, 0], "head": [14, 0, 0], "jaw": [36, 0, 0]}
    h = {"body": [7, 0, 0, 0, -1.8 * u, 1.6 * u], "chest": [4, 0, 0], "neck1": [18, 0, 0], "head": [-10, 0, 0], "jaw": [14, 0, 0]}
    return w, {"fore_l": [.8 * u, 13.0 * u, -.6 * u, 40], "fore_r": [-.8 * u, 12.0 * u, .4 * u, 40], "hind_l": [.4 * u, 0, 0], "hind_r": [-.4 * u, 0, 0]}, h, {"fore_l": [.5 * u, 0, 3.4 * u], "fore_r": [-.5 * u, 0, 3.0 * u]}, .8, .38


def _gore(k, u):
    w = {"body": [6, 0, 0, 0, -1.4 * u, -2.6 * u], "chest": [8, 0, 0], "neck1": [20, 0, 0], "neck2": [8, 0, 0], "head": [12, 0, 0], "tail0": [40, 0, 0]}
    h = {"body": [-6, 0, 0, 0, .4 * u, 3.2 * u], "neck1": [-20, 0, 0], "neck2": [-10, 0, 0], "head": [-26, 0, 0], "jaw": [14, 0, 0], "tail0": [50, 0, 0]}
    return w, {"fore_r": [0, 1.6 * u, -3.0 * u, 50], "hind_l": [0, 0, 1.2 * u]}, h, {"fore_l": [0, 1.0 * u, 3.2 * u], "fore_r": [0, 0, 3.0 * u], "hind_l": [0, 0, -1.0 * u]}, .65, .34


def _breath(k, u):
    w = {"body": [-6, 0, 0, 0, .4 * u, -2.0 * u], "chest": [-8, 0, 0], "neck1": [-34, 0, 0], "neck2": [-22, 0, 0], "head": [40, 0, 0], "jaw": [6, 0, 0]}
    h = {"body": [3, 0, 0, 0, -1.0 * u, 1.4 * u], "chest": [4, 0, 0], "neck1": [20, 0, 0], "neck2": [14, 0, 0], "head": [-24, 0, 0], "jaw": [44, 0, 0]}
    return w, {}, h, {"fore_l": [0, 0, 1.4 * u]}, .9, .55


def _sting(k, u):
    t = k.geo["tails"]
    w = dict({"body": [8, 0, 0, 0, -1.4 * u, -.6 * u], "neck1": [-10, 0, 0], "head": [2, 0, 0], "jaw": [24, 0, 0]}, **{n: [r(150 / len(t)), 0, 0] for n in t})
    h = dict({"body": [18, 0, 0, 0, -1.8 * u, 1.4 * u], "neck1": [6, 14, 0], "jaw": [30, 0, 0]}, **{n: [r((232 if i < len(t) / 2 else 176) / len(t)), 0, 0] for i, n in enumerate(t)})
    return w, {}, h, {}, .7, .3


def _stoop(k, u):
    w = {"body": [-10, 0, 0, 0, -2.2 * u, -1.6 * u], "neck1": [-14, 0, 0], "head": [10, 0, 0], "jaw": [28, 0, 0]}
    h = {"body": [-34, 0, 0, 0, 2.4 * u, 2.2 * u], "neck1": [26, 0, 0], "head": [10, 0, 0], "jaw": [36, 0, 0]}
    return w, {}, h, {"hind_l": [.5 * u, 5.0 * u, 7.5 * u, -50], "hind_r": [-.5 * u, 4.2 * u, 6.5 * u, -50]}, .6, .36


def _tail(k, u):
    """The whole of it turned aside, then the tail brought round flat along the ground."""
    t = k.geo["tails"]
    w = dict({"body": [0, -16, 0], "neck1": [0, 20, 0], "head": [-4, 10, 0], "jaw": [22, 0, 0]}, **{n: [0, r(74 / len(t)), 0] for n in t})
    h = dict({"body": [0, 30, 0, 0, 0, .8 * u], "neck1": [0, -26, 0], "head": [-4, -8, 0], "jaw": [30, 0, 0]}, **{n: [0, r(-150 / len(t)), 0] for n in t})
    return w, {}, h, {}, .65, .36


ATT = {"tail": _tail, "bite": _bite, "pounce": _pounce, "swipe": _swipe, "slam": _slam, "gore": _gore, "breath": _breath, "sting": _sting, "stoop": _stoop}


def beast_clips(k, attacks=("bite", "swipe"), rest="lie", notice="roar", walk=None, run=None, fly=False, rest_curl=1.0):
    u, B, g = k.u, k.base, k.geo
    fold = k.wing["fold"] if k.wing else {}
    names = {b["name"] for b in k.bones} | {b["name"][:-2] + "_r" for b in k.bones if b.get("mirror")}
    legs = {q["name"] for q in k.legs} | {q["name"][:-2] + "_r" for q in k.legs}

    def wear(c, extra=None, by=None):
        """A clip with the wings held so (folded, unless told)."""
        c = copy.deepcopy(c)
        hold = by if by is not None else fold
        for q in (c["keys"] if "keys" in c else [c]):
            q["pose"] = {n: v for n, v in mix(q.get("pose", {}), hold, extra or {}).items() if n in names}
            if "feet" in q:
                q["feet"] = {n: v for n, v in q["feet"].items() if n in legs}
        if "osc" in c:
            c["osc"] = [o for o in c["osc"] if "bones" in o or o["bone"] in names]
        return c
    k.clips["stand"] = wear(B["stand"])
    k.clips["stand"]["osc"] = k.clips["stand"]["osc"] + [{"bone": "head", "ch": "ry", "amp": 5, "at": .3}]
    w = wear(B["walk"], walk)
    ru = wear(B["run"], run)
    if k.two:                                             # on two legs the stride is a walker's
        for c, st, du, li in ((w, 1.5, .6, .20), (ru, 2.9, .38, .32)):
            c["stride"] = r(g["hH"] / 16 * st, 2)
            c["legs"] = {"duty": du, "lift": r(g["hH"] * li), "tuck": 40, "contact": {"hind_l": 0, "hind_r": .5}}
            c["osc"] = [{"bone": "body", "ch": "y", "amp": r(.35 * u), "k": 2, "at": .2}, {"bone": "body", "ch": "rz", "amp": 4, "at": .25}, {"bone": "body", "ch": "ry", "amp": 4}, {"bone": "neck1", "ch": "rx", "amp": 6, "k": 2, "at": .1},
                        {"bone": "head", "ch": "rx", "amp": -6, "k": 2, "at": .1}, {"bones": g["tails"], "ch": "ry", "amp": 6, "at": .3}]
    k.clips["walk"], k.clips["run"] = w, ru
    show = k.wing["show"] if k.wing else {}
    a = {"neck1": [-16, 0, 0], "neck2": [-8, 0, 0], "head": [10, 0, 0], "jaw": [8, 0, 0], "body": [-3, 0, 0]}
    b = {"neck1": [8, 0, 0], "neck2": [4, 0, 0], "head": [-16, 0, 0], "jaw": [38, 0, 0], "body": [2, 0, 0, 0, -1.2 * u, .6 * u], "chest": [5, 0, 0]}
    if notice == "howl":
        b = {"neck1": [-22, 0, 0], "neck2": [-16, 0, 0], "head": [-34, 0, 0], "jaw": [22, 0, 0], "chest": [-5, 0, 0]}
    k.once("notice", [(0, fold), (.28, mix(a, fold)), (.52, mix(b, show if k.wing else {})), (.82, mix(b, {"head": [0, 8, 0]}, show if k.wing else {})), (1, fold)], 1.1)
    for i, n in enumerate(attacks):
        wi, wf, h, hf, rs, ss = ATT[n](k, u)
        wa, wb = fold, fold
        if k.wing and n in ("stoop", "slam", "breath", "sting", "pounce"):
            wa, wb = k.wing["up"], (k.wing["down"] if n in ("stoop", "slam", "pounce") else k.wing["show"])
        wf, hf = [{q: [r(v, 2) for v in f] for q, f in ft.items() if q in legs} for ft in (wf, hf)]
        k.attack(i + 1, mix(wi, wa), wf, mix(h, wb), hf, rs, ss)
        for c in ("rear", "strike"):                     # a wound-up wing is not over-turned
            for q in k.clips[c + ("" if i == 0 else "2")]["keys"]:
                if k.wing and "pose" in q:
                    q["pose"].update({n2: v for n2, v in (wa if (c == "rear" or q["t"] == 0) else wb).items()} if q["t"] < 1 or c == "rear" else {})
    for n in ("", "2"):                                   # and folds again when the blow is spent
        c = k.clips.get("strike" + n)
        if c:
            c["keys"][-1]["pose"] = dict(fold)
            k.clips["rear" + n]["keys"][0]["pose"] = dict(fold)
    k.once("hurt", [(0, fold), (.35, mix({"body": [0, 0, 8, 0, -1.4 * u, -1.6 * u], "chest": [7, 0, 0], "neck1": [18, 18, 0], "head": [8, 14, 14], "jaw": [24, 0, 0]}, fold)), (1, fold)], .34)
    k.clips["dead"] = wear(B["dead"])
    if k.wing:                                            # a wing under it, a wing over
        for q in k.clips["dead"]["keys"][1:]:
            q["pose"].update({n: v for n, v in k.wing["limp"].items() if n.endswith("_l")})
    if k.two:
        for q in k.clips["dead"]["keys"]:
            q["feet"] = {n: v for n, v in q.get("feet", {}).items() if n.startswith("hind")}
    lie = k.P["lie_h"]
    c = rest_curl
    pose = {"body": [0, 0, 0, 0, r(-g["body_y"] + lie), 0], "chest": [2, 8 * c, 0], "neck1": [16, 24 * c, 0], "neck2": [8, 22 * c, 0], "head": [-10, 12 * c, 0], "tail0": [-4, -12 * c, 0]}
    for n in g["tails"][1:]:
        pose[n] = [0, r(-60 * c / len(g["tails"])), 0]
    fH, hH = g["fH"], g["hH"]
    k.clips["rest"] = {"cycle_s": 5.0, "pose": mix(pose, fold), "feet": {n: v for n, v in {"fore_l": [r(.4 * u), 0, r(fH * .34)], "fore_r": [r(-.4 * u), 0, r(fH * .28)], "hind_l": [r(1.0 * u), 0, r(hH * .16)], "hind_r": [r(-1.0 * u), 0, r(hH * .2)]}.items() if n in legs},
                       "osc": [{"bone": "chest", "ch": "rx", "amp": 1.4}, {"bone": "neck1", "ch": "rx", "amp": 1.6, "at": .1}]}
    f = wear(B["graze"])
    f["osc"] = [{"bone": "head", "ch": "rx", "amp": 8, "k": 3}, {"bone": "jaw", "ch": "rx", "amp": 9, "k": 5}, {"bone": "neck2", "ch": "ry", "amp": 7, "k": 2}, {"bone": "chest", "ch": "ry", "amp": 2}]
    if k.two:
        f["pose"] = mix(f["pose"], {"body": [18, 0, 0]})
    k.clips["feed"] = f
    if fly and k.wing:
        flap = {"wing0_l": 34, "wing1_l": 10}
        o = [{"bone": n, "ch": "rz", "amp": v, "at": .0 if n == "wing0_l" else .12} for n, v in flap.items()] + [{"bone": n[:-1] + "r", "ch": "rz", "amp": -v, "at": .0 if n == "wing0_l" else .12} for n, v in flap.items()]
        for q in "abcd":
            o += [{"bone": "wing2%s_l" % q, "ch": "rz", "amp": 9, "at": .22}, {"bone": "wing2%s_r" % q, "ch": "rz", "amp": -9, "at": .22}]
        feet = {n: [0, r(3.0 * u), r((-3.0 if n.startswith("hind") else 1.0) * u), 30] for n in sorted(legs)}
        k.clips["fly"] = {"cycle_s": r(.5 + .06 * k.u ** 1.2, 2), "attach": 1, "pose": mix({"body": [4, 0, 0], "neck1": [18, 0, 0], "neck2": [6, 0, 0], "head": [-10, 0, 0], "tail0": [14, 0, 0]}, k.wing["flat"]),
                          "osc": o + [{"bone": "body", "ch": "y", "amp": r(-1.1 * u), "at": .2}, {"bones": g["tails"], "ch": "rx", "amp": 4, "at": .4}], "feet": {n: v[:3] for n, v in feet.items()}}
    return k

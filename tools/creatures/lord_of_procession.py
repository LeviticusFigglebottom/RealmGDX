"""The last procession: a dead king on his bier and the four who carry him, one body (docs/prod/creatures/BOSSES.md).

He never stands. The king is the barrow king's own figure with a longer blade, the bearers are draugar; each is made by his own
maker and put in here (`graft`), and is posed by it too: a moment says what the king does in his own frame, how the bier hangs,
and what each bearer does (`Train`). The bearers walk on true legs, the king's legs are only joints. Lengths are voxels (16 = 1 m)."""
import copy

from lord_kit import *                                                  # noqa: F401,F403
import monsters_dead
import monsters_lords

SPECIES = {}
DECK = 22.6                                                             # the top of the boards he lies on
POLE_X, POLE_Y = 6.6, 23.0
SEAT = np.array([0.0, DECK + 2.0 - 17.9, 3.0])                          # from where the king's maker draws him to where he sits
MEN = {"a": (9.6, 16.0), "b": (-9.6, 16.0), "c": (9.6, -17.0), "d": (-9.6, -17.0)}      # before on his left and right, behind on his left and right
KING = {"body": "king"}                                                 # his hips; `body` is the whole train
BLADE = 1.34


def _both_sides(q, side):
    """A piece made for both sides as two: this is the other one (as lord_kit.one_hand has it)."""
    q = copy.deepcopy(q)
    q.pop("mirror", None)
    if side > 0:
        return q
    q["name"] = pm.other(q["name"]) if pm.other(q["name"]) != q["name"] else q["name"] + "_r"
    for f in ("bone",):
        if q.get(f):
            q[f] = pm.other(q[f])
    if q.get("bones"):
        q["bones"] = [pm.other(b) for b in q["bones"]]
    for t in q.get("tube", []):
        t[0] = r(-t[0])
    if "up" in q:
        q["up"] = [-q["up"][0]] + list(q["up"][1:])
    for t in q.get("rings", []):
        if "x" in t:
            t["x"] = r(-t["x"])
        if "bone" in t:
            t["bone"] = pm.other(t["bone"])
    if "at" in q:
        q["at"][0] = r(-q["at"][0])
    if "rot" in q:
        q["rot"] = [q["rot"][0], -q["rot"][1], -q["rot"][2]]
    return q


def graft(k, sub, tag, off, under, legs="true", names=None, mats=""):
    """Another body into this one, its bones and pieces called `tag` + their name, set `off` by so much, hung on `under`."""
    names = names or {}
    nm = lambda n: names.get(n, tag + n)                               # noqa: E731
    off = np.array(off, float)
    for b in sub.bones:
        for s in ((1, -1) if b.get("mirror") else (1,)):
            n, p = b["name"] if s > 0 else pm.other(b["name"]), b.get("parent", "")
            p = p if s > 0 else pm.other(p)
            k.bone(nm(n), np.array(b["at"]) * [s, 1, 1] + off, nm(p) if p else under)
    for g in sub.legs:
        for s in ((1, -1) if g.get("mirror") else (1,)):
            n = g["name"] if s > 0 else pm.other(g["name"])
            j = [np.array(q) * [s, 1, 1] + off for q in g["joints"]]
            if legs == "true":
                k.leg(nm(n), nm(g["parent"]), [list(q) for q in j], g["bend"], g.get("glide", .1), mirror=False)
            else:
                p = nm(g["parent"])
                for i in range(len(j) - 1):
                    k.bone("%s%d" % (nm(n), i), j[i], p)
                    p = "%s%d" % (nm(n), i)
    for q0 in sub.parts:
        for s in ((1, -1) if q0.get("mirror") else (1,)):
            q = _both_sides(q0, s)
            q["name"] = tag + q["name"]
            q["lopsided"] = True
            q["mat"] = mats + q["mat"]
            if q.get("bone"):
                q["bone"] = nm(q["bone"])
            if q.get("bones"):
                q["bones"] = [nm(b) for b in q["bones"]]
            for t in q.get("rings", []):
                if "bone" in t:
                    t["bone"] = nm(t["bone"])
            if "on" in q:
                q["on"] = tag + q["on"]
            else:
                q["at"] = [r(a + b) for a, b in zip(q.get("at", [0, 0, 0]), off)]
            k.parts.append(q)
    for o in sub.paint:
        for q in _shifted(o, off):
            if "parts" in q:
                q["parts"] = [tag + p for p in q["parts"]]
            else:
                q["parts"] = [tag + "*"]
            if "color" in q:
                q["color"] = mats + q["color"]
            k.paint.append(q)
    for m, v in sub.mats.items():
        k.mats[mats + m] = {"kind": v["kind"], "color": mats + v["color"]}
    for m, v in sub.finish.items():
        if m != "all":
            k.finish[mats + m] = v
    k.colors.update({mats + c: v for c, v in sub.colors.items()})


def _shifted(o, off):
    """An operation of the painter for a body that stands elsewhere. What is measured along a piece stays."""
    o = copy.deepcopy(o)
    if o.get("space") == "part" or o.get("mode") == "fringe":
        return [o]
    for i, a in enumerate("xyz"):
        if a in o:
            o[a] = [r(v + off[i]) if abs(v) < 90 else v for v in o[a]]
    if "ball" in o:
        o["ball"] = dict(o["ball"], at=[r(a + b) for a, b in zip(o["ball"]["at"], off)])
    if "ax" not in o or abs(off[0]) < .01:
        return [o]
    lo, hi = o.pop("ax")
    have = o.get("x", [-999, 999])
    spans = [(-hi, hi)] if lo <= 0 else [(lo, hi), (-hi, -lo)]
    out = []
    for a, b in spans:
        w = [max(have[0], a + off[0]), min(have[1], b + off[0])]
        if w[0] < w[1]:
            out.append(dict(copy.deepcopy(o), x=[r(v) for v in w]))
    return out


def _king():
    """The king's own figure: his blade longer, for he strikes from a seat, and what would hang through the boards taken off."""
    made = monsters_lords._barrow_clips
    monsters_lords._barrow_clips = lambda k: None
    try:
        q = monsters_lords.boss_barrow_king()
    finally:
        monsters_lords._barrow_clips = made
    q.parts = [p for p in q.parts if p["name"] not in ("scale_skirt1", "scale_skirt2", "scale_skirt3")]
    z0 = next(p for p in q.parts if p["name"] == "blade")["tube"][0][2]
    for p in q.parts:
        if p["name"] == "blade" or p["name"].startswith("runeline"):
            for t in p["tube"]:
                t[2] = r(z0 + (t[2] - z0) * BLADE)
                t[4] = r(t[4] * 1.12)
    return q


WEAR = {"a": ("helm*", "beard", "belt*", "cloak*"), "b": ("hair", "beard", "icicle*", "belt*"), "c": ("hair", "belt*", "icicle*"), "d": ("helm*", "beard", "belt*")}
LOOSE = ("axe_*", "sword_*", "shield*", "crown*", "helm*", "hair", "beard", "icicle*", "belt*", "cloak*")


def _bearer(c):
    import fnmatch
    q = monsters_dead.draugr()
    hit = lambda n, t: any(fnmatch.fnmatchcase(n, g) for g in t)       # noqa: E731
    q.parts = [p for p in q.parts if not hit(p["name"], LOOSE) or hit(p["name"], WEAR[c])]
    q.parts = [p for p in q.parts if not p["name"].startswith(("toe", "claw"))]
    return q


def _bier(k):
    """Two poles and a bed of planks between them, a cloth of state over it that has rotted; grave-goods at his feet."""
    k.bone("bier", [0, DECK, 0], "body")
    k.bone("sway_pall_l", [POLE_X - .6, DECK - .3, 0], "bier", True)
    k.bone("sway_pall_f", [0, DECK - .3, 22.0], "bier")
    k.bone("sway_pall_b", [0, DECK - .3, -23.0], "bier")
    k.tube("pole_l", "oak", "bier", [[POLE_X, POLE_Y - .2, -28.5, .62, .62], [POLE_X + .1, POLE_Y, -12, .84, .84], [POLE_X, POLE_Y + .1, 6, .86, .86], [POLE_X - .1, POLE_Y - .1, 26.5, .62, .62]], smooth=2)
    for z in (-28.9, 26.9):
        k.block("polecap%d_l" % (z > 0), "bgold", "bier", [POLE_X, POLE_Y - .15, z], (.86, .86, .8), c=.35)
        for i, dz in enumerate((1.6, 3.0)):
            k.block("polering%d%d_l" % (z > 0, i), "bgold", "bier", [POLE_X, POLE_Y - .08, z + (dz if z < 0 else -dz)], (.94, .94, .22), c=.35)
    for i in range(9):
        z = -19.0 + i * 4.75
        w = 2.1 if i % 3 else 1.85
        k.block("plank%d" % i, "oak" if i % 2 else "oak_lite", "bier", [.15 * ((i * 5) % 3 - 1), DECK - .55 + .12 * ((i * 7) % 3 - 1), z], (6.3, .42, w), c=.1, rot=[0, 1.6 * ((i * 3) % 4 - 1.5), 0], lopsided=True)
    for z in (-20.5, 0.0, 19.5):
        k.block("beam%d" % int(z), "oak", "bier", [0, DECK - 1.55, z], (6.9, .62, .8), c=.15)
    # boards carved at the head and the foot, a beast's head on each corner
    k.block("headboard", "oak_lite", "bier", [0, DECK + 2.6, -22.4], (5.6, 3.1, .42), c=.3, rot=[-8, 0, 0])
    k.block("footboard", "oak_lite", "bier", [0, DECK + .9, 21.6], (5.6, 1.5, .4), c=.3, rot=[7, 0, 0])
    for z, h in ((-22.6, 7.2), (21.8, 3.9)):
        d = -1 if z < 0 else 1
        k.tube("post%d_l" % (z > 0), "oak", "bier", [[5.7, DECK - 1.5, z, .75, .75], [5.8, DECK + h * .62, z, .7, .7], [5.9, DECK + h * .9, z + d * .5, .78, .9], [5.9, DECK + h, z + d * 1.7, .62, .66], [5.85, DECK + h - .5, z + d * 3.0, .36, .34]], up=[1, 0, 0])
        k.tube("postear%d_l" % (z > 0), "oak", "bier", [[5.9, DECK + h * .98, z + d * .3, .3, .2], [6.2, DECK + h + 1.1, z - d * .5, .06, .05]], up=[1, 0, 0])
        k.block("posteye%d_l" % (z > 0), "bgold", "bier", [6.45, DECK + h + .1, z + d * 1.3], (.12, .2, .2), c=.06)
    # the pall: it hangs over both poles, ragged, heavy with gold thread
    k.slices("pall_l", "pall", "sway_pall_l", [(DECK - .2, POLE_X + .85, 0, .16, 19.5), (DECK - 4.0, POLE_X + 1.15, 0, .14, 19.3), (DECK - 9.5, POLE_X + 1.35, 0, .12, 18.8)], two_sided=True, caps=[False, False], loose=[.1, 1])
    k.slices("pallover_l", "pall", "bier", [(POLE_Y + 1.0, POLE_X + .1, 0, .8, 19.5), (DECK - .2, POLE_X + .1, 0, .98, 19.5)], c=.3, two_sided=True, caps=[True, False])
    k.slices("pall_f", "pall", "sway_pall_f", [(DECK + .2, 0, 22.3, 5.0, .12), (DECK - 6.6, 0, 22.9, 5.2, .1)], two_sided=True, caps=[False, False], loose=[.1, 1])
    k.slices("pall_b", "pall", "sway_pall_b", [(DECK + .2, 0, -23.1, 5.0, .12), (DECK - 6.0, 0, -23.7, 5.2, .1)], two_sided=True, caps=[False, False], loose=[.1, 1])
    k.fringe(["pall_l", "pall_r"], DECK - 5.2, DECK - 9.6)
    k.fringe(["pall_f", "pall_b"], DECK - 3.4, DECK - 6.7)
    k.cut(["pall_l", "pall_r"], spots={"scale": 2.6, "min": .70, "seed": 5})
    k.block("bolster", "pall", "bier", [0, DECK + 1.0, -19.3], (4.4, 1.3, 1.9), c=.6)
    k.slices("furbed", "bfur", "bier", [(DECK + .55, 0, -2.0, 5.3, 17.5), (DECK - .1, 0, -2.0, 5.6, 18.2)], c=1.2)
    # what was laid at his feet
    k.slices("bowl", "bgold", "bier", [(DECK + 2.1, 3.4, 18.6, 1.5, 1.5), (DECK + .9, 3.4, 18.6, 1.1, 1.1), (DECK + .3, 3.4, 18.6, .5, .5)], c=.5, two_sided=True, caps=[False, True], lopsided=True)
    k.slices("gravejug", "clay", "bier", [(DECK + 4.0, -3.5, 18.7, .6, .6), (DECK + 3.1, -3.5, 18.7, .5, .5), (DECK + 2.0, -3.5, 18.7, 1.25, 1.25), (DECK + .2, -3.5, 18.7, .8, .8)], c=.4, lopsided=True)
    k.tint("oak_deep", .7, ["pole_*", "plank*", "beam*", "post*", "headboard", "footboard"], spots={"scale": .9, "min": .55, "seed": 4, "stretch": [1, 1, .2]})
    k.tint("bgold_deep", .8, ["polecap*", "polering*", "bowl"], spots={"scale": .7, "min": .5, "seed": 8})
    k.tint("pall_deep", .75, ["pall*", "bolster"], spots={"scale": 1.8, "min": .52, "seed": 19, "stretch": [1, .3, 1]})
    k.tint("bgold", .95, ["pall_l", "pall_r"], y=[DECK - 2.2, DECK - 1.3], spots={"scale": 1.0, "min": .34, "seed": 3, "kind": "weave"})
    k.tint("bgold", .8, ["headboard", "footboard"], spots={"scale": 1.3, "min": .70, "seed": 11, "kind": "cells"})
    k.tint("bfrost", .6, ["pallover*", "headboard", "post*", "furbed"], n=[0, 1, 0], nmin=.4, spots={"scale": 1.2, "min": .5, "seed": 22})


def name_low(m):
    return "kneel" in str(m.get("a", m.get("men", "")))


class Train:
    """A moment: `king` (a moment of his own Poser, in the frame his maker drew him in), `seat` (how his hips are set from the seat:
    rx, ry, rz, x, y, z), `legs` (his legs: a name), `bier` and `body` (six numbers), and for each bearer a name of a pose or (name, feet
    moved by x, z)."""
    LEGS = {"sit": ([-82, 8, 0], [20, 0, 0], [20, 0, 0]), "lie": ([2, 0, 0], [0, 0, 0], [28, 0, 0]), "draw": ([-98, 12, 0], [62, 0, 0], [-4, 0, 0]), "side": ([-66, 30, 0], [44, 0, 0], [10, 0, 0])}

    def __init__(self, k, king, men):
        self.k, self.P, self.Q = k, Poser(king), Poser(men)
        self.was = {}
        self.men = {}

    def bearer(self, c, name):
        """The pose of one bearer, from his own maker's frame. Which shoulder the pole lies on depends on where he walks."""
        s = 1 if MEN[c][0] > 0 else -1                                 # he walks on the king's left: the pole is on his right shoulder
        if (s, name) in self.men:
            return self.men[s, name]
        i, o = ("R", "L") if s > 0 else ("L", "R")                     # the hand at the pole, the other
        px = -s * (9.6 - POLE_X)
        at = POLE_Y
        carry = {"pose": {"body": [3, 0, -2 * s, 0, -1.6, 0], "chest": [9, 4 * s, -3 * s], "neck": [4, 0, 5 * s], "head": [-6, 0, 6 * s]}, i: (px, at - 1.2, 6.2), o: (6.8 * s, 12.6, 1.0)}
        M = {"carry": carry,
             "lean": dict(carry, pose={"body": [12, 0, -2 * s, 0, -3.4, 1.0], "chest": [18, 4 * s, -3 * s], "neck": [2, 0, 5 * s], "head": [-20, 0, 4 * s]}, **{i: (px, at - 2.6, 9.0), o: (7.4 * s, 13.5, 4.0)}),
             "brace": dict(carry, pose={"body": [-3, 6 * s, -3 * s, 0, -3.2, -.6], "chest": [4, 4 * s, -4 * s], "neck": [2, 0, 4 * s], "head": [0, 20 * s, 4 * s]}, **{i: (px, at - 2.8, 5.4), o: (px - .4 * s, at - 3.4, 9.0)}),
             "shy": dict(carry, pose={"body": [-13, 10 * s, 2 * s, 0, -3.0, -2.6], "chest": [-10, 10 * s, 0], "neck": [-4, 8 * s, 0], "head": [6, 34 * s, 10 * s]}, **{i: (px, at - 3.0, 2.4), o: (3.4 * s, 26.0, 8.4)}),
             "gone": {"pose": {"body": [20, 10 * s, 0, 0, -5.0, 0], "chest": [24, 8 * s, 0], "head": [-18, 0, 0]}, i: (-3.6 * s, 10.5, 9.0), o: (6.0 * s, 11.5, 8.0)},
             "strain": dict(carry, pose={"body": [8, 0, -8 * s, 0, -4.6, -.8], "chest": [14, 4 * s, -8 * s], "neck": [4, 0, 8 * s], "head": [4, 0, 8 * s]}, **{i: (px, at - 5.2, 6.0), o: (px + .2 * s, at - 5.6, 8.6)}),
             "haul": dict(carry, pose={"body": [0, 0, -16 * s, 2.4 * s, -2.4, 0], "chest": [4, 4 * s, -12 * s], "neck": [2, 0, 10 * s], "head": [0, 14 * s, 14 * s]}, **{i: (px, at - .6, 5.4), o: (18.0 * s, 25.0, 1.0)}),
             "bowed": {"pose": {"body": [22, 0, 0, 0, -7.6, -1.0], "chest": [36, 0, 0], "neck": [20, 0, 0], "head": [26, 0, 0]}, i: (-2.0 * s, 4.5, 11.0), o: (3.2 * s, 2.6, 10.0)},
             "kneel": {"pose": {"body": [6, 0, 0, 0, -7.2, 0], "chest": [20, 0, 0], "neck": [10, 0, 0], "head": [20, 0, 0]}, i: (-2.6 * s, 9.0, 8.0), o: (3.0 * s, 9.2, 8.0)}}
        m = M[name]
        q = self.Q.keys(name, [dict(m, t=0)])[0]["pose"]
        self.men[s, name] = q
        return q

    def state(self, m):
        out, feet = {}, {}
        out["body"] = list(m.get("body", [0] * 6))
        b = list(m.get("bier", [0] * 6))
        out["bier"] = b
        kq = {n: list(v) for n, v in self.P.keys("k", [dict(m["king"], t=0)])[0]["pose"].items()}
        seat = list(m.get("seat", [0] * 6))
        h = kq.pop("body", [0, 0, 0])
        out["king"] = [r(x + y, 2) for x, y in zip(h[:3], seat[:3])] + [r(x + y, 2) for x, y in zip((h + [0, 0, 0])[3:6] if m.get("free") else [0, 0, 0], seat[3:])]
        for n, v in kq.items():
            out[n] = v
        way = m.get("legs", "sit")
        for s, d in ((1, "l"), (-1, "r")):
            for i, e in enumerate(self.LEGS[way]):
                out["leg_%s%d" % (d, i)] = [e[0], e[1] * s, e[2] * s]
        for c in "abcd":
            w = m.get(c, m.get("men", "carry"))
            name, dx, dz = (w, 0, 0) if isinstance(w, str) else w
            q = self.bearer(c, name)
            for n, v in q.items():
                out[c + "_" + n] = list(v)
            bb = (out[c + "_body"] + [0, 0, 0])[:6]
            out[c + "_body"] = bb[:3] + [r(bb[3] + dx, 2), bb[4], r(bb[5] + dz, 2)]
            wide = {"kneel": (0, 5.2, -5.4), "bowed": (0, 5.2, -5.4), "shy": (1.0, 3.0, -3.4), "brace": (1.0, 2.4, -3.0), "strain": (1.4, 2.0, -3.0), "gone": (.6, 2.4, -2.4), "haul": (1.8, 1.6, -1.6)}.get(name, (0, 0, 0))
            if name in ("kneel", "bowed"):
                feet[c + "_leg_l"], feet[c + "_leg_r"] = [dx + .6, 0, dz + wide[1]], [dx - .6, 1.5, dz + wide[2], 54]
            else:
                feet[c + "_leg_l"], feet[c + "_leg_r"] = [dx + wide[0], 0, dz + wide[1]], [dx - wide[0], 0, dz + wide[2]]
        self.cloak(out, feet)
        if way == "sit":                                               # his legs lie on the boards however he leans and turns over them
            N = self.all.names
            M = self.all.M(out, feet)
            R = M[N.index("king")][:, :3].T @ M[N.index("bier")][:, :3]
            for q, d in ((1, "l"), (-1, "r")):
                out["leg_%s0" % d] = euler_of(R @ pm.euler([math.radians(-88), math.radians(9 * q), 0]))
                out["leg_%s1" % d] = [9, 0, 0]
        if b[4] < -12:                                                 # the bier is on the floor: so is what hung from it
            f = min(1.0, (-12 - b[4]) / 7.0)
            if way == "sit":                                           # and the coat in his lap, which would go through the boards into the floor
                R = (M[N.index("king")][:, :3].T @ M[N.index("bier")][:, :3]) @ pm.euler([math.radians(-80 - 14 * f), 0, 0])
                out["sway"] = euler_of(R)
            if name_low(m):
                out["a_sway2"] = [r(a_ + b_, 1) for a_, b_ in zip(out.get("a_sway2", [0, 0, 0])[:3], [9, 0, 0])]
            for n, e in (("sway_pall_l", [0, 0, 80]), ("sway_pall_r", [0, 0, -80]), ("sway_pall_f", [-72, 0, 0]), ("sway_pall_b", [72, 0, 0])):
                out[n] = [r(x * f, 1) for x in e]
        return out, feet

    def cloak(self, p, feet):
        """It falls from his shoulders as far as the boards, and from there it lies on them behind him, however he sits."""
        if not hasattr(self, "all"):
            self.all = Poser(self.k)
        N = self.all.names
        for n in ("sway0", "sway1", "sway2"):
            p[n] = [0, 0, 0]
        M = self.all.M(p, feet)
        B, C, s0, s1 = (M[N.index(n)] for n in ("bier", "chest", "sway0", "sway1"))
        R = B[:, :3].T @ C[:, :3]                                      # his back in the bier's frame
        h = float((B[:, :3].T @ (s0[:, 3] - B[:, 3]))[1]) * 16
        if h < 4.0:
            p.update(sway0=[-4, 0, 0], sway1=[-3, 0, 0], sway2=[-2, 0, 0])
            return
        long_ = float(np.linalg.norm(s1[:, 3] - s0[:, 3])) * 16
        a = max(4.0, math.degrees(math.acos(max(-1, min(1, (h - .9) / long_)))))
        yaw = .5 * math.atan2(R[0, 2], R[2, 2])
        W = pm.euler([math.radians(a), yaw, 0])
        p["sway0"] = euler_of(R.T @ W)
        p["sway1"] = [r(88 - a, 1), 0, 0]
        p["sway2"] = [1, 0, 0]

    def once(self, name, moments, cycle):
        keys = []
        for m in moments:
            p, f = self.state(m)
            if keys:                                                    # no joint the long way round
                for n, v in p.items():
                    w = keys[-1]["pose"].get(n, [0, 0, 0])
                    if n in ("body", "king", "bier"):
                        continue
                    for alt in (v[:3], [180 - v[0], v[1] + 180, v[2] + 180]):
                        alt = [x - 360 * round((x - y) / 360) for x, y in zip(alt, w)]
                        if sum(abs(x - y) for x, y in zip(alt, w)) < sum(abs(x - y) for x, y in zip(v, w)) - .1:
                            v[:3] = [r(x, 2) for x in alt]
            keys.append({"t": m["t"], "pose": p, "feet": f})
        self.k.clips[name] = {"once": True, "cycle_s": cycle, "keys": keys}

    def loop(self, name, m, osc, cycle, feet=True):
        p, f = self.state(m)
        self.k.loop(name, p, osc, cycle, feet=f if feet else None)
        self.k.clips[name]["pose"] = p                                  # (not `both`: these names have their sides already)

    def march(self, name, m, stride, duty, lift, osc, tuck=34):
        p, _ = self.state(m)
        on = {}
        for c, at in (("a", 0), ("b", .5), ("c", .42), ("d", .92)):     # they do not keep step
            on[c + "_leg_l"], on[c + "_leg_r"] = at, r((at + .5) % 1)
        self.k.clips[name] = {"stride": stride, "legs": {"duty": duty, "lift": lift, "tuck": tuck, "contact": on}, "pose": p, "osc": osc}


def boss_last_procession():
    k = Kit("boss_last_procession", "The last procession: a king who is carried, by the four who swore to carry him. The bier is oak and gold, the pall over it has rotted to lace; the bearers go one behind the other under two poles and do not keep step any more. Lain down he is a dead king on his way; then he sits up with the long blade, and never does he stand. The blade goes up over him (a blade turns it), or he leans out over the pole and it comes round low beside the bier (nothing turns that); and when they lower their heads and run, one is not in the way. Looks: as it goes.", .3)
    k.u, k.H = 1.0, 46.0
    k.unsettled = True
    king, man = _king(), {c: _bearer(c) for c in MEN}
    k.bone("body", [0, 14.2, 0])
    k.finish["all"] = king.finish["all"]
    for m, c, kd, f in (("oak", "#4b3a2a", "matte", dict(grain=.2, streak=5, edge=.12)), ("oak_lite", "#63503a", "matte", dict(grain=.2, streak=5, edge=.12)), ("pall", "#3b1c22", "cloth", dict(grain=.12, streak=3)), ("bgold", "#a07a32", "metal", dict(grain=.12, edge=.14)),
                        ("bfur", "#40382f", "hair", dict(grain=.26, streak=3)), ("clay", "#7a5a44", "matte", dict(grain=.14))):
        k.mat(m, kd, **f)
        k.colors[m] = c
    k.colors.update(oak_deep="#2a1f16", bgold_deep="#54391a", pall_deep="#211015", bfrost="#cfe2ea")
    _bier(k)
    graft(k, king, "", SEAT, "bier", legs="joints", names=KING)
    for c, (x, z) in MEN.items():
        graft(k, man[c], c + "_", (x, 0, z), "body", mats="d_")
    k.coats = {"train": {}}
    k.geo = dict(king.geo)
    k.look = {"rim": .3, "glow_energy": 2.3, "hot_peak": .58}
    w = king.life["points"]
    k.life = {"body": "king", "head": "head", "look": [["neck", .3, .3, 0], ["head", .4, .4, 0]],
              "points": {"head": {"bone": "head", "at": [r(a + b) for a, b in zip(w["head"]["at"], SEAT)]} if "head" in w else {"bone": "head", "at": [0, 48, 6]},
                         "weapon_r": {"bone": "hand_r", "at": [r(a + b) for a, b in zip(w["weapon_r"]["at"], SEAT)]}}}
    k.extra.update(grand=True, hot=["rear", "strike", "rear2", "strike2", "low_rear", "low_strike", "low_rear2", "low_strike2", "run", "sits_up"])
    top = [q for q in king.parts if q["name"] == "crown"][0]
    monsters_lords.leaves(k, ["crown*"], "head", np.array([0, -top["rings"][1]["s"], top["rings"][1]["v"]], float) + SEAT)
    _clips(k, Train(k, king, man["a"]))
    k.extra["falls"] = [[.60, 1.0, .2], [.72, .5, .4], [.84, .5, -.4], [.99, .6, .2]]
    d = k.spec()                                                       # falls.py writes this for those with legs of their own to fall by
    t, mo = k.extra["trophy"], pm.Motion(d)
    i = [b[0] for b in mo.bones].index("head")
    M = mo.pose("dead", 1.0)[i]
    t["at"] = [r(x, 3) for x in M[:, :3] @ (np.array(t.pop("on"), float) - mo.bones[i][2]) / 16 + M[:, 3]]
    t["low"] = r(monsters_lords.thing_low(d, mo.pose("dead", 1.0), t["parts"]), 3)
    return k


SPECIES["boss_last_procession"] = boss_last_procession


def _clips(k, T):
    shut, open_ = fist("l", 1), fist("l", -.05)
    rag = {"sway": [-78, 0, 0], "sway1": [26, 0, 0], "sway2": [44, 0, 0]}        # the coat lies in his lap, the cloak behind him on the boards
    lean = {"sway": [-78, 0, 0], "sway0": [10, 0, -34], "sway1": [22, 0, -10], "sway2": [34, 0, 0]}
    fwd = {"sway": [-84, 0, 0], "sway0": [-26, 0, 0], "sway1": [8, 0, 0], "sway2": [34, 0, 0]}
    flat = {"sway": [0, 0, 0], "sway0": [-4, 0, 0], "sway1": [-3, 0, 0], "sway2": [-2, 0, 0]}
    X = lambda m, pose=None, **kw: dict(m, pose=mix(m["pose"], pose or {}), **kw)      # noqa: E731
    # the king, in the frame his maker drew him in (hips at y 17.9, the floor at 0; the boards are at 15.9)
    lain = {"pose": mix({"head": [6, 0, 0], "chest": [1, 0, 0]}, fist("l", .8), flat), "R": (-.4, 22.4, 3.9), "L": (1.1, 24.6, 3.9), "blade": ((0, -1, -.13), (0, -.13, 1)), "palm": ((-1, 0, 0), (0, -.3, .95))}
    sat = {"pose": mix({"body": [-3, -6, 0], "spine": [2, 0, 0], "chest": [2, -4, 0], "head": [4, 8, 0]}, shut, rag), "R": (-10.4, 21.0, 8.0), "L": (3.4, 24.5, 6.4), "blade": ((.22, .30, .93), (0, -.95, .3)), "palm": ((-.45, .1, .9), (-.85, .2, -.4))}
    high = {"pose": mix({"body": [-10, -8, 0], "spine": [-4, 0, 0], "chest": [-8, -8, 0], "head": [14, 14, 0], "jaw": [10, 0, 0]}, open_, rag), "R": (-5.0, 40.0, -3.0), "L": (14.0, 30.0, 6.0), "blade": ((.10, .93, -.36), (0, .36, .93)), "palm": ((-1, .05, 0), (.30, .92, .1))}
    over = X(high, {"body": [18, 8, 0], "chest": [14, 6, 0], "head": [-24, -6, 0]}, R=(-4.0, 34.0, 13.0), blade=((.05, .55, .83), (0, -.83, .55)))
    down = {"pose": mix({"body": [26, 8, 0], "spine": [14, 4, 0], "chest": [20, 8, 0], "head": [-34, -8, 0], "jaw": [20, 0, 0]}, fist("l", .6), fwd), "R": (-2.0, 19.0, 19.5), "L": (10.0, 21.0, 4.0), "blade": ((.02, -.42, .9), (0, -.9, -.42)), "palm": ((-.6, 0, .8), (0, -1, 0))}
    # NO PARRY: he lies out over the pole on his right, the blade low beside the bier and behind him
    out = {"pose": mix({"body": [6, -18, 10], "spine": [6, -12, 26], "chest": [8, -18, 20], "head": [-8, 52, -26], "jaw": [10, 0, 0]}, shut, lean), "R": (-20.5, 13.5, -1.0), "L": (5.5, 20.5, 6.0), "blade": ((-.88, -.16, -.44), (-.1, .95, -.1)), "palm": ((0, 0, 1), (.8, -.6, 0))}
    side = X(out, {"body": [6, 20, 0], "chest": [4, 10, 0], "head": [0, -40, 6]}, R=(-22.5, 11.0, 9.0), blade=((-.78, -.14, .62), (.5, .5, .5)))
    fore = {"pose": mix({"body": [14, 6, 8], "spine": [18, 8, 14], "chest": [20, 14, 10], "head": [-26, -14, -14], "jaw": [18, 0, 0]}, shut, lean), "R": (-19.0, 12.0, 15.0), "L": (8.0, 20.0, 2.0), "blade": ((.10, -.12, .98), (.9, .2, -.3)), "palm": ((0, 0, 1), (.8, -.6, 0))}
    past = X(fore, {"body": [0, 18, -6], "chest": [0, 12, 0]}, R=(-8.0, 15.5, 22.0), blade=((.80, .02, .60), (.6, .2, -.8)))
    shrink = {"pose": mix({"body": [-18, 10, 0], "spine": [-6, 4, 0], "chest": [-12, 8, 4], "head": [10, 18, 8], "jaw": [14, 0, 0]}, open_, rag), "R": (-10.0, 27.0, 1.0), "L": (2.5, 33.5, 11.0), "blade": ((-.3, .6, -.74), (-.3, .6, .7)), "palm": ((.2, .9, .2), (0, -.2, 1))}
    # the train at rest and on its way; while he lies, and when he sits
    slow = [{"bone": "chest", "ch": "rx", "amp": 1.2, "at": .1}, {"bone": "head", "ch": "ry", "amp": 5, "at": .35}, {"bone": "bier", "ch": "rz", "amp": .5, "at": .1}, {"bone": "bier", "ch": "y", "amp": .12, "at": .3}]
    hang = lambda a, n=1: [{"bones": ["sway_pall_l", "sway_pall_r"], "ch": "rz", "amp": r(1.6 * a, 1), "k": n, "at": .2}, {"bones": ["sway_pall_f", "sway_pall_b"], "ch": "rx", "amp": r(2.4 * a, 1), "k": n, "at": .35}]      # noqa: E731
    breathe = [{"bone": c + "_chest", "ch": "rx", "amp": 1.3, "at": r(.23 * i, 2)} for i, c in enumerate("abcd")] + [{"bone": c + "_head", "ch": "ry", "amp": 4.0, "at": r(.31 * i % 1, 2)} for i, c in enumerate("abcd")]

    def tread(a):
        o = []
        for c, at in (("a", 0), ("b", .5), ("c", .42), ("d", .92)):
            o += [{"bone": c + "_body", "ch": "y", "amp": r(.34 * a, 2), "k": 2, "at": r((at + .2) % 1)}, {"bone": c + "_body", "ch": "rz", "amp": r(2.0 * a, 1), "at": r((at + .25) % 1)}, {"bone": c + "_chest", "ch": "ry", "amp": r(-4.0 * a, 1), "at": r(at)},
                  {"bone": c + "_head", "ch": "rx", "amp": 1.6, "k": 2, "at": r((at + .4) % 1)}, {"bone": c + "_upper_arm_" + ("l" if MEN[c][0] > 0 else "r"), "ch": "rx", "amp": r(9.0 * a * (1 if MEN[c][0] > 0 else -1), 1), "at": r(at)}]
        return o + [{"bone": "bier", "ch": "y", "amp": r(.34 * a, 2), "k": 2, "at": .2}, {"bone": "bier", "ch": "rz", "amp": r(1.3 * a, 1), "at": .1}, {"bone": "bier", "ch": "rx", "amp": r(.7 * a, 1), "k": 2, "at": .45}]
    LAIN = dict(king=lain, legs="lie", seat=[-90, 0, 0, 0, 1.6, -4.5])
    SAT = dict(king=sat)
    T.loop("lain", LAIN, breathe + hang(.7) + [slow[2], slow[3]], 5.6)
    T.march("lain_walk", LAIN, 1.35, .68, 1.5, tread(1.0) + hang(1.6, 2))
    T.loop("stand", SAT, slow + breathe + hang(.7), 5.0)
    nod = [{"bone": "king", "ch": "rz", "amp": 1.6, "at": .6}, {"bone": "chest", "ch": "rx", "amp": 1.5, "k": 2, "at": .5}, {"bone": "head", "ch": "rx", "amp": 2.0, "k": 2, "at": .6}]
    T.march("walk", SAT, 1.45, .66, 1.6, tread(1.0) + nod + hang(1.6, 2))
    # the charge: their heads go down, he lies forward behind the blade, which stands out before the bier. NO PARRY: it all comes low
    couched = {"pose": mix({"body": [30, 0, 0], "spine": [14, 0, 0], "chest": [14, 0, 0], "head": [-44, 0, 0], "jaw": [24, 0, 0]}, shut, fwd), "R": (-6.5, 20.0, 18.5), "L": (7.0, 18.5, 15.0), "blade": ((.10, -.16, .98), (0, -.98, -.16)), "palm": ((0, 0, 1), (.8, -.6, 0))}
    T.march("run", dict(king=couched, men="lean", bier=[2.5, 0, 0, 0, -1.9, 1.2]), 2.9, .42, 3.0, tread(2.0) + nod + hang(3.0, 2), tuck=62)
    s0, s1 = dict(SAT, t=0), dict(SAT, t=1)
    brace = dict(men="brace", bier=[0, 0, 0, 0, -1.6, 0])
    T.once("rear", [s0, dict(brace, king=high, t=.55), dict(brace, king=high, t=.8), dict(brace, king=X(high, {"chest": [-3, 0, 0], "body": [-3, 0, 0]}), t=1)], .95)
    T.once("strike", [dict(brace, king=X(high, {"chest": [-3, 0, 0], "body": [-3, 0, 0]}), t=0), dict(brace, king=over, t=.30), dict(brace, king=down, bier=[2.0, 0, 0, 0, -2.0, 0], t=LAND + .03), dict(brace, king=down, bier=[2.0, 0, 0, 0, -2.0, 0], t=.76), s1], .5)
    # the bier tips to the side he hangs out on, and the two who walk there go to their knees under it
    tip = dict(bier=[0, 0, 7, 0, -2.6, 0], a="haul", c="haul", b="strain", d="strain", seat=[0, 0, 0, -1.6, 0, 0])
    T.once("rear2", [s0, dict(tip, king=out, t=.55), dict(tip, king=out, t=.8), dict(tip, king=X(out, {"body": [0, -4, 2]}), t=1)], .95)
    T.once("strike2", [dict(tip, king=X(out, {"body": [0, -4, 2]}), t=0), dict(tip, king=side, t=.28), dict(tip, king=fore, t=LAND), dict(tip, king=past, t=.74), s1], .55)
    T.once("blow", [s0, dict(brace, king=X(out, {"body": [-4, 0, -14], "chest": [0, 0, -6]}, R=(-16.5, 22.5, -5.0), blade=((-.5, .28, -.82), (-.6, -.7, .1))), t=.3), dict(brace, king=X(out, {"body": [-4, 0, -14], "chest": [0, 0, -6]}, R=(-16.5, 22.5, -5.0), blade=((-.5, .28, -.82), (-.6, -.7, .1))), t=.5),
                    dict(brace, king=X(fore, {"body": [-4, 0, -12]}, R=(-7.0, 20.0, 19.0), blade=((-.05, -.25, .97), (1, 0, .05))), t=.5 + LAND / 2), dict(brace, king=X(past, {"body": [-4, 0, -8]}, R=(3.0, 20.0, 18.0), blade=((.9, -.1, .42), (.4, 0, -.9))), t=.89), s1], 1.35)
    # the false one: the blade goes up crosswise over the other shoulder, the whole bier leans away from it; then it drops to the side
    lie = {"pose": mix({"body": [-6, 22, -10], "spine": [-4, 10, -6], "chest": [-8, 20, -6], "head": [14, -44, 10], "jaw": [12, 0, 0]}, open_, rag), "R": (7.0, 37.0, 5.0), "L": (11.5, 31.0, 2.0), "blade": ((.80, .58, -.16), (-.5, .8, .2)), "palm": ((-1, .05, 0), (.30, .92, .1))}
    away = dict(bier=[0, 0, -9, 0, -2.2, 0], a="strain", c="strain", b="brace", d="brace")
    T.once("feint", [s0, dict(away, king=lie, t=.34), dict(away, king=lie, t=.50), dict(tip, king=out, t=.80), dict(tip, king=out, t=.90), dict(tip, king=X(out, {"body": [0, -4, 2]}), t=1)], 1.8)
    k.extra["feint"] = {"turn": .50, "end": 1.0, "hit": "strike2"}
    # he wakes: the blade comes up off his breast, and he after it
    half = {"pose": mix({"body": [0, 0, 0], "spine": [10, 0, 0], "chest": [12, 0, 0], "head": [-10, 0, 0], "jaw": [12, 0, 0]}, fist("l", .4), flat), "R": (-5.0, 24.0, 9.0), "L": (6.5, 22.0, 7.5), "blade": ((.1, .2, .97), (0, -.97, .2)), "palm": ((-.6, 0, .8), (0, -1, 0))}
    l0 = dict(LAIN, t=0)
    T.once("sits_up", [l0, dict(LAIN, king=X(lain, {"head": [-22, 0, 0], "jaw": [14, 0, 0]}), t=.22), dict(LAIN, king=half, seat=[-64, 0, 0, 0, 1.0, -3.0], men="strain", bier=[0, 0, 0, 0, -3.0, 0], t=.5), dict(king=high, men="strain", bier=[0, 0, 0, 0, -2.6, 0], t=.72), dict(king=high, men="brace", bier=[0, 0, 0, 0, -1.6, 0], t=.84), s1], 2.4)
    k.clips["signature"] = copy.deepcopy(k.clips["sits_up"])
    k.clips["rest"] = copy.deepcopy(k.clips["lain"])
    point = {"pose": mix({"body": [6, 10, 0], "chest": [6, 8, 0], "head": [-8, -16, 0], "jaw": [24, 0, 0]}, shut, rag), "R": (-6.0, 29.0, 15.5), "L": (5.0, 22.0, 6.0), "blade": ((.10, .0, .99), (0, -1, 0)), "palm": sat["palm"]}
    T.once("notice", [s0, dict(SAT, king=point, t=.4), dict(SAT, king=point, t=.72), s1], 1.3)
    # before fire the four will not go on: they stop, lean back, and hold an arm before their faces; and so does he
    shy = dict(king=shrink, men="shy", bier=[-3.5, 0, 0, 0, -1.8, -2.4])
    T.loop("shy", shy, [{"bone": "bier", "ch": "rz", "amp": 1.8, "k": 3}, {"bone": "bier", "ch": "z", "amp": .5, "k": 2, "at": .3}, {"bone": "chest", "ch": "ry", "amp": 4, "k": 2}, {"bone": "head", "ch": "ry", "amp": 7, "k": 3, "at": .2}] + [{"bone": c + "_body", "ch": "z", "amp": .7, "k": 2, "at": r(.2 * i, 1)} for i, c in enumerate("abcd")] + [{"bone": c + "_head", "ch": "ry", "amp": 8, "k": 3, "at": r(.23 * i, 2)} for i, c in enumerate("abcd")] + hang(1.5, 2), 1.8)
    # two let go (before right, behind right): the bier hangs, he holds on to the pole
    cling = {"pose": mix({"body": [6, 0, -12], "chest": [6, 4, -10], "head": [-4, -6, -10], "jaw": [10, 0, 0]}, fist("l", .8), rag), "R": (-10.5, 23.5, 7.5), "L": (8.0, 17.6, 6.0), "blade": ((.1, .5, .86), (0, -.86, .5)), "palm": ((0, -.9, .3), (.9, 0, 0))}
    skew = dict(king=cling, a="strain", c="strain", b=("gone", -5.5, 3.0), d=("gone", -6.0, -3.0), bier=[0, 0, 13, 0, -4.8, 0])
    T.loop("askew", skew, slow + breathe + hang(1.2), 3.6)
    T.march("askew_walk", skew, 1.0, .72, 1.3, tread(1.2) + nod + hang(2.0, 2))
    # the bier is down. He sits on it and fights on; who bore him kneels
    SUNK = -19.6
    low = dict(men="kneel", bier=[0, 0, 0, 0, SUNK, 0], a=("kneel", 3.4, 2.0), b=("kneel", -3.4, 2.0), c=("kneel", 3.4, -2.0), d=("kneel", -3.4, -2.0))
    f0 = dict(skew, t=0)
    jolt = X(cling, {"body": [4, 0, 8], "chest": [8, 0, 6], "head": [22, 0, 0]})
    T.once("down", [f0, dict(low, king=jolt, bier=[0, 0, 5, 0, SUNK * .7, 0], a=("strain", 2.5, 1), c=("strain", 2.5, -1), b=("gone", -5, 2), d=("gone", -5, -2), t=.34), dict(low, king=jolt, bier=[0, 0, -2, 0, SUNK, 0], t=.46), dict(low, king=jolt, bier=[0, 0, 0, 0, SUNK + .7, 0], t=.54), dict(low, king=jolt, t=.62), dict(low, king=sat, t=1)], 1.5)
    T.loop("low", dict(low, king=sat), slow[:2] + breathe, 4.4)
    l0, l1 = dict(low, king=sat, t=0), dict(low, king=sat, t=1)
    # on the floor the blade that comes down must not go into it, and the one that goes round goes round all before him
    fell = X(down, {"body": [-8, 0, 0]}, R=(-2.0, 23.5, 19.0), blade=((.02, -.10, .99), (0, -.99, -.10)))
    wide = {"pose": mix({"body": [10, -30, 0], "spine": [6, -10, 0], "chest": [10, -18, 0], "head": [-16, 54, 0], "jaw": [10, 0, 0]}, shut, rag), "R": (-16.5, 20.5, -2.0), "L": (8.0, 21.0, 8.0), "blade": ((-.93, .02, -.36), (0, -.2, .98)), "palm": ((-.2, -.2, .95), (1, 0, .1))}
    front = X(wide, {"body": [6, 36, 0], "chest": [2, 30, 0], "head": [-4, -58, 0]}, R=(-6.0, 20.0, 16.5), blade=((-.15, .0, .98), (1, 0, .15)))
    round_ = X(wide, {"body": [4, 62, 0], "chest": [0, 46, 0], "head": [2, -96, 0]}, R=(10.0, 20.0, 12.5), blade=((.93, .0, .30), (.3, 0, -.93)))
    T.once("low_rear", [l0, dict(low, king=high, t=.55), dict(low, king=high, t=.8), dict(low, king=X(high, {"chest": [-3, 0, 0]}), t=1)], .9)
    T.once("low_strike", [dict(low, king=X(high, {"chest": [-3, 0, 0]}), t=0), dict(low, king=over, t=.30), dict(low, king=fell, t=LAND + .03), dict(low, king=fell, t=.76), l1], .48)
    T.once("low_rear2", [l0, dict(low, king=wide, t=.55), dict(low, king=wide, t=.8), dict(low, king=X(wide, {"body": [1, -4, 0]}), t=1)], .9)
    T.once("low_strike2", [dict(low, king=X(wide, {"body": [1, -4, 0]}), t=0), dict(low, king=front, t=LAND), dict(low, king=round_, t=.78), l1], .48)
    # struck, staggered, dead
    hit = X(sat, {"body": [-10, 12, 6], "chest": [-12, 12, 8], "head": [-14, -18, 10], "jaw": [16, 0, 0]}, R=(-13.0, 22.0, 3.0), L=(8.0, 26.0, 6.0))
    T.once("hurt", [s0, dict(SAT, king=hit, men="brace", bier=[-1.5, 0, 1.5, 0, -1.2, -.8], t=.35), s1], .34)
    slump = {"pose": mix({"body": [28, 6, 8], "spine": [16, 0, 0], "chest": [22, 4, 6], "head": [26, 0, 8], "jaw": [12, 0, 0]}, fist("l", .5), fwd), "R": (-9.5, 18.0, 14.0), "L": (7.0, 17.5, 11.0), "blade": ((-.3, -.12, .94), (0, -.99, -.12)), "palm": ((0, -.9, .3), (.9, 0, 0))}
    T.once("reel", [s0, dict(king=X(hit, {"body": [-8, 0, 0]}), men="brace", bier=[-3, 0, 4, 0, -2.4, -1.5], t=.14), dict(king=slump, men="strain", bier=[3, 0, -3, 0, -3.6, .5], t=.34), dict(king=X(slump, {"chest": [4, 0, 0]}), men="strain", bier=[3, 0, -2, 0, -3.8, .5], t=.72), s1], 1.8)
    sunk = {"pose": mix(lain["pose"], {"head": [4, 24, 8]}), "R": (-8.6, 18.0, 4.0), "L": (8.0, 18.0, 4.0), "blade": ((-.25, -.95, .15), (0, .15, .98)), "palm": ((0, -1, 0), (.9, 0, 0))}
    last = X(high, {"body": [-6, 0, 0], "head": [-24, 0, 0]}, R=(-6.0, 38.5, 3.0), blade=((.05, .99, .05), (0, -.05, .99)))
    gone = dict(low, legs="lie")
    bow = dict(gone, king=sunk, seat=[-90, 0, 0, 0, 1.6, -4.5])
    T.once("dead", [dict(low, king=sat, t=0), dict(low, king=last, t=.16), dict(low, king=last, t=.30), dict(low, king=X(last, {"body": [0, 0, 0]}, R=(-8.0, 35.0, 4.0), blade=((-.15, .95, .28), (0, -.28, .95))), seat=[-22, 0, 0, 0, .2, -1.0], legs="draw", t=.38), dict(gone, king=X(last, {"body": [0, 0, 0]}, R=(-9.0, 30.0, 6.0), blade=((-.3, .8, .5), (0, -.5, .8))), legs="draw", seat=[-44, 0, 0, 0, .4, -2.0], t=.46),
                    dict(gone, king=sunk, seat=[-90, 0, 0, 0, 1.6, -4.5], t=.62), dict(bow, a=("bowed", 3.4, 2.0), t=.72), dict(bow, a=("bowed", 3.4, 2.0), d=("bowed", -3.4, -2.0), t=.84), dict(bow, a=("bowed", 3.4, 2.0), d=("bowed", -3.4, -2.0), b=("bowed", -3.4, 2.0), c=("bowed", 3.4, -2.0), t=1)], 3.2)
    k.reach_bad = T.P.bad + T.Q.bad

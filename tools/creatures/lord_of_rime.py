"""The rime wight: a small king died in the snow, and the ice took him up and went on (docs/prod/creatures/BOSSES.md).

What walks is the ice: a block of it hung between two arms like a bell between crutches, with one long icicle for a foot. The king hangs in a niche in the
middle of it, as he froze. No moment is posed by joints: `Rime.solve` is told where the block, the two hands and the king are, in the hall
(voxels: x his left, y up, z before him), and lays the bones there; between two moments it is these that are gone between, so an arm stays an arm."""
from lord_kit import *                                                 # noqa: F401,F403
from monsters_lords import leaves
from lord_of_flood import Water
import falls
import random                                                          # seeded: the same ice every time

SPECIES = {}
V3 = lambda *a: np.array(a, float)                                     # noqa: E731
TRUNK = V3(0, 27, 0)
SHOULDER = V3(6.2, 32, -1.5)
ELBOW = V3(14.2, 39.4, -5)
WRIST = V3(17, 5.2, 5)
UPPER, FORE = float(np.linalg.norm(ELBOW - SHOULDER)), float(np.linalg.norm(WRIST - ELBOW))
BREAKS = (.36, .69)                                                    # where on the forearm the ice is only frozen together
TAIL, TIP = V3(0, 13.6, .4), V3(0, .7, .4)
TAIL_L = float(np.linalg.norm(TAIL - TIP))
CROWN = V3(0, 37.0, 1.7)
HIPS, NECK = V3(0, 21.4, 1.6), V3(0, 30.4, 1.9)
KING = {"thigh": (1.0, 21.0, 1.9), "shin": (1.35, 16.2, 3.0), "arm": (2.35, 29.0, 1.6), "fore": (3.1, 24.6, 1.5)}      # his joints, the left ones
HANGS = {"thigh_l": (-8, 0, 0), "shin_l": (10, 0, 0), "thigh_r": (-2, 0, 0), "shin_r": (4, 0, 0), "arm_l": (16, 0, -10), "fore_l": (-21, 15, -109), "arm_r": (8, 0, 8), "fore_r": (-15, -22, 90)}
SLABS = {"flank_l": (5.4, 27, 1), "flank_r": (-5.4, 27, 1), "back": (0, 26, -3.4), "peak_l": (6.4, 34, -2), "peak_r": (-6.4, 34, -2), "bar_a": (2.2, 31, 4.6), "bar_b": (-3.0, 30, 4.8)}      # what falls off him
SPLINTERS = 3


def unit(v):
    return v / max(1e-9, np.linalg.norm(v))


def frame_of(d, n):
    d = unit(np.array(d, float))
    n = np.array(n, float)
    n = unit(n - d * (n @ d))
    return np.stack([np.cross(d, n), d, n], 1)


class Told(dict):
    """The bones of a moment, and what they were laid from."""
    said = None


class Rime(Water):
    begins = None

    def __init__(self, k):
        self.k, self.at, self.par, self.order, self.runs = k, {}, {}, [], {}
        b = self.bone
        b("body", (0, 0, 0), "")
        b("sway_trunk", TRUNK, "body")
        b("sway_tail", TAIL, "sway_trunk")
        for n, at in SLABS.items():
            b("sway_" + n, at, "sway_trunk")
        b("sway_brow", (0, 32, .4), "sway_trunk")
        b("sway_crown", CROWN, "sway_brow")
        b("sway_king", HIPS, "sway_trunk")
        b("head", NECK, "sway_king")
        b("sway_mantle", (0, 22.4, .6), "sway_king")
        b("sway_lids", NECK + (0, 3, 2), "head")
        for sd, sg in (("_l", 1), ("_r", -1)):
            m = V3(sg, 1, 1)
            b("sway_kthigh" + sd, KING["thigh"] * m, "sway_king")
            b("sway_kshin" + sd, KING["shin"] * m, "sway_kthigh" + sd)
            b("sway_karm" + sd, KING["arm"] * m, "sway_king")
            b("sway_kfore" + sd, KING["fore"] * m, "sway_karm" + sd)
        self.F0 = {}
        for sd, sg in (("_l", 1), ("_r", -1)):
            m = V3(sg, 1, 1)
            s, e, w = SHOULDER * m, ELBOW * m, WRIST * m
            self.F0[sd] = frame_of(w - e, (0, 0, 1)), frame_of(e - s, (0, 1, 0))
            b("sway_upper" + sd, s, "sway_trunk")
            b("sway_fore" + sd + "0", e, "sway_upper" + sd)
            for i, f in enumerate(BREAKS):
                b("sway_fore%s%d" % (sd, i + 1), e + (w - e) * f, "sway_fore%s%d" % (sd, i))
            b("sway_hand" + sd, w, "sway_fore%s2" % sd)
        e, w = self.at["sway_fore_r0"], self.at["sway_hand_r"]
        for i in range(3):
            b("sway_crack%d" % i, e + (w - e) * (.08 + .33 * i), "sway_fore_r%d" % i)
        for i in range(SPLINTERS):
            b("sway_splinter%d" % i, e + (w - e) * (BREAKS[0] + .02 + .02 * i), "sway_fore_r0")
        b("sway_stump", self.at["sway_upper_r"], "sway_trunk")         # what is left at the shoulder: it goes with the arm, and is inside it
        for n in self.order:
            k.bone(n, self.at[n], self.par[n])

    # ---- one moment
    USUAL = dict(trunk=(0, 27, 0), lean=(0, 0, 0), tip=(0, 0, 0), brow=(0, 0, 0), head=(0, 0, 0), lids=(0,), left=tuple(WRIST), right=(-17, 5.2, 5), pole_l=(.75, .8, -.4), pole_r=(-.75, .8, -.4), front_l=(0, 0, 1), front_r=(0, 0, 1),
                 flat_l=(1,), flat_r=(1,), turn_l=(0,), turn_r=(0,), spin=(0,), crack=(0, 0, 0), mantle=(0, 0, 0), king=(0, 0, 0, 0, 0, 0), sunk=(0,))

    def state(self, free=None, limbs=None, **said):
        """trunk, lean: where the block is and how it is turned; tip: (x, z, 1) where its icicle stands on the floor, if it does: then that says how high the block is.
        left, right: the wrists, in the hall; pole: where the elbow goes; front: where the front of the forearm looks; flat: 1 the hand lies on the floor, 0 it goes on in the line of the arm, turned about the upright by `turn`.
        spin: all of it turned about where it stands. brow: the ice over his head; head: his own. crack: how far each length of the right arm is cracked.
        king: (moved x y z, turned) from how he hangs; limbs: his own joints; free: {bone: (how far, place, turn)} what is no longer frozen to anything; sunk: 1 and the floor does not hold that up."""
        p = {n: np.atleast_1d(np.array(said.pop(n, v), float)) for n, v in self.USUAL.items()}
        assert not said, said
        for n, v in HANGS.items():
            p["k_" + n] = np.array((limbs or {}).get(n, v), float)
        for n, (w, at, turn) in (free or {}).items():
            p["free " + n] = np.array([w, *at, *turn], float)
        return self.solve(p)

    def between(self, A, B, w):
        if w in (0, 1):
            return (A, B)[int(w)]
        a, b, p = A.said, B.said, {}
        for n in list(a) + [n for n in b if n not in a]:
            u, v = a.get(n), b.get(n)
            if u is None:
                u = np.concatenate([[0.0], v[1:]])
            if v is None:
                v = np.concatenate([[0.0], u[1:]])
            p[n] = u + (v - u) * w
        return self.solve(p)

    soles = {}                                                         # bone: all points of it from its joint (known when the pieces are made)

    def low(self, S, n):
        return float((self.soles[n] @ S[n][1].T)[:, 1].min()) + S[n][0][1]

    def solve(self, p):
        """Nothing goes into the floor: a hand that would is held higher, a piece that has come off lies on it."""
        said, S = p, self.laid(p)
        for _ in range(4):
            sunk = {sd: self.low(S, "sway_hand_" + sd[0]) for sd in ("left", "right") if self.soles and not (sd == "right" and p["sunk"][0])}
            if all(v > -.15 for v in sunk.values()):
                break
            p = {n: v + (0, max(0.0, .1 - sunk[n]), 0) if n in sunk else v for n, v in p.items()}
            S = self.laid(p)
        S.said = said
        return S

    def laid(self, p):
        rot, at = falls.rot, self.at
        S = Told(body=(V3(0, 0, 0), np.eye(3)))
        S.said = p

        def put(n, P, R):
            q = p.get("free " + n)
            if q is not None and q[0] > 0:
                P, R = P + (q[1:4] - P) * q[0], falls.between(R, rot(q[4:7]), q[0])
                v = self.soles.get(n + "+" if n + "+" in self.soles and "free " + n.replace("fore", "hand")[:-1] not in p else n)
                if v is not None:
                    P = P + V3(0, max(0.0, -P[1] - float((v @ R.T)[:, 1].min())) * (1 - min(1.0, p["sunk"][0])), 0)
            S[n] = (P, R)

        def on(n, par, R=None):
            """n stays where it is on the other, turned in it by R."""
            P, Q = S[par]
            put(n, P + Q @ (at[n] - at[par]), Q if R is None else Q @ R)
        T, Rt = p["trunk"].copy(), rot(p["lean"])
        J = Rt @ (TAIL - TRUNK)
        tx, tz, tw = p["tip"]
        if tw > 0:
            j = T + J
            y = .7 + math.sqrt(max(9.0, TAIL_L ** 2 - (j[0] - tx) ** 2 - (j[2] - tz) ** 2)) - J[1]
            T[1] += (y - T[1]) * min(1, tw)
        put("sway_trunk", T, Rt)
        d = unit(Rt @ unit(TIP - TAIL) * .35 + V3(0, -.65, 0))         # it hangs, as far as ice can
        if tw > 0:
            d = unit(d + (unit(V3(tx, .7, tz) - (T + J)) - d) * min(1, tw))
        fr = Rt @ V3(0, 0, 1)
        put("sway_tail", T + J, frame_of(d, fr) @ frame_of(TIP - TAIL, (0, 0, 1)).T)
        for n in SLABS:
            on("sway_" + n, "sway_trunk")
        on("sway_brow", "sway_trunk", rot(p["brow"]))
        on("sway_crown", "sway_brow")
        P, Q = S["sway_trunk"]
        put("sway_king", P + Q @ (at["sway_king"] - TRUNK + p["king"][:3]), Q @ rot(p["king"][3:]))
        on("head", "sway_king", rot(p["head"]))
        on("sway_mantle", "sway_king", rot(p["mantle"]))
        P, Q = S["head"]
        S["sway_lids"] = (P + Q @ (at["sway_lids"] - at["head"] - V3(0, 0, .75) * (1 - p["lids"][0])), Q)
        for sd in ("_l", "_r"):
            for n, m, par in (("kthigh", "thigh", "king"), ("kshin", "shin", "kthigh"), ("karm", "arm", "king"), ("kfore", "fore", "karm")):
                on("sway_" + n + sd, "sway_" + par + (sd if par != "king" else ""), rot(p["k_" + m + sd]))
        for sd, wr in (("_l", p["left"]), ("_r", p["right"])):
            s = T + Rt @ (at["sway_upper" + sd] - TRUNK)
            D = wr - s
            L = float(np.linalg.norm(D))
            if not FORE - UPPER + .2 < L < FORE + UPPER - .2:
                L1 = min(max(L, FORE - UPPER + .25), FORE + UPPER - .25)
                if abs(L1 - L) > .6:
                    self.short = max(getattr(self, "short", 0), abs(L1 - L))
                wr, L = s + D / L * L1, L1
            u = unit(D)
            a = (UPPER ** 2 - FORE ** 2 + L * L) / (2 * L)
            q = unit(p["pole" + sd] - u * (p["pole" + sd] @ u))
            e = s + u * a + q * math.sqrt(max(0.0, UPPER ** 2 - a * a))
            Ff, Fu = self.F0[sd]
            front = p["front" + sd]
            put("sway_upper" + sd, s, frame_of(e - s, Rt @ V3(0, 1, 0)) @ Fu.T)
            if sd == "_r":
                put("sway_stump", s, frame_of(e - s, Rt @ V3(0, 1, 0)) @ Fu.T)
            put("sway_fore" + sd + "0", e, frame_of(wr - e, front) @ Ff.T)
            for i in (1, 2):
                on("sway_fore%s%d" % (sd, i), "sway_fore%s%d" % (sd, i - 1))
            h = "sway_hand" + sd
            on(h, "sway_fore%s2" % sd)
            fl = p["flat" + sd][0]
            if fl > 0 and ("free sway_fore%s2" % sd not in p or p["free sway_fore%s2" % sd][0] <= 0):
                S[h] = (S[h][0], falls.between(S[h][1], rot((0, p["turn" + sd][0], 0)), fl))
        n0 = self.F0["_r"][0]
        for i in range(3):
            on("sway_crack%d" % i, "sway_fore_r%d" % i)
            P, Q = S["sway_crack%d" % i]
            S["sway_crack%d" % i] = (P + Q @ n0 @ V3(0, 0, 1.0) * (p["crack"][i] - 1), Q)
        for i in range(SPLINTERS):
            on("sway_splinter%d" % i, "sway_fore_r0")
        if p["spin"][0]:
            R = rot((0, p["spin"][0], 0))
            for n in self.order[1:]:
                S[n] = (R @ S[n][0], R @ S[n][1])
        return S

    def pose(self, S, near=None):
        return super().pose(S, near or self.begins)

    def goes_on(self, name, after, moments, cycle, **kw):
        self.begins = self.k.clips[after]["keys"][-1]["pose"]
        self.keys(name, moments, cycle, **kw)
        self.begins = None


# ------------------------------------------------------------------ what it is made of

def _ice(k, name, bone, a, b, w, h, rnd, up=(0, 0, 1), mat="ice", tip=.35, root=.8, n=4, bend=.0, rough=.14, **kw):
    """One crystal, of no even width, its end broken off aslant. w, h: half its breadth and half its depth."""
    a, b = np.array(a, float), np.array(b, float)
    d = unit(b - a)
    F = frame_of(d, up)
    j = lambda q: rnd.uniform(-q, q)                                   # noqa: E731
    pts, L = [], float(np.linalg.norm(b - a))
    for i in range(n + 1):
        t = i / n
        t = t ** .85
        s = root + (1 - root) * min(1, t * 3.4) if t < .3 else 1 if t < .62 else 1 + (tip - 1) * ((t - .62) / .38) ** 1.25
        off = F[:, 0] * (j(rough) * w + bend * math.sin(t * math.pi)) + F[:, 2] * j(rough) * h if 0 < i else 0
        pts.append(list(a + d * L * t + off) + [w * s * (1 + j(rough)), h * s * (1 + j(rough))])
    if tip < .7:                                                       # the break
        pts[-1][:3] = list(np.array(pts[-1][:3]) + F[:, 0] * w * j(.5) + F[:, 2] * h * j(.4))
    return k.tube(name, mat, bone, pts, up=list(F[:, 2]), lopsided=True, **kw)


def _arm(k, D, sd, sg, rnd):
    """Upper arm, elbow, three lengths of forearm and what it stands on: long crystals frozen side by side."""
    m = V3(sg, 1, 1)
    s, e, w = SHOULDER * m, ELBOW * m, WRIST * m
    U, F = D.F0[sd][1], D.F0[sd][0]
    up = "sway_upper" + sd
    _ice(k, "arm%s_u0" % sd, up, s - U @ V3(0, 2.6, 0), e + U @ V3(0, 1.0, 0), 2.7, 2.7, rnd, up=U[:, 2], tip=.85, mat="ice")
    for i, (x, z, l0, l1, r_) in enumerate(((1.9, 1.0, -.5, 11.5, 1.3), (-1.8, .8, 1, 10, 1.25), (.3, -2.0, 0, 12.6, 1.4), (-1.2, -1.6, 2, 9, 1.0))):
        _ice(k, "arm%s_u%d" % (sd, i + 1), up, s + U @ V3(x, l0, z), e + U @ V3(x * .9, l1 - UPPER, z), r_, r_, rnd, up=U[:, 0], mat="ice" if i % 2 else "old")
    for i, (t, L, r_) in enumerate(((.18, 4.6, .62), (.40, 7.4, .72), (.62, 5.2, .60), (.84, 8.6, .74))):      # it has hung long enough to drip
        p = s + (e - s) * t + V3(0, -1.2, .9 * (-1) ** i)
        _ice(k, "arm%s_d%d" % (sd, i), up, p, p + V3(rnd.uniform(-.4, .4), -L * (1.12 if sg < 0 else .94), rnd.uniform(-.3, .3)), r_, r_, rnd, up=(1, 0, 1), tip=.12, root=1.0, n=3, mat=("ice", "pale", "old", "ice")[i])
    f0 = "sway_fore%s0" % sd
    # the elbow stands up over the joint: broken stumps, the outer one highest
    for i, (x, z, h, r_) in enumerate(((.6 * sg, -.4, 5.6, 1.7), (2.3 * sg, .7, 3.4, 1.2), (-1.7 * sg, -1.0, 3.6, 1.2), (.4, 1.9, 2.2, 1.2))):
        _ice(k, "arm%s_e%d" % (sd, i), f0, e + F @ V3(x * .7, 4, z * .8), e + F @ V3(x * 1.25, -h, z * 1.2), r_, r_ * .85, rnd, up=F @ V3(1, 0, 1 - i * .5), tip=.18, n=3, mat=("ice", "old", "pale", "deepice")[i])
    W = (2.15, 1.95, 1.65, 1.35)                                       # half its breadth at the elbow, at the breaks, at the wrist
    cuts = (0,) + BREAKS + (1,)
    at_ = lambda f, x=0, z=0: e + (w - e) * f + F @ V3(x, 0, z)        # noqa: E731
    for q in range(3):
        b, f, g = "sway_fore%s%d" % (sd, q), cuts[q], cuts[q + 1]
        w0, w1 = W[q], W[q + 1]
        k.tube("arm%s_f%d" % (sd, q), "ice", b, [list(at_(f - .02)) + [w0 * .86, w0 * .8]] + [list(at_(f + (g - f) * t, rnd.uniform(-.2, .2), rnd.uniform(-.15, .15))) + [(w0 + (w1 - w0) * t) * c * .84, (w0 + (w1 - w0) * t) * c] for t, c in ((.12, 1), (.42, .92), (.70, 1.0), (.93, .98))] + [list(at_(g + .012)) + [w1 * .8, w1 * .72]], up=list(F[:, 2]), lopsided=True)
        c = (w0 + w1) / 2
        rows = ((78, .02, .80, .52), (118, .30, 1.13, .42), (165, -.05, .74, .56), (205, .26, 1.16, .50), (248, .04, .86, .46), (292, .36, 1.12, .44), (322, .10, .62, .30), (40, .42, 1.05, .30))
        for i, (deg, t0, t1, r_) in enumerate(rows):                   # none on its face: that is where one looks along it
            a = math.radians(deg * sg + rnd.uniform(-9, 9))
            o = V3(math.sin(a), 0, math.cos(a))
            u = F @ falls.rot((0, math.degrees(a) + 45 + rnd.uniform(-14, 14), 0)) @ V3(0, 0, 1)
            flare = rnd.uniform(.15, .55) if (i + q) % 2 else -.04  # some have come away at the end
            _ice(k, "arm%s_f%d%d" % (sd, q, i), b, at_(f + (g - f) * t0) + F @ o * c * .88, at_(f + (g - f) * t1) + F @ o * c * (.86 + flare), r_ * c, r_ * c * .8, rnd, up=u, mat=("ice", "old", "pale", "ice", "deepice")[(i * 2 + q) % 5], tip=.08, root=.35, rough=.12)
    for i, (f, deg, L, r_) in enumerate(((.10, 60, 6.6, .85), (.24, 150, 7.6, .9), (.46, 100, 6.0, .75), (.60, 215, 6.4, .8), (.80, 75, 4.6, .65))):      # splinters that stand off
        a = math.radians((deg + (17 if sg > 0 else 0)) * sg)
        o = F @ V3(math.sin(a), 0, math.cos(a))
        q = 0 if f < BREAKS[0] else 1 if f < BREAKS[1] else 2
        _ice(k, "arm%s_s%d" % (sd, i), "sway_fore%s%d" % (sd, q), at_(f) + o * 1.2, at_(f) + o * 3.9 - F[:, 1] * L * (.75 if i % 2 else -.65), r_, r_ * .7, rnd, up=F[:, 1] + o, tip=.10, root=1.0, n=3, mat=("pale", "ice", "deepice", "old", "ice")[i])
    # what hangs from it, longest where the arm is oldest
    h = "sway_hand" + sd
    k.tube("arm%s_wrist" % sd, "deepice", h, [list(w + V3(0, 2.2, 0)) + [1.1, 1.1], list(w + V3(0, .2, .2)) + [1.6, 1.5], list(w - V3(0, 2.0, -.4)) + [1.9, 1.7], list(w - V3(0, 4.2, -.4)) + [1.2, 1.1]], up=[.5, 0, 1], lopsided=True)
    for i, (a, x, L, r_) in enumerate(((-80, 2.4, 3.6, .95), (-30, 2.7, 4.9, 1.05), (12, 2.9, 4.6, 1.2), (58, 2.5, 4.9, 1.0), (105, 2.2, 3.9, .9), (160, 2.6, 4.7, 1.15), (212, 2.3, 4.0, 1.0))):      # not a hand: a bundle of icicles, set down again and again until it splayed
        a = math.radians(a * sg)
        o = V3(math.sin(a), 0, math.cos(a))
        k.tube("arm%s_t%d" % (sd, i), ("ice", "old", "pale", "deepice", "old", "ice", "deepice")[i], h, [list(w + o * .7 + V3(0, 2.8 - i % 3 * .7, 0)) + [r_ * .7, r_ * .7], list(w + o * x * .72 - V3(0, L * .12, 0)) + [r_ * 1.05, r_], list(w + o * x * 1.04 - V3(0, L * .55, 0)) + [r_ * .62, r_ * .60], list(w + o * x * 1.22 - V3(0, L, 0)) + [.14, .14]], up=list(o + V3(o[2], 0, -o[0]) * .8), lopsided=True)


def _block(k, D, rnd):
    """The ice he hangs in: high shoulders, two flanks and a back about an open niche, and one icicle below."""
    I = lambda nm, b, *a, **q: _ice(k, nm, "sway_" + b, *a, rnd=rnd, **q)      # noqa: E731
    for i, (x, z, y1, y0, w, h) in enumerate(((0, -3.6, 36.5, 9.5, 3.4, 2.4), (-3.9, -3.3, 34.6, 12.6, 2.2, 2.5), (4.0, -3.0, 35.4, 14.8, 2.3, 2.3), (-1.8, -5.6, 33.2, 17.5, 1.7, 1.3), (2.4, -5.4, 31.0, 19.5, 1.5, 1.4))):
        I("back%d" % i, "back", (x, y1, z), (x * .55, y0, z * .75), w, h, mat="deep" if i == 0 else "old" if i in (2, 3) else "ice", root=.7)
    for sd, sg, rows in (("_l", 1, ((5.7, .6, 33.4, 11.2, 1.9, 2.5), (4.6, 3.2, 31.6, 14.6, 1.25, 1.4), (7.0, -.4, 32.6, 18.0, 1.2, 1.9))), ("_r", -1, ((5.6, .6, 33.0, 13.4, 2.0, 2.4), (4.7, 3.1, 30.0, 17.4, 1.2, 1.3), (6.9, .4, 33.0, 20.6, 1.3, 1.8), (4.3, 4.0, 24.0, 12.6, .8, .9)))):
        for i, (x, z, y1, y0, w, h) in enumerate(rows):
            I("flank%s_%d" % (sd, i), "flank" + sd, (x * sg, y1, z), (x * sg * .62, y0, z * .8), w, h, mat="old" if i == 1 else "ice")
        for i, (x, z, y0, y1, w) in enumerate(((5.6, -1.6, 30.0, 38.2 - (sg < 0) * 1.6, 2.7), (8.0, -2.4, 29.6, 35.4 + (sg < 0) * 1.2, 1.9), (3.6, -3.4, 30.6, 38.6 - (sg > 0) * 1.4, 2.0), (6.4, 1.2, 29.4, 34.6, 1.8))):
            I("peak%s_%d" % (sd, i), "peak" + sd, (x * sg, y0, z), ((x + .7) * sg, y1, z - .5), w, w * .95, tip=.62, n=3, mat="old" if i == 2 else "ice")
    k.tube("tail0", "ice", "sway_tail", [[0, 17.6, .2, 3.9, 2.7], [0, 14.6, .3, 3.4, 2.7], [.1, 10.4, .5, 2.2, 2.0], [-.1, 6.0, .3, 1.35, 1.25], [.1, 2.8, .5, .75, .7], [0, .7, .4, .2, .2]], up=[0, 0, 1], lopsided=True)
    for i, (x, z, y1, y0, w) in enumerate(((2.3, .6, 16.6, 5.4, 1.2), (-2.2, .9, 16.8, 7.4, 1.25), (.5, -1.9, 17, 4.2, 1.3), (-.9, 2.0, 13.8, 8.6, .8))):
        I("tail%d" % (i + 1), "tail", (x, y1, z), (x * .3, y0, z * .45 + .2), w, w, mat="old" if i % 2 else "ice", tip=.25)
    for n, a, b_, w in (("bar_a", (2.5, 33.6, 4.7), (1.5, 17.0, 5.2), .62), ("bar_b", (-3.3, 32.8, 4.6), (-2.5, 21.4, 5.4), .55)):
        I(n, n, a, b_, w, w * .9, tip=.2, root=1.0, n=4, mat="ice")
    I("bar_a2", "bar_a", (3.4, 32.0, 4.4), (3.2, 23.6, 4.9), .5, .45, tip=.2, root=1)
    # ---- over his head: a cowl of it, and what stands up inside the crown
    I("cowl0", "brow", (0, 30.0, -1.6), (.2, 37.4, -1.2), 3.3, 1.7, tip=.86, n=3, mat="deep")
    for sg in (1, -1):
        I("cowl%d" % (2 + sg), "brow", (sg * 3.3, 30.0, .9), (sg * 2.7, 37.4, .9), .95, 1.8, tip=.8, n=3)
        I("cowl%d" % (6 + sg), "brow", (sg * 3.0, 31.4 + .8 * sg, 2.9), (sg * 2.5, 36.8, 3.0), .62, .9, tip=.9, n=3, mat="old")
    I("cap0", "brow", (0, 35.7, 1.6), (.3, 40.4, 1.2), 2.75, 2.75, tip=.62, n=3, root=.98)
    I("cap1", "brow", (-1.4, 36.2, .6), (-2.0, 41.6, -.2), 1.3, 1.3, tip=.5, n=3, mat="old")
    I("cap2", "brow", (1.3, 36.2, 2.2), (1.7, 39.6, 2.6), 1.2, 1.1, tip=.5, n=3)
    for i, (a, y0, y1, w) in enumerate(((-34, 37.4, 33.9, .42), (-12, 37.3, 35.0, .36), (17, 37.5, 34.4, .45), (40, 37.4, 33.2, .40), (104, 38.2, 33.0, .7), (-118, 38.3, 32.2, .75), (170, 38.0, 33.6, .8))):      # frozen over the crown, and dripped from it
        o = V3(math.sin(math.radians(a)), 0, math.cos(math.radians(a)))
        I("drip%d" % i, "brow", CROWN * (1, 0, 1) + o * 3.15 + V3(0, y0, 0), CROWN * (1, 0, 1) + o * 3.25 + V3(0, y1, 0), w, w, up=o, tip=.18, n=3, root=.7)


def _crown(k):
    """Made for a head that was larger than his already when he got it. Old pale gold gone green, tall leaves, one of them broken off."""
    R, y = 2.95, CROWN[1]
    c = "sway_crown"
    n = 14
    ring = lambda q, h, w, t: [[CROWN[0] + math.sin(math.tau * i / n) * q, y + h, CROWN[2] + math.cos(math.tau * i / n) * q, w, t] for i in range(n + 1)]      # noqa: E731
    k.tube("crown", "gold", c, ring(R, 0, .15, .74), caps=[False, False], lopsided=True)
    k.tube("crown_rim0", "gold", c, ring(R + .04, .74, .26, .15), caps=[False, False], lopsided=True)
    k.tube("crown_rim1", "gold", c, ring(R + .04, -.72, .27, .17), caps=[False, False], lopsided=True)
    for i in range(8):
        a = math.tau * (i + .5) / 8
        o, s = V3(math.sin(a), 0, math.cos(a)), V3(math.cos(a), 0, -math.sin(a))
        tall = (3.0, 2.5, 3.3, 2.6, 3.1, 1.0, 3.2, 2.5)[i]
        p = lambda q, h, z=0: list(CROWN + o * (R + .05 + q) + s * z + V3(0, h, 0))      # noqa: E731
        lean = .30 if i in (1, 6) else .12
        k.tube("crown_leaf%d" % i, "gold", c, [p(0, .7) + [.36, .15], p(lean * .4, .9 + tall * .30) + [.30, .13], p(lean * .8, .9 + tall * .58, .05) + [.62, .13], p(lean * 1.4, .8 + tall, .1) + ([.08, .07] if tall > 1.2 else [.5, .1])], up=list(o), lopsided=True)
        if i not in (2, 5):
            k.tube("crown_stone%d" % i, "stone", c, [p(-.02, .0) + [.40, .34], p(.24, 0) + [.24, .20]], up=[0, 1, 0], lopsided=True)


def _king(k):
    """A small old man, dried by the cold, in what was a king's mantle."""
    x0, hz = 0, 2.35
    hy = 33.15
    H = "head"
    k.slices("skull", "skin", H, [(hy + 2.15, 0, hz - .35, .95, 1.1), (hy + 1.5, 0, hz - .2, 1.52, 1.72), (hy + .55, 0, hz - .05, 1.62, 1.86), (hy - .25, 0, hz, 1.46, 1.74), (hy - .95, 0, hz + .1, 1.16, 1.58), (hy - 1.75, 0, hz + .3, .80, 1.26), (hy - 2.05, 0, hz + .35, .52, .9)], c=.55, top=.82)
    fz = hz + 1.78
    k.along("browbone", "skin", H, [(fz - .75, 0, hy + .72, 1.40, .30), (fz + .14, 0, hy + .62, 1.16, .20)])
    k.along("nose", "skin", H, [(fz - .5, 0, hy + .20, .20, .50), (fz + .34, 0, hy - .22, .22, .30), (fz + .52, 0, hy - .36, .18, .12)])
    k.along("cheek_l", "skin", H, [(fz - 1.1, 1.05, hy - .30, .38, .24), (fz - .14, .82, hy - .36, .30, .16)])
    k.along("socket_l", "dark", H, [(fz - .9, .66, hy + .08, .46, .42), (fz + .035, .66, hy + .08, .38, .31)])
    k.along("eye_l", "glow", H, [(fz - .5, .60, hy + .06, .11, .09), (fz + .07, .60, hy + .06, .10, .08)])
    k.along("eyelid_l", "skin", "sway_lids", [(fz - .7, .62, hy + .12, .46, .36), (fz + .16, .62, hy + .08, .42, .32)])
    k.along("mouth", "dark", H, [(fz - .6, 0, hy - 1.08, .56, .26), (fz + .03, 0, hy - 1.08, .44, .22)])
    # beard and hair, frozen as the wind had them: to his right
    for i, (x, w, L, dx) in enumerate(((0, .52, 4.6, -.9), (.72, .40, 3.6, -.5), (-.74, .42, 4.0, -.9))):
        k.tube("beard%d" % i, "hair", H, [[x, hy - 1.15, fz - .55, w * .8, .40], [x + dx * .2, hy - 2.1, fz - .10, w, .46], [x + dx * .6, hy - 1.2 - L * .62, fz - .1, w * .72, .34], [x + dx, hy - 1.2 - L, fz + .1, .12, .10]], up=[0, 0, 1], lopsided=True)
    k.along("teeth", "tooth", H, [(fz - .5, 0, hy - .93, .40, .09), (fz + .06, 0, hy - .93, .32, .08)])
    for i, (x, z, L) in enumerate(((1.5, .1, 4.6), (-1.5, .2, 4.0), (1.15, -1.2, 5.0), (-1.1, -1.3, 5.2), (0, -1.7, 5.4))):
        k.tube("lock%d" % i, "hair", H, [[x * .8, hy + 1.5, hz + z * .9, .55, .42], [x * 1.12, hy + .1, hz + z * 1.1, .56, .36], [x * 1.12 - .2, hy - L * .5, hz + z * 1.15, .46, .28], [x - .5, hy + 1 - L, hz + z * 1.1, .14, .12]], up=[x, 0, z * 1.2 + .01], lopsided=True)
    K = "sway_king"
    k.tube("neck", "skin", H, [[0, 29.8, 1.9, .62, .60], [0, 31.6, 2.3, .55, .55]], up=[0, 0, 1])
    k.slices("tunic", "tunic", K, [(30.2, 0, 1.7, 1.2, .95), (29.3, 0, 1.6, 2.25, 1.25), (26.4, 0, 1.6, 1.85, 1.25), (23.4, 0, 1.6, 1.45, 1.05), (21.2, 0, 1.6, 1.75, 1.20), (18.6, 0, 1.8, 2.1, 1.35)], c=.5, two_sided=True, caps=[True, False])
    k.slices("belt", "belt", K, [(23.9, 0, 1.6, 1.60, 1.2), (23.0, 0, 1.6, 1.58, 1.18)], c=.5)
    k.block("buckle", "gold", K, (0, 23.45, 2.82), (.42, .42, .10))
    k.slices("mantle", "mantle", K, [(30.5, 0, 1.25, 1.35, 1.0), (29.6, 0, 1.2, 2.75, 1.45), (27.4, 0, .9, 2.85, 1.35), (23, 0, .5, 2.5, 1.0), (21.6, 0, .4, 2.5, .95, {"bone": "sway_mantle"}), (18.6, 0, .3, 2.6, .9, {"bone": "sway_mantle"}), (15.6, 0, .2, 2.4, .7, {"bone": "sway_mantle"})], c=.5, two_sided=True, caps=[True, False], only=[0, 1, 2, 3, 4, 5, 6, 7])
    k.tube("collar", "fur", K, ring_pts(0, 29.95, 1.55, 1.95, 1.5, .52, 10), caps=[False, False], lopsided=True)
    k.block("clasp", "gold", K, (0, 29.4, 3.15), (.5, .5, .16), c=.15)
    for sd in ("l",):
        k.tube("kthigh_l", "hose", "sway_kthigh_l", [[1.0, 21.6, 1.8, .95, .95], [1.15, 18.6, 2.4, .78, .80], [1.35, 16.0, 3.0, .62, .66]], up=[0, 0, 1])
        k.tube("kshin_l", "hose", "sway_kshin_l", [[1.35, 16.6, 3.0, .60, .64], [1.4, 14.2, 2.6, .60, .66], [1.4, 11.6, 2.3, .38, .40]], up=[0, 0, 1])
        k.tube("kfoot_l", "skin", "sway_kshin_l", [[1.4, 11.8, 2.1, .44, .50], [1.45, 10.7, 2.5, .50, .42], [1.5, 9.2, 3.1, .56, .26], [1.5, 8.5, 3.3, .40, .14]], up=[0, 0, 1])
        k.tube("karm_l", "tunic", "sway_karm_l", [[2.1, 29.4, 1.6, .86, .86], [2.7, 27.2, 1.55, .74, .74], [3.1, 24.4, 1.5, .62, .62]], up=[0, 0, 1])
        k.tube("kfore_l", "tunic", "sway_kfore_l", [[3.1, 24.9, 1.5, .62, .62], [3.05, 22.8, 1.6, .60, .66], [3.0, 21.0, 1.6, .74, .78]], up=[0, 0, 1])
        k.tube("khand_l", "skin", "sway_kfore_l", [[3.0, 21.2, 1.6, .34, .34], [3.0, 20.2, 1.7, .55, .28], [3.0, 19.3, 1.8, .50, .22], [3.0, 18.2, 1.8, .34, .14]], up=[0, 0, 1])


def ring_pts(x, y, z, rx, rz, w, n):
    return [[x + math.sin(math.tau * i / n) * rx, y, z + math.cos(math.tau * i / n) * rz, w, w * .8] for i in range(n + 1)]


def _cracks(k, D, rnd):
    """What runs down the arm before it breaks: black, with a white lip. It lies inside until then."""
    e, w = D.at["sway_fore_r0"], D.at["sway_hand_r"]
    F = D.F0["_r"][0]
    W = (2.15, 1.95, 1.65, 1.35)
    cuts = (0,) + BREAKS + (1,)
    for q in range(3):
        way = [(0, -.30), (.13, .12), (.30, -.42), (.38, .06), (.52, .50), (.70, .10), (.83, -.38), (1, -.30)]
        p = lambda t, x, lift=0: list(e + (w - e) * (cuts[q] + (cuts[q + 1] - cuts[q]) * t) + F @ V3(1, 0, 0) * x * (W[q] + (W[q + 1] - W[q]) * t) + F[:, 2] * ((W[q] + (W[q + 1] - W[q]) * t) * .99 + .12 + lift))      # noqa: E731
        forks = (((.30, -.42), (.42, -.62), (.49, -.60)), ((.52, .50), (.46, .72)), ((.83, -.38), (.72, -.66), (.66, -.62)))
        for m, r_, lift in (("lip", .36, 0), ("crack", .19, .10)):
            k.tube("%s_%d" % (m, q), m, "sway_crack%d" % q, [p(t, x, lift) + [r_ * (.7 + rnd.random() * .7), .2] for t, x in way], up=list(F[:, 2]), lopsided=True)
            for i, fork in enumerate(forks[q:] if q < 2 else forks[:1]):
                k.tube("%s_%d%d" % (m, q, i), m, "sway_crack%d" % q, [p(t, x, lift) + [r_ * (.8 - .3 * j), .2] for j, (t, x) in enumerate(fork)], up=list(F[:, 2]), lopsided=True)
    for i, (x, z, L, r_) in enumerate(((.5, .5, 7, .85), (-.7, .2, 9, .8), (.1, -.7, 5.5, .9))):
        a = e + (w - e) * (BREAKS[0] - .06) + F @ V3(x, 0, z)
        _ice(k, "splinter%d" % i, "sway_splinter%d" % i, a, a + F @ V3(x * .3, L, z * .3), r_, r_, rnd, up=F[:, 2], tip=.15, n=3, mat="ice")


def _broken(k, D, rnd):
    """Where the right arm was: the shoulder it broke from, clear and dark within, pale at the edge. The arm hides it while there is one."""
    s = SHOULDER * V3(-1, 1, 1)
    U = D.F0["_r"][1]
    q = lambda x, l, z: s + U @ V3(x, l, z)                            # noqa: E731
    k.tube("broken_a", "ice", "sway_stump", [list(q(0, -2.4, 0)) + [2.2, 2.2], list(q(0, 2.0, 0)) + [2.45, 2.4], list(q(0, 4.6, 0)) + [2.3, 2.2]], up=list(U[:, 2]), lopsided=True)
    k.tube("broken_b", "deep", "sway_stump", [list(q(0, 3.0, 0)) + [1.75, 1.7], list(q(0, 4.95, 0)) + [1.6, 1.55]], up=list(U[:, 2]), lopsided=True)
    for i in range(8):
        a = math.tau * i / 8 + rnd.uniform(-.2, .2)
        o = V3(math.sin(a), 0, math.cos(a))
        L = (7.4, 5.4, 6.2, 5.0, 8.0, 5.5, 6.6, 5.1)[i]
        _ice(k, "broken_%d" % i, "sway_stump", q(o[0] * 2.0, 1.2, o[2] * 2.0), q(o[0] * 2.15, L, o[2] * 2.15), .95, .55, rnd, up=U @ o, mat=("pale", "lip", "ice", "lip", "pale", "ice", "pale", "lip")[i], tip=.14, root=1.0, n=3)


def boss_rime_wight():
    k = Kit("boss_rime_wight", "The rime wight: a king who died in the snow, small and old, and the ice took him up and went on. It walks on its two arms and swings him between them like the clapper of a bell. When an arm goes up, look along it: if a crack runs down, the blow will not come from there.", .24)
    for m, kd, f in (("ice", "crystal", dict(grain=.08, streak=5, top=.16, under=.30, edge=.12)), ("old", "crystal", dict(grain=.10, streak=4, top=.14, under=.28, edge=.10)), ("pale", "crystal", dict(grain=.08, streak=5, top=.14, under=.30, edge=.12)), ("deepice", "crystal", dict(grain=.10, streak=4, top=.16, under=.26, edge=.08)), ("deep", "matte", dict(grain=.10, streak=4, top=.10, under=.24, edge=.06)), ("lip", "matte", dict(grain=.05)), ("crack", "matte", dict(grain=0, top=0, under=0, edge=0)),
                     ("gold", "metal", dict(grain=.12, streak=2, top=.12, under=.22, edge=.12)), ("stone", "chitin", dict(grain=.05)), ("skin", "leather", dict(grain=.08, streak=3, top=.08, under=.22, edge=.06)), ("dark", "matte", dict(grain=0, top=0, under=0, edge=0)), ("glow", "glow", dict(grain=0, top=0, under=0, edge=0)),
                     ("hair", "hair", dict(grain=.12, streak=5, top=.08, under=.2)), ("tunic", "cloth", dict(grain=.10, streak=3)), ("mantle", "cloth", dict(grain=.12, streak=4, under=.26)), ("fur", "hair", dict(grain=.16, streak=3)), ("tooth", "matte", dict(grain=.1)), ("belt", "leather", dict(grain=.08)), ("hose", "cloth", dict(grain=.10))):
        k.mat(m, kd, **f)
    k.colors.update({"ice": "#617a84", "ice_deep": "#2f4a57", "ice_lite": "#93abb2", "old": "#48595e", "pale": "#8b9ea2", "deepice": "#2e4854", "deep": "#1d2e36", "frost": "#c3cccc", "silt": "#45453f", "lip": "#dfe6e4", "crack": "#0a1216", "gold": "#7f7146", "gold_deep": "#4c4328", "green": "#4f7767", "stone": "#4a1419", "skin": "#55504a", "skin_deep": "#2c2521", "skin_lite": "#6f665b",
                     "dark": "#1a1412", "glow": "#c98a45", "hair": "#77756f", "hair_deep": "#4a4844", "tunic": "#3a332c", "tunic_deep": "#211d1a", "mantle": "#54211f", "mantle_deep": "#2c1213", "fur": "#4d443a", "belt": "#2b1f16", "tooth": "#8d8674", "hose": "#4a443b"})
    D = Rime(k)
    rnd = random.Random(23)
    _block(k, D, rnd)
    for sd, sg in (("_l", 1), ("_r", -1)):
        _arm(k, D, sd, sg, rnd)
    _king(k)
    _crown(k)
    _cracks(k, D, rnd)
    _broken(k, D, random.Random(31))
    ICE = ["back*", "flank*", "peak*", "tail*", "bar_*", "cowl*", "cap*", "drip*", "arm_*", "splinter*", "broken_*"]
    k.tint("ice_deep", .60, ICE, spots={"scale": 1.3, "stretch": [1, .10, 1], "min": .60, "seed": 3})                # it cracks and clears along its length
    k.tint("ice_lite", .55, ICE, spots={"scale": .9, "stretch": [1, .12, 1], "min": .68, "seed": 7})
    k.tint("silt", .65, ["back*", "flank*", "peak*", "tail*"], spots={"scale": 1.7, "stretch": [.22, 1.6, .22], "min": .70, "seed": 11})               # thin dirty years in it, as in every old glacier
    k.tint("ice_deep", .6, ["arm_*"], y=[-9, 8], soft=8)
    k.tint("frost", .62, ICE, n=[0, 1, 0], nmin=.62, spots={"scale": 1.0, "min": .50, "seed": 13})
    k.tint("frost", .55, ["peak*", "cap*", "cowl*", "back*", "arm_l_e*", "arm_r_e*"], y=[31, 99], spots={"scale": .8, "min": .64, "seed": 14}, soft=5)
    k.tint("gold_deep", .75, ["crown*", "clasp", "buckle"], spots={"scale": .8, "min": .56, "seed": 15})
    k.tint("green", .60, ["crown*"], spots={"scale": .9, "min": .62, "seed": 17})
    k.tint("skin_deep", .6, ["skull", "khand_*", "kfoot_*", "browbone", "cheek_*"], spots={"scale": .9, "min": .54, "seed": 19})
    k.tint("skin_deep", .75, ["skull"], z=[2.6, 99], y=[31.6, 32.7], ax=[.75, 1.5], soft=.3)                                       # his cheeks have gone in
    k.tint("skin_lite", .5, ["skull", "nose", "cheek_*", "browbone"], n=[0, 1, .4], nmin=.6)
    k.tint("hair_deep", .7, ["beard*", "lock*"], spots={"scale": .8, "stretch": [1, .2, 1], "min": .52, "seed": 21})
    k.tint("mantle_deep", .75, ["mantle"], spots={"scale": 1.6, "stretch": [1, .25, 1], "min": .52, "seed": 25})
    k.tint("tunic_deep", .7, ["tunic", "karm_*", "kfore_*", "hose"], spots={"scale": 1.1, "min": .55, "seed": 27})
    k.tint("frost", .55, ["mantle", "collar", "lock*", "tunic", "karm_*", "kfore_*", "khand_*", "kfoot_*", "kthigh_*"], n=[0, 1, .3], nmin=.5, spots={"scale": .7, "min": .52, "seed": 29})
    k.fringe(["mantle"], 17.4, 15.6)
    k.fringe(["tunic"], 19.6, 18.6)
    k.coats = {"frozen": {}}
    k.look = {"rim": .35, "glow_energy": 1.1, "eye_shine": .4}
    k.extra.update(grand=True, hot=["signature"], impact="stone", stature={"height": 2.7, "radius": .62, "length": 1.4, "clear": 0.0})
    k.life = {"body": "sway_trunk", "head": "head", "look": [["head", .35, .3, 0]], "points": {"head": {"bone": "head", "at": [0, 33.15, 4.2]}, "weapon_r": {"bone": "sway_hand_r", "at": [r(v) for v in D.at["sway_hand_r"] + V3(0, -3, 1)]}}}
    leaves(k, ["crown*"], "sway_crown", list(CROWN))
    arm = ["arm_r_*", "crack_*", "lip_*", "splinter*"]                 # and without the arm that broke (`a`: so that it does not count as a look of its own)
    k.coats["stump"] = {"paint": [{"mode": "cut", "parts": arm, "a": 1}]}
    k.coats["stump_taken"] = {"paint": [{"mode": "cut", "parts": arm + ["crown*"], "a": 1}]}
    _rime_clips(k, D)
    return k


# ------------------------------------------------------------------ what it does

def _rime_clips(k, D):
    S = D.state
    g = mk_ground(k)
    D.soles = {n: g.v[g.b == i] * 16 for i, n in enumerate(g.names) if (g.b == i).any()}
    for sd in "lr":                                                    # the last length of an arm with the hand still on it
        a, b = "sway_fore_%s2" % sd, "sway_hand_" + sd
        D.soles[a + "+"] = np.concatenate([D.soles[a], D.soles[b] + D.at[b] - D.at[a]])
    k.clips.clear()
    stand = S(trunk=(0, 27, 0), lean=(5, 0, -1), brow=(2, 0, 0), head=(6, 0, 4), left=(17.4, 5.2, 4.4), right=(-16.6, 5.2, 7.4), turn_l=(8,), turn_r=(-10,))
    s0, end = (0, stand), (1, stand)
    breath = [{"bone": "sway_king", "ch": "rx", "amp": .8, "at": .1}, {"bone": "head", "ch": "rx", "amp": 1.0, "at": .2}, {"bone": "sway_mantle", "ch": "rx", "amp": 2.0, "at": .35}, {"bone": "sway_tail", "ch": "rz", "amp": 1.2, "at": .3}, {"bone": "sway_tail", "ch": "rx", "amp": 1.0, "at": .05}]
    k.loop("stand", D.pose(stand), breath, 6.0)

    # ---- it goes on its arms and swings the block through between them: both hands forward while the icicle stands, then over it goes
    def gait(name, stride, cycle, lift, lean, low):
        st = stride * 16
        a, b = .56, .44                                                # how long the hands stand, how long the icicle
        z0 = st * a / 2
        rows = []
        for i in range(17):
            t = i / 16
            if t < a:                                                  # the hands stand
                u = t / a
                z = z0 - st * t
                h = 0.0
                swing_ = -1 + 2 * pm.smooth(u)
            else:                                                      # the icicle stands, the hands go forward
                u = (t - a) / b
                z = -z0 + 2 * z0 * pm.smooth(u)
                h = math.sin(math.pi * u) * lift
                swing_ = 1 - 2 * u
            tz = st * b / 2 * swing_
            w = 1 - min(1, max(0, math.sin(math.pi * t / a))) if t < a else 1
            up = low + (math.sin(math.pi * t / a) * 2.2 if t < a else 0)
            rows.append((t, S(trunk=(0, up, tz * .35), lean=(lean - swing_ * 7, 0, 0), tip=(0, tz, w), brow=(-lean * .3, 0, 0), head=(4 + swing_ * 5, 0, 0), left=(17.0, 5.2 + h, z + 6), right=(-17.0, 5.2 + h, z + 6), flat_l=(1 - h / max(lift, 1) * .7,), flat_r=(1 - h / max(lift, 1) * .7,))))
        D.keys(name, rows, cycle, once=False, near_enough=.9)
        k.clips[name]["stride"] = stride
    gait("walk", 1.5, 1.9, 4.0, 6, 27)
    gait("run", 2.4, 1.3, 6.5, 14, 26.4)

    # ---- PARRY: it leans on the one hand and the icicle, and the other arm stands up under the roof
    left = dict(left=(17.4, 5.2, 4.4), turn_l=(8,))
    high = dict(trunk=(2, 27, -1), tip=(1, 0, 1), lean=(-6, -8, -7), brow=(-4, 0, 0), head=(-6, 8, 0), pole_r=(-1, -.8, -.2), flat_r=(0,), **left)
    side = dict(high, right=(-39, 34, 6), pole_r=(-.1, .1, -1))
    up_ = S(right=(-15.5, 54.6, -2), **high)
    up1 = S(**dict(high, lean=(-9, -10, -8)), right=(-14.5, 54.8, -4.6))
    D.keys("rear", [s0, (.34, S(**side)), (.64, up_), (.82, up_), (1, up1)], 1.15)
    down = dict(trunk=(0, 26, 5), tip=(0, 2, 1), lean=(24, 14, 4), brow=(-6, 0, 0), head=(-14, -8, 0), pole_r=(-.6, .8, 0), front_r=(-.8, .2, -.2), flat_r=(0,), **left)
    D.goes_on("strike", "rear", [(0, up1), (.34, S(**dict(down, trunk=(0, 27, 2), lean=(8, 4, 0), front_r=(-.6, 0, .4)), right=(-10, 40, 27))), (LAND, S(right=(-3.4, 9.0, 38), **down)), (.70, S(right=(-3.4, 5.2, 37), **down)), (.84, S(**dict(down, trunk=(0, 26.6, 2), lean=(12, 6, 0), tip=(0, 1, 1), front_r=(-.9, .1, .5), pole_r=(-.7, .8, -.2)), right=(-14, 11, 24))), end], 1.05)

    # ---- NO PARRY: down on its icicle, both arms drawn out over the floor; and then it goes round on it like a top
    out = dict(lean=(14, 0, 0), brow=(-4, 0, 0), head=(-14, 0, 0), tip=(0, -4, 1), pole_l=(.1, 1, -.6), pole_r=(-.1, 1, -.6), flat_l=(0,), flat_r=(0,))
    wide = S(trunk=(0, 24, 5), left=(46, 11, 13), right=(-46, 11, 13), **out)
    wide1 = S(trunk=(0, 24, 5), left=(47, 12, 9), right=(-47, 12, 9), spin=(-16,), **out)
    D.keys("rear2", [s0, (.34, S(trunk=(0, 26, 1), left=(30, 12, 14), right=(-30, 12, 14), **dict(out, tip=(0, -1, 1)))), (.62, wide), (.82, wide), (1, wide1)], 1.15)
    about = dict(lean=(6, 0, 0), brow=(-3, 0, 0), head=(-6, 0, 0), tip=(0, 0, 1), pole_l=(.1, 1, .5), pole_r=(-.1, 1, -.9), flat_l=(0,), flat_r=(0,), trunk=(0, 27, 0))
    whirl = lambda a, l=(43, 12, -12), r_=(-43, 14, 12), **q: S(**dict(about, spin=(a,), left=l, right=r_, **q))      # noqa: E731
    home = dict(stand.said)
    home["spin"] = V3(360)[:1]
    D.goes_on("strike2", "rear2", [(0, wide1), (.24, whirl(40)), (LAND, whirl(196)), (.72, whirl(290, (34, 10, -6), (-34, 10, 10))), (1, D.solve(home))], 1.15, near_enough=1.2)

    # ---- the plain blow: the free arm hangs back like a pendulum, and comes through from below
    right = dict(right=(-16.6, 5.2, 7.4), turn_r=(-10,))
    back_ = S(trunk=(-2, 27, 1), tip=(-1, 0, 1), lean=(10, -16, 5), brow=(-4, 4, 0), head=(-6, 14, 0), left=(20, 13.5, -23), pole_l=(.8, .9, .3), flat_l=(0,), **right)
    thrust = S(trunk=(-1, 27, 4), tip=(-1, 2, 1), lean=(8, 16, 2), brow=(-2, -6, 0), head=(-6, -12, 0), left=(5, 19, 41), pole_l=(1, .3, -.3), front_l=(.1, 1, .2), flat_l=(0,), **right)
    past = S(trunk=(-1, 27, 4), tip=(-1, 2, 1), lean=(4, 20, 0), brow=(-2, -6, 0), head=(-6, -12, 0), left=(2, 27, 40), pole_l=(1, .2, -.3), front_l=(.1, 1, .2), flat_l=(0,), **right)
    D.keys("blow", [s0, (.34, back_), (.5, back_), (.64, S(trunk=(-1, 27, 2), tip=(-1, 1, 1), lean=(9, 0, 2), head=(-6, 0, 0), left=(18, 8, 12), pole_l=(1, .6, 0), flat_l=(0,), **right)), (.5 + LAND / 2, thrust), (.87, past), end], 1.4)

    # ---- the false stroke: up goes the arm, a crack runs down it, and it breaks; what is left of it comes round low
    f1, f2 = "sway_fore_r1", "sway_fore_r2"
    lie = lambda c, **q: S(**dict(high, right=(-15.5, 54.6, -2), crack=c, **q))      # noqa: E731
    # and one sees it in its outline: the arm does not stand up over it, it reaches out aside and the whole block hangs after it
    apart = dict(high, trunk=(-1, 27, -1), lean=(-4, -10, 9), brow=(-4, 0, -2), head=(-6, 8, -5), left=(25, 5.2, 7), pole_r=(-.4, .6, -.6))
    lie = lambda c, **q: S(**dict(apart, right=(-30, 52.5, -2), crack=c, **q))      # noqa: E731
    fell = lambda w, y1, y2, a=0, **q: dict({f1: (w, (-27, y1, -3), (4, 30, -86 - a)), f2: (w, (-34, y2, 9), (10, -30, -94 - a)), "sway_splinter1": (w, (-20, max(1.0, y1 - 1), 9), (0, 30, -84)), "sway_splinter2": (w, (-15, max(1.0, y1 - 1), 15), (0, -40, -80))}, **q)      # noqa: E731
    stump = dict(brow=(-4, 0, 0), flat_r=(0,), flat_l=(1,), crack=(1, 1, 1))
    low = S(free=fell(1, 2.0, 2.2), trunk=(1, 25, 3), tip=(0, -2, 1), lean=(20, -34, -4), head=(-14, 24, 0), left=(20, 5.2, 8), right=(-50, 24, -8), pole_r=(-.2, .2, -1), **stump)
    low1 = S(free=fell(1, 2.0, 2.2), trunk=(1, 25, 3), tip=(0, -2, 1), lean=(20, -44, -4), head=(-14, 30, 0), left=(20, 5.2, 8), right=(-49, 24, -16), pole_r=(-.2, .2, -1), **stump)
    swept = S(free=fell(1, 2.0, 2.2), trunk=(2, 25, 9), tip=(0, 3, 1), lean=(20, 42, 4), head=(-12, -26, 0), left=(20, 5.2, 8), right=(7, 15, 56), pole_r=(-1, .3, .4), front_r=(1, 0, -.3), **stump)
    over = S(free=fell(1, 2.0, 2.2), trunk=(2, 25, 5), tip=(0, 1, 1), lean=(14, 50, 4), head=(-10, -30, 0), left=(20, 5.2, 8), right=(20, 14, 50), pole_r=(-1, .3, .6), front_r=(.8, 0, -.6), **stump)
    # what struck does not outlast the blow: it goes at the shoulder, and he is left with none
    laid_ = lambda sd, i, to: tuple(falls.eul(frame_of((math.sin(math.radians(to)), 0, math.cos(math.radians(to))), (0, 1, 0)) @ D.F0[sd][i].T, (0, 0, 0)))      # noqa: E731
    f_, u_ = laid_("_r", 0, 118), laid_("_r", 1, 28)
    gone = lambda y, a=0: {"sway_fore_r0": (1, (27, y, 27), (f_[0] + a, f_[1], f_[2] + a)), "sway_upper_r": (1, (10, y * .8, 33), (u_[0] - a, u_[1], u_[2])), "sway_splinter0": (1, (3, y * .5, 38), (84, 30, 0)), **fell(1, 2.0, 2.2)}      # noqa: E731
    rest_ = dict(tip=(0, -1, 1), left=(20, 5.2, 8), right=(-34, 8, 20), pole_r=(-.7, .5, .8), flat_r=(0,), crack=(1, 1, 1))
    flies = S(free=gone(9, 40), trunk=(2, 25, 4), lean=(13, 30, 8), brow=(-2, 0, 0), head=(-4, -20, 0), **rest_)
    down_ = S(free=gone(0), trunk=(2.5, 24, 3), lean=(17, 2, 15), brow=(3, 0, 0), head=(12, -6, 6), **rest_)
    off = S(free=gone(0), trunk=(2.5, 24.6, 3), lean=(14, -4, 13), brow=(2, 0, 0), head=(4, -4, 6), **rest_)
    E = .62
    L_ = E + (1 - E) * LAND
    D.keys("feint", [s0, (.14, S(**dict(side, lean=(-5, -8, -2), right=(-37.2, 36.8, 4.5)))), (.25, lie((0, 0, 0))), (.28, lie((0, 0, 1))), (.31, lie((0, 1, 1))), (.34, lie((1, 1, 1))), (.40, lie((1, 1, 1))),
                     (.47, S(free=fell(.7, 14, 12, 30), **dict(high, trunk=(1, 26, 1), lean=(4, -16, -6), right=(-36, 44, -8), pole_r=(-.6, -.3, -.8), crack=(1, 1, 1)))), (.54, low), (.57, low), (E, low1), (L_, swept), (L_ + .03, over), (L_ + .075, flies), (.965, down_), (1, off)], 2.6, near_enough=.6)
    k.extra["feint"] = {"turn": .40, "end": E}
    _mend(k, D, off, gone(0), rest_, end)

    # ---- struck, and staggered: one arm gives, and it stands on the icicle like something stuck in the snow
    D.keys("hurt", [s0, (.34, S(trunk=(0, 26.6, -5), lean=(-10, 12, 6), brow=(-8, 6, 3), head=(-14, 8, 9), left=(17.4, 5.2, 4.4), right=(-16.6, 5.2, 7.4), turn_l=(8,), turn_r=(-10,))), end], .5)
    thrown = S(trunk=(1, 27, -5), lean=(-16, 0, -9), brow=(-9, 0, -4), head=(-16, 0, -8), left=(19, 5.2, -2), right=(-34, 26, 6), flat_r=(0,), tip=(0, 1, .6))
    slump = dict(trunk=(-5, 24, 2), tip=(5, -3, 1), brow=(9, 0, 6), left=(27, 5.2, 12), right=(-33, 3.6, 22), pole_r=(-.4, 1, -.6), flat_r=(.4,), limbs={"arm_l": (4, 0, 10), "fore_l": (-20, 0, 0), "arm_r": (-8, 0, -6), "fore_r": (-26, 0, 0)})
    D.keys("reel", [s0, (.12, thrown), (.34, S(lean=(30, 6, 24), head=(30, 0, 14), lids=(.7,), **slump)), (.54, S(lean=(33, 6, 27), head=(36, 0, 18), lids=(.9,), **slump)), (.74, S(lean=(30, 6, 24), head=(24, 0, 12), lids=(.4,), **slump)), end], 2.1)

    # ---- how it is found: a lump of old ice with a crown on it; both arms are shut before it like two doors
    door = dict(tip=(0, 0, 1), lean=(3, 0, 0), brow=(12, 0, 0), head=(16, 0, 0), lids=(1,), left=(2.8, 5.2, 15), right=(-3.4, 5.2, 15.6), pole_l=(-.32, .5, 1), pole_r=(.32, .5, 1), front_l=(.3, 0, 1), front_r=(-.3, 0, 1), turn_l=(10,), turn_r=(-16,))
    shut = S(**door)
    k.loop("rest", D.pose(shut), [{"bone": "head", "ch": "rx", "amp": .6, "at": .2}], 8.0)
    k.clips["rest"]["float"] = 0
    # ---- the doors open; there is somebody in it; and he looks up
    ajar = S(**dict(door, left=(11, 5.6, 13), right=(-6.4, 5.4, 13.4), brow=(8, 0, 0), pole_l=(1, .9, .2)))
    seen = S(**dict(door, left=(20, 5.2, 10), right=(-19, 5.2, 11), brow=(4, 0, 0), pole_l=(.8, .8, -.2), pole_r=(-.8, .8, -.2), turn_l=(20,), turn_r=(-20,)))
    wakes = S(tip=(0, 0, 1), lean=(3, 0, 0), brow=(-2, 0, 0), head=(-8, 0, 0), lids=(0,), left=(20, 5.2, 10), right=(-19, 5.2, 11), pole_l=(.8, .8, -.2), pole_r=(-.8, .8, -.2), turn_l=(20,), turn_r=(-20,))
    lifted = S(trunk=(0, 30.4, 3), lean=(10, 0, 0), brow=(-8, 0, 0), head=(-12, 0, 0), left=(18, 5.2, 8), right=(-17, 5.2, 9), turn_l=(12,), turn_r=(-14,))
    D.keys("signature", [(0, shut), (.10, shut), (.24, ajar), (.44, seen), (.52, seen), (.62, wakes), (.70, wakes), (.84, lifted), (.90, lifted), end], 4.0)
    D.keys("notice", [s0, (.34, S(trunk=(0, 27.4, 0), lean=(3, 0, 0), brow=(0, 0, 0), head=(-4, 22, 6), left=(17.4, 5.2, 4.4), right=(-16.6, 5.2, 7.4), turn_l=(8,), turn_r=(-10,))),
                      (.72, S(trunk=(0, 27.8, 1.4), lean=(4, 10, 0), brow=(-3, 8, 0), head=(-6, 6, 2), left=(17.4, 5.2, 4.4), right=(-16.6, 5.2, 7.4), turn_l=(8,), turn_r=(-10,))), end], 1.7)
    _the_end(k, D, stand)


def _mend(k, D, off, lying, held, end):
    """He stands on the one arm and his icicle until OPEN; then what lies about him goes into the floor, up the inside of him, and out at the shoulder:
    each length comes out of the end of the one before, thick ones first, and he sets the new arm down."""
    S = D.state
    OPEN = .58
    T = lambda u: OPEN + (1 - OPEN) * u                                # noqa: E731
    lean = lambda y, x, a, b_, h, **q: S(free=lying, trunk=(2.5, y, 3), lean=(x, a, b_), brow=(2, 0, 0), head=h, **dict(held, **q))      # noqa: E731
    ready = lean(24.4, 15, -6, 12, (-2, -10, 4), right=(-42, 45, 9), pole_r=(-.2, 1, .3))
    rows = [(0, off), (.13, lean(24.0, 17, -5, 15, (14, -6, 8), lids=(.5,))), (.25, lean(24.9, 12, -3, 12, (6, 2, 5), lids=(.2,))), (.36, lean(24.1, 16, -6, 15, (12, 24, 6))), (.47, lean(24.8, 12, -4, 12, (4, 26, 4))), (OPEN, ready)]
    arm = ["sway_upper_r", "sway_fore_r0", "sway_fore_r1", "sway_fore_r2", "sway_hand_r"]
    small = ["sway_splinter%d" % i for i in range(SPLINTERS)]
    place = lambda P, R, near=(0, 0, 0): (1, tuple(P), tuple(falls.eul(R, near)))      # noqa: E731
    was = {n: ready[n] for n in arm + small}
    body = lambda w, **q: dict(dict(trunk=(2.5 - 1.5 * w, 24.4 + 2.8 * w, 3 - 2 * w), tip=(0, -1, 1), lean=(15 - 10 * w, -6 + 12 * w, 12 - 15 * w), brow=(2 - 5 * w, 0, 0), head=(-2, -10 - 16 * w, 4), left=(20 - 2.6 * w, 5.2, 8 - 3.6 * w), turn_l=(8 * w,), crack=(0, 0, 0),      # noqa: E731
                                    right=(-42, 45, 9), pole_r=(-.2, 1, .3), front_r=(0, .3, 1), flat_r=(0,), sunk=(1,)), **q)
    lengths = [UPPER + .4, FORE * BREAKS[0], FORE * (BREAKS[1] - BREAKS[0]), FORE * (1 - BREAKS[1]), 7.0]
    span = [(.17, .37), (.33, .50), (.47, .61), (.58, .70), (.68, .78)]     # when each length comes
    near = {}

    def grown(u):
        q = body(pm.smooth(min(1, u / .8)))
        N = D.solve(S(**q).said)
        x = [pm.smooth(min(1, max(0, (u - a) / (b - a)))) for a, b in span]
        s, e, w = N[arm[0]][0], N[arm[1]][0], N[arm[4]][0]
        d, f = unit(e - s), unit(w - e)
        # along the upper arm, as long as it is still in there
        c = falls.between(np.eye(3), frame_of(d, (0, 0, 1)) @ frame_of(f, (0, 0, 1)).T, 1)
        turned = lambda w_: falls.between(c, np.eye(3), w_)            # noqa: E731
        out = {arm[0]: (s - d * lengths[0] * (1 - x[0]), N[arm[0]][1])}
        at = out[arm[0]][0] + (e - s)
        Q = turned(x[1])
        for i in (1, 2, 3, 4):
            out[arm[i]] = (at - Q @ f * lengths[i] * (1 - x[i]), Q @ N[arm[i]][1])
            if i < 4:
                at = out[arm[i]][0] + Q @ (N[arm[i + 1]][0] - N[arm[i]][0])
        return q, out

    def told(q, out, more=None):
        fr = dict(more or {})
        for n, (P, R) in out.items():
            fr[n] = place(P, R, near.get(n, (0, 0, 0)))
            near[n] = fr[n][2]
        return S(free=fr, **q)
    for n, (P, R) in was.items():
        near[n] = tuple(falls.eul(R, lying[n][2] if n in lying else (0, 0, 0)))
    rows.append((T(.10), told(body(.02, crack=(1, 1, 1)), {n: (P - V3(0, 10, 0), R) for n, (P, R) in was.items()})))
    q, out = grown(.13)                                               # under him, and then so quickly up the icicle that nobody sees it
    rows.append((T(.13), told(q, {n: (P + V3(2 - P[0] * .2, -52, 0), R) for n, (P, R) in out.items()}, {n: (0, (0, -30, 0), (0, 0, 0)) for n in small})))
    rows.append((T(.133), told(*grown(.133))))
    for i in range(23):
        u = .16 + (.78 - .16) * i / 22
        rows.append((T(u), told(*grown(u))))
    w1 = body(pm.smooth(.78 / .8), sunk=(0,))
    rows[-1] = (T(.78), S(**w1))
    rows += [(T(.88), S(**dict(body(1, sunk=(0,)), right=(-37, 15, 11), pole_r=(-.7, .9, 0), front_r=(0, .1, 1), flat_r=(.4,)))), (T(.96), S(**dict(body(1, sunk=(0,)), trunk=(.3, 26.6, .6), lean=(7, 0, -1), head=(2, -4, 4), right=(-20, 6.6, 8.6), pole_r=(-.75, .8, -.4), front_r=(0, 0, 1), flat_r=(1,), turn_r=(-10,)))), end]
    D.goes_on("mend", "feint", rows, 2.4, near_enough=.5)
    k.extra["mend"] = {"open": OPEN}


def _the_end(k, D, stand):
    """The arms go first, then the block sits down on its icicle and comes apart about him. He is let down on the floor, no bigger than he was, and the
    crown, which the ice had held up all the time, comes down on his head, and goes on down over his eyes."""
    S = D.state
    F = lambda **q: {"sway_" + n: v for n, v in q.items()}             # noqa: E731
    sit = {"thigh_l": (-88, 12, 0), "shin_l": (6, 0, 0), "thigh_r": (-116, -12, 0), "shin_r": (56, 0, 0), "arm_l": (-16, 0, 6), "fore_l": (-34, -20, 0), "arm_r": (-8, 0, -8), "fore_r": (-30, 14, 0)}
    hit = S(trunk=(0, 27, -4), lean=(-9, 0, 5), brow=(-6, 0, 3), head=(-12, 0, 8), left=(18, 5.2, 0), right=(-19, 5.2, 4))
    sags = S(tip=(0, 0, 1), trunk=(0, 26, 0), lean=(12, 0, -5), brow=(6, 0, 0), head=(14, 0, 0), left=(27, 5.2, 9), right=(-26, 5.2, 12), crack=(1, 1, 1), lids=(.4,))
    # where everything comes to lie: (how far, place, turn)
    arms = {"sway_fore_r0": (1, (-20, 0, 1), (0, 14, 84)), "sway_fore_r1": (1, (-27, 0, 13), (0, 32, -86)), "sway_fore_r2": (1, (-13, 0, 26), (84, -34, 0)), "sway_hand_r": (1, (-30, 0, 24), (72, 30, 0)), "sway_upper_r": (1, (-13, 0, -9), (0, 30, -40)),
            "sway_fore_l0": (1, (18, 0, 6), (0, -16, -84)), "sway_fore_l1": (1, (24, 0, 21), (-84, 26, 0)), "sway_fore_l2": (1, (22, 0, 24), (0, -30, 86)), "sway_hand_l": (1, (35, 0, 17), (76, -20, 10)), "sway_upper_l": (1, (13, 0, -10), (10, -30, 40)),
            "sway_splinter0": (1, (-22, 0, 20), (80, 10, 0)), "sway_splinter1": (1, (-9, 0, 25), (82, 40, 0)), "sway_splinter2": (1, (-24, 0, 7), (78, -50, 0))}
    arms["sway_stump"] = arms["sway_upper_r"]
    held = dict(tip=(0, 0, 1), trunk=(0, 26, 0), left=(27, 5.2, 9), right=(-26, 5.2, 12), crack=(1, 1, 1))
    bare = S(free=arms, lean=(4, 0, 2), brow=(8, 0, 0), head=(22, 0, 4), lids=(.7,), **held)
    lie = lambda w: F(flank_l=(w, (12.5, 0, 9), (64, 34, 14)), flank_r=(w, (-12.5, 0, 9), (70, -40, -16)), peak_l=(w, (11.4, 0, -5), (30, 30, -40)), peak_r=(w, (-11.6, 0, -4), (24, -30, 50)), bar_a=(w, (7.5, 0, 17), (84, 50, 0)), bar_b=(w, (-6, 0, 18), (86, -40, 0)))      # noqa: E731
    back = lambda w: F(back=(w, (0, 13.6, -8.4), (-10, 0, 3)), tail=(w, (13, 0, 17), (-80, 62, 0)))      # noqa: E731
    # the block is gone when he sits: `trunk` only carries him now
    down = lambda y, w, king, **q: dict(trunk=(0, y, 0), left=(27, 5.2, 9), right=(-26, 5.2, 12), crack=(1, 1, 1), king=king, limbs={n: tuple(np.array(HANGS[n]) * (1 - w) + np.array(sit[n]) * w) for n in HANGS}, **q)      # noqa: E731
    brow_ = {"sway_brow": (1, (-8, 0, -15), (-64, 30, 0))}
    opens = S(free={**arms, **lie(1), **back(.5), "sway_brow": (.0, *brow_["sway_brow"][1:])}, lean=(2, 0, 0), brow=(4, 0, 0), head=(26, 0, 6), lids=(1,), **held)
    y = 27 - HIPS[1] + 2.5
    seat = down(y, 1, (0, 0, -3.6, 6, 0, -3), mantle=(74, 0, 0))
    probe = D.solve(D.state(**seat, head=(9, 0, -9)).said)
    P, R = probe["head"]
    top = P + R @ (V3(0, 33.75, 2.5) - NECK)
    worn = R @ falls.rot((15, 0, 9))
    e = falls.eul(worn)
    crown = lambda w, d=0.0, tilt=(0, 0, 0): {"sway_crown": (w, tuple(top + V3(0, d, 0)), tuple(np.array(e) + tilt))}      # noqa: E731
    drop = dict(down(20, .3, (0, 0, -1, 8, 0, 0)), head=(24, 0, 4), lids=(1,))
    P, R = D.solve(S(**drop).said)["head"]
    falls_ = S(free={**arms, **lie(1), **back(1), **brow_, "sway_crown": (1, tuple(P + R @ (V3(0, 38.5, 2.2) - NECK)), (10, 0, 6))}, **drop)
    sat = S(free={**arms, **lie(1), **back(1), **brow_, **crown(1, 5)}, **seat, head=(4, 0, 2), lids=(1,))
    capped = S(free={**arms, **lie(1), **back(1), **brow_, **crown(1, .9, (-10, 0, -9))}, **seat, head=(-4, 0, 0), lids=(1,))
    last = S(free={**arms, **lie(1), **back(1), **brow_, **crown(1)}, **seat, head=(9, 0, -9), lids=(1,))
    D.keys("dead", [(0, stand), (.07, hit), (.17, sags), (.21, sags), (.32, bare), (.42, bare), (.53, opens), (.64, falls_), (.70, sat), (.745, capped), (.80, capped), (.92, last), (1, last)], 6.5, near_enough=.7)
    k.extra["falls"] = [[.31, .9, 0.0], [.53, .7, 0.0], [.69, .4, 0.0]]
    t = k.extra["trophy"]                                              # falls.py writes this for those with legs to fall by
    P, R = last["sway_crown"]
    t["at"] = [r(x / 16) for x in P + R @ (np.array(t.pop("on"), float) - D.at["sway_crown"])]
    g = mk_ground(k)
    c = g.names.index("sway_crown")
    t["low"] = r(float((g.v[g.b == c] @ R.T)[:, 1].min()) + P[1] / 16)
    k.too_short = getattr(D, "short", 0)


SPECIES["boss_rime_wight"] = boss_rime_wight

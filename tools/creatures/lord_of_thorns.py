"""The thorn queen: a throne that has grown round somebody, and gets up with her (docs/prod/creatures/BOSSES.md).

Chair and queen are one body. What is seat and chair legs while she sleeps are the breadths of her skirt; the back of the chair
is her collar, its arms stand off her hips, and one arm of hers has long been the chair's. So no moment is posed by joints: as
with the flood spirit every one is drawn, lines in the hall (voxels: x her left, y up, z before her), and `Throne.state` lays
the bones along them. Under the skirt there are no legs, there are roots."""
from lord_kit import *                                                 # noqa: F401,F403
from monsters_lords import leaves
from lord_of_flood import Water, drawn
import falls
import random                                                          # seeded: the same thorns every time

SPECIES = {}
V3 = lambda *a: np.array(a, float)                                     # noqa: E731
WAIST = V3(0, 24, 0)
GORES = {"gf": 0, "ga_l": 34, "ga_r": -34, "gb_l": 68, "gb_r": -68, "gc_l": 104, "gc_r": -104, "gd_l": 142, "gd_r": -142, "gt": 180}      # the breadths of the skirt, and where on the waist they grow
SEWN = (2.6, 2.0)
HEM = ((2.6, 0), (5.2, -4.6), (6.3, -11), (7.8, -17.4), (11.6, -21.6), (17, -23.2))      # (out, down) from the waist
CUT = (0, .42, .80)                                                    # where on it the joints are: seat, the edge of the seat, foot
SHARE = (0, .14, .30, .42, .60, .80, .92, 1)
HOLD = (0, 0, 0, 1, 1, 2, 2, 2)
STAVES = (-3, -2, -1, 0, 1, 2, 3)                                      # the back of the chair
TALL = {0: 24.5, 1: 23.0, 2: 21.6, 3: 17.6, -1: 23.6, -2: 19.0, -3: 18.4}
BACK = (1.45, 10.5, 9, 7)                                              # how far apart, how far spread, leaning back, curled back
RAIL = ((4.0, 22.6, -3.2), (10.4, 22.0, -7.0), (16.4, 26.6, -8.0), (19.6, 34.4, -6.0), (18.6, 42.4, -2.6), (14.6, 47.0, .4))      # the arms of the chair: when it stands they go up beside her like the two horns of a lyre
RAIL_R = ((-4.0, 22.6, -3.2), (-11.0, 21.4, -7.0), (-18.0, 25.0, -8.4), (-22.0, 32.0, -6.6), (-22.6, 39.4, -2.8), (-19.8, 44.4, 1.0))
SHOULDER = V3(4.5, 10.4, 0)                                            # from the waist
UPPER, FORE = 9.4, 9.4
BLADE = ((-.10, -.93, .34), (0, .34, .93))                             # the thorn: which way it points, which way it is hooked
WRISTS = (V3(-10.2, 20.6, 7.4), V3(3.4, 31.6, 5.6))
HAND = (V3(-.80, .55, .22), V3(.15, -.05, 1), .72)                      # the living hand: its fingers, its back, how far shut
FLOWERS = {"gf": (.50, .15), "ga_l": (.76, .2), "ga_r": (.70, -.3), "gb_l": (.45, .2), "gc_l": (.72, 0), "gc_r": (.46, 0), "gt": (.5, 0)}


def frame_of(d, n):
    d = np.array(d, float) / np.linalg.norm(d)
    n = np.array(n, float)
    n = n - d * (n @ d)
    n /= max(1e-9, np.linalg.norm(n))
    return np.stack([np.cross(d, n), d, n], 1)


def swing(a, b):
    """The shortest turn from one direction to another."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), float(a @ b)
    if c < -.9999:
        return falls.rot((180, 0, 0))
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def elbow_of(s, w, pole):
    d = w - s
    L = float(np.linalg.norm(d))
    if L > UPPER + FORE - .3:                                          # farther than it is long: as far as it goes
        w = s + d / L * (UPPER + FORE - .3)
        d, L = w - s, UPPER + FORE - .3
    u = d / L
    a = (UPPER ** 2 - FORE ** 2 + L * L) / (2 * L)
    p = np.array(pole, float)
    p = p - u * (p @ u)
    p /= max(1e-6, np.linalg.norm(p))
    return s + u * a + p * math.sqrt(max(0.0, UPPER ** 2 - a * a)), w


def im(q):
    return [(-x, y, z) for x, y, z in q]


class Throne(Water):
    def __init__(self, k):
        self.k, self.at, self.par, self.order, self.runs = k, {}, {}, [], {}
        b = self.bone
        b("body", (0, 0, 0), "")
        b("sway_waist", WAIST, "body")
        b("sway_bust", WAIST + (0, 5.4, 0), "sway_waist")
        b("head", WAIST + (0, 12.4, -.1), "sway_bust")
        b("sway_face", WAIST + (0, 12.4, -.1), "head")                 # what one sees of it: it can go where nothing of a body may, into the floor
        b("sway_lids", WAIST + (0, 16, 2), "sway_face")
        b("sway_core", WAIST, "body")
        for g in GORES:
            pts, outs = self.breadth(g, HEM, WAIST, np.eye(3), 0, V3(0, 0, 0))
            self.run("sway_" + g, pts, outs, CUT)
        for i in STAVES:
            pts = self.stave(i, BACK, WAIST, np.eye(3))
            self.run("sway_s%d" % (i + 3), pts, (V3(0, 0, -1),), (0, .5))
        for sd, L in (("_l", RAIL), ("_r", im(RAIL))):                # grown alike; only how they stand is not
            self.run("sway_rail" + sd, L, None, (0, .2, .4, .6, .8))
        for sd, sg in (("r", -1), ("l", 1)):
            sh = WAIST + SHOULDER * (sg, 1, 1)
            el, wr = elbow_of(sh, WRISTS[sg > 0], (sg, -.8, -.5))
            b("sway_%sarm0" % sd, sh, "body")
            b("sway_%sarm1" % sd, el, "sway_%sarm0" % sd)
            b("sway_%shand" % sd, wr, "sway_%sarm1" % sd)
        wr, F = self.at["sway_lhand"], frame_of(*HAND[:2])
        self.H0, self.B0 = F, frame_of(*BLADE)
        b("sway_fist1", wr + F @ V3(0, 2.5, 0), "sway_lhand")
        b("sway_fist2", wr + F @ V3(0, 4.0, 0), "sway_fist1")
        b("sway_thumb", wr + F @ V3(.9, .8, 0), "sway_lhand")
        b("pale", wr + F @ V3(1.2, 2.5, -1.0), "body")
        b("sway_bed", (0, -14, 4), "body")
        self.blooms = {}
        for g, (u, x) in FLOWERS.items():                              # each sits on its breadth, two halves hinged at its foot
            q = max(i for i, c in enumerate(CUT) if c <= u)
            pts, outs = self.breadth(g, HEM, WAIST, np.eye(3), 0, V3(0, 0, 0))
            f = drawn(pts)
            T = f(min(1, u + .02)) - f(u - .02)
            a = math.radians(GORES[g])
            F = frame_of(T, self.outward(T, V3(math.sin(a), 0, math.cos(a))))
            p = f(u) + F @ V3(x * 3, 0, 1.5)
            self.blooms[g] = (q, p, F)
            for h in "ab":
                b("sway_%s%s" % (g.replace("g", "bloom", 1).replace("_", ""), h), p, "sway_%s%d" % (g, q))
        for n in self.order:
            k.bone(n, self.at[n], self.par[n])

    # ---- lines
    @staticmethod
    def outward(T, out):
        """The outer side of a breadth that runs along T: level it is the upper side, hanging the one away from her."""
        n = out * -T[1] + V3(0, 1, 0) * float(T @ out)
        return n if np.linalg.norm(n) > .08 * np.linalg.norm(T) else out

    @staticmethod
    def breadth(g, prof, w, Rb, twist, drag):
        a = math.radians(GORES[g])
        if len(prof[0]) == 3:                                          # drawn in the hall
            P = [np.array(p, float) for p in prof]
            far = P[-1] - P[0]
            far = V3(far[0], 0, far[2])
            o = far / max(1e-6, np.linalg.norm(far)) if np.linalg.norm(far) > 3 else V3(math.sin(a), 0, math.cos(a))
            return P, [o] * len(P)
        P, outs = [], []
        root = w + Rb @ V3(math.sin(a) * SEWN[0], 0, math.cos(a) * SEWN[1])
        for i, (q, y) in enumerate(prof):
            u = i / (len(prof) - 1)
            b = a + math.radians(twist) * u
            o = V3(math.sin(b), 0, math.cos(b))
            P.append(root if i == 0 else w + o * q * (1, 1, .94) + V3(0, y, 0) + drag * u ** 1.4)
            outs.append(o)
            P[-1][1] = max(P[-1][1], .7)
        return P, outs

    @staticmethod
    def stave(i, back, w, R):
        gap, spread, tilt, curl = back[:4]
        L = TALL[i] * (back[4] if len(back) > 4 else 1)
        p = w + R @ V3(i * gap, -1.6, -3.3 + .12 * abs(i))
        d0 = falls.rot((-tilt, 0, 0)) @ falls.rot((0, 0, -i * spread)) @ V3(0, 1, 0)
        d1 = falls.rot((-tilt - curl, 0, 0)) @ falls.rot((0, 0, -i * spread * 1.12)) @ V3(0, 1, 0)
        q = p + R @ d0 * L * .5
        return [p, (p + q) / 2, q, q + R @ d1 * L * .25, q + R @ d1 * L * .5]

    def lay(self, pts, outs, cut):
        """The joints of a run and how each is turned: along the line to the next one, its outer side carried on."""
        f = drawn(pts)
        P = [f(c) for c in cut] + [f(1.0)]
        F, n = [], len(cut)
        for i in range(n):
            T = P[i + 1] - P[i]
            if outs is None:                                           # a rail: its outer side is up, and forward where it goes down
                N = V3(0, 1, 0) * math.hypot(T[0], T[2]) + V3(0, 0, 1) * -T[1]
            elif isinstance(outs, tuple):                              # a stave: behind her, however she leans
                N = outs[0]
            else:
                N = self.outward(T, outs[min(len(outs) - 1, int(round((cut[i] + (1 - cut[i]) * .3) * (len(outs) - 1))))])
            if F:                                                      # never over to the other side from one joint to the next
                Nw = N - T * (N @ T) / (T @ T)
                if np.linalg.norm(Nw) < .2 * np.linalg.norm(N):
                    N = N + F[-1][:, 2] * np.linalg.norm(N)
            F.append(frame_of(T, N))
        return P, F

    def run(self, stem, pts, outs, cut):
        P, F = self.lay(pts, outs, cut)
        self.runs[stem] = (cut, F)
        for i in range(len(cut)):
            self.bone("%s%d" % (stem, i), P[i], "%s%d" % (stem, i - 1) if i else "body")

    def flow(self, S, stem, pts, outs=None):
        cut, F0 = self.runs[stem]
        P, F = self.lay(pts, outs, cut)
        for i in range(len(cut)):
            S["%s%d" % (stem, i)] = (P[i], F[i] @ F0[i].T)

    begins = None                                                      # the angles a clip goes on from: a stroke is handed the last of its wind-up, and must count on from there

    def pose(self, S, near=None):
        return super().pose(S, near or self.begins)

    def goes_on(self, name, after, moments, cycle):
        self.begins = self.k.clips[after]["keys"][-1]["pose"]
        self.keys(name, moments, cycle)
        self.begins = None

    soles = {}                                                         # bone: all points of it, from its joint (known when the pieces are made)

    def tread(self, S, n, floor):
        """The end of a root lies on the floor: turned up as far as it takes, and only then lifted."""
        if n not in self.soles:
            return
        P, R = S[n]
        v = self.soles[n]
        T = R @ self.runs[n[:-1]][1][int(n[-1])][:, 1]
        ax = np.cross(T, V3(0, 1, 0))
        if np.linalg.norm(ax) < .15:
            ax = None
        else:
            ax = ax / np.linalg.norm(ax)
        low = lambda q: float((v @ q.T)[:, 1].min()) + P[1]            # noqa: E731
        for _ in range(16):
            if low(R) >= floor - .3 or ax is None:
                break
            R1 = pm.rot_axis(ax, math.radians(2.5)) @ R
            if low(R1) <= low(R):
                break
            R = R1
        S[n] = (P + V3(0, max(0.0, floor - .3 - low(R)), 0), R)

    # ---- one moment
    def state(self, waist=(0, 24, 0), lean=(0, 0, 0), bust=(0, 0, 0), head=(0, 0, 0), hem=HEM, hems=None, twist=0, drag=(0, 0, 0), back=BACK, sit=None, staves=None, rail=RAIL, rail_r=None, wrist=None, blade=BLADE, pole=(-1, -.8, -.5),
              left=None, hand=HAND, pole_l=(1, -.8, -.5), pale=None, lids=0.0, bloom=1.0, blooms=None, bed=-14.0, core=None, wood=None, floor=0.0):
        """waist: where; lean, bust, head: each turned on top of the one below. hem: the breadths, (out, down) from the waist; hems: single ones or pairs, so or as lines in the hall.
        back: gap, spread, tilt, curl (and height) of the staves; sit: where the chair's back is rooted if she is no longer in it; staves: {i: back} of single ones. rail, rail_r: lines in the hall.
        wrist: the thorn arm's, blade: its thorn. left: the living hand's wrist, from her waist and with her bust; pale: (place, turn) of the white flower if she has let go of it.
        lids: 1 shut. bloom: 1 open 0 closed. bed: how high the flowers stand that will grow where she sat. wood: (elbow, wrist) of the thorn arm when it stays and she goes.
        floor: how high the ends of the roots are to be kept, for those moments in which they move of themselves."""
        w, drag = np.array(waist, float), np.array(drag, float)
        Rw = falls.rot(lean)
        Rb = Rw @ falls.rot(bust)
        Rh = Rb @ falls.rot(head)
        S = {"body": (V3(0, 0, 0), np.eye(3)), "sway_waist": (w, Rw), "sway_bust": (w + Rw @ V3(0, 5.4, 0), Rb)}
        up = lambda p: w + Rw @ V3(0, 5.4, 0) + Rb @ (np.array(p, float) - (0, 5.4, 0))      # noqa: E731
        S["head"] = (up((0, 12.4, -.1)), Rh)
        S["sway_face"] = S["head"]
        S["sway_lids"] = (S["head"][0] + Rh @ V3(0, 3.6, 2.1 - 1.1 * (1 - lids)), Rh)
        root = w if sit is None else np.array(sit, float)
        S["sway_core"] = (root if core is None else np.array(core, float), np.eye(3))
        for g in GORES:
            q = (hems or {}).get(g) or (hems or {}).get(g[:2]) or hem
            if len(q[0]) == 3 and g.endswith("_r") and g not in (hems or {}):
                q = im(q)
            self.flow(S, "sway_" + g, *self.breadth(g, q, root, Rw if sit is None else np.eye(3), twist, drag))
        for i in STAVES:
            q = (staves or {}).get(i, back)
            self.flow(S, "sway_s%d" % (i + 3), self.stave(i, q, root if sit is None else root + (0, 2.6, 0), Rw if sit is None else np.eye(3)), (V3(0, 0, -1) if sit is not None else Rw @ V3(0, 0, -1),))
        self.flow(S, "sway_rail_l", rail)
        self.flow(S, "sway_rail_r", rail_r or (RAIL_R if rail is RAIL else im(rail)))
        for n in ["sway_%s2" % g for g in GORES] + ["sway_rail_l4", "sway_rail_r4"]:
            self.tread(S, n, floor)
        at = self.at

        def limb(sd, sh, wr, pole):
            el, wr = elbow_of(sh, wr, pole)
            S["sway_%sarm0" % sd] = (sh, swing(at["sway_%sarm1" % sd] - at["sway_%sarm0" % sd], el - sh))
            S["sway_%sarm1" % sd] = (el, swing(at["sway_%shand" % sd] - at["sway_%sarm1" % sd], wr - el))
            return wr
        wr = limb("r", up(SHOULDER * (-1, 1, 1)), np.array(WRISTS[0] if wrist is None else wrist, float), pole)
        if wood:
            e, wr = (np.array(q, float) for q in wood)
            S["sway_rarm1"] = (e, swing(at["sway_rhand"] - at["sway_rarm1"], wr - e))
        S["sway_rhand"] = (wr, frame_of(*blade) @ self.B0.T)
        wr = limb("l", up(SHOULDER), up((WRISTS[1] if left is None else np.array(left, float) + WAIST) - WAIST), pole_l)
        F = Rb @ frame_of(*hand[:2])
        R, c = F @ self.H0.T, hand[2]
        S["sway_lhand"] = (wr, R)
        bend = lambda deg: F @ falls.rot((-deg, 0, 0)) @ self.H0.T     # noqa: E731
        a1 = wr + R @ (at["sway_fist1"] - at["sway_lhand"])
        S["sway_fist1"] = (a1, bend(80 * c))
        S["sway_fist2"] = (a1 + S["sway_fist1"][1] @ (at["sway_fist2"] - at["sway_fist1"]), bend(175 * c))
        S["sway_thumb"] = (wr + R @ (at["sway_thumb"] - at["sway_lhand"]), F @ falls.rot((-40 * c, 0, 30 * c)) @ self.H0.T)
        S["pale"] = (wr + R @ (at["pale"] - at["sway_lhand"]), R) if pale is None else (np.array(pale[0], float), falls.rot(pale[1]))
        S["sway_bed"] = (V3(0, bed, 4), np.eye(3))
        for g, (q, p, F) in self.blooms.items():
            n = "sway_%s%d" % (g, q)
            P, R = S[n]
            o = (blooms or {}).get(g, bloom)
            for h, sg in (("a", 1), ("b", -1)):
                S["sway_%s%s" % (g.replace("g", "bloom", 1).replace("_", ""), h)] = (P + R @ (p - at[n] - F[:, 2] * 1.9 * (1 - o)), R @ F @ falls.rot((-sg * 74 * (1 - o), 0, 0)) @ F.T)
        return S


# ------------------------------------------------------------------ what she is made of

def _petals(k, name, mat, bones, p, F, s, rnd, rows=((5, 1.0, .30, .0), (4, .62, .62, .5)), turn=0.0):
    """An open rose, on two hinged halves: broad outer petals, steeper inner ones. F: its stalk is F's third axis, the hinge its first."""
    for q, (n, far, up, off) in enumerate(rows):
        for i in range(n):
            a = math.tau * (i + off + .25) / n + turn
            d = V3(math.cos(a), math.sin(a), 0)
            L = s * far * rnd.uniform(.9, 1.1)
            bone = bones[0] if d[1] > 0 else bones[-1]
            pt = lambda f, h: list(p + F @ (d * f * L + V3(0, 0, h * s)))      # noqa: E731
            k.tube("%s_%d%d" % (name, q, i), mat, bone, [pt(.10, .08 + q * .1) + [.30 * s, .10], pt(.62, .10 + up * .55) + [.56 * s * (1 - .2 * q), .13], pt(1.0, up) + [.34 * s, .08]], up=list(F @ V3(0, 0, 1)), two_sided=False, lopsided=True)


def _thorn(k, name, bone, p, d, L, w, mat="thorn", hook=(0, 0, 0), **kw):
    d = np.array(d, float) / np.linalg.norm(d)
    p = np.array(p, float)
    kw.setdefault("lopsided", True)
    if name.endswith("_l"):
        kw.pop("lopsided")
    k.tube(name, mat, bone, [list(p - d * .3) + [w, w * .8], list(p + d * L * .5 + V3(*hook) * L * .10) + [w * .5, w * .42], list(p + d * L + V3(*hook) * L * .34) + [.05, .05]], up=[.2, .3, 1], **kw)


def _throne(k, D):
    rnd = random.Random(17)
    j = lambda q: rnd.uniform(-q, q)                                   # noqa: E731
    # the breadths: planks of root laid side by side from her waist to the floor, a rib down each, thorns on the rib, and their ends gone to root
    for i, (g, deg) in enumerate(GORES.items()):
        if g.endswith("_r"):
            continue
        side = g.endswith("_l")
        kw = {} if side else {"lopsided": True}
        nm = lambda n: n + "_" + g                                     # noqa: E731
        a = math.radians(deg)
        out = V3(math.sin(a), 0, math.cos(a))
        pts, outs = D.breadth(g, HEM, WAIST, np.eye(3), 0, V3(0, 0, 0))
        f = drawn(pts)
        P = [f(u) for u in SHARE]
        bones = ["sway_%s%d" % (g, q) for q in HOLD]
        lift = .40 * (i // 2 % 2)
        T = [P[min(q + 1, 7)] - P[max(q - 1, 0)] for q in range(8)]
        T = [t / np.linalg.norm(t) for t in T]
        N = [frame_of(t, D.outward(t, out))[:, 2] for t in T]
        X = [np.cross(t, n) for t, n in zip(T, N)]
        wide = (1.25, 2.05, 2.55, 2.75, 3.05, 3.5, 3.4, 2.5)
        k.tube(nm("plank"), "wood", None, [list(p + n * lift) + [w, .42] for p, n, w in zip(P, N, wide)], bones=bones, up=list(N[0]), **kw)
        bend = lambda q: math.sin(q * 1.9 + i * 1.7) * .55             # the rib does not go straight    # noqa: E731
        k.tube(nm("rib"), "bark", None, [list(P[q] + N[q] * (lift + .55) + X[q] * bend(q)) + [w, w * .85] for q, w in enumerate((.55, .72, .86, .95, .9, .82, .72, .55))], bones=bones, up=list(N[0]), **kw)
        for sd in (1, -1):                                             # thinner ones beside it, that part from it lower down
            k.tube(nm("vein%d" % (sd > 0)), "bark", None, [list(P[q] + N[q] * (lift + .40) + X[q] * (sd * w_ + bend(q) * .5)) + [.34, .34] for q, w_ in ((1, .7), (3, 1.7), (4, 2.0), (5, 2.7), (7, 2.3))], bones=[bones[q] for q in (1, 3, 4, 5, 7)], up=list(N[1]), **kw)
        for c, (q, sd) in enumerate(((1, 1), (3, -1), (4, 1), (5, -1), (6, 1))):
            _thorn(k, nm("gthorn%d" % c), bones[q], P[q] + N[q] * (lift + 1.1) + X[q] * bend(q), N[q] + X[q] * .55 * sd - T[q] * .35, rnd.uniform(1.6, 2.8), .42, **kw)
        for c in range(3):                                             # roots: what she goes on
            s = c - 1
            d = T[7] * (1, .3, 1) + X[7] * s * .55
            d = d / np.linalg.norm(d)
            L = rnd.uniform(3.2, 6.4)
            p = P[7] + X[7] * s * 1.7 + N[7] * lift
            k.tube(nm("root%d" % c), "bark", bones[7], [list(p - d * 1.6 + V3(0, .3, 0)) + [.95, .62], list(p + d * L * .45 + V3(0, .35, 0) + X[7] * j(.5)) + [.62, .5], list(p + d * L + V3(0, -.25, 0) + X[7] * j(1.2)) + [.12, .12]], up=[0, 1, 0], **kw)
    # what is inside: a stem, no legs
    y0 = WAIST[1]
    k.slices("core", "dark", "sway_core", [(y0 + .5, 0, 0, 2.2, 1.7), (y0 - 4, 0, 0, 3.6, 2.9), (y0 - 9.4, 0, 0, 3.4, 3.0)], c=1.2)
    # flowers in it: a bud that is always there, and round it what opens
    for n, (g, (q, p, F)) in enumerate(D.blooms.items()):
        nm = g.replace("g", "bloom", 1).replace("_", "")
        s = (2.9, 2.3, 2.6, 2.4, 2.2, 2.6, 2.4)[n]
        k.tube(nm + "_bud", "petal", "sway_%s%d" % (g, q), [list(p + F @ V3(0, 0, -.7)) + [.35, .35], list(p + F @ V3(0, 0, .5)) + [.62, .62], list(p + F @ V3(0, 0, 1.35)) + [.18, .18]], up=list(F[:, 1]), lopsided=True)
        for h in range(3):
            a = math.tau * h / 3 + .5
            d = F @ V3(math.cos(a), math.sin(a), .1)
            k.tube("%s_sepal%d" % (nm, h), "leaf", "sway_%s%d" % (g, q), [list(p + F @ V3(0, 0, -.35) + d * .3) + [.4, .1], list(p + d * s * .75) + [.55, .1], list(p + d * s * 1.25 + F @ V3(0, 0, -.2)) + [.06, .06]], up=list(F[:, 2]), lopsided=True)
        _petals(k, nm, "petal", ["sway_%sa" % nm, "sway_%sb" % nm], p, F, s, rnd, turn=0.0)
    # the back of the chair: seven staves grown side by side, no two of one height
    for i in STAVES:
        n = i + 3
        pts = D.stave(i, BACK, WAIST, np.eye(3))
        f = drawn(pts)
        bs = ["sway_s%d%d" % (n, q) for q in (0, 0, 1, 1, 1)]
        us = (0, .30, .5, .72, .90)
        P = [f(u) for u in us]
        d = P[-1] - P[-2]
        d /= np.linalg.norm(d)
        x = np.cross(d, V3(0, 0, -1))
        k.tube("stave%d" % n, "wood", None, [list(p + V3(0, 0, -.35 * (n % 2))) + [w, h] for p, w, h in zip(P, (1.35, 1.5, 1.55, 1.25, .8), (.75, .7, .6, .5, .42))], bones=bs, up=[0, 0, -1], lopsided=True)
        k.tube("staverib%d" % n, "bark", None, [list(p + V3(j(.3), 0, .75)) + [w, w] for p, w in zip(P, (.62, .60, .55, .45, .34))], bones=bs, up=[0, 0, -1], lopsided=True)
        if n != 1:                                                     # one of them has been broken off, long ago
            _thorn(k, "stavetip%d" % n, bs[-1], P[-1], d, TALL[i] * .15 + 1.2, .72, "bark", hook=(-.25 * i, 0, .2))
        else:
            for c in range(3):
                _thorn(k, "stavesplit%d" % c, bs[-1], P[-1] + x * (c - 1) * .45, d + x * (c - 1) * .15, 1.1 + .7 * c, .3, "bark")
        for c, (u, sd) in enumerate(((.42, 1), (.60, -1), (.80, 1))):
            p = f(u)
            _thorn(k, "sthorn%d_%d" % (n, c), bs[2] if u >= .5 else bs[0], p + x * sd * 1.1, x * sd + d * .75 + V3(0, 0, .25), rnd.uniform(1.6, 3.0), .42)
    # the arms of the chair
    f = drawn(RAIL)
    us = (0, .10, .2, .4, .6, .8, 1)
    bs = ["sway_rail_l%d" % q for q in (0, 0, 1, 2, 3, 4, 4)]
    P = [f(u) for u in us]
    k.tube("rail_l", "wood", None, [list(p) + [w, w * .9] for p, w in zip(P, (1.2, 1.25, 1.2, 1.1, .95, .8, .5))], bones=bs, up=[0, 1, .3])
    k.tube("railvine_l", "bark", None, [list(f(u) + V3(math.sin(u * 19) * 1.0, math.cos(u * 19) * 1.0, math.cos(u * 19) * .6)) + [.42, .42] for u in (.02, .12, .2, .3, .4, .5, .6, .7, .8, .9)], bones=["sway_rail_l%d" % q for q in (0, 0, 1, 1, 2, 2, 3, 3, 4, 4)], up=[0, 1, .3])
    for c in range(8):
        u = .12 + c * .11
        T = f(u + .02) - f(u - .02)
        o = np.cross(T, V3(math.cos(c * 2.1), math.sin(c * 2.1), .4))
        _thorn(k, "rthorn%d_l" % c, "sway_rail_l%d" % min(4, int(u * 5)), f(u) + o / np.linalg.norm(o) * .8, o / np.linalg.norm(o) + T / np.linalg.norm(T) * .5, rnd.uniform(1.4, 2.6), .38)
    d = (f(1) - f(.96)) / np.linalg.norm(f(1) - f(.96))
    _thorn(k, "railtip_l", "sway_rail_l4", f(1), d, 3.4, .5, "bark")
    # what will grow where she sat
    for c in range(9):
        a = math.tau * c / 8 + .3
        R_ = 0 if c == 8 else 3.6 + 1.0 * (c % 2)
        p = V3(math.sin(a) * R_ * 1.15, -14 + rnd.uniform(-.2, .7) + (1.0 if c == 8 else 0), 4 + math.cos(a) * R_)
        F = frame_of((math.cos(a + 1), 0, math.sin(a + 1)), (math.sin(a) * .5 * (c != 8), 1, math.cos(a) * .5 * (c != 8) + .15))
        s = rnd.uniform(1.9, 2.7)
        _petals(k, "bed%d" % c, "petal", ["sway_bed"], p, F, s, rnd, rows=((5, 1.0, .35, 0), (3, .55, .7, .5)), turn=c)
        k.tube("bedstem%d" % c, "bark", "sway_bed", [list(p + F @ V3(0, 0, .5)) + [.45, .45], list(p + V3(j(.5), -3.4, j(.5))) + [.4, .4]], lopsided=True)
        d = F @ V3(math.cos(c), math.sin(c), .1)
        k.tube("bedleaf%d" % c, "leaf", "sway_bed", [list(p + d * .5) + [.5, .1], list(p + d * s * 1.0 + V3(0, -.2, 0)) + [.9, .12], list(p + d * s * 1.7 + V3(0, -.5, 0)) + [.08, .08]], up=[0, 1, 0], lopsided=True)


def _queen(k, D):
    rnd = random.Random(5)
    y0 = WAIST[1]
    W, U = {"bone": "sway_waist"}, {"bone": "sway_bust"}
    # wood up to under her breast, then nobody can say where it ends and she begins
    k.slices("bodice", "wood", None, [(y0 + 8.3, 0, .25, 3.5, 2.35, U), (y0 + 6.6, 0, .30, 3.35, 2.45, U), (y0 + 4.4, 0, .05, 2.6, 1.9, W), (y0 + 2.0, 0, 0, 2.15, 1.65, W), (y0 + .2, 0, 0, 2.6, 2.0, W), (y0 - 1.6, 0, 0, 3.3, 2.7, W)], c=1.0)
    k.slices("breast", "skin", "sway_bust", [(y0 + 12.0, 0, -.25, 1.9, 1.1), (y0 + 11.2, 0, -.15, 3.9, 1.55), (y0 + 9.8, 0, .1, 4.0, 1.95), (y0 + 7.8, 0, .3, 3.2, 2.2)], c=.9)
    k.slices("neck", "skin", None, [(y0 + 14.6, 0, .1, 1.0, 1.0, {"bone": "head"}), (y0 + 13.0, 0, -.1, 1.0, 1.0, {"bone": "head"}), (y0 + 11.4, 0, -.25, 1.4, 1.2, U)], c=.4)
    for i, x in enumerate((-2.6, -1.35, 0, 1.35, 2.6)):               # and goes on over her in points
        h = (11.0, 9.7, 8.9, 9.9, 10.4)[i]
        z = 2.45 - .10 * x * x
        k.tube("bodicepoint%d" % i, "bark", None, [[x * .62, y0 + .6, z - .35, .5, .35], [x * .9, y0 + 5.6, z + .15, .62, .35], [x * 1.05, y0 + 8.0, z + .15, .55, .3], [x * (1.2 if i % 4 else 1.35), y0 + h, z - .35, .08, .08]], bones=["sway_waist", "sway_bust", "sway_bust", "sway_bust"], up=[0, 0, 1], lopsided=True)
    for i in range(6):                                                 # her girdle, of thorn
        a = math.tau * (i + .5) / 6
        _thorn(k, "girdle%d" % i, "sway_waist", (math.sin(a) * 2.6, y0 + .3, math.cos(a) * 2.1), (math.sin(a), -.5, math.cos(a)), rnd.uniform(1.6, 2.4), .5)
    # her head: narrow, grave, a long neck; the lids are cut into it, and what looks out can be shut away behind them
    hy, hw, hh, hd, hz = y0 + 16.2, 1.68, 2.35, 1.85, .25
    fz = hz + hd
    k.slices("skull", "skin", "head", [(hy + hh, 0, hz - .3, hw * .6, hd * .62), (hy + hh * .68, 0, hz - .1, hw * .92, hd * .92), (hy + hh * .25, 0, hz, hw, hd * .97), (hy - hh * .16, 0, hz + .03, hw * .96, hd * .95), (hy - hh * .54, 0, hz + .12, hw * .74, hd * .88), (hy - hh * .86, 0, hz + .25, hw * .44, hd * .76), (hy - hh, 0, hz + .30, hw * .28, hd * .60)], c=hw * .42, top=.78)
    k.along("nose", "skin", "head", [(fz - .30, 0, hy + hh * .10, .13, .34), (fz + .14, 0, hy - hh * .12, .17, .24), (fz + .32, 0, hy - hh * .20, .16, .10)])
    k.along("orb_l", "white", "head", [(fz - .6, .74, hy + .06, .36, .17), (fz - .055, .74, hy + .06, .36, .17)])
    k.along("eyelid_l", "skin", "sway_lids", [(fz - .7, .74, hy + .08, .47, .27), (fz + .05, .74, hy + .04, .44, .24)])
    k.along("lashes_l", "hair", "sway_lids", [(fz - .5, .74, hy - .20, .45, .05), (fz + .10, .76, hy - .23, .42, .05)])
    k.along("lidfold_l", "skin", "head", [(fz - .6, .74, hy + .36, .46, .09), (fz + .06, .74, hy + .32, .43, .07)])
    k.tube("brow_l", "hair", "head", [[.30, hy + .74, fz - .02, .055, .08], [.80, hy + .67, fz - .04, .065, .08], [1.30, hy + .48, fz - .30, .045, .06]], up=[0, 0, 1])
    k.along("lip", "lips", "head", [(fz - .35, 0, hy - hh * .50, .44, .11), (fz + .07, 0, hy - hh * .50, .36, .10)])
    k.along("lip2", "lips", "head", [(fz - .35, 0, hy - hh * .595, .36, .10), (fz + .05, 0, hy - hh * .59, .27, .09)])
    # her hair has grown into the wood; two locks have not
    k.slices("hair", "hair", "head", [(hy + hh * 1.08, 0, hz - .45, hw * .66, hd * .66), (hy + hh * .74, 0, hz - .30, hw * 1.08, hd * 1.02), (hy + hh * .1, 0, hz - .75, hw * 1.14, hd * .86), (hy - hh * .7, 0, hz - 1.3, hw * 1.0, hd * .56), (hy - hh * 1.5, 0, hz - 1.55, hw * .8, hd * .42)], c=.6)
    k.cut("hair", z=[hz + hd * .34, 99], y=[0, hy + hh * .62])
    k.tube("lock_l", "hair", None, [[1.5, hy + 1.1, hz + .5, .42, .30], [1.95, hy - .8, hz + .2, .48, .36], [1.9, hy - 3.2, hz + .2, .45, .36], [2.3, hy - 5.8, 1.5, .46, .32], [2.5, hy - 9.0, 2.3, .38, .28], [2.2, hy - 12.0, 2.5, .10, .08]], bones=["head", "head", "head", "sway_bust", "sway_bust", "sway_bust"], up=[0, 0, 1])
    # a band of thorn round her brow: small, for the chair is her crown
    n = 9
    ring = lambda a, o=0, h=0: V3(math.sin(a) * (hw * 1.12 + o), hy + hh * .60 + .30 * math.cos(a) + h, hz - .12 + math.cos(a) * (hd * 1.06 + o))      # noqa: E731
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1.15) / n
        k.tube("band%d" % i, "bark", "head", [list(ring(a, 0, .15)) + [.22, .24], list(ring((a + b) / 2, .16, -.05)) + [.26, .24], list(ring(b, 0, -.12)) + [.2, .2]], up=[0, 1, 0], lopsided=True)
        m = (a + b) / 2
        _thorn(k, "bandthorn%d" % i, "head", ring(m, .1), (math.sin(m) * .55, 1.0, math.cos(m) * .45), (2.4, 1.3, 1.9, 1.2, 1.6, 1.4, 1.2, 2.0, 1.4)[i], .24)
    # the living arm
    sh, el, wr = (D.at["sway_larm0"], D.at["sway_larm1"], D.at["sway_lhand"])
    k.tube("upperarm", "skin", "sway_larm0", [list(sh + V3(-.7, .5, 0)) + [1.0, 1.0], list(lerp(sh, el, .22)) + [1.12, 1.1], list(lerp(sh, el, .7)) + [.86, .86], list(lerp(sh, el, 1.03)) + [.74, .74]], up=[0, 0, 1], lopsided=True)
    k.tube("forearm", "skin", "sway_larm1", [list(lerp(el, wr, -.03)) + [.76, .76], list(lerp(el, wr, .28)) + [.88, .80], list(lerp(el, wr, .72)) + [.62, .56], list(lerp(el, wr, 1.04)) + [.56, .44]], up=list(HAND[1]), lopsided=True)
    f = lambda a_, b_, u: lerp(a_, b_, u)                              # noqa: E731
    for i in range(2):                                                 # a briar has gone up it and has let its thorns grow in
        s0, s1, bone = ((sh, el, "sway_larm0"), (el, wr, "sway_larm1"))[i]
        ax = (s1 - s0) / np.linalg.norm(s1 - s0)
        s = np.cross(ax, V3(0, 0, 1))
        s /= np.linalg.norm(s)
        t = np.cross(ax, s)
        pts = [f(s0, s1, .06 + u * .15) + (s * math.cos(u * 1.15) + t * math.sin(u * 1.15)) * (1.12 - .05 * u - .2 * i) for u in range(6)]
        k.tube("armbriar%d" % i, "bark", bone, [list(p) + [.2, .2] for p in pts], lopsided=True)
        for c in (1, 3, 4):
            _thorn(k, "armthorn%d_%d" % (i, c), bone, pts[c], pts[c] - f(s0, s1, .06 + c * .15), 1.0, .17)
    F, up = D.H0, list(D.H0[:, 2])
    at = lambda a, b, c: list(wr + F @ V3(a, b, c))                    # noqa: E731
    k.tube("palm", "skin", "sway_lhand", [at(0, -.2, 0) + [.56, .44], at(.05, .8, 0) + [.98, .50], at(0, 2.0, 0) + [1.18, .44], at(0, 2.7, -.02) + [1.12, .36]], up=up, lopsided=True)
    for i, (x, L) in enumerate(((.86, 3.0), (.29, 3.4), (-.29, 3.1), (-.84, 2.4))):
        k.tube("finger%d" % i, "skin", "sway_fist1", [at(x, 2.4, 0) + [.28, .29], at(x * 1.06, 2.5 + L * .47, .03) + [.26, .26]], up=up, lopsided=True)
        k.tube("fingertip%d" % i, "skin", "sway_fist2", [at(x * 1.05, 2.4 + L * .44, .03) + [.25, .25], at(x * 1.1, 2.5 + L * .85, 0) + [.21, .21], at(x * 1.12, 2.5 + L * 1.02, -.04) + [.10, .11]], up=up, lopsided=True)
    k.tube("thumb", "skin", "sway_thumb", [at(.65, .6, -.05) + [.38, .36], at(1.5, 1.7, -.15) + [.32, .3], at(1.8, 2.8, -.2) + [.14, .15]], up=up, lopsided=True)
    # the other is the chair's
    sh, el, wr = (D.at["sway_rarm0"], D.at["sway_rarm1"], D.at["sway_rhand"])
    k.tube("stump", "skin", "sway_rarm0", [list(sh + V3(.7, .5, 0)) + [1.0, 1.0], list(lerp(sh, el, .25)) + [1.1, 1.08], list(lerp(sh, el, .52)) + [.95, .95]], up=[0, 0, 1], lopsided=True)
    k.tube("graft", "wood", "sway_rarm0", [list(lerp(sh, el, .36)) + [1.05, 1.05], list(lerp(sh, el, .62)) + [1.35, 1.3], list(lerp(sh, el, 1.04)) + [1.3, 1.25]], up=[0, 0, 1], lopsided=True)
    ax = (el - sh) / np.linalg.norm(el - sh)
    s = np.cross(ax, V3(0, 0, 1))
    s /= np.linalg.norm(s)
    for c in range(5):                                                 # fingers of wood that go up into the skin
        a = math.tau * c / 5
        o = s * math.cos(a) + np.cross(ax, s) * math.sin(a)
        k.tube("graftroot%d" % c, "bark", "sway_rarm0", [list(lerp(sh, el, .56) + o * 1.15) + [.4, .3], list(lerp(sh, el, .30) + o * 1.08) + [.28, .2], list(lerp(sh, el, rnd.uniform(-.02, .14)) + o * .95) + [.06, .06]], up=list(o), lopsided=True)
    k.tube("woodarm", "wood", "sway_rarm1", [list(lerp(el, wr, -.06)) + [1.3, 1.3], list(lerp(el, wr, .3)) + [1.5, 1.35], list(lerp(el, wr, .75)) + [1.3, 1.2], list(lerp(el, wr, 1.05)) + [1.45, 1.25]], up=[0, 1, .3], lopsided=True)
    ax = (wr - el) / np.linalg.norm(wr - el)
    s = np.cross(ax, V3(0, 1, 0))
    s /= np.linalg.norm(s)
    t = np.cross(s, ax)
    k.tube("woodvine", "bark", "sway_rarm1", [list(lerp(el, wr, .02 + u * .16) + (s * math.cos(u * 1.2) + t * math.sin(u * 1.2)) * 1.35) + [.42, .42] for u in range(7)], lopsided=True)
    for c in range(5):
        a = c * 2.2
        o = s * math.cos(a) + t * math.sin(a)
        _thorn(k, "woodthorn%d" % c, "sway_rarm1", lerp(el, wr, .1 + c * .2) + o * 1.1, o - ax * .5, rnd.uniform(1.6, 2.8), .42)
    F = D.B0                                                          # the thorn: across, along, toward its hook
    at = lambda a, b, c: list(wr + F @ V3(a, b, c))                    # noqa: E731
    k.tube("blade", "thorn", "sway_rhand", [at(0, -1.2, 0) + [1.25, 1.35], at(.1, 2.2, -.5) + [1.3, 1.7], at(0, 6.5, -1.2) + [.95, 1.55], at(-.1, 11, -.8) + [.65, 1.2], at(0, 14.8, .9) + [.36, .75], at(0, 17.6, 3.4) + [.05, .06]], up=list(F[:, 2]), lopsided=True)
    k.tube("bladeback", "bark", "sway_rhand", [at(0, -.6, -1.2) + [.6, .5], at(0, 3.4, -2.2) + [.55, .5], at(0, 8.0, -2.7) + [.42, .4], at(0, 12, -2.0) + [.12, .12]], up=list(F[:, 2]), lopsided=True)
    for c, (b, z, d, L) in enumerate(((1.6, -2.0, (.3, .25, -1), 3.0), (5.6, -2.6, (-.2, .45, -1), 3.6), (3.4, 1.3, (-.5, .5, 1), 2.6), (9.2, -2.2, (.1, .7, -1), 2.4))):
        _thorn(k, "bladethorn%d" % c, "sway_rhand", V3(*at(0, b, z)), F @ V3(*d), L, .5)
    for c, x in enumerate((-.9, -.3, .4, 1.0)):                        # the hand that was: four knuckles in the wood
        k.tube("woodfinger%d" % c, "bark", "sway_rhand", [at(x, -.2, 1.0) + [.38, .38], at(x * 1.1, 1.8, 1.9) + [.34, .34], at(x * 1.0, 3.9, 1.5) + [.12, .12]], up=list(F[:, 2]), lopsided=True)
    # what she has in her hand and does not let go of: the one flower that somebody brought
    p, F = D.at["pale"], D.H0
    A = np.stack([-F[:, 1], F[:, 2], F[:, 0]], 1)                       # its stalk goes up out of the fist by the thumb
    A = A * (np.sign(np.linalg.det(A)), 1, 1)
    k.tube("paleflower_stem", "leaf", "pale", [list(p + A @ V3(0, 0, -4.6)) + [.14, .14], list(p + A @ V3(.25, 0, -1.5)) + [.17, .17], list(p + A @ V3(0, .2, 2.0)) + [.2, .2]], up=list(A[:, 1]), lopsided=True)
    q = p + A @ V3(0, .35, 2.1)
    B = np.stack([A[:, 0], np.cross(A @ V3(0, .55, .83), A[:, 0]), A @ V3(0, .55, .83)], 1)      # and looks out from her a little
    _petals(k, "paleflower", "palepetal", ["pale"], q, B, 1.75, rnd, rows=((5, 1.0, .30, 0), (4, .66, .62, .5)))
    k.block("paleflower_heart", "heart", "pale", list(q + B @ V3(0, 0, .75)), (.42, .42, .42), rot=[35, 20, 45], lopsided=True)
    for c in range(2):
        d = A @ V3((-1, 1)[c], .3, .35)
        k.tube("paleflower_leaf%d" % c, "leaf", "pale", [list(p + A @ V3(0, 0, .3 + c * .5)) + [.14, .06], list(p + A @ V3(0, 0, .5 + c * .5) + d * 1.0) + [.42, .08], list(p + A @ V3(0, 0, .6 + c * .5) + d * 2.0) + [.05, .05]], up=list(A[:, 2]), lopsided=True)


def _face_bone(k):
    for q in k.parts:
        if q.get("bone") == "head":
            q["bone"] = "sway_face"
        for t in q.get("rings", []):
            if t.get("bone") == "head":
                t["bone"] = "sway_face"
        if "bones" in q:
            q["bones"] = ["sway_face" if b == "head" else b for b in q["bones"]]


def boss_thorn_queen():
    k = Kit("boss_thorn_queen", "The thorn queen: an old throne of black thorn in the fey hollow with somebody asleep in it, until the chair stands up, and there is no chair and no other. Her one living hand has a white flower in it that somebody once brought her, and never strikes. When the thorn goes up, look at the red flowers in her skirt. If they shut, she will not strike from above.", .3)
    for m, kd, f in (("wood", "matte", dict(grain=.16, streak=6, top=.12, under=.24, edge=.12)), ("bark", "matte", dict(grain=.20, streak=4, top=.14, under=.22, edge=.10)), ("thorn", "chitin", dict(grain=.10, streak=3, top=.12, under=.18, edge=.10)), ("dark", "matte", dict(grain=.04, top=0, under=0, edge=0)),
                     ("petal", "cloth", dict(grain=.10, streak=3, top=.10, under=.26, edge=.12)), ("leaf", "leaf", dict(grain=.12)), ("skin", "leather", dict(grain=.05, top=.06, under=.18, edge=.05)), ("white", "eye", dict(grain=0, top=0, under=0, edge=0)), ("lips", "leather", dict(grain=.03)), ("hair", "hair", dict(grain=.16, streak=5)),
                     ("palepetal", "cloth", dict(grain=.05, top=.06, under=.12, edge=.10)), ("heart", "glow", dict(grain=0, top=0, under=0, edge=0))):
        k.mat(m, kd, **f)
    k.colors.update({"wood": "#2f2833", "wood_deep": "#19151d", "wood_light": "#51465a", "bark": "#3a313c", "bark_grey": "#6a646b", "thorn": "#241d27", "thorn_tip": "#7b6a6d", "dark": "#0d0b10", "petal": "#5f0f1b", "petal_deep": "#30070f", "petal_light": "#7c1f27", "leaf": "#2b3029", "leaf_deep": "#1b1f1c",
                     "skin": "#b9b1a4", "skin_deep": "#7b727a", "skin_light": "#d3ccbe", "vein": "#574a5e", "white": "#a5a6a2", "iris": "#38323f", "lips": "#77666a", "hair": "#1c1922", "hair_deep": "#100e14", "palepetal": "#d5d3c4", "pale_deep": "#8f9484", "heart": "#dfe6c0"})
    D = Throne(k)
    _throne(k, D)
    _queen(k, D)
    _face_bone(k)
    y0 = WAIST[1]
    WD = ["plank_*", "stave*", "rail_*", "bodice", "graft", "woodarm"]
    k.tint("wood_deep", .75, WD, spots={"scale": 1.4, "stretch": [1, .22, 1], "min": .55, "seed": 3})
    k.tint("wood_light", .60, WD, spots={"scale": 1.1, "stretch": [1, .16, 1], "min": .64, "seed": 7})
    k.tint("bark_grey", .55, WD + ["rib_*", "staverib*", "railvine_*"], spots={"scale": 2.2, "min": .66, "seed": 11})                     # lichen
    k.tint("wood_deep", .70, ["plank_*", "rib_*", "root*"], y=[-9, 5.5], soft=5)
    k.tint("bark_grey", .40, ["rib_*", "vein*", "staverib*"], spots={"scale": .8, "min": .58, "seed": 13})
    k.tint("wood_deep", .8, ["root*"], spots={"scale": 1.0, "min": .5, "seed": 15})
    k.tint("bark_grey", .7, ["stavetip*"], y=[y0 + 20, 99], soft=3)
    k.tint("thorn_tip", .6, ["blade"], spots={"scale": 1.0, "stretch": [1, .3, 1], "min": .60, "seed": 17})
    k.tint("petal_deep", .75, ["bloom*", "bed*"], spots={"scale": 1.1, "min": .50, "seed": 19})
    k.tint("petal_light", .5, ["bloom*", "bed*"], spots={"scale": .8, "min": .66, "seed": 21})
    k.tint("pale_deep", .5, ["paleflower_0*", "paleflower_1*"], spots={"scale": .8, "min": .60, "seed": 23})
    k.tint("skin_deep", .22, ["breast", "neck", "upperarm", "forearm", "stump", "palm"], spots={"scale": 2.4, "min": .52, "seed": 25})
    k.tint("vein", .45, ["stump", "breast"], ax=[2.2, 9], spots={"scale": .7, "stretch": [.5, 1, .5], "min": .56, "seed": 27})                   # it shows through
    k.tint("skin_deep", .60, ["fingertip*", "thumb"], spots={"scale": .8, "min": .4, "seed": 29})
    hy = y0 + 16.2
    k.tint("skin_light", .35, ["skull"], z=[1.0, 99], y=[hy - .9, hy - .25], ax=[.6, 99], soft=.2)
    k.tint("skin_deep", .45, ["skull"], z=[1.2, 99], y=[hy - .25, hy + .5], ax=[.3, 1.3], soft=.25)
    k.tint("skin_deep", .35, ["skull"], z=[1.0, 99], y=[hy - 1.6, hy - .8], ax=[1.0, 99], soft=.3)
    k.tint("skin_deep", .35, ["eyelid_*"], spots={"scale": .5, "min": .4, "seed": 31})
    k.tint("iris", 1, ["orb_*"], ax=[.55, .92])
    k.tint("hair_deep", 1, ["orb_*"], ax=[.65, .80], y=[hy - .02, hy + .16])
    k.tint("hair_deep", .7, ["hair", "lock_*"], spots={"scale": .9, "stretch": [1, .2, 1], "min": .5, "seed": 33})
    k.coats = {"asleep": {}}
    k.look = {"rim": .32, "glow_energy": .9, "eye_shine": .5}
    k.extra.update(grand=True, hot=["gaze", "signature"], impact="wood", stature={"height": 2.9, "radius": .72, "length": 1.6, "clear": 0.0})
    k.life = {"body": "sway_waist", "head": "head", "look": [["head", .35, .3, 0]], "points": {"head": {"bone": "head", "at": [0, r(hy), 2.1]}, "weapon_r": {"bone": "sway_rhand", "at": [r(v) for v in D.at["sway_rhand"] + D.B0 @ V3(0, 9, -.5)]}}}
    leaves(k, ["paleflower*"], "pale", list(D.at["pale"]))
    _queen_clips(k, D)
    return k


# ------------------------------------------------------------------ what she does

SEAT = {"gf": ((0, 12.2, .4), (0, 13.0, 5.5), (0, 12.6, 10.6), (0, 9.4, 13.8), (0, 4, 14.6), (0, .8, 17.4)), "ga": ((1.4, 12.1, .2), (4.4, 12.8, 5.5), (5.4, 12.2, 10.4), (5.8, 9.2, 13.4), (6.0, 4, 14.0), (7.0, .8, 16.6)),
        "gb": ((2.3, 12, -.8), (6.6, 11.8, 2.6), (8.8, 11.2, 7.6), (9.6, 8.4, 10.8), (10.0, 3.6, 11.4), (12.4, .8, 13.6)), "gc": ((2.5, 12, -2), (7.2, 11.6, -2.4), (9.8, 10.2, -2.0), (10.4, 6.6, -1.8), (10.6, 3, -1.6), (13.6, .8, -1)),
        "gd": ((1.6, 12, -3.6), (5.4, 11.4, -6.6), (7.8, 9.8, -8.0), (8.4, 6.4, -8.4), (8.6, 3, -8.8), (11, .8, -11.4)), "gt": ((0, 12, -4), (0, 11.4, -7.6), (0, 9.6, -9.0), (0, 6.2, -9.4), (0, 3, -9.8), (0, .8, -13))}
REST = (0, 12.2, -2)
CHAIR = (2.65, .8, 4, 3)
ARMREST = ((7.2, 8, -6.2), (8.6, 13.4, -6.8), (9.6, 16.2, -2.6), (9.9, 16.4, 5), (10.2, 12.6, 11.4), (10.4, .9, 13.4))


def _queen_clips(k, D):
    g = mk_ground(k)
    D.soles = {n: g.v[g.b == i] * 16 for i, n in enumerate(g.names) if n.startswith("sway_g") or n.startswith("sway_rail")}
    S = D.state
    k.clips.clear()
    stems = ["sway_" + g for g in GORES]

    def creep(amp=1.0, wave=1.0, cyc=1):
        """Her roots feel their way, one after another round her; that is how she goes."""
        out = []
        for i, s in enumerate(stems):
            at_ = (GORES[s[5:]] % 360) / 360
            out += [{"bone": s + "1", "ch": "rx", "amp": r(1.6 * amp, 1), "k": cyc, "at": r(at_ * wave % 1, 2)}, {"bone": s + "2", "ch": "rx", "amp": r(3.4 * amp, 1), "k": cyc, "at": r((at_ * wave + .22) % 1, 2)}]
        return out

    def breath(amp=1.0):
        out = [{"bone": "sway_bust", "ch": "rx", "amp": r(1.2 * amp, 1), "at": .1}, {"bone": "head", "ch": "rx", "amp": r(-1.4 * amp, 1), "at": .2}]
        return out + [{"bone": "sway_s%d1" % (i + 3), "ch": "rz", "amp": r(-.7 * i * amp, 1), "at": .15} for i in STAVES if i]
    stand = S(head=(2, 0, 0), lean=(0, 0, -1.5), hems={"gc_r": ((2.6, 0), (5.4, -4.4), (6.8, -11), (9.0, -17), (14, -21.4), (20.6, -23.2))})
    s0, end = (0, stand), (1, stand)
    k.loop("stand", D.pose(stand), breath() + creep(.35), 6.4)
    # ---- she does not step. She stands quite still, and is nearer
    fore, aft = ((2.6, 0), (6.2, -4.0), (8.6, -10), (12.4, -16.6), (17.4, -21), (22, -23.2)), ((2.6, 0), (4.8, -5), (6.4, -11.6), (9.6, -18), (15.4, -22), (22.6, -23.2))
    go = S(floor=1.2, waist=(0, 23.4, 1), lean=(6, 0, 0), head=(-4, 0, 0), hem=HEM, hems={"gf": fore, "ga": fore, "gt": aft, "gd": aft}, drag=(0, 0, -2.5), back=(1.45, 9, 15, 9), rail=((4.0, 22.2, -2.6), (10, 21.4, -8), (15.6, 25.4, -12), (18.6, 32.4, -14), (17.8, 40, -13.4), (14, 45, -11.6)), wrist=(-11, 20.6, 5), blade=((-.12, -.80, -.58), (0, -.58, .80)))
    k.loop("walk", D.pose(go), breath(1.2) + creep(2.6, 1, 2) + [{"bone": "body", "ch": "y", "amp": .3, "k": 2, "at": .1}], 3.0)
    rush = S(floor=1.9, waist=(0, 21, 4), lean=(22, 0, 0), head=(-18, 0, 0), hem=HEM, hems={"gf": fore, "ga": fore, "gt": aft, "gd": aft}, drag=(0, 0, -7), back=(1.45, 7, 24, 12), rail=((4.0, 20, -.6), (8.4, 22, -7), (12, 25, -14), (13.6, 28.6, -21), (13, 31, -28), (11, 32, -34)), wrist=(-12, 21, 9), blade=((-.25, -.62, -.74), (0, -.74, .62)))
    k.loop("run", D.pose(rush), breath(1.2) + creep(3.0, 1, 2) + [{"bone": "body", "ch": "y", "amp": .5, "k": 2, "at": .1}], 1.7)
    # ---- PARRY: she draws herself up narrow, and the thorn stands over her
    tall_ = ((2.6, 0), (4.4, -5), (5.2, -12), (6.2, -19), (8.8, -23.4), (13.4, -25.2))
    raised = dict(lean=(-5, 6, 3), bust=(-5, 6, 2), head=(8, -8, -3), hem=tall_, back=(1.4, 8, 5, 4), rail=((4.0, 24.4, -3.6), (6.6, 23.6, -9), (8.0, 19, -14.6), (8.4, 13.4, -18.8), (8.4, 8, -22), (9.0, 4.8, -26)), pole=(-1, -.1, .2))
    high = S(waist=(0, 26, -1), wrist=(-8.6, 44.0, 1.0), blade=((.40, .88, -.24), (.1, .22, .97)), **raised)
    high1 = S(waist=(0, 26.4, -1.6), wrist=(-8.6, 44.4, -.4), blade=((.40, .86, -.31), (.1, .30, .95)), **raised)
    D.keys("rear", [s0, (.62, high), (.80, high), (1, high1)], 1.1)
    chop = dict(lean=(32, -10, 0), bust=(14, -8, 0), head=(-22, 10, 0), hem=HEM, drag=(0, 0, -5), back=(1.45, 9, -6, -6), rail=((4.0, 19, 2), (9.4, 23.4, -3), (13.6, 20.6, -8), (15, 13, -11), (15.6, 7.6, -13), (17, 4.4, -17)), pole=(-1, .5, -.2))
    down = S(waist=(0, 20.4, 7), wrist=(-2.6, 20.6, 27.4), blade=((.06, -.50, .86), (0, -.86, -.50)), **chop)
    down1 = S(waist=(0, 19.8, 7), wrist=(-2.2, 14.0, 26.6), blade=((.06, -.42, .90), (0, -.90, -.42)), **chop)
    D.goes_on("strike", "rear", [(0, high1), (LAND, down), (.70, down1), end], .95)
    # ---- NO PARRY: down she sinks, and the skirt goes out over the floor to both sides with all its flowers open
    ray, ray_ = ((2.6, 0), (9, 1.2), (16, .6), (23, -1.6), (28.6, -3.6), (33.6, -3)), ((2.6, 0), (8.4, -.6), (14.4, -2.4), (20.4, -5.6), (25.4, -8), (30, -7.4))
    flat = ((2.6, 0), (7.4, -1.6), (11.6, -5.4), (15.6, -10), (20, -13.8), (25, -15.4))
    low = dict(lean=(12, 0, 0), bust=(8, 0, 0), head=(-14, 0, 0), hem=flat, hems={"gb": ray, "gc": ray, "gd": ray_}, back=(1.6, 16, 22, 10), rail=((4.0, 15, -2), (10, 20.4, -3), (17, 21.6, -1), (24, 19, 2.4), (30, 15.4, 5), (34, 13.4, 9)), wrist=(-17.6, 24, 7), blade=((-.86, -.10, .50), (.50, 0, .86)), pole=(-.5, 1, -.8))
    wide = S(waist=(0, 16, -1), **low)
    wide1 = S(**dict(low, waist=(0, 15.6, -1.4), twist=-12))
    D.keys("rear2", [s0, (.60, wide), (.80, wide), (1, wide1)], 1.1)
    disc, disc_ = ((2.6, 0), (9, .6), (16, -.6), (23, -3), (29.4, -4.6), (34.6, -4)), ((2.6, 0), (9, 0), (15.6, -2), (22, -5), (27.6, -7), (32, -6.6))
    swept = S(floor=.9, waist=(0, 15.6, 2), lean=(10, 16, 0), head=(-6, 10, 0), hem=disc, hems={"ga": disc_, "gc": disc_, "gt": disc_}, twist=62, back=(1.6, 14, 18, 8), rail=((4.0, 15, 0), (9, 19.6, 6), (10, 20, 14), (6, 18, 21), (0, 15.6, 26), (-7, 14, 29)), rail_r=((-4.0, 15, -3), (-9, 19.6, -8), (-10, 20, -15), (-6, 18, -22), (0, 15.6, -27), (7, 14, -30)), wrist=(-13, 22, 13), blade=((.40, -.18, .90), (.90, 0, -.40)), pole=(-.5, 1, -.8))
    settle_ = S(floor=.9, waist=(0, 17.6, 1), lean=(8, 22, 0), head=(0, 6, 0), hem=((2.6, 0), (7, -2), (11, -6), (15, -11), (20, -15), (26, -16.8)), twist=80, back=(1.5, 12, 14, 8), rail=((4.0, 17, 0), (9, 21, 4), (11, 18, 11), (8, 11, 17), (4, 5, 21), (0, 1.4, 26)), rail_r=((-4.0, 17, -3), (-9, 21, -7), (-11, 18, -14), (-8, 11, -20), (-4, 5, -24), (0, 1.4, -29)), wrist=(-11, 20, 11), blade=((.1, -.70, .70), (0, .7, .7)))
    D.goes_on("strike2", "rear2", [(0, wide1), (LAND, swept), (.74, settle_), end], 1.05)
    # ---- the plain blow: her hands stay where they are, and the arm of the chair lashes over her shoulder's height
    cock = S(waist=(0, 23.6, -.6), lean=(-2, -14, 0), head=(2, 14, 0), twist=-10, rail=((4.0, 22.6, -3.4), (10, 28.6, -7.6), (16.4, 34, -9), (22.4, 33.4, -13), (24.4, 27.6, -18), (21, 23, -22)), rail_r=RAIL_R)
    lash = S(waist=(0, 22, 4), lean=(12, 16, 0), head=(-8, -14, 0), twist=10, drag=(0, 0, -3), rail=((4.0, 21.4, 2), (8.4, 24.8, 9), (8.2, 25, 17), (6, 22.6, 25), (3, 19, 33), (0, 15.4, 40)), rail_r=RAIL_R)
    past = S(waist=(0, 22, 3), lean=(8, 20, 0), head=(-4, -14, 0), twist=16, drag=(0, 0, -2), rail=((4.0, 21.4, 1), (7.4, 23, 9), (3, 20.4, 16), (-5, 15, 21), (-13, 9.4, 23), (-21, 5, 22)), rail_r=RAIL_R)
    D.keys("blow", [s0, (.36, cock), (.5, cock), (.5 + LAND / 2, lash), (.87, past), end], 1.35)
    # ---- the false stroke: the thorn goes up as ever, and the flowers shut
    lie = S(waist=(0, 26, -1), wrist=(-8.6, 44.0, 1.0), blade=((.40, .88, -.24), (.1, .22, .97)), bloom=0, **dict(raised, hem=((2.6, 0), (5.8, -4.2), (9.0, -10), (13.4, -16.4), (18.6, -20.6), (23.4, -22.4)), rail=((4.0, 23.6, -3.4), (10.4, 28.0, -7.0), (16.8, 33.0, -8.6), (22.4, 34.4, -10.6), (26.0, 30.6, -13.0), (26.4, 25.0, -15.0))))      # skirt and briar are opening already
    drop = S(**dict(low, waist=(0, 19, -1), hems=None, hem=((2.6, 0), (7.4, -1.6), (12.4, -5), (17, -10), (22, -15), (27, -17.6)), back=(1.5, 12, 12, 8)), bloom=.3)
    D.keys("feint", [s0, (.38, lie), (.48, lie), (.62, drop), (.76, wide), (.88, wide), (1, wide1)], 1.9)
    k.extra["feint"] = {"turn": .48, "end": 1.0, "hit": "strike2"}
    # ---- LOOK AWAY: chair and queen shut like a bud, and it opens on you, all of it at once, with the white flower held out
    shut_ = dict(lean=(6, 0, 0), bust=(12, 0, 0), head=(26, 0, 0), lids=1, bloom=0, hem=tall_, back=(1.25, 4, -9, -44), rail=((4.0, 21, -2.6), (10, 21.6, -3), (13, 23.4, 3), (11, 26.4, 9.4), (5, 29, 12.6), (-2, 30.6, 13))
                 , rail_r=((-4.0, 21, -2.6), (-10, 21, -3), (-13, 22, 3), (-11, 24, 9.8), (-5, 25.6, 13.4), (2, 26.4, 14)), wrist=(-9.6, 20, 7.4))
    cage, cage1 = S(waist=(0, 23.4, 0), **shut_), S(waist=(0, 23, 0), **shut_)
    sun = dict(lean=(5, 0, 0), bust=(2, 0, 0), head=(-4, 0, 0), hem=((2.6, 0), (6, -4), (8, -10), (10.6, -16.6), (15, -21), (21, -23.4)), back=(1.7, 24, 7, 6), rail=((4.0, 23, -3), (10.4, 20.4, -6.6), (18.6, 20.4, -7.6), (25.4, 24.6, -6), (29.4, 31, -3), (31, 38, .6)),
               rail_r=((-4.0, 23, -3), (-10.4, 19.8, -6.6), (-19, 19, -7.6), (-26, 22.4, -6), (-30.6, 28, -3), (-33, 34.4, .6)), wrist=(-15, 23, 6), blade=((-.55, -.75, .36), (0, .43, .90)), left=(3.6, 5.2, 12.6), hand=((-.96, .10, .10), (.06, -.80, .52), .72), pole_l=(1, -.5, -.3))
    see, see1 = S(waist=(0, 24.4, 2), **sun), S(waist=(0, 24.6, 3.4), **sun)
    D.keys("gaze", [s0, (.24, cage), (.46, cage1), (.70, see), (.88, see1), end], 2.6)
    # ---- struck, and staggered: wood gives late, and then all of it
    D.keys("hurt", [s0, (.34, S(waist=(-.6, 23.4, -2.4), lean=(-10, 12, 5), bust=(-6, 4, 4), head=(12, 10, 8), drag=(0, 0, 2), back=(1.45, 12, -2, 2), left=(3.2, 5.4, 6.8), wrist=(-13, 24, 6), blade=((-.4, -.8, .45), (0, .45, .85)))), end], .5)
    thrown = S(waist=(0, 24.4, -5), lean=(-20, 0, 7), bust=(-10, 0, 5), head=(-14, 0, 10), drag=(0, 0, 5), back=(1.5, 17, 16, 14), wrist=(-17, 30, 3), blade=((-.75, .45, .45), (.3, -.4, .85)), rail=((4.0, 23, -6), (10.4, 27, -8), (17, 25.4, -7), (22, 19, -4), (25, 11, -1), (27.6, 4, 2)), bloom=.8)
    heap_ = ((2.6, 0), (7, -.6), (10.6, -3), (14.4, -7), (19, -10.6), (24, -11.6))
    fallen = dict(hem=heap_, hems={"gb_l": ((2.6, 0), (6, .6), (9, -2), (12, -7), (17, -10.8), (23, -11.6)), "gd_r": ((2.6, 0), (8, .4), (13, -3), (18, -8), (22, -11), (27, -11.6))}, back=(1.5, 12, -4, -12), staves={3: (1.5, 26, -10, -34), -2: (1.5, 20, 16, 30), 1: (1.5, 14, -12, -30)}, rail=((4.0, 11.6, -4), (9.6, 15.4, -4), (14.4, 11, -1), (18, 4.6, 3), (22, 1.2, 8), (27, .9, 13)),
                  pole=(-1, .7, -.3), left=(.6, 5.6, 5.4), bloom=.35, lids=.75)
    knelt = S(waist=(1, 12.4, -3), lean=(30, 0, -8), bust=(16, 0, -6), head=(18, 0, -14), wrist=(-9.4, 18.6, 13.4), blade=((-.10, -.96, .26), (0, .26, .96)), **fallen)
    knelt1 = S(waist=(1, 12, -3), lean=(35, 0, -9), bust=(19, 0, -7), head=(24, 0, -17), wrist=(-9.4, 18.4, 13.4), blade=((-.10, -.96, .26), (0, .26, .96)), **fallen)
    D.keys("reel", [s0, (.12, thrown), (.34, knelt), (.54, knelt1), (.74, knelt), end], 2.1)
    # ---- how she is found: an old chair, and somebody asleep in it with a flower in her hand
    chair = dict(waist=REST, hems=SEAT, back=CHAIR, rail=ARMREST, sit=(0, 12.2, -2.6), core=(0, 9.8, -.5), wrist=(-9.9, 18.6, 7.0), blade=((-.03, -.66, .75), (0, .75, .66)), pole=(-1, .1, -.6))
    lap = dict(left=(1.4, 4.6, 7.2), hand=((-.86, -.10, .50), (.10, .85, .52), .62), pole_l=(1, -.3, -.6))
    asleep = S(lean=(-3, 0, 0), bust=(7, 0, 3), head=(26, 0, 15), lids=1, bloom=.12, **chair, **lap)
    k.loop("rest", D.pose(asleep), [{"bone": "sway_bust", "ch": "rx", "amp": 1.3, "at": .1}, {"bone": "head", "ch": "rx", "amp": 1.2, "at": .25}], 7.5)
    k.clips["rest"]["float"] = 0                                       # monster_kit.settle: a throne that stands on its roots is not to be let down on anything
    # ---- she wakes: the eyes first; then the arm lets go of the chair's; then the chair stands up
    wakes = S(lean=(-3, 0, 0), bust=(3, 0, 0), head=(4, 0, 3), lids=.0, bloom=.12, **chair, **lap)
    looks = S(lean=(-2, 0, 0), bust=(0, 0, 0), head=(0, 0, 0), bloom=.5, **chair, left=(-.2, 7, 6.2), hand=HAND)
    mid = S(waist=(0, 18, -1), lean=(10, 0, 0), bust=(2, 0, 0), head=(-10, 0, 0), bloom=.8, back=(2.1, 4, 8, 4), hem=((2.6, 0), (6.6, -1.4), (9.4, -6), (11, -11.4), (14, -15.6), (18.4, -17.4)), rail=((5.4, 15, -4.6), (11, 17.4, -7), (16, 21.6, -5), (18.4, 27, 0), (17.4, 32, 5), (14.4, 34.6, 9)), wrist=(-11, 20, 7.6))
    up_ = S(waist=(0, 25.4, 0), lean=(-5, 0, 0), bust=(-4, 0, 0), head=(-4, 0, 0), hem=((2.6, 0), (5, -5), (6, -12), (7.4, -18.6), (11, -22.8), (16, -24.6)), back=(1.5, 15, 14, 12), wrist=(-13, 23, 7), blade=((-.45, -.80, .40), (0, .4, .8)))
    D.keys("signature", [(0, asleep), (.14, asleep), (.24, wakes), (.40, looks), (.48, looks), (.66, mid), (.84, up_), (.90, up_), end], 4.2)
    D.keys("notice", [s0, (.40, S(waist=(0, 24.4, 0), head=(-4, 16, 5), bust=(0, 4, 0), back=(1.45, 13, 9, 7))), (.72, S(waist=(0, 24.2, .6), lean=(3, 0, 0), head=(-2, -6, -2), back=(1.45, 12, 9, 7))), end], 1.7)
    _the_end(k, D, stand, chair, lap)


def _the_end(k, D, stand, chair, lap):
    """She sits down as one does who is tired. The flower goes out of her hand and rolls to the foot of the chair. Then the chair
    shuts over her, back and breadths, and when it opens there are flowers where she sat."""
    S = D.state
    foot, lain = (4.6, 1.8, 25.4), (68, 38, 0)
    hit = S(waist=(0, 23, -3), lean=(-8, 0, 4), bust=(-6, 0, 3), head=(-10, 0, 6), back=(1.5, 15, 12, 10), wrist=(-14, 25, 6), blade=((-.4, -.8, .45), (0, .45, .85)), bloom=.8, lids=.3)
    sat = S(lean=(-3, 0, 0), bust=(6, 0, 0), head=(12, 0, 4), lids=.45, bloom=.7, **chair, left=(-.2, 6.6, 6.2), hand=HAND)
    opens = S(lean=(-3, 0, 0), bust=(9, 0, 2), head=(26, 0, 12), lids=.9, bloom=.55, **chair, left=(2.6, 3.4, 8.4), hand=((-.30, -.22, .92), (.55, .80, .24), .10), pole_l=(1, -.3, -.6), pale=((3.2, 15.4, 12.4), (30, 20, 0)))
    wood = ((-10.2, 17.8, -2.4), (-9.9, 18.6, 7.0))
    gone = dict(chair, wood=wood, pale=(foot, lain))
    bud = dict(SEAT, ga=((1.4, 12.1, .2), (5.4, 12, 4.4), (8.4, 14.6, 7.6), (8.2, 20, 8.6), (5.4, 24.6, 7.8), (1.6, 27.4, 5.4)))      # two of her breadths rise before her like hands
    hold = dict(rail=((7.2, 8, -6.2), (9.8, 13.6, -5), (11.4, 19.4, -1), (9.6, 23.6, 5.4), (3.4, 24, 10.6), (-4, 20.4, 11.6)), rail_r=((-7.2, 8, -6.2), (-9.6, 13, -5), (-11.4, 17, -1), (-10, 19, 6), (-4, 18, 11.8), (3.4, 14.4, 13)))
    over = (2.65, .8, -14, -46)
    shut = S(**dict(gone, hems=bud, back=over, **hold), lean=(6, 0, 0), bust=(16, 0, 2), head=(34, 0, 10), lids=1, bloom=.1, left=(2.2, 3.6, 7.0), hand=((-.30, -.22, .92), (.55, .80, .24), .3), pole_l=(1, -.3, -.6))
    under = dict(waist=(0, -26, -2), lids=1, left=(.6, 4.6, 5), lean=(0, 0, 0), bust=(0, 0, 0), head=(0, 0, 0))
    away = S(**dict(gone, hems=bud, back=over, **hold, **under), bloom=.1, bed=6)
    seat = dict(SEAT, gb_l=((2.3, 12, -.8), (6.6, 11.8, 2.6), (9.6, 10.6, 7.6), (12, 6.6, 10.8), (14, 2.4, 12.4), (18, .8, 15)))
    broken = {3: (2.65, 7, 10, 16), -2: (2.65, .8, 2, 0), 1: (2.65, 2, 6, 6), 0: (2.65, 0, 4, 3)}
    left_ = S(**dict(gone, hems=seat, staves=broken, **under), bloom=.55, bed=13.0)
    left1 = S(**dict(gone, hems=seat, staves=broken, **under), bloom=1.0, bed=13.8)
    D.keys("dead", [(0, stand), (.08, hit), (.26, sat), (.33, sat), (.42, opens), (.47, S(**dict(gone, pale=((4.0, 6.5, 20.6), (50, 30, 0))), lean=(-3, 0, 0), bust=(12, 0, 2), head=(32, 0, 13), lids=1, bloom=.4, left=(2.6, 3.0, 8.4), hand=((-.30, -.22, .92), (.55, .80, .24), .2), pole_l=(1, -.3, -.6))),
                    (.60, shut), (.72, away), (.88, left_), (1, left1)], 7.0, near_enough=1.2)
    k.extra["falls"] = [[.25, .6, 0.0], [.50, .1, 1.5]]
    t = k.extra["trophy"]                                              # falls.py writes this for those with legs to fall by
    P, R = left1["pale"]
    t["at"] = [r(x / 16) for x in P + R @ (np.array(t.pop("on"), float) - D.at["pale"])]
    t["low"] = .0


SPECIES["boss_thorn_queen"] = boss_thorn_queen

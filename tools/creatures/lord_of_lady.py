"""The Grey Lady: a wedding dress that hangs in still water where there is no water (docs/prod/creatures/BOSSES.md).

There is hardly anybody in it, so nothing in it is posed by joints a woman would have. As with the flood spirit every
moment is drawn (`Dress.state`): how each breadth of the skirt goes from the waist to its hem, how the veil and the empty
sleeve lie in the water, where the one bare hand is. `lord_of_flood.Water` lays the bones along it and finds the angles."""
from lord_kit import *                                                 # noqa: F401,F403
from monsters_lords import leaves
from lord_of_flood import Water, drawn, frames
import falls
import random                                                          # seeded: the same dress every time

SPECIES = {}
V3 = lambda *a: np.array(a, float)                                     # noqa: E731
WAIST = V3(0, 24, 0)
GORES = {"gf": 0, "ga_l": 38, "ga_r": -38, "gb_l": 76, "gb_r": -76, "gc_l": 112, "gc_r": -112, "gd_l": 146, "gd_r": -146, "gt": 180}      # the breadths of the skirt, and where on the waist they are sewn
SEWN = (2.7, 2.2)
HEM = ((2.7, 0), (6.4, -5.5), (9.2, -12), (10.6, -17.6), (13.8, -20.4))
TRAIN = ((2.7, 0), (6.8, -6), (10.5, -13), (15.5, -18), (22, -19.6))
SHARE = (0, .15, .32, .5, .68, .85, 1)                                 # rings of a breadth
HOLD = (0, 0, 1, 1, 2, 2, 2)
SHOULDER = V3(4.7, 10.4, 0)                                            # from the waist
SLEEVE = ((0, 0, 0), (-3.2, -5, .4), (-5.6, -10.4, 1.4), (-8.2, -15, 3), (-11.6, -18, 5))
VSIDE = ((2.4, 5, -.4), (4.6, 2.4, -2.6), (6.8, -3.6, -5), (9.6, -8.4, -6.6), (13.6, -10.4, -7))
VBACK = ((0, 5, -2.3), (0, 1.6, -5.4), (0, -5.4, -8.6), (0, -11, -12.6), (0, -12.6, -18))
FACE = ((0, 5, 2.5), (0, 1.4, 3.5), (0, -2.8, 3.7))
TURNED = ((0, 5.5, -1.9), (0, 2.6, -3.6), (0, -2.2, -4.6))             # the same, slid back over the wreath as a bride's is
SASH = ((-1.6, -.6, 2.6), (-3.6, -4, 5.6), (-5.4, -9, 8), (-9.4, -11.5, 9.6))
UPPER, FORE = 9.2, 9.2
WRIST = V3(12.2, 29.6, 5.4)
HAND = (V3(-.05, .97, .20), V3(.22, -.18, .95), 0.12)                  # which way its fingers go, its back, how far shut


def hand_frame(d, n):
    d = np.array(d, float) / np.linalg.norm(d)
    n = np.array(n, float)
    n = n - d * (n @ d)
    n /= np.linalg.norm(n)
    return np.stack([np.cross(d, n), d, n], 1)                         # toward the thumb, along the fingers, out of its back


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


class Dress(Water):
    def __init__(self, k):
        self.k, self.at, self.par, self.order, self.runs = k, {}, {}, [], {}
        self.bone("body", (0, 0, 0), "")
        self.bone("sway_waist", WAIST, "body")
        self.bone("sway_bust", WAIST + (0, 6, 0), "sway_waist")
        self.bone("head", WAIST + (0, 13.5, 0), "sway_bust")
        self.bone("sway_hollow", WAIST + (0, 17, .2), "head")
        self.bone("sway_eyes", WAIST + (0, 17, .2), "head")
        self.run("sway_sk", self.under(WAIST, V3(0, 0, 0)), (0, 0, 1), 3, "body")
        for g in GORES:
            pts, back = self.breadth(g, TRAIN if g == "gt" else HEM, WAIST, np.eye(3), 0, V3(0, 0, 0))
            self.run("sway_" + g, self.even(pts, 3), back, 3, "body")
        h = WAIST + (0, 13.5, 0)
        for n, pts, back in (("vl", VSIDE, (1, 0, .2)), ("vr", self.im(VSIDE), (-1, 0, .2)), ("vb", VBACK, (0, 0, -1))):
            self.run("sway_" + n, self.even([h + p for p in pts], 3), back, 3, "body")
        self.run("sway_face", self.even([h + p for p in FACE], 2), (0, 0, 1), 2, "body")
        self.run("sway_sleeve", self.even([WAIST + SHOULDER * (-1, 1, 1) + p for p in SLEEVE], 4), (0, 0, 1), 4, "body")
        self.run("sway_sash", self.even([WAIST + p for p in SASH], 3), (0, 0, 1), 3, "body")
        sh = WAIST + SHOULDER
        el, wr = elbow_of(sh, WRIST, (.6, -1, -.3))
        self.bone("sway_arm0", sh, "body")
        self.bone("sway_arm1", el, "sway_arm0")
        self.bone("sway_hand", wr, "sway_arm1")
        F = self.H0 = hand_frame(*HAND[:2])
        self.bone("sway_fist1", wr + F @ V3(0, 2.7, 0), "sway_hand")
        self.bone("sway_fist2", wr + F @ V3(0, 4.4, 0), "sway_fist1")
        self.bone("sway_thumb", wr + F @ V3(1.0, .9, 0), "sway_hand")
        for b in self.order:
            k.bone(b, self.at[b], self.par[b])

    @staticmethod
    def im(q):
        return [(-x, y, z) for x, y, z in q]

    @staticmethod
    def even(pts, n):
        f = drawn(pts)
        return [f(i / n) for i in range(n + 1)]

    @staticmethod
    def under(w, drag, much=1.0):
        q = min(1.0, max(.1, (w[1] - 3) / 21)) * much
        return [w + V3(0, -y * q, 0) + drag * s for y, s in ((1, 0), (6, .1), (11.5, .25), (17, .4))]

    @staticmethod
    def breadth(g, prof, w, Rb, twist, drag, whole=False):
        a = math.radians(GORES[g])
        pts = [w + Rb @ V3(math.sin(a) * SEWN[0], 0, math.cos(a) * SEWN[1])]
        for i, (q, y) in enumerate(prof[1:], 1):
            u = i / (len(prof) - 1)
            b = a + math.radians(twist) * (1 - (1 - u) ** 3 if whole else u)      # whole: turned near the waist, so that the hem runs straight out from her and closes
            pts.append(w + V3(math.sin(b) * q, y, math.cos(b) * q * .94) + drag * u ** 1.4)
        if w[1] > 9:                                                   # while she floats her hem keeps off the floor, and spreads over it instead
            for p in pts:
                p[1] = max(p[1], 4.6)
        T = pts[1] - pts[0]
        T = T / np.linalg.norm(T)
        out = V3(math.sin(a), 0, math.cos(a))
        return pts, out * -T[1] + V3(0, 1, 0) * (T @ out)

    def flow(self, S, stem, pts, back=None, round_=None):
        share, was, n, F0 = self.runs[stem]
        f = drawn(pts)
        P = [f(s) for s in share]
        F = frames(P, was if back is None else back)
        if round_ is not None:                                         # swung: every breadth lies level across the way out from her, or the hem stands like the blades of a fan
            for i in range(1, len(P)):
                T, o = F[i][:, 1], (P[i] - round_) * (1, 0, 1)
                X = V3(o[2], 0, -o[0]) / max(1e-6, np.linalg.norm(o))
                X = X - T * (T @ X)
                X /= np.linalg.norm(X)
                F[i] = np.stack([X, T, np.cross(T, X)], 1)
        for i in range(n):
            S["%s%d" % (stem, i)] = (P[i], F[i] @ F0[i].T)

    def state(self, waist=(0, 24, 0), lean=(0, 0, 0), bust=(0, 0, 0), head=(0, 0, 0), wreath=None, hem=HEM, train=None, hems=None, twist=0, drag=(0, 0, 0), sleeve=SLEEVE, wrist=None, hand=HAND, pole=(.6, -1, -.3),
              vside=VSIDE, vright=None, vback=VBACK, face=FACE, sash=SASH, eyes=0.0, hollow=None, fan=False, under=1.0, whole=False):
        """One moment. waist: where; lean, bust, head: how the bodice, its upper half and the wreath are turned, each on top of the one below.
        hem: (out, down) of every breadth of the skirt, train of the last, hems {breadth: ..} of single ones; twist: how far round their ends have gone; drag: how far behind.
        sleeve: from its shoulder; wrist: in the hall, or from the shoulder if None is said of it; vside vback face: from the neck, not turned with it. eyes: 0 shut, 1 on you. under: how much of the underskirt hangs. whole: the skirt swings as one. fan: the veil turns its breadth to you."""
        w, drag = np.array(waist, float), np.array(drag, float)
        Rw = falls.rot(lean)
        Rb = Rw @ falls.rot(bust)
        Rh = Rb @ falls.rot(head)
        S = {"body": (V3(0, 0, 0), np.eye(3)), "sway_waist": (w, Rw), "sway_bust": (w + Rw @ V3(0, 6, 0), Rb)}
        h = w + Rw @ V3(0, 6, 0) + Rb @ V3(0, 7.5, 0)
        if wreath is not None:
            h = np.array(wreath, float)
        S["head"] = (h, Rh)
        S["sway_hollow"] = (h + Rh @ V3(0, 3.5, .2) if hollow is None or isinstance(hollow, str) else np.array(hollow, float), Rh)
        S["sway_eyes"] = (h + Rh @ V3(0, 3.5, .2 + 1.5 * eyes), Rh)
        if isinstance(hollow, str):                                    # lying down: laid along inside the bodice, or it would hang out under a stair
            S["sway_hollow"] = (w + Rb @ V3(0, 5.2, 0), Rb)
        if hollow is not None:
            S["sway_eyes"] = S["sway_hollow"]
        self.flow(S, "sway_sk", self.under(w, drag, under))
        for g in GORES:
            prof = (hems or {}).get(g) or (hems or {}).get(g[:2]) or (train or TRAIN if g == "gt" else hem)
            self.flow(S, "sway_" + g, *self.breadth(g, prof, w, Rw, twist, drag, whole), round_=w if whole else None)
        for n, pts, back in (("vl", vside, (1, 0, .2)), ("vr", vright or self.im(vside), (-1, 0, .2)), ("vb", vback, (0, 0, -1)), ("face", face, (0, 0, 1))):
            root = h + Rh @ np.array(pts[0], float)
            P = [root] + [h + np.array(p, float) for p in pts[1:]]
            T = (P[1] - P[0]) / np.linalg.norm(P[1] - P[0])
            b = np.array(back, float) if not fan or n == "face" else V3(0, .25, 1)
            if fan and n != "face":
                self.flow(S, "sway_" + n, P, b)
                continue
            self.flow(S, "sway_" + n, P, b * max(.05, -T[1]) + V3(0, 1, 0) * (T @ b) if T[1] < .3 else (b * -1 + V3(0, .5, 0)))
        q = w + Rw @ V3(0, 6, 0) + Rb @ (SHOULDER * (-1, 1, 1) - (0, 6, 0))
        self.flow(S, "sway_sleeve", [q + p for p in sleeve])
        self.flow(S, "sway_sash", [w + Rw @ np.array(SASH[0], float)] + [w + np.array(p, float) for p in sash[1:]])
        sh = w + Rw @ V3(0, 6, 0) + Rb @ (SHOULDER - (0, 6, 0))
        el, wr = elbow_of(sh, sh + (WRIST - WAIST - SHOULDER) if wrist is None else np.array(wrist, float), pole)
        at = self.at
        S["sway_arm0"] = (sh, swing(at["sway_arm1"] - at["sway_arm0"], el - sh))
        S["sway_arm1"] = (el, swing(at["sway_hand"] - at["sway_arm1"], wr - el))
        R = hand_frame(hand[0], hand[1]) @ self.H0.T
        S["sway_hand"] = (wr, R)
        F, c = hand_frame(hand[0], hand[1]), hand[2]
        bend = lambda deg: F @ falls.rot((-deg, 0, 0)) @ self.H0.T     # noqa: E731
        a1 = wr + R @ (at["sway_fist1"] - at["sway_hand"])
        S["sway_fist1"] = (a1, bend(70 * c))
        S["sway_fist2"] = (a1 + S["sway_fist1"][1] @ (at["sway_fist2"] - at["sway_fist1"]), bend(160 * c))
        S["sway_thumb"] = (wr + R @ (at["sway_thumb"] - at["sway_hand"]), F @ falls.rot((-30 * c, 0, 40 * c)) @ self.H0.T)
        return S


# ------------------------------------------------------------------ what is left of it

def _dress(k, D):
    rnd = random.Random(8)
    j = lambda q: rnd.uniform(-q, q)                                   # noqa: E731
    y0 = WAIST[1]
    # the bodice: boned, so it stands though nobody fills it. One looks into it from above
    B, U = {"bone": "sway_waist"}, {"bone": "sway_bust"}
    k.slices("bodice", "satin", None, [(y0 + 10.8, 0, -.1, 4.5, 2.2, U), (y0 + 8.6, 0, .1, 4.7, 2.75, U), (y0 + 6.0, 0, .1, 4.1, 2.6, U), (y0 + 3.0, 0, 0, 3.0, 2.1, B), (y0 + .8, 0, 0, 2.6, 1.95, B), (y0 - .9, 0, 0, 3.2, 2.5, B)], c=1.2, two_sided=True, caps=[False, False])
    k.slices("inside", "hollow", "sway_bust", [(y0 + 9.4, 0, 0, 4.0, 2.0), (y0 + 8.6, 0, 0, 3.9, 2.1), (y0 + 6.4, 0, 0, 3.4, 2.0)], c=1.0)
    for i in range(12):                                                # the collar of lace, that no neck keeps closed
        a = math.tau * (i + .5) / 12
        s, c = math.sin(a), math.cos(a)
        if c > .9:
            continue
        L = rnd.uniform(1.7, 2.9) * (1.25 if c < 0 else .85)
        k.tube("collar%d" % i, "lace", "sway_bust", [[s * 3.5, y0 + 10.3, c * 1.9, 1.05, .16], [s * 3.4, y0 + 10.6 + L * .6, c * 1.95, .9, .14], [s * 4.0, y0 + 10.6 + L, c * 2.5, .35, .1]], up=[s, 0, c], lopsided=True)
    for i in range(6):                                                 # laced in front, and the lace has come undone
        y = y0 + 1.2 + i * 1.45
        w = .55 + .10 * i
        z = 2.15 + .13 * i
        for sg in (1, -1):
            k.tube("lacing%d_%d" % (i, sg > 0), "cord", "sway_waist" if i < 3 else "sway_bust", [[-w * sg, y - .5, z, .15, .13], [w * sg, y + .6, z + .1, .15, .13]], lopsided=True)
    k.slices("sash", "sash", "sway_waist", [(y0 + 1.5, 0, 0, 2.95, 2.3), (y0 + .3, 0, 0, 3.0, 2.4), (y0 - .9, 0, 0, 3.4, 2.75)], c=1.0)
    k.block("sashknot", "sash", "sway_waist", (-1.6, y0 + .2, 2.7), (.9, .75, .5), rot=[0, -20, 14], lopsided=True)
    f = drawn([WAIST + p for p in SASH])
    k.tube("sashtail", "sash", None, [list(f(u)) + [w, .15] for u, w in ((0, .6), (.17, 1.0), (.36, 1.15), (.56, 1.1), (.78, 1.2), (1, .5))], bones=["sway_sash%d" % q for q in (0, 0, 1, 1, 2, 2)], up=[0, 0, 1], two_sided=True, lopsided=True, loose=[0, .5], smooth=2)
    # underskirt: dark, one never sees legs in it because there are none
    k.slices("underskirt", "under", None, [(y0 - .5, 0, 0, 2.4, 1.9, {"bone": "sway_sk0"}), (y0 - 6, 0, 0, 3.2, 2.9, {"bone": "sway_sk0"}), (y0 - 11.5, 0, 0, 3.8, 3.5, {"bone": "sway_sk1"}), (y0 - 17, 0, 0, 4.2, 3.9, {"bone": "sway_sk2"})], c=2.6, two_sided=True, caps=[True, False], smooth=2)
    # the breadths of the skirt, each its own way in the water, and lace torn off their hems
    for i, (g, deg) in enumerate(GORES.items()):
        if g.endswith("_r"):
            continue
        a = math.radians(deg)
        prof = TRAIN if g == "gt" else HEM
        pts, back = D.breadth(g, prof, WAIST, np.eye(3), 0, V3(0, 0, 0))
        f = drawn(pts)
        side = g.endswith("_l")
        kw = {} if side else {"lopsided": True}
        name = lambda n: n + "_" + g                                   # noqa: E731
        wide = [1.3, 2.7, 4.1, 5.2, 5.9, 5.7, 4.3] if g != "gt" else [1.4, 3.0, 4.8, 6.2, 7.0, 6.8, 4.8]
        lift = .35 * (i // 2 % 2)                                       # every second one lies over its neighbours
        P = [f(u) for u in SHARE]
        bones = ["sway_%s%d" % (g, q) for q in HOLD]
        k.tube(name("breadth"), "satin", None, [list(p + back * lift) + [w, .2] for p, w in zip(P, wide)], bones=bones, up=list(back), two_sided=True, loose=[0, .35], smooth=2, **kw)
        off = back / np.linalg.norm(back)
        n0 = [P[q] + off * (.75 + lift + .9 * q / 6) for q in range(6)]       # over it a layer one sees through, shorter and lifted off it
        k.tube(name("tulle"), "tulle", None, [list(p) + [w * 1.22, .1] for p, w in zip(n0, wide)], bones=bones[:6], up=list(back), two_sided=True, loose=[0, .8], smooth=2, **kw)
        side_ = np.cross(back, P[-1] - P[-2])
        side_ /= np.linalg.norm(side_)
        T = (P[-1] - P[-2]) / np.linalg.norm(P[-1] - P[-2])
        for c in range(4):                                             # the hem has rotted away unevenly: broad torn ends
            q = (c - 1.5) / 1.5 + j(.14)
            p = P[-1] - T * 1.8 + side_ * q * wide[-1] * .72 + back * lift
            L = rnd.choice((2.0, 3.4, 5.0)) if g == "gt" else rnd.choice((.3, .5, .8, 1.1))      # none long enough to be taken for a foot; only the train has those
            w = rnd.uniform(1.4, 2.1) if L < 4 else .9
            k.tube("rag%d_%s" % (c, g), "satin" if c % 2 else "lace", bones[-1], [list(p) + [w, .13], list(p + T * (1.5 + L * .5) + side_ * j(.3)) + [w * rnd.uniform(.85, 1.05), .11], list(p + T * (1.7 + L) + side_ * j(.8) + V3(0, .4, 0)) + [w * rnd.uniform(.45, .8), .08]], up=list(back), two_sided=True, loose=[.3, .9], **kw)
    # and a fold between every two of them, sewn to the one before: when she swings the skirt wide it is these that keep it one skirt
    for g, a, w in (("gf", 22, 1.0), ("ga_l", 60, 1.0), ("gb_l", 97, 1.0), ("gc_l", 132, 1.0), ("gd_l", 165, 1.1)):
        prof, t = HEM, math.radians(a)
        out = V3(math.sin(t), 0, math.cos(t))
        pts = [WAIST + V3(out[0] * SEWN[0], 0, out[2] * SEWN[1])] + [WAIST + V3(out[0] * q, y - .3, out[2] * q * .94) for q, y in prof[1:]]
        f, T = drawn(pts), pts[1] - pts[0]
        T /= np.linalg.norm(T)
        up = out * -T[1] + V3(0, 1, 0) * (T @ out)
        P = [f(u) - up * .35 for u in SHARE]
        k.tube("fold%d_l" % a, "satin", None, [list(p) + [q * w, .16] for p, q in zip(P, (.8, 2.0, 3.4, 4.6, 5.6, 5.9, 5.5))], bones=["sway_%s%d" % (g, q) for q in HOLD], up=list(up), two_sided=True, loose=[0, .35])
    # the sleeves: both puffed at the shoulder; the right one has nothing in it down to its end, the left one is torn off over the elbow
    k.slices("puff_l", "satin", "sway_bust", [(y0 + 11.9, 4.6, -.1, 1.2, 1.2), (y0 + 11.0, 5.3, -.1, 2.3, 2.1), (y0 + 9.0, 5.7, 0, 2.5, 2.3), (y0 + 7.4, 5.8, 0, 1.6, 1.6)], c=.9)
    f = drawn([WAIST + SHOULDER * (-1, 1, 1) + p for p in SLEEVE])
    q = [(.02, 1.5, 1.4), (.18, 1.45, 1.3), (.36, 1.4, 1.2), (.54, 1.6, 1.2), (.72, 2.1, 1.35), (.88, 2.9, 1.6), (1, 3.5, 1.8)]
    k.tube("sleeve", "satin", None, [list(f(u)) + [w, h] for u, w, h in q], bones=["sway_sleeve%d" % n for n in (0, 0, 1, 2, 2, 3, 3)], up=[0, 0, 1], two_sided=True, caps=[False, False], loose=[0, .4], lopsided=True, smooth=2)
    e, T = f(1), f(1) - f(.93)
    T /= np.linalg.norm(T)
    for c in range(5):
        a = math.tau * c / 5
        p = e + V3(math.cos(a) * 2.6, 0, math.sin(a) * 1.3)
        k.tube("cufflace%d" % c, "lace", "sway_sleeve3", [list(p) + [.8, .13], list(p + T * rnd.uniform(1.2, 2.6)) + [.5, .1]], up=[0, 0, 1], two_sided=True, loose=[.2, .8], lopsided=True)
    sh, el, wr = D.at["sway_arm0"], D.at["sway_arm1"], D.at["sway_hand"]
    k.tube("armsleeve", "satin", None, [list(lerp(sh, el, u)) + [w, w] for u, w in ((0, 1.5), (.4, 1.4), (.85, 1.35))] , bones=["sway_arm0"] * 3, up=[0, 0, 1], lopsided=True, two_sided=True, caps=[True, False])
    for c in range(6):
        a = math.tau * c / 6
        u = (el - sh) / np.linalg.norm(el - sh)
        s1 = np.cross(u, V3(0, 0, 1))
        s1 /= np.linalg.norm(s1)
        o = s1 * math.cos(a) + np.cross(u, s1) * math.sin(a)
        p = lerp(sh, el, .82) + o * 1.3
        L = rnd.uniform(1.6, 3.4)
        k.tube("armlace%d" % c, "lace", "sway_arm0", [list(p) + [.8, .14], list(p + u * L * .6 + o * .6) + [.6, .12], list(p + u * L + o * 1.3) + [.15, .08]], up=list(o), two_sided=True, loose=[.2, .8], lopsided=True)
    # and the one bare arm: thin, and all there
    k.tube("upperarm", "skin", "sway_arm0", [list(lerp(sh, el, .6)) + [.95, .95], list(lerp(sh, el, 1.03)) + [.88, .88]], up=[0, 0, 1], lopsided=True)
    k.tube("forearm", "skin", None, [list(lerp(el, wr, -.03)) + [.9, .9], list(lerp(el, wr, .25)) + [1.0, .92], list(lerp(el, wr, .7)) + [.72, .66], list(lerp(el, wr, 1.04)) + [.68, .54]], bones=["sway_arm1"] * 4, up=list(HAND[1]), lopsided=True)
    F, up = D.H0, list(D.H0[:, 2])
    at = lambda a, b, c: list(wr + F @ V3(a, b, c))                    # noqa: E731
    k.tube("palm", "skin", "sway_hand", [at(0, -.2, 0) + [.66, .5], at(.05, .9, 0) + [1.15, .56], at(0, 2.2, 0) + [1.38, .5], at(0, 2.95, -.02) + [1.32, .42]], up=up, lopsided=True)
    for i, (x, L) in enumerate(((1.0, 3.3), (.34, 3.75), (-.34, 3.45), (-.98, 2.65))):
        o = (x * .10)
        k.tube("finger%d" % i, "skin", "sway_fist1", [at(x, 2.6, 0) + [.33, .34], at(x + o * .6, 2.8 + L * .47, .04) + [.31, .31]], up=up, lopsided=True)
        k.tube("fingertip%d" % i, "skin", "sway_fist2", [at(x + o * .5, 2.7 + L * .44, .04) + [.30, .30], at(x + o * 1.1, 2.8 + L * .85, 0) + [.25, .25], at(x + o * 1.4, 2.8 + L, -.05) + [.13, .14]], up=up, lopsided=True)
        k.block("nail%d" % i, "nail", "sway_fist2", at(x + o * 1.15, 2.8 + L * .84, .22), (.17, .08, .3), rot=[0, 0, 0], lopsided=True)
        k.block("knuckle%d" % i, "skin", "sway_hand", at(x, 2.62, .26), (.30, .24, .30), lopsided=True)
    k.tube("ringmark", "mark", "sway_fist1", [at(-.36, 3.05, .02) + [.37, .38], at(-.37, 3.5, .02) + [.36, .37]], up=up, lopsided=True)      # where it sat for forty years
    k.tube("thumb", "skin", "sway_thumb", [at(.75, .7, -.05) + [.46, .42], at(1.75, 1.9, -.15) + [.38, .36], at(2.1, 3.2, -.2) + [.16, .18]], up=up, lopsided=True)
    # the wreath, a hand's breadth over the collar, and the veil that hangs from it round nobody
    h = WAIST + (0, 13.5, 0)
    n = 10
    ring = lambda a, r_=2.55, y=5.0: h + V3(math.sin(a) * r_, y + .35 * math.cos(a), math.cos(a) * r_ * .95)      # noqa: E731
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1.12) / n
        k.tube("twig%d" % i, "twig", "head", [list(ring(a)) + [.36, .33], list(ring((a + b) / 2, 2.7)) + [.40, .36], list(ring(b)) + [.30, .3]], up=[0, 1, 0], lopsided=True)
    for i in range(15):
        a = math.tau * (i + j(.3)) / 15
        p = ring(a, 2.85, 5.2 + j(.35))
        s = rnd.uniform(.42, .78)
        if i % 3 == 2:
            k.tube("leaf%d" % i, "leaf", "head", [list(p) + [.2, .1], list(p + V3(math.sin(a) * 1.0, rnd.uniform(.3, 1.3), math.cos(a) * 1.0)) + [.45, .1], list(p + V3(math.sin(a) * 1.9, rnd.uniform(.4, 1.8), math.cos(a) * 1.9)) + [.06, .06]], up=[0, 1, 0], lopsided=True)
        else:
            k.block("blossom%d" % i, "wax", "head", list(p + V3(0, .25, 0)), (s, s * .7, s), rot=[r(j(40), 1), r(j(80), 1), r(j(40), 1)], c=s * .45, taper=.6, lopsided=True)
    k.slices("hollow", "hollow", "sway_hollow", [(h[1] + 5.2, 0, 0, 1.3, 1.2), (h[1] + 4.4, 0, 0, 1.95, 1.85), (h[1] + 2.6, 0, .1, 1.95, 1.9), (h[1] + 1.0, 0, 0, 1.35, 1.35), (h[1] - 1.2, 0, 0, .8, .8)], c=.7)
    k.block("eye_l", "gaze", "sway_eyes", (.82, h[1] + 3.2, .95), (.36, .15, .18), rot=[0, 0, -10])
    for n_, pts, back, w0 in (("vl", VSIDE, (1, 0, .2), 1), ("vr", D.im(VSIDE), (-1, 0, .2), 1), ("vb", VBACK, (0, 0, -1), 1.25)):
        f = drawn([h + p for p in pts])
        k.tube("veil_" + n_, "veil", None, [list(f(u)) + [w * w0, .1] for u, w in ((0, 1.7), (.18, 2.9), (.38, 3.5), (.58, 3.8), (.8, 3.9), (1, 2.6))], bones=["sway_%s%d" % (n_, q) for q in (0, 0, 1, 1, 2, 2)], up=list(back), two_sided=True, lopsided=True, loose=[0, .95], smooth=2)
        T = f(1) - f(.95)
        T /= np.linalg.norm(T)
        for c in range(3):
            p = f(.97) + np.cross(np.array(back, float), T) * (c - 1) * 1.6 * w0
            L = rnd.uniform(2.0, 5.0)
            k.tube("veilrag%d_%s" % (c, n_), "veil", "sway_%s2" % n_, [list(p) + [.9, .1], list(p + T * L * .6) + [.6, .1], list(p + T * L + V3(0, .8, 0)) + [.12, .08]], up=list(back), two_sided=True, lopsided=True, loose=[.5, .97])
    f = drawn([h + p for p in FACE])
    k.tube("veil_face", "veil", None, [list(f(u)) + [w, .1] for u, w in ((0, 2.0), (.3, 2.5), (.65, 2.6), (1, 2.2))], bones=["sway_face0", "sway_face0", "sway_face1", "sway_face1"], up=[0, 0, 1], two_sided=True, lopsided=True, loose=[0, .5], smooth=2)


def boss_grey_lady():
    k = Kit("boss_grey_lady", "The Grey Lady: a wedding dress that hangs in the air of the house as if in still water, and hardly anybody in it. Only the left hand is all there, and there is no ring on it. When she looks up and the hand rises, look at the dress. If it stops floating, she is not coming from above.", .4)
    for m, kd, f in (("satin", "cloth", dict(grain=.10, streak=5, top=.10, under=.26, edge=.10)), ("tulle", "veil", dict(grain=.06, streak=4)), ("lace", "cloth", dict(grain=.16)), ("under", "cloth", dict(grain=.10, streak=4)), ("sash", "cloth", dict(grain=.12, streak=3)), ("cord", "matte", {}),
                     ("veil", "veil", dict(grain=.05, streak=5)), ("hollow", "matte", dict(grain=.02, top=0, under=0, edge=0)), ("gaze", "glow", dict(grain=0, top=0, under=0, edge=0)), ("skin", "leather", dict(grain=.06, top=.06, under=.20, edge=.08)), ("mark", "leather", dict(grain=.03)), ("nail", "matte", {}), ("wax", "matte", dict(grain=.08)), ("twig", "matte", {}), ("leaf", "matte", {})):
        k.mat(m, kd, **f)
    k.colors.update({"satin": "#6f6b62", "satin_deep": "#3f3e3b", "satin_light": "#938d7e", "tulle": "#586260", "lace": "#7f7867", "under": "#24262a", "sash": "#57302f", "sash_deep": "#33201f", "cord": "#3a322a", "veil": "#86938f", "hollow": "#0b0d10", "gaze": "#d8efe4", "skin": "#b3a08f", "skin_deep": "#6f6467", "skin_light": "#cdbfae",
                     "mark": "#e2d6c6", "nail": "#5b5156", "wax": "#b5a681", "wax_deep": "#75643f", "twig": "#3b3226", "leaf": "#3c412c", "mould": "#262a2a", "stain": "#443d34", "rust": "#6a4128"})
    D = Dress(k)
    _dress(k, D)
    SA = ["breadth_*", "fold*", "bodice", "puff_*", "armsleeve"]
    k.tint("satin_deep", .70, SA, spots={"scale": 1.0, "stretch": [.45, .06, .45], "min": .58, "seed": 5})          # folds, long and thin
    k.tint("satin_light", .55, SA, spots={"scale": 1.0, "stretch": [.6, .07, .6], "min": .66, "seed": 9})
    k.tint("stain", .62, ["breadth_*", "fold*", "rag*"], y=[-9, 15], soft=8, spots={"scale": .7, "stretch": [.6, .14, .6], "min": .40, "seed": 21})      # it has hung in water to the knee, and the water climbed
    k.tint("mould", .78, ["breadth_*", "fold*", "rag*"], y=[-9, 6.5], soft=6)
    k.tint("mould", .60, ["breadth_*", "fold*"], y=[-9, 13], soft=5, spots={"scale": .8, "stretch": [.6, .16, .6], "min": .52, "seed": 23})
    k.tint("stain", .45, ["tulle_*"], y=[-9, 14], soft=8)
    k.tint("stain", .55, ["cufflace*", "armlace*", "collar*"], spots={"scale": .8, "min": .46, "seed": 27})
    k.tint("satin_light", .28, ["sleeve"], spots={"scale": 2.4, "min": .54, "seed": 9})                                # the empty sleeve: soft clouds, no folds across it
    k.tint("satin_deep", .30, ["sleeve"], spots={"scale": 2.8, "min": .50, "seed": 28})
    k.tint("satin_deep", .70, ["sleeve"], y=[-9, 23], soft=8)
    k.tint("mould", .60, ["sleeve", "cufflace*"], y=[-9, 18.5], soft=5)
    k.tint("rust", .6, ["bodice"], y=[24, 33], z=[1.4, 9], spots={"scale": .8, "min": .64, "seed": 31})                # the hooks have rusted into it
    k.tint("sash_deep", .7, ["sash*"], spots={"scale": .8, "stretch": [.4, 1, .4], "min": .52, "seed": 33})
    k.tint("wax_deep", .8, ["blossom*"], spots={"scale": 1.2, "min": .48, "seed": 35})
    k.tint("skin_deep", .30, ["forearm", "upperarm", "palm"], spots={"scale": .5, "min": .56, "seed": 37, "stretch": [1, .4, 1]})
    k.tint("skin_deep", .50, ["fingertip*", "thumb"], spots={"scale": 1.0, "min": .42, "seed": 39})
    k.tint("skin_light", .5, ["knuckle*"])
    k.coats = {"grey": {}}
    k.look = {"rim": .30, "glow_energy": 1.7, "stirring": .8}
    k.extra.update(grand=True, hot=["gaze", "signature"], stature={"height": 2.65, "radius": .62, "length": 1.24, "clear": .12})
    k.hovers = True
    k.life = {"body": "sway_waist", "head": "head", "look": [["head", .35, .3, 0]], "points": {"head": {"bone": "head", "at": [0, r(WAIST[1] + 17), 2]}, "weapon_r": {"bone": "sway_hand", "at": [r(v) for v in D.at["sway_hand"] + D.H0 @ V3(0, 2, 0)]}}}
    leaves(k, ["twig*", "leaf*", "blossom*"], "head", list(WAIST + (0, 18.5, 0)))
    _lady_clips(k, D)
    return k


def _lady_clips(k, D):
    S = D.state
    k.clips.clear()
    LOOSE = [("sway_%s%d" % (g, q), "rx", (2.2, 3.4, 4.6)[q]) for g in GORES for q in (0, 1, 2)]

    def drift(amp=1.0, seed=0):
        out = [{"bone": b, "ch": c, "amp": r(a * amp, 1), "at": r((.13 * i + .16 * int(b[-1]) + seed) % 1, 2)} for i, (b, c, a) in enumerate(LOOSE) if b[-1] != "0"]
        out += [{"bone": "sway_%s%d" % (n, q), "ch": "rx" if n == "vb" else "rz", "amp": r((3, 5, 7)[q] * amp, 1), "at": r(.10 + .15 * q + (.3 if n == "vr" else 0), 2)} for n in ("vl", "vr", "vb") for q in (0, 1, 2)]
        out += [{"bone": "sway_sleeve%d" % q, "ch": "rz", "amp": r((2, 3, 4, 5)[q] * amp, 1), "at": r(.35 + .13 * q, 2)} for q in range(4)] + [{"bone": "sway_sash%d" % q, "ch": "rz", "amp": r(5 * amp, 1), "at": r(.6 + .15 * q, 2)} for q in (0, 1, 2)]
        return out + [{"bone": "body", "ch": "y", "amp": r(.8 * amp, 1), "at": 0}, {"bone": "head", "ch": "rz", "amp": r(2.5 * amp, 1), "at": .2}, {"bone": "sway_fist1", "ch": "rx", "amp": r(4 * amp, 1), "at": .5}]

    drop_ = ((.12, -.93, .34), (.05, .32, .95), .22)                    # a hand that hangs from its wrist, its back to you
    stand = S(waist=(0, 24.6, 0), lean=(5, 0, -3), bust=(4, 0, -2), head=(16, 0, 7), wrist=(12.6, 35.4, 8.0), hand=drop_, pole=(1, -.5, -.2), twist=12,
              hems={"gf": ((2.7, 0), (6.6, -4.6), (10.2, -11.4), (12.6, -17), (16.6, -18.6)), "ga_l": ((2.7, 0), (6.2, -5.6), (8.6, -12.4), (9.6, -18.6), (12, -21.6)), "ga_r": ((2.7, 0), (7, -4.4), (11.4, -10.8), (14.6, -16.4), (18.6, -18)),
                    "gb_l": ((2.7, 0), (7, -4.6), (11, -11.4), (13.8, -17), (17.6, -18.4)), "gb_r": ((2.7, 0), (6.4, -5.4), (9.4, -12), (11.6, -17.4), (15.4, -19.4)), "gc_l": ((2.7, 0), (6.4, -5.6), (9, -12.4), (11, -18), (14.6, -20)), "gc_r": ((2.7, 0), (7, -4), (11.8, -10), (15.2, -16), (19, -18)),
                    "gd_l": ((2.7, 0), (7, -5), (11.4, -11), (15.4, -15.4), (20.6, -16))}, train=((2.7, 0), (7.6, -4.6), (13, -10), (19, -12.6), (26, -10.6)),
              vright=((-2.4, 5, -.4), (-4.4, 3.4, -3.4), (-7, -1, -7), (-10.4, -4, -9.6), (-15, -4, -10.6)), vback=((0, 5, -2.3), (0, 2.6, -5.6), (1, -2.6, -10), (2, -6, -15), (3, -5.6, -20.6)))
    s0, end = (0, stand), (1, stand)
    k.loop("stand", D.pose(stand), drift(), 9.0)
    # ---- she does not walk: the room goes by, and the dress comes after
    go = S(waist=(0, 24, 2), lean=(12, 0, 0), head=(-4, 0, 3), drag=(0, 1.5, -9), wrist=(9, 27, 13), hand=((-.1, .45, .9), (.1, .9, -.45), .22), sleeve=((0, 0, 0), (-2.6, -5, -2), (-4.6, -9.6, -5), (-6.6, -12.6, -9), (-9, -13.6, -13.6)), vside=((2.4, 5, -.4), (4, 3, -4), (5.4, -1, -8.6), (7, -4, -13), (9, -5, -18)), vback=((0, 5, -2.3), (0, 2.6, -6), (0, -1.4, -11), (0, -4.6, -16.4), (0, -4.6, -22)), sash=((-1.6, -.6, 2.6), (-4, -4, 3), (-5.5, -8, 0), (-7, -9.5, -5)))
    k.loop("walk", D.pose(go), drift(1.1), 6.0)
    rush = S(waist=(0, 22, 4), lean=(30, 0, 0), head=(-16, 0, 0), drag=(0, 5, -17), wrist=(6, 26, 25), hand=((-.05, .2, .98), (.1, .98, -.2), .10), sleeve=((0, 0, 0), (-2, -3.4, -4), (-3.6, -6, -9), (-5, -7, -14), (-6.6, -6.4, -19)), vside=((2.4, 5, -.4), (3.6, 4.6, -5), (4.6, 3, -10.4), (5.6, 1.6, -16), (7, 2, -21.4)), vback=((0, 5, -2.3), (0, 4.4, -7), (0, 2.6, -13), (0, 1.6, -19), (0, 2.6, -25)), sash=((-1.6, -.6, 2.6), (-4, -3, 0), (-5, -5, -5), (-6, -5, -10)), face=((0, 5, 2.5), (0, 2, 3.4), (0, -1, 1.6)))
    k.loop("run", D.pose(rush), drift(1.2), 3.4)
    # ---- PARRY: she goes up as one rises in water, everything about her billows, and the hand is over it all
    billow = ((2.7, 0), (8, -2.6), (13, -7.4), (16.6, -13.4), (21, -15.6))
    up_side = ((2.4, 5, -.4), (5.6, 4.4, -2.4), (10, 1.6, -4.4), (14, 1.4, -5.6), (18, 4, -6))
    raised = dict(lean=(-8, 0, -3), bust=(-4, 0, 0), head=(4, 0, 4), hem=billow, train=((2.7, 0), (8, -3), (14, -8.6), (20, -12), (26.5, -11.6)), sleeve=((0, 0, 0), (-4.6, -3, 0), (-9, -7, 1), (-13, -9.4, 2), (-17.6, -8.4, 3)), vside=up_side, vback=((0, 5, -2.3), (0, 3.4, -6.4), (0, -1, -11), (0, -3.6, -16), (0, -1.6, -21.4)), pole=(1, -.4, -.6))
    high = S(fan=True, waist=(0, 27.4, -3), wrist=(7.0, 54.0, -1.4), hand=((-.05, .98, -.18), (.1, .18, -.98), .16), **raised)
    high1 = S(fan=True, waist=(0, 27.8, -3.4), wrist=(7.0, 54.4, -2.2), hand=((-.05, .97, -.24), (.1, .24, -.97), .10), **raised)
    D.keys("rear", [s0, (.62, high), (.80, high), (1, high1)], 1.0)
    down = S(waist=(0, 20, 11), lean=(44, 0, -4), bust=(14, 0, 0), head=(-14, 0, 0), wrist=(4.5, 13.5, 33.5), hand=((-.05, -.42, .9), (0, .9, .42), .02), pole=(1, .5, -.2), drag=(0, 9, -10), hem=((2.7, 0), (7, -3.6), (11, -8.6), (13.6, -13), (17, -14)), sleeve=((0, 0, 0), (-3, 1.6, -4), (-6, 2.6, -9), (-8, 4, -14), (-10, 7, -18)), vside=((2.4, 5, -.4), (4, 7.4, -4), (6, 8.6, -9), (8, 9.6, -14), (10, 12.6, -18)), vback=((0, 5, -2.3), (0, 8, -6), (0, 9.4, -11.6), (0, 11, -17), (0, 14.6, -22)), face=((0, 5, 2.5), (0, 3, 4.6), (0, .8, 7)))
    down1 = S(waist=(0, 19, 11), lean=(48, 0, -4), bust=(16, 0, 0), head=(-6, 0, 0), wrist=(4.4, 9.4, 31), hand=((-.05, -.6, .8), (0, .8, .6), .10), pole=(1, .5, -.2), drag=(0, 4, -8), sleeve=((0, 0, 0), (-3, -1.6, -3), (-6, -3, -7.4), (-8, -3, -12), (-10, -1, -16)), vside=((2.4, 5, -.4), (4, 5.4, -4), (6, 4.6, -9), (8, 5, -14), (10, 7, -18)), vback=((0, 5, -2.3), (0, 6, -6), (0, 5.6, -11.6), (0, 6, -17), (0, 9, -22)))
    D.keys("strike", [(0, high1), (LAND, down), (.70, down1), end], .9)
    # ---- NO PARRY: she sinks, and all she has goes out to both sides
    ray = ((2.7, 0), (8.4, .3), (13.6, -1.8), (18.4, -4.8), (23, -6.6))
    flat = ((2.7, 0), (7.6, -.9), (12.4, -3.6), (16.4, -7), (20.6, -8.6))
    low = dict(fan=True, waist=(0, 13.6, -2), lean=(16, 0, 0), bust=(8, 0, 0), head=(-10, 0, 0), hem=flat, hems={"gb": ray, "gc": ray}, train=((2.7, 0), (8, -.6), (13.6, -3), (18.6, -6.4), (24, -8.2)), pole=(0, 1, -.6), vside=((2.4, 5, -.4), (7, 6.4, -2.4), (12.6, 5, -4), (18, 3, -5), (23.6, 3.4, -5.4)), vback=((0, 5, -2.3), (0, 4, -6.4), (0, .4, -11), (0, -3, -16), (0, -4, -21.4)), sash=((-1.6, -.6, 2.6), (-5, -2, 5), (-9.4, -4, 7), (-14, -5, 7.4)))
    side = lambda q: ((0, 0, 0), (-6, .6 + q, .6), (-12, 0 + q, 1), (-18.4, .2 + q, 1), (-24.6, 1.6 + q, .6))      # noqa: E731
    wide = S(wrist=(22.4, 26.5, 1.5), hand=((.97, .10, .2), (0, .98, -.2), .04), sleeve=side(1), **low)
    wide1 = S(**dict(low, waist=(0, 13.2, -2.4), twist=-14), wrist=(22.2, 26, -1), hand=((.95, .08, -.3), (0, .98, .1), .0), sleeve=side(1.4))
    D.keys("rear2", [s0, (.60, wide), (.80, wide), (1, wide1)], 1.0)
    disc = ((2.7, 0), (8.2, .4), (15.2, -.4), (23, -2.4), (30.8, -4.9))
    swept = S(waist=(0, 13, 3), lean=(10, -34, 0), under=.25, head=(0, -10, 0), hem=disc, train=disc, whole=True, twist=54, sash=(SASH[0], (-4.5, 2.2, 7), (-7, 1.4, 12.5), (-8.6, -1, 18)), wrist=(-3, 17, 26), hand=((-.75, -.1, .66), (.2, .97, .2), .0), pole=(.6, 1, 0), sleeve=((0, 0, 0), (-3, 0, -6), (-3.6, -1, -12.4), (0, -2, -18), (5, -2.4, -22.6)), vside=((2.4, 5, -.4), (6, 5, 2), (10, 2, 5), (13, 0, 9.6), (15, -1, 15)), vright=((-2.4, 5, -.4), (-6, 5, -3.4), (-10, 3, -7), (-13, 1.4, -12), (-14.4, 1, -17.4)), vback=((0, 5, -2.3), (3, 4, -6), (7.4, 2, -9.6), (13, .6, -11.6), (19, .6, -11)))
    past = S(under=.5, waist=(0, 16, 2), lean=(10, -44, 0), head=(6, -8, 0), hem=((2.7, 0), (7.8, -1.2), (12.8, -4.4), (17.2, -8.4), (21.4, -10.2)), train=((2.7, 0), (7.8, -1.2), (13, -4.8), (18, -9), (23, -10.4)), whole=True, twist=74, sash=(SASH[0], (-5, .8, 6.4), (-8.6, -2, 10), (-12, -6, 13)), wrist=(-11, 19, 19), hand=((-.95, -.1, .2), (.2, .5, .8), .1), pole=(.4, 1, .3), sleeve=((0, 0, 0), (-2, -2, -5), (-1, -5, -11), (4, -7, -15.6), (9.6, -7, -17)), vback=((0, 5, -2.3), (3, 3, -6), (7, -1, -9.6), (12, -5, -11.6), (17.6, -6, -12)))
    D.keys("strike2", [(0, wide1), (LAND, swept), (.74, past), end], 1.0)
    # ---- the plain blow: the back of the hand, from her other shoulder outward
    cock = S(waist=(0, 24, -1), lean=(-2, -30, 3), head=(8, 14, 0), wrist=(-5, 33, 11), hand=((-.70, .60, .35), (.2, -.2, .95), .30), pole=(1, -.5, .6), twist=-16)
    slap = S(waist=(0, 21, 9), lean=(24, 26, -4), head=(-6, -16, 0), wrist=(9, 25, 30), hand=((.42, .10, .9), (.88, .1, -.42), .0), pole=(1, -.6, 0), twist=24, drag=(0, 2, -6), sleeve=((0, 0, 0), (-4, -2, -3), (-8, -3.6, -7), (-11, -3.6, -12), (-13, -1.6, -16.6)))
    thru = S(waist=(0, 21.6, 7), lean=(18, 40, -4), head=(2, -20, 0), wrist=(20, 25, 16), hand=((.95, .05, .3), (.3, .1, -.95), .12), pole=(.6, -1, 0), twist=34, drag=(0, 1, -4))
    D.keys("blow", [s0, (.36, cock), (.5, cock), (.5 + LAND / 2, slap), (.87, thru), end], 1.3)
    # ---- the false stroke: she looks up and the hand rises, but the dress hangs down as a dress does. Then she drops
    plumb = ((2.7, 0), (4.0, -6), (4.7, -12.4), (5.0, -18.6), (5.2, -24.6))
    hang = lambda x, z, z1: ((x, 5, z), (x * 1.25, 1, z1), (x * 1.3, -6, z1 - .4), (x * 1.3, -13, z1 - .6), (x * 1.3, -20, z1 - .6))      # noqa: E731
    dry = dict(lean=(-6, 0, 0), bust=(-4, 0, 0), head=(-26, 0, 0), hem=plumb, train=((2.7, 0), (4.4, -6), (5.4, -13), (6.0, -20), (6.4, -26.4)), sleeve=((0, 0, 0), (-1.2, -5, 0), (-1.6, -10.6, 0), (-1.8, -16.4, 0), (-1.9, -22.4, 0)), vside=hang(2.4, -.4, -2), vback=hang(0, -2.3, -3.4), sash=((-1.6, -.6, 2.6), (-2, -5, 3.6), (-2.2, -10, 4.2), (-2.2, -15.6, 4.4)), pole=(1, -.4, -.6), face=TURNED, eyes=1.0)
    lie = S(waist=(0, 28.2, -2), wrist=(7.0, 54.0, -1.4), hand=((-.05, .98, -.18), (.1, .18, -.98), .16), **dry)
    drop = S(**dict(low, waist=(0, 17, -2), hem=((2.7, 0), (7, -2), (11, -6), (13.6, -11), (16, -14)), hems=None), wrist=(18, 34, 2), hand=((.8, .55, .1), (-.4, .8, -.2), .1), sleeve=((0, 0, 0), (-5, 2.6, 0), (-10, 3.6, .6), (-15.4, 3, 1), (-20.6, 4.6, .6)))
    D.keys("feint", [s0, (.30, lie), (.45, lie), (.60, drop), (.74, wide), (.88, wide), (1, wide1)], 1.8)
    k.extra["feint"] = {"turn": .45, "end": 1.0, "hit": "strike2"}
    # ---- LOOK AWAY: she draws all of it in and bows, then the veil lifts from where a face would be and everything opens round it
    shut = S(waist=(0, 23, 0), lean=(6, 0, 0), bust=(8, 0, 0), head=(26, 0, 0), wrist=(1.2, 38.6, 8.6), hand=((-.35, .9, -.1), (0, .1, 1), .10), pole=(1, -1, .2), hem=((2.7, 0), (4.6, -6), (5.8, -12.4), (6.6, -18), (8, -19.8)), train=((2.7, 0), (5, -6), (7.4, -12.6), (10, -17.6), (14, -19.4)), sleeve=((0, 0, 0), (-1, -5, 1.6), (.4, -9, 5), (4, -11, 7), (8.4, -11.6, 7)), vside=((2.4, 5, -.4), (3.4, 1, -.4), (4, -5, -.8), (4.2, -11, -1.2), (5, -16.4, -1.6)), eyes=.3)
    slit = S(waist=(0, 23, 0), lean=(6, 0, 0), bust=(8, 0, 0), head=(18, 0, 0), wrist=(3, 36.6, 9), hand=((-.35, .9, -.1), (0, .1, 1), .10), pole=(1, -1, .2), hem=((2.7, 0), (4.6, -6), (5.8, -12.4), (6.6, -18), (8, -19.8)), train=((2.7, 0), (5, -6), (7.4, -12.6), (10, -17.6), (14, -19.4)), sleeve=((0, 0, 0), (-1, -5, 1.6), (.4, -9, 5), (4, -11, 7), (8.4, -11.6, 7)), vside=((2.4, 5, -.4), (3.4, 1, -.4), (4, -5, -.8), (4.2, -11, -1.2), (5, -16.4, -1.6)), face=((0, 5, 2.5), (0, 2.6, 4.4), (0, -.4, 5.8)), eyes=1)
    halo = ((2.7, 0), (8, -.6), (13.4, 1.6), (17.4, 6.6), (20.6, 13))
    seen = dict(fan=True, lean=(4, 0, 0), head=(6, 0, 0), hems={"gc": halo, "gd": ((2.7, 0), (7.4, -.4), (12, 3.6), (15, 10.4), (17.6, 17.6))}, train=((2.7, 0), (7, -.4), (11.4, 4.4), (14, 12), (16, 20)), wrist=(8.4, 14.6, 8), hand=((.35, -.6, .7), (.5, .6, .4), .05), pole=(1, 0, -.6),
                sleeve=((0, 0, 0), (-3.6, -4.6, 1), (-5.6, -9.6, 3), (-7, -13.6, 6.4), (-8.6, -15.6, 10.6)), vside=((2.4, 5, -.4), (6.4, 7.6, -2), (11.4, 9.6, -3), (16, 12.4, -3.4), (20, 16.4, -3)), vback=((0, 5, -2.3), (0, 6.6, -5), (0, 8.8, -8.6), (0, 11, -12), (0, 14, -14.6)), face=TURNED, eyes=1.0)
    see, see1 = S(waist=(0, 24, 2), **seen), S(waist=(0, 24.4, 4), **seen)
    D.keys("gaze", [s0, (.14, shut), (.26, slit), (.44, slit), (.70, see), (.88, see1), end], 2.4)
    # ---- struck: it gives as cloth does under water, and only the hand is hurt
    D.keys("hurt", [s0, (.34, S(waist=(-1, 23.4, -4), lean=(-16, 14, 6), bust=(-8, 0, 4), head=(18, 10, 8), drag=(0, 1, 5), wrist=(8, 27, 7), hand=((-.3, .7, .5), (.3, -.4, .85), .75), vside=((2.4, 5, -.4), (4.6, 3.4, .6), (6.8, -1.6, 2), (9, -6, 2.6), (12, -8, 3)), sleeve=((0, 0, 0), (-3.4, -4, 2), (-6, -8, 6), (-9, -10, 10.4), (-13, -9.6, 14)))), end], .5)
    # ---- staggered: the water has let go of her. She is down in her own skirt, on the one hand, the wreath hanging
    heap_ = ((2.7, 0), (8, -1.4), (13, -5), (17, -8.4), (22, -9.6))
    fallen = dict(hem=heap_, train=((2.7, 0), (8, -1.6), (14, -6), (20, -9.4), (26, -9.8)), hand=((.15, -.25, .95), (0, .97, .25), .05), pole=(1, .6, -.3), vside=((2.4, 5, -.4), (4.4, 1, .6), (5.4, -5, 2), (6, -9.4, 5), (7, -11.6, 9.4)), vright=((-2.4, 5, -.4), (-4.4, 1, 0), (-6, -5, .6), (-9, -9.6, 1), (-13.6, -11.6, 1)), vback=((0, 5, -2.3), (-1, 3, -5.4), (-3, -2, -8), (-4, -8, -10), (-5, -12, -13.4)), sleeve=((0, 0, 0), (-2.6, -4.6, 1.4), (-5, -9, 4), (-9, -11.4, 7), (-14.4, -12.2, 9)), sash=((-1.6, -.6, 2.6), (-3, -3, 7), (-5, -6.4, 10), (-8, -9, 13)))
    knelt = S(waist=(-1, 11.4, -2), lean=(38, 0, 10), bust=(16, 0, 6), head=(22, 0, 16), wrist=(10, 3.4, 17), **fallen)
    knelt1 = S(waist=(-1, 11, -2), lean=(44, 0, 12), bust=(18, 0, 8), head=(30, 0, 20), wrist=(10, 3.4, 17), **fallen)
    thrown = S(waist=(0, 26, -6), lean=(-24, 0, 8), bust=(-14, 0, 6), head=(-22, 0, 14), wrist=(17, 34, 2), hand=((.6, .8, 0), (-.3, .2, .9), .2), pole=(0, -1, -.4), drag=(0, 2, 9), hem=billow)
    D.keys("reel", [s0, (.12, thrown), (.34, knelt), (.52, knelt1), (.72, knelt), end], 2.1)
    # ---- how she is found: nobody at all. A dress that has risen under the ceiling as the drowned do, bowed, its arms and its hem adrift
    asleep = S(waist=(0, 29, -1), lean=(26, 0, -5), bust=(22, 0, -4), head=(18, 0, -10), wrist=(13, 26, 15), hand=((.2, -.85, .45), (.3, .45, .8), .45), pole=(.8, 1, -.5), hem=((2.7, 0), (5.6, -6), (8, -12.4), (11, -18), (15.6, -20)), train=((2.7, 0), (6, -6), (9.4, -13), (14, -18.6), (20.6, -20.4)), drag=(0, .5, -5), sleeve=((0, 0, 0), (-4.4, -1.4, 2.6), (-8, -4.6, 5.4), (-10.4, -9, 7.4), (-12.4, -13.6, 8)), vside=((2.4, 5, -.4), (4.2, 2.6, 1.0), (5.6, -2.6, 2.0), (7.4, -7.8, 2.6), (10.6, -11.4, 2.4)), vback=((0, 5, -2.3), (0, 6.4, -4), (0, 3, -8), (0, -2, -12), (0, -4, -17.4)), face=((0, 5, 2.5), (0, .6, 2.6), (0, -4, 2.4)), hollow=(0, 33, 1.5))
    k.loop("rest", D.pose(asleep), drift(.9, .3), 12.0)
    k.clips["rest"]["float"] = 0
    # ---- seen: the wreath comes up. She holds the hand before you, its back to you, turns it, and holds it out: where is it?
    show = S(waist=(0, 25, 0), head=(-4, 0, 0), wrist=(5.2, 37, 11), hand=((-.05, .99, .05), (0, -.05, .99), .0), pole=(1, -1, 0), face=((0, 5, 2.5), (0, 3, 4.4), (0, .4, 6)), eyes=1)
    show1 = S(waist=(0, 25, 0), head=(10, 14, 0), wrist=(5.2, 37, 11), hand=((-.05, .99, .05), (.35, -.05, .94), .0), pole=(1, -1, 0), face=((0, 5, 2.5), (0, 3, 4.4), (0, .4, 6)), eyes=1)
    ask = S(waist=(0, 24, 5), lean=(12, 0, 0), head=(-8, 0, -6), wrist=(5, 30, 23), hand=((0, .12, .99), (0, -.99, .12), .06), pole=(1, -1, 0), drag=(0, 0, -5), face=TURNED, eyes=1)
    D.keys("signature", [(0, asleep), (.16, S(waist=(0, 27, 0), lean=(10, 0, 0), head=(6, 0, 0), eyes=.6)), (.34, show), (.46, show1), (.56, show1), (.72, ask), (.86, ask), end], 4.0)
    D.keys("notice", [s0, (.40, S(waist=(0, 25, 1), head=(-10, 12, -6), face=((0, 5, 2.5), (0, 2.4, 4.4), (0, -.6, 5.8)), eyes=1)), (.70, S(waist=(0, 24.6, 2), head=(-6, -8, 6), eyes=1)), end], 1.8)
    # ---- into a sheet and out of it: she goes straight down inside her own skirt, the veil closes over where she was, and what lies there is a cloth
    # somebody let fall: no hand, no eyes; but the wreath lies on it, for who looks. Coming back, somebody stands up under it first; then it slides off her, and the hand is out
    fold_ = ((2.7, 0), (4.2, -5), (5.4, -9.6), (8, -12.6), (13, -13.4))
    veil_ = lambda x, z, z1: ((x, 5, z), (x * 1.3, 2, z1), (x * 1.6, -3, z1 * 1.3), (x * 1.9, -8, z1 * 1.6), (x * 2.6, -12, z1 * 2.0))      # noqa: E731
    in_ = dict(hand=((-.1, .8, .5), (0, -.5, .8), .8), pole=(1, -.6, 0), eyes=0, face=((0, 5, 2.5), (0, 2, 4.2), (0, -3, 5.0)))
    under_ = S(waist=(0, 14.2, 0), lean=(4, 0, 0), bust=(6, 0, 0), head=(20, 0, 0), wrist=(2.6, 19, 5.5), hem=fold_, train=fold_, sleeve=((0, 0, 0), (-1, -4, 1), (-1.4, -8, 2), (-2, -11, 3.6), (-4, -12.6, 6)), vside=veil_(2.4, -.4, -1.6), vback=veil_(0, -2.3, -3.6), sash=((-1.6, -.6, 2.6), (-2, -5, 4.4), (-3, -9, 6), (-5, -11.6, 8)), **in_)
    pool = ((2.7, 0), (7.6, .6), (12.4, .2), (16.4, -.6), (20.4, -1.0))
    cloth = S(under=.15, waist=(0, 4.0, 0), lean=(80, 0, 0), bust=(6, 0, 0), head=(-76, 0, 0), wreath=(0, 3.6, 5.0), hollow="in", wrist=(-1.0, 3.4, 9.5), hand=((-.9, 0, .4), (0, -1, 0), .9), pole=(1, .6, -.5), hem=pool, hems={"gf": ((2.7, .6), (7, 3.0), (11, 2.6), (15, 1.0), (19, -.9)), "ga_l": ((2.7, .6), (7, 2.6), (11, 2.0), (15, .6), (19, -1.0))}, train=((2.7, 0), (8, .7), (13, 0), (18, -.8), (23, -1.1)),
              sleeve=((0, 0, 0), (-4.4, -.4, 1.6), (-8, -.7, 4), (-11, -.9, 7), (-13, -1.0, 10.4)), sash=((-1.6, -.6, 2.6), (-5, .4, 6), (-8, -.6, 9), (-11, -1.2, 12)), vside=((2.4, 5, -.4), (5, 3.6, 1), (9, 2.2, 0), (13, 1.0, -2), (17, .5, -5)), vback=((0, 5, -2.3), (0, 4.4, -6), (-1, 3.0, -11), (-2, 1.6, -16), (-3, .9, -20)), vright=((-2.4, 5, -.4), (-5, 3.6, 2), (-9, 2.2, 3), (-12.6, 1.0, 5), (-16, .5, 7)), face=((0, 5, 2.5), (.4, 4.0, 5.4), (.8, 2.6, 9)))
    D.keys("sinks", [s0, (.22, S(waist=(0, 26, 0), lean=(4, 0, 0), head=(20, 0, 0), wrist=(6, 31, 8), hand=((-.1, .8, .5), (0, -.5, .8), .4), pole=(1, -.8, 0))), (.58, under_), (.90, cloth), (1, cloth)], 1.6, near_enough=1.2)
    half_ = S(waist=(0, 21, 1), lean=(0, 0, 0), bust=(4, 0, 0), head=(14, 0, 0), wrist=(5.6, 31, 9), hem=((2.7, 0), (4.6, -6), (6, -12), (8.4, -17), (13, -19.4)), train=((2.7, 0), (4.8, -6), (6.8, -12.4), (10.4, -17.6), (17, -19.6)), vside=veil_(2.4, -.4, -2), vback=veil_(0, -2.3, -4), **in_)
    out_ = S(waist=(0, 26.4, 1), lean=(-4, 0, 0), head=(-14, 0, 0), wrist=(9, 36, 15), hand=((0, .3, .95), (0, .95, -.3), .0), pole=(1, -.6, 0), hem=billow, face=TURNED, eyes=1)
    D.keys("rises", [(0, cloth), (.10, cloth), (.34, under_), (.46, under_), (.62, half_), (.78, out_), (.86, out_), end], 2.0, near_enough=1.2)
    k.extra["still"] = {"sinks": 1}
    _the_end(k, D, stand)


def _the_end(k, D, stand):
    """The hand goes out to you once more, open. Then there is nobody in the dress: it sinks as cloth sinks in deep water, the
    skirt first, the bodice over it, the veil last; and the hand is left lying before it, under its hem. The wreath comes down
    after everything else, and lies on it."""
    S = D.state
    out = dict(hand=((0, .1, .99), (0, -.99, .1), .08), pole=(1, -1, 0))
    reach = S(waist=(0, 23, 4), lean=(16, 0, 0), head=(-12, 0, 0), wrist=(4, 28, 24), face=TURNED, eyes=1, drag=(0, 0, -3), **out)
    gone = S(waist=(0, 22, 4), lean=(18, 0, 0), bust=(6, 0, 0), head=(14, 0, 4), wrist=(4, 25, 24), drag=(0, 0, -3), eyes=0, **out)
    sink = S(waist=(0, 11, 2), lean=(34, 0, 6), bust=(26, 0, 6), head=(10, 0, 6), wreath=(1, 26, 7), wrist=(5, 7, 24), hand=((.05, -.1, .99), (.1, -.98, -.1), .20), pole=(1, .6, 0), hem=((2.7, 0), (8, .6), (13.6, -2.6), (17.6, -7), (22, -9.6)), train=((2.7, 0), (8, 0), (14, -3.6), (20, -7.6), (26, -9.6)), sleeve=((0, 0, 0), (-4.4, 1.6, 1), (-9, 1.4, 2), (-13.4, -1, 3), (-17.6, -4.6, 4)),
             vside=((2.4, 5, -.4), (5, 6.4, -2), (8, 7, -5), (11, 5, -8), (14, 5, -11)), vback=((0, 5, -2.3), (0, 7, -5.4), (0, 7, -11), (0, 5, -16), (0, 5, -21)), hollow="in")
    lies = dict(under=.3, waist=(0, 1.9, 0), lean=(84, 0, 4), bust=(4, 0, 6), wrist=(6.0, .9, 23.6), hand=((.12, .02, .99), (0, -1, 0), .34), pole=(1, .1, 0), hollow="in",
                hem=((2.7, 0), (8, .5), (13, -.3), (17, -1.1), (21.4, -1.3)), hems={"gf": ((2.7, 0), (7, 2.8), (12, 1.6), (16, .2), (20, -1.0)), "ga_l": ((2.7, 0), (8, 1.8), (13, .6), (17, -.6), (21, -1.2)), "gd_l": ((2.7, 0), (7, 1.0), (12, .4), (16, -1), (19, -1.3))}, train=((2.7, 0), (8, .8), (14, -.2), (20.6, -1.1), (27, -1.3)),
                sleeve=((0, 0, 0), (-5.4, -.6, 1.6), (-10, -.9, 4.4), (-15, -1.0, 5), (-20.4, -1.0, 3)), sash=((-1.6, -.6, 2.6), (-6, .8, 7), (-11, -.6, 9.6), (-16, -1.2, 12)), twist=10)
    lain = S(**lies, head=(-70, 0, 0), wreath=(1.6, 14, 10), vside=((2.4, 5, -.4), (5, 6, -2), (9, 4, -5), (13, .4, -8), (17, -3, -11)), vback=((0, 5, -2.3), (0, 6.4, -6), (0, 4, -11.6), (0, 0, -17), (0, -4, -22)))
    over = dict(vside=((2.4, 5, -.4), (6, 3.8, 1), (10, 2.0, 1), (15, .9, -1), (19.4, .7, -4)), vback=((0, 5, -2.3), (-1, 5.0, -6), (-2, 3.6, -11.6), (-4, 2.4, -17), (-5, 1.6, -22)), vright=((-2.4, 5, -.4), (-5, 3.8, 2), (-9, 2.2, 4), (-13, 1.0, 7), (-17, .7, 9)), face=((0, 5, 2.5), (.6, 4.4, 5.4), (1, 3.0, 9.4)))
    down = S(**lies, head=(-82, 8, 0), wreath=(1.2, 1.4, 7.0), **over)
    open_ = S(**dict(lies, hand=((.12, .02, .99), (0, -1, 0), .10)), head=(-84, 10, 0), wreath=(1.2, .3, 7.0), **over)
    D.keys("dead", [(0, stand), (.13, reach), (.24, reach), (.30, gone), (.48, sink), (.66, lain), (.86, down), (1, open_)], 6.5, near_enough=1.2)
    k.extra["falls"] = [[.62, .25, .9]]
    t = k.extra["trophy"]                                              # falls.py writes this for those with legs to fall by
    P, R = open_["head"]
    t["at"] = [r(x / 16) for x in P + R @ (np.array(t.pop("on"), float) - D.at["head"])]
    t["low"] = .27                                                     # the wreath lies on the dress: so far it sinks when the dress is not there


SPECIES["boss_grey_lady"] = boss_grey_lady

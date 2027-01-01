"""The flood spirit of the halls: a wave that stands up and keeps the things of the drowned (docs/prod/creatures/BOSSES.md).

It has no joints a man would know, so it is not posed by angles: every moment is drawn, as lines in the hall. A line says
where one run of the water goes from its foot to its crest (voxels: x its left, y up, z before it); five of them side by
side are the wave, one more is the arm that has the oar. `flow` lays the bones along the lines, `Water.keys` finds the
angles. What it keeps hangs in the hollow of the wave, each on a bone of its own."""
from lord_kit import *                                                 # noqa: F401,F403
from monsters_lords import leaves
import falls
import random                                                          # seeded: the same wave every time

SPECIES = {}
SITS = (0, 2, 4, 6, 7)                                              # a run of water is ten rings on five bones: which ring has the bone in it
HOLDS = (0, 0, 1, 1, 2, 2, 3, 4, 4, 4)                                 # and which bone each ring goes with (the last three: the lip)
CUT = (0, 2, 4, 5, 6)                                                  # the rings that are cut: where the bones are, and closer where it bends
J = len(SITS)
#        foot                                                          crest                lip
WALL = ((1, -4.0), (7, -6.0), (13, -7.2), (19, -7.2), (25, -5.8), (30.5, -2.8), (34.5, 1.8), (36.4, 7.0), (34.6, 12.4), (31.4, 15.4))
THICK = (5.4, 4.8, 4.0, 3.3, 2.8, 2.4, 2.0, 1.7, 1.2, .5)
RUNS = {"c": (0, 1.0), "d_l": (4.4, .95), "d_r": (-4.4, .95), "a_l": (8.8, .78), "a_r": (-8.8, .78), "b_l": (12.6, .54), "b_r": (-12.6, .54)}      # aside, how high
LINES = {"c": (0, 1.0), "a": (7.6, .87), "b": (12.4, .56)}             # a moment is drawn by three lines a side; the runs between go between
BLEND = {"d": ("c", "a", .58), "a": ("a", "b", .25)}
SWELL = {"f": (0, 9), "b": (0, -9), "l": (10, 0), "r": (-10, 0)}
ARM = ((-11.5, 17, 1.0), (-15.5, 19.0, 1.5), (-18.8, 18.0, 4.0), (-20.4, 15.0, 7.0), (-20.6, 12.0, 9.5), (-20.4, 10.6, 11.6))
KEPT = {"lantern": ("head", (2.0, 22.8, 11.5)), "lamp": ("head", (-5.4, 21.6, 11.0)), "plank": ("sway_c2", (-2.4, 15.6, 5.0)), "bell": ("sway_c1", (-4.4, 10.2, 6.6)),
        "shoe": ("sway_c0", (2.2, 8.0, 8.0)), "doll": ("sway_d_l1", (7.6, 11.4, 6.4))}
GOES = ("lantern", "lamp", "plank", "doll")                             # these go with the water in the end, through the floor: their bones are its own
HOME = {"lantern": (1.8, 24.6, 6.5), "lamp": (-5.6, 20.4, 6.5), "plank": (.4, 16.2, 4.5), "bell": (-5.0, 9.8, 6.4), "shoe": (2.2, 7.6, 8.0), "doll": (7.4, 11.6, 5.6)}      # where they hang while it stands
BONE = {n: ("sway_" if n in GOES else "kept_") + n for n in KEPT}
HANG = {"plank": (0, 0, -13), "bell": (6, 0, 12), "shoe": (24, 60, -14), "doll": (4, -16, 30), "lantern": (0, 14, 5), "lamp": (0, -10, -7)}       # how each hangs in the water
# as it stands: every run comes up out of the pool, climbs the back, goes over the one high crest left of the middle and falls forward and
# to its right as the lip; away from the crest they are lower and lower
STAND = {"c": ((1, 1, -5), (3, 13, -8), (5.5, 25, -8.5), (6.8, 35.5, -5), (3.8, 41.5, 2.5), (-4.2, 36.5, 10.5)),
         "a_l": ((8, 1, -4), (10.2, 12, -6.5), (11.6, 22.5, -6.5), (11.6, 31.5, -3), (9, 37, 4), (3.4, 33, 11.5)), "b_l": ((13, 1, -1), (15.2, 9, -2.8), (16.2, 17, -2.4), (15.8, 24.5, 1.0), (13.4, 29, 7.3), (8.4, 25.4, 14)),
         "a_r": ((-6.5, 1, -4.5), (-5.4, 10.5, -7), (-4, 19.5, -7), (-3.6, 26, -4), (-5.6, 30, 3), (-10, 25.4, 9.6)), "b_r": ((-12.5, 1, -2), (-12.4, 6.5, -4), (-12, 12, -4), (-11.6, 17.4, -1.6), (-12.8, 20.4, 3.6), (-16, 16.6, 8.6))}
V3 = lambda *a: np.array(a, float)                                     # noqa: E731


def line_at(x, high=1.0):
    """How the water is cut: plain straight runs, side by side. No moment looks like this; every one of them is drawn."""
    return [V3(x, 1 + (y - 1) * high, z * (.45 + .55 * high)) for y, z in WALL]


def aside(pts, much):
    """The whole wave leans over its left and falls back toward its right."""
    q = (0, .6, 2.2, 4.8, 6.8, 6.6, 2.0, -5.5)
    return [(x + much * float(np.interp(i / (len(pts) - 1) * 7, range(8), q)), y, z) for i, (x, y, z) in enumerate(pts)]


def drawn(pts, n=160):
    """A smooth line through the points, evenly walked."""
    P = [np.array(p, float) for p in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for q in range(12):
            t = q / 12
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out = np.array(out + [P[-2]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(out, axis=0), axis=1))])
    return lambda f: np.array([np.interp(f * s[-1], s, out[:, k]) for k in range(3)])


def frames(P, back):
    """The turn of the water at every point of a line: along it, and its back carried on without a twist."""
    out, N = [], np.array(back, float)
    for i in range(len(P)):
        T = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]
        T = T / max(1e-9, np.linalg.norm(T))
        N = N - T * (T @ N)
        N = N / max(1e-9, np.linalg.norm(N))
        out.append(np.stack([np.cross(N, T), T, N], 1))
    return out


class Water:
    """The bones, and a state for each moment: where every one of them is in the hall and how it is turned."""

    def __init__(self, k):
        self.k, self.at, self.par, self.order = k, {}, {}, []
        self.runs = {}
        self.bone("body", (0, 0, 0), "")
        self.bone("sway_pool", (0, 1, 0), "body")
        self.bone("sway_skin", (0, 0, 2), "body")
        for n, (x, z) in SWELL.items():
            self.bone("sway_swell" + n, (x, .5, z), "body")
        for n, (x, h) in RUNS.items():
            self.run("sway_" + n, [line_at(x, h)[q] for q in SITS] + [line_at(x, h)[9]], (0, 0, -1), J, "body")
        self.run("sway_arm", ARM, (0, 1, -.3), 5, "sway_b_r2")
        self.bone("head", (0, 24, 7), "sway_c3")
        for n, (p, at) in KEPT.items():
            self.bone(BONE[n], at, p)
        self.bone("oar", ARM[-1], "sway_arm4")
        S = {}
        self.water(S, *(STAND[n] for n in ("c", "a_l", "a_r", "b_l", "b_r")))
        S["head"] = (S["sway_c3"][0], S["sway_c3"][1])
        self.home = {}
        for n, (p, _) in KEPT.items():                                 # each thing keeps its place beside the run it hangs in
            P, R = S["sway_c3" if p == "head" else p]
            self.home[n] = ("sway_c3" if p == "head" else p, R.T @ (np.array(HOME[n], float) - P))
        for b in self.order:                                           # his bones stand in the file as they hang together
            k.bone(b, self.at[b], self.par[b])

    def bone(self, n, at, parent):
        self.at[n], self.par[n] = np.array([r(v) for v in at], float), parent
        self.order.append(n)

    def run(self, stem, pts, back, n, parent):
        P = [np.array(p, float) for p in pts]
        s = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(P, P[1:])])])
        self.runs[stem] = (s / s[-1], np.array(back, float), n, frames(P, back))
        for i in range(n):
            self.bone("%s%d" % (stem, i), P[i], "%s%d" % (stem, i - 1) if i else parent)

    def flow(self, S, stem, pts, back=None):
        share, was, n, F0 = self.runs[stem]
        f = drawn(pts)
        P = [f(s) for s in share]
        if back is not None and P[1][2] - P[0][2] > .75 * np.linalg.norm(P[1] - P[0]):       # it runs along the floor from the first: its back is up
            back = V3(0, 1, 0)
        F = frames(P, was if back is None else back)
        for i in range(n):
            S["%s%d" % (stem, i)] = (P[i], F[i] @ F0[i].T)

    def water(self, S, c, al, ar, bl, br, d=None, lean=0.0, flat=0.0):
        """Lays the seven runs. Each is turned so that its face goes on in its neighbours': one skin, no step from run to run."""
        even = lambda q, m: [drawn(aside(q, m) if m else q)(i / 11) for i in range(12)]      # noqa: E731
        L = {}
        for sd, sg, a_, b_ in (("_l", 1, al, bl), ("_r", -1, ar, br)):
            q = {"c": even(c, lean), "a": even(a_, lean), "b": even(b_, lean)}
            for n, (n0, n1, w) in BLEND.items():
                q[n + "_"] = [u + (v - u) * w for u, v in zip(q[n0], q[n1])]
            if d:
                q["d_"] = even([(x * sg, y, z) for x, y, z in d], lean)
            L.update({"c": q["c"], "d" + sd: q["d_"], "a" + sd: q["a_"], "b" + sd: q["b"]})
        row = ("b_r", "a_r", "d_r", "c", "d_l", "a_l", "b_l")
        P = {n: [drawn(L[n])(v) for v in self.runs["sway_" + n][0]] for n in row}
        for i, n in enumerate(row):
            _, was, J_, F0 = self.runs["sway_" + n]
            level, Q = frames(P[n], (0, 1, 0) if flat and P[n][1][2] - P[n][0][2] > .75 * np.linalg.norm(P[n][1] - P[n][0]) else was), P[n]
            for q in range(J_):
                T = Q[q + 1] - Q[max(q - 1, 0)]
                T = T / np.linalg.norm(T)
                x = P[row[min(i + 1, 6)]][q] - P[row[max(i - 1, 0)]][q]
                x = x - T * (T @ x)
                F = level[q]
                if np.linalg.norm(x) > 1e-3 and flat < 1:
                    x = x / np.linalg.norm(x)
                    F = falls.between(np.stack([x, T, np.cross(T, x)], 1), level[q], flat)
                S["sway_%s%d" % (n, q)] = (Q[q], F @ F0[q].T)

    def state(self, c=None, a=None, b=None, d=None, ar=None, br=None, arm=None, oar=None, face=None, kept=None, swell=(1.0, 0.0), pool=0.0, lean=0.0, flat=0.0, skin=-6.0):
        """One moment. c a b: the lines of the middle, of the runs beside it and of the outermost on its left (d: of the one between c and a, if it does not simply lie there); the right ones
        are their images unless given (ar, br). arm: the line of the arm; oar: (which way its blade points, its flat).
        face: (place, turn) of the two lamps. kept: {thing: (place, turn)} for what does not simply go with the water. lean: how far a drawn wave hangs over aside.
        flat: how far the runs of it lie level beside each other. skin: how high the still water stands over the floor."""
        S = {"body": (V3(0, 0, 0), np.eye(3))}
        im = lambda q: [(-x, y, z) for x, y, z in q]                   # noqa: E731
        self.water(S, c or STAND["c"], a or STAND["a_l"], ar or (im(a) if a else STAND["a_r"]), b or STAND["b_l"], br or (im(b) if b else STAND["b_r"]), d, lean, flat)
        self.flow(S, "sway_arm", arm or ARM, None)
        S["sway_pool"] = (V3(0, 1 + pool, 0), np.eye(3))
        S["sway_skin"] = (V3(0, skin, 2), np.eye(3))
        for n, (x, z) in SWELL.items():
            S["sway_swell" + n] = (V3(x * swell[0], .5 + swell[1], z * swell[0]), np.eye(3))
        P, R = S["sway_c3"]
        S["head"] = (P + R @ (self.home["lantern"][1] + self.home["lamp"][1]) / 2, np.eye(3)) if face is None else (np.array(face[0], float), falls.rot(face[1]))
        for n, (p, at) in KEPT.items():
            P, R = S[p]
            q = (kept or {}).get(n)
            if q:
                at_, turn = q
            elif face is not None and p == "head":
                at_, turn = P + R @ (np.array(at) - self.at[p]), HANG[n]
            else:
                h, off = self.home[n]
                at_, turn = S[h][0] + S[h][1] @ off, HANG[n]
            S[BONE[n]] = (np.array(at_, float), falls.rot(turn))
        P, R = S["sway_arm4"]
        d, e = (np.array(v, float) for v in (oar or ((.06, .99, .10), (0, -.1, 1))))
        d /= np.linalg.norm(d)
        e = e - d * (e @ d)
        e /= np.linalg.norm(e)
        S["oar"] = (P + R @ (self.at["oar"] - self.at["sway_arm4"]), np.stack([np.cross(d, e), d, e], 1))
        return S

    @staticmethod
    def between(A, B, w):
        return {n: (A[n][0] + (B[n][0] - A[n][0]) * w, falls.between(A[n][1], B[n][1], w) if w not in (0, 1) else (A, B)[int(w)][n][1]) for n in A}

    def pose(self, S, near=None):
        """The angles of a state: whole degrees and tenths of a voxel, each bone found from where its parent has come to with that."""
        out, got = {}, {"body": (V3(0, 0, 0), np.eye(3))}
        whole = lambda x: int(x) if x == int(x) else x                 # noqa: E731
        for n in self.order[1:]:
            (P, R), (Pp, Rp) = S[n], got[self.par[n]]
            rest = self.at[n] - self.at[self.par[n]]
            e = [int(round(x)) for x in falls.eul(Rp.T @ R, (near or {}).get(n, [0, 0, 0])[:3])]
            off = [whole(r(x, 1)) for x in Rp.T @ (P - Pp) - rest]
            out[n] = e + off if any(off) else e
            got[n] = (Pp + Rp @ (rest + off), Rp @ falls.rot(e))
        return out

    def stands(self, pose):
        """Where a pose brings every bone, and a point a little way off each: what one would see of a difference."""
        got, out = {"body": (V3(0, 0, 0), np.eye(3))}, []
        for n in self.order[1:]:
            Pp, Rp = got[self.par[n]]
            v = pose[n]
            got[n] = (Pp + Rp @ (self.at[n] - self.at[self.par[n]] + v[3:6]), Rp @ falls.rot(v))
            out += [got[n][0], got[n][0] + got[n][1] @ V3(3, 3, 3)]
        return np.array(out)

    def keys(self, name, moments, cycle, once=True, near_enough=1.8):
        """moments: (t, state). The way between them is drawn too, so that the water goes from the one to the other through
        the hall and not through itself; and every key that the two beside it say as well is left out again."""
        rows, near = [], None
        for (t0, A), (t1, B) in zip(moments, moments[1:]):
            far = max(float(np.linalg.norm(A[n][0] - B[n][0])) for n in A)
            m = 1 if far < .5 else 3 if far < 5 else 6
            rows += [[t0 + (t1 - t0) * q / m, self.between(A, B, pm.smooth(q / m))] for q in range(m)]
        rows.append([moments[-1][0], moments[-1][1]])
        for q in rows:
            near = q[1] = {n: (v + [0, 0, 0])[:6] for n, v in self.pose(q[1], near).items()}
        true, keep, a = [self.stands(p) for _, p in rows], [0], 0
        while a < len(rows) - 1:                                       # as far on as a straight way still serves
            b = a + 1
            while b + 1 < len(rows):
                A, B = rows[a], rows[b + 1]
                if any(np.linalg.norm(self.stands({n: [x + (y - x) * (rows[i][0] - A[0]) / (B[0] - A[0]) for x, y in zip(v, B[1][n])] for n, v in A[1].items()}) - true[i], axis=1).max() > near_enough for i in range(a + 1, b + 1)):
                    break
                b += 1
            keep.append(b)
            a = b
        rows = [{"t": r(rows[i][0], 4), "pose": rows[i][1]} for i in keep]
        for n in self.order[1:]:                                       # every key says the same of a bone
            if not any(any(q["pose"][n]) for q in rows):
                for q in rows:
                    del q["pose"][n]
            elif not any(any(q["pose"][n][3:]) for q in rows):
                for q in rows:
                    q["pose"][n] = q["pose"][n][:3]
        d = {"even": True, "cycle_s": cycle, "keys": rows}
        self.k.clips[name] = dict(d, once=True) if once else d


# ------------------------------------------------------------------ what it is made of

def _wave(k, W):
    rnd = random.Random(11)
    j = lambda q: rnd.uniform(-q, q)                                   # noqa: E731
    i = 0
    for run, (x0, h) in RUNS.items():
        sg = -1 if run.endswith("_r") else 1
        end = run[0] == "b"
        L = line_at(x0, h)
        thin = .62 + .3 * h
        bones = ["sway_%s%d" % (run, q) for q in HOLDS]
        # the dark of it: one broad run under the clear ones; it stops before the crest does
        a_, b_ = (-4.4, 4.4) if not end else (-4.4, 2.9)
        up_ = .3 * (run[0] in "db")
        k.tube("wave_" + run, "deepwater", None, [list(L[q] + V3((a_ + b_) / 2 * sg, 0, 0)) + [(b_ - a_) / 2, max(.3, (THICK[q] * thin + up_) * (.55 if end else 1) - .75)] for q in CUT + (7,)], bones=[bones[q] for q in CUT + (7,)], up=(0, 0, -1), lopsided=True, smooth=2)
        # and the wall of the hollow: dull dark water in runs, before all that shines. A flat wet face here was a pale square as soon as a light stood right
        w0, w1 = (-2.3, 2.3) if not end else (-2.3, 2.6)
        front = []
        for q in CUT:
            T = L[q + 1] - L[max(q - 1, 0)]
            T = T / np.linalg.norm(T)
            front.append((L[q], V3(0, -T[2], T[1]), THICK[q] * thin + up_ + .3))
        for m, (x, w, g, mt) in enumerate((((w0 + w1) / 2, (w1 - w0) / 2, 0, "depth"), (-1.5, .34, .28, "depth"), (-.2, .22, .40, "depth_run"), (1.1, .42, .24, "depth"))):
            k.tube("lining%d_%s" % (m, run), mt, None, [list(p + V3(x * sg, 0, 0) + f * (t + g)) + [w, .14] for p, f, t in front], bones=[bones[q] for q in CUT], up=(0, 0, -1), lopsided=True)
        for m in ((-2.1, 0, 2.1) if not end else (-2.1, 0, 1.45, 2.75)):
            m *= sg
            slim = 1 if not end or m * sg < 0 else (.85, .6, .34)[int((m * sg + .1) / 1.4)]      # the end of the wave runs out thin
            wide = (2.0 if abs(m) == 2.1 else 1.35) if m else .8                                   # the outer ones go on under the next run
            thk = [t * thin * slim for t in THICK]
            thk = [t + .15 * (m == 0) + .3 * (run[0] in "db") for t in thk]     # a finger's breadth, so that no two faces lie in one another
            at = [p + V3(m, 0, 0) for p in L]
            T = (L[9] - L[8]) / np.linalg.norm(L[9] - L[8])
            tip = at[9] + T * rnd.uniform(-1.8, 1.6)
            k.tube("sheet%d" % i, "water" if m != 2.75 * sg else "depth_run", None, [list(at[q]) + [wide, thk[q] if q < 8 else thk[q] * .5] for q in CUT + (7, 8)] + [list(tip) + [wide * .75, .14]], bones=[bones[q] for q in CUT + (7, 8, 9)], up=(0, 0, -1), caps=[False, True], lopsided=True, smooth=2 if m != 2.75 * sg else 1, loose=[0, .45])
            if end or run[0] == "a":                                   # where the ends turn over they are thin and flat: threads in them, so that no pane is left
                for c, (x, w) in enumerate((((-.3, .2) if i % 2 else (.25, .16)),) if m != 2.75 * sg else ()):
                    for f in (1, -1):
                        k.tube("vein%d_%d_%d" % (i, c, f > 0), "depth" if i % 2 else "depth_run", None, [list(at[q] + V3(x * wide, 0, 0) + (lambda d: V3(0, -d[2], d[1]) / np.linalg.norm(d))(L[q + 1] - L[q - 1]) * f * (thk[q] * (1 if q < 8 else .5) + .04)) + [w * wide, .07] for q in (6, 7, 8)], bones=[bones[q] for q in (6, 7, 8)], up=(0, 0, -1), lopsided=True)
            last = bones[9]
            # the edge tears: hooks of thin water, a line of small foam, and drops that have left it
            if i % 2 == 0:
                a = lerp(at[8], tip, .85) + [j(.7), 0, .1]
                n = rnd.uniform(1.4, 3.6) * (.5 + .5 * h)
                k.tube("hook%d" % i, "rim", last, [list(a) + [.62, .24], list(a + T * n * .6) + [.40, .18], list(a + T * n + V3(0, -n * .25, 0)) + [.1, .08]], lopsided=True, loose=[0, .6])
                k.block("drip%d" % i, "foam", last, list(a + T * n * 1.15 + V3(0, -n * .3, 0)), (.13, .2, .13), rot=[r(j(40), 1), r(j(40), 1), 0], lopsided=True)
            for c in range(3):                                         # splinters of it, laid end to end along the edge
                a = lerp(at[8], tip, rnd.uniform(.80, 1.02)) + [(c - 1) * .5 + j(.15), .2, .1]
                k.block("foam%d_%d" % (i, c), "foam", last, list(a), (rnd.uniform(.28, .48), rnd.uniform(.10, .22), rnd.uniform(.14, .30)), rot=[r(j(25), 1), r(j(20), 1), r(j(18), 1)], lopsided=True)
            if i % 3:
                g = rnd.uniform(.12, .24)
                k.block("drop%d" % i, "foam", last, list(tip + V3(j(1.2), rnd.uniform(-3.4, .8), rnd.uniform(.6, 3.4))), (g, g, g), rot=[r(j(45), 1), r(j(45), 1), 0], lopsided=True)
            i += 1
    # what it stands in
    k.slices("pool", "deepwater", "sway_pool", [(3.6, 0, -2.5, 8.0, 5.0), (2.2, 0, -1, 12.0, 8.4), (.9, 0, 0, 15.2, 10.8), (0, 0, 0, 16.4, 11.8)], c=4.0)
    n = 16
    for i in range(n):                                                 # tongues of it, running out over the floor and falling back
        a = math.tau * (i + .5) / n
        s, c = math.sin(a), math.cos(a)
        q = "f" if c > .72 else "b" if c < -.72 else "l" if s > 0 else "r"
        L = rnd.uniform(3.4, 6.6) * (1.3 if q == "f" else 1)
        x0, z0 = s * 12.8, c * 8.2
        k.tube("tongue%d" % i, "deepwater", "sway_swell" + q, [[x0, .7, z0, 3.2, .8], [x0 + s * L * .6, .55, z0 + c * L * .6, 2.8, .55], [x0 + s * L * 1.1, .25, z0 + c * L * 1.1, 1.9, .3], [x0 + s * L * 1.4, .1, z0 + c * L * 1.4, .6, .12]], lopsided=True)
        for m in range(2):
            b = a + (m - .5) * .19 + j(.04)
            e = L * rnd.uniform(.95, 1.25)
            g = rnd.uniform(.25, .5)
            k.block("lap%d_%d" % (i, m), "foam", "sway_swell" + q, [math.sin(b) * (12.8 + e), .35, math.cos(b) * (8.2 + e)], (g * 1.1, g * .4, g * .6), rot=[0, r(math.degrees(b) + j(25), 1), 0], lopsided=True)
    # when it sleeps it is only water on the floor: a still skin, and the dark under it
    for n, m, y, hh, rx, rz in (("skin_dark", "deepwater", -.1, .35, 26, 18), ("skin", "water", .9, 1.0, 27, 19)):
        k.slices(n, m, "sway_skin", [(y + hh, 1, 2, rx * .92, rz * .90), (y + hh * .4, 1, 2, rx, rz), (y - hh, 1, 2, rx * 1.03, rz * 1.04)], c=9.0, lopsided=True)
    for i in range(9):
        a = math.tau * (i + j(.3)) / 9
        s, c, L = math.sin(a), math.cos(a), rnd.uniform(3, 7)
        k.tube("skin_lobe%d" % i, "deepwater", "sway_skin", [[1 + s * 21, .5, 2 + c * 14, 6.0, .7], [1 + s * (25 + L * .6), .5, 2 + c * (17 + L * .6), 4.6, .6], [1 + s * (27 + L), .2, 2 + c * (19 + L), 1.6, .25]], lopsided=True)
    for i, (run, q, x, L, dx, dz) in enumerate((("a_l", 6, 6.6, 6, 2.2, -1.8), ("a_r", 5, -8.4, 5, -2.8, -1.6))):      # drift that is not kept, only carried
        p = line_at(x, RUNS[run][1])[q]
        k.tube("drift%d" % i, "wood", "sway_%s%d" % (run, HOLDS[q]), [list(p + [0, -.5, -1]) + [.36, .3], list(p + [dx * .5, L * .55, dz * .7]) + [.28, .22], list(p + [dx * 1.1, L, dz * 1.2]) + [.08, .08]], lopsided=True)
    # the arm, and what has hold of the oar
    A = [np.array(p) for p in ARM]
    for n, m, g in (("arm", "deepwater", 0), ("armsheet", "water", .45)):
        k.tube(n, m, None, [list(p) + [w + g, w * .9 + g] for p, w in zip(A, (3.4, 2.9, 2.3, 1.8, 1.4, 1.1))], bones=["sway_arm%d" % min(q, 4) for q in range(6)], up=[0, 1, -.3], lopsided=True, smooth=2, loose=[0, .25])
    for q in range(2):                                                 # no hand: the water winds itself about the wood
        pts = []
        for m in range(9):
            a = math.tau * (m / 8 * 1.35 + q * .5) + 1.0
            t = m / 8
            pts.append(list(A[-1] + [math.sin(a) * 1.1, (4.6 if q else -4.8) * t + (0.3 if q else -.3), math.cos(a) * 1.1]) + [lerp(.95, .2, t), lerp(.8, .15, t)])
        k.tube("armcoil%d" % q, "deepwater", "sway_arm4", pts, lopsided=True, loose=[0, .2])
    for q, (dx, dy, dz) in enumerate(((-1.7, 1.2, .8), (1.2, -1.4, 1.5), (.4, 2.6, -1.4))):
        k.block("armdrop%d" % q, "foam", "sway_arm4", list(A[-1] + [dx, dy, dz]), (.42, .3, .4), rot=[r(j(30), 1), r(j(40), 1), r(j(30), 1)], lopsided=True)


def _line(k):
    """The foam that runs out over the floor before the blow and lies down where it will land: five pieces, under the floor else."""
    rnd = random.Random(23)
    j = lambda q: rnd.uniform(-q, q)                                   # noqa: E731
    for i in range(5):
        b, at = "sway_line%d" % i, V3(0, -6, 8)
        k.bone(b, at, "body")
        bow = lambda x: -x * x / 100                                   # it is a piece of a ring round him; noqa: E731
        x = -7.2
        n = 0
        while x < 7.2:                                                 # torn: splinters of every length, and gaps
            L = rnd.uniform(.5, 1.5)
            k.block("line%d_%d" % (i, n), "foam", b, list(at + V3(x + L, .15, bow(x) + j(.7))), (L, rnd.uniform(.16, .34), rnd.uniform(.22, .5)), rot=[0, r(j(16) + 1.15 * (x + L), 1), 0], lopsided=True)
            x += 2 * L + rnd.uniform(-.1, .8)
            n += 1
        for m in range(6):                                             # and it has left shreds behind it on its way, fewer the farther back
            x, back, g = rnd.uniform(-7, 7), 1.2 + 9 * rnd.random() ** 1.7, rnd.uniform(.2, .5)
            k.block("lineshred%d_%d" % (i, m), "foam", b, list(at + V3(x, .1, bow(x) - back)), (g * 1.7, .12, g * .7), rot=[0, r(j(50), 1), 0], lopsided=True)
        x, L = j(5), rnd.uniform(5, 8)
        k.tube("linethread%d" % i, "foam", b, [list(at + V3(x + j(1.6), .1, bow(x) - L)) + [.07, .08], list(at + V3(x + j(.9), .12, bow(x) - L * .5)) + [.16, .1], list(at + V3(x, .14, bow(x))) + [.24, .14]], up=[0, 1, 0], lopsided=True)


# (which way from him, how far): where the crest comes down, and where the two arms of it sweep
AHEAD = ((-31, 46), (-15.5, 51.5), (0, 52.5), (15.5, 51.5), (31, 46))
ASIDE = ((-76, 45), (-52, 50), None, (52, 50), (76, 45))


def runs_out(clip, places, when):
    """Puts the line into a clip that is written already. when: (t, how far out 0..1, how deep under the floor 0..1). Nothing else moves by it."""
    ks = clip["keys"]
    names = ["sway_line%d" % i for i in range(5)]

    def way(t):
        out, deep = (float(np.interp(t, [w[0] for w in when], [w[c] for w in when])) for c in (1, 2))
        pose = {}
        for n, q in zip(names, places):
            if q:
                a, d = math.radians(q[0]), 13 + (q[1] - 13) * out
                pose[n] = [0, r(q[0], 1), 0, r(math.sin(a) * d, 1), r(6.4 * (1 - deep), 1), r(math.cos(a) * d - 8, 1)]
        return pose
    for t in [w[0] for w in when]:
        if all(abs(q["t"] - t) > 1e-3 for q in ks):
            i = max(n for n, q in enumerate(ks) if q["t"] < t)
            a, b = ks[i], ks[i + 1]
            u = (t - a["t"]) / (b["t"] - a["t"])
            ks.insert(i + 1, {"t": t, "pose": {n: [r(x + (y - x) * u, 2) for x, y in zip(v, b["pose"][n])] for n, v in a["pose"].items()}})
    for q in ks:
        q["pose"].update(way(q["t"]))


def _kept(k):
    put = lambda n: [KEPT[n][1][q] for q in range(3)]                  # noqa: E731
    # the oar: a ship's, its blade split
    x, y, z = ARM[-1]
    k.tube("oar_shaft", "wood", "oar", [[x, y - 8.5, z, .55, .55], [x, y - 5, z, .5, .5], [x, y + 8, z, .62, .62], [x, y + 15.5, z, .55, .45]], lopsided=True)
    k.slices("oar_blade", "wood", "oar", [(y + 25.0, x - .5, z, 1.2, .24), (y + 23.4, x, z, 2.1, .34), (y + 18.0, x, z, 1.9, .42), (y + 15.0, x, z, .7, .5)], lopsided=True)
    k.block("oar_split", "wood_deep", "oar", [x + .7, y + 22.6, z], (.16, 2.6, .46), lopsided=True)
    k.slices("oar_iron", "iron", "oar", [(y + 15.4, x, z, .95, .7), (y + 14.2, x, z, .8, .75)], c=.2, lopsided=True)
    k.tube("oar_weed", "weed", "oar", [[x - .6, y + 16.5, z - .7, .8, .2], [x - 1.8, y + 13, z - 1.2, .8, .2], [x - 2.0, y + 9.5, z - 1.0, .3, .1]], lopsided=True, two_sided=True, loose=[0, .8])
    # the lantern, and the lesser lamp: still burning, nobody knows on what
    x, y, z = put("lantern")
    b = "sway_lantern"
    k.slices("lantern_light", "drowned", b, [(y + 1.5, x, z, .7, .7), (y + .3, x, z, 1.05, 1.05), (y - 1.4, x, z, .8, .8)], c=.3, lopsided=True)
    k.slices("lantern_cap", "iron", b, [(y + 3.4, x, z, .3, .3), (y + 2.6, x, z, 1.0, 1.0), (y + 1.7, x, z, 1.7, 1.7), (y + 1.4, x, z, 1.7, 1.7)], c=.4, lopsided=True)
    k.slices("lantern_foot", "iron", b, [(y - 1.5, x, z, 1.5, 1.5), (y - 2.3, x, z, 1.7, 1.7)], c=.4, lopsided=True)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        k.tube("lantern_bar%d" % i, "iron", b, [[x + math.sin(a) * 1.75, y + 1.6, z + math.cos(a) * 1.75, .16, .16], [x + math.sin(a) * 1.75, y - 1.7, z + math.cos(a) * 1.75, .16, .16]], lopsided=True)
    k.tube("lantern_chain", "iron", b, [[x, y + 3.2, z, .22, .22], [x - .5, y + 4.4, z - .4, .2, .2], [x - 1.4, y + 5.2, z - 1.2, .18, .18]], lopsided=True)
    x, y, z = put("lamp")
    b = "sway_lamp"
    k.slices("lamp_light", "drowned", b, [(y + 1.2, x, z, .55, .55), (y + .2, x, z, 1.0, 1.0), (y - .9, x, z, .7, .7)], c=.35, lopsided=True)
    k.slices("lamp_cap", "bronze", b, [(y + 2.3, x, z, .25, .25), (y + 1.7, x, z, 1.15, 1.15), (y + 1.1, x, z, 1.3, 1.3)], c=.45, lopsided=True)
    k.slices("lamp_foot", "bronze", b, [(y - .9, x, z, 1.1, 1.1), (y - 1.7, x, z, .7, .7)], c=.3, lopsided=True)
    k.tube("lamp_hoop", "bronze", b, [[x - 1.3, y + 1.2, z, .14, .14], [x - 1.35, y - 1.2, z, .14, .14]], lopsided=True)
    k.tube("lamp_cord", "weed", b, [[x, y + 2.2, z, .2, .2], [x + .5, y + 3.6, z - .5, .18, .18], [x + 1.5, y + 4.0, z - 1.4, .14, .14]], lopsided=True)
    # the plank: part of a ship's name, or of a man's
    x, y, z = put("plank")
    b = "sway_plank"
    k.along("plank", "board", b, [(z - .4, x, y, 7.2, 1.7), (z + .4, x, y, 7.0, 1.65)], lopsided=True)
    k.block("plank_end", "board", b, [x + 7.4, y - .5, z], (1.0, .8, .32), lopsided=True)
    k.block("plank_end2", "board", b, [x - 7.5, y + .6, z], (.8, .55, .32), lopsided=True)
    for i, (dx, dy) in enumerate(((-6.2, 1.0), (-6.0, -1.0), (6.1, .9))):
        k.block("plank_nail%d" % i, "iron", b, [x + dx, y + dy, z + .5], (.22, .22, .2), lopsided=True)
    strokes = ((-5.0, 0, .22, 1.0), (-4.2, .5, .6, .2), (-2.9, 0, .22, .95), (-2.2, -.8, .5, .2), (-1.0, .1, .22, .9), (-.2, .1, .22, .5), (.9, 0, .22, 1.0), (1.6, .75, .5, .2), (1.7, -.1, .4, .18), (3.3, -.2, .22, .75), (4.7, .1, .22, .9), (5.2, -.75, .35, .2))
    for dx, dy, w, h in strokes:
        k.tint("ink", .85, ["plank"], n=[0, 0, 1], nmin=.6, x=[r(x + dx - w), r(x + dx + w)], y=[r(y + dy - h), r(y + dy + h)])
    k.tint("board", .95, ["plank"], n=[0, 0, 1], nmin=.6, spots={"scale": 1.1, "min": .56, "seed": 5, "stretch": [.5, 1, 1]})      # and the water has read it too often
    k.tint("board_deep", .7, ["plank*"], spots={"scale": .8, "min": .55, "seed": 9, "stretch": [.2, 1, 1]})
    k.tint("weed", .8, ["plank*"], spots={"scale": 1.3, "min": .68, "seed": 19})
    # the bell of a small boat
    x, y, z = put("bell")
    b, R = "kept_bell", 2.7
    k.slices("bell", "bronze", b, [(y + 3.0, x, z, R * .40, R * .40), (y + 2.4, x, z, R * .66, R * .66), (y - .2, x, z, R * .76, R * .76), (y - 1.8, x, z, R * .92, R * .92), (y - 2.6, x, z, R * 1.14, R * 1.14), (y - 3.0, x, z, R * 1.16, R * 1.16)], c=R * .34, two_sided=True, caps=[True, False], lopsided=True)
    k.slices("bell_band", "bronze", b, [(y - 1.3, x, z, R * .93, R * .93), (y - 1.8, x, z, R * .97, R * .97)], c=R * .3, lopsided=True)
    k.tube("bell_loop", "iron", b, [[x - .9, y + 2.8, z, .28, .28], [x - .7, y + 4.1, z, .28, .28], [x + .7, y + 4.1, z, .28, .28], [x + .9, y + 2.8, z, .28, .28]], lopsided=True)
    k.tube("bell_tongue", "iron", b, [[x, y + 1.5, z, .25, .25], [x, y - 2.0, z, .3, .3], [x, y - 3.7, z, .6, .6]], lopsided=True)
    k.tint("verdigris", .85, ["bell", "bell_band"], spots={"scale": 1.0, "min": .58, "seed": 21, "stretch": [1, .4, 1]})
    k.tint("bronze_deep", .7, ["bell", "lamp_*"], spots={"scale": .8, "min": .60, "seed": 3})
    # a shoe, for a left foot
    x, y, z = put("shoe")
    b = "kept_shoe"
    k.along("shoe_sole", "wood_deep", b, [(z - 2.6, x, y - 1.1, .85, .28), (z - .4, x + .1, y - 1.1, .75, .25), (z + 1.4, x + .15, y - 1.1, 1.1, .25), (z + 2.9, x, y - 1.0, .6, .22)], lopsided=True)
    k.along("shoe_upper", "leather", b, [(z - 2.6, x, y + .3, .72, 1.3), (z - 1.2, x, y + .2, .85, 1.3), (z - .2, x + .1, y - .25, .85, .85), (z + 1.4, x + .15, y - .4, 1.0, .6), (z + 2.8, x, y - .6, .5, .35)], c=.25, lopsided=True)
    k.block("shoe_mouth", "wood_deep", b, [x, y + 1.42, z - 1.9], (.52, .16, .62), lopsided=True)
    k.block("shoe_heel", "wood_deep", b, [x, y - 1.6, z - 2.1], (.75, .4, .55), lopsided=True)
    k.block("shoe_buckle", "bronze", b, [x + .1, y + .55, z + .35], (.5, .2, .32), rot=[34, 0, 0], lopsided=True)
    # and a doll
    x, y, z = put("doll")
    b = "sway_doll"
    k.block("doll_head", "rag", b, [x, y + 2.6, z], (.95, .95, .85), c=.35, lopsided=True)
    k.block("doll_eye", "ink", b, [x - .4, y + 2.75, z + .85], (.22, .22, .1), lopsided=True)
    k.slices("doll_hair", "weed", b, [(y + 3.8, x, z - .1, .7, .7), (y + 3.0, x, z - .25, 1.1, .85), (y + 1.3, x, z - .75, .95, .25)], two_sided=True, lopsided=True)
    k.slices("doll_dress", "dress", b, [(y + 1.7, x, z, .6, .45), (y + .8, x, z, .8, .6), (y - 1.6, x, z, 1.5, 1.0)], c=.2, lopsided=True)
    for i, sg in enumerate((1, -1)):
        k.tube("doll_arm%d" % i, "rag", b, [[x + sg * .6, y + 1.4, z, .3, .3], [x + sg * 1.8, y + .5 + i * .6, z + .2, .28, .28], [x + sg * 2.5, y - .4 + i * 1.5, z + .3, .2, .2]], lopsided=True)
        k.tube("doll_leg%d" % i, "rag", b, [[x + sg * .55, y - 1.4, z, .32, .32], [x + sg * .7, y - 2.9, z + .1, .3, .3], [x + sg * .8, y - 4.0 - i * .5, z + .4, .3, .34]], lopsided=True)
    k.tint("mud", .7, ["doll_*", "shoe_*"], spots={"scale": .9, "min": .56, "seed": 8})


def boss_flood_spirit():
    k = Kit("boss_flood_spirit", "The spirit of the flood: a wave that stood up in a drowned hall and never fell. It keeps what it took: a shoe, a bell, an oar, a doll, a plank with a name that nobody can read any more, two lamps that still burn. When it rises, look at the things in it. If they rise with it, it will fall on you.", .4)
    for m, kd in (("deepwater", "chitin"), ("water", "water"), ("rim", "water"), ("depth", "matte"), ("depth_run", "matte"), ("foam", "matte"), ("wood", "matte"), ("wood_deep", "matte"), ("board", "matte"), ("iron", "metal"), ("bronze", "metal"), ("weed", "hair"), ("reed", "matte"), ("leather", "leather"), ("rag", "cloth"), ("dress", "cloth"), ("ink", "matte"), ("drowned", "glow")):
        k.mat(m, kd)
    k.mat("drowned", "glow", grain=.1, top=0, under=0, edge=0)
    k.finish["deepwater"] = {"grain": .05, "streak": 9, "top": .10, "under": .20, "edge": -.22}      # less than nothing off its edges: a light line runs down every one
    k.finish["water"] = k.finish["rim"] = {"grain": .04, "streak": 12, "top": .12, "under": .16, "edge": -.42}
    k.finish["depth"] = k.finish["depth_run"] = {"grain": .05, "streak": 9, "top": .04, "under": .16, "edge": 0}
    k.finish["foam"] = {"grain": .06, "streak": 1, "top": .04, "under": .22, "edge": 0}
    k.colors.update({"deepwater": "#0f2127", "depth": "#0d1d23", "depth_run": "#1b3940", "deep": "#0a161a", "light": "#1f3e45", "rim": "#335a5e", "silt": "#3d3c2b", "water": "#142b32", "foam": "#c9d6d4", "foam_deep": "#8fa3a3", "wood": "#5d4a34", "wood_deep": "#33271b", "board": "#7b6a4e", "board_deep": "#4c3f2d", "iron": "#4b4741",
                     "bronze": "#6c5631", "bronze_deep": "#45341d", "verdigris": "#4b6455", "weed": "#39461f", "reed": "#7c7142", "leather": "#573324", "rag": "#a99c7e", "dress": "#66352c", "mud": "#2f2b1d", "ink": "#1c1813", "drowned": "#dbe59a"})
    W = Water(k)
    _wave(k, W)
    _line(k)
    _kept(k)
    ST, SH = ["wave*", "armcoil*"], ["sheet*"]
    LOW = ["pool", "tongue*", "arm", "armsheet", "skin*"]
    run = {"scale": 1.0, "stretch": [1.5, .045, .06]}                     # threads, and they run with the water
    k.tint("deep", .80, ST, spots=dict(run, min=.52, seed=13))
    k.tint("light", .55, ST + SH, spots=dict(run, min=.70, seed=3))
    k.tint("deep", .75, ["lining*", "vein*"], spots=dict(run, min=.54, seed=15))
    k.tint("light", .50, ["lining*", "vein*"], spots=dict(run, min=.74, seed=17))
    k.tint("silt", .55, ["lining*", "vein*"], spots=dict(run, min=.83, seed=19))
    k.tint("deep", .55, SH, spots=dict(run, min=.62, seed=33))
    k.tint("silt", .70, ST + SH, spots=dict(run, min=.80, seed=29))
    k.tint("silt", .60, LOW, spots={"scale": 1.0, "stretch": [.05, 1, 1.5], "min": .80, "seed": 57})
    k.tint("light", .45, LOW, spots={"scale": 1.0, "stretch": [.06, 1, 1.4], "min": .74, "seed": 59})
    k.tint("deep", .70, ST + SH, n=[0, -.15, 1], nmin=.35, y=[-9, 27], soft=7)                             # the hollow is dark, and the lip over it lets the light through
    k.tint("rim", .62, SH, y=[28, 70], soft=14)
    k.tint("rim", .70, SH, z=[12, 70], soft=9)
    k.tint("foam", .75, SH, y=[29, 70], soft=7, spots=dict(run, stretch=[1.9, .10, .12], min=.80, seed=81))      # lacing
    k.tint("foam_deep", .60, SH, y=[8, 70], soft=10, spots=dict(run, stretch=[1.9, .07, .1], min=.83, seed=85))
    k.tint("foam_deep", .55, ["foam*", "line*", "lap*", "drop*", "drip*", "armdrop*"], spots={"scale": .8, "min": .56, "seed": 5})
    k.tint("wood_deep", .7, ["oar_*", "drift*"], spots={"scale": .9, "min": .55, "seed": 4, "stretch": [1, .25, 1]})
    k.coats = {"flood": {}}
    k.look = {"rim": .35, "glow_energy": 1.6}
    k.extra.update(grand=True, stature={"height": 2.5, "radius": .78, "length": 2.0, "clear": 0.0})
    k.life = {"body": "body", "head": "head", "look": [["head", .35, .3, 0]], "points": {"head": {"bone": "head", "at": [0, 26, 5]}, "weapon_r": {"bone": "oar", "at": [r(ARM[-1][0]), r(ARM[-1][1] + 20), r(ARM[-1][2])]}}}
    leaves(k, ["bell", "bell_*"], "kept_bell", KEPT["bell"][1])
    _flood_clips(k, W)
    return k


def _flood_clips(k, W):
    on = lambda x, z, y, *rot: ((x, y, z), rot)                        # noqa: E731
    S = W.state
    stand = S()
    # ---- as it stands: a breath goes up through it, one run of the water after the other, and what it keeps wanders
    pose = W.pose(stand)
    osc = []
    for n, lag in (("c", 0), ("d_l", .04), ("d_r", .06), ("a_l", .08), ("a_r", .11), ("b_l", .16), ("b_r", .20)):
        osc += [{"bone": "sway_%s%d" % (n, i), "ch": "rx", "amp": r(1.4 + .35 * i, 2), "at": r(lag + .12 * i, 3)} for i in range(1, J)]
        osc += [{"bone": "sway_%s1" % n, "ch": "y", "amp": .7, "at": r(lag + .25, 3)}]
    for i, (n, _) in enumerate(KEPT.items()):
        osc += [{"bone": BONE[n], "ch": "y", "amp": .9 if i > 1 else .5, "at": r(.17 * i, 2)}, {"bone": BONE[n], "ch": "x", "amp": .8 if i > 1 else .4, "at": r(.29 * i + .1, 2)}, {"bone": BONE[n], "ch": "rz", "amp": 9 if i > 1 else 5, "at": r(.23 * i, 2)}, {"bone": BONE[n], "ch": "ry", "amp": 13 if i > 1 else 8, "at": r(.31 * i, 2)}]
    osc += [{"bone": "sway_arm%d" % i, "ch": "rz", "amp": 3, "at": r(.1 * i, 2)} for i in range(5)] + [{"bone": "sway_swell" + n, "ch": "xz"[n in "fb"], "amp": .9, "k": 2, "at": r(.2 * i, 2)} for i, n in enumerate("fbrl")]
    k.loop("stand", pose, osc, 5.6)
    # ---- it goes by rolling over and drawing itself up again
    def roller(ph, x, high, f):
        """One run of the water on its way: leaning, falling over, gathered low, drawn up."""
        shapes = (((1, -4), (12, -6), (24, -5), (34, 1), (38, 9), (34, 15)), ((1, -6), (12, -5), (23, 0), (30, 8), (30, 17), (23, 20)), ((1, -5), (9, -6), (17, -3), (22, 5), (19, 13), (12, 16)), ((1, -3), (10, -7), (21, -8), (29, -4), (32, 3), (28, 8)))
        q = (ph % 1) * 4
        i = int(q)
        w = pm.smooth(q - i)
        out = []
        over = (0, 1.6, 3.6, 4.4, 2.0, -3.6)                           # it leans over its right while it goes, too
        for (y0, z0), (y1, z1), m in zip(shapes[i], shapes[(i + 1) % 4], range(6)):
            y, z = y0 + (y1 - y0) * w, z0 + (z1 - z0) * w
            out.append((x + over[m] * (.4 + .6 * high), 1 + (y - 1) * high * f, z * (.45 + .55 * high) + .012 * x * x))
        return out
    for name, cyc, stride, f, n in (("walk", 1.9, 1.5, 1.0, 8), ("run", 1.15, 2.6, .92, 8)):
        ms = []
        for i in range(n + 1):
            p = i / n
            go = {m: roller(p - lag, LINES[m[0]][0] * (-1 if m[-1] == "r" else 1), {"c": 1.0, "a_l": .92, "b_l": .68, "a_r": .74, "b_r": .42}[m], f) for m, lag in (("c", 0), ("a_l", .06), ("a_r", .09), ("b_l", .15), ("b_r", .18))}
            c = go["c"]
            reach = math.sin(math.tau * p)
            ms.append((p, S(c=c, a=go["a_l"], b=go["b_l"], ar=go["a_r"], br=go["b_r"], swell=(1 + .10 * reach, 0),
                            arm=((-11, 15, 1), (-15, 17 + reach, 0), (-18, 16 + 2 * reach, 1), (-20, 13 + 2 * reach, 3), (-20.5, 11 + 2 * reach, 5 - 2 * reach)), oar=((-.10, .80, -.58), (0, .58, .8)))))
        W.keys(name, ms, cyc, once=False)
        k.clips[name]["stride"] = stride
    s0, end = (0, stand), (1, stand)
    # ---- PARRY: it draws itself up as high as it goes and hangs there; and all it keeps goes up with it, under the crest
    up_ = dict(plank=on(1.0, .5, 35, 0, 0, 14), bell=on(-3.6, 1.5, 28.5, 14, 0, -20), shoe=on(2.6, 2, 27.5, 60, 40, 10), doll=on(7.4, 2.5, 30, 0, -20, 34))
    tall_c = ((0, 1, -5), (0, 14, -10), (0, 30, -13), (0, 41, -10), (0, 48.5, -2), (0, 49, 7), (0, 44, 14))
    tall_a = ((6.5, 1, -3), (7.4, 13, -7), (7.6, 27, -10), (7.4, 38, -8), (6.8, 46, -1), (6.4, 47.5, 7), (6.0, 43, 14))
    tall_b = ((10.5, 1, 0), (12.0, 10, -3), (12.4, 21, -5), (12.0, 30, -4), (11.2, 38, 1), (10.4, 40, 8), (9.6, 36, 14))
    arm_up = ((-11, 20, -2), (-15.8, 23.6, -3), (-19.5, 26, -2), (-20.8, 29.4, 0), (-20, 32, 2))      # (no higher: from chest to chest under a low roof the oar left the picture)
    high = S(c=tall_c, a=tall_a, b=tall_b, lean=1.0, arm=arm_up, oar=((-.22, .96, -.16), (0, .16, .98)), face=((1.4, 42, 6), (8, 0, 0)), kept=up_, swell=(.82, 0))
    lift1 = lambda q, d: [(x, y + d * min(1, i / 3), z - d * .5 * min(1, i / 4)) for i, (x, y, z) in enumerate(q)]      # noqa: E731
    high1 = S(c=lift1(tall_c, 1.6), a=lift1(tall_a, 1.5), b=lift1(tall_b, 1.2), lean=1.0, arm=lift1(arm_up, 1), oar=((-.20, .95, -.24), (0, .24, .97)), face=((1.4, 43, 5), (10, 0, 0)), kept=up_, swell=(.80, 0))
    W.keys("rear", [s0, (.56, high), (.82, high), (1, high1)], 1.2)
    down1 = S(lean=.7, c=((0, 1, -5), (0, 13, -6), (0, 27, -2), (0, 39, 8), (0, 42, 20), (0, 36, 28)), a=((7, 1, -3), (7.4, 13, -4), (7.6, 26, 0), (7.4, 37, 9), (7, 39, 20), (6.4, 33, 27)), b=((11, 1, 0), (12, 11, 1), (12, 21, 5), (11.4, 28, 12), (10.6, 28, 20), (9.6, 22, 25)),
              arm=((-12, 24, 6), (-15, 29, 12), (-16, 31, 17), (-15.5, 31, 21), (-15, 30, 24)), oar=((.2, .5, .84), (.2, -.84, .5)), face=((0, 30, 12), (30, 0, 0)))
    crash = S(flat=.7, c=((0, 1, -4), (0, 10, -3), (0, 18, 3), (0, 21, 13), (0, 17, 25), (0, 8, 35)), a=((7, 1, -2), (8, 9, -1), (8.8, 17, 5), (9.6, 19, 14), (10, 15, 25), (10, 7, 33)), b=((12, 1, 1), (14, 7, 4), (15.6, 12, 10), (16.4, 13, 17), (16.6, 9, 24), (16.4, 4, 29)),
              arm=((-13, 12, 8), (-17, 14, 14), (-18, 13, 20), (-17.5, 10, 25), (-16.5, 8, 28)), oar=((.1, -.05, 1), (.3, .95, 0)), face=((0, 12, 20), (40, 0, 0)), swell=(1.25, 0),
              kept=dict(lantern=on(4.6, 24.5, 9, 60, 20, 10), lamp=on(-4.2, 25.5, 8, 50, -10, -20), plank=on(1, 13, 10, -60, 10, -10), bell=on(-5, 17, 8, 70, 0, 20), shoe=on(5, 15, 6, 0, 70, 0), doll=on(9, 15, 8, 60, 0, 40)))
    spent = S(flat=1, c=((0, 1, -4), (0, 7, -3), (0, 11, 3), (0, 12, 13), (0, 8, 25), (0, 2.5, 34)), a=((7, 1, -2), (8, 7, -1), (9, 11, 5), (10, 11, 14), (11, 7, 24), (11, 2.5, 31)), b=((12, 1, 1), (14, 6, 4), (16, 9, 10), (17, 9, 17), (18, 6, 24), (18, 2.4, 28)),
              arm=((-13, 9, 8), (-17, 11, 14), (-18, 10, 20), (-17.5, 8, 25), (-16.5, 6, 28)), oar=((.1, -.03, 1), (.3, .95, 0)), face=((0, 9, 18), (30, 0, 0)), swell=(1.4, 0),
              kept=dict(lantern=on(5, 19, 15.5, 60, 20, 10), lamp=on(-5, 21, 15, 50, -10, -20), plank=on(1, 13, 16.5, -70, 10, -10), bell=on(-6, 14, 16, 70, 0, 20), shoe=on(5, 10, 15, 0, 70, 0), doll=on(9, 11, 15, 60, 0, 40)))
    low = S(lean=.5, flat=.4, c=((0, 1, -4), (0, 8, -7), (0, 15, -7), (0, 21, -2), (0, 22, 5), (0, 17, 10)), a=((7, 1, -2), (8, 8, -4), (8.6, 14, -4), (8.8, 19, 1), (8.6, 20, 7), (8, 15, 12)), b=((12, 1, 2), (13, 7, 2), (13.4, 12, 3), (13.4, 15, 7), (13, 15, 12), (12, 11, 15)), face=((0, 14, 5), (10, 0, 0)), swell=(1.12, 0),
            kept=dict(plank=on(0, 3, 9, 0, 0, -8), bell=on(-3, 6, 7, 10, 0, 20), shoe=on(5, 8, 6, 20, 50, 0), doll=on(8, 6, 9, 20, 0, 140)))
    W.keys("strike", [(0, high1), (.26, down1), (LAND, crash), (.72, spent), (.86, low), end], .62)
    # ---- NO PARRY: it lets go of its height; the middle sinks down and two arms of the wave stand out, far, to either side
    wide_c = ((0, 1, -6), (1, 9, -9), (4, 17, -10), (9, 22, -8), (14, 23.5, -4), (18, 20.5, 0))
    wide_d = ((4, 1, -5), (6.5, 11, -8), (12, 20, -8), (20, 24, -4), (26, 23, 1), (30, 18.5, 5))
    wide_a = ((6, 1, -4), (11, 11, -6), (19, 18, -5), (28, 21, 0), (34.5, 19, 5), (37.5, 13, 9))
    wide_b = ((9.5, 1, 1), (14, 7, -1), (22, 11, 0), (30, 12, 5), (35, 9, 10), (37, 5, 13))
    arm_out = ((-12, 9, -3), (-19, 14, 3), (-25, 16, 6), (-29, 16, 7), (-32, 15.5, 8))
    wk = dict(plank=on(0, 3, 9.5, 0, 0, -6), bell=on(-6.5, 5, 7.5, 8, 0, 24), shoe=on(5.5, 8, 6, 20, 80, 0), doll=on(9.5, 5, 9, 10, 0, 100))
    wide = S(flat=1, c=wide_c, d=wide_d, a=wide_a, b=wide_b, arm=arm_out, oar=((-.97, .10, .20), (.1, 1, 0)), face=((0, 13, 5.5), (-8, 0, 0)), kept=wk, swell=(1.18, 0))
    draw = lambda q, x, y: [(a + x * i / 5, max(1, b + y * i / 5), c - 1.2 * i / 5) for i, (a, b, c) in enumerate(q)]      # noqa: E731
    wide1 = S(flat=1, c=draw(wide_c, 1.5, 0), d=draw(wide_d, 2.4, .6), a=draw(wide_a, 2.0, 1.2), b=draw(wide_b, 1.6, .8), arm=[(x - 1, y, z - 1) for x, y, z in arm_out], oar=((-.97, .12, .10), (.1, 1, 0)), face=((0, 12, 5), (-8, 0, 0)), kept=wk, swell=(1.22, 0))
    gather = S(flat=.6, c=((0, 1, -4), (0, 11, -8), (0, 21, -8), (0, 28, -3), (0, 29, 5), (0, 24, 10)), a=((7, 1, -3), (11, 11, -6), (16, 20, -6), (21, 25, -1), (24, 24, 5), (25, 18, 9)), b=((11.5, 1, 1), (15, 9, 0), (20, 15, 1), (24, 18, 5), (26, 16, 10), (26, 11, 13)), arm=((-15, 15, 3), (-20, 17, 4), (-24, 17, 6), (-26, 15, 8), (-28, 14, 9)), oar=((-.72, .69, 0), (0, 0, 1)), face=((0, 20, 5), (0, 0, 0)))
    W.keys("rear2", [s0, (.28, gather), (.56, wide), (.82, wide), (1, wide1)], 1.15)
    flat = S(flat=1, c=((0, 1, -6), (0, 5, -7), (0, 5.5, 0), (0, 4, 8), (0, 1, 14), (0, -4, 18)), a=((7, 1, -3), (15, 6, -1), (25, 9, 3), (35, 10, 9), (42, 8, 15), (45, 4, 20)), b=((9, 1, 1), (15, 4, 6), (23, 7, 13), (30, 8, 21), (34, 6.5, 28), (35, 3, 32)), d=((4, 1, -5), (10, 8, -5), (19, 12, -3), (28, 13, 1), (36, 11, 6), (41, 6, 11)),
             arm=((-15, 8, 6), (-21, 10, 12), (-25, 10, 17), (-28, 9, 21), (-30, 8.5, 24)), oar=((-.62, -.02, .78), (0, 1, 0)), face=((0, 9, 9), (10, 0, 0)), swell=(1.5, 0),
             kept=dict(lantern=on(5, 19, 12, 50, 20, 10), lamp=on(-5, 20, 11.5, 40, -10, -20), plank=on(0, 14, 14, -70, 0, -8), bell=on(-9, 12, 13, 70, 0, 30), shoe=on(9, 12, 12, 0, 80, 0), doll=on(14, 8, 12.5, 80, 0, 60)))
    flat2 = S(flat=1, c=((0, 1, -6), (0, 4, -7), (0, 4.5, 0), (0, 3, 8), (0, 0, 14), (0, -5, 18)), a=((7, 1, -3), (14, 5, 1), (23, 7, 6), (32, 7, 12), (39, 5, 18), (42, 2.4, 22)), b=((9, 1, 1), (15, 4, 6), (22, 6, 12), (28, 6, 20), (31, 4.5, 27), (31, 2.2, 31)), d=((4, 1, -5), (10, 6, -4), (18, 8, 0), (26, 8, 5), (33, 6, 10), (37, 2.6, 15)),
              arm=((-15, 7, 6), (-20, 8, 12), (-23, 8, 18), (-24, 7, 23), (-24, 6.5, 26)), oar=((-.40, -.02, .92), (0, 1, 0)), face=((0, 7, 12), (10, 0, 0)), swell=(1.6, 0), kept=dict(lantern=on(5, 15, 10.5, 50, 20, 10), lamp=on(-5, 16, 10, 40, -10, -20), plank=on(0, 9, 11.5, -70, 0, -8), bell=on(-8, 9, 11, 70, 0, 30), shoe=on(8, 9, 10, 0, 80, 0), doll=on(13, 5, 10, 80, 0, 60)))
    W.keys("strike2", [(0, wide1), (LAND, flat), (.72, flat2), (.87, low), end], .72)
    # ---- the false one: it rises as before. But what it keeps does not come: it goes down, and lies in a heap at the foot
    heap = dict(plank=on(-1.5, 11, 4.0, -58, 14, -5), bell=on(-7.5, 8.5, 5.4, 0, 0, 72), shoe=on(5.2, 10.5, 4.2, 10, 60, 0), doll=on(9, 8, 4.8, -80, 30, 0), lantern=on(3.8, 7, 7.4, 0, 14, 34), lamp=on(-3.6, 7.2, 7.8, 0, -10, -30))
    # and one sees it in its outline: only the middle stands up; the water at its sides is falling away from it already
    away_a = ((6.5, 1, -3), (9.5, 12, -7), (12.6, 23, -8), (16.4, 30, -5), (20.6, 30, 1), (23.0, 25.6, 6), (23.6, 20, 9))
    away_b = ((10.5, 1, 0), (14.4, 7, -3), (19.0, 13, -3), (24.0, 16.6, 0), (28.4, 15.4, 5), (30.6, 11, 9), (31.0, 6, 12))
    lie = S(c=tall_c, a=away_a, b=away_b, lean=.6, arm=arm_up, oar=((-.22, .96, -.16), (0, .16, .98)), face=((0, 14, 5), (0, 0, 0)), kept=heap, swell=(.82, 0))
    sunk = S(c=[(x * .9, 1 + (y - 1) * .78, z) for x, y, z in tall_c], a=[(x * .9, 1 + (y - 1) * .9, z) for x, y, z in away_a], b=[(x * .9, 1 + (y - 1) * .95, z) for x, y, z in away_b], lean=.6, arm=((-11, 24, 0), (-16, 27, -1), (-20, 27, 1), (-22, 26, 3), (-22, 25, 5)), oar=((-.1, .95, -.2), (0, .2, .95)), face=((0, 12, 6), (0, 0, 0)), kept=heap, swell=(.9, 0))
    W.keys("feint", [s0, (.16, sunk), (.32, lie), (.45, lie), (.58, gather), (.74, wide), (.88, wide), (1, wide1)], 1.75)
    k.extra["feint"] = {"turn": .45, "end": 1.0, "hit": "strike2"}
    # ---- the plain blow: the arm, and the oar in it
    lean = lambda q, a, z=0, y=0: [(x + a * (i / 5) ** 1.5, max(1, h + y * i / 5), d + z * i / 5) for i, (x, h, d) in enumerate(q)]      # noqa: E731
    C, AL, AR, BL, BR = (STAND[n] for n in ("c", "a_l", "a_r", "b_l", "b_r"))
    cock = S(c=lean(C, 5, -4), a=lean(AL, 6, -2, -4), ar=lean(AR, 4, -7, -2), b=lean(BL, 6, 2, -5), br=lean(BR, 2, -7, -2), arm=((-13, 18, -3), (-18, 21, -7), (-22, 22, -11), (-25, 21, -14), (-27, 20, -16)), oar=((-.55, .42, -.72), (.3, .9, .2)), face=((2, 25, 1), (0, -18, 0)))
    hit = S(c=lean(C, -4, 6, -5), a=lean(AL, -4, 5, -3), ar=lean(AR, -2, 10, -6), b=lean(BL, -3, 3, -2), br=lean(BR, 2, 11, -5), arm=((-11, 17, 6), (-12, 19, 12), (-10, 19, 18), (-6, 17, 22.5), (-3, 15.5, 25)), oar=((.28, -.16, .95), (.9, .35, 0)), face=((-1, 22, 7), (6, 16, 0)))
    past = S(c=lean(C, -5, 6, -6), a=lean(AL, -5, 5, -4), ar=lean(AR, -2, 10, -7), b=lean(BL, -3, 3, -2), br=lean(BR, 3, 10, -6), arm=((-10, 16, 8), (-8, 17, 14), (-3, 16, 18), (3, 14, 20), (7, 12.5, 21)), oar=((.85, -.16, .50), (.5, .1, -.85)), face=((-1, 21, 7), (6, 24, 0)))
    W.keys("blow", [s0, (.34, cock), (.5, cock), (.5 + LAND / 2, hit), (.86, past), end], 1.2)
    # ---- struck: a hole is knocked in it, it runs together again
    W.keys("hurt", [s0, (.32, S(c=((0, 1, -4), (0, 9, -9), (0, 18, -13), (0, 27, -11), (0, 32, -4), (0, 29, 3)), a=lean(AL, 3, -7, -4), ar=lean(AR, 2, -6, -2), b=lean(BL, 5, -5, -2), br=lean(BR, -4, -4, -2), face=((1, 24, -1), (-14, 10, 8)))), end], .42)
    # ---- staggered: it cannot hold its shape. The crest hangs over on one side, it has slid down, and all it has lies open before you
    slump = S(flat=.5, c=((0, 1, -5), (1, 7, -8), (3, 12, -7), (6, 14, -2), (9, 10.5, 5), (11, 5, 9)), a=((7, 1, -4), (9, 6, -6), (12, 9, -4), (15, 9.5, 1), (18, 6.5, 7), (20, 2, 11)), ar=((-7, 1, -4), (-7, 8, -7), (-5, 14, -7), (-2, 16, -3), (1, 13, 4), (3, 8, 8)), b=((12, 1, 1), (15, 4, 1), (18, 5.5, 4), (21, 4.5, 9), (23, 2, 13), (23, 0, 15)), br=((-12, 1, 0), (-13, 6, -2), (-12, 11, -3), (-10, 13, 0), (-7, 11, 6), (-6, 7, 9)),
              arm=((-13, 6, 0), (-19, 6.5, 4), (-23, 4.5, 9), (-24, 3.2, 13), (-24, 3.0, 16)), oar=((.30, .02, .95), (0, 1, 0)), face=((2, 10, 8), (10, 0, -20)), swell=(1.2, 0), kept=dict(heap, lantern=on(6.5, 9, 13, 20, 0, -50), lamp=on(-2.5, 8, 12, 20, 0, 40)))
    slump2 = S(flat=.5, c=((0, 1, -5), (1, 8, -8), (2, 14, -7), (4, 16.5, -2), (7, 13, 5), (9, 7, 9)), a=((7, 1, -4), (9, 7, -6), (11.5, 10.5, -4), (14, 11, 1), (17, 8, 7), (19, 3, 11)), ar=((-7, 1, -4), (-7, 9, -7), (-6, 15.5, -7), (-3, 18, -3), (0, 15, 4), (2, 9.5, 8)), b=((12, 1, 1), (15, 4, 1), (18, 6, 4), (21, 5, 9), (23, 2.4, 13), (23, 0, 15)), br=((-12, 1, 0), (-13, 6, -2), (-12.5, 11.5, -3), (-11, 14, 0), (-8, 12, 6), (-7, 8, 9)),
               arm=((-13, 6, 0), (-19, 6.5, 4), (-23, 4.5, 9), (-24, 3.2, 13), (-24, 3.0, 16)), oar=((.30, .02, .95), (0, 1, 0)), face=((1.5, 11, 8), (10, 0, -14)), swell=(1.25, 0), kept=dict(heap, lantern=on(5.5, 9, 13, 20, 0, -30), lamp=on(-3, 8, 12, 20, 0, 20)))
    reared = S(c=((0, 1, -4), (0, 12, -9), (0, 24, -14), (1, 34, -14), (2, 41, -8), (2, 40, -1)), a=lean(AL, 6, -9, 2), ar=lean(AR, -3, -9, 2), b=lean(BL, 6, -7), br=lean(BR, -6, -6), face=((1, 28, -3), (-16, 0, 10)), arm=((-12, 18, -3), (-17, 20, -5), (-21, 18, -5), (-23, 14, -3), (-24, 11, 0)), oar=((-.5, .8, -.3), (0, .3, .9)))
    W.keys("reel", [s0, (.13, reared), (.34, slump), (.54, slump2), (.72, slump), (.86, gather), end], 2.1)
    # ---- at rest there is water on the floor, that is all; things lie in it, and two lamps burn under it
    lay = lambda x, w, z0, L, y: [(x, y - 5.4, z0), (x + w * .3, y - 4.2, z0 + L * .2), (x + w * .6, y - 3.0, z0 + L * .45), (x + w * .8, y - 2.4, z0 + L * .72), (x + w, y - 1.6, z0 + L)]      # noqa: E731
    asleep = dict(plank=on(-3, 15, 2.0, -84, 24, -4), bell=on(-11, 3, 2.9, 0, 20, 84), shoe=on(8.5, 14, 2.2, 4, 60, 0), doll=on(16, 4, 1.9, -88, 40, 0), lantern=on(4.2, 7, .9, 78, 14, 10), lamp=on(-3.8, 7.4, .9, 72, -10, -10))
    still = S(flat=1, skin=.2, c=lay(0, 0, -16, 34, -2.4), a=lay(8, 3, -14, 31, -1.6), b=lay(14, 6, -11, 26, -.8), arm=((-17, -1.2, -4), (-21, -.9, -3), (-24, -.4, 0), (-26, .2, 4), (-26.5, .8, 7)), oar=((.25, .0, .97), (0, -1, 0)), face=((0, 5, 1.2), (0, 0, 0)), kept=asleep, swell=(1.3, -.8), pool=-3.6)
    k.loop("rest", W.pose(still), [{"bone": "sway_swell" + n, "ch": "xz"[n in "fb"], "amp": 1.2, "at": r(.2 * i, 2)} for i, n in enumerate("fbrl")] + [{"bone": "sway_%s2" % n, "ch": "y", "amp": .35, "at": r(.2 * i, 2)} for i, n in enumerate(RUNS)], 7.0)
    k.clips["rest"]["float"] = 0                                       # monster_kit.settle: it is not to be lifted out of the floor, it lies there as water does
    # ---- seen: the lamps look up first. Then the water comes together under them from all sides, stands up, and the bell rings in it
    look_ = S(flat=1, skin=.2, c=lay(0, 0, -16, 34, -1.4), a=lay(8, 3, -14, 31, -.8), b=lay(14, 6, -11, 26, -.4), arm=((-17, -1.2, -4), (-21, -.9, -3), (-24, -.4, 0), (-26, .2, 4), (-26.5, .8, 7)), oar=((.25, .0, .97), (0, -1, 0)), face=((0, 9, 7), (0, 0, 0)), kept=dict(asleep, lantern=on(4.2, 7.4, 6.4, 0, 14, 5), lamp=on(-3.8, 7.6, 5.8, 0, -10, -7)), swell=(1.25, -.5), pool=-3.0)
    hump = S(flat=.6, c=((0, 1, -9), (0, 9, -9), (0, 15, -4), (0, 16, 3), (0, 11, 8), (0, 5, 10)), a=((7, 1, -7), (7.6, 8, -6), (8, 13, -2), (8, 13, 4), (7.8, 9, 8), (7.6, 4, 10)), b=((12, 1, -3), (12.6, 6, -2), (13, 9, 2), (13, 9, 7), (12.6, 6, 10), (12, 3, 12)), arm=((-14, 7, 0), (-17, 8, 2), (-20, 7, 5), (-21, 5, 8), (-21, 4, 11)), oar=((-.2, .35, .9), (0, .9, -.35)), face=((0, 14, 9), (0, 0, 0)), swell=(1.0, 0),
             kept=dict(plank=on(0, 11, 8, -20, 0, -8), bell=on(-5, 10, 7, 10, 0, 30), shoe=on(5, 12, 6, 10, 60, 0), doll=on(9, 11, 7, 0, 0, 120), lantern=on(4.3, 11, 13.5, 0, 14, 5), lamp=on(-3.9, 11, 12.6, 0, -10, -7)))
    ring = lambda rz: S(c=lift1(C, 4), a=lift1(AL, 4), ar=lift1(AR, 4), b=lift1(BL, 3), br=lift1(BR, 3), kept=dict(bell=on(-2.6, 5, 14, 6, 0, rz)))      # noqa: E731
    W.keys("signature", [(0, still), (.12, look_), (.28, look_), (.42, hump), (.60, ring(0)), (.68, ring(44)), (.76, ring(-40)), (.84, ring(24)), end], 4.0)
    W.keys("notice", [s0, (.4, S(c=lift1(C, 3), a=lift1(AL, 3), ar=lift1(AR, 3), face=((0, 28, 5), (-6, 0, 12)))), (.72, S(c=lean(C, 2, 4), a=lean(AL, 2, 4), ar=lean(AR, 2, 4), face=((1, 25, 9), (4, 0, -12)))), end], 1.4)
    # ---- where it will come down is written on the floor: the foam is there before the blow. In the false one it stays away, until it has turned
    comes = [(0, 0, 1), (.42, 0, 1), (.47, 0, 0), (.58, .45, 0), (.70, .85, 0), (.80, 1, 0), (1, 1, 0)]
    goes = [(0, 1, 0), (.62, 1, 0), (.80, .75, .15), (.92, .5, 1), (1, .5, 1)]
    for a, b, at in (("rear", "strike", AHEAD), ("rear2", "strike2", ASIDE)):
        runs_out(k.clips[a], at, comes)
        runs_out(k.clips[b], at, goes)
    runs_out(k.clips["feint"], ASIDE, [(0, 0, 1), (.56, 0, 1), (.62, 0, 0), (.74, .7, 0), (.84, 1, 0), (1, 1, 0)])
    _the_end(k, W, stand, C, AL, AR, BL, BR, on, lift1, tall_c, tall_a, tall_b)


def _the_end(k, W, stand, C, AL, AR, BL, BR, on, lift1, tall_c, tall_a, tall_b):
    """It gets up once more, all it has with it; it breaks; it runs out over the floor as far as it goes, thinner and thinner,
    and is gone between the stones. What it kept is left where the water let it lie: the oar, the shoe, and the bell, which
    rolls a little and rings once. The plank and the doll it takes along; nobody sees where."""
    S = W.state
    lies = dict(shoe=on(9.5, 17, 2.05, 0, 128, 0), bell=on(-3.0, 22, 3.55, 82, 104, 0))
    last = S(c=lift1(C, 7), a=lift1(AL, 6), ar=lift1(AR, 5), b=lift1(BL, 4), br=lift1(BR, 3), swell=(.85, 0))
    over = S(c=((0, 1, -5), (0, 13, -6), (0, 25, -2), (0, 33, 7), (0, 33, 18), (0, 26, 25)), a=((7, 1, -3), (9, 12, -4), (11, 23, 0), (12, 30, 8), (12, 29, 18), (11, 22, 24)), b=((12, 1, 0), (15, 10, 1), (18, 17, 5), (19, 21, 11), (19, 19, 18), (18, 13, 22)), arm=((-14, 18, 4), (-19, 20, 8), (-22, 18, 12), (-23, 14, 15), (-23, 11, 17)), oar=((-.3, .6, .7), (0, -.7, .6)), face=((0, 20, 10), (20, 0, 0)))
    crash = S(flat=.9, c=((0, 1, -4), (0, 6, -2), (0, 10, 6), (0, 11, 18), (0, 7, 30), (0, -.5, 38)), a=((8, 1, -2), (10, 6, 0), (12.5, 9.5, 6), (14, 10, 15), (15, 6, 26), (15, 0, 34)), b=((13, 1, 1), (17, 5, 2), (20, 7, 6), (23, 7, 13), (25, 3.5, 22), (25, -1.5, 27)), arm=((-15, 6, 8), (-20, 6, 13), (-23, 4.6, 18), (-24, 3.4, 22), (-24, 3.0, 25)), oar=((.30, .05, .95), (0, -1, 0)), face=((0, 7, 16), (0, 0, 0)), swell=(1.5, 0), pool=-1.5,
              kept=dict(lantern=on(6, 20, 13, 60, 30, 0), lamp=on(-7, 17, 12, 50, 0, 30), plank=on(5, 9, 12, -80, 30, 0), doll=on(16, 9, 11.5, 80, 0, 40), shoe=on(8, 18, 12, 20, 90, 10), bell=on(-3, 17, 14, 50, 20, 10)))
    out = lambda d, y: dict(c=((0, d, -8), (0, y + d, 0), (0, y + d, 12), (0, y + d, 24), (0, d - 1, 35), (0, d - 5, 42)), a=((9, d, -6), (12, y + d, 0), (15, y + d, 10), (17, y + d, 21), (18, d - 1, 32), (18, d - 5, 38)), b=((15, d, -4), (20, y + d, -1), (24, y + d, 6), (28, y + d, 15), (30, d - 1, 24), (31, d - 5, 30)))      # noqa: E731
    thin = S(flat=1, skin=.1, **out(-2.6, .6), arm=((-18, -1, 10), (-22, -1, 14), (-25, -1, 18), (-26, -1, 22), (-26, -1, 25)), oar=((.36, 0, .93), (0, -1, 0)), face=((0, 4, 16), (0, 0, 0)), swell=(1.85, -.2), pool=-4.0,
             kept=dict(lies, lantern=on(6, 24, 2.6, 78, 30, 0), lamp=on(-10, 21, 2.0, 80, 0, 30), plank=on(9, 8, 1.4, -88, 30, 0), doll=on(20, 12, 1.4, 86, 0, 40), bell=on(-1.0, 19.0, 3.8, 74, 60, 0)))
    gone = S(flat=1, skin=-4, **out(-9.5, .4), arm=((-18, -6, 10), (-22, -6, 14), (-25, -6, 18), (-26, -6, 22), (-26, -6, 25)), oar=((.36, 0, .93), (0, -1, 0)), face=((0, -4, 16), (0, 0, 0)), swell=(2.05, -3.8), pool=-9.0,
             kept=dict(lies, lantern=on(6, 25, -5, 78, 30, 0), lamp=on(-10, 22, -5, 80, 0, 30), plank=on(9, 8, -5, -88, 30, 0), doll=on(20, 12, -5, 86, 0, 40)))
    for s in (thin, gone):                                             # the oar lies there though the arm has let go of it
        s["oar"] = (V3(-22, .85, 21), s["oar"][1])
    rock = dict(gone, kept_bell=(V3(-3.6, 3.55, 21.6), falls.rot((82, 118, 0))))
    # in this order: up, over, down, out, away; the bell comes to its place last
    W.keys("dead", [(0, stand), (.14, last), (.20, last), (.29, over), (.36, crash), (.56, thin), (.70, dict(thin, kept_bell=lies_at(lies["bell"]))), (.84, rock), (1, dict(gone))], 5.0, near_enough=1.1)
    k.extra["falls"] = [[.36, 1.0, 1.4], [.50, .4, 2.2]]
    t = k.extra["trophy"]                                              # falls.py writes this for those with a neck or legs to fall by
    P, R = gone["kept_bell"]
    t["at"] = [r(x / 16) for x in P + R @ (np.array(t.pop("on"), float) - W.at["kept_bell"])]
    t["low"] = 0.0


def lies_at(q):
    return (np.array(q[0], float), falls.rot(q[1]))


SPECIES["boss_flood_spirit"] = boss_flood_spirit
